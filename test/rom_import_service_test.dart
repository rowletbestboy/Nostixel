import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/services/rom_import_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.example.nostixel/rom_import');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('parses imported ROM result and sends the source path', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'importGba');
          expect(call.arguments, {'sourcePath': '/picked/game.gba'});
          return {
            'romPath': '/private/roms/abc.gba',
            'contentSha256': 'a' * 64,
          };
        });

    final imported = await RomImportService(
      channel: channel,
    ).importGba('/picked/game.gba');

    expect(imported.romPath, '/private/roms/abc.gba');
    expect(imported.contentSha256, 'a' * 64);
  });

  test('parses ordered ZIP entries and cache paths', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'inspectZip');
          expect(call.arguments, {'sourcePath': '/picked/games.zip'});
          return {
            'archiveSha256': 'b' * 64,
            'entries': [
              {
                'index': 0,
                'name': 'first.gba',
                'sizeBytes': 123,
                'cachedRomPath': '/private/roms/first.gba',
              },
              {
                'index': 1,
                'name': 'second.gba',
                'sizeBytes': 456,
                'cachedRomPath': null,
              },
            ],
          };
        });

    final inspection = await RomImportService(
      channel: channel,
    ).inspectZip('/picked/games.zip');

    expect(inspection.archiveSha256, 'b' * 64);
    expect(inspection.entries.map((entry) => entry.index), [0, 1]);
    expect(inspection.entries.first.name, 'first.gba');
    expect(inspection.entries.first.sizeBytes, 123);
    expect(inspection.entries.first.cachedRomPath, '/private/roms/first.gba');
    expect(inspection.entries.last.cachedRomPath, isNull);
  });

  test('maps invalid and unsupported archive errors', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          throw PlatformException(
            code: call.method == 'inspectZip'
                ? 'invalid_archive'
                : 'unsupported_rom',
          );
        });
    final service = RomImportService(channel: channel);

    await expectLater(
      service.inspectZip('/picked/broken.zip'),
      throwsA(
        isA<RomImportException>().having(
          (error) => error.message,
          'message',
          'The ZIP archive is invalid or unreadable.',
        ),
      ),
    );
    await expectLater(
      service.extractZipRom(
        sourcePath: '/picked/encrypted.zip',
        archiveSha256: 'c' * 64,
        entryIndex: 0,
      ),
      throwsA(
        isA<RomImportException>().having(
          (error) => error.message,
          'message',
          'The selected GBA file is encrypted, corrupt, or unsupported.',
        ),
      ),
    );
  });
}
