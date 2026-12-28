// Batch 6: plain battle magic and hits (no smoke): lightning striking down,
// a crackling lightning dome, a fire stream and a frost bolt (casts from the
// cast point), a glowing cast circle on the ground, an ice slash, an energy
// slash burst, an energy pillar, a spiky fire burst, a spiralling beam and a
// ring of fire. All additive. The cast circle, energy slash, energy pillar
// and spiral beam are authored white and carry a baked tint, so they can be
// recoloured with [magicTints].
import 'effect.dart';

const _bolt = [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFFFF4A0), Key(1, 0x00FFD840)];
const _boltGlow = [
  Key(0, 0x26FFF8C0),
  Key(0.5, 0x18FFE070),
  Key(1, 0x00FFC030),
];
const _spark = [Key(0, 0xFFFFFFFF), Key(0.4, 0xFFFFF0A0), Key(1, 0x00FF9030)];
const _arc = [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFB8DCFF), Key(1, 0x006878FF)];
const _flame = [
  Key(0, 0xFFFFFFE0),
  Key(0.2, 0xFFFFE070),
  Key(0.5, 0xFFFF8828),
  Key(0.8, 0xC0D83010),
  Key(1, 0x00801008),
];
const _ice = [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFB0E8FF), Key(1, 0x004898E8)];
const _frostMist = [
  Key(0, 0x60E8F8FF),
  Key(0.5, 0x3090C8F0),
  Key(1, 0x004890E0),
];

// White-to-grey keys for the tintable effects: the tint colours them, and
// where they pile up they burn to white.
const _hot = [Key(0, 0xFFFFFFFF), Key(0.4, 0xFFE0E0E0), Key(1, 0x00A0A0A0)];
const _soft = [Key(0, 0x60FFFFFF), Key(0.5, 0x40D0D0D0), Key(1, 0x00909090)];

/// Colours for the tintable magic (cast circle, energy slash and pillar,
/// spiral beam); each has one of these baked in as made.
const magicTints = {
  'gold': 0xFFFFC040,
  'red': 0xFFFF5030,
  'teal': 0xFF40FFD8,
  'violet': 0xFFC060FF,
  'blue': 0xFF5090FF,
  'white': 0xFFFFFFFF,
};

/// Lightning striking down from above onto the target: three jagged bolts
/// a beat apart, a ground flash, sparks and crackles. Pivot at the feet;
/// the bolts are about 2.3 m tall.
const lightningStrike = VfxEffect(
  name: 'lightning_strike',
  frames: 12,
  fps: 20,
  billboardMetres: 2.6,
  pivotY: 0.92,
  seed: 131,
  emitters: [
    // Glow down the column while a bolt is lit.
    Emitter(
      shape: EmitterShape.box,
      width: 0.08,
      height: 2.0,
      offsetY: 1.05,
      burst: 14,
      lifeMin: 0.16,
      lifeMax: 0.22,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.16), Key(1, 0.08)],
      colour: _boltGlow,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.08,
      height: 2.0,
      offsetY: 1.05,
      burst: 12,
      burstAt: 0.2,
      lifeMin: 0.14,
      lifeMax: 0.2,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.14), Key(1, 0.06)],
      colour: _boltGlow,
    ),
    // The bolts: one, a second beside it, then the main one again.
    Emitter(
      burst: 1,
      lifeMin: 0.12,
      lifeMax: 0.12,
      sprite: SpriteShape.bolt,
      size: [Key(0, 1.15)],
      colour: _bolt,
    ),
    Emitter(
      burst: 1,
      burstAt: 0.1,
      offsetX: 0.1,
      lifeMin: 0.1,
      lifeMax: 0.1,
      sprite: SpriteShape.bolt,
      size: [Key(0, 1.1)],
      colour: _bolt,
    ),
    Emitter(
      burst: 1,
      burstAt: 0.2,
      offsetX: -0.06,
      lifeMin: 0.16,
      lifeMax: 0.16,
      sprite: SpriteShape.bolt,
      size: [Key(0, 1.2)],
      colour: _bolt,
    ),
    // Ground flash.
    Emitter(
      burst: 1,
      lifeMin: 0.3,
      lifeMax: 0.3,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.2), Key(0.3, 0.16), Key(1, 0.06)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.3, 0xC0FFF0A0), Key(1, 0x00FFC040)],
    ),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.2,
      flatten: 0.3,
      burst: 30,
      burstAt: 0.02,
      outward: true,
      lifeMin: 0.3,
      lifeMax: 0.4,
      speedMin: 1.4,
      speedMax: 2.2,
      drag: 4,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.04), Key(1, 0.015)],
      colour: _spark,
    ),
    // Sparks thrown up and falling.
    Emitter(
      burst: 14,
      burstAt: 0.02,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 2.0,
      speedMax: 4.0,
      direction: 90,
      spread: 150,
      drag: 1.5,
      gravity: -7,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.14), Key(1, 0.05)],
      colour: _spark,
    ),
    // Crackles round the feet.
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.35,
      flatten: 0.5,
      offsetY: 0.12,
      rate: 40,
      emitFor: 0.45,
      lifeMin: 0.06,
      lifeMax: 0.1,
      speedMin: 0.1,
      speedMax: 0.3,
      spread: 360,
      sprite: SpriteShape.zap,
      size: [Key(0, 0.16), Key(1, 0.12)],
      colour: _bolt,
    ),
  ],
);

