import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/database/database_backup.dart';
import 'package:mindra/core/database/database_helper.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late String dbPath;

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseHelper.closeDatabase();
    root = Directory.systemTemp.createTempSync('mindra_backup_');
    await databaseFactoryFfi.setDatabasesPath(root.path);
    dbPath = (await DatabaseHelper.database).path;
    expect(p.isWithin(root.path, dbPath), isTrue);
    DatabaseBackup.recovery.value = null;
  });

  tearDown(() async {
    await DatabaseHelper.closeDatabase();
    DatabaseBackup.recovery.value = null;
    root.deleteSync(recursive: true);
  });

  Directory dir() => Directory(p.join(p.dirname(dbPath), 'backups'));

  List<File> files(String prefix) => dir().existsSync()
      ? (dir()
            .listSync()
            .whereType<File>()
            .where((f) => p.basename(f.path).startsWith(prefix))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path)))
      : [];

  Future<void> addSession(String id) async {
    await (await DatabaseHelper.database).insert('meditation_sessions', {
      'id': id,
      'media_item_id': 'm',
      'title': 'title-$id',
      'duration': 60,
      'actual_duration': 60,
      'start_time': DateTime(2026).millisecondsSinceEpoch,
      'type': 'meditation',
      'sound_effects': '',
      'is_completed': 1,
    });
  }

  Future<List<Object?>> sessionIds() async => [
    for (final row in await (await DatabaseHelper.database).query(
      'meditation_sessions',
      orderBy: 'id',
    ))
      row['id'],
  ];

  Future<bool> backUp() async =>
      DatabaseBackup.createDaily(await DatabaseHelper.database);

  void corrupt(String path) =>
      File(path).writeAsStringSync('this is not a database ' * 500);

  test('空库不备份；有内容时每天最多备份一次', () async {
    expect(await backUp(), isFalse);
    await addSession('a');
    expect(await backUp(), isTrue);
    expect(await backUp(), isFalse);
    expect(files('auto_'), hasLength(1));
  });

  test('只保留最近 5 份备份', () async {
    await addSession('a');
    dir().createSync(recursive: true);
    for (var day = 1; day <= 6; day++) {
      final time = DateTime(2026, 1, day).millisecondsSinceEpoch;
      File(p.join(dir().path, 'auto_$time.db')).writeAsStringSync('old');
    }
    expect(await backUp(), isTrue);
    final names = files('auto_').map((f) => p.basename(f.path)).toList();
    expect(names, hasLength(5));
    expect(
      names.first,
      'auto_${DateTime(2026, 1, 3).millisecondsSinceEpoch}.db',
    );
  });

  test('文件损坏：留存原文件，跳过坏的备份，用好的那份恢复', () async {
    await addSession('a');
    expect(await backUp(), isTrue);
    await DatabaseHelper.closeDatabase();
    corrupt(dbPath);
    final bad = DateTime.now().millisecondsSinceEpoch + 60000;
    corrupt(p.join(dir().path, 'auto_$bad.db'));

    expect(await sessionIds(), ['a']);
    expect(DatabaseBackup.recovery.value?.restoredFrom, isNotNull);
    expect(files('corrupt_'), hasLength(1));
    expect(
      files('corrupt_').single.readAsStringSync(),
      startsWith('this is not a database'),
    );
  });

  test('文件损坏又没有备份：留存原文件，从空库开始', () async {
    await DatabaseHelper.closeDatabase();
    corrupt(dbPath);

    expect(await sessionIds(), isEmpty);
    expect(DatabaseBackup.recovery.value, isNotNull);
    expect(DatabaseBackup.recovery.value!.restoredFrom, isNull);
    expect(files('corrupt_'), hasLength(1));
  });

  test('数据库文件不见了：从备份恢复', () async {
    await addSession('a');
    await backUp();
    await DatabaseHelper.closeDatabase();
    File(dbPath).deleteSync();

    expect(await sessionIds(), ['a']);
    expect(DatabaseBackup.recovery.value?.restoredFrom, isNotNull);
  });

  test('正常重新打开不会触发恢复', () async {
    await addSession('a');
    await backUp();
    await addSession('b');
    await DatabaseHelper.closeDatabase();

    expect(await sessionIds(), ['a', 'b']);
    expect(DatabaseBackup.recovery.value, isNull);
  });

  test('删除一条记录后，备份里也不再有它', () async {
    await addSession('keep');
    await addSession('gone');
    await backUp();
    await DatabaseHelper.deleteMeditationSession('gone');

    final backup = await databaseFactory.openDatabase(
      files('auto_').single.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    final rows = await backup.query('meditation_sessions');
    await backup.close();
    expect(rows.map((r) => r['id']), ['keep']);
  });

  test('清除所有数据会删掉全部备份', () async {
    await addSession('a');
    await backUp();
    await DatabaseHelper.clearAllData();
    expect(dir().existsSync(), isFalse);
  });
}
