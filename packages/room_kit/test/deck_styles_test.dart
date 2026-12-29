// A deck's dressed parts (deck_build.dart): column styles, arches
// between them, a banister or an iron rail: whole on every deck height,
// where they should be, in the .glb; none of them on an old deck.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _room({
  double height = 2.8,
  String? columns,
  String? arches,
  String? rail,
  int? trim,
  bool solid = false,
  bool second = false,
  int width = 24,
  int depth = 5,
  bool ramp = false,
  List<RoomOpening> openings = const [],
}) => repairRoom(
  RoomDesign(
    name: 'Decks',
    width: 24,
    depth: 20,
    height: 8,
    openings: openings,
    decks: [
      RoomDeck(
        id: 'k',
        x: 0,
        z: 0,
        width: width,
        depth: depth,
        height: height,
        solid: solid,
        columns: columns,
        arches: arches,
        rail: rail,
        trim: trim,
        stairs: width < 20
            ? const []
            : [
                RoomStair(
                  id: 's',
                  side: RoomWall.front,
                  at: 18,
                  width: 3,
                  ramp: ramp,
                ),
              ],
      ),
      if (second)
        RoomDeck(
          id: 'k2',
          x: 0,
          z: 5,
          width: 4,
          depth: 8,
          height: height,
          rail: rail,
        ),
    ],
  ),
);

Iterable<RoomPart> _parts(RoomPart p) sync* {
  yield p;
  for (final c in p.children) {
    yield* _parts(c);
  }
}

/// Every corner of deck [id]'s dressed parts.
List<Vector3> _trim(RoomDesign d, [String id = 'k']) => [
  for (final p in _parts(buildRoomModel(d).root))
    if (p.name.startsWith('deck_${id}_trim'))
      for (var i = 0; i < p.mesh!.positions.length; i += 3)
        Vector3(
          p.mesh!.positions[i],
          p.mesh!.positions[i + 1],
          p.mesh!.positions[i + 2],
        ),
];

