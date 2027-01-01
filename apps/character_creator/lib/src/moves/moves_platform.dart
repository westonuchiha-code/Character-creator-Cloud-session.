// The moves a 3D platformer needs beyond the walk, run, jumps and climbs:
//
//  * in the air: a second jump with a tucked flip, and one without; a long
//    jump out of the run;
//  * on the feet: turning round in a run, teetering on an edge, walking
//    crouched, crawling;
//  * on a wall beside the body: sliding down it and kicking off it, the
//    wall on the left or on the right.
//
// The poses are written pose by pose for the base figure (moves_planted
// .dart). Each move begins as the move it follows (`from`) and ends as the
// one a game plays next (`next`): the run, the fall or standing. A hand or
// foot on something is then put on it on every figure (fitPlatform, from
// buildClip), and the numbers a game needs are in the clip's extras
// (glb_moves.dart: platformExtras; EXPORTS.md "Platformer moves").
part of 'moves_remix.dart';

/// The platformer moves' ids, in the order the Moves page lists them.
const platformIds = [
  'doubleJump', 'secondHop', 'longJump', //
  'wallSlideLeft', 'wallSlideRight', 'wallKickLeft', 'wallKickRight',
  'runTurn', 'teeterFront', 'teeterBack', 'crouchWalk', 'crawl',
  'swimIdle', 'swimForward', 'swimUnder', 'swimOut',
  'ledgeQuickUp', 'ledgeQuickUpRun', 'ledgeJumpUp', 'ledgeJumpUpRun', //
  'landHard', 'glideHang', //
  'groundPoundStart', 'groundPoundFall', 'groundPoundLand',
];

/// Those whose arms and legs are held by something all the way (a bar, a
/// bank): left as they are put there.
const platformHung = [
  'swimOut', 'glideHang', //
  'ledgeQuickUp', 'ledgeQuickUpRun', 'ledgeJumpUp', 'ledgeJumpUpRun',
];

/// The group of the game set each is in (glb_moves.dart).
const platformGroups = <String, String>{
  'doubleJump': 'jump',
  'secondHop': 'jump',
  'longJump': 'jump',
  'wallSlideLeft': 'jump',
  'wallSlideRight': 'jump',
  'wallKickLeft': 'jump',
  'wallKickRight': 'jump',
  'runTurn': 'locomotion',
  'teeterFront': 'idle',
  'teeterBack': 'idle',
  'crouchWalk': 'locomotion',
  'crawl': 'locomotion',
  'swimIdle': 'swim',
  'swimForward': 'swim',
  'swimUnder': 'swim',
  'swimOut': 'swim',
  'ledgeQuickUp': 'world',
  'ledgeQuickUpRun': 'world',
  'ledgeJumpUp': 'world',
  'ledgeJumpUpRun': 'world',
  'landHard': 'jump',
  'glideHang': 'jump',
  'groundPoundStart': 'jump',
  'groundPoundFall': 'jump',
  'groundPoundLand': 'jump',
};

/// Whether a hand or foot of move [id] is put on something.
bool platformHeld(String id) =>
    _platformHolds.containsKey(id) || platformHung.contains(id);

/// What each move follows and what a game plays after it: the clip and how
/// far into it (seconds). (A loop goes on as long as the game likes.)
const platformJoins =
    <String, ({(String, double)? from, (String, double)? next})>{
      'doubleJump': (from: null, next: ('fall', 0)),
      'secondHop': (from: null, next: ('fall', 0)),
      'longJump': (from: ('run', 0.31), next: ('run', 0.32)),
      'runTurn': (from: ('run', 0.31), next: ('run', 0.55)),
      'crouchWalk': (from: ('crouch', 0.8), next: null),
      'swimOut': (from: ('swimIdle', 0), next: ('idle', 0)),
      'ledgeQuickUp': (from: ('ledgeHang', 0), next: ('idle', 0)),
      'ledgeQuickUpRun': (from: ('ledgeHang', 0), next: ('run', _quickRunIn)),
      'ledgeJumpUp': (from: null, next: ('idle', 0)),
      'ledgeJumpUpRun': (from: null, next: ('run', _quickRunIn)),
      'landHard': (from: ('fall', 0), next: ('idle', 0)),
      'groundPoundStart': (from: ('fall', 0), next: ('groundPoundFall', 0)),
      'groundPoundFall': (
        from: ('groundPoundStart', 0.5),
        next: ('groundPoundLand', 0),
      ),
      'groundPoundLand': (from: ('groundPoundFall', 0), next: ('idle', 0)),
      'wallSlideLeft': (from: ('fall', 0), next: null),
      'wallSlideRight': (from: ('fall', 0), next: null),
      'wallKickLeft': (from: ('wallSlideLeft', 0), next: ('fall', 0)),
      'wallKickRight': (from: ('wallSlideRight', 0), next: ('fall', 0)),
    };

// ------------------------------------------------------------- the toolkit

const _pBack = Arm((0.4, -0.75, -0.65), (0.25, -0.8, -0.35));
const _pUp = Arm((0.35, 1, 0.1), (0.05, 1, 0.15));
const _pUpWide = Arm((0.8, 0.8, 0.05), (0.45, 1, 0.1));
const _pWide = Arm((1, 0.1, 0.1), (1, 0.3, 0.2));
const _pTuck = Arm((0.35, -0.75, 0.75), (-0.05, -0.55, 0.85));

/// [m] beginning as [from] and ending as [to] (each a pose by the clip's
/// own time), going over to its own poses in [inFor] and out of them in
/// [outFor] seconds.
Move _joined(
  Move m, {
  Pose Function(double t)? from,
  double inFor = 0.12,
  Pose Function(double t)? to,
  double outFor = 0.15,
}) {
  final d = m.duration;
  return Move(
    m.id,
    m.label,
    d,
    [
      for (final (t, p) in m.keys)
        (
          t,
          _mix(
            from == null ? p : _mix(from(t), p, _rise(t, 0, inFor)),
            to?.call(t) ?? p,
            to == null ? 0 : _rise(t, d - outFor, d),
          ),
        ),
    ],
    loop: m.loop,
    levelFeet: m.levelFeet,
    grounded: m.grounded,
    floorSlack: m.floorSlack,
  );
}

Pose _falling(double t) => _at(_fall, t);

/// The run, so that at [at] seconds it is where the clip begins (or ends).
Pose Function(double) _running(double at) =>
    (t) => _at(_ranOn, t - at);

/// The run as it is played (moves_gait.dart).
final _ranOn = gaitMove('run', 'Run', _src('run').duration, runGait);

/// [m] seen in a mirror.
Move _mirrored(Move m, String id, String label) => Move(
  id,
  label,
  m.duration,
  [for (final (t, p) in m.keys) (t, mirrorPose(p))],
  loop: m.loop,
  levelFeet: m.levelFeet,
  grounded: m.grounded,
  floorSlack: m.floorSlack,
);

// ------------------------------------------------------------- in the air

/// A second jump in the air: the legs push down, a tight tuck and once
/// round forward, and open again into the fall. The game moves the root
/// up; the clip turns about the hips.
final _doubleJump = _joined(
  plantedMove(
    'doubleJump',
    'Double jump: a flip in the air (once)',
    0.8,
    loop: false,
    const [
      Beat(
        0,
        left: Foot(0.09, 0.12, up: 0.24, toes: 20),
        right: Foot(-0.09, -0.02, up: 0.2, toes: 30),
        armL: _pWide,
        armR: _pWide,
        hips: (6, 0, 0),
        spine: (6, 0, 0),
        chest: (2, 0, 0),
        head: (-6, 0, 0),
        flip: 0,
      ),
      Beat(
        0.12,
        left: Foot(0.09, -0.04, up: 0.04, toes: 50),
        right: Foot(-0.09, -0.08, up: 0.06, toes: 55),
        armL: _pUpWide,
        armR: _pUpWide,
        hips: (-2, 0, 0),
        spine: (-4, 0, 0),
        chest: (-4, 0, 0),
        head: (-6, 0, 0),
        flip: 12,
      ),
      Beat(
        0.28,
        left: Foot(0.09, 0.2, up: 0.46, toes: 20),
        right: Foot(-0.09, 0.17, up: 0.44, toes: 20),
        armL: _pTuck,
        armR: _pTuck,
        hips: (0, 0, 0),
        spine: (22, 0, 0),
        chest: (16, 0, 0),
        head: (22, 0, 0),
        flip: 125,
      ),
      Beat(0.45, flip: 262),
      Beat(
        0.6,
        left: Foot(0.1, 0.1, up: 0.2, toes: 35),
        right: Foot(-0.1, -0.04, up: 0.16, toes: 40),
        armL: _pWide,
        armR: _pWide,
        hips: (4, 0, 0),
        spine: (4, 0, 0),
        chest: (0, 0, 0),
        head: (-4, 0, 0),
        flip: 350,
      ),
      Beat(0.8, flip: 360),
    ],
  ),
  from: _falling,
  inFor: 0.08,
  to: (t) => _falling(t - 0.8),
  outFor: 0.22,
);

