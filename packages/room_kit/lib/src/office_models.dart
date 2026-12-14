part of 'office_objects.dart';

// The models: cubicle panels, meeting tables, whiteboards, water cooler,
// photocopier and reception desks.

const _rubberC = 0xFF2A2A2E, _glassC = 0xFFB8DCEC, _waterC = 0xFF5AA8E0;
const _copper = 0xFFC8783A, _steel = 0xFFB8BCC4, _paper = 0xFFF4F2EA;

// ------------------------------------------------------------ cubicles

/// One cubicle panel from [a0] to [a1] along its run (x, or z when
/// [alongZ]) at [at] across it: posts at the ends it has ([startPost],
/// [endPost]), a cap along the top, a kick plate, the lower cloth tile,
/// a rail and the upper cloth tile (two-tone, as the '90s liked them),
/// glides under the posts; stabiliser feet on a panel that stands alone.
void _panelRun(
  ShapeKit k,
  double a0,
  double a1,
  double at, {
  bool alongZ = false,
  bool startPost = true,
  bool endPost = true,
  bool feet = false,
}) {
  const c = _cubeCols, h = 1.4, post = 0.04;
  void put(
    double len,
    double hh,
    double across,
    int col,
    double along,
    double y, {
    String? tex,
    TexMap? map,
    bool cut = false,
    double off = 0,
  }) {
    if (alongZ) {
      _bx(
        k,
        across,
        hh,
        len,
        col,
        at + off,
        y,
        along,
        tex: tex,
        map: map,
        cut: cut,
      );
    } else {
      _bx(
        k,
        len,
        hh,
        across,
        col,
        along,
        y,
        at + off,
        tex: tex,
        map: map,
        cut: cut,
      );
    }
  }

  final plastic = _ph('plastic'), pm = _phMap('plastic');
  final i0 = startPost ? a0 + post : a0, i1 = endPost ? a1 - post : a1;
  final mid = (i0 + i1) / 2, len = i1 - i0;
  for (final (on, p) in [
    (startPost, a0 + post / 2),
    (endPost, a1 - post / 2),
  ]) {
    if (!on) continue;
    put(
      post,
      h - 0.05,
      0.07,
      c.body,
      p,
      0.02 + (h - 0.05) / 2,
      tex: plastic,
      map: pm,
    );
    put(
      0.03,
      0.02,
      0.05,
      _rubberC,
      p,
      0.01,
      tex: _ph('rubber'),
      map: _phMap('rubber'),
    );
  }
  put(
    a1 - a0,
    0.03,
    0.072,
    c.body,
    (a0 + a1) / 2,
    h - 0.015,
    tex: plastic,
    map: pm,
  );
  put(len, 0.1, 0.064, c.body, mid, 0.07, tex: plastic, map: pm);
  // The cloth tiles, cut along the run into pieces (no long faces).
  final n = math.max(1, (len / 0.26).ceil());
  for (var i = 0; i < n; i++) {
    final p = i0 + len * (i + 0.5) / n;
    final m = TexMap(0.8, 0.8, u0: -(p - i0));
    put(
      len / n,
      0.88,
      0.05,
      c.fabric!,
      p,
      0.56,
      tex: 'of_panelCloth',
      map: m,
      cut: true,
    );
    put(
      len / n,
      0.345,
      0.05,
      c.accent!,
      p,
      1.1975,
      tex: 'of_panelCloth',
      map: m,
    );
  }
  put(len, 0.025, 0.06, c.body, mid, 1.0125, tex: plastic, map: pm);
  if (feet) {
    for (final p in [a0 + 0.12, a1 - 0.12]) {
      put(
        0.05,
        0.02,
        0.5,
        c.metal!,
        p,
        0.01,
        tex: _ph('gunmetal'),
        map: _phMap('gunmetal'),
      );
    }
  }
}

/// A straight cubicle panel, 1.45 m, on its stabiliser feet.
void _cubicleStraight(ShapeKit k) => _panelRun(k, -0.725, 0.725, 0, feet: true);

