// Sheets for the junkyard dog (package:monster_kit), drawn with engine3d's
// GPU renderer:
//   moves_<id>.png   a strip of frames of each move in MOVES (all of
//                    them if empty), from the front three-quarter; `ko`
//                    also from above
//   turn.png         at rest from four sides
//   frames/<id>/     with GIF=true: every move frame by frame (GIF_FPS a
//                    second), for making a moving picture of it
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/junk_dog_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=MOVES=idle,ko] [--dart-define=FRAMES=6]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/junk_dog');
const _moves = String.fromEnvironment('MOVES');
const _frames = int.fromEnvironment('FRAMES', defaultValue: 6);
const _gif = bool.fromEnvironment('GIF');

/// DESIGN=name: one of the ready-made ones instead of the start.
const _design = String.fromEnvironment('DESIGN');

/// PARTS=true: every option of every slot, and the ready-made ones, into
/// parts.png.
const _parts = bool.fromEnvironment('PARTS');

/// CHECK=true: every move at three moments from the front and from
/// behind, into `check_<n>.png`.
const _check = bool.fromEnvironment('CHECK');

/// Close looks: `move:seconds:joint` entries, comma separated; each is
/// drawn from two sides round that joint into close.png.
const _close = String.fromEnvironment('CLOSE');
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
    near: 0.05,
  )..position = from;
}

final _renderer = GpuRenderer();

