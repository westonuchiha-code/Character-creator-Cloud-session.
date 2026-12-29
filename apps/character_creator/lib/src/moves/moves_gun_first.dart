// The gun moves seen from the character's own eyes, for a first-person
// game: the same guns, shots and reloads as moves_gun.dart, the gun put
// before the eye instead of before the body. The body and the head stand
// still, so the eye stays where the file's camera is; only the arms move.
//
//   fpIdle        the gun held low before the right eye (loop, a breath)
//   fpAim         its sights up on the middle of the view (loop)
//   fpFire        one shot from fpIdle and back; fpAimFire from fpAim
//   fpFireHold    the trigger held (loop); fpAimFireHold on the sights
//   fpEmpty       the trigger of an empty gun, from fpIdle
//   fpReload…     the reloads, from fpIdle and back
//
// Made and exported only in the first-person file (first_person.dart).
part of 'moves_gun.dart';

/// The gun move each first-person move is the view of.
const firstPersonOf = <String, String>{
  'fpIdle': 'gunReady',
  'fpAim': 'gunAim',
  'fpFire': 'gunFire',
  'fpAimFire': 'gunFire',
  'fpFireHold': 'gunFireHold',
  'fpAimFireHold': 'gunFireHold',
  'fpEmpty': 'gunEmpty',
  'fpReload': 'gunReload',
  'fpReloadCylinder': 'gunReloadCylinder',
  'fpReloadStart': 'gunReloadStart',
  'fpReloadShell': 'gunReloadShell',
  'fpReloadEnd': 'gunReloadEnd',
};

/// [id], or the gun move it is the first-person view of.
String gunMoveOf(String id) => firstPersonOf[id] ?? id;

/// Where gun move [id] (first-person or not) puts the gun; none: not a
/// gun's move.
GunHold? gunHoldOf(String id) => gunHolds[id] ?? _firstHolds[id];

/// The first-person moves [gun] plays, in order.
List<String> firstPersonIds(GunInfo gun) => [
  for (final e in firstPersonOf.entries)
    if (gunPlays(e.value, gun)) e.key,
];

/// The gun held from the hip as the eye sees it: low on the right,
/// pointing where the eye looks.
GunPose _firstHip(
  GunFigure f, {
  double climb = 0,
  double back = 0,
  double y = 0,
  double pump = 0,
}) => _firstAt(
  f,
  f.long ? Vector3(-0.1, -0.19, 0.2) : Vector3(-0.1, -0.165, 0.4),
  climb: climb,
  back: back,
  y: y,
  pump: pump,
);

/// Its top just under the middle of the view.
GunPose _firstSights(
  GunFigure f, {
  double climb = 0,
  double back = 0,
  double y = 0,
  double pump = 0,
}) => _firstAt(
  f,
  Vector3(0, -(f.gun.top + 0.004) / f.size, f.long ? 0.19 : 0.42),
  climb: climb,
  back: back,
  y: y,
  pump: pump,
);

GunPose _firstAt(
  GunFigure f,
  Vector3 at, {
  required double climb,
  required double back,
  required double y,
  required double pump,
}) {
  final a = climb * math.pi / 180;
  return GunPose(
    f.eye + (at + Vector3(0, y, 0)) * f.size - Vector3(0, 0, back),
    Vector3(0, math.sin(a), math.cos(a)),
    pump: pump,
    poleR: Vector3(-0.7, -1, -0.2),
    poleL: Vector3(0.7, -1, -0.2),
  );
}

typedef _FirstAt = GunPose Function(
  GunFigure f, {
  double climb,
  double back,
  double y,
  double pump,
});

/// A shot's kick [k], as the eye sees it: more back than up (the view
/// itself is the game's to kick, by the gun's own `shot.recoil`).
GunPose _firstShot(GunFigure f, _FirstAt at, double k, {double pump = 0}) => at(
  f,
  pump: pump,
  climb: k * (f.gun.info?.shot.climb ?? 14) * 0.6,
  back: k * (f.gun.info?.shot.back ?? 0.02) * 1.5 * f.gun.scale,
  y: k * 0.008 - pump * 0.012,
);

double _breath(double t) => 0.003 * math.sin(t / 2.4 * 2 * math.pi);

GunHold _firstFire(_FirstAt at) => (t, f) {
  final pump = _pump(f, t - gunFireAt);
  return _firstShot(f, at, _kick(f, t - gunFireAt), pump: pump);
};

GunHold _firstHold(_FirstAt at) => (t, f) {
  var k = 0.0;
  for (var i = -2; i < gunHoldShots; i++) {
    k = math.max(k, _kick(f, t - i * gunHoldEvery));
  }
  return _firstShot(f, at, k);
};

