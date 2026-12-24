/// The mall arcade's cabinets (after the owner's rides pack concepts 08,
/// 12, 13 and 14: the classic upright, the sit-down driver, the enclosed
/// pod and the sit-on motorbike), as Room Creator objects on our grid
/// (cells 0.5 m; Juno 1.54 m).
///
/// Every cabinet is BLANK by default: its artwork lives in art slots,
/// separate Pixel Forge files (assets/art), so a game's artwork is added
/// later as a new set of files ([arcadeArtSets]; EXPORTS.md, "Arcade
/// cabinets", lists each slot's id and size). The screen is lit while
/// the cabinet is `on`. Sit-down cabinets carry one sit spot; the
/// driver's wheel, the bike (it leans) and its handlebars are parts a
/// game turns (their axis and range are exported with them).
///
/// Built the way the other objects are (docs/MODEL_RULES.md): the bodies
/// are prisms of their side outline (pa_kit.dart), everything on them
/// stands at least 2 mm off, nothing crosses.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'arcade_cars.dart';
import 'catalogue.dart';
import 'colourways.dart' show ColourSlot, RoomColourway;
import 'kg_shapes.dart';
import 'pa_kit.dart';
import 'photo_tiles.dart' show photoTexId;
import 'pond_arcade_graphics.dart';
import 'skater_art.dart';
import 'finishes.dart' show shade;
import 'skater_graphics.dart' show Art;

part 'arcade_floor.dart';
part 'arcade_more.dart';
part 'arcade_racers.dart';

/// The artwork sets: each name has its own pictures in every slot
/// (`ac_up_marquee_<name>`...). Only `blank` is drawn in code; another
/// set's pictures come from its Pixel Forge files.
const arcadeArtSets = ['blank'];

const _white = 0xFFFFFFFF;
const _black = 0xFF24202E;
const _ink = 0xFF2A2436;
const _chrome = 0xFFB8BCC4;
const _steel = 0xFF5A5664;
const _rubber = 0xFF2E2A38;
const _red = 0xFFE03A3A, _blue = 0xFF3A6EC8, _yellow = 0xFFFFD84A;
const _worn = PaStyle(_black, tex: 'worn', map: kgGrain);

String _cap(String s) => s[0].toUpperCase() + s.substring(1);

/// [poly] grown by [d] (each corner moved out along its two faces),
/// never below the floor.
List<Pt> _grow(List<Pt> poly, double d) {
  final s = paArea(poly) > 0 ? 1.0 : -1.0;
  (double, double) normal(Pt a, Pt b) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final l = math.sqrt(dx * dx + dy * dy);
    return (dy / l * s, -dx / l * s);
  }

  return [
    for (var i = 0; i < poly.length; i++)
      () {
        final p = poly[i];
        final n1 = normal(poly[(i - 1 + poly.length) % poly.length], p);
        final n2 = normal(p, poly[(i + 1) % poly.length]);
        final k = d / (1 + n1.$1 * n2.$1 + n1.$2 * n2.$2);
        return (
          p.$1 + (n1.$1 + n2.$1) * k,
          math.max(0.0, p.$2 + (n1.$2 + n2.$2) * k),
        );
      }(),
  ];
}

/// A screen ([w]×[h], texture [tex]) in frame [f] (local z out of the
/// face) 3 mm proud, its middle at local y [y], inside a black bezel
/// [depth] deep whose outside runs [x0] to its left and right and from
/// [y0] to [y1]. Over it, 2 mm off, the cracked dead glass shown while
/// the cabinet is `broken` (its slot: [tex] with `_screen_` read
/// `_broken_`).
void _screen(
  ShapeKit k,
  Matrix4 f,
  String tex,
  double w,
  double h, {
  double y = 0,
  required double bx,
  required double y0,
  required double y1,
  double depth = 0.03,
}) {
  paBox(
    k,
    f,
    w,
    h,
    0.006,
    _white,
    0,
    y,
    0.005,
    group: 'glow',
    tex: tex,
    map: TexMap(w, h, u0: -w / 2, v0: h / 2),
  );
  _brokenGlass(k, f, tex.replaceFirst('_screen_', '_broken_'), w, h, y: y);
  // The opening 5 mm round the screen.
  final ox = w / 2 + 0.005, oy0 = y - h / 2 - 0.005, oy1 = y + h / 2 + 0.005;
  final z = 0.002 + depth / 2;
  paBox(k, f, bx * 2, y1 - oy1, depth, _ink, 0, (y1 + oy1) / 2, z);
  paBox(k, f, bx * 2, oy0 - y0, depth, _ink, 0, (oy0 + y0) / 2, z);
  for (final s in [-1.0, 1.0]) {
    paBox(
      k,
      f,
      bx - ox,
      oy1 - oy0,
      depth,
      _ink,
      s * (bx + ox) / 2,
      (oy0 + oy1) / 2,
      z,
    );
  }
}

/// The cracked dead glass ([w]×[h], slot [tex]) over a screen in frame
/// [f], 2 mm off its face, shown only while the cabinet is `broken`.
void _brokenGlass(
  ShapeKit k,
  Matrix4 f,
  String tex,
  double w,
  double h, {
  double y = 0,
  String group = 'body',
}) => paBox(
  k,
  f,
  w,
  h,
  0.002,
  _white,
  0,
  y,
  0.011,
  group: group,
  tex: tex,
  map: TexMap(w, h, u0: -w / 2, v0: h / 2),
  inStates: const {'broken'},
);

/// A cut-out decal (slot [tex], [w]×[h] m, its bottom at [y], middle at
/// [z]) 8 mm off both sides at ±[x], seen unmirrored from outside; none
/// where the slot's picture is all clear (a blank set).
void _sideDecal(
  ShapeKit k,
  String tex,
  double w,
  double h,
  double x,
  double y,
  double z, {
  String group = 'body',
}) {
  final t = roomTexture(tex);
  if (t == null || !t.clear.any((c) => c == 0)) return;
  for (final s in [-1.0, 1.0]) {
    k.mesh(
      kgCutout(t, w, h),
      _white,
      group: group,
      at: Vector3(s * (x + 0.008), y, z),
      turnY: s * math.pi / 2,
      tex: tex,
      map: const TexMap.mesh(),
    );
  }
}

/// A button: a drum [r] round, 1 cm tall, standing on local z 0 of [f]
/// at ([x], [y]).
void _button(
  ShapeKit k,
  Matrix4 f,
  double x,
  double y,
  int c, {
  double r = 0.016,
  double h = 0.010,
}) => paDrum(
  k,
  f * Matrix4.translation(Vector3(x, y, 0)) * paTurnX(math.pi / 2),
  r,
  0,
  h,
  c,
);

// =============================================================== upright

/// The upright's side outline (z, y): kick plate front, control panel,
/// screen face leaning back, the marquee box leaning forward, flat back.
const _upBody = <Pt>[
  (-0.425, 0),
  (0.28, 0),
  (0.28, 0.86),
  (0.425, 0.89),
  (0.425, 0.97),
  (0.21, 1.06),
  (0.06, 1.56),
  (0.16, 1.60),
  (0.20, 1.85),
  (-0.425, 1.85),
];
final _upSide = _grow(_upBody, 0.012);
(double, double, double, double) _box(List<Pt> p) => (
  p.map((q) => q.$1).reduce(math.min),
  p.map((q) => q.$2).reduce(math.min),
  p.map((q) => q.$1).reduce(math.max),
  p.map((q) => q.$2).reduce(math.max),
);

