import 'dart:math' as math;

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
