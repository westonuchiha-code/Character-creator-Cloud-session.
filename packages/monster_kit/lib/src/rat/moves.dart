/// The rat's moves: made from its rig, not keyed by hand, so each one
/// fits every build, leg and size. The field moves come from the body
/// language chart in the owner's photos (neutral, relaxed, nervous,
/// happy, startled, shut down, irritated, aggressive, sick, alert,
/// cautious, investigating); the battle moves match the bat's and the
/// spider's. A rat always stands on the ground: its lowest point is set
/// on it every frame, raised by a move's [RatMove.lift] while it hops.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'rig.dart';
import 'spec.dart';

/// A move: [pose] at any time from 0 to its [duration] (seconds, by the
/// rat: a big one moves slower).
class RatMove {
  const RatMove(
    this.id,
    this.label,
    this.duration,
    this.pose, {
    this.loop = true,
    this.group = 'battle',
    this.events = const [],
    this.lift,
    this.stand,
  });
  final String id, label;
  final double Function(RatSpec s) duration;
  final bool loop;

  /// 'field' (getting about, moods) or 'battle'.
  final String group;

  /// Cues for a game: (share of the move's time, what, where: an attach
  /// point).
  final List<(double, String, String)> events;
  final RatPose Function(RatRig rig, double t, double duration) pose;

  /// How high off the ground its lowest point is at a share of the move
  /// (metres; null: always on it).
  final double Function(RatSpec s, double share)? lift;

  /// Which paws are planted at a share of the move: they stay on their
  /// spots while the body moves over them ([pose]'s offset is then from
  /// where the battle idle stands). Null: the legs only turn, and the
  /// body is set on the ground.
  final RatFooting Function(RatSpec s, double share)? stand;
}

