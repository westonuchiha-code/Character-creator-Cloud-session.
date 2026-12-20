part of 'town_objects.dart';

// The shop (batch 1), after Photo World's grocery and corner store
// (src/models/grocery.js, batch77.js, random64.js) and the indoor mall
// passage's wire rack (batch75.js). What stands on them is the
// catalogue's own goods (soda, sweets, handhelds, tapes, vape packs...),
// the same models in their colourways and looks ([TownStock]):
//   twGondola   double-sided shelving, four levels a side, stocked
//   twCooler    a glass-door drinks cooler: lit back, five shelves of soda,
//               a steel-framed glass door
//   twCheckout  the checkout: a counter with a belt and the register's
//               screen on a post, sweets and lighters by the till
//   twMagRack   a white wire display rack, six leaning tiers of 7 inch
//               singles in their sleeves

const _twInk = 0xFF1C1C20;

/// A row of goods along x from [x0] to [x1], standing at height [y],
/// their middles at depth [z], facing +z (or -z: [back]): [types] taken
/// in turn, each in its next colourway and look; none taller than
/// [maxH], each in a pile [stack] high. [seed] starts the turn somewhere
/// else.
void _goodsRow(
  ShapeKit k,
  List<String> types,
  double x0,
  double x1,
  double y,
  double z, {
  bool back = false,
  double maxH = 1,
  double gap = 0.015,
  int seed = 0,
  int stack = 1,
  Set<int> avoid = const {},
}) {
  final turn = back ? Matrix4.rotationY(math.pi) : null;
  var x = x0, i = seed, tries = 0;
  while (tries < types.length) {
    final type = types[i % types.length];
    final ways = _waysOf(type);
    final way = ways[(i ~/ types.length + i) % ways.length];
    final looks = _looksOf(type);
    final look = looks < 2 ? 0 : (i * 3) % looks;
    final (w, h, _) = _stockSize(type, way: way, look: look, turn: turn);
    i++;
    if (h * stack > maxH || x + w > x1) {
      tries++;
      continue;
    }
    tries = 0;
    for (var j = 0; j < stack; j++) {
      _stock(
        k,
        type,
        x + w / 2,
        y + j * (h + 0.001),
        z,
        way: way,
        look: look,
        turn: turn,
        avoid: avoid,
      );
    }
    x += w + gap;
  }
}

// ------------------------------------------------------------- gondola

const _gShelf = 0xFFE7E6E1, _gStrip = 0xFFFBFBF8, _gTag = 0xFFF6D43A;

/// A double-sided gondola 1.4 m long, 1.7 m tall: a centre spine, a deep
/// base, three shelves a side above it, boxes and packets standing on
/// each level with a printed band, a price strip along each shelf's
/// edge with a yellow tag here and there, end posts.
void _gondola(ShapeKit k) {
  const len = 1.4, h = 1.7, half = 0.47;
  // (The spine and the base: the bottom level.)
  _tb(k, len, h, 0.08, _gShelf, 0, h / 2, 0, ph: 'enamel', cut: true);
  for (final s in [-1.0, 1.0]) {
    _tb(
      k,
      len,
      0.15,
      0.42,
      _gShelf,
      0,
      0.075,
      s * 0.25,
      ph: 'enamel',
      cut: true,
    );
  }
  for (final x in [-1.0, 1.0]) {
    _tb(
      k,
      0.03,
      h,
      0.94,
      _gShelf,
      x * (len / 2 + 0.015),
      h / 2,
      0,
      ph: 'enamel',
      cut: true,
    );
  }
  const avoid = {_gShelf, _gStrip, _gTag};
  // (Each side its own goods, by level, each a pile [stacks] high:
  // drink cases low, then boxed sweets, tapes, cartons.)
  const front = [
    ['sdCase'],
    ['cnBoxBar'],
    ['tpVhsSleeve'],
    ['tbCarton'],
  ];
  const rear = [
    ['sdCase'],
    ['sgFloppyBox'],
    ['vpTallBox', 'vpWindowBox'],
    ['vrSingle'],
  ];
  const stacks = [
    [2, 6, 3, 4],
    [2, 3, 1, 2],
  ];
  const gaps = [
    [0.02, 0.015, 0.02, 0.02],
    [0.02, 0.02, 0.04, 0.02],
  ];
  for (final s in [-1.0, 1.0]) {
    for (var level = 0; level < 4; level++) {
      final y = 0.15 + level * 0.42;
      if (level > 0) {
        _tb(
          k,
          len,
          0.03,
          0.42,
          _gShelf,
          0,
          y - 0.015,
          s * 0.25,
          ph: 'enamel',
          cut: true,
        );
      }
      // (The price strip on the shelf's front edge, a tag on it.)
      final ey = level == 0 ? 0.09 : y - 0.03;
      _tb(k, len, 0.05, 0.02, _gStrip, 0, ey, s * half);
      k.box(
        0.07,
        0.035,
        0.008,
        _gTag,
        -0.4 + level * 0.25,
        ey,
        s * (half + 0.014),
      );
      _goodsRow(
        k,
        (s > 0 ? front : rear)[level],
        -len / 2 + 0.03,
        len / 2 - 0.03,
        y,
        s * 0.3,
        back: s < 0,
        maxH: level == 3 ? 0.26 : 0.37,
        seed: level * 2 + (s > 0 ? 0 : 1),
        stack: stacks[s > 0 ? 0 : 1][level],
        gap: gaps[s > 0 ? 0 : 1][level],
        avoid: avoid,
      );
    }
  }
}

