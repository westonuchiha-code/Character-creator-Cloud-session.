// A snowboard's model: the deck (or the twin-ski's two skis and their
// cross plates) bent along its profile, a binding at each foot, and the
// fins of the first boards.
part of 'build.dart';

/// How big a length's bindings are (a kid's board has small ones).
double _bindingScale(String length) => switch (length) {
  'kid' => 0.72,
  'short' => 0.88,
  'long' => 1.04,
  _ => 1.0,
};

/// How thick the bindings' plates are, and a twin-ski's cross plates.
double _plateHeight(BoardSpec b) => b.bindings == 'plate' ? 0.006 : 0.014;
const _crossHeight = 0.006;

RideModel _buildSnowboard(
  BoardSpec b,
  ItemDesign d,
  FacetLook look,
  Map<String, RidePicture> pictures,
  RideFoot? rider,
) {
  final page = paintBoard(b, look.textureScale, pictures);
  premultiply(page);
  final shape = b.shape;
  final l = shape.length;
  final twin = shape.gap > 0;
  final (back, front) = shape.trucks;
  final stance = snowStanceOf(b.lengthId);
  // The soles' height: both plates level, on the higher of the two
  // spots (a bent board's feet are not quite level).
  final footY =
      b.thickness +
      math.max(shape.lift(back), shape.lift(front)) +
      (twin ? _crossHeight : 0) +
      _plateHeight(b);
  Vector3 foot(double s) => Vector3(b.xAt(s), footY, 0);
  final (yawF, yawB) = bindingYaw;
  final k = _bindingScale(b.lengthId);
  final page_ = BoardTex.page.toDouble();
  final bind = Facets(page_), plates = Facets(page_), fins = Facets(page_);
  double deckTop(double x) =>
      b.thickness + shape.lift(x / l + 0.5) + (twin ? _crossHeight : 0);
  for (final (s, yaw) in [(back, yawB), (front, yawF)]) {
    _binding(bind, b, foot(s), yaw, k, deckTop, rider);
  }
  if (twin) _crossPlates(b, plates);
  if (b.extras.contains('fins')) _fins(b, fins);
  final fF = foot(front);
  final bindingShot = RideShot(
    Vector3(fF.x, footY + 0.05, 0),
    0.55 * k,
    -0.45,
    0.6,
  );
  return RideModel(
    design: d,
    look: look,
    pieces: [
      // (Nothing hangs under a snowboard but its fins, so it all sorts
      // by its true depth: the bindings on top never show through its
      // base from below, nor the base through its fins.)
      for (final p in twin ? _skiDeck(b) : _deck(b)) RidePiece(p.name, p.mesh),
      if (plates.triangleCount > 0)
        RidePiece('crossPlates', plates.build(), depthBias: 0.004),
      if (fins.triangleCount > 0) RidePiece('fins', fins.build(), depthBias: 0),
      RidePiece('bindings', bind.build(), depthBias: 0.006),
    ],
    page: page,
    pageSize: BoardTex.page * look.textureScale,
    wheelRadius: 0,
    attach: RideAttach(
      frontFoot: foot(front),
      backFoot: foot(back),
      tailFoot: foot(back),
      stance: stance.id,
      pivotBack: stance.pivotBack,
      snow: SnowAttach(
        bindings: b.bindings,
        frontYaw: yawF,
        backYaw: yawB,
        length: l,
        width: shape.width,
        profile: b.profile,
        stanceWidth: (front - back) * l,
        setback: (0.5 - (back + front) / 2) * l,
        fitTo: rider,
      ),
    ),
    shots: {
      'full': RideShot(Vector3(0, 0.05, 0), l * 0.95, -0.5, 0.7),
      'deck top': RideShot(Vector3(0, footY, 0), l * 1.1, -1.5, -math.pi / 2),
      'underside': RideShot(Vector3(0, 0, 0), l * 1.1, 1.5, math.pi / 2),
      'side': RideShot(Vector3(0, 0.04, 0), l * 1.1, -0.04, 0),
      'bindings': bindingShot,
      'trucks': bindingShot,
      'wheels': bindingShot,
    },
  );
}