/// The classic upright (0.65 × 0.85 m, 1.85 m tall): a black body, side
/// panels 12 mm proud all round (the art slot `ac_up_side`), a kick
/// plate, a coin door with two coin slots and red return buttons, a
/// control panel overlay (`ac_up_panel`) with two sticks and three
/// buttons a player, the CRT (`ac_up_screen`) set back in its bezel, the
/// lit marquee (`ac_up_marquee`) in a black trim.
void _upright(ShapeKit k, String s) {
  paPrism(k, _upBody, -0.305, 0.305, edge: (_) => _worn);
  for (final sx in [-1.0, 1.0]) {
    paPrism(
      k,
      _upSide,
      sx * 0.305,
      sx * 0.323,
      edge: (_) => const PaStyle(_ink),
      cap0: const PaStyle(_black),
      cap1: PaStyle(_white, tex: 'ac_up_side_$s'),
      uvBox: _box(_upSide),
    );
  }
  // The kick plate and its screws.
  k.box(0.58, 0.14, 0.012, 0xFF3A3642, 0, 0.085, 0.288);
  for (final x in [-0.25, 0.25]) {
    k.box(0.014, 0.014, 0.006, _chrome, x, 0.085, 0.299);
  }
  // The coin door: two coin mechs with their slots, red return buttons,
  // a lock, four screws.
  k.box(0.30, 0.32, 0.016, 0xFF34303C, 0, 0.52, 0.290);
  for (final x in [-0.065, 0.065]) {
    k.box(0.07, 0.12, 0.008, _chrome, x, 0.575, 0.304);
    k.box(0.010, 0.05, 0.004, _ink, x, 0.585, 0.312);
    k.box(0.045, 0.03, 0.008, _red, x, 0.475, 0.304);
  }
  k.box(0.02, 0.02, 0.006, _chrome, 0, 0.40, 0.303);
  for (final x in [-0.13, 0.13]) {
    for (final y in [0.38, 0.66]) {
      k.box(0.012, 0.012, 0.004, _chrome, x, y, 0.302);
    }
  }
  // The control panel: the overlay 2 mm over the panel's top, the
  // sticks and buttons on it.
  final p = paOnFace(_upBody[4], _upBody[5], hint: (0, 1));
  paBox(
    k,
    p,
    0.60,
    0.215,
    0.006,
    _white,
    0,
    0,
    0.005,
    tex: 'ac_up_panel_$s',
    map: const TexMap(0.60, 0.215, u0: -0.30, v0: 0.1075),
  );
  for (final (stick, buttons) in [
    (-0.215, [-0.135, -0.09, -0.045]),
    (0.045, [0.125, 0.17, 0.215]),
  ]) {
    final at = p * Matrix4.translation(Vector3(stick, -0.01, 0.008));
    paDrum(k, at * paTurnX(math.pi / 2), 0.028, 0, 0.004, _ink);
    paDrum(k, at * paTurnX(math.pi / 2), 0.007, 0.004, 0.058, _chrome);
    paBall(k, at * paTurnX(math.pi / 2), 0.022, 0.080, _ink);
    for (final (i, x) in buttons.indexed) {
      _button(
        k,
        p * Matrix4.translation(Vector3(0, 0, 0.008)),
        x,
        i == 1 ? 0.03 : 0.012,
        [_red, _blue, _yellow][i],
      );
    }
  }
  // The screen in its bezel, on the face leaning back.
  _screen(
    k,
    paOnFace(_upBody[5], _upBody[6], hint: (1, 0)),
    'ac_up_screen_$s',
    0.40,
    0.30,
    y: 0.01,
    bx: 0.28,
    y0: -0.23,
    y1: 0.23,
    depth: 0.035,
  );
  // The marquee in its trim, on the face leaning forward.
  final m = paOnFace(_upBody[7], _upBody[8], hint: (1, 0));
  paBox(
    k,
    m,
    0.54,
    0.17,
    0.006,
    _white,
    0,
    0,
    0.005,
    group: 'glow',
    tex: 'ac_up_marquee_$s',
    map: const TexMap(0.54, 0.17, u0: -0.27, v0: 0.085),
  );
  for (final y in [-0.1075, 0.1075]) {
    paBox(k, m, 0.60, 0.035, 0.02, _ink, 0, y, 0.012);
  }
  for (final x in [-0.2875, 0.2875]) {
    paBox(k, m, 0.025, 0.18, 0.02, _ink, x, 0, 0.012);
  }
}

// ================================================================ driver

/// The sit-down driver's shell sides (z, y): the seat's tall back wing,
/// the low sill, the open front curving up under the canopy.
const _drvPanel = <Pt>[
  (-0.92, 0.12),
  (0.92, 0.12),
  (0.92, 1.00),
  (0.82, 1.35),
  (0.65, 1.62),
  (0.40, 1.78),
  (0.10, 1.80),
  (-0.10, 1.76),
  (-0.12, 1.50),
  (0.16, 1.40),
  (0.32, 1.30),
  (0.38, 1.00),
  (0.36, 0.70),
  (0.30, 0.56),
  (0.10, 0.50),
  (-0.45, 0.50),
  (-0.62, 0.62),
  (-0.72, 1.32),
  (-0.86, 1.30),
];
const _drvBox = (-0.92, 0.12, 0.92, 1.80);

/// Between the sides: the nose and canopy (its faces from the front
/// round the top in the shell's colour, the canopy's lip and the
/// cockpit side black).
const _drvFront = <Pt>[
  (0.40, 0.12),
  (0.92, 0.12),
  (0.92, 1.00),
  (0.82, 1.35),
  (0.65, 1.62),
  (0.40, 1.78),
  (0.10, 1.80),
  (-0.08, 1.74),
  (-0.10, 1.52),
  (0.20, 1.40),
  (0.36, 1.36),
  (0.42, 1.34),
  (0.42, 0.72),
  (0.40, 0.70),
];

/// The driver's colourways: (id, name, shell, stripe).
const driverColourways = <(String, String, int, int)>[
  ('burgundy', 'Burgundy', 0xFF7A1E2C, 0xFFEDE2C4),
  ('teal', 'Teal', 0xFF1E6E78, 0xFFF07AA8),
];

/// The wheel's hub and its column's axis (toward the driver, up).
final _hub = Vector3(0, 0.9512, 0.1148);
final _column = Vector3(0, 0.394, -0.919)..normalize();

