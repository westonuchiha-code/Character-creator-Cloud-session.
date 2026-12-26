/// Key items (plain items): a folded map, a sealed letter, a photograph
/// (its picture is chosen, and a game can put in its own), an ID card, a
/// keycard, a hand radio and a hand-held computer (a pocket organiser
/// with a little keyboard). Real sizes; parts
/// stand on each other or a little apart, never into each other
/// (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'geometry.dart';
import 'model.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'plain_shapes.dart';

const _ink = 0xFF26262B, _white = 0xFFF4EFE2, _steel = 0xFFB9BEC6;
const _board = 0xFF1F7A4D, _trace = 0xFF7BE0A0, _gold = 0xFFE2B33C;

final Map<String, PlainBuilder> keyItemBuilders = {
  'map': _map,
  'letter': _letter,
  'photo': _photo,
  'idCard': _idCard,
  'keycard': _keycard,
  'radio': _radio,
  'handheld': _handheld,
};

/// The pictures a photograph can show: id, label, what it is.
const photoPictures = <(String, String, String)>[
  ('skyline', 'City at dusk', 'Towers against an evening sky'),
  ('beach', 'Beach', 'Sea, sand and a palm'),
  ('road', 'Desert road', 'A road running to far rocks'),
  ('friends', 'Two friends', 'Two people, head and shoulders'),
  ('house', 'House', 'A house and a tree'),
  ('blank', 'Not developed', 'Nothing on it yet'),
];

double _hash(int a, int b) {
  var h = a * 374761393 + b * 668265263;
  h = (h ^ (h >> 13)) * 1274126177;
  return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF;
}

/// The colour of picture [id] at ([u], [v]) (0..1 across and down).
int photoPictureAt(String id, double u, double v) {
  switch (id) {
    case 'skyline':
      final sky = v < 0.45
          ? mix(0xFF3A2A6E, 0xFFE8527A, v / 0.45)
          : mix(0xFFE8527A, 0xFFFFC45A, ((v - 0.45) / 0.3).clamp(0.0, 1.0));
      final du = u - 0.68, dv = v - 0.56;
      var c = du * du + dv * dv < 0.012 ? 0xFFFFF1B0 : sky;
      final k = (u * 9).floor();
      final top = 0.34 + _hash(k, 7) * 0.36;
      if (v > top) {
        c = 0xFF1B1830;
        final wx = (u * 9 - k) * 4, wy = (v - top) * 22;
        if (wx.floor().isOdd &&
            wy.floor().isOdd &&
            _hash(k * 17 + wx.floor(), wy.floor()) > 0.45) {
          c = 0xFFFFD86B;
        }
      }
      if (v > 0.9) c = 0xFF100E1E;
      return c;
    case 'beach':
      if (v < 0.5) {
        var c = mix(0xFF2D8FE0, 0xFFBFE9FF, v / 0.5);
        final du = u - 0.25, dv = v - 0.2;
        if (du * du + dv * dv < 0.008) c = 0xFFFFF6C8;
        // (A palm: a leaning trunk and a spray of leaves.)
        final tx = 0.72 + (0.5 - v) * 0.12;
        if (v > 0.22 && (u - tx).abs() < 0.018) c = 0xFF4A2F1E;
        final lu = u - 0.76, lv = v - 0.22;
        if (lu * lu * 0.5 + lv * lv * 2.2 < 0.012 && lv < 0.06) {
          c = 0xFF1F7A3A;
        }
        return c;
      }
      if (v < 0.68) {
        final wave = math.sin(u * 30 + v * 40) > 0.75;
        return wave
            ? 0xFF8FE3F0
            : mix(0xFF1F7FC8, 0xFF2BC4C9, (v - 0.5) / 0.18);
      }
      final tx = 0.72 + (0.5 - v) * 0.12;
      if (v < 0.8 && (u - tx).abs() < 0.02) return 0xFF4A2F1E;
      return mix(0xFFF6E3A1, 0xFFE0BD72, (v - 0.68) / 0.32);
    case 'road':
      if (v < 0.48) {
        var c = mix(0xFF4FA8E8, 0xFFFFE2B0, v / 0.48);
        // (Far rocks.)
        final m =
            0.4 -
            0.1 * (math.sin(u * 7) * 0.5 + 0.5) -
            (u > 0.6 && u < 0.8 ? 0.12 : 0);
        if (v > m) c = 0xFFB0573A;
        return c;
      }
      final t = (v - 0.48) / 0.52;
      final half = 0.02 + t * 0.34;
      final d = (u - 0.5).abs();
      if (d < half) {
        final dash = d < half * 0.06 && ((t * t * 9).floor().isEven);
        return dash ? 0xFFFFE27A : mix(0xFF4A4650, 0xFF2E2B33, t);
      }
      return mix(0xFFE0A860, 0xFFC8743A, t);
    case 'friends':
      var c = mix(0xFF2BB3A3, 0xFF1F6F8A, v);
      if (math.sin((u + v) * 26) > 0.86) c = mix(c, 0xFFFFFFFF, 0.2);
      for (final (cx, body, head, hair) in [
        (0.33, 0xFFFF5A1F, 0xFFB5733F, 0xFF1E1A22),
        (0.67, 0xFF7A5CFF, 0xFFE3B083, 0xFFF2D04A),
      ]) {
        final du = u - cx;
        if (v > 0.58 && du.abs() < 0.2 - (0.78 - v).clamp(0.0, 0.2) * 0.5) {
          c = body;
        }
        final dv = v - 0.4;
        if (du * du + dv * dv * 0.8 < 0.016) c = head;
        if (du * du + (v - 0.33) * (v - 0.33) < 0.016 && v < 0.36) c = hair;
      }
      return c;
    case 'house':
      if (v > 0.74) return mix(0xFF5FB84A, 0xFF2F8A3A, (v - 0.74) / 0.26);
      var c = mix(0xFF6FB8FF, 0xFFDFF2FF, v / 0.74);
      final du = u - 0.42;
      if (v > 0.44 && du.abs() < 0.2) {
        c = 0xFFF2E3C0;
        if ((u - 0.34).abs() < 0.04 && v > 0.56) c = 0xFF8A4A2A;
        if ((u - 0.52).abs() < 0.045 && (v - 0.56).abs() < 0.05) {
          c = 0xFF5FC8F0;
        }
      }
      if (v > 0.24 && v <= 0.44 && du.abs() < (v - 0.24) * 1.25) {
        c = 0xFFD9432F;
      }
      final tu = u - 0.82, tv = v - 0.42;
      if (tu.abs() < 0.02 && v > 0.5) c = 0xFF5A3A22;
      if (tu * tu + tv * tv < 0.014) c = 0xFF1F7A3A;
      return c;
    default:
      final n = _hash((u * 9).floor(), (v * 9).floor());
      return mix(0xFF4A4038, 0xFF6A5C50, n * 0.5 + v * 0.4);
  }
}

