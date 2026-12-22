/// The food's pictures ([foodTextures], spread into roomTextures),
/// painted from the owner's family-restaurant, set-meal, bento,
/// noodle, burger and home-cooking photos. Most are grey (the part's
/// colour tints it, like the bakery's): plate wood, a grilled patty, a
/// glossy glaze, rice grains, a fried egg's white, pineapple, curry,
/// fries, fried batter, lacquer, chopped onion, minced meat, a non-stick
/// pan's floor with oil, a bubbling sauce, broccoli, a lace doily, beer,
/// foam, iced coffee, a wire rack, noodles, broth, nori, simmered beef,
/// pickled ginger, lettuce, bamboo slats and a rolled omelette. A few
/// keep their own colours: shredded cabbage with carrot, miso soup, the
/// mixing bowl's ingredients, chashu, bacon, maki rolls, grilled salmon,
/// teriyaki with mayo and the menu's food photos (plates seen from above
/// on plain coloured pages: no words, prices or marks).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'bake_art.dart';
import 'bake_geo.dart' show bkHash, bkRand;
import 'pack_art.dart' show to15;
import 'skater_art.dart' show RoomTexture;

// ---------------------------------------------------------- the painter

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const _step = 1 / 8;

int _lit(int c, double v) {
  int ch(int s) {
    final a = c >> s & 255;
    final o = v < 0 ? a * (1 + v * 0.8) : a + (255 - a) * v * 0.8;
    return o.round().clamp(0, 255);
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// A picture in its own colours: [colour] says each texel's colour
/// (null: [base]), lit by [paint]'s light steps (dithered to flat steps,
/// 15-bit colour like the cheeses').
RoomTexture _cpic(
  String id,
  int w,
  int h,
  int base,
  void Function(BkPaint p) paint, {
  int? Function(int x, int y, double u, double v)? colour,
}) => RoomTexture.made(id, w, h, () {
  final p = BkPaint(w, h);
  paint(p);
  final px = Uint32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final d = (_bayer[(y & 3) * 4 + (x & 3)] / 15 - 0.5) * _step * 0.6;
      final q = ((p.l[i] + d) / _step).round() * _step;
      final c = colour?.call(x, y, (x + 0.5) / w, (y + 0.5) / h) ?? base;
      px[i] = to15(_lit(c, q.clamp(-1.0, 1.0)));
    }
  }
  return px;
});

double _n(int x, int y, double cell, int seed, {int period = 64}) =>
    bkNoise(x + 0.0, y + 0.0, cell, seed, period: period);

/// How far (u, v) is from the middle, 0 there, 1 at the picture's edge.
double _r(double u, double v) =>
    math.sqrt((u - 0.5) * (u - 0.5) + (v - 0.5) * (v - 0.5)) * 2;

// ---------------------------------------------------------- grey ones

/// Turned wood (tiled): fine grain lines wandering along u, a slow
/// mottle.
void _wood(BkPaint p) {
  p.each((x, y, _, _) {
    final w = y + _n(x, y, 8, 401, period: 4) * 3;
    final f = w / 3 - (w / 3).floorToDouble();
    return (f < 0.25 ? -0.12 : 0.02) + _n(x, y, 16, 403, period: 2) * 0.08;
  });
  p.specks(405, 1, 0.12);
}

/// A grilled patty's top (once over it): coarse minced bumps, darker
/// seared patches, the rim browned.
void _patty(BkPaint p) {
  p.each((x, y, u, v) {
    final r = _r(u, v);
    return _n(x, y, 2, 411, period: 32) * 0.3 +
        _n(x, y, 8, 413, period: 8) * 0.2 -
        (r > 0.75 ? (r - 0.75) * 1.2 : 0);
  });
  p.specks(415, 12, 0.3);
}

/// A patty's side (tiled): seared, rough.
void _pattySide(BkPaint p) {
  p.each(
    (x, y, _, _) =>
        -0.1 +
        _n(x, y, 2, 417, period: 8) * 0.3 +
        _n(x, y, 4, 419, period: 4) * 0.15,
  );
  p.specks(421, 10, 0.3);
}

/// A glossy glaze (once over it): smooth, darker toward the rim, two
/// soft highlights where the light catches it.
void _glaze(BkPaint p) {
  p.each((x, y, u, v) {
    final r = _r(u, v);
    final hi1 = (u - 0.36) * (u - 0.36) * 3 + (v - 0.3) * (v - 0.3) < 0.012;
    final hi2 = (u - 0.6) * (u - 0.6) + (v - 0.45) * (v - 0.45) * 4 < 0.004;
    return 0.02 -
        r * 0.25 +
        _n(x, y, 6, 423) * 0.08 +
        (hi1 ? 0.45 : 0) +
        (hi2 ? 0.3 : 0);
  });
}

