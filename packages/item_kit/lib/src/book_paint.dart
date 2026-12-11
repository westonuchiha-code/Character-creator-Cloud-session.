part of 'paint.dart';

/// The page's regions for books.
abstract final class BAtlas {
  static const front = Tex(0, 0, 128, 128);
  static const back = Tex(128, 0, 128, 128);
  static const spine = Tex(0, 128, 32, 96);

  /// A page block's edge: stripes of sheets across its thickness (u).
  static const edge = Tex(32, 128, 64, 64);

  static Tex _sw(int i) => Tex(i * 16.0, 224, 16, 16);
  static final coverFlat = _sw(0),
      inner = _sw(1),
      metal = _sw(2),
      band = _sw(3),
      spineFlat = _sw(4),
      pagesFlat = _sw(5),
      dark = _sw(6);
}

/// Our made-up lettering: blocks of lines that look like words from a
/// distance and say nothing. [w] by [h] texels from ([x0], [y0]).
void _glyphs(_Page p, int x0, int y0, int w, int h, int color, int seed) {
  var x = x0, i = 0;
  while (true) {
    final gw = 3 + (_hash(i, 1, seed) * 4).floor();
    if (x + gw > x0 + w) break;
    final kind = (_hash(i, 2, seed) * 4).floor();
    for (var gy = 0; gy < h; gy++) {
      for (var gx = 0; gx < gw; gx++) {
        final edge = gx == 0 || gx == gw - 1 || gy == 0 || gy == h - 1;
        final mid = gy == h ~/ 2;
        final on = switch (kind) {
          0 => edge,
          1 => gx == 0 || mid || gy == 0,
          2 => gx == gw - 1 || mid || gy == h - 1,
          _ => gx == 0 || gx == gw - 1 || mid,
        };
        if (on) p.set(x + gx, y0 + gy, color);
      }
    }
    x += gw + 2;
    i++;
    if (_hash(i, 3, seed) < 0.18) x += 3;
  }
}

/// The same lettering running down: blocks [w] wide, stacked.
void _glyphsDown(_Page p, int x0, int y0, int w, int h, int color, int seed) {
  var y = y0, i = 0;
  while (true) {
    final gh = 3 + (_hash(i, 4, seed) * 4).floor();
    if (y + gh > y0 + h) break;
    final kind = (_hash(i, 5, seed) * 3).floor();
    for (var gy = 0; gy < gh; gy++) {
      for (var gx = 0; gx < w; gx++) {
        final edge = gx == 0 || gx == w - 1 || gy == 0 || gy == gh - 1;
        final on = switch (kind) {
          0 => edge,
          1 => gy == 0 || gy == gh - 1 || gx == w ~/ 2,
          _ => gx == 0 || gx == w - 1 || gy == gh ~/ 2,
        };
        if (on) p.set(x0 + gx, y0 + (y - y0) + gy, color);
      }
    }
    y += gh + 2;
    i++;
  }
}

void _rect(_Page p, int x0, int y0, int w, int h, int c) {
  for (var y = y0; y < y0 + h; y++) {
    for (var x = x0; x < x0 + w; x++) {
      p.set(x, y, c);
    }
  }
}

/// Region [t] painted as the cover material [material] in colour [base].
void _coverTexture(_Page p, Tex t, String material, int base, int seed) {
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  for (var y = 0; y < t.h; y++) {
    for (var x = 0; x < t.w; x++) {
      final gx = x0 + x, gy = y0 + y;
      final n = _noise(gx, gy, seed, cell: 6);
      final c = switch (material) {
        'cloth' => shade(
          base,
          0.93 +
              0.05 * n +
              ((gx % 3 == 0) ? -0.05 : 0) +
              ((gy % 3 == 0) ? -0.04 : 0) +
              ((gx + gy) % 2 == 0 ? 0.02 : 0),
        ),
        'leather' => () {
          final m = _noise(gx, gy, seed + 1, cell: 3) * 0.4 + n * 0.6;
          var c = shade(base, 0.74 + 0.38 * m);
          if (m < 0.32 && _dither(gx, gy, 0.5)) c = shade(c, 0.82);
          return c;
        }(),
        'paper' => shade(base, 0.97 + 0.05 * n),
        _ => () {
          // Glossy card: smooth, with a slanting shine.
          final s = (gx * 2 + gy) % 90;
          var c = shade(base, 1.0 + 0.02 * n);
          if (s < 9) c = mix(c, 0xFFFFFFFF, 0.16 - s * 0.012);
          return c;
        }(),
      };
      p.set(gx, gy, c);
    }
  }
}

/// Scuffs, rubbed edges and dark scratches on region [t] ([wear] 0..1).
void _wearOut(_Page p, Tex t, double wear, int seed, int paper) {
  if (wear <= 0) return;
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  final w = t.w.toInt(), h = t.h.toInt();
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final d = math.min(math.min(x, y), math.min(w - 1 - x, h - 1 - y));
      final corner = math.min(x, w - 1 - x) + math.min(y, h - 1 - y);
      final prob =
          wear * (0.85 * math.exp(-d / 5) + 0.9 * math.exp(-corner / 7) + 0.06);
      final r = _hash(x0 + x, y0 + y, seed + 11);
      final gx = x0 + x, gy = y0 + y;
      if (r < prob * 0.55) {
        p.set(gx, gy, mix(p.get(gx, gy), paper, 0.6));
      } else if (_hash(gx, gy, seed + 13) < wear * 0.035) {
        p.set(gx, gy, shade(p.get(gx, gy), 0.68));
      }
    }
  }
}

