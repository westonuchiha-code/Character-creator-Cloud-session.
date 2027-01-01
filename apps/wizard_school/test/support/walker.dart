import 'dart:math' as math;

import 'package:wizard_school/src/game/input.dart';
import 'package:wizard_school/src/game/play_session.dart';
import 'package:wizard_school/src/scene/place_view.dart';
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/moving.dart';
import 'package:wizard_school/src/sim/workings.dart';

/// Plays her toward places by rule: runs, jumps at edges and blocks.
class Walker {
  Walker(this.data) : hero = Hero(data.solids), workings = workingsOf(data) {
    hero.drops.addAll(data.drops);
    hero.placeAt(data.startX, data.startZ, face: data.startFacing);
  }
  Walker.of(this.data, this.hero, this.workings);
  final PlaceData data;
  final Hero hero;
  final Workings workings;

  void step(HeroWish w) {
    workings.advance(Hero.step, hero, w);
    hero.advance(w);
  }

  /// Whether she comes to stand at ([x], [z]) within [seconds].
  bool to(double x, double z, {double seconds = 6, double near = 0.3}) {
    var still = 0;
    var jump = false;
    for (var i = 0; i < seconds / Hero.step; i++) {
      final h = hero;
      final dx = x - h.x, dz = z - h.z;
      final far = math.sqrt(dx * dx + dz * dz);
      if (far < near && h.grounded) return true;
      final ux = dx / math.max(far, 1e-6), uz = dz / math.max(far, 1e-6);
      final k = math.min(1.0, far * 1.6);
      if (h.grounded) {
        final ahead = data.solids.floorBelow(
          h.x + ux * 0.3,
          h.z + uz * 0.3,
          h.y + 0.4,
        );
        final edge = ahead == null || ahead.y < h.y - 0.5;
        still = h.speed < 0.6 ? still + 1 : 0;
        // (Let go for a step before each press.)
        jump = !jump && (edge || still > 15);
      }
      step(HeroWish(x: ux * k, z: uz * k, jump: jump));
    }
    return false;
  }

  /// Whether she gets onto [box], waiting till it is no further than
  /// [reach] (its nearest side), from the edge of what she stands on.
  bool onto(MovingBox box, {double reach = 2, double seconds = 30}) {
    var going = false;
    for (var i = 0; i < seconds / Hero.step; i++) {
      final h = hero;
      if (identical(h.on, box)) return true;
      final dx = box.x - h.x, dz = box.z - h.z;
      final far = math.sqrt(dx * dx + dz * dz);
      final ux = dx / far, uz = dz / far;
      if (!h.grounded) {
        final k = math.min(1.0, far * 1.6);
        step(HeroWish(x: ux * k, z: uz * k, jump: true));
        continue;
      }
      // (How far its side is from her, on the straight line.)
      var gap = 0.0;
      while (gap < far && !box.covers(h.x + ux * gap, h.z + uz * gap)) {
        gap += 0.05;
      }
      bool floor(double d) {
        final f = data.solids.floorBelow(h.x + ux * d, h.z + uz * d, h.y + 0.4);
        return f != null && f.y > h.y - 0.5;
      }

      if (!floor(0.25)) {
        // At the edge: over when it is near, else still.
        going = !box.gone && gap <= reach;
        step(going ? HeroWish(x: ux, z: uz, jump: true) : const HeroWish());
      } else if (gap <= reach + 1.5 && !box.gone || !floor(1.2)) {
        final near = !box.gone && gap <= reach + 1;
        step(
          near ? HeroWish(x: ux, z: uz) : HeroWish(x: ux * 0.2, z: uz * 0.2),
        );
      } else {
        step(HeroWish(x: ux * 0.4, z: uz * 0.4));
      }
    }
    return false;
  }

  /// Off what moves, onto the firm ground toward ([x], [z]): she waits
  /// till it is no further than [reach].
  bool leaveFor(double x, double z, {double reach = 2.4}) {
    for (var i = 0; i < 30 / Hero.step; i++) {
      final h = hero;
      final dx = x - h.x, dz = z - h.z, far = math.sqrt(dx * dx + dz * dz);
      final ux = dx / far, uz = dz / far;
      if (h.grounded && h.on == null) return to(x, z);
      if (h.state == HeroState.fallen) return false;
      if (!h.grounded) {
        step(HeroWish(x: ux, z: uz, jump: true));
        continue;
      }
      bool ground(double d) {
        final f = data.solids.floorBelow(h.x + ux * d, h.z + uz * d, h.y + 1.2);
        return f != null && f.on == null && f.y > h.y - 0.5;
      }

      var gap = 0.0;
      while (gap < 6 && !ground(gap)) {
        gap += 0.05;
      }
      final edge = !h.on!.covers(h.x + ux * 0.3, h.z + uz * 0.3);
      final go = gap <= reach + (edge ? 0 : 1);
      step(
        go
            ? HeroWish(x: ux, z: uz, jump: edge)
            : edge
            ? const HeroWish()
            : HeroWish(x: ux * 0.2, z: uz * 0.2),
      );
    }
    return false;
  }
}