/// Rice (tiled): grains as short lit dashes, a dark seam round each,
/// packed every way; [sesame]: black sesame seeds among them.
void Function(BkPaint p) _rice({bool sesame = false}) => (p) {
  p.each((x, y, _, _) => -0.12);
  for (var i = 0; i < 90; i++) {
    final cx = bkRand(i, 0, 431) * 32, cy = bkRand(i, 1, 431) * 32;
    final a = bkRand(i, 2, 431) * math.pi;
    for (var k = -2; k <= 2; k++) {
      final px = (cx + math.cos(a) * k * 0.8).round();
      final py = (cy + math.sin(a) * k * 0.8).round();
      p.put(px, py, k.abs() == 2 ? 0.05 : 0.22);
    }
  }
  if (sesame) {
    for (var i = 0; i < 7; i++) {
      final cx = (bkRand(i, 3, 433) * 32).round();
      final cy = (bkRand(i, 4, 433) * 32).round();
      p.put(cx, cy, -0.95);
      p.put(cx + 1, cy, -0.95);
    }
  }
};

/// A fried egg's white (once over it): smooth white, its frilled edge
/// crisp and browned.
void _eggWhite(BkPaint p) {
  p.each((x, y, u, v) {
    final r = _r(u, v) + _n(x, y, 4, 441) * 0.08;
    return r > 0.86 ? -0.35 - (r - 0.86) * 2 : 0.08 + _n(x, y, 8, 443) * 0.05;
  });
  p.specks(445, 2, 0.15);
}

/// A shiny round thing (a yolk, a tomato, a boiled egg): a soft light
/// spot up and to the left.
void _shine(BkPaint p) {
  p.each((x, y, u, v) {
    final d = (u - 0.35) * (u - 0.35) + (v - 0.3) * (v - 0.3);
    return d < 0.01 ? 0.5 : (d < 0.04 ? 0.15 : -0.05 - _r(u, v) * 0.1);
  });
}

/// A pineapple ring (once over the whole ring): fibres running out from
/// the core, the inner and outer edges darker.
void _pineapple(BkPaint p) {
  p.each((x, y, u, v) {
    final r = _r(u, v);
    final a = math.atan2(v - 0.5, u - 0.5) / (2 * math.pi) * 48;
    final f = a - a.floorToDouble();
    return (f < 0.3 ? -0.12 : 0.06) +
        (r < 0.45 ? -0.2 : 0) +
        (r > 0.9 ? -0.25 : 0) +
        _n(x, y, 4, 451) * 0.06;
  });
}

/// Thick curry sauce (tiled): glossy, lumps of meat and veg showing
/// through, a few lighter streaks.
void _curry(BkPaint p) {
  p.each((x, y, _, _) => _n(x, y, 4, 461, period: 8) * 0.14);
  for (var i = 0; i < 14; i++) {
    p.blob(bkRand(i, 0, 463) * 32, bkRand(i, 1, 463) * 32, 1.5, -0.3);
  }
  p.specks(465, 3, 0.3);
}

/// A fry (tiled round it): pale gold, a few darker crisp flecks.
void _fry(BkPaint p) {
  p.each((x, y, _, _) => _n(x, y, 3, 471, period: 4) * 0.1);
  p.specks(473, 4, -0.25);
}

/// Glossy sauce (cheese sauce, ketchup, mayo, broth's sheen; tiled):
/// soft folds and a highlight now and then.
void _gloss(BkPaint p) {
  p.each((x, y, _, _) {
    final n = _n(x, y, 4, 481, period: 4);
    return n > 0.55 ? 0.35 : n * 0.1;
  });
}

/// Fried batter (karaage, tempura, onion rings; tiled): craggy bumps,
/// deep shadows between.
void _batter(BkPaint p) {
  p.each(
    (x, y, _, _) =>
        _n(x, y, 4, 491, period: 8) * 0.35 +
        _n(x, y, 2, 493, period: 16) * 0.15,
  );
  p.specks(495, 6, 0.25);
}

/// Lacquer or glazed china (tiled): smooth and deep, a faint sheen.
void _lacquer(BkPaint p) {
  p.each((x, y, _, _) => _n(x, y, 16, 501, period: 2) * 0.06);
}