final _firstHolds = <String, GunHold>{
  'fpIdle': (t, f) => _firstHip(f, y: _breath(t)),
  'fpAim': (t, f) => _firstSights(f, y: _breath(t) * 0.35),
  'fpFire': _firstFire(_firstHip),
  'fpAimFire': _firstFire(_firstSights),
  'fpFireHold': _firstHold(_firstHip),
  'fpAimFireHold': _firstHold(_firstSights),
  'fpEmpty': (t, f) {
    final dip = t < gunClickAt
        ? _ease(t / gunClickAt)
        : 1 - _ease((t - gunClickAt) / 0.14);
    final look = _ease((t - 0.34) / 0.2) - _ease((t - 0.8) / 0.25);
    final p = _firstHip(f, climb: -3 * dip + 12 * look, y: 0.03 * look);
    return GunPose(
      p.grip,
      p.aim,
      up: Vector3(0.6 * look, 1, 0),
      poleR: p.poleR,
      poleL: p.poleL,
    );
  },
  for (final e in firstPersonOf.entries)
    if (isGunReload(e.value)) e.key: (t, f) => _firstLoading(e.value, t, f),
};

/// Where reload [id] holds the gun before the eye: up and tipped, so that
/// where it is loaded is in the view.
GunPose _firstLoading(String id, double t, GunFigure f) {
  final hip = _firstHip(f);
  GunPose at(Vector3 p, Vector3 aim, Vector3 up) =>
      GunPose(f.eye + p * f.size, aim, up: up);
  final long = f.long;
  final tip = at(
    long ? Vector3(-0.1, -0.13, 0.36) : Vector3(-0.07, -0.08, 0.44),
    Vector3(0.18, 0.42, 1),
    Vector3(-0.5, 1, 0),
  );
  final flat = at(
    long ? Vector3(-0.1, -0.17, 0.32) : Vector3(-0.07, -0.15, 0.44),
    Vector3(0.14, 0.06, 1),
    Vector3(-0.15, 1, 0),
  );
  final open = at(
    Vector3(-0.07, -0.13, 0.44),
    Vector3(0.12, 0.12, 1),
    Vector3(0.35, 1, 0),
  );
  final high = at(
    Vector3(-0.07, -0.1, 0.44),
    Vector3(0.1, 1, 0.4),
    Vector3(0, 0.4, -1),
  );
  final low = at(
    Vector3(-0.05, -0.08, 0.44),
    Vector3(0.2, -0.5, 1),
    Vector3(0, 1, 0.5),
  );
  // (What is loaded from ahead is stood up, its mouth before the eye.)
  final side = f.gun.info?.pivots['rocket'] != null
      ? at(
          Vector3(-0.17, -0.4, 0.34),
          Vector3(0.24, 0.85, 0.5),
          Vector3(-0.35, 0.5, -0.85),
        )
      : f.gun.info?.pivots['tipping'] != null
      // (The open barrels up before the eye, their ends in view.)
      ? at(
          Vector3(-0.12, -0.17, 0.36),
          Vector3(0.12, 0.42, 1),
          Vector3(-0.12, 1, -0.4),
        )
      : at(
          Vector3(-0.1, -0.12, 0.36),
          Vector3(0.24, 0.16, 1),
          Vector3(-0.9, 1, 0),
        );
  final p = _through(switch (id) {
    'gunReload' => [
      (0.0, hip), (0.24, tip), (_mOff, tip), (_mRack, flat), //
      (_mGo, flat), (_mEnd - 0.06, hip),
    ],
    'gunReloadCylinder' => [
      (0.0, hip), (_cAt, open), (_cOut, open), (_cUp, high), //
      (_cFall + 0.06, high), (_cTake + 0.12, low), (_cLoose, low),
      (_cShut, open), (_cClosed, open), (_cEnd - 0.06, hip),
    ],
    'gunReloadStart' => [(0.0, hip), (0.38, side)],
    'gunReloadEnd' => [(0.0, side), (0.26, flat), (0.56, flat), (0.84, hip)],
    _ => [(0.0, side)],
  }, t);
  return _loaded(
    id,
    t,
    f,
    p,
    poleR: Vector3(-0.7, -1, -0.2),
    poleL: Vector3(0.7, -1, -0.2),
  );
}

/// The first-person moves: the body leant into the gun so both arms reach
/// it, and every joint of it still (the arms are solved on the gun). The
/// eye stays where it is as the figure stands: no head is in the file.
final firstPersonMoves = <Move>[
  for (final (id, label, d) in const [
    ('fpIdle', 'idle (loop)', 2.4),
    ('fpAim', 'on the sights (loop)', 2.4),
    ('fpFire', 'one shot (once)', 0.8),
    ('fpAimFire', 'one shot on the sights (once)', 0.8),
    ('fpFireHold', 'trigger held (loop)', 0.4),
    ('fpAimFireHold', 'trigger held on the sights (loop)', 0.4),
    ('fpEmpty', 'empty, a click (once)', 1.1),
    ('fpReload', 'reload, a magazine or cell (once)', _mEnd),
    ('fpReloadCylinder', 'reload a revolver (once)', _cEnd),
    ('fpReloadStart', 'reload one by one, start (once)', 0.5),
    ('fpReloadShell', 'reload one round (loop)', _sEnd),
    ('fpReloadEnd', 'reload one by one, end (once)', 0.9),
  ])
    _move(
      id,
      'First person: $label',
      d,
      (t) => {
        'spine': (8, -11, 0),
        'chest': (7, -14, 0),
        for (final j in const [
          'neck', 'head', 'upperArmL', 'upperArmR', //
          'lowerArmL', 'lowerArmR', 'handL', 'handR',
        ])
          j: (0, 0, 0),
      },
    ),
];
