part of 'street_objects.dart';

// The garage set's floor equipment (master list 10j3; see garage_tools.dart
// for the photos they come from): a floor jack, a jack stand, a creeper, a
// wheel chock, a two-post car lift, an air compressor, an oil drain, an
// engine hoist and a tyre changer. Then the set's catalogue entries, colour
// slots and colourways.

const _gtJackRed = 0xFFD0302C;
const _gtYellow = 0xFFF0C030;
const _gtPad = 0xFFB0303A;
const _gtTank = 0xFF2F6AC8;
const _gtDrainYellow = 0xFFF2C21E;
const _gtLiftPost = 0xFFC8303A;
const _gtPlate = 0xFF8A8E94;

// ---------------------------------------------------------- floor jack

/// The floor jack (the charts' red trolley jack): two side plates on
/// steel front wheels and rear casters, a lift arm from a pivot at the
/// back to the round saddle at the front, the pump's cylinder between
/// the plates, and the long handle up and back from its socket.
void _gtFloorJack(ShapeKit k) {
  const oz = 0.21;
  for (final s in [-1.0, 1.0]) {
    _box(
      k,
      0.012,
      0.11,
      0.62,
      _gtJackRed,
      s * 0.13,
      0.07,
      0.01 + oz,
      tile: 'enamel',
    );
  }
  _box(k, 0.272, 0.012, 0.16, _gtJackRed, 0, 0.125, -0.22 + oz, tile: 'enamel');
  _box(k, 0.26, 0.03, 0.03, _gtJackRed, 0, 0.05, 0.30 + oz, tile: 'enamel');
  // Steel front wheels inside the plates; casters under the back.
  for (final s in [-1.0, 1.0]) {
    _gtWheel(
      k,
      0.04,
      0.03,
      s * 0.10,
      0.04,
      0.24 + oz,
      c: _gtSteel,
      tile: 'gunmetal',
    );
    _gtCaster(k, s * 0.08, -0.25 + oz, 0.119, r: 0.035);
  }
  // The pump's cylinder.
  _lathe(
    k,
    [(0, 0), (0, 0.035), (0.12, 0.035), (0.12, 0)],
    _gtJackRed,
    'enamel',
    at:
        Matrix4.translation(Vector3(0, 0.07, -0.25 + oz)) *
        Matrix4.rotationX(math.pi / 2),
  );
  // The lift arm: two plates from the pivot at the back to the
  // saddle's seat at the front (lowered: level).
  for (final s in [-1.0, 1.0]) {
    _box(
      k,
      0.01,
      0.05,
      0.43,
      _gtJackRed,
      s * 0.08,
      0.13,
      0.085 + oz,
      tile: 'enamel',
    );
  }
  _box(k, 0.19, 0.03, 0.07, _gtJackRed, 0, 0.16, 0.30 + oz, tile: 'enamel');
  _lathe(
    k,
    [(0, 0), (0, 0.035), (0.018, 0.042), (0.026, 0.042), (0.026, 0)],
    _gtChrome,
    'silver_chrome',
    at: Matrix4.translation(Vector3(0, 0.175, 0.30 + oz)),
  );
  // The handle's socket and the handle, its grip at the top.
  final h0 = Vector3(0, 0.10, -0.33 + oz), h1 = Vector3(0, 0.15, -0.38 + oz);
  _tube(k, [h0, h1], 0.024, _gtJackRed, 'enamel', sides: 8);
  final h2 = Vector3(0, 0.62, -0.68 + oz), h3 = Vector3(0, 0.78, -0.79 + oz);
  _tube(k, [h1, h2], 0.014, _gtChrome, 'silver_chrome', sides: 6);
  _tube(k, [h2, h3], 0.019, _gtBlack, 'rubber', sides: 6, capStart: true);
}

// ---------------------------------------------------------- jack stand

/// A jack stand (the charts' red stands): a square stamped base tapering
/// up from a lip, a top block, the toothed column, a saddle with two
/// horns, the ratchet lever out one side.
void _gtJackStand(ShapeKit k) {
  _lathe(
    k,
    [(0, 0), (0, 0.17), (0.012, 0.17), (0.012, 0.155), (0.30, 0.05), (0.30, 0)],
    _gtJackRed,
    'enamel',
    seg: 4,
    a0: math.pi / 4,
  );
  _box(k, 0.09, 0.04, 0.09, _gtJackRed, 0, 0.32, 0, tile: 'enamel');
  _box(k, 0.045, 0.21, 0.045, _gtPlate, 0, 0.405, 0, tile: 'gunmetal');
  // The column's teeth, down its front.
  for (var i = 0; i < 5; i++) {
    _box(k, 0.03, 0.008, 0.006, _gtSteel, 0, 0.36 + i * 0.03, 0.0245);
  }
  _box(k, 0.08, 0.015, 0.05, _gtJackRed, 0, 0.5175, 0, tile: 'enamel');
  for (final s in [-1.0, 1.0]) {
    _box(k, 0.018, 0.05, 0.05, _gtJackRed, s * 0.031, 0.55, 0, tile: 'enamel');
  }
  _box(k, 0.13, 0.014, 0.02, _gtJackRed, 0.105, 0.32, 0, tile: 'enamel');
  _box(k, 0.045, 0.022, 0.028, _gtBlack, 0.165, 0.32, 0, tile: 'rubber');
}

