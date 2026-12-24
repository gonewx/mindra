import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/storage/media_file_store.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late Directory cache;
  late MediaFileStore store;

  File cacheFile(String name, String content) => File(p.join(cache.path, name))
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  setUp(() {
    root = Directory.systemTemp.createTempSync('mindra_store_');
    cache = Directory(p.join(root.path, 'cache'))..createSync();
    store = MediaFileStore(
      baseDirectory: () async => Directory(p.join(root.path, 'files')),
      tempDirectories: () async => [cache],
      managesImports: true,
      recoversFromTemp: false,
    );
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('导入后清空缓存，文件仍然可用，库里不存绝对路径', () async {
    final stored = await store.importFile('a', cacheFile('01.MP3', 'x').path);
    expect(stored, 'mindra-media://a.mp3');

    cache.deleteSync(recursive: true);
    final path = await store.locate('a', stored);
    expect(File(path!).readAsStringSync(), 'x');
  });

  test('先后导入同名文件互不覆盖', () async {
    final a = await store.importFile('a', cacheFile('01.mp3', 'one').path);
    final b = await store.importFile('b', cacheFile('01.mp3', 'two').path);
    expect(File((await store.locate('a', a))!).readAsStringSync(), 'one');
    expect(File((await store.locate('b', b))!).readAsStringSync(), 'two');
  });

  test('缓存之外的原文件只复制，不移走', () async {
    final original = File(p.join(root.path, 'mine.mp3'))
      ..writeAsStringSync('x');
    await store.importFile('a', original.path);
    expect(original.existsSync(), isTrue);

    await store.deleteFor('a');
    expect(original.existsSync(), isTrue);
    expect(await store.locate('a', 'mindra-media://a.mp3'), isNull);
  });

  test('重新选择文件会替换旧文件，扩展名不同也不留残留', () async {
    await store.importFile('a', cacheFile('1.mp3', 'old').path);
    final stored = await store.importFile('a', cacheFile('1.wav', 'new').path);
    expect(stored, 'mindra-media://a.wav');
    final files = Directory(p.join(root.path, 'files', 'media')).listSync();
    expect(files.map((f) => p.basename(f.path)), ['a.wav']);
  });

  test('接管旧缓存文件；移动后没来得及写库也能找回', () async {
    final legacy = cacheFile('123/song.mp3', 'x').path;
    expect(await store.adoptLegacyFile('a', legacy), 'mindra-media://a.mp3');
    expect(File(legacy).existsSync(), isFalse);

    expect(await store.locate('a', legacy), isNotNull);
    expect(await store.adoptLegacyFile('a', legacy), 'mindra-media://a.mp3');
  });

  test('已经丢失的旧文件返回 null，保留原记录', () async {
    final gone = p.join(cache.path, 'gone.mp3');
    expect(await store.adoptLegacyFile('a', gone), isNull);
    expect(await store.locate('a', gone), isNull);
  });

  test('网络链接不处理；不托管的平台沿用原路径', () async {
    const url = 'https://example.com/a.mp3';
    expect(await store.importFile('a', url), url);

    final desktop = MediaFileStore(managesImports: false);
    final path = cacheFile('d.mp3', 'x').path;
    expect(await desktop.importFile('a', path), path);
    await desktop.deleteFor('a');
    expect(File(path).existsSync(), isTrue);
  });
}
