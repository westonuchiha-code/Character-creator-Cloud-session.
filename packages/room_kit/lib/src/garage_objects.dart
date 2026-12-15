/// The garage hangout's objects (after the owner's second concept pack,
/// sizes translated to our grid and characters: cells 0.5 m, Juno
/// 1.54 m, seats 0.45 m, a bench 0.80 m): a bank of three salvaged school
/// lockers, a taped purple sofa, two arcade cabinets (one cabinet, two
/// skins; they play a sound when used), a vending machine, a workbench
/// with its pegboard and shelf, a spray-paint kit for the bench, a mural
/// and a string of party lights.
///
/// Every layer stands off the one under it (doors in their frames, the
/// screen behind its bezel, the drinks behind the window's frame), blocks
/// that meet are pushed into each other so the builder cuts what is
/// inside, and crossing members differ in thickness (docs/MODEL_RULES.md).
/// Every picture on them is drawn in code (kg_graphics.dart).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'kg_shapes.dart';
import 'skater_art.dart';

const _ink = 0xFF2A2436;
const _dark = 0xFF3A3642;
const _white = 0xFFFFFFFF;
const _chrome = 0xFFC8D0DA;

TexMap _face(double w, double h) => TexMap(w, h, u0: -w / 2, v0: h / 2);

void _feet(
  ShapeKit k,
  double x0,
  double x1,
  double z0,
  double z1,
  double bottom, {
  double s = 0.06,
}) {
  for (final x in [x0 + s / 2 + 0.01, x1 - s / 2 - 0.01]) {
    for (final z in [z0 + s / 2 + 0.01, z1 - s / 2 - 0.01]) {
      k.box(s, bottom + 0.01, s, _dark, x, (bottom + 0.01) / 2, z);
    }
  }
}

// ----------------------------------------------------------------- lockers

/// Three lockers in one bank (pink, teal, lime), 0.40 m each: a body, a
/// cap, a frame round an inset door (its picture drawn in), vents, a
/// handle; feet under the bank.
void _lockers(ShapeKit k) {
  for (final (i, (kind, c)) in const [
    ('pink', 0xFFE8508E),
    ('teal', 0xFF2EA8B0),
    ('lime', 0xFFB4E040),
  ].indexed) {
    final x = -0.40 + i * 0.40;
    k.box(0.40, 1.70, 0.46, c, x, 0.90, -0.01, tex: 'worn', map: kgGrain);
    k.box(0.40, 0.03, 0.47, c, x, 1.765, -0.01, tex: 'worn', map: kgGrain);
    final frame = _shade(c, 0.8);
    for (final y in [0.07, 1.73]) {
      k.box(0.40, 0.04, 0.02, frame, x, y, 0.23, tex: 'worn', map: kgGrain);
    }
    for (final s in [-1.0, 1.0]) {
      k.box(0.03, 1.62, 0.02, frame, x + s * 0.185, 0.90, 0.23);
    }
    k.box(
      0.34,
      1.62,
      0.011,
      _white,
      x,
      0.90,
      0.2255,
      tex: 'gr_locker_$kind',
      map: _face(0.34, 1.62),
    );
    for (final y in [0.30, 0.33, 0.36, 1.50, 1.53, 1.56]) {
      k.box(0.20, 0.015, 0.01, _shade(c, 0.6), x, y, 0.236);
    }
    k.box(0.03, 0.10, 0.025, _chrome, x + 0.12, 0.95, 0.237);
  }
  for (final x in [-0.56, -0.2, 0.2, 0.56]) {
    for (final z in [-0.21, 0.19]) {
      k.box(0.04, 0.06, 0.04, _dark, x, 0.03, z);
    }
  }
}

int _shade(int c, double k) {
  int ch(int v) => (v * k).round().clamp(0, 255);
  return 0xFF000000 |
      ch(c >> 16 & 0xFF) << 16 |
      ch(c >> 8 & 0xFF) << 8 |
      ch(c & 0xFF);
}

// -------------------------------------------------------------------- sofa

