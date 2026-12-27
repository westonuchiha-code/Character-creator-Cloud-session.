// Wasteland effects for the battle effects system (the 'Wasteland'
// group): blowing sand and dust, a dust devil, heat shimmer; machines
// sparking, shocked and dying; oil and acid; a lobbed missile, a rocket
// salvo, casings, a shell from the sky. Made like the shooting effects
// (same file family, same frame sizes, same anchors and timing data):
// alpha blended with solid colours so they read on bright sand as well
// as at night. The acid and the shock are drawn white and recoloured
// with [shootingTints].
part of 'shooting.dart';

const _sandLight = 0xE8C890, _sandMid = 0xC8A068, _sandDark = 0x8A6A44;

/// Fades in, holds [rgb] at [alpha], fades out.
List<Key<int>> _inOut(int rgb, int alpha) => [
  Key(0, rgb),
  Key(0.2, (alpha << 24) | rgb),
  Key(0.75, (alpha << 24) | rgb),
  Key(1, rgb),
];

/// One layer of wind-borne stuff over a 2 m tile: [low] keeps it within
/// that many metres of the ground (0: the whole tile).
Emitter _wind(
  SpriteShape sprite,
  double rate,
  double speed,
  double size,
  List<Key<int>> colour, {
  double low = 0,
  double jitter = 0.4,
}) => Emitter(
  shape: EmitterShape.box,
  width: 2.0,
  height: low > 0 ? low : 2.0,
  offsetY: low > 0 ? low / 2 : 1.0,
  rate: rate,
  direction: 180,
  speedMin: speed,
  speedMax: speed,
  sprite: sprite,
  size: [Key(0, size)],
  sizeJitter: jitter,
  colour: colour,
);

/// A sandstorm over an area: one 2 m tile of it from the ground up, like
/// `rain` (lay tiles side by side and stack them). The wind blows to the
/// left; mirror the frames for the other way.
final sandstorm = VfxEffect(
  name: 'sandstorm',
  frames: 16,
  fps: 16,
  loop: true,
  tile: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.0,
  pivotY: 1.0,
  anchor: 'feet',
  seed: 401,
  emitters: [
    _wind(SpriteShape.puff, 10, 4, 0.34, _inOut(_sandMid, 0x70)),
    _wind(SpriteShape.puff, 8, 4, 0.26, _inOut(_sandLight, 0x80)),
    _wind(SpriteShape.streak, 16, 8, 0.34, _inOut(_sandDark, 0xC0)),
    _wind(SpriteShape.streak, 22, 8, 0.4, _inOut(0xFFE8B0, 0xE0)),
    _wind(SpriteShape.dot, 20, 6, 0.018, _inOut(0x6A4C2C, 0xFF)),
    _wind(SpriteShape.dot, 16, 6, 0.016, _inOut(0xFFF0C8, 0xFF)),
  ],
);

/// Dust blowing along the ground: a 2 m strip, the dust in its bottom
/// 0.8 m. Lay it side by side along the ground (it meets itself left
/// and right, like `rain_splashes`); the wind blows to the left.
final dustBlowing = VfxEffect(
  name: 'dust_blowing',
  frames: 16,
  fps: 16,
  loop: true,
  tile: true,
  strip: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.0,
  pivotY: 1.0,
  anchor: 'feet',
  seed: 402,
  emitters: [
    _wind(SpriteShape.puff, 4, 2, 0.24, _inOut(_sandMid, 0x60), low: 0.5),
    _wind(SpriteShape.puff, 3, 2, 0.18, _inOut(_sandLight, 0x70), low: 0.4),
    _wind(SpriteShape.streak, 7, 4, 0.26, _inOut(_sandDark, 0xA0), low: 0.8),
    _wind(SpriteShape.streak, 8, 4, 0.3, _inOut(0xFFE8B0, 0xC0), low: 0.7),
    _wind(SpriteShape.dot, 8, 4, 0.016, _inOut(0x6A4C2C, 0xFF), low: 0.6),
  ],
);

/// A dust devil standing on the ground: a twisting funnel 2 m tall,
/// wider at the top, a skirt of dust at its foot and grit carried round.
final dustDevil = VfxEffect(
  name: 'dust_devil',
  frames: 16,
  fps: 16,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.6,
  pivotY: 0.95,
  anchor: 'feet',
  seed: 403,
  emitters: [
    for (final (rgb, rate, curl) in [
      (_sandDark, 12.0, 0.26),
      (_sandMid, 14.0, 0.2),
      (_sandLight, 9.0, 0.14),
    ])
      Emitter(
        shape: EmitterShape.circle,
        radius: 0.05,
        offsetY: 0.05,
        rate: rate,
        lifeMin: 0.9,
        lifeMax: 1.1,
        speedMin: 1.7,
        speedMax: 2.1,
        direction: 90,
        spread: 8,
        curl: curl,
        curlHz: 1.5,
        sprite: SpriteShape.billow,
        size: const [Key(0, 0.07), Key(0.5, 0.2), Key(1, 0.3)],
        sizeJitter: 0.25,
        colour: [
          Key(0, 0xE0000000 | rgb),
          Key(0.7, 0xC0000000 | rgb),
          Key(1, rgb),
        ],
        spinMin: 60,
        spinMax: 140,
      ),
    const Emitter(
      shape: EmitterShape.ring,
      radius: 0.12,
      offsetY: 0.06,
      rate: 12,
      outward: true,
      lifeMin: 0.35,
      lifeMax: 0.5,
      speedMin: 0.7,
      speedMax: 1.3,
      drag: 2,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.07), Key(1, 0.17)],
      colour: [Key(0, 0xC0D8B078), Key(1, 0x00C8A068)],
    ),
    const Emitter(
      offsetY: 0.1,
      rate: 9,
      lifeMin: 0.8,
      lifeMax: 1.0,
      speedMin: 1.6,
      speedMax: 2.2,
      direction: 90,
      spread: 14,
      curl: 0.42,
      curlHz: 1.8,
      sprite: SpriteShape.rock,
      size: [Key(0, 0.03), Key(1, 0.022)],
      sizeJitter: 0.4,
      colour: [Key(0, 0xFF5A4028), Key(0.85, 0xFF5A4028), Key(1, 0x005A4028)],
      spinMin: 200,
      spinMax: 500,
    ),
  ],
);