/// A second hop without a flip: the knees come up, the legs kick down
/// against the air as the arms sweep down, and the body opens tall.
final _secondHop = _joined(
  plantedMove(
    'secondHop',
    'Second hop in the air, no flip (once)',
    0.6,
    loop: false,
    const [
      Beat(
        0,
        left: Foot(0.09, 0.2, up: 0.36, toes: 15),
        right: Foot(-0.09, 0.1, up: 0.32, toes: 20),
        armL: _pUpWide,
        armR: _pUpWide,
        hips: (10, 0, 0),
        spine: (8, 0, 0),
        chest: (4, 0, 0),
        head: (-8, 0, 0),
      ),
      Beat(
        0.1,
        left: Foot(0.09, 0.22, up: 0.4, toes: 10),
        right: Foot(-0.09, 0.16, up: 0.38, toes: 10),
      ),
      Beat(
        0.24,
        left: Foot(0.08, -0.06, up: 0.03, toes: 55),
        right: Foot(-0.08, -0.12, up: 0.06, toes: 60),
        armL: _pBack,
        armR: _pBack,
        hips: (-4, 0, 0),
        spine: (-6, 0, 0),
        chest: (-6, 0, 0),
        head: (-10, 0, 0),
      ),
      Beat(
        0.42,
        left: Foot(0.09, 0.08, up: 0.16, toes: 40),
        right: Foot(-0.09, -0.1, up: 0.12, toes: 50),
        armL: _pWide,
        armR: _pWide,
        hips: (0, 0, 0),
        spine: (0, 0, 0),
        chest: (0, 0, 0),
        head: (-4, 0, 0),
      ),
      Beat(0.6),
    ],
  ),
  from: _falling,
  inFor: 0.08,
  to: (t) => _falling(t - 0.6),
  outFor: 0.2,
);

/// A long jump out of the run: the hips drop onto the leading foot, a
/// flat push, stretched out over the ground with the arms ahead, the legs
/// brought through and down into the run again.
final _longJump = _joined(
  plantedMove(
    'longJump',
    'Long jump out of a run (once; root moves ahead)',
    1.3,
    loop: false,
    const [
      Beat(
        0,
        lift: -0.06,
        left: Foot(0.08, 0.28),
        right: Foot(-0.08, -0.25, up: 0.2, toes: 60),
        armL: _pBack,
        armR: _pTuck,
        hips: (14, 0, 0),
        spine: (6, 0, 0),
        chest: (2, 0, 0),
        head: (-10, 0, 0),
      ),
      Beat(
        0.066,
        lift: -0.245,
        left: Foot(0.08, 0.05),
        right: Foot(-0.09, -0.08, up: 0.14, toes: 45),
        armL: _pBack,
        armR: _pBack,
        hips: (30, 0, 0),
        spine: (14, 0, 0),
        head: (-26, 0, 0),
      ),
      Beat(
        0.22,
        lift: -0.02,
        left: Foot(0.08, -0.47, toes: 55),
        right: Foot(-0.1, 0.2, up: 0.3, toes: 15),
        armL: Arm((0.35, -0.1, 1), (0.1, 0.2, 1)),
        armR: Arm((0.35, -0.1, 1), (0.1, 0.2, 1)),
        hips: (32, 0, 0),
        spine: (6, 0, 0),
        chest: (0, 0, 0),
        head: (-26, 0, 0),
      ),
      Beat(
        0.4,
        lift: 0.4,
        left: Foot(0.09, -0.85, up: 0.6, toes: 75),
        right: Foot(-0.09, -0.74, up: 0.51, toes: 72),
        armL: Arm((0.35, 0.95, 0.4), (0.05, 1, 0.3)),
        armR: Arm((0.35, 0.95, 0.4), (0.05, 1, 0.3)),
        hips: (62, 0, 0),
        spine: (-4, 0, 0),
        chest: (-6, 0, 0),
        head: (-38, 0, 0),
      ),
      Beat(
        0.58,
        lift: 0.5,
        left: Foot(0.09, -0.85, up: 0.72, toes: 75),
        right: Foot(-0.09, -0.72, up: 0.61, toes: 72),
        hips: (62, 0, 0),
        head: (-38, 0, 0),
      ),
      Beat(
        0.8,
        lift: 0.27,
        left: Foot(0.09, -0.12, up: 0.42, toes: 30),
        right: Foot(-0.09, 0.3, up: 0.33, toes: 0),
        armL: Arm((0.7, 0.2, 0.7), (0.4, 0.2, 1)),
        armR: Arm((0.7, 0.2, 0.7), (0.4, 0.2, 1)),
        hips: (28, 0, 0),
        spine: (8, 0, 0),
        chest: (4, 0, 0),
        head: (-20, 0, 0),
      ),
      Beat(
        0.98,
        lift: -0.08,
        left: Foot(0.09, -0.12, up: 0.24, toes: 45),
        right: Foot(-0.08, 0.3),
        armL: _pTuck,
        armR: _pBack,
        hips: (18, 0, 0),
      ),
      Beat(
        1.08,
        lift: -0.13,
        left: Foot(0.09, 0.05, up: 0.2, toes: 30),
        right: Foot(-0.08, -0.06),
      ),
      Beat(
        1.18,
        lift: -0.05,
        left: Foot(0.08, 0.3, up: 0.14, toes: 0),
        right: Foot(-0.08, -0.42, toes: 50),
      ),
      Beat(1.3),
    ],
  ),
  from: _running(-0.31),
  inFor: 0.06,
  to: _running(0.98),
  outFor: 0.2,
);

// ------------------------------------------------------------ on the feet

/// Turning round in a run: the right foot out ahead and skidding, the body
/// low and swung round to the left over it, a push off that foot and away
/// the way she came.
const _runTurnD = 0.86;
final _runTurnZ = _track([
  (0, 0), (0.12, 0.33), (0.3, 0.57), (0.45, 0.62), (0.62, 0.52), //
  (0.74, 0.24), (_runTurnD, -0.17),
]);
final _runTurn = () {
  final m = _joined(
    plantedMove(
      'runTurn',
      'Turn round in a run (once; ends running back)',
      _runTurnD,
      loop: false,
      const [
        Beat(
          0,
          lift: -0.05,
          left: Foot(0.08, 0.26),
          right: Foot(-0.08, -0.2, up: 0.2, toes: 55),
          armL: _pBack,
          armR: _pTuck,
          hips: (8, 0, 0),
          spine: (4, 0, 0),
          chest: (0, 0, 0),
          head: (-6, 0, 0),
          turn: 0,
        ),
        Beat(
          0.12,
          lift: -0.1,
          left: Foot(0.09, -0.12, up: 0.03, toes: 30),
          right: Foot(-0.1, 0.36, yaw: 10),
          armL: _pWide,
          armR: _pWide,
          hips: (-8, 0, 0),
          spine: (4, 10, 0),
          chest: (2, 10, 0),
          head: (0, 20, 0),
        ),
        Beat(
          0.3,
          lift: -0.2,
          turn: 50,
          left: Foot(0.14, -0.03, yaw: 10),
          right: Foot(-0.33, 0.19, yaw: -5),
          hips: (6, 0, 12),
          spine: (10, 14, 4),
          chest: (6, 12, 0),
          head: (-8, 30, 0),
        ),
        Beat(
          0.45,
          lift: -0.19,
          turn: 115,
          left: Foot(0.1, 0.12, up: 0.05, yaw: 6, toes: 10),
          right: Foot(-0.28, -0.18, toes: 12),
          armL: _pTuck,
          armR: _pBack,
          hips: (18, 0, 6),
          spine: (10, 8, 0),
          head: (-14, 14, 0),
        ),
        Beat(
          0.62,
          lift: -0.12,
          turn: 172,
          left: Foot(0.08, 0.26),
          right: Foot(-0.12, -0.4, toes: 50),
          hips: (20, 0, 0),
          spine: (8, 0, 0),
          chest: (2, 0, 0),
          head: (-12, 0, 0),
        ),
        Beat(
          _runTurnD,
          lift: -0.05,
          turn: 180,
          left: Foot(0.08, -0.4, up: 0.04, toes: 50),
          right: Foot(-0.08, 0.2, up: 0.12),
        ),
      ],
    ),
    from: _running(-0.31),
    inFor: 0.1,
    to: (t) {
      final p = _running(0.31)(t), h = p['hips'] ?? _zero;
      return {...p, 'hips': (h.$1, h.$2 + 180, h.$3)};
    },
    outFor: 0.22,
  );
  // (all of it carried on, then back)
  return Move(m.id, m.label, m.duration, [
    for (final (t, p) in m.keys)
      (t, _plus(p, {'slide': (0, _runTurnZ(t) / _unit, 0)})),
  ], loop: false);
}();

