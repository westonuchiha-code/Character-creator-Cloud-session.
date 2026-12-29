part of 'body.dart';

// The hand set: every shape a hand can take, each a low-poly mitt (palm
// and fingers one block, at most a thumb nub) for what the hand is doing.
// The open mitt, the fist and the cup are built in body.dart; the rest
// here. A few optional gesture hands ([HandShape.optional]) have a finger
// or two; nothing in the suite uses them, and a game can leave them out.
//
// Built hanging straight down from the wrist, for the left hand: the palm
// toward -x (the body), the back of the hand +x, the thumb's side +z; the
// right hand is its mirror.

/// How a hand is built.
///
/// The standard set, all mitts:
/// * [open]: the flat mitt, its tips curled a little.
/// * [fist]: closed tight round [fistGrip] (swords and anything else held
///   tight, a punch).
/// * [cup]: the finger block bent round into a C, the palm side left open,
///   so what it holds (a vape wand) lies in the C in view ([cupInside]).
/// * [relaxed]: slightly curled, for idling and walking.
/// * [flat]: the palm pressed flat on a surface (its palm is one plane).
/// * [grip]: closed round a bar (a steering wheel, a handlebar, a bat, a
///   rail) that runs through [fistGrip], open right through.
/// * [pinch]: the tip of the mitt closed on a thumb nub with a thin thing
///   (a cigarette, a card, a pen) between them.
/// * [grab]: a claw: the block spread and hooked hard, for swiping.
/// * [clasped]: one half of two hands together: its palm side is one
///   plane, on which the other hand (the same shape, its mirror) meets it.
/// * [chop]: a stiff flat blade.
///
/// Gesture hands, [optional]: [point], [peace], [fingerGun], [thumbsUp],
/// [middle] (the middle finger); and [trigger], a fist round a gun's grip,
/// the first finger on its trigger.
enum HandShape {
  open,
  fist,
  cup,
  relaxed,
  flat,
  grip,
  pinch,
  grab,
  clasped,
  chop,
  point(optional: true),
  peace(optional: true),
  fingerGun(optional: true),
  thumbsUp(optional: true),
  middle(optional: true),
  trigger(optional: true);

  const HandShape({this.optional = false});

  /// A gesture hand beside the standard set: a game can leave it out.
  final bool optional;

  /// The cup hand's old name.
  static const claw = cup;

  /// Names shapes used to have, and what they are now (the waving hand
  /// with separate fingers is gone: a mitt waves).
  static const oldNames = {'claw': cup, 'wave': open};

  /// The shape called [name], by the name it has or had ([oldNames]); any
  /// other name is the [open] mitt.
  static HandShape named(String? name) =>
      values.asNameMap()[name] ?? oldNames[name] ?? open;
}

/// The bar a [HandShape.grip] is closed round: its radius for a hand
/// [handW] wide (1.6 cm for Juno's).
double gripBar(double handW) => handW * 0.152;

/// The gap a [HandShape.pinch] leaves between its tip and its thumb
/// (metres, the same for every hand, as the things it holds are): a
/// cigarette or a pen is held tight in it.
const pinchGap = 0.006;

/// How far a [HandShape.clasped] or [HandShape.flat] hand's palm plane
/// stands off the middle of the wrist, for a hand [handW] wide: two
/// clasped hands meet with their wrists twice this apart.
double palmPlane(double handW) => handW * 0.216;

/// The middle of what a [HandShape.pinch] on [side] holds (bind pose, as
/// [fistGrip] says for a fist), and the way from its finger tip to its
/// thumb: a thin thing lies across that way in the [pinchGap].
({Vector3 at, Vector3 up}) pinchHold(FacetSpec s, double side) {
  final set = _HandSet(FacetBuilder(Tex.page.toDouble()), s, side);
  final h = set._pinchHold(set._pinchRings.last);
  final at = set.wrist + h.at;
  return (
    at: Vector3(at.x * side, at.y, at.z),
    up: Vector3(h.up.x * side, h.up.y, h.up.z),
  );
}

