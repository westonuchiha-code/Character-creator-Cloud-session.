/// Repairs and supplies (plain items): a toolbox, a wrench, a repair kit,
/// a fuel can, an oil bottle and an oiler, a car battery and a cell, a
/// box of bullets, a shotgun shell and a rifle cartridge, an ammo belt
/// and a rocket. Real sizes; parts stand on each other or a little
/// apart, never into each other (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'plain_junk.dart' show rustFlakes;
import 'plain_shapes.dart';

const _ink = 0xFF26262B, _white = 0xFFF4EFE2, _steel = 0xFFB9BEC6;
const _brass = 0xFFD9A93D, _copper = 0xFFC8703A, _lead = 0xFF8A8D93;

final Map<String, PlainBuilder> supplyBuilders = {
  'toolbox': _toolbox,
  'wrench': _wrench,
  'repairKit': _repairKit,
  'fuelCan': _fuelCan,
  'oilBottle': _oilBottle,
  'oiler': _oiler,
  'carBattery': _carBattery,
  'cell': _cell,
  'bulletBox': _bulletBox,
  'shell': _shell,
  'cartridge': _cartridge,
  'ammoBelt': _ammoBelt,
  'rocket': _rocket,
};

/// A lightning bolt in a box [w] by [h] at ([x], [y]).
void _bolt(PlainArt a, int x, int y, int w, int h, int c) {
  a.picture(x, y, w, h, (u, v) {
    final mid = v < 0.5 ? 0.62 - v * 0.5 : 0.88 - v * 0.9;
    final wide = v < 0.5 ? 0.2 + v * 0.3 : 0.34 - (v - 0.5) * 0.6;
    return (u - mid).abs() < wide / 2 + 0.04 ? c : null;
  });
}

/// A drop in a box [w] by [h] at ([x], [y]).
void _drop(PlainArt a, int x, int y, int w, int h, int c) {
  a.picture(x, y, w, h, (u, v) {
    final dx = (u - 0.5) * 2;
    if (v > 0.45) {
      final dy = (v - 0.68) / 0.32;
      return dx * dx + dy * dy < 1 ? c : null;
    }
    return dx.abs() < v / 0.45 * 0.72 ? c : null;
  });
}

// ------------------------------------------------------------ tools

void _toolbox(PlainBuild b) {
  const w = 0.42, d = 0.19, h = 0.15, top = 0.186;
  final c = b.c;
  final plastic = c.length > 4;
  final kind = plastic ? 'plastic' : 'paint';
  Tex wall(bool front) => b.art(kind, c[0], 96, 40, (a) {
    // (A pressed panel; on the front the lid's lip.)
    a.frame(5, 8, 86, 27, shade(c[0], 0.72));
    a.frame(6, 9, 84, 25, mix(c[0], 0xFFFFFFFF, 0.25));
    a.rect(0, 2, 96, 2, shade(c[0], 0.6));
    a.rect(0, 4, 96, 1, mix(c[0], 0xFFFFFFFF, 0.3));
    if (front) a.print(38, 20, 20, 2, shade(c[0], 0.6), gap: 3);
  });
  Tex roof(bool flat) => b.art(kind, c[1], 96, flat ? 32 : 16, (a) {
    if (flat) {
      a.frame(6, 4, 84, 24, shade(c[1], 0.7));
      for (var x = 14; x < 84; x += 6) {
        a.rect(x, 8, 2, 16, shade(c[1], 0.82), a: 0.7);
      }
    } else {
      a.rect(0, 7, 96, 1, shade(c[1], 0.7));
    }
  });
  final slope = roof(false);
  final end = b.art(kind, c[0], 48, 48, (a) {
    a.rect(0, 9, 48, 2, shade(c[0], 0.6));
    a.frame(8, 16, 32, 24, shade(c[0], 0.72));
    // (A rivet in each corner.)
    for (final (x, y) in const [(11, 19), (36, 19), (11, 36), (36, 36)]) {
      a.px(x, y, mix(c[0], 0xFFFFFFFF, 0.5));
      a.px(x, y + 1, shade(c[0], 0.5));
    }
  });
  extrude(
    b.s,
    const [
      (-d / 2, 0),
      (d / 2, 0),
      (d / 2, h),
      (d / 2 - 0.035, top),
      (-d / 2 + 0.035, top),
      (-d / 2, h),
    ],
    const [(-w / 2, 1), (w / 2, 1)],
    frameSide(),
    side: slope,
    sides: [
      b.mat(kind, shade(c[0], 0.8)),
      wall(false),
      slope,
      roof(true),
      slope,
      wall(true),
    ],
    across: true,
    cap0: end,
    cap1: end,
  );
  // (The handle stands on the lid; two latches on the front.)
  final grip = b.mat(
    plastic ? 'plastic' : 'metal',
    c[2],
    w: 16,
    h: 16,
    edge: 'none',
  );
  pipe(
    b.s,
    [
      v3(-0.075, top, 0),
      v3(-0.075, top + 0.024, 0),
      v3(-0.06, top + 0.036, 0),
      v3(0.06, top + 0.036, 0),
      v3(0.075, top + 0.024, 0),
      v3(0.075, top, 0),
    ],
    0.0075,
    grip,
    sides: 6,
    normal: v3(0, 0, 1),
  );
  final latch = b.art('metal', c[3], 16, 24, (a) {
    a.rect(2, 3, 12, 3, shade(c[3], 0.55));
    a.rect(5, 14, 6, 6, shade(c[3], 0.6));
  });
  for (final x in [-0.12, 0.12]) {
    pbox(
      b.s,
      v3(x - 0.016, h - 0.05, d / 2),
      v3(x + 0.016, h - 0.004, d / 2 + 0.007),
      latch,
    );
  }
  b.hold = v3(0, top + 0.036, 0);
  b.holdRadius = 0.0075;
  b.points['handle'] = v3(0, top + 0.036, 0);
}

