/// The dog's moves: made from its rig, not keyed by hand, so each one fits
/// every build, leg length and size. A pose says where each paw is; the
/// rig works the legs out, so a paw that is down stays where it was put.
/// Walking, trotting and running are told as steps: each paw's turn on
/// the ground and in the air, the ground paws carried back at exactly
/// the speed the game moves the dog forward ([dogRoot]).
///
/// The battle moves share their names with the rat's, the bat's and the
/// spider's, so a battle game plays a dog unchanged; the rest are what a
/// dog in a town does (sit, lie down, sleep, sniff, bark, wag, scratch,
/// beg). Friendly or fierce is the game's choice: both sets are here.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../model.dart';
import 'rig.dart';
import 'spec.dart';

part '../cat/moves.dart';

/// A move: [pose] at any time from 0 to its [duration] (seconds, by the
/// dog: a big one moves slower).
class DogMove {
  const DogMove(
    this.id,
    this.label,
    this.duration,
    this.pose, {
    this.loop = true,
    this.group = 'battle',
    this.events = const [],
  });
  final String id, label;
  final double Function(DogSpec s) duration;
  final bool loop;

  /// 'field' (getting about, moods, town life) or 'battle'.
  final String group;

  /// Cues for a game: (share of the move's time, what, where: an attach
  /// point).
  final List<(double, String, String)> events;
  final DogPose Function(DogRig rig, double t, double duration) pose;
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

/// A dog's pace: a big one steps slower.
double _pace(DogSpec s) => math.pow(s.u / 0.55, 0.3).toDouble();

/// How long its legs are against a standard dog's.
double _legK(DogSpec s) => (s.front.top.y + s.standHeight) / (0.62 * s.u);

/// A way of stepping.
class DogGait {
  const DogGait({
    required this.period,
    required this.duty,
    required this.travel,
    required this.lift,
    required this.drop,
    required this.phase,
  });

  /// Seconds a cycle for a standard dog; the share of it a paw is down;
  /// how far a paw is carried back while down and how high it lifts
  /// (shares of the dog's size, for standard legs); how far the body
  /// rides below standing (the same).
  final double period, duty, travel, lift, drop;

  /// When each paw comes down (shares of the cycle): hind left, front
  /// left, hind right, front right.
  final List<double> phase;

  /// (However small and quick it is, a paw is down for two keys of the
  /// clip or more: in fewer it could not be seen to stand still.)
  double seconds(DogSpec s) => math.max(
    math.max(0.6 * period, 2.02 / (monsterClipFps * duty)),
    period * _pace(s) * math.sqrt(_legK(s).clamp(0.3, 1.5)),
  );

  /// How far the body rides below its standing height, in metres: never
  /// lower than its legs can fold under it.
  double dropOf(DogSpec s) {
    var most = double.infinity;
    for (final l in [s.front, s.hind]) {
      final folded = math.sqrt(
        l.upper * l.upper +
            l.lower * l.lower -
            2 * l.upper * l.lower * math.cos(1.25),
      );
      final high = s.standHeight + l.top.y - s.pawHeight;
      most = math.min(most, high - folded - l.pastern * 0.8);
    }
    return math.max(0.0, math.min(drop * s.u * _legK(s), most));
  }

  double travelOf(DogSpec s) {
    var most = double.infinity;
    for (final l in [s.front, s.hind]) {
      // (How far along the ground a paw can be from under its top
      // joint, the body riding at this gait's height.)
      final reach = (l.upper + l.lower) * 0.97 + l.pastern * 0.8;
      final high = s.standHeight + l.top.y - s.pawHeight - dropOf(s);
      final span = math.sqrt(math.max(0.0, reach * reach - high * high));
      most = math.min(most, 1.3 * span);
    }
    return math.min(travel * s.u * _legK(s), most);
  }

