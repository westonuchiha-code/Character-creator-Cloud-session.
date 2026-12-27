/// Graveyard pieces ([graveObjects]), from the owner's JRPG pictures
/// (2026-12-26): cracked paving slabs with grass between, an open grave
/// with its lid pushed aside, a tall leaning stone and a clump of
/// flowers that glow; with their colour slots and colourways
/// ([graveSlots], [graveColourways]).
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

const _stone = 'nt_rock';

typedef _Tones = ({int light, int mid, int dark});

// (Slabs and stones: cool, against the green.)
const _Tones _ash = (light: 0xFFC8C4D8, mid: 0xFF9C98B0, dark: 0xFF646080);
// (Dug earth.)
const _Tones _earth = (light: 0xFFA8806C, mid: 0xFF7C5850, dark: 0xFF4C3440);
// (Grass between the slabs, stems.)
const _Tones _moss = (light: 0xFF98C868, mid: 0xFF5C9854, dark: 0xFF34644C);
const _dark = 0xFF1C1828;
const _petal = 0xFFFFB4EC, _petalDeep = 0xFFD878E8, _heart = 0xFFF4FFFF;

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

/// Cracked paving, 2 x 2 m: seven uneven slabs, each lying a little
/// higher or lower than the next, tufts of grass in the gaps.
void _slabs(ShapeKit k) => _build(k, (n) {
  const s = _ash;
  for (final (i, (x, z, rx, rz, y, t)) in const [
    (-0.55, -0.6, 0.38, 0.3, 0.07, 0.2),
    (0.3, -0.62, 0.42, 0.28, 0.05, 0.5),
    (-0.62, 0.05, 0.28, 0.28, 0.05, 0.9),
    (0.06, 0.02, 0.32, 0.27, 0.09, 0.1),
    (0.68, 0.0, 0.24, 0.3, 0.06, 0.7),
    (-0.36, 0.64, 0.42, 0.26, 0.08, 0.4),
    (0.5, 0.62, 0.36, 0.28, 0.05, 0.0),
  ].indexed) {
    final c = i % 3 == 0 ? s.light : s.mid;
    n.skin(
      [
        _r(0, rx, s.dark, _stone, rz: rz, cx: x, cz: z, turn: t),
        _r(y, rx * 0.95, c, _stone, rz: rz * 0.95, cx: x, cz: z, turn: t),
      ],
      5 + i % 2,
      apex: y,
      seed: i + 3,
    );
  }
  for (final (x, z) in const [
    (-0.13, -0.32),
    (-0.3, 0.32),
    (0.4, 0.3),
    (0.87, -0.46),
    (-0.9, 0.42),
  ]) {
    _tuft(n, x, z, 0.2);
  }
});

/// A tuft of five blades, [h] tall, at [x], [z].
void _tuft(NtKit n, double x, double z, double h) {
  for (var i = 0; i < 5; i++) {
    final a = i * 2 * math.pi / 5 + x * 7;
    final o = Vector3(math.cos(a), 0, math.sin(a));
    final side = Vector3(-o.z, 0, o.x);
    final foot = Vector3(x, 0, z) + o * 0.015;
    n.strip(
      [
        foot,
        foot + o * 0.03 + Vector3(0, h * 0.6, 0),
        foot + o * 0.08 + Vector3(0, h, 0),
      ],
      const [0.016, 0.012, 0.002],
      side,
      i.isEven ? _moss.mid : _moss.light,
    );
  }
}

