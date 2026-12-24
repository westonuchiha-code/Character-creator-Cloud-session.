part of 'street_objects.dart';

// The industrial district's set (master list step 10j8), group
// `Industrial`: what stands in the yards between the warehouses. What
// each one is comes from the Photo World repo's works
// (westonuchiha-code/Photo-game: src/models/factory95.js and
// shots/95_works: "a vertical tank on legs with a domed top, banding, a
// ladder with hoops", "pipe run ... flanges at the ends, optional wheel
// valve", the steel shed's portal frames, the yard's tanks and pipes),
// built in the street set's way (chunky low-poly blocks, the enamel,
// steel and concrete photo tiles tinted by each part's colour) in bold
// colours. No words, logos or numbers anywhere.
//   inTank        a process tank on legs, 6.3 m: a cone bottom, bands, a
//                 painted stripe, a ladder in its hoops
//   inPipeRun     4 m of two pipes on concrete sleepers, flanged at their
//                 ends (sections butt end to end), a wheel valve
//   inPipeBridge  pipes carried over a road: two lattice towers 9 m
//                 apart, girders 5.2 m up, three pipes over and down
//   inContainer   a shipping container, 6.06 m: ribbed sides, its doors
//                 +z with their locking bars
//   inYardLight   a floodlight mast, 8.7 m, three heads (a light, stronger
//                 than a lamp: LightTag.power, its pool on the ground)
//   inCrane       a gantry crane on its rails: two A-frames 12 m apart, a
//                 girder 6.5 m up, a cab, a trolley and a hook (a light)
//   inDock        a loading dock, 1.1 m high: a concrete ramp up to its
//                 platform, bumpers and a painted edge along its front,
//                 a handrail along its back
//   inWall        4 m of yard wall, a pier at its left end
//   inBarrier     a concrete road barrier, 2 m, in blocks of two colours
//   inChimney     a banded factory chimney, 24 m, a beacon (a light)
//   inDuct        a wall duct: a fan box, a flanged riser, a cowl, a
//                 rust streak down the wall
//   inCabinet     switchgear cabinets on a plinth, conduits up the wall
//   inWallLamp    a lamp on a wall arm, 3.4 m up (a light)
// A car drives under the pipe bridge and the crane and up the dock's
// ramp: their footprints are the whole thing (nothing else is put
// there), a game reads the shape.

// ------------------------------------------------------------- helpers

/// [profile] with every step longer than [step] cut into even pieces
/// (as [_cut], coarser for big things).
List<AgP> _inCut(List<AgP> profile, double step) => [
  for (var i = 0; i < profile.length; i++) ...[
    if (i > 0)
      for (
        var s = 1,
            n = math.max(
              1,
              (math.sqrt(
                        math.pow(profile[i].$1 - profile[i - 1].$1, 2) +
                            math.pow(profile[i].$2 - profile[i - 1].$2, 2),
                      ) /
                      step)
                  .ceil(),
            );
        s < n;
        s++
      )
        (
          profile[i - 1].$1 + (profile[i].$1 - profile[i - 1].$1) * s / n,
          profile[i - 1].$2 + (profile[i].$2 - profile[i - 1].$2) * s / n,
        ),
    profile[i],
  ],
];

/// A long box (a girder, a rail) cut into cells no more than [cell] a
/// side, so it sorts beside the small parts on it.
void _inBar(
  ShapeKit k,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z,
  String tile, {
  double cell = 0.7,
  String group = 'body',
}) => _geo(
  k,
  _cellBox(w, h, d, cell: cell),
  Matrix4.translation(Vector3(x, y, z)),
  c,
  tile,
  group: group,
);

/// A lathe round a line along x at height [y], [z] across: [profile] of
/// (x, radius) points, eight sides (a vertex at its top and bottom).
void _inLatheX(
  ShapeKit k,
  List<AgP> profile,
  double y,
  double z,
  int c,
  String tile,
) => _geo(
  k,
  agLathe(_inCut(profile, 0.6), seg: 8, rep: 0.4),
  Matrix4.translation(Vector3(0, y, z)) * Matrix4.rotationY(math.pi / 2),
  c,
  tile,
);

/// [a] to [b] in pieces no longer than [step].
List<Vector3> _inRun(Vector3 a, Vector3 b, {double step = 0.7}) {
  final n = math.max(1, ((b - a).length / step).ceil());
  return [for (var i = 0; i <= n; i++) a + (b - a) * (i / n)];
}

// ------------------------------------------------------------- tank

const _inShell = 0xFFE9E1CC, _inFrame = 0xFF2F6F86, _inSafety = 0xFFF2B636;
const _inSteel = 0xFF8E949C, _inDark = 0xFF33363C;