/// Heat shimmer off hot ground, as over a road: rows of short bars
/// lying across, pale and dark together so it shows over sand and over
/// asphalt, each row sliding the other way from the one under it and
/// creeping up as it fades. Stand it on
/// the ground; lay several side by side for a stretch of road.
final heatShimmer = VfxEffect(
  name: 'heat_shimmer',
  frames: 16,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 2.0,
  pivotY: 0.95,
  anchor: 'feet',
  pixelScale: 1,
  seed: 404,
  emitters: [
    // Ripples: short bars lying across, each row sliding the other
    // way from the one under it and creeping up.
    for (var i = 0; i < 7; i++)
      for (final (c, shift) in const [(0xE8FFFFF0, 0.0), (0xD8503820, 0.02)])
        Emitter(
          shape: EmitterShape.box,
          width: 1.3,
          height: 0.01,
          offsetY: 0.08 + i * 0.1 + shift,
          rate: 3.5,
          lifeMin: 0.5,
          lifeMax: 0.8,
          speedMin: 0.35,
          speedMax: 0.6,
          direction: i.isEven ? 0 : 180,
          gravity: 0.25,
          sprite: SpriteShape.streak,
          size: [Key(0, 0.16), Key(0.5, 0.36 - i * 0.02), Key(1, 0.12)],
          sizeJitter: 0.3,
          colour: [
            Key(0, c & 0x00FFFFFF),
            Key(0.3, c),
            Key(0.7, c),
            Key(1, c & 0x00FFFFFF),
          ],
        ),
    // The haze itself: faint pale air wobbling up.
    Emitter(
      shape: EmitterShape.box,
      width: 1.5,
      height: 0.3,
      offsetY: 0.2,
      rate: 6,
      lifeMin: 1.3,
      lifeMax: 1.7,
      speedMin: 0.4,
      speedMax: 0.6,
      direction: 90,
      curl: 0.05,
      curlHz: 1.2,
      sprite: SpriteShape.puff,
      size: const [Key(0, 0.12), Key(1, 0.24)],
      colour: _inOut(0xFFF8E0, 0x16),
    ),
  ],
);

/// A spurt of sparks out of a machine at [at], thrown towards [dir]
/// from ([x], [y]): the white snap, a shower that falls, two that
/// bounce on and a crackle.
List<Emitter> _spurt(
  double at,
  double dir, {
  double x = 0,
  double y = 0,
  int n = 8,
}) => [
  Emitter(
    burst: 1,
    burstAt: at,
    offsetX: x,
    offsetY: y,
    lifeMin: 0.09,
    lifeMax: 0.09,
    sprite: SpriteShape.star,
    size: const [Key(0, 0.14), Key(1, 0.24)],
    colour: const [
      Key(0, 0xFFFFD040),
      Key(0.5, 0xFFFF9820),
      Key(1, 0x00F06010),
    ],
  ),
  Emitter(
    burst: 1,
    burstAt: at,
    offsetX: x,
    offsetY: y,
    lifeMin: 0.07,
    lifeMax: 0.07,
    size: const [Key(0, 0.035), Key(1, 0.06)],
    colour: const [Key(0, 0xFFFFFFFF), Key(1, 0x00FFF0A0)],
  ),
  Emitter(
    burst: 3,
    burstAt: at,
    offsetX: x,
    offsetY: y,
    shape: EmitterShape.ring,
    radius: 0.06,
    outward: true,
    lifeMin: 0.06,
    lifeMax: 0.1,
    speedMin: 0.6,
    speedMax: 1.4,
    sprite: SpriteShape.zap,
    size: const [Key(0, 0.07), Key(1, 0.13)],
    colour: const [Key(0, 0xFFB0DCFF), Key(1, 0x004090FF)],
  ),
  Emitter(
    burst: n,
    burstAt: at,
    offsetX: x,
    offsetY: y,
    lifeMin: 0.28,
    lifeMax: 0.5,
    speedMin: 1.6,
    speedMax: 3.6,
    direction: dir,
    spread: 60,
    gravity: -8,
    drag: 1.2,
    sprite: SpriteShape.streak,
    size: const [Key(0, 0.13), Key(1, 0.05)],
    colour: _spark,
  ),
  Emitter(
    burst: 2,
    burstAt: at,
    offsetX: x,
    offsetY: y,
    lifeMin: 0.45,
    lifeMax: 0.6,
    speedMin: 1.2,
    speedMax: 2.4,
    direction: dir,
    spread: 80,
    gravity: -9,
    sprite: SpriteShape.dot,
    size: const [Key(0, 0.022), Key(1, 0.014)],
    colour: const [
      Key(0, 0xFFFFF8C0),
      Key(0.6, 0xFFFF9020),
      Key(1, 0x00C04010),
    ],
    trail: 2,
    trailGap: 0.03,
  ),
];

