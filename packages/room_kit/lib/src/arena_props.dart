part of 'street_objects.dart';

// The arena set (arena.dart), group `Arena`: what a ring for cars to
// crash about in is made of. Big tyre and concrete block wall sections
// (three metres or so each, light: a ring of eighty of them costs less
// than one building), a big tyre on its own (what a tyre wall throws), an
// arch over a gate as wide as the gate, a floodlight tower that lights a
// whole side of the floor, and a ramp cars can jump from any of its four
// sides. Shapes only: no words, logos or numbers.

const _arRubber = 0xFF2C2C30, _arWhite = 0xFFF0ECE2, _arRed = 0xFFD8322E;
const _arHole = 0xFF141416, _arConcrete = 0xFFB8B2A6, _arSteel = 0xFF6E747C;
const _arYellow = 0xFFF2C434, _arDark = 0xFF33363C, _arWood = 0xFF8A6A48;

/// A big tyre lying flat: how far across and how high.
const _arR = 0.55, _arH = 0.42;

/// Big tyres stacked [high] round ([x], [z]), the top one in [top].
void _bigTyres(ShapeKit k, double x, int high, int top) {
  final at = Matrix4.translationValues(x, 0, 0);
  void ring(int level, int c) => _lathe(
    k,
    [
      (level * _arH, _arR - 0.07),
      ((level + 0.5) * _arH, _arR),
      ((level + 1) * _arH, _arR - 0.07),
    ],
    c,
    'rubber',
    at: at,
  );
  for (var i = 0; i < high - 1; i++) {
    ring(i, _arRubber);
  }
  ring(high - 1, top);
  final y = high * _arH;
  _lathe(k, [(y, _arR - 0.07), (y, 0.27)], top, 'rubber', at: at);
  _lathe(
    k,
    [(y, 0.27), (y - 0.14, 0.23), (y - 0.14, 0)],
    _arHole,
    'rubber',
    at: at,
  );
}

/// A section of the ring: three stacks of two, the tops painted turn and
/// turn about.
void _arTyreWall(ShapeKit k) {
  for (final (x, c) in const [(-1.1, _arRed), (0.0, _arWhite), (1.1, _arRed)]) {
    _bigTyres(k, x, 2, c);
  }
}

/// A section of big concrete blocks in two courses, laid across each
/// other's joints; the top course painted.
void _arBlockWall(ShapeKit k) {
  for (final x in const [-0.6, 0.6]) {
    _box(k, 1.18, 0.6, 0.6, _arConcrete, x, 0.3, 0, tile: 'concrete');
  }
  _box(k, 1.18, 0.58, 0.58, _arRed, 0, 0.89, 0, tile: 'concrete');
  for (final x in const [-0.9, 0.9]) {
    _box(k, 0.58, 0.58, 0.58, _arWhite, x, 0.89, 0, tile: 'concrete');
  }
}

/// How high an arch's panel clears the ground, and its panel's height.
const _arClear = 4.2, _arPanel = 0.9;

/// An arch over a gate [width] wide: a post at each side in a big tyre,
/// a chequered panel across between them.
void _arArch(ShapeKit k, double width) {
  final x = width / 2 + 0.3;
  for (final s in const [-1.0, 1.0]) {
    // (Down into the ground a little: a gate's side slopes.)
    _inBar(
      k,
      0.3,
      _arClear + _arPanel + 0.7,
      0.3,
      _arWood,
      s * x,
      (_arClear + _arPanel + 0.3) / 2,
      0,
      'np_boards',
    );
    _box(
      k,
      0.36,
      0.14,
      0.36,
      _arRed,
      s * x,
      _arClear + _arPanel + 0.72,
      0,
      tile: 'enamel',
    );
  }
  final w = width + 0.28, y = _arClear + _arPanel / 2;
  _inBar(k, w, _arPanel, 0.1, _arWhite, 0, y, 0, 'enamel');
  // (Chequers on both faces.)
  final n = (w / 0.45).round();
  final c = w / n, h = _arPanel / 2;
  for (final back in const [false, true]) {
    final m =
        Matrix4.rotationY(back ? math.pi : 0) *
        Matrix4.translationValues(0, y, 0.053);
    for (var i = 0; i < n; i++) {
      final row = i.isEven ? 0.5 : -0.5;
      _mark(k, _rect(-w / 2 + (i + 0.5) * c, row * h, c, h), m, _arDark);
    }
  }
}