/// A flat rectangle facing up at height [y]: [t] over it, or the part of
/// [t] from ([u0], [v0]) to ([u1], [v1]).
void _flat(
  Facets f,
  double x0,
  double z0,
  double x1,
  double z1,
  double y,
  Tex t, {
  double u0 = 0,
  double v0 = 0,
  double u1 = 1,
  double v1 = 1,
}) {
  f.face(
    [v3(x0, y, z0), v3(x1, y, z0), v3(x1, y, z1), v3(x0, y, z1)],
    (p) => t.at(
      u0 + (u1 - u0) * (p.x - x0) / (x1 - x0),
      v0 + (v1 - v0) * (p.z - z0) / (z1 - z0),
    ),
    inside: v3((x0 + x1) / 2, y - 1, (z0 + z1) / 2),
  );
}

/// A circuit board's printing: traces, chips, solder points.
void circuitArt(
  PlainArt a, {
  int chips = 3,
  int trace = _trace,
  int pad = _gold,
}) {
  final w = a.w, h = a.h;
  for (var i = 0; i < w ~/ 5; i++) {
    final x = 2 + i * 5;
    final y0 = (_hash(i, 3) * h * 0.5).floor();
    final len = 4 + (_hash(i, 5) * h * 0.5).floor();
    a.rect(x, y0, 1, math.min(len, h - y0 - 1), trace);
    if (i.isEven) a.rect(x, y0 + len ~/ 2, 4, 1, trace);
    a.px(x, y0, pad);
  }
  for (var i = 0; i < chips; i++) {
    final cw = 6 + (_hash(i, 11) * 6).floor();
    final ch = 5 + (_hash(i, 13) * 5).floor();
    final x = 2 + (_hash(i, 17) * (w - cw - 4)).floor();
    final y = 2 + (_hash(i, 19) * (h - ch - 4)).floor();
    a.rect(x - 1, y, cw + 2, ch, _steel);
    a.rect(x, y, cw, ch, 0xFF1B1B20);
    a.px(x + 1, y + 1, 0xFF8A8D93);
  }
}

