/// A catching thing: a locket on a short chain ([catchLocket]). Its flat
/// case opens like a book: a frame in each half, one empty, one with a
/// plain plate where the creature's picture would be. Four grades: a
/// plain oval; a heart with a bail; an octagon with a raised gem and
/// hinge knuckles; a winged and crowned one with a clasp. 4 to 6 cm.
///
/// Lying on a table, its top toward the back (the chain runs off there
/// and round to the right, ending in a finger loop), hinged on the left:
/// the lid (`lid`) stands up to the left. It swings about its finger loop.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart';
import 'catalogue.dart';
import 'catch_c_geo.dart';
import 'catch_things.dart';
import 'colourways.dart';

/// Half width, half depth, half thickness.
const _dims = [
  (0.017, 0.021, 0.0040),
  (0.022, 0.021, 0.0045),
  (0.022, 0.026, 0.0050),
  (0.024, 0.028, 0.0055),
];

/// Case, frames, plate, metal.
const _cols = [
  (0xFFE8506A, 0xFFF4EEDC, 0xFF3CC8C0, 0xFFC8CCD4),
  (0xFF7A3CC8, 0xFFF08CC0, 0xFFF4D838, 0xFFD0D4DC),
  (0xFFB01E6E, 0xFF38D8F0, 0xFFA8E040, 0xFFC89A48),
  (0xFF24222C, 0xFFE83C8C, 0xFF2EE0A0, 0xFFE0BC50),
];

const _wall = 0.0014, _floor = 0.0011, _gap = 0.0006;

List<AgP> _plan(int g) {
  final (rx, rz, _) = _dims[g];
  switch (g) {
    case 0:
      return agEllipse(0, 0, rx, rz, seg: 12);
    case 1:
      return _heart(rx, rz);
    case 2:
      return ccPoly(rx / math.cos(math.pi / 8), rz / math.cos(math.pi / 8), 8);
    default:
      // An oval with a point at the front.
      return [
        for (final (x, z) in agEllipse(0, 0, rx, rz, seg: 14))
          (x, z > rz * 0.9 ? z * 1.1 : z),
      ];
  }
}

double _bailR(int g) => g == 0 ? 0.0026 : 0.0032;

/// A heart in plan, its point to the front.
List<AgP> _heart(double rx, double rz) => [
  for (var i = 0; i < 18; i++)
    () {
      final t = 2 * math.pi * i / 18;
      final s = math.sin(t);
      final y =
          13 * math.cos(t) -
          5 * math.cos(2 * t) -
          2 * math.cos(3 * t) -
          math.cos(4 * t);
      return (rx * s * s * s, -rz * (y + 2.5) / 14.5);
    }(),
];

/// Where the case's top end is (z, on x = 0).
double _topZ(int g) {
  final (_, rz, _) = _dims[g];
  return g == 1 ? -rz * (5 + 2.5) / 14.5 : -rz;
}

/// The chain: where its links lie and where its finger loop is.
(List<(Vector3, Vector3)>, Vector3, double) _chain(int g) {
  final start = Vector3(0, 0, _topZ(g) - 0.0022 - 2 * _bailR(g));
  const pitch = 0.0037;
  final r = 0.013 + g * 0.003;
  final n = 7 + g;
  final links = <(Vector3, Vector3)>[];
  for (var i = 0; i < n; i++) {
    final a = pitch * (i + 0.5) / r;
    links.add((
      start + Vector3(r * (1 - math.cos(a)), 0, -r * math.sin(a)),
      Vector3(math.sin(a), 0, -math.cos(a)),
    ));
  }
  final loopR = 0.0062 + g * 0.0006;
  final a = pitch * n / r;
  final end =
      start +
      Vector3(r * (1 - math.cos(a)), 0, -r * math.sin(a)) +
      Vector3(math.sin(a), 0, -math.cos(a)) * (loopR + 0.0012);
  return (links, end, loopR);
}