/// A purple sofa: a base between two arms, a back, two seat and two
/// back cushions (taped crosses painted on), a lime checked pillow and a
/// pink one, a star sticker on an arm, feet.
void _sofa(ShapeKit k) {
  const c = 0xFF7A4AB8, cDark = 0xFF5E3896;
  const tape = TexMap(0.8, 0.8);
  for (final s in [-1.0, 1.0]) {
    k.box(
      0.18,
      0.62,
      0.85,
      _white,
      s * 0.87,
      0.35,
      -0.025,
      tex: 'gr_sofa_tape',
      map: tape,
    );
  }
  k.box(1.58, 0.24, 0.85, cDark, 0, 0.16, -0.025, tex: 'worn', map: kgGrain);
  k.box(1.58, 0.62, 0.20, c, 0, 0.58, -0.35, tex: 'worn', map: kgGrain);
  for (final s in [-1.0, 1.0]) {
    k.box(
      0.775,
      0.17,
      0.63,
      _white,
      s * 0.3925,
      0.365,
      0.065,
      tex: 'gr_sofa_tape',
      map: tape,
    );
    k.box(
      0.765,
      0.38,
      0.14,
      _white,
      s * 0.3925,
      0.645,
      -0.18,
      tex: 'gr_sofa_tape',
      map: tape,
    );
  }
  k.box(
    0.32,
    0.30,
    0.10,
    _white,
    -0.50,
    0.605,
    -0.06,
    tex: 'gr_pillow_check',
    map: _face(0.32, 0.30),
  );
  k.box(
    0.30,
    0.28,
    0.10,
    0xFFE8508E,
    0.50,
    0.595,
    -0.06,
    tex: 'worn',
    map: kgGrain,
  );
  k.mesh(
    kgCutout(roomTexture('sticker_star')!, 0.14, 0.13),
    _white,
    at: Vector3(0.87, 0.30, 0.41),
    tex: 'sticker_star',
    map: const TexMap.mesh(),
  );
  for (final x in [-0.90, 0.90]) {
    for (final z in [-0.42, 0.37]) {
      k.box(0.06, 0.05, 0.06, _dark, x, 0.025, z);
    }
  }
}

// ----------------------------------------------------------------- vending

/// An orange vending machine: a body on feet, the lit drinks window set
/// back in its frame, a coin panel with a lit display, a dispenser flap,
/// a grille, starburst side panels.
void _vending(ShapeKit k) {
  const c = 0xFFF07A2A, cDark = 0xFFC85A1E;
  k.box(0.86, 1.79, 0.75, c, 0, 0.955, -0.075, tex: 'worn', map: kgGrain);
  _feet(k, -0.43, 0.43, -0.45, 0.30, 0.06);
  k.box(
    0.52,
    1.10,
    0.012,
    _white,
    -0.12,
    1.17,
    0.304,
    group: 'glow',
    tex: 'gr_vend_window',
    map: _face(0.52, 1.10),
  );
  for (final x in [-0.395, 0.155]) {
    k.box(0.03, 1.18, 0.03, cDark, x, 1.17, 0.31, tex: 'worn', map: kgGrain);
  }
  for (final y in [0.60, 1.74]) {
    k.box(0.58, 0.04, 0.03, cDark, -0.12, y, 0.31, tex: 'worn', map: kgGrain);
  }
  k.box(
    0.20,
    0.40,
    0.015,
    _white,
    0.29,
    1.20,
    0.3025,
    tex: 'gr_vend_panel',
    map: _face(0.20, 0.40),
  );
  k.box(0.10, 0.04, 0.008, 0xFF38D8F0, 0.29, 1.46, 0.304, group: 'glow');
  k.box(0.52, 0.14, 0.02, _ink, -0.12, 0.40, 0.305);
  for (final y in [0.14, 0.17, 0.20, 0.23]) {
    k.box(0.40, 0.012, 0.012, _dark, -0.12, y, 0.303);
  }
  for (final s in [-1.0, 1.0]) {
    k.box(
      0.012,
      1.60,
      0.70,
      _white,
      s * 0.434,
      1.00,
      -0.08,
      tex: 'gr_vend_side',
      map: const TexMap(0.70, 1.60, u0: -0.35, v0: 0.80),
    );
  }
}

// ------------------------------------------------------------------ arcade

