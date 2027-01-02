/// The walking mushroom's texture page: the cap's top and its underside
/// as round maps (the middle the apex or the stem, the edge the rim), the
/// stem as a strip with its mouth painted on, a net veil (see-through
/// between its threads), eyes, limbs, hands and feet, drips and drops.
/// The cap's patterns, the undersides, the stem and the veil are the
/// Item Creator's mushroom maker's own paint (`MushSkin`), in this
/// mushroom's colours, over the owner's photo tiles; cut to 15-bit colour
/// like a PS1 page.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show PhotoTile, TexRect, mixColor, photoTile, shadeColor;
import 'package:item_kit/item_kit.dart' show GameItemDesign, MushSkin;

import '../elements.dart' show elementSeatGroups;
import 'finish.dart';
import 'spec.dart';

/// The page is laid out in texels of a 128 square (scaled up for the
/// finer looks).
const mushroomPageTexels = 128.0;

/// How far out on the underside's round map the stem's edge is (0 its
/// middle, 1 the rim).
const mushUnderInner = 0.4;

abstract final class MushTex {
  static const cap = TexRect(0, 0, 64, 64);
  static const under = TexRect(64, 0, 32, 32);
  static const eye = TexRect(96, 0, 16, 16);

  /// The same eye mirrored (its other side toward the face's middle).
  static const eyeMirrored = TexRect(96 + 16 - 0.6, 0, 1.2 - 16, 16);
  static const capEye = TexRect(112, 0, 16, 16);
  static const drip = TexRect(96, 16, 8, 16);
  static const spine = TexRect(104, 16, 8, 16);
  static const drop = TexRect(112, 16, 8, 8);
  static const wart = TexRect(120, 16, 8, 8);
  static const ring = TexRect(112, 24, 16, 8);
  static const arm = TexRect(64, 32, 32, 16);
  static const armUpper = TexRect(64, 32, 16, 16);
  static const armLower = TexRect(80, 32, 16, 16);
  static const hand = TexRect(96, 32, 16, 16);
  static const plain = TexRect(112, 32, 16, 16);
  static const leg = TexRect(64, 48, 32, 16);
  static const thigh = TexRect(64, 48, 16, 16);
  static const shin = TexRect(80, 48, 16, 16);
  static const foot = TexRect(96, 48, 32, 16);
  static const stem = TexRect(0, 64, 64, 48);
  static const veil = TexRect(64, 64, 64, 32);
  static const cup = TexRect(64, 96, 32, 16);
  static const shag = TexRect(96, 96, 16, 16);
  static const tooth = TexRect(112, 96, 16, 16);

  // (Below: painted only on one that uses it.)
  static const vine = TexRect(0, 112, 16, 16);
  static const thorn = TexRect(16, 112, 16, 16);
  static const boil = TexRect(32, 112, 16, 16);
  static const briar = TexRect(48, 112, 32, 16);
  static const fang = TexRect(80, 112, 16, 16);
}

const _black = 0xFF000000, _white = 0xFFFFFFFF;

int _to15(int c) {
  if ((c >> 24) & 255 == 0) return 0;
  int q(int v) => ((v >> 3) * 255 / 31).round();
  return 0xFF000000 |
      (q((c >> 16) & 255) << 16) |
      (q((c >> 8) & 255) << 8) |
      q(c & 255);
}

double _hash(int x, int y, [int seed = 0]) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

/// The mushroom maker's paint in [s]'s colours ([form]: its cap's kind
/// there; [lid]: the colour an eye's lid takes).
MushSkin _skin(MushroomSpec s, {String form = 'convex', int? lid}) {
  final c = s.colors;
  return MushSkin(
    GameItemDesign(
      name: 'skin',
      family: 'mushroom',
      parts: {
        'mushForm': form,
        'mushSurface': form == 'morel' ? 'plain' : s.pattern,
        'mushUnder': form == 'funnel' ? 'ridges' : s.under,
        'mushStem': switch (s.stem) {
          'slender' => 'slender',
          'bulb' => 'bulb',
          'cup' => 'volva',
          'shaggy' => 'shaggy',
          _ => 'stout',
        },
        'mushRing': 'none',
        'mushDrips': 'none',
        'mushVeil': form == 'convex' ? 'net' : 'none',
        'mushEyes': 'none',
        'mushGlow': s.glow ? 'on' : 'off',
        'mushGroup': 'one',
      },
      colors: {
        'mushCap': lid ?? c['cap']!,
        'mushPattern': c['pattern']!,
        'mushUnder': c['under']!,
        'mushStem': c['stem']!,
        'mushDrip': c['drip']!,
        'mushEye': c['eyes']!,
        'mushVeil': c['veil']!,
        'mushGlowColor': c['glow']!,
      },
    ),
  );
}