/// Dark smoke let go at [at] from ([x], [y]), rising.
Emitter _blackSmoke(
  double at,
  int n, {
  double x = 0,
  double y = 0,
  double size = 1,
}) => Emitter(
  shape: EmitterShape.circle,
  radius: 0.06,
  burst: n,
  burstAt: at,
  offsetX: x,
  offsetY: y,
  lifeMin: 0.6,
  lifeMax: 0.85,
  speedMin: 0.6,
  speedMax: 1.3,
  direction: 90,
  spread: 40,
  gravity: 0.6,
  drag: 1.2,
  sprite: SpriteShape.billow,
  size: [Key(0, 0.06 * size), Key(0.5, 0.15 * size), Key(1, 0.2 * size)],
  sizeJitter: 0.3,
  colour: const [Key(0, 0xF0584C48), Key(0.5, 0xC0484044), Key(1, 0x00404048)],
  spinMin: 20,
  spinMax: 60,
);

/// A machine sparking and shorting out (looping): spurts of sparks from
/// different spots, crackles, a thread of smoke. On the machine (`chest`).
final machineSparks = VfxEffect(
  name: 'machine_sparks',
  frames: 24,
  fps: 16,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.7,
  pivotY: 0.45,
  anchor: 'chest',
  seed: 405,
  emitters: [
    const Emitter(
      rate: 5,
      offsetY: 0.05,
      lifeMin: 0.7,
      lifeMax: 0.9,
      speedMin: 0.5,
      speedMax: 0.8,
      direction: 90,
      spread: 20,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.03), Key(1, 0.1)],
      colour: [Key(0, 0xB0605854), Key(0.6, 0x80585054), Key(1, 0x00505058)],
      spinMin: 20,
      spinMax: 50,
    ),
    ..._spurt(0.0, 50, x: 0.08, y: 0.02),
    ..._spurt(0.5, 135, x: -0.1, y: 0.08, n: 6),
    ..._spurt(0.62, 120, x: -0.1, y: 0.08, n: 5),
    ..._spurt(1.05, 80, x: 0.02, y: -0.06, n: 7),
  ],
);

/// A machine shocked (tintable): arcs crawling over it, two bolts
/// jumping, a ring pulsing out. On the machine (`chest`).
final _machineShock = VfxEffect(
  name: 'machine_shock',
  frames: 12,
  fps: 20,
  blend: BlendMode.alpha,
  billboardMetres: 1.5,
  anchor: 'chest',
  seed: 406,
  emitters: [
    ..._lit([
      (
        const Emitter(
          burst: 1,
          lifeMin: 0.25,
          lifeMax: 0.25,
          sprite: SpriteShape.ring,
          size: [Key(0, 0.1), Key(1, 0.5)],
          colour: [
            Key(0, 0xFFFFFFFF),
            Key(0.6, 0xE0E0E0E0),
            Key(1, 0x00808080),
          ],
        ),
        1.2,
        0,
      ),
      (
        const Emitter(
          burst: 1,
          burstAt: 0.22,
          lifeMin: 0.25,
          lifeMax: 0.25,
          sprite: SpriteShape.ring,
          size: [Key(0, 0.1), Key(1, 0.44)],
          colour: [
            Key(0, 0xFFFFFFFF),
            Key(0.6, 0xE0E0E0E0),
            Key(1, 0x00808080),
          ],
        ),
        1.2,
        0,
      ),
      for (final at in [0.0, 0.15, 0.3])
        (
          Emitter(
            burst: 1,
            burstAt: at,
            lifeMin: 0.1,
            lifeMax: 0.1,
            sprite: SpriteShape.star,
            size: const [Key(0, 0.2), Key(1, 0.34)],
            colour: const [Key(0, 0xFFFFFFFF), Key(1, 0x00C0C0C0)],
          ),
          1.25,
          0.5,
        ),
      for (final (at, x) in [
        (0.02, -0.24),
        (0.14, 0.22),
        (0.27, -0.1),
        (0.38, 0.26),
      ])
        (
          Emitter(
            burst: 1,
            burstAt: at,
            offsetX: x,
            offsetY: -0.34,
            lifeMin: 0.09,
            lifeMax: 0.09,
            sprite: SpriteShape.bolt,
            size: const [Key(0, 0.3)],
            colour: const [
              Key(0, 0xFFFFFFFF),
              Key(0.7, 0xFFE0E0E0),
              Key(1, 0x00909090),
            ],
          ),
          0,
          0,
        ),
    ]),
    const Emitter(
      shape: EmitterShape.ring,
      radius: 0.3,
      rate: 46,
      emitFor: 0.45,
      lifeMin: 0.06,
      lifeMax: 0.1,
      speedMin: 0.3,
      speedMax: 1.2,
      direction: 90,
      spread: 360,
      sprite: SpriteShape.zap,
      size: [Key(0, 0.13), Key(1, 0.2)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x40909090)],
    ),
    const Emitter(
      shape: EmitterShape.circle,
      radius: 0.3,
      rate: 30,
      emitFor: 0.45,
      lifeMin: 0.12,
      lifeMax: 0.24,
      speedMin: 0.6,
      speedMax: 1.8,
      direction: 90,
      spread: 360,
      gravity: -4,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.024), Key(1, 0.012)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00808080)],
      ownColour: true,
    ),
  ],
);