/// The front cover's art: a title band with made-up lettering.
void _frontArt(_Page p, Tex t, int accent, int ink, int seed) {
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  final bx = x0 + 12, bw = 104;
  _rect(p, bx, y0 + 14, bw, 36, shade(accent, 0.7));
  _rect(p, bx + 2, y0 + 16, bw - 4, 32, accent);
  _glyphs(p, bx + 8, y0 + 22, bw - 16, 7, ink, seed);
  _glyphs(p, bx + 20, y0 + 34, bw - 40, 7, ink, seed + 5);
}

/// The back cover: a few lines of blurb.
void _backArt(_Page p, Tex t, int accent, int ink, int seed) {
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  for (var i = 0; i < 5; i++) {
    final w = i == 4 ? 48 : 90;
    _glyphs(p, x0 + 16, y0 + 20 + i * 10, w, 4, ink, seed + i);
  }
  _rect(p, x0 + 16, y0 + 96, 34, 14, accent);
}

/// The spine: accent bands, made-up lettering running down it, staples
/// or stitches.
void _spineArt(
  _Page p,
  Tex t,
  String spine,
  int accent,
  int ink,
  int metal,
  int cover,
  int seed,
) {
  final x0 = t.x.toInt(), y0 = t.y.toInt(), w = t.w.toInt(), h = t.h.toInt();
  _rect(p, x0, y0 + 5, w, 5, accent);
  _rect(p, x0, y0 + h - 10, w, 5, accent);
  final lw = math.max(4, w ~/ 2);
  _glyphsDown(p, x0 + (w - lw) ~/ 2, y0 + 16, lw, h - 34, ink, seed);
  if (spine == 'stapled') {
    for (final y in [20, h - 28]) {
      _rect(p, x0 + w ~/ 2 - 1, y0 + y, 3, 8, metal);
      _rect(p, x0 + w ~/ 2, y0 + y + 1, 1, 6, shade(metal, 0.7));
    }
  } else if (spine == 'stitched') {
    for (var y = 12; y < h - 12; y += 7) {
      _rect(p, x0 + w ~/ 2 - 1, y0 + y, 2, 4, mix(cover, 0xFFF4EFE2, 0.8));
    }
  }
}

/// A page block's edge: [t] is sheets across its thickness.
void _edgeTexture(
  _Page p,
  Tex t,
  String edges,
  int pages,
  int metal,
  double wear,
  int seed,
) {
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  final base = switch (edges) {
    'white' => mix(pages, 0xFFFFFFFF, 0.55),
    'aged' => mix(shade(pages, 0.82), 0xFF8A6A3A, 0.3),
    'gilded' => metal,
    _ => pages,
  };
  for (var y = 0; y < t.h; y++) {
    for (var x = 0; x < t.w; x++) {
      final gx = x0 + x, gy = y0 + y;
      final n = _noise(gx, gy, seed + 3, cell: 8);
      var c = shade(base, 0.94 + 0.08 * n);
      if (x % 3 == 0) c = shade(c, 0.86);
      if (edges == 'aged') {
        final b = _noise(gx, gy, seed + 7, cell: 9);
        if (b > 0.6) c = mix(c, 0xFF7A5028, (b - 0.6) * 1.3);
      } else if (edges == 'gilded') {
        if (x % 3 == 0) c = shade(base, 0.8);
        if ((x + y ~/ 2) % 11 < 2) c = mix(c, 0xFFFFFFFF, 0.28);
      }
      if (wear > 0) c = mix(c, 0xFF8A7048, wear * 0.3 * n);
      p.set(gx, gy, c);
    }
  }
}

/// A book's page: both covers, the spine, the page edges and swatches.
Uint32List paintBookPage(GameItemDesign d, int scale) {
  final p = _blank();
  final spec = bookOf(d);
  final seed = 3 + bookSpecs.indexWhere((b) => b.id == spec.id) * 17;
  final cover = _col(d, 'bookCover'), accent = _col(d, 'bookAccent');
  final ink = _col(d, 'bookInk'), pages = _col(d, 'bookPages');
  final metal = _col(d, 'bookMetal');
  final material = d.part('bookMaterial', 'cloth');
  final spine = d.part('bookSpine', 'flat');
  final wear = ItemKit.slider('bookWear')!.valueIn(d);
  final paper = mix(pages, 0xFFFFFFFF, 0.2);

  for (final t in [BAtlas.front, BAtlas.back, BAtlas.spine]) {
    _coverTexture(p, t, material, cover, seed);
  }
  _frontArt(p, BAtlas.front, accent, ink, seed);
  _backArt(p, BAtlas.back, accent, ink, seed + 40);
  _spineArt(p, BAtlas.spine, spine, accent, ink, metal, cover, seed + 80);
  for (final t in [BAtlas.front, BAtlas.back, BAtlas.spine]) {
    _wearOut(p, t, wear, seed, paper);
  }
  _edgeTexture(
    p,
    BAtlas.edge,
    d.part('bookEdges', 'cream'),
    pages,
    metal,
    wear,
    seed,
  );

  final flat = switch (material) {
    'leather' => shade(cover, 0.8),
    'glossy' => cover,
    _ => shade(cover, 0.94),
  };
  p.fill(BAtlas.coverFlat, flat);
  p.fill(BAtlas.inner, mix(cover, pages, 0.62));
  p.fill(BAtlas.metal, metal);
  p.fill(BAtlas.band, shade(accent, 0.95));
  p.fill(BAtlas.spineFlat, shade(flat, 0.95));
  p.fill(BAtlas.pagesFlat, pages);
  p.fill(BAtlas.dark, 0xFF26262B);
  return _scaled(p, scale);
}
