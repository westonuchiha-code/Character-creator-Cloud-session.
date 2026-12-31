// Climbing and ledges, the world moves that hang off the hands:
//
//  * grabbing a ledge from a jump: the hands come up and catch its edge,
//    the body comes up on bent arms, swings in under it and settles;
//  * hanging from a ledge: straight arms, the body below it, the legs
//    dangling, a slow sway and a look about (it starts and ends where
//    'ledgeClimbUp' starts, so a game goes on with that);
//  * shimmying left or right along it: the lead hand reaches out along
//    the edge, the body swings over, the other hand closes in; the
//    hands slide back along the edge as the root goes on sideways;
//  * letting go: the fists open, the body drops, the arms go up and out
//    as in 'fall' (a game goes on with 'fall' and 'land');
//  * climbing a rope: hanging off long arms, the knees drawn up, the
//    rope pinched between the feet; the legs stand up on it as the arms
//    pull, then the hands go up it one after the other;
//  * climbing a wall or vines: a hand and the other foot up together,
//    the toes against the wall, the hips over the foot that holds.
//
// The poses are written for the base figure (moves_remix.dart's metres:
// the Small frame), then the hands and feet that hold something are put
// on it on every figure (fitClimb, from buildClip): the fists on the
// ledge's edge, round the rope or on the wall's holds, the toes on the
// wall, the insteps round the rope. Each figure's ledge, rope or wall is
// where its own arms reach from its own shoulders (scaled by its arms'
// length), so the hands grip the same line on every body; the numbers a
// game needs (where the grip is, how fast the root goes) are in the
// clip's extras (glb_moves.dart: climbExtras).
part of 'moves_remix.dart';

/// The climbing moves' ids, in the order the Moves page lists them.
const climbIds = [
  'ledgeGrab', 'ledgeHang', 'ledgeShimmyLeft', 'ledgeShimmyRight', //
  'ledgeDrop', 'ropeClimb', 'wallClimb',
];

// ------------------------------------------------------- the base figure

/// A ledge's edge (base figure, metres from the root): its top and how
/// far ahead its face is (where 'ledgeClimbUp' grips it).
const _edgeY = 1.70, _edgeZ = 0.30;

/// A rope's line (x = 0) and a wall's face, metres ahead of the root.
const _ropeZ = 0.20, _wallZ = 0.30;

/// From the wrist to the middle of a closed fist (base figure).
const _fistIn = 0.05;

/// The base figure's arm and leg (shoulder to wrist, hip to ankle).
const _armLen = _upperArm + _foreArm, _legLen = _thigh + _shin;

/// One key of a climbing move (base figure): the pose, the hips and the
/// lean the arms were solved from, and what each hand and foot holds:
/// the point it grips (a fist's middle, a foot's toe tip or instep) and
/// how far it is put there (0: as posed, 1: on it).
typedef _Climb = ({
  Pose pose,
  _V hips,
  double sp,
  double cp,
  Map<String, (_V, double)> holds,
});

/// The way a gripping hand points (from the wrist to the knuckles) and
/// the way its palm faces, on a ledge's edge, round a rope or on a wall;
/// [side] +1 for the left hand.
(Vector3, Vector3) _handFace(String kind, double side) => switch (kind) {
  'ledge' => (_n(0, -0.4, 1), _n(0, -1, -0.4)),
  // (up along the fore arm as much as ahead: the wrist nearly straight)
  'rope' => (_n(-side * 0.34, 0.75, 0.75), _n(-side, 0, -0.45)),
  'bar' => (_n(0, 1, 0.15), _n(0, -0.15, 1)),
  _ => (_n(0, 1, 0.5), _n(0, -0.5, 1)),
};

/// The way a holding foot's toes point and its sole faces: against a
/// wall, or turned in to pinch a rope.
(Vector3, Vector3) _footFace(String kind, double side) => switch (kind) {
  'rope' => (_n(-side * 0.25, -0.35, 1), _n(0, -1, -0.35)),
  _ => (_n(0, -0.3, 1), _n(0, -1, -0.3)),
};

/// The way the elbow of an arm holding a rope or a wall points: down and
/// out beside the body, never across it.
Vector3? _elbowWay(String kind, String limb, double side) =>
    !limb.startsWith('hand')
    ? null
    : switch (kind) {
        'rope' => _n(side * 0.75, -1, 0.1),
        'wall' => _n(side * 0.3, -1, 0),
        'bar' => _n(side, 0, 0.4),
        _ => null,
      };

/// Where a hand or foot holds from its joint, the figure at rest (base
/// figure; a figure's own: times its hand's or foot's size): a fist's
/// middle, a foot's toe tip (a wall) or the inside of its arch (a rope).
Vector3 _holdAtRest(String kind, String limb, double side) =>
    limb.startsWith('hand')
    ? Vector3(0, -_fistIn, 0)
    : kind == 'rope'
    ? Vector3(-side * 0.045, -0.06, 0.11)
    : Vector3(0, -0.075, 0.275);

/// [v] turned by [q] (as the engine's matrices turn it).
Vector3 _turnBy(Quaternion q, Vector3 v) =>
    q.asRotationMatrix().transform(v.clone());

Vector3 _n(double x, double y, double z) => Vector3(x, y, z)..normalize();

/// The turn from how a hand (or foot) is at rest to how it faces.
Quaternion _faceTurn(String limb, double side, (Vector3, Vector3) face) {
  final hand = limb.startsWith('hand');
  // At rest a hand hangs, its palm in; a foot points ahead, its sole down.
  final (restA, restB) = hand
      ? (Vector3(0, -1, 0), Vector3(-side, 0, 0))
      : (Vector3(0, 0, 1), Vector3(0, -1, 0));
  return _fromFrames(restA, restB, face.$1, face.$2);
}

/// The turn that takes [a] to [c] and [b] to [d] (each pair square).
Quaternion _fromFrames(Vector3 a, Vector3 b, Vector3 c, Vector3 d) {
  Matrix4 m(Vector3 x, Vector3 y) {
    final bx = (y - x * y.dot(x))..normalize();
    final z = x.cross(bx);
    return Matrix4(
      x.x,
      x.y,
      x.z,
      0,
      bx.x,
      bx.y,
      bx.z,
      0,
      z.x,
      z.y,
      z.z,
      0,
      0,
      0,
      0,
      1,
    );
  }

  final from = m(a.normalized(), b), to = m(c.normalized(), d);
  return Quaternion.fromRotation(to.multiplied(from.transposed()).getRotation())
    ..normalize();
}

_V _v(Vector3 v) => (v.x, v.y, v.z);
Vector3 _w(_V v) => Vector3(v.$1, v.$2, v.$3);

