/// Camp and yard dressing ([campObjects]), from the owner's JRPG
/// pictures (2026-12-26): a steel drum, a drum with a round board on it
/// for a table, two crates under a cloth for a table, a heap of sacks,
/// a sandbag wall, a stack of tyres and a ridge tent, with their colour
/// slots and colourways ([campSlots], [campColourways]).
///
/// Built from faceted skins (nature_shapes.dart) in three flat tones,
/// with the owner's photo grain on them (enamel, rubber, cloth, boards).
/// Each stands on y = 0, its footprint centred on the origin; nothing
/// runs through anything else.
library;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _metal = 'ph_enamel', _rubber = 'ph_rubber';
const _cloth = 'ph_jersey_brushed_brown', _canvas = 'ph_nylon_crinkle';
const _wood = 'np_boards';

typedef _Tones = ({int light, int mid, int dark});

// (A painted drum: teal, sun on it, violet shade.)
const _Tones _drum = (light: 0xFF6CCCC0, mid: 0xFF3C9CA0, dark: 0xFF2A5C7C);
// (Its hoops and lid: bare steel gone brown.)
const _Tones _hoop = (light: 0xFFC49C7C, mid: 0xFF94684C, dark: 0xFF5C3C40);
// (Boards.)
const _Tones _board = (light: 0xFFE8C48C, mid: 0xFFC0905C, dark: 0xFF80544C);
// (Sacking.)
const _Tones _sack = (light: 0xFFEAD8A8, mid: 0xFFCCB07C, dark: 0xFF94745C);
// (A sack's tie, a cloth's stripe.)
const _Tones _tie = (light: 0xFFF08C6C, mid: 0xFFD45C4C, dark: 0xFF8C3444);
// (Tyres.)
const _Tones _tyre = (light: 0xFF6C6478, mid: 0xFF4C4658, dark: 0xFF2C2838);
// (A painted tyre on the top of the stack.)
const _Tones _mark = (light: 0xFFFFE08C, mid: 0xFFF2B43C, dark: 0xFFB0703C);
// (Tent canvas.)
const _Tones _tent = (light: 0xFFB8C47C, mid: 0xFF8C9C5C, dark: 0xFF566C44);
// (Inside a tent, down a tyre.)
const _dark = 0xFF2A2434;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