/// The tank: its ladder +z.
void _inTank(ShapeKit k) {
  const r = 1.3;
  // The shell: the cone bottom, the wall, the dome and its vent, one
  // piece (twelve sides: a face's middle on each diagonal, a corner +z).
  _lathe(
    k,
    _inCut(const [
      (0.42, 0),
      (0.42, 0.12),
      (0.75, r),
      (5.75, r),
      (5.95, r * 0.9),
      (6.1, r * 0.62),
      (6.18, r * 0.3),
      (6.2, 0.16),
      (6.34, 0.16),
      (6.34, 0),
    ], 0.7),
    _inShell,
    'enamel',
    seg: 12,
  );
  // (The outlet under it.)
  _lathe(
    k,
    const [(0, 0), (0, 0.15), (0.04, 0.15), (0.04, 0.09), (0.42, 0.09)],
    _inSteel,
    'gunmetal',
  );
  // The bands and the painted stripe, standing off the wall.
  for (final y in const [1.9, 3.1, 4.3, 5.5]) {
    _lathe(
      k,
      [(y, r), (y, r + 0.02), (y + 0.07, r + 0.02), (y + 0.07, r)],
      _inFrame,
      'enamel',
      seg: 12,
    );
  }
  _lathe(
    k,
    const [(3.3, r), (3.3, r + 0.008), (3.95, r + 0.008), (3.95, r)],
    _inSafety,
    'enamel',
    seg: 12,
  );
  // The legs: four, against the wall on the diagonals, on pads.
  final out = r * math.cos(math.pi / 12) + 0.084;
  for (var i = 0; i < 4; i++) {
    final a = math.pi / 4 + i * math.pi / 2;
    final x = out * math.cos(a), z = out * math.sin(a);
    _box(
      k,
      0.36,
      0.04,
      0.36,
      _concrete,
      x * 1.02,
      0.02,
      z * 1.02,
      tile: 'concrete',
      turnY: math.pi / 4,
    );
    _box(
      k,
      0.16,
      1.16,
      0.16,
      _inFrame,
      x,
      0.62,
      z,
      tile: 'enamel',
      turnY: math.pi / 4,
    );
  }
  // The ladder: two rails, the rungs between them, hoops from 2.6 m up
  // joined by three straps.
  const lz = r + 0.1;
  for (final x in const [-0.2, 0.2]) {
    _inBar(k, 0.04, 5.65, 0.04, _inSafety, x, 3.125, lz, 'enamel', cell: 0.5);
  }
  for (var y = 0.5; y < 5.85; y += 0.35) {
    _box(k, 0.36, 0.03, 0.03, _inSafety, 0, y, lz, tile: 'enamel');
  }
  const hoop = 0.3;
  final hoops = [for (var y = 2.6; y < 5.9; y += 0.8) y];
  for (final y in hoops) {
    _arc(
      k,
      Vector3(0, y, lz),
      Vector3(1, 0, 0),
      Vector3(0, 0, 1),
      hoop,
      0.014,
      0,
      math.pi,
      _inSafety,
      'enamel',
      steps: 6,
    );
  }
  for (final a in const [math.pi / 6, math.pi / 2, math.pi * 5 / 6]) {
    const far = hoop + 0.03;
    _tube(
      k,
      [
        for (final y in hoops)
          Vector3(far * math.cos(a), y, lz + far * math.sin(a)),
      ],
      0.012,
      _inSafety,
      'enamel',
      sides: 4,
    );
  }
}

// ------------------------------------------------------------- pipes

const _inPipeA = 0xFFE8C43C, _inPipeB = 0xFFE0483A, _inValve = 0xFF2F8FA8;

/// A pipe along x from [x0] to [x1], radius [r], a blank flange at each
/// end and one at each of [joints].
void _inPipe(
  ShapeKit k,
  double x0,
  double x1,
  double y,
  double z,
  double r,
  int c, {
  List<double> joints = const [],
}) {
  final f = r * 1.6;
  _inLatheX(k, [(x0 + 0.04, r), (x1 - 0.04, r)], y, z, c, 'enamel');
  _inLatheX(
    k,
    [(x0, 0), (x0, f), (x0 + 0.04, f), (x0 + 0.04, r)],
    y,
    z,
    _inSteel,
    'gunmetal',
  );
  _inLatheX(
    k,
    [(x1 - 0.04, r), (x1 - 0.04, f), (x1, f), (x1, 0)],
    y,
    z,
    _inSteel,
    'gunmetal',
  );
  for (final j in joints) {
    _inLatheX(
      k,
      [(j - 0.03, r), (j - 0.03, f), (j + 0.03, f), (j + 0.03, r)],
      y,
      z,
      _inSteel,
      'gunmetal',
    );
  }
}

/// The pipe run: along x, the big pipe at the back.
void _inPipeRun(ShapeKit k) {
  const top = 0.34, big = 0.12, small = 0.075, zb = -0.2, zs = 0.22;
  for (final x in const [-1.3, 1.3]) {
    _box(k, 0.26, top, 0.9, _concrete, x, top / 2, 0, tile: 'concrete');
  }
  _inPipe(k, -2, 2, top + big, zb, big, _inPipeA, joints: const [0.4]);
  _inPipe(k, -2, 2, top + small, zs, small, _inPipeB);
  // The valve on the big pipe: its body round the pipe, the stem, the
  // hand wheel and its spokes.
  const vx = -0.6, vy = top + big;
  _inLatheX(
    k,
    const [
      (vx - 0.13, big),
      (vx - 0.13, big + 0.05),
      (vx + 0.13, big + 0.05),
      (vx + 0.13, big),
    ],
    vy,
    zb,
    _inSteel,
    'gunmetal',
  );
  const stem = vy + big + 0.05, wheel = stem + 0.24;
  _lathe(
    k,
    const [(stem, 0.025), (wheel - 0.012, 0.025)],
    _inSteel,
    'gunmetal',
    seg: 6,
    at: Matrix4.translation(Vector3(vx, 0, zb)),
  );
  _arc(
    k,
    Vector3(vx, wheel, zb),
    Vector3(1, 0, 0),
    Vector3(0, 0, 1),
    0.15,
    0.02,
    0,
    2 * math.pi,
    _inValve,
    'enamel',
    steps: 10,
  );
  _box(k, 0.26, 0.024, 0.03, _inValve, vx, wheel, zb, tile: 'enamel');
  _box(k, 0.03, 0.024, 0.26, _inValve, vx, wheel, zb, tile: 'enamel');
}

const _inSpan = 9.0, _inTowerTop = 5.2;

/// One of the pipe bridge's towers round ([cx], 0): four posts, ties
/// round them at three heights, a brace across each face of each bay.
void _inTower(ShapeKit k, double cx) {
  const h = 0.42, post = 0.14;
  for (final sx in const [-1.0, 1.0]) {
    for (final sz in const [-1.0, 1.0]) {
      _inBar(
        k,
        post,
        _inTowerTop,
        post,
        _inFrame,
        cx + sx * h,
        _inTowerTop / 2,
        sz * h,
        'enamel',
        cell: 0.65,
      );
    }
  }
  const levels = [0.1, 1.8, 3.5, 5.13];
  for (final y in levels.skip(1)) {
    for (final s in const [-1.0, 1.0]) {
      _box(k, 2 * h - post, 0.1, 0.1, _inFrame, cx, y, s * h, tile: 'enamel');
      _box(
        k,
        0.1,
        0.1,
        2 * h - post,
        _inFrame,
        cx + s * h,
        y,
        0,
        tile: 'enamel',
      );
    }
  }
  // (The braces: outside the posts' faces, one way then the other.)
  const off = h + post / 2 + 0.032;
  for (var b = 0; b + 1 < levels.length; b++) {
    final y0 = levels[b] + 0.08, y1 = levels[b + 1] - 0.08;
    final (ya, yb) = b.isEven ? (y0, y1) : (y1, y0);
    for (final s in const [-1.0, 1.0]) {
      _beam(
        k,
        Vector3(cx - h, ya, s * off),
        Vector3(cx + h, yb, s * off),
        0.03,
        _inFrame,
        'enamel',
      );
      _beam(
        k,
        Vector3(cx + s * off, ya, -h),
        Vector3(cx + s * off, yb, h),
        0.03,
        _inFrame,
        'enamel',
      );
    }
  }
}

