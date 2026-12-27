/// Shore and field pieces ([shoreObjects]), from the owner's JRPG
/// pictures (2026-12-26): a windmill, a sailing boat,
/// a mooring post with its rope and a net rack with floats; with their
/// colour slots and colourways ([shoreSlots], [shoreColourways]).
///
/// Built from faceted skins and flat faces (nature_shapes.dart) in three
/// flat tones with the owner's photo grain. Each stands on y = 0, its
/// footprint centred on the origin, its front to +z; nothing runs
/// through anything else.
library;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _wood = 'np_boards', _stone = 'nt_rock';

typedef _Tones = ({int light, int mid, int dark});

// (A tower's stone.)
const _Tones _ash = (light: 0xFFE8DCC8, mid: 0xFFC4B4A4, dark: 0xFF8C7C8C);
// (Timber: a cap's frame, spars, a hull, planks.)
const _Tones _oak = (light: 0xFFD8A070, mid: 0xFFB07848, dark: 0xFF744840);
// (A cap's shingles, a hull's band.)
const _Tones _red = (light: 0xFFF08C70, mid: 0xFFD45C4C, dark: 0xFF8C3444);
// (Sailcloth.)
const _Tones _cloth = (light: 0xFFFFF4DC, mid: 0xFFF0DCB0, dark: 0xFFC8A884);
// (A hull's paint, a float.)
const _Tones _sea = (light: 0xFF8CD0E8, mid: 0xFF4C9CD0, dark: 0xFF34609C);
// (Rope.)
const _Tones _rope = (light: 0xFFE8D08C, mid: 0xFFC8A45C, dark: 0xFF8C6C44);
const _dark = 0xFF2A2434;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

