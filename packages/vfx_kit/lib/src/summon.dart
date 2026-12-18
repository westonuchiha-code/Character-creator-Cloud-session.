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
//
// Two more ways to summon follow below: the ground fog (summon_fog,
// summon_rise) and the ring portal (summon_ring, summon_portal).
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

// ---------------------------------------------------------- ground fog
//
// The cloud blown down at the feet (a vape's smoke_jet aimed at the
// ground) rolls out over the ground and covers it; the summoned thing
// rises out of it:
//
//   summon_fog   a fog rolling out low over the ground all round and lying
//                there, thinning away (one-shot)
//   summon_rise  the fog churning up low on the spot while the
//                model rises out of it, from the ground up (one-shot; its
//                `reveal`)

/// The fog's frame: 6 m across, the pivot on the ground near the bottom.
const _fogMetres = 6.0, _fogPivotY = 0.9;

/// A billow of fog low over the ground, fading in and out slowly.
const _low = [
  Key(0, 0x70F4F4FA),
  Key(0.15, 0xC8F2F2F8),
  Key(0.7, 0xA8ECEEF4),
  Key(1, 0x00E0E4EC),
];

/// Fog thrown out along the ground towards [dir] (0 right, 180 left):
/// small billows drawn out long along their roll, so the fog stays a low
/// layer (knee high at most) instead of piling up.
Emitter _roll(
  double dir, {
  int burst = 0,
  double rate = 0,
  required (double, double) speed,
  required (double, double) life,
}) => Emitter(
  shape: EmitterShape.box,
  width: 0.3,
  height: 0.04,
  offsetY: 0.08,
  burst: burst,
  rate: rate,
  emitFor: rate > 0 ? 2.0 : 0,
  lifeMin: life.$1,
  lifeMax: life.$2,
  speedMin: speed.$1,
  speedMax: speed.$2,
  direction: dir,
  spread: 4,
  drag: burst > 0 ? 1.1 : 0.6,
  stretch: 0.9,
  sprite: SpriteShape.billow,
  size: const [Key(0, 0.12), Key(0.4, 0.22), Key(1, 0.28)],
  sizeJitter: 0.3,
  colour: _low,
  spinMin: 4,
  spinMax: 16,
);

/// The blanket the fog leaves lying on the ground: [width] metres across,
/// [alpha] its thickness (the outer one thinner: thin at the edges),
/// drifting slowly out along the ground towards [dir].
Emitter _blanket(double width, int rate, int alpha, double dir) => Emitter(
  shape: EmitterShape.box,
  width: width,
  height: 0.06,
  offsetY: 0.07,
  rate: rate.toDouble(),
  emitFor: 3.2,
  lifeMin: 1.8,
  lifeMax: 2.4,
  speedMin: 0.2,
  speedMax: 0.45,
  direction: dir,
  spread: 14,
  stretch: 1.4,
  sprite: SpriteShape.billow,
  size: const [Key(0, 0.16), Key(1, 0.26)],
  sizeJitter: 0.3,
  colour: [
    const Key(0, 0x00F0F2F6),
    Key(0.3, alpha << 24 | 0xF0F2F6),
    Key(0.7, (alpha * 0.8).round() << 24 | 0xECEEF4),
    const Key(1, 0x00E0E4EC),
  ],
  spinMin: 2,
  spinMax: 8,
);

/// The fog rolling out over the ground from where the breath hits it and
/// lying there as a low layer, thinning away (one-shot, 4.5 s): play it
/// on the spot the summoner blew down at. A game can play [summonRise] on
/// top of it.
final summonFog = VfxEffect(
  name: 'summon_fog',
  frames: 54,
  fps: 12,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: _fogMetres,
  pivotY: _fogPivotY,
  seed: 34,
  emitters: [
    // Where the breath hits: billows thrown out flat both ways, and the
    // fog rolling on out over the ground.
    for (final dir in [0.0, 180.0]) ...[
      _roll(dir, burst: 16, speed: (2.0, 3.2), life: (1.8, 2.4)),
      _roll(dir, rate: 34, speed: (1.0, 2.8), life: (2.4, 3.0)),
    ],
    // The layer it leaves, lying low and still across the ground: thick
    // in the middle, thin at the edges.
    for (final dir in [0.0, 180.0]) ...[
      _blanket(2.8, 17, 0xA0, dir),
      _blanket(5.4, 11, 0x58, dir),
    ],
  ],
);

