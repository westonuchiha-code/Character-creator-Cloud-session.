part of 'home_objects.dart';

// The models: coffee tables, wall clock, mirrors, curtains, fans,
// radiator, nightstand, dresser, bath and microwave.

const _glass = 0xFFBCD8D2, _rubberC = 0xFF2A2A2E, _ink = 0xFF24222A;
const _copper = 0xFFC8783A, _brass = 0xFFC8A050, _darkMetal = 0xFF4A4A52;
const _cellRed = 0xFFD8403A, _clearDial = 0xFFE8F0F4;

// ------------------------------------------------------- coffee tables

/// The glass-top coffee table: a square-tube chrome frame on rubber
/// feet, a laminate magazine shelf low down, and a green-edged glass
/// top on four small pads (2 mm clear of them: no layers flat on each
/// other).
void _coffeeGlass(ShapeKit k) {
  const c = _glassCols;
  final chrome = _ph('silver_chrome'), cm = _phMap('silver_chrome');
  final rubber = _ph('rubber'), rm = _phMap('rubber');
  const fx = 0.4875, fz = 0.2375, t = 0.025;
  for (final x in [-fx, fx]) {
    for (final z in [-fz, fz]) {
      _bx(
        k,
        t,
        0.36,
        t,
        c.body,
        x,
        0.188,
        z,
        tex: chrome,
        map: cm,
        grainUp: true,
      );
      _bx(k, 0.033, 0.008, 0.033, c.trim!, x, 0.004, z, tex: rubber, map: rm);
      _bx(k, 0.03, 0.002, 0.03, c.trim!, x, 0.369, z, tex: rubber, map: rm);
    }
  }
  // The top rails, and the low ones under the shelf's ends.
  for (final z in [-fz, fz]) {
    _bx(k, 2 * fx - t, t, t, c.body, 0, 0.3555, z, tex: chrome, map: cm);
  }
  for (final x in [-fx, fx]) {
    _bx(k, t, t, 2 * fz - t, c.body, x, 0.3555, 0, tex: chrome, map: cm);
    _bx(k, t, t, 2 * fz - t, c.body, x, 0.08, 0, tex: chrome, map: cm);
  }
  _bx(
    k,
    0.95,
    0.016,
    0.44,
    c.accent!,
    0,
    0.1005,
    0,
    tex: 'hm_laminate',
    map: _map32,
  );
  _bx(k, 1.1, 0.012, 0.6, _glass, 0, 0.378, 0, group: 'clear');
}

/// The low wooden coffee table: a thick veneered top, square legs and
/// aprons in a darker stain, and a shelf of four slats on side rails.
void _coffeeWood(ShapeKit k) {
  const c = _woodCols;
  void wood(
    double w,
    double h,
    double d,
    int col,
    double x,
    double y,
    double z, {
    bool up = false,
  }) =>
      _bx(k, w, h, d, col, x, y, z, tex: 'hm_wood', map: _woodMap, grainUp: up);
  wood(1.05, 0.045, 0.58, c.body, 0, 0.3775, 0);
  for (final x in [-0.46, 0.46]) {
    for (final z in [-0.23, 0.23]) {
      wood(0.065, 0.355, 0.065, c.trim!, x, 0.1775, z, up: true);
    }
  }
  for (final z in [-0.245, 0.245]) {
    wood(0.855, 0.07, 0.025, c.trim!, 0, 0.32, z);
  }
  for (final x in [-0.4425, 0.4425]) {
    wood(0.025, 0.07, 0.395, c.trim!, x, 0.32, 0);
    wood(0.025, 0.03, 0.395, c.trim!, x, 0.075, 0);
  }
  for (final z in [-0.17, -0.057, 0.057, 0.17]) {
    wood(0.88, 0.018, 0.075, c.body, 0, 0.099, z);
  }
}

/// The laminate block coffee table: a thick slab with a contrasting
/// edge, its speckled laminate top laid 4 mm proud of it and short of
/// its edges, on a square block at one end and a banded drum at the
/// other.
void _coffeeBlock(ShapeKit k) {
  const c = _blockCols;
  final plastic = _ph('plastic'), pm = _phMap('plastic');
  final enamel = _ph('enamel'), em = _phMap('enamel');
  _bx(k, 1.0, 0.05, 0.6, c.trim!, 0, 0.37, 0, tex: plastic, map: pm);
  _bx(
    k,
    0.99,
    0.004,
    0.59,
    c.body,
    0,
    0.397,
    0,
    tex: 'hm_laminate',
    map: _map32,
  );
  _bx(k, 0.2, 0.345, 0.46, c.accent!, -0.3, 0.1725, 0, tex: enamel, map: em);
  _geo(
    k,
    _lathe(
      [(0, 0.12), (0.115, 0.12), (0.23, 0.12), (0.345, 0.12)],
      _upAt(0.3, 0, 0),
      seg: 20,
    ),
    c.accent!,
    tex: enamel,
  );
  for (final y in [0.035, 0.285]) {
    _geo(
      k,
      _lathe(
        [(y, 0.12), (y, 0.123), (y + 0.02, 0.123), (y + 0.02, 0.12)],
        _upAt(0.3, 0, 0),
        seg: 20,
      ),
      c.trim!,
      tex: plastic,
    );
  }
}

