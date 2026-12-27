import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:budget_simple/backup/csv_zip.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const password = 'clave de prueba 7z';
  // More than 256 blocks, so the little-endian counter carries.
  final csv = 'date,name,amount\n'
      '${List.generate(200, (i) => '2026-10-26T12:00:00Z,Café $i,-1.25\n').join()}';
  late Uint8List zip;
  setUpAll(() async => zip = await CsvZip.encode(csv, password));

  test('round trip, no readable content and rejection of any change', () async {
    expect(CsvZip.isZip(zip), isTrue);
    expect(await CsvZip.decode(zip, password), csv);
    expect(latin1.decode(zip), isNot(contains('2026-10-26')));
    await expectLater(
        CsvZip.decode(zip, 'otra clave distinta'), throwsFormatException);
    for (final at in [58, 74, 90, zip.length ~/ 2]) {
      final bad = Uint8List.fromList(zip)..[at] ^= 1;
      await expectLater(CsvZip.decode(bad, password), throwsFormatException);
    }
    await expectLater(
        CsvZip.decode(zip.sublist(0, 80), password), throwsFormatException);
  });

  test('only portable passwords of at least 12 characters', () {
    expect(CsvZip.validPassword(password), isTrue);
    for (final bad in ['corta', 'contraseña larga', 'x' * 129]) {
      expect(CsvZip.validPassword(bad), isFalse);
    }
  });

  test('opens a file made by 7-Zip itself', () async {
    // 7z a -tzip -mem=AES256 -mx=0 -mtm=off -mtc=off -mta=off
    final file = base64.decode(
        'UEsDBDMAAQBjAAAAIQAAAAAAaQAAAE0AAAAPAAsAbW92aW1pZW50b3MuY3N2AZkH'
        'AAIAQUUDAADfKC0zadrqAa3HKZxygW0pNE69ZnkvTWID7YMsqmGnYE5xadU/eue5'
        'Msvi7kfy3ED2CWkH5zEcdO1s/2s7MsyR2F+2Kd1XWMo/jA+Ez6YO0o5haRg63mAC'
        'GFsa8vOSyn/rCHR4dlHymHhQSwECPwMzAAEAYwAAACEAAAAAAGkAAABNAAAADwAL'
        'AAAAAAAAACCAtIEAAAAAbW92aW1pZW50b3MuY3N2AZkHAAIAQUUDAABQSwUGAAAA'
        'AAEAAQBIAAAAoQAAAAAA');
    expect(await CsvZip.decode(file, password),
        'date,name,amount\n2026-10-26T12:00:00Z,Café,-1.25\n2026-10-27T12:00:00Z,Pan,3\n');
  });

  test('7-Zip opens our files', () async {
    final dir = await Directory.systemTemp.createTemp('csvzip');
    try {
      final file = File('${dir.path}/a.zip')..writeAsBytesSync(zip);
      final ok = await Process.run('7z', ['x', '-so', '-p$password', file.path],
          stdoutEncoding: utf8);
      expect((ok.exitCode, ok.stdout), (0, csv));
      final wrong = await Process.run('7z', ['t', '-pincorrecta', file.path]);
      expect(wrong.exitCode, isNot(0));
    } finally {
      await dir.delete(recursive: true);
    }
  }, skip: Process.runSync('which', ['7z']).exitCode != 0 ? 'needs 7z' : false);
}
