/// The mall's boat pond (after the owner's rides pack concepts 09 and 11):
/// round ponds with a red-brick rim and dark teal water in two sizes,
/// plain or with the cream post railing on the rim; the railing on its
/// own (a 2 m run, an end post); a fountain jet with ripple rings; the
/// lighthouse island (a pink low-poly rock, a cream and charcoal
/// striped lighthouse with its lamp room, a keeper's cabin at its foot).
///
/// Data for games (the `water` tag, [WaterTag]): a pond's water surface
/// height, the water's radius and the rim's top; the island's outline at
/// the waterline, its rock's top and its buildings' blocks. A pond is a
/// surface at its water height, so the island and the fountain (small
/// things) stand on it, floating at the waterline. The fountain and the
/// lighthouse are `off` or `running`: running, the jet's drops bob and
/// turn and its rings ripple round, the lamp room lights and its beam
/// glint turns.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'kg_shapes.dart';
import 'pa_kit.dart';
import 'pond_arcade_graphics.dart';
import 'skater_art.dart';

/// Water data for games (exported as the `water` tag; object space,
/// metres): a pond's water [surface] height over the floor, the water's
/// [radius] and the [rim]'s top; an island's [outline] at the waterline
/// ([x, z] points round it), its rock's [top] over the water and its
/// buildings' [solids] (x0, z0, x1, z1, height over the water); a
/// fountain's spray [radius].
class WaterTag {
  const WaterTag({
    this.surface,
    this.radius,
    this.rim,
    this.outline = const [],
    this.top,
    this.solids = const [],
  });
  final double? surface, radius, rim, top;
  final List<(double, double)> outline;
  final List<(double, double, double, double, double)> solids;

  Map<String, Object?> toJson() => {
    'surface': ?surface,
    'radius': ?radius,
    'rim': ?rim,
    if (outline.isNotEmpty)
      'outline': [
        for (final (x, z) in outline) [x, z],
      ],
    'top': ?top,
    if (solids.isNotEmpty)
      'solids': [
        for (final (x0, z0, x1, z1, h) in solids) [x0, z0, x1, z1, h],
      ],
  };
}

/// The water's surface above the floor, the rim's top.
const pondWaterY = 0.32, pondRimY = 0.52;

const _cream = paCream, _blueCap = 0xFF8EC4DC;
const _capBrick = 0xFFB45A4C;

// ================================================================== pond

/// A round pond of radius [r] (to the rim's outside): the brick wall,
/// its rounded cap, the water inside; with [railed] the railing round
/// the cap.
void _pond(ShapeKit k, double r, {bool railed = false}) {
  final ro = r - 0.02, ri = r - 0.28;
  final n = math.max(16, (2 * math.pi * r / 1.0).round());
  // The wall: brick outside from the floor, inside from the water up.
  k.mesh(
    kgLoft([KgRing(0, ro, ro), KgRing(0.46, ro, ro)], n, mu: 1.0, mv: 0.5),
    0xFFFFFFFF,
    tex: 'pd_brick',
    map: const TexMap.mesh(),
  );
  k.mesh(
    kgLoft(
      [KgRing(pondWaterY, ri, ri), KgRing(0.46, ri, ri)],
      n,
      mu: 1.0,
      mv: 0.5,
      inward: true,
    ),
    0xFFFFFFFF,
    tex: 'pd_brick',
    map: const TexMap.mesh(),
  );
  // The cap, 2 cm over the wall both sides.
  final c0 = ri - 0.02;
  for (final rings in [
    [KgRing(0.46, r, r), KgRing(pondRimY, r, r)],
    [KgRing(pondRimY, r, r), KgRing(pondRimY, c0, c0)],
    [KgRing(0.46, ro, ro), KgRing(0.46, r, r)],
    [KgRing(0.46, c0, c0), KgRing(0.46, ri, ri)],
  ]) {
    k.mesh(kgLoft(rings, n), _capBrick);
  }
  k.mesh(
    kgLoft([KgRing(0.46, c0, c0), KgRing(pondRimY, c0, c0)], n, inward: true),
    _capBrick,
  );
  // The water: rings in to the middle (big faces sort better cut up).
  for (var i = 0; i < 4; i++) {
    final a = ri * (4 - i) / 4, b = ri * (3 - i) / 4;
    k.mesh(
      _flat(b, a, pondWaterY, n),
      0xFFFFFFFF,
      tex: 'pd_water',
      map: const TexMap(1.0, 1.0),
    );
  }
  if (!railed) return;
  final rp = r - 0.15;
  final posts = math.max(8, (2 * math.pi * rp / 1.2).round());
  for (var i = 0; i < posts; i++) {
    final a = i * 2 * math.pi / posts, b = (i + 1) * 2 * math.pi / posts;
    final p = Vector3(math.sin(a) * rp, 0, math.cos(a) * rp);
    final q = Vector3(math.sin(b) * rp, 0, math.cos(b) * rp);
    _post(k, p.x, p.z, pondRimY, 0.70);
    _rails(k, p, q, pondRimY, 0.70, trimStart: 0.091, trimEnd: 0.091);
  }
}

