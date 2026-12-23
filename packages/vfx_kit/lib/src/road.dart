// Road effects: sparks thrown off a bare rim scraping the road (a car on
// a popped tyre), in three strengths. Seen from the side, the car going
// right: they fly back (left) and a little up from where the rim meets
// the road, and fall. Looping while the rim scrapes; additive.
//
// Pivot: the rim's contact point on the road (anchor `rimContact`; a car
// export gives each wheel's, EXPORTS.md, Cars: Tyres). Aimed:
// `aimDegrees` 180 (thrown towards -x as authored): turn the billboard so
// they fly back along the road from the wheel, against the way it goes.

import 'effect.dart';

/// White-hot at the rim, yellow, orange, gone.
const _hot = [
  Key(0, 0xFFFFFFF0),
  Key(0.25, 0xFFFFE070),
  Key(0.6, 0xFFFF9A30),
  Key(1, 0x00E04010),
];

Emitter _glow(double size, double rate) => Emitter(
  rate: rate,
  lifeMin: 0.05,
  lifeMax: 0.09,
  sprite: SpriteShape.dot,
  size: [Key(0, size), Key(1, size * 0.6)],
  colour: const [Key(0, 0xFFFFFFFF), Key(1, 0x00FFD070)],
  twinkle: 0.5,
  twinkleHz: 18,
);

Emitter _sparks({
  required double rate,
  required double speedMin,
  required double speedMax,
  required double spread,
  required double length,
  double lifeMax = 0.32,
}) => Emitter(
  rate: rate,
  lifeMin: 0.12,
  lifeMax: lifeMax,
  speedMin: speedMin,
  speedMax: speedMax,
  direction: 166,
  spread: spread,
  gravity: -9.8,
  drag: 2.5,
  sprite: SpriteShape.streak,
  size: [Key(0, length), Key(1, length * 0.35)],
  sizeJitter: 0.4,
  colour: _hot,
  twinkle: 0.35,
  twinkleHz: 14,
);

/// A few spits of sparks: the rim just touching, or scraping slowly.
const rimSparksLight = VfxEffect(
  name: 'rim_sparks_light',
  frames: 16,
  fps: 24,
  loop: true,
  billboardMetres: 1.6,
  pivotX: 0.82,
  pivotY: 0.86,
  aimDegrees: 180,
  anchor: 'rimContact',
  seed: 41,
  emitters: [
    Emitter(
      rate: 24,
      lifeMin: 0.05,
      lifeMax: 0.08,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.025), Key(1, 0.015)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00FFD070)],
    ),
    Emitter(
      rate: 36,
      lifeMin: 0.1,
      lifeMax: 0.26,
      speedMin: 2.5,
      speedMax: 5,
      direction: 166,
      spread: 28,
      gravity: -9.8,
      drag: 2.5,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.1), Key(1, 0.035)],
      sizeJitter: 0.4,
      colour: _hot,
      twinkle: 0.35,
      twinkleHz: 14,
    ),
  ],
);

/// A steady stream: the rim scraping at speed.
final rimSparks = VfxEffect(
  name: 'rim_sparks',
  frames: 16,
  fps: 24,
  loop: true,
  billboardMetres: 2.4,
  pivotX: 0.84,
  pivotY: 0.86,
  aimDegrees: 180,
  anchor: 'rimContact',
  seed: 43,
  emitters: [
    _glow(0.04, 60),
    _sparks(rate: 110, speedMin: 3.5, speedMax: 8, spread: 38, length: 0.16),
  ],
);

/// A shower: the rim dug in hard (fast, heavy, a corner on the road).
final rimSparksShower = VfxEffect(
  name: 'rim_sparks_shower',
  frames: 16,
  fps: 24,
  loop: true,
  billboardMetres: 3.2,
  pivotX: 0.86,
  pivotY: 0.84,
  aimDegrees: 180,
  anchor: 'rimContact',
  seed: 47,
  emitters: [
    _glow(0.07, 90),
    _sparks(
      rate: 260,
      speedMin: 4.5,
      speedMax: 11,
      spread: 52,
      length: 0.22,
      lifeMax: 0.4,
    ),
    // (Some thrown higher, falling back in arcs.)
    Emitter(
      rate: 40,
      lifeMin: 0.3,
      lifeMax: 0.55,
      speedMin: 3,
      speedMax: 6,
      direction: 140,
      spread: 30,
      gravity: -9.8,
      drag: 1.2,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03), Key(1, 0.015)],
      colour: _hot,
      twinkle: 0.5,
      twinkleHz: 10,
    ),
  ],
);

/// The rim-scrape sparks, light to heavy.
final roadEffects = [rimSparksLight, rimSparks, rimSparksShower];
