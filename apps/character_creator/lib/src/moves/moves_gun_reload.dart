// Loading a gun again, with what the gun itself is loaded by
// (character_kit's GunReload): its magazine or cell out and a new one in,
// a revolver's cylinder swung out, or one round after another. The left
// hand goes from place to place on the gun and to the belt
// ([gunLeftSpots]); what it carries goes with it ([gunThings]).
part of 'moves_gun.dart';

/// A place the left hand goes to: on the gun ([onGun], a point in the
/// gun's own axes at a moment, metres before its size), or by the figure
/// ([onBody], its own axes as [GunFigure.at] has them), or its hold of
/// the gun (neither). [thumb]: which way its thumb points, [back]: which
/// way the back of the hand faces, both in the axes of the place.
class GunSpot {
  const GunSpot.hold() : onGun = null, onBody = null, thumb = null, back = null;
  const GunSpot.gun(this.onGun, this.thumb, this.back) : onBody = null;
  const GunSpot.body(this.onBody, this.thumb, this.back) : onGun = null;
  final Vector3 Function(double t)? onGun;
  final Vector3 Function(GunFigure f)? onBody;
  final Vector3? thumb, back;
  bool get holds => onGun == null && onBody == null;
}

/// The left hand's way from one place to the next, [u] (0 to 1) along it.
typedef GunLeft = ({GunSpot from, GunSpot to, double u});

/// Something loose in a reload, in the gun's own axes: the gun's own
/// [node], or item_kit's [item]. [at]: where it is at a moment while it
/// is on the gun; in the left hand from [taken] to [given]; seen only
/// within [seen].
class GunThing {
  const GunThing({
    this.node,
    this.item,
    required this.at,
    required this.seen,
    this.taken,
    this.given,
  });
  final String? node, item;
  final Matrix4 Function(double t) at;
  final List<(double, double)> seen;
  final double? taken, given;
}

/// The reload clips, by how a gun is loaded, in the order they are played
/// (`gunReloadShell` once a round).
const gunReloadIds = <GunLoad, List<String>>{
  GunLoad.magazine: ['gunReload'],
  GunLoad.cylinder: ['gunReloadCylinder'],
  GunLoad.shells: ['gunReloadStart', 'gunReloadShell', 'gunReloadEnd'],
};

/// Whether [id] is a reload.
bool isGunReload(String id) => gunMoveOf(id).startsWith('gunReload');

double _between(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0);

/// 0 to 1 over [a] to [b], and back over [c] to [d].
double _there(double t, double a, double b, double c, double d) =>
    _between(t, a, b) - _between(t, c, d);

// ---- when

// The magazine: let go, the hand at the belt, back under the gun, in, and
// the slide drawn.
const _mOut = 0.22, _mGone = 0.38, _mBelt = 0.44, _mTake = 0.52;
const _mAt = 0.86, _mIn = 0.98, _mHome = 1.12, _mOff = 1.22;
const _mRack = 1.48, _mPull = 1.54, _mBack = 1.68, _mGo = 1.76;
// (The slide goes home quicker than the hand could follow.)
const _mSnap = 1.8, _mHold = 2.02, _mEnd = 2.2;
// The cylinder.
const _cAt = 0.3, _cOpen = 0.36, _cOut = 0.52, _cUp = 0.7, _cFall = 0.78;
const _cBelt = 0.95, _cTake = 1.03, _cLoad = 1.4, _cIn = 1.5, _cHome = 1.64;
const _cLoose = 1.72, _cSide = 1.88, _cShut = 1.92, _cClosed = 2.04;
const _cHold = 2.3, _cEnd = 2.5;
// One round.
const _sBelt = 0.24, _sTake = 0.31, _sAt = 0.54, _sIn = 0.57, _sHome = 0.66;
const _sEnd = 0.76;
// Two barrels tipped open at the start, and shut at the end.
const _tOpen = 0.36, _tShut = 0.36;

