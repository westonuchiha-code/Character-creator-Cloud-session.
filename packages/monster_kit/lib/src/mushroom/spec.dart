/// A walking mushroom design turned into sizes and shapes, in metres,
/// standing at rest (the ground at y = 0, facing +Z): the stem that is
/// its body, the cap, the legs under it, arms, eyes, and what hangs from
/// it. Every part is placed from what it sits on and then given the room
/// it needs: the stem grows a neck under a cap that hangs low, so the rim
/// never covers the eyes, a collar or a veil's hem; a stem too wide for a
/// small cap narrows to it; eyes spread to the size they are; arms hang
/// far enough out to clear a bulging stem, a skirt and the ground. So
/// every part fits every other.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:item_kit/item_kit.dart' show mushCapOutline;

import '../design.dart';
import '../registry.dart';

const _deg = math.pi / 180;

/// A point at radius [r], angle [a] round the stem (0 the front, +Z;
/// pi/2 its left, +X), height [y].
Vector3 mushAt(double r, double a, double y) =>
    Vector3(r * math.sin(a), y, r * math.cos(a));

/// One leg: pair [pair] (0 at the front), on [side] (1 its left, +X),
/// from [hip] down thigh [l1] and shin [l2] to an ankle [footH] above
/// the ground, its foot pointing along [toe], its knee bending toward
/// [pole].
class MushLeg {
  MushLeg({
    required this.pair,
    required this.side,
    required this.hip,
    required this.l1,
    required this.l2,
    required this.radius,
    required this.footLength,
    required this.footH,
    required this.footWidth,
    required this.toe,
    required this.pole,
    required this.restFoot,
  });
  final int pair, side;
  final Vector3 hip, toe, pole;
  final double l1, l2, radius, footLength, footH, footWidth;

  /// The ground under its ankle at rest.
  final Vector3 restFoot;

  String get suffix => '${side > 0 ? 'L' : 'R'}${pair + 1}';
  double get total => l1 + l2;
  Vector3 get restAnkle => restFoot + Vector3(0, footH, 0);
}

/// [v] turned by [q], the way a node with that rotation turns it.
Vector3 mushTurned(Quaternion q, Vector3 v) =>
    q.asRotationMatrix().transformed(v.clone());

/// How an arm is held: [raise] out and up from hanging (radians), [swing]
/// forward, [bend] at the elbow (forward).
class ArmPose {
  const ArmPose({this.raise = 0, this.swing = 0, this.bend = 0});
  final double raise, swing, bend;

  static const rest = ArmPose();

  ArmPose lerp(ArmPose o, double t) => ArmPose(
    raise: raise + (o.raise - raise) * t,
    swing: swing + (o.swing - swing) * t,
    bend: bend + (o.bend - bend) * t,
  );
}

/// One arm: from [shoulder] an upper arm [l1] and a forearm [l2], hanging
/// [restOut] out from straight down, to a hand of [handR].
class MushArm {
  MushArm({
    required this.side,
    required this.shoulder,
    required this.l1,
    required this.l2,
    required this.radius,
    required this.handR,
    required this.reach,
    required this.restOut,
  });
  final int side;
  final Vector3 shoulder;
  final double l1, l2, radius, handR;

  /// How far past the wrist its hand or fingers go.
  final double reach;
  double restOut;

  String get suffix => side > 0 ? 'L' : 'R';

  /// The way it hangs at rest.
  Vector3 get restDir =>
      Vector3(side * math.sin(restOut), -math.cos(restOut), 0);

  /// The upper arm's and the forearm's turns for [p] (in the stem's
  /// frame).
  (Quaternion, Quaternion) turns(ArmPose p) => (
    Quaternion.axisAngle(Vector3(1, 0, 0), -p.swing) *
        Quaternion.axisAngle(Vector3(0, 0, 1), side * p.raise),
    Quaternion.axisAngle(Vector3(1, 0, 0), -p.bend),
  );

  /// Elbow, wrist and the hand's middle for [p] (the stem's frame, at
  /// rest: world).
  (Vector3, Vector3, Vector3) points(ArmPose p) {
    final (a, f) = turns(p);
    final d = restDir;
    final elbow = shoulder + mushTurned(a, d) * l1;
    final fd = mushTurned(a * f, d);
    final wrist = elbow + fd * l2;
    return (elbow, wrist, wrist + fd * (handR * 0.8));
  }
}

