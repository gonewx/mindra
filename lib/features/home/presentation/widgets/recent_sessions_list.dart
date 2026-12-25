import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import '../../../../core/router/app_router.dart';
import '../../../../shared/widgets/animated_media_card.dart';
import '../../../../features/meditation/domain/entities/meditation_session.dart';
import '../../../../features/meditation/data/services/meditation_session_manager.dart';
import '../../../../features/media/domain/entities/media_item.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/database/web_storage_helper.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/theme_provider.dart';
import 'package:flutter/foundation.dart';

// 组合会话和媒体信息的数据模型
class RecentSessionWithMedia {
  final MeditationSession session;
  final MediaItem? mediaItem;

  const RecentSessionWithMedia({required this.session, this.mediaItem});

  // 获取显示标题，优先使用媒体项目的最新标题
  String get displayTitle => mediaItem?.title ?? session.title;

  // 获取显示图片URL
  String get displayImageUrl {
    if (mediaItem?.thumbnailPath != null &&
        mediaItem!.thumbnailPath!.isNotEmpty) {
      return mediaItem!.thumbnailPath!;
    }
    return _getDefaultImageUrl(session.defaultImageIndex);
  }

  static String _getDefaultImageUrl(int imageIndex) {
    // 使用固定的图片索引从5张本地冥想图片中选择
    final validIndex = imageIndex.clamp(1, 5); // 确保索引在1-5范围内
    return 'assets/images/defaults/meditation_$validIndex.jpg';
  }
}

class RecentSessionsList extends StatefulWidget {
  final double spacing;

  const RecentSessionsList({
    super.key,
    this.spacing = ThemeProvider.defaultCardSpacing,
  });

  @override
  State<RecentSessionsList> createState() => _RecentSessionsListState();
}

class _RecentSessionsListState extends State<RecentSessionsList> {
  List<RecentSessionWithMedia> _recentSessions = [];
  bool _isLoading = true;
  StreamSubscription? _dataUpdateSubscription;
  StreamSubscription? _realTimeUpdateSubscription;

  @override
  void initState() {
    super.initState();
    _loadRecentSessions();

    // 监听数据更新
    _dataUpdateSubscription = MeditationSessionManager.dataUpdateStream.listen((
      _,
    ) {
      if (mounted) {
        _loadRecentSessions();
      }
    });

    // 监听实时进度更新
    _realTimeUpdateSubscription = MeditationSessionManager.realTimeUpdateStream
        .listen((updateData) {
          if (mounted) {
            _handleRealTimeUpdate(updateData);
          }
        });
  }

  @override
  void dispose() {
    _dataUpdateSubscription?.cancel();
    _realTimeUpdateSubscription?.cancel();
    super.dispose();
  }

  /// 处理实时进度更新
  void _handleRealTimeUpdate(Map<String, dynamic> updateData) {
    // 如果当前会话在最近会话列表中，更新其显示时长
    final sessionId = updateData['sessionId'] as String?;
    final actualDuration = updateData['actualDuration'] as int?;

    if (sessionId != null && actualDuration != null) {
      setState(() {
        // 查找并更新对应的会话项
        for (int i = 0; i < _recentSessions.length; i++) {
          if (_recentSessions[i].session.id == sessionId) {
            // 为了实时显示，我们创建一个临时的会话对象
            final updatedSession = _recentSessions[i].session.copyWith(
              actualDuration: actualDuration,
            );
            _recentSessions[i] = RecentSessionWithMedia(
              session: updatedSession,
              mediaItem: _recentSessions[i].mediaItem,
            );
            break;
          }
        }
      });
    }
  }

  Future<void> _loadRecentSessions() async {
    try {
      setState(() {
        _isLoading = true;
      });

      List<MeditationSession> sessions;

      if (kIsWeb) {
        sessions = await WebStorageHelper.getAllMeditationSessions();
      } else {
        final rawSessions = await DatabaseHelper.getAllMeditationSessions();
        sessions = rawSessions
            .map((data) => MeditationSession.fromMap(data))
            .toList();
      }

      // 按开始时间排序，取最近的3个
      sessions.sort((a, b) => b.startTime.compareTo(a.startTime));
      final recentSessions = sessions.take(3).toList();

      // 为每个会话获取对应的媒体项目信息
      final List<RecentSessionWithMedia> sessionsWithMedia = [];
      for (final session in recentSessions) {
        MediaItem? mediaItem;
        try {
          if (kIsWeb) {
            mediaItem = await WebStorageHelper.getMediaItemById(
              session.mediaItemId,
            );
          } else {
            final mediaMap = await DatabaseHelper.getMediaItemById(
              session.mediaItemId,
            );
            if (mediaMap != null) {
              mediaItem = MediaItem.fromMap(mediaMap);
            }
          }
        } catch (e) {
          debugPrint('Error loading media item ${session.mediaItemId}: $e');
          // 如果获取媒体项目失败，mediaItem保持为null，会使用会话中存储的标题
        }

        sessionsWithMedia.add(
          RecentSessionWithMedia(session: session, mediaItem: mediaItem),
        );
      }

      if (mounted) {
        setState(() {
          _recentSessions = sessionsWithMedia;
          _isLoading = false;
        });
        debugPrint('最近会话列表数据已刷新，共${sessionsWithMedia.length}条记录');
      }
    } catch (e) {
      debugPrint('Error loading recent sessions: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _formatDuration(int seconds) {
    final minutes = (seconds + 59) ~/ 60; // 与统计页一致，向上取整
    final localizations = AppLocalizations.of(context);
    if (localizations?.locale.languageCode == 'zh') {
      return '$minutes分钟';
    } else {
      return '${minutes}min';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_recentSessions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.self_improvement_outlined,
              size: 48,
              color: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.of(context)?.recentSessionsNoRecords ??
                  'No recent meditation records yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppLocalizations.of(context)?.recentSessionsStartMeditating ??
                  'Start your first meditation journey!',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _recentSessions.asMap().entries.map((entry) {
        final index = entry.key;
        final sessionWithMedia = entry.value;

        return Padding(
          padding: EdgeInsets.only(
            bottom: index < _recentSessions.length - 1 ? widget.spacing / 4 : 0,
          ),
          child: AnimatedMediaCard(
            title: sessionWithMedia.displayTitle,
            category: sessionWithMedia.session.type.getDisplayName(context),
            duration: _formatDuration(sessionWithMedia.session.actualDuration),
            imageUrl: sessionWithMedia.displayImageUrl,
            isListView: true,
            thumbnailSize: 52.0,
            cardPadding: const EdgeInsets.all(10),
            onTap: () {
              if (sessionWithMedia.mediaItem == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      AppLocalizations.of(
                            context,
                          )?.recentSessionsMediaDeleted ??
                          'This material has been deleted',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                return;
              }
              context.go(
                '${AppRouter.player}?mediaId=${sessionWithMedia.session.mediaItemId}',
              );
            },
          ),
        );
      }).toList(),
    );
  }
}
