// Vape extras sheet: the newer glass shapes and bodies, and their
// presets.
//
//   cd apps/character_creator && flutter test tool/vape_extras_sheet_test.dart --dart-define=OUT=C:/some/dir/vape_extras.png
//
// Options (--dart-define=...):
//   OUT=path.png     where the sheet goes (default vape_extras.png)
//   SET=all          all: glass, bodies and presets; progress: a few of each
//   CELL=200         a cell's width
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

const _outPath = String.fromEnvironment('OUT', defaultValue: 'vape_extras.png');
const _set = String.fromEnvironment('SET', defaultValue: 'all');
const _cell = int.fromEnvironment('CELL', defaultValue: 200);
const _bg = 0xFF3A3F47;

WeaponDesign _v(
  String type,
  Map<String, String> parts,
  Map<String, double> o, [
  String colours = '',
]) => WeaponDesign(type, colours, '', parts, o).normalized;

/// The designs shown alone: (section, label, design).
List<(String, String, WeaponDesign)> _items() {
  final glass = [
    ('Skull bottle', _v('steelPen', {'cart': 'skull'}, {'cart.glass': 1})),
    ('Heart + cork', _v('steelPen', {'cart': 'heart', 'tip': 'round'}, {'cart.glass': 4, 'cart.fill': 0.55})),
    ('Capsule cap', _v('steelPen', {'cart': 'capsule'}, {'cart.glass': 7})),
    ('Flask side necks', _v('steelPen', {'cart': 'flask'}, {'cart.glass': 3})),
    ('Bubbles inside', _v('steelPen', {'cart': 'bulb'}, {'cart.inside': 5, 'cart.glass': 9})),
  ];
  final bodies = [
    ('Cup + straw', _v('steelPen', {'body': 'cup'}, {'cart.glass': 8})),
    ('Banana', _v('steelPen', {'body': 'banana', 'tip': 'round'}, {'body.finish': 2}, 'gold')),
    ('Guitar', _v('steelPen', {'body': 'guitar'}, {'body.finish': 9})),
    ('Sideways box', _v('clearBox', {'body': 'boxSide', 'buttons': 'bars'}, {'buttons.count': 2})),
    ('Flip-top, open', _v('steelPen', {'body': 'flip'}, {'body.lid': 0})),
    ('Flip-top, closed', _v('steelPen', {'body': 'flip'}, {'body.lid': 1})),
  ];
  final presets = [
    for (final id in const ['bobaCup', 'axeWand', 'skullBox'])
      if (weaponType(id) != null) (weaponType(id)!.label, WeaponDesign(id)),
  ];
  final all = [
    for (final (l, d) in glass) ('Glass', l, d),
    for (final (l, d) in bodies) ('Body', l, d),
    for (final (l, d) in presets) ('Preset', l, d),
  ];
  if (_set == 'progress') {
    return [all[0], all[1], all[5], all[7], all[8]];
  }
  return all;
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
  test('vape extras sheet', () async {
    final l = FontLoader('Inter');
    for (final path in const ['C:/Windows/Fonts/segoeui.ttf', 'C:/Windows/Fonts/arial.ttf']) {
      final f = File(path);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
    await l.load();

    final items = _items();
    const perRow = 6;
    final cellH = (_cell * 1.5).round();
    final n = items.length;
    final rows = (n / perRow).ceil() + 1;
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
    ui.Offset slot() {
      final x = 4 + (i % perRow) * (_cell + 4), y = 4 + (i ~/ perRow) * (cellH + 4);
      i++;
      return ui.Offset(x + 0.0, y + 0.0);
    }

    void place(ui.Image img, String label) {
      final at = slot();
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, img.width + 0.0, img.height + 0.0),
        ui.Rect.fromLTWH(at.dx, at.dy, _cell + 0.0, cellH + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      final t = _text(label, 12);
      canvas.drawRect(
        ui.Rect.fromLTWH(at.dx, at.dy, _cell + 0.0, t.height + 4),
        ui.Paint()..color = const ui.Color(0xB01C1F24),
      );
      t.paint(canvas, at + const ui.Offset(3, 2));
    }

    Future<ui.Image> shot(Scene scene, Camera cam) async {
      final pr = ui.PictureRecorder();
      r.paint(ui.Canvas(pr), ui.Size(_cell * 2.0, cellH * 2.0), scene, cam, o);
      final pic = pr.endRecording();
      final img = await pic.toImage(_cell * 2, cellH * 2);
      pic.dispose();
      keep.add(img);
      r.clearCache();
      return img;
    }

    Camera camera(Vector3 at, double span, double yaw, [double pitch = -0.1]) {
      final cam = Camera(yaw: yaw, pitch: pitch, fov: 26);
      cam.position = at - cam.forward * (span / 2 / math.tan(13 * math.pi / 180));
      return cam;
    }

    for (final (section, label, d) in items) {
      final model = buildWeaponModel(d)!;
      final w = await instantiateWeapon(model);
      w.node.rotation = Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2);
      final b = model.mesh.bounds;
      final mid = Vector3((b[0] + b[3]) / 2, (b[2] + b[5]) / 2, -(b[1] + b[4]) / 2);
      var span = math.max(b[5] - b[2], math.max(b[4] - b[1], b[3] - b[0]) * 1.5) * 1.15;
      if (section == 'Glass') {
        // (Close on the cartridge at the top.)
        mid.y = b[5] - (b[5] - b[2]) * 0.24;
        span = (b[5] - b[2]) * 0.5;
      }
      final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(w.node);
      place(
        await shot(scene, camera(mid, span, math.pi / 2 - 0.5)),
        '$section: $label (${model.triangleCount})',
      );
      w.dispose();
    }
    final pic = rec.endRecording();
    final rows2 = (i / perRow).ceil();
    final sheet = await pic.toImage(width, math.min(height, rows2 * (cellH + 4) + 4));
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
