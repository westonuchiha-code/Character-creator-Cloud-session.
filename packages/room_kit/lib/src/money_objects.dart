/// Money as small decor: a few plain models ([moneyObjects]) with their
/// colour slots and colourways ([moneySlots], [moneyColourways]:
/// colourways.dart reads them). A banknote lying flat, a fanned spread,
/// a loose messy stack, a banded bundle, a brick of bundles, a messy pile
/// of bundles, a coin stack and a tall mixed coin tower.
///
/// Our own invented notes and coins (money_art.dart), never real
/// currency. Each model's only options: its colourway (the notes' colour
/// and the band's; gold, silver or copper coins) and its second design
/// (the swap: the crest note instead of the portrait one, the profile
/// coin instead of the star-flower).
///
/// True sizes: a note is 155 × 70 mm; a bundle is 100 notes (11 mm)
/// with a paper band 30 mm wide; coins 19-27 mm across. Layers that lie
/// over each other stand at least 2 mm apart or are tilted against each
/// other (no depth buffer: docs/MODEL_RULES.md); things resting on
/// things leave their hidden bottoms out.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agLathe, agOnTop, agTop;
import 'catalogue.dart';
import 'colourways.dart';

/// A note's size and a sheet's drawn thickness.
const _noteL = 0.155, _noteW = 0.07, _sheetT = 0.0004;

/// A bundle of 100 notes, and its band.
const _bundleH = 0.011, _bandW = 0.03, _bandT = 0.002;

/// The notes' and bands' own colours: mint notes, a tangerine band.
const _note = 0xFF9ED6A0, _band = 0xFFF09A3A;

/// Gold, silver and copper coins.
const _gold = 0xFFE0B848, _silver = 0xFFC8CED8, _copper = 0xFFD07A48;

/// A piece: its triangles, colour, picture and the swapped look's.
class _Pc {
  _Pc(this.geo, this.colour, this.tex, {this.alt});
  final AgGeo geo;
  final int colour;
  final String tex;
  final String? alt;

  _Pc moved(Matrix4 m) => _Pc(geo.moved(m), colour, tex, alt: alt);
}

void _add(ShapeKit k, List<_Pc> ps, [Matrix4? m]) {
  for (final p in ps) {
    k.mesh(
      p.geo.build(m ?? Matrix4.identity()),
      p.colour,
      tex: p.tex,
      alt: p.alt,
      map: const TexMap.mesh(),
    );
  }
}

List<_Pc> _moved(List<_Pc> ps, Matrix4 m) => [for (final p in ps) p.moved(m)];

/// Placed at ([x], [y], [z]), turned [yaw] about the upright.
Matrix4 _at(double x, double y, double z, double yaw) =>
    Matrix4.translation(Vector3(x, y, z)) * Matrix4.rotationY(yaw);

Vector3 _p(double x, double y, double z) => Vector3(x, y, z);

// --------------------------------------------------------------- sheets

/// One note, bent along its length by [prof] ((x, height of its bottom)
/// points, left to right): its face up, its back down (the same
/// picture), its thin edges. Width along z; the picture's top edge at
/// the back (-z).
AgGeo _sheet(List<AgP> prof) {
  final g = AgGeo();
  const hw = _noteW / 2, t = _sheetT;
  final x0 = prof.first.$1, l = prof.last.$1 - x0;
  AgP uv(double x, double z) => ((x - x0) / l, (z + hw) / _noteW);
  const edge = (0.5, 0.06);
  for (var i = 0; i + 1 < prof.length; i++) {
    final (ax, ay) = prof[i];
    final (bx, by) = prof[i + 1];
    final up = Vector3(-(by - ay), bx - ax, 0);
    g.quad(
      _p(ax, ay + t, -hw),
      _p(bx, by + t, -hw),
      _p(bx, by + t, hw),
      _p(ax, ay + t, hw),
      uv(ax, -hw),
      uv(bx, -hw),
      uv(bx, hw),
      uv(ax, hw),
      up,
    );
    g.quad(
      _p(ax, ay, -hw),
      _p(bx, by, -hw),
      _p(bx, by, hw),
      _p(ax, ay, hw),
      uv(ax, -hw),
      uv(bx, -hw),
      uv(bx, hw),
      uv(ax, hw),
      -up,
    );
    for (final (z, d) in [(hw, 1.0), (-hw, -1.0)]) {
      g.quad(
        _p(ax, ay, z),
        _p(bx, by, z),
        _p(bx, by + t, z),
        _p(ax, ay + t, z),
        edge,
        edge,
        edge,
        edge,
        Vector3(0, 0, d),
      );
    }
  }
  for (final ((x, y), d) in [(prof.first, -1.0), (prof.last, 1.0)]) {
    g.quad(
      _p(x, y, -hw),
      _p(x, y, hw),
      _p(x, y + t, hw),
      _p(x, y + t, -hw),
      edge,
      edge,
      edge,
      edge,
      Vector3(d, 0, 0),
    );
  }
  return g;
}

