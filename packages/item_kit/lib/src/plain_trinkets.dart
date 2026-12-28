/// Things a character equips that are not clothes or weapons (plain
/// items): a ring, an amulet, lucky dice, a badge, a wristband, a power
/// chip, a sticker and dog tags. One shape each, many colourways; each
/// shaped by the one thing that tells it apart. Real sizes; parts stand
/// on each other or a little apart, never into each other
/// (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'plain_keyitems.dart' show circuitArt;
import 'plain_shapes.dart';

const _white = 0xFFF4EFE2, _dark = 0xFF26262B;

final Map<String, PlainBuilder> trinketBuilders = {
  'ring': _ring,
  'amulet': _amulet,
  'dice': _dice,
  'badge': _badge,
  'wristband': _wristband,
  'powerChip': _powerChip,
  'sticker': _sticker,
  'dogTags': _dogTags,
};

/// Bare metal by its colour: yellow and red metals tarnish ('brass').
String _metalOf(int c) {
  final r = (c >> 16) & 0xFF, bl = c & 0xFF;
  return r > bl + 40 ? 'brass' : 'metal';
}

/// A cut stone's picture: facets, a light in one of them.
void _gemArt(PlainArt a, int c) {
  final w = a.w, h = a.h;
  a.line(0, 0, w - 1, h - 1, shade(c, 0.6));
  a.line(w - 1, 0, 0, h - 1, shade(c, 0.6));
  a.rect(0, h ~/ 2, w, 1, shade(c, 0.7));
  a.disc(w * 0.3, h * 0.3, w * 0.14, 0xFFFFFFFF, a: 0.8);
}

// c: band, stone, setting.
void _ring(PlainBuild b) {
  const r = 0.012, hz = 0.0032;
  final c = b.c, kind = _metalOf(c[0]);
  // (Standing on its edge, the stone on top.)
  extrude(
    b.s,
    circle(r, 12),
    const [(-hz, 0.94), (-hz * 0.4, 1), (hz * 0.4, 1), (hz, 0.94)],
    frameFwd(v3(0, r, 0)),
    side: b.art(kind, c[0], 48, 8, (a) {
      a.rect(0, 1, 48, 1, mix(c[0], 0xFFFFFFFF, 0.5));
      a.rect(0, 6, 48, 1, shade(c[0], 0.6));
    }, edge: 'none'),
    cap0: b.mat(kind, shade(c[0], 0.8), w: 16, h: 16, edge: 'none'),
    cap1: b.mat(kind, shade(c[0], 0.8), w: 16, h: 16, edge: 'none'),
    hole: circle(r - 0.0024, 12),
    holeSide: b.mat(kind, shade(c[0], 0.6), w: 16, h: 8, edge: 'none'),
  );
  // (Its setting: a collar with claws; the stone a little big.)
  turned(
    b.s,
    v3(0, 2 * r + 0.0002, 0),
    const [(0.0042, 0), (0.0066, 0.003), (0.0066, 0.0042)],
    b.art(_metalOf(c[2]), c[2], 24, 8, (a) {
      a.stripes(0, 0, 24, 8, shade(c[2], 0.55), period: 4, on: 1, slant: 0);
    }, edge: 'none'),
    sides: 6,
    end0: false,
  );
  turned(
    b.s,
    v3(0, 2 * r + 0.0046, 0),
    const [(0.0058, 0), (0.0068, 0.0018), (0.0038, 0.0052)],
    b.art(
      'foil',
      c[1],
      24,
      12,
      (a) {
        a.stripes(
          0,
          0,
          24,
          12,
          shade(c[1], 0.65),
          period: 4,
          on: 1,
          slant: 0.5,
        );
        a.rect(0, 3, 24, 1, mix(c[1], 0xFFFFFFFF, 0.6));
      },
      edge: 'none',
      wearK: 0.3,
    ),
    sides: 6,
    end0: false,
    cap1: b.art(
      'foil',
      mix(c[1], 0xFFFFFFFF, 0.25),
      12,
      12,
      (a) => _gemArt(a, c[1]),
      edge: 'none',
      wearK: 0.3,
    ),
  );
  b.hold = v3(0, r, 0);
  b.holdRadius = hz;
  b.points['stone'] = v3(0, 2 * r + 0.0098, 0);
  b.game['wornOn'] = 'finger';
}