// --------------------------------------------------------- wall clock

/// The wall clock: a deep round plastic case with a chrome ring round
/// its rim and a printed dial (numbers; the swap: plain bars). Clear:
/// the case shows the movement, its gears and battery behind a clear
/// dial with tick marks and real hands.
void _wallClock(ShapeKit k) {
  const c = _clockCols, cy = 1.8;
  final plastic = _ph('plastic');
  final m = _at(0, cy, 0);
  _geo(
    k,
    _lathe(
      [
        (0.01, 0.13),
        (0.014, 0.15),
        (0.022, 0.16),
        (0.05, 0.16),
        (0.058, 0.155),
        (0.058, 0.14),
        (0.046, 0.137),
      ],
      m,
      seg: 24,
    ),
    c.body,
    tex: plastic,
  );
  _geo(
    k,
    _lathe(
      [(0.058, 0.152), (0.0605, 0.152), (0.0605, 0.142), (0.058, 0.142)],
      m,
      seg: 24,
    ),
    c.trim!,
    tex: _ph('silver_chrome'),
  );
  _geo(
    k,
    _lathe(
      [(0.046, 0.137), (0.046, 0.07), (0.046, 0)],
      m,
      seg: 24,
      fitR: 0.137,
    ),
    _pic,
    tex: 'hm_clockA',
    alt: 'hm_clockB',
    solid: true,
  );
  // Inside, for a clear case: a clear chapter ring with its ticks (the
  // middle left open round the hands), the hands, the movement with two
  // gears, and the battery.
  _geo(
    k,
    _lathe([(0.046, 0.137), (0.046, 0.108)], m, seg: 24),
    _clearDial,
    group: 'clear',
    inside: true,
  );
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6, r = 0.118;
    final big = i % 3 == 0;
    k.box(
      big ? 0.006 : 0.004,
      big ? 0.018 : 0.011,
      0.002,
      _ink,
      r * math.sin(a),
      cy + r * math.cos(a),
      0.049,
      turnZ: -a,
      inside: true,
    );
  }
  // The hands: each a part of its own, modelled at twelve o'clock and
  // turned clockwise about the clock's middle, so a game sets the time;
  // they stand at ten past ten. ([len], [w]: the solid clock's, [clear]
  // the clear one's.)
  void hand(
    String name,
    double turns,
    int seconds,
    double z,
    int col, {
    required (double, double) solid,
    required (double, double) clear,
  }) {
    k.movable(
      '${name}Hand',
      Movable(
        _v(0, cy, 0),
        axis: _v(0, 0, -1),
        rest: turns * 2 * math.pi,
        info: {'hand': name, 'secondsPerTurn': seconds},
      ),
    );
    for (final ((len, w), inside) in [(solid, false), (clear, true)]) {
      k.box(
        w,
        len,
        0.002,
        inside || col != _ink ? col : 0xFF26242C,
        0,
        cy + len / 2 - (inside ? 0.015 : 0.013),
        z,
        group: '${name}Hand',
        inside: inside,
        solid: !inside,
      );
    }
  }

  hand(
    'hour',
    (10 + 10 / 60) / 12,
    12 * 3600,
    0.052,
    _ink,
    solid: (0.0815, 0.0085),
    clear: (0.075, 0.008),
  );
  hand(
    'minute',
    10 / 60,
    3600,
    0.055,
    _ink,
    solid: (0.12, 0.0085),
    clear: (0.11, 0.006),
  );
  hand(
    'second',
    38 / 60,
    60,
    0.058,
    _cellRed,
    solid: (0.128, 0.0032),
    clear: (0.12, 0.0025),
  );
  // (Its red middle, on the second hand.)
  _geo(
    k,
    _lathe([(0.0592, 0.0095), (0.0615, 0.0095), (0.0615, 0)], m, seg: 12),
    0xFFD8302A,
    group: 'secondHand',
    solid: true,
  );
  _geo(
    k,
    _lathe([(0.047, 0.007), (0.0605, 0.007), (0.0605, 0)], m),
    _cellRed,
    inside: true,
  );
  _bx(k, 0.062, 0.062, 0.022, _ink, 0, cy, 0.03, inside: true);
  for (final (x, y, r) in [(0.012, 0.01, 0.013), (-0.014, -0.008, 0.009)]) {
    _geo(
      k,
      _lathe([(0.041, r), (0.0435, r), (0.0435, 0)], _at(x, cy + y, 0)),
      _brass,
      inside: true,
    );
  }
  _geo(
    k,
    _lathe([
      (-0.026, 0),
      (-0.026, 0.0072),
      (0.026, 0.0072),
      (0.026, 0),
    ], _rightAt(0, cy - 0.043, 0.03)),
    _cellRed,
    inside: true,
  );
}

// ------------------------------------------------------------- mirrors

