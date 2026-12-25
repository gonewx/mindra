import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/constants/media_category.dart';
import 'package:mindra/core/database/database_helper.dart';
import 'package:mindra/features/media/data/datasources/media_local_datasource.dart';
import 'package:mindra/features/media/domain/entities/media_item.dart';
import 'package:mindra/features/meditation/data/services/meditation_session_manager.dart';
import 'package:mindra/features/player/services/audio_handler.dart';
import 'package:mindra/features/player/services/global_player_service.dart';
import 'package:mindra/features/player/services/media_unavailable_exception.dart';
import 'package:mindra/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/fake_audio_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late FakeAudioPlatform platform;
  late GlobalPlayerService service;
  late List<MediaUnavailableException> failures;
  final source = MediaLocalDataSource();

  String urlOf(String id) => 'https://example.com/$id.mp3';

  Future<void> seed(String id, {DateTime? playedAt}) => source.insertMediaItem(
    MediaItem(
      id: id,
      title: id,
      filePath: urlOf(id),
      sourceUrl: urlOf(id),
      type: MediaType.audio,
      category: MediaCategory.meditation,
      duration: 60,
      createdAt: DateTime(2026),
      lastPlayedAt: playedAt,
    ),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    root = Directory.systemTemp.createTempSync('mindra_network_');
    await databaseFactory.setDatabasesPath(root.path);
    await DatabaseHelper.closeDatabase();
    MeditationSessionManager.clearSession();
    platform = FakeAudioPlatform.install(advances: true);
    app.audioHandler = MindraAudioHandler();
    service = GlobalPlayerService();
    failures = [];
    service.loadFailures.listen(failures.add);
  });

  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    await MeditationSessionManager.stopSession();
    service.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await DatabaseHelper.closeDatabase();
    root.deleteSync(recursive: true);
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  test('拖动进度后恢复原来的播放或暂停状态', () async {
    await seed('a');
    await service.initialize();
    await service.loadMedia('a');
    await settle();
    await service.seek(const Duration(seconds: 20));
    await settle();
    expect(service.isLoading, isFalse);
    expect(service.isPlaying, isTrue);

    await service.pause();
    await service.seek(const Duration(seconds: 30));
    await settle();
    expect(service.isLoading, isFalse);
    expect(service.isPlaying, isFalse);
  });

  for (final withError in [true, false]) {
    test('播放中途断网（报错=$withError）：停在原处，不算播完、不切歌，重试接着播', () async {
      await seed('a');
      await seed('b');
      await service.initialize();
      while (service.repeatMode.name != 'all') {
        service.toggleRepeatMode();
      }
      await service.loadMedia('a');
      await service.seek(const Duration(seconds: 20));
      // 等定时器记下位置
      await Future<void>.delayed(const Duration(milliseconds: 1200));

      platform.failCurrent(withError: withError);
      await settle();
      expect(failures.single.media.id, 'a');
      expect(service.isPlaying, isFalse);
      expect(service.isLoading, isFalse);
      expect(service.currentMedia?.id, 'a');
      expect(service.currentPosition, greaterThanOrEqualTo(20));
      final sessions = await DatabaseHelper.getAllMeditationSessions();
      expect(sessions.where((s) => s['is_completed'] == 1), isEmpty);

      platform.seeks.clear();
      await service.play();
      await settle();
      expect(service.isPlaying, isTrue);
      expect(platform.seeks.first.inSeconds, greaterThanOrEqualTo(20));
    });
  }

  test('网络素材正常播到结尾，照常切到下一首', () async {
    await seed('a');
    await seed('b');
    await service.initialize();
    while (service.repeatMode.name != 'all') {
      service.toggleRepeatMode();
    }
    await service.loadMedia('a');
    await service.seek(const Duration(seconds: 58));
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    platform.completeCurrent();
    for (var i = 0; i < 100 && platform.resumed.last != urlOf('b'); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(failures, isEmpty);
    expect(service.currentMedia?.id, 'b');
    expect(platform.resumed.last, urlOf('b'));
    // 切歌后还有一轮延时的状态校正，等它结束再收尾
    await Future<void>.delayed(const Duration(seconds: 2));
  });

  test('改了链接后再打开，播放新链接', () async {
    await seed('a');
    await service.initialize();
    await service.prepareMediaForPlayer('a', autoPlay: true);
    final item = (await source.getMediaItemById('a'))!;
    await source.updateMediaItem(item.copyWith(filePath: urlOf('new')));
    await service.prepareMediaForPlayer('a', autoPlay: true);
    expect(platform.sources.last, urlOf('new'));
    expect(service.isPlaying || platform.resumed.last == urlOf('new'), isTrue);
  });

  test('开始冥想：空库返回 false，否则播最近听的', () async {
    expect(await service.startMeditation(), isFalse);
    await seed('a');
    await seed('b', playedAt: DateTime(2026, 2));
    await seed('c', playedAt: DateTime(2026));
    expect(await service.startMeditation(), isTrue);
    expect(service.currentMedia?.id, 'b');
    expect(platform.resumed.last, urlOf('b'));
  });
}
