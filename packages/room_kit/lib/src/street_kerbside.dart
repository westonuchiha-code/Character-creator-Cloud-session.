part of 'street_objects.dart';

// By the kerb:
//   sfHydrant      a fire hydrant (the owner's five photos): a bolted base
//                  flange, a ribbed lower barrel, the barrel, a flange ring,
//                  a domed bonnet with its top nut, a big pumper nozzle on
//                  the front and a hose nozzle each side, their caps on
//                  chains. Eight-sided, chunky, like our other pieces
//   sfBollard      a steel post with a dome cap and a band (the worn
//                  bollard photo, library131)
//   sfBollardStone a low stone block with a sloped top (110_old_street's
//                  stone blocks along the pavement)
//   sfCone         a traffic cone with two bands on a square foot
//                  (library131/145)
//   sfMeter        a parking meter: a post, the head with its window and
//                  coin slot, a dome on top (library131)
//   sfTrafficLight a traffic light: a pole, its arm reaching over the road
//                  to a hanging signal head, and a second head on the pole
//                  (101_crossing_after, docs/traffic.png). Its red, amber
//                  and green lenses are parts of their own (`red`, `amber`,
//                  `green`) for a game to light

// ------------------------------------------------------------- hydrant

const _hyBody = 0xFFD8342C, _hyBonnet = 0xFFC8CCD0, _hyMetal = 0xFF8A8E94;

/// The barrel's flat faces: eight-sided, a flat to the front and each
/// side ([_hyR] at the corners).
const _hyR = 0.11;
final double _hyFlat = _hyR * math.cos(math.pi / 8);

void _hydrant(ShapeKit k) {
  const a0 = math.pi / 8;
  _lathe(
    k,
    const [
      (0, 0),
      (0, 0.18),
      (0.035, 0.18),
      (0.05, 0.135),
      (0.07, 0.13),
      // (The ribbed lower barrel.)
      (0.09, 0.13),
      (0.09, 0.12),
      (0.11, 0.12),
      (0.11, 0.13),
      (0.13, 0.13),
      (0.13, 0.12),
      (0.15, 0.12),
      (0.15, 0.13),
      (0.17, 0.13),
      (0.19, _hyR),
      (0.5, _hyR),
      // (The flange ring under the bonnet.)
      (0.5, 0.15),
      (0.545, 0.15),
      (0.56, 0.125),
    ],
    _hyBody,
    'enamel',
    a0: a0,
  );
  _lathe(
    k,
    const [
      (0.56, 0.125),
      (0.6, 0.122),
      (0.66, 0.1),
      (0.71, 0.07),
      (0.745, 0.035),
      (0.75, 0),
    ],
    _hyBonnet,
    'enamel',
    a0: a0,
  );
  // The top nut, five-sided, standing on the dome.
  _lathe(
    k,
    const [(0.747, 0.03), (0.8, 0.03), (0.8, 0)],
    _hyMetal,
    'gunmetal',
    seg: 5,
  );
  // The pumper: a pad on the front flat, the nozzle out of it, its cap
  // and nut.
  const py = 0.36;
  final padZ = _hyFlat + 0.01;
  _box(k, 0.12, 0.14, 0.02, _hyBody, 0, py, padZ, tile: 'enamel');
  final front = padZ + 0.01;
  _geo(
    k,
    agLathe([
      (front, 0.055),
      (front + 0.035, 0.055),
      (front + 0.035, 0.072),
      (front + 0.08, 0.072),
      (front + 0.09, 0.058),
      (front + 0.09, 0),
    ], seg: 10),
    Matrix4.translation(Vector3(0, py, 0)),
    _hyBody,
    'enamel',
  );
  _geo(
    k,
    agLathe([
      (front + 0.09, 0.03),
      (front + 0.108, 0.03),
      (front + 0.108, 0),
    ], seg: 5),
    Matrix4.translation(Vector3(0, py, 0)),
    _hyMetal,
    'gunmetal',
  );
  // The hose nozzles, one on each side flat.
  const sy = 0.4;
  for (final s in [1.0, -1.0]) {
    final m =
        Matrix4.translation(Vector3(0, sy, 0)) *
        Matrix4.rotationY(s * math.pi / 2);
    _geo(
      k,
      agLathe([
        (_hyFlat, 0.036),
        (_hyFlat + 0.035, 0.036),
        (_hyFlat + 0.035, 0.048),
        (_hyFlat + 0.07, 0.048),
        (_hyFlat + 0.078, 0.038),
        (_hyFlat + 0.078, 0),
      ], seg: 8),
      m,
      _hyBody,
      'enamel',
    );
    _geo(
      k,
      agLathe([
        (_hyFlat + 0.078, 0.02),
        (_hyFlat + 0.096, 0.02),
        (_hyFlat + 0.096, 0),
      ], seg: 5),
      m,
      _hyMetal,
      'gunmetal',
    );
    // Its chain: from under the cap, sagging back to the barrel.
    _tube(
      k,
      [
        Vector3(s * (_hyFlat + 0.06), sy - 0.049, 0),
        Vector3(s * (_hyFlat + 0.05), sy - 0.1, 0.012),
        Vector3(s * (_hyFlat + 0.025), sy - 0.12, 0.02),
        Vector3(s * (_hyFlat + 0.004), sy - 0.105, 0.025),
      ],
      0.006,
      _hyMetal,
      'gunmetal',
      sides: 4,
    );
  }
  // The pumper cap's chain, from under the cap back to the barrel below
  // the pad.
  _tube(
    k,
    [
      Vector3(0.02, py - 0.076, front + 0.06),
      Vector3(0.032, py - 0.13, front + 0.045),
      Vector3(0.036, py - 0.15, front + 0.01),
      Vector3(0.036, py - 0.125, _hyFlat + 0.004),
    ],
    0.006,
    _hyMetal,
    'gunmetal',
    sides: 4,
  );
}

