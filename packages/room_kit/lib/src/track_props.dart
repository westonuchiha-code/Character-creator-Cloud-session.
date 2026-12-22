part of 'street_objects.dart';

// The Track kit's props (master list step 10j), group `Track`: what
// stands round a race track or a demolition arena, as plain Room Creator
// models with colourways, built like the street set. From the owner's
// racing game screenshots (review/refs/track_kit: tyre walls with
// painted tyres, yellow chevron boards on the outsides of bends, white
// marker posts with a black band, concrete safety walls) and the suite's
// own look; the explosive barrel and the crate are arena pieces made in
// the same style, easy to restyle (colourways) when the owner sends
// photos. No words, logos or numbers: marks are shapes only.
//
// Each carries what a game needs when a car hits it ([BreakTag]): the
// tyres and the posts are knocked about, the boards and the crate smash,
// the barrel explodes.

// ------------------------------------------------------------- tyres

const _twTyre = 0xFF2C2C30, _twRed = 0xFFD8322E, _twWhite = 0xFFF0ECE2;
const _twHole = 0xFF141416;

/// One tyre lying flat, [y0] up, round ([x], [z]).
void _tyreFlat(ShapeKit k, double x, double y0, double z, int c) {
  const h = 0.22, r = 0.3;
  _lathe(
    k,
    [(y0, r - 0.03), (y0 + 0.025, r), (y0 + h - 0.025, r), (y0 + h, r - 0.03)],
    c,
    'rubber',
    seg: 10,
    at: Matrix4.translationValues(x, 0, z),
  );
}

/// A tyre wall: three stacks of three tyres in a row, the top ones
/// painted (red, white, red).
void _tyreWall(ShapeKit k) {
  for (final (i, x) in const [(0, -0.62), (1, 0.0), (2, 0.62)]) {
    for (var level = 0; level < 3; level++) {
      _tyreFlat(
        k,
        x,
        level * 0.22,
        0,
        level < 2 ? _twTyre : (i.isOdd ? _twWhite : _twRed),
      );
    }
    // The top's ring and its dark hole.
    _lathe(
      k,
      const [(0.66, 0.27), (0.66, 0.15), (0.62, 0.15), (0.62, 0)],
      i.isOdd ? _twWhite : _twRed,
      'rubber',
      seg: 10,
      at: Matrix4.translationValues(x, 0, 0),
    );
    _lathe(
      k,
      const [(0.621, 0.149), (0.621, 0)],
      _twHole,
      'rubber',
      seg: 10,
      at: Matrix4.translationValues(x, 0, 0),
    );
  }
}

// ------------------------------------------------------ concrete wall

const _jwBody = 0xFFC4BEB2, _jwTop = 0xFFF0ECE2;

/// A concrete safety wall block, 2 m long along x: wide at its foot,
/// narrow at its top, a painted band along its top.
void _jersey(ShapeKit k) {
  const prof = <AgP>[
    (-0.3, 0.0),
    (0.3, 0.0),
    (0.3, 0.08),
    (0.12, 0.3),
    (0.09, 0.74),
    (-0.09, 0.74),
    (-0.12, 0.3),
    (-0.3, 0.08),
  ];
  _geo(
    k,
    agPrism(prof, -0.99, 0.99, rep: 0.4),
    Matrix4.rotationY(math.pi / 2),
    _jwBody,
    'concrete',
  );
  _box(k, 1.98, 0.08, 0.18, _jwTop, 0, 0.78, 0, tile: 'enamel');
}

// ----------------------------------------------------- chevron board

const _cvBoard = 0xFFF2C434, _cvArrow = 0xFF1E1E22, _cvLegs = 0xFF3A3C42;

/// A chevron board facing +z: two legs, a yellow board, black chevrons
/// pointing to +x ([right]: the driver's right as they face it is -x,
/// so a board pointing to the driver's right points to -x).
void _chevronBoard(ShapeKit k, {required bool right}) {
  for (final x in const [-0.38, 0.38]) {
    _box(k, 0.06, 1.12, 0.06, _cvLegs, x, 0.56, 0, tile: 'gunmetal');
  }
  _box(k, 1.0, 0.64, 0.04, _cvBoard, 0, 1.42, 0, tile: 'enamel');
  // (Two chevrons side by side, 3 mm off the board's face.)
  final dir = right ? -1.0 : 1.0;
  for (final cx in const [-0.2, 0.18]) {
    final m = Matrix4.translationValues(cx, 1.42, 0.023);
    for (final s in const [-1.0, 1.0]) {
      _mark(
        k,
        [
          (-0.13 * dir, 0.24 * s),
          (0.0, 0.24 * s),
          (0.13 * dir, 0.0),
          (0.0, 0.0),
        ],
        m,
        _cvArrow,
      );
    }
  }
}

void _chevronR(ShapeKit k) => _chevronBoard(k, right: true);
void _chevronL(ShapeKit k) => _chevronBoard(k, right: false);

// -------------------------------------------------------- marker post

const _mpBody = 0xFFF0ECE2, _mpBand = 0xFF1E1E22, _mpLens = 0xFFD8322E;

