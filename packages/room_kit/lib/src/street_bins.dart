part of 'street_objects.dart';

// Bins, bags, the bus stop and the bench:
//   sfBinSlat    a round slatted street bin (library131's slatted bin,
//                109_pocket_park): a foot, a dark liner, twelve slats round
//                it and a rolled rim
//   sfBinSquare  a square bin with a roof on corner posts over the opening
//                (library145's trash bin): ribbed body, dark opening, roof
//   sfBinBags    a pile of three tied bin bags at the kerb (library145's
//                bin bag heap; the binbag photo texture)
//   sfBusStop    a bus shelter (109_pocket_park's shelter by the road):
//                four posts, a roof with a fascia, a clear back, a slat
//                bench, a lit picture panel at one end (our own posters;
//                its other look another poster) and a round stop plate
//   sfBench      a street bench (library131's bench, the bench-stain
//                photo): wooden slats on two steel side frames with arms

// ------------------------------------------------------------- slat bin

const _bsSlat = 0xFF2E7A5E, _bsRim = 0xFF243A32, _bsLiner = 0xFF2A2A2E;

void _binSlat(ShapeKit k) {
  const top = 0.86;
  _lathe(
    k,
    const [(0, 0), (0, 0.24), (0.06, 0.24), (0.06, 0)],
    _bsRim,
    'rubber',
    seg: 12,
  );
  // The liner: up from the foot, over its rim, down inside to its floor.
  _lathe(
    k,
    const [(0.06, 0.2), (top, 0.2), (top, 0.185), (0.3, 0.185), (0.3, 0)],
    _bsLiner,
    'plastic',
    seg: 12,
  );
  for (var i = 0; i < 12; i++) {
    final a = (i + 0.5) * 2 * math.pi / 12;
    const r = 0.2 + 0.012 + 0.006;
    _box(
      k,
      0.05,
      0.78,
      0.024,
      _bsSlat,
      r * math.sin(a),
      0.06 + 0.39,
      r * math.cos(a),
      tile: 'enamel',
      turnY: a,
    );
  }
  _lathe(
    k,
    const [
      (top, 0.19),
      (top, 0.25),
      (top + 0.04, 0.25),
      (top + 0.04, 0.19),
      (top, 0.19),
    ],
    _bsRim,
    'rubber',
    seg: 12,
  );
}

// ------------------------------------------------------------- square bin

const _bqBody = 0xFF2A2C34, _bqRib = 0xFF3C3F4A, _bqRoof = 0xFF2A2C34;
const _bqDark = 0xFF141418;

void _binSquare(ShapeKit k) {
  const w = 0.5, h = 0.74;
  _box(k, w, h, w, _bqBody, 0, h / 2, 0, tile: 'enamel');
  // Ribs down each side, standing off it.
  for (final side in [0.0, math.pi / 2, math.pi, -math.pi / 2]) {
    for (final o in [-0.15, -0.05, 0.05, 0.15]) {
      final c = math.cos(side), s = math.sin(side);
      const zf = w / 2 + 0.01;
      _box(
        k,
        0.04,
        h - 0.1,
        0.02,
        _bqRib,
        o * c + zf * s,
        h / 2,
        -o * s + zf * c,
        tile: 'enamel',
        turnY: side,
      );
    }
  }
  // The opening: dark, under a roof on four corner posts.
  _box(k, 0.4, 0.18, 0.4, _bqDark, 0, h + 0.09, 0);
  for (final (x, z) in [(1, 1), (1, -1), (-1, 1), (-1, -1)]) {
    _box(
      k,
      0.04,
      0.18,
      0.04,
      _bqRoof,
      x * (w / 2 - 0.02),
      h + 0.09,
      z * (w / 2 - 0.02),
      tile: 'enamel',
    );
  }
  _box(k, w + 0.08, 0.05, w + 0.08, _bqRoof, 0, h + 0.205, 0, tile: 'enamel');
  _box(k, w - 0.06, 0.03, w - 0.06, _bqRib, 0, h + 0.245, 0, tile: 'enamel');
}

// ------------------------------------------------------------- bags

const _bgBag = 0xFF2A2A30, _bgBag2 = 0xFF3A5AA0, _bgTie = 0xFFE8C83A;

