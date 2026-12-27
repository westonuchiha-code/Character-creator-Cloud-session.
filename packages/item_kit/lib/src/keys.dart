/// Builds a key: a flat bow (a ring, heart, crown, wings, a plastic or
/// house-key head... every one pierced for a key ring), the collar and
/// shaft as one swept solid up the key, the bit on its +X side (skeleton
/// flags, cut teeth, a comb, a tube end), and a key ring with other keys,
/// a tag, charm, fob or keycard hanging on it. Built upright: the tip at
/// Y = 0, the bow up, its flat face toward +Z, the bit toward +X. Parts
/// touch at most, never cut through each other (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'design.dart';
import 'geometry.dart';
import 'kit_build.dart';
import 'model.dart';
import 'paint.dart';
import 'registry.dart';
import 'sweep.dart';

const _c8 = 0.41421356; // tan(22.5°): a regular octagon's half side.

/// An 8-point loop with flat sides facing ±X and ±Y ([c]: how much of
/// each side is flat; 0.414 a regular octagon), [sx] by [sy].
Loop oct(double sx, double sy, [double c = _c8]) => [
  (sx, c * sy), (c * sx, sy), (-c * sx, sy), (-sx, c * sy), //
  (-sx, -c * sy), (-c * sx, -sy), (c * sx, -sy), (sx, -c * sy),
];

double _g(double d, double w) => math.exp(-(d / w) * (d / w));

/// The shortest way between two angles.
double _da(double a, double b) {
  var d = (a - b) % (2 * math.pi);
  if (d > math.pi) d -= 2 * math.pi;
  if (d < -math.pi) d += 2 * math.pi;
  return d;
}

/// A rounded rectangle [a] by [b] (power [p]) as radius by angle.
double Function(double) _rrect(double a, double b, [double p = 4]) => (t) {
  final c = math.cos(t).abs(), s = math.sin(t).abs();
  return 1 / math.pow(math.pow(c / a, p) + math.pow(s / b, p), 1 / p);
};

final double Function(double) heartR = () {
  final r = polarOf((t) {
    final x = 16 * math.pow(math.sin(t), 3).toDouble();
    final y =
        13 * math.cos(t) -
        5 * math.cos(2 * t) -
        2 * math.cos(3 * t) -
        math.cos(4 * t);
    return (x / 17, y / 17);
  }, cy: 0.1);
  var m = 0.0;
  for (var i = 0; i < 360; i++) {
    m = math.max(m, r(i * math.pi / 180));
  }
  return (a) => r(a) / m;
}();

double _hexR(double a, double phase) {
  final k = math.pi / 3;
  final d = ((a - phase) % k + k) % k - k / 2;
  return math.cos(k / 2) / math.cos(d);
}

/// The radius by angle of the closed polygon [poly] (star-shaped round
/// the origin).
double Function(double) polyR(List<(double, double)> poly) => (t) {
  final dx = math.cos(t), dy = math.sin(t);
  var best = 0.0;
  for (var i = 0; i < poly.length; i++) {
    final (ax, ay) = poly[i];
    final (bx, by) = poly[(i + 1) % poly.length];
    final ex = bx - ax, ey = by - ay;
    final den = dx * ey - dy * ex;
    if (den.abs() < 1e-12) continue;
    final r = (ax * ey - ay * ex) / den;
    final u = (ax * dy - ay * dx) / den;
    if (r > 1e-9 && u >= -1e-9 && u <= 1 + 1e-9) best = math.max(best, r);
  }
  return best;
};

/// A bow from the right half of its outline (bottom middle to top
/// middle, mirrored), with a round hole of radius [hole].
BowShape _polyBow(List<(double, double)> right, double hole) {
  final poly = [
    ...right,
    for (final (x, y) in right.reversed.skip(1))
      if (x != 0) (-x, y),
  ];
  final r = polyR(poly);
  final a = withAngles(evenAngles(24, phase: -math.pi / 2), [
    for (final (x, y) in poly) math.atan2(y, x),
  ]);
  return BowShape(polar(a, r), polar(a, (_) => hole), -right.first.$2, 0.27);
}

