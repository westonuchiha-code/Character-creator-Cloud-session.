// Walking on ground that is not flat: up and down a slope, up and down
// stairs. As the walk on the flat (moves_gait.dart) the feet come first:
// each stands still on the ground (tipped as the ground is, or flat on its
// step) while the body goes over it, and is carried to its next place
// clear of the ground between; the hips ride as high as the standing legs
// reach, and the legs follow from those. A step is as high on a tall
// figure as on a short one, so the legs are worked out on each figure's
// own bones ([groundKeys], called by moves.dart's buildClip).
//
// The clip stays where it is and the game moves the root along the
// ground's line: the slope itself, or the line through the edges of the
// steps (EXPORTS.md, Slopes and stairs).
import 'dart:math' as math;

import 'moves.dart';

const _deg = 180 / math.pi;

/// The legs of a figure (metres): the bones, the hip joints' height and
/// how far out they are, the ankle's height, its size ('lift'), and its
/// [sole] seen from the side: the corners it rolls over, heel to toe, each
/// as far ahead of the ankle and up from it.
class LegSize {
  const LegSize({
    required this.thigh,
    required this.shin,
    required this.hipY,
    required this.hipX,
    required this.ankleY,
    required this.size,
    this.sole = const [
      (-0.075, -0.105), (0.21, -0.105), (0.275, -0.075), //
    ],
  });

  final double thigh, shin, hipY, hipX, ankleY, size;
  final List<(double, double)> sole;

  /// The figure the walk on the flat was made on.
  static const base = LegSize(
    thigh: 0.365,
    shin: 0.355,
    hipY: 0.825,
    hipX: 0.076,
    ankleY: 0.105,
    size: 0.865 / 0.95,
  );

  double get leg => thigh + shin;

  /// How far the shoe reaches ahead of and behind the ankle.
  double get toe => sole.last.$1;
  double get heel => -sole.first.$1;

  /// The corners it stands on: the first and the last of the flat part.
  int get flatHeel => sole.indexWhere((p) => p.$2 < -ankleY + 0.004);
  int get flatBall => sole.lastIndexWhere((p) => p.$2 < -ankleY + 0.004);

  /// How much longer its legs are than the base figure's.
  double get scale => leg / base.leg;

  /// The corners of the sole through [points] (ahead of the ankle and up
  /// from it): what a flat floor could touch, tipped either way.
  static List<(double, double)> soleOf(List<(double, double)> points) {
    final all = [...points]..sort((a, b) => a.$1.compareTo(b.$1));
    final out = <(double, double)>[];
    for (final p in all) {
      while (out.length > 1) {
        final a = out[out.length - 2], b = out.last;
        final turn =
            (b.$1 - a.$1) * (p.$2 - a.$2) - (b.$2 - a.$2) * (p.$1 - a.$1);
        if (turn > 1e-9) break;
        out.removeLast();
      }
      if (out.length == 1 && (p.$1 - out[0].$1).abs() < 1e-6) {
        if (p.$2 < out[0].$2) out[0] = p;
        continue;
      }
      out.add(p);
    }
    return out;
  }
}

/// One way of walking on ground that goes up or down.
class GroundGait {
  const GroundGait({
    required this.cycle,
    this.grade = 0,
    this.speed = 0,
    this.rise = 0,
    this.run = 0,
    this.stepsEach = 1,
    required this.onFloor,
    required this.reach,
    required this.strike,
    required this.heelOff,
    required this.high,
    required this.clearance,
    required this.lean,
    required this.look,
    required this.turn,
    required this.armSwing,
    required this.elbow,
    required this.elbowSwing,
    required this.armOut,
  });

  /// Seconds two steps take.
  final double cycle;

  /// A slope: metres up for each metre along (down: negative), and the
  /// metres along two steps cover (on the base figure's legs).
  final double grade, speed;

  /// Stairs: each step's height (down: negative) and depth, and how many
  /// of them a foot goes up at a time from the other.
  final double rise, run;
  final int stepsEach;

  bool get stairs => run > 0;

  /// The part of the cycle a foot is on the ground, how far ahead of the
  /// hips the ankle lands (by leg length).
  final double onFloor, reach;

  /// The foot against the ground as it lands and as it leaves (degrees,
  /// toes down +).
  final double strike, heelOff;

  /// The hip joints' height over the ankle at most (1 = the leg straight).
  final double high;

  /// How far a carried foot clears the ground.
  final double clearance;

  /// Degrees the body leans (+ forward) and the head looks down (+).
  final double lean, look;

  /// As the walk's ([Gait]).
  final double turn, armSwing, elbow, elbowSwing, armOut;

