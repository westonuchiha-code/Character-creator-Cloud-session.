/// What monsters leave behind (plain items): a fang, a claw, a bone, a
/// rolled pelt, a piece of bat wing, slime in a jar and as a blob, a
/// spool of spider silk, a venom sac, a crab's shell plate, a stinger, a
/// spore pouch, a feather, a scale and a machine's eye. Each is shaped by
/// the one thing that tells it apart, made a little big so it reads at
/// icon size. Real sizes otherwise; parts stand on each other or a
/// little apart, never into each other (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart' show Tex;
import 'paint.dart';
import 'plain_build.dart';
import 'plain_shapes.dart';

const _white = 0xFFF4EFE2, _steel = 0xFFB9BEC6, _dark = 0xFF26262B;

final Map<String, PlainBuilder> dropBuilders = {
  'fang': _fang,
  'claw': _claw,
  'bone': _bone,
  'pelt': _pelt,
  'batWing': _batWing,
  'slimeJar': _slimeJar,
  'slimeBlob': _slimeBlob,
  'silk': _silk,
  'venom': _venom,
  'shellPlate': _shellPlate,
  'stinger': _stinger,
  'spore': _spore,
  'feather': _feather,
  'scale': _scale,
  'eyeLens': _eyeLens,
};

/// A curve from [o] heading +X and bending toward [to] (a unit vector
/// across it): [n] steps round [arc] radians of a circle [r].
List<Vector3> _curl(Vector3 o, Vector3 to, double r, double arc, int n) => [
  for (var i = 0; i <= n; i++)
    o +
        Vector3(1, 0, 0) * (r * math.sin(arc * i / n)) +
        to * (r * (1 - math.cos(arc * i / n))),
];

/// Radii from [a] to [b] over [n] steps, thinning faster toward the tip
/// by [k].
List<double> _taper(double a, double b, int n, [double k = 1.4]) => [
  for (var i = 0; i <= n; i++) a + (b - a) * math.pow(i / n, k),
];

// c: tooth, root, tip.
void _fang(PlainBuild b) {
  const r = 0.012, n = 6;
  final c = b.c;
  final skin = b.art('plastic', c[0], 16, 48, (a) {
    // (From the root to the point.)
    a.rect(0, 0, 16, 9, c[1]);
    a.rect(0, 9, 16, 1, shade(c[1], 0.6));
    for (var x = 2; x < 16; x += 5) {
      a.line(x, 2, x + 1, 8, shade(c[1], 0.7));
    }
    a.rect(0, 38, 16, 10, c[2]);
    a.rect(5, 10, 2, 30, 0xFFFFFFFF, a: 0.35);
  }, edge: 'none');
  // (Its six sides lie a flat down: the root rests on the ground.)
  final path = _curl(v3(-0.036, r * 0.866, -0.012), v3(0, 0, 1), 0.075, 1.0, n);
  pipe(
    b.s,
    path,
    r,
    skin,
    sides: 6,
    normal: v3(0, 1, 0),
    radii: _taper(r, 0.0012, n),
  );
  b.hold = path[1];
  b.holdRadius = r;
  b.points['tip'] = path.last;
}

// c: claw, cuff, tip.
void _claw(PlainBuild b) {
  const r = 0.014, n = 7;
  final c = b.c;
  final horn = b.art('plastic', c[0], 16, 48, (a) {
    for (var y = 4; y < 40; y += 6) {
      a.rect(0, y, 16, 1, shade(c[0], 0.75), a: 0.7);
    }
    a.rect(0, 40, 16, 8, c[2]);
    a.rect(6, 2, 2, 36, 0xFFFFFFFF, a: 0.3);
  }, edge: 'none');
  // (Claw and cuff are flat alike, so one sits square on the other.)
  const flat = 0.6;
  final o = v3(-0.02, 0.0165 * flat, -0.02);
  // (Straight for its first 4 mm, so its root is square to the cuff.)
  final path = [
    o + v3(0.0002, 0, 0),
    ..._curl(o + v3(0.004, 0, 0), v3(0, 0, 1), 0.036, 2.0, n),
  ];
  pipe(
    b.s,
    path,
    r,
    horn,
    sides: 6,
    normal: v3(0, 1, 0),
    flat: flat,
    radii: [r, ..._taper(r, 0.001, n, 1.2)],
  );
  // (The tuft of skin and fur it was pulled from.)
  turned(
    b.s,
    o,
    const [(0.0158, 0), (0.0165, 0.01), (0.011, 0.016)],
    b.art('leather', c[1], 32, 16, (a) {
      for (var x = 0; x < 32; x += 2) {
        a.line(x, 0, x + 1, 9 + (x * 7) % 6, shade(c[1], 0.65));
      }
    }, edge: 'none'),
    axis: v3(-1, 0, 0),
    sides: 8,
    sz: flat,
    cap0: b.mat('leather', shade(c[1], 0.7), w: 8, h: 8, edge: 'none'),
  );
  b.hold = o;
  b.holdRadius = r * flat;
  b.points['tip'] = path.last;
}

