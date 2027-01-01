// Crawling and scooting over the floor (loops; the root moves ahead). What
// is on the floor comes first: each knee, elbow or palm that is down stays
// on its spot while the body goes over it, and is lifted to its next one.
// The hips ride on the knees and the shoulders on the arms, so all of it is
// worked out on each figure's own bones, and how thick its knees, palms and
// belly are (in what it wears) is read off its own skin.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'moves.dart';
import 'rig.dart';
import 'skin_bones.dart';

/// The crawls, in the order the Moves page lists them.
const crawlIds = [
  'crawlSearch', 'crawlQuick', 'crawlElbows', 'crawlDrag', 'crawlProwl', //
  'crawlGiggle', 'crawlStage', 'crawlHurt', 'kneeWalk',
];

const _flat = {'L': 'flat', 'R': 'flat'}, _fist = {'L': 'fist', 'R': 'fist'};

/// The hands they are done with: flat on the floor, or closed.
const crawlHands = <String, Map<String, String>>{
  'crawlSearch': _flat,
  'crawlQuick': _flat,
  'crawlElbows': _fist,
  'crawlDrag': _flat,
  'crawlProwl': _flat,
  'crawlGiggle': _flat,
  'crawlStage': _flat,
  'crawlHurt': _fist,
  'kneeWalk': _fist,
};

/// What an arm does: its palm on the floor, its fore arm on it, or held in
/// the air (its hand from the chest).
enum _Arm { palm, elbow, air }

/// A hand or knee on its way: how far ahead of its middle, how far lifted
/// (0 to 1), and how far through the lift (0 to 1, 0 when it is down).
typedef _Tread = ({double z, double up, double through});

/// An arm at a moment, base figure: from the middle line and the shoulders'
/// middle (on the floor), or from the chest in the air.
class _Reach {
  const _Reach(
    this.kind,
    this.x,
    this.z, {
    this.y = 0,
    this.up = 0,
    this.turn = 10,
    this.fore = 20,
    this.elbowOut = 0.5,
  });
  final _Arm kind;
  final double x, y, z;

  /// How far off the floor its touch is (0 to 1): the hand hangs from it.
  final double up;

  /// How far the fingers point in; how far a fore arm on the floor does.
  final double turn, fore;

  /// How far the elbow is out rather than back.
  final double elbowOut;
}

/// A leg at a moment. On its knee: the knee from under the hip. On the
/// belly ([trail]): which way the thigh lies, 0 straight back, 90 out.
class _Leg {
  const _Leg({
    this.x = 0,
    this.z = 0,
    this.y = 0,
    this.trail,
    this.shin = 0,
    this.kick = 0,
    this.tuck = 0,
  });
  final double x, z, y;
  final double? trail;

  /// Which way the shin lies (0 straight back, + out), how far the foot is
  /// lifted (metres), and how far it is up on its toes (0 laid back to 1).
  final double shin, kick, tuck;
}

class _At {
  const _At({
    required this.armL,
    required this.armR,
    required this.legL,
    required this.legR,
    this.trunk = 84,
    this.high = 0,
    this.x = 0,
    this.z = 0,
    this.yaw = 0,
    this.roll = 0,
    this.spine = const (0, 0, 0),
    this.chest = const (0, 0, 0),
    this.look = 0,
    this.lookSide = 0,
    this.tilt = 0,
  });
  final _Reach armL, armR;
  final _Leg legL, legR;

  /// The trunk's lean (only upright; on the hands it follows from them),
  /// how high the shoulders ride (of the arm's length), the hips' sway,
  /// surge, turn and roll.
  final double trunk, high, x, z, yaw, roll;
  final Pose3 spine, chest;

  /// Where the face looks: down from level, to her left, and tilted.
  final double look, lookSide, tilt;
}

typedef Pose3 = (double, double, double);

class _Crawl {
  const _Crawl(this.label, this.cycle, this.stride, this.at);
  final String label;

  /// Seconds, and how far the root goes in them (base figure, metres).
  final double cycle, stride;
  final _At Function(double p) at;
}

const _k = math.pi / 180;
double _sin(double p) => math.sin(2 * math.pi * p);
double _cos(double p) => math.cos(2 * math.pi * p);

/// A limb of a crawl of [stride], [phase] of the loop on, in the air for
/// [swing] of it (first) and then going back with the floor.
_Tread _tread(double p, double phase, double swing, double stride) {
  final u = (p + phase) % 1.0, half = stride * (1 - swing) / 2;
  if (u >= swing) {
    return (z: half - stride * (u - swing), up: 0, through: 0);
  }
  final s = u / swing, e = s * s * (3 - 2 * s);
  final up = math.sin(math.pi * s);
  return (z: -half + 2 * half * e, up: up * up, through: s);
}

// ------------------------------------------------------------- the crawls

