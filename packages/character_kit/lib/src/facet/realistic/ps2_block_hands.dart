part of 'ps2_shape.dart';

// The low-poly figure's hands, each a model of its own made for its pose
// (never the straight hand bent): thick blocks, as the consoles of that
// time built them, with the detail painted on. Three kinds of block make
// them all: the hand's block (closed into a fist under the fingers that
// are folded), fingers (one, or a few side by side) and a thumb.
//
// Built in the hand's own frame, in units of the figure's hand scale
// (metres for a middling hand): x along the hand from the wrist, y out of
// its back (the palm is -y), z to the thumb's side.

/// Fingers side by side as one block, [first] to [last] (0 the index, 3
/// the little finger).
class _Fingers {
  const _Fingers(this.first, this.last, this.path, {this.yaw = 0});
  final int first, last;

  /// Its middle and half its thickness, from the knuckles to the tip.
  final List<(double, double, double)> path;

  /// Turned to the thumb's side (degrees).
  final double yaw;
}

/// A thumb: its middle, half its width and half its depth from its root to
/// its tip, and which way its nail's side faces.
typedef _Thumb = ({
  List<(double, double, double, double, double)> path,
  List<V3> out,
});

class _BlockHand {
  const _BlockHand(
    this.folded,
    this.thumb, [
    this.fingers = const [],
    this.spare = false,
  ]);

  /// The fingers folded into the hand's block.
  final Set<int> folded;

  /// Only on a hand that is about its thumb: the rest have none, as many
  /// hands of that time (null).
  final _Thumb? thumb;
  final List<_Fingers> fingers;

  /// Made with fewer triangles, none of them missed: without those shut
  /// inside it, the flat strips at the wrist in fewer, and the floor of the
  /// gap a raised finger stands in straight, under the finger.
  final bool spare;
}

// Standing out from the hand.
const _Thumb _thumbOut = (
  path: [
    (0.018, -0.006, 0.024, 0.013, 0.012),
    (0.044, -0.012, 0.048, 0.0135, 0.0115),
    (0.066, -0.016, 0.071, 0.012, 0.0105),
    (0.079, -0.017, 0.084, 0.0085, 0.0075),
  ],
  out: [(0, 1, 0.1), (0, 1, 0.1), (0, 1, 0.1), (0, 1, 0.1)],
);

// Straight up from a closed hand.
const _Thumb _thumbUp = (
  path: [
    (0.026, -0.004, 0.022, 0.015, 0.013),
    (0.043, -0.004, 0.048, 0.0145, 0.0125),
    (0.049, -0.003, 0.074, 0.013, 0.0115),
    (0.047, -0.002, 0.092, 0.009, 0.008),
  ],
  out: [(-1, 0.4, 0), (-1, 0.4, 0), (-1, 0.4, 0), (-1, 0.4, 0)],
);

const _straight = [
  (0.078, 0.013, 0.0125),
  (0.112, 0.012, 0.0120),
  (0.140, 0.008, 0.0110),
  (0.153, 0.005, 0.0080),
];

// One finger alone, straight: a plain box to its tip.
const _one = [(0.078, 0.0125, 0.0135), (0.146, 0.008, 0.0120)];

