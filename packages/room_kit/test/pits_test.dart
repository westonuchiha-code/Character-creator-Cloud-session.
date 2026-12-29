// Pits in indoor floors, liquids standing in them, more and higher decks
// with flights between them, and tall rooms: saved, read back, made
// whole, placed round, walked, built and exported. In the exported file:
// what a game is told is solid is what is seen, no wall nobody sees and
// no hole anyone could see out through.
import 'dart:convert';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// A room 10 × 10 m, an L (its back right corner cut out), with a door.
RoomDesign _room({
  List<RoomPit> pits = const [],
  List<RoomDeck> decks = const [],
  double height = 4,
  bool rough = false,
  bool vaulted = false,
}) => RoomDesign(
  name: 'Pits',
  width: 20,
  depth: 20,
  height: height,
  rough: rough,
  vaulted: vaulted,
  floor: 'dgSewerGrime',
  walls: 'dgSewerBrick',
  cut: {
    for (var x = 14; x < 20; x++)
      for (var z = 0; z < 6; z++) (x, z),
  },
  openings: const [
    RoomOpening(
      id: 'door1',
      kind: OpeningKind.door,
      wall: RoomWall.front,
      at: 9,
      width: 2,
    ),
  ],
  decks: decks,
  pits: pits,
);

/// Pits in every place that matters: a bottomless one in the corner, one
/// with stairs in the middle, two against a wall opening into each other
/// (one wet), one round the inner corner.
const _pits = [
  RoomPit(id: 'dark', x: 0, z: 0, width: 5, depth: 6, bottomless: true),
  RoomPit(
    id: 'dry',
    x: 7,
    z: 2,
    width: 5,
    depth: 9,
    deep: 1.6,
    edge: PitEdge.kerb,
    stairs: [
      RoomStair(id: 'down', side: RoomWall.back, at: 8),
      RoomStair(id: 'ramp', ramp: true, side: RoomWall.front, at: 11, width: 1),
    ],
  ),
  RoomPit(
    id: 'pool',
    x: 14,
    z: 6,
    width: 6,
    depth: 5,
    deep: 2.5,
    liquid: PitLiquid.sewage,
    level: 0.5,
  ),
  RoomPit(
    id: 'shelf',
    x: 14,
    z: 11,
    width: 3,
    depth: 4,
    deep: 0.8,
    liquid: PitLiquid.sewage,
    level: 0.5,
    edge: PitEdge.none,
  ),
];

/// Three ledges, each reached from the one before.
const _decks = [
  RoomDeck(
    id: 'one',
    x: 0,
    z: 14,
    width: 8,
    depth: 6,
    height: 1.2,
    solid: true,
    stairs: [RoomStair(id: 's1', side: RoomWall.right, at: 14)],
  ),
  RoomDeck(
    id: 'two',
    x: 0,
    z: 8,
    width: 4,
    depth: 6,
    height: 2.2,
    solid: true,
    stairs: [
      RoomStair(id: 's2', side: RoomWall.front, at: 0, width: 2, base: 1.2),
    ],
  ),
];

typedef _Tri = (Vector3, Vector3, Vector3, String);

/// Every triangle of the room itself in its exported file, by node.
Future<List<_Tri>> _drawn(RoomDesign d) async {
  final out = <_Tri>[];
  void walk(Node n, Matrix4 at, String of) {
    // (Not the things standing in it or hung on its walls.)
    if (n.name.startsWith('obj_')) return;
    final m = at * n.local;
    final name = n.name.startsWith(RegExp('floor|pit_|wall_|ceiling|deck_'))
        ? n.name
        : of;
    final mesh = n.mesh;
    if (mesh != null && !name.endsWith('_liquid') && name.isNotEmpty) {
      Vector3 v(int i) => m.transformed3(
        Vector3(
          mesh.positions[i * 3],
          mesh.positions[i * 3 + 1],
          mesh.positions[i * 3 + 2],
        ),
      );
      for (var i = 0; i < mesh.indices.length; i += 3) {
        out.add((
          v(mesh.indices[i]),
          v(mesh.indices[i + 1]),
          v(mesh.indices[i + 2]),
          name,
        ));
      }
    }
    for (final c in n.children) {
      walk(c, m, name);
    }
  }

  walk((await loadGltfModel(exportRoomGlb(d))).node, Matrix4.identity(), '');
  return out;
}

