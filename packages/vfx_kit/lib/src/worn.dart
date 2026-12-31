// Effects that stay on a creature made of an element and play round and
// round for as long as it lives (monster_kit's elements.dart puts them on
// it). They only drift off it: the body under them is always seen.
part of 'shooting.dart';

/// The glow a creature's fire is by default; its sparks turn to any other
/// ([Emitter.homeTint]).
const _coatFire = 0xFFFF6A14;

const _coatSpark = [
  Key(0, 0x00FFF0B0),
  Key(0.08, 0xFFFFF0B0),
  Key(0.3, 0xFFFFB040),
  Key(0.62, 0xFFFF6A14),
  // (Burnt out: a black fleck of ash, seen against a bright sky.)
  Key(0.76, 0xFF4A1408),
  Key(0.94, 0xE0181012),
  Key(1, 0x00181012),
];

/// Embers coming loose from a burning coat: fine sparks that wind up and
/// burn out to flecks of ash, and now and then one that snaps off to the
/// side. The pivot is on its back.
const coatEmbers = VfxEffect(
  name: 'coat_embers',
  frames: 36,
  fps: 15,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.6,
  pivotY: 0.8,
  anchor: 'hips',
  pixelScale: 1,
  seed: 907,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 0.8,
      height: 0.1,
      rate: 13,
      lifeMin: 0.8,
      lifeMax: 1.7,
      speedMin: 0.3,
      speedMax: 0.65,
      direction: 90,
      spread: 26,
      gravity: 0.1,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.02), Key(0.6, 0.018), Key(1, 0.013)],
      sizeJitter: 0.4,
      colour: _coatSpark,
      homeTint: _coatFire,
      curl: 0.05,
      curlHz: 0.9,
      twinkle: 0.4,
      twinkleHz: 7,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.7,
      height: 0.06,
      rate: 2.5,
      lifeMin: 0.4,
      lifeMax: 0.7,
      speedMin: 0.7,
      speedMax: 1.1,
      direction: 90,
      spread: 80,
      gravity: -1.2,
      drag: 1,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.07), Key(1, 0.03)],
      sizeJitter: 0.4,
      colour: _coatSpark,
      homeTint: _coatFire,
    ),
  ],
);

/// The light in a creature's water by default.
const _coatWater = 0xFF2CCFC4;

const _dripColour = [
  Key(0, 0x0050B8B8),
  Key(0.06, 0xFFDCFFF4),
  Key(0.3, 0xFF58D8CC),
  Key(0.7, 0xFF1C7C84),
  Key(0.92, 0xE00C3038),
  Key(1, 0x000C3038),
];

/// Water running off something that has just come up out of it: fat drops
/// that let go all along it and fall, and a shiver of spray off its top.
/// The pivot is in the middle of its body.
const coatDrips = VfxEffect(
  name: 'coat_drips',
  frames: 36,
  fps: 15,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.6,
  pivotY: 0.5,
  anchor: 'hips',
  pixelScale: 1,
  seed: 911,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 1.0,
      height: 0.12,
      rate: 15,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 0.02,
      speedMax: 0.1,
      direction: 270,
      spread: 20,
      gravity: -3.4,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.02), Key(0.4, 0.05), Key(1, 0.075)],
      sizeJitter: 0.4,
      colour: _dripColour,
      homeTint: _coatWater,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.7,
      height: 0.1,
      offsetY: 0.2,
      rate: 7,
      lifeMin: 0.35,
      lifeMax: 0.6,
      speedMin: 0.35,
      speedMax: 0.75,
      direction: 90,
      spread: 75,
      gravity: -2.2,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.016), Key(0.5, 0.022), Key(1, 0.012)],
      sizeJitter: 0.4,
      colour: _dripColour,
      homeTint: _coatWater,
    ),
  ],
);

const _frothColour = [
  Key(0, 0x00F0FFFA),
  Key(0.1, 0xFFF0FFFA),
  Key(0.45, 0xFFA8E4DC),
  Key(0.8, 0xFF2C7078),
  Key(0.95, 0xD00C2C34),
  Key(1, 0x000C2C34),
];