final _crawls = <String, _Crawl>{
  // Low through smoke: a hand feels the floor ahead in a wide sweep before
  // it takes any weight.
  'crawlSearch': _Crawl('Crawl low, feeling the way (loop)', 2.8, 0.5, (p) {
    _Reach hand(double side, double phase) {
      final t = _tread(p, phase, 0.44, 0.5), s = t.through;
      final wide = math.sin(math.pi * math.min(1, s * 1.15)).clamp(0.0, 1.0);
      return _Reach(
        _Arm.palm,
        0.2 + 0.24 * wide,
        0.1 + t.z + 0.1 * wide,
        y: 0.035 * math.min(1, t.up * 2),
        up: 0.35 * t.up,
        turn: 8 - 22 * wide,
        elbowOut: 0.8,
      );
    }

    _Leg knee(double phase) {
      final t = _tread(p, phase, 0.24, 0.5);
      return _Leg(z: t.z, y: 0.025 * t.up, x: 0.03 + 0.03 * t.up, tuck: 0.35);
    }

    final sway = _sin(p - 0.03);
    return _At(
      armR: hand(-1, 0),
      armL: hand(1, 0.5),
      legL: knee(0.72),
      legR: knee(0.22),
      high: 0.8,
      x: 0.03 * sway,
      yaw: -4 * sway,
      chest: (0, -7 * sway, -5 * sway),
      look: 34,
      lookSide: -22 * sway,
    );
  }),
  // Quick, on straight arms, the head up and the feet off the ground.
  'crawlQuick': _Crawl('Crawl, quick (loop)', 0.8, 0.5, (p) {
    _Reach hand(double phase) {
      final t = _tread(p, phase, 0.46, 0.5);
      return _Reach(_Arm.palm, 0.15, t.z, y: 0.07 * t.up, up: t.up);
    }

    _Leg knee(double phase) {
      final t = _tread(p, phase, 0.46, 0.5);
      return _Leg(
        z: t.z,
        y: 0.03 * t.up,
        x: 0.02 * t.up,
        kick: 0.05 + 0.1 * t.up,
      );
    }

    return _At(
      armR: hand(0),
      armL: hand(0.5),
      legL: knee(0.96),
      legR: knee(0.46),
      high: 0.955,
      yaw: 4 * _cos(p - 0.2),
      chest: (0, 3 * _cos(p - 0.2), -5 * _cos(p - 0.2)),
      look: 2 + 2 * _cos(2 * p),
    );
  }),
  // On the belly, elbow over elbow, a knee drawn up beside each push.
  'crawlElbows': _Crawl('Crawl on the elbows (loop)', 1.5, 0.46, (p) {
    _Reach elbow(double phase) {
      final t = _tread(p, phase, 0.46, 0.46);
      return _Reach(
        _Arm.elbow,
        0.21 + 0.05 * t.up,
        0.03 + t.z,
        y: 0.07 * t.up,
        up: t.up,
        fore: 32 - 14 * t.up,
      );
    }

    // (drawn up while the other elbow reaches, then pushed straight)
    _Leg leg(double phase) {
      final a = 0.5 - 0.5 * _cos(p + phase), up = a * a;
      return _Leg(
        trail: 12 + 50 * up,
        y: 0.012 * up,
        shin: 6 - 16 * up,
        kick: 0.03 + 0.2 * math.max(0, _sin(p + phase - 0.02)),
      );
    }

    final s = _sin(p + 0.02);
    return _At(
      armR: elbow(0),
      armL: elbow(0.5),
      legL: leg(0.25),
      legR: leg(0.75),
      spine: (-15, 0, -6 * s),
      chest: (-14, 0, -6 * s),
      x: -0.02 * s,
      yaw: 7 * s,
      roll: -6 * s,
      look: 4,
      lookSide: 5 * s,
      tilt: 4 * s,
    );
  }),
  // Pulled along by the arms, the hip and the legs dragging behind.
  'crawlDrag': _Crawl('Drag along by the arms (loop)', 2.4, 0.34, (p) {
    _Reach hand(double phase, double x, double z) {
      final t = _tread(p, phase, 0.3, 0.34);
      return _Reach(
        _Arm.palm,
        x + 0.05 * t.up,
        z + t.z,
        y: 0.07 * t.up,
        up: t.up,
        turn: 24,
        elbowOut: 1.2,
      );
    }

    // (the weight comes forward in a pull after each reach)
    final pull = 0.035 * _sin(2 * p - 0.12);
    final s = _sin(p - 0.1);
    return _At(
      armL: hand(0, 0.22, 0.11),
      armR: hand(0.5, 0.17, 0.07),
      legL: _Leg(trail: 24, shin: -18 + 3 * s, y: 0.05),
      legR: _Leg(trail: -8, shin: 10 + 3 * s),
      z: pull,
      x: 0.02 * s,
      yaw: 12 + 5 * s,
      roll: 17 + 3 * s,
      high: 0.76 + 0.03 * _cos(2 * p - 0.1),
      spine: (-17, -9, -5),
      chest: (-15, -7 + 4 * s, -5 - 4 * s),
      look: 12 + 5 * _cos(2 * p),
      lookSide: 6 * s,
      tilt: -5 * s,
    );
  }),
  // Slow and cat-like: long reaches, the back hollow, a foot flicked up.
  'crawlProwl': _Crawl('Crawl, prowling (loop)', 2.2, 0.62, (p) {
    _Reach hand(double phase) {
      final t = _tread(p, phase, 0.4, 0.62);
      return _Reach(
        _Arm.palm,
        0.1 + 0.07 * t.up,
        0.02 + t.z,
        y: 0.12 * t.up,
        up: t.up,
        turn: 6,
        elbowOut: 0.2,
      );
    }

    _Leg knee(double phase) {
      final t = _tread(p, phase, 0.4, 0.62);
      return _Leg(
        z: t.z,
        x: -0.02 + 0.04 * t.up,
        y: 0.035 * t.up,
        kick: 0.22 * t.up,
      );
    }

    final s = _cos(p - 0.2);
    return _At(
      armR: hand(0),
      armL: hand(0.5),
      legL: knee(0.88),
      legR: knee(0.38),
      high: 0.95,
      x: 0.03 * s,
      yaw: 9 * s,
      spine: (-13, 0, -7 * s),
      chest: (-11, 5 * s, -5 * s),
      look: -2 + 5 * _cos(2 * p),
      lookSide: 9 * s,
      tilt: 7 * s,
    );
  }),
  // Laughing too hard to get up: a fore arm, then a flat hand, the hips
  // high, the head hanging to the side.
  'crawlGiggle': _Crawl('Crawl, laughing (loop)', 1.8, 0.36, (p) {
    final l = _tread(p, 0.5, 0.36, 0.36), r = _tread(p, 0, 0.4, 0.36);
    _Leg knee(double phase) {
      final t = _tread(p, phase, 0.36, 0.36);
      return _Leg(
        z: 0.02 + t.z,
        y: 0.025 * t.up,
        x: 0.03 + 0.02 * t.up,
        tuck: 0.4,
      );
    }

    final laugh = _sin(6 * p), s = _sin(p);
    return _At(
      armL: _Reach(
        _Arm.elbow,
        0.18,
        -0.02 + l.z,
        y: 0.04 * l.up,
        up: l.up,
        fore: 38,
      ),
      armR: _Reach(
        _Arm.palm,
        0.24 + 0.05 * r.up,
        0.24 + r.z,
        y: 0.08 * r.up,
        up: r.up,
        turn: 12,
        elbowOut: 0.9,
      ),
      legL: knee(0.95),
      legR: knee(0.45),
      yaw: 5 * s,
      spine: (2 + 1.5 * laugh, 0, -3 * s),
      chest: (4 + 2 * laugh, -9 + 2 * s, -4 * s),
      look: 40 + 5 * laugh,
      lookSide: -26 + 5 * s,
      tilt: 14 + 4 * s,
    );
  }),
  // At the crowd: each arm thrown out wide and slapped down, the shoulders
  // rolling with it.
  'crawlStage': _Crawl('Crawl at the crowd, big arms (loop)', 1.6, 0.4, (p) {
    _Reach hand(double phase) {
      final t = _tread(p, phase, 0.46, 0.4), s = t.through;
      final wide = math.sin(math.pi * s);
      return _Reach(
        _Arm.palm,
        0.17 + 0.3 * wide,
        0.06 + t.z + 0.08 * wide * s,
        y: 0.34 * wide * wide,
        up: math.min(1, 1.6 * t.up),
        turn: 4,
        elbowOut: 0.9,
      );
    }

    _Leg knee(double phase) {
      final t = _tread(p, phase, 0.3, 0.4);
      return _Leg(z: t.z, y: 0.03 * t.up, x: 0.04 + 0.03 * t.up, tuck: 0.4);
    }

    final s = _sin(p - 0.0);
    return _At(
      armR: hand(0),
      armL: hand(0.5),
      legL: knee(0.8),
      legR: knee(0.3),
      high: 0.92,
      x: 0.035 * s,
      yaw: -6 * s,
      spine: (-8, -6 * s, 4 * s),
      chest: (-10, -14 * s, 5 * s),
      look: 6 + 10 * _cos(2 * p),
      lookSide: -14 * s,
      tilt: -11 * s,
    );
  }),
  // Worn out: elbows and knees, the head going down with every pull.
  'crawlHurt': _Crawl('Crawl, hurt (loop)', 2.6, 0.32, (p) {
    _Reach elbow(double phase) {
      final t = _tread(p, phase, 0.34, 0.32);
      return _Reach(
        _Arm.elbow,
        0.17 + 0.03 * t.up,
        0.02 + t.z,
        y: 0.035 * t.up,
        up: t.up,
        fore: 26,
      );
    }

    _Leg knee(double phase) {
      final t = _tread(p, phase, 0.3, 0.32);
      return _Leg(z: -0.17 + t.z, y: 0.012 * t.up, x: 0.05, tuck: 0.4);
    }

    final s = _sin(p), pull = _cos(2 * p - 0.25);
    return _At(
      armR: elbow(0),
      armL: elbow(0.5),
      legL: knee(0.85),
      legR: knee(0.35),
      z: 0.015 * pull,
      x: -0.02 * s,
      yaw: 5 * s,
      spine: (-4, 0, -4 * s),
      chest: (-4, 0, -4 * s),
      look: 38 + 9 * pull,
      lookSide: 10 * s,
      tilt: 8 * s,
    );
  }),
  // Upright on the knees, shuffling, the fists up at the chest.
  'kneeWalk': _Crawl('Walk on the knees (loop)', 0.7, 0.24, (p) {
    _Leg knee(double phase) {
      final t = _tread(p, phase, 0.48, 0.24);
      return _Leg(z: 0.02 + t.z, y: 0.03 * t.up);
    }

    final s = _cos(p - 0.24), bob = _cos(2 * p);
    _Reach fist(double side) => _Reach(
      _Arm.air,
      0.05 + 0.006 * side * s,
      0.23,
      y: -0.02 + 0.012 * bob + 0.012 * side * s,
      elbowOut: 0.75,
    );
    return _At(
      armL: fist(1),
      armR: fist(-1),
      legL: knee(0.5),
      legR: knee(0),
      trunk: 5,
      x: 0.02 * s,
      yaw: 9 * s,
      spine: (2, -7 * s, 0),
      chest: (2, -5 * s, 2 * s),
      look: 2 + 2 * bob,
      tilt: 3 * s,
    );
  }),
};

