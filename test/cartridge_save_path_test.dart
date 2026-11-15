import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/services/cartridge_save_path.dart';
import 'package:path/path.dart' as p;

void main() {
  test('normalizes ROM paths and isolates each cartridge save', () {
    final normalizedPath = cartridgeSavePath(
      saveDirectory: r'C:\app\saves',
      romIdentity: r'C:\roms\folder\..\game.gba',
    );
    final directPath = cartridgeSavePath(
      saveDirectory: r'C:\app\saves',
      romIdentity: r'C:\roms\game.gba',
    );
    final otherRomPath = cartridgeSavePath(
      saveDirectory: r'C:\app\saves',
      romIdentity: r'D:\roms\game.gba',
    );

    expect(normalizedPath, directPath);
    expect(normalizedPath, startsWith(r'C:\app\saves\'));
    expect(normalizedPath, endsWith('.sav'));
    expect(otherRomPath, isNot(normalizedPath));
  });

  test('creates the save directory before returning a path', () async {
    final temporaryDirectory = await Directory.systemTemp.createTemp();
    addTearDown(() => temporaryDirectory.delete(recursive: true));
    final saveDirectory = p.join(
      temporaryDirectory.path,
      'app-support',
      'cartridge_saves',
    );

    final savePath = await ensureCartridgeSavePath(
      saveDirectory: saveDirectory,
      romIdentity: r'C:\roms\game.gba',
    );

    expect(await Directory(saveDirectory).exists(), isTrue);
    expect(p.dirname(savePath), saveDirectory);
  });
}
