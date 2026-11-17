import 'dart:ffi';
import 'dart:typed_data';

import '../models/game_cheat.dart';
import 'emulator_bridge.dart';

class AudioSampleChunk {
  AudioSampleChunk({
    required this.sampleRate,
    required this.channels,
    required Int16List samples,
  }) : samples = Int16List.fromList(samples) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(sampleRate, 'sampleRate', 'must be positive');
    }
    if (channels <= 0) {
      throw ArgumentError.value(channels, 'channels', 'must be positive');
    }
    if (samples.length % channels != 0) {
      throw ArgumentError.value(
        samples.length,
        'samples.length',
        'must contain complete interleaved frames',
      );
    }
  }

  final int sampleRate;
  final int channels;
  final Int16List samples;
}

abstract interface class EmulatorSession {
  int get frameWidth;
  int get frameHeight;
  Uint8List get frameBytes;
  String? get lastError;

  void setPerformanceStatsEnabled(bool enabled);
  EmulatorPerformanceStats readPerformanceStats();
  bool initialize(String romPath, String savePath);
  bool step();
  void setKeys(int keys);
  Uint8List saveState();
  bool loadState(Uint8List stateData);
  bool reset();
  AudioSampleChunk readAudioSamples(int maxFrames);
  bool replaceCheats(List<GameCheat> cheats, {required bool enabled});
  void dispose();
}

abstract interface class EmulatorSessionFactory {
  EmulatorSession create();
}

class FfiEmulatorSessionFactory implements EmulatorSessionFactory {
  const FfiEmulatorSessionFactory(this._bridge);

  final EmulatorBridge _bridge;

  @override
  EmulatorSession create() => FfiEmulatorSession(_bridge);
}

class FfiEmulatorSession implements EmulatorSession {
  FfiEmulatorSession(this._bridge) : _context = _bridge.createContext() {
    if (_context == nullptr) {
      throw StateError('Unable to create native emulator context');
    }
  }

  static const _maxAudioFramesPerRead = 8192;

  final EmulatorBridge _bridge;
  final Pointer<Void> _context;
  String? _lastError;
  bool _initialized = false;
  bool _disposed = false;

  @override
  int get frameWidth => _initialized ? _bridge.frameWidth(_context) : 0;

  @override
  int get frameHeight => _initialized ? _bridge.frameHeight(_context) : 0;

  @override
  Uint8List get frameBytes =>
      _initialized ? _bridge.frameBytes(_context) : Uint8List(0);

  @override
  String? get lastError => _lastError;

  @override
  void setPerformanceStatsEnabled(bool enabled) {
    if (!_disposed) _bridge.setPerformanceStatsEnabled(_context, enabled);
  }

  @override
  EmulatorPerformanceStats readPerformanceStats() {
    _ensureNotDisposed();
    return _bridge.readPerformanceStats(_context);
  }

  @override
  bool initialize(String romPath, String savePath) {
    _ensureNotDisposed();
    _initialized = _bridge.initialize(_context, romPath, savePath);
    _lastError = _initialized ? null : _bridge.lastError(_context);
    return _initialized;
  }

  @override
  bool step() {
    if (!_requireInitialized()) return false;
    final success = _bridge.step(_context);
    _lastError = success ? null : _bridge.lastError(_context);
    return success;
  }

  @override
  void setKeys(int keys) {
    if (!_requireInitialized()) return;
    _bridge.setKeys(_context, keys);
    _lastError = null;
  }

  @override
  Uint8List saveState() {
    _ensureInitialized();
    try {
      final result = _bridge.saveState(_context);
      _lastError = null;
      return result;
    } on StateError {
      _lastError = _bridge.lastError(_context);
      rethrow;
    }
  }

  @override
  bool loadState(Uint8List stateData) {
    if (!_requireInitialized()) return false;
    final success = _bridge.loadState(_context, stateData);
    _lastError = success ? null : _bridge.lastError(_context);
    return success;
  }

  @override
  bool reset() {
    if (!_requireInitialized()) return false;
    final success = _bridge.reset(_context);
    _lastError = success ? null : _bridge.lastError(_context);
    return success;
  }

  @override
  AudioSampleChunk readAudioSamples(int maxFrames) {
    _ensureInitialized();
    if (maxFrames < 0 || maxFrames > _maxAudioFramesPerRead) {
      throw ArgumentError.value(
        maxFrames,
        'maxFrames',
        'must be between 0 and $_maxAudioFramesPerRead',
      );
    }
    final audio = _bridge.readAudioSamples(_context, maxFrames);
    _lastError = null;
    return AudioSampleChunk(
      sampleRate: audio.sampleRate,
      channels: audio.channels,
      samples: audio.samples,
    );
  }

  @override
  bool replaceCheats(List<GameCheat> cheats, {required bool enabled}) {
    if (!_requireInitialized()) return false;
    final success = _bridge.replaceCheats(_context, cheats, enabled: enabled);
    _lastError = success ? null : _bridge.lastError(_context);
    return success;
  }

  @override
  void dispose() {
    if (_disposed) return;
    if (_initialized) _bridge.setKeys(_context, 0);
    _bridge.destroyContext(_context);
    _disposed = true;
    _initialized = false;
  }

  bool _requireInitialized() {
    if (_disposed) {
      _lastError = 'Emulator session has been disposed';
      return false;
    }
    if (!_initialized) {
      _lastError = 'ROM not initialized';
      return false;
    }
    return true;
  }

  void _ensureInitialized() {
    if (!_requireInitialized()) {
      throw StateError(_lastError ?? 'ROM not initialized');
    }
  }

  void _ensureNotDisposed() {
    if (_disposed) throw StateError('Emulator session has been disposed');
  }
}