/// The twin-ski's deck: two skis, each built rail to rail like a deck,
/// the gap between them open.
List<RidePiece> _skiDeck(BoardSpec b) {
  final shape = b.shape;
  final th = b.thickness;
  final page = BoardTex.page.toDouble();
  final top = Facets(page), bottom = Facets(page), edge = Facets(page);
  final c = (1 + shape.gap) / 2, share = (1 - shape.gap) / 2;
  // Each station: outer left, inner left, inner right, outer right.
  final pts = [
    for (final (s, hw) in shape.stations)
      [
        for (final a in [-(c + hw * share), -(c - hw * share)]) a,
        for (final a in [c - hw * share, c + hw * share]) a,
      ].map((a) {
        final z = a * shape.width / 2;
        return (Vector3(b.xAt(s), th + shape.lift(s), z), 0.5 + a / 2, s);
      }).toList(),
  ];
  final down = Vector3(0, -th, 0);
  final below = Vector3(0, -9, 0), above = Vector3(0, 9, 0);
  for (var i = 0; i + 1 < pts.length; i++) {
    for (final (p, q) in [(0, 1), (2, 3)]) {
      final quad = [pts[i][p], pts[i][q], pts[i + 1][q], pts[i + 1][p]];
      top.face(
        [for (final v in quad) v.$1],
        [for (final v in quad) BoardTex.top.at(v.$2, 1 - v.$3)],
        inside: below,
      );
      bottom.face(
        [for (final v in quad) v.$1 + down],
        [for (final v in quad) BoardTex.bottom.at(1 - v.$2, 1 - v.$3)],
        inside: above,
      );
    }
    for (var r = 0; r < 4; r++) {
      final a = pts[i][r].$1, e = pts[i + 1][r].$1;
      // (Inside: the middle of its own ski.)
      final mid = r < 2
          ? (pts[i][0].$1 + pts[i][1].$1) / 2
          : (pts[i][2].$1 + pts[i][3].$1) / 2;
      edge.quad([a, e, e + down, a + down], BoardTex.edge, inside: mid);
    }
  }
  // Each ski's two ends.
  for (final (i, j) in [(0, 1), (pts.length - 1, pts.length - 2)]) {
    for (final (p, q) in [(0, 1), (2, 3)]) {
      final a = pts[i][p].$1, e = pts[i][q].$1;
      edge.quad(
        [a, e, e + down, a + down],
        BoardTex.edge,
        inside: (pts[j][p].$1 + pts[j][q].$1) / 2,
      );
    }
  }
  return [
    RidePiece('deckBottom', bottom.build(), depthBias: _underside),
    RidePiece('deckEdge', edge.build(), depthBias: _edgeBias),
    RidePiece('deckTop', top.build()),
  ];
}

/// The cross plates that hold the twin-ski's skis together: one under
/// each binding and one ahead of and behind the feet.
void _crossPlates(BoardSpec b, Facets f) {
  final shape = b.shape, l = shape.length;
  final (back, front) = shape.trucks;
  for (final (s, long) in [
    (back - 0.2 / l, 0.05),
    (back, 0.3),
    (front, 0.3),
    (front + 0.22 / l, 0.05),
  ]) {
    final half = long / 2 / l;
    final s0 = s - half, s1 = s + half;
    // (A little past the skis' outer edges: never flush with them.)
    final z =
        math.min(shape.halfWidthAt(s0), shape.halfWidthAt(s1)) *
            shape.width /
            2 +
        0.003;
    Vector3 at(double ss, double side, double up) =>
        Vector3(b.xAt(ss), b.thickness + shape.lift(ss) + up, side * z);
    final inside = at(s, 0, _crossHeight / 2);
    final a = at(s0, -1, _crossHeight), c = at(s1, -1, _crossHeight);
    final e = at(s1, 1, _crossHeight), g = at(s0, 1, _crossHeight);
    f.shiny([a, c, e, g], BoardTex.crossPlate, inside: inside);
    for (final (p, q) in [(a, c), (c, e), (e, g), (g, a)]) {
      f.shiny(
        [
          p,
          q,
          q - Vector3(0, _crossHeight, 0),
          p - Vector3(0, _crossHeight, 0),
        ],
        BoardTex.crossPlate,
        inside: inside,
      );
    }
  }
}

