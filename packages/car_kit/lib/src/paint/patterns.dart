/// Paint patterns: custom paintwork laid over the body's paint and under
/// the livery (dots, stars, scallops, lace, pinstripes, wood panels,
/// streamline bars, waves, bands, two-tone splits). Like a livery, a
/// pattern is a function of where a point is on the car, measured from
/// the body's own lines (its belt, its sill, its arches, its roof), so
/// each one fits every body. It is painted into the car's page once, in
/// the paint's finish (candy scallops, flake lace).
library;

import 'dart:math' as math;

import '../design.dart';
import 'finish.dart';
import 'livery.dart';
import 'page.dart';
import 'tiles.dart';

/// A paint pattern, in the pattern's own colours (the channels
/// 'pattern1' and 'pattern2').
enum BodyPattern {
  none('None', 'Plain paint', 0),
  polkaDots('Polka dots', 'Big dots all over the car', 1),
  starField('Star field', 'Stars big and small scattered over the car', 2),
  stars(
    'Star trail',
    'A big star on the nose and a trail of stars shrinking along each side',
    2,
  ),
  doorSlash('Door slashes', 'Three leaning stripes across each door', 2),
  pinstripes(
    'Pinstripes',
    'Fine coachlines along the shoulder and round the arches, lined '
        'panels on the bonnet and the roof',
    2,
  ),
  scallops('Scallops', 'Long pointed tongues from the nose, each lined', 2),
  lace(
    'Lace panels',
    'Panels sprayed through lace on the roof, the bonnet and the sides',
    2,
  ),
  woodgrain(
    'Woodgrain panels',
    'Wood panels along the sides and the tail, in a pale wood frame',
    2,
  ),
  speedLines(
    'Speed lines',
    'Three bright streamline bars from the nose along each side, '
        'round-ended, and down the bonnet',
    1,
  ),
  waves(
    'Waves',
    'A rolling wave right round the lower body, its crests foaming',
    2,
  ),
  sunset(
    'Sunset bands',
    'Five bands along the side graded from one colour to the other, '
        'kicking up over the tail',
    2,
  ),
  swooshSplit(
    'Swoosh two-tone',
    'Everything under a line that rises to the tail in a second colour',
    2,
  ),
  vFront('V front', 'A V of colour up the nose and over the bonnet', 2);

  const BodyPattern(this.label, this.note, this.colours);
  final String label, note;

  /// How many of the pattern's colours it uses.
  final int colours;

  static const slot = 'pattern';
  static BodyPattern of(CarDesign d) {
    for (final v in values) {
      if (v.name == d.parts[slot]) return v;
    }
    return none;
  }
}

/// A plank of wood: [color] with the grain of the owner's board photo,
/// long streaks along the car and a knot now and then.
class WoodCoat extends Coat {
  WoodCoat(int color) : super(PaintFinish.satin, color);
  static final _board = grain('board');

  @override
  int at(int x, int y, double light, {Grain? on}) {
    // Streaks: long along the car, a texel or two deep.
    final n =
        _noise(x / 11, y / 1.15, 5) * 0.65 + _noise(x / 4, y / 0.8, 9) * 0.35;
    var c = shade(color, 0.8 + 0.34 * (n * 4).floor() / 4);
    // A knot: a dark eye, the grain bent round it.
    final kx = x ~/ 23, ky = y ~/ 9;
    if (_hash(kx, ky, 77) < 0.3) {
      final cx = kx * 23 + 4 + _hash(kx, ky, 78) * 15;
      final cy = ky * 9 + 2 + _hash(kx, ky, 79) * 5;
      final dx = (x + 0.5 - cx) / 2.2, dy = y + 0.5 - cy;
      final d = dx * dx + dy * dy;
      if (d < 0.5) {
        c = shade(color, 0.5);
      } else if (d < 2.2) {
        c = shade(color, 0.72);
      }
    }
    return _board.tint(c, x, y, 0.1);
  }

