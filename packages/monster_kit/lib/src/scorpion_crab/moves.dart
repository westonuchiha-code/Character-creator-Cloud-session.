/// The scorpion / crab's moves: made from its rig, not keyed by hand, so
/// each fits every shell, back, tail, claw and leg count. Walking legs
/// step in two alternating sets, any number of pairs; claws pinch, rise
/// and guard; a tail curls, cocks and strikes (a crab with no tail
/// smashes with its claws instead).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../spider/rig.dart' show LegAngles, LegCommand, turnBy;
import 'rig.dart';
import 'spec.dart';

/// A move: [pose] at any time from 0 to [duration] seconds.
class ScMove {
  const ScMove(
    this.id,
    this.label,
    this.duration,
    this.pose, {
    this.loop = true,
    this.group = 'battle',
    this.events,
  });
  final String id, label;
  final double duration;
  final bool loop;

  /// 'field' (walking about) or 'battle'.
  final String group;

  /// Cues for a game: (time, what, where: an attach point), for a spec.
  final List<(double, String, String)> Function(ScorpionCrabSpec s)? events;
  final ScPose Function(ScorpionCrabRig rig, double t) pose;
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

double _avgLeg(ScorpionCrabSpec s) {
  var sum = 0.0;
  for (final l in s.legs) {
    sum += l.total;
  }
  return sum / s.legs.length;
}

/// Claws up and out, open: a threat, a cheer, a spell.
const _up = ClawAngles.deg(70, 45, 25, 80, 0, 60);

/// Reaching forward to pinch.
const _strike = ClawAngles.deg(35, 5, 5, 0, -5, -10);

/// Brought down hard in front (a tailless smash).
const _smash = ClawAngles.deg(40, -20, 5, -35, -5, -45);

/// Held up before the face.
const _guard = ClawAngles.deg(50, 25, 5, 60, -15, 45);

/// Tucked in under (knocked out).
const _tuck = ClawAngles.deg(60, -30, -10, -50, -30, -40);

/// The stride and set of a walking leg.
class ScGait {
  ScGait(this.period, this.stride, this.lift, {this.duty = 0.58});
  final double period, stride, lift, duty;

  /// How fast the ground goes by under the feet (m/s, +Z).
  double get speed => stride / (duty * period);

