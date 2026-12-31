// Stills of the street from set places, for a before and after: the
// shops, the houses, the alleys, the backyards, the busy street.
// OUT=<folder>, NAME=<file>: a sheet of them.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';
import '../test/support/street_player.dart';

/// Where she runs through, one after the other, and how long after setting
/// off for the next the picture is taken.
const _shots = [
  ('start', 0.8),
  ('shops', 0.9),
  ('second alley', 0.9),
  ('yard behind', 0.8),
  ('next street', 1.2),
  ('backyards', 0.6),
  ('second yard', 0.6),
  ('last yard', 0.6),
  ('busy street', 0.9),
];

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');
  const name = String.fromEnvironment('NAME', defaultValue: 'look');
  const w = 640, h = 480;
  test('look', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final (s, hud) = await loadStreetFromDisk();
    final p = StreetPlayer(s);
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    var n = 0;
    Future<void> shot() async {
      final img = await renderer.renderImage(
        s.scene,
        s.camera.camera,
        s.options,
        width: w,
        height: h,
      );
      c.drawImage(
        img,
        ui.Offset(n % 3 * w * 1.0, n ~/ 3 * h * 1.0),
        ui.Paint(),
      );
      n++;
    }

    void on(double x, double z, double seconds) => p.to(x, z, seconds: seconds);
    p.to(27, 58.6);
    on(47, 49.8, _shots[0].$2);
    await shot();
    p.to(47, 49.8);
    on(59.8, 48.6, _shots[1].$2);
    await shot();
    p.to(59.8, 48.6);
    on(59.8, 38.5, _shots[2].$2);
    await shot();
    p
      ..to(59.8, 38.5)
      ..to(65.7, 29.5);
    on(65.7, 19.5, _shots[3].$2);
    await shot();
    p.to(65.7, 19.5);
    on(80.5, 9.8, _shots[4].$2);
    await shot();
    p
      ..to(80.5, 9.8)
      ..to(89.5, 8)
      ..to(89.5, -3);
    on(82, -4, _shots[5].$2);
    await shot();
    p
      ..to(82, -4)
      ..over(78, -4);
    on(70, -4, _shots[6].$2);
    await shot();
    p
      ..to(70, -4)
      ..over(66, -4)
      ..to(58, -4)
      ..over(54, -4);
    on(46, -4, _shots[7].$2);
    await shot();
    p
      ..to(46, -4)
      ..over(42, -4)
      ..to(35.7, -13)
      ..to(35.7, -23.5);
    on(24, -31, _shots[8].$2);
    await shot();
    expect(hud, isNotNull);
    final img = await rec.endRecording().toImage(3 * w, 3 * h);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}
