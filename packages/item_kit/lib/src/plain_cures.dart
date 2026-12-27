/// Healing and cures (plain items): a pill bottle and a capsule, a
/// blister pack, a bandage roll, a first-aid kit and pouch, a syringe and
/// an auto-injector, an ointment tube and a salve tin, an antidote vial
/// and an ampoule. Real sizes; parts stand on each other or a little
/// apart, never into each other (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'plain_shapes.dart';

const _ink = 0xFF26262B, _white = 0xFFF4EFE2, _steel = 0xFFB9BEC6;

final Map<String, PlainBuilder> cureBuilders = {
  'pillBottle': _pillBottle,
  'capsule': _capsule,
  'blister': _blister,
  'bandage': _bandage,
  'aidKit': _aidKit,
  'aidPouch': _aidPouch,
  'syringe': _syringe,
  'injector': _injector,
  'ointment': _ointment,
  'salveTin': _salveTin,
  'antidote': _antidote,
  'ampoule': _ampoule,
};

/// A little capsule drawn lying at ([x], [y]), [len] long.
void _drawCapsule(PlainArt a, int x, int y, int len, int c0, int c1) {
  final half = len ~/ 2;
  a.rect(x, y, half, 3, c0);
  a.rect(x + half, y, len - half, 3, c1);
  a.px(x, y, shade(c0, 0.7));
  a.px(x, y + 2, shade(c0, 0.7));
  a.px(x + len - 1, y, shade(c1, 0.7));
  a.px(x + len - 1, y + 2, shade(c1, 0.7));
  a.rect(x + 1, y, len - 2, 1, 0xFFFFFFFF, a: 0.35);
}

// ------------------------------------------------------------ pills

void _pillBottle(PlainBuild b) {
  const r = 0.022, n = 12;
  final c = b.c;
  if (b.clear) b.shellLook = PlainBuild.tinted;
  final body = b.clear
      ? b.art('glass', c[0], 48, 32, (a) {
          a.rect(0, 0, 48, 2, shade(c[0], 0.8));
          a.rect(0, 28, 48, 4, shade(c[0], 0.82));
          a.rect(8, 3, 2, 24, 0xFFFFFFFF, a: 0.35);
        }, edge: 'none')
      : b.mat('plastic', c[0], w: 48, h: 32, edge: 'v');
  turned(
    b.shell,
    Vector3.zero(),
    const [
      (0.0205, 0),
      (r, 0.003),
      (r, 0.058),
      (0.017, 0.064),
      (0.017, 0.0675),
    ],
    body,
    sides: n,
    cap0: b.mat(b.clear ? 'glass' : 'plastic', shade(c[0], 0.85)),
  );
  if (b.clear) {
    // (The capsules inside: a heap, drawn on.)
    Tex heap(int w, int h, bool top) => b.art(
      'plastic',
      shade(c[3], 0.45),
      w,
      h,
      (a) {
        final rnd = math.Random(b.seed);
        for (var i = 0; i < (top ? 14 : 26); i++) {
          final x = rnd.nextInt(w - 4) - 1, y = rnd.nextInt(h - 2) - 1;
          final swap = rnd.nextBool();
          if (rnd.nextInt(3) == 0) {
            a.rect(x, y, 3, 5, swap ? c[3] : c[4]);
            a.rect(x, y + 2, 3, 3, swap ? c[4] : c[3]);
          } else {
            _drawCapsule(a, x, y, 6, swap ? c[3] : c[4], swap ? c[4] : c[3]);
          }
        }
      },
      edge: 'none',
      wearK: 0,
    );
    turned(
      b.inside,
      v3(0, 0.0045, 0),
      const [(0.0185, 0), (0.0188, 0.02), (0.015, 0.026), (0.008, 0.0285)],
      heap(48, 24, false),
      sides: n,
      cap1: heap(16, 16, true),
    );
  }
  // (The label: paper round the front, a little off the bottle.)
  final label = b.art('paper', _white, 64, 32, (a) {
    a.rect(0, 0, 64, 7, c[2] == _white ? c[1] : c[2]);
    a.text('RX', 10, 4, _white);
    _drawCapsule(a, 6, 13, 12, c[3] == _white ? c[1] : c[3], c[4]);
    a.print(24, 11, 34, 3, _ink, gap: 3);
    a.rect(4, 22, 56, 1, c[1] == _white ? _ink : c[1]);
    a.print(4, 25, 30, 2, _ink, gap: 3, s: 2);
    a.bars(44, 24, 16, 6, _ink);
  }, wearK: 1.2);
  turned(
    b.s,
    Vector3.zero(),
    const [(r + 0.0012, 0.012), (r + 0.0012, 0.05)],
    label,
    sides: n,
    end0: false,
    end1: false,
    kFrom: 2,
    kTo: 10,
  );
  // (The cap: ribbed, an arrow ring moulded on top.)
  final capSide = b.art('plastic', c[1], 48, 12, (a) {
    a.stripes(0, 2, 48, 9, shade(c[1], 0.72), period: 4, on: 1, slant: 0);
    a.rect(0, 0, 48, 2, mix(c[1], 0xFFFFFFFF, 0.25));
  }, edge: 'v');
  final capTop = b.art('plastic', c[1], 24, 24, (a) {
    a.ring(12, 12, 9, 1, shade(c[1], 0.7));
    a.line(7, 7, 10, 7, shade(c[1], 0.6));
    a.line(7, 7, 7, 10, shade(c[1], 0.6));
    a.line(17, 17, 14, 17, shade(c[1], 0.6));
    a.line(17, 17, 17, 14, shade(c[1], 0.6));
  });
  turned(
    b.s,
    Vector3.zero(),
    const [(0.0238, 0.068), (0.0238, 0.084), (0.0215, 0.086)],
    capSide,
    sides: n,
    cap0: b.mat('plastic', shade(c[1], 0.7)),
    cap1: capTop,
  );
  b.hold = v3(0, 0.034, 0);
  b.holdRadius = r;
  b.game['holds'] = 'capsules';
}

