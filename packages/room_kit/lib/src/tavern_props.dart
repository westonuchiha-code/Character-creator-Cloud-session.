/// Bar pieces ([tavernObjects]), from the owner's JRPG pictures
/// (2026-12-26): a long bar counter with a foot rail, a bar stool, a
/// back-bar shelf of bottles, a music box that lights up, and a huddle
/// of bottles to stand on a table or a drum; with their colour slots
/// and colourways ([tavernSlots], [tavernColourways]).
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

const _wood = 'np_boards', _iron = 'ph_gunmetal';

typedef _Tones = ({int light, int mid, int dark});

// (Counter and shelf boards.)
const _Tones _oak = (light: 0xFFD8A070, mid: 0xFFB07848, dark: 0xFF744840);
// (A counter's top, a music box's trim.)
const _Tones _top = (light: 0xFF8C5C58, mid: 0xFF6C4048, dark: 0xFF48283C);
// (Brass: a foot rail, a stool's post.)
const _Tones _brass = (light: 0xFFFFE08C, mid: 0xFFF2B43C, dark: 0xFFB8743C);
// (A stool's seat, a music box's body.)
const _Tones _red = (light: 0xFFF08C70, mid: 0xFFD45C4C, dark: 0xFF8C3444);
// (Brown glass.)
const _Tones _amber = (light: 0xFFE89C4C, mid: 0xFFB8642C, dark: 0xFF703828);
// (Green glass.)
const _Tones _green = (light: 0xFF8CD490, mid: 0xFF4C9C68, dark: 0xFF2C6458);
// (A label, a box of bottles.)
const _Tones _label = (light: 0xFFFFF4D8, mid: 0xFFF0DCB0, dark: 0xFFB89C80);
const _dark = 0xFF2A2434;
const _glowWarm = 0xFFFFD070, _glowPink = 0xFFFF7CB0, _glowAqua = 0xFF70F0E0;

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

/// A bottle [h] tall standing on [y] at ([x], [z]): a body, a shoulder
/// and a neck in [g], a cap in [cap].
void _bottle(
  NtKit n,
  double x,
  double y,
  double z,
  double h,
  _Tones g,
  int cap, {
  double r = 0.036,
}) {
  n.skin(
    [
      _r(y, r, g.dark, null, cx: x, cz: z),
      _r(y + h * 0.55, r, g.mid, null, cx: x, cz: z),
      _r(y + h * 0.7, r * 0.42, g.light, null, cx: x, cz: z),
      _r(y + h * 0.93, r * 0.42, cap, null, cx: x, cz: z),
    ],
    5,
    apex: y + h,
  );
}

// -------------------------------------------------------------- counter

/// A bar counter, 3 m long, 0.9 m deep and 1.08 m tall: a boarded
/// front on a dark plinth, a thick top that overhangs the drinkers'
/// side, and a brass foot rail on brackets along the front.
void _counter(ShapeKit k) => _build(k, (n) {
  const b = _oak, t = _top, g = _brass;
  // (The plinth, set back; the body; the top over both.)
  _run(
    n,
    -1.4,
    0,
    -0.26,
    1.4,
    0.1,
    0.16,
    (light: _dark, mid: _dark, dark: _dark),
    null,
    top: false,
  );
  _run(n, -1.46, 0.1, -0.3, 1.46, 1.0, 0.2, b, _wood, top: false, under: true);
  _run(n, -1.5, 1.0, -0.36, 1.5, 1.08, 0.36, t, _wood, under: true);
  // (The rail: six lengths between seven brackets, each bracket a
  // short arm out from the plinth's front.)
  for (var i = 0; i <= 6; i++) {
    final x = -1.32 + i * 0.44;
    _box(
      n,
      x - 0.015,
      0.16,
      0.2,
      x + 0.015,
      0.19,
      0.36,
      g.dark,
      g.mid,
      null,
      under: true,
    );
    if (i < 6) {
      _box(
        n,
        x + 0.015,
        0.16,
        0.33,
        x + 0.425,
        0.19,
        0.36,
        g.mid,
        g.light,
        null,
        under: true,
        ends: g.dark,
      );
    }
  }
});

// ---------------------------------------------------------------- stool