  /// Metres the root goes along and up in one cycle on legs [l].
  double along(LegSize l) => stairs ? 2.0 * stepsEach * run : speed * l.scale;
  double up(LegSize l) => stairs ? 2.0 * stepsEach * rise : grade * along(l);
}

const groundGaits = <String, GroundGait>{
  'walkUpSlope': GroundGait(
    cycle: 1.05,
    grade: 0.4,
    speed: 0.82,
    onFloor: 0.6,
    reach: 0.25,
    strike: -3,
    heelOff: 56,
    high: 0.99,
    clearance: 0.03,
    lean: 15,
    look: 0,
    turn: 6,
    armSwing: 24,
    elbow: 30,
    elbowSwing: 12,
    armOut: 7,
  ),
  'walkDownSlope': GroundGait(
    cycle: 0.88,
    grade: -0.4,
    speed: 0.7,
    onFloor: 0.58,
    reach: 0.23,
    strike: -10,
    heelOff: 24,
    high: 0.965,
    clearance: 0.03,
    lean: -5,
    look: 8,
    turn: 4,
    armSwing: 12,
    elbow: 26,
    elbowSwing: 7,
    armOut: 12,
  ),
  'walkUpStairs': GroundGait(
    cycle: 1.15,
    rise: 0.2,
    run: 0.25,
    onFloor: 0.62,
    reach: 0.21,
    strike: 0,
    heelOff: 34,
    high: 0.985,
    clearance: 0.025,
    lean: 11,
    look: 6,
    turn: 4,
    armSwing: 17,
    elbow: 28,
    elbowSwing: 12,
    armOut: 7,
  ),
  'walkDownStairs': GroundGait(
    cycle: 1.0,
    rise: -0.2,
    run: 0.25,
    onFloor: 0.6,
    reach: 0.15,
    strike: 22,
    heelOff: 24,
    high: 0.975,
    clearance: 0.02,
    lean: 0,
    look: 14,
    turn: 4,
    armSwing: 11,
    elbow: 24,
    elbowSwing: 7,
    armOut: 11,
  ),
};

/// The foot bent up at the ankle at most (degrees): past it the heel
/// comes off the ground.
const _ankleUp = 25.0;

double _ease(double u) {
  final v = u.clamp(0.0, 1.0);
  return v * v * v * (v * (6 * v - 15) + 10);
}

typedef _P = (double, double); // (ahead, up)

/// [p] in a foot tipped [pitch] degrees toes down.
_P _tipped(_P p, double pitch) {
  final a = pitch / _deg, c = math.cos(a), s = math.sin(a);
  return (p.$1 * c + p.$2 * s, p.$2 * c - p.$1 * s);
}

/// Where the ground is, seen from the root as it stands at phase 0: its
/// height [z] metres ahead. On stairs the root's line goes through the
/// edges of the steps, so nothing of a step is over it.
class _Ground {
  _Ground(this.g, this.l) {
    if (!g.stairs) return;
    // The foot landing at phase 0 stands [ankle] ahead of its step's near
    // end: going up its toe just short of the next step, going down its
    // heel just clear of the last one.
    final ankle = g.rise > 0 ? g.run - 0.015 - l.toe : l.heel + 0.035;
    near = g.reach * l.leg - ankle;
  }

  final GroundGait g;
  final LegSize l;

  /// The near end of the step the first foot lands on.
  double near = 0;

  double at(double z) {
    if (!g.stairs) return g.grade * z;
    final k = ((z - near) / g.run + 1e-9).floor();
    final edge = near + (g.rise > 0 ? k : k + 1) * g.run;
    return edge * g.rise / g.run;
  }
}

/// A foot: its ankle, how far its toes point down, whether it is on the
/// ground, and where its ankle would be with the foot flat there.
typedef _Foot = ({double z, double y, double pitch, bool down, _P flat});

/// The keys of [g]'s hips and legs on legs [l], [n] a cycle, over the
/// pose [body] gives each.
class _Steps {
  _Steps(this.g, this.l) : ground = _Ground(g, l) {
    _clear();
  }

  final GroundGait g;
  final LegSize l;
  final _Ground ground;

  /// What of the sole it stands on: going down stairs, as far as the
  /// step's edge (the toes are over it).
  late final List<_P> _sole = () {
    if (!g.stairs || g.rise > 0) return l.sole;
    final edge = ground.near + g.run - _land - 0.005;
    if (edge >= l.sole[l.flatBall].$1) return l.sole;
    return [
      for (final p in l.sole)
        if (p.$1 < edge) p,
      (edge, -l.ankleY),
    ];
  }();
  int get _ball => math.min(l.flatBall, _sole.length - 1);
  static const _fine = 60;