/// An eye: a dome at [at] looking along [normal]; on the cap, or on the
/// stem ([onCap]).
class MushEye {
  MushEye(
    this.at,
    this.normal,
    this.radius, {
    this.onCap = false,
    this.bulging = false,
  });
  final Vector3 at, normal;
  final double radius;
  final bool onCap;

  /// Wider than the stem lets it sit in: it stands out of it.
  final bool bulging;
}

/// What a leg type is, for a mushroom one unit big.
class _LegKind {
  const _LegKind(
    this.l1,
    this.l2,
    this.radius,
    this.footLength,
    this.footH,
    this.footWidth,
  );
  final double l1, l2, radius, footLength, footH, footWidth;
}

const _legKinds = <String, _LegKind>{
  'stubby': _LegKind(0.2, 0.18, 0.105, 0.34, 0.11, 0.2),
  'lanky': _LegKind(0.5, 0.5, 0.055, 0.26, 0.07, 0.13),
  'stompers': _LegKind(0.26, 0.26, 0.13, 0.44, 0.17, 0.28),
  'roots': _LegKind(0.36, 0.5, 0.11, 0.13, 0.16, 0.1),
  'spider': _LegKind(0.52, 0.72, 0.062, 0.16, 0.14, 0.08),
};

class _ArmKind {
  const _ArmKind(this.l1, this.l2, this.radius, this.hand);
  final double l1, l2, radius, hand;
}

const _armKinds = <String, _ArmKind>{
  'nubs': _ArmKind(0.13, 0.1, 0.085, 0.1),
  'noodle': _ArmKind(0.4, 0.4, 0.045, 0.085),
  'mitts': _ArmKind(0.27, 0.25, 0.07, 0.2),
  'twigs': _ArmKind(0.34, 0.38, 0.05, 0.085),
  'caps': _ArmKind(0.28, 0.28, 0.05, 0.15),
  'bramble': _ArmKind(0.34, 0.42, 0.115, 0.15),
  'heavy': _ArmKind(0.4, 0.44, 0.085, 0.16),
};

/// A stem's outline for a mushroom one unit big: (how far up it, its
/// radius), and how tall it is.
(List<(double, double)>, double) _stemOutline(String kind) => switch (kind) {
  'slender' => (
    const [(0, .22), (.1, .25), (.5, .22), (.8, .2), (1, .19)],
    1.35,
  ),
  'bulb' => (
    const [(0, .36), (.14, .56), (.32, .54), (.55, .34), (.8, .28), (1, .26)],
    1.0,
  ),
  'cup' => (const [(0, .3), (.3, .3), (.65, .27), (.8, .26), (1, .25)], 1.15),
  'shaggy' => (const [(0, .32), (.1, .35), (.5, .32), (.8, .3), (1, .29)], 1.1),
  'tubby' => (
    const [(0, .34), (.18, .56), (.42, .6), (.7, .48), (.85, .4), (1, .36)],
    0.9,
  ),
  _ => (const [(0, .40), (.12, .43), (.45, .40), (.8, .35), (1, .33)], 1.0),
};

/// A cap's width for a mushroom one unit big.
double _capRadius(String kind) => switch (kind) {
  'flat' => 1.15,
  'bell' => 0.8,
  'cone' => 0.78,
  'umbrella' => 1.3,
  'wavy' => 1.15,
  'funnel' => 0.95,
  'morel' => 0.55,
  'puffball' => 0.78,
  'shaggy' => 0.9,
  'torn' => 1.12,
  'witch' => 1.1,
  _ => 1.0,
};

/// A cap's top from the apex to the rim and its underside from the lip
/// inward, in cap radii, the stem's top at height 0: the mushroom
/// maker's, and two of this kind's own (a ball, a shaggy mop).
(List<(double, double)>, List<(double, double)>) _capOutline(
  String kind,
) => switch (kind) {
  'puffball' => (
    const [
      (0, 1.56),
      (.42, 1.47),
      (.78, 1.22),
      (.98, .86),
      (.96, .48),
      (.76, .16),
      (.5, .0),
    ],
    const [(.44, -.03)],
  ),
  'shaggy' => (
    const [(0, .78), (.35, .72), (.66, .54), (.9, .26), (1, -.04), (.97, -.3)],
    const [(.86, -.34), (.5, -.14)],
  ),
  'torn' => (
    const [(0, .66), (.28, .61), (.58, .47), (.84, .24), (1, -.02)],
    const [(.92, -.03), (.52, .1)],
  ),
  'witch' => (
    const [(0, 1.36), (.14, 1.2), (.27, .88), (.42, .5), (.6, .22), (1, .02)],
    const [(.93, -.04), (.45, .06)],
  ),
  _ => mushCapOutline(kind),
};

