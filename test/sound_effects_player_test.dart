import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/features/player/services/audio_focus_manager.dart';
import 'package:mindra/features/player/services/sound_effects_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_audio_platform.dart';

class _FakeCache extends AudioCache {
  @override
  Future<String> loadPath(String fileName) async =>
      fileName.split('/').last.split('.').first;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAudioPlatform platform;
  final effects = SoundEffectsPlayer();
  final focus = AudioFocusManager();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AudioCache.instance = _FakeCache();
    platform = FakeAudioPlatform.install();
    focus.notifyMainAudioStopped();
    await effects.initialize();
  });

  tearDown(effects.dispose);

  test('多个音效同时播放、各自音量，跟随主音频播放和暂停', () async {
    await effects.applySettings({'rain': 0.8, 'birds': 0.4}, masterVolume: 0.5);
    expect(platform.playingVolumes, isEmpty);

    focus.notifyMainAudioStarted();
    await effects.applySettings({});
    expect(platform.playingVolumes, {'rain': 0.4, 'birds': 0.2});

    await effects.applySettings({'rain': 0});
    expect(platform.playingVolumes, {'birds': 0.2});

    focus.notifyMainAudioStopped();
    await effects.applySettings({});
    expect(platform.playingVolumes, isEmpty);
  });

  test('试听不需要主音频，也不会改动已保存的设置', () async {
    await effects.applySettings({'rain': 0.8}, masterVolume: 1);
    await effects.preview({'ocean': 0.6, 'birds': 1}, 0.5);
    expect(platform.playingVolumes, {'ocean': 0.3, 'birds': 0.5});
    await effects.stopPreview();
    expect(platform.playingVolumes, isEmpty);
    expect(effects.currentVolumes['ocean'], 0);
    expect(effects.masterVolume, 1);

    await effects.dispose();
    await effects.initialize();
    expect(effects.currentVolumes['rain'], 0.8);
  });
}
