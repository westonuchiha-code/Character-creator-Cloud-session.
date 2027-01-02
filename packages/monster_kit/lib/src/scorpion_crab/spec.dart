/// A scorpion / crab design turned into sizes and shapes, in metres: the
/// shell, what sits behind it (scorpion segments, a crab's tucked tail, a
/// hermit's spiral shell or a horseshoe crab's spined plate), claws, tail,
/// legs, eyes and feelers. Every part is placed from what it sits on (the
/// claws and legs round the shell's rim, the tail from the back's end,
/// the eyes on the shell's front), and then checked against the rest: a
/// tail that would curl into the back or the spiral shell curls less, a
/// claw that would cross the other or reach under the ground turns out
/// or up. So every part fits every shell, back and leg count.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../registry.dart';
import '../spider/spec.dart' show LegSpec, Lofted;

double _round(double s, double a) =>
    math.pow(math.max(0.0, 1 - math.pow(s.abs(), a)), 1 / a).toDouble();

const _deg = math.pi / 180;

/// A way in body space: [yaw] round from straight ahead toward [side]
/// (1 its left, +X), [rise] above level.
Vector3 scDir(double yaw, int side, double rise) => Vector3(
  side * math.sin(yaw) * math.cos(rise),
  math.sin(rise),
  math.cos(yaw) * math.cos(rise),
);

/// A tail's way: [theta] round from straight ahead (+Z, 0) up (pi/2) to
/// straight back (pi), in the middle plane.
Vector3 tailDir(double theta) => Vector3(0, math.sin(theta), math.cos(theta));

/// A claw's angles (body space): each segment's way round from straight
/// ahead toward its side (yaw) and its rise above level.
class ClawAngles {
  const ClawAngles(
    this.armYaw,
    this.armRise,
    this.foreYaw,
    this.foreRise,
    this.handYaw,
    this.handRise,
  );

  /// From degrees.
  const ClawAngles.deg(
    double armYaw,
    double armRise,
    double foreYaw,
    double foreRise,
    double handYaw,
    double handRise,
  ) : this(
        armYaw * _deg,
        armRise * _deg,
        foreYaw * _deg,
        foreRise * _deg,
        handYaw * _deg,
        handRise * _deg,
      );
  final double armYaw, armRise, foreYaw, foreRise, handYaw, handRise;

  ClawAngles lerp(ClawAngles o, double t) => ClawAngles(
    armYaw + (o.armYaw - armYaw) * t,
    armRise + (o.armRise - armRise) * t,
    foreYaw + (o.foreYaw - foreYaw) * t,
    foreRise + (o.foreRise - foreRise) * t,
    handYaw + (o.handYaw - handYaw) * t,
    handRise + (o.handRise - handRise) * t,
  );

  ClawAngles copyWith({
    double? armYaw,
    double? foreYaw,
    double? handYaw,
    double? armRise,
    double? foreRise,
    double? handRise,
  }) => ClawAngles(
    armYaw ?? this.armYaw,
    armRise ?? this.armRise,
    foreYaw ?? this.foreYaw,
    foreRise ?? this.foreRise,
    handYaw ?? this.handYaw,
    handRise ?? this.handRise,
  );

  (double, double) segment(int k) => switch (k) {
    0 => (armYaw, armRise),
    1 => (foreYaw, foreRise),
    _ => (handYaw, handRise),
  };
}

/// Where a claw's parts are (body space) at some angles: shoulder, elbow,
/// wrist and knuckle (the palm's end), the hand's frame ([along] the
/// palm, [open]: the side the moving finger is on, [hinge] = along x
/// open), the fixed finger's path and the moving finger's.
class ClawPoints {
  ClawPoints(
    this.shoulder,
    this.elbow,
    this.wrist,
    this.knuckle,
    this.along,
    this.open,
    this.hinge,
    this.fixed,
    this.moving,
  );
  final Vector3 shoulder, elbow, wrist, knuckle, along, open, hinge;
  final List<Vector3> fixed, moving;
}

/// One claw: its [side], shoulder (body space), lengths and thicknesses,
/// how it opens and how it rests.
class ClawSpec {
  ClawSpec({
    required this.side,
    required this.shoulder,
    required this.armLength,
    required this.foreLength,
    required this.palmLength,
    required this.fingerLength,
    required this.armRadius,
    required this.palmRadius,
    required this.fingerRadius,
    required this.upright,
    required this.rest,
    this.armOut,
  });

  /// The furthest out its arm swings while it is low (null: as far as a
  /// move says): what stands beside it has no more room.
  final double? armOut;
  final int side;
  final Vector3 shoulder;
  final double armLength, foreLength, palmLength, fingerLength;
  final double armRadius, palmRadius, fingerRadius;

  /// Opens up and down, its moving finger on top (a crab's); else side to
  /// side, the moving finger outside (a scorpion's).
  final bool upright;
  ClawAngles rest;

  String get suffix => side > 0 ? 'L' : 'R';

