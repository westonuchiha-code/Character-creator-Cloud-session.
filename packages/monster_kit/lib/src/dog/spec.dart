/// A dog's measurements, worked out once from its design: the trunk, neck,
/// head and jaw, eyes, ears, nose, the four legs with their real joints
/// and the tail, all as shares of its size, so every part fits every
/// build: small or big, long and low, slender or heavy.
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

double _bell(double x, double at, double wide) =>
    math.exp(-math.pow((x - at) / wide, 2).toDouble());

/// One leg at rest (its left; body space): its four joints and the toes'
/// tips, and how thick its bones are.
///
/// Front: the shoulder, the elbow (back and down from it), the wrist
/// (straight under the elbow), the paw. Hind: the hip, the knee (forward
/// and down, by the belly), the hock (back and down: it bends backwards),
/// the paw.
class DogLegSpec {
  const DogLegSpec(
    this.top,
    this.mid,
    this.low,
    this.paw,
    this.toe,
    this.radius,
  );
  final Vector3 top, mid, low, paw, toe;
  final double radius;

  double get upper => (mid - top).length;
  double get lower => (low - mid).length;
  double get pastern => (paw - low).length;
}

/// One ear (its left): its foot on the head (body space), its axes (up
/// along it at its foot, out the way its hollow faces), its size, where
/// along it it folds (1: it does not) and the way it runs past the fold.
class DogEarSpec {
  const DogEarSpec(
    this.base,
    this.up,
    this.out,
    this.height,
    this.width,
    this.fold,
    this.hang,
  );
  final Vector3 base, up, out;
  final double height, width, fold;
  final Vector3 hang;

  /// The side to side way across it.
  Vector3 get across => up.cross(out).normalized();

  /// Where the fold is: the tip joint's place.
  Vector3 get foldAt => base + up * (height * fold);
}

/// A big cat's head, drawn as an outline: how wide it is, and where its
/// top and its underside run, in head units, at each place along it (0 the
/// back of the skull, 1 the stop, 2 the tip of the muzzle).
abstract final class _BigHead {
  static const _at = [
    0.0, 0.1, 0.3, 0.55, 0.8, 1.0, 1.14, 1.28, 1.46, 1.68, 1.86, 1.97, 2.0, //
  ];
  static const _wide = [
    0.0, 0.72, 1.16, 1.42, 1.5, 1.46, 1.3, 1.0, 0.84, 0.88, 0.84, 0.64, 0.0, //
  ];
  static const _top = [
    0.3, 0.8, 1.12, 1.26, 1.24, 1.12, 0.96, 0.74, 0.56, 0.4, 0.26, 0.1, -0.2, //
  ];
  static const _low = [
    0.0, -0.62, -0.9, -1.02, -1.04, -1.02, -1.0, -0.98, -0.96, -0.94, //
    -0.9, -0.82, -0.3,
  ];

  static double _of(List<double> ys, double q) {
    final x = q.clamp(0.0, 2.0);
    var i = 0;
    while (i + 2 < _at.length && x > _at[i + 1]) {
      i++;
    }
    final t = (x - _at[i]) / (_at[i + 1] - _at[i]);
    return ys[i] + (ys[i + 1] - ys[i]) * t;
  }

  static double wide(double q) => _of(_wide, q);
  static double top(double q) => _of(_top, q);
  static double low(double q) => _of(_low, q);

  /// Where it is widest: low, at the cheeks.
  static double mid(double q) => top(q) * 0.42 + low(q) * 0.58;
}

class DogSpec {
  DogSpec._(this.design);
  final MonsterDesign design;

  late final String build,
      headKind,
      earKind,
      eyeKind,
      tailKind,
      coat,
      pattern,
      points,
      collar;

  /// What it is made of instead of fur and skin ([dogFinishSlot]; 'none':
  /// itself): only painted.
  late final String finish;
  late final Map<String, int> colors;

  /// Whether this is a cat: the same skeleton, a cat's own proportions,
  /// head, ears, eyes and tail.
  bool get cat => design.type == 'cat';

  /// Its size (metres): a standard dog stands about this high at the
  /// shoulder. Every measure is a share of it.
  late final double u;
  late final double bulk;

  /// How heavy its shoulders and thighs are, and how big its paws (1: as
  /// its build's bones make them; a big cat's are more).
  late final double muscle, pawK;