// ------------------------------------------------------------- cooler

const _cBody = 0xFF2A2C30, _cSteel = 0xFFB8BCC4, _cBack = 0xFFF2F4F6;

/// A reach-in cooler bay (1 m wide, 2.1 m tall): a dark cabinet, its lit
/// white back, five wire shelves with price strips, gallon jugs (caps in
/// three colours) on the low shelves and cartons on the top two, a steel
/// door frame round a glass pane, a long handle.
void _cooler(ShapeKit k) {
  const back = -0.38, front = 0.36;
  for (final s in [-1.0, 1.0]) {
    _tb(
      k,
      0.04,
      1.92,
      0.74,
      _cBody,
      s * 0.48,
      1.06,
      -0.01,
      ph: 'enamel',
      cut: true,
    );
  }
  _tb(k, 1.0, 0.08, 0.74, _cBody, 0, 2.06, -0.01, ph: 'enamel', cut: true);
  _tb(k, 1.0, 0.1, 0.74, _cBody, 0, 0.05, -0.01, ph: 'enamel', cut: true);
  _tb(k, 0.92, 1.92, 0.03, _cBody, 0, 1.06, back - 0.015, cut: true);
  // (The lit back panel, cut in the same pieces as the back behind it:
  // each piece sorts against its own, from every side and in any file.)
  _tb(
    k,
    0.92,
    1.92,
    0.01,
    _cBack,
    0,
    1.06,
    back + 0.01,
    cut: true,
    group: 'glow',
  );
  // (Drinks: cases of soda low, cans up top.)
  const rows = [
    ['sdCase'],
    ['sdCase'],
    ['sdCanTall'],
    ['sdCan'],
    ['sdCan'],
  ];
  for (var shelf = 0; shelf < 5; shelf++) {
    final y = 0.18 + shelf * 0.38;
    k.box(
      0.92,
      0.02,
      0.6,
      _cSteel,
      0,
      y - 0.01,
      -0.06,
      tex: _twPh('silver_chrome'),
      map: _twMap('silver_chrome'),
    );
    k.box(0.92, 0.04, 0.012, _gStrip, 0, y - 0.03, 0.246);
    _goodsRow(
      k,
      rows[shelf],
      -0.44,
      0.44,
      y,
      0.0,
      maxH: 0.35,
      gap: shelf < 2 ? 0.03 : 0.02,
      stack: shelf < 2 ? 2 : 1,
      seed: shelf,
      avoid: const {_cBody, _cSteel, _gStrip},
    );
  }
  // (The door: a steel frame, the glass, the handle.)
  for (final y in [0.06, 2.04]) {
    k.box(
      0.96,
      0.06,
      0.05,
      _cSteel,
      0,
      y,
      front,
      tex: _twPh('silver_chrome'),
      map: _twMap('silver_chrome'),
    );
  }
  for (final s in [-1.0, 1.0]) {
    k.box(
      0.05,
      1.92,
      0.05,
      _cSteel,
      s * 0.455,
      1.05,
      front,
      tex: _twPh('silver_chrome'),
      map: _twMap('silver_chrome'),
    );
  }
  _tb(
    k,
    0.86,
    1.92,
    0.006,
    0xFFD8ECF4,
    0,
    1.05,
    front,
    cut: true,
    group: 'clear',
  );
  k.box(
    0.03,
    0.9,
    0.03,
    _cSteel,
    0.39,
    1.2,
    front + 0.06,
    tex: _twPh('silver_chrome'),
    map: _twMap('silver_chrome'),
  );
  for (final y in [0.8, 1.6]) {
    k.box(0.025, 0.025, 0.04, _cSteel, 0.39, y, front + 0.035);
  }
}

