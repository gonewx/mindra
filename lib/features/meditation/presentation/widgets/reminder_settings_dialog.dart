import 'dart:async';

import 'package:flutter/material.dart';
import '../../../goals/domain/entities/user_goal.dart';
import '../../../goals/data/services/goal_service.dart';
import '../../../../core/services/reminder_scheduler_service.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/constants/weekday.dart';

class ReminderSettingsDialog extends StatefulWidget {
  final UserGoal? currentGoal;
  final Function(UserGoal goal)? onGoalUpdated;

  const ReminderSettingsDialog({
    super.key,
    this.currentGoal,
    this.onGoalUpdated,
    this.reminderService,
  });

  /// 仅供测试替换
  final ReminderSchedulerService? reminderService;

  @override
  State<ReminderSettingsDialog> createState() => _ReminderSettingsDialogState();
}

class _ReminderSettingsDialogState extends State<ReminderSettingsDialog> {
  late TimeOfDay _selectedReminderTime;
  bool _isReminderEnabled = true;
  bool _isLoading = false;
  late List<Weekday> _selectedDays;
  bool _permissionMissing = false;
  String? _saveError;
  bool _enableSound = true;
  bool _enableVibration = true;

  late final ReminderSchedulerService _reminderService =
      widget.reminderService ?? ReminderSchedulerService();

  @override
  void initState() {
    super.initState();
    _selectedReminderTime =
        widget.currentGoal?.reminderTime ?? const TimeOfDay(hour: 9, minute: 0);
    _isReminderEnabled =
        _reminderService.isSupported &&
        (widget.currentGoal?.isReminderEnabled ?? false);
    // 复制一份：默认目标里的列表是常量，不能直接增删
    _selectedDays = List.of(
      widget.currentGoal?.reminderDays ?? WeekdayExtension.allWeekdays,
    );
    _enableSound = widget.currentGoal?.enableSound ?? true;
    _enableVibration = widget.currentGoal?.enableVibration ?? true;
    if (_isReminderEnabled) _checkPermission();
  }

  Future<void> _checkPermission() async {
    final granted = await _reminderService.checkNotificationPermissions();
    if (mounted) setState(() => _permissionMissing = !granted);
  }

