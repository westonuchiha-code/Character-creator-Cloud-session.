// Smoke family for vape-based magic: characters inhale and blow coloured
// smoke. All authored white; recolour with VfxEffect.withTint (or the
// sidecar's tint). Studied from photos of real vapour: fat clouds of round
// lobes with bright tops and grey undersides, jets that leave the mouth
// narrow and break into billows, rings, curling wisps, lingering haze.
import 'effect.dart';

/// Shared colour-over-life: solid white, a touch greyer, then gone.
const _solid = [
  Key(0, 0xFFFFFFFF),
  Key(0.65, 0xF4F2F4F8),
  Key(1, 0x00E4E8F0),
];

const _wispColour = [
  Key(0, 0x00FFFFFF),
  Key(0.15, 0xC8F4F6FA),
  Key(0.6, 0x90E8ECF2),
  Key(1, 0x00DCE2EA),
];

/// Big billowing cloud that engulfs a head and shoulders (one-shot). Put
/// the pivot on the head.
const smokeCloudBig = VfxEffect(
  name: 'smoke_cloud_big',
  frames: 16,
  fps: 12,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.2,
  pivotY: 0.55,
  seed: 11,
  emitters: [
    // The main mass: a ring of fat billows pushing out and up.
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.3,
      burst: 10,
      outward: true,
      lifeMin: 1.15,
      lifeMax: 1.35,
      speedMin: 0.35,
      speedMax: 0.8,
      drag: 1.8,
      gravity: 0.18,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.22), Key(0.3, 0.42), Key(1, 0.52)],
      sizeJitter: 0.3,
      colour: _solid,
      spinMin: 8,
      spinMax: 30,
    ),
    // Fresh billows rolling out of the middle for the first half second.
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.15,
      rate: 12,
      emitFor: 0.45,
      outward: true,
      lifeMin: 0.85,
      lifeMax: 1.1,
      speedMin: 0.3,
      speedMax: 0.6,
      drag: 2,
      gravity: 0.25,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.16), Key(0.4, 0.34), Key(1, 0.4)],
      sizeJitter: 0.3,
      colour: _solid,
      spinMin: 10,
      spinMax: 40,
    ),
    // Curling tendrils peeling off the edges as it thins.
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.85,
      burst: 9,
      burstAt: 0.35,
      outward: true,
      lifeMin: 0.8,
      lifeMax: 0.95,
      speedMin: 0.2,
      speedMax: 0.4,
      drag: 1,
      gravity: 0.1,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03), Key(1, 0.04)],
      colour: _wispColour,
      trail: 12,
      trailGap: 0.03,
      curl: 0.16,
      curlHz: 0.8,
    ),
  ],
);

/// Directional exhale: a narrow stream from the mouth that widens and
/// breaks into billows downstream (one-shot). Authored pointing right
/// (aimDegrees 0) with the pivot on the mouth; rotate it to aim.
const smokeJet = VfxEffect(
  name: 'smoke_jet',
  frames: 20,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.8,
  pivotX: 0.1,
  pivotY: 0.55,
  seed: 12,
  aimDegrees: 0,
  emitters: [
    Emitter(
      burst: 2,
      rate: 44,
      emitFor: 0.6,
      lifeMin: 0.75,
      lifeMax: 1.0,
      speedMin: 3.2,
      speedMax: 4.0,
      direction: 0,
      spread: 7,
      drag: 2.4,
      gravity: 0.3,
      sprite: SpriteShape.billow,
      stretch: 0.3,
      size: [Key(0, 0.07), Key(0.3, 0.2), Key(1, 0.4)],
      sizeJitter: 0.25,
      colour: _solid,
      spinMin: 20,
      spinMax: 60,
    ),
    Emitter(
      rate: 10,
      emitFor: 0.65,
      lifeMin: 0.7,
      lifeMax: 0.9,
      speedMin: 2,
      speedMax: 3,
      direction: 0,
      spread: 22,
      drag: 2.5,
      gravity: 0.2,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.02), Key(1, 0.035)],
      colour: _wispColour,
      trail: 8,
      trailGap: 0.025,
      curl: 0.08,
      curlHz: 1.2,
    ),
  ],
);

/// A chain of three smoke rings drifting away (one-shot). Authored
/// drifting right from the mouth (aimDegrees 0).
final smokeRings = VfxEffect(
  name: 'smoke_rings',
  frames: 18,
  fps: 12,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.6,
  pivotX: 0.15,
  pivotY: 0.55,
  seed: 13,
  aimDegrees: 0,
  emitters: [_ring(0, 8), _ring(0.3, -3), _ring(0.6, 14)],
);

/// One smoke ring launched at [at] seconds towards [dir] degrees.
Emitter _ring(double at, double dir) => Emitter(
      burst: 1,
      burstAt: at,
      lifeMin: 0.9,
      lifeMax: 0.9,
      speedMin: 1.0,
      speedMax: 1.0,
      direction: dir,
      drag: 0.9,
      gravity: 0.08,
      sprite: SpriteShape.torus,
      size: const [Key(0, 0.12), Key(0.35, 0.26), Key(1, 0.34)],
      colour: const [Key(0, 0xFFFFFFFF), Key(0.6, 0xE8F2F4F8), Key(1, 0x00E4E8F0)],
      spinMin: 40,
      spinMax: 80,
    );

