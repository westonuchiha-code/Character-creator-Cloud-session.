// The realistic base's picture, painted in code the way the early 2000s
// painted a face for a low-poly head: a small portrait with the light
// and shade painted into it (from above and in front), tones kept in a
// few soft patches, features drawn with a definite hand, muted colour.
//
// Every texel is worked out from where it lies on the base (mm), so the
// features land where the mesh has them.
import 'dart:math' as math;
import 'dart:typed_data';

import 'base_shape.dart';
import 'head_shape.dart' show P3, smooth;

/// A colour (0..1 each, as painted: sRGB).
typedef Rgb = (double r, double g, double b);

Rgb _c(int r, int g, int b) => (r / 255, g / 255, b / 255);
Rgb _mix(Rgb a, Rgb b, double t) {
  t = t.clamp(0.0, 1.0);
  return (
    a.$1 + (b.$1 - a.$1) * t,
    a.$2 + (b.$2 - a.$2) * t,
    a.$3 + (b.$3 - a.$3) * t,
  );
}

Rgb _mul(Rgb a, double k) => (a.$1 * k, a.$2 * k, a.$3 * k);

double _hash(int x, int y) {
  var n = (x * 374761393 + y * 668265263) & 0x7fffffff;
  n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff;
  n ^= n >> 16;
  return (n & 0xffff) / 65535.0;
}

double _noise(double x, double y) {
  final xi = x.floor(), yi = y.floor();
  var fx = x - xi, fy = y - yi;
  fx = fx * fx * (3 - 2 * fx);
  fy = fy * fy * (3 - 2 * fy);
  final a = _hash(xi, yi), b = _hash(xi + 1, yi);
  final c = _hash(xi, yi + 1), d = _hash(xi + 1, yi + 1);
  return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy;
}

double _g(double dx, double dy, double rx, double ry) =>
    math.exp(-(dx * dx) / (rx * rx) - (dy * dy) / (ry * ry));