void _wrench(PlainBuild b) {
  const t = 0.0065, s = 0.0075;
  final c = b.c;
  final kind = c[0] == 0xFF6A5A4A ? 'rusty' : 'metal';
  final side = b.mat(kind, shade(c[0], 0.85), w: 32, h: 8, edge: 'none');
  final face = b.art(kind, c[0], 96, 24, (a) {
    // (A sunk panel along the shaft with its size stamped in; the jaw's
    // ground faces.)
    a.rect(28, 9, 42, 6, shade(c[0], 0.72));
    a.rect(28, 9, 42, 1, shade(c[0], 0.5));
    a.rect(28, 14, 42, 1, mix(c[0], 0xFFFFFFFF, 0.4));
    a.text('14', 49, 12, mix(c[0], 0xFFFFFFFF, 0.55));
    a.rect(0, 0, 16, 24, mix(c[0], 0xFFFFFFFF, 0.18), a: 0.6);
  }, edge: 'none');
  const x0 = -0.006;
  // (The ring end: a flat of its twelve sides against the shaft's end.)
  const rr = 0.0175;
  final ringX = x0 + 0.0683 + rr * math.cos(math.pi / 12);
  // (The dipped grip stands a little proud of the shaft, so the wrench
  // lies on it.)
  final lift = c[1] != c[0] ? 0.0012 : 0.0;
  placed(b.s, xf(at: v3(0, lift, 0)), () {
    extrude(
      b.s,
      const [
        (x0 + 0.068, -s),
        (x0 + 0.068, s),
        (x0 - 0.05, s),
        (x0 - 0.058, 0.017),
        (x0 - 0.068, 0.022),
        (x0 - 0.082, 0.022),
        (x0 - 0.092, 0.016),
        (x0 - 0.094, 0.0078),
        (x0 - 0.068, 0.0078),
        (x0 - 0.068, -0.0078),
        (x0 - 0.094, -0.0078),
        (x0 - 0.092, -0.016),
        (x0 - 0.082, -0.022),
        (x0 - 0.068, -0.022),
        (x0 - 0.058, -0.017),
        (x0 - 0.05, -s),
      ],
      const [(0, 1), (t, 1)],
      frameUp(),
      side: side,
      cap0: face,
      cap1: face,
    );
    final ring = b.art(kind, c[0], 24, 24, (a) {
      a.ring(12, 12, 11, 2, mix(c[0], 0xFFFFFFFF, 0.25));
      a.ring(12, 12, 7.5, 1, shade(c[0], 0.6));
    }, edge: 'none');
    extrude(
      b.s,
      circle(rr, 12, turn: math.pi / 12),
      const [(0, 1), (t + 0.0015, 1)],
      frameUp(v3(ringX, 0, 0)),
      side: side,
      cap0: ring,
      cap1: ring,
      hole: circle(0.0105, 12, turn: math.pi / 12),
      holeSide: b.mat(kind, shade(c[0], 0.6), w: 8, h: 8, edge: 'none'),
    );
    if (c[1] != c[0]) {
      // (A dipped grip round the shaft, a little off it.)
      pbox(
        b.s,
        v3(x0 - 0.03, -0.0012, -s - 0.0012),
        v3(x0 + 0.03, 0, s + 0.0012),
        b.mat('rubber', c[1], w: 32, h: 8),
      );
      pbox(
        b.s,
        v3(x0 - 0.03, t, -s - 0.0012),
        v3(x0 + 0.03, t + 0.0012, s + 0.0012),
        b.mat('rubber', c[1], w: 32, h: 8),
      );
    }
  });
  b.hold = v3(x0, t / 2 + lift, 0);
  b.holdRadius = s;
  b.points['jaw'] = v3(x0 - 0.08, t / 2 + lift, 0);
  b.points['ring'] = v3(ringX, t / 2 + lift, 0);
}

