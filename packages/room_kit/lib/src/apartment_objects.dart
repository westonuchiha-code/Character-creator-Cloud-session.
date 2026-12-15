/// The apartment building's objects (Room Creator, the building
/// generator's): a front-loading washer and a dryer, a laundry basket, a
/// filing cabinet, a beige desktop computer with its CRT, keyboard and
/// mouse, a key board and a notice board for the office, a bank of
/// mailboxes for the hall, a toilet, a shower with its curtain, a basin
/// with a mirror, a kitchenette counter in two colourways and an office
/// chair.
///
/// After ROOM_STYLE.md and the world colour philosophy: hardware beiges
/// and putty with loud '90s accents (teal, pink, mustard). Blocks are
/// pushed a few mm into what they sit on, so the builder carves what is
/// inside; layers stand proud; crossing members differ in thickness and
/// no two faces share a plane (docs/MODEL_RULES.md).
library;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'kg_shapes.dart' show kgGrain;

const _ink = 0xFF1E1A2A, _paper = 0xFFF4EEDC, _chrome = 0xFFC8D0DA;
const _dark = 0xFF3A3642, _beige = 0xFFE2D6B4, _putty = 0xFFCFC2A0;
const _pink = 0xFFFF5AA8, _lime = 0xFF9CFF4A, _cyan = 0xFF38D8F0;
const _yellow = 0xFFFFD84A, _red = 0xFFE03A3A, _teal = 0xFF2EA8B0;
const _porcelain = 0xFFF0EADA, _brass = 0xFFE8B84A;
const _woodDark = 0xFF6A4428, _wood = 0xFF9A6A40;

void _worn(
  ShapeKit k,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z, {
  String group = 'body',
}) => k.box(w, h, d, c, x, y, z, tex: 'worn', map: kgGrain, group: group);

void _plastic(
  ShapeKit k,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z, {
  String group = 'body',
}) => k.box(w, h, d, c, x, y, z, tex: 'plastic', map: kgGrain, group: group);

// ----------------------------------------------------------------- laundry

/// A front-loader (washer or dryer): a body on feet, a top, the control
/// strip with a display, buttons and a knob, a round door (two crossing
/// chrome bars of different depths, a window, a glint) that swings open.
void _laundry(
  ShapeKit k, {
  required int body,
  required int top,
  required int panel,
  required int pop,
  required int glass,
  required int display,
  required bool dryer,
}) {
  for (final x in [-0.26, 0.26]) {
    for (final z in [-0.34, 0.14]) {
      k.box(0.05, 0.05, 0.05, _dark, x, 0.025, z);
    }
  }
  _worn(k, 0.62, 0.80, 0.58, body, 0, 0.44, -0.10);
  _worn(k, 0.64, 0.04, 0.60, top, 0, 0.855, -0.10);
  k.box(0.60, 0.10, 0.03, panel, 0, 0.77, 0.195);
  k.box(0.07, 0.06, 0.03, pop, 0.19, 0.77, 0.22);
  k.box(0.12, 0.04, 0.012, display, -0.02, 0.77, 0.214);
  for (final x in [0.07, 0.115]) {
    k.box(0.03, 0.03, 0.02, _paper, x, 0.77, 0.215);
  }
  if (dryer) {
    // (A lint vent low on the front.)
    for (var i = 0; i < 3; i++) {
      k.box(0.40, 0.015, 0.012, _dark, 0, 0.10 + i * 0.03, 0.193);
    }
  } else {
    // (The soap drawer, in the strip.)
    k.box(0.14, 0.07, 0.03, top, -0.20, 0.77, 0.222);
  }
  k.movable(
    'door',
    Movable(Vector3(-0.21, 0.42, 0.20), axis: Vector3(0, 1, 0), angle: -1.6),
  );
  k.box(0.42, 0.30, 0.03, _chrome, 0, 0.42, 0.215, group: 'door');
  k.box(0.30, 0.42, 0.04, _chrome, 0, 0.42, 0.225, group: 'door');
  k.box(0.24, 0.24, 0.02, glass, 0, 0.42, 0.247, group: 'door');
  k.box(0.06, 0.03, 0.008, 0xFFE8F4F8, -0.05, 0.48, 0.258, group: 'door');
  k.box(0.04, 0.10, 0.03, pop, 0.205, 0.42, 0.23, group: 'door');
}

