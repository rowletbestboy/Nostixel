import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../emulator/emulator_launch_request.dart';

class LibraryPage extends ConsumerWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final libraryAsync = ref.watch(libraryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
        actions: [
          IconButton(
            onPressed: () => context.push('/imports'),
            icon: const Icon(Icons.file_upload_rounded),
          ),
        ],
      ),
      body: libraryAsync.when(
        data: (games) {
          if (games.isEmpty) {
            return const Center(child: Text('No ROMs imported yet.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: games.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final game = games[index];
              final accent = Color(game.coverAccent);
              return InkWell(
                onTap: () {
                  final launchRequest = EmulatorLaunchRequest(
                    romPath: game.romPath!,
                    romIdentity: game.saveIdentity ?? game.romPath!,
                    title: game.title,
                  );
                  context.push(
                    Uri(
                      path: '/player',
                      queryParameters: {
                        'romIdentity': launchRequest.romIdentity,
                      },
                    ).toString(),
                    extra: launchRequest,
                  );
                },
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        accent.withValues(alpha: 0.8),
                        AppColors.midnight,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.gray.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppColors.midnight,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Image.asset(
                          'assets/Nostixel clean no text.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(game.title, style: AppTypography.title),
                            const SizedBox(height: 4),
                            Text(
                              game.developer,
                              style: AppTypography.body.copyWith(
                                color: AppColors.gray,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  size: 16,
                                  color: AppColors.teal,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${game.playTimeMinutes} min played',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.teal,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (game.favorite)
                        const Icon(
                          Icons.favorite_rounded,
                          color: AppColors.goldenAccent,
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        error: (error, stackTrace) =>
            Center(child: Text('Unable to load library: $error')),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