/// The cues of reload [id] of [gun]: what happens when.
List<(double, String)> gunReloadCues(String id, GunInfo gun) {
  final rack = gun.reload.rack;
  // (Two barrels are tipped open, their empty cases out, and shut again.)
  if (gun.pivots.containsKey('tipping')) {
    return switch (gunMoveOf(id)) {
      'gunReloadStart' => const [(0.12, 'open'), (_tOpen, 'casesOut')],
      'gunReloadShell' => const [(_sTake, 'take'), (_sHome, 'roundIn')],
      'gunReloadEnd' => const [(_tShut, 'shut'), (0.6, 'ready')],
      _ => const [],
    };
  }
  return switch (gunMoveOf(id)) {
    'gunReload' => [
      (_mGone, 'magazineOut'),
      (_mTake, 'take'),
      (_mHome, 'magazineIn'),
      if (rack != null) (_mGo, 'rack'),
      (rack != null ? _mHold : _mRack, 'ready'),
    ],
    'gunReloadCylinder' => const [
      (_cOpen, 'open'),
      (_cFall, 'casesOut'),
      (_cTake, 'take'),
      (_cHome, 'roundsIn'),
      (_cLoose, 'loaderOut'),
      (_cClosed, 'shut'),
      (_cHold, 'ready'),
    ],
    'gunReloadShell' => const [(_sTake, 'take'), (_sHome, 'roundIn')],
    'gunReloadEnd' => [
      if (rack != null) (0.4, 'rack'),
      (rack != null ? 0.72 : 0.4, 'ready'),
    ],
    _ => const [],
  };
}

/// How far the gun's own parts have moved in reload [id], as its shot
/// tells them.
Map<String, List<(double, double)>> gunReloadParts(String id, GunInfo gun) {
  final rack = gun.reload.rack;
  if (gun.pivots.containsKey('tipping')) {
    return switch (gunMoveOf(id)) {
      'gunReloadStart' => const {
        'tipping': [(0.1, 0), (_tOpen, 1)],
      },
      'gunReloadShell' => const {
        'tipping': [(0, 1)],
      },
      'gunReloadEnd' => const {
        'tipping': [(0.14, 1), (_tShut, 0)],
      },
      _ => const {},
    };
  }
  if (rack == null) return const {};
  return switch (gunMoveOf(id)) {
    'gunReload' => {
      rack: const [(_mPull, 0), (_mBack, 1), (_mGo, 1), (_mSnap, 0)],
    },
    'gunReloadEnd' => {
      rack: const [(0.28, 0), (0.42, 1), (0.48, 1), (0.62, 0)],
    },
    _ => const {},
  };
}

/// The left hand's shapes in [id]: at its start, then each change.
List<(double, String)> gunLeftShapes(String id) => switch (gunMoveOf(id)) {
  'gunReload' => const [
    (0, 'fist'),
    (0.14, 'relaxed'),
    (_mTake, 'fist'),
    (_mOff + 0.03, 'relaxed'),
    (_mRack, 'fist'),
    (_mGo, 'relaxed'),
    (_mHold - 0.06, 'fist'),
  ],
  'gunReloadCylinder' => const [
    (0, 'fist'),
    (0.14, 'relaxed'),
    (_cTake, 'fist'),
    (_cLoose, 'relaxed'),
    (_cHold - 0.06, 'fist'),
  ],
  'gunReloadStart' => const [(0, 'fist'), (0.12, 'relaxed')],
  'gunReloadShell' => const [
    (0, 'relaxed'),
    (_sTake, 'fist'),
    (_sHome, 'relaxed'),
  ],
  'gunReloadEnd' => const [(0, 'relaxed'), (0.18, 'fist')],
  _ => const [(0, 'fist')],
};

/// How far out what goes in is: 1 all of its way, 0 home.
double _outAt(String id, double t) => switch (gunMoveOf(id)) {
  'gunReload' =>
    t < _mTake
        ? math.pow(_between(t, _mOut, _mGone), 2).toDouble()
        : 1 - _ease(_between(t, _mIn, _mHome)),
  'gunReloadCylinder' => 1 - _ease(_between(t, _cIn, _cHome)),
  'gunReloadShell' => 1 - _ease(_between(t, _sIn, _sHome)),
  _ => 1,
};

double _swingAt(double t) => _ease(_there(t, _cOpen, _cOut, _cShut, _cClosed));

