import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindra/core/di/injection_container.dart';
import 'package:mindra/core/localization/app_localizations.dart';
import 'package:mindra/core/router/app_router.dart';
import 'package:mindra/features/player/services/global_player_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_audio_platform.dart';

/// 用真实的底栏外壳验证安卓返回键
void main() {
  late GoRouter router;
  var exited = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FakeAudioPlatform.install();
    getIt.registerSingleton<GlobalPlayerService>(GlobalPlayerService());
    exited = false;

    GoRoute page(String path, {List<RouteBase> routes = const []}) => GoRoute(
      path: path,
      routes: routes,
      pageBuilder: (_, state) =>
          NoTransitionPage<void>(key: state.pageKey, child: Text('page:$path')),
    );
    router = GoRouter(
      routes: [
        ShellRoute(
          builder: (_, _, child) => MainScaffold(child: child),
          routes: [
            page(AppRouter.home),
            page(AppRouter.mediaLibrary),
            page(AppRouter.player),
            page(AppRouter.meditationHistory),
            page(AppRouter.settings, routes: [page('privacy-policy')]),
          ],
        ),
      ],
    );
  });

  tearDown(() => getIt.unregister<GlobalPlayerService>());

  Future<void> pump(WidgetTester tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exited = true;
        return null;
      },
    );
    await tester.pumpWidget(
      MaterialApp.router(
        locale: const Locale('en', 'US'),
        supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> go(WidgetTester tester, String location) async {
    router.go(location);
    await settle(tester);
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  testWidgets('播放页按返回回到上一页，最后从首页退出', (tester) async {
    await pump(tester);
    await go(tester, AppRouter.mediaLibrary);
    await go(tester, '${AppRouter.player}?mediaId=1');

    await back(tester);
    expect(find.text('page:/media'), findsOneWidget);
    await back(tester);
    expect(find.text('page:/'), findsOneWidget);
    expect(exited, isFalse);
    await back(tester);
    expect(exited, isTrue);
  });

  testWidgets('来回切换标签后，不会在同样的页面间反复返回', (tester) async {
    await pump(tester);
    for (var i = 0; i < 3; i++) {
      await go(tester, AppRouter.mediaLibrary);
      await go(tester, AppRouter.player);
    }
    await back(tester);
    expect(find.text('page:/media'), findsOneWidget);
    await back(tester);
    expect(find.text('page:/'), findsOneWidget);
  });

  testWidgets('隐私政策页：底栏“首页”可用，返回键回到设置页', (tester) async {
    await pump(tester);
    await go(tester, AppRouter.settings);
    await go(tester, AppRouter.privacyPolicy);
    await back(tester);
    expect(find.text('page:/settings'), findsOneWidget);

    await go(tester, AppRouter.privacyPolicy);
    await tester.tap(find.byIcon(Icons.person));
    await settle(tester);
    expect(find.text('page:privacy-policy'), findsNothing);

    await go(tester, AppRouter.privacyPolicy);
    await tester.tap(find.byIcon(Icons.home));
    await settle(tester);
    expect(find.text('page:/'), findsOneWidget);
  });
}
