// Late for class: the clock, the bell, the grade, and the whole run played
// both ways in the real yard.
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/input.dart';
import 'package:wizard_school/src/game/panel.dart';
import 'package:wizard_school/src/game/play_session.dart';
import 'package:wizard_school/src/sim/bell_run.dart';
import 'package:wizard_school/src/sim/hero.dart';

import 'support/files.dart';
import 'support/walker.dart';

void main() {
  BellRun after(double seconds, {int? coins, List<String>? heard}) {
    final r = BellRun()..start();
    for (var i = 0; i < seconds * 60; i++) {
      r.advance(1 / 60, (w) => heard?.add(w));
    }
    if (coins != null) r.arrive(coins);
    return r;
  }

  test('beeps, the bell, and the door shut half a minute after', () {
    final heard = <String>[];
    final r = after(155, heard: heard);
    expect(heard.where((h) => h == 'beep'), hasLength(10));
    expect(heard.where((h) => h == 'bell'), hasLength(1));
    expect(heard.last, 'shut');
    expect((r.over, r.grade), (true, Grade.detention));
  });

  test('the grade is the time left and the coins', () {
    expect(after(130, coins: 40).grade, Grade.d);
    expect(after(119, coins: 0).grade, Grade.c);
    final spare = BellRun.long - BellRun.forB - 1;
    expect(after(spare, coins: 0).grade, Grade.b);
    expect(
      after(spare, coins: (BellRun.forA - BellRun.forB) ~/ 2).grade,
      Grade.a,
    );
    expect(after(55.5).shown, '1:05');
    expect(after(132.5).shown, '+0:12');
  });

  test('the window: deaf at first, up and down choose, a press takes', () {
    void none(String _) {}
    final p = Panel.paused();
    expect(p.advance(0.05, const Asked(jump: true), none), isNull);
    expect(p.advance(0.2, const Asked(jump: true), none), isNull);
    p.advance(0.1, const Asked(y: -1), none);
    p.advance(0.1, const Asked(y: -1), none);
    expect(p.chosen, 1);
    expect(p.advance(0.1, const Asked(jump: true), none), Choice.again);
  });

  group('in the yard', () {
    late PlaySession s;
    late Player p;
    setUp(() async {
      s = (await loadFromDisk()).$1;
      p = Player(s);
    });

    test('the clock waits for her first step', () {
      p.wait(3);
      expect(s.run.left, BellRun.long);
      p.wait(1, const Asked(y: 1));
      expect(s.run.left, closeTo(BellRun.long - 1, 0.05));
    });

    for (final short in [false, true]) {
      test(short ? 'the short way' : 'the long way', () {
        expect(p.overWater(), true, reason: '${s.hero.x}, ${s.hero.z}');
        // ignore: avoid_print
        print('over the water: ${s.run.shown}');
        expect(
          short ? p.shortWay() : p.longWay(),
          true,
          reason: '${s.hero.x}, ${s.hero.y}, ${s.hero.z} at ${s.run.shown}',
        );
        expect(p.toDoor(), true);
        // ignore: avoid_print
        print(
          '$short: ${s.run.shown} left, ${s.run.coins} coins, '
          '${s.run.points} points, ${s.run.grade.name}',
        );
      });
    }

    test('slow, stopping to look: still a C, long way', () {
      p.hesitates = 2;
      expect(p.overWater(), true);
      p.wait(20);
      expect(
        p.longWay() && p.toDoor(),
        true,
        reason:
            '${s.run.shown} ${s.hero.x} ${s.hero.y} ${s.hero.z} ${s.hero.falls}',
      );
      // ignore: avoid_print
      print('slow: ${s.run.shown}, ${s.run.points}, ${s.run.grade.name}');
      expect(s.run.grade, Grade.c);
    });

    test('the high ledge: out of reach until the crate is pushed up', () {
      bool up() {
        for (var i = 0; i < 4 && s.hero.y < 4; i++) {
          p.to(2, 18, seconds: 3);
        }
        return s.hero.y > 4;
      }

      s.hero.placeAt(3.6, 15.5);
      s.camera.snap(3.6, 0, 15.5, 0);
      expect(up(), false);
      final crate = s.workings.blocks.firstWhere((b) => b.box.y < 1).box;
      expect(p.to(2, crate.z - 0.9), true);
      for (var i = 0; i < 1200; i++) {
        p.step(const HeroWish(z: 1));
      }
      expect(crate.z, closeTo(15.5, 0.01));
      expect(p.to(2, crate.z, near: 0.15), true);
      expect(up(), true);
      expect(p.to(0.8, 18.5) && p.to(3.2, 18.5), true);
      expect(s.coins.worth, greaterThanOrEqualTo(7));
    });

    test('the counter and the grade card say the same', () {
      expect(p.overWater() && p.shortWay() && p.toDoor(), true);
      p.wait(3);
      expect(s.run.coins, s.coins.worth);
      // Nor does a coin beside her count once the grade is given.
      final c = s.coins.all.firstWhere((c) => !c.taken && c.inside == null);
      c
        ..x = s.hero.x + 1
        ..y = s.hero.y + 0.8
        ..z = s.hero.z;
      p.wait(1);
      expect(c.taken, false);
      expect(s.run.coins, s.coins.worth);
    });

    test('again: everything as it was, and it plays the same', () {
      final crate = s.workings.blocks.first.box;
      final at = (crate.x, crate.z);
      for (final c in s.place.data.breakables) {
        s.place.smash(c);
      }
      for (final c in s.caster.things) {
        c.done = true;
      }
      expect(p.overWater(), true);
      crate.x += 1;
      expect(s.coins.worth, greaterThan(3));
      s.again();
      expect(s.coins.worth, 0);
      expect(s.coins.all.where((c) => c.inside != null), hasLength(6));
      expect((crate.x, crate.z), at);
      expect(s.place.data.solids.gone, isEmpty);
      expect(s.caster.things.any((c) => c.done), false);
      expect((s.hero.x, s.hero.z), (s.place.data.startX, s.place.data.startZ));
      p.wait(1);
      expect(s.run.left, BellRun.long);
      expect(p.overWater() && p.shortWay() && p.toDoor(), true);
    });
  }, skip: haveExports ? false : noExports);
}
