// The built-in effects. All values are hand-set here; nothing is loaded.
import 'effect.dart';
import 'smoke.dart';
import 'summon.dart';
import 'spells.dart';
import 'batch3.dart';
import 'batch4.dart';
import 'batch5.dart';
import 'blood_fx.dart';
import 'field.dart';
import 'fire.dart';
import 'magic.dart';
import 'racing.dart';
import 'road.dart';
import 'shooting.dart';
import 'status.dart';

/// Rising green and gold twinkles (looping, stand it at the feet).
const healSparkles = VfxEffect(
  name: 'heal_sparkles',
  frames: 18,
  fps: 12,
  loop: true,
  billboardMetres: 1.6,
  pivotY: 0.92,
  seed: 3,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 0.9,
      height: 0.15,
      rate: 7,
      lifeMin: 1.0,
      lifeMax: 1.4,
      speedMin: 0.7,
      speedMax: 1.1,
      direction: 90,
      spread: 16,
      gravity: 0.5,
      drag: 0.6,
      sprite: SpriteShape.star,
      size: [Key(0, 0.02), Key(0.2, 0.15), Key(0.75, 0.11), Key(1, 0.0)],
      sizeJitter: 0.35,
      colour: [
        Key(0, 0xFFF4FFE0),
        Key(0.35, 0xFF8CFF70),
        Key(0.8, 0xE0FFD84A),
        Key(1, 0x00FFC040),
      ],
      twinkle: 0.55,
      twinkleHz: 5,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.8,
      height: 0.1,
      rate: 14,
      lifeMin: 0.7,
      lifeMax: 1.1,
      speedMin: 0.9,
      speedMax: 1.4,
      direction: 90,
      spread: 10,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03), Key(1, 0.02)],
      colour: [Key(0, 0xC060FF60), Key(0.6, 0x9040E070), Key(1, 0x0020C060)],
    ),
  ],
);

/// White burst on impact: streaks, a flash and a shock ring (one-shot).
const hitSpark = VfxEffect(
  name: 'hit_spark',
  frames: 8,
  fps: 24,
  billboardMetres: 1.2,
  seed: 7,
  emitters: [
    Emitter(
      burst: 1,
      lifeMin: 0.09,
      lifeMax: 0.09,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.16), Key(1, 0.24)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00FFF0C0)],
    ),
    Emitter(
      burst: 1,
      lifeMin: 0.32,
      lifeMax: 0.32,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.12), Key(1, 0.5)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.4, 0x90FFF0B0), Key(1, 0x00FFD080)],
    ),
    Emitter(
      burst: 10,
      outward: true,
      lifeMin: 0.2,
      lifeMax: 0.34,
      speedMin: 4,
      speedMax: 7,
      drag: 7,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.28), Key(1, 0.08)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.4, 0xFFFFF0A0), Key(1, 0x00FF9030)],
    ),
  ],
);

/// Soft grey smoke puff (one-shot, alpha blended, dithered edges).
const smokePuff = VfxEffect(
  name: 'smoke_puff',
  frames: 12,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.4,
  pivotY: 0.62,
  seed: 4,
  emitters: [
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.12,
      burst: 10,
      outward: true,
      lifeMin: 0.72,
      lifeMax: 1.0,
      speedMin: 0.3,
      speedMax: 0.7,
      gravity: 0.35,
      drag: 2.5,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.08), Key(0.4, 0.19), Key(1, 0.26)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xF0E8E8F0), Key(0.5, 0xB0B8B8C8), Key(1, 0x00909AAC)],
      spinMin: 20,
      spinMax: 60,
    ),
  ],
);

/// Pulsing blue-violet magic ring with rising motes (looping).
const magicRing = VfxEffect(
  name: 'magic_ring',
  frames: 12,
  fps: 12,
  loop: true,
  billboardMetres: 1.4,
  seed: 5,
  emitters: [
    Emitter(
      rate: 2,
      lifeMin: 0.7,
      lifeMax: 0.7,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.36), Key(1, 0.5)],
      colour: [Key(0, 0x0060A0FF), Key(0.2, 0xD070C0FF), Key(1, 0x008040FF)],
    ),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.42,
      rate: 30,
      lifeMin: 0.5,
      lifeMax: 0.8,
      speedMin: 0.15,
      speedMax: 0.35,
      direction: 90,
      spread: 30,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.035), Key(1, 0.02)],
      colour: [Key(0, 0xFFC0F0FF), Key(0.5, 0xC060A0FF), Key(1, 0x00A040FF)],
    ),
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.35,
      rate: 5,
      lifeMin: 0.5,
      lifeMax: 0.7,
      sprite: SpriteShape.star,
      size: [Key(0, 0.02), Key(0.4, 0.1), Key(1, 0)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x40B080FF)],
      twinkle: 0.5,
      twinkleHz: 6,
    ),
  ],
);

/// Every built-in effect, in display order.
final vfxLibrary = [
  healSparkles,
  hitSpark,
  smokePuff,
  magicRing,
  ...smokeEffects,
  ...summonEffects,
  ...spellEffects,
  ...statusEffects,
  ...batch3Effects,
  ...batch3Field,
  ...batch4Effects,
  ...batch5Effects,
  ...magicEffects,
  ...fieldEffects,
  ...fireEffects,
  ...firePartEffects,
  ...roadEffects,
  ...racingEffects,
  ...bloodEffects,
  ...shootingEffects,
  ...wastelandEffects,
  ...moreEffects,
];
