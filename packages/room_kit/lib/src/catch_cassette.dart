/// A catching thing: a cassette tape standing in its hinged clear case
/// ([catchCassette]). The case's lid swings down in front, the creature
/// goes into the tape through the window, and the two reels (parts of
/// their own) wind it in; shut in, it spools and jerks the reels. Four
/// grades: a plain shell with a slot of a window; a big window and
/// screws; a chunky one with metal rails in a case with metal corners
/// and feet; an open-spool one with metal spools, fins on the case.
///
/// Standing on its long edge, front +z. The tape's shell is hollow: the
/// reels, the tape run, its rollers and pad are all there, and the clear
/// colourway's shell shows them.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart';
import 'catalogue.dart';
import 'catch_a_geo.dart';
import 'catch_things.dart';
import 'colourways.dart';

const _scale = [1.0, 1.05, 1.1, 1.18];
const _deep = [0.021, 0.022, 0.026, 0.025];

/// Shell, case, label, metal, tape, the clear case's tint.
const _cols = [
  (0xFFF4602A, 0xFF18A8A0, 0xFFF2D43A, 0xFFC4C8D0, 0xFF5A3424, 0xFFCFE8F2),
  (0xFF7A3CD8, 0xFFF06AA8, 0xFFA8F040, 0xFFC8CCD4, 0xFF4A2C22, 0xFFF4D0E6),
  (0xFF1E2C3A, 0xFFE83838, 0xFF38D8F0, 0xFFD0D4DC, 0xFF6A3A22, 0xFFD0F0DC),
  (0xFFF0F0E4, 0xFF2E2A4A, 0xFFE82A6C, 0xFFE0BC50, 0xFF3A2620, 0xFFF4E8C0),
];

const _hub = 0xFFF6F4EA, _dark = 0xFF24202C, _pane = 0xFFBFD8E0;

double _feet(int g) => g >= 2 ? 0.004 : 0;

