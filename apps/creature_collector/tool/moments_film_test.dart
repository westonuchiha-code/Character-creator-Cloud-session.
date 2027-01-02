// Films the moments (how a fight ends and the small rewards) in the
// demo's own fight picture, a folder of PNGs for each:
// flutter test --enable-impeller --enable-flutter-gpu \
//   --dart-define=KIND=falling tool/moments_film_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/game/battle_play.dart';
import 'package:creature_collector/src/game/hud.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';

void main() {
  const kind = String.fromEnvironment('KIND', defaultValue: 'falling');
  const only = String.fromEnvironment('NAMES');
  const out = String.fromEnvironment('OUT', defaultValue: 'build/moments');
  const mine = String.fromEnvironment('MINE', defaultValue: 'fireCat');
  const theirs = String.fromEnvironment('THEIRS', defaultValue: 'waterCrab');
  const w = 620, h = 540, ratio = 1.375;
  const size = ui.Size(w / ratio, h / ratio);

  test('moments', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final hud = await Hud.load(exported);
    final arena = await BattleView.load(exported, const [mine, theirs]);
    final view = await WorldView.open(exported);
    final s = Session(view, arena)
      ..shape(size, () => Hud.battleBoxes(hud, size, ratio));
    final moments = arena.moments!;

    Future<void> shot(String dir, int f) async {
      final bare = await renderer.renderImage(
        s.scene,
        s.camera,
        worldOptions.copyWith(drawDistance: 200, fog: s.scene.fogNear < 100),
        width: w,
        height: h,
      );
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawImage(
          bare,
          ui.Offset.zero,
          ui.Paint()..colorFilter = tinted(s.tint),
        )
        ..scale(ratio);
      HudPainter(
        hud,
        () => view.world.box,
        () => s.battle,
        () => s.black,
        () => s.time,
        ratio,
        null,
        ValueNotifier(0),
      ).paint(c, size);
      final img = await rec.endRecording().toImage(w, h);
      bare.dispose();
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/${f.toString().padLeft(3, '0')}.png')
          .writeAsBytesSync(d!.buffer.asUint8List());
      img.dispose();
    }

    final onScreen = const [
      'allHealed',
      'thingReceived',
      'badge',
    ].contains(kind);
    for (final name in moments.of(kind)) {
      if (only.isNotEmpty && !only.split(',').contains(name)) continue;
      final dir = '$out/${name.replaceAll(' ', '_')}';
      Directory(dir).createSync(recursive: true);
      moments.chosen[kind] = name;
      var frames = 0;
      Future<void> film(double seconds, {bool Function()? until}) async {
        for (var f = 0; f < seconds * 20; f++) {
          for (var k = 0; k < 3; k++) {
            s.advance(1 / 60, const Asked());
          }
          await shot(dir, frames++);
          if (until?.call() ?? false) break;
        }
      }

      if (onScreen) {
        // Over the walk, where the demo shows them.
        s.battle = null;
        await film(0.3);
        moments.play(kind, name: name, thing: 'parcel');
        await film(3, until: () => !moments.busy);
        await film(0.3);
        continue;
      }
      final a = Monster(mine, 7), b = Monster(theirs, 6);
      final fight = Battle(a, b, seed: 3);
      s.battle = BattlePlay(arena, fight, opening: const []);
      for (var i = 0; i < 40; i++) {
        s.advance(1 / 60, const Asked());
      }
      final move = moves[a.moveIds.first]!;
      arena.show(switch (kind) {
        'lastHit' => [
          Used(Side.mine, move),
          Hurt(Side.theirs, 9, 0),
          const Fainted(Side.theirs),
        ],
        'falling' => [const Fainted(Side.theirs)],
        'levelUp' => [
          Rose(Side.mine, a, 8, const [('Health', 27, 3)]),
        ],
        _ => [Knows(Side.mine, a, move)],
      });
      await film(7, until: () => !arena.busy && !moments.busy);
      await film(0.4);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
