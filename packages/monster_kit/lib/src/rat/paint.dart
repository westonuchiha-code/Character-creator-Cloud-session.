/// The rat's texture page: one small picture holding the coat of the
/// body, head and legs (its markings and finish), the tail, ears (outside
/// and in), nose, paws, eyes, teeth, claws and whiskers, painted over the
/// owner's photo tiles (leather on the ears, rubber on the bare skin,
/// paper grain in the fur), cut to 15-bit colour like a PS1 page.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show PhotoTile, TexRect, mixColor, photoTile, shadeColor;

import 'finish.dart';
import 'spec.dart';

/// The page is laid out in texels of a 128 square (scaled up for the
/// finer looks).
const ratPageTexels = 128.0;

abstract final class RatTex {
  static const body = TexRect(0, 0, 64, 32);
  static const head = TexRect(0, 32, 64, 32);
  static const tail = TexRect(0, 64, 64, 16);
  static const limb = TexRect(0, 80, 32, 16);
  static const paw = TexRect(32, 80, 32, 16);
  static const earOut = TexRect(64, 0, 32, 32);
  static const earIn = TexRect(96, 0, 32, 32);
  static const jaw = TexRect(64, 32, 32, 16);
  static const nose = TexRect(96, 32, 32, 16);
  static const eye = TexRect(64, 48, 16, 16);
  static const eye2 = TexRect(80, 48, 16, 16);
  static const tooth = TexRect(96, 48, 16, 16);
  static const claw = TexRect(112, 48, 16, 16);
  static const spikeFur = TexRect(64, 64, 16, 16);
  static const spikeBelly = TexRect(80, 64, 16, 16);
  static const spikeMark = TexRect(96, 64, 16, 16);
  static const spikeSkin = TexRect(112, 64, 16, 16);
  static const whisker = TexRect(64, 80, 16, 16);
  static const mouth = TexRect(80, 80, 16, 16);
  static const tuft = TexRect(96, 80, 16, 16);
}

const _black = 0xFF000000, _white = 0xFFFFFFFF;

/// A repeatable hash 0..1 of two whole numbers.
double _hash(int x, int y, [int seed = 0]) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

/// Smooth noise 0..1 at (x, y) (cells of one unit).
double _noise(double x, double y, int seed) {
  final x0 = x.floor(), y0 = y.floor();
  final fx = x - x0, fy = y - y0;
  double s(double t) => t * t * (3 - 2 * t);
  final a = _hash(x0, y0, seed), b = _hash(x0 + 1, y0, seed);
  final c = _hash(x0, y0 + 1, seed), d = _hash(x0 + 1, y0 + 1, seed);
  final top = a + (b - a) * s(fx), bot = c + (d - c) * s(fx);
  return top + (bot - top) * s(fy);
}

int _to15(int c) {
  int q(int v) => ((v >> 3) * 255 / 31).round();
  return 0xFF000000 |
      (q((c >> 16) & 255) << 16) |
      (q((c >> 8) & 255) << 8) |
      q(c & 255);
}

double _ramp(double x, double a, double b) =>
    ((x - a) / (b - a)).clamp(0.0, 1.0);

