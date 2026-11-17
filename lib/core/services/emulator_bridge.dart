import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import '../models/game_cheat.dart';

class EmulatorPerformanceStats {
  const EmulatorPerformanceStats({
    required this.initializationMicros,
    required this.frameCount,
    required this.runFrameTotalMicros,
    required this.runFrameMaxMicros,
    required this.conversionTotalMicros,
    required this.conversionMaxMicros,
  });

  final int initializationMicros;
  final int frameCount;
  final int runFrameTotalMicros;
  final int runFrameMaxMicros;
  final int conversionTotalMicros;
  final int conversionMaxMicros;
}

final class _NativePerformanceStats extends Struct {
  @Uint64()
  external int initializationMicros;

  @Uint64()
  external int frameCount;

  @Uint64()
  external int runFrameTotalMicros;

  @Uint64()
  external int runFrameMaxMicros;

  @Uint64()
  external int conversionTotalMicros;

  @Uint64()
  external int conversionMaxMicros;
}

typedef _NostixelVersionFunc = Int32 Function();
typedef _NostixelVersion = int Function();

typedef _NostixelCreateContextFunc = Pointer<Void> Function();
typedef _NostixelCreateContext = Pointer<Void> Function();

typedef _NostixelDestroyContextFunc = Void Function(Pointer<Void> context);
typedef _NostixelDestroyContext = void Function(Pointer<Void> context);

typedef _NostixelInitializeFunc =
    Int32 Function(
      Pointer<Void> context,
      Pointer<Utf8> romPath,
      Pointer<Utf8> savePath,
    );
typedef _NostixelInitialize =
    int Function(
      Pointer<Void> context,
      Pointer<Utf8> romPath,
      Pointer<Utf8> savePath,
    );

typedef _NostixelStepFunc = Int32 Function(Pointer<Void> context);
typedef _NostixelStep = int Function(Pointer<Void> context);

typedef _NostixelReadPerformanceStatsFunc =
    Int32 Function(
      Pointer<Void> context,
      Pointer<_NativePerformanceStats> output,
    );
typedef _NostixelReadPerformanceStats =
    int Function(
      Pointer<Void> context,
      Pointer<_NativePerformanceStats> output,
    );

typedef _NostixelSetPerformanceStatsEnabledNative =
    Void Function(Pointer<Void> context, Int32 enabled);
typedef _NostixelSetPerformanceStatsEnabled =
    void Function(Pointer<Void> context, int enabled);

typedef _NostixelSetKeysFunc =
    Void Function(Pointer<Void> context, Uint32 keys);
typedef _NostixelSetKeys = void Function(Pointer<Void> context, int keys);

typedef _NostixelStateSizeFunc = Size Function(Pointer<Void> context);
typedef _NostixelStateSize = int Function(Pointer<Void> context);

typedef _NostixelSaveStateFunc =
    Int32 Function(
      Pointer<Void> context,
      Pointer<Uint8> output,
      Size outputSize,
    );
typedef _NostixelSaveState =
    int Function(Pointer<Void> context, Pointer<Uint8> output, int outputSize);

typedef _NostixelLoadStateFunc =
    Int32 Function(
      Pointer<Void> context,
      Pointer<Uint8> stateData,
      Size stateSize,
    );
typedef _NostixelLoadState =
    int Function(
      Pointer<Void> context,
      Pointer<Uint8> stateData,
      int stateSize,
    );

typedef _NostixelResetFunc = Int32 Function(Pointer<Void> context);
typedef _NostixelReset = int Function(Pointer<Void> context);

typedef _NostixelAudioInfoFunc =
    Int32 Function(
      Pointer<Void> context,
      Pointer<Uint32> sampleRate,
      Pointer<Uint32> channels,
    );
typedef _NostixelAudioInfo =
    int Function(
      Pointer<Void> context,
      Pointer<Uint32> sampleRate,
      Pointer<Uint32> channels,
    );

typedef _NostixelReadAudioSamplesFunc =
    Int32 Function(
      Pointer<Void> context,
      Pointer<Int16> output,
      Size maxFrames,
      Pointer<Size> framesRead,
    );
typedef _NostixelReadAudioSamples =
    int Function(
      Pointer<Void> context,
      Pointer<Int16> output,
      int maxFrames,
      Pointer<Size> framesRead,
    );