/// A crackling sphere of lightning round the caster (looping): a shimmering
/// rim, a bright band round its middle, arcs jumping out of it and inside
/// it, motes. Pivot at the hips; about 2 m across.
const lightningDome = VfxEffect(
  name: 'lightning_dome',
  frames: 16,
  fps: 16,
  loop: true,
  billboardMetres: 2.6,
  seed: 132,
  emitters: [
    // Faint body.
    Emitter(
      rate: 4,
      lifeMin: 0.5,
      lifeMax: 0.5,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.9)],
      colour: [Key(0, 0x00203080), Key(0.5, 0x22304CB0), Key(1, 0x00203080)],
    ),
    // The rim: overlapping rings of slightly different sizes.
    Emitter(
      rate: 18,
      lifeMin: 0.3,
      lifeMax: 0.5,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.96)],
      sizeJitter: 0.05,
      colour: [Key(0, 0x0090C0FF), Key(0.4, 0x2C90C0FF), Key(1, 0x006070FF)],
      twinkle: 0.5,
      twinkleHz: 9,
    ),
    // The band round its middle (a ring seen from just above).
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.9,
      flatten: 0.2,
      rate: 220,
      lifeMin: 0.12,
      lifeMax: 0.2,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03), Key(1, 0.015)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xC0A8D8FF), Key(1, 0x006080FF)],
    ),
    // Arcs jumping out of the rim.
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.94,
      rate: 34,
      outward: true,
      lifeMin: 0.06,
      lifeMax: 0.12,
      speedMin: 0.4,
      speedMax: 0.8,
      sprite: SpriteShape.zap,
      size: [Key(0, 0.26), Key(1, 0.2)],
      colour: _arc,
    ),
    // Arcs crawling inside.
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.8,
      rate: 22,
      lifeMin: 0.06,
      lifeMax: 0.1,
      speedMin: 0.1,
      speedMax: 0.2,
      spread: 360,
      sprite: SpriteShape.zap,
      size: [Key(0, 0.2)],
      colour: _arc,
    ),
    // Motes drifting off.
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.9,
      rate: 14,
      outward: true,
      lifeMin: 0.5,
      lifeMax: 0.8,
      speedMin: 0.2,
      speedMax: 0.5,
      sprite: SpriteShape.star,
      size: [Key(0, 0.02), Key(0.3, 0.07), Key(1, 0)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x406080FF)],
      twinkle: 0.6,
      twinkleHz: 8,
    ),
  ],
);

