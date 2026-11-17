# Immersive Game Player Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the in-shell emulator page with an immersive portrait/landscape player, per-game save/load, configurable settings, and functional mGBA audio and cheats.

**Architecture:** Keep GoRouter, Riverpod, SQLite, and the existing mGBA core. Make imports return to the Library, put gameplay on a root route outside the app shell, and use a small `EmulatorSession` interface to isolate the FFI lifecycle and allow player behavior to be tested. Store preferences in SharedPreferences and per-game manual saves, resume snapshots, and cheat entries in separate SQLite repositories.

**Tech Stack:** Flutter/Dart, Riverpod, GoRouter, SQLite, Dart FFI, Android NDK/C++, bundled mGBA, `flutter_pcm_sound ^3.3.3`, `package_info_plus ^10.2.2`.

**Spec:** `docs/superpowers/specs/2026-11-15-immersive-player-design.md`

## Global Constraints

- After a successful import, return to the Library; importing must not launch the game automatically.
- Manual saves and loads are scoped to the currently open game and use its existing three-slot picker; no cross-game save picker or standalone Saves destination.
- Auto-save uses a separate per-game resume snapshot and never overwrites a manual slot.
- Keep the GBA frame at its native 3:2 aspect ratio and nearest-neighbor pixels by default.
- Preserve existing controller input mapping, cartridge saves, and all three manual save slots.
- Coordinate reset, cheat changes, and save/load with the core at safe frame boundaries.
- Keep audio queues bounded and do not let audio work back up the frame loop; report audio initialization/output failures.
- Do not add a new ROM format or emulator core, change mGBA timing, or add reduced-accuracy performance hacks.

## Review Focus

1. **GBA and ZIP import completion:** after invalidating `libraryProvider`, the new game is visible on the Library and no player route is opened. Pin this in `test/rom_import_flow_test.dart`.
2. **Rotation and player teardown:** portrait/landscape layout remains usable, and closing via menu, Back, or app lifecycle restores system UI and releases held inputs. Pin layout and exit paths in `test/emulator_player_test.dart`.
3. **Per-game save isolation:** an auto-resume snapshot cannot overwrite or appear as any of the three manual slots, and another ROM cannot load it. Pin this in `test/resume_state_repository_test.dart` and `test/save_state_repository_test.dart`.
4. **PCM backpressure and failure:** audio buffering stays within the configured bound, pauses/flushes with gameplay, and output initialization errors are surfaced. Pin these in `test/emulator_audio_service_test.dart`.
5. **Cheat validity and isolation:** malformed or unsupported codes are rejected visibly, and stored/applied codes for one ROM never affect another. Pin persistence in `test/game_cheat_repository_test.dart` and bridge operations in the emulator session tests.

---

## File Structure

