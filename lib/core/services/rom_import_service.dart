import 'package:flutter/services.dart';

class ImportedRomFile {
  const ImportedRomFile({required this.romPath, required this.contentSha256});

  final String romPath;
  final String contentSha256;

  factory ImportedRomFile.fromMap(Map<String, Object?> value) {
    final romPath = value['romPath'];
    final contentSha256 = value['contentSha256'];
    if (romPath is! String || romPath.isEmpty || contentSha256 is! String) {
      throw const FormatException('The ROM import result is incomplete.');
    }
    return ImportedRomFile(romPath: romPath, contentSha256: contentSha256);
  }
}

class ZipRomEntry {
  const ZipRomEntry({
    required this.index,
    required this.name,
    required this.sizeBytes,
    this.cachedRomPath,
  });

  final int index;
  final String name;
  final int sizeBytes;
  final String? cachedRomPath;

  factory ZipRomEntry.fromMap(Map<String, Object?> value) {
    final index = value['index'];
    final name = value['name'];
    final sizeBytes = value['sizeBytes'];
    final cachedRomPath = value['cachedRomPath'];
    if (index is! int ||
        name is! String ||
        sizeBytes is! int ||
        (cachedRomPath != null && cachedRomPath is! String)) {
      throw const FormatException('A ZIP entry result is invalid.');
    }
    return ZipRomEntry(
      index: index,
      name: name,
      sizeBytes: sizeBytes,
      cachedRomPath: cachedRomPath as String?,
    );
  }
}

class ZipInspection {
  const ZipInspection({required this.archiveSha256, required this.entries});

  final String archiveSha256;
  final List<ZipRomEntry> entries;

  factory ZipInspection.fromMap(Map<String, Object?> value) {
    final archiveSha256 = value['archiveSha256'];
    final entries = value['entries'];
    if (archiveSha256 is! String || entries is! List<Object?>) {
      throw const FormatException('The ZIP inspection result is invalid.');
    }
    return ZipInspection(
      archiveSha256: archiveSha256,
      entries: entries
          .map((entry) {
            if (entry is! Map<Object?, Object?>) {
              throw const FormatException('A ZIP entry result is invalid.');
            }
            return ZipRomEntry.fromMap(Map<String, Object?>.from(entry));
          })
          .toList(growable: false),
    );
  }
}

class RomImportException implements Exception {
  const RomImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

class RomImportService {
  RomImportService({this.channel = const MethodChannel(_channelName)});

  static const _channelName = 'com.example.nostixel/rom_import';

  final MethodChannel channel;

  Future<ImportedRomFile> importGba(String sourcePath) async {
    final result = await _invokeMap('importGba', {'sourcePath': sourcePath});
    return ImportedRomFile.fromMap(result);
  }

  Future<ZipInspection> inspectZip(String sourcePath) async {
    final result = await _invokeMap('inspectZip', {'sourcePath': sourcePath});
    return ZipInspection.fromMap(result);
  }

  Future<ImportedRomFile> extractZipRom({
    required String sourcePath,
    required String archiveSha256,
    required int entryIndex,
  }) async {
    final result = await _invokeMap('extractZipRom', {
      'sourcePath': sourcePath,
      'archiveSha256': archiveSha256,
      'entryIndex': entryIndex,
    });
    return ImportedRomFile.fromMap(result);
  }

  Future<Map<String, Object?>> _invokeMap(
    String method,
    Map<String, Object?> arguments,
  ) async {
    try {
      final result = await channel.invokeMapMethod<String, Object?>(
        method,
        arguments,
      );
      if (result == null) {
        throw const FormatException('The ROM import result is missing.');
      }
      return result;
    } on PlatformException catch (error) {
      throw RomImportException(_messageFor(error));
    }
  }

  String _messageFor(PlatformException error) {
    switch (error.code) {
      case 'invalid_archive':
        return 'The ZIP archive is invalid or unreadable.';
      case 'unsupported_rom':
        return 'The selected GBA file is encrypted, corrupt, or unsupported.';
      case 'invalid_rom':
        return 'The GBA file could not be imported.';
      default:
        return error.message ?? 'The ROM could not be imported.';
    }
  }
}