/// A bow's outline, its hole's outline (same angles), how far down its
/// outline reaches under the middle, and its thickness (by bow size).
class BowShape {
  BowShape(
    this.outer,
    this.hole,
    this.bottom,
    this.thick, {
    this.chamfer = 0.3,
  });
  final Loop outer, hole;
  final double bottom, thick, chamfer;
}

BowShape bowShape(String bow) {
  List<double> ev(int n) => evenAngles(n, phase: -math.pi / 2);
  Loop circle(List<double> a, double r) => polar(a, (_) => r);
  switch (bow) {
    case 'ring':
      final a = ev(20);
      return BowShape(circle(a, 1), circle(a, 0.62), 1, 0.27);
    case 'oval':
      final a = ev(24);
      double f(double t) =>
          1 /
          math.sqrt(
            math.pow(math.cos(t) / 1.15, 2) + math.pow(math.sin(t) / 0.78, 2),
          );
      return BowShape(polar(a, f), polar(a, (t) => f(t) * 0.6), 0.78, 0.27);
    case 'heart':
      final a = ev(32);
      return BowShape(
        polar(a, heartR),
        polar(a, (t) => heartR(t) * 0.52),
        heartR(-math.pi / 2),
        0.27,
      );
    case 'clover':
      final a = ev(32);
      double f(double t) =>
          0.58 + 0.42 * math.pow(math.cos(2 * t).abs(), 0.7).toDouble();
      return BowShape(polar(a, f), circle(a, 0.34), 1, 0.27);
    case 'crown':
      return _polyBow(const [
        (0, -0.6),
        (0.95, -0.6),
        (0.95, 0.2),
        (0.78, 0.95),
        (0.3, 0.5),
        (0, 1.1),
      ], 0.3);
    case 'fleur':
      return _polyBow(const [
        (0, -0.55),
        (0.35, -0.6),
        (0.3, -0.3),
        (0.7, -0.3),
        (0.75, -0.1),
        (0.6, 0.05),
        (0.95, 0.25),
        (1.05, 0.6),
        (0.85, 0.9),
        (0.5, 0.55),
        (0.22, 0.32),
        (0.3, 0.6),
        (0.22, 0.95),
        (0, 1.3),
      ], 0.2);
    case 'wings':
      return _polyBow(const [
        (0, -0.45),
        (0.3, -0.5),
        (0.55, -0.62),
        (0.75, -0.42),
        (0.95, -0.5),
        (1.12, -0.3),
        (1.32, -0.33),
        (1.45, 0),
        (1.55, 0.35),
        (1.4, 0.8),
        (1.0, 0.6),
        (0.5, 0.45),
        (0, 0.42),
      ], 0.28);
    case 'flower':
      double f(double t) =>
          0.62 +
          0.38 *
              math.pow(math.cos(3 * (t - math.pi / 2)).abs(), 0.7).toDouble();
      final a = ev(36);
      return BowShape(polar(a, f), circle(a, 0.3), 1, 0.27);
    case 'wheel':
      final a = evenAngles(24, phase: 7.5 * math.pi / 180);
      return BowShape(
        circle(a, 1),
        circle(a, 0.74),
        math.cos(7.5 * math.pi / 180),
        0.27,
      );
    case 'hexagon':
      final a = withAngles(evenAngles(6, phase: math.pi / 6), evenAngles(6));
      double f(double t) => _hexR(t, math.pi / 6) / math.cos(math.pi / 6);
      return BowShape(polar(a, f), polar(a, (t) => f(t) * 0.55), 1, 0.27);
    case 'coin':
      final a = ev(24);
      return BowShape(circle(a, 1), circle(a, 0.25), 1, 0.25, chamfer: 0.25);
    case 'plastic':
      final a = ev(32);
      final f = _rrect(1.05, 0.9);
      return BowShape(polar(a, f), circle(a, 0.26), 0.9, 0.38, chamfer: 0.35);
    case 'house':
      final a = ev(24);
      return BowShape(
        circle(a, 0.85),
        circle(a, 0.25),
        0.85,
        0.2,
        chamfer: 0.2,
      );
    case 'househex':
      final a = withAngles(evenAngles(6), ev(12));
      double f(double t) => 0.9 * _hexR(t, 0) / math.cos(math.pi / 6);
      return BowShape(
        polar(a, f),
        circle(a, 0.25),
        f(-math.pi / 2),
        0.2,
        chamfer: 0.2,
      );
    case 'housenotch':
      final rr = _rrect(0.95, 0.8);
      double f(double t) =>
          rr(t) - 0.2 * _g(_da(t, 0), 0.16) - 0.2 * _g(_da(t, math.pi), 0.16);
      final a = ev(32);
      return BowShape(polar(a, f), circle(a, 0.25), 0.8, 0.2, chamfer: 0.2);
    default:
      final a = ev(20);
      return BowShape(circle(a, 1), circle(a, 0.62), 1, 0.27);
  }
}

