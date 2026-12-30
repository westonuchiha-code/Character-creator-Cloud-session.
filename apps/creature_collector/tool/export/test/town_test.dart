// The first town's plan: its six buildings are all there, nothing stands
// on a way people walk, the jetty meets the shore and the benches look
// at the lake.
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
    expect(fixed.paths.length, townWays.length);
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
}