/// A white roadside marker post: a black band near its top, a red
/// reflector facing +z.
void _markerPost(ShapeKit k) {
  _box(k, 0.12, 0.9, 0.12, _mpBody, 0, 0.45, 0, tile: 'plastic');
  _box(k, 0.124, 0.16, 0.124, _mpBand, 0, 0.98, 0, tile: 'plastic');
  _box(k, 0.06, 0.1, 0.006, _mpLens, 0, 0.8, 0.063, tile: 'acrylic');
  _box(k, 0.12, 0.02, 0.12, _mpBody, 0, 1.07, 0, tile: 'plastic');
}

// --------------------------------------------------- explosive barrel

const _xbBody = 0xFFC8302A, _xbHoop = 0xFF4A2A28, _xbBand = 0xFFF2C434;
const _xbMark = 0xFF1E1E22;

/// A steel drum (0.58 m across, 0.88 m tall) of something that burns:
/// red, two rolled hoops, a yellow band with black hazard diamonds (no
/// words), a lid with its bung.
void _barrel(ShapeKit k) {
  const r = 0.29;
  _lathe(
    k,
    const [(0, 0), (0, r - 0.01), (0.02, r), (0.86, r), (0.88, r - 0.01)],
    _xbBody,
    'enamel',
    seg: 12,
  );
  _lathe(k, const [(0.88, r - 0.01), (0.88, 0)], _xbBody, 'enamel', seg: 12);
  for (final y in const [0.29, 0.59]) {
    _lathe(
      k,
      [
        (y - 0.02, r),
        (y - 0.02, r + 0.012),
        (y + 0.02, r + 0.012),
        (y + 0.02, r),
      ],
      _xbHoop,
      'gunmetal',
      seg: 12,
    );
  }
  _lathe(
    k,
    const [(0.4, r), (0.4, r + 0.004), (0.5, r + 0.004), (0.5, r)],
    _xbBand,
    'enamel',
    seg: 12,
  );
  // (Hazard diamonds on the band, round the drum.)
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2;
    final m =
        Matrix4.rotationY(a) * Matrix4.translationValues(0, 0.45, r + 0.007);
    _mark(
      k,
      const [(0, -0.045), (0.045, 0), (0, 0.045), (-0.045, 0)],
      m,
      _xbMark,
    );
  }
  // (The bung on the lid.)
  _lathe(
    k,
    const [(0.88, 0.05), (0.905, 0.05), (0.905, 0)],
    _xbHoop,
    'gunmetal',
    seg: 8,
    at: Matrix4.translationValues(0.15, 0, 0.05),
  );
}

// -------------------------------------------------------------- crate

const _crBody = 0xFFB08050, _crTrim = 0xFF7A5232;

/// A wooden crate (0.9 m cube): boarded sides and a frame round each
/// face's edges.
void _crate(ShapeKit k) {
  const s = 0.9, f = 0.08;
  _box(
    k,
    s - 0.02,
    s - 0.02,
    s - 0.02,
    _crBody,
    0,
    s / 2,
    0,
    tile: 'np_boards',
  );
  // (The frame: its edges along each axis, standing just proud.)
  for (final a in const [-1.0, 1.0]) {
    for (final b in const [-1.0, 1.0]) {
      final o = s / 2 - f / 2;
      _box(k, s, f, f, _crTrim, 0, s / 2 + b * o, a * o, tile: 'np_boards');
      _box(k, f, s - 2 * f, f, _crTrim, a * o, s / 2, b * o, tile: 'np_boards');
      _box(
        k,
        f,
        f,
        s - 2 * f,
        _crTrim,
        a * o,
        s / 2 + b * o,
        0,
        tile: 'np_boards',
      );
    }
  }
}

// ----------------------------------------------------------- registry

RoomObjectType _tk(
  String id,
  String label,
  int w,
  int d,
  double h,
  void Function(ShapeKit) shape,
  BreakTag? breaks,
) => RoomObjectType(
  id,
  label,
  'Track',
  w,
  d,
  h,
  shape,
  tags: RoomTags(breaks: breaks),
);

/// The Track kit's props (see the top of track_props.dart).
final trackObjects = <RoomObjectType>[
  _tk(
    'tkTyreWall',
    'Tyre wall',
    4,
    2,
    0.66,
    _tyreWall,
    const BreakTag('knocks', speed: 9),
  ),
  _tk('tkJersey', 'Concrete safety wall', 4, 2, 0.82, _jersey, null),
  _tk(
    'tkChevronR',
    'Chevron board (right)',
    2,
    1,
    1.74,
    _chevronR,
    const BreakTag('smashes', speed: 4),
  ),
  _tk(
    'tkChevronL',
    'Chevron board (left)',
    2,
    1,
    1.74,
    _chevronL,
    const BreakTag('smashes', speed: 4),
  ),
  _tk(
    'tkMarkerPost',
    'Marker post',
    1,
    1,
    1.08,
    _markerPost,
    const BreakTag('knocks', speed: 2),
  ),
  _tk(
    'tkBarrel',
    'Explosive barrel',
    2,
    2,
    0.905,
    _barrel,
    const BreakTag('explodes', speed: 3, blast: 4.5),
  ),
  _tk(
    'tkCrate',
    'Wooden crate',
    2,
    2,
    0.9,
    _crate,
    const BreakTag('smashes', speed: 3),
  ),
];

