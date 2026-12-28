// The realistic look (RoomStyle.realistic): the normal look untouched by
// it, the same room in both, and what it changes in the exported file.
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart' show ItemKit;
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

  test('white stays white, snow is white, food keeps its colour', () {
    int spread(int c) {
      final v = [c >> 16 & 255, c >> 8 & 255, c & 255]..sort();
      return v[2] - v[0];
    }

    for (final c in [0xFFFFFFFF, 0xFFF4F0E6, 0xFFE8F0FF, 0xFFDDE4F4]) {
      expect(spread(naturalColour(c)), lessThan(spread(c) + 24));
      final snow = realColourOf(
        realStuffOf('wnDrift', 'snow', c),
        c,
        'wnDrift',
      );
      expect(spread(snow), lessThan(24));
      expect(snow >> 8 & 255, greaterThan(200));
    }
    const bun = 0xFFD07828;
    final real = realColourOf(
      realStuffOf('fdBurger', null, bun),
      bun,
      'fdBurger',
    );
    expect(spread(real), greaterThan(spread(bun) * 0.7));
  });

  test('cartoons painted on things are gone; posters are other pictures', () {
    for (final id in [
      'skPoster_cat', 'skSticker_alien', 'dc_stickers', //
      'grLockers', 'ktRange', 'acClawGlassBlank', 'skDeckRack',
    ]) {
      final t = roomObjectType(id)!;
      for (final way in [null, for (final w in colourwaysOf(t)) w.id]) {
        final m = buildRoomModel(
          _real(
            RoomDesign(
              name: 'One',
              width: 16,
              depth: 16,
              outdoor: true,
              objects: [
                PlacedObject(id: 'a', type: t.id, x: 5, z: 5, colourway: way),
              ],
            ),
          ),
        );
        for (final p in m.root.all) {
          if (!p.material.startsWith('tex:')) continue;
          final own = p.material.substring(4);
          final tex = roomTexture(own);
          expect(tex, isNotNull, reason: '$id: $own');
          expect(tex!.pixels.length, tex.w * tex.h);
          expect(tex.clear.length, tex.w * tex.h);
          expect(
            realPlainOf(own.replaceFirst('rp_', '')),
            isNull,
            reason: '$id still shows $own',
          );
        }
      }
    }
  });

  test('an Item Creator item in the room is in the look, in its file too', () {
    final json = ItemKit.start.toJson();
    final o = PlacedObject(
      id: 'i',
      type: itemTypeFor(json)!,
      x: 4,
      z: 4,
      item: json,
    );
    final d = RoomDesign(name: 'Shelf', width: 12, depth: 12, objects: [o]);
    final a = buildRoomModel(d), b = buildRoomModel(_real(d));
    expect(a.items['i']!.page, isNot(b.items['i']!.page));
    expect(a.items['i']!.pageSize, b.items['i']!.pageSize);
    // (Every texel as see-through as it was: glass is glass.)
    final pa = a.items['i']!.page, pb = b.items['i']!.page;
    for (var i = 0; i < pa.length; i++) {
      expect(pb[i] >>> 24, pa[i] >>> 24);
    }
    // (The item itself, kept for normal rooms, is not changed.)
    expect(roomItemModel(json)!.page, pa);
    Uint8List picture(Uint8List glb) {
      final (j, bin) = _read(glb);
      final im = _list(j, 'images').firstWhere((i) => i['name'] == 'item:i');
      final v = _list(j, 'bufferViews')[im['bufferView']! as int];
      return Uint8List.sublistView(
        bin,
        v['byteOffset']! as int,
        (v['byteOffset']! as int) + (v['byteLength']! as int),
      );
    }

    final before = exportRoomGlb(d);
    expect(picture(exportRoomGlb(_real(d))), isNot(picture(before)));
    expect(exportRoomGlb(d), before);
  });
}