- `lib/app/router.dart` — root player route and the remaining Library/Imports/Settings shell destinations.
- `lib/app/app.dart` — providers for the emulator session factory, storage, settings, and app version metadata.
- `lib/features/imports/imports_page.dart` — invalidate the Library and return there after a successful import.
- `lib/features/library/library_page.dart` — launch the selected game on the root player route.
- `lib/core/models/app_settings.dart` — typed video, audio, layout, and miscellaneous preferences plus defaults.
- `lib/core/models/game_cheat.dart` — validated game-owned cheat entry.
- `lib/core/models/resume_state.dart` — per-game automatic resume snapshot metadata and bytes.
- `lib/core/services/storage_service.dart` — settings, resume-state, and cheat repository facade.
- `lib/core/services/resume_state_repository.dart` — separate one-per-ROM automatic resume persistence.
- `lib/core/services/game_cheat_repository.dart` — per-ROM cheat persistence.
- `lib/core/services/emulator_session.dart` — testable per-game core interface and PCM chunk type.
- `lib/core/services/emulator_bridge.dart` — FFI bindings and concrete session/factory.
- `android/app/src/main/cpp/include/nostixel_ffi.h` — C ABI for reset, audio, and cheat operations.
- `android/app/src/main/cpp/src/nostixel_bridge.cpp` — mGBA reset, audio-buffer draining, and cheat-device operations.
- `lib/features/emulator/emulator_frame_loop.dart` — normal-speed and fast-forward frame stepping.
- `lib/features/emulator/emulator_audio_service.dart` — bounded feed between an emulator session and `flutter_pcm_sound`.
- `lib/features/emulator/emulator_player_layout.dart` — adaptive portrait/landscape game image and controls.
- `lib/features/emulator/player_menu.dart` — in-game action menu.
- `lib/features/emulator/save_slot_picker.dart` — the active game's three manual save slots.
- `lib/features/emulator/player_settings_sheet.dart` — in-player access to the shared settings categories.
- `lib/features/emulator/player_system_ui.dart` — injectable enter/restore system UI behavior.
- `lib/features/settings/settings_content.dart` — reusable settings category content shared with the app Settings screen.
- `lib/features/settings/settings_page.dart` — app-level Video, Audio, Layouts, Misc, and About sections.
- `lib/features/emulator/emulator_page.dart` — session lifecycle, immersive system UI, and action coordination.
- `lib/features/emulator/emulator_controls.dart` — responsive sizing, opacity, and handedness.
- `lib/features/emulator/emulator_frame_image.dart` — configurable aspect handling, filter quality, and scanlines.
- `lib/features/saves/saves_page.dart` — remove the obsolete standalone cross-game saves destination.
- `test/rom_import_flow_test.dart`, `test/player_navigation_test.dart` — import/library/player routing regressions.
- New focused tests: `app_settings_test.dart`, `settings_content_test.dart`, `resume_state_repository_test.dart`, `game_cheat_repository_test.dart`, `emulator_session_test.dart`, `emulator_audio_service_test.dart`, `emulator_player_layout_test.dart`, and `emulator_player_test.dart`.

## Task 1: Return Imports to the Library and Separate the Player Route

**Files:**
- Modify: `lib/app/router.dart`
- Modify: `lib/features/imports/imports_page.dart`
- Modify: `lib/features/library/library_page.dart`
- Delete: `lib/features/saves/saves_page.dart`
- Modify: `test/rom_import_flow_test.dart`
- Modify: `test/player_navigation_test.dart`

**Interfaces:**
- Keep `EmulatorLaunchRequest` as the selected game's route payload.
- The player route is `/player?romIdentity=<identity>`, outside `ShellRoute`; its launch payload must match that identity. Use a query parameter because legacy ROM identities may contain path separators. `AppShell` exposes only Library, Imports, and Settings.

- [ ] **Step 1: Write failing routing tests**

Add/adjust tests named `successful GBA import returns to Library without opening player`, `single-entry ZIP import returns to Library without opening player`, `library game opens player outside the app shell`, and `player route rejects a missing or mismatched launch request`. Assert the imported tile is visible, the player is absent after import, and no `NavigationBar` is present after opening a game. Configure the fake library provider to return newly registered entries after invalidation, and update the Imports destination index after reducing the shell to three entries.

- [ ] **Step 2: Run the focused tests and verify the current behavior fails**

Run: `flutter test test/rom_import_flow_test.dart test/player_navigation_test.dart`
Expected: import tests fail because the current flow opens `/emulator`, and player navigation fails because the player is still inside the shell.

- [ ] **Step 3: Move player navigation out of the shell**

Add a root `/player` route that reads `romIdentity` from the query and consumes `EmulatorLaunchRequest`; reject a missing or mismatched identity/payload. Route Library taps to `/player?romIdentity=<identity>`. Remove Emulator and Saves destinations/routes from `AppShell`, delete the obsolete Saves page, and change successful imports to invalidate `libraryProvider`, return to `/library`, and show import confirmation without launching.

- [ ] **Step 4: Re-run the focused tests**

Run: `flutter test test/rom_import_flow_test.dart test/player_navigation_test.dart`
Expected: PASS; existing multi-entry ZIP selection and import error behavior remain unchanged.