/// A roaring stream of fire from the cast point, aimed right: flame
/// tongues stretched by their speed, a hot core and embers. Reaches
/// 2.5 m; pivot at the cast point.
const fireStream = VfxEffect(
  name: 'fire_stream',
  frames: 18,
  fps: 16,
  billboardMetres: 3.0,
  pivotX: 0.06,
  pivotY: 0.55,
  seed: 133,
  aimDegrees: 0,
  anchor: 'castPoint',
  reachMetres: 2.5,
  travelSeconds: 0.38,
  emitters: [
    // Hot core.
    Emitter(
      rate: 60,
      emitFor: 0.6,
      lifeMin: 0.25,
      lifeMax: 0.35,
      speedMin: 6,
      speedMax: 7,
      direction: 0,
      spread: 4,
      drag: 1.2,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.06), Key(1, 0.16)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xE0FFE890), Key(1, 0x00FF9030)],
    ),
    // Flame tongues, widening as they go.
    Emitter(
      rate: 70,
      emitFor: 0.6,
      lifeMin: 0.4,
      lifeMax: 0.55,
      speedMin: 5.5,
      speedMax: 7,
      direction: 0,
      spread: 14,
      drag: 1.6,
      gravity: 1.2,
      sprite: SpriteShape.flame,
      stretch: 0.08,
      size: [Key(0, 0.1), Key(0.5, 0.36), Key(1, 0.5)],
      sizeJitter: 0.3,
      colour: _flame,
    ),
    // Embers.
    Emitter(
      rate: 30,
      emitFor: 0.6,
      lifeMin: 0.35,
      lifeMax: 0.6,
      speedMin: 5,
      speedMax: 7.5,
      direction: 0,
      spread: 24,
      drag: 1.4,
      gravity: 1.5,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.1), Key(1, 0.04)],
      colour: _spark,
    ),
  ],
);

/// A frost bolt: a spinning ice spike flies from the cast point to the
/// target (aimed right, 2.5 m in about 0.3 s), leaving a trail of frost
/// glints and flakes.
const frostBolt = VfxEffect(
  name: 'frost_bolt',
  frames: 10,
  fps: 20,
  billboardMetres: 2.9,
  pivotX: 0.06,
  pivotY: 0.55,
  seed: 134,
  aimDegrees: 0,
  anchor: 'castPoint',
  reachMetres: 2.5,
  travelSeconds: 0.31,
  emitters: [
    // Cast flash.
    Emitter(
      burst: 1,
      lifeMin: 0.12,
      lifeMax: 0.12,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.14), Key(1, 0.04)],
      colour: _ice,
    ),
    // Glow round the head.
    Emitter(
      burst: 1,
      lifeMin: 0.32,
      lifeMax: 0.32,
      speedMin: 8,
      speedMax: 8,
      direction: 0,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.2)],
      colour: [Key(0, 0x80C0E8FF), Key(0.9, 0x80C0E8FF), Key(1, 0x0080C0FF)],
    ),
    // The spike, with two fading copies behind it.
    Emitter(
      burst: 1,
      lifeMin: 0.32,
      lifeMax: 0.32,
      speedMin: 8,
      speedMax: 8,
      direction: 0,
      sprite: SpriteShape.shard,
      size: [Key(0, 0.36)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.9, 0xFFD0F0FF), Key(1, 0x0080C0FF)],
      trail: 2,
      trailGap: 0.02,
    ),
    // Frost left in the air behind it.
    Emitter(
      rate: 120,
      emitFor: 0.31,
      drift: 8,
      lifeMin: 0.15,
      lifeMax: 0.3,
      speedMin: 0.2,
      speedMax: 0.6,
      spread: 360,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.1), Key(1, 0.04)],
      colour: [Key(0, 0xA0E8F8FF), Key(0.5, 0x6090C8F0), Key(1, 0x004890E0)],
    ),
    Emitter(
      rate: 40,
      emitFor: 0.31,
      drift: 8,
      lifeMin: 0.2,
      lifeMax: 0.4,
      speedMin: 0.3,
      speedMax: 0.8,
      spread: 360,
      gravity: -1.5,
      sprite: SpriteShape.star,
      size: [Key(0, 0.1), Key(1, 0.03)],
      colour: _ice,
      twinkle: 0.5,
      twinkleHz: 10,
    ),
    // Flakes of ice spinning off.
    Emitter(
      rate: 18,
      emitFor: 0.31,
      drift: 8,
      lifeMin: 0.2,
      lifeMax: 0.35,
      speedMin: 0.6,
      speedMax: 1.4,
      direction: 180,
      spread: 120,
      gravity: -3,
      sprite: SpriteShape.shard,
      size: [Key(0, 0.09), Key(1, 0.05)],
      colour: _ice,
    ),
  ],
);

