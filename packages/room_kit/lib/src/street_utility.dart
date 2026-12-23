part of 'street_objects.dart';

// The road system's street furniture (master list step 10j2, step 3),
// from the road-system study pictures (review/refs/road_system: wooden
// utility poles with crossarms down a town street, a red post box on a
// street corner, a striped barricade, the shapes of road signs) and the
// suite's own look. Signs carry shapes only, never words or numbers:
//   sfUtilityPole a wooden utility pole: a tall tapered pole, a crossarm
//                 near its top with three insulators, a round transformer
//                 drum on a bracket under it
//   sfPostBox     a pillar post box: a round column on a plinth, a domed
//                 cap with a lip, the dark posting slot under it, a
//                 collection plate; its other look a box on a post (a
//                 street-corner mail box)
//   sfBarricade   a road barricade (a police line, roadworks): two folding
//                 legs, two striped boards across, an amber lamp on top
//                 (`glow`, for a game to flash)
//   sfSignRoad    a road sign on a post: an eight-sided stop shape (red, a
//                 white rim and bar); its other looks a diamond warning
//                 (yellow, a black bend arrow), a green direction board
//                 (two white arrows, a white rim)

// ------------------------------------------------------------- pole

const _upWood = 0xFF5A4636, _upArm = 0xFF4A3A2C, _upInsul = 0xFF6FA88E;
const _upCan = 0xFF8C949A;

void _utilityPole(ShapeKit k) {
  const top = 8.6;
  _lathe(
    k,
    const [(0, 0), (0, 0.15), (top, 0.11), (top + 0.04, 0.06), (top + 0.06, 0)],
    _upWood,
    'np_bark',
    seg: 8,
    a0: math.pi / 8,
  );
  // The crossarm along x, its braces up to the pole, three insulators.
  const ay = 7.9;
  _box(k, 2.2, 0.1, 0.1, _upArm, 0, ay, 0.175, tile: 'np_boards');
  for (final sx in const [-1.0, 1.0]) {
    _tube(
      k,
      [Vector3(sx * 0.55, ay - 0.05, 0.175), Vector3(0, ay - 0.55, 0.135)],
      0.025,
      _upCan,
      'gunmetal',
      sides: 4,
    );
  }
  for (final x in const [-0.95, -0.35, 0.95]) {
    _lathe(
      k,
      const [
        (0, 0),
        (0, 0.035),
        (0.06, 0.05),
        (0.1, 0.035),
        (0.16, 0.03),
        (0.17, 0),
      ],
      _upInsul,
      'plastic',
      seg: 6,
      at: Matrix4.translation(Vector3(x, ay + 0.05, 0.175)),
    );
  }
  // The transformer drum on its bracket, the pole's back.
  const cy = 6.3;
  _box(k, 0.1, 0.5, 0.15, _upCan, 0, cy + 0.1, -0.2, tile: 'gunmetal');
  _lathe(
    k,
    const [(0, 0), (0, 0.24), (0.8, 0.24), (0.84, 0.2), (0.86, 0)],
    _upCan,
    'gunmetal',
    seg: 10,
    at: Matrix4.translation(Vector3(0, cy - 0.35, -0.52)),
  );
}

// ------------------------------------------------------------- post box

const _pbBody = 0xFFD0302A, _pbCap = 0xFFD0302A, _pbDark = 0xFF1C1C20;
const _pbPlate = 0xFFE8E2D2;

