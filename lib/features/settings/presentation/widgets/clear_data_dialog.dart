import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/storage/media_file_store.dart';

/// 清除所有数据的确认框：勾选“无法撤销”后才能点清除，清除期间不能关闭。
/// 清除成功返回 true，取消返回 null 或 false。
class ClearDataDialog extends StatefulWidget {
  const ClearDataDialog({super.key, required this.onClear});

  final Future<void> Function() onClear;

  @override
  State<ClearDataDialog> createState() => _ClearDataDialogState();
}

class _ClearDataDialogState extends State<ClearDataDialog> {
  bool _acknowledged = false;
  bool _isClearing = false;
  bool _failed = false;

  Future<void> _clear() async {
    setState(() {
      _isClearing = true;
      _failed = false;
    });
    try {
      await widget.onClear();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Error clearing all data: $e');
      if (mounted) {
        setState(() {
          _isClearing = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: !_isClearing,
      child: AlertDialog(
        scrollable: true,
        title: Text(l10n.clearAllData),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.clearAllDataMessage),
            // 桌面端直接引用用户的原文件，这些文件不归应用管理
            if (!MediaFileStore.instance.managesImports) ...[
              const SizedBox(height: 8),
              Text(l10n.clearAllDataDesktopNote),
            ],
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                l10n.clearAllDataAcknowledge,
                style: theme.textTheme.bodyMedium,
              ),
              value: _acknowledged,
              onChanged: _isClearing
                  ? null
                  : (value) => setState(() => _acknowledged = value ?? false),
            ),
            if (_failed)
              Text(
                l10n.clearAllDataFailed,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _isClearing ? null : () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: _acknowledged && !_isClearing ? _clear : null,
            child: _isClearing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.clearAllData),
          ),
        ],
      ),
    );
  }
}
