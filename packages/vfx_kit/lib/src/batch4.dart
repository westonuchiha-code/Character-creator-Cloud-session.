// Batch 4: big tiers for the other vape spells, status-on-hit flashes, item
// effects and a few combat misc. All one-shots; anchors are in anchors.dart.
import 'batch3.dart';
import 'effect.dart';
import 'spells.dart';

final vapeWindBig = bigTier(vapeWind, 'vape_wind_big', 86);
final vapeHolyBig = bigTier(vapeHoly, 'vape_holy_big', 87);
final vapeDarkBig = bigTier(vapeDark, 'vape_dark_big', 88);
final vapePoisonBig = bigTier(vapePoison, 'vape_poison_big', 89);

const _greenHot = [Key(0, 0xFFF4FFC0), Key(0.5, 0xFF90E040), Key(1, 0x0030A020)];
const _violetHot = [Key(0, 0xFFFFE0FF), Key(0.5, 0xFFC070FF), Key(1, 0x006030C0)];
const _goldHot = [Key(0, 0xFFFFFFE0), Key(0.5, 0xFFFFD848), Key(1, 0x00D07000)];
const _fireHot = [Key(0, 0xFFFFFFE0), Key(0.4, 0xFFFFA030), Key(1, 0x00D02000)];
const _iceHot = [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFA8E4FF), Key(1, 0x004890E0)];
const _dreamHot = [Key(0, 0xFFE8F0FF), Key(0.5, 0xFF90A8FF), Key(1, 0x004050C0)];

/// Poison landing: green splash with bubbles popping up. Pivot at the chest.
const poisonHit = VfxEffect(
  name: 'poison_hit',
  frames: 10,
  fps: 20,
  billboardMetres: 1.2,
  seed: 91,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.12, lifeMax: 0.12, size: [Key(0, 0.2), Key(1, 0.3)], colour: _greenHot),
    Emitter(burst: 1, lifeMin: 0.34, lifeMax: 0.34, sprite: SpriteShape.ring, size: [Key(0, 0.1), Key(1, 0.46)], colour: _greenHot),
    Emitter(
      burst: 9,
      outward: true,
      lifeMin: 0.25,
      lifeMax: 0.4,
      speedMin: 0.8,
      speedMax: 1.8,
      drag: 3,
      gravity: -0.6,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.07), Key(1, 0.02)],
      colour: _greenHot,
    ),
    Emitter(
      burst: 5,
      burstAt: 0.05,
      lifeMin: 0.3,
      lifeMax: 0.45,
      speedMin: 0.3,
      speedMax: 0.8,
      direction: 90,
      spread: 90,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.04), Key(1, 0.1)],
      colour: [Key(0, 0xFFE8FF90), Key(1, 0x0060C020)],
    ),
  ],
);

/// Sleep landing: a soft blue ring and small Z letters floating up. Pivot
/// just above the head.
const sleepHit = VfxEffect(
  name: 'sleep_hit',
  frames: 11,
  fps: 18,
  billboardMetres: 1.0,
  seed: 92,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.12, lifeMax: 0.12, size: [Key(0, 0.14), Key(1, 0.24)], colour: _dreamHot),
    Emitter(burst: 1, lifeMin: 0.4, lifeMax: 0.4, sprite: SpriteShape.ring, size: [Key(0, 0.08), Key(1, 0.38)], colour: _dreamHot),
    Emitter(
      burst: 3,
      burstAt: 0.04,
      lifeMin: 0.45,
      lifeMax: 0.55,
      speedMin: 0.35,
      speedMax: 0.5,
      direction: 70,
      spread: 50,
      sprite: SpriteShape.letterZ,
      size: [Key(0, 0.06), Key(0.5, 0.12), Key(1, 0.1)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.6, 0xFFB8C8FF), Key(1, 0x006078D0)],
      curl: 0.04,
      curlHz: 1.0,
    ),
    Emitter(
      burst: 6,
      outward: true,
      lifeMin: 0.3,
      lifeMax: 0.45,
      speedMin: 0.3,
      speedMax: 0.7,
      drag: 2,
      gravity: -0.5,
      sprite: SpriteShape.star,
      size: [Key(0, 0.02), Key(0.3, 0.07), Key(1, 0)],
      colour: _dreamHot,
      twinkle: 0.5,
      twinkleHz: 6,
    ),
  ],
);

