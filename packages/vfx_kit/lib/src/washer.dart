// A windscreen washer's water: the jet out of a nozzle on the bonnet
// (`washer_jet`, aimed: its pivot the nozzle, turned the way the car file's
// `gameData.wipers.washers` says), and where it lands on the glass
// (`washer_splash`: laid on the glass, facing out of it, its top up the
// slope). Both loop for as long as the button is held.

import 'effect.dart';

const _blue = 0xFF9CD0F4, _pale = 0xFFDCF2FF, _white = 0xFFFFFFFF;

List<Key<int>> _gone(int a, int b) => [
  Key(0, a),
  Key(0.8, b),
  Key(1, b & 0xFFFFFF),
];

/// The jet: a thin hard stream that breaks into drops, 0.7 m long.
final washerJet = VfxEffect(
  name: 'washer_jet',
  frames: 8,
  fps: 16,
  loop: true,
  pixelScale: 1,
  billboardMetres: 1,
  pivotX: 0.5,
  pivotY: 0.9,
  seed: 611,
  anchor: 'washer',
  aimDegrees: 90,
  emitters: [
    Emitter(
      sprite: SpriteShape.streak,
      rate: 90,
      lifeMin: 0.2,
      lifeMax: 0.24,
      speedMin: 2.9,
      speedMax: 3.1,
      spread: 1.5,
      stretch: 2.2,
      size: const [Key(0, 0.022), Key(1, 0.034)],
      colour: _gone(_white, _blue),
    ),
    Emitter(
      sprite: SpriteShape.dot,
      rate: 80,
      lifeMin: 0.18,
      lifeMax: 0.26,
      speedMin: 2.5,
      speedMax: 3.1,
      spread: 7,
      size: const [Key(0, 0.018), Key(1, 0.03)],
      colour: _gone(_pale, _blue),
    ),
  ],
);

/// Where it lands: drops thrown up and out over the glass, some running
/// back down it.
final washerSplash = VfxEffect(
  name: 'washer_splash',
  frames: 8,
  fps: 16,
  loop: true,
  pixelScale: 1,
  billboardMetres: 1,
  pivotX: 0.5,
  pivotY: 0.6,
  seed: 612,
  anchor: 'washer',
  emitters: [
    Emitter(
      sprite: SpriteShape.dot,
      rate: 110,
      lifeMin: 0.2,
      lifeMax: 0.42,
      speedMin: 0.5,
      speedMax: 1.35,
      direction: 90,
      spread: 75,
      gravity: -3.5,
      size: const [Key(0, 0.036), Key(1, 0.02)],
      colour: _gone(_white, _blue),
    ),
    Emitter(
      sprite: SpriteShape.streak,
      shape: EmitterShape.box,
      width: 0.24,
      height: 0.05,
      rate: 34,
      lifeMin: 0.3,
      lifeMax: 0.45,
      speedMin: 0.35,
      speedMax: 0.7,
      direction: -90,
      spread: 5,
      stretch: 1.6,
      size: const [Key(0, 0.03), Key(1, 0.02)],
      colour: _gone(_pale, _blue),
    ),
  ],
);

/// Both, in display order.
final washerEffects = [washerJet, washerSplash];