/// The sit-down driver (0.98 × 1.96 m on a black plinth, 1.80 m): flat
/// shell sides in the colourway with its stripe (`ac_drv_shell_<colour>`)
/// and a cut-out side decal on the canopy (`ac_drv_side`), a padded seat
/// with a tall back, the canopy arching over the CRT (`ac_drv_screen`) in
/// its bezel, the red lit strip (`ac_drv_strip`) and two lamps on the
/// canopy's lip, a dash with the wheel on its column (the `wheel` part)
/// and two pedals in the footwell.
void _driver(ShapeKit k, String s, int shell) {
  final sh = PaStyle(shell);
  k.box(0.98, 0.12, 1.96, 0xFF2E2A36, 0, 0.06, 0, tex: 'worn', map: kgGrain);
  for (final x in [-1.0, 1.0]) {
    for (final z in [-0.80, 0.0, 0.80]) {
      k.box(0.006, 0.03, 0.03, _chrome, x * 0.495, 0.06, z);
    }
  }
  final c = driverColourways.firstWhere((e) => e.$3 == shell).$1;
  for (final sx in [-1.0, 1.0]) {
    paPrism(
      k,
      _drvPanel,
      sx * 0.43,
      sx * 0.47,
      edge: (_) => sh,
      cap0: const PaStyle(_black),
      cap1: PaStyle(_white, tex: 'ac_drv_shell_$c'),
      uvBox: _drvBox,
    );
  }
  // Between the sides (open where the sides cover them).
  paPrism(
    k,
    _drvFront,
    -0.43,
    0.43,
    edge: (i) => i >= 1 && i <= 6 ? sh : _worn,
  );
  paPrism(
    k,
    const [(-0.905, 0.12), (0.40, 0.12), (0.40, 0.26), (-0.905, 0.26)],
    -0.43,
    0.43,
    edge: (i) => i == 3 ? sh : _worn,
  );
  paPrism(
    k,
    const [(-0.905, 0.26), (-0.05, 0.26), (-0.05, 0.42), (-0.90, 0.42)],
    -0.43,
    0.43,
    edge: (i) => i == 3 ? sh : _worn,
  );
  paPrism(
    k,
    const [(-0.90, 0.42), (-0.66, 0.42), (-0.78, 1.22), (-0.86, 1.28)],
    -0.43,
    0.43,
    edge: (i) => i >= 2 ? sh : _worn,
  );
  // The seat: cushion, and its back on the back shell's face.
  k.box(0.48, 0.10, 0.48, _rubber, 0, 0.47, -0.32, tex: 'worn', map: kgGrain);
  paBox(
    k,
    paOnFace((-0.66, 0.42), (-0.78, 1.22), hint: (1, 0)),
    0.46,
    0.72,
    0.10,
    _rubber,
    0,
    0.02,
    0.052,
    tex: 'worn',
    map: kgGrain,
  );
  // The dash (its face square to the column), the column, the wheel.
  paPrism(
    k,
    const [(0.20, 0.82), (0.418, 0.82), (0.418, 0.98), (0.2686, 0.98)],
    -0.30,
    0.30,
    edge: (_) => _worn,
    cap0: _worn,
    cap1: _worn,
  );
  final w = paAlong(_hub, _column);
  paDrum(k, w, 0.022, -0.13, -0.02, _steel, top: false);
  k.movable('wheel', Movable(_hub.clone(), axis: _column.clone(), angle: 2.36));
  const phase = math.pi / 12;
  for (final rings in [
    [const KgRing(-0.012, 0.15, 0.15), const KgRing(0.012, 0.15, 0.15)],
    [const KgRing(0.012, 0.15, 0.15), const KgRing(0.012, 0.125, 0.125)],
    [const KgRing(-0.012, 0.125, 0.125), const KgRing(-0.012, 0.15, 0.15)],
  ]) {
    paMesh(k, kgLoft(rings, 12, phase: phase), _rubber, w, group: 'wheel');
  }
  paMesh(
    k,
    kgLoft(
      const [KgRing(-0.012, 0.125, 0.125), KgRing(0.012, 0.125, 0.125)],
      12,
      phase: phase,
      inward: true,
    ),
    _rubber,
    w,
    group: 'wheel',
  );
  const r0 = 0.0372, r1 = 0.1187;
  for (final a in [math.pi / 2, math.pi, 3 * math.pi / 2]) {
    paBox(
      k,
      w * paTurnY(a),
      0.022,
      0.016,
      r1 - r0,
      _steel,
      0,
      0,
      (r0 + r1) / 2,
      group: 'wheel',
    );
  }
  paDrum(
    k,
    w,
    0.04,
    -0.02,
    0.015,
    _ink,
    phase: math.pi / 8,
    bottom: true,
    group: 'wheel',
  );
  paDrum(k, w, 0.02, 0.015, 0.021, _red, group: 'wheel');
  // The screen in its bezel, on the wall under the canopy.
  _screen(
    k,
    paOnFace((0.42, 0.72), (0.42, 1.34), t: 0.44 / 0.62, hint: (-1, 0)),
    'ac_drv_screen_$s',
    0.36,
    0.27,
    bx: 0.25,
    y0: -0.175,
    y1: 0.18,
  );
  // The canopy's lip: the lit strip and two lamps.
  final lip = paOnFace((-0.10, 1.52), (-0.08, 1.74), hint: (-1, 0));
  paBox(
    k,
    lip,
    0.70,
    0.07,
    0.006,
    _white,
    0,
    0.05,
    0.005,
    group: 'glow',
    tex: 'ac_drv_strip_$s',
    map: const TexMap(0.70, 0.07, u0: -0.35, v0: 0.035),
  );
  for (final x in [-0.13, 0.13]) {
    paBox(
      k,
      lip,
      0.09,
      0.035,
      0.008,
      0xFFFFF2D0,
      x,
      -0.05,
      0.006,
      group: 'glow',
    );
  }
  // The pedals on their housing.
  k.box(0.40, 0.16, 0.098, _black, 0, 0.34, 0.349);
  for (final x in [-0.09, 0.09]) {
    final pf = paOnFace((0.17, 0.27), (0.295, 0.364), x: x, hint: (-1, 1));
    paBox(k, pf, 0.085, 0.15, 0.012, _chrome, 0, 0, 0.008);
    for (final y in [-0.04, 0.0, 0.04]) {
      paBox(k, pf, 0.07, 0.008, 0.003, _steel, 0, y, 0.0175);
    }
  }
  _sideDecal(k, 'ac_drv_side_$s', 0.40, 0.36, 0.47, 1.02, 0.60);
}

/// The driver's shell side picture: the colourway, its stripe swooping
/// down the seat's wing, along the sill and up the front, and four vent
/// dashes on the canopy.
List<int> _drvShellArt(int shell, int stripe) => paSideArt(
  72,
  66,
  _drvBox,
  base: shell,
  litAbove: 1.55,
  shadeBelow: 0.30,
  lines: [
    (
      const [
        (-0.77, 1.22),
        (-0.675, 0.60),
        (-0.55, 0.44),
        (0.10, 0.44),
        (0.30, 0.50),
        (0.43, 0.70),
        (0.45, 1.00),
        (0.40, 1.30),
        (0.20, 1.48),
      ],
      stripe,
      2,
    ),
    for (var i = 0; i < 4; i++)
      (
        [
          (0.44 + i * 0.08, 1.68 - i * 0.05),
          (0.47 + i * 0.08, 1.62 - i * 0.05),
        ],
        stripe,
        2,
      ),
  ],
);

