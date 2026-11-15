# ZIP ROM Import Design

## Intent

Let players choose a downloaded `.zip` directly in NOSTIXEL, select a GBA ROM
when an archive contains more than one, and launch the selected game without
manually extracting files. The original archive remains untouched.

## Goals

- Accept standalone `.gba` files and `.zip` files in the existing import flow.
- Automatically import and launch the only `.gba` in a ZIP.
- Show an in-app choice when a ZIP contains multiple `.gba` entries; only the
  selected entry is extracted.
- Explain clearly when the archive is invalid, unreadable, encrypted, unsupported,
  or contains no GBA ROM.
- Keep imported ROM copies in app-private support storage and pass an actual
  `.gba` path—not a ZIP path—to mGBA.
- Keep import processing off Flutter's UI isolate and avoid extracting other
  archive entries.
- Reuse a completed extraction for an unchanged archive and selected entry.
- Keep the original ZIP and standalone source files unchanged.

## Current implementation

`ImportsPage` filters for `.gba`, stores the picker path in preferences, and
navigates to `/emulator`. It does not copy the ROM into durable app storage,
add a library record, or start emulation automatically. The native mGBA bridge
accepts a filesystem path and expects a real ROM file. Cartridge save and manual
save-state identities currently use that path.

## User flow

1. The existing picker offers `.gba` and `.zip`.
2. A standalone `.gba` is copied into private storage and then added to the
   library.
3. A ZIP is inspected in a background worker. With one `.gba`, import it and
   continue automatically. With multiple `.gba` entries, show their safe display
   names and sizes, then import only the chosen entry.
4. Persist the selected ROM path, refresh the library, and open the emulator
   with that ROM selected for automatic launch.

## Storage, identity, and safety

- Store imported ROMs under the app-private application-support directory.
- Use the ROM content's SHA-256 as the canonical filename, for example
  `roms/<sha256>.gba`. Copy standalone ROMs and extract ZIP ROMs through the
  same canonicalization path. Identical ROM bytes therefore resolve to the same
  native path regardless of source format.
- Store a stable save identity separately from the native ROM path. For new
  imports, use the content SHA-256. For legacy library rows without an identity,
  retain their current ROM path as the identity. If exactly one accessible
  legacy library ROM has matching content, repoint its library entry to the
  canonical private copy while preserving its prior save identity. This keeps
  existing `.sav` files and manual save-state slots usable while deduplicating
  a later ZIP or standalone import of the same ROM. If multiple legacy entries
  match, keep them unchanged and create/use the canonical content identity
  rather than silently merging their save histories.
- Derive the cartridge `.sav` filename from the stable save identity using the
  existing SHA-256 path scheme. Key manual save-state lookup by the same
  identity. The mGBA initializer always receives the canonical real `.gba`
  path.
- Write to a temporary file, validate the completed bytes, and atomically
  publish the content-addressed file. Reuse an existing complete file.
- Keep existing cartridge-save file contents and save-state payload formats.
  Migration copies legacy path keys into stable save identities; it must not
  discard any existing save slot.
- Process archives off the UI isolate. Inspect ZIP metadata first and stream
  only the selected entry to a temporary private file.
- Never use an archive entry name to construct a filesystem path. Use generated
  app-private destinations only; sanitize entry names for display.
- Enforce a maximum of 10,000 ZIP entries, a maximum 64 MiB GBA ROM entry, and
  a maximum 1 GiB compressed archive size. Verify the extracted entry's size
  and CRC, and reject encrypted or unsupported candidate-ROM compression rather
  than writing partial output.
- Cache archive inspection metadata keyed by the archive's SHA-256. Cache
  extracted ROM hashes per entry; verify that a referenced private ROM exists
  before reuse. This makes cache correctness independent of source path,
  timestamp, or filename.
- Keep import status/errors visible and recoverable; delete only this operation's
  incomplete temporary file after a failure.

The archive reader should use Android's standard streaming ZIP support behind
a small platform-channel service, with Dart retaining picker orchestration,
selection UI, library updates, and navigation. This is an intentional
Android-specific implementation detail to avoid loading or expanding an entire
untrusted ZIP in Dart memory; the app remains Flutter/Riverpod with the existing
mGBA bridge.

## Compatibility and non-goals

- No network access, ROM downloading, bundled commercial ROMs, or modification
  of source archives.
- No change to mGBA's ROM-loading contract or core.
- Existing external ROM files are never modified or deleted. If exactly one
  accessible legacy library entry matches imported content, its library row may
  be repointed to the canonical private copy while preserving its prior save
  identity; ambiguous entries and their save data remain untouched.
- No general archive manager: only `.gba` entries are eligible.
- No password entry UI; password-protected archives receive an actionable
  unsupported-archive error.
- Ignore non-`.gba` entries, including unrelated entries with unsupported
  compression. If a candidate `.gba` cannot be read or verified, explain the
  problem for that candidate and allow other readable `.gba` entries to be
  selected.

## Validation

- Unit tests cover a valid standalone ROM, a ZIP with one ROM, multiple ROMs,
  no ROM, malformed ZIP, unsupported/encrypted entry, CRC/size mismatch,
  traversal-looking entry names, cache reuse, source preservation, and identical
  canonical paths/save paths for identical ROM bytes.
- Verify that only the chosen `.gba` is published and mGBA receives its path.
- Android smoke-test the picker, auto-launch, multi-entry selection, and helpful
  errors on the Infinix Hot 50+.
- Reopen the same imports and confirm cartridge saves and existing manual slots
  are scoped to the same stable identity, including a matching legacy library
  entry.