/// The base figure's wrist or ankle that puts [limb]'s hold at [at].
_V _jointFor(String kind, String limb, _V at) {
  final side = limb.endsWith('L') ? 1.0 : -1.0;
  final face = limb.startsWith('hand')
      ? _handFace(kind, side)
      : _footFace(kind, side);
  final off = _turnBy(
    _faceTurn(limb, side, face),
    _holdAtRest(kind, limb, side),
  );
  return _sub(at, _v(off));
}

/// The base figure's shoulder (+1 the left) with the hips at [hips], the
/// spine leaning [sp] and the chest [cp] degrees.
_V _shoulderB(_V hips, double sp, double cp, double side) {
  final chest = _add(
    _add(hips, (0, _spineLen, 0)),
    _pitch((0, _chestLen, 0), sp),
  );
  return _add(chest, _pitch((side * _shoulderX, _shoulderUp, 0), sp + cp));
}

/// The base figure's hip joint (+1 the left).
_V _hipB(_V hips, double side) => _add(hips, (side * _hipX, -_hipDown, 0));

/// The lowest the hips can hang from the wrists at [wl] / [wr] on arms
/// reaching [r] of their length (base figure), the hips over (x, z),
/// the lean [sp] / [cp]: hands wide apart pull the body up.
double _hangLow(_V wl, _V wr, double x, double z, double sp, double cp) {
  var low = -double.infinity;
  for (final (side, w) in [(1.0, wl), (-1.0, wr)]) {
    final s = _shoulderB((x, 0, z), sp, cp, side);
    final dx = w.$1 - s.$1, dz = w.$3 - s.$3;
    const r = 0.407;
    low = math.max(
      low,
      w.$2 - math.sqrt(math.max(0, r * r - dx * dx - dz * dz)) - s.$2,
    );
  }
  return low;
}

/// The larger of [a] and [b], rounded over the last centimetre.
double _softMax(double a, double b) {
  const k = 0.006;
  final m = math.max(a, b);
  return m + k * math.log(math.exp((a - m) / k) + math.exp((b - m) / k));
}

/// The idle's upper body at rest, the base of every climbing pose.
final Pose _climbStand = _idleAt(0);

/// A pose from its parts: the hips at [hips] leaning [sp] / [cp]
/// (spine / chest), the wrists at [wl] / [wr], the ankles at [al] / [ar]
/// with the toes [toeL] / [toeR] down, the fists closed [fl] / [fr], the
/// neck and head [neck] / [head] (and [turn], the head's turn, + left).
Pose _climbPose(
  _V hips, {
  required double sp,
  required double cp,
  required _V wl,
  required _V wr,
  required _V al,
  required _V ar,
  double toeL = 0,
  double toeR = 0,
  double fl = 1,
  double fr = 1,
  double neck = 0,
  double head = 0,
  double turn = 0,
  double knees = 0,
}) => {
  ..._climbStand,
  'spine': (sp, 0, 0),
  'chest': (cp, 0, 0),
  'neck': (neck, turn * 0.4, 0),
  'head': (head, turn * 0.6, 0),
  ..._armsTo(hips, wl, wr, sp: sp, cp: cp),
  ..._plus(_legsTo(hips, al, ar, toeL: toeL, toeR: toeR), {
    'upperLegL': (0, knees, 0),
    'upperLegR': (0, -knees, 0),
  }),
  ..._fists(fl, fr),
};

/// A hand or foot going on hand over hand, at [u] of its own loop: the
/// first [sw] of it swinging on, the rest held while the body goes past
/// (the hold going back [span] along the way the body goes). Returns how
/// far on it is (-span/2 to span/2) and how far off its hold (0 to 1).
/// Swinging, it leaves and lands at the held speed (no jolt).
(double, double) _tread(double u, double sw, double span) {
  u %= 1.0;
  if (u < sw) {
    final s = u / sw, s2 = s * s, s3 = s2 * s;
    final m = -span * sw / (1 - sw);
    final y =
        (2 * s3 - 3 * s2 + 1) * (-span / 2) +
        (s3 - 2 * s2 + s) * m +
        (-2 * s3 + 3 * s2) * (span / 2) +
        (s3 - s2) * m;
    return (y, math.sin(math.pi * s));
  }
  return (span / 2 - span * (u - sw) / (1 - sw), 0);
}

// ---------------------------------------------------------- the ledge

/// Where a fist grips the ledge's edge (base figure; +1 the left).
_V _edgeGrip(double side, [double x = 0.2]) =>
    (side * x, _edgeY + 0.0114, _edgeZ + 0.0064);

/// Hanging, as 'ledgeClimbUp' starts: the hips 0.675 m under the edge
/// and 0.1 m ahead of the root, leaning back a touch, the legs dangling,
/// the toes pointed, looking up.
const _hangHips = (0.0, _edgeY - 0.669, 0.11);
const _hangSp = -1.8, _hangCp = -1.2;

/// A dangling foot under the hips (+1 the left).
_V _dangle(
  _V hips,
  double side, {
  double dx = 0,
  double dy = 0,
  double dz = 0,
}) => _add(hips, (side * 0.09 + dx, -_hipDown - 0.69 + dy, -0.07 + dz));

_Climb _hangKey(
  _V hips, {
  double sp = _hangSp,
  double cp = _hangCp,
  _V? gl,
  _V? gr,
  double fl = 1,
  double fr = 1,
  double legX = 0,
  double legY = 0,
  double legZ = 0,
  double toe = 55,
  double head = -14,
  double turn = 0,
  double holdL = 1,
  double holdR = 1,
}) {
  final l = gl ?? _edgeGrip(1), r = gr ?? _edgeGrip(-1);
  return (
    pose: _climbPose(
      hips,
      sp: sp,
      cp: cp,
      wl: _jointFor('ledge', 'handL', l),
      wr: _jointFor('ledge', 'handR', r),
      al: _dangle(hips, 1, dx: legX, dy: legY, dz: legZ),
      ar: _dangle(hips, -1, dx: legX, dy: legY, dz: legZ),
      toeL: toe,
      toeR: toe,
      fl: fl,
      fr: fr,
      head: head,
      turn: turn,
    ),
    hips: hips,
    sp: sp,
    cp: cp,
    holds: {'handL': (l, holdL), 'handR': (r, holdR)},
  );
}

/// The hang every ledge move is fitted from (its first pose).
final _hangRef = _hangKey(_hangHips);