// ------------------------------------------------------------- bollards

const _boBody = 0xFFF0C02A, _boBand = 0xFF24222C, _bsStone = 0xFFC4BCAE;

void _bollard(ShapeKit k) {
  _lathe(
    k,
    const [
      (0, 0),
      (0, 0.11),
      (0.92, 0.11),
      (0.98, 0.09),
      (1.02, 0.05),
      (1.03, 0),
    ],
    _boBody,
    'enamel',
    seg: 10,
  );
  _lathe(
    k,
    const [(0.72, 0.11), (0.72, 0.117), (0.8, 0.117), (0.8, 0.11)],
    _boBand,
    'plastic',
    seg: 10,
  );
}

void _bollardStone(ShapeKit k) {
  _lathe(
    k,
    const [(0, 0), (0, 0.28), (0.36, 0.28), (0.44, 0.17), (0.46, 0)],
    _bsStone,
    'concrete',
    seg: 4,
    a0: math.pi / 4,
  );
}

// ------------------------------------------------------------- cone

const _cnBody = 0xFFF0642A, _cnBand = 0xFFF4F2EA, _cnFoot = 0xFF2A2A30;

void _cone(ShapeKit k) {
  const foot = 0.035;
  _box(k, 0.38, foot, 0.38, _cnFoot, 0, foot / 2, 0, tile: 'rubber');
  double r(double y) => 0.15 - 0.168 * (y - foot);
  // (Open underneath: the foot closes it.)
  for (final (y0, y1, c) in [
    (foot, 0.24, _cnBody),
    (0.24, 0.34, _cnBand),
    (0.34, 0.46, _cnBody),
    (0.46, 0.54, _cnBand),
    (0.54, 0.7, _cnBody),
  ]) {
    _lathe(
      k,
      [
        (y0, r(y0)),
        (y1, r(y1)),
        if (y1 == 0.7) (0.72, 0.03),
        if (y1 == 0.7) (0.72, 0),
      ],
      c,
      'plastic',
      seg: 12,
    );
  }
}

// ------------------------------------------------------------- meter

const _mtHead = 0xFF2E7A5E, _mtPost = 0xFF6A6E74, _mtGlass = 0xFF1E2428;

void _meter(ShapeKit k) {
  // (Open on top: the head closes it.)
  _lathe(
    k,
    const [(0, 0), (0, 0.07), (0.04, 0.07), (0.08, 0.035), (1.06, 0.035)],
    _mtPost,
    'gunmetal',
    a0: math.pi / 8,
  );
  _box(k, 0.2, 0.3, 0.15, _mtHead, 0, 1.21, 0, tile: 'enamel');
  _lathe(k, const [(1.36, 0.075), (1.41, 0.062), (1.44, 0)], _mtHead, 'enamel');
  _box(k, 0.14, 0.1, 0.004, _mtGlass, 0, 1.27, 0.077, tile: 'acrylic');
  _box(k, 0.045, 0.012, 0.004, _mtGlass, 0, 1.15, 0.077);
  _box(k, 0.07, 0.03, 0.02, _mtPost, 0, 1.1, 0.085, tile: 'gunmetal');
}

