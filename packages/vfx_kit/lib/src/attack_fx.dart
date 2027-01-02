// What attack looks (attack_looks.dart) need that nothing else had (the
// 'Attacks' group): things that fly from one creature to the other (loops,
// drawn pointing right), a straight beam, a wave, a whirlpool, roots,
// falling rocks, an eye, pincers, hands, a tongue, a sun, a moon, a rain
// cloud, panes, a veil, and marks left on the ground. Drawn white and
// grey with a dark edge, and given their colour by the look that uses
// them (fire and the sun keep colours of their own).
part of 'shooting.dart';

const _aWhite = [Key(0, 0xFFFFFFFF)];
const _aPale = [Key(0, 0xFFD0D0D8)];
const _endings = {
  'beam_straight': 4, 'rock_fall': 3, 'hands_grab': 2, 'aim_mark': 4, //
  'loop_arrows': 4, 'roots_up': 4, 'eye_open': 4, 'crack_ground': 4, //
  'moon_crescent': 5, 'veil_curtain': 2, 'gather_in': 5, 'water_fall': 4,
  'spores_drift': 2, 'dust_wall': 2, 'bubble_pops': 4, 'spike_row': 4, //
  'bolt_across': 4,
};

VfxEffect _attack(
  String name,
  int seed,
  double metres,
  int frames,
  double fps,
  String anchor,
  List<Emitter> emitters, {
  double pivotX = 0.5,
  double pivotY = 0.5,
  double? aim,
  bool loop = false,
  bool dither = false,
  bool flat = false,
  double edge = 0.8,
}) => VfxEffect(
  name: name,
  frames: frames,
  // (A frame more for what is still in the air, two for what is slow to go.)
  endingFrames: loop ? null : _endings[name] ?? 1,
  fps: fps,
  loop: loop,
  dither: dither,
  blend: BlendMode.alpha,
  billboardMetres: metres,
  pivotX: pivotX,
  pivotY: pivotY,
  anchor: anchor,
  seed: seed,
  aimDegrees: aim,
  flat: flat,
  edge: edge,
  emitters: emitters,
);

/// A still ellipse [len] long and [wide] across along [dir], from [at]
/// for [life], that does not thin away.
Emitter _oval(
  double x,
  double y,
  double dir,
  double len,
  double wide,
  double at,
  double life,
  List<Key<int>> colour, {
  double speed = 0.01,
  bool own = false,
}) => _put(
  SpriteShape.dot,
  x,
  y,
  at,
  life,
  [Key(0, wide / 2)],
  colour,
  dir: dir,
  speed: speed,
  stretch: (len / wide - 1) / speed,
  own: own,
);

/// What trails behind something that flies right.
Emitter _wake(
  SpriteShape sprite,
  double rate,
  (double, double) size,
  List<Key<int>> colour, {
  double x = -0.1,
  double spread = 30,
  (double, double) speed = (1.6, 2.6),
  (double, double) life = (0.2, 0.35),
  double area = 0.06,
  double gravity = 0,
  double spin = 0,
}) => Emitter(
  shape: EmitterShape.circle,
  radius: area,
  offsetX: x,
  rate: rate,
  lifeMin: life.$1,
  lifeMax: life.$2,
  speedMin: speed.$1,
  speedMax: speed.$2,
  direction: 180,
  spread: spread,
  gravity: gravity,
  drag: 1.5,
  sprite: sprite,
  size: [Key(0, size.$1), Key(1, size.$2)],
  sizeJitter: 0.3,
  spinMin: spin,
  spinMax: spin * 1.5,
  colour: colour,
);

// ---- Things that fly (loops, half a second round) ----

/// A ball of fire with flames and sparks streaming back off it.
final flyEmber = _attack(
  'fly_ember',
  1301,
  1.4,
  8,
  16,
  'mouth',
  pivotX: 0.7,
  [
    _wake(SpriteShape.flame, 40, (0.15, 0.04), _flame),
    _wake(SpriteShape.dot, 22, (0.03, 0.02), _spark, spread: 70, speed: (1, 3)),
    _put(
      SpriteShape.flame,
      -0.02,
      0,
      0,
      0.5,
      [
        Key(0, 0.21),
        Key(0.25, 0.24),
        Key(0.5, 0.21),
        Key(0.75, 0.19),
        Key(1, 0.21),
      ],
      const [Key(0, 0xFFFFB020)],
      dir: 180,
    ),
    _put(
      SpriteShape.dot,
      0.03,
      0,
      0,
      0.5,
      [Key(0, 0.09), Key(0.5, 0.11), Key(1, 0.09)],
      const [Key(0, 0xFFFFF8C0)],
    ),
  ],
  aim: 0,
  loop: true,
);

/// A round ball with a ring about it and motes drawn after it.
final flyOrb = _attack(
  'fly_orb',
  1302,
  1.4,
  8,
  16,
  'mouth',
  pivotX: 0.7,
  [
    _wake(SpriteShape.dot, 26, (0.07, 0.02), _solid(0xB0B0B8), spread: 16),
    _put(SpriteShape.ring, 0, 0, 0, 0.5, [
      Key(0, 0.2),
      Key(0.5, 0.26),
      Key(1, 0.2),
    ], _aPale),
    _put(SpriteShape.dot, 0, 0, 0, 0.5, [
      Key(0, 0.15),
      Key(0.5, 0.12),
      Key(1, 0.15),
    ], _aWhite),
    Emitter(
      rate: 40,
      orbit: 0.13,
      orbitHz: 4,
      offsetY: -0.13,
      lifeMin: 0.12,
      lifeMax: 0.12,
      size: [Key(0, 0.045), Key(1, 0.01)],
      colour: _aWhite,
    ),
  ],
  aim: 0,
  loop: true,
);

/// A rock turning over, grit and dust behind it.
final flyRock = _attack(
  'fly_rock',
  1303,
  1.4,
  8,
  16,
  'mouth',
  pivotX: 0.7,
  [
    _wake(
      SpriteShape.puff,
      14,
      (0.08, 0.16),
      _solid(0xA8A8A8, hold: 0.3),
      speed: (0.8, 1.4),
      life: (0.3, 0.45),
    ),
    _wake(SpriteShape.rock, 10, (0.05, 0.03), _aPale, spread: 50, spin: 300),
    Emitter(
      burst: 1,
      lifeMin: 0.5,
      lifeMax: 0.5,
      speedMin: 0.001,
      speedMax: 0.001,
      sprite: SpriteShape.rock,
      size: [Key(0, 0.21)],
      spinMin: 720,
      spinMax: 720,
      colour: _aWhite,
    ),
  ],
  aim: 0,
  loop: true,
);

/// Three leaves spinning edge on.
final flyLeaf = _attack(
  'fly_leaf',
  1304,
  1.4,
  8,
  16,
  'mouth',
  pivotX: 0.7,
  [
    _wake(
      SpriteShape.streak,
      16,
      (0.3, 0.1),
      _solid(0xC0C0C0, hold: 0.4),
      spread: 8,
      area: 0.16,
    ),
    for (final (x, y, r) in const [
      (0.02, 0.0, 0.2),
      (-0.22, 0.16, 0.15),
      (-0.26, -0.15, 0.14),
    ])
      Emitter(
        burst: 1,
        offsetX: x,
        offsetY: y,
        lifeMin: 0.5,
        lifeMax: 0.5,
        speedMin: 0.001,
        speedMax: 0.001,
        sprite: SpriteShape.feather,
        size: [Key(0, r)],
        spinMin: 720,
        spinMax: 720,
        colour: _aWhite,
      ),
  ],
  aim: 0,
  loop: true,
);

