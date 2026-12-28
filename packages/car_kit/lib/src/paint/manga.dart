/// The manga liveries: a car drawn as a comic's page draws one. Ink
/// outlines along the panels' edges, cross-hatched shading that follows
/// each panel, screentone dots, speed lines streaking back, a burst of
/// focus lines, and a spot colour over the ink.
///
/// The body's paint is the paper; the livery's first colour is the ink
/// and its second the tone or the spot colour, so each is recoloured
/// like any livery's. Nothing here is a copy of a comic's art: only its
/// way of drawing (lines, hatching, dots).
library;

import 'dart:math' as math;

import '../bodies/body.dart';
import 'livery.dart';

/// A lattice point's own number, the same every time (0..1).
double _hash(int x, int y, [int seed = 0]) {
  var h = (x * 374761393 + y * 668265263 + seed * 362437) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  h ^= h >> 16;
  return (h & 0xFFFF) / 65536;
}

/// Smooth noise along a line (lattice of one), 0..1.
double _wave(double x, int seed) {
  final xi = x.floor();
  var f = x - xi;
  f = f * f * (3 - 2 * f);
  final a = _hash(xi, 7, seed), b = _hash(xi + 1, 7, seed);
  return a + (b - a) * f;
}

/// How far apart hatching strokes are (well over a texel, so each
/// stroke reads as a pen line, not as speckle).
const _pitch = 0.125;

/// One texel of the page on a side, in metres along and up: a drawn
/// line is never thinner (it would break up).
const _texelS = 0.0178, _texelH = 0.021;

/// What a manga livery knows of the car at a point.
class _Car {
  _Car(this.f)
    : l = f.length,
      base = f.base,
      sill = f.sill,
      fa = f.body.frontAxleS,
      ra = f.body.rearAxleS,
      arch = f.body.archRadius,
      hub = f.body.wheelRadius;
  final LiveryFrame f;
  final double l, base, sill, fa, ra, arch, hub;

  double belt(double s) => f.belt(s);

  /// How far ([s], [h]) is from the nearer wheel's hub.
  double wheel(double s, double h) {
    final dy = h - hub;
    final a = math.sqrt((s - fa) * (s - fa) + dy * dy);
    final b = math.sqrt((s - ra) * (s - ra) + dy * dy);
    return math.min(a, b);
  }

  /// How far up the lower body the point is: 0 at its foot, 1 at the
  /// belt.
  double up(double s, double h) =>
      ((h - base) / (belt(s) - base)).clamp(0.0, 1.5);

  /// The doors' edges on both sides (a door on one side only is not
  /// drawn: the two sides are painted alike).
  Iterable<double> get cuts sync* {
    for (final DoorSpec d in f.body.doors) {
      if (d.oneSide != null) continue;
      yield d.fromS;
      yield d.toS;
    }
  }
}

/// The ink outlines along a side's panel edges: the belt, the sill
/// between the wheels, a ring round each arch, the doors' cuts, the
/// roof's line and the car's two ends. A drawn line wavers a little, as
/// a pen's does.
bool _outline(_Car c, double s, double h) {
  final wob = (_wave(s / 0.21, 3) - 0.5) * 0.008;
  final belt = c.belt(s);
  // (Bold: the belt and the roof are the car's main lines.)
  if ((h - belt - wob).abs() < 0.026) return true;
  final top = c.f.body.top(s.clamp(0.0, c.l));
  if (h > top - 0.045 && h > belt + 0.06) return true;
  if (s < 0.04 || s > c.l - 0.04) return true;
  final w = c.wheel(s, h);
  if ((w - c.arch - 0.04).abs() < 0.022) return true;
  if (w < c.arch + 0.02) return false;
  if ((h - c.sill - wob).abs() < 0.02 &&
      s > c.fa + c.arch &&
      s < c.ra - c.arch) {
    return true;
  }
  if (h > c.sill && h < belt) {
    for (final cut in c.cuts) {
      if ((s - cut).abs() < 0.017) return true;
    }
  }
  return false;
}

/// Hatching: pen strokes [pitch] apart leaning [lean] (their run up for
/// each metre back), each a little short or long of its neighbours and
/// some left out, as hand hatching is.
bool _hatch(double s, double h, double lean, double pitch, int seed) {
  final q = (s * lean - h) / pitch;
  final line = q.floor();
  if (q - line > 0.3) return false;
  // (Along the stroke: where it starts and stops.)
  final along = s + h * lean;
  final skip = _hash(line, (along / 0.4).floor(), seed);
  return skip > 0.1;
}