void _capsule(PlainBuild b) {
  const r = 0.0044, len = 0.024, n = 10;
  final c = b.c;
  final o = v3(-len / 2, r, 0);
  final ax = v3(1, 0, 0);
  List<P2> dome(double rr, double from, double to) {
    // (From the flat end at [from] to the round end at [to], or back.)
    final d = to - from, k = d.sign;
    return [
      (rr, from),
      (rr, to - k * rr),
      (rr * 0.87, to - k * rr * 0.5),
      (rr * 0.5, to - k * rr * 0.13),
      (0, to),
    ];
  }

  final left = dome(r, len / 2, 0).reversed.toList();
  Tex half(int col) =>
      b.art('plastic', col, 24, 12, (a) => a.roundLight(0.5), edge: 'none');
  turned(
    b.s,
    o,
    left,
    half(c[0]),
    axis: ax,
    sides: n,
    cap1: b.mat('plastic', c[2]),
  );
  final rr = r * 0.93;
  if (b.clear) {
    b.shellLook = PlainBuild.tinted;
    turned(
      b.shell,
      o,
      dome(rr, len / 2 + 0.0002, len),
      b.art(
        'glass',
        c[1],
        16,
        8,
        (a) => a.rect(0, 2, 16, 1, 0xFFFFFFFF, a: 0.4),
        edge: 'none',
      ),
      axis: ax,
      sides: n,
      end0: false,
    );
    final rnd = math.Random(b.seed + 3);
    final bead = b.mat('plastic', c[3], w: 8, h: 8, edge: 'none');
    final bead2 = b.mat('plastic', _white, w: 8, h: 8, edge: 'none');
    // (Beads in rows so none touch.)
    var i = 0;
    for (var x = len / 2 + 0.0022; x < len - 0.0035; x += 0.0027) {
      for (final (dy, dz) in const [
        (0.0, 0.0017),
        (0.0, -0.0017),
        (0.0018, 0.0),
        (-0.0018, 0.0),
      ]) {
        if (rnd.nextInt(5) == 0) continue;
        orb(
          b.inside,
          v3(-len / 2 + x, r + dy, dz),
          0.00105,
          (i++).isEven ? bead : bead2,
          sides: 5,
          bands: 3,
        );
      }
    }
  } else {
    turned(
      b.s,
      o,
      dome(rr, len / 2, len),
      half(c[1]),
      axis: ax,
      sides: n,
      end0: false,
    );
  }
  b.holdRadius = r;
}

