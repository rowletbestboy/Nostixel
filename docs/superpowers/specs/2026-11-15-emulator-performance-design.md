# Emulator Performance Design

## Intent

Deliver accurate, stable GBA-speed gameplay on the Infinix Hot 50+ without
guessing at settings or trading away emulation accuracy. Establish a repeatable
baseline, identify the stage responsible for missed frames, and optimize only
measured bottlenecks.

## Goals

- Profile the same Radical Red ROM in debug and release builds on the physical
  Infinix Hot 50+ (Infinix X6880, Android 15).
- Measure actual presented frames, frame-interval distribution, native frame
  execution, native initialization, frame conversion/copy, Dart scheduling,
  Flutter UI/raster and image decode work, audio queue behavior, and save
  operation stalls separately.
- Target the GBA's approximately 59.7 FPS, with stable frame pacing, responsive
  controls, audible and synchronized audio, and no frame-loop file/database
  work.
- Preserve mGBA accuracy and existing cartridge-save, save-state, and controller
  behavior.
- Report measurements and device/build conditions. Do not claim a performance
  improvement based only on the timer target or a debug build.

## Current implementation and evidence

- The timer targets a 16,743-microsecond interval, but runs on Dart's main
  isolate and calls native `mCore::runFrame` synchronously.
- Every native step calls `updateFrameBuffer`, which copies/converts the software
  frame pixel-by-pixel into a second RGBA buffer.
- Dart then calls separate FFI accessors for dimensions/data, copies the native
  frame into a new `Uint8List`, compares every byte, and schedules widget/image
  updates. `EmulatorFrameImage` decodes a new raw image for changed frames.
- These are credible bottleneck candidates, not proven causes. The earlier
  device measurement reported 127 presented frames over 23.97 seconds
  (5.26 FPS), but it predates the current image renderer and is not a
  before/after result for this work.
- The native bridge contains no audio output/consumer path. Audio must be
  measured and connected to gameplay pacing rather than silently ignored.
- The Android device is attached, but the installed app is an older build and
  the saved Radical Red path points to an empty file-picker cache directory.
  A current on-device baseline requires the authorized ROM to be imported again.

## Investigation and implementation approach

1. Add temporary or opt-in developer instrumentation with bounded aggregation,
   not per-frame logging. Measure scheduled, emulated, and presented frames;
   native `runFrame`; native frame conversion; FFI transfer/comparison; Flutter
   build/raster timing; and audio-buffer under/overruns.
2. Build and install matching debug and release APKs. Use a warm-up followed by
   repeated 60-second runs of the same ROM, orientation, controls, and app
   settings. Record CPU use and frame timing from Android presentation data.
3. Identify the dominant source of missed frames from those measurements. Make
   one targeted change at a time, retaining mGBA timing and accuracy.
4. If profiling confirms that synchronous stepping or image transfer blocks the
   UI, move only the necessary work off the UI isolate or replace the frame
   transfer with a lower-copy path. Use bounded frame handoff so stale frames
   do not accumulate.
5. Connect mGBA audio output to low-latency Android playback. Use a bounded
   queue, pause/resume aligned to lifecycle and emulation state, and explicit
   underflow/overflow diagnostics. Audio must not back up the frame loop.
6. Keep save-state database I/O and other file operations away from the frame
   callback. Coordinate state capture with the core safely and resume promptly.
7. Re-run the same release profile and functional regression tests. Retain
   debug results as a comparison, not as the release acceptance result.

Potential fixes are hypotheses only. Do not enable a speed hack, lower accuracy,
increase memory arbitrarily, or rewrite the core unless the measurements support
that direction.

## Acceptance criteria

- In repeated 60-second release runs on the target device, average presented
  frame rate is at least 59 FPS, P95 presentation interval is at most 20 ms,
  and fewer than 1% of intervals exceed 33.4 ms; report median, P95, P99, and
  the measured fraction.
- Use the same user-authorized Radical Red save point and repeatable input
  sequence for baseline and final runs, with a warm-up before measurement.
- Compare debug and release with the same ROM and conditions; state plainly when
  either build cannot be tested.
- Audio remains synchronized, bounded, and free of sustained underruns during a
  measured session; keep buffered audio below 100 ms during steady-state play.
- Touch input, lifecycle pause/resume, cartridge saves, and all three manual
  save-state slots remain functional.
- No performance gain is claimed unless the measured release result improves
  over a valid same-device baseline.

## Non-goals

- Replacing mGBA, changing emulation timing for speed, or adding accuracy-reducing
  frame skipping.
- Network features, ROM distribution, or persistent telemetry.
- Optimizing unrelated screens or adding a user-facing performance settings
  panel.

## Validation limitation to resolve

The physical device is available, but its currently stored Radical Red path is
stale. Re-import the user's authorized test ROM before baseline and final
profiling. The user confirmed they can re-import the ROM when the validation
build is ready; otherwise, report those device-performance checks as not
completed.
