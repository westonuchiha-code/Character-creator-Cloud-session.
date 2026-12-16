/// The bakery's pictures ([bakeryTextures], spread into roomTextures),
/// painted from the owner's bakery photos: egg-washed crust (glossy,
/// lighter where the light catches the dome), a bread's crumb (air
/// holes), laminated layers (croissants, danishes, the kouign-amann's
/// sides), fried panko (curry bread), a melon pan's crackled sugar crust,
/// powdered sugar, a sesame patch, cream, custard, cheese with browned
/// spots, sausage skin, a scone's craggy top, a crepe's lacy top, a dried
/// orange slice, wicker, paper and the rack's metal. Every picture is
/// grey: the part's colour tints it.
library;

import 'dart:math' as math;

import 'bake_art.dart';
import 'bake_geo.dart' show bkHash, bkRand;
import 'skater_art.dart' show RoomTexture;

/// Crust (tiled): smooth, a slow mottle and a few pores.
void _crust(BkPaint p) {
  p.each((x, y, _, _) => bkNoise(x + 0.0, y + 0.0, 8, 201, period: 4) * 0.12);
  p.specks(203, 3, 0.18);
}

/// An egg-washed dome seen from above (once over it): lighter in the
/// middle where it shines, darker toward the rim, a few blisters.
void _crustTop(BkPaint p) {
  p.each((x, y, u, v) {
    final r = math.sqrt((u - 0.5) * (u - 0.5) + (v - 0.5) * (v - 0.5)) * 2;
    final shine = (u - 0.38) * (u - 0.38) + (v - 0.36) * (v - 0.36) < 0.02
        ? 0.22
        : 0.0;
    return 0.08 - r * 0.3 + shine + bkNoise(x + 0.0, y + 0.0, 7, 205) * 0.1;
  });
  p.specks(207, 2, 0.2);
}

/// A bread's crumb (tiled): pale, air holes of a few sizes.
void _crumb(BkPaint p) {
  p.each(
    (x, y, _, _) => 0.06 + bkNoise(x + 0.0, y + 0.0, 4, 211, period: 8) * 0.06,
  );
  for (var i = 0; i < 26; i++) {
    final cx = bkRand(i, 0, 213) * 32, cy = bkRand(i, 1, 213) * 32;
    final r = 0.8 + bkRand(i, 2, 213) * 1.6;
    p.blob(cx, cy, r, -0.15);
    p.blob(cx + 32, cy, r, -0.15);
    p.blob(cx, cy + 32, r, -0.15);
  }
}

/// Laminated layers (tiled; u along the pastry, v round it): thin
/// light and dark bands round it, wavy, a flake lifted here and there.
void _flaky(BkPaint p) {
  p.each((x, y, _, _) {
    final w =
        y +
        math.sin(x * 0.4) * 1.2 +
        bkNoise(x + 0.0, y + 0.0, 4, 221, period: 8) * 1.5;
    final f = w / 4 - (w / 4).floorToDouble();
    return f < 0.25 ? -0.3 : (f < 0.5 ? 0.16 : 0.0);
  });
  p.specks(223, 3, 0.2);
}

/// Fried panko crumbs (tiled): bumpy, high contrast.
void _panko(BkPaint p) {
  p.each((x, y, _, _) => bkNoise(x + 0.0, y + 0.0, 2, 231, period: 16) * 0.32);
  p.specks(233, 22, 0.3);
}

/// Powdered sugar (tiled): white with soft drifts and a few bare spots.
void _sugar(BkPaint p) {
  p.each(
    (x, y, _, _) => 0.1 + bkNoise(x + 0.0, y + 0.0, 4, 241, period: 4) * 0.08,
  );
  p.specks(243, 6, -0.25);
}

/// A melon pan's crust (once over it): sugared cookie crust scored in
/// a diamond grid (dark grooves, lit edges), sparkling sugar.
void _melon(BkPaint p) {
  p.each((x, y, u, v) {
    final a = (u + v) * 7, b = (u - v) * 7;
    final fa = a - a.floorToDouble(), fb = b - b.floorToDouble();
    final d = math.min(math.min(fa, 1 - fa), math.min(fb, 1 - fb));
    final r = math.sqrt((u - 0.5) * (u - 0.5) + (v - 0.5) * (v - 0.5)) * 2;
    return (d < 0.06
            ? -0.55
            : d < 0.11
            ? 0.18
            : 0.05) -
        r * 0.15;
  });
  p.specks(251, 8, 0.25);
}

/// Smooth cream or custard (tiled): a soft swirl.
void _cream(BkPaint p) {
  p.each((x, y, _, _) => bkNoise(x + 0.0, y + 0.0, 4, 261, period: 4) * 0.08);
}

/// A sesame patch (tiled): pale seeds close together, dark gaps.
void _sesame(BkPaint p) {
  p.each((x, y, _, _) => -0.45);
  for (var i = 0; i < 24; i++) {
    final cx = bkRand(i, 0, 271) * 16, cy = bkRand(i, 1, 271) * 16;
    final a = bkRand(i, 2, 271) * math.pi;
    for (var k = -2; k <= 2; k++) {
      for (var j = -1; j <= 1; j++) {
        final px = (cx + math.cos(a) * k * 0.7 - math.sin(a) * j * 0.6).round();
        final py = (cy + math.sin(a) * k * 0.7 + math.cos(a) * j * 0.6).round();
        p.put(px, py, j == 0 ? 0.25 : 0.05);
      }
    }
  }
}