## Task 2: Add Typed Settings and Persist the New Preferences

**Files:**
- Modify: `lib/core/models/app_settings.dart`
- Modify: `lib/core/services/storage_service.dart`
- Modify: `pubspec.yaml`
- Modify: `lib/features/settings/settings_page.dart`
- Create: `lib/features/settings/settings_content.dart`
- Create: `test/app_settings_test.dart`
- Create: `test/settings_content_test.dart`

**Interfaces:**
- `AppSettings` fields are `keepScreenAwake: bool`, `enableVibration: bool`, `performanceProfile: bool`, `videoAspectMode: VideoAspectMode`, `pixelFilterMode: PixelFilterMode`, `showScanlines: bool`, `audioMuted: bool`, `audioVolumePercent: int`, `controlScale: double`, `controlOpacity: double`, `leftHandedControls: bool`, `fastForwardMultiplier: int`, `autoSaveOnClose: bool`, `autoLoadOnLaunch: bool`, and `cheatsEnabled: bool`.
- `AppSettings.defaults()` returns original 3:2 aspect, sharp filtering, scanlines off, audio unmuted at 100%, control scale/opacity 1.0, right-handed layout, 2x fast-forward, cheats off, and both auto-save/load off. `controlScale` is restricted to 0.75–1.25, `controlOpacity` to 0.25–1.0, and `audioVolumePercent` to 0–100.
- `AppSettings.fromStorageValues(Map<String, Object?> values)` reads existing and new keys with defaults for absent keys; `toStorageValues()` returns the full persisted values.
- Add enums `VideoAspectMode { original, stretch }`, `PixelFilterMode { sharp, smooth }`, and `SettingsCategory { video, audio, layouts, misc, about }`.
- Persist the existing `keepScreenAwake`, `enableVibration`, and `performanceProfile` keys unchanged; absent new keys resolve to the documented defaults.
- `SettingsContent({required AppSettings settings, required SettingsCategory category, required ValueChanged<AppSettings> onChanged})` renders one category's controls.
- `appVersionProvider` is a `FutureProvider<String>` backed by `PackageInfo.fromPlatform().version`; `SettingsContent` receives `required String appVersion`.

- [ ] **Step 1: Write failing model and settings-widget tests**

Cover defaults, rejection of out-of-range volume/control values, reading existing preference keys with new keys absent, and the presence/operation of each category's controls. Verify About receives the installed app version through an overridable package-info provider.

- [ ] **Step 2: Run focused tests and verify they fail**

Run: `flutter test test/app_settings_test.dart test/settings_content_test.dart`
Expected: FAIL because the new settings fields/categories do not exist.

- [ ] **Step 3: Implement typed settings, persistence, and category controls**

Use the existing SharedPreferences keys for existing settings, add stable keys for new values, and keep `SettingsContent` reusable by both the app Settings page and the player panel. Use `package_info_plus ^10.2.2` for installed app version metadata. Keep cheat entries out of global preferences; they are stored per ROM in Task 3, while `cheatsEnabled` is the documented global master switch.

- [ ] **Step 4: Run focused tests**

Run: `flutter test test/app_settings_test.dart test/settings_content_test.dart`
Expected: PASS; a legacy preference set retains its old values and receives defaults only for newly added settings.

## Task 3: Persist Per-Game Cheats and Automatic Resume Snapshots

**Files:**
- Create: `lib/core/models/game_cheat.dart`
- Create: `lib/core/models/resume_state.dart`
- Create: `lib/core/services/game_cheat_repository.dart`
- Create: `lib/core/services/resume_state_repository.dart`
- Modify: `lib/core/services/storage_service.dart`
- Create: `test/game_cheat_repository_test.dart`
- Create: `test/resume_state_repository_test.dart`
- Modify: `test/save_state_repository_test.dart`

