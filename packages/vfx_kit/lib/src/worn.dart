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

/// The group 'On a creature'.
const wornEffects = [coatEmbers];