/// How far along [dir] from [o] triangle [t] is (null: missed).
double? _hit(Vector3 o, Vector3 dir, _Tri t) {
  final e1 = t.$2 - t.$1, e2 = t.$3 - t.$1;
  final p = dir.cross(e2);
  final det = e1.dot(p);
  if (det.abs() < 1e-12) return null;
  final s = o - t.$1;
  final u = s.dot(p) / det;
  if (u < -1e-7 || u > 1 + 1e-7) return null;
  final q = s.cross(e1);
  final v = dir.dot(q) / det;
  if (v < -1e-7 || u + v > 1 + 1e-7) return null;
  final k = e2.dot(q) / det;
  return k > 1e-6 ? k : null;
}

/// How far along [dir] from [o] the solid [s] starts (0: inside it;
/// null: missed). A wedge is its box cut by its slope.
double? _solid(Vector3 o, Vector3 dir, Map<String, Object?> s) {
  final lo = (s['min']! as List).cast<num>(),
      hi = (s['max']! as List).cast<num>();
  var a = 0.0, b = double.infinity;
  bool cut(double at, double by) {
    // (Inside where at + by·k <= 0.)
    if (by.abs() < 1e-12) return at <= 1e-9;
    final k = -at / by;
    by > 0 ? b = math.min(b, k) : a = math.max(a, k);
    return a <= b;
  }

  for (var i = 0; i < 3; i++) {
    if (!cut(o[i] - hi[i], dir[i]) || !cut(lo[i] - o[i], -dir[i])) return null;
  }
  if (s['shape'] == 'wedge') {
    // Height over the slope: the top on one side, the foot on the other.
    // `down` points from the top to the foot.
    final down = (s['down']! as List).cast<num>();
    final axis = down[0] != 0 ? 0 : 2;
    final up = down[axis] < 0;
    final run = hi[axis] - lo[axis], rise = hi[1] - lo[1];
    final g = (up ? 1 : -1) * rise / run;
    final from = up ? lo[axis] : hi[axis];
    if (!cut(o[1] - lo[1] - g * (o[axis] - from), dir[1] - g * dir[axis])) {
      return null;
    }
  }
  return a;
}