typedef _NostixelReplaceCheatsFunc =
    Int32 Function(
      Pointer<Void> context,
      Pointer<Pointer<Utf8>> names,
      Pointer<Pointer<Utf8>> codes,
      Pointer<Int32> cheatEnabled,
      Size count,
      Int32 masterEnabled,
    );
typedef _NostixelReplaceCheats =
    int Function(
      Pointer<Void> context,
      Pointer<Pointer<Utf8>> names,
      Pointer<Pointer<Utf8>> codes,
      Pointer<Int32> cheatEnabled,
      int count,
      int masterEnabled,
    );

typedef _NostixelLastErrorFunc = Pointer<Utf8> Function(Pointer<Void> context);
typedef _NostixelLastError = Pointer<Utf8> Function(Pointer<Void> context);

typedef _NostixelFrameWidthFunc = Int32 Function(Pointer<Void> context);
typedef _NostixelFrameWidth = int Function(Pointer<Void> context);

typedef _NostixelFrameHeightFunc = Int32 Function(Pointer<Void> context);
typedef _NostixelFrameHeight = int Function(Pointer<Void> context);

typedef _NostixelFrameStrideFunc = Int32 Function(Pointer<Void> context);
typedef _NostixelFrameStride = int Function(Pointer<Void> context);

typedef _NostixelFrameDataFunc = Pointer<Uint8> Function(Pointer<Void> context);
typedef _NostixelFrameData = Pointer<Uint8> Function(Pointer<Void> context);

class EmulatorBridge {
  EmulatorBridge._(
    this._version,
    this._createContext,
    this._destroyContext,
    this._initialize,
    this._step,
    this._readPerformanceStats,
    this._setPerformanceStatsEnabled,
    this._setKeys,
    this._stateSize,
    this._saveState,
    this._loadState,
    this._reset,
    this._audioInfo,
    this._readAudioSamples,
    this._replaceCheats,
    this._frameWidth,
    this._frameHeight,
    this._frameStride,
    this._frameData,
    this._lastError,
  );

  final _NostixelVersion _version;
  final _NostixelCreateContext _createContext;
  final _NostixelDestroyContext _destroyContext;
  final _NostixelInitialize _initialize;
  final _NostixelStep _step;
  final _NostixelReadPerformanceStats _readPerformanceStats;
  final _NostixelSetPerformanceStatsEnabled _setPerformanceStatsEnabled;
  final _NostixelSetKeys _setKeys;
  final _NostixelStateSize _stateSize;
  final _NostixelSaveState _saveState;
  final _NostixelLoadState _loadState;
  final _NostixelReset _reset;
  final _NostixelAudioInfo _audioInfo;
  final _NostixelReadAudioSamples _readAudioSamples;
  final _NostixelReplaceCheats _replaceCheats;
  final _NostixelFrameWidth _frameWidth;
  final _NostixelFrameHeight _frameHeight;
  final _NostixelFrameStride _frameStride;
  final _NostixelFrameData _frameData;
  final _NostixelLastError _lastError;

  static final String _libraryName = Platform.isAndroid
      ? 'libnostixel_ffi.so'
      : Platform.isWindows
      ? 'nostixel_ffi.dll'
      : 'libnostixel_ffi.so';

