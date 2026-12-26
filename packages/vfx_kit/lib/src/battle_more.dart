// Battle effects the JRPG set lacked (the 'Battle' group): silence,
// blind, slow and fast as loops on a character, a shield breaking, a
// monster fading out when it is beaten, and a boss's longer end. Alpha
// blended in solid colours with a dark and a light tone each. (Level
// up, revive, heal over time, poison, sleep, confused, frozen, burning,
// stat up and down, shield up, a critical hit, a miss and the summon
// circle are in the library already: `level_up`, `revive_beam`,
// `heal_sparkles`, `poison_bubbles`, `sleep_zzz`, `confuse_swirl`,
// `freeze_frost`, `burn_embers`, `buff_up`, `debuff_down`, `guard_up`,
// `critical_flash`, `miss_whiff`, `cast_circle`.)
part of 'shooting.dart';

/// A still mark for the length of a loop [secs] long: one particle that
/// does not move.
Emitter _mark(
  SpriteShape sprite,
  double secs,
  List<Key<double>> size,
  List<Key<int>> colour, {
  double x = 0,
  double y = 0,
  double direction = 90,
  double spin = 0,
}) => Emitter(
  burst: 1,
  offsetX: x,
  offsetY: y,
  lifeMin: secs,
  lifeMax: secs,
  speedMin: 0.0001,
  speedMax: 0.0001,
  direction: direction,
  spinMin: spin,
  spinMax: spin,
  sprite: sprite,
  size: size,
  colour: colour,
);

/// Silenced (a loop, over the head): a white speech ring struck through
/// with a red cross that throbs, and dots of the words that will not
/// come dropping away.
final statusSilence = VfxEffect(
  name: 'status_silence',
  frames: 16,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.0,
  pivotY: 0.7,
  anchor: 'head',
  seed: 701,
  emitters: [
    for (final (c, size) in const [(0xFF2A2A3A, 0.3), (0xFFFFFFFF, 0.27)])
      _mark(
        SpriteShape.ring,
        16 / 12,
        [Key(0, size)],
        [Key(0, c), Key(1, c)],
        y: 0.12,
      ),
    // The cross: four blades from the middle, throbbing.
    for (final dir in const [45.0, 135.0, 225.0, 315.0])
      _mark(
        SpriteShape.shard,
        16 / 12,
        const [
          Key(0, 0.2),
          Key(0.25, 0.26),
          Key(0.5, 0.2),
          Key(0.75, 0.26),
          Key(1, 0.2),
        ],
        const [
          Key(0, 0xFFE82020),
          Key(0.25, 0xFFFF5040),
          Key(0.5, 0xFFE82020),
          Key(0.75, 0xFFFF5040),
          Key(1, 0xFFE82020),
        ],
        x: 0.1 * math.cos(dir * math.pi / 180),
        y: 0.12 + 0.1 * math.sin(dir * math.pi / 180),
        direction: dir,
      ),
    // The words that will not come.
    const Emitter(
      shape: EmitterShape.box,
      width: 0.3,
      offsetY: -0.1,
      rate: 4,
      lifeMin: 0.5,
      lifeMax: 0.7,
      speedMin: 0.3,
      speedMax: 0.5,
      direction: 270,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.04), Key(1, 0.02)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.6, 0xFF8890A8), Key(1, 0x008890A8)],
    ),
  ],
);

/// Blinded (a loop, over the eyes): a band of black-violet murk across
/// the face, its edge lit lilac, with a spark going out in it.
final statusBlind = VfxEffect(
  name: 'status_blind',
  frames: 16,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.0,
  anchor: 'head',
  seed: 702,
  emitters: [
    for (final (c, size, rate, h) in const [
      (0xFFB890E8, 0.15, 9.0, 0.1),
      (0xFF18101E, 0.14, 14.0, 0.06),
    ])
      Emitter(
        shape: EmitterShape.box,
        width: 0.5,
        height: h,
        rate: rate,
        lifeMin: 0.7,
        lifeMax: 1.0,
        speedMin: 0.1,
        speedMax: 0.25,
        direction: 0,
        spread: 180,
        sprite: SpriteShape.billow,
        size: [Key(0, size * 0.5), Key(0.4, size), Key(1, size * 0.8)],
        spinMin: 30,
        spinMax: 80,
        colour: [
          Key(0, c & 0x00FFFFFF),
          Key(0.25, c),
          Key(0.7, c),
          Key(1, c & 0x00FFFFFF),
        ],
      ),
    const Emitter(
      shape: EmitterShape.box,
      width: 0.36,
      height: 0.04,
      rate: 2.5,
      lifeMin: 0.4,
      lifeMax: 0.5,
      sprite: SpriteShape.star,
      size: [Key(0, 0.12), Key(1, 0.02)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFB890E8), Key(1, 0x00B890E8)],
    ),
  ],
);

