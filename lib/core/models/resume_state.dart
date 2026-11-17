import 'dart:typed_data';

class ResumeState {
  ResumeState({
    required this.romIdentity,
    required this.romPath,
    required Uint8List stateData,
    required this.savedAt,
  }) : stateData = Uint8List.fromList(stateData) {
    if (romIdentity.trim().isEmpty) {
      throw ArgumentError.value(
        romIdentity,
        'romIdentity',
        'must not be empty',
      );
    }
    if (romPath.trim().isEmpty) {
      throw ArgumentError.value(romPath, 'romPath', 'must not be empty');
    }
    if (stateData.isEmpty) {
      throw ArgumentError.value(stateData, 'stateData', 'must not be empty');
    }
  }

  final String romIdentity;
  final String romPath;
  final Uint8List stateData;
  final DateTime savedAt;
}