/// An arcade cabinet (one shape, two skins): a lower body with a coin
/// door, a control panel with a stick and buttons, the screen housing
/// with the picture set back behind its bezel, a lit marquee, side
/// panels cut to the cabinet's outline with the skin's art, feet.
void _arcade(
  ShapeKit k, {
  required int c,
  required String side,
  required String marquee,
  required String screen,
  required int ball,
}) {
  k.box(0.72, 0.88, 0.62, c, 0, 0.48, -0.09, tex: 'worn', map: kgGrain);
  k.box(0.72, 0.10, 0.22, c, 0, 0.95, 0.23, tex: 'worn', map: kgGrain);
  k.box(0.72, 0.69, 0.46, c, 0, 1.255, -0.17, tex: 'worn', map: kgGrain);
  k.box(0.72, 0.12, 0.58, c, 0, 1.63, -0.11, tex: 'worn', map: kgGrain);
  _feet(k, -0.36, 0.36, -0.40, 0.22, 0.04, s: 0.05);
  // The screen behind its bezel (1.5 cm back).
  k.box(
    0.52,
    0.40,
    0.012,
    _white,
    0,
    1.24,
    0.066,
    group: 'glow',
    tex: screen,
    map: _face(0.52, 0.40),
  );
  for (final y in [1.465, 1.015]) {
    k.box(0.60, 0.05, 0.03, _ink, 0, y, 0.07);
  }
  for (final s in [-1.0, 1.0]) {
    k.box(0.04, 0.40, 0.03, _ink, s * 0.28, 1.24, 0.07);
  }
  // The marquee.
  k.box(
    0.64,
    0.09,
    0.012,
    _white,
    0,
    1.63,
    0.186,
    group: 'glow',
    tex: marquee,
    map: _face(0.64, 0.09),
  );
  // Controls: a stick with a ball, four buttons.
  k.box(0.015, 0.075, 0.015, _chrome, -0.14, 1.0325, 0.24);
  k.box(0.045, 0.045, 0.045, ball, -0.14, 1.085, 0.24);
  for (final (i, col) in const [
    0xFFFFD84A,
    0xFFFF5AA8,
    0xFFFFD84A,
    0xFF38D8F0,
  ].indexed) {
    k.box(
      0.035,
      0.018,
      0.035,
      col,
      0.02 + i * 0.07,
      1.006,
      i.isEven ? 0.21 : 0.27,
    );
  }
  // The coin door and its two slots.
  k.box(0.26, 0.26, 0.015, _ink, 0, 0.50, 0.2265);
  for (final s in [-1.0, 1.0]) {
    k.box(0.04, 0.07, 0.01, 0xFFE03A3A, s * 0.06, 0.53, 0.237);
  }
  // Side panels: the drawn outline (its front at u = 0), 8 mm off each
  // side (the left one mirrored so its front faces front too).
  final t = roomTexture(side)!;
  for (final s in [-1.0, 1.0]) {
    k.mesh(
      kgCutout(t, 0.74, 1.69, mirror: s < 0),
      _white,
      at: Vector3(s * 0.368, 0, -0.03),
      turnY: s * math.pi / 2,
      tex: side,
      map: const TexMap.mesh(),
    );
  }
}

// --------------------------------------------------------------- workbench

/// The workbench: a painted plywood top at 0.80 m on four legs, a pink
/// and a lime crate under it with a steel bar between them, a pegboard
/// with two hung trucks, steel uprights and a shelf of spray cans (one
/// mesh group).
void _workbench(ShapeKit k) {
  const wood = 0xFFE8D4B8, steel = 0xFF8C9096;
  k.box(
    1.65,
    0.056,
    0.71,
    _white,
    0,
    0.772,
    -0.065,
    tex: 'gr_bench_top',
    map: const TexMap(0.8, 0.8),
  );
  for (final x in [-0.78, 0.78]) {
    for (final z in [-0.385, 0.255]) {
      k.box(0.07, 0.75, 0.07, wood, x, 0.375, z, tex: 'wood', map: kgGrain);
    }
  }
  kgCrate(k, 0xFFF0509A, x: -0.45, z: -0.065);
  kgCrate(k, 0xFFB8EC4A, x: 0.45, z: -0.065);
  k.box(0.50, 0.04, 0.04, steel, 0, 0.20, -0.065);
  k.box(
    1.56,
    0.62,
    0.02,
    _white,
    0,
    1.12,
    -0.43,
    tex: 'gr_pegboard',
    map: const TexMap(0.25, 0.25),
  );
  for (final x in [-0.80, 0.80]) {
    k.box(0.04, 0.80, 0.04, steel, x, 1.18, -0.43);
  }
  k.box(1.65, 0.04, 0.22, wood, 0, 1.54, -0.33, tex: 'wood', map: kgGrain);
  // Two trucks on the pegboard.
  for (final x in [-0.35, 0.05]) {
    k.box(0.07, 0.05, 0.02, _chrome, x, 1.20, -0.41);
    k.box(0.16, 0.03, 0.03, 0xFFB8BCC4, x, 1.20, -0.385);
  }
  // Spray cans on the shelf.
  for (final (i, col) in const [
    0xFF2EA8B0,
    0xFFE8508E,
    0xFFB4E040,
    0xFFFF8A2A,
    0xFF8C5CE8,
    0xFFE8508E,
  ].indexed) {
    final x = -0.60 + i * 0.24;
    kgDrum(k, 0.028, 1.56, 1.68, col, x: x, z: -0.33, phase: math.pi / 8);
    kgDrum(k, 0.02, 1.68, 1.70, _chrome, x: x, z: -0.33, phase: math.pi / 8);
    k.box(0.012, 0.012, 0.012, _ink, x, 1.706, -0.33);
  }
}

