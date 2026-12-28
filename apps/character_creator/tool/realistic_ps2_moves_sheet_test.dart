// Pictures of moves on the low-poly (PS2 look) figures, read from the
// .glb files realistic_ps2_all_moves_test.dart writes, as a game plays
// them: each move at a time, from in front, from the side and from
// behind at an angle.
//
//   flutter test tool/realistic_ps2_moves_sheet_test.dart \
//     --enable-impeller --enable-flutter-gpu --dart-define=OUT=/dir \
//     --dart-define=MOVES=kneel@0.8,dogeza@5.2 [--dart-define=NAME=worst]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hands_shown.dart';

import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/ps2_moves');
const _moves = String.fromEnvironment('MOVES', defaultValue: 'idle@0');
const _name = String.fromEnvironment('NAME', defaultValue: 'moves');
const _sexes = String.fromEnvironment('SEX', defaultValue: 'female,male');

/// Close pictures: SPAN (centimetres seen, 200 the whole body), LIFT
/// (centimetres over the hips the middle is), TILE (a picture's size) and
/// VIEWS (degrees, 0 the front).
const _span = int.fromEnvironment('SPAN', defaultValue: 200);
const _lift = int.fromEnvironment('LIFT');
const _tile = int.fromEnvironment('TILE', defaultValue: 230);
const _views = String.fromEnvironment('VIEWS', defaultValue: '0,90,143');
const _bg = 0xFF55626A;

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

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('moves on the low-poly figures', () async {
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      await (FontLoader('Inter')
            ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
          .load();
    }
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    final want = [
      for (final m in _moves.split(','))
        (m.split('@').first, double.parse(m.split('@').last)),
    ];
    final tile = _tile.toDouble();
    const gap = 4.0, label = 20.0, across = 2;
    final views = [
      for (final v in _views.split(',')) double.parse(v) * math.pi / 180,
    ];
    for (final sex in _sexes.split(',')) {
      final glb = File('$_out/ps2_moves_$sex.glb').readAsBytesSync();
      final models = <String, GltfModel>{};
      final rows = (want.length / across).ceil();
      final cell = views.length * tile + 14;
      final w = (across * cell).round();
      final h = (rows * (tile + label + gap)).round();
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      for (final (i, (id, at)) in want.indexed) {
        final x0 = (i % across) * cell,
            y0 = (i ~/ across) * (tile + label + gap);
        _text(canvas, '$id  ${at}s', x0, y0 + 2, views.length * tile, 13);
        final hands = handsAt(glb, id, at);
        final model = models['$hands'] ??= await loadGltfModel(
          withHands(glb, hands),
        );
        model.animations[id]!.apply(at);
        // (Follow the body: a move may lie down or leave the ground.)
        final hips = _find(model.node, 'hips')!.position;
        for (final (v, yaw) in views.indexed) {
          final cam = Camera(yaw: yaw, pitch: -0.08, fov: 24, near: 0.05);
          const span = _span / 100;
          cam.position =
              Vector3(
                hips.x,
                math.max(0.55, hips.y * 0.95) + _lift / 100,
                hips.z,
              ) -
              cam.forward * (span / 2 / math.tan(12 * math.pi / 180));
          final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
            ..root.add(model.node);
          final img = await r.renderImage(
            scene,
            cam,
            RenderOptions.clean.copyWith(fog: false),
            width: tile.round() * 2,
            height: tile.round() * 2,
          );
          scene.root.children.remove(model.node);
          canvas.drawImageRect(
            img,
            ui.Rect.fromLTWH(0, 0, tile * 2, tile * 2),
            ui.Rect.fromLTWH(x0 + v * tile, y0 + label, tile, tile),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
        }
        r.clearCache();
      }
      final out = await rec.endRecording().toImage(w, h);
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/${_name}_$sex.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('-> $_out/${_name}_$sex.png');
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
