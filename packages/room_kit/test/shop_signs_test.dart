// The shops' ready sign pictures (shop_signs.dart): whole shapes on a
// board of any length; saved with the building; in the .glb the blank
// picture slot, the picture by day and the picture lit, one shown, all of
// a town's signs from one picture; the same in a world's tiles and on
// their far versions; a building without one as it was.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return (jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map).cast();
}

Map<String, Map> _nodes(Map<String, Object?> j) => {
  for (final n in (j['nodes']! as List).cast<Map>()) '${n['name']}': n,
};

/// The picture (its index in the file) a node's mesh is drawn with.
int _picture(Map<String, Object?> j, Map node) {
  final mesh = (j['meshes']! as List)[node['mesh'] as int] as Map;
  final m = ((mesh['primitives'] as List).single as Map)['material'] as int;
  final mat = (j['materials']! as List)[m] as Map;
  final tex =
      ((mat['pbrMetallicRoughness'] as Map)['baseColorTexture'] as Map);
  return ((j['textures']! as List)[tex['index'] as int] as Map)['source']
      as int;
}

RoomDesign _town({DayTime? time, bool signs = true}) {
  AreaBuilding shop(BuildingType t, String id, int x, String sign) => t
      .make(id, x, 10)
      .copyWith(signPicture: signs ? () => sign : null);
  final d = repairRoom(
    RoomDesign(
      name: 'Signs',
      width: 200,
      depth: 100,
      floor: 'phAsphalt',
      outdoor: true,
      buildings: [
        shop(BuildingType.shop, 'a', 10, 'fish'),
        shop(BuildingType.shop, 'b', 60, 'guitar'),
        BuildingType.shop.make('plain', 100, 10),
      ],
    ),
  );
  return time == null ? d : withTimeOfDay(d, time);
}

