/// A rat's measurements, worked out once from its design: the torso, head
/// and jaw, eyes, ears, nose, teeth and whiskers, the four legs and the
/// tail, all as shares of its body length (nose to rump), so every part
/// fits every build and size: a dwarf to a giant, slender to heavy.
///
/// Body space: the root joint (the hips) at the origin, +Z forward (its
/// nose), +Y up, its left +X.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../bat/spec.dart' show Section;
import '../design.dart';
import '../registry.dart';

double _rnd(double s, double a) =>
    math.pow(math.max(0.0, 1 - math.pow(s.abs(), a)), 1 / a).toDouble();

double _lerp(double a, double b, double t) => a + (b - a) * t;

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// One leg's joints at rest (its left; body space) and how thick it is.
class RatLegSpec {
  const RatLegSpec(this.top, this.mid, this.low, this.toe, this.radius);

  /// Shoulder or hip, elbow or knee, wrist or ankle, and the toes' tips.
  final Vector3 top, mid, low, toe;
  final double radius;
}

/// One ear (its left): its foot on the head (body space), its axes (up
/// along it, out the way its hollow faces), and its size.
class RatEarSpec {
  const RatEarSpec(this.base, this.up, this.out, this.height, this.width);
  final Vector3 base, up, out;
  final double height, width;

  /// The side to side way across it.
  Vector3 get across => up.cross(out).normalized();
}

/// One whisker (its left): root and tip (body space).
typedef RatWhisker = (Vector3, Vector3);

class RatSpec {
  RatSpec._(this.design);
  final MonsterDesign design;

  late final String build,
      headKind,
      noseKind,
      earKind,
      eyeKind,
      eyeLook,
      teeth,
      whiskers,
      legs,
      tail,
      tailLook,
      coat,
      marking,
      furLook,
      finish;
  late final Map<String, int> colors;

  /// The body length (metres, nose to rump): every size is a share of it.
  late final double u;
  late final double bodyK;

  /// The torso (body space), and its size.
  late final Section torso;
  late final double torsoLength, torsoWidth, torsoHeight;

  /// The chest joint: the torso's front half bends on it.
  late final Vector3 chestJoint;

  /// The head joint (the neck), the head's shape and its unit.
  late final Vector3 headJoint;
  late final Section head;
  late final double hu;
  late final double snoutStart;

  /// The lower jaw's hinge and shape.
  late final Vector3 jawJoint;
  late final Section jaw;

  /// The mouth's line along the snout (head s to y).
  late final double Function(double s) mouthY;

  /// Each eye (its left): where, facing, radius.
  late final (Vector3, Vector3, double) eye;
  late final RatEarSpec ear;

  /// The nose pad's place (the snout's tip) and size.
  late final Vector3 noseAt;
  late final double noseSize;

  /// The upper incisors' roots and tips (the left one; the right mirrors
  /// it), their width; the lower pair's (null: hidden).
  late final (Vector3, Vector3)? upperTooth, lowerTooth;
  late final double toothWidth;

  late final List<RatWhisker> whiskerList;

  late final RatLegSpec front, hind;

  /// The tail's joints from its root (body space), and its thickness at
  /// each.
  late final List<Vector3> tailPoints;
  late final List<double> tailRadii;

  /// How high the root (the hips) stands at rest.
  late final double standHeight;

  factory RatSpec(MonsterDesign d) {
    final s = RatSpec._(MonsterKit.repair(d));
    s._build(MonsterKit.of('rat')!);
    return s;
  }