/// Chopped onion (tiled): small pale bits on darker.
void _onion(BkPaint p) {
  p.each((x, y, _, _) => -0.15);
  for (var i = 0; i < 40; i++) {
    final cx = bkRand(i, 0, 511) * 32, cy = bkRand(i, 1, 511) * 32;
    p.blob(cx, cy, 1.4 + bkRand(i, 2, 511), 0.4);
  }
  p.specks(513, 3, -0.2);
}

/// Minced meat (tiled): worms of mince pressed together, fat flecks.
void _mince(BkPaint p) {
  p.each((x, y, _, _) {
    final w = _n(x, y, 2, 521, period: 16) + _n(x, y, 4, 523, period: 8) * 0.5;
    return w.abs() < 0.12 ? -0.35 : 0.05 + w * 0.12;
  });
  p.specks(525, 4, 0.4);
}

/// A non-stick pan's floor (once over it): dark, oil gathered in glossy
/// patches, a ring of shine.
void _panFloor(BkPaint p) {
  p.each((x, y, u, v) {
    final r = _r(u, v);
    final n = _n(x, y, 10, 531);
    return (n > 0.4 ? 0.3 : 0) + (r > 0.7 && r < 0.78 ? 0.12 : 0);
  });
  p.specks(533, 1, 0.4);
}

/// A sauce bubbling with onion (tiled): bubbles with lit rims, pale
/// bits of onion.
void _sauce(BkPaint p) {
  p.each((x, y, _, _) => _n(x, y, 4, 541, period: 8) * 0.1);
  for (var i = 0; i < 18; i++) {
    final cx = bkRand(i, 0, 543) * 32, cy = bkRand(i, 1, 543) * 32;
    p.blob(cx, cy, 1.2, i.isEven ? 0.45 : -0.3);
  }
}

/// Broccoli's florets (tiled): tight round buds, dark between.
void _broccoli(BkPaint p) {
  p.each((x, y, _, _) => -0.2);
  for (var i = 0; i < 60; i++) {
    p.blob(bkRand(i, 0, 551) * 32, bkRand(i, 1, 551) * 32, 1.6, 0.3);
  }
}

/// A lace doily (once over it): rings of holes and petals, a scalloped
/// edge (the holes shadowed, never cut).
void _lace(BkPaint p) {
  p.each((x, y, u, v) {
    final r = _r(u, v);
    final a = math.atan2(v - 0.5, u - 0.5);
    final petals = math.cos(a * 24);
    if (r > 0.94 - petals.abs() * 0.04) return -0.5;
    for (final (r0, n) in const [(0.82, 36), (0.62, 24), (0.4, 16)]) {
      final f = (a / (2 * math.pi) * n) % 1;
      final dr = (r - r0).abs();
      if (dr < 0.05 && (f - 0.5).abs() < 0.25) return -0.45;
    }
    final mesh = (x + y) % 4 == 0 || (x - y + 64) % 4 == 0;
    return r > 0.18 && r < 0.3 && mesh ? -0.35 : 0.1;
  });
}

/// Beer or juice (tiled): rising bubbles in streaks.
void _beer(BkPaint p) {
  p.each((x, y, _, _) => _n(x, y, 8, 561, period: 2) * 0.08);
  p.specks(563, 3, 0.35);
}

/// A head of foam (tiled): soft bubbles.
void _foam(BkPaint p) {
  p.each((x, y, _, _) => 0.05 + _n(x, y, 2, 571, period: 8) * 0.1);
  p.specks(573, 8, -0.12);
}

/// Iced coffee's top (once over it): dark, three lit ice cubes.
void _coffeeTop(BkPaint p) {
  p.each((x, y, u, v) {
    for (final (cx, cy, s) in const [
      (0.38, 0.4, 0.13),
      (0.62, 0.55, 0.12),
      (0.42, 0.68, 0.1),
    ]) {
      if ((u - cx).abs() < s && (v - cy).abs() < s) {
        return (u - cx) + (v - cy) < -s * 0.6 ? 0.9 : 0.6;
      }
    }
    return -0.1 + _n(x, y, 6, 581) * 0.05;
  });
}

/// A wire rack (tiled): a grid of bright wires, dark between.
void _rack(BkPaint p) {
  p.each((x, y, _, _) => x % 4 == 0 || y % 8 == 0 ? 0.35 : -0.75);
}

