part of 'vintage_objects.dart';

// The models: clock radio, scopes, valve radio, meter, tape deck,
// transistor radio and the tray of valves.

/// A top face at height [y]: local x right, local y toward the back,
/// local z up.
Matrix4 _onTop(double y) => _frame(_v(0, y, 0), _v(1, 0, 0), _v(0, 0, -1));

/// The right wall at [x] (local x toward the back, z out).
Matrix4 _rightWall(double x) => _frame(_v(x, 0, 0), _v(0, 0, -1), _v(0, 1, 0));

/// The left wall at [x] (local x toward the front, z out).
Matrix4 _leftWall(double x) => _frame(_v(x, 0, 0), _v(0, 0, 1), _v(0, 1, 0));

/// The back face at [z] (local x to the left seen from the front).
Matrix4 _backFace(double z) => _frame(_v(0, 0, z), _v(-1, 0, 0), _v(0, 1, 0));

/// A piece built along +z pointed along [dir] (unit), from [o].
Matrix4 _along(Vector3 o, Vector3 dir) {
  final up = dir.y.abs() > 0.95 ? _v(1, 0, 0) : _v(0, 1, 0);
  final x = up.cross(dir)..normalize();
  return _frame(o, x, dir.cross(x)..normalize());
}

const _knobRed = 0xFFC8302C, _tapeBrown = 0xFF4A2E1C, _wood = 0xFF7A4424;
const _leadRed = 0xFFD02A26, _leadBlack = 0xFF1E1E22;
const _ferrite = 0xFF3A3A40, _bakelite = 0xFF2A2420;

/// A round knob from [z0] along +z at ([x], [y]), [r] round and [len]
/// long: ribbed sides, a dished face with a pointer ([face]: its own
/// look, else the knob's), on a wider skirt [skirt] round if given.
List<_Pc> _knob(
  double x,
  double y,
  double z0,
  double r,
  double len,
  int colour, {
  double skirt = 0,
  int? skirtColour,
  int? face,
}) {
  var z = z0;
  final ps = <_Pc>[];
  if (skirt > 0) {
    ps.add(
      _Pc(
        agLathe([(z, skirt), (z + 0.0025, skirt), (z + 0.0025, 0)], seg: 14),
        _Look(skirtColour ?? colour, tex: 'vt_plastic'),
      ),
    );
    z += 0.0025;
  }
  ps.add(
    _Pc(
      agLathe([(z, r), (z + len, r)], seg: 12, rep: 0.02),
      _Look(colour, tex: 'vt_ribs'),
    ),
  );
  ps.add(
    _Pc(
      agLathe(
        [(z + len, r), (z + len + 0.0015, r * 0.86), (z + len + 0.0015, 0)],
        seg: 12,
        fitR: r,
      ),
      _Look(face ?? colour, tex: 'vt_knob'),
    ),
  );
  return _moved(ps, _at(x, y, 0));
}

/// A carrying handle on a top face at [y]: two mounts at [a] and [b]
/// (x, z) and a bar arching [rise] over them.
List<_Pc> _topHandle(
  double y,
  (double, double) a,
  (double, double) b,
  double rise,
  _Look bar,
  _Look mount, {
  double r = 0.004,
}) {
  const mh = 0.006;
  final ps = <_Pc>[];
  final dx = b.$1 - a.$1, dz = b.$2 - a.$2;
  final l = math.sqrt(dx * dx + dz * dz);
  final ux = dx / l, uz = dz / l;
  for (final (x, z) in [a, b]) {
    // (The mount's long side along the bar.)
    final o = [
      for (final (px, pz) in _rr(0, 0, 0.022, 0.016, 0.004, seg: 2))
        (x + px * ux - pz * uz, -(z + px * uz + pz * ux)),
    ];
    ps.add(
      _Pc(_prism(o, 0, mh, bevel: 0.0015, rep: 0.05), mount).moved(_onTop(y)),
    );
  }
  Vector3 p(double t, double h) => _v(a.$1 + dx * t, y + mh + h, a.$2 + dz * t);
  final path = _smooth([
    p(0, 0),
    p(0, rise * 0.35),
    p(0.12, rise * 0.85),
    p(0.3, rise),
    p(0.7, rise),
    p(0.88, rise * 0.85),
    p(1, rise * 0.35),
    p(1, 0),
  ]);
  ps.add(_Pc(_tube(path, r, sides: 8, caps: false), bar));
  return ps;
}

/// A cord out of a back face at [z] from ([x], [y]), round to the
/// floor and away to the right.
_Pc _cord(double x, double y, double z, {double r = 0.0025}) => _Pc(
  _tube(
    _smooth([
      _v(x, y, z),
      _v(x, y, z - 0.015),
      _v(x + 0.01, math.max(r, y * 0.4), z - 0.04),
      _v(x + 0.03, r, z - 0.07),
      _v(x + 0.07, r, z - 0.085),
    ]),
    r,
    capStart: false,
  ),
  const _Look(_wireDark),
);

// --------------------------------------------------------- clock radio