// =================================================================== pod

/// The pod's barrel, seen from the front (x, y): flat foot, upright
/// sides, a rounded top.
const _podO = <Pt>[
  (0.50, 0.20),
  (0.62, 0.40),
  (0.62, 1.05),
  (0.50, 1.38),
  (0.26, 1.55),
  (-0.26, 1.55),
  (-0.50, 1.38),
  (-0.62, 1.05),
  (-0.62, 0.40),
  (-0.50, 0.20),
];

/// The front half: the barrel's wall, open on the right side (the way
/// in) from the sill up to the lip.
const _podC = <Pt>[
  (0.62, 0.42),
  (0.62, 0.40),
  (0.50, 0.20),
  (-0.50, 0.20),
  (-0.62, 0.40),
  (-0.62, 1.05),
  (-0.50, 1.38),
  (-0.26, 1.55),
  (0.26, 1.55),
  (0.50, 1.38),
  (0.529, 1.30),
  (0.452, 1.30),
  (0.24, 1.47),
  (-0.24, 1.47),
  (-0.45, 1.33),
  (-0.56, 1.04),
  (-0.56, 0.42),
  (-0.46, 0.28),
  (0.46, 0.28),
  (0.56, 0.42),
];

/// The pod's colourways: (id, name, shell, band, stripe).
const podColourways = <(String, String, int, int, int)>[
  ('blue', 'Blue', 0xFF2A2838, 0xFF2E4EB8, 0xFFE8E0D0),
  ('red', 'Red', 0xFF2A2838, 0xFFB82E3A, 0xFFE8E0D0),
];

const _podZ0 = -0.95, _podZ1 = 0.98;

/// The enclosed pod (1.48 × 1.96 m on a bevelled plinth, 1.55 m): a dark
/// barrel with stepped ends, its sides in the colourway's band and arcing
/// stripe (`ac_pod_shell_<colour>`) with a cut-out side decal (`ac_pod_side`),
/// the smoked top panel (painted), the way in on the right framed by the
/// silver strut with its vent slats; inside a seat facing the screen
/// (`ac_pod_screen`) in its bezel over a small console.
void _pod(ShapeKit k, String s, (String, String, int, int, int) c) {
  final (id, _, shell, band, _) = c;
  final dark = PaStyle(shell, tex: 'worn', map: kgGrain);
  const inside = PaStyle(0xFF1E1A2A);
  const trim = PaStyle(0xFFC8D0DA);
  final tex = 'ac_pod_shell_$id';
  final sideR = PaStyle(
    _white,
    tex: tex,
    map: const TexMap(-(_podZ1 - _podZ0), 1.35, u0: -_podZ0, v0: 1.55),
  );
  final sideL = PaStyle(
    _white,
    tex: tex,
    map: const TexMap(_podZ1 - _podZ0, 1.35, u0: _podZ0, v0: 1.55),
  );
  // Each face of the barrel by its index in [_podO].
  PaStyle o(int i) => switch (i) {
    0 || 1 || 2 => sideR,
    3 || 4 || 5 => dark,
    6 || 7 || 8 => sideL,
    _ => inside,
  };
  List<Pt> small(List<Pt> p) => [
    for (final (x, y) in p) (x * 0.92, 0.20 + (y - 0.20) * 0.94),
  ];
  // The plinth.
  paPrism(
    k,
    const [
      (-0.74, 0),
      (0.74, 0),
      (0.74, 0.10),
      (0.70, 0.20),
      (-0.70, 0.20),
      (-0.74, 0.10),
    ],
    -0.98,
    0.98,
    alongZ: true,
    edge: (_) => PaStyle(band, tex: 'worn', map: kgGrain),
    cap0: PaStyle(band),
    cap1: PaStyle(band),
  );
  // The barrel: back step, back half, the open front half, front step.
  paPrism(
    k,
    small(_podO),
    _podZ0,
    -0.85,
    alongZ: true,
    edge: o,
    cap0: PaStyle(shell),
  );
  paPrism(
    k,
    _podO,
    -0.85,
    0,
    alongZ: true,
    edge: o,
    cap0: PaStyle(shell),
    cap1: inside,
  );
  paPrism(
    k,
    _podC,
    0,
    0.85,
    alongZ: true,
    edge: (i) => switch (i) {
      0 || 1 || 9 => sideR,
      2 => inside,
      3 || 4 || 5 => sideL,
      6 || 7 || 8 => dark,
      10 || 19 => trim,
      _ => inside,
    },
    cap1: PaStyle(shell),
  );
  paPrism(
    k,
    small(_podO),
    0.85,
    _podZ1,
    alongZ: true,
    edge: o,
    cap0: inside,
    cap1: PaStyle(shell),
  );
  // The smoked top: a painted panel on each top face, end to end.
  for (final i in [3, 4, 5]) {
    final (x0, y0) = _podO[i];
    final (x1, y1) = _podO[i + 1];
    final l = math.sqrt(math.pow(x1 - x0, 2) + math.pow(y1 - y0, 2));
    final u = Vector3((x1 - x0) / l, (y1 - y0) / l, 0);
    final n = Vector3(u.y, -u.x, 0);
    final f = paFrame(
      Vector3((x0 + x1) / 2, (y0 + y1) / 2, 0) + n * 0.005,
      u,
      n,
      u.cross(n),
    );
    paBox(
      k,
      f,
      l - 0.02,
      0.006,
      1.64,
      _white,
      0,
      0,
      0,
      tex: 'ac_pod_glass',
      map: const TexMap(0.8, 0.8),
    );
  }
  // Inside: the seat, the console, the screen on the front wall.
  k.box(0.46, 0.64, 0.10, _rubber, 0, 0.60, 0.052, tex: 'worn', map: kgGrain);
  k.box(0.46, 0.10, 0.40, _rubber, 0, 0.33, 0.28, tex: 'worn', map: kgGrain);
  k.box(0.50, 0.06, 0.14, _black, 0, 0.66, 0.778);
  for (final (x, col) in [(-0.10, _red), (0.10, _yellow)]) {
    _button(
      k,
      Matrix4.translation(Vector3(0, 0.69, 0)) * paTurnX(-math.pi / 2),
      x,
      -0.78,
      col,
      r: 0.018,
    );
  }
  _screen(
    k,
    paFrame(
      Vector3(0, 0.95, 0.85),
      Vector3(-1, 0, 0),
      Vector3(0, 1, 0),
      Vector3(0, 0, -1),
    ),
    'ac_pod_screen_$s',
    0.34,
    0.26,
    bx: 0.24,
    y0: -0.18,
    y1: 0.18,
  );
  // The strut framing the way in, its base's vent slats.
  paPrism(
    k,
    const [
      (0.42, 0.20),
      (0.84, 0.20),
      (0.80, 0.46),
      (0.30, 1.18),
      (0.27, 1.26),
      (0.20, 1.28),
      (0.14, 1.24),
      (0.14, 1.17),
      (0.52, 0.52),
      (0.44, 0.46),
    ],
    0.624,
    0.700,
    edge: (_) => const PaStyle(0xFF9CA0AA),
    cap0: const PaStyle(_chrome),
    cap1: const PaStyle(_chrome),
  );
  for (final y in [0.26, 0.31, 0.36]) {
    k.box(0.006, 0.02, 0.26, _steel, 0.705, y, 0.62);
  }
  _sideDecal(k, 'ac_pod_side_$s', 0.70, 0.50, 0.62, 0.48, -0.42);
}