/// Hanging (loop): the hips swaying a little to and from the wall, the
/// legs following late, a breath, a slow look to each side.
const _hangD = 3.2;
_Climb _hangAt(double t) {
  final w = 2 * math.pi * t / _hangD;
  final hips = (
    0.0,
    _hangHips.$2 - 0.002 * (1 - math.cos(2 * w)),
    _hangHips.$3 + 0.012 * math.sin(w),
  );
  return _hangKey(
    hips,
    sp: _hangSp - 1.2 * math.sin(w),
    cp: _hangCp - 0.8 * math.sin(w),
    legZ: -0.025 * math.sin(w - 0.8),
    legY: 0.01 * (1 - math.cos(w)),
    toe: 55 + 5 * math.sin(w - 0.8),
    head: -14 + 3 * math.sin(w),
    turn: 12 * math.sin(w),
  );
}

/// Grabbing the edge from a jump: the hands up from below to it, caught
/// at [_grabCatch] s with the body still going up on bent arms, the
/// knees tucked from the jump straightening, the body swinging in under
/// the edge and back, and hanging (as Hang from a ledge starts).
const _grabD = 1.2, _grabCatch = 0.18;
final _grabHipsY = _track([
  (0, _hangHips.$2 - 0.16), (_grabCatch, _hangHips.$2 + 0.02), //
  (0.3, _hangHips.$2 + 0.04), (0.6, _hangHips.$2),
  (0.85, _hangHips.$2 + 0.006), (_grabD, _hangHips.$2),
]);
final _grabHipsZ = _track([
  (0, -0.02), (_grabCatch, 0.02), (0.45, 0.13), (0.8, 0.07), //
  (_grabD, _hangHips.$3),
]);
final _grabLean = _track([
  (0, 6),
  (_grabCatch, 3),
  (0.45, -5),
  (0.8, 0),
  (_grabD, _hangSp),
]);
final _grabLook = _track([(0, -26), (0.4, -18), (_grabD, -14)]);
_Climb _grabAt(double t) {
  final hips = (0.0, _grabHipsY(t), _grabHipsZ(t));
  final sp = _grabLean(t), cp = sp * 2 / 3;
  // The hands up from ahead of the shoulders to the edge.
  final reach = _ease(t / _grabCatch);
  _V grip(double side) {
    final from = (side * 0.24, _edgeY - 0.3, _edgeZ - 0.06);
    final to = _edgeGrip(side);
    return (
      from.$1 + (to.$1 - from.$1) * reach,
      from.$2 + (to.$2 - from.$2) * reach + 0.04 * math.sin(math.pi * reach),
      from.$3 + (to.$3 - from.$3) * reach,
    );
  }

  // The knees tucked from the jump, then the legs hanging (swinging on a
  // little behind the hips).
  final tuck = 1 - _rise(t, 0.05, 0.55);
  final shut = _rise(t, _grabCatch - 0.05, _grabCatch + 0.04);
  return _hangKey(
    hips,
    sp: sp,
    cp: cp,
    gl: grip(1),
    gr: grip(-1),
    fl: shut,
    fr: shut,
    legX: 0.01 * tuck,
    legY: 0.2 * tuck,
    legZ: 0.2 * tuck - 0.05 * math.sin(math.pi * _rise(t, 0.3, 0.9)),
    toe: 55 - 30 * tuck,
    head: _grabLook(t),
  );
}

/// Shimmying along the edge (loop), [dir] +1 to the left: the lead hand
/// reaches on along the edge (the body hanging off the other), the body
/// swings over under it, the other hand closes in; the hands each go a
/// stride a loop and slide back along the edge as the root goes on.
const _shimD = 1.0, _shimSwing = 0.4, _shimSpan = 0.18, _shimApart = 0.25;

/// How fast the root goes along the edge shimmying (base figure, m/s).
const _shimSpeed = _shimSpan / (1 - _shimSwing) / _shimD;

_Climb _shimAt(double t, double dir) {
  final p = t / _shimD;
  (double, double) hand(double side) {
    // The lead hand (the side it goes to) first, the other half a loop on.
    final u = side == dir ? p : p - 0.5;
    return _tread(u, _shimSwing, _shimSpan);
  }

  final (ol, al) = hand(1);
  final (or_, ar) = hand(-1);
  _V grip(double side, double on, double arc) {
    final g = _edgeGrip(side, _shimApart);
    return (g.$1 + dir * on, g.$2 + 0.012 * arc, g.$3 - 0.045 * arc);
  }

  final gl = grip(1, ol, al), gr = grip(-1, or_, ar);
  // The body under the hand that holds while the other reaches (toward
  // the trailing hand while the lead reaches), pulled up as far as the
  // straight arms need when the hands are wide apart.
  final x = -dir * 0.03 * math.sin(2 * math.pi * p);
  const z = 0.11, sp = _hangSp, cp = _hangCp;
  final low = _hangLow(
    _jointFor('ledge', 'handL', gl),
    _jointFor('ledge', 'handR', gr),
    x,
    z,
    sp,
    cp,
  );
  final hips = (x, _softMax(_hangHips.$2, low), z);
  return _hangKey(
    hips,
    sp: sp,
    cp: cp,
    gl: gl,
    gr: gr,
    fl: 1 - 0.6 * al,
    fr: 1 - 0.6 * ar,
    legX: dir * 0.025 * math.sin(2 * math.pi * (p - 0.12)) - x * 0.4,
    legY: 0.01,
    legZ: -0.01 * math.cos(4 * math.pi * p),
    toe: 52,
    head: -12,
    turn: 14 * dir,
  );
}

/// How the hanging arms are the moment the hands let go.
final Pose _dropArms = _hangKey(_hangHips).pose;

/// Letting go: the fists open, the body drops (as anything falls), the
/// arms going up and out and the legs bending as in Fall.
const _dropD = 0.4, _dropLet = 0.08;
_Climb _dropAt(double t) {
  final fall = math.max(0.0, t - _dropLet);
  final hips = (
    0.0,
    _hangHips.$2 - 0.5 * 9.8 * fall * fall,
    _hangHips.$3 - 0.28 * _rise(t, _dropLet, _dropD),
  );
  final open = 1 - _rise(t, 0.02, _dropLet + 0.04);
  final k = _hangKey(
    hips,
    fl: open,
    fr: open,
    holdL: 1 - _rise(t, _dropLet, 0.24),
    holdR: 1 - _rise(t, _dropLet, 0.24),
    head: -14 + 10 * _rise(t, 0.1, _dropD),
  );
  final f = _at(_fall, 0.1);
  // (The arms come down from where they were letting go. Blended from the
  // hang as it goes on changing with the fall, an arm half a turn from
  // where it is going changed its way round halfway down.)
  var pose = _take(
    _take(k.pose, _dropArms, _arms),
    f,
    _arms,
    _rise(t, _dropLet + 0.02, _dropD),
  );
  pose = _take(pose, f, [
    'upperLegL', 'lowerLegL', 'footL', 'upperLegR', 'lowerLegR', 'footR', //
  ], 0.5 * _rise(t, 0.12, _dropD));
  return (pose: pose, hips: hips, sp: k.sp, cp: k.cp, holds: k.holds);
}