  @override
  double get gloss => 0.3;
}

/// What the second colour's paint is, where the two-tone puts it: the
/// car's own finish, or one of its own (a carbon roof, a satin black
/// bonnet).
enum SecondFinish {
  same('As the paint', 'The same finish as the rest of the car'),
  carbon(
    'Carbon weave',
    'A twill weave under clear, tinted with the second colour (black: '
        'plain carbon)',
  ),
  satin('Satin', 'Half gloss, whatever the car\'s finish'),
  matte('Matte', 'Flat, whatever the car\'s finish');

  const SecondFinish(this.label, this.note);
  final String label, note;

  static const slot = 'finish2';
  static SecondFinish of(CarDesign d) {
    for (final v in values) {
      if (v.name == d.parts[slot]) return v;
    }
    return same;
  }

  /// The second colour's coat in [color] on a car painted in [finish].
  Coat coat(PaintFinish finish, int color) => switch (this) {
    same => Coat(finish, color),
    carbon => CarbonCoat(color),
    satin => Coat(PaintFinish.satin, color),
    matte => Coat(PaintFinish.matte, color),
  };
}

/// Carbon fibre under clear: a two-by-two twill, its ribs running up
/// the diagonal, tinted with [color].
class CarbonCoat extends Coat {
  CarbonCoat(int color) : super(PaintFinish.solid, color) {
    // (The cloth is near black whatever the tint.)
    final k = mix(0xFF16171A, this.color, 0.3);
    _dark = shade(k, 0.72);
    _mid = k;
    _bright = mix(k, 0xFFD8DCE4, 0.3);
  }
  late final int _dark, _mid, _bright;

  @override
  int at(int x, int y, double light, {Grain? on}) {
    // A tow passes over two and under two, each row a step along: the
    // bright crown of each tow, its shoulders, the gap between.
    final k = (x + y) & 3;
    final c = k == 0 ? _bright : (k == 3 ? _dark : _mid);
    // The clear over it: a little more light where the panel faces up.
    return mix(c, 0xFFFFFFFF, 0.05 * light);
  }

  @override
  double get gloss => 1.15;
}

/// A texel's own number, the same every time.
double _hash(int x, int y, [int seed = 0]) {
  var h = (x * 374761393 + y * 668265263 + seed * 362437) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  h ^= h >> 16;
  return (h & 0xFFFF) / 65536;
}

double _noise(double x, double y, [int seed = 0]) {
  final xi = x.floor(), yi = y.floor();
  var fx = x - xi, fy = y - yi;
  fx = fx * fx * (3 - 2 * fx);
  fy = fy * fy * (3 - 2 * fy);
  final a = _hash(xi, yi, seed), b = _hash(xi + 1, yi, seed);
  final c = _hash(xi, yi + 1, seed), d = _hash(xi + 1, yi + 1, seed);
  return a + (b - a) * fx + (c - a + (a - b + d - c) * fx) * fy;
}

/// Whether ([dx], [dy]) from a five-pointed star's middle is in it
/// ([r]: its points' reach; one point is up).
bool inStar(double dx, double dy, double r) {
  final d = math.sqrt(dx * dx + dy * dy);
  if (d > r) return false;
  const fifth = math.pi / 5;
  final a = (math.atan2(dx, dy) % (2 * fifth) + 2 * fifth) % (2 * fifth);
  final t = (a - fifth).abs();
  // (From a point, t = pi/5, in to the notch beside it, t = 0.)
  final inner = r * 0.4;
  final u = fifth - t;
  final edge =
      r * inner * math.sin(fifth) / (r * math.sin(u) + inner * math.sin(t));
  return d < edge;
}