/// The crawls as moves. (Their keys say only how long they are: the rest is
/// worked out on each figure, [buildCrawl].)
final crawlMoves = <Move>[
  for (final id in crawlIds)
    () {
      final g = _crawls[id]!;
      return Move(id, g.label, g.cycle, [
        for (final t in [0.0, g.cycle]) (t, {'hips': (g.at(0).trunk, 0, 0)}),
      ]);
    }(),
];

// ------------------------------------------------------- on each figure

Vector3 _unit(Vector3 v) => v.normalized();
Vector3 _square(Vector3 v, Vector3 to) => _unit(v - to * v.dot(to));

/// The turn whose axes are [x] and [y] (square to each other).
Quaternion _axes(Vector3 x, Vector3 y) {
  final z = x.cross(y);
  return Quaternion.fromRotation(
    Matrix4(
      x.x,
      x.y,
      x.z,
      0,
      y.x,
      y.y,
      y.z,
      0,
      z.x,
      z.y,
      z.z,
      0,
      0,
      0,
      0,
      1, //
    ).getRotation(),
  )..normalize();
}

Quaternion _mix(Quaternion a, Quaternion b, double t) {
  final s = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w < 0 ? -1.0 : 1.0;
  double m(double p, double q) => p + (s * q - p) * t;
  return Quaternion(m(a.x, b.x), m(a.y, b.y), m(a.z, b.z), m(a.w, b.w))
    ..normalize();
}

