part of 'cleartech_objects.dart';

// The mouse, the word processor, the computer, the controllers, the
// cassette player and the speakers.

/// [g]'s points moved by [f] (each keeps its picture).
AgGeo _bend(AgGeo g, Vector3 Function(Vector3) f) {
  final out = AgGeo();
  for (final (a, b, c, ua, ub, uc) in g.tris) {
    out.tris.add((f(a), f(b), f(c), ua, ub, uc));
  }
  return out;
}

/// [g]'s pictures laid from above over x [x0]..[x1] and z [z0]..[z1].
AgGeo _fromAbove(AgGeo g, double x0, double x1, double z0, double z1) {
  final out = AgGeo();
  AgP uv(Vector3 p) => ((p.x - x0) / (x1 - x0), (p.z - z0) / (z1 - z0));
  for (final (a, b, c, _, _, _) in g.tris) {
    out.tris.add((a, b, c, uv(a), uv(b), uv(c)));
  }
  return out;
}

// --------------------------------------------------------------- mouse

/// The mouse's outline from above (x, and -z: its front at -y).
List<_P> _mouseOutline() => [
  for (var k = 0; k < 24; k++)
    () {
      final a = 2 * math.pi * k / 24;
      final c = math.cos(a), s = math.sin(a);
      final rx = s > 0 ? 0.031 : 0.0275;
      return (
        rx * c.sign * math.pow(c.abs(), 0.75),
        0.055 * s.sign * math.pow(s.abs(), 0.85),
      );
    }(),
];

/// The computer mouse: a two-button ball mouse, lower at its front, its
/// cable out of its nose curling away. Clear: the ball and its two
/// rollers with their slotted wheels, the board and the two switches.
void _mouse(ShapeKit k) {
  const c = _mouseCols;
  final o = _mouseOutline();
  final rings = [
    (o, 0.0),
    (o, 0.012),
    (_scaled(o, 0.86, dy: 0.006), 0.024),
    (_scaled(o, 0.6, dy: 0.01), 0.032),
    (_scaled(o, 0.3, dy: 0.012), 0.0355),
  ];
  // (Lower toward the front: three quarters as tall at its nose.)
  Vector3 lower(Vector3 p) =>
      _v(p.x, p.y * (0.75 + 0.25 * (0.055 - p.z) / 0.11), p.z);
  final up = _upAt(0, 0, 0);
  final shellGeo = _fromAbove(
    _bend(_loft(rings).moved(up), lower),
    -0.031,
    0.031,
    -0.055,
    0.055,
  );
  final ps = <_Pc>[
    _Pc(shellGeo, _Look(c.body, tex: 'ct_mouseTop')),
    _Pc(
      _tube(
        [_v(0, 0.0048, 0.0551), _v(0, 0.0048, 0.064)],
        0.0032,
        capStart: false,
      ),
      _Look(c.accent),
    ),
    _Pc(
      _tube(
        _smooth([
          _v(0, 0.0048, 0.064),
          _v(0, 0.0035, 0.078),
          _v(0.015, 0.002, 0.098),
          _v(0.05, 0.002, 0.108),
          _v(0.075, 0.002, 0.09),
          _v(0.085, 0.002, 0.06),
        ]),
        0.0018,
        capStart: false,
      ),
      _Look(c.accent),
    ),
    // Inside.
    _clearBottom(o, c),
    _Pc(
      agLathe([
        for (var i = 0; i <= 8; i++)
          (
            -0.011 * math.cos(math.pi * i / 8),
            0.011 * math.sin(math.pi * i / 8),
          ),
      ], seg: 12).moved(_upAt(0, 0.0115, -0.012)),
      const _Look(0xFF5A5866, inside: true),
    ),
    _Pc(
      _cyl(0.0025, -0.024, 0.0).moved(_at(0.0145, 0.0115, 0)),
      const _Look(_metal, inside: true),
    ),
    _Pc(
      _cyl(0.0025, 0, 0.021).moved(_rightAt(-0.012, 0.0115, -0.0265)),
      const _Look(_metal, inside: true),
    ),
    _Pc(
      _cyl(0.0055, 0.0012, 0.0024).moved(_at(0.0145, 0.0115, 0)),
      const _Look(_capDark, inside: true),
    ),
    _Pc(
      _cyl(0.0055, -0.0024, -0.0012).moved(_rightAt(-0.012, 0.0115, -0.0265)),
      const _Look(_capDark, inside: true),
    ),
    ..._moved([
      ..._board(
        _rr(0, -0.03, 0.04, 0.038, 0.004),
        0.003,
        chips: const [(0.0, -0.02, 0.01, 0.008)],
      ),
      for (final x in [-0.011, 0.011])
        _Pc(
          _prism(_rr(x, -0.034, 0.008, 0.006, 0.0006, seg: 1), 0.0045, 0.0085),
          const _Look(_whitePart, inside: true),
        ),
    ], up),
  ];
  _add(k, ps, Matrix4.rotationY(-0.4));
}

