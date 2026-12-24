// Review sheets of the realistic base (master list 10n, a test): the
// bare head, neck and shoulders, drawn from its exported .glb read back,
// on the graphics card.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_base_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=REF=/path/to/a/style/reference.jpg]
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:character_kit/src/facet/realistic/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixel_kit/pixel_kit.dart' as px;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/realistic');
const _ref = String.fromEnvironment('REF');
const _only = String.fromEnvironment(
  'SHEETS',
  defaultValue: 'views,close,game,gif',
);
const _fine = int.fromEnvironment('FINE', defaultValue: 2);
const _bg = 0xFF2F3A3C;

void _text(ui.Canvas c, String t, double x, double y, double w, double size) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: const Color(0xFFFFFFFF),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

Node? _find(Node n, String name, {bool mesh = false}) {
  if (n.name == name && (!mesh || n.mesh != null)) return n;
  for (final c in n.children) {
    final f = _find(c, name, mesh: mesh);
    if (f != null) return f;
  }
  return null;
}

/// A picture of [node]: the camera looks at [target] from [yaw] round,
/// [span] metres of the scene up the picture.
Future<ui.Image> _shot(
  GpuRenderer r,
  Node node,
  FacetLook look,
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
    look.render.copyWith(fog: false),
    width: w,
    height: h,
  );
  scene.root.children.remove(node);
  r.clearCache();
  return img;
}

class _Sheet {
  _Sheet(this.width, this.height, String title) {
    canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(canvas, title, 0, 12, width.toDouble(), 22);
  }
  final int width, height;
  final rec = ui.PictureRecorder();
  late final ui.Canvas canvas;

