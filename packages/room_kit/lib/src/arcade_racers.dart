part of 'arcade_objects.dart';

// Racing machines built from our own cars (master list 14a g and h, after
// the owner's racing cabinet pictures): the Car Creator's bodies, baked
// by apps/character_creator/tool/arcade_car_bake_test.dart
// (arcade_cars.dart), joined to a screen cabinet or scaled down on a
// coin-op base.
//   acCarBack<Car><Set>      the back half of a car (the roadster, the
//                            hot hatch and the coupe opened), its own
//                            seats facing a twin-screen cabinet: two
//                            wheels a game turns (`wheel`, `wheel2`)
//   acKiddie<Car>            a car at kids' size (the roadster, the 4x4
//                            opened, the kei truck) on a post over a
//                            coin base: the car rocks (`ride`)
// The car's paint is the Car Creator's own colourway, so each colour is
// a type of its own (like the driver's), with no artwork on the car.

// ----------------------------------------------------------- helpers

/// A lit screen ([w]×[h]) like [_screen], with its attract picture: the
/// slot `<slot>_screen_<s>` while playing, `<slot>_attract_<s>` as the
/// object's swapped look (state `alt`), `<slot>_broken_<s>` the cracked
/// glass while `broken`.
void _screenA(
  ShapeKit k,
  Matrix4 f,
  String slot,
  String s,
  double w,
  double h, {
  double y = 0,
  required double bx,
  required double y0,
  required double y1,
  double depth = 0.03,
  String group = 'glow',
  bool lit = false,
  String bezel = 'body',
}) {
  k.parts.add(
    ShapePart(
      group,
      boxMesh(w, h, 0.006, split: 1),
      _white,
      f * Matrix4.translation(Vector3(0, y, 0.005)),
      half: Vector3(w / 2, h / 2, 0.003),
      tex: '${slot}_screen_$s',
      altTex: '${slot}_attract_$s',
      map: TexMap(w, h, u0: -w / 2, v0: h / 2),
      lit: lit,
    ),
  );
  _brokenGlass(k, f, '${slot}_broken_$s', w, h, y: y, group: bezel);
  final ox = w / 2 + 0.005, oy0 = y - h / 2 - 0.005, oy1 = y + h / 2 + 0.005;
  final z = 0.002 + depth / 2;
  paBox(
    k,
    f,
    bx * 2,
    y1 - oy1,
    depth,
    _ink,
    0,
    (y1 + oy1) / 2,
    z,
    group: bezel,
  );
  paBox(
    k,
    f,
    bx * 2,
    oy0 - y0,
    depth,
    _ink,
    0,
    (oy0 + y0) / 2,
    z,
    group: bezel,
  );
  for (final sx in [-1.0, 1.0]) {
    paBox(
      k,
      f,
      bx - ox,
      oy1 - oy0,
      depth,
      _ink,
      sx * (bx + ox) / 2,
      (oy0 + oy1) / 2,
      z,
      group: bezel,
    );
  }
}

/// The steering column's axis on the new machines (toward the driver,
/// up): the sit-down driver's.
final _col = Vector3(0, 0.394, -0.919)..normalize();

/// A steering wheel a game turns (part [name]: 2.36 rad either way about
/// [column] through [hub]), [r] across its rim, on a column 11 cm long
/// behind it.
void _steer(
  ShapeKit k,
  String name,
  Vector3 hub,
  Vector3 column, {
  double r = 0.15,
  int rim = _rubber,
  int boss = _red,
  String? parent,
  String columnGroup = 'body',
}) {
  final w = paAlong(hub, column);
  paDrum(k, w, 0.022, -0.13, -0.02, _steel, top: false, group: columnGroup);
  k.movable(
    name,
    Movable(hub.clone(), axis: column.clone(), angle: 2.36, parent: parent),
  );
  const phase = math.pi / 12;
  final ri = r - 0.025;
  for (final rings in [
    [KgRing(-0.012, r, r), KgRing(0.012, r, r)],
    [KgRing(0.012, r, r), KgRing(0.012, ri, ri)],
    [KgRing(-0.012, ri, ri), KgRing(-0.012, r, r)],
  ]) {
    paMesh(k, kgLoft(rings, 12, phase: phase), rim, w, group: name);
  }
  paMesh(
    k,
    kgLoft(
      [KgRing(-0.012, ri, ri), KgRing(0.012, ri, ri)],
      12,
      phase: phase,
      inward: true,
    ),
    rim,
    w,
    group: name,
  );
  final r0 = 0.0372, r1 = ri * math.cos(phase) - 0.002;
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
      group: name,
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
    group: name,
  );
  paDrum(k, w, 0.02, 0.015, 0.021, boss, group: name);
}

