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

/// Large, from six sides (thumb, back, palm, little finger, above, below).
const _close = bool.fromEnvironment('CLOSE');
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

// A stand-in for what a hand holds, sized as the real thing is for this
// hand: a round bar of radius [r] from [from] to [to] along the +Z of
// [on] (an attach point of the file), or along [along] from [at] in its
// frame.
void _bar(
  Node root,
  String on,
  double r,
  double from,
  double to,
  int colour, {
  Vector3? at,
  Quaternion? turn,
}) {
  final parent = _all(root).firstWhere((n) => n.name == on);
  final lie = Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2);
  parent.add(
    Node(
      name: 'held',
      position: at,
      rotation: (turn ?? Quaternion.identity()) * lie,
      children: [
        Node(
          mesh: cylinderMesh(r, to - from, segments: 10),
          material: Surface(color: colour, doubleSided: true),
          position: Vector3(0, from, 0),
        ),
      ],
    ),
  );
}

// What each holding shape is shown holding (and so measured with), for a
// hand [handW] wide; gear is scaled by [gear] (`gearScale`).
const _held = {
  'fist': 'a sword grip, 1.65 cm radius as it comes (x gearScale)',
  'grip': 'a wheel rim or handlebar: the grip bar, 0.152 x the hand\'s width',
  'cup': 'a vape pen, 1.2 cm radius, lying along the C',
  'smoke': 'a cigarette, 0.4 cm radius, between the two fingers',
};

void _hold(Node root, String shape, FacetSpec sp, Ps2Model low) {
  final gear = weaponScale(sp);
  final straight = Quaternion.axisAngle(Vector3(1, 0, 0), -swordSeat);
  switch (shape) {
    case 'fist':
      _bar(root, 'grip_L', 0.0165 * gear, -0.07, 0.07, 0xFF4A3524);
      _bar(root, 'grip_L', 0.007 * gear, 0.07, 0.42, 0xFFC9CED6);
    case 'grip':
      _bar(root, 'grip_L', gripBar(sp.handW), -0.2, 0.2, 0xFF30343A);
    case 'cup':
      _bar(
        root,
        'grip_L',
        0.0123 * gear,
        -0.07,
        0.07,
        0xFF7A3FB0,
        turn: straight,
      );
    case 'smoke':
      // Between the first two fingers, across them (the hand's frame:
      // along the hand is the joint's -Y, out of its back the joint's X).
      final len = low.f.handLen * (low.f.female ? 1.3 : 1.12);
      final k = low.f.handW / 0.09 * (low.f.female ? 1.62 : 1.34);
      _bar(
        root,
        'hand_L',
        0.004,
        -0.03,
        0.05,
        0xFFF2F0EA,
        at: Vector3(-0.004 * k, -0.7 * len, 0.5 * 0.046 * k),
        turn: Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2),
      );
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
  double clip = 0,
}) async {
  const fov = 22.0;
  final cam = Camera(
    yaw: yaw,
    pitch: pitch,
    fov: fov,
    // ([clip]: nothing nearer than this in front of the target is drawn.)
    near: clip == 0
        ? 0.02
        : span / 2 / math.tan(fov / 2 * math.pi / 180) - clip,
  );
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

      const w = _close ? 260 : 150, h = _close ? 260 : 190, fw = 130;
      final low = e.body.ps2!;
      const cols = _close ? 1 : 3;
      final cellW = (_full ? fw : 0) + (_close ? 7 : 4) * w + 16.0,
          cellH = h + 46.0;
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
        'hand shapes (each: thumb side, back of the hand, from above; '
        'holding hands: with a stand-in of what they hold)',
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
              ? '  (extra)'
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
          if (_close) ...[(-1.5708, 0.0), (3.1416, 0.0)],
          (0.8, -0.7),
          if (_close) (0.5, 1.2),
        ]) {
          final img = await _shot(
            r,
            await figure(shape.name),
            hand,
            _close ? 0.24 : 0.36,
            yaw,
            w,
            h,
            pitch: pitch,
            clip: _close && yaw < 0 ? 0.1 : 0,
          );
          canvas.drawImage(img, ui.Offset(x, y + 34), ui.Paint());
          x += w;
        }
        // Holding its thing (a stand-in of the real thing's size).
        if (_held.containsKey(shape.name)) {
          final node = await figure(shape.name);
          _hold(node, shape.name, sp, low);
          final img = await _shot(r, node, hand, 0.5, 0.55, w, h, pitch: -0.35);
          canvas.drawImage(img, ui.Offset(x, y + 34), ui.Paint());
          _text(canvas, 'holding', x, y + 34 + h - 16, w.toDouble(), 11);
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
