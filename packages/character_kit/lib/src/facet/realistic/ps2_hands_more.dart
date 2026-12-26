part of 'ps2_shape.dart';

// Hand shapes to try, beside the set every character has: each is here to
// be judged, and is dropped by taking its line out of [ps2TryOutHands]
// (and its plan below). A file lists them in `extras.hands.tryOuts`.

/// The hand shapes to try.
const ps2TryOutHands = <PHandShape>[
  PHandShape('openThumb', 'Straight + thumb', tryOut: true),
  PHandShape('fistThumb', 'Fist + thumb', tryOut: true),
  PHandShape('looseFist', 'Loose fist', tryOut: true),
  PHandShape('spread', 'Spread', tryOut: true),
  PHandShape('relaxedThumb', 'Relaxed + thumb', tryOut: true),
  PHandShape('beckon', 'Beckon', tryOut: true),
  PHandShape('horns', 'Horns', tryOut: true),
  PHandShape('ok', 'OK sign', tryOut: true),
  PHandShape('smoke', 'Two fingers', tryOut: true, holds: 'a cigarette'),
  PHandShape(
    'gripThin',
    'Thin grip',
    tryOut: true,
    holds: 'a thin brush, a pen, a slim handle',
  ),
  PHandShape('bottle', 'Wide hold', tryOut: true, holds: 'a bottle, a can'),
  PHandShape('phone', 'Phone hold', tryOut: true, holds: 'a phone, a card'),
];

const _tryOutPlans = <String, _HandPlan>{
  // The straight hand with a small thumb of its own beside it.
  'openThumb': _HandPlan([
    _Fingers(0, 3, bends: [4, 6, 8]),
  ], thumb: _Thumb((0.82, -0.12, 0.56), len: 0.34, base: (0.17, -0.2, 0.82))),
  // The fist with its thumb laid across the fingers' front.
  'fistThumb': _HandPlan(
    [_Fingers(0, 3, wrap: _fistWrap, radii: _fistRadii)],
    hold: 0,
    thumb: _Thumb(
      (0.86, -0.42, 0.28),
      len: 0.5,
      bend: 62,
      toward: (0.1, -0.25, -1),
      base: (0.2, -0.9, 0.9),
    ),
  ),
  // Half closed: a hand at rest by a fighter's side.
  'looseFist': _HandPlan(
    [
      _Fingers(0, 3, wrap: [10, 62, 114, 166, 214]),
    ],
    hold: 0.005,
    round: 0.035,
  ),
  // The fingers apart, the thumb out: a stop, a wave, a catch.
  'spread': _HandPlan(
    [
      _Fingers(0, 0, yaw: 15),
      _Fingers(1, 1, yaw: 5),
      _Fingers(2, 2, yaw: -5),
      _Fingers(3, 3, yaw: -15, lens: [0.21, 0.15, 0.1]),
    ],
    wide: 1.06,
    thumb: _Thumb((0.55, -0.05, 0.85), len: 0.34, base: (0.17, -0.2, 0.8)),
  ),
  'relaxedThumb': _HandPlan([
    _Fingers(0, 3, bends: [14, 22, 20]),
  ], thumb: _Thumb((0.86, -0.3, 0.42), len: 0.32, base: (0.17, -0.3, 0.8))),
  // The index hooked, the rest closed.
  'beckon': _HandPlan([
    _Fingers(0, 0, bends: [10, 70, 60]),
    _Fingers(1, 3, wrap: _fistWrap, radii: _fistRadii),
  ], hold: 0),
  // The index and the little finger up.
  'horns': _HandPlan([
    _Fingers(0, 0, bends: [-6, 0, 0], yaw: 5),
    _Fingers(1, 2, wrap: _fistWrap, radii: _fistRadii),
    _Fingers(3, 3, bends: [-6, 0, 0], yaw: -7, lens: [0.21, 0.15, 0.1]),
  ], hold: 0),
  // The index closed on the thumb, the rest up.
  'ok': _HandPlan([
    _Fingers(0, 0, bends: [52, 50, 20]),
    _Fingers(1, 3, bends: [-4, 6, 6], yaw: -4),
  ], thumb: _Thumb((0.82, -0.56, 0.1), len: 0.42, base: (0.14, -0.8, 0.75))),
  // The first two fingers out, a little apart, the rest closed: what
  // lies between them is held there.
  'smoke': _HandPlan([
    _Fingers(0, 0, bends: [8, 0, 0], yaw: 4),
    _Fingers(1, 1, bends: [8, 0, 0], yaw: -3),
    _Fingers(2, 3, wrap: _fistWrap, radii: _fistRadii),
  ], hold: 0),
  // Closed round a thin handle (a brush as it comes: 2 cm through).
  'gripThin': _HandPlan(
    [
      _Fingers(0, 3, wrap: [8, 72, 136, 200, 262]),
    ],
    hold: 0.0105,
    round: 0.03,
    lean: true,
  ),
  // An open C round something as thick as a bottle or a spray can.
  'bottle': _HandPlan(
    [
      _Fingers(0, 3, wrap: [6, 48, 90, 132]),
    ],
    hold: 0.03,
    round: 0.047,
  ),
  // A flat thing lying in the fingers, the thumb on its face.
  'phone': _HandPlan(
    [
      _Fingers(0, 3, bends: [22, 58, 50]),
    ],
    thin: 0.9,
    thumb: _Thumb((0.9, -0.38, 0.2), len: 0.4, base: (0.16, -0.7, 0.8)),
  ),
};
