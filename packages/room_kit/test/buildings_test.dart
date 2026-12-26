// Buildings (buildings.dart, building_build.dart): a kit of houses,
// shops and apartment blocks seen from outside, boxy or rounded (domes,
// half-domes, cone domes, arch huts, round towers, stacked containers);
// saved with the design, standing on the ground, their doors named
// points linked to rooms, their windows lit or not, their sign boards
// picture slots, all of it in the .glb.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _street({bool lit = false, RoomTerrain? Function(RoomDesign)? t}) {
  const d = RoomDesign(
    name: 'Street',
    width: 200,
    depth: 80,
    floor: 'phGrass',
    outdoor: true,
  );
  return d.copyWith(
    terrain: t == null ? null : () => t(d),
    streets: const [
      RoomStreet(id: 'main', points: [(0, 50), (199, 50)], width: 6.5),
    ],
    buildings: [
      AreaBuilding(
        id: 'shop',
        x: 2,
        z: 23,
        width: 18,
        depth: 16,
        ground: GroundFloor.shop,
        shutter: ShutterState.closed,
        rooms: const {'door': 'Corner shop'},
        lit: lit,
      ),
      AreaBuilding(
        id: 'pill',
        x: 22,
        z: 25,
        width: 26,
        depth: 14,
        form: BuildingForm.rounded,
        ground: GroundFloor.shop,
        upper: UpperFloors.bands,
        roof: BuildingRoof.round,
        lit: lit,
      ),
      AreaBuilding(
        id: 'dome',
        x: 50,
        z: 19,
        width: 20,
        depth: 20,
        form: BuildingForm.dome,
        floors: 1,
        lit: lit,
      ),
      AreaBuilding(
        id: 'half',
        x: 72,
        z: 23,
        width: 16,
        depth: 16,
        form: BuildingForm.halfDome,
        floors: 1,
        lit: lit,
      ),
      AreaBuilding(
        id: 'cone',
        x: 90,
        z: 23,
        width: 16,
        depth: 16,
        form: BuildingForm.cone,
        ground: GroundFloor.lobby,
        lit: lit,
      ),
      AreaBuilding(
        id: 'tower',
        x: 108,
        z: 27,
        width: 12,
        depth: 12,
        form: BuildingForm.tower,
        floors: 5,
        lit: lit,
      ),
      AreaBuilding(
        id: 'hut',
        x: 122,
        z: 21,
        width: 14,
        depth: 18,
        form: BuildingForm.arch,
        floors: 1,
        wall: WallFinish.metal,
        lit: lit,
      ),
      AreaBuilding(
        id: 'boxes',
        x: 138,
        z: 25,
        width: 18,
        depth: 14,
        form: BuildingForm.containers,
        floors: 3,
        upper: UpperFloors.portholes,
        deck: true,
        lit: lit,
      ),
      AreaBuilding(
        id: 'flats',
        x: 158,
        z: 17,
        width: 32,
        depth: 22,
        floors: 4,
        ground: GroundFloor.lobby,
        upper: UpperFloors.walkways,
        stairs: true,
        roof: BuildingRoof.overhang,
        roofFinish: RoofFinish.sod,
        arches: true,
        beams: true,
        lit: lit,
      ),
    ],
  );
}

/// [b]'s own part and its children by name.
(RoomPart, Map<String, RoomPart>) _part(RoomModel m, AreaBuilding b) {
  final root = m.root.all.firstWhere((p) => p.name == 'building_${b.id}');
  return (root, {for (final k in root.children) k.name: k});
}