void main() {
  test('every column and arch style, every height: floor to slab', () {
    for (final c in [null, for (final s in RoomDeck.columnStyles) s.$1]) {
      for (final a in [null, for (final s in RoomDeck.archStyles) s.$1]) {
        if (c == null && a == null) continue;
        for (final h in [1.0, 1.6, 2.4, 3.2, 4.0]) {
          for (final (w, dd) in [(24, 5), (6, 4), (2, 2)]) {
            final d = _room(
              height: h,
              columns: c,
              arches: a,
              width: w,
              depth: dd,
            );
            final v = _trim(d);
            final why = '$c $a $h $w x $dd';
            expect(v, isNotEmpty, reason: why);
            var lo = 9.0, hi = 0.0;
            for (final p in v) {
              expect(p.x.isFinite && p.y.isFinite && p.z.isFinite, isTrue);
              lo = math.min(lo, p.y);
              hi = math.max(hi, p.y);
              // (Under the deck, no further out than its edge.)
              expect(p.x, inInclusiveRange(-6.001, -6 + w * 0.5 + 0.001));
              expect(p.z, inInclusiveRange(-5.001, -5 + dd * 0.5 + 0.001));
            }
            expect(lo, closeTo(0, 1e-6), reason: why);
            expect(hi, closeTo(h - RoomDeck.slab, 1e-6), reason: why);
            // (Room to walk under the arches: over 1.7 m in the middle.)
            if (a != null && h >= 2.4 && w == 24) {
              final mid = d.cellCentre(3, dd - 1);
              final over = v.where(
                (p) => (p.x - mid.$1).abs() < 0.3 && (p.z - mid.$2).abs() < 0.2,
              );
              expect(over, isNotEmpty);
              expect(over.map((p) => p.y).reduce(math.min), greaterThan(1.7));
            }
          }
        }
      }
    }
  });

  test('a rail along the open edges, down the stairs, not over a joint', () {
    for (final (rail, _) in RoomDeck.railStyles) {
      for (final ramp in [false, true]) {
        for (final solid in [false, true]) {
          final d = _room(rail: rail, ramp: ramp, solid: solid, second: true);
          expect(d.decks, hasLength(2));
          final names = [
            for (final p in _parts(buildRoomModel(d).root)) p.name,
          ];
          final v = _trim(d);
          if (rail == 'open') {
            expect(v, isEmpty);
            expect(names, isNot(contains('deck_k_trim')));
            continue;
          }
          // (Along the front edge, at z = -2.5: up to a metre over it.)
          final front = v.where((p) => (p.z + 2.55).abs() < 0.12).toList();
          expect(
            front.map((p) => p.y).reduce(math.max),
            closeTo(2.8 + 1, 0.01),
          );
          // (None where the second deck goes on: x from -6 to -4.)
          expect(front.any((p) => p.x < -4.1), isFalse, reason: rail);
          expect(front.any((p) => p.x > -3.9 && p.x < 0), isTrue);
          // (None across the stairs' top: x 3 to 4.5.)
          expect(front.any((p) => p.x > 3.2 && p.x < 4.3), isFalse);
          // (Down the flight to a post at its foot, never through it.)
          expect(v.map((p) => p.y).reduce(math.min), lessThan(0.45));
          expect(v.map((p) => p.y).reduce(math.min), greaterThan(-1e-6));
        }
      }
    }
  });

  test('walking is as it was: columns in the way, arches not', () {
    final plain = WalkMap(_room());
    final d = _room(columns: 'pier', arches: 'round', rail: 'banister');
    final w = WalkMap(d);
    for (var x = -5.9; x < 6; x += 0.31) {
      for (var z = -4.9; z < 5; z += 0.31) {
        expect(w.surfaces(x, z), plain.surfaces(x, z));
      }
    }
  });

  test('window light goes through a rail, not through a parapet', () {
    final o = [
      RoomOpening.of(
        'w',
        openingStyle('tallLeaded'),
        RoomWall.left,
        6,
      ).copyWith(light: () => 0xFFFFFFFF, tall: () => 4, width: 4),
    ];
    double cast(String? rail) {
      final d = repairRoom(
        RoomDesign(
          name: 'Light',
          width: 20,
          depth: 16,
          height: 6,
          openings: o,
          decks: [
            RoomDeck(
              id: 'k',
              x: 4,
              z: 4,
              width: 4,
              depth: 8,
              height: 1.4,
              rail: rail,
            ),
          ],
        ),
      );
      var a = 0.0;
      for (final p in _parts(buildRoomModel(d).root)) {
        if (p.extras['windowLight'] == null) continue;
        final m = p.mesh!;
        for (var t = 0; t < m.indices.length; t += 3) {
          Vector3 at(int k) {
            final i = m.indices[t + k] * 3;
            return Vector3(
              m.positions[i],
              m.positions[i + 1],
              m.positions[i + 2],
            );
          }

          a += (at(1) - at(0)).cross(at(2) - at(0)).length / 2;
        }
      }
      return a;
    }

    expect(cast('banister'), greaterThan(cast(null) + 0.3));
  });

  test('saved, and in the .glb; an old deck says none of it', () {
    final d = _room(
      columns: 'twisted',
      arches: 'pointed',
      rail: 'iron',
      trim: 0xFF3CA8A0,
    );
    expect(RoomDesign.fromJson(d.toJson()), d);
    final j = glbJson(exportRoomGlb(d));
    final n = (j['nodes']! as List).cast<Map>();
    final deck = n.firstWhere((n) => n['name'] == 'deck_k');
    final e = deck['extras'] as Map;
    expect(
      (e['columnStyle'], e['arches'], e['rail'], e['parapet']),
      ('twisted', 'pointed', 'iron', 1),
    );
    expect(n.any((n) => '${n['name']}'.startsWith('deck_k_trim')), isTrue);
    final old = _room();
    final k = (old.toJson()['decks']! as List).single as Map;
    for (final key in ['columns', 'arches', 'rail', 'trim']) {
      expect(k.containsKey(key), isFalse);
    }
    expect(_trim(old), isEmpty);
    // (A solid ledge takes a rail, no columns.)
    final ledge = _room(columns: 'pier', arches: 'low', solid: true);
    expect(
      (ledge.decks.single.columns, ledge.decks.single.arches),
      (null, null),
    );
  });
}
