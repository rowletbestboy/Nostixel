# Implementation Status

## Current milestone

A functional app shell is in place for the NOSTIXEL product concept:

- dark-mode Material 3 UI shell
- GoRouter navigation with bottom tabs
- library and save-state cards
- settings persistence
- Android NDK/CMake bridge linked against the upstream mGBA core
- SQLite-backed ROM metadata storage
- Safe `.gba` and `.zip` ROM import, library registration, and automatic launch
- Thumb-oriented touch controls for A/B, d-pad, start/select, and shoulders, with multi-touch, cancellation-safe release, and accessible labels

## Current backend state

- The native bridge now creates an mGBA GBA core, loads a ROM path, and executes frame stepping through the real emulator engine.
- The emulator advances at a GBA-paced foreground frame interval and stops stepping/releases held controls when the app is backgrounded; it resumes only while the app is active and a ROM is loaded.
- Android ZIP import runs on a background executor, lists only `.gba` entries, and extracts only the selected entry into generated app-private content-addressed paths. Archive names never form output paths; archive size, entry count, ROM size, CRC, and content hash are checked.
- Fixed the ZIP-import crash found on Android: ICU rejected an unescaped closing brace in the cached-entry manifest regex, which caused `RomArchiveImporter` class initialization to abort the import worker. Unexpected importer exceptions now return an error through the method channel instead of escaping the worker.
- Identical ROM bytes share a canonical path and save identity. Unique accessible legacy ROM matches keep their old save identity; ambiguous matches are kept separate. Legacy manual save-state slots migrate transactionally.
- ZIP import behavior is covered by JVM, Dart service, repository migration, and widget-flow tests. A debug APK builds and is installed on the Infinix X6880.
- The emulator route stays inside the app shell, keeping bottom navigation available. Import-flow tests verify that newly registered ROMs and existing library entries remain visible after returning to the library.
- The bridge exposes a GBA key bitmask setter so the Flutter UI can drive actual core input state.
- mGBA core save states are stored as SQLite binary blobs in three manual slots per ROM; the bridge validates state size before restore.
- Normal cartridge save data is attached by mGBA to a per-ROM `.sav` file under the app-private support directory.
- The Android build successfully compiles the mGBA library as part of the project and links it into the FFI bridge.
- The project is now beyond the placeholder bridge stage and into a real engine-backed integration path with active controller input support.

## Android runtime QA

- On an Infinix X6880 running Android 15 (arm64-v8a), loaded a user-authorized ROM and confirmed that game frames render and touch input advances the intro.
- Fixed a native startup crash by resetting mGBA after loading the ROM and cartridge save, and connected an allocated software video buffer to the frame bridge.
- Saved to manual slot 01, restarted the ROM, and restored the saved gameplay screen.
- Backgrounded and resumed the app; the emulator remained active and reported its running state. The startup SIGSEGV did not recur during these checks.
- Confirmed that the app-private per-ROM cartridge `.sav` file is created (128 KiB). Persistence after an actual in-game save and app restart remains unverified.
- The new `.gba`/`.zip` import flow has not yet been smoke-tested on-device with the authorized Radical Red ROM. Multi-ROM selection, invalid archives, library reopening, cartridge-save compatibility, and the three legacy manual slots remain to be verified on-device.
- The ZIP crash fix passed Android JVM tests and a debug APK build, and the rebuilt APK was installed on the Infinix X6880 with app data preserved. A real archive re-import still needs to be retried on-device to confirm the crash is resolved end-to-end.
- The fresh debug installation launches successfully on the device. It replaced an earlier installation after a release-default install command targeted an APK that was not built; prior app-private data may have been cleared, so preservation of existing device save data cannot currently be confirmed.

## Limitations

- Automatic background saving and save-state compatibility across different mGBA core versions are not implemented.
- A production-grade emulator integration would still require a legal review of the upstream mGBA MPL-2.0 obligations, firmware handling, and Android packaging strategy.
- Cartridge-save persistence after an in-game save and app restart still needs runtime verification.
- Re-import the authorized ROM and verify ZIP import, library reopening, and legacy save compatibility on-device.
- The current frame path still needs long-session performance/recovery work, external controller mapping, and fuller library management.
