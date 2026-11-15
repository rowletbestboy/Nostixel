import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../app/theme/app_colors.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);

    return settingsAsync.when(
      data: (settings) {
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            children: [
              SwitchListTile.adaptive(
                title: const Text('Keep screen awake'),
                subtitle: const Text('Pause sleep while emulating a game.'),
                value: settings.keepScreenAwake,
                onChanged: (value) async {
                  final storage = await ref.read(storageServiceProvider.future);
                  await storage.saveSettings(
                    settings.copyWith(keepScreenAwake: value),
                  );
                  ref.invalidate(settingsProvider);
                },
              ),
              SwitchListTile.adaptive(
                title: const Text('Vibration feedback'),
                subtitle: const Text('Haptics for controller input.'),
                value: settings.enableVibration,
                onChanged: (value) async {
                  final storage = await ref.read(storageServiceProvider.future);
                  await storage.saveSettings(
                    settings.copyWith(enableVibration: value),
                  );
                  ref.invalidate(settingsProvider);
                },
              ),
              SwitchListTile.adaptive(
                title: const Text('Performance profile'),
                subtitle: const Text(
                  'Lean on ARM64 and low-power optimisation.',
                ),
                value: settings.performanceProfile,
                onChanged: (value) async {
                  final storage = await ref.read(storageServiceProvider.future);
                  await storage.saveSettings(
                    settings.copyWith(performanceProfile: value),
                  );
                  ref.invalidate(settingsProvider);
                },
              ),
              const Divider(color: AppColors.gray),
              const ListTile(
                leading: Icon(Icons.info_outline_rounded),
                title: Text('Build status'),
                subtitle: Text(
                  'Emulator core integration scaffolded for Android NDK',
                ),
              ),
            ],
          ),
        );
      },
      error: (error, stackTrace) =>
          Center(child: Text('Settings unavailable: $error')),
      loading: () => const Center(child: CircularProgressIndicator()),
    );
  }
}
