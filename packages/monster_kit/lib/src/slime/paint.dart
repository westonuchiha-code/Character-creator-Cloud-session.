/// The slime's texture page: one small picture holding its jelly (its
/// surface's look: lumps, drips, bubbles, cells, moss, veins), its eyes
/// and mouth, the things floating inside (bones, a skull, coins, a
/// sword, a nucleus, bubbles) and its toppings, painted over the owner's
/// photo tiles (acrylic in the jelly, paper grain in bone, enamel on
/// metal, leather on a grip), cut to 15-bit colour like a PS1 page.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show PhotoTile, TexRect, mixColor, photoTile, shadeColor;

import 'relics.dart';
import 'spec.dart';

/// The page is laid out in texels of a 128 square (scaled up for the
/// finer looks).
const slimePageTexels = 128.0;

abstract final class SlimeTex {
  static const body = TexRect(0, 0, 64, 48);
  static const pool = TexRect(0, 48, 32, 16);
  static const skull = TexRect(32, 48, 32, 16);
  static const snow = TexRect(0, 64, 32, 16);
  static const eye = TexRect(64, 0, 16, 16);
  static const eye2 = TexRect(80, 0, 16, 16);
  static const eyeSmall = TexRect(96, 0, 16, 16);
  static const eyeSmall2 = TexRect(112, 0, 16, 16);
  static const stalk = TexRect(64, 16, 16, 16);
  static const mouth = TexRect(80, 16, 16, 16);
  static const lip = TexRect(96, 16, 16, 16);
  static const teeth = TexRect(112, 16, 16, 16);
  static const bone = TexRect(64, 32, 16, 16);
  static const coin = TexRect(80, 32, 16, 16);
  static const steel = TexRect(96, 32, 16, 16);
  static const grip = TexRect(112, 32, 16, 16);
  static const nucleus = TexRect(64, 48, 16, 16);
  static const bubble = TexRect(80, 48, 16, 16);
  static const leaf = TexRect(96, 48, 16, 16);
  static const cherry = TexRect(112, 48, 16, 16);
  static const horn = TexRect(32, 64, 16, 16);
  static const spike = TexRect(48, 64, 16, 16);
  static const moss = TexRect(64, 64, 16, 16);
  static const stem = TexRect(80, 64, 16, 16);
  static const blister = TexRect(96, 64, 16, 16);
  static const gold = TexRect(112, 64, 16, 16);
  // (Below: what it has swallowed, relics.dart.)
  static const seed = TexRect(108, 112, 16, 16);
}

const _black = 0xFF000000, _white = 0xFFFFFFFF;

