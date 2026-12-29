// Rounds that are not lead, for a science fiction gun: electric, fire and
// poison. Each has a flash, a shot in flight, the same shot as a loop for
// a game that moves it itself, and a hit. They work as the shooting set
// does: the shot reaches [shotReach] metres in its `travelSeconds`, and
// the hit starts then.
part of 'shooting.dart';

const _volt = 0xFF40D8FF, _blaze = 0xFFFF8020, _venom = 0xFF80E030;

/// [list] with its colours belonging to [home], so that a recoloured round
/// is that colour all through.
List<Emitter> _homed(int home, List<Emitter> list) => [
  for (final e in list)
    e.ownColour
        ? e
        : Emitter.fromJson({...e.toJson(), 'homeTint': argbHex(home)}),
];

/// Seconds a special round takes to its target.
const _roundSecs = 0.18;

/// How much bigger than its sizes below a round is drawn.
const _roundSize = 1.5;
const _roundSpeed = (shotReach - 0.2) / _roundSecs;

VfxEffect _roundFlash(
  String name,
  int seed,
  int home,
  List<Emitter> parts, {
  double k = 1,
  int ending = 1,
}) => VfxEffect(
  name: name,
  frames: 7,
  endingFrames: ending,
  fps: 24,
  blend: BlendMode.alpha,
  dither: true,
  pixelScale: 1,
  billboardMetres: 1.4,
  pivotX: 0.3,
  seed: seed,
  tint: home,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: _homed(home, [for (final e in parts) _sized(e, k)]),
);

/// The shot on its way: [body] moved along with it ([_ride]) and [tail]
/// left behind where it passed.
VfxEffect _roundShot(
  String name,
  int seed,
  int home, {
  required List<Emitter> tail,
  required List<Emitter> body,
  int frames = 9,
  int ending = 1,
}) => VfxEffect(
  name: name,
  frames: frames,
  endingFrames: ending,
  fps: 30,
  blend: BlendMode.alpha,
  dither: true,
  pixelScale: 1,
  billboardMetres: _shotBoard(shotReach),
  pivotX: 0.06,
  seed: seed,
  tint: home,
  aimDegrees: 0,
  anchor: 'hand',
  reachMetres: shotReach,
  travelSeconds: _roundSecs,
  emitters: _homed(home, [
    for (final e in tail) _sized(e, _roundSize),
    ...body,
  ]),
);

VfxEffect _roundFly(String name, int seed, int home, List<Emitter> parts) =>
    VfxEffect(
      name: name,
      frames: 6,
      fps: 24,
      loop: true,
      blend: BlendMode.alpha,
      dither: true,
      pixelScale: 1,
      billboardMetres: 1.6,
      pivotX: 0.78,
      seed: seed,
      tint: home,
      aimDegrees: 0,
      anchor: 'hand',
      emitters: _homed(home, [for (final e in parts) _sized(e, _roundSize)]),
    );

VfxEffect _roundHit(
  String name,
  int seed,
  int home,
  int frames,
  List<Emitter> parts, {
  int ending = 1,
}) => VfxEffect(
  name: name,
  frames: frames,
  endingFrames: ending,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  pixelScale: 1,
  billboardMetres: 1.8,
  seed: seed,
  tint: home,
  anchor: 'chest',
  emitters: _homed(home, parts),
);

/// A round glow [r] metres big riding with the shot, [x] metres ahead of
/// (or behind) its middle.
Emitter _ride(double x, double r, int colour, {double len = 0}) => _slug(
  from: 0.15 + x * _roundSize,
  speed: _roundSpeed,
  secs: _roundSecs,
  len: (len == 0 ? r * 2 : len) * _roundSize,
  r: r * _roundSize,
  colour: colour,
);

// ---- Electric ----

const _voltDark = 0xFF1068C8;
const _arc = [
  Key(0, 0xFFFFFFFF),
  Key(0.4, 0xFF90ECFF),
  Key(0.8, 0xFF2090F0),
  Key(1, 0x001050C0),
];
const _voltMote = [
  Key(0, 0xFFFFFFFF),
  Key(0.4, 0xFF80E8FF),
  Key(1, 0x002070E0),
];