_Pc _notePc(AgGeo g, int colour) => _Pc(g, colour, 'mn_noteA', alt: 'mn_noteB');

// --------------------------------------------------------------- blocks

/// A block of notes [h] tall standing on y = 0: its top shows the note
/// once (the picture's top at the back), its sides the paper edges
/// (tiled); its bottom left out (it rests on something).
List<_Pc> _block(double h, int colour, {double l = _noteL, double w = _noteW}) {
  final top = AgGeo(), sides = AgGeo();
  final hx = l / 2, hz = w / 2;
  AgP uv(double x, double z) => ((x + hx) / l, (z + hz) / w);
  top.quad(
    _p(-hx, h, -hz),
    _p(hx, h, -hz),
    _p(hx, h, hz),
    _p(-hx, h, hz),
    uv(-hx, -hz),
    uv(hx, -hz),
    uv(hx, hz),
    uv(-hx, hz),
    Vector3(0, 1, 0),
  );
  // (The edges: 16 texels a 12 mm repeat.)
  const rep = 0.012;
  final corners = [(-hx, hz), (hx, hz), (hx, -hz), (-hx, -hz)];
  var s = 0.0;
  for (var i = 0; i < 4; i++) {
    final (ax, az) = corners[i];
    final (bx, bz) = corners[(i + 1) % 4];
    final len = (bx - ax).abs() + (bz - az).abs();
    // (Each side faces out, away from the block.)
    final out = Vector3(-(bz - az), 0, bx - ax);
    final u0 = s / rep, u1 = (s + len) / rep;
    sides.quad(
      _p(ax, 0, az),
      _p(bx, 0, bz),
      _p(bx, h, bz),
      _p(ax, h, az),
      (u0, h / rep),
      (u1, h / rep),
      (u1, 0),
      (u0, 0),
      out,
    );
    s += len;
  }
  return [_notePc(top, colour), _Pc(sides, colour, 'mn_edge')];
}

/// A paper band [_bandW] wide round a bundle ([w] across, [h] tall) at
/// [bx] along it: over its top and down both long sides, standing
/// [_bandT] proud; its inside (against the notes) and its bottom edges
/// left out.
_Pc _bandPc(double bx, double h, int colour, {double w = _noteW}) {
  final g = AgGeo();
  const t = _bandT;
  final x0 = bx - _bandW / 2, x1 = bx + _bandW / 2;
  final zo = w / 2 + t, zi = w / 2, yt = h + t;
  // (Along the band: up the front, over, down the back; the stamp in the
  // middle of the top. The picture is 40 mm a repeat along it.)
  final mid = h + t + zo;
  AgP uv(double x, double s) => ((x - x0) / _bandW, 0.5 - (s - mid) / 0.04);
  // Front, top, back.
  g.quad(
    _p(x0, 0, zo),
    _p(x1, 0, zo),
    _p(x1, yt, zo),
    _p(x0, yt, zo),
    uv(x0, 0),
    uv(x1, 0),
    uv(x1, yt),
    uv(x0, yt),
    Vector3(0, 0, 1),
  );
  g.quad(
    _p(x0, yt, zo),
    _p(x1, yt, zo),
    _p(x1, yt, -zo),
    _p(x0, yt, -zo),
    uv(x0, yt),
    uv(x1, yt),
    uv(x1, yt + 2 * zo),
    uv(x0, yt + 2 * zo),
    Vector3(0, 1, 0),
  );
  g.quad(
    _p(x0, yt, -zo),
    _p(x1, yt, -zo),
    _p(x1, 0, -zo),
    _p(x0, 0, -zo),
    uv(x0, yt + 2 * zo),
    uv(x1, yt + 2 * zo),
    uv(x1, 2 * yt + 2 * zo),
    uv(x0, 2 * yt + 2 * zo),
    Vector3(0, 0, -1),
  );
  // Its two cut ends: the top strip and the two side strips.
  const e = (0.5, 0.02);
  for (final (x, d) in [(x0, -1.0), (x1, 1.0)]) {
    final out = Vector3(d, 0, 0);
    g.quad(
      _p(x, h, -zo),
      _p(x, h, zo),
      _p(x, yt, zo),
      _p(x, yt, -zo),
      e,
      e,
      e,
      e,
      out,
    );
    for (final s in [1.0, -1.0]) {
      g.quad(
        _p(x, 0, zi * s),
        _p(x, 0, zo * s),
        _p(x, h, zo * s),
        _p(x, h, zi * s),
        e,
        e,
        e,
        e,
        out,
      );
    }
  }
  return _Pc(g, colour, 'mn_band');
}