  /// Its parts at [a] (body space).
  ClawPoints points(ClawAngles a) {
    final d1 = scDir(a.armYaw, side, a.armRise);
    final d2 = scDir(a.foreYaw, side, a.foreRise);
    final d3 = scDir(a.handYaw, side, a.handRise);
    final elbow = shoulder + d1 * armLength;
    final wrist = elbow + d2 * foreLength;
    final knuckle = wrist + d3 * palmLength;
    final h = Vector3(side * math.sin(a.handYaw), 0, math.cos(a.handYaw));
    final up = Vector3(0, 1, 0);
    final Vector3 open;
    if (upright) {
      open = h * -math.sin(a.handRise) + up * math.cos(a.handRise);
    } else {
      open = h.cross(up) * -side.toDouble();
    }
    open.normalize();
    final hinge = d3.cross(open)..normalize();
    final p = palmRadius, f = fingerLength, r = fingerRadius;
    // The fixed finger leaves the palm's inner edge and bends a little
    // toward the moving one; the moving finger meets its tip.
    final f0 = knuckle - open * (p * 0.45);
    final fixed = [
      f0,
      f0 + d3 * (f * 0.55) + open * (r * 0.25),
      f0 + d3 * f + open * (r * 0.9),
    ];
    final m0 = knuckle + open * (p * 0.5);
    final tipB = -p * 0.45 + r * 0.9 + r * 1.9;
    final m1 =
        knuckle +
        d3 * (f * 0.5) +
        open * (p * 0.5 + (tipB - p * 0.5) * 0.35 + p * 0.12);
    final moving = [m0, m1, knuckle + d3 * (f * 1.02) + open * tipB];
    return ClawPoints(
      shoulder.clone(),
      elbow,
      wrist,
      knuckle,
      d3,
      open,
      hinge,
      fixed,
      moving,
    );
  }

  /// Sample points of its hand and fingers at [a], each with its
  /// thickness: what must stay its own side of the middle, and off the
  /// ground.
  List<(Vector3, double)> handSamples(ClawAngles a) {
    final c = points(a);
    return [
      (c.elbow, armRadius),
      (c.wrist, armRadius * 1.1),
      ((c.wrist + c.knuckle) / 2, palmRadius),
      (c.knuckle, palmRadius * 0.9),
      for (final p in c.fixed) (p, fingerRadius),
      for (final p in c.moving) (p, fingerRadius),
    ];
  }

  /// [a] with its hand turned out (then, for a hand too big for its arm
  /// to keep its side so, its forearm and arm swung out too) and, if
  /// [low] is given, its arm raised (then its forearm and hand), a step
  /// at a time, until it keeps a gap of [gap] from the middle and stays
  /// above [low] (body space). Raising never goes past steep (an arm
  /// tipped over the top would swing its hand across).
  ClawAngles safe(ClawAngles a, double gap, {double? low}) {
    const step = 6 * _deg;
    var out = armOut == null
        ? a
        : a.copyWith(armYaw: math.min(a.armYaw, armOut!));
    for (var k = 0; k < 90; k++) {
      var inner = double.infinity, lo = double.infinity;
      for (final (p, r) in handSamples(out)) {
        inner = math.min(inner, side * p.x - r);
        lo = math.min(lo, p.y - r);
      }
      final sideOk = inner >= gap, lowOk = low == null || lo >= low;
      if (sideOk && lowOk) break;
      if (!lowOk && out.armRise < 55 * _deg) {
        out = out.copyWith(armRise: out.armRise + step);
      } else if (!lowOk && out.foreRise < 55 * _deg) {
        out = out.copyWith(foreRise: out.foreRise + step);
      } else if (!lowOk && out.handRise < 40 * _deg) {
        out = out.copyWith(handRise: out.handRise + step);
      } else if (sideOk) {
        break;
      } else if (out.handYaw < 30 * _deg) {
        out = out.copyWith(handYaw: out.handYaw + step);
      } else if (out.foreYaw < 75 * _deg) {
        out = out.copyWith(
          foreYaw: out.foreYaw + step,
          handYaw: out.handYaw + step,
        );
      } else if (out.armYaw < (armOut ?? 120 * _deg)) {
        out = out.copyWith(
          armYaw: out.armYaw + step,
          foreYaw: out.foreYaw + step,
          handYaw: out.handYaw + step,
        );
      } else {
        break;
      }
    }
    return out;
  }
}

/// A tail: its [points] from the root (body space) with each segment's
/// thickness at its start ([radii]), the joints at its points but the
/// last, and the tip's way.
class TailSpec {
  TailSpec(this.kind, this.points, this.radii, this.thetas, this.tipTheta);
  final String kind;
  final List<Vector3> points;
  final List<double> radii;

  /// Each segment's way ([tailDir]).
  final List<double> thetas;

  /// The tip's way (segmented tails).
  final double tipTheta;

  int get joints => points.length - 1;

  static String jointName(int i) => 'tail${i + 1}';
}

/// A stalk eye or a feeler: from [base] (body space) along its angles.
class StalkSpec {
  StalkSpec(
    this.side,
    this.base,
    this.yaw,
    this.rise,
    this.length,
    this.radius,
  );
  final int side;
  final Vector3 base;
  final double yaw, rise, length, radius;

  Vector3 get dir => scDir(yaw, side, rise);
  Vector3 get end => base + dir * length;
  String get suffix => side > 0 ? 'L' : 'R';
}

/// An eye: a dome at [at] (body space) looking along [normal].
class ScEye {
  ScEye(this.at, this.normal, this.radius);
  final Vector3 at, normal;
  final double radius;
}

/// A spiral shell of stones: a stair that winds up round [axis] from [foot],
/// [wide0] across from its middle where it starts (in front) and narrower
/// every turn, [high] to its point.
class StoneCoil {
  StoneCoil(this.foot, this.axis, this.wide0, this.high, this.stretch);