/// [v] turned by [q].
Vector3 _by(Quaternion q, Vector3 v) => q.asRotationMatrix().transformed(v);

/// The part of [q] that turns about [axis].
Quaternion _twist(Quaternion q, Vector3 axis) {
  final d = q.x * axis.x + q.y * axis.y + q.z * axis.z;
  final t = Quaternion(axis.x * d, axis.y * d, axis.z * d, q.w);
  return t.length < 1e-6 ? Quaternion.identity() : (t..normalize());
}

/// How high (metres) each of the figure's joints rides over the floor when
/// what is round it touches.
class _Thick {
  double knee = 0.06, foot = 0.06, palm = 0.05, elbow = 0.05, belly = 0.1;
}

class _Body {
  _Body(this.c) {
    restPose(c);
    final w = _worlds();
    for (final e in w.entries) {
      at[e.key] = e.value.getTranslation();
      turn[e.key] = Quaternion.fromRotation(e.value.getRotation())..normalize();
    }
    for (final e in c.joints.entries) {
      own[e.key] = e.value.rotation.clone();
    }
    for (final child in c.root.children) {
      if (child.skin == null || child.mesh == null) continue;
      final part = child.name.replaceFirst('skin:', '');
      if (part.startsWith('hand') && !child.visible) continue;
      if (part.startsWith('hand') ||
          const {'body', 'hem', 'head', 'skull'}.contains(part)) {
        skins.add(child);
      }
    }
  }
  final Character c;
  final at = <String, Vector3>{};
  final turn = <String, Quaternion>{}, own = <String, Quaternion>{};
  final skins = <Node>[];

  late final size = c.hipsY / c.liftRef;
  double _len(String a, String b) => (at[a]! - at[b]!).length;
  late final thigh = _len('upperLegL', 'lowerLegL');
  late final shin = _len('lowerLegL', 'footL');
  late final upper = _len('upperArmL', 'lowerArmL');
  late final fore = _len('lowerArmL', 'handL');

  final _thicks = <String, _Thick>{};

  Map<String, Matrix4> _worlds() {
    final out = <String, Matrix4>{};
    for (final child in c.root.children) {
      child.visit(Matrix4.identity(), (n, w) {
        if (n.name.isNotEmpty) out[n.name] = w.clone();
      });
    }
    return out;
  }

  /// The corners of its skins by what of it they are: round a knee, a foot
  /// (with the shin down to it), a hand (with the wrist), an elbow, the
  /// belly (with the thighs), the head. (the skin, the corner)
  late final _near = () {
    final near = <String, List<(int, int)>>{};
    final knee = at['lowerLegL']!.y, elbow = at['lowerArmL']!.y;
    for (final (s, n) in skins.indexed) {
      final skin = n.skin!, bind = skin.bindPositions;
      final count = n.mesh!.vertexCount;
      final per = skin.jointIndices.length ~/ count;
      for (var v = 0; v < count; v++) {
        var best = 0;
        for (var k = 1; k < per; k++) {
          if (skin.weights[v * per + k] > skin.weights[v * per + best]) {
            best = k;
          }
        }
        final j = boneAt(skin, v * per + best).name;
        final y = bind[v * 3 + 1], side = j.endsWith('L') ? 'L' : 'R';
        final part = switch (j) {
          'upperLegL' || 'upperLegR' || 'lowerLegL' || 'lowerLegR' =>
            (y - knee).abs() < 0.1 * size
                ? 'knee$side'
                : y < knee
                ? 'shin$side'
                : 'belly',
          'footL' || 'footR' => 'foot$side',
          'handL' || 'handR' => 'hand$side',
          'lowerArmL' ||
          'lowerArmR' => y > elbow - 0.5 * fore ? 'fore$side' : 'wrist$side',
          'hips' || 'spine' || 'chest' => 'belly',
          'head' => 'head',
          _ => null,
        };
        if (part != null) (near[part] ??= []).add((s, v));
      }
    }
    return near;
  }();

  /// The lowest of each part of it as it is posed now.
  double Function(String part) _lows() {
    final nodes = <Node, Matrix4>{};
    for (final child in c.root.children) {
      child.visit(Matrix4.identity(), (n, m) => nodes[n] = m.clone());
    }
    for (final n in skins) {
      n.skin!.update(n.mesh!, nodes[n]!, nodes);
    }
    return (part) {
      var low = double.infinity;
      for (final (s, v) in _near[part] ?? const <(int, int)>[]) {
        low = math.min(low, skins[s].mesh!.positions[v * 3 + 1]);
      }
      return low;
    };
  }

