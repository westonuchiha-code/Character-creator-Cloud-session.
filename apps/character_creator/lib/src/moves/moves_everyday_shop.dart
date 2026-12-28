// Everyday life, shops: the keeper behind a counter, the hands on it;
// waving a customer over; handing something across; wiping a glass;
// cooking at a stove. The customer is on the far side of the counter
// (+Z); each clip says where the counter or stove stands and what the
// hands hold.
part of 'moves_everyday.dart';

/// The shop counter ahead of the keeper: its top, its near edge, how
/// deep and wide it is.
const _shopTop = 0.95, _shopEdge = 0.24, _shopDeep = 0.6, _shopWide = 1.6;
const _shopCounter = Furniture(
  'counter',
  0,
  _shopTop,
  _shopEdge + _shopDeep / 2,
  _shopWide,
  _shopDeep,
);

/// A hand flat on the shop counter, the arm leaning on it.
HandGoal _shopHand(HandScene s, double side, {double by = 1}) => HandGoal(
  s.base(side * 0.25, _shopTop, _shopEdge + 0.12),
  palm: _v(0, -1, 0),
  fingers: _v(side * 0.18, 0, 0.98),
  pole: _v(side * 0.8, -0.2, -0.6),
  by: by,
);

/// Standing behind the counter: the feet apart, the toes out.
const _behindCounter = <String, List<double>>{
  'lx': [0, 0.06],
  'rx': [0, -0.06],
  'lyaw': [0, 8],
  'ryaw': [0, 10],
};