void _shape(ShapeKit k, int g) {
  final c = Ct(k);
  final s = _scale[g];
  final (shell, tray, label, metal, tape, tint) = _cols[g];
  final metalTex = g == 3 ? 'gold' : 'silver_chrome';
  final y0 = _feet(g);
  final w = 0.110 * s, h = 0.072 * s, d = _deep[g];

  // The case: a tray behind (back, sides, top, the spine it stands on).
  final zt = (-d / 2 + 0.0015) / 2;
  final dt = d / 2 - 0.0015;
  void t(double bw, double bh, double bd, double x, double y, double z) =>
      c.box(bw, bh, bd, tray, x, y, z, tex: 'plastic');
  t(w, h, 0.0015, 0, y0 + h / 2, -d / 2 + 0.00075);
  t(w, 0.003, d - 0.0015, 0, y0 + 0.0015, 0.00075);
  t(w - 0.003, 0.0015, dt, 0, y0 + h - 0.00075, zt);
  for (final sx in [1.0, -1.0]) {
    t(
      0.0015,
      h - 0.003,
      dt,
      sx * (w / 2 - 0.00075),
      y0 + 0.003 + (h - 0.003) / 2,
      zt,
    );
  }

  // Its clear lid, hinged along the spine's front.
  final lh = h - 0.003, ld = d / 2 - 0.0017;
  final zl = 0.0005 + ld / 2;
  c.clearBox(
    w,
    lh,
    0.0012,
    tint,
    0,
    y0 + 0.003 + lh / 2,
    d / 2 - 0.0006,
    group: 'lid',
  );
  c.clearBox(w, 0.0012, ld, tint, 0, y0 + h - 0.0006, zl, group: 'lid');
  for (final sx in [1.0, -1.0]) {
    c.clearBox(
      0.0012,
      lh - 0.0012,
      ld,
      tint,
      sx * (w / 2 - 0.0006),
      y0 + 0.003 + (lh - 0.0012) / 2,
      zl,
      group: 'lid',
    );
  }
  k.movable(
    'lid',
    Movable(
      Vector3(0, y0 + 0.003, d / 2 - 0.0006),
      axis: Vector3(1, 0, 0),
      angle: 1.45,
    ),
  );

  // The tape.
  final cw = w - 0.008, ch = h - 0.0062, cd = d - 0.008;
  final cy = y0 + 0.004 + ch / 2;
  final zb = -d / 2 + 0.0025, zf = zb + cd;
  final (ww, wh, wy) = switch (g) {
    0 => (0.046 * s, 0.014 * s, 0.003 * s),
    1 => (0.070 * s, 0.024 * s, 0.003 * s),
    2 => (0.066 * s, 0.030 * s, 0.003 * s),
    _ => (0.098 * s, 0.044 * s, 0.002 * s),
  };
  final outer = agRR(0, cy, cw, ch, 0.004 * s);
  final win = agRR(0, cy + wy, ww, wh, 0.003 * s);
  c.geo(
    ctJoin(ctHoled(outer, win, zb, zf - 0.003, zf), ctBack(outer, zb)),
    shell,
    tex: 'plastic',
  );
  c.box(cw - 0.004, ch - 0.004, 0.0008, _dark, 0, cy, zb + 0.0012);
  if (g < 3) {
    c.clearBox(ww + 0.002, wh + 0.002, 0.0008, _pane, 0, cy + wy, zf - 0.0036);
  }
  // The label round the window, the raised foot of the shell under it.
  final labH = math.max(ch * 0.58, wh + 0.010 * s);
  c.geo(
    agRing(
      agRR(0, cy + wy + 0.002 * s, cw - 0.016 * s, labH, 0.003 * s),
      agRR(0, cy + wy, ww + 0.003, wh + 0.003, 0.0045 * s),
      zf,
      zf,
      zf + 0.0015,
      rep: Ct.rep,
    ),
    label,
    tex: 'paper',
  );
  final by0 = cy - ch / 2 + 0.0015, bh = (g == 3 ? 0.008 : 0.012) * s;
  c.geo(
    agPrism(
      [
        (-0.031 * s, by0),
        (0.031 * s, by0),
        (0.026 * s, by0 + bh),
        (-0.026 * s, by0 + bh),
      ],
      zf,
      zf + 0.0018,
      bevel: 0.0006,
      rep: Ct.rep,
    ),
    shell,
    tex: 'plastic',
  );
  if (g == 1) {
    for (final sx in [1.0, -1.0]) {
      for (final sy in [1.0, -1.0]) {
        c.disc(
          sx * (cw / 2 - 0.005),
          cy + sy * (ch / 2 - 0.005),
          0.0022,
          zf,
          zf + 0.0012,
          metal,
          seg: 6,
          tex: metalTex,
        );
      }
    }
    c.disc(
      0,
      by0 + bh / 2,
      0.0022,
      zf + 0.0018,
      zf + 0.003,
      metal,
      seg: 6,
      tex: metalTex,
    );
  }
  if (g == 2) {
    // Metal rails down the shell's sides, a stud on the foot.
    for (final sx in [1.0, -1.0]) {
      c.box(
        0.004,
        ch - 0.012,
        0.002,
        metal,
        sx * (cw / 2 - 0.004),
        cy,
        zf + 0.001,
        tex: metalTex,
      );
    }
    for (final sx in [1.0, 0.0, -1.0]) {
      c.disc(
        sx * 0.016,
        by0 + bh / 2,
        0.0022,
        zf + 0.0018,
        zf + 0.003,
        metal,
        seg: 6,
        tex: metalTex,
      );
    }
  }

  // The reels: the wound tape, a hub, spokes to see it turn by.
  final zr0 = zb + 0.002, zr1 = zf - 0.0075, zr2 = zf - 0.0048;
  final ry = cy + wy;
  final spool = 0.0195 * s;
  for (final (name, sx, pack) in [
    ('reelL', -1.0, (g == 3 ? 0.016 : 0.0175) * s),
    ('reelR', 1.0, 0.011 * s),
  ]) {
    final rx = sx * 0.0215 * s;
    final hubR = 0.0062 * s;
    c.disc(rx, ry, pack, zr0, zr1, tape, seg: 12, group: name);
    c.geo(
      ctSolid(agCircle(rx, ry, hubR, seg: 6), zr1, zr2, bevel: 0.0008),
      _hub,
      group: name,
    );
    final reach = g == 3 ? spool - 0.003 : pack;
    for (var i = 0; i < 3; i++) {
      final a = math.pi / 2 + i * 2 * math.pi / 3;
      final mid = (hubR + 0.0004 + reach) / 2;
      c.box(
        reach - hubR - 0.0004,
        g == 3 ? 0.005 : 0.002,
        zr2 - zr1 - 0.0006,
        g == 3 ? metal : _hub,
        rx + mid * math.cos(a),
        ry + mid * math.sin(a),
        zr1 + (zr2 - zr1 - 0.0006) / 2,
        group: name,
        turnZ: a,
        tex: g == 3 ? metalTex : null,
      );
    }
    if (g == 3) {
      c.geo(
        agRing(
          agCircle(rx, ry, spool, seg: 12),
          agCircle(rx, ry, spool - 0.003, seg: 12),
          zr1,
          zr1,
          zr2 - 0.0006,
          rep: Ct.rep,
        ),
        metal,
        group: name,
        tex: metalTex,
      );
    }
    k.movable(
      name,
      Movable(
        Vector3(rx, ry, (zr0 + zr2) / 2),
        axis: Vector3(0, 0, 1),
        angle: 2 * math.pi,
      ),
    );
  }

  // What only a clear shell shows: the tape's run along the foot, its
  // rollers, the pad on its spring, the posts the halves screw to.
  final iy = cy - ch / 2 + 0.005;
  c.box(cw * 0.74, 0.0006, 0.0034, tape, 0, iy, (zr0 + zr1) / 2, inside: true);
  for (final sx in [1.0, -1.0]) {
    c.disc(
      sx * cw * 0.4,
      iy + 0.002,
      0.0032,
      zr0,
      zr1,
      _hub,
      seg: 8,
      inside: true,
    );
    c.disc(
      sx * (cw / 2 - 0.005),
      cy + ch / 2 - 0.005,
      0.0016,
      zr0,
      zr2,
      metal,
      seg: 6,
      inside: true,
    );
  }
  c.box(
    0.007,
    0.003,
    0.003,
    label,
    0,
    iy + 0.0022,
    (zr0 + zr1) / 2,
    inside: true,
  );
  c.box(
    0.014,
    0.0006,
    0.003,
    metal,
    0,
    iy + 0.0042,
    (zr0 + zr1) / 2,
    inside: true,
  );

  // What each grade's case adds.
  if (g == 1) {
    c.box(
      0.018,
      0.003,
      0.006,
      label,
      0,
      y0 + h + 0.0015,
      zl,
      group: 'lid',
      tex: 'plastic',
    );
  }
  if (g >= 2) {
    for (final sx in [1.0, -1.0]) {
      c.box(
        0.012,
        0.004,
        d + 0.006,
        metal,
        sx * w * 0.32,
        0.002,
        0,
        tex: metalTex,
      );
    }
  }
  if (g == 2) {
    for (final sx in [1.0, -1.0]) {
      for (final sy in [1.0, -1.0]) {
        c.box(
          0.010,
          0.010,
          0.002,
          metal,
          sx * (w / 2 - 0.005),
          y0 + 0.003 + lh / 2 + sy * (lh / 2 - 0.005),
          d / 2 + 0.001,
          group: 'lid',
          tex: metalTex,
        );
      }
    }
  }
  if (g == 3) {
    for (final fx in [-0.039, -0.013, 0.013, 0.039]) {
      c.box(
        0.003,
        0.013,
        dt,
        metal,
        fx * s,
        y0 + h + 0.0065,
        zt,
        tex: metalTex,
      );
    }
    c.box(w * 0.86, 0.003, 0.003, metal, 0, y0 + h + 0.0145, zt, tex: metalTex);
  }
}

