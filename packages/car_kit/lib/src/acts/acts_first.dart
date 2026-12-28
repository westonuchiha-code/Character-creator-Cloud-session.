// The first six: happy, attack, hurt, poisoned, asleep, knocked out.
part of 'acts.dart';

// ---------------------------------------------------------------- acting
//
// Each act is written the way a body is animated: a wind-up before every
// move, the move itself fast, then the weight arriving late (the body
// goes on down after the wheels have stopped, and swings back up past
// level before it rests).

/// The engine ticking over: a tremble too small to read as a move.
void _idle(Pose p, double t) {
  p.heave = 0.0025 * _wave(t, 0.1);
  p.roll += 0.0015 * _wave(t, 0.1, 0.25);
}

// HAPPY (Hot Hatch): a dog greeting you. It bows (nose down, tail up),
// then rocks nose and tail in turn, getting higher; then wags (rolling
// side to side, wheels swinging, lamps winking left and right); then one
// jump off all four.
void _happy(Pose p, double t, ActCar r) {
  _idle(p, t);
  // (The rocking: each landing throws the other end up.)
  const f1 = 0.24, r1 = 0.52, f2 = 0.82, r2 = 1.12, wag0 = 1.46, wag1 = 2.2;
  const j0 = 2.26, j1 = 2.42, jLand = 2.76;
  // The bow before the first hop.
  p.front += key(t, [
    (0, 0, E.io),
    (0.14, -0.08, E.out),
    (f1, -0.09, E.lin),
    (f1 + 0.04, 0, E.out),
  ]);
  p.rear += key(t, [(0, 0, E.io), (0.2, 0.035, E.io), (f1 + 0.1, 0, E.io)]);
  p.front += hop(t, f1, 0.28, 0.25) + hop(t, f2, 0.3, 0.34);
  p.rear += hop(t, r1, 0.3, 0.24) + hop(t, r2, 0.32, 0.29);
  // (The end that is down is pushed into its springs as the other goes.)
  p.rear += -hop(t, f1, 0.2, 0.05) - hop(t, f2, 0.2, 0.06);
  p.front += -hop(t, r1, 0.2, 0.05) - hop(t, r2, 0.2, 0.05);
  for (final land in [f1 + 0.28, f2 + 0.3]) {
    p.front += spring(t, land, -0.065, 3.6, 9);
  }
  for (final land in [r1 + 0.3, r2 + 0.32]) {
    p.rear += spring(t, land, -0.06, 3.6, 9);
  }
  // The wag.
  final wag = key(t, [
    (wag0, 0, E.lin),
    (wag0 + 0.12, 1, E.out),
    (wag1 - 0.15, 1, E.lin),
    (wag1, 0, E.io),
  ]);
  final sw = math.sin(2 * math.pi * 3.6 * (t - wag0));
  p.roll += 0.078 * wag * sw;
  p.steer = 0.45 * wag * math.sin(2 * math.pi * 3.6 * (t - wag0) - 0.9);
  p.z += 0.045 * wag * math.sin(2 * math.pi * 3.6 * (t - wag0) - 0.5);
  p.yaw += 0.035 * wag * math.sin(2 * math.pi * 3.6 * (t - wag0) - 0.5);
  // The jump: down, off the ground, the body arriving after the wheels.
  p.heave = key(t, [
    (wag1 - 0.05, 0, E.io),
    (j0 + 0.04, -0.03, E.io),
    (j1, -0.09, E.out),
    (j1 + 0.03, 0, E.out),
  ]);
  p.heave = hop(t, j1, jLand - j1, 0.4);
  p.heave = spring(t, jLand, -0.085, 3.4, 9);
  p.front += hop(t, j1, jLand - j1, 0.07);
  // Lamps: wide awake; high beam at the top of each hop, a wink a side
  // through the wag.
  final top = [
    f1 + 0.14,
    f2 + 0.15,
    (j1 + jLand) / 2,
  ].any((a) => (t - a).abs() < 0.09);
  p.open['lamps'] = 1;
  p.lights = CarLights(
    beam: top ? Beam.high : Beam.low,
    indicate: wag > 0.3
        ? (sw > 0 ? Indicate.right : Indicate.left)
        : Indicate.off,
    fogs: top,
  );
}

