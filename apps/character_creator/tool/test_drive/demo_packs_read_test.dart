// The demos' packs read back as a game would (after demo_packs_test.dart):
// every file pack.json names is there and as long as it says, every .glb
// loads with its triangles, every picture and data file opens.
//
//   cd apps/character_creator && flutter test
//     tool/test_drive/demo_packs_read_test.dart --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game.dart' show packDir;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/demo_packs');

/// Every file [o] (pack.json, or a part of it) names, with its bytes if
/// it says.
void _named(Object? o, Map<String, int?> into) {
  if (o is List) {
    for (final v in o) {
      _named(v, into);
    }
  }
  if (o is! Map) return;
  if (o['file'] case final String f) {
    into[f] = o['bytes'] is int ? o['bytes'] as int : into[f];
  }
  if (o['files'] case final Map m) into.addAll(m.cast<String, int?>());
  for (final v in o.values) {
    _named(v, into);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final name in ['JRPG demo', 'Racing demo']) {
    test('the $name pack', () async {
      final root = packDir('$_out/$name at');
      final list = jsonDecode(File('$root/pack.json').readAsStringSync());
      final named = <String, int?>{};
      _named(list, named);
      expect(named, isNotEmpty);
      for (final t in ((list as Map)['things'] as List).cast<Map>()) {
        expect(
          t.keys.where((k) => '$k'.toLowerCase().contains('error')),
          isEmpty,
          reason: '${t['name']}',
        );
      }
      for (final e in named.entries) {
        final f = File('$root/${e.key}');
        expect(f.existsSync(), isTrue, reason: e.key);
        if (e.value != null) expect(f.lengthSync(), e.value, reason: e.key);
      }
      final opened = <String, int>{};
      for (final f in Directory(
        root,
      ).listSync(recursive: true).whereType<File>()) {
        final kind = f.path.split('.').last;
        final bytes = f.readAsBytesSync();
        switch (kind) {
          case 'glb':
            final m = await loadGltfModel(bytes, name: f.path);
            var tris = 0;
            m.node.visit(Matrix4.identity(), (n, _) {
              tris += n.mesh?.triangleCount ?? 0;
            });
            expect(tris, greaterThan(0), reason: f.path);
          case 'png':
            final codec = await ui.instantiateImageCodec(bytes);
            (await codec.getNextFrame()).image.dispose();
            codec.dispose();
          case 'json':
            jsonDecode(utf8.decode(bytes));
          default:
            expect(bytes, isNotEmpty, reason: f.path);
        }
        opened[kind] = (opened[kind] ?? 0) + 1;
      }
      // ignore: avoid_print
      print('@@ $name: ${named.length} named, opened $opened');
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