/// A laundry basket: a lilac tub on a foot, a rim, handles, clothes
/// heaped on top.
void _basket(ShapeKit k) {
  const tub = 0xFFB89AE8, rim = 0xFF8C5CE8;
  k.box(0.40, 0.02, 0.28, rim, 0, 0.01, 0);
  _plastic(k, 0.44, 0.22, 0.32, tub, 0, 0.12, 0);
  k.box(0.46, 0.03, 0.34, rim, 0, 0.225, 0);
  for (final s in [-1.0, 1.0]) {
    k.box(0.03, 0.06, 0.12, rim, s * 0.232, 0.20, 0);
  }
  k.box(0.30, 0.06, 0.20, _cyan, -0.04, 0.26, 0.01);
  k.box(0.16, 0.05, 0.14, _pink, 0.10, 0.27, -0.04);
}

// ------------------------------------------------------------------ office

/// A filing cabinet: four drawers with handles and labels on a kick
/// base, a cap; the top drawer slides out.
void _filer(ShapeKit k) {
  const body = 0xFFC8BE9C, front = 0xFFD8CEAC;
  k.box(0.38, 0.04, 0.40, _dark, 0, 0.02, -0.02);
  _worn(k, 0.42, 1.28, 0.44, body, 0, 0.66, -0.02);
  _worn(k, 0.44, 0.03, 0.46, 0xFFB0A684, 0, 1.305, -0.02);
  for (var i = 0; i < 4; i++) {
    final y = 0.20 + i * 0.31;
    final g = i == 3 ? 'drawer' : 'body';
    _worn(k, 0.38, 0.27, 0.02, front, 0, y, 0.208, group: g);
    k.box(0.14, 0.03, 0.03, _chrome, 0, y + 0.05, 0.225, group: g);
    k.box(0.08, 0.04, 0.006, _paper, 0, y + 0.10, 0.219, group: g);
  }
  k.movable(
    'drawer',
    Movable(Vector3(0, 1.13, 0.21), slide: Vector3(0, 0, 0.32)),
  );
  k.box(0.36, 0.24, 0.39, 0xFF4A4452, 0, 1.13, -0.005, group: 'drawer');
}

/// A beige desktop computer: the case flat on the desk with a floppy
/// slot and a power LED, a CRT on a stand (its glowing screen with two
/// lines of text), a keyboard, a mouse on a pad, a pile of floppies.
void _computer(ShapeKit k) {
  _plastic(k, 0.46, 0.12, 0.34, _beige, -0.15, 0.06, -0.07);
  k.box(0.12, 0.012, 0.012, _ink, -0.02, 0.07, 0.103);
  k.box(0.02, 0.02, 0.01, _lime, -0.32, 0.06, 0.103, group: 'glow');
  _plastic(k, 0.20, 0.03, 0.18, _putty, -0.15, 0.13, -0.08);
  _plastic(k, 0.40, 0.34, 0.28, _beige, -0.15, 0.30, -0.07);
  _plastic(k, 0.28, 0.24, 0.05, _putty, -0.15, 0.29, -0.22);
  k.box(0.30, 0.22, 0.012, 0xFF1E4A3A, -0.15, 0.31, 0.074, group: 'glow');
  k.box(0.16, 0.015, 0.006, _lime, -0.20, 0.36, 0.081, group: 'glow');
  k.box(0.10, 0.015, 0.006, _lime, -0.23, 0.32, 0.081, group: 'glow');
  _plastic(k, 0.40, 0.03, 0.13, _beige, -0.15, 0.015, 0.17);
  k.box(0.34, 0.012, 0.03, _putty, -0.15, 0.034, 0.14);
  k.box(0.28, 0.012, 0.03, _putty, -0.18, 0.034, 0.19);
  k.box(0.05, 0.012, 0.03, _pink, -0.01, 0.034, 0.19);
  k.box(0.18, 0.006, 0.16, 0xFF8C5CE8, 0.17, 0.003, 0.15);
  _plastic(k, 0.06, 0.03, 0.09, _beige, 0.17, 0.019, 0.16);
  k.box(0.10, 0.02, 0.10, 0xFF3A6EC8, 0.30, 0.01, -0.12);
  k.box(0.10, 0.02, 0.10, _pink, 0.31, 0.029, -0.11);
  k.box(0.10, 0.02, 0.10, _yellow, 0.295, 0.048, -0.125);
}