/// The round mirror: a fat rounded ring of brass round the glass.
void _mirrorRound(ShapeKit k) {
  const c = _mirrorRoundCols, cy = 1.5;
  final m = _at(0, cy, 0);
  _geo(
    k,
    _lathe(
      [
        (0.012, 0.0),
        (0.012, 0.3),
        (0.034, 0.3),
        (0.04, 0.29),
        (0.04, 0.275),
        (0.03, 0.268),
      ],
      m,
      seg: 28,
    ),
    c.body,
    tex: _ph('brass'),
  );
  _geo(
    k,
    _lathe(
      [(0.03, 0.268), (0.03, 0.18), (0.03, 0.09), (0.03, 0)],
      m,
      seg: 28,
      fitR: 0.268,
    ),
    _pic,
    tex: 'hm_mirror',
  );
}

/// An arch: a [w] wide outline from [y0] up to the arch's middle at
/// [cy] and round over the top, [nb] more points along the bottom, [ns]
/// up each side and [na] round the arch (counter-clockwise from the
/// bottom left).
List<_P> _arch(
  double w,
  double y0,
  double cy, {
  int nb = 3,
  int ns = 6,
  int na = 14,
}) {
  final r = w / 2;
  return [
    for (var i = 0; i <= nb; i++) (-r + w * i / (nb + 1), y0),
    for (var i = 0; i <= ns; i++) (r, y0 + (cy - y0) * i / (ns + 1)),
    for (var i = 0; i <= na; i++)
      (r * math.cos(math.pi * i / na), cy + r * math.sin(math.pi * i / na)),
    for (var i = 1; i <= ns; i++) (-r, cy - (cy - y0) * i / (ns + 1)),
  ];
}

/// The tall arched mirror: a lacquered frame round an arch-topped glass
/// with a gilt slip between them.
void _mirrorTall(ShapeKit k) {
  const c = _mirrorTallCols, cy = 1.6;
  final outer = _arch(0.56, 0.7, cy), inner = _arch(0.46, 0.75, cy);
  final slip = _arch(0.43, 0.765, cy);
  _geo(
    k,
    _frameZ(outer, inner, 0.012, 0.022, 0.045),
    c.body,
    tex: _ph('enamel'),
  );
  _geo(k, _frameZ(inner, slip, 0.022, 0.024, 0.03), c.trim!, tex: _ph('gold'));
  _geo(
    k,
    _slabZ(_dense(slip, 0.12), 0.024, 0.024, fit: true),
    _pic,
    tex: 'hm_mirror',
  );
}

// ------------------------------------------------------------- curtains

/// Curtains on a pole over a window: the pole on two brackets with ball
/// finials, a ring over each pleat, and two panels of cloth hanging in
/// folds to just below the sill (closed), or gathered to the sides in
/// tie-backs ([open]). Swap: the same cloth with a tonal print.
void _curtains(ShapeKit k, {required bool open}) {
  const c = _curtainCols;
  const py = 2.2, pz = 0.125, pr = 0.013, half = 0.72;
  const top = 2.175, bottom = 0.8;
  final brass = _ph('brass');
  _geo(
    k,
    _lathe([
      for (var i = 0; i <= 16; i++) (-half + half * i / 8, pr),
    ], _rightAt(0, py, pz)),
    c.body,
    tex: brass,
  );
  const ball = <_P>[
    (0, 0),
    (0, 0.016),
    (0.006, 0.022),
    (0.02, 0.028),
    (0.036, 0.025),
    (0.05, 0.013),
    (0.054, 0),
  ];
  for (final s in [-1.0, 1.0]) {
    _geo(
      k,
      _lathe(ball, _at(s * half, py, pz) * Matrix4.rotationY(s * math.pi / 2)),
      c.accent!,
      tex: _ph('plastic'),
    );
    _bx(
      k,
      0.022,
      0.03,
      0.1,
      c.body,
      s * 0.64,
      py,
      0.061,
      tex: brass,
      map: _phMap('brass'),
    );
    _bx(
      k,
      0.04,
      0.07,
      0.008,
      c.body,
      s * 0.64,
      py,
      0.014,
      tex: brass,
      map: _phMap('brass'),
    );
  }
  // The panels: (outer edge x, which way in).
  const folds = 6;
  final cloth = c.fabric!;
  for (final s in [-1.0, 1.0]) {
    final x0 = s * 0.7;
    double ease(double t) => t * t * (3 - 2 * t);
    double width(double y) {
      if (!open) return 0.696;
      const tie = 1.3;
      if (y >= tie) return 0.3 + (0.14 - 0.3) * ease((top - y) / (top - tie));
      final t = ((tie - y) / (tie - bottom)).clamp(0.0, 1.0);
      return 0.14 + (0.32 - 0.14) * (1 - (1 - t) * (1 - t));
    }

    double amp(double y) {
      final d = top - y;
      final heading = d < 0.12 ? ease(d / 0.12) : 1.0;
      final base = open
          ? 0.034 + 0.008 * math.exp(-math.pow((y - 1.3) / 0.25, 2))
          : 0.024 + 0.01 * (d / (top - bottom));
      return 0.01 + (base - 0.01) * heading;
    }

    final n = open ? 4 : folds;
    Vector3 at(double u, double v) {
      final y = top - (top - bottom) * v;
      final x = x0 - s * u * width(y);
      return _v(x, y, pz + amp(y) * math.sin(2 * math.pi * n * u));
    }

    _geo(
      k,
      _sheet(at, n * 4, 12, open ? 0.3 : 0.7, top - bottom),
      cloth,
      tex: 'hm_cloth',
      alt: 'hm_clothPrint',
    );
    // A ring over each pleat's crown (its part behind the pole, which
    // only the wall sees, left out: it would sort against the pole).
    for (var i = 0; i < n; i++) {
      final p = at((i + 0.25) / n, 0);
      _geo(
        k,
        _tube(
          [
            for (var j = 0; j <= 9; j++)
              () {
                final a = (-35 + 230 * j / 9) * math.pi / 180;
                return _v(
                  p.x,
                  py + 0.021 * math.cos(a),
                  pz + 0.021 * math.sin(a),
                );
              }(),
          ],
          0.0025,
          sides: 4,
        ),
        c.body,
      );
    }
    if (open) {
      // The tie-back round the gathered cloth, on its hook.
      final mid = x0 - s * 0.07;
      _geo(
        k,
        _tube(
          _loop([
            for (var j = 0; j < 16; j++)
              _v(
                mid + 0.088 * math.cos(2 * math.pi * j / 16),
                1.3 + 0.012 * math.sin(4 * math.pi * j / 16),
                pz + 0.054 * math.sin(2 * math.pi * j / 16),
              ),
          ]),
          0.007,
          sides: 5,
          caps: false,
        ),
        c.accent!,
        tex: 'hm_cloth',
      );
      _bx(
        k,
        0.016,
        0.016,
        0.055,
        c.body,
        x0 + s * 0.012,
        1.3,
        0.0375,
        tex: brass,
        map: _phMap('brass'),
      );
    }
  }
}