// ------------------------------------------------------ word processor

/// Keys on a slope: rows of (key width in pitches, atlas col, atlas row)
/// centred across, [pitch] apart, the first row at [y0] going down.
List<(double, double, double, double, int, int, double)> _keyRows(
  List<List<(double, int, int)>> rows,
  double pitch,
  double y0,
) => [
  for (final (r, row) in rows.indexed)
    ...() {
      final total = row.fold(0.0, (s, k) => s + k.$1);
      var x = -total * pitch / 2;
      return [
        for (final (w, col, arow) in row)
          () {
            final cx = x + w * pitch / 2;
            x += w * pitch;
            return (
              cx,
              y0 - r * pitch,
              w * pitch - pitch * 0.12,
              pitch * 0.86,
              col,
              arow,
              1.0,
            );
          }(),
      ];
    }(),
];

/// A whole keyboard's rows (numbers, three rows of letters, the space
/// bar's row); blank keys from the picture's last row.
List<List<(double, int, int)>> _keyboard() => [
  [for (var c = 0; c < 11; c++) (1.0, c, 0), (1.8, 11, 4)],
  [(1.4, 0, 4), for (var c = 0; c < 10; c++) (1.0, c, 1), (1.4, 1, 4)],
  [(1.7, 2, 4), for (var c = 0; c < 10; c++) (1.0, c, 2), (1.7, 3, 4)],
  [(2.2, 4, 4), for (var c = 0; c < 10; c++) (1.0, c, 3), (2.2, 5, 4)],
  [(1.2, 6, 4), (1.2, 7, 4), (6.5, 8, 4), (1.2, 9, 4), (1.2, 10, 4)],
];

/// A slope's frame along a (z, y) profile's edge from [a] to [b]:
/// across x, up it toward [b], out of it; [frame] at a point [along] it
/// from its middle and [off] out.
Matrix4 Function(double along, double off) _slope(_P a, _P b) {
  final s0 = _v(0, a.$2, a.$1), s1 = _v(0, b.$2, b.$1);
  final up = (s1 - s0)..normalize();
  final mid = (s0 + s1) * 0.5;
  final nrm = _v(1, 0, 0).cross(up);
  return (along, off) => _frame(mid + up * along + nrm * off, _v(1, 0, 0), up);
}

/// The portable word processor: a slim wedge, a whole keyboard on its
/// slope, a wide LCD of four... three lines in a raised strip behind.
/// Clear: the board, four cells under the LCD, the LCD's module.
void _wordPro(ShapeKit k) {
  const c = _wpCols;
  final shell = _shellOf(c);
  const hx = 0.16;
  const prof = <_P>[
    (-0.065, 0),
    (0.065, 0),
    (0.065, 0.012),
    (0.06, 0.017),
    (-0.062, 0.03),
    (-0.065, 0.027),
  ];
  final onSlope = _slope(prof[3], prof[4]);
  // The LCD strip's profile in the slope's frame: (out, up the slope).
  const strip = <_P>[
    (0, 0.022),
    (0, 0.0605),
    (0.022, 0.0605),
    (0.028, 0.054),
    (0.028, 0.031),
  ];
  // Its face, from its foot up to its top's front.
  final face = _frame(
    _v(0, 0.0265, 0.014),
    _v(1, 0, 0),
    _v(0, 0.009, 0.028)..normalize(),
  );
  final ps = <_Pc>[
    _Pc(_alongX(prof, -hx, hx, skip: {0}), shell),
    ..._moved([
      _Pc(_alongX(strip, -0.15, 0.15, skip: {0}), shell),
      ..._keys(
        _keyRows(_keyboard(), 0.0152, 0.0095),
        0,
        0.004,
        13,
        5,
        _Look(c.trim, tex: 'ct_kbd'),
      ),
      ..._moved([
        ..._screen(
          _rr(0, 0, 0.204, 0.025, 0.003),
          _rr(0, 0, 0.19, 0.019, 0.0015),
          0,
          const _Look(_ink),
          const _Look(_pic, tex: 'ct_wpDiary', alt: 'ct_wpList'),
        ),
        _Pc(
          _prism(_rr(0, 0, 0.19, 0.02, 0.001), -0.009, -0.0025, back: true),
          const _Look(_glassDark, inside: true),
        ),
      ], face),
      _button(_circle(0.135, 0.016, 0.003, seg: 8), 0, 0.0015, _Look(c.accent)),
    ], onSlope(0, 0)),
    // Inside.
    ..._moved([
      ..._board(
        _rr(0, -0.012, 0.28, 0.07, 0.004),
        0.003,
        chips: const [
          (-0.08, -0.01, 0.018, 0.014),
          (-0.04, -0.02, 0.012, 0.01),
          (0.05, -0.005, 0.02, 0.012),
          (0.09, -0.025, 0.01, 0.008),
        ],
      ),
    ], _upAt(0, 0, 0)),
    for (final x in [-0.105, -0.052, 0.001, 0.054])
      ..._moved(_cell(0.007, 0, 0.05), _rightAt(x, 0.0145, -0.045)),
    _clearBottom(_rr(0, 0, hx * 2, 0.13, 0.002, seg: 1), c),
  ];
  _add(k, ps, Matrix4.rotationY(0.15));
}