// ------------------------------------------------------------- traffic light

const _tlPole = 0xFF3A3E46, _tlHead = 0xFFE8B82A, _tlBack = 0xFF24262C;
const _tlRed = 0xFFE83A2A, _tlAmber = 0xFFF0A020, _tlGreen = 0xFF2AC86A;

/// A signal head facing +x: its housing's middle at ([x], [y], [z]), the
/// backplate behind it, three lenses under visors.
void _signalHead(ShapeKit k, double x, double y, double z) {
  const hw = 0.12, hh = 0.44, hd = 0.13;
  _box(k, hw * 2, hh * 2, hd * 2, _tlHead, x, y, z, tile: 'enamel');
  _box(k, 0.02, hh * 2 + 0.16, hd * 2 + 0.2, _tlBack, x - hw - 0.012, y, z);
  for (final (i, (c, g)) in [
    (_tlRed, 'red'),
    (_tlAmber, 'amber'),
    (_tlGreen, 'green'),
  ].indexed) {
    final ly = y + 0.28 - i * 0.28;
    if (!k.moving.containsKey(g)) {
      k.movable(g, Movable(Vector3(x + hw + 0.01, ly, z), info: {'signal': g}));
    }
    _geo(
      k,
      agLathe(const [(0, 0), (0, 0.095), (0.02, 0.095), (0.024, 0)], seg: 12),
      Matrix4.translation(Vector3(x + hw, ly, z)) *
          Matrix4.rotationY(math.pi / 2),
      c,
      'acrylic',
      group: g,
    );
    _box(
      k,
      0.08,
      0.02,
      0.22,
      _tlHead,
      x + hw + 0.04,
      ly + 0.115,
      z,
      tile: 'enamel',
    );
  }
}

void _trafficLight(ShapeKit k) {
  const top = 5.3, armY = 5.55, reach = 3.0;
  _lathe(
    k,
    const [
      (0, 0),
      (0, 0.2),
      (0.08, 0.2),
      (0.14, 0.13),
      (0.4, 0.105),
      (top, 0.085),
      (top, 0),
    ],
    _tlPole,
    'enamel',
    seg: 10,
    a0: math.pi / 10,
  );
  final arm = [
    ..._bend(
      Vector3(0, top, 0),
      Vector3(0, 0.2, 0),
      Vector3(0, armY, 0.6),
      Vector3(0, 0, 0.3),
      6,
    ),
    Vector3(0, armY, 1.8),
    Vector3(0, armY, reach),
  ];
  _tube(k, arm, 0.06, _tlPole, 'enamel', capStart: false, sides: 8);
  // The hanging head: a bracket down from the arm to its top.
  const hz = 2.6, hy = armY - 0.06 - 0.12 - 0.44;
  _box(k, 0.06, 0.12, 0.06, _tlPole, 0, armY - 0.06 - 0.06, hz, tile: 'enamel');
  _signalHead(k, 0, hy, hz);
  // The head on the pole, on a bracket out of its side.
  // (The pole's side flat is 9 cm out there; the bracket to the
  // backplate, the housing just in front of it.)
  const py = 2.9, rx = 0.09;
  _box(k, 0.04, 0.1, 0.06, _tlPole, rx + 0.02, py, 0, tile: 'enamel');
  _signalHead(k, rx + 0.04 + 0.022 + 0.12, py, 0);
}

RoomObjectType _hydrantType() =>
    RoomObjectType('sfHydrant', 'Fire hydrant', 'Street', 1, 1, 0.8, _hydrant);
RoomObjectType _bollardType() =>
    RoomObjectType('sfBollard', 'Bollard', 'Street', 1, 1, 1.03, _bollard);
RoomObjectType _bollardStoneType() => RoomObjectType(
  'sfBollardStone',
  'Stone bollard',
  'Street',
  1,
  1,
  0.46,
  _bollardStone,
);
RoomObjectType _coneType() => RoomObjectType(
  'sfCone',
  'Traffic cone',
  'Street',
  1,
  1,
  0.72,
  _cone,
  // (Knocked flying by a car: the Track kit's props carry it too.)
  tags: const RoomTags(breaks: BreakTag('knocks', speed: 1)),
);
RoomObjectType _meterType() =>
    RoomObjectType('sfMeter', 'Parking meter', 'Street', 1, 1, 1.44, _meter);