void _blister(PlainBuild b) {
  const w = 0.096, d = 0.058, t = 0.0012;
  final c = b.c;
  const cols = 5, rows = 2;
  final gone = {3, 6};
  double px(int i) => -w / 2 + w * (i + 0.5) / cols;
  double pz(int j) => -d / 2 + 0.006 + (d - 0.012) * (j + 0.5) / rows;
  final top = b.art('foil', c[0], 80, 48, (a) {
    // (Pressed dimples between the pockets, a tear line, a print strip.)
    for (var i = 1; i < cols; i++) {
      a.rect(i * 16, 4, 1, 40, shade(c[0], 0.75), a: 0.6);
    }
    a.rect(0, 23, 80, 1, shade(c[0], 0.75), a: 0.6);
    for (final g in gone) {
      final gx = g % cols * 16 + 8, gy = g ~/ cols * 20 + 14;
      a.disc(gx, gy, 5.5, shade(c[0], 0.55));
      a.disc(gx + 1, gy + 1, 3.5, shade(c[0], 0.3));
    }
  });
  final back = b.art('foil', c[0], 80, 48, (a) {
    for (var j = 0; j < 4; j++) {
      a.print(4, 5 + j * 11, 72, 2, c[2], gap: 3, s: j);
    }
    for (final g in gone) {
      final gx = 80 - (g % cols * 16 + 8), gy = g ~/ cols * 20 + 14;
      a.disc(gx, gy, 5.5, shade(c[0], 0.5));
      a.line(gx - 5, gy - 2, gx + 4, gy + 3, mix(c[0], 0xFFFFFFFF, 0.5));
    }
  });
  pbox(
    b.s,
    v3(-w / 2, 0, -d / 2),
    v3(w / 2, t, d / 2),
    b.mat('foil', c[0], w: 8, h: 8, edge: 'none'),
    top: top,
    bottom: back,
  );
  b.shellLook = Clear.plastic;
  final bubble = b.art('glass', 0xFFE8F4FF, 16, 8, (a) {
    a.rect(2, 1, 5, 1, 0xFFFFFFFF, a: 0.5);
  }, edge: 'none');
  Tex pill(int col) => b.art(
    'plastic',
    col,
    16,
    8,
    (a) {
      a.rect(0, 0, 16, 2, mix(col, 0xFFFFFFFF, 0.4));
      a.rect(0, 6, 16, 2, shade(col, 0.8));
    },
    edge: 'none',
    wearK: 0,
  );
  final pillTop = [
    for (final col in [c[1], c[3]])
      b.art(
        'plastic',
        col,
        8,
        8,
        (a) {
          a.rect(1, 4, 6, 1, shade(col, 0.72));
        },
        edge: 'none',
        wearK: 0,
      ),
  ];
  final pillSide = [pill(c[1]), pill(c[3])];
  for (var j = 0; j < rows; j++) {
    for (var i = 0; i < cols; i++) {
      final k = j * cols + i;
      final at = v3(px(i), t, pz(j));
      if (gone.contains(k)) continue;
      final which = (i + j).isEven ? 0 : 1;
      turned(
        b.inside,
        at,
        const [
          (0.0052, 0),
          (0.0058, 0.0012),
          (0.0058, 0.0026),
          (0.0045, 0.0036),
        ],
        pillSide[which],
        sides: 6,
        cap1: pillTop[which],
        end0: false,
      );
      turned(
        b.shell,
        at,
        const [(0.0078, 0), (0.0078, 0.003), (0.006, 0.0052), (0, 0.0056)],
        bubble,
        sides: 6,
        end0: false,
      );
    }
  }
  b.game['tablets'] = cols * rows - gone.length;
}

// ------------------------------------------------------------ dressings

void _bandage(PlainBuild b) {
  const r = 0.024, h = 0.05, n = 12;
  final c = b.c;
  final side = b.art('gauze', c[0], 64, 32, (a) {
    if (c[1] != c[0]) {
      a.rect(0, 4, 64, 3, c[1]);
      a.rect(0, 25, 64, 3, c[1]);
    }
    // (Where the wraps' edges show.)
    for (var y = 10; y < 24; y += 6) {
      a.rect(0, y, 64, 1, shade(c[0], 0.82), a: 0.6);
    }
  }, edge: 'v');
  Tex end() => b.art('gauze', c[0], 24, 24, (a) {
    for (var q = 11.0; q > 3; q -= 2.2) {
      a.ring(12, 12, q, 1, shade(c[0], 0.74), a: 0.8);
    }
    a.disc(12, 12, 2.6, shade(c[0], 0.35));
  }, edge: 'none');
  turned(
    b.s,
    Vector3.zero(),
    const [(r, 0), (r, h)],
    side,
    sides: n,
    phase: 0.5,
    cap0: end(),
    cap1: end(),
  );
  // (The loose end: a strip standing off the roll, bent away from it.)
  final face = r * math.cos(math.pi / n);
  final tail = b.art('gauze', c[0], 16, 32, (a) {
    if (c[1] != c[0]) {
      a.rect(0, 4, 16, 3, c[1]);
      a.rect(0, 25, 16, 3, c[1]);
    }
    a.rect(15, 0, 1, 32, shade(c[0], 0.7));
  });
  extrude(
    b.s,
    [
      (-0.006, face + 0.0006),
      (0.012, face + 0.001),
      (0.02, face + 0.0045),
      (0.0196, face + 0.0054),
      (0.0117, face + 0.002),
      (-0.006, face + 0.0016),
    ],
    const [(0, 1), (h, 1)],
    (x, y, cc) => Vector3(x, cc, y),
    side: tail,
    cap0: b.mat('gauze', shade(c[0], 0.8), w: 8, h: 8),
    cap1: b.mat('gauze', shade(c[0], 0.8), w: 8, h: 8),
  );
  // (Two clips with teeth hold it.)
  final clip = b.mat('metal', c[2], w: 8, h: 8);
  for (final y in [0.016, 0.031]) {
    pbox(
      b.s,
      v3(-0.009, y, face + 0.0022),
      v3(-0.001, y + 0.003, face + 0.0034),
      clip,
    );
  }
  b.hold = v3(0, h / 2, 0);
  b.holdRadius = r;
}