/// Noodles (tiled): wavy strands side by side, dark between.
void _noodles(BkPaint p) {
  p.each((x, y, _, _) {
    final w = y + math.sin(x * 0.5 + (y ~/ 4) * 1.7) * 1.5;
    final f = w / 3 - (w / 3).floorToDouble();
    return f < 0.3 ? -0.4 : 0.1 + _n(x, y, 4, 591, period: 8) * 0.05;
  });
}

/// Broth (tiled): a glossy clear soup, little rounds of fat on it.
void _broth(BkPaint p) {
  p.each((x, y, _, _) => _n(x, y, 8, 601, period: 4) * 0.08);
  for (var i = 0; i < 10; i++) {
    final cx = bkRand(i, 0, 603) * 32, cy = bkRand(i, 1, 603) * 32;
    p.blob(cx, cy, 1 + bkRand(i, 2, 603) * 1.5, 0.35);
  }
}

/// Nori (tiled): very dark, a faint papery fleck.
void _nori(BkPaint p) {
  p.each((x, y, _, _) => -0.3 + _n(x, y, 2, 611, period: 16) * 0.12);
  p.specks(613, 4, 0.2);
}

/// Beef simmered thin (tiled): folds of thin slices, fat streaks, a
/// glossy sauce.
void _beef(BkPaint p) {
  p.each((x, y, _, _) {
    final f = _n(x, y, 4, 621, period: 8);
    return f.abs() < 0.08 ? -0.45 : f * 0.25;
  });
  p.specks(623, 5, 0.4);
}

/// Pickled ginger strands (tiled): thin bright strands, darker gaps.
void _ginger(BkPaint p) {
  p.each((x, y, _, _) {
    final w = x + math.sin(y * 0.4) * 2;
    return (w ~/ 2).isEven ? 0.15 : -0.2;
  });
}

/// Lettuce (tiled): ruffles and pale veins.
void _lettuce(BkPaint p) {
  p.each((x, y, _, _) {
    final n = _n(x, y, 4, 631, period: 8);
    final vein = ((x + y ~/ 2) % 11 == 0) ? 0.35 : 0.0;
    return n * 0.25 + vein;
  });
}

/// Bamboo slats (tiled): rows of slats, a dark gap between each.
void _slats(BkPaint p) {
  p.each((x, y, _, _) {
    if (x % 4 == 3) return -0.5;
    return (x % 4 == 0 ? 0.12 : 0) + _n(x, y, 8, 641, period: 2) * 0.06;
  });
}

/// A rolled omelette's cut side (tiled): thin layers.
void _tamago(BkPaint p) {
  p.each((x, y, _, _) => y % 4 == 0 ? -0.25 : 0.06);
}

// --------------------------------------------------------- own colours

const _cabbage = 0xFFE8EED0, _carrot = 0xFFF0802A, _leaf = 0xFF8CC050;

/// Shredded cabbage with carrot (tiled): fine pale strands, orange
/// carrot strands and green edges among them.
RoomTexture _salad(String id) => _cpic(
  id,
  32,
  32,
  _cabbage,
  (p) {
    p.each((x, y, _, _) => _n(x, y, 2, 651, period: 16) * 0.25);
    p.specks(653, 10, -0.3);
  },
  colour: (x, y, _, _) {
    // (Thin strands, a few texels long, running one way.)
    final carrot =
        (x - 2 * y + 640) % 13 == 0 && _n(x, y, 3, 655, period: 16) > 0.15;
    final leaf = (x + 3 * y) % 17 == 0 && _n(x, y, 4, 657, period: 8) > 0.35;
    if (carrot) return _carrot;
    if (leaf) return _leaf;
    return null;
  },
);

const _miso = 0xFFC89A56, _misoPale = 0xFFE2C48A, _onionGreen = 0xFF5AA040;
const _tofu = 0xFFF4F0E2, _wakame = 0xFF2E4A22;

