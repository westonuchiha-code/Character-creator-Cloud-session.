// The review sheets of the ready-made people (character_kit's
// `castPeople`), drawn from their exported .glb read back: each from the
// front, from the back and their face close to, all at one scale, three
// people to a picture.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/cast_people_sheet_test.dart --dart-define=OUT=<dir> \
//     [--dart-define=OF=ada,ben]        only these
//     [--dart-define=DESIGNS=<file>]    designs of a JSON list instead
//     [--dart-define=GRID=8]            small, front only, 8 to a row
//     [--dart-define=GRID_YAW=90]       from that side instead of the front
//     [--dart-define=GRID_FACE=true]    their faces, not their figures
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'hands_shown.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/cast_people');
const _of = String.fromEnvironment('OF');
const _designs = String.fromEnvironment('DESIGNS');
const _grid = int.fromEnvironment('GRID');
const _gridYaw = int.fromEnvironment('GRID_YAW');
const _gridFace = bool.fromEnvironment('GRID_FACE');
const _sheet = String.fromEnvironment('SHEET', defaultValue: 'people');
const _bg = 0xFF9A9CA2;
const _move = 'standEasy', _at = 0.5;

void _text(ui.Canvas c, String t, ui.Rect r, double size) {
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
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(minWidth: r.width, maxWidth: r.width);
  tp.paint(c, r.topLeft);
}

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    if (_find(c, name) case final found?) return found;
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the people', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);

    final only = _of.isEmpty ? null : _of.split(',').toSet();
    final people = _designs.isNotEmpty
        ? [
            for (final j
                in jsonDecode(File(_designs).readAsStringSync()) as List)
              RealisticDesign.fromJson((j as Map).cast<String, Object?>()),
          ]
        : [
            for (final e in castPeople.entries)
              if (only == null || only.contains(e.key)) e.value(),
          ];
    expect(people, isNotEmpty);

    // One view: what is [span] metres tall round [target].
    Future<ui.Image> shot(
      Node node,
      Vector3 target,
      double span,
      double yaw,
      int w,
      int h,
      double fov,
    ) async {
      final cam = Camera(yaw: yaw, pitch: -0.03, fov: fov, near: 0.05);
      cam.position =
          target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
      final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(node);
      final img = await r.renderImage(
        scene,
        cam,
        RenderOptions.clean.copyWith(fog: false),
        width: w,
        height: h,
      );
      scene.root.children.remove(node);
      return img;
    }

    // Everybody at one scale: 2.16 m from under the feet to over a tall
    // hat; a face 0.5 m of it.
    const tall = 2.16, face = 0.5;
    const small = _grid > 0;
    final per = small ? people.length : 3;
    for (var from = 0; from < people.length; from += per) {
      final some = people.skip(from).take(per).toList();
      const fw = small ? (_gridFace ? 300 : 230) : 520;
      const fh = small ? (_gridFace ? 330 : 460) : 1000;
      const label = small ? 46 : 60;
      const wide = small ? fw * _grid : fw * 2 + 860;
      final rows = small ? (some.length / _grid).ceil() : some.length;
      final height = rows * (fh + label);
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, wide.toDouble(), height.toDouble()),
          ui.Paint()..color = const ui.Color(_bg),
        );
      for (final (i, d) in some.indexed) {
        final glb = realisticGlbJob((d.toJson(), [_move], false, 1024));
        final model = await loadGltfModel(
          withHands(glb, handsAt(glb, _move, _at)),
        );
        model.animations[_move]!.apply(_at);
        final hips = _find(model.node, 'hips')!.position;
        final mid = Vector3(hips.x, tall / 2 - 0.06, hips.z);
        final s = d.spec;
        final head = Vector3(
          hips.x,
          (s.neckY + s.height) / 2 + 0.01,
          hips.z + s.headZ,
        );
        final x = small ? (i % _grid) * fw : 0;
        final y = (small ? i ~/ _grid : i) * (fh + label);
        final views = small
            ? [
                if (_gridFace)
                  (head, 0.36, _gridYaw * math.pi / 180, fw, 14.0)
                else
                  (mid, tall, _gridYaw * math.pi / 180, fw, 9.0),
              ]
            : [
                (mid, tall, 0.0, fw, 9.0),
                (mid, tall, math.pi, fw, 9.0),
                (head + Vector3(0, 0.03, 0), face, 0.35, 860, 14.0),
              ];
        var at = x.toDouble();
        for (final (target, span, yaw, w, fov) in views) {
          final img = await shot(model.node, target, span, yaw, w, fh, fov);
          canvas.drawImage(img, ui.Offset(at, y.toDouble()), ui.Paint());
          at += w;
        }
        r.clearCache();
        _text(
          canvas,
          d.name,
          ui.Rect.fromLTWH(
            x.toDouble(),
            y + fh + 4.0,
            (small ? fw : wide).toDouble(),
            label.toDouble(),
          ),
          small ? 15 : 40,
        );
      }
      final out = await rec.endRecording().toImage(wide, height);
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      final n = people.length > per ? '_${from ~/ per + 1}' : '';
      File('$_out/$_sheet$n.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