/// A long thin sting, lines of speed behind it.
final flyNeedle = _attack(
  'fly_needle',
  1305,
  1.4,
  8,
  16,
  'mouth',
  pivotX: 0.7,
  [
    _wake(
      SpriteShape.streak,
      22,
      (0.34, 0.12),
      _solid(0xB8B8B8, hold: 0.4),
      spread: 5,
      area: 0.05,
      speed: (2.4, 3.4),
    ),
    _oval(-0.1, 0, 0, 0.7, 0.07, 0, 0.5, _aWhite),
    _put(
      SpriteShape.shard,
      0.16,
      0,
      0,
      0.5,
      const [Key(0, 0.1)],
      _aWhite,
      dir: 0,
    ),
  ],
  aim: 0,
  loop: true,
);

/// A curved blade of air.
final flyCrescent = _attack(
  'fly_crescent',
  1306,
  1.4,
  8,
  16,
  'mouth',
  pivotX: 0.7,
  [
    _wake(
      SpriteShape.streak,
      18,
      (0.4, 0.1),
      _solid(0xC8C8C8, hold: 0.3),
      spread: 6,
      area: 0.2,
      speed: (2.2, 3.2),
    ),
    _wake(SpriteShape.crest, 8, (0.13, 0.05), _solid(0xD0D0D0), spread: 20),
    _put(
      SpriteShape.crest,
      0,
      0,
      0,
      0.5,
      [Key(0, 0.3), Key(0.5, 0.34), Key(1, 0.3)],
      _aWhite,
      dir: 0,
    ),
  ],
  aim: 0,
  loop: true,
);

/// A cluster of bubbles, wobbling.
final flyBubbles = _attack(
  'fly_bubbles',
  1307,
  1.4,
  8,
  16,
  'mouth',
  pivotX: 0.66,
  [
    _wake(
      SpriteShape.ring,
      12,
      (0.05, 0.03),
      _solid(0xD0D0D8),
      spread: 40,
      speed: (0.8, 1.6),
      life: (0.3, 0.45),
    ),
    for (final (x, y, r, w) in const [
      (0.04, 0.02, 0.15, 0.02),
      (-0.2, 0.13, 0.1, -0.02),
      (-0.16, -0.14, 0.11, 0.015),
      (-0.38, 0.0, 0.07, -0.015),
      (0.1, -0.2, 0.06, 0.01),
    ]) ...[
      _put(SpriteShape.ring, x, y, 0, 0.5, [
        Key(0, r),
        Key(0.25, r + w),
        Key(0.5, r),
        Key(0.75, r - w),
        Key(1, r),
      ], _aWhite),
      _put(SpriteShape.dot, x - r * 0.35, y + r * 0.35, 0, 0.5, [
        Key(0, r * 0.22),
      ], _aWhite),
    ],
  ],
  aim: 0,
  loop: true,
);

/// Splinters of ice, glints behind them.
final flyShards = _attack(
  'fly_shards',
  1308,
  1.4,
  8,
  16,
  'mouth',
  pivotX: 0.7,
  [
    _wake(SpriteShape.star, 12, (0.1, 0.02), _aWhite, spread: 40),
    _wake(SpriteShape.shard, 10, (0.07, 0.03), _aPale, spread: 24),
    for (final (x, y, r) in const [
      (0.0, 0.0, 0.24),
      (-0.2, 0.15, 0.16),
      (-0.24, -0.13, 0.15),
    ])
      _put(SpriteShape.shard, x, y, 0, 0.5, [Key(0, r)], _aWhite, dir: 0),
  ],
  aim: 0,
  loop: true,
);

/// A knot of crackling arcs.
final flyBolt = _attack(
  'fly_bolt',
  1309,
  1.4,
  8,
  16,
  'mouth',
  pivotX: 0.7,
  [
    _wake(
      SpriteShape.zap,
      26,
      (0.2, 0.08),
      _aWhite,
      spread: 50,
      life: (0.08, 0.16),
      area: 0.1,
    ),
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.1,
      rate: 44,
      lifeMin: 0.06,
      lifeMax: 0.1,
      speedMin: 0.5,
      speedMax: 1.5,
      outward: true,
      sprite: SpriteShape.zap,
      size: [Key(0, 0.24), Key(1, 0.16)],
      colour: _aWhite,
    ),
    _put(SpriteShape.dot, 0, 0, 0, 0.5, [
      Key(0, 0.1),
      Key(0.25, 0.13),
      Key(0.5, 0.09),
      Key(0.75, 0.12),
      Key(1, 0.1),
    ], _aWhite),
  ],
  aim: 0,
  loop: true,
);

// ---- Sent across in one go ----

/// A beam, very straight: out in a tenth of a second, held, thinned away.
final beamStraight = _attack(
  'beam_straight',
  1310,
  3.3,
  12,
  20,
  'mouth',
  pivotX: 0.06,
  [
    _oval(0.5, 0, 0, 1.0, 0.16, 0, 0.05, _aPale),
    _oval(1.0, 0, 0, 2.0, 0.2, 0.05, 0.05, _aPale),
    _blade(1.5, 0, 0, 3.0, 0.24, 0.1, 0.5, 0xD0D0D8, hold: 0.55),
    _blade(1.5, 0, 0, 3.0, 0.1, 0.1, 0.45, 0xFFFFFF, hold: 0.6),
    _put(SpriteShape.ring, 0.12, 0, 0, 0.35, [
      Key(0, 0.06),
      Key(1, 0.2),
    ], _solid(0xFFFFFF, hold: 0.5)),
    Emitter(
      shape: EmitterShape.box,
      width: 2.8,
      offsetX: 1.5,
      rate: 40,
      emitFor: 0.4,
      lifeMin: 0.15,
      lifeMax: 0.3,
      speedMin: 0.4,
      speedMax: 1.2,
      direction: 90,
      spread: 360,
      sprite: SpriteShape.star,
      size: [Key(0, 0.08), Key(1, 0.02)],
      colour: _aWhite,
    ),
  ],
  aim: 0,
);

/// A low fan of grit kicked along the ground.
final sprayLow = _attack(
  'spray_low',
  1311,
  2.6,
  12,
  18,
  'feet',
  pivotX: 0.1,
  pivotY: 0.7,
  [
    Emitter(
      burst: 6,
      rate: 130,
      emitFor: 0.22,
      lifeMin: 0.35,
      lifeMax: 0.45,
      speedMin: 3.5,
      speedMax: 6.5,
      direction: 20,
      spread: 26,
      gravity: -9,
      drag: 1,
      size: [Key(0, 0.045), Key(1, 0.03)],
      sizeJitter: 0.4,
      colour: _solid(0xFFFFFF, hold: 0.85),
    ),
    Emitter(
      rate: 26,
      emitFor: 0.25,
      lifeMin: 0.35,
      lifeMax: 0.5,
      speedMin: 1.5,
      speedMax: 3.5,
      direction: 12,
      spread: 14,
      drag: 2,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.08), Key(1, 0.22)],
      colour: _solid(0xB4B4B4, hold: 0.3),
    ),
    Emitter(
      burst: 5,
      burstAt: 0.04,
      lifeMin: 0.4,
      lifeMax: 0.45,
      speedMin: 3,
      speedMax: 5,
      direction: 26,
      spread: 20,
      gravity: -9,
      sprite: SpriteShape.rock,
      size: [Key(0, 0.06)],
      spinMin: 200,
      spinMax: 500,
      colour: _solid(0xD8D8D8, hold: 0.85),
    ),
  ],
  aim: 0,
);

