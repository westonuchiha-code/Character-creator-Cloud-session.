// Moves for silent comedy skits: trying a locked door (ever harder),
// pushing it open with one finger, running into it, sitting down on a
// curb and slumping there, and standing smug with the arms folded.
// Written for a person whose hips stand 0.95 high ('lift' and 'slide'
// scale to others).
import 'moves.dart';
import 'moves_human.dart';
import 'moves_more.dart' show mixPose, onRight, standPose;

// ---------------------------------------------------------- a locked door

/// The right hand on a pull bar about a metre up, half a metre ahead.
const Pose _reach = {
  'upperArmL': (0, 0, 8),
  'upperArmR': (-58, 0, -4),
  'lowerArmR': (-22, 0, 0),
  'chest': (5, 0, 0),
  'head': (6, 0, 0),
};

/// Leaning back on the bar: the elbow bends, the body tips back, the knees
/// give and the free arm swings out ([k]: how hard).
Pose _tug(double k) => {
  'upperArmL': (-8 * k, 0, 10 + 14 * k),
  'lowerArmL': (-10 * k, 0, 0),
  'upperArmR': (-48, 0, -4),
  'lowerArmR': (-30 - 22 * k, 0, 0),
  'spine': (-5 * k, 0, 0),
  'chest': (-4 * k, 0, 0),
  'head': (-2 * k, 0, 0),
  'upperLegL': (-6 * k, 0, 0),
  'upperLegR': (-6 * k, 0, 0),
  'lowerLegL': (12 * k, 0, 0),
  'lowerLegR': (12 * k, 0, 0),
  'lift': (-0.015 * k, 0, 0),
};

/// Tries a door that is locked: reaches for the handle, tugs three times
/// (the last one hard), and lets go. The door's 'rattle' goes with the
/// tugs, from 0.45 s to 1.35 s.
final _tryDoor = Move('tryDoor', 'Try a locked door', 2.0, levelFeet: true, [
  (0, standPose),
  (0.35, _reach),
  (0.5, _tug(0.7)),
  (0.65, _reach),
  (0.8, _tug(0.8)),
  (0.95, _reach),
  (1.15, _tug(1.3)),
  (1.35, _reach),
  (1.6, _reach),
  (2.0, standPose),
], loop: false);

// ------------------------------------------------------------ on the curb

/// Sitting on a curb, the feet down in the gutter (0.12 under the seat):
/// knees up near the chest, the body folded over them, the head hung; the
/// fore arms lie on the knees (hand_place.dart). [k] sinks the head and
/// shoulders a little more (breathing out).
Pose _curb([double k = 0]) => {
  'lift': (-0.9, 0, 0),
  'upperLegL': (-134, 0, 4),
  'upperLegR': (-134, 0, -4),
  'lowerLegL': (146, 0, 0),
  'lowerLegR': (146, 0, 0),
  'spine': (18 + 2 * k, 0, 0),
  'chest': (12 + 2 * k, 0, 0),
  'neck': (10, 0, 0),
  'head': (20 + 6 * k, 0, 0),
  'upperArmL': (-40, 0, 8),
  'upperArmR': (-40, 0, -8),
  'lowerArmL': (-60, 0, 0),
  'lowerArmR': (-60, 0, 0),
};

/// Sits down on a curb (the actor stands on its top, facing out over the
/// road) and stays there. [curbSlump] carries on from where it ends.
final _sitCurb = Move('sitCurb', 'Sit on the curb', 1.4, levelFeet: true, [
  (0, standPose),
  (
    0.55,
    {
      'lift': (-0.35, 0, 0),
      'upperLegL': (-60, 0, 3),
      'upperLegR': (-60, 0, -3),
      'lowerLegL': (80, 0, 0),
      'lowerLegR': (80, 0, 0),
      'spine': (22, 0, 0),
      'chest': (8, 0, 0),
      'upperArmL': (-30, 0, 8),
      'upperArmR': (-30, 0, -8),
      'lowerArmL': (-40, 0, 0),
      'lowerArmR': (-40, 0, 0),
    },
  ),
  (1.0, _curb(1)),
  (1.4, _curb()),
], loop: false);

/// Sitting slumped on a curb, breathing (a loop).
final _curbSlump = Move('curbSlump', 'Slumped on the curb (loop)', 3.2, [
  (0, _curb()),
  (1.6, _curb(1)),
  (3.2, _curb()),
], levelFeet: true);

// ------------------------------------------------------------- on a seat

