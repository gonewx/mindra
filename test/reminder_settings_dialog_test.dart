import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/constants/weekday.dart';
import 'package:mindra/core/database/database_helper.dart';
import 'package:mindra/core/localization/app_localizations.dart';
import 'package:mindra/core/services/notification_service.dart';
import 'package:mindra/core/services/reminder_scheduler_service.dart';
import 'package:mindra/features/goals/data/services/goal_service.dart';
import 'package:mindra/features/goals/domain/entities/user_goal.dart';
import 'package:mindra/features/meditation/presentation/widgets/reminder_settings_dialog.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeReminders implements ReminderSchedulerService {
  _FakeReminders({
    this.granted = true,
    this.isSupported = true,
    this.failure,
    this.grantInSettings = false,
  });

  bool granted;
  final bool grantInSettings;
  final Object? failure;
  var openedSettings = false;
  final scheduled = <UserGoal>[];

  @override
  final bool isSupported;

  @override
  Future<bool> requestNotificationPermissions() async => granted;

  @override
  Future<bool> checkNotificationPermissions() async => granted;

  @override
  Future<bool> openSystemSettings() async {
    openedSettings = true;
    granted = grantInSettings;
    return true;
  }

  @override
  Future<void> updateReminderSettings(UserGoal goal) async {
    if (failure != null) throw failure!;
    scheduled.add(goal);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory root;

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    await DatabaseHelper.closeDatabase();
    root = Directory.systemTemp.createTempSync('mindra_reminder_');
    await databaseFactory.setDatabasesPath(root.path);
  });

  tearDown(() async {
    await DatabaseHelper.closeDatabase();
    root.deleteSync(recursive: true);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester,
    _FakeReminders reminders, {
    UserGoal? goal,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en', 'US'),
        supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => ReminderSettingsDialog(
                  currentGoal: goal ?? UserGoal.defaultGoal(),
                  reminderService: reminders,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  /// 数据库读写需要真实时间，按条件等，不写死时长
  Future<void> waitFor(WidgetTester tester, bool Function() condition) async {
    for (var i = 0; i < 50 && !condition(); i++) {
      await settle(tester);
    }
    expect(condition(), isTrue);
  }

  final l10n = AppLocalizations.forLocale(const Locale('en', 'US'));

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text(l10n.actionSave));
    await settle(tester);
  }

  Future<UserGoal> savedGoal(WidgetTester tester) async =>
      (await tester.runAsync(GoalService.getGoal))!;

  testWidgets('新用户（默认目标）可以取消某一天并保存', (tester) async {
    final reminders = _FakeReminders();
    await open(tester, reminders);
    await tester.tap(find.byType(Switch).first);
    await settle(tester);
    await tester.ensureVisible(find.text(l10n.weekdaysMonday));
    await tester.tap(find.text(l10n.weekdaysMonday));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await save(tester);
    await waitFor(
      tester,
      () => find.byType(ReminderSettingsDialog).evaluate().isEmpty,
    );

    expect(reminders.scheduled.single.reminderDays, hasLength(6));
    final goal = await savedGoal(tester);
    expect(goal.isReminderEnabled, isTrue);
    expect(goal.reminderDays, isNot(contains(Weekday.monday)));
  });

  testWidgets('一天都不选时不能保存，并说明原因', (tester) async {
    final reminders = _FakeReminders();
    await open(
      tester,
      reminders,
      goal: UserGoal.defaultGoal().copyWith(
        isReminderEnabled: true,
        reminderDays: [Weekday.friday],
      ),
    );
    await tester.ensureVisible(find.text(l10n.weekdaysFriday));
    await tester.tap(find.text(l10n.weekdaysFriday));
    await settle(tester);
    expect(find.text(l10n.remindersSelectOneDay), findsOneWidget);
    await save(tester);
    expect(reminders.scheduled, isEmpty);
  });

  for (final grants in [true, false]) {
    testWidgets('权限被拒后去系统设置，回来时已允许=$grants', (tester) async {
      final reminders = _FakeReminders(granted: false, grantInSettings: grants);
      await open(tester, reminders);
      await tester.tap(find.byType(Switch).first);
      await settle(tester);
      await save(tester);
      await tester.tap(find.text(l10n.actionGoToSettings));
      await settle(tester);
      expect(reminders.openedSettings, isTrue);
      expect(reminders.scheduled, isEmpty); // 还没回来，不能先当作成功

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await waitFor(
        tester,
        () => find
            .text(
              grants
                  ? l10n.remindersSettingsSaved
                  : l10n.remindersPermissionMissing,
            )
            .evaluate()
            .isNotEmpty,
      );

      expect((await savedGoal(tester)).isReminderEnabled, grants);
      expect(reminders.scheduled, hasLength(grants ? 1 : 0));
      expect(
        find.text(l10n.remindersPermissionMissing),
        grants ? findsNothing : findsOneWidget,
      );
      expect(
        find.text(l10n.remindersSettingsSaved),
        grants ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('安排失败时提示失败，设置不会存成“已开启”', (tester) async {
    await open(tester, _FakeReminders(failure: StateError('boom')));
    await tester.tap(find.byType(Switch).first);
    await settle(tester);
    await save(tester);
    await waitFor(
      tester,
      () => find.textContaining('Save failed').evaluate().isNotEmpty,
    );
    expect(find.text(l10n.remindersSettingsSaved), findsNothing);
    expect((await savedGoal(tester)).isReminderEnabled, isFalse);
  });

  testWidgets('不支持的平台说明原因，不能开启', (tester) async {
    await open(tester, _FakeReminders(isSupported: false));
    expect(find.text(l10n.remindersUnsupported), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch).first).onChanged, isNull);
  });

  test('提醒日期：一天都没选不会变成周一，旧版中文能识别', () {
    final goal = UserGoal.defaultGoal();
    expect(
      UserGoal.fromJson(goal.copyWith(reminderDays: []).toJson()).reminderDays,
      isEmpty,
    );
    expect(UserGoal.fromMap({'reminder_days': '周二,周日'}).reminderDays, [
      Weekday.tuesday,
      Weekday.sunday,
    ]);
    expect(
      UserGoal.fromJson(goal.toJson()).reminderDays,
      WeekdayExtension.allWeekdays,
    );
  });

  test('声音和振动的每种组合各用一个通知渠道', () {
    final ids = {
      for (final sound in [true, false])
        for (final vibration in [true, false])
          NotificationService()
              .createMeditationReminderDetails(
                enableSound: sound,
                enableVibration: vibration,
                channelName: 'name',
                channelDescription: 'description',
              )
              .android!
              .channelId,
    };
    expect(ids, hasLength(4));
    expect(ids, contains('meditation_reminders'));
  });
}