/// The pipe bridge: across x, a road's width clear between its towers.
void _inPipeBridge(ShapeKit k) {
  const tx = _inSpan / 2 + 0.5, deck = _inTowerTop + 0.28;
  _inTower(k, -tx);
  _inTower(k, tx);
  // The girders on the towers' tops, and the ties across them.
  for (final s in const [-1.0, 1.0]) {
    _inBar(
      k,
      2 * tx + 0.98,
      0.28,
      0.14,
      _inFrame,
      0,
      _inTowerTop + 0.14,
      s * 0.42,
      'enamel',
    );
  }
  for (var i = -3; i <= 3; i++) {
    _box(k, 0.1, 0.08, 0.7, _inFrame, i * 1.55, deck - 0.04, 0, tile: 'enamel');
  }
  // The pipes: up one side, over on the ties, down the other.
  for (final (z, r, c) in const [
    (-0.23, 0.1, _inPipeA),
    (0.0, 0.07, _inPipeB),
    (0.23, 0.1, _inPipeA),
  ]) {
    final y = deck + r * 0.924 + 0.002, x = tx + 1.1;
    _tube(
      k,
      [
        ..._inRun(Vector3(-x, 0, z), Vector3(-x, y - 0.5, z)),
        ..._bend(
          Vector3(-x, y - 0.5, z),
          Vector3(0, 0.28, 0),
          Vector3(-x + 0.5, y, z),
          Vector3(0.28, 0, 0),
          4,
        ).skip(1),
        ..._inRun(Vector3(-x + 0.5, y, z), Vector3(x - 0.5, y, z)).skip(1),
        ..._bend(
          Vector3(x - 0.5, y, z),
          Vector3(0.28, 0, 0),
          Vector3(x, y - 0.5, z),
          Vector3(0, -0.28, 0),
          4,
        ).skip(1),
        ..._inRun(Vector3(x, y - 0.5, z), Vector3(x, 0, z)).skip(1),
      ],
      r,
      c,
      'enamel',
      sides: 8,
      caps: false,
    );
  }
}

// ------------------------------------------------------------- container

const _inBox = 0xFFE8742A, _inBoxFrame = 0xFFC25A1C, _inBoxBand = 0xFFF4F0E6;

/// The container: 2.44 m wide, 2.59 m high, 6.06 m long, its doors +z.
void _inContainer(ShapeKit k) {
  const hx = 1.22, hz = 3.03, h = 2.59;
  // The body, inside its frame: the corner posts, the rails.
  _box(k, 2.36, 2.39, 5.98, _inBox, 0, h / 2, 0, tile: 'enamel');
  for (final sx in const [-1.0, 1.0]) {
    for (final sz in const [-1.0, 1.0]) {
      _box(
        k,
        0.12,
        h,
        0.12,
        _inBoxFrame,
        sx * (hx - 0.06),
        h / 2,
        sz * (hz - 0.06),
        tile: 'enamel',
      );
    }
    for (final y in const [0.06, h - 0.06]) {
      _box(
        k,
        0.1,
        0.12,
        2 * hz - 0.24,
        _inBoxFrame,
        sx * (hx - 0.05),
        y,
        0,
        tile: 'enamel',
      );
      _box(
        k,
        2 * hx - 0.24,
        0.12,
        0.1,
        _inBoxFrame,
        0,
        y,
        sx * (hz - 0.05),
        tile: 'enamel',
      );
    }
    // The ribs down each long side (four of them the painted band's).
    for (var i = 0; i < 19; i++) {
      _box(
        k,
        0.03,
        2.2,
        0.16,
        i >= 12 && i < 16 ? _inBoxBand : _inBox,
        sx * (1.18 + 0.015),
        h / 2,
        -2.7 + i * 0.3,
        tile: 'enamel',
      );
    }
  }
  // (The ribs across its back.)
  for (var i = 0; i < 7; i++) {
    _box(
      k,
      0.16,
      2.2,
      0.03,
      _inBox,
      -0.9 + i * 0.3,
      h / 2,
      -(2.99 + 0.015),
      tile: 'enamel',
    );
  }
  // The doors: two leaves, two locking bars on each.
  for (final s in const [-1.0, 1.0]) {
    _box(
      k,
      1.08,
      2.24,
      0.03,
      _inBoxFrame,
      s * 0.56,
      h / 2,
      3.005,
      tile: 'enamel',
    );
    for (final x in const [0.25, 0.85]) {
      _tube(
        k,
        _inRun(Vector3(s * x, 0.22, 3.042), Vector3(s * x, h - 0.22, 3.042)),
        0.018,
        _inSteel,
        'silver_chrome',
        sides: 4,
      );
    }
  }
}

// ------------------------------------------------------------- yard light

const _inMast = 0xFFF2B636;

/// The floodlight mast: its three heads look down and +z.
void _inYardLight(ShapeKit k) {
  const top = 8.6, tilt = 0.6;
  _box(k, 0.5, 0.3, 0.5, _concrete, 0, 0.15, 0, tile: 'concrete');
  _lathe(
    k,
    _inCut(const [
      (0.3, 0),
      (0.3, 0.13),
      (0.5, 0.13),
      (0.62, 0.1),
      (top, 0.06),
      (top, 0),
    ], 0.6),
    _inMast,
    'enamel',
  );
  _box(k, 1.7, 0.08, 0.08, _inMast, 0, top + 0.04, 0, tile: 'enamel');
  final sn = math.sin(tilt), cs = math.cos(tilt);
  for (final x in const [-0.62, 0.0, 0.62]) {
    const cy = top - 0.2, cz = 0.26;
    // (Its bracket out from the arm, a lug down to the housing.)
    _box(k, 0.04, 0.04, 0.26, _inMast, x, top + 0.02, 0.17, tile: 'enamel');
    _box(k, 0.04, 0.02, 0.04, _inMast, x, top - 0.01, 0.285, tile: 'enamel');
    _box(k, 0.44, 0.3, 0.18, _inDark, x, cy, cz, tile: 'rubber', turnX: tilt);
    _box(
      k,
      0.38,
      0.24,
      0.012,
      _glow,
      x,
      cy - sn * 0.098,
      cz + cs * 0.098,
      group: 'glow',
      turnX: tilt,
    );
  }
}

