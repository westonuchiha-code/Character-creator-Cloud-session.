// A rare one appears: the short effect a game plays once on a creature
// in its rare colours as it comes out. `rare_appear` is the one to use;
// the `rare_appear_<name>` ones are other ideas, each its own.
//
// All are drawn for a body about 2 m big ([rareAppearBodyMetres]), the
// pivot at its middle (anchor `chest`): a game plays one scaled by the
// creature's own size. A rare one may be white, black or any bright
// colour, so nothing here is only light or only dark: every shape has
// its pale part and its black part, and a dark line round it.
import 'effect.dart';

/// The size of body the rare-appearing effects are drawn for, in metres.
const rareAppearBodyMetres = 2.0;

const _frame = 3.2;

const _white = [Key(0, 0xFFFFFFFF), Key(0.7, 0xFFFFFFFF), Key(1, 0x00FFFFFF)];
const _ink = 0xFF140A26;

/// The oil on water colours, one after another.
const _oil = [
  Key(0, 0xFFFF3AC8),
  Key(0.28, 0xFF3AE8FF),
  Key(0.52, 0xFFB6FF3A),
  Key(0.78, 0xFFFFC83A),
  Key(1, 0x00FF3AC8),
];

// The glass breaks: a flash, then cracks run out from the middle.
const _flash = Emitter(
  burst: 1,
  lifeMin: 0.14,
  lifeMax: 0.14,
  sprite: SpriteShape.dot,
  size: [Key(0, 0.5), Key(1, 1.0)],
  colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xC0E4F4FF), Key(1, 0x00C8E8FF)],
);

Emitter _cracks(int n, double at, double life, double len, {double from = 0}) =>
    Emitter(
      shape: from > 0 ? EmitterShape.ring : EmitterShape.point,
      radius: from,
      burst: n,
      burstAt: at,
      outward: true,
      spread: from > 0 ? 80 : 0,
      speedMin: 0.02,
      speedMax: 0.02,
      lifeMin: life,
      lifeMax: life,
      sprite: SpriteShape.crack,
      size: [Key(0, len * 0.12), Key(0.16, len * 0.9), Key(1, len)],
      sizeJitter: 0.3,
      colour: const [
        Key(0, 0xFFFFFFFF),
        Key(0.85, 0xFFFFFFFF),
        Key(1, 0x00FFFFFF),
      ],
    );

/// Pieces of glass thrown out, falling.
Emitter _glass(double at, {int n = 18}) => Emitter(
  shape: EmitterShape.circle,
  radius: 0.45,
  burst: n,
  burstAt: at,
  outward: true,
  spread: 30,
  speedMin: 2.2,
  speedMax: 4.6,
  drag: 2.2,
  gravity: -5,
  lifeMin: 0.4,
  lifeMax: 0.62,
  sprite: SpriteShape.shard,
  size: const [Key(0, 0.3), Key(0.7, 0.22), Key(1, 0.08)],
  sizeJitter: 0.45,
  colour: const [
    Key(0, 0xFFFFFFFF),
    Key(0.4, 0xFFBFE8FF),
    Key(0.8, 0xFFD8C8FF),
    Key(1, 0x00BFE8FF),
  ],
);

/// A cold glint: a white cross with a black heart's shadow under it.
List<Emitter> _glint(
  double at, {
  double size = 0.6,
  double x = 0,
  double y = 0,
}) => [
  Emitter(
    burst: 1,
    burstAt: at,
    offsetX: x,
    offsetY: y,
    lifeMin: 0.22,
    lifeMax: 0.22,
    sprite: SpriteShape.dot,
    size: [Key(0, size * 0.12), Key(0.4, size * 0.3), Key(1, size * 0.1)],
    colour: const [Key(0, 0xC0140A26), Key(1, 0x00140A26)],
  ),
  Emitter(
    burst: 1,
    burstAt: at,
    offsetX: x,
    offsetY: y,
    lifeMin: 0.25,
    lifeMax: 0.25,
    sprite: SpriteShape.star,
    size: [Key(0, size * 0.2), Key(0.35, size), Key(1, size * 0.15)],
    colour: _white,
  ),
];

/// The eye: shut, wide open and looking, shut again.
Emitter _eye(
  double at,
  double life, {
  double size = 0.95,
  int iris = 0xFFA8F02A,
}) => Emitter(
  burst: 1,
  burstAt: at,
  lifeMin: life,
  lifeMax: life,
  spinMin: 180 / life,
  spinMax: 180 / life,
  sprite: SpriteShape.eye,
  size: [
    Key(0, size * 0.8),
    Key(0.2, size),
    Key(0.85, size),
    Key(1, size * 0.7),
  ],
  colour: [
    Key(0, iris),
    Key(0.5, iris),
    Key(1, (iris & 0xFFFFFF) | 0xE0000000),
  ],
);

