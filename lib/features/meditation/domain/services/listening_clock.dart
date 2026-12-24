/// 统计真正听了多久。
///
/// 只累加经过的时间，播放位置仅用来确认声音确实在前进，
/// 所以拖动进度条不会多记，卡住或被系统静默暂停时也不会空记。
class ListeningClock {
  ListeningClock({Duration Function()? now}) : _now = now ?? _monotonic();

  final Duration Function() _now;
  Duration? _since;
  Duration? _position;
  int _generation = 0;

  /// 位置倒退或读不到时，单次最多计入的时长，避免长时间没采样时误记
  static const Duration _maxUnverified = Duration(seconds: 10);

  /// 位置推进与经过时间相差在此以内视为正常播放
  static const Duration _tolerance = Duration(seconds: 1);

  static Duration Function() _monotonic() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsed;
  }

  bool get isRunning => _since != null;

  /// 每次开始计时都会变化，用来丢弃异步返回的过期采样
  int get generation => _generation;

  void start() {
    if (isRunning) return;
    _since = _now();
    _position = null;
    _generation++;
  }

  /// 设置比较基准，用于刚开始播放和拖动进度条之后
  void rebase(Duration? position) {
    if (isRunning) _position = position;
  }

  /// 返回自上次采样以来听了多久，并继续计时
  Duration sample(Duration? position) {
    final since = _since;
    if (since == null) return Duration.zero;
    final now = _now();
    final listened = _listened(now - since, _position, position);
    _since = now;
    _position = position;
    return listened;
  }

  /// 返回自上次采样以来听了多久，并停止计时
  Duration stop(Duration? position) {
    final listened = sample(position);
    _since = null;
    _position = null;
    return listened;
  }

  static Duration _listened(Duration elapsed, Duration? from, Duration? to) {
    final capped = elapsed > _maxUnverified ? _maxUnverified : elapsed;
    if (from == null || to == null) return capped;
    final advanced = to - from;
    if (advanced == Duration.zero) return Duration.zero;
    if (advanced.isNegative) return capped; // 单曲循环回到开头等
    return advanced + _tolerance >= elapsed ? elapsed : advanced;
  }
}
