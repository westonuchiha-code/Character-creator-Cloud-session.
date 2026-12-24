// The realistic head's pictures, painted in code the way the early 2000s
// painted a face onto a small texture by hand: a few flat tones an area,
// set down in patches and dabs with painted edges between them; the
// light and shade painted in (strong, from above and a little to one
// side), not left to the engine; hair and beard as painted strokes.
//
// Every texel is worked out from where it lies on the head (mm), so the
// features land where the mesh has them.
import 'dart:math' as math;
import 'dart:typed_data';

import 'head_shape.dart';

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
  return math.sqrt(
    math.pow(px - ax - dx * t, 2) + math.pow(py - ay - dy * t, 2),
  );
}

/// The paints of this face (the owner's, from the photos: fair warm skin,
/// brown hair and brows, brown eyes, a brown beard going grey). Each
/// area has its own few tones, dark to light.
abstract final class RFace {
  static final skin = [
    _c(58, 34, 30),
    _c(94, 58, 46),
    _c(132, 86, 64),
    _c(166, 114, 84),
    _c(196, 144, 108),
    _c(218, 172, 132),
    _c(236, 198, 160),
  ];
  static final red = _c(184, 92, 78);
  static final cool = _c(112, 100, 94);
  static final hair = [
    _c(24, 16, 13),
    _c(42, 29, 21),
    _c(62, 43, 30),
    _c(84, 60, 41),
    _c(110, 80, 54),
  ];
  static final beard = [
    _c(38, 26, 18),
    _c(62, 42, 28),
    _c(90, 62, 41),
    _c(118, 84, 55),
    _c(146, 108, 73),
  ];
  static final grey = [_c(150, 134, 114), _c(182, 170, 152)];
  static final brow = _c(34, 24, 20);
  static final lip = [_c(104, 52, 50), _c(150, 84, 78), _c(186, 118, 106)];
  static final cloth = [
    _c(10, 10, 12),
    _c(20, 20, 23),
    _c(31, 31, 35),
    _c(46, 46, 51),
  ];
}

/// The painter's hand: a little unevenness at every tone's edge, in dabs
/// a few texels across ([px], [py]: the texel), so edges are broken and
/// painted, never a smooth blend.
double _dab(int px, int py, [int seed = 0]) =>
    0.6 * (_noise(px / 2.6 + seed * 9.1, py / 2.6) - 0.5) +
    0.12 * (_hash(px + seed * 131, py) - 0.5);

Rgb _tone(List<Rgb> paints, double t, double dab) =>
    paints[(t * paints.length + dab).floor().clamp(0, paints.length - 1)];

/// Painted strokes: side by side over [across], each [wide] mm and a
/// few cm long along [along], each one flat tone. Returns the stroke's
/// tone (0..1) and whether it is one of the rare ones ([rare] of them).
(double, bool) _strokes(
  double across,
  double along, {
  double wide = 3.6,
  double long = 20,
  int seed = 0,
  double rare = 0,
}) {
  final wander = 5 * (_noise(across * 0.05 + seed, along * 0.03) - 0.5);
  final l = (across + wander) / wide;
  final id = l.floor();
  final len = long * (0.6 + 0.8 * _hash(id, seed * 7 + 1));
  final part = ((along + len * _hash(id, seed * 7 + 2)) / len).floor();
  final t = _hash(id * 31 + part * 17, seed * 7 + 3);
  final r = _hash(id * 13 + part * 29, seed * 7 + 4) < rare;
  return (t, r && (l - id) < 0.55);
}

// The light the pictures are painted in (the same the meshes' corners
// are lit by): from above, in front, a little to the figure's right.
const _lx = -0.3, _ly = 0.5, _lz = 0.82;