/// A glowing circle on the ground round the caster's feet (looping): a
/// bright sparkling outer ring, a thinner inner ring, a faint glow between
/// and motes rising from the rim. Drawn as the ground looks from a game
/// camera (flattened to about a third). White, tinted gold as made.
const _castCircle = VfxEffect(
  name: 'cast_circle',
  frames: 12,
  fps: 12,
  loop: true,
  billboardMetres: 1.8,
  pivotY: 0.6,
  seed: 135,
  emitters: [
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.62,
      flatten: 0.32,
      rate: 40,
      lifeMin: 0.4,
      lifeMax: 0.6,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.22)],
      colour: [Key(0, 0x00FFFFFF), Key(0.5, 0x0CFFFFFF), Key(1, 0x00FFFFFF)],
    ),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.7,
      flatten: 0.32,
      rate: 300,
      lifeMin: 0.2,
      lifeMax: 0.3,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03)],
      colour: _hot,
      twinkle: 0.25,
      twinkleHz: 10,
    ),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.56,
      flatten: 0.32,
      rate: 150,
      lifeMin: 0.2,
      lifeMax: 0.3,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.016)],
      colour: [Key(0, 0xC0FFFFFF), Key(1, 0x00A0A0A0)],
    ),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.7,
      flatten: 0.32,
      rate: 16,
      lifeMin: 0.6,
      lifeMax: 0.9,
      speedMin: 0.3,
      speedMax: 0.6,
      direction: 90,
      spread: 10,
      sprite: SpriteShape.star,
      size: [Key(0, 0.02), Key(0.3, 0.06), Key(1, 0)],
      colour: _hot,
      twinkle: 0.5,
      twinkleHz: 7,
    ),
  ],
);

/// The cast circle for round something big (a car, a boss): the ring
/// alone, as seen from above, to be laid flat on the ground
/// ([VfxEffect.flat]), so what stands in it hides its far side. Its
/// sparks are [castCircleRise]. 1.4 m across; scale it to go round.
const _castCircleFlat = VfxEffect(
  name: 'cast_circle_flat',
  frames: 12,
  fps: 12,
  loop: true,
  billboardMetres: 1.8,
  flat: true,
  seed: 137,
  emitters: [
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.62,
      rate: 130,
      lifeMin: 0.4,
      lifeMax: 0.6,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.22)],
      colour: [Key(0, 0x00FFFFFF), Key(0.5, 0x0CFFFFFF), Key(1, 0x00FFFFFF)],
    ),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.7,
      rate: 1500,
      lifeMin: 0.2,
      lifeMax: 0.3,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.036)],
      colour: _hot,
      twinkle: 0.25,
      twinkleHz: 10,
    ),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.56,
      rate: 700,
      lifeMin: 0.2,
      lifeMax: 0.3,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.02)],
      colour: [Key(0, 0xC0FFFFFF), Key(1, 0x00A0A0A0)],
    ),
  ],
);

/// The sparks rising off a cast circle's ring: a few, over one short
/// stretch of it. Stand several round [castCircleFlat], upright, so each
/// is in front of or behind what is in the circle.
const _castCircleRise = VfxEffect(
  name: 'cast_circle_rise',
  frames: 12,
  fps: 12,
  loop: true,
  billboardMetres: 0.9,
  pivotY: 0.9,
  seed: 138,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 0.5,
      rate: 5,
      lifeMin: 0.6,
      lifeMax: 0.9,
      speedMin: 0.4,
      speedMax: 0.8,
      direction: 90,
      spread: 6,
      sprite: SpriteShape.star,
      size: [Key(0, 0.03), Key(0.3, 0.08), Key(1, 0)],
      colour: _hot,
      twinkle: 0.5,
      twinkleHz: 7,
    ),
  ],
);

/// An icy sword cut: a white-blue arc that hangs a moment, ice shards and
/// glints thrown off it, a breath of frost. Pivot at the middle of the cut.
const iceSlash = VfxEffect(
  name: 'ice_slash',
  frames: 14,
  fps: 24,
  billboardMetres: 1.8,
  seed: 136,
  emitters: [
    Emitter(
      rate: 160,
      emitFor: 0.13,
      orbit: 0.9,
      orbitHz: 1.46,
      offsetX: -0.45,
      offsetY: -0.5,
      lifeMin: 0.3,
      lifeMax: 0.36,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.18), Key(1, 0.08)],
      colour: _frostMist,
    ),
    Emitter(
      rate: 300,
      emitFor: 0.13,
      orbit: 0.9,
      orbitHz: 1.46,
      offsetX: -0.45,
      offsetY: -0.5,
      lifeMin: 0.3,
      lifeMax: 0.38,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.11), Key(0.5, 0.08), Key(1, 0.015)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.45, 0xFFC8ECFF), Key(1, 0x005098E8)],
    ),
    // Shards flung off the arc.
    Emitter(
      rate: 90,
      emitFor: 0.13,
      orbit: 0.9,
      orbitHz: 1.46,
      offsetX: -0.45,
      offsetY: -0.5,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 1.2,
      speedMax: 2.8,
      direction: 40,
      spread: 150,
      drag: 1.5,
      gravity: -4,
      sprite: SpriteShape.shard,
      size: [Key(0, 0.08), Key(1, 0.05)],
      sizeJitter: 0.4,
      colour: _ice,
    ),
    // Glints.
    Emitter(
      rate: 50,
      emitFor: 0.15,
      orbit: 0.9,
      orbitHz: 1.46,
      offsetX: -0.45,
      offsetY: -0.5,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 0.2,
      speedMax: 0.6,
      spread: 360,
      sprite: SpriteShape.star,
      size: [Key(0, 0.03), Key(0.3, 0.09), Key(1, 0)],
      colour: _ice,
      twinkle: 0.5,
      twinkleHz: 9,
    ),
  ],
);