void _repairKit(PlainBuild b) {
  const w = 0.15, d = 0.095, h0 = 0.016, h1 = 0.036;
  final c = b.c;
  final shape = roundRect(w, d, 0.012, n: 2);
  extrude(
    b.s,
    shape,
    const [(0, 0.96), (0.003, 1), (h0, 1)],
    frameUp(),
    side: b.art('plastic', c[0], 96, 8, (a) {
      a.rect(0, 0, 96, 2, shade(c[0], 0.6));
    }, edge: 'none'),
    cap0: b.mat('plastic', shade(c[0], 0.8)),
    cap1: b.mat('plastic', shade(c[0], 0.55)),
  );
  final lidSide = b.art(b.clear ? 'glass' : 'plastic', c[1], 96, 8, (a) {
    a.rect(0, 6, 96, 2, shade(c[1], 0.7));
    a.rect(44, 3, 8, 5, c[3]);
  }, edge: 'none');
  final lidTop = b.clear
      ? b.art('glass', c[1], 48, 32, (a) {
          a.frame(2, 2, 44, 28, shade(c[1], 0.75));
          a.line(6, 26, 16, 6, 0xFFFFFFFF, a: 0.45);
          a.line(9, 26, 19, 6, 0xFFFFFFFF, a: 0.45);
        }, edge: 'none')
      : b.art('plastic', c[1], 64, 40, (a) {
          a.frame(3, 3, 58, 34, shade(c[1], 0.7));
          // (A spanner across a cog.)
          a.ring(22, 20, 10, 4, c[2]);
          for (var i = 0; i < 8; i++) {
            final t = i * math.pi / 4;
            a.disc(22 + 11.5 * math.cos(t), 20 + 11.5 * math.sin(t), 2.2, c[2]);
          }
          a.line(12, 30, 32, 10, c[3]);
          a.line(13, 30, 33, 10, c[3]);
          a.line(12, 29, 32, 9, c[3]);
          a.disc(33, 9, 3, c[3]);
          a.disc(34, 8, 1.5, c[1]);
          a.print(40, 12, 18, 5, c[2], gap: 4);
        });
  if (b.clear) b.shellLook = PlainBuild.tinted;
  extrude(
    b.shell,
    shape,
    const [(h0 + 0.0004, 1), (h1 - 0.003, 1), (h1, 0.95)],
    frameUp(),
    side: lidSide,
    cap0: b.mat(b.clear ? 'glass' : 'plastic', shade(c[1], 0.8)),
    cap1: lidTop,
  );
  if (b.clear) {
    // (Inside: patches, a tube of glue, a little spanner, a rasp.)
    final y = h0 + 0.0012;
    for (final (x, z, col) in [
      (-0.05, -0.02, 0xFFE8304E),
      (-0.05, 0.018, 0xFF2D2A33),
      (-0.018, -0.022, 0xFFFF8A1F),
    ]) {
      turned(
        b.inside,
        v3(x, y, z),
        const [(0.013, 0), (0.013, 0.003)],
        b.mat('rubber', col, w: 8, h: 8, edge: 'none'),
        sides: 8,
        cap1: b.art(
          'rubber',
          col,
          16,
          16,
          (a) {
            a.ring(8, 8, 7, 2, 0xFFFF8A1F);
          },
          edge: 'none',
          wearK: 0,
        ),
        end0: false,
      );
    }
    turned(
      b.inside,
      v3(-0.03, y + 0.007, 0.018),
      const [(0.004, 0), (0.007, 0.006), (0.007, 0.05), (0.002, 0.058)],
      b.art(
        'print',
        _white,
        16,
        32,
        (a) {
          a.rect(0, 8, 16, 10, 0xFF2D6BD9);
        },
        edge: 'none',
        wearK: 0,
      ),
      axis: v3(1, 0, 0),
      sides: 6,
    );
    pbox(
      b.inside,
      v3(0.012, y, -0.034),
      v3(0.06, y + 0.004, -0.014),
      b.art('metal', _steel, 32, 16, (a) {
        a.stripes(2, 2, 28, 12, 0xFF6E6E78, period: 3, on: 1);
      }, wearK: 0),
    );
    pbox(
      b.inside,
      v3(0.035, y, 0.012),
      v3(0.062, y + 0.006, 0.034),
      b.art('board', 0xFFF2E26B, 16, 16, (a) {
        a.print(2, 4, 12, 3, _ink, gap: 3);
      }, wearK: 0),
    );
  }
  b.hold = v3(0, h1 / 2, 0);
  b.holdRadius = d / 2;
}

// ------------------------------------------------------------ fuel and oil

