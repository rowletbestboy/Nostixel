import 'dart:ui' show FrameTiming;

import '../../core/services/emulator_bridge.dart';

class EmulatorPerformanceMetrics {
  int _scheduledFrameCount = 0;
  int _nativeInitializationMicros = 0;
  int _nativeFrameCount = 0;
  int _nativeFrameTotalMicros = 0;
  int _nativeFrameMaxMicros = 0;
  int _nativeConversionTotalMicros = 0;
  int _nativeConversionMaxMicros = 0;
  final _DurationAccumulator _dartTransfer = _DurationAccumulator();
  final _DurationAccumulator _dartCompare = _DurationAccumulator();
  final _DurationAccumulator _imageDecode = _DurationAccumulator();
  final _DurationAccumulator _saveOperation = _DurationAccumulator();
  final _DurationAccumulator _flutterBuild = _DurationAccumulator();
  final _DurationAccumulator _flutterRaster = _DurationAccumulator();

  void recordScheduledFrame() {
    _scheduledFrameCount++;
  }

  void recordNativeStats(EmulatorPerformanceStats stats) {
    _nativeInitializationMicros += stats.initializationMicros;
    _nativeFrameCount += stats.frameCount;
    _nativeFrameTotalMicros += stats.runFrameTotalMicros;
    _nativeFrameMaxMicros = _maximum(
      _nativeFrameMaxMicros,
      stats.runFrameMaxMicros,
    );
    _nativeConversionTotalMicros += stats.conversionTotalMicros;
    _nativeConversionMaxMicros = _maximum(
      _nativeConversionMaxMicros,
      stats.conversionMaxMicros,
    );
  }

  void recordDartFrame({
    required Duration transfer,
    required Duration compare,
  }) {
    _dartTransfer.add(transfer);
    _dartCompare.add(compare);
  }

  void recordImageDecode(Duration duration) {
    _imageDecode.add(duration);
  }

  void recordSaveOperation(Duration duration) {
    _saveOperation.add(duration);
  }

  void recordFrameTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      recordFrameTimingDurations(
        build: timing.buildDuration,
        raster: timing.rasterDuration,
      );
    }
  }

  void recordFrameTimingDurations({
    required Duration build,
    required Duration raster,
  }) {
    _flutterBuild.add(build);
    _flutterRaster.add(raster);
  }

  EmulatorPerformanceSnapshot takeSnapshot() {
    final snapshot = EmulatorPerformanceSnapshot(
      scheduledFrameCount: _scheduledFrameCount,
      nativeFrameCount: _nativeFrameCount,
      nativeInitializationDuration: Duration(
        microseconds: _nativeInitializationMicros,
      ),
      nativeFrameAverage: Duration(
        microseconds: _nativeFrameCount == 0
            ? 0
            : _nativeFrameTotalMicros ~/ _nativeFrameCount,
      ),
      nativeFrameMaximum: Duration(microseconds: _nativeFrameMaxMicros),
      nativeConversionAverage: Duration(
        microseconds: _nativeFrameCount == 0
            ? 0
            : _nativeConversionTotalMicros ~/ _nativeFrameCount,
      ),
      nativeConversionMaximum: Duration(
        microseconds: _nativeConversionMaxMicros,
      ),
      dartTransferTotal: _dartTransfer.total,
      dartTransferMaximum: _dartTransfer.maximum,
      dartCompareTotal: _dartCompare.total,
      dartCompareMaximum: _dartCompare.maximum,
      imageDecodeTotal: _imageDecode.total,
      imageDecodeMaximum: _imageDecode.maximum,
      saveOperationTotal: _saveOperation.total,
      saveOperationMaximum: _saveOperation.maximum,
      flutterBuildTotal: _flutterBuild.total,
      flutterBuildMaximum: _flutterBuild.maximum,
      flutterRasterTotal: _flutterRaster.total,
      flutterRasterMaximum: _flutterRaster.maximum,
    );
    _reset();
    return snapshot;
  }

  void _reset() {
    _scheduledFrameCount = 0;
    _nativeInitializationMicros = 0;
    _nativeFrameCount = 0;
    _nativeFrameTotalMicros = 0;
    _nativeFrameMaxMicros = 0;
    _nativeConversionTotalMicros = 0;
    _nativeConversionMaxMicros = 0;
    _dartTransfer.reset();
    _dartCompare.reset();
    _imageDecode.reset();
    _saveOperation.reset();
    _flutterBuild.reset();
    _flutterRaster.reset();
  }

  int _maximum(int current, int value) => value > current ? value : current;
}

class EmulatorPerformanceSnapshot {
  const EmulatorPerformanceSnapshot({
    required this.scheduledFrameCount,
    required this.nativeFrameCount,
    required this.nativeInitializationDuration,
    required this.nativeFrameAverage,
    required this.nativeFrameMaximum,
    required this.nativeConversionAverage,
    required this.nativeConversionMaximum,
    required this.dartTransferTotal,
    required this.dartTransferMaximum,
    required this.dartCompareTotal,
    required this.dartCompareMaximum,
    required this.imageDecodeTotal,
    required this.imageDecodeMaximum,
    required this.saveOperationTotal,
    required this.saveOperationMaximum,
    required this.flutterBuildTotal,
    required this.flutterBuildMaximum,
    required this.flutterRasterTotal,
    required this.flutterRasterMaximum,
  });

  final int scheduledFrameCount;
  final int nativeFrameCount;
  final Duration nativeInitializationDuration;
  final Duration nativeFrameAverage;
  final Duration nativeFrameMaximum;
  final Duration nativeConversionAverage;
  final Duration nativeConversionMaximum;
  final Duration dartTransferTotal;
  final Duration dartTransferMaximum;
  final Duration dartCompareTotal;
  final Duration dartCompareMaximum;
  final Duration imageDecodeTotal;
  final Duration imageDecodeMaximum;
  final Duration saveOperationTotal;
  final Duration saveOperationMaximum;
  final Duration flutterBuildTotal;
  final Duration flutterBuildMaximum;
  final Duration flutterRasterTotal;
  final Duration flutterRasterMaximum;
}

class _DurationAccumulator {
  int _totalMicros = 0;
  int _maximumMicros = 0;

  Duration get total => Duration(microseconds: _totalMicros);
  Duration get maximum => Duration(microseconds: _maximumMicros);

  void add(Duration duration) {
    final microseconds = duration.inMicroseconds;
    _totalMicros += microseconds;
    if (microseconds > _maximumMicros) {
      _maximumMicros = microseconds;
    }
  }

  void reset() {
    _totalMicros = 0;
    _maximumMicros = 0;
  }
}
