/// Scrap to collect or sell (plain items): a gear and a double gear, a
/// pipe piece, a coil of wire, a circuit board, a bent metal plate, a
/// handful of screws and bolts, an old piston and a spark plug. Real
/// sizes; parts stand on each other or a little apart, never into each
/// other (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'plain_keyitems.dart' show circuitArt;
import 'plain_shapes.dart';

const _steel = 0xFFB9BEC6, _dark = 0xFF26262B, _gold = 0xFFE2B33C;

final Map<String, PlainBuilder> scrapBuilders = {
  'gear': _gear,
  'gearPair': _gearPair,
  'pipe': _pipe,
  'wire': _wire,
  'board': _board,
  'plate': _plate,
  'bolts': _bolts,
  'piston': _piston,
  'sparkPlug': _sparkPlug,
};

/// What the colourway's metal is painted as: bare steel, brass or copper
/// (tarnishes), rusty iron, or enamel paint.
String _finish(PlainBuild b) => switch (b.way.id) {
  'brass' || 'copper' || 'race' => 'brass',
  'rusty' => 'rusty',
  'steel' || 'zinc' || 'alu' || 'black' || 'oily' || 'white' => 'metal',
  _ => 'paint',
};

/// One gear lying at height [y]: [teeth] teeth out to [tip], a bore
/// through it.
void _cog(
  PlainBuild b,
  double y,
  double root,
  double tip,
  int teeth,
  double th,
  double bore,
  int holes,
) {
  final c = b.c, kind = _finish(b);
  final shape = gearOutline(root, tip, teeth);
  final face = b.art(kind, c[0], 48, 48, (a) {
    final k = 24 / tip;
    a.ring(24, 24, root * k - 1, 2, mix(c[0], 0xFFFFFFFF, 0.22));
    a.ring(24, 24, bore * k + 3, 3, c[1]);
    a.ring(24, 24, bore * k + 1, 1, shade(c[0], 0.5));
    for (var i = 0; i < holes; i++) {
      final t = i * 2 * math.pi / holes + 0.4;
      final r = (root + bore) / 2 * k + 1;
      a.disc(
        24 + r * math.cos(t),
        24 + r * math.sin(t),
        root * k * 0.16,
        shade(c[0], 0.4),
      );
    }
  }, edge: 'none');
  extrude(
    b.s,
    shape,
    [(y, 1), (y + th, 1)],
    frameUp(),
    side: b.mat(kind, shade(c[0], 0.78), w: 16, h: 8, edge: 'none'),
    cap0: face,
    cap1: face,
    hole: [
      for (final (x, z) in shape)
        () {
          final l = math.sqrt(x * x + z * z);
          return (x / l * bore, z / l * bore);
        }(),
    ],
    holeSide: b.mat(kind, shade(c[0], 0.5), w: 8, h: 8, edge: 'none'),
  );
}

// c: metal, hub.
void _gear(PlainBuild b) {
  _cog(b, 0, 0.037, 0.045, 14, 0.012, 0.008, 5);
  b.hold = v3(0, 0.006, 0);
  b.holdRadius = 0.04;
  b.game['teeth'] = 14;
}

// c: metal, hub.
void _gearPair(PlainBuild b) {
  _cog(b, 0, 0.031, 0.038, 12, 0.011, 0.007, 4);
  _cog(b, 0.011, 0.014, 0.02, 7, 0.013, 0.007, 0);
  b.hold = v3(0, 0.012, 0);
  b.holdRadius = 0.03;
  b.game['teeth'] = [12, 7];
}