/// How much of that light falls on the skin at ([deg], [y]).
double _lightOn(double deg, double y) {
  P3 p(double d, double h) => headPoint(d, h, hair: false, detail: true);
  final a = p(deg - 1.2, y), b = p(deg + 1.2, y);
  final c = p(deg, y - 1.4), d = p(deg, y + 1.4);
  final ux = b.$1 - a.$1, uy = b.$2 - a.$2, uz = b.$3 - a.$3;
  final vx = d.$1 - c.$1, vy = d.$2 - c.$2, vz = d.$3 - c.$3;
  var nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
  final m = p(deg, y);
  if (nx * m.$1 + nz * m.$3 < 0) {
    nx = -nx;
    ny = -ny;
    nz = -nz;
  }
  final l = math.sqrt(nx * nx + ny * ny + nz * nz);
  if (l < 1e-9) return 0;
  return (nx * _lx + ny * _ly + nz * _lz) / l / 1.0075;
}

void _put(Uint8List out, int o, Rgb c, [double alpha = 1]) {
  out[o] = (c.$1.clamp(0.0, 1.0) * 255).round();
  out[o + 1] = (c.$2.clamp(0.0, 1.0) * 255).round();
  out[o + 2] = (c.$3.clamp(0.0, 1.0) * 255).round();
  out[o + 3] = (alpha * 255).round();
}

/// The head's picture: [size] texels square, RGBA.
Uint8List paintHead({int size = 256}) {
  final out = Uint8List(size * size * 4);
  for (var py = 0; py < size; py++) {
    for (var px = 0; px < size; px++) {
      final u = (px + 0.5) / size, v = (py + 0.5) / size;
      final c = v > 212 / 256 ? _ear(u, v, px, py) : _head(u, v, px, py);
      _put(out, (py * size + px) * 4, c);
    }
  }
  return out;
}