/// Sitting on a chair, a sofa or a bench: thighs level, shins down, the
/// hands on the thighs; [k] breathes (the chest and head a little lower).
Pose _seated([double k = 0]) => {
  'lift': (-0.45, 0, 0),
  'upperLegL': (-90, 0, 3),
  'upperLegR': (-90, 0, -3),
  'lowerLegL': (90, 0, 0),
  'lowerLegR': (90, 0, 0),
  'spine': (-4 + 2 * k, 0, 0),
  'chest': (2 * k, 0, 0),
  'head': (2 + 3 * k, 0, 0),
  'upperArmL': (-30, 0, 6),
  'upperArmR': (-30, 0, -6),
  'lowerArmL': (-40, 0, 0),
  'lowerArmR': (-40, 0, 0),
};

/// Sits down on a seat behind: a step back (0.45 m, see [moveTravel]) as
/// the knees bend, and stays seated. Stand them where the seat's front
/// edge is, facing away from it; Clip Studio's room scenes lift them to
/// the seat's height. [seated] carries on from where it ends.
final _sitSeat = Move('sitSeat', 'Sit down on a seat behind', 1.3, [
  (0, standPose),
  (
    0.6,
    {
      'lift': (-0.2, 0, 0),
      'upperLegL': (-45, 0, 3),
      'upperLegR': (-45, 0, -3),
      'lowerLegL': (50, 0, 0),
      'lowerLegR': (50, 0, 0),
      'spine': (20, 0, 0),
      'upperArmL': (-20, 0, 8),
      'upperArmR': (-20, 0, -8),
      'lowerArmL': (-30, 0, 0),
      'lowerArmR': (-30, 0, 0),
    },
  ),
  (1.3, _seated()),
], loop: false);

/// Sitting on a seat, breathing (a loop).
final _seatedLoop = Move('seated', 'Sitting on a seat (loop)', 3.0, [
  (0, _seated()),
  (1.5, _seated(1)),
  (3.0, _seated()),
]);

// ------------------------------------------------------------------ smug

/// Arms folded (laid over each other by hand_place.dart), chin up, the
/// weight on one leg; [k] tips the head to the side.
Pose _smug(double k) => mixPose(onRight(1), {
  'chest': (-3, 0, 2.5),
  'neck': (-4, 0, 0),
  'head': (-10, 6 * k, 6 * k),
  'upperArmL': (-40, 0, -28),
  'lowerArmL': (-100, 0, -35),
  'upperArmR': (-45, 0, 28),
  'lowerArmR': (-100, 0, 35),
});

/// Smug: arms folded, chin up, a slow tilt of the head (a loop).
final _smugFold = Move('smugFold', 'Smug, arms folded (loop)', 3.0, [
  (0, _smug(0)),
  (1.5, _smug(1)),
  (3.0, _smug(0)),
], levelFeet: true);

// --------------------------------------------------------------- coffee

/// The right fore arm up, a cup (held in the right hand) at the chest;
/// [k] takes it up to the lips, the head tipping back.
Pose _cup(double k) => {
  'upperArmL': (0, 0, 7),
  'upperArmR': (-12 - 28 * k, 0, -10 - 4 * k),
  'lowerArmR': (-95 - 30 * k, 0, 0),
  'chest': (-1 - 2 * k, 0, 0),
  'head': (-10 * k, 0, 0),
};

/// Standing with a cup at the chest, taking a sip now and then (a loop).
final _sip = Move('sip', 'Sip from a cup (loop)', 4.0, [
  (0, _cup(0)),
  (1.4, _cup(0)),
  (1.9, _cup(1)),
  (2.6, _cup(1)),
  (3.1, _cup(0)),
  (4.0, _cup(0)),
]);

// ------------------------------------------------------- a harder go at it

/// Both hands on the pull bar.
const Pose _reach2 = {
  'upperArmL': (-58, 0, 6),
  'lowerArmL': (-22, 0, 0),
  'upperArmR': (-58, 0, -6),
  'lowerArmR': (-22, 0, 0),
  'chest': (5, 0, 0),
  'head': (6, 0, 0),
};

/// Hauling back on the bar with both hands ([k]: how hard), the head
/// whipping to one side ([s]: -1 .. 1).
Pose _haul(double k, [double s = 0]) => {
  'upperArmL': (-46, 0, 6),
  'lowerArmL': (-30 - 20 * k, 0, 0),
  'upperArmR': (-46, 0, -6),
  'lowerArmR': (-30 - 20 * k, 0, 0),
  'spine': (-6 * k, 0, 0),
  'chest': (-4 * k, 0, 0),
  'head': (-3 * k, 10 * s, 5 * s),
  'upperLegL': (-8 * k, 0, 0),
  'upperLegR': (-8 * k, 0, 0),
  'lowerLegL': (15 * k, 0, 0),
  'lowerLegR': (15 * k, 0, 0),
  'lift': (-0.02 * k, 0, 0),
};