// ------------------------------------------------------------ the rope

/// Climbing a rope (loop): it starts hanging off long arms, leaning back,
/// the knees drawn up and the rope pinched between the feet. The legs
/// stand up on it as the arms pull, the elbows down at the sides, until
/// the hands are at the chin; the right hand then goes up over the head,
/// the left after it; and the body hangs again as the knees come up, the
/// feet sliding up the rope. The rope runs straight up at [_ropeZ] ahead
/// of the root.
const _ropeD = 2.2, _ropeUp = 0.34, _ropeStand = 0.36;

/// How fast the root climbs a rope (base figure, m/s).
const _ropeSpeed = _ropeUp / _ropeD;

/// The hips at the loop's start (base figure, metres over the root).
const _ropeHips = 0.9;

_Climb _ropeAt(double t) {
  final p = t / _ropeD;
  // Where things are in the world (the root going up [_ropeUp] a loop),
  // then from the root.
  double eased(double a, double b) => _ease((p - a) / (b - a));
  double arc(double a, double b) =>
      p < a || p > b ? 0 : math.sin(math.pi * (p - a) / (b - a));
  final rise = _ropeUp * p;
  // How far stood up on the feet: 0 hanging with the knees drawn up.
  final up = eased(0, _ropeStand) * (1 - eased(0.64, 1));
  final hips = (
    0.0,
    _ropeHips + _ropeUp * eased(0, _ropeStand) - rise,
    0.02 - 0.02 * up,
  );
  final sp = -9.0 + 8.0 * up, cp = -5.0 + 4.0 * up;
  // The fists: hanging, the left one the higher, both over the head; the
  // right goes up past it once the legs have stood up, then the left past
  // the right.
  const top = _ropeHips + 0.325 + 0.38;
  final ry = top - 0.12 + _ropeUp * eased(0.34, 0.52) - rise;
  final ly = top + _ropeUp * eased(0.5, 0.68) - rise;
  final aR = arc(0.34, 0.52), aL = arc(0.5, 0.68);
  final gl = (0.05 * aL, ly, _ropeZ - 0.05 * aL);
  final gr = (-0.05 * aR, ry, _ropeZ - 0.05 * aR);
  // The feet pinch the rope under the knees, stood on as the legs
  // straighten, then slid up it.
  final fy = _ropeHips - 0.40 + _ropeUp * eased(0.62, 1) - rise;
  final slide = arc(0.62, 1);
  final fl = (0.012 + 0.03 * slide, fy, _ropeZ);
  final fr = (-0.012 - 0.03 * slide, fy, _ropeZ);
  return (
    pose: _climbPose(
      hips,
      sp: sp,
      cp: cp,
      wl: _jointFor('rope', 'handL', gl),
      wr: _jointFor('rope', 'handR', gr),
      al: _jointFor('rope', 'footL', fl),
      ar: _jointFor('rope', 'footR', fr),
      toeL: 20,
      toeR: 20,
      fl: 1 - 0.7 * aL,
      fr: 1 - 0.7 * aR,
      neck: -4,
      head: -12,
      knees: 10,
    ),
    hips: hips,
    sp: sp,
    cp: cp,
    holds: {
      'handL': (gl, 1),
      'handR': (gr, 1),
      'footL': (fl, 1),
      'footR': (fr, 1),
    },
  );
}

// ------------------------------------------------------------ the wall

/// Climbing a wall or vines (loop): the right hand and the left foot go
/// up a hold, then the left hand and the right foot, the hand a little
/// first; the hips over the foot that holds, back from the wall so the
/// arms reach ahead to it with the elbows low, the knees
/// turned out, the toes on the holds, the head turned up to the reaching
/// hand. The wall's face is [_wallZ] ahead of the root.
const _wallD = 1.8, _wallSwing = 0.3, _wallStep = 0.75;
const _wallSpan = _wallStep * (1 - _wallSwing);

/// How fast the root climbs a wall (base figure, m/s).
const _wallSpeed = _wallStep / _wallD;

_Climb _wallAt(double t) {
  final p = t / _wallD;
  (double, double) limb(double from) => _tread(p - from, _wallSwing, _wallSpan);
  final (hr, aHr) = limb(0);
  final (fl, aFl) = limb(0.1);
  final (hl, aHl) = limb(0.5);
  final (fr, aFr) = limb(0.6);
  const handMid = 1.51, footMid = 0.45;
  _V hand(double side, double on, double arc) =>
      (side * 0.15, handMid + on, _wallZ - 0.03 - 0.07 * arc);
  _V foot(double side, double on, double arc) =>
      (side * 0.2, footMid + on, _wallZ - 0.08 * arc);
  final gl = hand(1, hl, aHl), gr = hand(-1, hr, aHr);
  final cl = foot(1, fl, aFl), cr = foot(-1, fr, aFr);
  // Over the right foot while the left goes up, and back.
  final hips = (
    -0.035 * math.sin(2 * math.pi * (p - 0.025)),
    1.0 + 0.065 * math.sin(4 * math.pi * (p - 0.15)),
    0.05,
  );
  const sp = 6.0, cp = 3.0;
  return (
    pose: _climbPose(
      hips,
      sp: sp,
      cp: cp,
      wl: _jointFor('wall', 'handL', gl),
      wr: _jointFor('wall', 'handR', gr),
      al: _jointFor('wall', 'footL', cl),
      ar: _jointFor('wall', 'footR', cr),
      toeL: 15,
      toeR: 15,
      fl: 1 - 0.7 * aHl,
      fr: 1 - 0.7 * aHr,
      neck: -6,
      head: -12,
      turn: -10 * math.sin(2 * math.pi * (p + 0.075)),
      knees: 25,
    ),
    hips: hips,
    sp: sp,
    cp: cp,
    holds: {
      'handL': (gl, 1),
      'handR': (gr, 1),
      'footL': (cl, 1),
      'footR': (cr, 1),
    },
  );
}

// ------------------------------------------------------------ the set

/// How each move is put on a figure: what it holds ('ledge', 'rope',
/// 'wall'), its keys, the key it is fitted from, and whether its feet
/// hold too.
typedef _ClimbFit = ({
  String kind,
  _Climb Function(double t) at,
  _Climb ref,
  bool feet,
});