  /// How much wider across the body it is than along it.
  final double stretch;
  final Vector3 foot, axis;
  final double wide0, high;

  /// How many stones, what each takes of a turn (no whole number of them to a
  /// turn: a joint over a joint would look sawn), and how much narrower each
  /// turn is.
  static const stones = 19, step = 2 * math.pi / 6.5, shrink = 0.64;

  late final Vector3 _front = (Vector3(0, 0, 1) - axis * axis.z).normalized();
  late final Vector3 _side = axis.cross(_front);

  double _left(double phi) => math.pow(shrink, phi / (2 * math.pi)).toDouble();

  /// How far from its middle it is outside at [phi].
  double wide(double phi) => wide0 * _left(phi);

  /// How high the underside of the turn is at [phi].
  double low(double phi) => high * (1 - _left(phi));

  /// Whether [p] is in it, with [r] to spare.
  bool holds(Vector3 p, double r) {
    final q = p - foot;
    q.x /= stretch;
    final t = q.dot(axis);
    if (t < -r || t > high + r) return false;
    final across = (q - axis * t).length;
    final turn = math.atan2(q.dot(_side), q.dot(_front)) % (2 * math.pi);
    if (t < 0) return across < wide(turn) + r;
    for (var phi = turn - 2 * math.pi; phi < 40; phi += 2 * math.pi) {
      if (t < low(phi + 2 * math.pi)) {
        return across < wide(math.max(0, phi)) + r;
      }
    }
    return across < r;
  }

  /// How low its underside comes.
  double get lowest =>
      [for (var k = 0; k < 6; k++) at(k * step, 0.85, -0.12).y]
          .reduce(math.min);

  /// Straight out from its middle at [phi], and on round it.
  Vector3 out(double phi) => _front * math.cos(phi) + _side * math.sin(phi);
  Vector3 on(double phi) => _side * math.cos(phi) - _front * math.sin(phi);

  /// At [phi], [far] of the way out and [up] of the way up that turn.
  Vector3 at(double phi, double far, double up) => spread(
    foot +
        out(phi) * (wide(phi) * far) +
        axis * (low(phi) + (low(phi + 2 * math.pi) - low(phi)) * up),
  );

  /// [p] of a coil as wide as it is long, on this one.
  Vector3 spread(Vector3 p) =>
      Vector3(foot.x + (p.x - foot.x) * stretch, p.y, p.z);
}

/// Everything about one scorpion / crab, in metres, body space: origin at
/// the body joint (the shell's middle), +Z forward, +X its left, +Y up.
/// The body joint stands [height] above the ground at rest.
class ScorpionCrabSpec {
  ScorpionCrabSpec._(this.design);
  final MonsterDesign design;

  late final String shellKind,
      backKind,
      plates,
      pattern,
      clawKind,
      clawHold,
      tailKind,
      tipKind,
      legType,
      stance,
      legMarks,
      eyeKind,
      eyeLook,
      jaws,
      feelerKind;
  late final bool clearLegs;

  /// The unit every size is in (the size slider, metres).
  late final double u;
  late final Lofted shell;

  /// The back's pieces (body space): scorpion segments, the horseshoe
  /// plate; empty for a tucked or spiral back.
  late final List<Lofted> backPlates;

  /// The spiral shell's path and thickness (body space; empty if none),
  /// its mouth's middle.
  late final List<Vector3> spiralPath;
  late final List<double> spiralRadii;

  /// How it winds when it is made of stones.
  StoneCoil? stoneCoil;

  /// How much wider than tall each of its rings is (its mouth flares out
  /// round the body, the coil settles round).
  late final List<double> spiralWide;

  /// How far along the shell (-1 back .. 1 front) the spiral's mouth
  /// rings it: everything behind is tucked inside.
  static const spiralMouthAt = -0.3;

  /// Where the back hangs (body space; null: tucked, no joint).
  late final Vector3? backJoint;
  late final double backLength;
  late final List<ClawSpec> claws;
  late final TailSpec? tail;
  late final List<LegSpec> legs;
  late final List<ScEye> eyes;

  /// Stalk eyes (empty: eyes sit on the shell).
  late final List<StalkSpec> stalks;

  /// Feelers: antennae (one piece each) or whips (two each: [whipTips]).
  late final List<StalkSpec> feelers;
  late final List<StalkSpec> whipTips;
  late final double height;
  late final Map<String, int> colors;

  /// Made out of stones: thicker than its own shapes all over.
  bool get stony => design.parts['elementSkin'] == 'rockMade';

  /// How far each hand keeps from the middle, of its size.
  double get handGap => stony ? 0.035 : 0.015;

  int get pairs => legs.length ~/ 2;
  String get tailParent => backJoint == null ? 'body' : 'back';

  factory ScorpionCrabSpec(MonsterDesign d) {
    final s = ScorpionCrabSpec._(MonsterKit.repair(d));
    s._build(MonsterKit.of('scorpionCrab')!);
    return s;
  }

  /// Whether [p] (body space) is inside the shell, the back or the spiral
  /// shell, with [r] to spare.
  bool inBody(Vector3 p, double r) {
    if (_inLoft(shell, p, r)) return true;
    for (final b in backPlates) {
      if (_inLoft(b, p, r)) return true;
    }
    return inSpiral(p, r);
  }