// ----------------------------------------------------------------- fans

/// A fan blade along +x from the hub ([s]: its size), in the xy plane.
List<_P> _blade(double s) => [
  for (final (x, y) in const [
    (0.031, -0.016),
    (0.06, -0.036),
    (0.12, -0.054),
    (0.16, -0.046),
    (0.176, -0.016),
    (0.172, 0.018),
    (0.15, 0.04),
    (0.1, 0.046),
    (0.05, 0.03),
    (0.031, 0.014),
  ])
    (x * s, y * s),
];

/// Wire rings and spokes of a fan's cage (a dish from radius [r0] at
/// [z0] to the rim [r1] at [z1]), round ([cx], [cy]).
AgGeo _cage(
  double cx,
  double cy,
  double r0,
  double z0,
  double r1,
  double z1,
  List<double> rings, {
  int spokes = 12,
  double ringOut = 0.0035,
}) {
  final g = AgGeo();
  double zAt(double r) =>
      z1 + (z0 - z1) * math.sin((r1 - r) / (r1 - r0) * math.pi / 2);
  for (var i = 0; i < spokes; i++) {
    final a = 2 * math.pi * (i + 0.5) / spokes;
    final path = [
      for (var j = 0; j <= 5; j++)
        () {
          final r = r1 - (r1 - r0) * j / 5;
          return _v(cx + r * math.cos(a), cy + r * math.sin(a), zAt(r));
        }(),
    ];
    g.tris.addAll(_tube(path, 0.0016, sides: 4).tris);
  }
  for (final r in rings) {
    g.tris.addAll(
      _tube(
        _loop(_circleXY(cx, cy, zAt(r) + ringOut, r, 28)),
        0.0016,
        sides: 4,
        caps: false,
      ).tris,
    );
  }
  return g;
}

