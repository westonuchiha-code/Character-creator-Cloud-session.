part of 'build.dart';

// What a game puts where a guardrail or a bridge's parapet has broken
// (rails.dart says where): one of each piece, hidden under `rail_pieces`.
// A piece that takes a section's place runs along +x from (0, 0, 0),
// [railSectionLength] long, its front (+z) to the road, y 0 at the
// rail's foot; a loose one has its middle at (0, 0, 0).

/// The hidden node of rail piece [piece].
String railPieceNode(String piece) => 'railpiece_$piece';

/// A place along a bent rail: how far along, how far back (-z) and down
/// it has gone, how far it leans back (radians) and how flat it is
/// pressed (1: as made).
typedef _Bend = (double x, double back, double down, double lean, double flat);

/// A guardrail's beam run through [bends], in its own steel.
void _bentBeam(_TrackMesh mesh, List<_Bend> bends) {
  const front = [
    (0.08, 0.42),
    (0.0, 0.5),
    (0.06, 0.6),
    (0.0, 0.7),
    (0.08, railHeight),
  ];
  const back = [(0.1, 0.42), (0.1, railHeight)];
  const mid = 0.6;
  Vector3 at(_Bend b, (double, double) p) {
    // (As _railBeam sets it: out from the road less 4 cm.)
    final o = (p.$1 - 0.04) * b.$5, h = (p.$2 - mid) * (1.6 - 0.6 * b.$5);
    final c = math.cos(b.$4), s = math.sin(b.$4);
    return Vector3(b.$1, mid - b.$3 + h * c - o * s, -(b.$2 + o * c + h * s));
  }

  for (var k = 0; k + 1 < bends.length; k++) {
    final a = bends[k], b = bends[k + 1];
    void strip((double, double) lo, (double, double) hi, Vector3 facing) {
      final low = at(a, lo);
      mesh.quad(
        low,
        at(b, lo),
        at(b, hi),
        at(a, hi),
        _railSteel,
        facing: facing,
        // (The steel tile along it and up it, as on a whole one.)
        uvOf: (q) => (
          q.x / _railTile,
          -((q - low).dot((at(a, hi) - low).normalized()) + lo.$2) / _railTile,
        ),
      );
    }

    final lean = (a.$4 + b.$4) / 2;
    final turn = math.atan2(b.$2 - a.$2, b.$1 - a.$1);
    final face = Vector3(
      math.sin(turn) * math.cos(lean),
      math.sin(lean),
      math.cos(turn) * math.cos(lean),
    );
    for (var i = 0; i + 1 < front.length; i++) {
      strip(front[i], front[i + 1], face);
    }
    strip(back[0], back[1], -face);
    strip(front.last, back[1], Vector3(0, math.cos(lean), -math.sin(lean)));
  }
}

/// Rusty steel in broken concrete, tinting its tile.
const _railBar = 0xFF7A4A34;

/// A block of concrete: its top's corners at [tops] over the box from
/// ([x0], [z0]) to ([x1], [z1]), y from [y0].
void _brokenBlock(
  _TrackMesh mesh,
  double x0,
  double x1,
  double z0,
  double z1,
  double y0,
  List<double> tops,
) {
  Vector3 low(int k) =>
      Vector3(k == 1 || k == 2 ? x1 : x0, y0, k >= 2 ? z1 : z0);
  Vector3 high(int k) => low(k)..y = tops[k];
  (double, double) uv(Vector3 q) => ((q.x + q.z) / 1.5, -q.y / 1.5);
  final ways = [
    Vector3(0, 0, -1),
    Vector3(1, 0, 0),
    Vector3(0, 0, 1),
    Vector3(-1, 0, 0),
  ];
  for (var k = 0; k < 4; k++) {
    final n = (k + 1) % 4;
    mesh.quad(
      low(k),
      low(n),
      high(n),
      high(k),
      _bcFace,
      facing: ways[k],
      uvOf: uv,
    );
  }
  mesh.quad(
    high(0),
    high(1),
    high(2),
    high(3),
    _bcUnder,
    facing: Vector3(0, 1, 0),
    uvOf: (q) => (q.x / 1.5, q.z / 1.5),
  );
  mesh.quad(
    low(0),
    low(1),
    low(2),
    low(3),
    _bcUnder,
    facing: Vector3(0, -1, 0),
    uvOf: (q) => (q.x / 1.5, q.z / 1.5),
  );
}