// c: paper, accent, contour, water.
void _map(PlainBuild b) {
  const hx = 0.1, hz = 0.055, th = 0.007;
  final c = b.c;
  final dark = (c[0] >> 16 & 0xFF) < 0x60;
  final line = dark ? mix(c[0], 0xFFFFFFFF, 0.25) : shade(c[0], 0.78);
  void land(PlainArt a) {
    final w = a.w, h = a.h;
    // (Contour rings round three hills, a river, a road, a dotted way to
    // a cross.)
    for (final (cx, cy, n) in [
      (0.24, 0.36, 4),
      (0.7, 0.62, 3),
      (0.86, 0.2, 2),
    ]) {
      for (var i = 1; i <= n; i++) {
        a.ring(cx * w, cy * h, i * h * 0.085, 1, c[2], a: 0.8);
      }
    }
    for (var x = 0; x < w; x++) {
      final y = h * (0.78 - 0.5 * x / w) + math.sin(x * 0.22) * h * 0.07;
      a.rect(x, y.round(), 1, 2, c[3]);
    }
    a.line(0, h * 0.2, w * 0.45, h * 0.5, line);
    a.line(w * 0.45, h * 0.5, w, h * 0.42, line);
    for (var i = 0; i < 9; i++) {
      final t = i / 9;
      final x = w * (0.14 + 0.5 * t),
          y = h * (0.8 - 0.5 * t + 0.1 * math.sin(t * 5));
      a.rect(x.round(), y.round(), 2, 1, c[1]);
    }
    a.line(w * 0.64 - 2, h * 0.3 - 2, w * 0.64 + 2, h * 0.3 + 2, c[1]);
    a.line(w * 0.64 - 2, h * 0.3 + 2, w * 0.64 + 2, h * 0.3 - 2, c[1]);
    // (Its folds.)
    for (var i = 1; i < 4; i++) {
      a.rect(w * i ~/ 4, 0, 1, h, line, a: 0.7);
    }
    a.rect(0, h ~/ 2, w, 1, line, a: 0.5);
    a.frame(1, 1, w - 2, h - 2, c[2], a: 0.7);
  }

  final sheet = b.art('paper', c[0], 96, 52, land);
  final cover = b.art('paper', c[0], 96, 52, (a) {
    land(a);
    // (The title panel on the fold that shows when it is shut.)
    a.rect(0, 0, 25, 52, c[1]);
    a.rect(2, 2, 21, 48, mix(c[1], 0xFF000000, 0.18));
    a.ring(12, 15, 7, 1, _white);
    a.line(12, 7, 12, 23, _white);
    a.line(5, 15, 19, 15, _white);
    a.disc(12, 15, 1.5, c[0]);
    a.print(4, 30, 17, 4, _white, gap: 3);
    a.rect(4, 44, 17, 2, c[3]);
  });
  final edge = b.art('paper', shade(c[0], 0.9), 48, 8, (a) {
    for (var y = 1; y < 8; y += 2) {
      a.rect(0, y, 48, 1, shade(c[0], 0.68));
    }
  }, edge: 'none');
  pbox(
    b.s,
    v3(-hx, 0, -hz),
    v3(hx, th, hz),
    edge,
    top: sheet,
    bottom: b.mat('paper', shade(c[0], 0.85)),
  );
  // (One fold lifted, hinged along the back.)
  placed(b.s, xf(at: v3(0, th + 0.0006, -hz), rx: -0.5), () {
    pbox(
      b.s,
      v3(-hx, 0, 0),
      v3(hx, 0.0012, 2 * hz),
      b.mat('paper', shade(c[0], 0.8), w: 8, h: 8, edge: 'none'),
      top: cover,
      bottom: sheet,
    );
  });
  b.hold = v3(0, th / 2, 0);
  b.holdRadius = hz;
  b.game['folded'] = true;
}

