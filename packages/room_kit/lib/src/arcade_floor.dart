part of 'arcade_objects.dart';

// The arcade's and the lobby's other machines (master list 14a a to f,
// after the owner's six arcade photos: review/refs/arcade_machines), as
// plain Room Creator models with colourways ([arcadeSlots],
// [arcadeColourways]). No real name, logo or game art: a cabinet's art is
// in blank art slots like the first cabinets'.
//   acAtm              a freestanding cash machine: lit sign and screen
//   acBillChanger      a bill changer: plate, bill slot, shelf, coin cup
//   acGunPlain<Set>    a light-gun cabinet: a pump gun on its cable (the
//                      `gun` part, its `pump` sliding), on front hooks
//   acClawGlass<Set>   the big glass claw machine: LED strips up its
//                      posts, the `claw` part on its gantry, plush prizes
//   acTrayBin          a stainless and laminate bin with a tray top
//   acBrickPillar      a brick pillar under a stone cap
//   acUprightWide<Set> a wide two-player upright with a big screen
//   acOffroad<Set>     an upright driver with a separate padded, ribbed
//                      seat (the `wheel` part, pedals)

/// Photo tile [ph] tinted [c] on a prism's face.
PaStyle _mat(int c, String ph) =>
    PaStyle(c, tex: photoTexId(ph), map: const TexMap(0.4, 0.4));

/// A box of photo tile [ph] tinted [c] ([ShapeKit.box]'s places).
void _pb(
  ShapeKit k,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z,
  String ph, {
  String group = 'body',
}) => k.box(
  w,
  h,
  d,
  c,
  x,
  y,
  z,
  group: group,
  tex: photoTexId(ph),
  map: const TexMap(0.4, 0.4),
);

/// A pane of glass [len] long, [h] high, its middle at ([x], [y], [z]),
/// turned [a] about y (0: facing +z), in pieces no more than 0.3 m along
/// and up (they sort better against what is behind).
void _pane(
  ShapeKit k,
  double len,
  double h,
  double x,
  double y,
  double z,
  double a,
) {
  final nx = math.max(1, (len / 0.3).ceil());
  final ny = math.max(1, (h / 0.3).ceil());
  final ca = math.cos(a), sa = math.sin(a);
  for (var i = 0; i < nx; i++) {
    final o = -len / 2 + len * (i + 0.5) / nx;
    for (var j = 0; j < ny; j++) {
      final oy = -h / 2 + h * (j + 0.5) / ny;
      k.box(
        len / nx,
        h / ny,
        0.006,
        0xFFE4F0F4,
        x + o * ca,
        y + oy,
        z - o * sa,
        group: 'clear',
        turnY: a,
      );
    }
  }
}

/// A picture ([tex], [w]×[h] m) on frame [f]'s face, 2 mm off it
/// (`glow`: lit while the object is on).
void _plate(
  ShapeKit k,
  Matrix4 f,
  String tex,
  double w,
  double h, {
  double x = 0,
  double y = 0,
  String group = 'body',
}) => paBox(
  k,
  f,
  w,
  h,
  0.006,
  _white,
  x,
  y,
  0.005,
  group: group,
  tex: tex,
  map: TexMap(w, h, u0: -w / 2, v0: h / 2),
);

/// The frame of an upright face looking along +z, its middle at ([x],
/// [y], [z]).
Matrix4 _front(double x, double y, double z) =>
    Matrix4.translation(Vector3(x, y, z));

/// A coin door ([w]×[h]) on frame [f]: the door, two coin mechs with
/// their slots and red return buttons, a lock.
void _coinDoor(ShapeKit k, Matrix4 f, {double w = 0.26, double h = 0.30}) {
  paBox(k, f, w, h, 0.014, 0xFF34303C, 0, 0, 0.007);
  for (final x in [-0.055, 0.055]) {
    paBox(k, f, 0.06, 0.10, 0.008, _chrome, x, 0.05, 0.018);
    paBox(k, f, 0.009, 0.045, 0.004, _ink, x, 0.06, 0.024);
    paBox(k, f, 0.04, 0.026, 0.008, _red, x, -0.04, 0.018);
  }
  paBox(k, f, 0.02, 0.02, 0.006, _chrome, 0, -0.105, 0.017);
}

// ================================================================== ATM

const _atmBody = 0xFFB9BDC6, _atmDeep = 0xFF9498A2, _atmBase = 0xFF4E505A;

/// The cash machine's side (z, y): a narrow foot, the cash door, the
/// dispenser's lip, the fascia leaning back, a rounded top.
const _atmSide = <Pt>[
  (-0.27, 0.24),
  (0.19, 0.24),
  (0.25, 0.30),
  (0.25, 0.60),
  (0.28, 0.64),
  (0.28, 0.78),
  (0.21, 0.83),
  (0.15, 1.36),
  (0.10, 1.44),
  (0.00, 1.48),
  (-0.27, 1.48),
];

/// A freestanding cash machine (0.46 × 0.56 m, 1.48 m): a silver body on
/// a dark foot; on its fascia the lit sign (`ac_atm_sign`), the screen
/// (`ac_atm_screen`) in black glass with four keys a side, the receipt
/// slot, the card reader with its lit slot, the keypad; under it the
/// dispenser's mouth and the cash door.
void _atm(ShapeKit k) {
  final body = _mat(_atmBody, 'plastic');
  _pb(k, 0.36, 0.24, 0.42, _atmBase, 0, 0.12, -0.04, 'plastic');
  paPrism(k, _atmSide, -0.23, 0.23, edge: (_) => body, cap0: body, cap1: body);
  final f = paOnFace(_atmSide[6], _atmSide[7], hint: (1, 0));
  _plate(k, f, 'ac_atm_sign', 0.38, 0.07, y: 0.218, group: 'glow');
  _screen(
    k,
    f,
    'ac_atm_screen_blank',
    0.20,
    0.15,
    y: 0.085,
    bx: 0.19,
    y0: -0.01,
    y1: 0.175,
    depth: 0.02,
  );
  for (final sx in [-1.0, 1.0]) {
    for (var i = 0; i < 4; i++) {
      paBox(
        k,
        f,
        0.03,
        0.016,
        0.004,
        0xFFE4E6EA,
        sx * 0.148,
        0.04 + i * 0.03,
        0.026,
      );
    }
  }
  // The receipt slot, the card reader.
  paBox(k, f, 0.13, 0.045, 0.010, _atmDeep, -0.105, -0.06, 0.007);
  paBox(k, f, 0.10, 0.008, 0.004, _ink, -0.105, -0.06, 0.016);
  paBox(k, f, 0.11, 0.05, 0.018, 0xFF34363E, 0.115, -0.06, 0.011);
  paBox(
    k,
    f,
    0.06,
    0.008,
    0.004,
    0xFF6AE08A,
    0.115,
    -0.06,
    0.024,
    group: 'glow',
  );
  // The keypad in its tray.
  paBox(k, f, 0.22, 0.12, 0.008, 0xFF5E626C, 0, -0.185, 0.006);
  paBox(k, f, 0.13, 0.092, 0.006, 0xFFD6D8DC, -0.03, -0.185, 0.015);
  for (var r = 0; r < 4; r++) {
    for (var c = 0; c < 4; c++) {
      paBox(
        k,
        f,
        0.022,
        0.014,
        0.004,
        c < 3
            ? 0xFF3A3C44
            : [0xFF3AB84A, 0xFFE8C02A, 0xFFE03A3A, 0xFF3A3C44][r],
        -0.075 + c * 0.03,
        -0.153 - r * 0.021,
        0.022,
      );
    }
  }
  paBox(k, f, 0.04, 0.03, 0.004, _ink, 0.075, -0.185, 0.014);
  // The dispenser's mouth under its hood, the cash door's lock.
  final g = paOnFace(_atmSide[4], _atmSide[5], hint: (1, 0));
  paBox(k, g, 0.26, 0.034, 0.006, _ink, 0, 0.035, 0.005);
  paBox(k, g, 0.13, 0.05, 0.02, _atmDeep, 0, -0.035, 0.012);
  final d = paOnFace(_atmSide[2], _atmSide[3], hint: (1, 0));
  paBox(k, d, 0.36, 0.24, 0.006, _atmDeep, 0, 0, 0.005);
  paBox(k, d, 0.024, 0.024, 0.006, _chrome, 0.14, 0.06, 0.013);
}