  /// The speed that keeps the ground paws still (m/s along +Z).
  double speed(DogSpec s) => travelOf(s) / (duty * seconds(s));
}

/// Walk: four beats, each paw in turn (hind left, front left, hind
/// right, front right), three on the ground most of the time.
const dogWalk = DogGait(
  period: 0.82,
  duty: 0.64,
  travel: 0.46,
  lift: 0.07,
  drop: 0.03,
  phase: [0, 0.25, 0.5, 0.75],
);

/// Trot: two beats, the paws in diagonal pairs, a moment in the air
/// between.
const dogTrot = DogGait(
  period: 0.52,
  duty: 0.44,
  travel: 0.5,
  lift: 0.1,
  drop: 0.035,
  phase: [0.5, 0, 0, 0.5],
);

/// Run: a gallop. The hind paws land one after the other and drive off,
/// then the front pair; the back folds and stretches between.
const dogRun = DogGait(
  period: 0.42,
  duty: 0.27,
  travel: 0.52,
  lift: 0.15,
  drop: 0.05,
  phase: [0.0, 0.44, 0.09, 0.53],
);

/// Creep: a slow, low walk.
const dogCreep = DogGait(
  period: 1.5,
  duty: 0.72,
  travel: 0.34,
  lift: 0.05,
  drop: 0.11,
  phase: [0, 0.25, 0.5, 0.75],
);

/// One paw at [c] of the cycle (a share), stepping by [g]: down and
/// carried back, or lifted and swung forward. [centre] moves the middle
/// of its step forward of where it stands at rest.
DogLeg _step(
  DogSpec s,
  DogGait g,
  double c,
  double start,
  bool front,
  double centre,
) {
  final ph = (c - start) % 1.0;
  final travel = g.travelOf(s);
  if (ph < g.duty) {
    final k = ph / g.duty; // (0 landing .. 1 leaving)
    // (The pastern leans with the leg; the heel peels up as it leaves.)
    final peel = _ramp(k, 0.8, 1.0);
    return DogLeg(
      z: centre + travel * (0.5 - k),
      pastern: 0.28 * (0.5 - k) - 0.25 * peel * (front ? 1 : 0.6),
      toes: 0,
    );
  }
  final k = (ph - g.duty) / (1 - g.duty); // (0 lifting .. 1 landing)
  final up = math.sin(math.pi * k);
  // (It leaves the ground at the speed it was carried back, and meets it
  // again the same way: no jerk at either end.)
  final vz = travel / g.duty * (1 - g.duty);
  final h00 = 2 * k * k * k - 3 * k * k + 1, h10 = k * k * k - 2 * k * k + k;
  final h01 = -2 * k * k * k + 3 * k * k, h11 = k * k * k - k * k;
  final z = -0.5 * travel * h00 - vz * h10 + 0.5 * travel * h01 - vz * h11;
  final fold = math.sin(math.pi * math.min(1.0, k * 1.25));
  // (Toes pointed down reach below the paw's joint: they point only as
  // far as the paw's height leaves room for, so they never dip into the
  // ground.)
  final l = front ? s.front : s.hind;
  final reach = (l.toe.z - l.paw.z) * 1.25 + l.radius;
  final y = g.lift * s.u * _legK(s) * (0.4 * up + 0.6 * up * up);
  final toes = -math.min(
    (front ? 0.9 : 0.6) * fold * (1 - _ramp(k, 0.55, 0.95)),
    math.asin((y * 0.9 / reach).clamp(0.0, 1.0)),
  );
  return DogLeg(
    z: centre + z,
    y: y,
    // (The paw folds back under as it lifts, then reaches for the
    // ground.)
    pastern: -0.14 - (front ? 0.95 : 0.55) * fold + 0.42 * _ramp(k, 0.6, 1),
    toes: toes,
  );
}

/// Where the middle of a paw's step is, so the leg can reach both ends
/// of it: under its top joint.
double _centre(DogSpec s, bool front) {
  final l = front ? s.front : s.hind;
  return (l.top.z - l.low.z) * (front ? 0.85 : 0.35) -
      (l.paw.z - l.low.z) * 0.3;
}

/// The four paws at [c] of gait [g]'s cycle.
(DogLeg, DogLeg, DogLeg, DogLeg) _steps(DogSpec s, DogGait g, double c) {
  final cf = _centre(s, true), ch = _centre(s, false);
  return (
    _step(s, g, c, g.phase[0], false, ch),
    _step(s, g, c, g.phase[1], true, cf),
    _step(s, g, c, g.phase[2], false, ch),
    _step(s, g, c, g.phase[3], true, cf),
  );
}

DogPose _walk(DogRig rig, double t, double length, {DogGait g = dogWalk}) {
  final s = rig.spec;
  final c = t / length, w = 2 * math.pi * c;
  final (hl, fl, hr, fr) = _steps(s, g, c);
  final low = g == dogCreep;
  return DogPose(
    offset: Vector3(0, -g.dropOf(s) + 0.006 * s.u * math.cos(2 * w), 0),
    pitch: 0.012 * math.sin(2 * w) - (low ? 0.04 : 0),
    roll: 0.03 * math.sin(w),
    loinYaw: 0.05 * math.sin(w + 0.6),
    chestYaw: -0.06 * math.sin(w + 0.6),
    neck: (low ? -0.55 : -0.12) + 0.03 * math.sin(2 * w + 0.5),
    headPitch: (low ? 0.4 : 0.1) - 0.03 * math.sin(2 * w + 0.5),
    ears: low ? 0.5 : 0.15,
    earFlop: 0.08 * math.sin(2 * w),
    hindL: hl,
    frontL: fl,
    hindR: hr,
    frontR: fr,
    tailLift: low ? -0.25 : 0.05,
    tailSway: 0.18 * math.sin(w),
    tailWave: 0.08,
    tailPhase: w,
  );
}

DogPose _trot(DogRig rig, double t, double length) {
  final s = rig.spec, g = dogTrot;
  final c = t / length, w = 2 * math.pi * c;
  final (hl, fl, hr, fr) = _steps(s, g, c);
  // (Up between the beats: each pair pushes off into a short float.)
  final bob = math.cos(2 * w - 2.3);
  return DogPose(
    offset: Vector3(0, -g.dropOf(s) + 0.018 * s.u * _legK(s) * bob, 0),
    pitch: 0.015 * math.sin(2 * w),
    roll: 0.02 * math.sin(w),
    loinYaw: 0.04 * math.sin(w),
    chestYaw: -0.05 * math.sin(w),
    neck: -0.05 - 0.03 * bob,
    headPitch: 0.06 + 0.03 * bob,
    ears: 0.3,
    earFlop: 0.2 * bob,
    jaw: 0.25,
    tongue: 0.5,
    hindL: hl,
    frontL: fl,
    hindR: hr,
    frontR: fr,
    tailLift: 0.3,
    tailSway: 0.22 * math.sin(w),
    tailWave: 0.1,
    tailPhase: 2 * w,
  );
}

DogPose _run(DogRig rig, double t, double length) {
  final s = rig.spec, g = dogRun;
  final c = t / length, w = 2 * math.pi * c;
  final (hl, fl, hr, fr) = _steps(s, g, c);
  final k = s.u * _legK(s);
  // (Gathered: the hind paws swing in under the body while the front
  // pair is still down or just up; stretched: as the hind pair drives
  // off and the front pair reaches.)
  final gather = 0.5 + 0.5 * math.cos(w - 2 * math.pi * 0.86);
  final stretch = 0.5 + 0.5 * math.cos(w - 2 * math.pi * 0.36);
  // (Two floats a stride: a long one gathered, a short one stretched.)
  final air =
      0.07 * k * _bump(c % 1.0, 0.72, 0.88, 1.02) +
      0.07 * k * _bump((c + 1) % 1.0 - 1, -0.28, -0.12, 0.02) +
      0.03 * k * _bump(c % 1.0, 0.3, 0.38, 0.46);
  return DogPose(
    offset: Vector3(0, -g.dropOf(s) + air - 0.03 * k * gather, 0),
    pitch: 0.1 * gather - 0.07 * stretch,
    loin: -0.3 * gather + 0.12 * stretch,
    chest: -0.14 * gather + 0.06 * stretch,
    neck: 0.1 * gather - 0.22 * stretch,
    headPitch: 0.12 * stretch + 0.02,
    ears: -0.7,
    earFlop: 0.5 * stretch,
    jaw: 0.3,
    tongue: 0.6,
    hindL: hl,
    frontL: fl,
    hindR: hr,
    frontR: fr,
    tailLift: 0.25 - 0.2 * gather,
    tailWave: 0.06,
    tailPhase: w,
  );
}

/// A blink, once in a move [k] of the way through.
double _blink(double k, [double at = 0.42]) =>
    _bump(k, at - 0.035, at, at + 0.04);

/// Standing easy: breathing, a look about, an ear flick, the tail slow.
DogPose _idle(DogRig rig, double t, double length) {
  final k = t / length, w = 2 * math.pi * k;
  final flick = _bump(k, 0.62, 0.65, 0.7);
  final look = _ramp(k, 0.15, 0.25) - _ramp(k, 0.5, 0.6);
  return DogPose(
    chest: 0.012 * math.sin(w * 3),
    neck: 0.03 * math.sin(w),
    neckYaw: 0.3 * look,
    headYaw: 0.25 * look,
    headPitch: 0.02 * math.sin(w * 3),
    headRoll: 0.08 * look,
    lids: _blink(k),
    ears: 0.2 + 0.2 * look,
    earsRight: 0.2 + 0.2 * look - 0.9 * flick,
    tailLift: 0.05,
    tailSway: 0.2 * math.sin(w * 2),
    tailWave: 0.05,
    tailPhase: w * 2,
  );
}

/// How far the hips come down to sit, and the hind paw's pose there:
/// the hock on the ground, the paw flat ahead of it, the knee up.
(double, DogLeg) _sitHind(DogSpec s, double k) {
  final l = s.hind;
  final hipLow =
      s.pawHeight +
      l.pastern * 0.16 +
      l.radius * 2.2 +
      0.55 * s.fringe +
      // (Curls pad the thighs it sits on.)
      (s.coat == 'curly' ? 0.45 * l.radius : 0);
  final drop = (s.standHeight + l.top.y - hipLow) * k;
  return (
    drop,
    DogLeg(
      z: l.pastern * 0.75 * k,
      x: 0.05 * s.u * k,
      // (Laid nearly flat, the hock just clear of the ground by its own
      // thickness.)
      pastern:
          (1.37 -
              math.max(
                0.09,
                math.asin((0.4 * l.radius / l.pastern).clamp(0.0, 1.0)),
              )) *
          k,
    ),
  );
}

/// Where the front legs' tops come to (how far ahead of the hips, how
/// far above where they stood) with the body tipped up by [pitch] and
/// its back bent by [loin] and [chest].
(double, double) _along(DogSpec s, double pitch, double loin, double chest) {
  final top = s.front.top;
  final a = s.loinJoint, b = s.chestJoint;
  var y = 0.0, z = 0.0, turn = pitch;
  void go(Vector3 d) {
    final c = math.cos(turn), n = math.sin(turn);
    z += d.z * c - d.y * n;
    y += d.z * n + d.y * c;
  }

  go(a);
  turn -= loin;
  go(b - a);
  turn -= chest;
  go(top - b);
  return (z, y - top.y);
}

/// The pitch that keeps the chest up on straight front legs when the
/// hips have come down by [drop] and the back is bent.
double _curvedPitch(DogSpec s, double drop, double loin, double chest) {
  var lo = 0.0, hi = 1.45;
  for (var i = 0; i < 24; i++) {
    final m = (lo + hi) / 2;
    if (_along(s, m, loin, chest).$2 < drop * 0.98) {
      lo = m;
    } else {
      hi = m;
    }
  }
  return lo;
}

/// The body pose of sitting [k] (0 standing .. 1 sat): the hips down and
/// a little forward, the chest still up on the front legs.
DogPose _sat(
  DogRig rig,
  double k, {
  double neck = 0,
  double neckYaw = 0,
  double headPitch = 0,
  double headYaw = 0,
  double headRoll = 0,
  double jaw = 0,
  double tongue = 0,
  double lids = 0,
  double ears = 0.2,
  double tailSway = 0,
  double tailWave = 0,
  double tailPhase = 0,
  DogLeg? frontL,
  DogLeg? frontR,
  DogLeg? hindL,
  double lean = 0,
  double curl = 0,
}) {
  final s = rig.spec;
  final (drop, laid) = _sitHind(s, k);
  // (The chest stays about where it stood: the body tips up by what the
  // hips came down.)
  final back = s.front.top.z;
  // (A cat sits up steep, its back in one round curve.)
  final (loinBend, chestBend) = s.cat ? (0.62 * k, 0.4 * k) : (0.0, 0.0);
  final pitch = s.cat
      ? _curvedPitch(s, drop, loinBend, chestBend) + lean
      : math.asin((drop * 0.86 / back).clamp(0.0, 0.92)) + lean;
  final forward = s.cat
      ? (back - _along(s, pitch, loinBend, chestBend).$1) * 0.75
      : back * (1 - math.cos(pitch)) * 0.75;
  // (Which way the chest points, for the neck to hold the head level.)
  final up = pitch - loinBend - chestBend;
  // (Its back rounded forward, by as much as keeps the chest up off the
  // ground: a long low dog sits with its front propped up straight.)
  final round =
      (math.asin((_room(s) * 0.35 / back.abs()).clamp(0.0, 1.0)) / 0.26).clamp(
        0.0,
        1.0,
      );
  // The hind feet come forward with the hips, the hocks just ahead of
  // them, so the knees fold up in front.
  final h = s.hind;
  final hipZ = forward + h.top.z * math.cos(pitch) - h.top.y * math.sin(pitch);
  final hockZ = h.paw.z + laid.z - h.pastern * 0.98;
  // (Far enough ahead for the leg to close: folded tighter than a knee
  // goes, a long leg would push its hock down into the ground.)
  final tight =
      1.03 *
      math.sqrt(
        h.upper * h.upper +
            h.lower * h.lower -
            2 * h.upper * h.lower * math.cos(0.5),
      );
  final above = s.standHeight + h.top.y - drop - s.pawHeight - h.pastern * 0.16;
  final ahead = math.max(
    0.04 * s.u,
    math.sqrt(math.max(0.0, tight * tight - above * above)),
  );
  final hind = DogLeg(
    z: laid.z + (hipZ + ahead - hockZ) * k,
    x: laid.x,
    pastern: laid.pastern,
    fold: k,
  );
  final stood = DogLeg(z: forward * (s.cat ? -0.3 : 0.25), pastern: -0.1 * k);
  return DogPose(
    offset: Vector3(0, -drop, forward),
    pitch: pitch,
    loin: s.cat ? -loinBend : -0.2 * k * round,
    loinYaw: curl,
    chest: s.cat ? -chestBend : -0.12 * k * round,
    chestYaw: curl,
    neck: -0.32 * up + neck,
    neckYaw: neckYaw,
    headPitch: -0.42 * up + headPitch,
    headYaw: headYaw,
    headRoll: headRoll,
    jaw: jaw,
    tongue: tongue,
    lids: lids,
    ears: ears,
    frontL: frontL ?? stood,
    frontR: frontR ?? frontL ?? stood,
    hindL: hindL ?? hind,
    hindR: hind,
    tailFlat: k,
    tailSway: tailSway,
    tailWave: tailWave,
    tailPhase: tailPhase,
  );
}

DogPose _sit(DogRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return _sat(
    rig,
    1,
    neck: 0.02 * math.sin(w),
    headYaw: 0.12 * math.sin(w),
    lids: _blink(t / length),
    headRoll: 0.1 * _bump(t / length, 0.55, 0.65, 0.85),
    tailSway: 0.5 * math.sin(w * 3),
  );
}

/// Lying down, chest on the ground, front paws out ahead, head up.
DogPose _lie(
  DogRig rig,
  double t,
  double length, {
  double head = 0,
  double side = 0,
}) {
  final s = rig.spec;
  final w = 2 * math.pi * t / length;
  final (_, hind) = _sitHind(s, 1);
  final f = s.front;
  // (The forearm flat on the ground ahead of the elbow.)
  final reach = f.lower * 0.92 + f.pastern * 0.7 + (f.top.z - f.paw.z) * 0.2;
  return DogPose(
    offset: Vector3(0, -s.standHeight * 0.5, 0),
    pitch: 0.04,
    roll: -0.12 * side,
    loin: -0.05,
    loinYaw: 0.2 * side,
    chest: 0.02 + 0.012 * math.sin(w * 2),
    neck: 0.1 - 0.75 * head,
    neckYaw: 0.25 * side * head,
    headPitch: 0.05 - 0.12 * head + 0.01 * math.sin(w * 2),
    headRoll: 0.2 * side * head,
    // (Its eyes shut as its head goes down.)
    lids: math.max(_ramp(head, 0.4, 1), _blink(t / length)),
    ears: 0.1 - 0.5 * head,
    frontL: DogLeg(z: reach, pastern: 1.15, x: 0.01 * s.u),
    hindL: DogLeg(
      z: hind.z + 0.1 * s.u * side,
      x: hind.x + 0.1 * s.u * side,
      pastern: hind.pastern,
    ),
    hindR: DogLeg(
      z: hind.z + 0.12 * s.u * side,
      x: hind.x - 0.04 * s.u * side,
      pastern: hind.pastern,
    ),
    tailFlat: 1,
    settle: 1,
    tailSway: 0.5 + 0.1 * math.sin(w) * (1 - head),
  );
}

/// Nose to the ground, working along a scent.
DogPose _sniff(DogRig rig, double t, double length) {
  final k = t / length, w = 2 * math.pi * k;
  final down = _bump(k, 0.04, 0.2, 0.94);
  return DogPose(
    offset: Vector3(0, -0.03 * rig.spec.u * down, 0),
    pitch: -0.07 * down,
    chest: -0.1 * down,
    neck: -1.05 * down,
    neckYaw: 0.35 * math.sin(w * 2) * down,
    headPitch: 0.2 * down + 0.03 * math.sin(t * 28) * down,
    ears: 0.4 * down,
    earFlop: 0.3 * down,
    tailLift: 0.2 * down,
    tailSway: 0.3 * math.sin(w * 4) * down,
  );
}

/// Barking: three sharp barks, the head thrown up, the front paws
/// bouncing.
DogPose _bark(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  var bark = 0.0;
  for (final at in const [0.12, 0.4, 0.68]) {
    bark = math.max(bark, _bump(k, at, at + 0.06, at + 0.22));
  }
  return DogPose(
    offset: Vector3(0, 0.01 * s.u * bark, -0.02 * s.u * bark),
    pitch: 0.06 * bark,
    chest: 0.05 * bark,
    neck: 0.12 + 0.2 * bark,
    headPitch: 0.25 * bark,
    jaw: 0.95 * bark,
    ears: 0.6 - 0.4 * bark,
    frontL: DogLeg(
      y: 0.03 * s.u * math.max(0, bark - 0.4),
      pastern: -0.2 * bark,
    ),
    hindL: DogLeg(z: -0.02 * s.u),
    tailLift: 0.45,
    tailSway: 0.15 * math.sin(k * 30),
  );
}

/// Happy: the tail going, the hips swinging with it, panting.
DogPose _wag(DogRig rig, double t, double length) {
  final k = t / length, w = 2 * math.pi * k;
  final wag = math.sin(w * 6);
  return DogPose(
    loinYaw: 0.07 * wag,
    chestYaw: -0.03 * wag,
    roll: 0.02 * wag,
    neck: 0.08,
    headPitch: 0.1 + 0.02 * math.sin(t * 16),
    headRoll: 0.06 * math.sin(w),
    jaw: 0.45 + 0.08 * math.sin(t * 16),
    tongue: 0.8,
    ears: -0.1,
    tailLift: 0.5,
    tailSway: 0.75 * wag,
    tailWave: 0.25,
    tailPhase: w * 6,
  );
}

/// Sat, a hind paw up scratching behind its ear.
DogPose _scratch(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final up = _bump(k, 0.08, 0.25, 0.92);
  final rake = math.sin(t * 26) * up;
  final l = s.hind;
  // (The paw brought up beside the neck, in the body's own frame: as
  // near as the leg reaches, the head coming round and down to meet it
  // the rest of the way.)
  final toNeck = s.neckJoint - l.paw;
  final want =
      l.paw +
      Vector3(0.09 * s.u, toNeck.y + 0.02 * s.u, toNeck.z * 0.9) -
      l.top;
  final far = (l.upper + l.lower) * 0.88 + l.pastern * 0.3;
  final short = (1 - far / want.length).clamp(0.0, 0.6);
  var place = l.top + want * math.min(1.0, far / want.length);
  // (Beside the body, never in it: out past its side there, and past
  // what its curl brings round.)
  final curled = (0.22 + 0.5 * short);
  final tr = s.trunk;
  final z0 = tr.point(-1, 0).z, z1 = tr.point(1, 0).z;
  for (var i = 0; i < 3; i++) {
    final at = ((place.z - z0) / (z1 - z0) * 2 - 1).clamp(-0.9, 0.9);
    final top = tr.point(at, 0).y, low = tr.point(at, math.pi).y;
    final h = ((place.y - (top + low) / 2) / ((top - low) / 2)).clamp(-1, 1);
    final side = tr.point(at, math.pi / 2).x.abs() * math.sqrt(1 - h * h);
    final round =
        math.max(0.0, place.z - s.loinJoint.z) * math.sin(curled) +
        math.max(0.0, place.z - s.chestJoint.z) * math.sin(curled);
    place.x = math.max(place.x, side + round + l.radius * 1.6 + 0.02 * s.u);
    final way = place - l.top;
    if (way.length > far) place = l.top + way * (far / way.length);
  }
  final to = place - l.paw;
  final held = DogLeg(
    held: true,
    x: to.x,
    y: to.y + 0.035 * s.u * rake,
    z: to.z + 0.03 * s.u * rake,
    pastern: 0.4,
    toes: -0.3,
    out: 0.5,
  );
  final (_, sat) = _sitHind(s, 1);
  return _sat(
    rig,
    1,
    lean: 0.02,
    // (Curled round toward the paw, head tipped and brought down to it.)
    curl: (0.22 + 0.5 * short) * up,
    neck: -(0.3 + 0.4 * short) * up,
    neckYaw: (0.45 + 0.6 * short) * up,
    headRoll: 0.4 * up,
    headPitch: 0.1 * up,
    ears: -0.3 * up,
    // (Picked up off the ground first, hock and all, then brought
    // round to the neck.)
    hindL: DogLeg(
      // (A little out to its side on the way, clear of the hip.)
      x: sat.x + (l.upper + l.lower) * 0.15 * math.sin(math.pi * up),
      y: sat.y + (l.pastern * 0.5 + l.radius) * math.sin(math.pi * up),
      z: sat.z,
      pastern: sat.pastern,
      toes: sat.toes,
      out: sat.out,
    ).lerp(held, up),
  );
}

/// Sat up on its haunches, front paws held up, asking.
DogPose _beg(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length, w = 2 * math.pi * k;
  final up = _bump(k, 0.05, 0.25, 0.93);
  final f = s.front;
  final paws = DogLeg(
    held: true,
    y: f.lower * 0.75,
    z: f.upper * 0.5,
    pastern: -1.0,
    toes: -0.5,
  );
  final wave = 0.03 * s.u * math.sin(w * 4) * up;
  return _sat(
    rig,
    1,
    lean: 0.55 * up,
    neck: -0.1 * up,
    headPitch: 0.1 * up,
    jaw: 0.3 * up,
    tongue: 0.5 * up,
    ears: 0.4,
    tailSway: 0.6 * math.sin(w * 5),
    frontL: const DogLeg().lerp(
      DogLeg(
        held: true,
        y: paws.y + wave,
        z: paws.z,
        pastern: paws.pastern,
        toes: paws.toes,
      ),
      up,
    ),
    frontR: const DogLeg().lerp(
      DogLeg(
        held: true,
        y: paws.y - wave,
        z: paws.z,
        pastern: paws.pastern,
        toes: paws.toes,
      ),
      up,
    ),
  );
}

/// Ready to fight: low in front, weight shifting, a growl.
DogPose _battleIdle(DogRig rig, double t, double length) {
  final s = rig.spec;
  final w = 2 * math.pi * t / length;
  return DogPose(
    offset: Vector3(
      0,
      -_down(s, 0.035 * s.u) + 0.008 * s.u * math.sin(w * 2),
      0,
    ),
    pitch: -0.04,
    chest: -0.05,
    neck: -0.3,
    headPitch: 0.26,
    jaw: 0.18 + 0.05 * math.sin(w * 4),
    ears: -0.35,
    frontL: DogLeg(x: 0.03 * s.u, z: 0.03 * s.u),
    hindL: DogLeg(x: 0.02 * s.u, z: -0.03 * s.u),
    tailLift: 0.3,
    tailWave: 0.05,
    tailPhase: w * 2,
  );
}

/// A snarl: head low, lips back, hackles up, stiff.
DogPose _threat(DogRig rig, double t, double length) {
  final s = rig.spec;
  final w = 2 * math.pi * t / length;
  final shake = 0.012 * math.sin(t * 46);
  return DogPose(
    offset: Vector3(0, -_down(s, 0.03 * s.u), 0.01 * s.u * math.sin(w)),
    pitch: -0.1,
    loin: 0.06,
    neck: -0.45,
    headPitch: 0.42 + shake,
    headRoll: shake,
    jaw: 0.5 + 0.08 * math.sin(t * 30),
    ears: -0.8,
    frontL: DogLeg(x: 0.04 * s.u, z: 0.02 * s.u),
    hindL: DogLeg(z: -0.04 * s.u),
    tailLift: 0.55,
    tailWave: 0.03,
    tailPhase: w * 5,
  );
}

/// A lunging bite.
DogPose _attack(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final back = _bump(k, 0, 0.26, 0.42);
  final lunge = _bump(k, 0.3, 0.46, 0.9);
  final u = s.u * _legK(s).clamp(0.5, 1.2);
  return DogPose(
    offset: Vector3(
      0,
      -0.06 * u * back - 0.02 * u * lunge,
      -0.08 * u * back + 0.2 * u * lunge,
    ),
    pitch: -0.08 * back + 0.05 * lunge,
    loin: -0.1 * back + 0.08 * lunge,
    neck: -0.2 * back - 0.1 * lunge,
    headPitch: 0.1 * back + 0.3 * lunge,
    jaw: math.max(0.5 * back, k < 0.5 ? 1.0 * lunge : 0.15 * lunge),
    ears: -0.7,
    tailLift: 0.3,
  );
}

/// A howl: head thrown back, a long call.
DogPose _howl(DogRig rig, double t, double length) {
  final k = t / length;
  final up = _bump(k, 0.05, 0.3, 0.92);
  final cry = _bump(k, 0.28, 0.4, 0.86);
  return DogPose(
    pitch: 0.05 * up,
    chest: 0.08 * up,
    neck: 0.45 * up,
    headPitch: 0.75 * up + 0.02 * math.sin(t * 40) * cry,
    jaw: 0.15 * up + 0.5 * cry,
    ears: -0.6 * up,
    tailLift: -0.1 * up,
  );
}

DogPose _hit(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = _bump(t / length, 0, 0.15, 1);
  return DogPose(
    offset: Vector3(0, -_down(s, 0.04 * s.u) * k, -0.1 * s.u * k),
    pitch: 0.08 * k,
    roll: 0.1 * k,
    chest: 0.1 * k,
    neck: 0.15 * k,
    neckYaw: 0.4 * k,
    headPitch: 0.2 * k,
    headRoll: 0.2 * k,
    jaw: 0.5 * k,
    ears: -0.9 * k,
    tailLift: -0.4 * k,
  );
}

/// Braced low, head down behind its shoulders.
DogPose _guard(DogRig rig, double t, double length) {
  final s = rig.spec;
  // (Its front sunk a little: by as much as there is room under it.)
  final sink =
      (math.asin((_room(s) * 0.12 / s.front.top.z.abs()).clamp(0.0, 1.0)) /
              0.14)
          .clamp(0.0, 1.0);
  final w = 2 * math.pi * t / length;
  final u = s.u * _legK(s).clamp(0.4, 1.2);
  return DogPose(
    offset: Vector3(
      0,
      -_down(s, 0.13 * u) + 0.004 * s.u * math.sin(w),
      -0.03 * u,
    ),
    pitch: -0.1 * sink,
    loin: -0.08 * sink,
    neck: -0.5,
    headPitch: 0.3,
    ears: -0.8,
    frontL: DogLeg(x: 0.04 * s.u, z: 0.06 * u),
    hindL: DogLeg(x: 0.03 * s.u),
    tailLift: -0.5,
  );
}

/// A hop to its left.
DogPose _dodge(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final go = _ramp(k, 0.15, 0.7);
  final air = math.sin(math.pi * _ramp(k, 0.15, 0.7));
  final crouch = _bump(k, 0, 0.15, 0.3) + _bump(k, 0.6, 0.75, 1);
  final u = s.u * _legK(s).clamp(0.4, 1.2);
  final side = 0.5 * s.u;
  final hop = 0.12 * u * air;
  // (The paws leave with the body and land with it.)
  DogLeg leg(double lead) => DogLeg(
    x: side * _ramp(k, 0.15 + lead, 0.7 + lead * 0.5),
    y: hop * 1.2,
    pastern: -0.5 * air,
    toes: -0.4 * air,
  );
  return DogPose(
    offset: Vector3(side * go, hop - _down(s, 0.07 * u) * crouch, 0),
    roll: -0.2 * air,
    neck: -0.15 * crouch,
    headYaw: 0.25 * air,
    ears: -0.6,
    frontL: leg(0),
    frontR: DogLeg(
      x: -side * _ramp(k, 0.15, 0.7),
      y: hop * 1.2,
      pastern: -0.5 * air,
      toes: -0.4 * air,
    ),
    hindL: leg(0.02),
    hindR: DogLeg(
      x: -side * _ramp(k, 0.17, 0.71),
      y: hop * 1.2,
      pastern: -0.5 * air,
      toes: -0.4 * air,
    ),
    tailLift: 0.3 * air,
    tailSway: -0.4 * air,
  );
}

/// Knocked out: staggers and falls on its side.
DogPose _ko(DogRig rig, double t, double length) {
  final k = t / length;
  final jolt = _bump(k, 0, 0.06, 0.2);
  final fall = _ramp(k, 0.15, 0.55);
  final limp = _ramp(k, 0.45, 0.75);
  final s = rig.spec;
  DogLeg leg(double z, double fold) => DogLeg(
    held: true,
    z: z * s.u * limp,
    y: fold * s.u * limp,
    pastern: -0.35 * limp,
    toes: -0.3 * limp,
  );
  return DogPose(
    offset: Vector3(0.1 * s.u * fall, 0, 0),
    settle: fall * fall * (3 - 2 * fall),
    pitch: 0.05 * jolt,
    roll: (math.pi / 2 - 0.06) * fall,
    loin: -0.08 * limp,
    neck: 0.15 * jolt - 0.25 * limp,
    headPitch: 0.2 * jolt,
    headRoll: -0.25 * limp,
    jaw: 0.4 * jolt + 0.3 * limp,
    tongue: 0.7 * limp,
    lids: _ramp(t / length, 0.55, 0.8),
    ears: -0.6 * fall,
    earFlop: 0.6 * fall,
    frontL: leg(0.1, 0.05),
    frontR: leg(0.03, 0.02),
    hindL: leg(-0.1, 0.06),
    hindR: leg(-0.02, 0.02),
    tailFlat: limp,
  );
}

/// A play bow, then a happy bounce.
/// How far the body can come down from standing before its underside
/// is on the ground.
double _room(DogSpec s) {
  var lo = double.infinity;
  for (var t = -0.9; t <= 0.91; t += 0.1) {
    lo = math.min(lo, s.standHeight + s.trunk.point(t, math.pi).y);
  }
  return math.max(0.0, lo - 0.02 * s.u);
}

/// A crouch of [want] metres, or as deep as the build has room for.
double _down(DogSpec s, double want) => math.min(want, _room(s) * 0.8);

DogPose _victory(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length, w = 2 * math.pi * k;
  final bow = _bump(k, 0.02, 0.2, 0.42);
  final hop = _bump(k, 0.45, 0.62, 0.8);
  final u = s.u * _legK(s).clamp(0.4, 1.2);
  final front = s.front;
  // (The bow: chest down toward the ground, as far as there is room
  // under it for the build.)
  final deep = math.min(
    0.42,
    math.asin((_room(s) * 0.75 / front.top.z.abs()).clamp(0.0, 1.0)),
  );
  return DogPose(
    offset: Vector3(0, 0.05 * u * hop, 0),
    pitch: -deep * bow + 0.2 * hop,
    loin: 0.12 * bow,
    chest: -0.1 * bow * deep / 0.42,
    neck: 0.35 * bow + 0.1 * hop,
    headPitch: 0.15 * bow + 0.1 * hop,
    jaw: 0.5,
    tongue: 0.7,
    ears: 0.3,
    frontL: DogLeg(
      z: front.lower * 0.7 * bow,
      pastern: 0.9 * bow - 0.5 * hop,
      y: 0.14 * u * hop,
      toes: -0.4 * hop,
    ),
    hindL: DogLeg(y: 0.02 * u * hop * 0),
    tailLift: 0.6,
    tailSway: 0.7 * math.sin(w * 8),
    tailWave: 0.2,
    tailPhase: w * 8,
  );
}

/// Uneasy: low, ears back, glancing about, the tail down.
DogPose _nervous(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final glance =
      0.5 *
      (_ramp(k, 0.1, 0.16) - 2 * _ramp(k, 0.45, 0.5) + _ramp(k, 0.8, 0.86));
  return DogPose(
    offset: Vector3(0, -_down(s, 0.05 * s.u * _legK(s)), 0),
    pitch: -0.03,
    loin: -0.1,
    neck: -0.35,
    neckYaw: 0.5 * glance,
    headPitch: 0.18,
    headYaw: 0.4 * glance,
    ears: -0.7,
    tailLift: -0.75,
    tailSway: 0.1 * math.sin(k * 40),
  );
}

/// Cowering: crouched right down, tail tucked, trembling.
DogPose _scared(DogRig rig, double t, double length) {
  final s = rig.spec;
  // (Its back hunched, the chest sunk: by as much as there is room
  // under it once it has crouched.)
  final arch =
      (math.asin((_room(s) * 0.15 / s.front.top.z.abs()).clamp(0.0, 1.0)) / 0.3)
          .clamp(0.0, 1.0);
  final tremble = 0.012 * math.sin(t * 50);
  final u = s.u * _legK(s).clamp(0.4, 1.2);
  return DogPose(
    offset: Vector3(0, -_down(s, 0.16 * u), -0.05 * u),
    pitch: -0.05 * arch + tremble,
    roll: tremble,
    loin: -0.22 * arch,
    chest: -0.08 * arch,
    neck: -0.5,
    headPitch: 0.2,
    headYaw: 0.25,
    ears: -1.0,
    frontL: DogLeg(z: 0.07 * u, x: 0.02 * s.u),
    hindL: DogLeg(z: 0.06 * u),
    tailLift: -1.1,
    tailCurl: -0.25,
  );
}

/// Annoyed: stiff, a low grumble, the tail flicking.
DogPose _irritated(DogRig rig, double t, double length) {
  final k = t / length, w = 2 * math.pi * k;
  final huff = _bump(k, 0.3, 0.36, 0.5);
  return DogPose(
    neck: -0.15,
    neckYaw: -0.25,
    headPitch: 0.12 + 0.1 * huff,
    headYaw: -0.2,
    jaw: 0.15 * huff,
    ears: -0.5,
    tailLift: 0.1,
    tailSway: 0.35 * math.sin(w * 4).sign * _bump((k * 4) % 1, 0, 0.2, 0.5),
  );
}

/// Poorly: head hanging, back hunched, slow.
DogPose _sick(DogRig rig, double t, double length) {
  final s = rig.spec;
  // (Its back sagging, the front sunk: by as much as there is room
  // under it.)
  final sag =
      (math.asin((_room(s) * 0.3 / s.front.top.z.abs()).clamp(0.0, 1.0)) / 0.28)
          .clamp(0.0, 1.0);
  final w = 2 * math.pi * t / length;
  return DogPose(
    offset: Vector3(0, -_down(s, 0.04 * s.u * _legK(s)), 0),
    loin: -0.16 * sag,
    chest: -0.12 * sag + 0.015 * math.sin(w),
    neck: -0.75 + 0.03 * math.sin(w),
    headPitch: 0.12,
    headRoll: 0.08,
    lids: 0.45,
    ears: -0.55,
    earFlop: 0.2,
    tailLift: -0.8,
  );
}

final dogMoves = <DogMove>[
  DogMove('idle', 'Idle, standing (loop)', (s) => 4.0, _idle, group: 'field'),
  DogMove(
    'battleIdle',
    'Battle idle, braced (loop)',
    (s) => 1.6 * _pace(s),
    _battleIdle,
  ),
  DogMove(
    'walk',
    'Walk (loop)',
    dogWalk.seconds,
    (rig, t, l) => _walk(rig, t, l),
    group: 'field',
  ),
  DogMove('trot', 'Trot (loop)', dogTrot.seconds, _trot, group: 'field'),
  DogMove('run', 'Run, a gallop (loop)', dogRun.seconds, _run, group: 'field'),
  DogMove(
    'creep',
    'Creep, stalking low (loop)',
    dogCreep.seconds,
    (rig, t, l) => _walk(rig, t, l, g: dogCreep),
    group: 'field',
  ),
  DogMove(
    'sniff',
    'Sniff the ground (loop)',
    (s) => 3.2,
    _sniff,
    group: 'field',
  ),
  DogMove('sit', 'Sit (loop)', (s) => 4.0, _sit, group: 'field'),
  DogMove(
    'lie',
    'Lie down, head up (loop)',
    (s) => 4.0,
    (rig, t, l) => _lie(rig, t, l),
    group: 'field',
  ),
  DogMove(
    'rest',
    'Rest, lying on one hip (loop)',
    (s) => 4.0,
    (rig, t, l) => _lie(rig, t, l, side: 1, head: 0.35),
    group: 'field',
  ),
  DogMove(
    'sleep',
    'Sleep, head on its paws (loop)',
    (s) => 5.0,
    (rig, t, l) => _lie(rig, t, l, side: 1, head: 1),
    group: 'field',
  ),
  DogMove(
    'bark',
    'Bark (loop)',
    (s) => 1.5,
    _bark,
    group: 'field',
    events: const [
      (0.18, 'bark', 'mouth'),
      (0.46, 'bark', 'mouth'),
      (0.74, 'bark', 'mouth'),
    ],
  ),
  DogMove(
    'happy',
    'Happy, tail wagging (loop)',
    (s) => 2.0,
    _wag,
    group: 'field',
  ),
  DogMove(
    'scratch',
    'Scratch behind its ear (loop)',
    (s) => 3.0,
    _scratch,
    group: 'field',
  ),
  DogMove('beg', 'Beg, sat up (loop)', (s) => 3.6, _beg, group: 'field'),
  DogMove('nervous', 'Nervous (loop)', (s) => 2.4, _nervous, group: 'field'),
  DogMove(
    'scared',
    'Scared, cowering (loop)',
    (s) => 1.6,
    _scared,
    group: 'field',
  ),
  DogMove(
    'irritated',
    'Irritated (loop)',
    (s) => 2.0,
    _irritated,
    group: 'field',
  ),
  DogMove('threat', 'Snarl (loop)', (s) => 1.6, _threat),
  DogMove(
    'sick',
    'Sick, head hanging (loop)',
    (s) => 3.2,
    _sick,
    group: 'field',
  ),
  DogMove(
    'attack',
    'Bite (once)',
    (s) => 0.8 * _pace(s),
    _attack,
    loop: false,
    events: const [(0.46, 'hit', 'mouth')],
  ),
  DogMove(
    'castMagic',
    'Howl (once)',
    (s) => 1.8 * _pace(s),
    _howl,
    loop: false,
    events: const [(0.4, 'cast', 'mouth')],
  ),
  DogMove('hit', 'Hit (once)', (s) => 0.6 * _pace(s), _hit, loop: false),
  DogMove('guard', 'Guard, braced low (loop)', (s) => 1.6, _guard),
  DogMove(
    'dodge',
    'Dodge, a hop aside (once)',
    (s) => 0.6 * _pace(s),
    _dodge,
    loop: false,
  ),
  DogMove(
    'ko',
    'Knocked out, falls on its side (once)',
    (s) => 1.6,
    _ko,
    loop: false,
  ),
  DogMove(
    'victory',
    'Victory, a play bow and a bounce (loop)',
    (s) => 2.2 * _pace(s),
    _victory,
  ),
];

DogMove? dogMove(String id) {
  for (final m in dogMoves) {
    if (m.id == id) return m;
  }
  return null;
}

/// The gait a move steps by (null: it does not travel).
DogGait? dogGait(String id) => switch (id) {
  'walk' => dogWalk,
  'trot' => dogTrot,
  'run' => dogRun,
  'creep' => dogCreep,
  _ => null,
};

/// How far a move carries the dog: (speed along +Z in m/s for the
/// stepping moves, the speed that keeps its ground paws still; else the
/// root's offset [x, z] at its end).
(double?, List<double>?) dogRoot(DogSpec s, String id) {
  final g = s.cat ? catGait(id) : dogGait(id);
  if (g != null) return (g.speed(s), null);
  return switch (id) {
    'dodge' => (null, [0.5 * s.u, 0]),
    'pounce' => (null, [0, catPounce * s.u]),
    _ => (null, null),
  };
}
