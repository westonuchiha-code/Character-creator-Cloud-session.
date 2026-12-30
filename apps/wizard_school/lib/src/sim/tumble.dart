/// Knocked off one's feet: thrown on the back, then up again. The same for
/// her and for anyone she runs into. Pure Dart.
library;

import 'dart:math' as math;

import 'solids.dart';

/// The fall and the getting up as the exported moves have them: how far
/// back of where they stood they end up standing, how much of the fall is
/// played, and how long the getting up lasts.
class TumbleMoves {
  const TumbleMoves({
    this.back = 1.04,
    this.fall = 1.45,
    this.up = 1.1,
    this.fallRate = 1,
    this.upRate = 1,
  });
  final double back, fall, up;

  /// How much faster than made the two are played.
  final double fallRate, upRate;

  /// How long the fall and the getting up last, as played.
  double get fallTime => fall / fallRate;
  double get upTime => up / upRate;
  double get whole => fallTime + upTime;
}

class Tumble {
  /// From ([x], [z]) away from ([fromX], [fromZ]); at least [far] metres
  /// if there is room for it.
  Tumble(
    this.moves,
    Solids solids,
    this.x,
    double y,
    this.z,
    double fromX,
    double fromZ, {
    double far = 0,
    this.after,
  }) : facing = math.atan2(fromX - x, fromZ - z) {
    final dx = -math.sin(facing), dz = -math.cos(facing);
    // (Lying down they reach this much further back than they stand.)
    const lies = 1.25;
    final want = math.max(far, moves.back), reach = want + lies;
    var open = 1.0;
    for (final side in const [-0.3, -0.2, -0.1, 0.0, 0.1, 0.2, 0.3]) {
      final sx = x + dz * side, sz = z - dx * side;
      open = math.min(
        open,
        solids.clear(
          sx,
          y + 0.5,
          sz,
          sx + dx * reach,
          y + 0.5,
          sz + dz * reach,
        ),
      );
    }
    _goes = math.max(-0.4, math.min(want, open * reach - lies));
  }

  final TumbleMoves moves;

  /// Which way they face as they fall: what knocked them down.
  final double facing;

  /// Which way they face once up again (null: [facing] still).
  final double? after;

  /// Which way they face now: turned to [after] as they get up.
  double get heading {
    final to = after;
    if (to == null || !rising) return facing;
    final u = ((time - moves.fallTime) / moves.upTime).clamp(0.0, 1.0);
    final k = u * u * (3 - 2 * u);
    final by = math.atan2(math.sin(to - facing), math.cos(to - facing));
    return facing + by * k;
  }

  /// Where they stand now, as far as anything else is concerned.
  double x, z;
  late final double _goes;
  double time = 0;

  /// How much of the way back is done.
  double get slid {
    final u = (time * moves.fallRate / 1.1).clamp(0.0, 1.0);
    return 1 - (1 - u) * (1 - u);
  }

  bool get rising => time >= moves.fallTime;
  bool get done => time >= moves.whole;

  void advance(double dt) {
    final was = slid;
    time += dt;
    final go = (slid - was) * _goes;
    x -= math.sin(facing) * go;
    z -= math.cos(facing) * go;
  }
}
