import 'dart:math' as math;

import 'package:wizard_school/src/game/input.dart';
import 'package:wizard_school/src/game/street_session.dart';
import 'package:wizard_school/src/game/street_story.dart' show planX, planZ;
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/street_life.dart';

/// Plays the street as a player does with one thumb: the stick toward
/// where she should go as the camera shows it, and jump. The camera is
/// never touched. Places are the plan's own metres.
class StreetPlayer {
  StreetPlayer(this.s);
  final StreetSession s;
  Hero get hero => s.hero;

  /// Told what is asked for at every step.
  void Function(Asked a)? heard;

  /// Where she is on the plan.
  (double, double) get at => (hero.x + planX, hero.z + planZ);

  void ask(Asked a) {
    heard?.call(a);
    s.advance(Hero.step, a);
  }

  void wait(double seconds) {
    for (var i = 0; i < seconds / Hero.step; i++) {
      ask(const Asked());
    }
  }

  void run(double wx, double wz, {bool jump = false}) {
    final yaw = s.camera.yaw;
    final sn = math.sin(yaw), c = math.cos(yaw);
    ask(Asked(x: wx * c - wz * sn, y: -wx * sn - wz * c, jump: jump));
  }

  /// To ([x], [z]) on the plan; false if it takes too long, or as soon as
  /// [stop] says so.
  bool to(
    double x,
    double z, {
    double seconds = 12,
    double near = 0.6,
    bool Function()? stop,
  }) {
    for (var i = 0; i < seconds / Hero.step; i++) {
      if (stop != null && stop()) return false;
      final dx = x - planX - hero.x, dz = z - planZ - hero.z;
      final far = math.sqrt(dx * dx + dz * dz);
      if (far < near && hero.grounded) return true;
      run(dx / far, dz / far);
    }
    return false;
  }

  /// At the dogs with a run-up, a jump [before] metres from their line, and
  /// on down their alley; false if she does not come through.
  bool overDogs({double before = 2.6}) {
    to(29, 57.6);
    to(41.75, 57.6, near: 0.4);
    for (var i = 0; i < 5 / Hero.step && s.run.hits == 0; i++) {
      final (x, z) = at;
      if (z < 41 && hero.grounded) return true;
      run(41.75 - x, -1, jump: z < 44.5 + before && z > 43);
    }
    return false;
  }

  /// The dogs met, then the way round to the end: nothing dodged.
  bool straightOn({bool dogs = true, bool on = true}) =>
      to(27, 58.6) &&
      (!dogs || to(41.7, 48.2)) &&
      to(47, 49.8) &&
      to(59.8, 48.6) &&
      to(59.8, 38.5) &&
      to(65.7, 29.5) &&
      to(65.7, 19.5) &&
      to(80.5, 9.8) &&
      (!on || yards());

  /// Over the fences of the backyards, out to the busy street and down it
  /// through the school's gate and in at its doors. [early]: the other row
  /// of yards and the first way out, and more of the busy street. [on]
  /// false: only till the gate is ahead.
  bool yards({bool early = false, bool on = true}) =>
      to(89.5, 8) &&
      to(89.5, -3) &&
      (early
          ? to(82, -11) &&
                over(78, -11) &&
                to(70, -11) &&
                over(66, -11) &&
                to(63.7, -14) &&
                to(63.7, -23.5) &&
                to(50, -31)
          : to(82, -4) &&
                over(78, -4) &&
                to(70, -4) &&
                over(66, -4) &&
                to(58, -4) &&
                over(54, -4) &&
                to(46, -4) &&
                over(42, -4) &&
                to(35.7, -13) &&
                to(35.7, -23.5)) &&
      to(24, -31) &&
      (!on || school());

  /// Up the path from the gate and in, by the doors [aside] of the middle.
  bool school({double aside = 0}) {
    if (aside != 0) to(0, -31 + aside);
    return to(-12.5, -31 + aside, stop: () => s.over) || s.over;
  }

