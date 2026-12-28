// Effects for monsters built of junkyard parts (monster_kit's junkyard
// ape and any like it), the 'Junkyard' group: sparks where metal is hit,
// dirty exhaust, steam from a split hose, black oil and its splats on the
// floor, bolts and washers flying out, rust dust as the heap comes down.
// Two or three of each. Made like the shooting effects (alpha blended in
// solid colours: they read on bright ground as well as at night). What
// the library already has is not made again (EXPORTS.md lists it).
part of 'shooting.dart';

const _nutLight = 0xD8DEE6, _nutDark = 0x7E848C;
const _oilBlack = 0x17120F, _oilBrown = 0x4A3420, _oilSheen = 0xE0A850;
const _rustLight = 0xE09858, _rustMid = 0xB0643A, _rustDark = 0x6E3A24;
const _rustPale = 0xF8D8A8;

/// Metal struck: a white snap with short blades, [n] long sparks thrown
/// back towards the hitter in a fan, embers that fall after them.
List<Emitter> _struck(double size, int n) => [
  Emitter(
    burst: 1,
    lifeMin: 0.12,
    lifeMax: 0.12,
    sprite: SpriteShape.star,
    size: [Key(0, 0.3 * size), Key(0.5, 0.5 * size), Key(1, 0.3 * size)],
    colour: const [
      Key(0, 0xFFFFD840),
      Key(0.6, 0xFFFF9820),
      Key(1, 0x00E05810),
    ],
  ),
  Emitter(
    burst: 1,
    lifeMin: 0.09,
    lifeMax: 0.09,
    size: [Key(0, 0.12 * size), Key(1, 0.2 * size)],
    colour: const [
      Key(0, 0xFFFFFFFF),
      Key(0.6, 0xFFFFF8D0),
      Key(1, 0x00FFE080),
    ],
  ),
  Emitter(
    shape: EmitterShape.ring,
    radius: 0.08 * size,
    burst: 6,
    outward: true,
    lifeMin: 0.1,
    lifeMax: 0.16,
    speedMin: 1.2 * size,
    speedMax: 2.4 * size,
    sprite: SpriteShape.shard,
    size: [Key(0, 0.2 * size), Key(1, 0.34 * size)],
    sizeJitter: 0.35,
    colour: _flame,
  ),
  for (final (share, colour) in const [
    (0.65, _spark),
    (0.35, [Key(0, 0xFFFFC040), Key(0.6, 0xFFE86818), Key(1, 0x00802008)]),
  ])
    Emitter(
      burst: (n * share).round(),
      lifeMin: 0.28,
      lifeMax: 0.55,
      speedMin: 3.4 * size,
      speedMax: 9.5 * size,
      direction: 180,
      spread: 130,
      gravity: -7,
      drag: 2.6,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.24 * size), Key(1, 0.07 * size)],
      sizeJitter: 0.3,
      colour: colour,
    ),
  // Embers: dark ones among them, chips off the paint.
  Emitter(
    burst: (n * 0.4).round(),
    lifeMin: 0.4,
    lifeMax: 0.65,
    speedMin: 1.6 * size,
    speedMax: 4.4 * size,
    direction: 150,
    spread: 150,
    gravity: -8,
    size: [Key(0, 0.045 * size), Key(1, 0.03 * size)],
    sizeJitter: 0.3,
    colour: const [
      Key(0, 0xFFFF9028),
      Key(0.5, 0xFF9C3410),
      Key(1, 0x00401408),
    ],
  ),
];

/// A weapon or a car striking the plates: sparks thrown back (`impact`).
final junkSparks = VfxEffect(
  name: 'junk_sparks',
  anchor: 'impact',
  frames: 13,
  fps: 24,
  blend: BlendMode.alpha,
  billboardMetres: 2.4,
  pivotX: 0.7,
  pivotY: 0.55,
  seed: 1101,
  aimDegrees: 180,
  emitters: _struck(0.8, 26),
);

