part of 'town_objects.dart';

// The arcade (batch 3), after Photo World's game room (src/models/
// inspo72.js: the claw machine, the air hockey table, the coin changer)
// and the capsule machines (batch73.js). The cabinets the catalogue has
// already (uprights, drivers, pods, bikes, sims) are not made again.
//   twClaw        a claw machine: glass box on a cabinet, a lit band, the
//                 gantry and claw, a pile of the catalogue's own prizes
//                 (carded handhelds, boxed candy bars, handhelds)
//   twAirHockey   an air hockey table: blue field, rails, goals, a score
//                 box, two mallets and a puck (each a node of its own)
//   twChanger     a coin changer: the cabinet, a lit readout, a bill slot,
//                 a brass coin cup
//   twCapsule     two capsule machines, one on the other: a window full of
//                 capsules, a label card, the turning knob, the chute

const _twGlass = 0xFFE4F0F4;

/// A thin panel [len] long, [h] high and [t] thick, its middle at ([x],
/// [y], [z]), turned [a] about y (0: facing +z), cut into pieces no more
/// than 0.3 m along and up.
void _sidePanel(
  ShapeKit k,
  double len,
  double h,
  double t,
  int c,
  double x,
  double y,
  double z,
  double a, {
  String group = 'body',
}) {
  final nx = math.max(1, (len / 0.3).ceil());
  final ny = math.max(1, (h / 0.3).ceil());
  final ca = math.cos(a), sa = math.sin(a);
  for (var i = 0; i < nx; i++) {
    final o = -len / 2 + len * (i + 0.5) / nx;
    for (var j = 0; j < ny; j++) {
      final oy = -h / 2 + h * (j + 0.5) / ny;
      k.box(
        len / nx,
        h / ny,
        t,
        c,
        x + o * ca,
        y + oy,
        z - o * sa,
        group: group,
        turnY: a,
      );
    }
  }
}

// ------------------------------------------------------------- claw

const _wBody = 0xFFF4F2EE, _wTrim = 0xFFF25AA8, _wSteel = 0xFFD8DCE0;
const _wBand = 0xFFFFE8F4, _wFloor = 0xFF2A2A30;

