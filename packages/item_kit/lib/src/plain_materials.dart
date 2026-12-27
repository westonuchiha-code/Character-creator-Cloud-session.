/// Materials and valuables (plain items), to craft with or sell: an ore
/// lump, an ingot, a bolt of cloth, a leather roll, a wood bundle, a rope
/// coil; a statuette, a goblet, a crown, a coin pouch, a pearl in its
/// shell, a pocket watch, a music box, a camera, a rare trading card and
/// a gold record. Each is shaped by the one thing that tells it apart.
/// Real sizes; parts stand on each other or a little apart, never into
/// each other (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart' show Tex;
import 'paint.dart';
import 'plain_build.dart';
import 'plain_keyitems.dart' show circuitArt;
import 'plain_shapes.dart';

const _white = 0xFFF4EFE2, _steel = 0xFFB9BEC6, _dark = 0xFF26262B;

final Map<String, PlainBuilder> materialBuilders = {
  'ore': _ore,
  'ingot': _ingot,
  'cloth': _cloth,
  'leather': _leather,
  'wood': _wood,
  'rope': _rope,
  'statuette': _statuette,
  'goblet': _goblet,
  'crown': _crown,
  'coinPouch': _coinPouch,
  'pearl': _pearl,
  'watch': _watch,
  'musicBox': _musicBox,
  'camera': _camera,
  'card': _card,
  'record': _record,
};

/// Bare metal by the colourway: gold and copper tarnish ('brass'), the
/// rest are steel-like.
String _metal(PlainBuild b) => switch (b.way.id) {
  'gold' || 'copper' || 'bronze' || 'rose' => 'brass',
  _ => 'metal',
};

// c: rock, metal, shine.
void _ore(PlainBuild b) {
  final c = b.c;
  // (Two crooked sheets of metal run through the rock: where they come
  // out on its broken faces they are veins, going on from face to face.)
  double sheet(Vector3 p, int k) {
    final q = p * 1000;
    return k == 0
        ? q.x * 0.55 +
              q.y * 0.8 -
              14 +
              3.2 * math.sin(q.z * 0.21 + q.x * 0.1) +
              1.5 * math.sin(q.x * 0.47 + q.y * 0.3)
        : q.x * 0.9 -
              q.y * 0.45 +
              19 +
              2.8 * math.sin(q.z * 0.19 + 1) +
              1.4 * math.sin(q.y * 0.5);
  }

  // (Few faces, so each break is a big one with a sharp edge.)
  final planes = <(Vector3, double)>[
    (v3(0, -1, 0), 0.021),
    (v3(0.3, 1, 0.12), 0.019),
    (v3(-0.8, 0.7, 0.35), 0.0245),
    (v3(0.95, 0.4, 0.4), 0.0275),
    (v3(0.12, 0.3, 1), 0.0225),
    (v3(-0.9, -0.15, 0.7), 0.0305),
    (v3(-0.4, 0.35, -1), 0.0245),
    (v3(0.8, -0.1, -0.8), 0.0285),
    (v3(1, -0.7, 0.2), 0.0315),
  ];
  final mid = v3(0.004, 0.021, 0);
  Tex rock(int w, int h, Vector3 Function(double u, double v) at) {
    // (Which face this is, and the ones it breaks off against.)
    final m = at(0.5, 0.5) - mid;
    double off(int i, Vector3 q) =>
        planes[i].$2 - q.dot(planes[i].$1.normalized());
    var on = 0;
    for (var i = 1; i < planes.length; i++) {
      if (off(i, m).abs() < off(on, m).abs()) on = i;
    }
    final tone = const [0.7, 1.0, 0.78, 0.7, 1.0, 0.8, 0.8, 1.0, 0.6][on];
    final base = on == 1 || on == 4 || on == 7
        ? mix(c[0], 0xFFFFFFFF, 0.16)
        : shade(c[0], tone);
    return b.art(
      'plastic',
      base,
      w,
      h,
      (a) {
        for (var y = 0; y < h; y++) {
          for (var x = 0; x < w; x++) {
            final p = at((x + 0.5) / w, (y + 0.5) / h);
            // (Broken in slabs, a crack here and there.)
            final lay =
                p.y * 1000 * 0.9 + p.x * 1000 * 0.35 + 2 * math.sin(p.z * 130);
            final t = (lay / 7).floor();
            if (t.isEven) a.px(x, y, shade(base, 0.9));
            if (lay - t * 7 < 0.6 && t % 3 == 0) a.px(x, y, shade(base, 0.55));
            var edge = 1.0;
            for (var i = 0; i < planes.length; i++) {
              if (i != on) edge = math.min(edge, off(i, p - mid));
            }
            // (Fresh breaks are paler along their edges.)
            if (edge < 0.0008) a.px(x, y, mix(base, 0xFFFFFFFF, 0.28));
            for (var k = 0; k < 2; k++) {
              final s = sheet(p, k).abs();
              final wide =
                  (k == 0 ? 4.4 : 2.8) +
                  1.3 * math.sin(p.x * 210 + p.z * 160 + k);
              if (s < wide) {
                final lit = s < wide * 0.3;
                a.px(x, y, lit ? c[2] : c[1], as: 'brass');
              } else if (s < wide + 1.1) {
                a.px(x, y, shade(base, 0.4));
              }
            }
          }
        }
      },
      edge: 'none',
      wearK: 0.5,
    );
  }

  cutLump(b.s, mid, planes, texel: 0.0011, paint: rock);
  // (Crystals of the metal grown out of the veins, each standing on one
  // of the broken faces.)
  final metal = b.art('brass', c[1], 12, 16, (a) {
    a.rect(0, 0, 3, 16, c[2]);
    a.rect(6, 0, 3, 16, mix(c[1], c[2], 0.5));
    a.rect(9, 0, 3, 16, shade(c[1], 0.7));
  }, edge: 'none');
  void crystal(int face, double u, double v, double r, double h, double lean) {
    final (n0, d) = planes[face];
    final n = n0.normalized();
    final e = v3(0, 1, 0).cross(n).normalized(), g = n.cross(e);
    final o = mid + n * (d + 0.0002) + e * u + g * v;
    turned(
      b.s,
      o,
      [(r, 0), (r * 1.05, h * 0.62), (0, h)],
      metal,
      axis: n,
      sides: 5,
      phase: lean,
      end0: false,
    );
  }

  crystal(1, -0.003, 0.004, 0.0078, 0.023, 0.1);
  crystal(1, 0.0085, -0.004, 0.0056, 0.014, 0.5);
  crystal(4, 0.009, 0.004, 0.0062, 0.013, 0.3);
  crystal(4, -0.004, -0.001, 0.0044, 0.008, 0.7);
  // (Chips broken off beside it, one of them all metal.)
  cutLump(
    b.s,
    v3(-0.0265, 0.0062, 0.038),
    [
      (v3(0, -1, 0), 0.0062),
      (v3(0.3, 1, 0.2), 0.006),
      (v3(1, 0.4, 0.2), 0.0085),
      (v3(-0.9, 0.5, 0.4), 0.008),
      (v3(0.2, 0.3, 1), 0.0065),
      (v3(-0.2, 0.4, -1), 0.007),
    ],
    texel: 0.0011,
    paint: (w, h, _) => b.mat('plastic', c[0], w: 12, h: 12, edge: 'none'),
  );
  cutLump(
    b.s,
    v3(-0.006, 0.0042, 0.041),
    [
      (v3(0, -1, 0), 0.0042),
      (v3(-0.3, 1, 0.1), 0.004),
      (v3(1, 0.3, -0.3), 0.0055),
      (v3(-1, 0.4, 0.2), 0.005),
      (v3(0.1, 0.5, 1), 0.0045),
      (v3(0.1, 0.2, -1), 0.0045),
    ],
    texel: 0.0011,
    paint: (w, h, _) => metal,
  );
  b.hold = mid;
  b.holdRadius = 0.028;
}

