// The review sheet of the non-anime creator's low-poly figures: the man
// and the woman, each in its outfit, drawn from their exported .glb
// files read back, at about the size a game shows a character, and a
// row of close views; and each one's picture.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_ps2_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/ps2');
const _size = int.fromEnvironment('SIZE', defaultValue: 512);
const _hang = int.fromEnvironment('HANG', defaultValue: 8);
const _bg = 0xFF9A9CA2;

void _text(ui.Canvas c, String t, double x, double y, double w, double size) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF1C1F24),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

Future<ui.Image> _shot(
  GpuRenderer r,
  Node node,
  Vector3 target,
  double span,
  double yaw,
  int w,
  int h, {
  double pitch = -0.03,
}) async {
  const fov = 22.0;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(node);
  final img = await r.renderImage(
    scene,
    cam,
    FacetLook.clean.render.copyWith(fog: false),
    width: w,
    height: h,
  );
  scene.root.children.remove(node);
  r.clearCache();
  return img;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the low-poly figures sheet', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);

    Future<(Node, RealisticBodyExport)> body(RealisticDesign d) async {
      final e = exportRealisticBody(d, picture: _size);
      final path = '$_out/nonanime_${d.sex.name}.glb';
      File(path).writeAsBytesSync(e.glb);
      final model = await loadGltfModel(
        File(path).readAsBytesSync(),
        name: d.name,
      );
      // (The file rests with the arms out in an A, as the skin is bound;
      // here they hang.)
      for (final (j, side) in const [('upperArmL', 1.0), ('upperArmR', -1.0)]) {
        _find(model.node, j)!.rotation = Quaternion.axisAngle(
          Vector3(0, 0, 1),
          side * _hang * math.pi / 180,
        );
      }
      return (model.node, e);
    }

    const w = 250, h = 500, cw = 250, chh = 400, hh = 300;
    const pad = 10.0;
    final rec = ui.PictureRecorder();
    const width = 6 * (w + pad) + pad,
        height = 44.0 + h + 30 + chh + 34 + hh + 30;
    final canvas = ui.Canvas(rec)
      ..drawRect(
        const ui.Rect.fromLTWH(0, 0, width, height),
        ui.Paint()..color = const ui.Color(_bg),
      );
    var x = pad;
    final notes = <String>[];
    final close =
        <(RealisticDesign, String, Vector3, double, double, double)>[];
    final hands =
        <(RealisticDesign, String, Vector3, double, double, double)>[];
    for (final sex in RealisticSex.values) {
      final d = RealisticDesign.dressed(name: sex.label, sex: sex);
      final (_, e) = await body(d);
      final sp = e.body.spec;
      final extras = e.json['extras']! as Map;
      notes.add(
        '${sex.label}: ${extras['triangles']} triangles, one '
        '${extras['textureSize']} px picture, '
        '${(e.glb.length / 1024).round()} KB',
      );
      final pic = Ps2Picture.of(e.body.ps2!, d.face, size: _size);
      File('$_out/nonanime_${sex.name}_picture.png')
          .writeAsBytesSync(rPng(pic.rgba, pic.size, pic.size));
      final mid = Vector3(0, sp.height / 2, 0);
      for (final (label, yaw) in const [
        ('front', 0.0),
        ('three-quarter', 0.7),
        ('back', 3.14159),
      ]) {
        final (node, _) = await body(d);
        final img = await _shot(r, node, mid, 1.98, yaw, w, h);
        canvas.drawImage(img, ui.Offset(x, 44), ui.Paint());
        _text(
          canvas,
          '${sex.label.toLowerCase()}: $label',
          x,
          46.0 + h,
          w + 0.0,
          14,
        );
        x += w + pad;
      }
      close.addAll([
        (
          d,
          'head and chest',
          Vector3(0, sp.chestY + 0.14, 0),
          0.74,
          0.35,
          -0.03,
        ),
        (d, 'hips and hands', Vector3(0, sp.hipsY - 0.02, 0), 0.74, 0.5, -0.03),
        (d, 'feet', Vector3(0, 0.16, 0.05), 0.56, 0.75, -0.38),
      ]);
      // The left hand from three sides.
      final hand = Vector3(sp.shoulderX + 0.105, sp.hipsY - 0.17, 0.01);
      hands.addAll([
        (d, '${sex.label.toLowerCase()}\'s hand: front', hand, 0.34, 0, 0),
        (d, 'from its side', hand, 0.34, 1.5708, 0),
        (d, 'three-quarter, from above', hand, 0.34, 0.8, -0.7),
      ]);
    }
    x = pad;
    final scale = (width - pad) / 6 - pad;
    for (final (d, label, at, span, yaw, pitch) in close) {
      final (node, _) = await body(d);
      final img = await _shot(r, node, at, span, yaw, cw, chh, pitch: pitch);
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, cw + 0.0, chh + 0.0),
        ui.Rect.fromLTWH(x, 44.0 + h + 26, scale, chh + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      _text(canvas, label, x, 46.0 + h + 26 + chh, scale, 14);
      x += scale + pad;
    }
    x = pad;
    for (final (d, label, at, span, yaw, pitch) in hands) {
      final (node, _) = await body(d);
      final img = await _shot(r, node, at, span, yaw, cw, hh, pitch: pitch);
      final top = 44.0 + h + 30 + chh + 34;
      canvas.drawImage(img, ui.Offset(x, top), ui.Paint());
      _text(canvas, label, x, top + hh + 2, scale, 14);
      x += scale + pad;
    }
    _text(
      canvas,
      'Character Creator (non-anime): ${notes.join('   |   ')}',
      0,
      12,
      width,
      17,
    );
    final out = await rec.endRecording().toImage(width.round(), height.round());
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/nonanime_ps2_sheet.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print('-> $_out/nonanime_ps2_sheet.png\n${notes.join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