/// Moths let go from the middle: pale ones and a few dark.
List<Emitter> _moths(
  double at, {
  int pale = 8,
  int dark = 4,
  double life = 1,
}) => [
  for (final (n, a, b, grow) in [
    (dark, 0xFF4A2E5E, 0xFF2A1838, 0.8),
    (pale, 0xFFF2E8C8, 0xFFD8BC8A, 1.0),
  ])
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.2,
      burst: n,
      burstAt: at,
      outward: true,
      spread: 40,
      speedMin: 2.2,
      speedMax: 4.6,
      drag: 2.2,
      gravity: 1.1,
      curl: 0.22,
      curlHz: 1.3,
      lifeMin: 0.7 * life,
      lifeMax: life,
      spinMin: 700,
      spinMax: 1150,
      sprite: SpriteShape.moth,
      size: [
        Key(0, 0.1 * grow),
        Key(0.18, 0.46 * grow),
        Key(0.8, 0.4 * grow),
        Key(1, 0.16 * grow),
      ],
      sizeJitter: 0.35,
      colour: [Key(0, a), Key(0.8, b), Key(1, b & 0x00FFFFFF)],
    ),
  // The dust off their wings.
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.5,
    burst: 26,
    burstAt: at + 0.05,
    outward: true,
    speedMin: 0.4,
    speedMax: 1.8,
    drag: 2.4,
    gravity: -0.9,
    lifeMin: 0.4 * life,
    lifeMax: 0.8 * life,
    sprite: SpriteShape.dot,
    size: const [Key(0, 0.035), Key(1, 0.02)],
    colour: const [
      Key(0, 0xFFFFF4C0),
      Key(0.6, 0xFFE8C070),
      Key(1, 0x00C89040),
    ],
    twinkle: 0.6,
    twinkleHz: 9,
  ),
];

/// The glass cracks, an eye opens in the crack and looks, shuts, and
/// moths come out of where it was.
final rareAppear = VfxEffect(
  name: 'rare_appear',
  frames: 21,
  endingFrames: 3,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: _frame,
  anchor: 'chest',
  edge: 0.85,
  seed: 8192,
  emitters: [
    _flash,
    _cracks(9, 0.03, 0.5, 0.72),
    _cracks(5, 0.12, 0.4, 0.3, from: 0.45),
    _glass(0.42, n: 10),
    _eye(0.14, 0.78),
    ..._moths(0.86, pale: 6, dark: 3, life: 0.62),
    ..._glint(0.88, size: 0.75),
  ],
);

/// A cracked mirror: a flash, cracks run out, it holds, and it falls out
/// in pieces.
final rareAppearMirror = VfxEffect(
  name: 'rare_appear_mirror',
  frames: 18,
  endingFrames: 3,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: _frame,
  anchor: 'chest',
  edge: 0.85,
  seed: 8193,
  emitters: [
    _flash,
    _cracks(11, 0.03, 0.62, 0.74),
    _cracks(7, 0.16, 0.5, 0.32, from: 0.5),
    _cracks(6, 0.3, 0.36, 0.22, from: 0.95),
    // Glints in the glass while it holds.
    const Emitter(
      shape: EmitterShape.circle,
      radius: 1.1,
      rate: 14,
      emitFor: 0.6,
      lifeMin: 0.18,
      lifeMax: 0.26,
      sprite: SpriteShape.star,
      size: [Key(0, 0.04), Key(0.4, 0.26), Key(1, 0.04)],
      sizeJitter: 0.4,
      colour: _white,
    ),
    _glass(0.6, n: 24),
    ..._glint(0.62, size: 0.9),
  ],
);

/// A burst of moths out of the body's middle, and the dust off them.
final rareAppearMoths = VfxEffect(
  name: 'rare_appear_moths',
  frames: 19,
  endingFrames: 2,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: _frame,
  anchor: 'chest',
  edge: 0.85,
  seed: 8194,
  emitters: [
    const Emitter(
      burst: 1,
      lifeMin: 0.3,
      lifeMax: 0.3,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.15), Key(1, 0.9)],
      colour: [Key(0, 0xFFFFF4C0), Key(0.5, 0xC0E8C070), Key(1, 0x00C89040)],
    ),
    ..._moths(0.04, pale: 8, dark: 4, life: 1.1),
  ],
);