/// Miso soup seen from above (once over it): cloudy miso settling in
/// paler swirls, cubes of tofu, wakame and green onion rings.
RoomTexture _misoTop(String id) => _cpic(
  id,
  64,
  64,
  _miso,
  (p) {
    p.each((x, y, u, v) => _n(x, y, 6, 661) * 0.1 - _r(u, v) * 0.08);
  },
  colour: (x, y, u, v) {
    for (final (cx, cy) in const [(0.32, 0.4), (0.6, 0.62), (0.66, 0.32)]) {
      if ((u - cx).abs() < 0.06 && (v - cy).abs() < 0.06) return _tofu;
    }
    for (final (cx, cy) in const [(0.45, 0.66), (0.3, 0.6)]) {
      final d = (u - cx) * (u - cx) * 2 + (v - cy) * (v - cy);
      if (d < 0.006 + _n(x, y, 3, 663) * 0.003) return _wakame;
    }
    for (final (cx, cy) in const [
      (0.5, 0.42),
      (0.42, 0.28),
      (0.7, 0.48),
      (0.55, 0.78),
      (0.25, 0.48),
      (0.78, 0.66),
    ]) {
      final d = math.sqrt((u - cx) * (u - cx) + (v - cy) * (v - cy));
      if (d > 0.018 && d < 0.034) return _onionGreen;
    }
    return _n(x, y, 8, 665) > 0.25 ? _misoPale : null;
  },
);

const _beefRaw = 0xFFC0404A, _crumbC = 0xFFE8D6A6;
const _onionC = 0xFFF2EEDC, _milk = 0xFFF6F4EC;

/// The mixing bowl's ingredients under the heaps (once over them): beef
/// mince all over, a white pool of milk, crumbs at the back, onion at
/// the front.
RoomTexture _mixBase(String id) => _cpic(
  id,
  64,
  64,
  _beefRaw,
  _mince,
  colour: (x, y, u, v) {
    if ((u - 0.25) * (u - 0.25) + (v - 0.38) * (v - 0.38) < 0.018) {
      return _milk;
    }
    if (v < 0.3 && bkHash(x, y, 671) % 3 == 0) return _crumbC;
    if (v > 0.7 && u > 0.5 && bkHash(x, y, 673) % 3 == 0) return _onionC;
    return null;
  },
);

/// Chashu, a round slice seen from above (once over it): pink meat
/// with a browned rind round it and a ring of fat inside that.
RoomTexture _chashu(String id) => _cpic(
  id,
  32,
  32,
  0xFFD89A84,
  (p) => p.each((x, y, u, v) => _n(x, y, 3, 681, period: 32) * 0.12),
  colour: (x, y, u, v) {
    final r = _r(u, v) + _n(x, y, 4, 683) * 0.06;
    if (r > 0.88) return 0xFF8A4A26;
    if (r > 0.74) return 0xFFF4E4D0;
    return null;
  },
);

/// Bacon (tiled along it): red meat with pale fat stripes, browned.
RoomTexture _bacon(String id) => _cpic(
  id,
  32,
  32,
  0xFFB0402C,
  (p) => p.each((x, y, _, _) => _n(x, y, 4, 691, period: 8) * 0.18),
  colour: (x, y, _, _) {
    final w = y + _n(x, y, 6, 693, period: 4) * 3;
    return (w ~/ 5) % 3 == 0 ? 0xFFF0D0B0 : null;
  },
);

/// A maki roll's cut top (once over it): a dark nori ring, white rice
/// inside, salmon, cucumber and avocado in the middle.
RoomTexture _maki(String id) => _cpic(
  id,
  32,
  32,
  0xFFF6F2E8,
  (p) => p.each((x, y, _, _) => bkHash(x, y, 701) % 5 == 0 ? -0.15 : 0.05),
  colour: (x, y, u, v) {
    final r = _r(u, v);
    if (r > 0.9) return 0xFF1C2218;
    if (r < 0.32) {
      if (u < 0.5 && v < 0.55) return 0xFFF07850;
      if (u >= 0.5) return 0xFF6AA840;
      return 0xFFC8D870;
    }
    return null;
  },
);

/// Grilled salmon (tiled): pink flakes in bands, a browned edge.
RoomTexture _salmon(String id) => _cpic(
  id,
  32,
  32,
  0xFFF08A6A,
  (p) => p.each((x, y, _, _) => (x ~/ 3).isEven ? 0.08 : -0.08),
  colour: (x, y, _, _) =>
      _n(x, y, 6, 711, period: 4) > 0.45 ? 0xFFB05A3A : null,
);

/// Teriyaki chicken with mayo (once over it): glossy dark pieces, a
/// zigzag of mayo across them and sesame.
RoomTexture _teriyaki(String id) => _cpic(
  id,
  48,
  48,
  0xFF6A3418,
  (p) {
    p.each((x, y, _, _) => _n(x, y, 4, 721) * 0.3);
    p.specks(723, 4, 0.4);
  },
  colour: (x, y, u, v) {
    final z = (v * 6 + (u * 12 % 2 < 1 ? u * 12 % 1 : 1 - u * 12 % 1) * 0.6);
    if ((z - z.floorToDouble()) < 0.12) return 0xFFF4EEDC;
    if (bkHash(x, y, 725) % 60 == 0) return 0xFFF6F0E0;
    return null;
  },
);