/// Two pedals on the face of a side profile from [a] to [b] (z, y), at
/// ±[gap] round [x], facing the driver ([toward]: -1 behind, on -z; 1
/// in front).
void _pedals(
  ShapeKit k,
  Pt a,
  Pt b,
  double x, {
  double gap = 0.09,
  double toward = -1,
}) {
  for (final s in [-1.0, 1.0]) {
    final pf = paOnFace(a, b, x: x + s * gap, hint: (toward, 1));
    paBox(k, pf, 0.085, 0.15, 0.012, _chrome, 0, 0, 0.008);
    for (final y in [-0.04, 0.0, 0.04]) {
      paBox(k, pf, 0.07, 0.008, 0.003, _steel, 0, y, 0.0175);
    }
  }
}

// ---------------------------------------------------------- car back

/// The car-back racers: (id, name, the baked body, its colourway, the
/// cabinet's shell, its trim).
const carBackColourways = <(String, String, String, int, int, int)>[
  ('tangerine', 'roadster, Tangerine', 'roadster', 0, 0xFF1E8C8A, 0xFFF4F1E6),
  ('lilac', 'roadster, Lilac', 'roadster', 1, 0xFFB4E04C, 0xFF2A2436),
  ('coral', 'roadster, Coral', 'roadster', 2, 0xFFF2C21A, 0xFF2A2436),
  ('hatchGrape', 'hot hatch, Grape', 'hotHatch', 0, 0xFFFF7A2A, 0xFFF4F1E6),
  ('hatchNight', 'hot hatch, Night', 'hotHatch', 1, 0xFFE83A9A, 0xFF1E1A2A),
  ('coupeLemon', 'coupe, Lemon', 'retroCoupe', 0, 0xFF2E4EB8, 0xFFF4F1E6),
  ('coupeMint', 'coupe, Mint', 'retroCoupe', 1, 0xFF6A3EA8, 0xFFF2C21A),
];

/// A body as a car-back: where it is cut ([cut], the car's x: just ahead
/// of its front seats), its belt line ([belt]: a closed car is opened
/// there, its top left off and a rail laid round the opening; null: an
/// open car), the rail's place ([rail]: the car's z from and to; [back]:
/// the x the opening ends at), where its hoops stand ([hoops]: x; null:
/// none) and a front seat's hips ([hip]: x, y).
class _CarBackOf {
  const _CarBackOf(
    this.cut, {
    this.belt,
    this.rail = (0, 0),
    this.back = 0,
    this.hoops,
    required this.hip,
  });
  final double cut, back;
  final double? belt, hoops;
  final (double, double) rail, hip;

  /// Where the car's own origin stands (z): its cut on the cabinet.
  double get z => 0.54 - cut;
}

const _cbCars = <String, _CarBackOf>{
  'roadster': _CarBackOf(_cbCut, hoops: -0.72, hip: (0.06, 0.30)),
  'hotHatch': _CarBackOf(
    0.36,
    belt: 0.87,
    rail: (0.58, 0.75),
    back: -1.60,
    hip: (0.11, 0.43),
  ),
  'retroCoupe': _CarBackOf(
    0.41,
    belt: 0.80,
    rail: (0.50, 0.75),
    back: -1.21,
    hip: (0.16, 0.43),
  ),
};

/// What an opened car leaves off: its top and what the machine has its
/// own of.
const _openDrop = {
  'roof',
  'headliner',
  'body',
  'steering',
  'lever',
  'dash',
  'dials',
  'pedals',
  'mats',
  'cowl',
  'exhaust',
};