// ------------------------------------------------------------- crane

const _inCrane = 0xFF2E5CC8, _inCab = 0xFFF0E8D8, _inHook = 0xFFF2C230;
const _inGlass = 0xFF2A3A4A;

/// The gantry crane: its girder across x, its rails along z.
void _inCraneShape(ShapeKit k) {
  const lx = 6.0, under = 6.5;
  for (final s in const [-1.0, 1.0]) {
    final x = s * lx;
    // The rail, the bogie beam on it, the two legs leaning in to the
    // girder and the tie between them.
    _inBar(k, 0.12, 0.12, 5.0, _inSteel, x, 0.06, 0, 'gunmetal');
    _inBar(k, 0.5, 0.4, 4.4, _inCrane, x, 0.32, 0, 'enamel');
    for (final sz in const [-1.0, 1.0]) {
      _tube(
        k,
        _inRun(
          Vector3(x, 0.575, sz * 1.8),
          Vector3(x, under - 0.055, sz * 0.2),
          step: 0.75,
        ),
        0.2,
        _inCrane,
        'enamel',
        sides: 4,
      );
    }
    _box(k, 0.12, 0.12, 1.7, _inCrane, x, 3.4, 0, tile: 'enamel');
  }
  // The girder, the trolley on it, the hoist ropes, the block and hook.
  _inBar(k, 13.2, 0.8, 0.7, _inCrane, 0, under + 0.4, 0, 'enamel', cell: 0.8);
  const hx = 2.2;
  _box(k, 1.4, 0.45, 1.1, _inHook, hx, under + 0.8 + 0.225, 0, tile: 'enamel');
  for (final dx in const [-0.12, 0.12]) {
    _tube(
      k,
      _inRun(Vector3(hx + dx, under, 0), Vector3(hx + dx, 4.3, 0)),
      0.015,
      _inDark,
      'gunmetal',
      sides: 4,
      caps: false,
    );
  }
  _box(k, 0.5, 0.36, 0.22, _inHook, hx, 4.12, 0, tile: 'enamel');
  _tube(
    k,
    [
      Vector3(hx, 3.94, 0),
      Vector3(hx, 3.72, 0),
      Vector3(hx + 0.06, 3.6, 0),
      Vector3(hx + 0.18, 3.56, 0),
      Vector3(hx + 0.28, 3.64, 0),
      Vector3(hx + 0.28, 3.74, 0),
    ],
    0.035,
    _inSteel,
    'silver_chrome',
  );
  // The cab under the girder by the left legs, its windows round it.
  const cx = -4.3, cy = under - 0.66;
  _box(k, 1.2, 1.3, 1.1, _inCab, cx, cy, 0, tile: 'enamel');
  _box(k, 0.012, 0.5, 0.9, _inGlass, cx + 0.606, cy + 0.2, 0, tile: 'acrylic');
  for (final s in const [-1.0, 1.0]) {
    _box(
      k,
      0.9,
      0.5,
      0.012,
      _inGlass,
      cx + 0.05,
      cy + 0.2,
      s * 0.556,
      tile: 'acrylic',
    );
  }
  // The work lamps under the girder.
  for (final x in const [-1.5, 4.4]) {
    _box(k, 0.6, 0.04, 0.3, _glow, x, under - 0.022, 0, group: 'glow');
  }
}

// ------------------------------------------------------------- dock

const _inDockBody = 0xFFB8B2A6, _inDockEdge = 0xFFF2B636;

/// The loading dock: along x, its ramp up from the left, its front +z.
void _inDock(ShapeKit k) {
  const h = 1.1, hz = 1.6, x0 = -5.5, x1 = -1.5, x2 = 5.5;
  // The ramp: a wedge, its top and sides in strips.
  final g = AgGeo();
  const nx = 5, nz = 4;
  for (var i = 0; i < nx; i++) {
    final xa = x0 + (x1 - x0) * i / nx, xb = x0 + (x1 - x0) * (i + 1) / nx;
    final ya = h * i / nx, yb = h * (i + 1) / nx;
    for (var j = 0; j < nz; j++) {
      final za = -hz + 2 * hz * j / nz, zb = -hz + 2 * hz * (j + 1) / nz;
      g.quad(
        Vector3(xa, ya, za),
        Vector3(xb, yb, za),
        Vector3(xb, yb, zb),
        Vector3(xa, ya, zb),
        (xa / 0.4, za / 0.4),
        (xb / 0.4, za / 0.4),
        (xb / 0.4, zb / 0.4),
        (xa / 0.4, zb / 0.4),
        Vector3(-0.27, 1, 0),
      );
    }
    for (final s in const [-1.0, 1.0]) {
      g.quad(
        Vector3(xa, 0, s * hz),
        Vector3(xb, 0, s * hz),
        Vector3(xb, yb, s * hz),
        Vector3(xa, ya, s * hz),
        (xa / 0.4, 0),
        (xb / 0.4, 0),
        (xb / 0.4, -yb / 0.4),
        (xa / 0.4, -ya / 0.4),
        Vector3(0, 0, s),
      );
    }
  }
  _geo(k, g, Matrix4.identity(), _inDockBody, 'concrete');
  // The platform.
  _inBar(
    k,
    x2 - x1,
    h,
    2 * hz,
    _inDockBody,
    (x1 + x2) / 2,
    h / 2,
    0,
    'concrete',
    cell: 0.8,
  );
  // The painted edge along its front and its end; the rubber bumpers.
  _inBar(
    k,
    x2 - x1,
    0.12,
    0.012,
    _inDockEdge,
    (x1 + x2) / 2,
    h - 0.06,
    hz + 0.006,
    'enamel',
  );
  _inBar(
    k,
    0.012,
    0.12,
    2 * hz,
    _inDockEdge,
    x2 + 0.006,
    h - 0.06,
    0,
    'enamel',
  );
  for (final x in const [-0.4, 1.3, 3.0, 4.7]) {
    _box(k, 0.25, 0.45, 0.1, _inDark, x, 0.7, hz + 0.05, tile: 'rubber');
  }
  // The handrail along its back: posts and a rail on their tops.
  const rz = -hz + 0.08, rail = h + 1.0;
  final posts = [for (var x = x1 + 0.2; x < x2; x += 1.32) x];
  for (final x in posts) {
    _tube(
      k,
      [Vector3(x, h, rz), Vector3(x, h + 0.5, rz), Vector3(x, rail, rz)],
      0.03,
      _inDockEdge,
      'enamel',
      sides: 4,
    );
  }
  _tube(
    k,
    _inRun(
      Vector3(posts.first - 0.1, rail + 0.03, rz),
      Vector3(posts.last + 0.1, rail + 0.03, rz),
    ),
    0.03,
    _inDockEdge,
    'enamel',
    sides: 4,
  );
}