/// A machine dying: three stutters of sparks, then it blows: a flash, a
/// fireball going to black smoke, plates and bolts thrown out, smoke
/// that keeps pouring. On the machine (`chest`).
final machineDie = VfxEffect(
  name: 'machine_die',
  frames: 30,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.2,
  pivotY: 0.6,
  anchor: 'chest',
  seed: 407,
  emitters: [
    ..._spurt(0.0, 60, x: 0.1, y: 0.05, n: 6),
    _blackSmoke(0.08, 1, x: 0.1, y: 0.08, size: 0.7),
    ..._spurt(0.22, 130, x: -0.12, y: -0.04, n: 6),
    ..._spurt(0.42, 85, x: 0.02, y: 0.1, n: 7),
    _blackSmoke(0.45, 2, y: 0.1, size: 0.8),
    // It blows.
    const Emitter(
      shape: EmitterShape.circle,
      radius: 0.1,
      burst: 8,
      burstAt: 0.62,
      lifeMin: 0.6,
      lifeMax: 0.9,
      speedMin: 0.5,
      speedMax: 2.4,
      direction: 90,
      spread: 300,
      gravity: 0.6,
      drag: 3.2,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.15), Key(0.35, 0.32), Key(1, 0.4)],
      sizeJitter: 0.3,
      colour: [
        Key(0, 0xFFFFF4A0),
        Key(0.14, 0xFFFFA828),
        Key(0.3, 0xFFD04818),
        Key(0.5, 0xF0503430),
        Key(0.75, 0xB0403C40),
        Key(1, 0x00383840),
      ],
      spinMin: 15,
      spinMax: 45,
    ),
    const Emitter(
      burst: 1,
      burstAt: 0.62,
      lifeMin: 0.3,
      lifeMax: 0.3,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.15), Key(1, 0.8)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xC0FFE8A0), Key(1, 0x00FFB040)],
    ),
    const Emitter(
      shape: EmitterShape.ring,
      radius: 0.1,
      burst: 7,
      burstAt: 0.62,
      outward: true,
      lifeMin: 0.1,
      lifeMax: 0.14,
      speedMin: 1.5,
      speedMax: 3,
      sprite: SpriteShape.shard,
      size: [Key(0, 0.3), Key(1, 0.44)],
      sizeJitter: 0.35,
      colour: _flame,
    ),
    const Emitter(
      burst: 1,
      burstAt: 0.62,
      lifeMin: 0.12,
      lifeMax: 0.12,
      sprite: SpriteShape.star,
      size: [Key(0, 0.5), Key(1, 0.66)],
      colour: [Key(0, 0xFFFFC030), Key(0.6, 0xFFFF9020), Key(1, 0x00F06010)],
    ),
    const Emitter(
      burst: 1,
      burstAt: 0.62,
      lifeMin: 0.12,
      lifeMax: 0.12,
      size: [Key(0, 0.1), Key(1, 0.26)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.6, 0xFFFFF4B0), Key(1, 0x00FFD040)],
    ),
    // Plates and bolts.
    const Emitter(
      burst: 6,
      burstAt: 0.62,
      lifeMin: 0.6,
      lifeMax: 0.85,
      speedMin: 2.2,
      speedMax: 4.2,
      direction: 90,
      spread: 200,
      gravity: -10,
      sprite: SpriteShape.rock,
      size: [Key(0, 0.055), Key(1, 0.045)],
      sizeJitter: 0.45,
      colour: [Key(0, 0xFF8894A4), Key(0.85, 0xFF5C6470), Key(1, 0x005C6470)],
      spinMin: 300,
      spinMax: 700,
    ),
    const Emitter(
      burst: 3,
      burstAt: 0.62,
      lifeMin: 0.55,
      lifeMax: 0.75,
      speedMin: 2.5,
      speedMax: 4.5,
      direction: 90,
      spread: 150,
      gravity: -10,
      sprite: SpriteShape.coin,
      size: [Key(0, 0.035)],
      colour: [Key(0, 0xFFD0D8E0), Key(0.85, 0xFFA0A8B4), Key(1, 0x00A0A8B4)],
      spinMin: 400,
      spinMax: 800,
    ),
    const Emitter(
      burst: 10,
      burstAt: 0.62,
      lifeMin: 0.25,
      lifeMax: 0.5,
      speedMin: 3,
      speedMax: 6,
      direction: 90,
      spread: 360,
      drag: 4,
      gravity: -5,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.2), Key(1, 0.06)],
      colour: _spark,
    ),
    for (final (i, at) in [0.8, 0.95, 1.1, 1.25].indexed)
      _blackSmoke(at, 2, y: 0.05, size: 1.25 - i * 0.12),
  ],
);