/// Builds a [HandShape.relaxed] hand on [side] (1 the left, -1 the right).
void buildRelaxedHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._relaxed();

/// Builds a [HandShape.flat] hand on [side] (1 the left, -1 the right).
void buildFlatHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._flat();

/// Builds a [HandShape.grip] hand on [side] (1 the left, -1 the right).
void buildGripHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._grip();

/// Builds a [HandShape.pinch] hand on [side] (1 the left, -1 the right).
void buildPinchHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._pinch();

/// Builds a [HandShape.grab] hand on [side] (1 the left, -1 the right).
void buildGrabHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._grab();

/// Builds a [HandShape.clasped] hand on [side] (1 the left, -1 the right).
void buildClaspedHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._clasped();

/// Builds a [HandShape.chop] hand on [side] (1 the left, -1 the right).
void buildChopHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._chop();

/// Builds a [HandShape.point] hand on [side] (1 the left, -1 the right).
void buildPointHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._gesture(from: 3);

/// Builds a [HandShape.middle] hand on [side] (1 the left, -1 the right).
void buildMiddleHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._gesture(from: 2, to: 3, thumb: true);

/// Builds a [HandShape.peace] hand on [side] (1 the left, -1 the right).
void buildPeaceHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._gesture(from: 2, fan: 0.8);

/// Builds a [HandShape.fingerGun] hand on [side] (1 the left, -1 the right).
void buildFingerGunHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._gesture(from: 2, thumb: true);

/// Builds a [HandShape.thumbsUp] hand on [side] (1 the left, -1 the right).
void buildThumbsUpHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._gesture(from: 4, thumb: true);

/// Builds a [HandShape.trigger] hand on [side] (1 the left, -1 the right).
void buildTriggerHand(FacetBuilder b, FacetSpec s, double side) =>
    _HandSet(b, s, side)._gesture(from: 3, hooked: true);

/// One ring of a mitt: its middle ([x], [y]: from the wrist, +x the back
/// of the hand), how far it is turned toward the palm ([turn], degrees),
/// its half width across the hand ([half]) and half thickness ([thick]),
/// how far its middle is toward the thumb's side ([z]), and its place down
/// the hand's picture ([v]).
typedef _HandRing = ({
  double x,
  double y,
  double turn,
  double half,
  double thick,
  double z,
  double v,
});

class _HandSet {
  _HandSet(this.b, this.s, this.side)
    : wrist = Vector3(s.shoulderX, s.shoulderY - s.upperArm - s.foreArm, 0),
      len = s.handLen,
      hw = s.handW / 2,
      th = s.handW * 0.24;

  final FacetBuilder b;
  final FacetSpec s;
  final double side;
  final Vector3 wrist;

  /// The hand's length, half its width, and the open mitt's half thickness.
  final double len, hw, th;

  final _across = <int, double>{}, _along = <int, double>{};

  /// The mitt's picture: across is front to back, down the hand by ring;
  /// a face toward the body has the palm's.
  (double, double) _tx(int i, {bool palm = false}) =>
      (palm ? Tex.palm : Tex.hand).at(
        (_across[i] ?? (b.pos(i).z + hw * 1.3) / (hw * 2.6))
            .clamp(0.0, 1.0)
            .toDouble(),
        _along[i]!.clamp(0.0, 1.0).toDouble(),
      );

  /// Closes [rings] (four corners each: palm back, back back, back front,
  /// palm front) into a tube, its far end capped.
  void _tube(List<List<int>> rings, {bool cap = true}) {
    Vector3 middle(List<int> r) =>
        r.fold(Vector3.zero(), (a, i) => a + b.pos(i)) * 0.25;
    for (var j = 0; j + 1 < rings.length; j++) {
      final inside = (middle(rings[j]) + middle(rings[j + 1])) * 0.5;
      for (var k = 0; k < 4; k++) {
        final q = [
          rings[j][k],
          rings[j][(k + 1) % 4],
          rings[j + 1][(k + 1) % 4],
          rings[j + 1][k],
        ];
        b.polyFacing(q, [for (final i in q) _tx(i, palm: k == 3)], inside);
      }
    }
    if (cap) {
      b.polyFacing(rings.last, [
        for (final i in rings.last) _tx(i),
      ], middle(rings[rings.length - 2]));
    }
  }

