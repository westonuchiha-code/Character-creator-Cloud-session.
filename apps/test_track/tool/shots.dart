// Driving by script and taking pictures of it: what shot_test.dart's
// sheets are made with. The drive is the game's own (DriveSession), the
// pictures engine3d's (the graphics card's renderer when it is on).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/scene/area_view.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/vec.dart';

import '../test/support/driver.dart';
import '../test/support/exports.dart';

const frame = 1 / 60;

final _areaBytes = <String, Uint8List>{};

/// A drive of [car] in [area], built as the app builds it (on this
/// thread).
Future<DriveSession> session(String area, String car) async {
  final p = await prepareArea((area, _areaBytes[area] ??= exportBytes(area)));
  final v = await prepareCar((car, exportBytes(car)));
  return DriveSession(
    await AreaView.build(p, skidPictures(area)),
    await CarView.build(v),
  );
}

/// A picture of [s] now, from its own camera or [from].
Future<ui.Image> shoot(
  DriveSession s,
  Renderer r, {
  int width = 844,
  int height = 390,
  Camera? from,
}) {
  final cam = from ?? s.camera.camera;
  s.area.cull(cam, width / height);
  return r.renderImage(s.scene, cam, s.options, width: width, height: height);
}

/// A camera at [eye] looking at [at].
Camera lookAt(Vec3 eye, Vec3 at, {double fov = 40}) {
  final d = at - eye;
  return Camera(
    position: Vector3(eye.x, eye.y, eye.z),
    yaw: math.atan2(-d.x, -d.z),
    pitch: math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z)),
    fov: fov,
    near: 0.1,
  );
}

/// A camera standing off the car: [round] degrees round from straight
/// behind it (90: on its left), [far] metres off, [up] over it.
Camera beside(
  DriveSession s, {
  double round = 90,
  double far = 7,
  double up = 1.2,
  double fov = 36,
}) {
  final (at, q) = s.car.drawn(s.sim.alpha);
  final a = q.yaw + math.pi + round * math.pi / 180;
  final eye = at + Vec3(math.sin(a) * far, up, math.cos(a) * far);
  return lookAt(eye, at + const Vec3(0, 0.6, 0), fov: fov);
}

/// Runs [seconds] with [drive] saying the controls each frame.
void run(DriveSession s, double seconds, CarControls Function(double t) drive) {
  final n = (seconds / frame).round();
  for (var i = 0; i < n; i++) {
    s.advance(frame, drive(i * frame));
  }
}

/// Runs until [when] is true (or [most] seconds pass); answers if it was.
bool runUntil(
  DriveSession s,
  bool Function() when,
  CarControls Function(double t) drive, {
  double most = 60,
}) {
  for (var t = 0.0; t < most; t += frame) {
    if (when()) return true;
    s.advance(frame, drive(t));
  }
  return when();
}

/// Puts the car on [line] at point [i], going [speed] along it.
void startOn(DriveSession s, List<Vec3> line, int i, double speed) {
  final a = line[i], b = line[i + 1];
  s.car.placeOn(
    s.world,
    a.x,
    a.z,
    math.atan2(b.x - a.x, b.z - a.z),
    below: a.y + 0.5,
  );
  for (var k = 0; k < 60; k++) {
    s.sim.step();
  }
  s.car.velocity = (b - a).normalized() * speed;
  s.camera.snap();
  s.advance(0.0001, CarControls.none);
}

LineDriver along(List<Vec3> line, double speed, {bool loop = false}) =>
    LineDriver(line, loop: loop, speed: speed);

/// [images] in rows of [across], each with a line of text over it.
Future<void> sheet(
  String file,
  List<(ui.Image, String)> images, {
  int across = 2,
  String? title,
}) async {
  final w = images.first.$1.width, h = images.first.$1.height;
  const gap = 6, head = 24;
  final top = title == null ? 0 : 34;
  final rows = (images.length / across).ceil();
  final sw = across * (w + gap) + gap;
  final sh = top + rows * (h + head + gap);
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, sw * 1.0, sh * 1.0),
      ui.Paint()..color = const ui.Color(0xFF181C22),
    );
  void text(String t, double x, double y, double size) {
    final b =
        ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: size, fontFamily: 'R'))
          ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFFFFF)))
          ..addText(t);
    c.drawParagraph(
      b.build()..layout(ui.ParagraphConstraints(width: sw * 1.0)),
      ui.Offset(x, y),
    );
  }

  if (title != null) text(title, 10, 6, 18);
  for (final (i, (image, label)) in images.indexed) {
    final x = gap + (i % across) * (w + gap) * 1.0;
    final y = top + (i ~/ across) * (h + head + gap) * 1.0;
    text(label, x + 2, y + 4, 14);
    c.drawImage(image, ui.Offset(x, y + head), ui.Paint());
  }
  await savePicture(file, await rec.endRecording().toImage(sw, sh));
}

Future<void> savePicture(String file, ui.Image image) async {
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(file)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
  // ignore: avoid_print
  print(file);
}

/// Lines over time (what the body does), as a picture: each of [lines]
/// is a name, its colour and its values, drawn against [low]..[high].
Future<ui.Image> graph(
  int w,
  int h,
  double low,
  double high,
  List<(String, int, List<double>)> lines,
) {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w * 1.0, h * 1.0),
      ui.Paint()..color = const ui.Color(0xFF101418),
    );
  double y(double v) => h - (v - low) / (high - low) * h;
  c.drawLine(
    ui.Offset(0, y(0)),
    ui.Offset(w * 1.0, y(0)),
    ui.Paint()..color = const ui.Color(0xFF50585F),
  );
  var row = 4.0;
  for (final (name, colour, values) in lines) {
    final p = ui.Path();
    for (final (i, v) in values.indexed) {
      final x = i * w / math.max(1, values.length - 1);
      i == 0 ? p.moveTo(x, y(v)) : p.lineTo(x, y(v));
    }
    c.drawPath(
      p,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ui.Color(colour),
    );
    final b =
        ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: 13, fontFamily: 'R'))
          ..pushStyle(ui.TextStyle(color: ui.Color(colour)))
          ..addText(name);
    c.drawParagraph(
      b.build()..layout(ui.ParagraphConstraints(width: w * 1.0)),
      ui.Offset(6, row),
    );
    row += 16;
  }
  return rec.endRecording().toImage(w, h);
}