/// A flat ring (water) from [r0] to [r1] at [y] (cut into sectors).
Mesh _flat(double r0, double r1, double y, int n) => paAnnulus(r0, r1, y, n);

/// A railing post at ([x], [z]) standing on [y0], [h] tall: a fat cream
/// octagon with a light blue cap and knob.
void _post(ShapeKit k, double x, double z, double y0, double h) {
  final at = Matrix4.translation(Vector3(x, 0, z));
  final top = y0 + h;
  paMesh(
    k,
    kgLoft(
      [KgRing(y0, 0.085, 0.085), KgRing(top, 0.085, 0.085)],
      8,
      mu: 0.3,
      mv: 0.5,
    ),
    _cream,
    at,
    tex: 'worn',
    map: kgGrain,
  );
  paMesh(
    k,
    kgLoft(
      [
        KgRing(top, 0.10, 0.10),
        KgRing(top + 0.05, 0.10, 0.10),
        KgRing(top + 0.08, 0.06, 0.06),
      ],
      8,
      apexY: top + 0.09,
    ),
    _blueCap,
    at,
  );
  paMesh(
    k,
    kgLoft([KgRing(top, 0.085, 0.085), KgRing(top, 0.10, 0.10)], 8),
    _blueCap,
    at,
  );
}

/// The rails from post [p] toward [q] standing on [y0] for posts [h]
/// tall: a top and a bottom rail and pickets between, [trimStart] and
/// [trimEnd] short of the ends (the posts' room).
void _rails(
  ShapeKit k,
  Vector3 p,
  Vector3 q,
  double y0,
  double h, {
  required double trimStart,
  required double trimEnd,
}) {
  final dir = (q - p)..normalize();
  final full = (q - p).length;
  final l = full - trimStart - trimEnd;
  final mid = p + dir * (trimStart + l / 2);
  final turn = math.atan2(dir.x, dir.z);
  final f = Matrix4.compose(
    Vector3(mid.x, 0, mid.z),
    Quaternion.axisAngle(Vector3(0, 1, 0), turn),
    Vector3.all(1),
  );
  final top = y0 + h - 0.10, low = y0 + 0.14;
  paBox(k, f, 0.06, 0.05, l, _cream, 0, top, 0, tex: 'worn', map: kgGrain);
  paBox(k, f, 0.05, 0.04, l, _cream, 0, low, 0, tex: 'worn', map: kgGrain);
  final span = (top - 0.025) - (low + 0.02);
  final n = math.max(1, (l / 0.13).round());
  for (var j = 1; j < n; j++) {
    paBox(
      k,
      f,
      0.025,
      span,
      0.025,
      _cream,
      0,
      low + 0.02 + span / 2,
      -l / 2 + j * l / n,
    );
  }
}

// ============================================================== fountain

