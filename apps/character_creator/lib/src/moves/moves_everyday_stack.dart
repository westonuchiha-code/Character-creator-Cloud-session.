// Two old monitors, one on the other, too much for one man: walking with
// them, standing with them, nearly losing them, and being knocked over with
// them, then getting up; and the runner who ran into him. Where the two are
// all along is stack_track.dart's; the hands go to them.
part of 'moves_everyday.dart';

/// A hand under the lower one's edge, by its cabinet, the fingers ahead.
HandGoal _stackUnder(HandScene s, double side) {
  final p = s.stack!.low;
  // (turned round to face him: his left is its right)
  Vector3 way(Vector3 v) => stackTurned(p.turn, v);
  final out = way(_v(-side, 0, 0));
  final ahead = way(_v(0, 0, -1)), up = way(_v(0, 1, 0));
  return HandGoal(
    p.at +
        out * ((stackWide / 2 + 0.008) * s.k) +
        ahead * (-0.06 * s.k) +
        up * (0.004 * s.k),
    palm: up * 0.8 - out * 0.6,
    fingers: ahead * 0.85 - out * 0.6,
    pole: out * 1.1 + _v(0, -0.45, 0) - ahead * 0.4,
    reach: 0.985,
  );
}

/// The right hand up on the upper one's side, steadying it.
HandGoal _stackSteady(HandScene s) {
  final p = s.stack!.high;
  Vector3 way(Vector3 v) => stackTurned(p.turn, v);
  final out = way(_v(-1, 0, 0)), ahead = way(_v(0, 0, 1));
  return HandGoal(
    p.at +
        out * (stackWide / 2 * s.k) +
        way(_v(0, stackTall * 0.5, 0)) * s.k +
        ahead * (0.05 * s.k),
    palm: -out,
    fingers: ahead * 0.7 + _v(0, 0.7, 0),
    pole: out * 1.2 + _v(0, -0.4, 0) - ahead * 0.2,
    reach: 0.99,
  );
}

HandGoal? _stackLeft(HandScene s) => s.stack == null ? null : _stackUnder(s, 1);
HandGoal? _stackRight(HandScene s) =>
    s.stack == null ? null : _stackUnder(s, -1);

/// Turning degrees and metres on (time, value) keys.
double _k(List<(double, double)> keys, double t) => _key(keys, t);

const _stackArm = Arm((0.35, -1, 0.05), (0, -0.35, 1));
const _stackL = Foot(0.12, 0.02, yaw: 12), _stackR = Foot(-0.12, 0, yaw: -14);

/// How he stands with them: what the standing loop, the near miss and the
/// fall all begin with.
const _stackHeldBeat = Beat(
  0,
  lift: -0.045,
  x: 0.012,
  z: -0.035,
  hips: (-5, 0, 0),
  spine: (-6, 0, 0),
  chest: (-5, 4, -3),
  head: (4, 12, -12),
  left: _stackL,
  right: _stackR,
  armL: _stackArm,
  armR: _stackArm,
);

// ---------------------------------------------------------------- standing

const _stackStandLength = 5.2;

/// Standing with them (loop): leaning back under the weight, peering round
/// one side, a hitch with the knees to get them higher, then round the
/// other side.
Move _stackStand() => plantedMove(
  'stackStand',
  'Stand holding two monitors (loop)',
  _stackStandLength,
  const [
    _stackHeldBeat,
    Beat(0.9, x: 0.03, lift: -0.05, chest: (-5, 5, -4), head: (5, 15, -14)),
    Beat(1.6, x: 0.02, lift: -0.05, chest: (-5, 2, -2), head: (4, 6, -6)),
    // (down in the knees, and up with a heave)
    Beat(1.95, x: 0, lift: -0.1, hips: (0, 0, 0), spine: (-3, 0, 0)),
    Beat(
      2.2,
      lift: -0.02,
      hips: (-7, 0, 0),
      spine: (-9, 0, 0),
      chest: (-7, 0, 0),
      head: (8, 0, 0),
    ),
    Beat(2.55, x: -0.012, lift: -0.05, hips: (-5, 0, 0), spine: (-6, 0, 0)),
    Beat(3.1, x: -0.032, lift: -0.045, chest: (-5, -5, 4), head: (4, -14, 13)),
    Beat(4.1, x: -0.026, lift: -0.052, chest: (-5, -5, 4), head: (6, -16, 14)),
    Beat(4.7, x: 0, lift: -0.05, chest: (-5, 0, 0), head: (4, 0, 0)),
  ],
);

