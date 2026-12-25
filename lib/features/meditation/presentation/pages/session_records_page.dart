import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/database/database_helper.dart';
import '../../../../core/database/web_storage_helper.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/router/app_router.dart';
import '../../data/services/meditation_session_manager.dart';
import '../../domain/entities/meditation_session.dart';

/// 全部冥想记录，可以逐条删除
class SessionRecordsPage extends StatefulWidget {
  const SessionRecordsPage({super.key});

  @override
  State<SessionRecordsPage> createState() => _SessionRecordsPageState();
}

class _SessionRecordsPageState extends State<SessionRecordsPage> {
  List<MeditationSession>? _sessions;
  bool _loadFailed = false;
  late final StreamSubscription<void> _updates;

  @override
  void initState() {
    super.initState();
    _updates = MeditationSessionManager.dataUpdateStream.listen((_) => _load());
    _load();
  }

  @override
  void dispose() {
    _updates.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final all = kIsWeb
          ? await WebStorageHelper.getAllMeditationSessions()
          : (await DatabaseHelper.getAllMeditationSessions())
                .map(MeditationSession.fromMap)
                .toList();
      // 正在进行的会话还会继续写库，结束后才能删除，先不列出
      final currentId = MeditationSessionManager.currentSession?.id;
      final sessions = all.where((s) => s.id != currentId).toList()
        ..sort((a, b) => b.startTime.compareTo(a.startTime));
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
        _loadFailed = false;
      });
    } catch (e) {
      debugPrint('Error loading session records: $e');
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _delete(MeditationSession session) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.confirmDelete),
        content: Text(l10n.sessionRecordsDeleteMessage(session.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      // 删除成功后会通过 dataUpdateStream 刷新列表
      await MeditationSessionManager.deleteSession(session);
    } catch (e) {
      debugPrint('Error deleting session record: $e');
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.sessionRecordsDeleteFailed),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _subtitle(MeditationSession session) {
    final material = MaterialLocalizations.of(context);
    final time = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(session.startTime),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final minutes = (session.actualDuration + 59) ~/ 60; // 与统计页一致，向上取整
    return '${material.formatMediumDate(session.startTime)} $time · '
        '${AppLocalizations.of(context)!.statsMinutesFormat(minutes)}';
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_loadFailed) return Center(child: Text(l10n.sessionRecordsLoadFailed));
    final sessions = _sessions;
    if (sessions == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (sessions.isEmpty) return Center(child: Text(l10n.sessionRecordsEmpty));

    return ListView.builder(
      // 底部留白，避免最后几条的删除按钮被悬浮播放器挡住
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: sessions.length,
      itemBuilder: (context, index) {
        final session = sessions[index];
        return ListTile(
          key: ValueKey(session.id),
          title: Text(
            session.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(_subtitle(session)),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: l10n.delete,
            onPressed: () => _delete(session),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.go(AppRouter.meditationHistory),
        ),
        title: Text(l10n.sessionRecords),
      ),
      body: _buildBody(l10n),
    );
  }
}
