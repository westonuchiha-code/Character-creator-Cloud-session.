part of 'cleartech_objects.dart';

// Phones, the pager, the TV and the cameras.

/// A device's top wall at height [y] (local x across, local y toward
/// its back, local z up).
Matrix4 _topWall(double y) => _frame(_v(0, y, 0), _v(1, 0, 0), _v(0, 0, -1));

/// A device's back face at depth [z] (local x to its left seen from the
/// front, local z out of the back).
Matrix4 _backFace(double z) => _frame(_v(0, 0, z), _v(-1, 0, 0), _v(0, 1, 0));

/// A device's right wall at [x] (local x toward its back, z out).
Matrix4 _rightWall(double x) => _frame(_v(x, 0, 0), _v(0, 0, -1), _v(0, 1, 0));

_Look _shellOf(_Cols c) => _Look(c.body, tex: 'ct_shell');
_Look _rubberOf(_Cols c) => _Look(c.trim, tex: 'ct_rubber');

/// The plain bottom a clear shell shows ([o] in x and -z, at y = 0).
_Pc _clearBottom(List<_P> o, _Cols c) => _Pc(
  _capGeo(o, 0, 1, _tileUv(0.1)).moved(_upAt(0, 0, 0)),
  _Look(c.body, inside: true),
);

// ------------------------------------------------------------ cordless

/// The cordless phone: a wedge base with a light and a button, the
/// handset lying in it face up (antenna, LCD, keypad, earpiece, mic);
/// a cord from the base's back. Clear: boards and chips, the handset's
/// two cells and speaker, the base's charging coil and capacitors.
void _cordless(ShapeKit k) {
  const c = _cordCols;
  final shell = _shellOf(c), rubber = _rubberOf(c);
  const bx = 0.055, bz = 0.075, hf = 0.02, hb = 0.05, ch = 0.004;
  final prof = <_P>[
    (-bz, 0),
    (bz, 0),
    (bz, hf - ch),
    (bz - ch, hf),
    (-bz + ch, hb),
    (-bz, hb - ch),
  ];
  // The slope's frame: x across, y up it toward the back, z out of it.
  final s0 = _v(0, hf, bz - ch), s1 = _v(0, hb, -bz + ch);
  final up = (s1 - s0)..normalize();
  final mid = (s0 + s1) * 0.5;
  final nrm = _v(1, 0, 0).cross(up);
  Matrix4 onSlope(double along, double off) =>
      _frame(mid + up * along + nrm * off, _v(1, 0, 0), up);
  final ps = <_Pc>[
    _Pc(_alongX(prof, -bx, bx, skip: {0}), shell),
    // The base's light and page button, in front of the handset.
    ..._moved([
      _button(_circle(-0.04, 0, 0.0032, seg: 8), 0, 0.0015, _Look(c.accent)),
      _button(_pill(0.04, 0, 0.012, 0.005), 0, 0.002, rubber),
    ], onSlope(-0.05, 0)),
    // Its cord.
    _Pc(
      _tube(
        _smooth([
          _v(0.03, 0.015, -bz),
          _v(0.03, 0.015, -bz - 0.012),
          _v(0.036, 0.006, -bz - 0.03),
          _v(0.06, 0.0025, -bz - 0.06),
          _v(0.11, 0.0025, -bz - 0.075),
          _v(0.16, 0.0025, -bz - 0.06),
        ]),
        0.0022,
        capStart: false,
      ),
      const _Look(_wireDark),
    ),
    // Inside the base.
    ..._moved([
      ..._board(
        _rr(0, 0.005, 0.09, 0.12, 0.004),
        0.003,
        chips: const [
          (-0.025, -0.035, 0.012, 0.01),
          (0.02, -0.03, 0.008, 0.008),
        ],
      ),
      ..._coilPart(0.012, 0.0045, 0.014).map((p) => p.moved(_at(0, 0.04, 0))),
      ..._capacitor(
        0.005,
        0.0045,
        0.012,
      ).map((p) => p.moved(_at(-0.03, 0.025, 0))),
      ..._capacitor(
        0.004,
        0.0045,
        0.01,
        c: _capDark,
      ).map((p) => p.moved(_at(0.028, 0.03, 0))),
    ], _upAt(0, 0, 0)),
    _clearBottom(_rr(0, 0, bx * 2, bz * 2, 0.002, seg: 1), c),
    // The handset, 2 mm off the slope.
    ..._moved(_handset(c), onSlope(0.006, 0.002)),
  ];
  _add(k, ps, Matrix4.rotationY(0.3));
}

