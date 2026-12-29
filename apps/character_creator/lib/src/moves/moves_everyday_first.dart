// A grenade thrown and a mine put down as the character's own eyes see
// them, for the first-person file (first_person.dart): the body and the
// head stand still, so the eye stays where the file's camera is; the
// hands come up into the view and go out of it again below. The gun is
// put away while they play. Never on the Moves page or in a character's
// ordinary file.
part of 'moves_everyday.dart';

/// The body as the first-person gun moves hold it.
const _firstStill = <String, List<(double, double, double, double)>>{
  'spine': [(0, 8, -11, 0)],
  'chest': [(0, 7, -14, 0)],
  ..._armsPlaced,
};

/// A hand's way before the eye: (time, x, y, z) from it, base figure
/// metres; between two of them eased, or straight where [quick] says.
Vector3 _firstWay(
  HandScene s,
  List<(double, double, double, double)> keys, {
  (double, double) quick = (-1, -1),
}) {
  var i = 0;
  while (i + 2 < keys.length && s.t >= keys[i + 1].$1) {
    i++;
  }
  final a = keys[i], b = keys[i + 1];
  final u = ((s.t - a.$1) / (b.$1 - a.$1)).clamp(0.0, 1.0);
  final e = a.$1 >= quick.$1 && b.$1 <= quick.$2 ? u : _smooth(u);
  return s.eyes +
      Vector3(
            a.$2 + (b.$2 - a.$2) * e,
            a.$3 + (b.$3 - a.$3) * e,
            a.$4 + (b.$4 - a.$4) * e,
          ) *
          s.k;
}

const _firstPinOut = 0.62, _firstRelease = 1.38, _firstThrowLength = 2.1;

HandGoal _firstThrowRight(HandScene s) {
  final t = s.t;
  final back = _key([(0.8, 0), (1.12, 1)], t);
  final gone = _key([(1.24, 0), (1.5, 1)], t);
  return HandGoal(
    _firstWay(
      s,
      const [
        (0, -0.2, -0.62, 0.16),
        (0.36, -0.08, -0.12, 0.38),
        (0.8, -0.09, -0.13, 0.36),
        (1.12, -0.32, 0.02, 0.1),
        (1.24, -0.27, 0.12, 0.26),
        (_firstRelease, -0.13, 0.05, 0.52),
        (1.6, 0, -0.26, 0.44),
        (_firstThrowLength, -0.2, -0.62, 0.16),
      ],
      quick: (1.12, _firstRelease),
    ),
    palm:
        _v(0.95, 0, -0.3) * (1 - back) +
        (_v(0.2, 0.1, 1) * (1 - gone) + _v(0.3, -0.75, 0.3) * gone) * back,
    fingers:
        _v(0.25, 0.35, 0.9) * (1 - back) +
        (_v(0, 1, 0) * (1 - gone) + _v(0.15, 0.1, 1) * gone) * back,
    pole: _v(-0.7, -1, -0.2),
    reach: 0.985,
  );
}

HandGoal _firstThrowLeft(HandScene s) => HandGoal(
  _firstWay(s, const [
    (0, 0.22, -0.62, 0.16),
    (0.44, -0.03, -0.055, 0.385),
    (0.52, -0.03, -0.055, 0.385),
    (_firstPinOut + 0.14, 0.25, -0.03, 0.38),
    (1.2, 0.22, -0.62, 0.16),
    (_firstThrowLength, 0.22, -0.62, 0.16),
  ]),
  palm: _v(-0.6, -0.5, -0.6),
  fingers: _v(-0.85, 0.25, 0.45),
  pole: _v(0.7, -1, -0.2),
);

const _firstDown = 1.0, _firstArmed = 1.6, _firstPlaceLength = 2.3;

HandGoal _firstPlace(HandScene s, double side) {
  final t = s.t;
  final mid = _firstWay(s, const [
    (0, 0, -0.56, 0.2),
    (0.4, 0, -0.13, 0.46),
    (0.55, 0, -0.13, 0.46),
    (_firstDown, 0, -0.19, 0.57),
    (_firstPlaceLength, 0, -0.19, 0.57),
  ]);
  final off = _key([(_firstDown, 0), (_firstDown + 0.25, 1)], t);
  final away = _key([(1.75, 0), (_firstPlaceLength, 1)], t);
  final hold = HandGoal(
    mid +
        _v(side * (_mineSize.$1 / 2 + 0.05 * off), 0.04 * off, -0.05 * off) *
            s.k,
    palm: _v(-side, 0, 0),
    fingers: _v(-side * 0.1, -0.1, 1),
    pole: _v(side * 0.7, -1, -0.2),
  );
  final gone = HandGoal(
    s.eyes + _v(side * 0.21, -0.56, 0.18) * s.k,
    palm: _v(-side, 0, 0),
    fingers: _v(0, -0.1, 1),
    pole: _v(side * 0.7, -1, -0.2),
  );
  if (side > 0) return _blend(hold, gone, _key([(1.1, 0), (1.7, 1)], t));
  final press = HandGoal(
    mid +
        _v(
              -0.01,
              0.055 +
                  0.07 * (1 - _key([(1.4, 0), (_firstArmed, 1), (1.78, 0)], t)),
              -0.02,
            ) *
            s.k,
    palm: _v(0, -1, 0.1),
    fingers: _v(0.15, -0.2, 0.95),
    pole: _v(-0.7, -1, -0.2),
  );
  return _blend(
    _blend(hold, press, _key([(_firstDown + 0.12, 0), (1.42, 1)], t)),
    gone,
    away,
  );
}

/// The everyday moves only a first-person file has.
final everydayFirst = <Everyday>[
  Everyday(
    'fpThrow',
    'First person: pull the pin and throw a grenade (once)',
    _firstThrowLength,
    const BodyScore(
      s: {},
      j: {
        ..._firstStill,
        'fistR': [(0, 0.6, 0, 0), (1.32, 0.6, 0, 0), (1.44, 0, 0, 0)],
        'fistL': [(0, 0.1, 0, 0), (0.36, 0.2, 0, 0), (0.5, 0.9, 0, 0)],
      },
    ),
    left: _firstThrowLeft,
    right: _firstThrowRight,
    held: const [Held('grenade', 'right', release: _firstRelease)],
    cues: const [('pinOut', _firstPinOut), ('release', _firstRelease)],
    group: 'firstPerson',
  ),
  Everyday(
    'fpPlace',
    'First person: put a mine down and arm it (once)',
    _firstPlaceLength,
    const BodyScore(s: {}, j: _firstStill),
    left: (s) => _firstPlace(s, 1),
    right: (s) => _firstPlace(s, -1),
    held: const [
      Held('mine', 'both', release: _firstDown, size: _mineSize, open: true),
    ],
    cues: const [('armed', _firstArmed)],
    group: 'firstPerson',
  ),
];

final _firstMoves = <String, Move>{
  for (final e in everydayFirst)
    e.id: humanMove(
      scoredMove(Move(e.id, e.label, e.duration, const []), e.score),
    ),
};

/// First-person everyday move [id], or null.
Move? everydayFirstMove(String id) => _firstMoves[id];