// ------------------------------------------------------------ computer

/// The all-in-one computer: a rounded front with the screen bulged in
/// its bezel, grilles, a disc slot and a button; its back swelling round
/// behind; a foot under it; a keyboard in front on its cable. Clear: the
/// picture tube, the board with the disc drive, power box and
/// capacitors; the keyboard's board.
void _allInOne(ShapeKit k) {
  const c = _pcCols;
  final shell = _shellOf(c), rubber = _rubberOf(c);
  const zf = 0.1, zm = 0.02, cy = 0.195, sy = 0.215;
  final o = _rr(0, cy, 0.30, 0.31, 0.03, seg: 4);
  List<_P> round(double s, double t, double dy) => [
    for (final (x, y) in o)
      () {
        final a = math.atan2(y - cy, x);
        final rx = x * s, ry = (y - cy) * s;
        final r = 0.16 * s;
        return (
          rx * (1 - t) + r * math.cos(a) * t,
          cy + dy + ry * (1 - t) + r * math.sin(a) * t,
        );
      }(),
  ];
  final rings = [
    (o, zm),
    (round(0.96, 0.25, 0.004), -0.04),
    (round(0.84, 0.55, 0.008), -0.11),
    (round(0.64, 0.8, 0.01), -0.17),
    (round(0.36, 1, 0.012), -0.205),
  ];
  final inner = _rr(0, sy, 0.214, 0.164, 0.012, seg: 3);
  final ps = <_Pc>[
    _Pc(_prism(o, zm, zf, bevel: 0.008), shell),
    _Pc(_loft(rings), shell),
    ..._screen(
      _rr(0, sy, 0.24, 0.19, 0.016, seg: 3),
      inner,
      zf,
      _Look(c.accent),
      const _Look(_pic, tex: 'ct_pcDesk', alt: 'ct_pcGame'),
      h: 0.006,
      bulge: 0.005,
    ),
    _plate(_rr(0, 0.057, 0.1, 0.006, 0.002), zf, 0.0015, const _Look(_chip)),
    for (final x in [-0.1, 0.1])
      _plate(
        _rr(x, 0.085, 0.05, 0.03, 0.004),
        zf,
        0.0015,
        _Look(c.trim, tex: 'ct_grille'),
      ),
    _button(_circle(0, 0.09, 0.006, seg: 12), zf, 0.0025, _Look(c.trim)),
    // The foot (2 mm under the body).
    _Pc(
      _prism(
        _rr(0, -0.04, 0.16, 0.11, 0.02),
        0,
        0.038,
        bevel: 0.004,
      ).moved(_upAt(0, 0, 0)),
      rubber,
    ),
    // Inside: the tube, the board and what is on it.
    ..._tube3(
      _scaled(inner, 0.95, cy: sy),
      zf - 0.005,
      -0.13,
      -0.18,
      0,
      sy,
      0.014,
    ),
    ..._moved([
      ..._board(
        _rr(0, -0.06, 0.22, 0.07, 0.004),
        0.046,
        chips: const [
          (0.08, -0.04, 0.014, 0.012),
          (-0.085, -0.08, 0.012, 0.01),
        ],
      ),
      _Pc(
        _prism(_rr(0, -0.06, 0.13, 0.06, 0.002), 0.0475, 0.0615, back: false),
        const _Look(_metal, inside: true),
      ),
      _Pc(
        _prism(
          _rr(-0.088, -0.05, 0.034, 0.04, 0.002),
          0.0475,
          0.085,
          back: false,
        ),
        const _Look(0xFF8A8E98, inside: true),
      ),
      for (final (x, y, r, h) in const [
        (0.09, -0.07, 0.007, 0.024),
        (0.1, -0.045, 0.005, 0.018),
      ])
        ..._capacitor(r, 0.0475, h).map((p) => p.moved(_at(x, y, 0))),
    ], _upAt(0, 0, 0)),
    // The keyboard and its cable.
    ..._moved(_pcKeyboard(c), _at(0, 0, 0.185)),
    _Pc(
      _tube(
        _smooth([
          _v(-0.06, 0.007, 0.135),
          _v(-0.06, 0.0045, 0.12),
          _v(-0.05, 0.01, 0.0951),
        ], n: 3),
        0.0022,
        capStart: false,
        caps: false,
      ),
      const _Look(_wireDark),
    ),
  ];
  _add(k, ps, _at(0, 0, -0.01) * Matrix4.rotationY(-0.15));
}