// c: bone, shade, marrow.
void _bone(PlainBuild b) {
  final c = b.c;
  final skin = b.art('plastic', c[0], 16, 48, (a) {
    // (A groove between the two knuckles of each end.)
    a.rect(7, 0, 2, 9, c[1]);
    a.rect(7, 39, 2, 9, c[1]);
    a.rect(0, 9, 16, 1, c[1], a: 0.5);
    a.rect(0, 38, 16, 1, c[1], a: 0.5);
    a.rect(3, 12, 2, 24, 0xFFFFFFFF, a: 0.35);
  }, edge: 'none');
  final end = b.art('plastic', c[0], 16, 16, (a) {
    a.rect(7, 0, 2, 16, c[1]);
    a.disc(4, 8, 2, c[2], a: 0.5);
    a.disc(12, 8, 2, c[2], a: 0.5);
  }, edge: 'none');
  turned(
    b.s,
    v3(-0.055, 0.0125, 0),
    const [
      (0.006, 0),
      (0.0115, 0.004),
      (0.0125, 0.012),
      (0.0085, 0.021),
      (0.0058, 0.032),
      (0.0058, 0.078),
      (0.0085, 0.089),
      (0.0125, 0.098),
      (0.0115, 0.106),
      (0.006, 0.11),
    ],
    skin,
    axis: v3(1, 0, 0),
    sides: 6,
    sx: 1.55,
    cap0: end,
    cap1: end,
  );
  b.hold = v3(0, 0.0125, 0);
  b.holdRadius = 0.006;
}

// c: fur, marking, skin, cord.
void _pelt(PlainBuild b) {
  // (It lies on its own loose edge, on its two cords.)
  const r = 0.03, hx = 0.06, flap = 0.0044, cy = flap + r + 0.0016;
  final c = b.c;
  void fur(PlainArt a) {
    // (Markings, and the lie of the hair.)
    for (var i = 0; i < 9; i++) {
      final x = (i * 23 + 5) % a.w, y = (i * 13 + 3) % a.h;
      a.disc(x, y, 2.5 + i % 3, c[1], a: 0.85);
    }
    for (var x = 0; x < a.w; x += 3) {
      a.line(x, 0, x + 2, a.h, shade(c[0], 0.75), a: 0.35);
    }
  }

  final coat = b.art('leather', c[0], 64, 32, fur, edge: 'none');
  final end = b.art('leather', c[2], 32, 32, (a) {
    // (Rolled: the fur's edge winds in to the middle.)
    for (var i = 0; i < 60; i++) {
      final t = i * 0.32, q = 15.0 - i * 0.24;
      a.px(
        (16 + q * math.cos(t)).round(),
        (16 + q * math.sin(t)).round(),
        c[0],
      );
    }
    a.ring(16, 16, 15, 2, c[0]);
  }, edge: 'none');
  turned(
    b.s,
    v3(-hx, cy, 0),
    const [
      (r - 0.003, 0),
      (r, 0.004),
      (r, 2 * hx - 0.004),
      (r - 0.003, 2 * hx),
    ],
    coat,
    axis: v3(1, 0, 0),
    sides: 10,
    cap0: end,
    cap1: end,
  );
  // (Two cords round it.)
  final cord = b.art('canvas', c[3], 16, 8, (a) {
    a.stripes(0, 0, 16, 8, shade(c[3], 0.6), period: 3, on: 1);
  }, edge: 'none');
  for (final x in [-0.034, 0.028]) {
    turned(
      b.s,
      v3(x, cy, 0),
      const [(r + 0.0016, 0), (r + 0.0016, 0.006)],
      cord,
      axis: v3(1, 0, 0),
      sides: 10,
      end0: false,
      end1: false,
    );
  }
  // (Its loose edge, out from under the roll to the front.)
  pbox(
    b.s,
    v3(-hx + 0.004, 0, -0.014),
    v3(hx - 0.004, flap, 0.058),
    b.mat('leather', shade(c[2], 0.85), w: 16, h: 8, edge: 'none'),
    top: b.art('leather', c[0], 64, 24, fur),
  );
  b.hold = v3(0, cy, 0);
  b.holdRadius = r;
}

