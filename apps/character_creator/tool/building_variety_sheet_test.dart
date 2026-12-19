// Review sheet of the building kit's range (room_kit buildings.dart): a
// town of many kinds and sizes made from the same parts (BuildingType
// starting points, then resized and mixed): a shopping street of shops,
// a market stall, a garage, narrow night blocks with balconies, fire
// escapes and air-conditioning units, a city block, office towers with
// glass curtain walls, a block with a big screen; across the street an
// inn and a house in the storybook style, a house with a dome wing, a
// capsule block, a tower beside a wing, a round glass tower, a shack and
// an arch hut; behind them a terraced row stepping up a slope, walk-up
// flats, stacked containers, a dome complex with wings, a workshop and a
// walled fort with adobe houses in its yard. Juno for scale; by day, the
// PS1 look, at night with windows lit, and from above.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/building_variety_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart' show relaxArms;
import 'package:character_creator/src/rooms/room_stage.dart' show roomScene;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'outdoor_fix_sheet_test.dart' show labelFont;
import 'outdoor_sample_sheet_test.dart' show yawTo;
import 'terrain_sheet_test.dart' show looking, sheet;

/// The town: see the file comment.
RoomDesign varietyTown({bool lit = false}) {
  const d = RoomDesign(
    name: 'Building range',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
    sky: 0xFF5C78C8,
  );
  // (The land rising to the back, for the terraced row up the hilly
  // side street.)
  final (nx, nz) = RoomTerrain.pointsFor(d.width, d.depth);
  final h = Float32List(nx * nz);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final x = i / (nx - 1) * d.widthM - d.widthM / 2;
      final z = j / (nz - 1) * d.depthM - d.depthM / 2;
      final rise = ((-10 - z) * 0.15).clamp(0.0, 6.0);
      // (Up the side street too: a hilly street.)
      final west = ((12 - x) / 6).clamp(0.0, 1.0);
      h[j * nx + i] = rise * west * west * (3 - 2 * west);
    }
  }
  AreaBuilding t(BuildingType k, String id, int x, int z, [int? depth]) {
    final b = k.make(id, x, z);
    return b.copyWith(lit: lit);
  }

  // North of the main street: fronts on its pavement (z 96).
  AreaBuilding north(
    BuildingType k,
    String id,
    int x, {
    AreaBuilding Function(AreaBuilding)? change,
  }) {
    var b = k.make(id, x, 0);
    if (change != null) b = change(b);
    return b.copyWith(z: 96 - b.depth, lit: lit);
  }

  // South of it, facing it (backs to the area's front).
  AreaBuilding south(
    BuildingType k,
    String id,
    int x, {
    AreaBuilding Function(AreaBuilding)? change,
  }) {
    var b = k.make(id, x, 124);
    if (change != null) b = change(b);
    return b.copyWith(facing: BuildingFacing.back, lit: lit);
  }

  return d.copyWith(
    sky: lit ? 0xFF1E2048 : d.sky,
    skyFade: () => lit
        ? const SkyFade(0xFF6A4A8C, glow: 0x66FF9AC8)
        : const SkyFade(0xFFF2C47C, glow: 0x99FFD890),
    terrain: () => RoomTerrain(nx: nx, nz: nz, heights: h),
    streets: const [
      RoomStreet(id: 'main', points: [(0, 110), (199, 110)], width: 8, walk: 3),
      RoomStreet(id: 'side', points: [(100, 110), (100, 0)], width: 6),
    ],
    buildings: [
      north(BuildingType.shop, 'shop', 2),
      north(BuildingType.mainStreet, 'brick', 19),
      north(BuildingType.nightBlock, 'night', 40),
      north(BuildingType.stall, 'stall', 53),
      north(BuildingType.garage, 'garage', 64),
      north(
        BuildingType.nightBlock,
        'night2',
        79,
        change: (b) => b.copyWith(
          width: 10,
          floors: 9,
          wallColour: () => 0xFF2E5A6A,
          trim: 0xFFF2C434,
          accent: 0xFFE84AA0,
          upper: UpperFloors.windows,
          screen: true,
        ),
      ),
      north(BuildingType.cityBlock, 'city', 112),
      north(BuildingType.office, 'office', 141),
      north(
        BuildingType.screenBlock,
        'screen',
        167,
        change: (b) => b.copyWith(width: 30, floors: 5),
      ),
      south(BuildingType.inn, 'inn', 2, change: (b) => BuildingStyle.rpg.on(b)),
      south(
        BuildingType.house,
        'cottage',
        24,
        change: (b) =>
            BuildingStyle.rpg.on(b.copyWith(width: 14, depth: 12, floors: 1)),
      ),
      south(BuildingType.domeHouse, 'domehouse', 60),
      south(BuildingType.capsule, 'capsule', 78),
      south(BuildingType.towerWing, 'towerwing', 102),
      south(BuildingType.glassTower, 'glasstower', 132),
      south(
        BuildingType.office,
        'office2',
        156,
        change: (b) => b.copyWith(
          width: 20,
          depth: 20,
          floors: 14,
          form: BuildingForm.rounded,
          wallColour: () => 0xFF5A6E8C,
        ),
      ),
      south(BuildingType.shack, 'shack', 179),
      south(BuildingType.hut, 'hut', 187),
      // Behind, up the slope and round the side street.
      // (Facing the side street, up the slope.)
      t(
        BuildingType.terrace,
        'terrace',
        73,
        10,
      ).copyWith(facing: BuildingFacing.right),
      t(BuildingType.flats, 'flats', 40, 40),
      t(BuildingType.containers, 'boxes', 40, 6),
      // A dome standing on a box's roof.
      t(BuildingType.house, 'lookout', 30, 20).copyWith(
        width: 16,
        depth: 16,
        roof: BuildingRoof.flat,
        wall: WallFinish.stucco,
        wallColour: () => 0xFFF2D24A,
        accent: 0xFF6A4AB0,
        wings: const [
          BuildingWing(
            side: WingSide.top,
            part: AreaBuilding(
              id: '',
              x: 0,
              z: 0,
              width: 10,
              depth: 10,
              floors: 1,
              form: BuildingForm.dome,
              ground: GroundFloor.plain,
              wallColour: 0xFFF2F0EA,
              roofColour: 0xFF6A4AB0,
            ),
          ),
        ],
      ),
      t(BuildingType.domeComplex, 'domes', 134, 50),
      t(BuildingType.workshop, 'workshop', 114, 8),
      t(
        BuildingType.shack,
        'shack2',
        138,
        14,
      ).copyWith(wallColour: () => 0xFF6E8C6A),
      t(BuildingType.fort, 'fort', 150, 4),
      t(BuildingType.adobe, 'adobe', 153, 10),
      t(BuildingType.desertStack, 'stack', 170, 9),
    ],
  );
}

