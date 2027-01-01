/// Shop and hall pieces ([hallObjects]), from the owner's JRPG
/// pictures (2026-12-26): a crate of fruit, a map board on legs, a
/// carpet runner, a throne, a flower gate that glows and a tall urn;
/// with their colour slots and colourways ([hallSlots],
/// [hallColourways]).
///
/// Built from faceted skins and flat faces (nature_shapes.dart) in three
/// flat tones with the owner's photo grain. Each stands on y = 0, its
/// footprint centred on the origin, its front to +z; nothing runs
/// through anything else.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _wood = 'np_boards', _stone = 'nt_rock';

typedef _Tones = ({int light, int mid, int dark});

// (Crate and board wood, a throne's frame.)
const _Tones _oak = (light: 0xFFD8A070, mid: 0xFFB07848, dark: 0xFF744840);
// (Oranges, a runner's border, gilding.)
const _Tones _gold = (light: 0xFFFFE08C, mid: 0xFFF2B43C, dark: 0xFFB8743C);
// (Apples, a runner, a cushion.)
const _Tones _red = (light: 0xFFF08C70, mid: 0xFFD45C4C, dark: 0xFF8C3444);
// (Limes, a map's land.)
const _Tones _lime = (light: 0xFFC8E878, mid: 0xFF8CC050, dark: 0xFF4C8848);
// (A map's sea, an urn's glaze.)
const _Tones _sea = (light: 0xFF8CD0E8, mid: 0xFF4C9CD0, dark: 0xFF34609C);
// (Cut stone.)
const _Tones _ash = (light: 0xFFDCD4C8, mid: 0xFFB4ACA8, dark: 0xFF7C748C);
// (A runner's field.)
const _Tones _carpet = (light: 0xFFC8404C, mid: 0xFFA83044, dark: 0xFF70203C);
const _dark = 0xFF2A2434;
const _petal = 0xFFFF8CC8, _petalDeep = 0xFFE050A0, _heart = 0xFFFFF0A0;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

/// What [make] builds, added to [k] as parts of [group]: glowing with
/// [lit], shown only in [states] if given.
void _buildAs(
  ShapeKit k,
  String group,
  void Function(NtKit n) make, {
  bool lit = false,
  Set<String>? states,
}) {
  final own = ShapeKit();
  _build(own, make);
  for (final p in own.parts) {
    k.parts.add(
      ShapePart(
        group,
        p.mesh,
        p.colour,
        p.transform,
        tex: lit ? null : p.tex,
        altTex: lit ? null : p.altTex,
        map: lit ? null : p.map,
        lit: lit,
        inStates: states,
      ),
    );
  }
}

NtRing _r(
  double y,
  double r,
  int c,
  String? tex, {
  double? rz,
  double cx = 0,
  double cz = 0,
  double rough = 0,
  double square = 0,
  double turn = 0,
  int lobes = 0,
  double lobe = 0,
}) => NtRing(
  y,
  r,
  c,
  rz: rz,
  cx: cx,
  cz: cz,
  rough: rough,
  square: square,
  turn: turn,
  lobes: lobes,
  lobe: lobe,
  tex: tex,
);

void _quad(
  NtKit n,
  Vector3 a,
  Vector3 b,
  Vector3 c,
  Vector3 e,
  int col,
  String? tex,
) {
  n.tri(a, b, c, col, tex: tex, ua: (0, 0), ub: (1, 0), uc: (1, 1));
  n.tri(a, c, e, col, tex: tex, ua: (0, 0), ub: (1, 1), uc: (0, 1));
}

/// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]): its long sides
/// in [side], its ends in [ends] (or [side]), its top in [top] (none if
/// null) and, with [under], its underside.
void _box(
  NtKit n,
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1,
  int side,
  int? top,
  String? tex, {
  bool under = false,
  int? ends,
}) {
  final e = ends ?? side;
  _quad(
    n,
    Vector3(x0, y0, z1),
    Vector3(x1, y0, z1),
    Vector3(x1, y1, z1),
    Vector3(x0, y1, z1),
    side,
    tex,
  );
  _quad(
    n,
    Vector3(x1, y0, z0),
    Vector3(x0, y0, z0),
    Vector3(x0, y1, z0),
    Vector3(x1, y1, z0),
    side,
    tex,
  );
  _quad(
    n,
    Vector3(x1, y0, z1),
    Vector3(x1, y0, z0),
    Vector3(x1, y1, z0),
    Vector3(x1, y1, z1),
    e,
    tex,
  );
  _quad(
    n,
    Vector3(x0, y0, z0),
    Vector3(x0, y0, z1),
    Vector3(x0, y1, z1),
    Vector3(x0, y1, z0),
    e,
    tex,
  );
  if (top != null) {
    _quad(
      n,
      Vector3(x0, y1, z1),
      Vector3(x1, y1, z1),
      Vector3(x1, y1, z0),
      Vector3(x0, y1, z0),
      top,
      tex,
    );
  }
  if (under) {
    _quad(
      n,
      Vector3(x0, y0, z0),
      Vector3(x1, y0, z0),
      Vector3(x1, y0, z1),
      Vector3(x0, y0, z1),
      side,
      tex,
    );
  }
}

/// A long box from [x0] to [x1], its front, back, top and (with
/// [under]) underside cut into lengths of about half a metre, its two
/// ends closed once.
void _run(
  NtKit n,
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1,
  _Tones t,
  String? tex, {
  bool top = true,
  bool under = false,
  bool ends = true,
  bool back = true,
}) {
  final cuts = ((x1 - x0) / 0.5).ceil();
  for (var i = 0; i < cuts; i++) {
    final a = x0 + (x1 - x0) * i / cuts, b = x0 + (x1 - x0) * (i + 1) / cuts;
    _quad(
      n,
      Vector3(a, y0, z1),
      Vector3(b, y0, z1),
      Vector3(b, y1, z1),
      Vector3(a, y1, z1),
      t.mid,
      tex,
    );
    if (back) {
      _quad(
        n,
        Vector3(b, y0, z0),
        Vector3(a, y0, z0),
        Vector3(a, y1, z0),
        Vector3(b, y1, z0),
        t.dark,
        tex,
      );
    }
    if (top) {
      _quad(
        n,
        Vector3(a, y1, z1),
        Vector3(b, y1, z1),
        Vector3(b, y1, z0),
        Vector3(a, y1, z0),
        t.light,
        tex,
      );
    }
    if (under) {
      _quad(
        n,
        Vector3(a, y0, z0),
        Vector3(b, y0, z0),
        Vector3(b, y0, z1),
        Vector3(a, y0, z1),
        t.dark,
        tex,
      );
    }
  }
  if (ends) {
    _quad(
      n,
      Vector3(x1, y0, z1),
      Vector3(x1, y0, z0),
      Vector3(x1, y1, z0),
      Vector3(x1, y1, z1),
      t.dark,
      tex,
    );
    _quad(
      n,
      Vector3(x0, y0, z0),
      Vector3(x0, y0, z1),
      Vector3(x0, y1, z1),
      Vector3(x0, y1, z0),
      t.dark,
      tex,
    );
  }
}

// ---------------------------------------------------------- fruit crate

/// A crate of fruit, 0.9 m by 0.7 m and 0.38 m tall: a boarded box open
/// on a dark inside, heaped with fruit in three colours.
void _fruitCrate(ShapeKit k) => _build(k, (n) {
  const b = _oak;
  _run(n, -0.45, 0, -0.35, 0.45, 0.24, 0.35, b, _wood, top: false);
  // (The rim, in four lengths round the dark inside, all in one plane.)
  void top(double x0, double z0, double x1, double z1, int c) => _quad(
    n,
    Vector3(x0, 0.24, z1),
    Vector3(x1, 0.24, z1),
    Vector3(x1, 0.24, z0),
    Vector3(x0, 0.24, z0),
    c,
    null,
  );
  top(-0.45, -0.35, 0.45, -0.31, b.light);
  top(-0.45, 0.31, 0.45, 0.35, b.light);
  top(-0.45, -0.31, -0.41, 0.31, b.light);
  top(0.41, -0.31, 0.45, 0.31, b.light);
  top(-0.41, -0.31, 0.41, 0.31, _dark);
  // (The fruit: three rows of four, standing on the inside.)
  for (var r = 0; r < 3; r++) {
    for (var c = 0; c < 4; c++) {
      final t = [_gold, _red, _lime][(r + c) % 3];
      final x = -0.3 + c * 0.2 + (r.isOdd ? 0.03 : -0.03), z = -0.2 + r * 0.2;
      final rad = 0.085 - ((r * 3 + c) % 3) * 0.008;
      n.skin(
        [
          _r(0.241, rad * 0.6, t.dark, null, cx: x, cz: z),
          _r(0.24 + rad * 0.9, rad, t.mid, null, cx: x, cz: z),
          _r(0.24 + rad * 1.5, rad * 0.6, t.light, null, cx: x, cz: z),
        ],
        5,
        apex: 0.24 + rad * 1.7,
      );
    }
  }
});