// c: metal, stamp.
void _ingot(PlainBuild b) {
  final c = b.c, kind = _metal(b);
  final top = b.art(kind, c[0], 48, 24, (a) {
    // (Poured in a mould: a sunk panel with a mark and a number.)
    a.rect(5, 4, 38, 16, shade(c[0], 0.82));
    a.rect(5, 4, 38, 1, shade(c[0], 0.55));
    a.rect(5, 19, 38, 1, mix(c[0], 0xFFFFFFFF, 0.5));
    for (var i = 0; i < 5; i++) {
      a.rect(12 - i, 9 + i, 1 + i * 2, 1, c[1]);
      a.rect(8 + i, 14 + i, 9 - i * 2, 1, c[1]);
    }
    a.text('999', 30, 12, c[1]);
  });
  extrude(
    b.s,
    roundRect(0.1, 0.046, 0.004, n: 2),
    const [(0, 1), (0.004, 1), (0.024, 0.78)],
    frameUp(),
    side: b.art(kind, shade(c[0], 0.85), 48, 8, (a) {
      a.rect(0, 0, 48, 1, mix(c[0], 0xFFFFFFFF, 0.45));
    }, edge: 'none'),
    cap0: b.mat(kind, shade(c[0], 0.6)),
    cap1: top,
  );
  b.hold = v3(0, 0.012, 0);
  b.holdRadius = 0.023;
}

// c: cloth, pattern, second pattern, band.
void _cloth(PlainBuild b) {
  const hx = 0.085;
  final c = b.c;
  void pattern(PlainArt a) {
    switch (b.way.id) {
      case 'check':
        a.stripes(0, 0, a.w, a.h, c[1], period: 8, on: 4, slant: 0, a: 0.6);
        for (var y = 0; y < a.h; y += 8) {
          a.rect(0, y, a.w, 4, c[1], a: 0.6);
        }
      case 'denim':
        a.stripes(0, 0, a.w, a.h, c[1], period: 3, on: 1, a: 0.5);
        for (var y = 3; y < a.h; y += 10) {
          a.stripes(0, y, a.w, 1, c[2], period: 3, on: 2, slant: 0);
        }
      case 'dots':
        for (var i = 0; i < 40; i++) {
          a.disc(
            (i * 11) % a.w,
            (i * 7 + (i ~/ 3) * 5) % a.h,
            1.6,
            i.isEven ? c[1] : c[2],
          );
        }
      default:
        a.stripes(0, 0, a.w, a.h, c[1], period: 10, on: 4);
        a.stripes(5, 0, a.w - 5, a.h, c[2], period: 10, on: 1);
    }
  }

  // (It lies on its own pulled-out end.)
  const lap = 0.0026, cy = lap + 0.0002 + 0.0165;
  final wound = b.art('canvas', c[0], 64, 48, pattern, edge: 'none');
  final end = b.art('canvas', shade(c[0], 0.8), 32, 16, (a) {
    // (Its layers, round the board it is wound on.)
    for (var i = 1; i < 6; i++) {
      a.frame(
        i * 2,
        i,
        32 - i * 4,
        16 - i * 2,
        i.isEven ? c[1] : shade(c[0], 0.6),
      );
    }
    a.rect(11, 7, 10, 2, 0xFFC8A46A);
  }, edge: 'none');
  // (A flat bolt, as it comes off the shelf: a length each side of the
  // paper band round its middle.)
  for (final (x0, x1) in [(-hx, -0.016), (0.016, hx)]) {
    extrude(
      b.s,
      roundRect(0.07, 0.03, 0.013, n: 2),
      [(x0, 1), (x1, 1)],
      frameSide(v3(0, cy, 0)),
      side: wound,
      cap0: end,
      cap1: end,
      across: true,
    );
  }
  // (The band, and the cloth's end pulled out in front.)
  extrude(
    b.s,
    roundRect(0.073, 0.033, 0.0145, n: 2),
    const [(-0.016, 1), (0.016, 1)],
    frameSide(v3(0, cy, 0)),
    side: b.art('paper', c[3], 48, 16, (a) {
      a.print(4, 5, 40, 2, _dark, gap: 4);
    }, edge: 'v'),
    cap0: b.mat('paper', shade(c[3], 0.7), w: 8, h: 8, edge: 'none'),
    cap1: b.mat('paper', shade(c[3], 0.7), w: 8, h: 8, edge: 'none'),
  );
  pbox(
    b.s,
    v3(-hx, 0, -0.02),
    v3(hx, lap, 0.078),
    b.mat('canvas', shade(c[0], 0.75), w: 8, h: 8, edge: 'none'),
    top: b.art('canvas', c[0], 64, 36, pattern),
  );
  b.hold = v3(0, cy, 0);
  b.holdRadius = 0.035;
  b.game['metres'] = 5;
}

// c: leather, underside, strap, buckle.
void _leather(PlainBuild b) {
  const r = 0.03, h = 0.12, n = 10;
  final c = b.c;
  final hide = b.art('leather', c[0], 64, 32, (a) {
    // (Its outer edge, cut wavy, with a row of stitch holes.)
    for (var y = 0; y < 32; y++) {
      final x = 6 + (math.sin(y * 0.5) * 2).round();
      a.rect(x, y, 2, 1, shade(c[0], 0.5));
      a.rect(x + 2, y, 3, 1, c[1]);
    }
    for (var y = 2; y < 32; y += 4) {
      a.px(15, y, shade(c[0], 0.45));
    }
  }, edge: 'none');
  final end = b.art('leather', c[1], 32, 32, (a) {
    for (var i = 0; i < 70; i++) {
      final t = i * 0.3, q = 15.0 - i * 0.2;
      a.px(
        (16 + q * math.cos(t)).round(),
        (16 + q * math.sin(t)).round(),
        c[0],
      );
    }
    a.ring(16, 16, 15, 2, c[0]);
  }, edge: 'none');
  // (Standing on its end.)
  turned(
    b.s,
    Vector3.zero(),
    const [(r - 0.002, 0), (r, 0.003), (r, h - 0.003), (r - 0.002, h)],
    hide,
    sides: n,
    cap0: end,
    cap1: end,
  );
  // (A strap round its middle, its buckle in front.)
  turned(
    b.s,
    v3(0, 0.05, 0),
    const [(r + 0.0018, 0), (r + 0.0018, 0.014)],
    b.art('leather', c[2], 32, 8, (a) {
      a.rect(0, 1, 32, 1, shade(c[2], 0.6));
      a.rect(0, 6, 32, 1, shade(c[2], 0.6));
      for (var x = 2; x < 32; x += 5) {
        a.px(x, 4, shade(c[2], 0.4));
      }
    }, edge: 'none'),
    sides: n,
    end0: false,
    end1: false,
  );
  pbox(
    b.s,
    v3(-0.01, 0.047, r + 0.002),
    v3(0.01, 0.067, r + 0.0055),
    b.mat(_metal(b), c[3], w: 8, h: 8),
    front: b.art('brass', c[3], 16, 16, (a) {
      a.rect(4, 4, 8, 8, c[2]);
      a.rect(7, 2, 2, 12, shade(c[3], 0.6));
    }),
  );
  b.hold = v3(0, 0.057, 0);
  b.holdRadius = r;
}