/// A bar stool, 0.76 m tall: a round padded seat on a brass post with
/// a foot ring, on a wide round foot.
void _stool(ShapeKit k) => _build(k, (n) {
  const g = _brass, s = _red;
  n.skin([
    _r(0, 0.19, g.dark, null),
    _r(0.03, 0.19, g.mid, null),
    _r(0.06, 0.04, g.light, null),
    _r(0.28, 0.032, g.mid, null),
    _r(0.3, 0.13, g.light, null),
    _r(0.32, 0.13, g.mid, null),
    _r(0.34, 0.032, g.dark, null),
    _r(0.66, 0.032, g.mid, null),
    _r(0.68, 0.15, g.dark, null),
  ], 6);
  n.skin(
    [
      _r(0.68, 0.18, s.dark, null),
      _r(0.73, 0.19, s.mid, null),
      _r(0.76, 0.14, s.light, null),
    ],
    6,
    apex: 0.765,
  );
});

// ---------------------------------------------------------------- shelf

/// A back-bar shelf, 2 m wide, 0.4 m deep and 2 m tall: a closed
/// cupboard below, three open shelves above between two sides, a row
/// of bottles along the front of each.
void _shelf(ShapeKit k) => _build(k, (n) {
  const b = _oak, t = _top;
  const z0 = -0.2, z1 = 0.2;
  // (The cupboard and its top; the back board above it.)
  _run(n, -1.0, 0, z0, 1.0, 0.56, z1, b, _wood, top: false);
  _run(n, -1.0, 0.56, z0, 1.0, 0.6, z1 + 0.02, t, _wood, under: true);
  _run(
    n,
    -0.96,
    0.6,
    z0,
    0.96,
    1.96,
    z0 + 0.03,
    (light: t.dark, mid: t.dark, dark: b.dark),
    _wood,
    top: false,
    ends: false,
  );
  // (The two sides, in lengths, and the crown.)
  for (final x in const [-1.0, 0.96]) {
    for (var i = 0; i < 3; i++) {
      final y = 0.6 + i * 0.4533;
      _box(
        n,
        x,
        y,
        z0,
        x + 0.04,
        y + 0.4533,
        z1,
        b.dark,
        null,
        _wood,
        ends: b.mid,
      );
    }
  }
  _run(n, -1.0, 1.96, z0, 1.0, 2.0, z1 + 0.02, t, _wood, under: true);
  // (Two shelves between the sides, the bottles on them and on the
  // cupboard: brown and green in turn, tall and short.)
  for (var s = 0; s < 3; s++) {
    final y = 0.6 + s * 0.46;
    if (s > 0) {
      _run(
        n,
        -0.96,
        y - 0.03,
        z0 + 0.03,
        0.96,
        y,
        z1 - 0.02,
        b,
        _wood,
        under: true,
        ends: false,
        back: false,
      );
    }
    for (var i = 0; i < 6; i++) {
      final x = -0.8 + i * 0.32 + (s.isOdd ? 0.06 : -0.04);
      final brown = (i + s).isEven;
      _bottle(
        n,
        x,
        y,
        0.08,
        (i + s) % 3 == 0 ? 0.3 : 0.25,
        brown ? _amber : _green,
        brown ? _brass.mid : _label.mid,
      );
    }
  }
});

// ------------------------------------------------------------ music box