/// A wave: it rolls in along the ground, rears and breaks into spray.
final waveCrash = _attack(
  'wave_crash',
  1312,
  3.5,
  17,
  16,
  'feet',
  pivotX: 0.55,
  pivotY: 0.8,
  [
    // Its body, rolling in low.
    Emitter(
      shape: EmitterShape.box,
      width: 0.3,
      height: 0.25,
      offsetX: -1.35,
      offsetY: 0.12,
      burst: 3,
      rate: 40,
      emitFor: 0.5,
      lifeMin: 0.45,
      lifeMax: 0.6,
      speedMin: 2.2,
      speedMax: 2.9,
      direction: 6,
      spread: 8,
      drag: 0.8,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.14), Key(0.6, 0.3), Key(1, 0.2)],
      colour: _solid(0xB8B8C4, hold: 0.7),
    ),
    // Its lip curling over.
    Emitter(
      shape: EmitterShape.box,
      width: 0.2,
      height: 0.2,
      offsetX: -1.25,
      offsetY: 0.35,
      rate: 22,
      emitFor: 0.5,
      lifeMin: 0.45,
      lifeMax: 0.6,
      speedMin: 2.6,
      speedMax: 3.3,
      direction: 24,
      spread: 14,
      gravity: -4,
      sprite: SpriteShape.crest,
      size: [Key(0, 0.16), Key(0.5, 0.34), Key(1, 0.22)],
      colour: _solid(0xFFFFFF, hold: 0.8),
    ),
    // It breaks.
    Emitter(
      shape: EmitterShape.box,
      width: 0.6,
      height: 0.3,
      offsetX: 0.1,
      offsetY: 0.3,
      burst: 26,
      burstAt: 0.5,
      lifeMin: 0.35,
      lifeMax: 0.55,
      speedMin: 1.5,
      speedMax: 4.2,
      direction: 70,
      spread: 110,
      gravity: -8,
      sprite: SpriteShape.drop,
      size: [Key(0, 0.07), Key(1, 0.04)],
      sizeJitter: 0.4,
      colour: _solid(0xFFFFFF, hold: 0.85),
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 1.2,
      offsetX: 0.2,
      offsetY: 0.05,
      burst: 8,
      burstAt: 0.52,
      lifeMin: 0.4,
      lifeMax: 0.55,
      speedMin: 0.3,
      speedMax: 1,
      direction: 90,
      spread: 120,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.14), Key(1, 0.3)],
      colour: _solid(0xD8D8E0, hold: 0.4),
    ),
  ],
  aim: 0,
);

// ---- On the one it is done to ----

/// A wall of water comes straight down and bursts along the ground.
final waterFall = _attack(
  'water_fall',
  1337,
  3.4,
  16,
  16,
  'feet',
  pivotY: 0.8,
  [
    Emitter(
      shape: EmitterShape.box,
      width: 1.3,
      height: 0.2,
      offsetY: 1.85,
      burst: 8,
      rate: 90,
      emitFor: 0.55,
      lifeMin: 0.3,
      lifeMax: 0.34,
      speedMin: 6.2,
      speedMax: 7,
      direction: 270,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.5), Key(1, 0.4)],
      colour: _solid(0xFFFFFF, hold: 0.9),
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 1.2,
      height: 0.2,
      offsetY: 1.85,
      burst: 3,
      rate: 26,
      emitFor: 0.55,
      lifeMin: 0.3,
      lifeMax: 0.34,
      speedMin: 6.2,
      speedMax: 7,
      direction: 270,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.2), Key(1, 0.26)],
      colour: _solid(0xC0C0CC, hold: 0.9),
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 1.0,
      offsetY: 0.1,
      rate: 70,
      emitFor: 0.7,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 1.5,
      speedMax: 3,
      direction: 90,
      spread: 110,
      gravity: -8,
      sprite: SpriteShape.drop,
      size: [Key(0, 0.07), Key(1, 0.04)],
      colour: _solid(0xFFFFFF, hold: 0.85),
    ),
  ],
);

/// Water going round and in (a loop).
final whirlpool = _attack('whirlpool', 1313, 2.4, 16, 16, 'feet', pivotY: 0.7, [
  Emitter(
    rate: 44,
    lifeMin: 0.8,
    lifeMax: 1.0,
    speedMin: 0.2,
    speedMax: 0.5,
    direction: 90,
    swirl: 1.0,
    swirlEnd: 0.12,
    swirlHz: 1.25,
    swirlTilt: 0.32,
    sprite: SpriteShape.drop,
    size: [Key(0, 0.09), Key(1, 0.04)],
    trail: 3,
    trailGap: 0.035,
    colour: [Key(0, 0x00FFFFFF), Key(0.15, 0xFFFFFFFF), Key(1, 0xFFC8C8D0)],
  ),
  Emitter(
    rate: 12,
    lifeMin: 0.9,
    lifeMax: 1.0,
    speedMin: 0.1,
    speedMax: 0.3,
    direction: 90,
    swirl: 0.8,
    swirlEnd: 0.2,
    swirlHz: 1.25,
    swirlTilt: 0.32,
    sprite: SpriteShape.crest,
    size: [Key(0, 0.18), Key(1, 0.08)],
    colour: [Key(0, 0x00D8D8E0), Key(0.2, 0xFFD8D8E0), Key(1, 0xFFB0B0C0)],
  ),
], loop: true);

/// Roots out of the ground, curling in and up.
final rootsUp = _attack('roots_up', 1314, 2.4, 17, 16, 'feet', pivotY: 0.86, [
  for (final (i, x, lean) in const [
    (0, -0.75, 1.0),
    (1, -0.35, 0.5),
    (2, 0.05, -0.3),
    (3, 0.42, -0.6),
    (4, 0.8, -1.0),
  ])
    for (var k = 0; k < 4; k++)
      () {
        // (A root is four links, one after the other, thinner upwards.)
        double px(int n) => x + lean * 0.16 * n * n * 0.5;
        double py(int n) => 0.3 * n - 0.02 * n * n;
        final at = 0.04 * i + 0.07 * k;
        final dx = px(k + 1) - px(k), dy = py(k + 1) - py(k);
        return _blade(
          (px(k) + px(k + 1)) / 2,
          (py(k) + py(k + 1)) / 2,
          math.atan2(dy, dx) * 180 / math.pi,
          math.sqrt(dx * dx + dy * dy) * 1.5,
          0.15 - 0.028 * k,
          at,
          1.05 - at,
          0xFFFFFF,
          hold: 0.8,
        );
      }(),
  Emitter(
    shape: EmitterShape.box,
    width: 1.7,
    burst: 14,
    lifeMin: 0.3,
    lifeMax: 0.5,
    speedMin: 1.2,
    speedMax: 2.8,
    direction: 90,
    spread: 70,
    gravity: -8,
    sprite: SpriteShape.rock,
    size: [Key(0, 0.05)],
    sizeJitter: 0.4,
    spinMin: 200,
    spinMax: 400,
    colour: _solid(0xB0B0B0, hold: 0.85),
  ),
]);

/// Thorns standing up out of the ground in a ring.
final thornRing = _attack(
  'thorn_ring',
  1315,
  2.4,
  21,
  12,
  'feet',
  pivotY: 0.78,
  [
    for (var i = 0; i < 11; i++)
      () {
        final a = i * 2 * math.pi / 11 + 0.3;
        final x = 0.95 * math.cos(a), y = 0.26 * math.sin(a);
        final at = 0.03 * ((i * 4) % 11);
        return _put(
          SpriteShape.shard,
          x,
          y + 0.12,
          at,
          1.7 - at,
          [
            Key(0, 0.02),
            Key(0.08, 0.24 - 0.06 * math.sin(a)),
            Key(0.85, 0.22 - 0.06 * math.sin(a)),
            Key(1, 0.05),
          ],
          _solid(0xFFFFFF, hold: 0.85),
          dir: 90 - 24 * math.cos(a),
        );
      }(),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.95,
      flatten: 0.28,
      burst: 16,
      lifeMin: 0.3,
      lifeMax: 0.45,
      speedMin: 0.8,
      speedMax: 2,
      direction: 90,
      spread: 50,
      gravity: -7,
      size: [Key(0, 0.04)],
      colour: _solid(0xB8B8B8, hold: 0.85),
    ),
  ],
);

