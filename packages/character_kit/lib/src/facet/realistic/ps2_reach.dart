// The low-poly figure's own body sliders, beside the ones every character
// has (`Proportions`, `BodyTweaks`): the shape of a body no width or
// length says (a waist, a seat, thighs, calves), and how far the shared
// ones reach on it, so the body types of the games it is modelled on can
// all be made: a heroine with a full chest, a small waist and long legs,
// a slight skater, a heavy-set one.
import 'dart:math' as math;

import '../design.dart' show BodyTweaks;
import 'body_figure.dart' show RFigure, V3, rBell, rSmooth, rTab;
import 'body_shape.dart' show RCorner;

/// The sliders only the low-poly figure has: each -1 to 1, 0 as modelled.
class RBodyShape {
  const RBodyShape({
    this.waist = 0,
    this.seat = 0,
    this.thighs = 0,
    this.calves = 0,
    this.abs = 0,
    this.tone = 0,
    this.shoulderHeight = 0,
  });

  /// The waist (-1: a fifth narrower), the seat (how far the cheeks stand
  /// out), the thighs' and the calves' thickness.
  final double waist, seat, thighs, calves;

  /// How much the stomach's muscles show on bare skin (-1: a smooth
  /// stomach, 1: cut hard). Painted, so it moves no corner.
  final double abs;

  /// How much the other muscles show on bare skin: chest, back, arms and
  /// legs (painted too).
  final double tone;

  /// How high the shoulders sit (-1: sloping down from the neck, 1:
  /// square); the arms go with them.
  final double shoulderHeight;

  /// The sliders' ids, in the order to show them, and their names.
  static const labels = {
    'waist': 'Waist',
    'seat': 'Butt',
    'thighs': 'Thighs',
    'calves': 'Calves',
    'abs': 'Abs',
    'tone': 'Muscle tone',
    'shoulderHeight': 'Shoulder height',
  };
  static const min = -1.0, max = 1.0;

  Map<String, double> get values => {
    'waist': waist,
    'seat': seat,
    'thighs': thighs,
    'calves': calves,
    'abs': abs,
    'tone': tone,
    'shoulderHeight': shoulderHeight,
  };

  double operator [](String id) => values[id] ?? 0;
  bool get isIdentity => values.values.every((v) => v == 0);

  /// These with the slider [id] at [value] (kept within the limits).
  RBodyShape withValue(String id, double value) =>
      RBodyShape.fromJson({...values, if (values.containsKey(id)) id: value});

  /// Only what was moved is saved.
  Map<String, Object?> toJson() => {
    for (final e in values.entries)
      if (e.value != 0) e.key: e.value,
  };