StackSway _stackStandSway(double t) => StackSway(
  x: _k([
    (0, -0.03), (0.9, -0.035), (1.95, 0), (3.1, 0.03), (4.1, 0.035), //
    (5.2, -0.03),
  ], t),
  y: _k([(1.6, 0), (1.95, -0.025), (2.2, 0.035), (2.55, 0)], t),
  roll: _k([
    (0, 2), (0.9, 2.5), (2.2, 0), (3.1, -2.5), (4.1, -2.5), //
    (5.2, 2),
  ], t),
  pitch: _k([(0, -5), (1.95, -4), (2.2, -8), (2.55, -5)], t),
  topYaw: _k([(0, 6), (2.1, 6), (2.3, 3), (4.9, 3), (5.2, 6)], t),
  topRoll: _k([(2.0, 0), (2.2, 2.4), (2.38, 0), (2.5, -1.4), (2.65, 0)], t),
);

// ----------------------------------------------------------------- walking

/// One quick small step after another: a cycle of two, and how many in the
/// loop.
const _stackStep = 0.66, _stackSteps = 8;
const _stackWalkLength = _stackStep * _stackSteps;

const _stackGait = Gait(
  speed: 0.4,
  onFloor: 0.62,
  reach: 0.12,
  heelOff: 22,
  strike: -5,
  clearance: 0.045,
  high: 0.785,
  dip: 0.022,
  dipAt: 0.08,
  turn: 4,
  lean: -13,
  armSwing: 0,
  elbow: 16,
  elbowSwing: 0,
  armOut: 6,
  kick: 0.05,
  pullBack: 0.5,
);

/// Peering round one side (1: his left) and the other over the walk.
double _stackPeer(double t) => _k([
  (0, 1),
  (1.7, 1),
  (2.3, 0),
  (2.9, 0),
  (3.3, -1),
  (4.6, -1),
  (_stackWalkLength, 1),
], t);

/// The wobble in the middle of it (degrees the pair tips to his right).
double _stackWobble(double t) => _k([
  (0, 0),
  (1.9, 0),
  (2.2, 8),
  (2.55, -7),
  (2.85, 4),
  (3.1, 0),
  (_stackWalkLength, 0),
], t);

Move _stackWalk() {
  final g = gaitMove('stackWalk', '', _stackStep, _stackGait);
  final keys = <(double, Pose)>[];
  for (var c = 0; c < _stackSteps; c++) {
    // (every other of its keys: 24 a cycle)
    for (var i = 0; i < g.keys.length - 1; i += 2) {
      keys.add((c * _stackStep + g.keys[i].$1, g.keys[i].$2));
    }
  }
  keys.add((_stackWalkLength, g.keys.first.$2));
  return Move(
    'stackWalk',
    'Walk struggling with two monitors (loop)',
    _stackWalkLength,
    [
      for (final (t, pose) in keys)
        (
          t,
          () {
            final peer = _stackPeer(t), wob = _stackWobble(t);
            final to = {
              'spine': (-5.0, 0.0, -2 * peer - wob * 0.5),
              'chest': (-3.0, 3 * peer, -2.5 * peer - wob * 0.4),
              'neck': (7.0, 5 * peer, -6 * peer + wob * 0.4),
              'head': (6.0, 8 * peer, -8 * peer + wob * 0.4),
            };
            return {
              ...pose,
              for (final e in to.entries)
                e.key: (
                  (pose[e.key]?.$1 ?? 0) + e.value.$1,
                  (pose[e.key]?.$2 ?? 0) + e.value.$2,
                  (pose[e.key]?.$3 ?? 0) + e.value.$3,
                ),
            };
          }(),
        ),
    ],
    grounded: g.grounded,
    floorSlack: g.floorSlack,
  );
}

