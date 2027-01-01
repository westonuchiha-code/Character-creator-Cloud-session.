// A room's .glb holds each list (positions, normals, texture places,
// baked light, triangles) once, however many objects are copies of each
// other: far smaller than with every copy written out, and the same
// place read back.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _bytesOfType = {5121: 1, 5123: 2, 5125: 4, 5126: 4};
const _parts = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4};

/// A .glb's JSON and its buffer.
(Map<String, Object?>, Uint8List) _read(Uint8List glb) {
  final length = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return (
    (jsonDecode(
      utf8.decode(Uint8List.sublistView(glb, 20, 20 + length)),
    ) as Map).cast<String, Object?>(),
    Uint8List.sublistView(glb, 28 + length),
  );
}

List<Map<String, Object?>> _maps(Object? list) => [
  for (final x in list as List? ?? const []) (x as Map).cast<String, Object?>(),
];

/// Everything of the file but where its lists and pictures lie.
Map<String, Object?> _rest(Map<String, Object?> json) => {
  for (final MapEntry(:key, :value) in json.entries)
    if (!const {
      'accessors',
      'bufferViews',
      'buffers',
      'meshes',
      'images',
    }.contains(key))
      key: value,
};

bool _sameBytes(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

void main() {
  test('a fence up a hill in the realistic look: its panels differ in where '
      'their corners are, all else in the file once', () {
    for (final kind in FenceKind.values) {
      var d = RoomDesign(
        name: 'fence',
        width: 60,
        depth: 40,
        floor: 'phGrass',
        outdoor: true,
        style: RoomStyle.realistic,
        fenceRuns: [
          RoomFence(id: 'f', kind: kind, points: const [(4, 20), (56, 20)]),
        ],
      );
      var hill = RoomTerrain.flat(d);
      for (var i = 0; i < 5; i++) {
        hill =
            hill.brush(TerrainTool.raise, 8, 10, 9, 4, base: d.floor) ?? hill;
      }
      d = d.copyWith(terrain: () => hill);
      final (j, _) = _read(exportRoomGlb(d));
      final nodes = _maps(j['nodes']), meshes = _maps(j['meshes']);
      final byName = {for (final n in nodes) n['name']: n};
      // (Each mesh of a panel's lists, in order.)
      List<Map<String, Object?>> lists(int n) {
        final out = <Map<String, Object?>>[];
        void walk(Map<String, Object?> node) {
          if (node['mesh'] case final int m) {
            for (final p in _maps(meshes[m]['primitives'])) {
              out.add({
                ...(p['attributes']! as Map).cast<String, Object?>(),
                'indices': p['indices'],
              });
            }
          }
          for (final c in node['children'] as List? ?? const []) {
            walk(nodes[c as int]);
          }
        }

        walk(byName['obj_f_$n']!);
        return out;
      }

      final a = lists(2), b = lists(3);
      expect(a, isNotEmpty);
      expect(b, hasLength(a.length));
      var moved = 0;
      for (final (i, one) in a.indexed) {
        for (final MapEntry(:key, :value) in one.entries) {
          if (key == 'POSITION') {
            if (b[i][key] != value) moved++;
          } else {
            expect(b[i][key], value, reason: '${kind.name} $key');
          }
        }
      }
      expect(moved, greaterThan(0), reason: '${kind.name}: on the hill');
    }
  });

  final sizes = <String, (int, int)>{};
  // (How much of the written-out file is left at most: the first two are
  // full of copies, the plain room has next to none.)
  for (final (name, most) in const [
    ('The scrapyard', 0.25),
    ('The great hall', 0.5),
    ('The town street', 0.85),
    ('Living room', 1.0),
  ]) {
    test('$name: each list once, everything in it the same', () {
      final design = roomSamples.firstWhere((d) => d.name == name);
      final model = buildRoomModel(design, allLooks: true);
      final glb = exportRoomModelGlb(model);
      final plain = exportRoomModelGlb(model, shareLists: false);
      sizes[name] = (plain.length, glb.length);
      expect(glb.length, lessThan(plain.length * most));

      final (a, aBytes) = _read(plain);
      final (b, bBytes) = _read(glb);
      // Nodes, materials, textures, cameras and extras.
      expect(jsonEncode(_rest(b)), jsonEncode(_rest(a)));

      Uint8List view(Map<String, Object?> j, Uint8List bytes, int i) {
        final v = _maps(j['bufferViews'])[i];
        final at = v['byteOffset'] as int? ?? 0;
        return Uint8List.sublistView(bytes, at, at + (v['byteLength']! as int));
      }

      final aViews = _maps(a['bufferViews']), bViews = _maps(b['bufferViews']);
      final aLists = _maps(a['accessors']), bLists = _maps(b['accessors']);
      Uint8List list(
        List<Map<String, Object?>> lists,
        List<Map<String, Object?>> views,
        Uint8List bytes,
        int i,
      ) {
        final v = views[lists[i]['bufferView']! as int];
        final at = v['byteOffset'] as int? ?? 0;
        return Uint8List.sublistView(bytes, at, at + (v['byteLength']! as int));
      }

      // Every mesh's lists: the same settings and the same bytes.
      final compared = <(int, int)>{};
      final useOf = <int, String>{};
      void same(int x, int y, String use, String why) {
        // (A list is never used as two kinds.)
        expect(useOf[y] ??= use, use, reason: why);
        if (!compared.add((x, y))) return;
        String settings(Map<String, Object?> l) =>
            jsonEncode({...l}..remove('bufferView'));
        expect(settings(bLists[y]), settings(aLists[x]), reason: why);
        expect(
          bViews[bLists[y]['bufferView']! as int]['target'],
          aViews[aLists[x]['bufferView']! as int]['target'],
          reason: why,
        );
        final got = list(bLists, bViews, bBytes, y);
        expect(
          got.length,
          (bLists[y]['count']! as int) *
              _bytesOfType[bLists[y]['componentType']]! *
              _parts[bLists[y]['type']]!,
          reason: why,
        );
        expect(
          _sameBytes(list(aLists, aViews, aBytes, x), got),
          isTrue,
          reason: why,
        );
      }

      final aMeshes = _maps(a['meshes']), bMeshes = _maps(b['meshes']);
      expect(bMeshes.length, aMeshes.length);
      for (var i = 0; i < aMeshes.length; i++) {
        final why = '${aMeshes[i]['name']}';
        expect(bMeshes[i]['name'], aMeshes[i]['name']);
        final ap = _maps(aMeshes[i]['primitives']);
        final bp = _maps(bMeshes[i]['primitives']);
        expect(bp.length, ap.length, reason: why);
        for (var k = 0; k < ap.length; k++) {
          expect(bp[k]['material'], ap[k]['material'], reason: why);
          final aa = ap[k]['attributes']! as Map;
          final ba = bp[k]['attributes']! as Map;
          expect(ba.keys.toList(), aa.keys.toList(), reason: why);
          for (final use in aa.keys.cast<String>()) {
            same(aa[use] as int, ba[use] as int, use, '$why $use');
          }
          same(
            ap[k]['indices']! as int,
            bp[k]['indices']! as int,
            'indices',
            '$why indices',
          );
        }
      }

      // Its pictures.
      final aImages = _maps(a['images']), bImages = _maps(b['images']);
      expect(bImages.length, aImages.length);
      for (var i = 0; i < aImages.length; i++) {
        expect(
          {...bImages[i]}..remove('bufferView'),
          {...aImages[i]}..remove('bufferView'),
        );
        expect(
          _sameBytes(
            view(a, aBytes, aImages[i]['bufferView']! as int),
            view(b, bBytes, bImages[i]['bufferView']! as int),
          ),
          isTrue,
          reason: 'picture $i',
        );
      }

      // One accessor a view (glTF asks a stride of a view with more), and
      // no list in the file twice.
      expect({for (final l in bLists) l['bufferView']}.length, bLists.length);
      final once = <String>{
        for (var i = 0; i < bLists.length; i++)
          '${useOf[i]} ${bLists[i]['componentType']} '
              '${base64Encode(list(bLists, bViews, bBytes, i))}',
      };
      expect(once.length, bLists.length);
    }, timeout: const Timeout(Duration(minutes: 4)));
  }

  tearDownAll(() {
    // ignore: avoid_print
    print(
      [
        for (final MapEntry(:key, value: (was, now)) in sizes.entries)
          '$key: ${(was / 1e6).toStringAsFixed(2)} -> '
              '${(now / 1e6).toStringAsFixed(2)} MB',
      ].join('\n'),
    );
  });
}