/// Stun landing: a hard yellow flash and stars knocked out in a ring. Pivot
/// at the head.
const stunHit = VfxEffect(
  name: 'stun_hit',
  frames: 9,
  fps: 20,
  billboardMetres: 1.1,
  seed: 93,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.12, lifeMax: 0.12, sprite: SpriteShape.star, size: [Key(0, 0.2), Key(1, 0.4)], colour: _goldHot),
    Emitter(burst: 1, lifeMin: 0.3, lifeMax: 0.3, sprite: SpriteShape.ring, size: [Key(0, 0.1), Key(1, 0.44)], colour: _goldHot),
    Emitter(
      burst: 6,
      outward: true,
      lifeMin: 0.3,
      lifeMax: 0.42,
      speedMin: 1.0,
      speedMax: 1.6,
      drag: 2.5,
      gravity: -0.8,
      sprite: SpriteShape.star,
      size: [Key(0, 0.14), Key(0.6, 0.12), Key(1, 0.03)],
      colour: [Key(0, 0xFFFFFFC0), Key(0.4, 0xFFFFD848), Key(1, 0x00A06000)],
      spinMin: 120,
      spinMax: 240,
    ),
  ],
);

/// Confuse landing: a violet ring and a spiral flung off the head. Pivot at
/// the head.
const confuseHit = VfxEffect(
  name: 'confuse_hit',
  frames: 12,
  fps: 20,
  billboardMetres: 1.1,
  seed: 94,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.12, lifeMax: 0.12, size: [Key(0, 0.14), Key(1, 0.26)], colour: _violetHot),
    Emitter(burst: 1, lifeMin: 0.36, lifeMax: 0.36, sprite: SpriteShape.ring, size: [Key(0, 0.08), Key(1, 0.42)], colour: _violetHot),
    Emitter(
      rate: 90,
      emitFor: 0.25,
      offsetX: -0.03,
      orbit: 0.03,
      orbitHz: 3,
      outward: true,
      lifeMin: 0.34,
      lifeMax: 0.4,
      speedMin: 0.9,
      speedMax: 0.9,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.05), Key(1, 0.02)],
      colour: _violetHot,
    ),
    Emitter(
      burst: 4,
      burstAt: 0.06,
      outward: true,
      lifeMin: 0.3,
      lifeMax: 0.4,
      speedMin: 0.5,
      speedMax: 0.9,
      drag: 2,
      sprite: SpriteShape.star,
      size: [Key(0, 0.04), Key(0.4, 0.1), Key(1, 0)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00D090FF)],
    ),
  ],
);

/// Burn landing: an orange flash with flame tongues and embers thrown off.
/// Pivot at the chest.
const burnHit = VfxEffect(
  name: 'burn_hit',
  frames: 10,
  fps: 20,
  billboardMetres: 1.2,
  seed: 95,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.12, lifeMax: 0.12, size: [Key(0, 0.2), Key(1, 0.32)], colour: _fireHot),
    Emitter(burst: 1, lifeMin: 0.3, lifeMax: 0.3, sprite: SpriteShape.ring, size: [Key(0, 0.1), Key(1, 0.44)], colour: _fireHot),
    Emitter(
      burst: 6,
      outward: true,
      lifeMin: 0.25,
      lifeMax: 0.38,
      speedMin: 1.0,
      speedMax: 1.8,
      drag: 3,
      gravity: 1.2,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.12), Key(1, 0.03)],
      colour: _fireHot,
    ),
    Emitter(
      burst: 8,
      burstAt: 0.03,
      outward: true,
      lifeMin: 0.3,
      lifeMax: 0.45,
      speedMin: 0.5,
      speedMax: 1.3,
      drag: 1.5,
      gravity: 0.8,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.04), Key(1, 0.01)],
      colour: [Key(0, 0xFFFFE090), Key(1, 0x00FF4010)],
    ),
  ],
);

