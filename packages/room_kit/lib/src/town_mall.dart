part of 'town_objects.dart';

// The mall (batch 2), after Photo World's underground shopping mall
// (src/models/mall28f.js) and the shuttered shop row (shops28c.js):
//   twShutter    a shopfront's roll-up shutter on the wall: slatted curtain,
//                guide rails, bottom bar with its lock, the housing and a
//                ledge over it; its other look is half open
//   twPillar     a mirror-chrome pillar: a steel kick ring, a dark ring and
//                a flared cap where it meets a 2.6 m ceiling
//   twMallBench  a granite slab on a dark plinth, wood slats along its top
//   twMallBin    a round steel bin: kick ring, a coloured band, a rolled rim
//                and a dome lid, the slot
//   twPlanter    a plaza planter (cityplaza.js): walls, a cap, soil, the
//                catalogue's own plants in a row

/// A lathe round the y axis ([profile]: (height, radius) from the bottom
/// up), tinted photo tile [ph].
void _lathe(ShapeKit k, List<AgP> profile, int c, String ph, {int seg = 16}) {
  final g = agLathe(profile, seg: seg, rep: 0.4);
  k.mesh(
    g.build(Matrix4.rotationX(-math.pi / 2)),
    c,
    tex: _twPh(ph),
    map: const TexMap.mesh(),
  );
}

/// A box shown only in looks [looks] (0: shut, 1: half open), cut into
/// pieces no more than 0.3 m across and up when [cut] (a box all the
/// same: the room's merge carves what lies inside another box).
void _lookBox(
  ShapeKit k,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z,
  Set<int> looks, {
  String? ph,
  bool cut = false,
}) {
  final nx = cut ? math.max(1, (w / 0.3).ceil()) : 1;
  final ny = cut ? math.max(1, (h / 0.3).ceil()) : 1;
  final base = ph == null ? null : _twMap(ph);
  for (var i = 0; i < nx; i++) {
    for (var j = 0; j < ny; j++) {
      final ox = -w / 2 + w * (i + 0.5) / nx;
      final oy = -h / 2 + h * (j + 0.5) / ny;
      final pw = w / nx, phh = h / ny;
      k.parts.add(
        ShapePart(
          'body',
          boxMesh(pw, phh, d),
          c,
          Matrix4.translation(Vector3(x + ox, y + oy, z)),
          half: Vector3(pw / 2, phh / 2, d / 2),
          tex: ph == null ? null : _twPh(ph),
          map: base == null
              ? null
              : TexMap(base.metresU, base.metresV, u0: -ox, v0: -oy),
          inLooks: looks,
        ),
      );
    }
  }
}

// ------------------------------------------------------------- shutter

const _sSlat = 0xFFE9EAE8, _sSeam = 0xFFB9BAB8, _sSteel = 0xFF9EA2AA;
const _sHousing = 0xFFF4F4F2, _sInside = 0xFF5A4A3E, _sLock = 0xFF2A2A30;

/// A 4 m shopfront shutter, 2.2 m to its housing: the curtain of slats
/// (a seam under each, standing proud) between two guide rails, the
/// bottom bar with a lock, the housing box over it and a ledge on top.
/// Half open (its other look), the curtain stops a metre up over the
/// shop's dim inside.
void _shutter(ShapeKit k) {
  const ow = 3.8, cw = 3.78, sh = 2.2, pitch = 0.075;
  for (final s in [-1.0, 1.0]) {
    _tb(
      k,
      0.06,
      sh,
      0.06,
      _sSteel,
      s * (ow / 2 + 0.03),
      sh / 2,
      0.04,
      ph: 'silver_chrome',
      cut: true,
    );
  }
  // (The shop inside, seen under a half-open curtain.)
  _lookBox(
    k,
    cw,
    0.99,
    0.01,
    _sInside,
    0,
    0.5,
    0.015,
    {1},
    ph: 'board',
    cut: true,
  );
  for (final (look, lift) in [(0, 0.01), (1, 1.0)]) {
    final h = sh - 0.01 - lift;
    _lookBox(
      k,
      cw,
      h,
      0.02,
      _sSlat,
      0,
      lift + h / 2,
      0.04,
      {look},
      ph: 'enamel',
      cut: true,
    );
    for (var y = lift + 0.06 + pitch; y < sh - 0.03; y += pitch) {
      _lookBox(k, cw, 0.012, 0.006, _sSeam, 0, y, 0.053, {look});
    }
    _lookBox(
      k,
      cw,
      0.06,
      0.04,
      _sSteel,
      0,
      lift + 0.03,
      0.074,
      {look},
      ph: 'silver_chrome',
      cut: true,
    );
    _lookBox(k, 0.12, 0.04, 0.02, _sLock, 0, lift + 0.03, 0.106, {look});
  }
  _tb(
    k,
    ow + 0.12,
    0.3,
    0.26,
    _sHousing,
    0,
    sh + 0.15,
    0.14,
    ph: 'enamel',
    cut: true,
  );
  _tb(
    k,
    ow + 0.2,
    0.06,
    0.34,
    _sHousing,
    0,
    sh + 0.33,
    0.18,
    ph: 'enamel',
    cut: true,
  );
}