/// The pedestal fan: a weighted round base with piano keys, a chrome
/// pole through a collar, the motor housing with its tilt knob, three
/// blades on a hub inside a wire cage with a badge. Clear: the base
/// shows its weight, the housing its windings and shaft, and the blades
/// are see-through.
void _fanPedestal(ShapeKit k) {
  const c = _fanCols, hy = 1.03, hz = 0.07;
  final plastic = _ph('plastic'), chrome = _ph('silver_chrome');
  _geo(
    k,
    _lathe(
      [
        (0, 0.17),
        (0.022, 0.168),
        (0.036, 0.155),
        (0.044, 0.13),
        (0.046, 0.09),
        (0.046, 0.045),
        (0.046, 0),
      ],
      _upAt(0, 0, 0),
      seg: 20,
    ),
    c.body,
    tex: plastic,
  );
  for (final x in [-0.028, 0.0, 0.028]) {
    _bx(
      k,
      0.022,
      0.012,
      0.03,
      c.accent!,
      x,
      0.054,
      0.055,
      tex: plastic,
      map: _phMap('plastic'),
    );
  }
  _geo(
    k,
    _lathe([(0.006, 0.12), (0.03, 0.12), (0.03, 0)], _upAt(0, 0, 0), seg: 16),
    _darkMetal,
    inside: true,
  );
  _geo(
    k,
    _lathe([(0.046, 0.017), (0.37, 0.017), (0.69, 0.017)], _upAt(0, 0, 0)),
    c.metal!,
    tex: chrome,
  );
  _geo(
    k,
    _lathe([
      (0.69, 0),
      (0.69, 0.024),
      (0.735, 0.024),
      (0.735, 0),
    ], _upAt(0, 0, 0)),
    c.body,
    tex: plastic,
  );
  _geo(
    k,
    _lathe([(0.735, 0.012), (0.85, 0.012), (0.975, 0.012)], _upAt(0, 0, 0)),
    c.metal!,
    tex: chrome,
  );
  // (The head sits forward of the pole: the pole meets the housing's
  // middle, behind the cage.)
  final m = _at(0, hy, hz);
  _geo(
    k,
    _lathe(
      [
        (-0.135, 0),
        (-0.135, 0.035),
        (-0.125, 0.055),
        (-0.1, 0.068),
        (-0.04, 0.07),
        (-0.015, 0.062),
        (0.0, 0.045),
        (0.0, 0),
      ],
      m,
      seg: 16,
    ),
    c.body,
    tex: plastic,
  );
  _geo(
    k,
    _lathe([
      (0, 0.012),
      (0.024, 0.012),
      (0.024, 0),
    ], _upAt(0, hy + 0.066, hz - 0.075)),
    c.accent!,
    tex: plastic,
  );
  // Inside the housing: the windings and the shaft.
  _geo(
    k,
    _lathe(
      [
        (-0.11, 0.03),
        (-0.11, 0.05),
        (-0.035, 0.05),
        (-0.035, 0.03),
        (-0.11, 0.03),
      ],
      m,
      seg: 14,
    ),
    _copper,
    inside: true,
  );
  _geo(
    k,
    _lathe([(-0.12, 0), (-0.12, 0.006), (0.0, 0.006)], m, seg: 8),
    _darkMetal,
    inside: true,
  );
  _geo(k, _lathe([(0.0, 0.006), (0.032, 0.006)], m, seg: 8), c.metal!);
  // The hub and blades.
  _geo(
    k,
    _lathe(
      [(0.03, 0), (0.03, 0.03), (0.045, 0.03), (0.055, 0.02), (0.058, 0)],
      m,
      seg: 14,
    ),
    c.trim!,
    tex: plastic,
  );
  for (var i = 0; i < 3; i++) {
    _geo(
      k,
      _slabZ(
        _blade(1),
        0.042,
        0.046,
        back: true,
      ).moved(m * Matrix4.rotationZ(2 * math.pi * i / 3 + 0.3)),
      c.trim!,
      tex: plastic,
    );
  }
  // The cage: its rim band, front dish, back dish, and the badge.
  _geo(
    k,
    _lathe(
      [
        (0.045, 0.195),
        (0.045, 0.2),
        (0.055, 0.2),
        (0.055, 0.195),
        (0.045, 0.195),
      ],
      m,
      seg: 28,
    ),
    c.metal!,
    tex: chrome,
  );
  _geo(
    k,
    _cage(0, hy, 0.045, 0.112, 0.197, 0.055, [0.1, 0.155]).moved(_at(0, 0, hz)),
    c.metal!,
  );
  _geo(
    k,
    _cage(
      0,
      hy,
      0.07,
      -0.03,
      0.197,
      0.045,
      [0.15],
      ringOut: -0.0035,
      spokes: 8,
    ).moved(_at(0, 0, hz)),
    c.metal!,
  );
  _geo(
    k,
    _lathe(
      [(0.11, 0), (0.11, 0.048), (0.118, 0.046), (0.12, 0.03), (0.12, 0)],
      m,
      seg: 16,
    ),
    c.accent!,
    tex: plastic,
  );
}

/// The box fan: a square frame with rounded corners on two feet, a wire
/// grille front and back, five blades on a hub before the motor, a
/// speed dial on its side and a carry handle on top.
void _fanBox(ShapeKit k) {
  const c = _boxFanCols, cy = 0.29;
  final plastic = _ph('plastic'), pm = _phMap('plastic');
  final outer = _rrN(0, cy, 0.5, 0.5, 0.045, nx: 3, ny: 3);
  final inner = _rrN(0, cy, 0.42, 0.42, 0.03, nx: 3, ny: 3);
  final frame = _frameZ(outer, inner, -0.06, -0.06, 0.06);
  // (Its back face: the same ring facing back.)
  for (var i = 0; i < outer.length; i++) {
    final a = outer[i], b = outer[(i + 1) % outer.length];
    final p = inner[(i + 1) % inner.length], q = inner[i];
    frame.quad(
      _v(a.$1, a.$2, -0.06),
      _v(b.$1, b.$2, -0.06),
      _v(p.$1, p.$2, -0.06),
      _v(q.$1, q.$2, -0.06),
      (a.$1 / 0.4, a.$2 / 0.4),
      (b.$1 / 0.4, b.$2 / 0.4),
      (p.$1 / 0.4, p.$2 / 0.4),
      (q.$1 / 0.4, q.$2 / 0.4),
      _v(0, 0, -1),
    );
  }
  _geo(k, frame, c.body, tex: plastic);
  for (final x in [-0.16, 0.16]) {
    _bx(k, 0.07, 0.04, 0.22, c.accent!, x, 0.02, 0, tex: plastic, map: pm);
  }
  // The grilles: upright bars in front of the level ones (4 mm apart).
  for (final (zv, zh) in [(0.045, 0.041), (-0.045, -0.041)]) {
    for (var i = 0; i < 10; i++) {
      final o = -0.18 + 0.04 * i;
      _bx(k, 0.004, 0.42, 0.004, c.metal!, o, cy, zv);
      _bx(k, 0.42, 0.004, 0.004, c.metal!, 0, cy + o, zh);
    }
  }
  final m = _at(0, cy, 0);
  _geo(
    k,
    _lathe(
      [(-0.037, 0), (-0.037, 0.06), (-0.008, 0.06), (-0.008, 0)],
      m,
      seg: 16,
    ),
    0xFF2A2A30,
  );
  _geo(
    k,
    _lathe(
      [(-0.008, 0), (-0.008, 0.035), (0.012, 0.035), (0.02, 0.02), (0.022, 0)],
      m,
      seg: 14,
    ),
    c.trim!,
    tex: plastic,
  );
  for (var i = 0; i < 5; i++) {
    _geo(
      k,
      _slabZ(
        _blade(1.06),
        -0.002,
        0.002,
        back: true,
      ).moved(m * Matrix4.rotationZ(2 * math.pi * i / 5)),
      c.trim!,
      tex: plastic,
    );
  }
  _geo(
    k,
    _lathe(
      [(0, 0.019), (0.016, 0.019), (0.02, 0.014), (0.02, 0)],
      _rightAt(0.25, cy + 0.15, 0),
      seg: 12,
    ),
    c.accent!,
    tex: plastic,
  );
  _geo(
    k,
    _tube(
      _smooth([
        _v(-0.09, cy + 0.25, 0),
        _v(-0.08, cy + 0.275, 0),
        _v(0, cy + 0.285, 0),
        _v(0.08, cy + 0.275, 0),
        _v(0.09, cy + 0.25, 0),
      ]),
      0.008,
      sides: 6,
    ),
    c.body,
    tex: plastic,
  );
}