/// Freeze landing: a white-blue flash and a spray of ice shards with a
/// frost ring. Pivot at the chest.
const freezeHit = VfxEffect(
  name: 'freeze_hit',
  frames: 10,
  fps: 20,
  billboardMetres: 1.2,
  seed: 96,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.12, lifeMax: 0.12, size: [Key(0, 0.2), Key(1, 0.32)], colour: _iceHot),
    Emitter(burst: 1, lifeMin: 0.32, lifeMax: 0.32, sprite: SpriteShape.ring, size: [Key(0, 0.1), Key(1, 0.46)], colour: _iceHot),
    Emitter(
      burst: 8,
      outward: true,
      lifeMin: 0.25,
      lifeMax: 0.4,
      speedMin: 1.2,
      speedMax: 2.0,
      drag: 3.5,
      sprite: SpriteShape.shard,
      size: [Key(0, 0.11), Key(1, 0.04)],
      colour: _iceHot,
    ),
    Emitter(
      burst: 5,
      burstAt: 0.05,
      shape: EmitterShape.circle,
      radius: 0.25,
      lifeMin: 0.3,
      lifeMax: 0.45,
      speedMin: 0.1,
      speedMax: 0.3,
      gravity: -0.4,
      sprite: SpriteShape.star,
      size: [Key(0, 0.02), Key(0.3, 0.08), Key(1, 0)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x0090D0FF)],
      twinkle: 0.5,
      twinkleHz: 6,
    ),
  ],
);

/// Rising sparkles around the chest with a soft halo; [halo] and [spark]
/// are the colour ramps of the glow and the motes.
VfxEffect _drinkGlow(String name, int seed, int haloRgb, List<Key<int>> spark) => VfxEffect(
      name: name,
      frames: 16,
      fps: 14,
      billboardMetres: 1.4,
      seed: seed,
      emitters: [
        Emitter(
          rate: 3,
          emitFor: 0.5,
          lifeMin: 0.7,
          lifeMax: 0.7,
          sprite: SpriteShape.dot,
          size: [Key(0, 0.18), Key(0.4, 0.3), Key(1, 0.2)],
          colour: [Key(0, haloRgb), Key(0.3, haloRgb | 0x48000000), Key(1, haloRgb)],
        ),
        Emitter(
          shape: EmitterShape.box,
          width: 0.5,
          height: 0.2,
          offsetY: -0.1,
          rate: 22,
          emitFor: 0.7,
          lifeMin: 0.5,
          lifeMax: 0.8,
          speedMin: 0.5,
          speedMax: 0.9,
          direction: 90,
          spread: 14,
          sprite: SpriteShape.star,
          size: [Key(0, 0.02), Key(0.25, 0.1), Key(1, 0)],
          sizeJitter: 0.3,
          colour: spark,
          twinkle: 0.5,
          twinkleHz: 6,
        ),
        Emitter(
          shape: EmitterShape.box,
          width: 0.4,
          height: 0.15,
          offsetY: -0.1,
          rate: 16,
          emitFor: 0.7,
          lifeMin: 0.4,
          lifeMax: 0.7,
          speedMin: 0.6,
          speedMax: 1.0,
          direction: 90,
          spread: 10,
          sprite: SpriteShape.dot,
          size: [Key(0, 0.035), Key(1, 0.015)],
          colour: spark,
        ),
      ],
    );

/// Potion: a soft pink halo and sparkles rising at the chest.
final potionDrinkGlow = _drinkGlow(
  'potion_drink_glow',
  101,
  0x00FF90B0,
  const [Key(0, 0xFFFFF0F4), Key(0.5, 0xFFFFA0C0), Key(1, 0x00FF6080)],
);

/// Ether: the same rise in blue.
final etherGlow = _drinkGlow(
  'ether_glow',
  102,
  0x0090C0FF,
  const [Key(0, 0xFFF0FAFF), Key(0.5, 0xFF90D0FF), Key(1, 0x004890FF)],
);

