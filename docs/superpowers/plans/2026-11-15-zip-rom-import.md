# ZIP ROM Import Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Import `.gba` files and `.zip` archives safely, store canonical app-private ROMs, and automatically launch the chosen game.

**Architecture:** Dart keeps the picker, selection flow, library, and mGBA navigation. A small Kotlin `ZipFile` service lists entries and streams only the selected ROM on a worker thread. Both direct and archived imports are written atomically to content-addressed private paths; a separate save identity preserves existing cartridge and manual save data.

**Tech Stack:** Flutter/Dart, Riverpod, `file_picker`, Kotlin, Java `ZipFile`, Android MethodChannel, SQLite, SHA-256.

**Spec:** `docs/superpowers/specs/2026-11-15-zip-rom-import-design.md`

## Global Constraints

- Accept `.gba` and `.zip`; extract only the selected `.gba` entry.
- Keep imported ROMs in app-private support storage and never modify the source.
- Never use archive entry names to form filesystem paths.
- Use the ROM content SHA-256 as the canonical ROM filename; keep save identity distinct from the native path when needed for legacy compatibility.
- Existing external-path library entries and their save data must remain readable and untouched unless a unique matching legacy ROM is safely identified.
- Keep the feature offline and do not bundle or distribute ROMs.

## File Map

- `RomArchiveImporter.kt` owns archive limits, safe generated destinations, validation, atomic writes, and archive-hash cache manifests.
- `MainActivity.kt` owns the Android channel and dispatches importer work off the main thread.
- `rom_import_service.dart` owns typed Dart channel models and error translation.
- Library and save repositories own canonical ROM paths, stable save identities, and legacy save-state migration.
- `ImportsPage` owns picker feedback, ZIP entry selection, library refresh, and launch navigation.
- The performance investigation is separate; ZIP work must not add archive processing to the emulator frame loop.

## Review Focus

- Traversal-looking or absolute ZIP entry names must never escape private storage; Task 1 tests that only generated paths are written.
- Corrupt, password-protected, or unsupported ZIP content must return a helpful error without partial ROMs; Task 1 tests failure cleanup.
- A ZIP containing two `.gba` entries must show both choices and extract only the selected entry; Task 4 tests selection and output.
- Identical bytes from `.gba` and `.zip` imports must resolve to one canonical path and save identity; Task 3 tests both save repositories.
- Reimporting an unchanged archive must reuse a verified extraction, while a changed archive invalidates its cache; Task 1 tests both cases.

---

### Task 1: Build the safe streaming ROM importer

**Files:**

- Create: `android/app/src/main/kotlin/com/example/nostixel/RomArchiveImporter.kt`
- Create: `android/app/src/test/kotlin/com/example/nostixel/RomArchiveImporterTest.kt`
- Modify: `android/app/build.gradle.kts`

**Interfaces:**

- Produces `RomArchiveImporter(privateRoot: File)` where `privateRoot` is the app-private support directory; outputs go only under its generated `roms/` and `archive_index/` children.
- Produces `importGba(source: File): ImportedRomFile`.
- Produces `inspectZip(source: File): ZipInspection`.
- Produces `extractZipRom(source: File, archiveSha256: String, entryIndex: Int): ImportedRomFile`.
- `ImportedRomFile` contains `romPath: String` and `contentSha256: String`.
- `ZipInspection` contains `archiveSha256: String` and ordered `entries: List<ZipRomEntry>`.
- `ZipRomEntry` contains `index: Int`, `name: String`, `sizeBytes: Long`, and optional cached `romPath`.

- [x] **Step 1: Write failing JVM tests** named `imports identical GBA bytes to one content path`, `inspection lists only GBA entries`, `inspection reports no supported ROM`, `extracts only the selected entry despite a traversal-looking name`, `preserves the source archive`, `reuses a verified cached entry for an unchanged archive`, `changed archive invalidates its manifest`, and `rejects malformed, encrypted, CRC-invalid, and oversized input without partial output`. Assert only generated paths exist and published bytes match the source ROM. Added multi-entry cache replacement coverage.
- [x] **Step 2: Run the tests and verify the expected missing importer failure.**

Run: `Set-Location android; .\gradlew.bat :app:testDebugUnitTest`