/// A music box, 0.9 m wide, 0.44 m deep and 1.5 m tall: a round-topped
/// cabinet with a lit window over a grille and a glowing tube up each
/// side of its face.
void _musicBox(ShapeKit k) {
  const c = _red, t = _top, g = _brass;
  const z0 = -0.2, z1 = 0.2, w = 0.42;
  // (The arch's outline, from the left shoulder over the top.)
  final arch = <(double, double)>[
    (-w, 0.95),
    (-0.37, 1.2),
    (-0.24, 1.38),
    (-0.08, 1.47),
    (0.08, 1.47),
    (0.24, 1.38),
    (0.37, 1.2),
    (w, 0.95),
  ];
  _build(k, (n) {
    // (The plinth and the two sides below the arch.)
    _box(n, -w, 0, z0, w, 0.08, z1, t.dark, null, null);
    for (final (y0, y1) in const [(0.08, 0.52), (0.52, 0.95)]) {
      _quad(
        n,
        Vector3(w, y0, z1),
        Vector3(w, y0, z0),
        Vector3(w, y1, z0),
        Vector3(w, y1, z1),
        c.dark,
        null,
      );
      _quad(
        n,
        Vector3(-w, y0, z0),
        Vector3(-w, y0, z1),
        Vector3(-w, y1, z1),
        Vector3(-w, y1, z0),
        c.dark,
        null,
      );
      _quad(
        n,
        Vector3(w, y0, z0),
        Vector3(-w, y0, z0),
        Vector3(-w, y1, z0),
        Vector3(w, y1, z0),
        c.dark,
        null,
      );
    }
    // (The arch's roof, and its back.)
    for (var i = 0; i + 1 < arch.length; i++) {
      final (ax, ay) = arch[i];
      final (bx, by) = arch[i + 1];
      _quad(
        n,
        Vector3(ax, ay, z1),
        Vector3(bx, by, z1),
        Vector3(bx, by, z0),
        Vector3(ax, ay, z0),
        i == 3 ? c.light : c.mid,
        null,
      );
      n.tri(
        Vector3(bx, by, z0),
        Vector3(ax, ay, z0),
        Vector3(0, 0.95, z0),
        c.dark,
      );
    }
    // (The face, in pieces side by side in one plane: a frame each
    // side of the tubes, the grille below the window, the arch above.)
    void face(
      double x0,
      double y0,
      double x1,
      double y1,
      int col, [
      String? tex,
    ]) => _quad(
      n,
      Vector3(x0, y0, z1),
      Vector3(x1, y0, z1),
      Vector3(x1, y1, z1),
      Vector3(x0, y1, z1),
      col,
      tex,
    );
    face(-w, 0.08, -0.36, 0.95, c.mid);
    face(0.36, 0.08, w, 0.95, c.mid);
    face(-0.3, 0.08, 0.3, 0.16, c.mid);
    for (var i = 0; i < 4; i++) {
      final x = -0.3 + i * 0.15;
      face(x, 0.16, x + 0.15, 0.56, i.isEven ? t.mid : t.dark, _iron);
    }
    face(-0.3, 0.56, 0.3, 0.62, g.mid);
    face(-0.3, 0.9, 0.3, 0.95, g.mid);
    for (var i = 0; i + 1 < arch.length; i++) {
      final (ax, ay) = arch[i];
      final (bx, by) = arch[i + 1];
      n.tri(
        Vector3(ax, ay, z1),
        Vector3(0, 0.95, z1),
        Vector3(bx, by, z1),
        i.isEven ? c.mid : c.light,
      );
    }
  });
  // (The lit parts, in the face's plane beside the rest.)
  _buildAs(k, 'glow', (n) {
    void face(double x0, double y0, double x1, double y1, int col) => _quad(
      n,
      Vector3(x0, y0, z1),
      Vector3(x1, y0, z1),
      Vector3(x1, y1, z1),
      Vector3(x0, y1, z1),
      col,
      null,
    );
    face(-0.3, 0.62, 0.3, 0.9, _glowWarm);
    face(-0.36, 0.08, -0.3, 0.52, _glowPink);
    face(-0.36, 0.52, -0.3, 0.95, _glowAqua);
    face(0.3, 0.08, 0.36, 0.52, _glowAqua);
    face(0.3, 0.52, 0.36, 0.95, _glowPink);
  }, lit: true);
}

// -------------------------------------------------------------- bottles

/// A huddle of bottles, 0.3 m tall: three brown and one green standing
/// close, and a small box beside them.
void _bottles(ShapeKit k) => _build(k, (n) {
  _bottle(n, -0.12, 0, -0.08, 0.3, _amber, _brass.mid);
  _bottle(n, -0.02, 0, -0.14, 0.26, _green, _label.mid);
  _bottle(n, -0.13, 0, 0.06, 0.24, _amber, _brass.mid);
  _bottle(n, 0.0, 0, 0.0, 0.28, _amber, _brass.mid);
  _box(
    n,
    0.07,
    0,
    0.02,
    0.19,
    0.13,
    0.16,
    _label.mid,
    _label.light,
    null,
    ends: _label.dark,
  );
});

