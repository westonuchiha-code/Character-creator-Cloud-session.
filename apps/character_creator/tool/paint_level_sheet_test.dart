// Review sheet of terrain painted in a ground that may not bend (room_kit
// grade.dart): pavement slabs painted on the side of a curved hill level
// themselves (one plane, the hill cut and filled round them) while grass
// beside them keeps its curves. Juno on the patch at the game camera,
// the PS1 look and from above.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/paint_level_sheet_test.dart --dart-define=OUT=/some/dir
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

/// A grass hill with a patch of slabs painted on its side.
RoomDesign paintedHill() {
  const d = RoomDesign(
    name: 'Painted hill',
    width: 60,
    depth: 60,
    floor: 'phGrass',
    outdoor: true,
  );
  final (nx, nz) = RoomTerrain.pointsFor(d.width, d.depth);
  final h = Float32List(nx * nz);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final x = i / (nx - 1) * d.widthM - d.widthM / 2;
      final z = j / (nz - 1) * d.depthM - d.depthM / 2;
      h[j * nx + i] =
          3.2 * math.exp(-(x * x + z * z) / 60) +
          0.5 * math.sin(x / 2.2) * math.cos(z / 2.7) +
          0.6;
    }
  }
  var t = RoomTerrain(nx: nx, nz: nz, heights: h);
  for (var k = 0; k < 4; k++) {
    t =
        t.brush(
          TerrainTool.paint,
          19,
          13,
          4.5,
          10,
          ground: 'phPavement',
          base: d.floor,
        ) ??
        t;
  }
  return d.copyWith(terrain: () => t);
}

/// Where Juno stands: on the patch.
const _at = (4.0, -2.0);

Future<ui.Image> _shot(
  RoomView v,
  RoomDesign d,
  FacetCharacter juno,
  Camera cam,
  RenderOptions o,
) async {
  final (near, far) = roomWalkFogRange(d);
  final scene = roomScene()
    ..fogNear = near
    ..fogFar = far;
  roomSkyOn(scene, d);
  scene.root.add(v.root);
  final (x, z) = _at;
  juno.root.position = Vector3(x, groundHeight(d, x, z), z);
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
  testWidgets('painted level sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final d = paintedHill();
      final v = await instantiateRoom(buildRoomModel(d));
      final juno = await buildFacet(junoDesign.toSpec(), look: FacetLook.clean);
      relaxArms(juno);
      final (x, z) = _at;
      Camera game() {
        final yaw = yawTo(x + 4, z + 7, x, z);
        final c = Camera(yaw: yaw, pitch: -0.3, fov: 55, near: 0.05);
        final bx = x + 4.5, bz = z + 7.5;
        c.position = Vector3(bx, groundHeight(d, x, z) + 3.4, bz);
        return c;
      }

      const clean = RenderOptions.clean, ps1 = RenderOptions();
      await sheet('paint_level.png', [
        ('Game camera', await _shot(v, d, juno, game(), clean)),
        ('Game camera, PS1 look', await _shot(v, d, juno, game(), ps1)),
        (
          'Side on',
          await _shot(v, d, juno, looking(d, x, z, 1.75, -0.12, 14), clean),
        ),
        (
          'From above',
          await _shot(v, d, juno, looking(d, 0, 0, 0.5, -0.8, 30), clean),
        ),
      ], cols: 2);
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