/// Two bars crossed over the muzzle, a ring snapping open, arcs jumping.
final gunElectricFlash = _roundFlash('gun_electric_flash', 921, _volt, [
  for (final d in [38.0, -38.0, 142.0, -142.0])
    Emitter(
      burst: 1,
      lifeMin: 0.13,
      lifeMax: 0.13,
      speedMin: 1.2,
      speedMax: 1.2,
      direction: d,
      offsetX: 0.09 * math.cos(d * math.pi / 180),
      offsetY: 0.09 * math.sin(d * math.pi / 180),
      sprite: SpriteShape.flame,
      size: const [Key(0, 0.15), Key(1, 0.2)],
      colour: const [
        Key(0, 0xFFB8F4FF),
        Key(0.5, 0xFF40C0FF),
        Key(1, 0x001050C0),
      ],
    ),
  const Emitter(
    burst: 1,
    lifeMin: 0.2,
    lifeMax: 0.2,
    offsetX: 0.03,
    sprite: SpriteShape.ring,
    size: [Key(0, 0.08), Key(1, 0.36)],
    colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFF50C8FF), Key(1, 0x001058D0)],
  ),
  const Emitter(
    burst: 7,
    lifeMin: 0.12,
    lifeMax: 0.3,
    speedMin: 0.8,
    speedMax: 2.6,
    offsetX: 0.14,
    direction: 0,
    spread: 130,
    drag: 4,
    sprite: SpriteShape.zap,
    size: [Key(0, 0.12), Key(1, 0.16)],
    colour: _arc,
  ),
  const Emitter(
    burst: 1,
    lifeMin: 0.1,
    lifeMax: 0.1,
    offsetX: 0.05,
    size: [Key(0, 0.09), Key(1, 0.05)],
    colour: [Key(0, 0xFFFFFFFF), Key(1, 0xFFA0F0FF)],
  ),
]);

const _voltTail = [
  Emitter(
    rate: 60,
    emitFor: _roundSecs,
    drift: _roundSpeed,
    lifeMin: 0.08,
    lifeMax: 0.14,
    speedMin: 0.3,
    speedMax: 1.6,
    direction: 180,
    spread: 60,
    sprite: SpriteShape.zap,
    size: [Key(0, 0.18), Key(1, 0.1)],
    colour: _arc,
  ),
];

/// A bright ball between two bars, arcs jumping off behind it.
final gunElectricShot = _roundShot(
  'gun_electric_shot',
  922,
  _volt,
  frames: 8,
  ending: 2,
  tail: _voltTail,
  body: [
    _ride(-0.08, 0.02, _voltDark, len: 0.5),
    for (final y in [0.135, -0.135])
      _slug(
        from: 0.05,
        speed: _roundSpeed,
        secs: _roundSecs,
        len: 0.62,
        r: 0.026,
        colour: 0xFF60D8FF,
        y: y,
      ),
    _ride(0, 0.1, _voltDark),
    _ride(0, 0.08, 0xFF50D0FF),
    _ride(0, 0.05, 0xFFFFFFFF),
  ],
);

/// The same as a loop, to move yourself.
final gunElectricFly = _roundFly('gun_electric_fly', 923, _volt, [
  const Emitter(
    rate: 28,
    lifeMin: 0.1,
    lifeMax: 0.2,
    speedMin: 1.5,
    speedMax: 4,
    direction: 180,
    spread: 40,
    sprite: SpriteShape.zap,
    size: [Key(0, 0.18), Key(1, 0.1)],
    colour: _arc,
  ),
  for (final y in [0.09, -0.09]) _stillAt(-0.1, y, 0.42, 0.018, 0xFF60D8FF),
  _still(0, 0.2, 0.1, _voltDark),
  _still(0, 0.16, 0.08, 0xFF50D0FF),
  _still(0, 0.1, 0.05, 0xFFFFFFFF),
]);