// c: pipe, flange and collar, bore.
void _pipe(PlainBuild b) {
  const r = 0.02, y = 0.031;
  final c = b.c;
  final kind = b.way.id == 'pvc' ? 'plastic' : _finish(b);
  final skin = b.art(kind, c[0], 24, 64, (a) {
    // (A weld seam along it and a ring where the bend was made.)
    a.rect(11, 0, 1, 64, shade(c[0], 0.7));
    a.rect(0, 20, 24, 1, shade(c[0], 0.7));
    a.rect(0, 44, 24, 1, shade(c[0], 0.7));
    a.rect(0, 21, 24, 1, mix(c[0], 0xFFFFFFFF, 0.25));
    a.print(2, 30, 8, 3, shade(c[0], 0.55), gap: 3);
  }, edge: 'none');
  final path = <Vector3>[
    v3(-0.085, y, -0.03),
    v3(-0.02, y, -0.03),
    for (var i = 1; i <= 4; i++)
      v3(
        -0.02 + 0.04 * math.sin(i * math.pi / 8),
        y,
        0.01 - 0.04 * math.cos(i * math.pi / 8),
      ),
    v3(0.02, y, 0.055),
  ];
  pipe(b.s, path, r, skin, sides: 8, normal: v3(0, 1, 0));
  int bolts(PlainArt a) {
    a.disc(16, 16, 9, c[2]);
    a.ring(16, 16, 9.5, 1, shade(c[1], 0.6));
    for (var i = 0; i < 6; i++) {
      final t = i * math.pi / 3 + 0.5;
      a.disc(
        16 + 12.5 * math.cos(t),
        16 + 12.5 * math.sin(t),
        1.6,
        shade(c[1], 0.45),
      );
    }
    return 0;
  }

  // (A bolted flange on one end, a threaded collar on the other.)
  turned(
    b.s,
    path.first,
    const [(0.031, 0), (0.031, 0.008)],
    b.mat(kind, shade(c[1], 0.8), w: 16, h: 8, edge: 'none'),
    axis: v3(-1, 0, 0),
    sides: 10,
    cap0: b.mat(kind, c[1], w: 16, h: 16, edge: 'none'),
    cap1: b.art(kind, c[1], 32, 32, bolts, edge: 'none'),
  );
  turned(
    b.s,
    path.last,
    const [(0.0245, 0), (0.0245, 0.018)],
    b.art(kind, c[1], 32, 16, (a) {
      a.stripes(0, 0, 32, 16, shade(c[1], 0.7), period: 6, on: 1, slant: 0);
    }, edge: 'none'),
    axis: v3(0, 0, 1),
    sides: 8,
    cap0: b.mat(kind, c[1], w: 16, h: 16, edge: 'none'),
    cap1: b.art(kind, c[1], 32, 32, (a) {
      a.disc(16, 16, 12, c[2]);
      a.ring(16, 16, 12, 1, shade(c[1], 0.6));
    }, edge: 'none'),
  );
  b.hold = v3(-0.05, y, -0.03);
  b.holdRadius = r;
  b.points['flange'] = v3(-0.093, y, -0.03);
  b.points['thread'] = v3(0.02, y, 0.073);
}

// c: wire, between the turns, bare end.
void _wire(PlainBuild b) {
  const rr = 0.04, a0 = 0.012;
  final c = b.c;
  final kind = _finish(b) == 'brass' ? 'brass' : 'rubber';
  final turns = b.art(kind, c[0], 48, 32, (a) {
    // (Its turns lie round the coil; a few have slipped.)
    for (var j = 0; j < 32; j += 3) {
      a.rect(0, j, 48, 1, c[1]);
      a.rect(0, j + 1, 48, 1, mix(c[0], 0xFFFFFFFF, 0.25), a: 0.6);
    }
    a.line(6, 4, 22, 9, c[1]);
    a.line(30, 20, 46, 26, c[1]);
  }, edge: 'none');
  turned(
    b.s,
    Vector3.zero(),
    const [
      (rr - a0, a0),
      (rr - a0 * 0.55, 0),
      (rr + a0 * 0.55, 0),
      (rr + a0, a0),
      (rr + a0 * 0.55, a0 * 2),
      (rr - a0 * 0.55, a0 * 2),
      (rr - a0, a0),
    ],
    turns,
    sides: 12,
    end0: false,
    end1: false,
  );
  // (The loose end, stripped bare at its tip.)
  pipe(
    b.s,
    [
      v3(rr + a0 + 0.0026, a0, 0),
      v3(rr + a0 + 0.012, a0 * 0.6, 0.01),
      v3(rr + a0 + 0.016, 0.0025, 0.024),
      v3(rr + a0 + 0.012, 0.0025, 0.04),
    ],
    0.0025,
    b.art(kind, c[0], 8, 32, (a) {
      a.mat(0, 26, 8, 6, 'brass', c[2]);
    }, edge: 'none'),
    sides: 5,
  );
  b.hold = v3(rr, a0, 0);
  b.holdRadius = a0;
  b.points['end'] = v3(rr + a0 + 0.012, 0.0025, 0.04);
  b.game['metres'] = 10;
}