/// A boiled egg's cut face (once over it): white round a jammy orange
/// yolk, a darker ring where the yolk sets.
RoomTexture _eggCut(String id) => _cpic(
  id,
  32,
  32,
  0xFFF8F4EA,
  (p) => p.each((x, y, u, v) => _r(u, v) > 0.9 ? -0.15 : 0.02),
  colour: (x, y, u, v) {
    final r = _r(u, v);
    if (r < 0.42) return 0xFFF08A1E;
    if (r < 0.52) return 0xFFF2B848;
    return null;
  },
);

/// A slice of fish cake (once over it): white, a pink rim.
RoomTexture _kamaboko(String id) => _cpic(
  id,
  32,
  32,
  0xFFF8F4F0,
  (p) => p.each((x, y, _, _) => _n(x, y, 8, 731) * 0.05),
  colour: (x, y, u, v) => _r(u, v) > 0.78 ? 0xFFF07890 : null,
);

// ------------------------------------------------------------ the menu

/// A little painter for the menu's food photos.
class _Page {
  _Page(this.w, this.h, int bg)
    : px = Uint32List(w * h)..fillRange(0, w * h, bg);
  final int w, h;
  final Uint32List px;

  void put(int x, int y, int c) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    px[y * w + x] = c;
  }

  /// A filled rectangle of [c].
  void rect(int x0, int y0, int rw, int rh, int c, [double shade = 0]) {
    for (var y = y0; y < y0 + rh; y++) {
      for (var x = x0; x < x0 + rw; x++) {
        put(x, y, _lit(c, shade + _n(x, y, 6, 731) * 0.05));
      }
    }
  }

  /// A filled ellipse round ([cx], [cy]), [rx] × [ry], of [c], shaded
  /// toward its lower right, its rim darker, [tex] (-1..1) over it.
  void oval(
    double cx,
    double cy,
    double rx,
    double ry,
    int c, {
    double Function(int x, int y)? tex,
    double rim = 0.25,
  }) {
    for (var y = (cy - ry).floor(); y <= (cy + ry).ceil(); y++) {
      for (var x = (cx - rx).floor(); x <= (cx + rx).ceil(); x++) {
        final dx = (x - cx) / rx, dy = (y - cy) / ry;
        final d = dx * dx + dy * dy;
        if (d > 1) continue;
        final l =
            (tex?.call(x, y) ?? 0) - (d > 0.75 ? rim : 0) - (dx + dy) * 0.08;
        put(x, y, _lit(c, l.clamp(-1.0, 1.0)));
      }
    }
  }
}

const _woodC = 0xFFB0642E, _pattyC = 0xFF5A3420, _glazeC = 0xFF4A1E14;
const _riceC = 0xFFF6F4EC, _yolk = 0xFFF4A020, _whiteC = 0xFFFAF8F0;
const _cutlet = 0xFFC8822E, _curryC = 0xFF7A4418, _pine = 0xFFF2C840;
const _cheeseC = 0xFFF6D060, _tomato = 0xFFE0281E;

