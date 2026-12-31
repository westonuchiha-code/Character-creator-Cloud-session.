/// The cat's moves, on the skeleton it shares with the dog. A cat is not
/// a small dog: it walks with its head low and its shoulders rolling,
/// stalks on its belly, sits upright with its tail round its paws, loafs
/// with its paws tucked under, stretches front down and rump up, pounces,
/// and meets a threat side-on with its back arched and its ears flat.
/// What a cat does the way a dog does (a flinch, a scratch behind the
/// ear, falling over) it shares with the dog.
part of '../dog/moves.dart';

/// Walk: four beats, quiet, the paws barely lifted.
const catWalk = DogGait(
  period: 0.9,
  duty: 0.66,
  travel: 0.44,
  lift: 0.05,
  drop: 0.025,
  phase: [0, 0.25, 0.5, 0.75],
);

/// Trot: the paws in diagonal pairs.
const catTrot = DogGait(
  period: 0.5,
  duty: 0.45,
  travel: 0.5,
  lift: 0.08,
  drop: 0.03,
  phase: [0.5, 0, 0, 0.5],
);

/// Run: bounds, the hind pair driving off almost together, the back
/// folding right up and stretching right out.
const catRun = DogGait(
  period: 0.36,
  duty: 0.25,
  travel: 0.58,
  lift: 0.16,
  drop: 0.05,
  phase: [0.0, 0.47, 0.05, 0.53],
);

/// Stalk: very slow, belly to the ground.
const catStalk = DogGait(
  period: 1.8,
  duty: 0.76,
  travel: 0.26,
  lift: 0.035,
  drop: 0.22,
  phase: [0, 0.25, 0.5, 0.75],
);

DogPose _catWalk(DogRig rig, double t, double length) {
  final s = rig.spec, g = catWalk;
  final c = t / length, w = 2 * math.pi * c;
  final (hl, fl, hr, fr) = _steps(s, g, c);
  return DogPose(
    offset: Vector3(0, -g.dropOf(s) + 0.004 * s.u * math.cos(2 * w), 0),
    roll: 0.02 * math.sin(w),
    // (The spine snakes and the shoulder blades roll as it goes.)
    loinYaw: 0.09 * math.sin(w + 0.6),
    chestYaw: -0.1 * math.sin(w + 0.6),
    chestRoll: 0.07 * math.sin(w + 1.2),
    neck: -0.3 + 0.02 * math.sin(2 * w),
    headPitch: 0.26,
    ears: 0.3,
    hindL: hl,
    frontL: fl,
    hindR: hr,
    frontR: fr,
    tailLift: 0.1,
    tailCurl: 0.12,
    tailSway: 0.1 * math.sin(w),
    tailWave: 0.1,
    tailPhase: w,
  );
}

DogPose _catTrot(DogRig rig, double t, double length) {
  final s = rig.spec, g = catTrot;
  final c = t / length, w = 2 * math.pi * c;
  final (hl, fl, hr, fr) = _steps(s, g, c);
  final bob = math.cos(2 * w);
  return DogPose(
    offset: Vector3(0, -g.dropOf(s) + 0.014 * s.u * _legK(s) * bob, 0),
    pitch: 0.012 * math.sin(2 * w),
    neck: -0.12,
    headPitch: 0.12,
    ears: 0.4,
    hindL: hl,
    frontL: fl,
    hindR: hr,
    frontR: fr,
    // (Tail straight up: a cat pleased to be going somewhere.)
    tailLift: 1.25,
    tailCurl: -0.12,
    tailSway: 0.08 * math.sin(w),
  );
}