/// The LED clock radio: a low box with a chamfered top front, red
/// digits behind a bezel, two rows of keys, a tuning strip and wheel, a
/// snooze bar and a grille on top, a cord out of the back. Clear: its
/// board, transformer, speaker, display module and capacitors.
void _clockRadio(ShapeKit k) {
  const c = _clockCols;
  const w = 0.22, d = 0.13, h = 0.07, fz = d / 2;
  final shell = _Look(c.body, tex: 'vt_plastic');
  final rubber = _Look(c.trim, tex: 'vt_rubber');
  final prof = <_P>[
    (-fz, 0),
    (fz, 0),
    (fz, 0.062),
    (fz - 0.008, h),
    (-fz + 0.004, h),
    (-fz, h - 0.004),
  ];
  final ps = <_Pc>[
    _Pc(_alongX(prof, -w / 2, w / 2, skip: {0}, rep: 0.1), shell),
    ..._screen(
      _rr(-0.035, 0.037, 0.12, 0.046, 0.004),
      _rr(-0.035, 0.037, 0.106, 0.034, 0.002),
      fz,
      _Look(c.trim, tex: 'vt_plastic'),
      const _Look(_pic, tex: 'vt_ledA', alt: 'vt_ledB'),
      h: 0.003,
    ),
    for (var row = 0; row < 2; row++)
      for (var col = 0; col < 3; col++)
        _button(
          _rr(0.048 + col * 0.02, 0.047 - row * 0.016, 0.016, 0.01, 0.002),
          fz,
          0.0035,
          rubber,
        ),
    _plate(
      _rr(-0.035, 0.0072, 0.12, 0.009, 0.001, seg: 1),
      fz,
      0.0015,
      const _Look(_pic, tex: 'vt_tune'),
    ),
    ..._knob(0.075, 0.012, fz, 0.0065, 0.005, c.accent),
    // On top: the snooze bar and the speaker's grille.
    ..._moved([
      _button(_pill(0, -0.037, 0.11, 0.016), 0, 0.005, _Look(c.accent)),
      _plate(
        _rr(0.0, 0.022, 0.16, 0.05, 0.004),
        0,
        0.0015,
        _Look(c.trim, tex: 'vt_perf'),
      ),
    ], _onTop(h)),
    _cord(0.07, 0.015, -fz),
    // Inside: the bottom, the board, the transformer, capacitors.
    _Pc(
      _capGeo(_rr(0, 0, w, d, 0.002, seg: 1), 0, 1, _tileUv(0.1)),
      _Look(c.body, inside: true),
    ).moved(_upAt(0, 0, 0)),
    ..._moved([
      ..._board(
        _rr(0, 0.0, 0.19, 0.1, 0.004),
        0.003,
        chips: const [
          (0.02, 0.03, 0.014, 0.01),
          (0.05, -0.02, 0.01, 0.008),
          (-0.02, -0.035, 0.012, 0.008),
        ],
      ),
      _Pc(
        _prism(_rr(-0.07, 0.03, 0.036, 0.03, 0.001, seg: 1), 0.0045, 0.034),
        const _Look(_metal, inside: true),
      ),
      ..._coilPart(
        0.012,
        0.034,
        0.008,
      ).map((p) => p.moved(_at(-0.07, 0.03, 0))),
      ..._capacitor(
        0.005,
        0.0045,
        0.014,
      ).map((p) => p.moved(_at(0.075, 0.02, 0))),
      ..._capacitor(
        0.004,
        0.0045,
        0.011,
        c: _capDark,
      ).map((p) => p.moved(_at(0.06, -0.005, 0))),
    ], _upAt(0, 0, 0)),
    // The speaker under the grille, facing up.
    ..._moved(_speakerBack(0.021, h, 0.022), _upAt(0, 0, -0.022)),
    // The display's module behind its window.
    _Pc(
      _prism(_rr(-0.035, 0.037, 0.1, 0.03, 0.002), 0.03, fz - 0.006),
      const _Look(_glassDark, inside: true),
    ),
  ];
  _add(k, ps);
}

// ------------------------------------------------------------ scopes

