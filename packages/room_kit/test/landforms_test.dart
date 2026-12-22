// Levels and ramps (landforms.dart, landform_build.dart): hard-edged
// ground on a terrain beside its smooth hills; saved with the design,
// the ground's height (what stands and what streets lie on), meshes with
// sharp edges, and all of it in the .glb.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _area() {
  const d = RoomDesign(
    name: 'Levels',
    width: 60,
    depth: 60,
    floor: 'phGrass',
    outdoor: true,
  );
  return d.copyWith(
    terrain: () => RoomTerrain.flat(d),
    landforms: const [
      // A plaza 2 m up (x -10..0, z -10..0 m), walled.
      RoomLandform(id: 'plaza', x: 10, z: 10, width: 20, depth: 20, height: 2),
      // A ramp down from its front to the ground (x -8..-4, z 0..8 m).
      RoomLandform(
        id: 'ramp',
        kind: LandformKind.ramp,
        x: 14,
        z: 30,
        width: 8,
        depth: 16,
        height: 2,
        rise: RampRise.back,
        // (Its walls plain; the plaza's trimmed.)
        trim: false,
      ),
      // A banked embankment 3 m up at 45 degrees (x 5..10, z -10..-5).
      RoomLandform(
        id: 'bank',
        x: 40,
        z: 10,
        width: 10,
        depth: 10,
        height: 3,
        edge: LandEdge.bank,
        angle: 45,
      ),
    ],
    streets: const [
      // A street running up the ramp's line and on along the ground.
      RoomStreet(
        id: 'up',
        points: [(18, 59), (18, 16)],
        width: 3,
        walk: 0,
        kerb: 0,
      ),
    ],
  );
}