/// A key's main sizes (metres), from its design.
class KeyDims {
  KeyDims(GameItemDesign d, {double sizeK = 1}) {
    final s = (1 + 0.35 * ItemKit.slider('keySize')!.valueIn(d)) * sizeK;
    S = s;
    bow = ItemKit.slot('bow')!.valueIn(d);
    shaft = ItemKit.slot('shaft')!.valueIn(d);
    collar = ItemKit.slot('collar')!.valueIn(d);
    bit = ItemKit.slot('bit')!.valueIn(d);
    cover = ItemKit.slot('bowCover')!.valueIn(d);
    rb = 0.012 * s;
    r = 0.0026 * s;
    length = 0.040 * s * (1 + 0.45 * ItemKit.slider('shaftLen')!.valueIn(d));
    seed = ((ItemKit.slider('keyCut')!.valueIn(d) + 1) * 500).round();
  }
  late final double S, rb, r, length;
  late final String bow, shaft, collar, bit, cover;
  late final int seed;

  /// Where the bow's middle (and its hole) is, once built.
  double bowY = 0, top = 0;
  List<double> cuts = const [];
}

/// Builds one key into [parts] under [prefix] (null [place]: the key
/// itself; else a key hanging on its ring, [place] mapping its own frame
/// (hole at the origin) into the item's).
KeyDims buildKeyInto(
  Parts parts,
  GameItemDesign d,
  String prefix, {
  Vector3 Function(Vector3)? place,
  bool carrier = false,
  bool alt = false,
  double sizeK = 1,
}) {
  final k = KeyDims(d, sizeK: sizeK);
  final metal = alt ? KAtlas.metal2 : KAtlas.metal;
  final s = k.S;
  final ext = 0.06 * s;
  final metalUv = planarXY(metal, -ext / 2, ext / 2, 0, ext * 1.8);
  Vector3 Function(Vector3) chain(Vector3 Function(Vector3) local) =>
      place == null ? local : (q) => place(local(q));

  // ---- the stem: tip, shaft and collar as one sweep up the key.
  final stem = parts.of('${prefix}stem', Surf.solid, carrier: carrier);
  final rings = <Ring>[];
  final blade = k.shaft == 'blade';
  final r = k.r;
  final base = blade
      ? oct(r * 1.05, r * 0.42, 0.8)
      : k.shaft == 'twisted'
      ? oct(r * 1.04, r * 1.04, 0.62)
      : oct(r, r);
  final round = oct(r, r);
  final tubular = k.bit == 'tubular';
  final L = k.length;
  double z = 0;
  void add(Loop l, double at) => rings.add(Ring(l, at));
  if (tubular) {
    final tb = oct(r * 1.6, r * 1.6);
    final tl = 0.009 * s, depth = 0.007 * s;
    add(apex(8), depth);
    add(scaled(tb, 0.66), depth);
    add(scaled(tb, 0.66), 0);
    add(tb, 0);
    add(tb, tl);
    add(base, tl + 0.0012 * s);
    z = tl + 0.0012 * s;
  } else if (k.shaft == 'pipe') {
    final depth = 0.004 * s;
    add(apex(8), depth);
    add(scaled(base, 0.55), depth);
    add(scaled(base, 0.55), 0);
    add(base, 0);
  } else if (blade) {
    add(apex(8), 0);
    add(scaled(base, 0.45), 0);
    add(base, 0.0028 * s);
    z = 0.0028 * s;
  } else {
    add(apex(8), 0);
    add(scaled(base, 0.65), 0);
    add(base, 0.0006 * s);
    z = 0.0006 * s;
  }
  // The bit's height on the shaft (a twist keeps clear of it).
  final bitY0 = blade
      ? 0.0032 * s
      : tubular
      ? 0.0
      : 0.0025 * s;
  final bitTop = k.bit == 'teeth'
      ? bitY0 + 0.62 * L
      : k.bit == 'comb'
      ? bitY0 + 0.0124 * s
      : bitY0 + 0.0095 * s;
  if (k.shaft == 'twisted') {
    final t0 = math.max(z, bitTop + 0.001 * s);
    add(base, t0);
    final steps = math.max(6, ((L - t0) / (0.0025 * s)).round());
    for (var i = 1; i <= steps; i++) {
      add(turned(base, 2 * math.pi * i / steps), t0 + (L - t0) * i / steps);
    }
  } else {
    add(base, L);
  }
  // The collar.
  double at = L;
  void up(Loop l, double dz) {
    at += dz * s;
    add(l, at);
  }

  final big = scaled(round, 1.5);
  switch (k.collar) {
    case 'rings':
      up(round, 0.0006);
      up(big, 0.0006);
      up(big, 0.001);
      up(round, 0.0006);
      up(round, 0.0008);
      up(big, 0.0006);
      up(big, 0.001);
      up(round, 0.0006);
      up(round, 0.0004);
    case 'beads':
      for (var b = 0; b < 2; b++) {
        up(scaled(round, 1.35), 0.0008);
        up(scaled(round, 1.75), 0.001);
        up(scaled(round, 1.35), 0.001);
        up(round, 0.0005);
      }
      up(round, 0.0004);
    case 'twist':
      final q = oct(r * 1.45, r * 1.45, 0.62);
      up(round, 0.0005);
      for (var i = 0; i <= 6; i++) {
        up(turned(q, 2 * math.pi * i / 6), i == 0 ? 0.0006 : 0.0012);
      }
      up(round, 0.0006);
    case 'neck':
      up(scaled(round, 1.1), 0.002);
      up(scaled(round, 1.5), 0.002);
      up(scaled(round, 1.95), 0.0015);
      up(scaled(round, 1.95), 0.0007);
    default:
      if (blade) {
        up(base, 0.0015);
      } else {
        up(round, 0.002);
      }
  }
  add(apex(8), at);
  k.top = at;
  stem.transform = chain((q) => Vector3(q.x, q.z, -q.y));
  sweep(
    stem,
    rings,
    (_, _) =>
        (q) => metalUv(Vector3(q.x, q.z, 0)),
  );

  // ---- the bow.
  final cover = k.cover;
  final bowSurf = cover == 'clear' ? Surf.body : Surf.solid;
  final bowF = parts.of('${prefix}bow', bowSurf, carrier: carrier);
  final lamp = cover == 'glow';
  if (k.bow == 'twist') {
    _twistBow(k, bowF, chain, metalUv, cover, lamp);
  } else {
    final shape = bowShape(k.bow);
    final rb = k.rb;
    final yc = at + shape.bottom * rb;
    k.bowY = yc;
    final t = shape.thick * rb, ch = t * shape.chamfer;
    final cs = ch / rb;
    final art =
        carrier ||
            (cover == 'metal' && k.bow != 'coin' && !modernBows.contains(k.bow))
        ? metalUv
        : planarXY(
            KAtlas.bowArt,
            -rb * 1.15,
            rb * 1.15,
            yc - rb * 1.15,
            yc + rb * 1.15,
          );
    bowF.transform = chain((q) => Vector3(q.x, q.y + yc, q.z));
    final o = shape.outer, h = shape.hole;
    final holeMin = h.fold(
      9.0,
      (m, p) => math.min(m, math.sqrt(p.$1 * p.$1 + p.$2 * p.$2)),
    );
    final ci = ch / (rb * holeMin);
    final rs = <Ring>[
      Ring(scaled(o, rb), -t / 2 + ch),
      Ring(scaled(o, rb), t / 2 - ch),
      Ring(scaled(o, rb * (1 - cs)), t / 2),
      Ring(scaled(h, rb * (1 + ci)), t / 2),
      Ring(scaled(h, rb), t / 2 - ch),
      Ring(scaled(h, rb), -t / 2 + ch),
      Ring(scaled(h, rb * (1 + ci)), -t / 2),
      Ring(scaled(o, rb * (1 - cs)), -t / 2),
    ];
    (double, double) uvAt(Vector3 q) => art(Vector3(q.x, q.y + yc, 0));
    sweep(bowF, rs, (_, _) => uvAt, closed: true, lamp: lamp);
    if (k.bow == 'wheel') _wheel(k, bowF, shape, t, ch, yc, uvAt, lamp);
  }

  // ---- the bit.
  _bit(
    k,
    parts.of('${prefix}bit', Surf.solid, carrier: carrier),
    chain,
    metalUv,
    bitY0,
  );
  return k;
}

