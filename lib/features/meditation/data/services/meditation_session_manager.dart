import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'dart:math';
import '../../../../core/database/database_helper.dart';
import '../../../../core/database/web_storage_helper.dart';
import '../../domain/entities/meditation_session.dart';
import '../../../media/domain/entities/media_item.dart';
import 'dart:async';
import 'meditation_statistics_service.dart';

class MeditationSessionManager {
  static const Uuid _uuid = Uuid();
  static MeditationSession? _currentSession;
  static DateTime? _sessionStartTime;
  static DateTime? _lastPauseTime;
  static int _totalPausedDuration = 0; // 总暂停时长(秒)
  static Duration _listened = Duration.zero; // 当前会话实际收听时长
  static DateTime? _lastListenedAt;
  static int _savedDuration = 0; // 当前会话已写库的时长(秒)，0 表示还没有记录
  static bool _isPaused = false;

  // 写库排队执行，保证同一条会话的多次保存按顺序落库
  static Future<void> _writeQueue = Future.value();

  // 当天累计数据，由会话表推算，不单独存储
  static DateTime? _currentMeditationDate;
  static int _dailyBaseDuration = 0; // 当天已结束的会话时长(秒)
  static int _dailySessionCount = 0; // 当天会话数量
  static final Set<String> _dailyMediaIds = {}; // 当天播放的媒体ID
  static final Set<String> _dailySoundEffects = {}; // 当天使用的音效

  // 数据更新通知流
  static final StreamController<void> _dataUpdateController =
      StreamController<void>.broadcast();
  static final StreamController<Map<String, dynamic>>
  _realTimeUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  static final StreamController<DailyMeditationStats> _dailyStatsController =
      StreamController<DailyMeditationStats>.broadcast();

  /// 数据更新通知流，其他组件可以监听此流来刷新数据
  static Stream<void> get dataUpdateStream => _dataUpdateController.stream;

  /// 实时进度更新流，包含详细的进度信息
  static Stream<Map<String, dynamic>> get realTimeUpdateStream =>
      _realTimeUpdateController.stream;

  /// 每日统计更新流
  static Stream<DailyMeditationStats> get dailyStatsStream =>
      _dailyStatsController.stream;

  static int get _actualDuration => _listened.inSeconds;

  static DateTime _dayOf(DateTime time) =>
      DateTime(time.year, time.month, time.day);

  /// 开始新的冥想会话。
  ///
  /// 内存状态同步生效；听满 1 秒后才写库，避免留下 0 秒的空记录。
  static Future<String> startSession({
    required MediaItem mediaItem,
    SessionType sessionType = SessionType.meditation,
    List<String> soundEffects = const [],
  }) async {
    final previous = _currentSession == null ? null : stopSession();
    final session = _begin(
      mediaItemId: mediaItem.id,
      title: mediaItem.title,
      duration: mediaItem.duration,
      type: sessionType,
      soundEffects: soundEffects,
      startTime: DateTime.now(),
    );
    await previous;
    return session.id;
  }

  static MeditationSession _begin({
    required String mediaItemId,
    required String title,
    required int duration,
    required SessionType type,
    required List<String> soundEffects,
    required DateTime startTime,
  }) {
    final session = MeditationSession(
      id: _uuid.v4(),
      mediaItemId: mediaItemId,
      title: title,
      duration: duration,
      actualDuration: 0,
      startTime: startTime,
      type: type,
      soundEffects: soundEffects,
      isCompleted: false,
      defaultImageIndex: Random().nextInt(5) + 1, // 随机选择1-5之间的图片索引
    );
    _clearSessionState();
    _currentSession = session;
    _sessionStartTime = startTime;

    _ensureDailyStats(startTime);
    _dailySessionCount++;
    _dailyMediaIds.add(mediaItemId);
    _dailySoundEffects.addAll(soundEffects);

    debugPrint('Started meditation session: ${session.id} for $title');
    _notifyRealTimeUpdate();
    _notifyDailyStatsUpdate();
    return session;
  }

