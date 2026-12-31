import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/moving.dart';
import 'package:wizard_school/src/sim/solids.dart';
import 'package:wizard_school/src/sim/workings.dart';

void main() {
  late Solids s;
  late MovingBox crate, plate, gate;
  late Workings k;
  late Hero h;
  late List<String> told;

  // A ledge 10 m a side; the crate in its middle, a plate 2 m to +X.
  setUp(() {
    s = Solids()..box(-5, -3, -5, 5, 0, 5);
    crate = MovingBox(halfX: 0.5, halfZ: 0.5, low: 0, high: 1);
    plate = MovingBox(halfX: 0.4, halfZ: 0.4, low: 0, high: 0.08, x: 2);
    gate = MovingBox(halfX: 0.1, halfZ: 0.7, low: 0, high: 2, x: 4.5, z: 3);
    s.moving.addAll([crate, plate, gate]);
    told = [];
    k = Workings(
      s,
      blocks: [PushBlock(crate)],
      gates: [
        PlateGate(plate: plate, gate: gate, plateDown: 0.04, gateUp: 2.1),
      ],
    )..tell = (w, _) => told.add(w);
    h = Hero(s)..placeAt(-1.2, 0);
  });

  void go(double seconds, HeroWish w) {
    for (var i = 0; i < seconds / Hero.step; i++) {
      k.advance(Hero.step, h, w);
      h.advance(w);
    }
  }

  test('pushed twice it lies on the plate, and the gate stays open', () {
    go(4, const HeroWish(x: 1));
    expect(crate.x, 2);
    expect(crate.z, 0);
    expect(told, ['push', 'pushed', 'push', 'pushed', 'plate', 'gate']);
    go(2, const HeroWish(x: -1));
    expect(gate.bottom, closeTo(2.1, 1e-6));
    expect(crate.bottom, closeTo(plate.top, 0.05));
    // (Home: it is not pushed off again.)
    h.placeAt(2, -1.2);
    go(2, const HeroWish(z: 1));
    expect((crate.x, crate.z), (2, 0));
  });

  test('her own weight only lifts the gate a little', () {
    h.placeAt(2, 0);
    go(1, const HeroWish());
    expect(gate.bottom, inInclusiveRange(0.1, 0.4));
    h.placeAt(2, -2);
    go(1, const HeroWish());
    expect(gate.bottom, 0);
  });

  test('a brush past does not move it, nor a shove from its corner', () {
    go(0.1, const HeroWish(x: 1));
    h.placeAt(-0.9, -0.75);
    go(1, const HeroWish(x: 1));
    expect((crate.x, crate.z), (0, 0));
  });

  test('however it is pushed it never leaves the ledge or gets stuck', () {
    final r = math.Random(4);
    for (var i = 0; i < 150; i++) {
      if (k.blocks.single.home) break;
      final (x, z) = const [(1, 0), (-1, 0), (0, 1), (0, -1)][r.nextInt(4)];
      h.placeAt(crate.x - x * 0.9, crate.z - z * 0.9);
      go(1.3, HeroWish(x: x.toDouble(), z: z.toDouble()));
      go(1, const HeroWish());
      expect(crate.x.abs(), lessThanOrEqualTo(4));
      expect(crate.z.abs(), lessThanOrEqualTo(4));
      expect(crate.bottom, inInclusiveRange(0, 0.1));
    }
  });
}