/// Oil sprayed along the aim: dark globs with amber lights in them, a
/// brown mist, drips falling short.
const oilSpray = VfxEffect(
  name: 'oil_spray',
  frames: 15,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.0,
  pivotX: 0.14,
  pivotY: 0.45,
  seed: 408,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [
    // The first frames: a thin jet out of the nozzle, dark with an
    // amber edge.
    Emitter(
      shape: EmitterShape.box,
      width: 0.42,
      height: 0.012,
      offsetX: 0.24,
      burst: 16,
      lifeMin: 0.1,
      lifeMax: 0.2,
      speedMin: 4.5,
      speedMax: 6.5,
      direction: 6,
      spread: 5,
      gravity: -3,
      sprite: SpriteShape.dot,
      stretch: 0.05,
      size: [Key(0, 0.034), Key(1, 0.026)],
      sizeJitter: 0.2,
      colour: [Key(0, 0xFF2A1C12), Key(0.7, 0xFF46301C), Key(1, 0x0046301C)],
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.4,
      height: 0.01,
      offsetX: 0.23,
      offsetY: 0.014,
      burst: 8,
      lifeMin: 0.1,
      lifeMax: 0.18,
      speedMin: 4.5,
      speedMax: 6.5,
      direction: 6,
      spread: 4,
      gravity: -3,
      sprite: SpriteShape.dot,
      stretch: 0.05,
      size: [Key(0, 0.014)],
      colour: [Key(0, 0xFFD89030), Key(1, 0x00B87020)],
    ),
    Emitter(
      rate: 40,
      emitFor: 0.26,
      offsetX: 0.1,
      lifeMin: 0.3,
      lifeMax: 0.45,
      speedMin: 1.8,
      speedMax: 3.4,
      direction: 10,
      spread: 30,
      gravity: -2,
      drag: 2.5,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.05), Key(1, 0.15)],
      colour: [Key(0, 0xA0704C24), Key(0.5, 0x70604020), Key(1, 0x00503418)],
    ),
    Emitter(
      rate: 80,
      emitFor: 0.28,
      offsetX: 0.08,
      lifeMin: 0.35,
      lifeMax: 0.5,
      speedMin: 3.2,
      speedMax: 5.4,
      direction: 10,
      spread: 24,
      gravity: -7,
      drag: 0.8,
      sprite: SpriteShape.dot,
      stretch: 0.07,
      size: [Key(0, 0.06), Key(1, 0.04)],
      sizeJitter: 0.4,
      colour: [Key(0, 0xFF5A4024), Key(0.8, 0xFF46301C), Key(1, 0x0046301C)],
    ),
    Emitter(
      rate: 22,
      emitFor: 0.28,
      offsetX: 0.08,
      lifeMin: 0.35,
      lifeMax: 0.5,
      speedMin: 3.2,
      speedMax: 5.4,
      direction: 10,
      spread: 22,
      gravity: -7,
      drag: 0.8,
      sprite: SpriteShape.dot,
      stretch: 0.05,
      size: [Key(0, 0.026), Key(1, 0.018)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xFF241810), Key(0.8, 0xFF1C1410), Key(1, 0x001C1410)],
    ),
    Emitter(
      rate: 16,
      emitFor: 0.26,
      offsetX: 0.1,
      lifeMin: 0.3,
      lifeMax: 0.45,
      speedMin: 3.4,
      speedMax: 5,
      direction: 12,
      spread: 18,
      gravity: -7,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.014)],
      colour: [Key(0, 0xFFFFE8B0), Key(0.8, 0xFFFFD080), Key(1, 0x00FFD080)],
    ),
    Emitter(
      rate: 14,
      emitFor: 0.3,
      offsetX: 0.12,
      offsetY: -0.02,
      lifeMin: 0.3,
      lifeMax: 0.42,
      speedMin: 0.4,
      speedMax: 1.2,
      direction: 320,
      spread: 30,
      gravity: -9,
      sprite: SpriteShape.dot,
      stretch: 0.1,
      size: [Key(0, 0.03), Key(1, 0.022)],
      colour: [Key(0, 0xFF5A4024), Key(0.85, 0xFF46301C), Key(1, 0x0046301C)],
    ),
  ],
);

/// Acid splashing on something (tintable): a crown of drops thrown up
/// and out, the splat, white glints and pale fumes rising off it.
final _acidSplash = VfxEffect(
  name: 'acid_splash',
  frames: 13,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.6,
  pivotY: 0.55,
  anchor: 'chest',
  seed: 409,
  emitters: [
    ..._lit([
      (
        const Emitter(
          burst: 1,
          lifeMin: 0.3,
          lifeMax: 0.3,
          sprite: SpriteShape.puff,
          size: [Key(0, 0.1), Key(0.3, 0.2), Key(1, 0.24)],
          colour: [
            Key(0, 0xFFFFFFFF),
            Key(0.6, 0xE0D0D0D0),
            Key(1, 0x00909090),
          ],
        ),
        1.25,
        0.4,
      ),
      (
        const Emitter(
          burst: 1,
          lifeMin: 0.26,
          lifeMax: 0.26,
          sprite: SpriteShape.ring,
          size: [Key(0, 0.08), Key(1, 0.4)],
          colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00909090)],
        ),
        1.2,
        0,
      ),
    ]),
    const Emitter(
      burst: 12,
      lifeMin: 0.4,
      lifeMax: 0.6,
      speedMin: 1.6,
      speedMax: 3.6,
      direction: 90,
      spread: 150,
      gravity: -9,
      sprite: SpriteShape.dot,
      stretch: 0.08,
      size: [Key(0, 0.05), Key(1, 0.03)],
      sizeJitter: 0.4,
      colour: [Key(0, 0xFF707070), Key(0.85, 0xFF505050), Key(1, 0x00505050)],
    ),
    const Emitter(
      burst: 14,
      lifeMin: 0.4,
      lifeMax: 0.6,
      speedMin: 1.4,
      speedMax: 3.4,
      direction: 90,
      spread: 150,
      gravity: -9,
      sprite: SpriteShape.dot,
      stretch: 0.06,
      size: [Key(0, 0.04), Key(1, 0.024)],
      sizeJitter: 0.4,
      colour: [Key(0, 0xFFFFFFFF), Key(0.85, 0xFFD0D0D0), Key(1, 0x00D0D0D0)],
    ),
    const Emitter(
      burst: 7,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 1.4,
      speedMax: 3.2,
      direction: 90,
      spread: 140,
      gravity: -9,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.016)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.8, 0xFFFFFFFF), Key(1, 0x00FFFFFF)],
      ownColour: true,
    ),
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.12,
      burst: 5,
      burstAt: 0.12,
      lifeMin: 0.4,
      lifeMax: 0.55,
      speedMin: 0.4,
      speedMax: 0.9,
      direction: 90,
      spread: 40,
      sprite: SpriteShape.puff,
      size: const [Key(0, 0.05), Key(1, 0.15)],
      colour: _inOut(0xF0F4D8, 0x70),
      ownColour: true,
    ),
  ],
);

