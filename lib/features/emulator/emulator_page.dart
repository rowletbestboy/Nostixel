import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app.dart';
import '../../app/theme/app_colors.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/emulator_input.dart';
import '../../core/models/game_cheat.dart';
import '../../core/models/resume_state.dart';
import '../../core/models/save_state.dart';
import '../../core/services/emulator_player_storage.dart';
import '../../core/services/emulator_session.dart';
import 'emulator_audio_service.dart';
import 'emulator_controls.dart';
import 'emulator_frame_image.dart';
import 'emulator_frame_loop.dart';
import 'emulator_launch_request.dart';
import 'emulator_performance_metrics.dart';
import 'emulator_player_layout.dart';
import 'player_menu.dart';
import 'player_settings_sheet.dart';
import 'player_system_ui.dart';
import 'save_slot_picker.dart';

class EmulatorPage extends ConsumerStatefulWidget {
  const EmulatorPage({
    super.key,
    this.launchRequest,
    this.romPath,
    this.romIdentity,
    this.gameTitle,
    this.immersive = false,
  });

  final EmulatorLaunchRequest? launchRequest;
  final String? romPath;
  final String? romIdentity;
  final String? gameTitle;
  final bool immersive;

  @override
  ConsumerState<EmulatorPage> createState() => _EmulatorPageState();
}