/// The valve oscilloscope: a tall deep cabinet, a front plate with a
/// round tube under a hood, a column of knobs and a row below, two
/// input sockets, a pilot lamp and a switch; a handle on top, vents on
/// its sides.
void _scope(ShapeKit k) {
  const c = _scopeCols;
  const w = 0.24, h = 0.3, d = 0.4, fz = d / 2, pz = fz + 0.0015;
  final paint = _Look(c.body, tex: 'vt_plastic');
  final ps = <_Pc>[
    _Pc(
      _prism(
        _rr(0, h / 2, w, h, 0.008, seg: 2),
        -fz,
        fz,
        bevel: 0.003,
        back: true,
      ),
      paint,
    ),
    _plate(
      _rr(0, h / 2, scopePlateW, scopePlateH, 0.004),
      fz,
      0.0015,
      _Look(c.trim, tex: 'vt_scopePanel'),
      bevel: 0,
    ),
    ..._screen(
      _circle(-0.04, 0.22, 0.066, seg: 16),
      _circle(-0.04, 0.22, 0.054, seg: 16),
      pz,
      _Look(c.accent, tex: 'vt_plastic'),
      const _Look(
        _pic,
        tex: 'vt_scopeSine',
        alt: 'vt_scopeSquare',
        looks: ['vt_scopeLoop'],
      ),
      h: 0.014,
      bulge: 0.003,
    ),
    for (final (x, y, r) in scopeKnobs)
      ..._knob(
        x,
        h / 2 + y,
        pz,
        r * 0.72,
        0.014,
        c.accent,
        skirt: r,
        face: _knobRed,
      ),
    // Input sockets, the pilot lamp and the power switch.
    for (final x in [-0.09, -0.05]) ...[
      _Pc(
        _ringZ(0.0035, 0.0075, pz, pz + 0.004, back: false),
        const _Look(_metal),
      ).moved(_at(x, 0.03, 0)),
      _Pc(
        _cyl(0.0058, pz + 0.004, pz + 0.014, back: false),
        const _Look(_metal),
      ).moved(_at(x, 0.03, 0)),
    ],
    _Pc(
      agLathe([
        (pz, 0.007),
        (pz + 0.004, 0.007),
        (pz + 0.004, 0.0045),
        (pz + 0.008, 0.004),
        (pz + 0.0105, 0.0022),
        (pz + 0.011, 0),
      ], seg: 10),
      const _Look(_knobRed),
    ).moved(_at(0.04, 0.03, 0)),
    _Pc(
      _cyl(0.006, pz, pz + 0.003, back: false),
      const _Look(_metal),
    ).moved(_at(0.085, 0.03, 0)),
    _Pc(
      _tube(
        [
          _v(0.085, 0.03, pz + 0.003),
          _v(0.085, 0.03, pz + 0.006),
          _v(0.085, 0.037, pz + 0.017),
        ],
        0.0018,
        capStart: false,
      ),
      const _Look(_metal),
    ),
    // The handle on top and vents in each side.
    ..._topHandle(
      h,
      (0, 0.09),
      (0, -0.09),
      0.032,
      _Look(c.accent, tex: 'vt_rubber'),
      const _Look(_metal),
    ),
    for (final m in [_rightWall(w / 2), _leftWall(-w / 2)])
      _plate(
        _rr(0.05, 0.2, 0.18, 0.07, 0.003),
        0,
        0.0015,
        _Look(c.body, tex: 'vt_slots'),
      ).moved(m),
    _cord(0.08, 0.04, -fz),
  ];
  _add(k, ps);
}

/// The bench oscilloscope: low and wide, a square screen with its
/// graticule on the left, a blue panel of knobs and sockets on the
/// right, vents on top.
void _benchScope(ShapeKit k) {
  const c = _benchCols;
  const w = 0.32, h = 0.16, d = 0.34, fz = d / 2, pz = fz + 0.0015;
  final paint = _Look(c.body, tex: 'vt_plastic');
  final ps = <_Pc>[
    _Pc(
      _prism(
        _rr(0, h / 2, w, h, 0.01, seg: 2),
        -fz,
        fz,
        bevel: 0.004,
        back: true,
      ),
      paint,
    ),
    ..._screen(
      _rr(-0.075, 0.085, 0.13, 0.11, 0.008),
      _rr(-0.075, 0.085, 0.104, 0.084, 0.004),
      fz,
      _Look(c.accent, tex: 'vt_plastic'),
      const _Look(
        _pic,
        tex: 'vt_scopeSine',
        alt: 'vt_scopeSquare',
        looks: ['vt_scopeLoop'],
      ),
      h: 0.012,
      bulge: 0.002,
    ),
    _plate(
      _rr(0.075, h / 2, 0.15, 0.136, 0.004),
      fz,
      0.0015,
      _Look(c.trim, tex: 'vt_brushed'),
      bevel: 0,
    ),
    for (final (x, y) in [
      (0.035, 0.12),
      (0.075, 0.12),
      (0.115, 0.12),
      (0.035, 0.075),
      (0.115, 0.075),
    ])
      ..._knob(x, y, pz, 0.008, 0.012, c.accent, skirt: 0.011),
    ..._knob(0.075, 0.075, pz, 0.006, 0.01, c.accent, face: _knobRed),
    for (final x in [0.035, 0.075]) ...[
      _Pc(
        _ringZ(0.003, 0.0065, pz, pz + 0.004, back: false),
        const _Look(_metal),
      ).moved(_at(x, 0.03, 0)),
      _Pc(
        _cyl(0.005, pz + 0.004, pz + 0.012, back: false),
        const _Look(_metal),
      ).moved(_at(x, 0.03, 0)),
    ],
    _button(
      _rr(0.118, 0.03, 0.024, 0.014, 0.002),
      pz,
      0.004,
      const _Look(_knobRed, tex: 'vt_rubber'),
    ),
    _plate(
      _rr(0, -0.06, 0.2, 0.12, 0.004),
      0,
      0.0015,
      _Look(c.body, tex: 'vt_slots'),
    ).moved(_onTop(h)),
    _cord(0.1, 0.03, -fz),
  ];
  _add(k, ps);
}

// ---------------------------------------------------------- valve radio