/// The same from a blow that dents: twice as big, with a second crack and
/// scraps of plate flung off.
final junkSparksHeavy = VfxEffect(
  name: 'junk_sparks_heavy',
  anchor: 'impact',
  frames: 14,
  fps: 24,
  blend: BlendMode.alpha,
  billboardMetres: 4.0,
  pivotX: 0.62,
  pivotY: 0.55,
  seed: 1102,
  aimDegrees: 180,
  emitters: [
    ..._struck(1.35, 44),
    Emitter(
      burst: 7,
      lifeMin: 0.45,
      lifeMax: 0.65,
      speedMin: 2,
      speedMax: 4.6,
      direction: 140,
      spread: 120,
      gravity: -9,
      sprite: SpriteShape.rock,
      size: const [Key(0, 0.11), Key(1, 0.08)],
      sizeJitter: 0.4,
      colour: _solid(_nutDark),
      spinMin: 300,
      spinMax: 700,
    ),
    const Emitter(
      burst: 3,
      burstAt: 0.08,
      shape: EmitterShape.circle,
      radius: 0.35,
      lifeMin: 0.1,
      lifeMax: 0.16,
      sprite: SpriteShape.zap,
      size: [Key(0, 0.16), Key(1, 0.26)],
      colour: [Key(0, 0xFFE8F8FF), Key(0.6, 0xFF80C8FF), Key(1, 0x004080E0)],
    ),
  ],
);

/// Dirty smoke: near black at the pipe, brown grey as it thins.
const _soot = [
  Key(0, 0xF02C2624),
  Key(0.3, 0xE04A423E),
  Key(0.65, 0xA0746A60),
  Key(1, 0x00988C80),
];

/// A cough of [n] sooty lumps up out of a pipe at [at].
List<Emitter> _cough(double at, int n, double size, {double life = 0.9}) => [
  Emitter(
    burst: n,
    burstAt: at,
    lifeMin: life * 0.65,
    lifeMax: life,
    speedMin: 1.2 * size,
    speedMax: 3.4 * size,
    direction: 90,
    spread: 34,
    drag: 2.4,
    gravity: 0.5,
    sprite: SpriteShape.billow,
    size: [Key(0, 0.1 * size), Key(0.4, 0.28 * size), Key(1, 0.4 * size)],
    sizeJitter: 0.3,
    colour: _soot,
    spinMin: 20,
    spinMax: 70,
  ),
  // The hot lip of the pipe, and flecks of soot alight.
  Emitter(
    burst: 1,
    burstAt: at,
    lifeMin: 0.13,
    lifeMax: 0.13,
    speedMin: 0.8 * size,
    speedMax: 0.8 * size,
    direction: 90,
    sprite: SpriteShape.flame,
    size: [Key(0, 0.16 * size), Key(1, 0.24 * size)],
    colour: _flame,
  ),
  Emitter(
    burst: 4,
    burstAt: at,
    lifeMin: 0.3,
    lifeMax: 0.55,
    speedMin: 1.6 * size,
    speedMax: 3.6 * size,
    direction: 90,
    spread: 50,
    drag: 1.5,
    size: [Key(0, 0.035 * size), Key(1, 0.02 * size)],
    colour: const [
      Key(0, 0xFFFFE080),
      Key(0.6, 0xFFFF9028),
      Key(1, 0x00C04010),
    ],
  ),
];

/// One cough out of an exhaust stack (`exhaust`), up.
final exhaustPuff = VfxEffect(
  name: 'exhaust_puff',
  anchor: 'exhaust',
  frames: 15,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.4,
  pivotY: 0.86,
  seed: 1103,
  aimDegrees: 90,
  emitters: _cough(0, 7, 1.05),
);

/// Three coughs one after another, the last the biggest: an engine
/// catching, or a roar.
final exhaustBelch = VfxEffect(
  name: 'exhaust_belch',
  anchor: 'exhaust',
  frames: 28,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 4.0,
  pivotY: 0.88,
  seed: 1104,
  aimDegrees: 90,
  emitters: [
    ..._cough(0, 5, 1.0),
    ..._cough(0.25, 6, 1.3),
    ..._cough(0.6, 11, 1.85, life: 1.15),
  ],
);