void _aidKit(PlainBuild b) {
  const w = 0.26, h = 0.18, d = 0.085;
  final c = b.c;
  final o = v3(0, h / 2, 0);
  final shape = roundRect(w, h, 0.022, n: 2);
  final mat = b.clear ? 'glass' : 'plastic';
  if (b.clear) b.shellLook = PlainBuild.tinted;
  Tex face(bool front) => b.art(mat, c[0], 96, 64, (a) {
    // (A raised rim, and the cross in a round panel.)
    a.frame(3, 3, 90, 58, shade(c[0], 0.78));
    a.frame(4, 4, 88, 56, mix(c[0], 0xFFFFFFFF, 0.3));
    if (front) {
      a.disc(48, 32, 19, c[2]);
      a.ring(48, 32, 19, 1, shade(c[2], 0.75));
      a.cross(
        48,
        32,
        24,
        8,
        c[0] == c[2] ? c[1] : (b.clear ? shade(c[0], 0.6) : c[0]),
      );
      a.print(8, 52, 26, 2, shade(c[0], 0.6), gap: 3);
    } else {
      for (var i = 0; i < 4; i++) {
        a.rect(14 + i * 18, 12, 12, 40, shade(c[0], 0.86), a: 0.6);
      }
    }
  });
  final side = b.art(mat, c[0], 128, 16, (a) {
    // (Where the two halves meet, a band each side.)
    a.rect(0, 6, 128, 4, c[1]);
    a.rect(0, 8, 128, 1, shade(c[1], 0.5));
  }, edge: 'v');
  extrude(
    b.shell,
    shape,
    const [
      (-d / 2, 0.94),
      (-d / 2 + 0.008, 1),
      (d / 2 - 0.008, 1),
      (d / 2, 0.94),
    ],
    frameFwd(o),
    side: side,
    cap0: face(false),
    cap1: face(true),
  );
  if (b.clear) {
    // (What is in it: a bandage, a bottle, a box of plasters.)
    turned(
      b.inside,
      v3(-0.1, 0.034, 0),
      const [(0.022, 0), (0.022, 0.05)],
      b.mat('gauze', _white, w: 32, h: 16, edge: 'v'),
      axis: v3(1, 0, 0),
      sides: 8,
      cap0: b.mat('gauze', shade(_white, 0.8), w: 8, h: 8),
      cap1: b.mat('gauze', shade(_white, 0.8), w: 8, h: 8),
    );
    turned(
      b.inside,
      v3(-0.07, 0.075, 0),
      const [(0.02, 0), (0.02, 0.05), (0.022, 0.051), (0.022, 0.066)],
      b.art('plastic', 0xFFE8922E, 32, 24, (a) {
        a.rect(0, 0, 32, 6, _white);
        a.rect(4, 10, 24, 10, _white);
      }, edge: 'v'),
      sides: 8,
    );
    pbox(
      b.inside,
      v3(0.0, 0.012, -0.025),
      v3(0.1, 0.075, 0.025),
      b.art('board', 0xFFE8304E, 32, 24, (a) {
        a.rect(0, 9, 32, 6, _white);
        a.cross(16, 12, 8, 2, 0xFFE8304E);
      }),
    );
    pbox(
      b.inside,
      v3(0.0, 0.085, -0.02),
      v3(0.105, 0.15, 0.02),
      b.art('board', 0xFF3D7BD9, 32, 24, (a) {
        a.print(3, 5, 26, 4, _white, gap: 4);
      }),
    );
  }
  // (Handle and latches stand on the top.)
  final grip = b.mat('plastic', c[1], w: 16, h: 16, edge: 'none');
  pipe(
    b.s,
    [
      v3(-0.05, h, 0),
      v3(-0.05, h + 0.02, 0),
      v3(-0.04, h + 0.03, 0),
      v3(0.04, h + 0.03, 0),
      v3(0.05, h + 0.02, 0),
      v3(0.05, h, 0),
    ],
    0.0065,
    grip,
    sides: 6,
    normal: v3(0, 0, 1),
  );
  final latch = b.art('metal', c[3], 16, 16, (a) {
    a.rect(2, 7, 12, 2, shade(c[3], 0.55));
  });
  for (final x in [-0.09, 0.09]) {
    pbox(b.s, v3(x - 0.014, h, -0.016), v3(x + 0.014, h + 0.005, 0.016), latch);
  }
  b.hold = v3(0, h + 0.03, 0);
  b.holdRadius = 0.0065;
  b.points['handle'] = v3(0, h + 0.03, 0);
}