/// An open grave, 1.5 x 2.5 m: a kerb of four stones round the dark, a
/// heap of dug earth down its right side, the cracked lid pushed off to
/// the left.
void _openGrave(ShapeKit k) => _build(k, (n) {
  const s = _ash, e = _earth;
  // (The dark, and the kerb round it.)
  _quad(
    n,
    Vector3(-0.34, 0.02, 0.86),
    Vector3(0.34, 0.02, 0.86),
    Vector3(0.34, 0.02, -0.86),
    Vector3(-0.34, 0.02, -0.86),
    _dark,
    null,
  );
  for (final x in const [-0.48, 0.34]) {
    for (var i = 0; i < 4; i++) {
      final z0 = -0.86 + 0.43 * i;
      _box(
        n,
        x,
        0,
        z0 + 0.006,
        x + 0.14,
        i == 2 ? 0.12 : 0.16,
        z0 + 0.424,
        s.dark,
        i.isEven ? s.mid : s.light,
        _stone,
      );
    }
  }
  _box(n, -0.48, 0, 0.87, 0.48, 0.16, 1.02, s.dark, s.mid, _stone);
  _box(n, -0.48, 0, -1.02, 0.48, 0.2, -0.87, s.dark, s.light, _stone);
  // (The earth: a long heap, clear of the kerb.)
  n.skin(
    [
      _r(0, 0.34, e.dark, null, rz: 0.95, cx: 0.88, cz: -0.05, rough: 0.12),
      _r(0.16, 0.26, e.mid, null, rz: 0.74, cx: 0.88, cz: -0.05, rough: 0.14),
      _r(0.3, 0.14, e.light, null, rz: 0.42, cx: 0.88, cz: -0.05, rough: 0.1),
    ],
    8,
    apex: 0.36,
    seed: 5,
  );
  // (The lid, in two pieces, lying on the ground.)
  _box(n, -1.16, 0, -0.86, -0.56, 0.11, 0.06, s.dark, s.light, _stone);
  _box(n, -1.22, 0, 0.16, -0.64, 0.08, 0.8, s.dark, s.mid, _stone);
  _tuft(n, -0.9, 0.98, 0.24);
  _tuft(n, 0.62, 1.06, 0.2);
});

/// A tall stone, 1.7 m, leaning a little to its right and back: a slab
/// narrowing to a rounded head, moss at its foot, a sunk panel's worth
/// of paler stone down its front (blank).
void _tallStone(ShapeKit k) => _build(k, (n) {
  const s = _ash;
  n.skin(
    [
      _r(0, 0.42, _moss.dark, _stone, rz: 0.2, square: 1),
      _r(0.12, 0.4, _moss.mid, _stone, rz: 0.18, square: 1),
      _r(0.14, 0.33, s.dark, _stone, rz: 0.12, square: 1),
      _r(0.6, 0.32, s.mid, _stone, rz: 0.115, cx: 0.04, cz: -0.02, square: 1),
      _r(1.15, 0.31, s.mid, _stone, rz: 0.11, cx: 0.09, cz: -0.05, square: 1),
      _r(1.45, 0.27, s.light, _stone, rz: 0.1, cx: 0.12, cz: -0.065, square: 1),
      _r(
        1.62,
        0.16,
        s.light,
        _stone,
        rz: 0.08,
        cx: 0.135,
        cz: -0.075,
        square: 1,
      ),
    ],
    8,
    apex: 1.68,
  );
  _tuft(n, -0.45, 0.14, 0.26);
});

/// A clump of flowers that glow, 0.7 m: seven stems from one tuft, each
/// with an open five-petalled flower.
void _glowFlowers(ShapeKit k) {
  final heads = <Vector3>[];
  _build(k, (n) {
    for (var i = 0; i < 7; i++) {
      final a = i * 2 * math.pi / 6, r = i == 6 ? 0.0 : 0.26;
      final h = i == 6 ? 0.62 : 0.34 + 0.07 * (i % 3);
      final o = Vector3(math.cos(a) * r, 0, math.sin(a) * r);
      final top = o + Vector3(0, h, 0);
      heads.add(top);
      n.strip(
        [o * 0.2, o * 0.6 + Vector3(0, h * 0.6, 0), top],
        const [0.014, 0.011, 0.007],
        Vector3(-math.sin(a), 0, math.cos(a)),
        _moss.mid,
      );
    }
    _tuft(n, 0.16, 0.3, 0.2);
    _tuft(n, -0.28, -0.12, 0.22);
    _tuft(n, 0.3, -0.18, 0.18);
  });
  _buildAs(k, 'glow', (n) {
    for (final (i, c) in heads.indexed) {
      final r = i == 6 ? 0.15 : 0.125;
      final heart = c + Vector3(0, 0.012, 0);
      Vector3 at(double a, double out, double up) =>
          c + Vector3(math.cos(a) * out, up, math.sin(a) * out);
      for (var j = 0; j < 5; j++) {
        final a0 = (j * 2 + i * 0.3) * math.pi / 5, a1 = a0 + 2 * math.pi / 5;
        final am = (a0 + a1) / 2;
        final p = at(a0, r * 0.4, 0.03), q = at(a1, r * 0.4, 0.03);
        final tip = at(am, r, 0.07);
        // (From above, then from below.)
        n.tri(heart, q, p, _heart);
        n.tri(p, q, tip, _petal);
        n.tri(heart, p, q, _petalDeep);
        n.tri(p, tip, q, _petalDeep);
      }
    }
  }, lit: true);
}