/// Two fins under the tail.
void _fins(BoardSpec b, Facets f) {
  final shape = b.shape, l = shape.length;
  final s0 = math.max(0.05, shape.tailNotch + 0.02), s1 = s0 + 0.09;
  // The root follows the base (at the deck's stations), a hair below it:
  // never into the bent tail.
  final along = [
    s0,
    for (final (s, _) in shape.stations)
      if (s > s0 + 0.005 && s < s1 - 0.005) s,
    s1,
  ];
  for (final side in [-1.0, 1.0]) {
    final z = side * shape.halfWidthAt((s0 + s1) / 2) * shape.width / 2 * 0.42;
    Vector3 root(double s, double dz) =>
        Vector3(b.xAt(s), shape.lift(s) - 0.0005, z + dz);
    final tipAt = Vector3(b.xAt(s0) + 0.012 * l / 1.5, -0.035, z);
    for (final dz in [-0.002, 0.002]) {
      final tip = tipAt + Vector3(0, 0, dz);
      for (var i = 0; i + 1 < along.length; i++) {
        final r0 = root(along[i], dz), r1 = root(along[i + 1], dz);
        f.shiny(
          [r0, r1, tip],
          BoardTex.fin,
          inside: Vector3(r0.x, r0.y - 0.01, z - dz * 4),
        );
      }
    }
    // Its edges.
    final r0 = root(s0, 0), r1 = root(s1, 0);
    for (final (p, q) in [(r1, tipAt), (tipAt, r0)]) {
      f.shiny(
        [
          p + Vector3(0, 0, -0.002),
          q + Vector3(0, 0, -0.002),
          q + Vector3(0, 0, 0.002),
          p + Vector3(0, 0, 0.002),
        ],
        BoardTex.fin,
        inside: (r0 + r1 + tipAt) / 3 + Vector3(0, 0.01, 0),
      );
    }
  }
}

