// Review pictures: she is played through the yard by a script and drawn
// as the game draws her. OUT=<folder>.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/hud.dart';
import 'package:wizard_school/src/game/input.dart';
import 'package:wizard_school/src/game/panel.dart';
import 'package:wizard_school/src/game/play_session.dart';
import 'package:wizard_school/src/game/touch.dart';

import '../test/support/files.dart';

const w = 640, h = 480;

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');

  test('shots', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final (s, hud) = await loadFromDisk();
    final shots = <ui.Image>[];
    Future<void> shot([Camera? from]) async {
      if (from != null) s.effects.advance(0, from);
      // (Drawn twice: the first may still be putting pictures up.)
      for (var i = 0; i < 2; i++) {
        final img = await renderer.renderImage(
          s.scene,
          from ?? s.camera.camera,
          s.options,
          width: w,
          height: h,
        );
        if (i == 1) shots.add(from == null ? await _withHud(img, hud, s) : img);
      }
    }

    void play(double seconds, Asked a) {
      for (var i = 0; i < (seconds * 60).round(); i++) {
        s.advance(1 / 60, a);
        hud.advance(1 / 60);
      }
    }

    Camera beside() => _beside(s);
    play(0.5, const Asked());
    await shot();
    play(0.62, const Asked(y: 1));
    await shot();
    await shot(beside());
    // On a phone and on the handheld, with the touch controls.
    final touch = await TouchControls.load(
      (f) => File('assets/exports/$f').readAsBytes(),
    );
    for (final (name, wide, high, ratio) in [
      ('phone', 2400, 1080, 2.625),
      ('handheld', 1240, 1080, 2.75),
    ]) {
      s.hero.placeAt(7.6, 14.7, face: 3.6);
      s.camera.snap(7.6, 0, 14.7, 3.6);
      play(0.5, const Asked());
      ui.Image? img;
      for (var i = 0; i < 2; i++) {
        img = await renderer.renderImage(
          s.scene,
          s.camera.camera,
          s.options,
          width: wide,
          height: high,
        );
      }
      final size = ui.Size(wide / ratio, high / ratio);
      touch
        ..canTalk = s.canTalk
        ..lay(size, ratio)
        ..down(1, ui.Offset(size.width * 0.16, size.height * 0.76))
        ..move(1, ui.Offset(size.width * 0.19, size.height * 0.66));
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)..drawImage(img!, ui.Offset.zero, ui.Paint());
      c.scale(ratio);
      hud.paint(c, size, s, ratio);
      touch.paint(c);
      touch.up(1);
      final done = await rec.endRecording().toImage(wide, high);
      final png = await done.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
    // The teacher.
    s.hero.placeAt(7.6, 14.7, face: 3.6);
    s.camera.snap(7.6, 0, 14.7, 3.6);
    play(0.5, const Asked());
    await shot();
    play(0.1, const Asked(talk: true));
    play(0.9, const Asked());
    await shot();
    play(1, const Asked());
    await shot();
    for (var i = 0; i < 9 && s.talk != null; i++) {
      play(0.05, const Asked(talk: true));
      play(0.05, const Asked());
    }
    // The spell.
    s.hero.placeAt(9.4, 14.6, face: 3.3);
    s.camera.snap(9.4, 0, 14.6, 3.3);
    play(0.4, const Asked());
    await shot();
    play(0.5, const Asked(cast: true));
    await shot(beside());
    play(0.6, const Asked(cast: true));
    play(0.14, const Asked());
    await shot(beside());
    play(0.1, const Asked());
    await shot();
    play(0.12, const Asked());
    await shot();
    play(0.25, const Asked());
    await shot();
    play(1, const Asked());
    // Up onto the first step, seen from beside.
    s.hero.placeAt(13, 8.6, face: math.pi);
    s.camera.snap(13, 0, 8.6, math.pi);
    play(0.35, const Asked(y: 1));
    play(0.2, const Asked(y: 1, jump: true));
    await shot(beside());
    play(0.3, const Asked(y: 1, jump: true));
    await shot(beside());
    await shot();
    play(0.35, const Asked(y: 1, jump: true));
    await shot(beside());
    // The way round, seen from where she stands.
    void at(double x, double z, double face) {
      s.hero.placeAt(x, z, face: face);
      s.camera.snap(x, s.hero.y, z, face);
      play(0.4, const Asked());
    }

    for (final (x, z, face) in const [
      (12.5, -4.75, math.pi),
      (10.5, -15.5, -math.pi / 2),
      (-9.0, -15.0, -math.pi / 2),
      (-13.0, -12.5, 0.0),
      (-14.0, 4.5, 0.0),
      (-12.5, 14.0, math.pi * 0.6),
      (0.5, 2.8, math.pi),
      (12.0, 0.0, -math.pi / 2),
    ]) {
      at(x, z, face);
      await shot();
    }

    // Up onto the high ledge.
    s.workings.blocks.firstWhere((b) => b.box.y < 1).box.z = 15.5;
    at(2, 15.4, 0);
    play(0.1, const Asked(y: 1));
    for (final wait in [0.55, 0.14, 0.18, 0.2, 0.25]) {
      play(wait, const Asked(y: 1, jump: true));
      await shot(beside());
    }
    await shot();

    // The short way, and the windows.
    at(-8, -11.8, 0.35);
    await shot();
    await shot(
      Camera(position: Vector3(-15, 9, -2), yaw: -1.5, pitch: -0.35, fov: 60),
    );
    s.run
      ..left = 42
      ..arrive(24);
    s.best = s.run;
    for (final p in [Panel.graded()..age = 3, Panel.paused()..age = 3]) {
      shots.add(await _withHud(shots[shots.length - 2], hud, s, p));
    }

    const across = 3;
    final rows = (shots.length / across).ceil();
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    for (final (i, img) in shots.indexed) {
      c.drawImage(
        img,
        ui.Offset((i % across) * (w + 6), (i ~/ across) * (h + 6)),
        ui.Paint(),
      );
    }
    final sheet = await rec.endRecording().toImage(
      across * (w + 6) - 6,
      rows * (h + 6) - 6,
    );
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    File('$out/yard.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print('gpu: ${renderer.onGpu}');
  });
}

Future<ui.Image> _withHud(ui.Image img, Hud hud, PlaySession s, [Panel? p]) {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)..drawImage(img, ui.Offset.zero, ui.Paint());
  hud.paint(c, ui.Size(w.toDouble(), h.toDouble()), s, 1, p);
  return rec.endRecording().toImage(w, h);
}

Camera _beside(PlaySession s) => Camera(
  position: Vector3(s.hero.x + 3.4, s.hero.y + 1.1, s.hero.z),
  yaw: math.pi / 2,
  pitch: -0.05,
  fov: 50,
);