/// A burst of energy where a blow lands: a white flash, long rays and
/// curling filaments thrown out round it, a cut across it and a ring.
/// White, tinted violet as made. Pivot at the point of impact.
const _energySlash = VfxEffect(
  name: 'energy_slash',
  frames: 11,
  fps: 20,
  billboardMetres: 2.0,
  seed: 137,
  emitters: [
    Emitter(
      burst: 1,
      lifeMin: 0.16,
      lifeMax: 0.16,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.28), Key(1, 0.4)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00C0C0C0)],
    ),
    Emitter(
      burst: 1,
      burstAt: 0.03,
      lifeMin: 0.3,
      lifeMax: 0.3,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.15), Key(1, 0.7)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.4, 0x90E0E0E0), Key(1, 0x00A0A0A0)],
    ),
    // Rays.
    Emitter(
      burst: 30,
      outward: true,
      lifeMin: 0.25,
      lifeMax: 0.45,
      speedMin: 4,
      speedMax: 8,
      drag: 7,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.75), Key(1, 0.25)],
      sizeJitter: 0.4,
      colour: _hot,
    ),
    // Curling filaments.
    Emitter(
      burst: 16,
      burstAt: 0.02,
      outward: true,
      lifeMin: 0.35,
      lifeMax: 0.5,
      speedMin: 2,
      speedMax: 3.2,
      drag: 3,
      curl: 0.22,
      curlHz: 1.4,
      trail: 5,
      trailGap: 0.025,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.06), Key(1, 0.02)],
      colour: _hot,
    ),
    // The cut: a short arc across the burst.
    Emitter(
      rate: 260,
      emitFor: 0.08,
      orbit: 0.8,
      orbitHz: 1.6,
      offsetX: -0.55,
      offsetY: -0.35,
      lifeMin: 0.2,
      lifeMax: 0.26,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.07), Key(1, 0.015)],
      colour: _hot,
    ),
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.5,
      burst: 12,
      burstAt: 0.05,
      lifeMin: 0.25,
      lifeMax: 0.45,
      speedMin: 0.2,
      speedMax: 0.5,
      spread: 360,
      sprite: SpriteShape.star,
      size: [Key(0, 0.03), Key(0.3, 0.08), Key(1, 0)],
      colour: _hot,
      twinkle: 0.5,
      twinkleHz: 9,
    ),
  ],
);