// ========================================================= bill changer

const _chgBody = 0xFF26262C, _chgDoor = 0xFF34343C, _chgSteel = 0xFFC4C8CE;

/// A bill changer (0.62 × 0.44 m, 1.16 m): a black cabinet, its upper
/// door carrying the instruction plate (`ac_chg_plate`), the bill
/// acceptor in its chrome frame (a lit slot), a lamp and the lock, over a
/// stainless shelf with the coin cup.
void _billChanger(ShapeKit k) {
  _pb(k, 0.58, 0.03, 0.32, _chgDoor, 0, 0.015, -0.02, 'enamel');
  _pb(k, 0.56, 0.49, 0.30, _chgBody, 0, 0.275, -0.02, 'enamel');
  _pb(k, 0.62, 0.05, 0.44, _chgSteel, 0, 0.545, 0.02, 'silver_chrome');
  _pb(k, 0.62, 0.59, 0.36, _chgBody, 0, 0.865, -0.02, 'enamel');
  // The coin cup and the return slot in the shelf's top.
  k.box(0.14, 0.004, 0.09, _ink, -0.16, 0.574, 0.18);
  k.box(0.16, 0.012, 0.012, _chgSteel, -0.16, 0.578, 0.231);
  k.box(0.05, 0.004, 0.04, _ink, 0.12, 0.574, 0.20);
  // The door and what is on it.
  final f = _front(0, 0.865, 0.16);
  paBox(
    k,
    f,
    0.56,
    0.52,
    0.012,
    _chgDoor,
    0,
    0,
    0.006,
    tex: photoTexId('enamel'),
    map: const TexMap(0.4, 0.4),
  );
  final dz = 0.012;
  _plate(
    k,
    f * Matrix4.translation(Vector3(0, 0, dz)),
    'ac_chg_plate',
    0.27,
    0.10,
    x: -0.125,
    y: 0.10,
  );
  paBox(
    k,
    f,
    0.19,
    0.11,
    0.012,
    _chgSteel,
    0.165,
    0.10,
    dz + 0.008,
    tex: photoTexId('silver_chrome'),
    map: const TexMap(0.4, 0.4),
  );
  paBox(k, f, 0.15, 0.075, 0.006, _ink, 0.165, 0.10, dz + 0.019);
  paBox(
    k,
    f,
    0.075,
    0.008,
    0.003,
    0xFF6AE08A,
    0.175,
    0.10,
    dz + 0.0255,
    group: 'glow',
  );
  paBox(
    k,
    f,
    0.022,
    0.022,
    0.006,
    0xFFFFA42A,
    0.22,
    0.20,
    dz + 0.005,
    group: 'glow',
  );
  paBox(k, f, 0.045, 0.026, 0.006, _chgSteel, 0, -0.17, dz + 0.005);
  paBox(k, f, 0.012, 0.012, 0.003, _ink, 0, -0.17, dz + 0.0115);
}

/// The changer's instruction plate (54×20): brushed silver in a double
/// rule, a dark band with four pale notes on it (no words: a game's own
/// plate is drawn over it).
Uint32List chgPlateArt() {
  final a = Art(54, 20, 73);
  a.fill(0xFFC8CCD2);
  a.rect(1, 1, 52, 1, 0xFF6A6E78);
  a.rect(1, 18, 52, 1, 0xFF6A6E78);
  a.rect(1, 1, 1, 18, 0xFF6A6E78);
  a.rect(52, 1, 1, 18, 0xFF6A6E78);
  a.rect(4, 6, 46, 8, 0xFF26262C);
  for (var i = 0; i < 4; i++) {
    a.rect(7 + i * 11, 8, 8, 4, 0xFFE8E4D4);
    a.rect(10 + i * 11, 9, 2, 2, 0xFF8AA88A);
  }
  return a.px;
}

/// The cash machine's sign (48×9): a lit pale-blue lens, a card and
/// three notes drawn on it (no words).
Uint32List atmSignArt() {
  final a = Art(48, 9, 79);
  a.fill(0xFF1A2238);
  a.rect(1, 1, 46, 7, 0xFF24304E);
  a.rect(30, 2, 9, 5, 0xFFD8ECFF);
  a.rect(30, 3, 9, 1, 0xFF3A5A9A);
  for (var i = 0; i < 3; i++) {
    a.rect(40 + i * 2, 2 + i, 5 - i, 3, 0xFF8AD8FF);
  }
  a.rect(3, 4, 22, 1, 0xFF3A5A9A);
  return a.px;
}

// ============================================================= tray bin

const _binWood = 0xFF8C8078, _binSteel = 0xFFC8CCD2, _binDark = 0xFF1C1C22;

/// A bin with a tray top (0.60 × 0.60 m, 1.07 m): laminate sides and
/// door between stainless posts, a stainless kick plate, the opening
/// under the top with the bin inside it, the top a tray with a rim on
/// three sides (things stand on it).
void _trayBin(ShapeKit k) {
  _pb(k, 0.58, 0.12, 0.58, _binSteel, 0, 0.06, 0, 'silver_chrome');
  _pb(k, 0.58, 0.66, 0.58, _binWood, 0, 0.45, 0, 'board');
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      _pb(
        k,
        0.04,
        0.86,
        0.04,
        _binSteel,
        sx * 0.28,
        0.55,
        sz * 0.28,
        'silver_chrome',
      );
    }
  }
  // The door, its pull.
  _pb(k, 0.50, 0.58, 0.012, _binWood, 0, 0.45, 0.296, 'board');
  _pb(k, 0.03, 0.13, 0.02, _binSteel, 0.19, 0.62, 0.312, 'silver_chrome');
  // The opening: back and side walls, the bin inside.
  _pb(k, 0.50, 0.20, 0.02, _binWood, 0, 0.88, -0.28, 'board');
  for (final sx in [-1.0, 1.0]) {
    _pb(k, 0.02, 0.20, 0.50, _binWood, sx * 0.28, 0.88, 0, 'board');
  }
  _pb(k, 0.48, 0.13, 0.48, _binDark, 0, 0.845, 0, 'rubber');
  // The top: a tray, its rim.
  _pb(k, 0.60, 0.04, 0.60, _binSteel, 0, 1.00, 0, 'silver_chrome');
  _pb(k, 0.60, 0.05, 0.02, _binSteel, 0, 1.045, -0.29, 'silver_chrome');
  for (final sx in [-1.0, 1.0]) {
    _pb(
      k,
      0.02,
      0.05,
      0.58,
      _binSteel,
      sx * 0.29,
      1.045,
      0.01,
      'silver_chrome',
    );
  }
}

// ========================================================= brick pillar

const _brick = 0xFFB4583C, _capStone = 0xFFB8AE9A;

/// A brick pillar (0.80 m square, 1.66 m): brick in running bond
/// (`ac_brick`) under a stone cap with a rounded edge.
void _brickPillar(ShapeKit k) {
  // (In four boxes: a face no wider than 0.42 m sorts well.)
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      for (var j = 0; j < 3; j++) {
        k.box(
          0.40,
          0.50,
          0.40,
          _brick,
          sx * 0.20,
          0.25 + j * 0.50,
          sz * 0.20,
          tex: 'ac_brick',
          map: TexMap(0.80, 0.60, u0: -sx * 0.20, v0: -(0.25 + j * 0.50)),
        );
      }
    }
  }
  const q = math.sqrt2;
  k.mesh(
    kgLoft(
      const [
        KgRing(1.50, 0.40 * q, 0.40 * q),
        KgRing(1.53, 0.47 * q, 0.47 * q),
        KgRing(1.60, 0.49 * q, 0.49 * q),
        KgRing(1.645, 0.46 * q, 0.46 * q),
        KgRing(1.66, 0.40 * q, 0.40 * q),
      ],
      4,
      phase: math.pi / 4,
      apexY: 1.66,
      mu: 0.6,
      mv: 0.6,
    ),
    _capStone,
    tex: 'np_concrete',
    map: const TexMap.mesh(),
  );
}

