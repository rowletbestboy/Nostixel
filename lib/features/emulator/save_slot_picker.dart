import 'package:flutter/material.dart';

import '../../core/models/save_state.dart';

enum SaveSlotPickerMode { save, load }

Future<int?> showSaveSlotPicker({
  required BuildContext context,
  required String romIdentity,
  required List<SaveState> saves,
  required SaveSlotPickerMode mode,
}) {
  return showDialog<int>(
    context: context,
    builder: (context) => SaveSlotPicker(
      romIdentity: romIdentity,
      saves: saves,
      mode: mode,
    ),
  );
}

class SaveSlotPicker extends StatelessWidget {
  const SaveSlotPicker({
    required this.romIdentity,
    required this.saves,
    required this.mode,
    super.key,
  });

  final String romIdentity;
  final List<SaveState> saves;
  final SaveSlotPickerMode mode;

  @override
  Widget build(BuildContext context) {
    final occupied = {
      for (final save in saves)
        if (save.romIdentity == romIdentity) save.slot: save,
    };
    final saving = mode == SaveSlotPickerMode.save;
    return AlertDialog(
      title: Text(saving ? 'Save game' : 'Load save'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var slot = 1; slot <= SaveState.slotCount; slot++)
            ListTile(
              key: ValueKey('save-slot-$slot'),
              title: Text('Slot $slot'),
              subtitle: Text(
                occupied[slot] == null
                    ? 'Empty'
                    : 'Saved ${_formatTime(occupied[slot]!.lastSavedAt)}',
              ),
              onTap: () => _select(context, slot, occupied[slot]),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Future<void> _select(
    BuildContext context,
    int slot,
    SaveState? existing,
  ) async {
    final saving = mode == SaveSlotPickerMode.save;
    if (existing != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(saving ? 'Overwrite save?' : 'Load save?'),
          content: Text(
            saving
                ? 'Replace the save in Slot $slot?'
                : 'Replace the current game state with Slot $slot?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(saving ? 'Overwrite' : 'Load save'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }
    Navigator.pop(context, slot);
  }

  String _formatTime(DateTime time) {
    final local = time.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')} $hour:$minute';
  }
}
