// Two cast members side by side (a pair made together), from the front
// and from three-quarters.
//
//   flutter test tool/pair_shot_test.dart --dart-define=OUT=/some/dir
//   (--dart-define=WHO=Stretch,Hush: the pair, left to right;
//   NAME=68_69_pair: the file)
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
const _who = String.fromEnvironment('WHO', defaultValue: 'Stretch,Hush');
const _name = String.fromEnvironment('NAME', defaultValue: '68_69_pair');

const _bg = 0xFF3A3F47;
const _gap = 12, _top = 64;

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pair shot', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();

    final names = _who.split(',');
    final group = Node(name: 'pair');
    final people = <FacetCharacter>[];
    var tallest = 0.0;
    for (final name in names) {
      final spec = castDesigns.firstWhere((d) => d.name == name).toSpec();
      final c = await instantiateFacet(FacetModel.build(spec, FacetLook.ps1));
      relaxArms(c);
      group.children.add(c.root);
      people.add(c);
      tallest = math.max(tallest, spec.height);
    }
    final h = tallest;
    // Side by side, 0.85 m apart; children closer (the camera is closer
    // too), but no closer than their wider arms allow.
    final gap = h < 1.4 ? h * 0.64 : 0.85;
    for (final (k, c) in people.indexed) {
      c.root.position = Vector3((k - (names.length - 1) / 2) * gap, 0, 0);
    }
    const pw = 720, ph = 760;
    final shots = [
      for (final yaw in [0.0, -0.5])
        await _draw(
          group,
          _cam(h * 0.53, h < 1.4 ? h * 1.5 : h * 1.2, yaw),
          pw,
          ph,
        ),
    ];
    for (final c in people) {
      c.dispose();
    }
    final w = 2 * pw + 3 * _gap, hh = _top + ph + 2 * _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    final tp = TextPainter(
      text: TextSpan(
        text: names.join(' and '),
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 36,
          fontWeight: FontWeight.bold,
          color: Color(0xFFFFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w.toDouble());
    tp.paint(canvas, ui.Offset((w - tp.width) / 2, 12));
    for (final (k, img) in shots.indexed) {
      canvas.drawImage(
        img,
        ui.Offset((_gap + k * (pw + _gap)).toDouble(), (_top + _gap) * 1.0),
        ui.Paint(),
      );
      img.dispose();
    }
    final pic = rec.endRecording();
    final img = await pic.toImage(w, hh);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$_name.png').writeAsBytesSync(png!.buffer.asUint8List());
    img.dispose();
    pic.dispose();
  });
}