/// Teetering on an edge (loop), [out] +1 facing out over it, -1 with her
/// back to it: the feet stay, the body tips and is caught again, the arms
/// go round.
Move _teeter(String id, String label, double out) {
  const d = 1.2;
  Arm round(double a) {
    final b = a - 0.5;
    return Arm(
      (0.75, math.cos(a), -out * math.sin(a)),
      (0.5, math.cos(b), -out * math.sin(b)),
    );
  }

  return plantedMove(id, label, d, [
    for (var i = 0; i < 12; i++)
      () {
        final u = i / 12, a = 2 * math.pi * u, w = math.sin(a);
        final tip = 7 + 6 * w, up = 0.02 + 0.02 * math.cos(a);
        return Beat(
          d * u,
          lift: -0.075 + 0.02 * math.cos(2 * a),
          x: 0.012 * math.sin(a + 1),
          z: out * (0.045 + 0.03 * w),
          left: Foot(0.09, 0, yaw: 6, toes: out > 0 ? 300 * up : 0),
          right: const Foot(-0.09, 0, yaw: -6),
          hips: (out * tip, 0, 3 * math.cos(a)),
          spine: (-out * (tip * 0.9 + 4) + 4, 0, -3 * math.cos(a)),
          chest: (-out * 4 * w, 0, 0),
          head: (out > 0 ? 16 + 6 * w : 12 - 8 * w, out > 0 ? 0 : 18, 0),
          armL: round(2 * a),
          armR: round(2 * a + 2.4),
        );
      }(),
  ]);
}

final _teeterFront = _teeter(
  'teeterFront',
  'Teeter on an edge, facing out (loop)',
  1,
);
final _teeterBack = _teeter(
  'teeterBack',
  'Teeter on an edge, back to it (loop)',
  -1,
);

/// Where the edge is under the feet (base figure, metres ahead of the
/// root): the toes over it, or the heels.
const _edgeUnder = {'teeterFront': 0.12, 'teeterBack': 0.03};

/// Walking crouched (loop): the walk on low, bent legs, the back leant
/// over, the arms held in.
final _crouchWalk = () {
  final m = gaitMove(
    'crouchWalk',
    'Walk crouched (loop; root moves ahead)',
    0.9,
    const Gait(
      speed: 0.7,
      onFloor: 0.6,
      reach: 0.2,
      heelOff: 26,
      strike: -6,
      clearance: 0.06,
      high: 0.56,
      dip: 0.02,
      dipAt: 0.3,
      turn: 6,
      lean: 30,
      armSwing: 14,
      elbow: 62,
      elbowSwing: 6,
      armOut: 14,
      kick: 0,
      pullBack: 0.6,
    ),
  );
  return Move(
    m.id,
    m.label,
    m.duration,
    [
      for (final (t, p) in m.keys)
        (t, _plus(p, const {'chest': (10, 0, 0), 'head': (-22, 0, 0)})),
    ],
    levelFeet: m.levelFeet,
    grounded: m.grounded,
    floorSlack: m.floorSlack,
  );
}();

/// Crawling on hands and knees (loop): a knee and the other hand together.
/// The knees go back under the hips and the hands under the shoulders at
/// the root's speed.
const _crawlD = 1.0, _crawlSpan = 0.22, _crawlSwing = 0.4;

/// How fast the root crawls (base figure, m/s).
const _crawlSpeed = _crawlSpan / (1 - _crawlSwing) / _crawlD;

/// A knee or hand [u] of the loop on: how far ahead of its middle, and how
/// far it is lifted (0 to 1).
(double, double) _crawlTread(double u) => _tread(u, _crawlSwing, _crawlSpan);

final _crawl = _bake('crawl', 'Crawl (loop; root moves ahead)', _crawlD, (t) {
  final p = t / _crawlD, w = 2 * math.pi * p;
  const pitch = 86.0;
  Pose leg(String s, double u) {
    final (z, up) = _crawlTread(u);
    final side = s == 'L' ? 1.0 : -1.0;
    final a = math.asin(z / _thigh) * _deg + 14 * up;
    return {
      'upperLeg$s': (-a - pitch, 0, side * (3 + 3 * up)),
      'lowerLeg$s': (a + 88 + 6 * up, 0, 0),
      'foot$s': (52, 0, 0),
    };
  }

  Pose arm(String s, double u) {
    final (z, up) = _crawlTread(u);
    final side = s == 'L' ? 1.0 : -1.0;
    final a = z / _armLen * _deg;
    return {
      'upperArm$s': (-a - pitch - 16 - 10 * up, 0, side * 6),
      'lowerArm$s': (-12 - 16 * up, 0, 0),
      'hand$s': (0, 0, 0),
    };
  }

  return {
    'lift': ((-0.43 + 0.005 * math.cos(2 * w)) / _unit, 0, 0),
    'slide': (0.01 * math.sin(w) / _unit, -0.12 / _unit, 0),
    'hips': (pitch, 4 * math.sin(w), 3 * math.sin(w)),
    'spine': (10, -3 * math.sin(w), 0),
    'chest': (6, -3 * math.sin(w), 0),
    'neck': (-26, 0, 0),
    'head': (-30, 0, 2 * math.sin(w)),
    ...leg('L', p),
    ...leg('R', p + 0.5),
    ...arm('R', p),
    ...arm('L', p + 0.5),
  };
}, grounded: false);

// ------------------------------------------------------------- on a wall

/// The wall beside the root (base figure, metres to her left).
const _besideX = 0.36;

/// Where the left hand and foot are on it.
const _V _wallHand = (_besideX, 1.22, 0.24), _wallFoot = (_besideX, 0.5, 0.16);

const _slideArm = Arm((0.75, 0.15, 0.55), (0.35, 0.9, 0.4));
const _slideFree = Arm((1, -0.15, -0.25), (0.75, 0.55, -0.1));

/// Sliding down a wall on the left (loop): half turned to it, the left
/// hand and sole braced on it, the other leg hanging, the right arm out,
/// looking over the free shoulder.
const _slideLeft = [
  Beat(
    0,
    lift: -0.02,
    x: 0.02,
    turn: 32,
    left: Foot(0.12, 0.24, up: 0.42, yaw: 20, toes: -40),
    right: Foot(-0.1, -0.06, up: 0.1, yaw: -8, toes: 45),
    armL: _slideArm,
    armR: _slideFree,
    hips: (4, 0, 5),
    spine: (4, 0, 2),
    chest: (2, -8, 2),
    head: (8, -30, 0),
  ),
  Beat(
    0.4,
    lift: -0.035,
    right: Foot(-0.1, -0.1, up: 0.11, yaw: -8, toes: 50),
    armR: Arm((1, 0.05, -0.25), (0.75, 0.7, -0.1)),
    hips: (5, 0, 6),
    head: (9, -24, 0),
  ),
];
final _wallSlideLeft = plantedMove(
  'wallSlideLeft',
  'Slide down a wall on the left (loop; root goes down)',
  0.8,
  _slideLeft,
);

