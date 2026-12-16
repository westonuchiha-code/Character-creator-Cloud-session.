/// A bat design turned into sizes and shapes, in metres: everything the
/// rig, the builder and the painter need. Every part is placed from what
/// it sits on (ears and eyes on the head's surface, the nose on the
/// snout's tip, the wing from the shoulder, the legs from the hips), so
/// it fits every head, body and wing.
///
/// Body space: origin at the body joint (the torso's middle), +Z forward,
/// +X its left, +Y up. At rest the bat flies level, wings spread flat.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../mesher.dart';
import '../registry.dart';

double _rnd(double s, double a) =>
    math.pow(math.max(0.0, 1 - math.pow(s.abs(), a)), 1 / a).toDouble();

double _pow(double v, double p) =>
    v == 0 ? 0 : v.sign * math.pow(v.abs(), p).toDouble();

double _lerp(double a, double b, double t) => a + (b - a) * t;

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// A rounded section along its own Z (front +Z): at s (-1 its back, 1
/// its front) it is [width] across (each side), [top] above and
/// [bottom] below its middle line, which stands [lift] above [centre];
/// a superellipse round ([e]: 2 round, higher boxier).
class Section implements SectionShape {
  Section({
    required this.centre,
    required this.length,
    required this.width,
    required this.top,
    required this.bottom,
    this.lift,
    this.e = 2,
  });
  final Vector3 centre;
  final double length, e;
  final double Function(double s) width, top, bottom;
  final double Function(double s)? lift;

  @override
  Vector3 point(double s, double a) {
    final ca = math.cos(a), sa = math.sin(a);
    final h = ca >= 0 ? top(s) : bottom(s);
    return Vector3(
          width(s) * _pow(sa, 2 / e),
          (lift?.call(s) ?? 0) + h * _pow(ca, 2 / e),
          s * length / 2,
        ) +
        centre;
  }

  /// The way out of the surface there.
  Vector3 normal(double s, double a) {
    const d = 1e-3;
    final s0 = (s - d).clamp(-0.999, 0.999), s1 = (s + d).clamp(-0.999, 0.999);
    final ds = point(s1, a) - point(s0, a);
    final da = point(s, a + d) - point(s, a - d);
    final n = ds.cross(da);
    if (n.length < 1e-12) {
      final out = point(s, a) - centre;
      return out.length < 1e-12 ? Vector3(0, 1, 0) : out.normalized();
    }
    n.normalize();
    final mid = point(s, a) - point(s, a + math.pi);
    return n.dot(mid) < 0 ? -n : n;
  }

  /// Whether [p] lies inside it, shrunk to [shrink] of its size round
  /// its middle line.
  bool contains(Vector3 p, {double shrink = 1}) {
    final q = p - centre;
    final s = q.z / (length / 2);
    if (s.abs() >= shrink) return false;
    final w = width(s), up = top(s), down = bottom(s);
    final y = q.y - (lift?.call(s) ?? 0);
    final h = y >= 0 ? up : down;
    if (w <= 0 || h <= 0) return false;
    final x = q.x / (w * shrink), yy = y / (h * shrink);
    return math.pow(x.abs(), e) + math.pow(yy.abs(), e) < 1;
  }
}

/// One ear (its left one; the right is its mirror): where it stands on
/// the head (body space), its axes there ([up] along it, [across] its
/// width, [front] the way its hollow opens) and its outline.
class EarSpec {
  EarSpec({
    required this.base,
    required this.up,
    required this.across,
    required this.front,
    required this.height,
    required this.width,
    required this.cup,
    required this.outline,
  });
  final Vector3 base, up, across, front;
  final double height, width, cup;

  /// Its width (a share of [width]) at each of [earRows].
  final List<double> outline;

  /// A point of its inner surface: [t] up it (0 base .. 1 tip), [v]
  /// across (-1 .. 1, -1 toward the face).
  Vector3 at(double t, double v) {
    final w = widthAt(t) * width / 2;
    final hollow =
        cup * width * (1 - v * v) * math.sin(math.pi * (0.15 + 0.7 * t));
    return base +
        up * (t * height) +
        across * (v * w) -
        front * hollow +
        // (It leans back a little more toward its tip.)
        front * (-0.12 * height * t * t);
  }

