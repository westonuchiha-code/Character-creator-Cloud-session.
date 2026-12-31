// Monitors and small TVs on a desk beside a grown-up, to judge their size
// against a body; prints each one's own size.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/monitor_size_sheet_test.dart --dart-define=OUT=/some/file.png
//     (IDS=sgMonitor,skCrt: just those)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rooms/room_walk.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/monitors.png');
  const ids = String.fromEnvironment(
    'IDS',
    defaultValue: 'sgMonitor,skCrt,ctAllInOne,ctTv,apComputer,tv,vtScope',
  );
  test('monitors beside a grown-up', () async {
    await GpuRenderer.prepare();
    const w = 420.0, h = 520.0;
    final model = buildModelJob((keiDesign.toJson(), FacetLook.ps1.index));
    final list = ids.split(',');
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    for (final (i, id) in list.indexed) {
      final b = visibleBounds(objectNode(roomObjectType(id)!))!;
      // ignore: avoid_print
      print(
        '$id wide ${(b[3] - b[0]).toStringAsFixed(3)} '
        'high ${(b[4] - b[1]).toStringAsFixed(3)} '
        'deep ${(b[5] - b[2]).toStringAsFixed(3)}',
      );
      var d = const RoomDesign(name: 'Room', width: 16, depth: 12);
      // (A thing that is not small stands on the floor.)
      final small = roomObjectType(id)!.small;
      if (small) d = placeObject(d, 'desk', 8, 4, 0).$1!;
      final (n, why) = placeObject(d, id, 9, small ? 5 : 4, 0);
      expect(why, isNull, reason: id);
      final walk = RoomWalk(n!, keiDesign);
      await walk.load(model);
      walk
        ..x = -0.2
        ..z = -0.4
        ..y = 0
        ..facing = 0
        ..camYaw = 0.25
        ..camPitch = -0.12
        ..camDist = 2.4;
      walk.step(1 / 30, turn: 1e-6);
      final part = ui.PictureRecorder();
      walk.paint(
        ui.Canvas(part),
        const ui.Size(w, h),
        const RenderOptions(lowRes: 480, wobble: false),
      );
      c.drawImage(
        await part.endRecording().toImage(w.toInt(), h.toInt()),
        ui.Offset(i * (w + 8), 0),
        ui.Paint(),
      );
    }
    final img = await rec.endRecording().toImage(
      (list.length * (w + 8) - 8).toInt(),
      h.toInt(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(out)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}