/// Which coat colour a place shows: 0 the fur, 1 the markings, 2 the
/// belly. [part] is 'body' or 'head' (u round it, 0.5 its top; v front 0
/// to back 1) or 'limb' (u down the leg).
int ratCoatAt(RatSpec s, String part, double u, double v) {
  final side = (u - 0.5).abs() * 2, across = (u - 0.5) * 2;
  if (part == 'limb') {
    return switch (s.marking) {
      'hooded' || 'capped' || 'variegated' || 'dalmatian' || 'masked' => 1,
      'himalayan' => u > 0.45 ? 0 : 1,
      'berkshire' => u > 0.55 ? 1 : 0,
      _ => 0,
    };
  }
  final head = part == 'head';
  final belly = side > (head ? 0.66 : 0.62) ? 2 : 0;
  double spot(double cells, int seed) {
    final cu = (u * cells * 2).floor(), cv = (v * cells).floor();
    final du = u * cells * 2 - cu - 0.5, dv = v * cells - cv - 0.5;
    return _hash(cu, cv, seed) > 0.5 && du * du + dv * dv < 0.09 ? 1 : 0;
  }

  switch (s.marking) {
    case 'hooded':
      if (head) return belly == 2 && v < 0.3 ? 1 : 0;
      if (v < 0.28 && side < 0.82) return 0;
      if (across.abs() < 0.14) return 0;
      return 1;
    case 'capped':
      if (head) return side < 0.6 && v > 0.3 ? 0 : 1;
      return 1;
    case 'berkshire':
      return side > (head ? 0.68 : 0.6) ? 1 : 0;
    case 'irish':
      if (!head && side > 0.72 && v < 0.35 && (side - 0.72) / 0.28 > v / 0.35) {
        return 1;
      }
      return belly;
    case 'variegated':
      if (head) return v < 0.2 && across.abs() < 0.2 ? 1 : 0;
      if (v < 0.18) return 0;
      return _noise(u * 9, v * 5, 7) > 0.55 + 0.25 * v ? 0 : 1;
    case 'dalmatian':
      return spot(head ? 4 : 6, head ? 13 : 9) == 1 ? 0 : 1;
    case 'roan':
      if (belly == 2) return 2;
      return _hash((u * 64).floor(), (v * 32).floor(), 5) < 0.2 + 0.5 * side
          ? 1
          : 0;
    case 'blaze':
      if (head && across.abs() < 0.13 && v < 0.75) return 1;
      return belly;
    case 'masked':
      if (head && v > 0.3 && v < 0.58 && side > 0.12 && side < 0.75) {
        return 0;
      }
      return 1;
    case 'himalayan':
      if (head) return v < 0.2 ? 0 : 1;
      return v > 0.85 ? 0 : 1;
    default:
      return belly;
  }
}