/// The same in the whole game: what she wishes goes in as the player's
/// stick and buttons, the camera kept behind her.
class Player extends Walker {
  Player(this.session)
    : super.of(session.place.data, session.hero, session.workings);
  final PlaySession session;

  /// How long she stands before each leg of the way.
  double hesitates = 0;

  @override
  bool to(double x, double z, {double seconds = 6, double near = 0.3}) {
    if (hero.on == null) wait(hesitates);
    return super.to(x, z, seconds: seconds, near: near);
  }

  /// Told what is asked for at every step.
  void Function(Asked a)? heard;

  void ask(Asked a) {
    heard?.call(a);
    session.advance(Hero.step, a);
  }

  void wait(double seconds, [Asked a = const Asked()]) {
    for (var i = 0; i < seconds / Hero.step; i++) {
      ask(a);
    }
  }

  @override
  void step(HeroWish w) {
    final yaw = session.camera.yaw;
    final s = math.sin(yaw), c = math.cos(yaw);
    // (Turned with the right stick, as a player keeps it behind her.)
    final off = math.atan2(-w.x, -w.z) - yaw;
    final turn = math.atan2(math.sin(off), math.cos(off));
    final runs = w.x * w.x + w.z * w.z > 0.2;
    ask(
      Asked(
        x: w.x * c - w.z * s,
        y: -w.x * s - w.z * c,
        jump: w.jump,
        lookX: runs && turn.abs() > 0.15 && turn.abs() < 2.8
            ? (-turn).clamp(-0.6, 0.6)
            : 0,
      ),
    );
  }

  MovingBox platform(String id) =>
      data.platforms.firstWhere((p) => p.node == '${id}_platform').box;

  /// The way both routes share: the steps and the water.
  bool overWater() =>
      [
        (13.0, 7.0), (13.0, 4.25), (14.0, -0.25), (12.5, -4.75), //
        (12.5, -11.0), (10.5, -15.5),
      ].every((p) => to(p.$1, p.$2, near: 0.6)) &&
      onto(platform('glideA')) &&
      leaveFor(1, -15.5) &&
      onto(platform('glideB')) &&
      leaveFor(-9, -15.5);

  /// Round by the wall: tiles, crate, gate, planks.
  bool longWay() {
    if (!to(-14, -13, near: 0.6)) return false;
    for (final t in ['tile1', 'tile2', 'tile3', 'tile4']) {
      if (!onto(platform(t))) return false;
    }
    final gate = workings.gates.single;
    final crate = workings.blocks
        .reduce((a, b) => a.box.y > b.box.y ? a : b)
        .box;
    bool push(double fx, double fz, HeroWish w, bool Function() done) {
      if (!to(fx, fz, seconds: 8)) return false;
      for (var i = 0; i < 1200 && !done(); i++) {
        step(w);
      }
      return done();
    }

    return to(-14.5, 3.2, near: 0.5) &&
        push(crate.x, crate.z - 0.9, const HeroWish(z: 1), () {
          return crate.z > gate.plate.z - 0.05 && workings.pushing == null;
        }) &&
        to(crate.x - 1.2, crate.z - 1.2) &&
        push(crate.x - 1.2, crate.z, const HeroWish(x: 1), () {
          return gate.held;
        }) &&
        to(-15.75, 6.5) &&
        to(-15.75, 11.5) &&
        to(-12, 13, near: 0.6) &&
        onto(platform('turnA')) &&
        onto(platform('round')) &&
        onto(platform('turnB')) &&
        leaveFor(-1, 3);
  }

  /// The stones behind the tower.
  bool shortWay() =>
      to(-8, -12.5) &&
      onto(platform('shortA')) &&
      onto(platform('shortB')) &&
      onto(platform('shortC')) &&
      leaveFor(-1, 1.5);

  /// To the door; the run is over.
  bool toDoor() {
    final g = session.goal!;
    to(g.x, g.z, seconds: 3);
    return session.run.arrived;
  }
}