  void put(
    ui.Image img,
    double x,
    double y,
    String label, {
    double? w,
    bool sharp = false,
  }) {
    final dw = w ?? img.width.toDouble();
    final dh = dw * img.height / img.width;
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      ui.Rect.fromLTWH(x, y, dw, dh),
      ui.Paint()
        ..filterQuality = sharp
            ? ui.FilterQuality.none
            : ui.FilterQuality.medium,
    );
    _text(canvas, label, x, y + dh + 3, dw, 15);
  }

  Future<void> save(String name) async {
    final out = await rec.endRecording().toImage(width, height);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print('-> $_out/$name.png');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('realistic base sheets', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    const spec = RealisticHeadSpec();

    // The exports (a clean shave, and with stubble): written to files,
    // and every picture drawn from those files read back.
    final export = exportRealisticBase(spec: spec, fine: _fine);
    Directory(_out).createSync(recursive: true);
    File('$_out/realistic_base.glb').writeAsBytesSync(export.glb);
    File('$_out/realistic_base_stubble.glb').writeAsBytesSync(
      exportRealisticBase(spec: spec, fine: _fine, stubble: 0.7).glb,
    );
    final total = export.triangles.values.fold(0, (a, b) => a + b);
    // ignore: avoid_print
    print(
      'realistic_base.glb: ${export.glb.length} bytes, $total triangles '
      '${export.triangles}',
    );

    /// An export read back.
    Future<Node> base({
      bool stubble = false,
      double turn = 0,
      double nod = 0,
    }) async {
      final bytes = File('$_out/realistic_base${stubble ? '_stubble' : ''}.glb')
          .readAsBytesSync();
      final model = await loadGltfModel(bytes, name: 'realistic');
      // The rig: the same joint names as every character's skeleton.
      for (final j in const ['chest', 'neck', 'head']) {
        expect(_find(model.node, j), isNotNull, reason: j);
      }
      for (final m in export.triangles.keys) {
        expect(_find(model.node, m, mesh: true), isNotNull, reason: m);
      }
      if (turn != 0 || nod != 0) {
        _find(model.node, 'head')!.rotation =
            Quaternion.axisAngle(Vector3(0, 1, 0), turn * 0.6) *
            Quaternion.axisAngle(Vector3(1, 0, 0), nod * 0.6);
        _find(model.node, 'neck')!.rotation =
            Quaternion.axisAngle(Vector3(0, 1, 0), turn * 0.4) *
            Quaternion.axisAngle(Vector3(1, 0, 0), nod * 0.4);
      }
      return model.node;
    }

    Future<ui.Image?> ref(String path) async {
      if (path.isEmpty || !File(path).existsSync()) return null;
      final codec = await ui.instantiateImageCodec(
        File(path).readAsBytesSync(),
      );
      return (await codec.getNextFrame()).image;
    }

    // The whole bust's middle, and the face's.
    final mid = Vector3(0, spec.chinY + 0.045, 0);
    final face = Vector3(0, spec.chinY + 0.105, 0.02);
    final which = _only.split(',').toSet();
    const clean = FacetLook.clean, ps1 = FacetLook.ps1;
    const views = [
      ('front', 0.0),
      ('three-quarter', 0.62),
      ('side', 1.5708),
      ('back', 3.14159),
    ];

    if (which.contains('views')) {
      const w = 400, h = 430;
      final s = _Sheet(
        12 + 4 * (w + 12),
        50 + 2 * (h + 34),
        'Realistic base (bare head, neck, shoulders): drawn from its '
        'exported .glb ($total triangles)',
      );
      for (final (ri, look) in [clean, ps1].indexed) {
        for (final (ci, (label, yaw)) in views.indexed) {
          final img = await _shot(r, await base(), look, mid, 0.46, yaw, w, h);
          s.put(
            img,
            12.0 + ci * (w + 12),
            50.0 + ri * (h + 34),
            '${look.label}: $label',
          );
        }
      }
      await s.save('base_1_views');
    }

    if (which.contains('close')) {
      const w = 470, h = 600;
      final s = _Sheet(
        12 + 4 * (w + 12),
        50 + h + 34,
        'Realistic base, close up (from the exported .glb)',
      );
      final shots = [
        ('front', await base(), 0.0),
        ('three-quarter', await base(), 0.6),
        ('the other way', await base(), -0.9),
        ('with stubble', await base(stubble: true), 0.35),
      ];
      for (final (i, (label, node, yaw)) in shots.indexed) {
        final img = await _shot(r, node, clean, face, 0.3, yaw, w, h);
        s.put(img, 12.0 + i * (w + 12), 50, label);
      }
      await s.save('base_2_close');
    }

    if (which.contains('game')) {
      // Beside the references: a cutscene close-up like theirs, then the
      // head at the sizes a game shows it, each as drawn (1:1) and
      // enlarged.
      final a = await ref(_ref);
      const cw = 420, ch = 384;
      final s = _Sheet(
        12 + 3 * (cw + 12),
        50 + ch + 34 + 300 + 34,
        'Realistic base at game sizes, beside the style aimed at '
        '(from the exported .glb)',
      );
      final bust = Vector3(0, spec.chinY + 0.035, 0.0);
      final ours = await _shot(
        r,
        await base(),
        clean,
        bust,
        0.46,
        0.45,
        cw,
        ch,
      );
      final other = await _shot(
        r,
        await base(stubble: true),
        clean,
        bust,
        0.46,
        -0.5,
        cw,
        ch,
      );
      s.put(ours, 12, 50, 'ours');
      if (a != null) {
        s.put(
          a,
          24.0 + cw,
          50,
          'the style aimed at (comparison only)',
          w: cw.toDouble(),
        );
      }
      s.put(other, 36.0 + 2 * cw, 50, 'ours, with stubble');
      const sizes = [
        (30, 'far (30 px)'),
        (60, 'near (60 px)'),
        (120, 'close (120 px)'),
      ];
      const big = 240.0;
      for (final (ci, (hpx, label)) in sizes.indexed) {
        // (The head is about 2/3 of the tile's height.)
        final th = (hpx / 0.6).round(), tw = (th * 0.8).round();
        final img = await _shot(r, await base(), clean, mid, 0.4, 0.35, tw, th);
        final x = 12.0 + ci * (240 + 150 + 24);
        final y = 50.0 + ch + 34;
        s.put(img, x, y, label, w: big, sharp: true);
        s.put(img, x + big + 8, y, '1:1');
      }
      await s.save('base_3_game_size');
    }

    if (which.contains('gif')) {
      // The base working, as a GIF (pixel_kit's): a turn-table, then the
      // head turned and nodded by its joints.
      const w = 260, h = 280;
      final model = await base();
      final headJ = _find(model, 'head')!, neckJ = _find(model, 'neck')!;
      final sprite = px.Sprite.blank(w, h);
      sprite.frames.clear();
      Future<void> frame(String label, double yaw, {int ms = 90}) async {
        final img = await _shot(r, model, clean, mid, 0.46, yaw, w, h);
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec)..drawImage(img, ui.Offset.zero, ui.Paint());
        _text(c, label, 0, h - 22.0, w.toDouble(), 14);
        final out = await rec.endRecording().toImage(w, h);
        final bytes = (await out.toByteData())!.buffer.asUint8List();
        final cel = Uint32List(w * h);
        for (var i = 0; i < cel.length; i++) {
          // (Five bits a channel: few enough colours to choose 255 from.)
          cel[i] = px.argb(
            255,
            bytes[i * 4] & 0xF8,
            bytes[i * 4 + 1] & 0xF8,
            bytes[i * 4 + 2] & 0xF8,
          );
        }
        final pal = px.medianCut(cel, 255);
        final near = <int, int>{};
        for (var i = 0; i < cel.length; i++) {
          cel[i] = near.putIfAbsent(cel[i], () {
            var best = pal.first, bd = 1 << 62;
            for (final p in pal) {
              final d = px.colorDistance(cel[i], p);
              if (d < bd) {
                bd = d;
                best = p;
              }
            }
            return best | 0xFF000000;
          });
        }
        sprite.frames.add(px.Frame([cel], durationMs: ms));
        img.dispose();
      }

      void pose(double turn, double nod) {
        headJ.rotation =
            Quaternion.axisAngle(Vector3(0, 1, 0), turn * 0.6) *
            Quaternion.axisAngle(Vector3(1, 0, 0), nod * 0.6);
        neckJ.rotation =
            Quaternion.axisAngle(Vector3(0, 1, 0), turn * 0.4) *
            Quaternion.axisAngle(Vector3(1, 0, 0), nod * 0.4);
      }

      for (var i = 0; i < 32; i++) {
        await frame('turn-table', i * 2 * math.pi / 32);
      }
      for (var i = 0; i < 24; i++) {
        pose(0.9 * math.sin(i * 2 * math.pi / 24), 0);
        await frame('joints: turning', 0.25);
      }
      for (var i = 0; i < 20; i++) {
        pose(0, 0.12 - 0.34 * math.sin(i * 2 * math.pi / 20));
        await frame('joints: nodding', 0.6);
      }
      pose(0, 0);
      File('$_out/realistic_base_working.gif')
          .writeAsBytesSync(px.spriteToGif(sprite));
      // ignore: avoid_print
      print('-> $_out/realistic_base_working.gif');
    }
  });
}