/// Kicking off it: the knee gives, the leg drives off the wall as the body
/// turns its back to it, and into the fall facing away.
const _kickAt = 0.2;
final _kickOff = plantedMove(
  'wallKickLeft',
  'Kick off a wall on the left (once; root goes right)',
  0.7,
  loop: false,
  [
    _slideLeft.first,
    const Beat(
      0.12,
      lift: -0.05,
      x: 0.09,
      turn: 8,
      left: Foot(0.14, 0.14, up: 0.42, yaw: 25, toes: -30),
      right: Foot(-0.1, 0.0, up: 0.2, yaw: -8, toes: 35),
      armL: _slideArm,
      armR: _pTuck,
      hips: (10, 0, 6),
      spine: (8, 0, 4),
      chest: (4, -10, 4),
      head: (0, -34, 0),
    ),
    const Beat(
      _kickAt,
      x: 0.02,
      turn: -28,
      left: Foot(0.3, -0.12, up: 0.3, yaw: 25, toes: 20),
      right: Foot(-0.1, 0.12, up: 0.3, yaw: -5, toes: 20),
      armR: _pUp,
      hips: (12, 0, 10),
      spine: (4, 0, 6),
      chest: (0, -8, 4),
      head: (-4, -24, 0),
    ),
    const Beat(
      0.36,
      lift: 0.02,
      x: 0,
      turn: -78,
      left: Foot(0.1, -0.42, up: 0.22, yaw: 5, toes: 65),
      right: Foot(-0.1, 0.2, up: 0.4, toes: 15),
      armL: _pWide,
      armR: _pUp,
      hips: (16, 0, 0),
      spine: (2, 0, 0),
      chest: (-2, 0, 0),
      head: (-10, 0, 0),
    ),
    const Beat(
      0.7,
      lift: 0,
      turn: -90,
      left: Foot(0.09, -0.1, up: 0.2, toes: 40),
      right: Foot(-0.09, 0.12, up: 0.26, toes: 25),
      armL: _pWide,
      armR: _pWide,
      hips: (4, 0, 0),
      head: (-6, 0, 0),
    ),
  ],
);

/// Into the fall as it is from any clip, the root turned [turn] degrees.
Move _kickedOff(Move m, double turn) => _joined(
  m,
  to: (t) {
    final p = _falling(t - 0.7);
    final h = p['hips'] ?? _zero;
    return {
      ...p,
      // (the fall's own lean, turned with it)
      'hips': (h.$1, h.$2 + turn, h.$3),
      'slide': (0, 0, 0),
    };
  },
  outFor: 0.25,
);
final _wallKickLeft = _kickedOff(_kickOff, -90);

/// How fast a game slides her down a wall if it has no speed of its own
/// (base figure, m/s).
const _slideSpeed = 1.6;

/// The second hop and the double jump: when the legs push against the air.
const _airPush = {'doubleJump': 0.1, 'secondHop': 0.14};

// ------------------------------------------------------------- in water

/// The water comes to the neck of a figure treading water, its root where
/// it would stand on the ground: every swimming move keeps to that.
const _bank = 1.35, _surface = 1.2;

/// Treading water (loop): the hands sweep out and in under the surface,
/// the legs pedal slowly, the head stays out.
final _swimIdle = plantedMove('swimIdle', 'Tread water (loop)', 1.6, [
  for (var i = 0; i < 16; i++)
    () {
      final a = 2 * math.pi * i / 16, w = math.sin(a);
      Foot foot(double side, double b) => Foot(
        side * 0.13,
        0.04 + 0.13 * math.sin(b),
        up: 0.17 + 0.09 * math.cos(b),
        yaw: side * 10,
        toes: 34 - 14 * math.sin(b),
      );
      Arm arm(double b) => Arm(
        (0.85, -0.5, 0.35 + 0.15 * math.sin(b)),
        (0.5 + 0.5 * math.sin(b), -0.12 + 0.1 * math.cos(b), 0.85),
        turn: 20 * math.cos(b),
      );
      return Beat(
        1.6 * i / 16,
        lift: 0.014 * math.sin(2 * a),
        left: foot(1, a),
        right: foot(-1, a + math.pi),
        armL: arm(a),
        armR: arm(a),
        hips: (7, 3 * w, 0),
        spine: (3, -3 * w, 0),
        chest: (0, 0, 0),
        head: (-8, 0, 1.5 * w),
      );
    }(),
]);

/// Swimming on the surface (loop): face up out of it, one arm pulling down
/// and back under the body as the other comes over, the body rolling with
/// them, the legs kicking.
const _swimD = 1.2, _swimUp = 0.26;
final _swimForward = plantedMove(
  'swimForward',
  'Swim on the surface (loop; root moves ahead)',
  _swimD,
  [
    for (var i = 0; i < 24; i++)
      () {
        final u = i / 24, a = 2 * math.pi * u;
        Arm arm(double p) {
          p %= 1.0;
          const pull = 0.55;
          final over = p > pull ? (p - pull) / (1 - pull) : 0.0;
          final out = math.sin(math.pi * over);
          final th = p < pull
              ? math.pi * _ease(p / pull)
              : math.pi * (1 + _ease(over));
          final f =
              th +
              (12 +
                      26 * math.sin(math.pi * (p / pull).clamp(0, 1)) +
                      74 * out) /
                  _deg;
          return Arm(
            (0.28 + 0.75 * out, math.cos(th), math.sin(th)),
            (0.1 + 0.3 * out, math.cos(f), math.sin(f)),
          );
        }

        Foot foot(double side) => Foot(
          side * 0.07,
          -0.2 + side * 0.1 * math.sin(3 * a),
          up: _swimUp - 0.12,
          toes: 62,
        );
        return Beat(
          _swimD * u,
          lift: _swimUp + 0.01 * math.cos(2 * a),
          flip: 80,
          spin: 13 * math.sin(a + 0.5),
          left: foot(1),
          right: foot(-1),
          armL: arm(u),
          armR: arm(u + 0.5),
          hips: (0, 0, 0),
          spine: (-5, 5 * math.sin(a + 0.5), 0),
          chest: (-5, 5 * math.sin(a + 0.5), 0),
          head: (-46, -10 * math.sin(a + 0.5), 0),
        );
      }(),
  ],
);

/// Swimming under water (loop): the arms sweep round from ahead to the
/// chest and shoot out again as the legs draw up and kick, then a glide.
final _swimUnder = plantedMove(
  'swimUnder',
  'Swim under water (loop; root moves ahead)',
  1.6,
  const [
    Beat(
      0,
      lift: 0.15,
      flip: 84,
      left: Foot(0.06, -0.2, up: 0.03, toes: 66),
      right: Foot(-0.06, -0.2, up: 0.03, toes: 66),
      armL: Arm((0.28, 1, 0.05), (-0.02, 1, 0.05)),
      armR: Arm((0.28, 1, 0.05), (-0.02, 1, 0.05)),
      hips: (0, 0, 0),
      spine: (-3, 0, 0),
      chest: (-3, 0, 0),
      head: (-26, 0, 0),
    ),
    Beat(
      0.32,
      flip: 82,
      armL: Arm((0.85, 0.75, 0.25), (0.8, 0.75, 0.4)),
      armR: Arm((0.85, 0.75, 0.25), (0.8, 0.75, 0.4)),
      spine: (-6, 0, 0),
      chest: (-6, 0, 0),
    ),
    Beat(
      0.62,
      flip: 74,
      left: Foot(0.13, -0.16, up: 0.42, yaw: 26, toes: 50),
      right: Foot(-0.13, -0.16, up: 0.42, yaw: -26, toes: 50),
      armL: Arm((0.95, -0.2, 0.5), (-0.1, 0.35, 0.9)),
      armR: Arm((0.95, -0.2, 0.5), (-0.1, 0.35, 0.9)),
      spine: (-8, 0, 0),
      chest: (-8, 0, 0),
      head: (-34, 0, 0),
    ),
    Beat(
      0.86,
      flip: 80,
      left: Foot(0.3, -0.06, up: 0.32, yaw: 40, toes: 20),
      right: Foot(-0.3, -0.06, up: 0.32, yaw: -40, toes: 20),
      armL: Arm((0.55, 0.5, 0.75), (-0.05, 0.95, 0.45)),
      armR: Arm((0.55, 0.5, 0.75), (-0.05, 0.95, 0.45)),
      spine: (-2, 0, 0),
      chest: (-2, 0, 0),
      head: (-24, 0, 0),
    ),
    Beat(
      1.12,
      flip: 86,
      left: Foot(0.09, -0.18, up: 0.04, yaw: 6, toes: 62),
      right: Foot(-0.09, -0.18, up: 0.04, yaw: -6, toes: 62),
      armL: Arm((0.28, 1, 0.05), (-0.02, 1, 0.05)),
      armR: Arm((0.28, 1, 0.05), (-0.02, 1, 0.05)),
    ),
  ],
);