/// One plate seen from above at ([cx], [cy]), [s] texels across: the
/// wooden plate, rice, salad with a tomato, and the patty with
/// [topping] (0 glazed, 1 egg, 2 pineapple, 3 cutlet, 4 curry, 5
/// cheese).
void _plate(_Page g, double cx, double cy, double s, int topping) {
  final r = s / 2;
  g.oval(cx + r * 0.06, cy + r * 0.08, r, r * 0.9, 0xFF2A1A12, rim: 0);
  g.oval(cx, cy, r, r * 0.9, _woodC, tex: (x, y) => _n(x, y, 3, 741) * 0.1);
  g.oval(cx, cy, r * 0.82, r * 0.72, _woodC, tex: (x, y) => 0.08, rim: 0.05);
  g.oval(
    cx + r * 0.35,
    cy,
    r * 0.36,
    r * 0.42,
    _riceC,
    tex: (x, y) => bkHash(x, y, 743) % 4 == 0 ? -0.15 : 0.05,
  );
  g.oval(
    cx - r * 0.3,
    cy - r * 0.35,
    r * 0.3,
    r * 0.22,
    _cabbage,
    tex: (x, y) => bkHash(x, y, 745) % 3 == 0 ? -0.2 : 0,
  );
  for (var i = 0; i < 6; i++) {
    g.put(
      (cx - r * 0.42 + bkRand(i, 0, 747) * r * 0.25).round(),
      (cy - r * 0.42 + bkRand(i, 1, 747) * r * 0.15).round(),
      _carrot,
    );
  }
  g.oval(cx - r * 0.28, cy - r * 0.4, r * 0.08, r * 0.07, _tomato);
  final px = cx - r * 0.25, py = cy + r * 0.22;
  if (topping == 3) {
    g.oval(
      px,
      py,
      r * 0.42,
      r * 0.32,
      _cutlet,
      tex: (x, y) => _n(x, y, 2, 749) * 0.35,
    );
    return;
  }
  g.oval(
    px,
    py,
    r * 0.38,
    r * 0.28,
    _pattyC,
    tex: (x, y) => _n(x, y, 2, 751) * 0.25,
  );
  switch (topping) {
    case 0:
      g.oval(
        px,
        py,
        r * 0.3,
        r * 0.21,
        _glazeC,
        tex: (x, y) => _n(x, y, 3, 753) > 0.5 ? 0.5 : 0,
      );
    case 1:
      g.oval(px, py, r * 0.27, r * 0.22, _whiteC, rim: 0.3);
      g.oval(px + 1, py, r * 0.11, r * 0.1, _yolk);
    case 2:
      for (var i = 0; i < 3; i++) {
        g.oval(px - r * 0.2 + i * r * 0.2, py, r * 0.1, r * 0.15, _pine);
      }
    case 4:
      g.oval(
        px + r * 0.1,
        py + r * 0.05,
        r * 0.45,
        r * 0.3,
        _curryC,
        tex: (x, y) => _n(x, y, 2, 755) * 0.2,
      );
    case 5:
      for (final dy in [-0.06, 0.06]) {
        g.rect(
          (px - r * 0.25).round(),
          (py + r * dy).round(),
          (r * 0.5).round(),
          math.max(1, (r * 0.08).round()),
          _cheeseC,
        );
      }
  }
}

/// A photo panel: a warm table under the food, a pale frame round it.
void _photo(_Page g, int x0, int y0, int w, int h, void Function() food) {
  g.rect(x0 - 1, y0 - 1, w + 2, h + 2, 0xFFF4EEE0);
  for (var y = y0; y < y0 + h; y++) {
    for (var x = x0; x < x0 + w; x++) {
      g.put(x, y, _lit(0xFF8A5A34, _n(x, y * 4, 6, 761) * 0.15 - 0.1));
    }
  }
  final keep = Uint32List.fromList(g.px);
  food();
  for (var y = 0; y < g.h; y++) {
    for (var x = 0; x < g.w; x++) {
      if (x < x0 || x >= x0 + w || y < y0 || y >= y0 + h) {
        g.px[y * g.w + x] = keep[y * g.w + x];
      }
    }
  }
}

/// The menu's pages (96 × 128 texels over a 220 × 300 mm page): the
/// left one dark with a big photo and two small, the right one warm
/// with four photos and a small soup. Plain colour bars stand where a
/// menu has its headings: no words.
RoomTexture _menu(String id, int spread, bool left) =>
    RoomTexture.made(id, 96, 128, () {
      final g = _Page(96, 128, left ? 0xFF201C1A : 0xFFE8D4A8);
      for (var i = 0; i < g.px.length; i++) {
        g.px[i] = _lit(g.px[i], _n(i % 96, i ~/ 96, 12, 771) * 0.04);
      }
      if (left) {
        g.rect(6, 8, 40, 4, spread == 0 ? 0xFFE07A20 : 0xFFC8282C);
        _photo(
          g,
          6,
          18,
          84,
          70,
          () => _plate(g, 48, 54, 82, spread == 0 ? 3 : 4),
        );
        _photo(g, 6, 96, 40, 26, () => _plate(g, 26, 109, 34, 0));
        _photo(g, 50, 96, 40, 26, () => _plate(g, 70, 109, 34, 1));
      } else {
        g.rect(6, 6, 30, 3, spread == 0 ? 0xFF8A3A1E : 0xFF2E5A30);
        final tops = spread == 0 ? [1, 0, 2, 5] : [2, 5, 3, 0];
        for (final (i, t) in tops.indexed) {
          final x = 6 + (i % 2) * 44, y = 14 + (i ~/ 2) * 50;
          _photo(g, x, y, 40, 40, () => _plate(g, x + 20.0, y + 20.0, 38, t));
        }
        _photo(g, 6, 114, 20, 10, () {
          g.oval(16, 119, 7, 4, 0xFF1A1414);
          g.oval(16, 119, 5, 3, _miso);
        });
        g.rect(32, 117, 22, 3, 0xFF8A3A1E);
      }
      return Uint32List.fromList([for (final c in g.px) to15(c)]);
    });