/// A burst, then arcs that go on crawling over what was hit.
final gunElectricHit = _roundHit('gun_electric_hit', 924, _volt, 10, const [
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.32,
    rate: 26,
    emitFor: 0.42,
    lifeMin: 0.07,
    lifeMax: 0.14,
    direction: 90,
    speedMin: 0.05,
    speedMax: 0.1,
    spread: 360,
    sprite: SpriteShape.zap,
    size: [Key(0, 0.2), Key(1, 0.24)],
    colour: _arc,
  ),
  Emitter(
    burst: 1,
    lifeMin: 0.2,
    lifeMax: 0.2,
    sprite: SpriteShape.ring,
    size: [Key(0, 0.12), Key(1, 0.62)],
    colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFF40B8FF), Key(1, 0x001050C0)],
  ),
  Emitter(
    burst: 8,
    lifeMin: 0.16,
    lifeMax: 0.3,
    speedMin: 1.6,
    speedMax: 3.4,
    direction: 90,
    spread: 360,
    drag: 5,
    sprite: SpriteShape.zap,
    size: [Key(0, 0.22), Key(1, 0.12)],
    colour: _arc,
  ),
  Emitter(
    burst: 12,
    lifeMin: 0.3,
    lifeMax: 0.6,
    speedMin: 1,
    speedMax: 3,
    direction: 90,
    spread: 360,
    drag: 3,
    gravity: -3,
    size: [Key(0, 0.035), Key(1, 0.02)],
    colour: _voltMote,
    twinkle: 0.6,
    twinkleHz: 12,
  ),
  Emitter(
    burst: 1,
    lifeMin: 0.1,
    lifeMax: 0.1,
    sprite: SpriteShape.star,
    size: [Key(0, 0.5), Key(1, 0.7)],
    colour: [Key(0, 0xFFFFFFFF), Key(1, 0x0080E0FF)],
  ),
]);

// ---- Fire ----

const _flameLife = [
  Key(0, 0xFFFFF4B0),
  Key(0.25, 0xFFFFC040),
  Key(0.6, 0xFFFF6A18),
  Key(1, 0x00B02008),
];
const _burnt = [
  Key(0, 0xFFFF8020),
  Key(0.25, 0xC0803828),
  Key(0.6, 0xA0504448),
  Key(1, 0x00383438),
];
const _ember = [Key(0, 0xFFFFF0A0), Key(0.5, 0xFFFF8020), Key(1, 0x00C03008)];

/// Flames thrown out of the muzzle that curl up as they burn out.
final gunFireFlash = _roundFlash(
  'gun_fire_flash',
  931,
  _blaze,
  [
    const Emitter(
      burst: 5,
      burstAt: 0.04,
      offsetX: 0.1,
      lifeMin: 0.2,
      lifeMax: 0.3,
      speedMin: 0.6,
      speedMax: 1.6,
      direction: 12,
      spread: 50,
      gravity: 1.5,
      drag: 4,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.05), Key(1, 0.12)],
      colour: _burnt,
    ),
    const Emitter(
      burst: 11,
      offsetX: 0.05,
      lifeMin: 0.14,
      lifeMax: 0.3,
      speedMin: 0.8,
      speedMax: 3.6,
      direction: 2,
      spread: 44,
      gravity: 3,
      drag: 4,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.12), Key(0.3, 0.16), Key(1, 0.05)],
      sizeJitter: 0.4,
      colour: _flameLife,
    ),
    const Emitter(
      burst: 1,
      lifeMin: 0.1,
      lifeMax: 0.1,
      offsetX: 0.08,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.15), Key(1, 0.18)],
      colour: [Key(0, 0xFFFFFFE0), Key(1, 0xFFFFC040)],
    ),
    const Emitter(
      burst: 8,
      offsetX: 0.1,
      lifeMin: 0.2,
      lifeMax: 0.32,
      speedMin: 1.5,
      speedMax: 4,
      direction: 5,
      spread: 60,
      drag: 5,
      gravity: 2,
      size: [Key(0, 0.02), Key(1, 0.01)],
      colour: _ember,
    ),
  ],
  k: 1.35,
  ending: 2,
);

