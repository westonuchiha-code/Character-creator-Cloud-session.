// Vape wand sheet: designs alone (turned to show their front) and held by
// Juno.
//
//   cd apps/character_creator && flutter test tool/vape_sheet_test.dart --dart-define=OUT=C:/some/dir/vape.png
//
// Options (--dart-define=...):
//   OUT=path.png   where the sheet goes (default vape.png)
//   SET=presets    the ready-made wands; SET=variants: bodies, materials,
//                  see-through case, glass shapes and 1 to 3 cartridges
//   HELD=4         how many of them Juno holds after (0: none)
//   CELL=200       a cell's width
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

const _outPath = String.fromEnvironment('OUT', defaultValue: 'vape.png');
const _set = String.fromEnvironment('SET', defaultValue: 'presets');
const _held = int.fromEnvironment('HELD', defaultValue: 4);
const _cell = int.fromEnvironment('CELL', defaultValue: 200);
const _bg = 0xFF3A3F47;

/// The variants sheet: (label, design).
List<(String, WeaponDesign)> _variants() {
  WeaponDesign v(String type, Map<String, String> parts, Map<String, double> o) =>
      WeaponDesign(type, '', '', parts, o).normalized;
  return [
    for (final t in weaponTypesOf(WeaponKind.vape))
      (t.label, WeaponDesign(t.id)),
    ('Stick, wood grain', v('carbonStick', {}, {'body.finish': 8, 'cart.count': 1})),
    ('Box, splatter', v('clearBox', {'body': 'boxSharp'}, {'body.material': 0, 'body.finish': 5})),
    ('Pen, gold resin', v('steelPen', {}, {'body.material': 9, 'body.finish': 7, 'cart.count': 2})),
    ('Pebble, smoke clear', v('pebble', {}, {'body.material': 15, 'cart.inside': 2})),
    ('Light saber', v('steelPen', {'body': 'saber', 'tip': 'round'}, {'cart.inside': 1})),
    ('Glass dome, 3 carts', v('steelPen', {'body': 'dome', 'tip': 'drip'}, {'cart.count': 3})),
    ('Ray gun, 3 slots', v('rayGun', {'cart': 'tank'}, {'cart.count': 3})),
    ('Twin, 3 slots stained', v('twinSlot', {}, {'cart.count': 3, 'cart.surface': 3})),
    for (final c in const ['capsule', 'jar', 'mushroom', 'vase', 'bottle', 'flask', 'globe', 'aBulb'])
      (
        'Glass: $c',
        v('steelPen', {'cart': c}, {
          'cart.inside': c == 'mushroom' ? 3 : c == 'globe' ? 1 : 0,
          'cart.surface': c == 'jar' ? 1 : c == 'vase' ? 2 : 0,
        }),
      ),
  ];
}

TextPainter _text(String s, double size) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(fontFamily: 'Inter', fontSize: size, color: const Color(0xFFF2F2F4)),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: _cell - 6.0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('vape sheet', () async {
    final l = FontLoader('Inter');
    for (final path in const ['C:/Windows/Fonts/segoeui.ttf', 'C:/Windows/Fonts/arial.ttf']) {
      final f = File(path);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
    await l.load();

    final items = _set == 'variants'
        ? _variants()
        : [
            for (final t in weaponTypesOf(WeaponKind.vape))
              (t.label, WeaponDesign(t.id)),
          ];
    final held = items.take(_held).toList();
    const perRow = 6;
    final cellH = (_cell * 1.5).round();
    final n = items.length + held.length;
    final rows = (n / perRow).ceil();
    final width = perRow * (_cell + 4) + 4;
    final height = rows * (cellH + 4) + 4;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    final r = Renderer();
    final keep = <ui.Image>[];
    final look = FacetLook.named('ps1');
    final o = look.render.copyWith(fog: false);
    var i = 0;
    Future<void> shot(Scene scene, Camera cam, String label) async {
      final x = 4 + (i % perRow) * (_cell + 4), y = 4 + (i ~/ perRow) * (cellH + 4);
      i++;
      final pr = ui.PictureRecorder();
      r.paint(ui.Canvas(pr), ui.Size(_cell * 2.0, cellH * 2.0), scene, cam, o);
      final pic = pr.endRecording();
      final img = await pic.toImage(_cell * 2, cellH * 2);
      pic.dispose();
      keep.add(img);
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, _cell * 2.0, cellH * 2.0),
        ui.Rect.fromLTWH(x + 0.0, y + 0.0, _cell + 0.0, cellH + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      _text(label, 12).paint(canvas, ui.Offset(x + 3.0, y + 2.0));
      r.clearCache();
    }

    Camera camera(Vector3 at, double span, double yaw) {
      final cam = Camera(yaw: yaw, pitch: -0.1, fov: 26);
      cam.position = at - cam.forward * (span / 2 / math.tan(13 * math.pi / 180));
      return cam;
    }

    for (final (label, d) in items) {
      final model = buildWeaponModel(d)!;
      final w = await instantiateWeapon(model);
      // Stood up as on the turntable (its z up), its front (+x) turned to
      // the camera a little.
      w.node.rotation = Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2);
      final b = model.mesh.bounds;
      final mid = Vector3((b[0] + b[3]) / 2, (b[2] + b[5]) / 2, -(b[1] + b[4]) / 2);
      final span = math.max(b[5] - b[2], math.max(b[4] - b[1], b[3] - b[0]) * 1.5) * 1.15;
      final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(w.node);
      await shot(scene, camera(mid, span, math.pi / 2 - 0.5), '$label (${model.triangleCount})');
      w.dispose();
    }
    final juno = facetBaseDesigns.firstWhere((d) => d.name == 'Juno');
    for (final (k, (label, d)) in held.indexed) {
      final c = await instantiateFacet(FacetModel.holding(juno.toSpec(), look, right: true));
      final w = await instantiateWeapon(buildWeaponModel(d)!);
      attachWeapon(c, w);
      final m = moveById(k.isEven ? 'idle' : 'swordStance')!;
      final rig = Character('human', c.root, c.joints, c.rest, c.hipsY, liftRef: FacetCharacter.liftRef);
      buildClip(m, rig).apply(m.duration * 0.3);
      c.animate(0);
      final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(c.root);
      final h = c.model.spec.height;
      // (Close on the right hand.)
      final worlds = <Node, Matrix4>{};
      c.root.visit(Matrix4.identity(), (n, mm) => worlds[n] = mm.clone());
      final hand = worlds[c.joints['handR']!]!.getTranslation();
      await shot(scene, camera(hand + Vector3(0, 0.06, 0), h * 0.45, -0.7), 'Juno: $label');
      w.dispose();
      c.dispose();
    }
    final pic = rec.endRecording();
    final sheet = await pic.toImage(width, height);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    final out = File(_outPath);
    out.parent.createSync(recursive: true);
    out.writeAsBytesSync(png!.buffer.asUint8List());
    for (final img in keep) {
      img.dispose();
    }
    sheet.dispose();
    pic.dispose();
  }, timeout: const Timeout(Duration(minutes: 10)));
}