RoomObjectType _trafficLightType() => RoomObjectType(
  'sfTrafficLight',
  'Traffic light',
  'Street',
  2,
  2,
  5.61,
  _trafficLight,
  crown: const RoomCrown(-0.5, -0.5, 0.5, 3.1, 4.3),
);

const _kerbCols = <String, _Cols>{
  'sfHydrant': _Cols(body: _hyBody, trim: _hyBonnet, metal: _hyMetal),
  'sfBollard': _Cols(body: _boBody, accent: _boBand),
  'sfBollardStone': _Cols(body: _bsStone),
  'sfCone': _Cols(body: _cnBody, trim: _cnBand, accent: _cnFoot),
  'sfMeter': _Cols(body: _mtHead, metal: _mtPost),
  'sfTrafficLight': _Cols(body: _tlPole, trim: _tlHead, accent: _tlBack),
};

final _kerbWays = <String, List<RoomColourway>>{
  'sfHydrant': [
    _way(
      'yellow',
      'Yellow',
      body: 0xFFF0C42A,
      trim: 0xFFF0C42A,
      metal: 0xFF8A8E94,
    ),
    _way(
      'orange',
      'Orange',
      body: 0xFFEE7424,
      trim: 0xFFEE7424,
      metal: 0xFF6A6E74,
    ),
    _way(
      'lime',
      'Lime, white bonnet',
      body: 0xFF8ACC2E,
      trim: 0xFFF2F2EC,
      metal: 0xFF4A4E54,
    ),
    _way(
      'faded',
      'Faded red',
      body: 0xFFB0605A,
      trim: 0xFFB0605A,
      metal: 0xFF7A7672,
      muted: true,
    ),
  ],
  'sfBollard': [
    _way('teal', 'Teal, white band', body: 0xFF1E9A9A, accent: 0xFFF4F2EA),
    _way('red', 'Red, white band', body: 0xFFD8342C, accent: 0xFFF4F2EA),
    _way('purple', 'Purple, lime band', body: 0xFF6A3AB8, accent: 0xFF8ACC2E),
    _way(
      'steel',
      'Bare steel',
      body: 0xFF8A8E94,
      accent: 0xFF3A3C42,
      muted: true,
    ),
  ],
  'sfBollardStone': [
    _way('sand', 'Sandstone', body: 0xFFD8B888),
    _way('pink', 'Pink granite', body: 0xFFD49A90),
    _way('blue', 'Painted blue', body: 0xFF6A9AD0),
    _way('dark', 'Dark stone', body: 0xFF7A766E, muted: true),
  ],
  'sfCone': [
    _way(
      'lime',
      'Lime, white bands',
      body: 0xFF9AD82E,
      trim: 0xFFF4F2EA,
      accent: 0xFF2A2A30,
    ),
    _way(
      'pink',
      'Hot pink, black bands',
      body: 0xFFEE4A9A,
      trim: 0xFF24222C,
      accent: 0xFF24222C,
    ),
    _way(
      'blue',
      'Blue, yellow bands',
      body: 0xFF2E7AD8,
      trim: 0xFFF2CC2A,
      accent: 0xFF2A2A30,
    ),
    _way(
      'faded',
      'Faded orange',
      body: 0xFFD08A60,
      trim: 0xFFDCD8CE,
      accent: 0xFF4A4A4E,
      muted: true,
    ),
  ],
  'sfMeter': [
    _way('red', 'Red head', body: 0xFFC8342C, metal: 0xFF5A5E66),
    _way('blue', 'Blue head', body: 0xFF2E64C0, metal: 0xFF9AA2AA),
    _way('chrome', 'Chrome head', body: 0xFFD8DCE2, metal: 0xFF3A3C42),
    _way('grey', 'Grey', body: 0xFF7A7E84, metal: 0xFF5A5E66, muted: true),
  ],
  'sfTrafficLight': [
    _way(
      'black',
      'Black pole, black heads',
      body: 0xFF24262C,
      trim: 0xFF2E3036,
      accent: 0xFF1A1A1E,
    ),
    _way(
      'green',
      'Green pole, yellow heads',
      body: 0xFF2E6A4A,
      trim: 0xFFF0C42A,
      accent: 0xFF24262C,
    ),
    _way(
      'white',
      'White pole, teal heads',
      body: 0xFFE8E8E2,
      trim: 0xFF1E9A9A,
      accent: 0xFF24262C,
    ),
    _way(
      'grey',
      'Galvanised',
      body: 0xFF9AA0A6,
      trim: 0xFF5A5E66,
      accent: 0xFF3A3C42,
      muted: true,
    ),
  ],
};
