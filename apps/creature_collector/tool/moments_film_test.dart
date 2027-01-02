// Films the moments (how a fight ends and the small rewards) in the
// demo's own fight picture, a folder of PNGs for each:
// flutter test --enable-impeller --enable-flutter-gpu \
//   --dart-define=KIND=falling tool/moments_film_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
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
import 'package:creature_collector/src/scene/moments_view.dart';
import 'package:creature_collector/src/world/boxes.dart' show Wish;
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';

/// With STUB=true, effects that have not been exported yet are read as
/// empty ones (a first look at the moments while an export still runs).
Future<Uint8List> _read(String path) async {
  const stub = bool.fromEnvironment('STUB');
  if (!stub || File('assets/exports/$path').existsSync()) return exported(path);
  if (path.endsWith('catch_looks.json')) {
    return utf8.encode('{"effects":[],"looks":[],"elements":{}}');
  }
  if (path.endsWith('.vfx.json')) {
    return utf8.encode(
      '{"columns":1,"rows":1,"frameCount":1,"fps":1,"loop":false,'
      '"billboardMetres":1,"frameHeight":1,"frameWidth":1,"pivot":[0.5,0.5],'
      '"blend":"alpha"}',
    );
  }
  final rec = ui.PictureRecorder();
  ui.Canvas(rec);
  final img = await rec.endRecording().toImage(1, 1);
  final d = await img.toByteData(format: ui.ImageByteFormat.png);
  return d!.buffer.asUint8List();
}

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
    final onScreen = const [
      'allHealed',
      'thingReceived',
      'badge',
    ].contains(kind);
    // (The words' boxes, where they have been exported by now.)
    Hud? hud;
    try {
      hud = await Hud.load(exported);
    } on Object {
      hud = null;
    }
    final arena = await BattleView.load(_read, const [mine, theirs]);
    // (WORLD=true: over the walk, where the demo shows them; else over a
    // fight that stands still.)
    const world = bool.fromEnvironment('WORLD');
    final view = onScreen && world ? await WorldView.open(exported) : null;
    final s = view == null ? null : Session(view, arena);
    s?.shape(size, () => const []);
    arena.frame(
      size.width / size.height,
      hud == null ? const [] : Hud.battleBoxes(hud, size, ratio),
    );
    final moments = arena.moments!;
    BattlePlay? play;
    void step() {
      if (s != null) return s.advance(1 / 60, const Asked());
      play!.advance(1 / 60, const Wish());
    }

    Future<void> shot(String dir, int f) async {
      final bare = await renderer.renderImage(
        s?.scene ?? arena.scene,
        s?.camera ?? arena.camera,
        worldOptions.copyWith(drawDistance: 200, fog: false),
        width: w,
        height: h,
      );
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawImage(
          bare,
          ui.Offset.zero,
          ui.Paint()..colorFilter = tinted(s?.tint ?? (1, 1, 1)),
        )
        ..scale(ratio);
      if (hud == null) {
        MomentsView.paint(c, size);
      } else {
        HudPainter(
          hud,
          () => view?.world.box,
          () => play,
          () => s?.black ?? play?.black ?? 0,
          () => s?.time ?? 0,
          ratio,
          null,
          ValueNotifier(0),
        ).paint(c, size);
      }
      final img = await rec.endRecording().toImage(w, h);
      bare.dispose();
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/${f.toString().padLeft(3, '0')}.png')
          .writeAsBytesSync(d!.buffer.asUint8List());
      img.dispose();
    }

    for (final name in moments.of(kind)) {
      if (only.isNotEmpty && !only.split(',').contains(name)) continue;
      final dir = '$out/${name.replaceAll(' ', '_')}';
      Directory(dir).createSync(recursive: true);
      moments.chosen[kind] = name;
      var frames = 0;
      Future<void> film(double seconds, {bool Function()? until}) async {
        for (var f = 0; f < seconds * 20; f++) {
          for (var k = 0; k < 3; k++) {
            step();
          }
          await shot(dir, frames++);
          if (until?.call() ?? false) break;
        }
      }

      if (onScreen) {
        if (s == null) {
          play = BattlePlay(
            arena,
            Battle(Monster(mine, 7), Monster(theirs, 6), seed: 3),
            opening: const [],
          );
          for (var i = 0; i < 40; i++) {
            step();
          }
        }
        await film(0.3);
        moments.play(kind, name: name, thing: 'parcel');
        await film(3, until: () => !moments.busy);
        await film(0.3);
        continue;
      }
      final a = Monster(mine, 7), b = Monster(theirs, 6);
      final fight = Battle(a, b, seed: 3);
      play = BattlePlay(arena, fight, opening: const []);
      for (var i = 0; i < 40; i++) {
        step();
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