// ------------------------------------------------------------- radiator

/// The panel radiator: a pressed steel panel with its convector grille
/// on top and end covers, on two wall brackets; a pipe out of each lower
/// end to its valve (a thermostatic head on the left, a lockshield cap on
/// the right) and down through a floor collar.
void _radiator(ShapeKit k) {
  const c = _radCols, pz = -0.18;
  final enamel = _ph('enamel'), em = _phMap('enamel');
  final chrome = _ph('silver_chrome');
  _bx(k, 0.82, 0.55, 0.06, c.body, 0, 0.425, pz, tex: 'hm_ribs', map: _map32);
  _bx(k, 0.8, 0.004, 0.05, c.body, 0, 0.702, pz, tex: 'hm_slots', map: _map32);
  for (final s in [-1.0, 1.0]) {
    _bx(
      k,
      0.012,
      0.56,
      0.066,
      c.body,
      s * 0.416,
      0.425,
      pz,
      tex: enamel,
      map: em,
    );
    _bx(k, 0.03, 0.06, 0.04, 0xFF8A8C90, s * 0.3, 0.62, -0.23);
    // The pipe: out of the end, into the valve, down to the floor.
    _geo(
      k,
      _tube([_v(s * 0.422, 0.2, pz), _v(s * 0.458, 0.2, pz)], 0.008, sides: 8),
      c.metal!,
      tex: chrome,
    );
    _geo(
      k,
      _tube(
        [
          _v(s * 0.47, 0.18, pz),
          _v(s * 0.47, 0.09, pz),
          _v(s * 0.47, 0.004, pz),
        ],
        0.008,
        sides: 8,
        capStart: false,
      ),
      c.metal!,
      tex: chrome,
    );
    _geo(
      k,
      _lathe(
        [(0.17, 0), (0.17, 0.015), (0.23, 0.015), (0.23, 0)],
        _upAt(s * 0.47, 0, pz),
        seg: 10,
      ),
      c.metal!,
      tex: chrome,
    );
    _geo(
      k,
      _lathe(
        [(0, 0.022), (0.004, 0.02), (0.004, 0)],
        _upAt(s * 0.47, 0, pz),
        seg: 12,
      ),
      c.metal!,
      tex: chrome,
    );
  }
  // The thermostatic head and the lockshield cap.
  _geo(
    k,
    _lathe(
      [
        (0.23, 0),
        (0.23, 0.02),
        (0.24, 0.024),
        (0.29, 0.024),
        (0.3, 0.018),
        (0.3, 0),
      ],
      _upAt(-0.47, 0, pz),
      seg: 14,
    ),
    c.accent!,
    tex: 'hm_ribs',
  );
  _geo(
    k,
    _lathe(
      [(0.23, 0), (0.23, 0.014), (0.248, 0.012), (0.25, 0)],
      _upAt(0.47, 0, pz),
      seg: 10,
    ),
    c.accent!,
    tex: _ph('plastic'),
  );
}

// ----------------------------------------------------------- furniture