/// Thin curling tendrils as smoke dissipates (one-shot).
const smokeWisps = VfxEffect(
  name: 'smoke_wisps',
  frames: 16,
  fps: 12,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.6,
  pivotY: 0.6,
  seed: 14,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 0.7,
      height: 0.3,
      burst: 11,
      lifeMin: 1.05,
      lifeMax: 1.33,
      speedMin: 0.15,
      speedMax: 0.35,
      direction: 90,
      spread: 70,
      drag: 0.5,
      gravity: 0.12,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03), Key(1, 0.045)],
      colour: _wispColour,
      trail: 16,
      trailGap: 0.035,
      curl: 0.17,
      curlHz: 0.6,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.5,
      height: 0.2,
      burst: 3,
      lifeMin: 1.0,
      lifeMax: 1.2,
      speedMin: 0.1,
      speedMax: 0.2,
      spread: 60,
      gravity: 0.1,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.1), Key(1, 0.16)],
      colour: [Key(0, 0x90F4F6FA), Key(0.5, 0x60ECEEF4), Key(1, 0x00E0E4EC)],
      spinMin: 10,
      spinMax: 20,
    ),
  ],
);

/// Lingering haze, slow and seamless (looping). Stand it at the floor or
/// spread it over a scene.
const smokeHaze = VfxEffect(
  name: 'smoke_haze',
  frames: 24,
  fps: 8,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  ditherLevels: 8,
  billboardMetres: 2.4,
  pivotY: 0.6,
  seed: 15,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 2.2,
      height: 0.7,
      rate: 9,
      lifeMin: 3,
      lifeMax: 3,
      speedMin: 0.08,
      speedMax: 0.18,
      direction: 0,
      spread: 50,
      gravity: 0.02,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.34), Key(0.5, 0.46), Key(1, 0.54)],
      sizeJitter: 0.3,
      colour: [
        Key(0, 0x00F0F2F6),
        Key(0.3, 0x40F0F2F6),
        Key(0.7, 0x3CE8ECF2),
        Key(1, 0x00E0E4EC),
      ],
      spinMin: 3,
      spinMax: 8,
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 2,
      height: 0.8,
      rate: 3,
      lifeMin: 2,
      lifeMax: 2.5,
      speedMin: 0.05,
      speedMax: 0.12,
      direction: 0,
      spread: 80,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03), Key(1, 0.04)],
      colour: [Key(0, 0x00FFFFFF), Key(0.3, 0x70F0F2F6), Key(1, 0x00E0E4EC)],
      trail: 12,
      trailGap: 0.06,
      curl: 0.14,
      curlHz: 0.3,
    ),
  ],
);

/// A cloud bursting out around a hand (one-shot). Pivot on the palm.
const smokeBurstHand = VfxEffect(
  name: 'smoke_burst_hand',
  frames: 14,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.8,
  seed: 16,
  emitters: [
    Emitter(
      burst: 1,
      lifeMin: 0.55,
      lifeMax: 0.55,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.1), Key(0.25, 0.22), Key(1, 0.24)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.6, 0xE0F4F6FA), Key(1, 0x00E4E8F0)],
      spinMin: 30,
      spinMax: 30,
    ),
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.05,
      burst: 11,
      outward: true,
      lifeMin: 0.7,
      lifeMax: 0.875,
      speedMin: 1.5,
      speedMax: 2.3,
      drag: 5,
      gravity: 0.3,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.08), Key(0.3, 0.24), Key(1, 0.3)],
      sizeJitter: 0.3,
      colour: _solid,
      spinMin: 20,
      spinMax: 60,
    ),
    Emitter(
      burst: 8,
      outward: true,
      lifeMin: 0.6,
      lifeMax: 0.8,
      speedMin: 1.6,
      speedMax: 2.2,
      drag: 3,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03), Key(1, 0.035)],
      colour: _wispColour,
      trail: 10,
      trailGap: 0.02,
      curl: 0.1,
      curlHz: 1,
    ),
  ],
);

/// Vape trick: a dense rope pushed from the mouth that loops in the air,
/// holds its shape for a moment, then drifts up and fades (one-shot).
/// Authored pointing right (aimDegrees 0), pivot on the mouth.
const smokeTrick = VfxEffect(
  name: 'smoke_trick',
  frames: 20,
  fps: 12,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.0,
  pivotX: 0.12,
  pivotY: 0.55,
  seed: 17,
  aimDegrees: 0,
  emitters: [
    Emitter(
      burst: 2,
      rate: 80,
      emitFor: 0.7,
      orbit: 0.26,
      orbitHz: 2.0,
      drift: 0.9,
      lifeMin: 1.4,
      lifeMax: 1.55,
      speedMin: 0.1,
      speedMax: 0.15,
      direction: 0,
      spread: 10,
      drag: 3,
      gravity: 0.06,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.08), Key(0.6, 0.1), Key(1, 0.15)],
      sizeJitter: 0.2,
      colour: [
        Key(0, 0xFFFFFFFF),
        Key(0.7, 0xF0F2F4F8),
        Key(1, 0x00E4E8F0),
      ],
      spinMin: 10,
      spinMax: 30,
    ),
  ],
);

/// Every smoke effect, white, in display order.
final smokeEffects = [
  smokeCloudBig,
  smokeJet,
  smokeRings,
  smokeWisps,
  smokeHaze,
  smokeBurstHand,
  smokeTrick,
];

/// Suggested magic tints for the smoke family (white = as authored).
const smokeTints = {
  'cyan': 0xFF60E8FF,
  'violet': 0xFFB478FF,
  'green': 0xFF78FF96,
};

/// Every smoke effect in white, then cyan and violet (the preview sheet's
/// rows); [only] limits it to those names.
List<VfxEffect> smokeVariants({Iterable<String>? only}) => [
      for (final fx in smokeEffects)
        if (only == null || only.contains(fx.name)) ...[
          fx,
          fx.withTint(smokeTints['cyan']!, suffix: 'cyan'),
          fx.withTint(smokeTints['violet']!, suffix: 'violet'),
        ],
    ];
