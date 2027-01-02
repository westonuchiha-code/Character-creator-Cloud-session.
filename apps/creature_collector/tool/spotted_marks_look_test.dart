/// Pictures of each spotted mark as the game draws it: a Warden of the road
/// sees you, by day and by night; the frames of each, for a moving picture.
/// flutter test --enable-impeller --enable-flutter-gpu
///   tool/spotted_marks_look_test.dart --dart-define=OUT=dir
///   (--dart-define=MARKS=spray,eye --dart-define=HOURS=10,23)
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/game/hud.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/spotted_mark_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/warden.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';
import '../test/support/player.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/spotted');
  const marks = String.fromEnvironment('MARKS');
  const hours = String.fromEnvironment('HOURS', defaultValue: '10,23');
  const w = 620, h = 540, ratio = 1.375;
  const size = ui.Size(w / ratio, h / ratio);

  test('spotted marks', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final hud = await Hud.load(exported);
    final arena = await BattleView.load(exported, const ['waterCrab']);
    final view = await WorldView.load(exported, of: placeFiles);
    expect(view.spottedMarks.ready, true);
    final s = Session(view, arena)
      ..shape(
        size,
        () => Hud.battleBoxes(hud, size, ratio),
        (p) => Hud.pageBoxes(hud, size, ratio, p),
      );
    Directory(out).createSync(recursive: true);

    Future<void> shot(String name) async {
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
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(d!.buffer.asUint8List());
    }

    Future<void> go(int n, {Player? p}) async {
      for (var i = 0; i < n; i++) {
        s.advance(
          1 / 60,
          p == null ? const Asked() : asPushed(p.play(1 / 60), s),
        );
        if (i % 10 == 0) await Future<void>.delayed(Duration.zero);
      }
    }

    final world = view.world
      ..story.you = 'Nico'
      ..story.momCalled = true
      ..story.journal = true
      ..goTo('lab_inside', 'start_0')
      ..picked('waterCrab')
      ..story.won = true
      ..team.mine[0] = Monster('waterCrab', 30);
    final wardens = [...world.people.whereType<Warden>()];
    final names = marks.isEmpty ? spottedMarkNames : marks.split(',');
    var n = 0;
    for (final mark in names) {
      for (final hour in hours.split(',').map(int.parse)) {
        final p = wardens[n++ % wardens.length];
        final night = hour < 6 || hour >= 20;
        world.clock.set(hour, 0);
        view.spottedMarks.use = mark;
        world.goTo('road_1', world.places['road_1']!.spots.first.name);
        p.goBack();
        final floor = world.place.solids;
        final d = p.sight - 0.8;
        final x = p.x + math.sin(p.facing) * d,
            z = p.z + math.cos(p.facing) * d;
        world.you
          ..x = x
          ..z = z
          ..y = floor.floorBelow(x, z, 60)!.y
          ..facing = p.facing + math.pi / 2;
        world.follower!.through(world.you);
        // (The camera has come along before they look up.)
        p.beaten = true;
        await go(90);
        p.beaten = false;
        final player = Player(world, [Rest(600)]);
        final tag = '${mark}_${night ? 'night' : 'day'}';
        // Every third frame, from a little before the mark to a little
        // after it.
        var k = 0, seen = -1, gone = -1;
        for (var i = 0; i < 240 && (gone < 0 || i < gone + 10); i++) {
          await go(1, p: player);
          if (seen < 0 && world.startled != null) seen = i;
          if (seen >= 0 && gone < 0 && !view.spottedMarks.playing) gone = i;
          if (seen < 0 ? i % 3 == 0 && i >= 18 : (i - seen) % 3 == 0) {
            await shot('${tag}_${(k++).toString().padLeft(2, '0')}');
          }
        }
        expect(seen, greaterThanOrEqualTo(0), reason: tag);
        // On to the fight, and out of it: they can see you again.
        final reader = Player(world, [Read(), Rest(600)]);
        for (var i = 0; i < 400 && world.fight == null; i++) {
          await go(10, p: reader);
        }
        world.fight = null;
        s.battle = null;
        await go(60);
        world.box = null;
        p.beaten = true;
        await go(30);
        world.box = null;
      }
    }
  }, timeout: const Timeout(Duration(minutes: 25)));
}