StackSway _stackWalkSway(double t) {
  // (from side to side with the steps, and a jolt as each foot lands)
  final a = 2 * math.pi * t / _stackStep;
  final wob = _stackWobble(t), peer = _stackPeer(t);
  return StackSway(
    x: 0.01 * math.sin(a) - 0.03 * peer - 0.001 * wob,
    y: 0.006 * math.cos(2 * a - 0.6),
    roll: 1.6 * math.sin(a - 0.3) + 1.5 * peer + wob,
    pitch: -3 + 0.8 * math.cos(2 * a),
    topYaw: 6 + 3 * math.sin(a / 4),
    topRoll: 0.8 * math.sin(a - 0.9) + 0.7 * _stackWobble(t - 0.08),
    topX: -0.0025 * _stackWobble(t - 0.1),
  );
}

// --------------------------------------------------------------- near miss

const _stackMissLength = 2.6;

/// Someone goes by too close: the pair swings over to his right, he goes
/// after it with a foot, it comes back the other way, a hand up on the upper
/// one, and he hugs it still, then stands as he stood.
Move _stackMiss() => plantedMove(
  'stackNearMiss',
  'Nearly drop two monitors, and catch them',
  _stackMissLength,
  loop: false,
  const [
    _stackHeldBeat,
    Beat(
      0.18,
      x: 0,
      lift: -0.06,
      hips: (-6, 0, 0),
      spine: (-4, 0, 6),
      chest: (-4, 0, 6),
      head: (0, -10, 4),
    ),
    Beat(
      0.42,
      x: -0.12,
      lift: -0.1,
      hips: (-3, 0, 4),
      spine: (-4, 0, 7),
      chest: (-4, -4, 5),
      head: (6, -14, -6),
      right: Foot(-0.2, 0.05, up: 0.06, yaw: -20),
    ),
    Beat(
      0.6,
      x: -0.17,
      lift: -0.13,
      spine: (-4, 0, 2),
      right: Foot(-0.32, 0.06, yaw: -24),
    ),
    Beat(
      0.9,
      x: -0.08,
      lift: -0.1,
      hips: (-5, 0, -4),
      spine: (-5, 0, -7),
      chest: (-5, 6, -6),
      head: (6, 14, 4),
      left: Foot(0.16, 0.03, up: 0.05, yaw: 16),
    ),
    Beat(
      1.12,
      x: -0.03,
      lift: -0.13,
      left: Foot(0.24, 0.05, yaw: 20),
      spine: (-5, 0, -4),
    ),
    // (hugged still, down in the knees)
    Beat(
      1.45,
      x: -0.04,
      lift: -0.15,
      hips: (-3, 0, 0),
      spine: (-4, 0, 0),
      chest: (-4, 0, 0),
      head: (12, 0, 0),
    ),
    Beat(1.8, lift: -0.13, head: (14, 0, 0)),
    Beat(
      2.05,
      x: 0,
      lift: -0.08,
      right: Foot(-0.2, 0.03, up: 0.05, yaw: -18),
      head: (2, 0, 0),
    ),
    Beat(
      2.25,
      x: -0.01,
      lift: -0.065,
      hips: (-5, 0, 0),
      spine: (-6, 0, 0),
      right: _stackR,
      left: Foot(0.18, 0.04, up: 0.04, yaw: 16),
    ),
    Beat(
      2.6,
      x: 0.012,
      lift: -0.045,
      hips: (-5, 0, 0),
      spine: (-6, 0, 0),
      chest: (-5, 4, -3),
      head: (4, 12, -12),
      left: _stackL,
    ),
  ],
);

StackSway _stackMissSway(double t) => StackSway(
  x: _k([
    (0, -0.03),
    (0.35, -0.09),
    (0.9, 0.06),
    (1.25, 0.035),
    (1.7, 0.03),
    (2.6, -0.03),
  ], t),
  y: _k([(1.1, 0), (1.45, -0.02), (1.8, -0.02), (2.2, 0)], t),
  roll: _k([
    (0, 2), (0.12, 3), (0.42, 15), (0.6, 13), (0.95, -11), //
    (1.25, 3), (1.45, 0), (2.6, 2),
  ], t),
  pitch: _k([(0, -5), (0.42, -2), (0.9, -3), (1.45, -7), (2.6, -5)], t),
  topRoll: _k([
    (0.1, 0), (0.48, 11), (0.66, 7), (0.8, 0), (1.02, -9), //
    (1.25, 0),
  ], t),
  topX: _k([
    (0.15, 0), (0.55, -0.05), (0.8, -0.045), (1.05, 0.02), //
    (1.35, 0),
  ], t),
  topYaw: _k([(0, 6), (0.5, 14), (1.05, -4), (1.4, 6)], t),
);