// ------------------------------------------------------------ map board

// (A made-up coast, eight squares by six: land where a 1 is.)
const _coast = [
  '00110000',
  '01111001',
  '01110011',
  '00100111',
  '10000110',
  '11000000',
];

/// A map board, 1.4 m wide and 1.62 m tall on two legs: a framed chart
/// of a made-up coast, land and sea in squares.
void _mapBoard(ShapeKit k) => _build(k, (n) {
  const b = _oak;
  const z0 = -0.02, z1 = 0.02;
  for (final x in const [-0.6, 0.56]) {
    for (final (y0, y1) in const [(0.0, 0.3), (0.3, 0.6)]) {
      _box(n, x, y0, z0, x + 0.04, y1, z1, b.dark, null, _wood);
    }
  }
  // (The board's face: the frame and the chart's squares side by side
  // in one plane; its back plain.)
  void face(double x0, double y0, double x1, double y1, int c, [String? tex]) =>
      _quad(
        n,
        Vector3(x0, y0, z1),
        Vector3(x1, y0, z1),
        Vector3(x1, y1, z1),
        Vector3(x0, y1, z1),
        c,
        tex,
      );
  face(-0.7, 0.6, 0.7, 0.66, b.mid, _wood);
  face(-0.7, 1.56, 0.7, 1.62, b.light, _wood);
  face(-0.7, 0.66, -0.64, 1.56, b.mid, _wood);
  face(0.64, 0.66, 0.7, 1.56, b.mid, _wood);
  for (var r = 0; r < 6; r++) {
    for (var c = 0; c < 8; c++) {
      final land = _coast[r][c] == '1';
      final x = -0.64 + c * 0.16, y = 1.56 - (r + 1) * 0.15;
      face(
        x,
        y,
        x + 0.16,
        y + 0.15,
        land
            ? ((r + c).isEven ? _lime.mid : _lime.light)
            : ((r + c).isEven ? _sea.mid : _sea.light),
      );
    }
  }
  for (var i = 0; i < 3; i++) {
    final x = -0.7 + i * 1.4 / 3;
    _quad(
      n,
      Vector3(x + 1.4 / 3, 0.6, z0),
      Vector3(x, 0.6, z0),
      Vector3(x, 1.62, z0),
      Vector3(x + 1.4 / 3, 1.62, z0),
      b.dark,
      _wood,
    );
  }
  _quad(
    n,
    Vector3(0.7, 0.6, z1),
    Vector3(0.7, 0.6, z0),
    Vector3(0.7, 1.62, z0),
    Vector3(0.7, 1.62, z1),
    b.dark,
    null,
  );
  _quad(
    n,
    Vector3(-0.7, 0.6, z0),
    Vector3(-0.7, 0.6, z1),
    Vector3(-0.7, 1.62, z1),
    Vector3(-0.7, 1.62, z0),
    b.dark,
    null,
  );
  _quad(
    n,
    Vector3(-0.7, 1.62, z1),
    Vector3(0.7, 1.62, z1),
    Vector3(0.7, 1.62, z0),
    Vector3(-0.7, 1.62, z0),
    b.light,
    null,
  );
  _quad(
    n,
    Vector3(-0.7, 0.6, z0),
    Vector3(0.7, 0.6, z0),
    Vector3(0.7, 0.6, z1),
    Vector3(-0.7, 0.6, z1),
    b.dark,
    null,
  );
});

// --------------------------------------------------------------- runner