NtRing _r(
  double y,
  double r,
  int c,
  String tex, {
  double? rz,
  double cx = 0,
  double cz = 0,
  double rough = 0,
  double square = 0,
  double turn = 0,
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
  tex: tex,
);

/// A steel drum's rings from the ground to its lid, 0.58 m across and
/// 0.88 m tall: two rolled hoops, a rim round a sunk lid.
List<NtRing> _drumRings() {
  const t = _drum, h = _hoop;
  const r = 0.28;
  return [
    _r(0, r - 0.012, h.dark, _metal),
    _r(0.03, r, t.dark, _metal),
    _r(0.27, r, t.mid, _metal),
    _r(0.285, r + 0.014, h.mid, _metal),
    _r(0.315, r + 0.014, h.mid, _metal),
    _r(0.33, r, t.mid, _metal),
    _r(0.56, r, t.mid, _metal),
    _r(0.575, r + 0.014, h.mid, _metal),
    _r(0.605, r + 0.014, h.light, _metal),
    _r(0.62, r, t.light, _metal),
    _r(0.86, r, t.light, _metal),
    _r(0.88, r - 0.012, h.light, _metal),
    // (Over the rim and down to the lid.)
    _r(0.88, r - 0.03, h.mid, _metal),
    _r(0.86, r - 0.035, h.dark, _metal),
  ];
}

/// A steel drum, 0.58 m across and 0.88 m tall, a bung on its lid.
void _steelDrum(ShapeKit k) => _build(k, (n) {
  n.skin(_drumRings(), 12, apex: 0.86, m: 0.6);
  n.skin(
    [
      _r(0.86, 0.035, _hoop.dark, _metal, cx: 0.13, cz: 0.06),
      _r(0.885, 0.035, _hoop.light, _metal, cx: 0.13, cz: 0.06),
    ],
    6,
    apex: 0.885,
  );
});

/// A drum table, 0.96 m across and 0.94 m tall: a steel drum with a
/// round top of boards on it.
void _drumTable(ShapeKit k) => _build(k, (n) {
  n.skin(_drumRings().sublist(0, 12), 12, m: 0.6);
  const b = _board;
  n.skin(
    [
      _r(0.88, 0.26, b.dark, _wood),
      _r(0.88, 0.48, b.dark, _wood),
      _r(0.94, 0.48, b.mid, _wood),
    ],
    12,
    apex: 0.94,
    m: 0.5,
  );
});

/// A box [w] x [h] x [d] standing on [y], its middle over ([x], [z]):
/// four sides and a top (no underside).
void _crate(
  NtKit n,
  double x,
  double y,
  double z,
  double w,
  double h,
  double d,
  _Tones t,
  String tex, {
  bool top = true,
}) {
  final x0 = x - w / 2, x1 = x + w / 2, z0 = z - d / 2, z1 = z + d / 2;
  final y1 = y + h;
  void quad(Vector3 a, Vector3 b, Vector3 c, Vector3 e, int col) {
    n.tri(a, b, c, col, tex: tex, ua: (0, 0), ub: (1, 0), uc: (1, 1));
    n.tri(a, c, e, col, tex: tex, ua: (0, 0), ub: (1, 1), uc: (0, 1));
  }

  // (Front +z, right +x, back -z, left -x.)
  quad(
    Vector3(x0, y, z1),
    Vector3(x1, y, z1),
    Vector3(x1, y1, z1),
    Vector3(x0, y1, z1),
    t.mid,
  );
  quad(
    Vector3(x1, y, z1),
    Vector3(x1, y, z0),
    Vector3(x1, y1, z0),
    Vector3(x1, y1, z1),
    t.mid,
  );
  quad(
    Vector3(x1, y, z0),
    Vector3(x0, y, z0),
    Vector3(x0, y1, z0),
    Vector3(x1, y1, z0),
    t.mid,
  );
  quad(
    Vector3(x0, y, z0),
    Vector3(x0, y, z1),
    Vector3(x0, y1, z1),
    Vector3(x0, y1, z0),
    t.mid,
  );
  if (top) {
    quad(
      Vector3(x0, y1, z1),
      Vector3(x1, y1, z1),
      Vector3(x1, y1, z0),
      Vector3(x0, y1, z0),
      t.light,
    );
  }
}

// (A crate's battens: its boards' own tones, a shade down.)
const _Tones _batten = (light: 0xFFC0905C, mid: 0xFF80544C, dark: 0xFF80544C);

/// A crate table, 1.2 m by 0.66 m and 0.6 m tall: two crates side by
/// side, a striped cloth over them hanging down the front and back.
void _crateTable(ShapeKit k) => _build(k, (n) {
  const b = _board, c = _sack, s = _tie;
  for (final x in const [-0.3, 0.3]) {
    _crate(n, x, 0, 0, 0.56, 0.56, 0.56, b, _wood, top: false);
    // (Its corner battens, standing off the boards: on the front and
    // back under the cloth's fall, and up the outer end.)
    for (final z in const [0.286, -0.286]) {
      for (final dx in const [-0.255, 0.255]) {
        _crate(n, x + dx, 0, z, 0.05, 0.32, 0.012, _batten, _wood);
      }
    }
    final end = x > 0 ? x + 0.286 : x - 0.286;
    for (final z in const [0.225, -0.225]) {
      _crate(n, end, 0, z, 0.012, 0.55, 0.05, _batten, _wood);
    }
  }
  // (The cloth: a top, a fall at the front and back, stripes across.)
  const y = 0.56, top = 0.6;
  const xs = [-0.6, -0.36, -0.24, 0.24, 0.36, 0.6];
  for (var i = 0; i + 1 < xs.length; i++) {
    final t = i.isOdd ? s : c;
    final x0 = xs[i], x1 = xs[i + 1];
    void quad(Vector3 a, Vector3 b2, Vector3 c2, Vector3 e, int col) {
      n.tri(a, b2, c2, col, tex: _cloth, ua: (0, 0), ub: (1, 0), uc: (1, 1));
      n.tri(a, c2, e, col, tex: _cloth, ua: (0, 0), ub: (1, 1), uc: (0, 1));
    }

    quad(
      Vector3(x0, top, 0.31),
      Vector3(x1, top, 0.31),
      Vector3(x1, top, -0.31),
      Vector3(x0, top, -0.31),
      t.light,
    );
    for (final z in const [1.0, -1.0]) {
      final a = Vector3(x0, top, 0.31 * z), b2 = Vector3(x1, top, 0.31 * z);
      final a0 = Vector3(x0, y - 0.22, 0.33 * z);
      final b0 = Vector3(x1, y - 0.22, 0.33 * z);
      if (z > 0) {
        quad(a0, b0, b2, a, t.mid);
      } else {
        quad(b0, a0, a, b2, t.mid);
      }
    }
  }
  // (Its two ends, closing the top's thickness over the crates.)
  for (final x in const [-0.6, 0.6]) {
    final a = Vector3(x, 0.56, 0.31), b2 = Vector3(x, 0.56, -0.31);
    final a1 = Vector3(x, top, 0.31), b1 = Vector3(x, top, -0.31);
    if (x > 0) {
      n.tri(a, b2, b1, c.dark, tex: _cloth);
      n.tri(a, b1, a1, c.dark, tex: _cloth);
    } else {
      n.tri(b2, a, a1, c.dark, tex: _cloth);
      n.tri(b2, a1, b1, c.dark, tex: _cloth);
    }
  }
});

/// A sack lying flat on [y] over ([x], [z]), [long] by [wide] and 0.2 m
/// thick, along x or ([turned]) along z.
void _lyingSack(
  NtKit n,
  double x,
  double y,
  double z,
  int seed, {
  double long = 0.36,
  double wide = 0.23,
  double thick = 0.2,
  bool turned = false,
  _Tones t = _sack,
  String tex = _cloth,
}) {
  final rx = turned ? wide : long, rz = turned ? long : wide;
  NtRing ring(double f, double s, int c) => _r(
    y + thick * f,
    rx * s,
    c,
    tex,
    rz: rz * s,
    cx: x,
    cz: z,
    square: 0.45,
    rough: 0.02,
  );
  n.skin(
    [
      ring(0, 0.82, t.dark),
      ring(0.3, 1, t.mid),
      ring(0.7, 0.98, t.mid),
      ring(0.94, 0.7, t.light),
    ],
    8,
    seed: seed,
    apex: y + thick,
    m: 0.4,
  );
}

/// A heap of sacks, 1.3 m across and 0.66 m tall: three lying, two
/// across them, and one standing with its neck tied.
void _sacks(ShapeKit k) => _build(k, (n) {
  _lyingSack(n, -0.3, 0, 0.3, 3);
  _lyingSack(n, -0.3, 0, -0.2, 5);
  _lyingSack(n, 0.34, 0, -0.34, 7, turned: true);
  _lyingSack(n, -0.3, 0.204, 0.05, 11, turned: true, long: 0.34);
  // (The standing one.)
  const t = _sack, s = _tie;
  n.skin(
    [
      _r(0, 0.2, t.dark, _cloth, cx: 0.38, cz: 0.32, rough: 0.05),
      _r(0.2, 0.25, t.mid, _cloth, cx: 0.38, cz: 0.32, rough: 0.05),
      _r(0.44, 0.21, t.mid, _cloth, cx: 0.38, cz: 0.32, rough: 0.05),
      _r(0.54, 0.07, t.light, _cloth, cx: 0.38, cz: 0.32),
      _r(0.56, 0.075, s.mid, _cloth, cx: 0.38, cz: 0.32),
      _r(0.58, 0.07, s.mid, _cloth, cx: 0.38, cz: 0.32),
      _r(0.66, 0.13, t.light, _cloth, cx: 0.38, cz: 0.32, rough: 0.1),
    ],
    8,
    seed: 13,
    apex: 0.62,
    m: 0.4,
  );
});

/// A sandbag wall, 2 m long, 0.5 m deep and 0.66 m tall: four rows of
/// bags, each row's joints over the middles of the one below.
void _sandbags(ShapeKit k) => _build(k, (n) {
  const rowH = 0.165;
  var seed = 20;
  for (var row = 0; row < 4; row++) {
    final even = row.isEven;
    final xs = even ? const [-0.75, -0.25, 0.25, 0.75] : const [-0.5, 0.0, 0.5];
    for (final x in xs) {
      _lyingSack(
        n,
        x,
        row * (rowH + 0.004),
        0,
        seed++,
        long: 0.24,
        wide: 0.22 - row * 0.012,
        thick: rowH,
      );
    }
    if (!even) {
      // (A bag end on, closing each end of the short rows.)
      for (final x in const [-0.88, 0.88]) {
        _lyingSack(
          n,
          x,
          row * (rowH + 0.004),
          0,
          seed++,
          long: 0.115,
          wide: 0.21 - row * 0.012,
          thick: rowH,
        );
      }
    }
  }
});

/// A stack of tyres, 0.7 m across and 0.84 m tall: four, each sat a
/// little off the one below, the top one painted.
void _tyres(ShapeKit k) => _build(k, (n) {
  const h = 0.21;
  const off = [(0.0, 0.0), (0.025, -0.015), (-0.02, 0.02), (0.015, 0.02)];
  final rings = <NtRing>[];
  for (var i = 0; i < 4; i++) {
    final t = i == 3 ? _mark : _tyre;
    final (cx, cz) = off[i];
    final y = i * h;
    NtRing ring(double dy, double r, int c) =>
        _r(y + dy, r, c, _rubber, cx: cx, cz: cz);
    rings.addAll([
      ring(0.005, 0.25, t.dark),
      ring(0.03, 0.325, t.dark),
      ring(0.075, 0.345, t.mid),
      ring(0.135, 0.345, t.mid),
      ring(0.18, 0.325, t.light),
      ring(0.205, 0.25, t.light),
    ]);
  }
  // (Down the hole of the top one.)
  rings.addAll([
    _r(0.835, 0.2, _mark.dark, _rubber, cx: off[3].$1, cz: off[3].$2),
    _r(0.7, 0.19, _dark, _rubber, cx: off[3].$1, cz: off[3].$2),
  ]);
  n.skin(rings, 12, apex: 0.7, m: 0.5);
});

/// A ridge tent, 3 m long and 2.4 m wide, 1.75 m to its ridge: two
/// slopes of canvas to the ground over a pole at each end, the back
/// closed and the front's two flaps tied open on a dark doorway.
void _tentShape(ShapeKit k) => _build(k, (n) {
  const t = _tent, s = _tie;
  const hx = 1.45, hz = 1.2, top = 1.75;
  void quad(Vector3 a, Vector3 b, Vector3 c, Vector3 e, int col, String tex) {
    n.tri(a, b, c, col, tex: tex, ua: _uv(a), ub: _uv(b), uc: _uv(c));
    n.tri(a, c, e, col, tex: tex, ua: _uv(a), ub: _uv(c), uc: _uv(e));
  }

  // (The two slopes, in two panels each with a seam's shade between,
  // and a stripe along the foot.)
  for (final z in const [1.0, -1.0]) {
    for (final (x0, x1, c) in [(-hx, 0.0, t.mid), (0.0, hx, t.light)]) {
      final foot0 = Vector3(x0, 0, hz * z), foot1 = Vector3(x1, 0, hz * z);
      final low0 = Vector3(x0, 0.26, hz * z * 0.85);
      final low1 = Vector3(x1, 0.26, hz * z * 0.85);
      final r0 = Vector3(x0, top, 0), r1 = Vector3(x1, top, 0);
      if (z > 0) {
        quad(foot0, foot1, low1, low0, s.mid, _canvas);
        quad(low0, low1, r1, r0, c, _canvas);
      } else {
        quad(foot1, foot0, low0, low1, s.mid, _canvas);
        quad(low1, low0, r0, r1, c, _canvas);
      }
    }
  }
  // (The back, closed.)
  n.tri(
    Vector3(-hx, 0, -hz),
    Vector3(-hx, 0, hz),
    Vector3(-hx, top, 0),
    t.dark,
    tex: _canvas,
  );
  // (The front: the doorway's dark, set a hand in, and a flap each side
  // tied back, standing a little proud of it.)
  const fx = hx - 0.04;
  n.tri(
    Vector3(fx, 0, hz * 0.96),
    Vector3(fx, 0, -hz * 0.96),
    Vector3(fx, top * 0.96, 0),
    _dark,
  );
  for (final z in const [1.0, -1.0]) {
    final foot = Vector3(hx, 0, hz * z);
    final ridge = Vector3(hx, top, 0);
    final tied = Vector3(hx + 0.03, 0.7, hz * z * 0.5);
    final hem = Vector3(hx + 0.02, 0, hz * z * 0.72);
    if (z > 0) {
      n.tri(foot, tied, ridge, t.light, tex: _canvas);
      n.tri(foot, hem, tied, t.mid, tex: _canvas);
    } else {
      n.tri(tied, foot, ridge, t.mid, tex: _canvas);
      n.tri(hem, foot, tied, t.dark, tex: _canvas);
    }
  }
  // (The poles' tips through the ridge.)
  for (final x in const [-hx + 0.03, hx - 0.03]) {
    n.skin(
      [
        _r(top - 0.02, 0.03, _board.dark, _wood, cx: x),
        _r(top + 0.14, 0.022, _board.light, _wood, cx: x),
      ],
      5,
      apex: top + 0.17,
    );
  }
});

(double, double) _uv(Vector3 v) => (v.x / 0.8 + v.z / 0.8, -v.y / 0.8);

/// The camp and yard pieces.
final campObjects = <RoomObjectType>[
  RoomObjectType(
    'wcDrum',
    'Steel drum',
    'Camp',
    2,
    2,
    0.89,
    _steelDrum,
    tags: const RoomTags(surfaceTop: 0.89),
  ),
  RoomObjectType(
    'wcDrumTable',
    'Drum table',
    'Camp',
    2,
    2,
    0.94,
    _drumTable,
    tags: const RoomTags(surfaceTop: 0.94),
  ),
  RoomObjectType(
    'wcCrateTable',
    'Crate table',
    'Camp',
    3,
    2,
    0.6,
    _crateTable,
    tags: const RoomTags(
      surfaceTop: 0.6,
      breaks: BreakTag('smashes', speed: 3),
    ),
  ),
  RoomObjectType('wcSacks', 'Heap of sacks', 'Camp', 3, 3, 0.67, _sacks),
  RoomObjectType('wcSandbags', 'Sandbag wall', 'Camp', 4, 1, 0.68, _sandbags),
  RoomObjectType('wcTyres', 'Stack of tyres', 'Camp', 2, 2, 0.84, _tyres),
  RoomObjectType('wcTent', 'Ridge tent', 'Camp', 6, 5, 1.92, _tentShape),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the paint, sacking, rubber or canvas,
/// `trim` the hoops or boards, `accent` a cloth's stripes, a sack's
/// tie, the painted tyre or a tent's foot stripe.
final campSlots = <String, List<ColourSlot>>{
  'wcDrum': [ColourSlot('body', _all(_drum)), ColourSlot('trim', _all(_hoop))],
  'wcDrumTable': [
    ColourSlot('body', _all(_drum)),
    ColourSlot('trim', _all(_hoop)),
    ColourSlot('accent', _all(_board)),
  ],
  'wcCrateTable': [
    ColourSlot('body', _all(_sack)),
    ColourSlot('trim', _all(_board)),
    ColourSlot('accent', _all(_tie)),
  ],
  'wcSacks': [
    ColourSlot('body', _all(_sack)),
    ColourSlot('accent', _all(_tie)),
  ],
  'wcSandbags': [ColourSlot('body', _all(_sack))],
  'wcTyres': [
    ColourSlot('body', _all(_tyre)),
    ColourSlot('accent', _all(_mark)),
  ],
  'wcTent': [
    ColourSlot('body', _all(_tent)),
    ColourSlot('trim', _all(_board)),
    ColourSlot('accent', _all(_tie)),
  ],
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

final _drumWays = [
  _way('rust', 'Rust red', 0xFFC0543C, trim: 0xFF6C4A44, accent: 0xFFD8B080),
  _way('sun', 'Sun yellow', 0xFFF0BC3C, trim: 0xFF5C5460, accent: 0xFFB88C64),
  _way('plum', 'Plum', 0xFF9C5CA8, trim: 0xFFD8A06C, accent: 0xFFE8D0A0),
  _way('lime', 'Lime', 0xFF9CCC4C, trim: 0xFF4C5C6C, accent: 0xFFC49C70),
];

final _sackWays = [
  _way(
    'flour',
    'Flour white',
    0xFFECE6D8,
    trim: 0xFFB8905C,
    accent: 0xFF3C7CC4,
  ),
  _way('rice', 'Rice blue', 0xFF8CB4D8, trim: 0xFFC49C6C, accent: 0xFFF2DCA0),
  _way('feed', 'Feed green', 0xFF9CBC7C, trim: 0xFF94684C, accent: 0xFFF0A03C),
  _way('rose', 'Rose', 0xFFE4A4A8, trim: 0xFFA87858, accent: 0xFF5C4C8C),
];

final _tyreWays = [
  _way('white', 'White top', 0xFF4C4658, accent: 0xFFF0ECE0),
  _way('red', 'Red top', 0xFF4C4658, accent: 0xFFE04C3C),
  _way('aqua', 'Aqua top', 0xFF4C4658, accent: 0xFF4CC4C0),
  _way('pink', 'Pink top', 0xFF544C5C, accent: 0xFFF08CB0),
];

final _tentWays = [
  _way('sand', 'Sand', 0xFFDCC48C, trim: 0xFF94684C, accent: 0xFF4C8CA8),
  _way(
    'flame',
    'Flame orange',
    0xFFF08C3C,
    trim: 0xFFC0905C,
    accent: 0xFF4C3C6C,
  ),
  _way('sky', 'Sky blue', 0xFF6CB0E0, trim: 0xFFC0905C, accent: 0xFFF2E6C8),
  _way('berry', 'Berry', 0xFFC85C8C, trim: 0xFFB08860, accent: 0xFFF2D06C),
];

/// Their colourways (each piece's own colours come first, as drawn).
final campColourways = <String, List<RoomColourway>>{
  'wcDrum': _drumWays,
  'wcDrumTable': _drumWays,
  'wcCrateTable': _sackWays,
  'wcSacks': _sackWays,
  'wcSandbags': _sackWays,
  'wcTyres': _tyreWays,
  'wcTent': _tentWays,
};