void _fuelCan(PlainBuild b) {
  const d = 0.15;
  final c = b.c;
  final plastic = c.length > 4;
  final kind = plastic ? 'plastic' : 'paint';
  Tex face(bool front) => b.art(kind, c[0], 64, 80, (a) {
    // (The cross pressed into its side, to stiffen it.)
    for (var k = -1; k <= 1; k++) {
      final col = k == 0
          ? shade(c[0], 0.66)
          : (k < 0 ? shade(c[0], 0.82) : mix(c[0], 0xFFFFFFFF, 0.28));
      a.line(10 + k, 24, 54 + k, 70, col);
      a.line(54 + k, 24, 10 + k, 70, col);
    }
    a.frame(6, 20, 52, 54, shade(c[0], 0.7));
    a.frame(7, 21, 50, 52, mix(c[0], 0xFFFFFFFF, 0.22));
    if (front) {
      a.rect(22, 40, 20, 14, c[3]);
      _drop(a, 28, 41, 8, 12, c[0]);
    }
  });
  final side = b.art(kind, c[0], 128, 16, (a) {
    a.rect(0, 7, 128, 2, shade(c[0], 0.6));
    a.rect(0, 9, 128, 1, mix(c[0], 0xFFFFFFFF, 0.3));
  }, edge: 'v');
  extrude(
    b.s,
    const [
      (-0.15, 0),
      (0.15, 0),
      (0.17, 0.02),
      (0.17, 0.37),
      (0.135, 0.405),
      (-0.05, 0.405),
      (-0.17, 0.33),
      (-0.17, 0.02),
    ],
    const [
      (-d / 2, 0.93),
      (-d / 2 + 0.014, 1),
      (d / 2 - 0.014, 1),
      (d / 2, 0.93),
    ],
    frameFwd(),
    side: side,
    cap0: face(false),
    cap1: face(true),
    about: (0, 0.2),
  );
  // (The spout on the sloping shoulder, its cap; three bars to carry it.)
  final dir = v3(-0.53, 0.848, 0).normalized();
  final foot = v3(-0.11, 0.3675, 0) + dir * 0.0004;
  turned(
    b.s,
    foot,
    const [(0.024, 0), (0.024, 0.03)],
    b.mat('metal', _lead, w: 16, h: 8, edge: 'none'),
    axis: dir,
    sides: 8,
  );
  turned(
    b.s,
    foot + dir * 0.0302,
    const [(0.03, 0), (0.03, 0.016), (0.024, 0.02)],
    b.art(plastic ? 'plastic' : 'metal', c[1], 32, 8, (a) {
      a.stripes(0, 0, 32, 8, shade(c[1], 0.6), period: 4, on: 1, slant: 0);
    }, edge: 'none'),
    axis: dir,
    sides: 8,
  );
  final bar = b.mat(kind, c[2], w: 16, h: 16, edge: 'none');
  for (final z in [-0.04, 0.0, 0.04]) {
    pipe(
      b.s,
      [
        v3(-0.02, 0.405, z),
        v3(-0.02, 0.44, z),
        v3(0.11, 0.44, z),
        v3(0.11, 0.405, z),
      ],
      0.008,
      bar,
      sides: 4,
      normal: v3(0, 0, 1),
    );
  }
  b.hold = v3(0.045, 0.44, 0);
  b.holdRadius = 0.008;
  b.points['spout'] = foot + dir * 0.05;
  b.points['handle'] = v3(0.045, 0.44, 0);
  b.game['holds'] = 'fuel';
  b.game['litres'] = 20;
}

void _oilBottle(PlainBuild b) {
  const d = 0.062;
  final c = b.c;
  final face = b.art('plastic', c[0], 48, 80, (a) {
    // (A wrapped label: a stripe, a big drop, what it is.)
    a.rect(4, 26, 40, 46, c[1]);
    a.rect(4, 26, 40, 5, c[2]);
    a.rect(4, 67, 40, 5, c[2]);
    _drop(a, 16, 34, 16, 20, c[2]);
    a.text('OIL', 24, 60, c[2]);
    // (Moulded grip ribs up the side.)
    for (var y = 30; y < 68; y += 4) {
      a.rect(0, y, 3, 1, shade(c[0], 0.7));
    }
  });
  final back = b.art('plastic', c[0], 48, 80, (a) {
    a.rect(6, 28, 36, 40, c[1]);
    a.print(9, 32, 30, 9, c[2], gap: 4);
    // (A see-through gauge strip down the edge.)
    a.rect(42, 20, 3, 52, shade(c[0], 0.55));
    a.rect(43, 40, 1, 32, 0xFFD9A93D);
  });
  extrude(
    b.s,
    const [
      (-0.048, 0),
      (0.048, 0),
      (0.055, 0.008),
      (0.055, 0.15),
      (0.02, 0.19),
      (-0.012, 0.2),
      (-0.012, 0.215),
      (-0.05, 0.215),
      (-0.055, 0.205),
      (-0.055, 0.008),
    ],
    const [(-d / 2, 0.9), (-d / 2 + 0.01, 1), (d / 2 - 0.01, 1), (d / 2, 0.9)],
    frameFwd(),
    side: b.mat('plastic', c[0], w: 64, h: 8, edge: 'none'),
    cap0: back,
    cap1: face,
    about: (0, 0.1),
  );
  turned(
    b.s,
    v3(-0.031, 0.2152, 0),
    const [(0.019, 0), (0.019, 0.018), (0.016, 0.021)],
    b.art('plastic', c[3], 32, 8, (a) {
      a.stripes(0, 0, 32, 8, shade(c[3], 0.65), period: 4, on: 1, slant: 0);
    }, edge: 'none'),
    sides: 10,
  );
  b.hold = v3(0, 0.1, 0);
  b.holdRadius = d / 2;
  b.points['spout'] = v3(-0.031, 0.236, 0);
  b.game['holds'] = 'oil';
  b.game['litres'] = 1;
}