  /// The same as [to], with a jump at the start.
  bool over(double x, double z) {
    final (ax, az) = at;
    final d = math.sqrt(math.pow(x - ax, 2) + math.pow(z - az, 2));
    for (var i = 0; i < 0.4 / Hero.step; i++) {
      run((x - ax) / d, (z - az) / d, jump: true);
    }
    return to(x, z, seconds: 4);
  }
}

/// Short plays, each for one thing in the street: what is done before the
/// part to look at, and that part.
final streetScenes =
    <
      String,
      ({void Function(StreetPlayer) before, void Function(StreetPlayer) then})
    >{
      'start': (
        before: (p) {},
        then: (p) => p
          ..wait(1)
          ..to(27, 58.6)
          ..to(34, 57.6)
          ..to(47, 49.8),
      ),
      // Up to the dogs, too near, and away round.
      'dogs': (
        before: (p) => p.to(29, 57.6),
        then: (p) {
          p
            ..to(41.7, 50)
            ..to(41.7, 46.6)
            ..wait(0.5);
          for (var i = 0; i < 90; i++) {
            p.run(0, -1);
          }
          p
            ..wait(2.8)
            ..to(47, 49.8)
            ..to(56, 49.4);
        },
      ),
      // Over the dogs, down their alley and out to the next street.
      'dogsOver': (
        before: (p) => p.to(29, 57.6),
        then: (p) {
          p
            ..overDogs()
            ..to(41.75, 18)
            ..to(48, 15.5);
        },
      ),
      // On along the pavement as the car comes out.
      'car': (
        before: (p) => p.to(27, 58.6),
        then: (p) {
          // (Flat out she is past before it is out of its drive: this is
          // the one who dawdles until it moves.)
          p.to(33.5, 57.5);
          for (var i = 0; i < 600 && p.s.traffic.cars.last.waiting; i++) {
            p.wait(0.01);
          }
          p.wait(0.25);
          p.to(37.9, 57.4, near: 0.3, stop: () => p.s.run.hits > 0);
          p
            ..wait(0.2)
            ..to(47, 57.6, stop: () => p.s.run.hits > 0)
            // (Down, and up again.)
            ..wait(p.hero.tumbles.whole + 0.15)
            ..to(44, 57.6, seconds: 2);
        },
      ),
      'cat': (
        before: (p) => p
          ..to(27, 58.6)
          ..to(47, 49.8)
          ..to(59.8, 47),
        then: (p) => p
          ..to(59.8, 38.5)
          ..to(65.7, 29.5),
      ),
      // The same, stepping aside.
      'catDodged': (
        before: (p) => p
          ..to(27, 58.6)
          ..to(47, 49.8)
          ..to(59.8, 47),
        then: (p) => p
          ..to(59.8, 38.5)
          ..to(65.7, 29.5, stop: () => p.s.cat.does == CatDoes.leaps)
          ..to(59, 33, seconds: 0.7)
          ..wait(0.5)
          ..to(65.7, 29.5),
      ),
      'man': (
        before: (p) => p
          ..to(27, 58.6)
          ..to(47, 49.8)
          ..to(59.8, 48.6)
          ..to(59.8, 38.5)
          ..to(65.7, 29.5, stop: () => p.s.cat.does == CatDoes.leaps)
          ..to(59, 33, seconds: 0.7)
          ..to(65.7, 27.5),
        then: (p) {
          p.to(65.7, 21);
          for (var i = 0; i < 900 && p.s.run.hits == 0; i++) {
            final m = p.s.man;
            p.to(m.x + planX, m.z + planZ, seconds: 1 / 100);
          }
          // (Down, and up again.)
          p
            ..wait(p.hero.tumbles.whole + 0.15)
            ..to(65.7, 15)
            ..to(74, 13)
            ..to(80.5, 9.8);
        },
      ),
      // Out of the backyards, through the school's gate and in at its doors.
      'school': (
        before: (p) {
          p.straightOn(dogs: false, on: false);
          p.yards(on: false);
        },
        then: (p) {
          p
            ..school()
            ..wait(1.5);
        },
      ),
      // From round the corner to the school's doors.
      'yards': (
        before: (p) => p.straightOn(dogs: false, on: false),
        then: (p) => p.yards(),
      ),
    };
