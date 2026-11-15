import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/models/save_state.dart';

class SavesPage extends ConsumerWidget {
  const SavesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storageAsync = ref.watch(storageServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Saves')),
      body: storageAsync.when(
        data: (storage) => FutureBuilder<List<SaveState>>(
          future: storage.loadSaveStates(),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Text('Save storage unavailable: ${snapshot.error}'),
              );
            }

            final saveStates = snapshot.data ?? const <SaveState>[];
            if (saveStates.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.save_outlined,
                        size: 44,
                        color: AppColors.gray,
                      ),
                      const SizedBox(height: 12),
                      Text('No saved states yet', style: AppTypography.title),
                      const SizedBox(height: 8),
                      Text(
                        'Load a game and save to one of its three slots.',
                        textAlign: TextAlign.center,
                        style: AppTypography.body.copyWith(
                          color: AppColors.gray,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => context.go('/emulator'),
                        icon: const Icon(Icons.gamepad_rounded),
                        label: const Text('Open emulator'),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: saveStates.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final save = saveStates[index];
                final time = save.lastSavedAt.toLocal().toString().substring(
                  0,
                  16,
                );

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F1B31),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.teal.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.save_rounded, color: AppColors.teal),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(save.label, style: AppTypography.title),
                            const SizedBox(height: 4),
                            Text(
                              '${save.romPath.split(Platform.pathSeparator).last} · $time',
                              style: AppTypography.body.copyWith(
                                color: AppColors.gray,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
        error: (error, stackTrace) =>
            Center(child: Text('Save storage unavailable: $error')),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