/// One tied bag at ([x], [z]): [r] round its fullest, [h] to its neck,
/// turned [turn], its knot on top.
void _bag(
  ShapeKit k,
  double x,
  double z,
  double r,
  double h,
  double turn,
  int c,
) {
  final at = Matrix4.translation(Vector3(x, 0, z)) * Matrix4.rotationY(turn);
  _lathe(
    k,
    [
      (0, 0),
      (0, r * 0.7),
      (h * 0.12, r * 0.95),
      (h * 0.4, r),
      (h * 0.72, r * 0.82),
      (h * 0.92, r * 0.36),
      (h, r * 0.14),
    ],
    c,
    'plastic',
    seg: 7,
    at: at,
  );
  // The tie and the twisted ends.
  _lathe(
    k,
    [(h, r * 0.14), (h + 0.03, r * 0.16), (h + 0.05, r * 0.1)],
    _bgTie,
    'rubber',
    seg: 5,
    at: at,
  );
  _lathe(
    k,
    [(h + 0.05, r * 0.1), (h + 0.1, r * 0.2), (h + 0.13, 0)],
    c,
    'plastic',
    seg: 5,
    at: at,
  );
}

void _binBags(ShapeKit k) {
  _bag(k, -0.24, -0.2, 0.22, 0.46, 0.3, _bgBag);
  _bag(k, 0.25, -0.18, 0.2, 0.42, 1.1, _bgBag);
  _bag(k, 0.0, 0.25, 0.18, 0.34, 2.0, _bgBag2);
}

// ------------------------------------------------------------- bus stop

const _bpFrame = 0xFF2E3A46, _bpRoof = 0xFFE8E4DA, _bpFascia = 0xFFE8742A;
const _bpGlass = 0xFFCFE6EA, _bpWood = 0xFFB07A48, _bpPlate = 0xFF2E64C0;
const _bpMark = 0xFFF4F2EA;

/// The bus shelter (3.5 m by 1.5 m, 2.5 m tall; the road side is +z).
void _busStop(ShapeKit k) {
  const hw = 1.6, zb = -0.6, zf = 0.55, roofY = 2.38;
  for (final x in [-hw, hw]) {
    for (final z in [zb, zf]) {
      _box(k, 0.08, roofY, 0.08, _bpFrame, x, roofY / 2, z, tile: 'enamel');
    }
  }
  // The roof (in pieces, so no long face sorts against the posts' tops),
  // its fascia along the front and a trim along the back.
  for (var i = 0; i < 4; i++) {
    _box(
      k,
      3.48 / 4,
      0.08,
      1.46,
      _bpRoof,
      -1.74 + 3.48 * (i + 0.5) / 4,
      roofY + 0.04,
      -0.02,
      tile: 'enamel',
    );
  }
  for (var i = 0; i < 4; i++) {
    _box(
      k,
      3.48 / 4,
      0.16,
      0.04,
      _bpFascia,
      -1.74 + 3.48 * (i + 0.5) / 4,
      roofY + 0.04,
      0.73,
      tile: 'enamel',
    );
  }
  // The clear back between the back posts, rails over and under it.
  for (var i = 0; i < 3; i++) {
    _box(
      k,
      3.1 / 3 - 0.01,
      1.6,
      0.012,
      _bpGlass,
      -1.55 + 3.1 * (i + 0.5) / 3,
      1.25,
      zb,
      group: 'clear',
    );
  }
  for (final y in [0.42, 2.08]) {
    _box(k, 3.12, 0.06, 0.05, _bpFrame, 0, y, zb, tile: 'enamel');
  }
  // The bench: three slats on two legs, along the back.
  for (var i = 0; i < 3; i++) {
    _box(
      k,
      2.0,
      0.04,
      0.1,
      _bpWood,
      -0.25,
      0.46,
      zb + 0.12 + i * 0.115,
      tile: 'board',
    );
  }
  for (final x in [-1.05, 0.55]) {
    _box(k, 0.05, 0.44, 0.3, _bpFrame, x, 0.22, zb + 0.23, tile: 'enamel');
  }
  // The picture panel at the +x end: a frame between the posts, a lit
  // poster in each side (another in its other look).
  const pz = (zb + zf) / 2, pd = 0.96, ph = 1.4, py = 1.25;
  _box(k, 0.1, ph + 0.12, pd + 0.06, _bpFrame, hw, py, pz, tile: 'enamel');
  // (The legs under it.)
  for (final z in [pz - 0.3, pz + 0.3]) {
    _box(
      k,
      0.06,
      py - ph / 2 - 0.06,
      0.06,
      _bpFrame,
      hw,
      (py - ph / 2 - 0.06) / 2,
      z,
      tile: 'enamel',
    );
  }
  for (final s in [-1.0, 1.0]) {
    k.box(
      0.004,
      ph,
      pd,
      0xFFFFFFFF,
      hw + s * 0.054,
      py,
      pz,
      tex: 'poster_skater',
      alt: 'poster_flame',
      map: TexMap(pd, ph, u0: -pd / 2, v0: ph / 2),
      lit: true,
    );
  }
  // The stop plate on the front post at the -x end: round, a white band.
  final plate = Matrix4.translation(Vector3(-hw + 0.15, 2.05, zf + 0.04));
  _geo(
    k,
    agLathe(const [(0, 0), (0, 0.17), (0.02, 0.17), (0.02, 0)], seg: 14),
    plate,
    _bpPlate,
    'enamel',
  );
  _mark(
    k,
    _rect(0, 0, 0.24, 0.06),
    Matrix4.translation(Vector3(-hw + 0.15, 2.05, zf + 0.062)),
    _bpMark,
  );
}