final _climbFits = <String, _ClimbFit>{
  'ledgeGrab': (kind: 'ledge', at: _grabAt, ref: _hangRef, feet: false),
  'ledgeHang': (kind: 'ledge', at: _hangAt, ref: _hangRef, feet: false),
  'ledgeShimmyLeft': (
    kind: 'ledge',
    at: (t) => _shimAt(t, 1),
    ref: _hangRef,
    feet: false,
  ),
  'ledgeShimmyRight': (
    kind: 'ledge',
    at: (t) => _shimAt(t, -1),
    ref: _hangRef,
    feet: false,
  ),
  'ledgeDrop': (kind: 'ledge', at: _dropAt, ref: _hangRef, feet: false),
  'ropeClimb': (kind: 'rope', at: _ropeAt, ref: _ropeAt(0), feet: true),
  'wallClimb': (kind: 'wall', at: _wallAt, ref: _wallAt(0), feet: true),
  // (moves_platform.dart)
  'glideHang': (kind: 'bar', at: _glideAt, ref: _glideAt(0), feet: false),
  for (final id in _quickIds.keys)
    id: (kind: 'ledge', at: (t) => _quickAt(id, t), ref: _hangRef, feet: false),
};

Move _climbMove(
  String id,
  String label,
  double d, {
  bool loop = true,
  int fps = 40,
}) => _bake(
  id,
  label,
  d,
  (t) => _climbFits[id]!.at(t).pose,
  loop: loop,
  fps: fps,
  grounded: false,
);

final climbMoves = <Move>[
  _climbMove(
    'ledgeGrab',
    'Grab a ledge from a jump (once; ends hanging)',
    _grabD,
    loop: false,
  ),
  _climbMove('ledgeHang', 'Hang from a ledge (loop)', _hangD),
  _climbMove(
    'ledgeShimmyLeft',
    'Shimmy left along a ledge (loop; root goes left)',
    _shimD,
  ),
  _climbMove(
    'ledgeShimmyRight',
    'Shimmy right along a ledge (loop; root goes right)',
    _shimD,
  ),
  _climbMove(
    'ledgeDrop',
    'Let go of a ledge (once; root drops)',
    _dropD,
    loop: false,
  ),
  _climbMove('ropeClimb', 'Climb a rope (loop; root climbs)', _ropeD),
  _climbMove('wallClimb', 'Climb a wall or vines (loop; root climbs)', _wallD),
];

// ------------------------------------------------- put on each figure

/// What a climbing clip holds on the figure it was built for (metres from
/// the root): the ledge's edge, the rope's line or the wall's face
/// ([kind]: 'ledge', 'rope', 'wall'; [at]: a point on it, the edge's or
/// the line's middle), how much bigger than the base figure it is
/// ([scale]), and, for checking, where each hand and foot holds at a
/// time ([targets]: the point and how far it is put there) and its
/// holding point in its joint's own axes ([contact]).
class ClimbGrip {
  ClimbGrip(this.kind, this.at, this.scale, this.contact, this.targets);
  final String kind;
  final Vector3 at;
  final double scale;
  final Map<String, Vector3> contact;
  final Map<String, (Vector3, double)> Function(double t) targets;
}

final _grips = Expando<ClimbGrip>();

/// The grip [fitClimb] put [clip] on, if it is a climbing move's.
ClimbGrip? climbGripOf(AnimationClip clip) => _grips[clip];

/// A climbing move's numbers for a game (EXPORTS.md, "Climbing"): the
/// grip (`grip`: `kind` and `at`), how the root goes (`rootSpeed` with
/// `rootDir` shimmying, `rootClimb` up a rope or a wall, `rootOffset`
/// and `rootRise` letting go) and when the hands catch the edge
/// (`catchAt`).
Map<String, Object>? climbExtras(String id, AnimationClip clip, double hipsY) {
  final g = _grips[clip];
  if (g == null) return null;
  double r(double v) => (v * 10000).round() / 10000;
  Map<String, Object>? root;
  switch (id) {
    case 'ledgeShimmyLeft' || 'ledgeShimmyRight':
      root = {
        'rootSpeed': r(_shimSpeed * g.scale),
        'rootDir': [id.endsWith('Left') ? 1 : -1, 0],
      };
    case 'ropeClimb':
      root = {'rootClimb': r(_ropeSpeed * g.scale)};
    case 'wallClimb':
      root = {'rootClimb': r(_wallSpeed * g.scale)};
    case 'ledgeDrop':
      Channel? hips;
      for (final c in clip.channels) {
        if (c.path == AnimPath.translation) hips = c;
      }
      if (hips != null) {
        final v = hips.values, n = v.length ~/ 3;
        root = {
          'rootOffset': [r(v[n * 3 - 3]), r(v[n * 3 - 1] - v[2])],
          'rootRise': r(v[n * 3 - 2] - hipsY),
        };
      }
    case 'ledgeGrab':
      root = {'catchAt': _grabCatch};
    case 'ledgeQuickUp' ||
        'ledgeQuickUpRun' ||
        'ledgeJumpUp' ||
        'ledgeJumpUpRun':
      final (:jump, :run) = _quickIds[id]!;
      // (onto the edge itself: the root stands on it at the end)
      final z = g.at.z + ((run ? 1.02 : 0.5) - _edgeZ) * hipsY / _hipsUp;
      root = {
        if (jump) 'catchAt': _jumpCatch,
        'rootOffset': [0.0, r(z)],
        'rootRise': r(g.at.y),
      };
  }
  return {
    'grip': {
      'kind': g.kind,
      'at': [r(g.at.x), r(g.at.y), r(g.at.z)],
    },
    ...?root,
  };
}

Map<String, Matrix4> _climbWorlds(Node root) {
  final out = <String, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
  }
  return out;
}

Quaternion _rotOf(Matrix4 m) {
  final r = m.getRotation();
  // (a fist's hand is scaled: its axes are made unit again)
  for (var c = 0; c < 3; c++) {
    final col = Vector3(r.entry(0, c), r.entry(1, c), r.entry(2, c))
      ..normalize();
    r.setColumn(c, col);
  }
  return Quaternion.fromRotation(r)..normalize();
}

/// [c] posed as [p] (as buildClip keys it, before the hands' and feet's
/// limits).
void _poseOn(Character c, Pose p) {
  restPose(c);
  final size = c.hipsY / c.liftRef;
  const special = {'lift', 'rise', 'sit', 'slide', 'fistL', 'fistR'};
  for (final e in p.entries) {
    if (special.contains(e.key)) continue;
    final node = c.joints[e.key];
    if (node == null) continue;
    final r = c.rest[e.key] ?? (0.0, 0.0, 0.0);
    node.rotation = euler(
      r.$1 + e.value.$1,
      r.$2 + e.value.$2,
      r.$3 + e.value.$3,
    );
  }
  final lift = p['lift']?.$1 ?? 0;
  final slide = p['slide'];
  c.joints['hips']!.position = Vector3(
    (slide?.$1 ?? 0) * size,
    c.hipsY + lift * size,
    (slide?.$2 ?? 0) * size,
  );
}