/// The valve radio: a wooden cabinet rounded over its top front, a
/// cloth grille in a raised frame, a dial glass in a brass bezel with
/// three wave bands, three knobs, a back with vents and a cord.
void _valveRadio(ShapeKit k) {
  const c = _radioCols;
  const w = 0.42, d = 0.2, fz = d / 2, fh = 0.17, rr = 0.075;
  final wood = _Look(c.body, tex: 'vt_wood');
  final prof = <_P>[
    (-fz, 0),
    (fz, 0),
    (fz, fh),
    for (var i = 1; i < 6; i++)
      (
        fz - rr + rr * math.cos(i * math.pi / 12),
        fh + rr * math.sin(i * math.pi / 12),
      ),
    (fz - rr, fh + rr),
    (-fz + 0.008, fh + rr),
    (-fz, fh + rr - 0.008),
  ];
  final ps = <_Pc>[
    _Pc(_alongX(prof, -w / 2, w / 2, skip: {0}, rep: 0.26), wood),
    ..._screen(
      _rr(-0.1, 0.094, 0.17, 0.13, 0.028, seg: 4),
      _rr(-0.1, 0.094, 0.148, 0.108, 0.02, seg: 4),
      fz,
      _Look(c.trim, tex: 'vt_wood'),
      _Look(c.fabric!, tex: 'vt_cloth'),
      h: 0.008,
    ),
    ..._screen(
      _rr(0.1, 0.106, 0.17, 0.1, 0.012),
      _rr(0.1, 0.106, 0.152, 0.084, 0.008),
      fz,
      _Look(c.accent, tex: 'vt_brushed'),
      const _Look(_pic, tex: 'vt_dial', alt: 'vt_dialLit'),
      h: 0.006,
    ),
    for (final x in [0.045, 0.1, 0.155])
      ..._knob(x, 0.03, fz, 0.012, 0.014, c.trim, skirt: 0.015),
    // The back: a board with vent slots, and the cord.
    _plate(
      _rr(0, 0.12, 0.3, 0.16, 0.004),
      0,
      0.0015,
      const _Look(0xFF6A5A48, tex: 'vt_slots'),
    ).moved(_backFace(-fz)),
    _cord(0.12, 0.03, -fz),
  ];
  _add(k, ps);
}

// ---------------------------------------------------------- multimeter

/// The multimeter: an upright case with a meter window (the needle at
/// rest), a zero screw, the range selector in its ticked ring, red and
/// black sockets with their leads plugged in, the leads looping on the
/// table to two probes lying beside it; a handle on top.
void _meterModel(ShapeKit k) {
  const c = _meterCols;
  const w = 0.16, h = 0.2, d = 0.1, fz = d / 2;
  final shell = _Look(c.body, tex: 'vt_plastic');
  final ps = <_Pc>[
    _Pc(
      _prism(
        _rr(0, h / 2, w, h, 0.012, seg: 3),
        -fz,
        fz,
        bevel: 0.004,
        back: true,
      ),
      shell,
    ),
    ..._screen(
      _rr(0, 0.148, 0.136, 0.078, 0.006),
      _rr(0, 0.148, 0.124, 0.066, 0.004),
      fz,
      _Look(c.trim, tex: 'vt_plastic'),
      const _Look(_pic, tex: 'vt_meter', alt: 'vt_meterUp'),
      h: 0.005,
    ),
    _Pc(
      _cyl(0.004, fz, fz + 0.002, back: false),
      _Look(c.trim, tex: 'vt_plastic'),
    ).moved(_at(0, 0.098, 0)),
    _plate(
      _circle(0, 0.058, 0.03, seg: 16),
      fz,
      0.0015,
      _Look(c.body, tex: 'vt_range'),
    ),
    _Pc(
      agLathe([
        (fz + 0.0015, 0.019),
        (fz + 0.0045, 0.019),
        (fz + 0.0045, 0),
      ], seg: 14),
      _Look(c.accent, tex: 'vt_brushed'),
    ).moved(_at(0, 0.058, 0)),
    _Pc(
      _prism(
        [
          for (final (x, y) in _pill(0, 0, 0.034, 0.011))
            (
              x * math.cos(0.5) - y * math.sin(0.5),
              0.058 + x * math.sin(0.5) + y * math.cos(0.5),
            ),
        ],
        fz + 0.0045,
        fz + 0.015,
        bevel: 0.0012,
        rep: 0.05,
      ),
      _Look(c.trim, tex: 'vt_plastic'),
    ),
    ..._topHandle(
      h,
      (-0.052, 0),
      (0.052, 0),
      0.03,
      _Look(c.accent, tex: 'vt_brushed'),
      _Look(c.trim, tex: 'vt_plastic'),
    ),
    for (final s in [-1.0, 1.0]) ..._lead(s, fz),
  ];
  _add(k, ps);
}