DogPose _catRun(DogRig rig, double t, double length) {
  final s = rig.spec, g = catRun;
  final c = t / length, w = 2 * math.pi * c;
  final (hl, fl, hr, fr) = _steps(s, g, c);
  final k = s.u * _legK(s);
  final gather = 0.5 + 0.5 * math.cos(w - 2 * math.pi * 0.86);
  final stretch = 0.5 + 0.5 * math.cos(w - 2 * math.pi * 0.36);
  final air =
      0.09 * k * _bump(c % 1.0, 0.72, 0.88, 1.02) +
      0.09 * k * _bump((c + 1) % 1.0 - 1, -0.28, -0.12, 0.02) +
      0.03 * k * _bump(c % 1.0, 0.3, 0.38, 0.46);
  return DogPose(
    offset: Vector3(0, -g.dropOf(s) + air - 0.03 * k * gather, 0),
    pitch: 0.12 * gather - 0.08 * stretch,
    loin: -0.44 * gather + 0.18 * stretch,
    chest: -0.22 * gather + 0.1 * stretch,
    neck: 0.16 * gather - 0.2 * stretch,
    headPitch: 0.1 * stretch + 0.06,
    ears: -0.8,
    hindL: hl,
    frontL: fl,
    hindR: hr,
    frontR: fr,
    tailLift: 0.1 + 0.3 * stretch,
    tailCurl: 0.1 * gather,
    tailWave: 0.05,
    tailPhase: w,
  );
}

DogPose _catStalk(DogRig rig, double t, double length) {
  final s = rig.spec, g = catStalk;
  final c = t / length, w = 2 * math.pi * c;
  final (hl, fl, hr, fr) = _steps(s, g, c);
  return DogPose(
    offset: Vector3(0, -g.dropOf(s), 0),
    pitch: -0.03,
    chestRoll: 0.05 * math.sin(w + 1.2),
    // (The head held dead level and still, low, eyes on the prey.)
    neck: -0.42,
    headPitch: 0.4,
    ears: 0.6,
    hindL: hl,
    frontL: fl,
    hindR: hr,
    frontR: fr,
    tailLift: -0.2,
    tailCurl: 0.1,
    // (Only the tail's tip moves.)
    tailWave: 0.25,
    tailPhase: w * 4,
  );
}

/// Standing easy: a look about, an ear turned, the tail's tip flicking.
DogPose _catIdle(DogRig rig, double t, double length) {
  final k = t / length, w = 2 * math.pi * k;
  final flick = _bump(k, 0.62, 0.65, 0.7);
  final look = _ramp(k, 0.15, 0.25) - _ramp(k, 0.5, 0.6);
  return DogPose(
    chest: 0.01 * math.sin(w * 3),
    neck: -0.1 + 0.02 * math.sin(w),
    neckYaw: 0.35 * look,
    headYaw: 0.3 * look,
    headPitch: 0.1,
    lids: _blink(k),
    ears: 0.3,
    earsRight: 0.3 - 1.0 * flick,
    tailLift: 0.05,
    tailCurl: 0.15,
    tailWave: 0.18 * _bump(k, 0.3, 0.45, 0.6) + 0.04,
    tailPhase: w * 5,
  );
}

/// Sat upright, front paws together, the tail swept round them.
DogPose _catSit(DogRig rig, double t, double length) {
  final k = t / length, w = 2 * math.pi * k;
  final look = _ramp(k, 0.3, 0.4) - _ramp(k, 0.7, 0.8);
  return _sat(
    rig,
    1,
    lean: 0.06,
    neck: 0.05 + 0.02 * math.sin(w),
    headYaw: -0.4 * look,
    headPitch: 0.05,
    lids: _blink(k, 0.2),
    ears: 0.35,
    tailSway: 1.5 + 0.05 * math.sin(w * 2),
  );
}

/// The loaf: lying on its chest, all four paws tucked under, the tail
/// laid along its side. [down]: the head lowered and the eyes shut.
DogPose _loaf(DogRig rig, double t, double length, {double down = 0}) {
  final s = rig.spec;
  final w = 2 * math.pi * t / length;
  final (_, hind) = _sitHind(s, 1);
  final f = s.front;
  return DogPose(
    offset: Vector3(0, -s.standHeight * 0.5, 0),
    loin: -0.08,
    chest: 0.012 * math.sin(w * 2),
    neck: 0.05 - 0.7 * down,
    headPitch: 0.1 + 0.25 * down,
    headRoll: 0.2 * down,
    lids: math.max(_ramp(down, 0.2, 0.9), 0.35 + 0.65 * _blink(t / length)),
    ears: 0.2 - 0.3 * down,
    // (The forearms along the ground, the paws folded back under the
    // chest; the haunches either side.)
    frontL: DogLeg(
      z: f.top.z + f.lower * 0.9 - f.pastern * 0.9 - f.paw.z,
      x: -0.03 * s.u,
      pastern: -1.45,
    ),
    hindL: DogLeg(z: hind.z, x: hind.x - 0.02 * s.u, pastern: hind.pastern),
    tailFlat: 1,
    settle: 1,
    tailSway: 1.5,
    tailWave: 0.06 * (1 - down),
    tailPhase: w * 3,
  );
}

