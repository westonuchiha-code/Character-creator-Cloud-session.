// Road effects: sparks thrown off a bare rim scraping the road (a car on
// a popped tyre), in three strengths. Looping while the rim scrapes;
// additive. Thin, fine streaks (drawn at full resolution: sparks are
// lines, not chunks) that all start at one white-hot point, the pivot:
// where the rim meets the road (anchor `rimContact`; a car export gives
// each wheel's, EXPORTS.md, Cars: Tyres).
//
// Each strength comes as two views of the same spray, so it holds up
// from every side of the car:
//  - from the side (`rim_sparks...`), the car going right: a hard low
//    jet back (left) along the road and a fan off it, falling. Aimed,
//    `aimDegrees` 180 (thrown towards -x as authored). It is stood
//    twice, both with the pivot on the contact and the frame's left
//    along the throw line: upright on the road (the fan thrown up), and
//    lying on the road (the fan thrown out from under the car: the
//    trail a camera above and behind sees run back from the wheel).
//    Each is seen from both sides and needs no fading: edge on, it is
//    not seen.
//  - end on (`rim_sparks..._end`), looking along the road at the spray
//    (a camera behind the car, or ahead of it): a hot blob at the
//    contact and a burst opening up and out of it. An upright picture
//    turned to face the camera, its pivot on the road, faded as the
//    camera comes round to the side ([rimSparkEndOpacity]).
// The road is the drawing's bottom edge (pivot y 1); the exported frame
// has a little room under it (room.dart), so what lies on the road is
// drawn whole.

import 'dart:math' as math;

import 'effect.dart';

/// Pixels a metre the sparks are drawn for: every strength and view has
/// the same fineness when its frame is [rimSparkFrame] pixels.
const rimSparkPixelsPerMetre = 64;

/// The frame size (pixels, square) [fx] is drawn for.
int rimSparkFrame(VfxEffect fx) =>
    (fx.billboardMetres * rimSparkPixelsPerMetre).round();

/// How far apart the sparks fly to the sides of their throw line, in
/// all (degrees): for a game that emits its own in 3D from the
/// effects' particles.
const rimSparkSideSpread = 34.0;

/// How strong the end-on view of a rim's sparks is (0..1), by where the
/// camera is: [angle] is the angle seen from above (radians) between the
/// way the sparks are thrown and the line from the camera to the
/// contact. Behind or ahead: all of it; side on: none.
double rimSparkEndOpacity(double angle) {
  final c = math.cos(angle);
  return c * c;
}

/// White-hot at the rim, yellow, orange, gone.
const _hot = [
  Key(0, 0xFFFFFFF0),
  Key(0.22, 0xFFFFE878),
  Key(0.6, 0xFFFFA030),
  Key(1, 0x00E04010),
];

/// (The ones that live longest cool to red before they go.)
const _ember = [
  Key(0, 0xFFFFF0A0),
  Key(0.3, 0xFFFFB040),
  Key(0.75, 0xFFF06018),
  Key(1, 0x00C02808),
];

/// The white-hot point where the rim grinds: a core that flickers and a
/// four-armed glint over it, new every frame.
List<Emitter> _contact(double size, {double glints = 24}) => [
  Emitter(
    offsetY: size * 0.4,
    rate: 72,
    lifeMin: 0.04,
    lifeMax: 0.07,
    sprite: SpriteShape.dot,
    size: [Key(0, size), Key(1, size * 0.55)],
    sizeJitter: 0.35,
    colour: const [
      Key(0, 0xFFFFFFFF),
      Key(0.6, 0xFFFFF0B0),
      Key(1, 0x00FFC050),
    ],
  ),
  // (Its halo, wider and fainter: the heat round it.)
  Emitter(
    offsetY: size * 0.4,
    rate: 48,
    lifeMin: 0.04,
    lifeMax: 0.06,
    sprite: SpriteShape.dot,
    size: [Key(0, size * 1.5), Key(1, size * 1.1)],
    sizeJitter: 0.4,
    colour: const [Key(0, 0x60FF9A28), Key(1, 0x00FF6010)],
  ),
  Emitter(
    offsetY: size * 0.4,
    rate: glints,
    lifeMin: 0.035,
    lifeMax: 0.045,
    sprite: SpriteShape.star,
    size: [Key(0, size * 3.2)],
    sizeJitter: 0.6,
    colour: const [Key(0, 0xFFFFFFE0), Key(1, 0x60FFD870)],
  ),
];

