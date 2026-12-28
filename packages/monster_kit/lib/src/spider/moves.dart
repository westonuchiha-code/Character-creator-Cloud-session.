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

// ---- Battle moves that start and end in the battle idle ----

/// Slow, then all at once: a strike from 0 at [a] to 1 at [b].
double _snap(double t, double a, double b) {
  final x = ((t - a) / (b - a)).clamp(0.0, 1.0);
  return x * x * x;
}

/// The battle idle's first moment: where these moves start and end.
SpiderPose _ready(SpiderRig rig) => spiderMove('battleIdle')!.pose(rig, 0);

/// How a move carries the body from the battle idle: metres and radians
/// added to it, as far as its legs reach (all 0 at the move's start and end).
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

/// The battle idle carried by [w], [k] of it, and [carried] metres ahead
/// on stepping feet.
SpiderPose _swayed(
  SpiderRig rig,
  _Sway w,
  double k, {
  double carried = 0,
  Map<String, LegCommand>? legs,
  double abdomenPitch = 0,
  double abdomenYaw = 0,
  double jaws = 0,
  double palps = 0,
  double fan = 0,
}) {
  final r = _ready(rig);
  final p = SpiderPose(
    offset: r.offset + Vector3(0, w.y, w.z) * k + Vector3(0, 0, carried),
    yaw: r.yaw + w.yaw * k,
    pitch: r.pitch + w.pitch * k,
    roll: r.roll + w.roll * k,
    // (The abdomen stays level as the body tips, so it keeps clear of the
    // ground.)
    abdomenPitch: r.abdomenPitch + math.max(0, w.pitch * k) + abdomenPitch,
    abdomenYaw: r.abdomenYaw + abdomenYaw,
    jaws: r.jaws + jaws,
    palps: r.palps + palps,
    fan: fan,
    legs: {...r.legs, ...?legs},
  );
  if (rig.spec.legType == 'paddle') {
    // Flat blades: as the body tips, each stands on its edge, not through
    // the ground.
    final turn = rig.bodyTurn(p), stood = rig.bodyTurn(r);
    for (final l in rig.spec.legs) {
      if (l.feeler) continue;
      final a = l.restYaw;
      final edge = Vector3(math.cos(a), 0, -l.side * math.sin(a));
      final up =
          1.3 *
          l.radius *
          (turnBy(turn, edge).y.abs() - turnBy(stood, edge).y.abs());
      if (up <= 0) continue;
      final c = p.legs[l.suffix];
      p.legs[l.suffix] = LegCommand(
        (c?.foot ?? rig.restFoot[l.suffix]!) + Vector3(0, up, 0),
        angles: c?.angles,
        weight: c?.weight ?? 0,
      );
    }
  }
  return p;
}

final _sways = Expando<Map<String, double>>();