// c: bark, wood, rope.
void _wood(PlainBuild b) {
  const r = 0.021, hx = 0.075;
  final c = b.c;
  final bark = b.art('board', c[0], 32, 48, (a) {
    for (var i = 0; i < 14; i++) {
      final x = (i * 7) % 30;
      a.line(x, (i * 5) % 20, x + 1, 26 + (i * 9) % 22, shade(c[0], 0.6));
    }
    a.disc(20, 30, 2.5, shade(c[0], 0.5));
    if (b.way.id == 'birch') {
      for (var i = 0; i < 12; i++) {
        a.rect((i * 11) % 26, (i * 9) % 46, 5, 1, _dark);
      }
    }
  }, edge: 'none');
  final end = b.art('board', c[1], 24, 24, (a) {
    // (Year rings and a split.)
    for (final q in [3, 6, 9]) {
      a.ring(12, 12, q, 1, shade(c[1], 0.7));
    }
    a.ring(12, 12, 11.5, 1.5, c[0]);
    a.line(12, 12, 19, 5, shade(c[1], 0.5));
  }, edge: 'none');
  // (Three logs, two under one, on the two ropes that bind them.)
  const q = 0.0022, ring = r + q + 0.0012, lift = ring - r + q * 0.7071;
  const top = lift + r + r * 1.732;
  final centres = [(lift + r, r), (top, 0.0), (lift + r, -r)];
  for (final (y, z) in centres) {
    turned(
      b.s,
      v3(-hx + (z == 0 ? 0.008 : 0), y, z),
      const [
        (r - 0.002, 0),
        (r, 0.003),
        (r, 2 * hx - 0.003),
        (r - 0.002, 2 * hx),
      ],
      bark,
      axis: v3(1, 0, 0),
      sides: 8,
      cap0: end,
      cap1: end,
    );
  }
  final rope = b.art('canvas', c[2], 8, 16, (a) {
    a.stripes(0, 0, 8, 16, shade(c[2], 0.6), period: 3, on: 1);
  }, edge: 'none');
  for (final x in [-0.04, 0.045]) {
    pipe(
      b.s,
      [
        // (Round each log in turn, a step clear of it.)
        for (var i = 0; i < 3; i++)
          for (var k = 0; k < 5; k++)
            () {
              final t = (-90 + i * 120 + k * 30) * math.pi / 180;
              return v3(
                x,
                centres[i].$1 + ring * math.sin(t),
                centres[i].$2 + ring * math.cos(t),
              );
            }(),
      ],
      q,
      rope,
      sides: 4,
      loop: true,
      normal: v3(1, 0, 0),
    );
  }
  b.hold = v3(0, top + r, 0);
  b.holdRadius = 0.012;
  b.game['logs'] = 3;
}

// c: rope, twist, fleck, whipping.
void _rope(PlainBuild b) {
  final c = b.c;
  final lay = b.art('canvas', c[0], 48, 32, (a) {
    // (Four turns, one on the next; the twist of its strands; a fleck.)
    a.stripes(0, 0, 48, 32, c[1], period: 4, on: 1, slant: 0.7);
    a.stripes(2, 0, 46, 32, c[2], period: 12, on: 1, slant: 0.7);
    for (final y in [7, 15, 23]) {
      a.rect(0, y, 48, 2, shade(c[0], 0.4));
    }
  }, edge: 'none');
  // (Coiled up in a stack, narrower as it rises.)
  turned(
    b.s,
    Vector3.zero(),
    const [
      (0.044, 0),
      (0.052, 0.008),
      (0.044, 0.016),
      (0.049, 0.024),
      (0.041, 0.032),
      (0.046, 0.04),
      (0.038, 0.048),
      (0.042, 0.056),
      (0.034, 0.063),
    ],
    lay,
    sides: 12,
    cap1: b.art('canvas', c[0], 32, 32, (a) {
      a.disc(16, 16, 10, shade(c[0], 0.25));
      a.ring(16, 16, 13, 3, c[1], a: 0.6);
    }, edge: 'none'),
  );
  // (Its end let down, whipped so it does not fray.)
  pipe(
    b.s,
    [
      v3(0.0595, 0.012, 0),
      v3(0.064, 0.007, 0.012),
      v3(0.064, 0.007, 0.03),
      v3(0.054, 0.007, 0.05),
    ],
    0.007,
    b.art('canvas', c[0], 16, 32, (a) {
      a.stripes(0, 0, 16, 26, c[1], period: 4, on: 1, slant: 0.7);
      a.rect(0, 25, 16, 7, c[3]);
    }, edge: 'none'),
    sides: 5,
  );
  b.hold = v3(0, 0.03, 0);
  b.holdRadius = 0.045;
  b.game['metres'] = 20;
}

