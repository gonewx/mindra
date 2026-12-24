import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/constants/media_category.dart';
import 'package:mindra/core/database/database_helper.dart';
import 'package:mindra/core/storage/media_file_store.dart';
import 'package:mindra/features/media/data/datasources/media_local_datasource.dart';
import 'package:mindra/features/media/domain/entities/media_item.dart';
import 'package:mindra/features/meditation/data/services/meditation_session_manager.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// v0.5.8 发布时的 v3 表结构
Future<void> createV3(Database db) async {
  await db.execute('''
    CREATE TABLE media_items (
      id TEXT PRIMARY KEY, title TEXT NOT NULL, description TEXT,
      file_path TEXT NOT NULL, thumbnail_path TEXT, type TEXT NOT NULL,
      category TEXT NOT NULL, duration INTEGER NOT NULL,
      created_at INTEGER NOT NULL, last_played_at INTEGER,
      play_count INTEGER DEFAULT 0, tags TEXT, is_favorite INTEGER DEFAULT 0,
      source_url TEXT, sort_index INTEGER DEFAULT 0)
  ''');
  await db.execute('''
    CREATE TABLE meditation_sessions (
      id TEXT PRIMARY KEY, media_item_id TEXT NOT NULL, title TEXT NOT NULL,
      duration INTEGER NOT NULL, actual_duration INTEGER NOT NULL,
      start_time INTEGER NOT NULL, end_time INTEGER, type TEXT NOT NULL,
      sound_effects TEXT, rating REAL DEFAULT 0.0, notes TEXT,
      is_completed INTEGER DEFAULT 0, default_image_index INTEGER DEFAULT 1,
      FOREIGN KEY (media_item_id) REFERENCES media_items (id))
  ''');
  await db.execute(
    'CREATE TABLE user_preferences (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
  );
  await db.execute(
    'CREATE INDEX idx_meditation_sessions_start_time '
    'ON meditation_sessions(start_time)',
  );
}

MediaItem item(String id, String path) => MediaItem(
  id: id,
  title: 'title-$id',
  filePath: path,
  type: MediaType.audio,
  category: MediaCategory.meditation,
  duration: 60,
  createdAt: DateTime(2026),
);

Map<String, dynamic> session(String id, String mediaId) => {
  'id': id,
  'media_item_id': mediaId,
  'title': 'title-$mediaId',
  'duration': 60,
  'actual_duration': 42,
  'start_time': 1000,
  'type': 'meditation',
  'notes': 'note',
  'is_completed': 1,
  'default_image_index': 4,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  final dataSource = MediaLocalDataSource();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseHelper.closeDatabase();
    root = Directory.systemTemp.createTempSync('mindra_db_');
    await databaseFactoryFfi.setDatabasesPath(root.path);
    MediaFileStore.instance = MediaFileStore(
      baseDirectory: () async => Directory(p.join(root.path, 'files')),
      tempDirectories: () async => [Directory(p.join(root.path, 'cache'))],
      managesImports: true,
      recoversFromTemp: false,
    );
  });

  tearDown(() async {
    await DatabaseHelper.closeDatabase();
    root.deleteSync(recursive: true);
  });

  test('v3 升级到 v4：数据和索引完整保留，外键去除', () async {
    final old = await databaseFactoryFfi.openDatabase(
      p.join(root.path, 'mindra.db'),
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, _) => createV3(db),
      ),
    );
    await old.insert('media_items', item('m', '/x.mp3').toMap());
    await old.insert('meditation_sessions', session('s1', 'm'));
    await old.insert('meditation_sessions', session('s2', 'm'));
    final before = await old.query('meditation_sessions', orderBy: 'id');
    await old.close();

    final db = await DatabaseHelper.database;
    expect(p.isWithin(root.path, db.path), isTrue);
    expect(await db.getVersion(), 4);
    expect(await db.query('meditation_sessions', orderBy: 'id'), before);
    expect(await db.query('media_items'), hasLength(1));
    expect(
      await db.rawQuery('PRAGMA foreign_key_list(meditation_sessions)'),
      isEmpty,
    );
    expect(
      await db.rawQuery(
        "SELECT 1 FROM sqlite_master WHERE type='index' "
        "AND name='idx_meditation_sessions_start_time'",
      ),
      hasLength(1),
    );
  });

  test('删除素材：冥想记录保留，应用保存的文件一并删除', () async {
    final source = File(p.join(root.path, 'cache', 'a.mp3'))
      ..createSync(recursive: true);
    final stored = await MediaFileStore.instance.importFile('m', source.path);
    await dataSource.insertMediaItem(item('m', stored));
    await DatabaseHelper.insertMeditationSession(session('s', 'm'));

    await dataSource.deleteMediaItem('m');

    expect(await dataSource.getMediaItemById('m'), isNull);
    final sessions = await DatabaseHelper.getAllMeditationSessions();
    expect(sessions.single['actual_duration'], 42);
    expect(await MediaFileStore.instance.locate('m', stored), isNull);
  });

  test('素材已删除时保存会话，不再生成占位素材', () async {
    await MeditationSessionManager.startSession(mediaItem: item('gone', '/x'));
    MeditationSessionManager.addListenedTime(const Duration(seconds: 5));
    await MeditationSessionManager.stopSession();
    expect(await DatabaseHelper.getMediaItems(), isEmpty);
    expect(await DatabaseHelper.getAllMeditationSessions(), hasLength(1));
  });

  test('启动迁移：共用同一缓存文件的素材都能保住，丢失的保留原记录', () async {
    final shared = File(p.join(root.path, 'cache', '01.mp3'))
      ..createSync(recursive: true)
      ..writeAsStringSync('x');
    await dataSource.insertMediaItem(item('a', shared.path));
    await dataSource.insertMediaItem(item('b', shared.path));
    await dataSource.insertMediaItem(item('lost', '/no/such.mp3'));
    await dataSource.insertMediaItem(item('net', 'https://example.com/a.mp3'));

    await dataSource.migrateLegacyFiles();

    Future<String> pathOf(String id) async =>
        (await dataSource.getMediaItemById(id))!.filePath;
    for (final id in ['a', 'b']) {
      final stored = await pathOf(id);
      expect(stored, 'mindra-media://$id.mp3');
      final file = await MediaFileStore.instance.locate(id, stored);
      expect(File(file!).readAsStringSync(), 'x');
    }
    expect(shared.existsSync(), isFalse);
    expect(await pathOf('lost'), '/no/such.mp3');
    expect(await pathOf('net'), 'https://example.com/a.mp3');
  });
}
