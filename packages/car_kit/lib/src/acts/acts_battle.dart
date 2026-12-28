// The cars in a turn-based battle: everything the characters' battle
// moves do (EXPORTS.md, the `battle` clips) that is not a feeling or a
// status effect. Only the car's own parts act (springs, wheels, lamps,
// lids, doors, wipers, exhaust) with the effects a battle has; nothing
// is drawn on a car's face.
part of 'acts.dart';

const _grit = 0xFFD8CCB8, _rubber = 0xE8F4F4F8, _gold = 0xFFFFD040;

/// A flame out of its exhaust from [a] to [b].
Fx _flame(vfx.VfxEffect fx, double a, double b, {double scale = 1.2}) => Fx(
  fx,
  a,
  on: 'exhaust',
  aim: Vector3(-1, 0, 0),
  scale: scale,
  until: b,
  stay: true,
  behind: true,
);

/// Tyre smoke off both rear wheels, [n] puffs from [a], [each] apart.
List<Fx> _burn(
  double a,
  int n, {
  double each = 0.08,
  double scale = 0.9,
  int tint = _rubber,
}) => [
  for (var i = 0; i < n; i++)
    for (final z in const [-0.55, 0.55])
      _puff(
        a + i * each + (z > 0 ? each / 2 : 0),
        'rearWheel',
        scale: scale + 0.06 * (i % 4),
        tint: tint,
        off: Vector3(-0.25, 0.1, z),
        drift: Vector3(-0.7, 0.3, 0),
        behind: z < 0,
      ),
];

/// Dust thrown out on both sides as all four come down at [at].
List<Fx> _stomp(double at, {double scale = 1.2}) => [
  for (final (x, z) in const [
    (0.95, 0.75),
    (-0.95, 0.75),
    (0.95, -0.75),
    (-0.95, -0.75),
  ])
    _puff(
      at,
      'ground',
      scale: scale,
      tint: _grit,
      off: Vector3(x, 0.1, z),
      drift: Vector3(x * 0.7, 0.2, z * 0.7),
      behind: z < 0,
    ),
];

/// The circle it casts in, lying on the ground right round it, and the
/// sparks that rise off it: they stand where they are, so the car hides
/// the ones on its far side.
List<Fx> _circle(
  double at, {
  double until = double.infinity,
  double sparks = 1,
}) {
  const scale = 3.1, radius = 0.7 * scale, n = 12;
  return [
    Fx(
      vfx.castCircleFlat,
      at,
      on: 'ground',
      off: Vector3(0, 0.01, 0),
      scale: scale,
      stay: true,
      until: until,
    ),
    for (var i = 0; i < n; i++)
      Fx(
        vfx.castCircleRise,
        at + (i * 5 % n) / 12,
        on: 'ground',
        off: Vector3(
          radius * math.cos(i * 2 * math.pi / n),
          0.01,
          radius * math.sin(i * 2 * math.pi / n),
        ),
        scale: sparks,
        stay: true,
        until: until,
      ),
  ];
}

/// The white of a hit at [at].
double _flash(double t, double at, [double k = 0.5]) =>
    key(t, [(at - 0.001, 0, E.step), (at, k, E.step), (at + 0.1, 0, E.lin)]);

/// Rolling along its own length to where [x] says, wheels turning with it.
void _drive(Pose p, ActCar r, double x) {
  p.x += x;
  p.roll_(x, r.radius);
}

/// Nose down as it brakes at [at], and back.
void _brakes(Pose p, double t, double at, [double k = 1]) {
  final g = key(t, [
    (at - 0.25, 0, E.io),
    (at - 0.02, 1, E.out),
    (at + 0.1, 0, E.io),
  ]);
  p.front += -0.06 * k * g + spring(t, at + 0.08, 0.045 * k, 2.6, 5);
  p.rear += 0.05 * k * g + spring(t, at + 0.08, -0.035 * k, 2.6, 5);
}