/// A carpet runner, 1.9 m wide and 4 m long, flat on the floor: a
/// field between two borders, a band across each end.
void _runner(ShapeKit k) => _build(k, (n) {
  const c = _carpet, g = _gold;
  const y = 0.006;
  void flat(double x0, double z0, double x1, double z1, int col) => _quad(
    n,
    Vector3(x0, y, z1),
    Vector3(x1, y, z1),
    Vector3(x1, y, z0),
    Vector3(x0, y, z0),
    col,
    null,
  );
  for (var i = 0; i < 8; i++) {
    final z0 = -2.0 + i * 0.5, z1 = z0 + 0.5;
    final end = i == 0 || i == 7;
    flat(-0.95, z0, -0.8, z1, g.mid);
    flat(0.8, z0, 0.95, z1, g.mid);
    flat(-0.8, z0, 0, z1, end ? g.dark : (i.isEven ? c.mid : c.light));
    flat(0, z0, 0.8, z1, end ? g.dark : (i.isEven ? c.light : c.mid));
  }
});

// --------------------------------------------------------------- throne

/// A throne, 0.9 m wide and 1.8 m tall: a block of a seat with a
/// cushion between two arms, a tall back rising to a point.
void _throne(ShapeKit k) => _build(k, (n) {
  const b = _gold, c = _red;
  // (A step, the seat block, the arms and the cushion between them.)
  _box(n, -0.45, 0, -0.34, 0.45, 0.1, 0.45, b.dark, b.mid, null);
  _box(n, -0.38, 0.1, -0.3, 0.38, 0.5, 0.36, b.mid, null, null, ends: b.dark);
  for (final x in const [-0.38, 0.26]) {
    _box(
      n,
      x,
      0.5,
      -0.18,
      x + 0.12,
      0.72,
      0.36,
      b.mid,
      b.light,
      null,
      ends: b.dark,
    );
  }
  _box(n, -0.26, 0.5, -0.18, 0.26, 0.56, 0.34, c.mid, c.light, null);
  // (The back, in three lengths, and its point.)
  for (final (y0, y1) in const [(0.5, 0.9), (0.9, 1.3), (1.3, 1.5)]) {
    _quad(
      n,
      Vector3(0.38, y0, -0.3),
      Vector3(-0.38, y0, -0.3),
      Vector3(-0.38, y1, -0.3),
      Vector3(0.38, y1, -0.3),
      b.dark,
      null,
    );
    _quad(
      n,
      Vector3(0.38, y0, -0.18),
      Vector3(0.38, y0, -0.3),
      Vector3(0.38, y1, -0.3),
      Vector3(0.38, y1, -0.18),
      b.dark,
      null,
    );
    _quad(
      n,
      Vector3(-0.38, y0, -0.3),
      Vector3(-0.38, y0, -0.18),
      Vector3(-0.38, y1, -0.18),
      Vector3(-0.38, y1, -0.3),
      b.dark,
      null,
    );
    // (Its face: a gilt edge each side of a padded panel, in a plane.)
    _quad(
      n,
      Vector3(-0.38, y0, -0.18),
      Vector3(-0.26, y0, -0.18),
      Vector3(-0.26, y1, -0.18),
      Vector3(-0.38, y1, -0.18),
      b.mid,
      null,
    );
    _quad(
      n,
      Vector3(0.26, y0, -0.18),
      Vector3(0.38, y0, -0.18),
      Vector3(0.38, y1, -0.18),
      Vector3(0.26, y1, -0.18),
      b.mid,
      null,
    );
    _quad(
      n,
      Vector3(-0.26, y0, -0.18),
      Vector3(0.26, y0, -0.18),
      Vector3(0.26, y1, -0.18),
      Vector3(-0.26, y1, -0.18),
      y0 > 1.2 ? b.light : c.mid,
      null,
    );
  }
  final a = Vector3(-0.38, 1.5, -0.18), e = Vector3(0.38, 1.5, -0.18);
  final a0 = Vector3(-0.38, 1.5, -0.3), e0 = Vector3(0.38, 1.5, -0.3);
  final p = Vector3(0, 1.8, -0.18), p0 = Vector3(0, 1.8, -0.3);
  n.tri(a, e, p, b.light);
  n.tri(e0, a0, p0, b.dark);
  _quad(n, e, e0, p0, p, b.mid, null);
  _quad(n, a0, a, p, p0, b.mid, null);
});