const _trackCols = <String, _Cols>{
  'tkTyreWall': _Cols(body: _twTyre, accent: _twRed, trim: _twWhite),
  'tkJersey': _Cols(body: _jwBody, trim: _jwTop),
  'tkChevronR': _Cols(body: _cvBoard, accent: _cvArrow, metal: _cvLegs),
  'tkChevronL': _Cols(body: _cvBoard, accent: _cvArrow, metal: _cvLegs),
  'tkMarkerPost': _Cols(body: _mpBody, accent: _mpBand, trim: _mpLens),
  'tkBarrel': _Cols(body: _xbBody, trim: _xbHoop, accent: _xbBand),
  'tkCrate': _Cols(body: _crBody, trim: _crTrim),
};

final _chevronWays = [
  _way(
    'redWhite',
    'Red, white chevrons',
    body: 0xFFD8322E,
    accent: 0xFFF0ECE2,
    metal: _cvLegs,
  ),
  _way(
    'blue',
    'Blue, white chevrons',
    body: 0xFF2E5CC8,
    accent: 0xFFF0ECE2,
    metal: 0xFFF0ECE2,
  ),
  _way(
    'pink',
    'Hot pink, black',
    body: 0xFFE0508C,
    accent: 0xFF1E1E22,
    metal: 0xFF1E1E22,
  ),
  _way(
    'faded',
    'Faded yellow',
    body: 0xFFC8B068,
    accent: 0xFF3A3632,
    metal: 0xFF7E7A72,
    muted: true,
  ),
];

final _trackWays = <String, List<RoomColourway>>{
  'tkTyreWall': [
    _way(
      'blueWhite',
      'Blue and white tops',
      body: _twTyre,
      accent: 0xFF2E5CC8,
      trim: 0xFFF0ECE2,
    ),
    _way(
      'limePink',
      'Lime and pink tops',
      body: _twTyre,
      accent: 0xFF8ACC2E,
      trim: 0xFFE0508C,
    ),
    _way(
      'yellowBlack',
      'Yellow and black tops',
      body: _twTyre,
      accent: 0xFFF2C434,
      trim: 0xFF1E1E22,
    ),
    _way(
      'bare',
      'Bare rubber',
      body: _twTyre,
      accent: _twTyre,
      trim: _twTyre,
      muted: true,
    ),
  ],
  'tkJersey': [
    _way('redBand', 'Red band', body: _jwBody, trim: 0xFFD8322E),
    _way('blueBand', 'Blue band', body: _jwBody, trim: 0xFF2E5CC8),
    _way('teal', 'Painted teal', body: 0xFF3A8C8A, trim: 0xFFF0ECE2),
    _way(
      'raw',
      'Raw concrete',
      body: 0xFFA8A298,
      trim: 0xFFA8A298,
      muted: true,
    ),
  ],
  'tkChevronR': _chevronWays,
  'tkChevronL': _chevronWays,
  'tkMarkerPost': [
    _way(
      'orange',
      'Orange reflector',
      body: _mpBody,
      accent: _mpBand,
      trim: 0xFFF08A2A,
    ),
    _way(
      'blackBand',
      'Black, white band',
      body: 0xFF2A2A2E,
      accent: 0xFFF0ECE2,
      trim: 0xFFD8322E,
    ),
    _way(
      'yellow',
      'Yellow, black band',
      body: 0xFFF2C434,
      accent: _mpBand,
      trim: 0xFFD8322E,
    ),
    _way(
      'weathered',
      'Weathered',
      body: 0xFFCCC4B4,
      accent: 0xFF4A4642,
      trim: 0xFF9A4A42,
      muted: true,
    ),
  ],
  'tkBarrel': [
    _way(
      'yellow',
      'Yellow, black band',
      body: 0xFFE8B830,
      trim: 0xFF3A3632,
      accent: 0xFF1E1E22,
    ),
    _way(
      'toxic',
      'Toxic green',
      body: 0xFF6AC03A,
      trim: 0xFF2A3A2A,
      accent: 0xFFF2C434,
    ),
    _way(
      'blue',
      'Blue, white band',
      body: 0xFF2E5CC8,
      trim: 0xFF22283A,
      accent: 0xFFF0ECE2,
    ),
    _way(
      'rusty',
      'Rusty',
      body: 0xFF8A4A30,
      trim: 0xFF4A2E22,
      accent: 0xFFB0904A,
      muted: true,
    ),
  ],
  'tkCrate': [
    _way('painted', 'Painted green', body: 0xFF4A7A4A, trim: 0xFF2E4A2E),
    _way('pale', 'Pale pine', body: 0xFFD8B884, trim: 0xFFA8845A),
    _way('red', 'Barn red', body: 0xFFA8382E, trim: 0xFFF0ECE2),
    _way(
      'old',
      'Old and grey',
      body: 0xFF8C8478,
      trim: 0xFF5E584E,
      muted: true,
    ),
  ],
};