const _blockHands = <String, _BlockHand>{
  'fist': _BlockHand({0, 1, 2, 3}, null),
  'cup': _BlockHand({}, null, [
    _Fingers(0, 3, [
      (0.078, 0.013, 0.0125),
      (0.106, 0.003, 0.0125),
      (0.117, -0.026, 0.0115),
      (0.106, -0.050, 0.0095),
    ]),
  ]),
  'relaxed': _BlockHand({}, null, [
    _Fingers(0, 3, [
      (0.078, 0.013, 0.0125),
      (0.110, 0.005, 0.0122),
      (0.132, -0.014, 0.0112),
      (0.140, -0.032, 0.0085),
    ]),
  ]),
  'flat': _BlockHand({}, null, [_Fingers(0, 3, _straight)]),
  'grip': _BlockHand({}, null, [
    _Fingers(0, 3, [
      (0.080, 0.013, 0.0120),
      (0.103, 0.001, 0.0115),
      (0.104, -0.031, 0.0110),
      (0.080, -0.041, 0.0100),
    ]),
  ]),
  // The first finger and the thumb meet; the rest half closed.
  'pinch': _BlockHand({}, null, [
    _Fingers(0, 0, [
      (0.078, 0.013, 0.0125),
      (0.110, 0.007, 0.0120),
      (0.126, -0.016, 0.0110),
      (0.119, -0.036, 0.0080),
    ]),
    _Fingers(1, 3, [
      (0.078, 0.012, 0.0125),
      (0.104, 0.001, 0.0122),
      (0.106, -0.027, 0.0112),
      (0.088, -0.040, 0.0090),
    ]),
  ]),
  'grab': _BlockHand({}, null, [
    _Fingers(0, 0, _claw, yaw: 13),
    _Fingers(1, 1, _claw, yaw: 4),
    _Fingers(2, 2, _claw, yaw: -5),
    _Fingers(3, 3, _claw, yaw: -14),
  ]),
  // Half of two hands together: closed gently over the other.
  'clasped': _BlockHand({}, null, [
    _Fingers(0, 3, [
      (0.078, 0.013, 0.0125),
      (0.107, 0.005, 0.0122),
      (0.119, -0.019, 0.0112),
      (0.113, -0.038, 0.0085),
    ]),
  ]),
  // The hand's edge: straight, the thumb tucked into the palm.
  'chop': _BlockHand({}, null, [_Fingers(0, 3, _straight)]),
  'point': _BlockHand({1, 2, 3}, null, [_Fingers(0, 0, _one)]),
  'peace': _BlockHand(
    {2, 3},
    null,
    [_Fingers(0, 0, _one, yaw: 11), _Fingers(1, 1, _one, yaw: -7)],
  ),
  'fingerGun': _BlockHand({2, 3}, _thumbUp, [_Fingers(0, 1, _straight)]),
  'thumbsUp': _BlockHand({0, 1, 2, 3}, _thumbUp),
  // A fist round a gun's grip, the first finger on the trigger.
  'trigger': _BlockHand(
    {1, 2, 3},
    null,
    [
      _Fingers(0, 0, [
        (0.078, 0.0125, 0.0130),
        (0.112, 0.0100, 0.0125),
        (0.133, -0.0010, 0.0110),
        (0.137, -0.0150, 0.0080),
      ]),
    ],
  ),
  'middle': _BlockHand(
    {0, 2, 3},
    _thumbUp,
    [
      // (Its root a little deeper on the same line, to the gap's floor.)
      _Fingers(1, 1, [(0.0762, 0.0126, 0.01353), (0.156, 0.008, 0.0120)]),
    ],
    true,
  ),
  'openThumb': _BlockHand({}, _thumbOut, [
    _Fingers(0, 3, [
      (0.078, 0.013, 0.0125),
      (0.112, 0.009, 0.0122),
      (0.139, -0.002, 0.0112),
      (0.151, -0.011, 0.0082),
    ]),
  ]),
  'spread': _BlockHand({}, null, [
    _Fingers(0, 0, _one, yaw: 14),
    _Fingers(1, 1, _one, yaw: 4),
    _Fingers(2, 2, _one, yaw: -6),
    _Fingers(3, 3, _one, yaw: -17),
  ]),
  'three': _BlockHand(
    {3},
    null,
    [
      _Fingers(0, 0, _one, yaw: 11),
      _Fingers(1, 1, _one),
      _Fingers(2, 2, _one, yaw: -11),
    ],
  ),
  'four': _BlockHand({}, null, [
    _Fingers(0, 0, _one, yaw: 10),
    _Fingers(1, 1, _one, yaw: 3),
    _Fingers(2, 2, _one, yaw: -4),
    _Fingers(3, 3, _one, yaw: -12),
  ]),
  'horns': _BlockHand(
    {1, 2},
    null,
    [_Fingers(0, 0, _one, yaw: 4), _Fingers(3, 3, _one, yaw: -6)],
  ),
  'shaka': _BlockHand({0, 1, 2}, _thumbOut, [_Fingers(3, 3, _one, yaw: -16)]),
  // The first finger and the thumb a ring, the others up.
  'ok': _BlockHand(
    {},
    (
      path: [
        (0.022, -0.008, 0.028, 0.013, 0.011),
        (0.052, -0.030, 0.046, 0.0125, 0.0105),
        (0.082, -0.050, 0.043, 0.0115, 0.0095),
        (0.099, -0.056, 0.037, 0.008, 0.007),
      ],
      out: [(0, -0.5, 1), (0, -0.8, 0.6), (0, -1, 0.3), (0, -1, 0)],
    ),
    [
      _Fingers(0, 0, [
        (0.078, 0.013, 0.0125),
        (0.111, 0.004, 0.0120),
        (0.124, -0.024, 0.0110),
        (0.110, -0.048, 0.0080),
      ]),
      _Fingers(1, 1, _one, yaw: 2),
      _Fingers(2, 2, _one, yaw: -6),
      _Fingers(3, 3, _one, yaw: -15),
    ],
  ),
  // A cigarette between the first two.
  'smoke': _BlockHand({}, null, [
    _Fingers(0, 0, _one, yaw: 5),
    _Fingers(1, 1, _one),
    _Fingers(2, 3, [
      (0.078, 0.012, 0.0125),
      (0.106, 0.002, 0.0122),
      (0.114, -0.022, 0.0112),
      (0.102, -0.040, 0.0088),
    ]),
  ]),
};

