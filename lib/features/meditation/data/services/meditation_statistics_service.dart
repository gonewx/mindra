import 'package:flutter/foundation.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/database/web_storage_helper.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../domain/entities/meditation_session.dart';
import '../../domain/entities/meditation_statistics.dart';
import 'meditation_session_manager.dart' show DailyMeditationStats;

class MeditationStatisticsService {
  /// 获取用户的冥想统计数据
  static Future<MeditationStatistics> getStatistics([
    AppLocalizations? localizations,
  ]) async {
    try {
      // 获取所有会话记录
      List<MeditationSession> sessions;

      if (kIsWeb) {
        sessions = await WebStorageHelper.getAllMeditationSessions();
      } else {
        // 从数据库获取原始数据并转换为实体
        final rawSessions = await DatabaseHelper.getAllMeditationSessions();
        sessions = rawSessions
            .map((data) => MeditationSession.fromMap(data))
            .toList();
      }

      // 计算统计数据
      final now = DateTime.now();
      // 修正本周计算：获取本周一的开始时间（00:00:00）
      final weekStart = DateTime(
        now.year,
        now.month,
        now.day - (now.weekday - 1),
      );
      final weekEnd = DateTime(
        weekStart.year,
        weekStart.month,
        weekStart.day + 6,
        23,
        59,
        59,
      );

      // 过滤有效会话（统一过滤逻辑）
      final validSessions = sessions
          .where((session) => session.isCompleted || session.actualDuration > 0)
          .toList();

      // 先按天累加秒数，最后才换算成分钟，避免每条会话各自进位
      final secondsByDay = await _secondsByDay(validSessions);

      // 计算当前连续天数
      final streakDays = _calculateStreakDays({
        ...secondsByDay.keys,
        for (final session in validSessions) _getDateKey(session.startTime),
      });

      // 计算本周时长
      final weeklyMinutes = _calculateWeeklyMinutes(
        secondsByDay,
        weekStart,
        weekEnd,
      );

      // 计算总统计（使用已过滤的有效会话）
      final totalSessions = validSessions.length;
      final totalMinutes = _toMinutes(
        secondsByDay.values.fold(0, (sum, seconds) => sum + seconds),
      );
      final averageRating = validSessions.isNotEmpty
          ? validSessions.fold<double>(
                  0,
                  (sum, session) => sum + session.rating,
                ) /
                validSessions.length
          : 0.0;
      final completedSessions = validSessions.length; // 所有有效会话都算作已完成

      // 计算本周每天的数据
      final weeklyData = _calculateWeeklyData(secondsByDay, weekStart);

      // 生成成就
      final achievements = localizations != null
          ? _generateAchievements(
              validSessions,
              streakDays,
              totalMinutes,
              completedSessions,
              localizations,
            )
          : <Achievement>[];

      // 生成月度记录
      final monthlyRecords = _generateMonthlyRecords(
        validSessions,
        secondsByDay,
        now,
      );

      return MeditationStatistics(
        streakDays: streakDays,
        weeklyMinutes: weeklyMinutes,
        totalSessions: totalSessions,
        totalMinutes: totalMinutes,
        averageRating: averageRating,
        completedSessions: completedSessions,
        weeklyData: weeklyData,
        achievements: achievements,
        monthlyRecords: monthlyRecords,
      );
    } catch (e) {
      debugPrint('Error getting meditation statistics: $e');
      // 返回空统计数据
      return _getEmptyStatistics();
    }
  }

