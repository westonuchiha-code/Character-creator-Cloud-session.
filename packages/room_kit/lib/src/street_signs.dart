part of 'street_objects.dart';

// Signs, shapes only (no words, numbers or logos):
//   sfSignBlade  a street-name post (old_town_south: the green blade on
//                its pole): two blades at the top crossing over, one
//                along each street, a white arrow and edge lines on both
//                faces of each
//   sfSignPost   a road sign on a post (library131/132's sign posts; the
//                walk and parking sign photos): a round sign with a bar;
//                its other looks a square sign with an arrow up and a
//                triangle (red rim, white middle)

const _sgPost = 0xFF9AA2AA, _sgBlade = 0xFF2E8A5A, _sgMark = 0xFFF4F2EA;
const _sgRed = 0xFFD63A3A, _sgBlue = 0xFF2E64C0;

/// A closed outline [o] (x, y) pushed out [t] from its back (z 0) to its
/// front, placed by [m].
void _flat(
  ShapeKit k,
  List<AgP> o,
  double t,
  Matrix4 m,
  int c, {
  String tile = 'enamel',
  bool back = false,
  Set<int>? looks,
}) => _geo(k, agPrism(o, 0, t, back: back, rep: 0.4), m, c, tile, looks: looks);

/// One blade of the street-name post: [len] long from [x0] out along its
/// own +x, [y] up, turned [turn] about the post. A white arrow pointing
/// out along it and a line along each edge, on both faces.
void _blade(ShapeKit k, double x0, double y, double turn) {
  const len = 0.72, h = 0.16, t = 0.024;
  final c = math.cos(turn), s = math.sin(turn);
  // (Its own x, z into the object's.)
  (double, double) at(double x, double z) => (x * c + z * s, -x * s + z * c);
  final (bx, bz) = at(x0 + len / 2, 0);
  _box(k, len, h, t, _sgBlade, bx, y, bz, tile: 'enamel', turnY: turn);
  for (final face in [1.0, -1.0]) {
    // (The back face's marks are drawn mirrored in x, then turned round:
    // the arrow points out along the blade on both faces.)
    final f = face;
    List<AgP> side(List<AgP> o) => [for (final (x, y) in o) (x * f, y)];
    final m =
        Matrix4.rotationY(turn) *
        (face > 0 ? Matrix4.identity() : Matrix4.rotationY(math.pi)) *
        Matrix4.translation(Vector3(0, y, t / 2 + 0.002));
    // The edge lines, the arrow's shaft and its head.
    for (final o in [
      _rect(x0 + len / 2, h / 2 - 0.022, len - 0.06, 0.012),
      _rect(x0 + len / 2, -h / 2 + 0.022, len - 0.06, 0.012),
      _rect(x0 + 0.33, 0, 0.4, 0.034),
      <AgP>[(x0 + 0.53, -0.044), (x0 + 0.64, 0), (x0 + 0.53, 0.044)],
    ]) {
      _mark(k, side(o), m, _sgMark);
    }
  }
}

/// The street-name post: a slim post with a rounded top, two clamp
/// rings, a blade along +x and one along +z below it.
void _signBlade(ShapeKit k) {
  _lathe(
    k,
    const [
      (0, 0),
      (0, 0.07),
      (0.05, 0.07),
      (0.09, 0.042),
      (2.9, 0.038),
      (2.93, 0.03),
      (2.95, 0),
    ],
    _sgPost,
    'silver_chrome',
    a0: math.pi / 8,
  );
  for (final y in [2.72, 2.46]) {
    _lathe(
      k,
      [(y - 0.1, 0.038), (y - 0.1, 0.05), (y + 0.1, 0.05), (y + 0.1, 0.038)],
      _sgPost,
      'gunmetal',
      a0: math.pi / 8,
    );
  }
  _blade(k, 0.052, 2.72, 0);
  _blade(k, 0.052, 2.46, -math.pi / 2);
}

