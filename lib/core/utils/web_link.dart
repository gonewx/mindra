/// 整理用户输入的网址：去掉首尾空格，漏写协议时补上 https://。
/// 不是有效的 http(s) 网址时返回 null。
String? normalizeWebLink(String input) {
  var text = input.trim();
  if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
  if (!text.contains('://')) text = 'https://$text';
  final uri = Uri.tryParse(text);
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
    return null;
  }
  final host = uri.host;
  if (!host.contains('.') && host != 'localhost') return null;
  return text;
}
