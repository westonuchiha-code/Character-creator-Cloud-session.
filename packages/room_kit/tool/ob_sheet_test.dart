// Pictures and numbers for the skater bedroom (the owner's concept pack):
// every skater object checked against a depth-buffered drawing (wrong
// pixels per 10000, coplanar area) and drawn from four sides, the room
// at the Creator's camera and from the doorway with Juno by the bed.
//
//   flutter test tool/skater_sheet_test.dart --dart-define=OUT=some/dir \
//     [--dart-define=PART=progress|objects|room|all]
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/flush_subjects.dart';

Future<void> _png(ui.Image img, String path) async {
  final b = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(Uint8List.sublistView(b!));
}

/// The Creator's corner camera on [d] (room_stage.dart's RoomCam).
Camera creatorCam(RoomDesign d, {double yaw = 0.75, double pitch = -0.6}) {
  const fov = 40.0;
  final k = math.tan(fov / 2 * math.pi / 180);
  final span = math.max(d.widthM, d.depthM);
  final dist = span * 1.1 / 2 / k + span * 0.25;
  final c = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.05);
  c.position = Vector3(0, d.height * 0.3, 0) - c.forward * dist;
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/kg');
  final r = Renderer();

  double shoot(
    ui.Canvas canvas,
    Scene scene,
    Camera cam,
    double x,
    double y,
    int size,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()));
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF8C8C96),
    );
    final f = flushFrame(
      r,
      scene,
      cam,
      size,
      canvas: canvas,
      options: const RenderOptions(fog: false, wobble: false),
    );
    canvas.restore();
    return f.per10k;
  }

  Future<void> save(ui.PictureRecorder rec, int w, int h, String name) async {
    final img = await rec.endRecording().toImage(w, h);
    Directory(out).createSync(recursive: true);
    await _png(img, '$out/$name');
    img.dispose();
  }

  test('boombox: checked and drawn', () async {
    final t = roomObjectType('obBoombox')!;
    const cell = 300;
    final report = StringBuffer();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (row, on) in [true, false].indexed) {
      final n = objectNode(t, state: {'on': on});
      final scene = flushScene()..root.add(n);
      report.writeln(
        checkSubject(FlushSubject('obj:${t.id} on=$on', scene, n)),
      );
      final b = visibleBounds(n)!;
      for (var k = 0; k < 4; k++) {
        shoot(
          canvas,
          scene,
          flushCamera(b, 0.6 + k * math.pi / 2, k.isEven ? -0.45 : -0.2),
          k * cell.toDouble(),
          row * cell.toDouble(),
          cell,
        );
      }
    }
    await save(rec, 4 * cell, 2 * cell, 'ob_boombox.png');
    File('$out/ob_boombox.txt').writeAsStringSync(report.toString());
    // ignore: avoid_print
    print(report);
  });
}