/// Rays from the air of [d] in all directions: each meets something
/// drawn, and what a game is told is solid starts where it is seen to.
Future<void> _seenIsSolid(RoomDesign d, {int rays = 2500}) async {
  final drawn = await _drawn(d);
  final solids = roomSolids(d);
  final rnd = math.Random(7);
  final wrong = <String>[];
  // Whether [p] is in a step, which stands up out of its flight's slope.
  bool inStep(Vector3 p) => solids.any((s) {
    if (s['shape'] != 'wedge') return false;
    final foot = (s['min']! as List<double>)[1];
    if (p.y < foot) return false;
    final low = Vector3(p.x, math.max(foot, p.y - 0.24), p.z);
    return _solid(low, Vector3(0, 1, 0), s) == 0;
  });
  var met = 0;
  for (var tries = 0; met < rays && tries < rays * 20; tries++) {
    final x = (rnd.nextDouble() - 0.5) * d.widthM;
    final z = (rnd.nextDouble() - 0.5) * d.depthM;
    final cx = ((x + d.widthM / 2) / RoomDesign.cell).floor();
    final cz = ((z + d.depthM / 2) / RoomDesign.cell).floor();
    if (!d.isFloor(cx, cz)) continue;
    final low = d.pitAt(cx, cz)?.built ?? 0;
    // (Under where an arch springs from.)
    final top = d.height - vaultRise(d).$2;
    final o = Vector3(x, rnd.nextDouble() * (top + low) - low, z);
    final dir = Vector3(
      rnd.nextDouble() * 2 - 1,
      rnd.nextDouble() * 2 - 1,
      rnd.nextDouble() * 2 - 1,
    );
    if (dir.length < 0.1) continue;
    dir.normalize();
    double? solid;
    var of = '';
    for (final s in solids) {
      final k = _solid(o, dir, s);
      if (k != null && (solid == null || k < solid)) {
        solid = k;
        of = '${s['of']}${s['shape'] ?? ''}';
      }
    }
    // (In a step, which stands up out of its flight's slope.)
    if (solid == 0 || inStep(o)) continue;
    double? seen;
    var name = '';
    for (final t in drawn) {
      final k = _hit(o, dir, t);
      if (k != null && (seen == null || k < seen)) {
        seen = k;
        name = t.$4;
      }
    }
    met++;
    String at() => 'from $o along $dir: solid $of $solid, seen $name $seen';
    // Out through a doorway?
    bool out() => d.openings.any((w) {
      final along = w.wall.alongX;
      final at = switch (w.wall) {
        RoomWall.back => -d.depthM / 2,
        RoomWall.front => d.depthM / 2,
        RoomWall.left => -d.widthM / 2,
        RoomWall.right => d.widthM / 2,
      };
      final k = (at - (along ? o.z : o.x)) / (along ? dir.z : dir.x);
      if (k <= 0) return false;
      final p = o + dir * k;
      final a =
          (along ? p.x + d.widthM / 2 : p.z + d.depthM / 2) / RoomDesign.cell;
      return a > w.at - 0.1 && a < w.at + w.width + 0.1 && p.y < w.top + 0.1;
    });
    if (solid == null || seen == null) {
      final dark = d.pits.any(
        (p) => p.bottomless && name == 'pit_${p.id}_floor',
      );
      if (!dark && !out()) wrong.add('open ${at()}');
      continue;
    }
    if ((seen - solid).abs() <= 0.02) continue;
    if (d.pits.any((p) => p.bottomless && name == 'pit_${p.id}_floor')) {
      continue;
    }
    // (Steps stand up to a step over their slope, an arch a little under
    // its strips, a door's frame and leaf in its wall.)
    final p = o + dir * seen;
    double off(Map<String, Object?> s) {
      final lo = (s['min']! as List).cast<num>();
      final hi = (s['max']! as List).cast<num>();
      var sum = 0.0;
      for (var i = 0; i < 3; i++) {
        final v = math.max(0.0, math.max(lo[i] - p[i], p[i] - hi[i]));
        sum += v * v;
      }
      return math.sqrt(sum);
    }

    if (name == 'ceiling' && seen < solid && solids.any((s) => off(s) < 0.2)) {
      continue;
    }
    if (name.endsWith('_build') && inStep(p + dir * 0.02)) continue;
    if (out()) continue;
    wrong.add(at());
  }
  expect(met, rays);
  expect(wrong, isEmpty, reason: '${wrong.length} of $met rays');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('kept', () {
    test('pits and flights between decks are saved and read back', () {
      final d = repairRoom(_room(pits: _pits, decks: _decks, height: 5));
      expect(d.pits.map((p) => p.id), ['dark', 'dry', 'pool', 'shelf']);
      expect(d.pit('dry')!.stairs.length, 2);
      expect(d.deck('two')!.stairs.single.base, 1.2);
      expect(RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson()))), d);
      expect(repairRoom(d), d, reason: 'whole already');
    });

    test('a room without any says nothing new', () {
      for (final r in roomSamples.where((r) => !hasHeights(r))) {
        final j = r.toJson();
        expect(j.containsKey('pits'), isFalse, reason: r.name);
      }
      final x = glbJson(exportRoomGlb(repairRoom(_room())))['extras'] as Map;
      expect(x.keys, isNot(containsAll(['pits'])));
      expect(x.containsKey('walk') || x.containsKey('solids'), isFalse);
    });

    test('numbers out of range come back in it', () {
      final d = repairRoom(
        _room(
          pits: const [
            RoomPit(id: 'a', x: 15, z: 15, width: 40, depth: 3, deep: 900),
            RoomPit(
              id: 'b',
              x: 1,
              z: 1,
              deep: 0.1,
              liquid: PitLiquid.water,
              level: 5,
            ),
          ],
        ),
      );
      final a = d.pit('a')!, b = d.pit('b')!;
      expect(a.x + a.width, lessThanOrEqualTo(20));
      expect(a.deep, RoomPit.maxDeep);
      expect(b.deep, RoomPit.minDeep);
      expect(b.level, lessThan(b.deep));
    });
  });

  group('where they go', () {
    test('not under a door, a ledge, stairs or another pit', () {
      final d = repairRoom(_room(decks: _decks, height: 5));
      RoomPit at(int x, int z, [int w = 2, int dp = 2]) =>
          RoomPit(id: 'p', x: x, z: z, width: w, depth: dp);
      expect(pitProblem(d, at(9, 18)), 'A door needs that space');
      expect(pitProblem(d, at(1, 15)), 'A solid ledge stands there');
      expect(pitProblem(d, at(9, 15)), 'Stairs stand there');
      expect(pitProblem(d, at(13, 0)), 'Off the floor');
      expect(pitProblem(d, at(10, 10)), isNull);
      expect(pitProblem(d, at(0, 0)), isNull, reason: 'in the corner');
      final two = d.copyWith(pits: [at(10, 10)]);
      expect(
        pitProblem(
          two,
          const RoomPit(id: 'q', x: 11, z: 11, width: 1, depth: 1),
        ),
        'Another pit is there',
      );
      expect(
        repairRoom(
          two.copyWith(
            pits: [
              at(9, 18),
              at(10, 10).copyWith(id: 'q'),
            ],
          ),
        ).pits.length,
        1,
      );
    });

    test('a liquid does not stand open in the side of a drier pit', () {
      final d = repairRoom(_room());
      const wet = RoomPit(
        id: 'wet',
        x: 4,
        z: 8,
        liquid: PitLiquid.water,
        level: 0.4,
      );
      const dry = RoomPit(id: 'dry', x: 8, z: 8);
      expect(pitProblem(d.copyWith(pits: const [wet]), dry), isNotNull);
      expect(
        pitProblem(
          d.copyWith(pits: const [wet]),
          dry.copyWith(liquid: () => PitLiquid.water, level: 0.4),
        ),
        isNull,
        reason: 'one sheet of water over both',
      );
    });

    test('nothing stands over a hole; beside one it does', () {
      final d = repairRoom(_room(pits: _pits));
      for (final t in ['dwBrazier', 'dgRubble', 'avChest', 'hlRunner']) {
        final (no, why) = placeObject(d, t, 8, 5, 0);
        expect(no, isNull, reason: t);
        expect(why, 'There is a pit there', reason: t);
      }
      final (yes, _) = placeObject(d, 'dwBrazier', 12, 5, 0);
      expect(yes, isNotNull);
      // Half over the edge is over the hole too.
      expect(placeObject(d, 'dwBrazier', 11, 5, 0).$1, isNull);
      // One standing there when a pit is dug: the repair says so by
      // taking it away, so the editor refuses.
      final (stood, _) = placeObject(repairRoom(_room()), 'avChest', 8, 5, 0);
      expect(repairRoom(stood!.copyWith(pits: _pits)).objects, isEmpty);
    });

    test('a flight joins the deck below, or is refused', () {
      final d = repairRoom(_room(decks: _decks, height: 5));
      final two = d.deck('two')!;
      final s = deckFlight(
        d,
        two,
        const RoomStair(id: 's2', side: RoomWall.front, at: 0),
      );
      expect(s!.base, 1.2);
      // The lower deck higher: the flight is shorter, still joined.
      final up = repairRoom(d.withDeck(d.deck('one')!.copyWith(height: 1.6)));
      expect(up.deck('two')!.stairs.single.base, 1.6);
      // Taken away: down to the floor.
      final gone = repairRoom(d.copyWith(decks: [two]));
      expect(gone.deck('two')!.stairs.single.base, 0);
    });

    test('many decks, far up, in a tall hall', () {
      final d = repairRoom(
        _room(
          height: 30,
          decks: [
            for (var i = 0; i < 9; i++)
              RoomDeck(
                id: 'k$i',
                x: (i % 3) * 4,
                z: 1 + (i ~/ 3) * 4,
                width: 2,
                depth: 2,
                height: 2.0 + i * 2.4,
              ),
          ],
        ),
      );
      expect(d.height, 30);
      expect(d.decks.length, 9);
      expect(d.decks.last.height, closeTo(21.2, 1e-9));
      final x = glbJson(exportRoomGlb(d))['extras'] as Map;
      expect((x['decks'] as List).length, 9);
    });
  });

  group('walked', () {
    test('down the stairs, not over the edge, not into deep water', () {
      final d = repairRoom(_room(pits: _pits));
      final w = WalkMap(d);
      (double, double) at(num x, num z) => (x / 2 - 5, z / 2 - 5);
      final (sx, sz) = at(9, 1);
      var (x, z, y) = (sx, sz, 0.0);
      for (var i = 0; i < 80; i++) {
        (x, z, y) = w.move(x, z, y, 0, 0.05);
      }
      expect(y, closeTo(-1.6, 1e-6), reason: 'on its floor');
      final (ex, ez) = at(13, 5);
      (x, z, y) = (ex, ez, 0.0);
      for (var i = 0; i < 80; i++) {
        (x, z, y) = w.move(x, z, y, -0.05, 0);
      }
      expect(y, 0, reason: 'stops at the edge');
      expect(x, greaterThan(at(12, 5).$1 - 0.01));
      final (px, pz) = at(17, 8);
      expect(w.surfaces(px, pz), isEmpty, reason: '2 m of water');
      final (qx, qz) = at(15, 13);
      expect(w.surfaces(qx, qz), [-0.8], reason: 'waded in');
      final (dx, dz) = at(2, 3);
      expect(w.surfaces(dx, dz), isEmpty, reason: 'bottomless');
    });

    test('from the floor up both ledges', () {
      final d = repairRoom(_room(decks: _decks, height: 5));
      final w = WalkMap(d);
      var (x, z, y) = (2.2, 2.5, 0.0);
      for (var i = 0; i < 80; i++) {
        (x, z, y) = w.move(x, z, y, -0.05, 0);
      }
      expect(y, closeTo(1.2, 1e-6));
      for (var i = 0; i < 42; i++) {
        (x, z, y) = w.move(x, z, y, 0, 0.05);
      }
      for (var i = 0; i < 55; i++) {
        (x, z, y) = w.move(x, z, y, -0.05, 0);
      }
      for (var i = 0; i < 90; i++) {
        (x, z, y) = w.move(x, z, y, 0, -0.05);
      }
      expect(y, closeTo(2.2, 1e-6));
    });
  });

  group('exported', () {
    test('what a game reads: pits, walk, solids', () {
      final d = repairRoom(_room(pits: _pits, decks: _decks, height: 5));
      final j = glbJson(exportRoomGlb(d));
      final x = j['extras'] as Map;
      final pits = {
        for (final p in (x['pits'] as List).cast<Map>()) p['pit']: p,
      };
      expect(pits.keys, ['dark', 'dry', 'pool', 'shelf']);
      expect(pits['dark']!['kind'], 'fall');
      expect(pits['dark']!['bottomless'], true);
      expect(pits['dark']!.containsKey('floorY'), isFalse);
      expect(pits['dry']!['kind'], 'floor');
      expect(pits['dry']!['floorY'], -1.6);
      final pool = pits['pool']!;
      expect(pool['kind'], 'water');
      expect((pool['liquid'] as Map)['surfaceY'], -0.5);
      expect((pool['liquid'] as Map)['depth'], 2);
      expect((pool['liquid'] as Map)['swim'], true);
      expect((pits['shelf']!['liquid'] as Map)['swim'], false);
      final names = {
        for (final n in (j['nodes'] as List).cast<Map>()) n['name'],
      };
      for (final p in d.pits) {
        expect(names, contains('pit_${p.id}'));
        final l = pits[p.id]!['liquid'] as Map?;
        if (l != null) expect(names, contains(l['node']));
      }
      final walk = (x['walk'] as List).cast<Map>();
      expect(walk.where((w) => w['of'] == 'pit_dark'), isEmpty);
      expect(walk.firstWhere((w) => w['of'] == 'pit_pool')['water'], -0.5);
      expect(
        {for (final w in walk) w['surface']},
        {'floor', 'deck', 'pit', 'stairs', 'ramp'},
      );
      // The floor to walk on is the plan less the holes and what stands
      // on it.
      var area = 0.0;
      for (final w in walk.where((w) => w['surface'] == 'floor')) {
        final b = (w['box'] as List).cast<num>();
        area += (b[2] - b[0]) * (b[3] - b[1]);
      }
      final free = [
        for (var a = 0; a < d.width; a++)
          for (var b = 0; b < d.depth; b++)
            if (d.isGround(a, b) &&
                d.deckAt(a, b) == null &&
                !stairCells(d).contains((a, b)))
              1,
      ].length;
      expect(area, closeTo(free * 0.25, 1e-6));
      expect(RoomDesign.fromJson(x['design']), d);
    });

    test('nothing solid unseen, nothing seen open: pits', () async {
      await _seenIsSolid(repairRoom(_room(pits: _pits)));
    });
    test('nothing solid unseen, nothing seen open: decks', () async {
      await _seenIsSolid(
        repairRoom(
          _room(
            height: 6,
            decks: [
              ..._decks,
              const RoomDeck(
                id: 'open',
                x: 12,
                z: 13,
                width: 8,
                depth: 7,
                height: 3,
                stairs: [RoomStair(id: 's3', side: RoomWall.back, at: 14)],
              ),
            ],
          ),
        ),
      );
    });
    test('nothing solid unseen, nothing seen open: the hall', () async {
      await _seenIsSolid(sunkenHallSample, rays: 1500);
    });
    test('no hole to see out through in a rough cave', () async {
      final d = repairRoom(_room(pits: _pits, rough: true));
      final drawn = await _drawn(d);
      final rnd = math.Random(3);
      for (var i = 0; i < 1200; i++) {
        final p = _pits[i % 3];
        final o = Vector3(
          (p.x + p.width / 2) / 2 - 5,
          i.isEven ? 0.6 : -1,
          (p.z + p.depth / 2) / 2 - 5,
        );
        final dir = Vector3(
          rnd.nextDouble() * 2 - 1,
          rnd.nextDouble() * 2 - 1,
          rnd.nextDouble() * 2 - 1,
        )..normalize();
        expect(
          drawn.any((t) => _hit(o, dir, t) != null),
          isTrue,
          reason: '$i: $o $dir',
        );
      }
    });

    test('darker the further down, never black where there is a floor', () {
      expect(pitLight(_pits[1], 0), greaterThan(pitLight(_pits[1], 1.9)));
      const deep = RoomPit(id: 'p', x: 0, z: 0, deep: 20);
      expect(pitLight(deep, 20), greaterThan(0.1));
      expect(
        pitLight(_pits[0], RoomPit.darkAt),
        lessThan(0.02),
        reason: 'bottomless: into the dark',
      );
    });

    test('in both looks, and each with the same places', () {
      final d = repairRoom(_room(pits: _pits, decks: _decks, height: 5));
      final a = glbJson(exportRoomGlb(d))['extras'] as Map;
      final b =
          glbJson(
                exportRoomGlb(d.copyWith(style: RoomStyle.realistic)),
              )['extras']
              as Map;
      for (final k in ['pits', 'walk', 'solids']) {
        expect(jsonEncode(b[k]), jsonEncode(a[k]), reason: k);
      }
    });
  });
}