/// Sets [car] on [k] with its glass and mirrors off and the pieces in
/// [drop] left out, cut ahead at [cut] (the car's x; null: whole) and,
/// a closed car, opened at [belt] (its shell cut level there; what is
/// in the cabin stays whole). [seats] false: without its seats.
void _openCar(
  ShapeKit k,
  ArcadeCar car,
  int way, {
  double? cut,
  double? belt,
  Set<String> drop = _openDrop,
  bool seats = true,
  double scale = 1,
  required Vector3 at,
  String group = 'body',
}) {
  bool kept(ArcadeCarPiece p) =>
      !drop.contains(p.name) &&
      !p.name.startsWith('glass') &&
      !p.name.startsWith('mirror') &&
      (seats || !p.name.startsWith('seat'));
  final ahead = [if (cut != null) (0, cut, -1)];
  addArcadeCar(
    k,
    car,
    way,
    keep: (p) => kept(p) && (p.cabin || p.wheel),
    cuts: ahead,
    scale: scale,
    at: at,
    group: group,
  );
  addArcadeCar(
    k,
    car,
    way,
    keep: (p) => kept(p) && !p.cabin && !p.wheel,
    cuts: [...ahead, if (belt != null) (1, belt, -1)],
    scale: scale,
    at: at,
    group: group,
  );
}

/// The padded rail round an opened car's top (colour [c]): along each
/// side from [back] to [front] (the car's x) between the car's z
/// [rail].$1 and [rail].$2, across the back, and across the front when
/// [across]; 2 mm over the cut at [belt].
void _openRails(
  ShapeKit k,
  int c, {
  required double belt,
  required (double, double) rail,
  required double back,
  required double front,
  bool across = false,
  double scale = 1,
  required Vector3 at,
  String group = 'body',
}) {
  final y = at.y + (belt + 0.019) * scale;
  final (z0, z1) = rail;
  void bar(double xa, double xb, double za, double zb) {
    // (In lengths no more than half a metre: they sort better.)
    final n = math.max(1, ((xb - xa) * scale / 0.5).ceil());
    final m = math.max(1, ((zb - za) * scale / 0.5).ceil());
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < m; j++) {
        k.box(
          (zb - za) / m * scale,
          0.034 * scale,
          (xb - xa) / n * scale,
          c,
          at.x - (za + (zb - za) * (j + 0.5) / m) * scale,
          y,
          at.z + (xa + (xb - xa) * (i + 0.5) / n) * scale,
          group: group,
          tex: photoTexId('rubber'),
          map: const TexMap(0.4, 0.4),
        );
      }
    }
  }

  final x1 = across ? front - 0.06 : front;
  for (final (za, zb) in [(z0, z1), (-z1, -z0)]) {
    bar(back + 0.06, x1, za, zb);
  }
  bar(back - 0.06, back + 0.06, -z1, z1);
  if (across) bar(front - 0.06, front + 0.06, -z1, z1);
}

/// Where the car's own origin stands (z) and where it is cut (the
/// car's x: just ahead of its seats).
const _cbCut = 0.30;

/// The cabinet between its cheeks (z, y): the floor the car's floor runs
/// on to, the footwell's end wall, the dash (its front square to the
/// columns), the wall of screens leaning back, the hood and its marquee
/// face.
const _cbBody = <Pt>[
  (0.54, 0),
  (1.46, 0),
  (1.46, 1.62),
  (1.36, 1.80),
  (0.86, 1.80),
  (0.82, 1.56),
  (1.04, 1.50),
  (1.00, 0.82),
  (0.74, 0.76),
  (0.673, 0.604),
  (1.00, 0.56),
  (1.00, 0.19),
  (0.54, 0.19),
];

/// A cheek (z, y): up from the car's sill beside the legs, sweeping to
/// the hood, 15 mm proud of the body at the front and the top.
const _cbCheek = <Pt>[
  (0.54, 0),
  (1.475, 0),
  (1.475, 1.63),
  (1.37, 1.815),
  (0.845, 1.815),
  (0.79, 1.54),
  (0.80, 1.22),
  (0.68, 0.90),
  (0.54, 0.82),
];
const _cbCheekBox = (0.54, 0.0, 1.475, 1.815);