/// The cordless handset, built facing +z, its back on z = 0, its
/// antenna end up (+y).
List<_Pc> _handset(_Cols c) {
  const w = 0.05, l = 0.2, t = 0.024, bevel = 0.004;
  final shell = _shellOf(c), rubber = _rubberOf(c);
  final o = _rr(0, 0, w, l, 0.012, seg: 4);
  return [
    _Pc(_prism(o, 0, t, bevel: bevel, back: true), shell),
    _plate(
      _rr(0, 0.078, 0.022, 0.009, 0.0035),
      t,
      0.0012,
      _Look(c.trim, tex: 'ct_slots'),
    ),
    ..._screen(
      _rr(0, 0.052, 0.036, 0.024, 0.003),
      _rr(0, 0.052, 0.03, 0.018, 0.0015),
      t,
      const _Look(_ink),
      const _Look(_pic, tex: 'ct_lcdCordA', alt: 'ct_lcdCordB'),
    ),
    for (final x in [-0.013, 0.013])
      _button(_pill(x, 0.031, 0.011, 0.005), t, 0.002, rubber),
    _button(_circle(0, 0.031, 0.0045, seg: 10), t, 0.0022, _Look(c.accent)),
    ..._keys(
      [
        for (var r = 0; r < 4; r++)
          for (var col = 0; col < 3; col++)
            (
              -0.0135 + col * 0.0135,
              0.014 - r * 0.0115,
              0.011,
              0.008,
              col,
              r,
              1.0,
            ),
      ],
      t,
      0.0022,
      3,
      4,
      _Look(c.trim, tex: 'ct_keypad'),
    ),
    _plate(
      _rr(0, -0.08, 0.012, 0.006, 0.0025),
      t,
      0.001,
      _Look(c.trim, tex: 'ct_grille'),
    ),
    // The antenna on its top end.
    _Pc(
      agLathe([
        (0, 0.0045),
        (0.03, 0.0045),
        (0.03, 0.003),
        (0.056, 0.0027),
        (0.057, 0.0034),
        (0.06, 0.0034),
        (0.061, 0),
      ], seg: 10).moved(_upAt(0.007, l / 2, 0.01)),
      _Look(c.accent),
    ),
    // Inside: two cells under the board, the board and its chips, the
    // screen's module, the earpiece's speaker.
    for (final x in [-0.0055, 0.0055])
      ..._moved(_cell(0.005, 0, 0.044), _upAt(x, -0.077, 0.0068)),
    ..._board(
      _rr(0, 0.012, 0.04, 0.166, 0.006),
      0.012,
      chips: const [
        (0, 0.018, 0.012, 0.01),
        (-0.01, -0.006, 0.008, 0.008),
        (0.01, -0.03, 0.01, 0.006),
        (-0.008, -0.055, 0.008, 0.006),
      ],
    ),
    _Pc(
      _prism(_rr(0, 0.052, 0.032, 0.02, 0.002), 0.0135, t - 0.0025),
      const _Look(_glassDark, inside: true),
    ),
    _Pc(
      _cyl(0.008, 0.0135, 0.019, back: false),
      const _Look(_magnet, inside: true),
    ).moved(_at(0, 0.078, 0)),
  ];
}

// ---------------------------------------------------------- slim phone

