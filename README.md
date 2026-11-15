# NOSTIXEL

NOSTIXEL is an Android-first GBA emulator built in Flutter with Riverpod, SQLite-backed local storage, and a native Android NDK bridge backed by the upstream mGBA engine.

## Current status

This branch delivers:

- Material 3 UI shell themed to the NOSTIXEL palette
- GoRouter-based tab navigation
- ROM library and save-state presentation
- SharedPreferences-backed settings persistence
- SQLite-backed ROM metadata storage
- Real ROM file picking from the Android file system
- mGBA gameplay with touch controls and foreground-only frame stepping
- Three manual mGBA save-state slots per ROM
- Per-ROM cartridge save files in app-private storage
- Android CMake build with the upstream mGBA core linked into the native bridge

## Documentation

- [docs/ARCHITECTURE_DECISIONS.md](docs/ARCHITECTURE_DECISIONS.md)
- [docs/IMPLEMENTATION_STATUS.md](docs/IMPLEMENTATION_STATUS.md)
- [docs/THIRD_PARTY_LICENSES.md](docs/THIRD_PARTY_LICENSES.md)
- [docs/PRIVACY_REVIEW.md](docs/PRIVACY_REVIEW.md)
- [docs/RELEASE_CHECKLIST.md](docs/RELEASE_CHECKLIST.md)

## Verification

- `flutter analyze`
- `flutter test`
- `flutter build apk --debug`

## Brand assets

The source logos live in `assets/`. After changing them, regenerate the Android
launcher icons with `dart run flutter_launcher_icons` and the launch screen with
`dart run flutter_native_splash:create`.

## Important note

The native bridge is connected to mGBA and the Android debug APK builds. Device testing with an authorized ROM is still required to verify gameplay and cartridge-save persistence. External controller mapping, runtime/performance hardening, and legal/release review also remain.