/// Two cubicle panels meeting at a corner post: one along the back, one
/// down the left side.
void _cubicleCorner(ShapeKit k) {
  const e = 0.725, b = -0.69;
  // The corner post, 7 cm square, and its glide.
  _bx(
    k,
    0.07,
    1.35,
    0.07,
    _cubeCols.body,
    b,
    0.695,
    b,
    tex: _ph('plastic'),
    map: _phMap('plastic'),
  );
  _bx(
    k,
    0.05,
    0.02,
    0.05,
    _rubberC,
    b,
    0.01,
    b,
    tex: _ph('rubber'),
    map: _phMap('rubber'),
  );
  _panelRun(k, b + 0.035, e, b, startPost: false);
  _panelRun(k, b + 0.035, e, b, alongZ: true, startPost: false);
  _bx(
    k,
    0.074,
    0.03,
    0.074,
    _cubeCols.body,
    b,
    1.385,
    b,
    tex: _ph('plastic'),
    map: _phMap('plastic'),
  );
}

// ------------------------------------------------------- meeting table

const _chairXs = [-0.75, 0.0, 0.75];
const _chairZ = 0.86;

/// The meeting table's boat-shaped top (x, z): a long superellipse,
/// fuller in the middle than at its ends.
List<AgP> _boat() {
  const a = 1.2, b = 0.55, n = 40;
  return _dense([
    for (var i = 0; i < n; i++)
      () {
        final t = 2 * math.pi * i / n;
        final c = math.cos(t), s = math.sin(t);
        final x = a * c.sign * math.pow(c.abs(), 0.7);
        final z = b * s.sign * math.pow(s.abs(), 0.7);
        return (x.toDouble(), z * (1 - 0.24 * (x / a) * (x / a)));
      }(),
  ], 0.2);
}

/// The meeting table: a veneered boat-shaped top with a lacquered edge
/// band and an inlaid band a little in from the edge, a cable grommet in
/// the middle, on two lacquered drum pedestals with round plinths and
/// steel spreaders under the top. With [chairs]: six office chairs (the
/// apartment's, turned to face the table), three a side.
void _meetingTable(ShapeKit k, {required bool chairs}) {
  final c = chairs ? _setCols : _tableCols;
  const y0 = 0.715, y1 = 0.745;
  final o = _boat();
  _geo(k, _flatY(o, y1, rep: 1.6), c.body, tex: 'hm_wood');
  _geo(k, _flatY(o, y0, up: false, rep: 1.6), c.body, tex: 'hm_wood');
  _geo(k, _bandY(o, y0, y1), c.trim!, tex: 'of_shell');
  // The inlay: a band 2.5 cm wide, 7 cm in, 2 mm proud.
  _geo(
    k,
    _ringY(_shrunk(o, 0.07), _shrunk(o, 0.095), y1 + 0.002),
    c.accent!,
    tex: 'hm_laminate',
  );
  _geo(
    k,
    _lathe(
      [(0, 0.035), (0.005, 0.035), (0.005, 0.024), (0.003, 0.024), (0.003, 0)],
      _upAt(0, y1, 0),
      seg: 12,
    ),
    c.metal!,
    tex: _ph('gunmetal'),
  );
  for (final x in [-0.68, 0.68]) {
    _geo(
      k,
      _lathe(
        [(0, 0), (0, 0.27), (0.022, 0.27), (0.03, 0.25), (0.03, 0.12)],
        _upAt(x, 0, 0),
        seg: 20,
      ),
      c.trim!,
      tex: 'of_shell',
    );
    _geo(
      k,
      _lathe(
        [
          (0.03, 0.12),
          (0.2, 0.12),
          (0.37, 0.12),
          (0.53, 0.12),
          (0.69, 0.12),
          (0.69, 0),
        ],
        _upAt(x, 0, 0),
        seg: 16,
      ),
      c.trim!,
      tex: 'of_shell',
    );
    _bx(
      k,
      0.1,
      0.025,
      0.7,
      c.metal!,
      x,
      0.7025,
      0,
      tex: _ph('gunmetal'),
      map: _phMap('gunmetal'),
    );
  }
  if (!chairs) return;
  final chair = apartmentObjects.firstWhere((t) => t.id == 'apOfficeChair');
  for (final x in _chairXs) {
    for (final (z, turn) in [(_chairZ, math.pi), (-_chairZ, 0.0)]) {
      final m = _at(x, 0, z) * Matrix4.rotationY(turn);
      for (final p in chair.shape().parts) {
        k.parts.add(
          ShapePart(
            p.group,
            p.mesh,
            p.colour,
            m * p.transform,
            half: p.half,
            tex: p.tex,
            map: p.map,
          ),
        );
      }
    }
  }
}

