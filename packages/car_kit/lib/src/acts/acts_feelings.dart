// The rest of the car feelings: every mood the characters have
// (character_kit's Mood) and every status effect the suite has, each on
// one of the nine cars. Every act is four seconds and loops.
part of 'acts.dart';

const _t4 = 4.0;

/// Goes round [n] times in the act.
double _s(double t, double n, [double ph = 0]) =>
    math.sin(2 * math.pi * (n * t / _t4 + ph));

/// 0, up to 1 between [a] and [b], and 0 again; [r] to get there and back.
double _on(double t, double a, double b, [double r = 0.25]) =>
    key(t, [(a, 0, E.io), (a + r, 1, E.io), (b - r, 1, E.lin), (b, 0, E.io)]);

/// A blink at each of [at].
double _blink(double t, List<double> at) {
  var v = 1.0;
  for (final a in at) {
    v = math.min(
      v,
      key(t, [
        (a, 1, E.lin),
        (a + 0.07, 0, E.lin),
        (a + 0.13, 0, E.lin),
        (a + 0.22, 1, E.lin),
      ]),
    );
  }
  return v;
}

/// The eyes: how far each lid is up (0..1; [r]: its right one, if it is
/// not as the left), lit while they are open.
void _eyes(
  Pose p,
  double v, {
  double? r,
  bool high = false,
  bool lit = true,
  bool brake = false,
  bool reverse = false,
  bool fogs = false,
  Indicate ind = Indicate.off,
}) {
  p
    ..lidL = v.clamp(0.0, 1.0)
    ..lidR = (r ?? v).clamp(0.0, 1.0);
  final open = math.max(p.lidL!, p.lidR!) > 0.12;
  p.lights = CarLights(
    beam: !open || !lit
        ? Beam.off
        : high
        ? Beam.high
        : Beam.low,
    brake: brake,
    reverse: reverse,
    fogs: fogs,
    indicate: ind,
  );
}

void _shiver(Pose p, double t, double k) {
  p.roll += 0.02 * k * _wave(t, 0.1);
  p.yaw += 0.006 * k * _wave(t, 0.1, 0.3);
}

/// A jump off all four at [at]: down, up [high], and down into the springs.
void _leap(Pose p, double t, double at, double dur, double high) {
  p.heave = key(t, [
    (at - 0.22, 0, E.io),
    (at - 0.03, -0.075, E.io),
    (at, 0, E.out),
  ]);
  p.heave = hop(t, at, dur, high) + spring(t, at + dur, -0.07, 3.4, 9);
}

/// Standing on the ground at [x] (its wheels turned by the way there).
void _along(Pose p, ActCar r, double x) {
  p.x = x * math.cos(p.yaw);
  p.z -= x * math.sin(p.yaw);
  p.roll_(x, r.radius);
}

/// The doors as arms (0..1), and the front lid as a mouth.
void _arms(Pose p, double left, [double? right]) {
  for (final (side, v) in [('left', left), ('right', right ?? left)]) {
    p.open['door.$side'] = v.clamp(0.0, 1.0);
    p.open['door.front.$side'] = v.clamp(0.0, 1.0);
  }
}

void _mouth(Pose p, double v) => p.open['bonnet'] = v.clamp(0.0, 1.0);
void _tail(Pose p, double v) => p.open['hatch'] = v.clamp(0.0, 1.0);

/// Sat back on its tail with the nose up by [k] (0..1), or down by it.
void _nose(Pose p, double k) {
  p.front += k > 0 ? 0.13 * k : 0.075 * k;
  p.rear += k > 0 ? -0.05 * k : -0.045 * k;
}

void _low(Pose p, double k) => p.heave = -0.075 * k;

void _bubbleUp(Pose p, String name, double k) => p
  ..emote = name
  ..emoteK = k;

typedef _Do = void Function(Pose p, double t, ActCar r);

const _cars = <(String, int)>[
  ('hotHatch', 0xFFF2C81E),
  ('keiVan', 0xFF58C8B8),
  ('roadster', 0xFFE8488C),
  ('keiTruck', 0xFFD8432A),
  ('gullwingCoupe', 0xFF7A54D8),
  ('tallWagon', 0xFFF08030),
  ('retroCoupe', 0xFF3C9CE8),
  ('microVan', 0xFF9CD040),
  ('kei4x4', 0xFFE8E0C8),
];

/// The acts that blush: with their fog lamps, on cars that have some.
const _rosy = {
  'contentment',
  'love',
  'adoration',
  'serene',
  'smugGlow',
  'joyTears',
  'catCheer',
  'munching',
  'shyness',
  'embarrassment',
  'pout',
  'flirtyWink',
  'status_healing',
};

Act _act(
  String name,
  int car,
  _Do pose, {
  List<Fx> fx = const [],
  double yaw = 1.08,
  double span = 3.6,
  int dissolve = 0,
  (double, Vector3)? release,
}) {
  final (body, paint) = _cars[car];
  final tall = const {
    'keiVan',
    'keiTruck',
    'tallWagon',
    'microVan',
    'kei4x4',
  }.contains(body);
  return Act(
    name,
    body,
    paint,
    _t4,
    pose,
    parts: {
      'headlights': 'popUp',
      if (_rosy.contains(name)) 'fogLamps': 'square',
    },
    fx: fx,
    yaw: yaw,
    dissolve: dissolve,
    release: release,
    span: tall ? span + 0.3 : span,
    target: Vector3(0, tall ? 1.08 : 0.86, 0),
  );
}

Fx _puff(
  double at,
  String on, {
  double scale = 0.8,
  int tint = 0xFFFFFFFF,
  Vector3? off,
  Vector3? drift,
  bool behind = false,
  double rate = 1,
}) => Fx(
  vfx.smokePuff,
  at,
  on: on,
  off: off,
  scale: scale,
  tint: tint,
  drift: drift ?? Vector3(on == 'exhaust' ? -0.5 : 0.35, 0.3, 0),
  behind: behind || on == 'exhaust',
  rate: rate,
);

/// Steam from under the front lid's two sides.
List<Fx> _steam(List<double> at, {double scale = 0.9, int tint = 0xFFFFFFFF}) =>
    [
      for (final a in at)
        for (final z in [-0.6, 0.6])
          _puff(
            a,
            'nose',
            scale: scale,
            tint: tint,
            off: Vector3(-0.35, 0.35, z),
            drift: Vector3(-0.1, 0.8, z * 0.9),
          ),
    ];

Fx _stay(
  vfx.VfxEffect fx, {
  String on = 'roof',
  double x = 0,
  double y = 0.2,
  double z = 0,
  double scale = 1.3,
}) => Fx(fx, 0, on: on, off: Vector3(x, y, z), scale: scale, stay: true);

/// Tears from both head lamps all through the act.
List<Fx> _tears(vfx.VfxEffect fx) => [
  for (final on in const ['lampLeft', 'lampRight'])
    Fx(fx, 0, on: on, stay: true),
];

