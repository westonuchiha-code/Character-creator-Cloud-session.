/// A catching thing: a specimen jar ([catchJar]). Eight-sided glass,
/// clear in its own look, a perch and a bed inside; the lid swings up on
/// its back edge, the creature goes in, the lid clamps down. Four grades:
/// a squat jam jar; a preserving jar with a wire clamp and a rubber ring;
/// a tall apothecary jar in a cage with a finial lid; a faceted bell jar
/// on a clawed brass base (the whole glass lifts). 8 to 13 cm tall.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'catch_b_geo.dart';
import 'catch_things.dart';
import 'colourways.dart';
import 'photo_tiles.dart' show photoTexId;

/// The glass's radius and height.
const _dims = [(0.034, 0.060), (0.031, 0.092), (0.026, 0.118), (0.036, 0.098)];

/// Glass, lid (the bell jar's cushion), tag and rubber, bedding, metal.
const _cols = [
  (0xFFBFEFE6, 0xFFF0468C, 0xFFF4D838, 0xFF7AC83C, 0xFFC8CCD4),
  (0xFFC8F0B0, 0xFF3A50D8, 0xFFF07A1E, 0xFF9A5AD0, 0xFFD0D4DC),
  (0xFFF0A830, 0xFF2A2630, 0xFFD82A44, 0xFF3EB8A8, 0xFF8A8E9A),
  (0xFFD8C8F4, 0xFFC82050, 0xFF38D8F0, 0xFF26242E, 0xFFE0B040),
];

const _twig = 0xFF6A4428, _string = 0xFFEADFC8;