/// A key board: a wooden board, a yellow KEYS plate, two rows of hooks,
/// coloured key tags with brass keys (two hooks empty).
void _keyBoard(ShapeKit k) {
  k.box(0.38, 0.30, 0.025, _wood, 0, 1.45, 0.0225);
  k.box(0.20, 0.06, 0.012, _yellow, 0, 1.565, 0.039);
  k.box(0.12, 0.015, 0.006, _ink, 0, 1.565, 0.046);
  const tags = [_pink, _cyan, _lime, 0, _yellow, 0, _red, 0xFF8C5CE8];
  var i = 0;
  for (final y in [1.50, 1.40]) {
    for (final x in [-0.12, -0.04, 0.04, 0.12]) {
      k.box(0.012, 0.012, 0.03, _chrome, x, y, 0.045);
      final c = tags[i++];
      if (c == 0) continue;
      k.box(0.035, 0.045, 0.006, c, x, y - 0.04, 0.052);
      k.box(0.01, 0.03, 0.004, _brass, x, y - 0.075, 0.052);
    }
  }
}

/// A notice board: cork in a wooden frame, notes pinned up (one with
/// lines of writing).
void _noticeBoard(ShapeKit k) {
  k.box(0.86, 0.56, 0.018, 0xFFC08A50, 0, 1.42, 0.021);
  for (final y in [1.70, 1.14]) {
    k.box(0.92, 0.04, 0.035, _woodDark, 0, y, 0.0275);
  }
  for (final x in [-0.44, 0.44]) {
    k.box(0.04, 0.53, 0.029, _woodDark, x, 1.42, 0.0255);
  }
  for (final (w, h, c, x, y) in const [
    (0.18, 0.22, _paper, -0.28, 1.50),
    (0.14, 0.14, _pink, -0.06, 1.56),
    (0.16, 0.12, _yellow, 0.14, 1.58),
    (0.20, 0.16, _cyan, 0.24, 1.32),
    (0.22, 0.18, _paper, -0.02, 1.30),
  ]) {
    k.box(w, h, 0.004, c, x, y, 0.034);
    k.box(0.02, 0.02, 0.012, _red, x, y + h / 2 - 0.025, 0.040);
  }
  for (final y in [1.33, 1.29, 1.25]) {
    k.box(0.16, 0.012, 0.004, _ink, -0.02, y, 0.037);
  }
}

/// A bank of 24 mailboxes (one a unit): a beige cabinet, a cap, three
/// rows of doors in the floors' colours, each with a keyhole.
void _mailboxes(ShapeKit k) {
  _worn(k, 1.20, 0.60, 0.20, _beige, 0, 1.20, 0.11);
  _worn(k, 1.24, 0.03, 0.22, _putty, 0, 1.51, 0.115);
  const rows = [(1.38, _pink), (1.20, _teal), (1.02, 0xFFE0B040)];
  for (final (y, c) in rows) {
    for (var i = 0; i < 8; i++) {
      final x = -0.5075 + i * 0.145;
      k.box(0.13, 0.16, 0.015, c, x, y, 0.2125);
      k.box(0.015, 0.015, 0.008, _ink, x + 0.04, y, 0.221);
    }
  }
}

/// A swivel office chair: a five-ish star base on casters (two crossing
/// bars of different thickness), a chrome column, a teal seat and back,
/// arms with pads.
void _officeChair(ShapeKit k) {
  k.box(0.52, 0.04, 0.06, _dark, 0, 0.06, 0);
  k.box(0.06, 0.05, 0.52, _dark, 0, 0.06, 0);
  for (final (x, z) in const [
    (0.23, 0.0),
    (-0.23, 0.0),
    (0.0, 0.23),
    (0.0, -0.23),
  ]) {
    k.box(0.05, 0.045, 0.05, _ink, x, 0.0225, z);
  }
  k.box(0.05, 0.36, 0.05, _chrome, 0, 0.26, 0);
  _worn(k, 0.48, 0.08, 0.46, _teal, 0, 0.47, 0.01);
  k.box(0.05, 0.12, 0.05, _chrome, 0, 0.55, -0.21);
  _worn(k, 0.44, 0.44, 0.07, _teal, 0, 0.78, -0.21);
  for (final s in [-1.0, 1.0]) {
    k.box(0.04, 0.18, 0.04, _dark, s * 0.215, 0.58, 0.0);
    k.box(0.06, 0.03, 0.22, _ink, s * 0.215, 0.68, 0.02);
  }
}

// ---------------------------------------------------------------- bathroom