final _moreActs = <Act>[
  // ------------------------------------------------------ the happy ones
  _act('contentment', 1, (p, t, r) {
    _idle(p, t);
    p.heave = 0.02 * _s(t, 2) - 0.015;
    p.roll += 0.025 * _s(t, 1);
    _eyes(p, 0.32 + 0.05 * _s(t, 2));
    p.blush = 0.8;
  }, fx: [_puff(1.4, 'exhaust', scale: 0.6, rate: 0.6)]),
  _act('amusement', 2, (p, t, r) {
    _idle(p, t);
    final g = _on(t, 0.4, 1.5) + _on(t, 2.2, 3.5);
    p.front += 0.035 * g * _wave(t, 0.22).abs();
    p.roll += 0.03 * g * _wave(t, 0.44);
    _mouth(p, 0.16 * g);
    _eyes(p, 1 - 0.55 * g);
  }),
  _act('laughter', 0, (p, t, r) {
    _idle(p, t);
    final g = _on(t, 0.3, 3.7, 0.3);
    _nose(p, 0.75 * g);
    p.heave = 0.055 * g * _wave(t, 0.25).abs() - 0.02 * g;
    p.roll += 0.045 * g * _wave(t, 0.5);
    _mouth(p, g * (0.35 + 0.2 * _wave(t, 0.25).abs()));
    _tail(p, 0.18 * g * _wave(t, 0.25, 0.25).abs());
    _eyes(p, 1 - 0.95 * g);
  }),
  _act('love', 6, (p, t, r) {
    _idle(p, t);
    for (final b in [0.3, 0.62, 1.3, 1.62, 2.3, 2.62]) {
      p.front += hop(t, b, 0.26, 0.12);
      p.rear += hop(t, b + 0.03, 0.26, 0.06);
    }
    p.yaw = 0.1 * _s(t, 1);
    p.steer = 0.3 * _s(t, 1);
    _eyes(p, _blink(t, [3.1, 3.4]));
    p.blush = 1;
    _bubbleUp(p, 'heart', _on(t, 0.15, 3.6, 0.15));
  }),
  _act('adoration', 7, (p, t, r) {
    _idle(p, t);
    _nose(p, 0.5 + 0.1 * _s(t, 2));
    p.roll += 0.075 * _s(t, 1);
    _tail(p, 0.12 + 0.12 * _s(t, 6).abs());
    _eyes(p, _blink(t, [1.0, 1.3, 2.9]), high: true);
    p.blush = 1;
    _bubbleUp(p, 'heart', _on(t, 1.2, 3.7, 0.15));
  }),
  _act('pride', 4, (p, t, r) {
    _idle(p, t);
    final g = _on(t, 0.2, 3.7, 0.5);
    _nose(p, g);
    p.heave = 0.05 * g;
    p.yaw = -0.14 * g;
    _arms(p, 0.45 * g);
    _eyes(p, 1 - 0.55 * g);
  }),
  _act(
    'relief',
    5,
    (p, t, r) {
      _idle(p, t);
      // (Held up tight, then let go all at once, with a long breath out.)
      final tight = _on(t, 0, 1.25, 0.2);
      p.heave = 0.05 * tight;
      _shiver(p, t, 0.6 * tight);
      p.heave = key(t, [
        (1.2, 0, E.io),
        (1.6, -0.08, E.out),
        (3.1, -0.06, E.io),
        (3.9, 0, E.io),
      ]);
      p.front += spring(t, 1.6, 0.03, 1.6, 3);
      _eyes(
        p,
        key(t, [
          (1.2, 1, E.io),
          (1.6, 0.1, E.io),
          (3, 0.3, E.io),
          (3.6, 1, E.io),
        ]),
      );
      _bubbleUp(p, 'sweat', _on(t, 0.1, 1.2, 0.12));
    },
    fx: [
      for (final a in [1.35, 1.55, 1.75, 2.0])
        _puff(a, 'nose', scale: 0.9, drift: Vector3(0.8, 0.1, 0), rate: 0.7),
    ],
  ),
  _act('excitement', 8, (p, t, r) {
    _idle(p, t);
    for (var i = 0; i < 9; i++) {
      final a = 0.1 + i * 0.4;
      i.isEven
          ? p.front += hop(t, a, 0.36, 0.2)
          : p.rear += hop(t, a, 0.36, 0.2);
      p.roll += hop(t, a, 0.36, i % 4 < 2 ? 0.05 : -0.05);
    }
    p.steer = 0.4 * _s(t, 10);
    _tail(p, 0.25 * _s(t, 10).abs());
    _eyes(p, 1, high: _s(t, 5) > 0, fogs: _s(t, 5) > 0);
  }),
  _act(
    'hope',
    3,
    (p, t, r) {
      _idle(p, t);
      // (Down, then lifting its face to the light and leaning into it.)
      _nose(
        p,
        key(t, [
          (0, -0.7, E.io),
          (0.5, -0.7, E.io),
          (1.7, 0.7, E.io),
          (3.1, 0.75, E.lin),
          (4, -0.7, E.io),
        ]),
      );
      _eyes(
        p,
        key(t, [
          (0.4, 0.3, E.io),
          (1.5, 1, E.io),
          (3.2, 1, E.lin),
          (4, 0.3, E.io),
        ]),
        high: t > 1.5 && t < 3.2,
      );
    },
    fx: [
      Fx(
        vfx.interactSparkle,
        1.5,
        on: 'nose',
        off: Vector3(0.1, 0.4, 0.5),
        scale: 1.2,
        until: 3.1,
      ),
    ],
  ),
  _act(
    'triumph',
    6,
    (p, t, r) {
      _idle(p, t);
      _leap(p, t, 0.45, 0.5, 0.65);
      final g = _on(t, 1.1, 3.7, 0.2);
      p.front += 0.42 * g + 0.03 * g * _wave(t, 0.33);
      p.rear += -0.05 * g;
      _arms(p, _on(t, 0.4, 3.6, 0.15));
      _eyes(p, 1, high: t > 0.45 && t < 3.6, fogs: true);
    },
    fx: [
      Fx(
        vfx.confettiBurst,
        0.9,
        on: 'roof',
        off: Vector3(0, -0.5, 0),
        scale: 0.8,
      ),
    ],
  ),
  _act('cheer', 1, (p, t, r) {
    _idle(p, t);
    for (final a in [0.35, 1.2, 2.05, 2.9]) {
      _leap(p, t, a, 0.42, 0.32);
      _arms(
        p,
        math.max(p.open['door.left'] ?? 0, _on(t, a - 0.05, a + 0.5, 0.12)),
      );
    }
    _eyes(p, 1, high: _s(t, 5) > 0);
    _bubbleUp(p, 'music', _on(t, 0.3, 3.7, 0.15));
  }),
  _act(
    'serene',
    4,
    (p, t, r) {
      p.heave = -0.02 + 0.045 * _s(t, 1);
      p.roll += 0.012 * _s(t, 1, 0.25);
      _eyes(p, 0, lit: false);
      p.blush = 0.4;
    },
    fx: [
      for (final a in [0.6, 2.6])
        Fx(
          vfx.leavesFall,
          a,
          on: 'ground',
          off: Vector3(0.4, 0.3, 0.3),
          scale: 1.1,
          rate: 0.6,
        ),
    ],
  ),
  _act(
    'spirited',
    0,
    (p, t, r) {
      _idle(p, t);
      // (Revving on its toes, then two sharp nods: ready.)
      final g = _on(t, 0.2, 2.4, 0.2);
      p.rear += 0.05 * g;
      p.roll += 0.02 * g * _wave(t, 0.2);
      p.front += hop(t, 2.5, 0.28, 0.2) + hop(t, 2.95, 0.28, 0.2);
      p.steer = 0.35 * g * _s(t, 4);
      _eyes(p, 0.8, high: t > 2.4 && t < 3.5);
    },
    fx: [
      for (final a in [0.5, 1.0, 1.5, 2.0])
        _puff(a, 'exhaust', scale: 0.8, behind: true),
    ],
  ),
  _act(
    'smugGlow',
    2,
    (p, t, r) {
      _idle(p, t);
      _nose(p, 0.6);
      p.roll += 0.035 + 0.02 * _s(t, 1);
      p.yaw = -0.18 + 0.05 * _s(t, 1);
      _eyes(p, 0.38);
      p.blush = 1;
    },
    fx: [
      _stay(
        vfx.interactSparkle,
        on: 'nose',
        x: -0.4,
        y: 0.65,
        z: 0.5,
        scale: 1,
      ),
    ],
  ),
  _act('joyTears', 7, (p, t, r) {
    _idle(p, t);
    p.heave = 0.05 * _wave(t, 0.4).abs() - 0.01;
    p.roll += 0.03 * _wave(t, 0.8);
    _tail(p, 0.2 * _s(t, 5).abs());
    _eyes(p, 0.35);
    p.blush = 0.8;
  }, fx: _tears(vfx.tearsHeavy)),
  _act('catCheer', 8, (p, t, r) {
    _idle(p, t);
    // (Paws up in turn: one front corner, then the other.)
    for (var i = 0; i < 6; i++) {
      final k = hop(t, 0.2 + i * 0.6, 0.5, 1);
      p.front += 0.16 * k;
      p.roll += (i.isEven ? 0.12 : -0.12) * k;
    }
    _eyes(p, 0.3);
    p.blush = 1;
  }),
  _act(
    'wonder',
    3,
    (p, t, r) {
      _idle(p, t);
      _nose(p, 0.8 * _on(t, 0.2, 3.8, 0.8));
      p.yaw = 0.22 * _s(t, 1);
      p.steer = 0.4 * _s(t, 1, 0.05);
      _eyes(p, _blink(t, [0.3, 3.6]), high: true);
    },
    fx: [
      _stay(vfx.fireflies, on: 'ground', x: 0.4, y: 0.7, z: 0.6, scale: 1.1),
    ],
  ),

  // ----------------------------------------------- surprise and thought
  _act('surprise', 5, (p, t, r) {
    _idle(p, t);
    p.heave = hop(t, 0.5, 0.36, 0.42) + spring(t, 0.86, -0.07, 3.4, 8);
    _arms(p, _on(t, 0.5, 1.7, 0.12) * 0.5);
    _along(p, r, -0.22 * _on(t, 0.5, 3.6, 0.5));
    _eyes(p, t < 0.48 ? 0.6 : 1, high: t > 0.48 && t < 2.8);
    _bubbleUp(p, 'exclaim', _on(t, 0.48, 2.6, 0.1));
  }),
  _act('awe', 6, (p, t, r) {
    _idle(p, t);
    final g = _on(t, 0.3, 3.8, 0.9);
    _nose(p, g);
    _along(p, r, -0.3 * g);
    _mouth(p, 0.3 * g);
    _eyes(p, 0.6 + 0.4 * g, high: g > 0.7);
  }),
  _act('shock', 0, (p, t, r) {
    // (A jolt, every lid thrown open, then not a thing moves.)
    p.heave = hop(t, 0.4, 0.3, 0.3) + spring(t, 0.7, -0.06, 4, 9);
    final g = _on(t, 0.4, 3.7, 0.1);
    _arms(p, 0.7 * g);
    _mouth(p, 0.6 * g);
    _tail(p, 0.5 * g);
    _shiver(p, t, 0.35 * g);
    _eyes(p, t < 0.4 ? 0.6 : 1, high: g > 0.5);
    _bubbleUp(p, 'exclaim', _on(t, 0.42, 1.7, 0.1));
  }),
  _act('disbelief', 7, (p, t, r) {
    _idle(p, t);
    // (A look, a look away, shut eyes, and back for a second look.)
    p.yaw = key(t, [
      (0.3, 0, E.io),
      (0.7, 0.4, E.io),
      (1.3, 0.4, E.lin),
      (1.55, -0.12, E.back),
      (3.2, -0.12, E.lin),
      (3.7, 0, E.io),
    ]);
    p.steer = p.yaw;
    p.front += hop(t, 1.45, 0.3, 0.14);
    _eyes(p, _blink(t, [0.8, 1.05, 1.9, 2.15, 2.4]), high: t > 1.5 && t < 3.3);
    _bubbleUp(p, 'question', _on(t, 1.6, 3.4, 0.1));
  }),
  _act('confusion', 1, (p, t, r) {
    _idle(p, t);
    final tilt = key(t, [
      (0.2, 0, E.io),
      (0.6, 1, E.back),
      (1.7, 1, E.lin),
      (2.2, -1, E.back),
      (3.3, -1, E.lin),
      (3.8, 0, E.io),
    ]);
    p.roll += 0.1 * tilt;
    p.yaw = 0.1 * tilt;
    p.steer = 0.3 * tilt;
    _eyes(p, tilt > 0 ? 1 : 1 + 0.55 * tilt, r: tilt > 0 ? 1 - 0.55 * tilt : 1);
    _bubbleUp(p, 'question', _on(t, 0.4, 3.6, 0.12));
  }),
  _act('curiosity', 2, (p, t, r) {
    _idle(p, t);
    // (Creeps up, sniffs left, sniffs right, creeps back.)
    final g = key(t, [
      (0.2, 0, E.io),
      (1.0, 1, E.io),
      (3.0, 1, E.lin),
      (3.9, 0, E.io),
    ]);
    _along(p, r, 0.5 * g);
    _nose(p, -0.8 * g);
    p.steer = 0.5 * g * _s(t, 2);
    p.roll += 0.05 * g * _s(t, 2);
    for (final a in [1.2, 1.5, 2.2, 2.5]) {
      p.front += hop(t, a, 0.18, 0.045);
    }
    _eyes(p, _blink(t, [1.9]), high: g > 0.9);
  }),
  _act('thinking', 4, (p, t, r) {
    _idle(p, t);
    p.roll += 0.06 * _on(t, 0.2, 3.8, 0.4);
    p.steer = 0.45 * _on(t, 0.2, 2.6, 0.4);
    _nose(p, 0.35 * _on(t, 0.2, 2.7, 0.4));
    p.front += hop(t, 2.8, 0.3, 0.14);
    _eyes(p, t > 2.7 ? 1 : 0.55, r: 1, high: t > 2.75 && t < 3.6);
    t < 2.7
        ? _bubbleUp(p, 'dots', _on(t, 0.4, 2.65, 0.12))
        : _bubbleUp(p, 'idea', _on(t, 2.72, 3.85, 0.1));
  }),
  _act(
    'nostalgia',
    8,
    (p, t, r) {
      _idle(p, t);
      _nose(p, 0.45);
      p.yaw = 0.2 + 0.03 * _s(t, 1);
      p.roll += 0.03 * _s(t, 1);
      _eyes(p, 0.35 + 0.08 * _s(t, 1));
      _bubbleUp(p, 'music', _on(t, 0.6, 3.4, 0.15));
    },
    fx: [
      Fx(
        vfx.leavesFall,
        0.4,
        on: 'ground',
        off: Vector3(0.2, 0.3, 0.4),
        scale: 1.2,
        rate: 0.6,
      ),
    ],
  ),
  _act(
    'determination',
    3,
    (p, t, r) {
      _idle(p, t);
      // (Eyes shut, a breath; then down on its springs, eyes on you.)
      final g = key(t, [
        (0.9, 0, E.io),
        (1.15, 1, E.out),
        (3.5, 1, E.lin),
        (3.9, 0, E.io),
      ]);
      p.heave = 0.03 * _on(t, 0.1, 1, 0.4) - 0.055 * g;
      p.front += -0.02 * g + spring(t, 1.15, -0.02, 4, 7);
      p.roll += 0.008 * g * _wave(t, 0.1);
      _eyes(
        p,
        key(t, [
          (0, 0.6, E.io),
          (0.2, 0, E.io),
          (0.95, 0, E.lin),
          (1.1, 0.6, E.out),
        ]),
        high: g > 0.6,
      );
    },
    fx: [
      _puff(1.15, 'exhaust', scale: 1.1, behind: true),
      _puff(1.3, 'exhaust', behind: true),
    ],
  ),
  _act('resolve', 5, (p, t, r) {
    _idle(p, t);
    // (One slow, sure nod, and it rolls up to the mark.)
    p.front += -0.07 * _on(t, 0.4, 1.3, 0.4);
    _along(p, r, 0.35 * _on(t, 1.4, 3.9, 0.5));
    p.front += spring(t, 1.9, -0.03, 2.4, 5);
    _eyes(p, 0.65, high: t > 1.3 && t < 3.4);
  }),

  // -------------------------------------------------------- the tired ones
  _act('boredom', 1, (p, t, r) {
    _idle(p, t);
    p.roll += 0.06;
    p.steer = 0.5 * _s(t, 1);
    // (A front corner tapping.)
    for (final a in [0.6, 0.85, 1.1, 2.6, 2.85, 3.1]) {
      p.front += hop(t, a, 0.2, 0.035);
    }
    _eyes(p, 0.3 * _blink(t, [1.8]) + 0.02);
    _bubbleUp(p, 'dots', _on(t, 1.4, 3.6, 0.15));
  }),
  _act(
    'sleepiness',
    0,
    (p, t, r) {
      // (Nods off, slower and lower, starts awake, and off again.)
      final d = key(t, [
        (0, 0, E.io),
        (2.5, 1, E.inn),
        (2.6, 0, E.out),
        (4, 0, E.lin),
      ]);
      _nose(p, -d);
      p.roll += 0.06 * d;
      p.heave = hop(t, 2.55, 0.25, 0.08);
      _eyes(
        p,
        key(t, [
          (0, 0.55, E.io),
          (1.2, 0.25, E.io),
          (1.5, 0.4, E.io),
          (2.5, 0, E.io),
          (2.6, 1, E.out),
          (3.2, 0.9, E.io),
          (4, 0.55, E.io),
        ]),
      );
    },
    fx: [
      Fx(
        vfx.sleepZzz,
        0.9,
        on: 'roof',
        off: Vector3(0, 0.1, 0),
        scale: 1,
        until: 2.5,
      ),
    ],
  ),
  _act(
    'exhaustion',
    6,
    (p, t, r) {
      // (Panting: the whole body, mouth open.)
      _low(p, 0.7);
      p.front += 0.035 * _s(t, 6);
      p.rear += 0.012 * _s(t, 6, 0.1);
      p.steer = 0.35;
      _mouth(p, 0.2 + 0.08 * _s(t, 6));
      _eyes(p, 0.25);
      _bubbleUp(p, 'sweat', 1);
    },
    fx: [
      for (var i = 0; i < 6; i++)
        _puff(0.2 + i * 2 / 3, 'nose', scale: 0.6, drift: Vector3(0.7, 0, 0)),
    ],
  ),
  _act('drained', 3, (p, t, r) {
    _low(p, 1);
    p.roll += 0.03 + 0.006 * _s(t, 1);
    p.toe = -0.2;
    _eyes(p, 0.16 + 0.06 * _s(t, 1), lit: (t * 20).round() % 23 > 3);
    p.grey = 0.55;
    _bubbleUp(p, 'gloom', 1);
  }),
  _act(
    'haggard',
    7,
    (p, t, r) {
      _idle(p, t);
      _low(p, 0.6);
      p.roll += 0.04 * _s(t, 1);
      p.z += 0.05 * _s(t, 1, 0.1);
      // (A cough, now and then.)
      for (final a in [1.0, 1.3, 2.9]) {
        p.front += hop(t, a, 0.2, 0.09);
        p.roll += spring(t, a, 0.04, 6, 9);
      }
      _eyes(p, 0.3, r: 0.5);
      p.grey = 0.3;
    },
    fx: [
      for (final a in [1.0, 1.3, 2.9])
        _puff(a, 'exhaust', tint: _dark, scale: 0.9),
    ],
  ),
  _act(
    'grubby',
    8,
    (p, t, r) {
      _idle(p, t);
      // (Itches, and shakes itself like a wet dog.)
      final g = _on(t, 1.1, 2.4, 0.15);
      p.roll += 0.11 * g * _wave(t, 0.2);
      p.yaw = 0.04 * g * _wave(t, 0.2, 0.2);
      _eyes(p, 1 - g);
      p.tint = 0xFF7A5C38;
      p.tintK = 0.34;
    },
    fx: [
      _stay(vfx.binFlies, y: 0.15, scale: 1.1),
      for (final a in [1.2, 1.5, 1.8, 2.1])
        _puff(
          a,
          'mid',
          tint: 0xFFA88A60,
          off: Vector3(0, 0.2, a > 1.6 ? 0.9 : -0.9),
          drift: Vector3(0, 0.2, a > 1.6 ? 0.9 : -0.9),
        ),
    ],
  ),
  _act(
    'munching',
    5,
    (p, t, r) {
      _idle(p, t);
      final g = _on(t, 0.2, 3.4, 0.2);
      _mouth(p, 0.3 * g * _s(t, 7).abs());
      p.front += 0.02 * g * _s(t, 14);
      p.heave = -0.05 * _on(t, 3.4, 3.8, 0.15);
      _eyes(p, 0.35);
      p.blush = 0.7;
    },
    fx: [
      for (final a in [0.6, 1.2, 1.8, 2.4])
        Fx(
          vfx.footstepDust,
          a,
          on: 'ground',
          off: Vector3(1.9, 0.05, 0.2),
          scale: 0.8,
        ),
    ],
  ),

  // ------------------------------------------------ shy, sorry and lonely
  _act('shyness', 2, (p, t, r) {
    _idle(p, t);
    final hide = _on(t, 0.5, 3.0, 0.4);
    p.yaw = 0.5 * hide;
    p.steer = 0.4 * hide;
    _low(p, 0.5 * hide);
    _eyes(
      p,
      key(t, [
        (0.5, 0.8, E.io),
        (0.9, 0, E.io),
        (1.6, 0, E.lin),
        (1.75, 0.4, E.io),
        (2.2, 0.4, E.lin),
        (2.3, 0, E.io),
        (2.9, 0, E.lin),
        (3.3, 0.8, E.io),
      ]),
    );
    p.blush = 1;
  }),
  _act('embarrassment', 0, (p, t, r) {
    _idle(p, t);
    _low(p, 0.6);
    p.toe = 0.35;
    p.roll += 0.03 * _s(t, 4);
    _eyes(p, 0.2, brake: true);
    p.blush = 1;
    p.tint = 0xFFFF4060;
    p.tintK = 0.22 * _on(t, 0.4, 3.6, 0.6);
    _bubbleUp(p, 'sweat', _on(t, 0.6, 3.6, 0.15));
  }, fx: _steam([1.0, 1.8, 2.6], scale: 0.7)),
  _act('guilt', 4, (p, t, r) {
    _idle(p, t);
    _nose(p, -0.9);
    p.yaw = 0.3;
    // (Glances up at you, and away again.)
    final g = _on(t, 1.2, 1.9, 0.12) + _on(t, 2.5, 3.0, 0.12);
    p.steer = -0.35 + 0.75 * g;
    _eyes(p, 0.2 + 0.4 * g);
    _bubbleUp(p, 'sweat', _on(t, 1.2, 3.4, 0.12));
  }),
  _act('shame', 7, (p, t, r) {
    _idle(p, t);
    // (Turns its back, and makes itself small.)
    final g = _on(t, 0.1, 3.9, 0.8);
    p.yaw = 2.0 * g;
    p.steer = 0.4 * _on(t, 0.1, 1.0, 0.2) - 0.4 * _on(t, 3.0, 3.9, 0.2);
    _low(p, g);
    _eyes(p, 0.5 - 0.5 * g);
    _bubbleUp(p, 'gloom', _on(t, 1, 3.2, 0.2));
  }),
  _act('longing', 6, (p, t, r) {
    _idle(p, t);
    // (Reaches forward, wants to go, sinks back.)
    final g = _on(t, 0.4, 3.0, 1.0);
    _along(p, r, 0.35 * g);
    p.front += 0.07 * g;
    p.rear += 0.03 * g;
    p.heave = -0.06 * _on(t, 2.8, 4.0, 0.5);
    _eyes(p, 0.45 + 0.4 * g);
  }, fx: [_puff(2.9, 'nose', scale: 0.8, rate: 0.6)]),
  _act(
    'loneliness',
    1,
    (p, t, r) {
      _idle(p, t);
      _low(p, 0.6);
      p.yaw = -0.25 + 0.35 * _s(t, 1);
      p.steer = 0.4 * _s(t, 1, 0.1);
      _eyes(p, 0.4 * _blink(t, [1.0, 3.0]) + 0.02);
      _bubbleUp(p, 'dots', _on(t, 0.5, 3.5, 0.2));
    },
    fx: [
      Fx(vfx.dustBlowing, 0, on: 'ground', off: Vector3(0, 0.4, 1), scale: 0.9),
    ],
  ),
  _act('sadness', 3, (p, t, r) {
    _idle(p, t);
    _nose(p, -1 + 0.12 * _s(t, 1));
    p.roll += 0.02;
    _eyes(p, 0.3 * _blink(t, [1.4, 3.2]) + 0.02);
    _bubbleUp(p, 'sad', _on(t, 0.6, 3.4, 0.15));
  }, fx: _tears(vfx.tearsLight)),
  _act('grief', 4, (p, t, r) {
    // (Down on the ground; sobs run through it.)
    _low(p, 0.95);
    _nose(p, -0.15);
    final g = _on(t, 0.3, 1.6, 0.2) + _on(t, 2.1, 3.6, 0.2);
    p.front += 0.03 * g * _wave(t, 0.4).abs();
    p.roll += 0.02 * g * _wave(t, 0.2);
    _eyes(p, 0.05);
    p.grey = 0.35;
    _bubbleUp(p, 'gloom', 1);
  }, fx: _tears(vfx.tearsHeavy)),
  _act('crying', 0, (p, t, r) {
    _idle(p, t);
    _nose(p, -0.6);
    p.front += 0.03 * _wave(t, 0.4).abs();
    p.roll += 0.015 * _wave(t, 0.2);
    _eyes(p, 0.25);
  }, fx: _tears(vfx.tearsHeavy)),
  _act('bawling', 5, (p, t, r) {
    _idle(p, t);
    _nose(p, 0.9);
    p.front += 0.05 * _wave(t, 0.33).abs();
    p.roll += 0.05 * _s(t, 6);
    _mouth(p, 0.5 + 0.15 * _s(t, 6));
    _eyes(p, 0.15);
  }, fx: _tears(vfx.tearsFountain)),

  // ------------------------------------------------------ worry and fear
  _act('worry', 8, (p, t, r) {
    _idle(p, t);
    // (Up and down, up and down.)
    final x = 0.3 * _s(t, 2);
    _along(p, r, x);
    p.front += -0.03 + 0.02 * _s(t, 2, 0.25);
    p.steer = 0.15 * _s(t, 4);
    _eyes(p, 0.6, r: 0.75);
    _bubbleUp(p, 'sweat', 1);
  }),
  _act('anxiety', 2, (p, t, r) {
    _idle(p, t);
    _low(p, 0.5);
    _shiver(p, t, 0.7);
    p.steer = 0.45 * (_s(t, 3) > 0 ? 1 : -1);
    p.toe = 0.2;
    _eyes(p, _blink(t, [0.4, 0.8, 1.7, 2.1, 2.5, 3.5]));
    _bubbleUp(p, 'sweat', 1);
  }),
  _act('nervousLaugh', 7, (p, t, r) {
    _idle(p, t);
    final g = _on(t, 0.3, 1.4, 0.15) + _on(t, 2.0, 3.1, 0.15);
    p.front += 0.035 * g * _wave(t, 0.2).abs();
    _along(p, r, -0.2 * _on(t, 0.4, 3.8, 0.8));
    _mouth(p, 0.12 * g);
    p.steer = 0.4 * _on(t, 1.4, 2.0, 0.2);
    _eyes(p, 0.45);
    _bubbleUp(p, 'sweat', _on(t, 0.6, 3.6, 0.12));
  }),
  _act('nervousSmile', 4, (p, t, r) {
    _idle(p, t);
    p.heave = 0.03;
    _shiver(p, t, 0.35);
    p.steer =
        0.5 *
        key(t, [
          (1.2, 0, E.io),
          (1.35, 1, E.out),
          (2.0, 1, E.lin),
          (2.15, 0, E.out),
        ]);
    _eyes(p, _blink(t, [0.8, 2.6, 2.9]));
    _mouth(p, 0.07);
    _bubbleUp(p, 'sweat', _on(t, 1.2, 3.6, 0.12));
  }),
  _act('jitters', 5, (p, t, r) {
    _idle(p, t);
    // (Too much coffee: every corner on its own.)
    p.front += 0.03 * _wave(t, 0.16);
    p.rear += 0.03 * _wave(t, 0.2, 0.3);
    p.roll += 0.045 * _wave(t, 0.25);
    p.steer = 0.2 * _wave(t, 0.2);
    _tail(p, 0.1 * _wave(t, 0.2).abs());
    _eyes(p, 1, high: true);
  }),
  _act('startled', 1, (p, t, r) {
    _idle(p, t);
    p.rear += hop(t, 0.8, 0.34, 0.3);
    p.front += hop(t, 0.84, 0.34, 0.24);
    p.yaw = key(t, [
      (0.85, 0, E.lin),
      (1.1, -0.45, E.out),
      (2.6, -0.45, E.lin),
      (3.6, 0, E.io),
    ]);
    p.front += spring(t, 1.18, -0.05, 3.6, 8);
    _eyes(p, t < 0.78 ? 0.45 : 1, high: t > 0.78 && t < 2.4);
    _bubbleUp(p, 'exclaim', _on(t, 0.8, 2.0, 0.08));
  }),
  _act('fear', 6, (p, t, r) {
    _idle(p, t);
    final g = _on(t, 0.2, 3.8, 0.4);
    _along(p, r, -0.4 * g);
    _low(p, 0.8 * g);
    _shiver(p, t, 1.6 * g);
    p.toe = 0.3 * g;
    _bubbleUp(p, 'sweat', _on(t, 0.4, 3.7, 0.12));
    _eyes(p, 1 - 0.3 * g, r: 1);
  }),
  _act(
    'terror',
    3,
    (p, t, r) {
      // (Backs off hard, wheels spinning, screaming.)
      final g = _on(t, 0.3, 3.7, 0.45);
      _along(p, r, -0.55 * g);
      _nose(p, 0.7 * g);
      _shiver(p, t, 1.7 * g);
      p.spinF += 30 * _on(t, 0.6, 3.0, 0.4) * 0.2 * _s(t, 1);
      p.spinR = p.spinF + 2 * math.pi * 5 * t / _t4;
      _eyes(p, 1, high: true, reverse: t > 0.2 && t < 3);
      _bubbleUp(p, 'exclaim', _on(t, 0.3, 3.6, 0.1));
    },
    fx: [
      for (var i = 0; i < 7; i++)
        _puff(
          0.4 + i * 0.35,
          'rearWheel',
          tint: _dust,
          off: Vector3(0.3, 0.1, i.isEven ? 0.6 : -0.6),
          drift: Vector3(0.9, 0.2, 0),
          behind: i.isOdd,
        ),
    ],
  ),
  _act('panic', 8, (p, t, r) {
    _idle(p, t);
    // (Both arms going, turning this way and that, everything flashing.)
    _arms(p, 0.5 + 0.5 * _s(t, 8), 0.5 - 0.5 * _s(t, 8));
    p.yaw = 0.3 * _s(t, 3);
    p.steer = 0.5 * _s(t, 3, 0.2);
    p.heave = 0.06 * _s(t, 8).abs();
    p.roll += 0.06 * _s(t, 6);
    _eyes(
      p,
      1,
      high: _s(t, 8) > 0,
      ind: _s(t, 6) > 0 ? Indicate.left : Indicate.right,
    );
    _bubbleUp(p, 'exclaim', 1);
  }),
  _act('shocked', 2, (p, t, r) {
    // (The colour goes out of it.)
    final g = _on(t, 0.4, 3.6, 0.2);
    p.heave = hop(t, 0.35, 0.22, 0.12);
    p.rear += -0.04 * g;
    p.front += 0.06 * g;
    _mouth(p, 0.4 * g);
    _eyes(p, 1, high: g > 0.5);
    p.grey = 0.85 * g;
    _bubbleUp(p, 'gloom', _on(t, 0.6, 3.5, 0.12));
  }),
  _act('aghast', 7, (p, t, r) {
    final g = _on(t, 0.5, 3.6, 0.5);
    _along(p, r, -0.45 * g);
    _nose(p, 0.9 * g);
    p.roll += 0.05 * g;
    _mouth(p, 0.7 * g);
    _shiver(p, t, 0.4 * g);
    _eyes(p, 1, high: g > 0.4);
    _bubbleUp(p, 'exclaim', _on(t, 0.5, 1.8, 0.1));
  }),
  _act('hollowDread', 4, (p, t, r) {
    _low(p, 0.85);
    p.roll += 0.004 * _wave(t, 0.1);
    _eyes(
      p,
      1,
      lit: const {0, 1, 2, 3, 26, 27, 50, 51, 52}.contains((t * 20).round()),
    );
    p.grey = 0.8;
    p.tint = 0xFF302848;
    p.tintK = 0.35 + 0.1 * _s(t, 1);
    _bubbleUp(p, 'gloom', 1);
  }),

  // --------------------------------------------------------- hurt and ill
  _act(
    'pain',
    0,
    (p, t, r) {
      _idle(p, t);
      // (Favours one corner; throbs.)
      for (final a in [0.4, 1.4, 2.4, 3.2]) {
        final k = hop(t, a, 0.4, 1);
        p.front += 0.07 * k;
        p.roll += -0.07 * k;
      }
      p.roll += -0.05;
      p.front += -0.02;
      p.steer = -0.3;
      _shiver(p, t, 0.4);
      _eyes(p, 0.1, r: 0.35);
    },
    fx: [
      ..._tears(vfx.tearsLight),
      for (final a in [0.4, 1.4, 2.4])
        Fx(
          vfx.stunHit,
          a,
          on: 'nose',
          off: Vector3(-0.2, 0.05, 0.65),
          scale: 0.5,
        ),
    ],
  ),
  _act(
    'strain',
    5,
    (p, t, r) {
      // (Pushing at something that will not move.)
      final g = _on(t, 0.3, 3.4, 0.4);
      p.rear += -0.065 * g;
      p.front += 0.03 * g;
      _shiver(p, t, 1.1 * g);
      p.spinR = -2 * math.pi * 6 * key(t, [(0.3, 0, E.inn), (3.4, 1, E.lin)]);
      _eyes(p, 0.75 - 0.6 * g);
      p.tint = 0xFFFF3020;
      p.tintK = 0.22 * g;
      _bubbleUp(p, 'sweat', _on(t, 0.8, 3.5, 0.12));
    },
    fx: [
      for (var i = 0; i < 8; i++)
        _puff(
          0.6 + i * 0.35,
          'rearWheel',
          tint: _dust,
          off: Vector3(-0.3, 0.1, i.isEven ? 0.6 : -0.6),
          drift: Vector3(-0.9, 0.2, 0),
          behind: i.isOdd,
        ),
    ],
  ),
  _act('strainPucker', 6, (p, t, r) {
    // (Something very sour.)
    _idle(p, t);
    final g = _on(t, 0.4, 2.8, 0.3);
    p.heave = -0.07 * g;
    p.toe = 0.4 * g;
    _shiver(p, t, g);
    p.heave = hop(t, 2.9, 0.3, 0.12);
    p.roll += 0.09 * _on(t, 2.9, 3.7, 0.15) * _wave(t, 0.2);
    _eyes(p, 1 - g);
    p.tint = 0xFFE8E020;
    p.tintK = 0.3 * g;
  }),
  _act('dizzy', 2, (p, t, r) {
    p.roll += 0.07 * _s(t, 3);
    final c = 0.05 * _s(t, 3, 0.25);
    p.front += c;
    p.rear -= c;
    p.z += 0.14 * _s(t, 1);
    p.yaw = 0.25 * _s(t, 1, 0.2);
    p.steer = 0.3 * _s(t, 2);
    _eyes(p, 0.5 + 0.4 * _s(t, 3), r: 0.5 - 0.4 * _s(t, 3));
  }, fx: [_stay(vfx.confuseSwirl, y: 0.15, scale: 1.3)]),
  _act('disgust', 3, (p, t, r) {
    _idle(p, t);
    final g = _on(t, 0.4, 3.6, 0.35);
    _along(p, r, -0.25 * g);
    p.yaw += 0.4 * g;
    p.front += 0.05 * g;
    _shiver(p, t, _on(t, 1.4, 2.2, 0.15));
    _eyes(p, 1 - 0.8 * g, r: 1 - 0.5 * g);
    p.tint = 0xFF80C040;
    p.tintK = 0.2 * g;
  }),
  _act('stunned', 8, (p, t, r) {
    // (Rung like a bell: slower and slower, and nobody home.)
    p.roll += spring(t, 0.1, 0.12, 2.5, 1.2) + 0.02 * _s(t, 1);
    p.front += spring(t, 0.1, 0.05, 2, 1.5);
    p.steer = 0.25;
    _low(p, 0.35);
    _eyes(p, 0.6, r: 0.35, lit: false);
  }, fx: [_stay(vfx.stunStars, y: 0.1, scale: 1.5)]),
  _act('blankStare', 1, (p, t, r) {
    _idle(p, t);
    _eyes(p, _blink(t, [2.0]));
    _bubbleUp(p, 'dots', _on(t, 0.6, 3.4, 0.15));
  }, yaw: 1.35),

  // ------------------------------------------------------- cross and rude
  _act('contempt', 4, (p, t, r) {
    _idle(p, t);
    final g = _on(t, 0.2, 3.8, 0.6);
    _nose(p, 0.7 * g);
    p.yaw = 0.45 * g;
    p.steer = 0.4 * g;
    _eyes(p, 0.25, r: 0.4);
  }, fx: [_puff(1.8, 'exhaust', scale: 1, behind: true)]),
  _act('annoyance', 7, (p, t, r) {
    _idle(p, t);
    // (A twitch, and another.)
    for (final a in [0.6, 1.5, 1.75, 2.8]) {
      p.roll += spring(t, a, 0.05, 6, 9);
    }
    final w =
        _on(t, 0.6, 0.85, 0.08) +
        _on(t, 1.5, 2.0, 0.08) +
        _on(t, 2.8, 3.05, 0.08);
    _eyes(p, 0.45, r: 0.45 - 0.35 * w);
    _bubbleUp(p, 'anger', _on(t, 1.5, 3.6, 0.1));
  }),
  _act(
    'frustration',
    0,
    (p, t, r) {
      _idle(p, t);
      // (Bangs its nose on the ground, three times.)
      for (final a in [0.5, 1.1, 1.7]) {
        p.front += hop(t, a, 0.36, 0.2) + spring(t, a + 0.36, -0.07, 4, 10);
      }
      p.yaw = 0.09 * _on(t, 2.3, 3.6, 0.2) * _wave(t, 0.33);
      _eyes(p, 0.15 + 0.5 * _on(t, 2.2, 3.9, 0.3));
      _bubbleUp(p, 'anger', _on(t, 0.5, 3.7, 0.1));
    },
    fx: [
      for (final a in [0.86, 1.46, 2.06])
        Fx(
          vfx.landingDust,
          a,
          on: 'ground',
          off: Vector3(1.5, 0.05, 0),
          scale: 0.8,
        ),
      ..._steam([2.4], scale: 0.7),
    ],
  ),
  _act('anger', 3, (p, t, r) {
    _idle(p, t);
    _nose(p, -0.7);
    p.roll += 0.02 * _wave(t, 0.1) * (0.4 + 0.6 * _s(t, 2).abs());
    for (final a in [0.8, 1.9, 3.0]) {
      p.heave = hop(t, a, 0.22, 0.07);
    }
    _eyes(p, 0.45, high: true);
    p.tint = 0xFFFF2010;
    p.tintK = 0.12 + 0.08 * _s(t, 2);
    _bubbleUp(p, 'anger', 1);
  }, fx: _steam([0.8, 1.9, 3.0])),
  _act(
    'rage',
    5,
    (p, t, r) {
      // (Everything it has.)
      p.front += 0.1 * _s(t, 8).abs();
      p.rear += 0.1 * _s(t, 8, 0.25).abs();
      p.roll += 0.07 * _wave(t, 0.2);
      p.yaw = 0.09 * _s(t, 5);
      p.steer = 0.4 * _s(t, 10);
      _mouth(p, 0.35 + 0.3 * _s(t, 8).abs());
      _eyes(p, 0.6, high: true, fogs: true, brake: true);
      p.tint = 0xFFFF1808;
      p.tintK = 0.34;
      _bubbleUp(p, 'anger', 1);
    },
    fx: [
      ..._steam([0.2, 0.7, 1.2, 1.7, 2.2, 2.7, 3.2, 3.7], scale: 1.1),
    ],
  ),
  _act('sharkRage', 6, (p, t, r) {
    // (Low, circling with its eyes, then a snap.)
    final g = _on(t, 0, 2.2, 0.3);
    p.heave = -0.075 * g;
    p.steer = 0.5 * g * _s(t, 2);
    p.yaw = 0.16 * g * _s(t, 2);
    for (final a in [2.4, 2.8, 3.2]) {
      p.x += hop(t, a, 0.3, 0.3);
      p.front += hop(t, a, 0.3, 0.1);
    }
    _mouth(
      p,
      t < 2.3
          ? 0.08
          : _on(t, 2.3, 2.6, 0.12) * 0.8 +
                _on(t, 2.7, 3.0, 0.12) * 0.8 +
                _on(t, 3.1, 3.4, 0.12) * 0.8,
    );
    _eyes(p, 0.3, high: true, fogs: t > 2.3 && t < 3.5);
  }),
  _act(
    'glower',
    1,
    (p, t, r) {
      p.heave = -0.06;
      p.front += -0.012 + 0.006 * _s(t, 2);
      p.roll += 0.004 * _wave(t, 0.1);
      _eyes(p, 0.28, high: true);
      p.grey = 0.3;
      p.tint = 0xFF201830;
      p.tintK = 0.3;
    },
    yaw: 1.25,
    fx: [
      _puff(1, 'exhaust', tint: _dark, behind: true),
      _puff(3, 'exhaust', tint: _dark, behind: true),
    ],
  ),
  _act('menace', 4, (p, t, r) {
    _idle(p, t);
    // (Creeps closer, lamps the last thing to come on.)
    final g = key(t, [
      (0.4, 0, E.lin),
      (3.0, 1, E.io),
      (3.3, 1, E.lin),
      (4, 0, E.io),
    ]);
    _along(p, r, 0.6 * g);
    p.heave = -0.055;
    p.roll += 0.02 * g * _s(t, 4);
    _eyes(
      p,
      key(t, [
        (1.0, 0, E.lin),
        (1.6, 0.4, E.io),
        (3.3, 0.4, E.lin),
        (3.7, 0, E.io),
      ]),
      high: true,
    );
    p.tint = 0xFF100818;
    p.tintK = 0.4;
  }, yaw: 1.25),
  _act('pout', 2, (p, t, r) {
    _idle(p, t);
    final g = _on(t, 0.2, 3.8, 0.3);
    p.yaw = 0.55 * g;
    p.front += 0.05 * g + hop(t, 1.4, 0.2, 0.05);
    p.steer = -0.3 * g;
    _eyes(p, 0.2);
    p.blush = 0.8;
  }, fx: [_puff(1.4, 'nose', scale: 0.7)]),
  _act(
    'sulk',
    8,
    (p, t, r) {
      _idle(p, t);
      // (Back turned, kicking at the dirt.)
      p.yaw = 2.2;
      _low(p, 0.6);
      p.roll += 0.05;
      for (final a in [0.8, 1.9, 3.0]) {
        p.rear += hop(t, a, 0.22, 0.06);
      }
      _eyes(p, 0.3);
      _bubbleUp(p, 'gloom', _on(t, 0.4, 3.6, 0.2));
    },
    fx: [
      for (final a in [0.8, 1.9, 3.0])
        _puff(
          a,
          'rearWheel',
          tint: _dust,
          scale: 0.7,
          off: Vector3(-0.2, 0.05, 0.6),
        ),
    ],
  ),
  _act('deadpan', 7, (p, t, r) {
    _idle(p, t);
    p.steer = 0.35 * _on(t, 1.6, 2.6, 0.12);
    _eyes(p, 0.45 * _blink(t, [1.2]) + 0.02);
  }, yaw: 1.35),
  _act('flatDeadpan', 5, (p, t, r) {
    p.heave = -0.035;
    _eyes(p, 0.25);
    _bubbleUp(p, 'dots', _on(t, 1.0, 3.2, 0.15));
  }, yaw: 1.45),
  _act('unimpressed', 6, (p, t, r) {
    _idle(p, t);
    // (Looks you up and down, and lets its breath go.)
    _nose(
      p,
      key(t, [
        (0.2, 0, E.io),
        (0.8, 0.5, E.io),
        (1.7, -0.6, E.io),
        (2.4, 0, E.io),
      ]),
    );
    p.heave = -0.05 * _on(t, 2.5, 3.9, 0.4);
    p.steer = 0.4 * _on(t, 2.5, 3.8, 0.3);
    _eyes(p, 0.35);
  }, fx: [_puff(2.6, 'nose', scale: 0.8)]),
  _act('suspicious', 3, (p, t, r) {
    _idle(p, t);
    final g = _on(t, 0.3, 3.7, 0.4);
    p.front += -0.05 * g;
    p.yaw = -0.18 * g;
    p.steer = 0.4 * _s(t, 1);
    p.roll += 0.03 * g;
    _eyes(p, 0.2, r: 0.55);
    _bubbleUp(p, 'question', _on(t, 1.4, 3.4, 0.12));
  }),

  // ------------------------------------------------------ sly and playful
  _act('smug', 0, (p, t, r) {
    _idle(p, t);
    final g = _on(t, 0.2, 3.8, 0.5);
    _nose(p, 0.7 * g);
    p.roll += 0.05 * g;
    p.front += 0.02 * g * _on(t, 1.4, 2.6, 0.2) * _wave(t, 0.25);
    _eyes(p, 1 - 0.65 * g, r: 1 - 0.45 * g);
  }),
  _act('mischief', 8, (p, t, r) {
    _idle(p, t);
    _low(p, 0.6);
    final g = _on(t, 0.4, 2.0, 0.2);
    p.roll += 0.03 * g * _wave(t, 0.2);
    p.steer = 0.45 * _on(t, 2.0, 2.6, 0.12) - 0.45 * _on(t, 2.7, 3.3, 0.12);
    _tail(p, 0.15 * g * _wave(t, 0.4).abs());
    _eyes(p, 0.35, r: 0.6);
  }),
  _act('sly', 2, (p, t, r) {
    _idle(p, t);
    _low(p, 0.5);
    p.yaw = 0.3;
    p.steer = 0.5;
    p.roll += 0.03 * _s(t, 1);
    _eyes(
      p,
      0.22 + 0.15 * _on(t, 1.5, 2.5, 0.3),
      ind: _s(t, 4) > 0 ? Indicate.right : Indicate.off,
    );
  }),
  _act('flirtyWink', 6, (p, t, r) {
    _idle(p, t);
    p.roll += 0.06 * _on(t, 0.7, 2.6, 0.3);
    p.yaw = -0.14 * _on(t, 0.7, 2.6, 0.3);
    p.front += hop(t, 1.3, 0.3, 0.09);
    final w = _on(t, 1.2, 2.0, 0.1);
    _eyes(p, 1, r: 1 - w, ind: w > 0.5 ? Indicate.right : Indicate.off);
    p.blush = 0.7;
    _bubbleUp(p, 'heart', _on(t, 1.6, 3.4, 0.12));
  }),
  _act('tease', 1, (p, t, r) {
    _idle(p, t);
    // (Turns round and waggles its tail at you.)
    final g = _on(t, 0.1, 3.9, 0.6);
    p.yaw = 2.3 * g + 0.12 * _on(t, 1, 3, 0.2) * _s(t, 8);
    p.roll += 0.07 * _on(t, 1, 3, 0.2) * _s(t, 8);
    p.rear += 0.06 * g;
    _tail(p, 0.3 * _on(t, 1, 3, 0.2) * _s(t, 4).abs());
    _eyes(p, 1, brake: _s(t, 8) > 0 && g > 0.9);
  }),
  _act('manicGrin', 4, (p, t, r) {
    p.yaw = 0.05 * _wave(t, 0.4);
    p.roll += 0.05 + 0.02 * _wave(t, 0.2);
    p.front += 0.02 * _wave(t, 0.1);
    _mouth(p, 0.4 + 0.05 * _wave(t, 0.2));
    _eyes(p, 1, r: 0.55 + 0.25 * _s(t, 5), high: true, fogs: true);
  }, yaw: 1.25),

  // ------------------------------------------------------- status effects
  _act(
    'status_burning',
    0,
    (p, t, r) {
      // (Hot feet: hopping from one end to the other.)
      for (var i = 0; i < 10; i++) {
        final k = hop(t, i * 0.4, 0.34, 0.12);
        i.isEven ? p.front += k : p.rear += k;
      }
      p.roll += 0.03 * _wave(t, 0.2);
      _eyes(p, 1, high: _s(t, 5) > 0);
      p.tint = 0xFFFF6010;
      p.tintK = 0.25 + 0.1 * _s(t, 6);
    },
    fx: [
      // (Alight inside, front and back, and a thread of smoke out of it.)
      for (final (x, y, scale) in const [
        (-1.15, -0.2, 0.52),
        (-0.45, -0.2, 0.52),
        (0.35, -0.16, 0.56),
      ])
        Fx(
          vfx.fireWoodMedium,
          0,
          on: 'mid',
          off: Vector3(x, y, 0),
          scale: scale,
          stay: true,
          inside: true,
        ),
      for (final a in [0.3, 1.6, 2.9])
        _puff(
          a,
          'roof',
          tint: 0xB0605A5C,
          scale: 0.75,
          off: Vector3(-0.5, 0, 0.5),
          drift: Vector3(-0.15, 0.45, 0),
          rate: 0.8,
        ),
      _stay(vfx.burnEmbers, on: 'nose', y: 0.15, x: -0.2, scale: 1.2),
      _stay(vfx.burnEmbers, on: 'rearWheel', y: 0.45, z: 0.7, scale: 1.2),
    ],
  ),
  _act('status_frozen', 1, (p, t, r) {
    // (Shivers, then solid, then a shake that cannot break it.)
    _shiver(p, t, 1.3 * _on(t, 0, 0.9, 0.1) + 1.0 * _on(t, 2.6, 3.4, 0.1));
    _eyes(p, 0.7, lit: false);
    p.grey = 0.5;
    p.tint = 0xFF80D8FF;
    p.tintK = 0.58;
  }, fx: [_stay(vfx.freezeFrost, on: 'mid', y: 0, scale: 2.3)]),
  _act(
    'status_shocked',
    2,
    (p, t, r) {
      // (Seized by it, again and again.)
      final g =
          _on(t, 0.2, 1.0, 0.06) +
          _on(t, 1.6, 2.2, 0.06) +
          _on(t, 2.9, 3.5, 0.06);
      _shiver(p, t, 2.6 * g);
      p.heave = 0.04 * g - 0.03;
      p.steer = 0.2;
      _arms(p, 0.12 * g);
      _eyes(p, 0.35 + 0.65 * g, high: g > 0.5 && (t * 20).round().isEven);
      p.tint = 0xFFFFF060;
      p.tintK = 0.35 * g * ((t * 20).round().isEven ? 1 : 0.3);
    },
    fx: [
      for (final a in [0.2, 1.6, 2.9])
        Fx(vfx.stunHit, a, on: 'mid', off: Vector3(0, 0.3, 0.3), scale: 1.5),
      for (final a in [0.2, 1.6, 2.9])
        Fx(
          vfx.machineSparks,
          a,
          on: 'nose',
          off: Vector3(-0.3, 0.3, 0.3),
          scale: 0.6,
          until: a + 0.9,
        ),
    ],
  ),
  _act('status_stunned', 3, (p, t, r) {
    _low(p, 0.6);
    p.roll += 0.05 * _s(t, 1);
    _nose(p, 0.25 * _s(t, 1, 0.25));
    p.toe = -0.35;
    _eyes(p, 0.3, r: 0.6, lit: false);
  }, fx: [_stay(vfx.stunStars, y: 0.1, scale: 1.7)]),
  _act('status_confused', 4, (p, t, r) {
    _idle(p, t);
    // (Drives round nothing in particular.)
    p.yaw = 2 * math.pi * t / _t4 + 0.2 * _s(t, 2);
    p.steer = 0.5;
    p.spinF = p.spinR = -2 * math.pi * 2 * t / _t4;
    p.roll += -0.05 + 0.03 * _s(t, 3);
    _eyes(p, 0.5 + 0.45 * _s(t, 4), r: 0.5 - 0.45 * _s(t, 4));
  }, fx: [_stay(vfx.confuseSwirl, y: 0.15, scale: 1.4)]),
  _act(
    'status_petrified',
    5,
    (p, t, r) {
      // (Mid-start, for ever.)
      p.front += 0.12;
      p.rear += -0.04;
      p.roll += 0.04;
      p.steer = 0.4;
      _arms(p, 0.4, 0);
      _eyes(p, 1, lit: false);
      p.grey = 1;
      p.tint = 0xFF9A9488;
      p.tintK = 0.5;
    },
    fx: [
      for (final a in [0.8, 2.6])
        Fx(
          vfx.footstepDust,
          a,
          on: 'ground',
          off: Vector3(0.9, 0.05, 0.9),
          scale: 0.7,
        ),
    ],
  ),
  _act(
    'status_berserk',
    8,
    (p, t, r) {
      // (Stamping, head down, seeing red.)
      for (var i = 0; i < 6; i++) {
        p.front +=
            hop(t, 0.1 + i * 0.64, 0.4, 0.3) +
            spring(t, 0.5 + i * 0.64, -0.04, 5, 14);
      }
      p.roll += 0.06 * _s(t, 6);
      p.spinR = -2 * math.pi * 12 * t / _t4;
      _mouth(p, 0.25 + 0.2 * _s(t, 6).abs());
      _eyes(p, 0.5, high: true, fogs: true, brake: true);
      p.tint = 0xFFFF1010;
      p.tintK = 0.38 + 0.1 * _s(t, 6);
    },
    fx: [
      for (var i = 0; i < 10; i++)
        _puff(
          0.1 + i * 0.38,
          'rearWheel',
          tint: _dust,
          off: Vector3(-0.3, 0.1, i.isEven ? 0.6 : -0.6),
          drift: Vector3(-1, 0.2, 0),
          behind: i.isOdd,
        ),
      ..._steam([0.5, 1.8, 3.1]),
    ],
  ),
  _act('status_blinded', 7, (p, t, r) {
    _idle(p, t);
    // (Feels its way, and bumps into something that is not there.)
    _along(
      p,
      r,
      key(t, [
        (0.2, 0, E.io),
        (1.4, 0.45, E.io),
        (1.6, 0.3, E.out),
        (3.7, 0, E.io),
      ]),
    );
    p.front += spring(t, 1.4, -0.06, 3.6, 7);
    p.yaw += 0.12 * _s(t, 2);
    p.steer = 0.4 * _s(t, 2);
    _eyes(p, 1, lit: false);
  }, fx: [_stay(vfx.statusBlind, on: 'screen', y: -0.08, z: 0.12, scale: 1.7)]),
  _act('status_silenced', 8, (p, t, r) {
    _idle(p, t);
    // (Tries to say something. Nothing.)
    for (final a in [0.5, 1.5, 2.5]) {
      p.front += hop(t, a, 0.5, 0.12);
      p.rear += -hop(t, a, 0.5, 0.03);
      _mouth(p, math.max(p.open['bonnet'] ?? 0, hop(t, a + 0.08, 0.36, 0.1)));
    }
    _eyes(p, 0.8 * _blink(t, [1.2, 2.2, 3.3]) + 0.02);
  }, fx: [_stay(vfx.statusSilence, y: 0.35, scale: 1.4)]),
  _act('status_slowed', 0, (p, t, r) {
    // (Everything through treacle.)
    p.front += 0.06 * _s(t, 1);
    p.rear += -0.06 * _s(t, 1, 0.06);
    p.roll += 0.04 * _s(t, 1, 0.3);
    p.steer = 0.4 * _s(t, 1, 0.1);
    _eyes(p, 0.5 + 0.4 * _s(t, 1, 0.2));
    p.tint = 0xFF6070C0;
    p.tintK = 0.25;
  }, fx: [_stay(vfx.statusSlow, y: 0.12, scale: 0.8)]),
  _act(
    'status_hastened',
    1,
    (p, t, r) {
      // (It cannot stay still: a burnout on the spot, two little donuts
      // round its own nose, another burnout, all of it bouncing.)
      const from = 0.95, to = 2.95;
      final going = _on(t, from, to, 0.35);
      final spot = 1 - going;
      p.yaw = key(t, [
        (from, 0, E.io),
        (from + 0.4, 0.09 * 4 * math.pi, E.inn),
        (to - 0.35, 0.93 * 4 * math.pi, E.lin),
        (to, 4 * math.pi, E.out),
      ]);
      // (Its tail wagging while it stands.)
      p.yaw += 0.11 * spot * _s(t, 6) * _on(t, 0, 4, 0.2);
      final round = r.xF * 0.75;
      p.x = round - round * math.cos(p.yaw);
      p.z = round * math.sin(p.yaw);
      p.heave = 0.035 * _wave(t, 0.2).abs();
      p.front += 0.03 * _wave(t, 0.2) + 0.05 * going;
      p.rear -= 0.03 * going;
      p.roll += 0.02 * _wave(t, 0.25) + 0.07 * going;
      p.steer = 0.25 * spot * _s(t, 10) + 0.5 * going;
      p.spinF = -2 * math.pi * 3 * t / _t4;
      p.spinR = -2 * math.pi * 17 * t / _t4;
      _eyes(p, 1, high: true);
      p.marksFrom = 0.1;
      p.marks = _on(t, 0.05, 3.95, 0.6);
    },
    fx: [
      for (var i = 0; i < 26; i++)
        for (final z in const [-0.55, 0.55])
          _puff(
            i * 0.15 + (z > 0 ? 0.07 : 0),
            'rearWheel',
            tint: 0xE0F0F0F4,
            scale: 0.85 + 0.25 * (i % 3),
            off: Vector3(-0.15, 0.1, z),
            drift: Vector3(0, 0.45, 0),
            behind: true,
            rate: 0.85,
          ),
      // (Thickest where it stands and spins them.)
      for (final a in [0.05, 0.25, 0.45, 0.65, 3.05, 3.25, 3.45, 3.65, 3.85])
        _puff(
          a,
          'rearWheel',
          tint: 0xE8F4F4F8,
          scale: 1.25,
          off: Vector3(-0.3, 0.12, 0.75),
          drift: Vector3(-0.7, 0.3, 0.1),
          rate: 0.8,
        ),
    ],
    span: 5.0,
  ),
  _act(
    'status_stronger',
    2,
    (p, t, r) {
      _idle(p, t);
      // (Blipped three times, each harder, then held flat out: the turbo
      // full, the whole car shaking to be let go.)
      final blips = [
        for (final (a, k) in const [(0.2, 0.45), (0.65, 0.65), (1.1, 0.85)])
          key(t, [(a, 0, E.lin), (a + 0.1, k, E.out), (a + 0.42, 0, E.io)]),
      ].reduce(math.max);
      final held = key(t, [
        (1.5, 0, E.lin),
        (1.7, 1, E.out),
        (3.35, 1, E.lin),
        (3.85, 0, E.io),
      ]);
      final g = math.max(blips, held);
      // (The engine's twist throws it onto one side; it squats on its
      // driven wheels with its nose up.)
      p.yaw = 0.52;
      p.roll += 0.075 * g + (0.012 + 0.022 * held) * g * _wave(t, 0.1);
      p.front += 0.085 * g + 0.02 * held * _wave(t, 0.1, 0.25);
      p.rear += -0.04 * g + 0.014 * held * _wave(t, 0.1, 0.6);
      p.x = 0.012 * held * _wave(t, 0.1, 0.4);
      p.yaw += 0.012 * held * _wave(t, 0.1, 0.15);
      p.spinR = -2 * math.pi * 14 * held * (t - 1.5) / 2;
      _eyes(p, 1, high: g > 0.4, fogs: held > 0.5);
      p.tint = 0xFFFFC020;
      p.tintK = 0.12 * g + 0.14 * held * (0.5 + 0.5 * _wave(t, 0.2));
    },
    fx: [
      // (Little arrows of fire off the flame, one after another.)
      for (final (i, back) in const [0.8, 1.15, 0.95].indexed)
        Fx(
          vfx.boostArrow,
          1.9 + i * 0.28,
          on: 'exhaust',
          off: Vector3(-back, 0.08, 0),
          stay: true,
        ),
      for (final (a, i) in const [(0.24, 0), (0.69, 1), (1.14, 1)])
        Fx(
          vfx.boostFlames[i],
          a,
          on: 'exhaust',
          aim: Vector3(-1, 0, 0),
          scale: 1.35,
          until: a + 0.3,
          stay: true,
          behind: true,
        ),
      Fx(
        vfx.nitroFlames[2],
        1.6,
        on: 'exhaust',
        scale: 1.1,
        aim: Vector3(-1, 0, 0),
        until: 3.4,
        stay: true,
        behind: true,
      ),
      for (var i = 0; i < 9; i++)
        for (final z in const [-0.6, 0.6])
          _puff(
            1.65 + i * 0.2,
            'rearWheel',
            scale: 0.95,
            tint: 0xE0F0F0F4,
            off: Vector3(-0.2, 0.08, z),
            drift: Vector3(-0.5, 0.35, 0),
            behind: true,
          ),
      for (var i = 0; i < 7; i++)
        _puff(
          1.7 + i * 0.25,
          'rearWheel',
          scale: 1.15,
          tint: 0xE8F4F4F8,
          off: Vector3(-0.3, 0.1, 0.72),
          drift: Vector3(-0.8, 0.3, 0.1),
        ),
    ],
    span: 4.3,
  ),
  _act(
    'status_weakened',
    3,
    (p, t, r) {
      final g = key(t, [
        (0.3, 0, E.io),
        (1.0, 1, E.io),
        (3.3, 1, E.lin),
        (3.9, 0, E.io),
      ]);
      _low(p, 1.05 * g);
      p.toe = -0.35 * g;
      p.roll += 0.02 * g * _s(t, 2);
      _eyes(p, 1 - 0.75 * g);
      p.grey = 0.4 * g;
    },
    fx: [
      Fx(
        vfx.debuffDown,
        0.3,
        on: 'roof',
        off: Vector3(0.2, 0.1, 0),
        scale: 1.5,
        until: 3.6,
      ),
    ],
  ),
  _act(
    'status_guarding',
    4,
    (p, t, r) {
      _idle(p, t);
      // (Tucked in, side on; a knock lands and rocks it.)
      final g = _on(t, 0.1, 3.8, 0.3);
      _low(p, 0.7 * g);
      p.yaw = 0.35 * g;
      p.roll += spring(t, 2.0, -0.07, 3, 6);
      p.x += -0.1 * _on(t, 2.0, 3.6, 0.15);
      _eyes(p, 1 - 0.7 * g);
    },
    fx: [
      Fx(vfx.guardUp, 0.2, on: 'nose', off: Vector3(0, 0.1, 0.2), scale: 0.9),
      Fx(
        vfx.shieldBlock,
        2.0,
        on: 'nose',
        off: Vector3(0.2, 0.1, 0.2),
        scale: 1.1,
      ),
    ],
  ),
  _act(
    'status_low_health',
    5,
    (p, t, r) {
      // (Running on three cylinders.)
      _low(p, 0.75);
      p.roll += -0.05;
      p.heave = 0.03 * _s(t, 3);
      for (final a in [0.7, 1.0, 2.4, 3.3]) {
        p.roll += spring(t, a, 0.04, 6, 9);
      }
      p.steer = -0.25;
      _eyes(p, 0.3, r: 0.1, lit: (t * 20).round() % 17 > 4);
    },
    fx: [
      for (var i = 0; i < 8; i++)
        _puff(
          i * 0.5,
          'nose',
          tint: _dark,
          scale: 0.9,
          off: Vector3(-0.4, 0.45, 0),
          drift: Vector3(-0.15, 0.7, 0),
          rate: 0.7,
        ),
      Fx(
        vfx.machineSparks,
        0.7,
        on: 'nose',
        off: Vector3(0, 0, 0.4),
        scale: 0.5,
        until: 1.5,
      ),
    ],
  ),
  _act(
    'status_healing',
    6,
    (p, t, r) {
      _idle(p, t);
      final g = _on(t, 0.3, 3.8, 0.8);
      p.heave = 0.05 * g + 0.02 * g * _s(t, 3);
      p.roll += 0.02 * g * _s(t, 2);
      // (A wash of its own face: eyes shut as the water comes up, a shake
      // with the wipers, and wide open after.)
      const wash = 0.75;
      p.wash = t - wash;
      final wet = _on(t, wash - 0.1, wash + 2.35, 0.2);
      p.roll += 0.03 * wet * _sweep(t - wash - 0.7, 0.9, 2);
      p.front += 0.03 * _on(t, wash, wash + 0.75, 0.15);
      _eyes(
        p,
        (0.3 + 0.7 * g) * (1 - 0.92 * _on(t, wash - 0.05, wash + 1, 0.15)),
      );
      p.blush = 0.6 * g;
      p.tint = 0xFF60F0A0;
      p.tintK = 0.2 * g;
    },
    fx: [_stay(vfx.healSparkles, on: 'mid', y: 0, scale: 2)],
    span: 3.3,
  ),
  _act(
    'status_corroded',
    8,
    (p, t, r) {
      // (Squirming: it is eating the paint.)
      p.roll += 0.05 * _s(t, 5);
      p.yaw = 0.05 * _s(t, 4);
      p.front += 0.03 * _s(t, 6);
      p.rear += 0.03 * _s(t, 5, 0.3);
      _shiver(p, t, 0.6);
      _eyes(p, 0.25, r: 0.4);
      p.tint = 0xFFA8D020;
      p.tintK = 0.32;
    },
    fx: [
      _stay(vfx.acidCorrode, on: 'nose', x: -0.5, y: 0.45, z: 0.1, scale: 1.7),
      for (final a in [0.4, 1.4, 2.4, 3.4])
        _puff(a, 'roof', tint: _green, scale: 0.8, drift: Vector3(0, 0.5, 0)),
    ],
  ),
  _act('status_snared', 7, (p, t, r) {
    // (Pulls to go, and is pulled back.)
    for (final a in [0.3, 1.5, 2.7]) {
      p.x += hop(t, a, 0.5, 0.2);
      p.rear += -hop(t, a, 0.5, 0.06);
      p.front += spring(t, a + 0.5, 0.05, 3.4, 6);
    }
    p.spinR = -2 * math.pi * 9 * t / _t4;
    p.steer = 0.35 * _s(t, 3);
    _eyes(p, 0.6);
    p.web = 1;
    _bubbleUp(p, 'sweat', 1);
  }),
];