void _shape(ShapeKit k, int g) {
  final (r, h) = _dims[g];
  final (glass, lid, accent, bed, metal) = _cols[g];
  final enamel = photoTexId('enamel');
  final metalTex = photoTexId(
    g == 3
        ? 'brass'
        : g == 2
        ? 'gunmetal'
        : 'silver_chrome',
  );
  void rod(
    Vector3 a,
    Vector3 b,
    int c, {
    double t = 0.001,
    String group = 'body',
    String? tex,
  }) => bPut(k, bRod(a, b, t), c, group: group, tex: tex);

  if (g == 3) {
    // The clawed base, its cushion, a perch; the glass lifts off whole.
    const rb = 0.044, yb = 0.019;
    for (var i = 0; i < 4; i++) {
      final a = math.pi / 4 + i * math.pi / 2;
      final x = math.cos(a), z = math.sin(a);
      k.box(
        0.010,
        0.006,
        0.016,
        metal,
        x * 0.040,
        0.005,
        z * 0.040,
        turnY: math.pi / 2 - a,
        tex: metalTex,
        map: const TexMap(0.05, 0.05),
      );
      // (The claw's toes.)
      for (final s in [-1.0, 0.0, 1.0]) {
        final ax = -z * s * 0.0034, az = x * s * 0.0034;
        bPut(
          k,
          bLoft([(0, 0.0022), (0.003, 0.0018), (0.0055, 0.0004)], n: 4),
          metal,
          tex: metalTex,
          m: Matrix4.translation(Vector3(x * 0.050 + ax, 0, z * 0.050 + az)),
        );
      }
    }
    bPut(
      k,
      bLoft([
        (0.008, rb - 0.003),
        (0.010, rb),
        (0.013, rb),
        (0.015, rb - 0.005),
        (yb, rb - 0.005),
      ]),
      metal,
      tex: metalTex,
    );
    bPut(
      k,
      bLoft([
        (yb, r - 0.007),
        (yb + 0.004, r - 0.008),
        (yb + 0.005, r - 0.012),
      ]),
      lid,
      tex: photoTexId('taffeta_smooth'),
    );
    bPut(
      k,
      bLoft([(0.0095, 0.022), (0.0125, 0.022)], n: 6),
      accent,
      inside: true,
    );
    // The perch.
    final top = yb + 0.047;
    rod(Vector3(0, yb + 0.005, 0), Vector3(0, top, 0), bed, t: 0.0016);
    rod(Vector3(-0.015, top, 0), Vector3(0.015, top, 0), bed, t: 0.0016);
    rod(
      Vector3(0.006, yb + 0.022, 0.001),
      Vector3(0.016, yb + 0.03, 0.006),
      _twig,
    );
    // The glass, its band and its knob.
    final y1 = yb + h;
    bPut(
      k,
      bLoft([
        (yb + 0.001, r),
        (yb + h * 0.70, r),
        (yb + h * 0.92, r * 0.6),
        (y1, r * 0.22),
      ], capBottom: false),
      glass,
      group: 'lid',
      clear: true,
    );
    bPut(
      k,
      bLoft(
        [(yb, r + 0.0025), (yb + 0.005, r + 0.0025), (yb + 0.006, r + 0.0008)],
        capBottom: false,
        capTop: false,
      ),
      metal,
      group: 'lid',
      tex: metalTex,
    );
    bPut(
      k,
      bLoft([
        (y1 + 0.0005, 0.0075),
        (y1 + 0.003, 0.0075),
        (y1 + 0.005, 0.0035),
        (y1 + 0.009, 0.0035),
        (y1 + 0.012, 0.0075),
        (y1 + 0.016, 0.0055),
        (y1 + 0.022, 0.0006),
      ]),
      metal,
      group: 'lid',
      tex: metalTex,
    );
    k.movable(
      'lid',
      Movable(
        Vector3(0, yb, -r - 0.002),
        axis: Vector3(1, 0, 0),
        angle: -1.5,
        clears: true,
      ),
    );
    return;
  }

  final y0 = g == 2 ? 0.006 : 0.0;
  final rn = r * 0.78, rl = rn + 0.004;
  final top = y0 + h;
  if (g == 2) {
    bPut(
      k,
      bLoft([(0, r + 0.007), (0.003, r + 0.007), (y0 - 0.0005, r + 0.002)]),
      metal,
      tex: metalTex,
    );
  }
  bPut(
    k,
    bLoft([
      (y0 + 0.001, r * 0.86),
      (y0 + 0.006, r),
      (y0 + h * 0.80, r),
      (y0 + h * 0.91, rn),
      (top, rn),
    ], capTop: false),
    glass,
    clear: true,
  );
  // The bedding, a twig to perch on.
  bPut(
    k,
    bLoft([
      (y0 + 0.003, r * 0.78),
      (y0 + 0.008, r * 0.8),
      (y0 + 0.010, r * 0.6),
    ]),
    bed,
    tex: photoTexId('foam_teal'),
  );
  final tip = Vector3(r * 0.5, y0 + h * 0.56, -r * 0.3);
  rod(Vector3(-r * 0.5, y0 + 0.010, r * 0.2), tip, _twig, t: 0.002);
  rod(
    Vector3(0, y0 + h * 0.30, -r * 0.03),
    Vector3(-r * 0.25, y0 + h * 0.46, -r * 0.45),
    _twig,
    t: 0.0013,
  );
  // A blank tag on a string round the neck.
  final ny = y0 + h * 0.935;
  bPut(k, bHoop(bCircle(Vector3(0, ny, 0), rn + 0.0014), 0.0008), _string);
  final tx = r * 0.45, tz = r * 0.92 + 0.003;
  rod(
    Vector3(tx * 0.5, ny, rn * 0.9),
    Vector3(tx, y0 + h * 0.76, tz),
    _string,
    t: 0.0006,
  );
  k.box(
    0.011,
    0.017,
    0.0012,
    accent,
    tx + 0.001,
    y0 + h * 0.76 - 0.008,
    tz + 0.0008,
    turnZ: 0.2,
    tex: photoTexId('paper'),
    map: const TexMap(0.05, 0.05),
  );

  // The lid.
  final ly = top + (g == 1 ? 0.003 : 0.0006);
  if (g == 1) {
    // A thick glass rim, the rubber ring and its tab.
    bPut(
      k,
      bLoft(
        [(top - 0.005, rn + 0.0005), (top - 0.004, rl), (top, rl)],
        capBottom: false,
        capTop: false,
      ),
      glass,
      clear: true,
    );
    bPut(
      k,
      bLoft(
        [
          (top + 0.0004, rl + 0.001),
          (top + 0.0026, rl + 0.001),
          (top + 0.0026, rn - 0.0015),
          (top + 0.0004, rn - 0.0015),
        ],
        capBottom: false,
        capTop: false,
      ),
      accent,
      tex: photoTexId('rubber'),
    );
    k.box(
      0.007,
      0.0016,
      0.007,
      accent,
      rl * 0.5,
      top + 0.0015,
      rl * 0.9 + 0.002,
      turnY: 0.5,
    );
  }
  final List<(double, double)> lidProfile = switch (g) {
    0 => [(ly, rl), (ly + 0.007, rl), (ly + 0.009, rl - 0.003)],
    1 => [
      (ly, rl),
      (ly + 0.004, rl),
      (ly + 0.008, rl * 0.7),
      (ly + 0.009, rl * 0.45),
    ],
    _ => [
      (ly, rl + 0.001),
      (ly + 0.004, rl + 0.001),
      (ly + 0.007, rl * 0.42),
      (ly + 0.013, rl * 0.28),
      (ly + 0.020, rl * 0.62),
      (ly + 0.026, rl * 0.34),
      (ly + 0.033, 0.0006),
    ],
  };
  bPut(k, bLoft(lidProfile), lid, group: 'lid', tex: enamel);
  if (g == 0) {
    // (A screw lid's skirt.)
    bPut(
      k,
      bLoft(
        [(top - 0.006, rl + 0.0004), (ly, rl + 0.0004)],
        capBottom: false,
        capTop: false,
      ),
      lid,
      group: 'lid',
      tex: enamel,
    );
  }
  bPut(
    k,
    bLoft([(ly + 0.001, rn * 0.7), (ly + 0.003, rn * 0.7)], n: 6),
    bed,
    group: 'lid',
    inside: true,
  );
  if (g == 1) {
    // The wire clamp: a bail over the lid, its hinge behind, its lever.
    final x = rl + 0.0022;
    bPut(
      k,
      bWire([
        Vector3(-x, ly - 0.002, 0),
        Vector3(-x, ly + 0.007, 0),
        Vector3(-x * 0.45, ly + 0.0125, 0),
        Vector3(x * 0.45, ly + 0.0125, 0),
        Vector3(x, ly + 0.007, 0),
        Vector3(x, ly - 0.002, 0),
      ], 0.001),
      metal,
      group: 'lid',
      tex: metalTex,
    );
    for (final s in [-1.0, 1.0]) {
      rod(
        Vector3(s * 0.007, ny, -rn - 0.002),
        Vector3(s * 0.007, ly, -rl - 0.0025),
        metal,
        tex: metalTex,
      );
    }
    rod(
      Vector3(-0.007, ly, -rl - 0.0025),
      Vector3(0.007, ly, -rl - 0.0025),
      metal,
      tex: metalTex,
    );
    rod(
      Vector3(-r * 0.3, ny, rn + 0.002),
      Vector3(-r * 0.3, y0 + h * 0.74, r * 0.95 + 0.003),
      metal,
      t: 0.0012,
      tex: metalTex,
    );
  }
  if (g == 2) {
    // The cage: four bars bent in at the shoulder, two hoops.
    final rc = r + 0.0028;
    for (var i = 0; i < 4; i++) {
      final a = math.pi / 4 + i * math.pi / 2;
      Vector3 p(double rad, double y) =>
          Vector3(math.cos(a) * rad, y, math.sin(a) * rad);
      bPut(
        k,
        bWire([
          p(rc + 0.006, 0.003),
          p(rc + 0.0022, y0 + 0.006),
          p(rc + 0.0022, y0 + h * 0.80),
          p(rn + 0.0035, y0 + h * 0.90),
        ], 0.0011),
        metal,
        tex: metalTex,
      );
    }
    for (final f in [0.26, 0.62]) {
      bPut(
        k,
        bHoop(bCircle(Vector3(0, y0 + h * f, 0), rc), 0.0011),
        metal,
        tex: metalTex,
      );
    }
  }
  k.movable(
    'lid',
    Movable(
      Vector3(0, ly, -rl - 0.001),
      axis: Vector3(1, 0, 0),
      angle: -1.85,
      clears: true,
    ),
  );
}

