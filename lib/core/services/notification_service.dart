import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  /// 插件只在 Android 和 iOS 上能按时间安排通知
  bool get isSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// 初始化通知服务
  Future<void> initialize() async {
    if (_isInitialized) return;

    // 初始化时区数据
    tz.initializeTimeZones();
    if (!isSupported) return;

    // Android 初始化设置
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@drawable/ic_notification');

    // iOS 初始化设置
    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );

    // 初始化设置
    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    // 初始化插件
    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onDidReceiveNotificationResponse,
    );

    _isInitialized = true;
    debugPrint('NotificationService initialized');
  }

  /// 处理通知点击事件
  void _onDidReceiveNotificationResponse(NotificationResponse response) {
    debugPrint('Notification clicked: ${response.payload}');
    // 这里可以处理通知点击后的导航逻辑
  }

  /// 请求通知权限
  Future<bool> requestPermissions() async {
    if (kIsWeb) {
      debugPrint('Web platform does not support local notifications');
      return false;
    }

    try {
      // Android 权限处理
      if (Platform.isAndroid) {
        // 只请求一次：换插件再请求一遍，用户拒绝后系统会马上又弹一次
        return await Permission.notification.request().isGranted;
      }

      // iOS 权限处理
      if (Platform.isIOS) {
        final bool? result = await _flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true);

        debugPrint('iOS notification permission: $result');
        return result == true;
      }

      return true;
    } catch (e) {
      debugPrint('Error requesting notification permissions: $e');
      return false;
    }
  }

  /// 打开系统里本应用的设置页，打不开时返回 false
  Future<bool> openSystemSettings() => openAppSettings();

  /// 检查通知权限状态
  Future<bool> areNotificationsEnabled() async {
    if (kIsWeb) return false;

    try {
      if (Platform.isAndroid) {
        final notificationStatus = await Permission.notification.status;

        debugPrint('Checking permissions - Notification: $notificationStatus');

        return notificationStatus == PermissionStatus.granted;
      }

      if (Platform.isIOS) {
        final bool? result = await _flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.checkPermissions()
            .then((permissions) => permissions?.isEnabled);

        return result == true;
      }

      return true;
    } catch (e) {
      debugPrint('Error checking notification permissions: $e');
      return false;
    }
  }

  /// 安排每周重复的通知，失败时抛出异常
  Future<void> scheduleRepeatingNotification({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
    required List<int> weekdays, // 1=Monday, 7=Sunday
    required NotificationDetails notificationDetails,
    String? payload,
  }) async {
    if (!_isInitialized) {
      throw StateError('NotificationService not initialized');
    }

    final now = DateTime.now();
    for (final (index, weekday) in weekdays.indexed) {
      final daysAhead = (weekday - now.weekday) % 7;
      DateTime at(int days) =>
          DateTime(now.year, now.month, now.day + days, time.hour, time.minute);
      var scheduledDate = at(daysAhead);
      if (scheduledDate.isBefore(now)) scheduledDate = at(daysAhead + 7);

      // 使用非精确定时，不需要精确闹钟权限
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        id + index,
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        notificationDetails,
        payload: payload,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    debugPrint('Repeating notifications scheduled for weekdays: $weekdays');
  }

  /// 取消指定通知
  Future<void> cancelNotification(int id) async {
    try {
      await _flutterLocalNotificationsPlugin.cancel(id);
      debugPrint('Notification cancelled: $id');
    } catch (e) {
      debugPrint('Error cancelling notification: $e');
    }
  }

  /// 取消所有通知
  Future<void> cancelAllNotifications() async {
    try {
      await _flutterLocalNotificationsPlugin.cancelAll();
      debugPrint('All notifications cancelled');
    } catch (e) {
      debugPrint('Error cancelling all notifications: $e');
    }
  }

  /// 获取待发送的通知列表
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    try {
      return await _flutterLocalNotificationsPlugin
          .pendingNotificationRequests();
    } catch (e) {
      debugPrint('Error getting pending notifications: $e');
      return [];
    }
  }

  /// 创建冥想提醒通知详情
  NotificationDetails createMeditationReminderDetails({
    bool enableSound = true,
    bool enableVibration = true,
    String channelName = '冥想提醒',
    String channelDescription = '按设定时间提醒您冥想',
  }) {
    // Android 8 起，声音和振动在渠道创建后就不能再改，所以每种组合各用一个渠道
    final channelId = [
      'meditation_reminders',
      if (!enableSound) 'no_sound',
      if (!enableVibration) 'no_vibration',
    ].join('_');

    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        showWhen: false,
        styleInformation: const BigTextStyleInformation(''),
        enableVibration: enableVibration,
        playSound: enableSound,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: enableSound,
        sound: enableSound ? 'default' : null,
      ),
    );
  }

  /// 获取系统时区
  static String getCurrentTimeZone() {
    return tz.local.name;
  }

  /// 清理服务资源
  void dispose() {
    _isInitialized = false;
  }
}