/// How fast a game swims her if it has no speed of its own (base figure,
/// m/s).
const _swimSpeed = {'swimForward': 1.5, 'swimUnder': 1.3};

/// Out of the water onto a bank: both hands on its edge, then up as onto a
/// ledge (its own climb, from where the arms begin to pull).
const _outIn = 0.4, _outFrom = 0.62;
final _swimOut = _bake(
  'swimOut',
  'Climb out of water onto a bank (once; root goes up and ahead)',
  _outIn + 2.6 - _outFrom,
  loop: false,
  grounded: false,
  (t) {
    final up = _at(_ledge, _outFrom + math.max(0, t - _outIn) + 0.0);
    final low = {
      ...up,
      'lift': ((up['lift'] ?? _zero).$1 - (1.7 - _bank) / _unit, 0.0, 0.0),
    };
    return _mix(_at(_swimIdle, t), low, _rise(t, 0, _outIn));
  },
);

// ------------------------------------------------- landing, hanging, down

/// A landing from high up: the feet, then the knees and hands take it, the
/// head hangs a moment, a foot comes under and up to standing.
const _landHardD = 2.1;
final _landHard = _joined(
  plantedMove(
    'landHard',
    'Land from high up: knees and hands, then up (once)',
    _landHardD,
    loop: false,
    rests: true,
    const [
      Beat(
        0,
        lift: -0.06,
        left: Foot(0.1, 0.06, yaw: 8, toes: 15),
        right: Foot(-0.1, -0.02, yaw: -8, toes: 15),
        armL: _pUpWide,
        armR: _pUpWide,
        hips: (4, 0, 0),
        spine: (2, 0, 0),
        chest: (0, 0, 0),
        head: (0, 0, 0),
      ),
      Beat(
        0.12,
        lift: -0.34,
        z: 0.02,
        left: Foot(0.11, 0, yaw: 10, toes: 12),
        right: Foot(-0.11, -0.04, yaw: -10, toes: 20),
        hips: (34, 0, 0),
        spine: (16, 0, 0),
        chest: (8, 0, 0),
        armL: Arm((0.7, -0.1, 0.8), (0.2, -0.3, 1)),
        armR: Arm((0.7, -0.1, 0.8), (0.2, -0.3, 1)),
      ),
      Beat(
        0.26,
        lift: -0.42,
        z: 0.1,
        left: Foot(0.11, -0.62, up: 0.07, toes: 135),
        right: Foot(-0.11, -0.62, up: 0.07, toes: 135),
        hips: (72, 0, 0),
        spine: (12, 0, 0),
        chest: (6, 0, 0),
        head: (18, 0, 0),
        armL: _pProp,
        armR: _pProp,
      ),
      Beat(0.6, spine: (8, 0, 0), chest: (3, 0, 0), head: (12, 0, 0)),
      Beat(1.0, spine: (10, 0, 0), head: (-14, 0, 0)),
      Beat(
        1.35,
        lift: -0.4,
        z: 0.06,
        left: Foot(0.12, 0.2, yaw: 6),
        right: Foot(-0.11, -0.62, up: 0.07, toes: 130),
        hips: (24, 0, 0),
        spine: (12, 0, 0),
        chest: (6, 0, 0),
        head: (-10, 0, 0),
        armL: Arm((0.4, -0.6, 0.7), (-0.05, -0.35, 1)),
        armR: _pLow,
      ),
      Beat(
        1.68,
        lift: -0.2,
        z: 0.1,
        left: Foot(0.11, 0.16, yaw: 6),
        right: Foot(-0.1, -0.1, up: 0.02, yaw: -4, toes: 40),
        hips: (22, 0, 0),
        spine: (8, 0, 0),
        chest: (3, 0, 0),
        head: (-8, 0, 0),
        armL: _pLow,
      ),
      Beat(
        2.1,
        lift: 0,
        z: 0.08,
        left: Foot(0.09, 0.1, yaw: 6),
        right: Foot(-0.09, 0.08, yaw: -6),
        hips: (0, 0, 0),
        spine: (0, 0, 0),
        chest: (0, 0, 0),
        head: (0, 0, 0),
      ),
    ],
  ),
  from: _falling,
  inFor: 0.1,
  to: (t) => {..._idleAt(0), 'slide': (0, 0.09 / _unit, 0)},
  outFor: 0.3,
);
const _pProp = Arm((0.25, -0.15, 1), (0.05, 0.1, 1));
const _pLow = Arm((0.35, -1, 0.1), (0.15, -0.9, 0.35));

/// Hanging by both hands from something carried over the head (loop): long
/// arms, the body swinging a little under it, the legs trailing.
const _barY = 1.62, _barZ = 0.05, _glideD = 1.8;
_Climb _glideAt(double t) {
  final w = 2 * math.pi * t / _glideD;
  final hips = (
    0.012 * math.sin(w),
    _hipsUp + 0.006 * math.cos(2 * w),
    -0.03 + 0.02 * math.sin(w + 0.6),
  );
  const _V l = (0.17, _barY, _barZ), r = (-0.17, _barY, _barZ);
  final sp = 5 + 2 * math.sin(w + 0.6), cp = 1 + math.sin(w + 0.6);
  _V foot(double side) => _add(hips, (
    side * 0.085,
    -_hipDown - 0.655,
    -0.17 + 0.05 * math.sin(w - 0.7 + (side > 0 ? 0 : 0.7)),
  ));
  return (
    pose: _climbPose(
      hips,
      sp: sp,
      cp: cp,
      wl: _jointFor('bar', 'handL', l),
      wr: _jointFor('bar', 'handR', r),
      al: foot(1),
      ar: foot(-1),
      toeL: 45,
      toeR: 52,
      head: -8 + 2 * math.sin(w),
      turn: 5 * math.sin(w),
    ),
    hips: hips,
    sp: sp,
    cp: cp,
    holds: {'handL': (l, 1), 'handR': (r, 1)},
  );
}

