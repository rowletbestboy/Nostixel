import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/models/emulator_input.dart';
import '../../core/models/save_state.dart';
import '../../core/services/emulator_bridge.dart';
import 'emulator_launch_request.dart';
import 'emulator_controls.dart';
import 'emulator_frame_loop.dart';
import 'emulator_frame_image.dart';
import 'emulator_performance_metrics.dart';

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

  EmulatorBridge? _bridge;
  ffi.Pointer<ffi.Void>? _context;
  late final EmulatorFrameLoop _frameLoop;
  final EmulatorPerformanceMetrics _performanceMetrics =
      EmulatorPerformanceMetrics();
  final Stopwatch _performanceSnapshotTimer = Stopwatch();
  Uint8List _framePixels = Uint8List(0);
  Uint8List _lastRenderedPixels = Uint8List(0);
  int _frameWidth = 0;
  int _frameHeight = 0;
  int _selectedSaveSlot = 1;
  final Set<EmulatorInputButton> _pressedButtons = <EmulatorInputButton>{};
  bool _isLoaded = false;
  bool _isLoadingRom = false;
  bool _isAppResumed = true;
  String? _runtimeError;
  String? _loadedRomPath;
  String? _loadedRomIdentity;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    _isAppResumed =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;
    _frameLoop = EmulatorFrameLoop(onFrame: _stepAndUpdateFrame);
    _frameLoop.setResumed(_isAppResumed);
    if (_performanceCaptureEnabled) {
      _performanceSnapshotTimer.start();
      WidgetsBinding.instance.addTimingsCallback(_recordFrameTimings);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_isAppResumed == resumed) {
      return;
    }

    _isAppResumed = resumed;
    _frameLoop.setResumed(resumed);
    if (!resumed) {
      _releaseAllInput();
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_performanceCaptureEnabled) {
      WidgetsBinding.instance.removeTimingsCallback(_recordFrameTimings);
    }
    _performanceSnapshotTimer.stop();
    _frameLoop.dispose();
    _releaseAllInput();
    if (_context != null && _bridge != null) {
      _bridge!.destroyContext(_context!);
      _context = null;
    }
    super.dispose();
  }

  void _stepAndUpdateFrame() {
    if (_performanceCaptureEnabled) {
      _performanceMetrics.recordScheduledFrame();
    }

    if (!mounted || !_isLoaded || _bridge == null || _context == null) {
      return;
    }

    if (!_bridge!.step(_context!)) {
      _runtimeError =
          _bridge!.lastError(_context!) ?? 'Emulation stopped unexpectedly';
      _releaseAllInput();
      _isLoaded = false;
      _frameLoop.setLoaded(false);
      if (mounted) {
        setState(() {});
      }
      return;
    }

    final transferTimer = _performanceCaptureEnabled
        ? (Stopwatch()..start())
        : null;
    final width = _bridge!.frameWidth(_context!);
    final height = _bridge!.frameHeight(_context!);
    final pixels = _bridge!.frameBytes(_context!);
    transferTimer?.stop();
    if (width <= 0 || height <= 0 || pixels.isEmpty) {
      if (_performanceCaptureEnabled) {
        _performanceMetrics.recordDartFrame(
          transfer: transferTimer!.elapsed,
          compare: Duration.zero,
        );
        _recordPerformanceSnapshotIfDue();
      }
      return;
    }

    final compareTimer = _performanceCaptureEnabled
        ? (Stopwatch()..start())
        : null;
    final shouldUpdate = _shouldUpdateFrame(width, height, pixels);
    compareTimer?.stop();
    if (_performanceCaptureEnabled) {
      _performanceMetrics.recordDartFrame(
        transfer: transferTimer!.elapsed,
        compare: compareTimer!.elapsed,
      );
    }

    if (shouldUpdate) {
      setState(() {
        _frameWidth = width;
        _frameHeight = height;
        _framePixels = pixels;
        _lastRenderedPixels = pixels;
      });
    }

    _recordPerformanceSnapshotIfDue();
  }

  void _recordFrameTimings(List<FrameTiming> timings) {
    _performanceMetrics.recordFrameTimings(timings);
  }

  void _recordPerformanceSnapshotIfDue() {
    if (!_performanceCaptureEnabled ||
        _performanceSnapshotTimer.elapsed < const Duration(seconds: 1)) {
      return;
    }

    _performanceSnapshotTimer.reset();
    try {
      _performanceMetrics.recordNativeStats(
        _bridge!.readPerformanceStats(_context!),
      );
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

  Future<void> _loadRom(String romPath, String romIdentity) async {
    if (_bridge == null || _context == null || _isLoadingRom) {
      return;
    }

    _isLoadingRom = true;
    _runtimeError = null;
    if (mounted) {
      setState(() {});
    }

    try {
      final storage = await ref.read(storageServiceProvider.future);
      final savePath = await storage.cartridgeSaveFilePathForIdentity(
        romIdentity,
      );
      if (!mounted) {
        return;
      }

      _frameLoop.setLoaded(false);
      _releaseAllInput();
      _isLoaded = _bridge!.initialize(_context!, romPath, savePath);
      if (!_isLoaded) {
        _loadedRomPath = null;
        _loadedRomIdentity = null;
        _runtimeError =
            _bridge!.lastError(_context!) ?? 'Unable to load selected ROM';
      } else {
        _loadedRomPath = romPath;
        _loadedRomIdentity = romIdentity;
        _frameWidth = _bridge!.frameWidth(_context!);
        _frameHeight = _bridge!.frameHeight(_context!);
        _framePixels = _bridge!.frameBytes(_context!);
        _lastRenderedPixels = _framePixels;
        _frameLoop.setLoaded(true);
      }
    } catch (error) {
      _runtimeError = 'Unable to prepare cartridge save: $error';
    } finally {
      _isLoadingRom = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  void _releaseAllInput() {
    _pressedButtons.clear();
    if (_isLoaded && _bridge != null && _context != null) {
      _bridge!.setKeys(_context!, 0);
    }
  }

  bool _shouldUpdateFrame(int width, int height, Uint8List pixels) {
    if (_frameWidth != width || _frameHeight != height) {
      return true;
    }
    if (_framePixels.length != pixels.length) {
      return true;
    }
    if (_lastRenderedPixels.length != pixels.length) {
      return true;
    }
    for (var i = 0; i < pixels.length; i++) {
      if (_lastRenderedPixels[i] != pixels[i]) {
        return true;
      }
    }
    return false;
  }

  void _updateInputState(EmulatorInputButton button, bool pressed) {
    if (!_isLoaded) {
      return;
    }

    if (pressed) {
      _pressedButtons.add(button);
    } else {
      _pressedButtons.remove(button);
    }

    if (_bridge != null && _context != null) {
      _bridge!.setKeys(_context!, EmulatorInputButton.maskFor(_pressedButtons));
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _saveCurrentState() async {
    if (!_isLoaded ||
        _bridge == null ||
        _context == null ||
        _loadedRomPath == null) {
      return;
    }

    final operationTimer = _performanceCaptureEnabled
        ? (Stopwatch()..start())
        : null;
    try {
      final stateData = _bridge!.saveState(_context!);
      final storage = await ref.read(storageServiceProvider.future);
      await storage.saveSaveState(
        SaveState(
          romPath: _loadedRomPath!,
          romIdentity: _loadedRomIdentity!,
          slot: _selectedSaveSlot,
          stateData: stateData,
          lastSavedAt: DateTime.now(),
        ),
      );
      _showMessage(
        'Saved to Slot ${_selectedSaveSlot.toString().padLeft(2, '0')}',
      );
    } catch (error) {
      _showMessage('Could not save state: $error');
    } finally {
      operationTimer?.stop();
      if (operationTimer != null) {
        _performanceMetrics.recordSaveOperation(operationTimer.elapsed);
      }
    }
  }

  Future<void> _restoreCurrentState() async {
    if (!_isLoaded ||
        _bridge == null ||
        _context == null ||
        _loadedRomPath == null) {
      return;
    }

    final operationTimer = _performanceCaptureEnabled
        ? (Stopwatch()..start())
        : null;
    try {
      final storage = await ref.read(storageServiceProvider.future);
      final save = await storage.loadSaveState(
        romIdentity: _loadedRomIdentity!,
        slot: _selectedSaveSlot,
      );
      if (save == null) {
        _showMessage(
          'Slot ${_selectedSaveSlot.toString().padLeft(2, '0')} is empty',
        );
        return;
      }

      _frameLoop.setLoaded(false);
      _releaseAllInput();
      if (!_bridge!.loadState(_context!, save.stateData)) {
        _runtimeError =
            _bridge!.lastError(_context!) ?? 'mGBA rejected the save state';
        _isLoaded = false;
        _frameLoop.setLoaded(false);
        _showMessage('Could not restore state: $_runtimeError');
        if (mounted) {
          setState(() {});
        }
        return;
      }

      _runtimeError = null;
      _frameWidth = _bridge!.frameWidth(_context!);
      _frameHeight = _bridge!.frameHeight(_context!);
      _framePixels = _bridge!.frameBytes(_context!);
      _lastRenderedPixels = _framePixels;
      _isLoaded = true;
      _frameLoop.setLoaded(true);
      if (mounted) {
        setState(() {});
      }
      _showMessage(
        'Restored Slot ${_selectedSaveSlot.toString().padLeft(2, '0')}',
      );
    } catch (error) {
      if (_isLoaded) {
        _frameLoop.setLoaded(true);
      }
      _showMessage('Could not restore state: $error');
    } finally {
      operationTimer?.stop();
      if (operationTimer != null) {
        _performanceMetrics.recordSaveOperation(operationTimer.elapsed);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final bridgeAsync = ref.watch(emulatorBridgeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Emulator')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: bridgeAsync.when(
            data: (bridge) {
              _bridge ??= bridge;
              if (_context == null) {
                _context = bridge.createContext();
                if (_performanceCaptureEnabled) {
                  bridge.setPerformanceStatsEnabled(_context!, true);
                }
              }

              final storageAsync = ref.watch(storageServiceProvider);
              final romPath = storageAsync.maybeWhen(
                data: (storage) =>
                    widget.romPath ??
                    storage.loadSelectedRomPath() ??
                    'pokemon_ruby.gba',
                orElse: () => 'pokemon_ruby.gba',
              );
              final romIdentity = storageAsync.maybeWhen(
                data: (storage) =>
                    widget.romIdentity ??
                    storage.loadSelectedRomIdentity() ??
                    romPath,
                orElse: () => widget.romIdentity ?? romPath,
              );
              final launchTitle =
                  widget.gameTitle ??
                  widget.launchRequest?.title ??
                  'Pokémon Ruby';
              if ((widget.launchRequest != null || widget.romPath != null) &&
                  !_isLoaded &&
                  !_isLoadingRom) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _loadRom(romPath, romIdentity);
                });
              }

              final nativeStatus = bridge.version >= 1
                  ? 'Native library ready (v${bridge.version})'
                  : 'Bridge disconnected';
              final runtimeStatus =
                  _runtimeError ??
                  (_isLoaded
                      ? _isAppResumed
                            ? 'Running · mGBA'
                            : 'Paused while app is inactive'
                      : nativeStatus);
              final statusColor = _runtimeError != null
                  ? Theme.of(context).colorScheme.error
                  : _isLoaded
                  ? AppColors.teal
                  : AppColors.gray;

              final screen = _frameWidth > 0 && _frameHeight > 0
                  ? AspectRatio(
                      aspectRatio: _frameWidth / _frameHeight,
                      child: EmulatorFrameImage(
                        pixels: _framePixels,
                        width: _frameWidth,
                        height: _frameHeight,
                        onDecodeDuration: _performanceCaptureEnabled
                            ? _performanceMetrics.recordImageDecode
                            : null,
                      ),
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(launchTitle, style: AppTypography.headline),
                          const SizedBox(height: 8),
                          Text(
                            nativeStatus,
                            style: AppTypography.body.copyWith(
                              color: AppColors.gray,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'ROM: ${romPath.split(Platform.pathSeparator).last}',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.teal,
                            ),
                          ),
                        ],
                      ),
                    );

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1F1B31), Color(0xFF0F172A)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      border: Border.all(
                        color: AppColors.violet.withValues(alpha: 0.44),
                      ),
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              color: const Color(0xFF0B1020),
                              border: Border.all(
                                color: AppColors.gray.withValues(alpha: 0.4),
                              ),
                            ),
                            child: screen,
                          ),
                        ),
                        const SizedBox(height: 12),
                        EmulatorControls(
                          pressedButtons: _pressedButtons,
                          onButtonChanged: _updateInputState,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _isLoadingRom
                            ? null
                            : () => _loadRom(romPath, romIdentity),
                        icon: Icon(
                          _isLoadingRom
                              ? Icons.hourglass_top_rounded
                              : _isLoaded
                              ? Icons.restart_alt_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        label: Text(
                          _isLoadingRom
                              ? 'Preparing ROM…'
                              : _isLoaded
                              ? 'Restart ROM'
                              : 'Load ROM',
                        ),
                      ),
                      Semantics(
                        label: 'Save slot',
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                value: _selectedSaveSlot,
                                items: List.generate(SaveState.slotCount, (
                                  index,
                                ) {
                                  final slot = index + 1;
                                  return DropdownMenuItem(
                                    value: slot,
                                    child: Text(
                                      'Slot ${slot.toString().padLeft(2, '0')}',
                                    ),
                                  );
                                }),
                                onChanged: (slot) {
                                  if (slot != null) {
                                    setState(() => _selectedSaveSlot = slot);
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isLoaded ? _saveCurrentState : null,
                        icon: const Icon(Icons.save_rounded),
                        label: const Text('Save slot'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isLoaded ? _restoreCurrentState : null,
                        icon: const Icon(Icons.restore_rounded),
                        label: const Text('Restore slot'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    runtimeStatus,
                    style: AppTypography.body.copyWith(color: statusColor),
                  ),
                ],
              );
            },
            error: (error, stackTrace) =>
                Center(child: Text('Native bridge unavailable: $error')),
            loading: () => const Center(child: CircularProgressIndicator()),
          ),
        ),
      ),
    );
  }
}
