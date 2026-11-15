import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/emulator/emulator_page.dart';
import '../features/emulator/emulator_launch_request.dart';
import '../features/imports/imports_page.dart';
import '../features/library/library_page.dart';
import '../features/saves/saves_page.dart';
import '../features/settings/settings_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/library',
    routes: [
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/library',
            builder: (context, state) => const LibraryPage(),
          ),
          GoRoute(
            path: '/emulator',
            builder: (context, state) {
              final request = state.extra is EmulatorLaunchRequest
                  ? state.extra! as EmulatorLaunchRequest
                  : null;
              return EmulatorPage(
                launchRequest: request,
                romPath: request?.romPath,
                romIdentity: request?.romIdentity,
                gameTitle: request?.title,
                immersive: true,
              );
            },
          ),
          GoRoute(
            path: '/imports',
            builder: (context, state) => const ImportsPage(),
          ),
          GoRoute(
            path: '/saves',
            builder: (context, state) => const SavesPage(),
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
      case '/emulator':
        selectedIndex = 1;
        break;
      case '/imports':
        selectedIndex = 2;
        break;
      case '/saves':
        selectedIndex = 3;
        break;
      case '/settings':
        selectedIndex = 4;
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
              context.go('/emulator');
              break;
            case 2:
              context.go('/imports');
              break;
            case 3:
              context.go('/saves');
              break;
            case 4:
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
            icon: Icon(Icons.gamepad_rounded),
            label: 'Emulator',
          ),
          NavigationDestination(
            icon: Icon(Icons.upload_file_rounded),
            label: 'Imports',
          ),
          NavigationDestination(
            icon: Icon(Icons.sd_card_rounded),
            label: 'Saves',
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