/// A pattern being painted: which of its coats covers a point of the
/// car.
class PatternPaint {
  PatternPaint(this.pattern, this.f, List<int> colors, PaintFinish finish)
    : coats = switch (pattern) {
        BodyPattern.woodgrain => [for (final c in colors) WoodCoat(c)],
        // (Bright bars: always a metal's sheen.)
        BodyPattern.speedLines => [
          for (final c in colors)
            Coat(
              finish == PaintFinish.flake || finish == PaintFinish.candy
                  ? finish
                  : PaintFinish.metallic,
              c,
            ),
        ],
        BodyPattern.sunset => [
          for (var k = 0; k < 5; k++)
            Coat(finish, mix(colors[0], colors[1], k / 4)),
        ],
        _ => [for (final c in colors) Coat(finish, c)],
      };

  final BodyPattern pattern;
  final LiveryFrame f;

  /// The pattern's coats (a wood panel's planks, a sunset's five bands),
  /// by [channel] less one.
  final List<Coat> coats;

  bool get isNone => pattern == BodyPattern.none;

  /// The coat over the point (null: the body's own paint).
  Coat? coat(PanelFace face, double s, double h, double z) {
    if (isNone) return null;
    final k = channel(face, s, h, z);
    return k == 0 ? null : coats[k - 1];
  }

  /// A texel's size on the car: along it, up a side, across the top.
  double get _tx => f.length / Atlas.sideR.w;
  double get _ty => (f.frame.y1 - f.frame.y0) / Atlas.sideR.h;

  /// The side's paint between the sill and the glass, at the door's
  /// front: its top.
  double get _shoulder {
    final b = f.body;
    return f.belt(b.frontAxleS + b.archRadius + 0.3);
  }

