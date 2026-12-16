/// The cookies' pictures ([cookieTextures], spread into roomTextures),
/// painted from the owner's photos: a short biscuit's sandy crumb (fine
/// specks, the edges baked darker, the scallops browned at their tips),
/// a butter biscuit's row of docking holes round its rim, a chocolate
/// chip cookie's cracked top (pale in the middle, golden at the rim,
/// the cracks dark with lifted lips), smooth chocolate with a soft sheen,
/// a drizzled lattice, and the inside of a biscuit cake (dark chocolate,
/// pale biscuit). Every picture is grey: the part's colour tints it.
library;

import 'dart:math' as math;

import 'bake_art.dart';
import 'bake_geo.dart' show bkHash, bkRand;
import 'skater_art.dart' show RoomTexture;

/// Fine crumb (tiled, 32 texels a 20 mm repeat): sandy specks over a
/// slow bake mottle.
void _crumb(BkPaint p) {
  p.grain('paper', 0.06);
  p.each((x, y, _, _) => bkNoise(x + 0.0, y + 0.0, 8, 3, period: 4) * 0.1);
  p.specks(11, 10, 0.18);
}

/// A side of crumb, darker (the baked edge): tiled.
void _crumbSide(BkPaint p) {
  _crumb(p);
  p.each(
    (x, y, _, _) => -0.22 + bkNoise(x + 0.0, y + 0.0, 4, 5, period: 8) * 0.08,
  );
}

/// How far ([u], [v]) is in from the nearest edge of a rectangle of
/// [aspect] (width / depth), in the depth's units (0 at the edge).
double _inFromEdge(double u, double v, double aspect) =>
    math.min(math.min(u, 1 - u) * aspect, math.min(v, 1 - v));

/// The sandwich biscuit's top (once over it, 64 × 44): crumb, its rim
/// browned, a few pits.
void _sandTop(BkPaint p) {
  _crumb(p);
  p.each((x, y, u, v) {
    final e = _inFromEdge(u, v, 64 / 44);
    return e < 0.16 ? -0.45 * (1 - e / 0.16) : 0.04;
  });
  for (var i = 0; i < 9; i++) {
    p.blob(6 + bkRand(i, 1, 21) * 52, 6 + bkRand(i, 2, 21) * 32, 1.4, -0.35);
  }
}

/// The butter biscuit's top (once over it, 52 × 52): crumb, the rim
/// browned, and a row of docking holes round it between the scallops
/// and the chocolate (14 a side).
void _squareTop(BkPaint p) {
  _crumb(p);
  p.each((x, y, u, v) {
    final e = _inFromEdge(u, v, 1);
    return e < 0.11 ? -0.45 * (1 - e / 0.11) : 0.05;
  });
  const n = 52, inset = 4.2;
  for (var i = 0; i < 12; i++) {
    final t = inset + (n - 2 * inset) * i / 11;
    for (final (x, y) in [
      (t, inset),
      (t, n - inset),
      (inset, t),
      (n - inset, t),
    ]) {
      p.blob(x, y, 1.1, -0.55);
      p.add(x.round() - 1, y.round() - 1, 0.25);
    }
  }
}

/// The chip cookie's top (once over it, 64 × 64): pale and blistered
/// in the middle, golden toward the rim, a dark ring at the very edge,
/// and cracks (dark, a light lip on one side).
void _chipTop(BkPaint p) {
  _crumb(p);
  p.each((x, y, u, v) {
    final r = math.sqrt((u - 0.5) * (u - 0.5) + (v - 0.5) * (v - 0.5)) * 2;
    final ring = r > 0.78 ? -0.42 * ((r - 0.78) / 0.22).clamp(0.0, 1.0) : 0.0;
    return 0.06 -
        r * 0.16 +
        ring * 0.6 +
        bkNoise(x + 0.0, y + 0.0, 6, 9) * 0.12;
  });
  // The cracks: wandering lines out from the middle.
  for (var c = 0; c < 9; c++) {
    var a = bkRand(c, 0, 31) * 2 * math.pi;
    var r = 6 + bkRand(c, 1, 31) * 10;
    var x = 32 + math.cos(a) * r, y = 32 + math.sin(a) * r;
    final len = 8 + (bkHash(c, 2, 31) % 12);
    var dir = a + (bkRand(c, 3, 31) - 0.5) * 1.6;
    for (var s = 0; s < len; s++) {
      final ix = x.round(), iy = y.round();
      if ((ix - 32) * (ix - 32) + (iy - 32) * (iy - 32) > 27 * 27) break;
      p.add(ix, iy, -0.4);
      p.add(ix + 1, iy - 1, 0.22);
      x += math.cos(dir);
      y += math.sin(dir);
      dir += (bkRand(c, s, 37) - 0.5) * 0.9;
    }
  }
}