// ------------------------------------------------------------- checkout

const _kBody = 0xFF3B3D40, _kTop = 0xFFD8D6CF, _kBelt = 0xFF151515;

/// The checkout counter (1.9 m long, 0.92 m high): a dark body over a kick
/// plate, a pale top, the black belt with its end roller and side rails
/// on the customer's left, the register's screen on a post facing the
/// cashier (behind, -z) with a keypad and a cash drawer under the top.
void _checkout(ShapeKit k) {
  _tb(k, 1.86, 0.08, 0.72, _twInk, 0, 0.04, 0, ph: 'rubber');
  _tb(k, 1.9, 0.8, 0.78, _kBody, 0, 0.48, 0, ph: 'plastic', cut: true);
  _tb(k, 1.94, 0.04, 0.82, _kTop, 0, 0.9, 0, ph: 'board', cut: true);
  // (The belt and its rails.)
  _tb(k, 1.1, 0.02, 0.5, _kBelt, -0.35, 0.93, 0.05, ph: 'rubber', cut: true);
  k.box(0.04, 0.04, 0.5, _cSteel, -0.92, 0.94, 0.05);
  for (final z in [-0.22, 0.32]) {
    k.box(
      1.14,
      0.05,
      0.03,
      _cSteel,
      -0.35,
      0.945,
      z,
      tex: _twPh('silver_chrome'),
      map: _twMap('silver_chrome'),
    );
  }
  // (The register: a post, the screen's housing, the screen; a keypad.)
  k.box(0.05, 0.22, 0.05, _twInk, 0.62, 1.03, -0.12);
  _tb(k, 0.4, 0.3, 0.06, _twInk, 0.62, 1.29, -0.12, ph: 'plastic');
  k.box(0.36, 0.25, 0.01, 0xFF66E0A0, 0.62, 1.29, -0.155, group: 'glow');
  _tb(k, 0.3, 0.04, 0.2, _twInk, 0.6, 0.94, -0.26, ph: 'plastic');
  for (var i = 0; i < 4; i++) {
    for (var j = 0; j < 3; j++) {
      k.box(
        0.04,
        0.012,
        0.035,
        _kTop,
        0.5 + i * 0.065,
        0.965,
        -0.32 + j * 0.055,
      );
    }
  }
  // (By the till, for the customer: a box of candy bars, lighters, the
  // cartridge stand.)
  const avoid = {_kBody, _kTop, _cSteel, _twInk};
  _stock(k, 'cnDisplay', 0.38, 0.92, 0.15, avoid: avoid);
  final lighters = _waysOf('ltDisposable');
  for (var i = 0; i < 4; i++) {
    _stock(
      k,
      'ltDisposable',
      0.58 + i * 0.035,
      0.92,
      0.3,
      way: lighters[(i + 1) % lighters.length],
      avoid: avoid,
    );
  }
  _stock(k, 'vpStand', 0.85, 0.92, 0.26, avoid: avoid);
  // (The cash drawer, on the cashier's side.)
  _tb(k, 0.44, 0.12, 0.03, _twInk, 0.6, 0.8, -0.395, ph: 'plastic');
  k.box(0.12, 0.02, 0.02, _cSteel, 0.6, 0.8, -0.415);
}