/// Brick (64×48: 0.80 × 0.60 m, bricks 16×6 texels with their mortar):
/// running bond in six fired tones, pale warm mortar, a lit top row and
/// a shaded bottom row on each brick, a few chips.
Uint32List brickArt() {
  final a = Art(64, 48, 83);
  const mortar = 0xFFC8BCA8;
  const tones = [
    0xFFB4583C,
    0xFFC06A44,
    0xFFA84E38,
    0xFFC88458,
    0xFF8A4232,
    0xFFB46248,
  ];
  a.fill(mortar);
  for (var row = 0; row < 8; row++) {
    final off = row.isEven ? 0 : 8;
    for (var b = -1; b < 4; b++) {
      final x = b * 16 + off, y = row * 6;
      final c = tones[(row * 5 + (b + 1) * 3 + a.next(2)) % tones.length];
      for (var i = 0; i < 15; i++) {
        final px = (x + i) % 64;
        a.rect(px, y, 1, 5, c);
        a.set(px, y, shade(c, 1.10));
        a.set(px, y + 4, shade(c, 0.86));
      }
      if (a.next(3) == 0) a.set((x + 14) % 64, y, mortar);
      if (a.next(4) == 0) a.set((x + 3 + a.next(8)) % 64, y + 2, shade(c, 0.8));
    }
  }
  return a.px;
}

// ============================================================ light gun

const _gunBody = 0xFF26222E, _gunTrim = 0xFF3A3642, _gunToy = 0xFF1EB8A0;
const _gunGrey = 0xFF8A8E96;

/// The gun cabinet above its pedestal (z, y): the control shelf, the
/// screen's face leaning back, a neck, the marquee box leaning forward.
const _gunTop = <Pt>[
  (-0.36, 0.70),
  (0.40, 0.70),
  (0.44, 0.76),
  (0.44, 0.80),
  (0.20, 0.90),
  (0.11, 1.50),
  (0.02, 1.52),
  (0.02, 1.62),
  (0.25, 1.62),
  (0.29, 1.90),
  (-0.36, 1.90),
];
final _gunSide = _grow(_gunTop, 0.012);

/// Where the gun's grip is, at rest on its hooks.
final gunRest = Vector3(-0.03, 0.602, 0.39);

/// A toy pump gun (0.83 m, its grip at frame [f]'s origin, the muzzle
/// along local x): the stock and receiver in [c], a grey barrel over a
/// slide tube, an orange muzzle, a trigger guard; the fore-end (part
/// [pump], sliding back 6 cm) in grey.
void _pumpGun(ShapeKit k, Matrix4 f, int c, String g, String pump) {
  paPrism(
    k,
    const [
      (-0.34, -0.08),
      (-0.11, -0.035),
      (-0.07, -0.07),
      (-0.02, -0.03),
      (0.12, -0.03),
      (0.12, 0.04),
      (-0.10, 0.04),
      (-0.34, 0.02),
    ],
    -0.02,
    0.02,
    alongZ: true,
    edge: (_) => PaStyle(c),
    cap0: PaStyle(c),
    cap1: PaStyle(c),
    group: g,
    xf: f,
  );
  final along = f * Matrix4.rotationZ(-math.pi / 2);
  Matrix4 at(double y) => along * Matrix4.translation(Vector3(-y, 0, 0));
  paDrum(k, at(0.02), 0.013, 0.12, 0.46, _gunGrey, group: g, bottom: false);
  paDrum(k, at(0.02), 0.016, 0.46, 0.49, 0xFFFF7A2A, group: g, bottom: true);
  paDrum(k, at(-0.012), 0.011, 0.12, 0.42, _steel, group: g);
  paBox(k, f, 0.05, 0.006, 0.012, c, 0.04, -0.055, 0, group: g);
  paBox(k, f, 0.006, 0.019, 0.012, c, 0.062, -0.0425, 0, group: g);
  // The fore-end: two cheeks and a floor round the tube.
  for (final s in [-1.0, 1.0]) {
    paBox(
      k,
      f,
      0.13,
      0.036,
      0.010,
      _gunGrey,
      0.28,
      -0.014,
      s * 0.019,
      group: pump,
    );
  }
  paBox(k, f, 0.13, 0.008, 0.048, _gunGrey, 0.28, -0.036, 0, group: pump);
}

/// The light-gun cabinet (0.69 × 0.80 m, 1.90 m): an eight-sided
/// pedestal with a coin door, a control shelf (`ac_gun_panel`, a big
/// start button), the screen (`ac_gun_screen`, attract `ac_gun_attract`)
/// in its bezel, the lit marquee (`ac_gun_marquee`), side panels
/// (`ac_gun_side`); the pump gun lies on two hooks across the front, its
/// cable hanging to the pedestal's side.
void _gunCabinet(ShapeKit k, String s) {
  // The pedestal: a steel foot, the eight-sided post (a flat toward the
  // player).
  const ph = math.pi / 8;
  paDrum(k, Matrix4.identity(), 0.352, 0, 0.03, _chrome, phase: ph);
  paMesh(
    k,
    kgLoft(
      const [KgRing(0.03, 0.34, 0.34), KgRing(0.70, 0.34, 0.34)],
      8,
      phase: ph,
    ),
    _gunBody,
    Matrix4.identity(),
    tex: 'worn',
    map: const TexMap.mesh(),
  );
  final flat = 0.34 * math.cos(ph);
  _coinDoor(k, _front(0, 0.27, flat), w: 0.22, h: 0.30);
  // Above it.
  paPrism(
    k,
    _gunTop,
    -0.33,
    0.33,
    edge: (_) => const PaStyle(_gunBody, tex: 'worn', map: kgGrain),
  );
  for (final sx in [-1.0, 1.0]) {
    paPrism(
      k,
      _gunSide,
      sx * 0.33,
      sx * 0.345,
      edge: (_) => const PaStyle(_gunTrim),
      cap0: const PaStyle(_black),
      cap1: PaStyle(_white, tex: 'ac_gun_side_$s'),
      uvBox: _box(_gunSide),
    );
  }
  final p = paOnFace(_gunTop[3], _gunTop[4], hint: (0, 1));
  _plate(k, p, 'ac_gun_panel_$s', 0.62, 0.22);
  final top = p * Matrix4.translation(Vector3(0, 0, 0.008));
  _button(k, top, 0.19, 0, 0xFFFF8A2A, r: 0.032, h: 0.018);
  _button(k, top, -0.20, 0.02, _white);
  _button(k, top, -0.15, 0.02, _white);
  _screenA(
    k,
    paOnFace(_gunTop[4], _gunTop[5], hint: (1, 0)),
    'ac_gun',
    s,
    0.46,
    0.345,
    bx: 0.29,
    y0: -0.26,
    y1: 0.27,
    depth: 0.035,
  );
  final m = paOnFace(_gunTop[8], _gunTop[9], hint: (1, 0));
  _plate(k, m, 'ac_gun_marquee_$s', 0.58, 0.20, group: 'glow');
  for (final y in [-0.115, 0.115]) {
    paBox(k, m, 0.64, 0.03, 0.02, _ink, 0, y, 0.012);
  }
  for (final x in [-0.305, 0.305]) {
    paBox(k, m, 0.03, 0.20, 0.02, _ink, x, 0, 0.012);
  }
  // The hooks, the gun on them, its cable.
  for (final x in [-0.035, 0.075]) {
    k.box(0.024, 0.02, 0.105, _steel, x, 0.56, flat + 0.0525);
    k.box(0.024, 0.03, 0.012, _steel, x, 0.585, flat + 0.099);
  }
  k.movable(
    'gun',
    Movable(gunRest.clone(), info: const {'part': 'gun', 'hold': 'twoHands'}),
  );
  k.movable(
    'pump',
    Movable(
      gunRest + Vector3(0.28, -0.014, 0),
      slide: Vector3(-0.06, 0, 0),
      parent: 'gun',
      // (A ride's part, so its slide goes with what a game is told.)
      info: const {
        'part': 'pump',
        'slide': [-0.06, 0, 0],
      },
    ),
  );
  _pumpGun(k, Matrix4.translation(gunRest), _gunToy, 'gun', 'pump');
  final from = Vector3(-0.24, 0.30, 0.24), to = Vector3(-0.37, 0.505, 0.39);
  final d = Vector3(to.x - from.x, 0, to.z - from.z);
  final len = d.length;
  d.normalize();
  k.movable(
    'cable',
    Movable(
      from.clone(),
      info: {
        'part': 'cable',
        'to': 'gun',
        'plug': [to.x - gunRest.x, to.y - gunRest.y, to.z - gunRest.z],
        'length': 1.6,
      },
    ),
  );
  k.mesh(
    paTube(
      [
        for (final (t, y) in const [
          (0.0, 0.30),
          (0.25, 0.19),
          (0.42, 0.09),
          (0.62, 0.05),
          (0.82, 0.10),
          (0.95, 0.26),
          (1.0, 0.40),
          (1.0, 0.505),
        ])
          Vector3(from.x + d.x * len * t, y, from.z + d.z * len * t),
      ],
      0.011,
      Vector3(d.z, 0, -d.x),
      sides: 6,
    ),
    _ink,
    group: 'cable',
  );
  // (Its grommet on the pedestal's face.)
  paDrum(
    k,
    paFrame(
      Vector3(-0.2221, 0.30, 0.2221),
      Vector3(d.z, 0, -d.x),
      Vector3(-math.sqrt1_2, 0, math.sqrt1_2),
      Vector3(0, -1, 0),
    ),
    0.022,
    0,
    0.012,
    _steel,
  );
}

