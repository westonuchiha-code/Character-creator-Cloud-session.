// The sample rooms, drawn with engine3d's renderer: each from the front
// and at three-quarters with the walls on the camera's side cut away, in
// the PS1 look and clean; and every object of the catalogue.
//
//   flutter test tool/room_sheet_test.dart --dart-define=OUT=/some/dir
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

/// A camera at [yaw] round the room, [pitch] down, far enough back to see
/// all of it.
Camera roomCamera(RoomDesign d, double yaw, double pitch, double aspect) {
  final span = math.max(d.widthM, d.depthM) * 1.1;
  final c = Camera(yaw: yaw, pitch: pitch, fov: 40, near: 0.05);
  final k = math.tan(20 * math.pi / 180);
  final dist = span / 2 / k / math.min(1.0, aspect) + span * 0.25;
  c.position = Vector3(0, d.height * 0.3, 0) - c.forward * dist;
  return c;
}

Scene roomScene() => Scene(
  sky: grey,
  ambient: 0xFF6A6C74,
  sunDirection: Vector3(-0.3, -1, -0.5),
  sunColor: 0xFFE8E2D6,
  fogNear: 60,
  fogFar: 90,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/rooms');
  test('room sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const cw = 560.0, ch = 400.0;
    final views = [('front', 0.0, -0.55), ('three-quarter', 0.75, -0.6)];
    final looks = [
      ('PS1', RenderOptions(lowRes: ch ~/ 2)),
      ('clean', RenderOptions.clean),
    ];
    final rooms = roomSamples;
    final cols = views.length * looks.length;
    final w = cw * cols, h = headerH + ch * rooms.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(grey),
    );
    _text(
      canvas,
      'Sample rooms: front and 3/4, the walls on the camera side cut away; PS1 and clean',
      12,
      12,
      size: 18,
    );
    final renderer = Renderer();
    for (final (r, d) in rooms.indexed) {
      var col = 0;
      for (final (vName, yaw, pitch) in views) {
        final cam = roomCamera(d, yaw, pitch, cw / ch);
        final view = await instantiateRoom(buildRoomModel(d));
        view.cutaway(cam.forward);
        final scene = roomScene()..root.add(view.root);
        view.light(scene);
        for (final (lName, o) in looks) {
          canvas.save();
          canvas.translate(col * cw, headerH + r * ch);
          canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cw, ch));
          renderer.paint(canvas, const ui.Size(cw, ch), scene, cam, o);
          canvas.restore();
          renderer.clearCache();
          _text(
            canvas,
            '${d.name} · $vName · $lName',
            col * cw + 8,
            headerH + r * ch + ch - 22,
          );
          col++;
        }
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/rooms.png').writeAsBytesSync(png!.buffer.asUint8List());

    // Every object.
    const ow = 240.0, oh = 220.0, per = 5;
    final rows = (roomObjects.length / per).ceil();
    final rec2 = ui.PictureRecorder();
    final c2 = ui.Canvas(rec2);
    c2.drawRect(
      ui.Rect.fromLTWH(0, 0, ow * per, headerH + oh * rows),
      ui.Paint()..color = const ui.Color(grey),
    );
    _text(c2, 'Room objects (${roomObjects.length}), clean', 12, 12, size: 18);
    for (final (i, t) in roomObjects.indexed) {
      final x = (i % per) * ow, y = headerH + (i ~/ per) * oh;
      final node = objectNode(t);
      final size =
          math.max(math.max(t.w, t.d) * RoomDesign.cell, t.height) * 1.2;
      final cam = Camera(yaw: 0.6, pitch: -0.45, fov: 30, near: 0.02);
      cam.position =
          Vector3(0, t.height / 2, 0) -
          cam.forward * (size / 2 / math.tan(15 * math.pi / 180));
      c2.save();
      c2.translate(x, y);
      c2.clipRect(const ui.Rect.fromLTWH(0, 0, ow, oh));
      renderer.paint(
        c2,
        const ui.Size(ow, oh),
        roomScene()..root.add(node),
        cam,
        RenderOptions.clean,
      );
      c2.restore();
      _text(
        c2,
        '${t.label}  [${t.tags.names.join(', ')}]',
        x + 6,
        y + oh - 20,
        size: 12,
      );
    }
    final img2 = await rec2.endRecording().toImage(
      (ow * per).round(),
      (headerH + oh * rows).round(),
    );
    final png2 = await img2.toByteData(format: ui.ImageByteFormat.png);
    File('$out/objects.png').writeAsBytesSync(png2!.buffer.asUint8List());
    for (final d in rooms) {
      File('$out/${d.name.toLowerCase().replaceAll(' ', '_')}.glb')
          .writeAsBytesSync(exportRoomGlb(d));
    }
  });
}