// c: membrane, bone, vein.
void _batWing(PlainBuild b) {
  final c = b.c;
  // (From the wrist the finger bones fan out to the points of its edge.)
  const wrist = (-0.022, 0.034);
  const tips = <P2>[
    (0.075, 0.03),
    (0.042, -0.032),
    (-0.004, -0.04),
    (-0.05, -0.034),
  ];
  const x0 = -0.072, x1 = 0.075, y0 = -0.04, y1 = 0.04;
  final skin = b.art('leather', c[0], 72, 40, (a) {
    (double, double) at(P2 p) =>
        ((p.$1 - x0) / (x1 - x0) * 72, (y1 - p.$2) / (y1 - y0) * 40);
    final (wx, wy) = at(wrist);
    for (final t in tips) {
      final (tx, ty) = at(t);
      a.line(wx, wy + 1, tx, ty + 1, c[2], a: 0.5);
      a.line(wx, wy, tx, ty, c[1]);
      a.line(wx + 1, wy, tx, ty, c[1]);
    }
    final (sx, sy) = at((x0, 0.008));
    a.line(sx, sy, wx, wy, c[1]);
    a.line(sx, sy + 1, wx, wy + 1, c[1]);
    a.line(sx, sy + 2, wx, wy + 2, c[1]);
    a.disc(wx, wy, 2.2, c[1]);
    for (var i = 0; i < 6; i++) {
      a.line(14 + i * 9, 14, 18 + i * 9, 30, c[2], a: 0.35);
    }
  });
  extrude(
    b.s,
    const [
      (-0.072, 0.014),
      (-0.022, 0.04),
      (0.03, 0.04),
      (0.075, 0.03),
      (0.05, 0.004),
      (0.042, -0.032),
      (0.014, -0.012),
      (-0.004, -0.04),
      (-0.028, -0.014),
      (-0.05, -0.034),
      (-0.068, -0.008),
    ],
    const [(0, 1), (0.003, 1)],
    frameUp(),
    side: b.mat('leather', shade(c[0], 0.7), w: 16, h: 8, edge: 'none'),
    cap0: skin,
    cap1: skin,
  );
  // (The arm bone stands proud along its leading edge, to the wrist and
  // on down the first finger.)
  pipe(
    b.s,
    [
      v3(-0.066, 0.0062, -0.012),
      v3(-0.022, 0.0062, -0.034),
      v3(0.03, 0.0056, -0.034),
    ],
    0.003,
    b.mat('leather', c[1], w: 8, h: 16, edge: 'none'),
    sides: 5,
    radii: const [0.003, 0.0028, 0.0018],
  );
  b.hold = v3(-0.06, 0.0015, 0);
  b.holdRadius = 0.01;
}

// c: slime, lid, label.
void _slimeJar(PlainBuild b) {
  const n = 10;
  final c = b.c;
  b.shellLook = Clear.glass;
  b.clarity = 'translucent';
  turned(
    b.shell,
    Vector3.zero(),
    const [
      (0.027, 0),
      (0.031, 0.004),
      (0.031, 0.05),
      (0.025, 0.058),
      (0.025, 0.0635),
    ],
    b.art('glass', 0xFFE4F2F8, 16, 16, (a) {
      a.rect(3, 0, 2, 16, 0xFFFFFFFF, a: 0.5);
      a.rect(11, 3, 1, 9, 0xFFFFFFFF, a: 0.3);
    }, edge: 'none'),
    sides: n,
  );
  // (The slime, heaped to one side, climbing the glass.)
  final goo = b.art(
    'flat',
    c[0],
    32,
    16,
    (a) {
      a.rect(0, 0, 32, 3, mix(c[0], 0xFFFFFFFF, 0.5));
      a.rect(0, 11, 32, 5, shade(c[0], 0.72));
      for (var i = 0; i < 5; i++) {
        a.disc(3 + i * 7, 7 + i % 2 * 2, 1.5, mix(c[0], 0xFFFFFFFF, 0.6));
      }
    },
    edge: 'none',
    wearK: 0,
  );
  turned(
    b.liquid,
    v3(0, 0.003, 0),
    const [(0.0275, 0), (0.0275, 0.026), (0.02, 0.036), (0.008, 0.04)],
    goo,
    sides: 8,
    cap1: b.mat('flat', mix(c[0], 0xFFFFFFFF, 0.45), w: 8, h: 8, edge: 'none'),
  );
  turned(
    b.s,
    Vector3.zero(),
    const [(0.0275, 0.064), (0.0275, 0.074), (0.025, 0.0755)],
    b.art('paint', c[1], 32, 8, (a) {
      a.stripes(0, 2, 32, 6, shade(c[1], 0.65), period: 4, on: 1, slant: 0);
    }, edge: 'none'),
    sides: n,
    cap1: b.art('paint', c[1], 16, 16, (a) {
      a.ring(8, 8, 5, 1, shade(c[1], 0.6));
    }),
  );
  // (A stuck-on label with a drop and a warning stripe.)
  turned(
    b.s,
    Vector3.zero(),
    const [(0.0325, 0.012), (0.0325, 0.034)],
    b.art('paper', c[2], 32, 24, (a) {
      a.stripes(0, 0, 32, 4, _dark, period: 6, on: 3);
      a.disc(16, 15, 4.5, c[0]);
      a.line(16, 6, 12, 13, c[0]);
      a.line(16, 6, 20, 13, c[0]);
      a.rect(14, 9, 5, 5, c[0]);
    }, wearK: 1.2),
    sides: n,
    end0: false,
    end1: false,
    kFrom: 3,
    kTo: 7,
  );
  b.hold = v3(0, 0.03, 0);
  b.holdRadius = 0.031;
  b.game['holds'] = 'slime';
}