/// Rocks coming down from above, and the dust they raise.
final rockFall = _attack('rock_fall', 1316, 2.8, 16, 16, 'feet', pivotY: 0.86, [
  for (final (at, n) in const [(0.0, 3), (0.12, 2), (0.24, 3)])
    Emitter(
      shape: EmitterShape.box,
      width: 1.3,
      offsetY: 1.75,
      burst: n,
      burstAt: at,
      lifeMin: 0.34,
      lifeMax: 0.36,
      speedMin: 3.3,
      speedMax: 3.7,
      direction: 270,
      spread: 8,
      gravity: -9,
      sprite: SpriteShape.rock,
      size: [Key(0, 0.22), Key(0.9, 0.22), Key(1, 0.1)],
      sizeJitter: 0.35,
      spinMin: 120,
      spinMax: 360,
      colour: _aWhite,
    ),
  for (final at in const [0.32, 0.45, 0.58])
    Emitter(
      shape: EmitterShape.box,
      width: 1.4,
      offsetY: 0.08,
      burst: 5,
      burstAt: at,
      lifeMin: 0.4,
      lifeMax: 0.55,
      speedMin: 0.3,
      speedMax: 1.2,
      direction: 90,
      spread: 140,
      drag: 2,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.1), Key(1, 0.3)],
      colour: _solid(0xA8A8A8, hold: 0.35),
    ),
  Emitter(
    shape: EmitterShape.box,
    width: 1.3,
    offsetY: 0.1,
    burst: 14,
    burstAt: 0.34,
    lifeMin: 0.3,
    lifeMax: 0.45,
    speedMin: 1.5,
    speedMax: 3.4,
    direction: 90,
    spread: 100,
    gravity: -9,
    sprite: SpriteShape.rock,
    size: [Key(0, 0.055)],
    sizeJitter: 0.4,
    spinMin: 200,
    spinMax: 500,
    colour: _solid(0xD0D0D0, hold: 0.85),
  ),
]);

/// An eye opens, looks, and shuts.
final eyeOpen = _attack('eye_open', 1317, 1.6, 19, 14, 'head', [
  // (Slit, half open, open, half, slit: a lid over each.)
  for (final (at, life, high, iris) in const [
    (0.0, 0.1, 0.07, 0.0),
    (0.1, 0.1, 0.26, 0.1),
    (0.2, 0.9, 0.52, 0.2),
    (1.1, 0.1, 0.26, 0.1),
    (1.2, 0.12, 0.07, 0.0),
  ]) ...[
    _oval(0, 0, 0, 1.15, high, at, life, _aWhite),
    if (iris > 0) ...[
      _put(SpriteShape.dot, 0, 0, at, life, [Key(0, iris)], _aPale),
      _put(
        SpriteShape.ring,
        0,
        0,
        at,
        life,
        [Key(0, iris)],
        const [Key(0, 0xFF707078)],
      ),
      // (Its pupil, upright like a goat's turned over.)
      _oval(0, 0, 90, iris * 1.7, iris * 0.5, at, life, const [
        Key(0, 0xFF101014),
      ], own: true),
    ],
  ],
  _put(SpriteShape.dot, -0.09, 0.09, 0.2, 0.9, [Key(0, 0.035)], _aWhite),
]);

/// Two pincers shut on what is between them.
final pincerSnap = _attack('pincer_snap', 1318, 2.0, 10, 24, 'chest', [
  for (final s in const [-1.0, 1.0]) ...[
    for (final up in const [-1.0, 1.0]) ...[
      // Closing.
      _put(
        SpriteShape.crest,
        s * 0.78,
        up * 0.13,
        0,
        0.12,
        const [Key(0, 0.36)],
        _aWhite,
        dir: s > 0 ? 180 - up * 14 : up * 14,
        speed: 4.6,
      ),
      // Shut.
      _put(
        SpriteShape.crest,
        s * 0.23,
        up * 0.07,
        0.12,
        0.26,
        const [Key(0, 0.36), Key(0.7, 0.36), Key(1, 0.24)],
        _solid(0xFFFFFF, hold: 0.8),
        dir: s > 0 ? 180 - up * 14 : up * 14,
      ),
    ],
  ],
  _put(SpriteShape.star, 0, 0, 0.12, 0.16, const [
    Key(0, 0.5),
    Key(1, 0.1),
  ], _aWhite),
  Emitter(
    burst: 10,
    burstAt: 0.12,
    lifeMin: 0.16,
    lifeMax: 0.26,
    speedMin: 2.5,
    speedMax: 5,
    outward: true,
    drag: 4,
    sprite: SpriteShape.streak,
    size: [Key(0, 0.26), Key(1, 0.08)],
    colour: _solid(0xE0E0E0, hold: 0.6),
  ),
]);

/// A hand seen from its side ([s] -1: the left one, reaching right): a
/// palm, four fingers of two joints and a thumb, [curl] 0 open to 1 shut.
List<Emitter> _hand(double s, double x, double at, double life, double curl) {
  Emitter bone(double x0, double y0, double dir, double len, double wide) {
    final r = dir * math.pi / 180;
    return _blade(
      s * -(x0 + len / 2 * math.cos(r)),
      y0 + len / 2 * math.sin(r),
      s < 0 ? dir : 180 - dir,
      len * 1.2,
      wide,
      at,
      life,
      0xFFFFFF,
      hold: 0.92,
    );
  }

  return [
    _oval(s * -x, 0, 90, 0.56, 0.36, at, life, _solid(0xFFFFFF, hold: 0.92)),
    for (final (i, y) in const [0.24, 0.09, -0.06, -0.2].indexed)
      ...() {
        final d1 = y * 90 * (1 - curl) - 18 * curl;
        final d2 = d1 - 75 * curl - 8;
        final r = d1 * math.pi / 180, len = i == 1 ? 0.36 : 0.3;
        final x0 = x + 0.12, x1 = x0 + len * math.cos(r);
        final y1 = y + len * math.sin(r);
        return [bone(x0, y, d1, len, 0.1), bone(x1, y1, d2, 0.28, 0.08)];
      }(),
    bone(x + 0.02, -0.2, -62 + 30 * curl, 0.3, 0.1),
  ];
}

/// Two hands out of nowhere reach in and close their fingers on it.
final handsGrab = _attack('hands_grab', 1319, 2.6, 16, 16, 'chest', [
  for (final s in const [-1.0, 1.0]) ...[
    ..._hand(s, -0.95, 0, 0.14, 0),
    ..._hand(s, -0.68, 0.14, 0.82, 1),
  ],
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.5,
    rate: 18,
    emitFor: 0.8,
    lifeMin: 0.3,
    lifeMax: 0.5,
    speedMin: 0.2,
    speedMax: 0.6,
    direction: 90,
    spread: 40,
    sprite: SpriteShape.puff,
    size: [Key(0, 0.06), Key(1, 0.14)],
    colour: _solid(0x909098, hold: 0.3),
  ),
]);