  /// How far over its plain way a carried foot goes, along its way.
  late List<double> _over;

  double get _tilt => g.stairs ? 0 : -math.atan(g.grade) * _deg;

  /// The ankle of a foot set at [z] (its place when flat), [rel] degrees
  /// against the ground.
  _Foot _set(double z, double rel) {
    final double y;
    if (g.stairs) {
      // (Its own step's, though a long shoe's ankle is short of the edge.)
      final on = ((z - _land) / g.run).round();
      y = ground.at(ground.near + (on + 0.5) * g.run) + l.ankleY;
    } else {
      // (the ankle square off the slope over where it stands)
      final (bz, by) = _tipped((0, -l.ankleY), _tilt);
      y = g.grade * (z + bz) - by;
    }
    return _turned((z, y), rel);
  }

  /// A foot whose ankle is at [flat] when flat, [rel] degrees against the
  /// ground: back on its heel, or over its ball and then its tip.
  _Foot _turned(_P flat, double rel) {
    var (z, y) = flat;
    var pitch = _tilt;
    void over(_P at, double to) {
      final (az, ay) = _tipped(at, pitch);
      final (bz, by) = _tipped(at, to);
      z += az - bz;
      y += ay - by;
      pitch = to;
    }

    // (Corner after corner, each till the next one touches.)
    final sole = _sole, to = _tilt + rel, by = rel > 0 ? 1 : -1;
    for (var i = rel > 0 ? _ball : l.flatHeel; ; i += by) {
      final next = i + by;
      var till = double.infinity;
      if (next >= 0 && next < sole.length) {
        final (z0, y0) = sole[i];
        final (z1, y1) = sole[next];
        till = math.atan2(y1 - y0, (z1 - z0).abs()) * _deg;
      }
      if (rel.abs() <= till) {
        over(sole[i], to);
        break;
      }
      over(sole[i], _tilt + by * math.max(0, till));
    }
    return (z: z, y: y, pitch: pitch, down: true, flat: flat);
  }

  /// A carried foot [f] tipped to [pitch] with its ball where it was.
  _Foot _swung(_Foot f, double pitch) {
    final (az, ay) = _tipped(l.sole[l.flatBall], f.pitch);
    final (bz, by) = _tipped(l.sole[l.flatBall], pitch);
    return (
      z: f.z + az - bz,
      y: f.y + ay - by,
      pitch: pitch,
      down: false,
      flat: f.flat,
    );
  }

  double get _land => g.reach * l.leg;

  /// The foot against the ground [q] of a cycle after it lands.
  double _rel(double q) {
    final u = q / g.onFloor;
    final off = g.strike > 5 ? 0.22 : 0.14;
    if (u < off) return g.strike * (1 - _ease(u / off));
    if (u < 0.6) return 0;
    final v = (u - 0.6) / 0.4;
    return g.heelOff * v * v;
  }

  /// The way of the carried foot at [u] (0 leaves, 1 lands), over the
  /// ground as the foot that landed at phase 0 sees it.
  _Foot _plain(double u) {
    final from = _set(_land, g.heelOff);
    final far = g.along(l);
    final to = _set(_land + far, g.strike);
    final up = g.up(l) > 0;
    final s = _ease(up && g.stairs ? math.pow(u, 1.15).toDouble() : u);
    // (Up: the knee first. Down: out over the edge, then down.)
    final v = !g.stairs
        ? s
        : up
        ? _ease(u / 0.8)
        : _ease((u - 0.3) / 0.7);
    final p = _ease(math.pow(u, 0.75).toDouble());
    return (
      z: from.z + (to.z - from.z) * s,
      y: from.y + (to.y - from.y) * v,
      pitch: from.pitch + (to.pitch - from.pitch) * p,
      down: false,
      flat: (0, 0),
    );
  }

  void _clear() {
    const n = _fine;
    final need = List.filled(n + 1, 0.0);
    for (var i = 1; i < n; i++) {
      final u = i / n, f = _plain(u);
      final free = g.clearance * math.min(1, 6 * math.min(u, 1 - u));
      for (var k = 0; k <= 12; k++) {
        final along = -l.heel + (l.toe + l.heel) * k / 12;
        var c = 0;
        while (c < l.sole.length - 2 && l.sole[c + 1].$1 < along) {
          c++;
        }
        final (z0, y0) = l.sole[c];
        final (z1, y1) = l.sole[c + 1];
        final (z, y) = _tipped((
          along,
          y0 + (y1 - y0) * (along - z0) / (z1 - z0),
        ), f.pitch);
        need[i] = math.max(need[i], ground.at(f.z + z) + free - f.y - y);
      }
    }
    // Over all of that in one round go.
    var out = [
      for (var i = 0; i <= n; i++)
        [for (var j = -4; j <= 4; j++) need[(i + j).clamp(0, n)]]
            .reduce(math.max),
    ];
    for (var pass = 0; pass < 10; pass++) {
      out = [
        for (var i = 0; i <= n; i++)
          i == 0 || i == n ? 0.0 : (out[i - 1] + 2 * out[i] + out[i + 1]) / 4,
      ];
    }
    _over = out;
  }