/// Paints [s]'s page, [scale] device texels a texel (side 128 x scale).
Uint32List paintRatPage(RatSpec s, int scale) {
  final size = (ratPageTexels * scale).round();
  final px = Uint32List(size * size);
  final c = s.colors;
  final leather = photoTile('leather'),
      rubber = photoTile('rubber'),
      felt = photoTile('paper');

  // A finish ([on]: what the rows are; [round]: whether u goes round the
  // part, as on the body, or v, as on the legs and tail) is laid over it.
  final finish = s.finish;
  void fill(
    TexRect r,
    int Function(double u, double v, int x, int y) f, [
    RatSurface on = RatSurface.other,
    bool round = true,
  ]) {
    final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
    final w = (r.w * scale).round(), h = (r.h * scale).round();
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final u = (i + 0.5) / w, v = (j + 0.5) / h;
        final tx = ((i + 0.5) / scale).floor() + r.x.toInt();
        final ty = ((j + 0.5) / scale).floor() + r.y.toInt();
        var col = f(u, v, tx, ty);
        if (finish != 'none') {
          col = ratFinish(
            finish,
            on,
            col,
            r.x + u * r.w,
            r.y + v * r.h,
            ((round ? u : v) - 0.5).abs() * 2,
            round ? v : u,
            u,
            v,
            thread: c['whiskers']!,
            patch: c['inner']!,
          );
        }
        px[(y0 + j) * size + x0 + i] = _to15(col);
      }
    }
  }

  int grain(PhotoTile? t, int col, int x, int y, double gain) =>
      t == null ? col : t.texel(col, x, y, gain: gain);

  final furC = c['fur']!, bellyC = c['belly']!, markC = c['marking']!;
  final skinC = c['skin']!, inner = c['inner']!;
  final bare = s.coat == 'hairless';
  final coatCols = [furC, markC, bellyC];

  /// The coat's own colour, by class (hairless skin shows only a hint of
  /// it).
  int coatCol(int k) => bare ? mixColor(skinC, coatCols[k], 0.3) : coatCols[k];

  /// The coat's texture over [col]: streaks along the hair's way, the
  /// finish (ticked, silvered), curls for rex, bare patches for double
  /// rex, wrinkles on hairless skin.
  int furry(int col, int x, int y) {
    if (bare) {
      final wr = math.sin(x * 1.3 + math.sin(y * 0.8) * 2.2);
      if (wr > 0.84) col = shadeColor(col, 0.84);
      return grain(rubber, col, x, y, 0.3);
    }
    switch (s.coat) {
      case 'rex':
      case 'doubleRex':
        final curl =
            math.sin(x * 1.6 + math.sin(y * 1.4) * 2.4) *
            math.sin(y * 1.6 + math.sin(x * 1.2) * 2.0);
        if (curl > 0.45) col = mixColor(col, _white, 0.16);
        if (curl < -0.45) col = shadeColor(col, 0.78);
        if (s.coat == 'doubleRex' && _noise(x / 5, y / 4, 21) > 0.62) {
          col = mixColor(col, skinC, 0.7);
        }
      case 'coarse':
        final g = _hash(x, y ~/ 4, 11);
        if (g > 0.78) col = shadeColor(col, 0.6);
        if (g < 0.1) col = mixColor(col, _white, 0.25);
      case 'shaggy':
        final g = _hash(x, y ~/ 5, 11);
        if (g > 0.7) col = shadeColor(col, 0.72);
        if (g < 0.15) col = mixColor(col, _white, 0.16);
      case 'woolly':
        final n = _noise(x / 2.0, y / 2.0, 3);
        col = shadeColor(col, 0.86 + 0.26 * n);
      default:
        final g = _hash(x, y ~/ 3, 11);
        if (g > 0.84) col = shadeColor(col, 0.9);
        if (g < 0.08) col = mixColor(col, _white, 0.08);
    }
    final tip = _hash(x, y, 4);
    switch (s.furLook) {
      case 'agouti':
        if (tip > 0.7) col = mixColor(col, 0xFFE0B060, 0.2);
        if (tip < 0.12) col = shadeColor(col, 0.8);
      case 'silvered':
        if (tip > 0.7) col = mixColor(col, _white, 0.35);
    }
    return grain(felt, col, x, y, 0.28);
  }

  // The body: u round it (0.5 its back), v front (0) to back.
  fill(RatTex.body, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2;
    final col = shadeColor(
      coatCol(ratCoatAt(s, 'body', u, v)),
      1.12 - 0.32 * side,
    );
    return furry(col, x, y);
  }, RatSurface.coat);

  // The head: u round (0.5 its top), v front (the nose, 0) to back. The
  // muzzle's tip is bare skin; the mouth's line runs under it.
  fill(RatTex.head, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2;
    var col = shadeColor(
      coatCol(ratCoatAt(s, 'head', u, v)),
      1.12 - 0.3 * side,
    );
    col = furry(col, x, y);
    // (The very tip: skin, fading into the fur.)
    final k = _ramp(0.07 - v, 0, 0.05);
    if (k > 0) {
      col = mixColor(col, grain(rubber, skinC, x, y, 0.25), k);
    }
    // The mouth's line along the underside of the muzzle.
    if (side > 0.8 && v < 0.3) col = mixColor(col, _black, 0.4);
    // Whisker pads: faint dotted rows on the muzzle's sides.
    if (v > 0.06 && v < 0.2 && side > 0.42 && side < 0.72) {
      if (_hash(x, y, 8) > 0.8) col = shadeColor(col, 0.78);
    }
    return col;
  }, RatSurface.coat);

  // The jaw: its top is the mouth inside, the rest the chin.
  fill(RatTex.jaw, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2;
    if (side < 0.3) return grain(rubber, inner, x, y, 0.2);
    final col = coatCol(ratCoatAt(s, 'head', 0.98, 0.15 + 0.2 * v));
    return furry(shadeColor(col, 1.0 - 0.2 * side), x, y);
  }, RatSurface.coat);
  fill(RatTex.mouth, (u, v, x, y) => shadeColor(inner, 0.7));

  // Legs: the coat (u down the leg), and the bare paws.
  fill(
    RatTex.limb,
    (u, v, x, y) {
      final col = coatCol(ratCoatAt(s, 'limb', u, v));
      return furry(shadeColor(col, 1.05 - 0.25 * (v - 0.5).abs() * 2), x, y);
    },
    RatSurface.coat,
    false,
  );
  final pawC = s.marking == 'himalayan' ? mixColor(skinC, furC, 0.5) : skinC;
  fill(
    RatTex.paw,
    (u, v, x, y) {
      var col = shadeColor(pawC, 1.05 - 0.3 * (v - 0.5).abs() * 2);
      // (Knuckle creases.)
      if (math.sin(u * 26) > 0.8) col = shadeColor(col, 0.86);
      return grain(rubber, col, x, y, 0.25);
    },
    RatSurface.skin,
    false,
  );

  // The tail: u along (0 the root), v round (0.5 its top). Bare and
  // scaly, or furred (bushy).
  final tailFur = s.tail == 'bushy' && !bare;
  final tailBase = s.marking == 'himalayan'
      ? mixColor(skinC, furC, 0.6)
      : tailFur
      ? coatCol(0)
      : mixColor(skinC, furC, 0.18);
  fill(
    RatTex.tail,
    (u, v, x, y) {
      final top = 1 - (v - 0.5).abs() * 2; // 1 top .. 0 under
      var col = tailBase;
      switch (s.tailLook) {
        case 'ringed':
          if ((u * 9).floor().isEven) col = mixColor(col, furC, 0.75);
        case 'tip':
          col = mixColor(col, markC, _ramp(u, 0.6, 0.7));
        case 'twoTone':
          col = mixColor(
            mixColor(col, furC, 0.7),
            bellyC,
            _ramp(0.45 - top, 0, 0.15),
          );
      }
      col = shadeColor(col, 0.85 + 0.25 * top);
      // (Its root is furred, fading into the bare tail.)
      if (!bare) col = mixColor(col, coatCol(0), 1 - _ramp(u, 0.03, 0.09));
      if (tailFur) return furry(col, x, y);
      // Rings of small scales, a few bristles.
      if (math.sin(u * 140) > 0.65) col = shadeColor(col, 0.82);
      if (_hash(x, y, 31) > 0.93) col = shadeColor(col, 0.7);
      return grain(rubber, col, x, y, 0.3);
    },
    RatSurface.skin,
    false,
  );
  final tuftC = s.tailLook == 'tip' ? markC : coatCol(0);
  fill(
    RatTex.tuft,
    (u, v, x, y) => shadeColor(tuftC, 0.8 + 0.35 * u),
    RatSurface.tuft,
  );

  // Ears: thin skin outside with fur at the foot; inside, the inner
  // colour with fine veins.
  final earSkin = s.marking == 'himalayan'
      ? mixColor(skinC, furC, 0.55)
      : skinC;
  fill(RatTex.earOut, (u, v, x, y) {
    // (v: 0 the tip .. 1 the foot.)
    var col = shadeColor(earSkin, 0.92 + 0.12 * (1 - v));
    if (v > 0.72 && !bare) col = mixColor(col, furC, (v - 0.72) / 0.28);
    return grain(leather, col, x, y, 0.25);
  }, RatSurface.skin);
  fill(RatTex.earIn, (u, v, x, y) {
    var col = mixColor(earSkin, inner, 0.55);
    final edge = (u - 0.5).abs() * 2;
    if (edge > 0.8) col = earSkin;
    if (math.sin(u * 20 + v * 6) > 0.9 && edge < 0.7) {
      col = shadeColor(col, 0.84);
    }
    return grain(leather, shadeColor(col, 0.9 + 0.2 * v), x, y, 0.2);
  }, RatSurface.skin);

  // The nose pad: (u across, v up) nostrils at its foot, a groove (split).
  fill(RatTex.nose, (u, v, x, y) {
    var col = mixColor(skinC, inner, 0.35);
    final dx = (u - 0.5).abs();
    if (v > 0.55 && (dx - 0.22).abs() < 0.09) col = shadeColor(col, 0.45);
    if (s.noseKind == 'split' && dx < 0.05) col = shadeColor(col, 0.6);
    if (u < 0.08 || u > 0.92) col = shadeColor(col, 0.75);
    return grain(rubber, col, x, y, 0.3);
  }, RatSurface.skin);

  fill(RatTex.tooth, (u, v, x, y) {
    final t = c['teeth']!;
    final col = mixColor(t, _white, 0.25 * (1 - u));
    return u > 0.85 ? shadeColor(col, 0.85) : col;
  }, RatSurface.hard);
  fill(RatTex.claw, (u, v, x, y) {
    final col = mixColor(c['claws']!, _black, 0.3 * (1 - u));
    return shadeColor(col, 1.1 - 0.3 * (v - 0.5).abs() * 2);
  }, RatSurface.hard);
  fill(
    RatTex.whisker,
    (u, v, x, y) => shadeColor(c['whiskers']!, 1.1 - 0.2 * u),
  );

  // Fur tufts (spikes): the fur, the belly, the markings, bare skin.
  for (final (r, col) in [
    (RatTex.spikeFur, coatCol(0)),
    (RatTex.spikeBelly, coatCol(2)),
    (RatTex.spikeMark, coatCol(1)),
    (RatTex.spikeSkin, skinC),
  ]) {
    fill(r, (u, v, x, y) {
      var k = shadeColor(col, 0.78 + 0.38 * u);
      if (s.furLook == 'silvered' && u > 0.7) k = mixColor(k, _white, 0.5);
      if (s.furLook == 'agouti' && u > 0.75) {
        k = mixColor(k, 0xFFE0B060, 0.3);
      }
      return k;
    }, RatSurface.tuft);
  }

  // Eyes: a dome seen from the front (centre 0.5, 0.5): a big dark
  // eye with a wide catchlight, so it reads from the front on any coat.
  // Odd-eyed: the second eye is pink.
  void eye(TexRect r, int iris) {
    fill(r, (u, v, x, y) {
      final dx = u - 0.5, dy = v - 0.5;
      final rr = math.sqrt(dx * dx + dy * dy) * 2;
      final hi = (u - 0.38) * (u - 0.38) + (v - 0.34) * (v - 0.34) < 0.02;
      int col;
      switch (s.eyeLook) {
        case 'bright':
        case 'oddEyed':
          col = rr > 0.6
              ? shadeColor(iris, 0.45)
              : mixColor(shadeColor(iris, 1.2), iris, rr);
        case 'glow':
          final hot = shadeColor(mixColor(iris, 0xFFFFF0B0, 0.4), 1.25);
          col = rr > 0.58
              ? 0xFF16120E
              : mixColor(_white, hot, math.min(1.0, 0.3 + rr));
        default:
          col = rr > 0.6
              ? mixColor(iris, 0xFF3A3430, 0.5)
              : mixColor(0xFF0A0A0C, iris, 0.35 * rr);
      }
      if (hi && s.eyeLook != 'glow') col = mixColor(col, _white, 0.9);
      return col;
    }, r == RatTex.eye ? RatSurface.eye : RatSurface.eye2);
  }

  eye(RatTex.eye, c['eyes']!);
  eye(RatTex.eye2, s.eyeLook == 'oddEyed' ? 0xFFE8607A : c['eyes']!);
  return px;
}
