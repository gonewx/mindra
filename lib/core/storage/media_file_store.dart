import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 管理导入素材的本地文件。
///
/// 移动端和 macOS 上，文件选择器给的是缓存/临时路径，系统可能随时清理，
/// 所以导入时把文件移到应用支持目录，以素材 ID 命名。
/// 数据库只存 `mindra-media://<文件名>`，读取时再解析为绝对路径
/// （iOS 应用更新后容器路径会变，不能存绝对路径）。
/// Windows / Linux 上选择器给的是用户自己的原文件，继续直接引用，不复制。
class MediaFileStore {
  MediaFileStore({
    Future<Directory> Function()? baseDirectory,
    Future<List<Directory>> Function()? tempDirectories,
    bool? managesImports,
    bool? recoversFromTemp,
  }) : _baseDirectory = baseDirectory ?? getApplicationSupportDirectory,
       _tempDirectories = tempDirectories ?? _defaultTempDirectories,
       managesImports =
           managesImports ??
           (!kIsWeb &&
               (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)),
       _recoversFromTemp = recoversFromTemp ?? (!kIsWeb && Platform.isIOS);

  static MediaFileStore instance = MediaFileStore();

  static const String managedPrefix = 'mindra-media://';

  // 与 android/app/src/main/res/xml 下备份规则里排除的目录保持一致
  static const String _directoryName = 'media';

  final Future<Directory> Function() _baseDirectory;
  final Future<List<Directory>> Function() _tempDirectories;
  final bool managesImports;
  final bool _recoversFromTemp;

  static bool isManaged(String path) => path.startsWith(managedPrefix);

  /// 是否为未被托管的本地文件路径（不含网络链接和 Web 端占位路径）
  static bool isPlainLocalPath(String path) =>
      path.isNotEmpty && !path.contains('://');

  static Future<List<Directory>> _defaultTempDirectories() async => [
    // iOS 上 systemTemp 对应 NSTemporaryDirectory，与 getTemporaryDirectory 不同
    Directory.systemTemp,
    await getTemporaryDirectory(),
  ];

  /// 导入（或替换）素材文件，返回应写入数据库的路径。
  Future<String> importFile(
    String mediaId,
    String sourcePath, {
    bool keepSource = false,
  }) async {
    if (!managesImports || !isPlainLocalPath(sourcePath)) return sourcePath;

    final source = File(sourcePath);
    if (!await source.exists()) {
      throw FileSystemException('素材文件不存在', sourcePath);
    }

    final dir = await _mediaDirectory();
    final target = File(p.join(dir.path, _fileName(mediaId, sourcePath)));

    var moved = false;
    if (!keepSource && await _isTemporary(source)) {
      try {
        await source.rename(target.path);
        moved = true;
      } on FileSystemException catch (e) {
        debugPrint('Move failed, falling back to copy: $e');
      }
    }
    if (!moved) {
      // 先写临时名再改名，避免中途失败留下半个文件
      final partial = File('${target.path}.part');
      try {
        await source.copy(partial.path);
        await partial.rename(target.path);
      } catch (_) {
        if (await partial.exists()) await partial.delete();
        rethrow;
      }
    }

    // 替换时扩展名可能变化，清掉同一素材的旧文件
    for (final file in await _filesOf(mediaId)) {
      if (!p.equals(file.path, target.path)) await file.delete();
    }
    return '$managedPrefix${p.basename(target.path)}';
  }

  /// 把存储路径解析为当前可用的绝对路径；文件不存在时返回 null。
  Future<String?> locate(String mediaId, String storedPath) async {
    if (isManaged(storedPath)) {
      final name = p.basename(storedPath.substring(managedPrefix.length));
      final file = File(p.join((await _mediaDirectory()).path, name));
      if (await file.exists()) return file.path;
    } else if (await File(storedPath).exists()) {
      return storedPath;
    }
    if (!managesImports) return null;
    // 文件已移动但数据库（或内存里的素材）还是旧路径
    final files = await _filesOf(mediaId);
    return files.isEmpty ? null : files.first.path;
  }

  /// 接管旧版本留在缓存里的文件，返回新的存储路径；找不到文件时返回 null。
  Future<String?> adoptLegacyFile(
    String mediaId,
    String legacyPath, {
    bool keepSource = false,
  }) async {
    if (!managesImports || !isPlainLocalPath(legacyPath)) return null;

    // 上次移动完成但没来得及写库
    final existing = await _filesOf(mediaId);
    if (existing.isNotEmpty) {
      return '$managedPrefix${p.basename(existing.first.path)}';
    }

    var source = File(legacyPath);
    if (!await source.exists()) {
      if (!_recoversFromTemp) return null;
      // iOS 容器路径变化后，按文件名到当前临时目录里找
      source = File(p.join(Directory.systemTemp.path, p.basename(legacyPath)));
      if (!await source.exists()) return null;
    }
    return importFile(mediaId, source.path, keepSource: keepSource);
  }

  /// 删除应用自己保存的素材文件，不会碰用户的原文件。
  Future<void> deleteFor(String mediaId) async {
    if (!managesImports) return;
    for (final file in await _filesOf(mediaId)) {
      await file.delete();
    }
  }

  /// 删除应用保存的全部素材文件，不会碰用户的原文件。
  Future<void> deleteAll() async {
    if (!managesImports) return;
    await (await _mediaDirectory()).delete(recursive: true);
  }

  Future<Directory> _mediaDirectory() async {
    final dir = Directory(
      p.join((await _baseDirectory()).path, _directoryName),
    );
    return dir.create(recursive: true);
  }

  Future<List<File>> _filesOf(String mediaId) async {
    final stem = _safeId(mediaId);
    return [
      await for (final entity in (await _mediaDirectory()).list())
        if (entity is File && p.basenameWithoutExtension(entity.path) == stem)
          entity,
    ];
  }

  Future<bool> _isTemporary(File file) async {
    final path = await file.resolveSymbolicLinks();
    for (final dir in await _tempDirectories()) {
      if (!await dir.exists()) continue;
      if (p.isWithin(await dir.resolveSymbolicLinks(), path)) return true;
    }
    return false;
  }

  static String _safeId(String id) =>
      id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  static String _fileName(String mediaId, String sourcePath) {
    final ext = p.extension(sourcePath).toLowerCase();
    final safeExt = RegExp(r'^\.[a-z0-9]{1,5}$').hasMatch(ext) ? ext : '';
    return '${_safeId(mediaId)}$safeExt';
  }
}