/// The arch over a gate [width] metres wide (arena.dart).
RoomObjectType arenaArchType(double width) => RoomObjectType(
  'arArch',
  'Arena gate arch',
  'Arena',
  ((width + 0.96) / RoomDesign.cell - 1e-6).ceil(),
  1,
  _arClear + _arPanel + 0.79,
  (k) => _arArch(k, width),
);

/// How wide a gate the catalogue's own arch is over.
const arenaArchWidth = 5.0;

const _twTop = 11.0;

/// The floodlight tower: four legs drawn in to a frame of eight lamps
/// that look down over the floor, +z.
void _arTower(ShapeKit k) {
  const foot = 0.6, head = 0.28;
  double at(double y) => foot + (head - foot) * y / _twTop;
  for (final sx in const [-1.0, 1.0]) {
    for (final sz in const [-1.0, 1.0]) {
      _box(
        k,
        0.36,
        0.7,
        0.36,
        _arConcrete,
        sx * foot,
        -0.15,
        sz * foot,
        tile: 'concrete',
      );
      _tube(
        k,
        _inRun(
          Vector3(sx * at(0.21), 0.21, sz * at(0.21)),
          Vector3(sx * at(_twTop), _twTop, sz * at(_twTop)),
          step: 2.2,
        ),
        0.085,
        _arYellow,
        'enamel',
        sides: 4,
      );
    }
  }
  // A level tie at the foot of each face, under the slants: nobody goes in
  // between the legs, so its collision shapes close it all round (solids.dart).
  const tie = 0.42;
  for (final f in const [-1.0, 1.0]) {
    for (final along in const [true, false]) {
      final e = at(tie) - 0.1, o = f * at(tie);
      _tube(
        k,
        [
          along ? Vector3(-e, tie, o) : Vector3(o, tie, -e),
          along ? Vector3(e, tie, o) : Vector3(o, tie, e),
        ],
        0.04,
        _arSteel,
        'silver_chrome',
        sides: 3,
        caps: false,
      );
    }
  }
  // Braces: a slant a storey on each face, turned about up the tower. (Each
  // ends at the legs' faces: run into them, it could not be drawn in order.)
  const storeys = 5;
  for (var i = 0; i < storeys; i++) {
    final y0 = 0.5 + i * 2.05, y1 = y0 + 1.95;
    final s = i.isEven ? 1.0 : -1.0;
    for (final f in const [-1.0, 1.0]) {
      _tube(
        k,
        [
          Vector3(-s * (at(y0) - 0.1), y0, f * at(y0)),
          Vector3(s * (at(y1) - 0.1), y1, f * at(y1)),
        ],
        0.04,
        _arSteel,
        'silver_chrome',
        sides: 3,
        caps: false,
      );
      _tube(
        k,
        [
          Vector3(f * at(y0), y0, -s * (at(y0) - 0.1)),
          Vector3(f * at(y1), y1, s * (at(y1) - 0.1)),
        ],
        0.04,
        _arSteel,
        'silver_chrome',
        sides: 3,
        caps: false,
      );
    }
  }
  _box(k, 0.8, 0.08, 0.8, _arSteel, 0, _twTop + 0.04, 0, tile: 'enamel');
  // The lamps' frame and its two rows of four.
  const tilt = 0.7;
  final sn = math.sin(tilt), cs = math.cos(tilt);
  for (final x in const [-1.0, 1.0]) {
    _box(
      k,
      0.08,
      1.5,
      0.08,
      _arYellow,
      x * 0.3,
      _twTop + 0.83,
      0.1,
      tile: 'enamel',
    );
  }
  for (final y in const [_twTop + 0.6, _twTop + 1.3]) {
    _inBar(k, 2.9, 0.08, 0.08, _arYellow, 0, y, 0.18, 'enamel');
    for (var i = 0; i < 4; i++) {
      final x = -1.08 + 0.72 * i;
      const z = 0.43;
      _box(k, 0.56, 0.42, 0.2, _arDark, x, y, z, tile: 'rubber', turnX: tilt);
      _box(
        k,
        0.48,
        0.34,
        0.012,
        _glow,
        x,
        y - sn * 0.108,
        z + cs * 0.108,
        group: 'glow',
        turnX: tilt,
      );
    }
  }
}

/// The four-way ramp: how far across it is, its flat top, its height.
const _frHalf = 5.0, _frTop = 1.5, _frH = 1.3;