/// The stack running (a loop): lumps climbing and leaning off.
const exhaustChug = VfxEffect(
  name: 'exhaust_chug',
  anchor: 'exhaust',
  frames: 24,
  fps: 16,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.8,
  pivotX: 0.4,
  pivotY: 0.9,
  seed: 1105,
  aimDegrees: 90,
  emitters: [
    Emitter(
      rate: 9.34,
      lifeMin: 1.0,
      lifeMax: 1.4,
      speedMin: 1.5,
      speedMax: 1.9,
      direction: 84,
      spread: 14,
      drag: 0.5,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.09), Key(0.4, 0.2), Key(1, 0.3)],
      sizeJitter: 0.25,
      colour: _soot,
      spinMin: 20,
      spinMax: 60,
    ),
    Emitter(
      rate: 5.34,
      lifeMin: 0.3,
      lifeMax: 0.6,
      speedMin: 1.6,
      speedMax: 2.6,
      direction: 88,
      spread: 26,
      size: [Key(0, 0.03), Key(1, 0.02)],
      colour: [Key(0, 0xFFFFE080), Key(0.6, 0xFFFF9028), Key(1, 0x00C04010)],
    ),
  ],
);

const _steamKeys = [
  Key(0, 0xF0FFFFFF),
  Key(0.35, 0xD8EEF4F8),
  Key(0.7, 0x90D0DAE2),
  Key(1, 0x00B8C4D0),
];

/// Steam forced out of a split along +x for [on] seconds (0: a loop's):
/// a hard white needle, the cloud it opens into, spat drops.
List<Emitter> _hiss(double size, double rate, {double on = 0}) => [
  if (on > 0)
    Emitter(
      burst: 5,
      lifeMin: 0.1,
      lifeMax: 0.18,
      speedMin: 4 * size,
      speedMax: 8 * size,
      spread: 24,
      direction: 0,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.2 * size), Key(1, 0.3 * size)],
      colour: const [Key(0, 0xFFFFFFFF), Key(1, 0x00D8E8F8)],
    ),
  Emitter(
    rate: rate,
    emitFor: on,
    offsetX: 0.05 * size,
    lifeMin: 0.35,
    lifeMax: 0.6,
    speedMin: 4.2 * size,
    speedMax: 5.6 * size,
    direction: 0,
    spread: 16,
    drag: 2.7,
    gravity: 0.9,
    sprite: SpriteShape.billow,
    size: [Key(0, 0.05 * size), Key(0.4, 0.18 * size), Key(1, 0.3 * size)],
    sizeJitter: 0.25,
    colour: _steamKeys,
    spinMin: 20,
    spinMax: 80,
  ),
  // Its shaded underside, so it shows against a bright sky.
  Emitter(
    rate: rate * 0.5,
    emitFor: on,
    offsetX: 0.05 * size,
    offsetY: -0.05 * size,
    lifeMin: 0.35,
    lifeMax: 0.55,
    speedMin: 3.6 * size,
    speedMax: 5 * size,
    direction: 354,
    spread: 14,
    drag: 2.7,
    gravity: 0.5,
    sprite: SpriteShape.puff,
    size: [Key(0, 0.04 * size), Key(1, 0.18 * size)],
    colour: const [
      Key(0, 0xD0707C8C),
      Key(0.6, 0x90788494),
      Key(1, 0x00808C9C),
    ],
  ),
  Emitter(
    rate: rate,
    emitFor: on,
    lifeMin: 0.09,
    lifeMax: 0.15,
    speedMin: 6 * size,
    speedMax: 8 * size,
    direction: 0,
    spread: 5,
    sprite: SpriteShape.streak,
    size: [Key(0, 0.22 * size), Key(1, 0.3 * size)],
    colour: const [
      Key(0, 0xFFFFFFFF),
      Key(0.7, 0xF0F0F8FF),
      Key(1, 0x00D8E8F8),
    ],
  ),
  Emitter(
    rate: rate * 0.5,
    emitFor: on,
    lifeMin: 0.3,
    lifeMax: 0.45,
    speedMin: 2 * size,
    speedMax: 4.4 * size,
    direction: 0,
    spread: 50,
    gravity: -8,
    size: [Key(0, 0.026 * size), Key(1, 0.018 * size)],
    colour: const [
      Key(0, 0xFF88B8D8),
      Key(0.7, 0xFF506C88),
      Key(1, 0x00506C88),
    ],
  ),
];