/// The bar pieces.
final tavernObjects = <RoomObjectType>[
  RoomObjectType(
    'tvCounter',
    'Bar counter',
    'Bar',
    6,
    2,
    1.08,
    _counter,
    tags: const RoomTags(surfaceTop: 1.08),
  ),
  RoomObjectType('tvStool', 'Bar stool', 'Bar', 1, 1, 0.77, _stool),
  RoomObjectType('tvShelf', 'Back-bar shelf', 'Bar', 4, 1, 2.0, _shelf),
  RoomObjectType(
    'tvMusicBox',
    'Music box',
    'Bar',
    2,
    1,
    1.48,
    _musicBox,
    tags: const RoomTags(
      light: LightTag(0, 0.8, 0.3, colour: 0xFFFFC890, range: 4),
    ),
  ),
  RoomObjectType(
    'tvBottles',
    'Huddle of bottles',
    'Bar',
    1,
    1,
    0.3,
    _bottles,
    small: true,
    tags: const RoomTags(breaks: BreakTag('smashes', speed: 1)),
  ),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the boards, a seat or a cabinet, `trim` a
/// top or the brown glass, `accent` the green glass, `metal` the brass
/// or a label. What glows keeps its colour.
final tavernSlots = <String, List<ColourSlot>>{
  'tvCounter': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', _all(_top)),
    ColourSlot('metal', _all(_brass)),
  ],
  'tvStool': [
    ColourSlot('body', _all(_red)),
    ColourSlot('metal', _all(_brass)),
  ],
  'tvShelf': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', _all(_amber)),
    ColourSlot('accent', _all(_green)),
  ],
  'tvMusicBox': [
    ColourSlot('body', _all(_red)),
    ColourSlot('metal', _all(_brass)),
  ],
  'tvBottles': [
    ColourSlot('trim', _all(_amber)),
    ColourSlot('accent', _all(_green)),
    ColourSlot('body', _all(_label)),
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
final tavernColourways = <String, List<RoomColourway>>{
  'tvCounter': [
    _way(
      'teal',
      'Teal and cream',
      0xFF3C9C98,
      trim: 0xFFF0E4C8,
      metal: 0xFFE8C058,
    ),
    _way(
      'plum',
      'Plum and copper',
      0xFF7C4888,
      trim: 0xFF3C2C48,
      metal: 0xFFE08C58,
    ),
    _way(
      'steel',
      'Bunker steel',
      0xFF6C7488,
      trim: 0xFFD8A040,
      metal: 0xFFD45C4C,
    ),
    _way(
      'lime',
      'Lime and black',
      0xFFA8D048,
      trim: 0xFF34303C,
      metal: 0xFFE8E4DC,
    ),
  ],
  'tvStool': [
    _way('teal', 'Teal', 0xFF3CA8A4, metal: 0xFFE8C058),
    _way('mustard', 'Mustard and steel', 0xFFE8B83C, metal: 0xFF8C8CA0),
    _way('grape', 'Grape and copper', 0xFF8C54B0, metal: 0xFFE08C58),
    _way('black', 'Black and chrome', 0xFF3C3844, metal: 0xFFD0D4DC),
  ],
  'tvShelf': [
    _way(
      'teal',
      'Teal, blue and pink glass',
      0xFF3C9C98,
      trim: 0xFF4C78D0,
      accent: 0xFFF078A8,
    ),
    _way(
      'plum',
      'Plum, gold and aqua glass',
      0xFF7C4888,
      trim: 0xFFE8B83C,
      accent: 0xFF58D0C8,
    ),
    _way(
      'steel',
      'Steel, red and clear glass',
      0xFF6C7488,
      trim: 0xFFD45C4C,
      accent: 0xFFD8E8F0,
    ),
    _way(
      'black',
      'Black, lime and violet glass',
      0xFF3C3844,
      trim: 0xFFA8D048,
      accent: 0xFFA070E0,
    ),
  ],
  'tvMusicBox': [
    _way('aqua', 'Aqua and chrome', 0xFF3CB8C0, metal: 0xFFD0D4DC),
    _way('gold', 'Gold and black', 0xFFE8B83C, metal: 0xFF3C3844),
    _way('violet', 'Violet and brass', 0xFF8058B0, metal: 0xFFF2B43C),
    _way('cream', 'Cream and copper', 0xFFF0E4C8, metal: 0xFFE08C58),
  ],
  'tvBottles': [
    _way(
      'blue',
      'Blue and pink glass',
      0xFFF0E4C8,
      trim: 0xFF4C78D0,
      accent: 0xFFF078A8,
    ),
    _way(
      'gold',
      'Gold and aqua glass',
      0xFF3C3844,
      trim: 0xFFE8B83C,
      accent: 0xFF58D0C8,
    ),
    _way(
      'red',
      'Red and clear glass',
      0xFFF2D880,
      trim: 0xFFD45C4C,
      accent: 0xFFD8E8F0,
    ),
    _way(
      'lime',
      'Lime and violet glass',
      0xFFF0A0B8,
      trim: 0xFFA8D048,
      accent: 0xFFA070E0,
    ),
  ],
};