  /// A mitt through [rings]; every ring after the wrist's leans by [slant]
  /// (metres down the hand for a metre toward the thumb's side).
  List<List<int>> _mitt(
    List<_HandRing> rings, {
    double slant = 0,
    bool cap = true,
  }) {
    const deg = math.pi / 180;
    final out = <List<int>>[];
    for (final (j, r) in rings.indexed) {
      final c = wrist + Vector3(r.x, r.y, r.z);
      final o =
          Vector3(math.cos(r.turn * deg), -math.sin(r.turn * deg), 0) * r.thick;
      Vector3 at(double x, double z) => Vector3(
        c.x + o.x * x,
        c.y + o.y * x - (j == 0 ? 0 : slant * (r.z + z * r.half)),
        c.z + z * r.half,
      );
      final idx = _ring(
        b,
        [at(-1, -1), at(1, -1), at(1, 1), at(-1, 1)],
        r.v == 0 ? wristShare : const Wt(FJ.handL),
        side: side,
      );
      for (final i in idx) {
        _along[i] = r.v;
      }
      out.add(idx);
    }
    _tube(out, cap: cap);
    return out;
  }

  _HandRing get _wristRing =>
      (x: 0, y: 0, turn: 0, half: hw * 0.62, thick: th * 0.9, z: 0, v: 0);

  /// The rings of a mitt bent down its length, from the wrist: each
  /// stretch as far as [bones] say (part of the hand's length), turned that
  /// many degrees toward the palm, with the width and thickness its end
  /// has (parts of the open mitt's), and how far toward the thumb's side.
  List<_HandRing> _bent(
    List<(double, double, double, double, double)> bones, {
    List<double> v = const [0.5, 0.82, 1],
  }) {
    const deg = math.pi / 180;
    final rings = [_wristRing];
    var x = 0.0, y = 0.0;
    for (final (j, (reach, bend, half, thick, z)) in bones.indexed) {
      x -= math.sin(bend * deg) * reach * len;
      y -= math.cos(bend * deg) * reach * len;
      final next = j + 1 < bones.length ? bones[j + 1].$2 : bend;
      rings.add((
        x: x,
        y: y,
        turn: (bend + next) / 2,
        half: hw * half,
        thick: th * thick,
        z: hw * z,
        v: v[j],
      ));
    }
    return rings;
  }

  /// The rings of a hand whose palm side is one plane ([palmPlane]):
  /// (down the hand, half width, half thickness), parts as [_bent]'s.
  List<_HandRing> _planed(
    List<(double, double, double)> levels, {
    List<double> v = const [0.5, 0.82, 1],
  }) => [
    _wristRing,
    for (final (j, (drop, half, thick)) in levels.indexed)
      (
        x: th * thick - palmPlane(s.handW),
        y: -drop * len,
        turn: 0,
        half: hw * half,
        thick: th * thick,
        z: 0,
        v: v[j],
      ),
  ];

  /// A nub (a thumb) from [from] to [to] (from the wrist), [half] thick
  /// either way at its root and [end] of that at its tip; its flats turned
  /// to [flat].
  void _nub(Vector3 from, Vector3 to, double half, double end, Vector3 flat) {
    final along = (to - from).normalized();
    final u = (flat - along * flat.dot(along)).normalized();
    final w = along.cross(u);
    final rings = <List<int>>[];
    for (final (t, at, r) in [(0.0, from, half), (1.0, to, half * end)]) {
      final c = wrist + at;
      final idx = _ring(
        b,
        [
          c - u * r - w * r,
          c + u * r - w * r,
          c + u * r + w * r,
          c - u * r + w * r,
        ],
        const Wt(FJ.handL),
        side: side,
      );
      for (final (k, i) in idx.indexed) {
        // (the picture's plain skin, between the knuckles)
        _across[i] = k == 1 || k == 2 ? 0.47 : 0.37;
        _along[i] = 0.12 + 0.3 * t;
      }
      rings.add(idx);
    }
    _tube(rings);
  }

