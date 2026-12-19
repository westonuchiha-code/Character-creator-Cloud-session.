// Test patch for the outdoor look (the meadow hollow's way in, re-dressed
// in the suite's own look): the owner's photo ground and the nature
// pieces' Photo look, a pavement path from the gate, a bench and a vending
// machine at the town's edge, a warm late sky, trees closing it in. Juno
// stands in it: now vs. new at the game camera and at eye height, and the
// new one in the PS1 look.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/outdoor_patch_sheet_test.dart --dart-define=OUT=/some/dir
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
import 'outdoor_sample_sheet_test.dart' show follow, yawTo;
import 'terrain_sheet_test.dart' show sheet;

/// The meadow hollow with its way in re-dressed.
RoomDesign patched(RoomDesign d0) {
  final rnd = math.Random(11);
  final t0 = d0.terrain!;
  // (The grounds as the photo ones: meadow drifts kept.)
  const swap = {'phDirt': 'phEarth', 'phGravel': 'phStones'};
  var t = RoomTerrain(
    nx: t0.nx,
    nz: t0.nz,
    heights: t0.heights,
    grounds: [for (final g in t0.grounds) swap[g] ?? g],
    paint: t0.paint,
  );
  var d = d0.copyWith(
    floor: 'phGrass',
    // (A late sky: deep blue overhead to gold at the horizon, the sun
    // low behind the knoll.)
    sky: 0xFF5C78C8,
    skyFade: () => const SkyFade(0xFFF2C47C, glow: 0xFFFFD890, glowTurn: 340),
  );
  double px(double x) => x + d.widthM / 2;
  double pz(double z) => z + d.depthM / 2;
  void dab(double x, double z, double r, int k, String ground) {
    t =
        t.brush(
          TerrainTool.paint,
          px(x),
          pz(z),
          r,
          k,
          ground: ground,
          base: d.floor,
        ) ??
        t;
  }

  // The pavement from the gate to a little square, where the path
  // wears to earth.
  for (var z = 25.0; z > 17.0; z -= 0.5) {
    final f = (25 - z) / 8;
    dab(2.0 - f * 1.6, z, 1.4, 9, 'phSlabs');
  }
  dab(0.2, 16.2, 2.6, 9, 'phSlabs');
  dab(-0.6, 14.4, 1.6, 4, 'phSlabs');
  // Leaf litter under the trees.
  for (final (x, z) in const [
    (-6.0, 3.5),
    (-6.5, 22.0),
    (7.5, 22.5),
    (8.5, 16.0),
  ]) {
    dab(x, z, 2.6, 4, 'phLitter');
    dab(x + 1, z - 0.8, 1.6, 3, 'phLitter');
  }
  d = d.copyWith(terrain: () => t);

  (int, int) cellOf(double x, double z) => (
    ((x + d.widthM / 2) / RoomDesign.cell).floor(),
    ((z + d.depthM / 2) / RoomDesign.cell).floor(),
  );
  bool put(String type, double x, double z, {int turn = 0, String? way}) {
    for (var i = 0; i < 8; i++) {
      final ox = i == 0 ? 0.0 : (rnd.nextDouble() - 0.5) * 0.8 * i;
      final oz = i == 0 ? 0.0 : (rnd.nextDouble() - 0.5) * 0.8 * i;
      final (cx, cz) = cellOf(x + ox, z + oz);
      // (A thing on the fence: whichever way the fence there faces.)
      var (next, _) = placeObject(d, type, cx, cz, turn);
      for (var tt = 0; next == null && type.startsWith('dc_') && tt < 4; tt++) {
        (next, _) = placeObject(d, type, cx, cz, tt);
      }
      if (next != null) {
        d = next;
        if (way != null) {
          d = d.withObject(d.objects.last.copyWith(colourway: () => way));
        }
        return true;
      }
    }
    final (cx, cz) = cellOf(x, z);
    // ignore: avoid_print
    print(
      'no room for $type at $x, $z: ${placeObject(d, type, cx, cz, turn).$2}',
    );
    return false;
  }

  // The town's edge at the gate: a bench beside the pavement, a vending
  // machine on a little square.
  put('bench', -2.4, 16.4, turn: 1);
  if (put('grVending', 3.0, 15.6, turn: 3, way: 'cherryCola')) {
    final o = d.objects.last;
    d = d.withObject(o.copyWith(state: {...o.state, 'on': true}));
  }
  // Trees closing the way in.
  put('ntTreeRound', -6.5, 22.0);
  put('ntTreePine', 7.5, 22.5);
  put('ntTreeTall', 8.5, 16.0, way: 'summer');
  put('ntBushWide', -4.0, 19.0);
  put('ntBushRound', 5.5, 18.0);
  // Every nature piece in its Photo look.
  for (final o in [...d.objects]) {
    if (o.type.startsWith('nt')) {
      d = d.withObject(o.copyWith(state: {...o.state, 'alt': true}));
    }
  }
  return d;
}

