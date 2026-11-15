import 'dart:typed_data';

class SaveState {
  SaveState({
    required this.romPath,
    String? romIdentity,
    required this.slot,
    required Uint8List stateData,
    required this.lastSavedAt,
  }) : romIdentity = romIdentity ?? romPath,
       stateData = Uint8List.fromList(stateData) {
    if (romPath.trim().isEmpty) {
      throw ArgumentError.value(romPath, 'romPath', 'must not be empty');
    }
    if (this.romIdentity.trim().isEmpty) {
      throw ArgumentError.value(
        this.romIdentity,
        'romIdentity',
        'must not be empty',
      );
    }
    if (slot < 1 || slot > slotCount) {
      throw ArgumentError.value(
        slot,
        'slot',
        'must be between 1 and $slotCount',
      );
    }
    if (stateData.isEmpty) {
      throw ArgumentError.value(stateData, 'stateData', 'must not be empty');
    }
  }

  static const slotCount = 3;

  final String romPath;
  final String romIdentity;
  final int slot;
  final Uint8List stateData;
  final DateTime lastSavedAt;

  String get id => '$romIdentity::$slot';

  String get label => 'Slot ${slot.toString().padLeft(2, '0')}';
}