/// The stretch: front paws walked out ahead, chest right down, rump and
/// tail up, then a yawn.
DogPose _stretch(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final bow = _bump(k, 0.05, 0.3, 0.62);
  final yawn = _bump(k, 0.6, 0.72, 0.92);
  final deep = math.min(
    0.5,
    math.asin((_room(s) * 0.8 / s.front.top.z.abs()).clamp(0.0, 1.0)),
  );
  return DogPose(
    pitch: -deep * bow,
    loin: 0.22 * bow,
    chest: 0.1 * bow,
    neck: 0.3 * bow + 0.2 * yawn,
    headPitch: 0.2 * bow + 0.15 * yawn,
    jaw: 0.9 * yawn,
    tongue: 0.5 * yawn,
    lids: math.max(0.6 * bow, yawn),
    ears: 0.2 - 0.9 * yawn,
    frontL: DogLeg(
      z: (s.front.lower * 0.9) * bow,
      pastern: 1.0 * bow,
      toes: 0.25 * bow,
    ),
    tailLift: 0.3 + 0.9 * bow,
    tailCurl: 0.2 * bow,
  );
}

/// Washing: sat, a front paw lifted and licked, then drawn over the ear.
DogPose _groom(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final up = _bump(k, 0.06, 0.2, 0.94);
  final lick = math.sin(t * 9) * up;
  final over = _bump(k, 0.55, 0.7, 0.9);
  final high = (s.standHeight + s.front.top.y - s.pawHeight);
  return _sat(
    rig,
    1,
    lean: 0.04,
    neck: -(0.6 + 0.08 * lick) * up + 0.2 * over,
    neckYaw: 0.25 * up,
    headPitch: 0.25 * up,
    headRoll: 0.25 * over,
    tongue: 0.7 * up * (1 - over),
    jaw: 0.25 * up * (1 - over),
    lids: 0.6 * up,
    ears: 0.2,
    tailSway: 1.5,
    frontL: DogLeg(
      y: high * (0.95 + 0.25 * over + 0.03 * lick) * up,
      // (A bigger paw is held as much further out.)
      z: (0.16 * s.u + 2.4 * s.front.radius * (s.pawK - 1)) * up,
      x: -0.03 * s.u * up,
      pastern: -1.1 * up,
      toes: -0.5 * up,
    ),
    frontR: const DogLeg(),
  );
}

/// A meow: the head up, the mouth opening on each call.
DogPose _meow(DogRig rig, double t, double length) {
  final k = t / length;
  final call = _bump(k, 0.1, 0.24, 0.42) + _bump(k, 0.55, 0.68, 0.86);
  return DogPose(
    neck: 0.15 * call,
    headPitch: -0.22 * call,
    jaw: 0.7 * call,
    ears: 0.4,
    tailLift: 1.2,
    tailCurl: -0.15,
    tailSway: 0.1 * math.sin(2 * math.pi * k * 2),
  );
}

/// Pleased: the tail straight up and quivering, the back pushed up into
/// a stroke, the front paws treading.
DogPose _purr(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length, w = 2 * math.pi * k;
  final tread = math.sin(w * 3);
  // (A bigger paw comes up further, so its toes clear the ground.)
  final lift = 0.035 * s.u + 0.9 * s.front.radius * (s.pawK - 1);
  return DogPose(
    pitch: 0.03,
    loin: -0.1,
    chest: -0.06,
    neck: 0.1,
    headRoll: 0.25 * math.sin(w),
    headYaw: 0.15 * math.sin(w),
    lids: 0.7,
    ears: 0.5,
    frontL: DogLeg(
      y: lift * math.max(0.0, tread),
      toes: -0.3 * math.max(0.0, tread),
    ),
    frontR: DogLeg(
      y: lift * math.max(0.0, -tread),
      toes: -0.3 * math.max(0.0, -tread),
    ),
    tailLift: 1.35,
    tailCurl: -0.1,
    tailWave: 0.05,
    tailPhase: w * 12,
  );
}