/// One binding with its foot's sole middle at [p] (on its plate's top),
/// the foot turned [yaw] degrees towards the nose (the rider faces +Z),
/// sized [k]; [deckTop]: the deck's top at an x. With a [rider], it is
/// fitted to the rider's shoe instead: its highback just behind the heel,
/// its heel cup and straps just outside the shoe's sides and its straps
/// just over its top, so the foot is strapped in, never inside it.
void _binding(
  Facets f,
  BoardSpec b,
  Vector3 p,
  double yaw,
  double k,
  double Function(double x) deckTop, [
  RideFoot? rider,
]) {
  final t = yaw * math.pi / 180;
  // Along the foot (heel to toe) and across it.
  final fw = Vector3(math.sin(t), 0, math.cos(t)),
      side = Vector3(math.cos(t), 0, -math.sin(t));
  final style = b.bindings;
  // Its sizes along the foot, across it and up, and of its parts'
  // thickness: all [k] for a board on its own. (The shapes below are for
  // a shoe reaching 0.16 m behind the sole's middle, 0.05 m to each side.)
  final ka = rider == null ? k : (rider.heelBack + 0.0125) / 0.172;
  final kc = rider == null ? k : (rider.halfWidth + 0.006) / 0.056;
  final kt = rider == null ? k : ka;
  // A strap's height scale: [high] (its top) 1.2 cm over the shoe's
  // top under it.
  double fitHigh(double a, double wide, double high) => rider == null
      ? k
      : math.max(
          0.6,
          (rider.topOver((a - wide / 2) * ka, (a + wide / 2) * ka) + 0.012) /
              high,
        );
  final ky = rider == null ? k : ka;
  // Where a strap [wide] goes along the foot: [a] on a board on its own;
  // fitted, the instep strap just in front of the shoe's opening (where
  // the leg goes in), a toe strap [toe] of the way to the shoe's toe.
  double instep(double a, double wide) =>
      rider == null ? a : (rider.openFront + wide * ka / 2 + 0.006) / ka;
  double toeward(double a, double toe) =>
      rider == null ? a : rider.toeFront * toe / ka;
  Vector3 atY(double a, double c, double y, double sy) =>
      p + fw * (a * ka) + side * (c * kc) + Vector3(0, y * sy, 0);
  Vector3 at(double a, double c, double y) => atY(a, c, y, ky);
  final plateH = _plateHeight(b);
  // The plate: its top at the sole, its sides down to the deck.
  {
    const a0 = -0.17, a1 = 0.11, c0 = 0.06;
    final corners = [
      at(a0, -c0, 0),
      at(a1, -c0, 0),
      at(a1, c0, 0),
      at(a0, c0, 0),
    ];
    // (Its sides stop just above the deck, level, at the deck's highest
    // under it: never into a bent deck.)
    final xs = [for (final v in corners) v.x];
    final x0 = xs.reduce(math.min), x1 = xs.reduce(math.max);
    var floor = -double.infinity;
    for (var i = 0; i <= 8; i++) {
      floor = math.max(floor, deckTop(x0 + (x1 - x0) * i / 8));
    }
    final low = [for (final v in corners) Vector3(v.x, floor + 0.0005, v.z)];
    final mid = p - Vector3(0, plateH / 2, 0);
    f.shiny(corners, BoardTex.bindBase, inside: mid);
    for (var i = 0; i < 4; i++) {
      final n = (i + 1) % 4;
      f.shiny(
        [corners[i], corners[n], low[n], low[i]],
        BoardTex.bindBase,
        inside: mid,
      );
    }
  }
  // A thin panel: both faces and its rim, but for the rims in [joined]
  // (shared with the next panel of a strap, so never seen).
  void slab(
    List<Vector3> face,
    Vector3 thick,
    TexRect r, {
    Set<int> joined = const {},
    List<Vector3>? backFace,
  }) {
    final back = backFace ?? [for (final v in face) v + thick];
    final mid = (face[0] + face[2] + back[0] + back[2]) / 4;
    f.shiny(face, r, inside: mid);
    f.shiny(back.reversed.toList(), r, inside: mid);
    for (var i = 0; i < face.length; i++) {
      if (joined.contains(i)) continue;
      final n = (i + 1) % face.length;
      f.shiny([face[i], face[n], back[n], back[i]], r, inside: mid);
    }
  }

  /// A strap over the foot at [a] (along it), [wide] across the foot's
  /// length, through the points (across, height) of [arch].
  /// [sy]: its height scale (the binding's own unless given).
  void strap(double a, double wide, List<(double, double)> arch, [double? sy]) {
    final ys = sy ?? ky;
    // (Its squares are worked out in its true sizes when fitted.)
    final sc = rider == null ? 1.0 : kc, sh = rider == null ? 1.0 : ys;
    // Its thickness is on the inside of the arch, square to it: at each
    // point, between the squares of the pieces either side (so the
    // pieces meet edge to edge).
    (double, double) square(int i) {
      final (c0, y0) = (arch[i].$1 * sc, arch[i].$2 * sh);
      final (c1, y1) = (arch[i + 1].$1 * sc, arch[i + 1].$2 * sh);
      var nc = -(y1 - y0), ny = c1 - c0;
      if (nc * -(c0 + c1) + ny * -(y0 + y1) < 0) (nc, ny) = (-nc, -ny);
      final len = math.sqrt(nc * nc + ny * ny);
      return (nc / len, ny / len);
    }

    final inward = [
      for (var i = 0; i < arch.length; i++)
        () {
          final (ac, ay) = square(math.max(0, i - 1));
          final (bc, by) = square(math.min(arch.length - 2, i));
          final c = ac + bc, y = ay + by;
          final len = math.sqrt(c * c + y * y);
          return (side * (c / len) + Vector3(0, y / len, 0)) * (0.005 * kt);
        }(),
    ];
    for (var i = 0; i + 1 < arch.length; i++) {
      final (c0, y0) = arch[i];
      final (c1, y1) = arch[i + 1];
      final q = [
        atY(a - wide / 2, c0, y0, ys),
        atY(a + wide / 2, c0, y0, ys),
        atY(a + wide / 2, c1, y1, ys),
        atY(a - wide / 2, c1, y1, ys),
      ];
      slab(
        q,
        Vector3.zero(),
        BoardTex.strap,
        joined: {if (i > 0) 0, if (i + 2 < arch.length) 2},
        backFace: [
          q[0] + inward[i],
          q[1] + inward[i],
          q[2] + inward[i + 1],
          q[3] + inward[i + 1],
        ],
      );
    }
  }

  // (Fitted, its top is level most of the way across: over a wide toe.)
  List<(double, double)> arch(double c, double low, double high) => [
    (-c, low),
    rider == null ? (-c * 0.72, high * 0.82) : (-c * 0.8, high),
    (0, high),
    rider == null ? (c * 0.72, high * 0.82) : (c * 0.8, high),
    (c, low),
  ];

  if (style == 'plate') {
    // Rubber: a toe strap and a band round the heel.
    final aT = toeward(0.07, 0.51);
    strap(aT, 0.06, arch(0.062, 0.006, 0.078), fitHigh(aT, 0.06, 0.078));
    final ring = [
      for (var i = 0; i <= 5; i++)
        () {
          final w = math.pi / 2 + math.pi * i / 5;
          return (-0.1 + math.cos(w) * 0.075, math.sin(w) * 0.062);
        }(),
    ];
    // (Its thickness towards the ring's middle at each point, so its
    // pieces meet edge to edge.)
    final centre = at(-0.1, 0, 0.03);
    Vector3 inward(double a, double c) =>
        (centre - at(a, c, 0.03)).normalized() * (0.004 * kt);
    for (var i = 0; i + 1 < ring.length; i++) {
      final (a0, c0) = ring[i];
      final (a1, c1) = ring[i + 1];
      final q = [
        at(a0, c0, 0.012),
        at(a1, c1, 0.012),
        at(a1, c1, 0.05),
        at(a0, c0, 0.05),
      ];
      final i0 = inward(a0, c0), i1 = inward(a1, c1);
      slab(
        q,
        Vector3.zero(),
        BoardTex.strap,
        joined: {if (i > 0) 3, if (i + 2 < ring.length) 1},
        backFace: [q[0] + i0, q[1] + i1, q[2] + i1, q[3] + i0],
      );
    }
    return;
  }
  final shell = style == 'shell';
  final wallBack = shell ? 0.095 : 0.06, wallFront = shell ? 0.055 : 0.03;
  // The heel cup's sides.
  final aS = shell ? instep(-0.02, 0.075) : instep(-0.055, 0.045);
  final wideS = shell ? 0.075 : 0.045;
  // (Fitted, they reach on to the instep strap.)
  final a1 = rider == null ? 0.0 : math.max(0.0, aS + wideS / 2);
  for (final c in [-0.062, 0.062]) {
    slab(
      [
        at(-0.165, c, 0),
        at(a1, c, 0),
        at(a1, c, wallFront),
        at(-0.165, c, wallBack),
      ],
      side * (-c.sign * 0.006 * kt),
      BoardTex.bindBase,
    );
  }
  // The highback, leaning back, its wings turned in.
  final high = shell ? 0.21 : 0.17;
  // (Its wings stay between the heel cup's sides, clear of them.)
  final cols = [-0.056, -0.03, 0.03, 0.056];
  for (var i = 0; i + 1 < cols.length; i++) {
    double back(double c) => -0.172 + (c.abs() > 0.05 ? 0.022 : 0);
    final c0 = cols[i], c1 = cols[i + 1];
    final face = [
      at(back(c0), c0, 0),
      at(back(c1), c1, 0),
      at(back(c1) - 0.045, c1, high),
      at(back(c0) - 0.045, c0, high),
    ];
    final u0 = i / 3, u1 = (i + 1) / 3;
    final thick = fw * (-0.008 * kt);
    final mid = (face[0] + face[2]) / 2 + thick * 0.5;
    f.face(face, [
      BoardTex.highback.at(u0, 1),
      BoardTex.highback.at(u1, 1),
      BoardTex.highback.at(u1, 0),
      BoardTex.highback.at(u0, 0),
    ], inside: mid);
    final rear = [for (final v in face) v + thick];
    f.shiny(rear.reversed.toList(), BoardTex.bindBase, inside: mid);
    for (final (a, e) in [(3, 2), if (i == 0) (0, 3), if (i == 2) (2, 1)]) {
      f.shiny(
        [face[a], face[e], rear[e], rear[a]],
        BoardTex.bindBase,
        inside: mid,
      );
    }
  }
  // The heel cup's sides' height at a (along the foot).
  double wallAt(double a) =>
      wallFront + (wallBack - wallFront) * (-a / 0.165).clamp(0.0, 1.0);
  // A strap fixed on the outside of the heel cup's sides: straight up
  // beside them, then over the foot (never through the sides).
  List<(double, double)> overCup(
    double a,
    double wide,
    double high,
    double ys,
  ) {
    const c = 0.075;
    final top = rider == null
        ? math.max(wallAt(a - wide / 2), wallAt(a + wide / 2)) + 0.012
        : (math.max(wallAt(a - wide / 2), wallAt(a + wide / 2)) + 0.012) *
              ky /
              ys;
    return [
      (-c, 0.012),
      (-c, top),
      (-c * 0.7, high * 0.85),
      (0, high),
      (c * 0.7, high * 0.85),
      (c, top),
      (c, 0.012),
    ];
  }

  if (shell) {
    // One wide strap over the instep, a buckle on its side.
    final ys = fitHigh(aS, 0.075, 0.125);
    strap(aS, 0.075, overCup(aS, 0.075, 0.125, ys), ys);
    // (Fitted, on the side away from the other binding: big shoes on a
    // short board stand close.)
    final bk = at(aS, rider == null || p.x >= 0 ? 0.09 : -0.09, 0.045);
    f.box(
      bk - Vector3(0.006, 0.012, 0.012) * kt,
      bk + Vector3(0.006, 0.012, 0.012) * kt,
      BoardTex.steel,
    );
  } else {
    final ys = fitHigh(aS, 0.045, 0.112);
    strap(aS, 0.045, overCup(aS, 0.045, 0.112, ys), ys);
    final aT = toeward(0.085, 0.62);
    strap(aT, 0.04, arch(0.06, 0.018, 0.076), fitHigh(aT, 0.04, 0.076));
  }
}