/// Froth at a crab's mouth: bubbles that swell in a clot there, slide down
/// it and burst, a few drifting off. The pivot is at the mouth.
const mouthFroth = VfxEffect(
  name: 'mouth_froth',
  frames: 36,
  fps: 15,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1,
  pivotY: 0.42,
  anchor: 'head',
  pixelScale: 1,
  seed: 919,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 0.26,
      height: 0.05,
      rate: 16,
      lifeMin: 0.7,
      lifeMax: 1.4,
      speedMin: 0.03,
      speedMax: 0.1,
      direction: 270,
      spread: 70,
      gravity: -0.08,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.012), Key(0.6, 0.032), Key(0.95, 0.038), Key(1, 0.01)],
      sizeJitter: 0.55,
      colour: _frothColour,
      homeTint: _coatWater,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.3,
      height: 0.06,
      rate: 6,
      lifeMin: 0.8,
      lifeMax: 1.5,
      speedMin: 0.08,
      speedMax: 0.2,
      direction: 80,
      spread: 80,
      gravity: 0.03,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.02), Key(0.7, 0.05), Key(1, 0.06)],
      sizeJitter: 0.5,
      colour: _frothColour,
      homeTint: _coatWater,
      curl: 0.03,
      curlHz: 0.6,
    ),
  ],
);

/// The light in a creature's poison by default.
const _coatPoison = 0xFF9CE02A;

const _sporeColour = [
  Key(0, 0x00F4FFB4),
  Key(0.12, 0xFFF4FFB4),
  Key(0.4, 0xFF9CE02A),
  Key(0.75, 0xFF4A6A1C),
  Key(0.94, 0xE0201C18),
  Key(1, 0x00201C18),
];

/// Spores coming off something rotten: fine motes that let go all over it
/// and wander out and up, dimming to specks, and a few fat ones that sink.
/// The pivot is at its top.
const coatSpores = VfxEffect(
  name: 'coat_spores',
  frames: 48,
  fps: 15,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.6,
  pivotY: 0.5,
  anchor: 'head',
  pixelScale: 1,
  seed: 929,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 0.9,
      height: 0.2,
      rate: 15,
      lifeMin: 1.3,
      lifeMax: 2.4,
      speedMin: 0.05,
      speedMax: 0.2,
      direction: 90,
      spread: 80,
      gravity: 0.02,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.012), Key(0.3, 0.026), Key(1, 0.01)],
      sizeJitter: 0.5,
      colour: _sporeColour,
      homeTint: _coatPoison,
      curl: 0.09,
      curlHz: 0.5,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.95,
      height: 0.1,
      offsetY: -0.1,
      rate: 5,
      lifeMin: 1.2,
      lifeMax: 2.0,
      speedMin: 0.02,
      speedMax: 0.08,
      direction: 270,
      spread: 40,
      gravity: -0.12,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.02), Key(0.5, 0.036), Key(1, 0.02)],
      sizeJitter: 0.4,
      colour: _sporeColour,
      homeTint: _coatPoison,
      curl: 0.05,
      curlHz: 0.7,
    ),
  ],
);

const _droolColour = [
  Key(0, 0x00F4FFB4),
  Key(0.05, 0xFFE4F890),
  Key(0.35, 0xFF9CE02A),
  Key(0.75, 0xFF3E5A18),
  Key(0.94, 0xE0181C10),
  Key(1, 0x00181C10),
];

/// Slime running out of a mouth: slow strings that stretch, let go and
/// fall. The pivot is at the mouth.
const mouthDrool = VfxEffect(
  name: 'mouth_drool',
  frames: 36,
  fps: 15,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1,
  pivotY: 0.78,
  anchor: 'head',
  pixelScale: 1,
  seed: 937,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 0.34,
      height: 0.03,
      rate: 7,
      lifeMin: 0.7,
      lifeMax: 1.1,
      speedMin: 0.02,
      speedMax: 0.05,
      direction: 270,
      spread: 8,
      gravity: -1.0,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.03), Key(0.4, 0.075), Key(1, 0.09)],
      sizeJitter: 0.35,
      colour: _droolColour,
      homeTint: _coatPoison,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.36,
      height: 0.03,
      rate: 9,
      lifeMin: 0.5,
      lifeMax: 0.9,
      speedMin: 0.01,
      speedMax: 0.04,
      direction: 270,
      spread: 20,
      gravity: -0.15,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.016), Key(0.7, 0.036), Key(1, 0.02)],
      sizeJitter: 0.4,
      colour: _droolColour,
      homeTint: _coatPoison,
    ),
  ],
);

