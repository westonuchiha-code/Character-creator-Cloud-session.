// A review sheet of what rides on the parts that open: a rear wing with
// its lid open on every body that takes one, and the pop-up headlights
// up with the low beam on, on every body. The live car as the creator
// draws it.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/lids_sheet_test.dart --dart-define=OUT=/some/dir \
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

  test('lids sheet', () async {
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
    const lids = {'hatch': 1.0, CarPose.engineCover: 1.0};
    final cells = <(String, CarDesign, CarPose, int)>[
      for (final (i, b) in carBodies.indexed)
        for (final w in ['gtLow', 'ducktail'])
          if (car(b.id, {'wing': w}, i).parts['wing'] == w)
            (
              '${b.label}: $w, lid open',
              car(b.id, {'wing': w}, i),
              const CarPose(lids),
              0,
            ),
      // (On the roof where the tail has no lid for it, and damaged with
      // the tail.)
      for (final (i, b) in carBodies.indexed)
        if (const ['keiTruck', 'microVan', 'kei4x4'].contains(b.id)) ...[
          (
            '${b.label}: gtHigh, on the roof',
            car(b.id, {'wing': 'gtHigh'}, i),
            CarPose.shut,
            0,
          ),
          (
            '${b.label}: gtHigh, tail damaged',
            damagePart(
              car(b.id, {'wing': 'gtHigh'}, i),
              'boot',
              DamageStage.damaged,
            ),
            CarPose.shut,
            0,
          ),
        ],
      for (final (i, b) in carBodies.indexed)
        if (car(b.id, {'headlights': 'popUp'}, i).parts['headlights'] ==
            'popUp') ...[
          (
            '${b.label}: pop-ups down',
            car(b.id, {'headlights': 'popUp'}, i),
            CarPose.shut,
            1,
          ),
          (
            '${b.label}: pop-ups up, low beam',
            car(b.id, {'headlights': 'popUp'}, i),
            const CarPose({'lamps': 1}, CarLights.night),
            1,
          ),
          (
            '${b.label}: up, right lamp beat up, left damaged',
            damagePart(
              damagePart(
                car(b.id, {'headlights': 'popUp'}, i),
                'headlight.right',
                DamageStage.beatUp,
              ),
              'headlight.left',
              DamageStage.damaged,
            ),
            const CarPose({'lamps': 1}),
            1,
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
      'What rides on the parts that open ($tag): wings on their lids, '
      'pop-up headlights',
      12,
      8,
      size: 18,
    );
    for (final (i, (name, d, pose, view)) in cells.indexed) {
      final c = await buildCar(d);
      c.pose = pose;
      final t = Vector3(0, c.model.body.height / 2, 0);
      final cam = view == 0
          ? CarShot(
              t + Vector3(-c.model.body.length * 0.2, 0.1, 0),
              c.model.body.length * 0.85,
              -0.3,
              -math.pi / 4,
            ).camera()
          : CarShot(
              t + Vector3(c.model.body.length * 0.3, -0.15, 0),
              c.model.body.length * 0.6,
              -0.2,
              math.pi / 4,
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
    File('$out/lids_$tag.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