  double widthAt(double t) {
    for (var i = 0; i + 1 < earRows.length; i++) {
      if (t <= earRows[i + 1]) {
        final f = (t - earRows[i]) / (earRows[i + 1] - earRows[i]);
        return _lerp(outline[i], outline[i + 1], f);
      }
    }
    return outline.last;
  }
}

/// The heights (shares) an ear is built in rows at.
const earRows = [0.0, 0.2, 0.4, 0.6, 0.8, 0.92, 1.0];

/// A tooth: from [root] (body space) toward [tip], [radius] at its root;
/// on the jaw if [lower].
class ToothSpec {
  ToothSpec(this.root, this.tip, this.radius, {this.lower = false});
  final Vector3 root, tip;
  final double radius;
  final bool lower;
}

/// The left wing at rest (body space), flat: shoulder, elbow, wrist, and
/// each finger's knuckle and tip (3 the long front one, 5 the one nearest
/// the body), the thumb's tip.
class WingSpec {
  WingSpec({
    required this.shoulder,
    required this.elbow,
    required this.wrist,
    required this.knuckle,
    required this.tip,
    required this.thumb,
    required this.radius,
  });
  final Vector3 shoulder, elbow, wrist, thumb;

  /// By finger (3, 4, 5).
  final Map<int, Vector3> knuckle, tip;

  /// Upper arm, forearm, finger bones (the rest taper from these).
  final double radius;
}

/// The left leg at rest (body space): hip, knee, ankle, toes' end.
class BatLegSpec {
  BatLegSpec(this.hip, this.knee, this.ankle, this.toe, this.radius);
  final Vector3 hip, knee, ankle, toe;
  final double radius;
}

/// Everything about one bat, in metres, body space.
class BatSpec {
  BatSpec._(this.design);
  final MonsterDesign design;

  late final String headKind,
      earKind,
      tragus,
      nose,
      teeth,
      eyeKind,
      eyeLook,
      wingShape,
      wingEdge,
      thumb,
      membraneLook,
      build,
      fur,
      furLook,
      tail,
      feet;
  late final bool sheer;
  late final Map<String, int> colors;

  /// The wingspan (metres): every size is a share of it.
  late final double u;
  late final double bodyK;

  late final Section torso;
  late final double torsoLength, torsoWidth, torsoHeight;

  /// The head joint (the neck) and the head's shape (body space).
  late final Vector3 headJoint;
  late final Section head;

  /// The head's unit: a head type's sizes are shares of it.
  late final double hu;

  /// Where the snout starts (head s), and how far up the head the
  /// cranium is.
  late final double snoutStart;

  /// The lower jaw: its hinge (body space) and shape.
  late final Vector3 jawJoint;
  late final Section jaw;

  /// The mouth's line along the snout (head s to body-space y).
  late final double Function(double s) mouthY;

  late final List<(Vector3, Vector3, double)> eyes;
  late final EarSpec ear;

  /// The tip of the snout (body space), and the nose's size unit.
  late final Vector3 noseAt;
  late final double noseUnit;
  late final List<ToothSpec> toothList;

  late final WingSpec wing;
  late final BatLegSpec leg;

  /// The hips joint (body space), the tail's joints and end, and how far
  /// along it (a share) the tail membrane reaches.
  late final Vector3 hips;
  late final List<Vector3> tailPoints;
  late final double tailRadius, tailMembrane;

  /// How deep the wing's trailing edge curves in between fingers (a share
  /// of the gap).
  late final double scallop;

  /// Where the body flies at rest (its joint's height).
  late final double flyHeight;

  factory BatSpec(MonsterDesign d) {
    final rd = MonsterKit.repair(d);
    final s = BatSpec._(rd);
    s._build(MonsterKit.of('bat')!);
    return s;
  }