/// A ramp up from each side to a flat top, one skin of boards on it, its
/// top's edge and a chevron up each side painted.
void _arFourWay(ShapeKit k) {
  final g = AgGeo();
  const n = 5;
  final up = Vector3(0, 1, 0);
  // (Each side in strips from its foot to the top, cut across too.)
  for (var side = 0; side < 4; side++) {
    final r = Matrix4.rotationY(side * math.pi / 2);
    Vector3 at(double t, double u) {
      final h = _frHalf + (_frTop - _frHalf) * t;
      return r.transform3(Vector3(u * h, _frH * t, h));
    }

    for (var i = 0; i < n; i++) {
      for (var j = 0; j < 4; j++) {
        final t0 = i / n, t1 = (i + 1) / n;
        final u0 = -1 + j / 2, u1 = u0 + 0.5;
        AgP uv(double t, double u) => (u * _frHalf, t * 3.7);
        g.quad(
          at(t0, u0),
          at(t0, u1),
          at(t1, u1),
          at(t1, u0),
          uv(t0, u0),
          uv(t0, u1),
          uv(t1, u1),
          uv(t1, u0),
          up,
        );
      }
    }
  }
  const s = _frTop;
  g.quad(
    Vector3(-s, _frH, s),
    Vector3(s, _frH, s),
    Vector3(s, _frH, -s),
    Vector3(-s, _frH, -s),
    (-s, -s),
    (s, -s),
    (s, s),
    (-s, s),
    up,
  );
  _geo(k, g, Matrix4.identity(), _arWood, 'np_boards');
  // (The paint lies on the boards.)
  final pitch = math.atan2(_frH, _frHalf - _frTop);
  for (var side = 0; side < 4; side++) {
    final m =
        Matrix4.rotationY(side * math.pi / 2) *
        Matrix4.translationValues(0, _frH / 2, (_frHalf + _frTop) / 2) *
        Matrix4.rotationX(-math.pi / 2 + pitch) *
        Matrix4.translationValues(0, 0, 0.006);
    _mark(k, _rect(0, 1.65, 2 * _frTop + 0.1, 0.24), m, _arYellow);
    // (Wide, so it still reads from across an arena.)
    for (final (y, c) in const [(0.55, _arRed), (-0.85, _arWhite)]) {
      for (final sx in const [-1.0, 1.0]) {
        _mark(
          k,
          [(0, y + 0.75), (sx * 1.6, y), (sx * 1.6, y - 0.8), (0, y - 0.05)],
          m,
          c,
        );
      }
    }
  }
}

RoomObjectType _ar(
  String id,
  String label,
  int w,
  int d,
  double h,
  void Function(ShapeKit) shape, {
  RoomTags tags = const RoomTags(),
  RoomCrown? crown,
}) => RoomObjectType(
  id,
  label,
  'Arena',
  w,
  d,
  h,
  shape,
  tags: tags,
  crown: crown,
);

/// The arena's things (see the top of arena_props.dart).
final arenaObjects = <RoomObjectType>[
  _ar(
    'arTyres',
    'Big tyre wall',
    7,
    3,
    2 * _arH,
    _arTyreWall,
    tags: RoomTags(
      breaks: BreakTag(
        'knocks',
        speed: 8,
        mass: 330,
        pieces: [
          for (final x in const [-1.1, 0.0, 1.1])
            for (final y in const [0.0, _arH])
              BreakPiece('arTyre', (x, y, 0), 55, centre: (x, y + _arH / 2, 0)),
        ],
      ),
    ),
  ),
  _ar(
    'arTyre',
    'Big tyre',
    3,
    3,
    _arH,
    (k) => _bigTyres(k, 0, 1, _arRubber),
    tags: const RoomTags(breaks: BreakTag('knocks', speed: 3, mass: 55)),
  ),
  _ar('arBlocks', 'Concrete block wall', 5, 2, 1.18, _arBlockWall),
  arenaArchType(arenaArchWidth),
  _ar(
    'arTower',
    'Floodlight tower',
    4,
    4,
    _twTop + 1.58,
    _arTower,
    crown: const RoomCrown(-1.5, -0.3, 1.5, 0.75, _twTop + 0.1),
    tags: const RoomTags(
      light: LightTag(
        0,
        _twTop + 0.9,
        0.6,
        colour: 0xFFEAF2FF,
        range: 13,
        power: 7,
        beam: 66,
      ),
    ),
  ),
  _ar('arRamp', 'Four-way ramp', 20, 20, _frH + 0.01, _arFourWay),
];

