// Review sheet of the third set of hats: every hat on every body (a
// different hair in each column, the colourways in turn), from the front
// and a three-quarter view, labelled by name.
//
//   flutter test tool/hats3_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/wardrobe/fun_hats3.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');

const _bg = 0xFF3A3F47;
const _gap = 10, _top = 56, _side = 250;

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
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Color(0xFFFFFFFF),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x, y));
}

final columns = [
  ('slim', const Proportions(), 'Slim'),
  ('slim', const Proportions(build: 1.15, height: 0.94), 'Slim, big'),
  ('lean', const Proportions(), 'Lean'),
  ('lean', const Proportions(build: 1.15, height: 0.9, legs: 0.9), 'Lean, big'),
  ('lean', const Proportions(build: 0.85, height: 1.08), 'Lean, thin'),
  ('kid', const Proportions(), 'Kid'),
];

/// One sheet: a column a body, two pictures a row.
Future<void> _sheet(
  List<String> heads,
  List<String> rows,
  List<List<ui.Image>> shots,
  String name, {
  int pw = 240,
  int ph = 260,
}) async {
  final l = FontLoader('Inter');
  final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
  if (f.existsSync()) {
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await l.load();
  final w = _side + heads.length * (pw + _gap) + _gap;
  final hh = _top + rows.length * (ph + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  for (final (k, r) in rows.indexed) {
    _label(
      canvas,
      r,
      10,
      _top + _gap + k * (ph + _gap) + ph / 2 - 10,
      _side - 20,
    );
  }
  for (final (k, col) in shots.indexed) {
    final x = (_side + _gap + k * (pw + _gap)).toDouble();
    _label(canvas, heads[k], x, 14, pw.toDouble());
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
  File('$_out/$name').writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
  pic.dispose();
}

CharacterDesign _base(String body) =>
    facetBaseDesigns.firstWhere((d) => d.body == body);

const _hairs = [
  'afro',
  'longStraight',
  'locsHighTop',
  'spaceBuns',
  'bigPerm',
  'mohawk',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the new hats on every body', () async {
    const pw = 170, ph = 210;
    final hats = [for (final p in funHats3) p as AccessoryPart];
    final shots = <List<ui.Image>>[];
    final heads = <String>[];
    for (final (n, (body, props, label)) in columns.indexed) {
      final fits = {
        for (final h in FacetParts.fitting(PartSlot.hair, body)) h.id,
      };
      final hair = fits.contains(_hairs[n]) ? _hairs[n] : fits.first;
      heads.add('$label, $hair');
      final col = <ui.Image>[];
      for (final (k, hat) in hats.indexed) {
        final way = hat.colorways[(n + k) % hat.colorways.length];
        final d = _base(body).copyWith(
          proportions: props,
          hair: hair,
          accessories: {..._base(body).accessories, PartSlot.head: hat.id},
          colors: {
            for (final e in _base(body).colors.entries)
              if (!e.key.endsWith('Shade')) e.key: e.value,
            ...way.colors,
          },
        );
        final problems = d.validate();
        // ignore: avoid_print
        print('$body ${hat.id}: ${problems.isEmpty ? 'ok' : problems}');
        final spec = d.toSpec();
        final c = await instantiateFacet(FacetModel.build(spec, FacetLook.ps1));
        final h = spec.height, head = spec.head.height;
        final y = h - head * 0.2, span = head * 3.1;
        final front = await _draw(
          c.root,
          _cam(y, span, 0, pitch: -0.1),
          pw,
          ph,
        );
        final side = await _draw(
          c.root,
          _cam(y, span, 0.9, pitch: -0.1),
          pw,
          ph,
        );
        col.add(await _pair(front, side));
        c.dispose();
      }
      shots.add(col);
    }
    await _sheet(
      heads,
      [for (final h in hats) h.label],
      shots,
      'hats2.png',
      pw: pw * 2,
      ph: ph,
    );
  });
}

Future<ui.Image> _pair(ui.Image a, ui.Image b) async {
  final rec = ui.PictureRecorder();
  ui.Canvas(rec)
    ..drawImage(a, ui.Offset.zero, ui.Paint())
    ..drawImage(b, ui.Offset(a.width.toDouble(), 0), ui.Paint());
  final img = await rec.endRecording().toImage(a.width + b.width, a.height);
  a.dispose();
  b.dispose();
  return img;
}
