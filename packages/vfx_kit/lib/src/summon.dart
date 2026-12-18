// Summon family: a cloud (a vape summon's, blown up and called down)
// gathering on a spot, whirling there, then bursting apart as a model
// materialises out of it. Authored white like the smoke family (recolour
// with VfxEffect.withTint). Played in turn on the same spot, pivot on the
// ground where the summoned thing will stand:
//
//   summon_gather       the cloud pours down and in, gathering into a
//                       whirling mass (one-shot)
//   summon_swirl        the mass whirling, for as long as it is held (loop)
//   summon_materialise  the whirl tightens and bursts apart while the
//                       model appears out of it (one-shot; its `reveal`
//                       says when and how the model materialises)
import 'effect.dart';
import 'reveal.dart';

/// Fades in, holds, fades out: particles that grow out of the mass rather
/// than pop.
const _mass = [
  Key(0, 0x50FFFFFF),
  Key(0.18, 0xF0FFFFFF),
  Key(0.75, 0xE8F0F0F6),
  Key(1, 0x00E4E6EE),
];

const _thin = [
  Key(0, 0x00FFFFFF),
  Key(0.2, 0xA8F4F4FA),
  Key(0.7, 0x90ECEEF4),
  Key(1, 0x00E0E4EC),
];

const _wisp = [
  Key(0, 0x00FFFFFF),
  Key(0.2, 0xC8F6F6FC),
  Key(0.7, 0x90EAECF4),
  Key(1, 0x00DCE0EA),
];

/// The billboard all three share: 3.6 m, the pivot on the ground (most of
/// the frame above it).
const _metres = 3.6, _pivotY = 0.85;

/// The whirling mass, as [summonSwirl] holds it: [rate]s scaled by [k].
List<Emitter> _whirl({double k = 1, double emitFor = 0}) => [
  // The body of the mass: fat billows turning slowly round the middle.
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.35,
    offsetY: 0.8,
    rate: 9 * k,
    emitFor: emitFor,
    lifeMin: 2.2,
    lifeMax: 2.8,
    speedMin: 0.04,
    speedMax: 0.12,
    outward: true,
    gravity: 0.03,
    swirl: 0.35,
    swirlEnd: 0.7,
    swirlHz: 0.3,
    swirlTilt: 0.35,
    sprite: SpriteShape.billow,
    size: [Key(0, 0.3), Key(0.4, 0.5), Key(1, 0.56)],
    sizeJitter: 0.25,
    colour: _mass,
    spinMin: 6,
    spinMax: 18,
  ),
  // The whirl round it: billows circling wide and drawn in.
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.2,
    offsetY: 0.95,
    rate: 16 * k,
    emitFor: emitFor,
    lifeMin: 1.6,
    lifeMax: 2.0,
    gravity: -0.04,
    swirl: 1.25,
    swirlEnd: 0.55,
    swirlHz: 0.5,
    swirlTilt: 0.32,
    sprite: SpriteShape.billow,
    size: [Key(0, 0.16), Key(0.4, 0.32), Key(1, 0.36)],
    sizeJitter: 0.3,
    colour: _mass,
    spinMin: 10,
    spinMax: 40,
  ),
  // A low whirl skimming the ground round the spot.
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.1,
    offsetY: 0.08,
    rate: 12 * k,
    emitFor: emitFor,
    lifeMin: 1.3,
    lifeMax: 1.7,
    swirl: 1.45,
    swirlEnd: 0.8,
    swirlHz: 0.6,
    swirlTilt: 0.2,
    sprite: SpriteShape.billow,
    size: [Key(0, 0.12), Key(1, 0.24)],
    sizeJitter: 0.3,
    colour: _thin,
    spinMin: 10,
    spinMax: 30,
  ),
  // Thin streaks marking the turn.
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.3,
    offsetY: 0.9,
    rate: 7 * k,
    emitFor: emitFor,
    lifeMin: 1.2,
    lifeMax: 1.5,
    gravity: 0.05,
    swirl: 1.35,
    swirlEnd: 0.5,
    swirlHz: 0.6,
    swirlTilt: 0.3,
    sprite: SpriteShape.dot,
    size: [Key(0, 0.03), Key(1, 0.045)],
    colour: _wisp,
    trail: 10,
    trailGap: 0.035,
  ),
];