void _postBox(ShapeKit k) {
  // Look 0: a pillar box.
  _lathe(
    k,
    const [
      (0, 0),
      (0, 0.245),
      (0.12, 0.245),
      (0.14, 0.23),
      (1.1, 0.23),
      (1.12, 0.245),
      (1.18, 0.245),
      (1.3, 0.2),
      (1.38, 0.1),
      (1.42, 0),
    ],
    _pbBody,
    'enamel',
    seg: 14,
    looks: {0},
  );
  _flat(
    k,
    _rect(0, 0, 0.26, 0.045),
    0.02,
    Matrix4.translation(Vector3(0, 0.98, 0.222)),
    _pbDark,
    looks: {0},
  );
  _flat(
    k,
    _rect(0, 0, 0.18, 0.13),
    0.012,
    Matrix4.translation(Vector3(0, 0.72, 0.224)),
    _pbPlate,
    looks: {0},
  );
  // Look 1: a box on a post, its top rounded, the slot in its front.
  _flat(
    k,
    _rect(0, 0, 0.09, 0.78),
    0.09,
    Matrix4.translation(Vector3(0, 0.39, -0.045)),
    _pbDark,
    looks: {1},
  );
  final arch = <AgP>[
    (-0.22, 0),
    (0.22, 0),
    for (var i = 0; i <= 8; i++)
      (
        0.22 * math.cos(i * math.pi / 8),
        0.42 + 0.22 * math.sin(i * math.pi / 8),
      ),
  ]..removeAt(2);
  _flat(
    k,
    arch,
    0.48,
    Matrix4.translation(Vector3(0, 0.78, -0.24)),
    _pbCap,
    back: true,
    looks: {1},
  );
  _flat(
    k,
    _rect(0, 0, 0.28, 0.04),
    0.02,
    Matrix4.translation(Vector3(0, 1.28, 0.228)),
    _pbDark,
    looks: {1},
  );
  _flat(
    k,
    _rect(0, 0, 0.2, 0.12),
    0.012,
    Matrix4.translation(Vector3(0, 1.02, 0.232)),
    _pbPlate,
    looks: {1},
  );
}

// ------------------------------------------------------------- barricade

const _brStripe = 0xFFEE6A1E, _brWhite = 0xFFF4F2EA, _brLeg = 0xFF5A5E66;
const _brLamp = 0xFFFFB02A;

void _barricade(ShapeKit k) {
  const w = 1.6;
  // The legs: an A at each end, its feet wide.
  for (final x in const [-w / 2 + 0.08, w / 2 - 0.08]) {
    for (final dz in const [-1.0, 1.0]) {
      _tube(
        k,
        [Vector3(x, 0.04, dz * 0.28), Vector3(x, 1.0, dz * 0.05)],
        0.025,
        _brLeg,
        'gunmetal',
        sides: 4,
      );
    }
    _box(k, 0.06, 0.04, 0.62, _brLeg, x, 0.02, 0, tile: 'rubber');
  }
  // Two boards across between the legs, striped slant-wise: each stripe
  // its own piece of the board, edge to edge (none laid over another).
  for (final y in const [0.55, 0.88]) {
    const t = 0.024, slant = 0.5, gap = 0.17;
    final n = (w / gap).ceil() + 2;
    for (var i = -1; i < n; i++) {
      final lo = -w / 2 - 0.1 + i * gap, hi = lo + gap;
      var poly = _rect(0, 0, w, 0.2);
      // (Between two slanting lines x - slant·y = lo and = hi.)
      poly = _clipPoly(poly, (x, y) => x - slant * y - lo);
      poly = _clipPoly(poly, (x, y) => hi - (x - slant * y));
      if (poly.length < 3) continue;
      _flat(
        k,
        poly,
        t,
        Matrix4.translation(Vector3(0, y, -t / 2)),
        i.isEven ? _brStripe : _brWhite,
        back: true,
      );
    }
  }
  // The lamp on top of one leg.
  _box(k, 0.04, 0.1, 0.04, _brLeg, w / 2 - 0.08, 1.07, 0, tile: 'gunmetal');
  _box(k, 0.14, 0.12, 0.07, _brLamp, w / 2 - 0.08, 1.18, 0, group: 'glow');
}

// ------------------------------------------------------------- road sign

const _rsRed = 0xFFC8282A, _rsYellow = 0xFFF2C434, _rsGreen = 0xFF1E7A4A;
const _rsWhite = 0xFFF4F2EA, _rsBlack = 0xFF1E1E22, _rsPost = 0xFF9AA2AA;