// ---------------------------------------------------------------- spray kit

/// A spray kit for the bench: three cans with their labels, skate wheels
/// (two side by side, one on top), an open parts tray with bearings.
void _sprayKit(ShapeKit k) {
  for (final (i, (col, label)) in const [
    (0xFF2EA8B0, 'bolt'),
    (0xFFE8508E, 'star'),
    (0xFFB4E040, 'drip'),
  ].indexed) {
    final x = -0.20 + i * 0.08;
    const z = -0.05, r = 0.033;
    k.mesh(
      kgLoft(
        const [
          KgRing(0, r, r, cz: z),
          KgRing(0.17, r, r, cz: z),
          KgRing(0.19, 0.022, 0.022, cz: z),
        ],
        8,
        phase: math.pi / 8,
        apexY: 0.19,
      ),
      col,
      at: Vector3(x, 0, 0),
      tex: 'worn',
      map: const TexMap.mesh(),
    );
    k.box(0.012, 0.018, 0.012, _chrome, x, 0.199, z);
    k.mesh(
      kgCutout(roomTexture('gr_can_$label')!, 0.05, 0.09),
      _white,
      at: Vector3(x, 0.04, z + r * math.cos(math.pi / 8) + 0.004),
      tex: 'gr_can_$label',
      map: const TexMap.mesh(),
    );
  }
  for (final (x, z, y, core) in const [
    (0.06, 0.07, 0.0, 0xFFE8508E),
    (0.13, 0.0, 0.0, 0xFFB4E040),
    (0.06, 0.07, 0.037, 0xFFB4E040),
  ]) {
    kgDrum(k, 0.028, y, y + 0.032, 0xFFF0E6CC, x: x, z: z);
    kgDrum(k, 0.012, y + 0.032, y + 0.036, core, x: x, z: z);
  }
  // The parts tray.
  const tray = 0xFFB8C0CC;
  k.box(0.20, 0.012, 0.14, tray, 0.30, 0.006, 0);
  for (final s in [-1.0, 1.0]) {
    k.box(0.20, 0.05, 0.01, tray, 0.30, 0.025, s * 0.065);
    k.box(0.01, 0.05, 0.12, tray, 0.30 + s * 0.095, 0.025, 0);
  }
  for (final (x, z) in const [
    (0.24, -0.03),
    (0.28, -0.03),
    (0.24, 0.02),
    (0.28, 0.02),
  ]) {
    kgDrum(k, 0.016, 0.012, 0.024, 0xFF6A7280, x: x, z: z);
    kgDrum(k, 0.007, 0.024, 0.027, _ink, x: x, z: z);
  }
  k.box(0.03, 0.02, 0.03, 0xFFE8508E, 0.345, 0.022, 0);
}

// ------------------------------------------------------------ string lights

/// Party lights: two wall plates with hooks, a sagging cord, six bulbs
/// on sockets, each its own colour (lit while on).
void _lights(ShapeKit k) {
  const z = 0.06, cord = 0xFF4A3424;
  for (final s in [-1.0, 1.0]) {
    k.box(0.05, 0.06, 0.012, _dark, s * 1.20, 2.52, 0.016);
    k.box(0.012, 0.012, 0.05, _dark, s * 1.20, 2.50, 0.045);
  }
  final pts = [
    for (var i = 0; i < 8; i++)
      () {
        final x = -1.20 + i * 2.40 / 7;
        return Vector3(x, 2.49 - 0.30 * (1 - math.pow(x / 1.20, 2)), z);
      }(),
  ];
  // (Each length of cord runs between the sides of what it hangs from,
  // a mm clear: none crosses a socket, a hook or the next length.)
  for (var i = 0; i + 1 < pts.length; i++) {
    final a = pts[i], b = pts[i + 1];
    final gapA = i == 0 ? 0.009 : 0.014,
        gapB = i + 2 == pts.length ? 0.009 : 0.014;
    final d = b - a;
    kgRod(k, a + d * (gapA / d.x), b - d * (gapB / d.x), 0.008, cord);
  }
  const colours = [
    0xFFFF5AA8,
    0xFF9CFF4A,
    0xFF38D8F0,
    0xFFFF8A2A,
    0xFFFF5AA8,
    0xFF9CFF4A,
  ];
  for (var i = 1; i < 7; i++) {
    final p = pts[i];
    k.box(0.022, 0.03, 0.022, _dark, p.x, p.y - 0.005, z);
    final y = p.y;
    k.mesh(
      kgLoft(
        [
          KgRing(y - 0.087, 0.003, 0.003, cx: p.x, cz: z),
          KgRing(y - 0.075, 0.02, 0.02, cx: p.x, cz: z),
          KgRing(y - 0.055, 0.027, 0.027, cx: p.x, cz: z),
          KgRing(y - 0.035, 0.022, 0.022, cx: p.x, cz: z),
          KgRing(y - 0.021, 0.012, 0.012, cx: p.x, cz: z),
        ],
        8,
        apexY: y - 0.021,
      ),
      colours[i - 1],
      group: 'glow',
    );
  }
}