/// The pod's side picture: the shell above, the band below, the stripe
/// arcing from low at the front to high at the back.
List<int> _podShellArt(int shell, int band, int stripe) => paSideArt(
  78,
  54,
  (_podZ0, 0.20, _podZ1, 1.55),
  base: shell,
  litAbove: 1.40,
  fills: [
    ([(_podZ0, 0.20), (_podZ1, 0.20), (_podZ1, 0.80), (_podZ0, 0.80)], band),
  ],
  lines: [
    (
      const [
        (0.90, 0.62),
        (0.60, 0.66),
        (0.20, 0.76),
        (-0.20, 0.92),
        (-0.50, 1.10),
        (-0.75, 1.30),
        (-0.90, 1.45),
      ],
      stripe,
      2,
    ),
    ([(_podZ0, 0.80), (_podZ1, 0.80)], shade80(band), 1),
  ],
);

int shade80(int c) =>
    0xFF000000 |
    (((c >> 16 & 0xFF) * 0.8).round() << 16) |
    (((c >> 8 & 0xFF) * 0.8).round() << 8) |
    ((c & 0xFF) * 0.8).round();

// ================================================================= bike

/// The bike's side (z, y): the tail, the seat's well, the tank, the
/// cowl's flat head (the bars stand on it), the belly.
const _bike = <Pt>[
  (-0.95, 0.60),
  (-0.95, 0.78),
  (-0.85, 0.86),
  (-0.62, 0.84),
  (-0.52, 0.74),
  (-0.18, 0.74),
  (-0.10, 0.86),
  (0.12, 0.88),
  (0.14, 0.90),
  (0.26, 0.90),
  (0.30, 0.62),
  (0.10, 0.48),
  (-0.50, 0.46),
  (-0.80, 0.52),
];
const _bikeBox = (-0.95, 0.46, 0.30, 0.90);

/// The bike's colourways: (id, name, accent): a cream body with the
/// accent on the tank, the tail panel and the cabinet's frame.
const bikeColourways = <(String, String, int)>[
  ('yellow', 'Yellow', 0xFFF2C230),
  ('blue', 'Blue', 0xFF3A6EC8),
];

/// The bike's lean pivot, below its belly.
final _leanPivot = Vector3(0, 0.36, -0.30);

/// The sit-on motorbike (0.70 × 1.96 m base, 1.46 m): a long low black
/// base; the bike (the `bike` part, leaning on its pivot about z) with
/// its seat, tank cap, red lit tail light, footpegs, a cut-out number
/// plate decal on the tail (`ac_bike_plate`) and the handlebars (the
/// `bars` part on the bike, turning about y); in front the screen
/// cabinet on its pedestal: its sides (`ac_bike_cab`), the marquee strip
/// (`ac_bike_marquee`), the screen (`ac_bike_screen`) in its bezel,
/// vents.
void _motorbike(ShapeKit k, String s, (String, String, int) c) {
  final (id, _, accent) = c;
  const cream = PaStyle(0xFFEDE2C4, tex: 'worn', map: kgGrain);
  final acc = PaStyle(accent, tex: 'worn', map: kgGrain);
  k.box(0.70, 0.14, 1.96, 0xFF2E2A36, 0, 0.07, 0, tex: 'worn', map: kgGrain);
  for (final x in [-1.0, 1.0]) {
    for (final z in [-0.80, 0.80]) {
      k.box(0.006, 0.03, 0.03, _chrome, x * 0.355, 0.07, z);
    }
  }
  // The screen cabinet.
  k.box(0.50, 0.55, 0.36, _black, 0, 0.415, 0.78);
  paPrism(
    k,
    const [
      (0.56, 0.69),
      (0.98, 0.69),
      (0.98, 1.38),
      (0.88, 1.46),
      (0.56, 1.46),
    ],
    -0.35,
    0.35,
    edge: (i) => switch (i) {
      0 => _worn,
      4 => acc,
      _ => cream,
    },
    cap0: PaStyle(_white, tex: 'ac_bike_cab_$s'),
    cap1: PaStyle(_white, tex: 'ac_bike_cab_$s'),
    uvBox: (0.56, 0.69, 0.98, 1.46),
  );
  final face = paFrame(
    Vector3(0, 1.075, 0.56),
    Vector3(-1, 0, 0),
    Vector3(0, 1, 0),
    Vector3(0, 0, -1),
  );
  paBox(
    k,
    face,
    0.62,
    0.08,
    0.006,
    _white,
    0,
    0.32,
    0.005,
    group: 'glow',
    tex: 'ac_bike_marquee_$s',
    map: const TexMap(0.62, 0.08, u0: -0.31, v0: 0.04),
  );
  _screen(
    k,
    face,
    'ac_bike_screen_$s',
    0.40,
    0.30,
    y: 0.06,
    bx: 0.27,
    y0: -0.14,
    y1: 0.26,
  );
  for (final x in [-0.16, 0.16]) {
    for (final y in [-0.20, -0.23, -0.26]) {
      paBox(k, face, 0.12, 0.012, 0.006, _ink, x, y, 0.005);
    }
  }
  // The pivot: a pedestal and the axle across it.
  paDrum(
    k,
    Matrix4.translation(Vector3(0, 0, -0.30)),
    0.16,
    0.14,
    0.3138,
    _black,
  );
  paDrum(
    k,
    Matrix4.translation(Vector3(0, 0.36, -0.42)) * paTurnX(math.pi / 2),
    0.05,
    0,
    0.24,
    _steel,
    phase: math.pi / 8,
    bottom: true,
  );
  // The bike, leaning on the axle.
  k.movable(
    'bike',
    Movable(_leanPivot.clone(), axis: Vector3(0, 0, 1), angle: 0.26),
  );
  paPrism(
    k,
    _bike,
    -0.17,
    0.17,
    group: 'bike',
    edge: (i) => switch (i) {
      4 || 11 || 12 => _worn,
      5 || 6 || 7 || 8 => acc,
      _ => cream,
    },
    cap0: PaStyle(_white, tex: 'ac_bike_body_$id'),
    cap1: PaStyle(_white, tex: 'ac_bike_body_$id'),
    uvBox: _bikeBox,
  );
  paPrism(
    k,
    const [
      (-0.515, 0.742),
      (-0.185, 0.742),
      (-0.16, 0.79),
      (-0.22, 0.83),
      (-0.50, 0.84),
      (-0.555, 0.80),
    ],
    -0.15,
    0.15,
    group: 'bike',
    edge: (_) => const PaStyle(_rubber, tex: 'worn', map: kgGrain),
    cap0: const PaStyle(_rubber),
    cap1: const PaStyle(_rubber),
  );
  paBox(
    k,
    paFrame(
      Vector3(0, 0.69, -0.95),
      Vector3(-1, 0, 0),
      Vector3(0, 1, 0),
      Vector3(0, 0, -1),
    ),
    0.22,
    0.08,
    0.012,
    _red,
    0,
    0,
    0.008,
    group: 'bike',
    lit: true,
  );
  paDrum(
    k,
    paOnFace(_bike[6], _bike[7], t: 0.4, hint: (0, 1)) * paTurnX(math.pi / 2),
    0.035,
    0,
    0.010,
    _chrome,
    group: 'bike',
  );
  for (final x in [-1.0, 1.0]) {
    k.box(0.10, 0.03, 0.06, _chrome, x * 0.222, 0.50, -0.36, group: 'bike');
  }
  _sideDecal(
    k,
    'ac_bike_plate_$s',
    0.22,
    0.18,
    0.17,
    0.64,
    -0.78,
    group: 'bike',
  );
  // The handlebars, turning on the cowl's head.
  k.movable(
    'bars',
    Movable(
      Vector3(0, 0.90, 0.20),
      axis: Vector3(0, 1, 0),
      parent: 'bike',
      angle: 0.45,
    ),
  );
  paDrum(
    k,
    Matrix4.translation(Vector3(0, 0, 0.20)),
    0.03,
    0.90,
    0.96,
    _steel,
    group: 'bars',
  );
  k.box(0.56, 0.035, 0.035, _steel, 0, 0.9775, 0.20, group: 'bars');
  for (final x in [-1.0, 1.0]) {
    paDrum(
      k,
      Matrix4.translation(Vector3(x * 0.28, 0.9775, 0.20)) *
          paTurnZ(-x * math.pi / 2),
      0.02,
      0,
      0.10,
      _rubber,
      group: 'bars',
    );
  }
}