// ---------------------------------------------------------- whiteboards

/// The drawings: the plain board, the swap, then the more looks.
const _wbTex = 'of_wbClean', _wbAlt = 'of_wbFlow';
const _wbLookTex = ['of_wbBars', 'of_wbIdeas'];

/// A board 1.74 × 1.16 m round ([cx], [cy]) at depth [z]: its backing,
/// its aluminium frame and corner caps, the drawing in front (2 mm off
/// the backing) and, with [both], a plain board behind.
void _board(ShapeKit k, double cy, double z, {bool both = false}) {
  const c = _boardCols, hw = 0.87, hh = 0.58;
  final chrome = _ph('silver_chrome'), cm = _phMap('silver_chrome');
  final plastic = _ph('plastic'), pm = _phMap('plastic');
  _bx(
    k,
    2 * hw + 0.01,
    2 * hh + 0.01,
    0.012,
    c.body,
    0,
    cy,
    z,
    tex: _ph('enamel'),
    map: _phMap('enamel'),
  );
  _geo(
    k,
    _picture(-hw, cy - hh, hw, cy + hh, z + 0.008),
    _pic,
    tex: _wbTex,
    alt: _wbAlt,
    looks: _wbLookTex,
  );
  if (both) {
    _geo(
      k,
      _picture(-hw, cy - hh, hw, cy + hh, z - 0.008, back: true),
      _pic,
      tex: _wbTex,
    );
  }
  const fd = 0.032, ft = 0.03;
  final fz = both ? z : z + 0.01;
  for (final s in [-1.0, 1.0]) {
    _bx(
      k,
      2 * hw + 2 * ft,
      ft,
      fd,
      c.metal!,
      0,
      cy + s * (hh + ft / 2),
      fz,
      tex: chrome,
      map: cm,
      cut: true,
    );
    _bx(
      k,
      ft,
      2 * hh,
      fd,
      c.metal!,
      s * (hw + ft / 2),
      cy,
      fz,
      tex: chrome,
      map: cm,
    );
    for (final t in [-1.0, 1.0]) {
      _bx(
        k,
        0.05,
        0.05,
        fd + 0.008,
        c.trim!,
        s * (hw + 0.012),
        cy + t * (hh + 0.012),
        both ? fz : fz + 0.004,
        tex: plastic,
        map: pm,
      );
    }
  }
}

/// A marker tray [w] wide under a board's bottom ([y]: the tray's top,
/// [z]: its back), three markers and an eraser on it.
void _tray(ShapeKit k, double w, double y, double z) {
  const c = _boardCols;
  final plastic = _ph('plastic'), pm = _phMap('plastic');
  _bx(
    k,
    w,
    0.012,
    0.07,
    c.trim!,
    0,
    y - 0.006,
    z + 0.035,
    tex: plastic,
    map: pm,
    cut: true,
  );
  _bx(
    k,
    w,
    0.022,
    0.008,
    c.trim!,
    0,
    y + 0.011,
    z + 0.066,
    tex: plastic,
    map: pm,
    cut: true,
  );
  for (final (i, col) in [0xFF2A2A34, 0xFF2A48B8, 0xFFC42E38].indexed) {
    final x = 0.12 + i * 0.15, mz = z + 0.028 + (i == 1 ? 0.008 : 0);
    // The barrel (white), its cap in the ink's colour.
    _geo(
      k,
      _lathe(
        [(0, 0), (0, 0.009), (0.09, 0.009), (0.095, 0.006), (0.1, 0)],
        _rightAt(x - 0.05, y + 0.009, mz),
        seg: 8,
      ),
      0xFFE8E8E4,
      tex: plastic,
    );
    _geo(
      k,
      _lathe(
        [(0, 0), (0, 0.0105), (0.04, 0.0105), (0.042, 0)],
        _rightAt(x - 0.092, y + 0.009, mz),
        seg: 8,
      ),
      col,
      tex: plastic,
    );
  }
  // The eraser: a felt pad under a handle in the accent.
  _bx(
    k,
    0.13,
    0.012,
    0.036,
    0xFF3A3A40,
    -0.3,
    y + 0.006,
    z + 0.04,
    tex: _ph('rubber'),
    map: _phMap('rubber'),
  );
  _bx(
    k,
    0.12,
    0.022,
    0.03,
    c.accent!,
    -0.3,
    y + 0.023,
    z + 0.04,
    tex: plastic,
    map: pm,
  );
}