/// The ground pound: a tight turn over in the air, straight down with the
/// knees drawn up, and both feet into the ground in a deep squat.
const _pounding = Beat(
  0,
  lift: 0,
  left: Foot(0.12, 0.06, up: 0.4, yaw: 10, toes: 5),
  right: Foot(-0.12, 0.06, up: 0.4, yaw: -10, toes: 5),
  armL: Arm((0.9, 0.75, -0.1), (0.7, 1, 0)),
  armR: Arm((0.9, 0.75, -0.1), (0.7, 1, 0)),
  hips: (12, 0, 0),
  spine: (12, 0, 0),
  chest: (6, 0, 0),
  head: (10, 0, 0),
);
final _poundFall = plantedMove(
  'groundPoundFall',
  'Ground pound: straight down (loop; root goes down)',
  0.3,
  const [
    _pounding,
    Beat(
      0.15,
      left: Foot(0.12, 0.06, up: 0.415, yaw: 10, toes: 8),
      right: Foot(-0.12, 0.06, up: 0.385, yaw: -10, toes: 2),
      armL: Arm((0.9, 0.85, -0.1), (0.6, 1, -0.05)),
      armR: Arm((0.9, 0.85, -0.1), (0.6, 1, -0.05)),
    ),
  ],
);
final _poundStart = _joined(
  plantedMove(
    'groundPoundStart',
    'Ground pound: over in the air (once)',
    0.5,
    loop: false,
    const [
      Beat(
        0,
        left: Foot(0.1, 0.14, up: 0.32, toes: 15),
        right: Foot(-0.1, 0.08, up: 0.3, toes: 20),
        armL: _pWide,
        armR: _pWide,
        hips: (8, 0, 0),
        spine: (8, 0, 0),
        chest: (4, 0, 0),
        head: (4, 0, 0),
        flip: 0,
      ),
      Beat(
        0.16,
        left: Foot(0.1, 0.17, up: 0.45, toes: 20),
        right: Foot(-0.1, 0.17, up: 0.45, toes: 20),
        armL: _pTuck,
        armR: _pTuck,
        spine: (20, 0, 0),
        chest: (14, 0, 0),
        head: (20, 0, 0),
        flip: 130,
      ),
      Beat(0.3, flip: 285),
      Beat(
        0.42,
        left: Foot(0.12, 0.06, up: 0.4, yaw: 10, toes: 5),
        right: Foot(-0.12, 0.06, up: 0.4, yaw: -10, toes: 5),
        armL: Arm((0.9, 0.75, -0.1), (0.7, 1, 0)),
        armR: Arm((0.9, 0.75, -0.1), (0.7, 1, 0)),
        hips: (12, 0, 0),
        spine: (12, 0, 0),
        chest: (6, 0, 0),
        head: (10, 0, 0),
        flip: 360,
      ),
      Beat(0.5),
    ],
  ),
  from: _falling,
  inFor: 0.08,
  to: (t) => _at(_poundFall, 0),
  outFor: 0.08,
);
final _poundLand = _joined(
  plantedMove(
    'groundPoundLand',
    'Ground pound: both feet into the ground (once)',
    0.9,
    loop: false,
    rests: true,
    const [
      Beat(
        0,
        lift: -0.4,
        left: Foot(0.14, 0, yaw: 16),
        right: Foot(-0.14, 0, yaw: -16),
        armL: Arm((0.9, 0.75, -0.1), (0.7, 1, 0)),
        armR: Arm((0.9, 0.75, -0.1), (0.7, 1, 0)),
        hips: (20, 0, 0),
        spine: (14, 0, 0),
        chest: (6, 0, 0),
        head: (6, 0, 0),
      ),
      Beat(
        0.08,
        lift: -0.46,
        z: -0.06,
        armL: Arm((0.8, -0.6, 0.35), (0.45, -0.9, 0.3)),
        armR: Arm((0.8, -0.6, 0.35), (0.45, -0.9, 0.3)),
        hips: (38, 0, 0),
        spine: (18, 0, 0),
        chest: (8, 0, 0),
        head: (-10, 0, 0),
      ),
      Beat(0.22, lift: -0.4, z: -0.05, head: (-22, 0, 0)),
      Beat(0.4, lift: -0.38),
      Beat(
        0.9,
        lift: 0,
        z: 0,
        left: Foot(0.09, 0, yaw: 6),
        right: Foot(-0.09, 0, yaw: -6),
        armL: _pLow,
        armR: _pLow,
        hips: (0, 0, 0),
        spine: (0, 0, 0),
        chest: (0, 0, 0),
        head: (0, 0, 0),
      ),
    ],
  ),
  from: (t) => _at(_poundFall, t),
  inFor: 0.05,
  to: (t) => _idleAt(0),
  outFor: 0.3,
);

/// The moves whose own arm swing takes a weapon through the body, by the
/// hand that holds it: that arm is held up and out instead, the gear clear
/// behind it ([platformGeared]).
const _raisedR = {
  'doubleJump', 'secondHop', 'longJump', 'wallKickLeft', 'runTurn', //
  'groundPoundStart', 'groundPoundLand',
};
const _raisedL = {..._raisedR, 'wallKickRight'};
const _raisedShield = {..._raisedL, 'teeterFront', 'teeterBack'};

/// The poses of platformer move [id] with something in the right hand
/// ([right]), in the left ([left]) or a shield on the left arm: the arms
/// that carry it up and out, a little of their own swing left in them.
Pose Function(Pose)? platformGeared(
  String id, {
  bool right = false,
  bool left = false,
  bool shield = false,
}) {
  final sides = [
    if (right && _raisedR.contains(id)) 'R',
    if (left && _raisedL.contains(id) || shield && _raisedShield.contains(id))
      'L',
  ];
  if (sides.isEmpty) return null;
  final up = _at(_poundFall, 0);
  return (k) => {
    ...k,
    for (final s in sides)
      for (final j in ['upperArm$s', 'lowerArm$s', 'hand$s'])
        j: turnBetween(k[j] ?? _zero, up[j] ?? _zero, 0.9),
  };
}

/// A quick pull up onto a ledge, half a second: one pull off the hands
/// throws her up past the edge, the right foot comes down on it and she is
/// up. [jump]: straight from a jump (the hands catch the edge at
/// [_jumpCatch] and the pull goes on from there), or from the hang;
/// [run]: over the edge into the run, or up to standing.
const _quickIds = <String, ({bool jump, bool run})>{
  'ledgeQuickUp': (jump: false, run: false),
  'ledgeQuickUpRun': (jump: false, run: true),
  'ledgeJumpUp': (jump: true, run: false),
  'ledgeJumpUpRun': (jump: true, run: true),
};
const _quickLabels = {
  'ledgeQuickUp': 'Quick pull-up from a ledge (once; to standing)',
  'ledgeQuickUpRun': 'Quick pull-up from a ledge (once; into a run)',
  'ledgeJumpUp': 'Jump, catch a ledge and up (once; to standing)',
  'ledgeJumpUpRun': 'Jump, catch a ledge and up (once; into a run)',
};
const _jumpCatch = 0.1, _quickUp = 0.52, _quickRunIn = 0.31;
double _quickD(String id) => _quickUp + (_quickIds[id]!.jump ? _jumpCatch : 0);

/// How far up onto the ledge she is, 0 to 1, at [t] of clip [id]: a figure
/// whose arms reach higher or lower than the base figure's for its legs is
/// brought to its own edge by it ([fitClimb]).
double _quickOnto(String id, double t) =>
    _rise(t - (_quickIds[id]!.jump ? _jumpCatch : 0), 0, 0.32);

final _quickY = _track([
  (0, _hangHips.$2), (0.06, _hangHips.$2 + 0.1), //
  (0.14, _edgeY - 0.2), (0.22, _edgeY + 0.24), (0.3, _edgeY + 0.56),
  (0.38, _edgeY + 0.72), (_quickUp, _edgeY + _hipsUp),
]);
final _quickZ = _track([
  (0, _hangHips.$3), (0.14, 0.05), (0.22, 0.09), (0.3, 0.25), //
  (0.38, 0.41), (_quickUp, 0.5),
]);
final _quickRunZ = _track([
  (0, _hangHips.$3), (0.14, 0.05), (0.22, 0.1), (0.3, 0.29), //
  (0.38, 0.54), (0.45, 0.78), (_quickUp, 1.02),
]);
final _quickLean = _track([
  (0, _hangSp), (0.12, 10), (0.24, 22), (0.36, 18), (_quickUp, 2), //
]);

/// A foot's way: (seconds, up from the edge, ahead of the root).
_V _quickFoot(List<(double, double, double)> way, double t, double x) {
  final y = _track([for (final (a, b, _) in way) (a, b)]);
  final z = _track([for (final (a, _, b) in way) (a, b)]);
  return (x, _edgeY + y(t), z(t));
}