// c: paper, wax, ink, stamp.
void _letter(PlainBuild b) {
  const hx = 0.08, hz = 0.055, th = 0.004;
  final c = b.c;
  final dark = (c[0] >> 16 & 0xFF) < 0x60;
  final fold = dark ? mix(c[0], 0xFFFFFFFF, 0.2) : shade(c[0], 0.78);
  final air = b.way.id == 'airmail';
  void border(PlainArt a) {
    if (!air) return;
    for (var i = 0; i < a.w; i += 4) {
      final col = (i ~/ 4).isEven ? c[1] : c[3];
      a.rect(i, 0, 3, 2, col);
      a.rect(i, a.h - 2, 3, 2, col);
    }
    for (var j = 0; j < a.h; j += 4) {
      final col = (j ~/ 4).isEven ? c[3] : c[1];
      a.rect(0, j, 2, 3, col);
      a.rect(a.w - 2, j, 2, 3, col);
    }
  }

  // (Its back, up: the flap's edges run from the far corners to the seal.)
  final back = b.art('paper', c[0], 80, 56, (a) {
    border(a);
    a.line(1, 1, 40, 30, fold);
    a.line(79, 1, 40, 30, fold);
    a.line(1, 2, 40, 31, mix(fold, c[0], 0.5));
    a.line(79, 2, 40, 31, mix(fold, c[0], 0.5));
    a.line(1, 55, 30, 34, fold, a: 0.6);
    a.line(79, 55, 50, 34, fold, a: 0.6);
  });
  final front = b.art('paper', c[0], 80, 56, (a) {
    border(a);
    a.print(22, 24, 34, 3, c[2], gap: 5);
    // (A stamp and its postmark.)
    a.rect(60, 6, 13, 15, _white);
    a.rect(61, 7, 11, 13, c[3]);
    a.disc(66.5, 13.5, 3.5, mix(c[3], 0xFFFFFFFF, 0.6));
    a.ring(55, 15, 7, 1, c[2], a: 0.7);
    for (var i = 0; i < 3; i++) {
      a.rect(44, 10 + i * 4, 22, 1, c[2], a: 0.6);
    }
    a.print(6, 6, 20, 2, c[2], gap: 3);
  });
  pbox(
    b.s,
    v3(-hx, 0, -hz),
    v3(hx, th, hz),
    b.mat('paper', shade(c[0], 0.82), w: 16, h: 8, edge: 'none'),
    top: back,
    bottom: front,
  );
  // (The wax: a pressed blob, never quite round.)
  final wax = b.art(
    'rubber',
    c[1],
    24,
    24,
    (a) {
      a.disc(12, 12, 11, mix(c[1], 0xFFFFFFFF, 0.12));
      a.ring(12, 12, 8, 1, shade(c[1], 0.62));
      for (var i = 0; i < 5; i++) {
        final t = -math.pi / 2 + i * 2 * math.pi / 5;
        final u = t + 4 * math.pi / 5;
        a.line(
          12 + 5.5 * math.cos(t),
          12 + 5.5 * math.sin(t),
          12 + 5.5 * math.cos(u),
          12 + 5.5 * math.sin(u),
          shade(c[1], 0.55),
        );
      }
    },
    edge: 'none',
    wearK: 0.3,
  );
  const seal = 0.006;
  turned(
    b.s,
    v3(0, th, seal),
    const [(0.0135, 0), (0.0145, 0.0012), (0.0115, 0.0028)],
    b.mat('rubber', shade(c[1], 0.8), w: 16, h: 8, edge: 'none'),
    sides: 9,
    sx: 1.08,
    sz: 0.94,
    phase: 0.3,
    cap1: wax,
    end0: false,
  );
  b.hold = v3(0, th / 2, 0);
  b.holdRadius = hz;
  b.points['seal'] = v3(0, th + 0.0028, seal);
  b.game['sealed'] = true;
}

// c: border, back, tint, how much of the tint (0..100).
void _photo(PlainBuild b) {
  const hx = 0.044, hz = 0.0535, th = 0.0016;
  // (The picture: a square toward the top, a wide border under it.)
  const px0 = -0.0385, px1 = 0.0385, pz0 = -0.048, pz1 = 0.029;
  final c = b.c;
  final id = b.design.parts['keyitemPicture'] ?? photoPictures.first.$1;
  final k = c[3] / 100;
  int toned(int col) {
    if (k <= 0) return col;
    final g =
        ((col >> 16 & 0xFF) * 0.3 +
            (col >> 8 & 0xFF) * 0.59 +
            (col & 0xFF) * 0.11) /
        255;
    final t = mix(shade(c[2], 0.25), mix(c[2], 0xFFFFFFFF, 0.75), g);
    return mix(col, t, k);
  }

  final pic = b.art(
    'flat',
    0xFF000000,
    64,
    64,
    (a) {
      a.picture(0, 0, 64, 64, (u, v) => toned(photoPictureAt(id, u, v)));
      // (Gloss: a soft streak.)
      a.line(6, 60, 30, 4, 0xFFFFFFFF, a: 0.1);
      a.line(9, 60, 33, 4, 0xFFFFFFFF, a: 0.1);
    },
    edge: 'none',
    wearK: 0.5,
  );
  final border = b.mat('paper', c[0], w: 32, h: 32, edge: 'none');
  final side = b.mat('paper', shade(c[0], 0.8), w: 16, h: 8, edge: 'none');
  final under = b.art('paper', c[1], 44, 54, (a) {
    a.rect(4, 44, 36, 6, shade(c[1], 0.8));
    a.print(8, 10, 26, 2, shade(c[1], 0.6), gap: 4);
  });
  final s = b.s;
  final mid = v3(0, th / 2, 0);
  // (Its edges and underside.)
  for (final (x0, z0, x1, z1) in [
    (-hx, hz, hx, hz),
    (hx, hz, hx, -hz),
    (hx, -hz, -hx, -hz),
    (-hx, -hz, -hx, hz),
  ]) {
    s.face(
      [v3(x0, th, z0), v3(x1, th, z1), v3(x1, 0, z1), v3(x0, 0, z0)],
      (p) => side.at(0.5, p.y / th),
      inside: mid,
    );
  }
  s.face(
    [v3(-hx, 0, hz), v3(hx, 0, hz), v3(hx, 0, -hz), v3(-hx, 0, -hz)],
    (p) => under.at((p.x + hx) / (2 * hx), (hz - p.z) / (2 * hz)),
    inside: mid,
  );
  // (Its face: the border round the picture, which is a piece of its own
  // in the same plane, so a game can change it. The strips above and
  // below are cut at the picture's corners: a corner halfway along
  // another strip's edge lets the background through as pinholes.)
  for (final (x0, x1) in [(-hx, px0), (px0, px1), (px1, hx)]) {
    final u0 = (x0 + hx) / (2 * hx), u1 = (x1 + hx) / (2 * hx);
    _flat(s, x0, -hz, x1, pz0, th, border, u0: u0, u1: u1);
    _flat(s, x0, pz1, x1, hz, th, border, u0: u0, u1: u1);
  }
  _flat(s, -hx, pz0, px0, pz1, th, border);
  _flat(s, px1, pz0, hx, pz1, th, border);
  _flat(b.parts.of('picture', Surf.solid), px0, pz0, px1, pz1, th, pic);
  b.hold = v3(0, th / 2, 0.04);
  b.holdRadius = 0.02;
  b.points['pictureCentre'] = v3(0, th, (pz0 + pz1) / 2);
  final (u0, v0) = pic.at(0, 0);
  final (u1, v1) = pic.at(1, 1);
  b.game['picture'] = id;
  b.game['pictureRect'] = [
    for (final t in [u0, v0, u1, v1]) (t / pageTexels * 1e4).round() / 1e4,
  ];
  b.game['pictureSize'] = [px1 - px0, pz1 - pz0];
}

