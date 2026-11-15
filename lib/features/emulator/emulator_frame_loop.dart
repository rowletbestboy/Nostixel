import 'dart:async';

class EmulatorFrameLoop {
  EmulatorFrameLoop({required this.onFrame});

  static const frameInterval = Duration(microseconds: 16743);

  final void Function() onFrame;

  Timer? _timer;
  bool _isLoaded = false;
  bool _isResumed = true;
  bool _isDisposed = false;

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

  void _syncTimer() {
    if (_isLoaded && _isResumed) {
      _timer ??= Timer.periodic(frameInterval, (_) => onFrame());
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