void _aidPouch(PlainBuild b) {
  const w = 0.16, h = 0.11, d = 0.056;
  final c = b.c;
  final o = v3(0, h / 2, 0);
  final front = b.art('nylon', c[0], 64, 48, (a) {
    // (The flap's stitched edge, a sewn patch with the cross.)
    a.rect(0, 15, 64, 1, shade(c[0], 0.6));
    for (var x = 2; x < 62; x += 3) {
      a.px(x, 17, mix(c[0], 0xFFFFFFFF, 0.5));
    }
    a.rect(22, 22, 20, 20, c[1]);
    a.frame(22, 22, 20, 20, shade(c[1], 0.65));
    a.cross(32, 32, 12, 4, c[2]);
    a.rect(29, 12, 6, 6, c[3], a: 0.9);
    a.rect(30, 13, 4, 3, shade(c[3], 0.5));
  });
  final side = b.art('nylon', c[0], 128, 16, (a) {
    // (A zip all round.)
    a.rect(0, 7, 128, 3, shade(c[0], 0.5));
    for (var x = 0; x < 128; x += 2) {
      a.px(x, 8, c[3]);
    }
    a.rect(60, 5, 4, 7, c[3]);
  }, edge: 'v');
  final back = b.art('nylon', c[0], 64, 48, (a) {
    a.rect(0, 14, 64, 1, shade(c[0], 0.7));
    a.rect(0, 34, 64, 1, shade(c[0], 0.7));
  });
  extrude(
    b.s,
    roundRect(w, h, 0.026, n: 3),
    const [
      (-d / 2, 0.8),
      (-d / 2 + 0.009, 0.97),
      (-d / 2 + 0.02, 1),
      (d / 2 - 0.02, 1),
      (d / 2 - 0.009, 0.96),
      (d / 2, 0.78),
    ],
    frameFwd(o),
    side: side,
    cap0: back,
    cap1: front,
  );
  // (Belt loops on the back, standing off it.)
  final strap = b.art('nylon', c[1], 16, 32, (a) {
    for (var y = 2; y < 30; y += 3) {
      a.px(2, y, mix(c[1], 0xFFFFFFFF, 0.5));
      a.px(13, y, mix(c[1], 0xFFFFFFFF, 0.5));
    }
  });
  for (final x in [-0.04, 0.04]) {
    pbox(
      b.s,
      v3(x - 0.011, 0.018, -d / 2 - 0.0045),
      v3(x + 0.011, h - 0.018, -d / 2 - 0.0015),
      strap,
    );
  }
  // (A grab loop on top.)
  pipe(
    b.s,
    [
      v3(-0.028, h, 0),
      v3(-0.022, h + 0.012, 0),
      v3(0, h + 0.017, 0),
      v3(0.022, h + 0.012, 0),
      v3(0.028, h, 0),
    ],
    0.006,
    b.mat('nylon', c[1], w: 16, h: 16, edge: 'none'),
    sides: 4,
    normal: v3(0, 0, 1),
    flat: 0.4,
  );
  b.hold = v3(0, h / 2, 0);
  b.holdRadius = d / 2;
}

// ------------------------------------------------------------ needles

void _syringe(PlainBuild b) {
  const r = 0.0078, y = 0.0105;
  final c = b.c;
  final ax = v3(1, 0, 0);
  const x0 = -0.022;
  b.shellLook = Clear.glass;
  b.clarity = 'cloudy';
  // (The barrel: glass, its marks printed on; open at the back.)
  final glass = b.art('glass', 0xFFE4F2F8, 48, 24, (a) {
    for (var i = 0; i < 9; i++) {
      a.rect(8 + i * 4, 8, 1, i.isEven ? 9 : 5, c[2], a: 0.8);
    }
    a.rect(0, 3, 48, 2, 0xFFFFFFFF, a: 0.5);
  }, edge: 'none');
  turned(
    b.shell,
    v3(x0, y, 0),
    const [
      (r, 0),
      (r, 0.058),
      (0.0055, 0.062),
      (0.003, 0.0635),
      (0.003, 0.068),
    ],
    glass,
    axis: ax,
    sides: 10,
    end0: false,
    along: true,
  );
  final dose = b.art('flat', c[0], 16, 8, (a) {
    a.rect(0, 0, 16, 2, mix(c[0], 0xFFFFFFFF, 0.45));
    a.rect(0, 6, 16, 2, shade(c[0], 0.75));
  }, edge: 'none');
  turned(
    b.liquid,
    v3(x0 + 0.0222, y, 0),
    const [(0.0062, 0), (0.0062, 0.035), (0.004, 0.0385)],
    dose,
    axis: ax,
    sides: 8,
  );
  // (The plunger: a rubber stopper, a ribbed rod, a thumb rest.)
  turned(
    b.s,
    v3(x0 + 0.016, y, 0),
    const [(0.0064, 0), (0.0064, 0.0058)],
    b.art('rubber', 0xFF2D2A33, 16, 8, (a) {
      a.rect(0, 3, 16, 1, 0xFF55525E);
    }, edge: 'none'),
    axis: ax,
    sides: 8,
  );
  final rod = b.mat('plastic', c[1], w: 16, h: 8);
  pbox(
    b.s,
    v3(x0 - 0.034, y - 0.0045, -0.0009),
    v3(x0 + 0.016, y + 0.0045, 0.0009),
    rod,
  );
  pbox(
    b.s,
    v3(x0 - 0.034, y - 0.0009, 0.0009),
    v3(x0 + 0.016, y + 0.0009, 0.0045),
    rod,
  );
  pbox(
    b.s,
    v3(x0 - 0.034, y - 0.0009, -0.0045),
    v3(x0 + 0.016, y + 0.0009, -0.0009),
    rod,
  );
  turned(
    b.s,
    v3(x0 - 0.0365, y, 0),
    const [(0.0098, 0), (0.0104, 0.0012), (0.0098, 0.0025)],
    b.mat('plastic', c[1], w: 16, h: 16),
    axis: ax,
    sides: 10,
  );
  // (Finger wings either side of the barrel's end.)
  for (final s in [-1.0, 1.0]) {
    final z0 = s * (r + 0.0006), z1 = s * (r + 0.0085);
    pbox(
      b.s,
      v3(x0, y - 0.0062, math.min(z0, z1)),
      v3(x0 + 0.0028, y + 0.0062, math.max(z0, z1)),
      rod,
    );
  }
  // (The hub and the needle.)
  turned(
    b.s,
    v3(x0 + 0.068, y, 0),
    const [(0.0042, 0), (0.0042, 0.004), (0.0022, 0.0105)],
    b.art('plastic', c[3], 16, 8, (a) {
      a.stripes(0, 0, 16, 4, shade(c[3], 0.7), period: 4, on: 1, slant: 0);
    }, edge: 'none'),
    axis: ax,
    sides: 8,
  );
  pipe(
    b.s,
    [v3(x0 + 0.0785, y, 0), v3(x0 + 0.105, y, 0), v3(x0 + 0.11, y - 0.0004, 0)],
    0.00075,
    b.mat('metal', _steel, w: 8, h: 8, edge: 'none'),
    sides: 4,
  );
  b.hold = v3(x0 + 0.03, y, 0);
  b.holdRadius = r;
  b.points['tip'] = v3(x0 + 0.11, y, 0);
  b.points['plunger'] = v3(x0 - 0.0365, y, 0);
}