  /// 当前需要告诉用户的问题，没有则为 null
  String? _problem(AppLocalizations l10n) {
    if (!_reminderService.isSupported) return l10n.remindersUnsupported;
    if (!_isReminderEnabled) return _saveError;
    if (_selectedDays.isEmpty) return l10n.remindersSelectOneDay;
    if (_permissionMissing) return l10n.remindersPermissionMissing;
    return _saveError;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.9,
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.remindersSettingsTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 开启提醒
                    _buildReminderToggle(theme, l10n),
                    if (_problem(l10n) case final problem?) ...[
                      const SizedBox(height: 12),
                      Text(
                        problem,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),

                    // 提醒时间
                    if (_isReminderEnabled) ...[
                      _buildSectionTitle(
                        l10n.remindersTime,
                        Icons.access_time_outlined,
                        theme,
                      ),
                      const SizedBox(height: 12),
                      _buildTimeSelector(theme, l10n),
                      const SizedBox(height: 24),

                      // 提醒日期
                      _buildSectionTitle(
                        l10n.remindersDate,
                        Icons.calendar_today_outlined,
                        theme,
                      ),
                      const SizedBox(height: 12),
                      _buildDaySelector(theme, l10n),
                      const SizedBox(height: 24),

                      // 提醒方式
                      _buildSectionTitle(
                        l10n.remindersMethod,
                        Icons.notifications_outlined,
                        theme,
                      ),
                      const SizedBox(height: 12),
                      _buildNotificationOptions(theme, l10n),
                      const SizedBox(height: 24),
                    ],
                  ],
                ),
              ),
            ),

            // Fixed action buttons at bottom
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      l10n.cancel,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: _canSave ? _saveReminderSettings : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                theme.colorScheme.onPrimary,
                              ),
                            ),
                          )
                        : Text(l10n.actionSave),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _canSave =>
      !_isLoading &&
      _reminderService.isSupported &&
      !(_isReminderEnabled && _selectedDays.isEmpty);

  Widget _buildReminderToggle(ThemeData theme, AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.remindersEnable,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.remindersEnableDescription,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.remindersDelayNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: _isReminderEnabled,
            onChanged: _reminderService.isSupported
                ? (value) => setState(() => _isReminderEnabled = value)
                : null,
            activeColor: theme.colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, ThemeData theme) {
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildTimeSelector(ThemeData theme, AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.remindersTimeLabel,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_selectedReminderTime.hour.toString().padLeft(2, '0')}:${_selectedReminderTime.minute.toString().padLeft(2, '0')}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _selectTime,
              icon: Icon(Icons.access_time, size: 18),
              label: Text(l10n.remindersSelectTime),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.1,
                ),
                foregroundColor: theme.colorScheme.primary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDaySelector(ThemeData theme, AppLocalizations l10n) {
    final days = WeekdayExtension.allWeekdays;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.remindersSelectDates,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: days.map((day) {
              final isSelected = _selectedDays.contains(day);
              return InkWell(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedDays.remove(day);
                    } else {
                      _selectedDays.add(day);
                    }
                  });
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  constraints: BoxConstraints(minWidth: 60, maxWidth: 120),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    day.getDisplayName(context),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isSelected
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onSurface,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationOptions(ThemeData theme, AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.remindersMethodLabel,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 12),
          _buildNotificationOption(
            l10n.remindersSound,
            l10n.remindersSoundDescription,
            Icons.volume_up,
            _enableSound,
            theme,
            (value) {
              setState(() {
                _enableSound = value;
              });
            },
          ),
          const SizedBox(height: 8),
          _buildNotificationOption(
            l10n.remindersVibration,
            l10n.remindersVibrationDescription,
            Icons.vibration,
            _enableVibration,
            theme,
            (value) {
              setState(() {
                _enableVibration = value;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationOption(
    String title,
    String subtitle,
    IconData icon,
    bool isEnabled,
    ThemeData theme,
    ValueChanged<bool> onChanged,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: isEnabled
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurface.withValues(alpha: 0.4),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isEnabled
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Switch(
          value: isEnabled,
          onChanged: onChanged,
          activeColor: theme.colorScheme.primary,
        ),
      ],
    );
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedReminderTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              backgroundColor: Theme.of(context).colorScheme.surface,
              hourMinuteColor: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.1),
              hourMinuteTextColor: Theme.of(context).colorScheme.primary,
              dialHandColor: Theme.of(context).colorScheme.primary,
              dialTextColor: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedReminderTime) {
      setState(() {
        _selectedReminderTime = picked;
      });
    }
  }

  /// 确认有通知权限；被拒绝时引导去系统设置，回来后重新检查
  Future<bool> _ensurePermission(AppLocalizations l10n) async {
    if (await _reminderService.requestNotificationPermissions()) return true;
    if (!mounted) return false;

    final goToSettings = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.permissionsTitle),
        content: Text(l10n.permissionsDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.actionGoToSettings),
          ),
        ],
      ),
    );
    if (goToSettings != true) return false;

    final returned = Completer<void>();
    final listener = AppLifecycleListener(
      onResume: () {
        if (!returned.isCompleted) returned.complete();
      },
    );
    try {
      if (!await _reminderService.openSystemSettings()) return false;
      await returned.future;
      return await _reminderService.checkNotificationPermissions();
    } finally {
      listener.dispose();
    }
  }

  Future<void> _saveReminderSettings() async {
    if (_isLoading) return;
    final l10n = AppLocalizations.of(context)!;

    setState(() {
      _isLoading = true;
      _saveError = null;
    });

    try {
      if (_isReminderEnabled) {
        final granted = await _ensurePermission(l10n);
        if (!mounted) return;
        setState(() => _permissionMissing = !granted);
        if (!granted) return; // 没有权限就不保存，原因显示在对话框里
      }

      final updatedGoal = (await GoalService.getGoal()).copyWith(
        reminderTime: _selectedReminderTime,
        isReminderEnabled: _isReminderEnabled,
        reminderDays: _selectedDays,
        enableSound: _enableSound,
        enableVibration: _enableVibration,
        updatedAt: DateTime.now(),
      );

      // 先安排再保存：安排失败时不能留下“已开启”的设置
      await _reminderService.updateReminderSettings(updatedGoal);
      await GoalService.saveGoal(updatedGoal);

      // 通知回调
      widget.onGoalUpdated?.call(updatedGoal);

      // 显示成功消息
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isReminderEnabled
                  ? l10n.remindersSettingsSaved
                  : l10n.remindersDisabled,
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      // 对话框还开着，提示条会被遮住，所以直接写在对话框里
      if (mounted) {
        setState(() => _saveError = l10n.remindersSaveFailed(e.toString()));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}

// 显示提醒设置对话框的辅助函数
Future<void> showReminderSettingsDialog(
  BuildContext context, {
  UserGoal? currentGoal,
  Function(UserGoal goal)? onGoalUpdated,
}) async {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) {
      return ReminderSettingsDialog(
        currentGoal: currentGoal,
        onGoalUpdated: onGoalUpdated,
      );
    },
  );
}