// ------------------------------------------------------------- bench

const _bnSlat = 0xFFB07A48, _bnFrame = 0xFF2A2C34;

/// A street bench (1.7 m): four seat slats and three back slats between
/// two steel side frames (front and back legs, a seat rail, an arm).
void _bench(ShapeKit k) {
  const hw = 0.8;
  for (final s in [-1.0, 1.0]) {
    final x = s * (hw + 0.025);
    _box(k, 0.05, 0.42, 0.05, _bnFrame, x, 0.21, 0.2, tile: 'enamel');
    _box(k, 0.05, 0.86, 0.05, _bnFrame, x, 0.43, -0.22, tile: 'enamel');
    _box(k, 0.05, 0.05, 0.37, _bnFrame, x, 0.395, -0.01, tile: 'enamel');
    _box(k, 0.05, 0.22, 0.05, _bnFrame, x, 0.53, 0.2, tile: 'enamel');
    _box(k, 0.07, 0.04, 0.52, _bnFrame, x, 0.66, -0.01, tile: 'enamel');
  }
  for (var i = 0; i < 4; i++) {
    _box(
      k,
      hw * 2,
      0.04,
      0.09,
      _bnSlat,
      0,
      0.44,
      -0.15 + i * 0.1,
      tile: 'board',
    );
  }
  for (var i = 0; i < 3; i++) {
    _box(
      k,
      hw * 2,
      0.1,
      0.035,
      _bnSlat,
      0,
      0.56 + i * 0.12,
      -0.2,
      tile: 'board',
    );
  }
}

RoomObjectType _binSlatType() =>
    RoomObjectType('sfBinSlat', 'Slatted bin', 'Street', 1, 1, 0.9, _binSlat);
RoomObjectType _binSquareType() => RoomObjectType(
  'sfBinSquare',
  'Square bin',
  'Street',
  2,
  2,
  1.0,
  _binSquare,
);
RoomObjectType _binBagsType() =>
    RoomObjectType('sfBinBags', 'Bin bags', 'Street', 2, 2, 0.6, _binBags);
RoomObjectType _busStopType() => RoomObjectType(
  'sfBusStop',
  'Bus stop',
  'Street',
  7,
  3,
  2.5,
  _busStop,
  tags: const RoomTags(
    light: LightTag(1.6, 1.25, -0.02, range: 3),
    swap: 'Other poster',
    seats: [
      SeatSpot(-0.9, 0.48, -0.3),
      SeatSpot(-0.25, 0.48, -0.3),
      SeatSpot(0.4, 0.48, -0.3),
    ],
  ),
);
RoomObjectType _benchType() => RoomObjectType(
  'sfBench',
  'Street bench',
  'Street',
  4,
  2,
  0.86,
  _bench,
  tags: const RoomTags(
    seats: [SeatSpot(-0.4, 0.46, 0.0), SeatSpot(0.4, 0.46, 0.0)],
  ),
);