/// The hard low jet: fast straight streaks skimming back along the road.
Emitter _jet({
  required double rate,
  required double speedMin,
  required double speedMax,
  double lifeMax = 0.15,
  double length = 0.07,
}) => Emitter(
  rate: rate,
  lifeMin: 0.05,
  lifeMax: lifeMax,
  speedMin: speedMin,
  speedMax: speedMax,
  direction: 173,
  spread: 13,
  drag: 3,
  sprite: SpriteShape.streak,
  size: [Key(0, length), Key(1, length * 0.5)],
  sizeJitter: 0.5,
  stretch: 0.16,
  colour: _hot,
  twinkle: 0.3,
  twinkleHz: 14,
);

/// The fan: streaks thrown up off the road, arcing over and falling.
Emitter _fan({
  required double rate,
  required double speedMin,
  required double speedMax,
  double direction = 158,
  double spread = 38,
  double lifeMax = 0.26,
  double length = 0.05,
}) => Emitter(
  rate: rate,
  lifeMin: 0.08,
  lifeMax: lifeMax,
  speedMin: speedMin,
  speedMax: speedMax,
  direction: direction,
  spread: spread,
  gravity: -9.8,
  drag: 1.4,
  sprite: SpriteShape.streak,
  size: [Key(0, length), Key(1, length * 0.6)],
  sizeJitter: 0.5,
  stretch: 0.26,
  colour: _hot,
  twinkle: 0.35,
  twinkleHz: 14,
);

/// Single bright grains thrown higher and slower, cooling as they fall.
Emitter _grains({
  required double rate,
  required double speedMin,
  required double speedMax,
  double direction = 145,
  double spread = 50,
  double lifeMax = 0.5,
}) => Emitter(
  rate: rate,
  lifeMin: 0.22,
  lifeMax: lifeMax,
  speedMin: speedMin,
  speedMax: speedMax,
  direction: direction,
  spread: spread,
  gravity: -9.8,
  drag: 1.4,
  sprite: SpriteShape.dot,
  size: const [Key(0, 0.008)],
  colour: _ember,
  twinkle: 0.5,
  twinkleHz: 11,
);

// ---- from the side.

/// A few spits of sparks: the rim just touching, or scraping slowly.
final rimSparksLight = VfxEffect(
  name: 'rim_sparks_light',
  frames: 16,
  fps: 24,
  loop: true,
  billboardMetres: 0.75,
  pivotX: 0.9,
  pivotY: 1,
  pixelScale: 1,
  aimDegrees: 180,
  anchor: 'rimContact',
  seed: 41,
  emitters: [
    ..._contact(0.03, glints: 12),
    _jet(rate: 80, speedMin: 2.5, speedMax: 5.5, lifeMax: 0.12, length: 0.06),
    _fan(rate: 44, speedMin: 1.5, speedMax: 3.6, lifeMax: 0.24, length: 0.045),
  ],
);

/// A steady stream: the rim scraping at speed.
final rimSparks = VfxEffect(
  name: 'rim_sparks',
  frames: 16,
  fps: 24,
  loop: true,
  billboardMetres: 1.5,
  pivotX: 0.9,
  pivotY: 1,
  pixelScale: 1,
  aimDegrees: 180,
  anchor: 'rimContact',
  seed: 43,
  emitters: [
    ..._contact(0.045),
    _jet(rate: 260, speedMin: 4.5, speedMax: 10, length: 0.085),
    _fan(rate: 180, speedMin: 2.5, speedMax: 7, direction: 160, spread: 34),
    _grains(
      rate: 18,
      speedMin: 1.5,
      speedMax: 3.2,
      direction: 152,
      spread: 36,
      lifeMax: 0.36,
    ),
  ],
);

/// A shower: the rim dug in hard (fast, heavy, a corner on the road).
final rimSparksShower = VfxEffect(
  name: 'rim_sparks_shower',
  frames: 16,
  fps: 24,
  loop: true,
  billboardMetres: 2.75,
  pivotX: 0.9,
  pivotY: 1,
  pixelScale: 1,
  aimDegrees: 180,
  anchor: 'rimContact',
  seed: 47,
  emitters: [
    ..._contact(0.06),
    _jet(rate: 300, speedMin: 7, speedMax: 15, lifeMax: 0.17, length: 0.08),
    _fan(
      rate: 300,
      speedMin: 3.5,
      speedMax: 10,
      direction: 152,
      spread: 52,
      lifeMax: 0.32,
      length: 0.06,
    ),
    // (Some thrown higher, falling back in arcs.)
    _grains(
      rate: 80,
      speedMin: 3,
      speedMax: 6.5,
      direction: 136,
      spread: 60,
      lifeMax: 0.6,
    ),
  ],
);

