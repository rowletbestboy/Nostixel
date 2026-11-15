# Privacy Review

NOSTIXEL is designed to remain offline-first and user-controlled. The current implementation avoids mandatory account sign-ins, analytics SDKs, and ad networks.

## Data handling

- ROM metadata is stored locally on the device in a SQLite database.
- Settings are stored in SharedPreferences only on the device.
- No cloud sync or remote telemetry is configured by default.

## Follow-up review

A final app publication review should confirm there are no hidden cloud or analytics dependencies introduced by future emulator or file-import features.