/// The bike's side picture: cream, the accent on the tail panel and the
/// tank, a stripe low along the side.
List<int> _bikeBodyArt(int accent) => paSideArt(
  50,
  18,
  _bikeBox,
  base: 0xFFEDE2C4,
  shadeBelow: 0.52,
  fills: [
    (
      const [
        (-0.93, 0.62),
        (-0.66, 0.62),
        (-0.56, 0.74),
        (-0.62, 0.84),
        (-0.85, 0.86),
        (-0.93, 0.78),
      ],
      accent,
    ),
    (
      const [
        (-0.18, 0.74),
        (-0.10, 0.86),
        (0.12, 0.88),
        (0.20, 0.90),
        (0.12, 0.70),
      ],
      accent,
    ),
  ],
  lines: [
    (
      const [(-0.80, 0.56), (-0.40, 0.54), (0.0, 0.60), (0.22, 0.70)],
      accent,
      2,
    ),
  ],
);

// ============================================================ motion sim

/// The sim's tub pivot (a ball on its column) and how far a game turns
/// it: yaw (about y), pitch (about x, on the yaw), roll (about z, on the
/// pitch: the tub itself).
final _simPivot = Vector3(0, 0.75, 0);
const simYaw = 0.35, simPitch = 0.15, simRoll = 0.15;
const _simBox = (-1.0, 0.86, 1.0, 1.98);
const _gold = 0xFFC8A040;