/// Where Juno stands and the way she faces.
const _at = (1.6, 21.5);

Future<ui.Image> shot(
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
  final (x, z) = _at;
  juno.root
    ..position = Vector3(x, groundHeight(d, x, z), z)
    ..rotation = Quaternion.axisAngle(
      Vector3(0, 1, 0),
      yawTo(x, z, -3, 11) + math.pi,
    );
  scene.root
    ..add(v.root)
    ..add(juno.root);
  v.light(scene);
  final img = await GpuRenderer().renderImage(
    scene,
    cam,
    o,
    width: 640,
    height: 400,
  );
  scene.root.children
    ..remove(v.root)
    ..remove(juno.root);
  return img;
}

void main() {
  testWidgets('outdoor test patch sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final before = meadowHollowSample;
      final after = patched(before);
      final juno = await buildFacet(junoDesign.toSpec(), look: FacetLook.clean);
      relaxArms(juno);
      final vb = await instantiateRoom(buildRoomModel(before));
      final va = await instantiateRoom(buildRoomModel(after));
      final (x, z) = _at;
      final yaw = yawTo(x, z, -3, 11);
      Camera game(RoomDesign d) => follow(d, x, z, yaw, back: 5.5, up: 2.2);
      // Eye height, a few steps up the path, looking back at her and
      // the gate.
      Camera eye(RoomDesign d) {
        const ex = -1.4, ez = 12.6;
        return Camera(
          yaw: yawTo(ex, ez, x + 0.6, z + 2),
          pitch: -0.03,
          fov: 60,
          near: 0.05,
        )..position = Vector3(ex, groundHeight(d, ex, ez) + 1.6, ez);
      }

      // Eye height behind her, toward the glow.
      Camera sun(RoomDesign d) {
        const ex = 3.0, ez = 25.5;
        return Camera(yaw: 0.35, pitch: 0.02, fov: 60, near: 0.05)
          ..position = Vector3(ex, groundHeight(d, ex, ez) + 1.6, ez);
      }

      const clean = RenderOptions.clean;
      final pics = <(String, ui.Image)>[
        ('Now: game camera', await shot(vb, before, juno, game(before), clean)),
        ('New: game camera', await shot(va, after, juno, game(after), clean)),
        ('Now: eye height', await shot(vb, before, juno, eye(before), clean)),
        ('New: eye height', await shot(va, after, juno, eye(after), clean)),
        (
          'New: game camera, PS1 look',
          await shot(va, after, juno, game(after), const RenderOptions()),
        ),
        (
          'New: eye height, PS1 look',
          await shot(va, after, juno, eye(after), const RenderOptions()),
        ),
        (
          'New: eye height, toward the low sun',
          await shot(va, after, juno, sun(after), clean),
        ),
        (
          'New: toward the low sun, PS1 look',
          await shot(va, after, juno, sun(after), const RenderOptions()),
        ),
      ];
      await sheet('outdoor_patch.png', pics, cols: 2);
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