List<ColourSlot> _slots(int g) {
  final (glass, lid, accent, bed, metal) = _cols[g];
  return [
    ColourSlot('body', [glass]),
    ColourSlot('trim', [lid]),
    ColourSlot('accent', [accent]),
    ColourSlot('fabric', [bed]),
    if (g > 0) ColourSlot('metal', [metal]),
  ];
}

List<RoomColourway> _ways(int g) => [
  const RoomColourway(
    'clearCandy',
    'Rose glass, clear lime lid',
    colours: {
      'body': 0xFFF4B8D0,
      'trim': 0xFFA8E040,
      'accent': 0xFF2E50C8,
      'fabric': 0xFFF08A1E,
    },
    clear: {'body', 'trim'},
  ),
  RoomColourway(
    'poison',
    'Poison green and violet',
    colours: {
      // (The bell jar's glass moves: it keeps its own tint.)
      if (g != 3) 'body': 0xFF9CF070,
      'trim': 0xFF7A2AD0,
      'accent': 0xFFF4EEDC,
      'fabric': 0xFFE83C8C,
    },
  ),
  RoomColourway(
    'smoke',
    'Smoked glass and bone',
    colours: {
      if (g != 3) 'body': 0xFFA89C94,
      'trim': 0xFFD8D0BC,
      'accent': 0xFF8A6A5A,
      'fabric': 0xFF4A4650,
    },
    muted: true,
  ),
];