/// Chocolate (tiled): smooth, a few faint ripples and a soft sheen.
void _choc(BkPaint p) {
  p.each((x, y, _, _) => bkNoise(x + 0.0, y + 0.0, 4, 41, period: 4) * 0.08);
  p.each((x, y, _, _) => (x + y) % 16 < 2 ? 0.1 : 0);
}

/// The chocolate plate's moulded field (once over it): a soft sheen
/// across one corner.
void _plate(BkPaint p) {
  p.each((x, y, u, v) {
    final d = (u + v - 0.7).abs();
    return d < 0.12 ? 0.22 * (1 - d / 0.12) : -0.02;
  });
  p.each((x, y, _, _) => bkNoise(x + 0.0, y + 0.0, 5, 43, period: 8) * 0.05);
}

/// The coated biscuit's top (once over it, 128 × 128): drizzled lines
/// in a lattice (two ways, a little off square, a line every 4.6 mm),
/// each a raised ridge lit on one side with its shadow on the other; the
/// second way's lines lie over the first's.
void _lattice(BkPaint p) {
  final ca = math.cos(0.12), sa = math.sin(0.12);
  const gap = 8.8;
  double ridge(double cx, double cy, double a, double b, int k) {
    final t = cx * a + cy * b;
    final along = cx * -b + cy * a;
    final off = math.sin(along * 0.21 + k) * 0.6;
    final f = (t + off) / gap - ((t + off) / gap).floorToDouble();
    final d = (f - 0.5) * gap;
    if (d.abs() < 0.9) return 0.5;
    if (d.abs() < 1.7) return d < 0 ? 0.24 : -0.5;
    return double.nan;
  }

  p.each((x, y, u, v) {
    final cx = x - 64 + 0.5, cy = y - 64 + 0.5;
    final over = ridge(cx, cy, -sa, ca, 2);
    if (!over.isNaN) return over;
    final under = ridge(cx, cy, ca, sa, 1);
    if (!under.isNaN) return under;
    return -0.08 + bkNoise(x + 0.0, y + 0.0, 12, 61) * 0.05;
  });
}

/// A side of coat (tiled): drips and the bumpy edge, in bands.
void _coatSide(BkPaint p) {
  _choc(p);
  p.each((x, y, _, _) => bkNoise(x * 1.0, y * 3.0, 4, 47, period: 4) * 0.16);
}

/// The biscuit cake's inside chocolate (tiled): matte, with crumbs.
void _cakeIn(BkPaint p) {
  p.each((x, y, _, _) => bkNoise(x + 0.0, y + 0.0, 4, 51, period: 8) * 0.1);
  p.specks(53, 6, 0.2);
}

/// A broken biscuit's face (tiled): crumb, a little paler.
void _biscuitIn(BkPaint p) {
  _crumb(p);
  p.each((x, y, _, _) => 0.06);
}

/// The cookies' pictures, by id.
final cookieTextures = <String, RoomTexture>{
  'ck_crumb': bkPic('ck_crumb', 32, 32, 0xE0, _crumb),
  'ck_crumbSide': bkPic('ck_crumbSide', 32, 32, 0xE0, _crumbSide),
  'ck_sandTop': bkPic('ck_sandTop', 64, 44, 0xE0, _sandTop),
  'ck_squareTop': bkPic('ck_squareTop', 52, 52, 0xE0, _squareTop),
  'ck_chipTop': bkPic('ck_chipTop', 64, 64, 0xE0, _chipTop),
  'ck_choc': bkPic('ck_choc', 16, 16, 0xE0, _choc),
  'ck_plate': bkPic('ck_plate', 32, 32, 0xE0, _plate),
  'ck_lattice': bkPic('ck_lattice', 128, 128, 0xE0, _lattice),
  'ck_coatSide': bkPic('ck_coatSide', 16, 16, 0xE0, _coatSide),
  'ck_cakeIn': bkPic('ck_cakeIn', 32, 32, 0xE0, _cakeIn),
  'ck_biscuitIn': bkPic('ck_biscuitIn', 32, 32, 0xE0, _biscuitIn),
};