/// The four-way ramp's jump, off each of its sides (its lip: the far edge
/// of its flat top; [RampSpec.ways]).
final _arRampSpec = RampSpec(
  _frH,
  -_frTop,
  math.atan2(_frH, _frHalf - _frTop) * 180 / math.pi,
  2 * _frTop,
  -_frHalf,
  ways: 4,
);

const _arenaCols = <String, _Cols>{
  'arTyres': _Cols(body: _arRubber, accent: _arRed, trim: _arWhite),
  'arTyre': _Cols(body: _arRubber),
  'arBlocks': _Cols(body: _arConcrete, accent: _arRed, trim: _arWhite),
  'arArch': _Cols(
    body: _arWood,
    trim: _arWhite,
    accent: _arDark,
    metal: _arRed,
  ),
  'arTower': _Cols(body: _arYellow, metal: _arSteel),
  'arRamp': _Cols(
    body: _arWood,
    accent: _arRed,
    trim: _arWhite,
    metal: _arYellow,
  ),
};

List<RoomColourway> _ringWays(int body, int worn) => [
  _way(
    'teal',
    'Teal and cream',
    body: body,
    accent: 0xFF2FA8A0,
    trim: 0xFFF6EBCB,
  ),
  _way(
    'candy',
    'Pink and mint',
    body: body,
    accent: 0xFFF070A8,
    trim: 0xFFA8E8CC,
  ),
  _way(
    'hazard',
    'Yellow and black',
    body: body,
    accent: _arYellow,
    trim: 0xFF1E1E22,
  ),
  _way('bare', 'Unpainted', body: worn, accent: worn, trim: worn, muted: true),
];

final _arenaWays = <String, List<RoomColourway>>{
  'arTyres': _ringWays(_arRubber, _arRubber),
  'arTyre': [
    _way('red', 'Painted red', body: _arRed),
    _way('teal', 'Painted teal', body: 0xFF2FA8A0),
    _way('candy', 'Painted pink', body: 0xFFF070A8),
    _way('hazard', 'Painted yellow', body: _arYellow),
  ],
  'arBlocks': _ringWays(_arConcrete, 0xFFA8A298),
  'arArch': [
    _way(
      'teal',
      'Teal posts',
      body: 0xFF2FA8A0,
      trim: 0xFFF6EBCB,
      accent: 0xFF2A2240,
      metal: 0xFFF0802E,
    ),
    _way(
      'candy',
      'Pink and mint',
      body: 0xFFF070A8,
      trim: 0xFFF6EBCB,
      accent: 0xFF2FA8A0,
      metal: 0xFFA8E8CC,
    ),
    _way(
      'hazard',
      'Yellow and black',
      body: 0xFF3A3632,
      trim: _arYellow,
      accent: 0xFF1E1E22,
      metal: _arYellow,
    ),
    _way(
      'old',
      'Old and grey',
      body: 0xFF7E766A,
      trim: 0xFFC8C0B0,
      accent: 0xFF4A4642,
      metal: 0xFF8A4A30,
      muted: true,
    ),
  ],
  'arTower': [
    _way('teal', 'Teal', body: 0xFF2FA8A0, metal: 0xFFF6EBCB),
    _way('candy', 'Pink', body: 0xFFF070A8, metal: 0xFFF6EBCB),
    _way('white', 'White and red', body: 0xFFF0ECE2, metal: 0xFFD8322E),
    _way('rusty', 'Rusty', body: 0xFF8A4A30, metal: 0xFF6A4A3A, muted: true),
  ],
  'arRamp': [
    _way(
      'teal',
      'Teal boards',
      body: 0xFF3A9C96,
      accent: 0xFFF0802E,
      trim: 0xFFF6EBCB,
      metal: 0xFFF6EBCB,
    ),
    _way(
      'candy',
      'Pink boards',
      body: 0xFFE878A8,
      accent: 0xFFF6EBCB,
      trim: 0xFF2FA8A0,
      metal: 0xFFA8E8CC,
    ),
    _way(
      'night',
      'Dark boards',
      body: 0xFF3A3648,
      accent: 0xFFF2C434,
      trim: 0xFFE0508C,
      metal: 0xFFF2C434,
    ),
    _way(
      'old',
      'Bare old boards',
      body: 0xFF7E766A,
      accent: 0xFF7A4A3A,
      trim: 0xFFB0A898,
      metal: 0xFFA8904A,
      muted: true,
    ),
  ],
};
