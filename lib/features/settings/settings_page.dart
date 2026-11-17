import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../core/models/app_settings.dart';
import 'settings_content.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  AppSettings? _settings;
  AppSettings? _pendingSettings;
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsProvider, (previous, next) {
      next.whenData((settings) {
        if (mounted) setState(() => _settings = settings);
      });
    });

    final settingsAsync = ref.watch(settingsProvider);
    final appVersionAsync = ref.watch(appVersionProvider);
    return DefaultTabController(
      length: SettingsCategory.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Settings'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Video'),
              Tab(text: 'Audio'),
              Tab(text: 'Layouts'),
              Tab(text: 'Misc'),
              Tab(text: 'About'),
            ],
          ),
        ),
        body: settingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) =>
              Center(child: Text('Unable to load settings: $error')),
          data: (loadedSettings) {
            final settings = _settings ?? loadedSettings;
            final appVersion = appVersionAsync.value ?? '';
            final appVersionError = appVersionAsync.hasError
                ? 'Unable to load app version: ${appVersionAsync.error}'
                : null;
            return TabBarView(
              children: [
                for (final category in SettingsCategory.values)
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: SettingsContent(
                      settings: settings,
                      category: category,
                      appVersion: appVersion,
                      appVersionError: appVersionError,
                      onChanged: _updateSettings,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _updateSettings(AppSettings settings) {
    setState(() {
      _settings = settings;
      _pendingSettings = settings;
    });
    if (!_isSaving) _savePendingSettings();
  }

  Future<void> _savePendingSettings() async {
    _isSaving = true;
    try {
      while (true) {
        final settings = _pendingSettings;
        if (settings == null) break;
        _pendingSettings = null;
        final storage = await ref.read(storageServiceProvider.future);
        await storage.saveSettings(settings);
      }
      ref.invalidate(settingsProvider);
    } catch (error) {
      _pendingSettings = null;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save settings: $error')),
      );
    } finally {
      _isSaving = false;
    }
  }
}