/// The hatched shading of a side: the lower body's foot is cross
/// hatched (two leans), the band above it hatched one way, the panel's
/// top left clean: the light is from above. Under each arch's ring the
/// strokes thicken.
bool _shade(_Car c, double s, double h) {
  final belt = c.belt(s);
  if (h > belt - 0.05 || h < c.base + 0.02) return false;
  final w = c.wheel(s, h);
  if (w < c.arch + 0.07) return false;
  // (Each panel is shaded by itself: the strokes stop short of a
  // door's cut.)
  for (final cut in c.cuts) {
    if ((s - cut).abs() < 0.045) return false;
  }
  final t = c.up(s, h);
  final nearArch = w < c.arch + 0.16;
  if (t < 0.34 || nearArch) {
    return _hatch(s, h, 1, _pitch, 11) || _hatch(s, h, -1, _pitch, 12);
  }
  if (t < 0.6) return _hatch(s, h, 1, _pitch, 11);
  return false;
}

/// Screentone: dots on a slanted grid, bigger where [dark] is nearer 1
/// (none at 0).
bool _dots(double s, double h, double dark) {
  if (dark <= 0.04) return false;
  const pitch = 0.105;
  final u = (s + h) / pitch, v = (s - h) / pitch;
  final du = u - u.floor() - 0.5, dv = v - v.floor() - 0.5;
  final r = 0.62 * math.sqrt(dark.clamp(0.0, 1.0));
  return du * du + dv * dv < r * r;
}

/// A speed line's ink at a point: rows of streaks, each starting where
/// it likes and thinning to its tail end. [row]: how tall a row is;
/// [from], [to]: where streaks may run. Gives 0 (none), 1 (ink) or 2
/// (one of the few in the second colour).
int _streak(double s, double h, double row, double from, double to) {
  final j = (h / row).floor();
  final a = _hash(j, 1, 21), b = _hash(j, 2, 21), k = _hash(j, 3, 21);
  if (k < 0.2) return 0;
  final start = from + a * (to - from) * 0.55;
  final end = math.min(to, start + (0.25 + b * 0.75) * (to - start));
  if (s < start || s > end) return 0;
  // (Full at its head, a point at its tail.)
  final t = (s - start) / (end - start);
  final half = row * (0.12 + 0.3 * k) * (1 - t * 0.85);
  final mid = (j + 0.5) * row;
  if ((h - mid).abs() > math.max(half, _texelH * 0.5)) return 0;
  return k > 0.86 ? 2 : 1;
}

/// A burst of focus lines round the middle of the side: wedges of ink
/// pointing in at a jagged flash in the second colour.
int _burst(_Car c, double s, double h) {
  final cs = (c.fa + c.ra) / 2;
  final ch = (c.sill + c.belt(cs)) / 2;
  final dx = s - cs, dy = (h - ch) * 1.25;
  final r = math.sqrt(dx * dx + dy * dy);
  final a = math.atan2(dy, dx);
  // The flash: a star of uneven points.
  const points = 11;
  final p = (a / (2 * math.pi) + 0.5) * points;
  final pi0 = p.floor();
  final tip = 0.3 + 0.12 * _hash(pi0 % points, 5, 31);
  final edge = 0.17 + (tip - 0.17) * (1 - ((p - pi0) - 0.5).abs() * 2);
  if (r < edge * 0.72) return 2;
  if (r < edge) return 1;
  // The focus lines: each a wedge, thin at its inner end.
  const spokes = 34;
  final q = (a / (2 * math.pi) + 0.5) * spokes;
  final qi = q.floor() % spokes;
  final inner = edge + 0.1 + 0.3 * _hash(qi, 6, 31);
  if (r < inner) return 0;
  final wide =
      (0.12 + 0.3 * _hash(qi, 8, 31)) * ((r - inner) / 0.7).clamp(0.0, 1.0);
  final off = ((q - q.floor()) - 0.5).abs();
  // (Never thinner than a texel across.)
  final least = _texelS * 0.6 / (r * 2 * math.pi / spokes);
  return off < math.max(wide, least) ? 1 : 0;
}

/// The top's own outlines: the edges all round, and the lines across at
/// the windscreen's and the back glass's feet.
bool _topOutline(_Car c, double s, double a) {
  if (a > c.f.w2 - 0.05) return true;
  if (s < 0.04 || s > c.l - 0.04) return true;
  final cab = c.f.body.cabin;
  final wob = (_wave(a / 0.19, 4) - 0.5) * 0.008;
  return (s - cab.first.$1 - wob).abs() < 0.02 ||
      (s - cab.last.$1 - wob).abs() < 0.02;
}

/// The nose's and the tail's.
bool _endOutline(_Car c, double a, double h) =>
    a > c.f.w2 - 0.05 || (h - c.f.crease).abs() < 0.022 || h < c.base + 0.045;