/// Elixir: a gold-white burst, two rings and a fountain of stars with pink
/// and blue sparks. Pivot at the chest.
const elixirBurst = VfxEffect(
  name: 'elixir_burst',
  frames: 13,
  fps: 16,
  billboardMetres: 1.6,
  seed: 103,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.16, lifeMax: 0.16, size: [Key(0, 0.18), Key(1, 0.42)], colour: _goldHot),
    Emitter(burst: 1, lifeMin: 0.5, lifeMax: 0.5, sprite: SpriteShape.ring, size: [Key(0, 0.1), Key(1, 0.7)], colour: _goldHot),
    Emitter(burst: 1, burstAt: 0.15, lifeMin: 0.5, lifeMax: 0.5, sprite: SpriteShape.ring, size: [Key(0, 0.1), Key(1, 0.55)], colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00FFA0E0)]),
    Emitter(
      burst: 16,
      outward: true,
      lifeMin: 0.5,
      lifeMax: 0.8,
      speedMin: 0.8,
      speedMax: 1.6,
      drag: 2,
      gravity: -0.5,
      sprite: SpriteShape.star,
      size: [Key(0, 0.04), Key(0.25, 0.13), Key(1, 0)],
      sizeJitter: 0.3,
      colour: _goldHot,
      twinkle: 0.5,
      twinkleHz: 6,
    ),
    Emitter(
      burst: 10,
      burstAt: 0.08,
      outward: true,
      lifeMin: 0.5,
      lifeMax: 0.8,
      speedMin: 0.6,
      speedMax: 1.2,
      drag: 1.5,
      gravity: 0.4,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.05), Key(1, 0.015)],
      colour: [Key(0, 0xFFFFD0F0), Key(0.5, 0xFF90C8FF), Key(1, 0x004080FF)],
    ),
  ],
);

/// Phoenix Down: warm flame-coloured vapour billowing up, red-gold
/// feathers and little flames rising. Pivot at the feet (stand it under the
/// fallen).
const phoenixDownRise = VfxEffect(
  name: 'phoenix_down_rise',
  frames: 22,
  fps: 14,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.0,
  pivotY: 0.8,
  seed: 104,
  emitters: [
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.25,
      burst: 8,
      outward: true,
      lifeMin: 1.0,
      lifeMax: 1.3,
      speedMin: 0.2,
      speedMax: 0.5,
      drag: 1.4,
      gravity: 0.6,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.14), Key(0.4, 0.27), Key(1, 0.34)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xFFFFF0C0), Key(0.5, 0xF0FFA050), Key(1, 0x00D84020)],
      spinMin: 8,
      spinMax: 24,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.5,
      height: 0.05,
      rate: 14,
      emitFor: 0.9,
      lifeMin: 0.8,
      lifeMax: 1.2,
      speedMin: 0.6,
      speedMax: 1.4,
      direction: 90,
      spread: 22,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.1), Key(0.5, 0.13), Key(1, 0.02)],
      colour: [Key(0, 0xFFFFF4B0), Key(0.5, 0xFFFFA030), Key(1, 0x00E02010)],
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.7,
      height: 0.1,
      rate: 8,
      emitFor: 0.9,
      lifeMin: 0.9,
      lifeMax: 1.3,
      speedMin: 0.4,
      speedMax: 0.8,
      direction: 90,
      spread: 30,
      gravity: -0.1,
      drag: 0.5,
      sprite: SpriteShape.feather,
      size: [Key(0, 0.1), Key(0.3, 0.26), Key(1, 0.2)],
      sizeJitter: 0.2,
      colour: [Key(0, 0xFFFFF0D0), Key(0.5, 0xFFFFB050), Key(1, 0x00E04020)],
      spinMin: 25,
      spinMax: 50,
      curl: 0.1,
      curlHz: 1.0,
    ),
  ],
);

/// A thrown bomb going off: white-hot flash, a fat shock ring, fire tongues
/// and sparks. Pivot at the blast (stand it at the target's chest).
const bombThrowExplosion = VfxEffect(
  name: 'bomb_throw_explosion',
  frames: 11,
  fps: 20,
  billboardMetres: 2.0,
  seed: 105,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.14, lifeMax: 0.14, size: [Key(0, 0.3), Key(1, 0.5)], colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFFFE090), Key(1, 0x00FF8030)]),
    Emitter(burst: 1, lifeMin: 0.2, lifeMax: 0.2, size: [Key(0, 0.4), Key(1, 0.55)], colour: _fireHot),
    Emitter(burst: 1, lifeMin: 0.42, lifeMax: 0.42, sprite: SpriteShape.ring, size: [Key(0, 0.15), Key(1, 0.9)], colour: [Key(0, 0xFFFFFFFF), Key(0.4, 0xC0FFC060), Key(1, 0x00FF6020)]),
    Emitter(
      burst: 12,
      outward: true,
      lifeMin: 0.3,
      lifeMax: 0.5,
      speedMin: 1.5,
      speedMax: 3.0,
      drag: 3.5,
      gravity: 0.8,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.2), Key(0.6, 0.15), Key(1, 0.03)],
      colour: _fireHot,
    ),
    Emitter(
      burst: 14,
      outward: true,
      lifeMin: 0.25,
      lifeMax: 0.45,
      speedMin: 3,
      speedMax: 6,
      drag: 5,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.3), Key(1, 0.06)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.4, 0xFFFFE090), Key(1, 0x00FF7020)],
    ),
  ],
);