/// The fog churning up low on the spot while a model rises out of
/// it, from the ground up (one-shot, 2.5 s). Its [VfxEffect.reveal] is the
/// model's timing.
final summonRise = VfxEffect(
  name: 'summon_rise',
  frames: 30,
  fps: 12,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: _metres,
  pivotY: _pivotY,
  seed: 35,
  reveal: const Reveal(
    start: 0.3,
    seconds: 1.6,
    from: RevealFrom.bottom,
    noise: 0.12,
    edge: 0.08,
    edgeColour: 0xFFE6D4FF,
  ),
  emitters: const [
    // The fog bursting up off the ground where it starts.
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.3,
      flatten: 0.25,
      offsetY: 0.1,
      burst: 10,
      outward: true,
      lifeMin: 0.8,
      lifeMax: 1.1,
      speedMin: 0.6,
      speedMax: 1.0,
      drag: 1.6,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.16), Key(1, 0.26)],
      sizeJitter: 0.25,
      colour: [Key(0, 0xD0FFFFFF), Key(0.6, 0xB0F0F0F6), Key(1, 0x00E4E6EE)],
      spinMin: 10,
      spinMax: 30,
    ),
    // The fog drawn into the spot and churning up round the model as it
    // rises (low: the layer stirred up, not a tower of smoke).
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.5,
      flatten: 0.25,
      offsetY: 0.08,
      rate: 30,
      emitFor: 1.6,
      lifeMin: 1.0,
      lifeMax: 1.4,
      speedMin: 0.5,
      speedMax: 0.9,
      direction: 90,
      spread: 18,
      drag: 1.2,
      swirl: 0.5,
      swirlEnd: 0.4,
      swirlHz: 0.7,
      swirlTilt: 0.25,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.14), Key(0.4, 0.24), Key(1, 0.28)],
      sizeJitter: 0.3,
      colour: _mass,
      spinMin: 10,
      spinMax: 40,
    ),
    // A churning ring of it round the foot of the column.
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.6,
      flatten: 0.22,
      offsetY: 0.06,
      rate: 14,
      emitFor: 2.0,
      lifeMin: 1.0,
      lifeMax: 1.3,
      swirl: 0.9,
      swirlEnd: 1.2,
      swirlHz: 0.5,
      swirlTilt: 0.22,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.14), Key(1, 0.26)],
      sizeJitter: 0.3,
      colour: _thin,
      spinMin: 6,
      spinMax: 20,
    ),
    // Glints rising with the body.
    Emitter(
      shape: EmitterShape.box,
      width: 1.4,
      height: 0.4,
      offsetY: 0.3,
      rate: 16,
      emitFor: 1.8,
      lifeMin: 0.8,
      lifeMax: 1.2,
      speedMin: 0.6,
      speedMax: 1.2,
      direction: 90,
      spread: 15,
      drag: 0.6,
      sprite: SpriteShape.star,
      size: [Key(0, 0.05), Key(0.3, 0.08), Key(1, 0.03)],
      sizeJitter: 0.4,
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00F0E8FF)],
      spinMin: 60,
      spinMax: 160,
      twinkle: 0.5,
      twinkleHz: 6,
    ),
  ],
);

// ------------------------------------------------------ the ring portal
//
// One big smoke ring blown at the spot; there it stands up and opens into
// a portal the summoned thing walks out of:
//
//   summon_ring    one fat smoke ring blown ahead, growing as it goes
//                  (one-shot; authored drifting right from the mouth,
//                  aimDegrees 0, like smoke_rings)
//   summon_portal  a ring of smoke rising out of the ground, whirling, its
//                  middle a swirl drawn in; it holds while the model walks
//                  out through it, then closes (one-shot; its `reveal`:
//                  from the front, the model walking its own length
//                  through the ring in `seconds`)

/// One fat smoke ring blown ahead, growing as it drifts (one-shot, 2 s).
final summonRing = VfxEffect(
  name: 'summon_ring',
  frames: 24,
  fps: 12,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 3.4,
  pivotX: 0.08,
  pivotY: 0.5,
  seed: 36,
  aimDegrees: 0,
  emitters: const [
    Emitter(
      burst: 1,
      lifeMin: 2.0,
      lifeMax: 2.0,
      speedMin: 1.9,
      speedMax: 1.9,
      direction: 0,
      drag: 0.55,
      sprite: SpriteShape.torus,
      size: [Key(0, 0.12), Key(0.3, 0.42), Key(1, 0.78)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.7, 0xF0F2F4F8), Key(1, 0x00E4E8F0)],
      spinMin: 20,
      spinMax: 30,
    ),
    // A little haze trailing behind it.
    Emitter(
      rate: 14,
      emitFor: 0.5,
      lifeMin: 0.7,
      lifeMax: 1.0,
      speedMin: 0.5,
      speedMax: 1.0,
      direction: 0,
      spread: 14,
      drag: 1.2,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.06), Key(1, 0.16)],
      sizeJitter: 0.3,
      colour: _thin,
      spinMin: 10,
      spinMax: 30,
    ),
  ],
);