  /// How much higher each hand, foot, knee and elbow goes than it is keyed,
  /// a part of the loop at a time, so that none dips into the floor on its
  /// way ([_steps] of them).
  static const _steps = 24;
  final _clears = <String, Map<String, List<double>>>{};

  void _clear(String id, _Thick t) {
    final by = _clears[id] = {
      for (final part in const ['hand', 'foot', 'knee', 'elbow'])
        for (final s in const ['L', 'R']) '$part$s': List.filled(_steps, 0.0),
      // (the head is held up out of it instead: degrees)
      'head': List.filled(_steps, 0.0),
    };
    double ring(List<double> v, int i) => v[(i % _steps + _steps) % _steps];
    for (var pass = 0; pass < 3; pass++) {
      final need = {for (final k in by.keys) k: List.filled(_steps, 0.0)};
      for (var i = 0; i < _steps; i++) {
        pose(id, i / _steps, t);
        final low = _lows();
        final face = 0.012 * size - low('head');
        if (face > 0) need['head']![i] = face / (0.14 * size) / _k;
        for (final s in const ['L', 'R']) {
          void see(String part, List<String> of) {
            final y = of.map(low).reduce(math.min);
            if (y < 0) need['$part$s']![i] = -y;
          }

          see('hand', ['hand$s', 'wrist$s']);
          see('foot', ['foot$s', 'shin$s']);
          see('knee', ['knee$s']);
          see('elbow', ['fore$s']);
        }
      }
      for (final e in by.entries) {
        final v = need[e.key]!;
        if (v.reduce(math.max) < 0.001) continue;
        // (as much as it needs, eased in and out over its neighbours)
        final most = [
          for (var i = 0; i < _steps; i++)
            [ring(v, i - 1), v[i], ring(v, i + 1)].reduce(math.max),
        ];
        by[e.key] = [
          for (var i = 0; i < _steps; i++)
            e.value[i] +
                (ring(most, i - 1) + 2 * most[i] + ring(most, i + 1)) / 4,
        ];
      }
    }
  }

  /// How much higher [part] goes [p] of the loop on.
  double _over(String id, String part, double p) {
    final v = _clears[id]?[part];
    if (v == null) return 0;
    final x = p % 1.0 * _steps, i = x.floor(), f = x - i;
    return v[i % _steps] * (1 - f) + v[(i + 1) % _steps] * f;
  }

  /// How thick it is where it touches in crawl [id].
  _Thick thick(String id) => _thicks[id] ??= () {
    final g = _crawls[id]!, t = _Thick();
    for (var pass = 0; pass < 4; pass++) {
      _settleKnees(id, t);
      final low = <String, double>{};
      for (var i = 0; i < 12; i++) {
        final f = g.at(i / 12);
        pose(id, i / 12, t);
        final lowest = _lows();
        void see(String as, String part) =>
            low[as] = math.min(low[as] ?? double.infinity, lowest(part));

        for (final (side, leg, arm) in [
          ('L', f.legL, f.armL),
          ('R', f.legR, f.armR),
        ]) {
          if (leg.y < 1e-6) see('knee', 'knee$side');
          if (leg.kick < 1e-6) see('foot', 'foot$side');
          if (arm.up > 0 || arm.y > 0) continue;
          if (arm.kind == _Arm.palm) see('palm', 'hand$side');
          if (arm.kind == _Arm.elbow) see('elbow', 'fore$side');
        }
        if (f.legL.trail != null) see('belly', 'belly');
      }
      t
        ..knee -= low['knee'] ?? 0
        ..foot -= low['foot'] ?? 0
        ..palm -= low['palm'] ?? 0
        ..elbow -= low['elbow'] ?? 0
        ..belly -= low['belly'] ?? 0;
    }
    _clear(id, t);
    return t;
  }();