/// A banded bundle standing on y = 0, its band at [bx] along it.
List<_Pc> _bundle({double bx = 0, int note = _note, int band = _band}) => [
  ..._block(_bundleH, note),
  _bandPc(bx, _bundleH, band),
];

/// A bundle and its band: their top.
const _bundleTop = _bundleH + _bandT;

// ---------------------------------------------------------------- coins

/// A coin [r] across and [t] thick lying face up on y = 0: bevelled
/// edges, a reeded side, its face (picture once over it); its bottom
/// left out. [spin] turns its face.
List<_Pc> _coin(double r, double t, int colour, {double spin = 0}) {
  const b = 0.00035;
  final side = agLathe(
    [(0.0, r - b), (b, r), (t - b, r), (t, r - b * 1.2)],
    seg: 14,
    rep: 0.02,
  );
  final face = agLathe([(t, r - b * 1.2), (t, 0)], seg: 14, fitR: r - b * 1.2);
  final m = agOnTop(0) * Matrix4.rotationZ(spin);
  return [
    _Pc(side.moved(m), colour, 'mn_reed'),
    _Pc(face.moved(m), colour, 'mn_coinA', alt: 'mn_coinB'),
  ];
}

// --------------------------------------------------------------- models

/// One note lying on its own, folded once and opened: the crease down,
/// both ends lifted a little.
void _bill(ShapeKit k) {
  const hl = _noteL / 2;
  _add(k, [
    _notePc(
      _sheet(const [
        (-hl, 0.0048),
        (-hl * 0.5, 0.0016),
        (0, 0),
        (hl * 0.5, 0.0013),
        (hl, 0.0036),
      ]),
      _note,
    ),
  ], _at(0, 0, 0, 0.3));
}

/// Five notes fanned round a point near their left ends, each 2.5 mm
/// over the last and drooping toward its free end (so no two lie flat
/// on each other).
void _fan(ShapeKit k) {
  const hl = _noteL / 2, pivot = -hl + 0.014;
  const step = 0.0025;
  final ps = <_Pc>[];
  for (var i = 0; i < 5; i++) {
    final h = i * step;
    final yaw = -0.62 + i * 0.31;
    final g = _sheet([(-hl, h), (-hl + _noteL * 0.45, h), (hl, h * 0.6)]);
    ps.add(
      _notePc(g, _note).moved(
        Matrix4.translation(Vector3(-0.03, 0, 0.02)) *
            Matrix4.rotationY(yaw) *
            Matrix4.translation(Vector3(-pivot, 0, 0)),
      ),
    );
  }
  _add(k, ps);
}

/// A loose stack: six bundles' worth of notes in slabs knocked out of
/// line (each turned and shifted its own way), and a note lying curled
/// on top, hanging over the edge.
void _loose(ShapeKit k) {
  const slab = 0.0045;
  const yaws = [0.05, -0.04, 0.09, 0.0, -0.075, 0.035];
  const shifts = [
    (0.0, 0.0),
    (0.006, -0.004),
    (-0.005, 0.005),
    (0.008, 0.003),
    (-0.003, -0.006),
    (0.004, 0.006),
  ];
  final ps = <_Pc>[];
  for (var i = 0; i < 6; i++) {
    final (dx, dz) = shifts[i];
    ps.addAll(_moved(_block(slab, _note), _at(dx, i * slab, dz, yaws[i])));
  }
  const hl = _noteL / 2;
  ps.add(
    _notePc(
      _sheet(const [
        (-hl, 0.0042),
        (-hl * 0.4, 0.0016),
        (0, 0),
        (hl * 0.45, 0.0016),
        (hl, 0.004),
      ]),
      _note,
    ).moved(_at(0.03, 6 * slab, 0.018, -0.55)),
  );
  _add(k, ps);
}

