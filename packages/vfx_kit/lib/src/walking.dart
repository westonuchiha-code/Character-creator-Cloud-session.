// Walking-around effects for a town or the open country (the 'Walking'
// group): steps on sand, snow, puddles and grass, the light of a door
// opening, steam off food, chimney smoke, flies round a bin, fireflies,
// falling leaves, a campfire's sparks. Alpha blended in solid colours
// with a dark and a light tone each, so they read on a bright street
// and at night. (A step in dust is `footstep_dust`, a chest opening
// `chest_open_sparkle`, a found item `treasure_sparkle` and
// `item_pickup`; the feelings over a head are the emotes.)
part of 'shooting.dart';

VfxEffect _step(
  String name,
  int seed,
  List<Emitter> emitters, {
  int frames = 7,
}) => VfxEffect(
  name: name,
  frames: frames,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: 1.25,
  pivotY: 0.78,
  anchor: 'feet',
  seed: seed,
  emitters: emitters,
);

/// A step in sand: grains kicked up and back in a low fan, no cloud.
final stepSand = _step('step_sand', 601, [
  for (final (c, n, size) in const [
    (0xE8C890, 10, 0.044),
    (0x8A6A44, 8, 0.036),
    (0xFFF0C8, 6, 0.03),
  ])
    Emitter(
      shape: EmitterShape.box,
      width: 0.16,
      burst: n,
      lifeMin: 0.25,
      lifeMax: 0.45,
      speedMin: 0.9,
      speedMax: 2.0,
      direction: 135,
      spread: 50,
      gravity: -6,
      sprite: SpriteShape.dot,
      size: [Key(0, size)],
      sizeJitter: 0.3,
      colour: _solid(c),
    ),
  // The dent's rim: a low line of sand pushed out both ways.
  for (final dir in const [0.0, 180.0])
    Emitter(
      burst: 1,
      lifeMin: 0.3,
      lifeMax: 0.3,
      speedMin: 0.5,
      speedMax: 0.5,
      direction: dir,
      drag: 4,
      sprite: SpriteShape.streak,
      size: const [Key(0, 0.16), Key(1, 0.1)],
      colour: _solid(0xC8A068, hold: 0.5),
    ),
]);

/// A step in snow: white clumps hopping up with blue shade under them,
/// and a puff of powder.
final stepSnow = _step('step_snow', 602, [
  const Emitter(
    shape: EmitterShape.box,
    width: 0.16,
    burst: 4,
    lifeMin: 0.3,
    lifeMax: 0.45,
    speedMin: 0.3,
    speedMax: 0.6,
    direction: 90,
    spread: 100,
    drag: 3,
    sprite: SpriteShape.puff,
    size: [Key(0, 0.06), Key(1, 0.14)],
    colour: [Key(0, 0xD0C8DCF4), Key(0.5, 0xA0E8F2FF), Key(1, 0x00E8F2FF)],
  ),
  for (final (c, size, y) in const [
    (0x9CB8E0, 0.058, -0.012),
    (0xFFFFFF, 0.056, 0.0),
  ])
    Emitter(
      shape: EmitterShape.box,
      width: 0.14,
      offsetY: y,
      burst: 7,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 1.0,
      speedMax: 2.2,
      direction: 90,
      spread: 44,
      gravity: -7,
      sprite: SpriteShape.rock,
      size: [Key(0, size), Key(1, size * 0.7)],
      sizeJitter: 0.3,
      colour: _solid(c),
    ),
], frames: 8);

/// A step in a puddle: a crown of drops up and a flat ripple out both
/// ways along the ground.
final stepPuddle = _step('step_puddle', 603, [
  // The ripple: two lines running out, a second pair after.
  for (final at in const [0.0, 0.14])
    for (final dir in const [0.0, 180.0])
      for (final (c, y) in const [(0xFFFFFF, 0.0), (0x2A5AA8, -0.02)])
        Emitter(
          burst: 1,
          burstAt: at,
          offsetY: y,
          lifeMin: 0.34,
          lifeMax: 0.34,
          speedMin: 2.0,
          speedMax: 2.0,
          direction: dir,
          drag: 2.5,
          sprite: SpriteShape.streak,
          size: const [Key(0, 0.1), Key(1, 0.26)],
          colour: _solid(c, hold: 0.5),
        ),
  // The crown.
  for (final (c, size, n) in const [
    (0x2A5AA8, 0.03, 5),
    (0x9CD8FF, 0.04, 9),
    (0xFFFFFF, 0.028, 7),
  ])
    Emitter(
      shape: EmitterShape.box,
      width: 0.12,
      burst: n,
      lifeMin: 0.28,
      lifeMax: 0.45,
      speedMin: 1.4,
      speedMax: 2.6,
      direction: 90,
      spread: 36,
      gravity: -9,
      sprite: SpriteShape.dot,
      stretch: 0.25,
      size: [Key(0, size)],
      sizeJitter: 0.25,
      colour: _solid(c),
    ),
], frames: 8);

