// Review sheet of levels and ramps (room_kit landforms.dart): a raised
// plaza with standing walls, a walled ramp from it down to the street, a
// banked embankment beside it and a smooth hill, so hard edges and soft
// land show together; Juno on the plaza at the game camera and at eye
// height, the PS1 look, a side look at the bank, and the whole from
// above.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/landform_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:math' as math;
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

/// A town edge: see the file comment.
RoomDesign townLevels() {
  var d = const RoomDesign(
    name: 'Plaza and ramp',
    width: 80,
    depth: 80,
    floor: 'phGrass',
    outdoor: true,
    sky: 0xFF5C78C8,
  ).copyWith(skyFade: () => const SkyFade(0xFFF2C47C, glow: 0x99FFD890));
  var t = RoomTerrain.flat(d);
  // (A smooth hill beside the ramp, the street climbing its foot, and a
  // rise behind the plaza.)
  for (var i = 0; i < 9; i++) {
    t = t.brush(TerrainTool.raise, 3, 27, 6, 5, base: d.floor) ?? t;
  }
  for (var i = 0; i < 4; i++) {
    t = t.brush(TerrainTool.raise, 28, 4, 9, 5, base: d.floor) ?? t;
  }
  d = d.copyWith(
    terrain: () => t,
    landforms: const [
      RoomLandform(
        id: 'plaza',
        x: 10,
        z: 14,
        width: 30,
        depth: 22,
        height: 1.8,
      ),
      RoomLandform(
        id: 'ramp',
        kind: LandformKind.ramp,
        x: 20,
        z: 36,
        width: 10,
        depth: 19,
        height: 1.8,
        low: 0.12,
        rise: RampRise.back,
        cap: 0xFFF2C434,
      ),
      RoomLandform(
        id: 'bank',
        x: 52,
        z: 12,
        width: 22,
        depth: 24,
        height: 2.5,
        edge: LandEdge.bank,
        angle: 35,
        top: 'phSlabs',
      ),
    ],
    streets: const [
      RoomStreet(id: 'main', points: [(0, 66), (79, 66)], width: 6.5),
    ],
  );
  for (final (type, x, z, turn) in const [('bench', 32, 22, 0)]) {
    final (next, why) = placeObject(d, type, x, z, turn);
    if (next == null) {
      // ignore: avoid_print
      print('no room for $type: $why');
    } else {
      d = next;
    }
  }
  return d;
}

/// Where Juno stands: on the plaza, by the head of the ramp.
const _at = (-6.5, -3.5);

Future<ui.Image> shot(
  RoomView v,
  RoomDesign d,
  FacetCharacter? juno,
  Camera cam,
  RenderOptions o, {
  double face = 0,
}) async {
  final (near, far) = roomWalkFogRange(d);
  final scene = roomScene()
    ..fogNear = near
    ..fogFar = far;
  roomSkyOn(scene, d);
  scene.root.add(v.root);
  if (juno != null) {
    final (x, z) = _at;
    juno.root
      ..position = Vector3(x, groundHeight(d, x, z), z)
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), face);
    scene.root.add(juno.root);
  }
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
  testWidgets('landform sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final d = townLevels();
      final sw = Stopwatch()..start();
      final model = buildRoomModel(d);
      var tris = 0, formTris = 0;
      for (final p in model.root.all) {
        final n = p.mesh?.triangleCount ?? 0;
        tris += n;
        if (p.name.startsWith('landform_')) formTris += n;
      }
      // ignore: avoid_print
      print(
        'built in ${sw.elapsedMilliseconds} ms: $tris tris, landforms '
        '$formTris; Juno stands at '
        '${groundHeight(d, _at.$1, _at.$2).toStringAsFixed(3)}',
      );
      final v = await instantiateRoom(model);
      final juno = await buildFacet(junoDesign.toSpec(), look: FacetLook.clean);
      relaxArms(juno);
      final (x, z) = _at;
      // Facing down the ramp to the street.
      final face = yawTo(x, z, x, z + 10) + math.pi;
      Camera game() {
        final yaw = yawTo(x, z, x + 3, z + 10);
        final c = Camera(yaw: yaw, pitch: -0.32, fov: 55, near: 0.05);
        final bx = x + math.sin(yaw) * 5.5, bz = z + math.cos(yaw) * 5.5;
        c.position = Vector3(bx, groundHeight(d, bx, bz) + 3.6, bz);
        return c;
      }

      Camera eye() {
        const ex = 3.0, ez = 13.0;
        return Camera(
          yaw: yawTo(ex, ez, x, z),
          pitch: 0.02,
          fov: 60,
          near: 0.05,
        )..position = Vector3(ex, groundHeight(d, ex, ez) + 1.6, ez);
      }

      Camera bank() {
        const ex = -1.0, ez = 9.0;
        return Camera(
          yaw: yawTo(ex, ez, 11, -4),
          pitch: -0.05,
          fov: 60,
          near: 0.05,
        )..position = Vector3(ex, groundHeight(d, ex, ez) + 1.6, ez);
      }

      const clean = RenderOptions.clean, ps1 = RenderOptions();
      final pics = <(String, ui.Image)>[
        (
          'Juno on the plaza: game camera',
          await shot(v, d, juno, game(), clean, face: face),
        ),
        (
          'Game camera, PS1 look',
          await shot(v, d, juno, game(), ps1, face: face),
        ),
        (
          'Eye height, from the street',
          await shot(v, d, juno, eye(), clean, face: face),
        ),
        (
          'Eye height, PS1 look',
          await shot(v, d, juno, eye(), ps1, face: face),
        ),
        (
          'The banked embankment (eye height)',
          await shot(v, d, juno, bank(), clean, face: face),
        ),
        (
          'The embankment, PS1 look',
          await shot(v, d, juno, bank(), ps1, face: face),
        ),
        (
          'Eye height, Classic renderer (no depth buffer)',
          await () async {
            GpuRenderer.enabled = false;
            try {
              return await shot(v, d, juno, eye(), ps1, face: face);
            } finally {
              GpuRenderer.enabled = true;
            }
          }(),
        ),
        (
          'From above · $formTris landform triangles',
          await shot(
            v,
            d,
            juno,
            looking(d, 0, 2, 0.4, -0.9, 42),
            clean,
            face: face,
          ),
        ),
      ];
      await sheet('landforms.png', pics, cols: 2);
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