void _bundleModel(ShapeKit k) => _add(k, _bundle(), _at(0, 0, 0, 0.22));

/// A brick: ten bundles, two side by side, five high, each resting on
/// the bands below; the bands staggered side to side and layer to
/// layer, the bundles a few mm out of line.
void _brick(ShapeKit k) {
  const gap = 0.005;
  const z = _noteW / 2 + gap / 2;
  const jitter = [0.0, 0.003, -0.002, 0.004, -0.003, 0.001, 0.002, -0.004];
  final ps = <_Pc>[];
  for (var layer = 0; layer < 5; layer++) {
    for (final (side, dz) in [(0, -z), (1, z)]) {
      final bx = (layer + side).isEven ? -0.032 : 0.032;
      final dx = jitter[(layer * 2 + side) % jitter.length];
      ps.addAll(_moved(_bundle(bx: bx), _at(dx, layer * _bundleTop, dz, 0)));
    }
  }
  _add(k, ps, Matrix4.rotationY(0.35));
}

/// A messy pile: two bundles side by side, one across them on their
/// bands, one more on that one's band, one leaning on the end of the
/// first and one lying loose.
void _pile(ShapeKit k) {
  final ps = <_Pc>[];
  // A and B, side by side (their bands at their middles).
  ps.addAll(_moved(_bundle(), _at(0, 0, -0.045, 0.02)));
  ps.addAll(_moved(_bundle(), _at(0.008, 0, 0.042, -0.03)));
  // C across both, on their bands; its own band over the gap.
  ps.addAll(_moved(_bundle(bx: 0.004), _at(-0.008, _bundleTop, 0, 1.5)));
  // D on C's band, toward B's side (clear of E).
  ps.addAll(
    _moved(_bundle(bx: -0.03), _at(0.012, 2 * _bundleTop, 0.035, 0.08)),
  );
  // E, leaning: its left end on A's right end, its right end on the
  // floor.
  {
    // A's right end's top edge (A's frame): x = 77.5 mm, 11 mm up. E
    // lies [over] onto A, tilted so its bottom rests on that edge and
    // its right end's bottom edge on the floor.
    const over = 0.035;
    const run = _noteL - over;
    final tilt = math.asin(_bundleH / run);
    final m =
        _at(0, 0, -0.045, 0.02) *
        Matrix4.translation(Vector3(_noteL / 2 + run * math.cos(tilt), 0, 0)) *
        Matrix4.rotationZ(-tilt) *
        Matrix4.translation(Vector3(-_noteL / 2, 0, 0));
    ps.addAll(_moved(_bundle(bx: 0.02), m));
  }
  // F, loose on the floor in front.
  ps.addAll(_moved(_bundle(), _at(-0.06, 0, 0.16, -0.5)));
  _add(k, ps, _at(-0.03, 0, -0.03, 0));
}

/// Nine coins in a stack, each a little out of line, and two loose on
/// the floor beside it.
void _coins(ShapeKit k) {
  const r = 0.0122, t = 0.0021;
  const off = [
    (0.0, 0.0),
    (0.0006, -0.0003),
    (-0.0004, 0.0005),
    (0.0003, 0.0007),
    (-0.0007, -0.0002),
    (0.0005, -0.0006),
    (-0.0002, 0.0006),
    (0.0007, 0.0002),
    (-0.0005, -0.0005),
  ];
  final ps = <_Pc>[];
  for (final (i, (dx, dz)) in off.indexed) {
    ps.addAll(_moved(_coin(r, t, _gold, spin: i * 0.7), _at(dx, i * t, dz, 0)));
  }
  ps.addAll(_moved(_coin(r, t, _gold, spin: 0.4), _at(0.03, 0, 0.012, 0)));
  ps.addAll(_moved(_coin(r, t, _gold, spin: 2.2), _at(0.012, 0, 0.034, 0)));
  _add(k, ps);
}