void _oiler(PlainBuild b) {
  final c = b.c;
  final kind = c[0] == _copper || c[0] == _brass ? 'brass' : 'paint';
  turned(
    b.s,
    Vector3.zero(),
    const [
      (0.036, 0),
      (0.038, 0.004),
      (0.038, 0.048),
      (0.014, 0.082),
      (0.009, 0.088),
    ],
    b.art(kind, c[0], 48, 32, (a) {
      a.rect(0, 22, 48, 2, shade(c[0], 0.6));
      a.rect(0, 29, 48, 1, shade(c[0], 0.6));
      a.rect(6, 0, 3, 32, 0xFFFFFFFF, a: 0.25);
      rustFlakes(b, a, 11);
    }, edge: 'v'),
    sides: 12,
    cap0: b.mat(kind, shade(c[0], 0.7)),
  );
  // (The spout: up, then out to a fine tip.)
  final neck = b.mat(
    c[1] == _brass ? 'brass' : 'metal',
    c[1],
    w: 8,
    h: 16,
    edge: 'none',
  );
  turned(
    b.s,
    v3(0, 0.0882, 0),
    const [(0.0075, 0), (0.0075, 0.008), (0.005, 0.011)],
    neck,
    sides: 8,
  );
  pipe(
    b.s,
    [
      v3(0, 0.0994, 0),
      v3(0, 0.118, 0),
      v3(0.012, 0.14, 0),
      v3(0.045, 0.165, 0),
      v3(0.095, 0.178, 0),
    ],
    0.0036,
    neck,
    sides: 5,
    normal: v3(0, 0, 1),
  );
  // (The thumb lever on its bracket, off the back of the can.)
  final lever = b.mat(c[1] == _brass ? 'brass' : 'metal', c[1], w: 8, h: 8);
  pbox(b.s, v3(-0.052, 0.03, -0.006), v3(-0.0392, 0.036, 0.006), lever);
  pbox(b.s, v3(-0.058, 0.0362, -0.009), v3(-0.044, 0.075, 0.009), lever);
  b.hold = v3(0, 0.028, 0);
  b.holdRadius = 0.038;
  b.points['spout'] = v3(0.095, 0.178, 0);
  b.game['holds'] = 'oil';
}

// ------------------------------------------------------------ power

void _carBattery(PlainBuild b) {
  const w = 0.24, d = 0.17, h = 0.165;
  final c = b.c;
  final front = b.art('plastic', c[0], 80, 56, (a) {
    a.rect(0, 0, 80, 12, c[1]);
    a.rect(0, 12, 80, 1, shade(c[1], 0.6));
    a.rect(8, 20, 64, 28, c[2]);
    _bolt(a, 12, 22, 14, 24, c[3]);
    a.print(32, 25, 34, 4, c[3], gap: 5);
    a.bars(52, 40, 16, 6, _ink);
    if (b.way.id == 'rusty') {
      // (Leaked from its posts: green and white down its front.)
      for (final (x, w, h) in const [(10, 7, 17), (18, 3, 9), (62, 8, 22)]) {
        a.rect(x, 0, w, h, 0xFF7FC8B4);
        a.rect(x + 1, 0, w - 2, h - 4, 0xFFD8F0E4);
      }
    }
  });
  final side = b.art('plastic', c[0], 56, 56, (a) {
    a.rect(0, 0, 56, 12, c[1]);
    a.rect(0, 12, 56, 1, shade(c[1], 0.6));
    for (var x = 8; x < 50; x += 7) {
      a.rect(x, 20, 2, 30, shade(c[0], 0.78));
    }
  });
  final top = b.art('plastic', c[1], 80, 56, (a) {
    a.frame(3, 3, 74, 50, shade(c[1], 0.7));
    a.cross(14, 44, 7, 1, 0xFFE8304E);
    a.rect(62, 44, 7, 1, _white);
  });
  pbox(
    b.s,
    v3(-w / 2, 0, -d / 2),
    v3(w / 2, h, d / 2),
    side,
    front: front,
    back: front,
    top: top,
    bottom: b.mat('plastic', shade(c[0], 0.7)),
  );
  // (Six cell caps in a row; the two posts, red and black collars.)
  final capT = b.art('plastic', c[3], 16, 16, (a) {
    a.rect(3, 7, 10, 2, shade(c[3], 0.6));
  }, edge: 'none');
  final capS = b.mat('plastic', shade(c[3], 0.8), w: 16, h: 8, edge: 'none');
  for (var i = 0; i < 6; i++) {
    turned(
      b.s,
      v3(-0.085 + i * 0.034, h, -0.02),
      const [(0.0115, 0), (0.0115, 0.006)],
      capS,
      sides: 8,
      cap1: capT,
      end0: false,
    );
  }
  for (final (x, col) in [(-0.085, 0xFFE8304E), (0.085, 0xFF2D2A33)]) {
    turned(
      b.s,
      v3(x, h, 0.045),
      const [(0.016, 0), (0.016, 0.005)],
      b.mat('plastic', col, w: 16, h: 8, edge: 'none'),
      sides: 8,
      end0: false,
    );
    turned(
      b.s,
      v3(x, h + 0.0052, 0.045),
      const [(0.0095, 0), (0.008, 0.018)],
      b.mat('metal', _lead, w: 16, h: 8, edge: 'none'),
      sides: 8,
      end0: false,
    );
  }
  // (A strap to carry it by.)
  pipe(
    b.s,
    [
      v3(-0.045, h, 0.02),
      v3(-0.045, h + 0.03, 0.02),
      v3(0.045, h + 0.03, 0.02),
      v3(0.045, h, 0.02),
    ],
    0.009,
    b.mat('rubber', 0xFF2D2A33, w: 16, h: 16, edge: 'none'),
    sides: 4,
    normal: v3(0, 0, 1),
    flat: 0.35,
  );
  b.hold = v3(0, h + 0.03, 0.02);
  b.holdRadius = 0.009;
  b.points['plus'] = v3(-0.085, h + 0.023, 0.045);
  b.points['minus'] = v3(0.085, h + 0.023, 0.045);
  b.game['volts'] = 12;
}