/// The car-back racer (1.49 m wide, 1.82 m; the roadster's 2.94 m
/// long): a Car Creator body's back half (its own seats, doors, wheels
/// and tail in the colourway's paint; a closed car opened at its belt
/// line under a padded rail), cut just ahead of the seats and joined to
/// a two-player cabinet ([_twinCab]); chrome hoops behind an open car's
/// seats.
void _carBack(ShapeKit k, String s, (String, String, String, int, int, int) c) {
  final (id, _, body, way, shell, trim) = c;
  final of = _cbCars[body]!;
  final at = Vector3(0, 0, of.z);
  _openCar(k, arcadeCar(body), way, cut: of.cut, belt: of.belt, at: at);
  if (of.belt case final belt?) {
    _openRails(
      k,
      trim,
      belt: belt,
      rail: of.rail,
      back: of.back,
      front: of.cut,
      at: at,
    );
  }
  _twinCab(k, s, 'ac_cb', 'ac_cb_cheek_$id', shell, trim);
  // The hoops behind the seats.
  if (of.hoops case final hx?) {
    for (final x in [-0.31, 0.31]) {
      k.mesh(
        paTube(
          [
            for (var i = 0; i <= 8; i++)
              () {
                final a = math.pi * i / 8;
                return Vector3(
                  x - 0.17 * math.cos(a),
                  0.80 + 0.20 * math.sin(a),
                  of.z + hx,
                );
              }(),
          ],
          0.022,
          Vector3(0, 0, 1),
        ),
        _chrome,
      );
    }
  }
}

/// The two-player cabinet a car-back or a pair of seats is joined to
/// (1.49 m wide, z 0.54 to 1.475, 1.82 m): two screens (`<slot>_screen`,
/// attract `<slot>_attract`), two wheels on their columns (`wheel` on
/// the left seat's side, `wheel2`), pedals in the footwell, three start
/// lamps between the screens, the lit marquee (`<slot>_marquee`) and a
/// lit strip under the hood, between two cheeks (art [cheek]).
void _twinCab(
  ShapeKit k,
  String s,
  String slot,
  String cheek,
  int shell,
  int trim,
) {
  final sh = PaStyle(
    shell,
    tex: photoTexId('enamel'),
    map: const TexMap(0.4, 0.4),
  );
  // Between the cheeks.
  paPrism(
    k,
    _cbBody,
    -0.71,
    0.71,
    edge: (i) => switch (i) {
      1 || 2 || 3 => sh,
      _ => _worn,
    },
  );
  for (final sx in [-1.0, 1.0]) {
    paPrism(
      k,
      _cbCheek,
      sx * 0.71,
      sx * 0.745,
      edge: (_) => PaStyle(trim),
      cap0: const PaStyle(_black),
      cap1: PaStyle(_white, tex: cheek),
      uvBox: _cbCheekBox,
    );
  }
  // The screens, the wheels and the pedals, a seat each.
  for (final (i, x) in [-0.31, 0.31].indexed) {
    _screenA(
      k,
      paOnFace(_cbBody[7], _cbBody[6], x: x, hint: (-1, 0)),
      slot,
      s,
      0.44,
      0.33,
      y: 0.02,
      bx: 0.28,
      y0: -0.24,
      y1: 0.26,
    );
    final face = paOnFace(_cbBody[8], _cbBody[9], x: x, hint: (-1, 0));
    final hub = face.transform3(Vector3(0, 0, 0.13));
    _steer(k, i == 0 ? 'wheel' : 'wheel2', hub, _col);
    _pedals(k, (0.86, 0.19), (0.985, 0.284), x);
    paPrism(
      k,
      const [(0.86, 0.19), (1.00, 0.19), (1.00, 0.295)],
      x - 0.17,
      x + 0.17,
      edge: (_) => const PaStyle(_black),
      cap0: const PaStyle(_black),
      cap1: const PaStyle(_black),
    );
  }
  // The start lamps between the screens.
  final wall = paOnFace(_cbBody[7], _cbBody[6], hint: (-1, 0));
  paBox(k, wall, 0.045, 0.26, 0.02, _ink, 0, 0.02, 0.012);
  for (final (i, col) in [_red, 0xFFFF9A2A, 0xFF4AD86A].indexed) {
    paBox(
      k,
      wall,
      0.03,
      0.05,
      0.006,
      col,
      0,
      0.10 - i * 0.08,
      0.025,
      group: 'glow',
    );
  }
  // The marquee on the hood's face, the lit strip under the hood.
  final m = paOnFace(_cbBody[5], _cbBody[4], hint: (-1, 0));
  paBox(
    k,
    m,
    1.30,
    0.19,
    0.006,
    _white,
    0,
    0,
    0.005,
    group: 'glow',
    tex: '${slot}_marquee_$s',
    map: const TexMap(1.30, 0.19, u0: -0.65, v0: 0.095),
  );
  final u = paOnFace(_cbBody[5], _cbBody[6], hint: (0, -1));
  paBox(
    k,
    u,
    1.20,
    0.05,
    0.006,
    _white,
    0,
    -0.04,
    0.005,
    group: 'glow',
    tex: 'ac_led_cool',
    map: const TexMap(0.30, 0.05, u0: -0.60, v0: 0.025),
  );
}