  /// Whether [p] is inside the spiral shell's tube (each length between
  /// two rings, its size and width going from one to the next), with [r]
  /// to spare.
  bool inSpiral(Vector3 p, double r) {
    if (stoneCoil case final c?) return c.holds(p, r);
    for (var i = 0; i + 1 < spiralPath.length; i++) {
      final a = spiralPath[i], ab = spiralPath[i + 1] - a;
      final len2 = ab.length2;
      final f = len2 < 1e-12 ? 0.0 : ((p - a).dot(ab) / len2).clamp(0.0, 1.0);
      final d = p - (a + ab * f);
      final rad = spiralRadii[i] + (spiralRadii[i + 1] - spiralRadii[i]) * f;
      final wide = spiralWide[i] + (spiralWide[i + 1] - spiralWide[i]) * f;
      final w = rad * wide + r, h = rad + r;
      if (h <= 0 || w <= 0) continue;
      final x = d.x / w;
      if (x * x + (d.y * d.y + d.z * d.z) / (h * h) < 1) return true;
    }
    return false;
  }

  static bool _inLoft(Lofted l, Vector3 p, double r) {
    final q = p - l.centre;
    final cp = math.cos(l.pitch), sp = math.sin(l.pitch);
    final y = q.y * cp + q.z * sp, z = -q.y * sp + q.z * cp;
    final half = l.length / 2 + r;
    final s = z / (l.length / 2);
    if (z.abs() >= half) return false;
    final sc = s.clamp(-1.0, 1.0);
    final w = l.width / 2 * l.wp(sc) + r, h0 = l.height / 2 * l.hp(sc);
    final h = (y >= 0 ? h0 : h0 * l.bottom) + r;
    if (w <= 0 || h <= 0) return false;
    final x = q.x / w, yy = y / h;
    return x * x + yy * yy < 1;
  }