/// A hose splitting: one hard jet that dies away (`chest`, or the hose).
final steamBurst = VfxEffect(
  name: 'steam_burst',
  anchor: 'impact',
  frames: 18,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 3.0,
  pivotX: 0.12,
  pivotY: 0.56,
  seed: 1106,
  aimDegrees: 0,
  emitters: _hiss(1.1, 48, on: 0.42),
);

/// It goes on hissing (a loop), for as long as the hose is split.
final steamLeak = VfxEffect(
  name: 'steam_leak',
  anchor: 'impact',
  frames: 16,
  fps: 20,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.2,
  pivotX: 0.12,
  pivotY: 0.56,
  seed: 1107,
  aimDegrees: 0,
  emitters: _hiss(0.7, 30),
);

/// Three splits at once, up and to both sides: the boiler has had it.
final steamBlowout = VfxEffect(
  name: 'steam_blowout',
  anchor: 'impact',
  frames: 20,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 4.6,
  pivotY: 0.66,
  seed: 1108,
  emitters: [
    for (final (dir, size) in const [(12.0, 1.25), (143.0, 0.8), (68.0, 1.0)])
      for (final e in _hiss(size, 30, on: 0.5))
        Emitter(
          burst: e.burst,
          rate: e.rate,
          emitFor: e.emitFor,
          lifeMin: e.lifeMin,
          lifeMax: e.lifeMax,
          speedMin: e.speedMin,
          speedMax: e.speedMax,
          direction:
              dir + (e.direction > 180 ? e.direction - 360 : e.direction),
          spread: e.spread,
          drag: e.drag,
          gravity: e.gravity,
          sprite: e.sprite,
          size: e.size,
          sizeJitter: e.sizeJitter,
          colour: e.colour,
          spinMin: e.spinMin,
          spinMax: e.spinMax,
        ),
  ],
);

/// Oil pumped out at [at] for [on] seconds in an arc to the right: thick
/// black globs that string out, a brown edge, lights on them.
List<Emitter> _gush(double at, double on, double size, double rate) => [
  for (final (share, r, colour) in [
    (1.0, 0.1, _solid(_oilBlack, hold: 0.9)),
    (0.4, 0.07, _solid(_oilBrown, hold: 0.9)),
    (0.45, 0.032, _solid(_oilSheen, hold: 0.85)),
  ])
    for (var i = 0; i < 4; i++)
      Emitter(
        burst: math.max(1, (rate * on * share / 4).round()),
        burstAt: at + on * i / 4,
        lifeMin: 0.5,
        lifeMax: 0.72,
        speedMin: (3.6 - i * 0.45) * size,
        speedMax: (4.8 - i * 0.45) * size,
        direction: 58,
        spread: 22,
        gravity: -10,
        sprite: SpriteShape.dot,
        stretch: r > 0.05 ? 0.05 : 0.02,
        size: [Key(0, r * size), Key(1, r * 0.6 * size)],
        sizeJitter: 0.4,
        colour: colour,
      ),
];

/// A spurt of black oil from a wound, up and over to the right.
final oilSpurt = VfxEffect(
  name: 'oil_spurt',
  anchor: 'impact',
  frames: 16,
  fps: 20,
  blend: BlendMode.alpha,
  billboardMetres: 2.4,
  pivotX: 0.2,
  pivotY: 0.62,
  seed: 1109,
  aimDegrees: 58,
  emitters: _gush(0, 0.18, 0.8, 90),
);

/// Oil pumping out in three beats, each weaker (a cut line).
final oilGush = VfxEffect(
  name: 'oil_gush',
  anchor: 'impact',
  frames: 31,
  fps: 20,
  blend: BlendMode.alpha,
  billboardMetres: 3.8,
  pivotX: 0.2,
  pivotY: 0.62,
  seed: 1110,
  aimDegrees: 58,
  emitters: [
    ..._gush(0, 0.2, 1.2, 130),
    ..._gush(0.38, 0.18, 1.0, 100),
    ..._gush(0.76, 0.14, 0.75, 80),
  ],
);