// ------------------------------------------------------------- the set

/// The food's pictures, by id.
final foodTextures = <String, RoomTexture>{
  'fd_wood': bkPic('fd_wood', 32, 32, 0xD8, _wood),
  'fd_patty': bkPic('fd_patty', 64, 64, 0xD0, _patty),
  'fd_pattySide': bkPic('fd_pattySide', 16, 16, 0xD0, _pattySide),
  'fd_glaze': bkPic('fd_glaze', 64, 64, 0xD0, _glaze),
  'fd_rice': bkPic('fd_rice', 32, 32, 0xE8, _rice()),
  'fd_riceSesame': bkPic('fd_riceSesame', 32, 32, 0xE8, _rice(sesame: true)),
  'fd_eggWhite': bkPic('fd_eggWhite', 48, 48, 0xE8, _eggWhite),
  'fd_shine': bkPic('fd_shine', 16, 16, 0xE0, _shine),
  'fd_pineapple': bkPic('fd_pineapple', 32, 32, 0xE0, _pineapple),
  'fd_curry': bkPic('fd_curry', 32, 32, 0xD8, _curry),
  'fd_fry': bkPic('fd_fry', 16, 16, 0xE0, _fry),
  'fd_gloss': bkPic('fd_gloss', 16, 16, 0xE0, _gloss),
  'fd_batter': bkPic('fd_batter', 32, 32, 0xD8, _batter),
  'fd_lacquer': bkPic('fd_lacquer', 32, 32, 0xE0, _lacquer),
  'fd_onion': bkPic('fd_onion', 32, 32, 0xE0, _onion),
  'fd_mince': bkPic('fd_mince', 32, 32, 0xE0, _mince),
  'fd_panFloor': bkPic('fd_panFloor', 64, 64, 0xD0, _panFloor),
  'fd_sauce': bkPic('fd_sauce', 32, 32, 0xD8, _sauce),
  'fd_broccoli': bkPic('fd_broccoli', 32, 32, 0xD8, _broccoli),
  'fd_lace': bkPic('fd_lace', 96, 96, 0xE8, _lace),
  'fd_beer': bkPic('fd_beer', 16, 16, 0xE0, _beer),
  'fd_foam': bkPic('fd_foam', 16, 16, 0xE8, _foam),
  'fd_coffeeTop': bkPic('fd_coffeeTop', 32, 32, 0xD0, _coffeeTop),
  'fd_rack': bkPic('fd_rack', 16, 16, 0xD0, _rack),
  'fd_noodles': bkPic('fd_noodles', 32, 32, 0xE0, _noodles),
  'fd_broth': bkPic('fd_broth', 32, 32, 0xD8, _broth),
  'fd_nori': bkPic('fd_nori', 16, 16, 0xD0, _nori),
  'fd_beef': bkPic('fd_beef', 32, 32, 0xD8, _beef),
  'fd_ginger': bkPic('fd_ginger', 16, 16, 0xE0, _ginger),
  'fd_lettuce': bkPic('fd_lettuce', 32, 32, 0xD8, _lettuce),
  'fd_slats': bkPic('fd_slats', 32, 32, 0xD8, _slats),
  'fd_tamago': bkPic('fd_tamago', 16, 16, 0xE0, _tamago),
  'fd_salad': _salad('fd_salad'),
  'fd_miso': _misoTop('fd_miso'),
  'fd_mixBase': _mixBase('fd_mixBase'),
  'fd_chashu': _chashu('fd_chashu'),
  'fd_bacon': _bacon('fd_bacon'),
  'fd_maki': _maki('fd_maki'),
  'fd_salmon': _salmon('fd_salmon'),
  'fd_teriyaki': _teriyaki('fd_teriyaki'),
  'fd_eggCut': _eggCut('fd_eggCut'),
  'fd_kamaboko': _kamaboko('fd_kamaboko'),
  'fd_menuL1': _menu('fd_menuL1', 0, true),
  'fd_menuR1': _menu('fd_menuR1', 0, false),
  'fd_menuL2': _menu('fd_menuL2', 1, true),
  'fd_menuR2': _menu('fd_menuR2', 1, false),
};