/// Slowed (a loop, on the body): thick indigo drips crawling down and
/// stretching, a pale edge on each, pooling out flat at the feet.
final statusSlow = VfxEffect(
  name: 'status_slow',
  frames: 24,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.8,
  pivotY: 0.92,
  anchor: 'feet',
  seed: 703,
  emitters: [
    for (final (c, size, dx) in const [
      (0xFFA8B8FF, 0.07, -0.016),
      (0xFF2A2A8A, 0.07, 0.0),
    ])
      Emitter(
        shape: EmitterShape.box,
        width: 0.56,
        height: 0.5,
        offsetX: dx,
        offsetY: 1.2,
        rate: 3.5,
        lifeMin: 2.0,
        lifeMax: 2.0,
        speedMin: 0.32,
        speedMax: 0.32,
        direction: 270,
        sprite: SpriteShape.dot,
        size: [Key(0, size * 0.5), Key(0.2, size), Key(1, size * 0.8)],
        trail: 10,
        trailGap: 0.09,
        colour: [
          Key(0, c & 0x00FFFFFF),
          Key(0.15, c),
          Key(0.8, c),
          Key(1, c & 0x00FFFFFF),
        ],
      ),
    // The pool: it creeps out flat along the ground both ways.
    for (final dir in const [0.0, 180.0])
      for (final (c, y) in const [(0xFFA8B8FF, 0.03), (0xFF2A2A8A, 0.0)])
        Emitter(
          offsetY: y,
          rate: 2,
          lifeMin: 2.0,
          lifeMax: 2.0,
          speedMin: 0.3,
          speedMax: 0.3,
          direction: dir,
          drag: 1,
          sprite: SpriteShape.streak,
          size: const [Key(0, 0.2), Key(1, 0.5)],
          colour: [
            Key(0, c & 0x00FFFFFF),
            Key(0.2, c),
            Key(0.7, c),
            Key(1, c & 0x00FFFFFF),
          ],
        ),
  ],
);

/// Quickened (a loop, on the body): gold chevrons racing past sideways
/// low and high, wind lines with them.
final statusHaste = VfxEffect(
  name: 'status_haste',
  frames: 12,
  fps: 24,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.8,
  pivotY: 0.92,
  anchor: 'feet',
  seed: 704,
  emitters: [
    for (final (y, rate) in const [(0.15, 5.0), (0.75, 4.0), (1.3, 4.0)])
      for (final (c, size, dx) in const [
        (0xFF8A3A08, 0.16, -0.03),
        (0xFFFFD020, 0.15, 0.0),
      ])
        Emitter(
          offsetX: -0.6 + dx,
          offsetY: y,
          rate: rate,
          lifeMin: 0.36,
          lifeMax: 0.36,
          speedMin: 3.4,
          speedMax: 3.4,
          direction: 0,
          sprite: SpriteShape.arrow,
          size: [Key(0, size)],
          colour: [
            Key(0, c & 0x00FFFFFF),
            Key(0.2, c),
            Key(0.75, c),
            Key(1, c & 0x00FFFFFF),
          ],
        ),
    const Emitter(
      shape: EmitterShape.box,
      width: 0.2,
      height: 1.4,
      offsetX: -0.6,
      offsetY: 0.75,
      rate: 16,
      lifeMin: 0.3,
      lifeMax: 0.3,
      speedMin: 4,
      speedMax: 4,
      direction: 0,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.3)],
      colour: [Key(0, 0x00FFFFFF), Key(0.3, 0xFFFFFFFF), Key(1, 0x00FFF0A0)],
    ),
  ],
);