/// A head and shoulders in a box [w] by [h] at ([x], [y]).
void _portrait(PlainArt a, int x, int y, int w, int h, int bg, int c) {
  a.rect(x, y, w, h, bg);
  a.disc(x + w / 2, y + h * 0.38, w * 0.24, c);
  a.picture(x, y, w, h, (u, v) {
    if (v < 0.62) return null;
    final half = 0.2 + (v - 0.62) * 0.9;
    return (u - 0.5).abs() < half ? c : null;
  });
}

// c: card, band, photo ground, ink.
void _idCard(PlainBuild b) {
  const hx = 0.043, hz = 0.027, th = 0.0014;
  final c = b.c;
  final face = b.art('print', c[0], 64, 40, (a) {
    a.rect(0, 0, 64, 9, c[1]);
    a.print(4, 3, 30, 2, _white, gap: 3);
    a.disc(56, 4.5, 3, _white);
    a.disc(56, 4.5, 1.5, c[1]);
    _portrait(a, 4, 12, 18, 22, c[2], shade(c[1], 0.55));
    a.frame(4, 12, 18, 22, c[3]);
    a.print(26, 13, 32, 4, c[3], gap: 4);
    a.bars(26, 30, 30, 5, c[3]);
    a.rect(0, 37, 64, 3, c[1]);
  });
  final under = b.art('print', c[0], 64, 40, (a) {
    a.rect(0, 5, 64, 8, 0xFF2A2420);
    a.print(6, 18, 50, 4, c[3], gap: 4);
    a.rect(6, 34, 24, 2, c[1]);
  });
  pbox(
    b.s,
    v3(-hx, 0, -hz),
    v3(hx, th, hz),
    b.mat('plastic', shade(c[0], 0.85), w: 16, h: 8, edge: 'none'),
    top: face,
    bottom: under,
  );
  // (A clip on its far edge: a strap loop and its sprung jaw.)
  final clip = b.mat('metal', _steel, w: 16, h: 8);
  pbox(b.s, v3(-0.009, 0, -hz - 0.011), v3(0.009, 0.0034, -hz - 0.0002), clip);
  pbox(
    b.s,
    v3(-0.006, 0.0034, -hz - 0.011),
    v3(0.006, 0.0074, -hz - 0.006),
    b.mat('plastic', c[1], w: 8, h: 8),
  );
  b.hold = v3(0, th / 2, 0.012);
  b.holdRadius = 0.02;
  b.points['clip'] = v3(0, 0.0037, -hz - 0.0085);
}