/// The slim corded phone: a long low base, the one-piece handset lying
/// on it face up (earpiece, keypad, mouthpiece), its curly cord out of
/// the handset's foot round into the base's side. Clear: boards, the
/// base's bell, the handset's speaker and mic.
///
/// The handset and the cord are parts of their own: a game takes the
/// handset off (its node's axes are its own: +y to the earpiece, +z out
/// of its face, 0 at the middle of its back), and stretches the cord to
/// wherever it goes (its node stands where the cord leaves the base, +y
/// to the handset's foot).
void _slimPhone(ShapeKit k) {
  const c = _slimCols;
  final shell = _shellOf(c), rubber = _rubberOf(c);
  const bx = 0.04, bz = 0.11, hf = 0.022, hb = 0.04, ch = 0.004;
  final prof = <_P>[
    (-bz, 0),
    (bz, 0),
    (bz, hf - ch),
    (bz - ch, hf),
    (-bz + ch, hb),
    (-bz, hb - ch),
  ];
  final s0 = _v(0, hf, bz - ch), s1 = _v(0, hb, -bz + ch);
  final up = (s1 - s0)..normalize();
  final mid = (s0 + s1) * 0.5;
  final nrm = _v(1, 0, 0).cross(up);
  Matrix4 onSlope(double along, double off) =>
      _frame(mid + up * along + nrm * off, _v(1, 0, 0), up);
  // (The handset lies 3.5 mm off the slope: over the hook button.)
  // The handset's foot, where the cord leaves it (in the world).
  const hl = 0.21, ht = 0.026;
  final foot = onSlope(0, 0.0035).transformed3(_v(0, -hl / 2, ht * 0.45));
  final away = -up;
  final cord = [
    foot,
    foot + away * 0.012,
    foot + away * 0.028 + _v(0.02, -0.006, 0),
    _v(bx + 0.03, 0.012, bz - 0.02),
    _v(bx + 0.03, 0.012, bz - 0.07),
    _v(bx + 0.014, 0.012, bz - 0.1),
    _v(bx, 0.012, bz - 0.1),
  ];
  final straightA = [cord[0], cord[1]];
  final straightB = [cord[5], cord[6]];
  final cordLook = _Look(c.accent, group: 'cord');
  final ps = <_Pc>[
    _Pc(_alongX(prof, -bx, bx, skip: {0}), shell),
    ..._moved([
      _button(_pill(0, 0, 0.018, 0.006), 0, 0.002, rubber),
    ], onSlope(-0.085, 0)),
    _Pc(_tube(straightA, 0.002, capStart: false), cordLook),
    _Pc(_tube(straightB, 0.002, caps: false), cordLook),
    _Pc(
      _tube(
        _coil(cord.sublist(1, 6), coil: 0.0035, pitch: 0.0042),
        0.0012,
        sides: 4,
      ),
      cordLook,
    ),
    // Inside the base: its board and bell.
    ..._moved([
      ..._board(
        _rr(0, 0.0, 0.064, 0.19, 0.004),
        0.003,
        chips: const [(-0.015, 0.03, 0.012, 0.01), (0.015, -0.04, 0.01, 0.008)],
      ),
      _Pc(
        agLathe([
          (0.0045, 0.016),
          (0.008, 0.015),
          (0.013, 0.01),
          (0.015, 0),
        ], seg: 14),
        const _Look(_metal, inside: true),
      ).moved(_at(0, 0.05, 0)),
      ..._capacitor(0.005, 0.0045, 0.01).map((p) => p.moved(_at(0, -0.01, 0))),
    ], _upAt(0, 0, 0)),
    _clearBottom(_rr(0, 0, bx * 2, bz * 2, 0.002, seg: 1), c),
    for (final p in _moved(_slimHandset(c, hl, ht), onSlope(0, 0.0035)))
      p.on('handset'),
  ];
  final yaw = Matrix4.rotationY(-0.35);
  _add(k, ps, yaw);
  final lies = yaw.multiplied(onSlope(0, 0.0035));
  k.movable(
    'handset',
    Movable(
      lies.getTranslation(),
      rest: Quaternion.fromRotation(lies.getRotation()),
      clears: true,
      info: const {
        'comesOff': true,
        'earpiece': [0, 0.08, 0.026],
        'mouthpiece': [0, -0.08, 0.026],
        'cordAt': [0, -0.105, 0.0117],
      },
    ),
  );
  final from = yaw.transformed3(cord.last);
  final along = yaw.transformed3(cord.first) - from;
  k.movable(
    'cord',
    Movable(
      from,
      rest: Quaternion.fromTwoVectors(_v(0, 1, 0), along.normalized()),
      // (With the handset off, the held one's own cord comes from here:
      // [slimCordPiece].)
      info: const {'goesWith': 'handset'},
    ),
  );
}

/// The slim corded phone's handset alone, in its own colours and its own
/// axes (its node's in [_slimPhone]): each piece's mesh, colour and
/// picture. What a character holds of it.
List<({Mesh mesh, int colour, String? tex})> slimHandsetPieces() => [
  for (final p in _slimHandset(_slimCols, 0.21, 0.026))
    if (!p.look.inside && p.geo.tris.isNotEmpty)
      (
        mesh: p.geo.build(Matrix4.identity()),
        colour: p.look.colour,
        tex: p.look.tex,
      ),
];

/// The phone's cord drawn out, for a handset that is off it: coils along
/// +y from 0 to 1 m, to be turned to the phone and stretched along y.
({Mesh mesh, int colour}) slimCordPiece() {
  const turns = 56, round = 5;
  return (
    mesh: _tube(
      [
        for (var i = 0; i <= turns * round; i++)
          () {
            final a = 2 * math.pi * i / round;
            // (in to the middle at its ends)
            final t = i / (turns * round);
            final r = 0.0042 * math.min(1, math.min(t, 1 - t) * turns / 2);
            return _v(r * math.cos(a), t, r * math.sin(a));
          }(),
      ],
      0.0013,
      sides: 3,
    ).build(Matrix4.identity()),
    colour: _slimCols.accent,
  );
}