Expected: FAIL because `RomArchiveImporter` and its result types are not defined.

- [x] **Step 3: Implement streaming import and extraction.** Add JUnit 4.13.2 as the app's local unit-test dependency. Use a generated content-hash destination, verify extracted length and CRC, write through a temporary file, and atomically publish only complete ROMs. Cache archive inspection and selected-entry hashes in a versioned atomic JSON manifest under app-private support storage, keyed by archive SHA-256. Enforce 10,000 maximum ZIP entries, 64 MiB maximum ROM entry, and 1 GiB maximum compressed archive size.
- [x] **Step 4: Run the native unit tests and verify they pass.**

Run: `Set-Location android; .\gradlew.bat :app:testDebugUnitTest`

Expected: PASS for all `RomArchiveImporterTest` cases.

### Task 2: Expose ROM import through a background MethodChannel

**Files:**

- Modify: `android/app/src/main/kotlin/com/example/nostixel/MainActivity.kt`
- Create: `lib/core/services/rom_import_service.dart`
- Create: `test/rom_import_service_test.dart`

**Interfaces:**

- Consumes the Kotlin importer from Task 1.
- Produces channel `com.example.nostixel/rom_import`.
- Channel methods are `importGba({sourcePath})`, `inspectZip({sourcePath})`, and `extractZipRom({sourcePath, archiveSha256, entryIndex})`; the app-private destination is determined by the Android host, never by archive metadata.
- Produces Dart `ImportedRomFile` and `ZipRomEntry` models.
- Produces `RomImportService.importGba(String sourcePath)`, `inspectZip(String sourcePath)`, and `extractZipRom({required String sourcePath, required String archiveSha256, required int entryIndex})`.
- Each successful Dart result exposes the native ROM path and content SHA-256; channel errors map to user-readable import errors.

- [x] **Step 1: Write failing Dart tests** named `parses imported ROM result`, `parses ordered ZIP entries and cache paths`, and `maps invalid and unsupported archive errors`. Assert the channel arguments and returned `romPath`, SHA-256, entry index/name/size, and stable error message.
- [x] **Step 2: Run the focused tests and verify the expected missing service failure.**

Run: `flutter test test/rom_import_service_test.dart`

Expected: FAIL because `RomImportService` is not defined.

- [x] **Step 3: Implement the channel handler and Dart client.** Run file hashing, ZIP inspection, and extraction on a single background executor; deliver results on the Android main thread. Keep Dart UI orchestration out of the platform handler.
- [x] **Step 4: Run the focused tests and verify they pass.**

Run: `flutter test test/rom_import_service_test.dart`

Expected: PASS.

### Task 3: Persist canonical ROM and legacy-compatible save identities

**Files:**

- Modify: `lib/core/models/game_entry.dart`
- Modify: `lib/core/models/save_state.dart`
- Modify: `lib/core/services/game_library_repository.dart`
- Modify: `lib/core/services/save_state_repository.dart`
- Modify: `lib/core/services/cartridge_save_path.dart`
- Modify: `lib/core/services/storage_service.dart`
- Modify: `lib/features/saves/saves_page.dart`
- Modify: `test/game_library_repository_test.dart`
- Modify: `test/save_state_repository_test.dart`
- Modify: `test/cartridge_save_path_test.dart`

**Interfaces:**

- Consumes `ImportedRomFile.romPath` and `ImportedRomFile.contentSha256` from Task 2.
- `GameEntry` stores `romPath` (the native file), `romContentHash`, and nullable `romIdentity`.
- Legacy rows without `romIdentity` continue using their current `romPath` as their identity.
- `SaveState` stores both `romIdentity` (lookup key) and `romPath` (display/legacy path); migrated rows copy the old `romPath` into both columns.
- Cartridge-save and save-state lookup APIs receive `romIdentity`, while mGBA initialization receives `romPath`.
- `StorageService.registerImportedRom({required ImportedRomFile rom, required String displayName})` returns the persisted `GameEntry`; `cartridgeSaveFilePathForIdentity(String romIdentity)` derives the existing SHA-256 filename scheme.

