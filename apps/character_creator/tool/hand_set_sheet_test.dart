// Hand set sheet: every hand shape (HandShape) up close, from the front,
// at three-quarters and from the side (the palm's or the back's), on a
// Small, a Large and a Mini figure. `clasped` is shown as both hands met.
// Drawn from the built model (the stage's hands), or read back from the
// exported .glb with FROM=glb, each shape shown as a game shows it.
//
//   cd apps/character_creator && flutter test tool/hand_set_sheet_test.dart --enable-impeller --enable-flutter-gpu --dart-define=OUT=/some/dir
//
// Options (all --dart-define=...):
//   OUT=dir               where the sheets go: hands_<base>.png (_glb)
//   CAST=Juno,Kei,Bo      base characters (the default)
//   SHAPES=grip,pinch     only these shapes (the file is hands_<base>_<them>)
//   FROM=glb              the hands read back from the exported .glb
//   LOOK=ps1              FacetLook name
//   CELL=220              a picture's size on the sheet
//   HELD=true             a bar in the grip, a thin stick in the pinch
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _cast = String.fromEnvironment('CAST', defaultValue: 'Juno,Kei,Bo');
const _look = String.fromEnvironment('LOOK', defaultValue: 'ps1');
const _cell = int.fromEnvironment('CELL', defaultValue: 220);
const _glb = String.fromEnvironment('FROM') == 'glb';
const _shapes = String.fromEnvironment('SHAPES');
const _held = bool.fromEnvironment('HELD');

const _gap = 4, _head = 30, _side = 110;
const _bg = 0xFF3A3F47;

void _text(ui.Canvas c, String s, double x, double y, double size) =>
    (TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: size,
          color: const Color(0xFFF2F2F4),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout()).paint(c, ui.Offset(x, y));

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

Camera _aim(Vector3 target, double span, double yaw, double pitch) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  cam.position = target - cam.forward * dist;
  return cam;
}

/// A round bar [r] thick and [long] long at [at], along [way].
Node _bar(Vector3 at, Vector3 way, double r, double long, int color) {
  final b = MeshBuilder();
  const n = 10;
  final u = way.cross(Vector3(1, 0, 0)).normalized();
  final v = way.cross(u).normalized();
  final ends = [
    for (final t in const [-0.5, 0.5])
      [
        for (var i = 0; i < n; i++)
          () {
            final a = 2 * math.pi * i / n;
            final o = u * math.cos(a) + v * math.sin(a);
            final p = at + way * (long * t) + o * r;
            return b.vertex(p.x, p.y, p.z, o.x, o.y, o.z, 0, 0);
          }(),
      ],
  ];
  for (var i = 0; i < n; i++) {
    final k = (i + 1) % n;
    b
      ..triangle(ends[0][i], ends[0][k], ends[1][i])
      ..triangle(ends[1][i], ends[0][k], ends[1][k]);
  }
  for (var i = 1; i + 1 < n; i++) {
    b
      ..triangle(ends[0][0], ends[0][i], ends[0][i + 1])
      ..triangle(ends[1][0], ends[1][i + 1], ends[1][i]);
  }
  return Node(
    mesh: b.build(),
    material: Surface(color: color, doubleSided: true),
    sortGroup: facetSortGroup,
  );
}

