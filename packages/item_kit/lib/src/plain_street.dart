/// Things carried in a coat pocket around 2000 (plain items): a chunky
/// flashlight, a bar phone, a flip phone and a spray can. The flashlight
/// and the phones also come clear, with what is inside them modelled.
/// Real sizes; parts stand on each other or a little apart, never into
/// each other (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'model.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'plain_keyitems.dart' show circuitArt;

import 'plain_shapes.dart';

const _dark = 0xFF1B1B20, _steel = 0xFFB8BCC4, _board = 0xFF1F7A4D;

final Map<String, PlainBuilder> streetBuilders = {
  'flashlight': _flashlight,
  'barPhone': _barPhone,
  'flipPhone': _flipPhone,
  'sprayCan': _sprayCan,
};

// c: body, rubber ends, switch, cells.
void _flashlight(PlainBuild b) {
  // (Lying along X, its lens to the right, on its two eight-sided ends.)
  const n = 8, big = 0.026, r = 0.0175;
  final c = b.c;
  final cy = big * math.cos(math.pi / n);
  final along = v3(1, 0, 0);
  final kind = b.clear ? 'glass' : 'plastic';
  if (b.clear) b.shellLook = PlainBuild.tinted;
  final rubber = b.art('rubber', c[1], 48, 16, (a) {
    a.stripes(0, 3, 48, 10, shade(c[1], 0.6), period: 6, on: 2, slant: 0);
  }, edge: 'none');
  final end = b.art('rubber', shade(c[1], 0.85), 24, 24, (a) {
    a.ring(12, 12, 8, 1.5, shade(c[1], 0.55));
  }, edge: 'none');
  turned(
    b.s,
    v3(-0.095, cy, 0),
    const [(0.023, 0), (big, 0.004), (big, 0.016), (0.0195, 0.0216)],
    rubber,
    axis: along,
    sides: n,
    phase: 0.5,
    cap0: end,
    cap1: end,
  );
  turned(
    b.shell,
    v3(-0.0732, cy, 0),
    const [(r, 0), (r, 0.1002)],
    b.art(kind, c[0], 48, 48, (a) {
      for (var y = 5; y < 44; y += 6) {
        a.rect(0, y, 48, 2, shade(c[0], 0.72));
        a.rect(0, y + 2, 48, 1, 0xFFFFFFFF, a: 0.18);
      }
    }, edge: 'none'),
    axis: along,
    sides: n,
    phase: 0.5,
    cap0: b.mat(kind, shade(c[0], 0.8), w: 8, h: 8, edge: 'none'),
    cap1: b.mat(kind, shade(c[0], 0.8), w: 8, h: 8, edge: 'none'),
  );
  if (b.clear) {
    // (Inside: two fat cells, the spring behind them, the bulb's holder.)
    for (final x in const [-0.0655, -0.022]) {
      turned(
        b.inside,
        v3(x, cy, 0),
        const [(0.0135, 0), (0.0135, 0.0385), (0.005, 0.039), (0.005, 0.041)],
        b.art(
          'flat',
          c[3],
          32,
          32,
          (a) {
            a.rect(0, 0, 32, 9, _dark);
            a.rect(0, 9, 32, 2, _steel);
          },
          edge: 'none',
          wearK: 0,
        ),
        axis: along,
        sides: n,
        phase: 0.5,
      );
    }
    turned(
      b.inside,
      v3(-0.072, cy, 0),
      const [(0.009, 0), (0.007, 0.0055)],
      b.art(
        'flat',
        _steel,
        16,
        8,
        (a) => a.stripes(0, 0, 16, 8, _dark, period: 3, on: 1),
        edge: 'none',
        wearK: 0,
      ),
      axis: along,
      sides: 6,
    );
    turned(
      b.inside,
      v3(0.0198, cy, 0),
      const [(0.0075, 0), (0.0125, 0.006)],
      b.mat('flat', _steel, w: 8, h: 8, edge: 'none'),
      axis: along,
      sides: n,
      phase: 0.5,
    );
  }
  turned(
    b.s,
    v3(0.0272, cy, 0),
    const [(0.0195, 0), (big, 0.018), (big, 0.05), (0.0245, 0.053)],
    rubber,
    axis: along,
    sides: n,
    phase: 0.5,
    cap0: end,
    cap1: b.mat('rubber', shade(c[1], 0.6), w: 8, h: 8, edge: 'none'),
  );
  // (The glass is a piece of its own, so a game can light it.)
  turned(
    b.parts.of('lens', Surf.solid),
    v3(0.0804, cy, 0),
    const [(0.0215, 0), (0.0195, 0.0022)],
    b.mat('flat', _steel, w: 8, h: 8, edge: 'none'),
    axis: along,
    sides: n,
    phase: 0.5,
    cap1: b.art(
      'flat',
      0xFFE9EEF0,
      32,
      32,
      (a) {
        a.ring(16, 16, 13, 2, 0xFFB9C4CC);
        a.ring(16, 16, 8, 1, 0xFFC9D4DA);
        a.disc(16, 16, 4, 0xFFFFE27A);
        a.disc(15, 15, 1.5, 0xFFFFFFFF);
        a.line(6, 14, 13, 5, 0xFFFFFFFF, a: 0.8);
      },
      edge: 'none',
      wearK: 0.4,
    ),
  );
  pbox(
    b.s,
    v3(-0.012, cy + r * math.cos(math.pi / n) + 0.0002, -0.005),
    v3(0.014, cy + r * math.cos(math.pi / n) + 0.0042, 0.005),
    b.mat('rubber', shade(c[2], 0.8), w: 8, h: 8, edge: 'none'),
    top: b.art('rubber', c[2], 24, 10, (a) {
      a.stripes(3, 2, 18, 6, shade(c[2], 0.6), period: 4, on: 1, slant: 0);
    }),
  );
  b.hold = v3(-0.03, cy, 0);
  b.holdRadius = r;
  b.points['lens'] = v3(0.0826, cy, 0);
  b.points['switch'] = v3(0.001, cy + r + 0.003, 0);
  b.game['beam'] = {
    'from': 'lens',
    'along': [1, 0, 0],
    'degrees': 35,
  };
}