/// The pounce: crouched, the rump wiggling, then the leap and the
/// landing on the front paws.
DogPose _pounce(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final crouch = _bump(k, 0, 0.2, 0.5);
  final wiggle = math.sin(t * 24) * _bump(k, 0.18, 0.32, 0.46);
  final go = _ramp(k, 0.46, 0.74);
  final air = math.sin(math.pi * go);
  final land = _bump(k, 0.7, 0.8, 1);
  final u = s.u * _legK(s).clamp(0.4, 1.2);
  final far = catPounce * s.u;
  DogLeg leg(bool front) => DogLeg(
    // (The hind paws leave last and land last.)
    z: far * _ramp(k, front ? 0.46 : 0.5, front ? 0.7 : 0.76),
    y: 0.2 * u * air * (front ? 1.0 : 0.8),
    pastern: (front ? 0.5 : -0.6) * air,
    toes: -0.5 * air,
  );
  return DogPose(
    offset: Vector3(
      0,
      0.28 * u * air - _down(s, 0.14 * u) * crouch - _down(s, 0.05 * u) * land,
      far * go,
    ),
    pitch: -0.05 * crouch + 0.22 * air * (1 - go) - 0.2 * air * go,
    loin: -0.2 * crouch + 0.2 * air,
    loinYaw: 0.14 * wiggle,
    neck: -0.3 * crouch + 0.1 * air,
    headPitch: 0.3 * crouch,
    ears: 0.6 - 1.2 * air,
    jaw: 0.5 * air,
    frontL: leg(true),
    hindL: leg(false),
    tailLift: -0.15 * crouch + 0.5 * air,
    tailSway: 0.5 * wiggle,
  );
}

/// How far a pounce carries it (a share of its size).
const catPounce = 1.1;

/// Ready to fight: crouched a little, ears half back, the tail lashing.
DogPose _catBattleIdle(DogRig rig, double t, double length) {
  final s = rig.spec;
  final w = 2 * math.pi * t / length;
  return DogPose(
    offset: Vector3(0, -_down(s, 0.07 * s.u) + 0.004 * s.u * math.sin(w), 0),
    pitch: -0.03,
    loin: -0.08,
    neck: -0.2,
    headPitch: 0.2,
    ears: -0.4,
    tailLift: 0.1,
    tailCurl: 0.1,
    tailSway: 0.7 * math.sin(w * 2),
    tailWave: 0.2,
    tailPhase: w * 2,
  );
}

/// The hiss: turned side-on, up on stiff legs, the back arched, ears
/// flat, mouth wide, the tail up and bristling.
DogPose _hiss(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length, w = 2 * math.pi * k;
  const up = 1.0;
  final spit = _bump(k, 0.25, 0.35, 0.6) + _bump(k, 0.65, 0.72, 0.9);
  // (The arch: the middle of the back pushed right up, the shoulders
  // left at their own height, the paws drawn in under it.)
  final loin = 0.72 + 0.04 * math.sin(w), chest = 0.5;
  final pitch = _curvedPitch(s, 0, loin, chest);
  final (reach, _) = _along(s, pitch, loin, chest);
  final short = s.front.top.z - reach;
  return DogPose(
    yaw: 0.45 * up,
    offset: Vector3(0, 0, short * 0.5),
    pitch: pitch,
    loin: -loin,
    chest: -chest,
    neck: 0.25,
    neckYaw: -0.5 * up,
    headPitch: 0.25,
    headYaw: -0.3 * up,
    jaw: 0.3 * up + 0.6 * spit,
    tongue: 0.2 * spit,
    lids: 0.3,
    ears: -1.1 * up,
    frontL: DogLeg(z: -short * 0.5),
    hindL: DogLeg(z: short * 0.5),
    tailLift: 1.1 * up,
    tailCurl: -0.25 * up,
    tailWave: 0.06,
    tailPhase: w * 6,
  );
}

