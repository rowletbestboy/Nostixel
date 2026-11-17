import 'dart:typed_data';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/app/app.dart';
import 'package:nostixel/core/models/app_settings.dart';
import 'package:nostixel/core/models/game_cheat.dart';
import 'package:nostixel/core/models/game_entry.dart';
import 'package:nostixel/core/models/resume_state.dart';
import 'package:nostixel/core/models/save_state.dart';
import 'package:nostixel/core/services/emulator_bridge.dart';
import 'package:nostixel/core/services/emulator_session.dart';
import 'package:nostixel/core/services/emulator_player_storage.dart';
import 'package:nostixel/features/emulator/emulator_audio_service.dart';
import 'package:nostixel/features/emulator/emulator_page.dart';
import 'package:nostixel/features/emulator/player_system_ui.dart';

void main() {
  testWidgets('closing during startup disposes late resources', (tester) async {
    final settingsCompleter = Completer<AppSettings>();
    final session = _FakeSession();
    final sessionFactory = _FakeSessionFactory(session);
    final storage = _FakePlayerStorage();
    final systemUi = _FakePlayerSystemUi();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryProvider.overrideWith((ref) async => [_gameEntry()]),
          emulatorSessionFactoryProvider.overrideWith(
            (ref) async => sessionFactory,
          ),
          emulatorPlayerStorageProvider.overrideWith((ref) async => storage),
          settingsProvider.overrideWith((ref) => settingsCompleter.future),
          appVersionProvider.overrideWith((ref) async => '2.4.1'),
          pcmOutputAdapterProvider.overrideWith(
            (ref) => _FakePcmOutputAdapter(),
          ),
          playerSystemUiProvider.overrideWith((ref) => systemUi),
        ],
        child: const NostixelApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alpha'));
    await _pumpFrames(tester);
    expect(find.byType(EmulatorPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await _pumpFrames(tester);
    expect(find.byType(EmulatorPage), findsNothing);

    settingsCompleter.complete(AppSettings.defaults());
    await _pumpFrames(tester);

    expect(sessionFactory.createCount, 0);
    expect(systemUi.enterCount, 0);
    expect(systemUi.restoreCount, 0);
  });

  testWidgets('restores system UI when closing during immersive entry', (
    tester,
  ) async {
    final enterCompleter = Completer<void>();
    final session = _FakeSession();
    final systemUi = _FakePlayerSystemUi(enterCompleter: enterCompleter);
    await _launchPlayer(tester, session, _FakePlayerStorage(), systemUi);

    await tester.binding.handlePopRoute();
    await _pumpFrames(tester);
    enterCompleter.complete();
    await _pumpFrames(tester);

    expect(session.disposed, isTrue);
    expect(systemUi.restoreCount, 2);
    expect(systemUi.isImmersive, isFalse);
  });

  testWidgets('player menu has no app navigation and closes to Library', (
    tester,
  ) async {
    final session = _FakeSession();
    final storage = _FakePlayerStorage();
    final systemUi = _FakePlayerSystemUi();
    await _launchPlayer(tester, session, storage, systemUi);

    expect(find.byType(EmulatorPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    expect(session.initialized, isTrue);
    expect(systemUi.enterCount, 1);

    await tester.tap(find.byTooltip('Player menu'));
    await tester.pumpAndSettle();
    for (final action in [
      'Save',
      'Load',
      'Add cheats',
      'Settings',
      'Fast forward',
      'Reset',
      'Close',
    ]) {
      expect(find.text(action), findsOneWidget);
    }
    await tester.tap(find.text('Close'));
    await _pumpFrames(tester);

    expect(find.byType(EmulatorPage), findsNothing);
    expect(find.text('Alpha'), findsOneWidget);
    expect(systemUi.restoreCount, 1);
    expect(session.disposed, isTrue);
  });

  testWidgets('manual slot picker queries only the active game', (
    tester,
  ) async {
    final session = _FakeSession();
    final storage = _FakePlayerStorage(
      saves: {
        'alpha-identity': [
          _save('alpha-identity', 1, [1]),
        ],
        'beta-identity': [
          _save('beta-identity', 1, [2]),
        ],
      },
    );
    await _launchPlayer(tester, session, storage, _FakePlayerSystemUi());

    await _openMenuAction(tester, 'Load');

    expect(storage.saveQueries, ['alpha-identity']);
    expect(find.text('Slot 1'), findsOneWidget);
    expect(find.text('Slot 2'), findsOneWidget);
    expect(find.text('Slot 3'), findsOneWidget);
    expect(find.textContaining('beta'), findsNothing);
  });

  testWidgets('player settings open without exposing app navigation', (
    tester,
  ) async {
    final session = _FakeSession();
    await _launchPlayer(
      tester,
      session,
      _FakePlayerStorage(),
      _FakePlayerSystemUi(),
    );

    await _openMenuAction(tester, 'Settings');

    expect(find.text('Player settings'), findsOneWidget);
    expect(find.text('Video'), findsWidgets);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    await tester.tap(find.byTooltip('Close settings'));
    await _pumpFrames(tester);
    expect(find.byType(EmulatorPage), findsOneWidget);
  });

  testWidgets('Add cheats opens the active game cheat settings', (
    tester,
  ) async {
    final session = _FakeSession();
    await _launchPlayer(
      tester,
      session,
      _FakePlayerStorage(),
      _FakePlayerSystemUi(),
    );

    await _openMenuAction(tester, 'Add cheats');

    expect(find.text('Game cheats'), findsOneWidget);
    expect(find.text('Add cheat'), findsOneWidget);
    expect(find.text('Misc'), findsOneWidget);
  });

  testWidgets('saving selects a slot and writes it for the active game', (
    tester,
  ) async {
    final session = _FakeSession();
    final storage = _FakePlayerStorage();
    await _launchPlayer(tester, session, storage, _FakePlayerSystemUi());

    await _openMenuAction(tester, 'Save');
    expect(find.text('Save game'), findsOneWidget);
    await tester.tap(find.text('Slot 2'));
    await _pumpFrames(tester);

    expect(storage.savedStates, hasLength(1));
    expect(storage.savedStates.single.romIdentity, 'alpha-identity');
    expect(storage.savedStates.single.slot, 2);
  });

  testWidgets('reset asks for confirmation and preserves manual saves', (
    tester,
  ) async {
    final session = _FakeSession();
    final storage = _FakePlayerStorage(
      saves: {
        'alpha-identity': [
          _save('alpha-identity', 1, [1]),
        ],
      },
    );
    await _launchPlayer(tester, session, storage, _FakePlayerSystemUi());

    await _openMenuAction(tester, 'Reset');
    expect(session.resetCount, 0);
    expect(find.text('Reset game?'), findsOneWidget);
    await tester.tap(find.text('Reset game'));
    await _pumpFrames(tester);

    expect(session.resetCount, 1);
    expect(storage.saves['alpha-identity'], hasLength(1));
  });

  testWidgets('auto-load failure is visible and keeps the new game running', (
    tester,
  ) async {
    final session = _FakeSession(loadStateResult: false)
      ..loadStateError = 'invalid snapshot';
    final storage = _FakePlayerStorage(
      resumeStates: {
        'alpha-identity': _resume('alpha-identity', [1]),
      },
    );
    await _launchPlayer(
      tester,
      session,
      storage,
      _FakePlayerSystemUi(),
      settings: AppSettings.defaults().copyWith(autoLoadOnLaunch: true),
    );
    await tester.pump();

    expect(find.textContaining('Auto-load failed'), findsOneWidget);
    expect(session.initialized, isTrue);
    expect(session.disposed, isFalse);
    expect(session.stepCount, greaterThan(0));
  });

  testWidgets('runtime audio output errors are visible in the player', (
    tester,
  ) async {
    final output = _FakePcmOutputAdapter();
    await _launchPlayer(
      tester,
      _FakeSession(),
      _FakePlayerStorage(),
      _FakePlayerSystemUi(),
      audioOutput: output,
    );

    output.reportError(StateError('PCM stream failed'));
    await tester.pump();

    expect(find.textContaining('PCM stream failed'), findsOneWidget);
  });

  testWidgets('failed auto-save offers Stay or Close without saving', (
    tester,
  ) async {
    final session = _FakeSession();
    final storage = _FakePlayerStorage(
      resumeSaveError: StateError('disk full'),
    );
    final systemUi = _FakePlayerSystemUi();
    await _launchPlayer(
      tester,
      session,
      storage,
      systemUi,
      settings: AppSettings.defaults().copyWith(autoSaveOnClose: true),
    );

    await _openMenuAction(tester, 'Close');
    expect(find.textContaining('disk full'), findsOneWidget);
    expect(find.text('Stay'), findsOneWidget);
    expect(find.text('Close without saving'), findsOneWidget);
    expect(storage.resumeSaveCount, 1);

    await tester.tap(find.text('Stay'));
    await _pumpFrames(tester);
    expect(find.byType(EmulatorPage), findsOneWidget);

    await _openMenuAction(tester, 'Close');
    await tester.tap(find.text('Close without saving'));
    await _pumpFrames(tester);
    expect(find.byType(EmulatorPage), findsNothing);
    expect(storage.resumeSaveCount, 2);
    expect(systemUi.restoreCount, 1);
  });

  testWidgets('system Back closes the player and restores system bars', (
    tester,
  ) async {
    final session = _FakeSession();
    final systemUi = _FakePlayerSystemUi();
    await _launchPlayer(tester, session, _FakePlayerStorage(), systemUi);

    await tester.binding.handlePopRoute();
    await _pumpFrames(tester);

    expect(find.byType(EmulatorPage), findsNothing);
    expect(find.text('Alpha'), findsOneWidget);
    expect(systemUi.restoreCount, 1);
    expect(session.disposed, isTrue);
  });

  testWidgets('player settings persist back to app Settings', (tester) async {
    final session = _FakeSession();
    final storage = _FakePlayerStorage();
    await _launchPlayer(tester, session, storage, _FakePlayerSystemUi());

    await _openMenuAction(tester, 'Settings');
    await tester.tap(find.text('Video').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Misc').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto-save on close'));
    await _pumpFrames(tester);
    await tester.tap(find.byTooltip('Close settings'));
    await _pumpFrames(tester);
    await _openMenuAction(tester, 'Close');
    await _pumpFrames(tester);

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Misc').last);
    await tester.pumpAndSettle();

    expect(storage.persistedSettings?.autoSaveOnClose, isTrue);
    expect(
      tester
          .widget<SwitchListTile>(
            find.ancestor(
              of: find.text('Auto-save on close'),
              matching: find.byType(SwitchListTile),
            ),
          )
          .value,
      isTrue,
    );
  });

  testWidgets('cheat edits apply before persistence and reject invalid codes', (
    tester,
  ) async {
    final session = _FakeSession();
    final storage = _FakePlayerStorage();
    await _launchPlayer(
      tester,
      session,
      storage,
      _FakePlayerSystemUi(),
      settings: AppSettings.defaults().copyWith(cheatsEnabled: true),
    );
    await _openMiscPlayerSettings(tester);

    await _tapVisible(tester, find.text('Add cheat'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('cheat-name-input')),
      'Valid cheat',
    );
    await tester.enterText(
      find.byKey(const ValueKey('cheat-code-input')),
      '00000001 00000001',
    );
    await tester.tap(find.text('Save cheat'));
    await tester.pumpAndSettle();

    expect(storage.cheats, hasLength(1));
    expect(session.activeCheats, hasLength(1));
    expect(session.activeCheats.single.name, 'Valid cheat');
    expect(session.cheatMasterEnabled, isTrue);

    await _tapVisible(tester, find.text('Add cheat'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('cheat-name-input')),
      'Invalid cheat',
    );
    await tester.enterText(
      find.byKey(const ValueKey('cheat-code-input')),
      'invalid code',
    );
    await tester.tap(find.text('Save cheat'));
    await tester.pumpAndSettle();

    expect(find.textContaining('mGBA rejected cheat code'), findsOneWidget);
    expect(storage.cheats, hasLength(1));
    expect(session.activeCheats, hasLength(1));
    expect(session.activeCheats.single.name, 'Valid cheat');
  });

  testWidgets('master cheat switch preserves entries and isolates ROMs', (
    tester,
  ) async {
    const alphaCheat = GameCheat(
      id: 'alpha-cheat',
      romIdentity: 'alpha-identity',
      name: 'Alpha only',
      code: '00000001 00000001',
      enabled: true,
    );
    final session = _FakeSession();
    final storage = _FakePlayerStorage(storedCheats: [alphaCheat]);
    final beta = GameEntry(
      id: 'beta',
      title: 'Beta',
      developer: 'Unknown',
      fileName: 'beta.gba',
      romPath: '/games/beta.gba',
      romIdentity: 'beta-identity',
      lastPlayed: DateTime.utc(2025, 1, 2),
      playTimeMinutes: 0,
      favorite: false,
      coverAccent: 0xFF8B5CF6,
    );
    await _launchPlayer(
      tester,
      session,
      storage,
      _FakePlayerSystemUi(),
      games: [_gameEntry(), beta],
      settings: AppSettings.defaults().copyWith(cheatsEnabled: true),
    );

    expect(session.activeCheats.map((cheat) => cheat.romIdentity), [
      'alpha-identity',
    ]);
    await _openMiscPlayerSettings(tester);
    await tester.tap(find.text('Enable cheats'));
    await _pumpFrames(tester);
    expect(session.cheatMasterEnabled, isFalse);
    expect(storage.cheats, [alphaCheat]);
    await tester.tap(find.text('Enable cheats'));
    await _pumpFrames(tester);
    expect(session.cheatMasterEnabled, isTrue);
    expect(storage.cheats, [alphaCheat]);
    await tester.tap(find.byTooltip('Close settings'));
    await _pumpFrames(tester);
    await _openMenuAction(tester, 'Close');
    await _pumpFrames(tester);

    await tester.tap(find.text('Beta'));
    await _pumpFrames(tester);
    expect(storage.cheatQueries, ['alpha-identity', 'beta-identity']);
    expect(session.activeCheats, isEmpty);
  });

  testWidgets('cheats can be toggled, renamed, and deleted', (tester) async {
    const cheat = GameCheat(
      id: 'alpha-cheat',
      romIdentity: 'alpha-identity',
      name: 'Original name',
      code: '00000001 00000001',
      enabled: true,
    );
    final session = _FakeSession();
    final storage = _FakePlayerStorage(storedCheats: [cheat]);
    await _launchPlayer(
      tester,
      session,
      storage,
      _FakePlayerSystemUi(),
      settings: AppSettings.defaults().copyWith(cheatsEnabled: true),
    );
    await _openMiscPlayerSettings(tester);

    await _tapVisible(
      tester,
      find.byKey(const ValueKey('cheat-enabled-alpha-cheat')),
    );
    await _pumpFrames(tester);
    expect(storage.cheats.single.enabled, isFalse);
    expect(session.activeCheats.single.enabled, isFalse);

    await _tapVisible(tester, find.byTooltip('Edit Original name'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('cheat-name-input')),
      'Renamed cheat',
    );
    await tester.tap(find.text('Save cheat'));
    await tester.pumpAndSettle();
    expect(storage.cheats.single.name, 'Renamed cheat');

    await _tapVisible(tester, find.byTooltip('Delete Renamed cheat'));
    await _pumpFrames(tester);
    expect(storage.cheats, isEmpty);
    expect(session.activeCheats, isEmpty);
  });
}

Future<void> _launchPlayer(
  WidgetTester tester,
  _FakeSession session,
  _FakePlayerStorage storage,
  _FakePlayerSystemUi systemUi, {
  AppSettings? settings,
  List<GameEntry>? games,
  PcmOutputAdapter? audioOutput,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        libraryProvider.overrideWith((ref) async => games ?? [_gameEntry()]),
        emulatorSessionFactoryProvider.overrideWith(
          (ref) async => _FakeSessionFactory(session),
        ),
        emulatorPlayerStorageProvider.overrideWith((ref) async => storage),
        settingsProvider.overrideWith((ref) async {
          return storage.persistedSettings ??
              settings ??
              AppSettings.defaults();
        }),
        appVersionProvider.overrideWith((ref) async => '2.4.1'),
        pcmOutputAdapterProvider.overrideWith(
          (ref) => audioOutput ?? _FakePcmOutputAdapter(),
        ),
        playerSystemUiProvider.overrideWith((ref) => systemUi),
      ],
      child: const NostixelApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Alpha'));
  await _pumpFrames(tester);
}

Future<void> _openMiscPlayerSettings(WidgetTester tester) async {
  await _openMenuAction(tester, 'Settings');
  await tester.tap(find.text('Video').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Misc').last);
  await tester.pumpAndSettle();
}

GameEntry _gameEntry() => GameEntry(
  id: 'alpha',
  title: 'Alpha',
  developer: 'Unknown',
  fileName: 'alpha.gba',
  romPath: '/games/alpha.gba',
  romIdentity: 'alpha-identity',
  lastPlayed: DateTime.utc(2025, 1, 1),
  playTimeMinutes: 0,
  favorite: false,
  coverAccent: 0xFF8B5CF6,
);

Future<void> _openMenuAction(WidgetTester tester, String action) async {
  await tester.tap(find.byTooltip('Player menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(action));
  await _pumpFrames(tester);
}

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

SaveState _save(String identity, int slot, List<int> data) => SaveState(
  romIdentity: identity,
  romPath: '/games/$identity.gba',
  slot: slot,
  stateData: Uint8List.fromList(data),
  lastSavedAt: DateTime.utc(2025, 1, slot),
);

ResumeState _resume(String identity, List<int> data) => ResumeState(
  romIdentity: identity,
  romPath: '/games/$identity.gba',
  stateData: Uint8List.fromList(data),
  savedAt: DateTime.utc(2025, 1, 1),
);

class _FakeSessionFactory implements EmulatorSessionFactory {
  _FakeSessionFactory(this.session);

  final _FakeSession session;
  int createCount = 0;

  @override
  EmulatorSession create() {
    createCount++;
    return session;
  }
}

class _FakeSession implements EmulatorSession {
  _FakeSession({this.loadStateResult = true});

  final bool loadStateResult;
  String? loadStateError;
  bool initialized = false;
  bool disposed = false;
  int stepCount = 0;
  int resetCount = 0;
  List<GameCheat> activeCheats = [];
  bool cheatMasterEnabled = false;
  String? _lastError;

  @override
  int get frameWidth => 3;

  @override
  int get frameHeight => 2;

  @override
  Uint8List get frameBytes => Uint8List(24);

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
  bool initialize(String romPath, String savePath) {
    initialized = true;
    return true;
  }

  @override
  bool step() {
    stepCount++;
    return true;
  }

  @override
  void setKeys(int keys) {}

  @override
  Uint8List saveState() => Uint8List.fromList([1, 2]);

  @override
  bool loadState(Uint8List stateData) {
    if (!loadStateResult) {
      _lastError = loadStateError;
      return false;
    }
    return true;
  }

  @override
  bool reset() {
    resetCount++;
    return true;
  }

  @override
  AudioSampleChunk readAudioSamples(int maxFrames) =>
      AudioSampleChunk(sampleRate: 32768, channels: 2, samples: Int16List(0));

  @override
  bool replaceCheats(List<GameCheat> cheats, {required bool enabled}) {
    if (cheats.any((cheat) => cheat.code == 'invalid code')) {
      _lastError = 'mGBA rejected cheat code';
      return false;
    }
    activeCheats = List.of(cheats);
    cheatMasterEnabled = enabled;
    _lastError = null;
    return true;
  }

  @override
  void dispose() => disposed = true;
}

class _FakePlayerStorage implements EmulatorPlayerStorage {
  _FakePlayerStorage({
    this.saves = const {},
    this.resumeStates = const {},
    this.resumeSaveError,
    List<GameCheat> storedCheats = const [],
  }) : cheats = List.of(storedCheats);

  final Map<String, List<SaveState>> saves;
  final Map<String, ResumeState> resumeStates;
  final Object? resumeSaveError;
  final List<String?> saveQueries = [];
  final List<SaveState> savedStates = [];
  final List<GameCheat> cheats;
  final List<String> cheatQueries = [];
  int resumeSaveCount = 0;
  AppSettings? persistedSettings;

  @override
  Future<void> saveSettings(AppSettings settings) async {
    persistedSettings = settings;
  }

  @override
  Future<List<GameCheat>> loadGameCheats(String romIdentity) async {
    cheatQueries.add(romIdentity);
    return cheats.where((cheat) => cheat.romIdentity == romIdentity).toList();
  }

  @override
  Future<void> saveGameCheat(GameCheat cheat) async {
    cheats.removeWhere(
      (saved) => saved.romIdentity == cheat.romIdentity && saved.id == cheat.id,
    );
    cheats.add(cheat);
  }

  @override
  Future<void> deleteGameCheat(String romIdentity, String id) async {
    cheats.removeWhere(
      (cheat) => cheat.romIdentity == romIdentity && cheat.id == id,
    );
  }

  @override
  Future<String> cartridgeSaveFilePathForIdentity(String romIdentity) async =>
      '/saves/$romIdentity.sav';

  @override
  Future<List<SaveState>> loadSaveStates({String? romIdentity}) async {
    saveQueries.add(romIdentity);
    return saves[romIdentity] ?? [];
  }

  @override
  Future<SaveState?> loadSaveState({
    required String romIdentity,
    required int slot,
  }) async {
    for (final save in saves[romIdentity] ?? <SaveState>[]) {
      if (save.slot == slot) return save;
    }
    return null;
  }

  @override
  Future<void> saveSaveState(SaveState save) async {
    savedStates.add(save);
  }

  @override
  Future<ResumeState?> loadResumeState(String romIdentity) async =>
      resumeStates[romIdentity];

  @override
  Future<void> saveResumeState(ResumeState state) async {
    resumeSaveCount++;
    if (resumeSaveError != null) throw resumeSaveError!;
  }
}

class _FakePlayerSystemUi implements PlayerSystemUi {
  _FakePlayerSystemUi({this.enterCompleter});

  final Completer<void>? enterCompleter;
  int enterCount = 0;
  int restoreCount = 0;
  bool isImmersive = false;

  @override
  Future<void> enterImmersive() async {
    enterCount++;
    await enterCompleter?.future;
    isImmersive = true;
  }

  @override
  Future<void> restore() async {
    restoreCount++;
    isImmersive = false;
  }
}

class _FakePcmOutputAdapter implements PcmOutputAdapter {
  void Function(Object error)? _onError;

  @override
  Future<void> start({
    required int sampleRate,
    required int channels,
    required Future<void> Function() onFeed,
    required void Function(Object error) onError,
  }) async {
    _onError = onError;
  }

  void reportError(Object error) => _onError?.call(error);

  @override
  Future<void> feed(Int16List samples) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> stop() async {}
}