/// A missed swing: thin vapour swooshes and a few puffs. Aimed right; pivot
/// at the chest.
const missWhiff = VfxEffect(
  name: 'miss_whiff',
  frames: 9,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.2,
  seed: 106,
  aimDegrees: 0,
  emitters: [
    Emitter(
      burst: 3,
      offsetX: -0.35,
      lifeMin: 0.28,
      lifeMax: 0.36,
      speedMin: 3,
      speedMax: 4.5,
      direction: 0,
      spread: 14,
      drag: 4,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.5), Key(1, 0.1)],
      colour: [Key(0, 0xF0FFFFFF), Key(0.5, 0xA0D0E0F0), Key(1, 0x00B0C8E0)],
    ),
    Emitter(
      burst: 4,
      offsetX: -0.2,
      lifeMin: 0.3,
      lifeMax: 0.4,
      speedMin: 0.2,
      speedMax: 0.6,
      direction: 90,
      spread: 160,
      drag: 2,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.05), Key(1, 0.12)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xE0F0F4FF), Key(1, 0x00A0B4D0)],
    ),
  ],
);

/// A shield-flash ring snapping out around the whole body with hexagons
/// along it. Pivot at the chest.
const guardUp = VfxEffect(
  name: 'guard_up',
  frames: 10,
  fps: 18,
  billboardMetres: 2.2,
  seed: 107,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.5, lifeMax: 0.5, sprite: SpriteShape.ring, size: [Key(0, 0.5), Key(0.4, 0.85), Key(1, 0.95)], colour: [Key(0, 0xFFFFFFFF), Key(0.3, 0xFF90C8FF), Key(1, 0x004080FF)]),
    Emitter(burst: 1, burstAt: 0.05, lifeMin: 0.4, lifeMax: 0.4, sprite: SpriteShape.ring, size: [Key(0, 0.4), Key(1, 0.78)], colour: [Key(0, 0xC0E0F0FF), Key(1, 0x006090FF)]),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.8,
      burst: 8,
      lifeMin: 0.4,
      lifeMax: 0.5,
      sprite: SpriteShape.hex,
      size: [Key(0, 0.14), Key(0.5, 0.16), Key(1, 0.1)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFA0D0FF), Key(1, 0x004080FF)],
      spinMin: 40,
      spinMax: 80,
    ),
  ],
);

/// A parry turned back: a sharp warm star flash, a ring drawn inward, and
/// streaks flung out. Pivot at the chest.
const counterFlash = VfxEffect(
  name: 'counter_flash',
  frames: 10,
  fps: 22,
  billboardMetres: 1.5,
  seed: 108,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.2, lifeMax: 0.2, sprite: SpriteShape.star, size: [Key(0, 0.5), Key(1, 0.2)], colour: [Key(0, 0xFFFFFFFF), Key(0.4, 0xFFFFE090), Key(1, 0x00FF8030)]),
    Emitter(burst: 1, lifeMin: 0.3, lifeMax: 0.3, sprite: SpriteShape.ring, size: [Key(0, 0.6), Key(1, 0.1)], colour: [Key(0, 0x00FFD080), Key(0.4, 0xFFFFE8A0), Key(1, 0xFFFFFFFF)]),
    Emitter(
      burst: 10,
      burstAt: 0.1,
      outward: true,
      lifeMin: 0.2,
      lifeMax: 0.32,
      speedMin: 4,
      speedMax: 7,
      drag: 6,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.32), Key(1, 0.06)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.4, 0xFFFFC060), Key(1, 0x00FF6020)],
    ),
  ],
);

final batch4Spells = [vapeWindBig, vapeHolyBig, vapeDarkBig, vapePoisonBig];
final batch4Status = [poisonHit, sleepHit, stunHit, confuseHit, burnHit, freezeHit];
final batch4Items = [potionDrinkGlow, etherGlow, elixirBurst, phoenixDownRise, bombThrowExplosion];
final batch4Misc = [missWhiff, guardUp, counterFlash];
final batch4Effects = [...batch4Spells, ...batch4Status, ...batch4Items, ...batch4Misc];