// ATTACK (Kei Truck): a bull. It backs off and rears (nose up, sat on
// its rear springs), paws the ground (rear wheels spinning, smoke), lamps
// up to high; charges with its front wheels off the ground; stops dead on
// the target (nose down, tail kicked up into the air); bounces off it,
// and backs away to its mark with its reversing lamps on.
const _aStart = -0.6, _aBack = -0.95, _aHit = 0.62;
void _attack(Pose p, double t, ActCar r) {
  _idle(p, t);
  const coil = 0.5, go = 0.88, hit = 1.06, off = 1.5, home0 = 1.7;
  const home1 = 2.6;
  final x = key(t, [
    (0.1, _aStart, E.io),
    (coil, _aBack, E.io),
    (go, _aBack - 0.04, E.lin),
    (hit, _aHit, E.inn),
    (hit + 0.16, _aHit - 0.3, E.out),
    (off, _aHit - 0.33, E.io),
    (home0, _aHit - 0.33, E.lin),
    (home1, _aStart, E.io),
  ]);
  p.x = x;
  // (The front wheels roll with the ground; the rear ones spin up as it
  // paws, then bite.)
  p.spinF = -(x - _aStart) / r.radius;
  p.spinR =
      p.spinF -
      key(t, [(coil - 0.05, 0, E.lin), (go, 30, E.inn), (hit, 38, E.out)]);
  // Rearing back, then the charge with the nose up, then onto its nose.
  p.rear += key(t, [
    (0.1, 0, E.io),
    (coil, -0.04, E.io),
    (go, -0.05, E.lin),
    (hit, -0.035, E.lin),
    (hit + 0.02, 0, E.lin),
  ]);
  p.rear += hop(t, hit, 0.4, 0.36) + spring(t, hit + 0.4, -0.05, 3.2, 7);
  p.front += key(t, [
    (0.1, 0, E.io),
    (coil, 0.07, E.io),
    (go - 0.06, 0.085, E.lin),
    (go + 0.07, 0.22, E.out),
    (hit - 0.03, 0.17, E.lin),
    (hit + 0.04, -0.05, E.inn),
    (hit + 0.42, 0.02, E.io),
    (hit + 0.62, 0, E.io),
  ]);
  // Pawing: the engine's kick rocks it on each blip.
  for (final blip in [0.4, 0.58, 0.74]) {
    p.roll += spring(t, blip, 0.03, 7, 9);
  }
  p.roll +=
      key(t, [(coil, 0, E.lin), (go, 1, E.lin), (go + 0.05, 0, E.lin)]) *
      0.008 *
      _wave(t, 0.1);
  // Backing home: a dip as it sets off, a nod as it stops.
  p.front += spring(t, home0, -0.02, 1.6, 5) + spring(t, home1, 0.03, 2.6, 7);
  p.rear += spring(t, home1, -0.03, 2.6, 7);
  p.flash = key(t, [
    (hit - 0.001, 0, E.step),
    (hit, 0.5, E.step),
    (hit + 0.1, 0, E.lin),
  ]);
  p.lights = CarLights(
    beam: t > 0.34 && t < off ? Beam.high : Beam.low,
    fogs: t > 0.34 && t < off,
    brake: t >= hit && t < off,
    reverse: (t > 0.12 && t < coil) || (t > home0 && t < home1),
  );
}