// ================================================================= claw

const _clFrame = 0xFFF27A6A, _clTrim = 0xFFF28A2A, _clSteel = 0xFFD8DCE0;
const _clFloor = 0xFF2A2A30;

/// The plush prizes' colours.
const _plush = [
  0xFFFFD84A,
  0xFFFF7AB8,
  0xFF6AC8FF,
  0xFF8AE06A,
  0xFFFF9A4A,
  0xFFB48CE8,
  0xFFF4F0E4,
];

/// The big glass claw machine (0.84 × 0.80 m, 1.96 m on castors): four
/// posts from the floor to the top, LED strips (`ac_led_party`) up the
/// front two; a lower cabinet with its front and side art
/// (`ac_clg_front`, `ac_clg_side`), the control box (stick, button, coin
/// slot) and the prize door; the glass box with an inner door frame, lit
/// strips in its back corners, the gantry and the claw (the `claw` part:
/// `travel` is where its middle may go), plush prizes round the chute;
/// the top box with the lit marquee (`ac_clg_marquee`).
void _clawGlass(ShapeKit k, String s) {
  const hx = 0.42, hz = 0.36, y0 = 0.08, y1 = 0.80, y2 = 1.62, y3 = 1.96;
  // The posts, the castors.
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      _pb(
        k,
        0.05,
        y3 - y0,
        0.05,
        _clFrame,
        sx * (hx - 0.025),
        (y0 + y3) / 2,
        sz * (hz - 0.025),
        'enamel',
      );
      k.box(0.05, 0.02, 0.06, _steel, sx * (hx - 0.07), 0.07, sz * (hz - 0.07));
      paDrum(
        k,
        Matrix4.translation(
              Vector3(sx * (hx - 0.07) - 0.015, 0.03, sz * (hz - 0.07)),
            ) *
            Matrix4.rotationZ(-math.pi / 2),
        0.03,
        0,
        0.03,
        _rubber,
        bottom: true,
      );
    }
  }
  // The lower cabinet, its art, the prize door.
  _pb(k, 0.82, y1 - y0, 2 * hz - 0.02, _clFrame, 0, (y0 + y1) / 2, 0, 'enamel');
  _plate(k, _front(0, 0.44, hz - 0.01), 'ac_clg_front_$s', 0.72, 0.64);
  for (final sx in [-1.0, 1.0]) {
    _plate(
      k,
      Matrix4.translation(Vector3(sx * (hx - 0.01), 0.44, 0)) *
          Matrix4.rotationY(sx * math.pi / 2),
      'ac_clg_side_$s',
      0.60,
      0.64,
    );
  }
  k.box(0.20, 0.16, 0.012, _clFloor, -0.20, 0.24, hz - 0.01 + 0.014);
  k.box(0.16, 0.012, 0.006, _clSteel, -0.20, 0.30, hz - 0.01 + 0.023);
  // The control box: stick, button, the coin plate, a padlock.
  const bx = 0.17, bz = hz - 0.01 + 0.008 + 0.06;
  _pb(k, 0.26, 0.26, 0.12, _clTrim, bx, 0.60, bz, 'enamel');
  k.box(0.22, 0.004, 0.09, _clFloor, bx, 0.734, bz);
  final deck = Matrix4.translation(Vector3(bx, 0.736, bz));
  paDrum(
    k,
    deck * Matrix4.translation(Vector3(-0.06, 0, 0)),
    0.007,
    0,
    0.06,
    _chrome,
  );
  paBall(
    k,
    deck * Matrix4.translation(Vector3(-0.06, 0, 0)),
    0.02,
    0.078,
    _ink,
  );
  paDrum(
    k,
    deck * Matrix4.translation(Vector3(0.05, 0, 0)),
    0.022,
    0,
    0.012,
    0xFFFF8A2A,
    group: 'glow',
  );
  final bf = _front(bx, 0.60, bz + 0.06);
  paBox(k, bf, 0.07, 0.13, 0.008, _clSteel, 0.05, 0.02, 0.006);
  paBox(k, bf, 0.008, 0.045, 0.004, _ink, 0.05, 0.05, 0.012);
  paBox(k, bf, 0.04, 0.026, 0.006, _ink, 0.05, -0.02, 0.013);
  paBox(k, bf, 0.035, 0.045, 0.014, _chrome, -0.07, -0.06, 0.009);
  // The glass box: its floor, the glass, the inner door frame.
  k.box(0.74, 0.012, 2 * hz - 0.10, _clFloor, 0, y1 + 0.006, 0);
  const gy = (y1 + y2) / 2, gh = y2 - y1 - 0.004;
  _pane(k, 0.74, gh, 0, gy, hz - 0.04, 0);
  _pane(k, 0.74, gh, 0, gy, -(hz - 0.012), math.pi);
  for (final sx in [-1.0, 1.0]) {
    _pane(k, 2 * hz - 0.10, gh, sx * (hx - 0.012), gy, 0, sx * math.pi / 2);
  }
  for (final sx in [-1.0, 1.0]) {
    _pb(
      k,
      0.045,
      gh - 0.09,
      0.02,
      _clTrim,
      sx * 0.3475,
      gy,
      hz - 0.012,
      'enamel',
    );
  }
  for (final sy in [-1.0, 1.0]) {
    _pb(
      k,
      0.74,
      0.045,
      0.02,
      _clTrim,
      0,
      gy + sy * (gh / 2 - 0.0225),
      hz - 0.012,
      'enamel',
    );
  }
  // The LED strips: up the front posts, and in the box's back corners.
  for (final sx in [-1.0, 1.0]) {
    paBox(
      k,
      _front(sx * (hx - 0.025), (y0 + y3) / 2 + 0.02, hz),
      0.016,
      1.76,
      0.004,
      _white,
      0,
      0,
      0.004,
      group: 'glow',
      tex: 'ac_led_party',
      map: const TexMap(0.016, 0.128, u0: -0.008),
    );
    paBox(
      k,
      _front(sx * 0.33, gy, -(hz - 0.03)),
      0.016,
      gh - 0.06,
      0.004,
      _white,
      0,
      0,
      0.004,
      group: 'glow',
      tex: 'ac_led_mint',
      map: const TexMap(0.016, 0.128, u0: -0.008),
    );
  }
  // The gantry, the claw.
  for (final sz in [-1.0, 1.0]) {
    _pb(k, 0.72, 0.025, 0.025, _clSteel, 0, 1.575, sz * 0.27, 'silver_chrome');
  }
  const cx = 0.10, cz = 0.04;
  _pb(k, 0.035, 0.03, 0.515, _clSteel, cx, 1.545, 0, 'silver_chrome');
  k.movable(
    'claw',
    Movable(
      Vector3(cx, 1.528, cz),
      info: const {
        'part': 'claw',
        'travel': [-0.26, -0.20, 0.26, 0.20],
        'drop': 0.38,
      },
    ),
  );
  k.box(0.07, 0.05, 0.07, _clFloor, cx, 1.503, cz, group: 'claw');
  k.box(0.008, 0.25, 0.008, _ink, cx, 1.353, cz, group: 'claw');
  k.cyl(0.035, 0.05, _clSteel, cx, 1.178, cz, group: 'claw', segments: 8);
  for (var i = 0; i < 3; i++) {
    final a = i * 2 * math.pi / 3;
    final c = math.cos(a), sn = math.sin(a);
    k.box(
      0.012,
      0.10,
      0.012,
      _clSteel,
      cx + c * 0.052,
      1.145,
      cz - sn * 0.052,
      group: 'claw',
      turnY: a,
      turnZ: 0.6,
    );
    k.box(
      0.012,
      0.07,
      0.009,
      _clSteel,
      cx + c * 0.077,
      1.075,
      cz - sn * 0.077,
      group: 'claw',
      turnY: a,
      turnZ: -0.35,
    );
  }
  // The chute in the front left corner, and the prizes.
  const qx = -0.24, qz = 0.19;
  k.box(0.22, 0.004, 0.22, 0xFF0D0D0D, qx, y1 + 0.014, qz);
  for (final sg in [-1.0, 1.0]) {
    k.box(
      0.22,
      0.14,
      0.006,
      0xFFE4F0F4,
      qx,
      y1 + 0.084,
      qz + sg * 0.113,
      group: 'clear',
    );
    k.box(
      0.006,
      0.14,
      0.22,
      0xFFE4F0F4,
      qx + sg * 0.113,
      y1 + 0.084,
      qz,
      group: 'clear',
    );
  }
  var n = 0;
  const r = 0.068, step = 2 * r + 0.006;
  for (var layer = 0; layer < 2; layer++) {
    final per = layer == 0 ? 5 : 4;
    for (var ix = 0; ix < per; ix++) {
      for (var iz = 0; iz < per - 1; iz++) {
        final x = (ix - (per - 1) / 2) * step;
        final z = (iz - (per - 2) / 2) * step - 0.02;
        if (x < qx + 0.19 && z > qz - 0.19) continue;
        n++;
        if (layer == 1 && (n * 7) % 5 == 0) continue;
        final y = y1 + 0.013 + r + layer * r * 1.46;
        final at = Matrix4.translation(Vector3(x, y, z));
        final col = _plush[(n * 3 + layer) % _plush.length];
        paBall(k, at, r, 0, col, sides: 6);
        if (layer == 1 || (ix + iz).isOdd) {
          // (Ears, touching the head, never into a neighbour.)
          for (final e in [-1.0, 1.0]) {
            final dir = Vector3(e * 0.45, 0.85, 0.28)..normalize();
            paBall(
              k,
              at * Matrix4.translation(dir * (r + 0.021)),
              0.02,
              0,
              shade(col, 0.82),
              sides: 5,
            );
          }
        }
      }
    }
  }
  // The top box, the marquee.
  _pb(k, 0.82, y3 - y2, 2 * hz - 0.02, _clFrame, 0, (y2 + y3) / 2, 0, 'enamel');
  _plate(
    k,
    _front(0, (y2 + y3) / 2, hz - 0.01),
    'ac_clg_marquee_$s',
    0.72,
    0.28,
    group: 'glow',
  );
}