/// How firmly each paw is planted (0 free .. 1 on its spot), and how far
/// ahead of the battle idle's spots they stand now (metres).
class RatFooting {
  const RatFooting({
    this.handL = 1,
    this.handR = 1,
    this.footL = 1,
    this.footR = 1,
    this.along = 0,
  });
  final double handL, handR, footL, footR, along;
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

/// A rat's pace: a big one steps slower.
double _pace(RatSpec s) => math.pow(s.u / 0.25, 0.25).toDouble();

/// A step cycle's leg (its phase: forward while cos > 0).
RatLegPose _frontStep(double ph, {double amp = 0.32, double lift = 0.9}) {
  final up = math.max(0.0, math.cos(ph));
  return RatLegPose(swing: amp * math.sin(ph), bend: lift * up, foot: 0.4 * up);
}

RatLegPose _hindStep(double ph, {double amp = 0.35, double lift = 0.6}) {
  final up = math.max(0.0, math.cos(ph));
  return RatLegPose(
    swing: amp * math.sin(ph),
    bend: lift * up,
    foot: -0.3 * up,
  );
}

/// Hind legs kept under the hips as the body rears up [pitch] radians,
/// crouched [crouch].
RatLegPose _hindRear(double pitch, [double crouch = 0.45]) =>
    RatLegPose(swing: -pitch * 0.85, bend: crouch, foot: pitch * 0.5);

/// Front paws held up to the chest.
const _pawsUp = RatLegPose(swing: 1.0, bend: 1.7, foot: 0.3);

/// Neutral: standing, sniffing the air, an ear twitch, the tail easy.
RatPose _idle(RatRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  final sniff = _bump(t / length, 0.3, 0.4, 0.55);
  final twitch = _bump(t / length, 0.7, 0.74, 0.8);
  final look = math.sin(w) * 0.25;
  return RatPose(
    pitch: 0.02 * math.sin(w * 2),
    spine: 0.04 * math.sin(w),
    headPitch: 0.12 * sniff + 0.03 * math.sin(t * 40) * sniff,
    headYaw: look,
    ears: 0.1 - 0.5 * twitch,
    earsRight: 0.1,
    frontL: RatLegPose(bend: 0.05 * math.sin(w)),
    tailSway: 0.15 * math.sin(w),
    tailWave: 0.06,
    tailPhase: w,
  );
}

/// Alert: head up, ears forward, weight shifting, ready.
RatPose _battleIdle(RatRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return RatPose(
    pitch: 0.08,
    spine: 0.12 + 0.03 * math.sin(w * 2),
    headPitch: 0.25 + 0.04 * math.sin(w * 2),
    headYaw: 0.1 * math.sin(w),
    ears: 0.5,
    frontL: RatLegPose(bend: 0.15 + 0.08 * math.sin(w * 2), spread: 0.08),
    hindL: RatLegPose(bend: 0.25 + 0.1 * math.sin(w * 2), spread: 0.05),
    tailLift: 0.1,
    tailWave: 0.12,
    tailPhase: w * 2,
  );
}

RatPose _walk(
  RatRig rig,
  double t,
  double length, {
  double crouch = 0,
  double amp = 1,
}) {
  final w = 2 * math.pi * t / length;
  final low = RatLegPose(bend: 0.6 * crouch);
  return RatPose(
    pitch: 0.025 * math.sin(w * 2) - 0.05 * crouch,
    roll: 0.035 * math.sin(w),
    yaw: 0.04 * math.sin(w),
    spine: -0.12 * crouch,
    headPitch: -0.05 * math.sin(w * 2) - 0.12 * crouch,
    headYaw: -0.06 * math.sin(w),
    ears: 0.15 + 0.3 * crouch,
    frontL: _frontStep(w, amp: 0.32 * amp) + low,
    frontR: _frontStep(w + math.pi, amp: 0.32 * amp) + low,
    hindL: _hindStep(w + math.pi, amp: 0.35 * amp) + low,
    hindR: _hindStep(w, amp: 0.35 * amp) + low,
    tailLift: 0.05 - 0.05 * crouch,
    tailWave: 0.15,
    tailPhase: w,
  );
}

/// A gallop (bounding: front pair, then hind pair); a kangaroo-legged
/// rat hops on its hind legs instead.
RatPose _run(RatRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  if (rig.spec.legs == 'kangaroo') {
    final air = math.max(0.0, math.sin(w));
    return RatPose(
      pitch: 0.5 + 0.1 * math.sin(w),
      spine: 0.1,
      headPitch: -0.45,
      ears: -0.2,
      frontL: _pawsUp,
      hindL:
          _hindRear(0.5, 0.6 - 0.55 * air) +
          RatLegPose(swing: 0.35 * math.cos(w), foot: -0.4 * air),
      tailLift: 0.35 - 0.15 * math.sin(w),
      tailWave: 0.1,
      tailPhase: w,
    );
  }
  final f = math.sin(w), h = math.sin(w + math.pi * 0.9);
  RatLegPose front(double ph) => RatLegPose(
    swing: 0.6 * math.sin(ph),
    bend: 1.0 * math.max(0.0, math.cos(ph)),
    foot: 0.4 * math.max(0.0, math.cos(ph)),
  );
  RatLegPose hind(double ph) => RatLegPose(
    swing: 0.65 * math.sin(ph),
    bend: 0.8 * math.max(0.0, math.cos(ph)),
    foot: -0.4 * math.max(0.0, math.cos(ph)),
  );
  return RatPose(
    pitch: 0.08 * f,
    spine: 0.2 * h,
    headPitch: -0.1 - 0.1 * f,
    ears: -0.4,
    frontL: front(w),
    frontR: front(w + 0.3),
    hindL: hind(w + math.pi * 0.9),
    hindR: hind(w + math.pi * 0.9 + 0.3),
    tailLift: 0.15,
    tailWave: 0.1,
    tailPhase: w,
  );
}

double _runLift(RatSpec s, double k) {
  final w = 2 * math.pi * k;
  final kangaroo = s.legs == 'kangaroo';
  return (kangaroo ? 0.22 : 0.05) * s.u * math.max(0.0, math.sin(w));
}

/// Investigating: rears up on the hind legs, sniffing, looking about.
RatPose _sniff(RatRig rig, double t, double length) {
  final k = t / length;
  final up = _bump(k, 0.05, 0.3, 0.92);
  final pitch = 0.95 * up;
  final w = 2 * math.pi * k;
  return RatPose(
    pitch: pitch,
    spine: 0.15 * up,
    headPitch: -0.75 * up + 0.15 * up + 0.04 * math.sin(t * 45) * up,
    headYaw: 0.4 * math.sin(w * 2) * up,
    ears: 0.4 * up,
    frontL: const RatLegPose().lerp(_pawsUp, up),
    hindL: _hindRear(pitch),
    tailLift: 0,
  );
}

/// Relaxed: lying down, legs folded, breathing slow, the tail curled.
RatPose _rest(RatRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return RatPose(
    pitch: -0.04 + 0.01 * math.sin(w * 2),
    spine: -0.08,
    headPitch: -0.15 + 0.05 * math.sin(w),
    headYaw: 0.15,
    ears: -0.15,
    frontL: const RatLegPose(swing: 0.25, bend: 1.7, spread: 0.12),
    // (Long kangaroo feet lie flat along the ground, not folded up.)
    hindL: rig.spec.legs == 'kangaroo'
        ? const RatLegPose(swing: 0.35, bend: 0.75, foot: 0.0, spread: 0.2)
        : const RatLegPose(swing: 0.9, bend: 1.6, foot: -0.1, spread: 0.2),
    tailSway: 0.7,
    tailWave: 0.15,
    tailPhase: w,
  );
}

/// Happy: relaxed, ears soft, a gentle sway, teeth grinding (bruxing).
RatPose _happy(RatRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return RatPose(
    roll: 0.03 * math.sin(w * 2),
    spine: -0.03,
    headPitch: -0.05 + 0.03 * math.sin(w * 2),
    jaw: 0.08 * math.sin(t * 38).abs(),
    ears: -0.2 + 0.05 * math.sin(w * 4),
    frontL: RatLegPose(bend: 0.15 + 0.05 * math.sin(w * 2)),
    hindL: const RatLegPose(bend: 0.2),
    tailSway: 0.3 * math.sin(w),
    tailWave: 0.1,
    tailPhase: w * 2,
  );
}

/// Nervous: hunched low, ears back, glancing about.
RatPose _nervous(RatRig rig, double t, double length) {
  final k = t / length;
  // (Quick glances: held, then snapped to the other side.)
  final glance =
      0.5 *
      (_ramp(k, 0.1, 0.16) - 2 * _ramp(k, 0.45, 0.5) + _ramp(k, 0.8, 0.86));
  return RatPose(
    pitch: -0.05,
    spine: -0.22,
    headPitch: -0.15,
    headYaw: glance,
    ears: -0.6,
    frontL: const RatLegPose(bend: 0.45, swing: -0.05),
    hindL: const RatLegPose(bend: 0.6, swing: 0.1),
    tailSway: 0.35,
    tailWave: 0.05,
    tailPhase: 2 * math.pi * k * 3,
  );
}

/// Startled: frozen upright, ears back, trembling.
RatPose _scared(RatRig rig, double t, double length) {
  final k = t / length;
  final w = 2 * math.pi * k;
  final tremble = 0.02 * math.sin(t * 55);
  return RatPose(
    pitch: 0.7 + 0.02 * math.sin(w),
    spine: 0.1,
    roll: tremble,
    headPitch: -0.35 + tremble,
    headYaw: 0.15 * math.sin(w),
    ears: -0.85,
    frontL: _pawsUp.lerp(const RatLegPose(swing: 0.5, bend: 1.3), 0.4),
    hindL: _hindRear(0.7, 0.55),
    tailSway: 0.2,
  );
}

/// Irritated: head low, ears back, the tail lashing, a foot stamped.
RatPose _irritated(RatRig rig, double t, double length) {
  final k = t / length;
  final w = 2 * math.pi * k;
  final stamp = _bump(k, 0.3, 0.38, 0.46);
  return RatPose(
    pitch: -0.04,
    spine: -0.1,
    headPitch: -0.1,
    headYaw: 0.1 * math.sin(w),
    ears: -0.5,
    frontL: const RatLegPose(bend: 0.2),
    hindL: RatLegPose(bend: 0.25 + 0.8 * stamp, swing: 0.15 * stamp),
    hindR: const RatLegPose(bend: 0.25),
    tailLift: 0.12,
    tailWave: 0.45,
    tailPhase: w * 4,
  );
}

/// Aggressive: side-on, the back arched high, hind legs straight, teeth
/// bared and chattering, swaying at its foe.
RatPose _threat(RatRig rig, double t, double length) {
  final s = rig.spec;
  final w = 2 * math.pi * t / length;
  return RatPose(
    offset: Vector3(0.04 * s.u * math.sin(w), 0, 0),
    yaw: 0.65,
    pitch: -0.12,
    roll: -0.05 * math.sin(w),
    spine: -0.3,
    headPitch: 0.15,
    headYaw: -0.55,
    jaw: 0.35 + 0.15 * math.sin(t * 30).abs(),
    ears: -0.8,
    frontL: const RatLegPose(bend: 0.15, spread: 0.12),
    hindL: const RatLegPose(swing: -0.15, bend: -0.25, spread: 0.1),
    tailLift: 0.15,
    tailWave: 0.3,
    tailPhase: w * 3,
  );
}

/// Sick: hunched and puffed, head down, slow and listless.
RatPose _sick(RatRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return RatPose(
    pitch: -0.06,
    spine: -0.3 + 0.03 * math.sin(w),
    headPitch: -0.45 + 0.03 * math.sin(w),
    headRoll: 0.08,
    ears: -0.45,
    frontL: const RatLegPose(bend: 0.5, swing: -0.15),
    hindL: const RatLegPose(bend: 0.75, swing: 0.25),
    tailSway: 0.55,
    tailWave: 0.03,
    tailPhase: w,
  );
}

RatPose _attack(RatRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final back = _bump(k, 0, 0.3, 0.45);
  final lunge = _bump(k, 0.3, 0.45, 0.88);
  final open = math.max(back * 0.7, k < 0.47 ? lunge : 0.0);
  return RatPose(
    offset: Vector3(0, 0, -0.06 * s.u * back + 0.22 * s.u * lunge),
    pitch: 0.1 * back - 0.08 * lunge,
    spine: 0.25 * back - 0.1 * lunge,
    headPitch: 0.35 * back - 0.25 * lunge,
    jaw: open,
    ears: -0.5 * back + 0.3 * lunge,
    frontL: RatLegPose(swing: 0.6 * lunge, bend: 0.6 * lunge + 0.3 * back),
    hindL: RatLegPose(swing: -0.4 * lunge + 0.2 * back, bend: 0.5 * back),
    tailLift: 0.2 * lunge,
  );
}

/// Squeal: rears up, a piercing shriek.
RatPose _squeal(RatRig rig, double t, double length) {
  final k = t / length;
  final rear = _bump(k, 0, 0.35, 0.9);
  final cry = _bump(k, 0.4, 0.5, 0.8);
  final shake = cry * 0.05 * math.sin(t * 70);
  final pitch = 0.6 * rear;
  return RatPose(
    pitch: pitch,
    spine: 0.1 * rear,
    headPitch: -0.4 * rear + 0.45 * cry + shake,
    headRoll: shake,
    jaw: math.max(0.2 * rear, 1.1 * cry),
    ears: -0.3 * rear + 0.9 * cry,
    frontL: const RatLegPose().lerp(
      const RatLegPose(swing: 0.9, bend: 1.0, spread: 0.2),
      rear,
    ),
    hindL: _hindRear(pitch),
    tailLift: 0.3 * cry,
  );
}

RatPose _hit(RatRig rig, double t, double length) {
  final s = rig.spec;
  final k = _bump(t / length, 0, 0.15, 1);
  return RatPose(
    offset: Vector3(0, 0, -0.15 * s.u * k),
    pitch: 0.3 * k,
    roll: 0.12 * k,
    spine: 0.2 * k,
    headPitch: 0.4 * k,
    headYaw: 0.25 * k,
    jaw: 0.5 * k,
    ears: -0.8 * k,
    frontL: RatLegPose(swing: 0.5 * k, bend: 0.6 * k),
    hindL: _hindRear(0.3 * k, 0.3 * k),
    tailLift: -0.0,
    tailSway: 0.3 * k,
  );
}

/// Shut down: curled up tight, head tucked, the tail wrapped round.
RatPose _guard(RatRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return RatPose(
    pitch: -0.08,
    spine: -0.4 + 0.02 * math.sin(w),
    headPitch: -0.7,
    ears: -0.75,
    frontL: const RatLegPose(swing: 0.35, bend: 1.2),
    hindL: const RatLegPose(swing: 0.4, bend: 0.9, foot: 0.2),
    tailSway: 0.9,
    tailWave: 0.08,
    tailPhase: 1,
  );
}

/// A hop to its left.
RatPose _dodge(RatRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final go = _ramp(k, 0.1, 0.75);
  final tuck = _bump(k, 0.1, 0.4, 0.8);
  return RatPose(
    offset: Vector3(0.55 * s.u * go, 0, 0),
    roll: -0.35 * tuck,
    yaw: 0.25 * tuck,
    spine: -0.1 * tuck,
    headYaw: 0.2 * tuck,
    ears: -0.6 * tuck,
    frontL: RatLegPose(swing: 0.4 * tuck, bend: 1.0 * tuck),
    hindL: RatLegPose(swing: -0.3 * tuck, bend: 0.4 * tuck),
    tailSway: -0.4 * tuck,
  );
}

double _dodgeLift(RatSpec s, double k) =>
    0.14 * s.u * math.sin(math.pi * _ramp(k, 0.1, 0.75));

RatPose _ko(RatRig rig, double t, double length) {
  final k = t / length;
  final jolt = _bump(k, 0, 0.06, 0.2);
  final fall = _ramp(k, 0.15, 0.55);
  final limp = _ramp(k, 0.45, 0.7);
  return RatPose(
    pitch: 0.3 * jolt,
    roll: math.pi / 2 * fall,
    spine: 0.1 * jolt - 0.15 * limp,
    headPitch: 0.3 * jolt - 0.3 * limp,
    headRoll: 0.2 * limp,
    jaw: 0.5 * jolt + 0.3 * limp,
    ears: -0.7 * fall,
    frontL: RatLegPose(swing: 0.3 * limp, bend: 0.3 * limp, spread: 0.3 * fall),
    frontR: RatLegPose(swing: 0.5 * limp, bend: 0.5 * limp),
    hindL: RatLegPose(swing: -0.2 * limp, bend: 0.3 * limp, spread: 0.3 * fall),
    hindR: RatLegPose(swing: 0.3 * limp, bend: 0.6 * limp),
    tailSway: 0.4 * limp,
  );
}

/// Victory: up on its hind legs, two happy hops, paws waving.
RatPose _victory(RatRig rig, double t, double length) {
  final k = t / length;
  final up = _bump(k, 0, 0.18, 1);
  final w = 2 * math.pi * k;
  final pitch = 0.85 * up;
  final wave = 0.4 * math.sin(w * 4) * up;
  return RatPose(
    pitch: pitch,
    spine: 0.15 * up,
    headPitch: -0.5 * up + 0.2 * up,
    jaw: 0.4 * up,
    ears: 0.5 * up,
    frontL:
        const RatLegPose().lerp(_pawsUp, up) +
        RatLegPose(swing: wave, spread: 0.3 * up),
    frontR:
        const RatLegPose().lerp(_pawsUp, up) +
        RatLegPose(swing: -wave, spread: 0.3 * up),
    hindL: _hindRear(pitch, 0.45 + 0.2 * math.cos(w * 2) * up),
    tailLift: 0.3 * up,
    tailWave: 0.15 * up,
    tailPhase: w * 2,
  );
}

double _victoryLift(RatSpec s, double k) {
  if (k < 0.2 || k > 0.9) return 0;
  final h = math.sin(math.pi * 2 * (k - 0.2) / 0.7);
  return 0.08 * s.u * h.abs();
}

/// How a key pose is come into: eased both ends, steadily (through the
/// air), speeding up (a strike),
/// or slowing down (a landing, a settle).
enum _Go { smooth, fly, strike, settle }

/// The battle idle's first pose with [keys] added over it: (share, what is
/// added, how it gets there). It starts and ends on that pose itself.
RatPose _keyed(RatRig rig, double k, List<(double, RatPose, _Go)> keys) {
  final base = _battleIdle(rig, 0, 1);
  if (k <= 0 || k >= 1) return base;
  var from = (0.0, RatPose());
  for (final (at, add, how) in keys) {
    if (k < at) {
      final x = (k - from.$1) / (at - from.$1);
      final e = switch (how) {
        _Go.smooth => _ease(x),
        _Go.fly => x,
        _Go.strike => x * x,
        _Go.settle => 1 - (1 - x) * (1 - x),
      };
      return base + from.$2.lerp(add, e);
    }
    from = (at, add);
  }
  final x = _ease((k - from.$1) / (1 - from.$1));
  return base + from.$2.lerp(RatPose(), x);
}

/// How far a pounce leaps.
double _leap(RatSpec s) => (s.legs == 'kangaroo' ? 1.15 : 0.9) * s.u;

/// Heavy: rears back on its haunches, wriggling to aim, then leaps on its foe
/// with both front paws and its teeth, holds it down and springs back.
RatPose _pounce(RatRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final u = s.u, h = s.standHeight, far = _leap(s);
  final aim = _bump(k, 0.2, 0.28, 0.42);
  final wriggle = aim * math.sin(2 * math.pi * (k - 0.2) / 0.075);
  final p = _keyed(rig, k, [
    (
      0.1,
      RatPose(
        offset: Vector3(0, -0.18 * h, -0.1 * h),
        spine: -0.14,
        headPitch: -0.1,
        ears: -0.6,
      ),
      _Go.smooth,
    ),
    (
      0.25,
      RatPose(
        offset: Vector3(0, -0.02 * h, -0.3 * h),
        pitch: 0.82,
        spine: 0.05,
        headPitch: -0.95,
        jaw: 0.35,
        ears: -1.0,
        frontL: const RatLegPose(swing: 1.2, bend: 1.3, foot: 0.5, spread: 0.3),
      ),
      _Go.settle,
    ),
    (
      0.42,
      RatPose(
        offset: Vector3(0, -0.2 * h, -0.42 * h),
        pitch: 0.72,
        spine: -0.12,
        headPitch: -0.8,
        jaw: 0.5,
        ears: -1.1,
        frontL: const RatLegPose(swing: 1.3, bend: 1.5, foot: 0.5, spread: 0.3),
      ),
      _Go.smooth,
    ),
    // Up and off: the haunches drive it, paws reaching.
    (
      0.49,
      RatPose(
        offset: Vector3(0, 0.12 * h, 0.6 * h),
        pitch: 0.34,
        spine: 0.12,
        headPitch: -0.2,
        jaw: 0.5,
        ears: -0.3,
        frontL: const RatLegPose(swing: 0.85, bend: 0.6, foot: 0.3),
        hindL: const RatLegPose(swing: -0.75, bend: -0.45, foot: -0.4),
        tailLift: -0.1,
      ),
      _Go.strike,
    ),
    (
      0.58,
      RatPose(
        offset: Vector3(0, 0, 0.85 * far),
        pitch: -0.05,
        spine: -0.05,
        headPitch: 0.1,
        jaw: 1.1,
        ears: 0.1,
        frontL: const RatLegPose(swing: 1.1, bend: 0.2, foot: 0.2),
        hindL: const RatLegPose(swing: -0.3, bend: 0.5, foot: -0.2),
        tailLift: 0.3,
      ),
      _Go.fly,
    ),
    // Down on it, all its weight on the front.
    (
      0.64,
      RatPose(
        offset: Vector3(0, -0.02 * h, far + 0.06 * u),
        pitch: -0.24,
        spine: -0.22,
        headPitch: -0.2,
        jaw: 0.2,
        ears: -0.6,
        tailLift: 0.5,
      ),
      _Go.strike,
    ),
    (
      0.75,
      RatPose(
        offset: Vector3(0, -0.12 * h, far + 0.08 * u),
        pitch: -0.2,
        spine: -0.26,
        headPitch: -0.26,
        ears: -0.7,
        tailLift: 0.35,
      ),
      _Go.settle,
    ),
    // Springs back.
    (
      0.84,
      RatPose(
        offset: Vector3(0, 0.1 * h, 0.4 * far),
        pitch: 0.16,
        spine: 0.05,
        ears: -0.3,
        frontL: const RatLegPose(swing: 0.35, bend: 0.5),
        hindL: const RatLegPose(swing: 0.25, bend: 0.4),
        tailLift: 0.1,
      ),
      _Go.smooth,
    ),
    (
      0.91,
      RatPose(offset: Vector3(0, -0.2 * h, -0.05 * u), spine: -0.1),
      _Go.settle,
    ),
  ]);
  return p +
      RatPose(
        offset: Vector3(0.05 * u * wriggle, 0, 0),
        roll: 0.1 * wriggle,
        yaw: 0.14 * wriggle,
        spineYaw: -0.12 * wriggle,
        tailSway: 0.35 * wriggle,
      );
}

double _pounceLift(RatSpec s, double k) {
  final high = (s.legs == 'kangaroo' ? 0.42 : 0.24) * s.u;
  if (k > 0.49 && k < 0.635) {
    return high * math.sin(math.pi * (k - 0.49) / 0.145);
  }
  if (k > 0.78 && k < 0.88) {
    return 0.09 * s.u * math.sin(math.pi * (k - 0.78) / 0.1);
  }
  return 0;
}

RatFooting _pounceStand(RatSpec s, double k) {
  final far = _leap(s);
  final front =
      1 -
      _ramp(k, 0.09, 0.15) +
      _ramp(k, 0.61, 0.64) -
      _ramp(k, 0.755, 0.78) +
      _ramp(k, 0.87, 0.895);
  final hind =
      1 -
      _ramp(k, 0.47, 0.505) +
      _ramp(k, 0.63, 0.66) -
      _ramp(k, 0.76, 0.785) +
      _ramp(k, 0.87, 0.89);
  return RatFooting(
    handL: front,
    handR: front,
    footL: hind,
    footR: hind,
    along: k > 0.55 && k < 0.82 ? far : 0,
  );
}

/// Quick: half up on its haunches, one paw rakes across, then the other,
/// the whole back turning into each.
RatPose _scratch(RatRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final u = s.u, h = s.standHeight;
  double mix(double a, double b, double t) => a + (b - a) * t;
  // [side] 1: its left paw struck, the right drawn back. Its arms are
  // short: each rake is thrown with the whole body, out past the snout
  // ([reach] 0: both paws drawn back, 1: the blow landed).
  RatPose swipe(double side, double pitch, double z, double reach) {
    const back = RatLegPose(swing: 1.5, bend: 1.2, foot: 0.6, spread: 0.6);
    const out = RatLegPose(swing: 1.0, bend: 0, foot: -0.3, spread: -0.2);
    final paw = RatLegPose(
      swing: mix(1.9, out.swing, reach),
      bend: mix(0.9, out.bend, reach),
      foot: mix(0.4, out.foot, reach),
      spread: mix(0.45, out.spread, reach),
    );
    return RatPose(
      offset: Vector3(0, -0.04 * h, z * u),
      pitch: pitch,
      yaw: mix(0.2, -0.3, reach) * side,
      roll: -0.08 * side,
      spine: 0.1,
      spineYaw: mix(0.25, -0.4, reach) * side,
      headPitch: 0.1 - pitch,
      headYaw: mix(-0.2, 0.55, reach) * side,
      jaw: 0.45,
      ears: -0.9,
      frontL: side > 0 ? paw : back,
      frontR: side > 0 ? back : paw,
      tailLift: 0.05,
      tailSway: -0.4 * side * reach,
    );
  }

  return _keyed(rig, k, [
    (0.22, swipe(-1, 0.72, -0.1, 0), _Go.smooth),
    (0.36, swipe(-1, 0.24, 0.1, 1), _Go.strike),
    (0.41, swipe(-1, 0.22, 0.11, 1), _Go.settle),
    (0.49, swipe(1, 0.5, 0.0, 0), _Go.smooth),
    (0.58, swipe(1, 0.24, 0.1, 1), _Go.strike),
    (0.68, swipe(1, 0.22, 0.11, 1), _Go.settle),
  ]);
}

RatFooting _scratchStand(RatSpec s, double k) {
  final front = 1 - _ramp(k, 0.0, 0.08) + _ramp(k, 0.9, 1);
  return RatFooting(handL: front, handR: front);
}

/// Hits everybody, and poisons: hunkers down with its back up, then
/// shakes like a wet dog, the twist running from its head down its back
/// to its tail, throwing filth all round; it stands braced a moment, and
/// settles.
RatPose _filthShake(RatRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final h = s.standHeight;
  final hard = _ramp(k, 0.28, 0.33) * (1 - _ramp(k, 0.56, 0.68));
  final w = 2 * math.pi * 3.5 * (k - 0.28) / 0.38;
  // (The head leads, the shoulders and hips follow, each against the
  // last.)
  double shake(double late) => hard * math.sin(w - late);
  final hips = 0.5 * shake(2.6), chest = 0.62 * shake(1.1);
  final p = _keyed(rig, k, [
    (
      0.18,
      RatPose(
        offset: Vector3(0, -0.3 * h, -0.22 * h),
        pitch: -0.06,
        spine: -0.46,
        headPitch: -0.35,
        ears: -1.1,
        tailLift: 0.15,
      ),
      _Go.smooth,
    ),
    (
      0.28,
      RatPose(
        offset: Vector3(0, -0.36 * h, -0.28 * h),
        pitch: -0.06,
        spine: -0.52,
        headPitch: -0.4,
        jaw: 0.1,
        ears: -1.2,
        tailLift: 0.2,
      ),
      _Go.smooth,
    ),
    (
      0.34,
      RatPose(
        offset: Vector3(0, -0.32 * h, 0.02 * h),
        spine: -0.06,
        headPitch: 0.1,
        jaw: 0.4,
        ears: -0.5,
        tailLift: 0.15,
      ),
      _Go.strike,
    ),
    (
      0.66,
      RatPose(
        offset: Vector3(0, -0.32 * h, 0.02 * h),
        spine: -0.06,
        headPitch: 0.1,
        jaw: 0.4,
        ears: -0.5,
        tailLift: 0.15,
      ),
      _Go.smooth,
    ),
    // Braced, head low, glaring over what it threw.
    (
      0.72,
      RatPose(
        offset: Vector3(0, -0.32 * h, 0.08 * h),
        pitch: -0.05,
        spine: -0.2,
        headPitch: -0.12,
        jaw: 0.7,
        ears: -1.0,
        tailLift: 0.3,
      ),
      _Go.settle,
    ),
    (
      0.82,
      RatPose(
        offset: Vector3(0, -0.34 * h, 0.08 * h),
        pitch: -0.05,
        spine: -0.22,
        headPitch: -0.12,
        jaw: 0.6,
        ears: -1.0,
        tailLift: 0.26,
      ),
      _Go.smooth,
    ),
  ]);
  return p +
      RatPose(
        offset: Vector3(0.3 * h * shake(2.6), 0, 0),
        roll: hips,
        yaw: -0.2 * shake(2.6),
        spineRoll: chest - hips,
        spineYaw: 0.42 * shake(1.1),
        headYaw: 0.4 * shake(0),
        headRoll: 1.25 * shake(0) - chest,
        ears: 0.6 * shake(-0.8),
        earsRight: -0.6 * shake(-0.8),
        tailSway: 0.75 * shake(3.4),
      );
}

RatFooting _filthStand(RatSpec s, double k) => const RatFooting();

/// Calls for help: sits right up on its haunches, chitters over one
/// shoulder, then the other.
RatPose _callPack(RatRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final u = s.u, h = s.standHeight;
  RatPose up(double side, double head, double jaw) => RatPose(
    offset: Vector3(0, 0.12 * h, -0.06 * u),
    pitch: 0.92,
    yaw: 0.12 * side,
    spine: 0.12,
    spineYaw: 0.3 * side,
    headPitch: -1.3 + head,
    headYaw: 0.65 * side,
    jaw: jaw,
    ears: 0.2,
    frontL: _pawsUp + const RatLegPose(swing: 0.1, spread: 0.1),
    tailSway: 0.4 * side,
  );
  final p = _keyed(rig, k, [
    (
      0.12,
      RatPose(
        offset: Vector3(0, -0.2 * h, -0.04 * u),
        spine: -0.16,
        headPitch: -0.2,
        ears: -0.3,
      ),
      _Go.smooth,
    ),
    (0.3, up(1, -0.1, 0.1), _Go.settle),
    (0.36, up(1, 0.35, 1.0), _Go.strike),
    (0.5, up(1, 0.3, 0.8), _Go.smooth),
    (0.6, up(-1, -0.1, 0.1), _Go.smooth),
    (0.66, up(-1, 0.35, 1.0), _Go.strike),
    (0.8, up(-1, 0.3, 0.8), _Go.smooth),
  ]);
  // (Three quick squeaks in each call.)
  final call = _bump(k, 0.34, 0.37, 0.52) + _bump(k, 0.64, 0.67, 0.82);
  final squeak = call * math.sin(2 * math.pi * (k - 0.34) / 0.05);
  return p +
      RatPose(
        spine: 0.03 * squeak,
        headPitch: 0.06 * squeak,
        jaw: 0.3 * squeak,
        ears: 0.15 * squeak,
      );
}

RatFooting _callStand(RatSpec s, double k) {
  final front = 1 - _ramp(k, 0.1, 0.17) + _ramp(k, 0.93, 1);
  return RatFooting(handL: front, handR: front);
}

/// The rat's own moves. Every other move it has, every four-legged monster
/// has too (a dog, a cat), so a battle that runs one runs them all: a move
/// added to [ratMoves] is asked of them as well, unless it is named here.
const ratOwnMoves = {'pounce', 'scratch', 'filthShake', 'callPack'};

final ratMoves = <RatMove>[
  RatMove('idle', 'Idle, sniffing (loop)', (s) => 4.0, _idle, group: 'field'),
  RatMove(
    'battleIdle',
    'Battle idle, alert (loop)',
    (s) => 1.6 * _pace(s),
    _battleIdle,
  ),
  RatMove(
    'walk',
    'Walk (loop)',
    (s) => 0.9 * _pace(s),
    (rig, t, l) => _walk(rig, t, l),
    group: 'field',
  ),
  RatMove(
    'run',
    'Run (loop)',
    (s) => (s.legs == 'kangaroo' ? 0.55 : 0.4) * _pace(s),
    _run,
    group: 'field',
    lift: _runLift,
  ),
  RatMove(
    'creep',
    'Creep, cautious (loop)',
    (s) => 1.6 * _pace(s),
    (rig, t, l) => _walk(rig, t, l, crouch: 1, amp: 0.7),
    group: 'field',
  ),
  RatMove(
    'sniff',
    'Investigate, rearing up (loop)',
    (s) => 3.2,
    _sniff,
    group: 'field',
  ),
  RatMove(
    'rest',
    'Relaxed, lying down (loop)',
    (s) => 3.6,
    _rest,
    group: 'field',
  ),
  RatMove('happy', 'Happy, bruxing (loop)', (s) => 2.4, _happy, group: 'field'),
  RatMove('nervous', 'Nervous (loop)', (s) => 2.4, _nervous, group: 'field'),
  RatMove(
    'scared',
    'Startled, frozen (loop)',
    (s) => 1.6,
    _scared,
    group: 'field',
  ),
  RatMove(
    'irritated',
    'Irritated, tail lashing (loop)',
    (s) => 1.6,
    _irritated,
    group: 'field',
  ),
  RatMove('threat', 'Aggressive, arched back (loop)', (s) => 1.4, _threat),
  RatMove('sick', 'Sick, hunched (loop)', (s) => 3.2, _sick, group: 'field'),
  RatMove(
    'attack',
    'Bite (once)',
    (s) => 0.9 * _pace(s),
    _attack,
    loop: false,
    events: const [(0.45, 'hit', 'mouth')],
  ),
  RatMove(
    'castMagic',
    'Squeal, a shriek (once)',
    (s) => 1.4 * _pace(s),
    _squeal,
    loop: false,
    events: const [(0.45, 'cast', 'mouth')],
  ),
  RatMove(
    'pounce',
    'Pounce, a heavy leap (once)',
    (s) => 1.9 * _pace(s),
    _pounce,
    loop: false,
    events: const [(0.64, 'hit', 'mouth')],
    lift: _pounceLift,
    stand: _pounceStand,
  ),
  RatMove(
    'scratch',
    'Scratch, two quick rakes (once)',
    (s) => 0.85 * _pace(s),
    _scratch,
    loop: false,
    events: const [(0.36, 'hit', 'hand_R'), (0.58, 'hit', 'hand_L')],
    stand: _scratchStand,
  ),
  RatMove(
    'filthShake',
    'Filthy shake, poisons everybody (once)',
    (s) => 1.95 * _pace(s),
    _filthShake,
    loop: false,
    events: const [(0.38, 'cast', 'core'), (0.38, 'poison', 'core')],
    stand: _filthStand,
  ),
  RatMove(
    'callPack',
    'Calls for help, sitting up (once)',
    (s) => 2.2 * _pace(s),
    _callPack,
    loop: false,
    events: const [(0.36, 'call', 'mouth')],
    stand: _callStand,
  ),
  RatMove('hit', 'Hit (once)', (s) => 0.7 * _pace(s), _hit, loop: false),
  RatMove('guard', 'Guard, curled up (loop)', (s) => 1.6, _guard),
  RatMove(
    'dodge',
    'Dodge, a hop aside (once)',
    (s) => 0.7 * _pace(s),
    _dodge,
    loop: false,
    lift: _dodgeLift,
  ),
  RatMove('ko', 'Knocked out, keels over (once)', (s) => 1.8, _ko, loop: false),
  RatMove(
    'victory',
    'Victory, hops on its hind legs (loop)',
    (s) => 2.0 * _pace(s),
    _victory,
    lift: _victoryLift,
  ),
];

RatMove? ratMove(String id) {
  for (final m in ratMoves) {
    if (m.id == id) return m;
  }
  return null;
}

/// How far a move carries the rat: (speed along +Z in m/s for walking,
/// running and creeping; else the root's offset [x, z] at its end).
(double?, List<double>?) ratRoot(RatSpec s, String id) {
  final legH = s.standHeight;
  double per(String m) => ratMove(m)!.duration(s);
  return switch (id) {
    'walk' => (1.4 * legH / per('walk'), null),
    'creep' => (0.9 * legH / per('creep'), null),
    'run' => ((s.legs == 'kangaroo' ? 4.5 : 3.6) * legH / per('run'), null),
    'dodge' => (null, [0.55 * s.u, 0]),
    _ => (null, null),
  };
}