  /// Slightly curled.
  void _relaxed() {
    _mitt(
      _bent(const [
        (0.47, -3, 1.06, 1.05, 0),
        (0.29, 20, 0.99, 0.92, 0),
        (0.22, 46, 0.76, 0.66, 0),
      ]),
    );
  }

  /// The palm on one plane ([palmPlane]), the thumb out along it.
  void _flat() {
    _mitt(
      _planed(const [(0.42, 1.14, 0.92), (0.8, 1.2, 0.7), (1.02, 1.0, 0.46)]),
    );
    // (the thumb out along the surface)
    final r = th * 0.66, x = r - palmPlane(s.handW);
    _nub(
      Vector3(x, -0.2 * len, hw * 0.5),
      Vector3(x - r * 0.42, -0.5 * len, hw * 1.66),
      r,
      0.58,
      Vector3(1, 0, 0),
    );
  }

  /// A claw: spread, its far joints hooked hard.
  void _grab() {
    _mitt(
      _bent(
        const [
          (0.38, -20, 1.12, 1.05, 0),
          (0.3, 12, 1.36, 0.95, 0),
          (0.24, 76, 1.4, 0.72, 0),
          (0.26, 134, 1.12, 0.2, 0),
        ],
        v: const [0.45, 0.7, 0.86, 1],
      ),
    );
  }

  /// A stiff blade: straight, square edged, its thumb tucked along the
  /// palm's front edge.
  void _chop() {
    const levels = [(0.42, 0.98, 0.86), (0.8, 0.96, 0.74), (1.04, 0.86, 0.6)];
    _mitt([
      _wristRing,
      for (final (j, (drop, half, thick)) in levels.indexed)
        (
          x: 0,
          y: -drop * len,
          turn: 0,
          half: hw * half,
          thick: th * thick,
          z: 0,
          v: const [0.5, 0.82, 1.0][j],
        ),
    ]);
    final r = th * 0.42;
    _nub(
      Vector3(-th * 0.86 - r * 0.75, -0.2 * len, hw * 0.42),
      Vector3(-th * 0.8 - r * 0.6, -0.6 * len, hw * 0.62),
      r,
      0.72,
      Vector3(1, 0, 0),
    );
  }

  /// Closed round a bar through [fistGrip] ([gripBar]), leaning as a held
  /// thing leans there: the fingers go round it from the knuckles, the
  /// thumb over it from the other side.
  void _grip() {
    final r = gripBar(s.handW), t = th * 0.62;
    final gx = -th, gy = -0.56 * len, gz = 0.003;
    final path = r + t;
    const deg = math.pi / 180;
    // (its corners stand off the bar: the flats between them touch it)
    _HandRing round(double at, double half, double thick, double v) {
      final reach = (r + th * thick) / math.cos(33 * deg);
      return (
        x: gx + math.cos(at * deg) * reach,
        y: gy + math.sin(at * deg) * reach,
        turn: -at,
        half: hw * half,
        thick: th * thick / math.cos(33 * deg),
        z: 0,
        v: v,
      );
    }

    final slant = math.tan(swordSlant);
    _mitt([
      _wristRing,
      round(38, 1.08, 0.7, 0.42),
      round(-28, 1.1, 0.64, 0.6),
      round(-94, 1.06, 0.6, 0.78),
      round(-160, 1.0, 0.56, 0.9),
      round(-206, 0.92, 0.46, 1),
    ], slant: slant);
    // The thumb: from the palm's front, over the bar, onto the fingers.
    Vector3 at(double a, double k, double z) => Vector3(
      gx + math.cos(a * deg) * k,
      gy + gz + math.sin(a * deg) * k - slant * z,
      z,
    );
    _nub(
      at(58, path * 1.46, hw * 0.56),
      at(150, path * 1.42, hw * 0.7),
      th * 0.6,
      0.74,
      Vector3(0, 0, 1),
    );
  }

