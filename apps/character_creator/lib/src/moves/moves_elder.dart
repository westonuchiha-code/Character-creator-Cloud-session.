// Older people: a slightly stooped way to stand and a slower, shorter
// walk. Any character can play them (they are moves, not a body): the
// back rounds forward from the hips up, the head comes up again to look
// ahead, the knees stay a little bent and the arms hang in front.
//
// The walk is moves_gait.dart's walk worked out again from where the
// feet go, with short low steps and little arm swing, so the standing
// foot does not slide; the stoop is laid over its spine afterwards.
import 'dart:math' as math;

import 'moves.dart';
import 'moves_gait.dart';

/// The older moves' ids, standing first.
const elderIds = ['elderIdle', 'elderWalk'];

/// The stoop: degrees forward at the spine and the chest, the neck
/// carried forward and the head tipped back up to look ahead.
const _spine = 9.0, _chest = 12.0, _neck = 9.0, _head = -23.0;

/// Short, low, careful steps: a third of the walk's ground a second.
const elderGait = Gait(
  speed: 0.74,
  onFloor: 0.64,
  reach: 0.15,
  heelOff: 20,
  strike: -6,
  clearance: 0.03,
  high: 0.79,
  dip: 0.018,
  dipAt: 0.08,
  turn: 3,
  lean: 4,
  armSwing: 7,
  elbow: 24,
  elbowSwing: 4,
  armOut: 7,
  kick: 0.05,
  pullBack: 0.5,
);

Pose _plus(Pose p, Map<String, (double, double, double)> add) => {
  ...p,
  for (final e in add.entries)
    e.key: (
      (p[e.key]?.$1 ?? 0) + e.value.$1,
      (p[e.key]?.$2 ?? 0) + e.value.$2,
      (p[e.key]?.$3 ?? 0) + e.value.$3,
    ),
};

/// The older walk: [elderGait], stooped, with a small sway from foot to
/// foot.
Move _walk() {
  final g = gaitMove('elderWalk', 'Older walk (slow, stooped)', 1.7, elderGait);
  return Move(
    g.id,
    g.label,
    g.duration,
    [
      for (final (t, pose) in g.keys)
        (
          t,
          () {
            final p = t / g.duration;
            final sway = 2.2 * math.sin(2 * math.pi * (p + 0.12));
            return _plus(pose, {
              'spine': (_spine, 0, sway * 0.5),
              'chest': (_chest, 0, sway * 0.5),
              'neck': (_neck, 0, -sway * 0.4),
              'head': (_head, 0, -sway * 0.4),
              // (The arms hang from the rounded shoulders: brought back
              // to plumb, a little ahead of the body.)
              'upperArmL': (-12, 0, 0),
              'upperArmR': (-12, 0, 0),
            });
          }(),
        ),
    ],
    grounded: g.grounded,
    floorSlack: g.floorSlack,
  );
}

/// Standing, older: stooped, knees a little bent, breathing slowly and
/// shifting the weight a touch from one foot to the other.
Move _idle() {
  const d = 4.8;
  Pose at(double p) {
    final breath = math.sin(2 * math.pi * p * 2);
    final shift = math.sin(2 * math.pi * p);
    return {
      'lift': (-0.045, 0, 0),
      ...plantedLegs(-0.045, 0.012 * shift, -0.03),
      'slide': (0.012 * shift, -0.03, 0),
      'hips': (2, 0, 0),
      'spine': (_spine + 0.6 * breath, 0, 0.8 * shift),
      'chest': (_chest - 1.4 * breath, 0, 0.6 * shift),
      'neck': (_neck, 1.5 * shift, 0),
      'head': (_head + 0.8 * breath, 2.5 * shift, 0),
      'upperArmL': (-14 - breath, 0, 7),
      'upperArmR': (-14 - breath, 0, -7),
      'lowerArmL': (-22, 0, 0),
      'lowerArmR': (-22, 0, 0),
    };
  }

  const n = 16;
  return Move('elderIdle', 'Older stand (stooped)', d, [
    for (var i = 0; i <= n; i++) (d * i / n, at(i / n)),
  ]);
}

/// The older moves as played.
final elderMoves = <Move>[_idle(), _walk()];