/// The motion simulator (2.5 m octagonal plinth, the bars 2.45 m up):
/// the gold plinth with its black foot and a vent plate, a turntable,
/// four rams and the column with its ball; on it the tub (the `yaw`,
/// `pitch` and `tub` parts, each on the last): its hull, low sills, the
/// rear block and the hood (their sides one picture: `ac_sim_side`, the
/// silver and red stripe), blue lit vents, two chrome roll bars on
/// brackets, the bucket seat, the foot plate, the console with a flight
/// stick (red button), a throttle and two lit button panels, the screen
/// (`ac_sim_screen`) in the hood's bezel.
void _sim(ShapeKit k, String s) {
  // The plinth.
  const ph = math.pi / 8;
  paMesh(
    k,
    kgLoft(
      const [KgRing(0, 1.24, 1.24), KgRing(0.04, 1.24, 1.24)],
      8,
      phase: ph,
    ),
    _black,
    Matrix4.identity(),
  );
  paMesh(
    k,
    kgLoft(
      const [
        KgRing(0.04, 1.24, 1.24),
        KgRing(0.18, 1.24, 1.24),
        KgRing(0.26, 1.10, 1.10),
      ],
      8,
      phase: ph,
      apexY: 0.26,
    ),
    _gold,
    Matrix4.identity(),
  );
  const face = 1.24 * 0.92388;
  k.box(0.40, 0.09, 0.008, 0xFF4A4652, 0, 0.11, face + 0.006);
  for (final y in [0.09, 0.11, 0.13]) {
    k.box(0.22, 0.010, 0.003, _ink, 0, y, face + 0.0115);
  }
  // The turntable, the rams, the column and its ball.
  paDrum(k, Matrix4.identity(), 0.62, 0.26, 0.36, _black, sides: 16);
  for (var i = 0; i < 4; i++) {
    final a = math.pi / 4 + i * math.pi / 2;
    final x = math.sin(a) * 0.45, z = math.cos(a) * 0.45;
    k.box(0.09, 0.16, 0.09, _steel, x, 0.44, z);
    k.box(0.035, 0.14, 0.035, _chrome, x, 0.59, z);
  }
  paDrum(k, Matrix4.identity(), 0.06, 0.36, 0.67, _steel, top: false);
  paBall(k, Matrix4.identity(), 0.08, 0.75, _chrome);
  // The tub's three turns, each on the last.
  k.movable(
    'yaw',
    Movable(_simPivot.clone(), axis: Vector3(0, 1, 0), angle: simYaw),
  );
  k.movable(
    'pitch',
    Movable(
      _simPivot.clone(),
      axis: Vector3(1, 0, 0),
      parent: 'yaw',
      angle: simPitch,
    ),
  );
  k.movable(
    'tub',
    Movable(
      _simPivot.clone(),
      axis: Vector3(0, 0, 1),
      parent: 'pitch',
      angle: simRoll,
    ),
  );
  const g = 'tub';
  final side = PaStyle(_white, tex: 'ac_sim_side_$s');
  void block(
    List<Pt> p,
    double x0,
    double x1, {
    bool outer0 = true,
    bool outer1 = true,
  }) => paPrism(
    k,
    p,
    x0,
    x1,
    group: g,
    edge: (_) => _worn,
    cap0: outer0 ? side : const PaStyle(_black),
    cap1: outer1 ? side : const PaStyle(_black),
    uvBox: _simBox,
  );
  block(
    const [
      (-0.60, 0.86),
      (0.60, 0.86),
      (1.00, 0.98),
      (1.00, 1.12),
      (-1.00, 1.12),
      (-1.00, 0.98),
    ],
    -0.50,
    0.50,
  );
  block(
    const [
      (0.40, 1.12),
      (1.00, 1.12),
      (1.00, 1.86),
      (0.88, 1.98),
      (0.60, 1.98),
      (0.52, 1.88),
      (0.56, 1.42),
      (0.40, 1.40),
    ],
    -0.50,
    0.50,
  );
  block(
    const [
      (-1.00, 1.12),
      (-0.62, 1.12),
      (-0.66, 1.50),
      (-0.80, 1.62),
      (-1.00, 1.62),
    ],
    -0.50,
    0.50,
  );
  for (final sx in [-1.0, 1.0]) {
    block(
      const [(-0.62, 1.12), (0.40, 1.12), (0.40, 1.36), (-0.62, 1.30)],
      sx * 0.42,
      sx * 0.50,
      outer0: false,
    );
  }
  // Blue lit vents on the hood and the rear block.
  for (final sx in [-1.0, 1.0]) {
    for (final (i, y) in [1.55, 1.62, 1.69].indexed) {
      k.box(
        0.008,
        0.035,
        0.22,
        0xFF3A6EE8,
        sx * 0.506,
        y,
        0.80,
        group: g,
        lit: true,
      );
      k.box(
        0.008,
        0.035,
        0.18,
        0xFF3A6EE8,
        sx * 0.506,
        1.25 + i * 0.07,
        -0.84,
        group: g,
        lit: true,
      );
    }
  }
  // The roll bars on their brackets.
  for (final x in [-0.30, 0.30]) {
    k.box(0.10, 0.06, 0.10, _chrome, x, 1.65, -0.85, group: g);
    k.box(0.10, 0.06, 0.10, _chrome, x, 2.01, 0.74, group: g);
    Vector3 q(double t) {
      final a = (-0.85, 1.76), b = (-0.25, 2.78), c = (0.74, 2.12);
      final u = 1 - t;
      return Vector3(
        x,
        u * u * a.$2 + 2 * u * t * b.$2 + t * t * c.$2,
        u * u * a.$1 + 2 * u * t * b.$1 + t * t * c.$1,
      );
    }

    k.mesh(
      paTube(
        [
          Vector3(x, 1.68, -0.85),
          for (var i = 0; i <= 14; i++) q(i / 14),
          Vector3(x, 2.04, 0.74),
        ],
        0.035,
        Vector3(1, 0, 0),
      ),
      0xFFD8E0EA,
      group: g,
    );
  }
  // The seat, the foot plate.
  k.box(
    0.44,
    0.10,
    0.44,
    _rubber,
    0,
    1.17,
    -0.30,
    group: g,
    tex: 'worn',
    map: kgGrain,
  );
  k.box(
    0.46,
    0.78,
    0.12,
    _rubber,
    0,
    1.62,
    -0.53,
    group: g,
    turnX: -0.2,
    tex: 'worn',
    map: kgGrain,
  );
  k.box(0.40, 0.012, 0.26, _chrome, 0, 1.128, 0.24, group: g);
  for (final z in [0.16, 0.24, 0.32]) {
    k.box(0.34, 0.004, 0.012, _steel, 0, 1.136, z, group: g);
  }
  // The console: the stick, the throttle, the lit button panels.
  final c = paOnFace((0.40, 1.40), (0.56, 1.42), hint: (0, 1));
  Matrix4 up(double x, double y, double z) =>
      c * Matrix4.translation(Vector3(x, y, z)) * paTurnX(math.pi / 2);
  paDrum(k, up(0.15, 0, 0), 0.04, 0, 0.015, _ink, group: g);
  paDrum(k, up(0.15, 0, 0), 0.014, 0.015, 0.13, _steel, group: g);
  paBox(k, c, 0.04, 0.035, 0.08, _ink, 0.15, 0, 0.17, group: g);
  paDrum(k, up(0.15, 0, 0.21), 0.012, 0, 0.01, _red, group: g);
  paBox(k, c, 0.06, 0.14, 0.01, _ink, -0.18, 0, 0.007, group: g);
  paDrum(k, up(-0.18, 0, 0.012), 0.010, 0, 0.07, _chrome, group: g);
  paBox(k, c, 0.08, 0.025, 0.025, _chrome, -0.18, 0, 0.0945, group: g);
  for (final x in [-0.03, 0.31]) {
    paBox(k, c, 0.10, 0.06, 0.006, _ink, x, 0.02, 0.005, group: g);
    for (var i = 0; i < 4; i++) {
      paBox(
        k,
        c,
        0.018,
        0.018,
        0.006,
        [_red, 0xFFFF8A2A, 0xFFEDE2C4, _red][i],
        x - 0.03 + (i % 2) * 0.06,
        0.02 + (i ~/ 2 * 2 - 1) * 0.014,
        0.011,
        group: g,
        lit: true,
      );
    }
  }
  // The screen, in the hood's bezel.
  final sf = paOnFace((0.56, 1.42), (0.52, 1.88), hint: (-1, 0));
  paBox(
    k,
    sf,
    0.44,
    0.33,
    0.006,
    _white,
    0,
    0,
    0.005,
    group: g,
    lit: true,
    tex: 'ac_sim_screen_$s',
    map: const TexMap(0.44, 0.33, u0: -0.22, v0: 0.165),
  );
  _brokenGlass(k, sf, 'ac_sim_broken_$s', 0.44, 0.33, group: g);
  const ox = 0.225, oy = 0.17, bx = 0.30, depth = 0.03;
  paBox(
    k,
    sf,
    bx * 2,
    0.22 - oy,
    depth,
    _ink,
    0,
    (0.22 + oy) / 2,
    0.017,
    group: g,
  );
  paBox(
    k,
    sf,
    bx * 2,
    0.22 - oy,
    depth,
    _ink,
    0,
    -(0.22 + oy) / 2,
    0.017,
    group: g,
  );
  for (final sx in [-1.0, 1.0]) {
    paBox(
      k,
      sf,
      bx - ox,
      oy * 2,
      depth,
      _ink,
      sx * (bx + ox) / 2,
      0,
      0.017,
      group: g,
    );
  }
}

/// The sim's side picture: black, a silver stripe with a red line under
/// it from the sill up the hood (trim, not a game's art).
Uint32List _simSideArt() => paSideArt(
  80,
  45,
  _simBox,
  base: _black,
  litAbove: 1.80,
  lines: [
    (const [(-0.62, 1.21), (0.48, 1.21), (0.80, 1.44)], 0xFFC8D0DA, 3),
    (const [(-0.62, 1.15), (0.50, 1.15), (0.86, 1.40)], 0xFFC8343C, 1),
  ],
);

/// Queue posts: two chrome posts on weighted bases, a red rope sagging
/// between them (its ends clear of the posts).
void _stanchions(ShapeKit k) {
  for (final x in [-0.60, 0.60]) {
    final at = Matrix4.translation(Vector3(x, 0, 0));
    paDrum(k, at, 0.14, 0, 0.03, _chrome, sides: 12);
    paDrum(k, at, 0.025, 0.03, 0.91, _chrome, sides: 8, top: false);
    paBall(k, at, 0.04, 0.95, _chrome);
  }
  const x0 = -0.60 + 0.025 + 0.022, x1 = 0.60 - 0.025 - 0.022;
  k.mesh(
    paTube(
      [
        for (var i = 0; i <= 12; i++)
          () {
            final t = i / 12, x = x0 + (x1 - x0) * t;
            return Vector3(x, 0.84 - 0.16 * 4 * t * (1 - t), 0);
          }(),
      ],
      0.02,
      Vector3(0, 0, 1),
    ),
    0xFFB82E3A,
  );
}