/// A socket at x = [s] × 5 cm with its lead plugged in, looping on the
/// table to a probe lying beside the meter ([s]: -1 red, 1 black).
List<_Pc> _lead(double s, double fz) {
  final col = s < 0 ? _leadRed : _leadBlack;
  final x = 0.05 * s, y = 0.022;
  final look = _Look(col, tex: 'vt_plastic');
  const zr = 0.0065;
  final px = 0.12 * s, pBack = 0.1;
  return [
    _Pc(
      _ringZ(0.0025, zr, fz, fz + 0.004, back: false),
      look,
    ).moved(_at(x, y, 0)),
    _Pc(
      _capGeo(_circle(0, 0, 0.0024, seg: 14), fz + 0.001, 1, _tileUv(0.1)),
      const _Look(_ink),
    ).moved(_at(x, y, 0)),
    // The plug and its strain relief.
    _Pc(
      agLathe([
        (fz + 0.004, 0.0055),
        (fz + 0.026, 0.0055),
        (fz + 0.034, 0.003),
        (fz + 0.034, 0),
      ], seg: 10),
      look,
    ).moved(_at(x, y, 0)),
    _Pc(
      _tube(
        _smooth([
          _v(x, y, fz + 0.034),
          _v(x, y - 0.002, fz + 0.046),
          _v(x + 0.016 * s, 0.009, fz + 0.075),
          _v(x + 0.05 * s, 0.0025, fz + 0.095),
          _v(px, 0.003, pBack + 0.035),
          _v(px, 0.0055, pBack + 0.012),
          _v(px, zr, pBack),
        ], n: 5),
        0.0022,
        caps: false,
      ),
      _Look(col),
    ),
    // The probe, lying along the meter's side, its tip to the back.
    ..._moved([
      _Pc(
        agLathe(
          [
            (0, 0),
            (0, 0.0028),
            (0.012, 0.0042),
            (0.072, 0.0046),
            (0.074, zr),
            (0.08, zr),
            (0.082, 0.004),
            (0.098, 0.003),
            (0.098, 0),
          ],
          seg: 10,
          rep: 0.05,
        ),
        look,
      ),
      _Pc(
        agLathe([(0.098, 0.0009), (0.118, 0.0009), (0.124, 0)], seg: 6),
        const _Look(_metal),
      ),
    ], _along(_v(px, zr, pBack), _v(0, 0, -1))),
  ];
}

// ---------------------------------------------------------- tape deck

/// The reel-to-reel deck: an upright box between wooden cheeks, a
/// brushed deck plate with two 7 inch reels (one fuller), the tape
/// round two guide rollers over the head block, two VU meters with a
/// counter between, piano keys and knobs.
void _reelDeck(ShapeKit k) {
  const c = _deckCols;
  const w = 0.39, h = 0.44, d = 0.2, fz = d / 2, pz = fz + 0.0015;
  const cw = 0.015;
  final box = _Look(c.body, tex: 'vt_brushed');
  final plate = _Look(c.trim, tex: 'vt_brushed');
  const wood = _Look(_wood, tex: 'vt_wood');
  final cheek = <_P>[
    (-fz - 0.006, 0),
    (fz + 0.006, 0),
    (fz + 0.006, h + 0.01),
    (-fz - 0.006, h + 0.01),
  ];
  final ps = <_Pc>[
    _Pc(
      _alongX(
        [(-fz, 0), (fz, 0), (fz, h), (-fz, h)],
        -w / 2,
        w / 2,
        skip: {0},
        left: false,
        right: false,
        rep: 0.2,
      ),
      box,
    ),
    _Pc(
      _alongX(cheek, w / 2, w / 2 + cw, skip: {0}, left: false, rep: 0.3),
      wood,
    ),
    _Pc(
      _alongX(cheek, -w / 2 - cw, -w / 2, skip: {0}, right: false, rep: 0.3),
      wood,
    ),
    _plate(_rr(0, 0.315, 0.37, 0.24, 0.004), fz, 0.0015, plate, bevel: 0),
    for (final (x, pack) in [(-0.1, 0.06), (0.1, 0.042)])
      ..._reel(x, 0.335, pz, pack),
    // The head block, the guide rollers and the tape.
    _Pc(
      _prism(_rr(0, 0.211, 0.1, 0.022, 0.003), pz, pz + 0.024, bevel: 0.002),
      _Look(c.accent, tex: 'vt_brushed'),
    ),
    for (final x in [-0.075, 0.075])
      _Pc(
        _cyl(0.009, pz, pz + 0.026, back: false),
        const _Look(_metal),
      ).moved(_at(x, 0.237, 0)),
    _Pc(_tape(pz + 0.0135), const _Look(_tapeBrown)),
    // The meters, the counter, the keys and knobs.
    for (final x in [-0.07, 0.07])
      ..._screen(
        _rr(x, 0.14, 0.09, 0.056, 0.004),
        _rr(x, 0.14, 0.078, 0.046, 0.003),
        fz,
        _Look(c.accent, tex: 'vt_brushed'),
        const _Look(_pic, tex: 'vt_vu', alt: 'vt_vuPeak'),
        h: 0.004,
      ),
    _plate(
      _rr(0, 0.14, 0.034, 0.013, 0.001, seg: 1),
      fz,
      0.002,
      const _Look(_pic, tex: 'vt_counter'),
    ),
    for (var i = 0; i < 6; i++)
      _button(
        _rr(-0.075 + i * 0.03, 0.065, 0.026, 0.022, 0.002),
        fz,
        0.007,
        i == 5 ? const _Look(_knobRed, tex: 'vt_rubber') : plate,
      ),
    for (final x in [-0.155, 0.155])
      for (final y in [0.065, 0.14])
        ..._knob(x, y, fz, 0.013, 0.013, c.accent, skirt: 0.017),
    for (final x in [-0.16, 0.16])
      ..._knob(x, 0.218, pz, 0.009, 0.01, c.accent),
    _cord(0.12, 0.04, -fz),
  ];
  _add(k, ps);
}