/// A shield breaking: the six-sided pane stands whole with a white
/// crack across it, then flies apart in blue shards that turn and
/// fall, a ring of light going out from the break.
final shieldBreak = VfxEffect(
  name: 'shield_break',
  frames: 14,
  fps: 20,
  blend: BlendMode.alpha,
  billboardMetres: 2.4,
  pivotY: 0.4,
  anchor: 'chest',
  seed: 705,
  emitters: [
    // The pane, whole for a moment.
    for (final (c, size) in const [(0xFF103C8A, 0.62), (0xFF58C8FF, 0.58)])
      Emitter(
        burst: 1,
        lifeMin: 0.16,
        lifeMax: 0.16,
        sprite: SpriteShape.hex,
        size: [Key(0, size), Key(0.8, size), Key(1, size * 1.15)],
        colour: [Key(0, c), Key(0.8, c), Key(1, c & 0x00FFFFFF)],
      ),
    // The crack.
    for (final (dir, y) in const [(60.0, -0.1), (250.0, 0.1), (120.0, 0.0)])
      Emitter(
        burst: 1,
        offsetY: y,
        lifeMin: 0.2,
        lifeMax: 0.2,
        speedMin: 0.01,
        speedMax: 0.01,
        direction: dir,
        sprite: SpriteShape.zap,
        size: const [Key(0, 0.3), Key(1, 0.44)],
        colour: const [
          Key(0, 0xFFFFFFFF),
          Key(0.8, 0xFFFFFFFF),
          Key(1, 0x00FFFFFF),
        ],
        ownColour: true,
      ),
    // The pieces.
    for (final (c, size, n) in const [
      (0xFF103C8A, 0.34, 7),
      (0xFF58C8FF, 0.3, 8),
      (0xFFFFFFFF, 0.16, 7),
    ])
      Emitter(
        shape: EmitterShape.ring,
        radius: 0.3,
        outward: true,
        burst: n,
        burstAt: 0.15,
        lifeMin: 0.4,
        lifeMax: 0.55,
        speedMin: 1.2,
        speedMax: 2.8,
        gravity: -6,
        drag: 1.5,
        sprite: SpriteShape.shard,
        size: [Key(0, size), Key(1, size * 0.6)],
        sizeJitter: 0.35,
        colour: [Key(0, c), Key(0.75, c), Key(1, c & 0x00FFFFFF)],
      ),
    const Emitter(
      burst: 1,
      burstAt: 0.15,
      lifeMin: 0.3,
      lifeMax: 0.3,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.5), Key(1, 0.95)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xC0A0E0FF), Key(1, 0x0058C8FF)],
    ),
  ],
);

/// What a beaten monster leaves as it goes (play it over the monster
/// while the game fades the model out): the body breaking up from the
/// feet into dark squares with pale edges that lift, thin and are gone.
/// The pivot is the ground under it; it covers a body about 1.4 m tall.
final enemyFade = VfxEffect(
  name: 'enemy_fade',
  frames: 17,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: 2.4,
  pivotY: 0.92,
  anchor: 'feet',
  seed: 706,
  emitters: [
    for (final (c, size, dx) in const [
      (0xFFD0B0FF, 0.085, -0.02),
      (0xFF20142E, 0.08, 0.0),
    ])
      // Lower rows go first: the break-up climbs the body.
      for (var row = 0; row < 5; row++)
        Emitter(
          shape: EmitterShape.box,
          width: 0.7,
          height: 0.28,
          offsetX: dx,
          offsetY: 0.14 + row * 0.28 + dx,
          burst: 9,
          burstAt: row * 0.09,
          lifeMin: 0.5,
          lifeMax: 0.8,
          speedMin: 0.5,
          speedMax: 1.3,
          direction: 90,
          spread: 16,
          gravity: 1.0,
          sprite: SpriteShape.dot,
          size: [Key(0, size), Key(0.6, size * 0.7), Key(1, size * 0.3)],
          sizeJitter: 0.3,
          colour: [Key(0, c), Key(0.7, c), Key(1, c & 0x00FFFFFF)],
        ),
  ],
);

