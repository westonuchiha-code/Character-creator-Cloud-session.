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
      expect(p.straightOn(dogs: false, on: false), true);
      expect(p.yards(early: early), true, reason: 'early $early');
      expect((p.s.over, p.s.run.late), (true, false));
      // Time to spare for what will stand in the way.
      expect(p.s.run.left, greaterThan(25));
    }
  });

  test('the dogs keep the alley: nobody runs through, over or round', () async {
    final p = await player();
    p
      ..to(27, 58.6)
      ..to(41.7, 50);
    var i = 0;
    for (; i < 3000 && !p.s.run.beaten; i++) {
      p.run(0.25 * math.sin(i / 40), -1, jump: i < 900 && i % 50 < 25);
      expect(p.at.$2, greaterThan(44.5));
    }
    // (A jump in time dodges a bite, so she stops jumping.) It ends when she has no health left; and again from the start.
    expect(p.s.run.beaten, true);
    p.s.again();
    expect((p.s.run.health, p.s.run.toast), (100, true));
    expect(p.at.$1, closeTo(27, 0.5));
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
