// Review sheet of the short-sleeved button shirt (with and without its
// pocket pen), the skinny tie and the thick rectangle glasses on every
// body: one column a body (and a size of it), each in another colourway;
// a front, a three-quarter view and a close-up of the collar and face.
//
//   flutter test tool/tie_shirt_sheet_test.dart --dart-define=OUT=/some/dir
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

const _bg = 0xFF3A3F47;
const _gap = 10, _top = 56;

Future<ui.Image> _draw(Node root, Camera cam, int w, int h) async {
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(root);
  final r = Renderer();
  final img = await r.renderImage(
    scene,
    cam,
    GraphicsSafety.stage(FacetLook.ps1),
    width: w,
    height: h,
  );
  scene.root.children.remove(root);
  r.clearCache();
  return img;
}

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
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: Color(0xFFFFFFFF),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('short shirt, tie and glasses on every body', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();

    CharacterDesign base(String body) =>
        facetBaseDesigns.firstWhere((d) => d.body == body);
    final shirt = FacetParts.find(PartSlot.top, 'shirt_short_button_pen')!;
    final plain = FacetParts.find(PartSlot.top, 'shirt_short_button')!;
    final tie = FacetParts.find(PartSlot.neck, 'neck_tie_skinny')!;
    final glasses = FacetParts.find(PartSlot.face, 'face_thick_rectangle')!;
    // (Body, its size, label.)
    final columns = [
      ('slim', const Proportions(), 'Slim'),
      ('slim', const Proportions(build: 1.15, height: 0.94), 'Slim, big'),
      ('lean', const Proportions(), 'Lean'),
      (
        'lean',
        const Proportions(build: 1.15, height: 0.9, legs: 0.9),
        'Lean, big',
      ),
      ('lean', const Proportions(build: 0.85, height: 1.08), 'Lean, thin'),
      ('kid', const Proportions(), 'Kid'),
    ];
    const pw = 300, ph = 560, ch = 300;
    final shots = <List<ui.Image>>[];
    for (final (k, (body, props, _)) in columns.indexed) {
      final top = k.isOdd ? plain : shirt;
      final d = wardrobeOutfits.first
          .on(base(body))
          .copyWith(
            proportions: props,
            top: top.id,
            accessories: {PartSlot.face: glasses.id, PartSlot.neck: tie.id},
            colors: {
              for (final e in base(body).colors.entries)
                if (!e.key.endsWith('Shade')) e.key: e.value,
              ...top.colorways[k % top.colorways.length].colors,
              ...tie.colorways[k % tie.colorways.length].colors,
              ...glasses.colorways[k % glasses.colorways.length].colors,
              ColorChannel.bottom: 0xFF26242A,
            },
          );
      final problems = d.validate();
      // ignore: avoid_print
      print(
        '${columns[k].$3}: ${problems.isEmpty ? 'ok' : problems.join('; ')}',
      );
      final spec = d.toSpec();
      final model = FacetModel.build(spec, FacetLook.ps1);
      final c = await instantiateFacet(model);
      relaxArms(c);
      final h = spec.height, head = spec.head.height;
      shots.add([
        await _draw(c.root, _cam(h * 0.53, h * 1.15, 0), pw, ph),
        await _draw(c.root, _cam(h * 0.53, h * 1.15, 0.8), pw, ph),
        await _draw(
          c.root,
          _cam(h - head * 1.3, head * 3.0, 0.35, pitch: -0.03),
          pw,
          ch,
        ),
      ]);
      c.dispose();
    }
    final w = columns.length * (pw + _gap) + _gap;
    final hh = _top + 2 * (ph + _gap) + ch + 2 * _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    for (final (k, col) in shots.indexed) {
      final x = (_gap + k * (pw + _gap)).toDouble();
      _label(canvas, columns[k].$3, x, 14, pw.toDouble());
      var y = (_top + _gap).toDouble();
      for (final img in col) {
        canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
        y += img.height + _gap;
        img.dispose();
      }
    }
    final pic = rec.endRecording();
    final img = await pic.toImage(w, hh);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/float_parts.png').writeAsBytesSync(png!.buffer.asUint8List());
    img.dispose();
    pic.dispose();
  });
}
