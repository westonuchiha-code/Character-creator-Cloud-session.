/// A plain big outdoor area for the tests of worlds past 100 m a side:
/// hills, a grid of streets with a raised bend, buildings along them,
/// trees and lamps, a lake and a river, paths, fences and patches of
/// painted ground, as many as its size calls for.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart';

/// An area [width] by [depth] cells, a street every [block] cells.
RoomDesign worldArea(int width, int depth, {int block = 256}) {
  var d = RoomDesign(
    name: 'World $width by $depth',
    width: width,
    depth: depth,
    floor: 'phGrass',
    outdoor: true,
  );
  final rnd = math.Random(7);
  d = d.copyWith(
    terrain: () => terrainFrom(
      d,
      (x, z) =>
          6 * math.sin(x / 61) * math.cos(z / 47) +
          3 * math.sin((x + z) / 23) +
          (math.sqrt(x * x + z * z) > d.widthM * 0.4 ? 4 : 0),
      (x, z) => math.sin(x / 31) + math.cos(z / 29) > 1.2
          ? 'phDirt'
          : math.sin(x / 17 + z / 53) > 0.96
          ? 'phSand'
          : 'phGrass',
    ),
  );
  final streets = <RoomStreet>[];
  for (var x = block ~/ 2; x < width - 20; x += block) {
    streets.add(
      RoomStreet(
        id: 'ns_$x',
        points: [
          (x, 6),
          for (var z = 40; z < depth - 40; z += 40)
            (x + ((z ~/ 40) % 3 - 1) * 4, z),
          (x, depth - 6),
        ],
      ),
    );
  }
  for (var z = block ~/ 2; z < depth - 20; z += block) {
    if ((z ~/ block).isOdd) {
      streets.add(
        RoomStreet(id: 'ew_$z', points: [(6, z), (width - 6, z)], walk: 1.5),
      );
      continue;
    }
    final m = (width - 40) * RoomDesign.cell;
    streets.add(
      RoomStreet(
        id: 'ew_$z',
        points: [(10, z)],
        heading: 90,
        walk: 0,
        rails: StreetRails.both,
        pieces: [
          for (var k = 0; k < (m / 60).floor(); k++)
            RoadPiece(length: 60, rise: k % 4 == 1 ? 3 : (k % 4 == 2 ? -3 : 0)),
        ],
      ),
    );
  }
  d = d.copyWith(streets: streets);
  final buildings = <AreaBuilding>[];
  final objects = <PlacedObject>[];
  var n = 0;
  for (var z = 20; z < depth - 60; z += 44) {
    for (var x = 20; x < width - 60; x += 44) {
      final k = n++;
      if (k % 3 == 0) {
        buildings.add(
          BuildingType.values[k ~/ 3 % BuildingType.values.length].make(
            'b$k',
            x,
            z,
          ),
        );
      } else {
        for (var i = 0; i < 4; i++) {
          objects.add(
            PlacedObject(
              id: 'o${k}_$i',
              type: const [
                'ntTreeSpread',
                'sfLampPost',
                'ntTreePine',
                'wnLogPile',
              ][i],
              x: x + rnd.nextInt(30),
              z: z + rnd.nextInt(30),
            ),
          );
        }
      }
    }
  }
  return repairRoom(
    d.copyWith(
      buildings: buildings,
      objects: objects,
      waters: [
        for (var x = 60; x < width - 100; x += 500)
          RoomWater(id: 'lake$x', points: [(x, 70)], width: 24, length: 18),
        RoomWater(
          id: 'river',
          kind: WaterKind.river,
          points: [
            for (var z = 30; z < depth - 30; z += math.max(60, depth ~/ 30))
              (width ~/ 2 + 30 + (z ~/ 60 % 2) * 20, z),
          ],
          width: 6,
        ),
      ],
      paths: [
        for (var z = 40; z < depth - 90; z += 300)
          RoomPath(id: 'p$z', points: [(30, z), (90, z + 40), (170, z + 10)]),
      ],
      fenceRuns: [
        for (var z = 60; z < depth - 90; z += 200)
          RoomFence(id: 'f$z', points: [(40, z), (90, z), (90, z + 40)]),
      ],
    ),
  );
}