// ------------------------------------------------------------- walls

const _inWallBody = 0xFFC8C2B4, _inWallBand = 0xFFE0483A;

/// A yard wall section: 4 m along x, 2.6 m high: precast panels between
/// piers (one pier, at its left end: sections share them end to end), a
/// coping, a painted band along both faces.
void _inWall(ShapeKit k) {
  _box(k, 0.34, 2.7, 0.34, _inWallBody, -1.83, 1.35, 0, tile: 'concrete');
  for (final x in const [-0.83, 1.0]) {
    _box(
      k,
      x < 0 ? 1.66 : 2.0,
      2.4,
      0.16,
      _inWallBody,
      x,
      1.2,
      0,
      tile: 'concrete',
    );
  }
  _inBar(k, 3.66, 0.12, 0.26, _inSteel, 0.17, 2.46, 0, 'gunmetal');
  for (final s in const [-1.0, 1.0]) {
    _inBar(k, 3.66, 0.34, 0.01, _inWallBand, 0.17, 1.75, s * 0.087, 'enamel');
  }
}

const _inBarrierA = 0xFFE0483A, _inBarrierB = 0xFFF4F0E6;

/// A concrete road barrier, 2 m along x: a wide foot, a narrow top,
/// painted in four blocks of two colours.
void _inBarrier(ShapeKit k) {
  const outline = [(0.3, 0.0), (0.3, 0.16), (0.12, 0.42), (0.09, 0.82)];
  for (var b = 0; b < 4; b++) {
    final g = AgGeo();
    final x0 = -1.0 + b * 0.5, x1 = x0 + 0.5;
    for (final s in const [-1.0, 1.0]) {
      for (var i = 0; i + 1 < outline.length; i++) {
        final (za, ya) = outline[i];
        final (zb, yb) = outline[i + 1];
        g.quad(
          Vector3(x0, ya, s * za),
          Vector3(x1, ya, s * za),
          Vector3(x1, yb, s * zb),
          Vector3(x0, yb, s * zb),
          (x0 / 0.4, ya / 0.4),
          (x1 / 0.4, ya / 0.4),
          (x1 / 0.4, yb / 0.4),
          (x0 / 0.4, yb / 0.4),
          Vector3(0, 0.3, s),
        );
      }
    }
    g.quad(
      Vector3(x0, 0.82, 0.09),
      Vector3(x1, 0.82, 0.09),
      Vector3(x1, 0.82, -0.09),
      Vector3(x0, 0.82, -0.09),
      (x0 / 0.4, 0),
      (x1 / 0.4, 0),
      (x1 / 0.4, 0.45),
      (x0 / 0.4, 0.45),
      Vector3(0, 1, 0),
    );
    // (Its ends, the run's first and last blocks'.)
    for (final (x, sx) in [if (b == 0) (x0, -1.0), if (b == 3) (x1, 1.0)]) {
      for (var i = 0; i + 1 < outline.length; i++) {
        final (za, ya) = outline[i];
        final (zb, yb) = outline[i + 1];
        g.quad(
          Vector3(x, ya, -za),
          Vector3(x, ya, za),
          Vector3(x, yb, zb),
          Vector3(x, yb, -zb),
          (-za / 0.4, ya / 0.4),
          (za / 0.4, ya / 0.4),
          (zb / 0.4, yb / 0.4),
          (-zb / 0.4, yb / 0.4),
          Vector3(sx, 0, 0),
        );
      }
    }
    _geo(
      k,
      g,
      Matrix4.identity(),
      b.isEven ? _inBarrierA : _inBarrierB,
      'concrete',
    );
  }
}

const _inStack = 0xFFE9E1CC, _inStackBand = 0xFFE0483A, _inBeacon = 0xFFFF5040;

/// A factory chimney, 24 m: a tapering stack on a square base, two
/// painted bands near its top, a gallery, a red beacon (a light).
void _inChimney(ShapeKit k) {
  _box(k, 2.6, 1.2, 2.6, _concrete, 0, 0.6, 0, tile: 'concrete');
  double r(double y) => 1.05 - 0.5 * (y - 1.2) / 22.8;
  void run(double y0, double y1, int c, [double out = 0]) => _lathe(
    k,
    _inCut([(y0, r(y0) + out), (y1, r(y1) + out)], 1.6),
    c,
    'enamel',
    seg: 10,
  );
  run(1.2, 16.4, _inStack);
  run(16.4, 18.2, _inStackBand);
  run(18.2, 20.0, _inStack);
  run(20.0, 21.8, _inStackBand);
  run(21.8, 24.0, _inStack);
  // The gallery under the upper band: a ring and its rail.
  _lathe(
    k,
    [
      (19.7, r(19.7)),
      (19.7, r(19.7) + 0.5),
      (19.78, r(19.7) + 0.5),
      (19.78, r(19.78)),
    ],
    _inSteel,
    'gunmetal',
    seg: 10,
  );
  _arc(
    k,
    Vector3(0, 20.6, 0),
    Vector3(1, 0, 0),
    Vector3(0, 0, 1),
    r(19.7) + 0.47,
    0.03,
    0,
    2 * math.pi,
    _inSafety,
    'enamel',
    steps: 10,
  );
  // The rim and the beacon on it.
  _lathe(
    k,
    [(24.0, 0.42), (24.0, r(24) + 0.06), (24.2, r(24) + 0.06), (24.2, 0.42)],
    _inDark,
    'rubber',
    seg: 10,
  );
  _box(k, 0.2, 0.26, 0.2, _inBeacon, 0, 24.33, r(24) - 0.06, group: 'glow');
}

