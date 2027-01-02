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
    show PhotoTile, TexRect, mixColor, photoTile, shadeColor, weaponTileGrain;
import 'package:engine3d/engine3d.dart' show Vector3;

import 'flesh.dart';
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

  /// The jelly's picture: flesh, which has more to show, has the room a
  /// swallowed thing's would take (none with nothing swallowed).
  static TexRect bodyOf(SlimeSpec s) =>
      s.isFlesh && s.relics.isEmpty ? flesh : body;
  static const flesh = TexRect(0, 80, 104, 48);
  static const vein = TexRect(124, 112, 4, 16);

  /// A fleshy one's flat top ([SlimeSpec.crownUv]).
  static const crown = TexRect(104, 80, 24, 24);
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
  final bed = s.veins == 'none' || s.finish != 'solid' ? null : _VeinBed(s);
  int skinAt(double u, double v, int x, int y) {
    if (s.isFlesh) {
      // (As fine as it is painted: the tile over and over, not stretched.)
      return fleshColor(s, u, v, (u * 416).floor(), (v * 192).floor());
    }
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
  }

  final made = s.material != 'none';
  fill(SlimeTex.bodyOf(s), (u, v, x, y) {
    final col = skinAt(u, v, x, y);
    final out = bed == null ? col : bed.over(col, u, v);
    return made ? slimeMaterial(s, out, u, v) : out;
  });
  if (s.hasCrown) {
    fill(SlimeTex.crown, (u, v, x, y) {
      final (t, a) = s.crownAt(u, v);
      final u1 = a / (2 * math.pi) + 0.5, v1 = s.skinV(t);
      final col = fleshColor(s, u1, v1, (u * 96).floor(), (v * 96).floor());
      final out = bed == null ? col : bed.over(col, u1, v1);
      return made ? slimeMaterial(s, out, u1, v1) : out;
    });
  }
  fill(SlimeTex.pool, (u, v, x, y) {
    if (s.base == 'wetPool') return _wetPool(s, u, v);
    final col = grain(acrylic, mixColor(jellyAt(0.9), deep, 0.2 * v), x, y, 0.2);
    // (What it is made of runs out into its pool; nothing is frozen there.)
    return made && s.material != 'frozen'
        ? slimeMaterial(s, col, u, 0.6 + 0.4 * v)
        : col;
  });
  fill(SlimeTex.stalk, (u, v, x, y) {
    final col = grain(acrylic, jellyAt(0.3 + 0.4 * u), x, y, 0.2);
    return made && s.material != 'frozen'
        ? slimeMaterial(s, col, v, 0.3 + 0.4 * u)
        : col;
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
        case 'bloodshot':
          col = _bloodshot(s, u - 0.5, v - 0.5);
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

  // (Flesh's eyes have lids, their edge as wet as a lip.)
  if (s.maw || (s.isFlesh && s.eyes.isNotEmpty)) _paintMaw(s, fill);
  if (s.veins != 'none') {
    fill(SlimeTex.vein, (u, v, x, y) => _veinColor(s, u, v));
  }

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

/// How near the edge between two cells ([x], [y]) is (0: on it), the cells
/// the same again every [wrap] across; and a number of its own cell's.
(double, double) _cell(double x, double y, int seed, int wrap) {
  final i = x.floor(), j = y.floor();
  var a = 9.0, b = 9.0, id = 0.0;
  for (var dj = -1; dj <= 1; dj++) {
    for (var di = -1; di <= 1; di++) {
      final ci = ((i + di) % wrap + wrap) % wrap;
      final cx = i + di + 0.15 + 0.7 * slimeHash(ci, j + dj, seed);
      final cy = j + dj + 0.15 + 0.7 * slimeHash(ci, j + dj, seed + 9);
      final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
      if (d < a) {
        b = a;
        a = d;
        id = slimeHash(ci, j + dj, seed + 5);
      } else if (d < b) {
        b = d;
      }
    }
  }
  return (b - a, id);
}

/// How light [c] is, 0-1.
double _lum(int c) =>
    (((c >> 16) & 255) * 0.3 + ((c >> 8) & 255) * 0.59 + (c & 255) * 0.11) /
    255;

/// [col], the body's own picture at ([u] round it, 0.5 its front; [v] its
/// top 0 to its foot 1), as what [s] is painted as ([SlimeSpec.material]):
/// the light and dark of its own look kept, so its folds, muscles and
/// gleams still read.
int slimeMaterial(SlimeSpec s, int col, double u, double v) {
  final c = s.colors;
  final jelly = c['jelly']!, deep = c['deep']!, vein = c['vein']!;
  final l = _lum(col);
  switch (s.material) {
    case 'marble':
      // White stone, stained a little with its own colour, clouded and
      // veined.
      final stone = mixColor(0xFFFAF7F2, jelly, 0.06);
      var out = shadeColor(stone, (0.84 + 0.26 * l).clamp(0.8, 1.06));
      final w = _noise(u * 4, v * 3, 52, 4) - 0.5;
      out = mixColor(
        out,
        mixColor(stone, vein, 0.3),
        0.5 * _soft(_noise(u * 6 + w, v * 4, 51, 6), 0.45, 0.85),
      );
      // (Its own colour soaked up into it from its foot.)
      out = mixColor(
        out,
        mixColor(jelly, deep, 0.3),
        0.8 *
            _soft(v + 0.22 * (_noise(u * 14, v * 3, 55, 14) - 0.5), 0.7, 1.0),
      );
      final big = (_noise(u * 5 + 1.6 * w, v * 3.2 + 1.2 * w, 53, 5) - 0.5)
          .abs();
      final ink = shadeColor(vein, 0.55);
      out = mixColor(out, ink, 0.95 * _soft(big, 0.045, 0.005));
      out = mixColor(out, vein, 0.3 * _soft(big, 0.16, 0.04));
      final fine = (_noise(u * 12 + 2 * w, v * 8 - w, 54, 12) - 0.5).abs();
      return mixColor(out, ink, 0.6 * _soft(fine, 0.024, 0.0));
    case 'porcelain':
      // A white glaze, its own dark pooled in the hollows, crazed all
      // over, its breaks mended with gold.
      final glaze = mixColor(0xFFFBF9F4, jelly, 0.1);
      var out = shadeColor(glaze, (0.74 + 0.4 * l).clamp(0.62, 1.1));
      out = mixColor(out, mixColor(glaze, deep, 0.6), 0.5 * _soft(l, 0.42, 0.12));
      final (craze, _) = _cell(u * 22, v * 10, 61, 22);
      out = mixColor(out, shadeColor(deep, 0.6), 0.5 * _soft(craze, 0.06, 0.0));
      final w = 0.5 * (_noise(u * 9, v * 6, 64, 9) - 0.5);
      final (seam, _) = _cell(u * 5 + w, v * 2.4 + w, 62, 5);
      final gold = c['gold']!;
      final lit = 0.78 + 0.6 * _noise(u * 48, v * 30, 63, 48);
      out = mixColor(out, shadeColor(gold, 0.5), 0.6 * _soft(seam, 0.1, 0.05));
      return mixColor(out, shadeColor(gold, lit), _soft(seam, 0.065, 0.035));
    case 'oilslick':
      // Black, a film of every colour swimming on it.
      final dark = mixColor(shadeColor(col, 0.3), 0xFF07070B, 0.55);
      final w = _noise(u * 4, v * 3, 71, 4);
      final ph = 2.6 * w + 1.3 * v + 0.9 * _noise(u * 9, v * 7, 72, 9);
      int wave(double at) =>
          (255 * (0.5 + 0.5 * math.cos(2 * math.pi * (ph + at)))).round();
      final film =
          0xFF000000 | wave(0) << 16 | wave(0.33) << 8 | wave(0.67);
      final thick = _soft(_noise(u * 6, v * 4.5, 73, 6), 0.28, 0.66);
      final out = mixColor(dark, film, 0.08 + 0.62 * thick * thick);
      return mixColor(out, _white, 0.55 * _soft(l, 0.72, 1.0));
    case 'frozen':
      // A dark knot in the middle of it, seen through each side, threads
      // reaching out of it; fine white cracks through the ice round it.
      final n = s.isBlock || s.shape == 'cube' ? 4 : 2;
      final x = ((u * n + 0.5) % 1.0 - 0.5) * 4 / n, y = (v - 0.56) * 1.15;
      final r = math.sqrt(x * x + y * y);
      final g = math.atan2(y, x) / (2 * math.pi) * 9 + 9;
      final k = _noise(g, r * 7, 81, 9);
      final body = _soft(r, 0.27 + 0.14 * k, 0.12);
      final thread =
          _soft((k - 0.5).abs(), 0.09, 0.0) * _soft(r, 0.5, 0.2);
      var out = mixColor(
        col,
        shadeColor(vein, 1.1),
        0.95 * math.max(body, 0.8 * thread),
      );
      out = mixColor(out, shadeColor(vein, 0.2), 0.8 * _soft(r, 0.15, 0.03));
      final (crack, _) = _cell(u * 10, v * 5, 82, 10);
      return mixColor(
        out,
        _white,
        0.4 * _soft(crack, 0.035, 0.0) * _soft(r, 0.1, 0.3),
      );
  }
  return col;
}

/// The light the detail is painted under: from above, in front, to its right.
final _light = Vector3(-0.35, 0.75, 0.56).normalized();

/// A fleshy body's picture at ([u], [v]): its folds or muscles shaded as the
/// light falls across them, wet on their swells.
int fleshColor(SlimeSpec s, double u, double v, int x, int y) {
  final c = s.colors;
  final jelly = c['jelly']!, deep = c['deep']!;
  final fat = c['fat']!, vein = c['vein']!;
  final t = s.skinT(v), a = (u - 0.5) * 2 * math.pi;
  final p = s.fleshAt(t, a);
  double lit(double here, double there, double k) =>
      ((here - there) * k).clamp(-1.0, 1.0);
  final foot = _soft(t, 0.14, 0.0);
  int col;
  double wet;
  if (s.surface == 'brain') {
    final h = brainFold(p), d = brainDent(p);
    final slope = lit(h, brainFold(p + _light * 0.06), 1.5);
    final fine = lit(d, brainDent(p + _light * 0.03), 0.8);
    col = mixColor(jelly, deep, 0.92 * _soft(h, 0.72, 0.12));
    // (Blood shows through by the grooves; the tops are paler.)
    col = mixColor(col, vein, 0.22 * _soft(h, 0.9, 0.55));
    col = mixColor(col, _white, 0.16 * _soft(h, 0.86, 1.0));
    final tone = fleshNoise(p.x * 2.4, p.y * 2.4, p.z * 2.4, 71) - 0.5;
    col = mixColor(col, tone > 0 ? fat : vein, tone.abs() * 0.5);
    col = shadeColor(col, 1 + 0.34 * slope + 0.1 * fine - 0.1 * (1 - d));
    final red = brainVessel(p) * _soft(h, 0.25, 0.6);
    col = mixColor(col, vein, 0.75 * red);
    wet = _soft(slope, 0.3, 0.85) * _soft(h, 0.5, 0.85);
  } else if (s.surface == 'raw') {
    final h = rawBulge(p), d = rawCrease(p);
    final slope = lit(h, rawBulge(p + _light * 0.07), 2.6);
    final fine = lit(d, rawCrease(p + _light * 0.02), 0.7);
    final tone = fleshNoise(p.x * 3.6, p.y * 3.6, p.z * 3.6, 85);
    final spot = fleshNoise(p.x * 13, p.y * 13, p.z * 13, 86);
    col = mixColor(jelly, deep, 0.62 * _soft(h, 0.55, 0.15));
    col = mixColor(col, fat, 0.4 * _soft(tone, 0.5, 0.85) * _soft(h, 0.4, 0.8));
    col = mixColor(col, vein, 0.34 * _soft(tone, 0.45, 0.15));
    col = shadeColor(col, 0.93 + 0.14 * spot);
    col = mixColor(col, vein, 0.5 * brainVessel(p * 1.25));
    col = shadeColor(col, 1 + 0.3 * slope + 0.1 * fine - 0.16 * (1 - d));
    if (s.maw && a.abs() < 1.4) {
      // (Stretched red round the lips, drawn into creases that run to them.)
      final (x, y) = s.mawXY(t, a);
      final e = math.sqrt(x * x + y * y);
      final near = _soft(e, 1.75, 1.0);
      final ray = 0.5 + 0.5 * math.sin(math.atan2(y, x) * 30 + 5 * tone);
      col = mixColor(
        col,
        mixColor(c['gum']!, c['mouth']!, 0.3),
        0.62 * near * near,
      );
      col = shadeColor(col, 1 - 0.2 * near * ray * _soft(e, 1.0, 1.15));
    }
    wet = _soft(slope, 0.16, 0.6) * _soft(spot, 0.3, 0.62) * _soft(d, 0.3, 1);
  } else {
    final (e1, e2) = s.skinWays(t, a);
    final m = muscleOn(p, e1, e2), g = m.grain;
    final h = muscleSwell(m.gap);
    final slope = lit(
      h,
      muscleSwell(muscleOn(p + _light * 0.06, e1, e2).gap),
      1.3,
    );
    // (Each muscle its own red, its grain running one way.)
    final own = slimeHash(m.id, 3, 62);
    final f1 = 0.5 - 0.5 * muscleFibre(p, g);
    col = mixColor(jelly, deep, 0.15 + 0.5 * own);
    col = mixColor(col, deep, 0.42 * _soft(f1, 0.4, 0.85));
    col = shadeColor(col, 0.93 + 0.16 * _soft(f1, 0.6, 0.2));
    // Marbling: fine threads of fat through it, with the grain and across.
    final thread = marbling(p, g, e1, e2);
    col = mixColor(col, fat, 0.72 * thread);
    // The fat between them: pink where it meets the red, creamy in its middle.
    final wide =
        0.03 + 0.07 * fleshNoise(p.x * 1.4 + 4, p.y * 1.4, p.z * 1.4, 67);
    final edge = _soft(m.gap, wide * 1.5, wide * 0.75);
    final pink = mixColor(fat, jelly, 0.34);
    final cream = mixColor(
      pink,
      shadeColor(fat, 0.94 + 0.16 * fleshNoise(p.x * 9, p.y * 9, p.z * 9, 68)),
      _soft(m.gap, wide, wide * 0.25),
    );
    col = mixColor(col, cream, edge);
    col = shadeColor(col, 1 + 0.3 * slope);
    wet =
        _soft(slope, 0.22, 0.8) *
        (1 - 0.6 * edge) *
        _soft(fleshNoise(p.x * 11, p.y * 5, p.z * 11, 69), 0.35, 0.6);
  }
  // (Darker and bloodier by its foot; mixed with its dark, pale fat is grey.)
  col = shadeColor(mixColor(col, jelly, 0.3 * foot), 1 - 0.42 * foot);
  col = mixColor(col, 0xFFFFF4EC, 0.62 * wet * (1 - foot));
  return _rub('hide', col, x, y, 0.16);
}

/// [col] with the grain of the weapons' photo tile [tile] at ([x], [y]).
int _rub(String tile, int col, int x, int y, double gain) {
  final k = weaponTileGrain(tile, x, y) * gain;
  return k < 0
      ? mixColor(col, mixColor(col, _black, 0.75), -k)
      : mixColor(col, _white, k);
}

/// A real eye at ([dx], [dy]) from its middle (half its width 0.5): a wide
/// pupil in a threaded iris, the white gone yellow and shot with blood.
int _bloodshot(SlimeSpec s, double dx, double dy) {
  final iris = s.colors['eyes']!, vein = s.colors['vein']!;
  final r = math.sqrt(dx * dx + dy * dy) * 2, g = math.atan2(dy, dx);
  const edge = 0.56, pupil = 0.25;
  int col;
  if (r > edge) {
    col = mixColor(0xFFF2E8DA, 0xFFD8A890, _soft(r, 0.72, 1.0));
    // (Vessels in from its rim, forking as they come.)
    final bend = 0.35 * math.sin(r * 13 + 2) + 0.2 * math.sin(r * 23);
    var red = 0.0;
    for (final (n, w, to) in const [(7.0, 0.2, 0.58), (12.0, 0.16, 0.72)]) {
      final x = (g + bend / n * 3) / (2 * math.pi) * n + n;
      final f = (x - x.floor() - 0.5).abs() * 2;
      final much = 0.5 + 0.5 * slimeHash(x.floor() % n.toInt(), 1, 98);
      red = math.max(red, much * _soft(f, w, 0.0) * _soft(r, to, to + 0.14));
    }
    col = mixColor(col, vein, 0.85 * red + 0.3 * _soft(r, 0.84, 1.0));
    col = mixColor(col, 0xFF2A1A1A, 0.6 * _soft(r, edge + 0.07, edge));
  } else {
    final thread = _noise(g / (2 * math.pi) * 30 + 30, r * 4, 99, 30);
    col = mixColor(
      shadeColor(mixColor(iris, 0xFFE8D090, 0.35), 1.1),
      shadeColor(iris, 0.5),
      _soft(r, 0.3, edge),
    );
    col = shadeColor(col, 0.72 + 0.6 * thread);
    col = mixColor(col, 0xFF050304, _soft(r, pupil + 0.05, pupil));
  }
  // (Shadowed under its lid; the light in it.)
  col = shadeColor(col, 1 - 0.35 * _soft(dy, -0.18, -0.48));
  final gleam = math.exp(
    -math.pow((dx + 0.11) / 0.075, 2) - math.pow((dy + 0.13) / 0.055, 2),
  );
  return mixColor(col, _white, math.min(0.95, 1.3 * gleam));
}

/// A vein's picture: a soft light along its top, its blood darker at its foot.
/// A thick wet pool: [u] round it, [v] from under the slime (0) to its rim
/// (1): dark where it is deep, thin and bright by the rim, the light caught
/// where its edge rounds over.
int _wetPool(SlimeSpec s, double u, double v) {
  final jelly = s.colors['jelly']!, deep = s.colors['deep']!;
  final a = u * 2 * math.pi, x = math.cos(a), z = math.sin(a);
  double n(double by, int seed) =>
      fleshNoise(x * by + 9, z * by + 9, v * 2.5, seed);
  var col = mixColor(
    shadeColor(deep, 0.55),
    mixColor(jelly, deep, 0.3),
    _soft(v + 0.16 * (n(3, 91) - 0.5), 0.05, 0.86),
  );
  col = mixColor(col, shadeColor(jelly, 1.12), 0.55 * _soft(v, 0.84, 0.98));
  double ridge(double at, double wide) =>
      math.exp(-math.pow((v - at) / wide, 2).toDouble());
  final edge = ridge(0.79 + 0.14 * (n(4, 92) - 0.5), 0.02 + 0.035 * n(6, 96));
  col = mixColor(col, 0xFFFFF0EC, 0.8 * edge * _soft(n(4.2, 93), 0.47, 0.68));
  final sheen = ridge(0.47 + 0.16 * (n(2.2, 94) - 0.5), 0.08);
  return mixColor(col, 0xFFFFE4E0, 0.34 * sheen * _soft(n(2.6, 95), 0.5, 0.72));
}

/// The skin round raised veins: blue with what is under it, and drawn in where
/// it meets them.
class _VeinBed {
  _VeinBed(this.s) {
    for (final v in s.veinList) {
      final pts = [for (final (t, a) in v.places) s.fleshAt(t, a) * k];
      for (var i = 0; i + 1 < pts.length; i++) {
        final bit = (pts[i], pts[i + 1], v.radii[i]);
        // (Every square of the picture it comes near.)
        for (var c = 0; c < _w * _h; c++) {
          final (at, wide) = _squares[c];
          final near = (at - (pts[i] + pts[i + 1]) * 0.5).length;
          if (near < wide + (pts[i + 1] - pts[i]).length / 2 + 3 * v.radii[i]) {
            (_bits[c] ??= []).add(bit);
          }
        }
      }
    }
  }
  final SlimeSpec s;
  double get k => 0.5 * s.u;
  static const _w = 40, _h = 20;
  final _bits = List<List<(Vector3, Vector3, double)>?>.filled(_w * _h, null);

  Vector3 _at(double u, double v) =>
      s.fleshAt(s.isFlesh ? s.skinT(v) : 1 - v, (u - 0.5) * 2 * math.pi) * k;

  /// Each square's middle, and how far its corners are from there.
  late final _squares = [
    for (var c = 0; c < _w * _h; c++)
      () {
        final u = c % _w, v = c ~/ _w;
        final mid = _at((u + 0.5) / _w, (v + 0.5) / _h);
        var wide = 0.0;
        for (final (x, y) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
          final d = (_at((u + x) / _w, (v + y) / _h) - mid).length;
          wide = math.max(wide, d * 1.15);
        }
        return (mid, wide);
      }(),
  ];

  int over(int col, double u, double v) {
    final c =
        (v * _h).floor().clamp(0, _h - 1) * _w +
        (u * _w).floor().clamp(0, _w - 1);
    final bits = _bits[c];
    if (bits == null) return col;
    final p = _at(u, v);
    var x = 9.0;
    for (final (a, b, r) in bits) {
      final way = b - a, l = way.length2;
      final f = l < 1e-12 ? 0.0 : ((p - a).dot(way) / l).clamp(0.0, 1.0);
      x = math.min(x, (p - a - way * f).length / r);
    }
    if (x > 3) return col;
    final vein = s.colors['vein']!;
    final blue = mixColor(col, vein, 0.5 * _soft(x, 2.9, 1.1));
    return shadeColor(blue, 1 - 0.4 * _soft(x, 1.5, 0.95));
  }
}

int _veinColor(SlimeSpec s, double u, double v) {
  final vein = s.colors['vein']!;
  final top = math.exp(-math.pow((u - 0.42) / 0.16, 2).toDouble());
  final skin = mixColor(vein, s.colors['jelly']!, 0.3);
  return mixColor(shadeColor(skin, 0.78), mixColor(vein, _white, 0.3), top);
}

/// A maw's pictures: its lip and gums, its throat and tongue, its teeth.
void _paintMaw(
  SlimeSpec s,
  void Function(TexRect r, int Function(double u, double v, int x, int y) f)
  fill,
) {
  final c = s.colors;
  final gum = c['gum']!, mouth = c['mouth']!, tooth = c['teeth']!;
  final skin = c['jelly']!;
  final rubber = photoTile('rubber');
  int grain(PhotoTile? t, int col, int x, int y, double gain) =>
      t == null ? col : t.texel(col, x, y, gain: gain);
  // (Across it: once from a corner to the middle of a lip.)
  fill(SlimeTex.lip, (u, v, x, y) {
    if (v < 0.5) {
      // The lip: its skin turning to wet red, drawn in fine creases.
      final k = v * 2;
      final crease = _noise(u * 15, k * 2.2, 31);
      var col = mixColor(skin, mixColor(gum, mouth, 0.3), _soft(k, 0.02, 0.62));
      col = shadeColor(col, 0.8 + 0.34 * _soft(crease, 0.25, 0.7));
      final shine =
          math.exp(-math.pow((k - 0.44) / 0.1, 2)) *
          _soft(_noise(u * 3, 3.3, 32), 0.3, 0.75) *
          (0.6 + 0.4 * crease);
      col = mixColor(col, 0xFFFFF0EC, 0.5 * shine);
      return grain(
        rubber,
        mixColor(col, shadeColor(mouth, 0.6), 0.7 * _soft(k, 0.72, 1.0)),
        x,
        y,
        0.14,
      );
    }
    // The gums: dark under the lip, pale and swollen over each root.
    final k = (v - 0.5) * 2;
    final swell = 0.5 + 0.5 * math.cos(u * 2 * math.pi * 3.5);
    var col = mixColor(gum, mouth, 0.55 * _soft(k, 0.35, 0.0));
    col = shadeColor(col, 0.84 + 0.26 * swell * _soft(k, 0.1, 0.5));
    final red = _noise(u * 18, k * 3, 33);
    col = mixColor(col, mouth, 0.35 * _soft(red, 0.6, 0.85));
    final shine =
        math.exp(-math.pow((k - 0.46) / 0.11, 2)) * _soft(swell, 0.5, 0.95);
    return grain(rubber, mixColor(col, 0xFFFFF4F0, 0.55 * shine), x, y, 0.12);
  });
  fill(SlimeTex.mouth, (u, v, x, y) {
    if (v < 0.48) {
      // Down the throat: black, ribbed red nearer its front.
      final k = v / 0.48;
      final rib = 0.5 + 0.5 * math.sin(k * 26 + math.sin(u * 9));
      final col = mixColor(
        shadeColor(mouth, 0.16),
        mixColor(mouth, gum, 0.35),
        _soft(k, 0.25, 1.0) * (0.72 + 0.28 * rib),
      );
      return grain(rubber, col, x, y, 0.14);
    }
    // The tongue: rough, its middle dark, its back in shadow. (u round it,
    // its top at 0.)
    final k = (v - 0.48) / 0.52;
    final top = math.min(u, 1 - u) * 2;
    var col = mixColor(gum, mouth, 0.18 + 0.5 * _soft(k, 0.5, 0.0));
    col = mixColor(col, mouth, 0.5 * _soft(top, 0.07, 0.0));
    col = mixColor(col, mixColor(gum, _white, 0.4), 0.3 * slimeHash(x, y, 34));
    return grain(rubber, shadeColor(col, 1.06 - 0.4 * top), x, y, 0.16);
  });
  // A tooth: [u] from its root to its edge, [v] round it (0.5 its front).
  fill(SlimeTex.teeth, (u, v, x, y) {
    final side = (v - 0.5).abs() * 2; // 0 in front .. 1 behind
    // (The gum comes down round it, lower between it and the next.)
    final line = 0.045 + 0.3 * side * side;
    var col = mixColor(
      mixColor(tooth, 0xFFB98A48, 0.5),
      tooth,
      _soft(u, 0.02, 0.5),
    );
    // (Greyer and thinner at its edge; fine lines down it.)
    col = mixColor(col, 0xFF9AA4AC, 0.28 * _soft(u, 0.82, 1.0));
    col = shadeColor(col, 1.08 - 0.34 * side);
    final crack = _noise(v * 22, u * 1.6, 35);
    col = mixColor(col, 0xFF8A6A3C, 0.3 * _soft(crack, 0.68, 0.9));
    col = mixColor(
      col,
      _white,
      0.75 *
          math.exp(-math.pow((side - 0.16) / 0.1, 2)) *
          math.exp(-math.pow((u - 0.46) / 0.24, 4)),
    );
    final root = _soft(u, line + 0.1, line);
    col = mixColor(col, shadeColor(mixColor(gum, mouth, 0.5), 0.7), 0.6 * root);
    if (u < line) col = gum;
    return _rub('bone', col, x, y, 0.14);
  });
}