_Climb _quickAt(String id, double time) {
  final (:jump, :run) = _quickIds[id]!;
  final t = time - (jump ? _jumpCatch : 0);
  // Out of a jump: still going up, the hands up to the edge.
  final before = math.max(0.0, -t) / _jumpCatch;
  final hips = (
    0.0,
    _quickY(math.max(0, t)) - 0.17 * before,
    (run ? _quickRunZ : _quickZ)(math.max(0, t)) - 0.14 * before,
  );
  final hold = 1 - _rise(t, 0.17, 0.25);
  _V grip(double side) => _add(_edgeGrip(side), (
    side * 0.03 * before,
    -0.26 * _ease(before),
    -0.05 * before,
  ));
  final down = -_hipDown - 0.69 - 0.669;
  final r = _quickFoot(
    [
      (0, down, 0.04), (0.1, down + 0.2, -0.08), (0.2, -0.46, -0.16), //
      (0.27, 0.06, 0.02), (0.34, _ankleUp + 0.03, 0.38),
      (0.38, _ankleUp, 0.46), (_quickUp, _ankleUp, run ? 0.5 : 0.48),
    ],
    math.max(0, t),
    -0.09,
  );
  final l = _quickFoot(
    [
      (0, down, 0.04), (0.1, down + 0.12, 0.0), (0.22, -0.55, 0.02), //
      (0.32, 0.06, 0.12), (0.4, 0.2, run ? 0.62 : 0.34),
      (_quickUp, _ankleUp, run ? 1.25 : 0.5),
    ],
    math.max(0, t),
    0.09,
  );
  // (the knees tucked from the jump, the feet behind: clear of the wall)
  _V foot(_V p) => _add(p, (0, 0.14 * before, -0.2 * before));
  final sp = _quickLean(math.max(0, t)) + 6 * before, cp = sp * 0.6;
  final toe = 55 * (1 - _rise(t, 0.2, 0.33));
  final toeL = 55 * (1 - _rise(t, 0.28, 0.45));
  final shut = hold * (1 - _rise(before, 0.2, 0.7));
  var pose = _climbPose(
    hips,
    sp: sp,
    cp: cp,
    wl: _jointFor('ledge', 'handL', grip(1)),
    wr: _jointFor('ledge', 'handR', grip(-1)),
    al: foot(l),
    ar: foot(r),
    toeL: toeL,
    toeR: toe,
    fl: shut,
    fr: shut,
    head: -16 + 22 * _rise(t, 0.12, 0.3) - 6 * _rise(t, 0.36, _quickUp),
  );
  // Off the hands: the arms swing down out to the sides, and into what
  // comes next.
  final end = run ? _at(_ranOn, _quickRunIn - (_quickUp - t)) : _idleAt(0);
  if (t > 0.17) {
    final off = _rise(t, 0.17, 0.32);
    pose = _take(pose, _quickArms, _arms, off);
    pose = _take(pose, end, _arms, _rise(t, 0.32, _quickUp - 0.01));
  }
  if (t > 0.38) {
    // (the end pose, the root where the clip leaves it)
    final z = run ? 1.02 : 0.5, e = end['slide'] ?? _zero;
    pose = _mix(pose, {
      ...end,
      'lift': ((end['lift'] ?? _zero).$1 + _edgeY / _unit, 0, 0),
      'slide': (e.$1, e.$2 + z / _unit, 0),
    }, _rise(t, 0.38, _quickUp - 0.01));
  }
  return (
    pose: pose,
    hips: hips,
    sp: sp,
    cp: cp,
    holds: {
      for (final (l, side) in [('handL', 1.0), ('handR', -1.0)])
        l: (_edgeGrip(side), hold * (1 - _rise(before, 0.2, 0.75))),
    },
  );
}

/// The arms as the hands let go: out and a little back, for balance.
final Pose _quickArms = plantedMove('', '', 1, const [
  Beat(
    0,
    left: Foot(0.1, 0),
    right: Foot(-0.1, 0),
    hips: (0, 0, 0),
    spine: (0, 0, 0),
    chest: (0, 0, 0),
    head: (0, 0, 0),
    armL: Arm((0.75, -0.6, 0.35), (0.35, -0.5, 0.85)),
    armR: Arm((0.75, -0.6, 0.35), (0.35, -0.5, 0.85)),
  ),
  Beat(1),
], loop: false).keys.first.$2;

final platformMoves = <Move>[
  _swimIdle,
  _swimForward,
  _swimUnder,
  _swimOut,
  _landHard,
  _climbMove(
    'glideHang',
    'Hang from something overhead (loop; gliding)',
    _glideD,
  ),
  for (final e in _quickLabels.entries)
    // (keyed closely: arms that bend this fast leave the edge between keys)
    _climbMove(e.key, e.value, _quickD(e.key), loop: false, fps: 120),
  _poundStart,
  _poundFall,
  _poundLand,
  _runTurn,
  _teeterFront,
  _teeterBack,
  _crouchWalk,
  _crawl,
  _doubleJump,
  _secondHop,
  _longJump,
  _wallSlideLeft,
  _mirrored(
    _wallSlideLeft,
    'wallSlideRight',
    'Slide down a wall on the right (loop; root goes down)',
  ),
  _wallKickLeft,
  _kickedOff(
    _mirrored(
      _kickOff,
      'wallKickRight',
      'Kick off a wall on the right (once; root goes left)',
    ),
    90,
  ),
];

// ------------------------------------------------- put on each figure

/// A hand or foot on something: the point of it (base figure, metres from
/// the root), the way the fingers or toes point, the way the palm or sole
/// faces, and how far it is put there (0 as posed, 1 on it).
typedef _Hold = ({_V at, Vector3 way, Vector3 face, double on});

/// The wall's holds, [side] +1 with the wall on her left.
Map<String, _Hold> _wallHolds(double side, double on) {
  final l = side > 0 ? 'L' : 'R';
  _V at(_V v) => (v.$1 * side, v.$2, v.$3);
  return {
    'hand$l': (
      at: at(_wallHand),
      way: _n(0, 1, 0.45),
      face: _n(side, 0, 0),
      on: on,
    ),
    'foot$l': (
      at: at(_wallFoot),
      // (on the front of the foot, the heel a little off the wall: laid
      // flat on it the ankle folds past a right angle and pinches the shin)
      way: _n(side * 0.3875, 0.75, 0.65),
      face: _n(side, -0.3, -0.25),
      on: on,
    ),
  };
}

/// The crawling hands: flat on the floor under the shoulders, going back
/// with it, lifted and set down ahead.
Map<String, _Hold> _crawlHolds(double t) {
  _Hold hand(double side, double u) {
    final (z, up) = _crawlTread(u);
    return (
      at: (side * 0.17, 0.05 * up, 0.24 + z),
      way: _n(-side * 0.12, 0, 1),
      face: _n(0, -1, 0),
      on: 1,
    );
  }

  final p = t / _crawlD;
  return {'handL': hand(1, p + 0.5), 'handR': hand(-1, p)};
}

double _kickHold(double t) => 1 - _rise(t, _kickAt - 0.02, _kickAt + 0.12);

/// What each move holds at a time, and the move whose first pose the holds
/// are measured from on a figure.
final _platformHolds =
    <
      String,
      ({String kind, String ref, Map<String, _Hold> Function(double t) at})
    >{
      'wallSlideLeft': (
        kind: 'sideWall',
        ref: 'wallSlideLeft',
        at: (t) => _wallHolds(1, 1),
      ),
      'wallSlideRight': (
        kind: 'sideWall',
        ref: 'wallSlideRight',
        at: (t) => _wallHolds(-1, 1),
      ),
      'wallKickLeft': (
        kind: 'sideWall',
        ref: 'wallSlideLeft',
        at: (t) => _wallHolds(1, _kickHold(t)),
      ),
      'wallKickRight': (
        kind: 'sideWall',
        ref: 'wallSlideRight',
        at: (t) => _wallHolds(-1, _kickHold(t)),
      ),
      'crawl': (kind: 'floor', ref: 'crawl', at: _crawlHolds),
    };

/// What a platformer clip holds on the figure it was built for: a wall
/// beside it or the floor ([kind]).
class PlatformGrip {
  PlatformGrip(this.kind, this.wallX, this.scale, this.targets, this.contact);
  final String kind;
  final double wallX;

  /// How much longer the figure's legs are than the base figure's.
  final double scale;

  /// Each hand and foot on it at a time: where, and how far.
  final Map<String, (Vector3, double)> Function(double t) targets;

  /// The point of each that touches, in its joint's own axes.
  final Map<String, Vector3> contact;
}

final _platformGrips = Expando<PlatformGrip>();

/// The wall [fitPlatform] put [clip] on, if it is on one.
PlatformGrip? platformGripOf(AnimationClip clip) => _platformGrips[clip];

/// The base figure's shoulder or hip joint of [limb] in pose [p].
Vector3 _jointInPose(Pose p, String limb) {
  final side = limb.endsWith('L') ? 1.0 : -1.0;
  Matrix4 turn(String j) {
    final e = p[j] ?? _zero;
    return Matrix4.compose(
      Vector3.zero(),
      euler(e.$1, e.$2, e.$3),
      Vector3.all(1),
    );
  }

  final slide = p['slide'] ?? _zero;
  final at = Vector3(
    slide.$1 * _unit,
    _hipsUp + (p['lift'] ?? _zero).$1 * _unit,
    slide.$2 * _unit,
  );
  final hips = Matrix4.translation(at) * turn('hips');
  if (limb.startsWith('foot')) {
    return hips.transformed3(Vector3(side * _hipX, -_hipDown, 0));
  }
  final m =
      hips *
      Matrix4.translation(Vector3(0, _spineLen, 0)) *
      turn('spine') *
      Matrix4.translation(Vector3(0, _chestLen, 0)) *
      turn('chest');
  return m.transformed3(Vector3(side * _shoulderX, _shoulderUp, 0));
}