// HURT (Hot Hatch): hit on the nose. It is knocked back on locked
// wheels with its nose thrown up, shuts its eyes (the pop-up lamps snap
// down, lights out) and turns its face away; cowers low and shaking;
// then peeps (lids half up), opens them, creeps back to its mark and
// shakes itself off.
void _hurt(Pose p, double t, ActCar r) {
  const hit = 0.15, peep = 1.1, wake = 1.36, back0 = 1.46, back1 = 2.15;
  if (t < hit || t > wake) _idle(p, t);
  const far = 0.62;
  final x = key(t, [
    (hit, 0, E.step),
    (hit + 0.32, -far, E.out),
    (back0, -far, E.lin),
    (back1, 0, E.io),
  ]);
  p.x = x;
  // (Wheels locked while it slides; they roll it home.)
  p.spinF = p.spinR =
      -key(t, [(back0, 0, E.lin), (back1, far, E.io)]) / r.radius;
  p.yaw = key(t, [
    (hit, 0, E.step),
    (hit + 0.26, 0.3, E.out),
    (peep, 0.27, E.io),
    (back0, 0.2, E.io),
    (back1, 0, E.io),
  ]);
  p.z = key(t, [
    (hit, 0, E.step),
    (hit + 0.3, -0.12, E.out),
    (back0, -0.12, E.lin),
    (back1, 0, E.io),
  ]);
  // Nose thrown up and back down hard; the tail sat on.
  p.front += hop(t, hit, 0.26, 0.2) + spring(t, hit + 0.26, -0.07, 3.6, 7);
  p.rear += -hop(t, hit, 0.2, 0.07) + spring(t, hit + 0.2, 0.03, 3.2, 7);
  p.roll += spring(t, hit, -0.06, 2.8, 5);
  // Cowering: down at the nose, shivering, until it dares look.
  final cower = key(t, [
    (hit + 0.3, 0, E.lin),
    (hit + 0.48, 1, E.out),
    (peep, 1, E.lin),
    (wake + 0.14, 0, E.io),
  ]);
  p.front += -0.075 * cower;
  p.rear += -0.035 * cower;
  p.roll +=
      0.016 *
      cower *
      _wave(t, 0.1) *
      key(t, [(hit + 0.3, 1, E.lin), (peep, 0.3, E.lin)]);
  p.steer = key(t, [
    (hit, 0, E.step),
    (hit + 0.2, -0.5, E.out),
    (back0, -0.45, E.io),
    (back1 - 0.1, 0, E.io),
  ]);
  // Shaking it off, home again.
  p.roll +=
      key(t, [
        (back1 - 0.14, 0, E.lin),
        (back1, 1, E.lin),
        (back1 + 0.25, 0, E.lin),
      ]) *
      0.045 *
      math.sin(2 * math.pi * 5 * (t - back1));
  // The eyes.
  final lids = key(t, [
    (hit, 1, E.step),
    (hit + 0.08, 0, E.lin),
    (peep, 0, E.lin),
    (peep + 0.1, 0.4, E.out),
    (wake - 0.05, 0.4, E.lin),
    (wake + 0.05, 1, E.back),
  ]);
  p.open['lamps'] = lids.clamp(0.0, 1.0);
  final lit = t < hit || t > wake;
  p.lights = CarLights(
    beam: lit ? Beam.low : Beam.off,
    brake: t >= hit && t < hit + 0.5,
  );
  p.flash = key(t, [
    (hit - 0.001, 0, E.step),
    (hit, 0.55, E.step),
    (hit + 0.12, 0, E.lin),
  ]);
}