/// The portal's ring: this wide (radius, metres), sunk partway into the
/// ground (its middle this high), so it rises out of the ground as an arch
/// and a model's feet, on the ground, come through inside it.
const _portalR = 0.95, _portalY = _portalR * 0.55;

/// A ring of smoke standing on the ground, opening, whirling while the
/// model walks out through it, then closing (one-shot, 5 s). Its
/// [VfxEffect.reveal] is the walk through: from the front, steady.
final summonPortal = VfxEffect(
  name: 'summon_portal',
  frames: 60,
  fps: 12,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: _metres,
  pivotY: _pivotY,
  seed: 37,
  reveal: const Reveal(
    start: 1.4,
    seconds: 2.0,
    from: RevealFrom.front,
    noise: 0.04,
    edge: 0.05,
    edgeColour: 0xFFE6D4FF,
    doorway: _portalR * 2,
    doorwayHeight: _portalY,
  ),
  emitters: const [
    // The ring arriving: a burst thrown out round the circle.
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.35,
      offsetY: _portalY,
      burst: 26,
      outward: true,
      lifeMin: 0.8,
      lifeMax: 1.1,
      speedMin: 0.9,
      speedMax: 1.1,
      drag: 1.6,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.2), Key(1, 0.32)],
      sizeJitter: 0.25,
      colour: _mass,
      spinMin: 10,
      spinMax: 30,
    ),
    // The ring itself: billows whirling round it, upright.
    Emitter(
      offsetY: _portalY,
      rate: 34,
      emitFor: 3.7,
      lifeMin: 0.9,
      lifeMax: 1.2,
      swirl: _portalR,
      swirlEnd: 1.0,
      swirlHz: 0.45,
      swirlTilt: 1.0,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.2), Key(0.3, 0.3), Key(1, 0.26)],
      sizeJitter: 0.25,
      colour: _mass,
      spinMin: 20,
      spinMax: 50,
    ),
    // Its middle: a swirl drawn in.
    Emitter(
      offsetY: _portalY,
      rate: 22,
      emitFor: 3.6,
      lifeMin: 0.9,
      lifeMax: 1.2,
      swirl: _portalR * 0.85,
      swirlEnd: 0.08,
      swirlHz: 0.7,
      swirlTilt: 1.0,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.04), Key(1, 0.03)],
      colour: _wisp,
      trail: 8,
      trailGap: 0.04,
    ),
    // Smoke spilling from its foot over the ground.
    Emitter(
      shape: EmitterShape.box,
      width: 1.2,
      height: 0.1,
      offsetY: 0.12,
      rate: 8,
      emitFor: 3.3,
      lifeMin: 1.2,
      lifeMax: 1.6,
      speedMin: 0.3,
      speedMax: 0.6,
      spread: 360,
      drag: 0.8,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.16), Key(1, 0.3)],
      sizeJitter: 0.3,
      colour: _thin,
      spinMin: 4,
      spinMax: 12,
    ),
    // Closing: the ring drawn in to nothing.
    Emitter(
      offsetY: _portalY,
      burst: 30,
      burstAt: 3.85,
      lifeMin: 1.05,
      lifeMax: 1.2,
      swirl: _portalR,
      swirlEnd: 0.05,
      swirlHz: 0.9,
      swirlTilt: 1.0,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.26), Key(1, 0.1)],
      sizeJitter: 0.25,
      colour: [Key(0, 0xE8FFFFFF), Key(0.7, 0xC0F0F0F6), Key(1, 0x00E4E6EE)],
      spinMin: 30,
      spinMax: 80,
    ),
  ],
);

/// The summon family: the cloud called down (gather, swirl, materialise),
/// the ground fog (fog, rise) and the ring portal (ring, portal).
final summonEffects = [
  summonGather,
  summonSwirl,
  summonMaterialise,
  summonFog,
  summonRise,
  summonRing,
  summonPortal,
];
