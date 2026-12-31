// How Late for Class feels (Tuning.late): the build-up to a sprint, the
// stumble and the big fall, the camera easing behind her, the quick jump.
// The numbers before it are `Tuning()`, tested in hero_test and
// camera_test as they were.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/feel/tuning.dart';
import 'package:wizard_school/src/game/chase_camera.dart';
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/solids.dart';
import 'package:wizard_school/src/sim/tumble.dart';

const t = Tuning.late;

Solids ground() => Solids()..box(-200, -1, -200, 200, 0, 200);
Hero on(Solids s) => Hero(s, tuning: t)..placeAt(0, 0);

void run(Hero h, double seconds, HeroWish w, [void Function()? each]) {
  for (var i = 0; i < (seconds / Hero.step).round(); i++) {
    h.advance(w);
    each?.call();
  }
}

void main() {
  group('the sprint', () {
    test('quick to get going, then building for a second or two', () {
      final h = on(ground());
      run(h, 0.25, const HeroWish(z: 1));
      // Off the mark as snappily as ever.
      expect(h.speed, greaterThan(t.runSpeed));
      expect(h.speed, lessThan(t.runSpeed + 0.5));
      var was = h.speed;
      run(h, 0.75, const HeroWish(z: 1), () {
        expect(h.speed, greaterThanOrEqualTo(was - 1e-9));
        was = h.speed;
      });
      // A second in: most of the way, not all of it.
      expect(h.speed, inExclusiveRange(6.2, t.sprintSpeed - 0.1));
      run(h, 1.0, const HeroWish(z: 1));
      expect(h.speed, closeTo(t.sprintSpeed, 0.01));
      run(h, 2, const HeroWish(z: 1), () {
        expect(h.speed, lessThan(t.sprintSpeed + 0.01));
      });
    });

    test('she stops within half a metre more than before, and at once', () {
      final h = on(ground());
      run(h, 3, const HeroWish(z: 1));
      final z = h.z;
      run(h, 0.25, const HeroWish());
      expect(h.speed, 0);
      expect(h.z - z, lessThan(0.9));
      // And the build-up is gone with it.
      run(h, 0.3, const HeroWish(z: 1));
      expect(h.speed, lessThan(t.runSpeed + 0.6));
    });

    test('a sharp turn costs some of it, a gentle curve none', () {
      final h = on(ground());
      run(h, 3, const HeroWish(z: 1));
      // Square to the side: she goes that way at once, not at full sprint.
      run(h, 0.35, const HeroWish(x: 1));
      expect(h.vx, greaterThan(t.runSpeed * 0.9));
      expect(h.vz.abs(), lessThan(0.5));
      // (About half of the build-up, back within a second.)
      expect(h.pace, inExclusiveRange(0.3, 0.7));
      expect(h.speed, inExclusiveRange(t.runSpeed - 0.5, 6.9));
      run(h, 1.6, const HeroWish(x: 1));
      expect(h.speed, closeTo(t.sprintSpeed, 0.01));
      // Right round: all of it.
      run(h, 0.45, const HeroWish(x: -1));
      expect(h.vx, lessThan(-t.runSpeed * 0.9));
      expect(h.speed, lessThan(t.runSpeed + 0.7));
      // A wide curve, a quarter turn in two seconds: still flat out.
      run(h, 2, const HeroWish(x: -1));
      for (var i = 0; i < 240; i++) {
        final a = math.pi / 2 * i / 240;
        h.advance(HeroWish(x: -math.cos(a), z: math.sin(a)));
        expect(h.speed, greaterThan(t.sprintSpeed - 0.15));
      }
    });

    test('a little of the stick still walks; the numbers before stand', () {
      final h = on(ground());
      run(h, 3, const HeroWish(x: 0.5));
      expect(h.speed, closeTo(t.walkSpeed, 0.01));
      const old = Tuning();
      expect(
        (old.runSpeed, old.sprintSpeed, old.jumpSpeed, old.gravity),
        (5.5, 5.5, 7.2, 13.6),
      );
      expect((old.cameraFollow, old.fallRate, old.getUpRate), (0, 1, 1));
    });
  });

  group('knocks', () {
    test('a small one is a stumble: on her feet, facing her way', () {
      final h = on(ground());
      run(h, 3, const HeroWish(z: 1));
      // (From ahead and a little to the side, as the cat or the man.)
      h.stumble(h.x + 0.3, h.z + 0.6);
      expect(h.speed, lessThan(t.sprintSpeed * 0.5));
      final z = h.z;
      var time = 0.0;
      while (h.stumbling > 0) {
        h.advance(const HeroWish(z: 1));
        time += Hero.step;
        expect(h.state, HeroState.ground);
        expect(h.tumble, null);
        expect(h.facing.abs(), lessThan(0.05));
        expect(h.speed, lessThan(t.walkSpeed + 0.3));
      }
      expect(time, closeTo(t.stumbleTime, 0.02));
      expect(time, lessThan(0.6));
      // It cost her ground, not her feet: she never went back far.
      expect(h.z - z, greaterThan(-0.4));
      // Running again at once, sprinting again soon.
      run(h, 0.2, const HeroWish(z: 1));
      expect(h.speed, greaterThan(t.runSpeed - 0.1));
      run(h, 1.6, const HeroWish(z: 1));
      expect(h.speed, closeTo(t.sprintSpeed, 0.01));
      expect(h.stumbles, 1);
    });

    test('the big fall is shorter, and she is up facing her way', () {
      const moves = TumbleMoves(
        fall: 1.3,
        up: 1.06,
        fallRate: 1.4,
        upRate: 1.9,
      );
      // Before: 1.45 + 1.1 = 2.55 s.
      expect(const TumbleMoves().whole, closeTo(2.55, 1e-9));
      expect(moves.whole, inInclusiveRange(1.3, 1.6));
      final h = on(ground())..tumbles = moves;
      run(h, 3, const HeroWish(z: 1));
      // A car from her right.
      h.knock(h.x + 2, h.z, far: 3, keepWay: true);
      expect(h.state, HeroState.down);
      // Thrown facing what hit her, away from it.
      expect(h.facing, closeTo(math.pi / 2, 1e-6));
      final x = h.x;
      var time = 0.0;
      while (h.state == HeroState.down) {
        h.advance(const HeroWish(z: 1));
        time += Hero.step;
      }
      expect(time, closeTo(moves.whole, 0.02));
      expect(h.x, lessThan(x - 2.5));
      // Up, and facing the way she was running.
      expect(h.facing, closeTo(0, 1e-6));
      run(h, 0.25, const HeroWish(z: 1));
      expect(h.speed, greaterThan(t.runSpeed - 0.1));
      // As it was (the man's fall still is): facing what hit them.
      final g = on(ground());
      g.knock(g.x + 2, g.z);
      run(g, 3, const HeroWish());
      expect(g.facing, closeTo(math.pi / 2, 1e-6));
    });
  });

  group('the jump', () {
    test('1.45 m up, about 0.6 s in the air, not 1.9 m and a second', () {
      final h = on(ground());
      var top = 0.0, n = 0;
      h.advance(const HeroWish(jump: true));
      while (!h.grounded) {
        h.advance(const HeroWish(jump: true));
        top = math.max(top, h.y);
        n++;
      }
      expect(top, closeTo(1.45, 0.05));
      expect(n * Hero.step, closeTo(0.62, 0.03));
      expect(const Tuning().jumpHeight, closeTo(1.9, 0.01));
    });

    test('let go early: a short hop', () {
      final h = on(ground());
      var top = 0.0;
      run(h, 0.06, const HeroWish(jump: true));
      while (!h.grounded) {
        h.advance(const HeroWish());
        top = math.max(top, h.y);
      }
      expect(top, inExclusiveRange(0.35, 0.9));
    });

    test('it clears the tallest fence: sprinting, running, from a stand', () {
      // (1.13 m, and as thick as the thickest of them.)
      Solids fenced() => ground()..box(-50, 0, 6, 50, 1.13, 6.35);
      for (final from in [-20.0, 5.0, 5.3]) {
        final s = fenced();
        final h = Hero(s, tuning: t)..placeAt(0, from);
        // Run at it, jump a stride before it, keep running.
        var n = 0;
        while (h.z < 4.6 - h.speed * 0.12 && n++ < 2000) {
          h.advance(const HeroWish(z: 1));
        }
        run(h, 0.5, const HeroWish(z: 1, jump: true));
        run(h, 0.6, const HeroWish(z: 1));
        expect(h.z, greaterThan(6.35 + t.radius), reason: 'from $from');
        expect(h.y, 0, reason: 'from $from');
      }
    });

    test('she lands with the speed she had', () {
      final h = on(ground());
      run(h, 3, const HeroWish(z: 1));
      run(h, 0.3, const HeroWish(z: 1, jump: true));
      while (!h.grounded) {
        h.advance(const HeroWish(z: 1));
      }
      expect(h.speed, closeTo(t.sprintSpeed, 0.01));
      run(h, 0.1, const HeroWish(z: 1));
      expect(h.speed, closeTo(t.sprintSpeed, 0.01));
    });

    test('edge grace and an early press, a little kinder than before', () {
      expect(t.edgeGrace, greaterThanOrEqualTo(const Tuning().edgeGrace));
      expect(t.earlyPress, greaterThanOrEqualTo(const Tuning().earlyPress));
      // Off an edge, pressed a moment late: still a jump.
      final s = Solids()..box(-5, -1, -5, 5, 0, 5);
      final h = Hero(s, tuning: t, fallenBelow: -50)..placeAt(0, 0);
      while (h.grounded) {
        h.advance(const HeroWish(z: 1));
      }
      run(h, t.edgeGrace - 0.02, const HeroWish(z: 1));
      h.advance(const HeroWish(z: 1, jump: true));
      expect(h.jumps, 1);
      // Pressed just before landing: she jumps as she lands.
      final g = on(ground());
      run(g, 0.1, const HeroWish(jump: true));
      while (g.vy > 0 || g.y > 0.5) {
        g.advance(const HeroWish());
      }
      var n = 0;
      while (g.jumps < 2 && n++ < 60) {
        g.advance(const HeroWish(jump: true));
      }
      expect(g.jumps, 2);
    });
  });

  group('the camera by itself', () {
    (Hero, ChaseCamera) both() {
      final s = ground();
      final h = on(s);
      return (h, ChaseCamera(s, tuning: t)..snap(0, 0, 0, 0));
    }

    /// A player's thumb on the left stick ([sx] right, [sy] forward as
    /// the camera shows it), and on the right ([look]).
    void play(
      Hero h,
      ChaseCamera c,
      double seconds, {
      double sx = 0,
      double sy = 0,
      double look = 0,
      void Function()? each,
    }) {
      for (var i = 0; i < seconds * 60; i++) {
        final sn = math.sin(c.yaw), cs = math.cos(c.yaw);
        final w = HeroWish(x: sx * cs - sy * sn, z: -sx * sn - sy * cs);
        h
          ..advance(w)
          ..advance(w);
        c.follow(
          h.x,
          h.y,
          h.z,
          grounded: h.grounded,
          dt: 1 / 60,
          lookX: look,
          vx: h.vx,
          vz: h.vz,
          sprint: (h.speed - t.runSpeed) / (t.sprintSpeed - t.runSpeed),
        );
        each?.call();
      }
    }

    /// How far round from behind where she runs it is.
    double off(Hero h, ChaseCamera c) =>
        wrap(math.atan2(h.vx, h.vz) + math.pi - c.yaw).abs();

    test('running straight on, it does not turn at all', () {
      final (h, c) = both();
      final yaw = c.yaw;
      play(h, c, 4, sy: 1);
      expect(c.yaw, yaw);
    });

    test('she runs off to one side: it eases round behind her', () {
      final (h, c) = both();
      // (A world's way, as a player holds the stick toward a place.)
      var most = 0.0, was = c.yaw, rate = 0.0, jerk = 0.0;
      for (var i = 0; i < 4 * 60; i++) {
        h
          ..advance(const HeroWish(x: 1))
          ..advance(const HeroWish(x: 1));
        c.follow(h.x, h.y, h.z, grounded: true, dt: 1 / 60, vx: h.vx, vz: h.vz);
        final now = wrap(c.yaw - was) * 60;
        most = math.max(most, now.abs());
        jerk = math.max(jerk, (now - rate).abs());
        rate = now;
        was = c.yaw;
      }
      // Behind her, looking the way she runs.
      expect(off(h, c), lessThan(0.12));
      expect(c.camera.forward.x, greaterThan(0.95));
      // Never fast, never at a jerk.
      expect(most, lessThanOrEqualTo(t.cameraFollow));
      expect(jerk, lessThan(0.2));
    });

    test('the player turns it: it is theirs at once, and for a while', () {
      final (h, c) = both();
      play(h, c, 1.5, sy: 1);
      // Run across the view while turning it the other way: only the
      // player's turn is in it, exactly.
      for (var i = 0; i < 60; i++) {
        final yaw = c.yaw;
        play(h, c, 1 / 60, sx: 1, look: 1);
        expect(wrap(c.yaw - yaw), closeTo(-t.lookSpeed / 60, 1e-9));
      }
      // Let go: it waits before easing again.
      final yaw = c.yaw;
      for (var i = 0; i < (t.cameraWait - 0.05) * 60; i++) {
        h
          ..advance(const HeroWish(x: 1))
          ..advance(const HeroWish(x: 1));
        c.follow(h.x, 0, h.z, grounded: true, dt: 1 / 60, vx: h.vx, vz: h.vz);
      }
      expect(c.yaw, yaw);
      // A drag on the screen is the player's hand too.
      c.drag(10, 0);
      c.follow(h.x, 0, h.z, grounded: true, dt: 1 / 60, vx: h.vx, vz: h.vz);
      final dragged = c.yaw;
      c.follow(h.x, 0, h.z, grounded: true, dt: 1, vx: h.vx, vz: h.vz);
      expect(c.yaw, dragged);
      // Then it eases round again.
      for (var i = 0; i < 6 * 60; i++) {
        h
          ..advance(const HeroWish(x: 1))
          ..advance(const HeroWish(x: 1));
        c.follow(h.x, 0, h.z, grounded: true, dt: 1 / 60, vx: h.vx, vz: h.vz);
      }
      expect(off(h, c), lessThan(0.12));
    });

    test('she runs back at it: it does not swing round', () {
      final (h, c) = both();
      final yaw = c.yaw;
      play(h, c, 4, sy: -1);
      expect(c.yaw, closeTo(yaw, 1e-6));
      // Nor a little off straight back.
      play(h, c, 3, sx: 0.25, sy: -1);
      expect(wrap(c.yaw - yaw).abs(), lessThan(0.02));
    });

    test('the stick held to one side: a steady round, never a spiral', () {
      final (h, c) = both();
      play(h, c, 2, sx: 1);
      // By now it turns as fast as it ever will, and she runs a ring.
      var was = c.yaw;
      final rates = <double>[];
      final xs = <double>[], zs = <double>[];
      play(
        h,
        c,
        8,
        sx: 1,
        each: () {
          rates.add(wrap(c.yaw - was).abs() * 60);
          was = c.yaw;
          xs.add(h.x);
          zs.add(h.z);
        },
      );
      expect(rates.reduce(math.max), lessThanOrEqualTo(t.cameraFollow + 1e-6));
      expect(rates.reduce(math.max) - rates.reduce(math.min), lessThan(0.05));
      // The ring neither tightens nor opens.
      final cx = xs.reduce((a, b) => a + b) / xs.length;
      final cz = zs.reduce((a, b) => a + b) / zs.length;
      final far = [
        for (var i = 0; i < xs.length; i++)
          math.sqrt(math.pow(xs[i] - cx, 2) + math.pow(zs[i] - cz, 2)),
      ];
      expect(far.reduce(math.max) - far.reduce(math.min), lessThan(1.0));
      expect(far.reduce(math.min), greaterThan(3));
    });

    test('the view stretches with her speed, and eases back', () {
      final (h, c) = both();
      play(h, c, 0.3, sy: 1);
      expect(c.camera.fov, closeTo(t.cameraFov, 1.0));
      final near = c.distance;
      var was = c.camera.fov;
      play(
        h,
        c,
        4,
        sy: 1,
        each: () {
          expect((c.camera.fov - was).abs(), lessThan(0.3));
          was = c.camera.fov;
        },
      );
      expect(c.camera.fov, closeTo(t.cameraFov + t.sprintFov, 0.2));
      expect(c.distance, closeTo(near + t.sprintBack, 0.15));
      play(h, c, 3);
      expect(c.camera.fov, closeTo(t.cameraFov, 0.2));
    });

    test('between two walls it stays behind her and never jumps', () {
      // A gap 3 m wide between two houses, a turn into it.
      final s = ground()
        ..box(-30, 0, 4, -1.5, 6, 30)
        ..box(1.5, 0, 4, 30, 6, 30);
      final h = Hero(s, tuning: t)..placeAt(-8, 1);
      final c = ChaseCamera(s, tuning: t)..snap(-8, 0, 1, math.pi / 2);
      var wasYaw = c.yaw;
      void go(double seconds, HeroWish w) {
        for (var i = 0; i < seconds * 60; i++) {
          h
            ..advance(w)
            ..advance(w);
          c.follow(
            h.x,
            h.y,
            h.z,
            grounded: true,
            dt: 1 / 60,
            vx: h.vx,
            vz: h.vz,
          );
          expect(wrap(c.yaw - wasYaw).abs() * 60, lessThan(3.2));
          wasYaw = c.yaw;
          // Never in a wall.
          final p = c.camera.position;
          expect(p.z < 4 || p.x.abs() < 1.5, true);
        }
      }

      while (h.x < -0.3) {
        go(1 / 60, const HeroWish(x: 1));
      }
      go(3.5, const HeroWish(z: 1));
      expect(h.z, greaterThan(15));
      expect(off(h, c), lessThan(0.15));
      expect(c.distance, greaterThan(3));
    });
  });
}