// POISONED (Kei Truck): seasick. It hangs low and knock-kneed (front
// wheels turned in), swimming round slowly, its lamps guttering; then
// draws itself up and back, and heaves forward twice, tail in the air,
// coughing green out of its nose; and sags back, shivering.
void _poisoned(Pose p, double t, ActCar r) {
  const T = 4.0, gulp = 2.0, heave1 = 2.42, heave2 = 2.86, done = 3.5;
  // The sag, and the slow swim round.
  p.front += -0.02;
  p.rear += -0.008;
  p.toe = 0.3 + 0.04 * _wave(t, T / 2);
  final swim = key(t, [
    (0, 1, E.lin),
    (gulp, 1, E.lin),
    (heave1, 0.15, E.io),
    (done, 0.4, E.io),
    (T, 1, E.io),
  ]);
  p.roll += swim * (0.042 * _wave(t, T) + 0.012 * _wave(t, T / 2, 0.2));
  final nod = swim * 0.016 * _wave(t, T, 0.25);
  p.front += nod;
  p.rear -= nod * 0.6;
  p.z += swim * 0.075 * _wave(t, T, 0.08);
  p.yaw += swim * 0.05 * _wave(t, T, 0.33);
  p.steer = 0.07 * _wave(t, T, 0.1);
  // The retch: up and back, then thrown forward, twice.
  final back =
      key(t, [
        (gulp, 0, E.io),
        (heave1 - 0.04, 1, E.io),
        (heave1 + 0.07, 0, E.inn),
      ]) +
      key(t, [
        (heave1 + 0.18, 0, E.io),
        (heave2 - 0.03, 0.6, E.io),
        (heave2 + 0.07, 0, E.inn),
      ]);
  p.front += 0.075 * back;
  p.rear += -0.035 * back;
  p.x += -0.13 * back;
  for (final (h, k) in [(heave1, 1.0), (heave2, 0.65)]) {
    p.front += k * (-hop(t, h, 0.3, 0.035) + spring(t, h + 0.3, 0.015, 2.2, 5));
    p.rear += k * hop(t, h + 0.02, 0.32, 0.2);
    p.x += k * hop(t, h, 0.42, 0.16);
  }
  // Shivering after it.
  p.roll +=
      key(t, [
        (heave2 + 0.2, 0, E.lin),
        (heave2 + 0.35, 1, E.lin),
        (done + 0.3, 0, E.lin),
      ]) *
      0.01 *
      _wave(t, 0.1);
  // Lamps guttering: mostly dim, dropping out, shut tight in the retch.
  final f = (t * actRate).round();
  const gutter = [1, 1, 0, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 1, 1, 0, 1, 1, 1, 1];
  final shut = t > gulp + 0.25 && t < done - 0.3;
  p.lights = CarLights(
    beam: !shut && gutter[f % gutter.length] == 1 ? Beam.low : Beam.parking,
  );
}

// ASLEEP (Hot Hatch): eyes shut (pop-up lamps down), slumped on its
// springs to one side with its wheels flopped over, breathing: the body
// fills slowly, nose first, holds, and sinks; a bubble at its nose swells
// as it breathes out and shrinks as it breathes in. Once a breath its
// lids flutter (a dream).
void _asleep(Pose p, double t, ActCar r) {
  const T = 4.0;
  final breath = key(t, [
    (0, 0, E.io),
    (1.5, 1, E.io),
    (1.85, 1, E.lin),
    (3.5, 0, E.io),
    (T, 0, E.lin),
  ]);
  p.front += -0.07 + 0.06 * breath;
  p.rear += -0.045 + 0.022 * breath;
  p.roll += 0.035 - 0.012 * breath;
  p.steer = 0.36 + spring(t, 2.72, 0.06, 3, 6);
  // (The bubble lags the breath a little.)
  final out =
      1 -
      key(t, [
        (0, 0, E.io),
        (0.12, 0, E.lin),
        (1.6, 1, E.io),
        (1.95, 1, E.lin),
        (3.6, 0, E.io),
        (T, 0, E.lin),
      ]);
  p.bubble = 0.04 + 0.19 * out + 0.005 * _wave(t, 0.5);
  final flutter = key(t, [
    (2.6, 0, E.lin),
    (2.68, 0.24, E.out),
    (2.78, 0.04, E.io),
    (2.86, 0.16, E.out),
    (3.0, 0, E.io),
  ]);
  p.open['lamps'] = flutter;
  p.lights = CarLights.off;
}