/// The road sign: the post (rounded top), a bracket and the sign in
/// front of it at 2 m, in one of three looks.
void _signPost(ShapeKit k) {
  const y = 2.05, z0 = 0.04, t = 0.024;
  _lathe(
    k,
    const [
      (0, 0),
      (0, 0.06),
      (0.05, 0.06),
      (0.08, 0.04),
      (2.3, 0.035),
      (2.32, 0.025),
      (2.34, 0),
    ],
    _sgPost,
    'silver_chrome',
    a0: math.pi / 8,
  );
  // (The bracket: from the post's front flat to the sign's back.)
  const flat = 0.035 * 0.92388;
  _box(
    k,
    0.06,
    0.3,
    z0 - flat,
    _sgPost,
    0,
    y,
    (z0 + flat) / 2,
    tile: 'gunmetal',
  );
  // Look 0: round, red, a white bar.
  _geo(
    k,
    agLathe(const [(z0, 0), (z0, 0.3), (z0 + t, 0.3), (z0 + t, 0)], seg: 16),
    Matrix4.translation(Vector3(0, y, 0)),
    _sgRed,
    'enamel',
    looks: {0},
  );
  final face = Matrix4.translation(Vector3(0, y, z0 + t + 0.002));
  _mark(k, _rect(0, 0, 0.4, 0.09), face, _sgMark, looks: {0});
  // Look 1: square, blue, a white arrow up.
  // (A plate like the other looks', not a block: a block would hide the
  // bracket's end in this look only, so the look would draw other
  // triangles in the Creator than in the .glb.)
  _flat(
    k,
    _rect(0, 0, 0.56, 0.56),
    t,
    Matrix4.translation(Vector3(0, y, z0)),
    _sgBlue,
    back: true,
    looks: {1},
  );
  _mark(k, _rect(0, -0.09, 0.08, 0.24), face, _sgMark, looks: {1});
  _mark(
    k,
    const [(-0.15, 0.03), (0.15, 0.03), (0, 0.2)],
    face,
    _sgMark,
    looks: {1},
  );
  // Look 2: a triangle, red, its white middle standing off it.
  const r = 0.3, ri = 0.19;
  List<AgP> tri(double r) => [
    for (var i = 0; i < 3; i++)
      (
        r * math.cos(math.pi / 2 + i * 2 * math.pi / 3),
        r * math.sin(math.pi / 2 + i * 2 * math.pi / 3),
      ),
  ];
  _flat(
    k,
    tri(r),
    t,
    Matrix4.translation(Vector3(0, y, z0)),
    _sgRed,
    back: true,
    looks: {2},
  );
  _mark(k, tri(ri), face, _sgMark, looks: {2});
}

RoomObjectType _signBladeType() => RoomObjectType(
  'sfSignBlade',
  'Street-name post',
  'Street',
  1,
  1,
  2.95,
  _signBlade,
  crown: const RoomCrown(-0.25, -0.25, 0.78, 0.78, 2.35),
);

RoomObjectType _signPostType() => RoomObjectType(
  'sfSignPost',
  'Road sign',
  'Street',
  2,
  1,
  2.35,
  _signPost,
  tags: const RoomTags(swap: 'Square, arrow', looks: ['Triangle']),
);

const _signCols = <String, _Cols>{
  'sfSignBlade': _Cols(body: _sgBlade, trim: _sgMark, metal: _sgPost),
  'sfSignPost': _Cols(
    body: _sgRed,
    accent: _sgBlue,
    trim: _sgMark,
    metal: _sgPost,
  ),
};

final _signWays = <String, List<RoomColourway>>{
  'sfSignBlade': [
    _way(
      'blue',
      'Blue, white',
      body: 0xFF2A5AB0,
      trim: 0xFFF4F2EA,
      metal: 0xFF9AA2AA,
    ),
    _way(
      'brown',
      'Brown, cream (the old town)',
      body: 0xFF7A4A2E,
      trim: 0xFFF2E2B8,
      metal: 0xFF3A3632,
    ),
    _way(
      'night',
      'Black, yellow',
      body: 0xFF24222C,
      trim: 0xFFF2CC2A,
      metal: 0xFF24222C,
    ),
    _way(
      'faded',
      'Faded green',
      body: 0xFF6A9480,
      trim: 0xFFDCDAD0,
      metal: 0xFF8A8E90,
      muted: true,
    ),
  ],
  'sfSignPost': [
    _way(
      'grape',
      'Grape and teal',
      body: 0xFF7A3AB8,
      accent: 0xFF1E9A9A,
      trim: 0xFFF4F2EA,
      metal: 0xFF9AA2AA,
    ),
    _way(
      'orange',
      'Orange and navy',
      body: 0xFFEE6A1E,
      accent: 0xFF1E2E6E,
      trim: 0xFFFFF4DC,
      metal: 0xFF5A5E66,
    ),
    _way(
      'pinkLime',
      'Pink and lime, black marks',
      body: 0xFFE84A90,
      accent: 0xFF7ACC2E,
      trim: 0xFF24222C,
      metal: 0xFFD8D8D2,
    ),
    _way(
      'faded',
      'Sun-faded',
      body: 0xFFC48A84,
      accent: 0xFF7A90B0,
      trim: 0xFFE8E4DA,
      metal: 0xFF9A9A96,
      muted: true,
    ),
  ],
};
