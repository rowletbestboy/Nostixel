import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';
import '../../core/models/game_cheat.dart';
import '../settings/settings_content.dart';

Future<void> showPlayerSettingsSheet({
  required BuildContext context,
  required AppSettings settings,
  required String appVersion,
  required Future<bool> Function(AppSettings settings) onChanged,
  required String romIdentity,
  required List<GameCheat> cheats,
  required Future<bool> Function(List<GameCheat> cheats) onCheatsChanged,
  SettingsCategory initialCategory = SettingsCategory.video,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _PlayerSettingsSheet(
      settings: settings,
      appVersion: appVersion,
      onChanged: onChanged,
      romIdentity: romIdentity,
      cheats: cheats,
      onCheatsChanged: onCheatsChanged,
      initialCategory: initialCategory,
    ),
  );
}

class PlayerCheatSettings extends StatelessWidget {
  const PlayerCheatSettings({
    required this.romIdentity,
    required this.cheats,
    required this.onChanged,
    super.key,
  });

  final String romIdentity;
  final List<GameCheat> cheats;
  final Future<bool> Function(List<GameCheat> cheats) onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Game cheats',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        for (final cheat in cheats)
          ListTile(
            key: ValueKey('player-cheat-${cheat.id}'),
            contentPadding: EdgeInsets.zero,
            title: Text(cheat.name),
            subtitle: Text(cheat.code),
            leading: IconButton(
              tooltip: 'Edit ${cheat.name}',
              onPressed: () => _editCheat(context, cheat),
              icon: const Icon(Icons.edit_rounded),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Switch(
                  key: ValueKey('cheat-enabled-${cheat.id}'),
                  value: cheat.enabled,
                  onChanged: (enabled) async {
                    final updated = _copyWith(cheat, enabled: enabled);
                    await onChanged([
                      for (final item in cheats)
                        if (item.id == cheat.id) updated else item,
                    ]);
                  },
                ),
                IconButton(
                  tooltip: 'Delete ${cheat.name}',
                  onPressed: () async {
                    await onChanged(
                      cheats.where((item) => item.id != cheat.id).toList(),
                    );
                  },
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          onPressed: () => _editCheat(context, null),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add cheat'),
        ),
      ],
    );
  }

  Future<void> _editCheat(BuildContext context, GameCheat? original) async {
    final draft = await showDialog<_CheatDraft>(
      context: context,
      builder: (context) => _CheatEditorDialog(original: original),
    );
    if (draft == null || !context.mounted) return;
    final updated = GameCheat(
      id: original?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      romIdentity: romIdentity,
      name: draft.name,
      code: draft.code,
      enabled: original?.enabled ?? true,
    );
    await onChanged([
      for (final item in cheats)
        if (item.id == updated.id) updated else item,
      if (original == null) updated,
    ]);
  }

  GameCheat _copyWith(GameCheat cheat, {required bool enabled}) => GameCheat(
    id: cheat.id,
    romIdentity: cheat.romIdentity,
    name: cheat.name,
    code: cheat.code,
    enabled: enabled,
  );
}

class _CheatDraft {
  const _CheatDraft({required this.name, required this.code});

  final String name;
  final String code;
}

class _CheatEditorDialog extends StatefulWidget {
  const _CheatEditorDialog({required this.original});

  final GameCheat? original;

  @override
  State<_CheatEditorDialog> createState() => _CheatEditorDialogState();
}

class _CheatEditorDialogState extends State<_CheatEditorDialog> {
  String? _validationError;
  late final TextEditingController _nameController = TextEditingController(
    text: widget.original?.name ?? '',
  );
  late final TextEditingController _codeController = TextEditingController(
    text: widget.original?.code ?? '',
  );

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final original = widget.original;
    return AlertDialog(
      title: Text(original == null ? 'Add cheat' : 'Edit cheat'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('cheat-name-input'),
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Cheat name'),
            textCapitalization: TextCapitalization.sentences,
          ),
          TextField(
            key: const ValueKey('cheat-code-input'),
            controller: _codeController,
            decoration: const InputDecoration(labelText: 'Cheat code'),
            maxLines: 2,
          ),
          if (_validationError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _validationError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameController.text.trim();
            final code = _codeController.text.trim();
            if (name.isEmpty || code.isEmpty) {
              setState(() => _validationError = 'Name and code are required.');
              return;
            }
            Navigator.pop(context, _CheatDraft(name: name, code: code));
          },
          child: const Text('Save cheat'),
        ),
      ],
    );
  }
}

class _PlayerSettingsSheet extends StatefulWidget {
  const _PlayerSettingsSheet({
    required this.settings,
    required this.appVersion,
    required this.onChanged,
    required this.romIdentity,
    required this.cheats,
    required this.onCheatsChanged,
    required this.initialCategory,
  });

  final AppSettings settings;
  final String appVersion;
  final Future<bool> Function(AppSettings settings) onChanged;
  final String romIdentity;
  final List<GameCheat> cheats;
  final Future<bool> Function(List<GameCheat> cheats) onCheatsChanged;
  final SettingsCategory initialCategory;

  @override
  State<_PlayerSettingsSheet> createState() => _PlayerSettingsSheetState();
}

class _PlayerSettingsSheetState extends State<_PlayerSettingsSheet> {
  late SettingsCategory _category = widget.initialCategory;
  late AppSettings _settings = widget.settings;
  late List<GameCheat> _cheats = List.of(widget.cheats);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FractionallySizedBox(
        heightFactor: 0.9,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Player settings',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close settings',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              DropdownButton<SettingsCategory>(
                value: _category,
                isExpanded: true,
                items: SettingsCategory.values
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(_categoryLabel(category)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: SettingsContent(
                    settings: _settings,
                    category: _category,
                    appVersion: widget.appVersion,
                    cheatSettings: _category == SettingsCategory.misc
                        ? PlayerCheatSettings(
                            romIdentity: widget.romIdentity,
                            cheats: _cheats,
                            onChanged: _handleCheatsChanged,
                          )
                        : null,
                    onChanged: _handleSettingsChanged,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _categoryLabel(SettingsCategory category) => switch (category) {
    SettingsCategory.video => 'Video',
    SettingsCategory.audio => 'Audio',
    SettingsCategory.layouts => 'Layouts',
    SettingsCategory.misc => 'Misc',
    SettingsCategory.about => 'About',
  };

  void _handleSettingsChanged(AppSettings settings) {
    final previous = _settings;
    setState(() => _settings = settings);
    widget.onChanged(settings).then((accepted) {
      if (!accepted && mounted) setState(() => _settings = previous);
    });
  }

  Future<bool> _handleCheatsChanged(List<GameCheat> cheats) async {
    final accepted = await widget.onCheatsChanged(cheats);
    if (accepted && mounted) setState(() => _cheats = List.of(cheats));
    return accepted;
  }
}
