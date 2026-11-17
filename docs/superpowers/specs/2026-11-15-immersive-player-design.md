# Immersive Game Player Design

## Intent

Make imported GBA games immediately available in the Library and give each
game a focused, full-screen play experience that follows the supplied portrait
and landscape references. Gameplay should feel like a handheld console: the
game image and touch controls are the whole screen, with emulator actions
available from a compact in-game menu.

## Goals

- After a successful import, return to the Library and show the new game there;
  importing must not launch it automatically.
- Open a game in a full-screen player when its Library tile is tapped. The
  player has no app bottom navigation or normal app bar.
- Adapt the display and touch controls to portrait and landscape while keeping
  the GBA image at its native 3:2 aspect ratio by default.
- Provide a hamburger menu with Save, Load, Settings, Fast forward, Reset, and
  Close actions.
- Keep manual saves and loads scoped to the currently open game. Save and Load
  open that game's existing three-slot picker; there is no cross-game save
  picker or standalone Saves destination.
- Add functional native audio output and per-game cheat management.
- Preserve existing Library branding, ROM import behavior, game input mapping,
  cartridge saves, and the three manual save slots.

## Player experience

The Library remains the launch point. A successful import invalidates or
refreshes the Library data, returns to the Library, and gives a brief
confirmation. Selecting a game opens the immersive player for that ROM.

The player uses the screen space rather than app navigation:

```text
Portrait                         Landscape
┌──────────────────────┐         ┌──────────────────────────────────────┐
│                [ ☰ ] │         │ [controls]  [  GBA screen  ] [controls]│
│                      │         │                                      │
│     [ GBA screen ]   │         │                         [ ☰ ]         │
│                      │         └──────────────────────────────────────┘
│   [D-pad]   [A] [B]  │
│ [L] [SELECT] [START] [R]
└──────────────────────┘
```

The exact spacing and control geometry follow the supplied screenshots. In
portrait, the game image sits above the controls; in landscape, the image is
centered with controls arranged to its sides. The hamburger remains reachable
without covering the game image or primary controls. Controls remain usable
with simultaneous presses and retain their current button mapping. Orientation
changes use the device's supported orientations and do not force a rotation.

Selecting the hamburger opens a compact overlay containing:

- **Save** and **Load**: show slots 1–3 for the current game only. Each slot
  shows whether it is empty or occupied and, when available, its save time.
  Saving to an occupied slot asks for overwrite confirmation; loading an
  occupied slot asks for confirmation before replacing the current game state.
- **Settings**: opens the player's settings panel without exposing app
  navigation. Closing the panel returns to the active player.
- **Fast forward**: toggles fast-forward at the speed chosen in Misc settings.
  Fast-forward runs extra emulated frames; it does not alter normal emulation
  timing or skip frames during ordinary play. Game audio is muted while
  fast-forward is active to avoid distorted high-speed output.
- **Reset**: asks for confirmation, then resets the running game without
  modifying any save slot.
- **Close**: closes the game and returns to the Library. The device system bars
  are restored when the player closes or is removed.

The system Back action has the same close behavior. If automatic save-on-close
is disabled, closing does not silently overwrite a manual slot.

## Settings

The app's Settings screen and the in-player Settings panel share the same
categories and persisted preferences:

- **Video**: original 3:2 aspect ratio or stretch-to-screen; sharp or smooth
  pixel filtering; scanlines on/off. Defaults are original aspect ratio, sharp
  filtering, and scanlines off.
- **Audio**: mute and master volume (0–100%). Volume is applied to PCM output.
- **Layouts**: automatic portrait/landscape arrangement, control size and
-  opacity, and an optional left-handed control arrangement. Control scale
  defaults to 1.0 and is limited to 0.75–1.25; opacity defaults to 1.0 and is
  limited to 0.25–1.0, preserving the current controls' appearance by default.
- **Misc**: fast-forward speed (2x, 3x, 4x, or 8x); auto-save on close and
  auto-load on next launch; a master cheat switch and the current game's named
  cheat list; existing keep-screen-awake, vibration, and performance-profile
  preferences. The master cheat switch defaults off and applies to all games;
  individual cheat entries remain stored per game.
- **About**: app version and emulator-core attribution/license information.

Cheat entries are stored per game, validated before being applied, and can be
individually enabled or disabled. The master cheat switch prevents all stored
cheats from being applied while preserving the entries. Only GBA cheat formats
accepted by the bundled mGBA core are supported; unsupported or malformed
codes produce a visible validation error.