final graveObjects = <RoomObjectType>[
  RoomObjectType('gvSlabs', 'Cracked slabs', 'Graveyard', 4, 4, 0.2, _slabs),
  RoomObjectType(
    'gvOpenGrave',
    'Open grave',
    'Graveyard',
    5,
    5,
    0.36,
    _openGrave,
  ),
  RoomObjectType(
    'gvTallStone',
    'Leaning stone',
    'Graveyard',
    2,
    1,
    1.68,
    _tallStone,
  ),
  RoomObjectType(
    'gvGlowFlowers',
    'Glowing flowers',
    'Graveyard',
    2,
    2,
    0.7,
    _glowFlowers,
    tags: const RoomTags(
      light: LightTag(0, 0.6, 0, colour: 0xFFF0B0FF, range: 4),
    ),
  ),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the stone (or the flowers' leaves), `trim`
/// the grass or moss, `accent` the dug earth. The flowers keep their
/// glow.
final graveSlots = <String, List<ColourSlot>>{
  for (final id in const ['gvSlabs', 'gvTallStone'])
    id: [ColourSlot('body', _all(_ash)), ColourSlot('trim', _all(_moss))],
  'gvOpenGrave': [
    ColourSlot('body', _all(_ash)),
    ColourSlot('trim', _all(_moss)),
    ColourSlot('accent', _all(_earth)),
  ],
  'gvGlowFlowers': [ColourSlot('body', _all(_moss))],
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent},
);

final _stoneWays = [
  _way('sand', 'Sandstone, teal moss', 0xFFD8B880, trim: 0xFF4CA898),
  _way('rose', 'Rose granite, lime grass', 0xFFC88C98, trim: 0xFFA8C848),
  _way('jade', 'Jade, gold grass', 0xFF6CAC98, trim: 0xFFE0B84C),
  _way('night', 'Black stone, blue moss', 0xFF484458, trim: 0xFF5C6CA0),
];

/// Their colourways.
final graveColourways = <String, List<RoomColourway>>{
  'gvSlabs': _stoneWays,
  'gvTallStone': _stoneWays,
  'gvOpenGrave': [
    _way(
      'sand',
      'Sandstone, red earth',
      0xFFD8B880,
      trim: 0xFF4CA898,
      accent: 0xFFB8583C,
    ),
    _way(
      'rose',
      'Rose granite, grey earth',
      0xFFC88C98,
      trim: 0xFFA8C848,
      accent: 0xFF7C7888,
    ),
    _way(
      'jade',
      'Jade, dark earth',
      0xFF6CAC98,
      trim: 0xFFE0B84C,
      accent: 0xFF5C4048,
    ),
    _way(
      'night',
      'Black stone, clay',
      0xFF484458,
      trim: 0xFF5C6CA0,
      accent: 0xFFC88458,
    ),
  ],
  'gvGlowFlowers': [
    _way('teal', 'Teal leaves', 0xFF3CA8A0),
    _way('gold', 'Gold leaves', 0xFFD8A83C),
    _way('plum', 'Plum leaves', 0xFF885098),
    _way('rust', 'Rust leaves', 0xFFC0603C),
  ],
};
