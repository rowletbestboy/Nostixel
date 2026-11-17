import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/models/game_cheat.dart';
import 'package:nostixel/core/services/emulator_bridge.dart';
import 'package:nostixel/core/services/emulator_session.dart';

void main() {
  test('session contract exposes gameplay, reset, and state operations', () {
    final session = _FakeEmulatorSession();

    expect(session.initialize('game.gba', 'game.sav'), isTrue);
    session.setKeys(3);
    expect(session.step(), isTrue);
    expect(session.frameBytes, orderedEquals([1, 2, 3, 4]));
    expect(session.reset(), isTrue);
    expect(session.saveState(), orderedEquals([7, 8]));
    expect(session.loadState(Uint8List.fromList([9, 10])), isTrue);
    expect(session.lastError, isNull);
  });

  test('audio chunks describe bounded interleaved stereo frames', () {
    final chunk = AudioSampleChunk(
      sampleRate: 32768,
      channels: 2,
      samples: Int16List.fromList([1, -1, 2, -2]),
    );

    expect(chunk.sampleRate, 32768);
    expect(chunk.channels, 2);
    expect(chunk.samples.length ~/ chunk.channels, 2);
  });

  test('session exposes a rejected cheat operation to its caller', () {
    final session = _FakeEmulatorSession();
    final accepted = session.replaceCheats([
      const GameCheat(
        id: 'invalid',
        romIdentity: 'game',
        name: 'Invalid code',
        code: 'not a supported code',
        enabled: true,
      ),
    ], enabled: true);

    expect(accepted, isFalse);
    expect(session.lastError, 'mGBA rejected cheat code');
  });
}

class _FakeEmulatorSession implements EmulatorSession {
  int _frames = 0;
  String? _lastError;

  @override
  int get frameWidth => 1;

  @override
  int get frameHeight => 1;

  @override
  Uint8List get frameBytes => Uint8List.fromList([_frames, 2, 3, 4]);

  @override
  String? get lastError => _lastError;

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
  bool step() {
    _frames++;
    return true;
  }

  @override
  void setKeys(int keys) {}

  @override
  Uint8List saveState() => Uint8List.fromList([7, 8]);

  @override
  bool loadState(Uint8List stateData) => true;

  @override
  bool reset() {
    _frames = 0;
    return true;
  }

  @override
  AudioSampleChunk readAudioSamples(int maxFrames) =>
      AudioSampleChunk(sampleRate: 32768, channels: 2, samples: Int16List(0));

  @override
  bool replaceCheats(List<GameCheat> cheats, {required bool enabled}) {
    if (cheats.any((cheat) => cheat.code == 'not a supported code')) {
      _lastError = 'mGBA rejected cheat code';
      return false;
    }
    _lastError = null;
    return true;
  }

  @override
  void dispose() {}
}