/// The one-piece handset: wider at the ear and the mouth, a keypad in
/// its waist.
List<_Pc> _slimHandset(_Cols c, double l, double t) {
  final shell = _shellOf(c);
  const half = <_P>[
    (0.0, -0.105),
    (0.02, -0.105),
    (0.0265, -0.099),
    (0.0275, -0.082),
    (0.022, -0.058),
    (0.021, 0.0),
    (0.022, 0.058),
    (0.0275, 0.082),
    (0.0265, 0.099),
    (0.02, 0.105),
    (0.0, 0.105),
  ];
  final o = <_P>[
    for (final p in half) p,
    for (final (x, y) in half.reversed.skip(1).take(half.length - 2)) (-x, y),
  ];
  return [
    _Pc(_prism(o, 0, t, bevel: 0.004, back: true), shell),
    _plate(
      _circle(0, 0.08, 0.014, seg: 14),
      t,
      0.0012,
      _Look(c.trim, tex: 'ct_grille'),
    ),
    _plate(
      _circle(0, -0.08, 0.011, seg: 12),
      t,
      0.0012,
      _Look(c.trim, tex: 'ct_grille'),
    ),
    ..._keys(
      [
        for (var r = 0; r < 4; r++)
          for (var col = 0; col < 3; col++)
            (
              -0.012 + col * 0.012,
              0.03 - r * 0.014,
              0.0095,
              0.009,
              col,
              r,
              1.0,
            ),
      ],
      t,
      0.0025,
      3,
      4,
      _Look(c.trim, tex: 'ct_keypad'),
    ),
    // Inside: its board, the speaker and the mic.
    ..._board(
      _rr(0, 0, 0.032, 0.13, 0.004),
      0.006,
      chips: const [(0, 0.02, 0.012, 0.01), (0, -0.03, 0.01, 0.008)],
    ),
    _Pc(
      _cyl(0.011, 0.004, 0.018, back: true),
      const _Look(_magnet, inside: true),
    ).moved(_at(0, 0.08, 0)),
    _Pc(
      _cyl(0.006, 0.004, 0.012, back: true),
      const _Look(_metal, inside: true),
    ).moved(_at(0, -0.08, 0)),
  ];
}

// --------------------------------------------------------------- pager

/// The pager, standing: a wide LCD, three buttons under it, one on top,
/// a clip on its back. Clear: board, chips, its cell, the buzzer motor.
void _pager(ShapeKit k) {
  const c = _pagerCols;
  final shell = _shellOf(c), rubber = _rubberOf(c);
  const w = 0.064, h = 0.046, t = 0.017;
  final o = _rr(0, 0, w, h, 0.008, seg: 3);
  final ps = <_Pc>[
    _Pc(_prism(o, 0, t, bevel: 0.003, back: true), shell),
    ..._screen(
      _rr(0, 0.007, 0.052, 0.02, 0.003),
      _rr(0, 0.007, 0.046, 0.014, 0.0015),
      t,
      const _Look(_ink),
      const _Look(_pic, tex: 'ct_lcdPagerA', alt: 'ct_lcdPagerB'),
    ),
    for (final x in [-0.016, 0.0, 0.016])
      _button(
        _pill(x, -0.0125, 0.011, 0.0055),
        t,
        0.002,
        x == 0 ? _Look(c.accent) : rubber,
      ),
    ..._moved([
      _button(_pill(0.008, -0.0085, 0.014, 0.006), 0, 0.0025, _Look(c.accent)),
    ], _topWall(h / 2)),
    // The clip on its back: a bridge up top, the spring plate.
    _Pc(
      _prism(_rr(0, 0.015, 0.022, 0.008, 0.002), -0.003, 0, top: false),
      rubber,
    ),
    _Pc(
      _prism(
        _rr(0, 0.001, 0.024, 0.036, 0.004),
        -0.0055,
        -0.003,
        bevel: 0.0008,
        back: true,
      ),
      rubber,
    ),
    // Inside.
    ..._board(
      _rr(0, 0.0, 0.052, 0.034, 0.005),
      0.004,
      chips: const [(-0.014, 0.006, 0.01, 0.008), (0.008, 0.004, 0.006, 0.006)],
    ),
    ..._moved(_cell(0.0045, 0, 0.044), _rightAt(-0.022, -0.012, 0.0105)),
    _Pc(
      _prism(
        _rr(0, 0.007, 0.046, 0.014, 0.0015),
        0.009,
        t - 0.0025,
        back: true,
      ),
      const _Look(_glassDark, inside: true),
    ),
    _Pc(
      _cyl(0.003, 0, 0.01).moved(_rightAt(0.012, -0.0025, 0.0095)),
      const _Look(_metal, inside: true),
    ),
    _Pc(
      _prism(
        [
          for (var a = 0; a <= 6; a++)
            (
              0.0032 * math.cos(math.pi * a / 6),
              0.0032 * math.sin(math.pi * a / 6),
            ),
        ],
        0,
        0.003,
        back: true,
      ).moved(_rightAt(0.0225, -0.0025, 0.0095)),
      const _Look(_metal, inside: true),
    ),
  ];
  _add(k, ps, _at(0, h / 2, 0) * Matrix4.rotationY(-0.25));
}