  /// Puts the figure's joints as crawl [id] has them [p] (0 to 1) of the
  /// loop on.
  void pose(String id, double p, _Thick t) {
    final f = _crawls[id]!.at(p % 1.0);
    final legs = {'L': f.legL, 'R': f.legR}, arms = {'L': f.armL, 'R': f.armR};
    const sides = {'L': 1.0, 'R': -1.0};
    final half = (at['upperLegL']!.x - at['upperLegR']!.x) / 2;
    final lying = f.legL.trail != null;

    // The hips: over the knees that are down, tipped by the one that is
    // lifted; or lying.
    final yaw = f.yaw * _k;
    var roll = f.roll * _k, high = t.belly;
    final middle = Vector3(f.x * size, 0, f.z * size);
    Vector3 joint(double s) =>
        middle +
        Vector3(
              math.cos(yaw) * math.cos(roll),
              math.sin(roll),
              -math.sin(yaw) * math.cos(roll),
            ) *
            (s * half);
    final knees = {
      for (final e in legs.entries)
        e.key: Vector3(
          sides[e.key]! * (half + e.value.x * size),
          t.knee + e.value.y * size + _over(id, 'knee${e.key}', p),
          e.value.z * size - (_kneesBack[id] ?? 0),
        ),
    };
    if (!lying) {
      for (var k = 0; k < 8; k++) {
        double need(String s) {
          final d = joint(sides[s]!) - knees[s]!;
          return knees[s]!.y +
              math.sqrt(
                math.max(0.02 * thigh, thigh * thigh - d.x * d.x - d.z * d.z),
              );
        }

        final l = need('L'), r = need('R');
        roll = math.asin(((l - r) / (2 * half)).clamp(-0.24, 0.24));
        // (more than the hips can tip: on the knee that is lower)
        middle.y = math.min(
          l - half * math.sin(roll),
          r + half * math.sin(roll),
        );
      }
      high = middle.y;
    } else {
      // (the belly is what lies there, not the joints)
      high = t.belly + half * math.sin(roll).abs() * 0.4;
    }
    middle.y = high;

    // The trunk, leaned until the shoulders are where the arms hold them.
    final z0 = Vector3(0, 0, 1), x0 = Vector3(1, 0, 0), y0 = Vector3(0, 1, 0);
    final off = {
      for (final (a, b) in const [
        ('spine', 'hips'), ('chest', 'spine'), ('neck', 'chest'), //
        ('head', 'neck'), ('upperArmL', 'chest'), ('upperArmR', 'chest'),
        ('upperLegL', 'hips'), ('upperLegR', 'hips'),
      ])
        a: at[a]! - at[b]!,
    };
    final hip = (off['upperLegL']! + off['upperLegR']!) * 0.5;
    late Quaternion qHips, qSpine, qChest;
    late Vector3 pHips, pChest;
    final shoulder = <String, Vector3>{};
    void lean(double pitch, double twist) {
      qHips =
          Quaternion.axisAngle(z0, roll) *
          Quaternion.axisAngle(y0, yaw) *
          Quaternion.axisAngle(x0, pitch * _k);
      qSpine = qHips * euler(f.spine.$1, f.spine.$2 + twist * 0.4, f.spine.$3);
      qChest = qSpine * euler(f.chest.$1, f.chest.$2 + twist * 0.6, f.chest.$3);
      pHips = middle - _by(qHips, hip);
      pChest = pHips + _by(qHips, off['spine']!) + _by(qSpine, off['chest']!);
      for (final s in sides.keys) {
        shoulder[s] = pChest + _by(qChest, off['upperArm$s']!);
      }
    }

    final elbows = [
      for (final s in sides.keys)
        if (arms[s]!.kind == _Arm.elbow) s,
    ];
    final air = arms['L']!.kind == _Arm.air;
    // (where the shoulders are in the middle of it all: the hands' and the
    // elbows' spots are measured from there, or they would slide)
    final base = air ? 0.0 : _shoulderZ(id, t);
    Vector3 spot(String s) {
      final a = arms[s]!;
      return Vector3(
        sides[s]! * a.x * size,
        (a.kind == _Arm.elbow
                ? t.elbow + _over(id, 'elbow$s', p)
                : t.palm + _over(id, 'hand$s', p)) +
            a.y * size,
        base + a.z * size,
      );
    }

    // How high arm [s] has its shoulder.
    double held(String s) {
      final a = arms[s]!, d = shoulder[s]! - spot(s);
      if (a.kind == _Arm.elbow) {
        final flat = math.min(d.x * d.x + d.z * d.z, 0.72 * upper * upper);
        return spot(s).y + math.sqrt(upper * upper - flat);
      }
      return t.palm + f.high * (upper + fore);
    }

    var pitch = f.trunk, twist = 0.0;
    lean(pitch, twist);
    if (!air) {
      for (var k = 0; k < 14; k++) {
        if (elbows.length == 2) {
          final want = held('L') - held('R');
          final is_ = shoulder['L']!.y - shoulder['R']!.y;
          final wide = (shoulder['L']! - shoulder['R']!).length;
          // (lying down, a turn about the back's own line tips them)
          twist = (twist + 0.8 * (want - is_) / wide / _k).clamp(-26.0, 26.0);
          lean(pitch, twist);
        }
        final on = elbows.isEmpty ? sides.keys.toList() : elbows;
        final want = on.map(held).reduce((a, b) => a + b) / on.length;
        final is_ =
            on.map((s) => shoulder[s]!.y).reduce((a, b) => a + b) / on.length;
        final far = math.max(
          0.12 * size,
          (shoulder['L']! + shoulder['R']!).z / 2 - pHips.z,
        );
        pitch = (pitch + 0.8 * (is_ - want) / far / _k).clamp(20.0, 125.0);
        lean(pitch, twist);
      }
    }
    _pitch = pitch;
    final j = c.joints;
    void put(String name, Quaternion parent, Quaternion world) =>
        j[name]!.rotation = (parent.conjugated() * world)..normalize();
    j['hips']!
      ..position = pHips
      ..rotation = qHips;
    put('spine', qHips, qSpine);
    put('chest', qSpine, qChest);
    // (the face to where it looks, as far as a neck goes)
    final leaned = math.asin(_by(qChest, z0).y.clamp(-1.0, 1.0)) / -_k;
    final back = (f.look - _over(id, 'head', p) - leaned).clamp(-78.0, 60.0);
    j['neck']!.rotation = euler(back * 0.45, f.lookSide * 0.4, f.tilt * 0.4);
    j['head']!.rotation = euler(back * 0.55, f.lookSide * 0.6, f.tilt * 0.6);

    // The legs.
    for (final e in legs.entries) {
      final s = e.key, sg = sides[s]!, l = e.value;
      final a = joint(sg);
      late Vector3 b;
      if (l.trail case final trail?) {
        final dy = (a.y - t.knee - l.y * size - _over(id, 'knee$s', p)).clamp(
          -0.9 * thigh,
          0.9 * thigh,
        );
        final flat = math.sqrt(thigh * thigh - dy * dy), w = trail * _k;
        b = a + Vector3(sg * math.sin(w) * flat, -dy, -math.cos(w) * flat);
      } else {
        // (what the lean of the hips does not take up, the knee goes out)
        final want = knees[s]!, dy = a.y - want.y, dz = a.z - want.z;
        final x = math.sqrt(math.max(0.0, thigh * thigh - dy * dy - dz * dz));
        b = Vector3(a.x + sg * x, want.y, want.z);
        // (inside of the joint rather than out, if that is where it is)
        if ((want.x - a.x) * sg < 0) b.x = a.x - sg * x;
        b = a + _unit(b - a) * thigh;
      }
      final toes = l.tuck;
      final foot = t.foot + l.kick * size + _over(id, 'foot$s', p);
      final dy = (foot - b.y).clamp(-0.9 * shin, 0.9 * shin);
      final flat = math.sqrt(shin * shin - dy * dy), w = l.shin * _k;
      final to = b + Vector3(sg * math.sin(w) * flat, dy, -math.cos(w) * flat);
      final front = lying ? Vector3(0, -1, 0) : z0;
      final d1 = _unit(b - a), d2 = _unit(to - b);
      final hinge = _hinge(a, b, to, front, 1);
      final up = _axes(_square(hinge, d1), -d1) * turn['upperLeg$s']!;
      final low = _axes(_square(hinge, d2), -d2) * turn['lowerLeg$s']!;
      put('upperLeg$s', qHips, up);
      put('lowerLeg$s', up, low);
      // (laid back as far as an ankle goes, or standing on its toes)
      final bend = 34 + (96 - 34) * toes;
      final side = _square(hinge, d2);
      final point = _by(Quaternion.axisAngle(side, -bend * _k), d2);
      final sole = _square(d2, point);
      put(
        'foot$s',
        low,
        _axes(sole.cross(point), sole) *
            _axes(Vector3(0, -1, 0).cross(z0), Vector3(0, -1, 0)).conjugated() *
            turn['foot$s']!,
      );
    }

    // The arms.
    for (final e in arms.entries) {
      final s = e.key, sg = sides[s]!, r = e.value;
      final a = shoulder[s]!;
      late Vector3 b, to;
      if (r.kind == _Arm.elbow) {
        b = a + _unit(spot(s) - a) * upper;
        final wrist = t.elbow + 0.05 * size * r.up + _over(id, 'hand$s', p);
        final dy = (wrist - b.y).clamp(-0.6 * fore, 0.6 * fore);
        final flat = math.sqrt(fore * fore - dy * dy), w = r.fore * _k;
        to = b + Vector3(-sg * math.sin(w) * flat, dy, math.cos(w) * flat);
      } else {
        final goal = r.kind == _Arm.air
            ? pChest + _by(qChest, Vector3(sg * r.x, r.y, r.z) * size)
            : spot(s);
        var d = goal - a;
        final most = 0.992 * (upper + fore), least = 0.35 * (upper + fore);
        if (d.length > most) d = _unit(d) * most;
        if (d.length < least) d = _unit(d) * least;
        to = a + d;
        final n = d.length;
        final along = (upper * upper - fore * fore + n * n) / (2 * n);
        final out = math.sqrt(math.max(0, upper * upper - along * along));
        final way = _unit(
          (r.kind == _Arm.air ? Vector3(0, -1, -0.2) : Vector3(0, 0.2, -1)) +
              Vector3(sg * r.elbowOut, 0, 0),
        );
        b = a + _unit(d) * along + _square(way, _unit(d)) * out;
      }
      final d1 = _unit(b - a), d2 = _unit(to - b);
      final hinge = _hinge(
        a,
        b,
        to,
        Vector3(sg * r.elbowOut, r.kind == _Arm.air ? -1 : 0, -1),
        -1,
      );
      final up = _axes(_square(hinge, d1), -d1) * turn['upperArm$s']!;
      var low = _axes(_square(hinge, d2), -d2) * turn['lowerArm$s']!;
      final hang = low * own['hand$s']!;
      var hand = hang;
      if (r.kind == _Arm.palm) {
        final w = r.turn * _k, down = Vector3(0, -1, 0);
        final fingers = Vector3(-sg * math.sin(w), 0, math.cos(w));
        // (a hand is made a little curled: as its own finger tips lie from
        // its wrist, nearly level)
        final tips = _tips(s), palm = Vector3(-sg, 0, 0);
        final level = _unit(fingers + down * 0.1);
        final flat =
            _axes(level, _square(down, level)) *
            _axes(tips, _square(palm, tips)).conjugated() *
            turn['hand$s']!;
        hand = _mix(flat, hang, 0.55 * r.up);
        // (half of the turn to lay it flat is the fore arm's)
        final by = (hand * hang.conjugated())..normalize();
        final about = _twist(by, d2);
        low = (_mix(Quaternion.identity(), about, 0.6) * low)..normalize();
      }
      put('upperArm$s', qChest, up);
      put('lowerArm$s', up, low);
      put('hand$s', low, hand);
    }
  }

