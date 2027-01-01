// The first town's plan: its six buildings are all there, nothing stands
// on a way people walk, the jetty meets the shore and the benches look
// at the lake.
import 'dart:math' as math;

import 'package:export_assets/insides.dart';
import 'package:export_assets/town.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  final d = firstTown();
  // A thing's middle on the plan.
  (double, double) at(PlacedObject o) {
    final t = roomObjectType(o.type)!;
    final (w, deep) = o.turn.isEven ? (t.w, t.d) : (t.d, t.w);
    return ((o.x + w / 2) / 2 - townWide / 2, (o.z + deep / 2) / 2 - townNorth);
  }

  test('every building is kept, each on its own', () {
    expect(
      {for (final b in d.buildings) b.id},
      {for (final p in TownPlace.values) p.name},
    );
    final fixed = repairRoom(d);
    expect(fixed.buildings.length, d.buildings.length);
    expect(fixed.objects.length, d.objects.length);
    expect(fixed.paths.length, townWays.length + townBeyond.length);
  });

  test('no shop in the first town: every building but the lab is a home, '
      'and each has its inside', () {
    // (The lab and the gamer's house keep their bags of rubbish.)
    const shop = ['sfPostBox', 'sfBinSquare'];
    expect(d.objects.where((o) => shop.contains(o.type)), isEmpty);
    final insideNames = {for (final make in insides.values) make().name};
    for (final b in d.buildings) {
      expect(b.sign, isFalse, reason: b.id);
      expect(insideNames, contains(b.rooms['door']), reason: b.id);
    }
  });

  test('nothing stands on a way', () {
    for (final o in d.objects) {
      if (o.type.startsWith('bcJetty')) continue;
      final (x, z) = at(o);
      for (final w in townWays) {
        expect(w.outside(x, z), greaterThan(0), reason: '${o.id} on ${w.id}');
      }
    }
  });

  test('the jetty starts on land, level with its boards', () {
    final first = d.objects.firstWhere((o) => o.type == 'bcJetty');
    final (x, z) = at(first);
    double land(double x, double z) =>
        walkSoilAtGrid(d, (x + townWide / 2) * 2, (z + townNorth) * 2);
    final (px, pz) = placed(x, z - 2);
    expect(waterSurfaceAt(d, px, pz), isNull);
    final (_, y, _, _) = objectPlacement(d, first);
    // (Within a step, up or down.)
    expect((y + 0.7 - land(x, z - 2)).abs(), lessThan(0.25));
  });

  test('the benches look at the lake', () {
    final benches = d.objects.where((o) => o.type == 'sfBench').toList();
    expect(benches, hasLength(2));
    for (final o in benches) {
      // (Turn 0 looks to the south, where the water is.)
      expect(o.turn, 0);
      expect(at(o).$2, lessThan(lake.$2 - lake.$4 / 2 + 1));
    }
  });

  test('you start on your own path and the way out is on the way north', () {
    expect(d.marks.map((m) => m.kind), [
      MarkKind.start, MarkKind.exit, MarkKind.npc, MarkKind.npc, //
    ]);
    for (final m in d.marks) {
      expect(m.x.abs(), lessThan(townWalkWide / 2), reason: m.kind.name);
      expect(m.z.abs(), lessThan(townWalkDeep / 2), reason: m.kind.name);
      final x = m.x, z = m.z - placed(0, 0).$2;
      // (Who stands about stands beside the ways, not on them.)
      final on = m.kind == MarkKind.npc ? 0.6 : 0.0;
      expect(
        townWays.any((w) => w.outside(x, z) < on),
        m.kind != MarkKind.npc,
        reason: '${m.kind.name}: $x, $z',
      );
    }
  });

  test('a fence leaves its way in where the door is, and the path goes '
      'through it', () {
    final runs = {for (final r in fenceLayout(d)) r.fence.building: r};
    expect(runs, isNotEmpty);
    for (final b in d.buildings) {
      final run = runs[b.id];
      if (run == null) continue;
      final o = buildingDoors(b).first;
      final (dx, _, _) = buildingToRoom(d, b, 0, o.x, 0, o.z);
      // (Every fenced house here faces the front or the back.)
      for (final p in run.panels) {
        if (p.gate) {
          expect(p.middle.$1, closeTo(dx, 0.01), reason: '${b.id} gate');
          continue;
        }
        for (final w in townWays) {
          for (var t = 0.0; t <= 1; t += 0.1) {
            final x = p.a.$1 + (p.b.$1 - p.a.$1) * t;
            final z = p.a.$3 + (p.b.$3 - p.a.$3) * t;
            expect(
              w.outside(x, z - placed(0, 0).$2),
              greaterThan(0),
              reason: '${p.id} across ${w.id}',
            );
          }
        }
      }
    }
  });

  test('the lane and the track go on past the town, and woods close the '
      'view behind them', () {
    // The town itself is where it was: its middle is the file's.
    expect(placed(0, 0), (0.0, 12.0));
    expect(inTownLand(-59.9, 4) && inTownLand(-3, -81.9), isTrue);
    expect(inTownLand(-60.1, 4) || inTownLand(-3, -82.1), isFalse);
    for (final id in townBeyond.keys) {
      final way = townWays.firstWhere((w) => w.id == id);
      final from = id == 'lane' ? way.line.first : way.line.last;
      final path = d.paths.firstWhere((p) => p.id == '${id}_beyond');
      expect(path.ground, way.ground);
      final (x, z) = placed(from.$1, from.$2);
      final first = d.cellCentre(path.points.first.$1, path.points.first.$2);
      expect((first.$1 - x).abs() + (first.$2 - z).abs(), lessThan(1));
    }
    // From wherever you can stand at either end, out to every side: trees
    // before the land runs out.
    final trees = [
      for (final l in liningLayout(d))
        for (final s in l.spans) s.line,
    ];
    bool closed(double x, double z, double a) {
      final dx = math.cos(a), dz = math.sin(a);
      for (final line in trees) {
        for (var k = 0; k + 1 < line.length; k++) {
          final (ax, _, az) = line[k];
          final (bx, _, bz) = line[k + 1];
          final ex = bx - ax, ez = bz - az;
          final det = dx * ez - dz * ex;
          if (det.abs() < 1e-9) continue;
          final t = ((ax - x) * ez - (az - z) * ex) / det;
          final u = ((ax - x) * dz - (az - z) * dx) / det;
          if (t > 0 && u >= -0.05 && u <= 1.05) return true;
        }
      }
      return false;
    }

    for (final (px, pz) in const [
      (-3.0, -81.0),
      (-8.0, -80.0),
      (3.0, -80.0),
      (-1.0, -60.0),
      (-59.0, 4.5),
      (-58.0, 8.0),
      (-58.0, 0.5),
      (-40.0, 3.0),
      (0.0, 4.0),
      (28.0, 14.0),
      (28.0, -16.0),
    ]) {
      final (x, z) = placed(px, pz);
      for (var deg = 0; deg < 360; deg++) {
        expect(
          closed(x, z, deg * math.pi / 180),
          isTrue,
          reason: 'from $px, $pz a bare edge at $deg degrees',
        );
      }
    }
  });
}
