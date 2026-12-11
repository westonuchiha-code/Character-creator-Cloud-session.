// Bigger spaces, drawn with engine3d's renderer: the L-shaped loft, the
// big hall, the outdoor yard and the mezzanine with its stairs and ramp,
// each at three-quarters (the walls on the camera's side cut away) and
// from higher up, clean.
//
//   flutter test tool/bigspace_sheet_test.dart --dart-define=OUT=/some/file.png
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const headerH = 44.0;
const grey = 0xFF8C8C90;

void _text(ui.Canvas c, String s, double x, double y, {double size = 14}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1600));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    'C:/Windows/Fonts/arialbd.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

Camera _camera(
  RoomDesign d,
  double yaw,
  double pitch,
  double aspect, {
  double near = 1,
}) {
  final span = math.max(d.widthM, d.depthM) * 1.1;
  final c = Camera(yaw: yaw, pitch: pitch, fov: 40, near: 0.05);
  final k = math.tan(20 * math.pi / 180);
  final dist = span / 2 / k / math.min(1.0, aspect) + span * 0.25;
  c.position = Vector3(0, d.height * 0.3, 0) - c.forward * dist * near;
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment(
    'OUT',
    defaultValue: 'build/rooms/bigspace.png',
  );
  test('bigger spaces sheet', () async {
    await _fonts();
    File(out).parent.createSync(recursive: true);
    const cw = 720.0, ch = 480.0;
    final rooms = [lShapedSample, bigHallSample, yardSample, mezzanineSample];
    final views = [('three-quarter', 0.75, -0.6), ('high', 2.4, -0.95)];
    final w = cw * views.length, h = headerH + ch * rooms.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(grey),
    );
    _text(
      canvas,
      'Bigger spaces: an L-shaped room, a big hall, an outdoor yard, a '
      'mezzanine with stairs and a ramp (walls on the camera side cut away)',
      12,
      12,
      size: 18,
    );
    final renderer = Renderer();
    for (final (r, d) in rooms.indexed) {
      for (final (col, (vName, yaw, pitch)) in views.indexed) {
        // (A big space's second view from closer in.)
        final close = col == 1 && d.widthM > 12;
        final cam = _camera(d, yaw, pitch, cw / ch, near: close ? 0.45 : 1);
        final view = await instantiateRoom(buildRoomModel(d));
        view.cutaway(cam.forward);
        final (near, far) = roomFogRange(d);
        final scene = Scene(
          sky: d.outdoor ? d.sky : 0xFF2A2838,
          ambient: 0xFF6A6C74,
          sunDirection: Vector3(-0.3, -1, -0.5),
          sunColor: 0xFFE8E2D6,
          fogColor: d.outdoor ? d.sky : 0xFF2A2838,
          fogNear: near,
          fogFar: far,
        )..root.add(view.root);
        view.light(scene);
        canvas.save();
        canvas.translate(col * cw, headerH + r * ch);
        canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cw, ch));
        renderer.paint(
          canvas,
          const ui.Size(cw, ch),
          scene,
          cam,
          RenderOptions.clean,
        );
        canvas.restore();
        renderer.clearCache();
        _text(
          canvas,
          '${d.name} · ${d.widthM.toStringAsFixed(0)} × '
          '${d.depthM.toStringAsFixed(0)} m · ${d.objects.length} objects · '
          '${close ? 'closer' : vName}',
          col * cw + 8,
          headerH + r * ch + ch - 22,
        );
        view.dispose();
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(out).writeAsBytesSync(png!.buffer.asUint8List());
  });
}