const _fireTail = [
  Emitter(
    rate: 70,
    emitFor: _roundSecs,
    drift: _roundSpeed,
    lifeMin: 0.1,
    lifeMax: 0.18,
    speedMin: 0.2,
    speedMax: 0.8,
    direction: 150,
    spread: 80,
    gravity: 2,
    sprite: SpriteShape.puff,
    size: [Key(0, 0.09), Key(1, 0.03)],
    colour: _flameLife,
  ),
  Emitter(
    rate: 50,
    emitFor: _roundSecs,
    drift: _roundSpeed,
    lifeMin: 0.12,
    lifeMax: 0.2,
    speedMin: 0.3,
    speedMax: 1.2,
    direction: 90,
    spread: 300,
    size: [Key(0, 0.02), Key(1, 0.012)],
    colour: _ember,
  ),
];

/// A burning ball on a long tail of flame, shedding embers.
final gunFireShot = _roundShot(
  'gun_fire_shot',
  932,
  _blaze,
  tail: _fireTail,
  body: [
    _ride(-0.03, 0.095, 0xFFF04810, len: 0.36),
    _ride(0, 0.09, 0xFFFF9020, len: 0.3),
    _ride(0.03, 0.055, 0xFFFFF4C0, len: 0.17),
  ],
);

/// The same as a loop, to move yourself.
final gunFireFly = _roundFly('gun_fire_fly', 933, _blaze, [
  const Emitter(
    rate: 56,
    lifeMin: 0.14,
    lifeMax: 0.26,
    speedMin: 2.6,
    speedMax: 4,
    direction: 180,
    spread: 12,
    sprite: SpriteShape.puff,
    size: [Key(0, 0.11), Key(1, 0.03)],
    colour: _flameLife,
  ),
  const Emitter(
    rate: 24,
    lifeMin: 0.14,
    lifeMax: 0.24,
    speedMin: 2.4,
    speedMax: 4,
    direction: 180,
    spread: 36,
    size: [Key(0, 0.02), Key(1, 0.012)],
    colour: _ember,
  ),
  _still(-0.02, 0.26, 0.09, 0xFFFF9020),
  _still(0.02, 0.15, 0.055, 0xFFFFF4C0),
]);

/// A burst of flame, tongues that go on licking up, then dark smoke.
final gunFireHit = _roundHit('gun_fire_hit', 934, _blaze, 16, const [
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.14,
    rate: 16,
    emitFor: 0.4,
    lifeMin: 0.3,
    lifeMax: 0.45,
    speedMin: 0.5,
    speedMax: 1.0,
    direction: 90,
    spread: 40,
    sprite: SpriteShape.billow,
    size: [Key(0, 0.08), Key(1, 0.18)],
    colour: _burnt,
  ),
  Emitter(
    shape: EmitterShape.box,
    width: 0.36,
    height: 0.16,
    offsetY: -0.04,
    rate: 34,
    emitFor: 0.45,
    lifeMin: 0.16,
    lifeMax: 0.28,
    speedMin: 0.7,
    speedMax: 1.5,
    direction: 90,
    spread: 24,
    sprite: SpriteShape.flame,
    size: [Key(0, 0.1), Key(0.3, 0.17), Key(1, 0.04)],
    sizeJitter: 0.4,
    colour: _flameLife,
  ),
  Emitter(
    burst: 12,
    lifeMin: 0.14,
    lifeMax: 0.26,
    speedMin: 1,
    speedMax: 3.4,
    direction: 90,
    spread: 360,
    drag: 5,
    sprite: SpriteShape.flame,
    size: [Key(0, 0.2), Key(1, 0.08)],
    sizeJitter: 0.4,
    colour: _flameLife,
  ),
  Emitter(
    burst: 1,
    lifeMin: 0.11,
    lifeMax: 0.11,
    sprite: SpriteShape.puff,
    size: [Key(0, 0.24), Key(1, 0.34)],
    colour: [Key(0, 0xFFFFFFE8), Key(1, 0xC0FFC040)],
  ),
  Emitter(
    burst: 12,
    lifeMin: 0.3,
    lifeMax: 0.6,
    speedMin: 1.2,
    speedMax: 3,
    direction: 90,
    spread: 260,
    drag: 3,
    gravity: -2,
    size: [Key(0, 0.026), Key(1, 0.014)],
    colour: _ember,
  ),
]);

