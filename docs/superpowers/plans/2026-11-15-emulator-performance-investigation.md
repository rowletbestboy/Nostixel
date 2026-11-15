# Emulator Performance Investigation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Establish a repeatable debug/release performance baseline on the Infinix Hot 50+, and identify the measured frame bottleneck before selecting an optimization.

**Architecture:** Add low-overhead native and Dart timing counters for the existing mGBA-to-Flutter frame path, then compare actual presented frame timing against native stepping, transfer, and Flutter UI/raster work. Stop before changing emulator settings or performance-sensitive behavior; write the targeted optimization plan from the measured evidence.

**Tech Stack:** Flutter/Dart, Dart FFI, Android NDK/C++, SurfaceFlinger/Android profiling.

**Spec:** `docs/superpowers/specs/2026-11-15-emulator-performance-design.md`

## Global Constraints

- The target is approximately 59.7 FPS, with accuracy-preserving changes only.
- Compare debug and release on the Infinix X6880 / Android 15 with the same authorized Radical Red save point and input sequence.
- Use a warm-up followed by repeated 60-second measurements; target release average FPS >=59, P95 interval <=20 ms, and fewer than 1% of intervals above 33.4 ms; report median/P95/P99 intervals and the measured fraction.
- No profiling telemetry is sent off-device or persisted as user data.
- Do not claim a performance improvement without a valid same-device release baseline.
- Do not implement speculative optimizations before the measured bottleneck is identified.

## Review Focus

- Timer target must not be reported as actual FPS; Task 2 uses presented frames.
- Measurements must isolate native initialization and `runFrame` from native conversion, Dart work, image decode, and save-state I/O; Task 1 reports each stage.
- Debug and release must use the same ROM, save point, orientation, and controls; Task 2 records run conditions.
- Sampling must not itself create per-frame allocations or logging; Task 1 uses bounded counters and periodic reads.
- Missing audio output must be reported as a confirmed gap, not an audio-performance result; Task 2 records the absence and the follow-up plan must include audible playback with a bounded queue below 100 ms.

---

### Task 1: Add bounded per-stage performance instrumentation

**Files:**
- Modify: `android/app/src/main/cpp/include/nostixel_ffi.h`
- Modify: `android/app/src/main/cpp/src/nostixel_bridge.cpp`
- Modify: `lib/core/services/emulator_bridge.dart`
- Create: `lib/features/emulator/emulator_performance_metrics.dart`
- Modify: `lib/features/emulator/emulator_page.dart`
- Modify: `lib/features/emulator/emulator_frame_image.dart`
- Create: `test/emulator_performance_metrics_test.dart`

**Interfaces:**
- Bump the FFI version from 6 to 7.
- Enable collection only when built with `--dart-define=NOSTIXEL_PERF=true`; native timing counters stay disabled by default.
- Native `NostixelContext` accumulates ROM initialization duration, frame count, total and maximum `runFrame` time, and total and maximum frame-conversion time without allocating or logging per frame.
- `NostixelPerformanceStats` contains `uint64_t` fields `initializationMicros`, `frameCount`, `runFrameTotalMicros`, `runFrameMaxMicros`, `conversionTotalMicros`, and `conversionMaxMicros`; `nostixel_read_performance_stats(context, out)` returns and resets this fixed-width stats struct.
- `nostixel_set_performance_stats_enabled(context, enabled)` toggles native timing collection and clears the current counters when toggled.
- Dart `EmulatorBridge.readPerformanceStats(context)` returns typed native counters.
- `EmulatorPerformanceMetrics.recordDartFrame({required Duration transfer, required Duration compare})`, `recordImageDecode(Duration duration)`, `recordSaveOperation(Duration duration)`, `recordFrameTimings(List<FrameTiming> timings)`, and `takeSnapshot()` aggregate Dart transfer/compare, image decode, save/restore, and Flutter UI/raster values.
- `EmulatorPerformanceMetrics.recordScheduledFrame()` counts frame-loop callbacks; `EmulatorPerformanceSnapshot` exposes scheduled and native frame counts, average/max native durations, initialization duration, Dart transfer/compare and decode/save totals/maxima, and Flutter UI/raster totals/maxima; `takeSnapshot()` returns and resets interval counters.
- `EmulatorFrameImage.onDecodeDuration` reports decode duration without changing the displayed frame.

- [ ] **Step 1: Write failing tests** named `aggregates per-stage durations`, `resets counters after snapshot`, and `reports zero-frame intervals`. Assert exact totals/maxima and zero values for an empty sample.
- [ ] **Step 2: Run the focused test and verify the missing metrics API failure.**

Run: `flutter test test/emulator_performance_metrics_test.dart`

Expected: FAIL because `EmulatorPerformanceMetrics` is not defined.
- [ ] **Step 3: Implement bounded native counters and Dart aggregation.** Read native snapshots at most once per second; register/unregister Flutter timing callbacks with the emulator page lifecycle. Do not emit a log entry per frame.
- [ ] **Step 4: Run focused tests and analysis.**

Run: `flutter test test/emulator_performance_metrics_test.dart`

Expected: PASS.

Run: `flutter analyze lib/core/services/emulator_bridge.dart lib/features/emulator/emulator_page.dart lib/features/emulator/emulator_performance_metrics.dart test/emulator_performance_metrics_test.dart`

Expected: No issues found.

### Task 2: Measure the physical-device baseline before optimization

**Files:**
- Modify: `docs/IMPLEMENTATION_STATUS.md`

**Interfaces:**
- Consumes the metrics from Task 1.
- Produces a recorded debug/release result with device/build conditions, actual presented frame timing, native/Dart stage durations, and audio status.

- [ ] **Step 1: Build and install the debug APK.**

Run: `flutter build apk --debug --dart-define=NOSTIXEL_PERF=true`

Expected: Build succeeds on the current workspace.
- [ ] **Step 2: Re-import the user's authorized Radical Red ROM on the Infinix.** Use the same orientation and save point for both build types.
- [ ] **Step 3: Capture a warm-up and three 60-second debug runs; repeat with a release APK.** Gather SurfaceFlinger presentation timestamps, `NOSTIXEL_PERF` logcat snapshots, Flutter UI/raster/image timings, CPU and PSS observations, audio status, and save/restore stalls. Record average FPS, median/P95/P99 intervals, the fraction above 33.4 ms, and stage timings.
- [ ] **Step 4: Identify the largest measured source of missed frames and record the evidence.** The current bridge has no audio consumer; record audio as absent rather than claiming synchronization.
- [ ] **Step 5: Update implementation status with the valid baseline and profiling result.** If the ROM cannot be re-imported or any build cannot run, state exactly which measurements were unavailable.
- [ ] **Step 6: Stop before performance-sensitive changes.** Use the measurements to write a separate, targeted optimization plan (including the audio output path) rather than guessing in this plan.

Run: `flutter build apk --release --dart-define=NOSTIXEL_PERF=true`

Expected: Release APK builds successfully; physical comparison is complete only after repeated runs with the same ROM and conditions.