/// Still blots of oil seen from above: [n] in a [shape] of [radius], [r]
/// across, thrown outward so far as [pull] draws them out.
Emitter _blot(
  int n,
  double radius,
  double r,
  int rgb, {
  double x = 0,
  double y = 0,
  double pull = 0,
  double? along,
  double fan = 40,
  double jitter = 0.35,
}) => Emitter(
  shape: along != null ? EmitterShape.point : EmitterShape.circle,
  radius: radius,
  burst: n,
  offsetX: x,
  offsetY: y,
  outward: along == null,
  direction: along ?? 0,
  spread: along == null ? 0 : fan,
  lifeMin: 1,
  lifeMax: 1,
  speedMin: pull,
  speedMax: pull,
  stretch: pull > 0 ? 0.1 : 0,
  sprite: SpriteShape.dot,
  size: [Key(0, r)],
  sizeJitter: jitter,
  colour: [Key(0, 0xFF000000 | rgb)],
);

/// The three lie flat on the floor, seen from above, and stay.
VfxEffect _splat(String name, int seed, double metres, List<Emitter> e) =>
    VfxEffect(
      name: name,
      anchor: 'feet',
      frames: 1,
      fps: 1,
      blend: BlendMode.alpha,
      billboardMetres: metres,
      pivotY: 0.5,
      seed: seed,
      emitters: e,
    );

/// A round pool with a ragged rim.
final oilSplatRound = _splat('oil_splat_round', 1111, 2.0, [
  _blot(16, 0.62, 0.13, _oilBrown),
  for (var i = 0; i < 9; i++)
    _blot(
      1,
      0,
      0.05,
      _oilBlack,
      x: 0.72 * math.cos(i * 0.7 + 0.2) * (i.isEven ? 1 : 0.86),
      y: 0.72 * math.sin(i * 0.7 + 0.2) * (i.isEven ? 1 : 0.86),
    ),
  for (var i = 0; i < 9; i++)
    _blot(
      1,
      0,
      0.17,
      _oilBlack,
      x: 0.42 * math.cos(i * 0.7),
      y: 0.42 * math.sin(i * 0.7),
    ),
  _blot(1, 0, 0.44, _oilBlack, jitter: 0),
  _blot(6, 0.3, 0.06, 0x3C3440, x: -0.06, y: 0.06),
  _blot(4, 0.1, 0.045, 0xB8C4D0, x: -0.2, y: 0.2),
  _blot(3, 0.08, 0.03, _oilSheen, x: 0.22, y: -0.18),
]);

/// Thrown one way: a head at the left, fingers and drops running out to
/// the right (`aimDegrees` 0).
final oilSplatStreak = _splat('oil_splat_streak', 1112, 2.8, [
  for (final (i, long) in const [
    0.6,
    1.25,
    0.8,
    1.7,
    1.05,
    1.45,
    0.7,
  ].indexed) ...[
    // A finger: blots from the head out, thinner as they go, and the
    // drop that got away.
    for (var k = 0; k < 12; k++)
      _blot(
        1,
        0,
        0.1 - 0.055 * k / 11,
        _oilBlack,
        x: -0.75 + long * k / 11,
        y: (i - 3) * (0.07 + 0.075 * long * k / 11),
        jitter: 0.1,
      ),
    _blot(
      1,
      0,
      0.055,
      i.isEven ? _oilBrown : _oilBlack,
      x: -0.55 + long,
      y: (i - 3) * (0.08 + 0.09 * long),
    ),
  ],
  _blot(14, 0.26, 0.17, _oilBlack, x: -0.78),
  _blot(5, 0.16, 0.05, 0x3C3440, x: -0.75, y: 0.04),
  _blot(2, 0.03, 0.055, 0xB8C4D0, x: -0.88, y: 0.12),
  _blot(2, 0.05, 0.035, _oilSheen, x: -0.5, y: -0.06),
  _blot(1, 0, 0.035, 0xB8C4D0, x: -0.2, y: 0.02),
]);

