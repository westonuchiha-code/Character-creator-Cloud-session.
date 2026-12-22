// Wall things on outdoor fences (rules.dart fenceFit): every wall thing,
// on fences from the lowest to the highest, on flat ground and on a
// terrain: where one is placed its top is no higher than the fence's top
// anywhere along it and its bottom no lower than the ground; a thing too
// tall for a fence is lowered to its top (the party lights' hooks on the
// fence's top) or refused. The built fence follows the ground under it.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _yard(double fence, {bool hill = false}) {
  var d = RoomDesign(
    name: 'Yard',
    width: 40,
    depth: 20,
    floor: 'grass',
    outdoor: true,
    fence: fence,
  );
  if (hill) {
    var t = RoomTerrain.flat(d);
    // (A rise across the back fence, its top about 1 m.)
    for (var i = 0; i < 3; i++) {
      t = t.brush(TerrainTool.raise, 10, 1, 6, 6)!;
    }
    d = d.copyWith(terrain: () => t);
  }
  return d;
}

final _wallThings = [
  for (final t in roomObjects)
    if (t.mount == RoomMount.wall) t,
];

void main() {
  test('every wall thing fits under the fence top, above the ground', () {
    expect(_wallThings.length, greaterThan(5));
    var placed = 0, lowered = 0;
    for (final hill in [false, true]) {
      for (final fence in [0.6, 1.0, 1.6, 2.0]) {
        final d = _yard(fence, hill: hill);
        for (final t in _wallThings) {
          for (final x in [4, 16]) {
            final (n, _) = placeObject(d, t.id, x, 0, 0);
            if (n == null) continue;
            final o = n.objects.last;
            final (cx, y, cz, _) = objectPlacement(n, o);
            final (lo, hi) = wallThingSpan(t);
            final (w, _) = t.footprint(o.turn);
            final half = w * RoomDesign.cell / 2;
            var gLo = double.infinity, gHi = double.negativeInfinity;
            for (var i = 0; i <= 8; i++) {
              final g = groundHeight(n, cx - half + 2 * half * i / 8, cz);
              gLo = gLo < g ? gLo : g;
              gHi = gHi > g ? gHi : g;
            }
            expect(
              y + hi,
              lessThanOrEqualTo(gLo + fence + 1e-6),
              reason: '${t.id} on a $fence m fence (hill: $hill): its top',
            );
            expect(
              y + lo,
              greaterThanOrEqualTo(gHi - 0.006),
              reason: '${t.id} on a $fence m fence (hill: $hill): its foot',
            );
            placed++;
            if (y < groundHeight(n, cx, cz) - 1e-6) lowered++;
          }
        }
      }
    }
    expect(placed, greaterThan(_wallThings.length));
    expect(lowered, greaterThan(0));
  });

  test("the party lights' hooks are on a 1.6 m fence's top", () {
    final d = _yard(1.6);
    final (n, why) = placeObject(d, 'grLights', 14, 0, 0);
    expect(n, isNotNull, reason: why);
    final (_, y, _, _) = objectPlacement(n!, n.objects.last);
    final (_, hi) = wallThingSpan(roomObjectType('grLights')!);
    expect(y + hi, closeTo(1.6, 1e-6));
    // (Indoors they hang as they always did.)
    expect(roomObjectType('grLights')!.height, greaterThan(2));
  });

  test('a fence on a terrain follows the ground', () {
    final d = _yard(1.2, hill: true);
    final m = buildRoomModel(d);
    final back = m.root.children.firstWhere((p) => p.name == 'wall_back');
    expect(back.extras['followsGround'], isTrue);
    final inside = back.children.firstWhere((p) => p.name.endsWith('_inside'));
    final pos = inside.mesh!.positions;
    final at = back.position;
    var checked = 0;
    for (var v = 0; v < pos.length; v += 3) {
      // (The back wall runs along +x from its start.)
      final x = at.x + pos[v], z = at.z + pos[v + 2];
      final g = groundHeight(d, x, z);
      final y = pos[v + 1];
      if ((y - (g + 1.2)).abs() < 1e-3) checked++;
      expect(y, inInclusiveRange(g - fenceSink - 1e-3, g + 1.2 + 1e-3));
    }
    expect(checked, greaterThan(10));
    // (Its top reaches over the rise: higher in the middle.)
    final ys = Float32List.fromList([
      for (var v = 1; v < pos.length; v += 3) pos[v],
    ])..sort();
    expect(ys.last, greaterThan(1.2 + 0.5));
  });
}
