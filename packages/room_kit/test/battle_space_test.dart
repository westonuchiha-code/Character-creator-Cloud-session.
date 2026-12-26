// "Set up a battle" puts nobody inside a building or a big thing, nor off
// the ground, and the battle camera neither: in every ready-made area and
// room, and with something in the middle of the ground.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// What is wrong at ([x], [z]) (null: nothing): [y] null for someone
/// standing there, else a camera's height.
String? _taken(RoomDesign d, double x, double z, [double? y]) {
  final cx = ((x + d.widthM / 2) / RoomDesign.cell).floor();
  final cz = ((z + d.depthM / 2) / RoomDesign.cell).floor();
  if (!d.isFloor(cx, cz)) return 'off the ground';
  for (final b in d.buildings) {
    if (buildingInside(d, b, x, z) > -0.2) return 'in ${b.id}';
  }
  final ground = groundHeight(d, x, z);
  if (y == null && waterSurfaceAt(d, x, z) != null) return 'in the water';
  if (y != null && y < ground + 0.2) return 'under the ground';
  for (final o in objectsAt(d, cx, cz)) {
    final t = roomObjectType(o.type)!;
    if (t.cover || t.height <= 0.15 || t.mount == RoomMount.ceiling) continue;
    final foot = standHeight(d, o);
    final from = y ?? ground + 0.2, to = y ?? ground + 1.8;
    if (foot < to && foot + t.height > from) return 'in a ${o.type}';
  }
  final k = d.deckAt(cx, cz);
  if (y == null && k != null && k.solid) return 'in a ledge';
  return null;
}

List<String> _problems(RoomDesign d) {
  final b = d.battle!;
  final out = <String>[];
  final all = [...b.party, ...b.enemies];
  for (final (i, s) in all.indexed) {
    final p = _taken(d, s.x, s.z);
    if (p != null) out.add('${d.name}: spot $i $p');
    for (final o in all.skip(i + 1)) {
      final far = math.sqrt(math.pow(o.x - s.x, 2) + math.pow(o.z - s.z, 2));
      if (far < 0.6) out.add('${d.name}: spot $i on another');
    }
  }
  final (x, y, z) = battleCameraOf(d, b).position;
  final p = _taken(d, x, z, y);
  if (p != null) out.add('${d.name}: the camera $p');
  return out;
}

RoomDesign _more(RoomDesign d) {
  var b = d.battle!;
  for (final party in [true, false]) {
    for (var i = 0; i < RoomBattle.maxEnemies; i++) {
      final s = b.nextSpot(d, party: party);
      if (s == null) break;
      b = party
          ? b.copyWith(party: [...b.party, s])
          : b.copyWith(enemies: [...b.enemies, s]);
    }
  }
  return d.copyWith(battle: () => b);
}

void main() {
  for (final sample in roomSamples) {
    test('a battle has clear ground: ${sample.name}', () {
      final d = sample.copyWith(battle: () => RoomBattle.standard(sample));
      expect(_problems(d), isEmpty);
      final more = _more(d);
      expect(_problems(more), isEmpty);
      expect(repairRoom(more).battle, more.battle);
    });
  }

  const park = RoomDesign(
    name: 'Park',
    width: 60,
    depth: 50,
    floor: 'grass',
    outdoor: true,
  );

  test('every building in the middle of the ground is kept clear of', () {
    for (final t in BuildingType.values) {
      var d = park.copyWith(name: t.name);
      final (w, dp) = t.make('b1', 0, 0).cells;
      d = d.copyWith(width: math.max(60, w + 40), depth: math.max(50, dp + 40));
      d = repairRoom(
        d.copyWith(
          buildings: [t.make('b1', (d.width - w) ~/ 2, (d.depth - dp) ~/ 2)],
        ),
      );
      expect(d.buildings, hasLength(1), reason: t.name);
      d = d.copyWith(battle: () => RoomBattle.standard(d));
      expect(_problems(_more(d)), isEmpty);
    }
  });

  test('set-ups of old framed from inside a house look from outside it', () {
    // (The house where the usual camera stands.)
    final plain = RoomBattle.standard(park);
    final (x, _, z) = battleCameraOf(park, plain).position;
    final at = BuildingType.house.make('b1', 0, 0);
    final (w, dp) = at.cells;
    final d = park.copyWith(
      battle: () => plain,
      buildings: [
        BuildingType.house.make(
          'b1',
          ((x + park.widthM / 2) / RoomDesign.cell).floor() - w ~/ 2,
          ((z + park.depthM / 2) / RoomDesign.cell).floor() - dp ~/ 2,
        ),
      ],
    );
    final (cx, cy, cz) = battleCameraOf(d, plain).position;
    expect(_taken(d, cx, cz, cy), isNull);
  });

  test('open ground is set up as it always was', () {
    final b = RoomBattle.standard(park);
    expect(b.party.map((s) => (s.x, s.z)), [
      (-2.1, 3.0),
      (-0.7, 3.0),
      (0.7, 3.0),
      (2.1, 3.0),
    ]);
    expect(b.enemies.map((s) => (s.x, s.z)), [
      (-2.0, -3.0),
      (0.0, -3.0),
      (2.0, -3.0),
    ]);
  });
}
