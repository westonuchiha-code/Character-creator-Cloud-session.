// Before/after sheets of the outdoor fixes (MASTER_LIST step 6), on one
// small fenced yard with a hill across its back fence, a slope up its
// left side and a gateway in the front:
//
// * MODE=fence: the fence over the hill and the slope, the gateway, and
//   the party lights hung on the fence up the hill (clean look).
// * MODE=classic: the Classic renderer (Gentle, no depth buffer): a
//   bench and a tree behind the hill, a bench right at the foot of the
//   slope, from three sides.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/outdoor_fix_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=fence --dart-define=NAME=after
import 'dart:io';

import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'terrain_sheet_test.dart' show looking, render, sheet, walker;

const mode = String.fromEnvironment('MODE', defaultValue: 'fence');
const name = String.fromEnvironment('NAME', defaultValue: 'after');

/// The sheets' label font.
Future<void> labelFont() async {
  final f = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
  if (!f.existsSync()) return;
  final l = FontLoader('Inter')
    ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  await l.load();
}

/// The yard (see the top of the file).
RoomDesign yard() {
  final c = RoomController(
    RoomDesign(
      name: 'Yard',
      width: 40,
      depth: 40,
      floor: 'grass',
      outdoor: true,
      fence: 1.6,
      openings: [RoomOpening.of('gate', null, RoomWall.front, 18)],
    ),
  )..makeTerrain();
  c.setTool(tool: TerrainTool.raise, size: 7, strength: 10);
  for (var i = 0; i < 2; i++) {
    for (final x in [-6.0, -1.0, 4.0]) {
      c.sculptAt(x, -6);
    }
  }
  c.setTool(tool: TerrainTool.raise, size: 6, strength: 8);
  for (var i = 0; i < 2; i++) {
    for (final z in [-4.0, 0.0, 4.0]) {
      c.sculptAt(-10, z);
    }
  }
  c.setTool(tool: TerrainTool.smooth, size: 8, strength: 10);
  for (final (x, z) in [(-2.0, -6.0), (-9.0, 0.0)]) {
    c.sculptAt(x, z);
  }
  void put(String type, int x, int z, [int turn = 0]) {
    final (d, _) = placeObject(c.design, type, x, z, turn);
    if (d != null) c.set(d);
  }

  // (Behind the hill, seen from the front; at the foot of the slope.)
  put('bench', 16, 0, 2);
  put('ntTreeRound', 26, 4);
  // (The first spot at the foot of the slope it fits.)
  for (var x = 6; x < 14; x++) {
    final (d, _) = placeObject(c.design, 'bench', x, 20, 1);
    if (d != null) {
      c.set(d);
      break;
    }
  }
  put('grLights', 14, 0, 0);
  return c.design;
}

void main() {
  testWidgets('outdoor fix sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final d = yard();
      final v = await instantiateRoom(buildRoomModel(d));
      const clean = RenderOptions.clean;
      if (mode == 'hooks') {
        // (The party lights from the side, on the hill and on a flat yard
        // with the same 1.6 m fence: where their hooks are.)
        final flat = RoomDesign(
          name: 'Flat',
          width: 40,
          depth: 40,
          floor: 'grass',
          outdoor: true,
          fence: 1.6,
          objects: [const PlacedObject(id: 'l', type: 'grLights', x: 14, z: 0)],
        );
        final fv = await instantiateRoom(buildRoomModel(flat));
        await sheet('hooks_side.png', [
          (
            'Party lights on the hill, from the front',
            await render(v, d, looking(d, -3, -10, 0, -0.5, 6), clean),
          ),
          (
            'The same lights on a flat yard, from the front',
            await render(fv, flat, looking(flat, -3, -10, 0, -0.2, 5), clean),
          ),
          (
            'Party lights on the hill, from the side along the fence',
            await render(v, d, looking(d, -2.5, -9.6, -1.45, -0.05, 6), clean),
          ),
          (
            'The same lights on a flat yard, same 1.6 m fence',
            await render(
              fv,
              flat,
              looking(flat, -2.5, -9.6, -1.45, -0.05, 6),
              clean,
            ),
          ),
        ]);
      } else if (mode == 'fence') {
        await sheet('fence_$name.png', [
          (
            'Back fence over the hill, from the yard ($name)',
            await render(v, d, looking(d, -2, -8, 0, -0.55, 16), clean),
          ),
          (
            'Back fence, from outside ($name)',
            await render(v, d, looking(d, -2, -9, 3.14, -0.35, 14), clean),
          ),
          (
            'Left fence up the slope, from outside ($name)',
            await render(v, d, looking(d, -10, 0, -1.57, -0.35, 14), clean),
          ),
          (
            'Party lights on the fence up the hill ($name)',
            await render(v, d, looking(d, -3, -10, 0, -0.5, 7), clean),
          ),
        ]);
      } else {
        GpuRenderer.enabled = false;
        await sheet('classic_$name.png', [
          (
            'Classic: bench and tree behind the hill, from the front ($name)',
            await render(v, d, looking(d, -2, -8, 0, -0.1, 16), clean),
          ),
          (
            'Classic: low, at eye height ($name)',
            await render(v, d, walker(d, 0, 4, 0.1, -0.02), clean),
          ),
          (
            'Classic: bench at the foot of the slope ($name)',
            await render(v, d, looking(d, -4, 0.25, 1.57, -0.25, 7), clean),
          ),
          (
            'Classic: from the other side ($name)',
            await render(v, d, looking(d, -3, -2, 2.6, -0.3, 13), clean),
          ),
        ]);
        GpuRenderer.enabled = true;
        // (The truth to hold them to: the GPU renderer's depth buffer.)
        await sheet('classic_gpu_reference.png', [
          (
            'GPU (depth buffer): from the front',
            await render(v, d, looking(d, -2, -8, 0, -0.1, 16), clean),
          ),
          (
            'GPU: low, at eye height',
            await render(v, d, walker(d, 0, 4, 0.1, -0.02), clean),
          ),
          (
            'GPU: bench at the foot of the slope',
            await render(v, d, looking(d, -4, 0.25, 1.57, -0.25, 7), clean),
          ),
          (
            'GPU: from the other side',
            await render(v, d, looking(d, -3, -2, 2.6, -0.3, 13), clean),
          ),
        ]);
      }
    });
  }, timeout: const Timeout(Duration(minutes: 8)));
}
