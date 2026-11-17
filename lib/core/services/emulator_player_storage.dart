import '../models/game_cheat.dart';
import '../models/app_settings.dart';
import '../models/resume_state.dart';
import '../models/save_state.dart';

abstract interface class EmulatorPlayerStorage {
  Future<void> saveSettings(AppSettings settings);
  Future<String> cartridgeSaveFilePathForIdentity(String romIdentity);
  Future<List<SaveState>> loadSaveStates({String? romIdentity});
  Future<SaveState?> loadSaveState({
    required String romIdentity,
    required int slot,
  });
  Future<void> saveSaveState(SaveState saveState);
  Future<ResumeState?> loadResumeState(String romIdentity);
  Future<void> saveResumeState(ResumeState state);
  Future<List<GameCheat>> loadGameCheats(String romIdentity);
  Future<void> saveGameCheat(GameCheat cheat);
  Future<void> deleteGameCheat(String romIdentity, String id);
}
