import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/models/game_cheat.dart';
import 'package:nostixel/core/services/emulator_bridge.dart';
import 'package:nostixel/core/services/emulator_session.dart';
import 'package:nostixel/features/emulator/emulator_audio_service.dart';

void main() {
  test('feeds bounded PCM chunks with the requested gain', () async {
    final session = _FakeEmulatorSession();
    final output = _FakePcmOutputAdapter();
    final service = EmulatorAudioService(session: session, output: output);

    await service.start(volumePercent: 50, muted: false);
    await output.requestFeed();

    expect(output.sampleRate, 32768);
    expect(output.channels, 2);
    expect(output.samples, isNotEmpty);
    expect(output.samples.length ~/ 2, 1638);
    expect(output.samples.length ~/ 2, lessThan(32768 ~/ 10));
    expect(output.samples[0], 5000);
    expect(output.samples[1], -5000);
  });

  test('supports changing GBA sample rates at a fixed output rate', () async {
    final session = _FakeEmulatorSession()..audioFrameLimit = 8192;
    final output = _FakePcmOutputAdapter();
    final service = EmulatorAudioService(session: session, output: output);

    await service.start(volumePercent: 100, muted: false);
    session.sampleRate = 65536;
    await output.requestFeed();

    expect(output.sampleRate, 32768);
    expect(output.samples.length ~/ 2, 1638);
    expect(service.lastError, isNull);
  });

  test('mute, fast-forward, pause, and stop prevent audible feeds', () async {
    final session = _FakeEmulatorSession();
    final output = _FakePcmOutputAdapter();
    final service = EmulatorAudioService(session: session, output: output);
    await service.start(volumePercent: 100, muted: true);

    await output.requestFeed();
    expect(output.samples, everyElement(0));

    service.setFastForward(true);
    service.updateGain(volumePercent: 100, muted: false);
    await output.requestFeed();
    expect(output.samples, everyElement(0));

    await service.pause();
    final feedsBeforePauseRequest = output.feedCount;
    await output.requestFeed();
    expect(output.feedCount, feedsBeforePauseRequest);

    await service.stop();
    final readsBeforeStopRequest = session.audioReadCount;
    await output.requestFeed();
    expect(session.audioReadCount, readsBeforeStopRequest);
    expect(output.stopped, isTrue);
  });

  test('reports and propagates PCM initialization errors', () async {
    final output = _FakePcmOutputAdapter(
      startError: StateError('audio output unavailable'),
    );
    final service = EmulatorAudioService(
      session: _FakeEmulatorSession(),
      output: output,
    );

    await expectLater(
      service.start(volumePercent: 100, muted: false),
      throwsA(isA<StateError>()),
    );
    expect(service.lastError, contains('audio output unavailable'));
  });
}

class _FakePcmOutputAdapter implements PcmOutputAdapter {
  _FakePcmOutputAdapter({this.startError});

  final Object? startError;
  Future<void> Function()? _onFeed;
  Int16List samples = Int16List(0);
  int? sampleRate;
  int? channels;
  int feedCount = 0;
  bool stopped = false;

  @override
  Future<void> start({
    required int sampleRate,
    required int channels,
    required Future<void> Function() onFeed,
    required void Function(Object error) onError,
  }) async {
    if (startError case final error?) throw error;
    this.sampleRate = sampleRate;
    this.channels = channels;
    _onFeed = onFeed;
  }

  @override
  Future<void> feed(Int16List samples) async {
    this.samples = Int16List.fromList(samples);
    feedCount++;
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> stop() async {
    stopped = true;
    _onFeed = null;
  }

  Future<void> requestFeed() async {
    await _onFeed?.call();
  }
}

class _FakeEmulatorSession implements EmulatorSession {
  int audioReadCount = 0;
  int sampleRate = 32768;
  int audioFrameLimit = 1000;

  @override
  int get frameWidth => 1;

  @override
  int get frameHeight => 1;

  @override
  Uint8List get frameBytes => Uint8List(4);

  @override
  String? get lastError => null;

  @override
  void setPerformanceStatsEnabled(bool enabled) {}

  @override
  EmulatorPerformanceStats readPerformanceStats() =>
      const EmulatorPerformanceStats(
        initializationMicros: 0,
        frameCount: 0,
        runFrameTotalMicros: 0,
        runFrameMaxMicros: 0,
        conversionTotalMicros: 0,
        conversionMaxMicros: 0,
      );

  @override
  bool initialize(String romPath, String savePath) => true;

  @override
  bool step() => true;

  @override
  void setKeys(int keys) {}

  @override
  Uint8List saveState() => Uint8List.fromList([1]);

  @override
  bool loadState(Uint8List stateData) => true;

  @override
  bool reset() => true;

  @override
  AudioSampleChunk readAudioSamples(int maxFrames) {
    audioReadCount++;
    final frames = maxFrames.clamp(0, audioFrameLimit);
    return AudioSampleChunk(
      sampleRate: sampleRate,
      channels: 2,
      samples: Int16List.fromList([
        for (var i = 0; i < frames; i++) ...[10000, -10000],
      ]),
    );
  }

  @override
  bool replaceCheats(List<GameCheat> cheats, {required bool enabled}) => true;

  @override
  void dispose() {}
}