void _shape(ShapeKit k, int g) {
  final c = Ck(k);
  final (rx, rz, hh) = _dims[g];
  final (body, frame, plate, metal) = _cols[g];
  final plan = _plan(g);
  const skin = 'enamel';
  final metalTex = switch (g) {
    0 || 1 => 'silver_chrome',
    2 => 'brass',
    _ => 'gold',
  };
  final top = 2 * hh + _gap;

  // The two halves.
  c.tray(plan, 0, hh, _wall, _floor, body, skin);
  c.tray(
    plan,
    hh + _gap,
    top,
    _wall,
    _floor,
    body,
    skin,
    group: 'lid',
    lid: true,
  );

  // A frame in each half; the back one holds the picture's plate.
  final heart = g == 1;
  final inPlan = heart
      ? _heart(rx * 0.74, rz * 0.74)
      : agInset(agCcw(plan), _wall + 0.0022);
  final hole = heart ? _heart(rx * 0.6, rz * 0.6) : null;
  c.rim(
    inPlan,
    0.0016,
    _floor,
    _floor + 0.0014,
    frame,
    metalTex,
    innerPlan: hole,
  );
  c.slab(
    heart ? _heart(rx * 0.58, rz * 0.58) : agInset(inPlan, 0.0018),
    _floor,
    _floor + 0.0007,
    plate,
    'acrylic',
  );
  c.rim(
    inPlan,
    0.0016,
    top - _floor - 0.0014,
    top - _floor,
    frame,
    metalTex,
    innerPlan: hole,
    group: 'lid',
    down: true,
  );

  // The hinge, on the left.
  final hx = -rx - 0.0009;
  final knuckles = g >= 2 ? [-0.5, 0.0, 0.5] : [0.0];
  for (final (i, kz) in knuckles.indexed) {
    final len = g >= 2 ? rz * 0.34 : rz * 0.7;
    c.tube(
      [
        Vector3(hx, hh + _gap / 2, kz * rz - len / 2),
        Vector3(hx, hh + _gap / 2, kz * rz + len / 2),
      ],
      g >= 2 ? 0.0016 : 0.0012,
      metal,
      metalTex,
      sides: 6,
      group: i.isOdd ? 'lid' : 'body',
    );
  }
  k.movable(
    'lid',
    Movable(
      Vector3(hx, hh + _gap / 2, 0),
      axis: Vector3(0, 0, 1),
      angle: 2.0,
      clears: true,
    ),
  );

  // The lug at the top and the bail through it.
  final tz = _topZ(g);
  c.box(0.004, 0.003, 0.003, metal, metalTex, 0, hh * 0.55, tz - 0.0015);
  final bailR = _bailR(g);
  c.tube(
    ccLoop(
      Vector3(0, bailR + 0.0002, tz - 0.0032 - bailR),
      Vector3(0, 0, 1),
      Vector3(0, 1, 0),
      bailR,
      n: 8,
    ),
    g == 0 ? 0.0006 : 0.0009,
    metal,
    metalTex,
    sides: 4,
  );

  // The chain and its finger loop.
  final (links, end, loopR) = _chain(g);
  const lr = 0.0005;
  for (final (i, (p, dir)) in links.indexed) {
    final side = Vector3(-dir.z, 0, dir.x);
    c.tube(
      i.isEven
          ? ccLoop(
              Vector3(p.x, lr + 0.0002, p.z),
              dir,
              side,
              0.0025,
              r2: 0.0016,
              n: 6,
            )
          : ccLoop(
              Vector3(p.x, 0.0016 + lr, p.z),
              dir,
              Vector3(0, 1, 0),
              0.0025,
              r2: 0.0016,
              n: 6,
            ),
      lr,
      metal,
      metalTex,
      sides: 3,
    );
  }
  c.tube(
    ccLoop(
      Vector3(end.x, 0.0011, end.z),
      Vector3(1, 0, 0),
      Vector3(0, 0, 1),
      loopR,
      n: 10,
    ),
    0.0009,
    metal,
    metalTex,
    sides: 4,
  );

  // What only a clear case shows: the pin through the hinge.
  c.tube(
    [
      Vector3(hx, hh + _gap / 2, -rz * 0.8),
      Vector3(hx, hh + _gap / 2, rz * 0.8),
    ],
    0.0005,
    frame,
    null,
    sides: 3,
    inside: true,
  );

  if (g == 1) {
    // A small raised heart on the lid.
    c.slab(
      _heart(rx * 0.42, rz * 0.42),
      top,
      top + 0.0012,
      plate,
      'enamel',
      group: 'lid',
    );
  }
  if (g == 2) {
    // A raised gem in a collar.
    c.lathe(
      [(top, 0.0082), (top + 0.0012, 0.0082), (top + 0.0012, 0.0066)],
      metal,
      metalTex,
      seg: 8,
      group: 'lid',
    );
    c.lathe(
      [
        (top, 0.0064),
        (top + 0.0026, 0.0064),
        (top + 0.0048, 0.003),
        (top + 0.0048, 0),
      ],
      plate,
      'acrylic',
      seg: 6,
      group: 'lid',
    );
    // Studs at four corners.
    for (final (sx, sz) in [(1, 1), (1, -1), (-1, 1), (-1, -1)]) {
      c.box(
        0.0024,
        0.001,
        0.0024,
        metal,
        metalTex,
        sx * rx * 0.58,
        top + 0.0005,
        sz * rz * 0.66,
        group: 'lid',
      );
    }
  }
  if (g == 3) {
    // Wings, swept back, low at the sides of the back half.
    for (final s in [1.0, -1.0]) {
      c.slab(
        [
          (s * (rx + 0.0002), -rz * 0.05),
          (s * (rx + 0.013), -rz * 0.15),
          (s * (rx + 0.010), -rz * 0.32),
          (s * (rx + 0.017), -rz * 0.5),
          (s * (rx + 0.011), -rz * 0.64),
          (s * (rx + 0.015), -rz * 0.86),
          (s * (rx - 0.003), -rz * 0.72),
        ],
        0.0002,
        0.0018,
        metal,
        metalTex,
      );
    }
    // A crown on the lid: a band and five points.
    c.slab(
      [
        (-0.011, 0.004),
        (0.011, 0.004),
        (0.013, -0.008),
        (0.008, -0.003),
        (0.0045, -0.0105),
        (0.0, -0.004),
        (-0.0045, -0.0105),
        (-0.008, -0.003),
        (-0.013, -0.008),
      ].map((p) => (p.$1, p.$2 - rz * 0.12)).toList(),
      top,
      top + 0.0014,
      metal,
      metalTex,
      group: 'lid',
    );
    c.lathe(
      [
        (top, 0.0042),
        (top + 0.002, 0.0042),
        (top + 0.0036, 0.0018),
        (top + 0.0036, 0),
      ],
      plate,
      'acrylic',
      seg: 6,
      z: rz * 0.42,
      group: 'lid',
    );
    // The clasp, on the right: a tab on the lid over a stud on the back.
    c.box(
      0.0012,
      0.006,
      0.006,
      metal,
      metalTex,
      rx + 0.0008,
      top - 0.003,
      0,
      group: 'lid',
    );
    c.box(0.0016, 0.002, 0.003, frame, metalTex, rx + 0.0009, hh * 0.45, 0);
  }
}

