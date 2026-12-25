import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/constants/media_category.dart';
import 'package:mindra/core/database/database_helper.dart';
import 'package:mindra/core/services/data_reset_service.dart';
import 'package:mindra/core/storage/media_file_store.dart';
import 'package:mindra/core/theme/theme_provider.dart';
import 'package:mindra/features/media/data/datasources/media_local_datasource.dart';
import 'package:mindra/features/media/domain/entities/media_item.dart';
import 'package:mindra/features/meditation/data/services/meditation_session_manager.dart';
import 'package:mindra/features/player/services/global_player_service.dart';
import 'package:mindra/features/player/services/sound_effects_player.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/fake_audio_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'theme_mode': 0, 'other': 'x'});
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseHelper.closeDatabase();
    root = Directory.systemTemp.createTempSync('mindra_reset_');
    await databaseFactoryFfi.setDatabasesPath(root.path);
    MediaFileStore.instance = MediaFileStore(
      baseDirectory: () async => Directory(p.join(root.path, 'files')),
      tempDirectories: () async => [],
      managesImports: true,
      recoversFromTemp: false,
    );
  });

  tearDown(() async {
    MediaFileStore.instance = MediaFileStore();
    await DatabaseHelper.closeDatabase();
    root.deleteSync(recursive: true);
  });

  test('播放中清除所有数据：库、素材文件、设置都清空，之后也不会写回来', () async {
    final original = File(p.join(root.path, 'mine.mp3'))
      ..writeAsStringSync('x');
    final stored = await MediaFileStore.instance.importFile('a', original.path);
    await MediaLocalDataSource().insertMediaItem(
      MediaItem(
        id: 'a',
        title: 'secret-title',
        filePath: stored,
        type: MediaType.audio,
        category: MediaCategory.meditation,
        duration: 60,
        createdAt: DateTime(2026),
        sortIndex: 0,
      ),
    );
    FakeAudioPlatform.install(advances: true);
    final player = GlobalPlayerService();
    addTearDown(player.dispose);
    await player.initialize();
    await SoundEffectsPlayer().applySettings({'rain': 0.7});
    await player.loadMedia('a');
    for (var i = 0; i < 100; i++) {
      if ((await DatabaseHelper.getAllMeditationSessions()).isNotEmpty) break;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(await DatabaseHelper.getAllMeditationSessions(), isNotEmpty);

    await DataResetService.clearAllData(
      player: player,
      themeProvider: ThemeProvider(),
    );
    // 留出时间，让没停干净的计时器或排队的写入暴露出来
    await Future<void>.delayed(const Duration(seconds: 3));

    final db = await DatabaseHelper.database;
    for (final table in [
      'media_items',
      'meditation_sessions',
      'user_preferences',
    ]) {
      expect(await db.query(table), isEmpty, reason: table);
    }
    expect(Directory(p.join(root.path, 'files', 'media')).existsSync(), false);
    expect(original.existsSync(), isTrue);
    // 语言会按系统语言重新写入，和首次启动一样
    expect(
      (await SharedPreferences.getInstance()).getKeys().difference({
        'app_locale',
      }),
      isEmpty,
    );
    expect(player.currentMedia, isNull);
    expect(player.isPlaying, isFalse);
    expect(SoundEffectsPlayer().hasActiveEffects(), isFalse);
    expect(MeditationSessionManager.hasActiveSession, isFalse);
    expect(MeditationSessionManager.dailyCumulativeDuration, 0);

    // 数据库文件里也不应残留旧内容
    await DatabaseHelper.closeDatabase();
    for (final file in root.listSync().whereType<File>()) {
      expect(
        String.fromCharCodes(file.readAsBytesSync()),
        isNot(contains('secret-title')),
        reason: file.path,
      );
    }
  });
}