  void _build(MonsterType t) {
    final d = design;
    String p(String id) => t.slot(id)!.valueIn(d);
    double z(String id) => t.slider(id)!.valueIn(d);
    shellKind = p('shell');
    backKind = p('back');
    plates = p('plates');
    pattern = p('pattern');
    clawKind = p('claws');
    clawHold = p('clawHold');
    tailKind = p('tail');
    tipKind = p('tailTip');
    legType = p('legType');
    stance = p('stance');
    legMarks = p('legMarks');
    clearLegs = p('legFinish') == 'glass';
    eyeKind = p('eyes');
    eyeLook = p('eyeLook');
    jaws = p('jaws');
    feelerKind = p('feelers');
    colors = {for (final c in t.channels) c.id: c.valueIn(d)};
    u = z('size');

    // The shell.
    final sk = z('shell');
    final (sl, sw, sh, se, sb) = switch (shellKind) {
      'round' => (0.4, 0.56, 0.2, 2.0, 0.45),
      'wide' => (0.34, 0.7, 0.15, 2.0, 0.45),
      'pear' => (0.48, 0.46, 0.24, 2.0, 0.5),
      'dome' => (0.52, 0.6, 0.2, 2.0, 0.2),
      'box' => (0.38, 0.48, 0.2, 3.4, 0.5),
      'keel' => (0.46, 0.7, 0.36, 1.45, 0.4),
      _ => (0.32, 0.26, 0.11, 2.6, 0.5),
    };
    shell = Lofted(
      centre: Vector3.zero(),
      // (One of stones needs its limbs' roots further apart.)
      length: (stony ? math.max(sl, 0.4) : sl) * u * sk,
      width: sw * u * sk,
      height: sh * u * sk,
      e: se,
      bottom: sb,
      wp: switch (shellKind) {
        'round' => (s) => _round(s, 2.2) * (1 + 0.06 * s),
        'wide' =>
          (s) => s >= 0.15
              ? _round((s - 0.15) / 0.85, 1.5)
              : _round((0.15 - s) / 1.15, 1.9),
        'pear' => (s) => _round(s, 2) * (1 - 0.45 * (s + 1) / 2) * 1.3,
        'dome' =>
          (s) => s >= -0.45
              ? _round((s + 0.45) / 1.45, 2.2)
              : 1 - 0.25 * ((-0.45 - s) / 0.55),
        'box' => (s) => _round(s, 3.5) * (1 - 0.08 * s),
        'keel' =>
          (s) => s >= 0.3
              ? _round((s - 0.3) / 0.7, 1.7)
              : _round((0.3 - s) / 1.3, 1.5),
        _ => (s) => _round(s, 3) * (1 - 0.28 * s),
      },
      hp: switch (shellKind) {
        'pear' => (s) => _round(s, 2) * (1 - 0.15 * s),
        'dome' => (s) => _round(s, 2.6),
        'box' => (s) => _round(s, 3) * (1 - 0.1 * s),
        'keel' => (s) => _round(s, 3) * (1 - 0.1 * s),
        'scorpion' => (s) => _round(s, 2.5) * (1 - 0.1 * s),
        _ => (s) => _round(s, 2.0),
      },
    );

    // The back.
    final bk = z('back');
    final rearZ = -shell.length / 2;
    final parts = <Lofted>[];
    final spiral = <Vector3>[], spiralR = <double>[];
    Vector3? backAt;
    var backLen = 0.0;
    Vector3 tailRoot;
    final rearW = math.max(0.18 * u, shell.width * shell.wp(-0.7) * 0.95);
    switch (backKind) {
      case 'segments':
        backLen = 0.5 * u * bk;
        const n = 7;
        final step = backLen / n;
        final z0 = rearZ * 0.75;
        backAt = Vector3(0, 0, z0);
        for (var i = 0; i < n; i++) {
          final f = (i + 0.5) / n;
          final w =
              rearW *
              (1.0 + 0.2 * math.sin(math.pi * f)) *
              (i == n - 1 ? 0.78 : 1);
          final h = math.max(w * 0.42, shell.height * 0.7);
          final last = i == n - 1;
          parts.add(
            Lofted(
              centre: Vector3(0, h * 0.08, z0 - step * (i + 0.5)),
              length: step * 1.4,
              width: w,
              height: h,
              e: 2.4,
              bottom: 0.55,
              wp: last
                  ? (s) => _round(s, 5) * (0.62 + 0.38 * (s + 1) / 2)
                  : (s) => _round(s, 5),
              hp: (s) => _round(s, 4) * (0.82 + 0.18 * (1 - s) / 2),
            ),
          );
        }
        final lastP = parts.last;
        tailRoot = lastP.centre - Vector3(0, 0, lastP.length * 0.32);
      case 'plate':
        backLen = 0.34 * u * bk;
        final z0 = rearZ * 0.85;
        backAt = Vector3(0, 0, z0);
        final w = math.max(rearW, shell.width * 0.8);
        parts.add(
          Lofted(
            centre: Vector3(0, 0, z0 - backLen / 2),
            length: backLen,
            width: w,
            height: math.max(0.09 * u * bk, shell.height * 0.5),
            e: 2.0,
            bottom: 0.3,
            wp: (s) => _round(s, 3) * (0.55 + 0.45 * (s + 1) / 2),
            hp: (s) => _round(s, 2.5),
          ),
        );
        tailRoot = Vector3(0, 0, z0 - backLen * 0.92);
      case 'spiral':
        // A hermit's shell the body's back end is tucked into: its mouth
        // (facing forward) rings the shell a third of the way from its
        // back end, round the body's middle, with room to spare round the
        // shell's top and sides (it flares wider than tall to fit a wide
        // crab, and grows only as far as it must); it runs straight back
        // over the body's back end, then the coil rises behind and over.
        // The back slider sizes the coil, never the mouth: every body
        // fits its shell.
        const lean = 15 * _deg;
        final ring = [
          for (var k = 0; k < 32; k++)
            shell.point(spiralMouthAt, 2 * math.pi * k / 32),
        ];
        var top = -double.infinity, bot = double.infinity;
        for (final q in ring) {
          top = math.max(top, q.y);
          bot = math.min(bot, q.y);
        }
        final h = top - bot;
        final mz = shell.point(spiralMouthAt, 0).z;
        var rm = h * 0.62;
        final yc = bot + 0.56 * h;
        var wide0 = 1.0;
        for (var tries = 0; tries < 40; tries++) {
          wide0 = 1.0;
          var fits = true;
          for (final q in ring) {
            final dy = (q.y - yc) / rm;
            final room = 0.85 - dy * dy;
            if (q.y < bot + 0.12 * h) continue;
            if (room <= 0.05) {
              fits = false;
              break;
            }
            wide0 = math.max(wide0, q.x.abs() / (rm * math.sqrt(room)));
          }
          if (fits && wide0 <= 2.4) break;
          rm *= 1.08;
        }
        final bkc = bk.clamp(0.75, 1.5);
        final big = rm * 1.25 * bkc;
        final mouth = Vector3(0, yc, mz);
        backAt = mouth.clone();
        final start = Vector3(0, yc, shell.point(-0.9, 0).z);
        final centre =
            start + Vector3(0, big * math.cos(lean), big * math.sin(lean));
        const steps = 16;
        const k = 0.26;
        final turn = 2.15 * math.pi;
        final wide = <double>[];
        spiral.add(mouth);
        spiralR.add(rm);
        wide.add(wide0);
        if (stony) {
          // (Of stones it is a whelk's: a stair of stones that winds up
          // round a leaning middle, each turn set in from the one under it,
          // so its winding is there to see from every side. Its first turn
          // is what the body's back end goes into, and is as wide as that
          // takes.)
          final into = [
            for (var sv = -0.95; sv <= spiralMouthAt + 1e-9; sv += 0.05)
              for (var k = -6; k <= 6; k++) shell.point(sv, k * math.pi / 12),
          ];
          final side = shell.point(spiralMouthAt, math.pi / 2).y;
          final axis = Vector3(0.14, 1, -0.3).normalized();
          // (Its underside just under all of that.)
          final foot = Vector3(0, side, (mz + start.z) / 2);
          foot.y -=
              0.04 * h +
              into.fold(0.0, (m, q) => math.max(m, -(q - foot).dot(axis))) /
                  axis.y;
          var wide0 = rm * 1.2, stretch = 1.0;
          StoneCoil make() => StoneCoil(
            // (Its front edge a little over its mouth, however wide it is.)
            foot +
                (Vector3(0, 0, 1) - axis * axis.z) *
                    (mz - foot.z - 0.55 * wide0),
            axis,
            wide0,
            math.max(
              wide0 * 2 * bkc * math.sqrt(stretch),
              (top - foot.y) * 1.12 / (1 - StoneCoil.shrink),
            ),
            stretch,
          );
          var c = make();
          while (!into.every((q) => c.holds(q, 0))) {
            stretch += 0.08;
            if (stretch > 1.5) {
              stretch = 1;
              wide0 *= 1.04;
            }
            c = make();
          }
          wide0 *= math.max(1, bkc);
          c = stoneCoil = make();
          // (It turns on the body in the thick of its first turn.)
          backAt = c.foot + c.axis * (c.low(2 * math.pi) * 0.45);
          spiral.clear();
          spiralR.clear();
          wide.clear();
          for (var i = 0; i <= StoneCoil.stones; i++) {
            final phi = i * StoneCoil.step;
            spiral.add(c.at(phi, 0.6, 0.5));
            spiralR.add(c.wide(phi) * 0.44);
            wide.add(1);
          }
        }
        for (var i = 0; i <= steps && !stony; i++) {
          final phi = turn * i / steps;
          final grow = math.exp(-k * phi);
          spiral.add(
            centre +
                Vector3(
                  -0.35 * rm * (1 - grow),
                  -big * grow * math.cos(lean + phi),
                  -big * grow * math.sin(lean + phi),
                ),
          );
          // (The mouth's ring is the body's; from there the coil's own
          // size takes over within two rings.)
          final own = 1 + (bkc - 1) * math.min(1.0, i / 2);
          spiralR.add(
            i == steps ? 0.0 : rm * own * grow * (1 - 0.15 * i / steps),
          );
          wide.add(1 + (wide0 - 1) * math.pow(grow, 3));
        }
        spiralWide = wide;
        backLen = stony ? stoneCoil!.wide0 * 2.2 : big * 2 + rm * 0.4;
        // (A tail comes out from under the shell's back end, at its rim.)
        tailRoot = stony
            // (Out from under the back of its stones.)
            ? stoneCoil!.at(math.pi, 0.8, 0.14)
            : Vector3(0, yc - rm * 0.72, start.z - rm * 0.72);
      default:
        backAt = null;
        tailRoot = Vector3(0, shell.height * 0.05, rearZ * 0.94);
    }
    if (backKind != 'spiral') spiralWide = const [];
    backPlates = parts;
    spiralPath = spiral;
    spiralRadii = spiralR;
    backJoint = backAt;
    backLength = backLen;

    // Legs, round the shell's rim behind the claws.
    final n = int.parse(p('legCount')) ~/ 2;
    final (lenK, thickK, ratios) = switch (legType) {
      'spindly' => (1.8, 0.62, const [0.38, 0.4, 0.22]),
      'spiky' => (1.15, 1.05, const [0.36, 0.38, 0.26]),
      'stout' => (0.8, 1.5, const [0.37, 0.37, 0.26]),
      'blade' => (1.1, 1.2, const [0.34, 0.32, 0.34]),
      _ => (1.0, 1.0, const [0.36, 0.38, 0.26]),
    };
    final base = u * 0.62 * z('legLength') * lenK * math.sqrt(sk);
    final thick = u * 0.028 * z('legThickness') * thickK * math.sqrt(sk);
    var (yaw0, yaw1, tilt, reach, hFactor) = switch (stance) {
      'sideways' => (72.0, 116.0, 0.5, 0.8, 0.26),
      'tall' => (62.0, 122.0, 0.25, 0.62, 0.42),
      'low' => (52.0, 132.0, 0.9, 0.94, 0.12),
      _ => (40.0, 140.0, 0.6, 0.78, 0.22),
    };
    // (Made of stones it is thicker all over: its legs stand spread out
    // evenly, each with room to swing past the next, its arms and its back.)
    final coil = stoneCoil != null;
    if (stony) {
      yaw0 = math.max(yaw0, 67);
      // (The last clear of a spiral shell, that is over them.)
      yaw1 = math.max(yaw1, coil ? 125 : 135);
    }
    final (hip0, hip1) = !stony ? (0.3, -0.65) : (0.46, coil ? -0.72 : -0.76);
    final room = stony
        ? shell.length / 2 * (hip0 - hip1) / math.max(1, n - 1) * 0.43
        : double.infinity;
    final legList = <LegSpec>[];
    for (var i = 0; i < n; i++) {
      final f = n == 1 ? 0.5 : i / (n - 1);
      final m = 0.92 + 0.12 * math.sin(math.pi * f) - 0.06 * f;
      final r = math.min(
        room,
        thick * (legType == 'paddle' && i == n - 1 ? 1.15 : 1),
      );
      final total = base * m;
      for (final side in const [1, -1]) {
        final along = hip0 + (hip1 - hip0) * f;
        final hip = shell.point(along, side * (math.pi / 2 + 0.5));
        hip.x += side * r * (stony ? 0.25 : -0.4);
        legList.add(
          LegSpec(
            pair: i,
            side: side,
            hip: hip,
            lengths: [for (final k in ratios) total * k],
            radius: r,
            restYaw: (yaw0 + (yaw1 - yaw0) * f) * _deg,
            footTilt: tilt,
            reach: reach,
            toeLift: switch (legType) {
              'stout' => r * 0.4,
              _ => r * 0.08,
            },
          ),
        );
      }
    }
    legs = legList;

    // How high it stands: the shortest leg's share, never so low that the
    // shell, the back or the spiral shell touches the ground.
    var shortest = double.infinity;
    for (final l in legs) {
      shortest = math.min(shortest, l.total);
    }
    var lowest = shell.lowest;
    for (final b in backPlates) {
      lowest = math.min(lowest, b.lowest);
    }
    for (var i = 0; i < spiralPath.length; i++) {
      lowest = math.min(
        lowest,
        stoneCoil?.lowest ?? spiralPath[i].y - spiralRadii[i],
      );
    }
    // (Thick legs' knuckles at the hips and a thick tail's root too.)
    for (final l in legs) {
      lowest = math.min(lowest, l.hip.y - l.radius * (stony ? 1.45 : 1.2));
    }
    if (tailKind != 'none') {
      lowest = math.min(
        lowest,
        tailRoot.y - 0.042 * u * z('tailThickness') * (stony ? 1.6 : 1.25),
      );
    }
    height = math.max(shortest * hFactor, -lowest + 0.05 * u);
    final ground = -height + 0.03 * u;

    // Claws, from the shell's front corners.
    final ck = z('clawSize'), ak = z('armLength');
    final clawList = <ClawSpec>[];
    if (clawKind != 'none') {
      for (final side in const [1, -1]) {
        var (pl, pr, fl, fr) = switch (clawKind) {
          'crusher' => (0.17, 0.085, 0.1, 0.034),
          'slender' => (0.15, 0.034, 0.15, 0.014),
          'spiny' => (0.16, 0.055, 0.12, 0.022),
          'fiddler' => (0.17, 0.08, 0.12, 0.03),
          'mitts' => (0.15, 0.09, 0.07, 0.04),
          'raptor' => (0.12, 0.045, 0.085, 0.02),
          'cleaver' => (0.21, 0.092, 0.19, 0.04),
          _ => (0.16, 0.055, 0.13, 0.022),
        };
        var k = ck * math.sqrt(sk);
        // (One always the bigger, as an old crab's are.)
        if (clawKind == 'cleaver') k *= side > 0 ? 1.12 : 0.88;
        if (clawKind == 'fiddler') {
          // One huge claw (its left), one small. The huge one goes by
          // the body: its palm never longer than 0.45 of the shell's
          // width (on a narrow scorpion body it is smaller, never
          // swamping it), and between 1.4 and 1.9 of a plain claw's
          // start size below that (the claw size slider moves it less);
          // the small one is always well under it.
          final huge = math.min(
            (1.2 + 0.4 * ck).clamp(1.4, 1.9) * math.sqrt(sk),
            0.45 * shell.width / (0.17 * u),
          );
          k = side > 0 ? huge : math.min(k * 0.5, huge * 0.6);
          if (side < 0) {
            (pl, pr, fl, fr) = (0.16, 0.05, 0.13, 0.02);
          }
        }
        final armR = 0.03 * u * math.sqrt(sk) * math.sqrt(math.max(k, 0.5));
        final shoulder = shell.point(
          stony ? 0.84 : 0.62,
          side * (math.pi / 2 + 0.55),
        );
        shoulder.x -= side * armR * 0.5;
        final hold = switch (clawHold) {
          'folded' => const ClawAngles.deg(62, -4, 0, -6, -62, -10),
          'raised' => const ClawAngles.deg(68, 38, 22, 72, -10, 48),
          _ => const ClawAngles.deg(55, 18, -4, -6, -14, -8),
        };
        final c = ClawSpec(
          side: side,
          shoulder: shoulder,
          armLength: 0.2 * u * ak * math.sqrt(sk),
          foreLength: 0.14 * u * ak * math.sqrt(sk),
          palmLength: pl * u * k,
          fingerLength: fl * u * k,
          armRadius: armR,
          palmRadius: pr * u * k,
          fingerRadius: fr * u * k,
          upright: switch (clawKind) {
            'pincer' || 'slender' || 'raptor' => false,
            _ => true,
          },
          rest: hold,
          armOut: stony ? 42 * _deg : null,
        );
        c.rest = c.safe(hold, handGap * u, low: ground);
        clawList.add(c);
      }
    }
    claws = clawList;

    // The tail: curled as far as it goes without running into the back
    // or the spiral shell; a drooping one stays off the ground.
    final tl = z('tailLength'), tt = z('tailThickness');
    TailSpec? tailSpec;
    if (tailKind != 'none') {
      final r = 0.042 * u * tt;
      switch (tailKind) {
        case 'curled' || 'straight':
          const fractions = [0.16, 0.17, 0.19, 0.21, 0.27];
          const curled = [165.0, 130.0, 95.0, 60.0, 30.0];
          const straight = [172.0, 168.0, 164.0, 162.0, 166.0];
          final len = 0.72 * u * tl;
          final tipLen = len * 0.24;
          TailSpec make(double c) {
            final thetas = [
              for (var i = 0; i < 5; i++)
                (straight[i] + (curled[i] - straight[i]) * c) * _deg,
            ];
            final pts = [tailRoot.clone()];
            for (var i = 0; i < 5; i++) {
              pts.add(pts.last + tailDir(thetas[i]) * (len * fractions[i]));
            }
            final tipTheta = thetas.last - (c > 0.5 ? 45 : 20) * _deg;
            pts.add(pts.last + tailDir(tipTheta) * tipLen);
            return TailSpec(
              tailKind,
              pts,
              [
                for (var i = 0; i < 6; i++)
                  r * (i == 0 ? 1.1 : 1 - 0.05 * i) * (i == 4 ? 1.08 : 1),
              ],
              thetas,
              tipTheta,
            );
          }

          bool clear(TailSpec s) {
            // (From the second segment on: the first starts in the back.)
            for (var i = 1; i < s.points.length - 1; i++) {
              for (final f in const [0.0, 0.5]) {
                final q = s.points[i] + (s.points[i + 1] - s.points[i]) * f;
                if (inBody(q, s.radii[i] * 0.9)) return false;
              }
            }
            final end = s.points.last + tailDir(s.tipTheta) * (tipLen * 0.8);
            if (inBody(end, r * 0.6)) return false;
            return true;
          }

          var c = tailKind == 'curled' ? 1.0 : 0.0;
          var spec = make(c);
          while (c > 0 && !clear(spec)) {
            c = math.max(0.0, c - 0.1);
            spec = make(c);
          }
          tailSpec = spec;
        case 'whip':
          final len = 1.0 * u * tl;
          final stalk = 0.08 * u * math.sqrt(tl);
          final up = tailRoot.y + height - 0.04 * u;
          final droop = math.min(
            10 * _deg,
            math.asin((up / len).clamp(0.0, 1.0)),
          );
          final thetas = [172 * _deg, math.pi + droop * 0.5, math.pi + droop];
          final pts = [tailRoot.clone()];
          pts.add(pts.last + tailDir(thetas[0]) * stalk);
          pts.add(pts.last + tailDir(thetas[1]) * (len * 0.5));
          pts.add(pts.last + tailDir(thetas[2]) * (len * 0.5));
          tailSpec = TailSpec(
            'whip',
            pts,
            [r * 0.7, r * 0.28, r * 0.2, r * 0.06],
            thetas,
            thetas.last,
          );
        default:
          final len = 0.7 * u * tl;
          final up = tailRoot.y + height - 0.03 * u - r;
          final droop = math.min(
            14 * _deg,
            math.asin((up / len).clamp(0.0, 1.0)),
          );
          final theta = math.pi + droop;
          tailSpec = TailSpec(
            'spike',
            [tailRoot.clone(), tailRoot + tailDir(theta) * len],
            [r * 1.2, 0],
            [theta],
            theta,
          );
      }
    }
    tail = tailSpec;

    // Eyes, on the shell's front, or on stalks.
    final cw = shell.width;
    ScEye eye(double s, double a, double k) => ScEye(
      shell.point(s, a),
      shell.normal(s, a),
      math.max(cw * k, 0.012 * u),
    );
    final eyeList = <ScEye>[];
    final stalkList = <StalkSpec>[];
    final er = 0.026 * u * math.sqrt(sk);
    switch (eyeKind) {
      case 'stalks' || 'tall':
        final tall = eyeKind == 'tall';
        for (final side in const [1, -1]) {
          final at = shell.point(0.9, side * 0.32);
          at.y -= er * 0.4;
          stalkList.add(
            StalkSpec(
              side,
              at,
              (tall ? 18 : 28) * _deg,
              (tall ? 72 : 52) * _deg,
              (tall ? 0.15 : 0.07) * u * math.sqrt(sk),
              er * (tall ? 0.42 : 0.5),
            ),
          );
        }
      case 'compound':
        eyeList
          ..add(eye(0.3, 0.95, 0.075))
          ..add(eye(0.3, -0.95, 0.075))
          ..add(eye(0.72, 0.1, 0.03))
          ..add(eye(0.72, -0.1, 0.03));
      case 'beads':
        for (final a in const [-0.62, -0.22, 0.22, 0.62]) {
          eyeList.add(eye(0.93, a, 0.045));
        }
      case 'glare':
        for (final side in const [1.0, -1.0]) {
          final at = shell.point(0.86, side * 0.62);
          eyeList.add(
            ScEye(at, Vector3(side * 0.3, 0.12, 1).normalized(), cw * 0.06),
          );
        }
      case 'single':
        final at = shell.point(0.9, 0);
        final r = math.max(cw * 0.105, 0.03 * u);
        at.y -= r * 0.35;
        eyeList.add(ScEye(at, Vector3(0, 0.12, 1).normalized(), r));
      default:
        // Two on a mound on top, a few small ones at each front corner.
        eyeList
          ..add(eye(0.42, 0.16, 0.09))
          ..add(eye(0.42, -0.16, 0.09));
        // (Made of stones, its own front corners stand over where those are.)
        for (final side
            in stony && shellKind == 'scorpion'
                ? const <double>[]
                : const [1.0, -1.0]) {
          for (var k = 0; k < 3; k++) {
            eyeList.add(eye(0.9 - 0.05 * k, side * (0.95 + 0.14 * k), 0.035));
          }
        }
    }
    eyes = eyeList;
    stalks = stalkList;

    // Feelers.
    final fl = <StalkSpec>[], tips = <StalkSpec>[];
    if (feelerKind == 'antennae') {
      for (final side in const [1, -1]) {
        final at = shell.point(0.97, side * 0.12);
        fl.add(
          StalkSpec(
            side,
            at,
            22 * _deg,
            35 * _deg,
            0.2 * u * math.sqrt(sk),
            0.006 * u,
          ),
        );
      }
    } else if (feelerKind == 'whips') {
      for (final side in const [1, -1]) {
        final at = shell.point(0.72, side * (math.pi / 2 + 0.25));
        final a = StalkSpec(side, at, 30 * _deg, 24 * _deg, 0.3 * u, 0.012 * u);
        fl.add(a);
        tips.add(
          StalkSpec(side, a.end, 16 * _deg, 8 * _deg, 0.5 * u, 0.008 * u),
        );
      }
    }
    feelers = fl;
    whipTips = tips;
  }

  /// Whether its eyes glare straight ahead.
  bool get eyesAhead => eyeKind == 'glare' || eyeKind == 'single';

  /// The leg [suffix] names ('L1' its left front leg).
  LegSpec leg(String suffix) => legs.firstWhere((l) => l.suffix == suffix);
}