void _wheel(
  KeyDims k,
  Facets f,
  BowShape shape,
  double t,
  double ch,
  double yc,
  UvMap uv,
  bool lamp,
) {
  final rb = k.rb;
  final a = evenAngles(24, phase: 7.5 * math.pi / 180);
  Loop circle(double r) => polar(a, (_) => r);
  // The hub (pierced for the ring) and six spokes.
  final ht = t * 0.92, hc = ch * 0.8;
  const hubR = 0.36, holeR = 0.22;
  sweep(
    f,
    [
      Ring(circle(rb * hubR), -ht / 2 + hc),
      Ring(circle(rb * hubR), ht / 2 - hc),
      Ring(circle(rb * (hubR - hc / rb)), ht / 2),
      Ring(circle(rb * (holeR + hc / rb)), ht / 2),
      Ring(circle(rb * holeR), ht / 2 - hc),
      Ring(circle(rb * holeR), -ht / 2 + hc),
      Ring(circle(rb * (holeR + hc / rb)), -ht / 2),
      Ring(circle(rb * (hubR - hc / rb)), -ht / 2),
    ],
    (_, _) => uv,
    closed: true,
    lamp: lamp,
  );
  final apo = math.cos(7.5 * math.pi / 180);
  final r0 = rb * hubR * apo, r1 = rb * 0.74 * apo;
  final st = math.min(ht / 2 - hc, t / 2 - ch) - 0.0002 * k.S;
  final w = 0.0009 * k.S;
  for (var i = 0; i < 6; i++) {
    final ang = math.pi / 6 + i * math.pi / 3;
    final c = math.cos(ang), s = math.sin(ang);
    (double, double) p(double r, double side) =>
        (r * c - side * s, r * s + side * c);
    prism(
      f,
      [p(r0, -w), p(r1, -w), p(r1, w), p(r0, w)],
      -st,
      st,
      uv,
      lamp: lamp,
    );
  }
}