  static Future<EmulatorBridge> load() async {
    final library = DynamicLibrary.open(_libraryName);
    return EmulatorBridge._(
      library.lookupFunction<_NostixelVersionFunc, _NostixelVersion>(
        'nostixel_ffi_version',
      ),
      library
          .lookupFunction<_NostixelCreateContextFunc, _NostixelCreateContext>(
            'nostixel_create_context',
          ),
      library
          .lookupFunction<_NostixelDestroyContextFunc, _NostixelDestroyContext>(
            'nostixel_destroy_context',
          ),
      library.lookupFunction<_NostixelInitializeFunc, _NostixelInitialize>(
        'nostixel_initialize',
      ),
      library.lookupFunction<_NostixelStepFunc, _NostixelStep>('nostixel_step'),
      library.lookupFunction<
        _NostixelReadPerformanceStatsFunc,
        _NostixelReadPerformanceStats
      >('nostixel_read_performance_stats'),
      library.lookupFunction<
        _NostixelSetPerformanceStatsEnabledNative,
        _NostixelSetPerformanceStatsEnabled
      >('nostixel_set_performance_stats_enabled'),
      library.lookupFunction<_NostixelSetKeysFunc, _NostixelSetKeys>(
        'nostixel_set_keys',
      ),
      library.lookupFunction<_NostixelStateSizeFunc, _NostixelStateSize>(
        'nostixel_state_size',
      ),
      library.lookupFunction<_NostixelSaveStateFunc, _NostixelSaveState>(
        'nostixel_save_state',
      ),
      library.lookupFunction<_NostixelLoadStateFunc, _NostixelLoadState>(
        'nostixel_load_state',
      ),
      library.lookupFunction<_NostixelResetFunc, _NostixelReset>(
        'nostixel_reset',
      ),
      library.lookupFunction<_NostixelAudioInfoFunc, _NostixelAudioInfo>(
        'nostixel_audio_info',
      ),
      library.lookupFunction<
        _NostixelReadAudioSamplesFunc,
        _NostixelReadAudioSamples
      >('nostixel_read_audio_samples'),
      library.lookupFunction<
        _NostixelReplaceCheatsFunc,
        _NostixelReplaceCheats
      >('nostixel_replace_cheats'),
      library.lookupFunction<_NostixelFrameWidthFunc, _NostixelFrameWidth>(
        'nostixel_frame_width',
      ),
      library.lookupFunction<_NostixelFrameHeightFunc, _NostixelFrameHeight>(
        'nostixel_frame_height',
      ),
      library.lookupFunction<_NostixelFrameStrideFunc, _NostixelFrameStride>(
        'nostixel_frame_stride',
      ),
      library.lookupFunction<_NostixelFrameDataFunc, _NostixelFrameData>(
        'nostixel_frame_data',
      ),
      library.lookupFunction<_NostixelLastErrorFunc, _NostixelLastError>(
        'nostixel_last_error',
      ),
    );
  }

  Pointer<Void> createContext() => _createContext();

  void destroyContext(Pointer<Void> context) => _destroyContext(context);

  bool initialize(Pointer<Void> context, String romPath, String savePath) {
    final nativeRomPath = romPath.toNativeUtf8();
    final nativeSavePath = savePath.toNativeUtf8();
    try {
      return _initialize(context, nativeRomPath, nativeSavePath) == 0;
    } finally {
      malloc.free(nativeRomPath);
      malloc.free(nativeSavePath);
    }
  }

  bool step(Pointer<Void> context) => _step(context) == 0;

  void setPerformanceStatsEnabled(Pointer<Void> context, bool enabled) =>
      _setPerformanceStatsEnabled(context, enabled ? 1 : 0);

  EmulatorPerformanceStats readPerformanceStats(Pointer<Void> context) {
    final output = calloc<_NativePerformanceStats>();
    if (output == nullptr) {
      throw StateError('Unable to allocate native performance stats');
    }

    try {
      if (_readPerformanceStats(context, output) != 0) {
        throw StateError(
          lastError(context) ?? 'Unable to read native performance stats',
        );
      }

      return EmulatorPerformanceStats(
        initializationMicros: output.ref.initializationMicros,
        frameCount: output.ref.frameCount,
        runFrameTotalMicros: output.ref.runFrameTotalMicros,
        runFrameMaxMicros: output.ref.runFrameMaxMicros,
        conversionTotalMicros: output.ref.conversionTotalMicros,
        conversionMaxMicros: output.ref.conversionMaxMicros,
      );
    } finally {
      calloc.free(output);
    }
  }

  void setKeys(Pointer<Void> context, int keys) => _setKeys(context, keys);

  Uint8List saveState(Pointer<Void> context) {
    final size = _stateSize(context);
    if (size <= 0) {
      throw StateError(
        lastError(context) ?? 'Unable to determine save state size',
      );
    }

    final output = calloc<Uint8>(size);
    if (output == nullptr) {
      throw StateError('Unable to allocate save state buffer ($size bytes)');
    }
    try {
      if (_saveState(context, output, size) != 0) {
        throw StateError(lastError(context) ?? 'Unable to save emulator state');
      }
      return Uint8List.fromList(output.asTypedList(size));
    } finally {
      calloc.free(output);
    }
  }