/// What is loose in reload [id] of [gun].
List<GunThing> gunThings(String id, GunInfo gun) {
  final r = gun.reload;
  Matrix4 seated(double t) =>
      Matrix4.compose(r.home + r.out * _outAt(id, t), r.turn, Vector3.all(1));
  // (A rocket is the gun's own part: gone with the shot, until another is
  // put in.)
  if (gun.pivots['rocket'] case final at?) {
    final (seen, home) = switch (gunMoveOf(id)) {
      'gunFire' => (const [(0.0, gunFireAt)], true),
      'gunEmpty' || 'gunReloadStart' => (const <(double, double)>[], true),
      'gunReloadShell' => (const [(_sTake, _sEnd)], false),
      'gunReloadEnd' => (const [(0.0, 1.0)], true),
      _ => (null, true),
    };
    if (seen == null) return const [];
    return [
      GunThing(
        node: 'rocket',
        at: home ? (t) => Matrix4.translation(at) : seated,
        seen: seen,
        taken: home ? null : _sTake,
        given: home ? null : _sIn,
      ),
    ];
  }
  switch (gunMoveOf(id)) {
    case 'gunReload':
      if (r.node case final node?) {
        return [
          GunThing(
            node: node,
            at: seated,
            taken: _mTake,
            given: _mIn,
            seen: const [(0, _mGone), (_mTake, _mEnd)],
          ),
        ];
      }
      return [
        GunThing(item: r.spent, at: seated, seen: const [(_mOut, _mGone)]),
        GunThing(
          item: r.item,
          at: seated,
          taken: _mTake,
          given: _mIn,
          seen: const [(_mTake, _mHome)],
        ),
        // (Under a grip the gun's own part is the magazine's foot.)
        if (gun.pivots['magazine'] case final at?)
          GunThing(
            node: 'magazine',
            at: (t) => Matrix4.translation(at),
            seen: const [(0, _mOut), (_mHome, _mEnd)],
          ),
      ];
    case 'gunReloadCylinder':
      final at = gun.pivots['cylinder']!;
      return [
        GunThing(
          node: 'cylinder',
          at: (t) => gunSwing(_swingAt(t)) * Matrix4.translation(at) as Matrix4,
          seen: const [(0, _cEnd)],
        ),
        GunThing(
          item: r.item,
          at: (t) => gunSwing(1) * seated(t) as Matrix4,
          taken: _cTake,
          given: _cIn,
          seen: const [(_cTake, _cHome)],
        ),
        GunThing(
          item: r.spent,
          at: (t) => gunSwing(1) * seated(_cHome) as Matrix4,
          seen: const [(_cHome, _cLoose)],
        ),
      ];
    case 'gunReloadShell':
      return [
        for (final x
            in r.rounds == 2
                ? const [gunTwinApart, -gunTwinApart]
                : const [0.0])
          GunThing(
            item: r.item,
            at: (t) =>
                Matrix4.translation(Vector3(x, 0, 0)) * seated(t) as Matrix4,
            taken: _sTake,
            given: _sIn,
            seen: const [(_sTake, _sHome)],
          ),
      ];
  }
  return const [];
}

/// Where the left hand is in reload [id] of [gun] at [t].
GunLeft gunLeftAt(String id, GunInfo gun, double t) {
  final all = gunLeftSpots(id, gun);
  if (t <= all.first.$1) return (from: all.first.$2, to: all.first.$2, u: 1);
  for (var i = 1; i < all.length; i++) {
    final (a, from) = all[i - 1];
    final (b, to) = all[i];
    if (t < b) return (from: from, to: to, u: _ease((t - a) / (b - a)));
  }
  return (from: all.last.$2, to: all.last.$2, u: 1);
}

