import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/meditation/data/services/meditation_session_manager.dart';
import '../../features/player/services/global_player_service.dart';
import '../database/database_helper.dart';
import '../database/web_storage_helper.dart';
import '../storage/media_file_store.dart';
import '../theme/theme_provider.dart';
import 'notification_service.dart';

/// 清除应用在本机保存的全部数据，恢复到刚安装的状态。
class DataResetService {
  /// 任何一步失败都会抛出异常，由界面如实提示；可以重试。
  static Future<void> clearAllData({
    required GlobalPlayerService player,
    required ThemeProvider themeProvider,
  }) async {
    // 先停掉所有会写数据的来源，再删数据
    await player.reset();
    await MeditationSessionManager.discardAll();
    await NotificationService().cancelAllNotifications();

    if (kIsWeb) {
      await WebStorageHelper.clearAllData();
    } else {
      await DatabaseHelper.clearAllData();
      await MediaFileStore.instance.deleteAll();
    }
    await (await SharedPreferences.getInstance()).clear();
    await _clearPickerCache();

    await themeProvider.initialize();
    MeditationSessionManager.notifyDataUpdate();
  }

  /// 文件选择器在缓存里留下的副本，系统也会自行清理
  static Future<void> _clearPickerCache() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    try {
      await FilePicker.clearTemporaryFiles();
    } catch (e) {
      debugPrint('Error clearing picker cache: $e');
    }
  }
}