// c: board, trace, capacitor, connector.
void _board(PlainBuild b) {
  const th = 0.0016;
  final c = b.c;
  // (A corner snapped off.)
  const shape = <P2>[
    (-0.05, -0.035),
    (0.05, -0.035),
    (0.05, 0.012),
    (0.037, 0.019),
    (0.031, 0.035),
    (-0.05, 0.035),
  ];
  final top = b.art('plastic', c[0], 80, 56, (a) {
    circuitArt(a, chips: 0, trace: c[1]);
    for (var i = 0; i < 7; i++) {
      a.rect(4 + i * 4, 50, 2, 5, _gold);
    }
    a.frame(1, 1, 78, 54, c[1], a: 0.5);
    for (final (x, y) in [(4, 4), (75, 51), (4, 51)]) {
      a.disc(x, y, 2, _steel);
      a.disc(x, y, 1, _dark);
    }
  }, edge: 'none');
  final under = b.art('plastic', shade(c[0], 0.8), 80, 56, (a) {
    circuitArt(a, chips: 0, trace: c[1], pad: _steel);
    for (var i = 0; i < 40; i++) {
      a.px(3 + (i * 37) % 74, 3 + (i * 23) % 50, _steel);
    }
  }, edge: 'none');
  extrude(
    b.s,
    shape,
    const [(0, 1), (th, 1)],
    frameUp(),
    side: b.mat('plastic', shade(c[0], 0.6), w: 16, h: 8, edge: 'none'),
    cap0: under,
    cap1: top,
  );
  // (What is left on it: two chips, two capacitors, a socket, a cell.)
  final chipSide = b.art(
    'flat',
    0xFF1B1B20,
    16,
    8,
    (a) {
      a.stripes(0, 5, 16, 3, _steel, period: 3, on: 1, slant: 0);
    },
    edge: 'none',
    wearK: 0.4,
  );
  Tex chipTop(int w, int h) => b.art(
    'flat',
    0xFF1B1B20,
    w,
    h,
    (a) {
      a.disc(3, 3, 1.2, 0xFF55565E);
      a.print(6, h ~/ 2 - 1, w - 9, 2, 0xFF8A8D93, gap: 3);
    },
    edge: 'none',
    wearK: 0.4,
  );
  pbox(
    b.s,
    v3(-0.034, th, -0.016),
    v3(-0.008, th + 0.0034, 0.004),
    chipSide,
    top: chipTop(24, 18),
  );
  pbox(
    b.s,
    v3(0.006, th, 0.004),
    v3(0.02, th + 0.003, 0.016),
    chipSide,
    top: chipTop(14, 12),
  );
  for (final (x, z, r, h) in [
    (0.03, -0.02, 0.0055, 0.013),
    (0.017, -0.022, 0.004, 0.009),
  ]) {
    turned(
      b.s,
      v3(x, th, z),
      [(r, 0), (r, h - 0.001), (r - 0.001, h)],
      b.art('print', c[2], 16, 16, (a) {
        a.rect(0, 0, 4, 16, mix(c[2], 0xFFFFFFFF, 0.6));
      }, edge: 'none'),
      sides: 7,
      cap1: b.art('foil', _steel, 8, 8, (a) {
        a.line(1, 4, 7, 4, shade(_steel, 0.6));
        a.line(4, 1, 4, 7, shade(_steel, 0.6));
      }, edge: 'none'),
      end0: false,
    );
  }
  pbox(
    b.s,
    v3(-0.044, th, 0.02),
    v3(-0.012, th + 0.007, 0.031),
    b.mat('plastic', c[3], w: 16, h: 8),
    top: b.art('plastic', c[3], 32, 12, (a) {
      a.rect(2, 3, 28, 6, _dark);
      for (var i = 0; i < 9; i++) {
        a.px(4 + i * 3, 5, _gold);
        a.px(4 + i * 3, 7, _gold);
      }
    }),
  );
  turned(
    b.s,
    v3(0.016, th, 0.024),
    const [(0.008, 0), (0.008, 0.0026)],
    b.mat('metal', shade(_steel, 0.8), w: 16, h: 8, edge: 'none'),
    sides: 9,
    cap1: b.art('metal', _steel, 16, 16, (a) {
      a.cross(8, 8, 3, 1, shade(_steel, 0.55));
    }, edge: 'none'),
    end0: false,
  );
  b.hold = v3(0, th / 2, 0.01);
  b.holdRadius = 0.03;
}