void _injector(PlainBuild b) {
  const r = 0.011, n = 10;
  final c = b.c;
  final ax = v3(1, 0, 0);
  const x0 = -0.07;
  final o = v3(x0, r + 0.0008, 0);
  if (b.clear) {
    b.shellLook = Clear.plastic;
    turned(
      b.shell,
      o,
      const [(0.009, 0), (r, 0.004), (r, 0.105), (0.0095, 0.108)],
      b.art('glass', c[0], 48, 16, (a) {
        a.rect(0, 2, 48, 1, 0xFFFFFFFF, a: 0.5);
        a.rect(30, 0, 3, 16, shade(c[0], 0.7));
      }, edge: 'none'),
      axis: ax,
      sides: n,
    );
    // (Inside: the spring, the dose in its glass, the needle guard.)
    final core = b.art(
      'metal',
      0xFF8A8D93,
      64,
      16,
      (a) {
        a.rect(0, 0, 64, 16, 0xFF3A3840);
        for (var x = 2; x < 26; x += 3) {
          a.line(x, 2, x + 2, 13, _steel);
        }
        a.rect(28, 2, 22, 12, c[2]);
        a.rect(28, 3, 22, 2, mix(c[2], 0xFFFFFFFF, 0.5));
        a.rect(26, 2, 2, 12, 0xFF2D2A33);
        a.rect(50, 4, 12, 8, _white);
      },
      edge: 'none',
      wearK: 0,
    );
    turned(
      b.inside,
      v3(x0 + 0.006, o.y, 0),
      const [(0.0075, 0), (0.0075, 0.097)],
      core,
      axis: ax,
      sides: 8,
      along: true,
    );
  } else {
    final body = b.art('paper', _white, 80, 32, (a) {
      // (Along the pen, its needle end at the left: arrows, a window on
      // the dose, small print.)
      a.rect(0, 0, 80, 5, c[3]);
      a.rect(0, 27, 80, 5, c[3]);
      for (var i = 0; i < 3; i++) {
        a.line(4 + i * 7, 16, 9 + i * 7, 10, c[1]);
        a.line(4 + i * 7, 16, 9 + i * 7, 22, c[1]);
        a.line(5 + i * 7, 16, 10 + i * 7, 10, c[1]);
        a.line(5 + i * 7, 16, 10 + i * 7, 22, c[1]);
      }
      a.rect(28, 9, 26, 14, 0xFF2D2A33);
      a.rect(29, 10, 24, 12, c[2]);
      a.rect(29, 10, 24, 3, mix(c[2], 0xFFFFFFFF, 0.5));
      a.rect(40, 10, 2, 12, 0xFF2D2A33);
      a.print(58, 9, 18, 5, _ink, gap: 3);
    });
    // (The picture runs along the pen: one place per side would smear
    // it, so it is laid along the top.)
    turned(
      b.s,
      o,
      const [(0.009, 0), (r, 0.004), (r, 0.105), (0.0095, 0.108)],
      b.mat('plastic', c[0], w: 32, h: 16, edge: 'none'),
      axis: ax,
      sides: n,
    );
    // (Its label: a band lying a little off the top and the front.)
    turned(
      b.s,
      o,
      const [(r + 0.0011, 0.03), (r + 0.0011, 0.092)],
      body,
      axis: ax,
      sides: n,
      end0: false,
      end1: false,
      kFrom: 1,
      kTo: 7,
      along: true,
    );
  }
  // (The cap that pulls off.)
  turned(
    b.s,
    o,
    const [(0.0117, 0.1082), (0.0117, 0.134), (0.0095, 0.139)],
    b.art('plastic', c[1], 32, 16, (a) {
      a.stripes(0, 3, 32, 9, shade(c[1], 0.72), period: 4, on: 1, slant: 0);
    }, edge: 'none'),
    axis: ax,
    sides: n,
  );
  b.hold = v3(-0.01, o.y, 0);
  b.holdRadius = r;
  b.points['tip'] = v3(x0, o.y, 0);
}

