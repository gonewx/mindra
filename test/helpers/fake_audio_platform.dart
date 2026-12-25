import 'dart:async';

// ignore: depend_on_referenced_packages
import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';

/// 记录调用的假音频平台：能设置源就报告已就绪。
///
/// [advances] 为 false 时播放位置不推进（模拟卡住）；为 true 时按真实时间推进。
/// 不会产生界面刷新用的位置事件，等同于应用在后台的情形。
class FakeAudioPlatform extends AudioplayersPlatformInterface {
  FakeAudioPlatform({this.advances = false});

  bool advances;
  final events = <String, StreamController<AudioEvent>>{};
  final sources = <String>[];
  final resumed = <String>[];
  final seeks = <Duration>[];
  final _source = <String, String>{};
  final _base = <String, Duration>{};
  final _clock = <String, Stopwatch>{};
  final _played = <String, Stopwatch>{};

  /// 某个源实际播放了多久（不受拖动影响）
  Duration playedOf(String source) => _played[source]?.elapsed ?? Duration.zero;

  void _setPlaying(String playerId, bool playing) {
    final clock = _clock[playerId] ??= Stopwatch();
    final played = _played[_source[playerId] ?? ''] ??= Stopwatch();
    if (playing) {
      clock.start();
      played.start();
    } else {
      clock.stop();
      played.stop();
    }
  }

  static FakeAudioPlatform install({bool advances = false}) {
    final platform = FakeAudioPlatform(advances: advances);
    AudioplayersPlatformInterface.instance = platform;
    GlobalAudioplayersPlatformInterface.instance = _FakeGlobalAudioPlatform();
    return platform;
  }

  void _emit(String playerId, AudioEvent event) =>
      scheduleMicrotask(() => events[playerId]!.add(event));

  void _reset(String playerId, [Duration position = Duration.zero]) {
    _base[playerId] = position;
    _clock[playerId]?.reset();
  }

  /// 打不开的源
  final broken = <String>{};

  /// 正在播放的源及其音量
  Map<String, double> get playingVolumes => {
    for (final entry in _clock.entries)
      if (entry.value.isRunning)
        _source[entry.key] ?? '': _volume[entry.key] ?? 1.0,
  };
  final _volume = <String, double>{};

  @override
  Future<void> setVolume(String playerId, double volume) async =>
      _volume[playerId] = volume;

  /// 正在播放的源中途断开。安卓有时先报错再报“播完”，有时只报“播完”
  void failCurrent({required bool withError}) {
    final id = _clock.entries.firstWhere((e) => e.value.isRunning).key;
    _setPlaying(id, false);
    if (withError) {
      scheduleMicrotask(
        () => events[id]!.addError(Exception('MEDIA_ERROR_IO')),
      );
    }
    _emit(id, const AudioEvent(eventType: AudioEventType.complete));
  }

  /// 当前正在播放的播放器自然播完
  void completeCurrent() {
    final id = _clock.entries.firstWhere((e) => e.value.isRunning).key;
    _setPlaying(id, false);
    _reset(id);
    _emit(id, const AudioEvent(eventType: AudioEventType.complete));
  }

  @override
  Future<void> create(String playerId) async {
    events[playerId] ??= StreamController<AudioEvent>.broadcast();
  }

  @override
  Stream<AudioEvent> getEventStream(String playerId) =>
      (events[playerId] ??= StreamController<AudioEvent>.broadcast()).stream;

  @override
  Future<void> setSourceUrl(
    String playerId,
    String url, {
    bool? isLocal,
    String? mimeType,
  }) async {
    if (broken.contains(url)) {
      scheduleMicrotask(
        () => events[playerId]!.addError(Exception('cannot open')),
      );
      return;
    }
    _source[playerId] = url;
    sources.add(url);
    _reset(playerId);
    _emit(
      playerId,
      const AudioEvent(eventType: AudioEventType.prepared, isPrepared: true),
    );
  }

  @override
  Future<void> resume(String playerId) async {
    resumed.add(_source[playerId] ?? '<none>');
    _setPlaying(playerId, true);
  }

  @override
  Future<void> pause(String playerId) async => _setPlaying(playerId, false);

  @override
  Future<void> stop(String playerId) async {
    _setPlaying(playerId, false);
    _reset(playerId);
  }

  @override
  Future<void> seek(String playerId, Duration position) async {
    _reset(playerId, position);
    seeks.add(position);
    _emit(playerId, const AudioEvent(eventType: AudioEventType.seekComplete));
  }

  @override
  Future<void> release(String playerId) async {
    _setPlaying(playerId, false);
    _source.remove(playerId);
  }

  /// 各个源的时长（毫秒），没设置的按 60 秒
  final durations = <String, int>{};

  @override
  Future<int?> getDuration(String playerId) async =>
      durations[_source[playerId]] ?? 60000;

  @override
  Future<int?> getCurrentPosition(String playerId) async {
    if (!advances) return 0;
    final base = _base[playerId] ?? Duration.zero;
    return (base + (_clock[playerId]?.elapsed ?? Duration.zero)).inMilliseconds;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _FakeGlobalAudioPlatform implements GlobalAudioplayersPlatformInterface {
  @override
  Stream<GlobalAudioEvent> getGlobalEventStream() => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}