/// A fat tongue drawn up across it, and what it leaves.
final tongueLick = _attack('tongue_lick', 1320, 2.0, 14, 18, 'chest', [
  for (final (w, c) in const [(0.2, 0xFFFFFF), (0.07, 0xB0B0B8)])
    Emitter(
      burst: 3,
      rate: 240,
      emitFor: 0.2,
      orbit: 1.5,
      orbitHz: 0.62,
      offsetX: -0.25,
      offsetY: -0.62,
      lifeMin: 0.3,
      lifeMax: 0.34,
      size: [Key(0, w * 0.6), Key(0.2, w), Key(0.7, w * 0.9), Key(1, w * 0.3)],
      colour: _solid(c, hold: 0.9),
    ),
  Emitter(
    shape: EmitterShape.box,
    width: 0.5,
    height: 0.9,
    rate: 26,
    emitFor: 0.45,
    lifeMin: 0.35,
    lifeMax: 0.5,
    speedMin: 0.1,
    speedMax: 0.5,
    direction: 270,
    gravity: -5,
    sprite: SpriteShape.drop,
    size: [Key(0, 0.055), Key(1, 0.035)],
    colour: _solid(0xE8E8F0, hold: 0.85),
  ),
]);

/// A sun: its disc swells, its rays turn out, it sinks away.
final sunDisc = _attack('sun_disc', 1321, 2.4, 24, 12, 'head', [
  _put(
    SpriteShape.dot,
    0,
    0,
    0,
    2.0,
    const [Key(0, 0.05), Key(0.15, 0.36), Key(0.8, 0.38), Key(1, 0.1)],
    const [Key(0, 0xFFFFE060), Key(0.8, 0xFFFFC030), Key(1, 0x00FF9020)],
  ),
  _put(
    SpriteShape.dot,
    0,
    0,
    0.1,
    1.8,
    const [Key(0, 0.05), Key(0.15, 0.22), Key(0.8, 0.24), Key(1, 0.05)],
    const [Key(0, 0xFFFFFFE0), Key(0.85, 0xFFFFF0A0), Key(1, 0x00FFE080)],
  ),
  for (var i = 0; i < 12; i++)
    _put(
      SpriteShape.shard,
      0.56 * math.cos(i * math.pi / 6),
      0.56 * math.sin(i * math.pi / 6),
      0.2 + 0.02 * (i % 4),
      1.6,
      [
        Key(0, 0.02),
        Key(0.15, i.isEven ? 0.22 : 0.14),
        Key(0.5, i.isEven ? 0.15 : 0.22),
        Key(0.85, i.isEven ? 0.22 : 0.14),
        Key(1, 0.02),
      ],
      const [Key(0, 0xFFFFD040), Key(0.85, 0xFFFF9820), Key(1, 0x00FF7010)],
      dir: i * 30.0,
      speed: 0.12,
    ),
]);

/// A thin moon, and cold motes coming down from it.
final moonCrescent = _attack('moon_crescent', 1322, 2.2, 22, 12, 'head', [
  _put(
    SpriteShape.crest,
    0,
    0.45,
    0,
    1.8,
    const [Key(0, 0.1), Key(0.15, 0.42), Key(0.85, 0.42), Key(1, 0.2)],
    _solid(0xFFFFFF, hold: 0.85),
    dir: 135,
  ),
  Emitter(
    shape: EmitterShape.box,
    width: 1.0,
    height: 0.3,
    offsetY: 0.4,
    rate: 14,
    emitFor: 1.3,
    lifeMin: 0.6,
    lifeMax: 0.9,
    speedMin: 0.6,
    speedMax: 1.1,
    direction: 270,
    spread: 20,
    sprite: SpriteShape.star,
    size: [Key(0, 0.03), Key(0.3, 0.12), Key(1, 0.02)],
    twinkle: 0.5,
    twinkleHz: 5,
    colour: _solid(0xE8E8F8, hold: 0.8),
  ),
]);

/// A cloud gathers and rains.
final rainCloud = _attack(
  'rain_cloud',
  1323,
  3.0,
  24,
  12,
  'head',
  pivotY: 0.3,
  [
    Emitter(
      shape: EmitterShape.box,
      width: 1.5,
      height: 0.16,
      offsetY: -0.25,
      rate: 60,
      emitFor: 1.55,
      lifeMin: 0.28,
      lifeMax: 0.36,
      speedMin: 4.5,
      speedMax: 5.5,
      direction: 262,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.24), Key(1, 0.18)],
      colour: _solid(0xE0E0F0, hold: 0.8),
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 1.5,
      height: 0.2,
      burst: 11,
      lifeMin: 1.9,
      lifeMax: 2.0,
      speedMin: 0.02,
      speedMax: 0.08,
      direction: 0,
      spread: 360,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.05), Key(0.12, 0.34), Key(0.85, 0.36), Key(1, 0.24)],
      sizeJitter: 0.25,
      colour: _solid(0xB8B8C4, hold: 0.85),
    ),
  ],
);

/// Panes, one after the other, that stand as a wall.
final wallPanes = _attack('wall_panes', 1324, 2.0, 17, 14, 'chest', [
  for (var r = 0; r < 3; r++)
    for (var c = 0; c < 3; c++)
      () {
        final x = (c - 1) * 0.42 + (r.isOdd ? 0.21 : 0) - 0.1;
        final y = (r - 1) * 0.37;
        final at = 0.04 * (r * 3 + c);
        return _put(SpriteShape.hex, x, y, at, 1.2 - at, const [
          Key(0, 0.04),
          Key(0.1, 0.26),
          Key(0.9, 0.24),
          Key(1, 0.2),
        ], _solid(0xFFFFFF, hold: 0.8));
      }(),
  _blade(-0.1, 0.05, 55, 1.5, 0.07, 0.5, 0.3, 0xFFFFFF, hold: 0.5),
]);

/// A curtain of thin light hanging down.
final veilCurtain = _attack('veil_curtain', 1325, 2.2, 20, 14, 'chest', [
  Emitter(
    shape: EmitterShape.box,
    width: 1.6,
    offsetY: 0.6,
    burst: 5,
    rate: 46,
    emitFor: 0.95,
    lifeMin: 0.5,
    lifeMax: 0.7,
    speedMin: 1.6,
    speedMax: 2.4,
    direction: 270,
    sprite: SpriteShape.streak,
    size: [Key(0, 0.4), Key(1, 0.25)],
    twinkle: 0.4,
    twinkleHz: 7,
    colour: _solid(0xFFFFFF, hold: 0.6),
  ),
  Emitter(
    shape: EmitterShape.box,
    width: 1.5,
    height: 1.4,
    rate: 12,
    emitFor: 1.0,
    lifeMin: 0.3,
    lifeMax: 0.5,
    sprite: SpriteShape.star,
    size: [Key(0, 0.02), Key(0.4, 0.13), Key(1, 0.02)],
    colour: _aWhite,
  ),
]);

/// A mark closing on a spot: rings and four ticks.
final aimMark = _attack('aim_mark', 1326, 2.0, 14, 16, 'chest', [
  _put(SpriteShape.ring, 0, 0, 0, 0.45, const [
    Key(0, 0.7),
    Key(1, 0.28),
  ], _aWhite),
  _put(SpriteShape.ring, 0, 0, 0.45, 0.4, const [
    Key(0, 0.28),
    Key(0.8, 0.28),
    Key(1, 0.2),
  ], _solid(0xFFFFFF, hold: 0.8)),
  for (var i = 0; i < 4; i++) ...[
    _oval(
      0.72 * math.cos(i * math.pi / 2),
      0.72 * math.sin(i * math.pi / 2),
      i * 90 + 180,
      0.26,
      0.07,
      0,
      0.45,
      _aWhite,
      speed: 0.75,
    ),
    _blade(
      0.38 * math.cos(i * math.pi / 2),
      0.38 * math.sin(i * math.pi / 2),
      i * 90.0,
      0.26,
      0.07,
      0.45,
      0.4,
      0xFFFFFF,
      hold: 0.8,
    ),
  ],
  _put(SpriteShape.dot, 0, 0, 0.45, 0.4, const [
    Key(0, 0.09),
    Key(0.3, 0.04),
    Key(0.6, 0.08),
    Key(1, 0.02),
  ], _aWhite),
]);

