// Running with something going on: with a full bag held up in each hand,
// shot in the middle of a run, and skipping along. All are moves_gait.dart's
// run, worked out from where the feet go, with their own trunk and arms.
import 'dart:math' as math;

import 'moves.dart';
import 'moves_gait.dart';

const runningIds = ['runBags', 'runShot', 'skipAlong'];

/// Those run with both hands closed round something.
const runningFists = {'runBags'};

/// How far each goes: on the spot (`speed`), or along by itself (`end`).
const runningRoot = <String, String>{
  'runBags': 'speed',
  'runShot': 'end',
  'skipAlong': 'speed',
};

/// When the shot lands in `runShot`, the hand is at the chest, and it is
/// flung off it again (seconds).
const _shot = 0.07, _clutch = (from: 0.16, by: 0.38);
const _letGo = (until: 0.92, gone: 1.2);

/// The same, for the hand that is laid there (moves_emotion.dart).
({double from, double by, double until, double gone}) get shotClutch => (
  from: _clutch.from,
  by: _clutch.by,
  until: _letGo.until,
  gone: _letGo.gone,
);

const _run = 0.62, _cycles = 4.0;

typedef _V = (double, double, double);

/// Through [at] (time, value) smoothly, still at both ends.
_V _through(List<(double, _V)> at, double t) {
  if (t <= at.first.$1) return at.first.$2;
  if (t >= at.last.$1) return at.last.$2;
  final i = at.lastIndexWhere((k) => k.$1 <= t);
  double slope(int k, double Function(_V) v) => k == 0 || k == at.length - 1
      ? 0
      : (v(at[k + 1].$2) - v(at[k - 1].$2)) / (at[k + 1].$1 - at[k - 1].$1);
  final span = at[i + 1].$1 - at[i].$1, u = (t - at[i].$1) / span;
  final u2 = u * u, u3 = u2 * u;
  double one(double Function(_V) v) =>
      (2 * u3 - 3 * u2 + 1) * v(at[i].$2) +
      (u3 - 2 * u2 + u) * span * slope(i, v) +
      (3 * u2 - 2 * u3) * v(at[i + 1].$2) +
      (u3 - u2) * span * slope(i + 1, v);
  return (one((v) => v.$1), one((v) => v.$2), one((v) => v.$3));
}

double _ease(double u) {
  final v = u.clamp(0.0, 1.0);
  return v * v * (3 - 2 * v);
}

_V _plus(_V a, _V b, [double k = 1]) =>
    (a.$1 + b.$1 * k, a.$2 + b.$2 * k, a.$3 + b.$3 * k);

_V _mix(_V a, _V b, double k) => (
  a.$1 + (b.$1 - a.$1) * k,
  a.$2 + (b.$2 - a.$2) * k,
  a.$3 + (b.$3 - a.$3) * k,
);

/// Short quick steps, upright, a full bag's handles in each fist, held up
/// beside the shoulders so they clear the legs; they drag the arms down a
/// little at every step and the shoulders roll with them.
Move _bags() {
  const d = 0.6, tau = 2 * math.pi;
  final g = gaitMove(
    'runBags',
    'Run with a full bag in each hand (loop)',
    d,
    const Gait(
      speed: 2.9 * d,
      onFloor: 0.34,
      reach: 0.2,
      heelOff: 42,
      strike: -6,
      clearance: 0.11,
      high: 0.8,
      dip: 0.05,
      dipAt: 0.5,
      turn: 6,
      lean: 5,
      armSwing: 0,
      elbow: 0,
      elbowSwing: 0,
      armOut: 0,
      kick: 0.8,
      pullBack: 0.8,
    ),
  );
  return Move(
    g.id,
    g.label,
    d,
    [
      for (final (i, (t, pose)) in g.keys.indexed)
        (
          t,
          () {
            final p = i == g.keys.length - 1 ? 0.0 : t / d;
            final side = math.cos(tau * (p - 0.06));
            // (the bags come down a moment after the body does)
            final sag = math.cos(2 * tau * (p - 0.34));
            return <String, _V>{
              ...pose,
              'spine': _plus(pose['spine']!, (0, 0, 2.5 * side)),
              'chest': _plus(pose['chest']!, (-3 + 1.2 * sag, 0, 3 * side)),
              'neck': _plus(pose['neck']!, (-2, 0, -2.5 * side)),
              'head': _plus(pose['head']!, (-4, 0, -2.5 * side)),
              'upperArmL': (4 - 6 * side, 52, 44 - 4 * sag),
              'upperArmR': (4 + 6 * side, -52, -44 + 4 * sag),
              'lowerArmL': (-136 + 7 * sag, 0, 0),
              'lowerArmR': (-136 + 7 * sag, 0, 0),
            };
          }(),
        ),
    ],
    grounded: g.grounded,
    floorSlack: g.floorSlack,
  );
}

