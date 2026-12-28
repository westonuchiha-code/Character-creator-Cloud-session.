// What a car's feelings give off that is no smoke or fire of its own
// (EXPORTS.md, Cars: Feelings and moves): tears from its lamps, little
// arrows of fire out of its exhaust, and the washers' water lying on its
// glass for the wipers to clear. Any of them works on anything.

import 'effect.dart';

const _tear = 0xFF58B4FF, _water = 0xFF7CC4F4, _pale = 0xFFBFE6FF;

Emitter _drops(int perSecond, double size, double x) => Emitter(
  sprite: SpriteShape.drop,
  rate: perSecond.toDouble(),
  lifeMin: 1,
  lifeMax: 1,
  speedMin: 0.02,
  speedMax: 0.05,
  direction: -90,
  gravity: -1.1,
  offsetX: x,
  offsetY: 0.03,
  size: [Key(0, size * 0.4), Key(0.12, size), Key(1, size)],
  colour: const [Key(0, _tear), Key(0.85, _tear), Key(1, 0x0058B4FF)],
);

VfxEffect _falling(String name, int perSecond, double size, int seed) =>
    VfxEffect(
      name: name,
      frames: 16,
      fps: 16,
      loop: true,
      blend: BlendMode.alpha,
      pixelScale: 1,
      billboardMetres: 0.9,
      pivotX: 0.5,
      pivotY: 0.15,
      seed: seed,
      anchor: 'headLamp',
      emitters: [_drops(perSecond, size, 0)],
    );

/// Tears down a face from an eye (a car's: each head lamp), a few and
/// streaming.
final tearsLight = _falling('tears_light', 3, 0.05, 621);
final tearsHeavy = _falling('tears_heavy', 5, 0.058, 622);

/// Thrown up and out in an arc to either side: bawling.
final tearsFountain = VfxEffect(
  name: 'tears_fountain',
  frames: 16,
  fps: 20,
  loop: true,
  blend: BlendMode.alpha,
  pixelScale: 1,
  billboardMetres: 2,
  pivotX: 0.5,
  pivotY: 0.3,
  seed: 623,
  anchor: 'headLamp',
  emitters: [
    for (final way in const [62.0, 118.0])
      Emitter(
        sprite: SpriteShape.drop,
        rate: 10,
        lifeMin: 0.8,
        lifeMax: 0.8,
        speedMin: 2.05,
        speedMax: 2.2,
        direction: way,
        spread: 5,
        gravity: -7.2,
        size: const [Key(0, 0.03), Key(0.12, 0.075), Key(1, 0.075)],
        colour: const [Key(0, _tear), Key(0.85, _tear), Key(1, 0x0058B4FF)],
      ),
  ],
);

/// One little arrow of fire, licking up off a flame: a boost, a power up.
/// Set a few off one after another.
final boostArrow = VfxEffect(
  name: 'boost_arrow',
  frames: 12,
  fps: 16,
  blend: BlendMode.alpha,
  pixelScale: 1,
  billboardMetres: 1.1,
  pivotX: 0.5,
  pivotY: 0.82,
  seed: 624,
  anchor: 'exhaust',
  emitters: [
    for (final (size, up, a, b) in const [
      (0.15, 0.0, 0xFFE8481C, 0xFFC83010),
      (0.115, 0.012, 0xFFFF9A2C, 0xFFF07020),
      (0.07, 0.03, 0xFFFFE070, 0xFFFFC048),
    ])
      Emitter(
        sprite: SpriteShape.bigArrow,
        burst: 1,
        lifeMin: 0.75,
        lifeMax: 0.75,
        speedMin: 1.5,
        speedMax: 1.5,
        drag: 2.4,
        offsetY: up,
        size: [Key(0, size * 0.5), Key(0.15, size), Key(1, size * 0.8)],
        colour: [Key(0, a), Key(0.55, b), Key(1, b & 0xFFFFFF)],
      ),
  ],
);

/// The washers' water as it lies on the glass: drops landing for half a
/// second, creeping down and drying in two. Laid on the windscreen, its
/// pivot the middle of the glass, its top up the slope; only what is on
/// the glass, and not yet wiped, shows.
final washerDrops = VfxEffect(
  name: 'washer_drops',
  frames: 33,
  fps: 16,
  blend: BlendMode.alpha,
  pixelScale: 1,
  billboardMetres: 1.8,
  seed: 625,
  anchor: 'washer',
  emitters: [
    for (final (rate, size, colour) in const [
      (520.0, 0.021, _water),
      (460.0, 0.028, _pale),
      (300.0, 0.035, 0xFFFFFFFF),
    ])
      Emitter(
        shape: EmitterShape.box,
        width: 1.66,
        height: 1.0,
        burst: 3,
        rate: rate,
        emitFor: 0.55,
        lifeMin: 1.35,
        lifeMax: 1.62,
        speedMin: 0.01,
        speedMax: 0.09,
        direction: -90,
        size: [Key(0, size), Key(1, size)],
        sizeJitter: 0.35,
        colour: [
          Key(0, colour & 0xD8FFFFFF),
          Key(0.6, colour & 0xD8FFFFFF),
          Key(1, colour & 0xFFFFFF),
        ],
      ),
  ],
);

/// All of them, in display order.
final actingEffects = [
  tearsLight,
  tearsHeavy,
  tearsFountain,
  boostArrow,
  washerDrops,
];