/// Jagged lines thrown out all round: a scream.
final screamLines = _attack('scream_lines', 1327, 2.6, 10, 20, 'mouth', [
  for (final (at, n, turn) in const [(0.0, 12, 0.0), (0.16, 12, 15.0)])
    for (var i = 0; i < n; i++)
      _put(
        SpriteShape.zap,
        0.2 * math.cos((i * 360 / n + turn) * math.pi / 180),
        0.2 * math.sin((i * 360 / n + turn) * math.pi / 180),
        at,
        0.34,
        const [Key(0, 0.22), Key(1, 0.36)],
        _solid(0xFFFFFF, hold: 0.7),
        dir: i * 360 / n + turn,
        speed: 2.6,
      ),
  _put(SpriteShape.ring, 0, 0, 0, 0.3, const [
    Key(0, 0.1),
    Key(1, 0.5),
  ], _solid(0xD0D0D0, hold: 0.6)),
]);

/// Arrows going round after each other.
final loopArrows = _attack('loop_arrows', 1328, 1.8, 15, 14, 'head', [
  for (var i = 0; i < 3; i++)
    for (var k = 0; k < 8; k++)
      () {
        // (Each arrow hops an eighth of the way round at a time.)
        final a = (i * 120 - k * 45) * math.pi / 180;
        return _put(
          SpriteShape.bigArrow,
          0.56 * math.cos(a),
          0.56 * math.sin(a),
          k * 0.13,
          0.13,
          const [Key(0, 0.19)],
          _aWhite,
          dir: i * 120 - k * 45 - 90,
          speed: 0.4,
        );
      }(),
  _put(SpriteShape.ring, 0, 0, 0, 1.04, const [
    Key(0, 0.3),
    Key(1, 0.34),
  ], _solid(0x9898A0, hold: 0.85)),
]);

/// Motes drawn in from all round to one bright point.
final gatherIn = _attack('gather_in', 1329, 2.0, 16, 16, 'chest', [
  Emitter(
    burst: 6,
    rate: 60,
    emitFor: 0.6,
    lifeMin: 0.35,
    lifeMax: 0.45,
    swirl: 0.9,
    swirlEnd: 0.04,
    swirlHz: 0.6,
    swirlTilt: 1,
    size: [Key(0, 0.03), Key(1, 0.06)],
    trail: 3,
    trailGap: 0.03,
    colour: [Key(0, 0x00FFFFFF), Key(0.2, 0xFFFFFFFF), Key(1, 0xFFFFFFFF)],
  ),
  _put(SpriteShape.dot, 0, 0, 0, 0.85, const [
    Key(0, 0.02),
    Key(0.8, 0.16),
    Key(1, 0.3),
  ], _solid(0xFFFFFF, hold: 0.8)),
  _put(SpriteShape.star, 0, 0, 0.7, 0.25, const [
    Key(0, 0.2),
    Key(0.4, 0.7),
    Key(1, 0.1),
  ], _solid(0xFFFFFF, hold: 0.6)),
]);

/// A mouth's print.
final kissMark = _attack('kiss_mark', 1330, 1.2, 14, 14, 'head', [
  for (final (x, y, dir, len, w) in const [
    (-0.16, 0.07, 18.0, 0.36, 0.13),
    (0.16, 0.07, -18.0, 0.36, 0.13),
    (0.0, -0.08, 0.0, 0.5, 0.15),
  ])
    _put(
      SpriteShape.dot,
      x,
      y,
      0,
      0.95,
      [Key(0, w * 0.2), Key(0.1, w * 0.62), Key(0.2, w / 2), Key(1, w / 2)],
      _solid(0xFFFFFF, hold: 0.8),
      dir: dir,
      speed: 0.01,
      stretch: (len / w - 1) / 0.01,
    ),
  _oval(0, 0.01, 0, 0.42, 0.025, 0.1, 0.8, const [
    Key(0, 0xFF303034),
    Key(0.8, 0xFF303034),
    Key(1, 0x00303034),
  ], own: true),
  Emitter(
    burst: 6,
    burstAt: 0.1,
    lifeMin: 0.4,
    lifeMax: 0.6,
    speedMin: 0.5,
    speedMax: 1.2,
    outward: true,
    drag: 2,
    sprite: SpriteShape.star,
    size: [Key(0, 0.09), Key(1, 0.02)],
    colour: _aWhite,
  ),
]);

/// A rough shape of something standing, built up out of blocks.
final doubleShade = _attack(
  'double_shade',
  1331,
  2.0,
  17,
  14,
  'feet',
  pivotY: 0.86,
  [
    for (final (at, y, wide, n) in const [
      (0.0, 0.18, 0.8, 8),
      (0.12, 0.5, 0.7, 8),
      (0.24, 0.82, 0.55, 6),
      (0.36, 1.1, 0.35, 4),
    ])
      Emitter(
        shape: EmitterShape.box,
        width: wide,
        height: 0.24,
        offsetY: y,
        burst: n,
        burstAt: at,
        lifeMin: 1.15 - at,
        lifeMax: 1.15 - at,
        speedMin: 0.01,
        speedMax: 0.03,
        sprite: SpriteShape.hex,
        size: [Key(0, 0.03), Key(0.12, 0.17), Key(0.85, 0.16), Key(1, 0.06)],
        sizeJitter: 0.25,
        colour: _solid(0xD8D8E0, hold: 0.85),
      ),
  ],
);

// ---- Left on the ground (seen from above, laid flat) ----

/// Beats: for each a ring runs out along the ground.
final drumRings = _attack('drum_rings', 1332, 2.8, 15, 16, 'feet', [
  for (final at in const [0.0, 0.25, 0.5]) ...[
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.2,
      burst: 40,
      burstAt: at,
      lifeMin: 0.4,
      lifeMax: 0.4,
      speedMin: 2.4,
      speedMax: 2.4,
      outward: true,
      size: [Key(0, 0.07), Key(1, 0.03)],
      colour: _solid(0xFFFFFF, hold: 0.7),
    ),
    _put(SpriteShape.ring, 0, 0, at, 0.2, const [
      Key(0, 0.05),
      Key(1, 0.3),
    ], _solid(0xD0D0D0, hold: 0.5)),
  ],
], flat: true);

/// Cracks run out from a middle, stay, and fade.
final crackGround = _attack('crack_ground', 1333, 2.4, 19, 10, 'feet', [
  for (var i = 0; i < 7; i++)
    for (var k = 0; k < 3; k++)
      () {
        final a = i * 2 * math.pi / 7 + 0.3 * math.sin(i * 2.3);
        (double, double) at(int n) {
          final r = 0.05 + 0.3 * n + 0.04 * math.sin(i * 1.7 + n);
          final b =
              a + (n == 0 ? 0 : (n.isOdd ? 0.2 : -0.14) * (i.isEven ? 1 : -1));
          return (r * math.cos(b), r * math.sin(b));
        }

        final (x0, y0) = at(k);
        final (x1, y1) = at(k + 1);
        return _blade(
          (x0 + x1) / 2,
          (y0 + y1) / 2,
          math.atan2(y1 - y0, x1 - x0) * 180 / math.pi,
          math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0)) * 1.25,
          0.09 - 0.022 * k,
          0.04 * k,
          1.9 - 0.04 * k,
          0xFFFFFF,
          hold: 0.8,
        );
      }(),
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.7,
    burst: 12,
    lifeMin: 1.6,
    lifeMax: 1.9,
    speedMin: 0.05,
    speedMax: 0.3,
    outward: true,
    drag: 4,
    sprite: SpriteShape.rock,
    size: [Key(0, 0.05)],
    sizeJitter: 0.4,
    colour: _solid(0xB0B0B0, hold: 0.8),
  ),
], flat: true);

