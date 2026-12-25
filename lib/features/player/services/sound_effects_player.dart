import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_focus_manager.dart';

/// 背景音效播放器：每个音效一个 [AudioPlayer]，可以同时播放、各自调节音量。
///
/// 平时跟随主音频播放和暂停；试听时不管主音频，按试听的设置播放。
class SoundEffectsPlayer {
  static final SoundEffectsPlayer _instance = SoundEffectsPlayer._internal();
  factory SoundEffectsPlayer() => _instance;
  SoundEffectsPlayer._internal();

  static const Map<String, String> _soundPaths = {
    'rain': 'audio/effects/rain.mp3',
    'ocean': 'audio/effects/ocean.mp3',
    'wind_chimes': 'audio/effects/wind_chimes.mp3',
    'birds': 'audio/effects/birds.mp3',
  };

  final AudioFocusManager _audioFocusManager = AudioFocusManager();
  final Map<String, AudioPlayer> _players = {};
  final Set<String> _playing = {};

  final Map<String, double> _volumes = {};
  double _masterVolume = 0.5;
  ({Map<String, double> volumes, double master})? _preview;

  VoidCallback? _onStateChanged;

  /// 排队执行，避免快速点按时播放和暂停交错
  Future<void> _queue = Future.value();

  Map<String, double> get currentVolumes => Map.from(_volumes);
  double get masterVolume => _masterVolume;

  bool hasActiveEffects() => _volumes.values.any((volume) => volume > 0);

  void setStateChangeCallback(VoidCallback? callback) {
    _onStateChanged = callback;
  }

  Future<void> initialize() async {
    _audioFocusManager.setMainAudioStateCallback((_) => _sync());
    await _loadSettings();
  }

  /// 保存并应用设置，未列出的音效保持不变
  Future<void> applySettings(
    Map<String, double> volumes, {
    double? masterVolume,
  }) async {
    for (final entry in volumes.entries) {
      if (_soundPaths.containsKey(entry.key)) {
        _volumes[entry.key] = entry.value.clamp(0.0, 1.0);
      }
    }
    if (masterVolume != null) _masterVolume = masterVolume.clamp(0.0, 1.0);
    await _sync();
    await _saveSettings();
    _onStateChanged?.call();
  }

  /// 按给定设置试听，不保存；调用 [stopPreview] 后恢复原来的设置
  Future<void> preview(Map<String, double> volumes, double masterVolume) {
    _preview = (volumes: Map.of(volumes), master: masterVolume);
    return _sync();
  }

  Future<void> stopPreview() {
    _preview = null;
    return _sync();
  }

  /// 停止音效并把音量恢复为默认值，不写入存储
  Future<void> resetSettings() async {
    _preview = null;
    _volumes.updateAll((_, _) => 0.0);
    _masterVolume = 0.5;
    await _sync();
    _onStateChanged?.call();
  }

  Future<void> dispose() async {
    _audioFocusManager.setMainAudioStateCallback(null);
    _preview = null;
    _volumes.clear();
    await _sync();
    for (final player in _players.values) {
      try {
        await player.dispose();
      } catch (e) {
        debugPrint('Error disposing sound effect player: $e');
      }
    }
    _players.clear();
  }

  /// 某个音效此刻应有的音量，0 表示不该出声
  double _targetVolume(String effectId) {
    final preview = _preview;
    if (preview != null) {
      return (preview.volumes[effectId] ?? 0.0) * preview.master;
    }
    if (!_audioFocusManager.canPlaySoundEffects()) return 0.0;
    return (_volumes[effectId] ?? 0.0) * _masterVolume;
  }

  /// 让每个音效的播放状态和音量与当前设置一致
  Future<void> _sync() => _queue = _queue.then((_) async {
    for (final effectId in _soundPaths.keys) {
      try {
        await _syncEffect(effectId);
      } catch (e) {
        _playing.remove(effectId);
        debugPrint('Error updating sound effect $effectId: $e');
      }
    }
  });

  Future<void> _syncEffect(String effectId) async {
    if (_targetVolume(effectId) <= 0) {
      if (_playing.remove(effectId)) await _players[effectId]?.pause();
      return;
    }
    final player = _players[effectId] ?? await _createPlayer(effectId);
    // 加载期间设置可能变了，取最新的
    final volume = _targetVolume(effectId);
    if (volume <= 0) return;
    await player.setVolume(volume);
    if (_playing.add(effectId)) await player.resume();
  }

  Future<AudioPlayer> _createPlayer(String effectId) async {
    final player = AudioPlayer();
    try {
      // iOS 的音频设置是全局的，在这里设会覆盖主播放器的设置
      if (defaultTargetPlatform == TargetPlatform.android) {
        await player.setAudioContext(
          _audioFocusManager.getSoundEffectContext(),
        );
      }
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setSource(AssetSource(_soundPaths[effectId]!));
    } catch (_) {
      await player.dispose();
      rethrow;
    }
    return _players[effectId] = player;
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _masterVolume = prefs.getDouble('sound_effects_master_volume') ?? 0.5;
      for (final effectId in _soundPaths.keys) {
        _volumes[effectId] =
            prefs.getDouble('sound_effect_volume_$effectId') ?? 0.0;
      }
    } catch (e) {
      debugPrint('Error loading sound effect settings: $e');
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('sound_effects_master_volume', _masterVolume);
      for (final entry in _volumes.entries) {
        await prefs.setDouble('sound_effect_volume_${entry.key}', entry.value);
      }
    } catch (e) {
      debugPrint('Error saving sound effect settings: $e');
    }
  }
}