void _twistBow(
  KeyDims k,
  Facets f,
  Vector3 Function(Vector3) Function(Vector3 Function(Vector3)) chain,
  UvMap metalUv,
  String cover,
  bool lamp,
) {
  final rb = k.rb * 0.95;
  final tr = 0.0012 * k.S;
  final amp = tr * 1.45;
  final yc = k.top + rb + tr;
  k.bowY = yc;
  final uv = cover == 'metal'
      ? metalUv
      : planarXY(
          KAtlas.bowArt,
          -rb * 1.15,
          rb * 1.15,
          yc - rb * 1.15,
          yc + rb * 1.15,
        );
  f.transform = chain((q) => q);
  for (final sign in [1.0, -1.0]) {
    final path = <Vector3>[];
    for (var i = 0; i < 48; i++) {
      final t = 2 * math.pi * i / 48;
      final w = 3 * t + 3 * math.pi / 2;
      final rho = rb * (0.72 + sign * 0.28 * math.cos(w));
      path.add(
        Vector3(
          rho * math.cos(t),
          yc + rho * math.sin(t),
          sign * amp * math.sin(w),
        ),
      );
    }
    ringTube(f, path, tr, uv, sides: 6, lamp: lamp);
  }
}

void _bit(
  KeyDims k,
  Facets f,
  Vector3 Function(Vector3) Function(Vector3 Function(Vector3)) chain,
  UvMap uv,
  double y0,
) {
  if (k.bit == 'tubular') return;
  final s = k.S;
  final blade = k.shaft == 'blade';
  final xs = blade
      ? k.r * 1.05
      : k.shaft == 'twisted'
      ? k.r * 1.04
      : k.r;
  final tz = blade
      ? k.r * 0.42 * 0.8 * 0.9
      : k.r * (k.shaft == 'twisted' ? 0.62 : _c8) * 0.92;
  final h = 0.0095 * s, w = 0.0075 * s;
  final rnd = math.Random(k.seed);
  f.transform = chain((q) => q);
  void box(double x0, double x1, double ya, double yb, [double inset = 0]) =>
      prism(
        f,
        [(xs + x0, ya), (xs + x1, ya), (xs + x1, yb), (xs + x0, yb)],
        -tz + inset,
        tz - inset,
        uv,
      );
  final cuts = <double>[];
  switch (k.bit) {
    case 'flagL':
      box(0, w, y0 + 0.45 * h, y0 + h);
      box(0.62 * w, w, y0, y0 + 0.45 * h, 0.0001 * s);
      cuts.addAll([1, 0.4]);
    case 'notched':
      final n = 4;
      final full = rnd.nextInt(n);
      for (var i = 0; i < n; i++) {
        final ww = i == full ? 1.0 : const [0.5, 0.7, 1.0][rnd.nextInt(3)];
        cuts.add(ww);
        box(0, w * ww, y0 + h * i / n, y0 + h * (i + 1) / n);
      }
    case 'stepped':
      final up = rnd.nextBool();
      for (var i = 0; i < 4; i++) {
        final ww = 0.45 + 0.18 * (up ? i : 3 - i);
        cuts.add(ww);
        box(0, w * ww, y0 + h * i / 4, y0 + h * (i + 1) / 4);
      }
    case 'heart':
      final hw = w / 2, hh = h / 2;
      final cx = xs + hw, cy = y0 + hh;
      final corner = math.atan2(hh, hw);
      final a = withAngles(evenAngles(28), [
        corner,
        math.pi - corner,
        math.pi + corner,
        -corner,
      ]);
      double rect(double t) => math.min(
        hw / math.max(1e-6, math.cos(t).abs()),
        hh / math.max(1e-6, math.sin(t).abs()),
      );
      final o = polar(a, rect);
      final scale = math.min(hw, hh) * 0.62;
      final i = polar(a, (t) => heartR(t) * scale);
      final f0 = f.transform;
      f.transform = (q) => f0!(Vector3(q.x + cx, q.y + cy, q.z));
      sweep(
        f,
        [Ring(o, -tz), Ring(o, tz), Ring(i, tz), Ring(i, -tz)],
        (_, _) =>
            (q) => uv(Vector3(q.x + cx, q.y + cy, q.z)),
        closed: true,
      );
      f.transform = f0;
      cuts.add(1);
    case 'teeth':
      final top = y0 + 0.62 * k.length;
      final n = 6;
      final ys = <double>[], ds = <double>[];
      for (var i = 0; i <= 2 * n; i++) {
        ys.add(y0 + (top - y0) * i / (2 * n));
        final peak = i.isOdd;
        final d = peak ? w * (0.32 + 0.5 * rnd.nextDouble()) : w * 0.14;
        ds.add(i == 0 || i == 2 * n ? w * 0.1 : d);
        if (peak) cuts.add((d / w * 100).roundToDouble() / 100);
      }
      for (var i = 0; i + 1 < ys.length; i++) {
        prism(
          f,
          [
            (xs, ys[i]),
            (xs + ds[i], ys[i]),
            (xs + ds[i + 1], ys[i + 1]),
            (xs, ys[i + 1]), //
          ],
          -tz + 0.00005 * s,
          tz - 0.00005 * s,
          uv,
        );
      }
    case 'comb':
      final hh = 1.3 * h;
      box(0, 0.38 * w, y0, y0 + hh);
      for (var i = 0; i < 4; i++) {
        final ww = 0.55 + 0.45 * rnd.nextDouble();
        cuts.add((ww * 100).roundToDouble() / 100);
        box(
          0.38 * w,
          0.38 * w + 0.62 * w * ww,
          y0 + hh * (2 * i) / 7,
          y0 + hh * (2 * i + 1) / 7,
          0.0001 * s,
        );
      }
  }
  k.cuts = cuts;
}