// ------------------------------------------------------------- on walls

// What stands against a warehouse's wall (each one's back is its cells'
// −z edge, a centimetre off the wall behind it).

const _inDuctBody = 0xFFAEB6BA, _inDuctBand = 0xFF3E8C8A;
const _inRust = 0xFF8A5238;

/// A wall duct: a fan box with louvres at its foot, a square riser in
/// flanged lengths up the wall to a cowl 5.8 m up, a rust streak down
/// the wall beside it.
void _inDuct(ShapeKit k) {
  for (final x in const [-0.3, 0.3]) {
    _box(k, 0.1, 0.1, 0.3, _inDark, x, 0.05, -0.06, tile: 'rubber');
  }
  _box(k, 0.8, 0.8, 0.32, _inDuctBody, 0, 0.5, -0.06, tile: 'gunmetal');
  for (final y in const [0.3, 0.43, 0.56, 0.69]) {
    _box(k, 0.6, 0.05, 0.03, _inDark, 0, y, 0.117, tile: 'rubber');
  }
  // (The riser: four lengths, a painted flange between each two.)
  var y = 0.9;
  for (var i = 0; i < 4; i++) {
    _box(k, 0.36, 1.1, 0.24, _inDuctBody, 0, y + 0.55, -0.1, tile: 'gunmetal');
    y += 1.1;
    if (i < 3) {
      _box(
        k,
        0.44,
        0.05,
        0.3,
        _inDuctBand,
        0,
        y + 0.025,
        -0.08,
        tile: 'enamel',
      );
      y += 0.05;
    }
  }
  // (The cowl, its mouth out from the wall.)
  _box(k, 0.4, 0.36, 0.44, _inDuctBand, 0, y + 0.18, -0.01, tile: 'enamel');
  _box(k, 0.3, 0.26, 0.012, _inDark, 0, y + 0.18, 0.218, tile: 'rubber');
  for (final by in const [1.5, 3.75]) {
    for (final x in const [-0.24, 0.24]) {
      _box(k, 0.1, 0.06, 0.018, _inSteel, x, by, -0.231, tile: 'gunmetal');
    }
  }
  // (The streak: where a flange has wept down the wall.)
  final g = AgGeo();
  const z = -0.243;
  const drip = [
    (0.26, 2.02),
    (0.42, 2.02),
    (0.44, 1.2),
    (0.4, 0.35),
    (0.36, 0.9),
    (0.32, 0.1),
    (0.28, 1.1),
  ];
  for (final (a, b, c) in _flEars(drip)) {
    g.tri(
      Vector3(drip[a].$1, drip[a].$2, z),
      Vector3(drip[b].$1, drip[b].$2, z),
      Vector3(drip[c].$1, drip[c].$2, z),
      drip[a],
      drip[b],
      drip[c],
      Vector3(0, 0, 1),
    );
  }
  _geo(k, g, Matrix4.identity(), _inRust, 'concrete');
}

const _inCabBody = 0xFF8FA6A0, _inCabDoor = 0xFFE8742A;

/// Switchgear against a wall: two steel cabinets on a plinth, their
/// doors with handles and vents, a yellow warning triangle (a shape,
/// no words), a rain hood, conduits up the wall to a junction box.
void _inCabinet(ShapeKit k) {
  _box(k, 1.4, 0.12, 0.44, _concrete, 0, 0.06, -0.02, tile: 'concrete');
  _box(k, 0.62, 1.6, 0.36, _inCabBody, -0.36, 0.92, -0.04, tile: 'gunmetal');
  _box(k, 0.56, 1.25, 0.36, _inCabBody, 0.3, 0.745, -0.04, tile: 'gunmetal');
  // (Doors: a painted panel on each, a handle, vents on the low one.)
  _box(k, 0.5, 1.4, 0.012, _inCabDoor, -0.36, 0.92, 0.146, tile: 'enamel');
  _box(k, 0.44, 1.05, 0.012, _inCabDoor, 0.3, 0.745, 0.146, tile: 'enamel');
  _box(k, 0.03, 0.16, 0.02, _inDark, -0.17, 0.9, 0.162, tile: 'rubber');
  _box(k, 0.03, 0.16, 0.02, _inDark, 0.47, 0.75, 0.162, tile: 'rubber');
  for (final y in const [0.38, 0.46, 0.54]) {
    _box(k, 0.26, 0.03, 0.01, _inDark, 0.27, y, 0.157, tile: 'rubber');
  }
  final g = AgGeo()
    ..tri(
      Vector3(-0.47, 1.24, 0.154),
      Vector3(-0.29, 1.24, 0.154),
      Vector3(-0.38, 1.4, 0.154),
      (0, 0),
      (1, 0),
      (0.5, 1),
      Vector3(0, 0, 1),
    );
  _geo(k, g, Matrix4.identity(), _inSafety, 'enamel');
  _box(k, 0.72, 0.04, 0.44, _inDark, -0.36, 1.74, -0.02, tile: 'rubber');
  // (Conduits from the low cabinet up to the junction box.)
  for (final x in const [0.2, 0.4]) {
    _box(k, 0.05, 2.22, 0.05, _inSteel, x, 2.48, -0.2, tile: 'gunmetal');
  }
  _box(k, 0.36, 0.26, 0.1, _inCabBody, 0.3, 3.72, -0.19, tile: 'gunmetal');
}

const _inLampArm = 0xFF3E5A66;

/// A wall lamp over a door or a dock: a plate, an arm, a flat shade, its
/// lamp under it (a light), the conduit up to it.
void _inWallLamp(ShapeKit k) {
  _box(k, 0.04, 3.14, 0.04, _inSteel, 0, 1.57, -0.22, tile: 'gunmetal');
  _box(k, 0.2, 0.3, 0.03, _inLampArm, 0, 3.29, -0.225, tile: 'enamel');
  _box(k, 0.05, 0.05, 0.15, _inLampArm, 0, 3.415, -0.135, tile: 'enamel');
  _box(k, 0.36, 0.07, 0.3, _inLampArm, 0, 3.415, 0.09, tile: 'enamel');
  _box(k, 0.28, 0.012, 0.22, _glow, 0, 3.372, 0.09, group: 'glow');
}

