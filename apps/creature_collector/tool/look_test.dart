/// Pictures as the game draws them: every monster's page (WHAT=monsters), and
/// each Warden of the road as they spot you, speak and fight (WHAT=wardens).
/// flutter test --enable-impeller --enable-flutter-gpu tool/look_test.dart
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/journal.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/move_looks.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/battle/team.dart';
import 'package:creature_collector/src/game/hud.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/warden.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';
import '../test/support/player.dart';

void main() {
  const what = String.fromEnvironment('WHAT', defaultValue: 'monsters');
  const out = String.fromEnvironment('OUT', defaultValue: 'build/look');
  const hour = int.fromEnvironment('HOUR', defaultValue: 10);
  const w = 620, h = 540, ratio = 1.375;
  const size = ui.Size(w / ratio, h / ratio);

  test('look', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final hud = await Hud.load(exported);
    final arena = await BattleView.load(exported, const ['waterCrab']);
    final view = what == 'monsters'
        ? await WorldView.open(exported)
        : await WorldView.load(exported, of: placeFiles);
    view.world.clock.set(hour, 0);
    final s = Session(view, arena)
      ..shape(
        size,
        () => Hud.battleBoxes(hud, size, ratio),
        (p) => Hud.pageBoxes(hud, size, ratio, p),
      );
    Directory(out).createSync(recursive: true);

    Future<ui.Image> shot() async {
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
      return rec.endRecording().toImage(w, h);
    }

    Future<void> sheet(String name, List<ui.Image> all, int across) async {
      const cw = w * 0.6, ch = h * 0.6;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      for (final (i, img) in all.indexed) {
        c.drawImageRect(
          img,
          const ui.Rect.fromLTWH(0, 0, w * 1.0, h * 1.0),
          ui.Rect.fromLTWH((i % across) * cw, (i ~/ across) * ch, cw, ch),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
      }
      final img = await rec.endRecording().toImage(
        (cw * across).round(),
        (ch * (all.length / across).ceil()).round(),
      );
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(d!.buffer.asUint8List());
    }

    /// Goes on for [n] frames, those that are still to be read waited for.
    Future<void> go(int n, {Player? p, Fighter? f}) async {
      for (var i = 0; i < n; i++) {
        final b = s.battle;
        if (b != null && f != null) {
          s.advance(1 / 60, f.play(b, 1 / 60));
        } else {
          s.advance(
            1 / 60,
            p == null ? const Asked() : asPushed(p.play(1 / 60), s),
          );
        }
        if (i % 10 == 0) await Future<void>.delayed(Duration.zero);
      }
    }

    if (what == 'monsters') {
      final all = <ui.Image>[];
      for (final k in Journal.all) {
        await arena.fetch({(Side.mine, k)});
        view.world.box = Reading(k, whole: true, then: () {});
        await go(40);
        all.add(await shot());
        view.world.box = null;
        await go(3);
      }
      for (var i = 0; i < all.length; i += 15) {
        await sheet(
          'monsters_${i ~/ 15}',
          all.sublist(i, math.min(all.length, i + 15)),
          3,
        );
      }
      return;
    }
    if (what == 'bag') {
      // The bag and the shop, with the hand on a few of the things.
      final w = view.world
        ..story.momCalled = true
        ..goTo('town', 'lab_door_out')
        ..black = 0;
      items.keys.take(Team.kindsMost).forEach(w.team.put);
      await go(60);
      final shots = <ui.Image>[];
      await go(1);
      s.advance(1 / 60, const Asked(menu: true));
      await go(3);
      final menu = w.box! as Choosing;
      menu.chosen = menu.choices.indexOf(World.bag);
      s.advance(1 / 60, const Asked(use: true));
      await go(3);
      for (final i in const [3, 22, 30, 38, 42, 47]) {
        (w.box! as Listing).chosen = i;
        await go(3);
        shots.add(await shot());
      }
      return sheet('bag', shots, 3);
    }
    if (what == 'catch') {
      // In, and out again, in a fight: a few moments of each.
      final w = view.world
        ..story.momCalled = true
        ..story.won = true;
      for (final (n, kind) in const [
        'fireCat', 'waterCrab', 'poisonMushroom', 'butterflyFairy', //
      ].indexed) {
        w
          ..goTo('road_1', 'start_0')
          ..box = null;
        final mine = Monster('hoodedRat', 20), next = Monster(kind, 20);
        w.team.mine
          ..clear()
          ..addAll([mine, next]);
        w.fight = (
          mine: mine,
          theirs: Monster(kind, 20),
          wild: true,
          warden: null,
          others: const [],
        );
        while (s.battle == null || s.battle!.view.busy || s.black > 0) {
          await go(1);
        }
        await arena.fetch({
          for (final k in [kind, 'hoodedRat'])
            for (final side in Side.values) (side, k),
        });
        final b = s.battle!.battle;
        final shots = <ui.Image>[];
        // A throw it breaks out of, then yours changed for the next.
        arena.show([Thrown(Side.theirs, items['ball']!, 1, kept: false)]);
        for (var i = 0; arena.busy; i++) {
          await go(1);
          if (i % 22 == 10 && shots.length < 12) shots.add(await shot());
        }
        arena.show(b.send(next).whereType<Sent>().toList());
        for (var i = 0; arena.busy && shots.length < 20; i++) {
          await go(1);
          if (i % 30 == 15) shots.add(await shot());
        }
        await sheet('catch_$n', shots, 4);
        s.battle = null;
      }
      return;
    }
    if (what == 'hits') {
      // An attack of each type, as it lands.
      final w = view.world
        ..story.momCalled = true
        ..story.won = true;
      final shots = <ui.Image>[];
      for (final (who, id) in const [
        ('fireCat', 'cinder'), ('waterCrab', 'brineJet'), //
        ('tabbyKitten', 'jolt'), ('waterCrab', 'frostBeam'),
        ('poisonMushroom', 'creeper'), ('stoneScorpion', 'stoneThrow'),
        ('butterflyFairy', 'gust'), ('butterflyFairy', 'mindPress'),
        ('blackCat', 'shadeBall'), ('blackCat', 'bite'),
        ('poisonMushroom', 'sludge'), ('hoodedRat', 'headbutt'),
      ]) {
        w
          ..goTo('road_1', 'start_0')
          ..box = null;
        final mine = Monster(who, 60, knows: [id]);
        w.team.mine
          ..clear()
          ..add(mine);
        w.fight = (
          mine: mine,
          theirs: Monster('meatCube', 50, knows: const ['stare']),
          wild: true,
          warden: null,
          others: const [],
        );
        final f = Fighter([0]);
        // (Seen where most is going on, after your move was named.)
        ui.Image? best;
        var most = -1, since = -1;
        for (var i = 0; i < 2400 && since < 30; i++) {
          await go(1, f: f);
          final b = s.battle;
          if (b == null || mine.left[0] == moves[id]!.uses) continue;
          if (most >= 0 && b.view.effects > most && since < 0) since = 0;
          if (most < 0) most = b.view.effects;
          if (since >= 0 && ++since == 16) best = await shot();
        }
        shots.add(best ?? await shot());
        s.battle = null;
        if (best == null) print('$id: nothing seen');
      }
      return sheet('hits', shots, 4);
    }
    if (what == 'attacks') {
      // Attacks as they are played in a fight: MOVES=who:move:target,...
      // Every fifth picture of each into OUT/<n>_<move>/, smaller, for a
      // GIF, and a strip of six moments of each (attacks_<k>.png).
      const list = String.fromEnvironment('MOVES');
      final w = view.world
        ..story.momCalled = true
        ..story.won = true;
      final strips = <ui.Image>[];
      Future<ui.Image> half(ui.Image img) {
        final rec = ui.PictureRecorder();
        ui.Canvas(rec).drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, img.width * 1.0, img.height * 1.0),
          ui.Rect.fromLTWH(0, 0, img.width * 0.7, img.height * 0.7),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        return rec.endRecording().toImage(
          (img.width * 0.7).round(),
          (img.height * 0.7).round(),
        );
      }

      for (final (n, one) in list.split(',').indexed) {
        // (A fourth part: which of the look's alternates, 1 the first.)
        final [who, id, target, ...more] = one.split(':');
        final alt = more.isEmpty ? 0 : int.parse(more.single);
        w
          ..goTo('road_1', 'start_0')
          ..box = null;
        final mine = Monster(who, 60, knows: [id]);
        w.team.mine
          ..clear()
          ..add(mine);
        w.fight = (
          mine: mine,
          theirs: Monster(target, 60, knows: const ['stare']),
          wild: true,
          warden: null,
          others: const [],
        );
        while (s.battle == null || s.battle!.view.busy || s.black > 0) {
          await go(1);
        }
        await arena.fetch({(Side.mine, who), (Side.theirs, target)});
        await arena.effectsReady;
        final move = moves[id]!;
        arena.lookTurn[move.name] = alt - 1;
        final their = arena.battle.monster(Side.theirs);
        final hits = move.hits?.$2 ?? 1;
        final turn = <Happening>[
          if (readyLooks.containsKey(move.name))
            Notes(Side.mine, Note.readies, move: move),
          Used(Side.mine, move),
          if (move.strikes)
            for (var k = 1; k <= hits; k++)
              Hurt(
                Side.theirs,
                their.maxHp ~/ 8,
                their.hp - their.maxHp * k ~/ 8,
              ),
        ];
        final dir = Directory(
          '$out/${n.toString().padLeft(2, '0')}_${move.name.replaceAll(' ', '-')}'
          '${alt == 0 ? '' : '-($alt)'}',
        )..createSync(recursive: true);
        final seen = <ui.Image>[];
        arena.show(turn);
        for (var i = 0; arena.busy && i < 600; i++) {
          await go(1);
          if (i % 5 != 0) continue;
          final img = await half(await shot());
          final d = await img.toByteData(format: ui.ImageByteFormat.png);
          File('${dir.path}/${(i ~/ 5).toString().padLeft(3, '0')}.png')
              .writeAsBytesSync(d!.buffer.asUint8List());
          seen.add(img);
        }
        // (Six moments of it, from when it is named to when it is over.)
        final from = seen.length > 14 ? 8 : 0;
        for (var k = 0; k < 6; k++) {
          strips.add(seen[from + (seen.length - 1 - from) * k ~/ 5]);
        }
        s.battle = null;
      }
      Future<void> strip(String name, List<ui.Image> all) async {
        final cw = all.first.width, ch = all.first.height;
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec);
        for (final (i, img) in all.indexed) {
          c.drawImage(
            img,
            ui.Offset((i % 6) * cw * 1.0, (i ~/ 6) * ch * 1.0),
            ui.Paint(),
          );
        }
        final img = await rec.endRecording().toImage(
          cw * 6,
          ch * (all.length / 6).ceil(),
        );
        final d = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(d!.buffer.asUint8List());
      }

      for (var i = 0; i < strips.length; i += 36) {
        await strip(
          'attacks_${i ~/ 36}',
          strips.sublist(i, math.min(strips.length, i + 36)),
        );
      }
      return;
    }
    if (what == 'spots') {
      final w = view.world
        ..story.momCalled = true
        ..story.parcel = true
        ..story.won = true;
      // As you come in at each door.
      final shots = <ui.Image>[];
      for (final id in const [
        'store_inside',
        'heal_inside',
        'home_downstairs',
      ]) {
        w.goTo(
          id,
          w.places[id]!.spots
              .firstWhere((s) => s.name.startsWith('start'))
              .name,
        );
        for (final n in const [1, 15, 30]) {
          await go(n);
          shots.add(await shot());
        }
      }
      // North out of the town, and up the road.
      for (final (id, x, z) in const [
        ('town', -1.0, -45.0), ('town', -1.0, -60.0), ('road_1', 0.0, 95.0), //
        ('road_1', 0.0, -80.0),
        ('road_1', 0.0, -90.0),
        ('town_2', 0.0, 50.0), //
      ]) {
        final place = w.places[id]!;
        w.goTo(id, place.spots.first.name);
        w.you
          ..x = x
          ..z = z
          ..y = place.solids.floorBelow(x, z, 60)?.y ?? 0
          ..facing = math.pi;
        await go(90);
        shots.add(await shot());
      }
      return sheet('spots', shots, 3);
    }
    final world = view.world
      ..story.you = 'Nico'
      ..story.momCalled = true
      ..story.journal = true
      ..goTo('lab_inside', 'start_0')
      ..picked('waterCrab')
      ..story.won = true
      ..team.mine[0] = Monster('waterCrab', 30);
    for (final (n, p) in [...world.people.whereType<Warden>()].indexed) {
      world.goTo('road_1', world.places['road_1']!.spots.first.name);
      final floor = world.place.solids;
      final d = p.sight - 0.8;
      final x = p.x + math.sin(p.facing) * d, z = p.z + math.cos(p.facing) * d;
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
      final all = <ui.Image>[];
      await go(36, p: player);
      all.add(await shot());
      for (var i = 0; i < 60 && world.box == null; i++) {
        await go(10, p: player);
      }
      await go(90);
      all.add(await shot());
      final reader = Player(world, [Read(), Rest(600)]);
      for (var i = 0; i < 400 && s.battle == null; i++) {
        await go(10, p: reader);
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await go(150);
      all.add(await shot());
      await sheet('warden_${n + 1}', all, 3);
      final fighter = Fighter([0]);
      for (var i = 0; i < 900 && s.battle != null; i++) {
        await go(10, f: fighter);
      }
      p.beaten = true;
      world.box = null;
      await go(60);
      world.box = null;
      world.team.rest();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