// c: card, stripe, chip, mark.
void _keycard(PlainBuild b) {
  const w = 0.086, d = 0.054, th = 0.0018;
  final c = b.c;
  final shape = roundRect(w, d, 0.005, n: 2);
  final kind = b.clear ? 'glass' : 'plastic';
  void printing(PlainArt a, {required bool top}) {
    if (!top) {
      a.rect(0, 5, 64, 7, 0xFF2A2420);
      a.print(8, 20, 44, 3, c[3], gap: 4);
      return;
    }
    a.rect(0, 28, 64, 6, c[1]);
    a.rect(0, 35, 64, 1, c[1]);
    // (Its contacts, and arrows to the end that goes in.)
    a.rect(7, 9, 12, 10, c[2]);
    a.rect(7, 13, 12, 1, shade(c[2], 0.6));
    a.rect(12, 9, 1, 10, shade(c[2], 0.6));
    a.frame(7, 9, 12, 10, shade(c[2], 0.6));
    for (var i = 0; i < 3; i++) {
      a.line(42 + i * 6, 10, 46 + i * 6, 14, c[3]);
      a.line(42 + i * 6, 18, 46 + i * 6, 14, c[3]);
      a.line(43 + i * 6, 10, 47 + i * 6, 14, c[3]);
      a.line(43 + i * 6, 18, 47 + i * 6, 14, c[3]);
    }
    a.print(24, 22, 16, 1, c[3]);
    a.text('04', 54, 31, c[0]);
  }

  final side = b.mat(kind, shade(c[0], 0.8), w: 16, h: 8, edge: 'none');
  if (b.clear) {
    // (A clear layer over a printed foil, a little apart so each draws
    // in its place: the aerial's coil round the edge and the chip it
    // feeds show through.)
    const base = 0.0003, lift = 0.0012;
    b.shellLook = PlainBuild.tinted;
    final under = mix(c[0], 0xFFFFFFFF, 0.55);
    extrude(
      b.inside,
      shape,
      const [(0, 1), (base, 1)],
      frameUp(),
      side: b.mat('flat', shade(under, 0.8), w: 8, h: 8, edge: 'none'),
      cap0: b.art('plastic', under, 64, 40, (a) => printing(a, top: false)),
      cap1: b.art(
        'flat',
        under,
        64,
        40,
        (a) {
          for (var i = 0; i < 4; i++) {
            a.frame(2 + i * 2, 2 + i * 2, 60 - i * 4, 36 - i * 4, 0xFFC8703A);
          }
          a.rect(6, 8, 14, 12, 0xFF1B1B20);
          a.line(20, 14, 30, 14, 0xFFC8703A);
        },
        edge: 'none',
        wearK: 0,
      ),
    );
    extrude(
      b.shell,
      shape,
      const [(lift, 1), (lift + 0.0009, 1)],
      frameUp(),
      side: side,
      cap0: b.mat(kind, c[0], w: 8, h: 8, edge: 'none'),
      cap1: b.art(kind, c[0], 64, 40, (a) => printing(a, top: true)),
    );
  } else {
    extrude(
      b.shell,
      shape,
      const [(0, 1), (th, 1)],
      frameUp(),
      side: side,
      cap0: b.art(kind, c[0], 64, 40, (a) => printing(a, top: false)),
      cap1: b.art(kind, c[0], 64, 40, (a) => printing(a, top: true)),
    );
  }
  b.hold = v3(0.02, th / 2, 0);
  b.holdRadius = 0.02;
  b.points['chip'] = v3(-0.025, th, -0.008);
}