/// A toilet: a pedestal, the bowl, a pink seat, a pipe to the tank, the
/// tank and its lid, a chrome flush button.
void _toilet(ShapeKit k) {
  k.box(0.22, 0.32, 0.30, _porcelain, 0, 0.16, 0.0);
  k.box(0.38, 0.14, 0.48, _porcelain, 0, 0.37, 0.02);
  k.box(0.36, 0.025, 0.44, _pink, 0, 0.45, 0.03);
  k.box(0.06, 0.10, 0.10, _chrome, 0, 0.46, -0.25);
  k.box(0.40, 0.36, 0.17, _porcelain, 0, 0.62, -0.37);
  k.box(0.42, 0.03, 0.19, 0xFFDCD4C0, 0, 0.81, -0.37);
  k.box(0.06, 0.015, 0.04, _chrome, 0, 0.83, -0.37);
}

/// A corner shower: a tray with a tiled floor and a drain, a riser with a
/// mixer and a head, rails on the two open sides, a striped curtain half
/// drawn (folds standing in and out). Walls go behind it and on its left.
void _shower(ShapeKit k) {
  k.box(0.94, 0.10, 0.94, _porcelain, 0, 0.05, 0);
  k.box(0.80, 0.01, 0.80, 0xFF8AC8D8, 0, 0.104, 0);
  k.box(0.06, 0.004, 0.06, _chrome, 0, 0.110, 0);
  k.box(0.03, 1.40, 0.03, _chrome, 0, 1.30, -0.455);
  k.box(0.16, 0.08, 0.05, _chrome, 0, 1.0, -0.44);
  k.box(0.03, 0.03, 0.16, _chrome, 0, 2.0, -0.38);
  k.box(0.14, 0.03, 0.14, 0xFF9AA2AE, 0, 1.975, -0.28);
  k.box(0.92, 0.025, 0.025, _chrome, 0, 2.06, 0.455);
  k.box(0.03, 0.03, 0.94, _chrome, 0.455, 2.06, 0);
  for (final (i, c) in const [_pink, _paper, _pink, _paper].indexed) {
    final x0 = -0.465 + i * 0.16;
    final h = i.isEven ? 1.80 : 1.785;
    k.box(
      0.17,
      h,
      0.02,
      c,
      x0 + 0.085,
      0.22 + h / 2 + (i.isEven ? 0 : 0.01),
      i.isEven ? 0.45 : 0.465,
    );
  }
}

/// A basin on a pedestal: the bowl's water, a tap and spout, a mirror in
/// a frame on the wall above, a glint.
void _basin(ShapeKit k) {
  k.box(0.14, 0.64, 0.14, _porcelain, 0, 0.32, -0.08);
  k.box(0.44, 0.16, 0.34, _porcelain, 0, 0.70, -0.06);
  k.box(0.32, 0.008, 0.20, 0xFF7ABCD8, 0, 0.782, -0.03);
  k.box(0.04, 0.10, 0.04, _chrome, 0, 0.825, -0.19);
  k.box(0.03, 0.03, 0.08, _chrome, 0, 0.855, -0.15);
  k.box(0.36, 0.46, 0.02, _teal, 0, 1.35, -0.23);
  k.box(0.28, 0.38, 0.012, 0xFFB8D8E8, 0, 1.35, -0.216);
  k.box(0.04, 0.14, 0.004, 0xFFF4F8FA, -0.08, 1.42, -0.209);
}

// ----------------------------------------------------------------- kitchen

/// A kitchenette counter, 2 m: a plinth, four cupboards under a worktop
/// with a sink and tap and a two-ring hob, a wall cupboard and a hood.
void _kitchenette(
  ShapeKit k, {
  required int cab,
  required int front,
  required int top,
  required int handle,
  required int hood,
}) {
  k.box(1.86, 0.10, 0.52, _dark, 0, 0.05, -0.20);
  _worn(k, 1.94, 0.80, 0.575, cab, 0, 0.49, -0.1975);
  k.box(1.98, 0.05, 0.62, top, 0, 0.91, -0.18);
  for (final x in [-0.72, -0.24, 0.24, 0.72]) {
    _worn(k, 0.44, 0.62, 0.02, front, x, 0.52, 0.098);
    k.box(0.12, 0.03, 0.03, handle, x, 0.76, 0.115);
  }
  k.box(0.52, 0.008, 0.38, 0xFFA8B0BA, -0.5, 0.937, -0.16);
  k.box(0.04, 0.20, 0.04, _chrome, -0.5, 1.03, -0.42);
  k.box(0.03, 0.03, 0.14, _chrome, -0.5, 1.105, -0.36);
  k.box(0.56, 0.012, 0.44, _ink, 0.45, 0.938, -0.16);
  for (final x in [0.33, 0.57]) {
    k.box(0.16, 0.006, 0.16, 0xFFE05A2A, x, 0.945, -0.16);
  }
  _worn(k, 1.05, 0.56, 0.34, cab, -0.425, 1.78, -0.31);
  for (final x in [-0.68, -0.16]) {
    _worn(k, 0.50, 0.50, 0.02, front, x, 1.78, -0.132);
  }
  for (final x in [-0.47, -0.37]) {
    k.box(0.03, 0.10, 0.03, handle, x, 1.60, -0.115);
  }
  k.box(0.56, 0.14, 0.40, hood, 0.45, 1.68, -0.29);
  k.box(0.20, 0.36, 0.20, hood, 0.45, 1.92, -0.38);
}