void _signRoad(ShapeKit k) {
  const y = 2.15, z0 = 0.04, t = 0.024;
  _lathe(
    k,
    const [(0, 0), (0, 0.05), (0.06, 0.035), (2.5, 0.032), (2.52, 0)],
    _rsPost,
    'silver_chrome',
    a0: math.pi / 8,
  );
  _box(
    k,
    0.06,
    0.3,
    z0 - 0.03,
    _rsPost,
    0,
    y,
    z0 / 2 + 0.015,
    tile: 'gunmetal',
  );
  final at = Matrix4.translation(Vector3(0, y, z0));
  final face = Matrix4.translation(Vector3(0, y, z0 + t + 0.002));
  final face2 = Matrix4.translation(Vector3(0, y, z0 + t + 0.004));
  List<AgP> gon(int n, double r, double a0) => [
    for (var i = 0; i < n; i++)
      (
        r * math.cos(a0 + i * 2 * math.pi / n),
        r * math.sin(a0 + i * 2 * math.pi / n),
      ),
  ];
  // Look 0: eight-sided, white rim, red middle, a white bar.
  _flat(k, gon(8, 0.38, math.pi / 8), t, at, _rsWhite, back: true, looks: {0});
  _mark(k, gon(8, 0.34, math.pi / 8), face, _rsRed, looks: {0});
  _mark(k, _rect(0, 0, 0.42, 0.1), face2, _rsWhite, looks: {0});
  // Look 1: a diamond, black rim, yellow, a black bend arrow.
  _flat(k, gon(4, 0.42, 0), t, at, _rsBlack, back: true, looks: {1});
  _mark(k, gon(4, 0.38, 0), face, _rsYellow, looks: {1});
  final bend = <AgP>[
    (-0.06, -0.24),
    (0.03, -0.24),
    (0.03, -0.04),
    (0.1, 0.06),
    (0.1, 0.1),
    (0.16, 0.1),
    (0.07, 0.24),
    (-0.02, 0.1),
    (0.04, 0.1),
    (0.04, 0.08),
    (-0.06, -0.03),
  ];
  _mark(k, bend, face2, _rsBlack, looks: {1});
  // Look 2: a green direction board, a white rim, two white arrows.
  _flat(k, _rect(0, 0, 0.9, 0.52), t, at, _rsWhite, back: true, looks: {2});
  _mark(k, _rect(0, 0, 0.84, 0.46), face, _rsGreen, looks: {2});
  for (final (ay, dir) in const [(0.1, 1.0), (-0.1, -1.0)]) {
    _mark(k, _rect(dir * 0.02, ay, 0.4, 0.05), face2, _rsWhite, looks: {2});
    _mark(
      k,
      [(dir * 0.22, ay - 0.08), (dir * 0.34, ay), (dir * 0.22, ay + 0.08)],
      face2,
      _rsWhite,
      looks: {2},
    );
  }
}

// ------------------------------------------------------------- registry

RoomObjectType _utilityPoleType() => RoomObjectType(
  'sfUtilityPole',
  'Utility pole',
  'Street',
  1,
  1,
  8.66,
  _utilityPole,
  crown: const RoomCrown(-1.1, -0.75, 1.1, 0.3, 5.9),
);
RoomObjectType _postBoxType() => RoomObjectType(
  'sfPostBox',
  'Post box',
  'Street',
  1,
  1,
  1.42,
  _postBox,
  tags: const RoomTags(swap: 'Box on a post'),
);
RoomObjectType _barricadeType() => RoomObjectType(
  'sfBarricade',
  'Barricade',
  'Street',
  4,
  2,
  1.24,
  _barricade,
  // (Knocked flying by a car: a police line, roadworks.)
  tags: const RoomTags(breaks: BreakTag('knocks', speed: 1)),
);
RoomObjectType _signRoadType() => RoomObjectType(
  'sfSignRoad',
  'Road sign (stop, warning, direction)',
  'Street',
  2,
  1,
  2.52,
  _signRoad,
  tags: const RoomTags(swap: 'Diamond warning', looks: ['Direction board']),
);