/// The computer's keyboard, its middle at the origin.
List<_Pc> _pcKeyboard(_Cols c) {
  const prof = <_P>[
    (-0.05, 0),
    (0.05, 0),
    (0.05, 0.008),
    (0.046, 0.011),
    (-0.046, 0.019),
    (-0.05, 0.016),
  ];
  final onSlope = _slope(prof[3], prof[4]);
  // (Its slope cut in four along its depth, for the sort.)
  final cut = <_P>[
    ...prof.take(4),
    for (final f in const [0.25, 0.5, 0.75])
      (
        prof[3].$1 + (prof[4].$1 - prof[3].$1) * f,
        prof[3].$2 + (prof[4].$2 - prof[3].$2) * f,
      ),
    ...prof.skip(4),
  ];
  return [
    // (In slabs: one long face sorts badly against the keys.)
    for (var i = 0; i < 7; i++)
      _Pc(
        _alongX(
          cut,
          -0.14 + 0.04 * i,
          -0.1 + 0.04 * i,
          skip: {0},
          left: i == 0,
          right: i == 6,
        ),
        _shellOf(c),
      ),
    ..._moved(
      _keys(
        _keyRows(_keyboard(), 0.0132, 0.026),
        0,
        0.0025,
        13,
        5,
        _Look(c.accent, tex: 'ct_kbd'),
        bevel: 0,
      ),
      onSlope(0, 0),
    ),
    ..._moved(
      _board(
        _rr(0, 0, 0.26, 0.08, 0.004),
        0.002,
        chips: const [(0.1, 0.02, 0.012, 0.01)],
      ),
      _upAt(0, 0, 0),
    ),
    _clearBottom(_rr(0, 0, 0.28, 0.1, 0.002, seg: 1), c),
  ];
}

// ---------------------------------------------------------- controller

/// The controller's outline (built facing +z, the far edge at +y): a
/// straight back, round shoulders, two grips toward the player.
List<_P> _padOutline() {
  const right = <_P>[
    (0.0, -0.024),
    (0.014, -0.03),
    (0.026, -0.041),
    (0.034, -0.057),
    (0.045, -0.066),
    (0.058, -0.063),
    (0.066, -0.051),
    (0.071, -0.03),
    (0.074, -0.008),
    (0.072, 0.012),
    (0.065, 0.027),
    (0.054, 0.034),
    (0.05, 0.034),
  ];
  return [...right, for (final (x, y) in right.reversed) (-x, y)];
}

