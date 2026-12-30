// Films the test player playing a level: raw pictures for ffmpeg, and one
// PNG where STILL (seconds) says. --dart-define=LEVEL=1 SEED=3 FROM=0 FOR=20
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bomb_yard/src/scene/game_view.dart';
import 'package:bomb_yard/src/sim/game.dart';
import 'package:bomb_yard/src/sim/level.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/bot.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/film');
  const number = int.fromEnvironment('LEVEL', defaultValue: 1);
  const seed = int.fromEnvironment('SEED', defaultValue: 3);
  const from = int.fromEnvironment('FROM');
  const length = int.fromEnvironment('FOR', defaultValue: 20);
  const stills = String.fromEnvironment('STILL');
  const w = int.fromEnvironment('W', defaultValue: 620);
  const h = int.fromEnvironment('H', defaultValue: 540);
  const fps = 20;

  test('film', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final view = await GameView.load(
      (p) => File('assets/exports/$p').readAsBytes(),
    );
    final game = Game(Level.shuffled(levels[number - 1], seed));
    final bot = Bot(game);
    await view.show(game);
    view.frame(w / h);
    Directory(out).createSync(recursive: true);
    final raw = File('$out/film.rgba').openSync(mode: FileMode.write);
    final wanted = {
      for (final s in stills.split(','))
        if (s.isNotEmpty) (double.parse(s) * fps).round(),
    };
    for (var f = 0; f < (from + length) * fps; f++) {
      for (var k = 0; k < 3; k++) {
        final a = bot.play();
        game.advance(1 / 60, x: a.x, z: a.z, bomb: a.bomb);
        view.advance(1 / 60);
        for (final e in game.events) {
          if (e is! Lit) {
            // ignore: avoid_print
            print('${(f / fps).toStringAsFixed(1)} s: ${e.runtimeType}');
          }
        }
      }
      if (f < from * fps && !wanted.contains(f)) continue;
      final img = await renderer.renderImage(
        view.scene,
        view.camera,
        RenderOptions.clean.copyWith(drawDistance: 200, fog: false),
        width: w,
        height: h,
      );
      if (f >= from * fps) {
        final d = await img.toByteData();
        raw.writeFromSync(d!.buffer.asUint8List());
      }
      if (wanted.contains(f)) {
        final d = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/${(f / fps).toStringAsFixed(1)}.png')
            .writeAsBytesSync(d!.buffer.asUint8List());
      }
      img.dispose();
    }
    raw.closeSync();
    // ignore: avoid_print
    print('${game.state} at ${game.time.toStringAsFixed(1)} s');
  }, timeout: const Timeout(Duration(minutes: 8)));
}
