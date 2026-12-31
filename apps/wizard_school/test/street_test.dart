import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/input.dart';
import 'package:wizard_school/src/sim/bell_run.dart' show Grade;
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/street_life.dart';
import 'package:wizard_school/src/sim/street_run.dart';

import 'support/files.dart';
import 'support/street_player.dart';

void main() {
  test('the run: health, the toast, the grade', () {
    final heard = <String>[];
    final r = StreetRun()..going = true;
    expect((r.toast, r.health), (true, 100));
    r.advance(20, heard.add);
    final clean = r.points;
    r.knocked(20);
    expect((r.toast, r.health, r.hits), (false, 80, 1));
    expect(r.points, clean - StreetRun.forToast - 2);
    r.knocked(500);
    expect((r.health, r.beaten), (0, true));
    for (var i = 0; i < (StreetRun.long - 19) * 60; i++) {
      r.advance(1 / 60, heard.add);
    }
    expect(heard.where((h) => h == 'beep').length, 10);
    expect(heard.last, 'bell');
    r.arrive(5);
    expect((r.grade, r.over), (Grade.d, true));
  });

  if (!haveStreet) return;

  Future<StreetPlayer> player() async =>
      StreetPlayer((await loadStreetFromDisk()).$1);

  Future<(StreetPlayer, List<String>)> scene(String name) async {
    final p = await player();
    final heard = <String>[];
    p.s.play = heard.add;
    streetScenes[name]!
      ..before(p)
      ..then(p);
    return (p, heard);
  }

  test('from her door to the end, whatever she meets', () async {
    final p = await player();
    p.straightOn(dogs: false);
    expect(p.s.over, true);
    expect(p.s.run.arrived, true);
    expect(p.s.run.late, false);
  });

  test('the toast: in her mouth, on the ground once she is knocked', () async {
    final p = await player();
    final toast = p.s.toast;
    p.wait(0.5);
    expect(p.s.scene.root.children, isNot(contains(toast)));
    final size = toast.scale.x;
    p.s.knockForPicture(p.hero.x + 1, p.hero.z);
    p.wait(4);
    expect(p.s.run.toast, false);
    expect(p.s.scene.root.children, contains(toast));
    expect(toast.scale.x, closeTo(size, 0.02));
    // Flat, face up, on the ground.
    expect(toast.rotation.rotated(Vector3(0, 1, 0)).y, closeTo(1, 0.001));
    expect(toast.position.y, inInclusiveRange(-0.05, 0.3));
    // From the start again it is back in her mouth.
    p.s.again();
    expect(p.s.scene.root.children, isNot(contains(toast)));
    expect(toast.scale.x, closeTo(size, 0.001));
  });

  test('both ways out of the backyards lead to the school gate', () async {
    for (final early in [false, true]) {
      final p = await player();
      // By the left stick and jump alone: the camera is never touched.
      p.heard = (a) => expect((a.lookX, a.lookY, a.behind), (0, 0, false));
      expect(p.straightOn(dogs: false, on: false), true);
      expect(p.yards(early: early), true, reason: 'early $early');
      expect((p.s.over, p.s.run.late), (true, false));
      // Time to spare for what will stand in the way.
      expect(p.s.run.left, greaterThan(25));
    }
  });

  test(
    'the dogs keep the alley from who runs at them or jumps badly',
    () async {
      final p = await player();
      p
        ..to(27, 58.6)
        ..to(41.7, 50);
      var i = 0;
      for (; i < 3000 && !p.s.run.beaten; i++) {
        // (Hops on the spot before them, then none.)
        p.run(
          0.25 * math.sin(i / 40),
          i < 900 ? 0 : -1,
          jump: i < 900 && i % 50 < 25,
        );
        expect(p.at.$2, greaterThan(44.5));
      }
      // (A jump in time dodges a bite, so she stops jumping.) It ends when she has no health left; and again from the start.
      expect(p.s.run.beaten, true);
      p.s.again();
      expect((p.s.run.health, p.s.run.toast), (100, true));
      expect(p.at.$1, closeTo(27, 0.5));
    },
  );

  test('a running jump clears the dogs: another way, unhurt', () async {
    // (Two metres of the run-up to jump in; sooner or later they bite.)
    for (final (before, over) in [
      (4.0, false),
      (3.0, true),
      (2.0, true),
      (1.2, true),
      (0.7, false),
    ]) {
      final p = await player();
      var low = 9.0;
      p.heard = (_) {
        // (Where the three stand.)
        if ((p.at.$2 - 44.1).abs() < 0.3) low = math.min(low, p.hero.y);
      };
      expect(p.overDogs(before: before), over, reason: 'jump at $before');
      expect(p.s.run.hits, over ? 0 : 1, reason: 'jump at $before');
      if (over) expect(low, greaterThan(0.6), reason: 'jump at $before');
    }
    // On from there to the school, the toast still hers.
    final p = await player();
    expect(p.overDogs(), true);
    expect(p.to(41.75, 18), true);
    expect(p.s.run.toast, true);
    expect(p.to(48, 15.5) && p.to(80.5, 9.8, seconds: 20), true);
    expect(p.yards(), true);
    expect((p.s.run.arrived, p.s.run.late), (true, false));
  });

  test('the dogs growl before they bite; it costs the toast', () async {
    final (p, heard) = await scene('dogs');
    final growl = heard.indexOf('creature_dog_growl');
    expect(growl, greaterThan(-1));
    expect(growl, lessThan(heard.indexOf('body_land_heavy')));
    expect((p.s.run.toast, p.s.run.health), (false, 80));
    expect(p.hero.state, isNot(HeroState.down));
  });

  test('the cat is heard first, and misses who steps aside', () async {
    final (p, heard) = await scene('cat');
    expect(
      heard.indexOf('creature_cat_meow'),
      lessThan(heard.indexOf('body_land_heavy')),
    );
    expect(p.s.run.hits, 1);
    final (q, _) = await scene('catDodged');
    expect((q.s.run.hits, q.s.run.toast), (0, true));
    q.wait(6);
    expect(q.s.cat.does, CatDoes.gone);
  });

  test('the car is heard before it comes out; it stops for her', () async {
    final (p, _) = await scene('car');
    expect((p.s.run.hits, p.s.run.health), (1, 65));
    // Left standing in the road she is not run over and over.
    final q = await player();
    q
      ..to(27, 58.6)
      ..to(34, 55);
    final hits = q.s.run.hits;
    q.wait(25);
    expect(q.s.run.hits - hits, lessThanOrEqualTo(1));
  });

  test('the man: both go down; dodged, he goes on his way', () async {
    final (p, heard) = await scene('man');
    expect((p.s.run.hits, p.s.run.health, p.s.man.upset), (1, 80, true));
    expect(heard, contains('world_glass_break'));
    final q = await player();
    q
      ..to(27, 58.6)
      ..to(47, 49.8)
      ..to(59.8, 48.6)
      ..to(59.8, 38.5)
      ..to(65.7, 29.5, stop: () => q.s.cat.does == CatDoes.leaps)
      ..to(59, 33, seconds: 0.7)
      ..to(65.7, 27.5)
      ..to(65.7, 22)
      ..wait(5)
      ..to(65.7, 19.5)
      ..to(80.5, 9.8)
      ..yards();
    expect((q.s.man.upset, q.s.run.toast, q.s.over), (false, true, true));
    expect(q.s.run.grade, isIn([Grade.a, Grade.b]));
  });

  test('the end is inside the school, by any of its front doors', () async {
    for (final aside in [0.0, -2.0, 2.0]) {
      final p = await player();
      final s = p.s;
      expect(
        s.place.data.doors.where((d) => d.name.startsWith('school_')),
        hasLength(3),
      );
      expect(p.straightOn(dogs: false, on: false), true);
      expect(p.yards(on: false), true);
      // Through the gate and across the front: the clock still goes. The
      // camera itself is never close up to her, nor makes a jump.
      final c = s.camera.camera;
      var least = 9.0, jump = 0.0;
      double? porch;
      var was = c.position;
      p.heard = (_) {
        if (p.at.$1 > -10.6) expect(s.run.over, false);
        // From the porch in through the doors the floor is level.
        if (p.at.$1 < -9) {
          porch ??= p.hero.y;
          expect(p.hero.y, closeTo(porch!, 0.02), reason: 'at ${p.at}');
        }
        final h = p.hero;
        final away = c.position - Vector3(h.x, h.y + 1, h.z);
        least = math.min(least, away.length);
        jump = math.max(jump, (c.position - was).length / Hero.step);
        was = c.position;
      };
      expect(p.school(aside: aside), true, reason: 'doors at $aside');
      expect((s.run.arrived, s.run.late), (true, false));
      expect(p.at.$1, inExclusiveRange(-11.6, -11.1));
      p.wait(1);
      expect(least, greaterThan(3), reason: 'doors at $aside');
      expect(
        jump,
        lessThan(2 * s.tuning.sprintSpeed),
        reason: 'doors at $aside',
      );
      // She is seen in: nothing solid between it and her.
      final h = p.hero, from = c.position;
      final f = s.place.data.solids;
      expect(f.clear(from.x, from.y, from.z, h.x, h.y + 1, h.z), 1);
    }
    // Along the porch and past the doors is not in school.
    final p = await player();
    p.straightOn(dogs: false, on: false);
    p.yards(on: false);
    expect(p.to(0, -31) && p.to(-9.6, -26) && p.to(-9.6, -36), true);
    expect(p.s.run.over, false);
  });

  test('the cat, the dogs, the man: down she goes, as with a car', () async {
    for (final (name, cost) in [('cat', 15), ('dogs', 20), ('man', 20)]) {
      final p = await player();
      final t = p.s.tuning;
      var hit = -1.0, back = -1.0, time = 0.0, down = 0.0, way = 0.0;
      double? after;
      p.heard = (_) {
        time += Hero.step;
        final h = p.hero;
        if (h.state == HeroState.down) down += Hero.step;
        if (p.s.run.hits == 0) {
          if (h.speed > 1) way = math.atan2(h.vx, h.vz);
        } else if (hit < 0) {
          hit = time;
        } else if (h.state != HeroState.down) {
          after ??= h.facing;
          if (back < 0 && h.speed >= t.runSpeed - 0.1) back = time;
        }
      };
      streetScenes[name]!
        ..before(p)
        ..then(p);
      p.wait(p.hero.tumbles.whole);
      expect(
        (p.s.run.hits, p.s.run.health, p.s.run.toast, p.hero.stumbles),
        (1, 100 - cost, false, 0),
        reason: name,
      );
      expect(down, closeTo(p.hero.tumbles.whole, 0.02), reason: name);
      expect(wrap(after! - way).abs(), lessThan(0.05), reason: name);
      // It costs her time: well over a second before she runs again.
      if (name == 'cat') expect(back - hit, greaterThan(1.5), reason: name);
    }
  });

  test('the car: the big fall, soon up and facing her way', () async {
    final p = await player();
    var down = 0.0, way = 0.0;
    double? after;
    p.heard = (_) {
      final h = p.hero;
      if (h.state == HeroState.down) {
        down += Hero.step;
      } else if (down == 0) {
        if (h.speed > 1) way = math.atan2(h.vx, h.vz);
      } else {
        after ??= h.facing;
      }
    };
    streetScenes['car']!
      ..before(p)
      ..then(p);
    expect((p.s.run.hits, p.s.run.health, p.hero.stumbles), (1, 65, 0));
    // (Before: 2.55 s.)
    expect(down, inInclusiveRange(1.3, 1.6));
    expect(down, closeTo(p.hero.tumbles.whole, 0.02));
    expect(wrap(after! - way).abs(), lessThan(0.05));
  });

  test('her shadow stays on the ground under her while she jumps', () async {
    final p = await player();
    final shadow = p.s.shadow!;
    expect(p.straightOn(dogs: false, on: false), true);
    var high = 0.0, jumps = 0;
    p.heard = (_) {
      final h = p.hero, at = shadow.root.position;
      expect(shadow.root.visible, true);
      // Under her, wherever she is.
      expect((at.x - h.x).abs() + (at.z - h.z).abs(), lessThan(0.25));
      // (It is held 2.5 cm off what it lies on, the way that slopes: on a
      // picket's tip that is beside it. Looked up where it lies.)
      final lies = Matrix4.compose(
        at,
        shadow.root.rotation,
        Vector3.all(1),
      ).transform3(Vector3(0, -0.025, 0));
      final ground = p.s.place.data.solids
          .floorBelow(lies.x, lies.z, lies.y + 0.3)!
          .y;
      expect(at.y, inInclusiveRange(ground, ground + 0.05));
      if (!h.grounded) high = math.max(high, h.y - at.y);
      jumps = h.jumps;
    };
    expect(p.yards(), true);
    // (Over four fences, well clear of the ground each time.)
    expect(jumps, 4);
    expect(high, greaterThan(1.2));
    expect(shadow.over, lessThan(0.05));
  });

  test('the camera on the whole way: it follows, never fast', () async {
    final p = await player();
    final c = p.s.camera;
    var was = c.yaw, most = 0.0, behind = 0, running = 0;
    p.heard = (_) {
      most = math.max(most, wrap(c.yaw - was).abs() / Hero.step);
      was = c.yaw;
      final h = p.hero;
      if (h.speed < 4) return;
      running++;
      final off = wrap(math.atan2(h.vx, h.vz) + math.pi - c.yaw).abs();
      if (off < 0.6) behind++;
    };
    expect(p.straightOn(dogs: false), true);
    // (At most twice its easing, and that only with a wall in the way.)
    expect(most, lessThanOrEqualTo(2 * p.s.tuning.cameraFollow));
    // Most of the run it is behind her, with nobody turning it.
    expect(behind / running, greaterThan(0.7));
  });

  test('the coins never show the camera only their edge', () async {
    final p = await player();
    p.heard = (_) {
      final yaw = p.s.camera.camera.yaw;
      final to = Vector3(math.sin(yaw), 0, math.cos(yaw));
      for (final c in p.s.coinsView.root.children) {
        final face = Matrix4.compose(
          Vector3.zero(),
          c.rotation,
          Vector3.all(1),
        ).transform3(Vector3(0, 0, 1));
        expect(face.dot(to).abs(), greaterThan(0.6));
      }
    };
    p.wait(2);
    expect(p.to(27, 58.6) && p.to(47, 49.8), true);
  });

  test('nothing is ever not a number, whatever is pressed', () async {
    final p = await player();
    final r = math.Random(5);
    for (var i = 0; i < 40; i++) {
      final a = Asked(
        x: r.nextDouble() * 1.4 - 0.7,
        y: r.nextDouble() * 1.4 - 0.7,
        lookX: r.nextDouble() * 2 - 1,
        jump: r.nextBool(),
        cast: r.nextBool(),
        talk: r.nextBool(),
      );
      for (var k = 0; k < 40; k++) {
        p.ask(a);
      }
      final h = p.hero;
      expect((h.x + h.y + h.z).isFinite, true);
      expect(h.y, greaterThan(-1));
    }
  });
}