// ---- Poison ----

const _slime = [
  Key(0, 0xFFF0FFB0),
  Key(0.25, 0xFFB0F040),
  Key(0.75, 0xFF48A818),
  Key(1, 0x00246010),
];
const _slimeDrop = [
  Key(0, 0xFFD8FF70),
  Key(0.6, 0xFF70D028),
  Key(1, 0xFF3C8818),
];
const _fume = [
  Key(0, 0xE0C8F060),
  Key(0.3, 0xB070B838),
  Key(0.7, 0x80486848),
  Key(1, 0x00303840),
];

/// Thin needles of slime out of the muzzle, drops and a green breath.
final gunPoisonFlash = _roundFlash(
  'gun_poison_flash',
  941,
  _venom,
  [
    const Emitter(
      burst: 6,
      offsetX: 0.06,
      lifeMin: 0.22,
      lifeMax: 0.31,
      speedMin: 0.4,
      speedMax: 1.6,
      direction: 4,
      spread: 60,
      drag: 4,
      gravity: 0.6,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.05), Key(1, 0.13)],
      colour: _fume,
    ),
    for (final (i, d) in [0.0, 20.0, -20.0, 48.0, -48.0, 84.0, -84.0].indexed)
      Emitter(
        burst: 1,
        lifeMin: 0.13,
        lifeMax: 0.13,
        speedMin: 1.6,
        speedMax: 1.6,
        direction: d,
        offsetX: 0.08 * math.cos(d * math.pi / 180),
        offsetY: 0.08 * math.sin(d * math.pi / 180),
        sprite: SpriteShape.shard,
        size: [Key(0, 0.17 - 0.012 * i), Key(1, 0.09)],
        colour: _slime,
      ),
    const Emitter(
      burst: 9,
      offsetX: 0.1,
      lifeMin: 0.18,
      lifeMax: 0.32,
      speedMin: 1.2,
      speedMax: 3.4,
      direction: 10,
      spread: 90,
      gravity: -8,
      sprite: SpriteShape.drop,
      size: [Key(0, 0.035), Key(1, 0.02)],
      colour: _slimeDrop,
    ),
    const Emitter(
      burst: 1,
      lifeMin: 0.1,
      lifeMax: 0.1,
      offsetX: 0.05,
      size: [Key(0, 0.08), Key(1, 0.05)],
      colour: [Key(0, 0xFFFCFFE0), Key(1, 0xFFC0F050)],
    ),
  ],
  k: 1.35,
  ending: 2,
);

const _poisonTail = [
  Emitter(
    rate: 40,
    emitFor: _roundSecs,
    drift: _roundSpeed,
    lifeMin: 0.12,
    lifeMax: 0.18,
    speedMin: 0.1,
    speedMax: 0.5,
    direction: 90,
    spread: 360,
    sprite: SpriteShape.puff,
    size: [Key(0, 0.06), Key(1, 0.1)],
    colour: _fume,
  ),
  Emitter(
    rate: 56,
    emitFor: _roundSecs,
    drift: _roundSpeed,
    lifeMin: 0.12,
    lifeMax: 0.2,
    speedMin: 0.2,
    speedMax: 1.0,
    direction: 200,
    spread: 120,
    gravity: -8,
    sprite: SpriteShape.drop,
    size: [Key(0, 0.045), Key(1, 0.025)],
    colour: _slimeDrop,
  ),
];

/// A glowing blob that drips and smokes as it flies.
final gunPoisonShot = _roundShot(
  'gun_poison_shot',
  942,
  _venom,
  ending: 3,
  tail: _poisonTail,
  body: [
    _ride(-0.14, 0.05, 0xFF3C8818, len: 0.24),
    _ride(0, 0.1, 0xFF2C7010, len: 0.28),
    _ride(0, 0.078, 0xFF90E030, len: 0.22),
    _ride(0.03, 0.035, 0xFFF8FFC8, len: 0.09),
  ],
);