// c: plate, second colour, dark.
void _plate(PlainBuild b) {
  final c = b.c, kind = _finish(b);
  final striped = b.way.id == 'hazard';
  Tex face(int seed) => b.art(kind, c[0], 48, 48, (a) {
    if (striped) a.stripes(0, 0, 48, 48, c[1], period: 12, on: 6);
    // (Bolt holes down two edges, one torn out.)
    for (var i = 0; i < 3; i++) {
      a.disc(7 + i * 17, 5, 2.4, c[2]);
      a.ring(7 + i * 17, 5, 3.2, 1, shade(c[0], 0.6));
      if (i != seed) {
        a.disc(7 + i * 17, 43, 2.4, c[2]);
        a.ring(7 + i * 17, 43, 3.2, 1, shade(c[0], 0.6));
      }
    }
    if (!striped) a.rect(0, 22, 48, 1, shade(c[0], 0.7));
  });
  final under = b.mat(kind, shade(c[0], 0.7), w: 32, h: 32);
  final edge = b.mat(kind, shade(c[0], 0.55), w: 8, h: 8, edge: 'none');
  // (Seen from its end: a lip turned up, the flat, the bend.)
  extrude(
    b.s,
    const [
      (-0.071, 0.012),
      (-0.06, 0),
      (0.012, 0),
      (0.062, 0.04),
      (0.0601, 0.0424),
      (0.011, 0.003),
      (-0.059, 0.003),
      (-0.0685, 0.0135),
    ],
    const [(-0.045, 1), (0.045, 1)],
    frameFwd(),
    side: under,
    sides: [under, under, under, edge, face(1), face(2), under, edge],
    cap0: edge,
    cap1: edge,
  );
  b.hold = v3(-0.02, 0.0015, 0);
  b.holdRadius = 0.03;
  b.game['bent'] = true;
}