// c: figure, eyes, plinth.
void _statuette(PlainBuild b) {
  final c = b.c,
      kind = b.way.id == 'gold' || b.way.id == 'rose' ? 'brass' : 'plastic';
  final dark = shade(c[0], 0.5), low = shade(c[0], 0.75);
  final light = mix(c[0], 0xFFFFFFFF, 0.35);
  final skin = b.mat(kind, c[0], w: 24, h: 24, edge: 'none');
  final gem = b.mat(kind, c[1], w: 8, h: 8, edge: 'none');
  // (A plinth; a figure sat on it cross-legged, its hands on its knees; a
  // head as wide as its shoulders, with long ears and a rayed headdress.)
  extrude(
    b.s,
    roundRect(0.078, 0.064, 0.006, n: 1),
    const [(0, 1), (0.007, 1), (0.01, 0.92)],
    frameUp(v3(0, 0, 0.004)),
    side: b.art('board', c[2], 64, 8, (a) {
      a.rect(0, 2, 64, 1, mix(c[2], 0xFFFFFFFF, 0.3));
      for (var x = 2; x < 64; x += 5) {
        a.rect(x, 4, 3, 2, c[0]);
      }
    }, edge: 'none'),
    cap1: b.mat('board', c[2], w: 16, h: 16, edge: 'none'),
  );
  // Its folded legs: wide at the knees, the shins crossed in front.
  const lap = 0.0102;
  extrude(
    b.s,
    const [
      (0, -0.0255),
      (0.012, -0.027),
      (0.028, -0.018),
      (0.035, -0.003),
      (0.031, 0.007),
      (0.014, 0.014),
      (-0.014, 0.014),
      (-0.031, 0.007),
      (-0.035, -0.003),
      (-0.028, -0.018),
      (-0.012, -0.027),
    ],
    const [(0, 0.94), (0.004, 1), (0.009, 0.97), (0.013, 0.8)],
    frameUp(v3(0, lap, 0.002)),
    side: b.art(kind, c[0], 96, 16, (a) {
      // (From the middle of the front, round to the back and in again.)
      a.rect(0, 13, 96, 3, low);
      for (final (x, s) in [(0, 1), (95, -1)]) {
        a.line(x, 11, x + s * 14, 3, dark);
        a.line(x, 12, x + s * 14, 4, dark);
        a.line(x + s, 5, x + s * 7, 9, dark);
      }
    }, edge: 'none'),
    cap1: skin,
  );
  // Its body: a round belly, broad shoulders.
  const seat = lap + 0.0133;
  turned(
    b.s,
    v3(0, seat, -0.003),
    const [
      (0.0155, 0),
      (0.0175, 0.006),
      (0.0155, 0.014),
      (0.0175, 0.021),
      (0.0125, 0.026),
      (0.0075, 0.0285),
    ],
    b.art(kind, c[0], 48, 32, (a) {
      a.rect(0, 5, 48, 3, c[1]);
      a.rect(0, 8, 48, 1, dark);
      a.disc(24, 11, 2, c[1]);
      a.ring(24, 23, 2, 1, dark);
      a.rect(0, 29, 48, 3, low);
    }, edge: 'none'),
    sides: 8,
    sz: 0.95,
    phase: 0.5,
  );
  // Its arms: out at the elbows, a hand on each knee.
  final arm = b.art(kind, c[0], 12, 24, (a) {
    a.rect(0, 6, 12, 2, c[1]);
    a.rect(0, 19, 12, 1, dark);
  }, edge: 'none');
  for (final s in [-1.0, 1.0]) {
    pipe(
      b.s,
      [
        v3(s * 0.0212, seat + 0.0215, 0),
        v3(s * 0.0285, seat + 0.0125, 0.0005),
        v3(s * 0.0262, seat + 0.0052, 0.008),
        v3(s * 0.0245, seat + 0.0046, 0.0145),
      ],
      0.004,
      arm,
      sides: 6,
      radii: const [0.0042, 0.004, 0.0036, 0.0044],
    );
  }
  // Its head: brow, eyes, nose and mouth cut in a wide flat face.
  final hy = seat + 0.0287 + 0.0155;
  final face = b.art(kind, c[0], 48, 34, (a) {
    a.rect(0, 0, 48, 4, low);
    for (final s in [-1, 1]) {
      final x = 24 + s * 11;
      a.rect(x - 7, 14, 14, 8, dark);
      a.rect(x - 5, 15, 10, 6, _white);
      a.rect(x - 2, 15, 5, 6, c[1]);
      a.rect(x - 1, 16, 2, 4, _dark);
      a.line(x - 6, 25, x + 4, 25, low);
    }
    a.rect(11, 27, 26, 6, dark);
    for (var x = 12; x < 36; x += 4) {
      a.rect(x, 28, 3, 4, _white);
    }
  }, edge: 'none');
  extrude(
    b.s,
    roundRect(0.042, 0.031, 0.008),
    const [(-0.016, 0.72), (-0.009, 1), (0.009, 1), (0.0125, 0.93)],
    frameFwd(v3(0, hy, 0.001)),
    side: skin,
    cap0: b.mat(kind, low, w: 16, h: 16, edge: 'none'),
    cap1: face,
  );
  const fz = 0.0137;
  pbox(
    b.s,
    v3(-0.0175, hy + 0.0045, fz),
    v3(0.0175, hy + 0.0085, fz + 0.0045),
    b.mat(kind, light, w: 24, h: 8, edge: 'none'),
  );
  extrude(
    b.s,
    const [
      (0, -0.0065),
      (0.0045, -0.0055),
      (0.0018, 0.004),
      (-0.0018, 0.004),
      (-0.0045, -0.0055),
    ],
    const [(0, 1), (0.0075, 0.6)],
    frameFwd(v3(0, hy - 0.0002, fz)),
    side: b.mat(kind, low, w: 8, h: 8, edge: 'none'),
    cap1: b.mat(kind, light, w: 8, h: 8, edge: 'none'),
    about: (0, -0.004),
  );
  // Long ears, a stud in each lobe.
  for (final s in [-1.0, 1.0]) {
    extrude(
      b.s,
      const [
        (0, -0.016),
        (0.005, -0.0135),
        (0.0055, 0.002),
        (0.0035, 0.008),
        (-0.0025, 0.008),
        (-0.004, 0),
      ],
      const [(-0.0045, 0.85), (0.0025, 1)],
      frameFwd(v3(s * 0.0262, hy, 0.001)),
      side: skin,
      cap1: b.art(kind, c[0], 12, 24, (a) {
        a.rect(4, 4, 4, 10, dark);
        a.disc(6, 19, 2.6, c[1]);
      }, edge: 'none'),
    );
  }
  // The headdress: a band, and rays standing up from it.
  final top = hy + 0.0157;
  extrude(
    b.s,
    roundRect(0.046, 0.031, 0.007, n: 1),
    const [(0, 0.92), (0.0015, 1), (0.005, 1), (0.006, 0.94)],
    frameUp(v3(0, top, 0)),
    side: b.art(kind, c[1], 48, 8, (a) {
      a.stripes(0, 0, 48, 8, c[0], period: 6, on: 2, slant: 0);
    }, edge: 'none'),
    cap1: skin,
  );
  extrude(
    b.s,
    const [
      (0, 0),
      (0.017, 0),
      (0.026, 0.012),
      (0.0165, 0.0115),
      (0.0145, 0.0195),
      (0.0065, 0.0145),
      (0, 0.0245),
      (-0.0065, 0.0145),
      (-0.0145, 0.0195),
      (-0.0165, 0.0115),
      (-0.026, 0.012),
      (-0.017, 0),
    ],
    const [(-0.013, 0.55), (-0.004, 0.95), (0.004, 1)],
    frameFwd(v3(0, top + 0.0062, 0)),
    side: b.mat(kind, low, w: 16, h: 8, edge: 'none'),
    cap0: skin,
    cap1: b.art(kind, c[0], 48, 24, (a) {
      a.disc(24, 26, 12, c[1]);
      a.disc(24, 26, 8, c[0]);
      for (final (x, y) in [(24, 5), (11, 9), (37, 9)]) {
        a.disc(x, y, 1.6, c[1]);
      }
    }, edge: 'none'),
  );
  extrude(
    b.s,
    circle(0.0042, 6),
    const [(0, 1), (0.0025, 0.6)],
    frameFwd(v3(0, top + 0.0105, 0.0043)),
    side: gem,
    cap1: b.mat(kind, mix(c[1], 0xFFFFFFFF, 0.45), w: 8, h: 8, edge: 'none'),
  );
  b.hold = v3(0, 0.036, 0);
  b.holdRadius = 0.017;
  b.points['face'] = v3(0, hy, fz);
}