/// The fountain (standing on the water): a dark nozzle, a pink lit
/// glow on the water round it, the jet (lit), a crown of spray and a
/// ring of falling drops (bobbing and turning while it runs), two
/// ripple rings turning opposite ways.
void _fountain(ShapeKit k) {
  const jet = 0xFFDCF4F8;
  paDrum(k, Matrix4.identity(), 0.08, 0.002, 0.04, 0xFF4A4652, sides: 10);
  k.mesh(paAnnulus(0.10, 0.22, 0.004, 12), 0xFFF07AA8, lit: true);
  k.mesh(
    kgLoft(
      const [
        KgRing(0.04, 0.035, 0.035),
        KgRing(0.90, 0.025, 0.025),
        KgRing(1.10, 0.04, 0.04),
      ],
      8,
      apexY: 1.12,
    ),
    jet,
    lit: true,
  );
  k.movable('spray', Movable(Vector3(0, 1.26, 0), bob: 0.05, rate: 1.3));
  paMesh(
    k,
    kgLoft(
      const [
        KgRing(1.20, 0.03, 0.03),
        KgRing(1.26, 0.09, 0.09),
        KgRing(1.31, 0.06, 0.06),
      ],
      8,
      apexY: 1.34,
    ),
    jet,
    Matrix4.identity(),
    group: 'spray',
    lit: true,
  );
  paMesh(
    k,
    kgLoft(const [KgRing(1.20, 0.03, 0.03)], 8, apexY: 1.19, inward: true),
    jet,
    Matrix4.identity(),
    group: 'spray',
    lit: true,
  );
  k.movable(
    'drops',
    Movable(
      Vector3.zero(),
      axis: Vector3(0, 1, 0),
      rpm: 10,
      bob: 0.03,
      rate: 0.9,
    ),
  );
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4, r = 0.18 + 0.04 * (i % 3);
    k.box(
      0.035,
      0.035,
      0.035,
      jet,
      math.sin(a) * r,
      0.20 + 0.09 * (i % 4),
      math.cos(a) * r,
      group: 'drops',
      turnY: a,
      lit: true,
    );
  }
  for (final (g, r0, r1, rpm) in [
    ('ripple1', 0.34, 0.38, 4.0),
    ('ripple2', 0.56, 0.60, -3.0),
  ]) {
    k.movable(g, Movable(Vector3.zero(), axis: Vector3(0, 1, 0), rpm: rpm));
    k.mesh(
      paAnnulus(r0, r1, 0.004, 24, uRepeat: 4),
      0xFFFFFFFF,
      group: g,
      tex: 'pd_ripple',
      map: const TexMap.mesh(),
    );
  }
}

// ============================================================ lighthouse

/// The rock's outline (radius factors round it), its size and its top.
const _rockR = [
  1.0,
  0.93,
  1.05,
  0.9,
  0.98,
  1.06,
  0.92,
  1.0,
  0.95,
  1.04,
  0.9,
  0.97,
];
const _rockRx = 1.70, _rockRz = 1.25, _rockTop = 0.30;
const _lumpR = [1.0, 1.08, 0.94, 1.02, 0.9, 1.05, 0.96, 1.0];
const _rockShades = [0xFF9A7078, 0xFF8A6068, 0xFFA47C84];

/// Where the lighthouse stands on the rock (its plinth's middle).
const _lx = -0.35, _lz = -0.20;