// ------------------------------------------------------------- pillar

const _pChrome = 0xFFD8DCE2, _pRing = 0xFF2A2A30, _pKick = 0xFF8A8E96;

/// The mall's mirror-chrome pillar (1 m across, 2.6 m: a room's usual
/// ceiling): a steel kick ring, the chrome shaft, a dark ring, a cap
/// flaring out to the ceiling.
void _pillar(ShapeKit k) {
  _lathe(
    k,
    const [(0, 0), (0, 0.505), (0.1, 0.505), (0.1, 0.5)],
    _pKick,
    'gunmetal',
    seg: 20,
  );
  _lathe(
    k,
    const [(0.1, 0.5), (2.12, 0.5)],
    _pChrome,
    'silver_chrome',
    seg: 20,
  );
  _lathe(
    k,
    const [(2.12, 0.5), (2.12, 0.515), (2.19, 0.515), (2.19, 0.5)],
    _pRing,
    'rubber',
    seg: 20,
  );
  _lathe(
    k,
    const [(2.19, 0.5), (2.6, 0.62), (2.6, 0)],
    _pChrome,
    'silver_chrome',
    seg: 20,
  );
}

// ------------------------------------------------------------- bench

const _bStone = 0xFF8C8A88, _bSlat = 0xFF8A6040, _bPlinth = 0xFF3A3836;

/// The mall bench: a granite slab 1.6 m long on a dark plinth set well in
/// (a shadow under the stone), five wood slats laid along its top,
/// overhanging its ends a little.
void _mallBench(ShapeKit k) {
  _tb(k, 1.36, 0.26, 0.32, _bPlinth, 0, 0.13, 0, ph: 'enamel', cut: true);
  _tb(k, 1.6, 0.1, 0.5, _bStone, 0, 0.31, 0, ph: 'enamel', cut: true);
  for (var i = 0; i < 5; i++) {
    _tb(
      k,
      1.7,
      0.04,
      0.08,
      _bSlat,
      0,
      0.38,
      -0.2 + i * 0.1,
      ph: 'board',
      cut: true,
    );
  }
}

// ------------------------------------------------------------- planter

const _lRim = 0xFFD9C49A, _lCap = 0xFFE8DCC0, _lSoil = 0xFF3A2C20;

