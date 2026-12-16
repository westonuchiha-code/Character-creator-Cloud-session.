// Review sheet of the cars' .glb export: every body as it starts and
// with as much fitted as it takes (test/export_designs.dart), each as the
// creator shows it beside its .glb read back by engine3d's glTF reader.
// The creator's car is nose +X, the file's nose +Z: the file is seen
// from a quarter turn round, so both show the same corner. (engine3d's
// reader takes no COLOR_0: the files read back unshaded. Their glass,
// lenses and clear plastic are drawn blended, as a game would.)
//
//   flutter test tool/export_sheet_test.dart --dart-define=OUT=/some/dir
//   (writes export_sheet.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/export_designs.dart';

const _bg = 0xFF8C8C90, _floor = 0xFF76767C;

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
  test('car export sheet', () async {
    await _fonts();
    const cw = 330.0, ch = 220.0, label = 20.0, head = 64.0, left = 150.0;
    final rows = [
      ('as it starts: creator', false, false, false),
      ('as it starts: .glb', false, true, false),
      ('kitted: creator', true, false, false),
      ('kitted: .glb', true, true, false),
      ('kitted, behind: creator', true, false, true),
      ('kitted, behind: .glb', true, true, true),
    ];
    final w = left + cw * carBodies.length, h = head + rows.length * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(canvas, 'Cars: .glb export, every body', 12, 8, size: 18);
    _text(
      canvas,
      'Each body as the creator shows it (nose +X) and its .glb read back '
      'by engine3d (nose +Z, seen a quarter turn round; unshaded: the '
      'reader takes no COLOR_0). Everything shut, lights off.',
      12,
      34,
    );
    final renderer = Renderer();
    const ps1 = RenderOptions(fog: false);
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(60, 60, split: 30),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -1,
    );
    for (final (col, b) in carBodies.indexed) {
      _text(canvas, b.label, left + col * cw + 8, head - 4 - 14);
      final made = <bool, (CarModel, Car, Node, String)>{};
      for (final kitted in [false, true]) {
        final d = kitted ? kittedCar(b.id) : plainCar(b.id);
        final m = buildCarModel(d);
        final glb = exportCarGlb(m);
        final car = await instantiateCar(m);
        final back = (await loadGltfModel(glb, name: b.id)).node;
        _blend(back);
        final extras = glbJsonSize(glb);
        made[kitted] = (m, car, back, extras);
      }
      for (final (row, (name, kitted, file, behind)) in rows.indexed) {
        final (m, car, back, size) = made[kitted]!;
        final x = left + col * cw, y = head + row * ch;
        if (col == 0) _text(canvas, name, 10, y + ch / 2 - 8);
        final scene =
            Scene(
                sky: _bg,
                fogNear: 150,
                fogFar: 200,
                ambient: 0xFF9098A0,
                sunDirection: Vector3(-0.5, -1, -0.45),
              )
              ..root.add(floor)
              ..root.add(file ? back : car.root);
        // The creator's car seen from the front right corner (behind:
        // the back left); the file's from the same corner of the car.
        var yaw = behind ? -3 * math.pi / 4 : math.pi / 4;
        if (file) yaw -= math.pi / 2;
        const fov = 14.0;
        final cam = Camera(yaw: yaw, pitch: -0.3, fov: fov, near: 0.4);
        final t = Vector3(0, m.body.height * 0.45, 0);
        cam.position =
            t - cam.forward * (4.4 / 2 / math.tan(fov / 2 * math.pi / 180));
        canvas.save();
        canvas.translate(x, y + label);
        canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw - 2, ch - label - 2));
        renderer.paint(
          canvas,
          ui.Size(cw - 2, ch - label - 2),
          scene,
          cam,
          ps1,
        );
        canvas.restore();
        renderer.clearCache();
        scene.root.children.clear();
        _text(
          canvas,
          file ? size : '${carExportTriangles(m)} triangles',
          x + 8,
          y + 3,
          size: 11,
        );
      }
      for (final (_, car, _, _) in made.values) {
        car.dispose();
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/export_sheet.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// The file's stated size and triangles, as a label.
String glbJsonSize(Uint8List glb) {
  final e = glbJson(glb)!['extras'] as Map;
  final s = (e['size'] as List).cast<num>();
  return '${s.map((v) => v.toStringAsFixed(2)).join(' x ')} m, '
      '${e['triangles']} triangles';
}