/// A claw machine 0.9 m square and 2.2 m tall: the cabinet, a rim, four
/// corner posts holding the glass, the lit band and the top box; the
/// gantry with its claw (a node of its own: `claw`); the prize pile,
/// the chute in the front right corner; the control deck, the coin slot
/// and the prize door.
void _claw(ShapeKit k) {
  const w = 0.9, half = w / 2, oz = -0.04;
  _tb(k, w, 0.85, w, _wBody, 0, 0.425, oz, ph: 'plastic', cut: true);
  _tb(k, w + 0.02, 0.03, w + 0.02, _wTrim, 0, 0.865, oz, ph: 'plastic');
  // (The prize floor, the posts, the glass.)
  _tb(k, w - 0.06, 0.01, w - 0.06, _wFloor, 0, 0.885, oz, ph: 'rubber');
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      k.box(
        0.04,
        1.0,
        0.04,
        _wTrim,
        sx * (half - 0.02),
        1.38,
        oz + sz * (half - 0.02),
      );
    }
  }
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2;
    const d = half - 0.02;
    _sidePanel(
      k,
      w - 0.084,
      0.996,
      0.006,
      _twGlass,
      math.sin(a) * d,
      1.38,
      oz + math.cos(a) * d,
      a,
      group: 'clear',
    );
  }
  // (The top box and its lit band on all four sides.)
  // (Cut front to back as well: its top in small pieces sorts right
  // against the lit faces round it.)
  for (var i = 0; i < 3; i++) {
    _tb(
      k,
      w,
      0.32,
      w / 3,
      _wBody,
      0,
      2.04,
      oz - w / 3 + i * w / 3,
      ph: 'plastic',
      cut: true,
    );
  }
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2;
    // (Each side's lit face over the whole of it, in pieces that line up
    // with the box's own behind it: misaligned pieces sort wrongly.)
    const d = half + 0.004;
    _sidePanel(
      k,
      w,
      0.32,
      0.004,
      _wBand,
      math.sin(a) * d,
      2.04,
      oz + math.cos(a) * d,
      a,
      group: 'glow',
    );
  }
  // (The gantry: two rails across, a bridge along, the claw under it.)
  for (final sz in [-1.0, 1.0]) {
    k.box(
      w - 0.1,
      0.03,
      0.03,
      _wSteel,
      0,
      1.86,
      oz + sz * (half - 0.08),
      tex: _twPh('silver_chrome'),
      map: _twMap('silver_chrome'),
    );
  }
  k.box(
    0.04,
    0.04,
    w - 0.2,
    _wSteel,
    -0.1,
    1.825,
    oz,
    tex: _twPh('silver_chrome'),
    map: _twMap('silver_chrome'),
  );
  const clawZ = oz + 0.05;
  k.movable(
    'claw',
    Movable(Vector3(-0.1, 1.805, clawZ), info: const {'part': 'claw'}),
  );
  k.box(0.008, 0.336, 0.008, _twInk, -0.1, 1.637, clawZ, group: 'claw');
  k.cyl(0.04, 0.06, _wSteel, -0.1, 1.405, clawZ, group: 'claw', segments: 10);
  for (var i = 0; i < 3; i++) {
    final a = i * 2 * math.pi / 3;
    final c = math.cos(a), s = math.sin(a);
    k.box(
      0.012,
      0.1,
      0.012,
      _wSteel,
      -0.1 + c * 0.055,
      1.37,
      clawZ - s * 0.055,
      group: 'claw',
      turnY: a,
      turnZ: 0.6,
    );
    // (A hair thinner than the upper piece: their sides never lie in
    // one plane where they meet.)
    k.box(
      0.012,
      0.07,
      0.009,
      _wSteel,
      -0.1 + c * 0.08,
      1.3,
      clawZ - s * 0.08,
      group: 'claw',
      turnY: a,
      turnZ: -0.35,
    );
  }
  // (The chute: a low clear-walled hole in the front right corner.)
  const cx = half - 0.18, cz = oz + half - 0.18;
  _tb(k, 0.24, 0.012, 0.24, 0xFF0D0D0D, cx, 0.898, cz);
  for (final s in [-1.0, 1.0]) {
    k.box(
      0.24,
      0.12,
      0.006,
      _twGlass,
      cx,
      0.965,
      cz + s * 0.12,
      group: 'clear',
    );
    k.box(
      0.006,
      0.12,
      0.23,
      _twGlass,
      cx + s * 0.12,
      0.965,
      cz,
      group: 'clear',
    );
  }
  // (The prizes: the catalogue's own, lying in a pile.)
  _prizes(k, 0.891, -half + 0.05, half - 0.05, oz, cx - 0.13, cz - 0.13);
  // (The control deck, the coin slot, the prize door.)
  const f = oz + half;
  _tb(k, w - 0.1, 0.05, 0.08, _wTrim, 0, 0.8, f + 0.04, ph: 'plastic');
  k.cyl(0.008, 0.07, _twInk, -0.2, 0.825, f + 0.04, segments: 6);
  k.box(0.04, 0.035, 0.04, 0xFFE8302A, -0.2, 0.912, f + 0.04);
  k.cyl(0.03, 0.02, 0xFF3AB84A, 0.15, 0.825, f + 0.04, segments: 10);
  k.box(
    0.06,
    0.12,
    0.02,
    _wSteel,
    -0.3,
    0.6,
    f + 0.01,
    tex: _twPh('silver_chrome'),
    map: _twMap('silver_chrome'),
  );
  k.box(0.3, 0.25, 0.01, _wFloor, half - 0.25, 0.35, f + 0.005);
}

