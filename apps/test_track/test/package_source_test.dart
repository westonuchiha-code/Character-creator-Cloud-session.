// The tracks' files read straight out of the installed package (a zip
// file), as on Android: every byte as it went in, packed or not, from a
// worker too; anything else said plainly.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/package_source.dart';
import 'package:test_track/src/exports/world_source.dart';

/// A zip file as Android's tools make them: [files] by name, those ending
/// in .png unpacked, their data lying on four bytes.
Uint8List _package(Map<String, Uint8List> files, {String comment = ''}) {
  final out = BytesBuilder(), list = BytesBuilder();
  Uint8List le(List<(int, int)> parts) {
    final b = BytesBuilder();
    for (final (v, n) in parts) {
      for (var i = 0; i < n; i++) {
        b.addByte((v >> (8 * i)) & 255);
      }
    }
    return b.takeBytes();
  }

  for (final e in files.entries) {
    final stored = e.key.endsWith('.png');
    final data = stored ? e.value : ZLibCodec(raw: true).encode(e.value);
    final name = utf8.encode(e.key);
    final at = out.length;
    final pad = (4 - (at + 30 + name.length) % 4) % 4;
    final common = [
      (stored ? 0 : 8, 2), (0, 2), (0, 2), (0, 4), //
      (data.length, 4), (e.value.length, 4), (name.length, 2),
    ];
    out
      ..add(le([(0x04034b50, 4), (20, 2), (0, 2), ...common, (pad, 2)]))
      ..add(name)
      ..add(Uint8List(pad))
      ..add(data);
    list
      ..add(
        le([
          (0x02014b50, 4), (20, 2), (20, 2), (0, 2), ...common, (0, 2), //
          (0, 2), (0, 2), (0, 2), (0, 4), (at, 4),
        ]),
      )
      ..add(name);
  }
  final start = out.length, size = list.length;
  out
    ..add(list.takeBytes())
    ..add(
      le([
        (0x06054b50, 4), (0, 2), (0, 2), (files.length, 2), (files.length, 2),
        (size, 4), (start, 4), (comment.length, 2), //
      ]),
    )
    ..add(utf8.encode(comment));
  return out.takeBytes();
}

void main() {
  const root = 'assets/flutter_assets/assets/exports/';
  final random = Random(3);
  final files = {
    'classes.dex': Uint8List(999),
    '${root}manifest.json': utf8.encode('{}'),
    '${root}rally/rally.world.json': utf8.encode('{"kind": "world"}' * 400),
    '${root}rally/tiles/0_0.glb': Uint8List.fromList([
      for (var i = 0; i < 300000; i++) random.nextInt(9),
    ]),
    '${root}rally/pictures/a.png': Uint8List.fromList([
      for (var i = 0; i < 5000; i++) random.nextInt(256),
    ]),
    '${root}rally_two/tiles/0_0.glb': Uint8List(3),
  };
  late Directory dir;
  File write(String name, List<int> bytes) =>
      File.fromUri(dir.uri.resolve(name))..writeAsBytesSync(bytes);
  setUpAll(() => dir = Directory.systemTemp.createTempSync('test_track_apk'));
  tearDownAll(() => dir.deleteSync(recursive: true));

  test('every file as it went in, from a worker too', () async {
    for (final comment in ['', 'signed by nobody ' * 40]) {
      final apk = write('base.apk', _package(files, comment: comment));
      final index = await PackageIndex.open(apk.path, root);
      expect(index.files, hasLength(5));
      final WorldSource rally = index.source('rally');
      expect((rally as PackageSource).files, hasLength(3));
      for (final e in files.entries) {
        if (!e.key.startsWith('${root}rally/')) continue;
        final name = e.key.substring('${root}rally/'.length);
        expect(await rally.read(name), e.value, reason: name);
        final there = await Isolate.run(() => rally.read(name));
        expect(there, e.value, reason: '$name in a worker');
      }
      await expectLater(rally.read('nothing.glb'), throwsException);
    }
  });

  test('what is not a package is refused', () async {
    await expectLater(
      PackageIndex.open(write('a', Uint8List(4000)).path, root),
      throwsFormatException,
    );
    await expectLater(
      PackageIndex.open(write('b', const []).path, root),
      throwsFormatException,
    );
  });
}