double _seg(double px, double py, double ax, double ay, double bx, double by) {
  final dx = bx - ax, dy = by - ay;
  final t = (((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)).clamp(
    0.0,
    1.0,
  );
  final ex = px - ax - dx * t, ey = py - ay - dy * t;
  return math.sqrt(ex * ex + ey * ey);
}

double _tab(List<double> t, double y) {
  if (y <= t[0]) return t[1];
  for (var i = 2; i < t.length; i += 2) {
    if (y <= t[i]) {
      final f = (y - t[i - 2]) / (t[i] - t[i - 2]);
      return t[i - 1] + (t[i + 1] - t[i - 1]) * f;
    }
  }
  return t[t.length - 1];
}

/// The paints of this face (the owner's, from the photos: fair warm skin,
/// dark brown hair and brows, brown eyes), dark to light.
abstract final class RSkin {
  static final skin = [
    _c(44, 30, 28),
    _c(84, 58, 50),
    _c(124, 90, 76),
    _c(160, 122, 102),
    _c(190, 152, 128),
    _c(212, 176, 150),
    _c(228, 196, 172),
  ];
  static final red = _c(176, 96, 82);
  static final cool = _c(118, 108, 104);
  static final hair = [
    _c(20, 15, 13),
    _c(38, 28, 22),
    _c(58, 43, 33),
    _c(80, 61, 47),
    _c(104, 82, 64),
  ];
  static final brow = _c(36, 26, 21);
}

Rgb _ramp(List<Rgb> p, double t) {
  final s = t.clamp(0.0, 1.0) * (p.length - 1);
  final i = math.min(s.floor(), p.length - 2);
  return _mix(p[i], p[i + 1], s - i);
}

// Tones kept in [n] patches with soft painted edges between them.
double _patch(double t, int n, double soft) {
  final s = t * n, i = s.floorToDouble();
  return (i + smooth(0.5 - soft, 0.5 + soft, s - i)) / n;
}

// The light the picture is painted in: from above and in front, a little
// to the figure's right.
const _lx = -0.16, _ly = 0.5, _lz = 0.85;

// A second, softer light from behind and above, for a whole figure: a
// body is seen from behind as often as from in front, and its back is
// painted lit in its own right, the sides between the two turning away.
double _figureLight(double nx, double ny, double nz, {bool even = false}) {
  final key = ((even ? 0 : nx * _lx) + ny * _ly + nz * _lz) / 0.999;
  final fill = 0.78 * (ny * 0.42 - nz * 0.9) / 0.993 - 0.05;
  const k = 0.25;
  final h = math.max(k - (key - fill).abs(), 0.0) / k;
  return math.max(key, fill) + h * h * k / 4;
}

/// How much of that light falls on the skin at ([deg], [y]). [figure]:
/// on a whole figure's head ([_figureLight]).
double _lightOn(
  double deg,
  double y, [
  RPerson who = RPerson.man,
  bool figure = false,
]) {
  P3 p(double d, double h) => figure
      ? basePoint(d, h, detail: true, who: who, neck: 1)
      : basePoint(d, h, detail: true);
  final a = p(deg - 1.2, y), b = p(deg + 1.2, y);
  // (Never across the ring where the bust's fan begins.)
  final below = y < bustTurn && !figure;
  final c = p(deg, figure || below || y - 1.4 >= bustTurn ? y - 1.4 : y);
  final d = p(deg, figure || !below || y + 1.4 < bustTurn ? y + 1.4 : y);
  final ux = b.$1 - a.$1, uy = b.$2 - a.$2, uz = b.$3 - a.$3;
  final vx = d.$1 - c.$1, vy = d.$2 - c.$2, vz = d.$3 - c.$3;
  var nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
  final th = deg * math.pi / 180;
  if (nx * math.sin(th) + nz * math.cos(th) < 0) {
    nx = -nx;
    ny = -ny;
    nz = -nz;
  }
  final l = math.sqrt(nx * nx + ny * ny + nz * nz);
  if (l < 1e-9) return 0;
  if (figure) return _figureLight(nx / l, ny / l, nz / l);
  return (nx * _lx + ny * _ly + nz * _lz) / l / 0.999;
}

/// The base's picture: [size] texels square, RGBA. [fine]: how many
/// times finer each way it is painted before being brought down to size
/// (its edges come out painted, not stepped). [stubble]: 0 a clean
/// shave, up to 1 a few days' growth.
Uint8List paintBase({int size = 512, int fine = 2, double stubble = 0}) {
  final out = Uint8List(size * size * 4);
  final n = fine * fine;
  for (var py = 0; py < size; py++) {
    for (var px = 0; px < size; px++) {
      var r = 0.0, g = 0.0, b = 0.0;
      for (var k = 0; k < n; k++) {
        // (In texels of a 512 picture, whatever the size: the hand's
        // marks stay the same size on the face.)
        final fx = (px + (k % fine + 0.5) / fine) * 512 / size;
        final fy = (py + (k ~/ fine + 0.5) / fine) * 512 / size;
        final c = fy > 440 ? _ears(fx, fy) : _skin(fx, fy, stubble);
        r += c.$1;
        g += c.$2;
        b += c.$3;
      }
      final o = (py * size + px) * 4;
      out[o] = (r / n * 255).round().clamp(0, 255);
      out[o + 1] = (g / n * 255).round().clamp(0, 255);
      out[o + 2] = (b / n * 255).round().clamp(0, 255);
      out[o + 3] = 255;
    }
  }
  return out;
}

// Where the beard grows (its upper edge), by degrees from the front.
double _beardLine(double a) => _tab(const [
  0, 61, 10, 62, 18, 60, 30, 63, 45, 73, 58, 88, 70, 104, 80, 112, 90, 112, //
], a);

Rgb _skin(
  double fx,
  double fy,
  double stubble, [
  RPerson who = RPerson.man,
  bool figure = false,
]) {
  final fem = who.female;
  final deg = baseDegOf(fx / 512), ring = baseYOf(fy / 512);
  final p = figure
      ? basePoint(deg, ring, who: who, neck: 1)
      : basePoint(deg, ring);
  final x = p.$1, y = p.$2, ax = x.abs(), a = deg.abs();
  final front = smooth(104, 84, a);
  // The brush: a little unevenness, a few texels across.
  final brush =
      (_noise(fx / 5.5, fy / 5.5) - 0.5) +
      0.5 * (_noise(fx / 2.1, fy / 2.1) - 0.5);

  // ---- the light on the forms, then the shadows a painter adds where
  // forms meet ----
  var t = 0.35 + 0.45 * smooth(-1.0, 0.95, _lightOn(deg, ring, who, figure));
  // (Hers: every shadow softer.)
  final hard = fem ? 0.6 : 1.0;
  if (a < 104 && y > 0) {
    t -= (fem ? 0.1 : 0.2) * _g(ax - 31, y - 118.5, 17, 4.5); // under the brow
    t -= 0.1 * hard * _g(ax - 32, y - 113, 20, 10); // the eye's hollow
    t -=
        0.07 *
        smooth(42, 78, a) *
        smooth(30, 60, y) *
        smooth(104, 90, a); // the face's sides
    t -= 0.16 * hard * _g(ax - 17.5, y - 114, 6, 8); // beside the nose's root
    t -= 0.08 * hard * _g(ax - 31, y - 104, 12, 3); // under the eye
    // The nose's sides (the far one from the light deeper), its ridge
    // and the ball of its tip.
    t -= (x > 0 ? 0.16 : 0.09) * hard * _g(ax - 10, y - 92, 3.6, 19);
    t +=
        0.07 * _g(x + 0.8, y - 98, 2.4, 18) +
        0.12 * _g(x + 1, y - 73.5, 4, 3.5);
    // Its wings: each one's crease round it, and the nostril under it.
    final wing = math.sqrt(
      math.pow(ax - (fem ? 12.5 : 13.5), 2) + math.pow((y - 68.5) * 1.1, 2),
    );
    t -=
        0.07 *
        smooth(1.6, 0.3, (wing - 5.6).abs()) *
        smooth(63.5, 66, y) *
        smooth(12.5, 15, ax);
    t += 0.04 * smooth(4, 1.5, wing);
    t -= (fem ? 0.34 : 0.42) * _g(ax - (fem ? 6.8 : 7.6), y - 65.6, 3.5, 1.5);
    t -= 0.22 * hard * _g(x, y - 62.3, 12, 2.4); // under the nose
    t -= (fem ? 0.02 : 0.06) * smooth(4, 1, _seg(ax, y, 19.5, 66, 30, 48));
    t += 0.05 * _g(ax - 44, y - 99, 13, 7) - 0.09 * _g(ax - 54, y - 72, 13, 14);
    t -= 0.05 * _g(ax - 66, y - 140, 10, 20); // temples
    t += 0.04 * _g(x + 5, y - 156, 28, 14);
    t -= 0.16 * _g(x, y - 34, 12, 3.2); // under the lower lip
    t += 0.05 * _g(x, y - 16, 10, 7);
    t -= 0.07 * _g(ax - 27, y - 44.5, 3, 3); // the mouth's corners
  }
  t -= 0.12 * _g(a - 100, y - 96, 8, 28); // behind the ear
  if (y < 50) {
    // The jaw's shadow on the neck: deep under the chin, fading down the
    // throat.
    final jaw = _tab(const [
      0, -3, 20, -1, 35, 4, 50, 12, 62, 21, 75, 30, 90, 35, 180, 35, //
    ], a);
    t -=
        0.36 *
        smooth(jaw + 10, jaw - 4, y) *
        smooth(jaw - 62, jaw - 10, y) *
        front;
    // The pit of the neck and the hollows over the collarbones.
    t -= 0.08 * _g(a, y + 80, 12, 8) + 0.05 * _g(a - 52, y + 67, 17, 9);
    // The collarbones: lit along their tops, shaded under them.
    final bone = _seg(a, y, 12, -86, 85, -90);
    t += 0.05 * smooth(5, 1, bone) - 0.05 * _g(a - 45, y + 97, 34, 5);
  }
  t += 0.05 * brush;
  final tone = _patch(t.clamp(0.02, 0.98), 9, y < 4 ? 0.5 : 0.36);
  var c = _ramp(RSkin.skin, tone);

  // ---- warm and cool: the blood in the cheeks, nose, ears and lids; the
  // greyer jaw, temples and eye hollows ----
  final blotch = _noise(fx / 13 + 7, fy / 13) - 0.5;
  if (a < 110 && y > 0) {
    final warm =
        (fem ? 0.2 : 0.13) * _g(ax - 41, y - 85, 19, 13) +
        0.2 * _g(x, y - 73, 13, 9) +
        0.12 * _g(x, y - 14, 14, 9) +
        0.12 * _g(ax - 32, y - 110, 17, 9) +
        0.2 * _g(a - 92, y - 96, 12, 30);
    c = _mix(c, RSkin.red, warm * (1 + 0.8 * blotch));
    final cool =
        (fem ? 0.07 : 0.16) * _g(ax - 31, y - 104.5, 13, 4) +
        0.1 * _g(ax - 64, y - 138, 12, 22);
    c = _mix(c, RSkin.cool, cool);
    // The brow's skin is a little yellower.
    c = _mix(c, _c(214, 178, 132), 0.1 * _g(x, y - 158, 40, 18) * front);
  }
  c = _mix(c, RSkin.red, 0.06 * blotch.abs() * 2);
  // Marks: a few single darker dabs.
  if (_hash(fx.floor() * 3 + 1, fy.floor() * 5 + 2) < 0.006) {
    c = _mix(c, RSkin.skin[2], 0.16);
  }

  if (a < 100 && y > 20) {
    // ---- where the beard grows: always a little greyer than the rest
    // of the face; with [stubble], its dots ----
    final edge = _beardLine(a);
    final grows =
        smooth(edge + 5, edge - 5, y + 6 * blotch) *
        smooth(96, 84, a) *
        (1 - _g(x, y - 44.5, 24, 6));
    if (!fem) c = _mix(c, RSkin.cool, 0.07 * grows);
    if (stubble > 0 && !fem) {
      final dot = _hash((fx * 1.5).floor() * 7 + 3, (fy * 1.5).floor() * 3 + 1);
      c = _mix(
        c,
        _c(62, 50, 46),
        grows * stubble * (0.2 + (dot < 0.4 ? 0.3 : 0)),
      );
    }
    c = _lips(c, x, y, fem);
    c = _eye(c, x, y, fem);
    c = _brow(c, ax, y, fx, fy, fem);
  } else if (y <= 20 && y > -40 && stubble > 0 && a < 80 && !fem) {
    final grows = smooth(-36, -6, y + 8 * blotch) * smooth(80, 60, a);
    final dot = _hash((fx * 1.5).floor() * 7 + 3, (fy * 1.5).floor() * 3 + 1);
    c = _mix(
      c,
      _c(62, 50, 46),
      grows * stubble * (0.2 + (dot < 0.4 ? 0.3 : 0)),
    );
  }

  // ---- the close crop: short dark hair, lit like the skull under it,
  // its edge thinning into the skin ----
  if (y > 36) {
    final line = cropLine(deg);
    final edge =
        y - line + 5 * (_noise(deg * 0.35, y * 0.2) - 0.5) + 3.5 * brush;
    final cover = smooth(-3.5, 5, edge);
    if (cover > 0) {
      final grain = _hash(
        (fx * 1.3).floor() * 5 + 1,
        (fy * 0.7).floor() * 9 + 4,
      );
      final lit = (t - 0.35) / 0.45;
      final ht = 0.16 + 0.5 * lit + 0.16 * (grain - 0.5) + 0.1 * brush;
      final h = _ramp(RSkin.hair, _patch(ht.clamp(0.02, 0.98), 6, 0.4));
      // (Thin at its edge: the skin shows between the hairs.)
      c = _mix(c, h, cover < 0.55 ? cover * (grain < 0.6 ? 1.2 : 0.5) : cover);
    }
  }
  return c;
}

Rgb _lips(Rgb c, double x, double y, [bool fem = false]) {
  final ax = x.abs();
  if (ax > 30 || y > 56 || y < 32) return c;
  // The line between the lips: a little down at the middle, the corners
  // level; the upper lip's bow above it; the lower lip's curve below.
  final line =
      RBase.mouth -
      0.5 * math.exp(-ax * ax / 16) +
      0.4 * smooth(6, 14, ax) -
      0.3 * smooth(17, 25, ax);
  // (Hers: fuller, both of them.)
  final bow = fem ? 51.6 : 50.4;
  final top = ax < 5
      ? bow - 0.9 + 0.9 * ax / 5
      : line + (bow - line) * math.pow(math.max(0, 1 - (ax - 5) / 20), 0.8);
  final low =
      line -
      (fem ? 9.8 : 8.2) * math.pow(math.max(0, 1 - math.pow(ax / 23, 2)), 0.75);
  final ends = smooth(25.5, 22.5, ax);
  final upper =
      smooth(top + 0.5, top - 0.6, y) * smooth(line - 0.4, line + 0.3, y);
  final lower =
      smooth(low - 0.6, low + 0.7, y) * smooth(line + 0.3, line - 0.4, y);
  // The upper lip, turned from the light; the lower, catching it.
  c = _mix(c, fem ? _c(150, 70, 72) : _c(122, 72, 66), 0.85 * upper * ends);
  var lo = fem
      ? _mix(_c(190, 98, 100), _c(226, 150, 146), _g(x + 2, y - 40, 8, 2.2))
      : _mix(_c(168, 100, 94), _c(204, 142, 132), _g(x + 2, y - 41, 8, 1.9));
  lo = _mix(lo, fem ? _c(140, 66, 68) : _c(118, 70, 64), smooth(13, 23, ax));
  c = _mix(c, lo, 0.85 * lower * smooth(23.5, 20.5, ax));
  final dark = smooth(0.95, 0.25, (y - line).abs()) * smooth(26.5, 23, ax);
  return _mix(c, _c(48, 26, 25), 0.9 * dark);
}

Rgb _eye(Rgb c, double x, double y, [bool fem = false]) {
  const ex = RBase.eyeX, ey = RBase.eyeY;
  final side = x < 0 ? -1.0 : 1.0;
  final t = (x.abs() - ex) / 14.5;
  if (t.abs() > 1.5 || (y - ey).abs() > 14) return c;
  // (The outer corner a little higher than the inner.)
  final yy = y - ey - 0.9 * t;
  final open = math.max(0.0, 1 - t * t);
  // (Hers: a little more open, the lashes heavier.)
  final up = (fem ? 6.4 : 5.6) * math.pow(open, 0.6) * (1 - 0.08 * t);
  final lo = (fem ? -4.2 : -3.9) * math.pow(open, 0.85) * (1 + 0.1 * t);
  final ends = smooth(1.12, 0.98, t.abs());
  // The lid's fold, dark; the lid between it and the lashes, lit.
  // (Heavy lids: the fold sits low, and comes down to the lashes at the
  // outer corner.)
  final fold = up + (fem ? 3.4 : 2.9) - 1.5 * smooth(0.1, 1.0, t);
  c = _mix(
    c,
    RSkin.skin[fem ? 2 : 1],
    (fem ? 0.5 : 0.62) *
        smooth(1.1, 0.2, (yy - fold).abs()) *
        smooth(1.3, 1.05, t.abs()),
  );
  if (yy > up + 0.7 && yy < fold - 0.7) {
    c = _mix(c, RSkin.skin[5], 0.3 * ends);
  }
  // The lower lid's rim.
  c = _mix(
    c,
    _c(170, 112, 100),
    0.5 * smooth(1.5, 0.3, (yy - lo + 0.9).abs()) * ends,
  );
  if (t.abs() < 1 && yy < up && yy > lo) {
    // The white, never white: shaded by the lid above and at its corners.
    var e = _c(212, 204, 194);
    if (t < -0.82) e = _c(176, 108, 98);
    // The iris and pupil, looking straight out (the same in both eyes).
    final ix = x - side * ex, iy = y - ey - 0.3;
    final rr = math.sqrt(ix * ix + iy * iy);
    if (rr < 6.1) {
      e = _mix(_c(104, 66, 36), _c(64, 41, 26), smooth(-3, 3, iy));
      e = _mix(e, _c(58, 37, 24), smooth(4.2, 2.4, rr) * 0.6);
      e = _mix(e, _c(38, 25, 20), smooth(4.9, 5.7, rr));
      e = _mix(e, _c(14, 10, 10), smooth(2.9, 2.3, rr));
    }
    // (The lid's shadow across the top of the eye.)
    e = _mul(e, 1 - 0.5 * smooth(3.0, 0.2, up - yy));
    e = _mul(e, 1 - 0.3 * smooth(0.55, 1.0, t.abs()));
    // (The window's light in each eye, the same side in both.)
    final hx = ix + 1.9, hy = iy - 1.9;
    e = _mix(
      e,
      _c(240, 238, 230),
      smooth(1.25, 0.75, math.sqrt(hx * hx + hy * hy)),
    );
    c = e;
  }
  // The upper lid's dark edge and lashes, heavier toward the outside;
  // the lower's, faint.
  c = _mix(
    c,
    _c(30, 20, 18),
    smooth(
          (fem ? 1.5 : 1.15) + (fem ? 0.6 : 0.35) * t,
          0.4,
          (yy - up - 0.3).abs(),
        ) *
        ends,
  );
  if (fem) {
    // (Her lashes sweep out past the outer corner.)
    final wing = _seg(t, yy, 0.86, 1.4, 1.3, 3.6);
    c = _mix(c, _c(30, 20, 18), 0.85 * smooth(0.75, 0.25, wing));
  }
  c = _mix(
    c,
    _c(70, 44, 40),
    0.55 * smooth(0.7, 0.2, (yy - lo).abs()) * smooth(-0.6, 0.2, t) * ends,
  );
  return c;
}

Rgb _brow(
  Rgb c,
  double ax,
  double y,
  double fx,
  double fy, [
  bool fem = false,
]) {
  if (ax < 5 || ax > 64 || y < 114 || y > 138) return c;
  if (fem) {
    // Hers: slimmer, set a little higher, arched, tapering to a point.
    final mid = _tab(const [
      10, 124.2, 18, 126.2, 30, 128.6, 40, 129.6, 50, 128.6, 58, 126.2, //
    ], ax);
    final half = _tab(const [10, 1.6, 16, 2.6, 30, 2.4, 44, 1.6, 58, 0.5], ax);
    final hairs =
        _noise((ax * 0.8 - y * 1.6) * 1.1, (ax + y * 0.4) * 0.25) - 0.5;
    final d = (y - mid).abs() + 1.0 * hairs;
    final cover =
        smooth(half + 0.5, half - 0.9, d) *
        smooth(9, 12.5, ax) *
        smooth(60, 54, ax);
    return _mix(c, _mix(RSkin.brow, RSkin.hair[2], 0.6 + hairs), 0.88 * cover);
  }
  // Heavy, dark and fairly straight; thick near the nose, tapering out;
  // its hairs slant up and out.
  final mid = _tab(const [
    8, 121.8, 14, 122.8, 26, 124.6, 38, 125.6, 48, 125.2, 58, 123.4, //
  ], ax);
  final half = _tab(const [8, 3.0, 14, 5.2, 30, 5.0, 44, 3.7, 58, 1.2], ax);
  final hairs = _noise((ax * 0.8 - y * 1.6) * 1.1, (ax + y * 0.4) * 0.25) - 0.5;
  final d = (y - mid).abs() + 2.2 * hairs;
  final cover =
      smooth(half + 0.4, half - 1.5, d) *
      smooth(7, 10.5, ax) *
      smooth(61, 55, ax);
  return _mix(c, _mix(RSkin.brow, RSkin.hair[2], 0.5 + hairs), 0.93 * cover);
}

// The ears' pictures, under the base's: the ear seen from beside the
// head, and its plain back.
Rgb _ears(double fx, double fy) {
  final u = fx / 512, v = fy / 512;
  final brush = _noise(fx / 5.5, fy / 5.5) - 0.5;
  final e = baseEarRect;
  if (u > e.$1 + e.$3 + 4 / 512) {
    // The ear's back, and spare skin.
    final b = baseEarBackRect;
    final p = ((u - b.$1) / b.$3).clamp(0.0, 1.0);
    return _mix(
      _ramp(RSkin.skin, 0.34 + 0.14 * p + 0.03 * brush),
      RSkin.red,
      0.18,
    );
  }
  // p: from the ear's front edge (0) to its back (1); q: top to bottom.
  final p = ((u - e.$1) / e.$3 - 0.04) / 0.92;
  final q = ((v - e.$2) / e.$4 - 0.03) / 0.94;
  final dx = (p - 0.5) / 0.5, dy = (q - 0.45) / 0.55;
  final rr = math.sqrt(dx * dx + dy * dy);
  var t = 0.5;
  // The rim, lit along the top and back; the groove inside it; the
  // inner ridge; the bowl and the ear hole; the flap in front of it;
  // the lobe.
  t += 0.16 * smooth(0.7, 0.86, rr) * smooth(0.12, 0.3, p + (0.5 - q) * 0.3);
  t -=
      0.22 *
      _g(rr - 0.64, 0, 0.09, 1) *
      smooth(0.2, 0.36, p) *
      smooth(0.8, 0.6, q);
  t += 0.07 * _g(rr - 0.44, 0, 0.08, 1) * smooth(0.3, 0.45, p);
  t -= 0.12 * _g(p - 0.46, q - 0.2, 0.13, 0.07);
  t -= 0.36 * _g(p - 0.36, q - 0.52, 0.17, 0.15);
  t -= 0.22 * _g(p - 0.22, q - 0.52, 0.08, 0.07);
  t += 0.1 * _g(p - 0.09, q - 0.5, 0.07, 0.1);
  t += 0.05 * smooth(0.76, 0.9, q);
  t += 0.03 * brush;
  return _mix(
    _ramp(RSkin.skin, _patch(t.clamp(0.02, 0.98), 9, 0.36)),
    RSkin.red,
    0.2 + 0.08 * smooth(0.7, 0.95, q),
  );
}