// c: metal, gems, wine.
void _goblet(PlainBuild b) {
  final c = b.c, kind = _metal(b);
  turned(
    b.s,
    Vector3.zero(),
    const [
      (0.026, 0),
      (0.026, 0.003),
      (0.008, 0.009),
      (0.006, 0.03),
      (0.0105, 0.036),
      (0.006, 0.042),
      (0.012, 0.05),
      (0.03, 0.064),
      (0.034, 0.09),
      (0.035, 0.1),
    ],
    b.art(kind, c[0], 48, 64, (a) {
      // (From the lip down: a band of gems round the cup, a knop on the
      // stem, a ringed foot.)
      a.rect(0, 2, 48, 1, shade(c[0], 0.6));
      a.rect(0, 8, 48, 1, shade(c[0], 0.6));
      a.rect(0, 18, 48, 1, shade(c[0], 0.6));
      for (var x = 4; x < 48; x += 8) {
        a.disc(x, 13, 2.6, c[1]);
        a.px(x - 1, 12, 0xFFFFFFFF);
      }
      a.rect(0, 40, 48, 2, mix(c[0], 0xFFFFFFFF, 0.4));
      a.rect(6, 0, 3, 64, 0xFFFFFFFF, a: 0.3);
    }, edge: 'none'),
    sides: 10,
    cap0: b.mat(kind, shade(c[0], 0.6), w: 16, h: 16, edge: 'none'),
    cap1: b.art(kind, c[0], 32, 32, (a) {
      a.disc(16, 16, 13, c[2]);
      a.disc(12, 12, 3, mix(c[2], 0xFFFFFFFF, 0.4));
    }, edge: 'none'),
  );
  b.hold = v3(0, 0.03, 0);
  b.holdRadius = 0.008;
}

// c: metal, gems, lining.
void _crown(PlainBuild b) {
  const r0 = 0.05, r1 = 0.055, h = 0.03, n = 10;
  final c = b.c, kind = _metal(b);
  final band = b.art(kind, c[0], 80, 16, (a) {
    a.rect(0, 1, 80, 2, mix(c[0], 0xFFFFFFFF, 0.4));
    a.rect(0, 13, 80, 2, shade(c[0], 0.6));
    for (var i = 0; i < 10; i++) {
      final x = 4 + i * 8;
      if (i.isEven) {
        a.disc(x, 8, 3, c[1]);
        a.px(x - 1, 7, 0xFFFFFFFF);
      } else {
        a.rect(x - 1, 6, 3, 4, mix(c[0], 0xFFFFFFFF, 0.5));
      }
    }
  }, edge: 'none');
  final lining = b.mat('canvas', c[2], w: 16, h: 16, edge: 'none');
  // (The band: an outer wall, an inner one, its two rims.)
  turned(
    b.s,
    Vector3.zero(),
    const [(r0, 0), (r1, 0), (r1, h), (r0, h), (r0, 0)],
    band,
    sides: n,
    end0: false,
    end1: false,
    bands: [
      lining,
      band,
      b.mat(kind, c[0], w: 8, h: 8, edge: 'none'),
      lining,
    ],
  );
  // (Five points on it, a ball on each.)
  final point = b.art(kind, c[0], 16, 16, (a) {
    a.rect(0, 0, 16, 4, c[1]);
    a.rect(7, 4, 2, 12, mix(c[0], 0xFFFFFFFF, 0.4));
  }, edge: 'none');
  for (var i = 0; i < 5; i++) {
    final t = i * 2 * math.pi / 5 + math.pi / 2;
    placed(
      b.s,
      xf(
        at: v3(0.0525 * math.cos(t), h, 0.0525 * math.sin(t)),
        ry: math.pi / 2 - t,
      ),
      () {
        turned(
          b.s,
          Vector3.zero(),
          const [
            (0.0085, 0),
            (0.0035, 0.018),
            (0.0055, 0.022),
            (0.0055, 0.026),
            (0.001, 0.03),
          ],
          point,
          sides: 4,
          sz: 0.35,
          end0: false,
        );
      },
    );
  }
  b.hold = v3(0.05, h / 2, 0);
  b.holdRadius = 0.004;
  b.game['wornOn'] = 'head';
}

// c: bag, cord, coin.
void _coinPouch(PlainBuild b) {
  const n = 9;
  final c = b.c;
  final coinKind = b.way.id == 'red' ? 'metal' : 'brass';
  final skin = b.art('leather', c[0], 48, 32, (a) {
    // (Gathered at the neck; a patch sewn on.)
    for (var x = 1; x < 48; x += 4) {
      a.line(x, 0, x, 8, shade(c[0], 0.6));
    }
    a.rect(18, 16, 11, 9, shade(c[0], 0.8));
    a.frame(18, 16, 11, 9, c[1]);
  }, edge: 'none');
  turned(
    b.s,
    v3(-0.012, 0, 0),
    const [
      (0.02, 0),
      (0.035, 0.006),
      (0.038, 0.022),
      (0.028, 0.04),
      (0.014, 0.05),
    ],
    skin,
    sides: n,
    sx: 1.12,
  );
  turned(
    b.s,
    v3(-0.012, 0.0502, 0),
    const [(0.0125, 0), (0.011, 0.004), (0.02, 0.014)],
    b.art('leather', c[0], 32, 8, (a) {
      a.stripes(0, 0, 32, 8, shade(c[0], 0.6), period: 4, on: 1, slant: 0);
    }, edge: 'none'),
    sides: n,
    end0: false,
    cap1: b.art(
      'flat',
      shade(c[0], 0.35),
      24,
      24,
      (a) {
        // (Coins in its mouth.)
        for (final (x, y) in [(9, 10), (15, 9), (12, 15), (17, 15), (8, 16)]) {
          a.disc(x, y, 3.4, shade(c[2], 0.7));
          a.disc(x, y, 2.6, c[2]);
          a.px(x - 1, y - 1, 0xFFFFFFFF);
        }
      },
      edge: 'none',
      wearK: 0,
    ),
  );
  turned(
    b.s,
    v3(-0.012, 0.0504, 0),
    const [(0.0142, 0), (0.0142, 0.0042)],
    b.mat('canvas', c[1], w: 16, h: 8, edge: 'none'),
    sides: n,
    end0: false,
    end1: false,
  );
  // (Three that fell out.)
  final face = b.art(coinKind, c[2], 16, 16, (a) {
    a.ring(8, 8, 6, 1, shade(c[2], 0.6));
    a.disc(8, 8, 2.5, shade(c[2], 0.7));
    a.px(7, 7, 0xFFFFFFFF);
  }, edge: 'none');
  final rim = b.mat(coinKind, shade(c[2], 0.7), w: 16, h: 8, edge: 'none');
  for (final (x, y, z) in [
    (0.044, 0.0, 0.018),
    (0.05, 0.0, -0.012),
    (0.046, 0.0024, 0.014),
  ]) {
    turned(
      b.s,
      v3(x + (y > 0 ? 0.004 : 0), y, z - (y > 0 ? 0.006 : 0)),
      const [(0.011, 0), (0.011, 0.0022)],
      rim,
      sides: 8,
      cap0: face,
      cap1: face,
    );
  }
  b.hold = v3(-0.012, 0.052, 0);
  b.holdRadius = 0.013;
  b.game['holds'] = 'coins';
}

