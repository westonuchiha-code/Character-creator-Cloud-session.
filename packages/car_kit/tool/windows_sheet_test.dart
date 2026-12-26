// A review sheet of the side windows wound down, on every body: half
// way, all the way, with the doors open, and with a window damaged. The
// live car as the creator draws it.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/windows_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=TAG=after
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void _text(ui.Canvas c, String s, double x, double y, {double size = 13}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1600));
  c.drawParagraph(p, ui.Offset(x, y));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const tag = String.fromEnvironment('TAG', defaultValue: 'sheet');

  test('windows sheet', () async {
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
    final renderer = GpuRenderer();
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(60, 60, split: 30),
      material: Surface(color: 0xFF76767C, lit: false, fogged: false),
      layer: -1,
    );
    CarDesign car(String body, Map<String, String> parts, int i) =>
        CarKit.repair(
          CarKit.colorways[i % CarKit.colorways.length].applyTo(
            CarDesign(name: body, parts: {'body': body, ...parts}),
          ),
        );
    Map<String, double> down(CarModel m, double by) => {
      for (final w in m.windows) w.id: by,
    };
    final cells = <(String, CarDesign, double, bool, int)>[
      for (final (i, b) in carBodies.indexed) ...[
        ('${b.label}: shut', car(b.id, const {}, i), 0.0, false, 0),
        ('${b.label}: half', car(b.id, const {}, i), 0.5, false, 0),
        ('${b.label}: down', car(b.id, const {}, i), 1.0, false, 0),
        ('${b.label}: down, doors open', car(b.id, const {}, i), 1.0, true, 0),
        (
          '${b.label}: down, from inside',
          car(b.id, const {}, i),
          1.0,
          false,
          1,
        ),
        (
          '${b.label}: half, right damaged, left wrecked',
          damagePart(
            damagePart(
              car(b.id, const {}, i),
              _windowPart(b.id, 'right'),
              DamageStage.damaged,
            ),
            _windowPart(b.id, 'left'),
            DamageStage.wrecked,
          ),
          0.5,
          false,
          0,
        ),
      ],
    ];
    const cols = 6, cw = 380.0, ch = 300.0, head = 40.0;
    final rows = (cells.length / cols).ceil();
    final w = cw * cols, h = head + rows * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(
      canvas,
      'Side windows wound down ($tag): each a part on its door',
      12,
      8,
      size: 18,
    );
    for (final (i, (name, d, by, doors, view)) in cells.indexed) {
      final c = await buildCar(d);
      c.pose = CarPose({
        ...down(c.model, by),
        if (doors)
          for (final m in c.model.movers)
            if (m.id.startsWith('door')) m.id: 1.0,
      });
      final t = Vector3(0, c.model.body.height / 2, 0);
      final cam = view == 0
          ? CarShot(
              t + Vector3(0, 0.1, 0),
              c.model.body.length * 0.95,
              -0.22,
              -math.pi / 5,
            ).camera()
          : CarShot(
              t + Vector3(c.model.body.length * 0.1, 0.25, 0.3),
              c.model.body.length * 0.42,
              -0.12,
              math.pi * 0.86,
            ).camera();
      final scene =
          Scene(
              sky: 0xFF8C8C90,
              fogNear: 150,
              fogFar: 200,
              ambient: 0xFF9098A0,
              sunDirection: Vector3(-0.5, -1, -0.45),
            )
            ..root.add(floor)
            ..root.add(c.root);
      final x = (i % cols) * cw, y = head + (i ~/ cols) * ch;
      final img = await renderer.renderImage(
        scene,
        cam,
        const RenderOptions(fog: false),
        width: (cw - 2).round(),
        height: (ch - 24).round(),
      );
      canvas.drawImage(img, ui.Offset(x, y + 22), ui.Paint());
      scene.root.children.clear();
      _text(canvas, name, x + 8, y + 3);
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/windows_$tag.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}

String _windowPart(String body, String side) {
  final ids = [for (final p in damagePartsOf(body)) p.id];
  return ids.firstWhere(
    (id) => id.startsWith('window.door') && id.endsWith(side),
  );
}