/// Paints [s]'s page, [scale] device texels a texel (side 128 x scale).
Uint32List paintMushroomPage(MushroomSpec s, int scale) {
  final size = (mushroomPageTexels * scale).round();
  final px = Uint32List(size * size);
  final c = s.colors;
  final rubber = photoTile('rubber'), paper = photoTile('paper');
  final skin = _skin(s);
  final ridged = s.under == 'ridges' ? _skin(s, form: 'funnel') : skin;
  final honey = s.cap == 'morel' ? _skin(s, form: 'morel') : null;
  final stemLid = _skin(s, lid: c['stem']);
  // (The same cap with no pattern: to tell where a pattern's marks are.)
  final plainCap = honey == null || s.pattern == 'plain'
      ? null
      : MushSkin(
          GameItemDesign(
            name: 'skin',
            family: 'mushroom',
            parts: const {'mushForm': 'convex', 'mushSurface': 'plain'},
            colors: {'mushCap': c['cap']!, 'mushPattern': c['pattern']!},
          ),
        );

  // A finish ([on]: what the place is) is laid over it.
  final finish = s.finish;
  void fill(
    TexRect r,
    int Function(double u, double v, int x, int y) f, [
    MushSurface on = MushSurface.part,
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
          col = mushroomFinish(
            finish,
            on,
            col,
            r.x + u * r.w,
            r.y + v * r.h,
            u,
            v,
          );
        }
        px[(y0 + j) * size + x0 + i] = _to15(col);
      }
    }
  }

  /// A round map: [f] gets how far out (0..1) and the angle (0 the
  /// front, down the page).
  void polar(
    TexRect r,
    int Function(double s, double a, int x, int y) f, [
    MushSurface on = MushSurface.part,
  ]) {
    fill(r, (u, v, x, y) {
      final dx = (u - 0.5) * 2, dy = (v - 0.5) * 2;
      // (The map reaches a little past the rim, so no bare corner shows.)
      final out = math.min(1.0, math.sqrt(dx * dx + dy * dy) / 0.96);
      return f(out, math.atan2(dx, dy), x, y);
    }, on);
  }

  int grain(PhotoTile? t, int col, int x, int y, double gain) =>
      t == null ? col : t.texel(col, x, y, gain: gain);

  final capC = c['cap']!, patC = c['pattern']!, underC = c['under']!;
  final stemC = c['stem']!, limbC = c['limbs']!, tipC = c['tips']!;
  final dripC = c['drip']!, veilC = c['veil']!;

  polar(MushTex.cap, (out, a, x, y) {
    if (honey == null) return skin.cap(x, y, out, a);
    // A honeycomb head: its pits and ridges, the pattern laid over them.
    final pits = honey.cap(x, y, out, a);
    if (plainCap == null) return pits;
    final plain = plainCap.cap(x, y, out, a);
    final marked = skin.cap(x, y, out, a);
    return marked == plain ? pits : mixColor(pits, marked, 0.6);
  }, MushSurface.cap);
  polar(MushTex.under, (far, a, x, y) {
    final out = ((far - mushUnderInner) / (1 - mushUnderInner)).clamp(0.0, 1.0);
    // Gills and ridges: clear blades from the stem out to the rim, few
    // and thick enough to read at this page's size (the mushroom
    // maker's finer ones break up on it).
    final blades = switch (s.under) {
      'gills' => 16,
      'ridges' => 12,
      _ => 0,
    };
    if (blades == 0) return ridged.under(x, y, 0.3 + 0.7 * out, a);
    // (Ridges wander a little and fork toward the rim.)
    final wander = s.under == 'ridges' ? 0.35 * math.sin(out * 5) : 0.0;
    final n = s.under == 'ridges' && out > 0.62 ? blades * 2 : blades;
    final f = ((a / (2 * math.pi)) * n + wander + n) % 1.0;
    final edge = (f - 0.5).abs() * 2;
    var col = underC;
    if (edge > 0.56) {
      // The gap between two blades, in shadow.
      col = shadeColor(mixColor(underC, _black, 0.42), 0.9);
    } else if (edge < 0.2) {
      col = mixColor(underC, _white, 0.16);
    }
    // (Darker in under the cap, by the stem.)
    col = shadeColor(col, 0.78 + 0.26 * out);
    return skin.lit(col, 0.7);
  });

  // The stem: u round it (0.5 its front), v from its top down.
  final yTop = s.yTop, yLow = s.yLow;
  final tall = yTop - yLow;
  fill(MushTex.stem, (u, v, x, y) {
    var col = skin.stem(x, y, u, v);
    final h = yTop - v * tall;
    final r = s.stemR(h);
    // (The mouth, drawn in real lengths on the stem's front.)
    final mx = (u - 0.5) * 2 * math.pi * r, my = h - s.yMouth;
    // (On a thin stem it is as big as on a stout one, and its lines
    // never thinner than a texel.)
    final mh = math.max(r, 0.15 * s.u);
    // (Round a thin stem it keeps to the front.)
    final mw = math.max(r, math.min(mh, 1.3 * r));
    final texel = math.max(
      tall / MushTex.stem.h,
      2 * math.pi * r / MushTex.stem.w,
    );
    final m = _mouth(s, mx / mw, my / mh, 0.8 * texel / mh);
    if (m != null) col = m == 0 ? col : m;
    return col;
  });
  fill(MushTex.plain, (u, v, x, y) => skin.stem(x, y, u, 0.3 + 0.3 * v));
  fill(MushTex.cup, (u, v, x, y) {
    // The cup at the foot: ragged and paler at its rim, earthy below.
    var col = mixColor(stemC, patC, 0.25);
    col = shadeColor(col, 0.82 + 0.22 * (1 - v));
    if (v < 0.14) col = mixColor(col, _white, 0.25);
    if (_hash(x, y ~/ 2, 5) > 0.8) col = shadeColor(col, 0.9);
    return skin.lit(grain(paper, col, x, y, 0.35), 0.7);
  });
  fill(MushTex.shag, (u, v, x, y) {
    var col = mixColor(capC, patC, 0.55 * v);
    col = shadeColor(col, 1.05 - 0.25 * v);
    if (u < 0.2) col = shadeColor(col, 0.85);
    return skin.lit(grain(rubber, col, x, y, 0.25));
  });
  fill(MushTex.tooth, (u, v, x, y) {
    final col = shadeColor(underC, 1.0 - 0.22 * v);
    return skin.lit(grain(paper, col, x, y, 0.25), 0.7);
  });
  fill(MushTex.veil, (u, v, x, y) {
    final col = skin.veil(x, y, u, v);
    return col == 0 ? 0 : col;
  });
  fill(MushTex.ring, (u, v, x, y) {
    var col = shadeColor(mixColor(veilC, _white, 0.08), 0.84 + 0.18 * (1 - v));
    if (_hash(x, 0, 3) > 0.7) col = shadeColor(col, 0.92);
    return skin.lit(grain(paper, col, x, y, 0.3), 0.7);
  });
  fill(
    MushTex.eye,
    (u, v, x, y) => _eye(s, stemLid, u, v, x, y),
    MushSurface.eye,
  );
  fill(MushTex.capEye, (u, v, x, y) => skin.eye(x, y, u, v), MushSurface.eye);
  fill(MushTex.drip, (u, v, x, y) {
    var col = shadeColor(dripC, 0.85 + 0.15 * v);
    if ((u - 0.32).abs() < 0.14) col = mixColor(col, _white, 0.35);
    return col;
  });
  fill(MushTex.drop, (u, v, x, y) {
    final hi = (u - 0.35) * (u - 0.35) + (v - 0.3) * (v - 0.3) < 0.04;
    return hi ? mixColor(dripC, _white, 0.6) : shadeColor(dripC, 1.1 - 0.3 * v);
  });
  fill(MushTex.spine, (u, v, x, y) {
    return skin.lit(mixColor(patC, _white, 0.3 * u));
  });
  fill(MushTex.wart, (u, v, x, y) {
    final col = shadeColor(patC, 1.05 - 0.2 * v);
    return skin.lit(grain(rubber, col, x, y, 0.2));
  });

  if (s.topper == 'thorns' ||
      s.thorns != 'none' ||
      s.armKind == 'bramble' ||
      s.armKind == 'heavy') {
    // Dark at its root, worn pale at its point.
    fill(MushTex.thorn, (u, v, x, y) {
      var col = mixColor(tipC, limbC, 0.35 + 0.3 * u);
      col = mixColor(
        col,
        0xFFE8DCB8,
        ((u - 0.35) / 0.55).clamp(0.0, 1.0) * 0.8,
      );
      if ((v * 5 + _hash(x ~/ 3, 0, 9)) % 1.0 > 0.75) {
        col = shadeColor(col, 0.8);
      }
      return skin.lit(grain(paper, col, x, y, 0.3), 0.7);
    });
  }
  if (s.mouth == 'maw' || s.mouth == 'scream') {
    fill(MushTex.fang, (u, v, x, y) {
      var col = mixColor(0xFF7A5A34, 0xFFF2E8C4, (u * 1.5).clamp(0.0, 1.0));
      if (_hash(0, y, 12) > 0.7) col = shadeColor(col, 0.82);
      return skin.lit(col, 0.5);
    });
  }
  if (s.topper == 'boils') {
    // (A round map: a tight pale head on a sore foot.)
    fill(MushTex.boil, (u, v, x, y) {
      final dx = (u - 0.5) * 2, dy = (v - 0.5) * 2;
      final r = math.sqrt(dx * dx + dy * dy);
      var col = mixColor(patC, dripC, (r * 1.3).clamp(0.0, 1.0));
      // (Threads of blood in it.)
      if (_hash((math.atan2(dy, dx) * 3).floor(), (r * 4).floor(), 13) > 0.72) {
        col = mixColor(col, 0xFF6A1430, 0.45);
      }
      col = mixColor(
        col,
        mixColor(capC, _black, 0.45),
        ((r - 0.6) / 0.4).clamp(0.0, 1.0),
      );
      if ((dx + 0.25) * (dx + 0.25) + (dy + 0.25) * (dy + 0.25) < 0.05) {
        col = mixColor(col, _white, 0.6);
      }
      return col;
    });
  }
  if (s.armKind == 'bramble' || s.growth == 'branch') {
    // Bark split along its length.
    fill(MushTex.briar, (u, v, x, y) {
      var col = mixColor(limbC, tipC, 0.2 + 0.5 * u);
      final split = (v * 6 + 0.5 * math.sin(u * 9) + _hash(x ~/ 5, 1, 4)) % 1.0;
      if (split > 0.72) col = shadeColor(col, 0.62);
      if (split < 0.16) col = shadeColor(col, 1.18);
      return skin.lit(grain(rubber, col, x, y, 0.35), 0.7);
    });
  }
  if (s.growth == 'branch' || elementSeatGroups(s.design).contains('vine')) {
    // The stalk down the left half, a torn leaf on the right.
    fill(MushTex.vine, (u, v, x, y) {
      if (u < 0.5) {
        final col = shadeColor(
          mixColor(limbC, 0xFF2A3A18, 0.5),
          1.15 - 0.6 * u,
        );
        return _hash(0, y, 8) > 0.75 ? shadeColor(col, 0.75) : col;
      }
      final across = (u - 0.75).abs() * 4;
      var col = mixColor(
        mixColor(limbC, 0xFF3C6A1C, 0.6),
        capC,
        0.7 * v * across,
      );
      if (across < 0.2) col = mixColor(col, 0xFFD8E0A0, 0.4);
      return shadeColor(col, 0.85 + 0.3 * _hash(x, y, 6));
    });
  }

  // Limbs: u along (0 at the body), v round (0.5 the upper side).
  int limb(int base, double u, double v, int x, int y, {double tip = 0}) {
    var col = tip > 0 ? mixColor(base, tipC, tip) : base;
    if (((u * 5) % 1.0) > 0.86) col = shadeColor(col, 0.9);
    col = shadeColor(col, 1.1 - 0.32 * (v - 0.5).abs() * 2);
    return skin.lit(grain(rubber, col, x, y, 0.25), 0.6);
  }

  fill(MushTex.arm, (u, v, x, y) {
    return limb(limbC, u, v, x, y, tip: ((u - 0.75) / 0.25).clamp(0.0, 0.5));
  });
  fill(MushTex.leg, (u, v, x, y) {
    return limb(limbC, u, v, x, y, tip: ((u - 0.75) / 0.25).clamp(0.0, 0.5));
  });
  fill(MushTex.hand, (u, v, x, y) {
    var col = shadeColor(tipC, 1.12 - 0.3 * (v - 0.5).abs() * 2);
    if ((v - 0.3).abs() < 0.08 && u > 0.2 && u < 0.7) {
      col = mixColor(col, _white, 0.2);
    }
    return skin.lit(grain(rubber, col, x, y, 0.22), 0.6);
  });
  fill(MushTex.foot, (u, v, x, y) {
    var col = shadeColor(tipC, 1.12 - 0.34 * (v - 0.5).abs() * 2);
    if (u > 0.8) col = shadeColor(col, 0.85);
    if ((v - 0.32).abs() < 0.07 && u > 0.25 && u < 0.75) {
      col = mixColor(col, _white, 0.18);
    }
    return skin.lit(grain(rubber, col, x, y, 0.22), 0.6);
  });
  return px;
}