/// The claw machine's prizes: carded handhelds lying face up in rows on
/// the floor at [y], from [lo] to [hi] across and the same from [oz]
/// front to back, keeping off the chute (past [cx], [cz]); boxed candy
/// bars and loose handhelds on top.
void _prizes(
  ShapeKit k,
  double y,
  double lo,
  double hi,
  double oz,
  double cx,
  double cz,
) {
  const avoid = {_wBody, _wTrim, _wSteel, _wFloor, _wBand, _twGlass};
  final flat = Matrix4.rotationX(-math.pi / 2);
  const under = ['hhClassicCard', 'hhQuizCard', 'hhTallCard'];
  const over = ['cnBoxBar', 'hhClassic', 'hhQuiz', 'cnBoxBar', 'hhTall'];
  var i = 0, z = oz + lo, top = 0.0;
  final tops = <(double, double, double, double)>[];
  while (true) {
    var x = lo, rowD = 0.0;
    final placed = <(double, double)>[];
    while (true) {
      final type = under[i % under.length];
      final ways = _waysOf(type);
      final way = ways[(i ~/ under.length) % ways.length];
      final (w, h, d) = _stockSize(type, way: way, turn: flat);
      final xEnd = z + d > cz ? cx : hi;
      if (x + w > xEnd || z + d > oz + hi) break;
      _stock(
        k,
        type,
        x + w / 2,
        y,
        z + d / 2,
        way: way,
        turn: flat,
        avoid: avoid,
      );
      placed.add((x, w));
      top = math.max(top, h);
      rowD = math.max(rowD, d);
      x += w + 0.012;
      i++;
    }
    if (placed.isEmpty) break;
    for (final (px, pw) in placed) {
      tops.add((px, pw, z, rowD));
    }
    z += rowD + 0.012;
  }
  // (Second layer: on every other card, laid flat.)
  var j = 0;
  for (var n = 0; n < tops.length; n += 2) {
    final (px, pw, pz, pd) = tops[n];
    final type = over[j % over.length];
    final ways = _waysOf(type);
    final way = ways[(j + 1) % ways.length];
    final turn = type.startsWith('hh') ? flat : null;
    final (w, _, d) = _stockSize(type, way: way, turn: turn);
    j++;
    if (w > pw || d > pd) continue;
    _stock(
      k,
      type,
      px + pw / 2,
      y + top + 0.002,
      pz + pd / 2,
      way: way,
      turn: turn,
      avoid: avoid,
    );
  }
}

// ------------------------------------------------------------- air hockey

const _hBody = 0xFF141416, _hRail = 0xFFC8CCD0, _hField = 0xFF1E3AD8;
const _hLine = 0xFFF4F4F0, _hRed = 0xFFE8402A;

/// An air hockey table 1.96 m by 0.98 m, its field 0.8 m up: the black
/// body on four feet, the blue field with its centre line and two red
/// lines, aluminium rails with a goal in each end and a handle under
/// it, a score box on the side (lit), two mallets and the puck (nodes of
/// their own: `mallet1`, `mallet2`, `puck`).
void _airHockey(ShapeKit k) {
  const l = 1.96, w = 0.98, top = 0.8;
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      k.box(
        0.12,
        0.08,
        0.12,
        _hBody,
        sx * (l / 2 - 0.15),
        0.04,
        sz * (w / 2 - 0.15),
      );
    }
  }
  _tb(
    k,
    l - 0.12,
    0.66,
    w - 0.12,
    _hBody,
    0,
    0.41,
    0,
    ph: 'plastic',
    cut: true,
  );
  _tb(
    k,
    l - 0.1,
    0.06,
    w - 0.1,
    _hField,
    0,
    top - 0.03,
    0,
    ph: 'plastic',
    cut: true,
  );
  // (The lines, standing a hair over the field.)
  k.box(0.012, 0.002, w - 0.14, _hLine, 0, top + 0.003, 0);
  for (final s in [-1.0, 1.0]) {
    k.box(0.012, 0.002, w - 0.14, _hRed, s * l / 4, top + 0.003, 0);
  }
  // (The rails: along both sides; across each end, a goal between two.)
  for (final s in [-1.0, 1.0]) {
    _tb(
      k,
      l,
      0.1,
      0.06,
      _hRail,
      0,
      top + 0.03,
      s * (w / 2 - 0.03),
      ph: 'silver_chrome',
      cut: true,
    );
    for (final t in [-1.0, 1.0]) {
      k.box(
        0.06,
        0.1,
        0.3,
        _hRail,
        s * (l / 2 - 0.03),
        top + 0.03,
        t * (w / 2 - 0.21),
        tex: _twPh('silver_chrome'),
        map: _twMap('silver_chrome'),
      );
    }
    k.box(0.045, 0.04, 0.24, _twInk, s * (l / 2 - 0.0225), top, 0);
    k.box(0.07, 0.04, 0.3, _hBody, s * (l / 2 - 0.025), top - 0.08, 0);
  }
  // (The score box on the front side, its lit face.)
  _tb(k, 0.56, 0.16, 0.04, _hBody, 0, 0.6, w / 2 - 0.04, ph: 'plastic');
  k.box(0.5, 0.11, 0.004, 0xFFFF6A4A, 0, 0.6, w / 2 - 0.016, group: 'glow');
  // (The mallets and the puck.)
  for (final (n, x, z) in [(1, -0.7, 0.1), (2, 0.65, -0.15)]) {
    final g = 'mallet$n';
    k.movable(g, Movable(Vector3(x, top, z), info: const {'part': 'mallet'}));
    k.cyl(0.05, 0.02, _hLine, x, top + 0.002, z, group: g, segments: 12);
    k.cyl(0.024, 0.05, _hLine, x, top + 0.022, z, group: g, segments: 8);
    k.box(0.04, 0.03, 0.04, _hLine, x, top + 0.087, z, group: g);
  }
  k.movable(
    'puck',
    Movable(Vector3(0.12, top, 0.08), info: const {'part': 'puck'}),
  );
  k.cyl(
    0.032,
    0.006,
    _hRed,
    0.12,
    top + 0.004,
    0.08,
    group: 'puck',
    segments: 12,
  );
}