- [x] **Step 1: Add failing tests** named `identical ROM bytes share content path and save identity`, `unique legacy content match preserves its save identity`, `ambiguous legacy matches are not merged`, and `legacy save-state migration preserves all slots`. Assert direct/ZIP results use the same path and cartridge save path; legacy identities remain unchanged; and every pre-migration slot loads from its old identity while display paths remain readable.
- [x] **Step 2: Run the focused tests and verify they fail for the missing identity fields/migration.**

Run: `flutter test test/game_library_repository_test.dart test/save_state_repository_test.dart test/cartridge_save_path_test.dart`

Expected: FAIL on missing identity behavior.

- [x] **Step 3: Implement the library and save-state migrations.** Store ROM content hashes; preserve old path identities; hash accessible legacy ROMs off the UI isolate before updating only a unique content match; rebuild/migrate save-state keys transactionally without losing slots.
- [x] **Step 4: Run the focused tests and verify they pass.**

Run: `flutter test test/game_library_repository_test.dart test/save_state_repository_test.dart test/cartridge_save_path_test.dart`

Expected: PASS, including legacy save-state slots.

### Task 4: Integrate import choice, library update, and automatic launch

**Files:**

- Modify: `lib/app/app.dart`
- Modify: `lib/features/imports/imports_page.dart`
- Modify: `lib/features/emulator/emulator_page.dart`
- Modify: `lib/app/router.dart`
- Create: `lib/features/emulator/emulator_launch_request.dart`
- Create: `test/rom_import_flow_test.dart`

**Interfaces:**

- Consumes `RomImportService` and identity-aware storage from Tasks 2–3.
- Produces an overridable Riverpod `romImportServiceProvider` so widget tests can supply a fake channel client.
- `EmulatorLaunchRequest` carries `romPath`, `romIdentity`, and display title.
- `/emulator` accepts an `EmulatorLaunchRequest` and automatically loads its actual ROM path with the matching save identity.
- `EmulatorPage._loadRom(String romPath, String romIdentity)` uses `romPath` for FFI and `romIdentity` for cartridge/save-state storage.
- `ImportsPage` adds imported entries to the library, refreshes the provider, and routes the selected ROM to the emulator.

- [x] **Step 1: Write failing widget tests** named `imports and launches a standalone GBA`, `auto-launches the only GBA in a ZIP`, `requires a choice and extracts only the selected GBA`, `shows a helpful error when a ZIP has no readable GBA`, and `cancelling the multi-ROM choice extracts nothing`. Assert the route request includes the canonical ROM path and stable identity, and unrelated archive entries are not passed to extraction.
- [x] **Step 2: Run the focused widget tests and confirm they fail because the import flow is not wired.**

Run: `flutter test test/rom_import_flow_test.dart`

Expected: FAIL on missing import selection/launch behavior.

- [x] **Step 3: Implement the loading/error UI and route handoff.** Keep one-ROM archives automatic; require a choice only for multiple readable ROM entries; route the chosen canonical ROM to automatic mGBA initialization.
- [x] **Step 4: Run the focused widget tests and verify they pass.**

Run: `flutter test test/rom_import_flow_test.dart`

Expected: PASS, including selected path and identity assertions.

### Task 5: Validate import, save compatibility, and Android integration

**Files:**

- Modify: `docs/IMPLEMENTATION_STATUS.md`

**Interfaces:**

- Consumes all import and storage interfaces above.
- The current full suite has an unrelated pre-existing compile failure in `test/player_navigation_test.dart` because `EmulatorPage` lacks its planned player properties; do not mask it, and report it if it remains after the focused work.

- [x] **Step 1: Run all Dart tests and analysis.**

Run: `flutter test`

Expected: All tests pass; if the known `player_navigation_test.dart` compile failure remains, report it explicitly as a pre-existing blocker rather than changing its contract in this ZIP task.

Run: `flutter analyze`

Expected: No issues found.

- [x] **Step 2: Build and install Android debug.**

Run: `flutter build apk --debug`

Expected: Successful APK build and install on the attached Infinix.

- [ ] **Step 3: Re-import the user's authorized Radical Red ROM and smoke-test `.gba`, one-ROM ZIP, multi-ROM ZIP, invalid/corrupt ZIP, library reopening, cartridge saves, and all three existing manual slots.** Pending the user selecting/reimporting that authorized ROM on the device.
- [x] **Step 4: Update implementation status with the device tested/untested matrix and any remaining limitations.**