List<ColourSlot> _slots(int g) {
  final (shell, tray, label, metal, tape, _) = _cols[g];
  return [
    ColourSlot('body', [shell]),
    ColourSlot('trim', [tray]),
    ColourSlot('accent', [label]),
    ColourSlot('metal', [metal]),
    ColourSlot('fabric', [tape]),
  ];
}

const _ways = [
  RoomColourway(
    'clearGrape',
    'Clear grape shell, lime case',
    colours: {
      'body': 0xFFB47AF4,
      'trim': 0xFFA8E040,
      'accent': 0xFFF4F0E0,
      'fabric': 0xFF5A3424,
    },
    clear: {'body'},
  ),
  RoomColourway(
    'clearIce',
    'Clear ice shell, hot pink case',
    colours: {'body': 0xFF9ADCF0, 'trim': 0xFFF0388C, 'accent': 0xFFF4D838},
    clear: {'body'},
  ),
  RoomColourway(
    'acidCobalt',
    'Acid green and cobalt',
    colours: {
      'body': 0xFFB4E820,
      'trim': 0xFF2840C8,
      'accent': 0xFFF0388C,
      'fabric': 0xFF3A2620,
    },
  ),
  RoomColourway(
    'bloodBone',
    'Blood and bone',
    colours: {'body': 0xFFB81E2C, 'trim': 0xFFE8E0CC, 'accent': 0xFF24202C},
  ),
];