/// A keyhole of light opens in a dark plate, its light pours out, and it
/// opens all the way.
final rareAppearKeyhole = VfxEffect(
  name: 'rare_appear_keyhole',
  frames: 19,
  endingFrames: 3,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: _frame,
  anchor: 'chest',
  edge: 0.85,
  seed: 8195,
  emitters: [
    // The plate and its brass edge.
    const Emitter(
      burst: 1,
      lifeMin: 1.0,
      lifeMax: 1.0,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.08), Key(0.14, 0.86), Key(0.8, 0.86), Key(1, 1.2)],
      colour: [Key(0, 0xF0140A26), Key(0.78, 0xF0140A26), Key(1, 0x00140A26)],
    ),
    const Emitter(
      burst: 1,
      lifeMin: 1.0,
      lifeMax: 1.0,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.1), Key(0.14, 0.9), Key(0.8, 0.9), Key(1, 1.25)],
      colour: [Key(0, 0xFFE8B83A), Key(0.78, 0xFFC8902A), Key(1, 0x00C8902A)],
    ),
    // The light out of it, behind the hole itself.
    for (final at in const [0.3, 0.45, 0.6, 0.75])
      Emitter(
        shape: EmitterShape.ring,
        radius: 0.4,
        burst: 12,
        burstAt: at,
        outward: true,
        speedMin: 3.2,
        speedMax: 6.0,
        drag: 3,
        lifeMin: 0.24,
        lifeMax: 0.36,
        sprite: SpriteShape.streak,
        size: const [Key(0, 0.75), Key(1, 0.2)],
        colour: const [
          Key(0, 0xFFFFFFFF),
          Key(0.5, 0xFFFFE890),
          Key(1, 0x00FFC040),
        ],
      ),
    const Emitter(
      burst: 1,
      burstAt: 0.1,
      lifeMin: 0.95,
      lifeMax: 0.95,
      sprite: SpriteShape.keyhole,
      size: [
        Key(0, 0.04),
        Key(0.22, 0.56),
        Key(0.7, 0.6),
        Key(0.86, 0.95),
        Key(1, 1.5),
      ],
      colour: [Key(0, 0xFFFFD860), Key(0.8, 0xFFFFE890), Key(1, 0x00FFFFFF)],
    ),
    ..._glint(0.98, size: 0.9),
  ],
);

/// An eye blinks open over the body, looks, and shuts; lashes of light as
/// it opens.
final rareAppearEye = VfxEffect(
  name: 'rare_appear_eye',
  frames: 18,
  endingFrames: 2,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: _frame,
  anchor: 'chest',
  edge: 0.85,
  seed: 8196,
  emitters: [
    const Emitter(
      burst: 18,
      burstAt: 0.2,
      shape: EmitterShape.ring,
      radius: 0.7,
      flatten: 0.55,
      outward: true,
      speedMin: 2.2,
      speedMax: 4.0,
      drag: 4,
      lifeMin: 0.28,
      lifeMax: 0.4,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.45), Key(1, 0.12)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFD8FF70), Key(1, 0x0080C020)],
    ),
    _eye(0.02, 1.04, size: 1.1),
    ..._glint(1.04, size: 0.7),
  ],
);

/// Ink bleeding backwards: a spilled blot and its drops run back into
/// one point, and the point glints.
final rareAppearInk = VfxEffect(
  name: 'rare_appear_ink',
  frames: 18,
  endingFrames: 2,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: _frame,
  anchor: 'chest',
  edge: 0.85,
  seed: 8197,
  emitters: [
    // Pale paper under the blot, so the ink shows on a dark body.
    const Emitter(
      shape: EmitterShape.circle,
      radius: 0.5,
      burst: 9,
      lifeMin: 0.8,
      lifeMax: 0.92,
      outward: true,
      speedMin: -0.75,
      speedMax: -0.45,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.62), Key(0.6, 0.4), Key(1, 0.05)],
      colour: [Key(0, 0xD8EFE4FF), Key(0.8, 0xD8D8C4FF), Key(1, 0x00D8C4FF)],
    ),
    // The blot, running back in.
    const Emitter(
      shape: EmitterShape.circle,
      radius: 0.62,
      burst: 22,
      lifeMin: 0.7,
      lifeMax: 0.9,
      outward: true,
      speedMin: -0.8,
      speedMax: -0.5,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.3), Key(0.6, 0.2), Key(1, 0.03)],
      sizeJitter: 0.5,
      colour: [Key(0, _ink), Key(0.9, _ink), Key(1, 0x00140A26)],
    ),
    // Drops flying back to it, tails out behind.
    for (final (at, n) in const [(0.0, 12), (0.2, 10), (0.4, 8)])
      Emitter(
        shape: EmitterShape.ring,
        radius: 1.35,
        burst: n,
        burstAt: at,
        outward: true,
        spread: 24,
        speedMin: -3.6,
        speedMax: -2.6,
        lifeMin: 0.36,
        lifeMax: 0.42,
        sprite: SpriteShape.drop,
        size: const [Key(0, 0.08), Key(0.3, 0.2), Key(1, 0.14)],
        sizeJitter: 0.4,
        colour: const [
          Key(0, 0xFF3A1E6A),
          Key(0.8, 0xFF24104A),
          Key(1, 0x0024104A),
        ],
      ),
    const Emitter(
      burst: 1,
      burstAt: 0.88,
      lifeMin: 0.26,
      lifeMax: 0.26,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.1), Key(1, 1.1)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xE0D8C4FF), Key(1, 0x009070FF)],
    ),
    ..._glint(0.88, size: 0.95),
  ],
);

