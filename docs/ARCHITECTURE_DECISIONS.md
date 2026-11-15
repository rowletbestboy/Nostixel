# Architecture Decisions

## Core architecture

- The Flutter layer is responsible for the UI shell, library browsing, settings, and import flows.
- State is driven by Riverpod providers to keep the app modular and easy to test.
- Local persistence is managed by SharedPreferences for settings and a SQLite database for ROM metadata.
- The emulator bridge is scoped to Android NDK/CMake and hosts the upstream mGBA core behind Dart FFI.
- The native bridge provides mGBA a persistent software video buffer and resets the core after attaching ROM and cartridge-save data, before stepping frames.
- Save states are stored as SQLite BLOBs in three manual slots per ROM; normal cartridge save data is managed by mGBA in app-private per-ROM `.sav` files.

## Why this structure

- Separate UI, models, and storage concerns to simplify future expansion.
- Use GoRouter for navigation so the shell and route system stay consistent with Android app patterns.
- Keep the app dark-mode-first to match the NOSTIXEL visual direction and reduce eye strain.

## Follow-up work

- Verify in-game cartridge-save persistence across app restarts and exercise longer Android sessions.
- Improve the runtime frame/rendering path and add external controller mapping.
- Complete legal and release review for ROM import workflows and MPL-2.0 distribution obligations before publishing.