/// Puts the hands and feet of platformer move [id]'s [clip] on what they
/// hold on figure [c]. Other moves: nothing.
void fitPlatform(String id, Character c, AnimationClip clip) {
  final fit = _platformHolds[id];
  if (fit == null) return;
  final j = c.joints;
  if (_chains.values.any((ch) => j[ch.$2] == null || j[ch.$4] == null)) return;
  Channel? rot(String name) {
    for (final ch in clip.channels) {
      if (ch.target == j[name] && ch.path == AnimPath.rotation) return ch;
    }
    return null;
  }

  final hips = j['hips']!;
  final was = {for (final e in j.entries) e.key: e.value.rotation.clone()};
  final at = hips.position.clone();
  final limbs = fit.at(0).keys.toList();

  // (the knees on the floor first, whatever they wear)
  if (fit.kind == 'floor') {
    liftOffFloor(c.root, j, clip, legs: true);
  }
  // The figure's arms, legs, hands and feet beside the base figure's.
  restPose(c);
  final rest = _climbWorlds(c.root);
  final shoes = fit.kind == 'sideWall'
      ? shoePoints(c.root)
      : const <String, List<Vector3>>{};
  Vector3 p(String n) => rest[n]!.getTranslation();
  double len(String a, String b) => (p(b) - p(a)).length;
  final size = {
    for (final l in limbs)
      l: () {
        final (_, a, b, e, _) = _chains[l]!;
        return (len(a, b) + len(b, e)) /
            (l.startsWith('hand') ? _armLen : _legLen);
      }(),
  };
  final handSize = len('lowerArmL', 'handL') / _foreArm;
  final footSize = p('footL').y / _ankleUp;
  final scale =
      (len('upperLegL', 'lowerLegL') + len('lowerLegL', 'footL')) / _legLen;

  final ref = platformMoves.firstWhere((m) => m.id == fit.ref);
  final refPose = ref.keys.first.$2;
  _poseOn(c, refPose);
  final refW = _climbWorlds(c.root);
  // A base point on this figure: as far from its shoulder or hip as on the
  // base figure, by the length of its limb.
  Vector3 own(String l, _V b) {
    final from = refW[_chains[l]!.$2]!.getTranslation();
    return from + (_w(b) - _jointInPose(refPose, l)) * size[l]!;
  }

  // One wall for the hand and the foot: as near as the one that reaches
  // least far needs, never nearer than the body's own side leaves room.
  final side = fit.at(0).values.first.face.x.sign;
  final wallX =
      side *
      limbs
          .map((l) => own(l, fit.at(0)[l]!.at).x * side)
          .reduce((a, b) => (a + b) / 2);

  final contact = <String, Vector3>{};
  final turnOf = <String, Quaternion>{};
  final reach = <String, Vector3>{};
  for (final l in limbs) {
    final h = fit.at(0)[l]!, s = l.endsWith('L') ? 1.0 : -1.0;
    final restTurn = _rotOf(rest[l]!);
    final turn = _faceTurn(l, s, (h.way, h.face));
    final off = l.startsWith('hand')
        ? Vector3(-s * 0.018, -0.07, 0) * handSize
        : Vector3(0, -_ankleUp, fit.kind == 'sideWall' ? 0.22 : 0.08) *
              footSize;
    final held = turnOf[l] = turn * restTurn;
    final to = reach[l] = _turnBy(turn, off);
    // (a shoe as it is made: what sticks out furthest is what touches)
    if (fit.kind == 'sideWall' && shoes[l] != null) {
      to.x =
          side *
          shoes[l]!.map((p) => _turnBy(held, p).x * side).reduce(math.max);
    }
    contact[l] = _turnBy(held.conjugated(), to);
  }
  Map<String, (Vector3, double)> targets(double t) => {
    for (final e in fit.at(t).entries)
      e.key: (
        switch (fit.kind) {
          'sideWall' => own(e.key, e.value.at)..x = wallX,
          _ => () {
            // (on the floor, going back with it at one speed)
            final (_, y, z) = e.value.at;
            final z0 = fit.at(0)[e.key]!.at.$3;
            return own(e.key, fit.at(0)[e.key]!.at)
              ..y = y * scale
              ..z += (z - z0) * scale;
          }(),
        },
        e.value.on,
      ),
  };
  _platformGrips[clip] = PlatformGrip(fit.kind, wallX, scale, targets, contact);

  final ways = <Channel, (int, Quaternion, Quaternion)>{};
  for (final l in limbs) {
    final ch = _chains[l]!;
    final cu = rot(ch.$2), cl = rot(ch.$3), ce = rot(ch.$4);
    if (cu == null || cl == null || ce == null) continue;
    final n = cu.times.length;
    if (cl.times.length != n || ce.times.length != n) continue;
    for (var i = 0; i < n; i++) {
      final t = clip.loop && i == n - 1 ? 0.0 : cu.times[i];
      final (want, on) = targets(t)[l]!;
      if (on <= 0) continue;
      final end = want - reach[l]!;
      var aim = end.clone();
      for (var pass = 0; pass < (on < 0.999 ? 1 : 5); pass++) {
        restPose(c);
        clip.apply(math.min(cu.times[i], clip.duration - 1e-6));
        final w = _climbWorlds(c.root);
        if (pass > 0) {
          final off = end - w[ch.$4]!.getTranslation();
          if (off.length < 0.0005) break;
          aim += off;
        }
        final solved = _bend(w, ch, aim);
        if (solved == null) break;
        final (up, low, lowWorld) = solved;
        _putQ(cu, i, up, on, ways);
        _putQ(cl, i, low, on, ways);
        _putQ(
          ce,
          i,
          (lowWorld.conjugated() * turnOf[l]!)..normalize(),
          on,
          ways,
        );
      }
    }
  }
  for (final e in was.entries) {
    j[e.key]!.rotation = e.value;
  }
  hips.position = at;
}

/// A platformer move's numbers for a game (EXPORTS.md, "Platformer
/// moves").
Map<String, Object>? platformExtras(
  String id,
  AnimationClip clip,
  Character rig,
) {
  if (!platformGroups.containsKey(id)) return null;
  final join = platformJoins[id];
  double r(double v) => (v * 10000).round() / 10000;
  final size = rig.hipsY / _hipsUp;
  final grip = _platformGrips[clip];
  Map<String, Object> to((String, double) c) => {'clip': c.$1, 'at': r(c.$2)};
  return {
    if (join?.from case final f?) 'from': to(f),
    if (join?.next case final n?) 'next': to(n),
    // (the root is in the air: the game moves it up and down)
    if (_airPush[id] case final at?) ...{'airborne': true, 'pushAt': at},
    if (id.startsWith('wall') ||
        id == 'glideHang' ||
        id == 'groundPoundStart' ||
        id == 'groundPoundFall')
      'airborne': true,
    // The water's surface: metres over the root.
    if (id.startsWith('swim')) 'waterline': r(_waterline(rig)),
    if (_swimSpeed[id] case final v?) 'rootSpeed': r(v * size),
    if (id == 'swimOut') 'gripAt': _outIn,
    if (grip != null && grip.kind == 'sideWall')
      'grip': {
        'kind': 'sideWall',
        'side': grip.wallX > 0 ? 'left' : 'right',
        'at': [
          r(grip.wallX),
          for (final v in [grip.targets(0).values.first.$1]) ...[
            r(v.y),
            r(v.z),
          ],
        ],
      },
    // (measured off the clip's own knees)
    if (id == 'crawl' && grip != null) 'rootSpeed': r(_crawlSpeed * grip.scale),
    // The edge under the feet: a point on it, and the way out over it.
    if (_edgeUnder[id] case final z?)
      'edge': {
        'at': [0, 0, r(z * size)],
        'way': [0, 0, id == 'teeterFront' ? 1 : -1],
      },
    if (id.startsWith('wallSlide')) 'rootClimb': r(-_slideSpeed * size),
    if (id.startsWith('wallKick')) ...{
      'kickAt': _kickAt,
      'rootOffset': [0, 0],
      'rootTurnDegrees': id.endsWith('Left') ? -90 : 90,
    },
  };
}

/// How high over the root the water comes on [rig]: its neck, but always
/// under the bank it climbs out on (a kid's neck is high for its legs).
double _waterline(Character rig) {
  final size = rig.hipsY / _hipsUp;
  restPose(rig);
  final neck = _climbWorlds(rig.root)['neck']?.getTranslation().y;
  return math.min(
    (neck ?? _surface * size) + 0.03 * size,
    (_bank - 0.08) * size,
  );
}