// --------------------------------------------------------------- catalogue

/// The garage hangout's objects, in the order of the picture grid.
final garageObjects = <RoomObjectType>[
  // 3 cells × 1: 1.20 × 0.47 × 1.78 m.
  RoomObjectType(
    'grLockers',
    'Painted lockers',
    'Storage',
    3,
    1,
    1.78,
    _lockers,
    tags: const RoomTags(storage: true),
  ),
  // 4 × 2 cells: 1.92 × 0.85, the seat at 0.45 m.
  RoomObjectType(
    'grSofa',
    'Taped sofa',
    'Seats',
    4,
    2,
    0.89,
    _sofa,
    tags: const RoomTags(
      seats: [SeatSpot(-0.39, 0.45, 0.05), SeatSpot(0.39, 0.45, 0.05)],
    ),
  ),
  RoomObjectType(
    'grVending',
    'Vending machine',
    'Games',
    2,
    2,
    1.85,
    _vending,
    tags: const RoomTags(
      light: LightTag(0, 1.2, 0.5, colour: 0xFF9AE8F0, range: 3),
    ),
  ),
  RoomObjectType(
    'grArcade',
    'Arcade: Zap',
    'Games',
    2,
    2,
    1.69,
    (k) => _arcade(
      k,
      c: 0xFFE8508E,
      side: 'gr_arcade_side_star',
      marquee: 'gr_marquee_sun',
      screen: 'gr_screen_a',
      ball: 0xFFFF5AA8,
    ),
    tags: const RoomTags(
      light: LightTag(0, 1.3, 0.45, colour: 0xFFFF7AC8, range: 3),
      sound: 'arcade',
    ),
  ),
  RoomObjectType(
    'grArcadeAlt',
    'Arcade: Neo',
    'Games',
    2,
    2,
    1.69,
    (k) => _arcade(
      k,
      c: 0xFF2EA8B0,
      side: 'gr_arcade_side_flame',
      marquee: 'gr_marquee_flame',
      screen: 'gr_screen_b',
      ball: 0xFFFFD84A,
    ),
    tags: const RoomTags(
      light: LightTag(0, 1.3, 0.45, colour: 0xFF7AE8F0, range: 3),
      sound: 'arcade',
    ),
  ),
  // 4 × 2 cells: 1.65 × 0.71, the top at 0.80 m (a desk's height).
  RoomObjectType(
    'grWorkbench',
    'Workbench',
    'Furniture',
    4,
    2,
    1.71,
    _workbench,
    tags: const RoomTags(surfaceTop: 0.80),
  ),
  RoomObjectType(
    'grSprayKit',
    'Spray kit',
    'Small things',
    2,
    1,
    0.21,
    _sprayKit,
    small: true,
  ),
  // 2.7 × 1.5 m on 6 cells of wall, its bottom 1.15 m up.
  RoomObjectType(
    'grMural',
    'Mural',
    'Wall',
    6,
    1,
    2.65,
    (k) => k.mesh(
      kgCutout(roomTexture('gr_mural')!, 2.7, 1.5),
      _white,
      at: Vector3(0, 1.15, 0.01),
      tex: 'gr_mural',
      map: const TexMap.mesh(),
    ),
    mount: RoomMount.wall,
  ),
  RoomObjectType(
    'grLights',
    'Party lights',
    'Lights',
    5,
    1,
    2.55,
    _lights,
    mount: RoomMount.wall,
    tags: const RoomTags(
      light: LightTag(0, 2.3, 0.3, colour: 0xFFFFD8A0, range: 4),
    ),
  ),
];