void _cell(PlainBuild b) {
  const r = 0.0165, n = 12;
  final c = b.c;
  final wrap = b.art('print', c[0], 64, 32, (a) {
    // (The top third another colour, a bolt, small print, + at the top.)
    a.rect(0, 0, 64, 10, c[1]);
    a.rect(0, 10, 64, 1, c[2]);
    _bolt(a, 26, 12, 12, 18, c[2]);
    a.print(44, 15, 16, 4, c[2], gap: 3);
    a.cross(8, 5, 5, 1, c[2]);
    a.cross(40, 5, 5, 1, c[2]);
  }, edge: 'v');
  turned(
    b.s,
    Vector3.zero(),
    const [(r - 0.001, 0), (r, 0.001), (r, 0.0575), (r - 0.001, 0.0585)],
    wrap,
    sides: n,
    cap0: b.art('metal', _steel, 16, 16, (a) {
      a.ring(8, 8, 5, 1, 0xFF8A8D93);
    }),
    cap1: b.art('metal', _steel, 16, 16, (a) {
      a.ring(8, 8, 7, 2, c[1]);
    }),
  );
  turned(
    b.s,
    v3(0, 0.0587, 0),
    const [(0.0048, 0), (0.0048, 0.0022)],
    b.mat('metal', _steel, w: 8, h: 8, edge: 'none'),
    sides: 8,
    end0: false,
  );
  b.hold = v3(0, 0.03, 0);
  b.holdRadius = r;
  b.points['plus'] = v3(0, 0.0609, 0);
  b.game['volts'] = 1.5;
}

// ------------------------------------------------------------ ammunition

/// A cartridge's outline from its base up: case, shoulder, bullet
/// ([r]: the case's radius, [len]: the whole length).
List<P2> _roundProfile(double r, double len) => [
  (r * 1.08, 0),
  (r * 1.08, len * 0.025),
  (r * 0.9, len * 0.04),
  (r, len * 0.06),
  (r, len * 0.56),
  (r * 0.68, len * 0.64),
  (r * 0.68, len * 0.72),
  (r * 0.62, len * 0.82),
  (r * 0.36, len * 0.94),
  (0, len),
];

/// The page for [_roundProfile]: a band per step, brass then the bullet.
List<Tex> _roundBands(
  PlainBuild b,
  int brass,
  int bullet,
  int tip, [
  int? ring,
]) {
  final cs = b.mat('brass', brass, w: 16, h: 8, edge: 'none');
  final dk = b.mat('brass', shade(brass, 0.7), w: 8, h: 8, edge: 'none');
  final bl = b.mat('brass', bullet, w: 16, h: 8, edge: 'none');
  final tp = b.mat(
    tip == bullet ? 'brass' : 'print',
    tip,
    w: 8,
    h: 8,
    edge: 'none',
  );
  final rg = ring == null ? cs : b.mat('print', ring, w: 8, h: 8, edge: 'none');
  return [cs, dk, dk, cs, cs, rg, bl, bl, tp];
}