  /// Which of the pattern's coats covers the point [s] back, [h] up, [z]
  /// out on [face]: 1 and up (0: none). The two sides match.
  int channel(PanelFace face, double s, double h, double z) {
    final side = face == PanelFace.sideR || face == PanelFace.sideL;
    final top = face == PanelFace.top;
    final front = face == PanelFace.front, back = face == PanelFace.back;
    final a = z.abs();
    final b = f.body;
    final l = f.length, w2 = f.w2, base = f.base;
    final clear = f.stripTop;
    final fa = b.frontAxleS, ra = b.rearAxleS, arch = b.archRadius;
    final hub = b.wheelRadius;
    final cowl = b.cabin.first.$1;
    final roof = b.roofSpan;
    final roofHalf = b.cabinHalfWidth(1);
    switch (pattern) {
      case BodyPattern.none:
        return 0;

      case BodyPattern.polkaDots:
        // A slanted grid of dots on each face.
        final (p, q) = top ? (s, z) : (side ? (s, h) : (z, h));
        const pitch = 0.21, r = 0.058;
        const rowH = pitch * 0.866;
        final j0 = (q / rowH).floor();
        for (final j in [j0, j0 + 1]) {
          final off = j.isOdd ? pitch / 2 : 0.0;
          final cx = ((p - off) / pitch).roundToDouble() * pitch + off;
          final dx = p - cx, dy = q - j * rowH;
          if (dx * dx + dy * dy < r * r) return 1;
        }
        return 0;

      case BodyPattern.starField:
        if (front || back) return 0;
        // A star to a cell, most cells: its place and size its own.
        final (p, q) = top ? (s, z + w2) : (s, h);
        const cell = 0.36;
        final i = (p / cell).floor(), j = (q / cell).floor();
        final seed = top ? 11 : 3;
        final pick = _hash(i, j, seed);
        if (pick < 0.22) return 0;
        final r = 0.055 + 0.075 * _hash(i, j, seed + 1);
        final cx =
            (i + r / cell + (1 - 2 * r / cell) * _hash(i, j, seed + 2)) * cell;
        final cy =
            (j + r / cell + (1 - 2 * r / cell) * _hash(i, j, seed + 3)) * cell;
        // (On top: their points toward the nose.)
        final hit = top ? inStar(q - cy, cx - p, r) : inStar(p - cx, q - cy, r);
        return hit ? (pick < 0.62 ? 1 : 2) : 0;

      case BodyPattern.stars:
        if (top) {
          // The big one: on the bonnet; a body with none: on the roof's
          // front.
          final (cs, r) = cowl > 0.62
              ? (cowl * 0.52, math.min(0.3, cowl * 0.4))
              : (roof.$1 + 0.42, math.min(0.3, roofHalf - 0.12));
          if (inStar(z, cs - s, r)) return 1;
          return inStar(z, cs - s, r * 1.28) ? 2 : 0;
        }
        if (!side) return 0;
        // A trail along the shoulder: each star smaller than the last.
        // (Each as big as the shoulder has room for; every other one in
        // the second colour.)
        final yc = (clear + _shoulder) / 2 - 0.005;
        var r = math.min(0.13, (_shoulder - clear - 0.03) / 2 / 0.9);
        var cs = fa + arch + 0.1 + r;
        for (var k = 0; r > 0.035 && cs + r < l - 0.06; k++) {
          if ((s - cs).abs() < r) {
            return inStar(s - cs, h - yc + r * 0.1, r) ? (k.isEven ? 1 : 2) : 0;
          }
          cs += r * 2.3;
          r *= 0.86;
        }
        return 0;

      case BodyPattern.doorSlash:
        if (!side || b.doors.isEmpty) return 0;
        final door = b.doors.first;
        final y0 = f.sill + 0.025;
        final y1 = math.min(f.belt(s), _shoulder) - 0.03;
        if (h < y0 || h > y1) return 0;
        // (Leaning back as they rise.)
        final mid = (door.fromS + door.toS) / 2;
        final q = s - mid - (h - (y0 + _shoulder) / 2) * 0.55 + 0.27;
        if (q < 0 || q > 0.54) return 0;
        final k = (q / 0.18).floor();
        if (q - k * 0.18 > 0.125) return 0;
        return k == 1 ? 2 : 1;

      case BodyPattern.pinstripes:
        if (top) {
          final t = math.max(_tx, 2 * w2 / Atlas.top.h) * 0.6;
          // A lined panel: two lines, the inner one's corners cut.
          int panel(double s0, double s1, double half) {
            if (s1 - s0 < 0.34 || half < 0.2) return 0;
            final ds = math.min(s - s0, s1 - s), dz = half - a;
            if (ds < -t || dz < -t) return 0;
            if (math.min(ds, dz).abs() < t) return 1;
            const inset = 0.055, cut = 0.09;
            final es = ds - inset, ez = dz - inset;
            if (es < -t || ez < -t) return 0;
            if (es + ez < cut) return (es + ez - cut).abs() < t * 1.3 ? 2 : 0;
            return math.min(es, ez).abs() < t ? 2 : 0;
          }

          final bonnet = panel(0.14, cowl - 0.1, w2 - 0.17);
          if (bonnet != 0) return bonnet;
          final r = panel(roof.$1 + 0.12, roof.$2 - 0.12, roofHalf - 0.11);
          if (r != 0) return r;
          // A lozenge in the roof's middle.
          final ms = (roof.$1 + roof.$2) / 2;
          final d = (s - ms).abs() / 0.2 + a / 0.11;
          return d < 1 && d > 0.72 ? 2 : 0;
        }
        // The shoulder's coachlines: two rows of the page, a row between.
        final edge = side ? f.belt(s) : f.belt(front ? 0.08 : l - 0.08);
        final row = ((f.frame.y1 - h) / _ty).floor();
        final line = ((f.frame.y1 - (edge - 0.07)) / _ty).floor();
        if (side && (s < 0.1 || s > l - 0.1)) return 0;
        if (row == line) return 1;
        if (row == line + 2) return 2;
        if (!side) return 0;
        // A line round each arch.
        for (final axle in [fa, ra]) {
          final d = math.sqrt((s - axle) * (s - axle) + (h - hub) * (h - hub));
          if ((d - arch - 0.065).abs() < math.max(_tx, _ty) * 0.55 &&
              h > hub + 0.03 &&
              row > line + 3) {
            return 2;
          }
        }
        return 0;

      case BodyPattern.scallops:
        if (back) return 0;
        if (front) return 1;
        final line = math.max(0.018, (top ? 2 * w2 / Atlas.top.h : _ty) * 0.8);
        if (top) {
          // Three tongues over the bonnet and on up the roof: the middle
          // one the longest.
          final pitch = 2 * w2 / 3;
          final k = (z / pitch).round().clamp(-1, 1);
          final len = l * (k == 0 ? 0.36 : 0.24);
          if (s > len) return 0;
          final half = (pitch / 2 - 0.03) * math.sqrt(1 - s / len);
          final d = half - (z - k * pitch).abs();
          if (d < 0) return 0;
          return d < line || s > len - 0.05 ? 2 : 1;
        }
        // Two along the side, the lower one the longer.
        final y0 = f.sill + 0.02, y1 = _shoulder - 0.025;
        if (h < y0 || h > math.min(y1, f.belt(s) - 0.012)) return 0;
        final bh = (y1 - y0) / 2;
        final k = ((h - y0) / bh).floor().clamp(0, 1);
        final len = l * const [0.84, 0.56][k];
        if (s > len) return 0;
        final yc = y0 + (k + 0.5) * bh;
        final half = (bh / 2 - 0.012) * math.sqrt(1 - s / len);
        final d = half - (h - yc).abs();
        if (d < 0) return 0;
        return d < line || s > len - 0.05 ? 2 : 1;

      case BodyPattern.lace:
        // A panel: its edge lined, lace inside.
        int panel(
          double p,
          double q,
          double p0,
          double p1,
          double q0,
          double q1,
        ) {
          if (p1 - p0 < 0.3 || q1 - q0 < 0.16) return 0;
          final e = math.min(
            math.min(p - p0, p1 - p),
            math.min(q - q0, q1 - q),
          );
          if (e < 0) return 0;
          if (e < 0.03) return 2;
          if (e < 0.05) return 0;
          // The lace: a ring of petals in each cell, a bead in its
          // middle and at its corners, threads between.
          const c = 0.2;
          final dx = (p - p0) % c - c / 2, dy = (q - q0) % c - c / 2;
          final d = math.sqrt(dx * dx + dy * dy);
          if (d < 0.026) return 1;
          if (d > 0.05 && d < 0.082) {
            return math.cos(6 * math.atan2(dy, dx)) > -0.5 ? 1 : 0;
          }
          final cx = c / 2 - dx.abs(), cy = c / 2 - dy.abs();
          if (cx * cx + cy * cy < 0.03 * 0.03) return 1;
          if (d >= 0.082 && (dx.abs() - dy.abs()).abs() < 0.016) return 1;
          return 0;
        }

        if (top) {
          final r = panel(
            s,
            z,
            roof.$1 + 0.12,
            roof.$2 - 0.12,
            -(roofHalf - 0.1),
            roofHalf - 0.1,
          );
          if (r != 0) return r;
          return panel(s, z, 0.15, cowl - 0.1, -(w2 - 0.18), w2 - 0.18);
        }
        if (!side) return 0;
        return panel(
          s,
          h,
          fa + arch + 0.08,
          ra - arch - 0.08,
          f.sill + 0.04,
          _shoulder - 0.045,
        );

      case BodyPattern.woodgrain:
        if (top || front) return 0;
        const rail = 0.04;
        final y0 = clear + 0.02;
        if (back) {
          final y1 = f.belt(l - 0.08) - 0.04;
          final e = math.min(math.min(h - y0, y1 - h), w2 - 0.07 - a);
          if (e < 0) return 0;
          return e < rail ? 2 : 1;
        }
        final y1 = f.belt(s) - 0.04;
        var e = math.min(
          math.min(h - y0, y1 - h),
          math.min(s - 0.1, l - 0.1 - s),
        );
        // (Cut round the arches, framed there too.)
        for (final axle in [fa, ra]) {
          final d = math.sqrt((s - axle) * (s - axle) + (h - hub) * (h - hub));
          e = math.min(e, d - arch - 0.03);
        }
        if (e < 0) return 0;
        if (e < rail) return 2;
        // An upright rail at each door's back edge.
        for (final door in b.doors) {
          if ((s - door.toS).abs() < 0.02) return 2;
        }
        return 1;

      case BodyPattern.speedLines:
        if (top) {
          // Three down the bonnet's middle.
          if (cowl < 0.62) return 0;
          final mid = a < 0.022;
          final out = (a - 0.085).abs() < 0.022;
          if (!mid && !out) return 0;
          return s > 0.06 && s < cowl - (mid ? 0.06 : 0.2) ? 1 : 0;
        }
        if (back) return 0;
        final room = _shoulder - clear - 0.05;
        final pitch = math.min(0.085, room / 3);
        final thick = math.max(pitch * 0.5, _ty * 1.2);
        final k = ((h - clear - 0.04) / pitch).floor();
        if (k < 0 || k > 2) return 0;
        final yc = clear + 0.04 + (k + 0.5) * pitch;
        if ((h - yc).abs() > thick / 2) return 0;
        if (front) return 1;
        // (The top one the longest; each ends round.)
        final end = l * (0.58 + 0.14 * k);
        if (s < end - thick / 2) return 1;
        final dx = s - (end - thick / 2), dy = h - yc;
        return dx * dx + dy * dy < thick * thick / 4 ? 1 : 0;

      case BodyPattern.waves:
        if (top) return 0;
        final p = side ? s : z + w2 + (front ? 0.0 : l);
        // (Crests: points, the troughs round.)
        double crest(double p) =>
            1 - math.pow((math.sin(math.pi * p / 0.56)).abs(), 0.7).toDouble();
        final hc = base + 0.2 + 0.15 * crest(p);
        if (h < hc - 0.04) {
          // A second, lower line of foam, half a wave on.
          final h2 = base + 0.1 + 0.1 * crest(p + 0.28);
          return h < h2 && h > h2 - math.max(0.026, _ty) ? 2 : 1;
        }
        return h < hc ? 2 : 0;

      case BodyPattern.sunset:
        final y0 = base + 0.07, y1 = clear + 0.16;
        final bh = (y1 - y0) / 5;
        // (Sheared up over the tail, each band keeping its height.)
        final sk = ra - arch - 0.05;
        if (top && s <= sk) return 0;
        final q = s <= sk ? h - y0 : h - y0 - (s - sk) * 0.95;
        if (q < 0 || q >= bh * 5) return 0;
        return 1 + (q / bh).floor().clamp(0, 4);

      case BodyPattern.swooshSplit:
        final t = (s / l).clamp(0.0, 1.0);
        final hc = base + 0.2 + (f.belt(l * 0.82) - base - 0.1) * t * t;
        if (h < hc) return 1;
        return h > hc + 0.022 && h < hc + 0.022 + math.max(0.024, _ty) ? 2 : 0;

      case BodyPattern.vFront:
        if (front) {
          // The V: its point low in the middle, its arms up and out.
          final hv = f.crease - 0.04;
          final slope = (f.frame.frontY1 - hv) / (0.55 * w2);
          final d = h - hv - a * slope;
          // (Its edge as wide across as it is up the middle.)
          if (d > 0.035 * math.sqrt(1 + slope * slope)) return 1;
          return d > 0 ? 2 : 0;
        }
        if (!top || s > cowl) return 0;
        // Over the bonnet it widens to the windscreen's foot.
        final half = w2 * (0.55 + 0.45 * s / cowl);
        final d = half - a;
        if (d > 0.045) return 1;
        return d > 0 ? 2 : 0;
    }
  }
}