  List<_HandRing> get _pinchRings => _bent(const [
    (0.44, -6, 1.06, 1.02, 0),
    (0.3, 42, 0.86, 0.86, 0.16),
    (0.24, 84, 0.42, 0.5, 0.42),
  ]);

  /// The block bent over to a narrow tip at the thumb's side, the thumb
  /// nub up against it, [pinchGap] between them.
  void _pinch() {
    final rings = _pinchRings;
    _mitt(rings);
    // (out of the tip's palm face)
    final (:at, :up) = _pinchHold(rings.last);
    final r = th * 0.6, end = 0.78;
    // (the edge of its end nearest the tip comes to the gap's far side)
    final root = Vector3(-th * 0.7, -0.2 * len, hw * 0.44);
    final along = (at - root).normalized();
    final out = (up - along * up.dot(along)).normalized();
    final face = at + up * (pinchGap / 2) + out * (r * end);
    _nub(root, face, r, end, up);
  }

  /// The middle of what the pinch holds (from the wrist), and the way from
  /// its [tip] to its thumb.
  ({Vector3 at, Vector3 up}) _pinchHold(_HandRing tip) {
    final a = tip.turn * math.pi / 180;
    final up = Vector3(-math.cos(a), math.sin(a), 0);
    final back = Vector3(math.sin(a), math.cos(a), 0);
    return (
      at:
          Vector3(tip.x, tip.y, tip.z) +
          up * (tip.thick + pinchGap / 2) +
          back * (th * 0.08),
      up: up,
    );
  }

  /// Half of two hands together: the palm side one plane, the fingers
  /// folded down against it, the thumb nub along the top.
  void _clasped() {
    _mitt(
      _planed(
        const [(0.36, 1.06, 1.15), (0.62, 1.08, 1.3), (0.8, 0.86, 0.86)],
        v: const [0.45, 0.72, 1],
      ),
    );
    final r = th * 0.46, plane = palmPlane(s.handW);
    _nub(
      Vector3(r - plane, -0.22 * len, hw * 0.72 + r * 0.6),
      Vector3(r * 0.8 - plane, -0.62 * len, hw * 1.08 + r * 0.55),
      r,
      0.8,
      Vector3(1, 0, 0),
    );
  }

