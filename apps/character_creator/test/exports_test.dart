// Exported files: one that goes with another keeps its name, two exports
// at once don't take each other's, and a folder that can't be written to
// is told, not thrown.
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/exports.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  Uint8List bytes(int n) => Uint8List.fromList([n]);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('creator_exports');
    Exports.folderOverride = Directory(p.join(dir.path, 'out'));
    Exports.directOverride = true;
  });
  tearDown(() {
    Exports.folderOverride = null;
    Exports.directOverride = null;
    dir.deleteSync(recursive: true);
  });

  Future<String?> save(int n, {String side = '.item.json'}) => Exports.save(
    const Exporter(),
    'Rex.glb',
    bytes(n),
    pad: true,
    companions: {side: bytes(n)},
  );
  File out(String name) => File(p.join(dir.path, 'out', name));

  test('a pair is numbered as a pair, over neither file of another', () async {
    await save(1);
    out('Rex.glb').deleteSync();
    await save(2);
    expect(out('Rex.item.json').readAsBytesSync(), [1]);
    expect(out('Rex 2.glb').readAsBytesSync(), [2]);
    expect(out('Rex 2.item.json').readAsBytesSync(), [2]);
  });

  test('two exports at once are two files', () async {
    await Future.wait([for (var i = 1; i <= 4; i++) save(i)]);
    final seen = <int>{};
    for (final name in ['Rex', 'Rex 2', 'Rex 3', 'Rex 4']) {
      final n = out('$name.glb').readAsBytesSync().single;
      expect(out('$name.item.json').readAsBytesSync(), [n]);
      seen.add(n);
    }
    expect(seen, {1, 2, 3, 4});
    expect(
      Directory(p.join(dir.path, 'out')).listSync(),
      hasLength(8),
      reason: 'nothing half-written left',
    );
  });

  test('two sets at once are two folders', () async {
    Future<String?> set(int n) => Exports.saveSet(
      const Exporter(),
      'Rex.glb',
      bytes(n),
      pad: true,
      folderLabel: 'Rex set',
      companions: {'.x.json': bytes(n)},
    );
    await Future.wait([set(1), set(2)]);
    expect(
      {
        for (final d in ['Rex set', 'Rex set 2'])
          File(p.join(dir.path, 'out', d, 'Rex.glb')).readAsBytesSync().single,
      },
      {1, 2},
    );
  });

  test('a folder that cannot be written to is told', () async {
    // (A file where the folder should be: no way to make it.)
    File(p.join(dir.path, 'out')).writeAsStringSync('in the way');
    expect(await save(1), startsWith('Could not save Rex.glb'));
    expect(
      await Exports.saveSet(
        const Exporter(),
        'Rex.glb',
        bytes(1),
        pad: true,
        folderLabel: 'Rex set',
      ),
      startsWith('Could not save Rex.glb'),
    );
    // The next one works once it can.
    File(p.join(dir.path, 'out')).deleteSync();
    expect(await save(1), startsWith('Saved Rex.glb'));
  });
}