final battleActs = <Act>[
  // ------------------------------------------------- in and out, waiting
  _act(
    'battle_enter',
    0,
    (p, t, r) {
      _idle(p, t);
      // (In fast from behind its mark, a hard stop with its tail swung out,
      // then its eyes come up at the enemy.)
      const stop = 1.15;
      _drive(p, r, key(t, [(0, -4.6, E.lin), (stop, 0, E.out)]));
      if (t > 0.6 && t < stop) p.spinF = p.spinR = 9;
      p.yaw = key(t, [
        (0.55, 0, E.io),
        (stop - 0.08, 0.42, E.out),
        (stop + 0.4, 0, E.io),
      ]);
      p.steer = key(t, [
        (0.5, 0, E.io),
        (0.9, -0.5, E.out),
        (stop + 0.4, 0, E.io),
      ]);
      p.roll += key(t, [
        (0.6, 0, E.io),
        (stop, 0.09, E.out),
        (stop + 0.12, 0, E.io),
      ]);
      p.roll += spring(t, stop + 0.1, -0.05, 2.4, 4);
      _brakes(p, t, stop, 1.2);
      for (final b in const [2.2, 2.45]) {
        p.front += hop(t, b, 0.2, 0.05);
      }
      _eyes(
        p,
        key(t, [(1.5, 0, E.lin), (1.68, 1, E.back), (3.9, 1, E.lin)]),
        high: t > 2.2 && t < 2.32 || t > 2.45 && t < 2.57,
        brake: t > 0.6 && t < stop + 0.2,
      );
    },
    fx: [
      ..._burn(0.6, 8, scale: 1.1),
      _puff(2.2, 'exhaust', scale: 0.7, tint: _dark),
      _puff(2.45, 'exhaust', scale: 0.8, tint: _dark),
    ],
    span: 3.9,
    dissolve: 6,
  ),
  _act(
    'battle_idle',
    0,
    (p, t, r) {
      // (On its toes: weight from wheel to wheel, never taking its eyes off
      // you, a blip of the throttle now and then.)
      _idle(p, t);
      p.front += 0.022 * _s(t, 4) + 0.012;
      p.rear += 0.022 * _s(t, 4, 0.5);
      p.roll += 0.028 * _s(t, 2);
      p.z += 0.02 * _s(t, 2, 0.1);
      p.steer = 0.12 * _s(t, 1, 0.2);
      for (final b in const [1.0, 1.2, 3.0]) {
        p.roll += spring(t, b, 0.03, 6, 8);
        p.front += hop(t, b, 0.22, 0.035);
      }
      _eyes(p, 0.72 * _blink(t, [2.2]));
    },
    fx: [
      for (final b in const [1.0, 1.2, 3.0])
        _puff(b, 'exhaust', scale: 0.55, tint: _dark),
    ],
  ),
  _act(
    'battle_step_up_and_back',
    5,
    (p, t, r) {
      _idle(p, t);
      // (Its turn: out of the line, set; then back into it in reverse.)
      const go = 0.3, there = 0.95, back = 2.45, home = 3.35;
      _drive(
        p,
        r,
        key(t, [
          (go, -0.8, E.lin),
          (there, 0.75, E.io),
          (back, 0.75, E.lin),
          (home, -0.8, E.io),
        ]),
      );
      p.rear += -0.05 * _on(t, go - 0.05, go + 0.35, 0.12);
      p.front += 0.05 * _on(t, go - 0.05, go + 0.35, 0.12);
      _brakes(p, t, there);
      p.front += -0.03 * _on(t, back, back + 0.4, 0.15);
      p.rear += spring(t, home, -0.04, 2.6, 5);
      p.front += spring(t, home, 0.035, 2.6, 5);
      // (Set: a nod and a rev.)
      p.front += hop(t, 1.45, 0.22, 0.07) + hop(t, 1.72, 0.22, 0.07);
      _eyes(
        p,
        _blink(t, [2.2]),
        high: t > there && t < 2.1,
        brake: t > there - 0.2 && t < there + 0.4,
        reverse: t > back - 0.1 && t < home,
      );
    },
    fx: [
      _puff(0.32, 'exhaust', scale: 0.7),
      _puff(1.45, 'exhaust', scale: 0.7, tint: _dark),
      _puff(1.72, 'exhaust', scale: 0.8, tint: _dark),
    ],
    span: 3.7,
  ),
  _act(
    'battle_flee',
    1,
    (p, t, r) {
      // (A look, a jump of fright, round on its back wheels and gone, both
      // rear lamps on and the tail door flapping.)
      const turn = 0.75, off = 1.35;
      if (t < turn) _idle(p, t);
      p.heave = hop(t, 0.3, 0.28, 0.16) + spring(t, 0.58, -0.05, 3.4, 8);
      final u = key(t, [(turn, 0, E.lin), (off, 1, E.io)]);
      p.yaw = math.pi * u;
      final gone = key(t, [(off - 0.1, 0, E.lin), (2.6, 6.5, E.inn)]);
      p.x = -0.5 * math.sin(math.pi * u) * 0.4 - gone;
      p.z = -0.35 * math.sin(math.pi * u);
      p.roll_(gone, r.radius);
      p.spinR -= key(t, [(turn, 0, E.lin), (off + 0.5, 24, E.out)]);
      p.roll += 0.1 * _on(t, turn, off + 0.1, 0.2);
      p.front += 0.1 * _on(t, off - 0.1, 2.4, 0.2);
      p.rear -= 0.05 * _on(t, off - 0.1, 2.4, 0.2);
      p.steer = 0.5 * _on(t, turn, off, 0.1);
      _tail(p, t > off ? 0.25 + 0.2 * _s(t, 18) : 0);
      _eyes(p, 1, high: t > 0.3 && t < turn);
    },
    fx: [
      ..._burn(0.8, 14, scale: 1.0),
      for (final a in const [1.4, 1.55, 1.7])
        _puff(a, 'ground', scale: 1.1, tint: _grit, off: Vector3(0.3, 0.1, 0)),
    ],
    span: 4.3,
    dissolve: 6,
  ),
  // ------------------------------------------------------------- attacks
  _act(
    'battle_attack_jab',
    2,
    (p, t, r) {
      _idle(p, t);
      // (Two quick ones with its nose, then a big one from low.)
      for (final (a, k) in const [(0.35, 0.6), (0.85, 0.7), (1.75, 1.25)]) {
        final x = key(t, [
          (a - 0.22, 0, E.io),
          (a - 0.03, -0.3 * k, E.io),
          (a + 0.1, 0.75 * k, E.inn),
          (a + 0.18, 0.55 * k, E.out),
          (a + 0.42, 0, E.io),
        ]);
        _drive(p, r, x);
        p.front += key(t, [
          (a - 0.22, 0, E.io),
          (a - 0.03, -0.07, E.io),
          (a + 0.1, 0.16 * k, E.out),
          (a + 0.34, 0, E.io),
        ]);
        p.rear += -0.05 * k * _on(t, a - 0.05, a + 0.2, 0.08);
        p.front += spring(t, a + 0.34, -0.05 * k, 3.4, 8);
        p.yaw += 0.12 * (a == 0.85 ? -1 : 1) * _on(t, a - 0.1, a + 0.35, 0.12);
      }
      p.flash = _flash(t, 1.85);
      _eyes(p, 0.6, high: t > 0.2 && t < 2.2);
    },
    fx: [
      Fx(vfx.punchImpact, 0.45, off: Vector3(0.15, 0.1, 0.1), scale: 1.2),
      Fx(vfx.punchImpact, 0.95, off: Vector3(0.15, 0.1, -0.1), scale: 1.2),
      Fx(vfx.hitSpark, 1.85, off: Vector3(0.15, 0.1, 0), scale: 1.7),
      Fx(vfx.bluntHeavy, 1.85, off: Vector3(0.2, 0.1, 0), scale: 0.55),
      ..._burn(1.6, 4),
    ],
    span: 3.8,
  ),
  _act(
    'battle_attack_tail',
    6,
    (p, t, r) {
      _idle(p, t);
      // (Wound up, then round on its front wheels: hit with its tail.)
      const go = 0.75, hit = 1.02, round = 1.35;
      p.yaw = key(t, [
        (0.2, 0, E.io),
        (go, -0.45, E.io),
        (hit, math.pi, E.inn),
        (round, 2 * math.pi, E.out),
      ]);
      p.x = 0.6 - 0.6 * math.cos(p.yaw);
      p.z = 0.6 * math.sin(p.yaw);
      p.roll +=
          0.11 * _on(t, go, round + 0.1, 0.12) - 0.04 * _on(t, 0.2, go, 0.2);
      p.rear += 0.1 * _on(t, go + 0.05, round, 0.1);
      p.roll += spring(t, round + 0.1, -0.06, 2.6, 4);
      p.steer = -0.5 * _on(t, 0.2, round, 0.2);
      p.spinR = -key(t, [(go - 0.2, 0, E.lin), (round, 26, E.out)]);
      p.marksFrom = go;
      p.marks = _on(t, go, 3.9, 0.7);
      p.flash = _flash(t, hit);
      _eyes(p, 0.7 * _blink(t, [2.6]), high: t > go && t < 2, brake: t > round);
    },
    fx: [
      ..._burn(0.55, 9, scale: 1.0),
      Fx(
        vfx.heavySlash,
        hitTail,
        on: 'ground',
        off: Vector3(-1.7, 0.6, 0),
        scale: 1.5,
      ),
      Fx(
        vfx.hitSpark,
        hitTail,
        on: 'ground',
        off: Vector3(-1.95, 0.6, 0),
        scale: 1.6,
      ),
    ],
    span: 4.2,
  ),
  _act(
    'battle_attack_doors',
    5,
    (p, t, r) {
      _idle(p, t);
      // (Up close, and slapped with a door: one side, the other, both.)
      double slap(double a) => key(t, [
        (a - 0.16, 0, E.io),
        (a, 1, E.inn),
        (a + 0.1, 0.85, E.lin),
        (a + 0.3, 0, E.inn),
      ]);
      final l = math.max(slap(0.6), slap(1.9)),
          q = math.max(slap(1.15), slap(1.9));
      _arms(p, l, q);
      p.yaw = key(t, [
        (0.2, 0, E.io),
        (0.42, -0.35, E.io),
        (0.6, 0.45, E.inn),
        (0.95, 0.4, E.io),
        (1.15, -0.45, E.inn),
        (1.5, 0, E.io),
      ]);
      p.roll += 0.06 * (slap(1.15) - slap(0.6));
      p.heave = hop(t, 1.68, 0.34, 0.24) + spring(t, 2.02, -0.07, 3.4, 8);
      _drive(p, r, 0.35 * _on(t, 0.3, 2.5, 0.35));
      _eyes(p, 0.8, high: t > 0.4 && t < 2.2);
      p.flash = _flash(t, 1.92);
    },
    fx: [
      Fx(vfx.punchImpact, 0.62, off: Vector3(0.1, 0.2, -0.75), scale: 1.3),
      Fx(vfx.punchImpact, 1.17, off: Vector3(0.1, 0.2, 0.75), scale: 1.3),
      Fx(vfx.hitSpark, 1.92, off: Vector3(0.25, 0.2, 0), scale: 1.8),
      ..._stomp(2.02),
    ],
    span: 3.7,
  ),
  _act(
    'battle_attack_stomp',
    8,
    (p, t, r) {
      _idle(p, t);
      // (Right down, up on its hydraulics off the ground, and onto you.)
      const up = 0.8, land = 1.5;
      p.heave = -0.09 * _on(t, 0.15, up, 0.4);
      p.y = hop(t, up, land - up, 1.15);
      p.heave = wheelDroop * _on(t, up, land, 0.06);
      p.front +=
          0.12 * _on(t, up, up + 0.35, 0.1) -
          0.05 * _on(t, up + 0.35, land, 0.1);
      _drive(
        p,
        r,
        key(t, [
          (up, 0, E.lin),
          (land, 0.85, E.lin),
          (2.5, 0.85, E.lin),
          (3.4, 0, E.io),
        ]),
      );
      p.heave = spring(t, land, -0.12, 3, 6);
      p.flash = _flash(t, land, 0.6);
      _eyes(p, 1, high: t > 0.6 && t < 1.9, reverse: t > 2.45 && t < 3.4);
    },
    fx: [
      ..._stomp(0.8, scale: 0.9),
      ..._stomp(1.5, scale: 1.7),
      Fx(
        vfx.stompStones,
        1.5,
        on: 'ground',
        off: Vector3(0.6, 0.15, 0),
        scale: 1.3,
      ),
    ],
    span: 4.2,
  ),
  _act(
    'battle_special',
    4,
    (p, t, r) {
      _idle(p, t);
      // (Turbo: shaking on the spot, then through the target in one line of
      // fire, and round to look back at it.)
      const go = 1.25, hit = 1.5, stop = 1.95;
      final rev = _on(t, 0.15, go, 0.3);
      p.roll += 0.03 * rev * _wave(t, 0.1);
      p.front += 0.08 * rev + 0.14 * _on(t, go - 0.05, hit, 0.06);
      p.rear -= 0.05 * rev;
      _drive(
        p,
        r,
        key(t, [
          (0.15, -1.1, E.lin),
          (go - 0.1, -1.4, E.io),
          (stop, 2.0, E.io),
          (2.6, 2.0, E.lin),
          (3.6, -1.1, E.io),
        ]),
      );
      p.spinR -= 60 * rev * t;
      _brakes(p, t, stop, 1.6);
      p.flash = _flash(t, hit, 0.7);
      p.tint = 0xFFFF9030;
      p.tintK = 0.25 * _on(t, 0.3, 1.9, 0.4);
      _eyes(
        p,
        1,
        high: t < 2.2,
        fogs: t < 2.2,
        brake: t > stop - 0.2 && t < 2.5,
        reverse: t > 2.6 && t < 3.6,
      );
    },
    fx: [
      ..._burn(0.25, 12, scale: 1.05),
      _flame(vfx.boostFlames[1], 0.45, 1.2, scale: 1.3),
      _flame(vfx.nitroFlames[2], 1.2, 1.95, scale: 1.5),
      Fx(vfx.criticalFlash, 1.5, off: Vector3(0.2, 0.1, 0), scale: 1.8),
      Fx(vfx.energySlash, 1.5, off: Vector3(0.2, 0.15, 0), scale: 1.7),
      Fx(vfx.hitSpark, 1.55, off: Vector3(0.3, 0.1, 0), scale: 2),
    ],
    span: 5.0,
  ),
  // --------------------------------------------------------------- magic
  _act(
    'battle_cast_charge',
    8,
    (p, t, r) {
      // (It loops while it gathers: humming, lid lifting, lamps breathing.)
      p.heave = 0.03 + 0.018 * _s(t, 2);
      p.roll += 0.008 * _wave(t, 0.1);
      _mouth(p, 0.22 + 0.1 * _s(t, 4));
      p.steer = 0.2 * _s(t, 1);
      p.tint = 0xFF9A70FF;
      p.tintK = 0.14 + 0.08 * _s(t, 2);
      _eyes(p, 0.35 + 0.12 * _s(t, 2));
    },
    fx: [..._circle(0)],
    span: 3.7,
  ),
  _act(
    'battle_cast',
    8,
    (p, t, r) {
      _idle(p, t);
      // (Back on its tail with the lid shut, then the lid thrown open and
      // the spell out of it.)
      const go = 1.2;
      _nose(p, _on(t, 0.2, go, 0.5));
      p.x =
          -0.9 +
          key(t, [
            (0.2, 0, E.io),
            (go - 0.1, -0.25, E.io),
            (go + 0.06, 0.25, E.inn),
            (2.4, 0.2, E.lin),
            (3, 0, E.io),
          ]);
      p.front += -0.08 * _on(t, go, 2.3, 0.08);
      p.roll += 0.012 * _on(t, go, 2.4, 0.1) * _wave(t, 0.1);
      _mouth(
        p,
        key(t, [
          (go - 0.05, 0, E.lin),
          (go + 0.08, 1, E.back),
          (2.4, 0.95, E.lin),
          (2.65, 0, E.inn),
        ]),
      );
      p.front += spring(t, 2.65, -0.04, 3.4, 8);
      p.tint = 0xFF9A70FF;
      p.tintK = 0.25 * _on(t, 0.3, 2.3, 0.5);
      _eyes(p, 1 - 0.7 * _on(t, 0.2, go, 0.3), high: t > go && t < 2.4);
      p.flash = _flash(t, go + 0.06, 0.4);
    },
    fx: [
      ..._circle(0.15, until: 1.25),
      // (Out of the lid, and what it does to whoever it was for.)
      Fx(
        vfx.fireStream,
        1.26,
        off: Vector3(-0.35, 0.35, 0),
        aim: Vector3(1, 0.08, 0),
        scale: 1.5,
        until: 2.35,
        stay: true,
      ),
      Fx(vfx.vapeFire, 1.5, off: Vector3(2.0, 0.1, 0), scale: 1.2),
    ],
    span: 5.0,
  ),
  _act(
    'battle_block_magic',
    8,
    (p, t, r) {
      _idle(p, t);
      // (Side on, doors shut tight, low, its lamps behind their lids.)
      final g = _on(t, 0.2, 3.4, 0.25);
      p.yaw = 0.5 * g;
      _low(p, g);
      for (final a in const [1.0, 1.7, 2.4]) {
        p.x += spring(t, a, -0.09, 2.6, 6);
        p.roll += spring(t, a, 0.05, 2.8, 6);
      }
      p.steer = -0.4 * g;
      _eyes(p, 1 - 0.8 * g, high: false);
      p.tint = 0xFF70D8FF;
      p.tintK = 0.14 * g;
    },
    fx: [
      for (final a in const [0.25, 1.0, 1.7, 2.4])
        Fx(
          vfx.vapeBarrier,
          a,
          on: 'mid',
          off: Vector3(0, 0.1, 0),
          scale: 2.5,
          stay: true,
        ),
      for (final a in const [1.0, 1.7, 2.4])
        Fx(vfx.blockSparkBig, a, off: Vector3(0.5, 0.35, 0.2), scale: 1.3),
    ],
    span: 3.9,
  ),
  _act(
    'battle_summon',
    4,
    (p, t, r) {
      // (Everything it has thrown open, high beams up, turning in its ring.)
      final g = _on(t, 0.25, 3.5, 0.6);
      p.heave = 0.075 * g + 0.012 * g * _s(t, 6);
      p.roll += 0.02 * g * _s(t, 3);
      _nose(p, 0.55 * g);
      _arms(
        p,
        key(t, [
          (0.9, 0, E.lin),
          (1.15, 1, E.back),
          (3.2, 1, E.lin),
          (3.6, 0, E.io),
        ]),
      );
      _mouth(
        p,
        key(t, [
          (1.1, 0, E.lin),
          (1.35, 1, E.back),
          (3.1, 1, E.lin),
          (3.5, 0, E.io),
        ]),
      );
      p.tint = 0xFF8060FF;
      p.tintK = 0.18 * g;
      _eyes(p, 1, high: t > 0.9 && t < 3.4, fogs: t > 0.9 && t < 3.4);
      p.flash = 0.5 * _flash(t, 1.35, 1);
    },
    fx: [
      Fx(
        vfx.summonGather,
        0.1,
        on: 'ground',
        off: Vector3(0, 0.1, 0),
        scale: 2,
      ),
      Fx(
        vfx.summonRise,
        1.2,
        on: 'ground',
        off: Vector3(0, 0.05, 0),
        scale: 1.5,
        behind: true,
      ),
      Fx(
        vfx.summonPortal,
        1.3,
        on: 'ground',
        off: Vector3(0, 0.05, -1.5),
        scale: 0.75,
        until: 3.7,
        behind: true,
      ),
    ],
    span: 4.4,
  ),
  // --------------------------------------------------------------- items
  _act(
    'battle_use_item',
    5,
    (p, t, r) {
      _idle(p, t);
      // (Fuel: its lid up for it, a gulp that goes down its length, a shake,
      // and it is brighter.)
      _nose(p, 0.8 * _on(t, 0.25, 1.7, 0.35));
      _mouth(p, _on(t, 0.35, 1.65, 0.2));
      for (final a in const [0.85, 1.15, 1.45]) {
        p.front += hop(t, a, 0.2, -0.03);
        p.rear += hop(t, a + 0.12, 0.2, 0.05);
      }
      p.roll += 0.06 * _on(t, 1.9, 2.5, 0.12) * _wave(t, 0.2);
      p.heave = hop(t, 2.7, 0.3, 0.16) + spring(t, 3.0, -0.05, 3.4, 8);
      _eyes(p, 1 - 0.8 * _on(t, 0.7, 1.8, 0.15), high: t > 2.6 && t < 3.3);
      p.tint = 0xFF60F0A0;
      p.tintK = 0.2 * _on(t, 1.6, 3, 0.4);
    },
    fx: [
      Fx(vfx.itemPickup, 0.3, off: Vector3(0, 0.75, 0), scale: 1),
      Fx(vfx.potionDrinkGlow, 1.6, on: 'mid', scale: 2),
      _puff(2.7, 'exhaust', scale: 0.8),
    ],
    span: 3.5,
  ),
  _act(
    'battle_throw_item',
    0,
    (p, t, r) {
      _idle(p, t);
      // (Round with its back to you, and its hatch flings it over.)
      const fling = 1.3;
      p.yaw = key(t, [
        (0.2, 0, E.io),
        (0.8, math.pi, E.io),
        (2.6, math.pi, E.lin),
        (3.3, 2 * math.pi, E.io),
      ]);
      p.rear += -0.08 * _on(t, 0.85, fling, 0.25) + hop(t, fling, 0.3, 0.26);
      p.rear += spring(t, fling + 0.3, -0.06, 3.4, 8);
      p.front -= hop(t, fling, 0.25, 0.05);
      _tail(
        p,
        key(t, [
          (fling - 0.02, 0, E.lin),
          (fling + 0.1, 1, E.back),
          (1.9, 1, E.lin),
          (2.2, 0, E.inn),
        ]),
      );
      p.steer = 0.45 * (_on(t, 0.2, 0.8, 0.15) + _on(t, 2.6, 3.3, 0.15));
      p.flash = _flash(t, 2.0, 0.3);
      _eyes(p, 1, brake: t > 0.8 && t < 2.4);
    },
    fx: [
      // (What is thrown, over in an arc: a game throws its own item.)
      for (var i = 0; i < 7; i++)
        Fx(
          vfx.hitSpark,
          1.4 + i * 0.085,
          on: 'ground',
          off: Vector3(
            -1.0 - 0.3 * i,
            1.2 + 0.9 * 4 * (i / 7) * (1 - i / 7) - 0.6 * i / 7,
            0,
          ),
          scale: 0.7,
        ),
      Fx(
        vfx.bombThrowExplosion,
        2.0,
        on: 'ground',
        off: Vector3(-3.0, 0.5, 0),
        scale: 1.5,
      ),
    ],
    span: 5.4,
    yaw: 0.7,
  ),
  // --------------------------------------------------- being hit, dodging
  _act(
    'battle_hit_heavy',
    3,
    (p, t, r) {
      // (Up on two wheels, nearly over, and back down on all four.)
      const hit = 0.3, down = 1.5;
      if (t < hit || t > 2.6) _idle(p, t);
      p.tip = key(t, [
        (hit, 0, E.step),
        (hit + 0.45, -0.62, E.out),
        (1.05, -0.66, E.io),
        (down, 0, E.inn),
      ]);
      p.z = key(t, [
        (hit, 0, E.step),
        (hit + 0.5, -0.45, E.out),
        (2.6, -0.45, E.lin),
        (3.5, 0, E.io),
      ]);
      p.roll += spring(t, down, 0.09, 2.6, 4);
      p.heave = spring(t, down, -0.08, 3, 6);
      p.steer = 0.5 * _on(t, hit, 2.2, 0.15);
      _low(p, 0.6 * _on(t, 1.7, 3, 0.3));
      _shiver(p, t, _on(t, 1.8, 2.8, 0.2));
      p.flash = _flash(t, hit, 0.65);
      _eyes(p, t > hit && t < 2.2 ? 0 : 1, brake: t > hit && t < 2);
    },
    fx: [
      Fx(vfx.hitSpark, 0.3, on: 'mid', off: Vector3(0.1, 0.1, 0.85), scale: 2),
      Fx(
        vfx.bluntHeavy,
        0.3,
        on: 'mid',
        off: Vector3(0.1, 0.1, 0.9),
        scale: 0.65,
      ),
      ..._stomp(1.5),
    ],
    span: 3.9,
  ),
  _act(
    'battle_knocked_back',
    6,
    (p, t, r) {
      // (Shoved down the road on locked wheels, dug in, and back to its mark.)
      const hit = 0.25, dug = 1.15, back = 2.2, home = 3.3;
      if (t < hit || t > dug) _idle(p, t);
      final x = key(t, [
        (hit, 0.6, E.step),
        (dug, -1.7, E.out),
        (back, -1.7, E.lin),
        (home, 0.6, E.io),
      ]);
      p.x = x;
      p.spinF = p.spinR = t < back ? 0 : -(x + 1.7) / r.radius;
      p.front += hop(t, hit, 0.3, 0.16) - 0.07 * _on(t, 0.6, dug + 0.1, 0.2);
      p.rear -= hop(t, hit, 0.25, 0.06);
      p.roll += 0.03 * _on(t, hit, dug, 0.1) * _wave(t, 0.15);
      p.yaw = 0.16 * _on(t, hit, dug + 0.4, 0.3);
      p.front += spring(t, dug, 0.06, 2.6, 4);
      p.rear += spring(t, dug, -0.05, 2.6, 4);
      p.marks = 0;
      p.flash = _flash(t, hit, 0.6);
      _eyes(
        p,
        key(t, [
          (hit, 1, E.step),
          (hit + 0.06, 0, E.lin),
          (dug + 0.2, 0, E.lin),
          (dug + 0.4, 0.6, E.back),
          (home, 1, E.io),
        ]),
        brake: t > hit && t < dug + 0.4,
      );
    },
    fx: [
      Fx(vfx.hitSpark, 0.25, off: Vector3(0.1, 0.1, 0), scale: 1.9),
      Fx(vfx.bluntHeavy, 0.25, off: Vector3(0.2, 0.1, 0), scale: 0.6),
      for (var i = 0; i < 8; i++)
        for (final z in const [-0.6, 0.6])
          _puff(
            0.35 + i * 0.09,
            'ground',
            scale: 0.9,
            tint: _rubber,
            off: Vector3(0.75, 0.1, z),
            drift: Vector3(0.3, 0.3, 0),
            behind: z < 0,
          ),
    ],
    span: 4.6,
  ),
  _act(
    'battle_dodge',
    2,
    (p, t, r) {
      _idle(p, t);
      // (A hop out to one side, and a cheeky look; then straight back.)
      const go = 0.55, there = 0.9, back = 2.3, home = 2.65;
      p.z = key(t, [
        (go, 0, E.lin),
        (there, 1.15, E.out),
        (back, 1.15, E.lin),
        (home, 0, E.out),
      ]);
      p.y = hop(t, go, there - go, 0.3) + hop(t, back, home - back, 0.3);
      p.roll +=
          -0.1 * _on(t, go - 0.15, there, 0.12) +
          0.1 * _on(t, back - 0.15, home, 0.12);
      p.heave =
          -0.06 *
          (_on(t, go - 0.25, go, 0.12) + _on(t, back - 0.25, back, 0.12));
      p.heave =
          spring(t, there, -0.07, 3.4, 7) + spring(t, home, -0.07, 3.4, 7);
      p.roll += spring(t, there, 0.05, 2.8, 5) - spring(t, home, 0.05, 2.8, 5);
      p.steer = 0.4 * _on(t, there + 0.1, back, 0.2);
      final wink = t > 1.4 && t < 1.7;
      _eyes(p, 1, r: wink ? 0 : 1, high: t < there);
    },
    fx: [
      Fx(vfx.missWhiff, 0.6, off: Vector3(0.1, 0.2, -0.2), scale: 1.8),
      ..._stomp(0.9, scale: 0.8),
      ..._stomp(2.65, scale: 0.8),
    ],
    span: 3.8,
  ),
  // ------------------------------------------------- the big ones, the end
  _act(
    'battle_limit_break',
    0,
    (p, t, r) {
      // (Shaking itself loose, everything open and fire at both ends; then
      // up in a spin and down like a bomb.)
      const up = 1.75, land = 2.55;
      final g = _on(t, 0.1, up, 0.6);
      p.heave = 0.05 * g + 0.015 * g * _wave(t, 0.1);
      p.roll += 0.04 * g * _wave(t, 0.1, 0.3);
      p.spinR = -50.0 * g * t;
      p.y = hop(t, up, land - up, 1.7);
      p.yaw = key(t, [(up, 0, E.lin), (land, 4 * math.pi, E.io)]);
      p.heave = wheelDroop * _on(t, up, land, 0.06);
      p.heave =
          -0.08 * _on(t, up - 0.25, up, 0.12) + spring(t, land, -0.13, 3, 5);
      final open = key(t, [
        (0.8, 0, E.lin),
        (1.0, 1, E.back),
        (land, 1, E.lin),
        (land + 0.25, 0, E.inn),
      ]);
      _arms(p, open);
      _tail(p, 0.8 * open);
      p.tint = _gold;
      p.tintK =
          0.32 * _on(t, 0.3, land + 0.2, 0.7) * (0.75 + 0.25 * _wave(t, 0.2));
      p.flash = _flash(t, land, 0.85);
      _eyes(p, 1, high: true, fogs: true);
    },
    fx: [
      ..._burn(0.2, 14, scale: 1.1),
      _flame(vfx.boostFlames[2], 0.5, 1.0, scale: 1.4),
      _flame(vfx.nitroFlames[2], 1.0, 1.75, scale: 1.6),
      Fx(
        vfx.energyPillar,
        0.9,
        on: 'ground',
        off: Vector3(0, 0.1, 0),
        scale: 2.2,
        behind: true,
      ),
      ..._stomp(2.55, scale: 2),
      Fx(
        vfx.spikeBurst,
        2.55,
        on: 'ground',
        off: Vector3(0, 0.4, 0),
        scale: 2.6,
      ),
      Fx(
        vfx.critStarBurst,
        2.6,
        on: 'ground',
        off: Vector3(0.6, 0.7, 0.3),
        scale: 2,
      ),
    ],
    span: 5.1,
  ),
  _act(
    'battle_revive',
    3,
    (p, t, r) {
      // (On its side, dead. The light finds it; a cough; it rocks itself
      // over, lands on its wheels, and its lamps come up.)
      const cough = 1.2, over = 1.75, down = 2.3;
      const q = math.pi / 2;
      p.tip = -key(t, [
        (cough, q, E.lin),
        (cough + 0.12, q * 0.9, E.out),
        (cough + 0.3, q, E.io),
        (over - 0.05, q * 1.06, E.io),
        (down, 0, E.inn),
      ]);
      p.y = hop(t, over, down - over, 0.25);
      p.heave =
          wheelDroop *
          (1 - key(t, [(down - 0.05, 0, E.lin), (down, 1, E.lin)]));
      p.steer = 0.5 * (1 - key(t, [(cough, 0, E.lin), (down, 1, E.io)]));
      p.roll += spring(t, down, -0.09, 2.6, 4);
      p.heave = spring(t, down, -0.09, 3, 5);
      p.roll += 0.05 * _on(t, 3.0, 3.5, 0.1) * _wave(t, 0.2);
      p.tint = 0xFFFFF0B0;
      p.grey = 0.6 * (1 - key(t, [(0.6, 0, E.io), (down, 1, E.io)]));
      p.tintK = 0.3 * _on(t, 0.4, 2.6, 0.5);
      final on = t > 2.45 && (t < 2.55 || t > 2.65);
      _eyes(p, on ? 1 : 0, high: t > 3.0 && t < 3.5);
    },
    fx: [
      Fx(
        vfx.reviveBeam,
        0.35,
        on: 'ground',
        off: Vector3(0, 0.05, 0),
        scale: 2.6,
        behind: true,
      ),
      Fx(
        vfx.phoenixDownRise,
        1.3,
        on: 'ground',
        off: Vector3(0, 0.1, 0),
        scale: 2,
      ),
      ..._stomp(2.3, scale: 1),
    ],
    span: 4.2,
    dissolve: 5,
  ),
  _act(
    'battle_level_up',
    0,
    (p, t, r) {
      _idle(p, t);
      // (The light comes up round it: it rises with it, wheel by wheel,
      // then one great jump with everything open.)
      const up = 1.65, land = 2.35;
      final g = _on(t, 0.3, up, 0.5);
      p.heave = 0.07 * g;
      p.front += 0.05 * g * _s(t, 5);
      p.rear -= 0.05 * g * _s(t, 5);
      p.heave = -0.13 * _on(t, up - 0.3, up, 0.15);
      p.y = hop(t, up, land - up, 0.95);
      p.yaw = key(t, [(up, 0, E.lin), (land, 2 * math.pi, E.io)]);
      p.heave =
          wheelDroop * _on(t, up, land, 0.06) + spring(t, land, -0.11, 3, 6);
      final open = _on(t, up + 0.08, 3.1, 0.15);
      _arms(p, open);
      _mouth(p, 0.7 * open);
      _tail(p, 0.8 * open);
      p.roll += 0.07 * _on(t, 2.6, 3.5, 0.15) * _s(t, 10);
      p.tint = _gold;
      p.tintK = 0.24 * _on(t, 0.4, 2.8, 0.6);
      p.flash = _flash(t, up + 0.05, 0.6);
      final blink = t > 2.4 && t < 3.5 && (t * 8).floor().isEven;
      _eyes(
        p,
        1,
        high: t > up,
        fogs: t > up,
        ind: blink ? Indicate.hazard : Indicate.off,
      );
    },
    fx: [
      // (Light all round it, off a ring on the ground.)
      ..._circle(0.3, until: 2.6, sparks: 2),
      Fx(
        vfx.critStarBurst,
        1.7,
        on: 'ground',
        off: Vector3(0, 1.6, 0),
        scale: 2.2,
      ),
      ..._stomp(2.35),
      _puff(2.6, 'exhaust', scale: 0.8),
      _puff(2.9, 'exhaust', scale: 0.8),
    ],
    span: 4.3,
  ),
  // -------------------------------------------------------------- winning
  _act(
    'battle_victory_donuts',
    2,
    (p, t, r) {
      p.yaw = key(t, [(0, 0, E.lin), (4, 6 * math.pi, E.lin)]);
      final round = r.xF * 0.8;
      p.x = round - round * math.cos(p.yaw);
      p.z = round * math.sin(p.yaw);
      p.roll += 0.08 + 0.01 * _s(t, 8);
      p.front += 0.05 + 0.02 * _s(t, 6);
      p.rear -= 0.02;
      p.steer = 0.5;
      p.spinF = -2 * math.pi * 3 * t / _t4;
      p.spinR = -2 * math.pi * 18 * t / _t4;
      final beat = _s(t, 8) > 0;
      _eyes(p, 1, high: beat, ind: beat ? Indicate.hazard : Indicate.off);
      p.marks = _on(t, 0, 4, 0.5);
    },
    fx: [..._burn(0, 26, each: 0.15, scale: 1.0)],
    span: 4.5,
  ),
  _act(
    'battle_victory_three_wheel',
    7,
    (p, t, r) {
      _idle(p, t);
      // (Hydraulics: corner to corner, a wheel in the air, on the beat.)
      final a = _s(t, 1), b = _s(t, 1, 0.25);
      double sq(double v) => v.sign * math.pow(v.abs(), 0.4);
      p.front += 0.13 * sq(a);
      p.rear -= 0.09 * sq(a);
      p.roll += 0.12 * sq(b);
      p.heave = 0.05 + 0.03 * _s(t, 8);
      p.steer = 0.5 * sq(b);
      _eyes(p, 1, r: b > 0 ? 1 : 0.35, high: _s(t, 4) > 0);
      p.lidL = b > 0 ? 0.35 : 1;
      _tail(p, 0.15 * (1 + _s(t, 8)));
    },
    fx: [
      for (final a in const [0.0, 1.0, 2.0, 3.0])
        _puff(a, 'exhaust', scale: 0.7),
    ],
  ),
  _act(
    'battle_victory_doors',
    5,
    (p, t, r) {
      _idle(p, t);
      // (A dance: doors, lid and tail in turn, wipers keeping time.)
      final beat = (t * 2).floor() % 8;
      final u = (t * 2) % 1;
      final k = key(u, [
        (0, 0, E.lin),
        (0.25, 1, E.back),
        (0.65, 1, E.lin),
        (0.95, 0, E.io),
      ]);
      _arms(
        p,
        const [0, 2, 4, 6, 7].contains(beat) ? k : 0,
        const [1, 3, 5, 6, 7].contains(beat) ? k : 0,
      );
      if (beat >= 4) _mouth(p, 0.6 * k);
      if (beat.isOdd) _tail(p, 0.7 * k);
      p.heave = 0.09 * (u < 0.5 ? hop(u, 0, 0.5, 1) : 0) - 0.02;
      p.roll += 0.06 * (beat.isEven ? 1 : -1) * math.sin(math.pi * u);
      p.yaw = 0.12 * _s(t, 1);
      for (final id in wiperIds) {
        p.open[id] = 0.5 - 0.5 * _s(t, 4, 0.25);
      }
      _eyes(
        p,
        1,
        high: beat.isEven,
        ind: beat.isEven ? Indicate.left : Indicate.right,
      );
    },
    fx: [
      for (final a in const [0.5, 1.5, 2.5, 3.5])
        _puff(a, 'exhaust', scale: 0.6),
    ],
    span: 3.7,
  ),
];

/// When [battle_attack_tail]'s tail lands.
const hitTail = 1.02;