// c: body, accent, dark, screen.
void _radio(PlainBuild b) {
  const w = 0.06, h = 0.13, hd = 0.016;
  final c = b.c;
  final kind = b.clear ? 'glass' : 'plastic';
  final f = b.shell;
  if (b.clear) b.shellLook = PlainBuild.tinted;
  final front = b.art(kind, c[0], 48, 104, (a) {
    // (A little screen, the speaker's slots, three keys, a stripe.)
    a.rect(8, 8, 32, 16, c[2]);
    a.rect(10, 10, 28, 12, c[3]);
    a.print(12, 12, 16, 2, shade(c[3], 0.4), gap: 3);
    a.bars(30, 12, 6, 6, shade(c[3], 0.4));
    a.rect(4, 28, 40, 2, c[1]);
    for (var j = 0; j < 8; j++) {
      final inset = (j == 0 || j == 7) ? 6 : 0;
      a.rect(10 + inset, 36 + j * 5, 28 - inset * 2, 2, c[2]);
      a.rect(10 + inset, 38 + j * 5, 28 - inset * 2, 1, 0xFFFFFFFF, a: 0.12);
    }
    for (var i = 0; i < 3; i++) {
      a.rect(9 + i * 11, 82, 8, 6, c[2]);
      a.rect(
        10 + i * 11,
        83,
        6,
        3,
        i == 1 ? c[1] : mix(c[2], 0xFFFFFFFF, 0.35),
      );
    }
    a.print(14, 94, 20, 1, c[1]);
  });
  final back = b.art(kind, shade(c[0], 0.9), 48, 104, (a) {
    // (A belt clip and the battery door.)
    a.rect(16, 10, 16, 50, shade(c[0], 0.6));
    a.rect(18, 12, 12, 46, shade(c[0], 0.75));
    a.rect(16, 10, 16, 6, c[2]);
    a.frame(8, 66, 32, 30, shade(c[0], 0.55));
    a.stripes(16, 70, 16, 5, shade(c[0], 0.55), period: 3, on: 1, slant: 0);
  });
  extrude(
    f,
    roundRect(w, h, 0.008, n: 2),
    const [(-hd, 0.9), (-hd + 0.004, 1), (hd - 0.004, 1), (hd, 0.92)],
    frameFwd(v3(0, h / 2, 0)),
    side: b.art(kind, shade(c[0], 0.85), 64, 8, (a) {
      a.rect(0, 3, 64, 1, shade(c[0], 0.55));
    }, edge: 'none'),
    cap0: back,
    cap1: front,
  );
  if (b.clear) {
    // (Inside: the board, the speaker's cone, two cells.)
    pbox(
      b.inside,
      v3(-0.024, 0.012, -0.0045),
      v3(0.024, 0.118, -0.0015),
      b.mat('flat', shade(_board, 0.7), w: 8, h: 8, edge: 'none'),
      front: b.art(
        'flat',
        _board,
        40,
        88,
        (a) => circuitArt(a, chips: 4),
        edge: 'none',
        wearK: 0,
      ),
      back: b.art(
        'flat',
        _board,
        40,
        88,
        (a) => circuitArt(a, chips: 2),
        edge: 'none',
        wearK: 0,
      ),
    );
    turned(
      b.inside,
      v3(0, 0.07, -0.0015),
      const [(0.017, 0), (0.019, 0.006), (0.008, 0.0095)],
      b.mat('flat', 0xFF2A2B31, w: 16, h: 8, edge: 'none'),
      axis: v3(0, 0, 1),
      sides: 10,
      cap1: b.art(
        'flat',
        0xFF8A8D93,
        16,
        16,
        (a) {
          a.disc(8, 8, 4, 0xFF4A4C55);
        },
        edge: 'none',
        wearK: 0,
      ),
      end0: false,
    );
    for (final y in [0.022, 0.036]) {
      turned(
        b.inside,
        v3(-0.02, y, 0.0048),
        const [(0.006, 0), (0.006, 0.038), (0.0025, 0.0385), (0.0025, 0.04)],
        b.art(
          'flat',
          0xFFF2C81E,
          16,
          24,
          (a) {
            a.rect(0, 0, 16, 7, 0xFF26262B);
          },
          edge: 'none',
          wearK: 0,
        ),
        axis: v3(1, 0, 0),
        sides: 7,
      );
    }
  }
  // (The talk key on its left side, a knob and the aerial on top.)
  final rub = b.art('rubber', c[1], 16, 24, (a) {
    a.stripes(2, 3, 12, 18, shade(c[1], 0.7), period: 4, on: 1, slant: 0);
  });
  pbox(
    b.s,
    v3(-w / 2 - 0.0035, 0.068, -0.007),
    v3(-w / 2 - 0.0002, 0.102, 0.007),
    rub,
  );
  turned(
    b.s,
    v3(0.015, h + 0.0002, 0),
    const [(0.0062, 0), (0.0062, 0.009), (0.005, 0.0105)],
    b.art('plastic', c[2], 32, 8, (a) {
      a.stripes(
        0,
        0,
        32,
        8,
        mix(c[2], 0xFFFFFFFF, 0.25),
        period: 4,
        on: 1,
        slant: 0,
      );
    }, edge: 'none'),
    sides: 8,
    cap1: b.art('plastic', c[2], 8, 8, (a) {
      a.rect(3, 0, 2, 4, c[1]);
    }, edge: 'none'),
    end0: false,
  );
  turned(
    b.s,
    v3(-0.016, h + 0.0002, 0),
    const [
      (0.0062, 0),
      (0.0052, 0.012),
      (0.0042, 0.07),
      (0.005, 0.074),
      (0.005, 0.08),
      (0.003, 0.083),
    ],
    b.mat('rubber', c[2], w: 16, h: 16, edge: 'none'),
    sides: 7,
    end0: false,
  );
  b.hold = v3(0, 0.055, 0);
  b.holdRadius = 0.028;
  b.points['aerial'] = v3(-0.016, h + 0.083, 0);
  b.points['speaker'] = v3(0, 0.075, hd);
  b.points['talkKey'] = v3(-w / 2 - 0.0035, 0.085, 0);
}

