// The shadow in the .glb of everything that moves (EXPORTS.md, Shadows
// under what moves), read back from the files the creators' own jobs
// write: every vehicle chassis with every body, every ride, every kind of
// monster, both kinds of characters at several sizes. (Cars: car_kit's
// test/ground_shadow_test.dart.)
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ground_shadow_things.dart';

List<Map> _list(Map j, String k) => ((j[k] as List?) ?? const []).cast<Map>();

int _binAt(Uint8List glb) =>
    28 + ByteData.sublistView(glb).getUint32(12, Endian.little);

void main() {
  for (final MapEntry(key: kind, value: things)
      in groundShadowThings().entries) {
    for (final t in things) {
      test('$kind: ${t.name}', () {
        final glb = t.glb();
        final j = glbJson(glb)!;
        final nodes = _list(j, 'nodes');
        final n = nodes.singleWhere(
          (n) => (n['extras'] as Map?)?['shadow'] == true,
        );
        final root = (_list(j, 'scenes').single['nodes'] as List).single as int;
        final name = nodes[root]['name'];
        final at0 = nodes.indexOf(n);
        expect(nodes[root]['children'], contains(at0));
        // No clip moves it, nor what it is under.
        for (final a in _list(j, 'animations')) {
          for (final c in (a['channels'] as List).cast<Map>()) {
            expect((c['target'] as Map)['node'], isNot(anyOf(at0, root)));
          }
        }
        expect(n['name'], '${name}_shadow');
        expect((n['extensions'] as Map)['KHR_node_visibility'], {
          'visible': false,
        });
        final e = n['extras'] as Map;
        expect(e['of'], name);
        final person = kind.endsWith('characters');
        final names = {for (final n in nodes) n['name']};
        if (person || kind == 'monsters') {
          expect(names, contains(e['follow']));
          final stands = (e['stands'] as List).cast<Map>();
          expect(stands, isNotEmpty);
          for (final s in stands) {
            expect(names, contains(s['node']));
          }
        } else {
          expect(e.containsKey('follow'), isFalse);
          expect(e.containsKey('stands'), isFalse);
        }

        // Flat, about as big as it is; a person's round the feet.
        final mesh = _list(j, 'meshes')[n['mesh'] as int];
        final p = (mesh['primitives'] as List).single as Map;
        final at = _list(
          j,
          'accessors',
        )[(p['attributes'] as Map)['POSITION'] as int];
        final lo = (at['min'] as List).cast<num>();
        final hi = (at['max'] as List).cast<num>();
        expect([lo[1], hi[1]], [0, 0]);
        final size = (e['size'] as List).cast<num>();
        expect(size[0], closeTo(hi[0] - lo[0], 1e-3));
        expect(size[1], closeTo(hi[2] - lo[2], 1e-3));
        if (person) {
          // (Of their own height: a small child's to a 2.28 m man's.)
          final tall = (j['extras'] as Map)['height'] as num;
          for (final s in size) {
            expect(s / tall, inInclusiveRange(0.5, 0.9));
          }
        } else if (kind != 'monsters') {
          final box = glbMeshBox(glb);
          expect(size[0], greaterThan((box.max[0] - box.min[0]) * 0.9));
          expect(size[1], greaterThan((box.max[2] - box.min[2]) * 0.9));
          expect(size[0], lessThan(box.max[0] - box.min[0] + 3.2));
          expect(size[1], lessThan(box.max[2] - box.min[2] + 3.2));
        }
        final leaving = e['leaving'] as Map;
        expect(leaving['gone'], inInclusiveRange(2, 6));
        expect(leaving['spread'], greaterThan(1));
        final mat = _list(j, 'materials')[p['material'] as int];
        expect(mat['name'], groundShadowMaterial);
        expect((mat['extras'] as Map)['blend'], 'multiply');

        // Counted in nothing the file says of itself.
        expect(jsonEncode(j['extras']), isNot(contains(groundShadowMaterial)));
        expect(jsonEncode(j['extras']), isNot(contains('${name}_shadow')));

        // Putting one in changes nothing else in a file: its bytes and
        // its lists stay, more after them.
        final twice = withGroundShadow(glb);
        final k = glbJson(twice)!;
        final was = glb.sublist(_binAt(glb));
        final bin = Uint8List.sublistView(twice, _binAt(twice));
        expect(bin.length, greaterThan(was.length));
        var same = true;
        for (var i = 0; i < was.length && same; i++) {
          same = bin[i] == was[i];
        }
        expect(same, isTrue);
        for (final key in const [
          'meshes',
          'materials',
          'textures',
          'images',
          'accessors',
          'bufferViews',
        ]) {
          final a = _list(j, key), b = _list(k, key);
          expect(jsonEncode(b.sublist(0, a.length)), jsonEncode(a));
        }
        expect(jsonEncode(k['extras']), jsonEncode(j['extras']));
      });
    }
  }
}