/// A cheek's art (50×96 over its 0.94 × 1.82 m): the shell colour to the
/// car's belt line, a band of the trim colour level with it under a dark
/// pinstripe, and the trim colour above the dash with two pinstripes of
/// the shell's (level bands only: they stay clean at this size).
Uint32List _cbCheekArt(int shell, int trim) {
  final a = Art(50, 96, 61);
  a.fill(shell);
  int row(double y) => (96 * (1 - y / 1.815)).round();
  void band(double y0, double y1, int c) =>
      a.rect(0, row(y1), 50, row(y0) - row(y1), c);
  band(0, 0.10, shade(shell, 0.80));
  band(0.62, 0.80, trim);
  band(0.80, 0.82, _ink);
  band(1.24, 1.815, trim);
  band(1.22, 1.24, _ink);
  band(1.34, 1.38, shell);
  band(1.44, 1.48, shell);
  return a.px;
}

// ------------------------------------------------------- kiddie ride

/// The kiddie rides: (id, name, the baked body, its colourway, the
/// base, its trim).
const kiddieColourways = <(String, String, String, int, int, int)>[
  ('tangerine', 'roadster, Tangerine', 'roadster', 0, 0xFF1E8C8A, 0xFFF4F1E6),
  ('lilac', 'roadster, Lilac', 'roadster', 1, 0xFF6A3EA8, 0xFFB4E04C),
  ('coral', 'roadster, Coral', 'roadster', 2, 0xFFF2C21A, 0xFFE8302A),
  ('jeepTangerine', '4x4, Tangerine', 'kei4x4', 0, 0xFF2E4EB8, 0xFFF2C21A),
  ('jeepLilac', '4x4, Lilac', 'kei4x4', 1, 0xFFE8483A, 0xFFF4F1E6),
  ('truckMint', 'kei truck, Mint', 'keiTruck', 0, 0xFF6A3EA8, 0xFFFF9A2A),
  ('truckLemon', 'kei truck, Lemon', 'keiTruck', 1, 0xFF1E8C8A, 0xFFF4F1E6),
];

/// A body as a kiddie ride: how high its own ground stands ([lift]),
/// its underside and the floor its bench stands on ([under], [floor]:
/// the car's y), the bench's middle ([bench]: the car's x), and, a
/// closed car opened ([belt], [rail], [back], [front]: [_openRails]);
/// [whole]: nothing taken off but its glass (the bench in its bed).
class _KidCar {
  const _KidCar({
    required this.lift,
    required this.under,
    required this.floor,
    required this.bench,
    required this.height,
    this.belt,
    this.rail = (0, 0),
    this.back = 0,
    this.front = 0,
    this.whole = false,
  });
  final double lift, under, floor, bench, back, front, height;
  final double? belt;
  final (double, double) rail;
  final bool whole;

  /// The floor under the bench, in the object's space.
  double get floorY => lift + floor * kiddieScale;

  /// The rider's hips.
  SeatSpot get seat =>
      SeatSpot(0, floorY + 0.10, bench * kiddieScale - 0.005, part: 'ride');
}

const _kidCars = <String, _KidCar>{
  'roadster': _KidCar(
    lift: kiddieLift,
    under: 0.125,
    floor: 0.196,
    bench: -0.076,
    height: 0.80,
  ),
  'kei4x4': _KidCar(
    lift: 0.16,
    under: 0.38,
    floor: 0.46,
    bench: 0.24,
    height: 0.78,
    belt: 1.07,
    rail: (0.57, 0.75),
    back: -1.61,
    front: 0.95,
  ),
  'keiTruck': _KidCar(
    lift: 0.20,
    under: 0.27,
    floor: 0.65,
    bench: -0.92,
    height: 1.06,
    whole: true,
  ),
};

/// The little car's size against the real one, how high the roadster's
/// own ground stands, and how a ride rocks: radians either way about its
/// post's top, times a second.
const kiddieScale = 0.46, kiddieLift = 0.26;
const kiddieRock = 0.06, kiddieRate = 0.7, kiddieBob = 0.012;

