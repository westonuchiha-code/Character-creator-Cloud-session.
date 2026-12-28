// A review sheet of one look of the non-anime creator's clothes on both
// bodies (LOOK: a `ROutfit`), and of its colourways, drawn from their exported .glb
// files read back.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_wear_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=LOOK=stripedTee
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
const _look = String.fromEnvironment('LOOK', defaultValue: 'stripedTee');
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

  test('a look on both bodies', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);

    final made = <RealisticDesign, RealisticBodyExport>{};
    Future<(Node, RealisticBodyExport)> body(RealisticDesign d) async {
      final e = made[d] ??= exportRealisticBody(
        d,
        picture: _size,
        faces: false,
      );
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

    const w = 300, h = 600, cw = 370, ch = 460, k = 2;
    const pad = 10.0, width = 6 * (w + pad) + pad;
    final outfit = ROutfit.named(_look)!;

    Future<void> save(
      String file,
      double height,
      Future<void> Function(ui.Canvas c) draw,
    ) async {
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, width, height),
          ui.Paint()..color = const ui.Color(_bg),
        );
      await draw(c);
      final out = await rec.endRecording().toImage(
        width.round(),
        height.round(),
      );
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$file').writeAsBytesSync(png!.buffer.asUint8List());
    }

    Future<void> view(
      ui.Canvas c,
      RealisticDesign d,
      double x,
      double y,
      int w,
      int h,
      String label,
      Vector3 at,
      double span,
      double yaw, [
      double pitch = -0.03,
      Map<String, (Vector3, double)> pose = const {},
    ]) async {
      final (node, _) = await body(d);
      for (final e in pose.entries) {
        _find(node, e.key)!.rotation = Quaternion.axisAngle(
          e.value.$1,
          e.value.$2 * math.pi / 180,
        );
      }
      final img = await _shot(
        r,
        node,
        at,
        span,
        yaw,
        w * k,
        h * k,
        pitch: pitch,
      );
      c.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, w * k + 0.0, h * k + 0.0),
        ui.Rect.fromLTWH(x, y, w + 0.0, h + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      _text(c, label, x, y + h + 3, w + 0.0, 14);
    }

    final both = [
      for (final sex in RealisticSex.values)
        RealisticDesign(name: sex.label, sex: sex, outfit: outfit),
    ];
    await save('wear_$_look.png', 40.0 + h + 28 + ch + 28, (c) async {
      var x = pad;
      final notes = <String>[];
      for (final d in both) {
        final (_, e) = await body(d);
        final who = d.sex.label.toLowerCase(), sp = e.body.spec;
        notes.add('$who ${(e.json['extras']! as Map)['triangles']} triangles');
        final pic = Ps2Picture.of(e.body.ps2!, d.face, size: _size);
        File('$_out/wear_${_look}_${d.sex.name}_picture.png')
            .writeAsBytesSync(rPng(pic.rgba, pic.size, pic.size));
        final mid = Vector3(0, sp.height / 2, 0);
        for (final (label, yaw) in const [
          ('front', 0.0),
          ('three-quarter', 0.7),
          ('back', 3.14159),
        ]) {
          await view(c, d, x, 40, w, h, '$who: $label', mid, 1.98, yaw);
          x += w + pad;
        }
      }
      x = pad;
      const y = 40.0 + h + 28;
      final sp = {for (final d in both) d: d.spec};
      for (final d in both) {
        final s = sp[d]!;
        await view(
          c,
          d,
          x,
          y,
          cw,
          ch,
          'head and chest',
          Vector3(0, s.chestY + 0.16, 0),
          0.62,
          0.4,
        );
        x += cw + pad;
      }
      final m = both.first, s = sp[m]!;
      await view(
        c,
        m,
        x,
        y,
        cw,
        ch,
        'left wrist',
        Vector3(s.shoulderX + 0.09, s.hipsY - 0.02, 0),
        0.4,
        1.2,
      );
      x += cw + pad;
      await view(
        c,
        m,
        x,
        y,
        cw,
        ch,
        'cuffs and shoes',
        Vector3(0, 0.16, 0.05),
        0.5,
        0.75,
        -0.38,
      );
      x += cw + pad;
      await view(
        c,
        both.last,
        x,
        y,
        cw,
        ch,
        'cuffs and shoes',
        Vector3(0, 0.16, 0.05),
        0.5,
        0.35,
        -0.38,
      );
      _text(c, '${outfit.label}: ${notes.join(', ')}', 0, 10, width, 17);
    });

    // How it moves: arms up and out, a deep crouch, a stride.
    await save('wear_${_look}_poses.png', 40.0 + h + 28, (c) async {
      final x1 = Vector3(1, 0, 0), z1 = Vector3(0, 0, 1);
      final poses = {
        'arms up': {'upperArmL': (z1, 150.0), 'upperArmR': (z1, -150.0)},
        'crouch, elbows bent': {
          'upperLegL': (x1, -80.0),
          'upperLegR': (x1, -80.0),
          'lowerLegL': (x1, 100.0),
          'lowerLegR': (x1, 100.0),
          'lowerArmL': (x1, -95.0),
          'lowerArmR': (x1, -95.0),
        },
        'stride, head turned': {
          'upperLegL': (x1, -35.0),
          'upperLegR': (x1, 28.0),
          'lowerLegR': (x1, 35.0),
          'head': (Vector3(0, 1, 0), 45.0),
          'spine': (Vector3(0, 1, 0), -15.0),
        },
      };
      var x = pad;
      for (final d in both) {
        for (final e in poses.entries) {
          await view(
            c,
            d,
            x,
            40,
            w,
            h,
            e.key,
            Vector3(0, d.spec.height * 0.58, 0),
            2.3,
            0.6,
            -0.05,
            e.value,
          );
          x += w + pad;
        }
      }
      _text(c, '${outfit.label}: moving', 0, 10, width, 17);
    });

    // The colourways: every piece in its next one.
    await save('wear_${_look}_colours.png', 40.0 + h + 28, (c) async {
      var x = pad;
      for (var i = 0; i < 6; i++) {
        final d = both[i % 2];
        final names = <String>[], colors = <String, int>{};
        for (final p in d.wear!.parts.values) {
          if (p.colorways.isEmpty) continue;
          final way = p.colorways[(i + 1) % p.colorways.length];
          colors.addAll(way.colors);
          if (p.slot == PartSlot.top) names.add(way.name);
        }
        final dressed = d.copyWith(colors: colors);
        await view(
          c,
          dressed,
          x,
          40,
          w,
          h,
          names.join(', '),
          Vector3(0, d.spec.height / 2, 0),
          1.98,
          i.isEven ? 0.35 : -0.35,
        );
        x += w + pad;
      }
      _text(c, '${outfit.label}: colourways', 0, 10, width, 17);
    });
  }, timeout: const Timeout(Duration(minutes: 20)));
}