// ------------------------------------------------------------- registry

/// The industrial district's set (see the top of industrial_props.dart).
final industrialObjects = <RoomObjectType>[
  RoomObjectType('inTank', 'Tank on legs', 'Industrial', 7, 7, 6.34, _inTank),
  RoomObjectType('inPipeRun', 'Pipe run', 'Industrial', 8, 2, 0.95, _inPipeRun),
  RoomObjectType(
    'inPipeBridge',
    'Pipe bridge',
    'Industrial',
    25,
    3,
    5.7,
    _inPipeBridge,
  ),
  RoomObjectType(
    'inContainer',
    'Shipping container',
    'Industrial',
    5,
    13,
    2.59,
    _inContainer,
    tags: const RoomTags(surfaceTop: 2.59),
  ),
  RoomObjectType(
    'inYardLight',
    'Yard floodlight',
    'Industrial',
    1,
    1,
    8.7,
    _inYardLight,
    crown: const RoomCrown(-0.9, -0.2, 0.9, 0.5, 8.1),
    tags: const RoomTags(
      light: LightTag(
        0,
        8.25,
        0.45,
        colour: 0xFFEAF2FF,
        range: 6,
        power: 6,
        beam: 50,
      ),
    ),
  ),
  RoomObjectType(
    'inCrane',
    'Gantry crane',
    'Industrial',
    27,
    10,
    7.75,
    _inCraneShape,
    tags: const RoomTags(light: LightTag(1.45, 6.4, 0, range: 16)),
  ),
  RoomObjectType(
    'inDock',
    'Loading dock',
    'Industrial',
    22,
    7,
    2.16,
    _inDock,
    tags: const RoomTags(surfaceTop: 1.1),
  ),
  RoomObjectType('inWall', 'Yard wall', 'Industrial', 8, 1, 2.7, _inWall),
  RoomObjectType(
    'inBarrier',
    'Concrete barrier',
    'Industrial',
    4,
    1,
    0.82,
    _inBarrier,
  ),
  RoomObjectType(
    'inChimney',
    'Factory chimney',
    'Industrial',
    6,
    6,
    24.5,
    _inChimney,
    tags: const RoomTags(
      light: LightTag(0, 24.4, 0.5, colour: _inBeacon, range: 9),
    ),
  ),
  RoomObjectType('inDuct', 'Wall duct', 'Industrial', 2, 1, 5.82, _inDuct),
  RoomObjectType(
    'inCabinet',
    'Switchgear cabinets',
    'Industrial',
    3,
    1,
    3.85,
    _inCabinet,
  ),
  RoomObjectType(
    'inWallLamp',
    'Wall lamp',
    'Industrial',
    1,
    1,
    3.45,
    _inWallLamp,
    tags: const RoomTags(light: LightTag(0, 3.3, 0.1, range: 9)),
  ),
];

/// The industrial set's colour slots (as [streetSlots]).
const _industrialSlots = <String, List<ColourSlot>>{
  'inDuct': [
    ColourSlot('body', [_inDuctBody]),
    ColourSlot('accent', [_inDuctBand]),
  ],
  'inCabinet': [
    ColourSlot('body', [_inCabBody]),
    ColourSlot('accent', [_inCabDoor]),
  ],
  'inWallLamp': [
    ColourSlot('body', [_inLampArm]),
  ],
  'inWall': [
    ColourSlot('body', [_inWallBody]),
    ColourSlot('accent', [_inWallBand]),
  ],
  'inBarrier': [
    ColourSlot('body', [_inBarrierA]),
    ColourSlot('accent', [_inBarrierB]),
  ],
  'inChimney': [
    ColourSlot('body', [_inStack]),
    ColourSlot('accent', [_inStackBand]),
  ],
  'inTank': [
    ColourSlot('body', [_inShell]),
    ColourSlot('trim', [_inFrame]),
    ColourSlot('accent', [_inSafety]),
  ],
  'inPipeRun': [
    ColourSlot('body', [_inPipeA]),
    ColourSlot('trim', [_inPipeB]),
    ColourSlot('accent', [_inValve]),
  ],
  'inPipeBridge': [
    ColourSlot('body', [_inFrame]),
    ColourSlot('trim', [_inPipeA]),
    ColourSlot('accent', [_inPipeB]),
  ],
  'inContainer': [
    ColourSlot('body', [_inBox]),
    ColourSlot('trim', [_inBoxFrame]),
    ColourSlot('accent', [_inBoxBand]),
  ],
  'inYardLight': [
    ColourSlot('body', [_inMast]),
    ColourSlot('trim', [_inDark]),
  ],
  'inCrane': [
    ColourSlot('body', [_inCrane]),
    ColourSlot('trim', [_inCab]),
    ColourSlot('accent', [_inHook]),
  ],
  'inDock': [
    ColourSlot('body', [_inDockBody]),
    ColourSlot('accent', [_inDockEdge]),
  ],
};

