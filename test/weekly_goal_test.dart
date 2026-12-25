import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/features/meditation/domain/entities/meditation_statistics.dart';

void main() {
  test('每周次数：周一到周日，跨月也算，不含上周和下周', () {
    MeditationDayRecord day(DateTime date, int count) => MeditationDayRecord(
      date: date,
      sessionCount: count,
      totalMinutes: count,
      hasSession: count > 0,
    );
    final statistics = MeditationStatistics(
      streakDays: 0,
      weeklyMinutes: 0,
      totalSessions: 0,
      totalMinutes: 0,
      averageRating: 0,
      completedSessions: 0,
      weeklyData: const [],
      achievements: const [],
      monthlyRecords: [
        day(DateTime(2026, 9, 27), 100), // 上周日
        day(DateTime(2026, 9, 28), 1), // 周一
        day(DateTime(2026, 10, 1), 2),
        day(DateTime(2026, 10, 4), 4), // 周日
        day(DateTime(2026, 10, 5), 100), // 下周一
      ],
    );
    expect(statistics.sessionsThisWeek(DateTime(2026, 9, 28)), 7);
    expect(statistics.sessionsThisWeek(DateTime(2026, 10, 4, 23, 59)), 7);
    expect(statistics.sessionsThisWeek(DateTime(2026, 10, 5)), 100);
  });
}
