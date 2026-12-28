/// Car parts a junkyard machine leaves behind (plain items, scrap): a
/// headlamp, a hubcap, a coil spring, a fan belt, a carburettor and a
/// dented plate with nothing on it. Each comes rusty, cleaned and tuned.
/// (The gear, piston, spark plug, wire, battery and oil can are in
/// plain_scrap.dart and plain_supplies.dart.) Real sizes; parts stand on
/// each other or a little apart, never into each other
/// (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'paint.dart';
import 'plain_build.dart';
import 'plain_papers.dart' show bentSheet;
import 'plain_shapes.dart';

const _dark = 0xFF1E1A1E, _rust = 0xFF8A4A2C;

final Map<String, PlainBuilder> junkBuilders = {
  'headlamp': _headlamp,
  'hubcap': _hubcap,
  'coilSpring': _coilSpring,
  'fanBelt': _fanBelt,
  'carburettor': _carburettor,
  'blankPlate': _blankPlate,
};

bool _rusty(PlainBuild b) => b.way.id == 'rusty';
bool _tuned(PlainBuild b) => b.way.id == 'tuned';

/// Patches where the paint has gone and rust shows, on a rusty part.
void rustFlakes(PlainBuild b, PlainArt a, int n) {
  if (!_rusty(b)) return;
  for (var i = 0; i < n; i++) {
    final x = (i * 37 + 11) % a.w, y = (i * 23 + 7) % a.h;
    a.disc(x, y, 2.0 + i % 3, shade(_rust, 0.75));
    a.disc(x + 0.5, y + 0.5, 1.2 + i % 3, _rust);
  }
}

// c: bucket, rim, lens, bulb and tape.
void _headlamp(PlainBuild b) {
  const r = 0.089;
  final c = b.c;
  final bucket = b.art('paint', c[0], 64, 32, (a) {
    a.rect(0, 10, 64, 1, shade(c[0], 0.65));
    rustFlakes(b, a, 9);
  }, edge: 'none');
  final chrome = _rusty(b) ? 'rusty' : 'metal';
  final rim = b.art(chrome, c[1], 48, 8, (a) {
    a.rect(0, 2, 48, 1, mix(c[1], 0xFFFFFFFF, 0.5));
    a.rect(0, 6, 48, 1, shade(c[1], 0.6));
  }, edge: 'none');
  final lens = b.art(
    'print',
    c[2],
    64,
    64,
    (a) {
      // (The bowl of its reflector, the bulb, the ribs of the glass.)
      a.disc(32, 32, 32, shade(c[2], 0.72));
      a.disc(32, 32, 26, c[2]);
      a.disc(32, 34, 17, mix(c[2], 0xFFFFFFFF, 0.4));
      for (var x = 5; x < 64; x += 6) {
        a.rect(x, 0, 1, 64, shade(c[2], 0.72), a: 0.75);
        a.rect(x + 1, 0, 1, 64, 0xFFFFFFFF, a: 0.3);
      }
      a.rect(0, 40, 64, 1, shade(c[2], 0.68));
      a.disc(32, 31, 7.5, shade(c[2], 0.55));
      a.disc(32, 31, 6, c[3]);
      a.disc(30, 29, 2, 0xFFFFFFFF);
      if (_tuned(b)) {
        // (Taped across, as racers do.)
        for (var i = -3; i <= 3; i++) {
          a.line(8 + i, 8, 56 + i, 56, c[1]);
          a.line(56 + i, 8, 8 + i, 56, c[1]);
        }
      } else {
        a.line(12, 18, 20, 11, 0xFFFFFFFF);
        a.line(12, 21, 23, 11, 0xFFFFFFFF, a: 0.7);
      }
      if (_rusty(b)) {
        // (Cracked from one side.)
        for (final (x0, y0, x1, y1) in const [
          (63, 22, 46, 28),
          (46, 28, 34, 20),
          (46, 28, 41, 44),
          (41, 44, 28, 52),
          (52, 26, 56, 45),
        ]) {
          a.line(x0, y0, x1, y1, _dark);
          a.line(x0, y0 + 1, x1, y1 + 1, 0xFFFFFFFF, a: 0.6);
        }
      }
    },
    edge: 'none',
    wearK: 0.5,
  );
  turned(
    b.s,
    v3(0, r, -0.05),
    const [
      (0.02, 0),
      (0.022, 0.014),
      (0.052, 0.024),
      (0.076, 0.05),
      (0.081, 0.068),
      (r, 0.07),
      (r, 0.084),
      (0.081, 0.092),
    ],
    bucket,
    axis: v3(0, 0, 1),
    sides: 16,
    bands: [bucket, bucket, bucket, bucket, rim, rim, rim],
    cap0: b.mat('rubber', _dark, w: 16, h: 16, edge: 'none'),
    cap1: lens,
  );
  // (Its plug's wires, cut.)
  for (final (i, col) in [c[1], c[3], c[0]].indexed) {
    final x = (i - 1) * 0.01;
    pipe(
      b.s,
      [
        v3(x, r, -0.0503),
        v3(x * 1.6, r - 0.004, -0.066),
        v3(x * 2.6, r - 0.018 - i * 0.003, -0.076),
      ],
      0.0028,
      b.mat('rubber', col, w: 8, h: 8, edge: 'none'),
      sides: 4,
    );
  }
  b.hold = v3(0, r, 0);
  b.holdRadius = r;
  b.points['lens'] = v3(0, r, 0.042);
}