/// The big claw's blank lower-panel art ([w]×[h]): cream, with a few
/// plain discs and two slanting bands in the party colours (shapes only).
Uint32List clawPanelArt(int w, int h, int seed) {
  final a = Art(w, h, seed);
  a.fill(0xFFF4ECD8);
  a.poly([
    (0, h * 0.75),
    (w * 1.0, h * 0.30),
    (w * 1.0, h * 0.42),
    (0, h * 0.87),
  ], 0xFFFFD84A);
  a.poly([
    (0, h * 0.90),
    (w * 1.0, h * 0.50),
    (w * 1.0, h * 0.56),
    (0, h * 0.96),
  ], 0xFFB48CE8);
  for (final (x, y, r, c) in [
    (0.20, 0.25, 0.13, 0xFFE8483A),
    (0.72, 0.18, 0.09, 0xFF2E4EB8),
    (0.50, 0.62, 0.10, 0xFFE8483A),
    (0.86, 0.80, 0.07, 0xFF2E4EB8),
    (0.12, 0.66, 0.06, 0xFFFF9A4A),
  ]) {
    a.disc(w * x, h * y, w * r, w * r, c);
    a.set(
      (w * x - w * r * 0.4).round(),
      (h * y - w * r * 0.4).round(),
      0xFFFFFFFF,
    );
  }
  return a.px;
}

// ======================================================== wide upright

const _uwBodyC = 0xFF24408A, _uwTrim = 0xFFF2C21A;

/// The wide upright's side (z, y).
const _uwBody = <Pt>[
  (-0.44, 0),
  (0.30, 0),
  (0.30, 0.80),
  (0.47, 0.84),
  (0.47, 0.92),
  (0.22, 1.00),
  (0.10, 1.60),
  (0.21, 1.64),
  (0.25, 1.90),
  (-0.44, 1.90),
];
final _uwSide = _grow(_uwBody, 0.012);

/// The wide upright (0.90 × 0.93 m, 1.91 m): a two-player cabinet in a
/// coloured laminate with bright edge trim: a big screen (`ac_uw_screen`,
/// attract `ac_uw_attract`), a control deck (`ac_uw_panel`) with a stick
/// and six buttons a player, two coin doors, a speaker grille, the lit
/// marquee (`ac_uw_marquee`), side art (`ac_uw_side`).
void _uprightWide(ShapeKit k, String s) {
  const lam = PaStyle(_uwBodyC, tex: 'worn', map: kgGrain);
  paPrism(k, _uwBody, -0.43, 0.43, edge: (_) => lam);
  for (final sx in [-1.0, 1.0]) {
    paPrism(
      k,
      _uwSide,
      sx * 0.43,
      sx * 0.448,
      edge: (_) => const PaStyle(_uwTrim),
      cap0: const PaStyle(_black),
      cap1: PaStyle(_white, tex: 'ac_uw_side_$s'),
      uvBox: _box(_uwSide),
    );
  }
  k.box(0.82, 0.14, 0.012, 0xFF3A3642, 0, 0.085, 0.308);
  for (final x in [-0.21, 0.21]) {
    _coinDoor(k, _front(x, 0.40, 0.30), w: 0.24, h: 0.28);
  }
  // The speaker grille.
  k.box(0.70, 0.11, 0.010, _ink, 0, 0.70, 0.307);
  for (var i = 0; i < 4; i++) {
    k.box(0.66, 0.008, 0.004, _steel, 0, 0.664 + i * 0.024, 0.316);
  }
  // The control deck.
  final p = paOnFace(_uwBody[4], _uwBody[5], hint: (0, 1));
  _plate(k, p, 'ac_uw_panel_$s', 0.84, 0.25);
  final top = p * Matrix4.translation(Vector3(0, 0, 0.008));
  for (final (px, cols) in [
    (-0.21, [_red, _red, _red]),
    (0.21, [_blue, _blue, _blue]),
  ]) {
    final at =
        top *
        Matrix4.translation(Vector3(px - 0.12, 0, 0)) *
        paTurnX(math.pi / 2);
    paDrum(k, at, 0.028, 0, 0.004, _ink);
    paDrum(k, at, 0.007, 0.004, 0.058, _chrome);
    paBall(k, at, 0.022, 0.080, cols.first);
    for (var r = 0; r < 2; r++) {
      for (var c = 0; c < 3; c++) {
        _button(
          k,
          top,
          px - 0.02 + c * 0.05,
          -0.035 + r * 0.05 + c * 0.008,
          r == 0 ? cols[c] : _yellow,
        );
      }
    }
  }
  _button(k, top, -0.02, 0.08, _white, r: 0.012);
  _button(k, top, 0.02, 0.08, _white, r: 0.012);
  _screenA(
    k,
    paOnFace(_uwBody[5], _uwBody[6], hint: (1, 0)),
    'ac_uw',
    s,
    0.62,
    0.465,
    y: 0.005,
    bx: 0.40,
    y0: -0.29,
    y1: 0.29,
    depth: 0.035,
  );
  final m = paOnFace(_uwBody[7], _uwBody[8], hint: (1, 0));
  _plate(k, m, 'ac_uw_marquee_$s', 0.78, 0.18, group: 'glow');
  for (final y in [-0.11, 0.11]) {
    paBox(k, m, 0.84, 0.035, 0.02, _ink, 0, y, 0.012);
  }
  for (final x in [-0.405, 0.405]) {
    paBox(k, m, 0.03, 0.185, 0.02, _ink, x, 0, 0.012);
  }
}