// c: shell, nacre, pearl.
void _pearl(PlainBuild b) {
  const n = 9;
  final c = b.c;
  final ribs = b.art('plastic', c[0], 48, 16, (a) {
    // (Ribs fanning from the hinge, growth lines across them.)
    a.stripes(0, 0, 48, 16, shade(c[0], 0.65), period: 5, on: 1, slant: 0);
    a.rect(0, 5, 48, 1, mix(c[0], 0xFFFFFFFF, 0.35));
    a.rect(0, 11, 48, 1, mix(c[0], 0xFFFFFFFF, 0.35));
  }, edge: 'none');
  final nacre = b.art(
    'foil',
    c[1],
    32,
    32,
    (a) {
      a.ring(16, 16, 14, 2, c[0]);
      a.ring(16, 16, 9, 1, mix(c[1], 0xFFFFFFFF, 0.5));
      a.disc(11, 11, 3, 0xFFFFFFFF, a: 0.5);
    },
    edge: 'none',
    wearK: 0.4,
  );
  // (The lower half, the pearl on it, the upper half hinged open.)
  turned(
    b.s,
    Vector3.zero(),
    const [(0.014, 0), (0.032, 0.006), (0.04, 0.015)],
    ribs,
    sides: n,
    sz: 0.86,
    cap0: b.mat('plastic', shade(c[0], 0.7), w: 16, h: 16, edge: 'none'),
    cap1: nacre,
  );
  orb(
    b.s,
    v3(0, 0.0274, 0.004),
    0.0122,
    b.art(
      'foil',
      c[2],
      24,
      24,
      (a) {
        a.disc(8, 7, 3, 0xFFFFFFFF, a: 0.75);
        a.rect(0, 17, 24, 7, shade(c[2], 0.8), a: 0.6);
      },
      edge: 'none',
      wearK: 0.2,
    ),
    sides: 8,
    bands: 5,
  );
  placed(b.s, xf(at: v3(0, 0.0156, -0.0346), rx: -1.15), () {
    turned(
      b.s,
      v3(0, 0, 0.0346),
      const [(0.04, 0), (0.032, 0.009), (0.014, 0.015)],
      ribs,
      sides: n,
      sz: 0.86,
      cap0: nacre,
      cap1: b.mat('plastic', shade(c[0], 0.7), w: 16, h: 16, edge: 'none'),
    );
  });
  b.hold = v3(0, 0.008, 0);
  b.holdRadius = 0.035;
  b.points['pearl'] = v3(0, 0.0274, 0.004);
}

// c: case, dial, hands, accent.
void _watch(PlainBuild b) {
  final c = b.c, kind = _metal(b);
  final dial = b.art(
    kind,
    c[0],
    48,
    48,
    (a) {
      a.disc(24, 24, 20, c[1]);
      a.ring(24, 24, 20, 1, shade(c[0], 0.55));
      for (var i = 0; i < 12; i++) {
        final t = i * math.pi / 6;
        final q = i % 3 == 0 ? 14.0 : 16.5;
        a.line(
          24 + q * math.cos(t),
          24 + q * math.sin(t),
          24 + 18 * math.cos(t),
          24 + 18 * math.sin(t),
          c[2],
        );
      }
      // (Ten past ten, and a little dial for the seconds.)
      a.line(24, 24, 16, 17, c[2]);
      a.line(24, 25, 16, 18, c[2]);
      a.line(24, 24, 33, 13, c[2]);
      a.ring(24, 34, 4, 1, c[2], a: 0.7);
      a.line(24, 34, 26, 32, c[3]);
      a.disc(24, 24, 1.6, c[3]);
      a.line(9, 34, 17, 12, 0xFFFFFFFF, a: 0.25);
    },
    edge: 'none',
    wearK: 0.5,
  );
  turned(
    b.s,
    Vector3.zero(),
    const [(0.023, 0), (0.026, 0.003), (0.026, 0.009), (0.0235, 0.012)],
    b.art(kind, c[0], 48, 8, (a) {
      a.stripes(0, 2, 48, 4, shade(c[0], 0.65), period: 3, on: 1, slant: 0);
    }, edge: 'none'),
    sides: 12,
    cap0: b.art(kind, c[0], 32, 32, (a) {
      a.ring(16, 16, 11, 1, shade(c[0], 0.6));
      a.ring(16, 16, 6, 1, shade(c[0], 0.6));
      a.print(11, 15, 10, 1, shade(c[0], 0.5));
    }, edge: 'none'),
    cap1: dial,
  );
  // (The winder at twelve, the bow through it, a few links of chain.)
  turned(
    b.s,
    v3(0, 0.006, -0.0262),
    const [(0.0035, 0), (0.0035, 0.004), (0.0058, 0.004), (0.0058, 0.009)],
    b.art(kind, c[0], 16, 8, (a) {
      a.stripes(0, 0, 16, 8, shade(c[0], 0.55), period: 2, on: 1, slant: 0);
    }, edge: 'none'),
    axis: v3(0, 0, -1),
    sides: 6,
    end0: false,
  );
  extrude(
    b.s,
    circle(0.0095, 8, turn: math.pi / 8),
    const [(0, 1), (0.003, 1)],
    frameUp(v3(0, 0.0045, -0.0452)),
    side: b.mat(kind, shade(c[0], 0.8), w: 8, h: 8, edge: 'none'),
    hole: circle(0.0062, 8, turn: math.pi / 8),
    holeSide: b.mat(kind, shade(c[0], 0.6), w: 8, h: 8, edge: 'none'),
  );
  pipe(
    b.s,
    [
      v3(0.0112, 0.0062, -0.0465),
      v3(0.0145, 0.002, -0.0485),
      v3(0.022, 0.002, -0.05),
      v3(0.034, 0.002, -0.044),
      v3(0.042, 0.002, -0.03),
      v3(0.04, 0.002, -0.014),
    ],
    0.002,
    b.art(kind, c[0], 8, 32, (a) {
      a.stripes(0, 0, 8, 32, shade(c[0], 0.5), period: 4, on: 1, slant: 0);
      for (var y = 0; y < 32; y += 4) {
        a.rect(0, y, 8, 1, shade(c[0], 0.5));
      }
    }, edge: 'none'),
    sides: 4,
  );
  b.hold = v3(0, 0.006, 0);
  b.holdRadius = 0.026;
  b.points['winder'] = v3(0, 0.006, -0.0352);
}

