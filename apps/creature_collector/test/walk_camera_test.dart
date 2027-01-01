import 'dart:math' as math;

import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/game/touch.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/walk_camera.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/people.dart';
import 'package:creature_collector/src/world/walker.dart';
import 'package:flutter/widgets.dart' show Offset, Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

/// The camera is in the open, in the room, and sees you.
void seesYou(Session s, String when) {
  final w = s.world, you = w.you, c = s.camera.position, p = w.place;
  // (A fence of open bars it looks through.)
  final open = p.solids.sight(you.x, you.y + 1.4, you.z, c.x, c.y, c.z);
  expect(open, greaterThan(0.98), reason: 'something between $when');
  if (!p.outdoor) {
    expect(c.x.abs(), lessThan((p.extras['width']! as num) / 2), reason: when);
    expect(c.z.abs(), lessThan((p.extras['depth']! as num) / 2), reason: when);
    expect(c.y, lessThan(p.extras['height']! as num), reason: when);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Session s;
  setUpAll(() async {
    if (!haveExports) return;
    s = Session(
      await WorldView.load(exported),
      await BattleView.load(exported, partners),
    )..shape(const Size(412, 612), () => const []);
  });
  void clear() {
    s.world
      ..box = null
      ..ringing = null
      ..black = 0
      ..story.momCalled = true
      ..story.clockSet = true
      ..story.parcel = true
      ..story.journal = true;
  }

  test('it never goes through a wall, nor leaves a room', () {
    final luck = math.Random(3);
    for (final (id, at) in const [
      ('home_bedroom', 'start_0'),
      ('home_downstairs', 'start_1'),
      ('home_downstairs', 'start_0'),
      ('lab_inside', 'start_0'),
      ('road_1', 'start_0'),
      ('road_1', 'chest_0'),
      ('road_1', 'npc_1'),
      ('town', 'home_door_out'),
      ('town', 'neighbour_door_out'),
      ('town', 'lab_door_out'),
      ('town', 'rival_door_out'),
      ('rival_house', 'start_1'),
      ('rival_house', 'start_0'),
      ('rival_bedroom', 'start_0'),
      ('gamer_house', 'start_0'),
      ('neighbour_house', 'start_0'),
      ('couple_house', 'start_0'),
      ('couple_bedroom', 'start_0'),
    ]) {
      clear();
      s.world.goTo(id, at);
      var a = const Asked();
      for (var i = 0; i < 60 * 40; i++) {
        if (i % 45 == 0) {
          final to = luck.nextDouble() * math.pi * 2;
          a = Asked(
            x: math.cos(to),
            z: math.sin(to),
            run: luck.nextBool(),
            lookX: luck.nextInt(4) == 0 ? luck.nextDouble() * 2 - 1 : 0,
            lookY: luck.nextInt(4) == 0 ? luck.nextDouble() * 2 - 1 : 0,
          );
        }
        if (s.world.box != null) s.world.box = null;
        s.advance(1 / 60, a);
        seesYou(s, 'in ${s.world.place.id} from $at, step $i');
      }
    }
  }, skip: haveExports ? false : noExports);

  test('out of a door it looks from the street at you and the house', () {
    for (final door in [
      'home_door',
      'lab_door',
      'neighbour_door',
      'rival_door',
    ]) {
      clear();
      s.world.goTo('town', '${door}_out');
      s.advance(1 / 60, const Asked());
      final you = s.world.you, c = s.camera.position;
      final d = s.world.place.spot(door)!;
      // (It is on the side away from the door, looking that way.)
      final out = (c.x - you.x) * -d.dx + (c.z - you.z) * -d.dz;
      expect(out, greaterThan(1.5), reason: door);
      expect(s.view.walking.distance, greaterThan(2.5), reason: door);
    }
  }, skip: haveExports ? false : noExports);

  test('a stick held through a door keeps you going the same way', () {
    clear();
    s.world.goTo('home_downstairs', 'start_1');
    for (var i = 0; i < 5; i++) {
      s.advance(1 / 60, const Asked());
    }
    // Held toward the door, as the camera sees it, until well outside.
    final h = s.heading;
    final a = Asked(x: -math.sin(h), z: math.cos(h));
    for (var i = 0; i < 60 * 9; i++) {
      s.advance(1 / 60, a);
      if (s.world.place.id == 'town') {
        final d = s.world.place.spot('home_door_out')!;
        expect(wrap(s.world.you.facing - d.facing).abs(), lessThan(0.2));
      }
    }
    expect(s.world.place.id, 'town');
    expect(
      wrap(s.world.you.facing + math.pi - s.view.walking.yaw).abs() < 0.1,
      true,
    );
  }, skip: haveExports ? false : noExports);

  test('up is where the camera looks, and the player turns it', () {
    clear();
    s.world.goTo('town', 'start_0');
    for (final turns in [0.0, 1.0, -1.0]) {
      for (var i = 0; i < 40; i++) {
        s.advance(1 / 60, Asked(lookX: turns));
      }
      final was = s.view.walking.yaw;
      for (var i = 0; i < 30; i++) {
        s.advance(1 / 60, const Asked(z: -1));
      }
      expect(wrap(s.world.you.facing - was - math.pi).abs(), lessThan(0.05));
      // (Left alone just after it was turned, and never by itself when you
      // run straight on.)
      expect(wrap(s.view.walking.yaw - was).abs(), lessThan(0.02));
    }
    final was = s.view.walking.yaw;
    s.advance(1 / 60, const Asked(dragX: 100));
    expect(wrap(was - s.view.walking.yaw), closeTo(0.65, 0.01));
  }, skip: haveExports ? false : noExports);

  test('it comes round behind you as you run across', () {
    clear();
    s.world.goTo('town', 'start_0');
    s.world.you = Walker(s.world.place.solids, x: 0, y: 0, z: 12, facing: 0);
    for (var i = 0; i < 100; i++) {
      s.advance(1 / 60, const Asked());
    }
    final was = s.view.walking.yaw;
    for (var i = 0; i < 60; i++) {
      s.advance(1 / 60, const Asked(x: 1, run: true));
    }
    expect(wrap(was - s.view.walking.yaw), greaterThan(0.8));
  }, skip: haveExports ? false : noExports);

  test(
    'a finger beside the buttons turns it, one on a button does not',
    () async {
      final t = await TouchControls.load(exported);
      t.lay(const Size(412, 900), 2.6);
      t
        ..down(1, const Offset(300, 200))
        ..move(1, const Offset(340, 190));
      var a = t.ask();
      expect((a.dragX, a.dragY), (40.0, -10.0));
      expect(t.ask().dragX, 0);
      t
        ..up(1)
        ..move(1, const Offset(100, 100));
      expect(t.ask().dragX, 0);
      // (While the stick is held, too.)
      final stick = t.centreOf(TouchControl.stick);
      t
        ..down(2, stick)
        ..move(2, stick + const Offset(0, -200))
        ..down(3, const Offset(300, 200))
        ..move(3, const Offset(310, 200));
      a = t.ask();
      expect((a.dragX, a.run), (10.0, true));
      expect(a.z, lessThan(-0.9));
    },
    skip: haveExports ? false : noExports,
  );

  test('every room is come into with the camera low, not from above', () {
    for (final p in s.world.places.values) {
      for (final at in p.spots) {
        if (at.to != null ||
            p.solids.floorBelow(at.x, at.z, at.y + 1) == null) {
          continue;
        }
        clear();
        s.world.goTo(p.id, at.name);
        s.advance(1 / 60, const Asked());
        expect(s.camera.pitch, greaterThan(-0.75), reason: '${p.id} $at');
        seesYou(s, '${p.id} ${at.name}');
      }
    }
  }, skip: haveExports ? false : noExports);

  test('come in by a door, nothing is right against the lens', () {
    for (final p in s.world.places.values.where((p) => !p.outdoor)) {
      for (final at in p.spots.where(
        (at) => at.to == null && at.name.startsWith('start'),
      )) {
        clear();
        s.world.goTo(p.id, at.name);
        for (var i = 0; i < 40; i++) {
          s.advance(1 / 60, const Asked());
        }
        final c = s.camera.position, yaw = s.camera.yaw;
        for (var i = -4; i <= 4; i++) {
          final a = yaw + i * 0.15;
          expect(
            p.solids.clear(
              c.x,
              c.y,
              c.z,
              c.x - math.sin(a) * 0.5,
              c.y,
              c.z - math.cos(a) * 0.5,
            ),
            1,
            reason: '${p.id} ${at.name}, $i',
          );
        }
      }
    }
  }, skip: haveExports ? false : noExports);

  test('who talks to you indoors is seen, and you with them', () {
    for (final size in const [Size(412, 612), Size(720, 450)]) {
      s.shape(size, () => const []);
      for (final (id, who, by) in const [
        ('store_inside', 'shop_clerk', [(1.0, 1.9)]),
        ('store_inside', 'shop_customer', [(-.7, 2.0)]),
        ('store_inside', 'shop_customer', [(1.3, 2.4), (.9, .6)]),
        ('heal_inside', 'heal_keeper', [(-3.5, .8)]),
        ('heal_inside', 'heal_friends', [(4.5, 1.6)]),
        ('heal_inside', 'heal_bench', [(-5.5, 1.4)]),
        ('heal_inside', 'heal_visitor', [(-1.5, 2.0)]),
        ('ochre_house', 'ochre_sitter', [(0.0, 1.5)]),
        ('ochre_house', 'ochre_keeper', [(-1.5, 2.0)]),
        ('plum_house', 'plum_sewer', [(0.2, 1.6), (2.4, .6)]),
        ('plum_house', 'plum_sitter', [(-2.4, 1.0)]),
      ]) {
        clear();
        final w = s.world..goTo(id, 'start_0');
        final p = Player(w, [
          Rest(.5),
          for (final (x, z) in by) Go(x, z),
          TalkTo(who),
          Rest(1.5),
        ]);
        for (var i = 0; i < 60 * 40 && !p.done; i++) {
          s.advance(1 / 60, asPushed(p.play(1 / 60), s));
        }
        expect(w.box, isNotNull, reason: who);
        final c = s.camera, them = w.people.firstWhere((p) => p.id == who);
        final up = math.tan(c.fov * math.pi / 360);
        (double, double) at(double x, double y, double z) {
          final dx = x - c.position.x, dy = y - c.position.y;
          final dz = z - c.position.z;
          final on = -(dx * math.sin(c.yaw) + dz * math.cos(c.yaw));
          final right = dx * math.cos(c.yaw) - dz * math.sin(c.yaw);
          final deep = on * math.cos(c.pitch) + dy * math.sin(c.pitch);
          final high = dy * math.cos(c.pitch) - on * math.sin(c.pitch);
          expect(deep, greaterThan(1), reason: who);
          return (
            right / deep / up / (size.width / size.height),
            high / deep / up,
          );
        }

        for (final (x, y, z) in [
          (w.you.x, w.you.y, w.you.z),
          (them.x, them.y, them.z),
        ]) {
          final (across, high) = at(x, y + 1.4, z);
          expect(across.abs(), lessThan(0.9), reason: who);
          // (Above the box of words: that starts at -0.43 in a wide picture.)
          expect(high, inInclusiveRange(-0.3, 0.9), reason: who);
        }
        expect(
          w.place.solids.clear(
            c.position.x,
            c.position.y,
            c.position.z,
            them.x,
            them.y + 1.5,
            them.z,
          ),
          greaterThan(0.95),
          reason: who,
        );
      }
    }
    clear();
  }, skip: haveExports ? false : noExports);

  test('what follows walks at your side, in the picture', () {
    for (final size in const [Size(412, 612), Size(451, 393)]) {
      s.shape(size, () => const []);
      for (final (kind, fromLab) in [
        for (final k in kinds.keys) (k, false),
        // (Out of the lab towards the camera, which then has to come round.)
        for (final k in const ['burningPanther', 'giantCrab', 'thornyGiant'])
          (k, true),
      ]) {
        clear();
        final w = s.world..goTo('town', 'start_0');
        w.you = Walker(w.place.solids, x: -23, z: 14.5, facing: math.pi / 2);
        w.follower = Follower(kind, -23, 0, 14.5, math.pi / 2)..hidden = true;
        if (fromLab) {
          w.goTo('town', 'lab_door_out');
          final you = w.you;
          w.follower = Follower(kind, you.x, 0, you.z, you.facing)
            ..through(you);
        }
        final p = Player(
          w,
          fromLab
              ? [Go(28, 0), Go(22.3, 8.2, run: true), Go(13, 13.4, run: true)]
              : [
                  Go(-12, 13.5, run: true),
                  Go(0, 14.6),
                  Rest(1),
                  Go(13, 13.4, run: true),
                  Go(4, 13.4),
                  Go(-10, 14, run: true),
                  Rest(1),
                ],
        );
        var all = 0, seen = 0, covers = 0, side = 0, away = 0;
        for (var i = 0; i < 60 * 60 && !p.done; i++) {
          s.advance(1 / 60, asPushed(p.play(1 / 60), s));
          final f = w.follower!, c = s.camera;
          if (f.hidden || (!fromLab && i < 150)) continue;
          all++;
          if (f.beside) side++;
          // (To get through the lab's gate it has to come over to you.)
          final toYou = math.atan2(w.you.x - f.x, w.you.z - f.z);
          if (w.you.speed > 0.3 &&
              wrap(f.facing - w.you.facing).abs() > 0.8 &&
              !(fromLab && wrap(f.facing - toYou).abs() < 0.8)) {
            away++;
          }
          (double, double, double) at(double x, double y, double z) {
            final dx = x - c.position.x, dy = y - c.position.y;
            final dz = z - c.position.z;
            final cy = math.cos(c.yaw), sy = math.sin(c.yaw);
            final cp = math.cos(c.pitch), sp = math.sin(c.pitch);
            final back = dx * sy + dz * cy;
            final far = dy * sp - back * cp;
            final up = math.tan(c.fov * math.pi / 360);
            return (
              (dx * cy - dz * sy) / far / up / (size.width / size.height),
              (dy * cp + back * sp) / far / up,
              far,
            );
          }

          final (x, y, far) = at(f.x, f.y + 0.1, f.z);
          if (far > 0 && x.abs() < 1 && y > -1) seen++;
          final (hx, _, hf) = at(w.you.x, w.you.y + 0.8, w.you.z);
          final half = (hx - x).abs() * size.width / size.height * hf * 0.52;
          if (far < hf - 0.2 && half < f.wide / 2) covers++;
        }
        // ignore: avoid_print
        print(
          '$kind${fromLab ? ' from the lab' : ''} ${size.width}: beside ${side * 100 ~/ all}, in the picture '
          '${seen * 100 ~/ all}, before you ${covers * 100 ~/ all}, '
          'looking away ${away * 100 ~/ all} of 100; '
          '${w.follower!.wide.toStringAsFixed(2)} wide, '
          '${w.follower!.long.toStringAsFixed(2)} long, '
          '${w.follower!.back.toStringAsFixed(2)} back',
        );
        expect(p.done, true);
        // (The gate is too narrow for two.)
        if (!fromLab) expect(side / all, greaterThan(0.85), reason: kind);
        expect(seen / all, greaterThan(0.9), reason: kind);
        // (The giants go round the outside of the well and the lamp posts.)
        expect(covers / all, lessThan(0.05), reason: kind);
        // It looks the way you go (but for the moment you turn about).
        if (fromLab) expect(covers, 0, reason: kind);
        expect(away / all, lessThan(0.05), reason: kind);
      }
    }
  }, skip: haveExports ? false : noExports);
}
