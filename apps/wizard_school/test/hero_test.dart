import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/feel/tuning.dart';
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/solids.dart';

Solids ground() => Solids()..box(-30, -1, -30, 30, 0, 30);

Hero on(Solids s, {double x = 0, double z = 0, double below = -50}) =>
    Hero(s, fallenBelow: below)..placeAt(x, z);

void run(Hero h, double seconds, HeroWish w) {
  for (var i = 0; i < (seconds / Hero.step).round(); i++) {
    h.advance(w);
  }
}

void main() {
  const t = Tuning();

  test('a full jump goes 1.9 m up and lasts a second', () {
    final h = on(ground());
    var top = 0.0, n = 0;
    h.advance(const HeroWish(jump: true));
    while (!h.grounded) {
      h.advance(const HeroWish(jump: true));
      top = math.max(top, h.y);
      n++;
    }
    expect(top, closeTo(t.jumpHeight, 0.05));
    expect(n * Hero.step, closeTo(1.0, 0.03));
    // Held on: she does not jump again by herself.
    run(h, 0.5, const HeroWish(jump: true));
    expect(h.jumps, 1);
  });

  test('let go early: a short hop', () {
    final h = on(ground());
    var top = 0.0;
    run(h, 0.06, const HeroWish(jump: true));
    while (!h.grounded) {
      h.advance(const HeroWish());
      top = math.max(top, h.y);
    }
    expect(top, lessThan(1.0));
    expect(top, greaterThan(0.4));
  });

  test('she runs, stops and never passes her top speed', () {
    final h = on(ground());
    run(h, 1, const HeroWish(z: 1));
    expect(h.speed, closeTo(t.runSpeed, 0.01));
    expect(h.facing, closeTo(0, 0.01));
    final z = h.z;
    run(h, 0.5, const HeroWish());
    expect(h.speed, 0);
    expect(h.z - z, lessThan(0.8));
    run(h, 1, const HeroWish(x: 0.5));
    expect(h.speed, closeTo(t.walkSpeed, 0.01));
    expect(h.facing, closeTo(math.pi / 2, 0.01));
  });

  test('a running jump clears about 5.5 m', () {
    final h = on(ground(), z: -20);
    run(h, 1, const HeroWish(z: 1));
    final from = h.z;
    h.advance(const HeroWish(z: 1, jump: true));
    while (!h.grounded) {
      h.advance(const HeroWish(z: 1, jump: true));
    }
    expect(h.z - from, closeTo(5.5, 0.15));
  });

  test('walls stop her, along them she slides, corners hold her', () {
    final s = ground()
      ..box(-10, 0, 3, 10, 4, 3.2)
      ..box(4, 0, -10, 4.2, 4, 10);
    final h = on(s);
    run(h, 2, const HeroWish(z: 1));
    expect(h.z, closeTo(3 - t.radius, 0.01));
    run(h, 0.5, const HeroWish(x: -0.7, z: 0.7));
    expect(h.x, lessThan(-0.8));
    expect(h.z, closeTo(3 - t.radius, 0.01));
    run(h, 3, const HeroWish(x: 0.7, z: 0.7));
    expect(h.x, closeTo(4 - t.radius, 0.02));
    expect(h.z, closeTo(3 - t.radius, 0.02));
  });

  test('a kerb is stepped onto, a knee-high block is not', () {
    final s = ground()
      ..box(-5, 0, 2, 5, 0.3, 6)
      ..box(-5, 0, 8, 5, 0.8, 10);
    final h = on(s);
    run(h, 0.8, const HeroWish(z: 1));
    expect(h.y, closeTo(0.3, 1e-6));
    expect(h.jumps + h.landings, 0);
    run(h, 2, const HeroWish(z: 1));
    expect(h.z, lessThan(8));
  });

  test('she jumps onto a block 1.6 m high', () {
    final s = ground()..box(-3, 0, 3, 3, 1.6, 8);
    final h = on(s);
    run(h, 0.25, const HeroWish(z: 1));
    run(h, 1.2, const HeroWish(z: 1, jump: true));
    expect(h.y, closeTo(1.6, 1e-6));
    expect(h.grounded, true);
  });

  test('running off an edge never jumps; just after it a press still does', () {
    final s = Solids()
      ..box(-3, -1, -10, 3, 0, 0)
      ..box(-30, -9, -30, 30, -8, 30);
    final h = on(s, z: -5);
    while (h.grounded) {
      h.advance(const HeroWish(z: 1));
    }
    expect(h.jumps, 0);
    expect(h.y, 0);
    run(h, 0.05, const HeroWish(z: 1));
    h.advance(const HeroWish(z: 1, jump: true));
    expect(h.jumps, 1);
    expect(h.vy, greaterThan(6));

    final late = on(s, z: -5);
    while (late.grounded) {
      late.advance(const HeroWish(z: 1));
    }
    run(late, 0.2, const HeroWish(z: 1));
    late.advance(const HeroWish(z: 1, jump: true));
    expect(late.jumps, 0);
  });

  test('pressed just before landing, she jumps as she lands', () {
    final h = on(ground());
    h.advance(const HeroWish(jump: true));
    run(h, 0.9, const HeroWish());
    while (h.y > 0.6 && !h.grounded) {
      h.advance(const HeroWish());
    }
    // (A short hop lands sooner: whichever, press just before.)
    if (h.grounded) {
      h.advance(const HeroWish(jump: true));
      while (!(h.state == HeroState.falling && h.y < 0.4)) {
        h.advance(const HeroWish(jump: true));
      }
    }
    h.advance(const HeroWish());
    final jumps = h.jumps;
    h.advance(const HeroWish(jump: true));
    run(h, 0.12, const HeroWish(jump: true));
    expect(h.jumps, jumps + 1);
  });

  test('a pit puts her back on the last good ground', () {
    final s = Solids()
      ..box(-3, -1, -10, 3, 0, 0)
      ..box(-30, -9, -30, 30, -8, 30);
    final h = on(s, z: -5, below: -5);
    run(h, 3, const HeroWish(z: 1));
    expect(h.falls, greaterThan(0));
    while (h.state != HeroState.ground) {
      h.advance(const HeroWish());
    }
    expect(h.y, 0);
    expect(h.z, inInclusiveRange(-5, -0.6));
  });

  test('up and down a ramp she stays on it; a steep bank slides her off', () {
    final s = ground()
      ..add(-3, 0, 2, 3, 2, 6, 3, 0, 2)
      ..add(-3, 0, 2, -3, 2, 6, 3, 2, 6)
      ..box(-3, 1.9, 6, 3, 2, 10);
    final h = on(s);
    run(h, 1.5, const HeroWish(z: 1));
    expect(h.y, closeTo(2, 1e-6));
    run(h, 2, const HeroWish(z: -1));
    expect(h.y, closeTo(0, 1e-6));
    expect(h.landings, 0);

    final steep = Solids()
      ..box(-30, -1, -30, 30, 0, 30)
      ..add(-3, 0, 2, 3, 6, 4, 3, 0, 2)
      ..add(-3, 0, 2, -3, 6, 4, 3, 6, 4);
    final b = Hero(steep)..placeAt(0, 3.5);
    b.y = 6;
    b.state = HeroState.falling;
    run(b, 3, const HeroWish());
    expect(b.y, closeTo(0, 1e-6));
    expect(b.z, lessThan(2.1));
  });

  test('under a low roof the jump stops at it', () {
    final s = ground()..box(-3, 2, -3, 3, 2.2, 3);
    final h = Hero(s)..placeAt(0, 0, from: 1);
    var top = 0.0;
    for (var i = 0; i < 200; i++) {
      h.advance(const HeroWish(jump: true));
      top = math.max(top, h.y);
    }
    expect(top, lessThanOrEqualTo(2 - t.height + 1e-6));
    expect(h.grounded, true);
  });

  test('two minutes of mashing: never in a wall, never through the floor', () {
    final s = ground()
      ..box(-8, 0, -8, -7.8, 5, 8)
      ..box(7.8, 0, -8, 8, 5, 8)
      ..box(-8, 0, -8, 8, 5, -7.8)
      ..box(-8, 0, 7.8, 8, 5, 8)
      ..box(-3, 0, -3, -1, 1.2, 1)
      ..box(-1, 0, -3, 1, 2.4, -1)
      ..box(3, 0, 2, 5, 0.3, 5)
      ..box(2, 2.6, -2, 6, 2.8, 1);
    final r = math.Random(4);
    final h = on(s, x: 0, z: 4);
    var w = const HeroWish();
    for (var i = 0; i < 120 * 120; i++) {
      if (i % 25 == 0) {
        final a = r.nextDouble() * 7;
        w = HeroWish(x: math.cos(a), z: math.sin(a), jump: r.nextBool());
      }
      h.advance(w);
      expect(h.y, greaterThanOrEqualTo(-1e-6));
      expect(h.x.abs(), lessThan(7.8 - t.radius + 0.06), reason: 'step $i');
      expect(h.z.abs(), lessThan(7.8 - t.radius + 0.06), reason: 'step $i');
    }
    expect(h.jumps, greaterThan(20));
    expect(h.falls, 0);
  });
}
