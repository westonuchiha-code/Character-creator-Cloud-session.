// Everyday life, on the phone: the handset taken off a phone that stands on
// something low (a nightstand), talked into and listened to at the ear, and
// put back. Each for either hand; every one starts and ends in the same
// stance, so they follow each other in any order.
part of 'moves_everyday.dart';

/// The stand's top, and where the phone stands on it (the right hand's;
/// the left's across from it), base figure metres.
const _phoneTop = 0.5, _phoneX = 0.06, _phoneZ = 0.36;

const _phoneUp = 2.8, _phoneDown = 2.6, _phoneTalks = 6.0, _phoneHears = 6.4;

/// When the handset leaves the phone, and is back on it.
const _phoneTake = 0.95;
const _phonePut = (_phoneUp - _phoneTake) * _phoneDown / _phoneUp;

/// The hands' shapes: round the handset.
const phoneHands = <String, Map<String, String>>{
  'phonePickUp': {'R': 'cup'},
  'phoneTalk': {'R': 'cup'},
  'phoneListen': {'R': 'cup'},
  'phoneHangUp': {'R': 'cup'},
  'phonePickUpLeft': {'L': 'cup'},
  'phoneTalkLeft': {'L': 'cup'},
  'phoneListenLeft': {'L': 'cup'},
  'phoneHangUpLeft': {'L': 'cup'},
};

/// The handset of the slim corded phone on its base: in the phone's own
/// space, turned over (what the hand coming down on it holds: its back in
/// the palm), in the place it lies in.
final _handsetLies = () {
  final m = roomObjects
      .firstWhere((t) => t.id == 'ctSlimPhone')
      .shape()
      .moving['handset']!;
  return Matrix4.compose(m.pivot, m.rest!, Vector3.all(1))
    ..multiply(Matrix4.translation(_v(0, 0, 0.026)))
    ..multiply(Matrix4.rotationY(math.pi));
}();

/// Where the phone stands for hand [side] (+1 the left) and how far it is
/// turned (degrees, about Y): its handset lies across, the earpiece to the
/// other hand.
(double, double, double) _phoneAt(double side) =>
    (side * _phoneX, _phoneTop, _phoneZ);
double _phoneTurn(double side) => side * 90;

/// The hand on the handset: [up] metres over where it lies.
Matrix4 _onPhone(HandScene s, double side, double up) {
  final (x, y, z) = _phoneAt(side);
  return Matrix4.translation(s.base(x, y, z) + _v(0, up, 0))
    ..multiply(Matrix4.rotationY(_phoneTurn(side) * math.pi / 180))
    ..multiply(_handsetLies);
}

/// The elbow of an arm with a handset at the ear: low and out.
Vector3 _phoneElbow(double side) => _v(side * 0.42, -1, 0.15);

HandGoal _atEar(HandScene s, double side) {
  final hold = s.phone(side > 0 ? 'L' : 'R');
  return hold.holding(hold.atEar(s), pole: _phoneElbow(side), face: 'ear');
}

/// The handset from the phone to the ear: up off it, before the shoulder,
/// round beside the head and in.
HandGoal? _pickUpHand(HandScene s, double side) {
  final t = s.t, hold = s.phone(side > 0 ? 'L' : 'R');
  final by = _key([(0.1, 0), (0.75, 1)], t);
  if (by <= 0) return null;
  if (t >= _phoneUp - 0.35) return _atEar(s, side);
  final over = _key([(0.1, 0.16), (_phoneTake - 0.05, 0.02), (1.5, 0.2)], t);
  final low = hold.holding(_onPhone(s, side, over));
  final beside = hold.holding(
    hold.atEar(s, out: 0.07 * s.k, up: -0.05 * s.k, ahead: 0.05 * s.k),
  );
  final ear = hold.holding(hold.atEar(s));
  final up = _key([(_phoneTake, 0), (2.05, 1)], t);
  final in_ = _key([(1.75, 0), (_phoneUp - 0.35, 1)], t);
  // (before the shoulder on the way, not through it)
  final round =
      (s.way('chest', _v(0, 0, 1)) * 0.13 + _v(side * 0.05, 0, 0)) *
      (math.sin(math.pi * up) * s.k);
  // (and out round the hip on the way down)
  final clear = _v(side * 0.07 * s.k * math.sin(math.pi * by), 0, 0);
  final at = low.wrist! + clear + (beside.wrist! - low.wrist!) * up + round;
  return HandGoal.joint(
    at + (ear.wrist! - beside.wrist!) * in_,
    _slerp(low.turn!, ear.turn!, up),
    pole: _v(side * 0.8, -0.35, -0.5) * (1 - up) + _phoneElbow(side) * up,
    by: by,
    reach: 0.985,
  );
}