**Interfaces:**
- `GameCheat({required String id, required String romIdentity, required String name, required String code, required bool enabled})`.
- `ResumeState({required String romIdentity, required String romPath, required Uint8List stateData, required DateTime savedAt})`.
- `StorageService` exposes `loadGameCheats(romIdentity)`, `saveGameCheat(cheat)`, `deleteGameCheat(romIdentity, id)`, `loadResumeState(romIdentity)`, `saveResumeState(state)`, and `deleteResumeState(romIdentity)`.

- [ ] **Step 1: Write failing repository tests**

Test cheat CRUD and isolation between two ROM identities; test that each ROM has one replaceable resume snapshot; test that creating/replacing a resume snapshot does not change `loadSaveStates()` or any manual slot.

- [ ] **Step 2: Run focused tests and verify they fail**

Run: `flutter test test/game_cheat_repository_test.dart test/resume_state_repository_test.dart test/save_state_repository_test.dart`
Expected: FAIL because the per-game tables/repositories are absent.

- [ ] **Step 3: Implement SQLite tables and repositories**

Create `game_cheats` keyed by `(romIdentity, id)` and `resume_states` keyed by `romIdentity`. Keep the existing `save_states` schema and three-slot validation unchanged. Surface SQLite failures to callers.

- [ ] **Step 4: Run focused tests**

Run: `flutter test test/game_cheat_repository_test.dart test/resume_state_repository_test.dart test/save_state_repository_test.dart`
Expected: PASS, including isolation and manual-slot preservation.

## Task 4: Add a Testable Emulator Session and Extend the Native Bridge

**Files:**
- Create: `lib/core/services/emulator_session.dart`
- Modify: `lib/core/services/emulator_bridge.dart`
- Modify: `lib/app/app.dart`
- Modify: `android/app/src/main/cpp/include/nostixel_ffi.h`
- Modify: `android/app/src/main/cpp/src/nostixel_bridge.cpp`
- Create: `test/emulator_session_test.dart`

**Interfaces:**
- `EmulatorSession` exposes `frameWidth: int`, `frameHeight: int`, `frameBytes: Uint8List`, and `lastError: String?` plus `initialize(String romPath, String savePath) -> bool`, `step() -> bool`, `setKeys(int keys)`, `saveState() -> Uint8List`, `loadState(Uint8List stateData) -> bool`, `reset() -> bool`, `readAudioSamples(int maxFrames) -> AudioSampleChunk`, `replaceCheats(List<GameCheat> cheats, {required bool enabled}) -> bool`, and `dispose()`.
- `EmulatorSessionFactory.create()` returns one session with its own native context. `emulatorSessionFactoryProvider` supplies the production FFI factory and is overridable in widget tests.
- `AudioSampleChunk({required int sampleRate, required int channels, required Int16List samples})` contains interleaved signed 16-bit samples; `readAudioSamples(maxFrames)` returns no more than `maxFrames` per channel and reports the core's actual sample rate and channel count.
- Native API additions return explicit status and update `nostixel_last_error` on failure: reset; audio sample rate/read; clear/add/enable cheat operations.

- [ ] **Step 1: Write failing session-contract tests**

Use a fake session to verify frame stepping, reset, save/load, audio chunk shape, and cheat operation errors are observable by the caller.

- [ ] **Step 2: Run the focused test and verify it fails**

Run: `flutter test test/emulator_session_test.dart`
Expected: FAIL because the session contract/factory does not exist.

- [ ] **Step 3: Implement the session adapter and native operations**

Implement `FfiEmulatorSession` over the existing context-based bridge. Use mGBA's reset, audio buffer, and cheat-device APIs; drain only the requested bounded sample count; validate native pointers, buffer sizes, cheat parsing, and initialization state before access. Add `emulatorSessionFactoryProvider` without removing the current low-level performance instrumentation.

- [ ] **Step 4: Run tests and compile the Android native library**

Run: `flutter test test/emulator_session_test.dart`
Expected: PASS.
Run: `flutter build apk --debug`
Expected: PASS with all new C ABI symbols linked and no Android native compile/link errors.