  /// 累加实际收听的时长。
  ///
  /// [sessionId] 用来丢弃异步采样期间已经结束的会话的时长。
  /// 跨过午夜时，零点之后的部分记到新的一天。
  static void addListenedTime(
    Duration listened, {
    String? sessionId,
    DateTime? now,
  }) {
    final session = _currentSession;
    if (session == null ||
        _isPaused ||
        listened <= Duration.zero ||
        (sessionId != null && sessionId != session.id)) {
      return;
    }

    final time = now ?? DateTime.now();
    final today = _dayOf(time);
    if (today.isAfter(_dayOf(session.startTime))) {
      final sinceMidnight = time.difference(today);
      final todayPart = listened < sinceMidnight ? listened : sinceMidnight;
      final before = listened - todayPart;
      _listened += before;
      final endTime = before > Duration.zero ? today : _lastListenedAt;
      unawaited(
        _finish(
          isCompleted: false,
          endTime: endTime ?? session.startTime,
        ).catchError((Object e) {
          debugPrint('Error saving session at midnight: $e');
        }),
      );
      _begin(
        mediaItemId: session.mediaItemId,
        title: session.title,
        duration: session.duration,
        type: session.type,
        soundEffects: session.soundEffects,
        startTime: time.subtract(todayPart),
      );
      _listened = todayPart;
    } else {
      _listened += listened;
    }
    _lastListenedAt = time;

    // 第一次有时长时立即写库，让列表能显示这条会话
    if (_savedDuration == 0 && _actualDuration > 0) {
      unawaited(
        forceSaveCurrentState().then((_) => _dataUpdateController.add(null)),
      );
    }
    _notifyRealTimeUpdate();
    _notifyDailyStatsUpdate();
  }

  /// 手动触发实时更新通知（用于关键时刻）
  static void triggerRealTimeUpdate() {
    _notifyRealTimeUpdate();
  }

  /// 通知实时进度更新
  static void _notifyRealTimeUpdate() {
    if (_currentSession == null) return;

    final updateData = {
      'sessionId': _currentSession!.id,
      'mediaItemId': _currentSession!.mediaItemId,
      'title': _currentSession!.title,
      'actualDuration': _actualDuration,
      'totalDuration': _currentSession!.duration,
      'progress': _currentSession!.duration > 0
          ? _actualDuration / _currentSession!.duration
          : 0.0,
      'isPlaying': !_isPaused,
      'startTime': _sessionStartTime?.toIso8601String(),
      'dailyCumulativeDuration': dailyCumulativeDuration,
      'dailySessionCount': _dailySessionCount,
    };

    _realTimeUpdateController.add(updateData);
  }

  /// 通知每日统计更新
  static void _notifyDailyStatsUpdate() {
    if (_currentMeditationDate == null) return;

    final dailyStats = DailyMeditationStats(
      date: _currentMeditationDate!,
      totalDurationSeconds: dailyCumulativeDuration,
      sessionCount: _dailySessionCount,
      mediaIds: _dailyMediaIds.toList(),
      soundEffects: _dailySoundEffects.toList(),
      lastUpdated: DateTime.now(),
    );

    _dailyStatsController.add(dailyStats);
  }

  /// 暂停会话
  static Future<void> pauseSession() async {
    if (_currentSession != null && _sessionStartTime != null && !_isPaused) {
      try {
        _isPaused = true;
        _lastPauseTime = DateTime.now();

        // 立即保存当前进度和每日统计
        await forceSaveCurrentState();

        debugPrint('Paused meditation session, duration: ${_actualDuration}s');
        _notifyRealTimeUpdate();
        _notifyDailyStatsUpdate();
      } catch (e) {
        debugPrint('Error pausing meditation session: $e');
      }
    }
  }

  /// 恢复会话
  static Future<void> resumeSession() async {
    if (_currentSession != null && _isPaused) {
      try {
        // 计算暂停时长
        if (_lastPauseTime != null) {
          final pauseDuration = DateTime.now()
              .difference(_lastPauseTime!)
              .inSeconds;
          _totalPausedDuration += pauseDuration;
        }

        _isPaused = false;
        _lastPauseTime = null;

        debugPrint(
          'Resumed meditation session: ${_currentSession!.id}, total paused: ${_totalPausedDuration}s',
        );
        _notifyRealTimeUpdate();
      } catch (e) {
        debugPrint('Error resuming meditation session: $e');
      }
    }
  }

  /// 完成会话
  static Future<void> completeSession({double rating = 0.0, String? notes}) =>
      _finish(isCompleted: true, rating: rating, notes: notes);

  /// 停止会话（未完成但保存进度）
  static Future<void> stopSession({double rating = 0.0, String? notes}) =>
      _finish(isCompleted: false, rating: rating, notes: notes);

  /// 内存状态立即清空，写库在队列里完成；
  /// 之后到来的保存不会再碰到这条会话。
  static Future<void> _finish({
    required bool isCompleted,
    double rating = 0.0,
    String? notes,
    DateTime? endTime,
  }) async {
    final session = _currentSession;
    if (session == null) return;

    final duration = _actualDuration;
    final finished = session.copyWith(
      actualDuration: duration,
      endTime: endTime ?? DateTime.now(),
      rating: rating,
      notes: notes,
      isCompleted: isCompleted,
    );
    _dailyBaseDuration += duration;
    if (duration == 0) _dailySessionCount--;
    _clearSessionState();

    if (duration > 0) await _write(finished);
    debugPrint(
      'Finished meditation session: ${finished.id}, '
      'duration: ${duration}s, completed: $isCompleted',
    );
    _dataUpdateController.add(null);
  }