/// The wall whiteboard: the board 1.8 × 1.2 m on the wall, its tray.
void _whiteboardWall(ShapeKit k) {
  _board(k, 1.4, 0.016);
  _tray(k, 1.1, 0.786, 0.01);
}

/// The whiteboard on a stand: the board (plain on the back) held at its
/// middle between two square posts by pivot knobs, an H of feet on
/// casters, a stretcher low down and the tray on the front.
void _whiteboardStand(ShapeKit k) {
  const c = _boardCols, cy = 1.24, px = 0.955;
  final chrome = _ph('silver_chrome'), cm = _phMap('silver_chrome');
  final plastic = _ph('plastic');
  _board(k, cy, 0, both: true);
  for (final s in [-1.0, 1.0]) {
    _bx(k, 0.035, 1.82, 0.035, c.metal!, s * px, 0.98, 0, tex: chrome, map: cm);
    _bx(
      k,
      0.05,
      0.035,
      0.64,
      c.metal!,
      s * px,
      0.0675,
      0,
      tex: chrome,
      map: cm,
    );
    _geo(
      k,
      _lathe(
        [(0, 0.014), (0.02, 0.014), (0.024, 0.022), (0.034, 0.022), (0.036, 0)],
        _rightAt(s * 0.9, cy, 0) * Matrix4.rotationY(s < 0 ? math.pi : 0),
        seg: 10,
      ),
      c.trim!,
      tex: plastic,
    );
    for (final z in [-0.29, 0.29]) {
      _bx(
        k,
        0.03,
        0.012,
        0.03,
        c.metal!,
        s * px,
        0.044,
        z,
        tex: chrome,
        map: cm,
      );
      _geo(
        k,
        _lathe(
          [(0, 0), (0, 0.019), (0.022, 0.019), (0.022, 0)],
          _rightAt(s * px - 0.011, 0.019, z),
          seg: 10,
        ),
        _rubberC,
        tex: _ph('rubber'),
      );
    }
  }
  _bx(
    k,
    2 * px - 0.035,
    0.03,
    0.03,
    c.metal!,
    0,
    0.3,
    0,
    tex: chrome,
    map: cm,
    cut: true,
  );
  _tray(k, 1.1, cy - 0.614, 0.018);
}

// --------------------------------------------------------- water cooler