/// The same as a loop, to move yourself.
final gunPoisonFly = _roundFly('gun_poison_fly', 943, _venom, [
  const Emitter(
    rate: 24,
    lifeMin: 0.16,
    lifeMax: 0.25,
    speedMin: 2.4,
    speedMax: 3.4,
    direction: 180,
    spread: 14,
    sprite: SpriteShape.puff,
    size: [Key(0, 0.06), Key(1, 0.1)],
    colour: _fume,
  ),
  const Emitter(
    rate: 32,
    lifeMin: 0.16,
    lifeMax: 0.25,
    speedMin: 2,
    speedMax: 3.4,
    direction: 180,
    spread: 26,
    gravity: -6,
    sprite: SpriteShape.drop,
    size: [Key(0, 0.045), Key(1, 0.025)],
    colour: _slimeDrop,
  ),
  _still(-0.12, 0.24, 0.05, 0xFF3C8818),
  _still(0, 0.28, 0.1, 0xFF2C7010),
  _still(0, 0.22, 0.078, 0xFF90E030),
  _still(0.03, 0.09, 0.035, 0xFFF8FFC8),
]);

/// A splat thrown out in drops, then a cloud that bubbles.
final gunPoisonHit = _roundHit('gun_poison_hit', 944, _venom, 15, const [
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.16,
    burst: 9,
    burstAt: 0.05,
    lifeMin: 0.5,
    lifeMax: 0.75,
    speedMin: 0.2,
    speedMax: 0.7,
    outward: true,
    drag: 2,
    gravity: 0.4,
    sprite: SpriteShape.billow,
    size: [Key(0, 0.1), Key(0.4, 0.22), Key(1, 0.28)],
    colour: _fume,
  ),
  Emitter(
    burst: 9,
    lifeMin: 0.12,
    lifeMax: 0.22,
    speedMin: 1.4,
    speedMax: 3,
    direction: 90,
    spread: 360,
    drag: 5,
    sprite: SpriteShape.shard,
    size: [Key(0, 0.22), Key(1, 0.1)],
    colour: _slime,
  ),
  Emitter(
    burst: 16,
    lifeMin: 0.35,
    lifeMax: 0.6,
    speedMin: 1.4,
    speedMax: 3.4,
    direction: 90,
    spread: 240,
    gravity: -9,
    sprite: SpriteShape.drop,
    size: [Key(0, 0.06), Key(1, 0.03)],
    sizeJitter: 0.4,
    colour: _slimeDrop,
  ),
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.26,
    rate: 16,
    emitFor: 0.5,
    lifeMin: 0.16,
    lifeMax: 0.26,
    speedMin: 0.2,
    speedMax: 0.5,
    direction: 90,
    sprite: SpriteShape.ring,
    size: [Key(0, 0.02), Key(1, 0.07)],
    colour: [Key(0, 0xFFE8FF90), Key(0.9, 0xFF90E030), Key(1, 0x0060A020)],
  ),
  Emitter(
    burst: 1,
    lifeMin: 0.1,
    lifeMax: 0.1,
    size: [Key(0, 0.17), Key(1, 0.24)],
    colour: [Key(0, 0xFFFCFFE0), Key(1, 0xC0B0F040)],
  ),
], ending: 2);

/// [_still], [y] metres off the line.
Emitter _stillAt(double x, double y, double len, double r, int colour) =>
    Emitter.fromJson({
      ..._still(x, len, r, colour).toJson(),
      'offset': [x, y],
    });

/// The special rounds, by kind: their flash, shot, loop and hit.
final gunRounds = <String, List<VfxEffect>>{
  'electric': [
    gunElectricFlash,
    gunElectricShot,
    gunElectricFly,
    gunElectricHit,
  ],
  'fire': [gunFireFlash, gunFireShot, gunFireFly, gunFireHit],
  'poison': [gunPoisonFlash, gunPoisonShot, gunPoisonFly, gunPoisonHit],
};