/// Shot from behind in the middle of a run: the chest is thrown out and
/// the head back, a hand claps to it; he keeps his feet, staggers on with
/// the arms loose, folding over the wound, and runs again.
Move _hit() {
  double part(double p) => p / _cycles;
  double hump(double p) => math.pow(math.sin(math.pi * part(p)), 2).toDouble();
  // (1 less [by] of a hump over the whole of it, added up)
  double humped(double p, double by) {
    final u = part(p);
    return p -
        by * _cycles * (u / 2 - math.sin(2 * math.pi * u) / (4 * math.pi));
  }

  final g = gaitAlong(
    'runShot',
    'Shot while running, staggers on (once, out of and into the run)',
    runGait,
    GaitPath(
      from: 0,
      to: _cycles,
      seconds: (p) => humped(p, -0.3) * _run,
      along: (p) => humped(p, 0.42) * runGait.speed,
      // (It weaves: off to one side, and back.)
      heading: (p) => 13 * math.sin(2 * math.pi * part(p)) * hump(p),
      leanIn: (p) => -7 * math.sin(2 * math.pi * part(p) - 0.6) * hump(p),
    ),
  );
  final end = g.duration;
  // What is laid over the run's own trunk.
  final trunk = <String, List<(double, _V)>>{
    'spine': [
      (_shot, (0, 0, 0)),
      (0.2, (-19, 9, -3)),
      (0.42, (-15, 12, -6)),
      (0.85, (-4, 8, -8)),
      (1.35, (11, -6, 5)),
      (1.95, (9, -3, 3)),
      (end - 0.15, (0, 0, 0)),
    ],
    'chest': [
      (_shot, (0, 0, 0)),
      (0.2, (-17, 8, -2)),
      (0.42, (-14, 11, -5)),
      (0.85, (-7, 8, -6)),
      (1.35, (9, -7, 4)),
      (1.95, (8, -3, 2)),
      (end - 0.15, (0, 0, 0)),
    ],
    'neck': [
      (_shot, (0, 0, 0)),
      // (the head stays behind for a moment as the chest goes)
      (0.16, (8, 0, 0)),
      (0.34, (-13, -4, 3)),
      (0.9, (-9, -5, 5)),
      (1.45, (4, 4, -3)),
      (2.0, (-4, 0, 0)),
      (end - 0.1, (0, 0, 0)),
    ],
    'head': [
      (_shot, (0, 0, 0)),
      (0.16, (7, 0, 0)),
      (0.36, (-21, -6, 4)),
      (0.9, (-14, -8, 7)),
      (1.45, (7, 6, -5)),
      (2.0, (-6, 0, 0)),
      (end - 0.1, (0, 0, 0)),
    ],
  };
  // The arms, in place of the run's: thrown out, the left to the chest and
  // off it again, the right trailing loose behind.
  final arms = <String, List<(double, _V)>>{
    'upperArmL': [
      (0.0, (-10, 0, 30)),
      (0.2, (-8, 0, 52)),
      (0.42, (-44, 0, 14)),
      (0.9, (-42, 0, 14)),
      (1.25, (-4, 0, 42)),
      (1.6, (24, 0, 26)),
      (2.0, (-12, 0, 20)),
      (end, (-10, 0, 16)),
    ],
    'lowerArmL': [
      (0.0, (-70, 0, 0)),
      (0.2, (-74, 0, 0)),
      (0.42, (-112, 0, 0)),
      (0.9, (-110, 0, 0)),
      (1.25, (-34, 0, 0)),
      (1.6, (-24, 0, 0)),
      (2.0, (-52, 0, 0)),
      (end, (-70, 0, 0)),
    ],
    'upperArmR': [
      (0.0, (20, 0, -24)),
      (0.2, (36, 0, -50)),
      (0.5, (42, 0, -28)),
      (0.95, (30, 0, -24)),
      (1.35, (-22, 0, -30)),
      (1.75, (26, 0, -22)),
      (2.15, (-14, 0, -18)),
      (end, (-10, 0, -16)),
    ],
    'lowerArmR': [
      (0.0, (-60, 0, 0)),
      (0.2, (-44, 0, 0)),
      (0.5, (-26, 0, 0)),
      (0.95, (-22, 0, 0)),
      (1.35, (-40, 0, 0)),
      (1.75, (-26, 0, 0)),
      (2.15, (-56, 0, 0)),
      (end, (-70, 0, 0)),
    ],
  };
  return Move(
    g.id,
    g.label,
    end,
    [
      for (final (t, pose) in g.keys)
        (
          t,
          {
            ...pose,
            for (final MapEntry(key: j, value: at) in trunk.entries)
              j: _plus(pose[j]!, _through(at, t)),
            for (final MapEntry(key: j, value: at) in arms.entries)
              j: _mix(
                pose[j]!,
                _through(at, t),
                _ease((t - _shot + 0.02) / 0.1) *
                    (1 - _ease((t - end + 0.6) / 0.55)),
              ),
          },
        ),
    ],
    grounded: g.grounded,
    floorSlack: g.floorSlack,
    loop: false,
  );
}

