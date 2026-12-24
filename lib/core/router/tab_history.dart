/// 底部标签的访问记录，供安卓返回键回到上一个标签。
///
/// 首页是起点：回到首页就清空记录，在首页按返回则退出应用。
class TabHistory {
  static const int homeIndex = 0;

  final List<int> _visited = [];
  int _current = homeIndex;

  int get current => _current;

  /// 是否还有可以返回的标签；为 false 时应交给系统退到桌面
  bool get canGoBack => _current != homeIndex;

  void visit(int index) {
    if (index == _current) return;
    if (index == homeIndex) {
      _visited.clear();
    } else {
      // 每个标签只留最近一次，避免来回切换后要按很多次返回
      _visited
        ..remove(index)
        ..remove(_current)
        ..add(_current);
    }
    _current = index;
  }

  /// 退回上一个标签并返回它的序号
  int back() => _current = _visited.isEmpty ? homeIndex : _visited.removeLast();
}