/// The broken pieces [d]'s rails and parapets need, or null (it has no
/// rail and no bridge).
RoomPart? _railPieces(RoomDesign d, List<RoomPart> parts) {
  bool tagged(String prefix) => parts.any(
    (p) => p.name.startsWith(prefix) && MeshTags.on(p.mesh) != null,
  );
  final rails = tagged('street_rails_'), walls = tagged('street_bridge_');
  if (!rails && !walls) return null;
  final up = Vector3(0, 1, 0);
  RoomPart piece(
    String name,
    String label,
    String material,
    void Function(_TrackMesh m) draw, {
    double? length,
    double? mass,
  }) {
    final m = _TrackMesh();
    draw(m);
    return RoomPart(
      railPieceNode(name),
      mesh: m.build(),
      material: material,
      extras: {
        'railPiece': name,
        'label': label,
        'length': ?length,
        'mass': ?mass,
      },
    );
  }

  void post(_TrackMesh m, Vector3 foot, Vector3 way, double tall) {
    final across = way.cross(Vector3(1, 0, 0)).normalized();
    m.box(
      foot + way * (tall / 2),
      across,
      way,
      Vector3(1, 0, 0),
      Vector3(0.05, tall / 2, 0.06),
      _railPost,
      bottom: true,
    );
  }

  const l = railSectionLength;
  return RoomPart(
    'rail_pieces',
    children: [
      if (rails) ...[
        piece('bent', 'Guardrail, bent', 'tex:worn', length: l, (m) {
          _bentBeam(m, const [
            (0, 0, 0, 0, 1),
            (0.55, 0.05, 0.01, 0.05, 0.95),
            (1.1, 0.24, 0.05, 0.22, 0.7),
            (1.6, 0.47, 0.1, 0.42, 0.45),
            (1.95, 0.58, 0.12, 0.5, 0.3),
            (2.35, 0.55, 0.13, 0.46, 0.4),
            (2.8, 0.33, 0.07, 0.28, 0.6),
            (3.4, 0.08, 0.02, 0.08, 0.92),
            (l, 0, 0, 0, 1),
          ]);
        }),
        piece('torn', 'Guardrail, torn open', 'tex:worn', length: l, (m) {
          // (One end curled back and up like a ribbon, the other
          // trodden down to the ground.)
          _bentBeam(m, const [
            (0, 0, 0, 0, 1),
            (0.35, 0.05, 0.01, 0.08, 0.9),
            (0.62, 0.19, -0.02, 0.3, 0.7),
            (0.82, 0.42, -0.1, 0.65, 0.5),
            (0.93, 0.72, -0.24, 1.05, 0.38),
            (0.88, 1.02, -0.42, 1.5, 0.28),
          ]);
          _bentBeam(m, const [
            (2.92, 0.85, 0.5, 1.25, 0.22),
            (3.02, 0.6, 0.42, 0.95, 0.34),
            (3.2, 0.34, 0.26, 0.55, 0.5),
            (3.45, 0.14, 0.1, 0.24, 0.72),
            (3.72, 0.04, 0.02, 0.07, 0.92),
            (l, 0, 0, 0, 1),
          ]);
        }),
        piece('post_bent', 'Rail post, bent', 'tex:worn', length: 1, (m) {
          post(m, Vector3(0, 0, 0), Vector3(0, 1, -0.12).normalized(), 0.3);
          post(
            m,
            Vector3(0, 0.29, -0.034),
            Vector3(0, 1, -0.62).normalized(),
            0.72,
          );
        }),
        piece('post_stub', 'Rail post, snapped', 'tex:worn', (m) {
          post(
            m,
            Vector3(0, -0.1, 0),
            Vector3(0.05, 1, -0.2).normalized(),
            0.27,
          );
          post(
            m,
            Vector3(0.01, 0.15, -0.045),
            Vector3(0.2, 1, -1.5).normalized(),
            0.1,
          );
        }),
        piece('loose_rail', 'Guardrail, torn off', 'tex:worn', mass: 30, (m) {
          _bentBeam(m, [
            for (final (x, back, down, lean, flat) in const [
              (-1.25, 0.12, 0.1, -0.5, 0.3),
              (-1.05, 0.02, 0.02, -0.2, 0.6),
              (-0.5, -0.08, 0.0, 0.0, 0.9),
              (0.0, -0.16, -0.02, 0.15, 0.55),
              (0.45, -0.05, 0.0, 0.25, 0.85),
              (0.95, 0.1, 0.03, 0.4, 0.7),
              (1.2, 0.27, 0.1, 0.9, 0.25),
            ])
              (x, back, down + 0.6, lean, flat),
          ]);
        }),
        piece('loose_post', 'Rail post, broken off', 'tex:worn', mass: 9, (m) {
          post(m, Vector3(0, -0.35, 0), up, 0.7);
        }),
      ],
      if (walls) ...[
        piece(
          'parapet_broken',
          'Bridge parapet, broken',
          'tex:np_concrete',
          length: l,
          (m) {
            const w = -bridgeParapetWidth;
            // (Broken off in steps, not worn down: each lump its own
            // height, some set back, its steel sticking out of it.)
            for (final (x0, x1, z0, z1, tops) in const [
              (0.0, 0.2, w, 0.0, [0.9, 0.78, 0.66, 0.9]),
              (0.2, 0.36, w, -0.02, [0.62, 0.5, 0.56, 0.4]),
              (0.36, 0.62, w + 0.03, 0.0, [0.3, 0.36, 0.2, 0.26]),
              (0.62, 0.8, w, -0.07, [0.16, 0.07, 0.12, 0.2]),
              (0.8, 1.3, w + 0.02, 0.0, [0.05, 0.08, 0.03, 0.06]),
              (1.52, 1.86, w, -0.05, [0.07, 0.03, 0.06, 0.02]),
              (2.5, 2.74, w + 0.06, 0.0, [0.03, 0.09, 0.05, 0.04]),
              (2.95, 3.3, w, -0.03, [0.06, 0.13, 0.05, 0.08]),
              (3.3, 3.48, w, 0.0, [0.24, 0.17, 0.3, 0.2]),
              (3.48, 3.7, w + 0.04, 0.0, [0.4, 0.55, 0.47, 0.34]),
              (3.7, 3.84, w, -0.03, [0.52, 0.72, 0.6, 0.66]),
              (3.84, l, w, 0.0, [0.8, 0.9, 0.9, 0.74]),
            ]) {
              _brokenBlock(m, x0, x1, z0, z1, -0.02, tops);
            }
            // (Bent reinforcing bars.)
            for (final (x, y, z, wx, wy, wz, long) in const [
              (0.3, 0.45, -0.06, 0.9, 0.35, -0.2, 0.34),
              (0.33, 0.3, -0.18, 0.8, 0.1, -0.5, 0.28),
              (0.58, 0.18, -0.12, 0.7, 0.8, -0.3, 0.22),
              (1.1, 0.02, -0.15, 0.3, 1.0, -0.5, 0.2),
              (3.52, 0.36, -0.16, -0.9, 0.3, -0.4, 0.36),
              (3.74, 0.5, -0.07, -0.9, -0.15, -0.3, 0.3),
              (3.12, 0.05, -0.1, -0.4, 1.0, -0.4, 0.18),
            ]) {
              final way = Vector3(wx, wy, wz).normalized();
              final across = way.cross(Vector3(0, 0, 1)).normalized();
              m.box(
                Vector3(x, y, z) + way * (long / 2),
                across,
                way,
                across.cross(way),
                Vector3(0.009, long / 2, 0.009),
                _railBar,
              );
            }
          },
        ),
        for (final (n, size, mass) in const [
          (0, (0.42, 0.24, 0.3), 60.0),
          (1, (0.26, 0.22, 0.22), 28.0),
          (2, (0.16, 0.13, 0.14), 7.0),
        ])
          piece(
            'loose_concrete_$n',
            'Parapet, a lump of it',
            'tex:np_concrete',
            mass: mass,
            (m) {
              final (x, y, z) = size;
              _brokenBlock(m, -x, x, -z / 2, z / 2, -y, [
                y,
                y * 0.5,
                y * 0.75,
                y * 0.3,
              ]);
            },
          ),
      ],
    ],
    // (Not in the scene: a game copies them when a section breaks.)
    extras: const {'visible': false, 'railPieces': true},
  );
}