/// The cloud pours down onto the spot and gathers into a whirling mass
/// (one-shot, 3 s). Follow it with [summonSwirl].
final summonGather = VfxEffect(
  name: 'summon_gather',
  frames: 36,
  fps: 12,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: _metres,
  pivotY: _pivotY,
  seed: 31,
  emitters: [
    // Billows pouring down from above, spiralling in.
    const Emitter(
      shape: EmitterShape.circle,
      radius: 0.35,
      offsetY: 2.1,
      burst: 4,
      rate: 18,
      emitFor: 2.2,
      lifeMin: 1.6,
      lifeMax: 2.0,
      speedMin: 0.6,
      speedMax: 0.9,
      direction: -90,
      spread: 30,
      drag: 0.9,
      swirl: 1.0,
      swirlEnd: 0.5,
      swirlHz: 0.45,
      swirlTilt: 0.32,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.2), Key(0.5, 0.36), Key(1, 0.4)],
      sizeJitter: 0.3,
      colour: _mass,
      spinMin: 10,
      spinMax: 30,
    ),
    // Streaks spiralling down with them.
    const Emitter(
      shape: EmitterShape.circle,
      radius: 0.3,
      offsetY: 2.0,
      rate: 8,
      emitFor: 2.2,
      lifeMin: 1.2,
      lifeMax: 1.5,
      speedMin: 0.8,
      speedMax: 1.1,
      direction: -90,
      spread: 20,
      drag: 0.8,
      swirl: 1.1,
      swirlEnd: 0.5,
      swirlHz: 0.6,
      swirlTilt: 0.3,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03), Key(1, 0.045)],
      colour: _wisp,
      trail: 10,
      trailGap: 0.035,
    ),
    // The mass and its whirl building up underneath.
    ..._whirl(k: 0.8),
  ],
);

/// The whirling mass held on the spot (loops, 2 s).
final summonSwirl = VfxEffect(
  name: 'summon_swirl',
  frames: 24,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: _metres,
  pivotY: _pivotY,
  seed: 32,
  emitters: _whirl(),
);

/// The whirl tightens and bursts apart while a model materialises out of
/// it, from the ground up (one-shot, 2.5 s). Its [VfxEffect.reveal] is the
/// model's timing.
final summonMaterialise = VfxEffect(
  name: 'summon_materialise',
  frames: 30,
  fps: 12,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: _metres,
  pivotY: _pivotY,
  seed: 33,
  reveal: const Reveal(
    start: 0.5,
    seconds: 1.5,
    from: RevealFrom.bottom,
    noise: 0.35,
    edge: 0.14,
    edgeColour: 0xFFE6D4FF,
  ),
  emitters: const [
    // The mass, still there at the start, whirling faster and tighter.
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.45,
      offsetY: 0.8,
      burst: 22,
      lifeMin: 0.7,
      lifeMax: 1.0,
      swirl: 1.0,
      swirlEnd: 0.25,
      swirlHz: 0.9,
      swirlTilt: 0.32,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.42), Key(1, 0.34)],
      sizeJitter: 0.25,
      colour: [Key(0, 0xF0FFFFFF), Key(0.7, 0xE0F0F0F6), Key(1, 0x00E4E6EE)],
      spinMin: 20,
      spinMax: 60,
    ),
    // ...then bursts apart, wider than tall.
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.4,
      flatten: 0.55,
      offsetY: 0.75,
      burst: 30,
      burstAt: 0.55,
      outward: true,
      lifeMin: 1.4,
      lifeMax: 1.8,
      speedMin: 1.4,
      speedMax: 2.4,
      drag: 2.2,
      gravity: 0.15,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.36), Key(0.4, 0.55), Key(1, 0.62)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xF0FFFFFF), Key(0.35, 0xC0F2F2F8), Key(1, 0x00E4E6EE)],
      spinMin: 10,
      spinMax: 40,
    ),
    // A ring rolling out over the ground.
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.4,
      flatten: 0.22,
      offsetY: 0.06,
      burst: 16,
      burstAt: 0.6,
      outward: true,
      lifeMin: 1.1,
      lifeMax: 1.4,
      speedMin: 2.0,
      speedMax: 2.6,
      drag: 2.6,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.14), Key(1, 0.3)],
      sizeJitter: 0.3,
      colour: _thin,
      spinMin: 10,
      spinMax: 30,
    ),
    // Glints rising as the body takes shape.
    Emitter(
      shape: EmitterShape.box,
      width: 1.8,
      height: 0.9,
      offsetY: 0.45,
      burst: 22,
      burstAt: 0.7,
      lifeMin: 0.8,
      lifeMax: 1.3,
      speedMin: 0.3,
      speedMax: 0.8,
      direction: 90,
      spread: 30,
      drag: 1,
      sprite: SpriteShape.star,
      size: [Key(0, 0.05), Key(0.3, 0.08), Key(1, 0.03)],
      sizeJitter: 0.4,
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00F0E8FF)],
      spinMin: 60,
      spinMax: 160,
      twinkle: 0.5,
      twinkleHz: 6,
    ),
    // Haze left behind, thinning away.
    Emitter(
      shape: EmitterShape.box,
      width: 2.4,
      height: 0.5,
      offsetY: 0.3,
      burst: 10,
      burstAt: 0.6,
      lifeMin: 1.6,
      lifeMax: 1.9,
      speedMin: 0.1,
      speedMax: 0.3,
      spread: 360,
      gravity: 0.05,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.3), Key(1, 0.5)],
      sizeJitter: 0.3,
      colour: [Key(0, 0x00F0F2F6), Key(0.25, 0x70F0F2F6), Key(1, 0x00E0E4EC)],
      spinMin: 3,
      spinMax: 10,
    ),
  ],
);

/// The summon family in the order it plays.
final summonEffects = [summonGather, summonSwirl, summonMaterialise];