  /// 获取当前会话
  static MeditationSession? get currentSession => _currentSession;

  /// 获取当前会话时长
  static int get currentSessionDuration => _actualDuration;

  /// 获取当前会话是否暂停
  static bool get isCurrentSessionPaused => _isPaused;

  /// 获取当前会话总暂停时长
  static int get currentSessionPausedDuration => _totalPausedDuration;

  /// 是否有活跃会话
  static bool get hasActiveSession => _currentSession != null;

  /// 排队写入一条会话（不存在则插入，存在则覆盖）
  static Future<void> _write(MeditationSession session) {
    final write = _writeQueue.then((_) async {
      if (kIsWeb) {
        await WebStorageHelper.insertMeditationSession(session);
      } else {
        await DatabaseHelper.insertMeditationSession(session.toMap());
      }
    });
    // 单次失败不影响后续写入
    _writeQueue = write.catchError((Object e) {
      debugPrint('Error saving session to database: $e');
    });
    return write;
  }

  /// 获取会话类型基于媒体类别
  static SessionType getSessionTypeFromCategory(String category) {
    final lowerCategory = category.toLowerCase();

    // 支持中文和英文
    if (lowerCategory.contains('呼吸') || lowerCategory.contains('breathing')) {
      return SessionType.breathing;
    } else if (lowerCategory.contains('睡眠') ||
        lowerCategory.contains('睡前') ||
        lowerCategory.contains('sleep') ||
        lowerCategory.contains('bedtime')) {
      return SessionType.sleep;
    } else if (lowerCategory.contains('专注') ||
        lowerCategory.contains('focus') ||
        lowerCategory.contains('学习') ||
        lowerCategory.contains('study')) {
      return SessionType.focus;
    } else if (lowerCategory.contains('放松') ||
        lowerCategory.contains('舒缓') ||
        lowerCategory.contains('relaxation') ||
        lowerCategory.contains('relax')) {
      return SessionType.relaxation;
    } else {
      return SessionType.meditation;
    }
  }

  /// 清理会话状态（用于测试或重置）
  static void clearSession() {
    _clearSessionState();
  }

  /// 删除一条已结束的冥想记录，时长和次数从各处统计里一并扣除。
  static Future<void> deleteSession(MeditationSession session) async {
    if (session.id == _currentSession?.id) {
      throw StateError('Cannot delete the session in progress');
    }
    // 等排队中的保存写完，避免删除后又被写回来
    await _writeQueue;
    if (kIsWeb) {
      await WebStorageHelper.deleteMeditationSession(session.id);
    } else {
      await DatabaseHelper.deleteMeditationSession(session.id);
    }
    await MeditationStatisticsService.removeFromLegacyStats(session);

    if (_currentMeditationDate == _dayOf(session.startTime)) {
      _dailyBaseDuration = max(0, _dailyBaseDuration - session.actualDuration);
      _dailySessionCount = max(0, _dailySessionCount - 1);
      _notifyDailyStatsUpdate();
    }
    _dataUpdateController.add(null);
  }

  /// 丢弃进行中的会话和当天累计，并等排队中的写库完成（清除所有数据前调用）
  static Future<void> discardAll() async {
    _clearSessionState();
    _currentMeditationDate = null;
    _dailyBaseDuration = 0;
    _dailySessionCount = 0;
    _dailyMediaIds.clear();
    _dailySoundEffects.clear();
    await _writeQueue;
  }

  /// 内部清理会话状态
  static void _clearSessionState() {
    _currentSession = null;
    _sessionStartTime = null;
    _lastPauseTime = null;
    _listened = Duration.zero;
    _lastListenedAt = null;
    _savedDuration = 0;
    _totalPausedDuration = 0;
    _isPaused = false;
  }

  /// 保存当前会话进度，会话保持进行中
  static Future<void> forceSaveCurrentState() async {
    final session = _currentSession;
    final duration = _actualDuration;
    if (session == null || duration == _savedDuration) return _writeQueue;

    _savedDuration = duration;
    try {
      await _write(session.copyWith(actualDuration: duration));
    } catch (e) {
      debugPrint('Error force-saving session state: $e');
      // 让下一次保存重试
      if (_currentSession?.id == session.id) _savedDuration = 0;
    }
  }

  /// 获取当前会话的详细状态信息
  static Map<String, dynamic>? getCurrentSessionInfo() {
    if (_currentSession == null) return null;

    return {
      'session': _currentSession!,
      'actualDuration': _actualDuration,
      'totalPausedDuration': _totalPausedDuration,
      'isPaused': _isPaused,
      'startTime': _sessionStartTime?.toIso8601String(),
      'lastPauseTime': _lastPauseTime?.toIso8601String(),
      'dailyCumulativeDuration': dailyCumulativeDuration,
      'dailySessionCount': _dailySessionCount,
    };
  }

