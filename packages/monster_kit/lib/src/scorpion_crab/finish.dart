/// The scorpion / crab's finishes: what it is made of instead of shell
/// (painted china, china mended with gold, rusted tin, flaking gold leaf,
/// oil on water, black glass with hot seams, moss and mould, bone, an
/// x-ray of itself). Each is only paint: it goes over the finished page,
/// whatever is on it (patterns, element skins, rock), and leaves the shape
/// and the eyes alone.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'paint.dart';

/// The finishes there are ('none' first: no finish).
const scorpionCrabFinishes = [
  'none',
  'china',
  'chinaMended',
  'kintsugi',
  'rust',
  'rustDeep',
  'goldLeaf',
  'oilSlick',
  'molten',
  'moss',
  'bone',
  'xray',
  'negative',
];

double _hash(int x, int y, int seed) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

/// Smooth noise 0..1.
double _noise(double x, double y, int seed) {
  final xi = x.floor(), yi = y.floor();
  var fx = x - xi, fy = y - yi;
  fx = fx * fx * (3 - 2 * fx);
  fy = fy * fy * (3 - 2 * fy);
  final a = _hash(xi, yi, seed), b = _hash(xi + 1, yi, seed);
  final c = _hash(xi, yi + 1, seed), d = _hash(xi + 1, yi + 1, seed);
  return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy;
}

/// Two sizes of it together, 0..1.
double _cloud(double x, double y, int seed) =>
    0.65 * _noise(x, y, seed) + 0.35 * _noise(x * 2.3, y * 2.3, seed + 7);

/// Cells: how far (x, y) is from the nearest edge between two (in cells),
/// and which cell it is in (0..1).
(double, double) _cells(double x, double y, int seed) {
  final xi = x.floor(), yi = y.floor();
  var d1 = 9.0, d2 = 9.0, id = 0.0;
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      final cx = xi + i, cy = yi + j;
      final px = cx + 0.15 + 0.7 * _hash(cx, cy, seed);
      final py = cy + 0.15 + 0.7 * _hash(cx, cy, seed + 1);
      final d = math.sqrt((px - x) * (px - x) + (py - y) * (py - y));
      if (d < d1) {
        d2 = d1;
        d1 = d;
        id = _hash(cx, cy, seed + 2);
      } else if (d < d2) {
        d2 = d;
      }
    }
  }
  return (d2 - d1, id);
}

int _mix(int a, int b, double t) {
  t = t.clamp(0.0, 1.0);
  int c(int s) =>
      (((a >> s) & 255) * (1 - t) + ((b >> s) & 255) * t).round() << s;
  return 0xFF000000 | c(16) | c(8) | c(0);
}

double _lum(int c) =>
    (0.3 * ((c >> 16) & 255) + 0.59 * ((c >> 8) & 255) + 0.11 * (c & 255)) /
    255;

int _to15(int c) {
  int q(int v) => ((v >> 3) * 255 / 31).round();
  return 0xFF000000 |
      (q((c >> 16) & 255) << 16) |
      (q((c >> 8) & 255) << 8) |
      q(c & 255);
}

const _gold = 0xFFF2C84A, _goldDeep = 0xFF8A5A14, _goldHot = 0xFFFFF2B0;