/// A phone's keys on [a]: [rows] of three from ([x], [y]), each [w] by
/// [h], [gap] apart.
void _keys(PlainArt a, int x, int y, int w, int h, int gap, int color) {
  for (var j = 0; j < 4; j++) {
    for (var i = 0; i < 3; i++) {
      final kx = x + i * (w + gap), ky = y + j * (h + gap);
      a.rect(kx, ky, w, h, shade(color, 0.6));
      a.rect(kx, ky, w, h - 1, color);
      a.rect(kx + 1, ky, w - 2, 1, 0xFFFFFFFF, a: 0.5);
    }
  }
}

/// A lit grey-green screen with a signal, a battery and a line or two.
void _screen(PlainArt a, int x, int y, int w, int h, int lit) {
  a.rect(x - 2, y - 2, w + 4, h + 4, _dark);
  a.rect(x, y, w, h, lit);
  final ink = shade(lit, 0.35);
  for (var i = 0; i < 4; i++) {
    a.rect(x + 1 + i * 2, y + 5 - i, 1, i + 1, ink);
  }
  a.frame(x + w - 8, y + 2, 7, 4, ink);
  a.rect(x + w - 7, y + 3, 4, 2, ink);
  a.print(x + 3, y + 9, w - 6, math.max(1, (h - 11) ~/ 4), ink, gap: 3);
}

/// The board and battery inside a phone, lying from ([z0]) to ([z1]).
void _phoneInside(PlainBuild b, double hx, double z0, double z1, double top) {
  pbox(
    b.inside,
    v3(-hx, 0.0028, z0 + (z1 - z0) * 0.45),
    v3(hx, top - 0.0055, z1),
    b.art(
      'flat',
      0xFF2B4FA0,
      24,
      24,
      (a) {
        a.rect(0, 0, 24, 5, 0xFFF2C81E);
      },
      edge: 'none',
      wearK: 0,
    ),
  );
  pbox(
    b.inside,
    v3(-hx, top - 0.0044, z0),
    v3(hx, top - 0.0028, z1),
    b.mat('flat', shade(_board, 0.7), w: 8, h: 8, edge: 'none'),
    top: b.art(
      'flat',
      _board,
      32,
      64,
      (a) => circuitArt(a, chips: 4),
      edge: 'none',
      wearK: 0,
    ),
  );
}