/// The industrial set's colourways (as [streetColourways]).
final _industrialWays = <String, List<RoomColourway>>{
  'inDuct': [
    _way('mustard', 'Mustard flanges', body: 0xFFB8B4A8, accent: 0xFFE0A93A),
    _way('coral', 'Cream, coral flanges', body: 0xFFE4DCC8, accent: 0xFFE8694E),
    _way('navy', 'Painted navy', body: 0xFF3E5470, accent: 0xFFEDE6D2),
  ],
  'inCabinet': [
    _way('teal', 'Cream, teal doors', body: 0xFFE4DCC8, accent: 0xFF3E8C8A),
    _way('plum', 'Grey, plum doors', body: 0xFFA8A6A0, accent: 0xFF7E5E7E),
    _way('ochre', 'Green, ochre doors', body: 0xFF5E7E6A, accent: 0xFFCF9F45),
  ],
  'inWallLamp': [
    _way('cream', 'Cream', body: 0xFFEDE6D2),
    _way('oxide', 'Red oxide', body: 0xFF9E4B38),
    _way('mustard', 'Mustard', body: 0xFFE0A93A),
  ],
  'inWall': [
    _way('teal', 'Teal band', body: 0xFFD0CABC, accent: 0xFF2E9C9A),
    _way('sun', 'Cream, yellow band', body: 0xFFE9E1CC, accent: 0xFFF2B636),
    _way(
      'mint',
      'Painted mint, navy band',
      body: 0xFF9EDCC8,
      accent: 0xFF2E3A66,
    ),
  ],
  'inBarrier': [
    _way('hazard', 'Yellow and black', body: 0xFFF2B636, accent: 0xFF33363C),
    _way('sea', 'Teal and white', body: 0xFF2E9C9A, accent: 0xFFF4F0E6),
    _way('candy', 'Pink and cobalt', body: 0xFFF2789A, accent: 0xFF2E5CC8),
    _way(
      'plain',
      'Bare concrete',
      body: 0xFFB8B2A6,
      accent: 0xFFA8A296,
      muted: true,
    ),
  ],
  'inChimney': [
    _way('brick', 'Brick, cream bands', body: 0xFFB8583E, accent: 0xFFF4EEDC),
    _way('sky', 'Sky blue, white bands', body: 0xFF8CC4F0, accent: 0xFFF4F0E6),
    _way('lemon', 'Lemon, teal bands', body: 0xFFE8D23A, accent: 0xFF2E8C8A),
  ],
  'inTank': [
    _way(
      'coral',
      'Coral, navy frame',
      body: 0xFFF2786A,
      trim: 0xFF2E3A66,
      accent: 0xFFF4F0E6,
    ),
    _way(
      'mint',
      'Mint, plum frame',
      body: 0xFF9EE6C8,
      trim: 0xFF6A2E5E,
      accent: 0xFFF08A3A,
    ),
    _way(
      'lemon',
      'Lemon, teal frame',
      body: 0xFFE8D23A,
      trim: 0xFF2E8C8A,
      accent: 0xFFE0483A,
    ),
    _way(
      'galvanised',
      'Galvanised',
      body: 0xFFA8ACB0,
      trim: 0xFF6A6E74,
      accent: 0xFFC8B45A,
      muted: true,
    ),
  ],
  'inPipeRun': [
    _way(
      'aqua',
      'Aqua and pink',
      body: 0xFF3AC0C0,
      trim: 0xFFF2A0C0,
      accent: 0xFFF2B636,
    ),
    _way(
      'lime',
      'Lime and grape',
      body: 0xFF9ED84A,
      trim: 0xFF6A4AB8,
      accent: 0xFFF4F0E6,
    ),
    _way(
      'cream',
      'Cream and cobalt',
      body: 0xFFE9E1CC,
      trim: 0xFF2E5CC8,
      accent: 0xFFE0483A,
    ),
    _way(
      'rusty',
      'Rusted',
      body: 0xFF8A5A3E,
      trim: 0xFF6A6058,
      accent: 0xFF7A3A30,
      muted: true,
    ),
  ],
  'inPipeBridge': [
    _way(
      'tangerine',
      'Tangerine frame, cream pipes',
      body: 0xFFE8742A,
      trim: 0xFFF4F0E6,
      accent: 0xFF2E8C8A,
    ),
    _way(
      'grape',
      'Grape frame, mint pipes',
      body: 0xFF6A4AB8,
      trim: 0xFF9EE6C8,
      accent: 0xFFF2B636,
    ),
    _way(
      'cherry',
      'Cherry frame, sky pipes',
      body: 0xFFC8344A,
      trim: 0xFF8CC4F0,
      accent: 0xFFF4F0E6,
    ),
    _way(
      'galvanised',
      'Galvanised',
      body: 0xFF9AA0A6,
      trim: 0xFFB8BCC0,
      accent: 0xFF8A5A3E,
      muted: true,
    ),
  ],
  'inContainer': [
    _way(
      'teal',
      'Teal, cream band',
      body: 0xFF2E8C8A,
      trim: 0xFF246E6C,
      accent: 0xFFF4F0E6,
    ),
    _way(
      'bubblegum',
      'Bubblegum, navy band',
      body: 0xFFF2A0C0,
      trim: 0xFFD87AA2,
      accent: 0xFF2E3A66,
    ),
    _way(
      'lemon',
      'Lemon, cherry band',
      body: 0xFFE8D23A,
      trim: 0xFFC8B02A,
      accent: 0xFFC8344A,
    ),
    _way(
      'cobalt',
      'Cobalt, lemon band',
      body: 0xFF2E5CC8,
      trim: 0xFF244AA2,
      accent: 0xFFE8D23A,
    ),
  ],
  'inYardLight': [
    _way('teal', 'Teal', body: 0xFF2F6F86, trim: 0xFF2A2E36),
    _way('cherry', 'Cherry', body: 0xFFC8344A, trim: 0xFF2E2A30),
    _way('white', 'White', body: 0xFFF4F0E6, trim: 0xFF3A3E46),
    _way(
      'galvanised',
      'Galvanised',
      body: 0xFF9AA0A6,
      trim: 0xFF4A4E54,
      muted: true,
    ),
  ],
  'inCrane': [
    _way(
      'safety',
      'Safety yellow, black cab',
      body: 0xFFF2B636,
      trim: 0xFF33363C,
      accent: 0xFFE0483A,
    ),
    _way(
      'tangerine',
      'Tangerine, teal trolley',
      body: 0xFFE8742A,
      trim: 0xFFF4F0E6,
      accent: 0xFF2E8C8A,
    ),
    _way(
      'mint',
      'Mint, pink trolley',
      body: 0xFF6ED8B0,
      trim: 0xFFF4F0E6,
      accent: 0xFFF2789A,
    ),
    _way(
      'oxide',
      'Red oxide',
      body: 0xFF9A4A3A,
      trim: 0xFFC8BCA4,
      accent: 0xFF6A6058,
      muted: true,
    ),
  ],
  'inDock': [
    _way('teal', 'Teal edge', body: 0xFFB8B2A6, accent: 0xFF2E8C8A),
    _way('cherry', 'Cherry edge', body: 0xFFC8C0B0, accent: 0xFFC8344A),
    _way(
      'painted',
      'Painted mint, pink edge',
      body: 0xFF9EDCC8,
      accent: 0xFFF2789A,
    ),
  ],
};
