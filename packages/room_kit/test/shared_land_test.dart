// A room's land (streets, water, levels, linings) is worked out once for
// all its copies that only have other things in them: filling, loading or
// editing a big outdoor room took it anew for every thing (Cedar pass:
// half a minute with the picture standing still). A copy on other land
// has its own.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('copies with other things, doors or names share the land', () {
    final d = townStreetsSample;
    for (final c in [
      d.copyWith(objects: const []),
      d.copyWith(objects: const []).copyWith(name: 'Other'),
      d.copyWith(openings: const [], marks: const []),
    ]) {
      expect(identical(c.land, d.land), isTrue);
      expect(identical(streetNetOf(c), streetNetOf(d)), isTrue);
    }
  });

  test('a copy on other land has its own', () {
    final d = townStreetsSample;
    final flat = streetNetOf(d);
    for (final c in [
      d.copyWith(streets: const []),
      d.copyWith(buildings: const []),
      d.copyWith(width: d.width - 10),
      d.copyWith(terrain: () => RoomTerrain.flat(d)),
      d.copyWith(waters: [...d.waters]),
      d.copyWith(outdoor: false),
    ]) {
      expect(identical(c.land, d.land), isFalse);
      expect(identical(streetNetOf(c), flat), isFalse);
      // (And its own copies share that one.)
      if (c.outdoor) {
        expect(identical(c.copyWith(name: 'x').land, c.land), isTrue);
      }
    }
  });

  test('every ready-made room is whole, on the land it has read back', () {
    for (final d in roomSamples) {
      final cold = RoomDesign.fromJson(d.toJson())!;
      expect(identical(cold.land, d.land), isFalse);
      final r = repairRoom(d);
      expect(r.objects, d.objects, reason: d.name);
      if (!d.outdoor) continue;
      for (var i = 0; i <= 40; i++) {
        for (var j = 0; j <= 40; j++) {
          final x = (i / 40 - 0.5) * d.widthM * 0.99;
          final z = (j / 40 - 0.5) * d.depthM * 0.99;
          expect(
            groundHeight(d, x, z),
            closeTo(groundHeight(cold, x, z), 1e-9),
            reason: '${d.name} at $x, $z',
          );
        }
      }
    }
  });

  test('a street far off the map (a damaged file) is brought near', () {
    final d = townStreetsSample;
    final s = d.streets.first;
    final r = repairRoom(
      d.copyWith(
        objects: const [],
        streets: [
          s.copyWith(points: [s.points.first, (1000000000, -1000000000)]),
        ],
      ),
    );
    expect(r.streets.single.points.last, (d.width + 200, -200));
    expect(streetNetOf(r).isEmpty, isFalse);
    // (One that runs on past the edge keeps its points.)
    final on = d.copyWith(
      streets: [
        s.copyWith(points: [(10, 10), (d.width + 20, 10)]),
      ],
    );
    expect(repairRoom(on).streets.single.points.last, (d.width + 20, 10));
  }, timeout: const Timeout(Duration(seconds: 60)));
}