CatchKey _k(
  double t, {
  double? open,
  List<double>? at,
  List<double>? turn,
  bool ease = false,
}) => CatchKey(t, open: open, at: at, turn: turn, ease: ease);

List<CatchClip> _clips(int g) {
  final slow = 1 + g * 0.05;
  double s(double t) => t * slow;
  const still = [0.0, 0.0, 0.0];
  return [
    ctHeld(),
    ctThrown(const [0, 720, 360], slow: slow),
    CatchClip(catchOpen, s(0.5), {
      'lid': [
        _k(0, open: 0),
        _k(s(0.08), open: -0.02),
        _k(s(0.34), open: 1.08, ease: true),
        _k(s(0.5), open: 1, ease: true),
      ],
      catchBody: [
        _k(0, turn: still),
        _k(s(0.34), turn: [-4, 0, 0]),
        _k(s(0.5), turn: still, ease: true),
      ],
    }),
    CatchClip(
      catchTakeIn,
      s(1.2),
      {
        // The reels wind it in: slow, then racing, then a jolt.
        'reelL': [
          _k(0, open: 0),
          _k(s(0.2), open: -0.1, ease: true),
          _k(s(0.6), open: 2.4),
          _k(s(0.7), open: 3.0),
          _k(s(0.76), open: 2.9),
          _k(s(1.2), open: 2.9),
        ],
        'reelR': [
          _k(0, open: 0),
          _k(s(0.2), open: -0.15, ease: true),
          _k(s(0.6), open: 3.6),
          _k(s(0.7), open: 4.5),
          _k(s(0.76), open: 4.35),
          _k(s(1.2), open: 4.35),
        ],
        'lid': [
          _k(0, open: 1),
          _k(s(0.7), open: 1),
          _k(s(0.76), open: 1.06),
          _k(s(0.95), open: 0),
          _k(s(1.02), open: 0.07),
          _k(s(1.2), open: 0),
        ],
        catchBody: [
          _k(0, turn: still, at: still),
          _k(s(0.3), turn: [0, 0, 2]),
          _k(s(0.5), turn: [0, 0, -3]),
          _k(s(0.7), turn: [3, 0, 3]),
          _k(s(0.95), turn: [-5, 0, 0], at: [0, 0, -0.004]),
          _k(s(1.2), turn: still, at: still, ease: true),
        ],
      },
      marks: {'in': s(0.7), 'snap': s(0.95)},
    ),
    // 1: the tape spools fast one way and is yanked back.
    CatchClip(
      catchShake1,
      0.8,
      {
        'reelL': [
          _k(0, open: 0),
          _k(0.3, open: 1.6),
          _k(0.36, open: 1.5),
          _k(0.6, open: 0.1),
          _k(0.66, open: 0, ease: true),
        ],
        'reelR': [
          _k(0, open: 0),
          _k(0.3, open: 2.4),
          _k(0.36, open: 2.25),
          _k(0.6, open: 0.15),
          _k(0.66, open: 0, ease: true),
        ],
        catchBody: [
          _k(0, at: still, turn: still),
          _k(0.1, at: [0.002, 0, 0], turn: [0, 0, -4]),
          _k(0.2, at: [-0.002, 0, 0], turn: [0, 0, 3]),
          _k(0.3, at: [0.002, 0.002, 0], turn: [0, 0, -5]),
          _k(0.36, at: [0, 0, 0], turn: [0, 0, 6]),
          _k(0.6, at: [0, 0, 0], turn: [0, 0, -2]),
          _k(0.8, at: still, turn: still, ease: true),
        ],
      },
      marks: const {'tick1': 0.3, 'tick2': 0.6},
    ),
    // 2: the reels jerk against each other and the lid jumps.
    CatchClip(
      catchShake2,
      0.8,
      {
        'reelL': [
          _k(0, open: 0),
          _k(0.08, open: 0.3),
          _k(0.18, open: -0.2),
          _k(0.28, open: 0.35),
          _k(0.4, open: -0.3),
          _k(0.55, open: 0, ease: true),
        ],
        'reelR': [
          _k(0, open: 0),
          _k(0.08, open: -0.3),
          _k(0.18, open: 0.25),
          _k(0.28, open: -0.4),
          _k(0.4, open: 0.3),
          _k(0.55, open: 0, ease: true),
        ],
        'lid': [
          _k(0, open: 0),
          _k(0.1, open: 0.14),
          _k(0.18, open: 0),
          _k(0.3, open: 0.2),
          _k(0.4, open: 0),
          _k(0.46, open: 0.04),
          _k(0.52, open: 0),
        ],
        catchBody: [
          _k(0, at: still, turn: still),
          _k(0.1, at: [0, 0.003, 0], turn: [-6, 0, 0]),
          _k(0.18, at: still, turn: [3, 6, 0]),
          _k(0.3, at: [0, 0.004, 0], turn: [-8, -6, 0]),
          _k(0.4, at: still, turn: [2, 0, 0]),
          _k(0.8, at: still, turn: still, ease: true),
        ],
      },
      marks: const {'tick1': 0.1, 'tick2': 0.3, 'tick3': 0.4},
    ),
    // 3: it rocks from corner to corner while the reels whirr up and stall.
    CatchClip(
      catchShake3,
      0.9,
      {
        'reelL': [
          _k(0, open: 0),
          _k(0.5, open: -2.0, ease: true),
          _k(0.56, open: -1.9),
          _k(0.9, open: -2.0),
        ],
        'reelR': [
          _k(0, open: 0),
          _k(0.5, open: -3.0, ease: true),
          _k(0.56, open: -2.85),
          _k(0.9, open: -3.0),
        ],
        catchBody: [
          _k(0, at: still, turn: still),
          _k(0.14, at: [0, 0.004, 0], turn: [0, 0, 12]),
          _k(0.26, at: [0, 0, 0], turn: [0, 0, 0]),
          _k(0.4, at: [0, 0.005, 0], turn: [0, 0, -14]),
          _k(0.52, at: [0, 0, 0], turn: [0, 0, 0]),
          _k(0.62, at: [0, 0.002, 0], turn: [0, 0, 5]),
          _k(0.72, at: still, turn: still),
          _k(0.9, at: still, turn: still),
        ],
      },
      marks: const {'tick1': 0.26, 'tick2': 0.52, 'tick3': 0.72},
    ),
    CatchClip(
      catchHold,
      0.7,
      {
        'reelL': [
          _k(0, open: 0),
          _k(0.16, open: 0.12),
          _k(0.22, open: 0.1),
          _k(0.7, open: 0.1),
        ],
        'reelR': [
          _k(0, open: 0),
          _k(0.16, open: 0.2),
          _k(0.22, open: 0.17),
          _k(0.7, open: 0.17),
        ],
        'lid': [
          _k(0, open: 0),
          _k(0.12, open: 0.05),
          _k(0.22, open: -0.015),
          _k(0.34, open: 0),
        ],
        catchBody: [
          _k(0, at: still, turn: still),
          _k(0.22, at: [0, 0, -0.002], turn: [-3, 0, 0]),
          _k(0.36, at: still, turn: still),
          _k(0.7, at: still, turn: still),
        ],
      },
      marks: const {'snap': 0.22},
    ),
    CatchClip(
      catchBreakOpen,
      s(1.0),
      {
        'lid': [
          _k(0, open: 0),
          _k(s(0.06), open: -0.02),
          _k(s(0.18), open: 1.12),
          _k(s(0.3), open: 0.9),
          _k(s(0.42), open: 1.04),
          _k(s(1.0), open: 1, ease: true),
        ],
        // The tape runs out loose.
        'reelL': [
          _k(0, open: 0),
          _k(s(0.18), open: -0.5),
          _k(s(0.8), open: -4.5),
          _k(s(1.0), open: -4.8, ease: true),
        ],
        'reelR': [
          _k(0, open: 0),
          _k(s(0.18), open: -0.8),
          _k(s(0.8), open: -6.5),
          _k(s(1.0), open: -6.9, ease: true),
        ],
        catchBody: [
          _k(0, at: still, turn: still),
          _k(s(0.06), at: [0, 0, 0.002], turn: [4, 0, 0]),
          _k(s(0.18), at: [0, 0.02, -0.014], turn: [-22, 10, 0]),
          _k(s(0.36), at: [0, 0, -0.02], turn: [0, 18, 0]),
          _k(s(0.46), at: [0, 0.006, -0.022], turn: [-6, 22, 0]),
          _k(s(0.58), at: [0, 0, -0.024], turn: [0, 24, 0]),
          _k(s(1.0), at: [0, 0, -0.024], turn: [0, 24, 0]),
        ],
      },
      marks: {'burst': s(0.14), 'out': s(0.24)},
    ),
    // Let out: the lid is eased down and the tape rewinds it out.
    CatchClip(
      catchLetOut,
      s(1.5),
      {
        'lid': [
          _k(0, open: 0),
          _k(s(0.12), open: 0.1, ease: true),
          _k(s(0.2), open: 0.08),
          _k(s(0.55), open: 1, ease: true),
          _k(s(1.5), open: 1),
        ],
        'reelL': [
          _k(0, open: 0),
          _k(s(0.5), open: 0),
          _k(s(0.62), open: 0.12, ease: true),
          _k(s(1.1), open: -2.2, ease: true),
          _k(s(1.2), open: -2.1),
          _k(s(1.5), open: -2.1),
        ],
        'reelR': [
          _k(0, open: 0),
          _k(s(0.5), open: 0),
          _k(s(0.62), open: 0.18, ease: true),
          _k(s(1.1), open: -3.3, ease: true),
          _k(s(1.2), open: -3.15),
          _k(s(1.5), open: -3.15),
        ],
        catchBody: [
          _k(0, at: still, turn: still),
          _k(s(0.55), at: still, turn: [-3, 0, 0]),
          _k(s(1.1), at: still, turn: [5, 0, 0], ease: true),
          _k(s(1.2), at: [0, 0, -0.003], turn: [-4, 0, 0]),
          _k(s(1.5), at: still, turn: still, ease: true),
        ],
      },
      marks: {'out': s(1.1)},
    ),
  ];
}

final catchCassette = CatchThing(
  id: 'ctCassette',
  label: 'Cassette',
  idea:
      'A cassette tape in its hinged clear case: the lid swings down, the '
      'creature goes into the tape and the reels wind it in. Shut in, it '
      'spools the tape and jerks the reels.',
  grades: const ['Plain', 'Windowed', 'Metal-framed', 'Open-spool'],
  gradeLooks: const [
    'small, a slot of a window, orange shell in a teal case',
    'a big window, screws at the corners, a thumb tab, violet in pink',
    'chunky, metal rails and studs, metal case corners and feet, ink in red',
    'biggest, open gold spools, fins and a rail on the case, bone in indigo',
  ],
  shape: _shape,
  slots: _slots,
  ways: (_) => _ways,
  clips: _clips,
  mouth: const [0, 0.04, 0.006],
  mouthWay: const [0, 0, 1],
  grip: const [0.045, 0.036, 0],
  middle: const [0, 0.036, 0],
);