// c: metal, stone, rays, chain.
void _amulet(PlainBuild b) {
  final c = b.c, kind = _metalOf(c[0]);
  const pz = 0.026;
  // (A medallion lying on its back: rays round a stone, a bail at its
  // top, the chain looped above it.)
  turned(
    b.s,
    v3(0, 0, pz),
    const [(0.016, 0), (0.0185, 0.0015), (0.0185, 0.0035), (0.016, 0.005)],
    b.art(kind, c[0], 32, 8, (a) {
      a.stripes(0, 2, 32, 4, shade(c[0], 0.6), period: 4, on: 1, slant: 0);
    }, edge: 'none'),
    sides: 10,
    cap0: b.mat(kind, shade(c[0], 0.6), w: 16, h: 16, edge: 'none'),
    cap1: b.art(kind, c[0], 40, 40, (a) {
      for (var i = 0; i < 12; i++) {
        final t = i * math.pi / 6;
        a.line(
          20 + 9 * math.cos(t),
          20 + 9 * math.sin(t),
          20 + 17 * math.cos(t),
          20 + 17 * math.sin(t),
          c[2],
        );
      }
      a.ring(20, 20, 18, 1, shade(c[0], 0.55));
      a.disc(20, 20, 9, shade(c[0], 0.55));
    }, edge: 'none'),
  );
  turned(
    b.s,
    v3(0, 0.0052, pz),
    const [(0.0085, 0), (0.0075, 0.003), (0.004, 0.0055)],
    b.art(
      'foil',
      c[1],
      24,
      12,
      (a) {
        a.stripes(
          0,
          0,
          24,
          12,
          shade(c[1], 0.65),
          period: 4,
          on: 1,
          slant: 0.5,
        );
        a.rect(0, 2, 24, 1, mix(c[1], 0xFFFFFFFF, 0.6));
      },
      edge: 'none',
      wearK: 0.3,
    ),
    sides: 6,
    end0: false,
    cap1: b.art(
      'foil',
      mix(c[1], 0xFFFFFFFF, 0.25),
      12,
      12,
      (a) => _gemArt(a, c[1]),
      edge: 'none',
      wearK: 0.3,
    ),
  );
  pbox(
    b.s,
    v3(-0.003, 0.001, pz - 0.0245),
    v3(0.003, 0.004, pz - 0.019),
    b.mat(kind, shade(c[0], 0.8), w: 8, h: 8),
  );
  final link = b.art(_metalOf(c[3]), c[3], 8, 48, (a) {
    for (var y = 0; y < 48; y += 3) {
      a.rect(0, y, 8, 1, shade(c[3], 0.5));
    }
  }, edge: 'none');
  const cz = pz - 0.0255 - 0.0018 - 0.019;
  pipe(
    b.s,
    [
      for (var i = 0; i < 12; i++)
        v3(
          0.017 * math.sin(i * math.pi / 6),
          0.0016,
          cz + 0.019 * math.cos(i * math.pi / 6),
        ),
    ],
    0.0021,
    link,
    sides: 4,
    loop: true,
    normal: v3(0, 1, 0),
  );
  b.hold = v3(0, 0.0025, pz);
  b.holdRadius = 0.018;
  b.points['stone'] = v3(0, 0.0107, pz);
  b.game['wornOn'] = 'neck';
}

// c: dice, pips, cord.
void _dice(PlainBuild b) {
  const s = 0.024;
  final c = b.c;
  Tex face(List<(int, int)> pips) => b.art('plastic', c[0], 16, 16, (a) {
    a.frame(0, 0, 16, 16, shade(c[0], 0.75));
    for (final (x, y) in pips) {
      a.disc(x, y, 1.8, c[1]);
    }
  }, edge: 'none');
  final one = face([(8, 8)]);
  final three = face([(4, 4), (8, 8), (12, 12)]);
  final five = face([(4, 4), (12, 4), (8, 8), (4, 12), (12, 12)]);
  final six = face([(4, 3), (4, 8), (4, 13), (12, 3), (12, 8), (12, 13)]);
  // (A pair of dice on one cord, the kind hung from a mirror.)
  void die(double x, double z, double turn, Tex top, Tex front, Tex right) {
    placed(b.s, xf(at: v3(x, 0, z), ry: turn), () {
      pbox(
        b.s,
        v3(-s / 2, 0, -s / 2),
        v3(s / 2, s, s / 2),
        one,
        top: top,
        front: front,
        right: right,
        left: three,
      );
    });
  }

  die(-0.021, 0.004, 0.45, five, six, three);
  die(0.021, -0.004, -0.3, six, three, five);
  pipe(
    b.s,
    [
      v3(-0.021, s + 0.0018, 0.004),
      v3(-0.017, s + 0.012, 0.002),
      v3(0, s + 0.019, 0),
      v3(0.017, s + 0.012, -0.002),
      v3(0.021, s + 0.0018, -0.004),
    ],
    0.0016,
    b.art('canvas', c[2], 8, 24, (a) {
      a.stripes(0, 0, 8, 24, shade(c[2], 0.6), period: 3, on: 1);
    }, edge: 'none'),
    sides: 4,
  );
  b.hold = v3(0, s + 0.019, 0);
  b.holdRadius = 0.003;
  b.game['wornOn'] = 'charm';
}

