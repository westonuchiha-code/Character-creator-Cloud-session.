import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/solids.dart';

void main() {
  /// Runs at a ledge [high], jumping a metre before it and holding on.
  Hero jumpAt(double high, {bool toward = true, double roof = 0}) {
    final s = Solids()
      ..box(-9, -1, -9, 9, 0, 9)
      ..box(-9, 0, 3, 9, high, 9);
    if (roof > 0) s.box(-9, high + roof, 3, 9, high + roof + 1, 9);
    final h = Hero(s)..placeAt(0, 0);
    for (var i = 0; i < 300; i++) {
      final near = h.z > 1.6 || h.jumps > 0;
      h.advance(
        HeroWish(
          z: h.z < 5 && (toward || h.jumps == 0) ? 1 : 0,
          jump: near && h.jumps < 2 && (h.jumps == 0 || !h.grounded),
        ),
      );
      if (h.climbs > 0 && h.climb == null) break;
    }
    return h;
  }

  test('a ledge of 3.2 m is caught and she stands on it', () {
    final h = jumpAt(3.2);
    expect(h.climbs, 1);
    expect(h.y, closeTo(3.2, 0.01));
    expect(h.z, greaterThan(3.3));
    expect(h.grounded, true);
  });

  test('one of 4 m is out of reach', () {
    final h = jumpAt(4);
    expect(h.climbs, 0);
    expect(h.y, 0);
  });

  test('one a metre high she jumps onto, no hands', () {
    final h = jumpAt(1);
    expect(h.climbs, 0);
    expect(h.y, closeTo(1, 0.01));
  });

  test('no room up there: not caught', () {
    expect(jumpAt(3, roof: 0.8).climbs, 0);
  });

  test('not pushing toward it she falls past', () {
    expect(jumpAt(3.2, toward: false).climbs, 0);
  });
}