## Task 5: Stream Audio and Implement Fast-Forward Scheduling

**Files:**
- Modify: `pubspec.yaml`
- Modify: `lib/features/emulator/emulator_frame_loop.dart`
- Create: `lib/features/emulator/emulator_audio_service.dart`
- Create: `test/emulator_audio_service_test.dart`
- Modify: `test/emulator_frame_loop_test.dart`

**Interfaces:**
- `EmulatorFrameLoop.setSpeedMultiplier(int multiplier)` accepts only 1, 2, 3, 4, or 8 and runs that many core frames per timer callback while loaded and resumed.
- `EmulatorAudioService` takes an `EmulatorSession` and a PCM-output adapter; it configures `flutter_pcm_sound` with the core sample rate and stereo channel count, applies volume/mute gain, feeds bounded chunks on the plugin's feed callback, and stops/flushes on pause or close.
- The PCM-output adapter is injectable so tests do not require a physical speaker.

- [ ] **Step 1: Write failing audio and frame-loop tests**

Test that a 3x speed callback steps exactly three frames, paused/unloaded loops step none, unsupported multipliers are rejected, audio feeds are bounded, gain/mute are applied, stop flushes pending output, and plugin initialization errors propagate to the player.

- [ ] **Step 2: Run focused tests and verify they fail**

Run: `flutter test test/emulator_audio_service_test.dart test/emulator_frame_loop_test.dart`
Expected: FAIL because speed selection and audio service behavior do not exist.

- [ ] **Step 3: Add the PCM dependency and implement bounded streaming**

Add `flutter_pcm_sound: ^3.3.3`, configure it from `AudioSampleChunk`, and fetch samples only when its feed callback requests them. Keep the queue bounded to less than 100 ms of steady-state audio; pause/flush it when gameplay pauses and mute it during fast-forward. Surface output errors through the session/UI rather than silently dropping the enabled-audio state.

- [ ] **Step 4: Run focused tests**

Run: `flutter test test/emulator_audio_service_test.dart test/emulator_frame_loop_test.dart`
Expected: PASS, with no samples fed after stop and no frame callbacks while paused/unloaded.

## Task 6: Build the Immersive Responsive Player and In-Game Actions

**Files:**
- Modify: `lib/features/emulator/emulator_page.dart`
- Create: `lib/features/emulator/emulator_player_layout.dart`
- Create: `lib/features/emulator/player_menu.dart`
- Create: `lib/features/emulator/save_slot_picker.dart`
- Create: `lib/features/emulator/player_settings_sheet.dart`
- Create: `lib/features/emulator/player_system_ui.dart`
- Modify: `lib/features/emulator/emulator_controls.dart`
- Modify: `lib/features/emulator/emulator_frame_image.dart`
- Modify: `lib/app/app.dart`
- Create: `test/emulator_player_layout_test.dart`
- Create: `test/emulator_player_test.dart`
- Modify: `test/emulator_controls_test.dart`

**Interfaces:**
- `EmulatorPlayerLayout` receives the frame widget, controls, orientation-independent settings, and menu action; portrait places the frame above controls, landscape centers the frame with controls to the sides.
- `PlayerMenu` emits `save`, `load`, `settings`, `toggleFastForward`, `reset`, or `close`; it does not own emulator/storage state.
- `SaveSlotPicker` receives `romIdentity`, the three slot summaries, and a save/load mode; it returns a selected slot or cancellation.
- `EmulatorPage` owns the session lifecycle and coordinates storage/audio/UI services. On entry it creates one session and loads only the routed game; on exit it releases inputs, stops audio, disposes the session, and restores system UI.
- `PlayerSystemUi` exposes `Future<void> enterImmersive()` and `Future<void> restore()`; production uses `SystemChrome`, and tests inject a fake to verify every exit path.

- [ ] **Step 1: Write failing player/layout tests**

