// Review sheet of the balls at the wrists (EXPORTS.md, Wrist balls): each
// base with its wrists bent hard, close on the left wrist, on the
// Creator's stage beside the character's own .glb read back as a game
// reads it, and the .glb with the ball hidden (the kink it fills).
// One sheet: a row a base; stage | export | export without the ball.
//
//   flutter test tool/wrist_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');

const _bg = 0xFF3A3F47;
const _tile = 180, _gap = 4, _top = 60, _left = 120;

void _text(
  ui.Canvas c,
  String t,
  double x,
  double y,
  double w,
  double size, {
  int color = 0xFFFFFFFF,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: Color(color),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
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

/// The wrists bent hard (the fore arm raised, the hand bent back).
final _pose = {
  'upperArmL': Quaternion.axisAngle(Vector3(0, 0, 1), 1.1),
  'lowerArmL': Quaternion.axisAngle(Vector3(1, 0, 0), -1.3),
  'handL': Quaternion.axisAngle(Vector3(0, 0, 1), 1.2),
  'upperArmR': Quaternion.axisAngle(Vector3(0, 0, 1), -0.7),
  'lowerArmR': Quaternion.axisAngle(Vector3(0, 1, 0), 1.0),
  'handR': Quaternion.axisAngle(Vector3(1, 0, 0), -1.1),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('wrist balls: stage | export | export without', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    await GpuRenderer.prepare();
    final bases = [
      for (final d in facetBaseDesigns) (d.body, d),
      (
        'bo, extreme short',
        boDesign.copyWith(
          proportions: const Proportions(
            height: Proportions.min,
            head: Proportions.max,
            legs: Proportions.min,
            build: Proportions.max,
          ),
        ),
      ),
      ('kei, track jacket', wardrobeOutfit('crew_track')!.on(keiDesign)),
    ];
    Directory(_out).createSync(recursive: true);
    final r = GpuRenderer();
    const cols = ['stage', 'export', 'export, no ball'];
    final w = _left + cols.length * (_tile + _gap) + _gap;
    final ht = _top + bases.length * (_tile + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(
      canvas,
      'Wrist balls: wrists bent hard, close on the left wrist',
      0,
      8,
      w.toDouble(),
      18,
    );
    for (final (k, t) in cols.indexed) {
      _text(
        canvas,
        t,
        (_left + k * (_tile + _gap)).toDouble(),
        38,
        _tile.toDouble(),
        13,
        color: k == 0 ? 0xFF9FB4C8 : 0xFFE0B070,
      );
    }
    for (final (row, (id, d)) in bases.indexed) {
      final model = FacetModel.build(d.toSpec());
      final glb = exportFacetGlb(model, faces: false);
      final c = await instantiateFacet(model);
      final loaded = await loadGltfModel(glb, name: 'a');
      final bare = await loadGltfModel(glb, name: 'b');
      for (final e in _pose.entries) {
        c.joints[e.key]!.rotation = e.value;
        _find(loaded.node, e.key)!.rotation = e.value;
        _find(bare.node, e.key)!.rotation = e.value;
      }
      for (final s in const ['L', 'R']) {
        _find(bare.node, 'mesh_wrist_$s')?.visible = false;
      }
      updateSkins(c.root);
      // Where the left wrist is.
      Vector3? wrist;
      c.root.visit(Matrix4.identity(), (n, m) {
        if (n.name == 'handL') wrist = m.getTranslation();
      });
      final hh = d.toSpec().head.height;
      const fov = 24.0;
      final cam = Camera(yaw: 0.9, pitch: -0.15, fov: fov);
      final span = hh * 1.1;
      cam.position =
          wrist! - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
      final y = (_top + row * (_tile + _gap)).toDouble();
      _text(canvas, id, 0, y + _tile / 2 - 8, _left - 4.0, 13);
      for (final (k, node) in [c.root, loaded.node, bare.node].indexed) {
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(node);
        final img = await r.renderImage(
          scene,
          cam,
          GraphicsSafety.stage(FacetLook.ps1),
          width: _tile,
          height: _tile,
        );
        canvas.drawImage(
          img,
          ui.Offset((_left + k * (_tile + _gap)).toDouble(), y),
          ui.Paint(),
        );
      }
      c.dispose();
    }
    final pic = rec.endRecording();
    final out = await pic.toImage(w, ht);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out/wrist_balls.png')
      ..writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print(file.path);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