/// A step in grass: blades flicked up, turning over, and falling.
final stepGrass = _step('step_grass', 604, [
  for (final (c, n) in const [(0x2E8A3A, 5), (0x7ED04A, 5), (0x14401E, 4)])
    Emitter(
      shape: EmitterShape.box,
      width: 0.18,
      burst: n,
      lifeMin: 0.35,
      lifeMax: 0.5,
      speedMin: 0.9,
      speedMax: 2.0,
      direction: 90,
      spread: 50,
      gravity: -6,
      drag: 1,
      sprite: SpriteShape.shard,
      size: const [Key(0, 0.17), Key(1, 0.13)],
      sizeJitter: 0.3,
      colour: _solid(c),
    ),
  // A seed head or two drifting off.
  const Emitter(
    burst: 2,
    lifeMin: 0.45,
    lifeMax: 0.5,
    speedMin: 0.5,
    speedMax: 0.9,
    direction: 80,
    spread: 60,
    drag: 2,
    sprite: SpriteShape.dot,
    size: [Key(0, 0.03)],
    colour: [Key(0, 0xFFFFF8D0), Key(0.7, 0xFFFFF8D0), Key(1, 0x00FFF8D0)],
  ),
], frames: 8);

/// The light of a door opening onto a dark street or a dim room: a
/// bright slit that widens into a wedge of warm light across the
/// floor, motes turning in it. The pivot is the foot of the door's
/// opening edge; the light falls to the right (mirror it for the other
/// way).
final doorLight = VfxEffect(
  name: 'door_light',
  frames: 16,
  fps: 12,
  blend: BlendMode.alpha,
  billboardMetres: 3.2,
  pivotX: 0.2,
  pivotY: 0.75,
  anchor: 'feet',
  seed: 605,
  emitters: [
    // The slit: the door's height, there from the first frame.
    for (final (c, w) in const [
      (0xB06010, 0.085),
      (0xFFF0A0, 0.05),
      (0xFFFFFF, 0.02),
    ])
      Emitter(
        shape: EmitterShape.box,
        width: 0.001,
        height: 1.9,
        offsetY: 0.95,
        burst: 40,
        lifeMin: 1.2,
        lifeMax: 1.2,
        sprite: SpriteShape.dot,
        size: [Key(0, w), Key(0.15, w * 2), Key(1, w * 2)],
        colour: _solid(c, hold: 0.8),
      ),
    // The wedge: bars of light streaming out from the slit across the
    // floor, fanned a little; when the stream stops the light draws in.
    for (var i = 0; i < 12; i++)
      Emitter(
        offsetY: 0.06 + i * 0.16,
        rate: 30,
        emitFor: 0.85,
        lifeMin: 0.5,
        lifeMax: 0.5,
        speedMin: 3.6 - i * 0.16,
        speedMax: 3.6 - i * 0.16,
        direction: -26.0 + i * 2.8,
        drag: 2.6,
        sprite: SpriteShape.dot,
        size: const [Key(0, 0.1), Key(1, 0.07)],
        colour: [
          Key(0, i.isEven ? 0xFFFFE070 : 0xFFFFC040),
          Key(0.7, i.isEven ? 0xFFFFE070 : 0xFFFFC040),
          Key(1, 0x00FFB840),
        ],
      ),
    // Motes in the light.
    const Emitter(
      shape: EmitterShape.box,
      width: 0.9,
      height: 1.2,
      offsetX: 0.6,
      offsetY: 0.8,
      rate: 9,
      emitFor: 0.8,
      lifeMin: 0.5,
      lifeMax: 0.8,
      speedMin: 0.05,
      speedMax: 0.15,
      direction: 90,
      spread: 180,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.022)],
      twinkle: 0.8,
      twinkleHz: 3,
      colour: [Key(0, 0x00FFFFFF), Key(0.3, 0xFFFFFFFF), Key(1, 0x00FFF0A0)],
    ),
  ],
);