/// The lighthouse island (3.4 × 2.5 m, the lamp 3.1 m over the water):
/// the rock in two tiers, the keeper's base (a square plank house with
/// charcoal corners and eave), the tower in cream planks with charcoal
/// battens, the gallery, the lamp room (lit amber) with its mullions,
/// the roof and finial; a turning beam glint; the cabin at the tower's
/// foot with its gable roof, door and window.
void _lighthouse(ShapeKit k) {
  paRock(
    k,
    _rockR,
    const [(0.002, 1.0), (0.16, 0.98), (_rockTop, 0.90)],
    rx: _rockRx,
    rz: _rockRz,
    shades: _rockShades,
    topColour: 0xFFB08890,
  );
  paRock(
    k,
    _lumpR,
    const [(_rockTop, 1.0), (0.48, 0.85)],
    rx: 0.50,
    rz: 0.55,
    cx: 0.75,
    cz: -0.05,
    shades: _rockShades,
    topColour: 0xFFB89098,
  );
  // The keeper's base.
  final at = Matrix4.translation(Vector3(_lx, 0, _lz));
  paBox(
    k,
    at,
    0.80,
    0.80,
    0.80,
    0xFFFFFFFF,
    0,
    0.70,
    0,
    tex: 'pd_plank',
    map: const TexMap(0.8, 0.8),
  );
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      paBox(k, at, 0.04, 0.80, 0.04, paCharcoal, sx * 0.39, 0.70, sz * 0.39);
    }
  }
  paBox(k, at, 0.88, 0.05, 0.88, paCharcoal, 0, 1.125, 0);
  // The tower.
  paMesh(
    k,
    paFacets(
      const [(1.15, 0.30), (2.55, 0.20)],
      8,
      phase: math.pi / 8,
      mv: 0.8,
    ),
    0xFFFFFFFF,
    at,
    tex: 'pd_tower',
  );
  // The gallery: charcoal round its edge, cream top.
  paMesh(
    k,
    kgLoft(
      const [KgRing(2.55, 0.36, 0.36), KgRing(2.63, 0.36, 0.36)],
      8,
      phase: math.pi / 8,
    ),
    paCharcoal,
    at,
  );
  paMesh(
    k,
    kgLoft(
      const [KgRing(2.63, 0.36, 0.36)],
      8,
      phase: math.pi / 8,
      apexY: 2.63,
    ),
    _cream,
    at,
  );
  paMesh(
    k,
    kgLoft(
      const [KgRing(2.55, 0.36, 0.36)],
      8,
      phase: math.pi / 8,
      apexY: 2.55,
      inward: true,
    ),
    paCharcoal,
    at,
  );
  // The lamp room and its mullions.
  paMesh(
    k,
    kgLoft(
      const [KgRing(2.63, 0.19, 0.19), KgRing(2.88, 0.19, 0.19)],
      8,
      phase: math.pi / 8,
    ),
    0xFFFFD27A,
    at,
    lit: true,
  );
  for (var j = 0; j < 8; j++) {
    final t = math.pi / 8 + j * math.pi / 4;
    paBox(
      k,
      at,
      0.022,
      0.25,
      0.022,
      paCharcoal,
      math.sin(t) * 0.205,
      2.755,
      math.cos(t) * 0.205,
      turn: paTurnY(t),
    );
  }
  // The roof and finial.
  paMesh(
    k,
    kgLoft(
      const [KgRing(2.88, 0.27, 0.27), KgRing(2.92, 0.27, 0.27)],
      8,
      phase: math.pi / 8,
      apexY: 3.10,
    ),
    paCharcoal,
    at,
  );
  paMesh(
    k,
    kgLoft(
      const [KgRing(2.88, 0.27, 0.27)],
      8,
      phase: math.pi / 8,
      apexY: 2.88,
      inward: true,
    ),
    paCharcoal,
    at,
  );
  const fr = 0.022, fy = 3.10 - fr / 0.27 * 0.18;
  paDrum(k, at, fr, fy, 3.14, paCharcoal, phase: math.pi / 8);
  paBall(k, at, 0.035, 3.175, paCharcoal);
  // The beam glint, turning round the lamp.
  k.movable(
    'beam',
    Movable(Vector3(_lx, 2.75, _lz), axis: Vector3(0, 1, 0), rpm: 5),
  );
  for (final a in [0.0, math.pi]) {
    k.box(
      0.06,
      0.12,
      0.008,
      0xFFFFF4C8,
      _lx + math.sin(a) * 0.27,
      2.75,
      _lz + math.cos(a) * 0.27,
      group: 'beam',
      turnY: a,
      lit: true,
    );
  }
  // The cabin: a house-shaped prism from 2 mm off the base's front.
  const cz0 = _lz + 0.40 + 0.002, cz1 = 0.61;
  paPrism(
    k,
    const [
      (-0.35, _rockTop),
      (0.35, _rockTop),
      (0.35, 0.78),
      (0, 0.98),
      (-0.35, 0.78),
    ],
    cz0,
    cz1,
    alongZ: true,
    xf: Matrix4.translation(Vector3(_lx, 0, 0)),
    edge: (i) => i == 0
        ? const PaStyle(paCharcoal)
        : const PaStyle(0xFFFFFFFF, tex: 'pd_plank', map: TexMap(0.8, 0.8)),
    cap1: const PaStyle(0xFFFFFFFF, tex: 'pd_plank', map: TexMap(0.8, 0.8)),
  );
  paPrism(
    k,
    const [
      (-0.42, 0.742),
      (0, 0.982),
      (0.42, 0.742),
      (0.42, 0.782),
      (0, 1.022),
      (-0.42, 0.782),
    ],
    cz0,
    cz1 + 0.05,
    alongZ: true,
    xf: Matrix4.translation(Vector3(_lx, 0, 0)),
    edge: (_) => const PaStyle(paCharcoal),
    cap0: const PaStyle(paCharcoal),
    cap1: const PaStyle(paCharcoal),
  );
  // The door (left of the front) and the window (on the right side).
  k.box(
    0.20,
    0.32,
    0.01,
    0xFF2A2436,
    _lx - 0.12,
    _rockTop + 0.162,
    cz1 + 0.007,
  );
  k.box(0.012, 0.20, 0.20, paCharcoal, _lx + 0.35 + 0.008, 0.56, 0.42);
  k.box(0.006, 0.15, 0.15, 0xFF2A3A5A, _lx + 0.35 + 0.017, 0.56, 0.42);
}

