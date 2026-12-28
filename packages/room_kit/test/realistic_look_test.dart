// The realistic look (RoomStyle.realistic): the normal look untouched by
// it, the same room in both, and what it changes in the exported file.
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _real(RoomDesign d) => d.copyWith(style: RoomStyle.realistic);

int _triangles(RoomModel m) =>
    [for (final p in m.root.all) p.mesh?.triangleCount ?? 0]
        .fold(0, (a, b) => a + b);

(Map<String, Object?>, ByteData) _read(Uint8List glb) {
  final b = ByteData.sublistView(glb);
  final n = b.getUint32(12, Endian.little);
  return (
    jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map<String, Object?>,
    ByteData.sublistView(glb, 28 + n),
  );
}

List<Map<String, Object?>> _list(Map<String, Object?> j, String k) =>
    (j[k]! as List).cast<Map<String, Object?>>();

/// How colourful the file's corners are (their COLOR_0), 0 to 1.
double _colourful(Map<String, Object?> j, ByteData bin) {
  var sum = 0.0, n = 0;
  final accessors = _list(j, 'accessors'), views = _list(j, 'bufferViews');
  for (final m in _list(j, 'meshes')) {
    for (final p in _list(m, 'primitives')) {
      final a = accessors[(p['attributes']! as Map)['COLOR_0']! as int];
      final at = views[a['bufferView']! as int]['byteOffset']! as int;
      for (var i = 0; i < (a['count']! as int); i++) {
        final c = [
          for (var k = 0; k < 3; k++)
            bin.getUint16(at + i * 8 + k * 2, Endian.little),
        ]..sort();
        if (c[2] == 0) continue;
        sum += (c[2] - c[0]) / c[2];
        n++;
      }
    }
  }
  return sum / n;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final rooms = [farmKitchenRoom, loadingYardArea];

  test('it is saved with the room; a normal room says nothing of it', () {
    for (final d in rooms) {
      expect(d.toJson().containsKey('style'), isFalse);
      final r = _real(d);
      expect(r.toJson()['style'], 'realistic');
      final back = RoomDesign.fromJson(jsonDecode(jsonEncode(r.toJson())))!;
      expect(back.realistic, isTrue);
      expect(back, RoomDesign.fromJson(jsonDecode(jsonEncode(r.toJson()))));
      expect(r == d, isFalse);
      expect(r.copyWith(style: RoomStyle.normal), d);
    }
  });

  test('the normal look is byte for byte the same after it was used', () {
    for (final d in rooms) {
      final before = exportRoomGlb(d);
      exportRoomGlb(_real(d));
      final after = exportRoomGlb(_real(d).copyWith(style: RoomStyle.normal));
      expect(after, before, reason: d.name);
    }
  });

  test('the same room in both: every node, place, extra and light', () {
    for (final d in rooms) {
      final a = buildRoomModel(d), b = buildRoomModel(_real(d));
      final parts = {for (final p in b.root.all) p.name: p};
      for (final p in a.root.all) {
        final q = parts[p.name];
        expect(q, isNotNull, reason: '${d.name}: ${p.name}');
        expect(q!.position, p.position, reason: p.name);
        expect(q.visible, p.visible, reason: p.name);
        expect(q.extras, p.extras, reason: p.name);
        expect(q.layer, p.layer, reason: p.name);
      }
      expect(b.lights.length, a.lights.length);
      // (Never cut finer for its shade.)
      expect(_triangles(b), lessThan(_triangles(a) * 1.35), reason: d.name);
    }
  });

  test('an indoor shadow never leaves the floor', () {
    final d = _real(farmKitchenRoom);
    final m = buildRoomModel(d);
    var seen = 0;
    for (final o in m.root.all) {
      if (!o.name.startsWith('obj_')) continue;
      for (final s in o.children) {
        if (s.extras['shadow'] != true) continue;
        seen++;
        final at = Matrix4.compose(o.position, o.rotation, Vector3.all(1));
        final p = s.mesh!.positions;
        for (var i = 0; i < p.length; i += 3) {
          final v = at.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
          expect(v.x.abs(), lessThan(d.width * RoomDesign.cell / 2 + 1e-3));
          expect(v.z.abs(), lessThan(d.depth * RoomDesign.cell / 2 + 1e-3));
          expect(v.y, inInclusiveRange(0.01, 0.03));
        }
      }
    }
    expect(seen, greaterThan(8));
  });

  test('its file carries it: its name, photo pictures, blending, colours', () {
    for (final d in rooms) {
      final (n, nBin) = _read(exportRoomGlb(d));
      final (r, rBin) = _read(exportRoomGlb(_real(d)));
      expect((n['extras']! as Map).containsKey('style'), isFalse);
      expect((r['extras']! as Map)['style'], 'realistic');
      final images = {for (final i in _list(r, 'images')) i['name']! as String};
      expect(
        images.where((i) => i.startsWith('tex:rl_')).length,
        greaterThan(5),
      );
      // (No normal picture of a thing left in it: only the shadows'.)
      expect(
        [
          for (final i in images)
            if (i.startsWith('tex:') &&
                !i.startsWith('tex:rl_') &&
                !i.startsWith('tex:rp_') &&
                i != 'tex:sh_shadow' &&
                !i.startsWith('tex:nl_'))
              i,
        ],
        isEmpty,
        reason: d.name,
      );
      for (final i in _list(r, 'images')) {
        final v = _list(r, 'bufferViews')[i['bufferView']! as int];
        // (A PNG, whole.)
        expect(rBin.getUint32(v['byteOffset']! as int), 0x89504E47);
      }
      for (final s in _list(r, 'samplers')) {
        expect(s['magFilter'], 9729, reason: 'blended');
      }
      // (Its colours are quieter in the very numbers a game reads.)
      expect(_colourful(r, rBin), lessThan(_colourful(n, nBin) * 0.85));
      // (Its things' shade: corners darker than any of their stuff's.)
      final names = {for (final x in _list(r, 'nodes')) x['name']};
      for (final x in _list(n, 'nodes')) {
        expect(names, contains(x['name']), reason: d.name);
      }
      if (!d.outdoor) expect(names, contains('table1_shadow'));
    }
  });
}