// c: metal, ring, middle.
void _hubcap(PlainBuild b) {
  const r = 0.17;
  final c = b.c;
  final kind = _rusty(b)
      ? 'rusty'
      : _tuned(b)
      ? 'brass'
      : 'metal';
  final lip = b.art(kind, c[0], 64, 8, (a) {
    a.rect(0, 2, 64, 1, mix(c[0], 0xFFFFFFFF, 0.5));
  }, edge: 'none');
  final ring = b.art(
    'paint',
    c[1],
    96,
    16,
    (a) => rustFlakes(b, a, 12),
    edge: 'none',
  );
  final slots = b.art(kind, c[0], 128, 16, (a) {
    // (Sixteen cooling slots round it.)
    for (var i = 0; i < 16; i++) {
      a.rect(i * 8 + 2, 3, 4, 10, _dark);
      a.rect(i * 8 + 1, 3, 1, 10, mix(c[0], 0xFFFFFFFF, 0.5));
    }
  }, edge: 'none');
  final dome = b.art(kind, c[0], 64, 16, (a) {
    a.rect(0, 0, 64, 1, shade(c[0], 0.6));
    for (var i = 0; i < 4; i++) {
      a.rect(i * 16 + 3, 0, 3, 16, mix(c[0], 0xFFFFFFFF, 0.45));
    }
  }, edge: 'none');
  turned(
    b.s,
    Vector3.zero(),
    const [
      (r - 0.006, 0),
      (r, 0.006),
      (r - 0.007, 0.013),
      (0.132, 0.011),
      (0.094, 0.022),
      (0.08, 0.04),
      (0.052, 0.052),
    ],
    lip,
    sides: 16,
    bands: [lip, lip, ring, slots, dome, dome],
    cap0: b.mat(kind, shade(c[0], 0.45), w: 32, h: 32, edge: 'none'),
    cap1: b.art('paint', c[2], 32, 32, (a) {
      // (A plain star in a ring.)
      a.ring(16, 16, 14, 2, c[0]);
      for (var i = 0; i < 5; i++) {
        final t = -math.pi / 2 + i * 2 * math.pi / 5;
        for (var q = 0; q <= 8; q++) {
          a.disc(
            16 + q * math.cos(t),
            16 + q * math.sin(t),
            (8 - q) * 0.4 + 0.5,
            c[0],
          );
        }
      }
    }, edge: 'none'),
  );
  b.hold = v3(0, 0.02, 0);
  b.holdRadius = r;
}