// -------------------------------------------------------------- creeper

/// A creeper (the charts' low black board): a rounded plastic body on
/// six casters, a padded deck and a raised head rest.
void _gtCreeper(ShapeKit k) {
  final up = Matrix4.rotationX(-math.pi / 2);
  Matrix4 at(double y) => Matrix4.translation(Vector3(0, y, 0)) * up;
  _geo(
    k,
    agPrism(agRR(0, 0, 0.44, 0.96, 0.07), 0, 0.025, back: true, rep: 0.4),
    at(0.07),
    _gtBlack,
    'plastic',
  );
  _geo(
    k,
    agPrism(agRR(0, -0.06, 0.38, 0.70, 0.05), 0, 0.03, bevel: 0.01, rep: 0.3),
    at(0.095),
    _gtPad,
    'leather',
  );
  _geo(
    k,
    agPrism(agRR(0, 0.36, 0.30, 0.14, 0.05), 0, 0.055, bevel: 0.015, rep: 0.3),
    at(0.095),
    _gtPad,
    'leather',
  );
  for (final x in [-0.17, 0.17]) {
    for (final z in [-0.38, 0.0, 0.38]) {
      _gtCaster(k, x, z, 0.07, r: 0.025, metal: _gtSteel);
    }
  }
}

// ---------------------------------------------------------------- chock

/// A wheel chock: a rubber wedge, its tall back square and its slope
/// toward the tyre (+z), three ridges across the slope.
void _gtChock(ShapeKit k) {
  const o = <AgP>[
    (-0.12, 0),
    (0.13, 0),
    (0.13, 0.015),
    (-0.08, 0.15),
    (-0.12, 0.15),
  ];
  _geo(
    k,
    agPrism(o, -0.10, 0.10, back: true, rep: 0.3),
    Matrix4.rotationY(-math.pi / 2),
    _gtYellow,
    'rubber',
  );
  // (Along the slope, 2 mm off it.)
  const ax = -0.08, ay = 0.15, bx = 0.13, by = 0.015;
  final len = math.sqrt(math.pow(bx - ax, 2) + math.pow(by - ay, 2));
  final tz = (bx - ax) / len, ty = (by - ay) / len;
  final nz = -ty, ny = tz;
  final turn = math.asin(-ty);
  for (final f in const [0.25, 0.5, 0.75]) {
    const h = 0.012;
    _box(
      k,
      0.18,
      h,
      0.022,
      _gtBlack,
      0,
      ay + (by - ay) * f + ny * (0.002 + h / 2),
      ax + (bx - ax) * f + nz * (0.002 + h / 2),
      tile: 'rubber',
      turnX: turn,
    );
  }
}

// ---------------------------------------------------------- two-post lift

/// A two-post car lift (the owner's red and blue lift photos): two tall
/// posts on base plates with caps and a dark slot down their inner
/// faces, a low floor plate between them (a car drives over it), the
/// carriages with four swing arms reaching in under the car to round
/// pads, the power unit (tank and motor) on the right post. The
/// carriages, arms and pads are one moving part (`arms`), raised by its
/// slide (a game raises it; down as built, the pads 15 cm up).
/// The lift's pads: across (x) and along (z) from its middle, and their
/// tops lowered.
const _gtPadX = 0.60, _gtPadZ = 0.55, _gtPadTop = 0.075;