  /// The ankle at phase [p] of the foot that lands at phase 0, from the
  /// root as it goes.
  _Foot foot(double p) {
    final q = p % 1.0, d = g.onFloor;
    final _Foot f;
    if (q < d) {
      f = _set(_land, _rel(q));
    } else {
      final u = (q - d) / (1 - d), at = u * _fine;
      final i = math.min(at.floor(), _fine - 1);
      final w = _plain(u);
      f = (
        z: w.z,
        y: w.y + _over[i] + (_over[i + 1] - _over[i]) * (at - i),
        pitch: w.pitch,
        down: false,
        flat: (0, 0),
      );
    }
    return (
      z: f.z - g.along(l) * q,
      y: f.y - g.up(l) * q,
      pitch: f.pitch,
      down: q < d,
      flat: (f.flat.$1 - g.along(l) * q, f.flat.$2 - g.up(l) * q),
    );
  }

  /// Upper and lower leg bend for an ankle [dz] ahead of and [dy] below
  /// its hip joint.
  (double, double) leg(double dz, double dy) {
    final d = math.min(math.sqrt(dz * dz + dy * dy), l.leg * 0.997);
    final a = l.thigh, b = l.shin;
    final knee = math.acos(
      ((a * a + b * b - d * d) / (2 * a * b)).clamp(-1, 1),
    );
    final inside = math.acos(
      ((a * a + d * d - b * b) / (2 * a * d)).clamp(-1, 1),
    );
    return (-(math.atan2(dz, dy) + inside) * _deg, 180 - knee * _deg);
  }

  double turnAt(double p) => -g.turn * math.cos(2 * math.pi * p);

  /// [f] with its heel up as far as its ankle needs with the hip joint
  /// [ahead] of it and the leg as straight as it goes.
  _Foot _heelUp(_Foot f, double ahead) {
    if (!f.down) return f;
    var out = f;
    for (var pass = 0; pass < 8; pass++) {
      final dz = f.z + ahead - out.z;
      final lean = math.asin((dz / (l.leg * g.high)).clamp(-0.9, 0.9)) * _deg;
      final over = lean - _ankleUp - out.pitch;
      if (over < 0.05) break;
      out = _turned(f.flat, out.pitch + over - _tilt);
    }
    return out;
  }

  List<double> heights(int n) {
    final reach = l.leg * g.high;
    var h = [
      for (var i = 0; i < n; i++)
        () {
          final p = i / n, back = l.hipX * math.sin(turnAt(p) / _deg);
          var h = double.infinity;
          for (final (f0, side) in [(foot(p), 1.0), (foot(p + 0.5), -1.0)]) {
            if (!f0.down) continue;
            final f = _heelUp(f0, -f0.z - side * back);
            final dz = f.z + side * back;
            h = math.min(
              h,
              f.y + math.sqrt(math.max(0.01, reach * reach - dz * dz)),
            );
          }
          return h;
        }(),
    ];
    for (var pass = 0; pass < 6; pass++) {
      h = [
        for (var i = 0; i < n; i++)
          math.min(h[i], (h[(i + n - 1) % n] + 2 * h[i] + h[(i + 1) % n]) / 4),
      ];
    }
    return h;
  }
}

/// How the root goes with move [id] on legs [l]: metres a second along
/// and up, and on stairs how far ahead of it the near end of the step the
/// left foot lands on is as the clip starts.
({double speed, double climb, double stepAhead}) groundRoot(
  String id,
  LegSize l,
) {
  final g = groundGaits[id]!;
  return (
    speed: g.along(l) / g.cycle,
    climb: g.up(l) / g.cycle,
    stepAhead: _Ground(g, l).near,
  );
}