/// What of [fm] goes all with [joint].
Mesh? _only(FacetMesh fm, int joint) {
  final m = fm.mesh;
  bool on(int v) {
    var w = 0.0;
    for (var k = 0; k < 4; k++) {
      if (fm.joints[v * 4 + k] == joint) w += fm.weights[v * 4 + k];
    }
    return w > 0.45;
  }

  final keep = [
    for (var t = 0; t < m.triangleCount; t++)
      if ([0, 1, 2].every((c) => on(m.indices[t * 3 + c]))) t,
  ];
  return keep.isEmpty ? null : keepFacetTriangles(fm, keep).mesh;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await GpuRenderer.prepare();
    final l = FontLoader('Inter');
    for (final path in const [
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
      'C:/Windows/Fonts/segoeui.ttf',
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
    await l.load();
  });

  test('hand set sheet', () async {
    final look = FacetLook.named(_look);
    const views = ['front', '3/4', 'back of the hand', 'palm'];
    final r = GpuRenderer();
    for (final who in _cast.split(',')) {
      final d = facetBaseDesigns.firstWhere((d) => d.name == who);
      final spec = d.toSpec();
      // Two shapes a row, each with its four views.
      final shapes = [
        for (final h in facetHandShapes)
          if (_shapes.isEmpty || _shapes.split(',').contains(h.name)) h,
      ];
      final rows = (shapes.length / 2).ceil();
      final across = math.min(2, shapes.length);
      final block = _side + views.length * (_cell + _gap);
      final width = block * across, height = _head + rows * (_cell + _gap);
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, width + 0.0, height + 0.0),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      for (var c = 0; c < across; c++) {
        for (final (i, v) in views.indexed) {
          _text(canvas, v, c * block + _side + i * (_cell + _gap) + 4, 8, 13);
        }
      }
      final at = facetBindJoints(spec);
      // (Only the hands are drawn: nothing in front of the palm.)
      final model = FacetModel.build(spec, look);
      final figure = await instantiateFacet(model);
      // The fore arm (its sleeve too), for the hand to be on.
      final fore = {
        for (final (side, joint) in const [('L', 6), ('R', 9)])
          side: [
            for (final e in model.parts.entries)
              if (_only(e.value, joint) case final m?)
                (
                  m,
                  figure.root.children
                      .firstWhere((n) => n.name == 'skin:${e.key}')
                      .material,
                ),
          ],
      };
      final loaded = _glb
          ? await loadGltfModel(exportFacetGlb(model), name: who)
          : null;
      final skin0 = loaded == null
          ? null
          : _find(
              loaded.node,
              'mesh_body',
            )!.children.firstWhere((c) => c.mesh != null).skin!;
      for (final (n, shape) in shapes.indexed) {
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90);
        final both = shape == HandShape.clasped;
        for (final side in const ['L', 'R']) {
          final Node hand;
          if (loaded != null) {
            final node = _find(loaded.node, 'mesh_hand_${side}_${shape.name}')!
              ..visible = true;
            hand = node.children.firstWhere((n) => n.mesh != null);
            hand.skin!.joints.setAll(0, skin0!.joints);
            hand.skin!.inverseBind.setAll(0, skin0.inverseBind);
            updateSkins(loaded.node);
          } else {
            figure.setHandShape(side, shape);
            updateSkins(figure.root);
            hand = figure.root.children.firstWhere(
              (n) => n.name == 'skin:hand${side}_${shape.name}',
            );
          }
          final s = side == 'L' ? 1.0 : -1.0;
          final wrist = at['hand$side']!;
          // The two hands beside each other, a hand's width apart, or met.
          final apart = both ? palmPlane(spec.handW) : spec.handW * 0.95;
          final holder = Node(
            position: Vector3(s * apart - wrist.x, -wrist.y, 0),
          );
          for (final (mesh, material) in [
            (hand.mesh!, hand.material),
            ...fore[side]!,
          ]) {
            holder.add(
              Node(mesh: mesh, material: material, sortGroup: facetSortGroup),
            );
          }
          if (_held && shape == HandShape.grip) {
            holder.add(
              _bar(
                fistGrip(spec, s),
                Vector3(0, -math.sin(swordSeat), math.cos(swordSeat)),
                gripBar(spec.handW),
                spec.handW * 2,
                0xFF2E8BC0,
              ),
            );
          }
          if (_held && shape == HandShape.pinch) {
            final h = pinchHold(spec, s);
            final way = h.up.cross(Vector3(0, 0, 1)).normalized();
            final out = (way * -s + Vector3(0, 0, 1.4)).normalized();
            holder.add(
              _bar(h.at + out * 0.02, out, pinchGap / 2, 0.085, 0xFFF2F0E6),
            );
          }
          scene.root.add(holder);
        }
        final row = n ~/ 2, x0 = (n % 2) * block;
        final y = _head + row * (_cell + _gap);
        _text(
          canvas,
          shape.optional ? '${shape.name}\n(optional)' : shape.name,
          x0 + 6.0,
          y + 8.0,
          14,
        );
        final o = look.render.copyWith(fog: false);
        for (final (i, v) in views.indexed) {
          final (yaw, pitch) = switch (v) {
            '3/4' => (0.75, -0.35),
            'back of the hand' => (math.pi / 2, -0.12),
            'palm' => (-math.pi / 2, -0.12),
            _ => (0.0, -0.12),
          };
          // (from the sides: one hand alone, the left)
          final single = i >= 2 && !both;
          scene.root.children.last.visible = !single;
          final target = Vector3(
            single ? spec.handW * 0.95 : 0,
            -spec.handLen * 0.42,
            0.01,
          );
          final img = await r.renderImage(
            scene,
            _aim(target, spec.handW * (single ? 2.3 : 3.5), yaw, pitch),
            o,
            width: _cell,
            height: _cell,
          );
          canvas.drawImage(
            img,
            ui.Offset(x0 + _side + i * (_cell + _gap) + 0.0, y + 0.0),
            ui.Paint(),
          );
        }
      }
      final pic = rec.endRecording();
      final img = await pic.toImage(width, height);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      final file =
          File(
              '$_out/hands_$who${_shapes.isEmpty ? '' : '_${_shapes.replaceAll(',', '_')}'}'
              '${_glb ? '_glb' : ''}.png',
            )
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print(file.path);
      figure.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