void _gtLift(ShapeKit k) {
  const px = 1.70, pw = 0.30, ph = 3.55;
  for (final s in [-1.0, 1.0]) {
    _box(k, 0.50, 0.02, 0.50, _gtPlate, s * px, 0.01, 0, tile: 'gunmetal');
    _box(
      k,
      pw,
      ph - 0.015,
      pw,
      _gtLiftPost,
      s * px,
      (ph + 0.015) / 2,
      0,
      tile: 'enamel',
    );
    _box(
      k,
      pw + 0.02,
      0.03,
      pw + 0.02,
      _gtBlack,
      s * px,
      ph,
      0,
      tile: 'plastic',
    );
    // The slot the carriage runs in.
    _box(
      k,
      0.015,
      ph - 0.4,
      0.14,
      _gtBlack,
      s * (px - pw / 2 + 0.0025),
      ph / 2 + 0.1,
      0,
      tile: 'plastic',
    );
  }
  _box(
    k,
    2 * (px - pw / 2 - 0.10),
    0.02,
    0.36,
    _gtPlate,
    0,
    0.01,
    0,
    tile: 'gunmetal',
  );
  // The carriages, arms and pads (moving up together). Lowered, the
  // arms lie under every car's sills (the lowest: a slammed roadster's,
  // 8 cm up), the pads at the lift points between each car's wheels.
  const ci = px - pw / 2 - 0.10; // carriage inner face (1.45)
  for (final s in [-1.0, 1.0]) {
    _box(
      k,
      0.10,
      0.60,
      0.24,
      _gtLiftPost,
      s * (ci + 0.05),
      0.34,
      0,
      tile: 'enamel',
      group: 'arms',
    );
    for (final f in [-1.0, 1.0]) {
      final pxx = s * (ci - 0.05), pz = f * 0.10;
      _box(
        k,
        0.10,
        0.025,
        0.06,
        _gtBlack,
        pxx,
        0.0325,
        pz,
        tile: 'plastic',
        group: 'arms',
      );
      // The arm from its pin in under the car (to a pad).
      final dx = -s * (ci - 0.05 - _gtPadX), dz = f * (_gtPadZ - 0.10);
      final len = math.sqrt(dx * dx + dz * dz);
      final yaw = math.atan2(dx, dz);
      final ux = dx / len, uz = dz / len;
      final armLen = len + 0.06;
      _box(
        k,
        0.09,
        0.025,
        armLen,
        _gtYellow,
        pxx + ux * armLen / 2,
        0.0375,
        pz + uz * armLen / 2,
        turnY: yaw,
        tile: 'enamel',
        group: 'arms',
      );
      _lathe(
        k,
        [
          (0, 0),
          (0, 0.025),
          (0.015, 0.025),
          (0.015, 0.02),
          (0.025, 0.02),
          (0.025, 0),
        ],
        _gtBlack,
        'rubber',
        seg: 8,
        at: Matrix4.translation(Vector3(pxx + ux * len, 0.05, pz + uz * len)),
        group: 'arms',
      );
    }
  }
  k.movable(
    'arms',
    Movable(
      Vector3.zero(),
      slide: Vector3(0, 1.8, 0),
      info: const {
        'raises': 'a car on its four pads',
        // (The pads' tops, lowered, and where they are: a car goes in
        // between the posts along z, the middle of its wheelbase over the
        // lift's middle; raised by up to the slide, its sills sit on the
        // pads.)
        'padHeight': _gtPadTop,
        'pads': [
          [-_gtPadX, _gtPadTop, -_gtPadZ],
          [_gtPadX, _gtPadTop, -_gtPadZ],
          [-_gtPadX, _gtPadTop, _gtPadZ],
          [_gtPadX, _gtPadTop, _gtPadZ],
        ],
      },
    ),
  );
  // The power unit on the right post's outside.
  _box(
    k,
    0.12,
    0.30,
    0.16,
    _gtBlack,
    px + pw / 2 + 0.055,
    1.15,
    0,
    tile: 'plastic',
  );
  _lathe(
    k,
    [(0, 0), (0, 0.055), (0.20, 0.055), (0.22, 0.04), (0.22, 0)],
    _gtLiftPost,
    'enamel',
    at: Matrix4.translation(Vector3(px + pw / 2 + 0.055, 1.30, 0)),
  );
}

// -------------------------------------------------------- air compressor