/// A pillar of energy bursting up from the ground under the target: a
/// white-hot base, rays and sparkles streaming up about 2.3 m, crackles.
/// White, tinted violet-pink as made. Pivot at the feet.
const _energyPillar = VfxEffect(
  name: 'energy_pillar',
  frames: 18,
  fps: 16,
  billboardMetres: 2.6,
  pivotY: 0.92,
  seed: 138,
  emitters: [
    // Glow at the base.
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.3,
      flatten: 0.35,
      rate: 30,
      emitFor: 0.8,
      lifeMin: 0.2,
      lifeMax: 0.3,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.2), Key(1, 0.1)],
      colour: _soft,
    ),
    // The body: rising rays.
    Emitter(
      shape: EmitterShape.box,
      width: 0.7,
      rate: 110,
      emitFor: 0.75,
      lifeMin: 0.3,
      lifeMax: 0.45,
      speedMin: 5,
      speedMax: 7,
      direction: 90,
      spread: 3,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.35), Key(0.5, 0.5), Key(1, 0.2)],
      sizeJitter: 0.4,
      colour: _hot,
    ),
    // Soft glow up the column.
    Emitter(
      shape: EmitterShape.box,
      width: 0.5,
      rate: 50,
      emitFor: 0.75,
      lifeMin: 0.35,
      lifeMax: 0.45,
      speedMin: 4.5,
      speedMax: 6,
      direction: 90,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.12), Key(1, 0.18)],
      colour: _soft,
    ),
    // Sparkles.
    Emitter(
      shape: EmitterShape.box,
      width: 0.8,
      rate: 40,
      emitFor: 0.8,
      lifeMin: 0.4,
      lifeMax: 0.7,
      speedMin: 1.5,
      speedMax: 3.5,
      direction: 90,
      spread: 10,
      drag: 1,
      sprite: SpriteShape.star,
      size: [Key(0, 0.03), Key(0.3, 0.08), Key(1, 0)],
      colour: _hot,
      twinkle: 0.6,
      twinkleHz: 9,
    ),
    // Crackles in it.
    Emitter(
      shape: EmitterShape.box,
      width: 0.5,
      height: 1.6,
      offsetY: 0.9,
      rate: 16,
      emitFor: 0.75,
      lifeMin: 0.06,
      lifeMax: 0.1,
      speedMin: 0.1,
      speedMax: 0.2,
      direction: 90,
      spread: 60,
      sprite: SpriteShape.zap,
      size: [Key(0, 0.18)],
      colour: _hot,
    ),
  ],
);

/// A spiky ball of fire where a hit lands: flame spikes snapping out round
/// a hot core, a second smaller ring of spikes, embers. Pivot at the point
/// of impact.
const spikeBurst = VfxEffect(
  name: 'spike_burst',
  frames: 10,
  fps: 20,
  billboardMetres: 1.4,
  seed: 139,
  emitters: [
    Emitter(
      burst: 1,
      lifeMin: 0.32,
      lifeMax: 0.32,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.12), Key(0.3, 0.2), Key(1, 0.08)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.3, 0xFFFFE070), Key(1, 0x00E04010)],
    ),
    Emitter(
      burst: 18,
      outward: true,
      lifeMin: 0.3,
      lifeMax: 0.4,
      speedMin: 1.6,
      speedMax: 2.2,
      drag: 14,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.1), Key(0.3, 0.24), Key(1, 0.14)],
      sizeJitter: 0.3,
      colour: _flame,
    ),
    Emitter(
      burst: 12,
      burstAt: 0.05,
      outward: true,
      lifeMin: 0.2,
      lifeMax: 0.3,
      speedMin: 1.2,
      speedMax: 1.6,
      drag: 14,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.06), Key(0.3, 0.15), Key(1, 0.08)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.4, 0xFFFFE890), Key(1, 0x00FF8020)],
    ),
    Emitter(
      burst: 10,
      burstAt: 0.03,
      outward: true,
      lifeMin: 0.25,
      lifeMax: 0.4,
      speedMin: 2.5,
      speedMax: 4,
      drag: 3,
      gravity: -3,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.1), Key(1, 0.04)],
      colour: _spark,
    ),
  ],
);

/// A beam from the cast point with a ribbon spiralling round it, aimed
/// right: the front reaches 2.5 m in about 0.4 s, holds, then fades.
/// White, tinted teal as made.
const _spiralBeam = VfxEffect(
  name: 'spiral_beam',
  frames: 12,
  fps: 16,
  billboardMetres: 3.0,
  pivotX: 0.06,
  pivotY: 0.55,
  seed: 140,
  aimDegrees: 0,
  anchor: 'castPoint',
  reachMetres: 2.5,
  travelSeconds: 0.42,
  emitters: [
    // The beam's core.
    Emitter(
      rate: 320,
      emitFor: 0.42,
      drift: 6,
      lifeMin: 0.4,
      lifeMax: 0.5,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.035), Key(1, 0.02)],
      colour: _hot,
    ),
    Emitter(
      rate: 160,
      emitFor: 0.42,
      drift: 6,
      lifeMin: 0.35,
      lifeMax: 0.45,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.1), Key(1, 0.05)],
      colour: _soft,
    ),
    // Two ribbons winding round it.
    Emitter(
      rate: 320,
      emitFor: 0.42,
      drift: 6,
      orbit: 0.26,
      orbitHz: 3.2,
      offsetY: 0,
      lifeMin: 0.3,
      lifeMax: 0.42,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.035), Key(1, 0.015)],
      colour: _hot,
    ),
    Emitter(
      rate: 320,
      emitFor: 0.42,
      drift: 6,
      orbit: -0.26,
      orbitHz: 3.2,
      lifeMin: 0.3,
      lifeMax: 0.42,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03), Key(1, 0.012)],
      colour: [Key(0, 0xC0FFFFFF), Key(1, 0x00A0A0A0)],
    ),
    // Flash at the hand and sparkles shed along it.
    Emitter(
      burst: 1,
      lifeMin: 0.2,
      lifeMax: 0.2,
      sprite: SpriteShape.star,
      size: [Key(0, 0.2), Key(1, 0.05)],
      colour: _hot,
    ),
    Emitter(
      rate: 40,
      emitFor: 0.45,
      drift: 6,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 0.2,
      speedMax: 0.6,
      spread: 360,
      sprite: SpriteShape.star,
      size: [Key(0, 0.02), Key(0.3, 0.07), Key(1, 0)],
      colour: _hot,
      twinkle: 0.5,
      twinkleHz: 9,
    ),
  ],
);