  void _build(MonsterType t) {
    final d = design;
    String p(String id) => t.slot(id)!.valueIn(d);
    double z(String id) => t.slider(id)!.valueIn(d);
    headKind = p('head');
    earKind = p('ears');
    tragus = p('tragus');
    nose = p('nose');
    teeth = p('teeth');
    eyeKind = p('eyes');
    eyeLook = p('eyeLook');
    wingShape = p('wingShape');
    wingEdge = p('wingEdge');
    thumb = p('thumb');
    membraneLook = p('membraneLook');
    sheer = p('membrane') == 'sheer';
    build = p('build');
    fur = p('fur');
    furLook = p('furLook');
    tail = p('tail');
    feet = p('feet');
    colors = {for (final c in t.channels) c.id: c.valueIn(d)};
    u = z('size');
    bodyK = z('body');

    // The torso: chest forward, tapering to the rump.
    final (tl, tw, th) = switch (build) {
      'stocky' => (0.17, 0.105, 0.092),
      'round' => (0.155, 0.12, 0.11),
      'long' => (0.21, 0.08, 0.072),
      _ => (0.17, 0.085, 0.075),
    };
    torsoLength = tl * u * bodyK;
    torsoWidth = tw * u * bodyK;
    torsoHeight = th * u * bodyK;
    torso = Section(
      centre: Vector3.zero(),
      length: torsoLength,
      width: (s) => torsoWidth / 2 * _rnd(s, 2.2) * (1 + 0.14 * s),
      top: (s) => torsoHeight / 2 * _rnd(s, 2.2) * (1 + 0.1 * s),
      bottom: (s) => torsoHeight / 2 * 0.92 * _rnd(s, 2.0),
    );

    // The head.
    hu = 0.075 * u * z('head') * math.pow(bodyK, 0.7);
    final (hl, cw, ch, sw, sh, s0, drop, jd) = switch (headKind) {
      'fox' => (1.5, 0.86, 0.76, 0.28, 0.27, -0.15, 0.16, 0.2),
      'pug' => (0.88, 1.0, 0.86, 0.56, 0.46, 0.35, 0.08, 0.2),
      'snout' => (1.3, 0.8, 0.72, 0.2, 0.2, 0.0, 0.13, 0.14),
      'dome' => (1.0, 0.88, 1.02, 0.42, 0.34, 0.35, 0.22, 0.17),
      'bulldog' => (1.0, 1.04, 0.84, 0.72, 0.5, 0.22, 0.1, 0.26),
      _ => (1.0, 0.9, 0.82, 0.36, 0.3, 0.2, 0.12, 0.17),
    };
    snoutStart = s0;
    const cs = -0.32, cr = 0.66;
    double cranium(double s) =>
        math.sqrt(math.max(0, 1 - math.pow((s - cs) / cr, 2)));
    double snoutF(double s) => ((s - s0) / (1 - s0)).clamp(0.0, 1.0);
    double tipRound(double s) => s > 0.82
        ? math.sqrt(math.max(0, 1 - math.pow((s - 0.82) / 0.18, 2)))
        : 1;
    double snout(double base, double end, double s) => s < cs
        ? 0
        : _lerp(base, end, snoutF(s)) * tipRound(s) * _smooth(cs, cs + 0.3, s);
    final headLen = hl * hu;
    headJoint = Vector3(0, torsoHeight * 0.16, torsoLength / 2 * 0.8);
    double lift(double s) => -drop * hu * _smooth(s0 - 0.2, 1, s);
    double hw(double s) =>
        math.max(cw * cranium(s), snout(cw * 0.8, sw, s)) * hu / 2;
    head = Section(
      centre: headJoint + Vector3(0, 0.06 * hu, headLen / 2 - 0.1 * headLen),
      length: headLen,
      width: hw,
      top: (s) => math.max(ch * cranium(s), snout(ch * 0.7, sh, s)) * hu / 2,
      bottom: (s) =>
          math.max(ch * 0.8 * cranium(s), snout(ch * 0.4, sh * 0.32, s)) *
          hu /
          2,
      lift: lift,
      e: headKind == 'pug' || headKind == 'bulldog' ? 2.3 : 2,
    );
    final h = head;
    mouthY = (s) => h.centre.y + lift(s) - h.bottom(s);
    double zAt(double s) => h.centre.z + s * headLen / 2;

    // The lower jaw, hinged under the back of the snout.
    final sj = math.max(cs + 0.1, s0 - 0.3);
    const sEnd = 0.95;
    final jLen = zAt(sEnd) - zAt(sj);
    jawJoint = Vector3(0, mouthY(sj), zAt(sj));
    double headS(double js) => sj + (js + 1) / 2 * (sEnd - sj);
    jaw = Section(
      centre: Vector3(0, 0, jawJoint.z + jLen / 2),
      length: jLen,
      width: (js) => hw(headS(js)) * 0.8 * _rnd(js, 3),
      top: (js) => 0.03 * hu * _rnd(js, 3),
      bottom: (js) =>
          jd * hu * (0.55 + 0.45 * (1 - (js + 1) / 2)) * _rnd(js, 2.5),
      lift: (js) => mouthY(headS(js)) - 0.03 * hu,
    );

    // Eyes, on the cranium's front, looking forward and out.
    final er =
        switch (eyeKind) {
          'tiny' => 0.08,
          'big' => 0.13,
          'huge' => 0.17,
          _ => 0.1,
        } *
        hu;
    final es = cs + cr * 0.62, ea = 1.0 - (er / hu) * 0.8;
    eyes = [
      for (final side in const [1, -1])
        () {
          final at = h.point(es, side * ea);
          final n = h.normal(es, side * ea) + Vector3(0, 0, 0.7);
          return (at, n.normalized(), er);
        }(),
    ];

    // Ears, from the cranium's top-sides.
    final ek = z('ears');
    final (eh, ew, cup, lean, tilt, out) = switch (earKind) {
      'rounded' => (
        0.92,
        0.72,
        0.32,
        0.5,
        0.2,
        [0.75, 0.98, 1.0, 0.88, 0.64, 0.36, 0.0],
      ),
      'long' => (
        2.3,
        0.72,
        0.32,
        0.22,
        0.38,
        [0.7, 0.9, 0.95, 0.92, 0.8, 0.55, 0.0],
      ),
      'funnel' => (
        1.15,
        0.95,
        0.5,
        0.58,
        0.1,
        [0.8, 1.0, 1.0, 0.88, 0.64, 0.36, 0.0],
      ),
      'small' => (
        0.55,
        0.45,
        0.2,
        0.42,
        0.1,
        [0.85, 1.0, 0.9, 0.72, 0.48, 0.26, 0.0],
      ),
      'joined' => (
        1.3,
        0.86,
        0.3,
        0.5,
        0.06,
        [0.9, 1.0, 0.98, 0.85, 0.6, 0.34, 0.0],
      ),
      'ribbed' => (
        1.12,
        0.7,
        0.3,
        0.48,
        0.2,
        [0.8, 1.0, 0.95, 0.8, 0.56, 0.3, 0.0],
      ),
      _ => (1.0, 0.56, 0.26, 0.42, 0.15, [0.8, 1.0, 0.88, 0.66, 0.4, 0.2, 0.0]),
    };
    final eb = cs + 0.06, ebA = earKind == 'joined' ? 0.55 : 0.72;
    // (Sunk a little into the head, so no gap shows at its foot.)
    final base = h.point(eb, ebA) - h.normal(eb, ebA) * (0.06 * hu);
    final up = Vector3(math.sin(lean), math.cos(lean), 0);
    // (Tipped back.)
    final upT = Vector3(up.x, up.y * math.cos(tilt), -up.y * math.sin(tilt))
      ..normalize();
    // Its hollow faces forward and a little out.
    var front = Vector3(0.35, 0, 1) - upT * Vector3(0.35, 0, 1).dot(upT);
    front.normalize();
    final across = upT.cross(front)..normalize();
    // (-1 across is toward the face: its inner edge.)
    final acrossIn = across.x > 0 ? -across : across;
    ear = EarSpec(
      base: base,
      up: upT,
      across: -acrossIn,
      front: front,
      height: eh * hu * ek,
      width: ew * hu * math.sqrt(ek),
      cup: cup,
      outline: out,
    );

    // The nose, on the snout's tip.
    noseAt = h.point(0.995, 0) + Vector3(0, -0.02 * hu, 0.005 * hu);
    // (Leaves need some size on narrow snouts too; the slider grows them
    // gently so the biggest still sits on the face.)
    noseUnit =
        math.min((0.18 + sw * 0.6) * 1.35, 0.72) * hu * (0.7 + 0.3 * z('nose'));

    // Teeth.
    final fk = z('fangs');
    final ts = <ToothSpec>[];
    final front2 = 0.9;
    final lipY = mouthY(front2), lipZ = zAt(front2);
    final lipW = hw(front2);
    void fang(double len, double r, {double x = 0.8, double z0 = 0}) {
      for (final side in const [1, -1]) {
        final root = Vector3(side * lipW * x, lipY + 0.02 * hu, lipZ - z0);
        ts.add(
          ToothSpec(
            root,
            root + Vector3(-side * 0.08 * len, -len, 0.12 * len),
            r,
          ),
        );
      }
    }

    switch (teeth) {
      case 'fangs':
        fang(0.16 * hu * fk, 0.035 * hu);
      case 'long':
        fang(0.28 * hu * fk, 0.042 * hu);
      case 'sabre':
        fang(0.5 * hu * fk, 0.055 * hu);
      case 'tusks':
        for (final side in const [1, -1]) {
          final jy = mouthY(front2) - 0.03 * hu;
          final root = Vector3(side * lipW * 0.62, jy, lipZ - 0.04 * hu);
          final len = 0.24 * hu * fk;
          ts.add(
            ToothSpec(
              root,
              root + Vector3(side * 0.18 * len, len, 0.25 * len),
              0.045 * hu,
              lower: true,
            ),
          );
        }
        fang(0.1 * hu * fk, 0.028 * hu);
      case 'jagged':
        for (var i = 0; i < 4; i++) {
          fang(
            (0.13 - 0.02 * i) * hu * fk,
            0.026 * hu,
            x: 0.85 - 0.05 * i,
            z0: i * 0.11 * hu,
          );
        }
    }
    toothList = ts;

    // The wing (its left), flat at rest, reaching half the span.
    final ww = z('wingWidth');
    final (
      a1,
      a2,
      m3,
      p3,
      m4,
      p4,
      m5,
      p5,
      ang1,
      ang2,
      ang3,
      ang4,
      ang5,
      bend,
    ) = switch (wingShape) {
      'broad' => (
        0.13,
        0.2,
        0.15,
        0.15,
        0.16,
        0.13,
        0.16,
        0.12,
        25.0,
        15.0,
        10.0,
        50.0,
        90.0,
        0.0,
      ),
      'narrow' => (
        0.12,
        0.22,
        0.2,
        0.24,
        0.14,
        0.08,
        0.11,
        0.06,
        22.0,
        20.0,
        5.0,
        32.0,
        64.0,
        0.0,
      ),
      'bent' => (
        0.12,
        0.22,
        0.19,
        0.25,
        0.14,
        0.08,
        0.11,
        0.06,
        22.0,
        20.0,
        5.0,
        32.0,
        64.0,
        30.0,
      ),
      'fox' => (
        0.14,
        0.22,
        0.17,
        0.18,
        0.17,
        0.13,
        0.17,
        0.12,
        28.0,
        15.0,
        10.0,
        47.0,
        88.0,
        0.0,
      ),
      _ => (
        0.13,
        0.21,
        0.17,
        0.18,
        0.16,
        0.11,
        0.15,
        0.09,
        25.0,
        18.0,
        8.0,
        42.0,
        78.0,
        0.0,
      ),
    };
    Vector3 dir(double deg) {
      final r = deg * math.pi / 180;
      // (Positive: back from straight out, toward -Z.)
      return Vector3(math.cos(r), 0, -math.sin(r));
    }

    final shoulder = torso.point(0.42, math.pi / 2 - 0.55);
    // How far the arm and the long finger reach at unit size.
    final reach =
        (dir(ang1) * a1 +
                dir(-ang2) * a2 +
                dir(ang3) * m3 +
                dir(ang3 + bend) * p3)
            .x;
    final k = (u / 2 - shoulder.x) / reach;
    final elbow = shoulder + dir(ang1) * (a1 * k);
    final wrist = elbow + dir(-ang2) * (a2 * k);
    final wide = ww;
    final spreadK = 1 + (ww - 1) * 0.35;
    final knuckle = {
      3: wrist + dir(ang3) * (m3 * k),
      4: wrist + dir(ang4 * spreadK) * (m4 * k * wide),
      5: wrist + dir(math.min(100.0, ang5 * spreadK)) * (m5 * k * wide),
    };
    final tip = {
      3: knuckle[3]! + dir(ang3 + bend) * (p3 * k),
      4: knuckle[4]! + dir(ang4 * spreadK + 4) * (p4 * k * wide),
      5:
          knuckle[5]! +
          dir(math.min(104.0, ang5 * spreadK + 4)) * (p5 * k * wide),
    };
    final tl2 =
        switch (thumb) {
          'claw' => 0.045,
          'spur' => 0.075,
          _ => 0.032,
        } *
        u;
    wing = WingSpec(
      shoulder: shoulder,
      elbow: elbow,
      wrist: wrist,
      knuckle: knuckle,
      tip: tip,
      thumb: wrist + dir(-58) * tl2,
      radius: 0.011 * u * math.sqrt(bodyK),
    );
    scallop = switch (wingEdge) {
      'scalloped' => 0.28,
      'ragged' => 0.2,
      _ => 0.12,
    };

    // Hips, legs and tail.
    hips = Vector3(0, -torsoHeight * 0.12, -torsoLength * 0.36);
    final lk = z('legs') * bodyK * u;
    final hip =
        torso.point(-0.72, math.pi / 2 + 0.55) -
        Vector3(torsoWidth * 0.08, 0, 0);
    final knee = hip + (Vector3(0.6, -0.12, -0.8)..normalize()) * (0.07 * lk);
    final ankle =
        knee + (Vector3(0.22, -0.04, -0.97)..normalize()) * (0.08 * lk);
    final footLen = (feet == 'talons' ? 0.045 : 0.03) * u * bodyK;
    leg = BatLegSpec(
      hip,
      knee,
      ankle,
      ankle + (Vector3(0.05, -0.15, -1)..normalize()) * footLen,
      0.011 * u * bodyK,
    );
    final (tLen, mem) = switch (tail) {
      'none' => (0.02, 1.0),
      'short' => (0.055, 1.0),
      'sheath' => (0.12, 0.5),
      'free' => (0.15, 0.55),
      'mouse' => (0.21, 0.28),
      _ => (0.13, 1.0),
    };
    final tailLen = tLen * u * bodyK * (tail == 'none' ? 1 : z('tail'));
    final t0 = torso.point(-0.96, math.pi) + Vector3(0, torsoHeight * 0.18, 0);
    final along = Vector3(0, -0.12, -1)..normalize();
    tailPoints = [for (var i = 0; i <= 3; i++) t0 + along * (tailLen * i / 3)];
    tailRadius = (tail == 'mouse' ? 0.005 : 0.008) * u * bodyK;
    tailMembrane = mem;

    flyHeight = 0.6 * u;
  }

  /// A finger's bones: (wrist, knuckle, tip).
  (Vector3, Vector3, Vector3) finger(int f) =>
      (wing.wrist, wing.knuckle[f]!, wing.tip[f]!);
}