/// An air compressor (the charts' horizontal tank): the tank along x on
/// two wheels and a rubber foot, a platform on top with the motor and
/// the finned pump, a manifold with two gauges at the front, a handle
/// over the wheel end.
void _gtCompressor(ShapeKit k) {
  const ty = 0.26, tr = 0.17;
  _lathe(
    k,
    [
      (-0.33, 0),
      (-0.33, 0.10),
      (-0.31, 0.15),
      (-0.28, tr),
      (0.28, tr),
      (0.31, 0.15),
      (0.33, 0.10),
      (0.33, 0),
    ],
    _gtTank,
    'enamel',
    seg: 10,
    a0: math.pi / 2,
    at:
        Matrix4.translation(Vector3(0, ty, 0)) *
        Matrix4.rotationZ(-math.pi / 2),
  );
  final low = ty - tr * math.cos(math.pi / 10);
  // Wheels on an axle under the left end; a foot under the right.
  _box(k, 0.04, 0.02, 0.37, _gtSteel, -0.24, 0.07, 0, tile: 'gunmetal');
  for (final s in [-1.0, 1.0]) {
    _gtWheel(
      k,
      0.07,
      0.05,
      -0.24,
      0.07,
      s * 0.21,
      alongZ: true,
      hub: _gtChrome,
    );
  }
  _box(k, 0.05, low, 0.24, _gtRubber, 0.26, low / 2, 0, tile: 'rubber');
  // The platform, motor and pump.
  final top = ty + tr * math.cos(math.pi / 10);
  _box(k, 0.52, 0.012, 0.22, _gtBlack, -0.06, top + 0.006, 0, tile: 'plastic');
  final py = top + 0.012;
  _lathe(
    k,
    [(0, 0), (0, 0.07), (0.20, 0.07), (0.22, 0.05), (0.22, 0)],
    _gtBlack,
    'plastic',
    seg: 10,
    at:
        Matrix4.translation(Vector3(-0.20, py + 0.072, 0)) *
        Matrix4.rotationZ(-math.pi / 2),
  );
  _box(k, 0.12, 0.10, 0.12, _gtTank, 0.12, py + 0.05, 0, tile: 'enamel');
  _box(k, 0.08, 0.06, 0.08, _gtSteel, 0.12, py + 0.13, 0, tile: 'gunmetal');
  for (var i = 0; i < 3; i++) {
    _box(
      k,
      0.14,
      0.008,
      0.14,
      _gtSteel,
      0.12,
      py + 0.112 + i * 0.016,
      0,
      tile: 'gunmetal',
    );
  }
  // The manifold and its two gauges (white faces 2 mm off the rims).
  _box(
    k,
    0.12,
    0.06,
    0.04,
    _gtChrome,
    0.0,
    py + 0.03,
    0.09,
    tile: 'silver_chrome',
  );
  for (final x in [-0.03, 0.03]) {
    final at =
        Matrix4.translation(Vector3(x, py + 0.04, 0.11)) *
        Matrix4.rotationX(math.pi / 2);
    _lathe(
      k,
      [(0, 0), (0, 0.025), (0.014, 0.025), (0.014, 0)],
      _gtChrome,
      'silver_chrome',
      at: at,
    );
    _lathe(
      k,
      [(0.016, 0), (0.016, 0.02), (0.018, 0.02), (0.018, 0)],
      0xFFF4F2EC,
      'plastic',
      at: at,
    );
  }
  // The handle.
  final hy = top + 0.012;
  _tube(
    k,
    [
      Vector3(-0.28, hy, -0.10),
      Vector3(-0.38, hy + 0.22, -0.10),
      Vector3(-0.38, hy + 0.22, 0.10),
      Vector3(-0.28, hy, 0.10),
    ],
    0.013,
    _gtChrome,
    'silver_chrome',
  );
}

// ------------------------------------------------------------ oil drain

/// A rolling oil drain (the shop photo's, under a car on a lift): a
/// round tank on a frame with four casters, a telescoping column up from
/// its top to a wide funnel bowl, a drain hose off its side.
void _gtOilDrain(ShapeKit k) {
  _lathe(
    k,
    [
      (0.10, 0),
      (0.10, 0.19),
      (0.14, 0.22),
      (0.50, 0.22),
      (0.56, 0.17),
      (0.60, 0.08),
      (0.60, 0),
    ],
    _gtDrainYellow,
    'enamel',
    seg: 10,
  );
  _box(k, 0.44, 0.03, 0.44, _gtBlack, 0, 0.085, 0, tile: 'plastic');
  for (final x in [-0.18, 0.18]) {
    for (final z in [-0.18, 0.18]) {
      _gtCaster(k, x, z, 0.07, r: 0.025);
    }
  }
  _box(k, 0.06, 0.35, 0.06, _gtChrome, 0, 0.775, 0, tile: 'silver_chrome');
  _box(k, 0.045, 0.36, 0.045, _gtChrome, 0, 1.10, 0, tile: 'silver_chrome');
  _lathe(
    k,
    [
      (0, 0),
      (0, 0.035),
      (0.12, 0.26),
      (0.125, 0.26),
      (0.125, 0.245),
      (0.045, 0),
    ],
    _gtBlack,
    'plastic',
    seg: 12,
    at: Matrix4.translation(Vector3(0, 1.28, 0)),
  );
  _tube(
    k,
    [
      Vector3(0.22, 0.20, 0),
      Vector3(0.31, 0.20, 0),
      Vector3(0.36, 0.14, 0.04),
      Vector3(0.37, 0.05, 0.12),
    ],
    0.015,
    _gtBlack,
    'rubber',
  );
}

// ----------------------------------------------------------- engine hoist