/// The top-load water cooler: a cabinet with the dispensing nook (drip
/// tray, a blue cold tap and a red hot one, each with its paddle), two
/// lamps, the condenser grille on its back, the collar on top and the
/// upturned bottle in it, three-quarters full. Clear: the cold tank with
/// its coil, the hot tank and the compressor below.
void _waterCooler(ShapeKit k) {
  const c = _coolerCols;
  final plastic = _ph('plastic'), pm = _phMap('plastic');
  void shell(double w, double h, double d, double x, double y, double z) =>
      _bx(k, w, h, d, c.body, x, y, z, tex: 'of_shell', map: _shellMap);
  shell(0.3, 0.9, 0.24, 0, 0.47, -0.03);
  shell(0.3, 0.6, 0.06, 0, 0.32, 0.12);
  shell(0.3, 0.14, 0.06, 0, 0.85, 0.12);
  for (final s in [-1.0, 1.0]) {
    shell(0.02, 0.16, 0.06, s * 0.14, 0.7, 0.12);
  }
  _bx(k, 0.28, 0.02, 0.28, c.trim!, 0, 0.01, -0.01, tex: plastic, map: pm);
  _bx(
    k,
    0.24,
    0.012,
    0.055,
    c.trim!,
    0,
    0.626,
    0.12,
    tex: 'hm_slots',
    map: _map32,
  );
  for (final (s, col) in [(-1.0, 0xFF2A6AD8), (1.0, 0xFFD8342E)]) {
    _bx(
      k,
      0.04,
      0.034,
      0.04,
      col,
      s * 0.06,
      0.763,
      0.12,
      tex: plastic,
      map: pm,
    );
    _bx(
      k,
      0.034,
      0.05,
      0.01,
      col,
      s * 0.06,
      0.79,
      0.155,
      tex: plastic,
      map: pm,
    );
    _bx(
      k,
      0.012,
      0.012,
      0.012,
      0xFF8A8E96,
      s * 0.06,
      0.74,
      0.12,
      tex: _ph('silver_chrome'),
      map: _phMap('silver_chrome'),
    );
  }
  for (final (x, col) in [(-0.1, 0xFF4AE060), (0.1, 0xFFF0A020)]) {
    _bx(k, 0.014, 0.014, 0.006, col, x, 0.88, 0.152);
  }
  _bx(
    k,
    0.24,
    0.5,
    0.01,
    c.metal!,
    0,
    0.42,
    -0.157,
    tex: 'hm_slots',
    map: _map32,
    grainUp: true,
  );
  // The collar the bottle stands in.
  _geo(
    k,
    _lathe(
      [(0, 0.11), (0.03, 0.11), (0.03, 0.04), (0, 0.04)],
      _upAt(0, 0.92, -0.01),
      seg: 16,
    ),
    c.trim!,
    tex: plastic,
  );
  // The bottle, upside down, and the water in it.
  _geo(
    k,
    _lathe(
      [
        (0, 0),
        (0, 0.028),
        (0.06, 0.028),
        (0.075, 0.05),
        (0.1, 0.11),
        (0.12, 0.135),
        (0.14, 0.137),
        (0.2, 0.137),
        (0.21, 0.142),
        (0.22, 0.137),
        (0.3, 0.137),
        (0.31, 0.142),
        (0.32, 0.137),
        (0.42, 0.137),
        (0.45, 0.128),
        (0.47, 0.1),
        (0.48, 0.05),
        (0.482, 0),
      ],
      _upAt(0, 0.93, -0.01),
      seg: 16,
    ),
    _glassC,
    group: 'clear',
  );
  _geo(
    k,
    _lathe(
      [
        (0.005, 0),
        (0.005, 0.021),
        (0.06, 0.021),
        (0.075, 0.043),
        (0.1, 0.103),
        (0.12, 0.128),
        (0.14, 0.13),
        (0.36, 0.13),
        (0.36, 0),
      ],
      _upAt(0, 0.93, -0.01),
      seg: 16,
    ),
    _waterC,
    group: 'clear',
  );
  // Inside (clear colourways): the cold tank and its coil, the hot tank,
  // the compressor and its pipes.
  _geo(
    k,
    _lathe(
      [(0, 0), (0, 0.08), (0.18, 0.08), (0.19, 0.06), (0.19, 0)],
      _upAt(0, 0.69, -0.035),
      seg: 14,
    ),
    _steel,
    tex: _ph('silver_chrome'),
    inside: true,
  );
  _geo(
    k,
    agTube(
      [
        for (var i = 0; i <= 40; i++)
          _v(
            0.088 * math.cos(i * 0.6),
            0.71 + i * 0.0035,
            -0.035 + 0.088 * math.sin(i * 0.6),
          ),
      ],
      0.005,
      sides: 4,
    ),
    _copper,
    inside: true,
  );
  _geo(
    k,
    _lathe(
      [(0, 0), (0, 0.045), (0.15, 0.045), (0.15, 0)],
      _upAt(0.07, 0.42, 0.0),
      seg: 10,
    ),
    0xFFE87A3A,
    inside: true,
  );
  _geo(
    k,
    _lathe(
      [(0, 0), (0, 0.075), (0.1, 0.075), (0.14, 0.05), (0.15, 0)],
      _upAt(-0.04, 0.03, -0.05),
      seg: 12,
    ),
    0xFF2A2A30,
    inside: true,
  );
  _geo(
    k,
    agTube(
      [
        _v(-0.04, 0.18, -0.05),
        _v(-0.06, 0.3, -0.1),
        _v(-0.06, 0.6, -0.1),
        _v(-0.05, 0.69, -0.105),
      ],
      0.005,
      sides: 4,
    ),
    _copper,
    inside: true,
  );
}

// ---------------------------------------------------------- photocopier

