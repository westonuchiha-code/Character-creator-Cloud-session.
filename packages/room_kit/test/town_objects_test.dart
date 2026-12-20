// The town interiors (town_objects.dart, master list step 11): each is in
// the catalogue and builds in every colourway, stands on the floor at its
// height inside its footprint, every picture exists, they stay small, and
// a room of them goes into the .glb with each object's colourway, its
// light switch and its glass.
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each is in the catalogue and builds in every colourway', () {
    expect(townObjects, isNotEmpty);
    for (final t in townObjects) {
      expect(roomObjectType(t.id), same(t));
      final ways = colourwaysOf(t);
      expect(ways.length, 5, reason: t.id);
      expect(ways.where((w) => w.muted), hasLength(1), reason: t.id);
      final slots = colourSlotsOf(t).map((s) => s.name).toSet();
      for (final w in ways.skip(1)) {
        expect(slots.containsAll(w.colours.keys), isTrue, reason: t.id);
        expect(objectNode(t, colourway: w.id).children, isNotEmpty);
      }
    }
  });

  test('each stands on the floor at its height, inside its footprint', () {
    for (final t in townObjects) {
      final b = visibleBounds(objectNode(t))!;
      expect(b[1], closeTo(0, 0.002), reason: '${t.id} rests on y = 0');
      expect(b[4], closeTo(t.height, 0.02), reason: '${t.id} height');
      expect(b[3] - b[0], lessThanOrEqualTo(t.w * 0.5), reason: t.id);
      expect(b[5] - b[2], lessThanOrEqualTo(t.d * 0.5), reason: t.id);
      expect(b[0], greaterThanOrEqualTo(-t.w * 0.25 - 1e-6), reason: t.id);
      expect(b[2], greaterThanOrEqualTo(-t.d * 0.25 - 1e-6), reason: t.id);
    }
  });

  test('every picture exists', () {
    for (final t in townObjects) {
      for (final p in t.shape().parts) {
        if (p.tex case final tex?) {
          expect(roomTexture(tex), isNotNull, reason: '${t.id} $tex');
        }
      }
    }
  });

  test('they stay small', () {
    for (final t in townObjects) {
      var tris = 0;
      for (final p in t.shape().parts) {
        tris += p.mesh.triangleCount;
      }
      expect(tris, lessThan(14000), reason: '${t.id}: $tris');
    }
  });

  test('a room of them exports: colourway, lights and glass', () {
    // (Sizes in cells.)
    var d = const RoomDesign(name: 'Town', width: 40, depth: 40);
    // (Wall things along the back wall, the rest in rows in front.)
    var x = 1, z = 2, row = 0, wallX = 1;
    for (final t in townObjects) {
      final onWall = t.mount == RoomMount.wall;
      if (!onWall && x + t.w > 39) {
        x = 1;
        z += row + 1;
        row = 0;
      }
      final (next, why) = placeObject(
        d,
        t.id,
        onWall ? wallX : x,
        onWall ? 0 : z,
        0,
        id: t.id,
      );
      expect(next, isNotNull, reason: '${t.id}: $why');
      final way = colourwaysOf(t)[1].id;
      d = next!.withObject(next.object(t.id)!.copyWith(colourway: () => way));
      if (onWall) {
        wallX += t.w + 1;
      } else {
        x += t.w + 1;
        row = row > t.d ? row : t.d;
      }
    }
    final json = glbJson(exportRoomGlb(d));
    final nodes = (json['nodes']! as List).cast<Map<String, Object?>>();
    Map<String, Object?>? node(String name) {
      for (final n in nodes) {
        if (n['name'] == name) return n;
      }
      return null;
    }

    for (final t in townObjects) {
      final n = node('obj_${t.id}');
      expect(n, isNotNull, reason: t.id);
      final e = n!['extras']! as Map;
      expect(e['object'], t.id);
      expect(e['colourway'], colourwaysOf(t)[1].id, reason: t.id);
      final k = t.shape();
      if (k.parts.any((p) => p.group == 'glow')) {
        expect(e['switch'], isNotNull, reason: '${t.id} switches');
        expect(node('${t.id}_glow'), isNotNull, reason: '${t.id} glow');
      }
      if (k.parts.any((p) => p.group == 'clear')) {
        expect(node('${t.id}_clear'), isNotNull, reason: '${t.id} glass');
      }
      // Its stock: each catalogue object a node of its own at its spot.
      for (final (i, s) in townStockOf(t.id).indexed) {
        final sn = node('${t.id}_stock${i}_${s.type}');
        expect(sn, isNotNull, reason: '${t.id} stock $i ${s.type}');
        final pivot = ((sn!['extras']! as Map)['pivot']! as List).cast<num>();
        expect(pivot[1], closeTo(s.at.y, 1e-3), reason: '${t.id} stock $i');
        final se = sn['extras']! as Map;
        expect(se['stock'], s.type, reason: '${t.id} stock $i');
        expect(se['colourway'], s.colourway, reason: '${t.id} stock $i');
      }
    }
    // The arcade's moving parts: nodes of their own, named for a game.
    for (final name in [
      'twClaw_claw',
      'twAirHockey_mallet1',
      'twAirHockey_mallet2',
      'twAirHockey_puck',
    ]) {
      final n = node(name);
      expect(n, isNotNull, reason: name);
      expect((n!['extras']! as Map)['part'], isNotNull, reason: name);
    }
  });

  test('shelves hold real catalogue goods, inside the shelf', () {
    const stocked = [
      'twGondola',
      'twCooler',
      'twCheckout',
      'twMagRack',
      'twClaw',
    ];
    for (final id in stocked) {
      final stock = townStockOf(id);
      expect(stock, isNotEmpty, reason: id);
      final t = roomObjectType(id)!;
      for (final s in stock) {
        final g = roomObjectType(s.type);
        expect(g, isNotNull, reason: '$id ${s.type}');
        expect(g!.small, isTrue, reason: '$id ${s.type} is a small thing');
        expect(
          colourwaysOf(g)
              .any((w) => (w.isOriginal ? null : w.id) == s.colourway),
          isTrue,
          reason: '$id ${s.type} ${s.colourway}',
        );
        expect(s.at.x.abs(), lessThan(t.w * 0.25), reason: '$id ${s.type}');
        expect(s.at.y, inInclusiveRange(0, t.height), reason: id);
      }
    }
  });
}