// c: box, trim, movement, lining.
void _musicBox(PlainBuild b) {
  const hx = 0.05, hz = 0.034, h = 0.036;
  final c = b.c;
  final wall = b.art('board', c[0], 48, 24, (a) {
    a.frame(2, 2, 44, 20, c[1]);
    // (Inlay: a row of notes.)
    for (var i = 0; i < 4; i++) {
      final x = 9 + i * 9, y = 13 - (i % 2) * 3;
      a.disc(x, y, 1.6, c[1]);
      a.rect(x + 1, y - 6, 1, 6, c[1]);
      a.rect(x + 1, y - 6, 3, 1, c[1]);
    }
  });
  final inside = b.art(
    'canvas',
    c[3],
    48,
    32,
    (a) {
      a.frame(0, 0, 48, 32, c[0]);
      a.frame(1, 1, 46, 30, c[0]);
      a.frame(2, 2, 44, 28, c[1]);
    },
    edge: 'none',
    wearK: 0.3,
  );
  pbox(
    b.s,
    v3(-hx, 0, -hz),
    v3(hx, h, hz),
    b.mat('board', shade(c[0], 0.85), w: 24, h: 24),
    front: wall,
    top: inside,
    bottom: b.mat('board', shade(c[0], 0.6)),
  );
  // (The movement on its floor: a pinned drum against a comb of teeth.)
  turned(
    b.s,
    v3(-0.028, h + 0.0105, -0.008),
    const [(0.006, 0), (0.0105, 0.002), (0.0105, 0.05), (0.006, 0.052)],
    b.art(
      'brass',
      c[2],
      32,
      32,
      (a) {
        for (var i = 0; i < 38; i++) {
          a.px((i * 13) % 32, (i * 7 + i ~/ 4) % 32, shade(c[2], 0.4));
        }
      },
      edge: 'none',
      wearK: 0.3,
    ),
    axis: v3(1, 0, 0),
    sides: 8,
  );
  pbox(
    b.s,
    v3(-0.026, h, 0.006),
    v3(0.024, h + 0.003, 0.024),
    b.mat('metal', shade(_steel, 0.7), w: 8, h: 8),
    top: b.art('metal', _steel, 40, 16, (a) {
      for (var x = 1; x < 40; x += 2) {
        a.rect(x, 0, 1, 12 - x ~/ 5, shade(_steel, 0.45));
      }
      a.disc(4, 14, 1, _dark);
      a.disc(36, 14, 1, _dark);
    }, wearK: 0.3),
  );
  // (The lid, open on its hinge; a crank at the side.)
  placed(b.s, xf(at: v3(0, h + 0.0005, -hz), rx: -1.9), () {
    pbox(
      b.s,
      v3(-hx, 0, 0),
      v3(hx, 0.006, 2 * hz),
      b.mat('board', shade(c[0], 0.85), w: 24, h: 24),
      top: b.art('board', c[0], 48, 32, (a) {
        a.frame(3, 3, 42, 26, c[1]);
        a.ring(24, 16, 7, 1, c[1]);
        a.disc(24, 16, 3, c[1]);
      }),
      bottom: b.art('foil', 0xFFBFD8E8, 48, 32, (a) {
        // (A mirror in the lid.)
        a.frame(0, 0, 48, 32, c[0]);
        a.frame(1, 1, 46, 30, c[1]);
        a.line(8, 26, 20, 6, 0xFFFFFFFF, a: 0.6);
        a.line(11, 26, 23, 6, 0xFFFFFFFF, a: 0.6);
      }, wearK: 0.4),
    );
  });
  final crank = b.mat('brass', c[1], w: 8, h: 16, edge: 'none');
  pipe(
    b.s,
    [
      v3(hx + 0.0004, 0.02, 0.004),
      v3(hx + 0.01, 0.02, 0.004),
      v3(hx + 0.01, 0.034, 0.004),
      v3(hx + 0.02, 0.034, 0.004),
    ],
    0.0022,
    crank,
    sides: 4,
    normal: v3(0, 0, 1),
  );
  orb(
    b.s,
    v3(hx + 0.0246, 0.034, 0.004),
    0.0046,
    b.mat('plastic', c[3], w: 8, h: 8, edge: 'none'),
    sides: 6,
    bands: 4,
  );
  b.hold = v3(0, h / 2, 0);
  b.holdRadius = hz;
  b.points['crank'] = v3(hx + 0.0246, 0.034, 0.004);
  b.game['plays'] = 'tune';
}

// c: body, grip and trim, lens ring, accent.
void _camera(PlainBuild b) {
  const w = 0.112, h = 0.064, hd = 0.017;
  final c = b.c;
  final kind = b.clear ? 'glass' : 'plastic';
  if (b.clear) b.shellLook = PlainBuild.tinted;
  const lx = 0.0;
  final front = b.art(kind, c[0], 80, 46, (a) {
    // (A grip, the lens ring, a flash, the finder's window, a red dot.)
    a.rect(0, 0, 80, 5, c[1]);
    a.rect(2, 8, 15, 36, c[1]);
    a.stripes(3, 10, 13, 32, shade(c[1], 0.6), period: 3, on: 1, slant: 0);
    a.disc(40, 26, 16, c[2]);
    a.ring(40, 26, 16, 1, shade(c[2], 0.5));
    a.rect(60, 8, 15, 8, _white);
    a.stripes(61, 9, 13, 6, 0xFFBFD8E8, period: 2, on: 1, slant: 0);
    a.rect(35, 0, 10, 6, _dark);
    a.rect(36, 1, 3, 2, 0xFF6FA8FF);
    a.disc(22, 11, 1.5, c[3]);
    a.print(60, 38, 14, 1, c[3]);
  });
  final back = b.art(kind, shade(c[0], 0.9), 80, 46, (a) {
    // (The finder, a little screen, a film window, a thumb pad.)
    a.rect(8, 6, 10, 7, _dark);
    a.rect(26, 12, 30, 24, _dark);
    a.rect(28, 14, 26, 20, 0xFF4A6A8A);
    a.line(30, 32, 40, 16, 0xFFFFFFFF, a: 0.3);
    a.rect(62, 14, 12, 22, c[1]);
    a.stripes(63, 16, 10, 18, shade(c[1], 0.6), period: 3, on: 1, slant: 0);
    a.disc(60, 8, 2, c[3]);
  });
  extrude(
    b.shell,
    roundRect(w, h, 0.007, n: 2),
    const [(-hd, 0.93), (-hd + 0.004, 1), (hd - 0.004, 1), (hd, 0.95)],
    frameFwd(v3(0, h / 2, 0)),
    side: b.art(kind, shade(c[0], 0.85), 64, 8, (a) {
      a.rect(0, 3, 64, 1, shade(c[0], 0.55));
    }, edge: 'none'),
    cap0: back,
    cap1: front,
  );
  if (b.clear) {
    // (Inside: the board, a roll of film, the flash's capacitor.)
    pbox(
      b.inside,
      v3(-0.018, 0.008, -0.01),
      v3(0.046, 0.056, -0.007),
      b.mat('flat', 0xFF155A38, w: 8, h: 8, edge: 'none'),
      front: b.art(
        'flat',
        0xFF1F7A4D,
        56,
        40,
        (a) => circuitArt(a, chips: 4),
        edge: 'none',
        wearK: 0,
      ),
    );
    turned(
      b.inside,
      v3(-0.036, 0.008, 0),
      const [(0.01, 0), (0.01, 0.044), (0.004, 0.044), (0.004, 0.049)],
      b.art(
        'flat',
        0xFFF2C81E,
        32,
        24,
        (a) {
          a.rect(0, 0, 32, 5, _dark);
          a.rect(0, 19, 32, 5, _dark);
          a.print(4, 9, 22, 2, _dark, gap: 4);
        },
        edge: 'none',
        wearK: 0,
      ),
      sides: 8,
    );
    turned(
      b.inside,
      v3(0.018, 0.05, 0),
      const [(0.006, 0), (0.006, 0.024)],
      b.art(
        'flat',
        0xFF2D6BD9,
        16,
        16,
        (a) {
          a.rect(0, 0, 4, 16, _white);
        },
        edge: 'none',
        wearK: 0,
      ),
      axis: v3(1, 0, 0),
      sides: 7,
    );
  }
  // (The lens: a barrel in two steps, glass in its end.)
  turned(
    b.s,
    v3(lx, h / 2 - 0.002, hd + 0.001),
    const [
      (0.021, 0),
      (0.021, 0.008),
      (0.017, 0.008),
      (0.017, 0.016),
      (0.015, 0.018),
    ],
    b.art('metal', c[2], 48, 16, (a) {
      a.stripes(0, 2, 48, 5, shade(c[2], 0.55), period: 3, on: 1, slant: 0);
      a.print(4, 11, 40, 1, c[3]);
    }, edge: 'none'),
    axis: v3(0, 0, 1),
    sides: 10,
    cap1: b.art(
      'flat',
      0xFF14141C,
      32,
      32,
      (a) {
        a.ring(16, 16, 13, 2, shade(c[2], 0.5));
        a.disc(16, 16, 9, 0xFF2A2440);
        a.disc(16, 16, 5, 0xFF14141C);
        a.disc(12, 11, 2.5, 0xFF9CC4FF, a: 0.8);
        a.disc(19, 19, 1.2, 0xFFB05CFF, a: 0.8);
      },
      edge: 'none',
      wearK: 0.3,
    ),
  );
  // (The button on top, and a loop for its strap.)
  turned(
    b.s,
    v3(-0.036, h + 0.0002, 0),
    const [(0.007, 0), (0.007, 0.003), (0.0055, 0.0045)],
    b.mat('metal', c[3], w: 8, h: 8),
    sides: 8,
    end0: false,
  );
  pbox(
    b.s,
    v3(w / 2 + 0.001, 0.04, -0.004),
    v3(w / 2 + 0.006, 0.05, 0.004),
    b.mat('metal', _steel, w: 8, h: 8),
  );
  b.hold = v3(-0.04, h / 2, 0);
  b.holdRadius = hd;
  b.points['lens'] = v3(lx, h / 2 - 0.002, hd + 0.019);
  b.points['button'] = v3(-0.036, h + 0.0045, 0);
}

