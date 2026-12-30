// All of it together, in a walled yard and in a tall hall
// (school_rooms.dart): nothing lost, what is solid is what is seen, light
// down into the pits, and all of it in the .glb.
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'school_rooms.dart';
import 'seen_solid.dart';

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return (jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map).cast();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final yard in [true, false]) {
    final name = yard ? 'yard' : 'hall';
    final d = schoolRoom(yard: yard);

    test('$name: nothing of it is lost, and it reads back', () {
      expect(d.openings.map((o) => o.id), hasLength(7));
      expect(d.decks.map((k) => k.id), ['high', 'low', 'ledge']);
      expect(d.decks.first.stairs.single.base, 2);
      expect(d.pits, hasLength(3));
      expect(d.trim.band, 'dgSewerTile');
      expect(d.lamps.brightness, 1.5);
      expect(repairRoom(d), d);
      expect(RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson()))), d);
    });

    test('$name: solid where it is seen, open where it is open', () async {
      final plain = schoolRoom(yard: yard, dressed: false);
      await seenIsSolid(plain, rays: 1500);
      if (yard) await seenIsSolid(plain, rays: 1500, over: true);
      // (Through the door over the gallery, and the archway under it.)
      for (final (id, y) in [('upDoor', 5.0), ('under', 1.0)]) {
        final o = d.opening(id)!;
        final x = (o.at + o.width / 2) / 2 - d.widthM / 2;
        expect(
          roomSolids(d).where((s) {
            final a = (s['min']! as List).cast<num>();
            final b = (s['max']! as List).cast<num>();
            final z = -d.depthM / 2 - 0.05;
            return a[0] < x &&
                b[0] > x &&
                a[1] < y &&
                b[1] > y &&
                a[2] < z &&
                b[2] > z;
          }),
          isEmpty,
          reason: id,
        );
      }
    });

    test('$name: walked up both flights', () {
      final map = WalkMap(d);
      // (Up on the high gallery, down on the low one, on the flight.)
      expect(map.surfaces(0, -6.5), contains(4.0));
      expect(map.surfaces(-7, 0), contains(2.0));
      final on = map.surfaces(-7, -4);
      expect(on.any((y) => y > 2 && y < 4), isTrue, reason: '$on');
      expect(map.surfaces(-0.5, -1.5), [-5.0]);
    });

    test('$name: rails, mouldings and the odd wall in the file', () async {
      final names = <String>[];
      void walk(Node n) {
        names.add(n.name);
        n.children.forEach(walk);
      }

      walk((await loadGltfModel(exportRoomGlb(d))).node);
      for (final n in [
        'deck_high_trim',
        'deck_low_trim',
        'wall_right_inside_band',
        'wall_right_trim',
      ]) {
        expect(names.any((x) => x.startsWith(n)), isTrue, reason: n);
      }
      // The rail follows the flight down to the deck under it, no lower.
      final rail = [
        for (final p in buildRoomModel(d).root.all)
          if (p.name.startsWith('deck_high_trim'))
            for (var i = 0; i < p.mesh!.positions.length; i += 3)
              if (p.mesh!.positions[i + 2] > -4.3) p.mesh!.positions[i + 1],
      ]..sort();
      expect(rail.first, greaterThan(1.95));
      expect(rail.last, lessThan(5.3));
      // The odd wall is its own finish all round in a yard.
      final edge = buildRoomModel(d).root.all
          .firstWhere((p) => p.name == 'wall_right_edge');
      expect(edge.material, yard ? 'ledge:dgRuinRose' : 'shell');
    });

    test('$name: its lamps as the room sets them', () {
      final glb = _json(exportRoomGlb(d));
      final lamp = (glb['nodes']! as List).cast<Map>().firstWhere(
        (n) =>
            n['name'] ==
            'obj_${d.objects.firstWhere((o) => o.type == 'dwBrazier').id}',
      );
      final own = roomObjectType('dwBrazier')!.tags.light!;
      final logic = (lamp['extras'] as Map)['logic'] as Map;
      expect((logic['light'] as Map)['power'], closeTo(own.power * 1.5, 1e-3));
      expect((logic['light'] as Map)['range'], closeTo(own.range * 1.4, 1e-3));
    });
  }

  test('window light falls down into a pit, none on a bottomless one', () {
    final d = schoolRoom(yard: false);
    final casts = [
      for (final p in buildRoomModel(d).root.all)
        if (p.extras['windowLight'] != null) p,
    ];
    final down = casts.where((p) => p.extras['on'] == 'pit').toList();
    expect(down, isNotEmpty);
    for (final p in down) {
      final y = p.mesh!.positions[1];
      expect([-5.0, -0.3].any((v) => (y - v).abs() < 0.05), isTrue);
    }
    // No light on the air over a hole.
    for (final p in casts.where((p) => p.extras['on'] == 'floor')) {
      final m = p.mesh!;
      for (var t = 0; t < m.indices.length; t += 3) {
        var x = 0.0, z = 0.0;
        for (var k = 0; k < 3; k++) {
          x += m.positions[m.indices[t + k] * 3] / 3;
          z += m.positions[m.indices[t + k] * 3 + 2] / 3;
        }
        expect(
          d.isGround(
            ((x + d.widthM / 2) / RoomDesign.cell).floor(),
            ((z + d.depthM / 2) / RoomDesign.cell).floor(),
          ),
          isTrue,
          reason: '${p.name} at $x, $z',
        );
      }
    }
  });

  test('stairs do not come down in front of a door on the deck below', () {
    final d = schoolRoom(yard: false);
    final t = repairRoom(
      d.copyWith(
        openings: [
          ...d.openings,
          schoolOpening('late', 'plank', RoomWall.left, 5, level: 1),
        ],
      ),
    );
    final late = t.opening('late'), flight = t.decks.first.stairs;
    expect(
      late == null || flight.isEmpty,
      isTrue,
      reason: '${late?.at} $flight',
    );
  });
}
