// Review sheet of buildings (room_kit buildings.dart): a small street of
// a corner shop, a two-storey house and a four-storey apartment block
// with outside walkways and side stairs; Juno on the pavement at the game
// camera and at eye height, the PS1 look, from above, and at dusk with
// the windows lit.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/building_sheet_test.dart --dart-define=OUT=/some/dir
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

/// A small street: see the file comment.
RoomDesign smallStreet({bool lit = false}) {
  final d = const RoomDesign(
    name: 'Small street',
    width: 200,
    depth: 80,
    floor: 'phGrass',
    outdoor: true,
    sky: 0xFF5C78C8,
  ).copyWith(skyFade: () => const SkyFade(0xFFF2C47C, glow: 0x99FFD890));
  return d.copyWith(
    streets: const [
      RoomStreet(id: 'main', points: [(0, 50), (199, 50)], width: 6.5),
      RoomStreet(id: 'side', points: [(8, 50), (8, 0)], width: 6),
    ],
    buildings: [for (final b in _buildings(lit)) b],
  );
}

AreaBuilding _way(String id, AreaBuilding b) =>
    buildingColourways.firstWhere((w) => w.id == id).on(b);

List<AreaBuilding> _buildings(bool lit) => [
  // A boxy corner shop.
  AreaBuilding(
    id: 'shop',
    x: 21,
    z: 23,
    width: 18,
    depth: 16,
    floors: 2,
    ground: GroundFloor.shop,
    wall: WallFinish.brick,
    accent: 0xFFF2C434,
    shutter: ShutterState.open,
    lit: lit,
  ),
  // A rounded shop: round ends, band windows, a rounded roof edge.
  _way(
    'mint',
    AreaBuilding(
      id: 'pill',
      x: 40,
      z: 25,
      width: 26,
      depth: 14,
      form: BuildingForm.rounded,
      floors: 2,
      ground: GroundFloor.shop,
      upper: UpperFloors.bands,
      roof: BuildingRoof.round,
      wall: WallFinish.stucco,
      wallColour: 0xFFF4EEE6,
      accent: 0xFFE0483C,
      lit: lit,
    ),
  ),
  // A dome house with its turret, its cap gold.
  _way(
    'capsule',
    AreaBuilding(
      id: 'dome',
      x: 67,
      z: 19,
      width: 20,
      depth: 20,
      form: BuildingForm.dome,
      floors: 1,
      wall: WallFinish.stucco,
      wallColour: 0xFFF2F0EA,
      roofColour: 0xFFE0A83C,
      accent: 0xFF4A7CC0,
      lit: lit,
    ),
  ),
  // A capsule tower behind it, a red cap.
  _way(
    'bubblegum',
    AreaBuilding(
      id: 'tower',
      x: 74,
      z: 2,
      width: 12,
      depth: 12,
      form: BuildingForm.tower,
      floors: 6,
      roof: BuildingRoof.round,
      wall: WallFinish.stucco,
      wallColour: 0xFFF2F0EA,
      roofColour: 0xFFD8483A,
      lit: lit,
    ),
  ),
  // An apartment block with outside walkways and side stairs.
  _way(
    'tangerine',
    AreaBuilding(
      id: 'flats',
      x: 90,
      z: 17,
      width: 32,
      depth: 22,
      floors: 4,
      ground: GroundFloor.lobby,
      upper: UpperFloors.walkways,
      stairs: true,
      wall: WallFinish.stucco,
      accent: 0xFF2FA8A0,
      lit: lit,
    ),
  ),
  // An adobe house: rounded roof edge, beam ends, arched windows.
  AreaBuilding(
    id: 'adobe',
    x: 125,
    z: 23,
    width: 16,
    depth: 16,
    floors: 2,
    roof: BuildingRoof.round,
    wall: WallFinish.stucco,
    wallColour: 0xFFE6CCA0,
    accent: 0xFF7A4A2A,
    beams: true,
    arches: true,
    lit: lit,
  ),
  // An arch hut in yellow corrugated metal, its front all glass.
  AreaBuilding(
    id: 'hut',
    x: 144,
    z: 21,
    width: 14,
    depth: 18,
    form: BuildingForm.arch,
    floors: 1,
    ground: GroundFloor.lobby,
    wall: WallFinish.metal,
    accent: 0xFF3C3C44,
    lit: lit,
  ),
  // Stacked containers with round windows, over a deck.
  AreaBuilding(
    id: 'boxes',
    x: 162,
    z: 25,
    width: 18,
    depth: 14,
    form: BuildingForm.containers,
    floors: 3,
    upper: UpperFloors.portholes,
    wall: WallFinish.metal,
    wallColour: 0xFFC8402E,
    accent: 0xFF3E8C9C,
    roofColour: 0xFFE8C43C,
    deck: true,
    lit: lit,
  ),
  // A cob house under a big thatched roof, its windows arched.
  AreaBuilding(
    id: 'cob',
    x: 182,
    z: 23,
    width: 16,
    depth: 16,
    form: BuildingForm.rounded,
    floors: 2,
    roof: BuildingRoof.overhang,
    wall: WallFinish.cob,
    roofColour: 0xFFB89A5C,
    accent: 0xFF3E6E8C,
    arches: true,
    lit: lit,
  ),
];