double _noise(double x, double y, int seed, [int wrap = 0]) {
  final x0 = x.floor(), y0 = y.floor();
  final fx = x - x0, fy = y - y0;
  double s(double t) => t * t * (3 - 2 * t);
  int w(int v) => wrap <= 0 ? v : ((v % wrap) + wrap) % wrap;
  final a = slimeHash(w(x0), y0, seed), b = slimeHash(w(x0 + 1), y0, seed);
  final c = slimeHash(w(x0), y0 + 1, seed);
  final d = slimeHash(w(x0 + 1), y0 + 1, seed);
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

/// 0 at [a] to 1 at [b], eased both ends ([b] may be the lower).
double _soft(double x, double a, double b) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Paints [s]'s page, [scale] device texels a texel (side 128 x scale).
Uint32List paintSlimePage(SlimeSpec s, int scale) {
  final size = (slimePageTexels * scale).round();
  final px = Uint32List(size * size);
  final c = s.colors;
  final acrylic = photoTile('acrylic'),
      paper = photoTile('paper'),
      enamel = photoTile('enamel'),
      leather = photoTile('leather'),
      plastic = photoTile('plastic'),
      rubber = photoTile('rubber');

  void fill(TexRect r, int Function(double u, double v, int x, int y) f) {
    final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
    final w = (r.w * scale).round(), h = (r.h * scale).round();
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final u = (i + 0.5) / w, v = (j + 0.5) / h;
        final tx = ((i + 0.5) / scale).floor() + r.x.toInt();
        final ty = ((j + 0.5) / scale).floor() + r.y.toInt();
        px[(y0 + j) * size + x0 + i] = _to15(f(u, v, tx, ty));
      }
    }
  }

  int grain(PhotoTile? t, int col, int x, int y, double gain) =>
      t == null ? col : t.texel(col, x, y, gain: gain);

  final jelly = c['jelly']!, deep = c['deep']!;
  final solid = s.finish == 'solid';
  final glow = s.finish == 'glow';

  /// The jelly at [v] (0 its top .. 1 its foot): lighter on top, its deep
  /// colour gathering low (a glowing one is brightest in its middle).
  int jellyAt(double v) {
    if (glow) {
      final mid = 1 - (v - 0.55).abs() * 2;
      return mixColor(
        shadeColor(jelly, 0.9 + 0.35 * mid),
        deep,
        0.25 * _ramp(v, 0.75, 1),
      );
    }
    final top = shadeColor(jelly, solid ? 1.08 : 1.15);
    return mixColor(top, deep, (solid ? 0.35 : 0.55) * _ramp(v, 0.25, 1.0));
  }

  /// A jelly cube's: deep in the middle of its sides, the light gathered in
  /// its edges, its rim and its foot, its top a paler skin, tiny bubbles
  /// caught in it.
  // (As bright as its own colour goes: whiter, a filter shows only what is
  // behind it, and that looks grey.)
  final top8 = [
    for (final q in const [16, 8, 0]) (jelly >> q) & 0xFF,
  ].reduce(math.max);
  // (Dark jelly stays dark.)
  final pale = math.min(1.0, top8 / 160);
  final bright = shadeColor(
    mixColor(jelly, _white, 0.14 * pale),
    math.min(1.7, 255 / math.max(1, top8)),
  );
  int blockAt(double u, double v) {
    final t = 1 - v, a = (u - 0.5) * 2 * math.pi;
    final off = ((a / (math.pi / 2)) % 1.0 - 0.5).abs() * math.pi / 2;
    double near(double x, double w) => math.exp(-math.pow(x / w, 2).toDouble());
    final low = _soft(t, 0.24, 0), top = _soft(t, 0.9, 0.96);
    final rim = near(t - 0.905, 0.035);
    final edge = near(off, 0.1);
    final wave = _noise(u * 9, v * 5, 17, 9) - 0.5;
    // (How far in from its edges: 0 there .. 1 in the middle of a side.)
    final mid =
        _soft(off, 0.06, 0.62) * _soft(t, 0.03, 0.45) * _soft(t, 0.9, 0.62);
    var col = mixColor(
      shadeColor(jelly, 1.12),
      deep,
      (0.62 * mid + 0.16 * wave).clamp(0.0, 1.0),
    );
    col = mixColor(col, mixColor(jelly, _white, 0.3 * pale), 0.55 * top);
    col = mixColor(
      col,
      shadeColor(mixColor(jelly, _white, 0.12 * pale), 1.3),
      0.7 * low,
    );
    final light = math.max(
      math.max(edge * (1 - 0.7 * top), rim),
      0.6 * edge * low,
    );
    col = mixColor(
      col,
      // (Light held in its corners: brighter jelly, not white.)
      bright,
      light * (solid ? 0.35 : 0.85),
    );
    if (!solid) {
      for (var i = 0; i < 26; i++) {
        final bu = slimeHash(i, 1, 91), bv = 0.08 + 0.84 * slimeHash(i, 2, 91);
        final r = 0.004 + 0.004 * slimeHash(i, 3, 91);
        final d =
            math.sqrt(math.pow(u - bu, 2) + math.pow((v - bv) * 0.32, 2)) / r;
        if (d < 1.4) {
          // (Fainter in dark jelly.)
          col = mixColor(col, _white, 0.3 * _soft(d, 1.4, 0.5) * pale);
        }
      }
    }
    return col;
  }

  // (Where its seeds sit, in radii, and the way out there.)
  final seeds = [
    if (s.surface == 'seeded')
      for (final (t, a) in s.seeds) (s.point(t, a) / s.radius, s.normal(t, a)),
  ];

  // The body: u round it (0.5 its front), v its top (0) to its foot (1).
  fill(SlimeTex.body, (u, v, x, y) {
    var col = s.isBlock ? blockAt(u, v) : jellyAt(v);
    final a = (u - 0.5) * 2 * math.pi;
    switch (s.surface) {
      case 'lumpy':
        final n = _noise(u * 10, v * 6, 3, 10);
        col = mixColor(col, deep, 0.35 * _soft(n, 0.5, 0.74));
        col = mixColor(col, _white, 0.12 * _soft(n, 0.4, 0.2));
      case 'drippy':
        // (Runs down it: soft at their edges, each its own length and
        // wandering a little.)
        final way = u * 7 + 0.1 * math.sin(v * 5 + 2 * math.pi * u);
        final run = slimeHash(way.floor() % 7, 4, 12);
        final st = math.sin(
          (way + 0.05 * _noise(u * 14, v * 6, 5, 14)) * 2 * math.pi + 1.3,
        );
        final from = 0.12 + 0.3 * run;
        col = mixColor(
          col,
          deep,
          0.25 * _soft(st, 0.2, 1) * _soft(v, from, from + 0.35),
        );
        col = mixColor(
          col,
          _white,
          0.12 * _soft(st, -0.3, -1) * _soft(v, 0.05, 0.35),
        );
      case 'bubbly':
        for (var i = 0; i < 2; i++) {
          final cu = u * 12 + i * 0.5, cv = v * 8 + i * 0.37;
          final fu = cu - cu.floor() - 0.5, fv = cv - cv.floor() - 0.5;
          final h = slimeHash(cu.floor(), cv.floor(), 40 + i);
          final r = 0.18 + 0.18 * h;
          final d = math.sqrt(fu * fu + fv * fv);
          if (h > 0.55 && (d - r).abs() < 0.07) {
            col = mixColor(col, _white, 0.35);
          }
        }
      case 'honeycomb':
        // (Cells: a dark wall round each, its middle lighter.)
        final cu = u * 12, cv = v * 7 + ((cu.floor()).isOdd ? 0.5 : 0);
        final fu = cu - cu.floor() - 0.5, fv = cv - cv.floor() - 0.5;
        final edge = math.max(fu.abs() * 1.15, fv.abs() + fu.abs() * 0.5);
        if (edge > 0.42) {
          col = mixColor(col, deep, 0.6);
        } else {
          col = mixColor(col, _white, 0.2 * (1 - edge / 0.42));
        }
      case 'mossy':
        final n = _noise(u * 14, v * 9, 8, 14);
        final top = 1 - _ramp(v, 0.2, 0.9);
        if (n < 0.35 + 0.35 * top) {
          col = mixColor(deep, _black, 0.2 * slimeHash(x, y, 5));
        }
        if (slimeHash(x, y, 9) > 0.9) col = shadeColor(col, 0.7);
      case 'seeded':
        // (Paler by the stalk; a dimple round each seed, lit on its lower
        // lip.)
        col = mixColor(
          col,
          mixColor(jelly, 0xFFFFE8C8, 0.7),
          0.6 * _soft(v, 0.2, 0.0),
        );
        col = mixColor(
          col,
          deep,
          0.35 * _soft(_noise(u * 12, v * 7, 19, 12), 0.45, 0.8),
        );
        final here = s.point(1 - v, a) / s.radius;
        for (final (at, n) in seeds) {
          final off = here - at;
          if (off.length > 0.2) continue;
          final low = -(off.y + 0.6 * (off.x * n.x + off.z * n.z) * n.y);
          final d = off.length / 0.095;
          col = mixColor(
            col,
            shadeColor(deep, 0.75),
            0.75 * _soft(d, 1.15, 0.55),
          );
          final lip = math.exp(-math.pow((d - 1.25) / 0.25, 2));
          col = mixColor(col, _white, 0.3 * lip * _soft(low / 0.095, 0.1, 0.9));
        }
      case 'spiny':
        // (Dark veins.)
        final vein =
            math.sin(u * 40 + math.sin(v * 9) * 3) *
            math.sin(v * 22 + math.sin(u * 13) * 2);
        if (vein.abs() < 0.08) col = mixColor(col, deep, 0.7);
    }
    // A soft gleam high on its front-left, flecks through the jelly.
    if (!solid && !s.isBlock && s.surface != 'mossy') {
      final g = math.exp(
        -math.pow((a + 0.45) / 0.35, 2) - math.pow((v - 0.22) / 0.1, 2),
      );
      col = mixColor(col, _white, 0.5 * g);
      if (slimeHash(x, y, 2) > 0.97) col = mixColor(col, _white, 0.3);
    }
    return grain(solid ? rubber : acrylic, col, x, y, 0.22);
  });
  fill(SlimeTex.pool, (u, v, x, y) {
    final col = mixColor(jellyAt(0.9), deep, 0.2 * v);
    return grain(acrylic, col, x, y, 0.2);
  });
  fill(SlimeTex.stalk, (u, v, x, y) {
    final col = jellyAt(0.3 + 0.4 * u);
    return grain(acrylic, col, x, y, 0.2);
  });
  fill(SlimeTex.blister, (u, v, x, y) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2;
    var col = mixColor(jellyAt(0.3), _white, 0.2 + 0.25 * r);
    if ((u - 0.38) * (u - 0.38) + (v - 0.35) * (v - 0.35) < 0.015) {
      col = mixColor(col, _white, 0.8);
    }
    return col;
  });

  // Eyes, seen from the front (centre 0.5, 0.5).
  final iris = c['eyes']!;
  void eye(TexRect r, {bool second = false}) {
    fill(r, (u0, v, x, y) {
      final u = second ? 1 - u0 : u0;
      final dx = u - 0.5, dy = v - 0.5;
      final rr = math.sqrt(dx * dx + dy * dy) * 2;
      final hi = (u - 0.38) * (u - 0.38) + (v - 0.33) * (v - 0.33) < 0.018;
      final hi2 = (u - 0.62) * (u - 0.62) + (v - 0.64) * (v - 0.64) < 0.005;
      int col;
      switch (s.eyeKind) {
        case 'dots':
        case 'beady':
          col = rr > 0.8 ? shadeColor(iris, 0.6) : iris;
          if (hi) col = mixColor(col, _white, 0.85);
        case 'glow':
          final hot = shadeColor(mixColor(iris, 0xFFFFF8C0, 0.45), 1.3);
          col = mixColor(hot, iris, math.min(1.0, rr * rr));
        case 'sleepy':
          // (A lid of jelly over the top half.)
          col = rr > 0.62
              ? _white
              : mixColor(0xFF101014, iris, 0.7 * rr / 0.62);
          if (hi2) col = _white;
          if (v < 0.52) col = shadeColor(jellyAt(0.4), 0.95);
          if ((v - 0.52).abs() < 0.05) col = shadeColor(jellyAt(0.4), 0.6);
        case 'angry':
          col = rr > 0.6 ? _white : mixColor(0xFF100C0C, iris, 0.75 * rr / 0.6);
          if (hi) col = mixColor(col, _white, 0.85);
          // (A slanted brow: the lid cuts in from the inside top.)
          if (v < 0.2 + 0.4 * u) col = shadeColor(jellyAt(0.4), 0.95);
          if ((v - (0.2 + 0.4 * u)).abs() < 0.05) {
            col = shadeColor(jellyAt(0.4), 0.45);
          }
        case 'many':
        case 'cyclops':
          // (A wet eyeball: veined white, a ringed iris, a slit.)
          col = rr > 0.66
              ? mixColor(0xFFF4ECE0, 0xFFC04040, _ramp(rr, 0.8, 1.0) * 0.5)
              : mixColor(shadeColor(iris, 1.2), shadeColor(iris, 0.55), rr);
          if (rr > 0.7 && math.sin(math.atan2(dy, dx) * 9) > 0.93) {
            col = mixColor(col, 0xFFB02020, 0.5);
          }
          if (rr < 0.66 && dx.abs() < 0.06 + 0.04 * (1 - rr)) {
            col = 0xFF0A0606;
          }
          if (hi) col = mixColor(col, _white, 0.8);
        default: // round, stalks
          col = rr > 0.66
              ? _white
              : rr > 0.6
              ? shadeColor(iris, 0.5)
              : mixColor(0xFF0C0C10, iris, 0.85 * rr / 0.6);
          if (hi) col = mixColor(col, _white, 0.95);
          if (hi2) col = mixColor(col, _white, 0.8);
      }
      return col;
    });
  }

  eye(SlimeTex.eye);
  eye(SlimeTex.eye2, second: true);
  eye(SlimeTex.eyeSmall);
  eye(SlimeTex.eyeSmall2, second: true);

  final mouthC = c['mouth']!;
  fill(SlimeTex.mouth, (u, v, x, y) {
    final col = mixColor(shadeColor(mouthC, 0.55), mouthC, v);
    return grain(rubber, col, x, y, 0.2);
  });
  fill(
    SlimeTex.lip,
    (u, v, x, y) => shadeColor(mixColor(deep, mouthC, 0.3), 0.5),
  );
  fill(SlimeTex.teeth, (u, v, x, y) {
    final t = c['teeth']!;
    return shadeColor(mixColor(t, _white, 0.2 * (1 - u)), 1.05 - 0.25 * u);
  });

  // What floats inside.
  final boneC = c['bone']!;
  fill(SlimeTex.bone, (u, v, x, y) {
    var col = shadeColor(boneC, 1.08 - 0.3 * (v - 0.5).abs() * 2);
    if (slimeHash(x, y, 14) > 0.9) col = shadeColor(col, 0.82);
    return grain(paper, col, x, y, 0.3);
  });
  // The skull: u round it (0.5 its face), v its top to its jaw.
  fill(SlimeTex.skull, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2;
    var col = shadeColor(boneC, 1.08 - 0.3 * side);
    final fx = (u - 0.5) * 4; // the face's width across
    bool socket(double cx) =>
        (fx - cx) * (fx - cx) / 0.16 + (v - 0.45) * (v - 0.45) / 0.016 < 1;
    if (side < 0.5) {
      if (socket(-0.42) || socket(0.42)) col = 0xFF140E0C;
      // (The nose's hole, the teeth's row.)
      if (fx.abs() < 0.13 - (v - 0.58) * 0.8 && v > 0.56 && v < 0.68) {
        col = 0xFF1A1210;
      }
      if (v > 0.76 && v < 0.88 && fx.abs() < 0.6) {
        col = math.sin(fx * 22) > 0.6 ? shadeColor(boneC, 0.5) : col;
        if ((v - 0.82).abs() < 0.012) col = shadeColor(boneC, 0.45);
      }
    }
    if (slimeHash(x, y, 15) > 0.92) col = shadeColor(col, 0.85);
    return grain(paper, col, x, y, 0.3);
  });
  final goldC = c['gold']!;
  fill(SlimeTex.coin, (u, v, x, y) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2;
    var col = shadeColor(goldC, 1.15 - 0.25 * r);
    // (A raised rim and a plain round boss in its middle.)
    if (r > 0.78) col = shadeColor(goldC, 0.85);
    if ((r - 0.38).abs() < 0.06) col = shadeColor(goldC, 0.75);
    return grain(enamel, col, x, y, 0.25);
  });
  fill(SlimeTex.gold, (u, v, x, y) {
    final col = shadeColor(goldC, 0.85 + 0.35 * (1 - (v - 0.5).abs() * 2));
    return grain(enamel, col, x, y, 0.25);
  });
  final steelC = c['steel']!;
  fill(SlimeTex.steel, (u, v, x, y) {
    // (Its edge brighter, a darker groove down its middle.)
    final across = (v - 0.5).abs() * 2;
    var col = shadeColor(steelC, 0.85 + 0.35 * across);
    if (across < 0.12 && u < 0.75) col = shadeColor(steelC, 0.7);
    return grain(enamel, col, x, y, 0.2);
  });
  fill(SlimeTex.grip, (u, v, x, y) {
    var col = shadeColor(mixColor(0xFF4A2E1E, deep, 0.25), 1.0);
    if (math.sin(u * 30 + v * 6) > 0.6) col = shadeColor(col, 0.7);
    return grain(leather, col, x, y, 0.3);
  });
  fill(SlimeTex.nucleus, (u, v, x, y) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2;
    final hot = mixColor(shadeColor(deep, 1.4), _white, 0.35);
    final col = mixColor(hot, shadeColor(deep, 0.8), r);
    return _noise(u * 6, v * 6, 4) > 0.7 ? shadeColor(col, 0.8) : col;
  });
  fill(SlimeTex.bubble, (u, v, x, y) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2;
    return mixColor(_white, jellyAt(0.4), 0.6 - 0.4 * r);
  });

  // Toppings.
  final topC = c['top']!;
  fill(SlimeTex.leaf, (u, v, x, y) {
    var col = shadeColor(topC, 0.85 + 0.3 * u);
    // (A vein down its middle, finer ones off it.)
    if ((v - 0.5).abs() < 0.05) col = shadeColor(col, 1.2);
    if (math.sin(u * 18 - (v - 0.5).abs() * 12) > 0.85) {
      col = shadeColor(col, 0.85);
    }
    return grain(paper, col, x, y, 0.2);
  });
  fill(SlimeTex.stem, (u, v, x, y) {
    final col = shadeColor(mixColor(topC, 0xFF5A4020, 0.35), 0.9 + 0.2 * v);
    return grain(paper, col, x, y, 0.2);
  });
  fill(SlimeTex.cherry, (u, v, x, y) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2;
    var col = shadeColor(topC, 1.15 - 0.4 * r);
    if ((u - 0.36) * (u - 0.36) + (v - 0.32) * (v - 0.32) < 0.012) {
      col = mixColor(col, _white, 0.75);
    }
    return grain(plastic, col, x, y, 0.2);
  });
  fill(SlimeTex.snow, (u, v, x, y) {
    var col = shadeColor(topC, 1.05 - 0.15 * v);
    if (slimeHash(x, y, 21) > 0.86) col = mixColor(col, 0xFFB8D8F0, 0.4);
    return grain(paper, col, x, y, 0.25);
  });
  fill(SlimeTex.horn, (u, v, x, y) {
    var col = shadeColor(mixColor(topC, _black, 0.15 * u), 1.1 - 0.3 * u);
    if (math.sin(u * 40) > 0.7) col = shadeColor(col, 0.85);
    return grain(paper, col, x, y, 0.25);
  });
  fill(SlimeTex.spike, (u, v, x, y) {
    final col = mixColor(deep, topC, u);
    return shadeColor(col, 0.8 + 0.35 * u);
  });
  fill(SlimeTex.moss, (u, v, x, y) {
    final col = shadeColor(deep, 0.7 + 0.5 * u * slimeHash(x, y, 3));
    return grain(paper, col, x, y, 0.3);
  });
  if (s.surface == 'seeded') {
    fill(SlimeTex.seed, (u, v, x, y) {
      final col = mixColor(c['bone']!, 0xFFE0A030, 0.45 + 0.4 * v);
      return grain(
        paper,
        shadeColor(col, 1.1 - 0.3 * (u - 0.5).abs()),
        x,
        y,
        0.3,
      );
    });
  }
  // What it has swallowed.
  for (final t in s.relics) {
    final r = relicPatches[t.kind]!;
    final w = (r.w * scale).round(), h = (r.h * scale).round();
    final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
    final got = Relic.of(t.kind)
        .paint(w, h, t.stage, bone: c['bone']!, steel: c['steel']!);
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final v = got[j * w + i];
        px[(y0 + j) * size + x0 + i] = v == 0 ? 0 : _to15(v);
      }
    }
  }
  return px;
}