// c: slime, core, shine.
void _slimeBlob(PlainBuild b) {
  final c = b.c;
  b.shellLook = PlainBuild.tinted;
  final skin = b.art(
    'glass',
    c[0],
    32,
    32,
    (a) {
      // (A wet shine near the top, a darker foot.)
      a.rect(0, 24, 32, 8, shade(c[0], 0.75), a: 0.7);
      a.disc(9, 9, 3.5, c[2], a: 0.8);
      a.disc(14, 6, 1.5, c[2], a: 0.8);
    },
    edge: 'none',
    wearK: 0.3,
  );
  turned(
    b.shell,
    Vector3.zero(),
    const [
      (0.036, 0),
      (0.04, 0.006),
      (0.038, 0.02),
      (0.03, 0.033),
      (0.016, 0.042),
      (0, 0.045),
    ],
    skin,
    sides: 9,
    sx: 1.12,
  );
  // (Inside: its core and two bubbles.)
  orb(
    b.inside,
    v3(0.005, 0.016, 0.004),
    0.011,
    b.art(
      'flat',
      c[1],
      16,
      16,
      (a) {
        a.disc(5, 5, 2.5, mix(c[1], 0xFFFFFFFF, 0.6));
      },
      edge: 'none',
      wearK: 0,
    ),
    sides: 7,
    bands: 4,
  );
  final bubble = b.mat(
    'flat',
    mix(c[0], 0xFFFFFFFF, 0.7),
    w: 8,
    h: 8,
    edge: 'none',
  );
  orb(b.inside, v3(-0.016, 0.022, -0.006), 0.0045, bubble, sides: 5, bands: 3);
  orb(b.inside, v3(-0.006, 0.03, 0.01), 0.003, bubble, sides: 5, bands: 3);
  b.hold = v3(0, 0.02, 0);
  b.holdRadius = 0.035;
  b.points['core'] = v3(0.005, 0.016, 0.004);
}

// c: silk, spool, shine.
void _silk(PlainBuild b) {
  const n = 10;
  final c = b.c;
  final wood = b.mat('board', c[1], w: 16, h: 8, edge: 'none');
  final rim = b.art('board', c[1], 24, 24, (a) {
    a.ring(12, 12, 10, 1, shade(c[1], 0.65));
    a.disc(12, 12, 3.5, shade(c[1], 0.4));
  }, edge: 'none');
  turned(
    b.s,
    Vector3.zero(),
    const [(0.024, 0), (0.024, 0.005)],
    wood,
    sides: n,
    cap0: rim,
    cap1: wood,
  );
  turned(
    b.s,
    Vector3.zero(),
    const [(0.017, 0.005), (0.0205, 0.016), (0.0205, 0.03), (0.017, 0.041)],
    b.art('nylon', c[0], 32, 32, (a) {
      // (Wound criss-cross, with a sheen.)
      a.stripes(0, 0, 32, 32, c[2], period: 4, on: 1, slant: 0.5, a: 0.6);
      a.stripes(
        0,
        0,
        32,
        32,
        shade(c[0], 0.75),
        period: 4,
        on: 1,
        slant: -0.5,
        a: 0.6,
      );
      a.rect(6, 0, 3, 32, 0xFFFFFFFF, a: 0.35);
    }, edge: 'none'),
    sides: n,
    end0: false,
    end1: false,
  );
  turned(
    b.s,
    Vector3.zero(),
    const [(0.024, 0.041), (0.024, 0.046)],
    wood,
    sides: n,
    cap0: wood,
    cap1: rim,
  );
  // (A loose end let down to the ground.)
  pipe(
    b.s,
    [
      v3(0.0215, 0.02, 0.004),
      v3(0.028, 0.01, 0.008),
      v3(0.034, 0.0016, 0.016),
      v3(0.03, 0.0016, 0.034),
      v3(0.016, 0.0016, 0.042),
    ],
    0.0014,
    b.mat('nylon', c[0], w: 8, h: 16, edge: 'none'),
    sides: 4,
  );
  b.hold = v3(0, 0.023, 0);
  b.holdRadius = 0.0205;
  b.game['metres'] = 30;
}

// c: sac, vein, duct.
void _venom(PlainBuild b) {
  final c = b.c;
  final skin = b.art(
    'rubber',
    c[0],
    32,
    48,
    (a) {
      // (From the duct down to its round end: veins, a wet shine.)
      a.rect(0, 0, 32, 8, c[2]);
      a.rect(0, 8, 32, 1, shade(c[2], 0.6));
      for (var i = 0; i < 6; i++) {
        final x = 2 + i * 5;
        a.line(x, 10, x + 3, 28, c[1], a: 0.8);
        a.line(x + 3, 28, x + 1, 44, c[1], a: 0.6);
        if (i.isEven) a.line(x + 2, 22, x + 6, 30, c[1], a: 0.6);
      }
      a.disc(12, 30, 3.5, 0xFFFFFFFF, a: 0.5);
      a.disc(15, 25, 1.5, 0xFFFFFFFF, a: 0.5);
    },
    edge: 'none',
    wearK: 0.4,
  );
  turned(
    b.s,
    v3(-0.03, 0.02, 0),
    const [
      (0.004, 0),
      (0.014, 0.004),
      (0.02, 0.016),
      (0.018, 0.03),
      (0.0095, 0.042),
      (0.0048, 0.05),
      (0.0056, 0.06),
    ],
    skin,
    axis: v3(1, 0, 0),
    sides: 8,
    cap1: b.art('rubber', c[2], 8, 8, (a) {
      a.disc(4, 4, 2, c[0]);
    }, edge: 'none'),
  );
  b.hold = v3(-0.012, 0.02, 0);
  b.holdRadius = 0.02;
  b.points['duct'] = v3(0.03, 0.02, 0);
  b.game['holds'] = 'venom';
}