// c: metal, enamel, emblem.
void _badge(PlainBuild b) {
  final c = b.c, kind = _metalOf(c[0]);
  // (A five-pointed star with a round middle; a bolt of lightning on it.)
  final star = [
    for (var i = 0; i < 10; i++)
      () {
        final t = -math.pi / 2 + i * math.pi / 5 + math.pi;
        final q = i.isEven ? 0.03 : 0.0135;
        return (q * math.cos(t), q * math.sin(t));
      }(),
  ];
  extrude(
    b.s,
    star,
    const [(0, 0.96), (0.0012, 1), (0.003, 1), (0.004, 0.93)],
    frameUp(),
    side: b.mat(kind, shade(c[0], 0.7), w: 16, h: 8, edge: 'none'),
    cap0: b.mat(kind, shade(c[0], 0.55), w: 16, h: 16, edge: 'none'),
    cap1: b.art(kind, c[0], 48, 48, (a) {
      for (var i = 0; i < 5; i++) {
        final t = -math.pi / 2 + i * 2 * math.pi / 5;
        a.line(
          24,
          24,
          24 + 22 * math.cos(t),
          24 + 22 * math.sin(t),
          shade(c[0], 0.6),
        );
        a.disc(
          24 + 19.5 * math.cos(t),
          24 + 19.5 * math.sin(t),
          1.5,
          mix(c[0], 0xFFFFFFFF, 0.6),
        );
      }
    }, edge: 'none'),
  );
  turned(
    b.s,
    v3(0, 0.0042, 0),
    const [(0.0125, 0), (0.0125, 0.0012), (0.011, 0.0022)],
    b.mat(kind, shade(c[0], 0.75), w: 16, h: 8, edge: 'none'),
    sides: 10,
    end0: false,
    cap1: b.art(
      'plastic',
      c[1],
      32,
      32,
      (a) {
        a.ring(16, 16, 15, 2, c[0]);
        a.ring(16, 16, 12, 1, mix(c[1], 0xFFFFFFFF, 0.4));
        // (The bolt.)
        a.line(19, 6, 12, 17, c[2]);
        a.line(20, 6, 13, 17, c[2]);
        a.line(13, 16, 19, 16, c[2]);
        a.line(19, 15, 12, 26, c[2]);
        a.line(20, 15, 13, 26, c[2]);
        a.px(9, 9, 0xFFFFFFFF);
        a.px(10, 8, 0xFFFFFFFF);
      },
      edge: 'none',
      wearK: 0.5,
    ),
  );
  b.hold = v3(0, 0.002, 0);
  b.holdRadius = 0.013;
  b.game['wornOn'] = 'chest';
}

// c: band, stripe, second stripe.
void _wristband(PlainBuild b) {
  const r0 = 0.029, r1 = 0.0345, h = 0.042, n = 12;
  final c = b.c;
  void loops(PlainArt a) {
    // (Terry cloth: rows of little loops.)
    for (var y = 0; y < a.h; y += 2) {
      a.stripes(
        y.isEven ? 0 : 1,
        y,
        a.w,
        1,
        0xFF000000,
        period: 2,
        on: 1,
        slant: 0,
        a: 0.1,
      );
    }
  }

  final outer = b.art('canvas', c[0], 64, 24, (a) {
    a.rect(0, 5, 64, 4, c[1]);
    a.rect(0, 10, 64, 4, c[2]);
    a.rect(0, 15, 64, 4, c[1]);
    loops(a);
    a.rect(0, 0, 64, 1, shade(c[0], 0.7));
    a.rect(0, 23, 64, 1, shade(c[0], 0.7));
  }, edge: 'none');
  final rim = b.art('canvas', shade(c[0], 0.85), 32, 8, loops, edge: 'none');
  final inner = b.art('canvas', shade(c[0], 0.6), 32, 8, loops, edge: 'none');
  // (A sweatband standing on its edge, soft and a little puffed.)
  turned(
    b.s,
    Vector3.zero(),
    const [
      (r0, 0),
      (r1 - 0.0015, 0.002),
      (r1, 0.008),
      (r1, h - 0.008),
      (r1 - 0.0015, h - 0.002),
      (r0, h),
      (r0, 0),
    ],
    outer,
    sides: n,
    end0: false,
    end1: false,
    bands: [rim, rim, outer, rim, rim, inner],
  );
  b.hold = v3(0.03, h / 2, 0);
  b.holdRadius = 0.004;
  b.game['wornOn'] = 'wrist';
}

