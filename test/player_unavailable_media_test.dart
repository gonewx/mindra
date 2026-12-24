import 'dart:async';
import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/constants/media_category.dart';
import 'package:mindra/core/database/database_helper.dart';
import 'package:mindra/features/media/data/datasources/media_local_datasource.dart';
import 'package:mindra/features/media/domain/entities/media_item.dart';
import 'package:mindra/features/meditation/data/services/meditation_session_manager.dart';
import 'package:mindra/features/player/services/audio_handler.dart';
import 'package:mindra/features/player/services/global_player_service.dart';
import 'package:mindra/features/player/services/media_unavailable_exception.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 记录调用的假音频平台：能设置源就报告已就绪，播放位置不推进。
class FakeAudioPlatform extends AudioplayersPlatformInterface {
  final events = <String, StreamController<AudioEvent>>{};
  final sources = <String>[];
  final resumed = <String>[];
  final _source = <String, String>{};

  @override
  Future<void> create(String playerId) async {
    events[playerId] ??= StreamController<AudioEvent>.broadcast();
  }

  @override
  Stream<AudioEvent> getEventStream(String playerId) =>
      (events[playerId] ??= StreamController<AudioEvent>.broadcast()).stream;

  @override
  Future<void> setSourceUrl(
    String playerId,
    String url, {
    bool? isLocal,
    String? mimeType,
  }) async {
    _source[playerId] = url;
    sources.add(url);
    scheduleMicrotask(
      () => events[playerId]!.add(
        const AudioEvent(eventType: AudioEventType.prepared, isPrepared: true),
      ),
    );
  }

  @override
  Future<void> resume(String playerId) async =>
      resumed.add(_source[playerId] ?? '<none>');

  @override
  Future<void> seek(String playerId, Duration position) async =>
      scheduleMicrotask(
        () => events[playerId]!.add(
          const AudioEvent(eventType: AudioEventType.seekComplete),
        ),
      );

  @override
  Future<void> release(String playerId) async => _source.remove(playerId);

  @override
  Future<int?> getDuration(String playerId) async => 60000;

  @override
  Future<int?> getCurrentPosition(String playerId) async => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class FakeGlobalAudioPlatform implements GlobalAudioplayersPlatformInterface {
  @override
  Stream<GlobalAudioEvent> getGlobalEventStream() => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late FakeAudioPlatform platform;
  late GlobalPlayerService service;
  late List<MediaUnavailableException> failures;
  final dataSource = MediaLocalDataSource();

  String pathOf(String id) => p.join(root.path, '$id.mp3');

  // 按 a、b、c 排序；missing 里的素材没有文件
  Future<void> seed(List<String> ids, {Set<String> missing = const {}}) async {
    for (final (index, id) in ids.indexed) {
      if (!missing.contains(id)) File(pathOf(id)).writeAsStringSync('x');
      await dataSource.insertMediaItem(
        MediaItem(
          id: id,
          title: id,
          filePath: pathOf(id),
          type: MediaType.audio,
          category: MediaCategory.meditation,
          duration: 60,
          createdAt: DateTime(2026),
          sortIndex: index,
        ),
      );
    }
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseHelper.closeDatabase();
    root = Directory.systemTemp.createTempSync('mindra_player_');
    await databaseFactoryFfi.setDatabasesPath(root.path);

    AudioplayersPlatformInterface.instance = platform = FakeAudioPlatform();
    GlobalAudioplayersPlatformInterface.instance = FakeGlobalAudioPlatform();
    service = GlobalPlayerService();
    failures = [];
    service.loadFailures.listen(failures.add);
  });

  tearDown(() async {
    // 等切歌后的延迟校验跑完再销毁
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    // dispose 不等待会话写库，先停掉会话，避免和关闭数据库竞争
    await MeditationSessionManager.stopSession();
    service.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await DatabaseHelper.closeDatabase();
    root.deleteSync(recursive: true);
  });

  Future<int> sessionCount() async =>
      (await DatabaseHelper.getAllMeditationSessions()).length;

  test('文件丢失：给出提示，不进入播放，不创建会话；文件恢复后可重试', () async {
    await seed(['a'], missing: {'a'});
    await service.initialize();

    await expectLater(
      service.prepareMediaForPlayer('a'),
      throwsA(isA<MediaUnavailableException>()),
    );
    await expectLater(
      service.play(),
      throwsA(isA<MediaUnavailableException>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(failures.map((f) => f.fileMissing), [true, true]);
    expect(service.isPlaying, isFalse);
    expect(service.isMediaLoaded('a'), isFalse);
    expect(platform.resumed, isEmpty);
    expect(await sessionCount(), 0);

    File(pathOf('a')).writeAsStringSync('x');
    await service.play();
    expect(platform.resumed, hasLength(1));
    expect(service.isMediaLoaded('a'), isTrue);
  });

  test('正在播放时切到坏素材：不会继续播放上一首', () async {
    await seed(['a', 'b'], missing: {'b'});
    await service.initialize();
    await service.loadMedia('a');
    platform.resumed.clear();

    await expectLater(
      service.loadMedia('b'),
      throwsA(isA<MediaUnavailableException>()),
    );
    expect(service.isPlaying, isFalse);
    expect(platform.resumed, isEmpty);
  });

  test('播放中下一首遇到坏素材会跳过，并继续播放再下一首', () async {
    await seed(['a', 'b', 'c'], missing: {'b'});
    await service.initialize();
    await service.loadMedia('a');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(service.isPlaying, isTrue);

    await service.playNext();
    expect(service.currentMedia!.id, 'c');
    expect(platform.resumed.last, contains('c.mp3'));
    expect(failures.single.media.id, 'b');
  });

  test('全部素材都坏时，下一首会停下来而不是死循环', () async {
    await seed(['a', 'b'], missing: {'a', 'b'});
    await service.initialize();
    await service.prepareMediaForPlayer('a').catchError((_) {});
    await service.playNext(fromCompletion: true);
    expect(service.isPlaying, isFalse);
    expect(platform.resumed, isEmpty);
  });

  for (final repeatAll in [false, true]) {
    test('暂停时点下一首不会自己播放（全部循环=$repeatAll）', () async {
      await seed(['a', 'b']);
      await service.initialize();
      if (repeatAll) {
        while (service.repeatMode.name != 'all') {
          service.toggleRepeatMode();
        }
      }
      await service.prepareMediaForPlayer('a');

      await service.playNext();
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      expect(service.currentMedia!.id, 'b');
      expect(platform.resumed, isEmpty);
      expect(service.isPlaying, isFalse);
    });
  }

  test('通知栏紧凑按钮下标不越界（自定义收藏按钮不计入）', () {
    final handler = MindraAudioHandler()
      ..updatePlaybackState(
        isPlaying: true,
        position: Duration.zero,
        duration: Duration.zero,
      );
    final state = handler.playbackState.value;
    final standard = state.controls.where((c) => c.customAction == null);
    expect(
      state.androidCompactActionIndices,
      everyElement(lessThan(standard.length)),
    );
  });
}