/// A tall wobbly tower of mixed coins: four sizes, three thicknesses,
/// gold, silver and copper, drifting off true as it goes up.
void _tower(ShapeKit k) {
  const sizes = [0.0095, 0.011, 0.0125, 0.0135];
  const thick = [0.00205, 0.0023, 0.0026];
  const metals = [_gold, _silver, _copper];
  final ps = <_Pc>[];
  var y = 0.0, dx = 0.0, dz = 0.0;
  for (var i = 0; i < 34; i++) {
    final h = (i * 2654435761) & 0xFFFF;
    final r = sizes[h % 4], t = thick[(h >> 3) % 3];
    final c = metals[(h >> 6) % 3];
    // (A slow drift one way and back, plus a little jitter.)
    dx = 0.0022 * math.sin(i * 0.33) + ((h >> 9) % 9 - 4) * 0.00022;
    dz = 0.0016 * math.sin(i * 0.21 + 1) + ((h >> 12) % 9 - 4) * 0.0002;
    ps.addAll(_moved(_coin(r, t, c, spin: i * 1.3), _at(dx, y, dz, 0)));
    y += t;
  }
  _add(k, ps);
}

// ------------------------------------------------------------ catalogue

RoomObjectType _type(
  String id,
  String label,
  void Function(ShapeKit k) f,
  String swap,
) => RoomObjectType(
  id,
  label,
  'Small things',
  1,
  1,
  agTop(f),
  f,
  small: true,
  tags: RoomTags(swap: swap),
);

/// The money, notes first.
final moneyObjects = <RoomObjectType>[
  _type('mnBill', 'Banknote', _bill, 'crest note'),
  _type('mnFan', 'Fanned banknotes', _fan, 'crest notes'),
  _type('mnLoose', 'Loose stack of notes', _loose, 'crest notes'),
  _type('mnBundle', 'Banded bundle of notes', _bundleModel, 'crest notes'),
  _type('mnBrick', 'Brick of bundles', _brick, 'crest notes'),
  _type('mnPile', 'Pile of bundles', _pile, 'crest notes'),
  _type('mnCoins', 'Coin stack', _coins, 'profile coins'),
  _type('mnTower', 'Coin tower', _tower, 'profile coins'),
];

const _banded = {'mnBundle', 'mnBrick', 'mnPile'};

/// The money's colour slots: the notes (`body`, picture and edges), a
/// bundle's band (`trim`); coins: gold (`metal`), and in the tower
/// silver (`trim`) and copper (`accent`).
final moneySlots = <String, List<ColourSlot>>{
  for (final t in moneyObjects)
    t.id: switch (t.id) {
      'mnCoins' => const [
        ColourSlot('metal', [_gold]),
      ],
      'mnTower' => const [
        ColourSlot('metal', [_gold]),
        ColourSlot('trim', [_silver]),
        ColourSlot('accent', [_copper]),
      ],
      _ => [
        const ColourSlot('body', [_note]),
        if (_banded.contains(t.id)) const ColourSlot('trim', [_band]),
      ],
    },
};

/// Note colour sets (the note, its band): bold pairings, one muted.
const _noteWays = [
  RoomColourway(
    'skyMagenta',
    'Sky blue, magenta band',
    colours: {'body': 0xFF8CC4F0, 'trim': 0xFFE83C8C},
  ),
  RoomColourway(
    'pinkLime',
    'Pink, lime band',
    colours: {'body': 0xFFFF8CB8, 'trim': 0xFF9CE03A},
  ),
  RoomColourway(
    'violetYellow',
    'Violet, yellow band',
    colours: {'body': 0xFF9C94F4, 'trim': 0xFFF4D838},
  ),
  RoomColourway(
    'beigeBrick',
    'Beige, brick band',
    colours: {'body': 0xFFE6D6B0, 'trim': 0xFFB04A3A},
    muted: true,
  ),
];

const _coinWays = [
  RoomColourway('silver', 'Silver', colours: {'metal': _silver}),
  RoomColourway('copper', 'Copper', colours: {'metal': _copper}),
  RoomColourway('roseGold', 'Rose gold', colours: {'metal': 0xFFE8A08C}),
];

const _towerWays = [
  RoomColourway(
    'goldHoard',
    'All gold',
    colours: {'metal': _gold, 'trim': 0xFFF0D478, 'accent': 0xFFC8962C},
  ),
  RoomColourway(
    'silverCopper',
    'Silver and copper',
    colours: {'metal': _silver, 'trim': _copper, 'accent': 0xFF9EA6B2},
  ),
  RoomColourway(
    'coppers',
    'Coppers',
    colours: {'metal': _copper, 'trim': 0xFFB0683C, 'accent': 0xFFE89A70},
  ),
];

/// The money's colourways (after its own look).
final moneyColourways = <String, List<RoomColourway>>{
  for (final t in moneyObjects)
    t.id: switch (t.id) {
      'mnCoins' => _coinWays,
      'mnTower' => _towerWays,
      _ => _noteWays,
    },
};