  factory RBodyShape.fromJson(Object? j) {
    double v(String k) {
      final x = j is Map ? (j[k] as num?)?.toDouble() ?? 0.0 : 0.0;
      return x.isNaN ? 0 : x.clamp(min, max);
    }

    return RBodyShape(
      waist: v('waist'),
      seat: v('seat'),
      thighs: v('thighs'),
      calves: v('calves'),
      abs: v('abs'),
      tone: v('tone'),
      shoulderHeight: v('shoulderHeight'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RBodyShape &&
      other.waist == waist &&
      other.seat == seat &&
      other.thighs == thighs &&
      other.calves == calves &&
      other.abs == abs &&
      other.tone == tone &&
      other.shoulderHeight == shoulderHeight;

  @override
  int get hashCode =>
      Object.hash(waist, seat, thighs, calves, abs, tone, shoulderHeight);
}

/// How far the shared sliders reach on the low-poly figure: the base
/// set's own steps are small ones (its clothes are cut from the same
/// rings and must not break; here they are the skin itself). The bust is
/// the figure's own two forms ([ps2Shaped]), only a little of it the
/// trunk's.
BodyTweaks ps2Reach(BodyTweaks t) => t.isIdentity
    ? t
    : BodyTweaks(
        torsoWidth: t.torsoWidth * 1.5,
        torsoLength: t.torsoLength * 1.5,
        hips: t.hips * 1.7,
        armWidth: t.armWidth * 1.6,
        armLength: t.armLength * 1.5,
        hands: t.hands * 1.6,
        legWidth: t.legWidth * 1.4,
        feet: t.feet * 1.5,
        neckLength: t.neckLength * 1.5,
        neckWidth: t.neckWidth * 1.3,
        bust: t.bust * 0.15,
        belly: t.belly * 1.3,
        muscle: t.muscle * 1.5,
      );

/// Where the seat's cheeks are (`Ps2Model.cheek`).
typedef PCheek = ({double x, double y, double wide, double up, double down});

/// How much of her bare chest's form is at [p] (0-1). Each is round, not a
/// point: half a head high and inside the ribs' width, a gap between the
/// two. From the side a long gentle slope comes down from over the armpit's
/// front fold to the fullest place, in the lower half; from there it is one
/// short round turn back in to its crease on the ribs.
double ps2BareBust(V3 p, RFigure f) {
  if (p.$3 <= 0) return 0;
  final s = f.height / 1.66;
  final d = (p.$2 - f.chestY) / s - ps2BustLift;
  final dx = (p.$1.abs() / s - 0.063) / 0.058 * _bustIn(p.$1.abs() / s, d);
  // (Round under: its crease rises to the middle and to the side.)
  final up = rTab(_bustUp, d - 0.014 * dx * dx);
  return up * math.pow(math.max(0, 1 - dx * dx), 0.55) * rSmooth(0, 0.04, p.$3);
}

// Its slope is narrower at the top: in from the armpit's fold.
double _bustIn(double ax, double d) =>
    ax > 0.063 ? 1 + 0.55 * rSmooth(0.01, 0.052, d) : 1;

const _bustUp = [
  -0.087, 0.0, -0.082, 0.4, -0.075, 0.63, -0.062, 0.83, -0.047, 0.955, //
  -0.029, 1.0, -0.01, 0.955, 0.01, 0.81, 0.032, 0.58, 0.052, 0.33, //
  0.066, 0.13, 0.078, 0.0,
];

/// The same form under cloth: its height, its size and where it begins are
/// the bare chest's. Cloth only bridges the gap between the two and, the
/// looser it is ([drape], 0-1), hangs from the fullest place on down
/// instead of going in under it.
double ps2ClothBust(V3 p, RFigure f, double drape) {
  if (p.$3 <= 0) return 0;
  final s = f.height / 1.66;
  final bridge = 0.2 + 0.6 * drape;
  final out = p.$1.abs() / s - 0.063;
  final d = (p.$2 - f.chestY) / s - ps2BustLift;
  final dx =
      out /
      (0.058 * (out > 0 ? 1 + 0.3 * drape : 1)) *
      _bustIn(p.$1.abs() / s, d);
  final up = rTab(_bustUp, d - 0.014 * dx * dx * (dx < 0 ? 1 - bridge : 1));
  final hang = d > ps2BustPeak ? 0.0 : drape * rTab(_bustHang, d);
  final across = math.pow(math.max(0, 1 - dx * dx), 0.55).toDouble();
  return math.max(up, hang) *
      (dx < 0 ? across + (1 - across) * bridge : across) *
      rSmooth(0, 0.04, p.$3);
}

// How cloth falls from the fullest place, down to the waist.
const _bustHang = [
  -0.23, 0.0, -0.18, 0.34, -0.12, 0.72, -0.083, 0.88, -0.047, 0.96, //
  -0.029, 1.0,
];

/// [ribs] (her body, or cloth on it, without her chest) with her chest out
/// from it, the slider in the middle: the one place both her skin and
/// everything she wears get it from. [drape]: how loose the cloth is; null
/// for skin. ([ps2Shaped] then sizes the same form by the slider.)
V3 ps2ChestOn(V3 ribs, RFigure f, {double? drape}) {
  final s = f.height / 1.66;
  final on = _bust(ribs, f, drape);
  return (
    ribs.$1 + ribs.$1.sign * on * ps2BustFull * 0.2 * s,
    ribs.$2,
    ribs.$3 + on * ps2BustFull * s,
  );
}

double _bust(V3 p, RFigure f, double? drape) =>
    drape == null ? ps2BareBust(p, f) : ps2ClothBust(p, f, drape);

/// Where that form is fullest, over its own middle.
const ps2BustPeak = -0.029;

/// How far over the chest's joint that form is set: on the top of the
/// chest, its fullest above the middle of the upper arm, a long stretch
/// of ribs bare below it (metres on the plain figure).
const ps2BustLift = 0.043;

/// How far that form stands out from the ribs with the slider in the
/// middle (metres).
const ps2BustFull = 0.049;

/// The corner [c] of the figure [f] as [shape] and the [tweaks] with a
/// form of their own on it make it, still at the figure's own size (the
/// shared sliders then fit it). [drape]: how loose the cloth of her top
/// is (0-1); null: bare skin (or him).
V3 ps2Shaped(
  RCorner c,
  RFigure f,
  PCheek cheek,
  RBodyShape shape,
  BodyTweaks tweaks, {
  double? drape,
}) {
  if (shape.isIdentity && tweaks.isIdentity) return c.at;
  final trunk = (1 - c.head) * (1 - c.arm);
  if (trunk <= 0 || c.foot) return c.at;
  var (x, y, z) = c.at;
  final s = f.height / (f.female ? 1.66 : 1.78);
  final side = x < 0 ? -1.0 : 1.0;

  // The waist: in by a fifth, or out until there is none.
  if (shape.waist != 0) {
    final w = shape.waist;
    final k =
        w *
        rBell(y - (f.spineY - 0.022 * s), (w > 0 ? 0.1 : 0.088) * s) *
        (1 - c.leg) *
        trunk;
    final out = f.female ? 0.38 : 0.16;
    x *= 1 + (w > 0 ? out : 0.2) * k;
    z *= 1 + (w > 0 ? out * 0.63 : 0.13) * k;
  }

  // The bust. Hers is one form at every size, from nearly flat to large,
  // on her skin and through whatever she wears: it begins at the same
  // height and grows out and down.
  final bust = tweaks.bust;
  if (f.female && bust != 0 && c.leg == 0 && z > 0) {
    final on = _bust(c.at, f, drape) * trunk;
    // (Past a full one it grows taller and lower more than out.)
    final by =
        (bust > 0
            ? 0.04 * math.min(bust, 0.4) + 0.024 * math.max(0, bust - 0.4)
            : (ps2BustFull - 0.006) * bust) *
        s;
    z += on * by;
    x += side * on * by * 0.2;
    // (A big one hangs: it grows down as it does out, its fold lower with
    // it, so it is as round as a small one.)
    final dy = y - f.chestY;
    y -=
        (math.max(0, bust) + 1.9 * math.max(0, bust - 0.4)) *
        rBell(x.abs() - 0.073 * s, 0.05 * s) *
        rSmooth(0.07 * s, 0, dy) *
        rSmooth(-0.072 * s, -0.05 * s, dy) *
        0.016 *
        s *
        trunk;
  } else if (!f.female && bust != 0 && c.leg == 0 && z > 0) {
    final dx = (x.abs() - 0.066 * s) / (0.072 * s);
    final dy = y - (f.chestY + 0.002 * s);
    // (Round, not a point: full over most of its height, and a big one
    // hangs into its under side.)
    final v = (dy / ((dy > 0 ? 0.094 : 0.074) * s)).abs();
    final on =
        math.pow(math.max(0, 1 - dx * dx - v * v * v), 0.6) *
        rSmooth(0.01, 0.05, z) *
        trunk *
        0.55;
    final low =
        math.max(0, bust) *
        (rBell(dy + 0.014 * s, 0.02 * s) * 0.013 -
            rBell(dy - 0.022 * s, 0.017 * s) * 0.008);
    z += on * ((bust > 0 ? 0.046 : 0.034) * bust + low) * s;
    x += side * on * 0.012 * bust * s;
    y -= on * 0.008 * math.max(0, bust) * s;
  }

  // The seat: how far the cheeks stand out, rounding the hips with them.
  if (shape.seat != 0 && z < 0) {
    final dy = y - cheek.y;
    // (Round from the belt down to the fold, not a point at its middle.)
    double full(double b) => 1 - (1 - b) * (1 - b);
    final on =
        full(
          rBell(
            dy,
            dy > 0 ? cheek.up : cheek.down * (shape.seat > 0 ? 1.45 : 1.1),
          ),
        ) *
        full(rBell(x.abs() - cheek.x, cheek.wide * 1.1)) *
        rSmooth(0, -0.05, z) *
        trunk;
    final by = shape.seat * (shape.seat > 0 ? 0.04 : 0.028) * s;
    z -= on * by;
    x += side * on * by * 0.25;
  }

  // The belly: a full one rounds out over the belt and takes the trousers'
  // top and the lap with it, so it does not sit on them like a shelf.
  final belly = tweaks.belly;
  if (belly > 0 && z > 0) {
    final dy = y - (f.hipsY - 0.012 * s);
    final on =
        rBell(dy, (dy > 0 ? 0.05 : 0.125) * s) *
        rSmooth(0, 0.05, z) *
        rBell(x, 0.12 * s) *
        trunk *
        belly;
    z += on * 0.034 * s;
  }
  // (Seen from in front it is round too: widest a hand over the belt,
  // the flanks coming in again under the chest and into the lap.)
  if (belly > 0) {
    final dy = y - (f.hipsY + 0.07 * s);
    final on = rBell(dy, (dy > 0 ? 0.16 : 0.13) * s) * trunk * (1 - c.leg);
    x *= 1 + (f.female ? 0.08 : 0.15) * belly * on;
    if (z > 0) z *= 1 + (f.female ? 0.22 : 0.26) * belly * on;
  }

  // The thighs' own slider, and what the shared ones for the legs miss:
  // they thicken from the leg down, so the hips over it swell with it
  // or it would start with a step.
  final shared = 0.28 * tweaks.legWidth + 0.18 * tweaks.muscle;
  if (shape.thighs != 0 || shared != 0) {
    final top = cheek.y - 0.075 * s, mid = top - 0.12 * s;
    final by = y >= top
        ? 1 - rSmooth(top, top + 0.17 * s, y)
        : rSmooth(f.kneeY - 0.04 * s, mid, y);
    final own = 0.22 * shape.thighs * by;
    final over = shared * math.max(0, by - c.leg) * (y >= top ? 1 : 0);
    final k = own + over;
    final cx = f.legX * side;
    // (Inside, the legs only meet: the trunk's middle stays.)
    final out = (x - cx) * side;
    if (out > 0 || c.leg > 0) x = cx + (x - cx) * (1 + k);
    z *= 1 + k * 0.9;
  }

  if (shape.calves != 0 && c.leg > 0) {
    final k = shape.calves * 0.24 * rBell(y - (f.kneeY - 0.13 * s), 0.1 * s);
    final cx = side * (f.legX + f.stance / 2);
    x = cx + (x - cx) * (1 + k);
    z *= 1 + k;
  }
  return (x, y, z);
}