// c: body, keys, dark, screen.
void _handheld(PlainBuild b) {
  const w = 0.082, d = 0.122, th = 0.016;
  final c = b.c;
  final kind = b.clear ? 'glass' : 'plastic';
  if (b.clear) b.shellLook = PlainBuild.tinted;
  final ink = shade(c[3], 0.32);
  final top = b.art(kind, c[0], 56, 84, (a) {
    // (The screen with a page of small print, a row of pictures under
    // it; rows of little keys, the speaker's holes.)
    a.rect(4, 5, 48, 46, c[2]);
    a.rect(7, 8, 42, 40, c[3]);
    a.rect(7, 8, 42, 6, ink);
    a.print(9, 10, 22, 1, c[3]);
    a.print(10, 18, 36, 5, ink, gap: 4);
    for (var i = 0; i < 4; i++) {
      a.frame(10 + i * 10, 39, 7, 7, ink);
      if (i == 1) a.rect(12 + i * 10, 41, 3, 3, ink);
    }
    a.line(40, 9, 46, 9, c[3]);
    for (var j = 0; j < 4; j++) {
      for (var i = 0; i < 9; i++) {
        final key = (j == 3 && i >= 3 && i <= 5) || (j == 0 && i == 8);
        a.rect(6 + i * 5, 58 + j * 5, 4, 3, key ? c[1] : c[2]);
        a.rect(6 + i * 5, 58 + j * 5, 4, 1, 0xFFFFFFFF, a: 0.18);
      }
    }
    for (var i = 0; i < 3; i++) {
      a.px(25 + i * 2, 80, c[2]);
    }
    a.print(22, 54, 12, 1, c[1]);
  });
  final under = b.art(kind, shade(c[0], 0.85), 56, 84, (a) {
    a.frame(8, 44, 40, 32, shade(c[0], 0.55));
    a.stripes(20, 48, 16, 5, shade(c[0], 0.55), period: 3, on: 1, slant: 0);
    a.rect(14, 10, 28, 16, _white);
    a.print(16, 13, 22, 3, _ink, gap: 4);
  });
  extrude(
    b.shell,
    roundRect(w, d, 0.009, n: 2),
    const [(0, 0.95), (0.003, 1), (th - 0.003, 1), (th, 0.96)],
    frameUp(),
    side: b.art(kind, shade(c[0], 0.82), 64, 8, (a) {
      a.rect(0, 4, 64, 1, shade(c[0], 0.55));
    }, edge: 'none'),
    cap0: under,
    cap1: top,
  );
  if (b.clear) {
    // (Inside: the board and two cells at the near end.)
    pbox(
      b.inside,
      v3(-0.034, 0.0036, -0.054),
      v3(0.034, 0.0062, 0.03),
      b.mat('flat', shade(_board, 0.7), w: 8, h: 8, edge: 'none'),
      top: b.art(
        'flat',
        _board,
        48,
        56,
        (a) => circuitArt(a, chips: 5),
        edge: 'none',
        wearK: 0,
      ),
    );
    for (final z in [0.037, 0.047]) {
      turned(
        b.inside,
        v3(-0.024, 0.008, z),
        const [(0.0042, 0), (0.0042, 0.046), (0.002, 0.0465), (0.002, 0.048)],
        b.art(
          'flat',
          0xFFFF5A1F,
          16,
          24,
          (a) {
            a.rect(0, 0, 16, 7, 0xFF26262B);
          },
          edge: 'none',
          wearK: 0,
        ),
        axis: v3(1, 0, 0),
        sides: 6,
      );
    }
  }
  // (Its pen in a clip down the right side; an aerial stub at the back.)
  turned(
    b.s,
    v3(w / 2 + 0.0034, 0.008, -0.05),
    const [(0.0032, 0), (0.0032, 0.082), (0.0012, 0.092)],
    b.art('plastic', c[1], 16, 32, (a) {
      a.rect(0, 0, 16, 5, c[2]);
    }, edge: 'none'),
    axis: v3(0, 0, 1),
    sides: 5,
  );
  pbox(
    b.s,
    v3(-0.034, 0.004, -d / 2 - 0.009),
    v3(-0.022, 0.012, -d / 2 - 0.0002),
    b.mat('rubber', c[2], w: 8, h: 8),
  );
  b.hold = v3(0, th / 2, 0.03);
  b.holdRadius = 0.03;
  b.points['screen'] = v3(0, th, -0.022);
  b.points['pen'] = v3(w / 2 + 0.0034, 0.008, 0);
}