  /// How far behind the hips the knees go in a crawl (metres): short arms
  /// would tip the trunk nose down under hips held high, so those lie lower.
  final _kneesBack = <String, double>{};
  double _pitch = 0;

  void _settleKnees(String id, _Thick t) {
    final g = _crawls[id]!.at(0);
    if (g.legL.trail != null || g.armL.kind == _Arm.air) return;
    for (var step = 0; step < 12; step++) {
      var most = 0.0;
      for (var i = 0; i < 8; i++) {
        pose(id, i / 8, t);
        most += _pitch / 8;
      }
      if (most <= _steepest) return;
      _kneesBack[id] = (_kneesBack[id] ?? 0) + 0.025 * size;
    }
  }

  /// The most the trunk leans (degrees, 90 level).
  static const _steepest = 105.0;

  final _tipsOf = <String, Vector3>{};

  /// The way from the wrist to the finger tips of hand [s], at rest.
  Vector3 _tips(String s) => _tipsOf[s] ??= () {
    final wrist = at['hand$s']!, all = <Vector3>[];
    for (final n in skins) {
      final skin = n.skin!, bind = skin.bindPositions;
      final per = skin.jointIndices.length ~/ n.mesh!.vertexCount;
      for (var v = 0; v < n.mesh!.vertexCount; v++) {
        var best = 0;
        for (var k = 1; k < per; k++) {
          if (skin.weights[v * per + k] > skin.weights[v * per + best]) {
            best = k;
          }
        }
        if (boneAt(skin, v * per + best).name != 'hand$s') continue;
        all.add(Vector3(bind[v * 3], bind[v * 3 + 1], bind[v * 3 + 2]) - wrist);
      }
    }
    if (all.length < 8) return Vector3(0, -1, 0);
    all.sort((a, b) => a.y.compareTo(b.y));
    final far = all.take(math.max(4, all.length ~/ 8));
    final sum = far.fold(Vector3.zero(), (a, b) => a + b);
    // (never more than a mitt's thumb would pull it)
    final way = _unit(sum);
    return way.y < -0.8 ? way : Vector3(0, -1, 0);
  }();