/// Everything about one walking mushroom, in metres, at rest.
class MushroomSpec {
  MushroomSpec(MonsterDesign raw) : design = MonsterKit.repair(raw) {
    final t = MonsterKit.of('mushroom')!;
    String p(String id) => t.slot(id)!.valueIn(design);
    cap = p('cap');
    pattern = p('pattern');
    under = p('under');
    stem = p('stem');
    legKind = p('legs');
    armKind = p('arms');
    eyeKind = p('eyes');
    mouth = p('mouth');
    ring = p('ring');
    drips = p('drips');
    topper = p('topper');
    thorns = p('thorns');
    growth = p('growth');
    finish = p('finish');
    glow = p('glow') == 'on';
    legCount = int.parse(p('legCount'));
    colors = {for (final c in t.channels) c.id: c.valueIn(design)};
    size = _z('size');
    // (Laid out one unit big to find how tall it stands, then to size.)
    _layout(1);
    _layout(size / height);
  }

  final MonsterDesign design;
  late final String cap, pattern, under, stem, legKind, armKind, eyeKind;
  late final String mouth, ring, drips, topper, thorns, growth, finish;
  late final bool glow;
  late final int legCount;
  late final Map<String, int> colors;

  /// How tall it stands, cap and all (what on the cap not counted).
  late final double size;

  double _z(String id) =>
      MonsterKit.of('mushroom')!.slider(id)!.valueIn(design);

  /// Its unit: every length is a share of it.
  double u = 1;

  /// The top of its cap at rest.
  double height = 1;

  // ---------------------------------------------------------------- stem

  /// The stem's foot (the body joint), the arms' height (the stem joint)
  /// and its top (the cap joint).
  double y0 = 0, yMid = 0, yTop = 0;

  /// Its lowest point (under the foot's rounded end).
  double yLow = 0;

  /// The stem's outline from its foot to its top: (height, radius).
  List<(double, double)> stemRings = const [];

  /// Where the stem was before a neck was added.
  double stemHeight = 0;

  /// The eyes' and the mouth's height, and the stem's radius there.
  double yEye = 0, yMouth = 0;

  /// A collar's top and a skirt's top (null: none).
  double? yCollar, ySkirt;
  double skirtLength = 0;

  /// The cup at the foot's rim height (null: none).
  double? yCup;

  bool get hasArms => armKind != 'none';

  /// Whether its knees stand up over its hips and its feet far out.
  bool get crawls => legKind == 'roots' || legKind == 'spider';

  /// The stem's radius at height [y] (its foot's below it, its top's
  /// above).
  double stemR(double y) {
    final r = stemRings;
    if (y <= r.first.$1) return r.first.$2;
    for (var i = 0; i + 1 < r.length; i++) {
      if (y <= r[i + 1].$1) {
        final k = (y - r[i].$1) / math.max(1e-9, r[i + 1].$1 - r[i].$1);
        return r[i].$2 + (r[i + 1].$2 - r[i].$2) * k;
      }
    }
    return r.last.$2;
  }

  /// How far out the body reaches at height [y]: the stem, and a skirt
  /// or a cup round it (0 below its foot and above its top).
  double bodyR(double y) {
    if (y < yLow || y > yTop) return 0;
    var r = stemR(y);
    final s = ySkirt;
    if (s != null && y <= s && y >= s - skirtLength) {
      r += 0.2 * u * ((s - y) / skirtLength) + 0.01 * u;
    }
    final c = yCup;
    if (c != null && y <= c + 0.02 * u) {
      r = math.max(r, stemR(y0) + 0.17 * u * ((y - y0) / (c - y0)).clamp(0, 1));
    }
    return r;
  }

  /// The way out of the stem's surface at height [y], angle [a].
  Vector3 stemNormal(double y, double a) {
    final d = 0.02 * u;
    final slope = (stemR(y + d) - stemR(y - d)) / (2 * d);
    return (mushAt(1, a, 0) - Vector3(0, slope, 0)).normalized();
  }

