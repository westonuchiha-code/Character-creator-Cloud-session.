// Films the test player playing a level: raw pictures for ffmpeg, and one
// PNG where STILL (seconds) says. --dart-define=LEVEL=1 SEED=3 FROM=0 FOR=20
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bomb_yard/src/game/hud.dart';
import 'package:bomb_yard/src/game/touch.dart';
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
  const ratio = int.fromEnvironment('RATIO100', defaultValue: 100) / 100;
  const withTouch = bool.fromEnvironment('TOUCH');
  const window = bool.fromEnvironment('WINDOW');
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
    const size = ui.Size(w / ratio, h / ratio);
    final hud = await Hud.load((p) => File('assets/exports/$p').readAsBytes());
    final touch = withTouch
        ? (await TouchControls.load(
            (p) => File('assets/exports/$p').readAsBytes(),
          ))
        : null;
    touch?.lay(size, ratio);
    view.frame(
      w / h,
      top: hud.heightOn(size, ratio) / size.height,
      bottom: withTouch ? TouchControls.bandOf(size) / size.height : 0,
    );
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
      final bare = await renderer.renderImage(
        view.scene,
        view.camera,
        RenderOptions.clean.copyWith(drawDistance: 200, fog: false),
        width: w,
        height: h,
      );
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)..drawImage(bare, ui.Offset.zero, ui.Paint());
      c.scale(ratio);
      hud.paint(
        c,
        size,
        ratio,
        game,
        window
            ? Panel(
                levels[number - 1].name,
                [goalOf(levels[number - 1])],
                ['Start'],
              )
            : null,
      );
      touch?.paint(c);
      final img = await rec.endRecording().toImage(w, h);
      bare.dispose();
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