/// Drips: a few small pools and the drops between them.
final oilSplatDrips = _splat('oil_splat_drips', 1113, 2.0, [
  _blot(16, 0.75, 0.035, _oilBlack),
  for (final (x, y, r) in const [
    (-0.4, 0.3, 0.17),
    (0.32, 0.42, 0.1),
    (0.45, -0.22, 0.2),
    (-0.2, -0.42, 0.13),
    (0.02, 0.04, 0.11),
  ]) ...[
    _blot(5, r * 0.8, r * 0.55, _oilBlack, x: x, y: y),
    _blot(1, 0, r, _oilBlack, x: x, y: y, jitter: 0),
    _blot(1, 0, r * 0.34, 0xB8C4D0, x: x - r * 0.35, y: y + r * 0.35),
    _blot(1, 0, r * 0.24, _oilSheen, x: x + r * 0.35, y: y - r * 0.3),
  ],
]);

/// Hardware flung at [at] towards [dir]: hex nuts, washers that flip,
/// short bolts, all turning as they fall.
List<Emitter> _hardware(
  int n,
  double speed, {
  double at = 0,
  double dir = 90,
  double spread = 150,
  double size = 1,
  double life = 0.8,
  double wide = 0,
}) => [
  for (final (sprite, share, r, light) in const [
    (SpriteShape.hex, 0.4, 0.085, _nutLight),
    (SpriteShape.coin, 0.35, 0.08, 0xE8E4D8),
    (SpriteShape.rock, 0.25, 0.07, 0xC89048),
  ])
    Emitter(
      shape: EmitterShape.box,
      width: wide,
      height: wide * 0.2,
      burst: math.max(1, (n * share).round()),
      burstAt: at,
      lifeMin: life * 0.75,
      lifeMax: life,
      speedMin: speed * 0.45,
      speedMax: speed,
      direction: dir,
      spread: spread,
      gravity: -10,
      sprite: sprite,
      size: [Key(0, r * size)],
      sizeJitter: 0.3,
      colour: [
        Key(0, 0xFF000000 | light),
        Key(0.85, 0xFF000000 | light),
        Key(1, light),
      ],
      spinMin: 400,
      spinMax: 900,
    ),
  // Bolts: dark shanks along their flight.
  Emitter(
    shape: EmitterShape.box,
    width: wide,
    height: wide * 0.2,
    burst: math.max(2, (n * 0.35).round()),
    burstAt: at,
    lifeMin: life * 0.7,
    lifeMax: life * 0.95,
    speedMin: speed * 0.5,
    speedMax: speed,
    direction: dir,
    spread: spread * 0.8,
    gravity: -10,
    stretch: 0.045,
    size: [Key(0, 0.045 * size)],
    colour: _solid(0x4C5058, hold: 0.85),
  ),
  // A glint as they let go.
  if (wide == 0)
    Emitter(
      burst: 1,
      burstAt: at,
      lifeMin: 0.1,
      lifeMax: 0.1,
      sprite: SpriteShape.star,
      size: [Key(0, 0.16 * size), Key(1, 0.3 * size)],
      colour: const [
        Key(0, 0xFFFFFFFF),
        Key(0.6, 0xFFFFE890),
        Key(1, 0x00FFC040),
      ],
    ),
];

/// A handful of nuts, washers and bolts knocked out by a hit.
final boltsBurst = VfxEffect(
  name: 'bolts_burst',
  anchor: 'impact',
  frames: 13,
  fps: 20,
  blend: BlendMode.alpha,
  billboardMetres: 3.2,
  pivotY: 0.42,
  seed: 1114,
  edge: 0.8,
  emitters: _hardware(12, 3.2, life: 0.68),
);

/// A joint letting go: a bucketful, in two goes.
final boltsShower = VfxEffect(
  name: 'bolts_shower',
  anchor: 'impact',
  frames: 20,
  fps: 20,
  blend: BlendMode.alpha,
  billboardMetres: 4.8,
  pivotY: 0.46,
  seed: 1126,
  edge: 0.8,
  emitters: [
    ..._hardware(20, 4.0, size: 1.25, life: 0.8),
    ..._hardware(12, 3.3, at: 0.2, size: 1.1, life: 0.78),
  ],
);