/// Where Juno stands: on the pavement in front of the shop.
const _at = (-34.5, 0.9);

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
  testWidgets('building sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final d = smallStreet();
      final sw = Stopwatch()..start();
      final model = buildRoomModel(d);
      var tris = 0, buildingTris = 0;
      for (final p in model.root.all) {
        final n = p.mesh?.triangleCount ?? 0;
        tris += n;
        if (p.name.startsWith('building_') ||
            d.buildings.any((b) => p.name.startsWith('${b.id}_'))) {
          buildingTris += n;
        }
      }
      // ignore: avoid_print
      print(
        'built in ${sw.elapsedMilliseconds} ms: $tris tris, buildings '
        '$buildingTris; Juno stands at '
        '${groundHeight(d, _at.$1, _at.$2).toStringAsFixed(3)}',
      );
      final v = await instantiateRoom(model);
      final juno = await buildFacet(junoDesign.toSpec(), look: FacetLook.clean);
      relaxArms(juno);
      final (x, z) = _at;
      final face = yawTo(x, z, x + 4, z + 10) + math.pi;
      Camera game() {
        final yaw = yawTo(x, z, x + 2, z - 10);
        final c = Camera(yaw: yaw, pitch: -0.2, fov: 60, near: 0.05);
        final bx = x + math.sin(yaw) * 8.5, bz = z + math.cos(yaw) * 8.5;
        c.position = Vector3(bx, groundHeight(d, bx, bz) + 3.6, bz);
        return c;
      }

      Camera eye(double ex, double tx, {double fov = 66}) =>
          Camera(yaw: yawTo(ex, 11, tx, -3), pitch: 0.16, fov: fov, near: 0.05)
            ..position = Vector3(ex, groundHeight(d, ex, 11) + 1.6, 11);

      const clean = RenderOptions.clean, ps1 = RenderOptions();
      final pics = <(String, ui.Image)>[
        (
          'Juno on the pavement: game camera',
          await shot(v, d, juno, game(), clean, face: face),
        ),
        (
          'Game camera, PS1 look',
          await shot(v, d, juno, game(), ps1, face: face),
        ),
        (
          'Rounded shop, dome house, capsule tower',
          await shot(v, d, juno, eye(-24, -17), clean, face: face),
        ),
        (
          'Same, PS1 look',
          await shot(v, d, juno, eye(-24, -17), ps1, face: face),
        ),
        (
          'Apartment block, adobe house',
          await shot(v, d, juno, eye(9, 10), clean, face: face),
        ),
        (
          'Arch hut, stacked containers, cob house',
          await shot(v, d, juno, eye(35, 35, fov: 74), clean, face: face),
        ),
      ];
      // At dusk, the windows lit.
      final dusk = smallStreet(lit: true).copyWith(sky: 0xFF2A2C5C);
      final dv = await instantiateRoom(buildRoomModel(dusk));
      pics.add((
        'Dusk, windows lit',
        await shot(dv, dusk, juno, eye(-24, -17), clean, face: face),
      ));
      pics.add((
        'From above · $buildingTris building triangles',
        await shot(
          v,
          d,
          juno,
          looking(d, 0, -4, 0.3, -0.75, 95),
          clean,
          face: face,
        ),
      ));
      await sheet('buildings.png', pics, cols: 2);
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