/// The mouth at ([x], [y]) from its middle, in stem radii (x round the
/// stem, y up): null outside it, 0 its outline kept as the stem, else
/// its colour.
int? _mouth(MushroomSpec s, double x, double y, double thin) {
  const dark = 0xFF1A1014, tooth = 0xFFF6F1E4;
  final lip = mixColor(s.colors['stem']!, _black, 0.55);
  switch (s.mouth) {
    case 'smile' || 'frown':
      if (x.abs() > 0.42) return null;
      final k = 1 - (x / 0.42) * (x / 0.42);
      final line = (s.mouth == 'smile' ? -1 : 1) * 0.14 * k;
      final at = s.mouth == 'smile' ? y + 0.02 : y - 0.06;
      return (at - line).abs() < math.max(0.04, thin) ? lip : null;
    case 'fangs':
      if (x.abs() > 0.6) return null;
      final k = 1 - (x / 0.6) * (x / 0.6);
      final top = 0.04 + 0.04 * k, bottom = -0.1 - 0.16 * k;
      if (y > top + 0.03 || y < bottom - 0.03) return null;
      if (y > top || y < bottom) return lip;
      // (Teeth: points down from the top, up from the bottom.)
      final saw = ((x * 3.3 + 10) % 1.0 - 0.5).abs() * 2;
      final mid = (top + bottom) / 2;
      final depth = (top - bottom) * 0.5;
      if (y > mid && top - y < depth * 0.85 * saw) return tooth;
      if (y < mid && y - bottom < depth * 0.7 * (1 - saw)) return tooth;
      return dark;
    case 'gape':
      final ex = x / 0.3, ey = (y + 0.04) / 0.2;
      final d = ex * ex + ey * ey;
      if (d > 1.25) return null;
      if (d > 1) return lip;
      if (ey > 0.45 && (x.abs() - 0.1).abs() < 0.07) return tooth;
      if (ey < -0.3) return mixColor(s.colors['drip']!, _white, 0.15);
      return dark;
    case 'maw':
      // Torn across most of its front, sagging open, raw at the edges.
      if (x.abs() > 0.86) return null;
      final (top, bottom) = mushMaw(x);
      final rag = 0.02 * math.sin(x * 31);
      final (hi, lo) = (top + rag, bottom - rag);
      if (y > hi + 0.05 || y < lo - 0.05) return null;
      if (y > hi || y < lo) return mixColor(0xFF6A1424, lip, 0.35);
      final deep = math.min(hi - y, y - lo) / 0.2;
      return mixColor(0xFF5A1020, 0xFF0A0408, deep.clamp(0.0, 1.0));
    case 'scream':
      // As tall as the face, a tongue down in it.
      if (x.abs() > 0.5) return null;
      final (hi, lo) = mushScream(x);
      if (y > hi + 0.05 || y < lo - 0.05) return null;
      if (y > hi || y < lo) return mixColor(0xFF6A1424, lip, 0.5);
      final tx = x / 0.27, ty = (y + 0.36) / 0.2;
      final tongue = tx * tx + ty * ty;
      if (tongue < 1) {
        return x.abs() < 0.035 && ty < 0.6
            ? 0xFF6A1830
            : mixColor(0xFFC04A62, 0xFF7A2038, tongue);
      }
      final deep = math.min(hi - y, y - lo) / 0.2;
      return mixColor(0xFF5A1020, 0xFF0A0408, deep.clamp(0.0, 1.0));
    case 'stitch':
      if (x.abs() > 0.5) return null;
      if (y.abs() < math.max(0.03, thin)) return lip;
      final tick = ((x * 4 + 10) % 1.0 - 0.5).abs() < 0.16;
      return tick && y.abs() < 0.12 ? lip : null;
  }
  return null;
}

