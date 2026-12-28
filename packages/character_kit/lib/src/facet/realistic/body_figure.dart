// The realistic style's two figures as they were measured and drawn: a
// grown man and a grown woman, each its own set of landmarks and its own
// outlines (front and side), not one made from the other.
//
// Where the numbers come from (the owner's references, by measuring):
// the anatomy sketch of a woman and a man side by side, straight on,
// gives the proportions (as shares of each figure's height):
//
//                      man      woman
//   shoulders' top     0.824    0.837
//   across shoulders   0.25     0.25    (hers on a smaller frame)
//   chest at armpits   0.19     0.175
//   waist              0.155    0.14
//   hips               0.17     0.20    (he tapers in, she flares out)
//   crotch             0.475    0.505   (her legs longer for her size)
//   knee               0.294    0.30
//   thigh's top        0.069    0.093   (hers meet)
//
// The sketch's heads are small (7 to 8 to a figure); the PS2-era people
// the style aims at carry bigger ones (about 6 1/4 to 6 3/4), so the
// heads here sit between, nearer the sketch (7 to his height, 7.2 to
// hers: a bigger head leaves no neck to stand it on), and rounder than
// a real skull's.
//
// From the side each stands upright: the ear over the shoulder, the
// neck rising straight under it, the chest's front and the belly's
// nearly in one line, the hips under the ribs (not behind them), the
// seat a little inside the line of the shoulder blades.
//
// Everything is in metres, y up, z out of the chest, x to the figure's
// left; the skeleton's upright line is x = 0, z = 0.
import 'dart:math' as math;

import 'body_pelvis.dart' show RHips;

/// A point (or direction).
typedef V3 = (double x, double y, double z);

double rSmooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// exp(-(d/r)^2).
double rBell(double d, double r) => math.exp(-(d * d) / (r * r));

/// A bell in two directions.
double rBell2(double dx, double dy, double rx, double ry) =>
    math.exp(-(dx * dx) / (rx * rx) - (dy * dy) / (ry * ry));

/// A table of (place, value) pairs read at [x]: a smooth curve through
/// them that never overshoots. [stride]: numbers a row; [col]: which
/// value of the row (1 the first after the place).
double rTab(List<double> t, double x, {int stride = 2, int col = 1}) {
  final n = t.length ~/ stride;
  double px(int i) => t[i * stride];
  double py(int i) => t[i * stride + col];
  // (Tables run either way.)
  final up = px(n - 1) > px(0);
  if (up ? x <= px(0) : x >= px(0)) return py(0);
  if (up ? x >= px(n - 1) : x <= px(n - 1)) return py(n - 1);
  var i = 1;
  while (up ? x > px(i) : x < px(i)) {
    i++;
  }
  final x0 = px(i - 1), x1 = px(i), y0 = py(i - 1), y1 = py(i);
  final h = x1 - x0, d = (y1 - y0) / h;
  double slope(int k, double here) {
    if (k < 1 || k + 1 >= n) return here;
    final a = (py(k) - py(k - 1)) / (px(k) - px(k - 1));
    final b = (py(k + 1) - py(k)) / (px(k + 1) - px(k));
    if (a * b <= 0) return 0;
    final m = (a + b) / 2, lim = 3 * math.min(a.abs(), b.abs());
    return m.abs() > lim ? lim * m.sign : m;
  }

  final m0 = slope(i - 1, d), m1 = slope(i, d);
  final f = (x - x0) / h, f2 = f * f, f3 = f2 * f;
  return (2 * f3 - 3 * f2 + 1) * y0 +
      (f3 - 2 * f2 + f) * h * m0 +
      (-2 * f3 + 3 * f2) * y1 +
      (f3 - f2) * h * m1;
}

/// How far the arms stand out from straight down when the skin is bound
/// (degrees): an A, so the shoulders and the hips are each modelled
/// whole and neither is in the other's way.
const realisticBindArm = 40.0;