// ------------------------------------------------------------ salves

void _ointment(PlainBuild b) {
  const r = 0.0125, len = 0.108;
  final c = b.c;
  const x0 = -0.04;
  final bare = c[0] == 0xFFC8CDD6;
  final skin = b.art(
    bare ? 'foil' : 'print',
    c[0],
    96,
    32,
    (a) {
      // (Seen from above: the shoulder at the left, the crimp at the right.)
      a.rect(0, 0, 6, 32, c[3]);
      a.rect(6, 0, 1, 32, shade(c[0], 0.7));
      a.rect(14, 8, 40, 16, c[2]);
      a.cross(23, 16, 10, 4, c[0]);
      a.print(32, 11, 20, 4, c[0], gap: 3);
      a.print(58, 9, 22, 5, c[2], gap: 3, s: 3);
      a.rect(14, 26, 60, 1, c[3]);
      // (The folded, crimped end.)
      a.mat(86, 0, 10, 32, 'foil', 0xFFC8CDD6);
      for (var x = 87; x < 96; x += 2) {
        a.rect(x, 0, 1, 32, 0xFF8A8D93);
      }
    },
    edge: 'none',
    wearK: 1.2,
  );
  List<Vector3> ring(double x, double ry, double rz) => [
    for (var k = 0; k < 10; k++)
      () {
        final a = 2 * math.pi * k / 10;
        return v3(x0 + x, r + ry * math.sin(a), rz * math.cos(a));
      }(),
  ];
  const half = 0.018;
  UvMap top = (p) => skin.at((p.x - x0) / len, (p.z + half) / (2 * half));
  b.s.loft([
    ring(0, r, r),
    ring(0.03, r * 0.97, r * 1.03),
    ring(0.065, r * 0.7, r * 1.2),
    ring(0.092, r * 0.3, r * 1.36),
    ring(0.099, 0.0011, r * 1.4),
    ring(len, 0.0011, r * 1.4),
  ], top);
  // (Shoulder and neck, then the cap.)
  final back = v3(-1, 0, 0);
  turned(
    b.s,
    v3(x0, r, 0),
    const [(r, 0), (0.0048, 0.006), (0.0048, 0.01)],
    b.mat(
      bare ? 'foil' : 'print',
      bare ? c[0] : c[3],
      w: 16,
      h: 8,
      edge: 'none',
    ),
    axis: back,
    sides: 10,
  );
  turned(
    b.s,
    v3(x0 - 0.01, r, 0),
    const [(0.008, 0), (0.0074, 0.014), (0.006, 0.0155)],
    b.art('plastic', c[1], 32, 16, (a) {
      a.stripes(0, 0, 32, 16, shade(c[1], 0.7), period: 4, on: 1, slant: 0);
    }, edge: 'none'),
    axis: back,
    sides: 8,
  );
  b.hold = v3(0, r, 0);
  b.holdRadius = r;
  b.points['nozzle'] = v3(x0 - 0.0255, r, 0);
}

void _salveTin(PlainBuild b) {
  const r = 0.03, n = 14;
  final c = b.c;
  turned(
    b.s,
    Vector3.zero(),
    const [(r - 0.001, 0), (r, 0.001), (r, 0.0118)],
    b.mat('paint', c[0], w: 48, h: 8, edge: 'v'),
    sides: n,
    cap0: b.mat('metal', _steel),
  );
  final lid = b.art('paint', c[0], 48, 48, (a) {
    a.ring(24, 24, 22, 2, c[1]);
    a.ring(24, 24, 18, 1, c[2]);
    // (A leaf.)
    a.picture(12, 12, 24, 24, (u, v) {
      final x = u * 2 - 1, y = v * 2 - 1;
      final q = math.pow(x.abs(), 0.6) + math.pow(y.abs(), 0.6);
      if (q < 0.95) return q < 0.5 ? c[2] : c[1];
      return null;
    });
    a.print(14, 40, 20, 1, c[2]);
  });
  turned(
    b.s,
    Vector3.zero(),
    const [(r + 0.0009, 0.012), (r + 0.0009, 0.0185), (r - 0.0016, 0.0205)],
    b.art('paint', c[0], 48, 8, (a) {
      a.rect(0, 5, 48, 1, c[2]);
    }, edge: 'v'),
    sides: n,
    cap0: b.mat('metal', _steel),
    cap1: lid,
  );
  b.hold = v3(0, 0.01, 0);
  b.holdRadius = r;
}

