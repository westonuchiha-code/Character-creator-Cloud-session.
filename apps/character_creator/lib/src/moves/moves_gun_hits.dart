part of 'moves_gun.dart';

// Being hit with a gun in the hands: the blows every character takes
// ([_gunHits]: a hit, a heavy one, winded, knocked back), from gunReady and
// back to it. The gun goes with the chest, both hands on it, its muzzle
// flung up a little further by the blow.

/// The gun move of each blow.
const _gunHits = {
  'gunHit': 'hit',
  'gunHitHeavy': 'hitHeavy',
  'gunHurt': 'hurt',
  'gunKnockedBack': 'knockedBack',
};

/// Whether [id] is being hit with a gun in the hands.
bool isGunHit(String id) => _gunHits.containsKey(id);

/// What the gun in a right hand goes with as the body moves: the figure it
/// is on and its chest (moves.dart, as a clip is built).
final gunBearer = Expando<(Node root, Node chest)>();

/// Where [gun]'s bearer's chest is, and where it was when the gun was first
/// asked about (the start of the clip).
(Matrix4 now, Matrix4 start) _chestOf(HeldGun gun) {
  final (root, chest) = gun.bearer ?? (null, null);
  final now = Matrix4.identity();
  root?.visit(Matrix4.identity(), (n, w) {
    if (identical(n, chest)) now.setFrom(w);
  });
  return (now, gun.chestStart ??= now.clone());
}

final _blows = {
  for (final m in [...jrpgMoves, ...remixMoves])
    if (_gunHits.containsValue(m.id)) m.id: m,
};

/// [m]'s pose at [t].
Pose _poseAt(Move m, double t) {
  final k = m.keys;
  var i = k.lastIndexWhere((e) => e.$1 <= t);
  if (i < 0) i = 0;
  if (i >= k.length - 1) return k.last.$2;
  return lerpPose(
    k[i].$2,
    k[i + 1].$2,
    ((t - k[i].$1) / (k[i + 1].$1 - k[i].$1)).clamp(0.0, 1.0),
  );
}

/// The hold of gun move [id]: as gunReady starts, going with the chest and
/// turning half as far (all the way, a body thrown back would have the gun
/// in its face).
GunPose _hitHold(String id, double t, GunFigure f) {
  final p = gunHolds['gunReady']!(0, f);
  final (now, start) = _chestOf(f.gun);
  final whole =
      (Quaternion.fromRotation(now.getRotation()) *
            Quaternion.fromRotation(start.getRotation()).conjugated())
        ..normalize();
  final half = Quaternion(
    whole.x,
    whole.y,
    whole.z,
    whole.w + (whole.w < 0 ? -1 : 1),
  )..normalize();
  final turn = Matrix4.compose(Vector3.zero(), half, Vector3.all(1));
  // (The muzzle goes on up when the body stops, and comes back.)
  final fling = math.sin(math.pi * ((t - 0.02) / 0.4).clamp(0.0, 1.0));
  return GunPose(
    now.getTranslation() + turn.transformed3(p.grip - start.getTranslation()),
    turn.transformed3(p.aim.clone()) + Vector3(0, 0.2 * fling, 0),
    up: turn.transformed3(p.up.clone()),
  );
}

final _hitMoves = <Move>[
  for (final MapEntry(key: id, value: of) in _gunHits.entries)
    () {
      final m = _blows[of]!, from = readyStance(), to = _readyBody(0);
      final start = m.keys.first.$2, d = m.duration;
      return _move(
        id,
        'Gun: ${switch (id) {
          'gunHit' => 'getting hit',
          'gunHitHeavy' => 'heavy hit, staggering',
          'gunHurt' => 'hit, stumbling',
          _ => 'knocked back',
        }} (once; gun)',
        d,
        (t) => {
          ..._poseAt(m, t),
          // (The trunk from the way it stands with a gun.)
          for (final j in const ['spine', 'chest', 'neck', 'head'])
            j: _plus(_poseAt(m, t)[j], to[j], start[j] ?? from[j]),
          'handL': (0, 0, 0),
          'handR': (0, 0, 0),
        },
      );
    }(),
];

(double, double, double) _plus(
  (double, double, double)? a,
  (double, double, double)? b,
  (double, double, double)? less,
) {
  const o = (0.0, 0.0, 0.0);
  final (p, q, r) = (a ?? o, b ?? o, less ?? o);
  return (p.$1 + q.$1 - r.$1, p.$2 + q.$2 - r.$2, p.$3 + q.$3 - r.$3);
}