void main() {
  final d = _area();

  test('saved with the design; only on a terrain, outdoors', () {
    expect(RoomDesign.fromJson(d.toJson()), d);
    expect(repairRoom(d).landforms, d.landforms);
    expect(repairRoom(d.copyWith(terrain: () => null)).landforms, isEmpty);
    expect(repairRoom(d.copyWith(outdoor: false)).landforms, isEmpty);
    final odd = RoomLandform.fromJson({
      'id': 'x',
      'x': 70,
      'z': -4,
      'width': 900,
      'height': 99,
      'angle': 5,
    })!.fittedTo(d);
    expect(odd.width, d.width);
    expect(odd.x, 0);
    expect(odd.z, 0);
    expect(odd.height, RoomLandform.maxHeight);
    expect(odd.angle, RoomLandform.minAngle);
  });

  test('flat tops, a straight ramp, a wall and a bank', () {
    // The plaza: flat, the wall straight down at its edge.
    expect(groundHeight(d, -5, -5), closeTo(2, 1e-9));
    expect(groundHeight(d, -0.01, -5), closeTo(2, 1e-9));
    expect(groundHeight(d, 0.01, -5), closeTo(0, 1e-9));
    // The ramp: a straight line from 0 at its foot to 2 at its head.
    for (final z in [0.0, 2.0, 4.0, 6.0, 8.0]) {
      expect(groundHeight(d, -6, z), closeTo(2 * (8 - z) / 8, 1e-9));
    }
    expect(
      RoomLandform.fromJson(d.landforms[1].toJson())!.slopeDegrees,
      closeTo(math.atan2(2, 8) * 180 / math.pi, 1e-9),
    );
    // The bank: 45 degrees down from the top's edge, meeting the land in
    // a crease 3 m out; its corners hipped.
    expect(groundHeight(d, 7, -7), closeTo(3, 1e-9));
    expect(groundHeight(d, 11, -7), closeTo(2, 1e-9));
    expect(groundHeight(d, 12.5, -7), closeTo(0.5, 1e-9));
    expect(groundHeight(d, 13.5, -7), 0);
    expect(groundHeight(d, 11, -11), closeTo(2, 1e-9));
    expect(groundHeight(d, 12, -11), closeTo(1, 1e-9));
    expect(hasGround(d), isTrue);
  });

  test('built with sharp edges: walls stand, banks slope, copings', () {
    final m = buildRoomModel(d);
    final parts = {
      for (final p in m.root.all)
        if (p.name.startsWith('landform_')) p.name: p,
    };
    expect(
      parts.keys,
      containsAll([
        'landform_top_ground_phPavement',
        'landform_side_ground_phConcrete',
        'landform_side_landform_panel_phConcrete',
        'landform_coping_landform_cap_E2D8C4',
      ]),
    );
    final top = parts['landform_top_ground_phPavement']!.mesh!;
    // (Every top corner lies on its plane: the plaza's at 2 m, the
    // ramp's on its line, the embankment's at 3 m.)
    for (var i = 0; i < top.positions.length; i += 3) {
      final x = top.positions[i], y = top.positions[i + 1];
      final z = top.positions[i + 2];
      expect(y, closeTo(groundHeight(d, x, z), 1e-3), reason: '$x, $z');
    }
    final side = parts['landform_side_ground_phConcrete']!.mesh!;
    var standing = 0, sloping = 0;
    for (var i = 1; i < side.normals.length; i += 3) {
      final ny = side.normals[i];
      if (ny.abs() < 0.01) standing++;
      if ((ny - math.cos(math.pi / 4)).abs() < 0.01) sloping++;
    }
    expect(standing, greaterThan(20), reason: 'the plain walls');
    expect(sloping, greaterThan(40), reason: 'the 45-degree bank');
    // The bank stops where it meets the land (3 m out), and goes no lower.
    for (var i = 0; i < side.positions.length; i += 3) {
      final x = side.positions[i], z = side.positions[i + 2];
      if (x > 10.01) expect(x, lessThan(13.01));
      expect(side.positions[i + 1], greaterThan(-0.06));
      if (z < -10.01) expect(z, greaterThan(-13.01));
    }
    // The plaza's walls in panels, all standing; its coping along the
    // top, a little proud, over the face by its overhang.
    final panels = parts['landform_side_landform_panel_phConcrete']!.mesh!;
    for (var i = 1; i < panels.normals.length; i += 3) {
      expect(panels.normals[i].abs(), lessThan(0.01));
    }
    expect(panels.triangleCount, greaterThan(100));
    final cap = parts['landform_coping_landform_cap_E2D8C4']!.mesh!;
    var capTop = 0, highest = 0.0, farthest = 0.0;
    for (var i = 0; i < cap.positions.length; i += 3) {
      highest = math.max(highest, cap.positions[i + 1]);
      if (cap.positions[i + 2] > -6 && cap.positions[i + 2] < -4) {
        farthest = math.max(farthest, cap.positions[i]);
      }
      if (cap.normals[i + 1] > 0.99) capTop++;
    }
    expect(capTop, greaterThan(40));
    expect(highest, closeTo(2 + RoomLandform.copingRise, 1e-4));
    expect(farthest, closeTo(RoomLandform.copingOverhang, 1e-4));
    // (Plain: none of it.)
    final plain = buildRoomModel(
      d.copyWith(
        landforms: [for (final f in d.landforms) f.copyWith(trim: false)],
      ),
    );
    expect(
      plain.root.all.where(
        (p) => p.name.contains('panel') || p.name.contains('coping'),
      ),
      isEmpty,
    );
  });

  test('a street runs up the ramp', () {
    final m = buildRoomModel(d);
    final road = m.root.all.firstWhere(
      (p) => p.name == 'street_ground_phAsphalt',
    );
    var high = 0.0;
    final pos = road.mesh!.positions;
    for (var i = 0; i < pos.length; i += 3) {
      final x = pos[i], y = pos[i + 1], z = pos[i + 2];
      expect(y, closeTo(groundHeight(d, x, z) + streetLift, 1e-3));
      high = math.max(high, y);
    }
    expect(high, greaterThan(1.9));
  });

  test("in the .glb: the landforms' meshes and their shapes", () async {
    final glb = exportRoomGlb(d);
    final j = glbJson(glb);
    expect(RoomDesign.fromJson((j['extras']! as Map)['design']), d);
    final nodes = [for (final n in j['nodes']! as List) n as Map];
    final withInfo = nodes.where(
      (n) => (n['extras'] as Map?)?['landforms'] != null,
    );
    expect(withInfo, hasLength(1));
    final info = (withInfo.first['extras'] as Map)['landforms'] as List;
    expect([for (final f in info) (f as Map)['id']], ['plaza', 'ramp', 'bank']);
    final ramp = info[1] as Map;
    expect(ramp['rect'], [-8.0, 0.0, -4.0, 8.0]);
    expect(ramp['corners'], [2.0, 2.0, 0.0, 0.0]);
    final root = await loadGltf(glb);
    final names = <String>{};
    void walk(Node n) {
      names.add(n.name);
      n.children.forEach(walk);
    }

    walk(root);
    expect(names, contains('landform_top_ground_phPavement'));
    expect(names, contains('landform_side_ground_phConcrete'));
  });
}