// ------------------------------------------------------------ vials

void _antidote(PlainBuild b) {
  const n = 10;
  final c = b.c;
  b.shellLook = Clear.glass;
  b.clarity = 'translucent';
  final glass = b.art('glass', 0xFFE4F2F8, 16, 16, (a) {
    a.rect(3, 0, 2, 16, 0xFFFFFFFF, a: 0.5);
  }, edge: 'none');
  turned(
    b.shell,
    Vector3.zero(),
    const [
      (0.0105, 0),
      (0.0115, 0.0015),
      (0.0115, 0.032),
      (0.0062, 0.039),
      (0.0062, 0.043),
      (0.0078, 0.044),
      (0.0078, 0.0462),
    ],
    glass,
    sides: n,
  );
  final dose = b.art('flat', c[0], 16, 16, (a) {
    a.rect(0, 0, 16, 3, mix(c[0], 0xFFFFFFFF, 0.45));
    a.rect(0, 11, 16, 5, shade(c[0], 0.75));
  }, edge: 'none');
  turned(
    b.liquid,
    v3(0, 0.0022, 0),
    const [(0.0096, 0), (0.0096, 0.021)],
    dose,
    sides: 8,
    cap1: b.mat('flat', mix(c[0], 0xFFFFFFFF, 0.3), w: 8, h: 8, edge: 'none'),
  );
  // (The crimped metal cap, the rubber stopper's middle showing.)
  turned(
    b.s,
    Vector3.zero(),
    const [(0.0086, 0.0464), (0.0086, 0.052), (0.0072, 0.053)],
    b.art('metal', c[1], 32, 8, (a) {
      a.stripes(0, 4, 32, 4, shade(c[1], 0.6), period: 3, on: 1, slant: 0);
    }, edge: 'none'),
    sides: n,
    cap1: b.art('metal', c[1], 16, 16, (a) {
      a.disc(8, 8, 4.5, c[3]);
      a.ring(8, 8, 4.5, 1, shade(c[1], 0.6));
    }),
  );
  final label = b.art('paper', c[2], 48, 24, (a) {
    a.rect(0, 0, 48, 5, c[0]);
    // (A drop.)
    a.disc(9, 15, 4, c[0]);
    a.line(9, 8, 6, 13, c[0]);
    a.line(9, 8, 12, 13, c[0]);
    a.rect(8, 10, 3, 4, c[0]);
    a.print(18, 9, 26, 4, _ink, gap: 3);
  }, wearK: 1.3);
  turned(
    b.s,
    Vector3.zero(),
    const [(0.0127, 0.007), (0.0127, 0.027)],
    label,
    sides: n,
    end0: false,
    end1: false,
    kFrom: 2,
    kTo: 8,
  );
  b.hold = v3(0, 0.02, 0);
  b.holdRadius = 0.0115;
}

void _ampoule(PlainBuild b) {
  final c = b.c;
  b.shellLook = Clear.glass;
  b.clarity = 'translucent';
  // (The ring that marks where it snaps is in the glass itself.)
  final body = b.art('glass', c[2], 16, 32, (a) {
    a.rect(3, 0, 2, 32, 0xFFFFFFFF, a: 0.5);
  }, edge: 'none');
  final neck = b.art('glass', c[2], 16, 8, (a) {
    a.rect(0, 2, 16, 3, c[1]);
  }, edge: 'none');
  turned(
    b.shell,
    Vector3.zero(),
    const [(0.0058, 0), (0.0068, 0.0015), (0.0068, 0.03), (0.0034, 0.0365)],
    body,
    sides: 8,
    end1: false,
  );
  turned(
    b.shell,
    Vector3.zero(),
    const [(0.0034, 0.0365), (0.003, 0.039), (0.0043, 0.042)],
    neck,
    sides: 8,
    end0: false,
    end1: false,
  );
  turned(
    b.shell,
    Vector3.zero(),
    const [(0.0043, 0.042), (0.0043, 0.048), (0.0016, 0.057), (0, 0.059)],
    body,
    sides: 8,
    end0: false,
  );
  final dose = b.art('flat', c[0], 16, 16, (a) {
    a.rect(0, 0, 16, 3, mix(c[0], 0xFFFFFFFF, 0.45));
    a.rect(0, 11, 16, 5, shade(c[0], 0.75));
  }, edge: 'none');
  turned(
    b.liquid,
    v3(0, 0.002, 0),
    const [(0.0052, 0), (0.0052, 0.022)],
    dose,
    sides: 6,
  );
  b.hold = v3(0, 0.018, 0);
  b.holdRadius = 0.0068;
  b.points['neck'] = v3(0, 0.039, 0);
}
