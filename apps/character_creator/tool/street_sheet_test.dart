// Review sheet of the streets (room_kit streets.dart): a main road with a
// T-junction and a street that turns a corner (the plain style), on land
// that rises a little; Juno on the corner at the game camera and at eye
// height, the PS1 look, and the whole from above.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/street_sheet_test.dart --dart-define=OUT=/some/dir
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

/// A street corner: see the file comment.
RoomDesign streetCorner() {
  var d = const RoomDesign(
    name: 'Street corner',
    width: 80,
    depth: 80,
    floor: 'phGrass',
    outdoor: true,
    sky: 0xFF5C78C8,
  ).copyWith(skyFade: () => const SkyFade(0xFFF2C47C, glow: 0x99FFD890));
  var t = RoomTerrain.flat(d);
  // (The land rises toward the front, the side street climbing it, a
  // hump behind the main road.)
  for (var i = 0; i < 8; i++) {
    t = t.brush(TerrainTool.raise, 24, 38, 14, 5, base: d.floor) ?? t;
  }
  for (var i = 0; i < 3; i++) {
    t = t.brush(TerrainTool.raise, 30, 6, 8, 5, base: d.floor) ?? t;
  }
  d = d.copyWith(
    terrain: () => t,
    streets: const [
      RoomStreet(id: 'main', points: [(0, 30), (79, 30)], width: 6.5),
      RoomStreet(id: 'side', points: [(50, 30), (50, 79)], width: 6),
      RoomStreet(
        id: 'lane',
        points: [(14, 79), (14, 58), (34, 58)],
        width: 4,
        walk: 2,
        style: StreetStyle.plain,
        centre: StreetLine.none,
        edges: true,
      ),
    ],
  );
  for (final (type, x, z, turn) in const [
    ('bench', 62, 40, 2),
    ('grVending', 40, 40, 2),
  ]) {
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

/// Where Juno stands: on the T-junction's corner, on the pavement.
const _at = (9.6, 0.2);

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
  testWidgets('street sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final d = streetCorner();
      final sw = Stopwatch()..start();
      final model = buildRoomModel(d);
      var tris = 0, streetTris = 0;
      for (final p in model.root.all) {
        final n = p.mesh?.triangleCount ?? 0;
        tris += n;
        if (p.name.startsWith('street_')) streetTris += n;
      }
      // ignore: avoid_print
      print(
        'built in ${sw.elapsedMilliseconds} ms: $tris tris, streets '
        '$streetTris; Juno stands at '
        '${groundHeight(d, _at.$1, _at.$2).toStringAsFixed(3)}, land '
        '${landAtGrid(d, (_at.$1 + 20) * 2, (_at.$2 + 20) * 2).toStringAsFixed(3)}',
      );
      final v = await instantiateRoom(model);
      final juno = await buildFacet(junoDesign.toSpec(), look: FacetLook.clean);
      relaxArms(juno);
      final (x, z) = _at;
      // Facing across the main road.
      final face = yawTo(x, z, x, z - 10) + math.pi;
      Camera game() {
        final yaw = yawTo(x, z, x - 4, z - 10);
        final c = Camera(yaw: yaw, pitch: -0.3, fov: 55, near: 0.05);
        final bx = x + math.sin(yaw) * 5.5, bz = z + math.cos(yaw) * 5.5;
        c.position = Vector3(bx, groundHeight(d, bx, bz) + 3.6, bz);
        return c;
      }

      Camera eye() {
        const ex = 1.0, ez = -9.0;
        return Camera(
          yaw: yawTo(ex, ez, x, z),
          pitch: -0.02,
          fov: 60,
          near: 0.05,
        )..position = Vector3(ex, groundHeight(d, ex, ez) + 1.6, ez);
      }

      Camera lane() {
        const ex = -12.5, ez = 15.0;
        return Camera(
          yaw: yawTo(ex, ez, -12.5, 7),
          pitch: -0.06,
          fov: 60,
          near: 0.05,
        )..position = Vector3(ex, groundHeight(d, ex, ez) + 1.6, ez);
      }

      const clean = RenderOptions.clean, ps1 = RenderOptions();
      final pics = <(String, ui.Image)>[
        (
          'Juno on the corner: game camera',
          await shot(v, d, juno, game(), clean, face: face),
        ),
        (
          'Game camera, PS1 look',
          await shot(v, d, juno, game(), ps1, face: face),
        ),
        (
          'Eye height, across the road',
          await shot(v, d, juno, eye(), clean, face: face),
        ),
        (
          'Eye height, PS1 look',
          await shot(v, d, juno, eye(), ps1, face: face),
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
          'The plain lane turning its corner (eye height)',
          await shot(v, d, juno, lane(), clean, face: face),
        ),
        (
          'From above · $streetTris street triangles',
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
      await sheet('streets.png', pics, cols: 2);
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