// KNOCKED OUT (Kei Truck): a heavy hit throws it up and back, turning
// over; it comes down on its side, bounces, teeters toward its roof and
// back, and lies there: lamps dead, the wheels in the air running down
// and the front ones flopped over, steaming, stars going round over it.
const _koSide = -1.0;
void _knockedOut(Pose p, double t, ActCar r) {
  const hit = 0.2, land = 0.82, land2 = 1.1, still = 2.3;
  if (t < hit) _idle(p, t);
  p.x = key(t, [
    (hit, 0, E.step),
    (land, -0.8, E.lin),
    (land2, -1.0, E.out),
    (land2 + 0.3, -1.05, E.out),
  ]);
  p.z = key(t, [(hit, 0, E.step), (land, -0.1, E.lin), (land2, -0.14, E.out)]);
  p.yaw = key(t, [
    (hit, 0, E.step),
    (land, -0.2, E.lin),
    (land2, -0.28, E.out),
    (land2 + 0.5, -0.3, E.out),
  ]);
  p.y = hop(t, hit, land - hit, 0.52) + hop(t, land, land2 - land, 0.13);
  // Over onto its side: past it toward the roof, back toward its wheels,
  // and to rest.
  const q = math.pi / 2;
  p.tip =
      _koSide *
      (key(t, [
        (hit, 0, E.step),
        (hit + 0.1, 0.12, E.out),
        (land, q * 0.96, E.lin),
        (land2 + 0.12, q * 1.22, E.out),
        (land2 + 0.5, q * 0.86, E.io),
        (land2 + 0.82, q * 1.07, E.io),
        (land2 + 1.06, q * 0.97, E.io),
        (still, q, E.io),
      ]));
  // (In the air the wheels hang from it.)
  final air = key(t, [(hit, 0, E.step), (hit + 0.1, 1, E.out)]);
  p.heave = wheelDroop * air;
  p.front += hop(t, hit, 0.3, 0.05);
  // Wheels: still turning from the throw, running down; the front ones
  // flop over as it lands and swing.
  p.spinF = p.spinR = -key(t, [(hit, 0, E.step), (still + 1.6, 16, E.out)]);
  p.steer =
      key(t, [(land, 0, E.lin), (land + 0.25, 0.5, E.back)]) +
      spring(t, land2 + 0.12, -0.14, 1.6, 2.2);
  // Lamps: out with the hit, one last flicker, then dead.
  final on = t < hit || (t > 2.7 && t < 2.8) || (t > 2.9 && t < 2.95);
  p.lights = CarLights(beam: on ? Beam.low : Beam.off);
  p.flash = key(t, [
    (hit - 0.001, 0, E.step),
    (hit, 0.6, E.step),
    (hit + 0.1, 0, E.lin),
  ]);
}

const _green = 0xFF9CE060, _dark = 0xFF8A8890, _dust = 0xFFD8CCB8;