// ------------------------------------------------------------ the ring

/// The key ring's radius and wire for a key of size [s] with bow [rb].
(double, double) _ringSize(double rb, double s) => (rb * 1.35, 0.0011 * s);

/// Where something hangs on a ring round ([cx], [cy]) of radius [rk] at
/// [phi] (0: the bottom, where the key is): its own frame, hole at the
/// origin, body hanging down -Y, mapped to hang outward.
Vector3 Function(Vector3) _hangAt(double cy, double rk, double phi) {
  final u = Vector3(0, -math.cos(phi), math.sin(phi));
  final t = Vector3(0, math.sin(phi), math.cos(phi));
  final yAxis = -u;
  final xAxis = yAxis.cross(t);
  final p = Vector3(0, cy, 0) + u * rk;
  return (q) => p + xAxis * q.x + yAxis * q.y + t * q.z;
}

void _ring(Parts parts, KeyDims k, GameItemDesign d) {
  final extra = d.part('keyExtra', 'none');
  if (extra == 'none') return;
  final (rk, wr) = _ringSize(k.rb, k.S);
  final cy = k.bowY + rk;
  final ringF = parts.of('keyRing', Surf.solid, carrier: true);
  final path = [
    for (var i = 0; i < 36; i++)
      () {
        final a = 2 * math.pi * i / 36;
        return Vector3(0, cy - rk * math.cos(a), rk * math.sin(a));
      }(),
  ];
  ringTube(ringF, path, wr, flat(KAtlas.ring), sides: 6, up: Vector3(1, 0, 0));
  const phi = 68 * math.pi / 180;
  if (extra == 'ring') {
    // A house key and a small skeleton key beside it.
    final a = ItemKit.repair(
      GameItemDesign(
        family: 'key',
        parts: {'bow': 'househex', 'keyFinish': d.part('keyFinish')},
        sliders: {'keyCut': -0.6},
      ),
    );
    final b = ItemKit.repair(
      const GameItemDesign(
        family: 'key',
        parts: {
          'bow': 'ring',
          'shaft': 'round',
          'bit': 'flagL',
          'collar': 'none',
        },
        sliders: {'shaftLen': -0.6},
      ),
    );
    for (final (i, (kd, sign)) in [(a, 1.0), (b, -1.0)].indexed) {
      final dims = buildKeyInto(Parts(), kd, 'p', sizeK: 0.72 * k.S);
      final hang = _hangAt(cy, rk, sign * phi);
      buildKeyInto(
        parts,
        kd,
        'ringKey${i}_',
        place: (q) => hang(Vector3(q.x, q.y - dims.bowY, q.z)),
        carrier: true,
        alt: i == 1,
        sizeK: 0.72 * k.S,
      );
    }
    return;
  }
  _hanger(parts, extra, k.S, _hangAt(cy, rk, phi));
}

