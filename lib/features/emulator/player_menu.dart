import 'package:flutter/material.dart';

enum PlayerMenuAction {
  save,
  load,
  addCheats,
  settings,
  toggleFastForward,
  reset,
  close,
}

class PlayerMenu extends StatelessWidget {
  const PlayerMenu({
    required this.onAction,
    required this.fastForwardEnabled,
    super.key,
  });

  final ValueChanged<PlayerMenuAction> onAction;
  final bool fastForwardEnabled;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<PlayerMenuAction>(
      tooltip: 'Player menu',
      icon: const Icon(Icons.menu_rounded),
      onSelected: onAction,
      itemBuilder: (context) => [
        _item(PlayerMenuAction.save, Icons.save_rounded, 'Save'),
        _item(PlayerMenuAction.load, Icons.restore_rounded, 'Load'),
        _item(PlayerMenuAction.addCheats, Icons.add_rounded, 'Add cheats'),
        _item(PlayerMenuAction.settings, Icons.settings_rounded, 'Settings'),
        PopupMenuItem(
          value: PlayerMenuAction.toggleFastForward,
          child: Row(
            children: [
              Icon(
                fastForwardEnabled
                    ? Icons.check_circle_rounded
                    : Icons.fast_forward_rounded,
              ),
              const SizedBox(width: 12),
              const Text('Fast forward'),
            ],
          ),
        ),
        _item(PlayerMenuAction.reset, Icons.restart_alt_rounded, 'Reset'),
        _item(PlayerMenuAction.close, Icons.close_rounded, 'Close'),
      ],
    );
  }

  PopupMenuItem<PlayerMenuAction> _item(
    PlayerMenuAction action,
    IconData icon,
    String label,
  ) {
    return PopupMenuItem(
      value: action,
      child: Row(
        children: [Icon(icon), const SizedBox(width: 12), Text(label)],
      ),
    );
  }
}