// c: paint, stripe, bare ends.
void _coilSpring(PlainBuild b) {
  const r = 0.044, w = 0.0085, turns = 5, n = 11, h = 0.15;
  final c = b.c;
  final coil = b.art('paint', c[0], 16, 128, (a) {
    // (A painter's stripe down it, crossing each turn; the ends bare.)
    for (var k = 0; k < turns + 1; k++) {
      a.rect(0, (k + 0.45) * 128 ~/ (turns + 1), 16, 5, c[1]);
    }
    a.rect(3, 0, 2, 128, mix(c[0], 0xFFFFFFFF, 0.4), a: 0.7);
    rustFlakes(b, a, 26);
    a.mat(0, 0, 16, 5, _rusty(b) ? 'rusty' : 'metal', c[2]);
    a.mat(0, 123, 16, 5, _rusty(b) ? 'rusty' : 'metal', c[2]);
  }, edge: 'none');
  pipe(
    b.s,
    [
      for (var i = 0; i <= turns * n; i++)
        () {
          // (The end turns lie nearly flat, to stand on.)
          final u = i / (turns * n), t = i * 2 * math.pi / n;
          final e = u < 0.12
              ? u * 0.35
              : u > 0.88
              ? 1 - (1 - u) * 0.35
              : 0.042 + (u - 0.12) / 0.76 * 0.916;
          return v3(
            r * math.cos(t),
            // (Five-sided: its lowest corner on the ground.)
            w * math.cos(math.pi / 10) + e * (h - 2 * w),
            r * math.sin(t),
          );
        }(),
    ],
    w,
    coil,
    sides: 5,
  );
  b.hold = v3(0, h / 2, 0);
  b.holdRadius = r + w;
}

// c: rubber, print, inside.
void _fanBelt(PlainBuild b) {
  final c = b.c;
  // (As it hung on three pulleys: the furthest of them each way.)
  const pulleys = [
    (-0.062, -0.022, 0.056),
    (0.072, -0.03, 0.046),
    (0.02, 0.052, 0.03),
  ];
  const n = 40, th = 0.014;
  final outer = <P2>[], inner = <P2>[];
  for (var i = 0; i < n; i++) {
    final t = (i + 0.5) * 2 * math.pi / n;
    final nx = math.cos(t), ny = math.sin(t);
    var best = -1e9;
    var at = pulleys.first;
    for (final p in pulleys) {
      final d = p.$1 * nx + p.$2 * ny + p.$3;
      if (d > best) {
        best = d;
        at = p;
      }
    }
    outer.add((at.$1 + at.$3 * nx, at.$2 + at.$3 * ny));
    inner.add((at.$1 + (at.$3 - th) * nx, at.$2 + (at.$3 - th) * ny));
  }
  extrude(
    b.s,
    outer,
    const [(0, 1), (0.034, 1)],
    frameUp(),
    side: b.art('rubber', c[0], 224, 16, (a) {
      a.rect(0, 5, 224, 6, c[1]);
      for (var x = 0; x < 224; x += 20) {
        a.rect(x, 5, 5, 6, c[0]);
      }
      if (_rusty(b)) {
        // (Cracks across it.)
        for (var x = 5; x < 224; x += 11) {
          a.line(x, 0, x + 3, 15, shade(c[0], 0.4));
        }
      }
    }, edge: 'none'),
    cap0: b.mat('rubber', shade(c[0], 0.8), w: 32, h: 32, edge: 'none'),
    cap1: b.art('rubber', mix(c[0], c[1], 0.12), 96, 64, (a) {
      if (_rusty(b)) {
        for (var i = 0; i < 26; i++) {
          final x = (i * 29) % 96, y = (i * 17) % 64;
          a.line(x, y, x + 3, y + 4, shade(c[0], 0.4));
        }
      }
    }, edge: 'none'),
    hole: inner,
    holeSide: b.art('rubber', c[2], 160, 12, (a) {
      // (Teeth.)
      a.stripes(0, 0, 160, 12, shade(c[2], 0.45), period: 4, slant: 0);
    }, edge: 'none'),
  );
  b.hold = v3(-0.062, 0.017, 0.071);
  b.holdRadius = 0.017;
}