/// A ring of fire burning on the ground round the target (looping): flame
/// tongues licking up from a flattened ring, sparks swirling up inside it,
/// embers. Pivot at the feet.
const fireRing = VfxEffect(
  name: 'fire_ring',
  frames: 16,
  fps: 16,
  loop: true,
  billboardMetres: 2.0,
  pivotY: 0.72,
  seed: 141,
  emitters: [
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.75,
      flatten: 0.32,
      rate: 30,
      lifeMin: 0.35,
      lifeMax: 0.5,
      speedMin: 0.5,
      speedMax: 0.9,
      direction: 90,
      spread: 8,
      gravity: 1,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.08), Key(0.4, 0.17), Key(1, 0.08)],
      sizeJitter: 0.4,
      colour: _flame,
    ),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.75,
      flatten: 0.32,
      rate: 420,
      lifeMin: 0.15,
      lifeMax: 0.25,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.026), Key(1, 0.018)],
      colour: [Key(0, 0xFFFFF0B0), Key(0.5, 0xC0FF9030), Key(1, 0x00C02010)],
    ),
    // Sparks swirling up inside.
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.45,
      flatten: 0.32,
      rate: 6,
      lifeMin: 0.6,
      lifeMax: 0.9,
      speedMin: 0.8,
      speedMax: 1.3,
      direction: 90,
      spread: 30,
      curl: 0.22,
      curlHz: 1.2,
      trail: 6,
      trailGap: 0.03,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.04), Key(1, 0.015)],
      colour: _spark,
    ),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.75,
      flatten: 0.32,
      rate: 14,
      lifeMin: 0.5,
      lifeMax: 0.9,
      speedMin: 0.8,
      speedMax: 1.6,
      direction: 90,
      spread: 40,
      gravity: 0.5,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.02), Key(1, 0.01)],
      colour: _spark,
      twinkle: 0.5,
      twinkleHz: 8,
    ),
  ],
);

final castCircle = _castCircle.withTint(magicTints['gold']!);
final castCircleFlat = _castCircleFlat.withTint(magicTints['gold']!);
final castCircleRise = _castCircleRise.withTint(magicTints['gold']!);
final energySlash = _energySlash.withTint(magicTints['violet']!);
final energyPillar = _energyPillar.withTint(0xFFE070FF);
final spiralBeam = _spiralBeam.withTint(magicTints['teal']!);

/// The magic that can be recoloured with [magicTints].
final magicTintable = {
  'cast_circle',
  'cast_circle_flat',
  'cast_circle_rise',
  'energy_slash',
  'energy_pillar',
  'spiral_beam',
};

/// Batch 6, in display order (the Effects screen's Magic group).
final magicEffects = [
  lightningStrike,
  lightningDome,
  fireStream,
  frostBolt,
  castCircle,
  castCircleFlat,
  castCircleRise,
  fireRing,
  iceSlash,
  energySlash,
  energyPillar,
  spikeBurst,
  spiralBeam,
];

/// Every tintable magic effect in each of [magicTints] (preview rows).
List<VfxEffect> magicVariants() => [
  for (final fx in magicEffects)
    if (magicTintable.contains(fx.name))
      for (final e in magicTints.entries) fx.withTint(e.value, suffix: e.key),
];