class _EmulatorPageState extends ConsumerState<EmulatorPage>
    with WidgetsBindingObserver {
  static const _performanceCaptureEnabled = bool.fromEnvironment(
    'NOSTIXEL_PERF',
  );

  late final EmulatorFrameLoop _frameLoop;
  final EmulatorPerformanceMetrics _performanceMetrics =
      EmulatorPerformanceMetrics();
  final Stopwatch _performanceSnapshotTimer = Stopwatch();
  Future<void> _settingsSaveQueue = Future<void>.value();
  final Set<EmulatorInputButton> _pressedButtons = <EmulatorInputButton>{};
  List<GameCheat> _cheats = [];
  Uint8List _framePixels = Uint8List(0);
  AppSettings? _settings;
  EmulatorPlayerStorage? _storage;
  EmulatorSession? _session;
  EmulatorAudioService? _audio;
  PlayerSystemUi? _systemUi;
  int _frameWidth = 0;
  int _frameHeight = 0;
  bool _isLoaded = false;
  bool _isLoading = true;
  bool _isAppResumed = true;
  bool _fastForward = false;
  bool _closeInProgress = false;
  bool _cleanupStarted = false;
  bool _didEnterImmersive = false;
  String? _runtimeError;
  String? _audioError;

  String? get _romPath => widget.launchRequest?.romPath ?? widget.romPath;
  String? get _romIdentity =>
      widget.launchRequest?.romIdentity ?? widget.romIdentity ?? _romPath;
  String get _gameTitle =>
      widget.launchRequest?.title ?? widget.gameTitle ?? 'Game';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    _isAppResumed =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;
    _frameLoop = EmulatorFrameLoop(onFrame: _stepAndUpdateFrame);
    _frameLoop.setResumed(_isAppResumed);
    unawaited(_initializePlayer());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_isAppResumed == resumed) return;
    _isAppResumed = resumed;
    _frameLoop.setResumed(resumed);
    if (!resumed) {
      _releaseAllInput();
      unawaited(_pauseAudio());
    } else {
      unawaited(_resumeAudio());
    }
  }

  Future<void> _initializePlayer() async {
    try {
      final romPath = _romPath;
      final romIdentity = _romIdentity;
      if (romPath == null || romIdentity == null) {
        throw StateError('The selected game has no ROM identity.');
      }

      final factory = await ref.read(emulatorSessionFactoryProvider.future);
      if (!mounted) return;
      final storage = await ref.read(emulatorPlayerStorageProvider.future);
      if (!mounted) return;
      final settings = await ref.read(settingsProvider.future);
      if (!mounted) return;
      final session = factory.create();
      final systemUi = ref.read(playerSystemUiProvider);
      _session = session;
      _storage = storage;
      _settings = settings;
      _systemUi = systemUi;

      _didEnterImmersive = true;
      await systemUi.enterImmersive();
      if (!mounted) {
        await systemUi.restore();
        _didEnterImmersive = false;
        return;
      }

      final performanceEnabled =
          _performanceCaptureEnabled || settings.performanceProfile;
      if (performanceEnabled) {
        session.setPerformanceStatsEnabled(true);
        _performanceSnapshotTimer.start();
        WidgetsBinding.instance.addTimingsCallback(_recordFrameTimings);
      }
      final savePath = await storage.cartridgeSaveFilePathForIdentity(
        romIdentity,
      );
      if (!mounted) return;
      if (!session.initialize(romPath, savePath)) {
        throw StateError(session.lastError ?? 'Unable to load $_gameTitle');
      }

      _isLoaded = true;
      _setFrameFromSession();
      _frameLoop.setSpeedMultiplier(1);
      _frameLoop.setLoaded(true);
      try {
        final cheats = await storage.loadGameCheats(romIdentity);
        if (!mounted) return;
        _cheats = cheats;
        if (!session.replaceCheats(cheats, enabled: settings.cheatsEnabled)) {
          _runtimeError =
              'Could not apply saved cheats: '
              '${session.lastError ?? 'mGBA rejected a cheat'}';
        }
      } catch (error) {
        _runtimeError = 'Could not load saved cheats: $error';
      }
      final audio = EmulatorAudioService(
        session: session,
        output: ref.read(pcmOutputAdapterProvider),
        onError: (error) {
          if (!mounted) return;
          setState(() => _audioError = 'Audio unavailable: $error');
        },
      );
      _audio = audio;
      try {
        await audio.start(
          volumePercent: settings.audioVolumePercent,
          muted: settings.audioMuted,
        );
      } catch (error) {
        _audioError = 'Audio unavailable: $error';
      }

      if (settings.autoLoadOnLaunch) {
        await _autoLoadResumeState(storage, session, romIdentity);
      }
    } catch (error) {
      _runtimeError = 'Unable to start game: $error';
      _isLoaded = false;
      _frameLoop.setLoaded(false);
      if (_didEnterImmersive) await _restoreSystemUi();
      await _cleanupPlayer();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _autoLoadResumeState(
    EmulatorPlayerStorage storage,
    EmulatorSession session,
    String romIdentity,
  ) async {
    try {
      final resume = await storage.loadResumeState(romIdentity);
      if (!mounted || resume == null) return;
      if (!session.loadState(resume.stateData)) {
        throw StateError(session.lastError ?? 'The snapshot was rejected');
      }
      _setFrameFromSession();
    } catch (error) {
      _runtimeError = 'Auto-load failed: $error. Starting a new game.';
      if (mounted) setState(() {});
    }
  }

  void _stepAndUpdateFrame() {
    if (_performanceEnabled) _performanceMetrics.recordScheduledFrame();
    final session = _session;
    if (!mounted || !_isLoaded || session == null) return;
    if (!session.step()) {
      _runtimeError = session.lastError ?? 'Emulation stopped unexpectedly';
      _isLoaded = false;
      _frameLoop.setLoaded(false);
      _releaseAllInput();
      setState(() {});
      return;
    }

    final transferTimer = _performanceEnabled ? (Stopwatch()..start()) : null;
    final width = session.frameWidth;
    final height = session.frameHeight;
    final pixels = session.frameBytes;
    transferTimer?.stop();
    if (width <= 0 || height <= 0 || pixels.isEmpty) return;

    final compareTimer = _performanceEnabled ? (Stopwatch()..start()) : null;
    final changed = _frameChanged(width, height, pixels);
    compareTimer?.stop();
    if (_performanceEnabled) {
      _performanceMetrics.recordDartFrame(
        transfer: transferTimer!.elapsed,
        compare: compareTimer!.elapsed,
      );
    }
    if (changed) {
      _frameWidth = width;
      _frameHeight = height;
      _framePixels = pixels;
      setState(() {});
    }
    _recordPerformanceSnapshotIfDue(session);
  }

  bool get _performanceEnabled =>
      _performanceCaptureEnabled || (_settings?.performanceProfile ?? false);

  bool _frameChanged(int width, int height, Uint8List pixels) {
    if (_frameWidth != width ||
        _frameHeight != height ||
        _framePixels.length != pixels.length) {
      return true;
    }
    for (var index = 0; index < pixels.length; index++) {
      if (_framePixels[index] != pixels[index]) return true;
    }
    return false;
  }

  void _setFrameFromSession() {
    final session = _session;
    if (session == null) return;
    _frameWidth = session.frameWidth;
    _frameHeight = session.frameHeight;
    _framePixels = session.frameBytes;
    if (mounted) setState(() {});
  }

  void _recordFrameTimings(List<FrameTiming> timings) {
    _performanceMetrics.recordFrameTimings(timings);
  }

  void _recordPerformanceSnapshotIfDue(EmulatorSession session) {
    if (!_performanceEnabled ||
        _performanceSnapshotTimer.elapsed < const Duration(seconds: 1)) {
      return;
    }
    _performanceSnapshotTimer.reset();
    try {
      _performanceMetrics.recordNativeStats(session.readPerformanceStats());
      final snapshot = _performanceMetrics.takeSnapshot();
      debugPrint(
        'NOSTIXEL_PERF scheduled=${snapshot.scheduledFrameCount} '
        'emulated=${snapshot.nativeFrameCount} '
        'initUs=${snapshot.nativeInitializationDuration.inMicroseconds} '
        'runAvgUs=${snapshot.nativeFrameAverage.inMicroseconds} '
        'runMaxUs=${snapshot.nativeFrameMaximum.inMicroseconds} '
        'convertAvgUs=${snapshot.nativeConversionAverage.inMicroseconds} '
        'convertMaxUs=${snapshot.nativeConversionMaximum.inMicroseconds} '
        'transferUs=${snapshot.dartTransferTotal.inMicroseconds} '
        'transferMaxUs=${snapshot.dartTransferMaximum.inMicroseconds} '
        'compareUs=${snapshot.dartCompareTotal.inMicroseconds} '
        'compareMaxUs=${snapshot.dartCompareMaximum.inMicroseconds} '
        'decodeUs=${snapshot.imageDecodeTotal.inMicroseconds} '
        'decodeMaxUs=${snapshot.imageDecodeMaximum.inMicroseconds} '
        'saveUs=${snapshot.saveOperationTotal.inMicroseconds} '
        'saveMaxUs=${snapshot.saveOperationMaximum.inMicroseconds} '
        'uiUs=${snapshot.flutterBuildTotal.inMicroseconds} '
        'uiMaxUs=${snapshot.flutterBuildMaximum.inMicroseconds} '
        'rasterUs=${snapshot.flutterRasterTotal.inMicroseconds} '
        'rasterMaxUs=${snapshot.flutterRasterMaximum.inMicroseconds}',
      );
    } catch (error, stackTrace) {
      debugPrint('NOSTIXEL_PERF read error: $error\n$stackTrace');
    }
  }

  void _updateInputState(EmulatorInputButton button, bool pressed) {
    if (!_isLoaded) return;
    if (pressed) {
      _pressedButtons.add(button);
    } else {
      _pressedButtons.remove(button);
    }
    _session?.setKeys(EmulatorInputButton.maskFor(_pressedButtons));
    if (mounted) setState(() {});
  }

  void _releaseAllInput() {
    _pressedButtons.clear();
    if (_isLoaded) _session?.setKeys(0);
  }

  Future<void> _handleMenuAction(PlayerMenuAction action) async {
    switch (action) {
      case PlayerMenuAction.save:
        await _openSaveSlots(SaveSlotPickerMode.save);
      case PlayerMenuAction.load:
        await _openSaveSlots(SaveSlotPickerMode.load);
      case PlayerMenuAction.addCheats:
        await _openSettings(initialCategory: SettingsCategory.misc);
      case PlayerMenuAction.settings:
        await _openSettings();
      case PlayerMenuAction.toggleFastForward:
        _toggleFastForward();
      case PlayerMenuAction.reset:
        await _confirmReset();
      case PlayerMenuAction.close:
        await _closePlayer();
    }
  }

  Future<void> _openSaveSlots(SaveSlotPickerMode mode) async {
    final storage = _storage;
    final identity = _romIdentity;
    final path = _romPath;
    final session = _session;
    if (!_isLoaded ||
        storage == null ||
        identity == null ||
        path == null ||
        session == null) {
      _showMessage('The game is not ready.');
      return;
    }
    try {
      final saves = await storage.loadSaveStates(romIdentity: identity);
      if (!mounted) return;
      final slot = await showSaveSlotPicker(
        context: context,
        romIdentity: identity,
        saves: saves,
        mode: mode,
      );
      if (!mounted || slot == null) return;
      if (mode == SaveSlotPickerMode.save) {
        final timer = _performanceEnabled ? (Stopwatch()..start()) : null;
        try {
          await storage.saveSaveState(
            SaveState(
              romPath: path,
              romIdentity: identity,
              slot: slot,
              stateData: session.saveState(),
              lastSavedAt: DateTime.now(),
            ),
          );
          _showMessage('Saved to Slot $slot');
        } finally {
          timer?.stop();
          if (timer != null) {
            _performanceMetrics.recordSaveOperation(timer.elapsed);
          }
        }
      } else {
        await _loadManualSave(storage, session, identity, slot);
      }
    } catch (error) {
      _showMessage(
        mode == SaveSlotPickerMode.save
            ? 'Could not save state: $error'
            : 'Could not load save states: $error',
      );
    }
  }

  Future<void> _loadManualSave(
    EmulatorPlayerStorage storage,
    EmulatorSession session,
    String identity,
    int slot,
  ) async {
    final timer = _performanceEnabled ? (Stopwatch()..start()) : null;
    try {
      final save = await storage.loadSaveState(
        romIdentity: identity,
        slot: slot,
      );
      if (save == null) {
        _showMessage('Slot $slot is empty');
        return;
      }
      _releaseAllInput();
      if (!session.loadState(save.stateData)) {
        throw StateError(session.lastError ?? 'mGBA rejected the save state');
      }
      _runtimeError = null;
      _setFrameFromSession();
      _showMessage('Loaded Slot $slot');
    } catch (error) {
      _showMessage('Could not load state: $error');
    } finally {
      timer?.stop();
      if (timer != null) {
        _performanceMetrics.recordSaveOperation(timer.elapsed);
      }
    }
  }

  Future<void> _openSettings({
    SettingsCategory initialCategory = SettingsCategory.video,
  }) async {
    final settings = _settings;
    final identity = _romIdentity;
    if (settings == null || identity == null) return;
    var version = 'Unavailable';
    try {
      version = await ref.read(appVersionProvider.future);
    } catch (error) {
      debugPrint('Unable to read app version: $error');
    }
    if (!mounted) return;
    await showPlayerSettingsSheet(
      context: context,
      settings: _settings ?? settings,
      appVersion: version,
      onChanged: _applySettings,
      romIdentity: identity,
      cheats: _cheats,
      onCheatsChanged: _updateCheats,
      initialCategory: initialCategory,
    );
  }

  Future<bool> _applySettings(AppSettings settings) async {
    final previous = _settings;
    if (previous != null &&
        previous.cheatsEnabled != settings.cheatsEnabled &&
        _isLoaded &&
        _session != null &&
        !_session!.replaceCheats(_cheats, enabled: settings.cheatsEnabled)) {
      _showMessage(
        'Could not update cheats: '
        '${_session!.lastError ?? 'mGBA rejected the cheat set'}',
      );
      return false;
    }
    setState(() => _settings = settings);
    _frameLoop.setSpeedMultiplier(
      _fastForward ? settings.fastForwardMultiplier : 1,
    );
    _audio?.updateGain(
      volumePercent: settings.audioVolumePercent,
      muted: settings.audioMuted,
    );
    if (settings.performanceProfile && !_performanceSnapshotTimer.isRunning) {
      _performanceSnapshotTimer.start();
      WidgetsBinding.instance.addTimingsCallback(_recordFrameTimings);
      _session?.setPerformanceStatsEnabled(true);
    } else if (!settings.performanceProfile &&
        !_performanceCaptureEnabled &&
        _performanceSnapshotTimer.isRunning) {
      _performanceSnapshotTimer.stop();
      WidgetsBinding.instance.removeTimingsCallback(_recordFrameTimings);
      _session?.setPerformanceStatsEnabled(false);
    }
    final storage = _storage;
    if (storage == null) return true;
    _settingsSaveQueue = _settingsSaveQueue.then(
      (_) => _saveSettings(storage, settings),
    );
    return true;
  }

  Future<bool> _updateCheats(List<GameCheat> nextCheats) async {
    final session = _session;
    final storage = _storage;
    final identity = _romIdentity;
    final settings = _settings;
    if (!_isLoaded ||
        session == null ||
        storage == null ||
        identity == null ||
        settings == null) {
      _showMessage('The game is not ready to update cheats.');
      return false;
    }
    if (nextCheats.any(
      (cheat) =>
          cheat.romIdentity != identity ||
          cheat.name.trim().isEmpty ||
          cheat.code.trim().isEmpty,
    )) {
      _showMessage('Cheat name and code must be valid for this game.');
      return false;
    }

    final previous = List<GameCheat>.of(_cheats);
    if (!session.replaceCheats(nextCheats, enabled: settings.cheatsEnabled)) {
      _showMessage(
        'Could not apply cheats: '
        '${session.lastError ?? 'mGBA rejected a cheat code'}',
      );
      return false;
    }

    try {
      for (final oldCheat in previous) {
        if (!nextCheats.any((cheat) => cheat.id == oldCheat.id)) {
          await storage.deleteGameCheat(identity, oldCheat.id);
        }
      }
      for (final cheat in nextCheats) {
        final old = _findCheat(previous, cheat.id);
        if (old == null ||
            old.name != cheat.name ||
            old.code != cheat.code ||
            old.enabled != cheat.enabled) {
          await storage.saveGameCheat(cheat);
        }
      }
      _cheats = List.of(nextCheats);
      if (mounted) setState(() {});
      return true;
    } catch (error) {
      session.replaceCheats(previous, enabled: settings.cheatsEnabled);
      _showMessage('Could not save cheats: $error');
      return false;
    }
  }

  GameCheat? _findCheat(List<GameCheat> cheats, String id) {
    for (final cheat in cheats) {
      if (cheat.id == id) return cheat;
    }
    return null;
  }

  Future<void> _saveSettings(
    EmulatorPlayerStorage storage,
    AppSettings settings,
  ) async {
    try {
      await storage.saveSettings(settings);
      if (identical(_settings, settings)) ref.invalidate(settingsProvider);
    } catch (error) {
      _showMessage('Could not save settings: $error');
    }
  }

  void _toggleFastForward() {
    final settings = _settings;
    if (settings == null || !_isLoaded) {
      _showMessage('The game is not ready for fast-forward.');
      return;
    }
    setState(() => _fastForward = !_fastForward);
    _frameLoop.setSpeedMultiplier(
      _fastForward ? settings.fastForwardMultiplier : 1,
    );
    _audio?.setFastForward(_fastForward);
  }

  Future<void> _confirmReset() async {
    if (!_isLoaded || _session == null) {
      _showMessage('The game is not ready.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset game?'),
        content: const Text(
          'The game will restart. Manual saves will not be changed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset game'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    _releaseAllInput();
    if (!_session!.reset()) {
      _showMessage('Could not reset game: ${_session!.lastError}');
      return;
    }
    _runtimeError = null;
    _setFrameFromSession();
    _showMessage('Game reset');
  }

  Future<void> _closePlayer({bool skipAutoSave = false}) async {
    if (_closeInProgress) return;
    _closeInProgress = true;
    try {
      final settings = _settings;
      final session = _session;
      final storage = _storage;
      final identity = _romIdentity;
      final path = _romPath;
      if (!skipAutoSave &&
          settings?.autoSaveOnClose == true &&
          _isLoaded &&
          session != null &&
          storage != null &&
          identity != null &&
          path != null) {
        try {
          await storage.saveResumeState(
            ResumeState(
              romIdentity: identity,
              romPath: path,
              stateData: session.saveState(),
              savedAt: DateTime.now(),
            ),
          );
        } catch (error) {
          if (!mounted) return;
          final closeWithoutSaving = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              title: const Text('Auto-save failed'),
              content: Text('Could not save resume data: $error'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Stay'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Close without saving'),
                ),
              ],
            ),
          );
          if (closeWithoutSaving != true) return;
        }
      }
      await _settingsSaveQueue;
      await _cleanupPlayer();
      if (mounted) context.go('/library');
    } finally {
      _closeInProgress = false;
    }
  }

  Future<void> _cleanupPlayer() async {
    if (_cleanupStarted) return;
    _cleanupStarted = true;
    _frameLoop.setLoaded(false);
    _releaseAllInput();
    try {
      await _audio?.stop();
    } catch (error) {
      debugPrint('Unable to stop emulator audio: $error');
    }
    _session?.dispose();
    await _restoreSystemUi();
  }

  Future<void> _restoreSystemUi() async {
    if (!_didEnterImmersive || _systemUi == null) return;
    _didEnterImmersive = false;
    await _systemUi!.restore();
  }

  Future<void> _pauseAudio() async {
    try {
      await _audio?.pause();
    } catch (error) {
      _audioError = 'Audio pause failed: $error';
      if (mounted) setState(() {});
    }
  }

  Future<void> _resumeAudio() async {
    try {
      await _audio?.resume();
    } catch (error) {
      _audioError = 'Audio resume failed: $error';
      if (mounted) setState(() {});
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_performanceEnabled) {
      WidgetsBinding.instance.removeTimingsCallback(_recordFrameTimings);
    }
    _performanceSnapshotTimer.stop();
    _frameLoop.dispose();
    _releaseAllInput();
    if (!_cleanupStarted) {
      _cleanupStarted = true;
      unawaited(
        _audio?.stop().catchError((Object error) {
          debugPrint('Unable to stop emulator audio: $error');
        }),
      );
      _session?.dispose();
      if (_didEnterImmersive) {
        _didEnterImmersive = false;
        unawaited(
          _systemUi?.restore().catchError((Object error) {
            debugPrint('Unable to restore system UI: $error');
          }),
        );
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings ?? AppSettings.defaults();
    final frame = _frameWidth > 0 && _frameHeight > 0
        ? _gameImage(settings)
        : _loadingScreen();
    final leftControls = EmulatorControls(
      pressedButtons: _pressedButtons,
      onButtonChanged: _updateInputState,
      overlay: true,
      overlayGroup: EmulatorControlGroup.left,
      scale: settings.controlScale,
      opacity: settings.controlOpacity,
    );
    final rightControls = EmulatorControls(
      pressedButtons: _pressedButtons,
      onButtonChanged: _updateInputState,
      overlay: true,
      overlayGroup: EmulatorControlGroup.right,
      scale: settings.controlScale,
      opacity: settings.controlOpacity,
    );
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_closePlayer());
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF080B14),
        body: SafeArea(
          child: EmulatorPlayerLayout(
            frame: frame,
            controls: EmulatorControls(
              pressedButtons: _pressedButtons,
              onButtonChanged: _updateInputState,
              leftHanded: settings.leftHandedControls,
              scale: settings.controlScale,
              opacity: settings.controlOpacity,
            ),
            leftControls: leftControls,
            rightControls: rightControls,
            centerControls: EmulatorControls(
              pressedButtons: _pressedButtons,
              onButtonChanged: _updateInputState,
              overlay: true,
              overlayGroup: EmulatorControlGroup.center,
              scale: settings.controlScale,
              opacity: settings.controlOpacity,
            ),
            settings: settings,
            onMenu: _handleMenuAction,
            fastForwardEnabled: _fastForward,
            preserveAspectRatio:
                settings.videoAspectMode == VideoAspectMode.original,
          ),
        ),
        bottomSheet: _runtimeError == null && _audioError == null
            ? null
            : Material(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(_runtimeError ?? _audioError!),
                ),
              ),
      ),
    );
  }

  Widget _gameImage(AppSettings settings) {
    final image = EmulatorFrameImage(
      pixels: _framePixels,
      width: _frameWidth,
      height: _frameHeight,
      showScanlines: settings.showScanlines,
      pixelFilterMode: settings.pixelFilterMode,
      onDecodeDuration: _performanceEnabled
          ? _performanceMetrics.recordImageDecode
          : null,
    );
    if (settings.videoAspectMode == VideoAspectMode.stretch) {
      return SizedBox.expand(child: image);
    }
    return AspectRatio(aspectRatio: _frameWidth / _frameHeight, child: image);
  }

  Widget _loadingScreen() {
    final romPath = _romPath;
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: _isLoading
            ? const CircularProgressIndicator()
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _gameTitle,
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: AppColors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _runtimeError ??
                        'ROM: ${romPath?.split(Platform.pathSeparator).last ?? 'Unknown'}',
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppColors.gray),
                  ),
                ],
              ),
      ),
    );
  }
}