Rgb _head(double u, double v, int px, int py) {
  final deg = headDegOf(u), y = headYOf(v);
  final p = headPoint(deg, y, hair: false);
  final x = p.$1, ax = x.abs(), a = deg.abs();
  final front = smooth(100, 80, a);
  final dab = _dab(px, py);

  // ---- the light on the skin's forms, then the shadows a painter adds
  // where forms meet ----
  var t = 0.2 + 0.56 * smooth(-0.3, 0.92, _lightOn(deg, y));
  if (a < 96) {
    t -= 0.2 * _g(ax - 31, y - 115, 19, 6.5); // under the brow
    t -= 0.2 * _g(ax - 17, y - 111, 7, 9); // beside the nose's root
    t -= 0.1 * _g(ax - 31, y - 100.5, 13, 3); // under the eye
    t -= 0.12 * _g(ax - 11, y - 88, 4, 16); // the nose's side
    t += 0.1 * _g(x + 1, y - 95, 3, 20) + 0.14 * _g(x + 1.5, y - 73, 4, 3.4);
    t -= 0.45 * _g(ax - 7.6, y - 63.8, 4.3, 2.2); // nostrils
    t -= 0.16 * _g(x, y - 59.5, 15, 3) + 0.08 * _g(ax - 18.5, y - 66, 2.4, 6);
    t += 0.1 * _g(ax - 44, y - 96, 14, 6) - 0.14 * _g(ax - 52, y - 72, 13, 11);
    t -= 0.12 * smooth(5, 1, _seg(ax, y, 17, 67, 30, 46));
    t -= 0.1 * _g(ax - 66, y - 136, 11, 22); // temples
    t += 0.06 * _g(x + 8, y - 152, 30, 16);
    t -= 0.2 * _g(x, y - 28.5, 13, 3.4); // under the lower lip
  }
  t -= 0.3 * _g(a - 96, y - 92, 9, 26); // behind the ear
  if (y < 30) {
    // The neck, in the jaw's and the beard's shadow.
    t -= 0.42 * smooth(26, -6, y) * (0.5 + 0.5 * front);
    t -= 0.1 * _g(a - 50, y + 50, 14, 50);
    if (y < 6) t = math.min(t, 0.2 + 0.2 * smooth(50, 100, a));
  }
  // (The hair's shadow on the brow and temples under it.)
  final hairAt = hairEdgeAt(deg);
  if (y > 60) t -= 0.2 * smooth(hairAt - 11, hairAt - 1, y);

  var c = _tone(RFace.skin, t.clamp(0.0, 0.999), dab);

  // ---- warm and cool: the blood in the cheeks, nose and ears; the
  // greyer jaw and eye hollows ----
  final warm =
      (0.9 * _g(ax - 42, y - 84, 19, 13) +
          1.0 * _g(x, y - 75, 12, 10) +
          0.5 * _g(a - 90, y - 95, 14, 30)) *
      (a < 110 ? 1 : 0);
  if (warm + 0.5 * dab > 0.45) {
    c = _mix(c, RFace.red, warm + 0.5 * dab > 0.8 ? 0.3 : 0.16);
  }
  final edge = beardTop(deg);
  final cool =
      0.9 * smooth(edge + 16, edge + 2, y) * smooth(-30, 0, y) +
      0.7 * _g(ax - 30, y - 103, 14, 5);
  if (a < 96 && cool + 0.6 * dab > 0.5) c = _mix(c, RFace.cool, 0.2);
  // Pores and marks: single darker dabs.
  if (_hash(px * 3 + 1, py * 5 + 2) < 0.014) c = _mix(c, RFace.skin[1], 0.22);

  if (a < 95) {
    // The mouth (under the moustache).
    c = _lips(c, x, y, dab);
    c = _eye(c, x, y, px, py);
    c = _brow(c, ax, y, px, py);
  }

  // ---- the beard's roots: stubble thinning up the cheek, solid under
  // the beard itself ----
  if (a < 96 && y > -30) {
    final up = y - edge;
    final thin = smooth(11, -1, up) * smooth(96, 86, a);
    final whisk =
        smooth(60, 70, a) *
        smooth(92, 86, a) *
        smooth(100, 112, y) *
        smooth(-2, 6, hairAt + 6 - y);
    final amt = math.max(thin * thin, whisk);
    if (up < 0 || _hash(px * 7 + 3, py * 3 + 1) < amt * 0.85) {
      final (st, _) = _strokes(deg * 1.3, 120 - y, seed: 5);
      final b = _tone(RFace.beard, 0.2 + 0.4 * st + 0.2 * t, dab * 0.6);
      c = up < 0 || amt > 0.6 ? b : _mix(c, b, 0.6);
    }
  }

  // ---- the scalp under the hair: dark, with a painted edge ----
  final line = hairlineAt(deg) + 4 * (_noise(deg * 0.3, 9) - 0.5) + 5 * dab;
  if (y > 20 && y > line) {
    final (st, _) = _strokes(deg * 1.25, y, seed: 21);
    c = _tone(RFace.hair, 0.12 + 0.3 * st, dab * 0.5);
  }
  return c;
}

Rgb _lips(Rgb c, double x, double y, double dab) {
  final ax = x.abs();
  final w = smooth(25, 21, ax);
  // The upper lip, in shade; the lower, catching the light.
  final up =
      41.3 +
      4.6 * math.pow(math.max(0.0, 1 - ax / 24), 0.6) -
      1.2 * _g(x, 0, 3, 1);
  final lo =
      40.6 - 8.2 * math.pow(math.max(0.0, 1 - math.pow(ax / 22, 2)), 0.7);
  if (w > 0.5 && y < up && y > 41.3) c = RFace.lip[0];
  if (ax < 22 && y <= 40.6 && y > lo) {
    c = RFace.lip[_g(x + 3, y - 36.5, 7, 1.6) + dab * 0.4 > 0.55 ? 2 : 1];
  }
  if (ax < 25 && (y - 41 + 0.7 * smooth(14, 25, ax)).abs() < 0.75) {
    c = _c(44, 22, 22);
  }
  return c;
}