void _bulletBox(PlainBuild b) {
  const w = 0.07, d = 0.05, h = 0.036, out = 0.03;
  final c = b.c;
  const x0 = -(w + out) / 2;
  final top = b.art('board', c[0], 56, 40, (a) {
    a.rect(0, 0, 56, 9, c[1]);
    a.rect(0, 31, 56, 9, c[1]);
    // (Three rounds side by side, and how many.)
    for (var i = 0; i < 3; i++) {
      final x = 8 + i * 9;
      a.rect(x, 17, 5, 10, c[2]);
      a.rect(x + 1, 13, 3, 4, c[3]);
      a.px(x + 2, 12, c[3]);
    }
    a.text('20', 44, 20, c[1], pw: 2, ph: 2);
  }, wearK: 1.2);
  final long = b.art('board', c[0], 56, 24, (a) {
    a.rect(0, 0, 56, 5, c[1]);
    a.rect(0, 19, 56, 5, c[1]);
    a.print(6, 9, 30, 3, c[1], gap: 3);
    a.bars(40, 8, 12, 8, _ink);
  }, wearK: 1.2);
  final end = b.art('board', c[0], 32, 24, (a) {
    a.rect(0, 0, 32, 5, c[1]);
    a.rect(0, 19, 32, 5, c[1]);
  });
  pbox(
    b.s,
    v3(x0, 0, -d / 2),
    v3(x0 + w, h, d / 2),
    long,
    top: top,
    bottom: b.mat('board', shade(c[0], 0.85)),
    left: end,
    right: b.art('board', shade(c[0], 0.45), 32, 24, (a) {
      a.frame(0, 0, 32, 24, c[0]);
      a.frame(1, 1, 30, 22, c[0]);
    }, edge: 'none'),
  );
  // (The tray pulled out a little: two rows of rounds, bases up.)
  final tray = b.mat('board', mix(c[0], 0xFFFFFFFF, 0.35), w: 16, h: 16);
  pbox(
    b.s,
    v3(x0 + w, 0.002, -d / 2 + 0.002),
    v3(x0 + w + out, h - 0.008, d / 2 - 0.002),
    tray,
    top: b.mat('board', shade(c[0], 0.5), w: 16, h: 16),
  );
  final baseTop = b.art(
    'brass',
    c[2],
    8,
    8,
    (a) {
      a.disc(4, 4, 1.6, shade(c[2], 0.6));
    },
    edge: 'none',
    wearK: 0.3,
  );
  final baseSide = b.mat('brass', c[2], w: 8, h: 8, edge: 'none');
  for (var i = 0; i < 2; i++) {
    for (var j = 0; j < 4; j++) {
      turned(
        b.s,
        v3(x0 + w + 0.008 + i * 0.013, h - 0.008, -0.0165 + j * 0.011),
        const [(0.0047, 0), (0.0047, 0.0045)],
        baseSide,
        sides: 6,
        cap1: baseTop,
        end0: false,
      );
    }
  }
  b.hold = v3(x0 + w / 2, h / 2, 0);
  b.holdRadius = d / 2;
  b.game['rounds'] = 20;
}

void _shell(PlainBuild b) {
  const r = 0.0102, n = 10;
  final c = b.c;
  turned(
    b.s,
    Vector3.zero(),
    const [(0.0112, 0), (0.0112, 0.0018), (r, 0.0026), (r, 0.016)],
    b.art('brass', c[1], 32, 8, (a) {
      a.rect(0, 0, 32, 1, shade(c[1], 0.6));
    }, edge: 'none'),
    sides: n,
    cap0: b.art('brass', c[1], 16, 16, (a) {
      a.ring(8, 8, 7.5, 1, shade(c[1], 0.6));
      a.disc(8, 8, 2.6, mix(c[1], _steel, 0.6));
      a.ring(8, 8, 2.6, 1, shade(c[1], 0.5));
    }, edge: 'none'),
    end1: false,
  );
  turned(
    b.s,
    Vector3.zero(),
    const [(r, 0.016), (r, 0.058), (r - 0.0022, 0.0605)],
    b.art('plastic', c[0], 48, 32, (a) {
      a.rect(0, 12, 48, 1, shade(c[0], 0.75));
      a.print(8, 18, 20, 2, c[2], gap: 3);
      a.text('12', 38, 20, c[2]);
    }, edge: 'none'),
    sides: n,
    end0: false,
    // (The folded crimp that closes it.)
    cap1: b.art('plastic', c[0], 16, 16, (a) {
      for (var i = 0; i < 6; i++) {
        final t = i * math.pi / 3;
        a.line(
          8,
          8,
          8 + 7 * math.cos(t),
          8 + 7 * math.sin(t),
          shade(c[0], 0.55),
        );
      }
      a.disc(8, 8, 1.5, shade(c[0], 0.45));
    }, edge: 'none'),
  );
  b.hold = v3(0, 0.03, 0);
  b.holdRadius = r;
  b.points['primer'] = Vector3.zero();
  b.game['rounds'] = 1;
}

void _cartridge(PlainBuild b) {
  const r = 0.006, len = 0.071;
  final c = b.c;
  final prof = _roundProfile(r, len);
  turned(
    b.s,
    Vector3.zero(),
    prof,
    b.mat('brass', c[0]),
    sides: 8,
    bands: _roundBands(b, c[0], c[1], c[2], c.length > 3 ? c[3] : null),
    cap0: b.art('brass', c[0], 16, 16, (a) {
      a.ring(8, 8, 7.5, 1, shade(c[0], 0.6));
      a.disc(8, 8, 2.8, mix(c[0], _steel, 0.6));
      a.ring(8, 8, 2.8, 1, shade(c[0], 0.5));
    }, edge: 'none'),
  );
  b.hold = v3(0, len * 0.3, 0);
  b.holdRadius = r;
  b.points['tip'] = v3(0, len, 0);
  b.game['rounds'] = 1;
}