/// A swipe: back on its haunches, a front paw up and slapped down, the
/// bite after it.
DogPose _swipe(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final back = _bump(k, 0, 0.24, 0.4);
  final hit = _bump(k, 0.34, 0.46, 0.8);
  final u = s.u * _legK(s).clamp(0.5, 1.2);
  // (The paw is drawn up under the chest: on legs shorter than there is
  // room for that, lower and out in front of it.)
  final room = (s.trunk.point(0.66, math.pi).y + s.standHeight) / (0.55 * u);
  final short = ((0.88 - room) / 0.16).clamp(0.0, 1.0);
  return DogPose(
    offset: Vector3(
      0,
      -_down(s, 0.05 * u) * back,
      -0.08 * u * back + 0.16 * u * hit,
    ),
    pitch: 0.14 * back - 0.04 * hit,
    loin: -0.12 * back + 0.08 * hit,
    neck: -0.1 * back - 0.15 * hit,
    headPitch: 0.25 * hit,
    jaw: 0.3 * back + 0.8 * hit,
    ears: -0.9,
    frontL: DogLeg(
      y: 0.55 * u * (1 - 0.35 * short) * back + 0.22 * u * hit,
      // (A bigger paw as much further out in front.)
      z:
          (0.05 + 0.3 * short) * u * back +
          2.4 * s.front.radius * (s.pawK - 1) * back +
          0.42 * u * hit,
      x: -0.04 * s.u * hit,
      pastern: -0.9 * back + 0.5 * hit,
      toes: -0.6 * back + 0.5 * hit,
    ),
    frontR: const DogLeg(),
    tailLift: 0.3,
    tailSway: 0.6 * math.sin(k * 30) * back,
  );
}

/// A yowl: head thrown up, mouth wide, the back up a little.
DogPose _yowl(DogRig rig, double t, double length) {
  final k = t / length;
  final up = _bump(k, 0.05, 0.35, 0.95);
  return DogPose(
    loin: -0.15 * up,
    chest: -0.1 * up,
    pitch: 0.1 * up,
    neck: 0.35 * up,
    headPitch: -0.45 * up,
    jaw: 0.95 * up,
    lids: 0.7 * up,
    ears: -0.7 * up,
    tailLift: 0.9 * up,
    tailWave: 0.15 * up,
    tailPhase: t * 20,
  );
}

/// Proud: chin up, tail straight up, a slow tread and a rub of the
/// head.
DogPose _catVictory(DogRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length, w = 2 * math.pi * k;
  final hop = _bump(k, 0.5, 0.62, 0.78);
  final u = s.u * _legK(s).clamp(0.4, 1.2);
  return DogPose(
    offset: Vector3(0, 0.06 * u * hop, 0),
    pitch: 0.16 * hop,
    neck: 0.2,
    headPitch: -0.15,
    headRoll: 0.2 * math.sin(w),
    ears: 0.5,
    frontL: DogLeg(y: 0.16 * u * hop, pastern: -0.6 * hop, toes: -0.4 * hop),
    tailLift: 1.4,
    tailCurl: -0.1,
    tailWave: 0.06,
    tailPhase: w * 10,
  );
}

/// The tail lashing, ears turned back.
DogPose _catIrritated(DogRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return DogPose(
    neck: -0.12,
    headPitch: 0.12,
    headYaw: 0.1 * math.sin(w),
    ears: -0.7,
    tailLift: 0.0,
    tailSway: 0.9 * math.sin(w * 3),
    tailWave: 0.3,
    tailPhase: w * 3,
  );
}

