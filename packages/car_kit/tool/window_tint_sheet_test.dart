// Review sheet for the window tint: all nine cars in a few tints, one car
// in every tint (clean look), and one row in the PS1 look. Each picture
// is labelled with the tint's name.
//
//   flutter test tool/window_tint_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _bg = 0xFF2A2D36, _floor = 0xFF4A4D56;

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  int color = 0xFFF2F2F4,
  double width = 1900,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(color)))
        ..addText(s);
  final p = pb.build()..layout(ui.ParagraphConstraints(width: width));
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

String _label(String id) => CarKit.windowTintSlot.option(id)!.label;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');

  test('window tint sheet', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const cols = 5, cw = 340.0, ch = 230.0, label = 22.0, title = 32.0;
    const clean = RenderOptions.clean;
    const ps1 = RenderOptions(fog: false);
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(200, 200, split: 20),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -2,
    );
    CarDesign car(String body, String tint) => CarKit.repair(
      CarDesign(
        parts: {'body': body, CarKit.windowTint: tint},
        colors: const {'paint': 0xFFF0F0EC, 'interior': 0xFF8C6A48},
      ),
    );

    // (Cell: label, design, look.)
    final few = ['stock', 'glass.smoke', 'glass.cobalt', 'plastic.purple'];
    final sections = <(String, List<(String, CarDesign, RenderOptions)>)>[
      for (final b in carBodies)
        (
          '${b.label}: a few tints (clean look)',
          [for (final t in few) (_label(t), car(b.id, t), clean)],
        ),
      (
        'Hot Hatch in every tint (clean look)',
        [
          for (final o in CarKit.windowTintSlot.options)
            (o.label, car('hotHatch', o.id), clean),
        ],
      ),
      (
        'PS1 look',
        [
          for (final t in [
            'stock',
            'glass.smoke',
            'plastic.green',
            'glass.ruby',
            'glass.amber',
          ])
            (_label(t), car('hotHatch', t), ps1),
        ],
      ),
    ];

    const rowH = label + ch;
    var h = 70.0;
    for (final (_, cells) in sections) {
      h += title + rowH * ((cells.length + cols - 1) ~/ cols);
    }
    const w = cw * cols;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(canvas, 'Car Creator: window tint', 12, 10, size: 19);
    _text(
      canvas,
      'Paint > Colours > Window tint. Stock, plus every clear colour of the '
      'suite (the same list as glasses lenses and weapon parts). It tints '
      'all the window glass; lamp lenses keep their own.',
      12,
      38,
      size: 13,
      width: w - 24,
    );
    final renderer = Renderer();
    var y = 70.0;
    for (final (name, cells) in sections) {
      _text(canvas, name, 12, y + 8, size: 15);
      y += title;
      for (final (i, (tint, d, look)) in cells.indexed) {
        final x = (i % cols) * cw, top = y + (i ~/ cols) * rowH;
        _text(canvas, tint, x + 8, top + 3, size: 12);
        final c = await instantiateCar(buildCarModel(d));
        final m = c.model;
        final span = math.max(m.body.length, 3.3) * 1.05;
        final target = Vector3(0, m.body.height * 0.55 + m.lift, 0);
        final scene =
            Scene(
                sky: _bg,
                fogNear: 150,
                fogFar: 200,
                ambient: 0xFF9098A0,
                sunDirection: Vector3(-0.5, -1, -0.45),
              )
              ..root.add(floor)
              ..root.add(c.root);
        const fov = 14.0;
        final cam = Camera(yaw: math.pi / 5, pitch: -0.2, fov: fov, near: 0.1);
        cam.position =
            target -
            cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
        canvas.save();
        canvas.translate(x, top + label);
        canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw - 2, ch - 2));
        renderer.paint(canvas, ui.Size(cw - 2, ch - 2), scene, cam, look);
        canvas.restore();
        renderer.clearCache();
        c.dispose();
      }
      y += rowH * ((cells.length + cols - 1) ~/ cols);
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/window_tint.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 30)));
}
