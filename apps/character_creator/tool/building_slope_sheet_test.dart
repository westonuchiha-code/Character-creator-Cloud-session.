// Review sheet: buildings on sloping land (room_kit buildings.dart,
// building_build.dart, grade.dart). A hill that rises gently on the
// left, steeply in the middle, and a ridge on the right; on it a house,
// a rounded shop, a garage across the slope, a house with a dome, a
// round tower, a terraced row stepping down, and a walled fort astride
// the ridge. Seen at eye height from downhill and uphill, from above,
// and in the PS1 look.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/building_slope_sheet_test.dart --dart-define=OUT=/some/dir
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
import 'terrain_sheet_test.dart' show sheet;

/// The hill and its buildings: see the file comment.
RoomDesign slopeTown() {
  const d = RoomDesign(
    name: 'Buildings on a hill',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
  );
  final (nx, nz) = RoomTerrain.pointsFor(d.width, d.depth);
  final h = Float32List(nx * nz);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      h[j * nx + i] = slopeHeight(
        i / (nx - 1) * d.widthM - d.widthM / 2,
        j / (nz - 1) * d.depthM - d.depthM / 2,
      );
    }
  }
  return d.copyWith(
    terrain: () => RoomTerrain(nx: nx, nz: nz, heights: h),
    buildings: [
      // Gentle (1 in 10), rising to the back.
      BuildingType.house.make('house', 6, 88),
      BuildingType.shop
          .make('shop', 34, 88)
          .copyWith(form: BuildingForm.rounded),
      BuildingType.garage
          .make('garage', 24, 144)
          .copyWith(facing: BuildingFacing.right),
      // Steep (1 in 3).
      BuildingType.domeHouse.make('domehouse', 72, 88),
      BuildingType.glassTower.make('tower', 108, 86).copyWith(floors: 5),
      BuildingType.terrace
          .make('terrace', 68, 136)
          .copyWith(facing: BuildingFacing.right),
      // Astride the ridge.
      BuildingType.fort.make('fort', 148, 60),
    ],
  );
}

/// The hill's height at room-space ([x], [z]) metres: rising toward
/// the back (-z), gently on the left, steeply in the middle, and a ridge
/// down the right (along z, its crest at x 34), each easing into the
/// next.
double slopeHeight(double x, double z) {
  double smooth(double t) {
    final u = t.clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  final back = -z;
  final gentle = 8 + back * 0.1, steep = 8 + back * 0.33;
  final ridge = 8 + (8 - (x - 34).abs() * 0.5).clamp(0.0, 8.0) + back * 0.15;
  final a = smooth((x + 22) / 6), b = smooth((x - 14) / 10);
  return gentle +
      (steep - gentle) * a +
      (ridge - (gentle + (steep - gentle) * a)) * b;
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
  testWidgets('building slope sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final d = repairRoom(slopeTown());
      final model = buildRoomModel(d);
      var tris = 0;
      for (final p in model.root.all) {
        tris += p.mesh?.triangleCount ?? 0;
      }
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
        bool eye = false,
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
        if (eye) {
          // (Standing on the ground there at eye height, looking at it.)
          final g = groundHeight(design ?? d, c.position.x, c.position.z);
          final ey = g + 1.6;
          final hz = math.sqrt(
            math.pow(mid.x - c.position.x, 2) +
                math.pow(mid.z - c.position.z, 2),
          );
          c.position.y = ey;
          c.pitch = math.atan2(mid.y - ey, hz) * 0.8;
        }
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

      const clean = RenderOptions.clean, ps1 = RenderOptions();
      // (Downhill: looking up the hill, -z; uphill: looking down it.)
      const up = 0.0, down = math.pi;
      final pics = <(String, ui.Image)>[
        (
          'Gentle slope from downhill: house, rounded shop',
          await framed(['house', 'shop'], up, 0, clean, eye: true),
        ),
        (
          'Gentle slope from uphill',
          await framed(['house', 'shop'], down, 0, clean, eye: true),
        ),
        (
          'Garage across the slope (its front faces along it)',
          await framed(['garage'], math.pi / 2 + 0.5, 0, clean, eye: true),
        ),
        (
          'Steep slope from downhill: dome house, round tower',
          await framed(['domehouse', 'tower'], up, 0, clean, eye: true),
        ),
        (
          'Steep slope from uphill',
          await framed(['domehouse', 'tower'], down, 0, clean, eye: true),
        ),
        (
          'Steep slope from above at the side: the cut behind, the pad',
          await framed(['domehouse', 'tower'], up - 0.6, 0.45, clean),
        ),
        (
          'Terraced row from its front: a door at each step',
          await framed(['terrace'], math.pi / 2 - 0.5, 0, clean, eye: true),
        ),
        (
          'Terraced row from behind, stepping down the steep slope',
          await framed(['terrace'], -math.pi / 2 + 0.4, 0, clean, eye: true),
        ),
        (
          'Walled fort astride the ridge',
          await framed(['fort'], up + 0.3, 0.35, clean),
        ),
        (
          'The fort from along the ridge',
          await framed(['fort'], up, 0, clean, eye: true),
        ),
        (
          'Steep slope from downhill, PS1 look',
          await framed(['domehouse', 'tower'], up, 0, ps1, eye: true),
        ),
        (
          'From above · $tris triangles',
          await framed([for (final b in d.buildings) b.id], 0.4, 0.9, clean),
        ),
      ];
      await sheet('building_slope.png', pics, cols: 2);
    });
  }, timeout: const Timeout(Duration(minutes: 15)));
}