// ------------------------------------------------------------------ TV

/// A picture tube behind a face at [zf]: its funnel from [front] (the
/// screen's size) back to its neck at [zn], the neck to [zb], the yoke
/// round the neck and its socket; its middle at ([cx], [cy]).
List<_Pc> _tube3(
  List<_P> front,
  double zf,
  double zn,
  double zb,
  double cx,
  double cy,
  double neck,
) {
  final n = front.length;
  final back = [
    for (final (x, y) in front)
      () {
        final a = math.atan2(y - cy, x - cx);
        return (cx + 2 * neck * math.cos(a), cy + 2 * neck * math.sin(a));
      }(),
  ];
  final mid = [
    for (var i = 0; i < n; i++)
      (
        cx + (front[i].$1 - cx) * 0.55 + (back[i].$1 - cx) * 0.45,
        cy + (front[i].$2 - cy) * 0.55 + (back[i].$2 - cy) * 0.45,
      ),
  ];
  const glass = _Look(_glassDark, inside: true);
  return [
    _Pc(
      _loft([
        (front, zf),
        (mid, zf - (zf - zn) * 0.25),
        (back, zn),
      ], start: true),
      glass,
    ),
    _Pc(
      _cyl(neck, zb, zn, front: false).moved(_at(cx, cy, 0)),
      const _Look(0xFF8C98A8, inside: true),
    ),
    _Pc(
      _ringZ(
        neck + 0.0015,
        neck * 2.1,
        zn - (zn - zb) * 0.55,
        zn - 0.006,
      ).moved(_at(cx, cy, 0)),
      const _Look(_copper, inside: true),
    ),
    _Pc(
      _cyl(neck * 1.15, zb - 0.014, zb - 0.002).moved(_at(cx, cy, 0)),
      const _Look(_chip, inside: true),
    ),
  ];
}

