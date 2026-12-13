// Review sheets for the cars (package:car_kit), drawn with engine3d's
// renderer:
//   scale.png   every body's grey box from the front, the side and the
//               front three-quarter, beside a Character Creator person,
//               all at one scale, labelled with its size in mm
//
//   flutter test tool/car_sheet_test.dart --dart-define=OUT=/some/dir
//   (MODE=scale; later steps add their own modes)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart' show visibleBounds;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _bg = 0xFF8C8C90, _floor = 0xFF76767C;
const _headerH = 54.0, _labelH = 40.0, _cellH = 250.0;

/// Metres seen top to bottom in every cell (one scale for the sheet).
const _span = 2.3;

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  int color = 0xFFF2F2F4,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(color)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1600));
  c.drawParagraph(p, ui.Offset(x, y));
}

/// The labels' font: Inter where it is installed, else Windows' Arial.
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

/// A view: its name, cell width, yaw, pitch, and where the person stands
/// (and turns) for it, given the car's size.
typedef _View = (
  String name,
  double width,
  double yaw,
  double pitch,
  (Vector3, double) Function(CarBody b) person,
);

final List<_View> _views = [
  (
    'front',
    340,
    math.pi / 2,
    -0.06,
    (b) => (Vector3(0, 0, -(b.width / 2 + 0.5)), math.pi / 2),
  ),
  ('side', 560, 0, -0.04, (b) => (Vector3(b.length / 2 + 0.5, 0, 0), 0)),
  (
    'three-quarter',
    580,
    math.pi / 4,
    -0.3,
    (b) =>
        (Vector3(b.length / 2 + 0.25, 0, -(b.width / 2 + 0.65)), math.pi / 4),
  ),
];

/// A camera at [yaw], [pitch] whose picture's middle is the middle of
/// [points] (seen across), [_span] metres seen top to bottom.
Camera _camera(List<Vector3> points, double yaw, double pitch) {
  const fov = 12.0;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.5);
  final f = cam.forward;
  final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
  final up = right.cross(f);
  (double, double) range(Vector3 axis) {
    var lo = double.infinity, hi = -double.infinity;
    for (final p in points) {
      lo = math.min(lo, p.dot(axis));
      hi = math.max(hi, p.dot(axis));
    }
    return (lo, hi);
  }

  final (r0, r1) = range(right);
  final (u0, u1) = range(up);
  final (f0, f1) = range(f);
  final target =
      right * ((r0 + r1) / 2) + up * ((u0 + u1) / 2) + f * ((f0 + f1) / 2);
  cam.position = target - f * (_span / 2 / math.tan(fov / 2 * math.pi / 180));
  return cam;
}

List<Vector3> _corners(List<double> b) => [
  for (final x in [b[0], b[3]])
    for (final y in [b[1], b[4]])
      for (final z in [b[2], b[5]]) Vector3(x, y, z),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const mode = String.fromEnvironment('MODE', defaultValue: 'scale');

  test('car sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    if (mode != 'scale') return;

    final person = await buildFacet(keiDesign.toSpec(), look: FacetLook.clean);
    final personBox = visibleBounds(person.root)!;
    final personH = personBox[4] - personBox[1];
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(60, 60, split: 30),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -1,
    );

    final w = _views.fold(0.0, (a, v) => a + v.$2);
    final rowH = _labelH + _cellH;
    final h = _headerH + rowH * carBodies.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(
      canvas,
      'Car Creator, step 1: every body as a grey box at true size, beside '
      'a Character Creator person (${(personH * 1000).round()} mm tall)',
      12,
      10,
      size: 17,
    );
    _text(
      canvas,
      'One scale for the whole sheet. Front at the nose, right-hand drive. '
      'Sizes: length x width x height, wheelbase.',
      12,
      32,
    );
    final renderer = Renderer();
    for (final (row, b) in carBodies.indexed) {
      final car = await buildCar(
        CarKit.repair(CarDesign(parts: {'body': b.id})),
      );
      final y0 = _headerH + row * rowH;
      String mm(double m) => '${(m * 1000).round()}';
      _text(
        canvas,
        '${b.label}   ${mm(b.length)} x ${mm(b.width)} x ${mm(b.height)} mm,'
        ' wheelbase ${mm(b.wheelbase)} mm',
        12,
        y0 + 4,
        size: 15,
      );
      _text(
        canvas,
        '${b.note}. Seats ${b.seats}, engine: '
        '${b.engine.label.toLowerCase()}. Refs: ${b.refs}',
        12,
        y0 + 22,
        size: 11,
        color: 0xFFDADADF,
      );
      var x = 0.0;
      for (final (name, cw, yaw, pitch, place) in _views) {
        final (at, turn) = place(b);
        person.root
          ..position = at
          ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), turn);
        final scene = Scene(sky: _bg, fogNear: 60, fogFar: 90)
          ..root.add(floor)
          ..root.add(car.root)
          ..root.add(person.root);
        final cam = _camera(
          [
            ..._corners(car.model.bounds),
            ..._corners([
              at.x - 0.3,
              0,
              at.z - 0.3,
              at.x + 0.3,
              personH,
              at.z + 0.3,
            ]),
          ],
          yaw,
          pitch,
        );
        canvas.save();
        canvas.translate(x, y0 + _labelH);
        canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw - 2, _cellH - 2));
        renderer.paint(
          canvas,
          ui.Size(cw - 2, _cellH - 2),
          scene,
          cam,
          RenderOptions.clean,
        );
        canvas.restore();
        renderer.clearCache();
        _text(canvas, name, x + 8, y0 + _labelH + _cellH - 20, size: 11);
        x += cw;
      }
      car.dispose();
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/scale.png').writeAsBytesSync(png!.buffer.asUint8List());
    person.dispose();
  }, timeout: const Timeout(Duration(minutes: 5)));
}