  /// The trunk (body space): the chest deep in front, tucked up at the
  /// loin, the rump round.
  late final Section trunk;
  late final double trunkLength, chestWidth, chestDepth;

  /// The joints along the back: the loin (half way), the chest (between
  /// the shoulders), the neck's foot, the head (the top of the neck).
  late final Vector3 loinJoint, chestJoint, neckJoint, headJoint;
  late final double neckRadius;

  /// The head's shape and its unit (about half the skull's width).
  late final Section head;

  /// Whether its head is a big cat's: a broad skull, a deep blunt muzzle,
  /// a heavy brow over small eyes.
  bool get bigHead => cat && headKind == 'bigCat';

  /// The rings the head is lofted through (s).
  late final List<double> headRings;
  late final double hu;

  /// Where along the head (s) the forehead steps down to the muzzle.
  late final double stop;

  /// The lower jaw's hinge and shape, and the tongue's root on it.
  late final Vector3 jawJoint, tongueJoint;
  late final Section jaw;
  late final double tongueLength, tongueWidth;

  /// The mouth's line along the muzzle (head s to y).
  late final double Function(double s) mouthY;

  /// Each eye (its left): where, facing, radius.
  late final (Vector3, Vector3, double) eye;

  /// Where the eyes are on the head's painting: round it, and back from
  /// the nose.
  late final double eyeAcross, eyeAlong;

  /// How deep each eye sits in the head (a share of its radius: a cat's
  /// is big and lies nearly flush), and its middle, which its lid turns
  /// about.
  double get eyeSink => cat ? 0.5 : 0.42;
  Vector3 get eyeCentre => eye.$1 - eye.$2 * (eye.$3 * eyeSink);

  late final DogEarSpec ear;

  /// The nose's place (the muzzle's tip) and size.
  late final Vector3 noseAt;
  late final double noseSize;

  /// The upper and lower fangs' roots and tips (the left ones), and
  /// their width.
  late final (Vector3, Vector3) upperFang, lowerFang;
  late final double fangWidth;

  late final DogLegSpec front, hind;

  /// The tail's joints from its root (body space) and its tip, and its
  /// thickness at each.
  late final List<Vector3> tailPoints;
  late final List<double> tailRadii;

  /// How long the coat's fringes are (0: a short coat).
  late final double fringe;

  /// Whether the tail has a plume, and how long its tufts are at its
  /// root.
  bool get plumed =>
      fringe > 0 && coat != 'wire' ||
      tailKind == 'plume' ||
      tailKind == 'fluffy';
  double get plume =>
      math.max(fringe * 1.5, (tailKind == 'fluffy' ? 0.16 : 0.05) * u);

  /// How high the root (the hips) stands at rest; the paw joints' height
  /// off the ground.
  late final double standHeight, pawHeight;

  /// The collar's place round the neck (a share of the way up it).
  static const collarAt = 0.42;

  factory DogSpec(MonsterDesign d) {
    final s = DogSpec._(MonsterKit.repair(d));
    s._build(MonsterKit.of(d.type)!);
    return s;
  }