// c: shell, face, keys, screen.
void _barPhone(PlainBuild b) {
  // (Lying on its back, its foot toward the front.)
  const w = 0.05, l = 0.118, top = 0.021;
  final c = b.c, kind = b.clear ? 'glass' : 'plastic';
  if (b.clear) b.shellLook = PlainBuild.tinted;
  extrude(
    b.shell,
    roundRect(w, l, 0.012, n: 2),
    const [(0, 0.88), (0.004, 1), (0.015, 1), (top, 0.9)],
    frameUp(),
    side: b.art(kind, c[0], 64, 12, (a) {
      a.rect(0, 5, 64, 1, shade(c[0], 0.55));
    }, edge: 'none'),
    cap0: b.art(kind, shade(c[0], 0.85), 32, 64, (a) {
      a.frame(5, 22, 22, 36, shade(c[0], 0.5));
      a.stripes(10, 26, 12, 5, shade(c[0], 0.5), period: 3, on: 1, slant: 0);
    }),
    cap1: b.art(kind, c[0], 48, 112, (a) {
      // (The ear's slots, the screen in its darker face, a wide key and
      // two by it, then the numbers.)
      a.rect(5, 12, 38, 42, c[1]);
      a.rect(6, 11, 36, 44, c[1]);
      for (var i = 0; i < 3; i++) {
        a.rect(18 + i * 5, 5, 3, 3, shade(c[0], 0.4));
      }
      _screen(a, 9, 16, 30, 26, c[3]);
      a.rect(17, 58, 14, 6, shade(c[2], 0.6));
      a.rect(17, 58, 14, 5, c[2]);
      a.rect(6, 59, 8, 4, 0xFF3FBF5A);
      a.rect(34, 59, 8, 4, 0xFFD8443A);
      _keys(a, 7, 69, 10, 6, 2, c[2]);
      a.rect(22, 104, 4, 2, shade(c[0], 0.4));
    }),
  );
  if (b.clear) _phoneInside(b, 0.018, -0.046, 0.046, top);
  // (The stub of its aerial.)
  turned(
    b.s,
    v3(0.0125, 0.0105, -l / 2 + 0.0004),
    const [(0.006, 0), (0.0055, 0.012), (0.0045, 0.0185), (0.003, 0.02)],
    b.art('rubber', c[1], 16, 16, (a) {
      a.rect(0, 11, 16, 2, shade(c[1], 0.6));
    }, edge: 'none'),
    axis: v3(0, 0, -1),
    sides: 7,
  );
  b.hold = v3(0, top / 2, 0.015);
  b.holdRadius = w / 2;
  b.points['ear'] = v3(0, top, -0.05);
  b.points['mouth'] = v3(0, top, 0.052);
  b.points['screen'] = v3(0, top, -0.028);
}

// c: shell, face, keys, screen.
void _flipPhone(PlainBuild b) {
  // (Open, its keys flat on the ground and its lid leaning back.)
  // (Moved [dz] forward, so the whole of it is round the middle.)
  const w = 0.048, half = 0.042, top = 0.0155, dz = 0.03;
  const tilt = 52 * math.pi / 180, thick = 0.0058, lid = 0.08;
  final c = b.c, kind = b.clear ? 'glass' : 'plastic';
  if (b.clear) b.shellLook = PlainBuild.tinted;
  final edge = b.art(kind, c[0], 64, 12, (a) {
    a.rect(0, 5, 64, 1, shade(c[0], 0.55));
  }, edge: 'none');
  extrude(
    b.shell,
    roundRect(w, half * 2, 0.009, n: 2),
    const [(0, 0.88), (0.004, 1), (0.012, 1), (top, 0.94)],
    frameUp(v3(0, 0, dz)),
    side: edge,
    cap0: b.art(kind, shade(c[0], 0.85), 32, 48, (a) {
      a.frame(5, 12, 22, 30, shade(c[0], 0.5));
    }),
    cap1: b.art(kind, c[1], 48, 80, (a) {
      a.ring(24, 14, 8, 3, c[2]);
      a.disc(24, 14, 3, c[2]);
      a.rect(5, 12, 7, 5, 0xFF3FBF5A);
      a.rect(36, 12, 7, 5, 0xFFD8443A);
      _keys(a, 6, 29, 10, 8, 3, c[2]);
      a.rect(22, 74, 4, 2, shade(c[1], 0.4));
    }),
  );
  // (The hinge's barrel, then the lid up from it.)
  final h = v3(0, 0.0082, dz - half - 0.0068);
  turned(
    b.s,
    v3(-0.021, h.y, h.z),
    const [(0.0055, 0), (0.0064, 0.001), (0.0064, 0.041), (0.0055, 0.042)],
    b.art('metal', c[1], 32, 32, (a) {
      a.rect(0, 9, 32, 1, shade(c[1], 0.5));
      a.rect(0, 22, 32, 1, shade(c[1], 0.5));
    }, edge: 'none'),
    axis: v3(1, 0, 0),
    sides: 8,
    phase: 0.5,
  );
  final up = v3(0, math.sin(tilt), -math.cos(tilt));
  final out = v3(0, math.cos(tilt), math.sin(tilt));
  final mid = h + up * (0.0068 + lid / 2);
  Vector3 at(double x, double y, double z) =>
      mid + v3(x, 0, 0) + up * y + out * z;
  extrude(
    b.shell,
    roundRect(w, lid, 0.011, n: 2),
    const [
      (-thick, 0.92),
      (-thick + 0.003, 1),
      (thick - 0.002, 1),
      (thick, 0.95),
    ],
    at,
    side: edge,
    cap0: b.art(kind, c[0], 48, 80, (a) {
      // (A little screen for the time on its back.)
      a.disc(24, 30, 15, shade(c[0], 0.7));
      a.rect(13, 23, 22, 14, _dark);
      a.rect(15, 25, 18, 10, c[3]);
      a.print(17, 28, 14, 2, shade(c[3], 0.35), gap: 3);
    }),
    cap1: b.art(kind, c[1], 48, 80, (a) {
      a.rect(17, 5, 14, 2, _dark);
      _screen(a, 8, 14, 32, 40, c[3]);
      a.rect(20, 66, 8, 2, c[2]);
    }),
  );
  if (b.clear) {
    _phoneInside(b, 0.017, dz - 0.034, dz + 0.034, top);
    extrude(
      b.inside,
      roundRect(0.034, 0.062, 0.002, n: 1),
      const [(-0.0012, 1), (0.0004, 1)],
      at,
      side: b.mat('flat', shade(_board, 0.7), w: 8, h: 8, edge: 'none'),
      cap0: b.art(
        'flat',
        _board,
        32,
        56,
        (a) => circuitArt(a, chips: 3),
        edge: 'none',
        wearK: 0,
      ),
      cap1: b.mat('flat', _board, w: 8, h: 8, edge: 'none'),
    );
  }
  b.hold = v3(0, top / 2, dz + 0.005);
  b.holdRadius = w / 2;
  b.points['ear'] = at(0, 0.034, thick);
  b.points['mouth'] = v3(0, top, dz + 0.036);
  b.points['screen'] = at(0, 0.006, thick);
  b.points['hinge'] = h;
}