/// An engine hoist (the charts' red folding crane): two legs out front
/// on casters, a cross member at the back on two more, the upright post,
/// the boom on its pivot between two plates, the hydraulic ram under it,
/// and a chain and hook hanging from the boom's end.
void _gtHoist(ShapeKit k) {
  for (final s in [-1.0, 1.0]) {
    _box(k, 0.08, 0.07, 1.40, _gtJackRed, s * 0.30, 0.10, 0.05, tile: 'enamel');
    _gtCaster(k, s * 0.30, 0.68, 0.065, r: 0.025);
    _gtCaster(k, s * 0.36, -0.62, 0.08, r: 0.03);
  }
  _box(k, 0.76, 0.08, 0.10, _gtJackRed, 0, 0.12, -0.62, tile: 'enamel');
  _box(k, 0.10, 1.32, 0.10, _gtJackRed, 0, 0.80, -0.62, tile: 'enamel');
  for (final s in [-1.0, 1.0]) {
    _box(
      k,
      0.012,
      0.16,
      0.14,
      _gtJackRed,
      s * 0.046,
      1.52,
      -0.62,
      tile: 'enamel',
    );
  }
  // The boom, 20° up, its pivot 1.54 m up over the post.
  const a = 0.35, blen = 1.5, back = 0.10;
  final pivot = Vector3(0, 1.54, -0.62);
  final dir = Vector3(0, math.sin(a), math.cos(a));
  final norm = Vector3(0, math.cos(a), -math.sin(a));
  final mid = pivot + dir * (blen / 2 - back);
  k.box(
    0.07,
    0.08,
    blen,
    _gtJackRed,
    mid.x,
    mid.y,
    mid.z,
    turnX: -a,
    tex: _tex('enamel'),
    map: const TexMap(0.4, 0.4),
  );
  // The ram: a cylinder from the post's front, its rod up to the boom.
  final r0 = Vector3(0, 0.55, -0.57);
  final r2 = pivot + dir * 0.55 - norm * 0.04;
  final r1 = r0 + (r2 - r0) * 0.6;
  _tube(k, [r0, r1], 0.032, _gtBlack, 'plastic', sides: 8);
  _tube(
    k,
    [r1, r2],
    0.016,
    _gtChrome,
    'silver_chrome',
    sides: 6,
    capStart: false,
  );
  // The chain from a block under the boom's end, and the hook.
  final tip = pivot + dir * (blen - back - 0.06) - norm * 0.04;
  _box(k, 0.05, 0.04, 0.05, _gtSteel, 0, tip.y - 0.02, tip.z, tile: 'gunmetal');
  var y = tip.y - 0.04;
  for (var i = 0; i < 7; i++) {
    final wide = i.isEven;
    _box(
      k,
      wide ? 0.03 : 0.01,
      0.045,
      wide ? 0.01 : 0.03,
      _gtSteel,
      0,
      y - 0.0225,
      tip.z,
      tile: 'gunmetal',
    );
    y -= 0.045;
  }
  _tube(
    k,
    [
      Vector3(0, y, tip.z),
      Vector3(0, y - 0.06, tip.z),
      Vector3(0, y - 0.10, tip.z + 0.03),
      Vector3(0, y - 0.09, tip.z + 0.07),
      Vector3(0, y - 0.05, tip.z + 0.08),
    ],
    0.011,
    _gtSteel,
    'gunmetal',
    capStart: false,
  );
}

// ---------------------------------------------------------- tyre changer

/// A tyre changer (the charts' red machine): a cabinet on a plinth with
/// a black top, the turntable with four clamp jaws, the column at the
/// back with its arm out over the turntable and the mount head on its
/// bar, the bead breaker's rubber pad on the right side and its arm and
/// blade beside it, three foot pedals and a gauge at the front.
void _gtTyreChanger(ShapeKit k) {
  _box(k, 0.68, 0.04, 0.90, _gtBlack, 0, 0.02, 0, tile: 'plastic');
  _box(k, 0.62, 0.76, 0.84, _gtRed, 0, 0.415, 0, tile: 'enamel');
  _box(k, 0.66, 0.03, 0.88, _gtBlack, 0, 0.80, 0, tile: 'plastic');
  // The turntable and its jaws.
  const tz = 0.08, ty = 0.815;
  _lathe(
    k,
    [(0, 0), (0, 0.29), (0.05, 0.29), (0.05, 0)],
    _gtChrome,
    'silver_chrome',
    seg: 12,
    at: Matrix4.translation(Vector3(0, ty, tz)),
  );
  _lathe(
    k,
    [(0, 0), (0, 0.04), (0.04, 0.0)],
    _gtSteel,
    'gunmetal',
    seg: 8,
    at: Matrix4.translation(Vector3(0, ty + 0.05, tz)),
  );
  for (var i = 0; i < 4; i++) {
    final t = math.pi / 4 + i * math.pi / 2;
    _box(
      k,
      0.06,
      0.04,
      0.10,
      _gtSteel,
      math.sin(t) * 0.21,
      ty + 0.07,
      tz + math.cos(t) * 0.21,
      turnY: t,
      tile: 'gunmetal',
    );
  }
  // The column, its arm and the mount head.
  _box(k, 0.14, 1.15, 0.14, _gtRed, 0, 1.375, -0.34, tile: 'enamel');
  _box(k, 0.10, 0.10, 0.45, _gtRed, 0, 1.86, -0.095, tile: 'enamel');
  _box(k, 0.05, 0.76, 0.05, _gtChrome, 0, 1.44, 0.07, tile: 'silver_chrome');
  _box(k, 0.07, 0.06, 0.09, _gtBlack, 0, 1.04, 0.075, tile: 'plastic');
  _box(k, 0.04, 0.03, 0.06, _gtBlack, 0, 1.005, 0.13, tile: 'plastic');
  // The bead breaker: its rubber pad on the side, its arm and blade.
  _box(k, 0.03, 0.22, 0.30, _gtRubber, 0.32, 0.45, -0.05, tile: 'rubber');
  _box(k, 0.11, 0.06, 0.06, _gtSteel, 0.355, 0.55, -0.35, tile: 'gunmetal');
  _box(k, 0.05, 0.05, 0.72, _gtRed, 0.43, 0.55, -0.02, tile: 'enamel');
  _box(k, 0.06, 0.16, 0.02, _gtSteel, 0.40, 0.48, 0.14, tile: 'gunmetal');
  _box(k, 0.06, 0.06, 0.12, _gtBlack, 0.43, 0.55, 0.36, tile: 'rubber');
  // Pedals and the gauge.
  for (final x in [-0.15, 0.0, 0.15]) {
    _box(k, 0.08, 0.025, 0.14, _gtBlack, x, 0.05, 0.47, tile: 'rubber');
  }
  final g =
      Matrix4.translation(Vector3(0.20, 0.70, 0.42)) *
      Matrix4.rotationX(math.pi / 2);
  _lathe(
    k,
    [(0, 0), (0, 0.04), (0.015, 0.04), (0.015, 0)],
    _gtChrome,
    'silver_chrome',
    at: g,
  );
  _lathe(
    k,
    [(0.017, 0), (0.017, 0.032), (0.019, 0.032), (0.019, 0)],
    0xFFF4F2EC,
    'plastic',
    at: g,
  );
}