/// How much of a move's sway (0 to 1) its standing legs can follow with
/// their feet planted: short or stretched-out legs allow less. One share
/// for the whole move, so it stays smooth.
double _reach(
  SpiderRig rig,
  String id,
  double duration,
  _Sway Function(double t) sway,
  bool Function(LegSpec l) planted, {
  Vector3 Function(LegSpec l, double t, double k)? feet,
  double Function(double t, double k)? carried,
}) {
  final known = _sways[rig] ??= {};
  return known[id] ??= () {
    final legs = [
      for (final l in rig.spec.legs)
        if (!l.feeler && planted(l)) l,
    ];
    final n = (duration * 20).ceil();
    final sways = [
      for (var i = 0; i <= n; i++) (duration * i / n, sway(duration * i / n)),
    ];
    bool fits(double k) {
      for (final (t, w) in sways) {
        final p = _swayed(rig, w, k, carried: carried?.call(t, k) ?? 0);
        final inv = rig.bodyTurn(p).conjugated();
        final at = rig.bodyRest + p.offset;
        for (final l in legs) {
          final stands = feet?.call(l, t, k) ?? rig.restFoot[l.suffix]!;
          // (A foot in the air may trail.)
          if (stands.y > l.toeLift + 1e-6) continue;
          final foot = turnBy(inv, stands - at);
          final toe = rig.legPoints(l, rig.solve(l, foot))[3];
          if ((toe - foot).length > 0.004 * rig.spec.u + 0.07 * l.radius) {
            return false;
          }
        }
      }
      return true;
    }

    if (fits(1)) return 1.0;
    var a = 0.0, b = 1.0;
    for (var i = 0; i < 9; i++) {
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

/// How far out of the abdomen's middle the nearest leg of [p] is (1: on
/// its surface).
double _legClear(SpiderRig rig, SpiderPose p) {
  var least = 9.0;
  final s = rig.spec;
  final (_, turns) = rig.local(p);
  final inv = turns['abdomen']!.conjugated();
  final a = s.abdomen;
  final cp = math.cos(a.pitch), sp = math.sin(a.pitch);
  final angles = rig.legAngles(p);
  for (final l in s.legs) {
    final pts = rig.legPoints(l, angles[l.suffix]!);
    for (var k = 0; k < 3; k++) {
      for (var f = 1; f <= 5; f++) {
        final at = pts[k] + (pts[k + 1] - pts[k]) * (f / 5);
        final q = turnBy(inv, at - s.abdomenJoint) - a.centre;
        final y = q.y * cp + q.z * sp, z = -q.y * sp + q.z * cp;
        final along = z / (a.length / 2);
        if (along.abs() >= 1) continue;
        final w = a.width / 2 * a.wp(along), h = a.height / 2 * a.hp(along);
        if (w <= 0 || h <= 0) continue;
        final x = q.x / w, up = y / (y >= 0 ? h : h * a.bottom);
        least = math.min(least, x * x + up * up);
      }
    }
  }
  return math.sqrt(least);
}

final _rooms = Expando<Map<String, double>>();

/// Move [pose] with as much of its sway and its abdomen's swing (its last
/// argument, 0 to 1) as a big abdomen has room for between the back legs.
SpiderPose Function(SpiderRig rig, double t) _roomy(
  String id,
  double duration,
  SpiderPose Function(SpiderRig rig, double t, double room) pose,
) => (rig, t) {
  final known = _rooms[rig] ??= {};
  final room = known[id] ??= () {
    final n = (duration * 30).ceil();
    // (No closer than the battle idle has them, if that is closer.)
    final least = math.min(0.86, _legClear(rig, _ready(rig)) - 0.01);
    bool fits(double k) {
      for (var i = 0; i <= n; i++) {
        if (_legClear(rig, pose(rig, duration * i / n, k)) < least) {
          return false;
        }
      }
      return true;
    }

    if (fits(1)) return 1.0;
    var a = 0.0, b = 1.0;
    for (var i = 0; i < 6; i++) {
      final m = (a + b) / 2;
      if (fits(m)) {
        a = m;
      } else {
        b = m;
      }
    }
    return a;
  }();
  return pose(rig, t, room);
};

/// The pair it strikes with: its first that is not feelers.
int _striker(SpiderSpec s) => s.legs.first.feeler ? 1 : 0;

/// Where leg [l] comes down in front of the body at [p], its foot on the
/// ground, [yaw] from straight ahead, stretched to [k] of its length.
Vector3 _ahead(SpiderRig rig, LegSpec l, SpiderPose p, double yaw, double k) {
  final hip = rig.bodyRest + p.offset + turnBy(rig.bodyTurn(p), l.hip);
  final [l1, l2, l3] = l.lengths;
  final drop = hip.y - l3 * math.cos(l.footTilt);
  final want = k * (l1 + l2);
  final across =
      math.sqrt(math.max(want * want - drop * drop, 0.09 * want * want)) +
      l3 * math.sin(l.footTilt);
  return Vector3(
    hip.x + l.side * math.sin(yaw) * across,
    l.toeLift,
    hip.z + math.cos(yaw) * across,
  );
}

/// Leg [l] taken from its battle idle: to [angles] in the air
/// by [air], or with its foot to [foot] on the ground by [down].
LegCommand _lead(
  SpiderRig rig,
  LegSpec l,
  LegAngles angles,
  double air, {
  Vector3? foot,
  double down = 0,
}) {
  final was = _ready(rig).legs[l.suffix];
  final rest = rig.restFoot[l.suffix]!;
  final from = was?.angles ?? angles;
  final w0 = was?.weight ?? 0.0;
  return LegCommand(
    foot == null ? rest : rest + (foot - rest) * down,
    angles: from.lerp(angles, air),
    weight: (w0 + (1 - w0) * air) * (1 - down),
  );
}

/// A leg cocked back over the head, its foot hanging ready to come down.
LegAngles _cocked(SpiderRig rig, LegSpec l) =>
    LegAngles(0.55 + 0.3 * l.pair, 1.15, 0.45, -0.55);

/// A leap in and the steps back: the standing feet leave the ground
/// together over [go], land [length] ahead, and step back in two sets
/// over [home]. Shorter ([length]) than asked on legs too short to step
/// that far.
class _Leap {
  _Leap(
    this.rig,
    String id,
    double duration,
    double far,
    bool Function(LegSpec l) strikes, {
    required this.go,
    required this.home,
  }) {
    length =
        far *
        _reach(
          rig,
          '$id leap',
          duration,
          (_) => const _Sway(),
          (l) => !strikes(l),
          feet: (l, t, k) => _foot(l, t, k * far),
          carried: (t, k) => _at(t, k * far),
        );
  }
  final SpiderRig rig;
  final (double, double) go, home;
  late final double length;

  /// When set [i] (0 or 1) steps back.
  (double, double) _back(int i) {
    final (a, b) = home;
    return (a + (b - a) * 0.48 * i, a + (b - a) * (0.52 + 0.48 * i));
  }

  double _at(double t, double length) {
    final (a0, b0) = _back(0);
    final (a1, b1) = _back(1);
    return length *
        (_ramp(t, go.$1, go.$2) - (_ramp(t, a0, b0) + _ramp(t, a1, b1)) / 2);
  }

  Vector3 _foot(LegSpec l, double t, double length) {
    double part((double, double) over) =>
        ((t - over.$1) / (over.$2 - over.$1)).clamp(0.0, 1.0);
    final out = part(go);
    final back = part(_back((l.pair + (l.side > 0 ? 0 : 1)) % 2));
    // (Up before it goes, down after it gets there: it never drags.)
    final up = 0.16 * math.sin(math.pi * out) + 0.18 * math.sin(math.pi * back);
    return rig.restFoot[l.suffix]! +
        Vector3(
          0,
          up * rig.spec.height,
          length * (_ramp(out, 0.08, 0.92) - _ramp(back, 0.08, 0.92)),
        );
  }

  /// How far ahead the body is at [t], and where [l]'s foot is.
  double at(double t) => _at(t, length);
  Vector3 foot(LegSpec l, double t) => _foot(l, t, length);

  /// Standing leg [l] at [t] (held up as in the battle idle, if it is).
  LegCommand leg(LegSpec l, double t) {
    final c = _ready(rig).legs[l.suffix];
    return LegCommand(foot(l, t), angles: c?.angles, weight: c?.weight ?? 0);
  }
}

const _spearTime = 1.9, _spearHit = 1.0;

/// Leg spear: sinks, rears right up with its front legs cocked over its
/// head, hangs there, then leaps in and drops its whole weight through
/// them; it steps back after.
SpiderPose _legSpear(SpiderRig rig, double t, double room) {
  final s = rig.spec;
  bool strikes(LegSpec l) =>
      l.pair >= _striker(s) && l.pair < math.max(_front(s), _striker(s) + 1);
  _Sway sway(double t) {
    final sink = _bump(t, 0, 0.18, 0.4);
    final rear = _ramp(t, 0.2, 0.6) * (1 - _snap(t, 0.86, _spearHit));
    final drive = _snap(t, 0.86, _spearHit) * (1 - _ramp(t, 1.3, 1.85));
    final jolt = _bump(t, _spearHit, 1.06, 1.24);
    return _Sway(
      y: (-0.14 * sink + 0.16 * rear - 0.22 * drive + 0.06 * jolt) * s.height,
      z: (-0.06 * sink - 0.12 * rear + 0.08 * drive) * s.u,
      pitch: -0.08 * sink + 0.62 * rear - 0.24 * drive + 0.07 * jolt,
    );
  }

  // (As far as short legs can step.)
  final leap = _Leap(
    rig,
    'legSpear',
    _spearTime,
    0.5 * s.u,
    strikes,
    go: (0.86, _spearHit),
    home: (1.34, 1.84),
  );
  final k =
      room *
      _reach(
        rig,
        'legSpear',
        _spearTime,
        sway,
        (l) => !strikes(l),
        feet: (l, t, _) => leap.foot(l, t),
        carried: (t, _) => leap.at(t),
      );
  final up = _ramp(t, 0.12, 0.55);
  final fall = _snap(t, 0.86, _spearHit);
  final back = _ramp(t, 1.34, 1.85);
  final tremble = _ramp(t, 0.55, 0.65) * (1 - _ramp(t, 0.82, 0.86));
  final landed = _swayed(rig, sway(_spearHit), k, carried: leap.length);
  final legs = <String, LegCommand>{};
  for (final l in s.legs) {
    if (l.feeler) continue;
    if (!strikes(l)) {
      legs[l.suffix] = leap.leg(l, t);
      continue;
    }
    // Both hang a moment, then come down together; they lift out one
    // after the other.
    final out = _ramp(t, l.side > 0 ? 1.3 : 1.38, l.side > 0 ? 1.78 : 1.86);
    final first = l.pair == _striker(s);
    legs[l.suffix] = _lead(
      rig,
      l,
      // (Raised as high on a body that can rear up less.)
      _cocked(rig, l).plus(
        0,
        0.45 * (1 - k) + 0.05 * tremble * math.sin(t * 55),
        0.5 * (1 - k),
        0.5 * (1 - k),
      ),
      up * (1 - back),
      foot: _ahead(rig, l, landed, first ? 0.22 : 0.62, 0.9),
      down: fall * (1 - out),
    );
  }
  final fling = _bump(t, 0.95, 1.08, 1.5);
  return _swayed(
    rig,
    sway(t),
    k,
    carried: leap.at(t),
    legs: legs,
    abdomenPitch: room * 0.3 * fling,
    jaws: 0.6 * up * (1 - _ramp(t, 1.3, 1.8)),
    palps: 0.4 * up * (1 - _ramp(t, 0.9, 1.0)),
  );
}

const _jabTime = 0.75, _jabHit = 0.24;

/// Leg jab: a twitch back, then the left front leg shoots out straight
/// ahead with the shoulder and a short hop in behind it.
SpiderPose _legJab(SpiderRig rig, double t, double room) {
  final s = rig.spec;
  bool strikes(LegSpec l) => l.side > 0 && l.pair == _striker(s);
  _Sway sway(double t) {
    final cock = _bump(t, 0, 0.13, _jabHit);
    final hit = _snap(t, 0.13, _jabHit) * (1 - _ramp(t, 0.36, 0.7));
    return _Sway(
      y: (-0.08 * cock + 0.04 * hit) * s.height,
      z: (-0.14 * cock + 0.2 * hit) * s.u,
      yaw: 0.2 * cock - 0.34 * hit,
      pitch: 0.04 * cock - 0.06 * hit,
      roll: 0.08 * cock - 0.06 * hit,
    );
  }

  final leap = _Leap(
    rig,
    'legJab',
    _jabTime,
    0.3 * s.u,
    strikes,
    go: (0.12, _jabHit),
    home: (0.36, 0.72),
  );
  final k =
      room *
      _reach(
        rig,
        'legJab',
        _jabTime,
        sway,
        (l) => !strikes(l),
        feet: (l, t, _) => leap.foot(l, t),
        carried: (t, _) => leap.at(t),
      );
  final cock = _ramp(t, 0, 0.12);
  final hit = _snap(t, 0.13, _jabHit);
  final home = 1 - _ramp(t, 0.36, 0.72);
  final turn = _swayed(rig, sway(_jabHit), k).yaw;
  final legs = <String, LegCommand>{};
  for (final l in s.legs) {
    if (l.feeler) continue;
    if (!strikes(l)) {
      legs[l.suffix] = leap.leg(l, t);
      continue;
    }
    // Folded in close, then straight out level: aimed ahead whatever way
    // the body has turned.
    const folded = LegAngles(0.5, 1.2, -0.5, -1.3);
    final out = LegAngles(0.1 - turn, 0.32, 0.12, 0.02);
    legs[l.suffix] = _lead(rig, l, folded.lerp(out, hit), cock * home);
  }
  return _swayed(
    rig,
    sway(t),
    k,
    carried: leap.at(t),
    legs: legs,
    abdomenYaw: room * 0.2 * _bump(t, 0.1, 0.28, 0.65),
    jaws: 0.35 * cock * home,
  );
}

const _sprayTime = 1.9;

/// Venom spray: fills up (the head draws back, the abdomen swells up
/// behind), then spits as the head sweeps right across the party.
SpiderPose _venomSpray(SpiderRig rig, double t, double room) {
  final s = rig.spec;
  double sweep(double t) =>
      -_ramp(t, 0.35, 0.68) + 2 * _ramp(t, 0.72, 1.24) - _ramp(t, 1.32, 1.8);
  _Sway sway(double t) {
    final fill = _ramp(t, 0.05, 0.55) * (1 - _snap(t, 0.6, 0.74));
    final spit = _snap(t, 0.6, 0.74) * (1 - _ramp(t, 1.28, 1.8));
    return _Sway(
      y: (-0.1 * fill + 0.12 * spit) * s.height,
      z: (-0.24 * fill + 0.2 * spit) * s.u,
      yaw: 0.42 * sweep(t),
      pitch: 0.5 * fill - 0.06 * spit,
      roll: -0.06 * sweep(t),
    );
  }

  bool wide(LegSpec l) => l.pair == _striker(s);
  final k = room * _reach(rig, 'venomSpray', _sprayTime, sway, (l) => !wide(l));
  final fill = _ramp(t, 0.05, 0.55) * (1 - _snap(t, 0.6, 0.74));
  final spit = _snap(t, 0.6, 0.74) * (1 - _ramp(t, 1.26, 1.6));
  final pump = spit * math.sin(t * 42);
  // Front legs drawn in over the face, then thrown wide as it spits.
  final legs = <String, LegCommand>{};
  final drawn = _ramp(t, 0.05, 0.5), home = 1 - _ramp(t, 1.28, 1.82);
  for (final l in s.legs) {
    if (l.feeler || !wide(l)) continue;
    final a = LegAngles(
      0.35,
      1.2,
      0.1,
      -1.2,
    ).lerp(const LegAngles(1.15, 0.95, 0.75, 0.6), spit);
    legs[l.suffix] = _lead(rig, l, a, drawn * home);
  }
  return _swayed(
    rig,
    sway(t),
    k,
    legs: legs,
    // (The abdomen swings the other way, pumping.)
    abdomenPitch: room * (0.35 * fill + 0.2 * spit + 0.05 * pump),
    abdomenYaw: room * -0.3 * sweep(t),
    jaws: -0.3 * fill + 0.8 * spit + 0.06 * pump,
    palps: -0.2 * fill + 0.7 * spit,
  );
}

const _drumTime = 2.4;

/// Drum for help: the front legs beat the ground turn about, faster and
/// faster, the abdomen thumping along; then it throws them up to call.
SpiderPose _drumCall(SpiderRig rig, double t, double room) {
  final s = rig.spec;
  final f = _striker(s);
  _Sway sway(double t) {
    final on = _ramp(t, 0, 0.25) * (1 - _ramp(t, 1.4, 1.6));
    final call = _ramp(t, 1.42, 1.66) * (1 - _ramp(t, 1.95, 2.35));
    return _Sway(
      y: (-0.12 * on + 0.22 * call) * s.height,
      z: (0.06 * on - 0.16 * call) * s.u,
      pitch: -0.12 * on + 0.42 * call,
      roll: 0.05 * on * math.sin(_drumBeat(t)),
    );
  }

  final k = room * _reach(rig, 'drumCall', _drumTime, sway, (l) => l.pair != f);
  final on = _ramp(t, 0, 0.25) * (1 - _ramp(t, 1.4, 1.55));
  final call = _ramp(t, 1.42, 1.66) * (1 - _ramp(t, 1.95, 2.35));
  final beat = _drumBeat(t);
  final legs = <String, LegCommand>{};
  for (final l in s.legs) {
    if (l.feeler || l.pair != f) continue;
    // Up high and down with a smack, one leg while the other lifts.
    final lift = math.max(0.0, l.side * math.sin(beat));
    final low = _lead(
      rig,
      l,
      _cocked(rig, l).plus(0, 0.12 * math.sin(t * 24), 0, 0),
      call,
    );
    final rest = rig.restFoot[l.suffix]!;
    legs[l.suffix] = LegCommand(
      rest,
      angles: low.angles!.lerp(
        rig.restAngles[l.suffix]!.plus(-0.1, 0.85, 0.85, 0.5),
        on,
      ),
      weight: low.weight * (1 - on) + on * lift,
    );
  }
  final thump = math.pow(math.sin(beat).abs(), 3).toDouble();
  return _swayed(
    rig,
    sway(t),
    k,
    legs: legs,
    abdomenPitch: room * (on * 0.3 * thump + 0.35 * call),
    abdomenYaw: room * 0.1 * call * math.sin(t * 24),
    jaws: 0.1 * on + 0.6 * call,
    palps: 0.2 * on * thump + 0.6 * call,
    fan: call,
  );
}

/// Where the drumming is (a leg's beat every pi), quickening.
double _drumBeat(double t) {
  final x = math.max(0.0, t - 0.2);
  return math.pi * (3.2 * x + 2.2 * x * x);
}

const _scytheTime = 2.2, _scytheRight = 0.94, _scytheLeft = 1.38;

/// Leg scythe: rears up with its front legs thrown wide, turned to its
/// right; then the right one is swept low across the whole front with the
/// body swinging behind it, and the left one back the other way.
SpiderPose _legScythe(SpiderRig rig, double t, double room) {
  final s = rig.spec;
  final f = _striker(s);
  // (Each lands swept a little past straight ahead, and stays there a
  // moment.)
  const r0 = 0.74, r1 = _scytheRight, l0 = 1.18, l1 = _scytheLeft;
  const rest = 1.58, end = 2.14;
  final open = _ramp(t, 0.04, 0.55);
  final right = _snap(t, r0, r1), left = _snap(t, l0, l1);
  final home = _ramp(t, rest, end);
  _Sway sway(double t) {
    final rear =
        _ramp(t, 0.06, 0.55) * (1 - _snap(t, r0, r1)) +
        0.35 * _bump(t, 1.0, 1.14, l1);
    final low = _ramp(t, r0, r1) * (1 - _ramp(t, rest, end));
    return _Sway(
      y: (0.12 * rear - 0.12 * low) * s.height,
      z: (-0.14 * rear + 0.16 * low) * s.u,
      yaw:
          -0.4 * _ramp(t, 0.1, 0.6) +
          0.85 * _snap(t, r0, r1) -
          0.9 * _snap(t, l0, l1) +
          0.45 * _ramp(t, rest, end),
      pitch: 0.34 * rear - 0.1 * low,
      roll:
          -0.08 * _ramp(t, 0.1, 0.6) +
          0.17 * _snap(t, r0, r1) -
          0.18 * _snap(t, l0, l1) +
          0.09 * _ramp(t, rest, end),
    );
  }

  final k =
      room * _reach(rig, 'legScythe', _scytheTime, sway, (l) => l.pair != f);
  final stood = rig.legAngles(_swayed(rig, sway(t), k));
  final legs = <String, LegCommand>{};
  for (final l in s.legs) {
    if (l.feeler) {
      // Feelers held up out of the way.
      legs[l.suffix] = _lead(
        rig,
        l,
        SpiderRig.feelerAngles.plus(0.1, 0.55, 0.5, 0.4),
        open * (1 - home),
      );
    }
    if (l.pair != f) continue;
    // The right one is drawn out again, clear of the left one coming in.
    final again = l.side > 0 ? 0.0 : _ramp(t, 1.04, 1.28);
    // Wide, but ahead of the next leg, which the turning body brings
    // forward.
    final next = stood['${l.side > 0 ? 'L' : 'R'}${l.pair + 2}'];
    final wide = LegAngles(
      math.max(0.3, math.min(1.05, (next?.yaw ?? 9) - 0.15)),
      1.05,
      0.7,
      0.45,
    );
    // Down low in front of it, however tall it stands, and off the ground.
    final hit = _swayed(rig, sway(l.side > 0 ? l1 : r1), k);
    final turn = hit.yaw;
    final hip = rig.bodyRest + hit.offset + turnBy(rig.bodyTurn(hit), l.hip);
    final toe = math.max(0.35 * hip.y, 0.16 * s.u + 1.5 * l.radius);
    final drop =
        math.asin(
          ((toe - hip.y - l.lengths[0] * math.sin(0.35 + hit.pitch)) /
                  (l.lengths[1] + l.lengths[2]))
              .clamp(-0.75, 0.3),
        ) -
        hit.pitch;
    final swept = LegAngles(
      // (Aimed ahead whatever way the body has turned.)
      l.side * (-0.25 * l.side - turn),
      0.35,
      drop,
      drop,
    );
    // (Down only as it comes in past the next leg's knee, and up first as
    // it is drawn out.)
    final inward = l.side > 0 ? left : right;
    final down = _ramp(inward, 0.25, 1) * (1 - _ramp(again, 0, 0.7));
    final across = inward * (1 - again);
    final a = wide.lerp(swept, down);
    legs[l.suffix] = _lead(
      rig,
      l,
      LegAngles(
        wide.yaw + (swept.yaw - wide.yaw) * across,
        a.thigh,
        a.shin,
        a.foot,
      ),
      open * (1 - home),
    );
  }
  final swing = _snap(t, r0, r1) - 2 * _snap(t, l0, l1) + home;
  return _swayed(
    rig,
    sway(t),
    k,
    legs: legs,
    // (The abdomen swings the other way, a moment behind.)
    abdomenPitch: room * 0.25 * open * (1 - home),
    abdomenYaw: room * -0.3 * swing,
    jaws: 0.55 * open * (1 - home),
    palps: 0.45 * open * (1 - home),
  );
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
  SpiderMove(
    'legSpear',
    'Leg spear, heavy (once)',
    _spearTime,
    _roomy('legSpear', _spearTime, _legSpear),
    loop: false,
    events: const [(_spearHit, 'hit', 'leg_L')],
  ),
  SpiderMove(
    'legJab',
    'Leg jab, quick (once)',
    _jabTime,
    _roomy('legJab', _jabTime, _legJab),
    loop: false,
    events: const [(_jabHit, 'hit', 'leg_L')],
  ),
  SpiderMove(
    'legScythe',
    'Leg scythe, hits everyone (once)',
    _scytheTime,
    _roomy('legScythe', _scytheTime, _legScythe),
    loop: false,
    events: const [
      (_scytheRight, 'hit', 'leg_R'),
      (_scytheLeft, 'hit', 'leg_L'),
    ],
  ),
  SpiderMove(
    'venomSpray',
    'Venom spray over everyone (once)',
    _sprayTime,
    _roomy('venomSpray', _sprayTime, _venomSpray),
    loop: false,
    events: const [
      (0.74, 'cast', 'mouth'),
      (0.74, 'poison', 'mouth'),
      (0.98, 'poison', 'mouth'),
      (1.22, 'poison', 'mouth'),
    ],
  ),
  SpiderMove(
    'drumCall',
    'Drum for help (once)',
    _drumTime,
    _roomy('drumCall', _drumTime, _drumCall),
    loop: false,
    events: const [(1.66, 'call', 'core')],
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