/// A coin-op kiddie ride (0.98 × 1.56 m): a Car Creator body at 46 %
/// with its glass off, a bench for one child, on a post over a low base;
/// a coin post beside it (a coin plate, a lit start button). The
/// roadster has its top off (the screen's frame kept) and the bench in
/// place of its seats; the 4x4 is opened at its belt line under a padded
/// rail, the bench in its cabin; the kei truck is whole, the bench in
/// its bed. The car (part `ride`, the seat on it) rocks nose up and down
/// and bobs while `running`.
void _kiddie(ShapeKit k, (String, String, String, int, int, int) c) {
  final (_, _, body, way, base, trim) = c;
  final car = arcadeCar(body);
  final of = _kidCars[body]!;
  const s = kiddieScale;
  final lift = of.lift;
  final at = Vector3(0, lift, 0);
  const drop = {'roof', 'headliner', 'exhaust', 'lever', 'mats', 'body'};
  k.movable(
    'ride',
    Movable(
      Vector3(0, lift, 0),
      axis: Vector3(1, 0, 0),
      rock: kiddieRock,
      rate: kiddieRate,
      bob: kiddieBob,
      info: const {'rider': 'child'},
    ),
  );
  if (of.whole) {
    _openCar(
      k,
      car,
      way,
      drop: const {'exhaust'},
      scale: s,
      at: at,
      group: 'ride',
    );
  } else {
    _openCar(
      k,
      car,
      way,
      belt: of.belt,
      drop: drop,
      seats: false,
      scale: s,
      at: at,
      group: 'ride',
    );
  }
  if (of.belt case final belt?) {
    _openRails(
      k,
      trim,
      belt: belt,
      rail: of.rail,
      back: of.back,
      front: of.front,
      across: true,
      scale: s,
      at: at,
      group: 'ride',
    );
  } else if (!of.whole) {
    // (The windscreen's frame alone, of the top.)
    addArcadeCar(
      k,
      car,
      way,
      keep: (p) => p.name == 'body',
      cuts: const [(0, 0.31, 1)],
      scale: s,
      at: at,
      group: 'ride',
    );
  }
  // The bench (on the car's floor, between its sides).
  final fy = of.floorY, bz = of.bench * s;
  k.box(0.44, 0.10, 0.24, trim, 0, fy + 0.05, bz, group: 'ride');
  k.box(0.44, 0.22, 0.04, trim, 0, fy + 0.21, bz - 0.142, group: 'ride');
  // The base, the post in its boot.
  final enamel = photoTexId('enamel');
  const map = TexMap(0.4, 0.4);
  k.box(0.98, 0.10, 1.30, base, 0, 0.05, 0, tex: enamel, map: map);
  k.box(0.90, 0.012, 1.22, trim, 0, 0.106, 0);
  paDrum(
    k,
    Matrix4.identity(),
    0.07,
    0.17,
    lift + of.under * s - 0.004,
    _steel,
  );
  paDrum(k, Matrix4.identity(), 0.12, 0.112, 0.17, _ink, sides: 10);
  // The coin post: the plate and its slot, the return cup, the button.
  const px = 0.43, pz = -0.10;
  k.box(0.10, 0.54, 0.16, base, px, 0.382, pz, tex: enamel, map: map);
  k.box(0.006, 0.11, 0.10, _chrome, px + 0.053, 0.53, pz);
  k.box(0.004, 0.045, 0.008, _ink, px + 0.058, 0.545, pz);
  k.box(0.008, 0.05, 0.07, 0xFF24202E, px + 0.054, 0.40, pz);
  paDrum(
    k,
    Matrix4.translation(Vector3(px, 0.652, pz)),
    0.032,
    0,
    0.018,
    0xFF4AD86A,
    sides: 10,
    group: 'glow',
  );
}

// ------------------------------------------------------------- pictures

