part of 'ps2_shape.dart';

// The low-poly figure's hand shapes: the same set, under the same names,
// as every character's (`hand_set.dart`'s HandShape), so a game or a move
// shows one and hides the rest just the same. Each shape is a model of its
// own, made for its pose (`ps2_block_hands.dart`) and swapped in; the open
// hand is the figure's own ('hand' sheets).

/// A hand shape of the low-poly figure.
class PHandShape {
  const PHandShape(
    this.name,
    this.label, {
    this.optional = false,
    this.tryOut = false,
    this.holds,
  });

  /// Its name in files: a HandShape's own name for the set every
  /// character has.
  final String name;
  final String label;

  /// A gesture hand beside the standard set (as HandShape.optional).
  final bool optional;

  /// One of this creator's own extras: not in every character's set.
  final bool tryOut;

  /// What it is made to hold, if anything.
  final String? holds;
}

/// The hand shapes a low-poly figure's file carries, on each side: the
/// standard set, the gesture hands, then this creator's own extras.
const ps2HandShapes = <PHandShape>[
  PHandShape('open', 'Straight'),
  PHandShape('fist', 'Fist', holds: 'a sword, a bat, a brush'),
  PHandShape('cup', 'Cup', holds: 'a vape wand'),
  PHandShape('relaxed', 'Relaxed'),
  PHandShape('flat', 'Flat'),
  PHandShape('grip', 'Grip', holds: 'a wheel, a handlebar, a rail'),
  PHandShape('pinch', 'Pinch', holds: 'a cigarette, a card, a pen'),
  PHandShape('grab', 'Grab'),
  PHandShape('clasped', 'Clasped'),
  PHandShape('chop', 'Chop'),
  PHandShape('point', 'Point', optional: true),
  PHandShape('peace', 'Peace', optional: true),
  PHandShape('fingerGun', 'Finger gun', optional: true),
  PHandShape('thumbsUp', 'Thumbs up', optional: true),
  PHandShape('trigger', 'Trigger finger', optional: true, holds: 'a gun'),
  PHandShape('middle', 'Middle finger', optional: true),
  // (Beside the set every character has.)
  PHandShape('openThumb', 'Straight + thumb', tryOut: true),
  PHandShape('spread', 'Spread', tryOut: true),
  PHandShape('three', 'Three', tryOut: true),
  PHandShape('four', 'Four', tryOut: true),
  PHandShape('horns', 'Horns', tryOut: true),
  PHandShape('shaka', 'Shaka', tryOut: true),
  PHandShape('ok', 'OK sign', tryOut: true),
  PHandShape('smoke', 'Two fingers', tryOut: true, holds: 'a cigarette'),
];

/// How much bigger or smaller what is held in [m]'s fist is on the body
/// [s] than as it is made (for a fist 10.5 cm across): by the block hand as
/// it is drawn, bigger than the hand's own measure ([FacetSpec.handW]: the
/// height and hand size sliders in it).
double ps2HeldScale(Ps2Model m, FacetSpec s) => s.handW * m.handBlock / 0.105;
