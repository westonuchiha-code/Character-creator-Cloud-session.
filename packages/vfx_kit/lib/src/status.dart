// Status effect loops that sit on a character (pair with the status poses).
// All loop seamlessly (frames / fps = one cycle); pivot is noted on each.
import 'effect.dart';

/// Green bubbles rising off a poisoned body, from the hips up to about the
/// ribs. Pivot at the hips.
const poisonBubbles = VfxEffect(
  name: 'poison_bubbles',
  frames: 16,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.4,
  pivotY: 0.6,
  seed: 61,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 0.6,
      height: 0.2,
      offsetY: -0.08,
      rate: 14,
      lifeMin: 0.7,
      lifeMax: 1.1,
      speedMin: 0.25,
      speedMax: 0.45,
      direction: 90,
      spread: 20,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.04), Key(0.5, 0.09), Key(1, 0.11)],
      sizeJitter: 0.4,
      colour: [Key(0, 0xFFE8FF90), Key(0.8, 0xFFA8E848), Key(1, 0x0060C020)],
      curl: 0.05,
      curlHz: 1.2,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.6,
      height: 0.2,
      offsetY: -0.08,
      rate: 10,
      lifeMin: 0.5,
      lifeMax: 0.9,
      speedMin: 0.2,
      speedMax: 0.4,
      direction: 90,
      spread: 20,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.04), Key(1, 0.02)],
      colour: [Key(0, 0xFF90D840), Key(1, 0x0040A020)],
    ),
  ],
);

/// Floating Z letters drifting up and swaying. Pivot just above the head.
const sleepZzz = VfxEffect(
  name: 'sleep_zzz',
  frames: 24,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.2,
  pivotX: 0.35,
  pivotY: 0.85,
  seed: 62,
  emitters: [
    Emitter(
      rate: 1.5,
      lifeMin: 1.5,
      lifeMax: 1.5,
      speedMin: 0.35,
      speedMax: 0.35,
      direction: 60,
      sprite: SpriteShape.letterZ,
      size: [Key(0, 0.06), Key(0.5, 0.12), Key(1, 0.15)],
      colour: [Key(0, 0x00F0F8FF), Key(0.15, 0xFFF0F8FF), Key(0.75, 0xFFC8E0FF), Key(1, 0x00A0C0F0)],
      curl: 0.06,
      curlHz: 0.7,
    ),
  ],
);

/// Chunky stars circling the head, one lit after another. Pivot at the
/// head centre.
const stunStars = VfxEffect(
  name: 'stun_stars',
  frames: 16,
  fps: 12,
  loop: true,
  blend: BlendMode.additive,
  billboardMetres: 1.0,
  pivotY: 0.5,
  seed: 63,
  emitters: [
    Emitter(
      rate: 5.4,
      offsetX: -0.3,
      orbit: 0.3,
      orbitHz: 0.75,
      lifeMin: 1.2,
      lifeMax: 1.2,
      sprite: SpriteShape.star,
      size: [Key(0, 0.16), Key(0.8, 0.14), Key(1, 0.06)],
      colour: [Key(0, 0xFFFFFFC0), Key(0.25, 0xFFFFD848), Key(0.8, 0xB0D09020), Key(1, 0x00A06000)],
    ),
  ],
);

/// Dizzy spiral: a violet arm winding out from the head, with a bright
/// bead running along it. Pivot at the head.
const confuseSwirl = VfxEffect(
  name: 'confuse_swirl',
  frames: 16,
  fps: 12,
  loop: true,
  blend: BlendMode.additive,
  billboardMetres: 1.0,
  pivotY: 0.7,
  seed: 64,
  emitters: [
    Emitter(
      rate: 54,
      offsetX: -0.03,
      orbit: 0.03,
      orbitHz: 1.5,
      outward: true,
      lifeMin: 1.0,
      lifeMax: 1.0,
      speedMin: 0.32,
      speedMax: 0.32,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.035), Key(0.5, 0.05), Key(1, 0.04)],
      colour: [Key(0, 0xFFFF90F0), Key(0.6, 0xFFC070FF), Key(1, 0x006030C0)],
    ),
    Emitter(
      rate: 4,
      offsetX: -0.03,
      orbit: 0.03,
      orbitHz: 1.5,
      outward: true,
      lifeMin: 1.0,
      lifeMax: 1.0,
      speedMin: 0.32,
      speedMax: 0.32,
      sprite: SpriteShape.star,
      size: [Key(0, 0.06), Key(0.6, 0.11), Key(1, 0.07)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00D090FF)],
    ),
  ],
);

/// Orange embers and small flame tongues rising off a burning body. Pivot
/// at the waist.
const burnEmbers = VfxEffect(
  name: 'burn_embers',
  frames: 16,
  fps: 12,
  loop: true,
  blend: BlendMode.additive,
  billboardMetres: 1.6,
  pivotY: 0.65,
  seed: 65,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 0.5,
      height: 0.4,
      rate: 14,
      lifeMin: 0.5,
      lifeMax: 0.9,
      speedMin: 0.5,
      speedMax: 1.0,
      direction: 90,
      spread: 30,
      gravity: 0.5,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.09), Key(0.5, 0.07), Key(1, 0.02)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xFFFFF0A0), Key(0.35, 0xFFFFA030), Key(0.8, 0xE0E02810), Key(1, 0x00600808)],
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.6,
      height: 0.4,
      rate: 18,
      lifeMin: 0.6,
      lifeMax: 1.1,
      speedMin: 0.4,
      speedMax: 0.9,
      direction: 90,
      spread: 40,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03), Key(1, 0.015)],
      colour: [Key(0, 0xFFFFE080), Key(0.5, 0xFFFF7020), Key(1, 0x00C02000)],
      curl: 0.06,
      curlHz: 1.5,
    ),
  ],
);

/// Frost glints and falling ice flecks around a frozen body. Pivot at the
/// body centre.
const freezeFrost = VfxEffect(
  name: 'freeze_frost',
  frames: 16,
  fps: 12,
  loop: true,
  blend: BlendMode.additive,
  billboardMetres: 1.6,
  pivotY: 0.5,
  seed: 66,
  emitters: [
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.45,
      rate: 14,
      lifeMin: 0.4,
      lifeMax: 0.7,
      sprite: SpriteShape.star,
      size: [Key(0, 0.02), Key(0.4, 0.09), Key(1, 0)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xFFFFFFFF), Key(0.6, 0xFFA8E4FF), Key(1, 0x0080C0F0)],
      twinkle: 0.4,
      twinkleHz: 5,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.8,
      height: 0.1,
      offsetY: 0.5,
      rate: 8,
      lifeMin: 0.8,
      lifeMax: 1.2,
      speedMin: 0.1,
      speedMax: 0.3,
      direction: 270,
      gravity: -0.3,
      sprite: SpriteShape.shard,
      size: [Key(0, 0.07), Key(1, 0.05)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xFFFFFFFF), Key(0.7, 0xFFA8E4FF), Key(1, 0x0080C0F0)],
    ),
  ],
);

/// Status loops, in display order.
const statusEffects = [
  poisonBubbles,
  sleepZzz,
  stunStars,
  confuseSwirl,
  burnEmbers,
  freezeFrost,
];