/// A tape reel at ([x], [y]) on a deck face at [z0]: its spindle, two
/// flanges with windows, the tape wound [pack] round between them, its
/// hub.
List<_Pc> _reel(double x, double y, double z0, double pack) {
  const r = 0.0889;
  final o = _circle(0, 0, r, seg: 20);
  return _moved([
    _Pc(
      _cyl(0.008, z0, z0 + 0.008, front: false, back: false),
      const _Look(_metal),
    ),
    _Pc(
      _prism(o, z0 + 0.008, z0 + 0.0095, back: true, fit: true),
      const _Look(_pic, tex: 'vt_reel'),
    ),
    _Pc(
      _cyl(pack, z0 + 0.0095, z0 + 0.0175, front: false, back: false, seg: 16),
      const _Look(_tapeBrown),
    ),
    _Pc(
      _prism(o, z0 + 0.0175, z0 + 0.019, back: true, fit: true),
      const _Look(_pic, tex: 'vt_reel'),
    ),
    _Pc(
      _cyl(0.012, z0 + 0.019, z0 + 0.026, back: false, seg: 10),
      const _Look(_metal),
    ),
  ], _at(x, y, 0));
}

/// The tape from the left reel's pack under the two rollers to the
/// right reel's, at depth [z] (6.4 mm wide across z).
AgGeo _tape(double z) {
  const rr = 0.0096;
  final pts = <Vector3>[
    _v(-0.1, 0.275, z),
    _v(-0.0846, 0.2374, z),
    for (final a in [200.0, 225.0, 250.0])
      _v(
        -0.075 + rr * math.cos(a * math.pi / 180),
        0.237 + rr * math.sin(a * math.pi / 180),
        z,
      ),
    _v(-0.075, 0.237 - rr, z),
    _v(0.075, 0.237 - rr, z),
    for (final a in [290.0, 315.0, 340.0])
      _v(
        0.075 + rr * math.cos(a * math.pi / 180),
        0.237 + rr * math.sin(a * math.pi / 180),
        z,
      ),
    _v(0.0846, 0.2374, z),
    _v(0.1, 0.293, z),
  ];
  return agTube(
    pts,
    0.0003,
    r2: 0.0032,
    sides: 4,
    up: _v(0, 0, 1),
    caps: false,
  );
}

// ---------------------------------------------------- transistor radio

/// The transistor radio: a rounded box, a perforated grille, a round
/// dial in a chrome ring with a centre knob, a volume wheel in its side,
/// a chrome handle and a telescopic antenna. Clear: its speaker, board,
/// tuning capacitor, battery and ferrite rod.
void _transistor(ShapeKit k) {
  const c = _transCols;
  const w = 0.2, h = 0.13, d = 0.06, fz = d / 2, dy = 0.064;
  final shell = _Look(c.body, tex: 'vt_plastic');
  final chrome = _Look(c.accent, tex: 'vt_brushed');
  final ps = <_Pc>[
    _Pc(
      _prism(
        _rr(0, h / 2, w, h, 0.022, seg: 4),
        -fz,
        fz,
        bevel: 0.004,
        back: true,
      ),
      shell,
    ),
    _plate(
      _rr(-0.045, dy, 0.09, 0.1, 0.01),
      fz,
      0.0015,
      _Look(c.trim, tex: 'vt_perf'),
    ),
    _Pc(
      _ringZ(0.036, 0.04, fz, fz + 0.004, seg: 16, back: false),
      chrome,
    ).moved(_at(0.052, dy, 0)),
    _Pc(
      _capGeo(
        _circle(0.052, dy, 0.0355, seg: 16),
        fz + 0.0015,
        1,
        _fitUv(_circle(0.052, dy, 0.0355, seg: 16)),
      ),
      const _Look(_pic, tex: 'vt_dialAm', alt: 'vt_dialFm'),
    ),
    ..._knob(0.052, dy, fz + 0.0015, 0.009, 0.008, c.accent),
    // The volume wheel in the right side.
    ..._moved(_knob(0.0, 0.055, 0, 0.009, 0.005, c.trim), _rightWall(w / 2)),
    // The handle on mounts in each side.
    for (final m in [_rightWall(w / 2), _leftWall(-w / 2)])
      _Pc(_cyl(0.007, 0, 0.003, back: false), chrome).moved(m * _at(0, 0.1, 0)),
    _Pc(
      _tube(
        _smooth([
          _v(-w / 2 - 0.003, 0.1, 0),
          _v(-w / 2 - 0.009, 0.104, 0),
          _v(-w / 2 - 0.012, 0.13, 0),
          _v(-w / 2 + 0.01, 0.156, 0),
          _v(0, 0.158, 0),
          _v(w / 2 - 0.01, 0.156, 0),
          _v(w / 2 + 0.012, 0.13, 0),
          _v(w / 2 + 0.009, 0.104, 0),
          _v(w / 2 + 0.003, 0.1, 0),
        ]),
        0.004,
        sides: 8,
        caps: false,
      ),
      chrome,
    ),
    // The antenna: a knuckle on top, three sections and a tip.
    _Pc(
      _cyl(0.005, 0, 0.006, back: false),
      chrome,
    ).moved(_upAt(0.07, h, -0.018)),
    ..._antenna(_v(0.07, h + 0.006, -0.018), chrome),
    // Inside.
    ..._speakerBack(0.04, fz, 0.026).map((p) => p.moved(_at(-0.045, dy, 0))),
    _Pc(
      _prism(
        _rr(0.052, dy, 0.032, 0.03, 0.002, seg: 1),
        -0.012,
        fz - 0.006,
        back: true,
      ),
      const _Look(_metal, inside: true),
    ),
    ..._board(
      _rr(0, dy, 0.17, 0.1, 0.006),
      -0.02,
      chips: const [(-0.03, 0.02, 0.014, 0.01), (0.02, -0.025, 0.012, 0.008)],
    ),
    _Pc(
      _prism(
        _rr(0.06, 0.022, 0.044, 0.024, 0.002, seg: 1),
        -0.014,
        0.012,
        back: true,
      ),
      const _Look(_cellRed, inside: true),
    ),
    for (final z in [-0.006, 0.004])
      _Pc(
        _cyl(0.003, 0, 0.003, back: false),
        const _Look(_metal, inside: true),
      ).moved(_rightAt(0.082, 0.022, z)),
    _Pc(
      _cyl(0.0045, -0.07, 0.07, seg: 10),
      const _Look(_ferrite, inside: true),
    ).moved(_rightAt(0, 0.112, 0)),
    _Pc(
      _ringZ(0.0047, 0.0065, -0.015, 0.015, seg: 10),
      const _Look(_copper, inside: true),
    ).moved(_rightAt(0, 0.112, 0)),
  ];
  _add(k, ps);
}