  /// 手动触发数据更新通知
  static void notifyDataUpdate() {
    _dataUpdateController.add(null);
  }

  /// 换到新的一天时重置当天累计，并异步补上当天已有的会话
  static void _ensureDailyStats(DateTime time) {
    final day = _dayOf(time);
    if (_currentMeditationDate == day) return;
    _currentMeditationDate = day;
    _dailyBaseDuration = 0;
    _dailySessionCount = 0;
    _dailyMediaIds.clear();
    _dailySoundEffects.clear();
    unawaited(_loadDailyStats(day, before: time));
  }

  static Future<void> _loadDailyStats(
    DateTime day, {
    required DateTime before,
  }) async {
    try {
      final List<MeditationSession> sessions;
      if (kIsWeb) {
        sessions = await WebStorageHelper.getAllMeditationSessions();
      } else {
        sessions = (await DatabaseHelper.getMeditationSessionsByDateRange(
          day,
          before,
        )).map(MeditationSession.fromMap).toList();
      }
      if (_currentMeditationDate != day) return;
      for (final session in sessions) {
        // 本次启动后产生的会话已经计入内存
        if (_dayOf(session.startTime) != day ||
            !session.startTime.isBefore(before) ||
            session.actualDuration <= 0) {
          continue;
        }
        _dailyBaseDuration += session.actualDuration;
        _dailySessionCount++;
        _dailyMediaIds.add(session.mediaItemId);
        _dailySoundEffects.addAll(session.soundEffects);
      }
      _notifyDailyStatsUpdate();
    } catch (e) {
      debugPrint('加载每日统计错误: $e');
    }
  }

  // 新增：每日统计访问器
  static int get dailyCumulativeDuration =>
      _dailyBaseDuration + _actualDuration;
  static int get dailySessionCount => _dailySessionCount;
  static DateTime? get currentMeditationDate => _currentMeditationDate;

  /// 获取当前每日统计
  static DailyMeditationStats? getCurrentDailyStats() {
    if (_currentMeditationDate == null) return null;

    return DailyMeditationStats(
      date: _currentMeditationDate!,
      totalDurationSeconds: dailyCumulativeDuration,
      sessionCount: _dailySessionCount,
      mediaIds: _dailyMediaIds.toList(),
      soundEffects: _dailySoundEffects.toList(),
      lastUpdated: DateTime.now(),
    );
  }

  /// 关闭流控制器（应用退出时调用）
  static Future<void> dispose() async {
    // 保存当前状态
    await forceSaveCurrentState();

    // 关闭流控制器
    await _dataUpdateController.close();
    await _realTimeUpdateController.close();
    await _dailyStatsController.close();
  }
}

/// 每日冥想统计数据模型 - 来自Enhanced管理器
class DailyMeditationStats {
  final DateTime date;
  final int totalDurationSeconds;
  final int sessionCount;
  final List<String> mediaIds;
  final List<String> soundEffects;
  final DateTime lastUpdated;

  const DailyMeditationStats({
    required this.date,
    required this.totalDurationSeconds,
    required this.sessionCount,
    required this.mediaIds,
    required this.soundEffects,
    required this.lastUpdated,
  });

  int get totalMinutes => totalDurationSeconds ~/ 60;

  String toJson() {
    return '{"date":"${date.toIso8601String()}","totalDurationSeconds":$totalDurationSeconds,"sessionCount":$sessionCount,"mediaIds":${_listToJsonArray(mediaIds)},"soundEffects":${_listToJsonArray(soundEffects)},"lastUpdated":"${lastUpdated.toIso8601String()}"}';
  }

  static DailyMeditationStats fromJson(String json) {
    final regex = RegExp(r'"([^"]+)":(\[[^\]]*\]|"[^"]*"|\d+)');
    final matches = regex.allMatches(json);
    final map = <String, String>{};

    for (final match in matches) {
      map[match.group(1)!] = match.group(2)!;
    }

    return DailyMeditationStats(
      date: DateTime.parse(map['date']!.replaceAll('"', '')),
      totalDurationSeconds: int.parse(map['totalDurationSeconds']!),
      sessionCount: int.parse(map['sessionCount']!),
      mediaIds: _parseJsonArray(map['mediaIds']!),
      soundEffects: _parseJsonArray(map['soundEffects']!),
      lastUpdated: DateTime.parse(map['lastUpdated']!.replaceAll('"', '')),
    );
  }

  static String _listToJsonArray(List<String> list) {
    return '[${list.map((item) => '"$item"').join(',')}]';
  }

  static List<String> _parseJsonArray(String jsonArray) {
    if (jsonArray == '[]') return [];
    final content = jsonArray.substring(1, jsonArray.length - 1);
    return content
        .split(',')
        .map((item) => item.replaceAll('"', '').trim())
        .toList();
  }
}