/// What [make] builds, added to [k] as parts of [group].
void _buildAs(ShapeKit k, String group, void Function(NtKit n) make) {
  final own = ShapeKit();
  _build(own, make);
  for (final p in own.parts) {
    k.parts.add(
      ShapePart(
        group,
        p.mesh,
        p.colour,
        p.transform,
        tex: p.tex,
        altTex: p.altTex,
        map: p.map,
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

/// A windmill, 6.3 m: a stone tower narrowing to a shingled cap, a
/// porch at its foot, and on its front four sails on a hub, each a spar
/// with a cloth panel down one side. The shaft, hub and sails are one
/// moving part (`sails`), turning about the shaft.
void _windmill(ShapeKit k) {
  const s = _ash, w = _oak, c = _red;
  const hy = 4.1, hz = 1.3;
  _build(k, (n) {
    n.skin(
      [
        _r(0, 1.3, s.dark, _stone),
        _r(0.5, 1.26, s.dark, _stone),
        _r(1.6, 1.16, s.mid, _stone),
        _r(2.8, 1.06, s.mid, _stone),
        _r(3.9, 0.96, s.light, _stone),
        _r(4.0, 1.04, w.dark, _wood),
        _r(4.2, 1.04, w.mid, _wood),
        _r(4.26, 1.16, c.dark, null),
        _r(4.8, 0.8, c.mid, null),
        _r(5.2, 0.4, c.light, null),
      ],
      8,
      apex: 5.5,
    );
    // (The porch, clear of the tower's foot.)
    _box(n, -0.42, 0, 1.33, 0.42, 1.1, 1.48, w.mid, w.light, _wood);
    _box(n, -0.3, 0, 1.485, 0.3, 0.95, 1.5, _dark, _dark, null);
  });
  // (The shaft, hub and sails turn together about the shaft.)
  k.movable(
    'sails',
    Movable(Vector3(0, hy, hz + 0.05), axis: Vector3(0, 0, 1), rpm: 8),
  );
  _buildAs(k, 'sails', (n) {
    _box(
      n,
      -0.07,
      hy - 0.07,
      1.08,
      0.07,
      hy + 0.07,
      hz,
      w.dark,
      w.mid,
      _wood,
      under: true,
    );
    _box(
      n,
      -0.16,
      hy - 0.16,
      hz,
      0.16,
      hy + 0.16,
      hz + 0.12,
      w.mid,
      w.light,
      _wood,
      under: true,
    );
    // (Four sails: a spar out from the hub in lengths, and its cloth to
    // one side, a little further forward.)
    const len = 2.2, z0 = hz + 0.02, z1 = hz + 0.08;
    for (var i = 0; i < 4; i++) {
      final a = 0.16 + (len - 0.16) * i / 4,
          b = 0.16 + (len - 0.16) * (i + 1) / 4;
      // Up, down, right, left.
      _box(
        n,
        -0.04,
        hy + a,
        z0,
        0.04,
        hy + b,
        z1,
        w.dark,
        w.dark,
        _wood,
        under: true,
      );
      _box(
        n,
        -0.04,
        hy - b,
        z0,
        0.04,
        hy - a,
        z1,
        w.dark,
        w.dark,
        _wood,
        under: true,
      );
      _box(
        n,
        a,
        hy - 0.04,
        z0,
        b,
        hy + 0.04,
        z1,
        w.dark,
        w.mid,
        _wood,
        under: true,
      );
      _box(
        n,
        -b,
        hy - 0.04,
        z0,
        -a,
        hy + 0.04,
        z1,
        w.dark,
        w.mid,
        _wood,
        under: true,
      );
    }
    final cl = _cloth;
    for (var i = 0; i < 3; i++) {
      final a = 0.5 + (len - 0.56) * i / 3,
          b = 0.5 + (len - 0.56) * (i + 1) / 3;
      final t = i.isEven ? cl.mid : cl.light;
      const p0 = z0 + 0.02, p1 = z1 - 0.02;
      _box(
        n,
        0.05,
        hy + a,
        p0,
        0.72,
        hy + b - 0.03,
        p1,
        t,
        cl.dark,
        null,
        under: true,
      );
      _box(
        n,
        -0.72,
        hy - b + 0.03,
        p0,
        -0.05,
        hy - a,
        p1,
        t,
        cl.dark,
        null,
        under: true,
      );
      _box(
        n,
        a,
        hy - 0.72,
        p0,
        b - 0.03,
        hy - 0.05,
        p1,
        t,
        cl.light,
        null,
        under: true,
      );
      _box(
        n,
        -b + 0.03,
        hy + 0.05,
        p0,
        -a,
        hy + 0.72,
        p1,
        t,
        cl.light,
        null,
        under: true,
      );
    }
  });
}

/// A sailing boat, 3.6 m tall and 4.4 m long: a painted hull with a
/// band along its rail, an open deck, a mast with a tall sail and a
/// small one before it, a tiller aft. Its bow to +z.
void _boat(ShapeKit k) => _build(k, (n) {
  const h = _sea, b = _red, w = _oak, cl = _cloth;
  n.skin(
    [
      _r(0.02, 0.1, h.dark, null, rz: 1.3),
      _r(0.2, 0.5, h.dark, null, rz: 1.8),
      _r(0.45, 0.74, h.mid, null, rz: 2.08),
      _r(0.62, 0.84, h.light, null, rz: 2.18),
      _r(0.64, 0.86, b.mid, null, rz: 2.2),
      _r(0.76, 0.86, b.light, null, rz: 2.2),
      _r(0.76, 0.76, w.dark, _wood, rz: 2.08),
      _r(0.5, 0.7, w.mid, _wood, rz: 2.0),
    ],
    10,
    apex: 0.5,
    m: 1.2,
  );
  // (A thwart amidships and the mast through it.)
  _box(
    n,
    -0.6,
    0.56,
    -0.72,
    0.6,
    0.62,
    -0.26,
    w.mid,
    w.light,
    _wood,
    under: true,
  );
  n.skin(
    [
      _r(0.5, 0.06, w.dark, _wood, cz: 0.3),
      _r(1.8, 0.05, w.mid, _wood, cz: 0.3),
      _r(3.5, 0.035, w.light, _wood, cz: 0.3),
    ],
    6,
    apex: 3.6,
  );
  // (The boom, aft from the mast, in lengths.)
  for (var i = 0; i < 3; i++) {
    final z1 = 0.22 - 0.55 * i, z0 = z1 - 0.55;
    _box(n, -0.03, 0.98, z0, 0.03, 1.04, z1, w.dark, w.mid, _wood, under: true);
  }
  // (The mainsail, mast to boom's end; the small sail to the bow.)
  final side = Vector3(0, 0, 1);
  n.strip(
    [
      for (var i = 0; i <= 4; i++)
        Vector3(0.012, 1.08 + 0.58 * i, 0.22 - (0.78 - 0.185 * i)),
    ],
    [for (var i = 0; i <= 4; i++) 0.78 - 0.185 * i],
    side,
    cl.light,
    m: 0.58,
  );
  n.strip(
    [
      for (var i = 0; i <= 3; i++)
        Vector3(0.012, 0.95 + 0.7 * i, 0.4 + (0.62 - 0.19 * i)),
    ],
    [for (var i = 0; i <= 3; i++) 0.62 - 0.19 * i],
    side,
    cl.mid,
    m: 0.7,
  );
  // (The tiller.)
  _box(
    n,
    -0.03,
    0.78,
    -2.0,
    0.03,
    0.84,
    -1.4,
    w.dark,
    w.mid,
    _wood,
    under: true,
  );
});

/// A mooring post, 1 m: a stout timber with an iron cap and three
/// turns of rope round its middle.
void _mooring(ShapeKit k) => _build(k, (n) {
  const w = _oak, r = _rope;
  n.skin(
    [
      _r(0, 0.13, w.dark, _wood),
      _r(0.4, 0.12, w.mid, _wood),
      _r(0.42, 0.155, r.dark, null),
      _r(0.48, 0.165, r.mid, null),
      _r(0.54, 0.155, r.dark, null),
      _r(0.6, 0.165, r.light, null),
      _r(0.66, 0.155, r.mid, null),
      _r(0.68, 0.12, w.mid, _wood),
      _r(0.9, 0.12, w.light, _wood),
      _r(0.92, 0.14, _dark, null),
      _r(0.98, 0.14, _dark, null),
    ],
    8,
    apex: 1.02,
  );
});

/// A net rack, 1.5 m: two posts and a rail with a net hung to dry over
/// it, round floats along its foot.
void _netRack(ShapeKit k) => _build(k, (n) {
  const w = _oak, r = _rope, f = _red;
  for (final x in const [-0.86, 0.86]) {
    n.skin(
      [_r(0, 0.06, w.dark, _wood, cx: x), _r(1.44, 0.05, w.mid, _wood, cx: x)],
      6,
      apex: 1.5,
    );
  }
  _run(n, -0.8, 1.3, -0.03, 0.8, 1.36, 0.03, w, _wood, under: true);
  // (The net: a face each side of the rail, hanging clear of it, in
  // small squares of two tones, its foot hanging in scallops.)
  for (var i = 0; i < 8; i++) {
    final x0 = -0.76 + 0.19 * i, x1 = x0 + 0.19;
    for (var j = 0; j < 6; j++) {
      final y1 = 1.28 - 0.17 * j;
      final y0 = j == 5 ? y1 - (i.isEven ? 0.2 : 0.11) : y1 - 0.17;
      final t = (i + j).isEven ? r.mid : r.dark;
      final za = 0.045 + 0.004 * j, zb = 0.045 + 0.004 * (j + 1);
      _quad(
        n,
        Vector3(x0, y0, zb),
        Vector3(x1, y0, zb),
        Vector3(x1, y1, za),
        Vector3(x0, y1, za),
        t,
        null,
      );
      _quad(
        n,
        Vector3(x1, y0, -zb),
        Vector3(x0, y0, -zb),
        Vector3(x0, y1, -za),
        Vector3(x1, y1, -za),
        t,
        null,
      );
    }
  }
  // (The floats.)
  for (var i = 0; i < 4; i++) {
    final x = -0.57 + 0.38 * i;
    n.skin(
      [
        _r(0.0, 0.04, f.dark, null, cx: x, cz: 0.17),
        _r(0.06, 0.1, f.mid, null, cx: x, cz: 0.17),
        _r(0.13, 0.1, f.light, null, cx: x, cz: 0.17),
      ],
      6,
      apex: 0.19,
    );
  }
});

final shoreObjects = <RoomObjectType>[
  RoomObjectType(
    'shWindmill',
    'Windmill',
    'Shore',
    10,
    6,
    6.3,
    _windmill,
    tags: const RoomTags(ride: RideTag('show', sweep: 2.3)),
  ),
  RoomObjectType('shBoat', 'Sailing boat', 'Shore', 4, 9, 3.6, _boat),
  RoomObjectType('shMooring', 'Mooring post', 'Shore', 1, 1, 1.02, _mooring),
  RoomObjectType('shNetRack', 'Net rack', 'Shore', 4, 1, 1.5, _netRack),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the stone, a hull's paint or the timber;
/// `trim` a cap, a hull's band or the floats; `accent` the cloth, rope
/// or net; `metal` the timber where the body is something else.
final shoreSlots = <String, List<ColourSlot>>{
  'shWindmill': [
    ColourSlot('body', _all(_ash)),
    ColourSlot('trim', _all(_red)),
    ColourSlot('accent', _all(_cloth)),
    ColourSlot('metal', _all(_oak)),
  ],
  'shBoat': [
    ColourSlot('body', _all(_sea)),
    ColourSlot('trim', _all(_red)),
    ColourSlot('accent', _all(_cloth)),
    ColourSlot('metal', _all(_oak)),
  ],
  'shMooring': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('accent', _all(_rope)),
  ],
  'shNetRack': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', _all(_red)),
    ColourSlot('accent', _all(_rope)),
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
final shoreColourways = <String, List<RoomColourway>>{
  'shWindmill': [
    _way(
      'mint',
      'Mint tower, coral sails',
      0xFFA8E0C8,
      trim: 0xFF4C78D0,
      accent: 0xFFF08C78,
      metal: 0xFF8C5C44,
    ),
    _way(
      'plum',
      'Plum tower, gold sails',
      0xFF7C5C98,
      trim: 0xFF3C3844,
      accent: 0xFFF2C44C,
      metal: 0xFF5C4038,
    ),
    _way(
      'white',
      'White tower, sky sails',
      0xFFF4F0E8,
      trim: 0xFF48A0B8,
      accent: 0xFF8CD0E8,
      metal: 0xFFB07848,
    ),
    _way(
      'brick',
      'Brick tower, green cap',
      0xFFC8684C,
      trim: 0xFF4C8858,
      accent: 0xFFF4ECD8,
      metal: 0xFF744840,
    ),
  ],
  'shBoat': [
    _way(
      'sun',
      'Yellow hull, teal sails',
      0xFFF2C44C,
      trim: 0xFF3C3844,
      accent: 0xFF58C8C0,
      metal: 0xFF8C5C44,
    ),
    _way(
      'rose',
      'Pink hull, white sails',
      0xFFF08CA8,
      trim: 0xFF7C4888,
      accent: 0xFFFFF8EC,
      metal: 0xFFB07848,
    ),
    _way(
      'pine',
      'Green hull, rust sails',
      0xFF4C8858,
      trim: 0xFFF0E4C8,
      accent: 0xFFD4683C,
      metal: 0xFF744840,
    ),
    _way(
      'night',
      'Black hull, violet sails',
      0xFF3C3844,
      trim: 0xFFE8B83C,
      accent: 0xFF9C78D8,
      metal: 0xFF5C4038,
    ),
  ],
  'shMooring': [
    _way('grey', 'Weathered, blue rope', 0xFFA8A4A0, accent: 0xFF4C78D0),
    _way('tar', 'Tarred, orange rope', 0xFF4C4450, accent: 0xFFF08C3C),
    _way('white', 'Whitewashed, red rope', 0xFFF0E8DC, accent: 0xFFD45C4C),
    _way('teal', 'Teal, yellow rope', 0xFF48A0A0, accent: 0xFFF2D03C),
  ],
  'shNetRack': [
    _way(
      'grey',
      'Blue net, yellow floats',
      0xFFA8A4A0,
      trim: 0xFFF2D03C,
      accent: 0xFF4C78D0,
    ),
    _way(
      'tar',
      'Orange net, white floats',
      0xFF4C4450,
      trim: 0xFFF4ECD8,
      accent: 0xFFF08C3C,
    ),
    _way(
      'white',
      'Green net, pink floats',
      0xFFF0E8DC,
      trim: 0xFFF078A8,
      accent: 0xFF58B078,
    ),
    _way(
      'teal',
      'Violet net, lime floats',
      0xFF48A0A0,
      trim: 0xFFA8D048,
      accent: 0xFF8C64C8,
    ),
  ],
};