/// The nightstand: a veneered carcass on a set-back plinth, an open
/// shelf, and a painted drawer front (3 mm proud) with a round knob; the
/// drawer slides out.
void _nightstand(ShapeKit k) {
  const c = _standCols;
  void wood(
    double w,
    double h,
    double d,
    double x,
    double y,
    double z, {
    bool up = false,
    String group = 'body',
  }) => _bx(
    k,
    w,
    h,
    d,
    c.body,
    x,
    y,
    z,
    tex: 'hm_wood',
    map: _woodMap,
    grainUp: up,
    cut: true,
    group: group,
  );
  wood(0.46, 0.025, 0.4, 0, 0.5475, 0);
  for (final x in [-0.21, 0.21]) {
    wood(0.02, 0.5, 0.38, x, 0.285, 0, up: true);
  }
  wood(0.4, 0.035, 0.33, 0, 0.0175, -0.015);
  wood(0.4, 0.02, 0.38, 0, 0.045, 0);
  wood(0.4, 0.48, 0.012, 0, 0.295, -0.184);
  wood(0.4, 0.018, 0.368, 0, 0.345, 0.006);
  k.movable(
    'drawer',
    Movable(Vector3(0, 0.4445, 0.19), slide: Vector3(0, 0, 0.25)),
  );
  _bx(
    k,
    0.412,
    0.172,
    0.02,
    c.trim!,
    0,
    0.4445,
    0.183,
    tex: _ph('enamel'),
    map: _phMap('enamel'),
    group: 'drawer',
  );
  wood(0.37, 0.13, 0.33, 0, 0.43, -0.004, group: 'drawer');
  _geo(
    k,
    _lathe([
      (0, 0.012),
      (0.008, 0.01),
      (0.018, 0.016),
      (0.026, 0.014),
      (0.028, 0),
    ], _at(0, 0.4445, 0.193)),
    c.accent!,
    tex: _ph('enamel'),
    group: 'drawer',
  );
}

/// The dresser: a carcass on a set-back plinth, two small drawers over
/// two wide ones (fronts 3 mm proud, rails behind the gaps), bar
/// handles on posts; the top left drawer slides out.
void _dresser(ShapeKit k) {
  const c = _dresserCols;
  final brass = _ph('brass'), bm = _phMap('brass');
  void ash(
    double w,
    double h,
    double d,
    int col,
    double x,
    double y,
    double z, {
    bool up = false,
    bool cut = false,
    String group = 'body',
  }) => _bx(
    k,
    w,
    h,
    d,
    col,
    x,
    y,
    z,
    tex: 'hm_ash',
    map: _map32,
    grainUp: up,
    cut: cut,
    group: group,
  );
  ash(0.98, 0.03, 0.46, c.body, 0, 0.785, 0);
  for (final x in [-0.469, 0.469]) {
    ash(0.022, 0.735, 0.44, c.body, x, 0.4025, 0, up: true);
  }
  ash(0.916, 0.035, 0.4, c.body, 0, 0.0175, -0.02);
  ash(0.916, 0.02, 0.44, c.body, 0, 0.045, 0);
  ash(0.916, 0.715, 0.012, c.body, 0, 0.4125, -0.214);
  for (final y in [0.2915, 0.5275]) {
    ash(0.916, 0.02, 0.02, c.body, 0, y, 0.193);
  }
  ash(0.02, 0.2325, 0.02, c.body, 0, 0.65375, 0.193);
  void handle(double x, double y, double len, String group) {
    _bx(
      k,
      len,
      0.012,
      0.012,
      c.accent!,
      x,
      y,
      0.243,
      tex: brass,
      map: bm,
      group: group,
    );
    for (final s in [-1.0, 1.0]) {
      _bx(
        k,
        0.01,
        0.01,
        0.016,
        c.accent!,
        x + s * (len / 2 - 0.012),
        y,
        0.231,
        tex: brass,
        map: bm,
        group: group,
      );
    }
  }

  k.movable(
    'drawer',
    Movable(Vector3(-0.235, 0.6485, 0.22), slide: Vector3(0, 0, 0.28)),
  );
  for (final s in [-1.0, 1.0]) {
    final g = s < 0 ? 'drawer' : 'body';
    ash(0.4665, 0.239, 0.018, c.trim!, s * 0.23475, 0.6485, 0.214, group: g);
    handle(s * 0.23475, 0.6485, 0.12, g);
  }
  ash(0.42, 0.2, 0.38, c.body, -0.233, 0.643, 0.01, group: 'drawer');
  for (final y in [0.1735, 0.4095]) {
    ash(0.936, 0.233, 0.018, c.trim!, 0, y, 0.214);
    handle(0, y, 0.2, 'body');
  }
}

// ----------------------------------------------------------------- bath