HandGoal? _stackMissRight(HandScene s) {
  if (s.stack == null) return null;
  final up = _k([(0.62, 0), (0.92, 1), (1.75, 1), (2.15, 0)], s.t);
  final under = _stackUnder(s, -1);
  if (up <= 0) return under;
  final steady = _stackSteady(s);
  final g = _blend(under, steady, up);
  // (out round the edge on the way, not through it)
  final by = math.sin(math.pi * up) * 0.14 * s.k;
  final side = stackTurned(s.stack!.low.turn, _v(1, 0, 0));
  return HandGoal(
    g.at + side * by,
    palm: g.palm,
    fingers: g.fingers,
    pole: g.pole,
    reach: 0.99,
  );
}

// ------------------------------------------------------------ knocked over

const _stackDownLength = 2.0, _stackUpLength = 2.8;

/// When someone runs into him, when it leaves his arms, and when he and the
/// two are down.
const _stackHit = 0.06, _stackLetGo = 0.2, _stackDownAt = 0.62;
const _stackLowLands = 0.5, _stackHighLands = 0.66;

const _stackSpread = Arm((1, -0.2, 0), (1, 0.05, 0.05));
const _stackLying = (
  left: Foot(0.17, 0.24, up: 0.02, yaw: 16, toes: 12),
  right: Foot(-0.15, 0.38, up: 0, yaw: -14, toes: 6),
);

/// Run into from in front: folded round it, off his feet backwards with the
/// arms thrown open, down on the seat and the back, the legs up after him.
Move _stackDown() => plantedMove(
  'stackKnockedOver',
  'Knocked over carrying two monitors',
  _stackDownLength,
  loop: false,
  rests: true,
  [
    _stackHeldBeat,
    const Beat(_stackHit, hips: (-4, 0, 0), spine: (-4, 0, 0)),
    const Beat(
      _stackLetGo,
      lift: -0.09,
      z: -0.12,
      hips: (-4, 0, 0),
      spine: (5, 0, 0),
      chest: (5, 0, 0),
      head: (2, 0, 0),
      left: Foot(0.12, 0.06, yaw: 12, toes: -14),
      right: Foot(-0.12, 0.02, yaw: -14, toes: -10),
    ),
    const Beat(
      0.4,
      lift: -0.24,
      z: -0.38,
      flip: -38,
      hips: (0, 0, 0),
      spine: (12, 0, 0),
      chest: (8, 0, 0),
      head: (18, 0, 0),
      left: Foot(0.13, 0.46, up: 0.2, yaw: 10, toes: -5),
      right: Foot(-0.13, 0.36, up: 0.1, yaw: -10, toes: -5),
      armL: Arm((0.8, 0.35, 0.6), (0.5, 0.6, 0.6)),
      armR: Arm((0.8, 0.35, 0.6), (0.5, 0.6, 0.6)),
    ),
    const Beat(
      _stackDownAt,
      lift: 0,
      z: -0.56,
      flip: -84,
      lies: 0.8,
      spine: (6, 0, 0),
      chest: (6, 0, 0),
      head: (18, 0, 0),
      left: Foot(0.14, 0.5, up: 0.42, yaw: 8, toes: 10),
      right: Foot(-0.14, 0.44, up: 0.3, yaw: -8, toes: 10),
      armL: _stackSpread,
      armR: _stackSpread,
    ),
    Beat(
      1.0,
      z: -0.62,
      flip: -90,
      lies: 1,
      spine: const (0, 0, 0),
      chest: const (0, 0, 0),
      head: const (4, 0, 0),
      left: _stackLying.left,
      right: _stackLying.right,
    ),
    const Beat(1.4, head: (0, 14, 0)),
    const Beat(_stackDownLength),
  ],
);