/// A few shaken loose, dropping straight down.
final boltsDrop = VfxEffect(
  name: 'bolts_drop',
  anchor: 'impact',
  frames: 17,
  fps: 20,
  blend: BlendMode.alpha,
  billboardMetres: 2.4,
  pivotY: 0.16,
  seed: 1116,
  edge: 0.8,
  emitters: [
    ..._hardware(5, 0.9, spread: 200, life: 0.6, wide: 0.8),
    ..._hardware(4, 0.7, at: 0.24, spread: 200, life: 0.6, wide: 0.9),
  ],
);

/// Rust dust: orange where the light catches it, dark brown under.
List<Key<int>> _rusty(int rgb, [int alpha = 0xE0]) => [
  Key(0, (alpha << 24) | rgb),
  Key(0.55, ((alpha * 0.75).round() << 24) | rgb),
  Key(1, rgb),
];

/// The dust of something heavy landing at [at], [wide] metres to each
/// side along the ground, with [n] lumps a side.
List<Emitter> _heapDust(double at, double wide, int n, double size) => [
  for (final dir in const [0.0, 180.0])
    for (final (rgb, rise, share) in const [
      (_rustDark, 4.0, 0.7),
      (_rustMid, 14.0, 1.0),
      (_rustLight, 30.0, 0.7),
      (_rustPale, 42.0, 0.35),
    ])
      Emitter(
        burst: math.max(2, (n * share).round()),
        burstAt: at,
        offsetY: 0.14 * size,
        lifeMin: 0.7,
        lifeMax: 1.15,
        speedMin: wide * 0.5,
        speedMax: wide * 2.3,
        direction: dir == 0 ? rise : dir - rise,
        spread: 16,
        drag: 2.6,
        gravity: 0.25,
        sprite: SpriteShape.billow,
        size: [Key(0, 0.12 * size), Key(0.35, 0.28 * size), Key(1, 0.4 * size)],
        sizeJitter: 0.35,
        colour: _rusty(rgb),
        spinMin: 15,
        spinMax: 50,
      ),
  // Flakes of rust thrown up out of it.
  Emitter(
    shape: EmitterShape.box,
    width: wide * 0.8,
    height: 0.05,
    offsetY: 0.1,
    burst: n * 3,
    burstAt: at,
    lifeMin: 0.45,
    lifeMax: 0.8,
    speedMin: 1.4 * size,
    speedMax: 3.6 * size,
    direction: 90,
    spread: 70,
    gravity: -7,
    sprite: SpriteShape.rock,
    size: [Key(0, 0.05 * size), Key(1, 0.035 * size)],
    sizeJitter: 0.4,
    colour: _solid(0x9C4A22),
    spinMin: 200,
    spinMax: 600,
  ),
];

/// One part hitting the ground.
final rustPuff = VfxEffect(
  name: 'rust_puff',
  anchor: 'feet',
  frames: 19,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.6,
  pivotY: 0.8,
  seed: 1117,
  emitters: _heapDust(0, 1.1, 4, 0.8),
);

/// The whole heap landing: the dust rolls out to both sides, a second
/// lot comes up as the rest drops on it. Scale it to the monster.
final rustCloud = VfxEffect(
  name: 'rust_cloud',
  anchor: 'feet',
  frames: 23,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 4.8,
  pivotY: 0.8,
  seed: 1118,
  emitters: [..._heapDust(0, 2.3, 9, 1.5), ..._heapDust(0.3, 1.2, 6, 1.7)],
);