// ---------------------------------------------------------- flower gate

/// A flower gate, 2.24 m across and 2.5 m tall: six glowing petals round a
/// bright heart, standing on a stone sill. A light; a game opens it
/// however it likes.
void _flowerGate(ShapeKit k) {
  _build(k, (n) {
    _run(n, -0.9, 0, -0.16, 0.9, 0.12, 0.16, _ash, _stone);
  });
  _buildAs(k, 'glow', (n) {
    const cy = 1.35;
    Vector3 at(double a, double r, double z) =>
        Vector3(math.sin(a) * r, cy + math.cos(a) * r, z);
    for (final z in const [0.02, -0.02]) {
      void tri(Vector3 a, Vector3 b, Vector3 c, int col) =>
          z > 0 ? n.tri(a, b, c, col) : n.tri(a, c, b, col);
      for (var i = 0; i < 6; i++) {
        final a0 = i * math.pi / 3,
            a1 = (i + 1) * math.pi / 3,
            am = (a0 + a1) / 2;
        // (The heart's wedge, then the petal: two halves from the
        // heart's edge out to its tip.)
        tri(at(a0, 0.3, z), Vector3(0, cy, z), at(a1, 0.3, z), _heart);
        tri(at(a0, 0.3, z), at(am, 0.78, z), at(am, 1.12, z), _petal);
        tri(at(a0, 0.3, z), at(a1, 0.3, z), at(am, 0.78, z), _petalDeep);
        tri(at(a1, 0.3, z), at(am, 1.12, z), at(am, 0.78, z), _petal);
      }
    }
  }, lit: true);
}

// ------------------------------------------------------------------ urn

/// A tall urn, 0.92 m: a glazed jar with a gilt lip on a stone foot.
void _urn(ShapeKit k) => _build(k, (n) {
  const c = _sea, g = _gold;
  n.skin(
    [
      _r(0, 0.16, _ash.dark, _stone),
      _r(0.06, 0.16, _ash.mid, _stone),
      _r(0.08, 0.09, c.dark, null),
      _r(0.3, 0.2, c.dark, null),
      _r(0.5, 0.23, c.mid, null),
      _r(0.7, 0.16, c.light, null),
      _r(0.8, 0.09, c.mid, null),
      _r(0.88, 0.13, g.mid, null),
      _r(0.9, 0.13, g.light, null),
    ],
    8,
    apex: 0.86,
  );
});

/// The shop and hall pieces.
final hallObjects = <RoomObjectType>[
  RoomObjectType(
    'hlFruitCrate',
    'Crate of fruit',
    'Shop',
    2,
    2,
    0.4,
    _fruitCrate,
    tags: const RoomTags(breaks: BreakTag('smashes', speed: 2)),
  ),
  RoomObjectType('hlMapBoard', 'Map board', 'Shop', 3, 1, 1.62, _mapBoard),
  RoomObjectType(
    'hlRunner',
    'Carpet runner',
    'Floor',
    4,
    8,
    0.01,
    _runner,
    cover: true,
  ),
  RoomObjectType('hlThrone', 'Throne', 'Seats', 2, 2, 1.8, _throne),
  RoomObjectType(
    'hlFlowerGate',
    'Flower gate',
    'Adventure',
    5,
    1,
    2.48,
    _flowerGate,
    tags: const RoomTags(
      light: LightTag(0, 1.35, 0, colour: 0xFFFF9CD0, range: 7),
    ),
  ),
  RoomObjectType(
    'hlUrn',
    'Tall urn',
    'Adventure',
    1,
    1,
    0.92,
    _urn,
    tags: const RoomTags(breaks: BreakTag('smashes', speed: 1.5)),
  ),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the wood, a runner's field, a throne's
/// frame or a glaze; `trim` a border, a cushion or one fruit; `accent`
/// and `metal` the other fruit, a map's land and sea, a gilt lip. A
/// gate's petals keep their glow.
final hallSlots = <String, List<ColourSlot>>{
  'hlFruitCrate': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', _all(_gold)),
    ColourSlot('accent', _all(_red)),
    ColourSlot('metal', _all(_lime)),
  ],
  'hlMapBoard': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', _all(_sea)),
    ColourSlot('accent', _all(_lime)),
  ],
  'hlRunner': [
    ColourSlot('body', _all(_carpet)),
    ColourSlot('trim', _all(_gold)),
  ],
  'hlThrone': [ColourSlot('body', _all(_gold)), ColourSlot('trim', _all(_red))],
  'hlFlowerGate': [ColourSlot('body', _all(_ash))],
  'hlUrn': [
    ColourSlot('body', _all(_sea)),
    ColourSlot('trim', _all(_ash)),
    ColourSlot('metal', _all(_gold)),
  ],
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
  int? metal,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
);