// c: card, foil, creature, back.
void _card(PlainBuild b) {
  const w = 0.063, d = 0.088, th = 0.0014;
  final c = b.c;
  final face = b.art('foil', c[1], 44, 62, (a) {
    // (A foil frame; in the window a little horned creature of our own,
    // grinning; a name bar, stars for how rare, small print.)
    a.rect(3, 3, 38, 56, c[0]);
    a.rect(5, 5, 34, 7, c[1]);
    a.print(7, 8, 18, 1, _dark);
    a.disc(35, 8, 2, c[2]);
    a.rect(5, 14, 34, 26, mix(c[2], 0xFF000000, 0.65));
    a.stripes(5, 14, 34, 26, c[1], period: 9, on: 1, a: 0.35);
    a.disc(22, 30, 9, c[2]);
    a.line(14, 24, 11, 17, c[2]);
    a.line(15, 24, 12, 17, c[2]);
    a.line(30, 24, 33, 17, c[2]);
    a.line(29, 24, 32, 17, c[2]);
    a.disc(18, 28, 2.4, _white);
    a.disc(26, 28, 2.4, _white);
    a.px(18, 28, _dark);
    a.px(26, 28, _dark);
    a.rect(17, 34, 10, 1, _dark);
    a.px(19, 35, _white);
    a.px(24, 35, _white);
    a.print(7, 44, 30, 3, _dark, gap: 3);
    for (var i = 0; i < 4; i++) {
      a.cross(9 + i * 5, 55, 2, 1, c[1]);
    }
    a.text('1/9', 33, 55, _dark);
    a.line(8, 58, 30, 4, 0xFFFFFFFF, a: 0.25);
  });
  final back = b.art('print', c[3], 44, 62, (a) {
    a.frame(2, 2, 40, 58, c[1]);
    a.ring(22, 31, 13, 2, c[1]);
    a.ring(22, 31, 8, 1, c[0]);
    for (var i = 0; i < 4; i++) {
      final t = i * math.pi / 2 + math.pi / 4;
      a.disc(22 + 20 * math.cos(t) * 0.8, 31 + 26 * math.sin(t) * 0.9, 2, c[1]);
    }
    a.cross(22, 31, 4, 2, c[1]);
  });
  extrude(
    b.s,
    roundRect(w, d, 0.004, n: 3),
    const [(0, 1), (th, 1)],
    frameUp(),
    side: b.mat('print', _white, w: 8, h: 8, edge: 'none'),
    cap0: back,
    cap1: face,
  );
  b.hold = v3(0, th / 2, 0.03);
  b.holdRadius = 0.02;
  b.game['number'] = '1/9';
}

// c: disc, label, ink.
void _record(PlainBuild b) {
  const r = 0.15, rl = 0.051;
  final c = b.c, kind = _metal(b);
  // (The playing side laid round the disc as one long strip, the rim at
  // its top: every groove is a true ring and the light on it a clean
  // wedge from the middle.)
  const w = 128, h = 48;
  final face = b.art(
    kind,
    c[0],
    w,
    h,
    (a) {
      const gaps = [10, 19, 31, 39];
      for (var y = 0; y < h; y++) {
        final gap = gaps.contains(y) || gaps.contains(y - 1);
        final k = y < 3
            ? 1.0
            : gap || y > h - 4
            ? 0.52
            : y.isEven
            ? 0.92
            : 0.76;
        a.rect(0, y, w, 1, shade(c[0], k));
      }
      // (The light: two wedges across from each other, soft at the sides.)
      for (var x = 0; x < w; x++) {
        final t = ((x + 0.5) / w * 2 + 0.72) % 1.0;
        final d = (t - 0.5).abs() * 2;
        final l = d < 0.1
            ? 0.62
            : d < 0.17
            ? 0.36
            : d < 0.25
            ? 0.16
            : 0.0;
        if (l > 0) a.rect(x, 0, 1, h, 0xFFFFFFFF, a: l);
        if (d > 0.72) a.rect(x, 0, 1, h, shade(c[0], 0.35), a: 0.16);
      }
    },
    edge: 'none',
    wearK: 0.35,
  );
  final label = b.art(
    kind,
    c[1],
    40,
    40,
    (a) {
      a.ring(20, 20, 19, 1, shade(c[1], 0.6));
      a.ring(20, 20, 16, 1, c[2]);
      a.print(10, 11, 20, 2, c[2], gap: 3);
      a.rect(11, 27, 18, 2, c[2]);
      a.disc(20, 20, 2, _dark);
    },
    edge: 'none',
    wearK: 0.5,
  );
  final rim = b.mat(kind, shade(c[0], 0.7), w: 16, h: 8, edge: 'none');
  // (Seen from below its strip runs the other way up.)
  final under = Tex(face.x, face.y + face.h - 0.6, face.w, 1.2 - face.h);
  turned(
    b.s,
    Vector3.zero(),
    const [
      (rl, 0),
      (r - 0.001, 0),
      (r, 0.0014),
      (r - 0.001, 0.0028),
      (rl, 0.0028),
    ],
    rim,
    bands: [under, rim, rim, face],
    sides: 32,
    cap0: label,
    cap1: label,
  );
  b.hold = v3(r - 0.02, 0.0014, 0);
  b.holdRadius = 0.01;
  b.game['award'] = true;
}