Rgb _eye(Rgb c, double x, double y, int px, int py) {
  const ex = RHead.eyeX, ey = RHead.eyeY;
  final side = x < 0 ? -1.0 : 1.0;
  final dx = x.abs() - ex, t = dx / 14.5;
  if (t.abs() > 1.3) return c;
  final dy = y - ey - 0.9 * t;
  final open = math.max(0.0, 1 - t * t);
  final up = 4.9 * math.pow(open, 0.68) * (1 - 0.1 * t);
  final lo = -3.9 * math.pow(open, 0.9) * (1 + 0.14 * t);
  final inEnds = t.abs() < 1.02;
  // The heavy lid: its roll lit, the fold above it dark.
  if (inEnds && (dy - up - 1.8).abs() < 0.9) c = _mix(c, RFace.skin[4], 0.7);
  if (t.abs() < 1.15 && (dy - up - 3.5).abs() < 0.8) c = RFace.skin[1];
  // The lower lid's rim.
  if (inEnds && (dy - lo + 0.8).abs() < 0.7) c = _mix(c, _c(132, 80, 74), 0.75);
  if (t.abs() < 1 && dy < up && dy > lo) {
    // The white, never white: shaded by the lid above and at its corners.
    var e = up - dy < 1.9 || t.abs() > 0.82
        ? _c(132, 122, 116)
        : _c(196, 188, 178);
    if (t < -0.8) e = _c(160, 96, 90);
    // The iris and pupil, looking straight out.
    final ix = x - side * ex, iy = y - ey - 0.2;
    final rr = math.sqrt(ix * ix + iy * iy);
    if (rr < 5.7) {
      e = rr > 4.4
          ? _c(34, 22, 17)
          : (iy < -0.4 ? _c(110, 70, 38) : _c(72, 45, 27));
    }
    if (rr < 2.3) e = _c(12, 9, 10);
    // (The window's light in each eye, the same side in both.)
    final hx = ix + 1.9, hy = iy - 1.9;
    if (hx * hx + hy * hy < 0.9) e = _c(236, 234, 226);
    c = e;
  }
  // The upper lid's dark edge and lashes, heavier toward the outside.
  if (inEnds && (dy - up - 0.5).abs() < 1.0 + 0.4 * t) c = _c(26, 18, 17);
  return c;
}

Rgb _brow(Rgb c, double ax, double y, int px, int py) {
  // Heavy, dark and fairly straight; thick at the nose, tapering out;
  // painted as short strokes slanting up and out.
  final mid = 119.6 + 3.2 * smooth(8, 38, ax) - 3.0 * smooth(38, 60, ax);
  final f = ((ax - 8) / 48).clamp(0.0, 1.0);
  final half = 4.3 - 2.2 * f;
  final (st, _) = _strokes(
    ax * 0.6 - y * 1.3,
    ax,
    wide: 1.8,
    long: 7,
    seed: 31,
  );
  final d = (y - mid).abs() + 1.4 * (st - 0.5);
  if (ax > 8.5 && ax < 58 && d < half) {
    return d > half - 1.1 || st > 0.8
        ? _mix(RFace.brow, RFace.skin[2], 0.35)
        : RFace.brow;
  }
  return c;
}

// The ears' picture, in the head's picture's lower corner.
Rgb _ear(double u, double v, int px, int py) {
  final e = earRect;
  final p = ((u - e.$1) / e.$3).clamp(0.0, 1.0),
      q = ((v - e.$2) / e.$4).clamp(0.0, 1.0);
  if (u > e.$1 + e.$3 + 2 / 256) return RFace.hair[1];
  final r = math.sqrt(
    math.pow((p - 0.5) / 0.5, 2) + math.pow((q - 0.46) / 0.54, 2),
  );
  var t = 0.4 + 0.2 * smooth(0.6, 0.95, r) * smooth(0.0, 0.3, p);
  t -= 0.24 * smooth(0.2, 0.0, (r - 0.58).abs()) * smooth(0.15, 0.4, p);
  t -= 0.42 * _g(p - 0.36, q - 0.5, 0.2, 0.24);
  t += 0.1 * _g(p - 0.56, q - 0.42, 0.09, 0.22);
  return _mix(_tone(RFace.skin, t, _dab(px, py)), RFace.red, 0.2);
}

