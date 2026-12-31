import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/moving.dart';
import 'package:wizard_school/src/sim/platform_motion.dart';
import 'package:wizard_school/src/sim/solids.dart';
import 'package:wizard_school/src/sim/workings.dart';

void main() {
  test("the sums are the creators' own", () {
    String read(String p) => File(p).readAsStringSync();
    expect(
      read('lib/src/sim/platform_motion.dart'),
      read('../../packages/room_kit/lib/src/platform_motion.dart'),
    );
  });

  test('a tile shakes under her, falls, and comes back', () {
    final s = Solids()..box(-9, -20, -9, 9, -19, 9);
    final box = MovingBox(halfX: 1, halfZ: 1, low: -0.2, high: 0);
    final tile = Rider(
      PlatformMotion.of(PlatformKind.crumble),
      box,
      x: 0,
      y: 0,
      z: 0,
      turn: 0,
    );
    s.moving.add(box);
    final told = <String>[];
    final k = Workings(s, platforms: [tile])..tell = (w, _) => told.add(w);
    final h = Hero(s)..placeAt(0, 0, from: 5);
    void go(double seconds) {
      for (var i = 0; i < seconds / Hero.step; i++) {
        k.advance(Hero.step, h, const HeroWish());
        h.advance(const HeroWish());
      }
    }

    go(0.5);
    expect((h.grounded, told.join()), (true, 'shake'));
    go(0.6);
    expect((h.grounded, box.gone), (false, true));
    go(8);
    expect((box.gone, box.top), (false, 0));
  });
}