// ---- end on: the same sprays seen along the road.

/// The jet coming straight at the eye: short streaks crowding the
/// contact, opening only a little.
Emitter _jetEnd({required double rate, required double speed}) => Emitter(
  rate: rate,
  lifeMin: 0.05,
  lifeMax: 0.14,
  speedMin: speed * 0.15,
  speedMax: speed,
  direction: 90,
  spread: 150,
  drag: 3,
  sprite: SpriteShape.streak,
  size: const [Key(0, 0.035), Key(1, 0.02)],
  sizeJitter: 0.5,
  stretch: 0.3,
  colour: _hot,
  twinkle: 0.3,
  twinkleHz: 14,
);

/// The fan seen end on: up and out to both sides, falling.
Emitter _fanEnd({
  required double rate,
  required double speedMin,
  required double speedMax,
  double spread = 84,
  double lifeMax = 0.26,
}) => Emitter(
  rate: rate,
  lifeMin: 0.08,
  lifeMax: lifeMax,
  speedMin: speedMin,
  speedMax: speedMax,
  direction: 90,
  spread: spread,
  gravity: -9.8,
  drag: 1.4,
  sprite: SpriteShape.streak,
  size: const [Key(0, 0.045), Key(1, 0.025)],
  sizeJitter: 0.5,
  stretch: 0.5,
  colour: _hot,
  twinkle: 0.35,
  twinkleHz: 14,
);

/// [rimSparksLight] end on.
final rimSparksLightEnd = VfxEffect(
  name: 'rim_sparks_light_end',
  frames: 16,
  fps: 24,
  loop: true,
  billboardMetres: 0.625,
  pivotX: 0.5,
  pivotY: 1,
  pixelScale: 1,
  anchor: 'rimContact',
  seed: 53,
  emitters: [
    ..._contact(0.04, glints: 12),
    _jetEnd(rate: 80, speed: 1.2),
    _fanEnd(rate: 44, speedMin: 0.8, speedMax: 2.4, lifeMax: 0.24),
  ],
);

/// [rimSparks] end on.
final rimSparksEnd = VfxEffect(
  name: 'rim_sparks_end',
  frames: 16,
  fps: 24,
  loop: true,
  billboardMetres: 1.25,
  pivotX: 0.5,
  pivotY: 1,
  pixelScale: 1,
  anchor: 'rimContact',
  seed: 59,
  emitters: [
    ..._contact(0.06),
    _jetEnd(rate: 260, speed: 2.4),
    _fanEnd(rate: 180, speedMin: 1.2, speedMax: 4.6, spread: 96),
    _grains(
      rate: 18,
      speedMin: 1,
      speedMax: 2.6,
      direction: 90,
      spread: 100,
      lifeMax: 0.36,
    ),
  ],
);

/// [rimSparksShower] end on.
final rimSparksShowerEnd = VfxEffect(
  name: 'rim_sparks_shower_end',
  frames: 16,
  fps: 24,
  loop: true,
  billboardMetres: 2,
  pivotX: 0.5,
  pivotY: 1,
  pixelScale: 1,
  anchor: 'rimContact',
  seed: 61,
  emitters: [
    ..._contact(0.085),
    _jetEnd(rate: 300, speed: 3.6),
    _fanEnd(rate: 300, speedMin: 1.6, speedMax: 6, spread: 100, lifeMax: 0.32),
    _grains(
      rate: 80,
      speedMin: 1.5,
      speedMax: 4.5,
      direction: 90,
      spread: 96,
      lifeMax: 0.6,
    ),
  ],
);

/// The rim-scrape sparks from the side, light to heavy.
final rimSparkSides = [rimSparksLight, rimSparks, rimSparksShower];

/// The same end on, light to heavy (each [rimSparkSides]' name + `_end`).
final rimSparkEnds = [rimSparksLightEnd, rimSparksEnd, rimSparksShowerEnd];

/// The rim-scrape sparks: the three strengths from the side, then the
/// three end on.
final roadEffects = [...rimSparkSides, ...rimSparkEnds];