const _claw = [
  (0.078, 0.0125, 0.0135),
  (0.120, 0.011, 0.0130),
  (0.143, -0.024, 0.0095),
];

extension _Ps2BlockHands on Ps2Model {
  void _buildHandShapes() {
    // (What the picture's pieces are painted from: whole ones.)
    handPaint.addAll([
      _handBlock('fist', PAtlas.fist, const {0, 1, 2, 3}),
      _handBlock('palm', PAtlas.palm, const {}),
      _fingerBlock(const _Fingers(0, 3, _straight)),
      _thumbBlock(_thumbUp),
    ]);
    for (final shape in ps2HandShapes) {
      final hand = _blockHands[shape.name];
      if (hand == null) continue;
      final closed = hand.folded.isNotEmpty;
      handSheets[shape.name] = _bothHands([
        _handBlock(
          closed ? 'fist' : 'palm',
          closed ? PAtlas.fist : PAtlas.palm,
          hand.folded,
          spare: hand.spare,
        ),
        for (final g in hand.fingers)
          _fingerBlock(g, lean: shape.name == 'grip' ? swordSlant : 0),
        if (hand.thumb case final thumb?) _thumbBlock(thumb, spare: hand.spare),
      ]);
    }
  }

  // A corner of a block hand.
  int _blockCorner(
    double x,
    double y,
    double z, [
    Map<int, double> weight = const {FJ.handL: 1.0},
  ]) {
    final wrist = _add(_shoulder, _mul(RForm.armAlong, f.upperArm + f.foreArm));
    final k = handScale;
    return _c(
      _add(
        _add(wrist, _mul(RForm.armAlong, x * k)),
        _add(_mul(RForm.armOut, y * k), (0.0, 0.0, z * k * handSlim)),
      ),
      weight,
      arm: 1,
      side: 1,
      hand: true,
    );
  }

  List<PSheet> _bothHands(List<PSheet> left) => [
    ...left,
    for (final s in left)
      PSheet(
        s.name,
        s.rect,
        s.rows,
        s.cols,
        [for (final id in s.ids) _twin(id)],
        s.us,
        s.vs,
        colP: s.colP,
        rowP: s.rowP,
        twin: true,
      )..thin = s.thin,
  ];