  /// 计算当前连续天数
  static int _calculateStreakDays(Set<String> activeDays) {
    if (activeDays.isEmpty) return 0;

    // 计算当前连续天数（从今天或最近的冥想日期开始往前推）
    final today = DateTime.now();
    final todayKey = _getDateKey(today);
    final yesterdayKey = _getDateKey(today.subtract(const Duration(days: 1)));

    // 确定开始计算的日期
    DateTime startDate;
    if (activeDays.contains(todayKey)) {
      startDate = today;
    } else if (activeDays.contains(yesterdayKey)) {
      startDate = today.subtract(const Duration(days: 1));
    } else {
      // 如果今天和昨天都没有冥想，找到最近的冥想日期
      final sortedDates = activeDays.toList()..sort();
      if (sortedDates.isEmpty) return 0;

      // 检查最近的冥想日期是否在合理范围内（比如一周内）
      final latestDateKey = sortedDates.last;
      final latestDate = _parseDateKeyLocal(latestDateKey);
      final daysSinceLatest = today.difference(latestDate).inDays;

      if (daysSinceLatest > 1) {
        // 如果超过1天没有冥想，连续天数为0
        // debugPrint('连续天数计算 - 最近冥想日期: $latestDateKey, 距今: $daysSinceLatest 天');
        return 0;
      }
      startDate = latestDate;
    }

    int currentStreakDays = 0;
    DateTime checkDate = startDate;

    // 从开始日期往前推，计算连续天数
    while (true) {
      final dateKey = _getDateKey(checkDate);
      if (activeDays.contains(dateKey)) {
        currentStreakDays++;
        // debugPrint('连续天数计算 - 第$currentStreakDays天: $dateKey');
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    debugPrint('连续天数计算 - 最终结果: $currentStreakDays 天');
    return currentStreakDays;
  }

  /// 本地解析日期键（避免重复代码）
  static DateTime _parseDateKeyLocal(String dateKey) {
    final parts = dateKey.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static int _toMinutes(int seconds) => (seconds + 59) ~/ 60;

  /// 计算本周时长
  static int _calculateWeeklyMinutes(
    Map<String, int> secondsByDay,
    DateTime weekStart,
    DateTime weekEnd,
  ) {
    var seconds = 0;
    for (final MapEntry(:key, :value) in secondsByDay.entries) {
      final day = _parseDateKeyLocal(key);
      if (!day.isBefore(weekStart) && !day.isAfter(weekEnd)) seconds += value;
    }
    return _toMinutes(seconds);
  }

  /// 计算本周每天的数据
  static List<int> _calculateWeeklyData(
    Map<String, int> secondsByDay,
    DateTime weekStart,
  ) => [
    for (var i = 0; i < 7; i++)
      _toMinutes(
        secondsByDay[_getDateKey(
              DateTime(weekStart.year, weekStart.month, weekStart.day + i),
            )] ??
            0,
      ),
  ];

  /// 生成成就
  static List<Achievement> _generateAchievements(
    List<MeditationSession> sessions,
    int streakDays,
    int totalMinutes,
    int completedSessions,
    AppLocalizations localizations,
  ) {
    final achievements = <Achievement>[];
    final sessionTypes = sessions.map((s) => s.type).toSet();
    final maxSessionDuration = sessions.isNotEmpty
        ? sessions
                  .map((s) => s.actualDuration)
                  .reduce((a, b) => a > b ? a : b) ~/
              60
        : 0;

    for (final achievement in AchievementDefinitions.getDefaultAchievements(
      localizations,
    )) {
      bool isEarned = false;
      DateTime? earnedDate;

      switch (achievement.id) {
        case 'first_meditation':
          isEarned = completedSessions > 0;
          if (isEarned) earnedDate = sessions.first.startTime;
          break;
        case 'week_streak':
          isEarned = streakDays >= 7;
          break;
        case 'focus_master':
          isEarned = maxSessionDuration >= 30;
          break;
        case 'meditation_expert':
          isEarned = totalMinutes >= 600; // 10小时
          break;
        case 'consistency_champion':
          isEarned = streakDays >= 30;
          break;
        case 'variety_seeker':
          isEarned = sessionTypes.length >= 5;
          break;
      }

      achievements.add(
        achievement.copyWith(isEarned: isEarned, earnedDate: earnedDate),
      );
    }

    return achievements;
  }

  /// 生成月度记录：当月每天一条，其他月份只包含有数据的日期
  static List<MeditationDayRecord> _generateMonthlyRecords(
    List<MeditationSession> sessions,
    Map<String, int> secondsByDay,
    DateTime now,
  ) {
    final sessionCounts = <String, int>{};
    for (final session in sessions) {
      sessionCounts.update(
        _getDateKey(session.startTime),
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }

    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final days = {
      for (var day = 1; day <= daysInMonth; day++)
        _getDateKey(DateTime(now.year, now.month, day)),
      ...sessionCounts.keys,
      ...secondsByDay.keys,
    }.toList()..sort();

    return [
      for (final day in days)
        MeditationDayRecord(
          date: _parseDateKeyLocal(day),
          sessionCount: sessionCounts[day] ?? 0,
          totalMinutes: _toMinutes(secondsByDay[day] ?? 0),
          hasSession:
              sessionCounts.containsKey(day) || (secondsByDay[day] ?? 0) > 0,
        ),
    ];
  }

  /// 获取日期键
  static String _getDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// 获取空统计数据
  static MeditationStatistics _getEmptyStatistics() {
    return const MeditationStatistics(
      streakDays: 0,
      weeklyMinutes: 0,
      totalSessions: 0,
      totalMinutes: 0,
      averageRating: 0.0,
      completedSessions: 0,
      weeklyData: [0, 0, 0, 0, 0, 0, 0],
      achievements: [],
      monthlyRecords: [],
    );
  }

  static Map<String, int> _recordedSecondsByDay(
    List<MeditationSession> sessions,
  ) {
    final result = <String, int>{};
    for (final session in sessions) {
      if (session.actualDuration <= 0) continue;
      result.update(
        _getDateKey(session.startTime),
        (seconds) => seconds + session.actualDuration,
        ifAbsent: () => session.actualDuration,
      );
    }
    return result;
  }

  static const String _legacyDailyStatsPrefix = 'daily_stats_';

  /// 每天的收听秒数。
  ///
  /// 旧版本会漏记会话时长，另存了一份每日累计。升级后不再写入这份数据，
  /// 但仍用它补上历史差额，避免用户以前的总时长变少；只补时长，不增加次数。
  static Future<Map<String, int>> _secondsByDay(
    List<MeditationSession> sessions,
  ) async {
    final result = _recordedSecondsByDay(sessions);

    final legacy = kIsWeb
        ? await WebStorageHelper.getPreferencesByPrefix(_legacyDailyStatsPrefix)
        : await DatabaseHelper.getPreferencesByPrefix(_legacyDailyStatsPrefix);
    for (final MapEntry(:key, :value) in legacy.entries) {
      try {
        final day = key.substring(_legacyDailyStatsPrefix.length);
        _parseDateKeyLocal(day); // 键格式不对时跳过
        final stats = DailyMeditationStats.fromJson(value);
        // 只和旧版本当时已有的会话比较，升级当天新增的会话照常累加
        final recorded = sessions
            .where(
              (s) =>
                  _getDateKey(s.startTime) == day &&
                  !s.startTime.isAfter(stats.lastUpdated),
            )
            .fold(0, (sum, s) => sum + s.actualDuration);
        final missing = stats.totalDurationSeconds - recorded;
        if (missing > 0) {
          result.update(day, (s) => s + missing, ifAbsent: () => missing);
        }
      } catch (e) {
        debugPrint('Error parsing legacy daily stats $key: $e');
      }
    }
    return result;
  }

  /// 删除 [session] 后，从旧版每日累计里扣掉它的时长。
  /// 否则差额会把刚删除的时长又补回总数；当天记录删光后整份累计一起删除。
  static Future<void> removeFromLegacyStats(MeditationSession session) async {
    final day = _getDateKey(session.startTime);
    final key = '$_legacyDailyStatsPrefix$day';
    final value = kIsWeb
        ? await WebStorageHelper.getPreference(key)
        : await DatabaseHelper.getPreference(key);
    if (value == null || value.isEmpty) return;

    final DailyMeditationStats stats;
    try {
      stats = DailyMeditationStats.fromJson(value);
    } catch (e) {
      debugPrint('Error parsing legacy daily stats $key: $e');
      return;
    }
    final sessions = kIsWeb
        ? await WebStorageHelper.getAllMeditationSessions()
        : (await DatabaseHelper.getAllMeditationSessions())
              .map(MeditationSession.fromMap)
              .toList();
    final remaining = stats.totalDurationSeconds - session.actualDuration;
    final hasOthers = sessions.any(
      (s) => s.actualDuration > 0 && _getDateKey(s.startTime) == day,
    );

    // 升级后才产生的会话没有计入这份累计
    if (hasOthers && session.startTime.isAfter(stats.lastUpdated)) return;
    if (!hasOthers || remaining <= 0) {
      if (kIsWeb) {
        await WebStorageHelper.setPreference(key, '');
      } else {
        await DatabaseHelper.deletePreference(key);
      }
      return;
    }
    final updated = DailyMeditationStats(
      date: stats.date,
      totalDurationSeconds: remaining,
      sessionCount: stats.sessionCount,
      mediaIds: stats.mediaIds,
      soundEffects: stats.soundEffects,
      lastUpdated: stats.lastUpdated,
    ).toJson();
    if (kIsWeb) {
      await WebStorageHelper.setPreference(key, updated);
    } else {
      await DatabaseHelper.setPreference(key, updated);
    }
  }

  /// 刷新统计数据缓存
  static Future<void> refreshStatistics() async {
    try {
      // 这里可以添加缓存清理逻辑
      debugPrint('Statistics cache refreshed');
    } catch (e) {
      debugPrint('Error refreshing statistics cache: $e');
    }
  }

  /// 获取特定日期范围的统计数据
  static Future<MeditationStatistics> getStatisticsForDateRange(
    DateTime start,
    DateTime end, [
    AppLocalizations? localizations,
  ]) async {
    try {
      List<MeditationSession> allSessions;

      if (kIsWeb) {
        allSessions = await WebStorageHelper.getAllMeditationSessions();
      } else {
        // 从数据库获取原始数据并转换为实体
        final rawSessions = await DatabaseHelper.getAllMeditationSessions();
        allSessions = rawSessions
            .map((data) => MeditationSession.fromMap(data))
            .toList();
      }

      // 过滤指定日期范围的会话
      final filteredSessions = allSessions.where((session) {
        final sessionDate = DateTime(
          session.startTime.year,
          session.startTime.month,
          session.startTime.day,
        );
        final startDate = DateTime(start.year, start.month, start.day);
        final endDate = DateTime(end.year, end.month, end.day);
        return !sessionDate.isBefore(startDate) &&
            !sessionDate.isAfter(endDate);
      }).toList();

      // 基于过滤后的会话计算统计数据
      final secondsByDay = _recordedSecondsByDay(filteredSessions);
      final totalSessions = filteredSessions.length;
      final totalMinutes = _toMinutes(
        filteredSessions.fold(0, (sum, s) => sum + s.actualDuration),
      );
      final averageRating = filteredSessions.isNotEmpty
          ? filteredSessions.fold<double>(
                  0,
                  (sum, session) => sum + session.rating,
                ) /
                filteredSessions.length
          : 0.0;
      final completedSessions = filteredSessions
          .where((session) => session.isCompleted)
          .length;

      return MeditationStatistics(
        streakDays: _calculateStreakDays({
          for (final session in filteredSessions)
            _getDateKey(session.startTime),
        }),
        weeklyMinutes: totalMinutes,
        totalSessions: totalSessions,
        totalMinutes: totalMinutes,
        averageRating: averageRating,
        completedSessions: completedSessions,
        weeklyData: _calculateWeeklyData(secondsByDay, start),
        achievements: localizations != null
            ? _generateAchievements(
                filteredSessions,
                0,
                totalMinutes,
                completedSessions,
                localizations,
              )
            : <Achievement>[],
        monthlyRecords: _generateMonthlyRecords(
          filteredSessions,
          secondsByDay,
          end,
        ),
      );
    } catch (e) {
      debugPrint('Error getting statistics for date range: $e');
      return _getEmptyStatistics();
    }
  }
}