// c: body, bowl, brass, bolts and dark.
void _carburettor(PlainBuild b) {
  final c = b.c;
  final cast = _rusty(b) ? 'rusty' : 'metal';
  const y0 = 0.034, y1 = 0.084, hx = 0.027, hz = 0.024, cy = 0.059;
  // The fuel bowl under it, and the gasket between.
  final bowl = b.art('paint', c[1], 64, 24, (a) {
    a.rect(0, 2, 64, 2, mix(c[1], 0xFFFFFFFF, 0.35));
    a.rect(0, 18, 64, 1, shade(c[1], 0.6));
    rustFlakes(b, a, 10);
  }, edge: 'none');
  extrude(
    b.s,
    roundRect(0.062, 0.054, 0.012),
    const [(0, 0.82), (0.008, 0.94), (0.03, 1)],
    frameUp(),
    side: bowl,
    cap0: b.mat('paint', shade(c[1], 0.7), w: 16, h: 16, edge: 'none'),
    cap1: b.mat('paint', shade(c[1], 0.8), w: 16, h: 16, edge: 'none'),
  );
  extrude(
    b.s,
    roundRect(0.072, 0.064, 0.01, n: 1),
    const [(0.0302, 1), (y0 - 0.0002, 1)],
    frameUp(),
    side: b.mat('rubber', c[3], w: 16, h: 8, edge: 'none'),
    cap0: b.mat('rubber', c[3], w: 16, h: 16, edge: 'none'),
    cap1: b.art(cast, shade(c[0], 0.85), 32, 32, (a) {
      for (final (x, y) in const [(4, 4), (27, 4), (4, 27), (27, 27)]) {
        a.disc(x, y, 2.6, c[2]);
        a.rect(x - 2, y, 4, 1, _dark);
      }
    }, edge: 'none'),
  );
  // The body.
  final wall = b.art(cast, c[0], 32, 32, (a) {
    a.rect(3, 5, 26, 2, shade(c[0], 0.7));
    a.rect(3, 25, 26, 2, shade(c[0], 0.7));
    a.rect(3, 7, 26, 1, mix(c[0], 0xFFFFFFFF, 0.4));
    a.disc(8, 16, 2.5, c[2]);
    a.disc(24, 16, 2.5, c[2]);
  });
  pbox(b.s, v3(-hx, y0, -hz), v3(hx, y1, hz), wall);
  // The throat: a wide mouth in front with its flap, a flange behind.
  turned(
    b.s,
    v3(0, cy, hz + 0.0003),
    const [(0.0225, 0), (0.0225, 0.014), (0.029, 0.024), (0.029, 0.029)],
    b.art(cast, c[0], 48, 16, (a) {
      a.rect(0, 1, 48, 2, mix(c[0], 0xFFFFFFFF, 0.45));
      a.rect(0, 9, 48, 1, shade(c[0], 0.6));
    }, edge: 'none'),
    axis: v3(0, 0, 1),
    sides: 12,
    cap0: b.mat(cast, shade(c[0], 0.6), w: 8, h: 8, edge: 'none'),
    cap1: b.art(
      cast,
      c[0],
      40,
      40,
      (a) {
        a.ring(20, 20, 19.5, 2, mix(c[0], 0xFFFFFFFF, 0.5));
        a.disc(20, 20, 15.5, _dark);
        a.disc(20, 20, 12.5, shade(c[2], 0.75));
        a.rect(18, 5, 4, 30, c[2]);
        a.disc(20, 13, 1.6, _dark);
        a.disc(20, 27, 1.6, _dark);
        a.rect(6, 19, 28, 1, shade(c[2], 0.45));
      },
      edge: 'none',
      wearK: 0.5,
    ),
  );
  extrude(
    b.s,
    const [
      (-0.038, -0.007),
      (-0.018, -0.022),
      (0.018, -0.022),
      (0.038, -0.007),
      (0.038, 0.007),
      (0.018, 0.022),
      (-0.018, 0.022),
      (-0.038, 0.007),
    ],
    const [(-hz - 0.0085, 1), (-hz - 0.0003, 1)],
    frameFwd(v3(0, cy, 0)),
    side: b.mat(cast, shade(c[0], 0.75), w: 16, h: 8, edge: 'none'),
    cap0: b.art(cast, c[0], 48, 28, (a) {
      a.disc(24, 14, 11, _dark);
      a.disc(4, 14, 2.4, _dark);
      a.disc(43, 14, 2.4, _dark);
    }, edge: 'none'),
    cap1: b.mat(cast, c[0], w: 16, h: 16, edge: 'none'),
  );
  // Its round top, a cable's screw in it.
  final top = b.art('paint', c[1], 48, 16, (a) {
    a.stripes(0, 9, 48, 7, shade(c[1], 0.62), period: 4, slant: 0);
    rustFlakes(b, a, 5);
  }, edge: 'none');
  turned(
    b.s,
    v3(0, y1 + 0.0002, 0),
    const [
      (0.022, 0),
      (0.022, 0.012),
      (0.013, 0.021),
      (0.006, 0.022),
      (0.006, 0.034),
    ],
    top,
    sides: 10,
    bands: [
      top,
      top,
      b.mat('paint', c[1], w: 8, h: 8, edge: 'none'),
      b.mat('brass', c[2], w: 8, h: 8, edge: 'none'),
    ],
    cap0: b.mat('paint', shade(c[1], 0.7), w: 16, h: 16, edge: 'none'),
    cap1: b.mat('brass', c[2], w: 8, h: 8, edge: 'none'),
  );
  // Fuel in on one side, the throttle's lever on the other.
  pipe(
    b.s,
    [
      v3(-hx - 0.0003, 0.05, 0),
      v3(-hx - 0.012, 0.05, 0),
      v3(-hx - 0.02, 0.056, 0),
      v3(-hx - 0.022, 0.07, 0),
    ],
    0.0052,
    b.mat('brass', c[2], w: 8, h: 16, edge: 'none'),
    sides: 6,
  );
  extrude(
    b.s,
    const [
      (-0.007, -0.007),
      (0.007, -0.007),
      (0.009, 0.004),
      (0.005, 0.034),
      (-0.003, 0.034),
      (-0.009, 0.004),
    ],
    const [(hx + 0.0045, 1), (hx + 0.0085, 1)],
    frameSide(v3(0, cy - 0.006, 0)),
    side: b.mat('brass', shade(c[2], 0.7), w: 8, h: 8, edge: 'none'),
    cap0: b.mat('brass', shade(c[2], 0.8), w: 16, h: 16, edge: 'none'),
    cap1: b.art('brass', c[2], 16, 32, (a) {
      a.disc(8, 25, 3.5, c[3]);
      a.disc(8, 4, 2, _dark);
    }, edge: 'none'),
  );
  turned(
    b.s,
    v3(hx + 0.0003, cy - 0.006, 0),
    const [(0.0045, 0), (0.0045, 0.004)],
    b.mat('brass', c[2], w: 8, h: 8, edge: 'none'),
    axis: v3(1, 0, 0),
    sides: 6,
    end1: false,
    cap0: b.mat('brass', c[2], w: 8, h: 8, edge: 'none'),
  );
  b.hold = v3(0, cy, 0);
  b.holdRadius = hx;
  b.points['throat'] = v3(0, cy, hz + 0.029);
}

