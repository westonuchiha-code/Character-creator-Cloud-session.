// Review sheet of the shops' ready sign pictures (room_kit
// shop_signs.dart): two rows of shops facing a street, every picture on a
// board, by day and at night with the windows lit, and boards of five
// lengths with the same pictures.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/shop_sign_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/rooms/room_stage.dart' show roomScene;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'outdoor_fix_sheet_test.dart' show labelFont;
import 'terrain_sheet_test.dart' show sheet;

/// Shops side by side, [ids] on their boards, each [cells] wide.
RoomDesign signStreet(List<String?> ids, List<int> cells, DayTime time) {
  final width = cells.fold(8, (n, c) => n + c);
  var x = 4;
  final all = <AreaBuilding>[];
  for (final (i, id) in ids.indexed) {
    final way = buildingColourways[i * 5 % buildingColourways.length];
    all.add(
      BuildingType.shop
          .make('s$i', x, 8)
          .copyWith(
            width: cells[i],
            floors: 2,
            wallColour: () => way.wall,
            trim: way.trim,
            accent: way.accent,
            signPicture: () => id,
          ),
    );
    x += cells[i];
  }
  return repairRoom(
    withTimeOfDay(
      RoomDesign(
        name: 'Signs',
        width: width,
        depth: 60,
        floor: 'phAsphalt',
        outdoor: true,
        buildings: all,
      ),
      time,
    ),
  );
}

Future<ui.Image> _shot(RoomDesign d, double from, double to) async {
  final v = await instantiateRoom(buildRoomModel(d));
  final scene = roomScene();
  roomSkyOn(scene, d);
  scene.root.add(v.root);
  v.light(scene);
  const fov = 34.0, w = 1280, h = 270;
  final x0 = from * RoomDesign.cell - d.widthM / 2;
  final x1 = to * RoomDesign.cell - d.widthM / 2;
  final b = d.buildings.first;
  final front = (b.z + b.depth) * RoomDesign.cell - d.depthM / 2;
  final dist = (x1 - x0) / 2 / (math.tan(fov * math.pi / 360) * w / h);
  final cam = Camera(yaw: 0, fov: fov, near: 0.05)
    ..position = Vector3((x0 + x1) / 2, 3.0, front + dist);
  return GpuRenderer().renderImage(
    scene,
    cam,
    RenderOptions.clean.copyWith(drawDistance: 500),
    width: w,
    height: h,
  );
}

void main() {
  testWidgets('shop signs', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final ids = [for (final s in shopSigns) s.id];
      final rows = <(String, ui.Image)>[];
      for (var i = 0; i < ids.length; i += 6) {
        final some = ids.sublist(i, math.min(i + 6, ids.length));
        final time = i ~/ 6 % 2 == 1 ? DayTime.night : DayTime.day;
        final d = signStreet(some, List.filled(some.length, 14), time);
        rows.add((some.join(', '), await _shot(d, 4, 4.0 + some.length * 14)));
      }
      final wide = [8, 12, 18, 24, 32];
      for (final time in [DayTime.dusk, DayTime.night]) {
        final d = signStreet(
          ['fish', 'guitar', 'burger', 'tyres', 'spanner'],
          wide,
          time,
        );
        rows.add(('Boards of any length, ${time.name}', await _shot(d, 4, 98)));
      }
      await sheet('shop_signs.png', rows, cols: 2, cw: 960, ch: 202);
    });
  }, timeout: const Timeout(Duration(minutes: 20)));
}
