import 'dart:io';

import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// 打开数据库前发现问题并处理的结果，用来提示用户
class DatabaseRecovery {
  /// 恢复所用备份的时间；null 表示没有可用的备份，只能新建空库
  final DateTime? restoredFrom;

  const DatabaseRecovery(this.restoredFrom);
}

/// 数据库的自动备份与损坏恢复，文件放在数据库旁边的 backups 目录。
class DatabaseBackup {
  static const _keepBackups = 5;
  static const _keepCorrupt = 2;
  static const _backupPrefix = 'auto_';
  static const _corruptPrefix = 'corrupt_';
  static const _sidecars = ['-journal', '-wal', '-shm'];

  /// 启动时发生过恢复才有值，界面提示后清空
  static final recovery = ValueNotifier<DatabaseRecovery?>(null);

  static Directory _dirOf(String dbPath) =>
      Directory(join(dirname(dbPath), 'backups'));

  /// 从旧到新
  static Future<List<File>> _list(String dbPath, String prefix) async {
    final dir = _dirOf(dbPath);
    if (!await dir.exists()) return [];
    final files = <File>[
      await for (final entity in dir.list())
        if (entity is File &&
            basename(entity.path).startsWith(prefix) &&
            entity.path.endsWith('.db'))
          entity,
    ];
    return files..sort((a, b) => _timeOf(a).compareTo(_timeOf(b)));
  }

  static DateTime _timeOf(File file) => DateTime.fromMillisecondsSinceEpoch(
    int.tryParse(basenameWithoutExtension(file.path).split('_').last) ?? 0,
  );

  /// 每天最多备份一次。失败只记日志，不影响使用
  static Future<bool> createDaily(Database db) async {
    try {
      final existing = await _list(db.path, _backupPrefix);
      if (existing.isNotEmpty &&
          DateUtils.isSameDay(_timeOf(existing.last), DateTime.now())) {
        return false;
      }
      return await _create(db);
    } catch (e) {
      debugPrint('Database backup failed: $e');
      return false;
    }
  }

  /// 用户删除记录后调用：换成一份新备份，被删的内容不再留在旧备份里
  static Future<void> replaceAll(Database db) async {
    try {
      final old = await _list(db.path, _backupPrefix);
      if (old.isEmpty) return;
      // 库已经空了就不会生成新备份，旧的同样要删
      await _create(db);
      for (final file in old) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Replacing database backups failed: $e');
    }
  }

  static Future<bool> _create(Database db) async {
    // 空库不备份，免得把有内容的旧备份挤掉
    final rows = await db.rawQuery(
      'SELECT (SELECT COUNT(*) FROM media_items) + '
      '(SELECT COUNT(*) FROM meditation_sessions) AS n',
    );
    if (rows.first['n'] == 0) return false;

    final dir = await _dirOf(db.path).create(recursive: true);
    final name = '$_backupPrefix${DateTime.now().millisecondsSinceEpoch}.db';
    final target = File(join(dir.path, name));
    final temp = File('${target.path}.tmp');
    try {
      // WAL 模式下先把日志并入主文件；其他模式下这句没有作用
      await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
      // 独占期间没有别的写入，复制到的内容是完整的
      await db.transaction((txn) async {
        await File(db.path).copy(temp.path);
      }, exclusive: true);
      if (!await _isUsable(temp.path)) {
        throw StateError('Backup did not pass the integrity check');
      }
      await temp.rename(target.path);
    } finally {
      if (await temp.exists()) await temp.delete();
    }
    await _trim(db.path, _backupPrefix, _keepBackups);
    return true;
  }

  static Future<void> _trim(String dbPath, String prefix, int keep) async {
    final files = await _list(dbPath, prefix);
    for (final file in files.take(
      files.length > keep ? files.length - keep : 0,
    )) {
      await file.delete();
    }
  }

  /// 删除全部备份和留存的损坏文件
  static Future<void> deleteAll(String dbPath) async {
    final dir = _dirOf(dbPath);
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  /// 必须在正常打开数据库之前调用：安卓正常打开损坏的文件时会直接删掉它。
  ///
  /// 文件损坏时先留存原文件；损坏或不见了，都用最近一份可用的备份恢复。
  static Future<void> recoverIfNeeded(String dbPath) async {
    final file = File(dbPath);
    final exists = await file.exists() && await file.length() > 0;
    if (exists && !await _isCorrupt(dbPath)) return;

    final backups = await _list(dbPath, _backupPrefix);
    // 新安装：没有库也没有备份
    if (!exists && backups.isEmpty) return;

    if (exists) {
      debugPrint('Database is corrupt, keeping a copy before recovery');
      final dir = await _dirOf(dbPath).create(recursive: true);
      final name = '$_corruptPrefix${DateTime.now().millisecondsSinceEpoch}.db';
      final kept = join(dir.path, name);
      await file.rename(kept);
      await _trim(dbPath, _corruptPrefix, _keepCorrupt);
    }
    // 旧日志不能套用到恢复后的文件上
    for (final suffix in _sidecars) {
      final sidecar = File('$dbPath$suffix');
      if (await sidecar.exists()) await sidecar.delete();
    }

    for (final backup in backups.reversed) {
      if (!await _isUsable(backup.path)) continue;
      await backup.copy(dbPath);
      debugPrint('Database restored from ${backup.path}');
      recovery.value = DatabaseRecovery(_timeOf(backup));
      return;
    }
    recovery.value = const DatabaseRecovery(null);
  }

  static Future<bool> _isUsable(String path) async {
    try {
      return await _quickCheck(path) == 'ok';
    } catch (e) {
      debugPrint('Database file is not usable: $e');
      return false;
    }
  }

  /// 只有明确是文件损坏才返回 true。
  /// 上次异常退出留下的日志会让只读打开失败，正常打开时会自动修复，不算损坏。
  static Future<bool> _isCorrupt(String path) async {
    try {
      return await _quickCheck(path) != 'ok';
    } catch (e) {
      final message = e.toString().toLowerCase();
      return message.contains('malformed') ||
          message.contains('not a database');
    }
  }

  static Future<Object?> _quickCheck(String path) async {
    final db = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
    try {
      return (await db.rawQuery('PRAGMA quick_check(1)')).first.values.first;
    } finally {
      await db.close();
    }
  }
}
