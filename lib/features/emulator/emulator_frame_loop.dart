import 'dart:async';

class EmulatorFrameLoop {
  EmulatorFrameLoop({required this.onFrame});

  static const frameInterval = Duration(microseconds: 16743);

  final void Function() onFrame;

  Timer? _timer;
  bool _isLoaded = false;
  bool _isResumed = true;
  bool _isDisposed = false;
  int _speedMultiplier = 1;

  void setLoaded(bool loaded) {
    if (_isDisposed) {
      return;
    }
    _isLoaded = loaded;
    _syncTimer();
  }

  void setResumed(bool resumed) {
    if (_isDisposed) {
      return;
    }
    _isResumed = resumed;
    _syncTimer();
  }

  void setSpeedMultiplier(int multiplier) {
    if (![1, 2, 3, 4, 8].contains(multiplier)) {
      throw ArgumentError.value(
        multiplier,
        'multiplier',
        'must be 1, 2, 3, 4, or 8',
      );
    }
    if (_isDisposed) return;
    _speedMultiplier = multiplier;
  }

  void _syncTimer() {
    if (_isLoaded && _isResumed) {
      _timer ??= Timer.periodic(frameInterval, (_) {
        for (var frame = 0; frame < _speedMultiplier; frame++) {
          if (_isDisposed || !_isLoaded || !_isResumed) break;
          onFrame();
        }
      });
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
  }
}
