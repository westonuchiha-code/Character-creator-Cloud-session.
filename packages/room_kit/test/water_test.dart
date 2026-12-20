// Water (water.dart): lakes and rivers on an outdoor terrain, their beds
// dug into the land, their surfaces never over the land beside them, a
// river's stepping down along its course, saved in the design and in the
// .glb as parts a game finds by name.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'walk_height_test.dart' show slope, worstGap;

void main() {
  const base = RoomDesign(
    name: 'Valley',
    width: 80,
    depth: 80,
    floor: 'phGrass',
    outdoor: true,
  );
  // (Rolling land falling to the front.)
  final land = slope(
    base,
    (i, j) => math.sin(i * 0.25) * 0.8 + math.cos(j * 0.3) * 0.6 - j * 0.12,
  );
  const lake = RoomWater(id: 'pond', points: [(30, 24)], width: 12, length: 9);
  const river = RoomWater(
    id: 'brook',
    kind: WaterKind.river,
    points: [(4, 40), (24, 52), (48, 60), (76, 74)],
    width: 3,
    depth: 0.8,
    colour: 0xFF3A68A8,
    shore: 'phSand',
    beach: 2,
  );
  final d = repairRoom(
    base.copyWith(terrain: () => land, waters: [lake, river]),
  );

  test('saved and read back; none without an outdoor terrain', () {
    expect(d.waters, [lake, river]);
    // (The terrain's heights are kept to the millimetre, so compare the
    // waters and the file.)
    final back = RoomDesign.fromJson(d.toJson())!;
    expect(back.waters, d.waters);
    expect(back.toJson(), d.toJson());
    expect(repairRoom(base.copyWith(waters: const [lake])).waters, isEmpty);
    // (Same ids: one kept; a river needs two points.)
    final odd = repairRoom(
      base.copyWith(
        terrain: () => land,
        waters: const [
          lake,
          lake,
          RoomWater(id: 'r', kind: WaterKind.river, points: [(3, 3)]),
        ],
      ),
    );
    expect(odd.waters, [lake]);
    // (Sizes kept within their limits.)
    final big = RoomWater.fromJson({
      'id': 'x',
      'points': [
        [1, 1],
      ],
      'width': 500,
      'depth': 0,
    })!;
    expect(big.width, RoomWater.maxWidth);
    expect(big.depth, RoomWater.minDepth);
  });

  test('surfaces lie under the land round them; a river only falls', () {
    final shapes = waterShapesOf(d);
    expect(shapes, hasLength(2));
    for (final s in shapes) {
      // (Every point just outside the edge stands over the water.)
      for (var x = s.x0; x <= s.x1; x += 0.25) {
        for (var z = s.z0; z <= s.z1; z += 0.25) {
          final (o, level) = s.at(x, z);
          if (o > 0.3 && o < 0.6) {
            expect(
              groundHeight(d, x, z),
              greaterThan(level),
              reason: '${s.water.id} spills at ($x, $z)',
            );
          }
        }
      }
    }
    final levels = shapes.last.levels;
    for (var i = 1; i < levels.length; i++) {
      expect(levels[i], lessThanOrEqualTo(levels[i - 1]));
    }
  });

  test('the land is dug under the water, and walking is on the land drawn', () {
    for (final s in waterShapesOf(d)) {
      var inside = 0;
      for (var x = s.x0; x <= s.x1; x += 0.5) {
        for (var z = s.z0; z <= s.z1; z += 0.5) {
          final w = waterSurfaceAt(d, x, z);
          // (A metre in from the edge: the shore's slope is drawn across
          // the waterline.)
          if (w == null || s.at(x, z).$1 > -1) continue;
          inside++;
          expect(groundHeight(d, x, z), lessThan(w - 0.1));
        }
      }
      expect(inside, greaterThan(20));
    }
    final (worst, _, _, _) = worstGap(d);
    expect(worst, lessThan(0.005));
  });

  test('in the .glb: a part each, its surface, colour and list', () {
    final j = glbJson(exportRoomGlb(d));
    final nodes = (j['nodes']! as List).cast<Map>();
    final shapes = waterShapesOf(d);
    for (final s in shapes) {
      final n = nodes.firstWhere((n) => n['name'] == 'water_${s.water.id}');
      expect(n.containsKey('mesh'), isTrue);
      final x = n['extras'] as Map;
      expect(RoomWater.fromJson(x['water']), s.water);
      expect((x['surface'] as List).length, s.levels.length);
      expect(x.containsKey('outline'), s.water.kind == WaterKind.lake);
    }
    final mats = (j['materials']! as List).cast<Map>();
    expect(mats.any((m) => m['name'] == 'water:3e7c8c'), isTrue);
    expect(mats.any((m) => m['name'] == 'water:3a68a8'), isTrue);
    final x = j['extras']! as Map;
    expect(
      [for (final w in x['waters'] as List) w['node']],
      ['water_pond', 'water_brook'],
    );
    expect(RoomDesign.fromJson(x['design'])!.waters, d.waters);
  });
}