// ============================================================ off-road

const _orShell = 0xFFE8742A, _orTrim = 0xFF2A2436, _orPad = 0xFFD8B46A;

/// Where the seat unit's middle is (z).
const _orSeat = -0.42;

/// The off-road driver's cabinet (z, y), on the floor: the pedal bay, the dash (its
/// front square to the column), the screen leaning back under the hood,
/// the marquee's face.
const _orBody = <Pt>[
  (0.50, 0),
  (0.98, 0),
  (0.98, 1.95),
  (0.44, 1.95),
  (0.40, 1.68),
  (0.60, 1.62),
  (0.56, 1.04),
  (0.36, 0.98),
  (0.3009, 0.8421),
  (0.50, 0.78),
];
final _orSide = _grow(_orBody, 0.012);

/// The seat's back (z, y), leaning back.
const _orBack = <Pt>[
  (_orSeat - 0.22, 0.58),
  (_orSeat - 0.14, 0.58),
  (_orSeat - 0.25, 1.36),
  (_orSeat - 0.33, 1.36),
];

/// The off-road driver (0.74 × 1.96 m on a low plinth, 1.96 m): an
/// upright cabinet in the colourway (side art `ac_or_side`) with the
/// screen (`ac_or_screen`, attract `ac_or_attract`), the lit marquee
/// (`ac_or_marquee`), a dash with the wheel (the `wheel` part), a
/// shifter and a start button, pedals in its foot ([_driverCab]), four
/// round lamps on a bar on its roof and a grab rail each side; and a
/// separate seat on a box: a tall moulded back with a ladder of padded
/// ribs between two bolsters, under a thick roll bent over the top, its
/// rear a striped panel with a grab handle.
/// A sit-down driver's cabinet on its plinth (0.74 m wide, z -0.98 to
/// 0.98, 1.95 m; slot [slot], colours [body] and [trim]): the screen
/// (`<slot>_screen`, attract `<slot>_attract`), the lit marquee
/// (`<slot>_marquee`), side art (`<slot>_side`), a dash with the wheel
/// (the `wheel` part), a shifter and a start button, pedals in its foot.
/// The seat is the machine's own, on the plinth round z [_orSeat].
void _driverCab(ShapeKit k, String s, String slot, int body, int trim) {
  final shell = PaStyle(body, tex: 'worn', map: kgGrain);
  // (The plinth under the seat and the pedals, in three: a long top
  // sorts badly against what stands on it.)
  for (var i = 0; i < 3; i++) {
    k.box(
      0.74,
      0.10,
      1.48 / 3,
      trim,
      0,
      0.05,
      -0.98 + 1.48 / 3 * (i + 0.5),
      tex: 'worn',
      map: kgGrain,
    );
  }
  paPrism(k, _orBody, -0.33, 0.33, edge: (i) => i >= 3 ? _worn : shell);
  for (final sx in [-1.0, 1.0]) {
    paPrism(
      k,
      _orSide,
      sx * 0.33,
      sx * 0.345,
      edge: (_) => PaStyle(trim),
      cap0: const PaStyle(_black),
      cap1: PaStyle(_white, tex: '${slot}_side_$s'),
      uvBox: _box(_orSide),
    );
  }
  _screenA(
    k,
    paOnFace(_orBody[6], _orBody[5], hint: (-1, 0)),
    slot,
    s,
    0.46,
    0.345,
    y: 0.0,
    bx: 0.30,
    y0: -0.25,
    y1: 0.25,
  );
  final m = paOnFace(_orBody[4], _orBody[3], hint: (-1, 0));
  _plate(k, m, '${slot}_marquee_$s', 0.60, 0.21, group: 'glow');
  // The dash: the wheel, the shifter, the start button.
  final face = paOnFace(_orBody[7], _orBody[8], hint: (-1, 0));
  _steer(k, 'wheel', face.transform3(Vector3(0, 0, 0.13)), _col, r: 0.16);
  final dt = paOnFace(_orBody[6], _orBody[7], hint: (0, 1));
  paBox(k, dt, 0.10, 0.12, 0.03, _ink, 0.22, 0.0, 0.017);
  final st =
      dt * Matrix4.translation(Vector3(0.22, 0, 0.032)) * paTurnX(math.pi / 2);
  paDrum(k, st, 0.008, 0, 0.07, _chrome);
  paBall(k, st, 0.022, 0.09, _ink);
  _button(
    k,
    dt * Matrix4.translation(Vector3(0, 0, 0.002)),
    -0.24,
    0.02,
    0xFF4AD86A,
    r: 0.022,
  );
  // The pedals on their wedge.
  paPrism(
    k,
    const [(0.36, 0.10), (0.50, 0.10), (0.50, 0.205)],
    -0.20,
    0.20,
    edge: (_) => const PaStyle(_black),
    cap0: const PaStyle(_black),
    cap1: const PaStyle(_black),
  );
  _pedals(k, (0.36, 0.10), (0.485, 0.194), 0);
}

void _offroad(ShapeKit k, String s) {
  _driverCab(k, s, 'ac_or', _orShell, _orTrim);
  // The lamp bar on the roof: four round lamps.
  k.box(0.60, 0.03, 0.04, _ink, 0, 1.965, 0.56);
  for (final x in [-0.225, -0.075, 0.075, 0.225]) {
    final at =
        Matrix4.translation(Vector3(x, 2.05, 0.60)) *
        Matrix4.rotationX(-math.pi / 2);
    paDrum(k, at, 0.066, 0, 0.09, _ink, sides: 10, bottom: true);
    paDrum(k, at, 0.054, 0.092, 0.096, 0xFFFFF0B0, sides: 10, group: 'glow');
  }
  // A grab rail each side, from the cabinet down to the plinth.
  for (final x in [-0.335, 0.335]) {
    k.mesh(
      paTube(
        [
          Vector3(x, 0.10, -0.12),
          Vector3(x, 0.40, -0.06),
          Vector3(x, 0.60, 0.26),
          Vector3(x, 0.68, 0.465),
        ],
        0.02,
        Vector3(1, 0, 0),
      ),
      _chrome,
    );
  }
  // The seat: its box, the cushion, the back.
  k.box(
    0.46,
    0.36,
    0.50,
    _orShell,
    0,
    0.28,
    _orSeat,
    tex: 'worn',
    map: kgGrain,
  );
  _pb(k, 0.50, 0.12, 0.52, _rubber, 0, 0.52, _orSeat + 0.02, 'rubber');
  const rub = PaStyle(_rubber, tex: 'worn', map: kgGrain);
  paPrism(k, _orBack, -0.25, 0.25, edge: (_) => rub, cap0: rub, cap1: rub);
  final b = paOnFace(_orBack[1], _orBack[2], hint: (1, 0));
  for (var i = 0; i < 6; i++) {
    paBox(
      k,
      b,
      0.21,
      0.085,
      0.035,
      _orPad,
      0,
      -0.30 + i * 0.105,
      0.0195,
      tex: photoTexId('leather'),
      map: const TexMap(0.4, 0.4),
    );
  }
  for (final sx in [-1.0, 1.0]) {
    paBox(
      k,
      b,
      0.11,
      0.70,
      0.06,
      _rubber,
      sx * 0.185,
      -0.02,
      0.032,
      tex: 'worn',
      map: kgGrain,
    );
    for (final gx in [-0.02, 0.02]) {
      paBox(k, b, 0.012, 0.60, 0.004, _ink, sx * 0.185 + gx, -0.02, 0.066);
    }
  }
  // The back's rear: a panel of the shell's colour, two stripes, a grab
  // handle.
  final rb = paOnFace(_orBack[0], _orBack[3], hint: (-1, 0));
  paBox(
    k,
    rb,
    0.40,
    0.56,
    0.012,
    _orShell,
    0,
    0.0,
    0.008,
    tex: 'worn',
    map: kgGrain,
  );
  for (final y in [-0.10, 0.02]) {
    paBox(k, rb, 0.40, 0.04, 0.004, _orPad, 0, y, 0.018);
  }
  k.mesh(
    paTube(
      [
        for (final (x, z) in [
          (-0.11, 0.002),
          (-0.11, 0.055),
          (0.11, 0.055),
          (0.11, 0.002),
        ])
          rb.transform3(Vector3(x, 0.335, z)),
      ],
      0.012,
      Vector3(0, 1, 0),
      sides: 6,
    ),
    _chrome,
  );
  // The roll over the top.
  final up = Vector3(b.entry(0, 2), b.entry(1, 2), b.entry(2, 2));
  k.mesh(
    paTube(
      [
        for (var i = 0; i <= 10; i++)
          () {
            final a = math.pi * i / 10;
            return b.transform3(
              Vector3(-0.185 * math.cos(a), 0.334 + 0.11 * math.sin(a), 0.068),
            );
          }(),
      ],
      0.06,
      up,
    ),
    _rubber,
    tex: 'worn',
    map: const TexMap.mesh(),
  );
}

