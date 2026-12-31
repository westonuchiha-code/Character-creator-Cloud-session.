// Films the stand-in player: raw pictures for ffmpeg, and a PNG at each
// second named in STILL. --dart-define=SCENE=bedroom FROM=0 FOR=20
import 'dart:io';
import 'dart:ui' as ui;

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/game/battle_play.dart';
import 'package:creature_collector/src/game/hud.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/game/touch.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';
import '../test/support/player.dart';

final scenes = <String, List<Do> Function()>{
  'battle': () => [Rest(1000)],
  'bedroom': () => [
    Rest(1),
    LookAt('skCrt'),
    Read(),
    LookAt('apComputer'),
    Read(),
    Go(1, 0),
    Go(2.3, -1.2),
    LookAt('hmWallClock'),
    Read(),
    SetTo(7, 5),
    Pick('Yes'),
    Read(),
    Go(1.6, 0.2),
    Go(-1, 1.2, run: true),
    Rest(1),
  ],
};

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/film');
  const scene = String.fromEnvironment('SCENE', defaultValue: 'bedroom');
  const from = int.fromEnvironment('FROM');
  const length = int.fromEnvironment('FOR', defaultValue: 20);
  const stills = String.fromEnvironment('STILL');
  const w = int.fromEnvironment('W', defaultValue: 744);
  const h = int.fromEnvironment('H', defaultValue: 648);
  const ratio = int.fromEnvironment('RATIO100', defaultValue: 165) / 100;
  const withTouch = bool.fromEnvironment('TOUCH');
  const hour = int.fromEnvironment('HOUR', defaultValue: 9);
  const seed = int.fromEnvironment('SEED', defaultValue: 3);
  const picks = String.fromEnvironment('PICKS', defaultValue: '0');
  const fps = 20;

  test('film', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final view = await WorldView.load(exported);
    view.world.clock.set(hour, 0);
    final s = Session(view);
    final player = Player(view.world, scenes[scene.split('-').first]!());
    final fighter = Fighter([for (final p in picks.split(',')) int.parse(p)]);
    final hud = await Hud.load(exported);
    const size = ui.Size(w / ratio, h / ratio);
    final touch = withTouch ? await TouchControls.load(exported) : null;
    touch?.lay(size, ratio);
    final band = withTouch ? TouchControls.bandOf(size) : 0.0;
    final tall = size.height - band;
    if (scene.startsWith('battle')) {
      final kinds = scene.split('-').sublist(1);
      final fight = await BattleView.load(exported, kinds);
      s.battle = BattlePlay(
        fight,
        Battle(Monster(kinds[0], 5), Monster(kinds[1], 5), seed: seed),
        opening: ['Your rival sends out ${Monster(kinds[1], 5).name}!'],
      );
    }
    s.shape(size.width / tall);
    Directory(out).createSync(recursive: true);
    final raw = File('$out/film.rgba').openSync(mode: FileMode.write);
    final wanted = {
      for (final t in stills.split(','))
        if (t.isNotEmpty) (double.parse(t) * fps).round(),
    };
    for (var f = 0; f < (from + length) * fps; f++) {
      if (player.done || (s.battle?.done ?? false)) {
        // ignore: avoid_print
        print('done at ${(f / fps).toStringAsFixed(1)} s');
        break;
      }
      for (var k = 0; k < 3; k++) {
        if (s.battle case final b?) {
          s.advance(1 / 60, fighter.play(b, 1 / 60));
        } else {
          s.advance(1 / 60, player.play(1 / 60));
        }
      }
      if (f < from * fps && !wanted.contains(f)) continue;
      final bare = await renderer.renderImage(
        s.scene,
        s.camera,
        worldOptions.copyWith(drawDistance: 200, fog: false),
        width: w,
        height: (tall * ratio).round(),
      );
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawImage(
          bare,
          ui.Offset.zero,
          ui.Paint()..colorFilter = tinted(view.tint),
        );
      c.scale(ratio);
      final picture = ui.Size(size.width, tall);
      HudPainter(
        hud,
        () => view.world.box,
        () => s.battle,
        () => s.black,
        () => s.time,
        ratio,
        ValueNotifier(0),
      ).paint(c, picture);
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
  }, timeout: const Timeout(Duration(minutes: 8)));
}