// ------------------------------------------------------------ catalogue

/// Each garage model: (label, footprint across, deep, shape, small,
/// mount, tags).
final _gtDefs =
    <
      String,
      (String, int, int, void Function(ShapeKit), bool, RoomMount, RoomTags)
    >{
      'gtChest': (
        'Rolling tool chest',
        3,
        2,
        _gtChest,
        false,
        RoomMount.floor,
        const RoomTags(container: 'drawer', surfaceTop: 1.02),
      ),
      'gtTopBox': (
        'Top chest',
        3,
        1,
        _gtTopBox,
        true,
        RoomMount.floor,
        const RoomTags(container: 'lid'),
      ),
      'gtToolBox': (
        'Hand tool box',
        2,
        1,
        _gtToolBox,
        true,
        RoomMount.floor,
        const RoomTags(container: 'lid'),
      ),
      'gtPegboard': (
        'Pegboard with tools',
        4,
        1,
        _gtPegboard,
        false,
        RoomMount.wall,
        const RoomTags(),
      ),
      'gtBench': (
        'Workbench with vise',
        4,
        2,
        _gtBench,
        false,
        RoomMount.floor,
        const RoomTags(surfaceTop: 0.90),
      ),
      'gtSocketCase': (
        'Socket set case',
        1,
        1,
        _gtSocketCase,
        true,
        RoomMount.floor,
        const RoomTags(container: 'lid'),
      ),
      'gtWrench': (
        'Combination wrench',
        1,
        1,
        _gtWrenchObj,
        true,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtRatchet': (
        'Ratchet',
        1,
        1,
        _gtRatchetObj,
        true,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtScrewdriver': (
        'Screwdriver',
        1,
        1,
        _gtDriverObj,
        true,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtHammer': (
        'Claw hammer',
        1,
        1,
        _gtHammerObj,
        true,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtPliers': (
        'Pliers',
        1,
        1,
        _gtPliersObj,
        true,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtFloorJack': (
        'Floor jack',
        1,
        3,
        _gtFloorJack,
        false,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtJackStand': (
        'Jack stand',
        1,
        1,
        _gtJackStand,
        false,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtCreeper': (
        'Creeper',
        1,
        2,
        _gtCreeper,
        false,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtChock': (
        'Wheel chock',
        1,
        1,
        _gtChock,
        false,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtLift': (
        'Two-post lift',
        8,
        5,
        _gtLift,
        false,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtCompressor': (
        'Air compressor',
        2,
        1,
        _gtCompressor,
        false,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtOilDrain': (
        'Oil drain',
        2,
        2,
        _gtOilDrain,
        false,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtHoist': (
        'Engine hoist',
        3,
        4,
        _gtHoist,
        false,
        RoomMount.floor,
        const RoomTags(),
      ),
      'gtTyreChanger': (
        'Tyre changer',
        3,
        3,
        _gtTyreChanger,
        false,
        RoomMount.floor,
        const RoomTags(),
      ),
    };

/// The garage set (master list 10j3), group `Garage tools`.
final garageToolObjects = <RoomObjectType>[
  for (final MapEntry(key: id, value: (label, w, d, shape, small, mount, tags))
      in _gtDefs.entries)
    RoomObjectType(
      id,
      label,
      'Garage tools',
      w,
      d,
      agTop(shape),
      shape,
      small: small,
      mount: mount,
      tags: tags,
    ),
];