/// How far the base figure's chest (clothes and all) comes out ahead of
/// its chest joint.
const _chestFront = 0.102;

/// How far the chest of the figure under [root] (clothes and all, its
/// skin at rest) comes out ahead of its chest joint; null without a skin.
double? _torsoFront(Node root) {
  double? front;
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, _) {
      final mesh = n.mesh, skin = n.skin;
      if (mesh == null || skin == null) return;
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      for (var v = 0; v < mesh.vertexCount; v++) {
        var best = 0;
        for (var k = 1; k < per; k++) {
          if (skin.weights[v * per + k] > skin.weights[v * per + best]) {
            best = k;
          }
        }
        final j = boneAt(skin, v * per + best).name;
        if (j != 'chest' && j != 'spine') continue;
        final z = skin.bindPositions[v * 3 + 2];
        front = front == null ? z : math.max(front!, z);
      }
    });
  }
  return front;
}

/// How far ahead of [bar] a bar held overhead goes to pass a head (hair,
/// hat and all) that comes up higher than the arms reach; 0 when it is
/// over the head. [w]: the joints as posed, [rest] as made.
double _pastHead(
  Node root,
  Map<String, Matrix4> w,
  Map<String, Matrix4> rest,
  Vector3 bar,
) {
  final head = w['head']?.getTranslation();
  final at = rest['head']?.getTranslation();
  if (head == null || at == null) return 0;
  var top = double.negativeInfinity, front = double.negativeInfinity;
  for (final child in root.children) {
    final skin = child.skin, mesh = child.mesh;
    if (skin == null || mesh == null) continue;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    for (var v = 0; v < mesh.vertexCount; v++) {
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      if (boneAt(skin, v * per + best).name != 'head') continue;
      top = math.max(top, skin.bindPositions[v * 3 + 1] - at.y + head.y);
      front = math.max(front, skin.bindPositions[v * 3 + 2] - at.z + head.z);
    }
  }
  if (top < bar.y - 0.01) return 0;
  return math.max(0, front + 0.03 - bar.z);
}

/// The limbs a climbing move can hold with: the joint above, the two
/// bones' joints and the end (wrist or ankle), and which way the elbow or
/// knee bends (about its own x: an elbow -, a knee +).
const _chains = {
  'handL': ('chest', 'upperArmL', 'lowerArmL', 'handL', -1.0),
  'handR': ('chest', 'upperArmR', 'lowerArmR', 'handR', -1.0),
  'footL': ('hips', 'upperLegL', 'lowerLegL', 'footL', 1.0),
  'footR': ('hips', 'upperLegR', 'lowerLegR', 'footR', 1.0),
};

