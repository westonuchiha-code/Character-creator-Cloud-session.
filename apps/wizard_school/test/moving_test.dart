import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/moving.dart';
import 'package:wizard_school/src/sim/solids.dart';

void main() {
  const dt = Hero.step;

  /// A plate at 1 m over a far floor, her on it; [move] poses it at a time.
  (Hero, MovingBox, void Function(double, [HeroWish])) on(
    void Function(MovingBox m, double t) move, {
    bool round = false,
  }) {
    final s = Solids()..box(-40, -11, -40, 40, -10, 40);
    final m = MovingBox(halfX: 1, halfZ: 1, low: -0.3, high: 0, round: round);
    s.moving.add(m);
    move(m, 0);
    m.mark();
    final h = Hero(s)..placeAt(m.x + 0.5, m.z, from: 5);
    h.y = m.top;
    var t = 0.0;
    return (
      h,
      m,
      (double seconds, [HeroWish w = const HeroWish()]) {
        for (var i = 0; i < (seconds / dt).round(); i++) {
          t += dt;
          m.mark();
          move(m, t);
          h.advance(w);
        }
      },
    );
  }

  test('a gliding plate takes her along, up and down too', () {
    final (h, m, play) = on((m, t) {
      m
        ..x = 3 - 3 * math.cos(t)
        ..y = 1 + 0.5 * math.sin(t * 1.3);
    });
    play(8);
    expect(h.grounded, true);
    expect(h.landings, lessThan(2));
    expect(h.x - m.x, closeTo(0.5, 0.03));
    expect(h.y, closeTo(m.top, 0.001));
  });

  test('a turning plate turns her with it', () {
    final (h, m, play) = on((m, t) => m.turn = t, round: true);
    play(math.pi / 2);
    expect(h.grounded, true);
    expect(math.sqrt(h.x * h.x + h.z * h.z), closeTo(0.5, 0.03));
    expect(h.facing, closeTo(math.pi / 2, 0.05));
    expect(h.z.abs(), greaterThan(0.45));
    expect(m.covers(h.x, h.z), true);
  });

  test('a jump keeps the speed of what she stood on', () {
    final (h, m, play) = on((m, t) => m.x = 2 * t);
    play(1);
    play(0.05, const HeroWish(jump: true));
    play(0.6, const HeroWish(jump: true));
    expect(h.grounded, false);
    expect((h.x - m.x).abs(), lessThan(0.9));
  });

  test('gone from under her, she falls', () {
    final (h, m, play) = on((m, t) => m.gone = t > 0.5);
    play(0.4);
    expect(h.grounded, true);
    play(0.5);
    expect(h.grounded, false);
    expect(m.gone, true);
  });

  test(
    'its side is a wall, straight or turned, and it hides what is behind',
    () {
      for (final turn in [0.0, 0.6]) {
        final s = Solids()..box(-9, -1, -9, 9, 0, 9);
        s.moving.add(
          MovingBox(halfX: 1, halfZ: 0.5, low: 0, high: 2, z: 3, turn: turn),
        );
        final h = Hero(s)..placeAt(0, 0);
        for (var i = 0; i < 240; i++) {
          h.advance(const HeroWish(z: 1));
          final (x, z) = s.moving.single.pushed(h.x, h.z, 0.2) ?? (h.x, h.z);
          expect((x, z), (h.x, h.z), reason: 'inside it at $turn');
        }
        expect(s.clear(0, 1, 0, 0, 1, 6), inInclusiveRange(0.3, 0.5));
        expect(s.clear(0, 3, 0, 0, 3, 6), 1);
        expect(s.floorBelow(0, 3, 5)!.y, 2);
      }
    },
  );

  test('deep water is a fall; she comes back to the bank', () {
    final s = Solids()
      ..box(-9, -1, -9, 9, 0, 0)
      ..box(-9, -4, 0, 9, -3, 9);
    final h = Hero(s)
      ..drops.add(const Drop(-9, 0, 9, 9, -0.9, water: true))
      ..placeAt(0, -3);
    for (var i = 0; i < 120 && h.falls == 0; i++) {
      h.advance(const HeroWish(z: 1));
    }
    for (var i = 0; i < 100 && h.falls == 0; i++) {
      h.advance(const HeroWish());
    }
    expect((h.falls, h.into!.water), (1, true));
    expect(h.y, greaterThan(-1.2));
    for (var i = 0; i < 120; i++) {
      h.advance(const HeroWish());
    }
    expect((h.grounded, h.y), (true, 0));
    expect(h.z, lessThan(-0.6));
  });
}