/// The island's outline at the waterline (x, z).
final _islandOutline = paRockOutline(_rockR, rx: _rockRx, rz: _rockRz);

// ============================================================= catalogue

/// The pond set, in the order of the picture grid.
final pondObjects = <RoomObjectType>[
  for (final (size, cells, r) in [('small', 12, 3.0), ('big', 20, 5.0)])
    for (final railed in [false, true])
      RoomObjectType(
        'pdPond${size == 'small' ? 'S' : 'L'}${railed ? 'Railed' : ''}',
        'Boat pond: ${size == 'small' ? '6' : '10'} m${railed ? ', railed' : ''}',
        'Pond',
        cells,
        cells,
        railed ? pondRimY + 0.79 : pondRimY,
        (k) => _pond(k, r, railed: railed),
        tags: RoomTags(
          surfaceTop: pondWaterY,
          water: WaterTag(surface: pondWaterY, radius: r - 0.28, rim: pondRimY),
        ),
      ),
  RoomObjectType('pdRail', 'Pond railing', 'Pond', 4, 1, 0.99, (k) {
    _post(k, -0.90, 0, 0, 0.90);
    _rails(
      k,
      Vector3(-0.90, 0, 0),
      Vector3(1.10, 0, 0),
      0,
      0.90,
      trimStart: 0.091,
      trimEnd: 0.111,
    );
  }),
  RoomObjectType(
    'pdRailPost',
    'Pond railing: end post',
    'Pond',
    1,
    1,
    0.99,
    (k) => _post(k, -0.15, 0, 0, 0.90),
  ),
  RoomObjectType(
    'pdFountain',
    'Pond fountain',
    'Pond',
    3,
    3,
    1.40,
    _fountain,
    small: true,
    tags: const RoomTags(
      light: LightTag(0, 0.3, 0, colour: 0xFFF07AA8, range: 2.5),
      ride: RideTag('show', sweep: 0.6),
      water: WaterTag(radius: 0.6),
    ),
  ),
  RoomObjectType(
    'pdLighthouse',
    'Lighthouse island',
    'Pond',
    7,
    6,
    3.21,
    _lighthouse,
    small: true,
    tags: RoomTags(
      light: const LightTag(_lx, 2.75, _lz, colour: 0xFFFFD27A, range: 6),
      ride: const RideTag('show', sweep: 1.75),
      water: WaterTag(
        outline: _islandOutline,
        top: _rockTop,
        solids: const [
          (_lx - 0.40, _lz - 0.40, _lx + 0.40, _lz + 0.40, 3.21),
          (_lx - 0.35, _lz + 0.40, _lx + 0.35, 0.66, 1.022),
        ],
      ),
    ),
  ),
];

/// The pond's pictures (spread into roomTextures).
final pondTextures = <String, RoomTexture>{
  'pd_water': RoomTexture.drawn('pd_water', 40, 40, pondWaterArt),
  'pd_brick': RoomTexture.drawn('pd_brick', 32, 16, pondBrickArt),
  'pd_tower': RoomTexture.drawn('pd_tower', 16, 32, towerArt),
  'pd_plank': RoomTexture.drawn('pd_plank', 32, 32, plankArt),
  'pd_ripple': RoomTexture.drawn('pd_ripple', 32, 4, rippleArt),
};