/// Each garage model's own colour in each slot it has.
const _gtSlotCols = <String, Map<String, int>>{
  'gtChest': {'body': _gtRed, 'trim': _gtBlack, 'metal': _gtChrome},
  'gtTopBox': {'body': _gtRed, 'trim': _gtBlack, 'metal': _gtChrome},
  'gtToolBox': {'body': _gtRed, 'trim': _gtBlack, 'metal': _gtChrome},
  'gtPegboard': {
    'body': _gtNavy,
    'trim': _gtFrame,
    'accent': _gtGrip,
    'metal': _gtTool,
  },
  'gtBench': {
    'body': _gtFrameBlue,
    'trim': _gtShelf,
    'accent': _gtVise,
    'metal': _gtChrome,
  },
  'gtSocketCase': {'body': _gtBlack, 'metal': _gtTool},
  'gtWrench': {'metal': _gtTool},
  'gtRatchet': {'trim': _gtBlack, 'metal': _gtTool},
  'gtScrewdriver': {'body': 0xFFE0402E, 'metal': _gtTool},
  'gtHammer': {'body': 0xFF2E2E34, 'metal': _gtSteel},
  'gtPliers': {'body': _gtGrip, 'metal': _gtTool},
  'gtFloorJack': {'body': _gtJackRed, 'trim': _gtBlack, 'metal': _gtChrome},
  'gtJackStand': {'body': _gtJackRed, 'trim': _gtBlack, 'metal': _gtPlate},
  'gtCreeper': {'body': _gtBlack, 'accent': _gtPad},
  'gtChock': {'body': _gtYellow, 'trim': _gtBlack},
  'gtLift': {
    'body': _gtLiftPost,
    'trim': _gtBlack,
    'accent': _gtYellow,
    'metal': _gtPlate,
  },
  'gtCompressor': {'body': _gtTank, 'trim': _gtBlack, 'metal': _gtChrome},
  'gtOilDrain': {'body': _gtDrainYellow, 'trim': _gtBlack, 'metal': _gtChrome},
  'gtHoist': {'body': _gtJackRed, 'trim': _gtBlack, 'metal': _gtChrome},
  'gtTyreChanger': {'body': _gtRed, 'trim': _gtBlack, 'metal': _gtChrome},
};

/// The garage set's colour slots (as [streetSlots]).
final _gtSlots = <String, List<ColourSlot>>{
  for (final e in _gtSlotCols.entries)
    e.key: [
      for (final s in colourSlots)
        if (e.value[s] case final c?) ColourSlot(s, [c]),
    ],
};