/// What move [id]'s clip says of the ground it is for, on legs [l].
Map<String, Object?> groundExtras(String id, LegSize l) {
  double r(double v) => (v * 10000).roundToDouble() / 10000;
  final g = groundGaits[id]!, root = groundRoot(id, l);
  return {
    'rootSpeed': r(root.speed),
    'rootClimb': r(root.climb),
    'ground': g.stairs
        ? {
            'kind': 'stairs',
            'rise': g.rise,
            'run': g.run,
            'stepsPerCycle': 2 * g.stepsEach,
            'stepAhead': r(root.stepAhead),
          }
        : {'kind': 'slope', 'degrees': r(math.atan(g.grade) * _deg)},
  };
}

/// Move [m] with its hips and legs as legs [l] walk it.
Move groundKeys(Move m, LegSize l) {
  final g = groundGaits[m.id]!, s = _Steps(g, l), n = m.keys.length - 1;
  final height = s.heights(n);
  Pose legs(int k) {
    final p = k / n, turn = s.turnAt(p);
    final back = l.hipX * math.sin(turn / _deg);
    Pose one(String side, _Foot f, double out) {
      // (An ankle bends up only so far: then the heel comes up, the foot
      // over its ball.)
      (_Foot, double, double) tipped(double by) {
        final at = by == 0
            ? f
            : f.down
            ? s._turned(f.flat, f.pitch + by - s._tilt)
            : s._swung(f, f.pitch + by);
        final (u, w) = s.leg(at.z + out * back, height[k] - at.y);
        return (at, u, w);
      }

      double free((_Foot, double, double) a) =>
          a.$1.pitch - a.$2 - a.$3 + _ankleUp;
      var best = tipped(0);
      if (free(best) < 0) {
        var by = 0.0;
        for (var d = 1.0; d <= 45; d++) {
          final now = tipped(d);
          if (free(now) > free(best)) (best, by) = (now, d);
          if (free(best) >= 0) break;
        }
        if (free(best) > 0 && by > 0) {
          // (just as far as it needs)
          var lo = by - 1, hi = by;
          for (var pass = 0; pass < 12; pass++) {
            final mid = (lo + hi) / 2;
            free(tipped(mid)) < 0 ? lo = mid : hi = mid;
          }
          best = tipped(hi);
        }
      }
      final (at, u, w) = best;
      return {
        'upperLeg$side': (u - g.lean * 0.25, -turn, 0),
        'lowerLeg$side': (w, 0, 0),
        'foot$side': (at.pitch - u - w, 0, 0),
      };
    }

    return {
      'lift': ((height[k] - l.hipY) / l.size, 0, 0),
      ...one('L', s.foot(p), 1),
      ...one('R', s.foot(p + 0.5), -1),
    };
  }

  return Move(
    m.id,
    m.label,
    m.duration,
    [
      for (final (i, (t, pose)) in m.keys.indexed)
        (t, {...pose, ...legs(i % n)}),
    ],
    loop: m.loop,
    rig: m.rig,
  );
}

Move _made(String id, String label) {
  final g = groundGaits[id]!;
  const n = 48, tau = 2 * math.pi;
  final keys = <(double, Pose)>[];
  for (var i = 0; i <= n; i++) {
    final p = (i % n) / n, turn = -g.turn * math.cos(tau * p);
    double arm(double q) => g.armSwing * math.cos(tau * q);
    double fore(double q) =>
        -(g.elbow + g.elbowSwing * math.cos(tau * (q - 0.07)));
    final step = math.cos(2 * tau * (p - 0.06));
    // (The body over the foot it stands on.)
    final sway = 2.0 * math.sin(tau * (p - 0.05));
    keys.add((
      g.cycle * i / n,
      {
        'hips': (g.lean * 0.25, turn, 0),
        'spine': (g.lean * 0.45, -turn * 1.5, sway * 0.4),
        'chest': (g.lean * 0.3 + 0.8 * step, -turn * 0.7, 0),
        'neck': (-g.lean * 0.45 + g.look * 0.4 - 0.5 * step, turn * 0.7, 0),
        'head': (-g.lean * 0.45 + g.look * 0.6, turn * 0.5, -sway * 0.4),
        'upperArmL': (arm(p - 0.02) - g.lean * 0.6, 0, g.armOut),
        'upperArmR': (arm(p + 0.48) - g.lean * 0.6, 0, -g.armOut),
        'lowerArmL': (fore(p + 0.5), 0, 0),
        'lowerArmR': (fore(p), 0, 0),
      },
    ));
  }
  return groundKeys(Move(id, label, g.cycle, keys), LegSize.base);
}

final groundMoves = <Move>[
  _made('walkUpSlope', 'Walk up a slope (loop)'),
  _made('walkDownSlope', 'Walk down a slope (loop)'),
  _made('walkUpStairs', 'Walk up stairs (loop)'),
  _made('walkDownStairs', 'Walk down stairs (loop)'),
];