  /// A corner of the stem at [y]'s weights: the foot, the middle and the
  /// cap's joints.
  Map<String, double> stemWeights(double y) {
    if (y <= y0) return const {'body': 1};
    if (y >= yTop) return const {'neck': 1};
    if (y < yMid) {
      final k = (y - y0) / (yMid - y0);
      return {'body': 1 - k, 'stem': k};
    }
    final k = (y - yMid) / (yTop - yMid);
    return {'stem': 1 - k, 'neck': k};
  }

  // ----------------------------------------------------------------- cap

  /// The cap's radius, and how far it is tipped back (radians).
  double capR = 1, capTilt = 0;

  /// The cap's top from the apex to the rim and its underside from the
  /// lip in to the stem: (radius, height above the cap joint), before it
  /// is tipped.
  List<(double, double)> capTop = const [], capUnder = const [];

  /// How far along the top each of its rings is (0 the apex, 1 the rim).
  List<double> capAlong = const [];

  /// How many sides the cap has, and how many times its rim rises and
  /// falls (a wavy cap).
  int capSides = 12;
  int get capWaves => cap == 'wavy' ? 4 : 0;

  /// How far a torn rim's longest strip hangs, in cap radii.
  static const tornHang = 0.22;

  Vector3 get capJoint => Vector3(0, yTop, 0);

  Vector3 _tip(Vector3 p) {
    final c = math.cos(-capTilt), s = math.sin(-capTilt);
    return Vector3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
  }

  /// A point of the cap at ([r], [y]) of its outline, angle [a], [t]
  /// along its top (a wavy rim rises and falls more toward the rim), as
  /// it stands (world).
  Vector3 capPoint(double r, double y, double a, double t) {
    var yy = y, rr = r;
    if (capWaves > 0) {
      final w = math.sin(capWaves * a + 0.6);
      yy += 0.13 * capR * w * t * t * t;
      rr *= 1 + 0.05 * w * t * t;
    }
    if (cap == 'torn') {
      // Strips between tears: every other corner hangs, some far, some
      // not; a tear runs up between.
      final x = (a / (2 * math.pi) * capSides + capSides / 2) % 2;
      final hang = 1 - (x - 1).abs();
      final far = 0.62 + 0.38 * math.sin(3 * a + 0.9);
      final e = math.min(t, r / capTop.last.$1);
      final k = e * e * e;
      yy -= tornHang * capR * hang * far * k;
      rr *= 1 - 0.17 * (1 - hang) * k * e;
    }
    final at = mushAt(rr, a, yy);
    if (cap == 'witch' && t < 0.6) {
      // Its point leans back and to one side, and hooks over at the end.
      final k = 1 - t / 0.6;
      at.z -= 0.34 * capR * k * k;
      at.x += 0.2 * capR * k * k * k;
      at.y -= 0.16 * capR * k * k * k * k;
    }
    return _tip(at) + capJoint;
  }

  /// The top's surface [t] along it (0 the apex, 1 the rim), angle [a].
  Vector3 capAt(double t, double a) {
    final tt = t.clamp(0.0, 1.0);
    var i = 0;
    while (i + 2 < capAlong.length && capAlong[i + 1] < tt) {
      i++;
    }
    final k =
        (tt - capAlong[i]) / math.max(1e-9, capAlong[i + 1] - capAlong[i]);
    final (r0, h0) = capTop[i];
    final (r1, h1) = capTop[i + 1];
    return capPoint(r0 + (r1 - r0) * k, h0 + (h1 - h0) * k, a, tt);
  }

  /// The way out of the top there.
  Vector3 capNormal(double t, double a) {
    const d = 0.02;
    final t0 = (t - d).clamp(0.0, 1.0), t1 = (t + d).clamp(0.0, 1.0);
    final along = capAt(t1, a) - capAt(t0, a);
    final round = capAt(t, a + d) - capAt(t, a - d);
    final n = along.cross(round);
    if (n.length < 1e-12) return _tip(Vector3(0, 1, 0));
    return n.normalized();
  }

  /// A point of the rim (the top's last ring) at angle [a].
  Vector3 rimAt(double a) => capAt(1, a);