/// Steam off hot food or a cup (a loop): three thin wisps curling up
/// from the pivot, white with a blue-grey edge.
final foodSteam = VfxEffect(
  name: 'food_steam',
  frames: 16,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 0.8,
  pivotY: 0.9,
  anchor: 'feet',
  pixelScale: 1,
  seed: 606,
  emitters: [
    // Each wisp's source sways, so what it lets go holds an S in the
    // air as it rises.
    for (final (x, hz) in const [(-0.16, 1.0), (0.0, -0.75), (0.16, 1.25)])
      for (final (c, size, dx) in const [
        (0xE05A6C8C, 0.03, 0.014),
        (0xFFFFFFFF, 0.03, 0.0),
      ])
        Emitter(
          offsetX: x + dx,
          rate: 16,
          lifeMin: 1.0,
          lifeMax: 1.0,
          speedMin: 0.5,
          speedMax: 0.5,
          direction: 90,
          orbit: 0.035,
          orbitHz: hz,
          sprite: SpriteShape.dot,
          size: [Key(0, size), Key(1, size * 0.5)],
          colour: [
            Key(0, c & 0x00FFFFFF),
            Key(0.15, c),
            Key(0.6, c),
            Key(1, c & 0x00FFFFFF),
          ],
        ),
  ],
);

/// Smoke from a chimney (a loop): round grey puffs let out one after
/// another, rising, growing and leaning over with the wind (to the
/// right; mirror for the other way). The pivot is the chimney's top.
final chimneySmoke = VfxEffect(
  name: 'chimney_smoke',
  frames: 24,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.4,
  pivotX: 0.25,
  pivotY: 0.92,
  anchor: 'feet',
  seed: 607,
  emitters: [
    for (final (c, size, y) in const [
      (0xF03A3E48, 1.08, -0.03),
      (0xFFB8BCC4, 1.0, 0.0),
    ])
      Emitter(
        offsetY: y,
        rate: 2.5,
        lifeMin: 2.0,
        lifeMax: 2.0,
        speedMin: 0.75,
        speedMax: 0.85,
        direction: 78,
        gravity: 0.1,
        drag: 0.25,
        curl: 0.05,
        curlHz: 0.5,
        sprite: SpriteShape.billow,
        size: [Key(0, 0.1 * size), Key(0.5, 0.3 * size), Key(1, 0.42 * size)],
        spinMin: 20,
        spinMax: 50,
        colour: [
          Key(0, c),
          Key(0.6, (c & 0x00FFFFFF) | 0xB0000000),
          Key(1, c & 0x00FFFFFF),
        ],
      ),
  ],
);

/// Flies round a bin or something gone off (a loop): black specks
/// circling fast on their own small rounds, flickering pale as their
/// wings beat.
final binFlies = VfxEffect(
  name: 'bin_flies',
  frames: 16,
  fps: 16,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.0,
  pivotY: 0.7,
  anchor: 'feet',
  pixelScale: 1,
  seed: 608,
  emitters: [
    // Each fly's colour flips dark and pale as its wings beat, so it
    // shows on any ground.
    for (final (hz, curl) in const [(2.0, 0.12), (-3.0, 0.08), (2.6, 0.16)])
      Emitter(
        shape: EmitterShape.box,
        width: 0.4,
        height: 0.3,
        offsetY: 0.25,
        rate: 1,
        lifeMin: 2.0,
        lifeMax: 2.0,
        speedMin: 0.02,
        speedMax: 0.06,
        direction: 90,
        spread: 180,
        curl: curl,
        curlHz: hz,
        sprite: SpriteShape.dot,
        size: const [Key(0, 0.036)],
        colour: [
          const Key(0, 0x00101014),
          for (var k = 1; k < 20; k++)
            Key(k / 20, k.isOdd ? 0xFFE8F0FF : 0xFF101014),
          const Key(1, 0x00101014),
        ],
      ),
  ],
);