  /// A gesture hand: the fingers from the [from]th on (0 the little
  /// finger, 3 the first), up to before the [to]th, straight, fanned apart
  /// by [fan] (a block of them when 0), the rest folded to the palm; with a
  /// [thumb] standing up. [hooked]: the straight finger bent at its end,
  /// over to the palm's side (round a trigger).
  void _gesture({
    required int from,
    int to = 4,
    double fan = 0,
    bool thumb = false,
    bool hooked = false,
  }) {
    const knuckle = 0.4;
    const w = Wt(FJ.handL);
    final wide = hw * 1.06, pitch = wide / 2;
    double edge(int n) => -wide + pitch * n;
    // A box ring between z0 and z1 (turned [turn] degrees to the palm).
    List<int> box(
      double z0,
      double z1,
      double x,
      double thick,
      double drop, [
      double turn = 0,
    ]) {
      final ox = thick * math.cos(turn * math.pi / 180);
      final oy = -thick * math.sin(turn * math.pi / 180);
      final y = wrist.y - drop * len;
      final idx = _ring(
        b,
        [
          Vector3(wrist.x + x - ox, y - oy, z0),
          Vector3(wrist.x + x + ox, y + oy, z0),
          Vector3(wrist.x + x + ox, y + oy, z1),
          Vector3(wrist.x + x - ox, y - oy, z1),
        ],
        drop == 0 ? wristShare : w,
        side: side,
      );
      for (final i in idx) {
        _along[i] = drop;
      }
      return idx;
    }

    // (Their roots start just inside the palm: no crack between.)
    List<int> root(double z0, double z1, double x, double thick) => box(
      math.max(z0, -wide * 0.96),
      math.min(z1, wide * 0.96),
      x,
      thick,
      knuckle - 0.03,
    );

    final palm = [
      box(-hw * 0.62, hw * 0.62, 0, th * 0.9, 0),
      box(-wide, wide, -th * 0.2, th * 1.2, knuckle),
    ];
    _tube(palm);
    // The folded ones, on the little finger's side and on the thumb's.
    for (final (a, z) in [(0, from), (to, 4)]) {
      if (a >= z) continue;
      // (close up to a finger that stands between them)
      final gap = to < 4 ? 0.0 : hw * 0.02;
      final z0 = edge(a) + (a > 0 ? gap : 0);
      final z1 = edge(z) - (z < 4 ? gap : 0);
      _tube([
        root(z0, z1, -th * 0.2, th * 1.14),
        box(z0, z1, -th * 0.75, th * 1.8, 0.72),
        box(
          z0 + (a > 0 ? 0 : hw * 0.12),
          z1 - (z < 4 ? 0 : hw * 0.12),
          -th * 0.75,
          th * 1.45,
          0.84,
        ),
      ]);
    }
    // The straight fingers: each its stripe of the picture, or one block.
    final each = fan > 0 || to - from == 1;
    for (var n = from; n < to; n += each ? 1 : to - from) {
      final z0 = edge(n) + (to < 4 ? 0 : hw * 0.02);
      final z1 = edge(each ? n + 1 : to);
      final lean = fan * hw * (n - from);
      final rings = [
        for (final (drop, thick, x, turn)
            in hooked
                ? const [
                    (knuckle - 0.03, 0.78, 0.2, 0.0),
                    (0.76, 0.72, 0.2, 0.0),
                    (0.9, 0.62, -0.05, 35.0),
                    (0.95, 0.45, -0.8, 75.0),
                  ]
                : const [
                    (knuckle - 0.03, 0.78, 0.2, 0.0),
                    (1.0, 0.72, 0.2, 0.0),
                    (1.12, 0.5, 0.2, 0.0),
                  ])
          () {
            final t = math.max(0.0, (drop - knuckle) / (1.12 - knuckle));
            final in_ = drop > 1.05 ? hw * 0.08 : 0.0;
            // (the middle finger, on its own, is the longest)
            final reach = to < 4 && drop > knuckle ? drop * 1.18 : drop;
            return box(
              z0 + lean * t + in_,
              z1 + lean * t - in_,
              th * x,
              th * thick,
              hooked ? drop : reach,
              turn,
            );
          }(),
      ];
      for (final r in rings) {
        for (final (k, i) in r.indexed) {
          final lo = 0.1 + 0.2 * n, hi = lo + (each ? 0.2 : 0.4);
          _across[i] = k < 2 ? lo : hi;
        }
      }
      if (to < 4) {
        // (between two others: the picture's plain skin, as the thumb,
        // not the dark lines beside a finger)
        for (final (j, r) in rings.indexed) {
          for (final (k, i) in r.indexed) {
            _across[i] = k == 1 || k == 2 ? 0.47 : 0.37;
            _along[i] = 0.12 + 0.15 * j;
          }
        }
      }
      _tube(rings);
    }
    if (thumb) {
      // (short and stout, hitched a little back toward the wrist: a
      // thumb, not a fifth finger)
      final r = th * 0.86;
      _nub(
        Vector3(-th * 0.3, -0.31 * len, hw * 0.5),
        Vector3(-th * 0.1, -0.2 * len, hw * 1.0 + 0.27 * len),
        r,
        0.62,
        Vector3(1, 0, 0),
      );
    }
  }
}

/// How far what is held at [fistGrip] leans toward the finger tips on the
/// thumb's side (radians; weapons.dart's `swordSeat`).
const swordSlant = 20 * math.pi / 180;