Emitter _snow(int colour, double rate, double len) => Emitter(
  shape: EmitterShape.box,
  width: 2.3,
  height: 2.3,
  rate: rate,
  emitFor: 0.78,
  direction: 0,
  speedMin: 0.05,
  speedMax: 0.05,
  lifeMin: 0.05,
  lifeMax: 0.11,
  sprite: SpriteShape.streak,
  size: [Key(0, len)],
  sizeJitter: 0.7,
  colour: [Key(0, colour)],
);

/// A curtain of static over the body, which folds to a line and a dot
/// as an old set does when it is switched off.
final rareAppearStatic = VfxEffect(
  name: 'rare_appear_static',
  frames: 18,
  endingFrames: 2,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: _frame,
  anchor: 'chest',
  seed: 8198,
  emitters: [
    _snow(0xFF0C0814, 1300, 0.34),
    _snow(0xFFFFFFFF, 1300, 0.3),
    _snow(0xFF40F0FF, 260, 0.22),
    _snow(0xFFFF40C0, 260, 0.22),
    // The line it folds to: black under white, from both sides.
    for (final (dy, c, len) in const [
      (-0.05, 0xFF0C0814, 1.5),
      (0.0, 0xFFFFFFFF, 1.4),
      (0.05, 0xFF0C0814, 1.5),
    ])
      for (final side in const [-1.0, 1.0])
        Emitter(
          burst: 1,
          burstAt: 0.78,
          offsetX: side * 1.25,
          offsetY: dy,
          direction: side < 0 ? 0 : 180,
          speedMin: 7.2,
          speedMax: 7.2,
          lifeMin: 0.17,
          lifeMax: 0.17,
          sprite: SpriteShape.streak,
          size: [Key(0, len), Key(1, len * 0.5)],
          colour: [Key(0, c)],
        ),
    ..._glint(0.95, size: 1.0),
  ],
);

/// Oil on water peeling off the body: curls of its colours lifting away,
/// each going through them all.
final rareAppearOil = VfxEffect(
  name: 'rare_appear_oil',
  frames: 19,
  endingFrames: 2,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: _frame,
  anchor: 'chest',
  edge: 0.85,
  seed: 8199,
  emitters: [
    for (final at in const [0.0, 0.18, 0.36])
      Emitter(
        burst: 1,
        burstAt: at,
        lifeMin: 0.6,
        lifeMax: 0.6,
        sprite: SpriteShape.ring,
        size: const [Key(0, 0.2), Key(1, 1.25)],
        colour: _oil,
      ),
    const Emitter(
      shape: EmitterShape.ring,
      radius: 0.55,
      burst: 14,
      burstAt: 0.05,
      outward: true,
      spread: 50,
      speedMin: 1.0,
      speedMax: 2.2,
      drag: 1.6,
      gravity: 1.6,
      curl: 0.2,
      curlHz: 1.1,
      lifeMin: 0.8,
      lifeMax: 1.1,
      sprite: SpriteShape.crest,
      size: [Key(0, 0.1), Key(0.3, 0.34), Key(0.8, 0.3), Key(1, 0.12)],
      sizeJitter: 0.35,
      colour: _oil,
    ),
    const Emitter(
      shape: EmitterShape.circle,
      radius: 0.95,
      rate: 60,
      emitFor: 0.9,
      gravity: 1.2,
      lifeMin: 0.25,
      lifeMax: 0.4,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.05), Key(1, 0.025)],
      colour: _oil,
      twinkle: 0.5,
      twinkleHz: 8,
    ),
    ..._glint(0.1, size: 0.6),
  ],
);

/// The effect to play when a rare one appears, then the other ideas.
final rareAppearEffects = [
  rareAppear,
  rareAppearMirror,
  rareAppearMoths,
  rareAppearKeyhole,
  rareAppearEye,
  rareAppearInk,
  rareAppearStatic,
  rareAppearOil,
];

/// The names of [rareAppearEffects]: the first is the one a game plays
/// unless it picks another.
List<String> rareAppearNames() => [for (final e in rareAppearEffects) e.name];