/// The light in a creature's lightning by default.
const _coatCurrent = 0xFF4A8CFF;

const _snapColour = [
  Key(0, 0xFFFFFFFF),
  Key(0.25, 0xFFEAF6FF),
  Key(0.6, 0xFF4A8CFF),
  Key(0.9, 0xFF20348C),
  Key(1, 0x0020348C),
];

/// Current snapping off something now and then: a little fork and a few
/// white sparks that jump out and fall, a weaker one a while later, and
/// between them only a few dim specks of charge. The pivot is on its back.
const coatSparks = VfxEffect(
  name: 'coat_sparks',
  frames: 36,
  fps: 15,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.6,
  pivotY: 0.6,
  anchor: 'hips',
  pixelScale: 1,
  seed: 941,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 0.7,
      height: 0.14,
      burst: 5,
      burstAt: 0.3,
      lifeMin: 0.16,
      lifeMax: 0.4,
      speedMin: 0.5,
      speedMax: 1.3,
      direction: 90,
      spread: 170,
      gravity: -3.2,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.075), Key(1, 0.025)],
      sizeJitter: 0.5,
      colour: _snapColour,
      homeTint: _coatCurrent,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.7,
      height: 0.16,
      burst: 2,
      burstAt: 0.27,
      lifeMin: 0.1,
      lifeMax: 0.18,
      speedMin: 0.02,
      speedMax: 0.05,
      direction: 90,
      spread: 180,
      sprite: SpriteShape.bolt,
      size: [Key(0, 0.17), Key(1, 0.15)],
      sizeJitter: 0.4,
      colour: _snapColour,
      homeTint: _coatCurrent,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.8,
      height: 0.14,
      burst: 3,
      burstAt: 1.4,
      lifeMin: 0.14,
      lifeMax: 0.3,
      speedMin: 0.4,
      speedMax: 1.0,
      direction: 90,
      spread: 170,
      gravity: -3.2,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.06), Key(1, 0.02)],
      sizeJitter: 0.5,
      colour: _snapColour,
      homeTint: _coatCurrent,
    ),
    // (A few dim specks of charge clinging to it all the while.)
    Emitter(
      shape: EmitterShape.box,
      width: 0.7,
      height: 0.12,
      rate: 5,
      lifeMin: 0.9,
      lifeMax: 1.4,
      speedMin: 0.01,
      speedMax: 0.04,
      direction: 90,
      spread: 180,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.016), Key(0.5, 0.022), Key(1, 0.016)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xFF0C1230), Key(0.5, 0xFF20348C), Key(1, 0xFF0C1230)],
      homeTint: _coatCurrent,
    ),
  ],
);

const _moteColour = [
  Key(0, 0x00EAF6FF),
  Key(0.2, 0xFF20348C),
  Key(0.45, 0xFF4A8CFF),
  Key(0.55, 0xFFEAF6FF),
  Key(0.7, 0xFF4A8CFF),
  Key(0.92, 0xFF141E50),
  Key(1, 0x00141E50),
];

/// Lit specks hanging in the air round something with a light of its own,
/// the way they hang in deep water: each swells, shines once and goes out.
/// The pivot is in the middle of its body.
const coatMotes = VfxEffect(
  name: 'coat_motes',
  frames: 48,
  fps: 15,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.6,
  pivotY: 0.5,
  anchor: 'hips',
  pixelScale: 1,
  seed: 947,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 1.3,
      height: 1.1,
      rate: 9,
      lifeMin: 1.4,
      lifeMax: 2.6,
      speedMin: 0.01,
      speedMax: 0.05,
      direction: 90,
      spread: 180,
      gravity: 0.01,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.012), Key(0.5, 0.03), Key(1, 0.012)],
      sizeJitter: 0.5,
      colour: _moteColour,
      homeTint: _coatCurrent,
      curl: 0.05,
      curlHz: 0.4,
    ),
  ],
);

/// The group 'On a creature'.
const wornEffects = [
  coatEmbers,
  coatDrips,
  mouthFroth,
  coatSpores,
  mouthDrool,
  coatSparks,
  coatMotes,
];
