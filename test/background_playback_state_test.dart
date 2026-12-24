import 'dart:io';

import 'package:audio_service/audio_service.dart' as audio_service;
import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/constants/media_category.dart';
import 'package:mindra/core/database/database_helper.dart';
import 'package:mindra/features/media/data/datasources/media_local_datasource.dart';
import 'package:mindra/features/media/domain/entities/media_item.dart';
import 'package:mindra/features/meditation/data/services/meditation_session_manager.dart';
import 'package:mindra/features/player/services/audio_handler.dart';
import 'package:mindra/features/player/services/global_player_service.dart';
import 'package:mindra/main.dart' as app;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/fake_audio_platform.dart';

/// 系统只看广播出去的状态：playing 变 false 就释放前台服务和唤醒锁，
/// idle 会撤掉通知。这里核对两者只在该发生时发生。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late FakeAudioPlatform platform;
  late GlobalPlayerService service;
  late MindraAudioHandler handler;
  final source = MediaLocalDataSource();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseHelper.closeDatabase();
    MeditationSessionManager.clearSession();
    root = Directory.systemTemp.createTempSync('mindra_state_');
    await databaseFactoryFfi.setDatabasesPath(root.path);
    for (final (index, id) in ['a', 'b'].indexed) {
      final path = p.join(root.path, '$id.mp3');
      File(path).writeAsStringSync('x');
      await source.insertMediaItem(
        MediaItem(
          id: id,
          title: id,
          filePath: path,
          type: MediaType.audio,
          category: MediaCategory.meditation,
          duration: 60,
          createdAt: DateTime(2026),
          sortIndex: index,
        ),
      );
    }
    platform = FakeAudioPlatform.install(advances: true);
    app.audioHandler = handler = MindraAudioHandler();
    service = GlobalPlayerService();
    await service.initialize();
    handler.setSystemControlCallback(service.handleSystemMediaControl);
  });

  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    await MeditationSessionManager.stopSession();
    service.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await DatabaseHelper.closeDatabase();
    root.deleteSync(recursive: true);
  });

  Future<void> waitFor(bool Function() condition) async {
    for (var i = 0; i < 100 && !condition(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(condition(), isTrue);
  }

  bool playing() => handler.playbackState.value.playing;
  bool idle() =>
      handler.playbackState.value.processingState ==
      audio_service.AudioProcessingState.idle;

  Future<void> repeat(String mode) async {
    while (service.repeatMode.name != mode) {
      service.toggleRepeatMode();
    }
  }

  test('暂停后释放前台服务，但保留通知', () async {
    await service.loadMedia('a');
    await waitFor(playing);
    await service.pause();
    await waitFor(() => !playing());
    expect(idle(), isFalse);
  });

  for (final mode in ['all', 'one']) {
    test('循环模式 $mode：播完接着播的过程中一直是播放中', () async {
      await repeat(mode);
      await service.loadMedia('a');
      await waitFor(playing);
      final states = <audio_service.PlaybackState>[];
      final sub = handler.playbackState.listen(states.add);

      platform.completeCurrent();
      await waitFor(() => platform.resumed.length >= 2 && service.isPlaying);
      await Future<void>.delayed(const Duration(milliseconds: 1000));
      await sub.cancel();

      expect(service.currentMedia?.id, mode == 'all' ? 'b' : 'a');
      expect(states.where((s) => !s.playing), isEmpty);
      expect(
        states.where(
          (s) => s.processingState == audio_service.AudioProcessingState.idle,
        ),
        isEmpty,
      );
      await service.pause();
      await waitFor(() => !playing());
    });
  }

  test('不循环时播完就释放', () async {
    await repeat('none');
    await service.loadMedia('a');
    await waitFor(playing);
    platform.completeCurrent();
    await waitFor(() => !playing());
  });

  test('自动切歌时其余素材都打不开：不会一直占着前台服务', () async {
    await repeat('all');
    await service.loadMedia('a');
    await waitFor(playing);
    for (final id in ['a', 'b']) {
      File(p.join(root.path, '$id.mp3')).deleteSync();
    }
    platform.completeCurrent();
    await waitFor(() => !playing() && !service.isPlaying);
  });

  test('暂停时点下一首，通知不会消失；停止后才撤掉', () async {
    await service.loadMedia('a');
    await waitFor(playing);
    await service.pause();
    await service.playNext();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(playing(), isFalse);
    expect(idle(), isFalse);
    await service.play();
    await waitFor(playing);
    await handler.stop();
    await waitFor(idle);
  });

  for (final paused in [true, false]) {
    test('后台从长素材手动切到短素材：只切一首，暂停=$paused 保持不变', () async {
      platform.durations[p.join(root.path, 'a.mp3')] = 200000;
      await repeat('all');
      await service.loadMedia('a');
      await waitFor(playing);
      await service.pauseForBackground();
      await service.seek(const Duration(seconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      if (paused) await service.pause();

      await service.playNext();
      await Future<void>.delayed(const Duration(milliseconds: 3000));
      expect(service.currentMedia?.id, 'b');
      expect(service.isPlaying, !paused);
      expect(playing(), !paused);
    });
  }

  test('点收藏不会把刚改的标题和分类改回去', () async {
    await service.loadMedia('a');
    await source.updateMediaItem(
      (await source.getMediaItems())
          .firstWhere((m) => m.id == 'a')
          .copyWith(title: '新标题', category: MediaCategory.sleep),
    );
    await service.toggleFavorite();

    final saved = (await source.getMediaItems()).firstWhere((m) => m.id == 'a');
    expect(saved.title, '新标题');
    expect(saved.category, MediaCategory.sleep);
    expect(saved.isFavorite, isTrue);

    await service.playNext();
    await service.playPrevious();
    expect(service.currentMedia?.id, 'a');
    expect(service.isFavorited, isTrue);
  });
}
