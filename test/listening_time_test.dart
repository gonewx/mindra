import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/constants/media_category.dart';
import 'package:mindra/core/database/database_helper.dart';
import 'package:mindra/features/media/data/datasources/media_local_datasource.dart';
import 'package:mindra/features/media/domain/entities/media_item.dart';
import 'package:mindra/features/meditation/data/services/meditation_session_manager.dart';
import 'package:mindra/features/player/services/global_player_service.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/fake_audio_platform.dart';

/// 用真实播放服务验证“记录的时长 = 实际听的时长”
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late FakeAudioPlatform platform;
  late GlobalPlayerService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseHelper.closeDatabase();
    MeditationSessionManager.clearSession();
    root = Directory.systemTemp.createTempSync('mindra_time_');
    await databaseFactoryFfi.setDatabasesPath(root.path);
    for (final (index, id) in ['a', 'b'].indexed) {
      final path = p.join(root.path, '$id.mp3');
      File(path).writeAsStringSync('x');
      await MediaLocalDataSource().insertMediaItem(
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
    service = GlobalPlayerService();
    await service.initialize();
  });

  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    await MeditationSessionManager.stopSession();
    service.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await DatabaseHelper.closeDatabase();
    root.deleteSync(recursive: true);
  });

  Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  Future<Map<String, Object?>> sessionOf(String mediaId) async =>
      (await DatabaseHelper.getAllMeditationSessions()).singleWhere(
        (s) => s['media_item_id'] == mediaId,
      );

  /// 等会话写库后，核对记录的时长与实际播放的时长一致
  ///
  /// [heard] 用于切歌：假平台要等上一首写完库才暂停，机器繁忙时会多播一截
  Future<void> expectRecorded(
    String id, {
    required bool completed,
    Duration? heard,
  }) async {
    Map<String, Object?>? session;
    for (var i = 0; i < 100; i++) {
      session = (await DatabaseHelper.getAllMeditationSessions())
          .where((s) => s['media_item_id'] == id)
          .firstOrNull;
      if (session?['is_completed'] == (completed ? 1 : 0)) break;
      await wait(100);
    }
    expect(session?['is_completed'], completed ? 1 : 0);
    final played = heard ?? platform.playedOf(p.join(root.path, '$id.mp3'));
    expect(played, greaterThan(const Duration(seconds: 1)));
    expect(
      session!['actual_duration'],
      // 取整最多少 1 秒，其余留给机器繁忙时开始/暂停事件的延迟
      closeTo(played.inMilliseconds / 1000, 2),
    );
  }

  test('只打开播放页、不播放，不会产生会话', () async {
    await service.prepareMediaForPlayer('a');
    await service.playNext();
    await wait(100);
    expect(await DatabaseHelper.getAllMeditationSessions(), isEmpty);
    expect(MeditationSessionManager.hasActiveSession, isFalse);
  });

  test('拖到末尾听完，只记实际听的时间', () async {
    await service.loadMedia('a');
    await wait(1500);
    await service.seek(const Duration(seconds: 58));
    await wait(1000);
    platform.completeCurrent();
    await wait(300);

    await expectRecorded('a', completed: true);
  });

  test('后台没有界面位置刷新时仍然计时，包括自动切到的下一首', () async {
    while (service.repeatMode.name != 'all') {
      service.toggleRepeatMode();
    }
    await service.loadMedia('a');
    await service.pauseForBackground();
    await wait(2200);
    platform.completeCurrent();
    await wait(6500);
    await service.pause();
    await wait(100);

    await expectRecorded('a', completed: true);
    await expectRecorded('b', completed: false);
  });

  test('返回键触发退出流程但声音还在播：会话继续累计', () async {
    await service.loadMedia('a');
    await wait(1200);
    await service.prepareForTermination();
    await wait(1200);
    await service.pause();
    await wait(100);
    await expectRecorded('a', completed: false);
  });

  test('播放卡住时不计时', () async {
    platform.advances = false;
    await service.loadMedia('a');
    await wait(5500);
    await service.pause();
    await wait(100);
    // 5 秒采样时发现没有前进；只有最后不足一个采样周期的零头可能计入
    expect(MeditationSessionManager.currentSessionDuration, lessThan(4));
  });

  test('结束会话的同时还有保存在进行，不会把旧会话放回内存', () async {
    await service.loadMedia('a');
    await wait(1200);
    await service.pause();
    final completing = MeditationSessionManager.completeSession();
    final saving = MeditationSessionManager.forceSaveCurrentState();
    await Future.wait([completing, saving]);
    await wait(100);

    expect(MeditationSessionManager.hasActiveSession, isFalse);
    final session = await sessionOf('a');
    expect(session['actual_duration'], greaterThan(0));
    expect(session['is_completed'], 1);
  });

  test('暂停的时间不计入，恢复后仍是同一条会话', () async {
    await service.loadMedia('a');
    await wait(1200);
    await service.pause();
    await wait(1500);
    await service.play();
    await wait(1200);
    await service.pause();
    await wait(100);
    await expectRecorded('a', completed: false);
  });

  test('手动切歌：上一首存为未听完，下一首单独记录', () async {
    await service.loadMedia('a');
    await wait(1300);
    final heard = platform.playedOf(p.join(root.path, 'a.mp3'));
    await service.playNext();
    await wait(1300);
    await service.pause();
    await wait(100);
    await expectRecorded('a', completed: false, heard: heard);
    await expectRecorded('b', completed: false);
  });

  test('后台自动切歌后回到前台，界面仍显示正在播放', () async {
    while (service.repeatMode.name != 'all') {
      service.toggleRepeatMode();
    }
    await service.loadMedia('a');
    await service.pauseForBackground();
    await wait(1200);
    platform.completeCurrent();
    for (var i = 0; i < 100; i++) {
      if (service.currentMedia?.id == 'b' && service.isPlaying) break;
      await wait(100);
    }
    await wait(500);
    await service.resumeFromBackground();
    expect(service.currentMedia?.id, 'b');
    expect(service.isPlaying, isTrue);
  });
}