// ------------------------------------------------------------- wire rack

const _mWire = 0xFFF0F0EC;

/// A rod from [a] to [b] (x, y, z) as a thin square bar.
void _rod(
  ShapeKit k,
  (double, double, double) a,
  (double, double, double) b,
  double t,
  int c,
) {
  final dx = b.$1 - a.$1, dy = b.$2 - a.$2, dz = b.$3 - a.$3;
  final l = math.sqrt(dx * dx + dy * dy + dz * dz);
  if (dx.abs() > 1e-9) {
    k.box(
      l,
      t,
      t,
      c,
      (a.$1 + b.$1) / 2,
      (a.$2 + b.$2) / 2,
      (a.$3 + b.$3) / 2,
      tex: _twPh('silver_chrome'),
      map: _twMap('silver_chrome'),
    );
    return;
  }
  // (Up and back: turned about x.)
  k.box(
    t,
    l,
    t,
    c,
    a.$1,
    (a.$2 + b.$2) / 2,
    (a.$3 + b.$3) / 2,
    turnX: math.atan2(dz, dy),
    tex: _twPh('silver_chrome'),
    map: _twMap('silver_chrome'),
  );
}

/// The indoor mall's white wire rack (0.9 m wide, 1.9 m tall; the
/// photo's held magazines, which the catalogue has none of yet): two
/// leaning side ladders, six tiers stepping back as they rise, each a
/// wire tray and a front lip with four of the catalogue's 7 inch singles
/// leaning in it, feet.
void _magRack(ShapeKit k) {
  const w = 0.9, lean = -0.25;
  // (Side ladders: a front and a back rail each, leaning back.)
  for (final s in [-1.0, 1.0]) {
    final x = s * (w / 2 + 0.01);
    _rod(k, (x, 0.04, 0.17), (x, 1.89, -0.06), 0.014, _mWire);
    _rod(k, (x, 0.04, -0.21), (x, 1.89, -0.13), 0.014, _mWire);
    k.box(
      0.04,
      0.04,
      0.44,
      _twInk,
      x,
      0.02,
      -0.02,
      tex: _twPh('rubber'),
      map: _twMap('rubber'),
    );
  }
  for (var tier = 0; tier < 6; tier++) {
    final y = 0.3 + tier * 0.25, z = 0.13 - tier * 0.04;
    // (The tray under the magazines' feet and the lip in front of them.)
    _rod(
      k,
      (-w / 2, y - 0.012, z + 0.01),
      (w / 2, y - 0.012, z + 0.01),
      0.01,
      _mWire,
    );
    _rod(
      k,
      (-w / 2, y + 0.04, z + 0.05),
      (w / 2, y + 0.04, z + 0.05),
      0.008,
      _mWire,
    );
    // (Four singles leaning in it, the catalogue's own.)
    const type = 'vrSingle';
    final ways = _waysOf(type);
    final looks = _looksOf(type);
    for (var i = 0; i < 4; i++) {
      final n = tier * 4 + i;
      _stock(
        k,
        type,
        -w / 2 + 0.115 + i * 0.225,
        y,
        z - 0.02,
        way: ways[n % ways.length],
        look: looks < 2 ? 0 : n % looks,
        turn: Matrix4.rotationX(math.pi / 2 + lean),
        avoid: const {_mWire},
      );
    }
  }
}

// ------------------------------------------------------------- the list

