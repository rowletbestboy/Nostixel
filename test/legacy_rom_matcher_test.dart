import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/services/storage_service.dart';

void main() {
  test(
    'matches only a unique legacy ROM by content on a worker isolate',
    () async {
      final directory = await Directory.systemTemp.createTemp();
      addTearDown(() => directory.delete(recursive: true));
      final bytes = [1, 2, 3, 4];
      final legacyPath = '${directory.path}${Platform.pathSeparator}legacy.gba';
      await File(legacyPath).writeAsBytes(bytes);
      final hash = sha256.convert(bytes).toString();

      expect(
        await findUniqueLegacyRomPath(
          legacyPaths: [legacyPath],
          contentHash: hash,
        ),
        legacyPath,
      );
      expect(
        await findUniqueLegacyRomPath(
          legacyPaths: [legacyPath, legacyPath],
          contentHash: hash,
        ),
        isNull,
      );
    },
  );
}