Test portrait and landscape layouts at phone-sized constraints without overflow; assert player has no `NavigationBar`/standard `AppBar`; verify menu items and active-ROM-only slot contents; verify menu Close and system Back return to Library and restore system bars; verify Reset requires confirmation and leaves saves intact; verify auto-load failure is visible but starts a fresh game; verify failed auto-save gives Stay/Close without snapshot choices.

- [ ] **Step 2: Run focused tests and verify they fail**

Run: `flutter test test/emulator_player_layout_test.dart test/emulator_player_test.dart test/emulator_controls_test.dart test/player_navigation_test.dart`
Expected: FAIL because current player is in the app shell, lacks the menu and adaptive layout, and uses no session fake.

- [ ] **Step 3: Implement adaptive player, slot picker, and menu coordination**

Use an `AspectRatio` for the default 3:2 frame; apply sharp/smooth filter and scanline preferences; expose control scale, opacity, and left-handed arrangement. The slot picker must display exactly three slots for the active identity, ask before overwrite/restore, and never query all-ROM saves. Add fast-forward toggle, confirmed reset, and Close.

- [ ] **Step 4: Implement lifecycle and settings integration**

Hide system bars only while player is active; restore them on every exit path. Release held inputs and pause/flush audio on lifecycle pause. The Settings menu opens the shared category content without app navigation. Auto-save writes only `ResumeState`; auto-load reads only the same game's resume snapshot. If auto-load fails, show the error and keep the newly booted game playable. If auto-save fails during Close, let the user stay in the game or close without a new snapshot.

- [ ] **Step 5: Run focused player tests**

Run: `flutter test test/emulator_player_layout_test.dart test/emulator_player_test.dart test/emulator_controls_test.dart test/player_navigation_test.dart`
Expected: PASS at the tested portrait/landscape sizes; Back, Close, reset, settings, and slot selection retain the specified behavior.

## Task 7: Integrate Per-Game Cheats, Settings, and Full Regression Verification

**Files:**
- Modify: `lib/features/settings/settings_content.dart`
- Modify: `lib/features/emulator/player_settings_sheet.dart`
- Modify: `lib/features/emulator/emulator_page.dart`
- Modify: `lib/core/services/emulator_session.dart`
- Modify: `test/emulator_player_test.dart`

**Interfaces:**
- The Misc category reads/writes `AppSettings` for fast-forward multiplier and automatic-save/load preferences, while cheat records remain keyed by the active `romIdentity`.
- The active game's cheat list supports add, rename, delete, individual enable/disable, and master enable/disable; parser/native errors are shown to the user.

- [ ] **Step 1: Add failing integration tests**

Cover adding a supported cheat for ROM A, rejecting an invalid code, disabling/re-enabling the master switch without deleting entries, and proving ROM B receives no ROM A cheats. Verify rejected native updates do not replace the persisted or active cheat set. Cover changing settings in the player and seeing the same values in app Settings after returning to Library.

- [ ] **Step 2: Run the focused tests and verify they fail**

Run: `flutter test test/emulator_player_test.dart test/settings_content_test.dart test/game_cheat_repository_test.dart`
Expected: FAIL on missing player cheat controls and shared settings persistence.

- [ ] **Step 3: Connect persisted cheat/settings controls to the running session**

Apply cheat changes at a safe frame boundary and keep repository state unchanged when native parsing fails. Use visible validation/output errors. Preserve existing screen-awake, vibration, and performance-profile preferences.

- [ ] **Step 4: Run full automated verification**

Run: `flutter test`
Expected: PASS for all existing and new tests.
Run: `flutter analyze`
Expected: no new analyzer issues.
Run: `flutter build apk --debug`
Expected: PASS with the bundled mGBA bridge and PCM plugin.

- [ ] **Step 5: Perform device checks when available**

Install the debug APK on the connected Android device and verify actual audio at normal speed, mute/volume, fast-forward silence, portrait/landscape controls, app pause/resume, reset, and cheat application with a user-authorized GBA ROM. Report any device-only checks that cannot be completed; do not infer success from compilation alone.