/// Tries the door again, harder: both hands, five tugs, each one harder
/// than the last. The door's 'rattle2' goes with them (0.35 s to 1.75 s).
final _tryDoorHard = Move(
  'tryDoorHard',
  'Try a locked door, harder',
  2.0,
  [
    (0, standPose),
    (0.3, _reach2),
    for (var i = 0; i < 5; i++) ...[
      (
        0.42 + i * 0.28,
        _haul(1.1 + i * 0.22, i == 4 ? 0 : (i.isEven ? -1 : 1)),
      ),
      (0.56 + i * 0.28, _reach2),
    ],
    (2.0, standPose),
  ],
  levelFeet: true,
  loop: false,
);

/// One foot up against the door, hauling with all their weight ([k]),
/// the head shaking ([s]).
Pose _brace(double k, [double s = 0]) => {
  ..._haul(k, s),
  'spine': (-9 * k, 0, 0),
  'upperLegL': (-74, 0, 4),
  'lowerLegL': (66 - 12 * k, 0, 0),
  'upperLegR': (-6 * k, 0, 0),
  'lowerLegR': (12 * k, 0, 0),
};

/// Frantic: a foot up on the door, ten fast yanks, the head shaking. The
/// door's 'rattle3' goes with them (0.35 s to 2.15 s).
final _tryDoorFrantic = Move(
  'tryDoorFrantic',
  'Try a locked door, frantic',
  2.4,
  [
    (0, standPose),
    (0.3, _brace(0.3)),
    for (var i = 0; i < 10; i++) ...[
      (0.4 + i * 0.18, _brace(1.5 + i * 0.07, i.isEven ? -1 : 1)),
      (0.49 + i * 0.18, _brace(0.5, i.isEven ? -0.4 : 0.4)),
    ],
    (2.4, standPose),
  ],
  levelFeet: true,
  loop: false,
);

// ----------------------------------------------------- a one-finger push

/// The left arm out at the door, a finger's push ([k] 0: the hand up by
/// the chest, 1: the arm straight out); the right hand stays at the chest
/// (with a cup, if one is held), the chin up.
Pose _push(double k) => {
  'upperArmR': (-12, 0, -10),
  'lowerArmR': (-95, 0, 0),
  'upperArmL': (-40 - 42 * k, 0, 6 - 4 * k),
  'lowerArmL': (-44 + 40 * k, 0, 0),
  'chest': (2 * k, 0, 0),
  'head': (-5, 0, 0),
};

/// Pushes a door open with one finger, casually. A closed door within
/// reach swings open with the push (0.55 s to 1.45 s).
final _pushDoor = Move('pushDoor', 'Push a door open (one finger)', 1.6, [
  (0, _cup(0)),
  (0.4, _push(0)),
  (0.55, _push(0.15)),
  (1.0, _push(1)),
  (1.25, _push(1)),
  (1.6, _cup(0)),
], loop: false);

// ------------------------------------------------------ into a shut door

/// Sitting on the ground, legs out, propped on the hands; the head
/// lolling ([s]: -1 .. 1).
Pose _sitDazed(double s) => {
  'lift': (-0.78, 0, 0),
  'upperLegL': (-88, 0, 6),
  'upperLegR': (-84, 0, -6),
  'lowerLegL': (8, 0, 0),
  'lowerLegR': (16, 0, 0),
  'spine': (-12, 0, 0),
  'chest': (-4, 0, 0),
  'upperArmL': (34, 0, 22),
  'upperArmR': (34, 0, -22),
  'lowerArmL': (-10, 0, 0),
  'lowerArmR': (-10, 0, 0),
  'head': (10, 10 * s, 9 * s),
};

