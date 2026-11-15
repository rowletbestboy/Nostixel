import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/services/emulator_bridge.dart';
import 'package:nostixel/features/emulator/emulator_performance_metrics.dart';

void main() {
  test('aggregates per-stage durations', () {
    final metrics = EmulatorPerformanceMetrics();
    metrics
      ..recordScheduledFrame()
      ..recordScheduledFrame();
    metrics.recordNativeStats(
      const EmulatorPerformanceStats(
        initializationMicros: 700000,
        frameCount: 2,
        runFrameTotalMicros: 8000,
        runFrameMaxMicros: 5000,
        conversionTotalMicros: 4000,
        conversionMaxMicros: 3000,
      ),
    );
    metrics.recordDartFrame(
      transfer: const Duration(microseconds: 2000),
      compare: const Duration(microseconds: 1000),
    );
    metrics.recordDartFrame(
      transfer: const Duration(microseconds: 3000),
      compare: const Duration(microseconds: 4000),
    );
    metrics.recordImageDecode(const Duration(microseconds: 8000));
    metrics.recordSaveOperation(const Duration(microseconds: 10000));
    metrics.recordFrameTimingDurations(
      build: const Duration(microseconds: 5000),
      raster: const Duration(microseconds: 4000),
    );
    metrics.recordFrameTimingDurations(
      build: const Duration(microseconds: 7000),
      raster: const Duration(microseconds: 3000),
    );

    final snapshot = metrics.takeSnapshot();

    expect(snapshot.scheduledFrameCount, 2);
    expect(snapshot.nativeFrameCount, 2);
    expect(
      snapshot.nativeInitializationDuration,
      const Duration(seconds: 0, milliseconds: 700),
    );
    expect(snapshot.nativeFrameAverage, const Duration(microseconds: 4000));
    expect(snapshot.nativeFrameMaximum, const Duration(microseconds: 5000));
    expect(
      snapshot.nativeConversionAverage,
      const Duration(microseconds: 2000),
    );
    expect(
      snapshot.nativeConversionMaximum,
      const Duration(microseconds: 3000),
    );
    expect(snapshot.dartTransferTotal, const Duration(microseconds: 5000));
    expect(snapshot.dartTransferMaximum, const Duration(microseconds: 3000));
    expect(snapshot.dartCompareTotal, const Duration(microseconds: 5000));
    expect(snapshot.dartCompareMaximum, const Duration(microseconds: 4000));
    expect(snapshot.imageDecodeTotal, const Duration(microseconds: 8000));
    expect(snapshot.saveOperationTotal, const Duration(microseconds: 10000));
    expect(snapshot.flutterBuildTotal, const Duration(microseconds: 12000));
    expect(snapshot.flutterBuildMaximum, const Duration(microseconds: 7000));
    expect(snapshot.flutterRasterTotal, const Duration(microseconds: 7000));
  });

  test('resets counters after snapshot', () {
    final metrics = EmulatorPerformanceMetrics()
      ..recordDartFrame(
        transfer: const Duration(milliseconds: 2),
        compare: const Duration(milliseconds: 3),
      );

    metrics.takeSnapshot();
    final snapshot = metrics.takeSnapshot();

    expect(snapshot.dartTransferTotal, Duration.zero);
    expect(snapshot.dartCompareTotal, Duration.zero);
  });

  test('reports zero-frame intervals', () {
    final snapshot = EmulatorPerformanceMetrics().takeSnapshot();

    expect(snapshot.scheduledFrameCount, 0);
    expect(snapshot.nativeFrameCount, 0);
    expect(snapshot.nativeFrameAverage, Duration.zero);
    expect(snapshot.nativeFrameMaximum, Duration.zero);
    expect(snapshot.flutterBuildTotal, Duration.zero);
    expect(snapshot.flutterRasterTotal, Duration.zero);
  });
}
