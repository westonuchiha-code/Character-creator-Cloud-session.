// Close pictures of the street's people and animals as the game shows
// them, in a sheet. OUT=<folder>.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/street_story.dart' show planX, planZ;
import 'package:wizard_school/src/sim/street_life.dart';

import '../test/support/files.dart';
import '../test/support/street_player.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');
  test('close', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final (s, _) = await loadStreetFromDisk();
    final p = StreetPlayer(s);
    const w = 480, h = 400;
    final shots = <ui.Image>[];
    Future<void> shot(
      double x,
      double y,
      double z,
      double from, {
      double back = 1.6,
      double pitch = -0.1,
    }) async {
      final dx = math.sin(from), dz = math.cos(from);
      final cam = Camera(
        position: Vector3(x + dx * back, y - pitch * back, z + dz * back),
        yaw: from,
        pitch: pitch,
        fov: 45,
        near: 0.05,
      );
      s.girl.root.visible = true;
      for (var i = 0; i < 2; i++) {
        final img = await renderer.renderImage(
          s.scene,
          cam,
          s.options,
          width: w,
          height: h,
        );
        if (i == 1) shots.add(img);
      }
    }

    final hero = s.hero;
    p.wait(0.5);
    await shot(hero.x, 1.2, hero.z, hero.facing + 0.5, back: 1.1);
    await shot(hero.x, 1.2, hero.z, hero.facing + 1.5, back: 1.1);
    p.to(27, 58.6);
    p.to(41.7, 49.5);
    await shot(hero.x, 1.0, hero.z, hero.facing + 0.6, back: 2);
    p.to(41.7, 47.6);
    p.wait(0.6);
    final d = s.dogs.dogs.first;
    await shot(d.x, 0.5, d.z, 0.3, back: 2.2, pitch: -0.2);
    p
      ..to(47, 49.8)
      ..to(59.8, 48.6)
      ..to(59.8, 39.9)
      ..wait(0.2);
    final cat = s.cat;
    await shot(cat.x, cat.y + 0.1, cat.z, cat.facing + 0.6, back: 1.6);
    for (var i = 0; i < 300 && cat.does != CatDoes.leaps; i++) {
      p.wait(0.01);
    }
    for (var i = 0; i < 4; i++) {
      p.wait(0.13);
      await shot(cat.x, cat.y + 0.1, cat.z, cat.facing + 1.2, back: 2.2);
    }
    p
      ..wait(2.5)
      ..to(61.5, 33)
      ..to(65.7, 27);
    final man = s.man;
    for (var i = 0; i < 3; i++) {
      p.wait(0.35);
      await shot(man.x, 1.1, man.z, man.facing + 0.4 + i * 0.7, back: 2.4);
    }
    for (var i = 0; i < 400 && !man.upset; i++) {
      p.to(man.x + planX, man.z + planZ, seconds: 0.02);
    }
    // ignore: avoid_print
    print('man ${man.x + planX}, ${man.z + planZ} fall ${man.fall?.facing}');
    for (var i = 0; i < 4; i++) {
      await shot(man.x + 1, 0.6, man.z + 0.8, 1.9, back: 3.6, pitch: -0.3);
      p.wait(i == 2 ? 2 : 0.45);
    }
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    for (final (i, img) in shots.indexed) {
      c.drawImage(
        img,
        ui.Offset(i % 4 * (w + 4.0), i ~/ 4 * (h + 4.0)),
        ui.Paint(),
      );
    }
    final sheet = await rec.endRecording().toImage(
      4 * (w + 4),
      (shots.length + 3) ~/ 4 * (h + 4),
    );
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    File('$out/close.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 4)));
}