/// A torn mouth's upper and lower edge [x] from its middle, in stem radii.
(double, double) mushMaw(double x) {
  final k = math.sqrt(math.max(0.0, 1 - (x / 0.86) * (x / 0.86)));
  return (0.02 + 0.13 * k + 0.05 * x, 0.02 - 0.36 * k + 0.05 * x);
}

/// A screaming mouth's upper and lower edge, the same way.
(double, double) mushScream(double x) {
  final k = math.sqrt(math.max(0.0, 1 - (x / 0.5) * (x / 0.5)));
  return (0.08 + 0.38 * k, 0.02 - 0.58 * k);
}

/// A stem eye seen from the front: the mushroom maker's lidded eye, a
/// brow slanted over it (angry), a heavy lid (sleepy), or a bead.
int _eye(MushroomSpec s, MushSkin lid, double u, double v, int x, int y) {
  final iris = s.colors['eyes']!;
  final ex = (u - 0.5) * 2, ey = (0.5 - v) * 2;
  final r = math.sqrt(ex * ex + ey * ey);
  final skinCol = lid.stem(x, y, 0.3, 0.4);
  if (s.eyeKind == 'beady') {
    if (r > 0.9) return skinCol;
    final hi = (ex + 0.3) * (ex + 0.3) + (ey - 0.3) * (ey - 0.3) < 0.07;
    if (hi) return _white;
    return mixColor(0xFF0C0C10, iris, 0.35 * r);
  }
  if (s.eyeKind == 'hollow' || s.eyeKind == 'cluster') {
    // A black pit with a slit of light at the bottom of it, slanting down
    // to the middle of the face.
    final pit = r + 0.1 * math.sin(math.atan2(ey, ex) * 5);
    if (pit > 0.98) return mixColor(skinCol, _black, 0.5);
    final sy = ey - 0.42 * ex;
    final slit = (ex * ex) / 0.36 + (sy * sy) / 0.085;
    if (slit < 0.3) return mixColor(iris, _white, 0.75);
    if (slit < 1) return iris;
    if (slit < 1.7) return mixColor(iris, _black, 0.68);
    return mixColor(0xFF050305, skinCol, 0.22 * pit * pit);
  }
  // A round open eye: white, iris, pupil, a glint.
  int open() {
    if (r > 0.94) return mixColor(skinCol, _black, 0.45);
    final ir = math.sqrt(ex * ex + (ey + 0.05) * (ey + 0.05));
    if ((ex + 0.2) * (ex + 0.2) + (ey - 0.2) * (ey - 0.2) < 0.022) {
      return _white;
    }
    if (ir < 0.22) return 0xFF101014;
    if (ir < 0.52) return ir > 0.45 ? shadeColor(iris, 0.6) : iris;
    return mixColor(0xFFF6F1E4, 0xFFB9AFA0, ((r - 0.6) / 0.4).clamp(0.0, 1.0));
  }

  switch (s.eyeKind) {
    case 'angry':
      // (The brow comes down toward the middle of the face: this picture
      // is mirrored onto the other eye by the builder.)
      final brow = 0.3 + 0.55 * ex;
      if (ey > brow) return shadeColor(skinCol, ey < brow + 0.14 ? 0.6 : 0.9);
      return open();
    case 'sleepy':
      if (ey > 0.02) return shadeColor(skinCol, ey < 0.14 ? 0.62 : 0.92);
      return open();
    case 'cyclops':
      return lid.eye(x, y, u, v);
    default:
      return open();
  }
}
