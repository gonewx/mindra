import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/localization/app_localizations.dart';
import 'package:mindra/core/theme/theme_provider.dart';
import 'package:mindra/features/settings/presentation/pages/settings_page.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('“关于”页显示安装包的真实版本', (tester) async {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Mindra',
      packageName: 'com.gonewx.mindra.app',
      version: '1.2.3',
      buildNumber: '45',
      buildSignature: '',
    );
    tester.view.physicalSize = const Size(1080, 4000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: [Locale('en'), Locale('zh')],
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(body: SettingsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('About App'));
    await tester.pumpAndSettle();

    expect(find.text('1.2.3'), findsOneWidget);
  });
}