// ------------------------------------------------------------- changer

const _cgBody = 0xFFF2C21A, _cgBand = 0xFF1E4AB8, _cgDark = 0xFF1A1A1C;
const _cgBrass = 0xFFD0A850;

/// A coin changer 0.48 m wide, 0.42 m deep, 1.85 m tall: the cabinet on a
/// black plinth, a coloured band at the top and a panel round the coin
/// cup, the lit readout, the bill slot, the brass coin cup.
void _changer(ShapeKit k) {
  const w = 0.48, d = 0.42, h = 1.85, oz = 0.0, f = oz + d / 2;
  _tb(k, w + 0.02, 0.05, d + 0.02, _twInk, 0, 0.025, oz, ph: 'rubber');
  // (The body up to the band, the band on it: no faces inside another.)
  _tb(k, w, 1.52, d, _cgBody, 0, 0.05 + 1.52 / 2, oz, ph: 'enamel', cut: true);
  _tb(k, w + 0.01, 0.28, d + 0.01, _cgBand, 0, h - 0.14, oz, ph: 'enamel');
  _tb(
    k,
    w - 0.08,
    0.5,
    0.006,
    _cgBand,
    0,
    0.7,
    f + 0.003,
    ph: 'enamel',
    cut: true,
  );
  // (The readout and the bill slot.)
  k.box(0.32, 0.12, 0.01, _cgDark, 0, 1.38, f + 0.005);
  k.box(0.28, 0.08, 0.004, 0xFF3AE85A, 0, 1.38, f + 0.012, group: 'glow');
  k.box(0.28, 0.06, 0.02, _cgDark, 0, 1.2, f + 0.01);
  k.box(0.22, 0.012, 0.004, 0xFF7A7C80, 0, 1.2, f + 0.022);
  // (The coin cup, out of the panel.)
  k.box(0.2, 0.14, 0.006, _cgDark, 0, 0.62, f + 0.009);
  k.box(
    0.18,
    0.12,
    0.12,
    _cgBrass,
    0,
    0.6,
    f + 0.072,
    tex: _twPh('brass'),
    map: _twMap('brass'),
  );
}

// ------------------------------------------------------------- capsules

const _pTop = 0xFFF4F2EE, _pLow = 0xFFD83A36, _pKnob = 0xFFC8CCD0;
const _pCard = 0xFFFFF4D8;