  bool loadState(Pointer<Void> context, Uint8List stateData) {
    if (stateData.isEmpty) {
      throw ArgumentError.value(stateData, 'stateData', 'must not be empty');
    }

    final input = calloc<Uint8>(stateData.length);
    if (input == nullptr) {
      throw StateError(
        'Unable to allocate restore buffer (${stateData.length} bytes)',
      );
    }
    try {
      input.asTypedList(stateData.length).setAll(0, stateData);
      return _loadState(context, input, stateData.length) == 0;
    } finally {
      calloc.free(input);
    }
  }

  bool reset(Pointer<Void> context) => _reset(context) == 0;

  ({int sampleRate, int channels, Int16List samples}) readAudioSamples(
    Pointer<Void> context,
    int maxFrames,
  ) {
    final sampleRate = calloc<Uint32>();
    final channels = calloc<Uint32>();
    final framesRead = calloc<Size>();
    Pointer<Int16> samples = nullptr;
    try {
      if (_audioInfo(context, sampleRate, channels) != 0) {
        throw StateError(
          lastError(context) ?? 'Unable to read emulator audio format',
        );
      }
      if (sampleRate.value == 0 || channels.value == 0) {
        throw StateError('Emulator returned an invalid audio format');
      }
      if (maxFrames > 0) {
        samples = calloc<Int16>(maxFrames * channels.value);
        if (samples == nullptr) {
          throw StateError('Unable to allocate emulator audio buffer');
        }
      }
      if (_readAudioSamples(context, samples, maxFrames, framesRead) != 0) {
        throw StateError(
          lastError(context) ?? 'Unable to read emulator audio samples',
        );
      }
      if (framesRead.value > maxFrames) {
        throw StateError('Emulator returned more audio frames than requested');
      }
      return (
        sampleRate: sampleRate.value,
        channels: channels.value,
        samples: framesRead.value == 0
            ? Int16List(0)
            : Int16List.fromList(
                samples.asTypedList(framesRead.value * channels.value),
              ),
      );
    } finally {
      if (samples != nullptr) calloc.free(samples);
      calloc.free(framesRead);
      calloc.free(channels);
      calloc.free(sampleRate);
    }
  }

  bool replaceCheats(
    Pointer<Void> context,
    List<GameCheat> cheats, {
    required bool enabled,
  }) {
    if (cheats.isEmpty) {
      return _replaceCheats(
            context,
            Pointer<Pointer<Utf8>>.fromAddress(0),
            Pointer<Pointer<Utf8>>.fromAddress(0),
            Pointer<Int32>.fromAddress(0),
            0,
            enabled ? 1 : 0,
          ) ==
          0;
    }

    final names = calloc<Pointer<Utf8>>(cheats.length);
    final codes = calloc<Pointer<Utf8>>(cheats.length);
    final cheatEnabled = calloc<Int32>(cheats.length);
    final allocatedStrings = <Pointer<Utf8>>[];
    try {
      for (var index = 0; index < cheats.length; index++) {
        final cheat = cheats[index];
        final name = cheat.name.toNativeUtf8();
        final code = cheat.code.toNativeUtf8();
        names[index] = name;
        codes[index] = code;
        cheatEnabled[index] = cheat.enabled ? 1 : 0;
        allocatedStrings
          ..add(name)
          ..add(code);
      }
      return _replaceCheats(
            context,
            names,
            codes,
            cheatEnabled,
            cheats.length,
            enabled ? 1 : 0,
          ) ==
          0;
    } finally {
      for (final string in allocatedStrings) {
        malloc.free(string);
      }
      calloc.free(cheatEnabled);
      calloc.free(codes);
      calloc.free(names);
    }
  }

  int frameWidth(Pointer<Void> context) => _frameWidth(context);

  int frameHeight(Pointer<Void> context) => _frameHeight(context);

  int frameStride(Pointer<Void> context) => _frameStride(context);

  Uint8List frameBytes(Pointer<Void> context) {
    final pointer = _frameData(context);
    if (pointer == nullptr) {
      return Uint8List(0);
    }
    final length = frameHeight(context) * frameStride(context);
    if (length <= 0) {
      return Uint8List(0);
    }
    return Uint8List.fromList(pointer.asTypedList(length));
  }

  String? lastError(Pointer<Void> context) {
    final errorPointer = _lastError(context);
    if (errorPointer == nullptr) {
      return null;
    }
    return errorPointer.toDartString();
  }

  int get version => _version();
}