// c: body, legs, core, glow.
void _powerChip(PlainBuild b) {
  const hx = 0.019, y0 = 0.003, y1 = 0.0095;
  final c = b.c;
  if (b.clear) b.shellLook = PlainBuild.tinted;
  final kind = b.clear ? 'glass' : 'plastic';
  // (A chip on its legs: a notch and a dot at one end, a glowing core
  // under a window in its middle.)
  final top = b.art(kind, c[0], 40, 40, (a) {
    a.frame(1, 1, 38, 38, shade(c[0], 0.6));
    a.disc(6, 6, 1.6, c[1]);
    a.disc(20, 1, 3, shade(c[0], 0.5));
    if (!b.clear) {
      for (var i = 0; i < 4; i++) {
        a.line(20, 20, i.isEven ? 4 : 36, i < 2 ? 12 : 30, c[1], a: 0.7);
      }
      a.print(6, 33, 18, 1, c[1]);
    }
    a.ring(20, 20, 9, 2, c[1]);
  });
  pbox(
    b.shell,
    v3(-hx, y0, -hx),
    v3(hx, y1, hx),
    b.mat(kind, shade(c[0], 0.75), w: 16, h: 8),
    top: top,
    bottom: b.mat(kind, shade(c[0], 0.5), w: 8, h: 8),
  );
  if (b.clear) {
    // (Inside: its die on a little board.)
    pbox(
      b.inside,
      v3(-0.014, y0 + 0.0012, -0.014),
      v3(0.014, y0 + 0.003, 0.014),
      b.mat('flat', 0xFF155A38, w: 8, h: 8, edge: 'none'),
      top: b.art(
        'flat',
        0xFF1F7A4D,
        32,
        32,
        (a) => circuitArt(a, chips: 2),
        edge: 'none',
        wearK: 0,
      ),
    );
  }
  // (The core stands proud of the top.)
  turned(
    b.s,
    v3(0, y1 + (b.clear ? 0.001 : 0.0002), 0),
    const [(0.008, 0), (0.008, 0.0015), (0.0055, 0.004)],
    b.art(
      'foil',
      c[2],
      24,
      8,
      (a) {
        a.stripes(0, 0, 24, 8, c[3], period: 4, on: 1, slant: 0.5);
      },
      edge: 'none',
      wearK: 0.3,
    ),
    sides: 6,
    end0: b.clear,
    cap1: b.art(
      'flat',
      c[3],
      12,
      12,
      (a) {
        a.disc(6, 6, 4, mix(c[3], 0xFFFFFFFF, 0.6));
        a.disc(5, 5, 1.5, 0xFFFFFFFF);
      },
      edge: 'none',
      wearK: 0.2,
    ),
  );
  final leg = b.art(_metalOf(c[1]), c[1], 8, 8, (a) {
    a.rect(0, 0, 8, 2, mix(c[1], 0xFFFFFFFF, 0.5));
  }, edge: 'none');
  for (final side in [-1.0, 1.0]) {
    for (var i = 0; i < 5; i++) {
      final z = -0.014 + i * 0.007;
      final xa = side * (hx + (b.clear ? 0.001 : 0)), xb = side * (hx + 0.0055);
      pbox(
        b.s,
        v3(math.min(xa, xb), 0, z - 0.0018),
        v3(math.max(xa, xb), 0.0045, z + 0.0018),
        leg,
      );
    }
  }
  b.hold = v3(0, (y0 + y1) / 2, 0);
  b.holdRadius = hx;
  b.points['core'] = v3(0, y1 + 0.0042, 0);
  b.game['wornOn'] = 'slot';
}