Future<ui.Image> _shot(
  RoomView v,
  RoomDesign d,
  FacetCharacter juno,
  (double, double, double) at,
  Camera cam,
  RenderOptions o, {
  bool fog = true,
}) async {
  final (near, far) = roomWalkFogRange(d);
  final scene = roomScene()
    ..fogNear = fog ? near : 4000
    ..fogFar = fog ? far * 1.6 : 5000;
  roomSkyOn(scene, d);
  scene.root.add(v.root);
  final (x, z, face) = at;
  juno.root
    ..position = Vector3(x, groundHeight(d, x, z), z)
    ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), face);
  scene.root.add(juno.root);
  v.light(scene);
  final img = await GpuRenderer().renderImage(
    scene,
    cam,
    o,
    width: 640,
    height: 400,
  );
  scene.root.children.clear();
  return img;
}

void main() {
  testWidgets('building variety sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final d = repairRoom(varietyTown());
      final sw = Stopwatch()..start();
      final model = buildRoomModel(d);
      var tris = 0;
      for (final p in model.root.all) {
        tris += p.mesh?.triangleCount ?? 0;
      }
      // ignore: avoid_print
      print(
        'built in ${sw.elapsedMilliseconds} ms: $tris tris, '
        '${d.buildings.length} buildings',
      );
      final v = await instantiateRoom(model);
      final juno = await buildFacet(junoDesign.toSpec(), look: FacetLook.clean);
      relaxArms(juno);
      // The walking camera's field of view (room_walk.dart).
      const fov = 52.0, aspect = 640 / 400;
      final tanV = math.tan(fov * math.pi / 360), tanH = tanV * aspect;
      // Each building's box: (x0, y0, z0, x1, y1, z1).
      final boxes = <String, List<double>>{};
      for (final b in d.buildings) {
        final e = model.root.all
            .firstWhere((p) => p.name == 'building_${b.id}')
            .extras;
        final r = [for (final n in e['rect'] as List) (n as num).toDouble()];
        final base = (e['base'] as num).toDouble();
        final top = base + (e['height'] as num).toDouble();
        boxes[b.id] = [r[0], base - 0.5, r[1], r[2], top + 1.5, r[3]];
      }
      List<Vector3> corners(List<double> b) => [
        for (final x in [b[0], b[3]])
          for (final y in [b[1], b[4]])
            for (final z in [b[2], b[5]]) Vector3(x, y, z),
      ];
      // A camera looking along [yaw], [pitch] down, pulled back until
      // every one of [ids] is whole in the picture; buildings standing in
      // front of them are left out of that picture (their ground kept).
      Future<ui.Image> framed(
        List<String> ids,
        double yaw,
        double pitch,
        RenderOptions o, {
        RoomView? view,
        RoomDesign? design,
      }) async {
        final rv = view ?? v;
        final pts = [for (final id in ids) ...corners(boxes[id]!)];
        var mid = Vector3.zero();
        for (final p in pts) {
          mid += p;
        }
        mid = mid / pts.length.toDouble();
        final c = Camera(yaw: yaw, pitch: -pitch, fov: fov, near: 0.05);
        final f = c.forward;
        final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
        final up = right.cross(f);
        var dist = 4.0;
        for (final p in pts) {
          final q = p - mid;
          final along = q.dot(f);
          dist = math.max(dist, q.dot(right).abs() / (tanH * 0.94) - along);
          dist = math.max(dist, q.dot(up).abs() / (tanV * 0.92) - along);
        }
        c.position = mid - f * dist;
        var near = double.infinity;
        for (final p in pts) {
          near = math.min(near, (p - c.position).dot(f));
        }
        final hidden = <Node>[];
        for (final e in boxes.entries) {
          if (ids.contains(e.key)) continue;
          var x0 = double.infinity, x1 = -double.infinity;
          var y0 = double.infinity, y1 = -double.infinity;
          var closest = double.infinity;
          for (final p in corners(e.value)) {
            final q = p - c.position;
            final a = math.max(q.dot(f), 0.1);
            closest = math.min(closest, q.dot(f));
            x0 = math.min(x0, q.dot(right) / a);
            x1 = math.max(x1, q.dot(right) / a);
            y0 = math.min(y0, q.dot(up) / a);
            y1 = math.max(y1, q.dot(up) / a);
          }
          final inFrame = x1 > -tanH && x0 < tanH && y1 > -tanV && y0 < tanV;
          if (!inFrame || closest > near) continue;
          // (All but its ground: a game hiding a building keeps that,
          // so the land cut away under it never shows the sky.)
          void hide(Node n) {
            if (n.name.endsWith('_ground')) return;
            if (n.children.isEmpty) {
              if (n.visible) {
                n.visible = false;
                hidden.add(n);
              }
              return;
            }
            n.children.forEach(hide);
          }

          final n = rv.root.find('building_${e.key}');
          if (n != null) hide(n);
        }
        // (Seen from further off than a game's view reaches.)
        final img = await _shot(
          rv,
          design ?? d,
          juno,
          (0, 400, 0),
          c,
          o.copyWith(drawDistance: 500),
          fog: false,
        );
        for (final n in hidden) {
          n.visible = true;
        }
        return img;
      }

      // (Juno on the north pavement, in front of the shops.)
      const atShops = (-40.0, 0.4, -math.pi / 2);
      Camera game() {
        final (x, z, _) = atShops;
        final yaw = yawTo(x, z, x + 20, z - 5);
        final c = Camera(yaw: yaw, pitch: -0.1, fov: fov, near: 0.05);
        final bx = x + math.sin(yaw) * 9, bz = z + math.cos(yaw) * 9;
        c.position = Vector3(bx, groundHeight(d, bx, bz) + 3.4, bz);
        return c;
      }

      const clean = RenderOptions.clean, ps1 = RenderOptions();
      const n = 0.0, s = math.pi;
      final pics = <(String, ui.Image)>[
        (
          'Game camera on the shopping street',
          await _shot(v, d, juno, atShops, game(), clean),
        ),
        ('Same, PS1 look', await _shot(v, d, juno, atShops, game(), ps1)),
        (
          'Shop, brick main street, night block, market stall',
          await framed(['shop', 'brick', 'night', 'stall'], n, 0.15, clean),
        ),
        (
          'Garage, tall night block with a screen, city block',
          await framed(['garage', 'night2', 'city'], n, 0.15, clean),
        ),
        (
          'Office tower, screen block',
          await framed(['office', 'screen'], -0.35, 0.12, clean),
        ),
        (
          'Inn and cottage (storybook), dome house, capsule block',
          await framed(
            ['inn', 'cottage', 'domehouse', 'capsule'],
            s,
            0.15,
            clean,
          ),
        ),
        (
          'Tower and wing, round glass tower, rounded office tower',
          await framed(['towerwing', 'glasstower', 'office2'], s, 0.12, clean),
        ),
        (
          'Terraced row up the slope, flats, containers, dome on a roof',
          await framed(
            ['terrace', 'flats', 'boxes', 'lookout'],
            math.pi / 4,
            0.4,
            clean,
          ),
        ),
        (
          'Dome complex, workshop, shack',
          await framed(['domes', 'workshop', 'shack2'], 0.3, 0.4, clean),
        ),
        (
          'Walled fort, adobe house and stacked house in its yard',
          await framed(['fort', 'adobe', 'stack'], 0.2, 0.7, clean),
        ),
      ];
      // At night, the windows lit (a scatter left dark), crowns and
      // screens glowing.
      final night = repairRoom(varietyTown(lit: true));
      final nv = await instantiateRoom(buildRoomModel(night));
      pics.add((
        'Night: lit windows (a scatter left dark), crowns, screens',
        await framed(
          ['brick', 'night', 'stall', 'garage', 'night2'],
          0,
          0.15,
          clean,
          view: nv,
          design: night,
        ),
      ));
      pics.add((
        'From above · ${d.buildings.length} buildings, $tris triangles',
        await _shot(
          v,
          d,
          juno,
          atShops,
          looking(d, 0, -12, 0.3, -1.0, 135, fov: fov),
          clean.copyWith(drawDistance: 500),
          fog: false,
        ),
      ));
      await sheet('building_variety.png', pics, cols: 2);
    });
  }, timeout: const Timeout(Duration(minutes: 15)));
}
