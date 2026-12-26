// Outdoor ground (room file version 4): patches of other ground, raised,
// sunk or sloped, and paths; read back, repaired, stood on, walked on,
// built in few triangles and exported.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _park({List<GroundArea>? areas, List<RoomPath>? paths}) =>
    RoomDesign(
      name: 'Park',
      width: 40,
      depth: 30,
      floor: 'grass',
      outdoor: true,
      areas:
          areas ??
          const [
            GroundArea(id: 'a1', x: 4, z: 4, width: 10, depth: 8, height: 1),
            GroundArea(
              id: 'a2',
              x: 14,
              z: 4,
              width: 8,
              depth: 8,
              ground: 'phSand',
              slope: RoomWall.left,
              rise: 1,
            ),
          ],
      paths:
          paths ??
          const [
            RoomPath(id: 'p1', points: [(2, 25), (20, 25), (30, 10)], width: 3),
          ],
    );

void main() {
  test('ground reads back; older rooms read as before', () {
    final d = _park();
    final j = jsonDecode(jsonEncode(d.toJson())) as Map;
    expect(j['version'], RoomDesign.version);
    expect(RoomDesign.fromJson(j), d);
    expect(repairRoom(d), d);
    final old = yardSample.toJson()..['version'] = 3;
    expect(old.containsKey('areas'), isFalse);
    expect(old.containsKey('paths'), isFalse);
    expect(RoomDesign.fromJson(jsonDecode(jsonEncode(old))), yardSample);
  });

  test('heights: a patch is a step, a slope is a plane, the rest is 0', () {
    final d = _park();
    expect(groundAtCell(d, 0, 0), 0);
    expect(groundAtCell(d, 6, 6), 1);
    // (The sand rises toward the left: 1 m at its left edge, 0 at its
    // right.)
    expect(groundAtGrid(d, 14, 6), closeTo(1, 1e-9));
    expect(groundAtGrid(d, 22, 6), closeTo(0, 1e-9));
    expect(groundAtGrid(d, 18, 6), closeTo(0.5, 1e-9));
    expect(groundFinishAt(d, 15, 5), 'phSand');
    expect(groundFinishAt(d, 30, 20), 'grass');
    expect(hasTerrain(d), isTrue);
    expect(hasTerrain(yardSample), isFalse);
  });

  test('things stand on the ground, never across a step', () {
    var d = _park();
    final (on, _) = placeObject(d, 'crate', 7, 7, 0);
    expect(on, isNotNull);
    final o = on!.objects.single;
    expect(standHeight(on, o), closeTo(1, 1e-9));
    expect(objectPlacement(on, o).$2, closeTo(1, 1e-9));
    // (A table half on the patch, half off: a 1 m step under it.)
    final across = checkPlace(d, 'table', 3, 7, 0);
    expect(across.fits, isFalse);
    expect(across.problem, contains('steep'));
    // (Changing the ground under it keeps it standing on the ground.)
    d = on.withArea(d.areas.first.copyWith(height: 1.5));
    expect(standHeight(repairRoom(d), o), closeTo(1.5, 1e-9));
  });

  test('a person walks up a slope and onto a low step, not up a ledge', () {
    final d = _park(
      areas: const [
        GroundArea(id: 'low', x: 4, z: 4, width: 6, depth: 6, height: 0.25),
        GroundArea(id: 'high', x: 20, z: 4, width: 6, depth: 6, height: 1),
      ],
      paths: const [],
    );
    final m = WalkMap(d);
    final (lx, lz) = d.cellCentre(6, 6);
    expect(m.standAt(lx, lz, 0), closeTo(0.25, 1e-9));
    final (hx, hz) = d.cellCentre(22, 6);
    expect(m.standAt(hx, hz, 0), isNull);
    expect(m.standAt(hx, hz, 1), closeTo(1, 1e-9));
  });

  test(
    'repair keeps ground inside the grid and in steps; indoors has none',
    () {
      final d = _park(
        areas: const [
          GroundArea(
            id: 'a',
            x: 38,
            z: -3,
            width: 10,
            depth: 4,
            height: 9,
            rise: 0.3,
            slope: RoomWall.front,
          ),
        ],
        paths: const [
          RoomPath(id: 'p', points: [(0, 0)]),
          RoomPath(id: 'q', points: [(0, 0), (0, 0), (99, 5)], width: 20),
        ],
      );
      final r = repairRoom(d);
      final a = r.areas.single;
      expect((a.x, a.z, a.width, a.depth), (38, 0, 2, 4));
      expect(a.height, GroundArea.maxHeight);
      expect(a.rise, 0.25);
      expect(r.paths.single.points, [(0, 0), (39, 5)]);
      expect(r.paths.single.width, RoomPath.maxWidth);
      final inside = repairRoom(d.copyWith(outdoor: false));
      expect(inside.areas, isEmpty);
      expect(inside.paths, isEmpty);
    },
  );

  test('outdoor areas are bigger; the ground stays light', () {
    expect(
      RoomDesign.fromJson({'kind': 'room', 'width': 999, 'outdoor': true})!
          .width,
      RoomDesign.maxOutdoorSize,
    );
    expect(
      RoomDesign.fromJson({'kind': 'room', 'width': 999})!.width,
      RoomDesign.maxSize,
    );
    const s = RoomDesign.maxOutdoorSize;
    final big = RoomDesign(
      name: 'Big',
      width: s,
      depth: s,
      floor: 'grass',
      outdoor: true,
      areas: [
        for (var i = 0; i < 12; i++)
          GroundArea(
            id: 'a$i',
            x: 10 + i * 14,
            z: 20 + (i % 3) * 40,
            width: 12,
            depth: 30,
            ground: groundFirst[i % groundFirst.length],
            height: i.isEven ? 0.5 : 0,
            slope: i % 3 == 0 ? RoomWall.back : null,
          ),
      ],
      paths: const [
        RoomPath(id: 'p', points: [(0, 100), (100, 100), (199, 30)]),
      ],
    );
    var tris = 0;
    for (final p in buildRoomModel(big).root.all) {
      // (The ground and what is on it; the sky over it, the same few
      // clouds and stars whatever the area's size, is counted in
      // sky_test.dart.)
      if (p.material == skyMaterial || p.material == skyGlowMaterial) {
        continue;
      }
      tris += p.mesh?.triangleCount ?? 0;
    }
    expect(tris, lessThan(1500), reason: '$tris triangles');
  });

  test('the build has the patches, the steps and the paths; the .glb too', () {
    final d = _park();
    final m = buildRoomModel(d);
    final names = {for (final p in m.root.all) p.name};
    expect(
      names,
      containsAll([
        'floor',
        'ground_phSand',
        'ground_steps_phDirt',
        'ground_steps_phSand',
        'path_p1',
      ]),
    );
    expect(m.textures.keys, containsAll(['ground:phSand', 'ground:phGravel']));
    final path = m.root.all.firstWhere((p) => p.name == 'path_p1');
    expect(path.layer, -1);
    // (The path lies on the ground: over the raised step at most 1 m up.)
    for (var i = 0; i < path.mesh!.vertexCount; i++) {
      expect(path.mesh!.positions[i * 3 + 1], inInclusiveRange(0, 1.05));
    }
    final glb = exportRoomModelGlb(m);
    expect(glb.length, greaterThan(1000));
  });
}