const _binCols = <String, _Cols>{
  'sfBinSlat': _Cols(body: _bsSlat, trim: _bsRim, accent: _bsLiner),
  'sfBinSquare': _Cols(body: _bqBody, trim: _bqRib),
  'sfBinBags': _Cols(body: _bgBag, accent: _bgBag2, trim: _bgTie),
  'sfBusStop': _Cols(
    body: _bpFrame,
    trim: _bpRoof,
    accent: _bpFascia,
    metal: _bpPlate,
  ),
  'sfBench': _Cols(body: _bnSlat, metal: _bnFrame),
};

final _binWays = <String, List<RoomColourway>>{
  'sfBinSlat': [
    _way(
      'orange',
      'Orange, black rim',
      body: 0xFFE8742A,
      trim: 0xFF24222C,
      accent: 0xFF2A2A2E,
    ),
    _way(
      'purple',
      'Purple, lime rim',
      body: 0xFF6A3AB8,
      trim: 0xFF8ACC2E,
      accent: 0xFF241E30,
    ),
    _way(
      'sky',
      'Sky blue, white rim',
      body: 0xFF4AA8E0,
      trim: 0xFFF2F2EC,
      accent: 0xFF22303A,
    ),
    _way(
      'black',
      'Black iron',
      body: 0xFF2E3034,
      trim: 0xFF1E2024,
      accent: 0xFF141416,
      muted: true,
    ),
  ],
  'sfBinSquare': [
    _way('red', 'Red, dark ribs', body: 0xFFC8342C, trim: 0xFF7A1E1A),
    _way('teal', 'Teal, white ribs', body: 0xFF1E8A8A, trim: 0xFFE8F0EC),
    _way('yellow', 'Yellow, black ribs', body: 0xFFF0C02A, trim: 0xFF24222C),
    _way(
      'green',
      'Park green',
      body: 0xFF3E5A48,
      trim: 0xFF4E6A58,
      muted: true,
    ),
  ],
  'sfBinBags': [
    _way(
      'blue',
      'Blue bags',
      body: 0xFF2E4E9A,
      accent: 0xFF2A2A30,
      trim: 0xFFE84A3A,
    ),
    _way(
      'white',
      'White and black',
      body: 0xFFE8E8E2,
      accent: 0xFF2A2A30,
      trim: 0xFF3AB0E0,
    ),
    _way(
      'pink',
      'Pink and green',
      body: 0xFFE86AA8,
      accent: 0xFF3AA05A,
      trim: 0xFFF4F0E6,
    ),
    _way(
      'grey',
      'Grey',
      body: 0xFF5A5C62,
      accent: 0xFF3A3C42,
      trim: 0xFFC8C4B8,
      muted: true,
    ),
  ],
  'sfBusStop': [
    _way(
      'lime',
      'Lime fascia, white roof',
      body: 0xFF2A2C34,
      trim: 0xFFF2F0E8,
      accent: 0xFF8ACC2E,
      metal: 0xFFE8742A,
    ),
    _way(
      'pink',
      'Pink frame, teal fascia',
      body: 0xFFD8508E,
      trim: 0xFFF4EEDC,
      accent: 0xFF2AB0B0,
      metal: 0xFF2A3A8A,
    ),
    _way(
      'yellow',
      'Yellow frame, blue fascia',
      body: 0xFFE8B82A,
      trim: 0xFFE8E4DA,
      accent: 0xFF2E64C0,
      metal: 0xFFC8342C,
    ),
    _way(
      'grey',
      'Plain grey',
      body: 0xFF6A6E74,
      trim: 0xFFC8C8C2,
      accent: 0xFF8A8E94,
      metal: 0xFF3A5A8A,
      muted: true,
    ),
  ],
  'sfBench': [
    _way('teal', 'Red slats, teal frame', body: 0xFFC8483A, metal: 0xFF1E8A8A),
    _way(
      'yellow',
      'Yellow slats, navy frame',
      body: 0xFFE8C040,
      metal: 0xFF243A6E,
    ),
    _way(
      'white',
      'White slats, pink frame',
      body: 0xFFF0EEE6,
      metal: 0xFFD8508E,
    ),
    _way(
      'park',
      'Weathered wood, black frame',
      body: 0xFF8A7058,
      metal: 0xFF24262A,
      muted: true,
    ),
  ],
};