/// Skipping along: a step and a hop on it, the other knee swung up, the
/// heel flicked up behind after it, the arms swinging wide and loose.
Move _skip() {
  const d = 1.0, tau = 2 * math.pi;
  final g = gaitMove(
    'skipAlong',
    'Skip along (loop)',
    d,
    const Gait(
      speed: 1.75 * d,
      onFloor: 0.46,
      reach: 0.2,
      heelOff: 46,
      strike: -6,
      clearance: 0.2,
      high: 0.805,
      dip: 0.03,
      dipAt: 0.1,
      turn: 9,
      lean: 3,
      armSwing: 0,
      elbow: 0,
      elbowSwing: 0,
      armOut: 0,
      kick: 1.1,
      pullBack: 0.7,
      hop: (off: 0.17, on: 0.36, up: 0.085),
    ),
  );
  return Move(
    g.id,
    g.label,
    d,
    [
      for (final (i, (t, pose)) in g.keys.indexed)
        (
          t,
          () {
            final p = i == g.keys.length - 1 ? 0.0 : t / d;
            final side = math.cos(tau * (p - 0.12));
            final late = math.cos(tau * (p - 0.2));
            final bob = math.cos(2 * tau * (p - 0.27));
            return <String, _V>{
              ...pose,
              'spine': _plus(pose['spine']!, (-2, 0, 3 * side)),
              'chest': _plus(pose['chest']!, (-3 * bob, 0, 4 * side)),
              'neck': _plus(pose['neck']!, (0, 0, -3 * side)),
              'head': _plus(pose['head']!, (-3 + 2 * bob, 7 * late, -6 * late)),
              // (each swings out and up as it comes through)
              'upperArmL': (6 + 32 * side, 0, 32 + 8 * bob + 6 * side),
              'upperArmR': (6 - 32 * side, 0, -32 - 8 * bob + 6 * side),
              'lowerArmL': (-26 + 14 * late, 0, 0),
              'lowerArmR': (-26 - 14 * late, 0, 0),
            };
          }(),
        ),
    ],
    grounded: g.grounded,
    floorSlack: g.floorSlack,
  );
}

final runningMoves = <Move>[_bags(), _hit(), _skip()];

/// The faces that go with a move, and from when (seconds): the names of the
/// face pictures in the exported file without their `face_`.
const _faces = <String, List<(double, String)>>{
  'runShot': [(0, 'neutral'), (_shot, 'mouthA'), (2.1, 'neutral')],
};

/// The face move [id] shows at [t] seconds; null, it has none of its own.
String? runningFace(String id, double t) =>
    _faces[id]?.lastWhere((f) => f.$1 <= t + 1e-6).$2;

/// What the clip's extras say about a running move (EXPORTS.md "Running
/// with something going on").
Map<String, Object>? runningExtras(String id) => switch (id) {
  'runBags' => {
    'held': [
      for (final (hand, grip) in const [('left', 'L'), ('right', 'R')])
        {'item': 'bag', 'hand': hand, 'attach': 'grip_$grip'},
    ],
  },
  'runShot' => {
    'from': {'clip': 'run', 'at': 0.0},
    'next': {'clip': 'run', 'at': 0.0},
    'cues': [
      {'name': 'shot', 'at': _shot},
    ],
    'faces': [
      for (final (at, face) in _faces[id]!) {'at': at, 'face': 'face_$face'},
    ],
  },
  _ => null,
};