  void _build(MonsterType t) {
    final d = design;
    String p(String id) => t.slot(id)!.valueIn(d);
    double z(String id) => t.slider(id)!.valueIn(d);
    build = p('build');
    headKind = p('head');
    earKind = p('ears');
    eyeKind = p('eyes');
    tailKind = p('tail');
    coat = p('coat');
    pattern = p('pattern');
    points = p('points');
    collar = p('collar');
    finish = t.slot('finish')?.valueIn(d) ?? 'none';
    colors = {for (final c in t.channels) c.id: c.valueIn(d)};
    u = z('size');
    bulk = z('bulk');
    double extra(String id) => t.slider(id)?.valueIn(d) ?? 1.0;
    muscle = extra('muscle') * (build == 'bigCat' ? 1.22 : 1.0);
    pawK = extra('paws') * (build == 'bigCat' ? 1.22 : 1.0);

    // The build: trunk length, chest depth and width, how far the belly
    // tucks up, leg length, bone, neck length, head size.
    final (len, depth, width, tuck, legK, bone, neckK, headK) = cat
        // (A cat: long in the body for its height, a short neck, a big
        // round head, fine bones.)
        ? switch (build) {
            'slender' => (0.82, 0.36, 0.22, 0.4, 1.1, 0.66, 0.78, 1.0),
            'cobby' => (0.7, 0.5, 0.4, 0.04, 0.78, 1.05, 0.5, 1.26),
            'large' => (0.86, 0.48, 0.36, 0.1, 1.0, 1.08, 0.66, 1.12),
            'kitten' => (0.64, 0.44, 0.33, 0.08, 0.7, 0.9, 0.5, 1.5),
            // (A big one: long and deep in the chest, thick bones, a
            // strong neck, its head small for its body.)
            'bigCat' => (0.94, 0.42, 0.3, 0.5, 1.06, 1.1, 1.0, 0.88),
            _ => (0.76, 0.42, 0.3, 0.16, 0.95, 0.82, 0.6, 1.15),
          }
        : switch (build) {
            'slender' => (0.70, 0.40, 0.2, 0.58, 1.1, 0.74, 1.15, 0.92),
            'heavy' => (0.68, 0.5, 0.4, 0.14, 0.9, 1.45, 0.8, 1.2),
            'longLow' => (0.95, 0.38, 0.27, 0.2, 0.42, 1.05, 0.85, 1.0),
            'small' => (0.56, 0.38, 0.29, 0.26, 0.74, 0.9, 0.8, 1.22),
            _ => (0.66, 0.44, 0.31, 0.26, 1.0, 1.0, 1.0, 1.0),
          };
    final lk = z('legs') * legK;
    trunkLength = len * u * z('length');
    chestWidth = width * u * bulk;
    chestDepth = depth * u * math.pow(bulk, 0.6);
    final dd = chestDepth, ll = trunkLength;

    // The trunk: s from the rump (-1) to the chest's front (1); the hips
    // at s = -0.7, the shoulders at 0.66.
    final tLen = ll * 2 / 1.36;
    final tc = Vector3(0, 0, 0.7 * tLen / 2);
    double belly(double s) =>
        dd *
        (0.86 - 0.5 * tuck * _bell(s, -0.42, 0.42)) *
        _lerp(0.82, 1, _smooth(-0.9, -0.2, s));
    trunk = Section(
      centre: tc,
      length: tLen,
      width: (s) =>
          chestWidth /
          2 *
          _rnd(s, 2.6) *
          (1 - 0.22 * tuck * _bell(s, -0.38, 0.4)) *
          (1 - 0.1 * _smooth(0.5, 1, s)),
      top: (s) => dd * (cat ? 0.2 : 0.14) * _rnd(s, 2.6),
      bottom: (s) => belly(s) * _rnd(s, 2.4),
      // (The withers stand a little over the back; the croup slopes off.)
      lift: (s) =>
          dd *
          ((build == 'bigCat' ? 0.05 + 0.1 * muscle : 0.05) *
                  _bell(s, 0.62, 0.22) +
              // (A cat's rump stands higher than the middle of its back.)
              (cat ? 0.07 * _bell(s, -0.5, 0.35) : 0) -
              0.08 * _smooth(-0.55, -1, s)),
      e: 2.3,
    );
    double zAtT(double s) => tc.z + s * tLen / 2;
    loinJoint = Vector3(0, -0.02 * dd, zAtT(-0.05));
    chestJoint = Vector3(0, -0.06 * dd, zAtT(0.5));

    // The neck: up and forward from the chest's front.
    final neckLen = 0.2 * u * neckK * z('neck');
    neckJoint = Vector3(0, -0.12 * dd, zAtT(0.86));
    // (A big cat carries its head low, in line with its back.)
    final neckDir =
        (build == 'bigCat' ? Vector3(0, 0.4, 0.92) : Vector3(0, 0.62, 0.78))
          ..normalize();
    headJoint = neckJoint + neckDir * neckLen;
    neckRadius =
        (build == 'bigCat'
            ? 0.14 + 0.03 * muscle
            : cat
            ? 0.19
            : 0.165) *
        u *
        math.pow(bulk, 0.5) *
        (0.6 + 0.4 * bone);

    // The head: a skull and a muzzle, stepped at the stop.
    hu = (cat ? 0.19 : 0.16) * u * z('head') * headK;
    final (ml, cw, ch, mw0, mw1, mh0, mh1, drop, stopK) = cat
        // (A cat's head: a round skull, a short muzzle set low under big
        // eyes.)
        ? switch (headKind) {
            'wedge' => (0.42, 2.0, 2.0, 1.0, 0.6, 0.86, 0.6, 0.3, 0.3),
            'round' => (0.14, 2.75, 2.4, 1.45, 1.2, 0.95, 0.8, 0.46, 0.8),
            'flat' => (0.02, 2.8, 2.45, 1.55, 1.35, 0.95, 0.85, 0.36, 1.0),
            'broad' => (0.22, 3.05, 2.2, 1.65, 1.3, 1.0, 0.84, 0.42, 0.6),
            // (Its outline is drawn further down: [_BigHead].)
            'bigCat' => (1.0, 2.9, 2.1, 1.72, 1.55, 1.36, 1.24, 0.36, 0.5),
            _ => (0.2, 2.5, 2.25, 1.25, 0.95, 0.9, 0.74, 0.42, 0.6),
          }
        : switch (headKind) {
            'long' => (1.75, 1.65, 1.6, 1.05, 0.75, 1.05, 0.78, 0.2, 0.25),
            'blocky' => (1.05, 2.35, 1.95, 1.7, 1.5, 1.4, 1.2, 0.3, 0.85),
            'short' => (0.6, 2.4, 2.0, 1.85, 1.7, 1.35, 1.25, 0.3, 1.0),
            'fox' => (1.35, 1.9, 1.6, 0.95, 0.5, 0.85, 0.5, 0.3, 0.55),
            _ => (1.12, 2.15, 2.0, 1.4, 1.18, 1.2, 1.02, 0.38, 0.75),
          };
    final mLen = ml * hu * z('muzzle');
    const cranLen = 1.75;
    final headLen = cranLen * hu + mLen;
    final cs = -1 + cranLen * hu / headLen * 0.92;
    final cr = cranLen * hu / headLen * 1.06;
    stop = cs + cr * 0.62;
    double cranium(double s) =>
        math.sqrt(math.max(0, 1 - math.pow((s - cs) / cr, 2)));
    double mf(double s) => ((s - stop) / (1 - stop)).clamp(0.0, 1.0);
    double tipRound(double s) => s > 0.86
        ? math.sqrt(math.max(0, 1 - math.pow((s - 0.86) / 0.14, 2)))
        : 1;
    double snout(double a, double b, double s) => s < cs
        ? 0
        : _lerp(a, b, mf(s)) * tipRound(s) * _smooth(cs, cs + cr * 0.5, s);
    // (The muzzle sits lower than the skull's middle: the forehead steps
    // down to it, more for a deep stop.)
    double lift(double s) =>
        -drop * hu * _smooth(stop - 0.25 * (1.3 - stopK), stop + 0.12, s) -
        0.1 * hu * mf(s);
    double hw(double s) =>
        math.max(cw * cranium(s), snout(mw0, mw1, s)) * hu / 2;
    // (The head hangs forward of the neck's top, the muzzle a little
    // down.)
    final hc = headJoint + Vector3(0, 0.3 * hu, headLen / 2 - 0.55 * hu);
    // (A place on a big cat's outline: 0 the back of the skull .. 1 the
    // stop .. 2 the tip of the muzzle.)
    double along(double s) =>
        s < stop ? (s + 1) / (stop + 1) : 1 + (s - stop) / (1 - stop);
    headRings = bigHead
        ? [
            for (final q in const [
              0.1, 0.3, 0.55, 0.8, 1.0, 1.14, 1.28, 1.46, 1.68, 1.86, 1.97, //
            ])
              q < 1 ? q * (stop + 1) - 1 : stop + (q - 1) * (1 - stop),
          ]
        : [
            -0.9,
            -0.66,
            -0.4,
            for (final f in const [-0.55, -0.12, 0.2, 0.5, 0.76, 0.93])
              stop + (1 - stop) * f,
          ];
    head = bigHead
        ? Section(
            centre: hc,
            length: headLen,
            width: (s) => _BigHead.wide(along(s)) * hu,
            top: (s) => (_BigHead.top(along(s)) - _BigHead.mid(along(s))) * hu,
            bottom: (s) =>
                (_BigHead.mid(along(s)) - _BigHead.low(along(s))) * hu,
            lift: (s) => _BigHead.mid(along(s)) * hu,
            e: 2.5,
          )
        : Section(
            centre: hc,
            length: headLen,
            width: hw,
            top: (s) => math.max(ch * cranium(s), snout(mh0, mh1, s)) * hu / 2,
            bottom: (s) =>
                math.max(
                  ch * 0.82 * cranium(s),
                  snout(mh0 * 0.62, mh1 * 0.5, s),
                ) *
                hu /
                2,
            lift: lift,
            e: 2.2,
          );
    final h = head;
    double zAt(double s) => h.centre.z + s * headLen / 2;
    mouthY = (s) => h.centre.y + h.lift!(s) - h.bottom(s) * 0.62;

    // The lower jaw, under the muzzle.
    final sj = stop - 0.1 * (1 - stop);
    final sEnd = headKind == 'short' || cat ? 0.96 : 0.9;
    final jLen = zAt(sEnd) - zAt(sj);
    jawJoint = Vector3(0, mouthY(sj), zAt(sj));
    double headS(double js) => sj + (js + 1) / 2 * (sEnd - sj);
    jaw = Section(
      centre: Vector3(0, 0, jawJoint.z + jLen / 2),
      length: jLen,
      width: (js) =>
          h.width(headS(js)) * (bigHead ? 0.88 : 0.8) * _rnd(js, 3.2),
      top: (js) => 0.05 * hu * _rnd(js, 3),
      bottom: (js) =>
          (bigHead
              // (Deep, and square at the chin.)
              ? 0.6 - 0.1 * (js + 1) / 2
              : (0.34 - 0.14 * (js + 1) / 2) * mh0 / 1.05) *
          hu *
          _rnd(js, 2.6),
      lift: (js) => mouthY(headS(js)) - 0.03 * hu,
      e: 2.2,
    );
    tongueJoint = Vector3(
      0,
      mouthY(sj + 0.3 * (sEnd - sj)),
      zAt(sj) + jLen * 0.3,
    );
    tongueLength = jLen * 0.78;
    tongueWidth = h.width(headS(0.2)) * 0.95;

    // Eyes: on the front of the skull, looking forward and a little out.
    final er =
        switch (eyeKind) {
          // (A cat's eyes are big for its head.)
          'slit' => 0.37,
          'wide' => 0.44,
          'sleepy' => 0.36,
          'wild' => bigHead ? 0.27 : 0.29,
          'small' => 0.18,
          'big' => 0.39,
          'round' => 0.33,
          _ => 0.26,
        } *
        hu;
    // (A cat's: low on the front of the face, looking straight ahead.)
    final es = bigHead
            ? stop + 0.25 * (1 - stop)
            : stop + (cat ? 0.21 : -0.12) * cr,
        ea = bigHead
            ? 0.74
            : cat
            ? 1.0
            : 0.86;
    eyeAcross = 0.5 + ea / (2 * math.pi);
    eyeAlong = (1 - es) / 2;
    eye = (
      h.point(es, ea),
      (h.normal(es, ea) * (cat ? 1.0 : 0.55) +
              (cat ? Vector3(0, 0, 0.6) : Vector3(0.12, 0.08, 0.8)))
          .normalized(),
      er,
    );

    // Ears: at the skull's top corners. (How tall, how wide, how far round
    // the skull they stand, where they fold and which way the flap runs
    // from there.)
    final ek = z('ears');
    final (eh, ew, ea0, fold, hangOut, hangFwd) = switch (earKind) {
      // (A cat's: upright triangles set wide on the skull.)
      'cat' => (1.12, 1.35, 0.72, 1.0, 0.0, 0.0),
      'catLarge' => (1.6, 1.6, 0.74, 1.0, 0.0, 0.0),
      'catSmall' => (0.74, 1.1, 0.78, 1.0, 0.0, 0.0),
      'tufted' => (1.2, 1.35, 0.72, 1.0, 0.0, 0.0),
      'folded' => (1.05, 1.25, 0.76, 0.4, 0.25, 1.0),
      'curled' => (1.3, 1.25, 0.72, 0.55, 0.15, -1.0),
      'catRound' => (0.62, 0.92, 0.92, 1.0, 0.0, 0.0),
      'tipped' => (1.55, 1.05, 0.62, 0.62, 0.35, 0.9),
      'button' => (1.35, 1.1, 0.7, 0.4, 0.3, 1.0),
      'rose' => (1.25, 1.0, 0.8, 0.42, 0.95, -0.35),
      'drop' => (1.9, 1.3, 1.02, 0.14, 0.42, 0.18),
      'long' => (3.0, 1.45, 1.1, 0.1, 0.3, 0.12),
      'bat' => (2.3, 1.5, 0.6, 1.0, 0.0, 0.0),
      _ => (1.6, 1.05, 0.58, 1.0, 0.0, 0.0),
    };
    final eb = cs - 0.1 * cr;
    final n = h.normal(eb, ea0);
    final earBase = h.point(eb, ea0) - n * (0.1 * hu);
    final upE = (Vector3(n.x * 0.55, 1, -0.12)..normalize());
    var out = Vector3(0.35, 0, 1);
    out = (out - upE * out.dot(upE)).normalized();
    // (Past the fold the flap hangs: down, out to its side and forward.)
    final hang = Vector3(hangOut, -1, hangFwd)..normalize();
    ear = DogEarSpec(
      earBase,
      upE,
      out,
      eh * hu * ek,
      ew * hu * math.sqrt(ek),
      fold,
      hang,
    );

    // The nose on the muzzle's tip.
    noseAt = bigHead
        ? Vector3(0, h.centre.y + 0.06 * hu, zAt(1) + 0.1 * hu)
        : h.point(0.985, 0.3) + Vector3(0, 0, 0.012 * hu);
    noseSize = bigHead
        ? 0.5 * hu
        : cat
        ? 0.3 * hu
        : (0.42 + 0.2 * (mw1 / 0.85).clamp(0.5, 1.6)) * hu;

    // Fangs: an upper pair behind the nose, a lower pair in front of
    // them.
    // (A cat's are fine, and hidden until it opens its mouth.)
    final fk = bigHead
        ? 1.3
        : cat
        ? 0.55
        : 1.0;
    fangWidth = 0.13 * hu * fk;
    final fs = _lerp(stop, 1, 0.74);
    // (A big cat's show, over the lip.)
    final fx =
        h.width(fs) *
        (bigHead
            ? 0.76
            : cat
            ? 0.42
            : 0.62);
    final ur = Vector3(fx, mouthY(fs) + 0.05 * hu, zAt(fs));
    upperFang = (ur, ur + Vector3(0, -0.2 * hu * fk, 0.03 * hu));
    final fl = _lerp(stop, 1, 0.84);
    final lr = Vector3(
      h.width(fl) * (cat ? 0.34 : 0.5),
      mouthY(fl) - 0.06 * hu,
      zAt(fl),
    );
    lowerFang = (lr, lr + Vector3(0, 0.17 * hu * fk, 0.02 * hu));

    // Legs. The paws stand on the ground whatever the build: the front
    // leg's length sets how high the dog stands, and the hind leg's bones
    // are sized to reach the ground from the hips.
    final legR = (cat ? 0.058 : 0.05) * u * bone * math.pow(bulk, 0.5);
    pawHeight = legR * 1.05;
    final shoulder = Vector3(chestWidth * 0.36, -0.46 * dd, zAtT(0.66));
    // (However short its legs, its belly clears the ground.)
    var lowest = 0.0;
    for (var sv = -0.8; sv <= 0.81; sv += 0.1) {
      lowest = math.min(lowest, trunk.point(sv, math.pi).y);
    }
    final frontH = math.max(0.62 * u * lk, shoulder.y - lowest + 0.075 * u);
    standHeight = frontH - shoulder.y;
    final ground = -standHeight;
    {
      // Upper arm back and down, the forearm upright, the pastern
      // sloping forward to the paw.
      final d1 = Vector3(0.02, -0.82, -0.57)..normalize();
      final d2 = Vector3(0, -1, 0.03)..normalize();
      final d3 = Vector3(0, -0.93, 0.36)..normalize();
      const p1 = 0.3, p2 = 0.5, p3 = 0.2;
      final k = (frontH - pawHeight) / -(d1.y * p1 + d2.y * p2 + d3.y * p3);
      final elbow = shoulder + d1 * (p1 * k);
      final wrist = elbow + d2 * (p2 * k);
      final paw = wrist + d3 * (p3 * k);
      front = DogLegSpec(
        shoulder,
        elbow,
        wrist,
        paw,
        Vector3(paw.x, ground + legR * 0.5, paw.z + legR * 2.6 * pawK),
        legR,
      );
    }
    {
      // Thigh forward and down to the knee, the shin back and down to
      // the hock, the hind pastern near upright.
      final hip = Vector3(chestWidth * 0.33, -0.1 * dd, 0);
      final hindH = hip.y - ground;
      final d1 = Vector3(0.03, -0.84, 0.54)..normalize();
      final d2 = Vector3(0, -0.72, -0.69)..normalize();
      final d3 = Vector3(0, -0.98, 0.2)..normalize();
      const p1 = 0.36, p2 = 0.38, p3 = 0.26;
      final k = (hindH - pawHeight) / -(d1.y * p1 + d2.y * p2 + d3.y * p3);
      final knee = hip + d1 * (p1 * k);
      final hock = knee + d2 * (p2 * k);
      final paw = hock + d3 * (p3 * k);
      hind = DogLegSpec(
        hip,
        knee,
        hock,
        paw,
        Vector3(paw.x, ground + legR * 0.5, paw.z + legR * 2.6 * pawK),
        legR,
      );
    }

    // The coat: how long its fringes are.
    fringe =
        switch (coat) {
          'medium' => cat ? 0.11 : 0.072,
          'long' => cat ? 0.17 : 0.1,
          'wire' => 0.035,
          'curly' => 0.03,
          _ => 0.0,
        } *
        u;

    // The tail, from the croup. (Its length, thickness, and its shape:
    // each joint's turn up from the one before.)
    final (tLenK, tR, bends) = switch (tailKind) {
      // (A cat's: as long as its body, the same thickness to the tip.)
      'catLong' => (1.0, 0.03, const [-0.62, 0.0, 0.2, 0.3, 0.35]),
      'catUp' => (1.0, 0.03, const [1.35, 0.12, 0.0, -0.15, -0.5]),
      'fluffy' => (0.95, 0.062, const [-0.3, 0.1, 0.2, 0.25, 0.25]),
      'catThick' => (0.95, 0.046, const [-0.75, 0.05, 0.2, 0.35, 0.45]),
      'catBob' => (0.2, 0.04, const [0.6, 0.2, 0.2, 0.2, 0.2]),
      'curled' => (0.62, 0.034, const [1.9, 0.75, 0.8, 0.8, 0.8]),
      'sickle' => (0.62, 0.03, const [1.2, 0.35, 0.35, 0.3, 0.25]),
      'whip' => (0.72, 0.02, const [-0.55, -0.1, 0.1, 0.2, 0.25]),
      'plume' => (0.68, 0.03, const [0.15, 0.12, 0.14, 0.14, 0.1]),
      'bob' => (0.16, 0.036, const [0.5, 0.1, 0.1, 0.1, 0.1]),
      'screw' => (0.3, 0.03, const [1.5, 1.2, 1.2, 1.2, 1.2]),
      _ => (0.62, 0.036, const [-0.5, -0.08, 0.05, 0.1, 0.12]),
    };
    final tailLen = tLenK * u * z('tail');
    final root = trunk.point(-0.93, 0) + Vector3(0, -0.03 * dd, 0);
    final pts = <Vector3>[root];
    final radii = <double>[];
    var ang = 0.0; // (0: straight back; + up.)
    for (var i = 0; i < 5; i++) {
      ang += bends[i];
      final seg = tailLen / 5;
      // (A corkscrew winds to one side as it curls.)
      final side = tailKind == 'screw' ? 0.35 * math.sin(i * 1.3) : 0.0;
      pts.add(
        pts.last +
            Vector3(side * seg, math.sin(ang) * seg, -math.cos(ang) * seg),
      );
    }
    for (var i = 0; i <= 5; i++) {
      radii.add(
        tR * u * math.pow(bulk, 0.4) * (1 - (cat ? 0.3 : 0.62) * i / 5) +
            0.004 * u,
      );
    }
    // (A long tail on a low dog trails along the ground, not through it.)
    for (var i = 1; i < pts.length; i++) {
      final floor = ground + radii[i] * 1.3 + 0.004 * u;
      if (pts[i].y < floor) pts[i] = Vector3(pts[i].x, floor, pts[i].z);
    }
    tailPoints = pts;
    tailRadii = radii;
  }

  /// The right side's twin of a left point.
  static Vector3 mirror(Vector3 v) => Vector3(-v.x, v.y, v.z);
}