/// The places the left hand goes to in reload [id] of [gun], and when.
List<(double, GunSpot)> gunLeftSpots(String id, GunInfo gun) {
  final r = gun.reload;
  final aim = gun.aim, left = Vector3(1, 0, 0), up = aim.cross(left);
  const hold = GunSpot.hold();
  final belt = GunSpot.body(
    // (A rocket and a pair of shells are carried higher, at the side: less
    // far to swing them.)
    (f) => gun.pivots['rocket'] == null && r.rounds == 1
        ? f.at(f.hx * 1.2, -0.9, 0.2)
        : f.at(f.hx * 1.2, -0.58, 0.33),
    Vector3(0, 0.5, 0.85),
    Vector3(1, 0.1, 0),
  );
  Matrix4 swung(double t) =>
      gunMoveOf(id) == 'gunReloadCylinder' ? gunSwing(1) : Matrix4.identity();
  // (On what goes in, wherever that is.)
  final load = GunSpot.gun(
    (t) => swung(t).transformed3(r.hand + r.out * _outAt(id, t)),
    r.gripAlong,
    // (A round is thumbed in from under, the palm up; two are pushed into
    // open barrels from over them, the palm down.)
    r.rounds == 2
        ? up + left * 0.5
        : r.kind == GunLoad.shells
        ? left * 0.6 - up
        : left,
  );
  // (Over the top of a slide, or on a bolt's own handle.)
  final top = r.rack == 'slide' ? 0.034 : 0.012;
  GunSpot over(Vector3 at, double draw) => GunSpot.gun(
    (t) {
      final k = _between(t, _mPull, _mBack);
      return at + up * top - aim * (0.012 + draw * k);
    },
    -aim,
    up,
  );
  switch (gunMoveOf(id)) {
    case 'gunReload':
      final rack = r.rack;
      return [
        (0, hold),
        (0.12, hold),
        (_mBelt, belt),
        (_mTake + 0.03, belt),
        (_mAt, load),
        (_mOff, load),
        if (rack == 'slide' || rack == 'bolt') ...[
          (_mRack, over(gun.pivots[rack]!, gun.moves[rack]!.amount)),
          (_mGo, over(gun.pivots[rack]!, gun.moves[rack]!.amount)),
          (_mHold, hold),
        ] else
          (_mRack, hold),
      ];
    case 'gunReloadCylinder':
      final side = GunSpot.gun(
        (t) =>
            gunSwing(_swingAt(t)).transformed3(gun.pivots['cylinder']!) +
            left * 0.045,
        up,
        left,
      );
      return [
        (0, hold),
        (0.1, hold),
        (_cAt, side),
        (_cOut, side),
        (_cBelt, belt),
        (_cTake + 0.04, belt),
        (_cLoad, load),
        (_cLoose, load),
        (_cSide, side),
        (_cClosed, side),
        (_cHold, hold),
      ];
    case 'gunReloadStart':
      return [(0, hold), (0.08, hold), (0.42, load)];
    case 'gunReloadShell':
      return [
        (0, load),
        (_sBelt, belt),
        (_sTake + 0.02, belt),
        (_sAt, load),
        (_sHome + 0.02, load),
        (_sEnd, load),
      ];
    case 'gunReloadEnd':
      return [(0, load), (0.24, hold)];
  }
  return const [(0, hold)];
}

/// Where reload [id] holds the gun: before the chest, tipped to show the
/// left hand where it is loaded, and back to the aim.
GunPose _loading(String id, double t, GunFigure f) {
  final aim = _aimed(f);
  // (Loaded into its grip it is held out as a pistol is, long or not: close
  // to the chest the other hand has no room under it.)
  final by = f.long && f.gun.info?.reload.item != 'pistolMagazine'
      ? f.at(-f.hx * 0.7, -0.3, 0.42)
      : f.at(-f.hx * 0.25, -0.16, 0.6);
  // (Before the chest: tipped aside, level, muzzle up, muzzle down.)
  final tip = GunPose(by, Vector3(0.3, 0.32, 1), up: Vector3(-0.4, 1, 0));
  final flat = GunPose(by, Vector3(0.12, 0.06, 1), up: Vector3(-0.1, 1, 0));
  final high = GunPose(
    by + Vector3(0, -0.03, 0.02) * f.size,
    Vector3(0.15, 1, 0.45),
    up: Vector3(0, 0.45, -1),
  );
  final low = GunPose(
    by + Vector3(0.02, -0.05, 0.05) * f.size,
    Vector3(0.25, -0.45, 1),
    up: Vector3(-0.15, 1, 0.45),
  );
  // (What is loaded from ahead is stood up close by, its mouth in reach.)
  final side = f.gun.info?.pivots['rocket'] != null
      ? GunPose(
          f.at(-f.hx * 0.75, -0.55, 0.32),
          Vector3(0.34, 0.8, 0.8),
          up: Vector3(-0.35, 0.8, -0.7),
        )
      : GunPose(by, Vector3(0.28, 0.14, 1), up: Vector3(-0.75, 1, 0));
  final keys = switch (gunMoveOf(id)) {
    'gunReload' => [
      (0.0, aim), (0.24, tip), (_mOff, tip), (_mRack, flat), //
      (_mGo, flat), (_mEnd - 0.06, aim),
    ],
    'gunReloadCylinder' => [
      (0.0, aim), (_cAt, flat), (_cOut, flat), (_cUp, high), //
      (_cFall + 0.06, high), (_cTake + 0.12, low), (_cLoose, low),
      (_cShut, flat), (_cClosed, flat), (_cEnd - 0.06, aim),
    ],
    'gunReloadStart' => [(0.0, aim), (0.38, side)],
    'gunReloadEnd' => [(0.0, side), (0.26, flat), (0.56, flat), (0.84, aim)],
    _ => [(0.0, side)],
  };
  return _loaded(
    id,
    t,
    f,
    _through(keys, t),
    poleR: f.long ? Vector3(-1, -0.8, -0.1) : null,
  );
}