/// The bath: one moulded shell (its outside walls, a rounded top edge,
/// the rim, a basin sloping more at the head end, its flat bottom) with
/// a moulded front panel, a plug, a mixer spout and two pillar taps at
/// the foot.
void _bathtub(ShapeKit k) {
  const c = _bathCols;
  final acrylic = _ph('acrylic'), chrome = _ph('silver_chrome');
  List<_P> rr(double cx, double w, double h, double r) =>
      _rrN(cx, 0, w, h, r, seg: 3, nx: 7, ny: 3);
  final o = rr(0, 1.7, 0.75, 0.03);
  final edge = rr(0, 1.676, 0.726, 0.018);
  final rim = rr(-0.03, 1.48, 0.56, 0.2);
  final floor = rr(0.04, 1.2, 0.42, 0.16);
  _geo(
    k,
    _loftY([(o, 0), (o, 0.18), (o, 0.36), (o, 0.535), (edge, 0.55)]),
    c.body,
    tex: acrylic,
  );
  _geo(k, _ringY(edge, rim, 0.55), c.body, tex: acrylic);
  List<_P> lerp(double t) => [
    for (var i = 0; i < rim.length; i++)
      (
        rim[i].$1 + (floor[i].$1 - rim[i].$1) * t,
        rim[i].$2 + (floor[i].$2 - rim[i].$2) * t,
      ),
  ];
  const ys = [0.55, 0.53, 0.44, 0.34, 0.24, 0.16, 0.12];
  _geo(
    k,
    _loftY([
      for (final y in ys)
        (lerp(math.pow((0.55 - y) / 0.43, 1.4).toDouble()), y),
    ], inward: true),
    c.body,
    tex: acrylic,
  );
  _geo(k, _flatY(floor, 0.12), c.body, tex: acrylic);
  _bx(
    k,
    1.6,
    0.46,
    0.004,
    c.body,
    0,
    0.26,
    0.377,
    tex: 'hm_bathPanel',
    map: const TexMap(1.6, 0.46, u0: -0.8, v0: 0.23),
  );
  _geo(
    k,
    _lathe(
      [(0.1222, 0.024), (0.1242, 0.022), (0.1242, 0)],
      _upAt(0.5, 0, 0),
      seg: 12,
    ),
    c.metal!,
    tex: chrome,
  );
  // The taps.
  const tx = 0.775;
  _geo(
    k,
    _lathe(
      [(0.55, 0.022), (0.59, 0.02), (0.6, 0.012), (0.6, 0)],
      _upAt(tx, 0, 0),
      seg: 12,
    ),
    c.metal!,
    tex: chrome,
  );
  _geo(
    k,
    _tube(
      _smooth([
        _v(tx, 0.585, 0),
        _v(tx - 0.012, 0.607, 0),
        _v(tx - 0.045, 0.612, 0),
        _v(tx - 0.075, 0.598, 0),
        _v(tx - 0.088, 0.578, 0),
      ], n: 3),
      0.009,
      sides: 8,
      capStart: false,
    ),
    c.metal!,
    tex: chrome,
  );
  for (final z in [-0.13, 0.13]) {
    _geo(
      k,
      _lathe([(0.55, 0.016), (0.598, 0.014)], _upAt(tx, 0, z), seg: 10),
      c.metal!,
      tex: chrome,
    );
    _geo(
      k,
      _lathe(
        [(0.598, 0), (0.598, 0.028), (0.615, 0.03), (0.626, 0.024), (0.628, 0)],
        _upAt(tx, 0, z),
        seg: 12,
      ),
      c.accent!,
      tex: _ph('enamel'),
    );
  }
}

// ------------------------------------------------------------ microwave

/// The microwave: a sheet-steel case on rubber feet, a door with its
/// window (the swap: cooking, lamp on, a bowl on the dish) and pull bar,
/// a control panel (clock, keypad, timer dial), vents on top and side.
void _microwave(ShapeKit k) {
  const c = _microCols;
  final enamel = _ph('enamel'), em = _phMap('enamel');
  _bx(k, 0.46, 0.26, 0.32, c.body, 0, 0.14, -0.01, tex: enamel, map: em);
  for (final x in [-0.19, 0.19]) {
    for (final z in [-0.12, 0.12]) {
      _bx(
        k,
        0.03,
        0.01,
        0.03,
        _rubberC,
        x,
        0.005,
        z,
        tex: _ph('rubber'),
        map: _phMap('rubber'),
      );
    }
  }
  _bx(
    k,
    0.32,
    0.236,
    0.012,
    c.trim!,
    -0.065,
    0.14,
    0.156,
    tex: _ph('plastic'),
    map: _phMap('plastic'),
  );
  _bx(
    k,
    0.22,
    0.14,
    0.003,
    _pic,
    -0.075,
    0.145,
    0.1635,
    tex: 'hm_microWin',
    alt: 'hm_microWinLit',
    map: const TexMap(0.22, 0.14, u0: -0.11, v0: 0.07),
  );
  _bx(
    k,
    0.016,
    0.18,
    0.018,
    c.accent!,
    0.07,
    0.14,
    0.171,
    tex: _ph('silver_chrome'),
    map: _phMap('silver_chrome'),
  );
  _bx(
    k,
    0.122,
    0.236,
    0.005,
    _pic,
    0.163,
    0.14,
    0.1525,
    tex: 'hm_microPanel',
    alt: 'hm_microPanelCook',
    map: const TexMap(0.122, 0.236, u0: -0.061, v0: 0.118),
  );
  _geo(
    k,
    _lathe(
      [(0.155, 0.021), (0.168, 0.021), (0.172, 0.017), (0.172, 0)],
      _at(0.1605, 0.0515, 0),
      seg: 12,
    ),
    c.accent!,
    tex: _ph('silver_chrome'),
  );
  _bx(
    k,
    0.12,
    0.003,
    0.12,
    c.body,
    0.15,
    0.2715,
    -0.05,
    tex: 'hm_slots',
    map: _map32,
  );
  _bx(
    k,
    0.003,
    0.08,
    0.16,
    c.body,
    0.2315,
    0.18,
    -0.05,
    tex: 'hm_slots',
    map: _map32,
  );
}