/// A tag, star charm, fob or keycard on its own little eyelet.
void _hanger(
  Parts parts,
  String kind,
  double s,
  Vector3 Function(Vector3) place,
) {
  final f = parts.of('keyCharm', Surf.solid, carrier: true);
  f.transform = place;
  final eo = 0.0034 * s, ei = 0.0023 * s, et = 0.0012 * s;
  final ea = evenAngles(12, phase: -math.pi / 2);
  Loop c(double r) => polar(ea, (_) => r);
  sweep(
    f,
    [
      Ring(c(eo), -et / 2),
      Ring(c(eo), et / 2),
      Ring(c(ei), et / 2),
      Ring(c(ei), -et / 2),
    ],
    (_, _) => flat(KAtlas.charmDark),
    closed: true,
  );
  final top = -eo;
  switch (kind) {
    case 'tag' || 'card':
      final w = (kind == 'tag' ? 0.024 : 0.03) * s;
      final h = (kind == 'tag' ? 0.012 : 0.019) * s;
      final th = 0.0008 * s;
      final tex = kind == 'tag' ? KAtlas.tag : KAtlas.card;
      // Lying with its long side down from the eyelet.
      final a = withAngles(evenAngles(16), [
        math.atan2(w / 2, h / 2),
        math.pi - math.atan2(w / 2, h / 2),
        math.pi + math.atan2(w / 2, h / 2),
        -math.atan2(w / 2, h / 2),
      ]);
      double rr(double t) => math.min(
        h / 2 / math.max(1e-6, math.cos(t).abs()),
        w / 2 / math.max(1e-6, math.sin(t).abs()),
      );
      final o = polar(a, rr);
      final cyy = top - w / 2;
      f.transform = (q) => place(Vector3(q.x, q.y + cyy, q.z));
      sweep(
        f,
        [
          Ring(apex(o.length), -th / 2),
          Ring(o, -th / 2),
          Ring(o, th / 2),
          Ring(apex(o.length), th / 2),
        ],
        (_, _) =>
            (q) => tex.at((q.y + w / 2) / w, (q.x + h / 2) / h),
      );
    case 'charm':
      final r = 0.0075 * s, th = 0.0022 * s;
      final a = evenAngles(10, phase: math.pi / 2);
      final o = polar(a, (t) {
        final i = ((t - math.pi / 2) / (math.pi / 5)).round();
        return i.isEven ? 1.0 : 0.45;
      });
      final cyy = top - r;
      f.transform = (q) => place(Vector3(q.x, q.y + cyy, q.z));
      sweep(
        f,
        [
          Ring(apex(10), -th / 2),
          Ring(scaled(o, r * 0.85), -th / 2),
          Ring(scaled(o, r), 0),
          Ring(scaled(o, r * 0.85), th / 2),
          Ring(apex(10), th / 2),
        ],
        (_, _) => flat(KAtlas.charm),
        split: true,
      );
    case 'fob':
      final w = 0.014 * s, h = 0.024 * s, th = 0.005 * s;
      final a = evenAngles(24, phase: -math.pi / 2);
      final rr = _rrect(w / 2, h / 2, 3);
      final o = polar(a, rr);
      final cyy = top - h / 2;
      f.transform = (q) => place(Vector3(q.x, q.y + cyy, q.z));
      sweep(f, [
        Ring(apex(24), -th / 2),
        Ring(scaled(o, 0.85), -th / 2),
        Ring(o, -th / 4),
        Ring(o, th / 4),
        Ring(scaled(o, 0.85), th / 2),
        Ring(apex(24), th / 2),
      ], (seg, _) => flat(seg == 4 ? KAtlas.charmDark : KAtlas.charm));
  }
}

