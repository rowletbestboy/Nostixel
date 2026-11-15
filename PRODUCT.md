# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Android players who bring their own Game Boy Advance ROM files and want to play them on a phone.

## Product Purpose

NOSTIXEL runs GBA games locally through the mGBA engine. Success means responsive, touch-friendly gameplay with dependable per-game save data.

## Operating Context

Players select local ROM files, open games from their library, and use on-screen controls. They can also use three manual save-state slots per game.

## Capabilities and Constraints

- The app is built with Flutter and uses a native Android mGBA bridge.
- Normal cartridge saves are stored in app-private storage, separately from manual save states.
- ROMs are supplied by the user; the app must not bundle or distribute ROMs.
- The existing Emulator tab remains available as an alternate gameplay surface.

## Brand Commitments

- Preserve the NOSTIXEL name and existing dark Material 3 app identity.
- The user-provided My Boy gameplay screenshot is the reference for the immersive player; its touch controls overlay the game rather than occupy separate control bars.

## Evidence on Hand

- Android runtime QA was performed on an Infinix X6880 running Android 15.
- A user-authorized ROM rendered and responded to touch input during QA.
- Cartridge-save file creation was confirmed; persistence after an in-game save and app restart remains unverified.

## Product Principles

- Keep gameplay responsive and controls reachable on a phone.
- Keep each game's ordinary cartridge save separate from manual save states.
- Keep ROM ownership and selection with the user.