final townShopObjects = <RoomObjectType>[
  RoomObjectType(
    'twGondola',
    'Shop shelving (gondola)',
    'Shop',
    3,
    2,
    1.7,
    _gondola,
  ),
  RoomObjectType(
    'twCooler',
    'Drinks cooler',
    'Shop',
    2,
    2,
    2.1,
    _cooler,
    tags: const RoomTags(
      light: LightTag(0, 1.1, 0.3, colour: 0xFFE8F4FF, range: 2.5),
    ),
  ),
  RoomObjectType(
    'twCheckout',
    'Checkout counter',
    'Shop',
    4,
    2,
    1.44,
    _checkout,
    tags: const RoomTags(
      surfaceTop: 0.92,
      light: LightTag(0.62, 1.29, -0.3, colour: 0xFF9AF0C0, range: 1.5),
    ),
  ),
  RoomObjectType('twMagRack', 'Wire display rack', 'Shop', 2, 1, 1.9, _magRack),
];

const _shopCols = <String, _TwCols>{
  'twGondola': _TwCols(body: _gShelf, trim: _gStrip, accent: _gTag),
  'twCooler': _TwCols(body: _cBody, metal: _cSteel, trim: _gStrip),
  'twCheckout': _TwCols(
    body: _kBody,
    trim: _kTop,
    metal: _cSteel,
    accent: _twInk,
  ),
  'twMagRack': _TwCols(body: _mWire),
};

final _shopWays = <String, List<RoomColourway>>{
  'twGondola': [
    _twWay(
      'mint',
      'Mint and white',
      body: 0xFF9ED8C0,
      trim: 0xFFFBFBF8,
      accent: 0xFFFF5AA8,
    ),
    _twWay(
      'tangerine',
      'Tangerine, cream strips',
      body: 0xFFF08A3A,
      trim: 0xFFF4EEDC,
      accent: 0xFF5A3E9A,
    ),
    _twWay(
      'navyLime',
      'Navy, lime strips',
      body: 0xFF2A3A7A,
      trim: 0xFFB4E04C,
      accent: 0xFFFFD84A,
    ),
    _twWay(
      'almond',
      'Almond and grey',
      body: 0xFFE0D8C4,
      trim: 0xFFB8B4AC,
      accent: 0xFFD8C890,
      muted: true,
    ),
  ],
  'twCooler': [
    _twWay(
      'redChrome',
      'Cherry red',
      body: 0xFFC8303A,
      metal: 0xFFC8D0DA,
      trim: 0xFFF4EEDC,
    ),
    _twWay(
      'tealBrass',
      'Teal and brass',
      body: 0xFF2A8A8E,
      metal: 0xFFD0B060,
      trim: 0xFFF4EEDC,
    ),
    _twWay(
      'grapeLime',
      'Grape and lime',
      body: 0xFF5A2E8A,
      metal: 0xFFC8D0DA,
      trim: 0xFFB4E04C,
    ),
    _twWay(
      'whiteSteel',
      'White and steel',
      body: 0xFFE8E6E0,
      metal: 0xFF8A8E96,
      trim: 0xFFF4F2EA,
      muted: true,
    ),
  ],
  'twCheckout': [
    _twWay(
      'tealPink',
      'Teal and pink top',
      body: 0xFF2EA8B0,
      trim: 0xFFFF9AC0,
      metal: 0xFFC8D0DA,
      accent: 0xFF1E1E22,
    ),
    _twWay(
      'yellowBlack',
      'Yellow and black',
      body: 0xFFF0C030,
      trim: 0xFF2A2A30,
      metal: 0xFFC8D0DA,
      accent: 0xFF2A2A30,
    ),
    _twWay(
      'purpleSilver',
      'Purple and silver',
      body: 0xFF6A3EA8,
      trim: 0xFFE8E6E0,
      metal: 0xFFE8E6E0,
      accent: 0xFF24242A,
    ),
    _twWay(
      'putty',
      'Putty and brown',
      body: 0xFFCFC2A0,
      trim: 0xFF8A6A4A,
      metal: 0xFF8A8E96,
      accent: 0xFF3A3632,
      muted: true,
    ),
  ],
  'twMagRack': [
    _twWay('chrome', 'Chrome wire', body: 0xFFC8D0DA),
    _twWay('pink', 'Pink wire', body: 0xFFFF7AB8),
    _twWay('black', 'Black wire', body: 0xFF2A2A30),
    _twWay('gold', 'Gold wire', body: 0xFFD8B060, muted: true),
  ],
};