  /// Where each foot is at [t] (world), stepping on the spot.
  Map<String, LegCommand> feet(ScorpionCrabRig rig, double t) {
    final out = <String, LegCommand>{};
    for (final l in rig.spec.legs) {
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
      out[l.suffix] = LegCommand(rig.restFoot[l.suffix]! + Vector3(0, y, z));
    }
    return out;
  }
}

/// How much of a stride legs made of stones have room for, side by side.
double _strideRoom(ScorpionCrabSpec s) =>
    s.stony ? math.min(1, 3 / math.max(1, s.pairs - 1)) : 1;

ScGait scWalkGait(ScorpionCrabSpec s) => ScGait(
  1.1,
  0.26 * _strideRoom(s) * _avgLeg(s),
  math.max(0.12 * s.height, 0.04 * s.u),
);
ScGait scRunGait(ScorpionCrabSpec s) => ScGait(
  0.6,
  (s.stony ? 0.3 * _strideRoom(s) : 0.4) * _avgLeg(s),
  math.max(0.2 * s.height, 0.06 * s.u),
  duty: 0.52,
);

// ---- Battle moves that start and end in the battle idle ----

/// Slow, then all at once: a strike from 0 at [a] to 1 at [b].
double _snap(double t, double a, double b) {
  final x = ((t - a) / (b - a)).clamp(0.0, 1.0);
  return x * x * x;
}

/// The battle idle's first moment: where these moves start and end.
ScPose _ready(ScorpionCrabRig rig) =>
    scorpionCrabMove('battleIdle')!.pose(rig, 0);

/// How a move carries the body from the battle idle: metres and radians
/// added to it, as far as its legs reach (all 0 at its start and end).
class _Sway {
  const _Sway({
    this.y = 0,
    this.z = 0,
    this.yaw = 0,
    this.pitch = 0,
    this.roll = 0,
  });
  final double y, z, yaw, pitch, roll;
}

/// The battle idle carried by [w], [k] of it, and [spin] round and
/// [ahead] metres on stepping feet. [claws] says where each claw goes
/// (null: held as in the battle idle).
ScPose _swayed(
  ScorpionCrabRig rig,
  _Sway w,
  double k, {
  double spin = 0,
  double ahead = 0,
  double hop = 0,
  ClawAngles Function(ClawSpec c, ClawAngles ready)? claws,
  double openL = 0,
  double openR = 0,
  double tailCurl = 0,
  double tailYaw = 0,
  double tailStrike = 0,
  double eyeFold = 0,
  double feelers = 0,
  double feelerWave = 0,
  Map<String, LegCommand>? legs,
}) {
  final r = _ready(rig);
  ClawAngles? claw(int side) {
    for (final c in rig.spec.claws) {
      if (c.side != side) continue;
      final was = c.rest.lerp(r.clawL!, r.clawWeight);
      return claws?.call(c, was) ?? was;
    }
    return null;
  }

  return ScPose(
    offset: r.offset + Vector3(0, w.y, w.z) * k + Vector3(0, hop, ahead),
    yaw: r.yaw + w.yaw * k + spin,
    pitch: r.pitch + w.pitch * k,
    roll: r.roll + w.roll * k,
    backPitch: r.backPitch,
    tailCurl: r.tailCurl + tailCurl,
    tailYaw: r.tailYaw + tailYaw,
    tailStrike: tailStrike,
    clawL: claw(1),
    clawR: claw(-1),
    clawWeight: 1,
    openL: r.openL + openL,
    openR: r.openR + openR,
    eyeFold: eyeFold,
    feelers: r.feelers + feelers,
    feelerWave: r.feelerWave + feelerWave,
    legs: legs,
  );
}

final _shares = Expando<Map<String, double>>();

/// The most (0 to 1) of something move [id] does that still [fits].
double _most(ScorpionCrabRig rig, String id, bool Function(double k) fits) {
  final known = _shares[rig] ??= {};
  return known[id] ??= () {
    if (fits(1)) return 1.0;
    var a = 0.0, b = 1.0;
    for (var i = 0; i < 8; i++) {
      final m = (a + b) / 2;
      if (fits(m)) {
        a = m;
      } else {
        b = m;
      }
    }
    return a;
  }();
}

/// The feet of one made of stones, that step along as its body goes [by]
/// at [t] (its legs have no room to lean so far past each other); none for
/// any other, which stands where it is.
Map<String, LegCommand> _stepping(
  ScorpionCrabRig rig,
  double t,
  double Function(double t) by,
) {
  if (!rig.spec.stony) return {};
  final s = rig.spec;
  final z = by(t) * 0.75;
  final fast = (by(t + 0.02) - by(t - 0.02)).abs() / 0.04;
  final up = 0.2 * s.height * (1 - math.exp(-fast / (0.5 * s.u)));
  return {
    for (final l in s.legs)
      l.suffix: LegCommand(rig.restFoot[l.suffix]! + Vector3(0, up, z)),
  };
}

/// How much of a move's sway its standing legs can follow with their feet
/// where [pose] puts them.
double _reach(
  ScorpionCrabRig rig,
  String id,
  double duration,
  ScPose Function(double t, double k) pose,
) => _most(rig, '$id reach', (k) {
  final n = (duration * 20).ceil();
  for (var i = 0; i <= n; i++) {
    final p = pose(duration * i / n, k);
    if (rig.spec.stony && !rig.legsClear(p)) return false;
    final inv = rig.bodyTurn(p).conjugated();
    final at = rig.bodyRest + p.offset;
    for (final l in rig.spec.legs) {
      final stands = p.legs[l.suffix]?.foot ?? rig.restFoot[l.suffix]!;
      // (A foot in the air may trail.)
      if (stands.y > l.toeLift + 1e-6) continue;
      final foot = turnBy(inv, stands - at);
      final toe = rig.legPoints(l, rig.solve(l, foot))[3];
      if ((toe - foot).length > 0.004 * rig.spec.u) return false;
    }
  }
  return true;
});

/// Whether the tail in [p] keeps out of the shell and the back.
bool _tailClear(ScorpionCrabRig rig, ScPose p) {
  final s = rig.spec;
  final tail = s.tail!;
  final world = rig.world(p);
  final body = Matrix4.inverted(world['body']!);
  final pts = [
    for (final j in rig.tailJoints)
      body.transformed3(world[j]!.getTranslation()),
  ];
  // (And its end.)
  final last = rig.tailJoints.last;
  final end =
      tail.points.last +
      (tail.kind == 'curled' || tail.kind == 'straight'
          ? tailDir(tail.tipTheta) *
                ((tail.points.last - tail.points[tail.points.length - 2])
                        .length *
                    0.8)
          : Vector3.zero());
  pts.add(
    body.transformed3(
      world[last]!.transformed3(end + rig.bodyRest - rig.bind[last]!),
    ),
  );
  for (var i = 1; i + 1 < pts.length; i++) {
    for (final f in const [0.5, 1.0]) {
      final q = pts[i] + (pts[i + 1] - pts[i]) * f;
      final r = tail.radii[math.min(i, tail.radii.length - 1)];
      if (s.inBody(q, r * (s.stony ? 1.4 : 0.9))) {
        return false;
      }
    }
  }
  // (A spike has only its two ends: its outer half.)
  if (pts.length == 2) {
    for (final f in const [0.5, 0.75, 1.0]) {
      if (s.inBody(pts[0] + (pts[1] - pts[0]) * f, 0)) return false;
    }
  }
  return true;
}

/// The tail's end's way at rest ([tailDir]).
double _tipWay(ScorpionCrabSpec s) => s.tail!.tipTheta;

/// The tail held straight out behind.
double _uncurled(ScorpionCrabSpec s) =>
    s.tail == null ? 0 : math.min(0, _tipWay(s) - 165 * math.pi / 180);

/// The tail arched over, its end aimed over the head.
double _arched(ScorpionCrabSpec s) =>
    s.tail == null ? 0 : (_tipWay(s) - 0.35).clamp(0.3, 2.6);

const _whirlTime = 2.0, _whirlGo = 0.82, _whirlEnd = 1.36;

/// How far round the whirl is (0 to 1).
double _whirled(double t) => _ramp(t, _whirlGo, _whirlEnd);

/// When the whirl has turned [turn] radians from where it was wound up.
double _whirlAt(double turn) {
  var a = _whirlGo, b = _whirlEnd;
  for (var i = 0; i < 20; i++) {
    final m = (a + b) / 2;
    if (_whirled(m) * 2 * math.pi < turn) {
      a = m;
    } else {
      b = m;
    }
  }
  return a;
}

/// [t] on the nearest hundredth (a cue's time in the file).
double _time(double t) => (t * 100).round() / 100;

/// Whirl: winds itself up low, tail (or claws) stretched out, and holds
/// it; then spins right round off the ground, sweeping all before it.
ScPose _whirl(ScorpionCrabRig rig, double t) {
  final s = rig.spec;
  final f = _whirled(t);
  final spin = -2 * math.pi * f;
  _Sway sway(double t) {
    final wound = _ramp(t, 0.05, 0.62) * (1 - _ramp(t, _whirlGo, 0.98));
    final over = _bump(t, 1.26, 1.44, 1.9);
    final low = _ramp(t, 0.05, 0.5) * (1 - _ramp(t, _whirlGo, 0.94));
    return _Sway(
      yaw:
          0.55 * wound +
          0.03 * _bump(t, 0.6, 0.7, 0.82) * math.sin(t * 60) -
          0.22 * over,
      y: (-0.2 * low - 0.22 * _bump(t, 1.28, 1.4, 1.75)) * s.height,
      roll: 0.1 * wound - 0.08 * over,
      pitch: -0.06 * low,
    );
  }

  Map<String, LegCommand> legs(double t) {
    final x = ((t - _whirlGo) / (_whirlEnd - _whirlGo)).clamp(0.0, 1.0);
    if (x <= 0 || x >= 1) return {};
    final up = 0.5 * s.height * math.sin(math.pi * x);
    final turn = Quaternion.axisAngle(
      Vector3(0, 1, 0),
      // (Stone legs have no room to trail behind the body.)
      -2 * math.pi * (s.stony ? _ease(x) : _ramp(x, 0.06, 0.94)),
    );
    return {
      for (final l in s.legs)
        l.suffix: LegCommand(
          turnBy(turn, rig.restFoot[l.suffix]!) + Vector3(0, up, 0),
        ),
    };
  }

  final k = _reach(
    rig,
    'whirl',
    _whirlTime,
    (t, k) => _swayed(
      rig,
      sway(t),
      k,
      spin: -2 * math.pi * _whirled(t),
      legs: legs(t),
    ),
  );
  final out = _ramp(t, 0.05, 0.6) * (1 - _ramp(t, 1.36, 1.9));
  final fling = _ramp(t, _whirlGo, 0.95) * (1 - _ramp(t, 1.2, 1.5));
  return _swayed(
    rig,
    sway(t),
    k,
    spin: spin,
    hop: 0.42 * s.height * math.sin(math.pi * f),
    claws: (c, was) => was.lerp(
      s.tail == null
          ? const ClawAngles.deg(88, 12, 82, 6, 76, 0)
          : const ClawAngles.deg(60, 35, 10, 40, -15, 25),
      out,
    ),
    openL: (s.tail == null ? 0.5 : -0.4) * out,
    openR: (s.tail == null ? 0.5 : -0.4) * out,
    tailCurl: (_uncurled(s) - 0.25) * out,
    // (Drags behind the turn.)
    tailYaw:
        -0.45 * _ramp(t, 0.1, 0.6) * (1 - _ramp(t, 0.8, 0.95)) + 0.5 * fling,
    feelers: -0.3 * out,
    eyeFold: 0.7 * fling,
    legs: legs(t),
  );
}

const _swipeTime = 0.75, _swipeHit = 0.26;

/// Claw swipe: one claw thrown open and wide, then hooked across the
/// front with the whole body turning in behind it. With no claws it
/// butts with its shell, further in.
ScPose _swipe(ScorpionCrabRig rig, double t) {
  final s = rig.spec;
  final bare = s.claws.isEmpty;
  _Sway sway(double t) {
    final cock = _bump(t, 0, 0.14, _swipeHit);
    final hit = _snap(t, 0.14, _swipeHit) * (1 - _ramp(t, 0.38, 0.72));
    if (bare) {
      // Dips its front, then tosses it up into the foe.
      final toss = _bump(t, 0.2, 0.32, 0.6);
      return _Sway(
        y: (-0.15 * cock + 0.12 * hit) * s.height,
        z: (-0.12 * cock + 0.12 * hit) * s.u,
        pitch: -0.12 * cock - 0.1 * hit + 0.42 * toss,
      );
    }
    return _Sway(
      y: (-0.08 * cock + 0.05 * hit) * s.height,
      z: (-0.05 * cock + 0.1 * hit) * s.u,
      yaw: 0.32 * cock - 0.42 * hit,
      pitch: 0.06 * cock - 0.05 * hit,
      roll: 0.08 * cock - 0.07 * hit,
    );
  }

  // A hop in on all its feet, and steps back in two sets (a hop back, for
  // the shell butt).
  final far = (bare ? 0.36 : 0.16) * s.u;
  final homes = bare
      ? const [(0.42, 0.66), (0.42, 0.66)]
      : const [(0.38, 0.56), (0.55, 0.73)];
  double part(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);
  double ahead(double t, double k) =>
      far *
      k *
      (_ramp(t, 0.13, _swipeHit) -
          (_ramp(t, homes[0].$1, homes[0].$2) +
                  _ramp(t, homes[1].$1, homes[1].$2)) /
              2);
  Map<String, LegCommand> legs(double t, double k) {
    final out = <String, LegCommand>{};
    for (final l in s.legs) {
      final (a, b) = homes[(l.pair + (l.side > 0 ? 0 : 1)) % 2];
      final go = part(t, 0.13, _swipeHit), back = part(t, a, b);
      final up = 0.18 * (math.sin(math.pi * go) + math.sin(math.pi * back));
      final foot =
          rig.restFoot[l.suffix]! +
          Vector3(
            0,
            up * s.height,
            far * k * (_ramp(go, 0.08, 0.92) - _ramp(back, 0.08, 0.92)),
          );
      out[l.suffix] = LegCommand(foot);
    }
    return out;
  }

  final step = _reach(
    rig,
    'swipe step',
    _swipeTime,
    (t, k) =>
        _swayed(rig, const _Sway(), 1, ahead: ahead(t, k), legs: legs(t, k)),
  );
  final k = _reach(
    rig,
    'swipe',
    _swipeTime,
    (t, k) =>
        _swayed(rig, sway(t), k, ahead: ahead(t, step), legs: legs(t, step)),
  );
  final cock = _ramp(t, 0, 0.13), hit = _snap(t, 0.14, _swipeHit);
  final home = 1 - _ramp(t, 0.4, 0.73);
  final shut = _ramp(t, _swipeHit - 0.02, _swipeHit + 0.05);
  return _swayed(
    rig,
    sway(t),
    k,
    ahead: ahead(t, step),
    claws: (c, was) => c.side > 0
        ? was.lerp(
            const ClawAngles.deg(
              100,
              30,
              80,
              35,
              50,
              20,
            ).lerp(const ClawAngles.deg(28, 8, 0, 0, -20, -4), hit),
            cock * home,
          )
        : was.lerp(_guard, 0.7 * cock * home),
    openL: (0.55 * (1 - shut) - 0.45 * shut) * cock * home,
    openR: -0.3 * cock * home,
    tailYaw: (0.35 * cock * (1 - hit) - 0.35 * hit) * home,
    feelers: 0.2 * cock * home,
    legs: legs(t, step),
  );
}

const _toxicTime = 1.9, _toxicHit = 0.86;

/// Toxic spray: the tail arches right over the head, quivers full, and
/// squirts. A crab with no tail rears back foaming at the mouth, then
/// blows the froth out over its foe.
ScPose _toxic(ScorpionCrabRig rig, double t) {
  final s = rig.spec;
  final has = s.tail != null;
  final fill = _ramp(t, 0.05, 0.6) * (1 - _snap(t, 0.74, _toxicHit));
  final spit = _snap(t, 0.74, _toxicHit) * (1 - _ramp(t, 1.3, 1.85));
  final pump = _ramp(t, 0.8, 0.9) * (1 - _ramp(t, 1.2, 1.34));
  _Sway sway(double t) {
    final fill = _ramp(t, 0.05, 0.6) * (1 - _snap(t, 0.74, _toxicHit));
    final spit = _snap(t, 0.74, _toxicHit) * (1 - _ramp(t, 1.3, 1.85));
    return has
        // Head down, back end up: aimed along the body.
        ? _Sway(
            y: (0.02 * fill + 0.12 * spit) * s.height,
            z: (-0.1 * fill + 0.1 * spit) * s.u,
            pitch: -0.1 * fill - 0.3 * spit,
          )
        : _Sway(
            y: (0.12 * fill - 0.04 * spit) * s.height,
            z: (-0.12 * fill + 0.13 * spit) * s.u,
            pitch: 0.38 * fill - 0.1 * spit,
          );
  }

  final k = _reach(
    rig,
    'toxic',
    _toxicTime,
    (t, k) => _swayed(rig, sway(t), k),
  );
  final quiver = _bump(t, 0.4, 0.65, 0.78) * math.sin(t * 70);
  final jet = pump * math.sin((t - 0.8) * 32);
  // (A tail that already curls over straightens up tall first; one held
  // out behind starts to rise.)
  final drawn = !has || _tipWay(s) > 1.2 ? 0.55 * _arched(s) : -0.85;
  double curl(double room) =>
      (drawn * fill + _arched(s) * spit + 0.05 * quiver) * room;
  final room = !has
      ? 1.0
      : _most(rig, 'toxic tail', (room) {
          for (final x in const [0.3, 0.6, 1.0, 1.15]) {
            if (!_tailClear(
              rig,
              _swayed(
                rig,
                const _Sway(),
                0,
                tailCurl: _arched(s) * x * room,
                tailStrike: 0.4 * x * room,
              ),
            )) {
              return false;
            }
          }
          return true;
        });
  // Froth: the claws come in to the mouth, then fling wide.
  const atMouth = ClawAngles.deg(58, 10, 0, 30, -40, 10);
  const wide = ClawAngles.deg(75, 40, 45, 60, 25, 45);
  return _swayed(
    rig,
    sway(t),
    k,
    claws: (c, was) => has
        ? was.lerp(const ClawAngles.deg(72, 10, 40, 15, 10, 5), fill + spit)
        : was.lerp(atMouth, fill).lerp(wide, spit),
    openL: 0.4 * spit - 0.4 * fill,
    openR: 0.4 * spit - 0.4 * fill,
    tailCurl: curl(room),
    tailStrike: room * (0.35 * spit + 0.1 * jet),
    tailYaw: 0.05 * quiver,
    eyeFold: has ? 0 : 0.5 * fill,
    feelers: has ? -0.2 * spit : 0.4 * fill + 0.1 * jet,
    feelerWave: 0.2 * jet,
  );
}

const _clackTime = 2.2, _clackCall = 1.42;

/// When the claws clack (a leg beats, on one with no claws).
const scorpionCrabClacks = [0.45, 0.72, 0.95, 1.14, 1.29, _clackCall];

/// Clack for help: stands up tall, claws high, and clacks them quicker
/// and quicker, stamping, till the last one rings out. With no claws its
/// front legs beat the ground.
ScPose _clack(ScorpionCrabRig rig, double t) {
  final s = rig.spec;
  final bare = s.claws.isEmpty;
  final on = _ramp(t, 0, 0.35) * (1 - _ramp(t, 1.65, 2.15));
  final last = _bump(t, 1.34, _clackCall, 1.75);
  // 1 the moment a pair snaps shut, falling off after.
  var snap = 0.0;
  var beat = 0;
  for (final (i, c) in scorpionCrabClacks.indexed) {
    snap = math.max(snap, _bump(t, c - 0.06, c, c + 0.13));
    if (t > c + 0.06) beat = i + 1;
  }
  _Sway sway(double t, double snap) => _Sway(
    y: (0.2 * on - 0.12 * snap + 0.12 * last) * s.height,
    z: -0.06 * on * s.u,
    pitch: (0.2 + 0.14 * last) * on - 0.05 * snap,
    roll: 0.05 * snap * (beat.isEven ? 1 : -1),
  );
  final k = _most(rig, 'clack reach', (k) {
    for (final (rise, snap, last) in const [
      (1.0, 0.0, 0.0),
      (1.0, 1.0, 0.0),
      (1.0, 0.0, 1.0),
      (1.0, 1.0, 1.0),
    ]) {
      for (final roll in const [0.05, -0.05]) {
        final p = _swayed(
          rig,
          _Sway(
            y: (0.2 * rise - 0.12 * snap + 0.12 * last) * s.height,
            z: -0.06 * s.u,
            pitch: 0.2 + 0.14 * last - 0.05 * snap,
            roll: roll,
          ),
          k,
        );
        if (s.stony && !rig.legsClear(p)) return false;
        final inv = rig.bodyTurn(p).conjugated();
        final at = rig.bodyRest + p.offset;
        for (final l in s.legs) {
          if (bare && l.pair == 0) continue;
          final foot = turnBy(inv, rig.restFoot[l.suffix]! - at);
          final toe = rig.legPoints(l, rig.solve(l, foot))[3];
          if ((toe - foot).length > 0.004 * s.u) return false;
        }
      }
    }
    return true;
  });
  final legs = <String, LegCommand>{};
  if (bare) {
    // Up in front, down on the beat, both together.
    for (final l in s.legs) {
      if (l.pair != 0) continue;
      legs[l.suffix] = LegCommand(
        rig.restFoot[l.suffix]!,
        angles: rig.restAngles[l.suffix]!.plus(-0.2, 0.8, 0.9, 0.7),
        weight: on * (1 - snap),
      );
    }
  }
  final rattle = on * math.sin(t * 46);
  return _swayed(
    rig,
    sway(t, snap),
    k,
    claws: (c, was) => was.lerp(_up, on),
    openL: on * (0.55 - 1.0 * snap),
    openR: on * (0.2 - 0.95 * snap),
    tailYaw: 0.12 * rattle,
    feelers: 0.3 * on,
    feelerWave: 0.25 * rattle,
    legs: legs,
  );
}

final scorpionCrabMoves = <ScMove>[
  ScMove('idle', 'Idle (loop)', 3.0, group: 'field', (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 3.0;
    return ScPose(
      offset: Vector3(0, 0.01 * s.u * math.sin(w), 0),
      backPitch: 0.03 * math.sin(w + 0.6),
      tailCurl: 0.06 * math.sin(w),
      tailYaw: 0.12 * math.sin(w * 0.5 * 2),
      clawL: _up,
      clawWeight: 0.06 + 0.06 * math.sin(w),
      openL: 0.15 + 0.15 * math.sin(w * 2),
      openR: 0.15 + 0.15 * math.sin(w * 2 + 1.4),
      feelers: 0.1 + 0.08 * math.sin(w * 2),
      feelerWave: 0.12 * math.sin(w * 3),
    );
  }),
  ScMove('battleIdle', 'Battle idle (loop)', 1.6, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 1.6;
    return ScPose(
      offset: Vector3(0, -0.08 * s.height + 0.012 * s.u * math.sin(w), 0),
      pitch: 0.06 + 0.02 * math.sin(w),
      backPitch: 0.06,
      tailCurl: 0.25 + 0.08 * math.sin(w),
      tailYaw: 0.08 * math.sin(w),
      clawL: _up,
      clawWeight: 0.35 + 0.08 * math.sin(w),
      openL: 0.45 + 0.35 * math.sin(w * 2),
      openR: 0.45 + 0.35 * math.sin(w * 2 + 1.2),
      feelers: 0.3,
      feelerWave: 0.15 * math.sin(w * 2),
    );
  }),
  ScMove('walk', 'Walk (loop)', 1.1, group: 'field', (rig, t) {
    final s = rig.spec;
    final g = scWalkGait(s);
    final w = 2 * math.pi * t / g.period;
    return ScPose(
      offset: Vector3(0, -0.02 * s.height + 0.01 * s.u * math.sin(2 * w), 0),
      roll: 0.02 * math.sin(w),
      backYaw: 0.04 * math.sin(w),
      tailYaw: 0.1 * math.sin(w),
      tailCurl: 0.04 * math.sin(2 * w),
      clawL: _strike,
      clawWeight: 0.12 + 0.05 * math.sin(w),
      openL: 0.1,
      openR: 0.1,
      feelers: 0.15,
      feelerWave: 0.1 * math.sin(2 * w),
      legs: g.feet(rig, t),
    );
  }),
  ScMove('run', 'Run (loop)', 0.6, group: 'field', (rig, t) {
    final s = rig.spec;
    final g = scRunGait(s);
    final w = 2 * math.pi * t / g.period;
    return ScPose(
      offset: Vector3(0, -0.08 * s.height + 0.015 * s.u * math.sin(2 * w), 0),
      pitch: -0.04,
      roll: 0.03 * math.sin(w),
      backYaw: (s.stony ? 0.02 : 0.06) * math.sin(w),
      tailYaw: 0.14 * math.sin(w),
      tailCurl: 0.1,
      clawL: _strike,
      clawWeight: 0.3,
      feelers: 0.3,
      legs: g.feet(rig, t),
    );
  }),
  ScMove(
    'attack',
    'Pinch (once)',
    1.2,
    loop: false,
    events: (s) => [(0.55, 'hit', s.claws.isEmpty ? 'mouth' : 'claw_L')],
    (rig, t) {
      final s = rig.spec;
      final up = _bump(t, 0, 0.3, 0.55);
      final lunge = _bump(t, 0.3, 0.55, 1.1);
      final reach = _ramp(t, 0.25, 0.5);
      final open = t < 0.5 ? _ramp(t, 0.05, 0.35) : 1 - _ramp(t, 0.5, 0.58);
      return ScPose(
        offset: Vector3(
          0,
          0.06 * s.height * up,
          -0.06 * s.u * up + 0.28 * s.u * lunge,
        ),
        pitch: 0.18 * up - 0.12 * lunge,
        backPitch: 0.1 * up,
        tailCurl: 0.2 * up,
        clawL: _up.lerp(_strike, reach),
        clawWeight: math.max(up, lunge),
        openL: open,
        openR: open,
        feelers: 0.4 * up,
        legs: _stepping(rig, t, (t) => 0.28 * s.u * _bump(t, 0.3, 0.55, 1.1)),
      );
    },
  ),
  ScMove(
    'sting',
    'Tail strike (once; a crab smashes)',
    1.4,
    loop: false,
    events: (s) => [
      (
        0.6,
        'hit',
        s.tail != null
            ? 'tail_tip'
            : s.claws.isEmpty
            ? 'mouth'
            : 'claw_L',
      ),
    ],
    (rig, t) {
      final s = rig.spec;
      final cock = _bump(t, 0, 0.42, 0.6);
      final hit = _bump(t, 0.45, 0.6, 1.25);
      if (s.tail == null) {
        // Claws up, then brought down hard.
        final raise = _bump(t, 0, 0.42, 0.62);
        return ScPose(
          offset: Vector3(0, 0.05 * s.height * raise, 0.1 * s.u * hit),
          pitch: 0.2 * raise - 0.12 * hit,
          clawL: _up.lerp(_smash, _ramp(t, 0.42, 0.6)),
          clawWeight: math.max(raise, hit),
          openL: 0.2 * raise,
          openR: 0.2 * raise,
          eyeFold: 0.4 * hit,
        );
      }
      // (A tail of stones is thick: it strikes as far as it has room.)
      final room = !s.stony
          ? 1.0
          : _most(
              rig,
              'sting tail',
              (k) => _tailClear(
                rig,
                ScPose(
                  backPitch: -0.05,
                  tailCurl: 0.45 * k,
                  tailStrike: 1.1 * k,
                ),
              ),
            );
      return ScPose(
        offset: Vector3(0, -0.04 * s.height * cock, 0.08 * s.u * hit),
        pitch: -0.08 * cock + 0.1 * hit,
        backPitch: 0.12 * cock - 0.05 * hit,
        tailCurl: -0.35 * cock + 0.45 * hit * room,
        tailStrike: 1.1 * hit * room,
        clawL: _guard,
        clawWeight: 0.4 * math.max(cock, hit),
        openL: 0.3 * cock,
        openR: 0.3 * cock,
      );
    },
  ),
  ScMove(
    'castMagic',
    'Cast magic (once)',
    1.6,
    loop: false,
    events: (_) => const [(0.8, 'cast', 'core')],
    (rig, t) {
      final s = rig.spec;
      final rise = _bump(t, 0, 0.6, 1.4);
      final jolt = _bump(t, 0.74, 0.8, 0.95);
      return ScPose(
        offset: Vector3(0, 0.08 * s.height * rise, -0.04 * s.u * jolt),
        pitch: 0.22 * rise,
        backPitch: 0.1 * rise,
        tailCurl: 0.3 * rise + 0.15 * jolt,
        tailYaw: 0.1 * math.sin(t * 30) * rise,
        clawL: _up,
        clawWeight: rise,
        openL: rise,
        openR: rise,
        feelers: 0.6 * rise,
      );
    },
  ),
  ScMove(
    'whirl',
    'Whirl, heavy, hits everyone (once)',
    _whirlTime,
    _whirl,
    loop: false,
    // (When the tail, a claw or a front leg passes the front.)
    events: (s) => [
      s.tail != null
          ? (_time(_whirlAt(math.pi)), 'hit', 'tail_tip')
          : s.claws.isNotEmpty
          ? (_time(_whirlAt(math.pi / 2)), 'hit', 'claw_L')
          : (_time(_whirlAt(s.legs.first.restYaw)), 'hit', 'leg_L'),
    ],
  ),
  ScMove(
    'clawSwipe',
    'Claw swipe, quick (once)',
    _swipeTime,
    _swipe,
    loop: false,
    events: (s) => [(_swipeHit, 'hit', s.claws.isEmpty ? 'mouth' : 'claw_L')],
  ),
  ScMove(
    'toxicSpray',
    'Toxic spray, poison (once; a crab froths)',
    _toxicTime,
    _toxic,
    loop: false,
    events: (s) {
      final at = s.tail == null ? 'mouth' : 'tail_tip';
      return [(_toxicHit, 'cast', at), (_toxicHit, 'poison', at)];
    },
  ),
  ScMove(
    'clackCall',
    'Clack for help (once)',
    _clackTime,
    _clack,
    loop: false,
    events: (_) => const [(_clackCall, 'call', 'core')],
  ),
  ScMove('hit', 'Hit (once)', 0.6, loop: false, (rig, t) {
    final s = rig.spec;
    final k = _bump(t, 0, 0.1, 0.6);
    return ScPose(
      offset: Vector3(0, 0.04 * s.height * k, -0.16 * s.u * k),
      pitch: 0.18 * k,
      roll: 0.06 * k,
      backPitch: -0.1 * k,
      tailCurl: -0.25 * k,
      clawL: _guard,
      clawWeight: 0.5 * k,
      openL: 0.8 * k,
      openR: 0.8 * k,
      eyeFold: 0.7 * k,
      feelers: -0.2 * k,
    );
  }),
  ScMove('guard', 'Guard (loop)', 1.4, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 1.4;
    return ScPose(
      offset: Vector3(0, -0.25 * s.height, -0.03 * s.u),
      pitch: 0.12 + 0.02 * math.sin(w),
      backPitch: 0.08,
      tailCurl: 0.35 + 0.04 * math.sin(w),
      clawL: _guard,
      clawWeight: 1,
      openL: 0.05,
      openR: 0.05,
      eyeFold: 1,
      feelers: -0.2,
    );
  }),
  ScMove('dodge', 'Dodge, side skitter (once)', 0.7, loop: false, (rig, t) {
    final s = rig.spec;
    final k = _ramp(t, 0.05, 0.5);
    final hop = _bump(t, 0.05, 0.25, 0.5);
    final legs = <String, LegCommand>{};
    for (final l in s.legs) {
      // Each foot lifts and lands again a little after the body.
      final fk = s.stony
          ? _ramp(t, 0.05 + 0.004 * l.pair, 0.5 + 0.004 * l.pair)
          : _ramp(t, 0.08 + 0.02 * l.pair, 0.48 + 0.02 * l.pair);
      final lift = math.sin(math.pi * fk) * 0.3 * s.height;
      legs[l.suffix] = LegCommand(
        rig.restFoot[l.suffix]! + Vector3(0.6 * s.u * fk, lift, 0),
      );
    }
    return ScPose(
      offset: Vector3(0.6 * s.u * k, 0.1 * s.height * hop, 0),
      roll: -0.12 * hop,
      backYaw: (s.stony ? -0.03 : -0.12) * hop,
      tailYaw: -0.3 * hop,
      clawL: _guard,
      clawWeight: 0.4 * hop,
      eyeFold: 0.5 * hop,
      legs: legs,
    );
  }),
  ScMove('ko', 'Knocked out, flips over (once)', 2.0, loop: false, (rig, t) {
    final s = rig.spec;
    final drop = _ramp(t, 0, 0.45);
    final flip = _ramp(t, 0.5, 1.25);
    final curl = _ramp(t, 0.35, 1.3);
    final legs = <String, LegCommand>{};
    for (final l in s.legs) {
      final rest = rig.restAngles[l.suffix]!;
      // Legs splay flat as it sinks, then curl up as it rolls over.
      final splay = s.stony
          ? LegAngles(rest.yaw, 0.5, -0.45, -0.7)
          : LegAngles(rest.yaw, 0.05, -0.15, -0.35);
      final curled = LegAngles(
        rest.yaw * (s.stony ? 1 : 0.85),
        // (Stone ones by turns higher and lower, clear of each other.)
        s.stony && l.pair.isOdd ? 0.2 : -0.15,
        (s.stony ? -1.45 : -1.75) - 0.1 * l.pair,
        -2.6,
      );
      legs[l.suffix] = LegCommand(
        rig.restFoot[l.suffix]!,
        angles: rest.lerp(splay, drop).lerp(curled, curl),
        weight: 1,
      );
    }
    // (Sinks toward its belly, then lies on whatever is lowest as it
    // rolls: the bake lifts it out of the ground.)
    return ScPose(
      offset: Vector3(0, -0.9 * s.height * drop - 4 * s.height * flip, 0),
      pitch: 0.1 * drop,
      roll: math.pi * flip,
      backPitch: -0.1 * curl,
      tailCurl: -0.3 * curl,
      clawL: s.stony ? _tuck.copyWith(armYaw: 0.56) : _tuck,
      clawWeight: curl,
      openL: 0.6 * curl,
      openR: 0.6 * curl,
      eyeFold: drop,
      feelers: -0.4 * curl,
      legs: legs,
    );
  }),
  ScMove('victory', 'Victory (loop)', 2.2, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 2.2;
    return ScPose(
      offset: Vector3(0, 0.1 * s.height, -0.04 * s.u),
      pitch: 0.25 + 0.04 * math.sin(w * 2),
      backPitch: 0.12,
      tailCurl: 0.2 + 0.1 * math.sin(w * 2),
      tailYaw: 0.25 * math.sin(w),
      clawL: _up,
      clawR: const ClawAngles.deg(70, 40, 25, 70, 5, 50),
      clawWeight: 0.9 + 0.1 * math.sin(w * 2),
      openL: 0.5 + 0.5 * math.sin(w * 4),
      openR: 0.5 + 0.5 * math.sin(w * 4 + math.pi),
      feelers: 0.5,
      feelerWave: 0.25 * math.sin(w * 4),
    );
  }),
];

ScMove? scorpionCrabMove(String id) {
  for (final m in scorpionCrabMoves) {
    if (m.id == id) return m;
  }
  return null;
}

/// How far a move carries it: (speed along +Z in m/s for a walk or run;
/// else the root's offset [x, z] at its end).
(double?, List<double>?) scorpionCrabRoot(ScorpionCrabSpec s, String id) =>
    switch (id) {
      'walk' => (scWalkGait(s).speed, null),
      'run' => (scRunGait(s).speed, null),
      'dodge' => (null, [0.6 * s.u, 0]),
      _ => (null, null),
    };