// c: plate, border, stripe, second stripe.
void _blankPlate(PlainBuild b) {
  const half = 0.0755, len = 0.152;
  final c = b.c;
  // (Nothing on it but its raised border, four holes, a band of colour.)
  void face(PlainArt a, bool front) {
    final m = shade(c[0], 0.7);
    if (front) {
      a.rect(0, 0, 14, a.h, c[2]);
      a.rect(14, 0, 4, a.h, c[3]);
      a.rect(a.w - 10, 0, 4, a.h, c[3]);
      a.rect(a.w - 6, 0, 6, a.h, c[2]);
    }
    a.frame(2, 2, a.w - 4, a.h - 4, front ? c[1] : m);
    a.frame(3, 3, a.w - 6, a.h - 6, front ? shade(c[1], 0.6) : m);
    // (Where it was hit.)
    a.line(a.w * 0.2, a.h * 0.62, a.w * 0.9, a.h * 0.7, shade(c[0], 0.5));
    a.line(
      a.w * 0.2,
      a.h * 0.62 + 1,
      a.w * 0.9,
      a.h * 0.7 + 1,
      mix(c[0], 0xFFFFFFFF, 0.5),
    );
    for (final x in [9, a.w - 9]) {
      for (final y in [30, a.h - 30]) {
        if (front && _rusty(b)) {
          // (Rust run down from the bolt.)
          a.disc(x, y, 7, shade(_rust, 0.8));
          a.disc(x + 1, y, 5.5, _rust);
        }
        a.rect(x - 2, y - 4, 4, 8, _dark);
      }
    }
    if (front && _rusty(b)) {
      // (And eaten in from its edges, deeper in places.)
      int deep(int i, int k) =>
          (4 + 3 * math.sin(i * 0.21 + k) + 3 * math.sin(i * 0.083 + k * 2))
              .round();
      for (var y = 0; y < a.h; y++) {
        for (final (k, x0) in [(1, 0), (4, a.w)]) {
          final d = deep(y, k);
          a.rect(k == 1 ? x0 : x0 - d - 1, y, d + 1, 1, shade(_rust, 0.7));
          if (d > 1) a.rect(k == 1 ? x0 : x0 - d + 1, y, d - 1, 1, _rust);
        }
      }
      for (var x = 0; x < a.w; x++) {
        for (final (k, y0) in [(2, 0), (6, a.h)]) {
          final d = deep(x, k) * 2;
          a.rect(x, k == 2 ? y0 : y0 - d - 1, 1, d + 1, shade(_rust, 0.7));
          if (d > 1) a.rect(x, k == 2 ? y0 : y0 - d + 1, 1, d - 1, _rust);
        }
      }
    }
  }

  final front = b.art(
    'paint',
    c[0],
    76,
    152,
    (a) => face(a, true),
    edge: 'none',
  );
  final bent = _tuned(b) ? 0.35 : 1.0;
  placed(b.s, xf(ry: math.pi / 2), () {
    bentSheet(
      b.s,
      [
        (-len, 0.004 * bent),
        (-0.1, 0.0),
        (-0.02, 0.001 * bent),
        (0.028, 0.017 * bent),
        (0.05, 0.02 * bent),
        (0.085, 0.004 * bent),
        (0.128, 0.0),
        (len, 0.014 * bent),
      ],
      half,
      0.0022,
      top: front,
      under: b.art(
        _rusty(b) ? 'rusty' : 'metal',
        mix(c[0], 0xFF9A9EA8, 0.7),
        48,
        96,
        (a) => face(a, false),
        edge: 'none',
      ),
      edge: b.mat('metal', shade(c[1], 0.8), w: 8, h: 8, edge: 'none'),
    );
  });
  b.hold = v3(-0.1, 0.002, 0);
  b.holdRadius = 0.05;
  b.game['blank'] = true;
}
