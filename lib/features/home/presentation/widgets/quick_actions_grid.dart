import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../player/services/global_player_service.dart';
import '../../../player/services/media_unavailable_exception.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../shared/widgets/animated_action_button.dart';
import '../../../../shared/widgets/timer_dialog.dart';

class QuickActionsGrid extends StatelessWidget {
  final double spacing;

  const QuickActionsGrid({
    super.key,
    this.spacing = ThemeProvider.defaultCardSpacing,
  });

  Future<void> _startMeditation(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final l10n = AppLocalizations.of(context)!;
    try {
      if (await getIt<GlobalPlayerService>().startMeditation()) {
        router.go(AppRouter.player);
      } else {
        router.go(AppRouter.mediaLibrary);
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.startMeditationNoMaterials),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on MediaUnavailableException {
      // 提示已由应用统一弹出
      router.go(AppRouter.player);
    } catch (e) {
      debugPrint('Failed to start meditation: $e');
      router.go(AppRouter.player);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final actions = [
      AnimatedActionButton(
        icon: Icons.play_arrow_rounded,
        label: l10n.quickActionStartMeditation,
        isPrimary: true,
        onTap: () => _startMeditation(context),
      ),
      AnimatedActionButton(
        icon: Icons.music_note_rounded,
        label: l10n.quickActionBrowseMedia,
        onTap: () => context.go(AppRouter.mediaLibrary),
      ),
      AnimatedActionButton(
        icon: Icons.show_chart_rounded,
        label: l10n.quickActionViewProgress,
        onTap: () => context.go(AppRouter.meditationHistory),
      ),
      AnimatedActionButton(
        icon: Icons.schedule_rounded,
        label: l10n.quickActionTimedMeditation,
        onTap: () => TimerDialog.show(
          context,
          onTimerSet: () {
            // 设置定时器后跳转到播放器
            context.go('/player');
          },
        ),
      ),
    ];

    // 使用简单可靠的响应式布局，避免复杂计算和溢出问题
    return LayoutBuilder(
      builder: (context, constraints) {
        // 简单的响应式逻辑，避免复杂计算
        final screenWidth = constraints.maxWidth;
        final isWideScreen = screenWidth > 600;

        if (isWideScreen) {
          // 宽屏使用 Wrap 布局，更灵活
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: actions.map((action) {
              return SizedBox(
                width: (screenWidth - spacing * 2) / 3, // 三列布局
                child: action,
              );
            }).toList(),
          );
        } else {
          // 窄屏使用固定的 GridView，避免计算错误
          return GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            childAspectRatio: 2.3, // 增大比例使卡片更矮
            children: actions,
          );
        }
      },
    );
  }
}