// c: shell, bumps, rim, underside.
void _shellPlate(PlainBuild b) {
  final c = b.c;
  // (A plate of a crab's back, torn off along its near edge: ribs fan out
  // from there to a scalloped rim, each ending in a blunt point.)
  const ribs = 5, cols = ribs * 4, rows = 4;
  const jag = [
    0,
    7,
    3,
    9,
    2,
    5,
    11,
    4,
    8,
    1,
    6,
    10,
    3,
    9,
    5,
    0,
    8,
    4,
    10,
    2,
    6,
  ];
  Vector3 raw(int i, int j, {bool under = false}) {
    final s = i / cols * 2 - 1, t = j / rows;
    // (0 in the dip between two ribs, 1 on a rib; the rim runs out to a
    // tooth at each.)
    final crest = const [0.0, 0.7, 1.0, 0.7][i % 4];
    final tooth = const [0.0, 0.45, 1.0, 0.45][i % 4];
    final a = s * 1.62, r = 0.05 + 0.013 * tooth;
    final rimX = r * math.sin(a) * 1.18, rimZ = -r * math.cos(a) * 1.45;
    final x = s * 0.047, z = 0.036 - 0.00105 * jag[i] - 0.004 * s * s;
    // (Domed: highest near the break, down to the rim, and to its sides.)
    final u = math.sqrt(math.max(0, 1 - t * t * 0.96));
    final y = 0.005 + 0.03 * u * (1 - 0.55 * s * s) + 0.0042 * crest;
    final thick = 0.0105 - 0.0045 * t;
    return v3(
      x + (rimX - x) * t,
      under ? y - thick : y,
      z + (rimZ + 0.02 - z) * t,
    );
  }

  // (Laid down on its lowest points, over its own middle.)
  var low = double.infinity, near = -low, far = low;
  for (var i = 0; i <= cols; i++) {
    for (var j = 0; j <= rows; j++) {
      final p = raw(i, j, under: true);
      low = math.min(low, p.y);
      near = math.max(near, p.z);
      far = math.min(far, p.z);
    }
  }
  final rest = v3(0, low, (near + far) / 2);
  Vector3 at(int i, int j, {bool under = false}) =>
      raw(i, j, under: under) - rest;

  final top = b.art('plastic', c[0], 80, 48, (a) {
    // (Across the fan, and from the rim, at the top, to the break.)
    for (final (y, k) in [(14, 0.86), (24, 0.74), (35, 0.62)]) {
      // (Older shell, nearer the break, is darker.)
      a.rect(0, y, 80, 48 - y, shade(c[0], k + 0.1));
      a.rect(0, y, 80, 2, c[2]);
      a.rect(0, y + 2, 80, 1, mix(c[0], 0xFFFFFFFF, 0.3));
    }
    for (var i = 0; i < ribs; i++) {
      final x = i * 16;
      a.rect(x, 0, 1, 48, c[2]);
      a.rect(x + 15, 0, 1, 48, c[2]);
      a.disc(x + 8, 10, 2.6, c[1]);
      a.disc(x + 8, 20, 2.2, c[1]);
      a.disc(x + 8, 31, 1.8, c[1]);
    }
    a.rect(0, 0, 80, 6, c[1]);
    a.rect(0, 6, 80, 1, c[2]);
  }, edge: 'none');
  final below = b.art('plastic', c[3], 40, 32, (a) {
    for (var x = 0; x < 40; x += 8) {
      a.rect(x, 0, 1, 32, shade(c[3], 0.75));
    }
    for (final y in [8, 17, 25]) {
      a.rect(0, y, 40, 1, shade(c[3], 0.8));
    }
  }, edge: 'none');
  // (The break shows its layers.)
  final broken = b.art('board', c[3], 48, 12, (a) {
    a.rect(0, 0, 48, 2, c[2]);
    a.rect(0, 5, 48, 1, shade(c[3], 0.65));
    a.rect(0, 9, 48, 1, shade(c[3], 0.7));
    for (var x = 2; x < 48; x += 7) {
      a.rect(x, 3, 1, 7, shade(c[3], 0.6));
    }
  }, edge: 'none');
  final rim = b.mat('plastic', c[1], w: 24, h: 8, edge: 'none');
  void quad(List<Vector3> q, List<P2> uv, Tex t, Vector3 inside) {
    // (Two flat triangles: a rib's side is not one plane.)
    for (final k in [
      [0, 1, 2],
      [0, 2, 3],
    ]) {
      final p = [for (final i in k) q[i]];
      b.s.face(p, (v) {
        final (x, y) = uv[k[p.indexOf(v)]];
        return t.at(x, y);
      }, inside: inside);
    }
  }

  for (var i = 0; i < cols; i++) {
    for (var j = 0; j < rows; j++) {
      final m =
          (at(i, j) +
              at(i + 1, j + 1) +
              at(i, j, under: true) +
              at(i + 1, j + 1, under: true)) /
          4;
      final uv = [
        (i / cols, 1 - j / rows),
        ((i + 1) / cols, 1 - j / rows),
        ((i + 1) / cols, 1 - (j + 1) / rows),
        (i / cols, 1 - (j + 1) / rows),
      ];
      for (final u in [false, true]) {
        quad(
          [
            at(i, j, under: u),
            at(i + 1, j, under: u),
            at(i + 1, j + 1, under: u),
            at(i, j + 1, under: u),
          ],
          uv,
          u ? below : top,
          m,
        );
      }
    }
    for (final (j, t) in [(0, broken), (rows, rim)]) {
      quad(
        [
          at(i, j),
          at(i + 1, j),
          at(i + 1, j, under: true),
          at(i, j, under: true),
        ],
        [
          (i / cols, 0),
          ((i + 1) / cols, 0),
          ((i + 1) / cols, 1),
          (i / cols, 1),
        ],
        t,
        (at(i, j == 0 ? 1 : rows - 1) +
                at(i + 1, j == 0 ? 1 : rows - 1, under: true)) /
            2,
      );
    }
  }
  for (final i in [0, cols]) {
    for (var j = 0; j < rows; j++) {
      quad(
        [
          at(i, j),
          at(i, j + 1),
          at(i, j + 1, under: true),
          at(i, j, under: true),
        ],
        [
          (j / rows, 0),
          ((j + 1) / rows, 0),
          ((j + 1) / rows, 1),
          (j / rows, 1),
        ],
        broken,
        at(i == 0 ? 1 : cols - 1, j),
      );
    }
  }
  b.hold = v3(0, 0.02, 0);
  b.holdRadius = 0.035;
}