// c: metal, dark.
void _bolts(PlainBuild b) {
  final c = b.c, kind = _finish(b);
  final plain = b.mat(kind, c[0], w: 16, h: 16, edge: 'none');
  final thread = b.art(kind, c[0], 16, 48, (a) {
    // (From the tip up: the thread, the plain shank, the head.)
    for (var j = 22; j < 48; j += 2) {
      a.rect(0, j, 16, 1, c[1]);
    }
    a.rect(0, 0, 16, 1, shade(c[0], 0.6));
  }, edge: 'none');
  final head = b.art(kind, c[0], 16, 16, (a) {
    a.ring(8, 8, 5, 1, shade(c[0], 0.6));
    a.print(5, 7, 6, 1, c[1]);
  }, edge: 'none');
  void bolt(Vector3 at, double turn, double len, double r) {
    placed(b.s, xf(at: at, ry: turn), () {
      turned(
        b.s,
        v3(0, r * 2.1, 0),
        [
          (r * 1.9, 0),
          (r * 2.1, 0.001),
          (r * 2.1, r * 1.4),
          (r, r * 1.4),
          (r, len - 0.002),
          (r * 0.7, len),
        ],
        thread,
        axis: v3(1, 0, 0),
        sides: 6,
        cap0: head,
      );
    });
  }

  bolt(v3(-0.04, 0, -0.022), 0.25, 0.05, 0.004);
  bolt(v3(-0.012, 0, 0.022), -2.6, 0.034, 0.0034);
  // (A screw with a cross in its head.)
  placed(b.s, xf(at: v3(0.012, 0, -0.004), ry: -0.9), () {
    turned(
      b.s,
      v3(0, 0.0058, 0),
      const [
        (0.004, 0),
        (0.0058, 0.0018),
        (0.0058, 0.0032),
        (0.0021, 0.0032),
        (0.0021, 0.024),
        (0.0004, 0.03),
      ],
      thread,
      axis: v3(1, 0, 0),
      sides: 6,
      cap0: b.art(kind, c[0], 16, 16, (a) {
        a.cross(8, 8, 4, 1, c[1]);
      }, edge: 'none'),
    );
  });
  // (A nut, and a washer by it.)
  extrude(
    b.s,
    circle(0.0085, 6),
    const [(0, 1), (0.0062, 1)],
    frameUp(v3(0.03, 0, 0.026)),
    side: plain,
    hole: circle(0.0042, 6),
    holeSide: b.art(kind, shade(c[0], 0.6), 8, 8, (a) {
      a.stripes(0, 0, 8, 8, c[1], period: 2, on: 1, slant: 0);
    }, edge: 'none'),
  );
  extrude(
    b.s,
    circle(0.0095, 8),
    const [(0, 1), (0.0014, 1)],
    frameUp(v3(0.04, 0, -0.024)),
    side: plain,
    hole: circle(0.0046, 8),
    holeSide: b.mat(kind, shade(c[0], 0.6), w: 8, h: 8, edge: 'none'),
  );
  b.holdRadius = 0.03;
  b.game['pieces'] = 5;
}

// c: piston, rod, dark.
void _piston(PlainBuild b) {
  const r = 0.038, h = 0.052;
  final c = b.c, kind = _finish(b);
  final rodKind = kind == 'rusty' ? 'rusty' : 'metal';
  // (Crown down. Its side from the skirt's edge down to the crown: the
  // pin's hole, then three ring grooves.)
  final side = b.art(kind, c[0], 64, 32, (a) {
    for (final y in [20, 24, 28]) {
      a.rect(0, y, 64, 2, c[2]);
      a.rect(0, y + 2, 64, 1, mix(c[0], 0xFFFFFFFF, 0.3));
    }
    for (final x in [16, 48]) {
      a.disc(x, 10, 5, c[2]);
      a.ring(x, 10, 5.5, 1, shade(c[0], 0.6));
      a.disc(x, 10, 2.5, shade(c[1], 0.7));
    }
    a.rect(0, 0, 64, 1, shade(c[0], 0.6));
  }, edge: 'none');
  turned(
    b.s,
    Vector3.zero(),
    const [(r - 0.002, 0), (r, 0.002), (r, h)],
    side,
    sides: 12,
    cap0: b.art(kind, c[0], 32, 32, (a) {
      // (The crown: valve pockets, soot.)
      a.disc(16, 16, 12, shade(c[0], 0.75), a: 0.6);
      a.disc(10, 13, 4, shade(c[0], 0.6));
      a.disc(22, 13, 4, shade(c[0], 0.6));
    }, edge: 'none'),
    cap1: b.art(
      kind,
      shade(c[0], 0.8),
      32,
      32,
      (a) {
        // (Looking into the skirt.)
        a.disc(16, 16, 13, c[2]);
        a.rect(4, 13, 6, 6, shade(c[0], 0.6));
        a.rect(22, 13, 6, 6, shade(c[0], 0.6));
        a.rect(12, 12, 8, 8, shade(c[1], 0.7));
      },
      edge: 'none',
      wearK: 0.4,
    ),
  );
  // (The rod up out of it to its big end.)
  final rod = b.art(rodKind, c[1], 16, 48, (a) {
    a.rect(5, 2, 6, 44, shade(c[1], 0.7));
    a.rect(5, 2, 1, 44, shade(c[1], 0.5));
    a.print(6, 20, 4, 3, mix(c[1], 0xFFFFFFFF, 0.4), gap: 3);
  }, edge: 'none');
  final rodEdge = b.mat(rodKind, shade(c[1], 0.75), w: 8, h: 16, edge: 'none');
  const big = 0.024, cy = 0.142;
  final flat = cy - big * math.cos(math.pi / 12);
  extrude(
    b.s,
    [(-0.0078, h), (0.0078, h), (0.006, flat), (-0.006, flat)],
    const [(-0.0065, 1), (0.0065, 1)],
    frameFwd(),
    side: rodEdge,
    cap0: rod,
    cap1: rod,
  );
  final ring = b.art(rodKind, c[1], 32, 32, (a) {
    a.ring(16, 16, 15, 2, mix(c[1], 0xFFFFFFFF, 0.25));
    a.ring(16, 16, 10.5, 1, shade(c[1], 0.5));
    a.rect(0, 15, 6, 2, shade(c[1], 0.5));
    a.rect(26, 15, 6, 2, shade(c[1], 0.5));
  }, edge: 'none');
  extrude(
    b.s,
    circle(big, 12, turn: math.pi / 12),
    const [(-0.008, 1), (0.008, 1)],
    frameFwd(v3(0, cy, 0)),
    side: rodEdge,
    cap0: ring,
    cap1: ring,
    hole: circle(0.0155, 12, turn: math.pi / 12),
    holeSide: b.mat(
      rodKind,
      mix(c[1], 0xFFFFFFFF, 0.3),
      w: 8,
      h: 8,
      edge: 'none',
    ),
  );
  b.hold = v3(0, 0.085, 0);
  b.holdRadius = 0.008;
  b.points['crown'] = Vector3.zero();
  b.points['bigEnd'] = v3(0, cy, 0);
}

