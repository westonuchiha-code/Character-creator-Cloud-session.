/// Two mountain race tracks for the tests of painted ground: a road up a
/// hillside in hairpins ([switchbackTrack]) and one along a high ridge
/// ([ridgeTrack]), each with earth along its road, rock where the land
/// is steep, and patches of gravel in the grass.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart';

/// A road through [line] (metres from the middle), [earth] metres of
/// earth beside it, over land [heightAt].
RoomDesign _track(
  String name,
  int side,
  List<(double, double)> line,
  double Function(double x, double z) heightAt, {
  String rock = 'phStones',
  double earth = 7,
}) {
  var d = RoomDesign(
    name: name,
    width: side * 2,
    depth: side * 2,
    floor: 'phGrass',
    outdoor: true,
  );
  double road(double x, double z) {
    var best = double.infinity;
    for (var i = 0; i + 1 < line.length; i++) {
      final (ax, az) = line[i];
      final (bx, bz) = line[i + 1];
      final dx = bx - ax, dz = bz - az;
      final t = (((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)).clamp(
        0.0,
        1.0,
      );
      final ox = x - ax - dx * t, oz = z - az - dz * t;
      best = math.min(best, math.sqrt(ox * ox + oz * oz));
    }
    return best;
  }

  d = d.copyWith(
    terrain: () => terrainFrom(d, heightAt, (x, z) {
      if (road(x, z) < earth + math.sin(x / 7) + math.cos(z / 9)) {
        return 'phEarth';
      }
      final sx = heightAt(x + 1, z) - heightAt(x - 1, z);
      final sz = heightAt(x, z + 1) - heightAt(x, z - 1);
      if (math.sqrt(sx * sx + sz * sz) / 2 > 0.62) return rock;
      return math.sin(x / 13 + z / 31) * math.cos(z / 17) > 0.8
          ? 'phGravel'
          : 'phGrass';
    }),
  );
  return d.copyWith(
    streets: [
      RoomStreet(
        id: 'track',
        width: 9,
        walk: 0,
        edges: true,
        rails: StreetRails.right,
        points: [
          for (final (x, z) in line)
            (
              ((x + side / 2) / RoomDesign.cell).round(),
              ((z + side / 2) / RoomDesign.cell).round(),
            ),
        ],
      ),
    ],
  );
}

/// About 1.6 km of road up a hillside 60 m high, in hairpins.
RoomDesign switchbackTrack({String rock = 'phStones'}) => _track(
  'Switchback stand-in',
  384,
  [
    for (var k = 0; k < 6; k++) ...[
      (k.isEven ? -120.0 : 120.0, 150.0 - k * 56),
      (k.isEven ? 120.0 : -120.0, 150.0 - k * 56 - 16),
    ],
  ],
  (x, z) =>
      (190 - z) * 0.16 + 5 * math.sin(x / 37) + 4 * math.sin(z / 9 + x / 60),
  rock: rock,
);

/// About 2.3 km of road round a ridge 200 m high.
RoomDesign ridgeTrack({String rock = 'phStones'}) => _track(
  'Ridge stand-in',
  768,
  [
    for (var k = 0; k <= 40; k++)
      (
        300 * math.cos(k * math.pi / 21),
        230 * math.sin(k * math.pi / 21) + 40 * math.sin(k * math.pi / 5),
      ),
  ],
  (x, z) =>
      200 * math.exp(-(x * x / 90000 + z * z / 60000)) +
      6 * math.sin(x / 29) * math.cos(z / 23),
  rock: rock,
);