/// A burnt patch with embers dying in it.
final scorchGround = _attack(
  'scorch_ground',
  1334,
  2.2,
  20,
  10,
  'feet',
  [
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.5,
      burst: 16,
      lifeMin: 1.8,
      lifeMax: 1.95,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.1), Key(0.08, 0.3), Key(1, 0.3)],
      sizeJitter: 0.3,
      colour: const [
        Key(0, 0xFF241C18),
        Key(0.75, 0xFF241C18),
        Key(1, 0x00241C18),
      ],
      ownColour: true,
    ),
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.6,
      burst: 22,
      rate: 8,
      emitFor: 1,
      lifeMin: 0.5,
      lifeMax: 0.9,
      size: [Key(0, 0.045), Key(1, 0.02)],
      twinkle: 0.6,
      twinkleHz: 6,
      colour: const [
        Key(0, 0xFFFFE070),
        Key(0.5, 0xFFFF8020),
        Key(1, 0x00C03010),
      ],
    ),
  ],
  flat: true,
  edge: 0,
);

/// A puddle spreads, lies and dries.
final puddleGround = _attack('puddle_ground', 1335, 2.2, 20, 10, 'feet', [
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.42,
    burst: 12,
    lifeMin: 1.9,
    lifeMax: 1.95,
    size: [Key(0, 0.06), Key(0.12, 0.3), Key(0.8, 0.3), Key(1, 0.18)],
    sizeJitter: 0.35,
    colour: _solid(0xD8D8E0, hold: 0.8),
  ),
  for (final (x, y, len) in const [(-0.22, 0.2, 0.36), (0.16, -0.14, 0.26)])
    _blade(x, y, 20, len, 0.06, 0.2, 1.6, 0xFFFFFF, hold: 0.8),
  Emitter(
    shape: EmitterShape.ring,
    radius: 0.25,
    burst: 12,
    lifeMin: 0.3,
    lifeMax: 0.4,
    speedMin: 1.2,
    speedMax: 2.2,
    outward: true,
    drag: 3,
    sprite: SpriteShape.drop,
    size: [Key(0, 0.06), Key(1, 0.03)],
    colour: _solid(0xFFFFFF, hold: 0.8),
  ),
], flat: true);

/// Frost grows out in needles from a spot.
final frostGround = _attack('frost_ground', 1336, 2.2, 20, 10, 'feet', [
  for (var i = 0; i < 16; i++)
    () {
      final a = i * 360 / 16 + (i.isEven ? 0 : 7);
      final far = i.isEven ? 0.3 : 0.2;
      return _put(
        SpriteShape.shard,
        far * math.cos(a * math.pi / 180),
        far * math.sin(a * math.pi / 180),
        0.02 * (i % 5),
        1.85,
        [
          Key(0, 0.03),
          Key(0.12, i.isEven ? 0.32 : 0.22),
          Key(0.8, i.isEven ? 0.32 : 0.22),
          Key(1, 0.1),
        ],
        _solid(0xFFFFFF, hold: 0.8),
        dir: a,
        speed: 0.02,
      );
    }(),
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.75,
    rate: 9,
    emitFor: 1.4,
    lifeMin: 0.3,
    lifeMax: 0.5,
    sprite: SpriteShape.star,
    size: [Key(0, 0.02), Key(0.4, 0.1), Key(1, 0.02)],
    colour: _aWhite,
  ),
], flat: true);
// ---- More of them ----

const _thin = [Key(0, 0xC8FFFFFF), Key(0.6, 0xA0FFFFFF), Key(1, 0x00FFFFFF)];

/// Sound: arc after arc out of the mouth, widening as they go, thin enough
/// to see through.
final soundWaves = _attack(
  'sound_waves',
  1340,
  3.2,
  16,
  18,
  'mouth',
  pivotX: 0.08,
  [
    for (final at in const [0.0, 0.13, 0.26, 0.39])
      for (var i = -7; i <= 7; i++)
        _put(
          SpriteShape.dot,
          0,
          0,
          at,
          0.5,
          const [Key(0, 0.02), Key(1, 0.05)],
          _thin,
          dir: i * 6.5,
          speed: 5.4,
        ),
  ],
  aim: 0,
);

/// Spores: soft specks let go overhead that sway down and settle.
final sporesDrift = _attack('spores_drift', 1341, 2.4, 20, 12, 'head', [
  for (final (sprite, n, size) in const [
    (SpriteShape.puff, 26, 0.09),
    (SpriteShape.dot, 40, 0.03),
  ])
    Emitter(
      shape: EmitterShape.box,
      width: 1.5,
      height: 0.5,
      offsetY: 0.6,
      burst: 6,
      rate: n.toDouble(),
      emitFor: 0.9,
      lifeMin: 0.7,
      lifeMax: 1.1,
      speedMin: 0.5,
      speedMax: 1.0,
      direction: 270,
      spread: 50,
      drag: 0.6,
      sprite: sprite,
      size: [Key(0, size * 0.6), Key(0.3, size), Key(1, size * 0.7)],
      sizeJitter: 0.4,
      colour: const [
        Key(0, 0x90FFFFFF),
        Key(0.2, 0xD0FFFFFF),
        Key(0.7, 0xB0FFFFFF),
        Key(1, 0x00FFFFFF),
      ],
    ),
]);

/// A wall of dust rolling along the ground, low and thick.
final dustWall = _attack(
  'dust_wall',
  1342,
  3.6,
  18,
  14,
  'feet',
  pivotX: 0.5,
  pivotY: 0.78,
  [
    for (final (y, size, grey, rate) in const [
      (0.1, 0.3, 0xA8A8A8, 30.0),
      (0.3, 0.24, 0xD8D8D8, 24.0),
      (0.5, 0.16, 0xFFFFFF, 18.0),
    ])
      Emitter(
        shape: EmitterShape.box,
        width: 0.3,
        height: 0.2,
        offsetX: -1.4,
        offsetY: y,
        burst: 2,
        rate: rate,
        emitFor: 0.75,
        lifeMin: 0.5,
        lifeMax: 0.7,
        speedMin: 3.0,
        speedMax: 3.9,
        direction: 3,
        spread: 10,
        drag: 0.7,
        sprite: SpriteShape.billow,
        size: [Key(0, size * 0.5), Key(0.5, size), Key(1, size * 0.8)],
        sizeJitter: 0.3,
        spinMin: -120,
        spinMax: -240,
        colour: _solid(grey, hold: 0.65),
      ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.3,
      height: 0.4,
      offsetX: -1.3,
      offsetY: 0.2,
      rate: 30,
      emitFor: 0.75,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 3.6,
      speedMax: 4.6,
      direction: 8,
      spread: 14,
      sprite: SpriteShape.rock,
      size: [Key(0, 0.04)],
      sizeJitter: 0.5,
      spinMin: 300,
      spinMax: 600,
      colour: _solid(0x909090, hold: 0.8),
    ),
  ],
  aim: 0,
);