// c: ceramic, band, metal.
void _sparkPlug(PlainBuild b) {
  final c = b.c;
  final kind = b.way.id == 'rusty' ? 'rusty' : 'metal';
  final metal = b.mat(kind, c[2], w: 16, h: 8, edge: 'none');
  final dark = b.mat(kind, shade(c[2], 0.6), w: 8, h: 8, edge: 'none');
  final china = b.art(
    'print',
    c[0],
    16,
    32,
    (a) {
      // (Ribs, and its heat band.)
      for (final y in [4, 9, 14]) {
        a.rect(0, y, 16, 1, shade(c[0], 0.72));
        a.rect(0, y + 1, 16, 1, mix(c[0], 0xFFFFFFFF, 0.4));
      }
      a.rect(0, 22, 16, 4, c[1]);
    },
    edge: 'none',
    wearK: 0.6,
  );
  final thread = b.art(kind, c[2], 16, 16, (a) {
    for (var y = 0; y < 16; y += 2) {
      a.rect(0, y, 16, 1, shade(c[2], 0.55));
    }
  }, edge: 'none');
  final step = b.mat('print', shade(c[0], 0.85), w: 8, h: 8, edge: 'none');
  const o = 0.0105;
  turned(
    b.s,
    v3(-0.033, o, 0),
    const [
      (0.003, 0),
      (0.0036, 0.006),
      (0.0054, 0.008),
      (0.0066, 0.03),
      (o, 0.03),
      (o, 0.04),
      (0.008, 0.04),
      (0.008, 0.044),
      (0.0064, 0.044),
      (0.0064, 0.062),
      (0.002, 0.062),
      (0.002, 0.066),
    ],
    metal,
    axis: v3(1, 0, 0),
    sides: 6,
    bands: [
      metal,
      step,
      china,
      metal,
      metal,
      dark,
      metal,
      dark,
      thread,
      dark,
      dark,
    ],
    cap0: metal,
    cap1: dark,
  );
  b.hold = v3(-0.012, o, 0);
  b.holdRadius = 0.0066;
  b.points['tip'] = v3(0.033, o, 0);
  b.points['terminal'] = v3(-0.033, o, 0);
}