final _firstActs = <Act>[
  Act(
    'happy',
    'hotHatch',
    0xFFF2C81E,
    3.1,
    _happy,
    parts: const {'headlights': 'popUp'},
    span: 3.3,
    target: Vector3(0, 0.78, 0),
  ),
  Act(
    'attack',
    'keiTruck',
    0xFFD8432A,
    3.0,
    _attack,
    yaw: 0.5,
    span: 4.1,
    target: Vector3(0.35, 0.85, 0),
    fx: [
      for (final (i, at) in [0.4, 0.58, 0.74].indexed)
        Fx(
          vfx.smokePuff,
          at,
          on: 'exhaust',
          off: Vector3(-0.15, 0.05, 0),
          behind: true,
          scale: 0.7 + i * 0.12,
          tint: _dark,
          drift: Vector3(-0.5, 0.25, 0),
        ),
      for (var i = 0; i < 6; i++)
        Fx(
          vfx.smokePuff,
          0.54 + i * 0.065,
          on: 'rearWheel',
          off: Vector3(-0.3 - i * 0.03, 0.1, i.isEven ? 0.55 : -0.55),
          behind: i.isOdd,
          scale: 0.75 + i * 0.1,
          tint: _dust,
          drift: Vector3(-0.9, 0.2, 0),
        ),
      Fx(vfx.hitSpark, 1.06, off: Vector3(0.12, 0.05, 0), scale: 1.5),
      Fx(vfx.bluntHeavy, 1.06, off: Vector3(0.2, 0.05, 0), scale: 0.5),
    ],
  ),
  Act(
    'hurt',
    'hotHatch',
    0xFFF2C81E,
    2.5,
    _hurt,
    parts: const {'headlights': 'popUp'},
    span: 3.4,
    target: Vector3(-0.25, 0.7, 0),
    fx: [
      Fx(vfx.hitSpark, 0.15, off: Vector3(0.05, 0.05, 0.25), scale: 1.4),
      Fx(vfx.bluntHeavy, 0.15, off: Vector3(0.1, 0.05, 0.25), scale: 0.42),
    ],
  ),
  Act(
    'poisoned',
    'keiTruck',
    0xFFD8432A,
    4.0,
    _poisoned,
    span: 3.5,
    target: Vector3(0.05, 0.95, 0),
    fx: [
      Fx(
        vfx.poisonBubbles,
        0,
        on: 'roof',
        off: Vector3(-0.1, 0.25, 0),
        scale: 1.25,
        stay: true,
      ),
      for (final (at, s) in [(2.48, 1.0), (2.6, 0.8), (2.92, 0.75)])
        Fx(
          vfx.smokePuff,
          at,
          off: Vector3(0.12, -0.12, 0.1),
          scale: s,
          tint: _green,
          drift: Vector3(0.55, 0.05, 0.1),
        ),
    ],
  ),
  Act(
    'asleep',
    'hotHatch',
    0xFFF2C81E,
    4.0,
    _asleep,
    parts: const {'headlights': 'popUp'},
    span: 3.0,
    target: Vector3(0.1, 0.62, 0),
    fx: [
      Fx(
        vfx.smokePuff,
        1.95,
        on: 'exhaust',
        off: Vector3(-0.12, 0.1, 0),
        behind: true,
        scale: 0.6,
        drift: Vector3(-0.15, 0.12, 0),
        rate: 0.5,
      ),
    ],
  ),
  Act(
    'knocked_out',
    'keiTruck',
    0xFFD8432A,
    4.4,
    _knockedOut,
    dissolve: 7,
    span: 4.0,
    target: Vector3(-0.55, 1.0, 0),
    fx: [
      Fx(vfx.hitSpark, 0.2, off: Vector3(0.1, 0.1, 0), scale: 1.8),
      Fx(vfx.bluntHeavy, 0.2, off: Vector3(0.2, 0.1, 0), scale: 0.6),
      for (final (at, s) in [(0.82, 1.3), (0.86, 1.1), (1.1, 0.9)])
        Fx(
          vfx.smokePuff,
          at,
          on: 'ground',
          off: Vector3(s > 1.2 ? 0.9 : -0.9, 0.1, 0.5),
          scale: s,
          tint: _dust,
        ),
      Fx(
        vfx.stunStars,
        1.9,
        on: 'ground',
        off: Vector3(0.75, 1.95, 0),
        scale: 1.7,
        stay: true,
      ),
      for (var i = 0; i < 6; i++)
        Fx(
          vfx.smokePuff,
          1.5 + i * 0.45,
          on: 'ground',
          off: Vector3(i.isEven ? 0.5 : 0.1, 1.3, 0.2),
          scale: 0.75,
          drift: Vector3(0, 0.45, 0),
          rate: 0.6,
        ),
    ],
  ),
];
