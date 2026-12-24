import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/constants/media_category.dart';
import 'package:mindra/core/database/database_helper.dart';
import 'package:mindra/features/media/domain/entities/media_item.dart';
import 'package:mindra/features/meditation/data/services/meditation_session_manager.dart';
import 'package:mindra/features/meditation/data/services/meditation_statistics_service.dart';
import 'package:mindra/features/meditation/domain/entities/meditation_session.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseHelper.closeDatabase();
    MeditationSessionManager.clearSession();
    root = Directory.systemTemp.createTempSync('mindra_stats_');
    await databaseFactoryFfi.setDatabasesPath(root.path);
  });

  tearDown(() async {
    await MeditationSessionManager.stopSession();
    await DatabaseHelper.closeDatabase();
    root.deleteSync(recursive: true);
  });

  Future<void> insert(String id, DateTime start, int seconds) =>
      DatabaseHelper.insertMeditationSession(
        MeditationSession(
          id: id,
          mediaItemId: 'm',
          title: id,
          duration: 600,
          actualDuration: seconds,
          startTime: start,
          type: SessionType.meditation,
          isCompleted: false,
          defaultImageIndex: 1,
        ).toMap(),
      );

  test('多条短会话先加秒数再换算成分钟', () async {
    final now = DateTime.now();
    for (var i = 0; i < 6; i++) {
      await insert('s$i', now, 10);
    }
    final stats = await MeditationStatisticsService.getStatistics();
    expect(stats.totalMinutes, 1);
    expect(stats.weeklyMinutes, 1);
    expect(stats.totalSessions, 6);
  });

  test('旧版本的每日累计只补差额，不增加次数', () async {
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final key = day.toIso8601String().substring(0, 10);
    await insert('old', day, 60);
    await DatabaseHelper.setPreference(
      'daily_stats_$key',
      DailyMeditationStats(
        date: day,
        totalDurationSeconds: 300,
        sessionCount: 3,
        mediaIds: const ['m'],
        soundEffects: const [],
        lastUpdated: day.add(const Duration(seconds: 1)),
      ).toJson(),
    );
    // 升级之后的新会话照常累加
    await insert('new', day.add(const Duration(seconds: 2)), 120);

    final stats = await MeditationStatisticsService.getStatistics();
    expect(stats.totalMinutes, 7);
    expect(stats.totalSessions, 2);
  });

  test('跨过午夜时按零点切成两条会话', () async {
    await MeditationSessionManager.startSession(
      mediaItem: MediaItem(
        id: 'm',
        title: 'm',
        filePath: '/m.mp3',
        type: MediaType.audio,
        category: MediaCategory.sleep,
        duration: 600,
        createdAt: DateTime(2026),
      ),
    );
    MeditationSessionManager.addListenedTime(const Duration(seconds: 20));
    final today = DateTime.now();
    final midnight = DateTime(today.year, today.month, today.day + 1);
    MeditationSessionManager.addListenedTime(
      const Duration(seconds: 5),
      now: midnight.add(const Duration(seconds: 2)),
    );
    expect(MeditationSessionManager.currentSessionDuration, 2);
    expect(MeditationSessionManager.currentMeditationDate, midnight);
    await MeditationSessionManager.stopSession();

    final sessions = (await DatabaseHelper.getAllMeditationSessions())
        .map(MeditationSession.fromMap)
        .toList();
    expect(sessions.map((s) => s.actualDuration), [2, 23]);
    expect(sessions.first.startTime, midnight);
    expect(sessions.last.endTime, midnight);
  });
}