/// Under the lower one until it goes, then eased away into the fall.
HandGoal? _stackDownHand(HandScene s, double side) {
  final on = _k([(_stackLetGo, 1), (_stackDownAt - 0.1, 0)], s.t);
  if (s.stack == null || on <= 0) return null;
  final g = _stackUnder(s, side);
  return _blend(g, g, 0, by: on);
}

StackSway _stackDownSway(double t) => StackSway(
  x: _k([(0, -0.03), (_stackLetGo, 0)], t),
  z: _k([(_stackHit, 0), (_stackLetGo, 0.03)], t),
  roll: _k([(0, 2), (_stackLetGo, 0)], t),
  pitch: _k([(0, -5), (_stackHit, -5), (_stackLetGo, 2)], t),
);

/// Up again from where that left him: rolled up onto the seat, a hand to the
/// back of the head, onto a knee, up.
Move _stackGetUp() => plantedMove(
  'stackGetUp',
  'Get up after being knocked over',
  _stackUpLength,
  loop: false,
  rests: true,
  [
    Beat(
      0,
      z: -0.62,
      flip: -90,
      lies: 1,
      hips: const (0, 0, 0),
      spine: const (0, 0, 0),
      chest: const (0, 0, 0),
      head: const (0, 14, 0),
      left: _stackLying.left,
      right: _stackLying.right,
      armL: _stackSpread,
      armR: _stackSpread,
    ),
    const Beat(
      0.35,
      flip: -74,
      lies: 0.7,
      spine: (14, 0, 0),
      chest: (10, 0, 0),
      head: (24, 0, 0),
      left: Foot(0.15, 0.34, up: 0.02, yaw: 12),
      right: Foot(-0.15, 0.4, up: 0, yaw: -12),
      armL: Arm((0.5, -0.5, -0.5), (0.4, -0.7, -0.2)),
      armR: Arm((0.5, -0.5, -0.5), (0.4, -0.7, -0.2)),
    ),
    const Beat(
      0.8,
      flip: -18,
      lies: 0,
      z: -0.56,
      hips: (0, 0, 0),
      spine: (16, 0, 0),
      chest: (8, 0, 0),
      head: (8, 0, 0),
      lift: -0.6,
      left: Foot(0.15, 0.3, up: 0, yaw: 10),
      right: Foot(-0.15, 0.24, up: 0, yaw: -10),
      armL: Arm((0.5, -0.65, -0.6), (0.25, -0.85, -0.5)),
      armR: Arm((0.5, -0.65, -0.6), (0.25, -0.85, -0.5)),
    ),
    // (sitting, shaking his head)
    const Beat(1.05, head: (12, 16, 0)),
    const Beat(1.25, head: (12, -14, 0)),
    const Beat(
      1.6,
      flip: 0,
      z: -0.2,
      lift: -0.48,
      hips: (34, 0, 0),
      spine: (16, 0, 0),
      chest: (6, 0, 0),
      head: (-10, 0, 0),
      left: Foot(0.14, 0.04, yaw: 10),
      right: Foot(-0.14, -0.12, yaw: -10, toes: 40),
      armL: Arm((0.35, -0.6, 0.8), (0.05, -0.75, 0.65)),
      armR: Arm((0.45, -0.85, 0.2), (0.2, -0.8, 0.5)),
    ),
    const Beat(
      2.05,
      z: -0.06,
      lift: -0.2,
      hips: (26, 0, 0),
      spine: (12, 0, 0),
      head: (-4, 0, 0),
      left: Foot(0.12, 0.04, yaw: 8),
      right: Foot(-0.12, -0.1, yaw: -8, toes: 22),
      armL: Arm((0.4, -0.9, 0.3), (0.1, -0.7, 0.6)),
      armR: Arm((0.5, -0.9, -0.1), (0.4, -0.8, 0.3)),
    ),
    const Beat(
      2.4,
      z: -0.01,
      lift: -0.05,
      hips: (6, 0, 0),
      spine: (4, 0, 0),
      chest: (2, 0, 0),
      head: (2, 0, 0),
      right: Foot(-0.1, -0.02, up: 0.04, yaw: -8, toes: 14),
      armL: Arm((0.35, -1, 0), (0.25, -0.95, 0.25)),
      armR: Arm((0.35, -1, 0), (0.25, -0.95, 0.25)),
    ),
    const Beat(
      _stackUpLength,
      z: 0,
      lift: -0.01,
      hips: (0, 0, 0),
      spine: (0, 0, 0),
      chest: (0, 0, 0),
      head: (0, 0, 0),
      left: Foot(0.12, 0.04, yaw: 8),
      right: Foot(-0.1, 0.02, yaw: -8),
    ),
  ],
);