/// The beard's picture (RGBA). [width], [length]: mm of beard across and
/// down the whole picture; [mouthV]: where the mouth's line is; [lockU]:
/// where its locks' backs are across it.
Uint8List paintBeard({
  required double width,
  required double length,
  required double mouthV,
  List<double> lockU = const [],
  int wide = 256,
  int tall = 128,
}) {
  final out = Uint8List(wide * tall * 4);
  double ridge(double u) {
    // 1 on a lock's back, 0 in the gap between two.
    for (var k = 1; k < lockU.length; k++) {
      if (u <= lockU[k]) {
        final f = (u - lockU[k - 1]) / (lockU[k] - lockU[k - 1]);
        return (2 * f - 1).abs();
      }
    }
    return 1;
  }

  for (var py = 0; py < tall; py++) {
    for (var px = 0; px < wide; px++) {
      final u = (px + 0.5) / wide, v = (py + 0.5) / tall;
      final x = (u - 0.5) * width, ax = x.abs();
      final d = (v - 0.03) * length, dm = (v - mouthV) * length;
      final low = ((v - 0.03) / 0.94).clamp(0.0, 1.0);
      final side = (ax / (width * 0.47)).clamp(0.0, 1.0);
      final dab = _dab(px, py, 2);
      // The moustache sweeps out and down from under the nose into the
      // beard; below it the strokes hang, fanning a little.
      final mous = dm - 0.012 * ax * ax < 4 && ax < 34;
      final (st, grey) = mous
          ? _strokes(
              (ax - 0.75 * d) * 0.9,
              d + ax,
              wide: 3.2,
              long: 16,
              seed: 8,
              rare: 0.05,
            )
          : _strokes(
              x / (1 + 0.004 * d),
              d,
              wide: 3.2,
              long: 34,
              seed: 3,
              rare: 0.04 + 0.1 * low * (1 - 0.5 * side),
            );
      // The light on the mass (the same light as the face): the
      // moustache and the chin's front lit, its own shadows under the
      // nose, under the moustache's edge, under the lip, and where it
      // turns under and away at the sides.
      var t =
          0.56 +
          0.2 * (st - 0.5) +
          0.2 * (ridge(u) - 0.5) * smooth(0.25, 0.6, low);
      t += 0.14 * _g(x + 4, dm + 8, 24, 5) + 0.16 * _g(x + 6, dm - 34, 34, 20);
      t -= 0.22 * _g(x, dm + 17, 11, 4);
      t -= 0.22 * _g(ax - 10, dm - 5 - 0.012 * ax * ax, 16, 4);
      t -= 0.2 * _g(x, dm - 11, 10, 5);
      t -= 0.26 * smooth(0.72, 1.0, low) + 0.22 * smooth(0.55, 1.0, side);
      t -= 0.1 * smooth(0.0, 0.5, x / (width * 0.47));
      var c = _tone(RFace.beard, t.clamp(0.0, 0.999), dab * 0.6);
      // The grey coming in: single pale strokes.
      if (grey && t > 0.3) c = RFace.grey[t + dab * 0.3 > 0.66 ? 1 : 0];
      // The mouth: closed, mostly hidden; the lower lip.
      if (ax < 11 && (dm - 0.5).abs() < 0.9) c = _c(44, 22, 22);
      if (ax < 9.5 - 0.5 * (dm - 3.2).abs() && dm > 1.4 && dm < 5.4) {
        c = RFace.lip[dm < 3.6 && ax < 5 ? 2 : 1];
      }
      _put(out, (py * wide + px) * 4, c);
    }
  }
  return out;
}

