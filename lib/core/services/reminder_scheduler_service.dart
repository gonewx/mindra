import 'package:flutter/foundation.dart';
import '../../features/goals/data/services/goal_service.dart';
import '../../features/goals/domain/entities/user_goal.dart';
import '../constants/weekday.dart';
import '../localization/app_localizations.dart';
import '../theme/theme_provider.dart';
import 'notification_service.dart';

/// 提醒调度服务
/// 负责管理和调度所有冥想提醒
class ReminderSchedulerService {
  static final ReminderSchedulerService _instance =
      ReminderSchedulerService._internal();
  factory ReminderSchedulerService() => _instance;
  ReminderSchedulerService._internal();

  final NotificationService _notificationService = NotificationService();

  /// 提醒通知的基础ID
  static const int _baseReminderId = 1000;

  /// 当前平台能否按时间发送提醒
  bool get isSupported => _notificationService.isSupported;

  /// 初始化提醒调度服务，并按已保存的设置重新安排提醒
  Future<void> initialize() async {
    await _notificationService.initialize();
    await refresh();
  }

  /// 按已保存的设置重新安排提醒，例如启动时或切换语言后
  Future<void> refresh() async {
    try {
      await updateReminderSettings(await GoalService.getGoal());
    } catch (e) {
      debugPrint('Error rescheduling reminders: $e');
    }
  }

  /// 按 [goal] 重新安排提醒，安排失败时抛出异常
  Future<void> updateReminderSettings(UserGoal goal) async {
    if (!isSupported) return;
    await _notificationService.initialize();

    // 每个星期几占用一个 ID
    for (int i = 0; i < 7; i++) {
      await _notificationService.cancelNotification(_baseReminderId + i);
    }

    if (!goal.isReminderEnabled || goal.reminderDays.isEmpty) return;
    if (!await checkNotificationPermissions()) {
      debugPrint('Notification permissions not granted');
      return;
    }

    final l10n = AppLocalizations.forLocale(
      await ThemeProvider.loadSavedLocale(),
    );
    await _notificationService.scheduleRepeatingNotification(
      id: _baseReminderId,
      title: l10n.reminderNotificationTitle,
      body: l10n.reminderNotificationBody(goal.getDailyGoalText(l10n)),
      time: goal.reminderTime,
      weekdays: goal.reminderDays.flutterWeekdays,
      payload: 'meditation_reminder',
      notificationDetails: _notificationService.createMeditationReminderDetails(
        enableSound: goal.enableSound,
        enableVibration: goal.enableVibration,
        channelName: l10n.reminderChannelName,
        channelDescription: l10n.reminderChannelDescription,
      ),
    );
  }

  /// 请求通知权限
  Future<bool> requestNotificationPermissions() =>
      _notificationService.requestPermissions();

  /// 检查通知权限状态
  Future<bool> checkNotificationPermissions() =>
      _notificationService.areNotificationsEnabled();

  /// 打开系统里本应用的设置页，打不开时返回 false
  Future<bool> openSystemSettings() =>
      _notificationService.openSystemSettings();
}