/// The apartment objects, in the order of the picture grid.
final apartmentObjects = <RoomObjectType>[
  RoomObjectType(
    'apWasher',
    'Washer',
    'Laundry',
    2,
    2,
    0.875,
    (k) => _laundry(
      k,
      body: 0xFFE8DFC4,
      top: 0xFFD8CCA8,
      panel: _teal,
      pop: _pink,
      glass: 0xFF5A7A9A,
      display: _cyan,
      dryer: false,
    ),
    tags: const RoomTags(container: 'door', surfaceTop: 0.875),
  ),
  RoomObjectType(
    'apDryer',
    'Dryer',
    'Laundry',
    2,
    2,
    0.875,
    (k) => _laundry(
      k,
      body: 0xFFE2D6B4,
      top: 0xFFCFC2A0,
      panel: 0xFFFF8A2A,
      pop: _teal,
      glass: 0xFF3A3A4A,
      display: _lime,
      dryer: true,
    ),
    tags: const RoomTags(container: 'door', surfaceTop: 0.875),
  ),
  RoomObjectType(
    'apBasket',
    'Laundry basket',
    'Laundry',
    1,
    1,
    0.295,
    _basket,
    small: true,
    tags: const RoomTags(storage: true),
  ),
  RoomObjectType(
    'apFiler',
    'Filing cabinet',
    'Office',
    1,
    1,
    1.32,
    _filer,
    tags: const RoomTags(container: 'drawer', surfaceTop: 1.32),
  ),
  RoomObjectType(
    'apComputer',
    'Computer',
    'Office',
    2,
    1,
    0.47,
    _computer,
    small: true,
    tags: const RoomTags(
      light: LightTag(-0.15, 0.31, 0.15, colour: 0xFF7AF0B0, range: 2),
    ),
  ),
  RoomObjectType(
    'apOfficeChair',
    'Office chair',
    'Office',
    1,
    1,
    1.0,
    _officeChair,
    tags: const RoomTags(seats: [SeatSpot(0, 0.51, 0.03)]),
  ),
  RoomObjectType(
    'apKeyBoard',
    'Key board',
    'Office',
    1,
    1,
    1.60,
    _keyBoard,
    mount: RoomMount.wall,
  ),
  RoomObjectType(
    'apNoticeBoard',
    'Notice board',
    'Office',
    2,
    1,
    1.72,
    _noticeBoard,
    mount: RoomMount.wall,
    tags: const RoomTags(readable: 'sign'),
  ),
  RoomObjectType(
    'apMailboxes',
    'Mailboxes',
    'Office',
    3,
    1,
    1.525,
    _mailboxes,
    mount: RoomMount.wall,
  ),
  RoomObjectType(
    'apToilet',
    'Toilet',
    'Bathroom',
    1,
    2,
    0.84,
    _toilet,
    tags: const RoomTags(seats: [SeatSpot(0, 0.46, 0.02)]),
  ),
  RoomObjectType('apShower', 'Shower', 'Bathroom', 2, 2, 2.075, _shower),
  RoomObjectType('apBasin', 'Basin', 'Bathroom', 1, 1, 1.58, _basin),
  RoomObjectType(
    'apKitchenette',
    'Kitchenette: mint',
    'Kitchen',
    4,
    2,
    2.10,
    (k) => _kitchenette(
      k,
      cab: 0xFF8ED8C0,
      front: 0xFFF4EEDC,
      top: 0xFFFF9AC0,
      handle: _chrome,
      hood: 0xFFC8D0DA,
    ),
    tags: const RoomTags(surfaceTop: 0.935),
  ),
  RoomObjectType(
    'apKitchenetteWood',
    'Kitchenette: wood',
    'Kitchen',
    4,
    2,
    2.10,
    (k) => _kitchenette(
      k,
      cab: 0xFF8A5A34,
      front: 0xFFA8703E,
      top: 0xFFE0B040,
      handle: _brass,
      hood: 0xFFE0B040,
    ),
    tags: const RoomTags(surfaceTop: 0.935),
  ),
];
