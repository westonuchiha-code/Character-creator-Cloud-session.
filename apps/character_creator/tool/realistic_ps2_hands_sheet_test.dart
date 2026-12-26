// The contact sheet of the non-anime creator's hand shapes: every shape
// numbered and named, from three sides, on each figure, drawn from the
// exported .glb read back with that shape shown as a game shows it (its
// node visible and on the figure's own skin). With FULL=true, each whole
// figure with that hand, at about a game's size, first.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_ps2_hands_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=SHAPES=open,fist,cup] [--dart-define=FULL=true]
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
const _shapes = String.fromEnvironment('SHAPES');
const _full = bool.fromEnvironment('FULL');
const _name = String.fromEnvironment('NAME', defaultValue: 'nonanime_hands');
const _hang = 8;
const _bg = 0xFF9A9CA2;

void _text(
  ui.Canvas c,
  String t,
  double x,
  double y,
  double w,
  double size, {
  bool left = false,
}) {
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
  tp.paint(c, ui.Offset(left ? x : x + (w - tp.width) / 2, y));
}

Iterable<Node> _all(Node n) sync* {
  yield n;
  for (final c in n.children) {
    yield* _all(c);
  }
}

// Shows [shape] on both hands, as a game does: its nodes visible and on
// the figure's own skin, every other shape hidden.
void _show(Node root, String shape) {
  final hands = [
    for (final n in _all(root))
      if (n.name.startsWith('mesh_hand_')) n,
  ];
  for (final side in const ['L', 'R']) {
    final own = hands.firstWhere((n) => n.name == 'mesh_hand_${side}_open');
    for (final n in hands) {
      if (!n.name.startsWith('mesh_hand_${side}_')) continue;
      final on = n.name == 'mesh_hand_${side}_$shape';
      n.visible = on;
      if (on && !identical(n, own)) {
        final from = _all(own).firstWhere((x) => x.skin != null).skin!;
        final m = _all(n).firstWhere((x) => x.skin != null);
        m.skin = Skin(
          joints: from.joints,
          inverseBind: from.inverseBind,
          jointIndices: m.skin!.jointIndices,
          weights: m.skin!.weights,
          mesh: m.mesh!,
        );
      }
    }
  }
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

  test('the hand shapes sheet', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final want = _shapes.isEmpty ? null : _shapes.split(',');
    final shapes = [
      for (final (i, h) in ps2HandShapes.indexed)
        if (want == null || want.contains(h.name)) (i + 1, h),
    ];

    for (final sex in RealisticSex.values) {
      final d = RealisticDesign.dressed(name: sex.label, sex: sex);
      final e = exportRealisticBody(d, picture: 512);
      final sp = e.body.spec;
      Future<Node> figure(String shape) async {
        final model = await loadGltfModel(e.glb, name: d.name);
        for (final (j, side) in const [
          ('upperArmL', 1.0),
          ('upperArmR', -1.0),
        ]) {
          _all(model.node)
              .firstWhere((n) => n.name == j)
              .rotation = Quaternion.axisAngle(
            Vector3(0, 0, 1),
            side * _hang * math.pi / 180,
          );
        }
        _show(model.node, shape);
        return model.node;
      }

      const w = 150, h = 190, fw = 130;
      const cols = 4;
      final cellW = (_full ? fw : 0) + 3 * w + 16.0, cellH = h + 46.0;
      final rows = (shapes.length / cols).ceil();
      final width = cols * cellW + 10, height = 40 + rows * cellH + 6;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, width, height),
          ui.Paint()..color = const ui.Color(_bg),
        );
      _text(
        canvas,
        'Character Creator (non-anime): the ${sex.label.toLowerCase()}\'s '
        'hand shapes (each: thumb side, back of the hand, from above)',
        0,
        8,
        width,
        18,
      );
      final hand = Vector3(sp.shoulderX + 0.105, sp.hipsY - 0.15, 0.01);
      for (final (n, (number, shape)) in shapes.indexed) {
        var x = 10 + (n % cols) * cellW;
        final y = 40 + (n ~/ cols) * cellH;
        final tris =
            (e.json['extras']! as Map)['pieces']['mesh_hand_L_${shape.name}'];
        _text(
          canvas,
          '$number  ${shape.label}'
          '${shape.tryOut
              ? '  (try-out)'
              : shape.optional
              ? '  (gesture)'
              : ''}  \u00b7 $tris tris',
          x,
          y,
          cellW,
          22,
          left: true,
        );
        if (_full) {
          final img = await _shot(
            r,
            await figure(shape.name),
            Vector3(0, sp.height / 2, 0),
            1.98,
            0.5,
            fw,
            h,
          );
          canvas.drawImage(img, ui.Offset(x, y + 34), ui.Paint());
          x += fw;
        }
        for (final (yaw, pitch) in const [
          (0.0, 0.0),
          (1.5708, 0.0),
          (0.8, -0.7),
        ]) {
          final img = await _shot(
            r,
            await figure(shape.name),
            hand,
            0.36,
            yaw,
            w,
            h,
            pitch: pitch,
          );
          canvas.drawImage(img, ui.Offset(x, y + 34), ui.Paint());
          x += w;
        }
      }
      final out = await rec.endRecording().toImage(
        width.round(),
        height.round(),
      );
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      final path = '$_out/${_name}_${sex.name}.png';
      File(path).writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('-> $path');
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