/// The gun on its way through [keys] at [t].
GunPose _through(List<(double, GunPose)> keys, double t) {
  var p = keys.last.$2;
  for (var i = keys.length - 1; i > 0; i--) {
    final (a, from) = keys[i - 1];
    final (b, to) = keys[i];
    if (t >= b) break;
    final u = _ease((t - a) / (b - a));
    Vector3 mix(Vector3 x, Vector3 y) =>
        x.normalized() * (1 - u) + y.normalized() * u;
    p = GunPose(
      from.grip * (1 - u) + to.grip * u,
      mix(from.aim, to.aim),
      up: mix(from.up, to.up),
    );
  }
  return p;
}

/// [p] with what reload [id] does to the gun and the left hand at [t].
GunPose _loaded(
  String id,
  double t,
  GunFigure f,
  GunPose p, {
  Vector3? poleR,
  Vector3? poleL,
}) {
  // (A magazine or a round pushed home lifts the gun a little; a slide
  // drawn back pulls it.)
  final push = switch (gunMoveOf(id)) {
    'gunReload' => _there(t, _mHome - 0.03, _mHome, _mHome, _mHome + 0.12),
    'gunReloadShell' => _there(t, _sHome - 0.04, _sHome, _sHome, _sEnd),
    'gunReloadCylinder' => _there(t, _cShut, _cClosed, _cClosed, 2.16),
    _ => 0.0,
  };
  final gun = f.gun.info;
  return GunPose(
    p.grip + Vector3(0, 0.014, 0) * (push * f.size),
    p.aim,
    up: p.up,
    pump: id == 'gunReloadEnd' && gun != null && gun.reload.rack == 'pump'
        ? _along(gunReloadParts(id, gun)['pump']!, t)
        : 0,
    left: gun == null ? null : gunLeftAt(id, gun, t),
    poleR: poleR,
    poleL: poleL,
  );
}

/// The body in a reload: the eyes on the hands, up again for the aim.
Move _reload(String id, String label, double d, double Function(double t) at) =>
    _move(id, label, d, (t) {
      final look = _ease(at(t));
      return _body(
        turn: -14 + 6 * look,
        bend: 6 - 1.5 * look,
        nod: 1 + 19 * look,
        tilt: 4 * look,
      );
    });

final _reloadMoves = <Move>[
  _reload(
    'gunReload',
    'Gun: reload, a magazine or cell (once; gun)',
    _mEnd,
    (t) => _there(t, 0.04, 0.32, _mGo, _mEnd - 0.08),
  ),
  _reload(
    'gunReloadCylinder',
    'Gun: reload a revolver (once; gun)',
    _cEnd,
    (t) => _there(t, 0.04, 0.32, _cClosed, _cEnd - 0.08),
  ),
  _reload(
    'gunReloadStart',
    'Gun: reload one by one, start (once; gun)',
    0.5,
    (t) => _between(t, 0.04, 0.4),
  ),
  _reload(
    'gunReloadShell',
    'Gun: reload one round (loop; gun)',
    _sEnd,
    (t) => 1,
  ),
  _reload(
    'gunReloadEnd',
    'Gun: reload one by one, end (once; gun)',
    0.9,
    (t) => 1 - _between(t, 0.3, 0.82),
  ),
];