// c: paint, label, label's band, can.
void _sprayCan(PlainBuild b) {
  // (Cut where the label starts and ends, so its wall sorts behind it.)
  const r = 0.0325, n = 12, y0 = 0.022, y1 = 0.108;
  final c = b.c;
  turned(
    b.s,
    Vector3.zero(),
    const [
      (0.029, 0),
      (r, 0.003),
      (r, y0),
      (r, y1),
      (r, 0.128),
      (0.026, 0.14),
      (0.0175, 0.145),
      (0.0165, 0.149),
    ],
    b.art('metal', c[0], 64, 64, (a) {
      // (Its rolled rims, bare, and the paint run down from the top.)
      a.mat(0, 0, 64, 5, 'metal', c[3]);
      a.mat(0, 60, 64, 4, 'metal', c[3]);
      for (var i = 0; i < 9; i++) {
        final x = (i * 23 + 4) % 60;
        a.rect(x, 3, 3, 5 + i * 5 % 9, c[0]);
      }
    }, edge: 'none'),
    sides: n,
    cap0: b.art('metal', c[3], 24, 24, (a) {
      a.ring(12, 12, 9, 1, shade(c[3], 0.6));
    }, edge: 'none'),
    cap1: b.art('metal', c[3], 16, 16, (a) {
      a.ring(8, 8, 5, 1, shade(c[3], 0.6));
    }, edge: 'none'),
  );
  // (Its label, a piece of its own: blank, for a game's own picture.)
  final label = b.art('paper', c[1], 100, 44, (a) {
    a.rect(0, 0, 100, 4, c[2]);
    a.rect(0, 40, 100, 4, c[2]);
  }, edge: 'none');
  turned(
    b.parts.of('label', Surf.solid),
    v3(0, y0, 0),
    const [(r + 0.0021, 0), (r + 0.0021, y1 - y0)],
    label,
    sides: n,
    end0: false,
    end1: false,
  );
  // (The nozzle, its hole to the front.)
  turned(
    b.s,
    v3(0, 0.1492, 0),
    const [(0.0045, 0), (0.0045, 0.003), (0.0085, 0.0035), (0.008, 0.0145)],
    b.art('plastic', c[0], 32, 16, (a) {
      a.rect(14, 5, 4, 4, _dark);
    }, edge: 'none'),
    sides: 8,
    phase: 0.5,
    cap1: b.art('plastic', shade(c[0], 1.1), 16, 16, (a) {
      a.ring(8, 8, 5, 1, shade(c[0], 0.7));
    }, edge: 'none'),
  );
  b.hold = v3(0, 0.07, 0);
  b.holdRadius = r + 0.0021;
  b.points['nozzle'] = v3(0, 0.159, 0.0085);
  final (u0, v0) = label.at(0, 0);
  final (u1, v1) = label.at(1, 1);
  b.game['holds'] = 'paint';
  b.game['paint'] =
      '#${(c[0] & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  b.game['label'] = 'blank';
  b.game['labelRect'] = [
    for (final t in [u0, v0, u1, v1]) (t / pageTexels * 1e4).round() / 1e4,
  ];
  b.game['labelSize'] = [
    ((r + 0.0021) * 2 * math.pi * 1e4).round() / 1e4,
    ((y1 - y0) * 1e4).round() / 1e4,
  ];
}