/// Puts the hands (and feet) of climbing move [id]'s [clip] on what they
/// hold on figure [c] (see the top of this file). Other moves: nothing.
void fitClimb(String id, Character c, AnimationClip clip) {
  final fit = _climbFits[id];
  if (fit == null) return;
  final j = c.joints;
  if (_chains.values.any((ch) => j[ch.$2] == null || j[ch.$4] == null)) {
    return;
  }
  Channel? rot(String name) {
    for (final ch in clip.channels) {
      if (ch.target == j[name] && ch.path == AnimPath.rotation) return ch;
    }
    return null;
  }

  // (a hand or foot not keyed gets keys of its own, at rest to start)
  final keyed = rot('upperArmL');
  if (keyed == null) return;
  for (final ch in _chains.values) {
    final node = j[ch.$4]!;
    if (rot(ch.$4) != null) continue;
    final r = c.rest[ch.$4];
    final q = r == null ? Quaternion.identity() : euler(r.$1, r.$2, r.$3);
    final values = Float32List(keyed.times.length * 4);
    for (var i = 0; i < keyed.times.length; i++) {
      values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
    }
    clip.channels.add(Channel(node, AnimPath.rotation, keyed.times, values));
  }

  // (an arm keyed anew on its own, as with a vape wand in the hand: all
  // the limbs get the same keys, the closest there are)
  final limbs = [
    for (final ch in _chains.values)
      for (final name in [ch.$2, ch.$3, ch.$4]) ?rot(name),
  ];
  final most = limbs.reduce((a, b) => b.times.length > a.times.length ? b : a);
  if (limbs.any((ch) => ch.times.length != most.times.length)) {
    final turns = {for (final ch in limbs) ch: <double>[]};
    final q = [0.0, 0.0, 0.0, 0.0];
    for (final t in most.times) {
      for (final ch in limbs) {
        ch.sample(t, q);
        turns[ch]!.addAll(q);
      }
    }
    for (final ch in limbs) {
      if (ch.times.length == most.times.length) continue;
      clip.channels[clip.channels.indexOf(ch)] = Channel(
        ch.target,
        AnimPath.rotation,
        most.times,
        Float32List.fromList(turns[ch]!),
      );
    }
  }

  final hips = j['hips']!;
  final was = {for (final e in j.entries) e.key: e.value.rotation.clone()};
  final at = hips.position.clone();

  // The figure's size: its arms and legs, its hands and feet.
  restPose(c);
  final rest = _climbWorlds(c.root);
  Vector3 p(String n) => rest[n]!.getTranslation();
  double len(String a, String b) => (p(b) - p(a)).length;
  final arm =
      (len('upperArmL', 'lowerArmL') +
          len('lowerArmL', 'handL') +
          len('upperArmR', 'lowerArmR') +
          len('lowerArmR', 'handR')) /
      2;
  final leg =
      (len('upperLegL', 'lowerLegL') +
          len('lowerLegL', 'footL') +
          len('upperLegR', 'lowerLegR') +
          len('lowerLegR', 'footR')) /
      2;
  final sArm = arm / _armLen, sLeg = leg / _legLen;
  final handSize = len('lowerArmL', 'handL') / _foreArm;
  final footSize = p('footL').y / _ankleUp;
  // One scale for every hold of a move, so what holds goes by at one
  // speed: the arms' alone on a ledge, between the arms' and the legs'
  // on a rope or a wall.
  final s = fit.feet ? math.sqrt(sArm * sLeg) : sArm;
  final restTurn = {for (final n in _chains.keys) n: _rotOf(rest[n]!)};

  // The base figure's shoulders and hip joints in the key fitted from,
  // and the figure's own there.
  _poseOn(c, fit.ref.pose);
  final refW = _climbWorlds(c.root);
  final ref = fit.ref;
  Vector3 mean(Vector3 a, Vector3 b) => (a + b) * 0.5;
  final sF = {
    1.0: refW['upperArmL']!.getTranslation(),
    -1.0: refW['upperArmR']!.getTranslation(),
  };
  final hF = {
    1.0: refW['upperLegL']!.getTranslation(),
    -1.0: refW['upperLegR']!.getTranslation(),
  };
  final sB = {
    for (final side in [1.0, -1.0])
      side: _w(_shoulderB(ref.hips, ref.sp, ref.cp, side)),
  };
  final hB = {
    for (final side in [1.0, -1.0]) side: _w(_hipB(ref.hips, side)),
  };
  final sMidF = mean(sF[1.0]!, sF[-1.0]!), sMidB = mean(sB[1.0]!, sB[-1.0]!);
  final hMidF = mean(hF[1.0]!, hF[-1.0]!), hMidB = mean(hB[1.0]!, hB[-1.0]!);
  // A base point held by a hand or a foot, on this figure: up and ahead
  // from the shoulders (the feet: up from the hip joints) by the scale;
  // across from that side's shoulder (hip), or from the rope's line.
  Vector3 place0(String limb, _V b) {
    final side = limb.endsWith('L') ? 1.0 : -1.0;
    final hand = limb.startsWith('hand');
    final (aF, aB, midF, midB) = hand
        ? (sF[side]!, sB[side]!, sMidF, sMidB)
        : (hF[side]!, hB[side]!, hMidF, hMidB);
    final x = fit.kind == 'rope' ? b.$1 * s : aF.x + (b.$1 - aB.x) * s;
    return Vector3(
      x,
      midF.y + (b.$2 - midB.y) * s,
      sMidF.z + (b.$3 - sMidB.z) * s,
    );
  }

  // A chunky figure (a kid, a puffer jacket) is deeper for its arms than
  // the base figure: what it holds goes out ahead of its chest as far as
  // the base figure's is (for its size), and down (or up) so that the
  // arms (and legs) reach it as far as they do on the base figure.
  final surfZ = switch (fit.kind) {
    'ledge' => _edgeZ,
    'rope' => _ropeZ,
    'bar' => _barZ,
    _ => _wallZ,
  };
  final chestB = _add(
    _add(ref.hips, (0, _spineLen, 0)),
    _pitch((0, _chestLen, 0), ref.sp),
  );
  final frontF =
      refW['chest']!.getTranslation().z +
      (_torsoFront(c.root) ?? _chestFront * c.hipsY / _hipsUp);
  // (a bar overhead is over the chest, not ahead of it)
  final extra = fit.kind == 'bar'
      ? _pastHead(c.root, refW, rest, place0('handL', (0, _barY, _barZ)))
      : math.max(
          0.0,
          (surfZ - chestB.$3 - _chestFront) * s -
              (place0('handL', (0, 0, surfZ)).z - frontF),
        );
  double lift(String limb, Vector3 from) {
    final b = ref.holds[limb];
    if (b == null) return 0;
    final p = place0(limb, b.$1);
    final dy = p.y - from.y, dz = p.z - from.z, nz = dz + extra;
    final r2 = dy * dy + dz * dz - nz * nz;
    return dy.sign * math.sqrt(math.max(0, r2)) - dy;
  }

  // Hanging off a rope the arms are as long as they are on the base figure,
  // however long the figure's own are beside its legs.
  double hung() {
    final b = ref.holds['handL']!.$1;
    final p = place0('handL', b), from = sF[1.0]!;
    final far = (_w(b) - sB[1.0]!).length * sArm;
    final dx = p.x - from.x, dz = p.z + extra - from.z;
    final up = far * far - dx * dx - dz * dz;
    return from.y + math.sqrt(math.max(0, up)) - p.y;
  }

  final upHands = switch (fit.kind) {
    'ledge' || 'bar' => lift('handL', sF[1.0]!),
    'rope' => hung(),
    _ => 0.0,
  };
  final upFeet = fit.feet ? lift('footL', hF[1.0]!) : 0.0;
  Vector3 place(String limb, _V b) => place0(limb, b)
    ..z += extra
    ..y += limb.startsWith('hand') ? upHands : upFeet;

  Map<String, (Vector3, double)> targets(double t) => {
    for (final e in fit.at(t).holds.entries)
      e.key: (place(e.key, e.value.$1), e.value.$2),
  };

  final contact = <String, Vector3>{};
  final turnOf = <String, Quaternion>{};
  final reach = <String, Vector3>{};
  for (final limb in _chains.keys) {
    final side = limb.endsWith('L') ? 1.0 : -1.0;
    final hand = limb.startsWith('hand');
    final size = hand ? handSize : footSize;
    final face = hand ? _handFace(fit.kind, side) : _footFace(fit.kind, side);
    final turn = _faceTurn(limb, side, face);
    final off = _holdAtRest(fit.kind, limb, side)..scale(size);
    turnOf[limb] = turn * restTurn[limb]!;
    reach[limb] = _turnBy(turn, off);
    contact[limb] = _turnBy(restTurn[limb]!.conjugated(), off);
  }

  final grip = switch (fit.kind) {
    'ledge' => place('handL', (0, _edgeY, _edgeZ))..x = 0,
    _ => () {
      final t0 = targets(0);
      return (t0['handL']!.$1 + t0['handR']!.$1) * 0.5
        ..x = 0;
    }(),
  };
  if (fit.kind == 'wall') grip.z = place('handL', (0, 0, _wallZ)).z;
  if (fit.kind == 'rope') grip.z = place('handL', (0, 0, _ropeZ)).z;
  _grips[clip] = ClimbGrip(fit.kind, grip, s, contact, targets);

  // (up onto the ledge: the body goes to this figure's own edge)
  if (_quickIds.containsKey(id)) {
    final k = c.hipsY / _hipsUp;
    for (final ch in clip.channels) {
      if (ch.path != AnimPath.translation || ch.target != hips) continue;
      for (var i = 0; i < ch.times.length; i++) {
        final on = _quickOnto(id, ch.times[i]);
        ch.values[i * 3 + 1] += (grip.y - _edgeY * k) * on;
        ch.values[i * 3 + 2] += (grip.z - _edgeZ * k) * on;
      }
    }
  }

  // Each key: the holding hands and feet put on their holds.
  final chans = {
    for (final e in _chains.entries)
      e.key: (rot(e.value.$2), rot(e.value.$3), rot(e.value.$4)),
  };
  final first = chans.values.first.$1;
  if (first == null) return;
  final times = first.times;
  final n = times.length;
  final ways = <Channel, (int, Quaternion, Quaternion)>{};
  for (var i = 0; i < n; i++) {
    if (clip.loop && i == n - 1) {
      for (final (a, b, e) in chans.values) {
        for (final ch in [a, b, e]) {
          if (ch == null) continue;
          ch.values.setAll(i * 4, ch.values.sublist(0, 4));
        }
      }
      continue;
    }
    final t = times[i];
    final tg = targets(t);
    // (A figure's bones do not lie quite in one plane: the end lands a
    // little off where it is sent; sent again that much further, it lands
    // where it should.)
    final aim = <String, Vector3>{};
    for (var pass = 0; pass < 5; pass++) {
      restPose(c);
      clip.apply(t);
      final w = _climbWorlds(c.root);
      for (final e in tg.entries) {
        final (want, weight) = e.value;
        if (weight <= 0) continue;
        if (pass > 0 && weight < 0.999) continue;
        final ch = _chains[e.key]!;
        final (cu, cl, ce) = chans[e.key]!;
        if (cu == null || cl == null || ce == null) continue;
        final end = want - reach[e.key]!;
        final got = w[ch.$4]!.getTranslation();
        final to = pass == 0 ? end : aim[e.key]! + (end - got);
        if (pass > 0 && (end - got).length < 0.0005) continue;
        aim[e.key] = to;
        final solved = _bend(
          w,
          ch,
          to,
          pole: _elbowWay(fit.kind, e.key, e.key.endsWith('L') ? 1 : -1),
        );
        if (solved == null) continue;
        final (up, low, lowWorld) = solved;
        final endLocal = lowWorld.conjugated() * turnOf[e.key]!;
        _putQ(cu, i, up, weight, ways);
        _putQ(cl, i, low, weight, ways);
        _putQ(ce, i, endLocal..normalize(), weight, ways);
      }
    }
  }
  for (final e in was.entries) {
    j[e.key]!.rotation = e.value;
  }
  hips.position = at;
}