/// The game controller, lying on its grips: a d-pad, four coloured
/// buttons, two small ones, shoulder buttons, two sticks ([sticks]) or
/// none, its cable from the far edge. Clear: the board and chips, a
/// rumble motor in each grip, the sticks' boxes.
void _pad(ShapeKit k, {required bool sticks}) {
  const c = _padCols;
  final shell = _shellOf(c), rubber = _rubberOf(c);
  const t = 0.022, gz = -0.016;
  final o = _padOutline();
  final ps = <_Pc>[
    _Pc(_prism(o, 0, t, bevel: 0.005), shell),
    for (final x in [-0.05, 0.05])
      () {
        final e = [
          for (var i = 0; i < 14; i++)
            (
              x + 0.017 * math.cos(2 * math.pi * i / 14),
              -0.047 + 0.0135 * math.sin(2 * math.pi * i / 14),
            ),
        ];
        return _Pc(
          _loft([
            (e, 0),
            (_scaled(e, 0.85, cx: x, cy: -0.047), -0.008),
            (_scaled(e, 0.55, cx: x, cy: -0.047), -0.0135),
            (_scaled(e, 0.22, cx: x, cy: -0.047), gz),
          ]),
          shell,
        );
      }(),
    _Pc(
      _prism(
        _cross(-0.045, 0.008, 0.011, 0.0038),
        t,
        t + 0.003,
        bevel: 0.0006,
        fit: true,
      ),
      _Look(c.trim, tex: 'ct_dpad'),
    ),
    for (final (dx, dy, col) in const [
      (0.0, 0.0105, 0xFF40C060),
      (0.0105, 0.0, 0xFFE04848),
      (0.0, -0.0105, 0xFF4878E8),
      (-0.0105, 0.0, 0xFFF0C838),
    ])
      _button(
        _circle(0.045 + dx, 0.008 + dy, 0.0045, seg: 10),
        t,
        0.0028,
        _Look(col),
      ),
    for (final x in [-0.009, 0.009])
      _button(
        _pill(x, 0.013, 0.009, 0.0035, seg: 2),
        t,
        0.0015,
        _Look(c.accent),
      ),
    if (sticks)
      for (final x in [-0.022, 0.022])
        ..._moved([
          _Pc(
            // (No underside: it sits on the shell.)
            agLathe([
              (t, 0.0095),
              (t + 0.0018, 0.0095),
              (t + 0.0018, 0.0072),
              (t, 0.0072),
            ], seg: 14),
            const _Look(_ink),
          ),
          _Pc(_cyl(0.004, t, t + 0.006, front: false, back: false), rubber),
          _Pc(
            agLathe([
              (t + 0.006, 0.004),
              (t + 0.006, 0.0085),
              (t + 0.0095, 0.0085),
              (t + 0.0095, 0.0072),
              (t + 0.008, 0),
            ], seg: 14),
            rubber,
          ),
        ], _at(x, -0.012, 0)),
    ..._moved([
      for (final x in [-0.035, 0.035])
        _button(_rr(x, -0.009, 0.022, 0.009, 0.003), 0, 0.005, rubber),
    ], _topWall(0.034)),
    _Pc(
      _tube(
        _smooth([
          _v(0, 0.034, 0.011),
          _v(0, 0.046, 0.011),
          _v(0.004, 0.06, 0.0),
          _v(0.015, 0.075, gz + 0.0022),
          _v(0.05, 0.1, gz + 0.0022),
          _v(0.1, 0.105, gz + 0.0022),
          _v(0.14, 0.08, gz + 0.0022),
        ]),
        0.002,
        capStart: false,
      ),
      _Look(c.accent),
    ),
    // Inside.
    _Pc(_capGeo(o, 0, -1, _tileUv(0.1)), _Look(c.body, inside: true)),
    ..._board(
      _rr(0, 0.006, 0.12, 0.05, 0.008),
      0.008,
      chips: const [(0, 0.018, 0.014, 0.01), (0.03, -0.008, 0.008, 0.008)],
    ),
    for (final x in [-0.05, 0.05]) ...[
      _Pc(
        _cyl(0.005, 0, 0.016).moved(_upAt(x, -0.054, -0.003)),
        const _Look(_metal, inside: true),
      ),
      _Pc(
        _prism(
          [
            for (var a = 0; a <= 6; a++)
              (
                0.0048 * math.cos(math.pi * a / 6),
                0.0048 * math.sin(math.pi * a / 6),
              ),
          ],
          0,
          0.0025,
          back: true,
        ).moved(_upAt(x, -0.0585, -0.003) * Matrix4.rotationZ(-0.5)),
        const _Look(_metal, inside: true),
      ),
    ],
    if (sticks)
      for (final x in [-0.022, 0.022])
        _Pc(
          _prism(_rr(x, -0.012, 0.016, 0.016, 0.002), 0.0095, 0.0165),
          const _Look(_metal, inside: true),
        ),
  ];
  _add(k, ps, _faceUp(gz, yaw: 0.2));
}

// ------------------------------------------------------ cassette player

/// The tape inside: its face (the tapes' cassette picture: shell, label,
/// window) from [z0] up to [z1].
List<_Pc> _tapeIn(double cy, double z0, double z1) {
  const w = 0.1, h = 0.064;
  return [
    _Pc(
      _prism(_rr(0, cy, w, h, 0.002, seg: 1), z0, z1, top: false, back: true),
      const _Look(0xFF2C2A34, tex: 'tp_edge'),
    ),
    ..._cells(
      _v(-w / 2, cy + h / 2, z1),
      _v(w, 0, 0),
      _v(0, -h, 0),
      const _Look(0xFF2C2A34, tex: 'tp_casTop'),
      const [
        (
          (0.04, 0.046875, 0.96, 0.71875),
          _Look(_pic, tex: 'tp_casLabelA', alt: 'tp_casLabelB'),
        ),
        ((0.21, 0.3125, 0.79, 0.5625), _Look(_pic, tex: 'tp_casWindow')),
      ],
    ),
  ];
}