/// Behind the counter, the hands on it (loop): leaning on the arms a
/// little, the weight going slowly from one foot to the other, a look
/// along the shop and back.
const _counterStand = BodyScore(
  s: {
    ..._behindCounter,
    'pz': [0, 0.03],
    'py': [0, -0.015, 3.0, -0.02, 6.0, -0.015],
    'px': [0, -0.014, 3.0, 0.014, 6.0, -0.014],
    'pp': [0, 7, 3.0, 8, 6.0, 7],
  },
  j: {
    'spine': [(0, 4, 0, 0)],
    'chest': [(0, 3, 0, 0), (3.0, 3, 0, 2), (6.0, 3, 0, 0)],
    'neck': [(0, -4, 0, 0)],
    'head': [
      (0, -7, 0, 0),
      (1.8, -7, 0, 0),
      (2.6, -6, 20, 0),
      (3.9, -6, 18, 0),
      (4.8, -7, 0, 0),
      (6.0, -7, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// Waving a customer over, from and back to [_counterStand]: the right
/// hand up and out over the counter, palm down, the fingers drawn down
/// and back towards her twice, the body leaning in after it, the head
/// up to the customer.
const _counterBeckon = BodyScore(
  s: {
    ..._behindCounter,
    'pz': [0, 0.03, 1.0, 0.045, 2.0, 0.045, 2.8, 0.03],
    'py': [0, -0.015],
    'px': [0, -0.014, 1.0, 0.0, 2.0, 0.0, 2.8, -0.014],
    'pp': [0, 7, 0.9, 11, 2.0, 11, 2.8, 7],
  },
  j: {
    'spine': [(0, 4, 0, 0)],
    'chest': [(0, 3, 0, 0), (0.8, 2, 8, 0), (2.0, 2, 8, 0), (2.8, 3, 0, 0)],
    'neck': [(0, -4, 0, 0)],
    'head': [
      (0, -7, 0, 0),
      (0.6, -12, -4, 0),
      (1.05, -9, -4, 0),
      (1.35, -13, -4, 0),
      (1.7, -9, -4, 0),
      (2.0, -12, -4, 0),
      (2.8, -7, 0, 0),
    ],
    ..._armsPlaced,
  },
);

HandGoal? _beckonRight(HandScene s) {
  final t = s.t;
  final up = _key([(0.1, 0), (0.75, 1), (2.05, 1), (2.7, 0)], t);
  // The fingers drawn down and back: twice.
  final draw = t < 0.75 || t > 2.05
      ? 0.0
      : (1 - math.cos(2 * math.pi * (t - 0.75) / 0.65)) / 2;
  final raised = HandGoal(
    s.base(-0.32, 1.24 - 0.05 * draw, 0.56 - 0.08 * draw),
    palm: _v(0, -1 + 0.55 * draw, 0.12 - 0.95 * draw),
    fingers: _v(0.1, 0.2 - 1.1 * draw, 1 - 0.55 * draw),
    pole: _v(-0.45, -1, -0.2),
    reach: 0.975,
  );
  final out = _blend(_shopHand(s, -1), raised, up);
  return HandGoal(
    out.at + _v(0, math.sin(math.pi * up) * 0.05 * s.k, 0),
    palm: out.palm,
    fingers: out.fingers,
    pole: out.pole,
    reach: 0.975,
  );
}

/// What is handed over stands on the counter by the right hand; the
/// customer takes it out over the far side.
const _goodsAt = (-0.36, _shopTop, 0.4);
const _goodsTo = (-0.08, _shopTop + 0.2, 0.76);
const _goodsTake = 0.7, _goodsGive = 2.3;

/// Handing something over the counter, from and back to
/// [_counterStand]: a look down at it, the right hand takes it, carries
/// it across with the body leaning out over the counter on the left
/// arm, holds it out until it is taken, comes back.
const _counterHand = BodyScore(
  s: {
    ..._behindCounter,
    'pz': [0, 0.03, 0.6, 0.03, 1.8, 0.07, 2.4, 0.07, 3.6, 0.03],
    'py': [0, -0.015, 1.8, -0.03, 2.4, -0.03, 3.6, -0.015],
    'px': [0, -0.014, 0.6, -0.03, 1.8, 0.0, 3.6, -0.014],
    'pp': [0, 7, 0.6, 9, 1.8, 17, 2.4, 17, 3.6, 7],
  },
  j: {
    'spine': [(0, 4, 0, 0), (1.8, 7, 0, 0), (2.4, 7, 0, 0), (3.6, 4, 0, 0)],
    'chest': [
      (0, 3, 0, 0),
      (0.6, 4, -10, 0),
      (1.8, 5, 10, 0),
      (2.4, 5, 10, 0),
      (3.6, 3, 0, 0),
    ],
    'neck': [(0, -4, 0, 0)],
    'head': [
      (0, -7, 0, 0),
      (0.55, 12, -22, 0),
      (0.9, 10, -18, 0),
      (1.8, -16, -3, 0),
      (2.5, -16, -3, 0),
      (3.6, -7, 0, 0),
    ],
    'fistR': [
      (0, 0, 0, 0),
      (0.45, 0, 0, 0),
      (_goodsTake, 0.5, 0, 0),
      (_goodsGive, 0.5, 0, 0),
      (2.6, 0, 0, 0),
      (3.6, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

HandGoal? _counterHandRight(HandScene s) {
  final t = s.t;
  // Round it as it stands: the palm to it from its right.
  final onIt = HandGoal(
    s.base(_goodsAt.$1 - 0.03, _goodsAt.$2 + 0.06, _goodsAt.$3),
    palm: _v(1, 0, 0.15),
    fingers: _v(0.1, 0.05, 1),
    pole: _v(-0.9, -0.4, -0.2),
  );
  // Held out over the far side, turned up for the taking.
  final held = HandGoal(
    s.base(_goodsTo.$1 - 0.03, _goodsTo.$2, _goodsTo.$3),
    palm: _v(0.75, 0.65, 0),
    fingers: _v(0, 0.08, 1),
    pole: _v(-0.8, -0.6, -0.1),
    reach: 0.975,
  );
  final toIt = _key([(0.1, 0), (0.6, 1), (2.45, 1), (2.5, 0)], t);
  final across = _key([(0.9, 0), (1.8, 1), (2.5, 1), (3.4, 0)], t);
  final out = _blend(_blend(_shopHand(s, -1), onIt, toIt), held, across);
  final lift =
      (math.sin(math.pi * _key([(0.1, 0), (0.6, 1)], t)) * 0.035 +
          math.sin(math.pi * across) * 0.05) *
      s.k;
  return HandGoal(
    out.at + _v(0, lift, 0),
    palm: out.palm,
    fingers: out.fingers,
    pole: out.pole,
    reach: out.reach,
  );
}

/// Wiping a glass (loop): the glass in the left hand before the chest,
/// tipped to the right hand, which works a cloth round in its mouth;
/// then it is held up to the light for a look, and wiped again.
const _wipeGlass = BodyScore(
  s: {
    ..._behindCounter,
    'pz': [0, 0.0],
    'py': [0, -0.01],
    'px': [0, 0.012, 1.6, -0.012, 3.2, 0.012],
    'pp': [0, 3],
  },
  j: {
    'spine': [(0, 3, 0, 0)],
    'chest': [(0, 3, 0, 0), (2.4, 0, 0, 0), (3.2, 3, 0, 0)],
    'neck': [(0, 6, 0, 0), (2.4, -2, 0, 0), (3.2, 6, 0, 0)],
    'head': [
      (0, 16, 5, 0),
      (1.0, 17, 2, 0),
      (2.0, 16, 5, 0),
      (2.4, -4, 10, 0),
      (2.8, -4, 10, 0),
      (3.2, 16, 5, 0),
    ],
    'fistL': [(0, 0.55, 0, 0)],
    'fistR': [(0, 0.45, 0, 0)],
    ..._armsPlaced,
  },
);

/// How far the glass is held up for a look.
double _glassUp(double t) =>
    _key([(2.0, 0), (2.4, 1), (2.78, 1), (3.15, 0)], t);

/// The glass's middle and the way up it at the scene's moment.
(Vector3, Vector3) _wipedGlass(HandScene s) {
  final up = _glassUp(s.t);
  final way = (_v(-0.42, 0.8, 0.25) * (1 - up) + _v(-0.1, 1, 0.1) * up)
    ..normalize();
  return (s.base(0.08 + 0.03 * up, 1.13 + 0.2 * up, 0.25 + 0.04 * up), way);
}

HandGoal? _wipeLeft(HandScene s) {
  final (at, way) = _wipedGlass(s);
  return _grip(
    at,
    way,
    _v(-1, 0, 0.1),
    1,
    fist: 0.55,
    pole: _v(0.9, -0.4, -0.1),
  );
}

HandGoal? _wipeRight(HandScene s) {
  final (at, way) = _wipedGlass(s);
  final up = _glassUp(s.t);
  // Round in the glass's mouth: a turn each 0.5 s, still for the look.
  final a = 2 * math.pi * math.min(s.t, 2.0) / 0.5;
  final round =
      (_v(0, 0.3, 1) * math.cos(a) + _v(1, 0.4, 0) * math.sin(a)) *
      (0.022 * s.k * (1 - up));
  return HandGoal(
    at + way * (0.085 * s.k) + round + _v(-0.1, -0.02, 0.0) * (up * s.k),
    palm: -way,
    fingers: _v(0.9, 0.35, 0.2),
    fist: 0.45,
    pole: _v(-0.9, -0.4, -0.1),
  );
}

// ---------------------------------------------------------------- a stove

/// The stove ahead: its top, near edge, depth and width; and the pan
/// on it (its middle).
const _stoveTop = 0.88, _stoveEdge = 0.24, _stoveDeep = 0.6, _stoveWide = 0.75;
const _stove = Furniture(
  'stove',
  0,
  _stoveTop,
  _stoveEdge + _stoveDeep / 2,
  _stoveWide,
  _stoveDeep,
);
const _panAt = (0.02, _stoveTop + 0.04, 0.5);

/// When the pan is shaken (twice, 0.5 s each).
const _shakeFrom = 3.3, _shakeTo = 4.3;

/// Cooking at a stove (loop): the pan's handle in the left hand, the
/// right stirs round in it, the eyes on it; then the spoon is lifted and
/// the pan shaken to and fro twice, the body going with it.
const _cookStove = BodyScore(
  s: {
    ..._behindCounter,
    'pz': [
      0, 0.02, 3.3, 0.02, 3.42, 0.032, 3.67, 0.01, 3.92, 0.032, 4.17, //
      0.01, 4.4, 0.02, 4.8, 0.02,
    ],
    'py': [0, -0.02],
    'px': [0, 0.01, 1.1, -0.008, 2.2, 0.01, 3.3, -0.005, 4.8, 0.01],
    'pp': [0, 7, 3.2, 7, 3.6, 9, 4.3, 9, 4.8, 7],
  },
  j: {
    'spine': [(0, 5, 0, 0)],
    'chest': [
      (0, 4, -4, 0),
      (0.55, 4, 0, 0),
      (1.1, 4, -4, 0),
      (1.65, 4, 0, 0),
      (2.2, 4, -4, 0),
      (2.75, 4, 0, 0),
      (3.3, 4, 3, 0),
      (4.3, 4, 3, 0),
      (4.8, 4, -4, 0),
    ],
    'neck': [(0, 8, 0, 0)],
    'head': [
      (0, 17, -3, 0),
      (3.3, 17, 3, 0),
      (4.3, 15, 4, 0),
      (4.8, 17, -3, 0),
    ],
    'fistL': [(0, 1, 0, 0)],
    'fistR': [(0, 1, 0, 0)],
    ..._armsPlaced,
  },
);

/// The way from the left fist along the pan's handle to the pan.
final _handleWay = _v(-0.55, 0.12, 0.83)..normalize();

HandGoal? _cookLeft(HandScene s) {
  final t = s.t;
  final shake = t < _shakeFrom || t > _shakeTo
      ? 0.0
      : math.sin(2 * math.pi * (t - _shakeFrom) / 0.5);
  final lifted = _key([
    (_shakeFrom - 0.15, 0),
    (_shakeFrom, 1),
    (_shakeTo, 1),
    (4.45, 0),
  ], t);
  final pan = s.base(_panAt.$1, _panAt.$2, _panAt.$3);
  return _grip(
    pan -
        _handleWay * (0.3 * s.k) +
        _handleWay * (0.04 * shake * s.k) +
        _v(0, 0.025 * lifted * s.k, 0),
    _handleWay,
    _v(-0.15, -1, 0),
    1,
    pole: _v(0.9, -0.4, -0.3),
  );
}

HandGoal? _cookRight(HandScene s) {
  final t = s.t;
  final stir = _key([(0, 1), (3.1, 1), (_shakeFrom, 0), (4.5, 0), (4.8, 1)], t);
  final a = 2 * math.pi * math.min(t, _shakeFrom) / 1.1;
  final pan = s.base(_panAt.$1, _panAt.$2, _panAt.$3);
  // The spoon's way from the fist down into the pan.
  final way = _v(0.22, -0.8, 0.56)..normalize();
  final tip =
      pan +
      _v(math.cos(a), 0, math.sin(a)) * (0.05 * stir * s.k) +
      _v(-0.03, 0.02 + 0.09 * (1 - stir), -0.02) * s.k;
  return _grip(
    tip - way * (0.2 * s.k),
    way,
    _v(0.9, 0, 0.3),
    -1,
    pole: _v(-0.9, -0.3, -0.3),
  );
}

/// The shop moves.
final everydayShop = <Everyday>[
  Everyday(
    'counterStand',
    'Behind a counter, hands on it (loop)',
    6.0,
    _counterStand,
    loop: true,
    left: (s) => _shopHand(s, 1),
    right: (s) => _shopHand(s, -1),
    furniture: const [_shopCounter],
    group: 'townShop',
  ),
  Everyday(
    'counterBeckon',
    'Wave a customer over, from behind a counter',
    2.8,
    _counterBeckon,
    left: (s) => _shopHand(s, 1),
    right: _beckonRight,
    furniture: const [_shopCounter],
    group: 'townShop',
  ),
  Everyday(
    'counterHand',
    'Hand something over a counter',
    3.6,
    _counterHand,
    left: (s) => _shopHand(s, 1),
    right: _counterHandRight,
    furniture: const [_shopCounter],
    held: const [
      Held(
        'goods',
        'right',
        take: _goodsTake,
        release: _goodsGive,
        from: _goodsAt,
        to: _goodsTo,
      ),
    ],
    group: 'townShop',
  ),
  Everyday(
    'wipeGlass',
    'Wipe a glass (loop; a glass in the left hand, a cloth in the right)',
    3.2,
    _wipeGlass,
    loop: true,
    left: _wipeLeft,
    right: _wipeRight,
    furniture: const [_shopCounter],
    held: const [Held('glass', 'left'), Held('cloth', 'right')],
    group: 'townShop',
  ),
  Everyday(
    'cookStove',
    'Cook at a stove (loop; a pan in the left hand, a spoon in the right)',
    4.8,
    _cookStove,
    loop: true,
    left: _cookLeft,
    right: _cookRight,
    furniture: const [_stove],
    held: const [Held('pan', 'left'), Held('spoon', 'right')],
    workAt: _panAt,
    cues: const [('shake', _shakeFrom), ('shake', _shakeFrom + 0.5)],
    group: 'townShop',
  ),
];
