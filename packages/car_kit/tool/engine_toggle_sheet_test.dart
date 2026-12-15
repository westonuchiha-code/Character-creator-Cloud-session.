// Review sheet for the engine bay's 2D / 3D toggle: every body with its
// bay open, as Picture 1, Picture 2 and the modelled engine, each from
// the bay's corner (three-quarter) and from above the bay.
//
//   flutter test tool/engine_toggle_sheet_test.dart --dart-define=OUT=<dir>
//   writes engine_toggle.png (PAINT=<hex RGB>: the cars in that paint)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _bg = 0xFF8C8C90, _floor = 0xFF76767C;

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2400));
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const paint = String.fromEnvironment('PAINT');

  test('engine toggle sheet', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const views = BayView.values;
    const cw = 330.0, ch = 250.0, label = 20.0, head = 50.0, rowHead = 22.0;
    const cols = 6;
    final bodies = modelledBodies.keys.toList();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    const w = cols * cw, h = head + 9 * (rowHead + label + ch);
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(
      canvas,
      'Engine bay toggle: every body, its bay open. 2D Picture 1, '
      '2D Picture 2, 3D modelled engine; each from the bay\'s corner and '
      'from above it. PS1 look.',
      10,
      10,
      size: 17,
    );
    _text(
      canvas,
      '2D is the start (old cars load as Picture 1). The picture\'s '
      'painted edges take the car\'s paint.',
      10,
      32,
      size: 12,
    );
    final renderer = Renderer();
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(200, 200, split: 20),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -2,
    );
    for (final (r, body) in bodies.indexed) {
      final ry = head + r * (rowHead + label + ch);
      _text(canvas, body, 10, ry + 3, size: 15);
      for (final (vi, view) in views.indexed) {
        final d = CarKit.repair(
          CarDesign(
            parts: {'body': body, BayView.slot: view.name},
            colors: {
              if (paint.isNotEmpty) 'paint': int.parse(paint, radix: 16),
            },
          ),
        );
        final car = await buildCar(d);
        final m = car.model;
        car.pose = CarPose({m.bayAccess: 1});
        // A bay under the seats with no cover that opens: cut away what
        // stands over it (the seats, the cab), to see in.
        final cut = !m.movers.any((x) => x.id == m.bayAccess);
        final box = m.mounts.find(MountKind.engineBay) as BoxMount;
        final mid = (box.min + box.max) * 0.5 + Vector3(0, m.lift, 0);
        final behind =
            box.place == EnginePlace.mid || box.place == EnginePlace.rear;
        final fwd = behind ? -1.0 : 1.0;
        if (cut) {
          final named = car.root.byName();
          for (final p in m.pieces) {
            if (p.bay) continue;
            final b = p.mesh.bounds;
            final over =
                b[0] + p.position.x < box.max.x &&
                b[3] + p.position.x > box.min.x &&
                b[2] + p.position.z < box.max.z &&
                b[5] + p.position.z > box.min.z &&
                b[4] + p.position.y > box.max.y + m.lift - 0.03;
            if (over) named[p.name]?.visible = false;
          }
        }
        Camera cam(double yaw, double pitch, double span, double near) {
          const fov = 20.0;
          final c = Camera(yaw: yaw, pitch: pitch, fov: fov, near: near);
          c.position =
              mid - c.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
          return c;
        }

        final shots = [
          ('three-quarter', m.shots['engine']!.camera()),
          (
            'above',
            cam(
              // (Over a seat base that tips forward: from behind.)
              fwd > 0 && box.place != EnginePlace.underSeat
                  ? math.pi / 2
                  : -math.pi / 2,
              -1.15,
              m.body.width * 1.3,
              0.1,
            ),
          ),
        ];
        for (final (si, (name, camera)) in shots.indexed) {
          final x = (vi * 2 + si) * cw, y = ry + rowHead;
          _text(
            canvas,
            '${view.label}, $name${cut ? ' (cut away)' : ''}',
            x + 6,
            y + 3,
            size: 11,
          );
          final scene =
              Scene(
                  sky: _bg,
                  fogNear: 150,
                  fogFar: 200,
                  ambient: 0xFF9098A0,
                  sunDirection: Vector3(-0.5, -1, -0.45),
                )
                ..root.add(floor)
                ..root.add(car.root);
          canvas.save();
          canvas.translate(x, y + label);
          canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cw - 2, ch - 2));
          renderer.paint(
            canvas,
            const ui.Size(cw - 2, ch - 2),
            scene,
            camera,
            const RenderOptions(fog: false),
          );
          canvas.restore();
          renderer.clearCache();
          scene.root.children.clear();
        }
        car.dispose();
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    final name = paint.isEmpty
        ? 'engine_toggle.png'
        : 'engine_toggle_$paint.png';
    File('$out/$name').writeAsBytesSync(png!.buffer.asUint8List());
    stdout.writeln('$out/$name');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