  // The hand's block. Its side view, from the wrist over the back of the
  // hand, the knuckles, down the front and back under to the heel of the
  // palm (where a finger is [folded]: round it, a flat thick front, its
  // tip in the palm), set out across the hand, the edges at the little
  // finger's and the thumb's sides taken off.
  PSheet _handBlock(
    String name,
    PRect rect,
    Set<int> folded, {
    bool spare = false,
  }) {
    // (x, y, how wide it is there)
    const closed = <(double, double, double)>[
      (-0.008, 0.015, 0.024), // the wrist (`_wristSize`)
      (0.028, 0.0235, 0.034),
      (0.084, 0.029, 0.045), // the knuckles
      (0.103, 0.014, 0.044),
      (0.104, -0.024, 0.042), // the fingers' flat front
      (0.092, -0.041, 0.040),
      (0.058, -0.043, 0.039), // the fingertips
      (0.048, -0.027, 0.041), // the heel of the palm
      (0.020, -0.022, 0.033),
      (-0.008, -0.015, 0.024),
    ];
    const open = <(double, double, double)>[
      (-0.008, 0.015, 0.024),
      (0.028, 0.0235, 0.034),
      (0.082, 0.026, 0.045),
      (0.092, 0.012, 0.044),
      (0.092, 0.012, 0.044),
      (0.076, -0.004, 0.042),
      (0.076, -0.004, 0.042),
      (0.046, -0.020, 0.041),
      (0.020, -0.022, 0.033),
      (-0.008, -0.015, 0.024),
    ];
    const mid = (0.050, 0.002);
    final cuff = _wristSize, k = handScale;
    final atWrist = _armWeight(_handFrom);
    final grid = <List<int>>[];
    final vs = <double>[], rowP = <double>[];
    // (Down the picture for each place across the hand.)
    double down(double z) => z <= -0.72
        ? 0.13 + (z + 1) / 0.28 * 0.07
        : z >= 0.74
        ? 0.8 + (z - 0.74) / 0.26 * 0.07
        : 0.2 + (z + 0.72) / 1.46 * 0.6;
    void row(
      double z,
      double size,
      int finger, {
      bool step = false,
      double? at,
    }) {
      final side = folded.contains(finger) ? closed : open;
      final r = <int>[];
      for (final (j, corner) in side.indexed) {
        // (The gap's floor straight, under the raised finger.)
        final (x, y, w) = spare && side == open && (j == 3 || j == 4)
            ? open[5]
            : corner;
        // (Corners that are one: a step's two sides where they agree, an
        // open hand's flat front.)
        if (step && closed[j] == open[j]) {
          r.add(grid.last[j]);
        } else if (j > 0 && side[j] == side[j - 1] ||
            spare && side == open && j == 5) {
          r.add(r.last);
        } else if (j == 0 || j == side.length - 1) {
          // (On the arm's own last corners, its sides one corner each.)
          final up = z.abs() == 1 ? 0.0 : (j == 0 ? 1.01 : -1.01);
          r.add(
            _blockCorner(
              _handStart / k,
              up * cuff.out / k,
              (z * 1.01 * cuff.z + cuff.zc) / k / handSlim,
              atWrist,
            ),
          );
        } else {
          r.add(
            _blockCorner(
              mid.$1 + (x - mid.$1) * size,
              mid.$2 + (y - mid.$2) * size,
              z * w,
            ),
          );
        }
      }
      grid.add([...r, r.first]);
      // (Not from the dark line between two fingers, at a step.)
      vs.add(down(at ?? z));
      rowP.add(at ?? z);
    }

    // The same corners again, elsewhere in the picture.
    void again(double v) {
      grid.add(grid.last);
      vs.add(v);
      rowP.add(rowP.last);
    }

    void point(double z, double v, double p) {
      final id = _blockCorner(mid.$1, mid.$2, z);
      grid.add([for (var j = 0; j <= closed.length; j++) id]);
      vs.add(v);
      rowP.add(p);
    }

    point(-0.044, 0, -1.3);
    row(-1, 0.86, 3);
    row(-0.72, 1, 3);
    for (final (z, a) in const [(-0.5, 3), (0.0, 2), (0.5, 1)]) {
      // (A step between a folded finger and one that is not.)
      if (folded.contains(a) == folded.contains(a - 1)) continue;
      // (The folded fingers' side is painted as the fist's own ends are.)
      final up = folded.contains(a);
      row(z, 1, a, at: z + (up ? -0.2 : 0.2));
      again(up ? 0.87 : 0.065);
      row(z, 1, a - 1, step: true);
      vs.last = up ? 0.935 : 0.13;
      again(down(z + (up ? -0.2 : 0.2)));
    }
    row(0.74, 1, 0);
    row(1, 0.88, 0);
    point(0.045, 1, 1.3);
    // How far round each corner is, so the picture is spread evenly.
    final round = <double>[0];
    for (var j = 1; j <= closed.length; j++) {
      final a = closed[j - 1], b = closed[j % closed.length];
      round.add(
        round.last +
            math.max(
              0.012,
              math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2)),
            ),
      );
    }
    return PSheet(
      name,
      rect,
      grid.length,
      closed.length + 1,
      [for (final r in grid) ...r],
      [for (final r in round) r / round.last],
      vs,
      colP: [for (var j = 0; j <= closed.length; j++) j.toDouble()],
      rowP: rowP,
    )..thin = spare ? (tris) => _spareBlock(tris, grid) : null;
  }

  // The triangles of a hand's block (its corners [grid]) without the wrist's
  // end, shut in by the arm, and without the corners along the straight
  // edges of the wrist between its two outer rows.
  static List<int> _spareBlock(List<int> tris, List<List<int>> grid) {
    final cols = grid.first.length, last = grid.length - 3;
    int to(int c) {
      final i = c ~/ cols, j = c % cols;
      return (j == 0 || j == cols - 2) && i > 2 && i < last
          ? last * cols + j
          : c;
    }

    int id(int c) => grid[c ~/ cols][c % cols];
    return [
      for (var t = 0; t < tris.length; t += 3)
        // (A triangle's first corner is its square's.)
        if (tris[t] % cols != cols - 2)
          if ([for (var k = 0; k < 3; k++) to(tris[t + k])] case final c
              when {for (final v in c) id(v)}.length == 3)
            ...c,
    ];
  }

  // Fingers side by side: a thick square block along its path, its back,
  // its little finger's side, its palm side and its thumb's side each a
  // strip of the picture (fingers that are not all four take their own
  // part of the back's and the palm's).
  PSheet _fingerBlock(_Fingers g, {double lean = 0}) {
    final z1 = 0.045 * (1 - g.first / 2), z0 = 0.045 * (1 - (g.last + 1) / 2);
    final zc = (z0 + z1) / 2;
    final all = g.last - g.first == 3;
    final cy = math.cos(g.yaw * math.pi / 180);
    final sy = math.sin(g.yaw * math.pi / 180);
    final slant = math.tan(lean);
    final x0 = g.path.first.$1;
    final grid = <List<int>>[];
    final far = <double>[0];
    int corner(double x, double y, double z, double leans) {
      final dx = x - x0, dz = z - zc;
      return _blockCorner(
        x0 + dx * cy - dz * sy + z * handSlim * slant * leans,
        y,
        zc + dx * sy + dz * cy,
      );
    }

    final n = g.path.length;
    for (var i = 0; i < n; i++) {
      final (x, y, t) = g.path[i];
      if (i > 0) {
        final (px, py, _) = g.path[i - 1];
        far.add(
          far.last + math.sqrt(math.pow(x - px, 2) + math.pow(y - py, 2)),
        );
      }
      // (Out of the finger's back here.)
      final a = g.path[math.max(i - 1, 0)], b = g.path[math.min(i + 1, n - 1)];
      final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
      final l = math.sqrt(dx * dx + dy * dy);
      final ox = -dy / l * t, oy = dx / l * t;
      final half =
          (z1 - z0) / 2 * (all ? const [0.99, 0.97, 0.9, 0.7][i] : 0.96) -
          (all || i < n - 1 ? 0 : 0.0012);
      // (A bar in the hand leans: the fingers round it with it.)
      final leans = lean == 0 ? 0.0 : const [0.0, 0.35, 1.0, 1.0][i];
      final c = [
        corner(x + ox, y + oy, zc + half, leans),
        corner(x + ox, y + oy, zc - half, leans),
        corner(x - ox, y - oy, zc - half, leans),
        corner(x - ox, y - oy, zc + half, leans),
      ];
      grid.add([c[0], c[1], c[1], c[2], c[2], c[3], c[3], c[0]]);
    }
    // The tip, a blunt point (all four: the middle ones the longest).
    final blunt = all ? 1.1 : 0.7;
    final (lx, ly, lt) = g.path.last;
    final (bx, by, _) = g.path[n - 2];
    final l = math.sqrt(math.pow(lx - bx, 2) + math.pow(ly - by, 2));
    final tip = corner(
      lx + (lx - bx) / l * lt * blunt,
      ly + (ly - by) / l * lt * blunt,
      zc,
      1,
    );
    grid.add([for (var j = 0; j < 8; j++) tip]);
    far.add(far.last + lt * blunt);
    final i0 = g.first.toDouble(), i1 = g.last + 1.0;
    return PSheet(
      'fingers',
      PAtlas.fingers,
      grid.length,
      8,
      [for (final r in grid) ...r],
      [
        0.4 * i0 / 4,
        0.4 * i1 / 4,
        0.41,
        0.49,
        0.5 + 0.4 * (4 - i1) / 4,
        0.5 + 0.4 * (4 - i0) / 4,
        0.91,
        1,
      ],
      [for (final d in far) d / far.last],
      colP: [i0, i1, 4.5, 5.5, 6 + 4 - i1, 6 + 4 - i0, 10.5, 11.5],
      rowP: [for (final d in far) d / far.last],
    );
  }

  // A thumb: a short thick block with its corners taken off.
  PSheet _thumbBlock(_Thumb th, {bool spare = false}) {
    final p = th.path;
    final grid = <List<int>>[];
    for (var i = 0; i < p.length; i++) {
      final (x, y, z, w, d) = p[i];
      final a = p[math.max(i - 1, 0)], b = p[math.min(i + 1, p.length - 1)];
      final t = _unit((b.$1 - a.$1, b.$2 - a.$2, b.$3 - a.$3));
      // (Its nail's side, square to it.)
      final o = th.out[i];
      final n = _unit(_sub(o, _mul(t, _dot(o, t))));
      final s = _cross(t, n);
      final r = [
        for (final (u, v) in const [
          (-0.8, -1.0),
          (-1.0, 0.5),
          (-0.45, 1.0),
          (0.45, 1.0),
          (1.0, 0.5),
          (0.8, -1.0),
        ])
          () {
            final q = _add((x, y, z), _add(_mul(s, u * w), _mul(n, v * d)));
            return _blockCorner(q.$1, q.$2, q.$3);
          }(),
      ];
      grid.add([...r, r.first]);
    }
    final e = p.last, b = p[p.length - 2];
    final t = _unit((e.$1 - b.$1, e.$2 - b.$2, e.$3 - b.$3));
    final q = _add((e.$1, e.$2, e.$3), _mul(t, 0.005));
    final tip = _blockCorner(q.$1, q.$2, q.$3);
    grid.add([for (var j = 0; j < 7; j++) tip]);
    return PSheet(
        'thumb',
        PAtlas.thumb,
        grid.length,
        7,
        [for (final r in grid) ...r],
        const [0, 0.2, 0.36, 0.54, 0.7, 0.9, 1],
        const [0, 0.38, 0.76, 0.95, 1],
        colP: const [0, 1, 2, 3, 4, 5, 6],
        rowP: const [0, 1, 2, 3, 3.3],
      )
      ..thin = !spare
          ? null
          // (Without the one at its root that is all inside the fist.)
          : (tris) => [
              for (var t = 0; t < tris.length; t += 3)
                if (tris[t] != 5 || (tris[t + 1] != 6 && tris[t + 2] != 6))
                  for (var k = 0; k < 3; k++) tris[t + k],
            ];
  }
}
