import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/theme/app_theme.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  test('深色主题的文字与底色对比度不低于 4.5', () {
    final theme = AppTheme.darkTheme;
    final colors = theme.colorScheme;
    final snackText = theme.snackBarTheme.contentTextStyle!.color!;
    final pairs = {
      '卡片上的主色文字': (colors.primary, colors.surface),
      '页面上的主色文字': (colors.primary, theme.scaffoldBackgroundColor),
      '主色按钮上的文字': (colors.onPrimary, colors.primary),
      '选中的底栏文字': (
        theme.bottomNavigationBarTheme.selectedItemColor!,
        theme.bottomNavigationBarTheme.backgroundColor!,
      ),
      '操作提示条': (snackText, colors.primary),
      '错误提示条': (snackText, colors.error),
      '分类标签': (colors.onSecondary, colors.secondary),
      '对话框主按钮': (AppTheme.darkOnPrimary, const Color(0xFF32B8C6)),
    };
    pairs.forEach((name, pair) {
      expect(
        _contrast(pair.$1, pair.$2),
        greaterThanOrEqualTo(4.5),
        reason: name,
      );
    });
  });

  test('白字渐变的起始色足够深', () {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      expect(
        _contrast(Colors.white, AppTheme.brandGradient(theme).first),
        greaterThanOrEqualTo(4.5),
      );
    }
  });
}