/// The small TV: a cabinet with the tube's housing tapering behind, the
/// screen bulged in its bezel, buttons, a light and a grille under it;
/// its remote beside it. Clear: the picture tube, the board with its
/// transformer and capacitors, the speaker; the remote's board and
/// cells.
void _tv(ShapeKit k) {
  const c = _tvCols;
  final shell = _shellOf(c), rubber = _rubberOf(c);
  const w = 0.32, h = 0.29, zf = 0.12, zm = 0.02, cy = 0.145;
  final o = _rr(0, cy, w, h, 0.014, seg: 3);
  final rings = [
    (o, zm),
    (_scaled(o, 0.88, cy: cy, dy: 0.006), -0.05),
    (_scaled(o, 0.72, cy: cy, dy: 0.014), -0.14),
    (_scaled(o, 0.58, cy: cy, dy: 0.018), -0.19),
  ];
  const sy = 0.168;
  final inner = _rr(0, sy, 0.224, 0.166, 0.012, seg: 3);
  final ps = <_Pc>[
    _Pc(_prism(o, zm, zf, bevel: 0.006), shell),
    _Pc(_loft(rings, end: false), shell),
    _Pc(
      _capGeo(rings.last.$1, rings.last.$2, -1, _tileUv(0.1)),
      _Look(c.body, tex: 'ct_vents'),
    ),
    ..._screen(
      _rr(0, sy, 0.25, 0.19, 0.016, seg: 3),
      inner,
      zf,
      _Look(c.trim),
      const _Look(
        _pic,
        tex: 'ct_tvSunset',
        alt: 'ct_tvStatic',
        looks: ['ct_tvBars'],
      ),
      h: 0.006,
      bulge: 0.006,
    ),
    for (var i = 0; i < 4; i++)
      _button(
        _rr(-0.13 + i * 0.016, 0.038, 0.011, 0.008, 0.002, seg: 1),
        zf,
        0.003,
        rubber,
      ),
    _button(_pill(-0.05, 0.038, 0.018, 0.009), zf, 0.004, _Look(c.accent)),
    _button(
      _circle(-0.028, 0.038, 0.0025, seg: 8),
      zf,
      0.0012,
      const _Look(0xFFE83030),
    ),
    _plate(
      _rr(0.085, 0.038, 0.11, 0.03, 0.004),
      zf,
      0.0015,
      _Look(c.trim, tex: 'ct_grille'),
    ),
    // Inside: the tube, the board, the speaker.
    ..._tube3(
      _scaled(inner, 0.96, cy: sy),
      zf - 0.005,
      -0.12,
      -0.175,
      0,
      sy,
      0.014,
    ),
    ..._moved([
      ..._board(
        _rr(0, -0.0675, 0.28, 0.08, 0.004),
        0.008,
        chips: const [(-0.05, -0.05, 0.016, 0.012), (0.02, -0.09, 0.012, 0.01)],
      ),
      _Pc(
        _prism(
          _rr(0.09, -0.045, 0.034, 0.03, 0.003),
          0.0095,
          0.05,
          back: false,
        ),
        const _Look(_chip, inside: true),
      ),
      _Pc(
        _cyl(0.009, 0.05, 0.06, back: false).moved(_at(0.09, -0.045, 0)),
        const _Look(_wireRed, inside: true),
      ),
      for (final (x, y, r, hh, col) in const [
        (-0.11, -0.05, 0.008, 0.028, _capBlue),
        (-0.09, -0.08, 0.006, 0.02, _capDark),
        (-0.115, -0.09, 0.005, 0.016, _capBlue),
      ])
        ..._capacitor(r, 0.0095, hh, c: col).map((p) => p.moved(_at(x, y, 0))),
      _Pc(
        _prism(
          _rr(0.0, -0.035, 0.04, 0.003, 0.0005, seg: 1),
          0.0095,
          0.034,
          back: false,
        ),
        const _Look(_metal, inside: true),
      ),
    ], _upAt(0, 0, 0)),
    ..._moved(_speakerBack(0.014, zf, 0.018), _at(0.085, 0.038, 0)),
    // The remote, lying beside it.
    ..._moved(_remote(c), _faceUp(0, yaw: -0.15, x: 0.205, z: 0.15)),
  ];
  _add(k, ps, _at(-0.03, 0, 0.03) * Matrix4.rotationY(0.12));
}

/// The TV's remote, built facing +z.
List<_Pc> _remote(_Cols c) {
  const t = 0.016;
  final rubber = _rubberOf(c);
  final o = _rr(0, 0, 0.046, 0.16, 0.012, seg: 3);
  return [
    _Pc(_prism(o, 0, t, bevel: 0.003, back: true), _shellOf(c)),
    _button(
      _circle(0.011, 0.062, 0.0042, seg: 10),
      t,
      0.002,
      const _Look(0xFFE03C3C),
    ),
    for (var r = 0; r < 3; r++)
      for (var col = 0; col < 3; col++)
        _button(
          _circle(-0.012 + col * 0.012, 0.042 - r * 0.012, 0.0036, seg: 8),
          t,
          0.0018,
          rubber,
        ),
    for (final x in [-0.011, 0.011])
      _button(
        _rr(x, -0.012, 0.008, 0.024, 0.004, seg: 2),
        t,
        0.0022,
        _Look(c.accent),
      ),
    for (final x in [-0.01, 0.0, 0.01])
      _button(_circle(x, -0.045, 0.0032, seg: 8), t, 0.0018, rubber),
    ..._moved([
      _button(
        _rr(0, -0.0065, 0.018, 0.007, 0.002, seg: 1),
        0,
        0.0012,
        const _Look(0xFF5A1A28),
      ),
    ], _topWall(0.08)),
    // Inside.
    ..._board(
      _rr(0, 0.022, 0.036, 0.096, 0.004),
      0.003,
      chips: const [(0, 0.03, 0.012, 0.01), (0, 0.0, 0.008, 0.006)],
    ),
    for (final x in [-0.0056, 0.0056])
      ..._moved(_cell(0.005, 0, 0.044), _upAt(x, -0.072, 0.0085)),
    _Pc(
      _cyl(0.0025, 0, 0.006, back: false).moved(_upAt(0, 0.071, 0.0085)),
      const _Look(0xFFE83050, inside: true),
    ),
  ];
}