/// A telescopic antenna from [o], leaning up and to the left.
List<_Pc> _antenna(Vector3 o, _Look look) {
  final dir = _v(-0.45, 0.88, -0.15)..normalize();
  final ps = <_Pc>[];
  var z = 0.004;
  for (final (l, r) in [(0.06, 0.0032), (0.055, 0.0025), (0.05, 0.0018)]) {
    ps.add(_Pc(_cyl(r, z, z + l, back: z == 0.004, seg: 8), look));
    z += l;
  }
  ps.add(
    _Pc(
      agLathe([
        (z, 0.0018),
        (z + 0.0015, 0.0032),
        (z + 0.004, 0.0032),
        (z + 0.0055, 0),
      ], seg: 8),
      look,
    ),
  );
  return _moved(ps, _along(o, dir));
}

// ------------------------------------------------------ tray of valves

/// A wooden tray lined with felt: valves standing (an octal, a tall
/// shouldered one, a metal can valve, miniatures) and one lying down,
/// resistors and capacitors with their wire leads, a can capacitor.
void _valveTray(ShapeKit k) {
  const c = _trayCols;
  const w = 0.34, d = 0.24, wall = 0.01, top = 0.045, floor = 0.012;
  final wood = _Look(c.body, tex: 'vt_wood');
  final ix = w / 2 - wall, iz = d / 2 - wall;
  final outer = _rr(0, 0, w, d, 0.006, seg: 2);
  final g = _prism(outer, 0, top, top: false, rep: 0.3);
  g.tris.addAll(_holed(outer, top, -ix, -iz, ix, iz, rep: 0.3).tris);
  // (The inner walls, facing in.)
  final inner = <_P>[(-ix, -iz), (ix, -iz), (ix, iz), (-ix, iz)];
  for (var i = 0; i < 4; i++) {
    final a = inner[i], b = inner[(i + 1) % 4];
    final mx = (a.$1 + b.$1) / 2, my = (a.$2 + b.$2) / 2;
    g.quad(
      _vp(a, floor),
      _vp(b, floor),
      _vp(b, top),
      _vp(a, top),
      (0, 0),
      (2, 0),
      (2, 0.1),
      (0, 0.1),
      _v(-mx, -my, 0),
    );
  }
  final ps = <_Pc>[
    _Pc(g, wood).moved(_upAt(0, 0, 0)),
    _Pc(
      _capGeo(inner, floor, 1, _tileUv(0.12)),
      _Look(c.fabric!, tex: 'vt_cloth'),
    ).moved(_upAt(0, 0, 0)),
  ];
  const y0 = floor;
  // Standing valves: (x, z, kind).
  for (final (x, z, kind) in const [
    (-0.12, -0.06, 0),
    (-0.065, -0.06, 1),
    (-0.015, -0.065, 2),
    (0.03, -0.07, 3),
    (0.062, -0.06, 3),
    (-0.04, 0.035, 3),
  ]) {
    ps.addAll(_moved(_valve(kind, c), _upAt(x, y0, z)));
  }
  // A miniature lying on its side.
  ps.addAll(
    _moved(
      _valve(3, c),
      _along(_v(-0.135, y0 + 0.009, 0.06), _v(1, 0, 0.1)..normalize()) *
          Matrix4.rotationZ(math.pi / 10),
    ),
  );
  // Resistors and capacitors: (x, z, turn, picture or null: a capacitor).
  for (final (x, z, a, tex) in const [
    (0.02, 0.012, 0.35, 'vt_resA'),
    (0.1, -0.015, -0.5, 'vt_resB'),
    (0.05, 0.068, 1.35, 'vt_resC'),
    (0.11, -0.078, 0.05, null),
    (-0.02, 0.088, 0.18, null),
  ]) {
    ps.addAll(_part(x, y0, z, a, tex, c));
  }
  // The can capacitor, standing.
  ps.addAll(
    _moved([
      _Pc(
        agLathe(
          [
            (0, 0.011),
            (0.036, 0.011),
            (0.038, 0.0095),
            (0.04, 0.011),
            (0.044, 0.011),
            (0.046, 0.008),
            (0.046, 0),
          ],
          seg: 12,
          rep: 0.05,
        ),
        const _Look(_metal, tex: 'vt_brushed'),
      ),
    ], _upAt(0.13, y0, 0.072)),
  );
  _add(k, ps);
}