double _dotQ(Quaternion a, Quaternion b) =>
    a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;

/// Key [i] of [ch] turned [w] of the way to [q]. The way round from the
/// keys' turn to the hold's is chosen (the short way) in the first key
/// between them and kept from there on ([ways]: each channel's last key
/// so blended, its keyed turn and its hold): chosen again in every key,
/// an arm letting go that is half a turn from its hold jumped from one
/// way round to the other.
void _putQ(
  Channel ch,
  int i,
  Quaternion q,
  double w, [
  Map<Channel, (int, Quaternion, Quaternion)>? ways,
]) {
  final v = ch.values;
  final old = Quaternion(v[i * 4], v[i * 4 + 1], v[i * 4 + 2], v[i * 4 + 3]);
  final last = w < 1 && ways != null ? ways[ch] : null;
  final other = last != null && last.$1 == i - 1
      ? (_dotQ(last.$2, old) < 0) != (_dotQ(last.$3, q) < 0)
      : _dotQ(old, q) < 0;
  if (other) q = Quaternion(-q.x, -q.y, -q.z, -q.w);
  if (w < 1 && ways != null) ways[ch] = (i, old, q);
  final r = w >= 1
      ? q
      : (Quaternion(
          old.x + (q.x - old.x) * w,
          old.y + (q.y - old.y) * w,
          old.z + (q.z - old.z) * w,
          old.w + (q.w - old.w) * w,
        )..normalize());
  if (i > 0) {
    final dot =
        v[i * 4 - 4] * r.x +
        v[i * 4 - 3] * r.y +
        v[i * 4 - 2] * r.z +
        v[i * 4 - 1] * r.w;
    if (dot < 0) {
      v.setAll(i * 4, [-r.x, -r.y, -r.z, -r.w]);
      return;
    }
  }
  v.setAll(i * 4, [r.x, r.y, r.z, r.w]);
}

/// The limb [ch] (as posed in [w]) bent to put its end at [to]: its
/// elbow or knee kept on the hinge it bends on, bending the way it does.
/// Returns the two bones' own turns and the lower one's in the world.
(Quaternion, Quaternion, Quaternion)? _bend(
  Map<String, Matrix4> w,
  (String, String, String, String, double) ch,
  Vector3 to, {
  Vector3? pole,
}) {
  final (parent, upper, lower, end, sign) = ch;
  final pw = w[parent], uw = w[upper], lw = w[lower], ew = w[end];
  if (pw == null || uw == null || lw == null || ew == null) return null;
  final s = uw.getTranslation(), e = lw.getTranslation();
  final x = ew.getTranslation();
  final l1 = (e - s).length, l2 = (x - e).length;
  final ru = _rotOf(uw), rl = _rotOf(lw), rp = _rotOf(pw);
  final u = (e - s).normalized(), f = (x - e).normalized();
  var hinge = _turnBy(rl, Vector3(1, 0, 0));
  hinge = (hinge - u * hinge.dot(u))..normalize();
  double angle(Vector3 a, Vector3 b, Vector3 axis) =>
      math.atan2(axis.dot(a.cross(b)), a.dot(b));
  final was = angle(u, f, hinge);
  final want = pole == null && was.abs() > 0.02 ? was.sign : sign;
  var d = (to - s).length;
  if (d < 1e-6) return null;
  final along = (to - s) / d;
  d = d.clamp((l1 - l2).abs() + 0.01, (l1 + l2) * 0.9995);
  var axis = hinge - along * hinge.dot(along);
  if (axis.length2 < 1e-8) axis = hinge.clone();
  axis.normalize();
  if (pole != null) {
    // (the joint in the middle on the pole's side of the line)
    final way = pole - along * pole.dot(along);
    if (way.length2 > 1e-6) axis = along.cross(way..normalize());
  }
  final a = (d * d + l1 * l1 - l2 * l2) / (2 * d);
  final h = math.sqrt(math.max(0, l1 * l1 - a * a));
  final out = axis.cross(along);
  late Vector3 u2, f2;
  late double now;
  for (final k in [1.0, -1.0]) {
    final e2 = along * a + out * (h * k);
    final uu = e2.normalized(), ff = (along * d - e2).normalized();
    final th = angle(uu, ff, axis);
    if (k == 1 || th.sign == want) {
      u2 = uu;
      f2 = ff;
      now = th;
      if (th.sign == want) break;
    }
  }
  final q = _fromFrames(u, hinge, u2, axis);
  final ru2 = (q * ru)..normalize();
  final rl2 = (Quaternion.axisAngle(axis, now - was) * q * rl)..normalize();
  assert(f2.length2 > 0);
  return (
    (rp.conjugated() * ru2)..normalize(),
    (ru2.conjugated() * rl2)..normalize(),
    rl2,
  );
}
