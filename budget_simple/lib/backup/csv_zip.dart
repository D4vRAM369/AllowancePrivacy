import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:budget_simple/backup/data_transfer.dart';
import 'package:cryptography/cryptography.dart';

/// Password-protected ZIP with a single CSV, readable by 7-Zip and WinZip
/// (AES-256, WinZip "AE-2").
///
/// The ZIP standard fixes the key derivation at PBKDF2-HMAC-SHA1 with 1000
/// rounds, far weaker than Argon2id against guessing. That is why complete
/// backups never use this format and its password must not be the backup one.
// ponytail: reads only what it writes (one uncompressed entry). Accepting ZIPs
// repacked by other tools needs inflate with a size limit.
class CsvZip {
  static const entryName = 'movimientos.csv';
  static const _saltSize = 16;
  static const _macSize = 10;
  static const _wrong =
      FormatException('ZIP no válido o contraseña incorrecta.');

  static bool isZip(Uint8List bytes) =>
      bytes.length > 4 &&
      bytes[0] == 0x50 &&
      bytes[1] == 0x4B &&
      bytes[2] == 3 &&
      bytes[3] == 4;

  /// Unzip tools disagree on how to encode other characters in passwords.
  static bool validPassword(String password) =>
      password.length <= 128 && RegExp(r'^[ -~]{12,}$').hasMatch(password);

  static Future<Uint8List> encode(String csv, String password) {
    if (!validPassword(password)) {
      throw ArgumentError('Contraseña no admitida.');
    }
    return Isolate.run(() async {
      final random = Random.secure();
      final salt = Uint8List.fromList(
          List.generate(_saltSize, (_) => random.nextInt(256)));
      final plain = utf8.encode(csv);
      final keys = await _keys(password, salt);
      final data = await _crypt(plain, keys.aes);
      final body = [
        ...salt,
        ...keys.check,
        ...data,
        ...await _mac(data, keys.mac)
      ];
      final name = ascii.encode(entryName);
      final common = _bytes([
        (51, 2), // version needed for AES
        (1, 2), // encrypted
        (99, 2), // method: AES
        (0, 2), (0x21, 2), // fixed 1980 date: the real one would be readable
        (0, 4), // AE-2 leaves the CRC out, it would leak the content
        (body.length, 4), (plain.length, 4),
        (name.length, 2), (_extra.length, 2),
      ]);
      final local = [
        ..._bytes([(0x04034B50, 4)]),
        ...common,
        ...name,
        ..._extra,
        ...body
      ];
      final central = [
        ..._bytes([(0x02014B50, 4), (51, 2)]),
        ...common,
        ..._bytes([(0, 2), (0, 2), (0, 2), (0, 4), (0, 4)]),
        ...name,
        ..._extra,
      ];
      return Uint8List.fromList([
        ...local,
        ...central,
        ..._bytes([
          (0x06054B50, 4),
          (0, 2),
          (0, 2),
          (1, 2),
          (1, 2),
          (central.length, 4),
          (local.length, 4),
          (0, 2),
        ]),
      ]);
    });
  }

  static Future<String> decode(Uint8List file, String password) async {
    if (!isZip(file) || file.length > maxTransferBytes + 1024) throw _wrong;
    if (password.length > 128) throw _wrong;
    return Isolate.run(() async {
      final view = ByteData.sublistView(file);
      const start = 30 + entryName.length + 11;
      if (file.length < start + _saltSize + 2 + _macSize ||
          view.getUint16(6, Endian.little) != 1 ||
          view.getUint16(8, Endian.little) != 99 ||
          view.getUint16(26, Endian.little) != entryName.length ||
          view.getUint16(28, Endian.little) != _extra.length ||
          !_same(file.sublist(30 + entryName.length, start), _extra)) {
        throw _wrong;
      }
      final end = start + view.getUint32(18, Endian.little);
      const dataStart = start + _saltSize + 2;
      if (end > file.length || end - _macSize < dataStart) throw _wrong;
      final keys =
          await _keys(password, file.sublist(start, start + _saltSize));
      final data = file.sublist(dataStart, end - _macSize);
      if (!_same(file.sublist(dataStart - 2, dataStart), keys.check) ||
          !_same(
              file.sublist(end - _macSize, end), await _mac(data, keys.mac))) {
        throw _wrong;
      }
      return utf8.decode(await _crypt(data, keys.aes));
    });
  }

  /// AES extra field: AE-2, vendor "AE", 256 bits, content stored as is.
  static const _extra = [0x01, 0x99, 7, 0, 2, 0, 0x41, 0x45, 3, 0, 0];

  static List<int> _bytes(List<(int, int)> fields) => [
        for (final (value, size) in fields)
          for (var i = 0; i < size; i++) (value >> (8 * i)) & 0xFF,
      ];

  static Future<({SecretKey aes, SecretKey mac, List<int> check})> _keys(
      String password, List<int> salt) async {
    final derived = await (await Pbkdf2(
                macAlgorithm: Hmac.sha1(), iterations: 1000, bits: 66 * 8)
            .deriveKey(
                secretKey: SecretKey(utf8.encode(password)), nonce: salt))
        .extractBytes();
    return (
      aes: SecretKeyData(derived.sublist(0, 32)),
      mac: SecretKeyData(derived.sublist(32, 64)),
      check: derived.sublist(64),
    );
  }

  static Future<List<int>> _mac(List<int> data, SecretKey key) async =>
      (await Hmac.sha1().calculateMac(data, secretKey: key))
          .bytes
          .sublist(0, _macSize);

  /// WinZip counts blocks in little endian, the library in big endian, so each
  /// block is requested with its own ready-made counter.
  static Future<Uint8List> _crypt(List<int> input, SecretKey key) async {
    final ctr = AesCtr.with256bits(macAlgorithm: MacAlgorithm.empty);
    final output = Uint8List(input.length);
    for (var at = 0, block = 1; at < input.length; at += 16, block++) {
      final counter = Uint8List(16);
      ByteData.sublistView(counter).setUint32(0, block, Endian.little);
      final box = await ctr.encrypt(
          input.sublist(at, min(at + 16, input.length)),
          secretKey: key,
          nonce: counter);
      output.setAll(at, box.cipherText);
    }
    return output;
  }

  static bool _same(List<int> a, List<int> b) {
    var diff = a.length ^ b.length;
    for (var i = 0; i < min(a.length, b.length); i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