/// Acid eating at metal (looping, tintable): a pool that seethes,
/// bubbles popping, fizz, dark pits, drips and pale fumes.
final _acidCorrode = VfxEffect(
  name: 'acid_corrode',
  frames: 16,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.2,
  pivotY: 0.6,
  anchor: 'chest',
  seed: 410,
  emitters: [
    for (final (x, r, c) in [
      (0.0, 0.15, 0xFF505050),
      (-0.13, 0.1, 0xFF505050),
      (0.14, 0.09, 0xFF505050),
      (0.0, 0.12, 0xFFC8C8C8),
      (-0.12, 0.075, 0xFFC8C8C8),
      (0.13, 0.065, 0xFFC8C8C8),
    ])
      Emitter(
        rate: 9,
        offsetX: x,
        lifeMin: 0.3,
        lifeMax: 0.3,
        sprite: SpriteShape.puff,
        size: [Key(0, r), Key(0.5, r * 1.08), Key(1, r)],
        colour: [Key(0, c)],
        spinMin: 30,
        spinMax: 60,
      ),
    const Emitter(
      shape: EmitterShape.box,
      width: 0.34,
      height: 0.12,
      rate: 6,
      lifeMin: 0.5,
      lifeMax: 0.7,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.012), Key(1, 0.03)],
      colour: [Key(0, 0x00202020), Key(0.3, 0xFF2A2420), Key(1, 0x002A2420)],
      ownColour: true,
    ),
    const Emitter(
      shape: EmitterShape.box,
      width: 0.36,
      height: 0.14,
      rate: 9,
      lifeMin: 0.2,
      lifeMax: 0.3,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.015), Key(1, 0.05)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.7, 0xFFFFFFFF), Key(1, 0x00FFFFFF)],
      ownColour: true,
    ),
    const Emitter(
      shape: EmitterShape.box,
      width: 0.4,
      height: 0.1,
      offsetY: 0.04,
      rate: 16,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 0.4,
      speedMax: 1.0,
      direction: 90,
      spread: 30,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.016), Key(1, 0.01)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.7, 0xFFE0E0E0), Key(1, 0x00E0E0E0)],
    ),
    const Emitter(
      shape: EmitterShape.box,
      width: 0.3,
      height: 0.02,
      offsetY: -0.1,
      rate: 3,
      lifeMin: 0.4,
      lifeMax: 0.5,
      speedMin: 0.1,
      speedMax: 0.2,
      direction: 270,
      gravity: -6,
      sprite: SpriteShape.dot,
      stretch: 0.25,
      size: [Key(0, 0.022)],
      colour: [Key(0, 0xFFE0E0E0), Key(0.85, 0xFFB0B0B0), Key(1, 0x00B0B0B0)],
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.3,
      height: 0.06,
      offsetY: 0.06,
      rate: 5,
      lifeMin: 0.9,
      lifeMax: 1.2,
      speedMin: 0.3,
      speedMax: 0.5,
      direction: 90,
      spread: 24,
      curl: 0.04,
      curlHz: 0.8,
      sprite: SpriteShape.puff,
      size: const [Key(0, 0.05), Key(1, 0.16)],
      colour: _inOut(0xF0F4D8, 0x60),
      ownColour: true,
    ),
  ],
);

/// Smoke left hanging where a rocket motor passed ([x], [y]) at [at].
Emitter _trailPuff(double at, double x, double y, {double size = 1}) => Emitter(
  burst: 1,
  burstAt: at,
  offsetX: x,
  offsetY: y,
  lifeMin: 0.45,
  lifeMax: 0.6,
  speedMin: 0.05,
  speedMax: 0.25,
  direction: 90,
  spread: 360,
  gravity: 0.3,
  sprite: SpriteShape.billow,
  size: [Key(0, 0.07 * size), Key(0.4, 0.15 * size), Key(1, 0.2 * size)],
  sizeJitter: 0.25,
  colour: const [
    Key(0, 0xFFFFD070),
    Key(0.12, 0xE8F0ECE8),
    Key(0.6, 0xA0C0BCC0),
    Key(1, 0x00A0A0A8),
  ],
  spinMin: 20,
  spinMax: 60,
);

