/// The spider's moves: made from its rig, not keyed by hand, so each one
/// fits every body, leg length and leg count. Walking legs step in two
/// alternating sets (a spider's gait), any number of pairs.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'rig.dart';
import 'spec.dart';

/// A move: [pose] at any time from 0 to [duration] seconds.
class SpiderMove {
  const SpiderMove(
    this.id,
    this.label,
    this.duration,
    this.pose, {
    this.loop = true,
    this.group = 'battle',
    this.events = const [],
  });
  final String id, label;
  final double duration;
  final bool loop;

  /// 'field' (walking about) or 'battle'.
  final String group;

  /// Cues for a game: (time, what, where: an attach point).
  final List<(double, String, String)> events;
  final SpiderPose Function(SpiderRig rig, double t) pose;
}

double _ease(double t) {
  final x = t.clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// 0 before [a], 1 after [b], eased between.
double _ramp(double t, double a, double b) => _ease((t - a) / (b - a));

/// Up from 0 at [a] to 1 at [b], back to 0 at [c].
double _bump(double t, double a, double b, double c) =>
    t < b ? _ramp(t, a, b) : 1 - _ramp(t, b, c);

double _avgLeg(SpiderSpec s) {
  var sum = 0.0;
  for (final l in s.legs) {
    sum += l.total;
  }
  return sum / s.legs.length;
}

/// The stride and set of a walking leg.
class Gait {
  Gait(this.period, this.stride, this.lift, {this.duty = 0.58});
  final double period, stride, lift, duty;

  /// How fast the ground goes by under the feet (m/s, +Z).
  double get speed => stride / (duty * period);

  /// Where each foot is at [t] (world), stepping on the spot.
  Map<String, LegCommand> feet(SpiderRig rig, double t, {Vector3? shift}) {
    final out = <String, LegCommand>{};
    for (final l in rig.spec.legs) {
      if (l.feeler) continue;
      final set = (l.pair + (l.side > 0 ? 0 : 1)) % 2;
      final ph = (t / period + set * 0.5 + l.pair * 0.07) % 1.0;
      double z, y;
      if (ph < duty) {
        z = stride * (0.5 - ph / duty);
        y = 0;
      } else {
        final k = (ph - duty) / (1 - duty);
        z = stride * (-0.5 + _ease(k));
        y = lift * math.sin(math.pi * k);
      }
      out[l.suffix] = LegCommand(
        rig.restFoot[l.suffix]! + Vector3(0, y, z) + (shift ?? Vector3.zero()),
      );
    }
    return out;
  }
}

Gait walkGait(SpiderSpec s) =>
    Gait(1.1, 0.26 * _avgLeg(s), math.max(0.12 * s.height, 0.05 * s.u));
Gait runGait(SpiderSpec s) => Gait(
  0.56,
  0.4 * _avgLeg(s),
  math.max(0.2 * s.height, 0.08 * s.u),
  duty: 0.52,
);

/// Feelers held up and waving a little.
void _feelers(SpiderRig rig, Map<String, LegCommand> legs, double t) {
  for (final l in rig.spec.legs) {
    if (!l.feeler) continue;
    final w = math.sin(t * 5 + (l.side > 0 ? 0 : 1.7)) * 0.12;
    legs[l.suffix] = LegCommand(
      rig.restFoot[l.suffix]!,
      angles: SpiderRig.feelerAngles.plus(w, w * 0.5, w, 0),
      weight: 1,
    );
  }
}

/// The front [pairs] pairs (not feelers) raised by [k], with [extra]
/// angles added.
void _raise(
  SpiderRig rig,
  Map<String, LegCommand> legs,
  int pairs,
  double k,
  LegAngles Function(LegSpec l) angles,
) {
  if (k <= 0) return;
  // (A spider with two pairs stands on the back pair alone: it only
  // lifts its front pair a little.)
  final w = rig.spec.pairs <= 2 ? k * 0.35 : k;
  for (final l in rig.spec.legs) {
    if (l.feeler || l.pair >= pairs) continue;
    legs[l.suffix] = LegCommand(
      legs[l.suffix]?.foot ?? rig.restFoot[l.suffix]!,
      angles: angles(l),
      weight: w,
    );
  }
}

/// How many front pairs rear up (one on a short spider, two on more).
int _front(SpiderSpec s) => s.pairs >= 4 ? 2 : 1;

/// Its body points sampled (body space), for keeping it off the ground.
List<Vector3> _hull(SpiderSpec s) {
  final out = <Vector3>[];
  for (var i = -4; i <= 4; i++) {
    for (var k = 0; k < 12; k++) {
      final a = k * math.pi / 6;
      out.add(s.carapace.point(i / 4.4, a));
      out.add(s.abdomenJoint + s.abdomen.point(i / 4.4, a));
    }
  }
  return out;
}

final _hulls = Expando<List<Vector3>>();

/// The lowest point of the whole spider (body, abdomen, fan and legs,
/// roughly) in [p], above the ground.
double _lowest(SpiderRig rig, SpiderPose p) {
  final s = rig.spec;
  final world = rig.world(p);
  var lo = double.infinity;
  void at(String joint, Vector3 local, [double r = 0]) {
    lo = math.min(lo, world[joint]!.transformed3(local).y - r);
  }

  for (var i = -4; i <= 4; i++) {
    for (var k = 0; k < 12; k++) {
      final a = k * math.pi / 6;
      at('body', s.carapace.point(i / 4.4, a));
      at('abdomen', s.abdomen.point(i / 4.4, a));
    }
  }
  if (s.fan) {
    // The fan's rim, folded over the abdomen's back.
    final hinge = rig.bind['fan']!;
    final top =
        rig.bind['abdomen']! +
        s.abdomen.point(0, 0) +
        Vector3(0, 0.035 * s.u, 0);
    final dir = (top - hinge)..x = 0;
    dir.normalize();
    for (var i = 0; i <= 8; i++) {
      final a = -1.35 + 2.7 * i / 8;
      at(
        'fan',
        dir * (s.fanRadius * math.cos(a)) +
            Vector3(s.fanRadius * 0.95 * math.sin(a), 0, 0),
        0.02 * s.u,
      );
    }
  }
  for (final l in s.legs) {
    final f = 'foot${l.suffix}';
    at('thigh${l.suffix}', Vector3.zero(), l.radius);
    at('shin${l.suffix}', Vector3.zero(), l.radius);
    at(f, Vector3.zero(), l.radius);
    final toe =
        rig.bodyRest +
        rig.legPoints(l, rig.restAngles[l.suffix]!)[3] -
        rig.bind[f]!;
    at(f, toe, l.radius * 0.5);
  }
  return lo;
}

/// How far the body joint must drop (negative) for the body, turned by
/// [turn], to lie on the ground.
double _restOnGround(SpiderRig rig, Quaternion turn) {
  final hull = _hulls[rig.spec] ??= _hull(rig.spec);
  var lo = double.infinity;
  for (final p in hull) {
    lo = math.min(lo, turnBy(turn, p).y);
  }
  return -rig.spec.height - lo + 0.01 * rig.spec.u;
}

final spiderMoves = <SpiderMove>[
  SpiderMove('idle', 'Idle (loop)', 3.0, group: 'field', (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 3.0;
    final legs = <String, LegCommand>{};
    _feelers(rig, legs, t);
    // One front leg taps.
    final tap = _bump(t, 1.5, 1.8, 2.2);
    for (final l in s.legs) {
      if (l.pair == 0 && l.side > 0 && !l.feeler) {
        legs[l.suffix] = LegCommand(
          rig.restFoot[l.suffix]! +
              Vector3(0, tap * 0.25 * s.height, tap * 0.06 * s.u),
        );
      }
    }
    return SpiderPose(
      offset: Vector3(0, 0.012 * s.u * math.sin(w), 0),
      abdomenPitch: 0.04 * math.sin(w + 0.6),
      abdomenYaw: 0.02 * math.sin(w * 0.5),
      jaws: 0.08 + 0.08 * math.sin(w * 2),
      palps: 0.12 + 0.12 * math.sin(w * 2),
      palpsRight: 0.12 + 0.12 * math.sin(w * 2 + 1.4),
      legs: legs,
    );
  }),
  SpiderMove('battleIdle', 'Battle idle (loop)', 1.6, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 1.6;
    final legs = <String, LegCommand>{};
    _feelers(rig, legs, t);
    _raise(
      rig,
      legs,
      1,
      0.55 + 0.1 * math.sin(w),
      (l) => rig.restAngles[l.suffix]!.plus(-0.15, 0.55, 0.75, 0.6),
    );
    return SpiderPose(
      offset: Vector3(0, -0.12 * s.height + 0.02 * s.u * math.sin(w), 0),
      pitch: 0.12 + 0.03 * math.sin(w),
      abdomenPitch: 0.1 + 0.04 * math.sin(w + 1),
      jaws: 0.35 + 0.25 * math.sin(w * 2),
      palps: 0.35,
      legs: legs,
    );
  }),
  SpiderMove('walk', 'Walk (loop)', 1.1, group: 'field', (rig, t) {
    final s = rig.spec;
    final g = walkGait(s);
    final legs = g.feet(rig, t);
    _feelers(rig, legs, t);
    final w = 2 * math.pi * t / g.period;
    return SpiderPose(
      offset: Vector3(0, -0.02 * s.height + 0.012 * s.u * math.sin(2 * w), 0),
      roll: 0.02 * math.sin(w),
      abdomenYaw: 0.05 * math.sin(w),
      abdomenPitch: 0.03 * math.sin(2 * w),
      palps: 0.2 + 0.1 * math.sin(2 * w),
      legs: legs,
    );
  }),
  SpiderMove('run', 'Run (loop)', 0.56, group: 'field', (rig, t) {
    final s = rig.spec;
    final g = runGait(s);
    final legs = g.feet(rig, t);
    _feelers(rig, legs, t);
    final w = 2 * math.pi * t / g.period;
    return SpiderPose(
      offset: Vector3(0, -0.1 * s.height + 0.02 * s.u * math.sin(2 * w), 0),
      pitch: -0.04,
      roll: 0.03 * math.sin(w),
      abdomenYaw: 0.08 * math.sin(w),
      abdomenPitch: 0.06,
      palps: 0.4,
      legs: legs,
    );
  }),
  SpiderMove(
    'attack',
    'Bite (once)',
    1.3,
    loop: false,
    events: const [(0.55, 'hit', 'mouth')],
    (rig, t) {
      final s = rig.spec;
      final up = _bump(t, 0, 0.35, 0.55);
      final lunge = _bump(t, 0.35, 0.55, 1.15);
      final legs = <String, LegCommand>{};
      _feelers(rig, legs, t);
      _raise(
        rig,
        legs,
        _front(s),
        up,
        (l) => rig.restAngles[l.suffix]!.plus(-0.2, 1.0, 1.2, 1.0),
      );
      // Front feet strike forward as it lunges.
      for (final l in s.legs) {
        if (l.feeler || l.pair >= _front(s) || up > 0.5) continue;
        legs[l.suffix] = LegCommand(
          rig.restFoot[l.suffix]! + Vector3(0, 0, 0.35 * s.u * lunge),
          angles: legs[l.suffix]?.angles,
          weight: legs[l.suffix]?.weight ?? 0,
        );
      }
      return SpiderPose(
        offset: Vector3(
          0,
          0.18 * s.height * up - 0.12 * s.height * lunge,
          -0.12 * s.u * up + 0.42 * s.u * lunge,
        ),
        pitch: 0.45 * up - 0.18 * lunge,
        abdomenPitch: 0.15 * up,
        jaws: math.max(up, 1 - _ramp(t, 0.5, 0.6)) * (t < 0.6 ? 1 : 0),
        palps: 0.6 * up,
        legs: legs,
      );
    },
  ),
  SpiderMove(
    'castMagic',
    'Web shot (once)',
    1.6,
    loop: false,
    events: const [(0.8, 'cast', 'spinnerets')],
    (rig, t) {
      final s = rig.spec;
      final curl = _bump(t, 0, 0.55, 1.4);
      final jolt = _bump(t, 0.74, 0.8, 0.95);
      final legs = <String, LegCommand>{};
      _feelers(rig, legs, t);
      return SpiderPose(
        offset: Vector3(0, -0.15 * s.height * curl, -0.05 * s.u * jolt),
        pitch: -0.16 * curl,
        abdomenPitch: 1.0 * curl + 0.2 * jolt,
        jaws: 0.3 * curl,
        palps: 0.5 * curl,
        legs: legs,
      );
    },
  ),
  SpiderMove('hit', 'Hit (once)', 0.6, loop: false, (rig, t) {
    final s = rig.spec;
    final k = _bump(t, 0, 0.1, 0.6);
    final legs = <String, LegCommand>{};
    _feelers(rig, legs, t);
    for (final l in s.legs) {
      if (l.feeler) continue;
      legs[l.suffix] = LegCommand(
        rig.restFoot[l.suffix]!,
        angles: rig.restAngles[l.suffix]!.plus(0, 0.35, 0.3, 0.2),
        weight: 0.45 * k,
      );
    }
    return SpiderPose(
      offset: Vector3(0, 0.05 * s.height * k, -0.2 * s.u * k),
      pitch: 0.22 * k,
      roll: 0.06 * k,
      abdomenPitch: 0.2 * k,
      jaws: 0.7 * k,
      palps: 0.6 * k,
      legs: legs,
    );
  }),
  SpiderMove('guard', 'Guard (loop)', 1.4, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 1.4;
    final legs = <String, LegCommand>{};
    _feelers(rig, legs, t);
    _raise(
      rig,
      legs,
      _front(s),
      1,
      (l) => LegAngles(
        0.25 + 0.15 * l.pair,
        1.15,
        0.05,
        -0.9 + 0.05 * math.sin(w),
      ),
    );
    return SpiderPose(
      offset: Vector3(0, -0.3 * s.height, -0.04 * s.u),
      pitch: 0.2 + 0.02 * math.sin(w),
      abdomenPitch: 0.25,
      jaws: 0.15,
      palps: 0.5,
      legs: legs,
    );
  }),
  SpiderMove('dodge', 'Dodge, side skitter (once)', 0.7, loop: false, (rig, t) {
    final s = rig.spec;
    final k = _ramp(t, 0.05, 0.5);
    final hop = _bump(t, 0.05, 0.25, 0.5);
    final side = Vector3(0.6 * s.u * k, 0, 0);
    final legs = <String, LegCommand>{};
    _feelers(rig, legs, t);
    for (final l in s.legs) {
      if (l.feeler) continue;
      // Each foot lifts and lands again a little after the body.
      final fk = _ramp(t, 0.08 + 0.02 * l.pair, 0.48 + 0.02 * l.pair);
      final lift = math.sin(math.pi * fk) * 0.3 * s.height;
      legs[l.suffix] = LegCommand(
        rig.restFoot[l.suffix]! + Vector3(0.6 * s.u * fk, lift, 0),
      );
    }
    return SpiderPose(
      offset: side + Vector3(0, 0.12 * s.height * hop, 0),
      roll: -0.15 * hop,
      abdomenYaw: -0.15 * hop,
      legs: legs,
    );
  }),
  SpiderMove('ko', 'Knocked out, flips over (once)', 2.0, loop: false, (
    rig,
    t,
  ) {
    final s = rig.spec;
    final drop = _ramp(t, 0, 0.45);
    final flip = _ramp(t, 0.5, 1.25);
    final curl = _ramp(t, 0.35, 1.3);
    final legs = <String, LegCommand>{};
    for (final l in s.legs) {
      final rest = rig.restAngles[l.suffix]!;
      // Legs splay flat as it sinks, then curl up as it rolls over.
      final splay = LegAngles(rest.yaw, 0.05, -0.15, -0.35);
      final curled = LegAngles(
        rest.yaw * 0.85,
        -0.15,
        -1.75 - 0.1 * l.pair,
        -2.6,
      );
      legs[l.suffix] = LegCommand(
        rig.restFoot[l.suffix]!,
        angles: rest.lerp(splay, drop).lerp(curled, curl),
        weight: 1,
      );
    }
    final roll = math.pi * flip;
    final pitch = 0.1 * drop;
    final turn = rig.bodyTurn(SpiderPose(roll: roll, pitch: pitch));
    final ground = _restOnGround(rig, turn);
    // (Sinks onto its belly first, then stays on the ground as it rolls.)
    final y = drop * ground + (1 - drop) * 0;
    SpiderPose pose(double y) => SpiderPose(
      offset: Vector3(0, y, 0),
      pitch: pitch,
      roll: roll,
      abdomenPitch: -0.1 * curl,
      jaws: 0.5 * curl,
      palps: -0.4 * curl,
      legs: legs,
    );
    // (Legs and fan that would go through the ground lift it instead.)
    var at = math.max(y, ground);
    for (var k = 0; k < 2; k++) {
      final lo = _lowest(rig, pose(at));
      if (lo >= 0) break;
      at -= lo;
    }
    return pose(at);
  }),
  SpiderMove('victory', 'Victory (loop)', 2.2, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 2.2;
    final up = 0.85 + 0.15 * math.sin(w);
    final legs = <String, LegCommand>{};
    _feelers(rig, legs, t);
    _raise(rig, legs, _front(s), up, (l) {
      final wave = math.sin(w * 2 + (l.side > 0 ? 0 : math.pi) + l.pair);
      return rig.restAngles[l.suffix]!.plus(-0.1, 1.1 + 0.25 * wave, 1.2, 1.1);
    });
    return SpiderPose(
      offset: Vector3(0, 0.15 * s.height, -0.08 * s.u),
      pitch: 0.38,
      abdomenPitch: 0.2,
      abdomenYaw: 0.15 * math.sin(w * 2),
      jaws: 0.5 + 0.5 * math.sin(w * 4),
      palps: 0.7 + 0.2 * math.sin(w * 4),
      fan: 1,
      legs: legs,
    );
  }),
];

SpiderMove? spiderMove(String id) {
  for (final m in spiderMoves) {
    if (m.id == id) return m;
  }
  return null;
}

/// How far a move carries the spider: (speed along +Z in m/s for a walk
/// or run; else the root's offset [x, z] at its end).
(double?, List<double>?) spiderRoot(SpiderSpec s, String id) => switch (id) {
  'walk' => (walkGait(s).speed, null),
  'run' => (runGait(s).speed, null),
  'dodge' => (null, [0.6 * s.u, 0]),
  _ => (null, null),
};
