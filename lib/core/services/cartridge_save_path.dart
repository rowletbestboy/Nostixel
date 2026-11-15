import 'dart:io';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

Future<String> ensureCartridgeSavePath({
  required String saveDirectory,
  required String romIdentity,
}) async {
  await Directory(saveDirectory).create(recursive: true);
  return cartridgeSavePath(
    saveDirectory: saveDirectory,
    romIdentity: romIdentity,
  );
}

String cartridgeSavePath({
  required String saveDirectory,
  required String romIdentity,
}) {
  final normalizedIdentity = p.normalize(romIdentity);
  final identityHash = sha256.convert(utf8.encode(normalizedIdentity));
  return p.join(saveDirectory, '$identityHash.sav');
}