// c: border, fill, face, ink.
void _sticker(PlainBuild b) {
  final c = b.c;
  // (A die-cut burst, a white edge round it; a grinning face with a
  // flame for hair.)
  final burst = [
    for (var i = 0; i < 24; i++)
      () {
        final t = i * math.pi / 12;
        final q = i.isEven ? 0.032 : 0.0245;
        return (q * math.cos(t), q * math.sin(t));
      }(),
  ];
  extrude(
    b.s,
    burst,
    const [(0, 1), (0.0008, 1)],
    frameUp(),
    side: b.mat('paper', c[0], w: 8, h: 8, edge: 'none'),
    cap0: b.art('paper', _white, 24, 24, (a) {
      // (Its backing paper, slit down the middle.)
      a.stripes(0, 0, 24, 24, shade(_white, 0.85), period: 6, on: 1, slant: 0);
      a.rect(11, 0, 1, 24, shade(_white, 0.6));
    }, edge: 'none'),
    cap1: b.art('print', c[0], 64, 64, (a) {
      for (var i = 0; i < 24; i += 2) {
        final t = i * math.pi / 12;
        a.line(32, 32, 32 + 28 * math.cos(t), 32 + 28 * math.sin(t), c[1]);
        a.line(33, 32, 33 + 28 * math.cos(t), 32 + 28 * math.sin(t), c[1]);
      }
      a.disc(32, 32, 22, c[1]);
      a.ring(32, 32, 22, 1, c[3]);
      // (Flame, face, eyes, grin.)
      a.disc(32, 20, 7, c[3]);
      a.disc(27, 17, 4, c[3]);
      a.disc(37, 16, 4, c[3]);
      a.disc(32, 36, 13, c[2]);
      a.ring(32, 36, 13, 1, c[3]);
      a.rect(25, 31, 5, 4, c[3]);
      a.rect(35, 31, 5, 4, c[3]);
      a.px(26, 32, 0xFFFFFFFF);
      a.px(36, 32, 0xFFFFFFFF);
      a.rect(25, 40, 15, 4, c[3]);
      for (var x = 26; x < 39; x += 3) {
        a.rect(x, 41, 2, 2, 0xFFFFFFFF);
      }
      a.line(8, 50, 20, 10, 0xFFFFFFFF, a: 0.25);
    }, edge: 'none'),
  );
  b.hold = v3(0, 0.0004, 0.02);
  b.holdRadius = 0.01;
  b.game['wornOn'] = 'stuck';
}

// c: tags, silencer, chain, stamp.
void _dogTags(PlainBuild b) {
  final c = b.c, kind = _metalOf(c[0]);
  Tex face(int seed) => b.art(kind, c[0], 28, 48, (a) {
    // (A rubber rim, the hole for the chain, lines stamped in it.)
    a.frame(0, 0, 28, 48, c[1]);
    a.frame(1, 1, 26, 46, c[1]);
    a.disc(14, 6, 2, _dark);
    a.ring(14, 6, 3, 1, shade(c[0], 0.6));
    for (var i = 0; i < 5; i++) {
      a.print(5, 15 + i * 6, 12 + (i * 7 + seed * 5) % 8, 1, c[3]);
    }
    a.line(5, 44, 20, 12, 0xFFFFFFFF, a: 0.2);
  });
  final edge = b.mat('rubber', c[1], w: 16, h: 8, edge: 'none');
  final under = b.mat(kind, shade(c[0], 0.6), w: 16, h: 16, edge: 'none');
  placed(b.s, xf(at: v3(0, 0, 0.008)), () {
    // (Two tags, one lying half over the other, on a ball chain.)
    for (final (x, y, z, turn, seed) in [
      (-0.008, 0.0, 0.0, 0.3, 0),
      (0.008, 0.0015, 0.002, -0.25, 1),
    ]) {
      placed(b.s, xf(at: v3(x, y, z), ry: turn), () {
        extrude(
          b.s,
          roundRect(0.028, 0.05, 0.008, n: 3),
          const [(0, 1), (0.0012, 1)],
          frameUp(),
          side: edge,
          cap0: under,
          cap1: face(seed),
        );
      });
    }
    pipe(
      b.s,
      [
        for (var i = 0; i < 12; i++)
          v3(
            0.015 * math.sin(i * math.pi / 6),
            // (It comes up over the tags it is threaded through.)
            0.0016 +
                0.0034 *
                    ((math.cos(i * math.pi / 6) + 0.2) / 0.7).clamp(0.0, 1.0),
            -0.04 + 0.018 * math.cos(i * math.pi / 6),
          ),
      ],
      0.0021,
      b.art(_metalOf(c[2]), c[2], 8, 48, (a) {
        // (Its little balls.)
        for (var y = 0; y < 48; y += 2) {
          a.rect(0, y, 8, 1, shade(c[2], 0.45));
        }
      }, edge: 'none'),
      sides: 4,
      loop: true,
      normal: v3(0, 1, 0),
    );
  });
  b.hold = v3(0, 0.001, 0.008);
  b.holdRadius = 0.014;
  b.game['wornOn'] = 'neck';
}
