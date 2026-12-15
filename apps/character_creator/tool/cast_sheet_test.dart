// Review sheets of the cast (castDesigns): one per character (front,
// three-quarter, back and a face close-up) and a line-up of them all.
//
//   flutter test tool/cast_sheet_test.dart --dart-define=OUT=/some/dir
//   (--dart-define=ONLY=Cola: that one alone, no line-up)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _only = String.fromEnvironment('ONLY');

const _bg = 0xFF3A3F47;
const _gap = 12, _top = 64;

Future<ui.Image> _draw(Node root, Camera cam, int w, int h) async {
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(root);
  final rec = ui.PictureRecorder();
  final r = Renderer();
  r.paint(
    ui.Canvas(rec),
    ui.Size(w.toDouble(), h.toDouble()),
    scene,
    cam,
    GraphicsSafety.stage(FacetLook.ps1),
  );
  scene.root.children.remove(root);
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  pic.dispose();
  r.clearCache();
  return img;
}

/// A camera on (0, [y], 0) from [yaw], showing [span] metres of height.
Camera _cam(double y, double span, double yaw, {double pitch = -0.05}) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov);
  cam.position = Vector3(0, y, 0) - cam.forward * dist;
  return cam;
}

void _label(ui.Canvas c, String text, double x, double y, double w) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 36,
        fontWeight: FontWeight.bold,
        color: Color(0xFFFFFFFF),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

Future<void> _save(ui.PictureRecorder rec, int w, int h, String name) async {
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
  pic.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cast sheets', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();

    final cast = [
      for (final d in castDesigns)
        if (_only.isEmpty || _only.split(',').contains(d.name)) d,
    ];
    const pw = 420, ph = 760;
    for (final d in cast) {
      final problems = d.validate();
      // ignore: avoid_print
      print('${d.name}: ${problems.isEmpty ? 'ok' : problems.join('; ')}');
      final spec = d.toSpec();
      final model = FacetModel.build(spec, FacetLook.ps1);
      final c = await instantiateFacet(model);
      relaxArms(c);
      final h = spec.height, head = spec.head.height;
      final chin = h - head;
      final shots = [
        for (final yaw in [0.0, 0.75, math.pi + 0.35])
          await _draw(c.root, _cam(h * 0.53, h * 1.22, yaw), pw, ph),
        await _draw(
          c.root,
          _cam(chin + head * 0.6, head * 2.1, 0.3, pitch: -0.03),
          pw,
          ph,
        ),
      ];
      c.dispose();
      final w = 4 * pw + 5 * _gap, hh = _top + ph + 2 * _gap;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      _label(canvas, d.name, 0, 12, w.toDouble());
      for (final (k, img) in shots.indexed) {
        canvas.drawImage(
          img,
          ui.Offset((_gap + k * (pw + _gap)).toDouble(), (_top + _gap) * 1.0),
          ui.Paint(),
        );
        img.dispose();
      }
      await _save(
        rec,
        w,
        hh,
        '${(castDesigns.indexOf(d) + 1).toString().padLeft(2, '0')}_'
        '${d.name.toLowerCase()}.png',
      );
    }
    if (_only.isNotEmpty) return;

    // The line-up: all of them at one scale, a little turned, in rows.
    const lw = 400, lh = 760, perRow = 8;
    final cols = math.min(cast.length, perRow);
    final rows = (cast.length + perRow - 1) ~/ perRow;
    final w = cols * lw + (cols + 1) * _gap;
    final rowH = _top + lh + _gap;
    final hh = rows * rowH + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    for (final (k, d) in cast.indexed) {
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      final c = await instantiateFacet(model);
      relaxArms(c);
      final img = await _draw(c.root, _cam(1.06, 2.3, 0.3), lw, lh);
      c.dispose();
      final x = (_gap + k % perRow * (lw + _gap)).toDouble();
      final y = (k ~/ perRow * rowH).toDouble();
      _label(canvas, d.name, x, y + 12, lw.toDouble());
      canvas.drawImage(img, ui.Offset(x, y + _top + _gap), ui.Paint());
      img.dispose();
    }
    await _save(rec, w, hh, 'lineup.png');
  });
}