/// A colourway for the garage set.
RoomColourway _gw(
  String id,
  String label, {
  int? body,
  int? trim,
  int? accent,
  int? metal,
  bool muted = false,
}) => RoomColourway(
  id,
  label,
  colours: {'body': ?body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
  muted: muted,
);

final _gtChestWays = [
  _gw('pink', 'Hot pink, black face', body: 0xFFE8509A, trim: 0xFF2A2A30),
  _gw('teal', 'Teal, lemon face', body: 0xFF2EA8A8, trim: 0xFFF2D04A),
  _gw(
    'grape',
    'Grape, gold handles',
    body: 0xFF6A3EB0,
    trim: 0xFF2A2440,
    metal: 0xFFD8B04A,
  ),
  _gw('gunmetal', 'Gunmetal', body: 0xFF5A5E66, trim: 0xFF2A2A2E, muted: true),
];

final _gtToolWays = [
  _gw('gold', 'Gold plated', metal: 0xFFD8B44A, trim: 0xFF2A2A30),
  _gw('oxide', 'Black oxide', metal: 0xFF4A4C54, trim: 0xFFE0402E),
  _gw('anodised', 'Blue anodised', metal: 0xFF4A86E0, trim: 0xFFF2C230),
];

final _gtGripWays = [
  _gw('lime', 'Lime grip, gold', body: 0xFF8CD83A, metal: 0xFFD8B44A),
  _gw('pink', 'Pink grip', body: 0xFFE8509A),
  _gw('teal', 'Teal grip, black oxide', body: 0xFF2EA8A8, metal: 0xFF4A4C54),
];

/// The colourways after each garage model's own look: inventive ones in
/// the world's palette (one muted where it suits).
/// [_gtWaysOwn] with every slot each colourway leaves as it was given
/// its own colour (so each says all its colours).
final _gtWays = <String, List<RoomColourway>>{
  for (final e in _gtWaysOwn.entries)
    e.key: [
      for (final w in e.value)
        RoomColourway(
          w.id,
          w.label,
          colours: {..._gtSlotCols[e.key]!, ...w.colours},
          materials: w.materials,
          muted: w.muted,
          clear: w.clear,
        ),
    ],
};

final _gtWaysOwn = <String, List<RoomColourway>>{
  'gtChest': _gtChestWays,
  'gtTopBox': _gtChestWays,
  'gtToolBox': _gtChestWays,
  'gtPegboard': [
    _gw('lime', 'Lime, white trim', body: 0xFF8CC83A, trim: 0xFFF2F0EA),
    _gw(
      'coral',
      'Coral, teal trim',
      body: 0xFFF07A5A,
      trim: 0xFF2EA8A0,
      accent: 0xFF2E3A66,
    ),
    _gw('black', 'Black, red trim', body: 0xFF2A2A30, trim: 0xFFD8302E),
    _gw('hardboard', 'Bare hardboard', body: 0xFFB08A5A, muted: true),
  ],
  'gtBench': [
    _gw('red', 'Red frame, grey vise', body: 0xFFC0302E, accent: 0xFF6A6E74),
    _gw('mint', 'Mint, tangerine vise', body: 0xFF6AC8A8, accent: 0xFFF08A2A),
    _gw('black', 'Black, yellow vise', body: 0xFF2E2E34, accent: 0xFFF2C230),
  ],
  'gtSocketCase': [
    _gw('red', 'Red case', body: 0xFFC8302E),
    _gw('blue', 'Blue case, gold sockets', body: 0xFF2E5AB8, metal: 0xFFD8B44A),
    _gw('yellow', 'Yellow case', body: 0xFFF0C030),
  ],
  'gtWrench': [
    _gw('gold', 'Gold plated', metal: 0xFFD8B44A),
    _gw('oxide', 'Black oxide', metal: 0xFF4A4C54),
    _gw('anodised', 'Blue anodised', metal: 0xFF4A86E0),
  ],
  'gtRatchet': _gtToolWays,
  'gtScrewdriver': _gtGripWays,
  'gtHammer': [
    _gw('pink', 'Pink grip', body: 0xFFE8509A),
    _gw('lime', 'Lime grip, black head', body: 0xFF8CD83A, metal: 0xFF2A2A30),
    _gw('orange', 'Orange grip', body: 0xFFF08A2A),
  ],
  'gtPliers': _gtGripWays,
  'gtFloorJack': [
    _gw('blue', 'Blue', body: 0xFF2E6AD0),
    _gw('lime', 'Lime, black handle', body: 0xFF8CD83A, trim: 0xFF2A2A30),
    _gw('purple', 'Purple, pink grip', body: 0xFF7A48C8, trim: 0xFFE8509A),
    _gw('black', 'Black, chrome', body: 0xFF2E2E34, muted: true),
  ],
  'gtJackStand': [
    _gw('yellow', 'Yellow', body: 0xFFF0C030),
    _gw('teal', 'Teal', body: 0xFF2EA8A8, trim: 0xFFF2D04A),
    _gw('orange', 'Orange', body: 0xFFF08A2A),
  ],
  'gtCreeper': [
    _gw('red', 'Red, black pad', body: 0xFFC8302E, accent: 0xFF2A2A30),
    _gw('teal', 'Teal, pink pad', body: 0xFF2EA8A8, accent: 0xFFE8509A),
    _gw('lime', 'Black, lime pad', accent: 0xFF8CD83A),
  ],
  'gtChock': [
    _gw('orange', 'Orange', body: 0xFFF08A2A),
    _gw('black', 'Black rubber', body: 0xFF2E2E34, trim: 0xFFF0C030),
    _gw('pink', 'Pink', body: 0xFFE8509A),
  ],
  'gtLift': [
    _gw('blue', 'Blue, yellow arms', body: 0xFF2E5AC8),
    _gw('teal', 'Teal, pink arms', body: 0xFF2EA8A8, accent: 0xFFE8509A),
    _gw('black', 'Black, lime arms', body: 0xFF2E2E34, accent: 0xFF8CD83A),
    _gw('grey', 'Shop grey', body: 0xFF8A8E94, accent: 0xFFE8742A, muted: true),
  ],
  'gtCompressor': [
    _gw('red', 'Red', body: 0xFFC8302E),
    _gw('orange', 'Orange, black', body: 0xFFF08A2A),
    _gw('mint', 'Mint, gold', body: 0xFF6AC8A8, metal: 0xFFD8B44A),
  ],
  'gtOilDrain': [
    _gw('red', 'Red, black bowl', body: 0xFFC8302E),
    _gw('blue', 'Blue, red bowl', body: 0xFF2E5AB8, trim: 0xFFC8302E),
    _gw('lime', 'Lime, grape bowl', body: 0xFF8CD83A, trim: 0xFF6A3EB0),
  ],
  'gtHoist': [
    _gw('yellow', 'Yellow', body: 0xFFF0C030),
    _gw('blue', 'Blue', body: 0xFF2E5AC8),
    _gw('pink', 'Pink, gold', body: 0xFFE8509A, metal: 0xFFD8B44A),
    _gw('black', 'Black', body: 0xFF2E2E34, muted: true),
  ],
  'gtTyreChanger': [
    _gw('blue', 'Blue', body: 0xFF2E5AC8),
    _gw('teal', 'Teal, lemon top', body: 0xFF2EA8A8, trim: 0xFFF2D04A),
    _gw('grey', 'Grey, orange top', body: 0xFF8A8E94, trim: 0xFFF08A2A),
  ],
};