// ------------------------------------------------------------- cameras

/// The disposable camera: a card wrapper round its middle (the swap:
/// another wrapper), the lens, the viewfinder, the flash and its button,
/// the shutter, the frame counter and the winding wheel on top. Clear:
/// no wrapper; the film can, the film run behind the lens and its
/// spool, the cell, the flash's board and capacitor.
void _disposable(ShapeKit k) {
  const c = _dispCols;
  final shell = _shellOf(c), rubber = _rubberOf(c);
  const hx = 0.054, wx = 0.042, d = 0.034, h = 0.056;
  final rr = _rr(0, h / 2, d, h, 0.004, seg: 2);
  final n = rr.length;
  // (From the front's top, down the front, round under and up the back.)
  final start = 3;
  final prof = [for (var i = 0; i < n; i++) rr[(start - i + n) % n]];
  const zf = d / 2;
  const wrap = _Look(_pic, tex: 'ct_wrapSun', alt: 'ct_wrapStars', solid: true);
  final ps = <_Pc>[
    _Pc(_alongX(prof, -wx, wx, left: false, right: false, fit: true), wrap),
    // (Clear: in slabs, long faces sort badly against the insides.)
    for (var i = 0; i < 4; i++)
      _Pc(
        _alongX(
          prof,
          -wx + 2 * wx * i / 4,
          -wx + 2 * wx * (i + 1) / 4,
          left: false,
          right: false,
        ),
        shell.within,
      ),
    _Pc(_alongX(prof, -hx, -wx, right: false), shell),
    _Pc(_alongX(prof, wx, hx, left: false), shell),
    // The lens.
    _Pc(
      agLathe([
        (zf, 0.0125),
        (zf + 0.0055, 0.0125),
        (zf + 0.0055, 0.0092),
        (zf + 0.0038, 0.0085),
      ], seg: 16).moved(_at(-0.006, 0.026, 0)),
      _Look(c.accent),
    ),
    _Pc(
      agLathe(
        [(zf + 0.0038, 0.0085), (zf + 0.0052, 0)],
        seg: 16,
        fitR: 0.0085,
      ).moved(_at(-0.006, 0.026, 0)),
      const _Look(_pic, tex: 'ct_lens'),
    ),
    _plate(
      _rr(-0.036, 0.042, 0.012, 0.008, 0.0015),
      zf,
      0.002,
      const _Look(_glassDark),
    ),
    _Pc(
      _prism(
        _rr(0.03, 0.038, 0.028, 0.019, 0.002),
        zf,
        zf + 0.004,
        bevel: 0.001,
      ),
      shell,
    ),
    _plate(
      _rr(0.03, 0.038, 0.022, 0.012, 0.0015),
      zf + 0.004,
      0.001,
      const _Look(_pic, tex: 'ct_flash'),
    ),
    _button(_pill(-0.034, 0.01, 0.012, 0.005), zf, 0.0025, rubber),
    ..._moved([
      _button(_circle(0.034, -0.004, 0.0045, seg: 10), 0, 0.003, rubber),
      _plate(
        _rr(0.012, 0.006, 0.01, 0.007, 0.001),
        0,
        0.001,
        const _Look(_pic, tex: 'ct_counter'),
      ),
      _Pc(
        _cyl(0.009, 0, 0.006, back: false, seg: 16).moved(_at(-0.03, 0.009, 0)),
        _Look(c.trim, tex: 'ct_ribs'),
      ),
    ], _topWall(h)),
    // Inside.
    _Pc(
      _cyl(0.0115, 0.006, 0.05, seg: 14).moved(_upAt(-0.041, 0, 0.0)),
      const _Look(_metal, inside: true),
    ),
    _Pc(
      _cyl(0.0085, 0.008, 0.05, seg: 14).moved(_upAt(0.041, 0, 0.0)),
      const _Look(_film, inside: true),
    ),
    _Pc(
      _prism(
        _rr(0.003, 0.031, 0.059, 0.028, 0.0005, seg: 1),
        -0.0095,
        -0.009,
        back: true,
      ),
      const _Look(_film, inside: true),
    ),
    ..._moved(_cell(0.007, 0, 0.05), _rightAt(-0.025, 0.009, -0.001)),
    _Pc(
      _cyl(0.005, 0, 0.028).moved(_rightAt(0.0, 0.046, 0.0)),
      const _Look(_capDark, inside: true),
    ),
    ..._board(
      _rr(0.03, 0.03, 0.026, 0.026, 0.002),
      0.012,
      chips: const [(0.026, 0.026, 0.008, 0.006)],
    ),
  ];
  _add(k, ps, Matrix4.rotationY(0.25));
}

