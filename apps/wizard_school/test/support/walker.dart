import 'dart:math' as math;

import 'package:wizard_school/src/scene/place_view.dart';
import 'package:wizard_school/src/sim/hero.dart';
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
}