// ------------------------------------------------------------ build

/// [d] (a key) as a model.
ItemModel buildKey(GameItemDesign d, FacetLook look) {
  final parts = Parts();
  final k = buildKeyInto(parts, d, '');
  _ring(parts, k, d);
  final pieces = parts.pieces();
  final (lo, hi) = piecesBounds(pieces);
  final (allLo, allHi) = piecesBounds(pieces, carrier: true);
  final id = d.name
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  final code = (k.seed * 7919 % 10000).toString().padLeft(4, '0');
  final info = ItemInfo(
    family: 'key',
    material: d.part('keyFinish'),
    hold: Vector3(0, k.bowY, 0),
    holdRadius: bowShape(k.bow).thick * k.rb / 2,
    bounds: (lo, hi),
    // (Long and thin: corner to corner, its bow to the top right.)
    icon: const IconView(yaw: 0.35, pitch: -0.1, roll: -math.pi / 4),
    carrier: d.part('keyExtra'),
    points: {'tip': Vector3.zero(), 'ring': Vector3(0, k.bowY, 0)},
    game: {
      'bow': k.bow,
      'bowFinish': k.cover,
      'collar': k.collar,
      'shaft': k.shaft,
      'bit': k.bit,
      'metal': d.part('keyFinish'),
      'lengthMm': ((hi.y - lo.y) * 1000).round(),
      'opens': 'lock_$id',
      'cutCode': '${k.bit.substring(0, 1).toUpperCase()}$code',
      'cuts': k.cuts,
      'glow': k.cover == 'glow',
      'turnAxis': [0, 1, 0],
    },
  );
  final bowSpan = k.rb * 3.2;
  return assemble(
    d: d,
    look: look,
    pieces: pieces,
    page: premultiplied(paintKeyPage(d, look.textureScale)),
    info: info,
    shots: shotsOf(
      lo,
      hi,
      allLo,
      allHi,
      detail: (Vector3(0, k.bowY, 0), bowSpan),
      end: (Vector3(k.r * 2, 0.006 * k.S, 0), 0.03 * k.S),
    ),
    clearBody: k.cover == 'clear' ? Clear.plastic : null,
  );
}
