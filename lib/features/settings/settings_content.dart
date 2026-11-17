import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';

class SettingsContent extends StatelessWidget {
  const SettingsContent({
    required this.settings,
    required this.category,
    required this.appVersion,
    required this.onChanged,
    this.appVersionError,
    this.cheatSettings,
    super.key,
  });

  final AppSettings settings;
  final SettingsCategory category;
  final String appVersion;
  final String? appVersionError;
  final Widget? cheatSettings;
  final ValueChanged<AppSettings> onChanged;

  @override
  Widget build(BuildContext context) {
    return switch (category) {
      SettingsCategory.video => _videoSettings(),
      SettingsCategory.audio => _audioSettings(),
      SettingsCategory.layouts => _layoutSettings(),
      SettingsCategory.misc => _miscSettings(),
      SettingsCategory.about => _aboutSettings(),
    };
  }

  Widget _videoSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading('Screen shape'),
        SegmentedButton<VideoAspectMode>(
          segments: const [
            ButtonSegment(
              value: VideoAspectMode.original,
              label: Text('Original 3:2'),
            ),
            ButtonSegment(
              value: VideoAspectMode.stretch,
              label: Text('Stretch to screen'),
            ),
          ],
          selected: {settings.videoAspectMode},
          onSelectionChanged: (value) => onChanged(
            settings.copyWith(videoAspectMode: value.single),
          ),
        ),
        const SizedBox(height: 24),
        const _SectionHeading('Pixel filtering'),
        SegmentedButton<PixelFilterMode>(
          segments: const [
            ButtonSegment(value: PixelFilterMode.sharp, label: Text('Sharp')),
            ButtonSegment(
              value: PixelFilterMode.smooth,
              label: Text('Smooth'),
            ),
          ],
          selected: {settings.pixelFilterMode},
          onSelectionChanged: (value) =>
              onChanged(settings.copyWith(pixelFilterMode: value.single)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Scanlines'),
          value: settings.showScanlines,
          onChanged: (value) =>
              onChanged(settings.copyWith(showScanlines: value)),
        ),
      ],
    );
  }

  Widget _audioSettings() {
    return Column(
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Mute'),
          value: settings.audioMuted,
          onChanged: (value) => onChanged(settings.copyWith(audioMuted: value)),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Volume'),
          trailing: Text('${settings.audioVolumePercent}%'),
        ),
        Slider(
          value: settings.audioVolumePercent.toDouble(),
          min: 0,
          max: 100,
          divisions: 100,
          label: '${settings.audioVolumePercent}%',
          onChanged: (value) => onChanged(
            settings.copyWith(audioVolumePercent: value.round()),
          ),
        ),
      ],
    );
  }

  Widget _layoutSettings() {
    return Column(
      children: [
        _ValueSlider(
          label: 'Control size',
          value: settings.controlScale,
          min: 0.75,
          max: 1.25,
          divisions: 10,
          onChanged: (value) =>
              onChanged(settings.copyWith(controlScale: value)),
        ),
        _ValueSlider(
          label: 'Control opacity',
          value: settings.controlOpacity,
          min: 0.25,
          max: 1,
          divisions: 15,
          onChanged: (value) =>
              onChanged(settings.copyWith(controlOpacity: value)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Left-handed controls'),
          value: settings.leftHandedControls,
          onChanged: (value) =>
              onChanged(settings.copyWith(leftHandedControls: value)),
        ),
      ],
    );
  }

  Widget _miscSettings() {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Fast-forward speed'),
          trailing: DropdownButton<int>(
            value: settings.fastForwardMultiplier,
            items: const [2, 3, 4, 8]
                .map(
                  (speed) => DropdownMenuItem(
                    value: speed,
                    child: Text('${speed}x'),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                onChanged(settings.copyWith(fastForwardMultiplier: value));
              }
            },
          ),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Auto-save on close'),
          subtitle: const Text('Save a separate resume point for this game.'),
          value: settings.autoSaveOnClose,
          onChanged: (value) =>
              onChanged(settings.copyWith(autoSaveOnClose: value)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Auto-load on launch'),
          subtitle: const Text('Resume this game from its last auto-save.'),
          value: settings.autoLoadOnLaunch,
          onChanged: (value) =>
              onChanged(settings.copyWith(autoLoadOnLaunch: value)),
        ),
        const Divider(),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Enable cheats'),
          subtitle: const Text('Allow enabled cheats for games.'),
          value: settings.cheatsEnabled,
          onChanged: (value) =>
              onChanged(settings.copyWith(cheatsEnabled: value)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Keep screen awake'),
          subtitle: const Text('Pause sleep while emulating a game.'),
          value: settings.keepScreenAwake,
          onChanged: (value) =>
              onChanged(settings.copyWith(keepScreenAwake: value)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Vibration feedback'),
          subtitle: const Text('Haptics for controller input.'),
          value: settings.enableVibration,
          onChanged: (value) =>
              onChanged(settings.copyWith(enableVibration: value)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Performance profile'),
          subtitle: const Text('Enable existing performance instrumentation.'),
          value: settings.performanceProfile,
          onChanged: (value) =>
              onChanged(settings.copyWith(performanceProfile: value)),
        ),
        if (cheatSettings != null) ...[
          const Divider(),
          cheatSettings!,
        ],
      ],
    );
  }

  Widget _aboutSettings() {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('App version'),
          subtitle: Text(
            appVersionError ??
                (appVersion.isEmpty ? 'Loading app version…' : appVersion),
          ),
        ),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Emulator core'),
          subtitle: Text('mGBA · Mozilla Public License 2.0 (MPL-2.0)'),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(label, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}

class _ValueSlider extends StatelessWidget {
  const _ValueSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(label),
          trailing: Text('${(value * 100).round()}%'),
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