void main() {
  test('every board is filled with whole shapes, end to end', () {
    expect({for (final s in shopSigns) s.id}.length, shopSigns.length);
    for (final s in shopSigns) {
      for (var w = 1.0; w < 40; w += 0.37) {
        final run = shopSignRun(s, w, 0.8);
        var at = 0.0;
        var middles = 0;
        for (final r in run) {
          expect(r.x0, closeTo(at, 1e-6), reason: '${s.id} $w');
          at = r.x1;
          for (final u in [r.u0, r.u1]) {
            expect(u, inInclusiveRange(0, 1));
          }
          final cells = (r.u1 - r.u0) * shopSheetW / signCellW;
          if (cells < 0.5) {
            // (Plain ground at an end, less than a cell and a half.)
            expect(r.x0 == 0 || r.x1 > 1 - 1e-6, isTrue);
            continue;
          }
          expect(cells, closeTo(cells.round(), 1e-6));
          final from =
              ((r.u0 * shopSheetW - 5) % 341 / signCellW).round();
          final to = from + cells.round();
          if (s.middle > 0) {
            // (Its middle picture is in this stretch whole or not at all.)
            final a = 2 - s.middle ~/ 2, b = a + s.middle;
            final some = from < b && to > a;
            if (some) {
              expect(from <= a && to >= b, isTrue, reason: '${s.id} $w');
              middles++;
            }
          }
        }
        expect(at, closeTo(1, 1e-6), reason: '${s.id} $w');
        if (s.middle > 0) expect(middles, greaterThan(0));
      }
    }
  });

  test('the sheet: every sign its own picture, no two alike', () {
    final t = shopSignTextures[shopSignsTexture]!;
    expect((t.w, t.h), (shopSheetW, shopSheetH));
    expect(t.h, lessThanOrEqualTo(1024));
    expect(t.pixels.every((c) => c >> 24 == 0xFF), isTrue);
    final seen = <int>{};
    for (final s in shopSigns) {
      final r = shopSignRun(s, signCells * signCellW / signCellH, 1).firstWhere(
        (r) => (r.u1 - r.u0) * shopSheetW > signCellW,
      );
      final colours = <int>{};
      var hash = 0;
      for (var y = (r.v0 * t.h).ceil(); y < r.v1 * t.h - 1; y++) {
        for (var x = (r.u0 * t.w).ceil(); x < r.u1 * t.w - 1; x++) {
          final c = t.pixels[y * t.w + x];
          colours.add(c);
          hash = Object.hash(hash, c);
        }
      }
      expect(colours.length, greaterThan(4), reason: s.id);
      expect(seen.add(hash), isTrue, reason: s.id);
    }
  });

  test('saved with its building; an unknown one is blank', () {
    final b = BuildingType.shop.make('a', 0, 0);
    expect(b.signPicture, isNull);
    expect(b.toJson().containsKey('signPicture'), isFalse);
    final s = b.copyWith(signPicture: () => 'records');
    expect(AreaBuilding.fromJson(s.toJson()), s);
    expect(s == b, isFalse);
    expect(s.copyWith(signPicture: () => null), b);
    expect(
      AreaBuilding.fromJson({...s.toJson(), 'signPicture': 'gone'})!
          .signPicture,
      isNull,
    );
  });

  test('in the .glb: the slot, by day, lit; one picture for them all', () {
    for (final time in [DayTime.day, DayTime.night]) {
      final j = _json(exportRoomGlb(_town(time: time)));
      final nodes = _nodes(j);
      final pictures = <int>{};
      for (final (id, sign) in const [('a', 'fish'), ('b', 'guitar')]) {
        final slot = nodes['${id}_sign']!['extras'] as Map;
        expect(slot['picture'], 'sign');
        expect(slot['visible'], false);
        final day = nodes['${id}_sign_picture']!;
        final lit = nodes['${id}_sign_picture_lit']!;
        for (final (n, glows) in [(day, false), (lit, true)]) {
          final e = n['extras'] as Map;
          expect(e['sign'], sign);
          expect((e['state'], e['litWhen']), ('lit', glows));
          final shown = glows == (time == DayTime.night);
          expect(e['visible'] != false, shown);
          expect(
            ((n['extensions'] as Map?)?['KHR_node_visibility']
                    as Map?)?['visible'] ??
                true,
            shown,
          );
          pictures.add(_picture(j, n));
        }
        final b = nodes['building_$id']!['extras'] as Map;
        expect((b['building'] as Map)['signPicture'], sign);
        expect((b['sign'] as Map)['sign'], sign);
      }
      expect(pictures, hasLength(1));
      // (One left blank: its slot shown, nothing more.)
      expect((nodes['plain_sign']!['extras'] as Map)['visible'], isNull);
      expect(nodes.keys.where((k) => k.startsWith('plain_sign')), [
        'plain_sign',
      ]);
    }
  });

  test('in a world: its tiles, and their far versions', () {
    final files = <String, Uint8List>{};
    final map = exportRoomWorld(
      _town(time: DayTime.night),
      write: (path, bytes) => files[path] = bytes,
      read: (path) => files[path]!,
      tileSize: 32,
    );
    var near = 0, far = 0;
    for (final t in (map['tiles']! as List).cast<Map>()) {
      final nodes = _nodes(_json(files[t['file']]!));
      for (final id in const ['a', 'b']) {
        if (!nodes.containsKey('building_$id')) continue;
        near++;
        expect(nodes, contains('${id}_sign'));
        expect(nodes, contains('${id}_sign_picture'));
        expect(nodes, contains('${id}_sign_picture_lit'));
      }
      final f = _json(files[(t['far'] as Map)['file']]!);
      far += [
        for (final m in (f['materials'] as List? ?? const []).cast<Map>())
          if ('${m['name']}'.endsWith(shopSignsTexture)) m,
      ].length;
    }
    expect(near, 2);
    expect(far, greaterThan(0));
    // (The sheet once in the world's pictures, however many shops.)
    expect(
      (map['pictures']! as Map).values
          .where((p) => '$p'.contains('$shopSheetW, $shopSheetH'))
          .length,
      1,
      reason: '${map['pictures']}',
    );
  }, timeout: const Timeout(Duration(minutes: 5)));
}