Auto-save uses a separate, per-game resume snapshot so it never consumes or
overwrites one of the three user-managed manual slots. When auto-load is on,
the most recent valid resume snapshot for that same game is restored when the
player opens it. Both automatic options default to off.
If auto-load cannot restore a snapshot, show the error and continue from a
normal game boot. If auto-save fails during Close, show the error and let the
user either stay in the game or close without a new resume snapshot.

The About section reads the installed app version from Android package
metadata, rather than duplicating a hard-coded version string.

## Design and implementation calls

- Retain the current dark midnight/violet/teal visual theme and existing
  Nostixel game-tile logo. The player itself is intentionally quiet so the game
  image and touch controls dominate.
- Move the player route outside the app `ShellRoute`; use a dedicated game
  identity in the route rather than relying on a global emulator destination.
- Remove the Emulator and Saves bottom-navigation destinations. Library,
  Imports, and Settings remain app-level destinations. Save/load remains
  accessible only for the currently open game through its hamburger menu.
- Enter immersive system UI only while the player is active, and restore the
  prior system UI mode on every exit path.
- Extend the existing Dart FFI/native mGBA bridge for reset, audio-buffer
  draining, and cheat operations. Use a bounded audio queue and a real-time PCM
  output plugin (the candidate is `flutter_pcm_sound`, which supports 16-bit
  PCM on Android); keep audio queue work off the frame loop and surface
  initialization/output failures rather than silently presenting audio as
  enabled.
- Keep save-state file/database work outside frame stepping. Coordinate
  reset, cheat changes, and save/load with the core at safe frame boundaries.
- Do not add a new ROM format or emulator core as part of this work.

## Constraints

- This app currently targets Android and uses Flutter, Riverpod, GoRouter, a
  Dart FFI bridge, and the bundled mGBA GBA core.
- The native bridge currently provides frame stepping, inputs, and save/load,
  but not reset, audio output, or cheat control.
- SaveState already defines three manual slots. These remain separate for each
  game's ROM identity.
- The visual source of truth is the portrait and landscape target screenshots
  attached to the original player-redesign request, with the supplied current
  landscape screenshot serving only as a before-state. These reference images
  are conversation attachments, not files in the repository. The current
  AppBar/scrolling emulator screen is not a layout reference.
- The default gameplay display must preserve the GBA's 3:2 frame and sharp
  nearest-neighbor pixels unless the user changes Video settings.

## Non-goals

- Netplay, cloud saves, external controller remapping, or ROM distribution.
- A global save-state browser or cross-game slot selection.
- Changes to the existing emulator core or reduced-accuracy performance hacks.
- Automatically launching a game after import.
- Allowing fast-forward settings to alter normal-speed timing.

## Acceptance criteria

1. Importing a ROM or completing a ZIP-ROM import leaves the user on the
   Library, where the newly imported game is visible without restarting the
   app; it does not open the player.
2. Tapping a Library game opens the full-screen player. No bottom navigation
   or standard app bar is visible in portrait or landscape.
3. The displayed GBA frame preserves 3:2 aspect ratio by default, and the
   supplied reference layouts remain usable at the tested portrait and
   landscape sizes without clipped controls or menu actions.
4. The player menu exposes Save, Load, Settings, Fast forward, Reset, and
   Close. Save/Load show only the active game's three slots; empty-slot load,
   overwrite, and invalid save/load errors are handled visibly.
5. Close and system Back return to the Library and restore system bars. When
   enabled, automatic save/load uses only the active game's separate resume
   snapshot and does not overwrite manual slots.
6. Audio is audible at normal speed, mute and volume changes take effect, audio
   buffers remain bounded, and fast-forward does not play distorted audio.
7. Supported cheats can be added, validated, enabled, disabled, and persisted
   for the relevant game; disabling cheats stops their effects without
   deleting them.
8. Reset restarts the running game only after confirmation and leaves manual
   save slots and cartridge-save files intact.
9. Existing controller input, cartridge save, and manual save/load behavior
   continue to work after rotating the device and after closing/reopening a
   game.
10. Tests cover the import-to-Library flow, route/shell separation, per-game
    slot isolation, menu actions, settings persistence, and native bridge
    operations. Flutter analysis/tests and an Android debug build pass.

## Left to the builder

- Choose the concrete bounded audio-buffer sizing and scheduling details after
  measuring mGBA's produced sample rate and the PCM plugin's buffering behavior.
- Choose accessible touch target dimensions, responsive breakpoints, and
  transition details while matching the supplied screenshots.
- Use the repository's existing persistence and state-management patterns for
  preferences, per-game cheat data, and the separate resume snapshot.
- Add focused tests for the specified behaviors and report any device-only
  audio or rotation validation that cannot be exercised in automated tests.