/// Single bubbles that swell where they are and burst, one after another.
final bubblePops = _attack('bubble_pops', 1343, 2.0, 17, 16, 'body', [
  for (final (i, x, y, r) in const [
    (0, -0.45, 0.2, 0.16),
    (1, 0.35, 0.4, 0.12),
    (2, 0.05, -0.25, 0.19),
    (3, -0.3, -0.4, 0.1),
    (4, 0.5, -0.1, 0.14),
    (5, -0.05, 0.45, 0.11),
    (6, 0.25, 0.05, 0.17),
  ]) ...[
    _put(SpriteShape.ring, x, y, i * 0.1, 0.24, [
      Key(0, r * 0.5),
      Key(0.8, r),
      Key(1, r * 1.15),
    ], _solid(0xFFFFFF, hold: 0.85)),
    _put(SpriteShape.dot, x - r * 0.35, y + r * 0.35, i * 0.1, 0.22, [
      Key(0, r * 0.16),
    ], _solid(0xFFFFFF, hold: 0.9)),
    // It bursts: a few drops thrown out.
    Emitter(
      offsetX: x,
      offsetY: y,
      burst: 7,
      burstAt: i * 0.1 + 0.23,
      lifeMin: 0.14,
      lifeMax: 0.22,
      speedMin: 1.2,
      speedMax: 2.2,
      spread: 360,
      sprite: SpriteShape.drop,
      size: [Key(0, 0.05), Key(1, 0.025)],
      colour: _solid(0xFFFFFF, hold: 0.8),
    ),
  ],
]);

/// A pillar of light down from the sky onto the spot: thin, then wide,
/// with a flare where it lands.
final lightPillar = _attack(
  'light_pillar',
  1344,
  4.2,
  15,
  16,
  'feet',
  pivotY: 0.8,
  [
    _oval(0, 1.55, 90, 3.0, 0.08, 0, 0.12, _aWhite),
    _blade(0, 1.55, 90, 3.0, 0.9, 0.1, 0.7, 0xC4C4CC, hold: 0.5),
    _blade(0, 1.55, 90, 3.0, 0.5, 0.1, 0.62, 0xFFFFFF, hold: 0.55),
    _put(SpriteShape.ring, 0, 0.05, 0.1, 0.5, const [
      Key(0, 0.2),
      Key(1, 0.6),
    ], _solid(0xFFFFFF, hold: 0.5)),
    Emitter(
      shape: EmitterShape.box,
      width: 0.8,
      height: 2.6,
      offsetY: 1.5,
      rate: 50,
      emitFor: 0.6,
      lifeMin: 0.25,
      lifeMax: 0.4,
      speedMin: 1.5,
      speedMax: 3,
      direction: 90,
      spread: 10,
      sprite: SpriteShape.star,
      size: [Key(0, 0.09), Key(1, 0.02)],
      colour: _aWhite,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.6,
      offsetY: 0.05,
      burst: 16,
      burstAt: 0.1,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 1.5,
      speedMax: 3.2,
      direction: 90,
      spread: 120,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.2), Key(1, 0.06)],
      colour: _solid(0xFFFFFF, hold: 0.6),
    ),
  ],
);

/// Lightning from left to right: a jagged line that flickers three times,
/// with forks off it.
final boltAcross = _attack(
  'bolt_across',
  1345,
  3.3,
  7,
  20,
  'mouth',
  pivotX: 0.06,
  [
    for (final (at, flip) in const [(0.0, 1.0), (0.12, -1.0), (0.24, 1.0)])
      for (var k = 0; k < 7; k++)
        () {
          double y(int n) =>
              n == 0 || n == 7 ? 0.0 : flip * (n.isEven ? 0.2 : -0.17);
          final x0 = 0.4 * k, x1 = 0.4 * (k + 1);
          final dy = y(k + 1) - y(k);
          return _oval(
            (x0 + x1) / 2,
            (y(k) + y(k + 1)) / 2,
            math.atan2(dy, 0.4) * 180 / math.pi,
            math.sqrt(0.4 * 0.4 + dy * dy) * 1.12,
            at == 0.12 ? 0.05 : 0.085,
            at,
            0.1,
            _aWhite,
          );
        }(),
    for (final (x, dir) in const [(0.9, 50.0), (1.7, -55.0), (2.3, 40.0)])
      _put(
        SpriteShape.zap,
        x,
        0,
        0.0,
        0.12,
        const [Key(0, 0.3)],
        _aPale,
        dir: dir,
        speed: 0.3,
      ),
    Emitter(
      shape: EmitterShape.box,
      width: 2.0,
      offsetX: 1.3,
      burst: 10,
      rate: 40,
      emitFor: 0.2,
      lifeMin: 0.1,
      lifeMax: 0.18,
      speedMin: 0.5,
      speedMax: 2,
      spread: 360,
      sprite: SpriteShape.star,
      size: [Key(0, 0.07), Key(1, 0.02)],
      colour: _aWhite,
    ),
  ],
  aim: 0,
);

/// Spikes of stone breaking up out of the ground one after another,
/// running from left to right.
final spikeRow = _attack(
  'spike_row',
  1346,
  3.6,
  15,
  16,
  'feet',
  pivotX: 0.2,
  pivotY: 0.82,
  [
    for (var i = 0; i < 5; i++) ...[
      // (A spike: a wide dark blade and a lit one on its side.)
      _blade(
        0.1 + 0.5 * i,
        0.25 + 0.05 * i,
        90 - 12 + 5.0 * (i % 3),
        0.6 + 0.14 * i,
        0.2 + 0.02 * i,
        0.09 * i,
        0.75 - 0.05 * i,
        0x989898,
        hold: 0.8,
      ),
      _blade(
        0.06 + 0.5 * i,
        0.25 + 0.05 * i,
        90 - 12 + 5.0 * (i % 3),
        0.5 + 0.12 * i,
        0.08,
        0.09 * i,
        0.75 - 0.05 * i,
        0xFFFFFF,
        hold: 0.8,
      ),
      Emitter(
        offsetX: 0.1 + 0.5 * i,
        offsetY: 0.05,
        burst: 6,
        burstAt: 0.09 * i,
        lifeMin: 0.25,
        lifeMax: 0.45,
        speedMin: 1.2,
        speedMax: 2.6,
        direction: 90,
        spread: 100,
        gravity: -8,
        sprite: SpriteShape.rock,
        size: [Key(0, 0.05)],
        sizeJitter: 0.4,
        spinMin: 200,
        spinMax: 500,
        colour: _solid(0xB0B0B0, hold: 0.85),
      ),
    ],
  ],
  aim: 0,
);

/// The 'Attacks' group, in the order it is shown.
final attackEffects = [
  soundWaves,
  sporesDrift,
  dustWall,
  bubblePops,
  lightPillar,
  boltAcross,
  spikeRow,
  flyEmber,
  flyOrb,
  flyRock,
  flyLeaf,
  flyNeedle,
  flyCrescent,
  flyBubbles,
  flyShards,
  flyBolt,
  beamStraight,
  sprayLow,
  waveCrash,
  waterFall,
  whirlpool,
  rootsUp,
  thornRing,
  rockFall,
  eyeOpen,
  pincerSnap,
  handsGrab,
  tongueLick,
  sunDisc,
  moonCrescent,
  rainCloud,
  wallPanes,
  veilCurtain,
  aimMark,
  screamLines,
  loopArrows,
  gatherIn,
  kissMark,
  doubleShade,
  drumRings,
  crackGround,
  scorchGround,
  puddleGround,
  frostGround,
];