// ------------------------------------------------------------- the runner

const _crashLength = 2.3, _crashHit = 0.14;

/// Running into someone: stopped dead, thrown back onto the seat, the feet
/// up, the hands behind, and straight up again.
Move _crash() => plantedMove(
  'runCrash',
  'Run into someone, fall and jump up',
  _crashLength,
  loop: false,
  rests: true,
  const [
    Beat(
      0,
      lift: -0.06,
      hips: (12, 0, 0),
      spine: (4, 0, 0),
      chest: (4, 0, 0),
      head: (-6, 0, 0),
      left: Foot(0.09, 0.16, yaw: 4),
      right: Foot(-0.09, -0.32, up: 0.14, yaw: -4, toes: 60),
      armL: Arm((0.3, -0.8, -0.6), (0.1, -0.3, 0.95)),
      armR: Arm((0.3, -0.7, 0.6), (0, 0.5, 0.9)),
    ),
    // (the hit: the arms up before the face, the knee still coming)
    Beat(
      _crashHit,
      z: 0.1,
      lift: -0.07,
      hips: (2, 0, 0),
      spine: (12, 0, 0),
      chest: (10, 0, 0),
      head: (10, 0, 0),
      left: Foot(0.1, 0.16, yaw: 6),
      right: Foot(-0.1, 0.08, up: 0.12, yaw: -6, toes: 20),
      armL: Arm((0.45, -0.1, 0.9), (0, 0.85, 0.5)),
      armR: Arm((0.45, -0.1, 0.9), (0, 0.85, 0.5)),
    ),
    Beat(
      0.36,
      z: -0.16,
      lift: -0.28,
      flip: -16,
      hips: (0, 0, 0),
      spine: (12, 0, 0),
      chest: (6, 0, 0),
      head: (12, 0, 0),
      left: Foot(0.13, 0.4, up: 0.06, yaw: 8, toes: -12),
      right: Foot(-0.13, 0.46, up: 0.16, yaw: -8, toes: -6),
      armL: Arm((0.85, 0.3, 0.3), (0.6, 0.6, 0.5)),
      armR: Arm((0.85, 0.3, 0.3), (0.6, 0.6, 0.5)),
    ),
    Beat(
      0.6,
      z: -0.36,
      lift: -0.6,
      flip: -30,
      spine: (10, 0, 0),
      head: (14, 0, 0),
      left: Foot(0.15, 0.62, up: 0.2, yaw: 10, toes: 0),
      right: Foot(-0.15, 0.6, up: 0.28, yaw: -10, toes: 0),
      armL: Arm((0.5, -0.65, -0.6), (0.25, -0.85, -0.5)),
      armR: Arm((0.5, -0.65, -0.6), (0.25, -0.85, -0.5)),
    ),
    Beat(
      0.85,
      z: -0.42,
      flip: -20,
      left: Foot(0.15, 0.58, up: 0.0, yaw: 10),
      right: Foot(-0.15, 0.54, up: 0.02, yaw: -10),
      head: (8, 0, 0),
    ),
    Beat(1.05, head: (8, 14, 0)),
    Beat(1.2, head: (4, -10, 0)),
    // (the feet drawn in under, and up off the hands)
    Beat(
      1.48,
      z: -0.2,
      flip: 0,
      lift: -0.46,
      hips: (36, 0, 0),
      spine: (12, 0, 0),
      chest: (4, 0, 0),
      head: (-14, 0, 0),
      left: Foot(0.12, 0.02, yaw: 8),
      right: Foot(-0.12, -0.12, yaw: -8, toes: 30),
      armL: Arm((0.5, -0.6, -0.3), (0.3, -0.8, 0.2)),
      armR: Arm((0.5, -0.6, -0.3), (0.3, -0.8, 0.2)),
    ),
    Beat(
      1.8,
      z: -0.06,
      lift: -0.1,
      hips: (14, 0, 0),
      spine: (4, 0, 0),
      head: (-4, 0, 0),
      left: Foot(0.1, 0.02, yaw: 6),
      right: Foot(-0.1, -0.04, up: 0.03, yaw: -6, toes: 16),
      armL: Arm((0.4, -0.9, 0.2), (0.1, -0.2, 1)),
      armR: Arm((0.4, -0.9, 0.2), (0.1, -0.2, 1)),
    ),
    Beat(
      _crashLength,
      z: 0,
      lift: -0.02,
      hips: (2, 0, 0),
      spine: (0, 0, 0),
      chest: (0, 0, 0),
      head: (0, 0, 0),
      left: Foot(0.1, 0.02, yaw: 8),
      right: Foot(-0.1, 0.02, yaw: -8),
      armL: Arm((0.3, -1, 0), (0.15, -0.95, 0.25)),
      armR: Arm((0.3, -1, 0), (0.15, -0.95, 0.25)),
    ),
  ],
);