/// The photocopier: a base cabinet with two paper drawers (the lower one
/// slides out, a ream in it), the copier body with its front door, a
/// stripe and the control console (its panel picture: ready, or out of
/// paper), the platen lid with its lip, the output tray on the left with
/// copies on it, the folded bypass tray and a vent on the right.
void _copier(ShapeKit k) {
  const c = _copierCols, cx = 0.18;
  final plastic = _ph('plastic'), pm = _phMap('plastic');
  void shell(
    double w,
    double h,
    double d,
    int col,
    double x,
    double y,
    double z, {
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
    tex: 'of_shell',
    map: _shellMap,
    cut: true,
    group: group,
  );
  shell(0.56, 0.04, 0.56, _rubberC, cx, 0.02, 0);
  shell(0.6, 0.5, 0.6, c.body, cx, 0.29, 0);
  shell(0.6, 0.36, 0.6, c.body, cx, 0.72, 0);
  // The paper drawers: the top one fixed, the lower one slides out.
  k.movable(
    'drawer',
    Movable(Vector3(cx, 0.16, 0.3), slide: Vector3(0, 0, 0.3)),
  );
  for (final (y, g) in [(0.4, 'body'), (0.16, 'drawer')]) {
    shell(0.58, 0.21, 0.012, c.trim!, cx, y, 0.306, group: g);
    _bx(
      k,
      0.16,
      0.022,
      0.004,
      0xFF1E1E22,
      cx,
      y + 0.07,
      0.314,
      tex: plastic,
      map: pm,
      group: g,
    );
  }
  shell(0.54, 0.18, 0.5, c.trim!, cx, 0.155, 0.05, group: 'drawer');
  _bx(
    k,
    0.3,
    0.05,
    0.42,
    _paper,
    cx,
    0.271,
    0.06,
    tex: _ph('paper'),
    map: _phMap('paper'),
    group: 'drawer',
  );
  // The body's door, the stripe and the console.
  shell(0.58, 0.265, 0.01, c.body, cx, 0.7025, 0.305);
  shell(0.6, 0.03, 0.01, c.accent!, cx, 0.86, 0.305);
  _bx(
    k,
    0.6,
    0.04,
    0.15,
    c.body,
    cx,
    0.92,
    0.285,
    tex: 'of_shell',
    map: _shellMap,
  );
  _bx(
    k,
    0.3,
    0.004,
    0.14,
    _pic,
    cx + 0.1,
    0.942,
    0.285,
    tex: 'of_copierPanel',
    alt: 'of_copierPanelOut',
    map: const TexMap(0.3, 0.14, u0: -0.15, v0: -0.07),
  );
  // The platen lid and its lip.
  shell(0.58, 0.035, 0.48, c.body, cx, 0.9175, -0.05);
  _bx(k, 0.22, 0.012, 0.02, c.trim!, cx, 0.928, 0.2, tex: plastic, map: pm);
  // The output tray on its bracket, two copies on it.
  _bx(k, 0.02, 0.05, 0.3, c.trim!, -0.13, 0.578, 0, tex: plastic, map: pm);
  const tilt = 0.14, tx = -0.29, ty = 0.645;
  k.box(
    0.32,
    0.012,
    0.4,
    c.trim!,
    tx,
    ty,
    0,
    turnZ: -tilt,
    tex: plastic,
    map: pm,
  );
  for (final (i, lift) in [0.0095, 0.0135].indexed) {
    final dx = math.sin(tilt) * lift, dy = math.cos(tilt) * lift;
    k.box(
      0.21,
      0.002,
      0.297,
      _paper,
      tx + 0.01 + dx + i * 0.008,
      ty + dy,
      0.01 - i * 0.012,
      turnZ: -tilt,
      tex: _ph('paper'),
      map: _phMap('paper'),
    );
  }
  // The folded bypass tray and a vent on the right.
  _bx(k, 0.012, 0.12, 0.3, c.trim!, cx + 0.306, 0.68, 0, tex: plastic, map: pm);
  _bx(
    k,
    0.004,
    0.12,
    0.22,
    c.metal!,
    cx + 0.302,
    0.42,
    0,
    tex: 'hm_slots',
    map: _map32,
  );
}

// ------------------------------------------------------ reception desks

/// A run of reception desk in its own frame (front +z), through [put]:
/// the reeded front panel from [f0] to [f1] with its brass strip and a
/// recessed plinth, the laminate counter from [c0] to [c1], the work
/// surface from [w0] to [w1] (depth from [wz0], its back, to the front
/// panel), end panels at [ends], a drawer pedestal at [ped] (null: none,
/// its drawers facing the staff side).
void _deskRun(
  _Put put, {
  required double f0,
  required double f1,
  required double c0,
  required double c1,
  required double w0,
  required double w1,
  double wz0 = -0.36,
  List<double> ends = const [],
  double? ped,
}) {
  const c = _deskCols;
  final lam = 'hm_laminate', plastic = _ph('plastic');
  final fm = TexMap(0.8, 0.8, u0: -f0);
  put(
    f1 - f0,
    1.03,
    0.04,
    c.body,
    (f0 + f1) / 2,
    0.575,
    0.37,
    tex: 'of_reeded',
    map: fm,
    cut: true,
  );
  put(
    f1 - f0,
    0.03,
    0.006,
    c.accent!,
    (f0 + f1) / 2,
    0.9,
    0.393,
    tex: _ph('brass'),
    map: _phMap('brass'),
    cut: true,
  );
  put(
    f1 - f0 - 0.04,
    0.06,
    0.04,
    c.trim!,
    (f0 + f1) / 2,
    0.03,
    0.34,
    tex: plastic,
    map: _phMap('plastic'),
    cut: true,
  );
  put(
    c1 - c0,
    0.035,
    0.34,
    c.trim!,
    (c0 + c1) / 2,
    1.1075,
    0.3,
    tex: lam,
    map: _map32,
    cut: true,
  );
  put(
    w1 - w0,
    0.03,
    0.35 - wz0,
    c.trim!,
    (w0 + w1) / 2,
    0.735,
    (0.35 + wz0) / 2,
    tex: lam,
    map: _map32,
    cut: true,
  );
  for (final x in ends) {
    put(
      0.04,
      1.09,
      0.77,
      c.body,
      x,
      0.545,
      0.005,
      tex: 'hm_wood',
      map: _woodMap,
      grainUp: true,
      cut: true,
    );
  }
  if (ped case final px?) {
    put(
      0.42,
      0.66,
      0.5,
      c.body,
      px,
      0.39,
      -0.08,
      tex: 'hm_wood',
      map: _woodMap,
      cut: true,
    );
    for (var i = 0; i < 3; i++) {
      final y = 0.17 + i * 0.21;
      put(
        0.4,
        0.2,
        0.012,
        c.body,
        px,
        y,
        -0.336,
        tex: 'hm_wood',
        map: _woodMap,
      );
      put(
        0.14,
        0.012,
        0.018,
        c.metal!,
        px,
        y + 0.06,
        -0.351,
        tex: _ph('silver_chrome'),
        map: _phMap('silver_chrome'),
      );
    }
  }
}

/// The reception desk: a 1.9 m reeded front under a laminate counter,
/// end panels, a work surface behind and a drawer pedestal on the right.
void _receptionStraight(ShapeKit k) => _deskRun(
  _straight(k),
  f0: -0.95,
  f1: 0.95,
  c0: -1.0,
  c1: 1.0,
  w0: -0.95,
  w1: 0.95,
  ends: [-0.97, 0.97],
  ped: 0.72,
);

/// The corner reception desk: the straight run along the front and a
/// return down the left side, their fronts meeting at the corner (the
/// front's counter over it), one work surface round the inside.
void _receptionCorner(ShapeKit k) {
  const oz = 0.26, ox = -0.52;
  // The front: from the return's outer face to its right end panel.
  _deskRun(
    _straight(k, oz: oz),
    f0: -0.91,
    f1: 0.95,
    c0: -0.99,
    c1: 1.0,
    w0: -0.87,
    w1: 0.95,
    ends: [0.97],
    ped: 0.72,
  );
  // The return: its run along +z (the frame's x), its front facing -x.
  // (Frame x is world z: it ends at the front's inside and its counter
  // at the front counter's back.)
  _deskRun(
    _turned(k, ox: ox),
    f0: -0.7,
    f1: oz + 0.35,
    c0: -0.74,
    c1: oz + 0.13,
    w0: -0.7,
    w1: oz - 0.36,
    ends: [-0.72],
  );
  // (The brass strip round the corner: the front panel's end.)
  _bx(
    k,
    0.006,
    0.03,
    0.049,
    _deskCols.accent!,
    -0.913,
    0.9,
    oz + 0.3745,
    tex: _ph('brass'),
    map: _phMap('brass'),
  );
}