/// Two capsule machines, 0.48 m by 0.44 m, one on the other (1.52 m):
/// each a body, a window (clear) full of two-tone capsules, a top, a
/// label card, the chrome knob with its bar, the capsule chute.
void _capsule(ShapeKit k) {
  const w = 0.48, d = 0.44, oz = -0.025, f = oz + d / 2;
  _tb(k, w, 0.04, d, _twInk, 0, 0.02, oz, ph: 'rubber');
  for (var u = 0; u < 2; u++) {
    final y0 = 0.04 + u * 0.74;
    final c = u == 0 ? _pLow : _pTop;
    _tb(k, w, 0.4, d, c, 0, y0 + 0.2, oz, ph: 'plastic', cut: true);
    _tb(k, w, 0.04, d, c, 0, y0 + 0.72, oz, ph: 'plastic', cut: true);
    for (final sx in [-1.0, 1.0]) {
      for (final sz in [-1.0, 1.0]) {
        k.box(
          0.02,
          0.3,
          0.02,
          c,
          sx * (w / 2 - 0.01),
          y0 + 0.55,
          oz + sz * (d / 2 - 0.01),
        );
      }
    }
    // (The window: glass on all four sides, between the posts.)
    for (final s in [-1.0, 1.0]) {
      k.box(
        w - 0.04,
        0.3,
        0.006,
        _twGlass,
        0,
        y0 + 0.55,
        oz + s * (d / 2 - 0.01),
        group: 'clear',
      );
      k.box(
        0.006,
        0.3,
        d - 0.04,
        _twGlass,
        s * (w / 2 - 0.01),
        y0 + 0.55,
        oz,
        group: 'clear',
      );
    }
    _capsules(k, y0 + 0.402, w - 0.08, d - 0.08, oz, u);
    // (The label card, the knob, the chute.)
    k.box(
      w - 0.08,
      0.17,
      0.004,
      _pCard,
      0,
      y0 + 0.29,
      f + 0.002,
      tex: _twPh('paper'),
      map: _twMap('paper'),
    );
    k.box(
      0.1,
      0.1,
      0.03,
      _pKnob,
      0,
      y0 + 0.1,
      f + 0.015,
      tex: _twPh('silver_chrome'),
      map: _twMap('silver_chrome'),
    );
    k.box(0.08, 0.016, 0.02, _pKnob, 0, y0 + 0.1, f + 0.04);
    k.box(0.1, 0.06, 0.02, _twInk, 0.15, y0 + 0.06, f + 0.01);
  }
}

/// A heap of two-tone capsules (a colour under, a clear-white top) in a
/// window [w] by [d] from [y] up, centred at depth [oz] ([u] turns the
/// colours).
void _capsules(ShapeKit k, double y, double w, double d, double oz, int u) {
  const cols = [0xFFE8402A, 0xFF2A8AD8, 0xFFF2C21A, 0xFFF28AB8, 0xFF3AB84A];
  const clearTop = 0xFFF0F2F4, r = 0.035;
  const low = <AgP>[(0, 0), (0, r * 0.7), (r * 0.3, r), (r, r)];
  const high = <AgP>[(r, r), (r * 1.7, r * 0.7), (r * 2, 0)];
  final up = Matrix4.rotationX(-math.pi / 2);
  var n = 0;
  for (var layer = 0; layer < 2; layer++) {
    final per = 4 - layer;
    final sx = (w - 2 * r) / 3, sz = (d - 2 * r) / 3;
    for (var ix = 0; ix < per; ix++) {
      for (var iz = 0; iz < per; iz++) {
        final x = -w / 2 + r + (ix + layer * 0.5) * sx;
        final z = oz - d / 2 + r + (iz + layer * 0.5) * sz;
        final at = Matrix4.translation(Vector3(x, y + layer * r * 1.5, z));
        final c = cols[(n + u * 2) % cols.length];
        k.mesh(agLathe(low, seg: 8, rep: 0.4).build(at * up), c);
        k.mesh(agLathe(high, seg: 8, rep: 0.4).build(at * up), clearTop);
        n++;
      }
    }
  }
}

// ------------------------------------------------------------- the list

final townArcadeObjects = <RoomObjectType>[
  RoomObjectType(
    'twClaw',
    'Claw machine',
    'Arcade',
    2,
    2,
    2.2,
    _claw,
    tags: const RoomTags(
      light: LightTag(0, 1.75, 0, colour: 0xFFFFD8F0, range: 2.5),
    ),
  ),
  RoomObjectType(
    'twAirHockey',
    'Air hockey table',
    'Arcade',
    4,
    2,
    0.9,
    _airHockey,
    tags: const RoomTags(
      light: LightTag(0, 0.6, 0.6, colour: 0xFFFF8A6A, range: 1.0),
    ),
  ),
  RoomObjectType(
    'twChanger',
    'Coin changer',
    'Arcade',
    1,
    2,
    1.85,
    _changer,
    tags: const RoomTags(
      light: LightTag(0, 1.38, 0.3, colour: 0xFF9AF0A0, range: 0.8),
    ),
  ),
  RoomObjectType(
    'twCapsule',
    'Capsule machines (two high)',
    'Arcade',
    1,
    1,
    1.52,
    _capsule,
  ),
];