/// Runs smack into a shut door: flattens on it, is knocked back
/// (0.7 m, see [moveTravel]), staggers and sits down hard, dazed. Give it
/// a hurt face ('pain' unless the recipe says). A closed door within reach
/// shudders with the hit.
final _bounceOff = Move(
  'bounceOff',
  'Run into a shut door',
  2.0,
  [
    (
      0,
      {
        'spine': (14, 0, 0),
        'chest': (6, 0, 0),
        'upperArmL': (30, 0, 10),
        'upperArmR': (-40, 0, -10),
        'lowerArmL': (-60, 0, 0),
        'lowerArmR': (-60, 0, 0),
        'upperLegL': (-30, 0, 0),
        'lowerLegL': (40, 0, 0),
        'upperLegR': (10, 0, 0),
        'lowerLegR': (20, 0, 0),
      },
    ),
    (
      0.08,
      {
        'spine': (-4, 0, 0),
        'chest': (-6, 0, 0),
        'head': (-16, 0, 0),
        'upperArmL': (-100, 0, 55),
        'upperArmR': (-100, 0, -55),
        'lowerArmL': (-10, 0, 0),
        'lowerArmR': (-10, 0, 0),
        'upperLegL': (-10, 0, 0),
        'lowerLegL': (10, 0, 0),
      },
    ),
    (
      0.3,
      {
        'lift': (-0.04, 0, 0),
        'spine': (-16, 0, 0),
        'chest': (-10, 0, 0),
        'head': (8, 0, 10),
        'upperArmL': (-70, 0, 40),
        'upperArmR': (-70, 0, -40),
        'lowerArmL': (-30, 0, 0),
        'lowerArmR': (-30, 0, 0),
        'upperLegL': (-35, 0, 0),
        'lowerLegL': (50, 0, 0),
        'upperLegR': (-10, 0, 0),
        'lowerLegR': (30, 0, 0),
      },
    ),
    (
      0.55,
      {
        'lift': (-0.08, 0, 0),
        'spine': (-6, 0, 6),
        'head': (6, 12, -10),
        'upperArmL': (-10, 0, 50),
        'upperArmR': (-10, 0, -50),
        'upperLegL': (-25, 0, 0),
        'lowerLegL': (40, 0, 0),
        'upperLegR': (-15, 0, 0),
        'lowerLegR': (30, 0, 0),
      },
    ),
    (
      0.8,
      {
        'lift': (-0.1, 0, 0),
        'spine': (-4, 0, -8),
        'head': (4, -12, 10),
        'upperArmL': (-20, 0, 45),
        'upperArmR': (-20, 0, -45),
        'upperLegL': (-20, 0, 0),
        'lowerLegL': (36, 0, 0),
        'upperLegR': (-28, 0, 0),
        'lowerLegR': (44, 0, 0),
      },
    ),
    (
      1.15,
      {
        'lift': (-0.45, 0, 0),
        'spine': (-12, 0, 0),
        'head': (6, 0, 0),
        'upperArmL': (30, 0, 25),
        'upperArmR': (30, 0, -25),
        'upperLegL': (-60, 0, 0),
        'lowerLegL': (50, 0, 0),
        'upperLegR': (-60, 0, 0),
        'lowerLegR': (50, 0, 0),
      },
    ),
    (1.45, _sitDazed(1)),
    (1.75, _sitDazed(-1)),
    (2.0, _sitDazed(0.6)),
  ],
  levelFeet: true,
  loop: false,
);

/// Sat on the ground after a knock, dazed, the head going round (a loop).
final _sitDazedLoop = Move('sitDazed', 'Sit dazed on the ground (loop)', 2.0, [
  (0, _sitDazed(0.6)),
  (0.5, _sitDazed(-0.4)),
  (1.0, _sitDazed(-1)),
  (1.5, _sitDazed(0.2)),
  (2.0, _sitDazed(0.6)),
], levelFeet: true);

/// Moves that carry the one doing them along the ground: metres forward
/// (negative: back) along the way they face, between two times of the
/// move (seconds), easing out. The step ends where they land.
const moveTravel = <String, (double, double, double)>{
  'bounceOff': (-0.7, 0.08, 0.6),
  'sitSeat': (-0.45, 0.15, 0.9),
};

/// What a skit move does to a door near the one doing it: the door's
/// move ('rattle', 'rattle2', 'rattle3': ever harder shaking; 'doorOpening':
/// it swings open; 'doorBump': it shudders), from and to (seconds into the
/// move), and how near (metres) the door must be.
typedef DoorBeat = ({String door, double from, double to, double reach});

const doorBeats = <String, DoorBeat>{
  'tryDoor': (door: 'rattle', from: 0.45, to: 1.35, reach: 3),
  'tryDoorHard': (door: 'rattle2', from: 0.35, to: 1.75, reach: 3),
  'tryDoorFrantic': (door: 'rattle3', from: 0.35, to: 2.15, reach: 3),
  'pushDoor': (door: 'doorOpening', from: 0.55, to: 1.45, reach: 1.8),
  'bounceOff': (door: 'doorBump', from: 0.05, to: 0.7, reach: 1.8),
};

/// The skit moves as keyed.
final skitKeyed = <Move>[
  _tryDoor,
  _sitCurb,
  _curbSlump,
  _smugFold,
  _sip,
  _tryDoorHard,
  _tryDoorFrantic,
  _pushDoor,
  _bounceOff,
  _sitDazedLoop,
  _sitSeat,
  _seatedLoop,
];

/// The skit moves as played (with a body's timing).
final skitMoves = <Move>[
  // (the sip and the push are arms and head only: played as keyed, their
  // legs still)
  for (final m in skitKeyed)
    m.id == 'sip' || m.id == 'pushDoor' ? m : humanMove(m),
];
