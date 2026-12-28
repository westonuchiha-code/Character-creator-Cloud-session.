// Review sheet of the ride heights: every body slammed, as it comes,
// high and sky high (the suspension showing under it), each its .glb
// read back.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/lift_sheet_test.dart --dart-define=OUT=/some/dir
//   (writes lift_sheet.png; BODY=<id>: that body alone, close from low)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/export_designs.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _body = String.fromEnvironment('BODY');

const _looks = [
  ('Slammed', {'ride': 'slammed', 'wheelSize': '14', 'tyre': 'stretched'}),
  ('Stock', <String, String>{}),
  ('High lift', {'ride': 'high', 'tyre': 'offroad'}),
  (
    'Sky lift, big tyres',
    {'ride': 'sky', 'tyre': 'mudLug', 'tyreHeight': 'big', 'tyreWidth': '195'},
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('lift sheet', () async {
    final font = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
    if (f.existsSync()) {
      font.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await font.load();
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final bodies = [
      for (final b in carBodies)
        if (_body.isEmpty || b.id == _body) b,
    ];
    final views = _body.isEmpty
        ? const [(math.pi / 4, -0.12)]
        : const [(math.pi / 4, -0.02), (math.pi / 2, 0.0), (-2.4, 0.1)];
    const cw = 460.0, ch = 330.0, label = 24.0;
    final w = cw * _looks.length, h = ch * bodies.length * views.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawColor(const ui.Color(0xFF3A3A40), ui.BlendMode.src);
    var row = 0;
    for (final b in bodies) {
      final cars = <(Node, CarDesign)>[];
      for (final (_, parts) in _looks) {
        var d = plainCar(b.id);
        for (final e in parts.entries) {
          d = d.withPart(e.key, e.value);
        }
        d = CarKit.repair(d);
        final back = (await loadGltfModel(
          exportCarGlb(buildCarModel(d)),
          name: b.id,
        )).node;
        cars.add((back, d));
      }
      for (final (yaw, pitch) in views) {
        for (final (col, (back, d)) in cars.indexed) {
          final scene =
              Scene(
                  sky: 0xFF8C8C90,
                  fogNear: 150,
                  fogFar: 200,
                  ambient: 0xFF9098A0,
                  sunDirection: Vector3(-0.5, -1, -0.45),
                )
                ..root.add(
                  Node(
                    name: 'floor',
                    mesh: planeMesh(60, 60, split: 30),
                    material: Surface(
                      color: 0xFF76767C,
                      lit: false,
                      fogged: false,
                    ),
                    layer: -1,
                  ),
                )
                ..root.add(back);
          const fov = 14.0;
          final cam = Camera(
            yaw: yaw - math.pi / 2,
            pitch: pitch,
            fov: fov,
            near: 0.4,
          );
          cam.position =
              Vector3(0, _body.isEmpty ? 0.8 : 0.5, 0) -
              cam.forward *
                  ((_body.isEmpty ? 3.1 : 2.3) /
                      2 /
                      math.tan(fov / 2 * math.pi / 180));
          if (cam.position.y < 0.06) cam.position.y = 0.06;
          final img = await renderer.renderImage(
            scene,
            cam,
            const RenderOptions(lowRes: 0, wobble: false, fog: false),
            width: (cw * 2).round(),
            height: ((ch - label) * 2).round(),
          );
          final at = ui.Offset(col * cw, row * ch);
          canvas.drawImageRect(
            img,
            ui.Rect.fromLTWH(0, 0, img.width * 1.0, img.height * 1.0),
            ui.Rect.fromLTWH(at.dx, at.dy + label, cw - 3, ch - label - 3),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
          final pb =
              ui.ParagraphBuilder(
                ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 14),
              )..addText(
                '${b.label}: ${_looks[col].$1}'
                ' (${CarKit.slot('ride')!.valueIn(d)}, '
                '${CarKit.slot('tyreHeight')!.valueIn(d)})',
              );
          canvas.drawParagraph(
            pb.build()..layout(const ui.ParagraphConstraints(width: cw)),
            at + const ui.Offset(6, 3),
          );
          scene.root.children.clear();
        }
        row++;
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/lift_${_body.isEmpty ? 'sheet' : _body}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  });
}