  /// The rim's lowest point, and the lowest point of the cap near the
  /// stem's front (what must stay above the eyes).
  double rimLow = 0;

  /// What an arm must not reach into from below: within [ceilR] of the
  /// stem's middle, nothing above [ceilY] (the cap, or a veil's hem).
  double ceilY = 0, ceilR = 0;

  /// A veil's hem (its height and radius) and its shoulder under the rim
  /// (null: no veil).
  double? hemY;
  double hemR = 0, veilR = 0;

  // ----------------------------------------------------- legs, arms, eyes

  /// How far out from the stem's middle eyes of [eyeR] reach on a stem
  /// [rs] thick.
  double _eyeReach(double eyeR, double rs) {
    if (eyeR <= 0) return 0;
    if (eyeKind == 'cyclops') return math.max(rs, rs + 0.5 * eyeR);
    if (eyeKind == 'cluster') return rs + eyeR;
    final apart = eyeR * (eyeKind == 'beady' ? 1.9 : 1.1);
    final z = math.max(0.35 * rs, rs - 0.5 * eyeR) + 0.8 * eyeR;
    return math.sqrt((apart + eyeR) * (apart + eyeR) + z * z);
  }

  List<MushLeg> legs = const [];
  List<MushArm> arms = const [];
  List<MushEye> eyes = const [];

  /// Where things on the cap sit: ([t] along its top, angle).
  List<(double, double)> get topperSpots => switch (topper) {
    'sprouts' => const [(0.34, 0.9), (0.52, -1.5), (0.3, 2.9)],
    'none' => const [],
    _ => const [
      (0.0, 0.0),
      (0.36, 0.3),
      (0.36, 2.4),
      (0.36, -1.8),
      (0.66, 1.3),
      (0.66, -0.7),
      (0.66, 3.0),
      (0.66, -2.6),
      (0.5, -3.1),
    ],
  };

  /// A baby mushroom's height and cap radius.
  double get sproutHeight => 0.2 * u * math.sqrt(capR / u);
  double get sproutR => 0.13 * u * math.sqrt(capR / u);

  /// Where the red drops sit on top.
  static const dropSpots = <(double, double)>[
    (0.2, 0.4),
    (0.42, 1.7),
    (0.45, -0.6),
    (0.5, 3.0),
    (0.7, 0.5),
    (0.72, -1.7),
    (0.74, 2.2),
    (0.3, -2.4),
  ];

  /// Whether [at] ([r] thick) is clear of the body, the cap or veil over
  /// it and the ground (in the stem's frame, at rest).
  bool armClear(Vector3 at, double r) {
    final out = math.sqrt(at.x * at.x + at.z * at.z);
    if (at.y - r < 0.02 * u) return false;
    if (out - r < bodyR(at.y) + 0.012 * u) return false;
    if (at.y + r > ceilY && out - r < ceilR) return false;
    return true;
  }

  /// [p] for [arm], or as near it from hanging at rest as stays clear of
  /// its own body, cap and veil.
  ArmPose safeArm(MushArm arm, ArmPose p) {
    for (var k = 10; k > 0; k--) {
      final q = ArmPose.rest.lerp(p, k / 10);
      if (armFits(arm, q)) return q;
    }
    return ArmPose.rest;
  }

  /// Whether [arm] held as [p] is clear of the body, the cap or veil and
  /// the ground, from where it has left its shoulder (which is rooted in
  /// the stem) to its hand.
  bool armFits(MushArm arm, ArmPose p) {
    final (elbow, wrist, hand) = arm.points(p);
    // (Its shoulder is a tenth of the stem's radius inside it.)
    final rooted = 1.3 * arm.radius + 0.1 * stemR(yMid) + 0.03 * u;
    final upper = (elbow - arm.shoulder).normalized();
    for (final (at, along, r) in [
      (arm.shoulder + upper * (arm.l1 * 0.7), arm.l1 * 0.7, arm.radius),
      (elbow, arm.l1, arm.radius),
      ((elbow + wrist) / 2, arm.l1 + arm.l2 / 2, arm.radius),
      (wrist, arm.l1 + arm.l2, arm.radius),
      (hand, double.infinity, arm.handR),
      // (As far as its hand or fingers go.)
      (
        wrist + (hand - wrist).normalized() * (arm.reach - 0.5 * arm.handR),
        double.infinity,
        0.5 * arm.handR,
      ),
    ]) {
      if (along >= rooted && !armClear(at, r)) return false;
    }
    return true;
  }