// ============================================================ the list

/// A cabinet's art slots, blank, under [p] (`ac_gun`...): its screen,
/// attract screen and cracked glass ([sw]×[sh]), its marquee ([mw]×[mh])
/// and maybe its panel and side.
Map<String, RoomTexture> _slots(
  String p,
  String s, {
  required (int, int) screen,
  required (int, int) marquee,
  (int, int)? panel,
  (int, int, int)? side,
}) => {
  '${p}_screen_$s': RoomTexture.drawn(
    '${p}_screen_$s',
    screen.$1,
    screen.$2,
    () => blankScreenArt(screen.$1, screen.$2),
  ),
  '${p}_attract_$s': RoomTexture.drawn(
    '${p}_attract_$s',
    screen.$1,
    screen.$2,
    () => blankAttractArt(screen.$1, screen.$2),
  ),
  '${p}_broken_$s': RoomTexture.drawn(
    '${p}_broken_$s',
    screen.$1,
    screen.$2,
    () => brokenScreenArt(screen.$1, screen.$2),
  ),
  '${p}_marquee_$s': RoomTexture.drawn(
    '${p}_marquee_$s',
    marquee.$1,
    marquee.$2,
    () => blankMarqueeArt(marquee.$1, marquee.$2),
  ),
  if (panel != null)
    '${p}_panel_$s': RoomTexture.drawn(
      '${p}_panel_$s',
      panel.$1,
      panel.$2,
      () => blankPanelArt(panel.$1, panel.$2),
    ),
  if (side != null)
    '${p}_side_$s': RoomTexture.drawn(
      '${p}_side_$s',
      side.$1,
      side.$2,
      () => blankSideArt(side.$1, side.$2, base: side.$3),
    ),
};

final _floorTextures = <String, RoomTexture>{
  'ac_atm_sign': RoomTexture.drawn('ac_atm_sign', 48, 9, atmSignArt),
  'ac_atm_screen_blank': RoomTexture.drawn(
    'ac_atm_screen_blank',
    24,
    18,
    () => blankScreenArt(24, 18),
  ),
  'ac_atm_broken_blank': RoomTexture.drawn(
    'ac_atm_broken_blank',
    24,
    18,
    () => brokenScreenArt(24, 18),
  ),
  'ac_chg_plate': RoomTexture.drawn('ac_chg_plate', 54, 20, chgPlateArt),
  'ac_brick': RoomTexture.drawn('ac_brick', 64, 48, brickArt),
  'ac_led_mint': RoomTexture.drawn(
    'ac_led_mint',
    4,
    32,
    () => ledStripArt(4, 32, const [0xFF8AFFC8, 0xFFFF8AD8]),
  ),
  for (final s in arcadeArtSets) ...{
    ..._slots(
      'ac_gun',
      s,
      screen: (36, 27),
      marquee: (48, 16),
      panel: (50, 18),
      side: (34, 52, _gunBody),
    ),
    ..._slots(
      'ac_uw',
      s,
      screen: (48, 36),
      marquee: (64, 15),
      panel: (68, 20),
      side: (38, 78, _uwBodyC),
    ),
    ..._slots(
      'ac_or',
      s,
      screen: (36, 27),
      marquee: (48, 17),
      side: (30, 78, _orShell),
    ),
    'ac_clg_marquee_$s': RoomTexture.drawn(
      'ac_clg_marquee_$s',
      72,
      28,
      () => blankMarqueeArt(72, 28),
    ),
    'ac_clg_front_$s': RoomTexture.drawn(
      'ac_clg_front_$s',
      54,
      48,
      () => clawPanelArt(54, 48, 89),
    ),
    'ac_clg_side_$s': RoomTexture.drawn(
      'ac_clg_side_$s',
      45,
      48,
      () => clawPanelArt(45, 48, 97),
    ),
  },
};

const _cabLight = LightTag(0, 1.3, 0.45, colour: 0xFF6A88E0, range: 3);

final _floorObjects = <RoomObjectType>[
  RoomObjectType(
    'acAtm',
    'Cash machine',
    'Arcade',
    1,
    2,
    1.48,
    _atm,
    tags: const RoomTags(
      light: LightTag(0, 1.15, 0.45, colour: 0xFF8AB8FF, range: 1.5),
    ),
  ),
  RoomObjectType(
    'acBillChanger',
    'Bill changer',
    'Arcade',
    2,
    1,
    1.16,
    _billChanger,
    tags: const RoomTags(
      light: LightTag(0.17, 0.97, 0.35, colour: 0xFF6AE08A, range: 0.8),
    ),
  ),
  RoomObjectType(
    'acTrayBin',
    'Bin with a tray top',
    'Arcade',
    2,
    2,
    1.07,
    _trayBin,
    tags: const RoomTags(surfaceTop: 1.02),
  ),
  RoomObjectType(
    'acBrickPillar',
    'Brick pillar',
    'Arcade',
    2,
    2,
    1.66,
    _brickPillar,
  ),
  for (final s in arcadeArtSets) ...[
    RoomObjectType(
      'acGunPlain${_cap(s)}',
      'Arcade light-gun cabinet: $s',
      'Arcade',
      2,
      2,
      1.92,
      (k) => _gunCabinet(k, s),
      tags: const RoomTags(light: _cabLight, sound: 'arcade', swap: 'attract'),
    ),
    RoomObjectType(
      'acClawGlass${_cap(s)}',
      'Claw machine, big glass: $s',
      'Arcade',
      2,
      2,
      1.96,
      (k) => _clawGlass(k, s),
      tags: const RoomTags(
        light: LightTag(0, 1.5, 0, colour: 0xFFFFE8C8, range: 2.5),
        sound: 'arcade',
      ),
    ),
    RoomObjectType(
      'acUprightWide${_cap(s)}',
      'Arcade wide upright: $s',
      'Arcade',
      2,
      2,
      1.92,
      (k) => _uprightWide(k, s),
      tags: const RoomTags(light: _cabLight, sound: 'arcade', swap: 'attract'),
    ),
    RoomObjectType(
      'acOffroad${_cap(s)}',
      'Arcade off-road driver: $s',
      'Arcade',
      2,
      4,
      2.12,
      (k) => _offroad(k, s),
      tags: const RoomTags(
        light: LightTag(0, 1.33, 0.40, colour: 0xFF6A88E0, range: 3),
        seats: [SeatSpot(0, 0.60, _orSeat + 0.04)],
        sound: 'arcade',
        swap: 'attract',
      ),
    ),
  ],
];