/// The compact camera: rounded, a rubber grip, the lens barrel, flash,
/// viewfinder and focus windows in front; the shutter, an LCD and a
/// button on top; the eyepiece and two buttons behind. Clear: the film
/// can, film and spool, the cell, the flash capacitor, the lens tube,
/// the board.
void _compact(ShapeKit k) {
  const c = _compactCols;
  final shell = _shellOf(c), rubber = _rubberOf(c);
  const w = 0.116, h = 0.062, z0 = -0.019, zf = 0.019;
  final o = _rr(0, h / 2, w, h, 0.012, seg: 3);
  const lx = -0.006, ly = 0.029;
  final ps = <_Pc>[
    _Pc(_prism(o, z0, zf, bevel: 0.005, back: true), shell),
    _Pc(
      _prism(
        _rr(0.042, 0.031, 0.018, 0.04, 0.006),
        zf,
        zf + 0.008,
        bevel: 0.003,
      ),
      rubber,
    ),
    _Pc(
      agLathe([
        (zf, 0.019),
        (zf + 0.005, 0.019),
        (zf + 0.007, 0.0165),
        (zf + 0.015, 0.0155),
        (zf + 0.016, 0.013),
        (zf + 0.014, 0.011),
      ], seg: 18).moved(_at(lx, ly, 0)),
      _Look(c.trim),
    ),
    _Pc(
      agLathe(
        [(zf + 0.014, 0.011), (zf + 0.0155, 0)],
        seg: 18,
        fitR: 0.011,
      ).moved(_at(lx, ly, 0)),
      const _Look(_pic, tex: 'ct_lens'),
    ),
    _plate(
      _rr(0.018, 0.05, 0.018, 0.008, 0.0015),
      zf,
      0.0015,
      const _Look(_pic, tex: 'ct_flash'),
    ),
    _plate(
      _rr(-0.04, 0.048, 0.01, 0.007, 0.0015),
      zf,
      0.0015,
      const _Look(_glassDark),
    ),
    for (final y in [0.014, 0.024])
      _plate(
        _rr(-0.04, y, 0.007, 0.005, 0.001),
        zf,
        0.0012,
        const _Look(0xFF5A1A28),
      ),
    ..._moved([
      _button(
        _circle(0.034, -0.002, 0.005, seg: 10),
        0,
        0.003,
        _Look(c.accent),
      ),
      _plate(
        _rr(0.004, 0.004, 0.02, 0.01, 0.001),
        0,
        0.001,
        const _Look(_pic, tex: 'ct_camLcd'),
      ),
      _button(_pill(-0.025, 0.002, 0.01, 0.005), 0, 0.002, rubber),
    ], _topWall(h)),
    ..._moved([
      _plate(_rr(0.035, 0.048, 0.016, 0.012, 0.003), 0, 0.003, rubber),
      for (final x in [-0.02, -0.035])
        _button(_circle(x, 0.03, 0.003, seg: 8), 0, 0.0015, rubber),
    ], _backFace(z0)),
    // Inside.
    _Pc(
      _cyl(0.0115, 0.01, 0.052, seg: 14).moved(_upAt(-0.044, 0, -0.002)),
      const _Look(_metal, inside: true),
    ),
    _Pc(
      _cyl(0.009, 0.012, 0.05, seg: 14).moved(_upAt(0.045, 0, -0.003)),
      const _Look(_film, inside: true),
    ),
    _Pc(
      _prism(
        _rr(0.0018, 0.031, 0.0686, 0.034, 0.0005, seg: 1),
        -0.0108,
        -0.0102,
        back: true,
      ),
      const _Look(_film, inside: true),
    ),
    _Pc(
      _cyl(0.014, -0.008, zf - 0.002, front: false).moved(_at(lx, ly, 0)),
      const _Look(_chip, inside: true),
    ),
    ..._moved(
      _cell(0.0085, 0, 0.034, colour: _cellRed),
      _upAt(0.024, 0.008, 0.006),
    ),
    _Pc(
      _cyl(0.005, 0, 0.03).moved(_rightAt(-0.03, 0.053, 0.004)),
      const _Look(_capDark, inside: true),
    ),
    ..._board(
      _rr(0, 0.031, 0.06, 0.036, 0.003),
      -0.016,
      chips: const [(-0.01, 0.035, 0.012, 0.01), (0.015, 0.025, 0.008, 0.008)],
    ),
  ];
  _add(k, ps, Matrix4.rotationY(-0.3));
}