/// A blank attract screen ([w]×[h]): the dark CRT with an empty title
/// card (a lighter frame, a bar, a blinking block), what a cabinet shows
/// between games until a game's own attract picture is drawn.
Uint32List blankAttractArt(int w, int h) {
  final a = Art(w, h, 53);
  a.fill(0xFF101828);
  final x0 = w ~/ 6, y0 = h ~/ 5, cw = w - 2 * x0, ch = h - 2 * y0;
  a.rect(x0, y0, cw, ch, 0xFF1C2A4A);
  a.rect(x0, y0, cw, 1, 0xFF3A5A9A);
  a.rect(x0, y0 + ch - 1, cw, 1, 0xFF3A5A9A);
  a.rect(x0, y0, 1, ch, 0xFF3A5A9A);
  a.rect(x0 + cw - 1, y0, 1, ch, 0xFF3A5A9A);
  a.rect(x0 + 3, y0 + ch ~/ 3, cw - 6, 2, 0xFF5A82C8);
  a.rect(w ~/ 2 - 2, y0 + ch * 2 ~/ 3, 4, 2, 0xFFE8E0D0);
  for (var y = 1; y < h; y += 2) {
    for (var x = 0; x < w; x++) {
      a.set(x, y, shade(a.get(x, y), 0.86));
    }
  }
  for (final (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]) {
    a.set(x, y, paInk);
  }
  return a.px;
}

/// A strip of LEDs ([w]×[h], one every four texels along it) on a dark
/// tape, in [colours] by turns.
Uint32List ledStripArt(int w, int h, List<int> colours) {
  final a = Art(w, h, 59);
  a.fill(0xFF1A1622);
  final along = w >= h;
  final n = (along ? w : h) ~/ 4;
  for (var i = 0; i < n; i++) {
    final c = colours[i % colours.length];
    final p = i * 4 + 1, q = (along ? h : w) ~/ 2 - 1;
    a.rect(along ? p : q, along ? q : p, 2, 2, c);
  }
  return a.px;
}

const _ledParty = [0xFFFF4A4A, 0xFFFFB02A, 0xFF4AD86A, 0xFF4A9AFF];

final _racerTextures = <String, RoomTexture>{
  for (final s in arcadeArtSets) ...{
    'ac_cb_screen_$s': RoomTexture.drawn(
      'ac_cb_screen_$s',
      36,
      27,
      () => blankScreenArt(36, 27),
    ),
    'ac_cb_attract_$s': RoomTexture.drawn(
      'ac_cb_attract_$s',
      36,
      27,
      () => blankAttractArt(36, 27),
    ),
    'ac_cb_broken_$s': RoomTexture.drawn(
      'ac_cb_broken_$s',
      36,
      27,
      () => brokenScreenArt(36, 27),
    ),
    'ac_cb_marquee_$s': RoomTexture.drawn(
      'ac_cb_marquee_$s',
      104,
      15,
      () => blankMarqueeArt(104, 15),
    ),
  },
  for (final (id, _, _, _, shell, trim) in carBackColourways)
    'ac_cb_cheek_$id': RoomTexture.drawn(
      'ac_cb_cheek_$id',
      50,
      96,
      () => _cbCheekArt(shell, trim),
    ),
  'ac_led_cool': RoomTexture.drawn(
    'ac_led_cool',
    24,
    4,
    () => ledStripArt(24, 4, const [0xFFE8F4FF, 0xFF8AD8FF]),
  ),
  'ac_led_party': RoomTexture.drawn(
    'ac_led_party',
    4,
    32,
    () => ledStripArt(4, 32, _ledParty),
  ),
};

final _racerObjects = <RoomObjectType>[
  for (final s in arcadeArtSets)
    for (final c in carBackColourways)
      RoomObjectType(
        'acCarBack${_cap(c.$1)}${_cap(s)}',
        'Arcade car-back racer: ${c.$2}, $s',
        'Arcade',
        3,
        6,
        1.82,
        (k) => _carBack(k, s, c),
        tags: RoomTags(
          light: const LightTag(0, 1.16, 0.80, colour: 0xFF6A88E0, range: 3),
          seats: [
            for (final x in [-0.31, 0.31])
              SeatSpot(
                x,
                _cbCars[c.$3]!.hip.$2,
                _cbCars[c.$3]!.z + _cbCars[c.$3]!.hip.$1,
              ),
          ],
          sound: 'arcade',
          swap: 'attract',
        ),
      ),
  for (final c in kiddieColourways)
    RoomObjectType(
      'acKiddie${_cap(c.$1)}',
      'Kiddie ride: ${c.$2}',
      'Arcade',
      2,
      4,
      _kidCars[c.$3]!.height,
      (k) => _kiddie(k, c),
      tags: RoomTags(
        light: const LightTag(0.43, 0.68, -0.10, colour: 0xFF4AD86A, range: 1),
        ride: const RideTag('kiddie', sweep: 0.9),
        seats: [_kidCars[c.$3]!.seat],
      ),
    ),
];