/// The belt round two pulleys ((x, y, r)) at [z]: their hull.
List<Vector3> _belt(
  (double, double, double) a,
  (double, double, double) b,
  double z,
) {
  final pts = <_P>[
    for (final (cx, cy, r) in [a, b])
      for (var i = 0; i < 24; i++)
        (
          cx + r * math.cos(2 * math.pi * i / 24),
          cy + r * math.sin(2 * math.pi * i / 24),
        ),
  ];
  // (Gift wrapping.)
  var start = 0;
  for (var i = 1; i < pts.length; i++) {
    if (pts[i].$1 < pts[start].$1) start = i;
  }
  final hull = <_P>[];
  var p = start;
  do {
    hull.add(pts[p]);
    var q = (p + 1) % pts.length;
    for (var i = 0; i < pts.length; i++) {
      final cr =
          (pts[q].$1 - pts[p].$1) * (pts[i].$2 - pts[p].$2) -
          (pts[q].$2 - pts[p].$2) * (pts[i].$1 - pts[p].$1);
      if (cr < 0) q = i;
    }
    p = q;
  } while (p != start && hull.length < pts.length);
  return [
    for (final (x, y) in [...hull, hull.first]) _v(x, y, z),
  ];
}

/// The cassette player, standing, with headphones lying beside it: its
/// tape behind the door's smoked window, four keys and the jack on top,
/// a volume wheel on its side; the headphones' band, foam pads and
/// cable into the jack. Clear: the motor and its belt, the flywheel,
/// the head, two cells, the board.
void _walkman(ShapeKit k) {
  const c = _walkCols;
  final shell = _shellOf(c), rubber = _rubberOf(c);
  const w = 0.114, h = 0.084, t = 0.034;
  final o = _rr(0, 0, w, h, 0.008, seg: 3);
  const wx0 = -0.046, wx1 = 0.046, wy0 = -0.023, wy1 = 0.025;
  const sunk = 0.0035;
  final well = AgGeo();
  for (final (a, b) in [
    ((wx0, wy0), (wx1, wy0)),
    ((wx1, wy0), (wx1, wy1)),
    ((wx1, wy1), (wx0, wy1)),
    ((wx0, wy1), (wx0, wy0)),
  ]) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    well.quad(
      _vp(a, t - sunk),
      _vp(b, t - sunk),
      _vp(b, t),
      _vp(a, t),
      (0, 0),
      (1, 0),
      (1, 1),
      (0, 1),
      _v(-dy, dx, 0),
    );
  }
  final walk = <_Pc>[
    _Pc(_prism(o, 0, t, bevel: 0.003, top: false, back: true), shell),
    _Pc(_holed(agInset(agCcw(o), 0.003), t, wx0, wy0, wx1, wy1), shell),
    _Pc(well, _Look(c.trim)),
    _Pc(
      _capGeo(
        _rr(
          (wx0 + wx1) / 2,
          (wy0 + wy1) / 2,
          wx1 - wx0,
          wy1 - wy0,
          0.0005,
          seg: 1,
        ),
        t - sunk + 0.0005,
        1,
        _tileUv(0.1),
      ),
      const _Look(0xFFA0A4B4, group: 'clear'),
    ),
    ..._tapeIn(-0.002, 0.016, 0.0255),
    ..._moved([
      for (final (i, x) in [-0.03, -0.012, 0.006, 0.024].indexed)
        _button(
          _rr(x, -0.017, 0.015, 0.016, 0.002, seg: 1),
          0,
          0.005,
          i == 1 ? _Look(c.accent) : rubber,
        ),
      _Pc(
        _ringZ(0.0016, 0.0036, 0, 0.002).moved(_at(0.043, -0.017, 0)),
        const _Look(_metal),
      ),
    ], _topWall(h / 2)),
    _Pc(
      _cyl(
        0.009,
        0,
        0.004,
        back: false,
        seg: 16,
      ).moved(_rightWall(w / 2) * _at(-0.017, 0.012, 0)),
      _Look(c.trim, tex: 'ct_ribs'),
    ),
    // Inside.
    for (final x in [-0.052, 0.002])
      ..._moved(_cell(0.007, 0, 0.05), _rightAt(x, 0.026, 0.0085)),
    _Pc(
      _cyl(0.009, 0.007, 0.0145).moved(_at(-0.028, -0.008, 0)),
      const _Look(_metal, inside: true),
    ),
    _Pc(
      _cyl(0.0025, 0.0035, 0.007, front: false).moved(_at(-0.028, -0.008, 0)),
      const _Look(_metal, inside: true),
    ),
    _Pc(
      _cyl(0.016, 0.0025, 0.0055, seg: 18).moved(_at(0.024, -0.012, 0)),
      const _Look(0xFFC8A860, inside: true),
    ),
    _Pc(
      _cyl(0.0012, 0.0055, 0.0145, back: false).moved(_at(0.024, -0.012, 0)),
      const _Look(_metal, inside: true),
    ),
    _Pc(
      _tube(
        _belt((-0.028, -0.008, 0.0037), (0.024, -0.012, 0.0172), 0.0045),
        0.0007,
        sides: 4,
        caps: false,
      ),
      const _Look(_wireDark, inside: true),
    ),
    _Pc(
      _prism(_rr(0, -0.0365, 0.01, 0.005, 0.001), 0.017, 0.024, back: true),
      const _Look(_metal, inside: true),
    ),
    ..._board(
      _rr(0, -0.035, 0.088, 0.006, 0.002),
      0.0035,
      chips: const [
        (-0.025, -0.035, 0.01, 0.004),
        (0.03, -0.035, 0.008, 0.004),
      ],
    ),
  ];
  final m = _at(-0.075, h / 2, 0.02) * Matrix4.rotationY(0.2);
  Vector3 dev(double x, double y, double z) => m.transformed3(_v(x, y, z));
  // The headphones: the band round behind, a pad and its cup at each end.
  const hx = 0.11, hz = 0.03, br = 0.07;
  final band = <Vector3>[];
  const d = 0.3;
  for (var i = 0; i <= 16; i++) {
    final a = d + (math.pi - 2 * d) * i / 16;
    final ca = math.cos(a);
    band.add(_v(hx + br * ca, 0.0028 + 0.013 * ca * ca, hz - br * math.sin(a)));
  }
  final phones = <_Pc>[
    _Pc(_tube(band, 0.0025, sides: 6), const _Look(_metal)),
    for (final x in [hx - br, hx + br]) ...[
      _Pc(
        agLathe([
          (0, 0.021),
          (0.002, 0.0245),
          (0.006, 0.026),
          (0.01, 0.0245),
          (0.012, 0.02),
          (0.012, 0),
        ], seg: 16).moved(_upAt(x, 0, hz)),
        _Look(c.accent, tex: 'ct_rubber'),
      ),
      _Pc(
        _cyl(0.017, 0.012, 0.021, back: false, seg: 14).moved(_upAt(x, 0, hz)),
        _Look(c.trim),
      ),
    ],
  ];
  // Its cable: from the left cup over the floor, up and into the jack.
  final jack = dev(0.043, h / 2, 0.017);
  final up = dev(0.043, h / 2 + 1, 0.017) - jack
    ..normalize();
  final out = dev(1, 0, 0) - dev(0, 0, 0);
  final cable = <_Pc>[
    _Pc(
      _tube([jack + up * 0.0025, jack + up * 0.011], 0.0022, capStart: false),
      const _Look(_metal),
    ),
    _Pc(
      _tube([jack, jack + up * 0.004], 0.0011, capStart: false),
      const _Look(_wireDark),
    ),
    _Pc(
      _tube(
        _smooth([
          jack + up * 0.011,
          jack + up * 0.017,
          jack + up * 0.021 + out * 0.02,
          dev(0.085, 0.0, 0.03),
          dev(0.09, -h / 2 + 0.0015, 0.05),
          _v(hx - br - 0.02, 0.0015, hz + 0.045),
          _v(hx - br - 0.006, 0.006, hz + 0.0195),
        ]),
        0.0012,
        sides: 5,
        capStart: false,
      ),
      const _Look(_wireDark),
    ),
  ];
  _add(k, [..._moved(walk, m), ...phones, ...cable]);
}