/// Their colourways.
final hallColourways = <String, List<RoomColourway>>{
  'hlFruitCrate': [
    _way(
      'berry',
      'Blue crate, berries',
      0xFF4C78D0,
      trim: 0xFF8C54B0,
      accent: 0xFFF078A8,
      metal: 0xFF58D0C8,
    ),
    _way(
      'citrus',
      'White crate, citrus',
      0xFFF0E4C8,
      trim: 0xFFF2D03C,
      accent: 0xFFF08C3C,
      metal: 0xFFA8D048,
    ),
    _way(
      'melon',
      'Pink crate, melons',
      0xFFF0A0B8,
      trim: 0xFF58C088,
      accent: 0xFFF2E08C,
      metal: 0xFFE8644C,
    ),
    _way(
      'plum',
      'Black crate, plums',
      0xFF3C3844,
      trim: 0xFF7C4888,
      accent: 0xFFD45C4C,
      metal: 0xFFE8B83C,
    ),
  ],
  'hlMapBoard': [
    _way(
      'sunset',
      'Sunset sea',
      0xFF7C4888,
      trim: 0xFFF08C5C,
      accent: 0xFF5C3C78,
    ),
    _way(
      'night',
      'Night chart',
      0xFF3C3844,
      trim: 0xFF34406C,
      accent: 0xFFF2D06C,
    ),
    _way(
      'parchment',
      'Parchment',
      0xFF8C5C44,
      trim: 0xFFF0DCB0,
      accent: 0xFFC8844C,
    ),
    _way(
      'candy',
      'Candy isles',
      0xFFE8E4DC,
      trim: 0xFF70D8D0,
      accent: 0xFFF078A8,
    ),
  ],
  'hlRunner': [
    _way('royal', 'Royal blue', 0xFF4860B0, trim: 0xFFE8C058),
    _way('jade', 'Jade and cream', 0xFF48A080, trim: 0xFFF0E4C8),
    _way('violet', 'Violet and aqua', 0xFF8058B0, trim: 0xFF70D8D0),
    _way('black', 'Black and red', 0xFF3C3844, trim: 0xFFD45C4C),
  ],
  'hlThrone': [
    _way('silver', 'Silver and blue', 0xFFC8CCD8, trim: 0xFF4860B0),
    _way('ebony', 'Ebony and violet', 0xFF4C4450, trim: 0xFF9C64D0),
    _way('jade', 'Jade and gold', 0xFF58B090, trim: 0xFFF2B43C),
    _way('rose', 'Rose and cream', 0xFFE888A8, trim: 0xFFF6ECD8),
  ],
  'hlFlowerGate': [
    _way('black', 'Black stone', 0xFF4C4450),
    _way('sand', 'Sandstone', 0xFFE0B880),
    _way('jade', 'Jade', 0xFF58B090),
    _way('rose', 'Rose marble', 0xFFE0A0A8),
  ],
  'hlUrn': [
    _way(
      'ruby',
      'Ruby and black',
      0xFFB84050,
      trim: 0xFF4C4450,
      metal: 0xFFF2D06C,
    ),
    _way(
      'jade',
      'Jade and silver',
      0xFF58B090,
      trim: 0xFFD8D0C0,
      metal: 0xFFD0D4DC,
    ),
    _way(
      'violet',
      'Violet and copper',
      0xFF8058B0,
      trim: 0xFFB4ACA8,
      metal: 0xFFE08C58,
    ),
    _way(
      'white',
      'White and blue',
      0xFFF0ECE4,
      trim: 0xFF7C748C,
      metal: 0xFF4C78D0,
    ),
  ],
};