void main() {
  final d = _street();

  test('saved with the design; outdoors only; kept in its limits', () {
    expect(RoomDesign.fromJson(d.toJson()), d);
    expect(repairRoom(d).buildings, d.buildings);
    expect(repairRoom(d.copyWith(outdoor: false)).buildings, isEmpty);
    final odd = AreaBuilding.fromJson({
      'id': 'x',
      'x': 400,
      'z': -9,
      'width': 900,
      'floors': 40,
      'storey': 9,
      'form': 'dome',
      'rooms': {'door': 'Hall', 'flat_201': 'Nowhere'},
    })!.fittedTo(d);
    expect(odd.form, BuildingForm.dome);
    expect(odd.width, AreaBuilding.maxSize);
    expect(odd.floors, AreaBuilding.maxFloors);
    expect(odd.storey, AreaBuilding.maxStorey);
    expect(odd.x, d.width - AreaBuilding.maxSize);
    expect(odd.z, 0);
    // (A link only for a door it has.)
    expect(odd.rooms, {'door': 'Hall'});
  });

  test('every form stands on the ground, inside its footprint', () {
    final m = buildRoomModel(d);
    for (final b in d.buildings) {
      final (root, kids) = _part(m, b);
      final p = BuildingPlan(b);
      final (base, low) = buildingBase(d, b);
      // Its ground floor at the pavement in front of it (a deck's height
      // over it).
      final (fx, _, fz) = buildingToRoom(d, b, 0, 0, 0, p.dz / 2 + 0.4);
      expect(base, closeTo(groundHeight(d, fx, fz) + p.lift, 1e-9));
      expect(root.position.y, closeTo(base, 1e-9));
      var lowest = double.infinity;
      var tris = 0;
      for (final k in kids.values) {
        final mesh = k.mesh;
        if (mesh == null) continue;
        tris += mesh.triangleCount;
        for (var i = 0; i < mesh.positions.length; i += 3) {
          final x = mesh.positions[i], y = mesh.positions[i + 1];
          final z = mesh.positions[i + 2];
          lowest = math.min(lowest, y);
          // (Roofs may reach a little over the footprint's edge.)
          expect(x.abs(), lessThan(p.w / 2 + 1.0), reason: '${b.id} x');
          expect(z.abs(), lessThan(p.dz / 2 + 1.0), reason: '${b.id} z');
          expect(y.isFinite, isTrue);
        }
      }
      expect(tris, greaterThan(60), reason: b.id);
      // (It reaches down into the ground under it.)
      expect(lowest, lessThan(low - base + 1e-6), reason: b.id);
      expect((root.extras['height'] as num) > 2.5, isTrue, reason: b.id);
      // Its footprint: in at its middle, out past its corners.
      final (x0, z0, x1, z1) = buildingRect(d, b);
      expect(
        buildingInside(d, b, (x0 + x1) / 2, (z0 + z1) / 2),
        greaterThan(0),
      );
      expect(buildingInside(d, b, x0 - 0.5, z0 - 0.5), lessThan(0));
    }
  });

  test('doors are named points; links to rooms; turned with the building', () {
    final m = buildRoomModel(d);
    final shop = d.buildings.first;
    final (root, kids) = _part(m, shop);
    final door = kids['shop_door_door']!;
    expect(door.mesh, isNull);
    expect(door.extras['door'], 'door');
    expect(door.extras['room'], 'Corner shop');
    final info = (root.extras['doors'] as List).single as Map;
    expect(info['room'], 'Corner shop');
    // (In room space: on the ground floor, at the front.)
    final pos = (info['position'] as List).cast<double>();
    expect(pos[1], closeTo(root.position.y, 1e-4));
    final (_, _, _, z1) = buildingRect(d, shop);
    expect(pos[2], closeTo(z1, 1e-3));
    // Every form with a ground-floor door has one; walkways a door a flat.
    for (final b in d.buildings) {
      final keys = [for (final o in buildingDoors(b)) o.key];
      expect(keys, contains('door'), reason: b.id);
      final (_, k) = _part(m, b);
      for (final key in keys) {
        expect(k['${b.id}_door_$key'], isNotNull, reason: '${b.id} $key');
      }
    }
    final flats = buildingDoors(d.buildings.last);
    expect(
      flats.where((o) => o.key.startsWith('flat_')).length,
      greaterThan(6),
    );
    expect(flats.map((o) => o.floor).toSet(), {0, 1, 2, 3});
    // Turned to face left: the door on the footprint's left edge.
    final left = d.copyWith(
      buildings: [shop.copyWith(facing: BuildingFacing.left)],
    );
    final lm = buildRoomModel(left);
    final (lr, _) = _part(lm, left.buildings.first);
    final lp = ((lr.extras['doors'] as List).single as Map)['position'] as List;
    final (lx0, _, _, _) = buildingRect(left, left.buildings.first);
    expect(lp[0] as double, closeTo(lx0, 1e-3));
  });

  test('windows lit or not: both looks built, one shown', () {
    for (final lit in [false, true]) {
      final m = buildRoomModel(_street(lit: lit));
      for (final b in d.buildings) {
        final (_, k) = _part(m, b);
        final glass = k['${b.id}_windows']!, glow = k['${b.id}_windows_lit']!;
        expect(glass.mesh!.triangleCount, glow.mesh!.triangleCount);
        expect(glass.extras['visible'], lit ? false : isNull, reason: b.id);
        expect(glow.extras['visible'], lit ? isNull : false, reason: b.id);
        // (The lit twin: the rooms behind the glass, night_art.dart.)
        expect(glow.material, litWindowsMaterial);
      }
    }
  });

  test('a shop sign is a blank picture slot', () {
    final m = buildRoomModel(d);
    final (root, k) = _part(m, d.buildings.first);
    final sign = k['shop_sign']!;
    expect(sign.extras['picture'], 'sign');
    expect(root.extras['sign'], sign.extras);
    final uv = sign.mesh!.uvs;
    expect(uv.reduce(math.min), 0);
    expect(uv.reduce(math.max), 1);
    // (None when turned off.)
    final none = d.copyWith(
      buildings: [d.buildings.first.copyWith(sign: false)],
    );
    expect(
      buildRoomModel(none).root.all.where((p) => p.name == 'shop_sign'),
      isEmpty,
    );
  });

  test('on a terrain: the land is cut away under each one', () {
    final t = _street(t: RoomTerrain.flat);
    final m = buildRoomModel(t);
    final land = [
      for (final p in m.root.all)
        if (p.name.startsWith('terrain') && p.mesh != null) p.mesh!,
    ];
    expect(land, isNotEmpty);
    for (final mesh in land) {
      final pos = mesh.positions, ix = mesh.indices;
      for (var i = 0; i < ix.length; i += 3) {
        var x = 0.0, z = 0.0;
        for (var k = 0; k < 3; k++) {
          x += pos[ix[i + k] * 3] / 3;
          z += pos[ix[i + k] * 3 + 2] / 3;
        }
        for (final b in t.buildings) {
          expect(
            buildingInside(t, b, x, z),
            lessThan(0.6),
            reason: '${b.id} $x $z',
          );
        }
      }
    }
  });

  test(
    'in the .glb: buildings, doors, links, the lit windows hidden',
    () async {
      final glb = exportRoomGlb(d);
      final j = glbJson(glb);
      expect(RoomDesign.fromJson((j['extras']! as Map)['design']), d);
      final nodes = {
        for (final n in j['nodes']! as List) (n as Map)['name']: n,
      };
      for (final b in d.buildings) {
        final root = nodes['building_${b.id}']!;
        final extras = root['extras'] as Map;
        expect(AreaBuilding.fromJson(extras['building']), b);
        expect((extras['doors'] as List), isNotEmpty);
        final lit = nodes['${b.id}_windows_lit']!;
        expect(
          ((lit['extensions'] as Map)['KHR_node_visibility'] as Map)['visible'],
          false,
        );
      }
      final door = nodes['shop_door_door']!;
      expect((door['extras'] as Map)['room'], 'Corner shop');
      expect(nodes['shop_sign']!['extras'], {
        'picture': 'sign',
        'size': isA<List>(),
      });
      final root = await loadGltf(glb);
      final names = <String>{};
      void walk(Node n) {
        names.add(n.name);
        n.children.forEach(walk);
      }

      walk(root);
      expect(
        names,
        containsAll(['building_dome', 'dome_door_door', 'shop_sign']),
      );
    },
  );

  test('streets and buildings on plain flat ground are built', () {
    final m = buildRoomModel(d);
    expect(m.root.all.where((p) => p.name.startsWith('street_')), isNotEmpty);
  });
}
