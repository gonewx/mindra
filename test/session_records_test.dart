import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/constants/media_category.dart';
import 'package:mindra/core/database/database_helper.dart';
import 'package:mindra/core/localization/app_localizations.dart';
import 'package:mindra/features/media/domain/entities/media_item.dart';
import 'package:mindra/features/meditation/data/services/meditation_session_manager.dart';
import 'package:mindra/features/meditation/data/services/meditation_statistics_service.dart';
import 'package:mindra/features/meditation/domain/entities/meditation_session.dart';
import 'package:mindra/features/meditation/presentation/pages/session_records_page.dart';
import 'package:mindra/features/settings/presentation/widgets/clear_data_dialog.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final roots = <Directory>[];
  final l10n = AppLocalizations.forLocale(const Locale('en', 'US'));
  final day = DateTime.now().subtract(const Duration(days: 3));

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    final root = Directory.systemTemp.createTempSync('mindra_records_');
    roots.add(root);
    await databaseFactory.setDatabasesPath(root.path);
    await DatabaseHelper.closeDatabase();
    await MeditationSessionManager.discardAll();
  });

  tearDown(DatabaseHelper.closeDatabase);

  // 每条用例后就删目录的话，还在后台打开数据库的代码会退到真实的 ~/.mindra
  tearDownAll(() {
    for (final root in roots) {
      root.deleteSync(recursive: true);
    }
  });

  Future<MeditationSession> insert(
    String id,
    int seconds, {
    DateTime? start,
  }) async {
    final session = MeditationSession(
      id: id,
      mediaItemId: 'm',
      title: 'title-$id',
      duration: 600,
      actualDuration: seconds,
      startTime: start ?? day,
      type: SessionType.meditation,
      isCompleted: true,
      defaultImageIndex: 1,
    );
    await DatabaseHelper.insertMeditationSession(session.toMap());
    return session;
  }

  String key(DateTime d) =>
      'daily_stats_${d.year}-${'${d.month}'.padLeft(2, '0')}-'
      '${'${d.day}'.padLeft(2, '0')}';

  Future<void> legacy(int seconds) => DatabaseHelper.setPreference(
    key(day),
    DailyMeditationStats(
      date: day,
      totalDurationSeconds: seconds,
      sessionCount: 2,
      mediaIds: const [],
      soundEffects: const [],
      lastUpdated: day.add(const Duration(minutes: 30)),
    ).toJson(),
  );

  Future<int> totalMinutes() async =>
      (await MeditationStatisticsService.getStatistics()).totalMinutes;

  test('删除一条记录，旧版累计不会把它的时长补回来', () async {
    final a = await insert('a', 300);
    final b = await insert('b', 120);
    await legacy(600); // 旧版漏记了 180 秒
    expect(await totalMinutes(), 10);

    await MeditationSessionManager.deleteSession(a);
    expect(await totalMinutes(), 5);

    await MeditationSessionManager.deleteSession(b);
    expect(await totalMinutes(), 0);
    expect(await DatabaseHelper.getPreference(key(day)), isNull);
  });

  test('删除升级后新增的记录，不动旧版累计', () async {
    await insert('a', 300);
    final later = await insert(
      'b',
      120,
      start: day.add(const Duration(minutes: 31)),
    );
    await legacy(300);
    // 跨日时这条记录落在第二天，累计同样不受影响
    await MeditationSessionManager.deleteSession(later);
    expect(await totalMinutes(), 5);
  });

  test('进行中的会话不能删除', () async {
    await MeditationSessionManager.startSession(
      mediaItem: MediaItem(
        id: 'm',
        title: 't',
        filePath: '/m.mp3',
        type: MediaType.audio,
        category: MediaCategory.meditation,
        duration: 60,
        createdAt: DateTime(2026),
        sortIndex: 0,
      ),
      sessionType: SessionType.meditation,
    );
    await expectLater(
      MeditationSessionManager.deleteSession(
        MeditationSessionManager.currentSession!,
      ),
      throwsStateError,
    );
    await MeditationSessionManager.discardAll();
  });

  Widget host(Widget child) => MaterialApp(
    locale: const Locale('en', 'US'),
    supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: child,
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('记录页：取消不删，确认后只删这一条', (tester) async {
    await tester.runAsync(() async {
      await insert('a', 300);
      await insert('b', 120);
    });
    await tester.pumpWidget(host(const SessionRecordsPage()));
    await settle(tester);
    final deleteA = find.descendant(
      of: find.widgetWithText(ListTile, 'title-a'),
      matching: find.byIcon(Icons.delete_outline),
    );

    await tester.tap(deleteA);
    await settle(tester);
    await tester.tap(find.text(l10n.cancel));
    await settle(tester);
    expect(find.text('title-a'), findsOneWidget);

    await tester.tap(deleteA);
    await settle(tester);
    await tester.tap(find.text(l10n.delete));
    await settle(tester);
    expect(find.text('title-a'), findsNothing);
    expect(find.text('title-b'), findsOneWidget);
  });

  testWidgets('清除确认框：勾选后才能清除，失败时留在原处并可重试', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      host(
        Scaffold(
          body: ClearDataDialog(
            onClear: () async {
              calls++;
              throw Exception('disk');
            },
          ),
        ),
      ),
    );
    await settle(tester);
    final button = find.widgetWithText(TextButton, l10n.clearAllData);
    await tester.tap(button);
    await tester.pump();
    expect(calls, 0);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
    await tester.pump();
    expect(calls, 1);
    expect(find.text(l10n.clearAllDataFailed), findsOneWidget);
    expect(tester.widget<TextButton>(button).onPressed, isNotNull);
  });
}