// c: bulb, sting, band.
void _stinger(PlainBuild b) {
  const n = 6;
  final c = b.c;
  final bulb = b.art('plastic', c[0], 32, 32, (a) {
    // (Segments, a shine.)
    for (final y in [9, 19]) {
      a.rect(0, y, 32, 2, c[2]);
    }
    a.rect(5, 0, 3, 32, 0xFFFFFFFF, a: 0.3);
  }, edge: 'none');
  const y = 0.021;
  turned(
    b.s,
    v3(-0.04, y, 0),
    const [
      (0.007, 0),
      (0.017, 0.007),
      (0.021, 0.02),
      (0.017, 0.034),
      (0.0095, 0.042),
    ],
    bulb,
    axis: v3(1, 0, 0),
    sides: 8,
    cap0: b.mat('plastic', c[2], w: 8, h: 8, edge: 'none'),
  );
  // (The sting: up and back over it.)
  final path = _curl(v3(0.0022, y, 0), v3(0, 1, 0), 0.03, 2.1, n);
  pipe(
    b.s,
    path,
    0.0095,
    b.art('plastic', c[1], 16, 32, (a) {
      a.rect(0, 0, 16, 5, c[2]);
      a.rect(6, 5, 2, 27, 0xFFFFFFFF, a: 0.35);
    }, edge: 'none'),
    sides: 6,
    normal: v3(0, 0, 1),
    radii: _taper(0.0095, 0.0008, n, 1.1),
  );
  b.hold = v3(-0.02, y, 0);
  b.holdRadius = 0.02;
  b.points['tip'] = path.last;
}

// c: cloth, spots, spores, tie.
void _spore(PlainBuild b) {
  const n = 9;
  final c = b.c;
  final cloth = b.art('canvas', c[0], 48, 32, (a) {
    for (var i = 0; i < 9; i++) {
      a.disc((i * 17 + 4) % 48, 10 + (i * 11) % 20, 2 + i % 2, c[1]);
    }
    // (Gathered at the neck.)
    for (var x = 1; x < 48; x += 4) {
      a.line(x, 0, x, 7, shade(c[0], 0.65));
    }
  }, edge: 'none');
  turned(
    b.s,
    Vector3.zero(),
    const [
      (0.014, 0),
      (0.027, 0.005),
      (0.032, 0.02),
      (0.027, 0.036),
      (0.0125, 0.047),
    ],
    cloth,
    sides: n,
    end1: false,
  );
  turned(
    b.s,
    v3(0, 0.0472, 0),
    const [(0.0115, 0), (0.0095, 0.004), (0.017, 0.013)],
    b.art('canvas', c[0], 32, 8, (a) {
      a.stripes(0, 0, 32, 8, shade(c[0], 0.65), period: 4, on: 1, slant: 0);
    }, edge: 'none'),
    sides: n,
    end0: false,
    cap1: b.art(
      'flat',
      shade(c[0], 0.4),
      24,
      24,
      (a) {
        // (Spores heaped in its mouth.)
        for (var i = 0; i < 26; i++) {
          final t = i * 2.4, q = (i * 7) % 10;
          a.disc(12 + q * math.cos(t), 12 + q * math.sin(t), 1.3, c[2]);
        }
      },
      edge: 'none',
      wearK: 0,
    ),
  );
  turned(
    b.s,
    v3(0, 0.0468, 0),
    // (Drawn in with the neck it ties.)
    const [(0.0128, 0), (0.0108, 0.0045)],
    b.mat('canvas', c[3], w: 16, h: 8, edge: 'none'),
    sides: n,
    end0: false,
    end1: false,
  );
  b.hold = v3(0, 0.022, 0);
  b.holdRadius = 0.03;
  b.game['holds'] = 'spores';
}