/// Melted cheese (once over it): browned spots and bubbles.
void _cheese(BkPaint p) {
  p.each((x, y, _, _) => 0.05 + bkNoise(x + 0.0, y + 0.0, 5, 281) * 0.12);
  for (var i = 0; i < 18; i++) {
    p.blob(
      bkRand(i, 0, 283) * 64,
      bkRand(i, 1, 283) * 64,
      1.5 + bkRand(i, 2, 283) * 2.5,
      -0.45,
    );
  }
}

/// A sausage's skin (tiled): glossy, a few dark grill marks.
void _sausage(BkPaint p) {
  p.each(
    (x, y, _, _) =>
        bkNoise(x + 0.0, y + 0.0, 4, 291, period: 4) * 0.1 +
        (x % 16 < 2 ? -0.3 : 0),
  );
}

/// A scone's craggy top (tiled): rough, light peaks and dark cracks.
void _scone(BkPaint p) {
  p.each(
    (x, y, _, _) =>
        bkNoise(x + 0.0, y + 0.0, 3, 301, period: 10) * 0.3 +
        bkNoise(x + 0.0, y + 0.0, 8, 303, period: 4) * 0.15,
  );
  p.specks(305, 8, 0.25);
}

/// A crepe's top (tiled): lacy browned spots.
void _crepeTop(BkPaint p) {
  p.each((x, y, _, _) {
    final n = bkNoise(x + 0.0, y + 0.0, 3, 311, period: 10);
    return n > 0.35 ? -0.3 : 0.05;
  });
}

/// A dried orange slice (once over it): the rind, the pith ring and
/// ten segments with pale walls.
void _orange(BkPaint p) {
  p.each((x, y, u, v) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2;
    if (r > 0.92) return -0.2;
    if (r > 0.82) return 0.35;
    final a = math.atan2(dy, dx) / (2 * math.pi) * 10;
    final f = a - a.floorToDouble();
    if (f < 0.08 || r < 0.12) return 0.4;
    return -0.05 + bkNoise(x + 0.0, y + 0.0, 2, 321) * 0.12;
  });
}

/// Wicker (tiled, 32 texels a 40 mm repeat): a basket weave, strands
/// over and under, dark gaps.
void _wicker(BkPaint p) {
  p.each((x, y, _, _) {
    final cx = x ~/ 8, cy = y ~/ 4;
    final over = (cx + cy).isEven;
    final ix = x % 8, iy = y % 4;
    if (iy == 3) return -0.5;
    final edge = over ? (ix == 0 || ix == 7) : false;
    return (over ? 0.16 : -0.08) + (edge ? -0.3 : 0) + (iy == 0 ? 0.12 : 0);
  });
}

/// Baking paper (tiled): faint creases.
void _paper(BkPaint p) {
  p.grain('paper', 0.06);
  p.each(
    (x, y, _, _) => bkNoise(x + 0.0, y + 0.0, 8, 331, period: 4).abs() < 0.03
        ? -0.05
        : 0.04,
  );
}

/// Brushed metal (tiled): fine streaks.
void _metal(BkPaint p) {
  p.each((x, y, _, _) => (bkHash(0, y, 341) % 100) / 100 * 0.2 - 0.1);
}

/// The bakery's pictures, by id.
final bakeryTextures = <String, RoomTexture>{
  'bk_crust': bkPic('bk_crust', 32, 32, 0xE0, _crust),
  'bk_crustTop': bkPic('bk_crustTop', 64, 64, 0xE0, _crustTop),
  'bk_crumb': bkPic('bk_crumb', 32, 32, 0xE0, _crumb),
  'bk_flaky': bkPic('bk_flaky', 32, 32, 0xE0, _flaky),
  'bk_panko': bkPic('bk_panko', 32, 32, 0xE0, _panko),
  'bk_sugar': bkPic('bk_sugar', 16, 16, 0xE8, _sugar),
  'bk_melon': bkPic('bk_melon', 64, 64, 0xE0, _melon),
  'bk_cream': bkPic('bk_cream', 16, 16, 0xE8, _cream),
  'bk_sesame': bkPic('bk_sesame', 16, 16, 0xE0, _sesame),
  'bk_cheese': bkPic('bk_cheese', 64, 64, 0xE0, _cheese),
  'bk_sausage': bkPic('bk_sausage', 16, 16, 0xE0, _sausage),
  'bk_scone': bkPic('bk_scone', 40, 40, 0xE0, _scone),
  'bk_crepeTop': bkPic('bk_crepeTop', 30, 30, 0xE0, _crepeTop),
  'bk_orange': bkPic('bk_orange', 32, 32, 0xE0, _orange),
  'bk_wicker': bkPic('bk_wicker', 32, 32, 0xE0, _wicker),
  'bk_paper': bkPic('bk_paper', 32, 32, 0xE8, _paper),
  'bk_metal': bkPic('bk_metal', 16, 16, 0xE0, _metal),
};