/// The hair's picture (RGBA, all of it solid): its cap over the skull in
/// the upper part (crown at the top, its front edge at the bottom), its
/// length below. The locks' backs are lighter, the gaps between them
/// dark, as the mesh has them.
Uint8List paintHair({int wide = 256, int tall = 128}) {
  final out = Uint8List(wide * tall * 4);
  for (var py = 0; py < tall; py++) {
    for (var px = 0; px < wide; px++) {
      final u = (px + 0.5) / wide, v = (py + 0.5) / tall;
      final dab = _dab(px, py, 4);
      double t;
      if (v < (hairCapV + hairLongV) / 2) {
        final deg = headDegOf(u), a = deg.abs();
        final s = ((1 - v / hairCapV) / 0.97).clamp(0.0, 1.0);
        final mm = s * (229 - hairEdgeAt(deg));
        final (st, _) = _strokes(deg * 1.2, mm, wide: 2.8, long: 48, seed: 21);
        final l = hairLockAt(deg);
        final back = (2 * (l - l.floor()) - 1).abs();
        t =
            0.42 +
            0.26 * (st - 0.5) +
            0.24 * (back - 0.5) * smooth(0.85, 0.3, s);
        // The sheen where the crown turns to the light; dark in the
        // parting and under the edge.
        t += 0.2 * _g(0, s - 0.62, 1, 0.13) * smooth(170, 60, a);
        t -= 0.3 * smooth(3.4, 1.0, a) * smooth(0.1, 0.4, s);
        t -= 0.2 * smooth(0.06, 0, s) + 0.1 * smooth(70, 170, a);
        if (v > hairCapV) t = 0.05;
      } else {
        final q = ((v - hairLongV) / (1 - hairLongV)).clamp(0.0, 1.0);
        final (st, _) = _strokes(
          u * 230 + 3 * math.sin(q * 9),
          q * 200,
          wide: 3.0,
          long: 50,
          seed: 27,
        );
        final l = (u - 0.03) / 0.94 * 5;
        final back = 1 - (2 * (l - l.floor()) - 1).abs();
        // (Its ends are lighter and warmer, as hair worn long goes.)
        t =
            0.3 +
            0.26 * (st - 0.5) +
            0.2 * (back - 0.5) +
            0.2 * smooth(0.4, 1, q);
      }
      _put(
        out,
        (py * wide + px) * 4,
        _tone(RFace.hair, t.clamp(0.0, 0.999), dab * 0.5),
      );
    }
  }
  return out;
}

/// The cloth's picture (RGBA): the hood above, the collar and shoulders
/// below; a dark ribbed knit, its folds and seams painted.
Uint8List paintCloth({int size = 128}) {
  final out = Uint8List(size * size * 4);
  for (var py = 0; py < size; py++) {
    for (var px = 0; px < size; px++) {
      final u = (px + 0.5) / size, v = (py + 0.5) / size;
      final dab = _dab(px, py, 6);
      // Ribs, and folds as long soft strokes across them.
      var t = 0.5 + (px % 3 == 0 ? -0.07 : 0.03);
      final hood = v < (clothHoodV + clothCollarV) / 2;
      final fold = _noise(u * 9 + (hood ? 0 : 20), v * (hood ? 5 : 14));
      t += 0.5 * (fold - 0.5);
      if (hood) {
        // Its hem round the face, and the seam over the top.
        if (v > clothHoodV - 0.07) t += (v > clothHoodV - 0.02) ? -0.3 : 0.08;
        if ((u - 0.5).abs() < 0.012) t -= 0.25;
      } else {
        // The zip down the front (the picture's two ends), the neck's hem.
        if (u < 0.035 || u > 0.965) t = px % 2 == 0 ? 0.9 : 0.3;
        if (v < clothCollarV + 0.05) t += 0.12;
      }
      _put(
        out,
        (py * size + px) * 4,
        _tone(RFace.cloth, t.clamp(0.0, 0.999), dab),
      );
    }
  }
  return out;
}