const _arcadeCols = <String, _TwCols>{
  'twClaw': _TwCols(body: _wBody, trim: _wTrim, metal: _wSteel),
  'twAirHockey': _TwCols(body: _hBody, metal: _hRail, accent: _hField),
  'twChanger': _TwCols(body: _cgBody, trim: _cgBand, metal: _cgBrass),
  'twCapsule': _TwCols(body: _pTop, accent: _pLow, metal: _pKnob),
};

final _arcadeWays = <String, List<RoomColourway>>{
  'twClaw': [
    _twWay(
      'mintGrape',
      'Mint and grape',
      body: 0xFFB8F0D8,
      trim: 0xFF6A3EA8,
      metal: 0xFFD8DCE0,
    ),
    _twWay(
      'yellowBlue',
      'Yellow and blue',
      body: 0xFFF6D43A,
      trim: 0xFF1E4AB8,
      metal: 0xFFD8DCE0,
    ),
    _twWay(
      'blackLime',
      'Black and lime',
      body: 0xFF24242A,
      trim: 0xFFB4E04C,
      metal: 0xFFD0B060,
    ),
    _twWay(
      'creamTeal',
      'Cream and teal',
      body: 0xFFE8E0CC,
      trim: 0xFF3A8A8E,
      metal: 0xFF8A8E96,
      muted: true,
    ),
  ],
  'twAirHockey': [
    _twWay(
      'pinkField',
      'Black, pink field',
      body: 0xFF141416,
      metal: 0xFFC8CCD0,
      accent: 0xFFFF5AA8,
    ),
    _twWay(
      'whiteLime',
      'White, lime field',
      body: 0xFFE8E6E0,
      metal: 0xFF2A2A30,
      accent: 0xFF7AD83A,
    ),
    _twWay(
      'redBlack',
      'Red, black field',
      body: 0xFFC8303A,
      metal: 0xFFD0B060,
      accent: 0xFF24242A,
    ),
    _twWay(
      'brownGreen',
      'Brown, green field',
      body: 0xFF5A4030,
      metal: 0xFF8A8E96,
      accent: 0xFF2E6A4A,
      muted: true,
    ),
  ],
  'twChanger': [
    _twWay(
      'pinkTeal',
      'Pink and teal',
      body: 0xFFFF7AB8,
      trim: 0xFF1E8A8E,
      metal: 0xFFD0A850,
    ),
    _twWay(
      'limeBlack',
      'Lime and black',
      body: 0xFFB4E04C,
      trim: 0xFF24242A,
      metal: 0xFFC8CCD0,
    ),
    _twWay(
      'orangePurple',
      'Orange and purple',
      body: 0xFFF08A3A,
      trim: 0xFF5A2E8A,
      metal: 0xFFD0A850,
    ),
    _twWay(
      'greyNavy',
      'Grey and navy',
      body: 0xFFB8B4AC,
      trim: 0xFF2A3A6A,
      metal: 0xFF8A8E96,
      muted: true,
    ),
  ],
  'twCapsule': [
    _twWay(
      'blueYellow',
      'Blue over yellow',
      body: 0xFF2A6AD8,
      accent: 0xFFF2C21A,
      metal: 0xFFC8CCD0,
    ),
    _twWay(
      'pinkMint',
      'Pink over mint',
      body: 0xFFFF8AC0,
      accent: 0xFF8AE0C0,
      metal: 0xFFC8CCD0,
    ),
    _twWay(
      'blackRed',
      'Black over red',
      body: 0xFF24242A,
      accent: 0xFFE8302A,
      metal: 0xFFD0B060,
    ),
    _twWay(
      'beige',
      'Beige over grey',
      body: 0xFFE0D8C4,
      accent: 0xFF9A968E,
      metal: 0xFF8A8E96,
      muted: true,
    ),
  ],
};
