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

double _far(BattleSpot a, BattleSpot b) =>
    math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.z - b.z, 2));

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
  // The huge enemy: off things for two metres across, apart from the
  // party. A parked vehicle: its whole body off things and people. (A
  // small room may have no such place: then each still stands on clear
  // floor, and the page's warning counts it.)
  // (Nor may one whose floor is cut up by pits.)
  final tight = math.min(d.widthM, d.depthM) < 16 || d.pits.isNotEmpty;
  bool told(BattleSpot s, BattleSide side) {
    final p = _taken(d, s.x, s.z);
    if (p != null) out.add('${d.name}: ${side.name} $p');
    return tight && battleSideSpotTaken(d, b, s, side);
  }

  if (b.huge case final h? when !told(h, BattleSide.huge)) {
    for (final (dx, dz) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final p = _taken(d, h.x + dx, h.z + dz);
      if (p != null) out.add('${d.name}: the huge enemy $p');
    }
    for (final s in [...b.party, ...b.vehicles]) {
      if (_far(s, h) < 1.8) out.add('${d.name}: the huge enemy on a spot');
    }
  }
  for (final (i, v) in b.vehicles.indexed) {
    if (told(v, BattleSide.vehicles)) continue;
    final f = battleSideFacing(b, v, BattleSide.vehicles);
    final (ax, az) = (math.sin(f), math.cos(f));
    for (final along in const [-1.6, -0.8, 0.0, 0.8, 1.6]) {
      for (final out0 in const [-0.7, 0.0, 0.7]) {
        final x = v.x + ax * along + az * out0;
        final z = v.z + az * along - ax * out0;
        final p = _taken(d, x, z);
        if (p != null) out.add('${d.name}: vehicle $i $p');
        for (final s in all) {
          if (_far(s, BattleSpot(x, z)) < 0.3) {
            out.add('${d.name}: vehicle $i on someone');
          }
        }
      }
    }
    for (final o in b.vehicles.skip(i + 1)) {
      if (_far(v, o) < 1.7) out.add('${d.name}: vehicle $i on another');
    }
  }
  final (x, y, z) = battleCameraOf(d, b).position;
  final p = _taken(d, x, z, y);
  if (p != null) out.add('${d.name}: the camera $p');
  return out;
}

/// [d] with every spot of every kind, asked for in [order].
RoomDesign _all(RoomDesign d, List<BattleSide> order) {
  var b = d.battle!;
  for (final side in order) {
    for (var i = b.spotsOf(side).length; i < side.max; i++) {
      final s = b.nextSpotOf(d, side);
      if (s == null) break;
      b = b.withSpots(side, [...b.spotsOf(side), s]);
    }
  }
  return d.copyWith(battle: () => b);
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
      // The huge enemy and the parked vehicles too, whichever was first.
      for (final order in [
        BattleSide.values,
        BattleSide.values.reversed.toList(),
      ]) {
        final all = _all(d, order);
        expect(_problems(all), isEmpty, reason: '$order');
        expect(repairRoom(all).battle, all.battle);
      }
      // A place with its battle made for it: that one too, and what is
      // added to it.
      if (sample.battle case final made?) {
        for (final side in BattleSide.values) {
          for (final s in made.spotsOf(side)) {
            expect(battleSideSpotTaken(sample, made, s, side), isFalse);
          }
        }
        expect(_problems(sample), isEmpty);
        expect(_problems(_all(sample, BattleSide.values)), isEmpty);
      }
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
      expect(_problems(_all(d, BattleSide.values)), isEmpty);
    }
  });

  test('sides turned to face along x: the huge enemy is still behind its '
      'group, the vehicles behind the party', () {
    const b = RoomBattle(
      party: [BattleSpot(-3, -0.7), BattleSpot(-3, 0.7)],
      enemies: [BattleSpot(3, -1), BattleSpot(3, 1)],
    );
    final all = _all(park.copyWith(battle: () => b), BattleSide.values);
    expect(_problems(all), isEmpty);
    expect(all.battle!.huge!.x, greaterThan(4.5));
    expect(all.battle!.vehicles, hasLength(4));
    for (final v in all.battle!.vehicles) {
      expect(v.x, lessThan(-4.5));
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