/// Whether the point [s] back, [h] up, [z] out on [face] is on one of
/// the ink outlines a drawn car has (paint_jobs.dart's comic car).
bool inkOutline(LiveryFrame f, PanelFace face, double s, double h, double z) {
  final c = _Car(f);
  return switch (face) {
    PanelFace.sideR || PanelFace.sideL => _outline(c, s, h),
    PanelFace.top => _topOutline(c, s, z.abs()),
    _ => _endOutline(c, z.abs(), h),
  };
}

/// The channel (0: the paper; 1: the ink; 2: the tone or spot colour)
/// of a manga [livery] at the point [s] back, [h] up, [z] out on
/// [face].
int mangaChannel(
  Livery livery,
  LiveryFrame f,
  PanelFace face,
  double s,
  double h,
  double z,
) {
  final c = _Car(f);
  final side = face == PanelFace.sideR || face == PanelFace.sideL;
  final top = face == PanelFace.top;
  final a = z.abs();
  final w2 = f.w2;
  bool topOutline() => _topOutline(c, s, a);
  bool endOutline() => _endOutline(c, a, h);
  // (How far in from the top's edge, 0 at the edge to 1 at the middle;
  // an end's shading by its height.)
  final inTop = 1 - a / w2;
  final endUp = ((h - c.base) / (f.crease + 0.25 - c.base)).clamp(0.0, 1.5);

  switch (livery) {
    case Livery.mangaInk:
      if (side) return _outline(c, s, h) || _shade(c, s, h) ? 1 : 0;
      if (top) {
        if (topOutline()) return 1;
        // (Hatched down each flank, the middle clean.)
        return inTop < 0.3 && _hatch(s, a, 1, _pitch, 13) ? 1 : 0;
      }
      if (endOutline()) return 1;
      if (endUp < 0.35) {
        return _hatch(a, h, 1, _pitch, 14) || _hatch(a, h, -1, _pitch, 15)
            ? 1
            : 0;
      }
      return endUp < 0.6 && _hatch(a, h, 1, _pitch, 14) ? 1 : 0;
    case Livery.mangaTone:
      if (side) {
        if (_outline(c, s, h)) return 1;
        if (h > c.belt(s) - 0.03 || c.wheel(s, h) < c.arch + 0.055) return 0;
        // (Darkest at the foot, clean at the top of the panel.)
        return _dots(s, h, 0.95 - c.up(s, h) * 1.25) ? 2 : 0;
      }
      if (top) {
        if (topOutline()) return 1;
        return _dots(s, a, 0.75 - inTop * 2.2) ? 2 : 0;
      }
      if (endOutline()) return 1;
      return _dots(a, h, 0.95 - endUp * 1.25) ? 2 : 0;
    case Livery.mangaSpeed:
      if (side) {
        // (Streaming back from behind the front wheel, off the tail.)
        if (h > c.belt(s) - 0.02 || h < c.base + 0.03) return 0;
        if (c.wheel(s, h) < c.arch + 0.04) return 0;
        return _streak(s, h, 0.05, c.fa - c.arch * 0.5, c.l + 0.3);
      }
      if (top) {
        // (Over the roof and the tail, from the windscreen back.)
        return _streak(s, a + 3, 0.06, f.body.cabin.first.$1, c.l + 0.3);
      }
      if (face == PanelFace.front) return 0;
      // (The streaks' ends on the tail: short dashes.)
      return _streak(c.l + (h - c.base) * 0.2, h, 0.05, 0, c.l + 0.3);
    case Livery.mangaBurst:
      if (!side) return 0;
      if (h > c.belt(s) - 0.02 || h < c.base + 0.03) return 0;
      if (c.wheel(s, h) < c.arch + 0.04) return 0;
      return _burst(c, s, h);
    case Livery.mangaSpot:
      // The spot colour: the tail's lower body behind a slanted edge,
      // breaking up into dots ahead of it; the ink over all of it.
      final double q;
      if (side) {
        if (_outline(c, s, h) || _shade(c, s, h)) return 1;
        if (h > c.belt(s) - 0.03 || c.wheel(s, h) < c.arch + 0.055) return 0;
        q = s - (h - c.base) * 0.9 - c.l * 0.42;
        if (q > 0.3) return 2;
        return _dots(s, h, q / 0.3) ? 2 : 0;
      }
      if (top) {
        if (topOutline()) return 1;
        if (inTop < 0.3 && _hatch(s, a, 1, _pitch, 13)) return 1;
        q = s - c.l * 0.78;
        if (q > 0.3) return 2;
        return _dots(s, a, q / 0.3) ? 2 : 0;
      }
      if (endOutline()) return 1;
      if (face == PanelFace.front) {
        return endUp < 0.5 && _hatch(a, h, 1, _pitch, 14) ? 1 : 0;
      }
      return 2;
    default:
      return 0;
  }
}