/// One figure as drawn.
class RFigure {
  const RFigure({
    required this.female,
    required this.height,
    required this.headH,
    required this.neckY,
    required this.neckR,
    required this.shoulderY,
    required this.shoulderX,
    required this.chestY,
    required this.spineY,
    required this.hipsY,
    required this.legTopY,
    required this.crotchY,
    required this.kneeY,
    required this.ankleY,
    required this.legX,
    required this.stance,
    required this.upperArm,
    required this.foreArm,
    required this.handLen,
    required this.handW,
    required this.footLen,
    required this.footW,
    required this.trunk,
    required this.trunkRows,
    required this.forms,
    required this.hips,
    required this.chestCut,
    required this.arm,
    required this.armRoot,
    required this.leg,
    required this.head,
    required this.jaw,
    required this.neck,
    this.nose = 1,
    this.faceWide = 1,
    this.faceDeep = 1,
  });

  /// This figure with another head on it.
  RFigure withHead({
    required List<double> head,
    required List<double> jaw,
    required (double, double, double, double, double) neck,
    required double nose,
    required double faceWide,
    required double faceDeep,
  }) => RFigure(
    female: female,
    height: height,
    headH: headH,
    neckY: neckY,
    neckR: neckR,
    shoulderY: shoulderY,
    shoulderX: shoulderX,
    chestY: chestY,
    spineY: spineY,
    hipsY: hipsY,
    legTopY: legTopY,
    crotchY: crotchY,
    kneeY: kneeY,
    ankleY: ankleY,
    legX: legX,
    stance: stance,
    upperArm: upperArm,
    foreArm: foreArm,
    handLen: handLen,
    handW: handW,
    footLen: footLen,
    footW: footW,
    trunk: trunk,
    trunkRows: trunkRows,
    forms: forms,
    hips: hips,
    chestCut: chestCut,
    arm: arm,
    armRoot: armRoot,
    leg: leg,
    head: head,
    jaw: jaw,
    neck: neck,
    nose: nose,
    faceWide: faceWide,
    faceDeep: faceDeep,
  );

  final bool female;

  /// The landmarks: the skeleton's joints (the names every character's
  /// spec has) and the crotch.
  final double height, headH, neckY, neckR, shoulderY, shoulderX;
  final double chestY, spineY, hipsY, legTopY, crotchY, kneeY, ankleY;
  final double legX, stance, upperArm, foreArm, handLen, handW;
  final double footLen, footW;

  double get chinY => height - headH;

  /// The trunk's outline by height, crotch to neck, rows of
  /// (y, half width, front, back, widest line's z, squareness).
  final List<double> trunk;

  /// The heights of the trunk's rows of corners under the armpit, top
  /// to crotch (the rows above come from the shoulder's own shape).
  final List<double> trunkRows;

  /// The trunk's own forms, out of its round: rows of (where: 0 the
  /// front, 1 the back, 2 the sides, 3 the front and a little to the
  /// side; how far out; its middle from the figure's middle; its height;
  /// its reach toward the middle, away from it, up, down).
  final List<double> forms;

  /// The hips' own forms: the waist down to the thighs' tops is one
  /// piece melted from them (`body_pelvis.dart`).
  final RHips hips;

  /// Where the chest's skin zone ends and the belly's begins.
  final double chestCut;

  /// An arm's rings, shoulder to wrist: rows of (t, out, in, front,
  /// back, the middle's shift out, its shift forward): t 0 at the
  /// shoulder joint, 1 the elbow, 2 the wrist; "out" is the side away
  /// from the body (the top, with the arm held out).
  final List<double> arm;

  /// Where the arm leaves the trunk: (top x, top y, bottom x, bottom y)
  /// from the shoulder joint, then how far the opening reaches to the
  /// front and to the back, and its middle's z.
  final List<double> armRoot;

  /// A leg's rings: rows of (t, front, out, back, in, the middle's shift
  /// out, forward): t 0 the hip joint, 1 the knee, 2 the ankle (and on
  /// down into the foot).
  final List<double> leg;

  /// The skull and face by height (shares of the head's height above the
  /// chin): rows of (h, half width, front, back).
  final List<double> head;

  /// The jaw and chin below the cheeks: rows of (h, half width, front).
  final List<double> jaw;

  /// The neck about the head's upright line (shares of the head's
  /// height): half width; half depth under the skull and at its foot;
  /// its middle's z under the skull and at its foot.
  final (double, double, double, double, double) neck;