  void _layout(double unit) {
    u = unit;
    final legLen = _z('legLength');
    final thick =
        _z('legThickness') *
        switch (legCount) {
          2 => 1.0,
          4 => 0.85,
          _ => 0.7,
        };
    final lk = _legKinds[legKind]!;
    final roots = crawls;
    final l1 = lk.l1 * legLen * u, l2 = lk.l2 * legLen * u;
    final footH = lk.footH * thick * u;
    final hipY = footH + (roots ? 0.42 : 0.9) * (l1 + l2);

    // The stem.
    final (outline, tall) = _stemOutline(stem);
    final wide = _z('stemWidth') * u;
    final hs = tall * _z('stemHeight') * u;
    final rb = outline.first.$2 * wide;
    y0 = hipY + 0.1 * rb;
    yLow = y0 - 0.2 * rb;
    stemHeight = hs;
    final low = stem == 'cup' ? 0.3 : 0.0;
    double up(double f) => y0 + (low + (1 - low) * f) * hs;
    yCup = stem == 'cup' ? y0 + 0.27 * hs : null;
    yMouth = up(0.4);
    yEye = up(0.66);
    yMid = up(0.5);

    // The cap, before it is placed.
    capR = _capRadius(cap) * _z('capSize') * u;
    capTilt = _z('capTilt');
    final tallCap = _z('capHeight');
    final (top, lip) = _capOutline(cap);
    final lipR = lip.first.$1 * capR;
    // (A stem too wide for a small cap narrows to it.)
    final topR = math.min(outline.last.$2 * wide, 0.8 * lipR);
    double stemAt(double h) {
      var r = outline.last.$2;
      for (var i = 0; i + 1 < outline.length; i++) {
        if (h <= outline[i + 1].$1) {
          final k = (h - outline[i].$1) / (outline[i + 1].$1 - outline[i].$1);
          r = outline[i].$2 + (outline[i + 1].$2 - outline[i].$2) * k;
          break;
        }
      }
      final cut = h < 0.8 ? double.infinity : topR * (1.15 - 0.75 * (h - 0.8));
      return math.min(r * wide, cut);
    }

    capTop = [for (final (r, y) in top) (r * capR, y * capR * tallCap)];
    capUnder = [
      for (final (r, y) in lip) (r * capR, y * capR * tallCap),
      (topR * 0.94, lip.last.$2 * capR * tallCap * 0.4),
    ];
    capSides = cap == 'wavy' || cap == 'torn' ? 16 : 12;
    var total = 0.0;
    final at = <double>[0];
    for (var i = 1; i < capTop.length; i++) {
      final dr = capTop[i].$1 - capTop[i - 1].$1;
      final dy = capTop[i].$2 - capTop[i - 1].$2;
      total += math.sqrt(dr * dr + dy * dy);
      at.add(total);
    }
    capAlong = [for (final v in at) v / total];

    // The eyes' size, from the stem they sit on.
    final rFace = stemAt((yEye - y0) / hs);
    final eyeK = _z('eyeSize');
    // (Never too small to read on a thin stem: there they stand out of
    // it.)
    final eyeR = switch (eyeKind) {
      'beady' => math.max(0.16 * rFace, 0.065 * u) * eyeK,
      'cyclops' => math.max(0.6 * rFace, 0.2 * u) * eyeK,
      'cap' || 'none' => 0.0,
      'cluster' => math.max(0.27 * rFace, 0.085 * u) * eyeK,
      _ => math.max(0.4 * rFace, 0.16 * u) * eyeK,
    };
    // (Big eyes sit higher, clear of the mouth; the neck grows for them.)
    if (eyeR > 0 && mouth != 'none') {
      final lip =
          switch (mouth) {
            'maw' => 0.26,
            'scream' => 0.58,
            _ => 0.2,
          } *
          math.max(stemAt((yMouth - y0) / hs), 0.15 * u);
      yEye = math.max(yEye, yMouth + lip + eyeR);
    }
    final faceTop = eyeR > 0
        ? yEye + (eyeKind == 'cluster' ? 2.3 : 1) * eyeR
        : yMouth + 0.1 * hs;

    // How low the cap comes: its rim (lower still where it is tipped),
    // and its underside near the stem.
    var rimY = double.infinity;
    for (final (r, y) in [...capTop, ...capUnder]) {
      if (r > 0.5 * capR) {
        rimY = math.min(rimY, y - r * math.sin(capTilt.abs()));
      }
    }
    if (capWaves > 0) rimY -= 0.13 * capR;
    if (cap == 'torn') rimY -= tornHang * capR;
    double underAt(double r) {
      final pts = [capTop.last, ...capUnder];
      for (var i = 0; i + 1 < pts.length; i++) {
        if (r <= pts[i].$1 && r >= pts[i + 1].$1) {
          final k = (pts[i].$1 - r) / math.max(1e-9, pts[i].$1 - pts[i + 1].$1);
          return pts[i].$2 + (pts[i + 1].$2 - pts[i].$2) * k;
        }
      }
      return r > pts.first.$1 ? pts.first.$2 : pts.last.$2;
    }

    final collarR = topR + 0.15 * u;
    final collarGap =
        0.05 * u +
        collarR * math.sin(capTilt.abs()) -
        math.min(0.0, underAt(math.min(collarR, capR)));
    final shoulderR = hasArms ? _armKinds[armKind]!.radius * u : 0.0;
    final hem = ring != 'veil'
        ? null
        : hasArms
        ? yMid + shoulderR * 1.7 + 0.05 * u
        : up(0.12);

    // The stem's top: high enough for all of it.
    var topY = y0 + hs;
    topY = math.max(topY, faceTop + 0.04 * u - rimY);
    if (ring == 'collar') {
      topY = math.max(topY, faceTop + 0.03 * u + 0.09 * u + collarGap);
    }
    if (hem != null) topY = math.max(topY, hem + 0.2 * u - rimY);
    // (Room under the cap for the shoulders and a hand held out.)
    if (hasArms) {
      final ak = _armKinds[armKind]!;
      final room = math.max(ak.hand, 1.3 * ak.radius) * u + 0.08 * u;
      topY = math.max(topY, yMid + room - rimY);
    }
    yTop = topY;
    yCollar = ring == 'collar' ? yTop - collarGap : null;
    ySkirt = switch (ring) {
      'skirt' => up(0.3),
      'petals' => up(0.36),
      _ => null,
    };
    skirtLength = 0.22 * (1 - low) * hs;
    stemRings = [
      for (final (h, _) in outline) (y0 + h * hs, stemAt(h)),
      if (yTop - (y0 + hs) > 0.02 * u) (yTop, topR),
    ];
    rimLow = yTop + rimY;
    var apex = 0.0;
    for (final (_, y) in capTop) {
      apex = math.max(apex, y);
    }
    height = yTop + apex;

    // A veil: from under the rim, out over the face, down to its hem.
    hemY = hem;
    if (hem != null) {
      var widest = 0.0;
      for (var y = hem; y <= rimLow; y += 0.03 * u) {
        widest = math.max(widest, stemR(y));
      }
      veilR = math.max(
        capTop.last.$1 * 0.94,
        math.max(widest + 0.7 * eyeR, _eyeReach(eyeR, widest)) + 0.06 * u,
      );
      hemR = veilR + 0.1 * u + 0.12 * (rimLow - hem);
      ceilY = hem - 0.02 * u;
      ceilR = hemR + 0.02 * u;
    } else {
      ceilY = rimLow - 0.05 * u;
      ceilR = capR * (capWaves > 0 ? 1.07 : 1.02);
    }

    // Eyes.
    final list = <MushEye>[];
    if (eyeKind == 'cap') {
      const t = 0.6;
      final p = capAt(t, 0);
      final local = math.sqrt(math.pow(p.x, 2) + math.pow(p.z - capJoint.z, 2));
      final r = math.min(0.3 * capR, math.max(0.5 * local, 0.16 * capR));
      list.add(
        MushEye(
          p,
          capNormal(t, 0),
          (r * math.sqrt(eyeK)).clamp(0.1 * capR, 0.36 * capR).toDouble(),
          onCap: true,
        ),
      );
    } else if (eyeR > 0) {
      final rs = stemR(yEye) * 0.97;
      final apart = eyeR * (eyeKind == 'beady' ? 1.9 : 1.1);
      if (eyeKind == 'cluster') {
        // Five, none level with another, crowding up under the cap.
        for (final (x, y, k) in const [
          (1.15, 0.0, 1.0),
          (-1.05, 0.16, 0.9),
          (0.12, 1.45, 0.78),
          (2.3, 1.15, 0.6),
          (-2.1, 1.5, 0.66),
        ]) {
          final h = yEye + y * eyeR;
          final r = stemR(h) * 0.97;
          final a = math.asin((x * eyeR / r).clamp(-0.96, 0.96));
          // (None too small to read.)
          final size = math.max(eyeR * k, 0.04 * u);
          list.add(MushEye(mushAt(r, a, h), stemNormal(h, a), size));
        }
      } else if (eyeKind == 'cyclops') {
        final big = eyeR > 0.85 * rs;
        list.add(
          MushEye(
            mushAt(big ? math.max(0.3 * rs, rs - 0.3 * eyeR) : rs, 0, yEye),
            Vector3(0, 0, 1),
            eyeR,
            bulging: big,
          ),
        );
      } else if (apart + 0.5 * eyeR <= 0.8 * rs) {
        final a = math.max(
          eyeKind == 'beady' ? 0.36 : 0.44,
          math.asin(apart / rs),
        );
        for (final side in const [1, -1]) {
          list.add(
            MushEye(
              mushAt(rs, side * a, yEye),
              stemNormal(yEye, side * a),
              eyeR,
            ),
          );
        }
      } else {
        for (final side in const [1, -1]) {
          list.add(
            MushEye(
              Vector3(side * apart, yEye, math.max(0.35 * rs, rs - 0.5 * eyeR)),
              Vector3(side * 0.3, 0, 1).normalized(),
              eyeR,
              bulging: true,
            ),
          );
        }
      }
    }
    eyes = list;

    // Legs: round the stem's foot.
    final hipR = switch (legCount) {
      2 => 0.5,
      4 => 0.62,
      _ => 0.68,
    };
    final places = switch (legCount) {
      2 => const [90.0],
      4 => const [45.0, 135.0],
      _ => const [30.0, 90.0, 150.0],
    };
    final out = <MushLeg>[];
    for (final (pair, deg) in places.indexed) {
      for (final side in const [1, -1]) {
        final radial = mushAt(1, side * deg * _deg, 0);
        final hip = radial * (hipR * rb) + Vector3(0, hipY, 0);
        final yaw = legCount == 2
            ? 12.0
            : deg == 90
            ? 40.0
            : 25.0;
        final toe = roots ? radial : mushAt(1, side * yaw * _deg, 0);
        final spread = roots
            ? (legKind == 'spider' ? 0.62 : 0.5)
            : legCount == 2
            ? 0.1
            : 0.2;
        final foot = hip + radial * (spread * (l1 + l2));
        foot.y = 0;
        out.add(
          MushLeg(
            pair: pair,
            side: side,
            hip: hip,
            l1: l1,
            l2: l2,
            radius: lk.radius * thick * u,
            footLength: lk.footLength * thick * u,
            footH: footH,
            footWidth: lk.footWidth * thick * u,
            toe: toe,
            pole: roots
                ? (radial * 0.5 + Vector3(0, 1, 0)).normalized()
                : (toe + Vector3(0, 0.15, 0)).normalized(),
            restFoot: foot,
          ),
        );
      }
    }
    legs = out;

    // Arms: on the stem's sides, hanging far enough out to clear it.
    final arm = <MushArm>[];
    final ak = _armKinds[armKind];
    if (ak != null) {
      final len = _z('armLength') * u;
      final rs = stemR(yMid);
      for (final side in const [1, -1]) {
        final a = MushArm(
          side: side,
          shoulder: mushAt(rs * 0.9, side * 85 * _deg, yMid),
          l1: ak.l1 * len,
          l2: ak.l2 * len,
          radius: ak.radius * u,
          handR: ak.hand * u,
          reach:
              ak.hand *
              u *
              switch (armKind) {
                'twigs' => 2.8,
                'bramble' => 3.4,
                'heavy' => 3.1,
                'mitts' => 1.95,
                _ => 1.5,
              },
          restOut: 22 * _deg,
        );
        for (var deg = 22.0; deg <= 88; deg += 3) {
          a.restOut = deg * _deg;
          if (armFits(a, ArmPose.rest)) break;
        }
        arm.add(a);
      }
    }
    arms = arm;
  }
}