List<CatchClip> _clips(int g) {
  // (The bell jar's glass is heavy: slower, and it lifts less far.)
  final slow = g == 3 ? 1.25 : 1 + g * 0.05;
  double s(double t) => t * slow;
  // (The bell jar's base stays on its claws: only its glass is thrown.)
  List<double> q(List<double> v) => g == 3 ? [for (final x in v) x * 0.16] : v;
  return [
    CatchClip(catchHeld, 1.8, {
      catchBody: [
        bK(0, at: [0, 0, 0], turn: [0, 0, 0]),
        bK(0.9, at: [0, 0.003, 0], turn: [3, 8, 2], e: true),
        bK(1.8, at: [0, 0, 0], turn: [0, 0, 0], e: true),
      ],
    }, loop: true),
    CatchClip(
      catchSetDown,
      s(0.8),
      {
        catchBody: [
          bK(0, at: [0, 0.06, 0], turn: [0, -20, -9]),
          bK(s(0.32), at: [0, 0, 0], turn: [0, 0, -4]),
          bK(s(0.44), at: [0, 0.003, 0], turn: [0, 0, 5]),
          bK(s(0.58), at: [0, 0, 0], turn: [0, 0, -2]),
          bK(s(0.8), at: [0, 0, 0], turn: [0, 0, 0], e: true),
        ],
        'lid': [
          bK(0, o: 0),
          bK(s(0.32), o: 0),
          bK(s(0.4), o: 0.07),
          bK(s(0.5), o: 0),
        ],
      },
      marks: {'land': s(0.32)},
    ),
    CatchClip(catchOpen, s(0.6), {
      'lid': [
        bK(0, o: 0),
        bK(s(0.1), o: -0.02, at: [0, -0.001, 0]),
        bK(s(0.16), o: 0.1, at: [0, 0.003, 0]),
        bK(s(0.42), o: 1.1, at: [0, 0, 0], e: true),
        bK(s(0.6), o: 1, e: true),
      ],
      catchBody: [
        bK(0, turn: [0, 0, 0]),
        bK(s(0.16), turn: [3, 0, 0]),
        bK(s(0.42), turn: [-4, 0, 0]),
        bK(s(0.6), turn: [0, 0, 0], e: true),
      ],
    }),
    CatchClip(
      catchTakeIn,
      s(1.1),
      {
        'lid': [
          bK(0, o: 1),
          bK(s(0.5), o: 1.06),
          bK(s(0.6), o: 1.12),
          bK(s(0.78), o: 0),
          bK(s(0.86), o: 0.09, at: [0, 0.002, 0]),
          bK(s(0.96), o: 0, at: [0, 0, 0]),
        ],
        catchBody: [
          bK(0, at: [0, 0, 0], turn: [0, 0, 0]),
          bK(s(0.25), turn: [-6, 0, 3], e: true),
          bK(s(0.5), at: [0, 0.002, 0], turn: [-9, 0, -3]),
          bK(s(0.62), at: [0, 0, 0], turn: [4, 0, 5]),
          bK(s(0.78), at: [0, -0.001, 0], turn: [0, 0, -4]),
          bK(s(0.9), at: [0, 0.002, 0], turn: [0, 0, 2]),
          bK(s(1.1), at: [0, 0, 0], turn: [0, 0, 0], e: true),
        ],
      },
      marks: {'in': s(0.52), 'snap': s(0.78)},
    ),
    // One: it rocks from side to side, the lid chattering.
    const CatchClip(
      catchShake1,
      0.8,
      {
        catchBody: [
          CatchKey(0, at: [0, 0, 0], turn: [0, 0, 0]),
          CatchKey(0.12, at: [0.003, 0.001, 0], turn: [0, 0, -13]),
          CatchKey(0.28, at: [-0.003, 0.001, 0], turn: [0, 0, 12]),
          CatchKey(0.42, at: [0.002, 0, 0], turn: [0, 0, -8]),
          CatchKey(0.55, at: [-0.001, 0, 0], turn: [0, 0, 5]),
          CatchKey(0.8, at: [0, 0, 0], turn: [0, 0, 0], ease: true),
        ],
        'lid': [
          CatchKey(0, open: 0),
          CatchKey(0.12, open: 0.09),
          CatchKey(0.2, open: 0),
          CatchKey(0.28, open: 0.07),
          CatchKey(0.36, open: 0),
          CatchKey(0.42, open: 0.04),
          CatchKey(0.5, open: 0),
        ],
      },
      marks: {'tick1': 0.12, 'tick2': 0.28, 'tick3': 0.42},
    ),
    // Two: something runs round inside; it turns on the spot and the lid
    // lifts all round.
    const CatchClip(
      catchShake2,
      0.8,
      {
        catchBody: [
          CatchKey(0, at: [0, 0, 0], turn: [0, 0, 0]),
          CatchKey(0.1, turn: [7, 25, 0]),
          CatchKey(0.22, turn: [0, 60, 7]),
          CatchKey(0.34, turn: [-7, 20, 0]),
          CatchKey(0.46, turn: [0, -30, -7]),
          CatchKey(0.6, turn: [4, -8, 0]),
          CatchKey(0.8, turn: [0, 0, 0], ease: true),
        ],
        'lid': [
          CatchKey(0, open: 0, at: [0, 0, 0], turn: [0, 0, 0]),
          CatchKey(0.1, at: [0, 0.003, 0], turn: [0, 0, 7]),
          CatchKey(0.22, at: [0, 0.002, 0], turn: [0, 0, -7]),
          CatchKey(0.34, at: [0, 0.004, 0], turn: [0, 0, 5]),
          CatchKey(0.46, at: [0, 0.001, 0], turn: [0, 0, -4]),
          CatchKey(0.56, at: [0, 0, 0], turn: [0, 0, 0]),
        ],
      },
      marks: {'tick1': 0.1, 'tick2': 0.34, 'tick3': 0.56},
    ),
    // Three: it hops, and the lid is thumped open a crack and slams.
    const CatchClip(
      catchShake3,
      0.8,
      {
        catchBody: [
          CatchKey(0, at: [0, 0, 0], turn: [0, 0, 0]),
          CatchKey(0.08, at: [0, -0.001, 0], turn: [0, 0, 0]),
          CatchKey(0.2, at: [0, 0.014, 0], turn: [10, 0, 4], ease: true),
          CatchKey(0.34, at: [0, 0, 0], turn: [6, 0, 0]),
          CatchKey(0.42, at: [0, 0.004, 0], turn: [-5, 0, -3]),
          CatchKey(0.52, at: [0, 0, 0], turn: [2, 0, 0]),
          CatchKey(0.8, at: [0, 0, 0], turn: [0, 0, 0], ease: true),
        ],
        'lid': [
          CatchKey(0, open: 0),
          CatchKey(0.1, open: 0),
          CatchKey(0.2, open: 0.26),
          CatchKey(0.34, open: 0),
          CatchKey(0.4, open: 0.1),
          CatchKey(0.5, open: 0),
        ],
      },
      marks: {'tick1': 0.2, 'tick2': 0.34, 'tick3': 0.5},
    ),
    const CatchClip(
      catchHold,
      0.7,
      {
        'lid': [
          CatchKey(0, open: 0, at: [0, 0, 0]),
          CatchKey(0.1, open: 0.05, at: [0, 0.001, 0]),
          CatchKey(0.2, open: -0.01, at: [0, -0.001, 0]),
          CatchKey(0.34, open: 0, at: [0, 0, 0]),
        ],
        catchBody: [
          CatchKey(0, at: [0, 0, 0], turn: [0, 0, 0]),
          CatchKey(0.2, at: [0, -0.001, 0], turn: [0, 0, 2]),
          CatchKey(0.34, at: [0, 0, 0], turn: [0, 0, -1]),
          CatchKey(0.7, at: [0, 0, 0], turn: [0, 0, 0], ease: true),
        ],
      },
      marks: {'snap': 0.2},
    ),
    // The lid is blown back and the jar goes over on its side.
    CatchClip(
      catchBreakOpen,
      s(1.0),
      {
        'lid': [
          bK(0, o: 0, at: [0, 0, 0]),
          bK(s(0.06), o: -0.02),
          bK(s(0.16), o: 1.25, at: [0, 0.006, 0]),
          bK(s(0.3), o: 1.05, at: [0, 0, 0]),
          bK(s(0.44), o: 1.2),
          bK(s(1.0), o: 1.12, e: true),
        ],
        catchBody: [
          bK(0, at: q([0, 0, 0]), turn: q([0, 0, 0])),
          bK(s(0.06), at: q([0, -0.001, 0]), turn: q([0, 0, 0])),
          bK(s(0.16), at: q([0, 0.02, 0]), turn: q([-12, 0, 10])),
          bK(s(0.34), at: q([0.01, 0.004, 0]), turn: q([-6, 10, -40])),
          bK(s(0.5), at: q([0.02, -0.012, 0]), turn: q([0, 20, -88])),
          bK(s(0.6), at: q([0.022, -0.008, 0]), turn: q([0, 26, -82])),
          bK(s(0.72), at: q([0.024, -0.012, 0]), turn: q([0, 32, -90])),
          bK(s(1.0), at: q([0.024, -0.012, 0]), turn: q([0, 40, -90]), e: true),
        ],
      },
      marks: {'burst': s(0.12), 'out': s(0.2)},
    ),
    // Tipped forward, the lid eased up, and the creature shaken out.
    CatchClip(
      catchLetOut,
      s(1.5),
      {
        'lid': [
          bK(0, o: 0),
          bK(s(0.3), o: 0),
          bK(s(0.5), o: 0.35, e: true),
          bK(s(0.62), o: 0.3),
          bK(s(0.9), o: 1, e: true),
          bK(s(1.5), o: 1),
        ],
        catchBody: [
          bK(0, at: q([0, 0, 0]), turn: q([0, 0, 0])),
          bK(s(0.3), at: q([0, 0.01, 0]), turn: q([24, 0, 0]), e: true),
          bK(s(0.62), at: q([0, 0.012, 0]), turn: q([30, 0, 0])),
          bK(s(0.9), at: q([0, 0.016, 0.004]), turn: q([62, 0, 0]), e: true),
          bK(s(1.0), at: q([0, 0.02, 0.008]), turn: q([70, 0, 6])),
          bK(s(1.08), at: q([0, 0.016, 0.004]), turn: q([60, 0, -6])),
          bK(s(1.16), at: q([0, 0.02, 0.008]), turn: q([70, 0, 0])),
          bK(s(1.5), at: q([0, 0, 0]), turn: q([0, 0, 0]), e: true),
        ],
      },
      marks: {'out': s(1.0)},
    ),
  ];
}

final catchJar = CatchThing(
  id: 'ctJar',
  label: 'Specimen jar',
  idea:
      'A specimen jar of faceted glass with a perch inside: the lid swings '
      'up, the creature goes in, the lid clamps down. It rocks the jar and '
      'thumps the lid from inside.',
  grades: const ['Jam jar', 'Preserving jar', 'Apothecary', 'Bell jar'],
  gradeLooks: const [
    'squat aqua glass, a pink screw lid, a yellow tag',
    'taller green glass, a thick rim, an orange rubber ring, a wire clamp, '
        'a cobalt lid',
    'tall amber glass in a dark cage on a foot ring, a black finial lid',
    'a lilac faceted glass bell with a brass knob, on a clawed brass base '
        'with a crimson cushion and a perch',
  ],
  shape: _shape,
  slots: _slots,
  ways: _ways,
  clips: _clips,
  delivered: catchSetDown,
  mouth: const [0, 0.1, 0],
  mouthWay: const [0, 1, 0],
  grip: const [0, 0.05, 0.03],
  middle: const [0, 0.045, 0],
);