// c: vane, tip, shaft.
void _feather(PlainBuild b) {
  final c = b.c;
  const x0 = -0.05, x1 = 0.074;
  // (The shaft's own curve: the whole feather bends with it.)
  double bend(double x) =>
      0.0085 * math.sin((x - x0) / (x1 - x0) * 1.9) - 0.004;
  const w = 96, h = 44, y0 = -0.03, y1 = 0.032;
  final vane = b.art(
    'paper',
    c[0],
    w,
    h,
    (a) {
      // (Barbs slanting off the shaft to the tip, a downy foot, the end
      // in another colour with a ragged edge.)
      for (var x = 0; x < w; x++) {
        for (var y = 0; y < h; y++) {
          final px = x0 + (x + 0.5) / w * (x1 - x0);
          final py = y1 - (y + 0.5) / h * (y1 - y0);
          final off = (py - bend(px)).abs();
          final s = (px - off * 0.75 - x0) * 1000;
          final tip = s > 78 + 2.5 * math.sin(s * 3 + y);
          final base = tip ? c[1] : c[0];
          final bar = (s / 2.6).floor();
          a.px(x, y, shade(base, bar.isEven ? 1.0 : 0.84));
          if (bar % 7 == 3) a.px(x, y, shade(base, 0.66));
          if (s < 9) a.px(x, y, mix(base, 0xFFFFFFFF, 0.4), a: 0.8);
        }
      }
    },
    edge: 'none',
    wearK: 0.5,
  );
  // (Broad, blunt at the tip, with splits where the barbs came apart.)
  const upper = <P2>[
    (-0.046, 0.007),
    (-0.036, 0.0165),
    (-0.018, 0.022),
    (-0.0215, 0.0085),
    (-0.009, 0.0235),
    (0.014, 0.0245),
    (0.036, 0.022),
    (0.0335, 0.0105),
    (0.0445, 0.0195),
    (0.061, 0.0115),
  ];
  const lower = <P2>[
    (0.062, -0.009),
    (0.049, -0.0155),
    (0.027, -0.0195),
    (0.018, -0.0075),
    (0.0165, -0.0205),
    (-0.01, -0.0195),
    (-0.032, -0.015),
    (-0.046, -0.006),
  ];
  // (The page is laid over the outline's own box.)
  final out = <P2>[
    (x0, bend(x0)),
    for (final (x, y) in lower.reversed) (x, y + bend(x)),
    (x1, bend(x1)),
    for (final (x, y) in upper.reversed) (x, y + bend(x)),
  ];
  var lo = double.infinity, hi = -double.infinity;
  for (final (_, y) in out) {
    lo = math.min(lo, y);
    hi = math.max(hi, y);
  }
  final over = Tex(
    vane.x,
    vane.y + (y1 - hi) / (y1 - y0) * vane.h,
    vane.w,
    (hi - lo) / (y1 - y0) * vane.h,
  );
  extrude(
    b.s,
    out,
    const [(0, 1), (0.002, 1)],
    frameUp(),
    side: b.mat('paper', shade(c[0], 0.7), w: 8, h: 8, edge: 'none'),
    cap0: over,
    cap1: over,
  );
  // (The bare quill, curling on past the vane; its shaft stands proud
  // down the middle.)
  final quill = b.mat('plastic', c[2], w: 8, h: 16, edge: 'none');
  pipe(
    b.s,
    [
      v3(x0 - 0.0005, 0.0018, -bend(x0)),
      v3(x0 - 0.012, 0.0018, -bend(x0) + 0.0032),
      v3(x0 - 0.023, 0.0018, -bend(x0) + 0.0085),
      v3(x0 - 0.032, 0.0018, -bend(x0) + 0.0155),
    ],
    0.0019,
    quill,
    sides: 4,
    radii: const [0.002, 0.0021, 0.0019, 0.0007],
  );
  pipe(
    b.s,
    [
      for (var i = 0; i <= 5; i++)
        () {
          final x = x0 + 0.001 + (x1 - 0.012 - x0 - 0.001) * i / 5;
          return v3(x, 0.0036, -bend(x));
        }(),
    ],
    0.0019,
    quill,
    sides: 4,
    radii: const [0.0021, 0.002, 0.0018, 0.0016, 0.0013, 0.0009],
  );
  b.hold = v3(x0 - 0.012, 0.0018, -bend(x0) + 0.0032);
  b.holdRadius = 0.004;
  b.points['quill'] = v3(x0 - 0.032, 0.0018, -bend(x0) + 0.0155);
}