/// Rust shaken off it from above as it moves or is hit: a veil of dust
/// and flakes coming down.
final rustFall = VfxEffect(
  name: 'rust_fall',
  anchor: 'impact',
  frames: 22,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.6,
  pivotY: 0.14,
  seed: 1119,
  emitters: [
    for (final (rgb, n) in const [
      (_rustDark, 5),
      (_rustMid, 7),
      (_rustLight, 5),
      (_rustPale, 3),
    ])
      for (var i = 0; i < 2; i++)
        Emitter(
          shape: EmitterShape.box,
          width: 1.0,
          height: 0.1,
          burst: n,
          burstAt: i * 0.25,
          lifeMin: 0.7,
          lifeMax: 1.1,
          speedMin: 0.5,
          speedMax: 1.6,
          direction: 270,
          spread: 20,
          drag: 0.6,
          sprite: SpriteShape.puff,
          size: const [Key(0, 0.07), Key(1, 0.2)],
          sizeJitter: 0.3,
          colour: _rusty(rgb, 0xC0),
        ),
    for (var i = 0; i < 2; i++)
      Emitter(
        shape: EmitterShape.box,
        width: 0.9,
        height: 0.1,
        burst: 9,
        burstAt: i * 0.2,
        lifeMin: 0.5,
        lifeMax: 0.75,
        speedMin: 0.2,
        speedMax: 0.9,
        direction: 270,
        spread: 60,
        gravity: -5,
        sprite: SpriteShape.rock,
        size: const [Key(0, 0.045)],
        sizeJitter: 0.45,
        colour: _solid(i == 0 ? 0x9C4A22 : 0xF0B070),
        spinMin: 200,
        spinMax: 600,
      ),
  ],
);

const _shade = [
  Key(0, 0x7026282C),
  Key(0.07, 0xF026282C),
  Key(0.28, 0xC82C2E36),
  Key(0.6, 0x703E404C),
  Key(1, 0x00585C6A),
];
const _shadeThin = [
  Key(0, 0x0026282C),
  Key(0.2, 0x9026282C),
  Key(0.6, 0x58383A46),
  Key(1, 0x00505462),
];

/// The dark frame of a beaten machine going: the shadow it was thickens
/// into mist, lifts and thins out until nothing is left. The pivot is
/// the middle of what goes; one each for a big one's limbs and body.
final shadowMist = VfxEffect(
  name: 'shadow_mist',
  frames: 43,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: 4.0,
  pivotY: 0.74,
  anchor: 'chest',
  seed: 1130,
  emitters: [
    // Soft mist round it all, drawn up tall as it thins.
    for (final (n, at) in const [(9, 0.0), (7, 0.3), (6, 0.65), (4, 1.0)])
      Emitter(
        shape: EmitterShape.circle,
        radius: 0.55,
        burst: n,
        burstAt: at,
        lifeMin: 1.3,
        lifeMax: 1.8,
        speedMin: 0.4,
        speedMax: 1.5,
        direction: 90,
        spread: 46,
        gravity: 0.35,
        drag: 0.35,
        sprite: SpriteShape.puff,
        size: const [Key(0, 0.34), Key(0.4, 0.6), Key(1, 0.85)],
        sizeJitter: 0.3,
        colour: _shadeThin,
        spinMin: 10,
        spinMax: 40,
      ),
    // Over the body at once: thick enough to hide it going.
    for (final (n, at, wide) in const [
      (14, 0.0, 0.6),
      (8, 0.25, 0.5),
      (5, 0.5, 0.36),
    ])
      Emitter(
        shape: EmitterShape.circle,
        radius: wide,
        burst: n,
        burstAt: at,
        lifeMin: 0.8,
        lifeMax: 1.4,
        speedMin: 0.2,
        speedMax: 1.0,
        direction: 90,
        spread: 50,
        gravity: 0.6,
        drag: 0.5,
        sprite: SpriteShape.puff,
        size: const [Key(0, 0.3), Key(0.4, 0.46), Key(1, 0.6)],
        sizeJitter: 0.3,
        colour: _shade,
        spinMin: 15,
        spinMax: 50,
      ),
  ],
);

/// The 'Junkyard' group, in the order it is shown.
final junkyardEffects = [
  junkSparks,
  junkSparksHeavy,
  exhaustPuff,
  exhaustBelch,
  exhaustChug,
  steamBurst,
  steamLeak,
  steamBlowout,
  oilSpurt,
  oilGush,
  oilSplatRound,
  oilSplatStreak,
  oilSplatDrips,
  boltsBurst,
  boltsShower,
  boltsDrop,
  rustPuff,
  rustCloud,
  rustFall,
  shadowMist,
];