/// A boss's end (2.6 seconds, over the boss while the game shakes and
/// fades it): small bursts break out over its body one after another,
/// faster and faster; shafts of white-gold light stab out of it and
/// grow; then it all goes in one ring and a last rain of sparks. The
/// pivot is the middle of the body; the last blow is at 1.7 seconds
/// (`travelSeconds`).
final bossEnd = VfxEffect(
  name: 'boss_end',
  frames: 42,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: 3.6,
  anchor: 'chest',
  travelSeconds: 1.7,
  seed: 707,
  emitters: [
    // The bursts over the body, quickening.
    for (final (i, (at, x, y)) in const [
      (0.0, -0.4, 0.3),
      (0.3, 0.45, -0.2),
      (0.55, -0.1, -0.5),
      (0.75, 0.3, 0.5),
      (0.92, -0.5, -0.1),
      (1.06, 0.1, 0.1),
      (1.18, 0.5, 0.3),
      (1.28, -0.3, 0.55),
    ].indexed) ...[
      for (final dir in const [0.0, 90.0, 180.0, 270.0])
        Emitter(
          burst: 1,
          burstAt: at,
          offsetX: x + 0.08 * math.cos(dir * math.pi / 180),
          offsetY: y + 0.08 * math.sin(dir * math.pi / 180),
          lifeMin: 0.16,
          lifeMax: 0.16,
          speedMin: 0.8,
          speedMax: 0.8,
          direction: dir + (i.isEven ? 0 : 45),
          sprite: SpriteShape.shard,
          size: const [Key(0, 0.4), Key(1, 0.55)],
          colour: const [
            Key(0, 0xFFFFFFFF),
            Key(0.4, 0xFFFFD83A),
            Key(1, 0x00E0501A),
          ],
        ),
      Emitter(
        burst: 5,
        burstAt: at,
        offsetX: x,
        offsetY: y,
        lifeMin: 0.3,
        lifeMax: 0.45,
        speedMin: 1,
        speedMax: 2.4,
        direction: 90,
        spread: 180,
        gravity: -4,
        sprite: SpriteShape.dot,
        size: const [Key(0, 0.08), Key(1, 0.05)],
        colour: const [
          Key(0, 0xFFFFE860),
          Key(0.5, 0xFFE0501A),
          Key(1, 0x005A1408),
        ],
      ),
    ],
    // Shafts of light stab out of the body one after another and grow
    // till the last blow.
    for (final (i, dir) in const [
      70.0,
      200.0,
      330.0,
      120.0,
      250.0,
      20.0,
      160.0,
      290.0,
    ].indexed)
      for (final (c, w) in const [
        (0xFFA04A08, 1.15),
        (0xFFFFC020, 1.0),
        (0xFFFFFFFF, 0.55),
      ])
        Emitter(
          burst: 1,
          burstAt: 0.25 + i * 0.17,
          lifeMin: 1.7 - (0.25 + i * 0.17) + 0.08,
          lifeMax: 1.7 - (0.25 + i * 0.17) + 0.08,
          speedMin: 0.45,
          speedMax: 0.45,
          direction: dir,
          offsetX: 0.15 * math.cos(dir * math.pi / 180),
          offsetY: 0.15 * math.sin(dir * math.pi / 180),
          sprite: SpriteShape.shard,
          size: [Key(0, 0.2 * w), Key(0.3, 0.7 * w), Key(1, 1.05 * w)],
          colour: [Key(0, c), Key(0.9, c), Key(1, c & 0x00FFFFFF)],
        ),
    // The last blow: a white heart, two rings, sparks raining out.
    for (final dir in const [
      0.0,
      45.0,
      90.0,
      135.0,
      180.0,
      225.0,
      270.0,
      315.0,
    ])
      Emitter(
        burst: 1,
        burstAt: 1.7,
        lifeMin: 0.3,
        lifeMax: 0.3,
        speedMin: 2.5,
        speedMax: 2.5,
        direction: dir,
        sprite: SpriteShape.shard,
        size: [Key(0, dir % 90 == 0 ? 1.3 : 0.8), Key(1, 0.3)],
        colour: const [
          Key(0, 0xFFFFFFFF),
          Key(0.5, 0xFFFFD83A),
          Key(1, 0x00E0501A),
        ],
      ),
    for (final (at, c) in const [(1.7, 0xFFFFFFFF), (1.82, 0xFFFFB020)])
      Emitter(
        burst: 1,
        burstAt: at,
        lifeMin: 0.5,
        lifeMax: 0.5,
        sprite: SpriteShape.ring,
        size: const [Key(0, 0.4), Key(1, 2.05)],
        colour: [Key(0, c), Key(0.6, c), Key(1, c & 0x00FFFFFF)],
      ),
    for (final (c, n) in const [
      (0xFFFFE860, 26),
      (0xFF7A1C08, 16),
      (0xFFFFFFFF, 12),
    ])
      Emitter(
        burst: n,
        burstAt: 1.72,
        lifeMin: 0.5,
        lifeMax: 0.85,
        speedMin: 2,
        speedMax: 6,
        direction: 90,
        spread: 180,
        gravity: -5,
        drag: 1.6,
        sprite: SpriteShape.streak,
        size: const [Key(0, 0.5), Key(1, 0.16)],
        sizeJitter: 0.4,
        colour: [Key(0, c), Key(0.6, c), Key(1, c & 0x00FFFFFF)],
      ),
  ],
);

/// Every battle effect made here, in display order.
final battleMoreEffects = [
  statusSilence,
  statusBlind,
  statusSlow,
  statusHaste,
  shieldBreak,
  enemyFade,
  bossEnd,
];