final catMoves = <DogMove>[
  DogMove(
    'idle',
    'Idle, standing (loop)',
    (s) => 4.0,
    _catIdle,
    group: 'field',
  ),
  DogMove(
    'battleIdle',
    'Battle idle, tail lashing (loop)',
    (s) => 1.6 * _pace(s),
    _catBattleIdle,
  ),
  DogMove('walk', 'Walk (loop)', catWalk.seconds, _catWalk, group: 'field'),
  DogMove(
    'trot',
    'Trot, tail up (loop)',
    catTrot.seconds,
    _catTrot,
    group: 'field',
  ),
  DogMove(
    'run',
    'Run, bounding (loop)',
    catRun.seconds,
    _catRun,
    group: 'field',
  ),
  DogMove(
    'creep',
    'Stalk, belly low (loop)',
    catStalk.seconds,
    _catStalk,
    group: 'field',
  ),
  DogMove(
    'sniff',
    'Sniff the ground (loop)',
    (s) => 3.0,
    _sniff,
    group: 'field',
  ),
  DogMove(
    'sit',
    'Sit, tail round its paws (loop)',
    (s) => 4.0,
    _catSit,
    group: 'field',
  ),
  DogMove(
    'loaf',
    'Loaf, paws tucked under (loop)',
    (s) => 4.0,
    _loaf,
    group: 'field',
  ),
  DogMove(
    'lie',
    'Lie, front paws out (loop)',
    (s) => 4.0,
    _lie,
    group: 'field',
  ),
  DogMove(
    'rest',
    'Rest, head down (loop)',
    (s) => 4.0,
    (r, t, l) => _loaf(r, t, l, down: 0.6),
    group: 'field',
  ),
  DogMove(
    'sleep',
    'Sleep, tucked up (loop)',
    (s) => 5.0,
    (r, t, l) => _loaf(r, t, l, down: 1),
    group: 'field',
  ),
  DogMove(
    'stretch',
    'Stretch and yawn',
    (s) => 3.2,
    _stretch,
    loop: false,
    group: 'field',
  ),
  DogMove(
    'groom',
    'Wash a paw and an ear (loop)',
    (s) => 4.0,
    _groom,
    group: 'field',
  ),
  DogMove(
    'meow',
    'Meow (loop)',
    (s) => 2.0,
    _meow,
    group: 'field',
    events: const [(0.24, 'meow', 'mouth'), (0.68, 'meow', 'mouth')],
  ),
  DogMove(
    'happy',
    'Pleased, tail up, treading (loop)',
    (s) => 2.4,
    _purr,
    group: 'field',
  ),
  DogMove('scratch', 'Scratch (loop)', (s) => 2.6, _scratch, group: 'field'),
  DogMove(
    'pounce',
    'Pounce',
    (s) => 1.7 * _pace(s),
    _pounce,
    loop: false,
    group: 'field',
    events: const [(0.74, 'land', 'mouth')],
  ),
  DogMove('nervous', 'Nervous (loop)', (s) => 2.4, _nervous, group: 'field'),
  DogMove(
    'scared',
    'Scared, cowering (loop)',
    (s) => 1.6,
    _scared,
    group: 'field',
  ),
  DogMove(
    'irritated',
    'Irritated, tail lashing (loop)',
    (s) => 1.8,
    _catIrritated,
    group: 'field',
  ),
  DogMove('threat', 'Hiss, back arched (loop)', (s) => 2.6, _hiss),
  DogMove('sick', 'Sick (loop)', (s) => 3.0, _sick, group: 'field'),
  DogMove(
    'attack',
    'Swipe and bite',
    (s) => 0.95 * _pace(s),
    _swipe,
    loop: false,
    events: const [(0.46, 'hit', 'mouth')],
  ),
  DogMove(
    'castMagic',
    'Yowl',
    (s) => 1.6,
    _yowl,
    loop: false,
    events: const [(0.4, 'cast', 'mouth')],
  ),
  DogMove('hit', 'Hit', (s) => 0.6, _hit, loop: false),
  DogMove('guard', 'Guard (loop)', (s) => 2.0, _guard),
  DogMove(
    'dodge',
    'Dodge, a hop aside',
    (s) => 0.7 * _pace(s),
    _dodge,
    loop: false,
  ),
  DogMove('ko', 'Knocked out', (s) => 1.6, _ko, loop: false),
  DogMove('victory', 'Victory, tail up (loop)', (s) => 2.4, _catVictory),
];

DogMove? catMove(String id) {
  for (final m in catMoves) {
    if (m.id == id) return m;
  }
  return null;
}

/// The gait a cat's move steps by (null: it does not travel).
DogGait? catGait(String id) => switch (id) {
  'walk' => catWalk,
  'trot' => catTrot,
  'run' => catRun,
  'creep' => catStalk,
  _ => null,
};