  void _build(MonsterType t) {
    final d = design;
    String p(String id) => t.slot(id)!.valueIn(d);
    double z(String id) => t.slider(id)!.valueIn(d);
    build = p('build');
    headKind = p('head');
    noseKind = p('nose');
    earKind = p('ears');
    eyeKind = p('eyes');
    eyeLook = p('eyeLook');
    teeth = p('teeth');
    whiskers = p('whiskers');
    legs = p('legs');
    tail = p('tail');
    tailLook = p('tailLook');
    coat = p('coat');
    marking = p('marking');
    furLook = p('furLook');
    finish = p('finish');
    colors = {for (final c in t.channels) c.id: c.valueIn(d)};
    u = z('size');
    bodyK = z('body');

    // The torso: the rump high and round, the chest lower and narrower.
    final (tl, tw, th) = switch (build) {
      'slender' => (0.58, 0.2, 0.19),
      'heavy' => (0.6, 0.31, 0.27),
      'round' => (0.5, 0.34, 0.31),
      'long' => (0.68, 0.22, 0.19),
      _ => (0.58, 0.25, 0.22),
    };
    torsoLength = tl * u * (0.85 + 0.15 * bodyK);
    torsoWidth = tw * u * bodyK;
    torsoHeight = th * u * bodyK;
    final tc = Vector3(0, 0, 0.28 * torsoLength);
    torso = Section(
      centre: tc,
      length: torsoLength,
      width: (s) => torsoWidth / 2 * _rnd(s, 2.3) * (1 - 0.14 * s),
      top: (s) => torsoHeight / 2 * _rnd(s, 2.1) * (1 - 0.1 * s),
      bottom: (s) => torsoHeight / 2 * 0.86 * _rnd(s, 2.0),
      // (The back rises to the rump; the chest sits lower.)
      lift: (s) => -0.1 * torsoHeight * s,
    );
    chestJoint = tc + Vector3(0, -0.05 * torsoHeight, 0.3 * torsoLength);

    // The head, on the torso's front.
    hu = 0.1 * u * z('head') * math.pow(bodyK, 0.4);
    final (hl, cw, ch, sw, sh, s0, drop) = switch (headKind) {
      'blunt' => (2.45, 1.72, 1.55, 0.68, 0.6, 0.05, 0.22),
      'broad' => (2.6, 2.35, 1.5, 0.98, 0.62, 0.05, 0.26),
      'round' => (2.1, 1.85, 1.9, 0.5, 0.46, 0.2, 0.2),
      'pouched' => (2.65, 1.7, 1.5, 0.44, 0.42, -0.05, 0.3),
      _ => (2.85, 1.5, 1.36, 0.3, 0.28, -0.2, 0.36),
    };
    snoutStart = s0;
    final headLen = hl * hu;
    headJoint = tc + Vector3(0, 0.12 * torsoHeight, 0.47 * torsoLength);
    const cs = -0.35, cr = 0.65;
    double cranium(double s) =>
        math.sqrt(math.max(0, 1 - math.pow((s - cs) / cr, 2)));
    double snoutF(double s) => ((s - s0) / (1 - s0)).clamp(0.0, 1.0);
    double tipRound(double s) => s > 0.84
        ? math.sqrt(math.max(0, 1 - math.pow((s - 0.84) / 0.16, 2)))
        : 1;
    double snout(double base, double end, double s) => s < cs
        ? 0
        : _lerp(base, end, snoutF(s)) * tipRound(s) * _smooth(cs, cs + 0.3, s);
    // (Cheek pouches bulge out behind the whiskers.)
    double cheeks(double s) => headKind == 'pouched'
        ? 0.6 * math.exp(-math.pow((s + 0.05) / 0.3, 2))
        : 0;
    double lift(double s) => -drop * hu * _smooth(s0 - 0.3, 1, s);
    double hw(double s) =>
        (math.max(cw * cranium(s), snout(cw * 0.78, sw, s)) + cheeks(s)) *
        hu /
        2;
    head = Section(
      centre: headJoint + Vector3(0, 0.15 * hu, headLen * 0.42),
      length: headLen,
      width: hw,
      top: (s) => math.max(ch * cranium(s), snout(ch * 0.7, sh, s)) * hu / 2,
      bottom: (s) =>
          (math.max(ch * 0.78 * cranium(s), snout(ch * 0.45, sh * 0.5, s)) +
              cheeks(s) * 0.5) *
          hu /
          2,
      lift: lift,
    );
    final h = head;
    mouthY = (s) => h.centre.y + lift(s) - h.bottom(s) * 0.7;
    double zAt(double s) => h.centre.z + s * headLen / 2;

    // The lower jaw: a small chin under the snout.
    final sj = math.max(cs + 0.15, s0 - 0.2);
    const sEnd = 0.86;
    final jLen = zAt(sEnd) - zAt(sj);
    jawJoint = Vector3(0, mouthY(sj), zAt(sj));
    double headS(double js) => sj + (js + 1) / 2 * (sEnd - sj);
    jaw = Section(
      centre: Vector3(0, 0, jawJoint.z + jLen / 2),
      length: jLen,
      width: (js) => hw(headS(js)) * 0.62 * _rnd(js, 3),
      top: (js) => 0.04 * hu * _rnd(js, 3),
      bottom: (js) =>
          0.2 * hu * (0.5 + 0.5 * (1 - (js + 1) / 2)) * _rnd(js, 2.4),
      lift: (js) => mouthY(headS(js)) - 0.02 * hu,
    );

    // Eyes: on the sides of the head, a little forward.
    final er =
        switch (eyeKind) {
          'small' => 0.16,
          'big' => 0.28,
          'bulging' => 0.33,
          _ => 0.21,
        } *
        hu;
    final es = cs + cr * 0.72;
    final ea = 1.05;
    eye = (
      h.point(es, ea),
      (h.normal(es, ea) + Vector3(0, 0.1, 0.45)).normalized(),
      er,
    );

    // Ears: behind the eyes, standing up (dumbo ones low on the sides,
    // facing out).
    final ek = z('ears');
    final (eh, ew, ebA, tilt) = switch (earKind) {
      'dumbo' => (0.95, 1.15, 1.45, 0.9),
      'large' => (1.35, 1.15, 0.85, 0.25),
      'small' => (0.55, 0.62, 0.95, 0.35),
      'tall' => (1.75, 0.95, 0.75, 0.15),
      'round' => (0.85, 0.95, 0.85, 0.3),
      _ => (1.0, 0.88, 0.85, 0.3),
    };
    final eb = cs - 0.02;
    final earBase = h.point(eb, ebA) - h.normal(eb, ebA) * (0.08 * hu);
    final n = h.normal(eb, ebA);
    // (Up the head's side, out, and tipped back by [tilt].)
    final upE = (Vector3(n.x * 0.5, 1, 0)..normalize());
    final upT =
        (upE * math.cos(tilt) + n * math.sin(tilt) * 0.6
              ..add(Vector3(0, 0, -0.25)))
            .normalized();
    var out = Vector3(0.55, 0, 1) - upT * Vector3(0.55, 0, 1).dot(upT);
    if (earKind == 'dumbo') {
      out = Vector3(1, 0.1, 0.35) - upT * Vector3(1, 0.1, 0.35).dot(upT);
    }
    ear = RatEarSpec(
      earBase,
      upT,
      out.normalized(),
      eh * hu * ek,
      ew * hu * math.sqrt(ek),
    );

    // The nose pad on the snout's tip.
    noseAt = h.point(0.985, 0.25) + Vector3(0, 0, 0.01 * hu);
    noseSize =
        switch (noseKind) {
          'button' => 0.34,
          'broad' => 0.5,
          'split' => 0.36,
          _ => 0.26,
        } *
        hu *
        (0.6 + 0.4 * (sw / 0.4).clamp(0.6, 1.6));

    // Incisors: two long front teeth from under the nose.
    final tk = z('teeth');
    final lipZ = zAt(0.9), lipY = mouthY(0.9) + 0.04 * hu;
    final tw0 = hw(0.9);
    final (upLen, upW, low) = switch (teeth) {
      'hidden' => (0.0, 0.0, 0.0),
      'buck' => (0.42, 0.13, 0.22),
      'big' => (0.55, 0.2, 0.3),
      'long' => (0.75, 0.12, 0.35),
      _ => (0.24, 0.1, 0.0),
    };
    toothWidth = math.min(upW * hu * math.sqrt(tk), tw0);
    if (upLen == 0) {
      upperTooth = null;
      lowerTooth = null;
    } else {
      final root = Vector3(toothWidth * 0.55, lipY, lipZ);
      final len = upLen * hu * tk;
      upperTooth = (root, root + Vector3(0, -len, 0.18 * len));
      if (low > 0) {
        final jr = Vector3(
          toothWidth * 0.5,
          mouthY(0.82) - 0.06 * hu,
          zAt(0.8),
        );
        final ll = low * hu * tk;
        lowerTooth = (jr, jr + Vector3(0, ll, 0.3 * ll));
      } else {
        lowerTooth = null;
      }
    }

    // Whiskers: fanned from the muzzle's sides.
    final wk = z('whiskers');
    final (count, len, droop, spread) = switch (whiskers) {
      'none' => (0, 0.0, 0.0, 0.0),
      'short' => (4, 0.9, 0.05, 0.5),
      'wild' => (6, 2.0, -0.1, 1.0),
      'droopy' => (5, 1.9, 0.55, 0.45),
      _ => (5, 1.6, 0.12, 0.6),
    };
    final ws = <RatWhisker>[];
    for (var i = 0; i < count; i++) {
      final f = count == 1 ? 0.5 : i / (count - 1);
      final root =
          h.point(0.78 - 0.06 * f, 1.15 + 0.35 * f) + Vector3(0, 0, 0.0);
      final a = (f - 0.5) * spread;
      final dir = Vector3(
        0.85,
        math.sin(a) * 0.9 - droop - 0.15 * f,
        -0.35 + 0.25 * math.cos(a),
      )..normalize();
      ws.add((root, root + dir * (len * hu * wk * (0.8 + 0.3 * (i % 2)))));
    }

    // Legs.
    final lk = z('legs');
    final legR = 0.045 * u * bodyK;
    final (fUp, fLow, fHand, hTh, hSh, hFoot) = switch (legs) {
      'long' => (0.15, 0.15, 0.07, 0.17, 0.2, 0.17),
      'short' => (0.08, 0.07, 0.06, 0.1, 0.1, 0.11),
      'kangaroo' => (0.08, 0.08, 0.05, 0.2, 0.26, 0.28),
      'digger' => (0.09, 0.08, 0.1, 0.11, 0.11, 0.12),
      _ => (0.11, 0.11, 0.06, 0.13, 0.15, 0.14),
    };
    double m(double x) => x * u * lk * math.pow(bodyK, 0.5);
    // Hind: hip, knee forward and down, the heel back, a long flat foot.
    final hip =
        tc +
        Vector3(torsoWidth * 0.36, -0.12 * torsoHeight, -0.3 * torsoLength);
    // (Kangaroo legs crouch deep: long bones folded under the haunch.)
    final roo = legs == 'kangaroo';
    final knee =
        hip +
        ((roo ? Vector3(0.12, -0.28, 0.95) : Vector3(0.12, -0.45, 0.88))
              ..normalize()) *
            m(hTh);
    final ankle =
        knee +
        ((roo ? Vector3(0.04, -0.45, -0.89) : Vector3(0.04, -0.7, -0.72))
              ..normalize()) *
            m(hSh);
    final toe = ankle + (Vector3(0.05, -0.08, 1)..normalize()) * m(hFoot);
    final hindR = legR * (legs == 'kangaroo' ? 1.4 : 1.0);
    hind = RatLegSpec(hip, knee, ankle, toe, hindR);
    // The root stands so the hind heel and toes are on the ground.
    standHeight = -math.min(ankle.y, toe.y) + hindR * 0.66;
    // Front: shoulder, elbow back, the wrist under it, the paw forward;
    // they reach the ground whatever the build.
    final shoulder =
        tc +
        Vector3(torsoWidth * 0.34, -0.22 * torsoHeight, 0.32 * torsoLength);
    final groundY = -standHeight + legR * 0.56;
    final reach = shoulder.y - groundY;
    final ups = fUp / (fUp + fLow);
    final elbow =
        shoulder + Vector3(0.01, -reach * ups * 0.92, -0.25 * reach * ups);
    final wrist = Vector3(
      elbow.x,
      groundY + m(fHand) * 0.12,
      elbow.z + 0.12 * reach,
    );
    final paw = wrist + Vector3(0.0, -m(fHand) * 0.1, m(fHand));
    front = RatLegSpec(shoulder, elbow, wrist, paw, legR * 0.85);

    // The tail: from the rump, back and down to the ground, then along.
    final (tLen, tR) = switch (tail) {
      'none' => (0.0, 0.0),
      'short' => (0.45, 0.042),
      'thick' => (0.75, 0.075),
      'tufted' => (1.35, 0.028),
      'bushy' => (0.85, 0.05),
      _ => (1.1, 0.034),
    };
    final tailLen = tLen * u * z('tail');
    final root = torso.point(-0.97, math.pi * 0.85) + Vector3(0, 0, 0);
    final pts = <Vector3>[];
    final radii = <double>[];
    const n5 = 5;
    for (var i = 0; i <= n5; i++) {
      final f = i / n5;
      // (Down off the rump in its first third, then trailing on the
      // ground in a gentle curve.)
      final drop = math.min(1.0, f * 2.6);
      final r = tR * u * bodyK * (1 - 0.75 * f) + 0.004 * u;
      // (It lies just on the ground once down: never through it.)
      final floor =
          -standHeight +
          r * 1.15 +
          (tail == 'tufted' || tail == 'bushy' ? 0.02 * u : 0);
      final y = root.y - (root.y - floor) * _smooth(0, 1, drop);
      final zz = root.z - tailLen * f;
      final xx = 0.08 * tailLen * math.sin(f * math.pi * 1.2) * f;
      pts.add(Vector3(xx, tail == 'none' ? root.y : math.max(y, floor), zz));
      radii.add(r);
    }
    tailPoints = pts;
    // (Whiskers droop no lower than the ground.)
    final floorW = -standHeight + 0.004 * u;
    whiskerList = [
      for (final (a, b) in ws)
        (a, b.y < floorW ? Vector3(b.x, floorW, b.z) : b),
    ];
    tailRadii = radii;
  }

  /// The right side's twin of a left point.
  static Vector3 mirror(Vector3 v) => Vector3(-v.x, v.y, v.z);
}