// ============================================================ textures

/// Every arcade picture (spread into roomTextures).
final arcadeTextures = <String, RoomTexture>{
  for (final s in arcadeArtSets) ...{
    'ac_up_marquee_$s': RoomTexture.drawn(
      'ac_up_marquee_$s',
      48,
      14,
      () => blankMarqueeArt(48, 14),
    ),
    'ac_up_screen_$s': RoomTexture.drawn(
      'ac_up_screen_$s',
      32,
      24,
      () => blankScreenArt(32, 24),
    ),
    'ac_up_panel_$s': RoomTexture.drawn(
      'ac_up_panel_$s',
      48,
      17,
      () => blankPanelArt(48, 17),
    ),
    'ac_up_side_$s': RoomTexture.drawn(
      'ac_up_side_$s',
      36,
      76,
      () => blankSideArt(36, 76),
    ),
    'ac_drv_screen_$s': RoomTexture.drawn(
      'ac_drv_screen_$s',
      32,
      24,
      () => blankScreenArt(32, 24),
    ),
    'ac_drv_strip_$s': RoomTexture.drawn(
      'ac_drv_strip_$s',
      40,
      6,
      () => blankStripArt(40, 6),
    ),
    'ac_drv_side_$s': RoomTexture.drawn(
      'ac_drv_side_$s',
      32,
      29,
      () => clearArt(32, 29),
    ),
    'ac_pod_screen_$s': RoomTexture.drawn(
      'ac_pod_screen_$s',
      32,
      24,
      () => blankScreenArt(32, 24),
    ),
    'ac_pod_side_$s': RoomTexture.drawn(
      'ac_pod_side_$s',
      40,
      28,
      () => clearArt(40, 28),
    ),
    'ac_bike_screen_$s': RoomTexture.drawn(
      'ac_bike_screen_$s',
      32,
      24,
      () => blankScreenArt(32, 24),
    ),
    'ac_bike_marquee_$s': RoomTexture.drawn(
      'ac_bike_marquee_$s',
      48,
      8,
      () => blankMarqueeArt(48, 8),
    ),
    'ac_bike_plate_$s': RoomTexture.drawn(
      'ac_bike_plate_$s',
      16,
      14,
      () => clearArt(16, 14),
    ),
    'ac_bike_cab_$s': RoomTexture.drawn(
      'ac_bike_cab_$s',
      20,
      36,
      () => blankSideArt(20, 36, base: 0xFFEDE2C4),
    ),
    'ac_sim_screen_$s': RoomTexture.drawn(
      'ac_sim_screen_$s',
      36,
      27,
      () => blankScreenArt(36, 27),
    ),
    'ac_sim_side_$s': RoomTexture.drawn('ac_sim_side_$s', 80, 45, _simSideArt),
    // (A broken cabinet's cracked dead screens.)
    for (final (c, w, h) in [
      ('up', 32, 24),
      ('drv', 32, 24),
      ('pod', 32, 24),
      ('bike', 32, 24),
      ('sim', 36, 27),
    ])
      'ac_${c}_broken_$s': RoomTexture.drawn(
        'ac_${c}_broken_$s',
        w,
        h,
        () => brokenScreenArt(w, h),
      ),
  },
  for (final (c, _, shell, stripe) in driverColourways)
    'ac_drv_shell_$c': RoomTexture.drawn(
      'ac_drv_shell_$c',
      72,
      66,
      () => _u32(_drvShellArt(shell, stripe)),
    ),
  for (final (c, _, shell, band, stripe) in podColourways)
    'ac_pod_shell_$c': RoomTexture.drawn(
      'ac_pod_shell_$c',
      78,
      54,
      () => _u32(_podShellArt(shell, band, stripe)),
    ),
  for (final (c, _, accent) in bikeColourways)
    'ac_bike_body_$c': RoomTexture.drawn(
      'ac_bike_body_$c',
      50,
      18,
      () => _u32(_bikeBodyArt(accent)),
    ),
  'ac_pod_glass': RoomTexture.drawn('ac_pod_glass', 32, 32, podGlassArt),
  ..._floorTextures,
  ..._moreTextures,
  ..._racerTextures,
  ...arcadeCarTextures,
};

Uint32List _u32(List<int> l) => l is Uint32List ? l : Uint32List.fromList(l);

// ============================================================ catalogue

const _screenLight = LightTag(0, 1.2, 0.3, colour: 0xFF6A88E0, range: 3);

/// The arcade's cabinets: every one in every artwork set (and colourway).
final arcadeObjects = <RoomObjectType>[
  for (final s in arcadeArtSets) ...[
    RoomObjectType(
      'acUpright${_cap(s)}',
      'Arcade upright: $s',
      'Arcade',
      2,
      2,
      1.86,
      (k) => _upright(k, s),
      tags: const RoomTags(
        light: LightTag(0, 1.32, 0.40, colour: 0xFF6A88E0, range: 3),
        sound: 'arcade',
      ),
    ),
    for (final (c, name, shell, _) in driverColourways)
      RoomObjectType(
        'acDriver${_cap(c)}${_cap(s)}',
        'Arcade driver: $name, $s',
        'Arcade',
        2,
        4,
        1.80,
        (k) => _driver(k, s, shell),
        tags: const RoomTags(
          light: LightTag(0, 1.16, 0.30, colour: 0xFF6A88E0, range: 3),
          seats: [SeatSpot(0, 0.54, -0.34)],
          sound: 'arcade',
        ),
      ),
    for (final c in podColourways)
      RoomObjectType(
        'acPod${_cap(c.$1)}${_cap(s)}',
        'Arcade pod: ${c.$2}, $s',
        'Arcade',
        3,
        4,
        1.56,
        (k) => _pod(k, s, c),
        tags: const RoomTags(
          light: LightTag(0, 0.95, 0.70, colour: 0xFF5A78E8, range: 3),
          seats: [SeatSpot(0, 0.40, 0.28)],
          sound: 'arcade',
        ),
      ),
    for (final c in bikeColourways)
      RoomObjectType(
        'acBike${_cap(c.$1)}${_cap(s)}',
        'Arcade motorbike: ${c.$2}, $s',
        'Arcade',
        2,
        4,
        1.46,
        (k) => _motorbike(k, s, c),
        tags: const RoomTags(
          light: _screenLight,
          seats: [SeatSpot(0, 0.84, -0.36, part: 'bike')],
          sound: 'arcade',
        ),
      ),
    RoomObjectType(
      'acSim${_cap(s)}',
      'Arcade motion sim: $s',
      'Arcade',
      5,
      5,
      2.50,
      (k) => _sim(k, s),
      tags: const RoomTags(
        light: LightTag(0, 1.65, 0.45, colour: 0xFF5A78E8, range: 3),
        seats: [SeatSpot(0, 1.24, -0.28, part: 'tub')],
        sound: 'arcade',
      ),
    ),
  ],
  RoomObjectType(
    'acStanchions',
    'Queue posts and rope',
    'Arcade',
    3,
    1,
    0.99,
    _stanchions,
  ),
  ..._floorObjects,
  ..._moreObjects,
  ..._racerObjects,
];