Scene _scene(Monster m) =>
    Scene(
        sky: 0xFF8FB4D8,
        skyHorizon: 0xFFE9D9B8,
        ambient: 0xFFFFFFFF,
        fogColor: 0xFFE9D9B8,
        fogNear: 20,
        fogFar: 60,
      )
      ..root.add(
        Node(
          mesh: planeMesh(60, 60),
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
  double span = 2.5,
  Vector3? mid,
}) {
  final at = mid ?? Vector3(0, 0.72, 0.1);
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
  test('junkyard dog sheets', () async {
    await _fonts();
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    if (_parts) {
      const cw = 360.0, ch = 320.0, cols = 6;
      final t = junkDogType;
      final list = <(String, MonsterDesign)>[
        for (final slot in t.slots)
          for (final o in slot.options)
            (
              '${slot.label}: ${o.label}',
              MonsterKit.repair(
                t.start.copyWith(parts: {...t.start.parts, slot.id: o.id}),
              ),
            ),
        for (final d in t.presets) (d.name, MonsterKit.repair(d)),
      ];
      final rows = (list.length / cols).ceil();
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (final (i, (name, d)) in list.indexed) {
        final one = await instantiateMonster(buildMonsterModel(d));
        one.pose('battleIdle', 0);
        final img = await _shot(
          one,
          i.isEven ? 0.6 : math.pi - 0.9,
          cw,
          ch,
          span: 2.4,
        );
        final at = ui.Offset((i % cols) * cw, (i ~/ cols) * ch);
        canvas.drawImage(img, at, ui.Paint());
        _text(canvas, name, at.dx + 8, at.dy + 6, size: 13);
      }
      final img = await rec.endRecording().toImage(
        (cw * cols).round(),
        (ch * rows).round(),
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/parts.png').writeAsBytesSync(png!.buffer.asUint8List());
      return;
    }
    final model = buildMonsterModel(
      MonsterKit.repair(
        junkDogType.presets.firstWhere(
          (d) => d.name == _design,
          orElse: () => junkDogType.start,
        ),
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

    {
      const cw = 620.0, ch = 520.0;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (final (i, yaw) in [0.0, 0.72, math.pi / 2, math.pi - 0.6].indexed) {
        final img = await _shot(m, yaw, cw, ch);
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
      await save(rec, cw * 2, ch * 2, 'turn');
    }
    if (_close.isNotEmpty) {
      const cw = 640.0, ch = 560.0;
      final list = _close.split(',');
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (final (i, e) in list.indexed) {
        final [move, time, joint] = e.split(':');
        m.pose(move, double.parse(time));
        var at = Vector3.zero();
        m.root.visit(Matrix4.identity(), (n, world) {
          if (n.name == joint) at = world.getTranslation();
        });
        for (final (k, yaw) in [0.5, 2.2].indexed) {
          final side = at.x < 0 ? -yaw : yaw;
          final img = await _shot(
            m,
            side,
            cw,
            ch,
            span: 1.1,
            mid: at,
            up: 0.25,
          );
          canvas.drawImage(img, ui.Offset(k * cw, i * ch), ui.Paint());
        }
        _text(canvas, e, 10, i * ch + 8);
      }
      await save(rec, cw * 2, ch * list.length, 'close');
      return;
    }
    if (_check) {
      const cw = 300.0, ch = 250.0, rows = 7;
      final clips = [
        for (final c in model.clips)
          if (_moves.isEmpty || _moves.split(',').contains(c.id)) c,
      ];
      for (var page = 0; page * rows < clips.length; page++) {
        final rec = ui.PictureRecorder();
        final canvas = ui.Canvas(rec);
        final part = clips.skip(page * rows).take(rows).toList();
        for (final (r, c) in part.indexed) {
          for (var k = 0; k < 3; k++) {
            final t = c.duration * (k + 0.5) / 3;
            for (final (v, yaw) in [0.6, math.pi - 0.8].indexed) {
              m.pose(c.id, t);
              final img = await _shot(m, yaw, cw, ch, span: 2.8);
              canvas.drawImage(
                img,
                ui.Offset((v * 3 + k) * cw, r * ch),
                ui.Paint(),
              );
            }
          }
          _text(canvas, c.id, 8, r * ch + 6);
        }
        await save(
          rec,
          cw * 6,
          ch * part.length,
          'check${_design.isEmpty ? '' : '_${_design.replaceAll(' ', '')}'}_$page',
        );
      }
      return;
    }
    final want = _moves.isEmpty ? null : _moves.split(',');
    for (final c in model.clips) {
      if (want != null && !want.contains(c.id)) continue;
      if (_gif) {
        final dir = Directory('$_out/frames/${c.id}')
          ..createSync(recursive: true);
        final n = (c.duration * _gifFps).round();
        for (var i = 0; i < (c.loop ? n : n + 1); i++) {
          m.pose(c.id, i / _gifFps);
          final img = c.id == 'ko'
              ? await _shot(
                  m,
                  0.6,
                  560,
                  440,
                  up: 0.4,
                  span: 4.1,
                  mid: Vector3(0, 0.35, 0.35),
                )
              : c.id == 'knockback' || c.id == 'attackPounce'
              ? await _shot(
                  m,
                  0.95,
                  560,
                  440,
                  span: 3.0,
                  mid: Vector3(0, 0.75, c.id == 'knockback' ? -0.4 : 0.6),
                )
              : await _shot(
                  m,
                  c.id == 'attack' ? 0.95 : 0.6,
                  560,
                  440,
                  span: 2.3,
                );
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('${dir.path}/${'$i'.padLeft(3, '0')}.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        }
        continue;
      }
      const cw = 420.0, ch = 380.0;
      final views = c.id == 'ko' ? 2 : 1;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (var v = 0; v < views; v++) {
        for (var i = 0; i < _frames; i++) {
          // (A loop's frames stop short of its end, which is its start.)
          final t = c.duration * i / (c.loop ? _frames : _frames - 1);
          m.pose(c.id, t);
          final img = v == 0
              ? await _shot(m, 0.6, cw, ch, span: 2.8)
              : await _shot(
                  m,
                  0.3,
                  cw,
                  ch,
                  up: 0.9,
                  span: 4.6,
                  mid: Vector3(0, 0.2, 0),
                );
          canvas.drawImage(img, ui.Offset(i * cw, v * ch), ui.Paint());
          if (v == 0) {
            _text(canvas, '${t.toStringAsFixed(2)} s', i * cw + 10, ch - 26);
          }
        }
      }
      _text(canvas, c.label, 12, 10, size: 22);
      await save(rec, cw * _frames, ch * views, 'moves_${c.id}');
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