/// The lobbed missile's flight: launch speed (m/s) along x and up, the
/// pull down on it, where its tail starts, how long the tail flies.
const _mVx = 3.2, _mVy = 3.1, _mG = 8.6, _mX0 = 0.15, _mSecs = 0.6;

/// A missile lobbed to the target: it climbs, noses over and comes down
/// on it, leaving an arc of smoke that hangs. Reaches `reachMetres` at
/// `travelSeconds`, like the straight shots.
final missileShot = VfxEffect(
  name: 'missile_shot',
  frames: 22,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: _shotBoard(shotReach),
  pivotX: 0.06,
  seed: 411,
  aimDegrees: 0,
  anchor: 'hand',
  reachMetres: shotReach,
  travelSeconds: _mSecs,
  emitters: [
    for (var k = 0; k < 20; k++)
      () {
        final t = k * _mSecs / 20;
        return _trailPuff(
          t + 0.02,
          _mX0 + _mVx * t,
          _mVy * t - _mG * t * t / 2,
          size: 1.05,
        );
      }(),
    // The motor's flame, then fins, body, band and nose: each a slug set
    // off from further along the same arc, so they stay in line.
    for (final (s, len, r, c) in [
      (-0.15, 0.24, 0.06, 0xFFFFB020),
      (-0.12, 0.14, 0.034, 0xFFFFF8C0),
      (0.05, 0.13, 0.115, 0xFF5C646C),
      (0.32, 0.5, 0.072, 0xFFC8D2BC),
      (0.44, 0.08, 0.075, 0xFFE8C020),
      (0.62, 0.2, 0.06, 0xFF3C4250),
    ])
      () {
        final v0 = math.sqrt(_mVx * _mVx + _mVy * _mVy);
        final d = s / v0;
        final vy = _mVy - _mG * d;
        final speed = math.sqrt(_mVx * _mVx + vy * vy);
        return Emitter(
          burst: 1,
          offsetX: _mX0 + _mVx * d,
          offsetY: _mVy * d - _mG * d * d / 2,
          lifeMin: _mSecs + 0.004,
          lifeMax: _mSecs + 0.004,
          speedMin: speed,
          speedMax: speed,
          direction: math.atan2(vy, _mVx) * 180 / math.pi,
          gravity: -_mG,
          sprite: SpriteShape.dot,
          stretch: (len / (2 * r) - 1) / v0,
          size: [Key(0, r)],
          colour: [Key(0, c)],
        );
      }(),
  ],
);

/// When each of the salvo's rockets leaves, and how far off the line.
const salvoRockets = [(0.0, 0.16), (0.09, -0.07), (0.18, 0.3), (0.27, -0.22)];

/// A salvo of four rockets rippled off one after another, each on its
/// own line with its own smoke. The first arrives at `travelSeconds`,
/// the others 0.09 s apart after it.
final rocketSalvo = VfxEffect(
  name: 'rocket_salvo',
  frames: 21,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: _shotBoard(shotReach),
  pivotX: 0.06,
  seed: 412,
  aimDegrees: 0,
  anchor: 'hand',
  reachMetres: shotReach,
  travelSeconds: 0.42,
  emitters: [
    for (final (at, y) in salvoRockets)
      for (var k = 0; k < 12; k++)
        _trailPuff(at + 0.02 + k * 0.035, 0.22 + 4.0 * k * 0.035, y, size: 0.7),
    for (final (at, y) in salvoRockets) ...[
      ..._flash(at: at, s: 0.7).map((e) {
        final j = e.toJson();
        final o = (j['offset'] as List?) ?? const [0.0, 0.0];
        j['offset'] = [o[0], (o[1] as num) + y];
        return Emitter.fromJson(j);
      }),
      for (final (x, len, r, c) in [
        (0.14, 0.2, 0.05, 0xFFFFB020),
        (0.17, 0.12, 0.028, 0xFFFFF8C0),
      ])
        _slug(
          from: x,
          speed: 4.0,
          secs: 0.42,
          len: len,
          r: r,
          colour: c,
          at: at,
          y: y,
        ),
      ..._rocket(
        (x, len, r, c) => _slug(
          from: 0.3 + x,
          speed: 4.0,
          secs: 0.42,
          len: len,
          r: r,
          colour: c,
          at: at,
          y: y,
        ),
      ),
    ],
  ],
);

/// Casings thrown clear: brass cases that turn along their arc as
/// they rise and fall.
Emitter _tumbler({int n = 0, double rate = 0}) => Emitter(
  burst: n,
  rate: rate,
  offsetX: -0.05,
  lifeMin: 0.5,
  lifeMax: 0.62,
  speedMin: 2.0,
  speedMax: 3.2,
  direction: 118,
  spread: 34,
  gravity: -11,
  sprite: SpriteShape.dot,
  stretch: 0.2,
  size: const [Key(0, 0.04)],
  sizeJitter: 0.12,
  colour: const [
    Key(0, 0xFFFFE070),
    Key(0.3, 0xFFE8A830),
    Key(0.5, 0xFF8A5A18),
    Key(0.7, 0xFFE8A830),
    Key(0.9, 0xFF8A5A18),
    Key(1, 0x008A5A18),
  ],
);