Quaternion _slerp(Quaternion a, Quaternion b, double t) {
  var d = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
  final s = d < 0 ? -1.0 : 1.0;
  d = (d * s).clamp(-1.0, 1.0);
  final o = math.acos(d);
  final (p, q) = o < 1e-4
      ? (1 - t, t)
      : (math.sin((1 - t) * o) / math.sin(o), math.sin(t * o) / math.sin(o));
  return Quaternion(
    a.x * p + b.x * q * s,
    a.y * p + b.y * q * s,
    a.z * p + b.z * q * s,
    a.w * p + b.w * q * s,
  )..normalize();
}

/// The stance every phone move starts and ends in, the handset in the right
/// hand (the head a little over to it).
final _phoneStance = _weight(const [(0, _l), (_phoneUp, _l)]);

final _phonePickUp = BodyScore(
  s: {
    ..._phoneStance,
    'px': [0, 0.03, 0.9, 0.0, 1.9, 0.042],
    'pr': [0, 3, 0.9, 0, 1.9, 4.5],
    'py': [0, -0.012, 0.85, -0.12, 1.05, -0.12, 1.9, -0.012],
    'pz': [0, 0, 0.85, -0.07, 1.05, -0.07, 1.9, 0],
    'pp': [0, 0, 0.85, 34, 1.05, 34, 1.9, 0],
    'pyaw': [0, 0, 0.85, 5, 1.05, 5, 2.0, 0],
  },
  j: {
    'spine': [
      (0, 2, 0, -2),
      (0.85, 12, 3, 0),
      (1.05, 12, 3, 0),
      (2.0, 2, 0, -3),
    ],
    'chest': [
      (0, 2, 0, -2),
      (0.85, 8, 5, 0),
      (1.05, 8, 5, 0),
      (2.0, 2, 0, -2.5),
    ],
    'neck': [(0, 0, 0, 0), (0.8, -8, 0, 0), (1.9, 0, 0, 0)],
    'head': [
      (0, 6, 0, 0),
      (0.6, 8, 0, 0),
      (1.1, 6, 0, 0),
      (1.9, 4, 6, 1),
      (2.45, 2, 0, 6),
      (2.8, 2, 0, 5),
    ],
    ..._armsPlaced,
  },
);

/// Talking (loop): the weight over from one leg to the other, the head
/// going with the words, the free hand turning over low before the belly.
final _phoneTalk = () {
  const w = [(0.0, _l), (2.5, _l), (3.4, _r), (5.0, _r), (6.0, _l)];
  return BodyScore(
    s: {
      ..._weight(w),
      'py': [0, -0.012],
    },
    j: {
      ..._weightTrunk(w),
      'neck': [(0, 0, 0, 0)],
      'head': [
        (0, 2, 0, 5),
        (0.6, 7, 3, 6),
        (1.1, 0, 5, 5),
        (1.8, 6, 6, 7),
        (2.5, 1, 2, 4),
        (3.1, 3, -7, 4),
        (3.6, 2, 6, 5),
        (4.2, 7, 3, 6),
        (5.0, -1, 0, 4),
        (6.0, 2, 0, 5),
      ],
      ..._armsPlaced,
    },
  );
}();

HandGoal? _phoneTalkFree(HandScene s, double side) => _gesture(s, side, const [
  (0.2, 0.05, -0.36, 0.2, 0),
  (0.9, 0.06, -0.24, 0.3, 1),
  (1.5, 0.12, -0.21, 0.32, 1),
  (2.1, 0.05, -0.26, 0.29, 1),
  (2.8, 0.13, -0.2, 0.31, 1),
  (3.6, 0.06, -0.26, 0.28, 1),
  (4.4, 0.05, -0.36, 0.2, 0),
]);

