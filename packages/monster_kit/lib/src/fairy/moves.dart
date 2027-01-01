/// The fairy's moves: simple ones, all in the air. She floats where the
/// others stand, and only touches the ground when she is knocked out.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../model.dart' show MonsterClipEffect;
import 'rig.dart';

/// A move: [pose] at any time of its [duration] (seconds).
class FairyMove {
  const FairyMove(
    this.id,
    this.label,
    this.duration,
    this.pose, {
    this.loop = true,
    this.group = 'battle',
    this.events = const [],
    this.effects = const [],
    this.grounded,
  });
  final String id, label, group;
  final double duration;
  final bool loop;

  /// Cues for a game: (share of the move's time, what, attach point).
  final List<(double, String, String)> events;

  /// Effects played once: (which, attach point, share of its time, how
  /// many of her heights across).
  final List<(String, String, double, double)> effects;
  final FairyPose Function(double t) pose;

  /// When she lies on the ground (null: never).
  final bool Function(double share)? grounded;

  List<MonsterClipEffect> worn(FairySpec s) => [
    for (final (what, at, share, wide) in effects)
      (effect: what, at: at, time: share * duration, metres: wide * s.height),
  ];
}

double _ease(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _ramp(double t, double a, double b) => _ease((t - a) / (b - a));

/// A wingbeat: a sixth of a second (five keys), so every loop holds a
/// whole number of them.
const fairyBeat = 1 / 6;

/// How far up she floats (her heights).
const _up = 0.5;

FairyWings _flap(double t, {double back = 0.42, double amp = 0.46}) {
  final a = 2 * math.pi * t / fairyBeat;
  return FairyWings(
    back: back + amp * math.sin(a),
    lag: 0.16 * math.sin(a - 0.7),
    lift: 0.08 * math.cos(a),
    bend: -0.22 * amp / 0.46 * math.cos(a),
  );
}

/// The way she floats, [sway] radians round her slow bob.
FairyPose _float(double t, double sway, {double bob = 0.035}) => FairyPose(
  at: Vector3(0.012 * math.sin(sway), _up + bob * math.sin(sway), 0),
  roll: 0.03 * math.sin(sway + 1),
  pitch: 0.1,
  waist: 0.05,
  chest: -0.04 + 0.03 * math.sin(sway - 0.6),
  headPitch: 0.02 - 0.05 * math.sin(sway - 0.8),
  headYaw: 0.1 * math.sin(sway),
  left: FairyArm(
    out: 0.5 + 0.07 * math.sin(sway - 1),
    fwd: 0.05,
    twist: 0.5,
    elbow: 0.55,
    wrist: -0.2,
  ),
  right: FairyArm(
    out: 0.44 + 0.07 * math.sin(sway - 1.3),
    fwd: 0.12,
    twist: 0.5,
    elbow: 0.7,
    wrist: -0.15,
  ),
  legL: FairyLeg(
    lift: -0.12 + 0.05 * math.sin(sway - 1),
    spread: 0.03,
    knee: 0.35,
    toe: 0.75,
  ),
  legR: FairyLeg(
    lift: 0.28 + 0.05 * math.sin(sway - 1.6),
    spread: 0.02,
    knee: 0.95,
    toe: 0.8,
  ),
  wings: _flap(t),
  feelers: 0.1 * math.sin(sway - 1.4),
  tailCurl: 0.15 + 0.12 * math.sin(sway - 1.2),
  tailSway: 0.22 * math.sin(sway - 0.5),
);

double _round(double t, double length) => 2 * math.pi * t / length;

/// Her guard up: lower, leaning in, claws ready.
FairyPose _ready(double t, double sway) {
  final p = _float(t, sway, bob: 0.025);
  return p
    ..at.y = _up - 0.04 + 0.025 * math.sin(sway)
    ..pitch = 0.24
    ..waist = 0.12
    ..headPitch = -0.22
    ..headYaw = 0
    ..left = FairyArm(
      out: 0.55,
      fwd: 0.55 + 0.05 * math.sin(sway),
      twist: 0.75,
      elbow: 1.35,
      wrist: -0.25,
    )
    ..right = FairyArm(
      out: 0.6,
      fwd: 0.35 + 0.05 * math.sin(sway - 1),
      twist: 0.7,
      elbow: 1.5,
      wrist: -0.3,
    )
    ..legL = const FairyLeg(lift: 0.1, spread: 0.06, knee: 0.7, toe: 0.7)
    ..legR = const FairyLeg(lift: 0.5, spread: 0.05, knee: 1.3, toe: 0.7);
}

/// Her body and limbs through [keys] (share of the move, pose), eased
/// from one to the next; her wings are each move's own.
FairyPose _keyed(double share, List<(double, FairyPose)> keys) {
  for (var i = 0; i + 1 < keys.length; i++) {
    final (a, p) = keys[i];
    final (b, q) = keys[i + 1];
    if (share <= b) return p.to(q, _ease((share - a) / (b - a)));
  }
  return keys.last.$2.to(keys.last.$2, 0);
}

FairyPose _idle(double t) => _float(t, _round(t, 2));
FairyPose _battleIdle(double t) => _ready(t, _round(t, 1.5));
FairyPose get _start => _ready(0, 0);

/// Tipped forward, arms back, legs trailing.
FairyPose _fly(double t) {
  final s = _round(t, 1);
  return FairyPose(
    at: Vector3(0, _up + 0.03 * math.sin(s), 0),
    pitch: 0.95 + 0.04 * math.sin(s - 0.5),
    roll: 0.05 * math.sin(s),
    waist: -0.12,
    chest: -0.16,
    headPitch: -0.7,
    left: const FairyArm(out: 0.38, fwd: -0.35, twist: 0.2, elbow: 0.25),
    right: const FairyArm(out: 0.38, fwd: -0.3, twist: 0.2, elbow: 0.3),
    legL: FairyLeg(lift: -0.12 + 0.1 * math.sin(s), knee: 0.2, toe: 1.0),
    legR: FairyLeg(lift: -0.02 - 0.1 * math.sin(s), knee: 0.4, toe: 1.0),
    wings: _flap(t, back: 0.4, amp: 0.5),
    feelers: -0.35,
    tailCurl: 0.5 + 0.1 * math.sin(s),
    tailSway: 0.2 * math.sin(s),
  );
}

/// Worn out: low, her head and arms hanging, her wings slow to it.
FairyPose _rest(double t) {
  final s = _round(t, 3);
  return FairyPose(
    at: Vector3(0, 0.2 + 0.05 * math.sin(s), 0),
    pitch: 0.2,
    waist: 0.22,
    chest: 0.14 + 0.04 * math.sin(s - 0.5),
    headPitch: 0.5,
    headRoll: 0.08,
    left: const FairyArm(out: 0.24, fwd: 0.2, twist: 0.4, elbow: 0.3),
    right: const FairyArm(out: 0.22, fwd: 0.26, twist: 0.4, elbow: 0.35),
    legL: const FairyLeg(lift: 0.2, knee: 0.6, toe: 0.9),
    legR: const FairyLeg(lift: 0.1, knee: 0.45, toe: 0.9),
    wings: _flap(t, back: 0.7, amp: 0.3),
    feelers: 0.4,
    tailCurl: -0.1 + 0.05 * math.sin(s),
    tailSway: 0.08 * math.sin(s),
  );
}

/// Draws back, darts in and rakes her claws across, darts out again.
FairyPose _attack(double t) {
  const long = 1.0;
  final back = _start
    ..at = Vector3(0, _up + 0.06, -0.22)
    ..pitch = -0.12
    ..chestYaw = -0.55
    ..headYaw = 0.45
    ..headPitch = -0.05
    ..right = const FairyArm(
      out: 1.75,
      fwd: -0.35,
      twist: 0.3,
      elbow: 1.5,
      palm: 0.9,
      open: 0.6,
    )
    ..left = const FairyArm(out: 0.6, fwd: 0.9, twist: 0.6, elbow: 0.8)
    ..legL = const FairyLeg(lift: 0.45, knee: 1.2, toe: 0.7)
    ..legR = const FairyLeg(lift: 0.7, knee: 1.6, toe: 0.7);
  final reach = _start
    ..at = Vector3(0, _up - 0.02, 0.95)
    ..pitch = 0.75
    ..chestYaw = -0.1
    ..headPitch = -0.6
    ..right = const FairyArm(
      out: 1.0,
      fwd: 1.7,
      twist: 0.2,
      elbow: 0.25,
      palm: 1.3,
      open: 0.45,
    )
    ..left = const FairyArm(out: 0.5, fwd: -0.5, twist: 0.2, elbow: 0.4)
    ..legL = const FairyLeg(lift: -0.25, knee: 0.3, toe: 1.0)
    ..legR = const FairyLeg(lift: -0.05, knee: 0.5, toe: 1.0);
  final raked = reach.to(reach, 0)
    ..at = Vector3(0, _up - 0.06, 1.02)
    ..chestYaw = 0.65
    ..headYaw = -0.4
    ..right = const FairyArm(
      out: 0.15,
      fwd: 0.95,
      twist: 0.8,
      elbow: 0.45,
      palm: 1.3,
      open: -0.4,
    );
  return _keyed(t / long, [
      (0, _start),
      (0.3, back),
      (0.46, reach),
      (0.58, raked),
      (0.66, raked),
      (1, _start),
    ])
    ..wings = _flap(
      t,
      amp: 0.46 + 0.12 * _ramp(t, 0.25, 0.4) * (1 - _ramp(t, 0.6, 0.9)),
    );
}

/// Holds out her palm, sparks gather on it, and they burst.
FairyPose _cast(double t) {
  const long = 1.5;
  final sway = _round(t, 1.5);
  final gather = _start
    ..at = Vector3(0, _up + 0.03, -0.05)
    ..pitch = 0.02
    ..waist = 0
    ..chestYaw = 0.3
    ..headPitch = 0.02
    ..headYaw = -0.2
    ..right = const FairyArm(
      out: 0.35,
      fwd: 1.35,
      twist: 0.1,
      elbow: 0.6,
      palm: 1.4,
      open: 1.0,
    )
    ..left = const FairyArm(out: 0.75, fwd: -0.3, twist: 0.3, elbow: 0.7)
    ..legL = const FairyLeg(lift: -0.05, knee: 0.5, toe: 0.8)
    ..legR = const FairyLeg(lift: 0.4, knee: 1.1, toe: 0.8);
  final burst = gather.to(gather, 0)
    ..at = Vector3(0, _up + 0.02, 0.06)
    ..pitch = 0.2
    ..chestYaw = 0.45
    ..headPitch = -0.15
    ..headYaw = -0.35
    ..right = const FairyArm(
      out: 0.4,
      fwd: 1.55,
      twist: 0,
      elbow: 0.05,
      palm: 1.5,
      open: 1.4,
    )
    ..left = const FairyArm(out: 0.95, fwd: -0.6, twist: 0.2, elbow: 0.4);
  final kick = burst.to(gather, 0.5)
    ..at = Vector3(0, _up + 0.05, -0.12)
    ..pitch = -0.08;
  final p = _keyed(t / long, [
    (0, _start),
    (0.2, gather),
    (0.58, gather),
    (0.65, burst),
    (0.72, burst),
    (0.8, kick),
    (1, _start),
  ]);
  // (Her hand trembles as it fills.)
  final k = _ramp(t, 0.35, 0.8) * (1 - _ramp(t, 0.86, 0.92));
  p.right = FairyArm(
    out: p.right.out + 0.02 * k * math.sin(t * 55),
    fwd: p.right.fwd + 0.02 * k * math.sin(t * 47),
    twist: p.right.twist,
    elbow: p.right.elbow,
    wrist: p.right.wrist,
    palm: p.right.palm,
    open: p.right.open,
  );
  p.at.y += 0.02 * math.sin(sway) * _ramp(t, 0, 0.3) * (1 - _ramp(t, 1.2, 1.5));
  return p..wings = _flap(t);
}

/// Knocked head over heels backwards, she catches herself.
FairyPose _hit(double t) {
  const long = 1.0;
  final s = t / long;
  final loose = _start
    ..at = Vector3(0, _up + 0.05, -0.5)
    ..waist = -0.2
    ..chest = -0.2
    ..headPitch = -0.4
    ..left = const FairyArm(out: 1.5, fwd: 0.5, twist: 0.2, elbow: 0.5)
    ..right = const FairyArm(out: 1.3, fwd: 0.7, twist: 0.2, elbow: 0.6)
    ..legL = const FairyLeg(lift: 0.6, spread: 0.2, knee: 0.7, toe: 0.4)
    ..legR = const FairyLeg(lift: 0.9, spread: 0.15, knee: 1.1, toe: 0.4);
  final p = _keyed(s, [
    (0, _start),
    (0.16, loose..at = Vector3(0, _up + 0.08, -0.2)),
    (0.5, loose.to(loose, 0)..at = Vector3(0, _up - 0.02, -0.55)),
    (0.68, _start..at = Vector3(0, _up - 0.1, -0.5)),
    (1, _start),
  ]);
  final wild = _ramp(s, 0, 0.1) * (1 - _ramp(s, 0.55, 0.75));
  return p
    ..pitch -= 2 * math.pi * _ramp(s, 0.02, 0.66)
    ..roll += 0.35 * math.sin(s * math.pi * 2) * wild
    ..wings = _flap(t).to(const FairyWings(back: 0.9, bend: 0.3), wild * 0.8);
}

/// Curled up behind her crossed arms, her wings drawn in.
FairyPose _guard(double t) {
  const long = 1.0;
  final s = t / long;
  final shut = _start
    ..at = Vector3(0, _up - 0.03, -0.12)
    ..pitch = 0.1
    ..waist = 0.3
    ..chest = 0.2
    ..headPitch = 0.35
    ..left = const FairyArm(out: 0.5, fwd: 1.15, twist: 1.0, elbow: 1.9)
    ..right = const FairyArm(out: 0.5, fwd: 1.0, twist: 1.0, elbow: 1.9)
    ..legL = const FairyLeg(lift: 1.1, knee: 1.7, toe: 0.7)
    ..legR = const FairyLeg(lift: 1.3, knee: 1.8, toe: 0.7);
  final k = _ramp(s, 0, 0.2) * (1 - _ramp(s, 0.7, 1));
  return _start.to(shut, k)
    ..wings = _flap(t, back: 0.42 + 0.35 * k, amp: 0.46 - 0.2 * k);
}

/// Flits to one side, rolling, and back.
FairyPose _dodge(double t) {
  const long = 0.8333333333333334;
  final s = t / long;
  final k = _ramp(s, 0.05, 0.35) * (1 - _ramp(s, 0.6, 1));
  final p = _start.to(
    _start
      ..at = Vector3(0.6, _up + 0.12, -0.15)
      ..legL = const FairyLeg(lift: 0.5, spread: 0.1, knee: 1.2, toe: 0.8)
      ..legR = const FairyLeg(lift: 0.2, spread: 0.1, knee: 0.9, toe: 0.8),
    k,
  );
  return p
    ..roll = -0.6 * math.sin(math.pi * 2 * _ramp(s, 0, 1)) + p.roll
    ..headRoll = 0.25 * math.sin(math.pi * 2 * _ramp(s, 0, 1))
    ..wings = _flap(t, amp: 0.46 + 0.1 * k);
}

/// Her wings give out: round and round, down like a leaf, to lie on her
/// front under them.
FairyPose _ko(double t) {
  const long = 2.6;
  final s = t / long;
  final shock = _start
    ..at = Vector3(0, _up + 0.08, -0.05)
    ..pitch = -0.35
    ..chest = -0.25
    ..headPitch = -0.45
    ..left = const FairyArm(out: 1.3, fwd: 0.3, twist: 0.2, elbow: 0.6)
    ..right = const FairyArm(out: 1.4, fwd: 0.2, twist: 0.2, elbow: 0.7);
  final fall = FairyPose(
    at: Vector3(0, 0.12, 0),
    pitch: 0.7,
    waist: 0.15,
    chest: 0.1,
    headPitch: 0.35,
    headRoll: 0.15,
    left: const FairyArm(out: 1.2, fwd: 0.35, twist: 0.2, elbow: 0.35),
    right: const FairyArm(out: 1.0, fwd: 0.4, twist: 0.2, elbow: 0.45),
    legL: const FairyLeg(lift: 0.15, spread: 0.12, knee: 0.5, toe: 0.9),
    legR: const FairyLeg(lift: 0.3, spread: 0.1, knee: 0.7, toe: 0.9),
    feelers: 0.2,
  );
  final down = FairyPose(
    at: Vector3(0, -0.5, 0),
    pitch: math.pi / 2,
    headYaw: 1.05,
    headPitch: -0.12,
    left: const FairyArm(
      out: 1.8,
      fwd: 0.05,
      twist: 1.55,
      elbow: 0.85,
      palm: 0.1,
      open: 0.1,
    ),
    right: const FairyArm(
      out: 0.6,
      fwd: 0.05,
      twist: -1.5,
      elbow: 0.3,
      palm: 3,
    ),
    legL: const FairyLeg(lift: 0.02, spread: 0.1, knee: 0.05, toe: 1.25),
    legR: const FairyLeg(lift: 0.02, spread: 0.22, knee: 0.12, toe: 1.25),
    feelers: -0.3,
    tailCurl: -0.38,
    tailSway: 0.3,
  );
  final p = _keyed(s, [
    (0, _start),
    (0.1, shock),
    (0.4, fall),
    (0.8, down),
    (1, down),
  ]);
  // The leaf's way down: circling, rocking as it goes, slower at last.
  final turn = _ramp(s, 0.08, 0.8);
  final free = _ramp(s, 0.1, 0.25) * (1 - _ramp(s, 0.58, 0.8));
  final a = turn * 2 * math.pi * 1.75;
  p
    ..yaw = a
    ..roll += 0.4 * math.sin(a * 1.3) * free
    ..at.x += 0.28 * math.sin(a) * free
    ..at.z += 0.28 * (math.cos(a) - 1) * free;
  final flutter = FairyWings(
    back: 0.35 + 0.25 * math.sin(t * 15),
    bend: 0.25 * math.sin(t * 15 - 1),
  );
  const flat = FairyWings(back: -0.02, bend: -0.12, lift: 0.05);
  return p
    ..wings = _flap(t)
        .to(flutter, _ramp(s, 0.03, 0.14))
        .to(flat, _ramp(s, 0.6, 0.86));
}

/// A twirl upward, arms thrown wide, and back to her guard.
FairyPose _victory(double t) {
  const long = 2.0;
  final s = t / long;
  final joy = _start
    ..at = Vector3(0, _up + 0.32, 0)
    ..pitch = -0.06
    ..waist = -0.1
    ..chest = -0.12
    ..headPitch = -0.25
    ..left = const FairyArm(out: 2.3, fwd: 0.1, twist: 0.1, elbow: 0.35)
    ..right = const FairyArm(out: 2.45, fwd: 0.1, twist: 0.1, elbow: 0.3)
    ..legL = const FairyLeg(lift: -0.1, knee: 0.3, toe: 1.1)
    ..legR = const FairyLeg(lift: 0.4, knee: 1.3, toe: 1.0);
  return _keyed(s, [
      (0, _start),
      (0.3, joy),
      (0.7, joy.to(joy, 0)..at.y = _up + 0.36),
      (1, _start),
    ])
    ..yaw = 4 * math.pi * _ramp(s, 0.08, 0.8)
    ..wings = _flap(t);
}

final fairyMoves = <FairyMove>[
  const FairyMove('idle', 'Hover', 2, _idle, group: 'field'),
  const FairyMove('battleIdle', 'Battle hover', 1.5, _battleIdle),
  const FairyMove('fly', 'Fly', 1, _fly, group: 'field'),
  const FairyMove('rest', 'Worn out', 3, _rest, group: 'field'),
  const FairyMove(
    'attack',
    'Claw dart',
    1,
    _attack,
    loop: false,
    events: [(0.52, 'hit', 'hand_R')],
  ),
  const FairyMove(
    'castMagic',
    'Spark burst',
    1.5,
    _cast,
    loop: false,
    events: [(0.65, 'cast', 'hand_R')],
    effects: [
      ('interact_sparkle', 'hand_R', 0.2, 0.3),
      ('interact_sparkle', 'hand_R', 0.4, 0.45),
      ('crit_star_burst', 'hand_R', 0.64, 0.9),
    ],
  ),
  const FairyMove('hit', 'Hit', 1, _hit, loop: false),
  const FairyMove('guard', 'Guard', 1, _guard, loop: false),
  const FairyMove('dodge', 'Dodge', 0.8333333333333334, _dodge, loop: false),
  FairyMove(
    'ko',
    'Knocked out',
    2.6,
    _ko,
    loop: false,
    grounded: (s) => s > 0.82,
  ),
  const FairyMove('victory', 'Victory', 2, _victory, loop: false),
];

FairyMove? fairyMove(String id) {
  for (final m in fairyMoves) {
    if (m.id == id) return m;
  }
  return null;
}
