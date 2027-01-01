// A building's own paving (AreaBuilding.paving): level with its floor and
// flat out to the street's, its edges straight, beside a street that
// bends or not.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _lots(
  List<(int, int)> street, {
  double paving = 1.5,
  bool front = true,
}) => repairRoom(
  RoomDesign(
    name: 'Lots',
    width: 160,
    depth: 110,
    floor: 'phGrass',
    outdoor: true,
    streets: [RoomStreet(id: 's', points: street)],
    buildings: [
      for (final (i, x) in [24, 44, 64, 84, 116].indexed)
        BuildingType.shop
            .make('b$i', x, 30)
            .copyWith(width: 20, depth: 18, paving: paving, pavingFront: front),
    ],
  ),
);

double _at(double Function(RoomDesign, double, double) f, RoomDesign d, x, z) =>
    f(d, (x + d.widthM / 2) * 2, (z + d.depthM / 2) * 2);

void main() {
  const streets = {
    'bending': [(4, 58), (60, 63), (110, 70), (156, 62)],
    'straight': [(4, 62), (156, 62)],
    'far': [(4, 90), (156, 90)],
  };
  for (final MapEntry(:key, :value) in streets.entries) {
    for (final (paving, front) in [(1.5, true), (2.5, false), (3.0, true)]) {
      test('$key street, $paving m of paving${front ? ', front' : ''}', () {
        final d = _lots(value, paving: paving, front: front);
        final net = streetNetOf(d);
        final (x0, _, _, z1) = buildingRect(d, d.buildings.first);
        final x1 = buildingRect(d, d.buildings[3]).$3;
        final floor = buildingFloorBefore(d, d.buildings.first);
        expect(floor, closeTo(0.12, 1e-6));
        // Flat, level with the floor, from the walls to the road.
        for (var x = x0; x <= x1; x += 0.37) {
          for (var z = z1 + 0.01; z < z1 + 8; z += 0.17) {
            if (net.road(x, z) < 0) break;
            if (net.paved(x, z) >= 0) continue;
            expect(
              _at(groundAtGrid, d, x, z),
              closeTo(floor, 1e-6),
              reason: '$x, $z',
            );
          }
        }
        // Its edge runs straight past where one lot meets the next.
        for (var x = x0 + 0.3; x < x1 - 0.3; x += 0.21) {
          final z = z1 + paving;
          expect(net.paved(x, z - 0.02), lessThan(0));
          if (net.outer(x, z) > lotGap + 0.05) {
            expect(net.paved(x, z + 0.02), greaterThan(0), reason: '$x');
          }
        }
      });
    }
  }

  test('a gap too narrow for ground of its own is paved over', () {
    // (The street's pavement 0.25 m past the lots', then 0.75 m.)
    for (final (street, open) in [(64, false), (65, true)]) {
      final d = _lots([(4, street), (156, street)], paving: 2.5);
      final net = streetNetOf(d);
      final (x0, _, _, z1) = buildingRect(d, d.buildings.first);
      var grass = false;
      for (var z = z1; net.road(x0 + 5, z) > 0; z += 0.05) {
        if (net.paved(x0 + 5, z) > 0) grass = true;
      }
      expect(grass, open, reason: 'street at $street');
    }
  });

  test('its shadow lies on the paving, never under it', () {
    final d = _lots(streets['bending']!);
    final root = buildRoomModel(d).root;
    var checked = 0;
    for (final part in root.children) {
      if (!part.name.endsWith('_shadow') || part.mesh == null) continue;
      final p = part.mesh!.positions;
      for (var i = 0; i < p.length; i += 3) {
        final y = _at(groundAtGrid, d, p[i], p[i + 2]);
        expect(p[i + 1], greaterThan(y), reason: '${p[i]}, ${p[i + 2]}');
        checked++;
      }
    }
    expect(checked, greaterThan(100));
  });
}
