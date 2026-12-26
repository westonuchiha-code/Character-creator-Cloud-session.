// Sheets for the junkyard snake (package:monster_kit), drawn with
// engine3d's GPU renderer:
//   turn.png         at rest from the front, three-quarter, side and top,
//                    and the head close to (DESIGN=name: that one)
//   designs.png      the ready-made ones
//   moves_<id>.png   with MOVES=ids: strips of frames, from the front
//                    three-quarter and from the side (`ko`: from above)
//   frames/<id>/     with GIF=true: those moves frame by frame
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/junk_snake_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=MOVES=walk,ko] [--dart-define=FRAMES=8]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/junk_snake');
const _moves = String.fromEnvironment('MOVES');
const _frames = int.fromEnvironment('FRAMES', defaultValue: 6);
const _gif = bool.fromEnvironment('GIF');

/// DESIGN=name: one of the ready-made ones instead of the start.
const _design = String.fromEnvironment('DESIGN');

const _gifFps = int.fromEnvironment('GIF_FPS', defaultValue: 15);

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Bold.otf',
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
    'C:/Windows/Fonts/arialbd.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

void _text(ui.Canvas c, String s, double x, double y, {double size = 14}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            fontFamily: 'Inter',
            fontSize: size,
            fontWeight: ui.FontWeight.w700,
          ),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF4F4F6)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1600));
  c.drawParagraph(p, ui.Offset(x, y));
}

Camera _look(Vector3 from, Vector3 to, double fov) {
  final d = to - from;
  return Camera(
    yaw: math.atan2(-d.x, -d.z),
    pitch: math.asin(d.y / d.length),
    fov: fov,
    near: 0.2,
  )..position = from;
}

final _renderer = GpuRenderer();

Scene _scene(Monster m) =>
    Scene(
        sky: 0xFF8FB4D8,
        skyHorizon: 0xFFE9D9B8,
        ambient: 0xFFFFFFFF,
        fogColor: 0xFFE9D9B8,
        fogNear: 80,
        fogFar: 260,
      )
      ..root.add(
        Node(
          mesh: planeMesh(240, 240),
          material: Surface(color: 0xFF8D8478, lit: false),
          layer: -1,
        ),
      )
      ..root.add(m.root);

Future<ui.Image> _shot(
  Monster m,
  double yaw,
  double w,
  double h, {
  double up = 0.12,
  double span = 17,
  Vector3? mid,
}) {
  final at = mid ?? Vector3(0, 3.0, -2.5);
  const fov = 30.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final from =
      at +
      Vector3(
        math.sin(yaw) * math.cos(up) * dist,
        math.sin(up) * dist,
        math.cos(yaw) * math.cos(up) * dist,
      );
  return _renderer.renderImage(
    _scene(m),
    _look(from, at, fov),
    RenderOptions.clean.copyWith(drawDistance: 400),
    width: w.round(),
    height: h.round(),
  );
}

void main() {
  test('junkyard snake sheets', () async {
    await _fonts();
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    final t = junkSnakeType;
    final model = buildMonsterModel(
      MonsterKit.repair(
        t.presets.firstWhere((d) => d.name == _design, orElse: () => t.start),
      ),
    );
    final m = await instantiateMonster(model);
    Future<void> save(
      ui.PictureRecorder rec,
      double w,
      double h,
      String name,
    ) async {
      final img = await rec.endRecording().toImage(w.round(), h.round());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }

    if (_moves.isEmpty) {
      const cw = 620.0, ch = 480.0;
      var rec = ui.PictureRecorder();
      var canvas = ui.Canvas(rec);
      final head = Vector3(0, 6.4, 1.8);
      for (final (i, (yaw, up, span, mid))
          in <(double, double, double, Vector3?)>[
            (0, 0.12, 13, null),
            (0.72, 0.2, 14, null),
            (math.pi / 2, 0.08, 20, null),
            (0.01, 1.45, 24, null),
            (0.5, 0.05, 6.5, head),
            (math.pi / 2, 0.1, 6.5, head),
          ].indexed) {
        final img = await _shot(m, yaw, cw, ch, up: up, span: span, mid: mid);
        canvas.drawImage(
          img,
          ui.Offset((i % 2) * cw, (i ~/ 2) * ch),
          ui.Paint(),
        );
      }
      _text(
        canvas,
        'At rest: ${model.triangles} triangles, '
        '${model.joints.length} joints',
        12,
        10,
      );
      await save(rec, cw * 2, ch * 3, 'turn');
      rec = ui.PictureRecorder();
      canvas = ui.Canvas(rec);
      for (final (i, d) in t.presets.indexed) {
        final one = await instantiateMonster(
          buildMonsterModel(MonsterKit.repair(d)),
        );
        for (final (k, yaw) in [0.55, math.pi - 0.7].indexed) {
          final img = await _shot(one, yaw, cw, ch, up: 0.2);
          canvas.drawImage(img, ui.Offset(i * cw, k * ch), ui.Paint());
        }
        _text(canvas, d.name, i * cw + 12, 10, size: 20);
      }
      await save(rec, cw * t.presets.length, ch * 2, 'designs');
      return;
    }
    final want = _moves.split(',');
    for (final c in model.clips) {
      if (!want.contains(c.id)) continue;
      final ko = c.id == 'ko';
      if (_gif) {
        final dir = Directory('$_out/frames/${c.id}')
          ..createSync(recursive: true);
        final n = (c.duration * _gifFps).round();
        for (var i = 0; i < (c.loop ? n : n + 1); i++) {
          m.pose(c.id, i / _gifFps);
          final img = await _shot(
            m,
            0.6,
            560,
            420,
            up: ko ? 0.32 : 0.2,
            span: ko ? 19 : 14.5,
            mid: ko ? Vector3(0.5, 1.8, -1.5) : Vector3(1.2, 2.9, -1),
          );
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('${dir.path}/${'$i'.padLeft(3, '0')}.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        }
        continue;
      }
      const cw = 420.0, ch = 340.0;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (var v = 0; v < 2; v++) {
        for (var i = 0; i < _frames; i++) {
          // (A loop's frames stop short of its end, which is its start.)
          final time = c.duration * i / (c.loop ? _frames : _frames - 1);
          m.pose(c.id, time);
          final img = v == 0
              ? await _shot(m, 0.6, cw, ch, span: 20, up: 0.2)
              : ko || c.id == 'walk' || c.id == 'attackTail'
              ? await _shot(m, 0.01, cw, ch, up: 1.4, span: 25)
              : await _shot(m, math.pi / 2, cw, ch, span: 21);
          canvas.drawImage(img, ui.Offset(i * cw, v * ch), ui.Paint());
          if (v == 0) {
            _text(canvas, '${time.toStringAsFixed(2)} s', i * cw + 10, ch - 26);
          }
        }
      }
      _text(canvas, c.label, 12, 10, size: 22);
      await save(rec, cw * _frames, ch * 2, 'moves_${c.id}');
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
