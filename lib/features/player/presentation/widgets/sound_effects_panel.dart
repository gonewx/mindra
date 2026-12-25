import 'package:flutter/material.dart';
import '../../services/sound_effects_player.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';

class SoundEffectsPanel extends StatefulWidget {
  const SoundEffectsPanel({super.key});

  @override
  State<SoundEffectsPanel> createState() => _SoundEffectsPanelState();
}

class _SoundEffectsPanelState extends State<SoundEffectsPanel> {
  final SoundEffectsPlayer _soundPlayer = SoundEffectsPlayer();

  static const _defaultVolume = 0.5;

  final Map<String, double> _effectVolumes = {
    'rain': 0.0,
    'ocean': 0.0,
    'wind_chimes': 0.0,
    'birds': 0.0,
  };

  double _masterVolume = 0.5;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      if (_soundPlayer.currentVolumes.isEmpty) await _soundPlayer.initialize();
    } catch (e) {
      debugPrint('Failed to load sound effects: $e');
    }
    if (!mounted) return;
    setState(() {
      _effectVolumes.addAll(_soundPlayer.currentVolumes);
      _masterVolume = _soundPlayer.masterVolume;
      _isInitialized = true;
    });
    _updatePreview();
  }

  void _updatePreview() => _soundPlayer.preview(_effectVolumes, _masterVolume);

  void _setEffectVolume(String effectId, double volume) {
    setState(() => _effectVolumes[effectId] = volume);
    _updatePreview();
  }

  void _toggleEffect(String effectId) => _setEffectVolume(
    effectId,
    _effectVolumes[effectId]! > 0 ? 0.0 : _defaultVolume,
  );

  Future<void> _confirmSettings() async {
    await _soundPlayer.applySettings(
      _effectVolumes,
      masterVolume: _masterVolume,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.soundEffectsSettingsSaved),
        duration: const Duration(seconds: 2),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    // 试听不会保存，关闭面板就回到已保存的设置
    _soundPlayer.stopPreview();
    super.dispose();
  }

  // 音效配置
  List<Map<String, dynamic>> _getEffects(AppLocalizations localizations) {
    return [
      {
        'id': 'rain',
        'name': localizations.soundEffectsRain,
        'icon': Icons.grain,
      },
      {
        'id': 'ocean',
        'name': localizations.soundEffectsOcean,
        'icon': Icons.waves,
      },
      {
        'id': 'wind_chimes',
        'name': localizations.soundEffectsWindChimes,
        'icon': Icons.air,
      },
      {
        'id': 'birds',
        'name': localizations.soundEffectsBirds,
        'icon': Icons.flutter_dash,
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final localizations = AppLocalizations.of(context)!;
    final effects = _getEffects(localizations);

    // 显示加载状态
    if (!_isInitialized) {
      return Center(
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(localizations.soundEffectsLoading),
            ],
          ),
        ),
      );
    }

    final settings = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Background Sound Effects Section
        Text(
          localizations.soundEffectsBackgroundTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            color: isDark ? Colors.white : theme.colorScheme.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          localizations.soundEffectsBackgroundDescription,
          style: theme.textTheme.bodySmall?.copyWith(
            color: isDark ? Colors.white70 : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 16),

        // Sound Effects Grid - responsive layout
        LayoutBuilder(
          builder: (context, constraints) {
            // 根据屏幕宽度调整列数和比例
            int crossAxisCount;
            double childAspectRatio;

            if (constraints.maxWidth > 400) {
              crossAxisCount = 4;
              childAspectRatio = 3;
            } else if (constraints.maxWidth > 300) {
              crossAxisCount = 2;
              childAspectRatio = 2.8;
            } else {
              crossAxisCount = 2;
              childAspectRatio = 2.5;
            }

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                childAspectRatio: childAspectRatio,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: effects.length,
              itemBuilder: (context, index) {
                final effect = effects[index];
                final effectId = effect['id'] as String;
                final isSelected = (_effectVolumes[effectId] ?? 0.0) > 0;

                return _SoundEffectButton(
                  effect: effectId,
                  name: effect['name'] as String,
                  icon: effect['icon'] as IconData,
                  isSelected: isSelected,
                  onTap: () => _toggleEffect(effectId),
                );
              },
            );
          },
        ),
        const SizedBox(height: 24),

        // Volume Control Section
        Text(
          localizations.soundEffectsVolumeControl,
          style: theme.textTheme.titleMedium?.copyWith(
            color: isDark ? Colors.white : theme.colorScheme.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),

        // Volume Slider
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: const Color(0xFF32B8C6),
            inactiveTrackColor: isDark
                ? Colors.white.withValues(alpha: 0.3)
                : Colors.grey.withValues(alpha: 0.3),
            thumbColor: const Color(0xFF32B8C6),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            trackHeight: 4,
          ),
          child: Column(
            children: [
              _VolumeRow(
                label: localizations.soundEffectsMasterVolume,
                value: _masterVolume,
                min: 0,
                onChanged: (value) {
                  setState(() => _masterVolume = value);
                  _updatePreview();
                },
              ),
              for (final effect in effects)
                if (_effectVolumes[effect['id']]! > 0)
                  _VolumeRow(
                    label: effect['name'] as String,
                    value: _effectVolumes[effect['id']]!,
                    // 拖到 0 等于取消选择，滑块会突然消失
                    min: 0.05,
                    onChanged: (value) =>
                        _setEffectVolume(effect['id'] as String, value),
                  ),
            ],
          ),
        ),
      ],
    );

    // 按钮固定在底部，选的音效再多也不会被挤出去
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: SingleChildScrollView(child: settings)),
        const SizedBox(height: 16),

        // Action Buttons
        Row(
          children: [
            // Cancel Button
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: isDark ? Colors.white54 : Colors.grey,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  localizations.actionCancel,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white70 : Colors.grey[700],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Confirm Button
            Expanded(
              child: ElevatedButton(
                onPressed: _confirmSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF32B8C6),
                  foregroundColor: AppTheme.darkOnPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  localizations.actionConfirm,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _VolumeRow extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final ValueChanged<double> onChanged;

  const _VolumeRow({
    required this.label,
    required this.value,
    required this.min,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 88,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, 1.0),
            min: min,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _SoundEffectButton extends StatelessWidget {
  final String effect;
  final String name;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SoundEffectButton({
    required this.effect,
    required this.name,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque, // 确保整个区域都能响应点击
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          constraints: const BoxConstraints(minWidth: 100, maxWidth: 140),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF32B8C6)
                : (isDark
                      ? const Color(0xFF3A4A5C)
                      : Colors.grey.withValues(alpha: 0.1)),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF32B8C6)
                  : (isDark
                        ? Colors.white.withValues(alpha: 0.2)
                        : Colors.grey.withValues(alpha: 0.3)),
              width: 1,
            ),
          ),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected
                    ? AppTheme.darkOnPrimary
                    : (isDark ? Colors.white70 : Colors.grey[600]),
                size: 20,
              ),
              const SizedBox(height: 4),
              Flexible(
                child: Text(
                  name,
                  style: TextStyle(
                    color: isSelected
                        ? AppTheme.darkOnPrimary
                        : (isDark ? Colors.white70 : Colors.grey[600]),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