// -------------------------------------------------------------------- all

const _stackSize = (stackWide, 2 * stackTall, stackDeep);
const _stackHold = [Held('monitorStack', 'both', size: _stackSize, open: true)];
const _noScore = BodyScore(s: {}, j: {});

final everydayStack = <Everyday>[
  Everyday(
    'stackWalk',
    'Walk struggling with two monitors (loop)',
    _stackWalkLength,
    _noScore,
    loop: true,
    made: _stackWalk,
    left: _stackLeft,
    right: _stackRight,
    held: _stackHold,
    stack: const StackPlay(_stackWalkSway),
    group: 'townStack',
  ),
  Everyday(
    'stackStand',
    'Stand holding two monitors (loop)',
    _stackStandLength,
    _noScore,
    loop: true,
    made: _stackStand,
    left: _stackLeft,
    right: _stackRight,
    held: _stackHold,
    stack: const StackPlay(_stackStandSway),
    group: 'townStack',
  ),
  Everyday(
    'stackNearMiss',
    'Nearly drop two monitors, and catch them',
    _stackMissLength,
    _noScore,
    made: _stackMiss,
    left: _stackLeft,
    right: _stackMissRight,
    held: _stackHold,
    stack: const StackPlay(_stackMissSway),
    cues: const [('sway', 0.1), ('catch', 0.92)],
    group: 'townStack',
  ),
  Everyday(
    'stackKnockedOver',
    'Knocked over carrying two monitors',
    _stackDownLength,
    _noScore,
    made: _stackDown,
    left: (s) => _stackDownHand(s, 1),
    right: (s) => _stackDownHand(s, -1),
    held: const [
      Held(
        'monitorStack',
        'both',
        release: _stackLetGo,
        size: _stackSize,
        open: true,
      ),
    ],
    stack: const StackPlay(
      _stackDownSway,
      release: _stackLetGo,
      low: StackThrow(
        up: 0.6,
        to: (-0.72, 0.62),
        lies: (0, -28, 90),
        lands: _stackLowLands,
        still: 0.95,
      ),
      high: StackThrow(
        up: 1.5,
        to: (0.85, 0.5),
        lies: (0, 40, 180),
        lands: _stackHighLands,
        still: 1.2,
      ),
    ),
    cues: const [
      ('hit', _stackHit),
      ('release', _stackLetGo),
      ('land', _stackDownAt),
      ('lowLands', _stackLetGo + _stackLowLands),
      ('highLands', _stackLetGo + _stackHighLands),
    ],
    group: 'townStack',
  ),
  const Everyday(
    'stackGetUp',
    'Get up after being knocked over',
    _stackUpLength,
    _noScore,
    made: _stackGetUp,
    group: 'townStack',
  ),
  const Everyday(
    'runCrash',
    'Run into someone, fall and jump up',
    _crashLength,
    _noScore,
    made: _crash,
    cues: [('hit', _crashHit), ('land', 0.6), ('up', 1.8)],
    group: 'townStack',
  ),
];