/// Paints [finish] over [page] ([size] square, [scale] device texels a
/// texel; the crab's own page is its first corner). [accent]: the design's
/// pattern colour, which is the ink of china and the heat of hot seams.
/// [segments]: its back is a scorpion's plates (each takes the whole of the
/// back's picture). [ownOnly]: leave what is beside its own page alone
/// (crystals and geodes grown on it keep their own stone).
/// Gives back the picture of what glows ([glow], or a new one where a
/// finish lights up and there was none).
Uint32List? paintScorpionCrabFinish(
  String finish,
  Uint32List page,
  Uint32List? glow,
  int size,
  int scale, {
  required int accent,
  bool segments = false,
  bool ownOnly = false,
}) {
  if (finish == 'none' || !scorpionCrabFinishes.contains(finish)) return glow;
  final k = 1 / scale;
  // The eyes stay as they are (it is still looking at you).
  bool eye(int x, int y) {
    for (final r in const [ScTex.eye, ScTex.ball]) {
      final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
      if (x >= x0 &&
          y >= y0 &&
          x < x0 + (r.w * scale).round() &&
          y < y0 + (r.h * scale).round()) {
        return true;
      }
    }
    return false;
  }

  var lit = glow;
  final hotInk = _mix(accent, 0xFFFFFFFF, 0.55);

  int china(int c, double x, double y) {
    // Two colours only: white glaze, and the ink where it was dark.
    final l = _lum(c);
    final ink = _mix(accent, 0xFF0A1030, 0.15);
    final t = ((l - 0.22) / 0.4).clamp(0.0, 1.0);
    var col = _mix(ink, 0xFFF6F4EC, t * t * (3 - 2 * t));
    // Brushwork on the white: scrolls, and dots in their hollows.
    final wx = x + 3.2 * _noise(x / 6, y / 6, 31);
    final wy = y + 3.2 * _noise(x / 6, y / 6, 32);
    final m = math.sin(wx * 0.62) * math.sin(wy * 0.62);
    if (l > 0.3) {
      if (m.abs() < 0.13) col = _mix(col, ink, 0.85);
      if (m > 0.86) col = _mix(col, ink, 0.7);
      if (m < -0.93) col = _mix(col, ink, 0.45);
    }
    // The glaze's fine cracks.
    final (e, _) = _cells(x / 3.4, y / 3.4, 41);
    if (e < math.max(0.05, 0.16 * k)) col = _mix(col, 0xFF6A6458, 0.32);
    return col;
  }

  int mended(int c, double x, double y) {
    // Where it broke: wide seams of gold, a dark line each side.
    final (e, id) = _cells(x / 11 + 0.3, y / 11, 53);
    final w = math.max(0.06, 0.06 * k);
    if (e < w) return _mix(_gold, _goldHot, _noise(x / 1.5, y / 1.5, 54));
    if (e < w * 1.9) return _mix(c, _goldDeep, 0.75);
    // (Each shard sits a little off the next.)
    return _mix(c, id > 0.5 ? 0xFFFFFFFF : 0xFF000000, 0.07);
  }

  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      if (eye(x, y)) continue;
      final i = y * size + x;
      final c = page[i];
      // The limbs' pictures are small on it, the shell's big: the same
      // marks on both, as big on the monster.
      final tx = x * k, ty = y * k;
      final own = tx < scorpionCrabPageTexels && ty < scorpionCrabPageTexels;
      if (ownOnly && !own) continue;
      final big =
          own &&
          tx < 64 &&
          (ty < 32 || (ty < 64 && !segments) || (ty >= 80 && tx < 32));
      final limb = own && !big && !(tx < 64 && ty < 64);
      final wide = !own || (own && !big && !limb) ? 1.6 : (big ? 1.0 : 2.6);
      // (A limb's picture is long and goes round something thin: marks
      // that would ring it are turned to run along it.)
      final fx = (x + 0.5) * k / wide / (limb ? 1.6 : 1);
      final fy = (y + 0.5) * k / wide * (limb ? 2.2 : 1);
      final l = _lum(c);
      int out;
      int? glowing;
      switch (finish) {
        case 'china':
          out = china(c, fx, fy);
        case 'chinaMended':
          out = mended(china(c, fx, fy), fx, fy);
        case 'kintsugi':
          final (e, _) = _cells(fx / 3.4, fy / 3.4, 41);
          out = e < math.max(0.05, 0.16 * k) ? _mix(c, 0xFF000000, 0.25) : c;
          out = mended(out, fx, fy);
        case 'rust' || 'rustDeep':
          // Paint on tin, rust come through it in blooms, pitted (deep:
          // more rust than paint).
          final n =
              _cloud(fx / 7, fy / 7, 61) +
              0.16 * _noise(fx / 1.3, fy / 1.3, 62) +
              (finish == 'rustDeep' ? 0.09 : 0);
          final speck = _hash(x ~/ scale, y ~/ scale, 63);
          if (n > 0.6) {
            out = _mix(0xFF7A3010, 0xFFE07A22, _noise(fx / 2, fy / 2, 64));
            if (speck > 0.86) out = _mix(out, 0xFF2A1208, 0.6);
            if (speck < 0.08) out = _mix(out, 0xFFF0B050, 0.5);
            out = _mix(out, 0xFF000000, 0.35 * (1 - l));
          } else if (n > 0.55) {
            out = _mix(c, 0xFF2A1208, 0.7);
          } else if (n > 0.5) {
            // Bare tin where the paint has lifted.
            out = _mix(c, 0xFFC8CCD0, 0.6);
          } else {
            out = speck > 0.95 ? _mix(c, 0xFF8A4418, 0.7) : c;
          }
        case 'goldLeaf':
          // Leaf laid in squares, each its own shade; flaked off in places
          // to what is under it.
          final sx = (fx / 6).floor(), sy = (fy / 6).floor();
          final n =
              _cloud(fx / 6, fy / 6, 71) + 0.2 * _noise(fx / 1.2, fy / 1.2, 72);
          if (n > 0.7) {
            out = _mix(c, 0xFF000000, 0.25);
          } else if (n > 0.66) {
            out = 0xFF7A1E14;
          } else {
            out = _mix(_goldDeep, _goldHot, math.pow(l, 0.8).toDouble());
            out = _mix(out, _gold, 0.45);
            out = _mix(
              out,
              _hash(sx, sy, 73) > 0.5 ? 0xFFFFFFFF : 0xFF5A3208,
              0.14 * _hash(sx, sy, 74),
            );
          }
        case 'oilSlick':
          // Black, and the colours of oil on water sliding over it.
          final h =
              (_noise(fx / 13, fy / 13, 81) * 1.5 + l * 0.7 + (fx + fy) / 90) %
              1.0;
          const film = [
            0xFF10C8B0,
            0xFF3A48E8,
            0xFF9A30E0,
            0xFFE82890,
            0xFFF0B030,
          ];
          final at = h * film.length, n0 = at.floor() % film.length;
          final slick = _mix(
            film[n0],
            film[(n0 + 1) % film.length],
            at - at.floor(),
          );
          final band = 0.5 + 0.5 * math.sin(h * 2 * math.pi * 3);
          out = _mix(0xFF07060C, slick, (0.2 + 0.8 * l) * (0.4 + 0.6 * band));
          if (l > 0.8) out = _mix(out, 0xFFFFFFFF, 0.5 * (l - 0.8) / 0.2);
        case 'molten':
          // Black glass, and seams of heat between its plates.
          out = _mix(0xFF060608, 0xFF3C3644, l * l);
          if (l > 0.75) out = _mix(out, 0xFFD8DCF0, (l - 0.75) * 1.6);
          final (e, _) = _cells(fx / 9 + 0.2, fy / 9, 91);
          final w = math.max(0.05, 0.07 * k);
          if (e < w) {
            out = hotInk;
            glowing = hotInk;
          } else if (e < w * 2.4) {
            out = accent;
            glowing = _mix(accent, 0xFF000000, 0.25);
          } else if (e < w * 5) {
            final t = (e - w * 2.4) / (w * 2.6);
            out = _mix(_mix(accent, 0xFF200808, 0.55), out, t);
            glowing = _mix(accent, 0xFF000000, 0.6 + 0.4 * t);
          }
        case 'moss':
          // Damp, with cushions of moss and blooms of pale mould on it.
          final n =
              _cloud(fx / 6, fy / 6, 101) +
              0.18 * _noise(fx / 1.1, fy / 1.1, 102);
          final (e, id) = _cells(fx / 5, fy / 5, 103);
          out = _mix(c, 0xFF1A2418, 0.3);
          if (n > 0.52) {
            final tuft = _hash(x ~/ scale, y ~/ scale, 104);
            out = _mix(0xFF24400E, 0xFF9CC82E, 0.25 + 0.75 * tuft * tuft);
            out = _mix(out, 0xFF000000, 0.4 * (1 - l));
            if (n < 0.56) out = _mix(out, 0xFF10200A, 0.55);
          } else if (id > 0.72 && e > 0.55) {
            // A bloom: a pale ring, a grey-blue middle.
            out = e > 0.72 ? 0xFF8AA0A8 : 0xFFE4ECDC;
          } else if (id > 0.72 && e > 0.45) {
            out = _mix(out, 0xFFE4ECDC, 0.45);
          }
        case 'bone':
          out = _mix(0xFF4A3420, 0xFFF6EEDA, math.pow(l, 0.75).toDouble());
          final (e, _) = _cells(fx / 9, fy / 9, 111);
          if (e < math.max(0.03, 0.05 * k)) out = _mix(out, 0xFF3A2414, 0.7);
          if (_hash(x ~/ scale, y ~/ scale, 112) > 0.9) {
            out = _mix(out, 0xFF6A4A28, 0.5);
          }
          out = _mix(out, 0xFFB89A50, 0.25 * _noise(fx / 7, fy / 7, 113));
        case 'xray':
          // Its own x-ray: dark where it was light, its edges pale.
          final t = 1 - l;
          out = _mix(0xFF06103A, 0xFFE4F8FF, t * t);
          out = _mix(out, 0xFF2A8CF0, 0.5 * (1 - (2 * t - 1).abs()));
          final (e, _) = _cells(fx / 6, fy / 6, 121);
          if (e < math.max(0.05, 0.07 * k)) out = _mix(out, 0xFFE4F8FF, 0.75);
        default:
          out = 0xFF000000 | (~c & 0xFFFFFF);
      }
      page[i] = _to15(out);
      if (glowing != null) {
        lit ??= Uint32List(size * size)..fillRange(0, size * size, 0xFF000000);
        lit[i] = glowing;
      }
    }
  }
  return lit;
}