/// The glints off the casings and the wisp of smoke from the breech.
List<Emitter> _casingExtras({int n = 0, double rate = 0}) => [
  Emitter(
    burst: n,
    rate: rate,
    offsetX: -0.05,
    lifeMin: 0.2,
    lifeMax: 0.3,
    speedMin: 2.4,
    speedMax: 3.4,
    direction: 118,
    spread: 34,
    gravity: -11,
    sprite: SpriteShape.star,
    size: const [Key(0, 0.05), Key(0.5, 0.09), Key(1, 0.03)],
    colour: const [Key(0, 0xFFFFFFFF), Key(1, 0x00FFF0A0)],
  ),
  Emitter(
    burst: n > 0 ? 3 : 0,
    rate: rate / 3,
    offsetX: -0.05,
    lifeMin: 0.3,
    lifeMax: 0.45,
    speedMin: 0.4,
    speedMax: 0.9,
    direction: 100,
    spread: 40,
    sprite: SpriteShape.puff,
    size: const [Key(0, 0.04), Key(1, 0.12)],
    colour: _gunSmoke,
  ),
];

/// A handful of casings thrown out of the breech at once, tumbling,
/// with glints and a wisp of smoke.
final casingsBurst = VfxEffect(
  name: 'casings_burst',
  frames: 12,
  fps: 20,
  blend: BlendMode.alpha,
  billboardMetres: 1.5,
  pivotX: 0.66,
  pivotY: 0.6,
  seed: 413,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [_tumbler(n: 7), ..._casingExtras(n: 3)],
);

/// Casings pouring out for as long as a gun keeps firing (looping).
final casingsStream = VfxEffect(
  name: 'casings_stream',
  frames: 12,
  fps: 16,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.5,
  pivotX: 0.66,
  pivotY: 0.6,
  seed: 414,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [_tumbler(rate: 12), ..._casingExtras(rate: 6)],
);

/// [list] again, each starting [by] seconds later.
List<Emitter> _later(List<Emitter> list, double by) => [
  for (final e in list)
    Emitter.fromJson(e.toJson()..['burstAt'] = e.burstAt + by),
];

/// How long the shell of [skyStrike] takes to come down.
const _skySecs = 0.32;

/// A strike from the sky: a shell screams down a slanting line onto the
/// spot and goes up as the big blast. Stand it on the ground at the
/// target; the blast starts at `travelSeconds`.
final skyStrike = VfxEffect(
  name: 'sky_strike',
  frames: 25,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: blastLarge.billboardMetres,
  pivotY: 0.8,
  seed: 415,
  anchor: 'feet',
  travelSeconds: _skySecs,
  emitters: [
    for (var k = 0; k < 9; k++)
      () {
        // The line it comes down: from up and to the left.
        final t = k * _skySecs / 9;
        const vx = 2.2, vy = -9.4;
        final x = -vx * (_skySecs - t), y = 0.2 - vy * (_skySecs - t);
        return Emitter(
          burst: 1,
          burstAt: t + 0.02,
          offsetX: x,
          offsetY: y,
          lifeMin: 0.22,
          lifeMax: 0.3,
          sprite: SpriteShape.puff,
          size: const [Key(0, 0.07), Key(1, 0.14)],
          colour: const [
            Key(0, 0xD0F4F0E8),
            Key(0.5, 0x90C4C0C0),
            Key(1, 0x00A0A0A8),
          ],
        );
      }(),
    for (final (len, r, c) in [
      (0.9, 0.07, 0xFFFF9020),
      (0.7, 0.036, 0xFFFFF8C0),
      (0.3, 0.075, 0xFF3C4048),
    ])
      Emitter(
        burst: 1,
        offsetX: -2.2 * _skySecs + (c == 0xFF3C4048 ? 0.07 : 0),
        offsetY: 0.2 + 9.4 * _skySecs - (c == 0xFF3C4048 ? 0.3 : 0),
        lifeMin: _skySecs,
        lifeMax: _skySecs,
        speedMin: 9.654,
        speedMax: 9.654,
        direction: math.atan2(-9.4, 2.2) * 180 / math.pi,
        sprite: SpriteShape.dot,
        stretch: (len / (2 * r) - 1) / 9.654,
        size: [Key(0, r)],
        colour: [Key(0, c)],
      ),
    ..._later(blastLarge.emitters, _skySecs),
  ],
);

final machineShock = _machineShock.withTint(shootingTints['blue']!);
final acidSplash = _acidSplash.withTint(shootingTints['green']!);
final acidCorrode = _acidCorrode.withTint(shootingTints['green']!);

/// The wasteland effects that can be recoloured with [shootingTints].
final wastelandTintable = {
  machineShock.name,
  acidSplash.name,
  acidCorrode.name,
};

/// Every wasteland effect, in display order.
final wastelandEffects = [
  sandstorm,
  dustBlowing,
  dustDevil,
  heatShimmer,
  machineSparks,
  machineShock,
  machineDie,
  oilSpray,
  acidSplash,
  acidCorrode,
  missileShot,
  rocketSalvo,
  casingsBurst,
  casingsStream,
  skyStrike,
];

/// The colour versions of the tintable wasteland effects
/// (`<name>_<tint>`).
List<VfxEffect> wastelandVariants() => [
  for (final fx in wastelandEffects)
    if (wastelandTintable.contains(fx.name))
      for (final e in shootingTints.entries)
        fx.withTint(e.value, suffix: e.key),
];

/// Whether [fx] is a wasteland effect or a tinted version of one.
bool isWasteland(VfxEffect fx) => wastelandEffects.any(
  (e) => fx.name == e.name || fx.name.startsWith('${e.name}_'),
);