  /// How far the nose stands out (of the figure's own), and how much
  /// wider and deeper the head is than its pictures have it (a whole
  /// head's own measure: `RForm.of`).
  final double nose, faceWide, faceDeep;

  /// Where the head's upright line (through the ear holes) stands.
  double get headZ => 0.004;

  static const man = RFigure(
    female: false,
    height: 1.78,
    headH: 0.254,
    neckY: 1.468,
    neckR: 0.06,
    shoulderY: 1.425,
    shoulderX: 0.188,
    chestY: 1.28,
    spineY: 1.11,
    hipsY: 0.99,
    legTopY: 0.93,
    crotchY: 0.845,
    kneeY: 0.522,
    ankleY: 0.086,
    legX: 0.088,
    stance: -0.012,
    upperArm: 0.3,
    foreArm: 0.265,
    handLen: 0.192,
    handW: 0.09,
    footLen: 0.264,
    footW: 0.1,
    trunk: [
      0.845, 0.156, 0.092, -0.094, -0.012, 2.5, //
      0.87, 0.157, 0.093, -0.103, -0.014, 2.5,
      0.9, 0.156, 0.094, -0.106, -0.016, 2.5,
      0.93, 0.153, 0.096, -0.107, -0.016, 2.5,
      0.96, 0.15, 0.098, -0.104, -0.014, 2.45,
      0.99, 0.147, 0.1, -0.095, -0.01, 2.3,
      1.03, 0.140, 0.103, -0.089, -0.006, 2.15,
      1.07, 0.134, 0.104, -0.087, -0.004, 2.1,
      1.11, 0.132, 0.104, -0.088, -0.004, 2.1,
      1.15, 0.138, 0.105, -0.093, -0.006, 2.15,
      1.19, 0.15, 0.107, -0.099, -0.008, 2.3,
      1.23, 0.161, 0.113, -0.109, -0.01, 2.4,
      1.265, 0.172, 0.118, -0.117, -0.012, 2.45,
      1.3, 0.181, 0.124, -0.123, -0.014, 2.5,
      1.335, 0.186, 0.125, -0.126, -0.016, 2.5,
      1.366, 0.187, 0.121, -0.125, -0.018, 2.5,
      1.396, 0.184, 0.111, -0.12, -0.02, 2.45,
      1.427, 0.18, 0.097, -0.112, -0.022, 2.35,
      1.463, 0.172, 0.076, -0.1, -0.024, 2.2,
      1.475, 0.132, 0.052, -0.092, -0.024, 2.1,
      1.488, 0.088, 0.038, -0.087, -0.022, 2.05,
      1.502, 0.064, 0.031, -0.083, -0.02, 2.0,
    ],
    trunkRows: [
      1.335, 1.3, 1.265, 1.23, 1.19, 1.15, 1.11, 1.07, 1.03, 0.99, 0.96, //
      0.93, 0.9, 0.87, 0.845,
    ],
    forms: [
      // The chest's two muscles, soft; the spine's shallow furrow.
      0, 0.012, 0.086, 1.332, 0.075, 0.075, 0.08, 0.05, //
      1, -0.004, 0, 1.22, 0.03, 0.03, 0.2, 0.2,
    ],
    hips: RHips(
      core: [
        0.842, 0.012, 0.030, -0.040, -0.006, 2.0, //
        0.848, 0.034, 0.060, -0.066, -0.008, 2.0,
        0.859, 0.058, 0.086, -0.084, -0.010, 2.2,
        0.880, 0.088, 0.094, -0.090, -0.012, 2.6,
        0.910, 0.130, 0.095, -0.094, -0.014, 3.0,
        0.940, 0.146, 0.097, -0.098, -0.015, 3.2,
        0.965, 0.150, 0.098, -0.100, -0.013, 2.9,
        0.990, 0.147, 0.100, -0.095, -0.010, 2.6,
        1.040, 0.139, 0.103, -0.089, -0.006, 2.15,
      ],
      thigh: [
        -0.15, 0.070, 0.045, 0.072, 0.070, 0, 0, //
        0, 0.092, 0.064, 0.096, 0.074, 0, 0,
        0.16, 0.095, 0.068, 0.097, 0.076, 0, 0,
      ],
      cap: (0.93, 1.06),
      seat: [0.074, 0.91, -0.034, 0.066, 0.1, 0.083, 0.15],
      pouch: [0.893, 0.06, 0.04, 0.042, 0.04],
    ),
    chestCut: 1.19,
    arm: [
      0.34, 0.058, 0.048, 0.058, 0.058, 0.002, -0.002, //
      0.55, 0.05, 0.048, 0.061, 0.055, 0, 0.002,
      0.78, 0.043, 0.043, 0.052, 0.049, 0, 0.001,
      0.93, 0.039, 0.039, 0.043, 0.044, 0, 0,
      1.0, 0.041, 0.04, 0.042, 0.045, 0, -0.001,
      1.1, 0.044, 0.041, 0.044, 0.045, 0.001, 0,
      1.28, 0.046, 0.041, 0.045, 0.042, 0.002, 0.001,
      1.6, 0.034, 0.032, 0.036, 0.034, 0.001, 0.002,
      1.88, 0.023, 0.022, 0.03, 0.028, 0, 0.003,
      2.0, 0.021, 0.02, 0.029, 0.027, 0, 0.003,
    ],
    armRoot: [-0.016, 0.042, -0.012, -0.064, 0.058, 0.056, -0.006],
    leg: [
      0.32, 0.094, 0.068, 0.094, 0.074, 0, 0, //
      0.48, 0.09, 0.067, 0.082, 0.069, 0, 0.002,
      0.64, 0.08, 0.064, 0.07, 0.062, 0, 0.002,
      0.8, 0.069, 0.059, 0.061, 0.057, 0, 0.003,
      0.92, 0.061, 0.054, 0.056, 0.055, 0, 0.003,
      1.0, 0.059, 0.052, 0.055, 0.053, 0, 0.002,
      1.08, 0.055, 0.053, 0.058, 0.053, 0, 0,
      1.2, 0.049, 0.056, 0.066, 0.056, 0.001, -0.004,
      1.36, 0.045, 0.054, 0.067, 0.053, 0.001, -0.008,
      1.55, 0.041, 0.044, 0.051, 0.042, 0, -0.006,
      1.75, 0.035, 0.032, 0.039, 0.031, 0, -0.004,
      1.9, 0.032, 0.028, 0.037, 0.028, 0, -0.004,
      2.0, 0.04, 0.036, 0.042, 0.037, 0, -0.004,
      2.05, 0.06, 0.034, 0.049, 0.034, 0, -0.004,
      2.1, 0.112, 0.037, 0.053, 0.034, 0, -0.004,
    ],
    head: [
      0.985, 0.105, 0.135, 0.145, //
      0.95, 0.188, 0.24, 0.255,
      0.905, 0.248, 0.315, 0.335,
      0.85, 0.293, 0.368, 0.39,
      0.78, 0.32, 0.402, 0.418,
      0.7, 0.335, 0.416, 0.428,
      0.62, 0.34, 0.42, 0.428,
      0.565, 0.336, 0.424, 0.422,
      0.52, 0.33, 0.412, 0.412,
      0.475, 0.322, 0.406, 0.396,
      0.43, 0.316, 0.41, 0.376,
      0.385, 0.31, 0.414, 0.354,
      0.34, 0.302, 0.418, 0.334,
      0.3, 0.292, 0.42, 0.314,
      0.265, 0.282, 0.42, 0.298,
      0.23, 0.272, 0.42, 0.28,
      0.195, 0.262, 0.42, 0.26,
      0.165, 0.254, 0.418, 0.24,
      0.13, 0.24, 0.41, 0.2,
      0.095, 0.2, 0.4, 0.14,
      0.06, 0.1, 0.3, 0.08,
    ],
    jaw: [
      0.23, 0.276, 0.42, //
      0.195, 0.27, 0.42,
      0.165, 0.264, 0.418,
      0.13, 0.254, 0.412,
      0.095, 0.236, 0.408,
      0.06, 0.208, 0.405,
      0.025, 0.172, 0.39,
      0, 0.15, 0.345,
      -0.035, 0.12, 0.25,
      -0.075, 0.1, 0.18,
      -0.12, 0.08, 0.14,
    ],
    neck: (0.232, 0.186, 0.215, -0.07, -0.092),
  );