List<ColourSlot> _slots(int g) {
  final (body, frame, plate, metal) = _cols[g];
  return [
    ColourSlot('body', [body]),
    ColourSlot('trim', [frame]),
    ColourSlot('accent', [plate]),
    ColourSlot('metal', [metal]),
  ];
}

const _ways = [
  RoomColourway(
    'clearLime',
    'Clear lime case, violet plate',
    colours: {
      'body': 0xFFB8F060,
      'trim': 0xFFF4EEDC,
      'accent': 0xFF7A3CC8,
      'metal': 0xFFD0D4DC,
    },
    clear: {'body'},
  ),
  RoomColourway(
    'tangerineTeal',
    'Tangerine and teal',
    colours: {
      'body': 0xFFF08A1E,
      'trim': 0xFF1E9C9C,
      'accent': 0xFFF4E2B0,
      'metal': 0xFFC8CCD4,
    },
  ),
  RoomColourway(
    'boneBlood',
    'Bone and blood',
    colours: {
      'body': 0xFFE4DCC8,
      'trim': 0xFF3A3640,
      'accent': 0xFFB01E2E,
      'metal': 0xFF8A8690,
    },
    muted: true,
  ),
];

List<CatchClip> _clips(int g) {
  final (links, end, _) = _chain(g);
  assert(links.isNotEmpty && end.y == 0);
  // (It swings on the table about its finger loop; the halves chatter.)
  final shakes = [
    CatchClip(
      catchShake1,
      0.8,
      {
        'lid': ccChatter(0.05, 3, 0.1, gap: 0.09),
        catchBody: [
          ck(0, at: [0, 0, 0], turn: [0, 0, 0]),
          ck(0.12, turn: [0, 13, 0], e: true),
          ck(0.3, turn: [0, -10, 0], e: true),
          ck(0.46, turn: [0, 6, 0], e: true),
          ck(0.6, turn: [0, -2, 0], e: true),
          ck(0.8, turn: [0, 0, 0], e: true),
        ],
      },
      marks: const {'tick1': 0.1, 'tick2': 0.19, 'tick3': 0.28},
    ),
    CatchClip(
      catchShake2,
      0.8,
      {
        'lid': [
          ck(0, o: 0),
          ck(0.1, o: 0.16),
          ck(0.16, o: 0),
          ck(0.22, o: 0.1),
          ck(0.27, o: 0),
          ck(0.32, o: 0.06),
          ck(0.36, o: 0),
        ],
        // (Jerked up by its chain and dropped.)
        catchBody: [
          ck(0, at: [0, 0, 0], turn: [0, 0, 0]),
          ck(0.1, at: [0, 0.002, 0], turn: [9, -6, 0]),
          ck(0.2, at: [0, 0, 0], turn: [0, -8, 0]),
          ck(0.28, at: [0, 0.001, 0], turn: [4, -3, 0]),
          ck(0.38, at: [0, 0, 0], turn: [0, 2, 0]),
          ck(0.8, at: [0, 0, 0], turn: [0, 0, 0], e: true),
        ],
      },
      marks: const {'tick1': 0.16, 'tick2': 0.27, 'tick3': 0.36},
    ),
    CatchClip(
      catchShake3,
      0.9,
      {
        'lid': ccChatter(0.04, 5, 0.22, gap: 0.08, fade: 0.8),
        catchBody: [
          ck(0, at: [0, 0, 0], turn: [0, 0, 0]),
          ck(0.1, turn: [0, -18, 0], e: true),
          ck(0.24, turn: [5, 20, 0]),
          ck(0.38, turn: [0, -14, 0]),
          ck(0.5, turn: [3, 9, 0]),
          ck(0.64, turn: [0, -4, 0], e: true),
          ck(0.9, turn: [0, 0, 0], e: true),
        ],
      },
      marks: const {
        'tick1': 0.08,
        'tick2': 0.16,
        'tick3': 0.24,
        'tick4': 0.32,
        'tick5': 0.4,
      },
    ),
  ];
  return lidClips(
    lid: 'lid',
    shakes: shakes,
    slow: 1 + g * 0.05,
    u: 0.03,
    thrown: false,
    leanOut: const [6, 0],
    lidBurst: 1.25,
  );
}

List<double> _loop(int g) {
  final (_, end, _) = _chain(g);
  return [end.x, 0.002, end.z];
}

// (The finger loop of the second grade: what every grade swings about,
// near enough.)
final catchLocket = CatchThing(
  id: 'ctLocket',
  label: 'Locket',
  idea:
      'A locket on a short chain: the case opens like a book, the '
      'creature goes in where the picture would be, and it shuts. It '
      'swings on its chain and its halves chatter.',
  grades: const ['Oval', 'Heart', 'Octagon', 'Winged'],
  gradeLooks: const [
    'a small plain oval, coral red, thin silver chain',
    'a heart with a raised heart on it, violet, a bigger bail',
    'an octagon with a raised green gem, studs and three hinge knuckles, '
        'magenta and brass',
    'black with gold wings, a crown and a clasp, the longest chain',
  ],
  shape: _shape,
  slots: _slots,
  ways: (_) => _ways,
  clips: _clips,
  mouth: const [0, 0.012, 0],
  mouthWay: const [0, 1, 0],
  grip: _loop(1),
  middle: _loop(1),
  delivered: catchSetDown,
);