/// A plaza planter 2.9 m by 1.9 m (Photo World's city plaza,
/// src/models/cityplaza.js): four walls 0.55 m high, a cap round the top,
/// soil, planted with the catalogue's own bushes, ferns and flowers in a
/// row (each a node of its own, as on the shop's shelves).
void _planter(ShapeKit k) {
  const w = 2.9, d = 1.9, h = 0.55, t = 0.18;
  for (final s in [-1.0, 1.0]) {
    _tb(
      k,
      w,
      h,
      t,
      _lRim,
      0,
      h / 2,
      s * (d / 2 - t / 2),
      ph: 'enamel',
      cut: true,
    );
    _tb(
      k,
      t,
      h,
      d - 2 * t,
      _lRim,
      s * (w / 2 - t / 2),
      h / 2,
      0,
      ph: 'enamel',
      cut: true,
    );
  }
  // (The cap: four slabs round the top, overhanging a little.)
  const c = 0.26, ch = 0.06;
  for (final s in [-1.0, 1.0]) {
    _tb(
      k,
      w + 0.04,
      ch,
      c,
      _lCap,
      0,
      h + ch / 2,
      s * (d / 2 + 0.02 - c / 2),
      ph: 'enamel',
      cut: true,
    );
    _tb(
      k,
      c,
      ch,
      d + 0.04 - 2 * c,
      _lCap,
      s * (w / 2 + 0.02 - c / 2),
      h + ch / 2,
      0,
      ph: 'enamel',
    );
  }
  _tb(
    k,
    w - 2 * t,
    0.02,
    d - 2 * t,
    _lSoil,
    0,
    h - 0.06,
    0,
    ph: 'rubber',
    cut: true,
  );
  // (The plants: bushes in a row at the back of the bed, flowers in
  // front of them; none reaches past the cap's inner edge.)
  const x0 = -w / 2 + c + 0.02, x1 = w / 2 - c - 0.02;
  const avoid = {_lRim, _lCap, _lSoil};
  _goodsRow(
    k,
    const ['ntBushCone', 'ntBushBerry'],
    x0,
    x1,
    h - 0.05,
    -0.22,
    gap: 0.1,
    maxH: 1.8,
    avoid: avoid,
  );
  _goodsRow(
    k,
    const ['ntTulips', 'ntDaisies'],
    x0 + 0.1,
    x1,
    h - 0.05,
    0.45,
    gap: 0.04,
    avoid: avoid,
  );
}

// ------------------------------------------------------------- bin

const _nSteel = 0xFFB8BCC4, _nLid = 0xFF2A2A30;
const _nBand = 0xFF2A52B8, _nKick = 0xFF5A5E64;

/// The mall's round steel bin (0.94 m): a dark kick ring at the foot, the
/// drum with a coloured band round its middle, a rolled rim and a low
/// dome lid over it, the slot under the rim.
void _mallBin(ShapeKit k) {
  _lathe(
    k,
    const [(0, 0), (0, 0.228), (0.08, 0.228), (0.08, 0.22)],
    _nKick,
    'gunmetal',
  );
  _lathe(k, const [(0.08, 0.22), (0.38, 0.22)], _nSteel, 'silver_chrome');
  _lathe(
    k,
    const [(0.38, 0.22), (0.38, 0.226), (0.5, 0.226), (0.5, 0.22)],
    _nBand,
    'enamel',
  );
  _lathe(k, const [(0.5, 0.22), (0.8, 0.22)], _nSteel, 'silver_chrome');
  _lathe(
    k,
    const [(0.8, 0.22), (0.8, 0.245), (0.83, 0.245), (0.83, 0.23)],
    _nLid,
    'rubber',
  );
  _lathe(
    k,
    const [(0.83, 0.23), (0.88, 0.2), (0.92, 0.12), (0.94, 0)],
    _nLid,
    'rubber',
  );
  k.box(0.14, 0.05, 0.012, 0xFF0D0D0D, 0, 0.74, 0.226);
}

// ------------------------------------------------------------- the list

final townMallObjects = <RoomObjectType>[
  RoomObjectType(
    'twShutter',
    'Shop shutter',
    'Mall',
    8,
    1,
    2.56,
    _shutter,
    mount: RoomMount.wall,
    tags: const RoomTags(swap: 'Half open'),
  ),
  RoomObjectType('twPillar', 'Chrome pillar', 'Mall', 3, 3, 2.6, _pillar),
  RoomObjectType(
    'twMallBench',
    'Mall bench',
    'Mall',
    4,
    1,
    0.4,
    _mallBench,
    tags: const RoomTags(
      seats: [SeatSpot(-0.45, 0.4, 0), SeatSpot(0.45, 0.4, 0)],
    ),
  ),
  RoomObjectType('twMallBin', 'Mall bin', 'Mall', 1, 1, 0.94, _mallBin),
  RoomObjectType('twPlanter', 'Mall planter', 'Mall', 6, 4, 2.2, _planter),
];

const _mallCols = <String, _TwCols>{
  'twShutter': _TwCols(
    body: _sSlat,
    trim: _sSeam,
    metal: _sSteel,
    accent: _sHousing,
  ),
  'twPillar': _TwCols(body: _pChrome, trim: _pRing, metal: _pKick),
  'twMallBench': _TwCols(body: _bStone, trim: _bSlat),
  'twMallBin': _TwCols(
    body: _nSteel,
    trim: _nLid,
    accent: _nBand,
    metal: _nKick,
  ),
  'twPlanter': _TwCols(body: _lRim, trim: _lCap),
};

