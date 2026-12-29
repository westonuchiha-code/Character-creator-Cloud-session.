// Review sheet of the shadow in a car's .glb (EXPORTS.md, Shadows under
// what moves): every body as it starts and with as much fitted as it
// takes, read back from the file with its shadow shown, from the corner
// and from above, and the shadow alone from above.
//
//   flutter test tool/ground_shadow_sheet_test.dart --dart-define=OUT=/some/dir
//   (writes ground_shadow_sheet.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/export_designs.dart';

const _bg = 0xFF8C8C90;

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1600));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

/// The blended materials of a read-back file drawn see-through, its
/// pieces sorted as the creator sorts a car's.
void _blend(Node n) {
  n
    ..sortGroup = carSortGroup
    ..sortSlack = carSortSlack;
  for (final s in [n.material, ...?n.parts?.map((p) => p.$3)]) {
    if (s == null) continue;
    final clear = switch (s.name) {
      'glass' => carGlass,
      'lens' => carLens,
      'film' => carFilm,
      'plastic' => Clear.plastic,
      _ => null,
    };
    if (clear != null) {
      s
        ..clear = clear
        ..doubleSided = true
        ..color = s.color | 0xFF000000;
    }
  }
  for (final c in n.children) {
    _blend(c);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  test('car shadow sheet', () async {
    await _fonts();
    const cw = 300.0, ch = 210.0, head = 40.0;
    const rows = [
      ('as it starts', false, false, true),
      ('from above', false, true, true),
      ('its shadow', false, true, false),
      ('kitted', true, false, true),
      ('from above', true, true, true),
      ('its shadow', true, true, false),
    ];
    final w = cw * carBodies.length, h = head + rows.length * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    final renderer = Renderer();
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(60, 60, split: 30),
      material: Surface(color: 0xFF9A9A9E, lit: false, fogged: false),
      layer: -1,
    );
    for (final (col, b) in carBodies.indexed) {
      _text(canvas, b.label, col * cw + 8, 10, size: 16);
      for (final (row, (name, kitted, above, car)) in rows.indexed) {
        final m = buildCarModel(kitted ? kittedCar(b.id) : plainCar(b.id));
        final file = (await loadGltfModel(exportCarGlb(m), name: 'file')).node;
        _blend(file);
        final shadow = file.find('${m.design.name}_shadow')!;
        shadow.visible = true;
        if (!car) {
          for (final n in file.find(m.design.name)!.children) {
            n.visible = n == shadow;
          }
        }
        final scene =
            Scene(
                sky: _bg,
                fogNear: 150,
                fogFar: 200,
                ambient: 0xFF9098A0,
                sunDirection: Vector3(-0.5, -1, -0.45),
              )
              ..root.add(floor)
              ..root.add(file);
        const fov = 14.0;
        final cam = Camera(
          yaw: above ? -math.pi / 2 : -math.pi / 4,
          pitch: above ? -1.55 : -0.35,
          fov: fov,
          near: 0.4,
        );
        final t = Vector3(0, above ? 0 : m.body.height * 0.4, 0);
        cam.position =
            t - cam.forward * (5.2 / 2 / math.tan(fov / 2 * math.pi / 180));
        final x = col * cw, y = head + row * ch;
        canvas.save();
        canvas.translate(x, y);
        canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cw - 2, ch - 2));
        renderer.paint(
          canvas,
          const ui.Size(cw - 2, ch - 2),
          scene,
          cam,
          const RenderOptions(fog: false),
        );
        canvas.restore();
        renderer.clearCache();
        scene.root.children.clear();
        _text(canvas, name, x + 6, y + 4, size: 11);
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/ground_shadow_sheet.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
