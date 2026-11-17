import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/emulator/emulator_page.dart';
import '../features/emulator/emulator_launch_request.dart';
import '../features/imports/imports_page.dart';
import '../features/library/library_page.dart';
import '../features/settings/settings_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/library',
    routes: [
      GoRoute(
        path: '/player',
        builder: (context, state) {
          final romIdentity = state.uri.queryParameters['romIdentity'];
          final request = state.extra;
          if (romIdentity == null ||
              request is! EmulatorLaunchRequest ||
              request.romIdentity != romIdentity) {
            return const _InvalidPlayerLaunchPage();
          }
          return EmulatorPage(
            launchRequest: request,
            romPath: request.romPath,
            romIdentity: request.romIdentity,
            gameTitle: request.title,
            immersive: true,
          );
        },
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/library',
            builder: (context, state) => const LibraryPage(),
          ),
          GoRoute(
            path: '/imports',
            builder: (context, state) => const ImportsPage(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsPage(),
          ),
        ],
      ),
    ],
  );
});

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    int selectedIndex = 0;
    switch (location) {
      case '/imports':
        selectedIndex = 1;
        break;
      case '/settings':
        selectedIndex = 2;
        break;
      default:
        selectedIndex = 0;
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          switch (index) {
            case 0:
              context.go('/library');
              break;
            case 1:
              context.go('/imports');
              break;
            case 2:
              context.go('/settings');
              break;
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.library_books_rounded),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.upload_file_rounded),
            label: 'Imports',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _InvalidPlayerLaunchPage extends StatelessWidget {
  const _InvalidPlayerLaunchPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Unable to open this game.'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.go('/library'),
              child: const Text('Return to Library'),
            ),
          ],
        ),
      ),
    );
  }
}