final _mallWays = <String, List<RoomColourway>>{
  'twShutter': [
    _twWay(
      'yellowGreen',
      'Yellow, green seams',
      body: 0xFFF2C830,
      trim: 0xFF2E8A4A,
      metal: 0xFF8A8E96,
      accent: 0xFF2E8A4A,
    ),
    _twWay(
      'tealPink',
      'Teal, pink housing',
      body: 0xFF3FA6A0,
      trim: 0xFF2A6A66,
      metal: 0xFFC8D0DA,
      accent: 0xFFF08CB4,
    ),
    _twWay(
      'grapeOrange',
      'Grape and orange',
      body: 0xFF7A52C8,
      trim: 0xFF4A2E80,
      metal: 0xFF5A5660,
      accent: 0xFFFF8A2A,
    ),
    _twWay(
      'rustGrey',
      'Faded grey',
      body: 0xFFB8B4AC,
      trim: 0xFF8A867E,
      metal: 0xFF6A6660,
      accent: 0xFFC8C4BA,
      muted: true,
    ),
  ],
  'twPillar': [
    _twWay(
      'gold',
      'Gold and black',
      body: 0xFFE0C050,
      trim: 0xFF1E1E22,
      metal: 0xFF2A2A30,
    ),
    _twWay(
      'pinkChrome',
      'Pink chrome',
      body: 0xFFF0A0C8,
      trim: 0xFF38D8F0,
      metal: 0xFFC8D0DA,
    ),
    _twWay(
      'tealRing',
      'Chrome, teal ring',
      body: 0xFFD8DCE2,
      trim: 0xFF2AB0A8,
      metal: 0xFF2AB0A8,
    ),
    _twWay(
      'brushed',
      'Brushed steel',
      body: 0xFF9EA2AA,
      trim: 0xFF5A5664,
      metal: 0xFF5A5664,
      muted: true,
    ),
  ],
  'twMallBench': [
    _twWay(
      'pinkStone',
      'Pink stone, dark slats',
      body: 0xFFD89AA8,
      trim: 0xFF4A3028,
    ),
    _twWay(
      'blackTeal',
      'Black stone, teal slats',
      body: 0xFF2E2C30,
      trim: 0xFF2AA8A0,
    ),
    _twWay(
      'sandOrange',
      'Sandstone, orange slats',
      body: 0xFFD8C090,
      trim: 0xFFE8702A,
    ),
    _twWay(
      'concrete',
      'Concrete and pine',
      body: 0xFFA8A49C,
      trim: 0xFFC8A070,
      muted: true,
    ),
  ],
  'twMallBin': [
    _twWay(
      'redBlack',
      'Red and black',
      body: 0xFFD8302E,
      trim: 0xFF1E1E22,
      accent: 0xFFF4F2EE,
      metal: 0xFF1E1E22,
    ),
    _twWay(
      'limeGrape',
      'Lime and grape',
      body: 0xFF9CD848,
      trim: 0xFF5A2E8A,
      accent: 0xFFFF7AB8,
      metal: 0xFF5A2E8A,
    ),
    _twWay(
      'brassBlack',
      'Brass and black',
      body: 0xFFD0B060,
      trim: 0xFF1E1E22,
      accent: 0xFF1E1E22,
      metal: 0xFF8A6A3A,
    ),
    _twWay(
      'greenGrey',
      'Park green',
      body: 0xFF4A6A54,
      trim: 0xFF3A3C42,
      accent: 0xFFC8C0A8,
      metal: 0xFF3A3C42,
      muted: true,
    ),
  ],
  'twPlanter': [
    _twWay(
      'terrazzoPink',
      'Pink terrazzo, white cap',
      body: 0xFFE8A8B8,
      trim: 0xFFF4F2EE,
    ),
    _twWay('tealCream', 'Teal, cream cap', body: 0xFF2E8A8E, trim: 0xFFF0E6CC),
    _twWay(
      'orangeGrey',
      'Orange, grey cap',
      body: 0xFFE8803A,
      trim: 0xFF8A8E96,
    ),
    _twWay(
      'concrete',
      'Concrete',
      body: 0xFFA8A49C,
      trim: 0xFFC8C4BC,
      muted: true,
    ),
  ],
};
