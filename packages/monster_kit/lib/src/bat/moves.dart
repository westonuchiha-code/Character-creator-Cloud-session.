/// The bat's moves: made from its rig, not keyed by hand, so each one
/// fits every body, wing and size. Wingbeats keep to the bat's own beat
/// (a big bat beats slower), a whole number of beats in every loop.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'rig.dart';
import 'spec.dart';

/// A move: [pose] at any time from 0 to its [duration] (seconds, by the
/// bat: its beat sets it).
class BatMove {
  const BatMove(
    this.id,
    this.label,
    this.duration,
    this.pose, {
    this.loop = true,
    this.group = 'battle',
    this.events = const [],
    this.onGround,
  });
  final String id, label;
  final double Function(BatSpec s) duration;
  final bool loop;

  /// 'field' (getting about) or 'battle'.
  final String group;

  /// Cues for a game: (share of the move's time, what, where: an attach
  /// point).
  final List<(double, String, String)> events;
  final BatPose Function(BatRig rig, double t, double duration) pose;

  /// When it rests on the ground (its lowest point is set on it then);
  /// null: never (it only never goes through it).
  final bool Function(double share)? onGround;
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

/// One wingbeat (seconds): a big bat beats slower.
double batBeat(BatSpec s) => 0.4 * math.pow(s.u, 0.3).toDouble();

/// [length] seconds, rounded to a whole number of [beat]s; and that many.
(double, int) _beats(double length, double beat) {
  final n = math.max(1, (length / beat).round());
  return (n * beat, n);
}

/// A wing at [phase] (radians round its beat; 0 at the top of the
/// stroke): it sweeps forward and down spread, and comes up half folded.
WingPose beatWing(
  double phase, {
  double amp = 0.85,
  double bias = 0.1,
  double foldUp = 0.42,
  double sweep = 0.25,
  double twist = 0.12,
}) {
  final c = math.cos(phase), sn = math.sin(phase);
  return WingPose(
    flap: bias + amp * c,
    sweep: sweep * sn,
    twist: twist * sn,
    fold: foldUp * math.max(0, -sn),
  );
}

/// The body's rise and fall with the beat (lifted on the downstroke).
double _bob(double phase, BatSpec s, [double k = 1]) =>
    -0.025 * s.u * k * math.cos(phase);

/// Legs hanging under a hovering bat.
const _dangle = BatLegPose(raise: -0.75, spread: 0.1, knee: 0.45, toe: 0.5);

/// Legs trailing a flying bat.
const _trail = BatLegPose(raise: 0.05, spread: 0.05, knee: 0.05, toe: 0.2);

/// Wings folded at the sides (as it hangs or crawls).
const _folded = WingPose(flap: -1.15, fold: 1, curl: 0.25, twist: 0.1);

/// The phase (0 at the top of the stroke, a quarter on in at t = 0: the
/// wings level, going down) of [beat] at [t].
double _phase(double t, double beat) => 2 * math.pi * t / beat + math.pi / 2;

/// Where the feet grip, in the hanging pose (world), and the body joint
/// then: the bat hangs from a perch at [batHangHeight].
Vector3 _feet(BatRig rig, BatPose p) {
  final w = rig.world(p);
  final s = rig.spec;
  final toe = s.leg.toe - s.leg.ankle;
  final a = w['footL']!.transformed3(toe);
  final b = w['footR']!.transformed3(BatRig.mirror(toe));
  return (a + b) / 2;
}

/// How high the perch a hanging bat grips is: its body hangs about where
/// it flies.
double batHangHeight(BatSpec s) =>
    s.flyHeight + s.torsoLength * 0.5 + s.leg.toe.distanceTo(s.leg.hip) * 0.9;

BatPose _hang(BatRig rig, double t, double length) {
  final s = rig.spec;
  final w = 2 * math.pi * t / length;
  final look = math.sin(w) * 0.5;
  final twitch = _bump(t, 1.1, 1.2, 1.4);
  final stretch = _bump(t, 1.8, 2.5, 3.3);
  BatPose pose(Vector3 off) => BatPose(
    offset: off,
    pitch: -math.pi / 2 + 0.04 * math.sin(w),
    roll: 0.05 * math.sin(w * 2),
    yaw: 0.15 * math.sin(w),
    headPitch: 1.25 + 0.08 * math.sin(w * 2),
    headYaw: look,
    jaw: 0.04,
    ears: 0.15 - 0.5 * twitch,
    earsRight: 0.15,
    left: _folded.lerp(
      const WingPose(flap: -0.5, fold: 0.35, sweep: 0.2, curl: 0.1),
      stretch * 0.8,
    ),
    right: _folded,
    legL: const BatLegPose(raise: 0.25, spread: -0.05, knee: -0.1, toe: 1.2),
    tailCurl: 0.35,
  );
  // (The feet stay on the perch as it sways.)
  final at = _feet(rig, pose(Vector3.zero()));
  final perch = Vector3(0, batHangHeight(s), 0);
  return pose(perch - at);
}

BatPose _hover(BatRig rig, double t, double length, {bool battle = false}) {
  final s = rig.spec;
  final (_, n) = _beats(length, batBeat(s) * (battle ? 0.85 : 1));
  final beat = length / n;
  final ph = _phase(t, beat);
  final w = 2 * math.pi * t / length;
  final wing = beatWing(
    ph,
    amp: battle ? 0.95 : 0.85,
    sweep: 0.35,
    foldUp: 0.45,
  );
  return BatPose(
    offset: Vector3(0, _bob(ph, s), battle ? -0.02 * s.u : 0),
    pitch: (battle ? 0.22 : 0.38) + 0.04 * math.sin(ph),
    headPitch: battle ? -0.45 : -0.25,
    headYaw: battle ? 0 : 0.2 * math.sin(w),
    jaw: battle ? 0.2 + 0.18 * math.sin(w * 2).abs() : 0.03,
    ears: battle ? 0.35 : 0.1,
    left: wing,
    legL: battle
        ? _dangle.lerp(_trail, 0.4)
        : _dangle.lerp(_trail, 0.15 + 0.1 * math.sin(ph)),
    tailCurl: 0.25 + 0.1 * math.sin(ph),
  );
}

BatPose _fly(BatRig rig, double t, double length) {
  final s = rig.spec;
  final (_, n) = _beats(length, batBeat(s));
  final ph = _phase(t, length / n);
  return BatPose(
    offset: Vector3(0, _bob(ph, s, 1.2), 0),
    pitch: -0.04 + 0.05 * math.sin(ph),
    headPitch: 0.05,
    ears: -0.25,
    left: beatWing(ph, amp: 1.0, bias: 0.05, foldUp: 0.55, sweep: 0.15),
    legL: _trail,
    tailCurl: -0.05 + 0.05 * math.sin(ph),
  );
}

BatPose _glide(BatRig rig, double t, double length) {
  final s = rig.spec;
  final w = 2 * math.pi * t / length;
  final bank = 0.16 * math.sin(w);
  final wing = WingPose(flap: 0.1 + 0.03 * math.sin(w * 2), twist: 0.08);
  return BatPose(
    offset: Vector3(0, 0.02 * s.u * math.sin(w), 0),
    roll: bank,
    yaw: -0.12 * math.sin(w),
    pitch: -0.06,
    headRoll: -bank * 0.6,
    ears: -0.3,
    left: wing,
    legL: _trail,
  );
}

BatPose _crawl(BatRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  // Diagonal pairs: left wrist with right foot, then the other two.
  WingPose arm(double ph) {
    final step = math.sin(ph);
    final lift = math.max(0.0, math.cos(ph));
    return WingPose(
      flap: -0.95 + 0.25 * lift,
      fold: 0.92,
      sweep: -0.1 + 0.35 * step,
      curl: 0.1,
      twist: 0.25,
    );
  }

  BatLegPose foot(double ph) {
    final step = math.sin(ph);
    final lift = math.max(0.0, math.cos(ph));
    return BatLegPose(
      raise: -0.55 + 0.3 * lift,
      spread: 0.75 + 0.25 * step,
      knee: 0.35,
      toe: 0.4,
    );
  }

  return BatPose(
    pitch: 0.12,
    roll: 0.06 * math.sin(w),
    yaw: 0.05 * math.sin(w),
    headPitch: 0.1,
    headYaw: 0.2 * math.sin(w),
    ears: 0.2,
    left: arm(w),
    right: arm(w + math.pi),
    legL: foot(w + math.pi),
    legR: foot(w),
    tailCurl: 0.1,
  );
}

BatPose _attack(BatRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final base = _hover(rig, t, length, battle: true);
  final back = _bump(k, 0, 0.3, 0.45);
  final lunge = _bump(k, 0.3, 0.45, 0.9);
  final open = math.max(back, k < 0.47 ? lunge : 0.0);
  return BatPose(
    offset:
        base.offset +
        Vector3(0, 0.06 * s.u * back, -0.1 * s.u * back + 0.3 * s.u * lunge),
    pitch: base.pitch + 0.35 * back - 0.55 * lunge,
    headPitch: base.headPitch + 0.35 * back - 0.2 * lunge,
    jaw: open,
    ears: 0.6 * lunge - 0.3 * back,
    left: base.left.lerp(
      const WingPose(flap: 0.9, sweep: -0.5, fold: 0.15),
      lunge * 0.7,
    ),
    legL: base.legL.lerp(_trail, lunge),
    tailCurl: base.tailCurl,
  );
}

BatPose _screech(BatRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final base = _hover(rig, t, length, battle: true);
  final rear = _bump(k, 0, 0.35, 0.85);
  final cry = _bump(k, 0.4, 0.5, 0.8);
  final shake = cry * 0.05 * math.sin(t * 70);
  return BatPose(
    offset: base.offset + Vector3(0, 0.05 * s.u * rear, -0.06 * s.u * rear),
    pitch: base.pitch + 0.25 * rear - 0.3 * cry,
    headPitch: base.headPitch + 0.2 * rear - 0.25 * cry + shake,
    headRoll: shake,
    jaw: math.max(0.3 * rear, 1.1 * cry),
    ears: 0.8 * cry,
    left: base.left.lerp(
      const WingPose(flap: 0.55, sweep: 0.15, twist: 0.1),
      rear,
    ),
    legL: base.legL,
    tailCurl: base.tailCurl - 0.2 * cry,
  );
}

BatPose _hit(BatRig rig, double t, double length) {
  final s = rig.spec;
  final k = _bump(t / length, 0, 0.15, 1);
  final base = _hover(rig, t, length, battle: true);
  return BatPose(
    offset: base.offset + Vector3(0, 0.05 * s.u * k, -0.18 * s.u * k),
    pitch: base.pitch + 0.6 * k,
    roll: 0.15 * k,
    headPitch: base.headPitch + 0.5 * k,
    jaw: 0.7 * k,
    ears: -0.6 * k,
    left: base.left.lerp(const WingPose(flap: 1.0, fold: 0.3, sweep: -0.3), k),
    right: base.right.lerp(
      const WingPose(flap: 0.8, fold: 0.4, sweep: -0.2),
      k,
    ),
    legL: base.legL.lerp(_trail, k),
    tailCurl: base.tailCurl - 0.3 * k,
  );
}

BatPose _guard(BatRig rig, double t, double length) {
  final s = rig.spec;
  final w = 2 * math.pi * t / length;
  return BatPose(
    offset: Vector3(0, 0.015 * s.u * math.sin(w), 0),
    pitch: 0.55 + 0.03 * math.sin(w),
    headPitch: -0.75,
    ears: -0.5,
    left: WingPose(
      flap: -0.35 + 0.04 * math.sin(w),
      sweep: 0.75,
      fold: 0.4,
      curl: 1.0,
      twist: -0.2,
    ),
    legL: _dangle,
    tailCurl: 0.6,
  );
}

BatPose _dodge(BatRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final go = _ramp(k, 0.05, 0.8);
  final tuck = _bump(k, 0.05, 0.35, 0.8);
  final base = _hover(rig, t, length, battle: true);
  return BatPose(
    offset: base.offset + Vector3(0.6 * s.u * go, 0.06 * s.u * tuck, 0),
    pitch: base.pitch * (1 - tuck),
    roll: -2 * math.pi * go,
    headPitch: base.headPitch,
    jaw: 0.2,
    ears: -0.5 * tuck,
    left: base.left.lerp(const WingPose(flap: 0.2, fold: 0.6, curl: 0.3), tuck),
    legL: base.legL.lerp(_trail, tuck),
    tailCurl: base.tailCurl,
  );
}

/// The lowest a pose's body goes, roughly (body, head, wing joints and
/// tips, feet), above the ground.
double _roughLow(BatRig rig, BatPose p) {
  final w = rig.world(p);
  var lo = double.infinity;
  for (final j in rig.joints) {
    lo = math.min(lo, w[j]!.getTranslation().y);
  }
  return lo;
}

BatPose _ko(BatRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final jolt = _bump(k, 0, 0.06, 0.18);
  final fall = _ramp(k, 0.12, 0.55);
  final flat = _ramp(k, 0.45, 0.65);
  final base = _hover(rig, t, length, battle: true);
  final limp = const WingPose(flap: 0.6, fold: 0.35, sweep: -0.2);
  final sprawl = const WingPose(
    flap: -0.15,
    fold: 0.25,
    sweep: 0.15,
    twist: -0.2,
  );
  final wing = base.left.lerp(limp, math.min(1.0, fall * 2)).lerp(sprawl, flat);
  final pitch = base.pitch * (1 - fall) - 0.25 * flat;
  final roll = math.pi * _ramp(k, 0.2, 0.6);
  BatPose pose(double y) => BatPose(
    offset: Vector3(0, y, -0.1 * s.u * jolt),
    pitch: pitch + 0.4 * jolt,
    roll: roll,
    headPitch: base.headPitch * (1 - flat) - 0.3 * flat,
    headYaw: 0.5 * flat,
    jaw: 0.5 * jolt + 0.35 * flat,
    ears: -0.6 * fall,
    left: wing,
    right: base.right.lerp(limp, math.min(1.0, fall * 2)).lerp(sprawl, flat),
    legL: base.legL.lerp(
      const BatLegPose(raise: 0.3, spread: 0.4, knee: 0.6, toe: 1.0),
      flat,
    ),
    tailCurl: 0.2,
  );
  // Falls (faster and faster) until it lies on the ground; the bake sets
  // it down exactly.
  final drop = -s.flyHeight * fall * fall;
  final p = pose(drop);
  final low = _roughLow(rig, p);
  return low < 0 ? pose(drop - low) : p;
}

BatPose _victory(BatRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final flip = _ramp(k, 0.0, 0.5);
  final base = _hover(rig, t, length, battle: true);
  final up = _bump(k, 0, 0.25, 0.55);
  return BatPose(
    offset: base.offset + Vector3(0, 0.25 * s.u * up, 0),
    pitch: base.pitch + 2 * math.pi * flip,
    headPitch: -0.1,
    jaw: 0.4 + 0.3 * math.sin(4 * math.pi * k).abs(),
    ears: 0.5,
    left: base.left.lerp(
      beatWing(_phase(t, length / 4), amp: 0.7, bias: 0.55, sweep: 0.2),
      1 - _bump(k, 0.05, 0.25, 0.45) * 0.5,
    ),
    legL: base.legL,
    tailCurl: base.tailCurl,
  );
}

/// How a key pose is come into: eased both ends, speeding up (a strike),
/// or slowing down (a follow-through, a settle).
enum _Go { smooth, strike, settle }

/// The battle hover, beating on, with [keys] taking over from it: (share,
/// the pose then, how it gets there). It starts and ends on the hover
/// itself.
BatPose _keyed(
  BatRig rig,
  double t,
  double length,
  List<(double, BatPose, _Go)> keys,
) {
  final k = t / length;
  final base = _hover(rig, t, length, battle: true);
  var from = (0.0, base);
  for (final (at, pose, how) in keys) {
    if (k < at) {
      final x = (k - from.$1) / (at - from.$1);
      return from.$2.lerp(pose, switch (how) {
        _Go.smooth => _ease(x),
        _Go.strike => x * x,
        _Go.settle => 1 - (1 - x) * (1 - x),
      });
    }
    from = (at, pose);
  }
  return from.$2.lerp(base, _ease((k - from.$1) / (1 - from.$1)));
}

/// Heavy: climbs back and hangs there, wings thrown up wide; folds them
/// and drops on its foe feet first, then beats its way back up.
BatPose _swoop(BatRig rig, double t, double length) {
  final u = rig.spec.u;
  return _keyed(rig, t, length, [
    // Gathers itself: a deep downstroke.
    (
      0.1,
      BatPose(
        offset: Vector3(0, -0.05 * u, -0.03 * u),
        pitch: 0.15,
        headPitch: -0.3,
        jaw: 0.1,
        left: const WingPose(flap: 0.75, sweep: -0.1),
        legL: _dangle,
        tailCurl: 0.3,
      ),
      _Go.smooth,
    ),
    (
      0.24,
      BatPose(
        offset: Vector3(0, 0.2 * u, -0.22 * u),
        pitch: 0.75,
        headPitch: -0.85,
        jaw: 0.4,
        ears: 0.3,
        left: const WingPose(flap: -0.6, sweep: 0.35),
        legL: _dangle,
        tailCurl: 0.5,
      ),
      _Go.settle,
    ),
    // Hangs at the top, wide.
    (
      0.34,
      BatPose(
        offset: Vector3(0, 0.27 * u, -0.27 * u),
        pitch: 0.95,
        headPitch: -1.15,
        jaw: 0.8,
        ears: 0.6,
        left: const WingPose(flap: 0.85, sweep: -0.35, twist: 0.2),
        legL: const BatLegPose(raise: -0.9, spread: 0.3, knee: 0.7, toe: 0.2),
        tailCurl: 0.6,
      ),
      _Go.settle,
    ),
    (
      0.42,
      BatPose(
        offset: Vector3(0, 0.28 * u, -0.28 * u),
        pitch: 0.8,
        headPitch: -1.15,
        jaw: 0.9,
        ears: 0.6,
        left: const WingPose(flap: 0.95, sweep: -0.45, twist: 0.2),
        legL: const BatLegPose(raise: -0.8, spread: 0.3, knee: 0.8, toe: 0.2),
        tailCurl: 0.6,
      ),
      _Go.smooth,
    ),
    // Folds and drops, head first.
    (
      0.5,
      BatPose(
        offset: Vector3(0, 0.12 * u, 0.12 * u),
        pitch: -0.7,
        headPitch: 0.4,
        jaw: 0.3,
        ears: -0.8,
        left: const WingPose(flap: 0.35, sweep: -0.55, fold: 0.55),
        legL: _trail,
        tailCurl: -0.1,
      ),
      _Go.strike,
    ),
    // Swings its feet through: the hit.
    (
      0.56,
      BatPose(
        offset: Vector3(0, -0.12 * u, 0.48 * u),
        pitch: 0.85,
        headPitch: -0.75,
        jaw: 1.0,
        ears: -0.4,
        left: const WingPose(flap: 0.8, sweep: -0.35, fold: 0.1, twist: 0.3),
        legL: const BatLegPose(
          raise: -2.1,
          spread: 0.25,
          knee: -0.3,
          toe: -0.4,
        ),
        tailCurl: 0.9,
      ),
      _Go.strike,
    ),
    (
      0.66,
      BatPose(
        offset: Vector3(0, -0.13 * u, 0.52 * u),
        pitch: 1.0,
        headPitch: -0.9,
        jaw: 0.9,
        ears: -0.5,
        left: const WingPose(flap: 0.95, sweep: -0.2, twist: 0.3),
        legL: const BatLegPose(raise: -2.0, spread: 0.2, knee: 0.1, toe: 0.9),
        tailCurl: 0.9,
      ),
      _Go.settle,
    ),
    // One great beat off it and back.
    (
      0.76,
      BatPose(
        offset: Vector3(0, 0.06 * u, 0.2 * u),
        pitch: 0.75,
        headPitch: -0.7,
        jaw: 0.3,
        left: const WingPose(flap: -0.65, sweep: 0.4),
        legL: _dangle,
        tailCurl: 0.4,
      ),
      _Go.smooth,
    ),
    (
      0.87,
      BatPose(
        offset: Vector3(0, 0.05 * u, -0.05 * u),
        pitch: 0.4,
        headPitch: -0.5,
        jaw: 0.2,
        ears: 0.2,
        left: const WingPose(flap: 0.8, fold: 0.15),
        legL: _dangle,
        tailCurl: 0.3,
      ),
      _Go.smooth,
    ),
  ]);
}

/// Quick: rears upright with a wing hauled up behind it, then slaps it
/// down across its foe, the whole body rolling after it.
BatPose _wingSlap(BatRig rig, double t, double length) {
  final u = rig.spec.u;
  return _keyed(rig, t, length, [
    (
      0.3,
      BatPose(
        offset: Vector3(0, 0.05 * u, -0.08 * u),
        yaw: 0.4,
        pitch: 0.8,
        roll: 0.5,
        headPitch: -0.75,
        headYaw: -0.4,
        headRoll: -0.35,
        jaw: 0.3,
        ears: -0.3,
        left: const WingPose(flap: 0.85, sweep: -0.55, twist: 0.3),
        right: const WingPose(flap: -0.15, sweep: 0.2, fold: 0.35),
        legL: _dangle,
        tailCurl: 0.5,
        tailSway: -0.4,
      ),
      _Go.settle,
    ),
    (
      0.42,
      BatPose(
        offset: Vector3(0, 0, 0.14 * u),
        yaw: -0.6,
        pitch: 0.75,
        roll: -0.65,
        headPitch: -0.75,
        headYaw: 0.5,
        headRoll: 0.35,
        jaw: 0.8,
        ears: -0.6,
        left: const WingPose(flap: -0.25, sweep: 0.95, twist: -0.3),
        right: const WingPose(flap: 0.55, sweep: -0.5, fold: 0.15),
        legL: const BatLegPose(raise: -0.8, spread: 0.2, knee: 0.5),
        tailCurl: 0.5,
        tailSway: 0.5,
      ),
      _Go.strike,
    ),
    (
      0.6,
      BatPose(
        offset: Vector3(-0.02 * u, -0.02 * u, 0.16 * u),
        yaw: -0.75,
        pitch: 0.7,
        roll: -0.7,
        headPitch: -0.75,
        headYaw: 0.65,
        headRoll: 0.45,
        jaw: 0.6,
        ears: -0.5,
        left: const WingPose(flap: -0.4, sweep: 1.0, fold: 0.1, twist: -0.3),
        right: const WingPose(flap: 0.6, sweep: -0.5, fold: 0.15),
        legL: const BatLegPose(raise: -0.7, spread: 0.2, knee: 0.6),
        tailCurl: 0.5,
        tailSway: 0.4,
      ),
      _Go.settle,
    ),
  ]);
}

/// Hits everybody: sits back on the air, wings hauled right up, and
/// fans three great gusts, each throwing it back a little.
BatPose _gust(BatRig rig, double t, double length) {
  final u = rig.spec.u;
  BatPose up(double back, double high) => BatPose(
    offset: Vector3(0, 0.05 * u * high, -back * u),
    pitch: 0.55 + 0.2 * high,
    headPitch: -0.6 - 0.15 * high,
    jaw: 0.25,
    ears: -0.2,
    left: WingPose(flap: 0.75 + 0.25 * high, sweep: -0.55, twist: 0.35),
    legL: _dangle,
    tailCurl: 0.2,
  );
  BatPose down(double back) => BatPose(
    offset: Vector3(0, 0.09 * u, -back * u),
    pitch: 0.95,
    headPitch: -0.85,
    jaw: 0.8,
    ears: 0.5,
    left: const WingPose(flap: -0.35, sweep: 0.95, twist: -0.35, curl: 0.15),
    legL: const BatLegPose(raise: -1.1, spread: 0.2, knee: 0.4, toe: 0.4),
    tailCurl: 0.8,
  );
  return _keyed(rig, t, length, [
    (0.2, up(0.04, 0.7), _Go.settle),
    (0.29, up(0.06, 1), _Go.smooth),
    (0.36, down(0.09), _Go.strike),
    (0.4, down(0.11), _Go.settle),
    (0.5, up(0.08, 0.5), _Go.smooth),
    (0.56, down(0.12), _Go.strike),
    (0.6, down(0.14), _Go.settle),
    (0.7, up(0.1, 0.5), _Go.smooth),
    (0.76, down(0.15), _Go.strike),
    (0.84, down(0.17), _Go.settle),
  ]);
}

/// Confuses: upright on the air, wings opening and closing like a cloak,
/// head and body swaying round in rings as it hums.
BatPose _dizzySong(BatRig rig, double t, double length) {
  final u = rig.spec.u;
  final k = t / length;
  final on = _ramp(k, 0.04, 0.24) * (1 - _ramp(k, 0.8, 1));
  final w = 2 * math.pi * 3 * k;
  final ring = 2 * math.pi * 3 * (k - 0.1);
  final open = 0.5 - 0.5 * math.cos(w);
  final hum = _ramp(k, 0.24, 0.34) * (1 - _ramp(k, 0.76, 0.84));
  final pulse = math.sin(2 * math.pi * t * 7) * hum;
  final base = _hover(rig, t, length, battle: true);
  final cloak = const WingPose(
    flap: -0.3,
    sweep: 0.8,
    fold: 0.35,
    curl: 0.8,
    twist: -0.2,
  ).lerp(const WingPose(flap: 0.35, sweep: 0.15, twist: 0.1), open);
  final song = BatPose(
    offset: Vector3(
      0.09 * u * math.sin(ring),
      0.04 * u * math.cos(ring) + 0.03 * u,
      0.02 * u,
    ),
    yaw: 0.22 * math.sin(ring),
    pitch: 0.85,
    roll: -0.35 * math.sin(ring),
    headPitch: -0.85 + 0.3 * math.cos(ring),
    headYaw: 0.35 * math.sin(ring + 0.6),
    headRoll: 0.5 * math.sin(ring + 0.4),
    jaw: 0.25 + 0.45 * hum + 0.12 * pulse,
    ears: 0.5 * hum + 0.3 * pulse,
    left: cloak,
    legL: _dangle,
    tailCurl: 0.5,
    tailSway: 0.4 * math.sin(ring - 0.8),
  );
  return base.lerp(song, on);
}

/// Calls for help: climbs, wheeling right round on the spot, until it is
/// high over the fight, then throws its head up and shrieks at the sky,
/// twice, wings spread for all to see; and drops back.
BatPose _callColony(BatRig rig, double t, double length) {
  final u = rig.spec.u;
  final k = t / length;
  final wheel = _ramp(k, 0.1, 0.48);
  final bank = _bump(k, 0.1, 0.28, 0.48);
  BatPose shriek(double loud, double high) => BatPose(
    offset: Vector3(0, high * u, -0.02 * u),
    pitch: 0.95 + 0.15 * loud,
    headPitch: -0.35 + 0.95 * loud,
    jaw: loud,
    ears: -0.2 - 0.6 * loud,
    left: WingPose(
      flap: 0.1 + 0.3 * loud,
      sweep: -0.1 - 0.15 * loud,
      twist: 0.1,
    ),
    legL: BatLegPose(raise: -0.3, spread: 0.1 + 0.2 * loud, knee: 0.2),
    tailCurl: 0.2 - 0.2 * loud,
  );
  final p = _keyed(rig, t, length, [
    (
      0.1,
      BatPose(
        offset: Vector3(0, -0.07 * u, -0.02 * u),
        pitch: 0.1,
        headPitch: -0.1,
        left: const WingPose(flap: 0.8, fold: 0.1),
        legL: _dangle,
        tailCurl: 0.4,
      ),
      _Go.smooth,
    ),
    // Wheels up on great beats.
    (
      0.2,
      BatPose(
        offset: Vector3(0, 0.08 * u, -0.02 * u),
        pitch: 0.35,
        headPitch: 0.1,
        left: const WingPose(flap: -0.6, sweep: 0.2),
        legL: _trail,
        tailCurl: 0.1,
      ),
      _Go.settle,
    ),
    (
      0.29,
      BatPose(
        offset: Vector3(0, 0.17 * u, -0.02 * u),
        pitch: 0.4,
        headPitch: 0.1,
        left: const WingPose(flap: 0.75, fold: 0.15),
        legL: _trail,
        tailCurl: 0.1,
      ),
      _Go.smooth,
    ),
    (
      0.39,
      BatPose(
        offset: Vector3(0, 0.25 * u, -0.02 * u),
        pitch: 0.5,
        headPitch: 0,
        left: const WingPose(flap: -0.6, sweep: 0.2),
        legL: _trail,
        tailCurl: 0.1,
      ),
      _Go.settle,
    ),
    (0.48, shriek(0, 0.29), _Go.smooth),
    (0.54, shriek(1, 0.33), _Go.strike),
    (0.61, shriek(0.95, 0.33), _Go.settle),
    (0.66, shriek(0.25, 0.3), _Go.smooth),
    (0.71, shriek(1, 0.33), _Go.strike),
    (0.8, shriek(0.95, 0.32), _Go.settle),
    (
      0.9,
      BatPose(
        offset: Vector3(0, 0.12 * u, -0.02 * u),
        pitch: 0.3,
        headPitch: -0.4,
        jaw: 0.1,
        left: const WingPose(flap: 0.75, fold: 0.2),
        legL: _dangle,
        tailCurl: 0.3,
      ),
      _Go.smooth,
    ),
  ]);
  return p.turned(yaw: 2 * math.pi * wheel, roll: -0.45 * bank);
}

/// Power-up: wraps itself up tight in its wings and sinks, trembling,
/// then flings them open as wide as they go, chest out, and holds there,
/// roaring, every finger spread and quivering.
BatPose _darkFlare(BatRig rig, double t, double length) {
  final u = rig.spec.u;
  final k = t / length;
  final gather = _ramp(k, 0.16, 0.4) * (1 - _ramp(k, 0.42, 0.46));
  final roar = _ramp(k, 0.47, 0.52) * (1 - _ramp(k, 0.76, 0.84));
  final shake = math.sin(t * 55);
  BatPose wrapped(double tight) => BatPose(
    offset: Vector3(0, (-0.03 - 0.07 * tight) * u, -0.02 * u),
    pitch: 0.6 - 0.1 * tight,
    headPitch: -0.75 - 0.35 * tight,
    ears: -0.6,
    left: WingPose(
      flap: -0.95 - 0.1 * tight,
      sweep: 0.3,
      fold: 0.9 + 0.1 * tight,
      curl: 0.4,
      twist: 0.1,
    ),
    legL: const BatLegPose(raise: -1.3, spread: 0, knee: 1.1, toe: 0.9),
    tailCurl: 0.9,
  );
  BatPose open(double wide) => BatPose(
    offset: Vector3(0, 0.1 * u * wide, -0.02 * u),
    pitch: 1.05,
    headPitch: -0.95 + 0.25 * wide,
    jaw: 1,
    ears: 0.8,
    left: WingPose(flap: 0.38 * wide, sweep: 0.72 * wide, twist: 0.1),
    legL: BatLegPose(raise: -0.1, spread: 0.65 * wide, knee: 0.15, toe: 0.7),
    tailCurl: -0.15,
  );
  return _keyed(rig, t, length, [
    (0.18, wrapped(0), _Go.settle),
    (0.42, wrapped(1), _Go.smooth),
    (0.5, open(1), _Go.strike),
    (0.56, open(0.9), _Go.settle),
    (0.78, open(1), _Go.smooth),
  ]).turned(roll: 0.05 * gather * shake + 0.025 * roar * shake);
}

double _hoverLength(BatSpec s) => _beats(1.6, batBeat(s)).$1;

final batMoves = <BatMove>[
  BatMove(
    'idle',
    'Idle, hanging upside-down (loop)',
    (s) => 4.0,
    _hang,
    group: 'field',
  ),
  BatMove(
    'hover',
    'Idle flying, hover (loop)',
    _hoverLength,
    (rig, t, l) => _hover(rig, t, l),
    group: 'field',
  ),
  BatMove(
    'battleIdle',
    'Battle idle (loop)',
    (s) => _beats(1.4, batBeat(s) * 0.85).$1,
    (rig, t, l) => _hover(rig, t, l, battle: true),
  ),
  BatMove(
    'fly',
    'Fly (loop)',
    (s) => _beats(1.2, batBeat(s)).$1,
    _fly,
    group: 'field',
  ),
  BatMove('glide', 'Glide (loop)', (s) => 2.4, _glide, group: 'field'),
  BatMove(
    'crawl',
    'Crawl on the wrists (loop)',
    (s) => 1.1 * math.pow(s.u, 0.25).toDouble(),
    _crawl,
    group: 'field',
    onGround: (_) => true,
  ),
  BatMove(
    'attack',
    'Bite (once)',
    (s) => _beats(1.1, batBeat(s) * 0.85).$1,
    _attack,
    loop: false,
    events: const [(0.45, 'hit', 'mouth')],
  ),
  BatMove(
    'castMagic',
    'Screech, sonar blast (once)',
    (s) => _beats(1.5, batBeat(s) * 0.85).$1,
    _screech,
    loop: false,
    events: const [(0.45, 'cast', 'mouth')],
  ),
  BatMove(
    'swoop',
    'Swoop, a heavy dive, feet first (once)',
    (s) => _beats(2.1, batBeat(s) * 0.85).$1,
    _swoop,
    loop: false,
    events: const [(0.56, 'hit', 'foot_L')],
  ),
  BatMove(
    'wingSlap',
    'Wing slap, quick (once)',
    (s) => _beats(0.8, batBeat(s) * 0.85).$1,
    _wingSlap,
    loop: false,
    events: const [(0.42, 'hit', 'wing_L')],
  ),
  BatMove(
    'gust',
    'Gust, three great beats at everybody (once)',
    (s) => _beats(2.2, batBeat(s) * 0.85).$1,
    _gust,
    loop: false,
    events: const [
      (0.36, 'cast', 'core'),
      (0.56, 'cast', 'core'),
      (0.76, 'cast', 'core'),
    ],
  ),
  BatMove(
    'dizzySong',
    'Dizzy song, confuses (once)',
    (s) => _beats(2.6, batBeat(s) * 0.85).$1,
    _dizzySong,
    loop: false,
    events: const [(0.34, 'cast', 'mouth'), (0.34, 'confusion', 'mouth')],
  ),
  BatMove(
    'callColony',
    'Calls for help, shrieking up high (once)',
    (s) => _beats(2.8, batBeat(s) * 0.85).$1,
    _callColony,
    loop: false,
    events: const [(0.54, 'call', 'mouth')],
  ),
  BatMove(
    'darkFlare',
    'Dark flare, a power-up (once)',
    (s) => _beats(2.4, batBeat(s) * 0.85).$1,
    _darkFlare,
    loop: false,
    events: const [(0.5, 'power', 'core')],
  ),
  BatMove(
    'hit',
    'Hit (once)',
    (s) => _beats(0.7, batBeat(s) * 0.85).$1,
    _hit,
    loop: false,
  ),
  BatMove('guard', 'Guard, wrapped in its wings (loop)', (s) => 1.6, _guard),
  BatMove(
    'dodge',
    'Dodge, barrel roll (once)',
    (s) => _beats(0.8, batBeat(s) * 0.85).$1,
    _dodge,
    loop: false,
  ),
  BatMove(
    'ko',
    'Knocked out, falls (once)',
    (s) => 2.0,
    _ko,
    loop: false,
    onGround: (k) => k >= 0.55,
  ),
  BatMove(
    'victory',
    'Victory, a flip (loop)',
    (s) => _beats(1.8, batBeat(s) * 0.85).$1,
    _victory,
  ),
];

BatMove? batMove(String id) {
  for (final m in batMoves) {
    if (m.id == id) return m;
  }
  return null;
}

/// How far a move carries the bat: (speed along +Z in m/s for flying,
/// gliding and crawling; else the root's offset [x, z] at its end).
(double?, List<double>?) batRoot(BatSpec s, String id) => switch (id) {
  'fly' => (4.0 * math.sqrt(s.u), null),
  'glide' => (3.2 * math.sqrt(s.u), null),
  'crawl' => (0.18 * s.u / math.pow(s.u, 0.25), null),
  'dodge' => (null, [0.6 * s.u, 0]),
  _ => (null, null),
};