RoomColourway _acWay(
  String id,
  String label, {
  int? body,
  int? trim,
  int? accent,
  int? fabric,
  int? metal,
  bool muted = false,
}) => RoomColourway(
  id,
  label,
  colours: {
    'body': ?body,
    'trim': ?trim,
    'accent': ?accent,
    'fabric': ?fabric,
    'metal': ?metal,
  },
  muted: muted,
);

final _floorSlots = <String, List<ColourSlot>>{
  'acAtm': const [
    ColourSlot('body', [_atmBody, _atmDeep]),
    ColourSlot('trim', [_atmBase]),
  ],
  'acBillChanger': const [
    ColourSlot('body', [_chgBody, _chgDoor]),
    ColourSlot('metal', [_chgSteel]),
  ],
  'acTrayBin': const [
    ColourSlot('body', [_binWood]),
    ColourSlot('metal', [_binSteel]),
  ],
  'acBrickPillar': const [
    ColourSlot('body', [_brick], textures: {'ac_brick'}),
    ColourSlot('trim', [_capStone]),
  ],
  for (final s in arcadeArtSets) ...{
    'acGunPlain${_cap(s)}': [
      ColourSlot('body', const [_gunBody], textures: {'ac_gun_side_$s'}),
      const ColourSlot('trim', [_gunTrim]),
      const ColourSlot('accent', [_gunToy]),
    ],
    'acClawGlass${_cap(s)}': const [
      ColourSlot('body', [_clFrame]),
      ColourSlot('trim', [_clTrim]),
      ColourSlot('metal', [_clSteel]),
    ],
    'acUprightWide${_cap(s)}': [
      ColourSlot('body', const [_uwBodyC], textures: {'ac_uw_side_$s'}),
      const ColourSlot('trim', [_uwTrim]),
    ],
    'acOffroad${_cap(s)}': [
      ColourSlot('body', const [_orShell], textures: {'ac_or_side_$s'}),
      const ColourSlot('trim', [_orTrim]),
      const ColourSlot('fabric', [_orPad]),
    ],
  },
};

final _floorWays = <String, List<RoomColourway>>{
  'acAtm': [
    _acWay('tealCream', 'Teal on cream', body: 0xFF1E8C8A, trim: 0xFFF4ECD2),
    _acWay('pinkNavy', 'Pink on navy', body: 0xFFF07AA8, trim: 0xFF1E2A5A),
    _acWay(
      'yellowBlack',
      'Yellow on black',
      body: 0xFFF2C21A,
      trim: 0xFF24242A,
    ),
    _acWay('putty', 'Putty', body: 0xFFCFC8B4, trim: 0xFF6A665E, muted: true),
  ],
  'acBillChanger': [
    _acWay('grapeGold', 'Grape and gold', body: 0xFF5B2E8A, metal: 0xFFD0A850),
    _acWay(
      'limeChrome',
      'Lime and chrome',
      body: 0xFFA8D83C,
      metal: 0xFFC4C8CE,
    ),
    _acWay(
      'coralSteel',
      'Coral and steel',
      body: 0xFFF0705A,
      metal: 0xFF8A8E96,
    ),
    _acWay('navy', 'Navy', body: 0xFF2A3A6A, metal: 0xFFC4C8CE, muted: true),
  ],
  'acTrayBin': [
    _acWay('mint', 'Mint and chrome', body: 0xFF8AE0C0, metal: 0xFFC8CCD2),
    _acWay(
      'tangerine',
      'Tangerine and chrome',
      body: 0xFFE8742A,
      metal: 0xFFC8CCD2,
    ),
    _acWay('blackGold', 'Black and gold', body: 0xFF24242A, metal: 0xFFD0B060),
    _acWay(
      'walnut',
      'Walnut',
      body: 0xFF6A4A36,
      metal: 0xFFB0B4BA,
      muted: true,
    ),
  ],
  'acBrickPillar': [
    _acWay(
      'lilac',
      'Lilac paint, cream cap',
      body: 0xFFB48CE8,
      trim: 0xFFF4ECD2,
    ),
    _acWay(
      'teal',
      'Teal glaze, yellow cap',
      body: 0xFF2E8A8E,
      trim: 0xFFF2C21A,
    ),
    _acWay(
      'whitewash',
      'Whitewash, slate cap',
      body: 0xFFE8E2D6,
      trim: 0xFF6A6E78,
    ),
    _acWay(
      'charcoal',
      'Charcoal',
      body: 0xFF4A464E,
      trim: 0xFF9A968E,
      muted: true,
    ),
  ],
  for (final s in arcadeArtSets) ...{
    'acGunPlain${_cap(s)}': [
      _acWay(
        'navyMagenta',
        'Navy, magenta gun',
        body: 0xFF1E2A5A,
        trim: 0xFFF2C21A,
        accent: 0xFFE83A9A,
      ),
      _acWay(
        'redLime',
        'Red, lime gun',
        body: 0xFFB82E3A,
        trim: 0xFF24242A,
        accent: 0xFFB4E04C,
      ),
      _acWay(
        'purpleOrange',
        'Purple, orange gun',
        body: 0xFF5B2E8A,
        trim: 0xFF8AE0C0,
        accent: 0xFFFF8A2A,
      ),
      _acWay(
        'greyBlue',
        'Grey, blue gun',
        body: 0xFF5A5E68,
        trim: 0xFF2A2A30,
        accent: 0xFF3A6EC8,
        muted: true,
      ),
    ],
    'acClawGlass${_cap(s)}': [
      _acWay(
        'yellowBlue',
        'Yellow and blue',
        body: 0xFFF6D43A,
        trim: 0xFF1E4AB8,
        metal: 0xFFD8DCE0,
      ),
      _acWay(
        'mintGrape',
        'Mint and grape',
        body: 0xFFB8F0D8,
        trim: 0xFF6A3EA8,
        metal: 0xFFF2A8D0,
      ),
      _acWay(
        'blackLime',
        'Black and lime',
        body: 0xFF24242A,
        trim: 0xFFB4E04C,
        metal: 0xFFD0B060,
      ),
      _acWay(
        'creamTeal',
        'Cream and teal',
        body: 0xFFE8E0CC,
        trim: 0xFF3A8A8E,
        metal: 0xFFC4C8CE,
        muted: true,
      ),
    ],
    'acUprightWide${_cap(s)}': [
      _acWay('redCream', 'Red, cream edge', body: 0xFFB82E3A, trim: 0xFFF4ECD2),
      _acWay(
        'purpleLime',
        'Purple, lime edge',
        body: 0xFF5B2E8A,
        trim: 0xFFB4E04C,
      ),
      _acWay('tealPink', 'Teal, pink edge', body: 0xFF1E6E78, trim: 0xFFF07AA8),
      _acWay(
        'walnut',
        'Walnut, black edge',
        body: 0xFF6A4A36,
        trim: 0xFF24242A,
        muted: true,
      ),
    ],
    'acOffroad${_cap(s)}': [
      _acWay(
        'limeGrape',
        'Lime, grape pads',
        body: 0xFFA8D83C,
        trim: 0xFF2A2436,
        fabric: 0xFF6A3EA8,
      ),
      _acWay(
        'blueYellow',
        'Blue, yellow pads',
        body: 0xFF2E4EB8,
        trim: 0xFF1A1A22,
        fabric: 0xFFF2C21A,
      ),
      _acWay(
        'pinkTeal',
        'Pink, teal pads',
        body: 0xFFF07AA8,
        trim: 0xFF2A2436,
        fabric: 0xFF1E8C8A,
      ),
      _acWay(
        'blackGrey',
        'Black, grey pads',
        body: 0xFF2E2A38,
        trim: 0xFF1A1A22,
        fabric: 0xFF6A6E78,
        muted: true,
      ),
    ],
  },
};

/// The new machines' colour slots and colourways (colourways.dart reads
/// them): the car machines have none (a car's paint is its own
/// colourway, a type each).
final arcadeSlots = <String, List<ColourSlot>>{
  for (final t in _racerObjects) t.id: const [],
  ..._floorSlots,
  ..._moreSlots,
};
final arcadeColourways = {..._floorWays, ..._moreWays};
