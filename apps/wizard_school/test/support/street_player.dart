import 'dart:math' as math;

import 'package:wizard_school/src/game/input.dart';
import 'package:wizard_school/src/game/street_session.dart';
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/street_life.dart';

/// Plays the street as a player does: the stick toward where she should
/// go, the camera kept behind her. Places are the plan's own metres.
class StreetPlayer {
  StreetPlayer(this.s);
  final StreetSession s;
  Hero get hero => s.hero;

  /// Told what is asked for at every step.
  void Function(Asked a)? heard;

  /// Where she is on the plan.
  (double, double) get at => (hero.x + 50, hero.z + 38);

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
    final off = math.atan2(-wx, -wz) - yaw;
    final turn = math.atan2(math.sin(off), math.cos(off));
    ask(
      Asked(
        x: wx * c - wz * sn,
        y: -wx * sn - wz * c,
        jump: jump,
        lookX: turn.abs() > 0.12 ? (-turn * 1.4).clamp(-0.8, 0.8) : 0,
      ),
    );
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
      final dx = x - 50 - hero.x, dz = z - 38 - hero.z;
      final far = math.sqrt(dx * dx + dz * dz);
      if (far < near && hero.grounded) return true;
      run(dx / far, dz / far);
    }
    return false;
  }

  /// The dogs met, then the way round to the end: nothing dodged.
  bool straightOn({bool dogs = true}) =>
      to(27, 58.6) &&
      (!dogs || to(41.7, 48.2)) &&
      to(47, 49.8) &&
      to(59.8, 48.6) &&
      to(59.8, 38) &&
      to(65.2, 36) &&
      to(65.7, 29.5) &&
      to(65.7, 19.5) &&
      to(80.5, 9.8);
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
          ..wait(2.8)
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
      // On along the pavement as the car comes out.
      'car': (
        before: (p) => p.to(27, 58.6),
        then: (p) {
          p.to(37.9, 57.4, near: 0.3, stop: () => p.s.run.hits > 0);
          p
            ..wait(0.2)
            ..to(47, 57.6, stop: () => p.s.run.hits > 0)
            ..wait(3)
            ..to(44, 57.6, seconds: 2);
        },
      ),
      'cat': (
        before: (p) => p
          ..to(27, 58.6)
          ..to(47, 49.8)
          ..to(59.8, 47),
        then: (p) => p
          ..to(59.8, 38)
          ..to(65.2, 36)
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
          ..to(65.2, 36, stop: () => p.s.cat.does == CatDoes.leaps)
          ..to(59, 37.5, seconds: 0.7)
          ..wait(0.5)
          ..to(65.2, 36)
          ..to(65.7, 29.5),
      ),
      'man': (
        before: (p) => p
          ..to(27, 58.6)
          ..to(47, 49.8)
          ..to(59.8, 48.6)
          ..to(59.8, 38.5)
          ..to(65.2, 36, stop: () => p.s.cat.does == CatDoes.leaps)
          ..to(59, 37.5, seconds: 0.7)
          ..to(65.2, 36)
          ..to(65.7, 27.5),
        then: (p) {
          p.to(65.7, 21);
          for (var i = 0; i < 900 && p.s.run.hits == 0; i++) {
            final m = p.s.man;
            p.to(m.x + 50, m.z + 38, seconds: 1 / 100);
          }
          p
            ..wait(3)
            ..to(65.7, 15)
            ..to(74, 13);
        },
      ),
    };
