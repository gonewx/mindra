import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/utils/web_link.dart';

void main() {
  test('补全协议，拒绝不是网址的内容', () {
    const url = 'https://example.com/a.mp3';
    expect(normalizeWebLink('  $url '), url);
    expect(normalizeWebLink('example.com/a.mp3'), url);
    expect(
      normalizeWebLink('http://example.com/a.mp3'),
      'http://example.com/a.mp3',
    );
    for (final bad in [
      '',
      'hello',
      'two words.com',
      '/sdcard/a.mp3',
      r'C:\a.mp3',
      'ftp://example.com/a.mp3',
      'file:///a.mp3',
    ]) {
      expect(normalizeWebLink(bad), isNull, reason: bad);
    }
  });
}