/// A valve built standing along +z from 0: 0 an octal (bakelite base,
/// domed glass), 1 a tall shouldered one, 2 a metal can valve, 3 a
/// miniature (glass to the bottom, a pip on top).
List<_Pc> _valve(int kind, _Cols c) {
  const glass = _Look(_pic, tex: 'vt_valve');
  final base = _Look(c.trim, tex: 'vt_plastic');
  switch (kind) {
    case 0:
    case 1:
      final br = kind == 0 ? 0.016 : 0.017, bh = kind == 0 ? 0.022 : 0.025;
      final List<_P> prof = kind == 0
          ? const [
              (0, 0.0145),
              (0.006, 0.015),
              (0.058, 0.015),
              (0.072, 0.012),
              (0.08, 0.006),
              (0.083, 0),
            ]
          : const [
              (0, 0.012),
              (0.012, 0.016),
              (0.04, 0.021),
              (0.068, 0.021),
              (0.088, 0.013),
              (0.097, 0.005),
              (0.099, 0),
            ];
      final gh = prof.last.$1;
      return [
        _Pc(_cyl(br, 0, bh, back: false, seg: 12), base),
        _Pc(
          _uvFrom(
            agLathe([for (final (z, r) in prof) (bh + z, r)], seg: 12),
            bh,
            gh,
          ),
          glass,
        ),
      ];
    case 2:
      return [
        _Pc(_cyl(0.016, 0, 0.012, back: false, seg: 12), base),
        _Pc(
          agLathe(
            [
              (0.012, 0.014),
              (0.06, 0.014),
              (0.063, 0.011),
              (0.063, 0.004),
              (0.069, 0.004),
              (0.07, 0),
            ],
            seg: 12,
            rep: 0.05,
          ),
          const _Look(_bakelite, tex: 'vt_brushed'),
        ),
      ];
    default:
      return [
        _Pc(
          _uvFrom(
            agLathe(const [
              (0, 0.0085),
              (0.003, 0.009),
              (0.042, 0.009),
              (0.048, 0.006),
              (0.05, 0.002),
              (0.053, 0.0012),
              (0.054, 0),
            ], seg: 10),
            0,
            0.054,
          ),
          glass,
        ),
      ];
  }
}

/// [g]'s picture laid along z from [z0] ([h] tall) and four times round.
AgGeo _uvFrom(AgGeo g, double z0, double h) {
  final out = AgGeo();
  for (final (a, b, c, _, _, _) in g.tris) {
    AgP uv(Vector3 p) {
      final t = math.atan2(p.y, p.x) / (2 * math.pi);
      return (((t % 1) + 1) % 1 * 4, ((p.z - z0) / h).clamp(0.0, 0.999));
    }

    var ua = uv(a), ub = uv(b), uc = uv(c);
    // (A triangle across the seam keeps its texels together.)
    final hi = math.max(ua.$1, math.max(ub.$1, uc.$1));
    AgP fix(AgP u) => hi - u.$1 > 2 ? (u.$1 + 4, u.$2) : u;
    ua = fix(ua);
    ub = fix(ub);
    uc = fix(uc);
    out.tris.add((a, b, c, ua, ub, uc));
  }
  return out;
}

/// A resistor ([tex]: its bands) or an axial capacitor (null) lying on
/// the floor at ([x], [y], [z]) turned [a], its leads bent down to the
/// floor.
List<_Pc> _part(double x, double y, double z, double a, String? tex, _Cols c) {
  final cap = tex == null;
  final r = cap ? 0.0042 : 0.0028, l = cap ? 0.022 : 0.018;
  final dir = _v(math.cos(a), 0, -math.sin(a));
  final side = _v(0, 1, 0).cross(dir)..normalize();
  final m = _frame(_v(x, y + r, z) - dir * (l / 2), side, _v(0, 1, 0));
  final body = agLathe(
    [
      (0, 0),
      (0, r * 0.65),
      (l * 0.06, r),
      (l * 0.94, r),
      (l, r * 0.65),
      (l, 0),
    ],
    seg: 8,
    rep: l,
    a0: math.pi / 8,
  );
  final lead = const _Look(_metal);
  const lr = 0.0004;
  List<Vector3> leg(double z0, double s) => [
    _v(0, 0, z0),
    _v(0, 0, z0 + s * 0.004),
    _v(0, -r + lr, z0 + s * 0.008),
    _v(0, -r + lr, z0 + s * 0.026),
  ];
  return _moved([
    _Pc(body, cap ? _Look(c.accent, tex: 'vt_sleeve') : _Look(_pic, tex: tex)),
    _Pc(_tube(leg(0, -1), lr, sides: 6, capStart: false), lead),
    _Pc(_tube(leg(l, 1), lr, sides: 6, capStart: false), lead),
  ], m);
}