  static const woman = RFigure(
    female: true,
    height: 1.66,
    headH: 0.23,
    neckY: 1.378,
    neckR: 0.046,
    shoulderY: 1.34,
    shoulderX: 0.162,
    chestY: 1.2,
    spineY: 1.045,
    hipsY: 0.945,
    legTopY: 0.89,
    crotchY: 0.832,
    kneeY: 0.492,
    ankleY: 0.078,
    legX: 0.089,
    stance: -0.024,
    upperArm: 0.275,
    foreArm: 0.24,
    handLen: 0.168,
    handW: 0.074,
    footLen: 0.236,
    footW: 0.086,
    trunk: [
      0.832, 0.173, 0.09, -0.094, -0.014, 2.5, //
      0.86, 0.175, 0.092, -0.104, -0.018, 2.5,
      0.89, 0.169, 0.094, -0.109, -0.02, 2.5,
      0.92, 0.160, 0.096, -0.108, -0.018, 2.45,
      0.945, 0.146, 0.097, -0.098, -0.014, 2.4,
      0.975, 0.128, 0.095, -0.086, -0.01, 2.3,
      1.01, 0.110, 0.090, -0.072, -0.006, 2.2,
      1.045, 0.103, 0.086, -0.065, -0.004, 2.15,
      1.078, 0.098, 0.082, -0.062, -0.004, 2.15,
      1.11, 0.115, 0.087, -0.066, -0.006, 2.2,
      1.145, 0.128, 0.092, -0.076, -0.008, 2.25,
      1.18, 0.134, 0.095, -0.087, -0.01, 2.3,
      1.215, 0.143, 0.097, -0.095, -0.012, 2.35,
      1.25, 0.146, 0.097, -0.099, -0.014, 2.4,
      1.286, 0.149, 0.093, -0.1, -0.016, 2.4,
      1.31, 0.149, 0.085, -0.098, -0.018, 2.35,
      1.336, 0.143, 0.076, -0.093, -0.02, 2.25,
      1.366, 0.132, 0.062, -0.085, -0.022, 2.1,
      1.378, 0.096, 0.04, -0.078, -0.022, 2.05,
      1.391, 0.068, 0.03, -0.073, -0.02, 2.05,
      1.405, 0.05, 0.024, -0.07, -0.018, 2.0,
    ],
    trunkRows: [
      1.262, 1.232, 1.205, 1.18, 1.15, 1.115, 1.078, 1.045, 1.01, 0.975, //
      0.945, 0.915, 0.887, 0.858, 0.832,
    ],
    forms: [
      // Her breasts: each a form of its own, sloping out from under the
      // collarbone, fullest low, tucked back in to the ribs under it.
      3, 0.06, 0.08, 1.222, 0.054, 0.048, 0.078, 0.032, //
      // The spine's shallow furrow.
      1, -0.003, 0, 1.15, 0.03, 0.03, 0.17, 0.17,
    ],
    hips: RHips(
      core: [
        0.829, 0.012, 0.028, -0.040, -0.008, 2.0, //
        0.835, 0.034, 0.056, -0.066, -0.010, 2.0,
        0.846, 0.058, 0.082, -0.084, -0.012, 2.2,
        0.866, 0.100, 0.092, -0.090, -0.016, 2.6,
        0.893, 0.146, 0.095, -0.094, -0.018, 3.0,
        0.920, 0.157, 0.096, -0.097, -0.018, 3.2,
        0.945, 0.146, 0.097, -0.098, -0.014, 3.0,
        0.995, 0.118, 0.092, -0.078, -0.008, 2.3,
      ],
      thigh: [
        -0.15, 0.066, 0.050, 0.070, 0.075, 0, 0, //
        0, 0.087, 0.080, 0.092, 0.080, 0, 0,
        0.15, 0.089, 0.084, 0.093, 0.079, 0, 0,
      ],
      cap: (0.89, 1.03),
      seat: [0.075, 0.895, -0.036, 0.064, 0.1, 0.081, 0.115],
    ),
    chestCut: 1.15,
    arm: [
      0.34, 0.036, 0.034, 0.037, 0.038, 0.001, -0.002, //
      0.55, 0.034, 0.033, 0.037, 0.036, 0, 0.001,
      0.78, 0.033, 0.033, 0.036, 0.036, 0, 0.001,
      0.93, 0.03, 0.03, 0.032, 0.033, 0, 0,
      1.0, 0.03, 0.029, 0.031, 0.033, 0, -0.001,
      1.1, 0.032, 0.03, 0.032, 0.032, 0.001, 0,
      1.28, 0.031, 0.029, 0.031, 0.03, 0.001, 0.001,
      1.6, 0.025, 0.024, 0.026, 0.025, 0, 0.002,
      1.88, 0.017, 0.016, 0.023, 0.022, 0, 0.002,
      2.0, 0.016, 0.015, 0.023, 0.021, 0, 0.002,
    ],
    armRoot: [-0.014, 0.024, -0.01, -0.05, 0.04, 0.039, -0.006],
    leg: [
      0.3, 0.088, 0.083, 0.09, 0.077, 0, 0, //
      0.46, 0.084, 0.078, 0.078, 0.069, 0, 0.002,
      0.63, 0.073, 0.065, 0.065, 0.058, 0, 0.002,
      0.8, 0.062, 0.051, 0.055, 0.05, 0, 0.003,
      0.92, 0.054, 0.045, 0.049, 0.046, 0, 0.003,
      1.0, 0.051, 0.043, 0.048, 0.044, 0, 0.002,
      1.08, 0.046, 0.044, 0.05, 0.045, 0, 0,
      1.2, 0.041, 0.049, 0.056, 0.049, 0.001, -0.004,
      1.36, 0.037, 0.046, 0.054, 0.046, 0.001, -0.007,
      1.55, 0.033, 0.037, 0.041, 0.036, 0, -0.005,
      1.75, 0.028, 0.026, 0.031, 0.026, 0, -0.004,
      1.9, 0.026, 0.023, 0.029, 0.024, 0, -0.004,
      2.0, 0.033, 0.03, 0.035, 0.031, 0, -0.004,
      2.05, 0.052, 0.029, 0.042, 0.029, 0, -0.004,
      2.1, 0.098, 0.032, 0.046, 0.029, 0, -0.004,
    ],
    head: [
      0.985, 0.098, 0.138, 0.142, //
      0.95, 0.175, 0.245, 0.25,
      0.905, 0.231, 0.32, 0.326,
      0.85, 0.272, 0.372, 0.378,
      0.78, 0.299, 0.405, 0.405,
      0.7, 0.313, 0.418, 0.419,
      0.62, 0.324, 0.42, 0.426,
      0.565, 0.326, 0.418, 0.424,
      0.52, 0.323, 0.41, 0.414,
      0.475, 0.316, 0.404, 0.398,
      0.43, 0.308, 0.408, 0.378,
      0.385, 0.301, 0.412, 0.354,
      0.34, 0.289, 0.414, 0.33,
      0.3, 0.275, 0.414, 0.308,
      0.265, 0.262, 0.414, 0.29,
      0.23, 0.248, 0.412, 0.27,
      0.195, 0.235, 0.41, 0.25,
      0.165, 0.221, 0.406, 0.23,
      0.13, 0.202, 0.398, 0.19,
      0.095, 0.177, 0.39, 0.13,
      0.06, 0.097, 0.3, 0.08,
    ],
    jaw: [
      0.23, 0.248, 0.412, //
      0.195, 0.238, 0.41,
      0.165, 0.226, 0.406,
      0.13, 0.208, 0.398,
      0.095, 0.184, 0.39,
      0.06, 0.154, 0.388,
      0.025, 0.122, 0.374,
      0, 0.116, 0.33,
      -0.035, 0.095, 0.24,
      -0.075, 0.085, 0.17,
      -0.12, 0.07, 0.135,
    ],
    neck: (0.192, 0.16, 0.184, -0.066, -0.09),
  );
}