/// Listening (loop): still, the free hand on the hip a while, nods, the
/// eyes off to one side and back.
final _phoneListen = () {
  const w = [(0.0, _l), (1.4, _l), (3.4, 0.8), (5.2, _l), (6.4, _l)];
  return BodyScore(
    s: {
      ..._weight(w),
      'py': [0, -0.012, 3.2, -0.016, 6.4, -0.012],
    },
    j: {
      ..._weightTrunk(w),
      'neck': [(0, 0, 0, 0)],
      'head': [
        (0, 2, 0, 5),
        (0.9, 3, -8, 7),
        (1.5, 9, -8, 7),
        (1.9, 3, -8, 7),
        (2.25, 8, -8, 7),
        (2.7, 3, -8, 7),
        (3.6, 0, 10, 6),
        (4.4, 1, 10, 6),
        (4.9, 8, 4, 6),
        (5.4, 2, 1, 5),
        (6.4, 2, 0, 5),
      ],
      ..._armsPlaced,
    },
  );
}();

HandGoal? _phoneListenFree(HandScene s, double side) =>
    _onHip(s, side, by: _key([(0.5, 0), (1.3, 1), (5.1, 1), (5.9, 0)], s.t));

/// [score] with left and right changed over.
BodyScore _mirrored(BodyScore score) {
  String other(String key) => switch (key[0]) {
    'l' => 'r${key.substring(1)}',
    'r' => 'l${key.substring(1)}',
    _ => key,
  };
  String joint(String key) => key.endsWith('L')
      ? '${key.substring(0, key.length - 1)}R'
      : key.endsWith('R')
      ? '${key.substring(0, key.length - 1)}L'
      : key;
  const across = {'px', 'pr', 'pyaw', 'lx', 'rx'};
  return BodyScore(
    s: {
      for (final MapEntry(:key, :value) in score.s.entries)
        other(key): [
          for (final (i, v) in value.indexed)
            i.isOdd && across.contains(key) ? -v : v,
        ],
    },
    j: {
      for (final MapEntry(:key, :value) in score.j.entries)
        joint(key): [for (final (t, x, y, z) in value) (t, x, -y, -z)],
    },
  );
}

HandGoal? _hangs(HandScene s) => null;

List<Everyday> _phoneMoves(double side) {
  final left = side > 0;
  final id = left ? 'Left' : '', hand = left ? 'left' : 'right';
  BodyScore own(BodyScore s) => left ? _mirrored(s) : s;
  final stand = [
    Furniture('phoneStand', side * _phoneX, _phoneTop, _phoneZ, 0.4, 0.34),
  ];
  Held held({double? take, double? release}) => Held(
    'phoneHandset',
    hand,
    take: take,
    release: release,
    from: take == null ? null : _phoneAt(side),
    to: release == null ? null : _phoneAt(side),
    turn: take == null && release == null ? null : _phoneTurn(side),
    shape: 'cup',
  );
  HandAim? on(HandAim aim, HandAim free, bool forLeft) =>
      forLeft == left ? aim : free;
  Everyday move(
    String name,
    String label,
    double long,
    BodyScore score,
    HandAim aim,
    HandAim free, {
    bool loop = false,
    List<Furniture> furniture = const [],
    required Held held,
    List<(String, double)> cues = const [],
  }) => Everyday(
    '$name$id',
    '$label${left ? ', left hand' : ''}',
    long,
    own(score),
    loop: loop,
    left: on(aim, free, true),
    right: on(aim, free, false),
    furniture: furniture,
    held: [held],
    cues: cues,
    group: 'townThings',
  );
  HandGoal? pick(HandScene s) => _pickUpHand(s, side);
  return [
    move(
      'phonePickUp',
      'Pick up the phone (once)',
      _phoneUp,
      _phonePickUp,
      pick,
      _hangs,
      furniture: stand,
      held: held(take: _phoneTake),
      cues: const [('take', _phoneTake)],
    ),
    move(
      'phoneTalk',
      'Talk on the phone (loop)',
      _phoneTalks,
      _phoneTalk,
      (s) => _atEar(s, side),
      (s) => _phoneTalkFree(s, -side),
      loop: true,
      held: held(),
    ),
    move(
      'phoneListen',
      'Listen on the phone (loop)',
      _phoneHears,
      _phoneListen,
      (s) => _atEar(s, side),
      (s) => _phoneListenFree(s, -side),
      loop: true,
      held: held(),
    ),
    move(
      'phoneHangUp',
      'Hang up the phone (once)',
      _phoneDown,
      _reversed(_phonePickUp, _phoneUp, _phoneDown),
      _reversedAim(pick, _phoneUp, _phoneDown)!,
      _hangs,
      furniture: stand,
      held: held(release: _phonePut),
      cues: const [('hangUp', _phonePut)],
    ),
  ];
}

/// The moves on the phone: the right hand's, then the left's.
final everydayPhone = <Everyday>[..._phoneMoves(-1), ..._phoneMoves(1)];
