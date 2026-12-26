// The low-poly figure's own body sliders, beside the ones every character
// has (`Proportions`, `BodyTweaks`): the shape of a body no width or
// length says (a waist, a seat, thighs, calves), and how far the shared
// ones reach on it, so the body types of the games it is modelled on can
// all be made: a heroine with a full chest, a small waist and long legs,
// a slight skater, a heavy-set one.
import 'dart:math' as math;

import '../design.dart' show BodyTweaks;
import 'body_figure.dart' show RFigure, V3, rBell, rSmooth;
import 'body_shape.dart' show RCorner;

/// The sliders only the low-poly figure has: each -1 to 1, 0 as modelled.
class RBodyShape {
  const RBodyShape({
    this.waist = 0,
    this.seat = 0,
    this.thighs = 0,
    this.calves = 0,
  });

  /// The waist (-1: a fifth narrower), the seat (how far the cheeks stand
  /// out), the thighs' and the calves' thickness.
  final double waist, seat, thighs, calves;

  /// The sliders' ids, in the order to show them, and their names.
  static const labels = {
    'waist': 'Waist',
    'seat': 'Butt',
    'thighs': 'Thighs',
    'calves': 'Calves',
  };
  static const min = -1.0, max = 1.0;

  Map<String, double> get values => {
    'waist': waist,
    'seat': seat,
    'thighs': thighs,
    'calves': calves,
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
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RBodyShape &&
      other.waist == waist &&
      other.seat == seat &&
      other.thighs == thighs &&
      other.calves == calves;

  @override
  int get hashCode => Object.hash(waist, seat, thighs, calves);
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

/// The corner [c] of the figure [f] as [shape] and the [tweaks] with a
/// form of their own on it make it, still at the figure's own size (the
/// shared sliders then fit it).
V3 ps2Shaped(
  RCorner c,
  RFigure f,
  PCheek cheek,
  RBodyShape shape,
  BodyTweaks tweaks,
) {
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

  // The bust: two round forms, fuller below than above, a little apart.
  final bust = tweaks.bust;
  if (bust != 0 && c.leg == 0 && z > 0) {
    final dx = (x.abs() - 0.066 * s) / (0.072 * s);
    final dy = y - (f.chestY + 0.002 * s);
    // (Round, not a point: full over most of its height, and a big one
    // hangs into its under side.)
    final v = (dy / ((dy > 0 ? 0.094 : 0.074) * s)).abs();
    final on =
        math.pow(math.max(0, 1 - dx * dx - v * v * v), 0.6) *
        rSmooth(0.01, 0.05, z) *
        trunk *
        (f.female ? 1.0 : 0.55);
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