  /// The axis a knee ([way] 1) or an elbow (-1) bends about, with the
  /// joint at [b]; [front]: where it points when the limb is straight.
  Vector3 _hinge(Vector3 a, Vector3 b, Vector3 to, Vector3 front, double way) {
    final line = _unit(to - a);
    final off = (b - a) - line * (b - a).dot(line);
    final bent = (off.length / (0.12 * size)).clamp(0.0, 1.0);
    final f =
        _square(front, line) * (1 - bent) +
        (off.length < 1e-6 ? Vector3.zero() : _unit(off) * bent);
    // (a knee points where the leg is bent to, an elbow too)
    final at = _square(f, line);
    return way > 0 ? at.cross(line) : line.cross(at);
  }

  final _bases = <String, double>{};
  bool _finding = false;

  /// How far ahead of the hips the shoulders are in the middle of [id].
  double _shoulderZ(String id, _Thick t) {
    if (_finding) return _bases[id] ?? 0.24 * size;
    // (found with the hands where they last were, until it holds still)
    _finding = true;
    var z = _bases[id] ?? 0.24 * size;
    for (var pass = 0; pass < 2; pass++) {
      _bases[id] = z;
      var sum = 0.0;
      for (var i = 0; i < 8; i++) {
        pose(id, i / 8, t);
        final w = _worlds();
        sum +=
            w['upperArmL']!.getTranslation().z +
            w['upperArmR']!.getTranslation().z;
      }
      z = sum / 16;
    }
    _finding = false;
    return _bases[id] = z;
  }
}

final _bodies = Expando<_Body>();

/// [c] measured, once for the hands it has on.
_Body _bodyOf(Character c) {
  final had = _bodies[c];
  if (had != null && had.skins.every(c.root.children.contains)) return had;
  return _bodies[c] = _Body(c);
}

/// The clip of crawl [m] on [c].
AnimationClip buildCrawl(Move m, Character c) {
  final was = {
    for (final e in c.joints.entries) e.key: e.value.rotation.clone(),
  };
  final hips = c.joints['hips']!, at = hips.position.clone();
  final body = _bodyOf(c), t = body.thick(m.id);
  body._bases[m.id] = body._shoulderZ(m.id, t);
  body._finding = true;
  final n = (m.duration * 60).round();
  final times = Float32List.fromList([
    for (var i = 0; i <= n; i++) m.duration * i / n,
  ]);
  final values = {
    for (final e in c.joints.entries)
      if (body.own.containsKey(e.key)) e.value: Float32List((n + 1) * 4),
  };
  final moves = Float32List((n + 1) * 3);
  restPose(c);
  for (var i = 0; i <= n; i++) {
    body.pose(m.id, (i % n) / n, t);
    for (final e in values.entries) {
      var q = e.key.rotation;
      if (i > 0) {
        final o = e.value;
        final k = i * 4 - 4;
        if (q.x * o[k] + q.y * o[k + 1] + q.z * o[k + 2] + q.w * o[k + 3] < 0) {
          q = Quaternion(-q.x, -q.y, -q.z, -q.w);
        }
      }
      e.value.setAll(i * 4, [q.x, q.y, q.z, q.w]);
    }
    final p = hips.position;
    moves.setAll(i * 3, [p.x, p.y, p.z]);
  }
  body._finding = false;
  for (final e in was.entries) {
    c.joints[e.key]!.rotation = e.value;
  }
  hips.position = at;
  return AnimationClip(
    m.id,
    [
      for (final e in values.entries)
        Channel(e.key, AnimPath.rotation, times, e.value),
      Channel(hips, AnimPath.translation, times, moves),
    ],
    duration: m.duration,
    loop: true,
  );
}

/// The numbers a game needs of crawl [id] on [rig] (EXPORTS.md): how fast
/// its root goes.
Map<String, Object>? crawlExtras(String id, Character rig) {
  final g = _crawls[id];
  if (g == null) return null;
  final v = g.stride / g.cycle * (rig.hipsY / rig.liftRef);
  return {'rootSpeed': (v * 10000).round() / 10000};
}