// c: scale, edge, shine.
void _scale(PlainBuild b) {
  final c = b.c;
  final face = b.art('foil', c[0], 40, 48, (a) {
    // (Growth rings round the point it grew from, a keel, a shine.)
    for (var i = 1; i < 6; i++) {
      a.ring(20, 4, i * 8, 1, c[1], a: 0.8);
    }
    a.rect(19, 4, 2, 44, shade(c[0], 0.6), a: 0.6);
    a.line(8, 40, 16, 12, c[2], a: 0.7);
    a.line(9, 40, 17, 12, c[2], a: 0.7);
    a.frame(0, 0, 40, 48, c[1]);
  }, edge: 'none');
  // (Square where it sat under the skin, round and thin at its free end.)
  extrude(
    b.s,
    const [
      (-0.014, 0.032),
      (0.014, 0.032),
      (0.027, 0.014),
      (0.027, -0.01),
      (0.017, -0.028),
      (0, -0.036),
      (-0.017, -0.028),
      (-0.027, -0.01),
      (-0.027, 0.014),
    ],
    const [(0, 0.93), (0.003, 1), (0.0058, 0.93), (0.0075, 0.8)],
    frameUp(),
    about: (0, 0.02),
    side: b.mat('foil', shade(c[0], 0.7), w: 16, h: 8, edge: 'none'),
    cap0: b.mat('foil', shade(c[0], 0.55)),
    cap1: face,
  );
  b.hold = v3(0, 0.004, -0.02);
  b.holdRadius = 0.015;
}

// c: housing, iris, glow, cable.
void _eyeLens(PlainBuild b) {
  const y = 0.028, n = 10;
  final c = b.c;
  const z0 = 0.001;
  final axis = v3(0, 0, 1);
  turned(
    b.s,
    v3(0, y, z0),
    const [(0.022, 0), (0.028, 0.005), (0.028, 0.02), (0.0245, 0.024)],
    b.art('metal', c[0], 48, 16, (a) {
      a.rect(0, 5, 48, 1, shade(c[0], 0.55));
      a.stripes(0, 9, 48, 5, shade(c[0], 0.65), period: 4, on: 1, slant: 0);
    }, edge: 'none'),
    axis: axis,
    sides: n,
    cap0: b.mat('metal', shade(c[0], 0.6), w: 16, h: 16, edge: 'none'),
    cap1: b.art('metal', c[0], 32, 32, (a) {
      a.disc(16, 16, 12.5, _dark);
      for (var i = 0; i < 4; i++) {
        final t = i * math.pi / 2 + 0.78;
        a.disc(
          16 + 14 * math.cos(t),
          16 + 14 * math.sin(t),
          1.2,
          shade(c[0], 0.45),
        );
      }
    }, edge: 'none'),
  );
  // (The iris and its glow, under a glass dome.)
  turned(
    b.inside,
    v3(0, y, z0 + 0.0242),
    const [(0.014, 0), (0.012, 0.003)],
    b.mat('flat', shade(c[1], 0.6), w: 8, h: 8, edge: 'none'),
    axis: axis,
    sides: 8,
    end0: false,
    cap1: b.art(
      'flat',
      c[1],
      24,
      24,
      (a) {
        a.ring(12, 12, 9, 2, shade(c[1], 0.6));
        for (var i = 0; i < 8; i++) {
          final t = i * math.pi / 4;
          a.line(
            12,
            12,
            12 + 9 * math.cos(t),
            12 + 9 * math.sin(t),
            shade(c[1], 0.7),
          );
        }
        a.disc(12, 12, 5, c[2]);
        a.disc(12, 12, 2.5, _dark);
        a.disc(10, 10, 1.2, _white);
      },
      edge: 'none',
      wearK: 0,
    ),
  );
  b.shellLook = Clear.glass;
  turned(
    b.shell,
    v3(0, y, z0 + 0.0244),
    const [(0.02, 0), (0.018, 0.006), (0.01, 0.0105), (0, 0.012)],
    b.art('glass', 0xFFE4F2F8, 16, 16, (a) {
      a.disc(5, 5, 2.5, 0xFFFFFFFF, a: 0.6);
    }, edge: 'none'),
    axis: axis,
    sides: 8,
    end0: false,
  );
  // (A cut cable out of its back.)
  final back = v3(0, y, z0 - 0.0004);
  pipe(
    b.s,
    [
      back,
      back + v3(0, -0.004, -0.012),
      back + v3(0.006, -0.016, -0.022),
      back + v3(0.012, -0.0225, -0.036),
    ],
    0.005,
    b.art('rubber', c[3], 16, 32, (a) {
      a.mat(0, 26, 16, 6, 'brass', 0xFFC8703A);
      a.rect(0, 25, 16, 1, _steel);
    }, edge: 'none'),
    sides: 5,
  );
  b.hold = v3(0, y, z0 + 0.012);
  b.holdRadius = 0.028;
  b.points['lens'] = v3(0, y, z0 + 0.0364);
}
