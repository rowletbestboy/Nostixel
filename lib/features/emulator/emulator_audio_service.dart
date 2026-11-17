import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';

import '../../core/services/emulator_session.dart';

abstract interface class PcmOutputAdapter {
  Future<void> start({
    required int sampleRate,
    required int channels,
    required Future<void> Function() onFeed,
    required void Function(Object error) onError,
  });

  Future<void> feed(Int16List samples);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
}

class FlutterPcmOutputAdapter implements PcmOutputAdapter {
  int? _sampleRate;
  int? _channels;
  Future<void> Function()? _onFeed;
  void Function(Object error)? _onError;

  @override
  Future<void> start({
    required int sampleRate,
    required int channels,
    required Future<void> Function() onFeed,
    required void Function(Object error) onError,
  }) async {
    _sampleRate = sampleRate;
    _channels = channels;
    _onFeed = onFeed;
    _onError = onError;
    await _configure();
  }

  @override
  Future<void> feed(Int16List samples) {
    return FlutterPcmSound.feed(PcmArrayInt16.fromList(samples));
  }

  @override
  Future<void> pause() async {
    FlutterPcmSound.setFeedCallback(null);
    await FlutterPcmSound.release();
  }

  @override
  Future<void> resume() => _configure();

  @override
  Future<void> stop() async {
    FlutterPcmSound.setFeedCallback(null);
    await FlutterPcmSound.release();
    _sampleRate = null;
    _channels = null;
    _onFeed = null;
    _onError = null;
  }

  Future<void> _configure() async {
    final sampleRate = _sampleRate;
    final channels = _channels;
    final onFeed = _onFeed;
    if (sampleRate == null || channels == null || onFeed == null) {
      throw StateError('PCM output has not been configured');
    }

    await FlutterPcmSound.setup(
      sampleRate: sampleRate,
      channelCount: channels,
    );
    final threshold = sampleRate ~/ 40;
    await FlutterPcmSound.setFeedThreshold(threshold < 1 ? 1 : threshold);
    FlutterPcmSound.setFeedCallback((_) {
      unawaited(
        onFeed().catchError((Object error) {
          _onError?.call(error);
        }),
      );
    });
    FlutterPcmSound.start();
  }
}

class EmulatorAudioService {
  EmulatorAudioService({
    required this.session,
    required this.output,
    this.onError,
  });

  final EmulatorSession session;
  final PcmOutputAdapter output;
  final void Function(Object error)? onError;

  int _volumePercent = 100;
  int _sampleRate = 0;
  int _channels = 0;
  bool _muted = false;
  bool _fastForward = false;
  bool _running = false;
  bool _paused = false;
  bool _feeding = false;
  String? _lastError;

  String? get lastError => _lastError;

  Future<void> start({required int volumePercent, required bool muted}) async {
    if (_running) return;
    updateGain(volumePercent: volumePercent, muted: muted);
    try {
      final format = session.readAudioSamples(0);
      _sampleRate = format.sampleRate;
      _channels = format.channels;
      _running = true;
      _paused = false;
      _lastError = null;
      await output.start(
        sampleRate: _sampleRate,
        channels: _channels,
        onFeed: _feed,
        onError: _captureError,
      );
    } catch (error) {
      _running = false;
      _captureError(error);
      rethrow;
    }
  }

  void updateGain({required int volumePercent, required bool muted}) {
    if (volumePercent < 0 || volumePercent > 100) {
      throw ArgumentError.value(volumePercent, 'volumePercent');
    }
    _volumePercent = volumePercent;
    _muted = muted;
  }

  void setFastForward(bool enabled) {
    _fastForward = enabled;
  }

  Future<void> pause() async {
    if (!_running || _paused) return;
    _paused = true;
    try {
      await output.pause();
    } catch (error) {
      _captureError(error);
      rethrow;
    }
  }

  Future<void> resume() async {
    if (!_running || !_paused) return;
    try {
      await output.resume();
      _paused = false;
      _lastError = null;
    } catch (error) {
      _captureError(error);
      rethrow;
    }
  }

  Future<void> stop() async {
    if (!_running) return;
    _running = false;
    _paused = true;
    try {
      await output.stop();
    } catch (error) {
      _captureError(error);
      rethrow;
    } finally {
      _sampleRate = 0;
      _channels = 0;
    }
  }

  Future<void> _feed() async {
    if (!_running || _paused || _feeding) return;
    _feeding = true;
    try {
      final framesAt50ms = _sampleRate ~/ 20;
      final maxFrames = framesAt50ms < 1
          ? 1
          : framesAt50ms > 8192
          ? 8192
          : framesAt50ms;
      final chunk = session.readAudioSamples(maxFrames);
      if (chunk.sampleRate != _sampleRate || chunk.channels != _channels) {
        throw StateError('Emulator audio format changed while streaming');
      }
      final maxSamples = maxFrames * _channels;
      if (chunk.samples.length > maxSamples) {
        throw StateError('Emulator returned more audio than requested');
      }

      final samples = Int16List(maxSamples);
      final gain = _muted || _fastForward ? 0.0 : _volumePercent / 100;
      for (var i = 0; i < chunk.samples.length; i++) {
        samples[i] = (chunk.samples[i] * gain)
            .round()
            .clamp(-32768, 32767)
            .toInt();
      }
      if (!_running || _paused) return;
      await output.feed(samples);
      _lastError = null;
    } catch (error) {
      _captureError(error);
      rethrow;
    } finally {
      _feeding = false;
    }
  }

  void _captureError(Object error) {
    _lastError = error.toString();
    onError?.call(error);
  }
}