/// Fireflies over a 2 m patch (a loop): each a dark speck whose
/// yellow-green light swells, goes out and comes again as it drifts.
final fireflies = VfxEffect(
  name: 'fireflies',
  frames: 32,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 2.0,
  pivotY: 0.9,
  anchor: 'feet',
  seed: 609,
  emitters: [
    // Each one glows, goes out to a dark speck, and glows again.
    for (final (dir, hz) in const [(60.0, 0.5), (140.0, -0.4)])
      Emitter(
        shape: EmitterShape.box,
        width: 1.6,
        height: 1.2,
        offsetY: 0.8,
        rate: 2.2,
        lifeMin: 2.4,
        lifeMax: 2.4,
        speedMin: 0.12,
        speedMax: 0.12,
        direction: dir,
        curl: 0.14,
        curlHz: hz,
        sprite: SpriteShape.star,
        size: const [
          Key(0, 0.04),
          Key(0.22, 0.14),
          Key(0.42, 0.04),
          Key(0.62, 0.04),
          Key(0.8, 0.14),
          Key(1, 0.04),
        ],
        colour: const [
          Key(0, 0x002A3A10),
          Key(0.08, 0xFF2A3A10),
          Key(0.22, 0xFFE8FF50),
          Key(0.42, 0xFF2A3A10),
          Key(0.62, 0xFF2A3A10),
          Key(0.8, 0xFFE8FF50),
          Key(0.94, 0xFF2A3A10),
          Key(1, 0x002A3A10),
        ],
      ),
  ],
);

/// Leaves coming down (a loop, a 2 m tile like `snow`: lay tiles side
/// by side and stack them): red, orange, yellow and brown, swaying and
/// turning over.
final leavesFall = VfxEffect(
  name: 'leaves_fall',
  frames: 24,
  fps: 12,
  loop: true,
  tile: true,
  blend: BlendMode.alpha,
  billboardMetres: 2.0,
  pivotY: 1.0,
  anchor: 'feet',
  seed: 610,
  emitters: [
    for (final (i, c) in const [0xD8402A, 0xF08A1E, 0xF2C832, 0x7A4A22].indexed)
      Emitter(
        shape: EmitterShape.box,
        width: 2.0,
        height: 2.0,
        offsetY: 1.0,
        rate: 2.5,
        lifeMin: 2.0,
        lifeMax: 2.0,
        speedMin: 1.0,
        speedMax: 1.0,
        direction: 250,
        curl: 0.22,
        curlHz: 0.5 + i * 0.25,
        sprite: SpriteShape.rock,
        size: const [Key(0, 0.085)],
        sizeJitter: 0.25,
        spinMin: 90,
        spinMax: 180,
        colour: [Key(0, 0xFF000000 | c), Key(1, 0xFF000000 | c)],
      ),
  ],
);

/// Sparks off a campfire (a loop): a narrow column of them wavering up
/// from the fire's top (the pivot), white-yellow at the fire, orange,
/// then dark red as they die, one now and then snapping off sideways.
/// Stand a fire under it (`fire_wood_small`).
final campfireSparks = VfxEffect(
  name: 'campfire_sparks',
  frames: 24,
  fps: 16,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.8,
  pivotY: 0.92,
  anchor: 'feet',
  seed: 611,
  emitters: [
    for (final (rate, curl, hz) in const [(9.0, 0.08, 1.2), (7.0, 0.14, 0.8)])
      Emitter(
        shape: EmitterShape.box,
        width: 0.3,
        rate: rate,
        lifeMin: 0.9,
        lifeMax: 1.4,
        speedMin: 0.9,
        speedMax: 1.5,
        direction: 90,
        spread: 10,
        curl: curl,
        curlHz: hz,
        sprite: SpriteShape.dot,
        size: const [Key(0, 0.034), Key(1, 0.02)],
        sizeJitter: 0.3,
        trail: 3,
        trailGap: 0.035,
        colour: const [
          Key(0, 0xFFFFFFD0),
          Key(0.2, 0xFFFFD030),
          Key(0.55, 0xFFFF7A10),
          Key(0.85, 0xFF9A1C08),
          Key(1, 0x005A0C04),
        ],
      ),
    // A snap: one thrown out sideways, falling.
    const Emitter(
      rate: 2,
      lifeMin: 0.4,
      lifeMax: 0.6,
      speedMin: 1.6,
      speedMax: 2.6,
      direction: 90,
      spread: 110,
      gravity: -5,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.14), Key(1, 0.06)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.4, 0xFFFFB020), Key(1, 0x00C03008)],
    ),
  ],
);

/// Every walking-around effect made here, in display order.
final walkingEffects = [
  stepSand,
  stepSnow,
  stepPuddle,
  stepGrass,
  doorLight,
  foodSteam,
  chimneySmoke,
  binFlies,
  fireflies,
  leavesFall,
  campfireSparks,
];