const _utilityCols = <String, _Cols>{
  'sfUtilityPole': _Cols(body: _upWood, trim: _upArm, metal: _upCan),
  'sfPostBox': _Cols(body: _pbBody, trim: _pbPlate, metal: _pbDark),
  'sfBarricade': _Cols(body: _brStripe, trim: _brWhite, metal: _brLeg),
  'sfSignRoad': _Cols(body: _rsRed, trim: _rsWhite, metal: _rsPost),
};

final _utilityWays = <String, List<RoomColourway>>{
  'sfUtilityPole': [
    _way(
      'grey',
      'Weathered grey',
      body: 0xFF8A8478,
      trim: 0xFF7A7468,
      metal: 0xFF9AA0A6,
    ),
    _way(
      'tar',
      'Dark tar',
      body: 0xFF3A2E26,
      trim: 0xFF2E2620,
      metal: 0xFF6A7076,
    ),
    _way(
      'blue',
      'Painted blue',
      body: 0xFF3A6A9A,
      trim: 0xFF2E4A6A,
      metal: 0xFFB4BAC2,
    ),
    _way(
      'bleached',
      'Sun-bleached',
      body: 0xFFA89C8C,
      trim: 0xFF9A8E80,
      metal: 0xFFA8ACB0,
      muted: true,
    ),
  ],
  'sfPostBox': [
    _way('blue', 'Blue', body: 0xFF2A5AB0, trim: 0xFFF4F2EA, metal: 0xFF1C1C20),
    _way(
      'green',
      'Bottle green',
      body: 0xFF1E6A44,
      trim: 0xFFF2E2B8,
      metal: 0xFF1C1C20,
    ),
    _way(
      'yellow',
      'Yellow, black',
      body: 0xFFF2C434,
      trim: 0xFF24222C,
      metal: 0xFF24222C,
    ),
    _way(
      'faded',
      'Faded red',
      body: 0xFFA8665E,
      trim: 0xFFDCD6C8,
      metal: 0xFF3A3632,
      muted: true,
    ),
  ],
  'sfBarricade': [
    _way(
      'red',
      'Red and white',
      body: 0xFFD0302A,
      trim: 0xFFF4F2EA,
      metal: 0xFF5A5E66,
    ),
    _way(
      'yellow',
      'Yellow and black',
      body: 0xFF24222C,
      trim: 0xFFF2C434,
      metal: 0xFF3A3C42,
    ),
    _way(
      'police',
      'Blue and white',
      body: 0xFF1E3E8C,
      trim: 0xFFF4F2EA,
      metal: 0xFF3A3C42,
    ),
    _way(
      'worn',
      'Worn orange',
      body: 0xFFB8805A,
      trim: 0xFFD8D2C4,
      metal: 0xFF6A6660,
      muted: true,
    ),
  ],
  'sfSignRoad': [
    _way(
      'blue',
      'Blue, white',
      body: 0xFF2A5AB0,
      trim: 0xFFF4F2EA,
      metal: 0xFF9AA2AA,
    ),
    _way(
      'purple',
      'Purple, cream',
      body: 0xFF6A2E9A,
      trim: 0xFFF2E2B8,
      metal: 0xFF5A5E66,
    ),
    _way(
      'teal',
      'Teal, black post',
      body: 0xFF1E9A9A,
      trim: 0xFFFFF4DC,
      metal: 0xFF24222C,
    ),
    _way(
      'faded',
      'Faded',
      body: 0xFFA87872,
      trim: 0xFFDCDAD0,
      metal: 0xFF8A8E90,
      muted: true,
    ),
  ],
};

/// [o] cut to where [f] is 0 or more (a polygon, in order round it).
List<AgP> _clipPoly(List<AgP> o, double Function(double x, double y) f) {
  final out = <AgP>[];
  for (var i = 0; i < o.length; i++) {
    final a = o[i], b = o[(i + 1) % o.length];
    final fa = f(a.$1, a.$2), fb = f(b.$1, b.$2);
    if (fa >= 0) out.add(a);
    if ((fa >= 0) != (fb >= 0)) {
      final t = fa / (fa - fb);
      out.add((a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t));
    }
  }
  return out;
}