void _ammoBelt(PlainBuild b) {
  const r = 0.0056, len = 0.066, pitch = 0.0155, count = 11;
  final c = b.c;
  final prof = _roundProfile(r, len);
  final bands = _roundBands(b, c[0], c[1], c[2]);
  final base = b.art('brass', c[0], 8, 8, (a) {
    a.disc(4, 4, 1.5, shade(c[0], 0.55));
  }, edge: 'none');
  final link = b.art('metal', c[3], 16, 8, (a) {
    a.rect(6, 0, 4, 8, shade(c[3], 0.6));
  });
  // (Laid in a slow bend, each round across it.)
  const bend = 0.055;
  final y = r * 1.08;
  for (var i = 0; i < count; i++) {
    final t = (i - (count - 1) / 2) * bend;
    const rad = pitch / bend;
    final at = v3(rad * math.sin(t), 0, rad * (1 - math.cos(t)) - 0.02);
    final place = xf(at: at, ry: -t);
    placed(b.s, place, () {
      turned(
        b.s,
        v3(0, y, len / 2),
        prof,
        bands.first,
        axis: v3(0, 0, -1),
        sides: 6,
        bands: bands,
        cap0: base,
      );
      // (Its link: a clip over the case, a little off it.)
      pbox(
        b.s,
        v3(-pitch * 0.42, y + r + 0.0008, len / 2 - len * 0.5),
        v3(pitch * 0.42, y + r + 0.0022, len / 2 - len * 0.22),
        link,
      );
    });
  }
  b.game['rounds'] = count;
  b.holdRadius = 0.01;
}

void _rocket(PlainBuild b) {
  const n = 10;
  final c = b.c;
  const foot = 0.03;
  final warhead = b.art('paint', c[0], 48, 48, (a) {
    a.rect(0, 30, 48, 5, c[1]);
    a.print(6, 40, 30, 2, c[2], gap: 3);
    a.rect(6, 0, 3, 48, 0xFFFFFFFF, a: 0.2);
  }, edge: 'none');
  final body = b.art('paint', c[3], 48, 48, (a) {
    // (Warning stripes round it, small print, a seam.)
    a.rect(0, 4, 48, 6, c[1]);
    a.stripes(0, 4, 48, 6, _ink, period: 6, on: 3);
    a.print(6, 18, 28, 3, c[2], gap: 3);
    a.rect(0, 36, 48, 1, shade(c[3], 0.6));
    a.rect(6, 0, 3, 48, 0xFFFFFFFF, a: 0.2);
  }, edge: 'none');
  final steel = b.mat('metal', 0xFF6E6E78, w: 16, h: 8, edge: 'none');
  // (The motor's nozzle, the tube, the warhead and its fuse tip.)
  turned(
    b.s,
    v3(0, foot, 0),
    const [(0.02, 0), (0.014, 0.03), (0.021, 0.034)],
    steel,
    sides: n,
    cap0: b.mat('flat', 0xFF1A1A1E, w: 8, h: 8, edge: 'none'),
    end1: false,
  );
  turned(
    b.s,
    v3(0, foot, 0),
    const [(0.021, 0.034), (0.021, 0.25), (0.03, 0.262)],
    body,
    sides: n,
    end0: false,
    end1: false,
  );
  turned(
    b.s,
    v3(0, foot, 0),
    const [
      (0.03, 0.262),
      (0.043, 0.3),
      (0.045, 0.34),
      (0.04, 0.39),
      (0.026, 0.44),
      (0.012, 0.472),
    ],
    warhead,
    sides: n,
    end0: false,
    end1: false,
  );
  turned(
    b.s,
    v3(0, foot, 0),
    const [(0.012, 0.472), (0.011, 0.49), (0.004, 0.5)],
    steel,
    sides: n,
    end0: false,
  );
  // (Four fins, a little off the tube; it stands on them.)
  final fin = b.art('paint', c[1], 24, 32, (a) {
    a.rect(0, 0, 2, 32, shade(c[1], 0.6));
  });
  for (var i = 0; i < 4; i++) {
    placed(b.s, xf(ry: math.pi / 4 + i * math.pi / 2), () {
      extrude(
        b.s,
        const [
          (0.0222, 0.035),
          (0.07, 0),
          (0.074, 0),
          (0.074, 0.05),
          (0.0222, 0.14),
        ],
        const [(-0.0016, 1), (0.0016, 1)],
        frameFwd(),
        side: b.mat('paint', shade(c[1], 0.8), w: 8, h: 8, edge: 'none'),
        cap0: fin,
        cap1: fin,
      );
    });
  }
  b.hold = v3(0, 0.2, 0);
  b.holdRadius = 0.021;
  b.points['tip'] = v3(0, foot + 0.5, 0);
  b.points['nozzle'] = v3(0, foot, 0);
  b.game['explosive'] = true;
  b.game['rounds'] = 1;
}