// ------------------------------------------------------------ speakers

/// One speaker, standing on y = 0, its front to +z.
List<_Pc> _speaker(_Cols c) {
  final shell = _shellOf(c), rubber = _rubberOf(c);
  const hz = 0.07, hh = 0.21, wy = 0.085, ty = 0.175;
  final o = _rr(0, 0, 0.13, 0.14, 0.01, seg: 3);
  return [
    _Pc(_prism(o, 0, hh, bevel: 0.004).moved(_upAt(0, 0, 0)), shell),
    // The woofer: surround, cone, dust cap.
    _Pc(
      agLathe([
        (hz, 0.047),
        (hz + 0.003, 0.047),
        (hz + 0.0055, 0.0445),
        (hz + 0.006, 0.041),
        (hz + 0.005, 0.0385),
      ], seg: 20).moved(_at(0, wy, 0)),
      rubber,
    ),
    _Pc(
      agLathe(
        [(hz + 0.005, 0.0385), (hz + 0.002, 0.016)],
        seg: 20,
        fitR: 0.0385,
      ).moved(_at(0, wy, 0)),
      const _Look(0xFF4A4852, tex: 'ct_cone'),
    ),
    _Pc(
      agLathe([
        (hz + 0.002, 0.016),
        (hz + 0.0055, 0.011),
        (hz + 0.0072, 0),
      ], seg: 20).moved(_at(0, wy, 0)),
      _Look(c.accent),
    ),
    // The tweeter.
    _Pc(
      agLathe([
        (hz, 0.019),
        (hz + 0.004, 0.019),
        (hz + 0.004, 0.0125),
        (hz + 0.003, 0.0115),
      ], seg: 16).moved(_at(0, ty, 0)),
      rubber,
    ),
    _Pc(
      agLathe([
        (hz + 0.003, 0.0115),
        (hz + 0.0065, 0.008),
        (hz + 0.0085, 0),
      ], seg: 16).moved(_at(0, ty, 0)),
      _Look(c.accent),
    ),
    // The port.
    _Pc(
      agLathe([
        (hz, 0.009),
        (hz + 0.003, 0.009),
        (hz + 0.003, 0.0065),
        (hz + 0.0005, 0.0065),
      ], seg: 14).moved(_at(0.034, 0.02, 0)),
      rubber,
    ),
    _Pc(
      _cyl(
        0.0065,
        hz + 0.002,
        hz + 0.0021,
        back: false,
        seg: 14,
      ).moved(_at(0.034, 0.02, 0)),
      const _Look(_ink),
    ),
    // The terminals behind.
    ..._moved([
      _plate(_rr(0, 0.04, 0.04, 0.022, 0.003), 0, 0.002, rubber),
      for (final (x, col) in [(-0.01, 0xFFD83A3A), (0.01, 0xFF2A2830)])
        _Pc(
          _cyl(0.003, 0.002, 0.01, back: false).moved(_at(x, 0.04, 0)),
          _Look(col),
        ),
    ], _backFace(-hz)),
    // Inside: the drivers' backs, the port's tube, the crossover board.
    ..._moved(_speakerBack(0.042, hz, 0.04), _at(0, wy, 0)),
    ..._moved(_speakerBack(0.016, hz, 0.016), _at(0, ty, 0)),
    _Pc(
      _cyl(
        0.0085,
        -0.05,
        hz - 0.002,
        front: false,
        back: false,
      ).moved(_at(0.034, 0.02, 0)),
      const _Look(_ink, inside: true),
    ),
    ..._moved([
      ..._board(
        _rr(0, 0.035, 0.1, 0.06, 0.004),
        0.004,
        chips: const [(0.03, 0.02, 0.008, 0.012)],
      ),
      ..._coilPart(
        0.012,
        0.0055,
        0.012,
      ).map((p) => p.moved(_at(-0.03, 0.045, 0))),
      ..._coilPart(0.01, 0.0055, 0.012).map((p) => p.moved(_at(0.0, 0.05, 0))),
    ], _upAt(0, 0, 0)),
    _Pc(
      _cyl(0.006, 0, 0.025).moved(_rightAt(-0.035, 0.0118, -0.018)),
      const _Look(_yellowPart, inside: true),
    ),
    _Pc(
      _tube(
        _smooth([
          _v(0.0, 0.0175, -0.05),
          _v(0.0, 0.045, -0.03),
          _v(0.0, 0.075, 0.0),
          _v(0.0, 0.085, 0.0285),
        ], n: 3),
        0.0012,
        sides: 4,
      ),
      const _Look(_wireRed, inside: true),
    ),
    _Pc(
      _tube(
        _smooth([
          _v(-0.03, 0.0175, -0.045),
          _v(-0.02, 0.03, -0.06),
          _v(-0.01, 0.04, -0.066),
        ], n: 3),
        0.0012,
        sides: 4,
      ),
      const _Look(_wireDark, inside: true),
    ),
    _clearBottom(_rr(0, 0, 0.128, 0.138, 0.009, seg: 3), c),
  ];
}

/// The pair of speakers, turned in a little, a cable between their
/// backs on the floor. Clear: woofers' and tweeters' magnets and
/// frames, the port's tube, the crossover's coils, capacitor and wires.
void _speakers(ShapeKit k) {
  const c = _spkCols;
  final l = _at(-0.085, 0, 0) * Matrix4.rotationY(0.15);
  final r = _at(0.085, 0, 0) * Matrix4.rotationY(-0.15);
  final one = _speaker(c);
  Vector3 lp(double x, double y, double z) => l.transformed3(_v(x, y, z));
  Vector3 rp(double x, double y, double z) => r.transformed3(_v(x, y, z));
  final ps = <_Pc>[
    ..._moved(one, l),
    ..._moved(one, r),
    _Pc(
      _tube(
        _smooth([
          lp(0, 0.026, -0.07),
          lp(0, 0.022, -0.082),
          lp(0.02, 0.0025, -0.11),
          _v(0, 0.0025, -0.15),
          rp(-0.02, 0.0025, -0.11),
          rp(0, 0.022, -0.082),
          rp(0, 0.026, -0.07),
        ]),
        0.002,
        caps: false,
      ),
      const _Look(_wireDark),
    ),
  ];
  _add(k, ps);
}
