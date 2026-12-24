part of 'arcade_objects.dart';

// More of the arcade (master list 14a c, d, f and g, after the owner's
// arcade and racing cabinet pictures), so a room is not the same machine
// over and over. Blank art slots, colourways ([arcadeColourways]).
//   acGunTall<Set>       a tall two-player gun cabinet under a curved
//                        hood: two pump guns on their cables (`gun`,
//                        `pump`, `cable`; `gun2`, `pump2`, `cable2`)
//   acClawCandy<Set>     a slim candy crane (`claw`)
//   acClawSquat<Set>     a squat prize cabinet: boxed prizes (`claw`)
//   acClawTwin<Set>      a two-bay glass claw machine (`claw`, `claw2`)
//   acUprightSlim<Set>   a small one-player upright
//   acCandyCab<Set>      a low sit-down cabinet with its stool
//   acUprightDriver<Set> a stand-up driver: wheel, pedal box, tread plate
//   acBucketDriver<Set>  a sit-down driver with a bucket seat on a slide
//   acTwinRacer<Set>     two seats in lit pods before a twin-screen
//                        cabinet (`wheel`, `wheel2`)
//   acCockpitSim<Set>    an open-frame cockpit on a stepped stage before
//                        two wide screens (`wheel`)

// ================================================================ seats

/// A bucket seat facing +z, its floor at [y], its middle at ([x], [z]):
/// a moulded cushion and back with a headrest, between deep side wings.
void _bucket(ShapeKit k, double x, double z, double y, int c) {
  const map = TexMap(0.4, 0.4);
  final tex = photoTexId('leather');
  final lea = PaStyle(c, tex: tex, map: map);
  final dark = PaStyle(shade(c, 0.74), tex: tex, map: map);
  const w = 0.19;
  paPrism(
    k,
    [
      (z - 0.22, y),
      (z + 0.24, y),
      (z + 0.26, y + 0.08),
      (z + 0.20, y + 0.13),
      (z - 0.10, y + 0.10),
      (z - 0.20, y + 0.78),
      (z - 0.25, y + 0.86),
      (z - 0.31, y + 0.84),
      (z - 0.30, y + 0.40),
    ],
    x - w,
    x + w,
    edge: (_) => lea,
    cap0: lea,
    cap1: lea,
  );
  for (final sx in [-1.0, 1.0]) {
    paPrism(
      k,
      [
        (z - 0.22, y),
        (z + 0.22, y),
        (z + 0.24, y + 0.17),
        (z - 0.02, y + 0.20),
        (z - 0.10, y + 0.50),
        (z - 0.14, y + 0.52),
        (z - 0.22, y + 0.80),
        (z - 0.31, y + 0.84),
        (z - 0.30, y + 0.40),
      ],
      x + sx * w,
      x + sx * (w + 0.045),
      edge: (_) => dark,
      cap0: dark,
      cap1: dark,
    );
  }
}

// ============================================================ tall gun

const _gtBody = 0xFF3A2A6A, _gtTrim = 0xFFD8B04A;
const _gtGun = 0xFFE8483A, _gtGun2 = 0xFF2E7AE0;

/// The tall gun cabinet's side (z, y): the lower cabinet, the control
/// nose, the screen leaning back, the marquee leaning out under a hood
/// that curves back over the top.
const _gtSide = <Pt>[
  (-0.34, 0),
  (0.26, 0),
  (0.26, 0.84),
  (0.42, 0.90),
  (0.42, 1.00),
  (0.22, 1.08),
  (0.12, 1.70),
  (0.20, 1.74),
  (0.36, 1.98),
  (0.30, 2.08),
  (0.16, 2.15),
  (-0.02, 2.18),
  (-0.34, 2.18),
];
final _gtPanel = _grow(_gtSide, 0.012);

/// A pump gun (part `gun[n]`, its fore-end `pump[n]`) on two hooks on a
/// face at z [flat], its grip at [rest] (z: [flat] + 0.076), and its
/// cable (`cable[n]`) from a grommet at height [from] on the face to
/// under its stock. [flip]: its muzzle toward -x.
void _gunOn(
  ShapeKit k,
  String n,
  Vector3 rest,
  double flat,
  int colour, {
  bool flip = false,
  required double from,
}) {
  final dir = flip ? -1.0 : 1.0;
  for (final x in [rest.x - dir * 0.005, rest.x + dir * 0.105]) {
    k.box(0.024, 0.02, 0.105, _steel, x, rest.y - 0.042, flat + 0.0525);
    k.box(0.024, 0.03, 0.012, _steel, x, rest.y - 0.017, flat + 0.099);
  }
  k.movable(
    'gun$n',
    Movable(rest.clone(), info: {'part': 'gun$n', 'hold': 'twoHands'}),
  );
  k.movable(
    'pump$n',
    Movable(
      rest + Vector3(dir * 0.28, -0.014, 0),
      slide: Vector3(-dir * 0.06, 0, 0),
      parent: 'gun$n',
      // (A ride's part, so its slide goes with what a game is told.)
      info: {
        'part': 'pump$n',
        'slide': [-dir * 0.06, 0, 0],
      },
    ),
  );
  _pumpGun(
    k,
    Matrix4.translation(rest) * (flip ? paTurnY(math.pi) : Matrix4.identity()),
    colour,
    'gun$n',
    'pump$n',
  );
  final bx = rest.x - dir * 0.29, by = rest.y - 0.076;
  k.movable(
    'cable$n',
    Movable(
      Vector3(bx, from, flat),
      info: {
        'part': 'cable$n',
        'to': 'gun$n',
        'plug': [bx - rest.x, by - rest.y, 0.0],
        'length': 1.6,
      },
    ),
  );
  k.mesh(
    paTube(
      [
        for (final (z, y) in [
          (0.0, from),
          (0.045, from - 0.09),
          (0.07, from - 0.15),
          (0.085, from - 0.08),
          (0.076, by - 0.10),
          (0.076, by),
        ])
          Vector3(bx, y, flat + z),
      ],
      0.011,
      Vector3(1, 0, 0),
      sides: 6,
    ),
    _ink,
    group: 'cable$n',
  );
  paDrum(
    k,
    Matrix4.translation(Vector3(bx, from, flat)) * paTurnX(math.pi / 2),
    0.022,
    0,
    0.012,
    _steel,
  );
}

/// The tall gun cabinet (0.87 × 0.78 m, 2.18 m): a two-player cabinet
/// under a hood that curves back over its top: a coin door, two pump
/// guns one over the other on hooks across the front (the lower one
/// turned round), each on its cable; a control nose (`ac_gt_panel`, two
/// start buttons), the screen (`ac_gt_screen`, attract `ac_gt_attract`),
/// the lit marquee (`ac_gt_marquee`) between two lit lamps, side art
/// (`ac_gt_side`) edged in the trim colour.
void _gunTall(ShapeKit k, String s) {
  const lam = PaStyle(_gtBody, tex: 'worn', map: kgGrain);
  paPrism(k, _gtSide, -0.42, 0.42, edge: (_) => lam);
  for (final sx in [-1.0, 1.0]) {
    paPrism(
      k,
      _gtPanel,
      sx * 0.42,
      sx * 0.435,
      edge: (_) => const PaStyle(_gtTrim),
      cap0: const PaStyle(_black),
      cap1: PaStyle(_white, tex: 'ac_gt_side_$s'),
      uvBox: _box(_gtPanel),
    );
  }
  _coinDoor(k, _front(0, 0.16, 0.26), w: 0.22, h: 0.24);
  _gunOn(k, '', Vector3(-0.075, 0.66, 0.336), 0.26, _gtGun, from: 0.40);
  _gunOn(
    k,
    '2',
    Vector3(0.075, 0.46, 0.336),
    0.26,
    _gtGun2,
    flip: true,
    from: 0.24,
  );
  final p = paOnFace(_gtSide[4], _gtSide[5], hint: (0, 1));
  _plate(k, p, 'ac_gt_panel_$s', 0.78, 0.19);
  final top = p * Matrix4.translation(Vector3(0, 0, 0.008));
  _button(k, top, -0.22, 0, _gtGun, r: 0.03, h: 0.016);
  _button(k, top, 0.22, 0, _gtGun2, r: 0.03, h: 0.016);
  _screenA(
    k,
    paOnFace(_gtSide[5], _gtSide[6], hint: (1, 0)),
    'ac_gt',
    s,
    0.56,
    0.42,
    bx: 0.38,
    y0: -0.29,
    y1: 0.29,
    depth: 0.035,
  );
  final m = paOnFace(_gtSide[7], _gtSide[8], hint: (1, 0));
  _plate(k, m, 'ac_gt_marquee_$s', 0.56, 0.22, group: 'glow');
  for (final x in [-0.345, 0.345]) {
    paBox(k, m, 0.09, 0.22, 0.02, _gtTrim, x, 0, 0.011);
    paDrum(
      k,
      m * Matrix4.translation(Vector3(x, 0, 0.021)) * paTurnX(math.pi / 2),
      0.032,
      0,
      0.02,
      0xFFFFE08A,
      group: 'glow',
    );
  }
}

// =============================================================== cranes

/// A crane machine's make: its art slot, half its width and depth, the
/// heights of its cabinet's top, its glass's top and its own top, its
/// frame and trim, where its claws hang (x), what it holds (0 plush, 1
/// candy, 2 boxed prizes) and whether it stands on castors.
class _Crane {
  const _Crane(
    this.slot, {
    required this.hx,
    required this.hz,
    required this.y1,
    required this.y2,
    required this.y3,
    required this.frame,
    required this.trim,
    this.claws = const [0.0],
    this.prize = 0,
    this.castors = false,
  });
  final String slot;
  final double hx, hz, y1, y2, y3;
  final int frame, trim, prize;
  final List<double> claws;
  final bool castors;
}

const _cndFrame = 0xFFD8B04A, _cndTrim = 0xFF2A2436;
const _sqtFrame = 0xFF26222E, _sqtTrim = 0xFF8A3EC8;
const _twnFrame = 0xFFF6D43A, _twnTrim = 0xFF2E7AE0;

const _craneCandy = _Crane(
  'ac_cnd',
  hx: 0.27,
  hz: 0.25,
  y1: 0.88,
  y2: 1.42,
  y3: 1.64,
  frame: _cndFrame,
  trim: _cndTrim,
  prize: 1,
);
const _craneSquat = _Crane(
  'ac_sqt',
  hx: 0.40,
  hz: 0.30,
  y1: 0.92,
  y2: 1.36,
  y3: 1.58,
  frame: _sqtFrame,
  trim: _sqtTrim,
  prize: 2,
);
const _craneTwin = _Crane(
  'ac_twn',
  hx: 0.73,
  hz: 0.34,
  y1: 0.80,
  y2: 1.62,
  y3: 1.96,
  frame: _twnFrame,
  trim: _twnTrim,
  claws: [-0.365, 0.365],
  castors: true,
);

/// A claw on its cable (part [name]) hanging [drop] under ([x], [top],
/// [z]): a motor box, the cable, a hub and three two-jointed fingers.
void _clawHead(
  ShapeKit k,
  String name,
  double x,
  double top,
  double z,
  double drop,
) {
  k.box(0.07, 0.05, 0.07, _clFloor, x, top - 0.025, z, group: name);
  k.box(0.008, drop, 0.008, _ink, x, top - 0.05 - drop / 2, z, group: name);
  final hub = top - 0.05 - drop - 0.025;
  k.cyl(0.035, 0.05, _clSteel, x, hub, z, group: name, segments: 8);
  for (var i = 0; i < 3; i++) {
    final a = i * 2 * math.pi / 3;
    final c = math.cos(a), sn = math.sin(a);
    k.box(
      0.012,
      0.10,
      0.012,
      _clSteel,
      x + c * 0.052,
      hub - 0.033,
      z - sn * 0.052,
      group: name,
      turnY: a,
      turnZ: 0.6,
    );
    k.box(
      0.012,
      0.07,
      0.009,
      _clSteel,
      x + c * 0.077,
      hub - 0.103,
      z - sn * 0.077,
      group: name,
      turnY: a,
      turnZ: -0.35,
    );
  }
}

/// A crane machine of make [c]: a cabinet with its front art
/// (`<slot>_front`) and a prize door a bay, a control ledge (a stick, a
/// lit button and a coin plate a claw), a glass box between four posts
/// with LED strips up the front two, a gantry and a claw a bay (`claw`,
/// `claw2`: `travel` is where its middle may go), its prizes round a
/// chute a bay, and a top box with the lit marquee (`<slot>_marquee`).
void _crane(ShapeKit k, String s, _Crane c) {
  final hx = c.hx, hz = c.hz, y1 = c.y1, y2 = c.y2, y3 = c.y3;
  final y0 = c.castors ? 0.08 : 0.0;
  final bays = c.claws.length;
  final bay = 2 * hx / bays;
  // The cabinet (in widths no more than half a metre), its kick strip.
  final nx = (2 * hx / 0.5).ceil();
  for (var i = 0; i < nx; i++) {
    final x = -hx + 2 * hx * (i + 0.5) / nx;
    _pb(
      k,
      2 * hx / nx,
      y1 - y0,
      2 * hz,
      c.frame,
      x,
      (y0 + y1) / 2,
      0,
      'enamel',
    );
    _pb(
      k,
      2 * hx / nx,
      y3 - y2,
      2 * hz,
      c.frame,
      x,
      (y2 + y3) / 2,
      0,
      'enamel',
    );
  }
  if (c.castors) {
    for (final sx in [-1.0, 1.0]) {
      for (final sz in [-1.0, 1.0]) {
        k.box(
          0.05,
          0.02,
          0.06,
          _steel,
          sx * (hx - 0.07),
          0.07,
          sz * (hz - 0.07),
        );
        paDrum(
          k,
          Matrix4.translation(
                Vector3(sx * (hx - 0.07) - 0.015, 0.03, sz * (hz - 0.07)),
              ) *
              Matrix4.rotationZ(-math.pi / 2),
          0.03,
          0,
          0.03,
          _rubber,
          bottom: true,
        );
      }
    }
  } else {
    k.box(2 * hx - 0.04, 0.08, 0.008, _ink, 0, 0.05, hz + 0.004);
  }
  final ledgeY = y1 - 0.05;
  for (final (i, cx) in c.claws.indexed) {
    final mid = -hx + bay * (i + 0.5);
    // The front art, the prize door.
    final ah = ledgeY - 0.03 - (y0 + 0.14);
    _plate(
      k,
      _front(mid, (ledgeY - 0.03 + y0 + 0.14) / 2, hz),
      '${c.slot}_front_$s',
      bay - 0.08,
      ah,
    );
    k.box(
      0.20,
      0.14,
      0.012,
      _clFloor,
      mid - bay / 2 + 0.17,
      y0 + 0.24,
      hz + 0.014,
    );
    k.box(
      0.16,
      0.012,
      0.006,
      _clSteel,
      mid - bay / 2 + 0.17,
      y0 + 0.29,
      hz + 0.023,
    );
    // The ledge's controls.
    final deck = Matrix4.translation(Vector3(mid, y1 + 0.002, hz + 0.07));
    final stick = deck * Matrix4.translation(Vector3(-0.07, 0, 0));
    paDrum(k, stick, 0.007, 0, 0.06, _chrome);
    paBall(k, stick, 0.02, 0.078, _ink);
    paDrum(
      k,
      deck * Matrix4.translation(Vector3(0.04, 0, 0)),
      0.022,
      0,
      0.012,
      0xFFFF8A2A,
      group: 'glow',
    );
    final lf = _front(mid + bay / 2 - 0.10, ledgeY, hz + 0.14);
    paBox(k, lf, 0.06, 0.07, 0.006, _clSteel, 0, 0, 0.005);
    paBox(k, lf, 0.008, 0.04, 0.004, _ink, 0, 0.005, 0.010);
    // The gantry's carriage, the claw.
    final top = y2 - 0.075;
    final small = hx < 0.3;
    _pb(
      k,
      0.035,
      0.03,
      2 * hz - 0.14,
      _clSteel,
      cx + 0.06,
      top + 0.017,
      0,
      'silver_chrome',
    );
    k.movable(
      i == 0 ? 'claw' : 'claw2',
      Movable(
        Vector3(cx + 0.06, top, 0.02),
        info: {
          'part': i == 0 ? 'claw' : 'claw2',
          'travel': [
            mid - bay / 2 + 0.14,
            -(hz - 0.14),
            mid + bay / 2 - 0.14,
            hz - 0.14,
          ],
          'drop': y2 - y1 - (small ? 0.36 : 0.44),
        },
      ),
    );
    _clawHead(
      k,
      i == 0 ? 'claw' : 'claw2',
      cx + 0.06,
      top,
      0.02,
      small ? 0.08 : 0.25,
    );
  }
  // The ledge.
  for (var i = 0; i < nx; i++) {
    _pb(
      k,
      (2 * hx - 0.04) / nx,
      0.10,
      0.14,
      c.trim,
      (-hx + 0.02) + (2 * hx - 0.04) * (i + 0.5) / nx,
      ledgeY,
      hz + 0.07,
      'enamel',
    );
  }
  // The glass box: its floor, the posts, the glass, the gantry's rails.
  final gy = (y1 + y2) / 2, gh = y2 - y1;
  k.box(2 * hx - 0.09, 0.012, 2 * hz - 0.09, _clFloor, 0, y1 + 0.006, 0);
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      _pb(
        k,
        0.04,
        gh,
        0.04,
        c.frame,
        sx * (hx - 0.02),
        gy,
        sz * (hz - 0.02),
        'enamel',
      );
    }
    _pane(
      k,
      2 * hz - 0.08,
      gh - 0.004,
      sx * (hx - 0.012),
      gy,
      0,
      sx * math.pi / 2,
    );
    paBox(
      k,
      _front(sx * (hx - 0.02), gy, hz),
      0.016,
      gh - 0.04,
      0.004,
      _white,
      0,
      0,
      0.004,
      group: 'glow',
      tex: 'ac_led_party',
      map: const TexMap(0.016, 0.128, u0: -0.008),
    );
  }
  for (var i = 0; i < bays; i++) {
    final mid = -hx + bay * (i + 0.5);
    final w = bay - (bays == 1 ? 0.08 : 0.06);
    _pane(k, w, gh - 0.004, mid, gy, hz - 0.012, 0);
    _pane(k, w, gh - 0.004, mid, gy, -(hz - 0.012), math.pi);
  }
  if (bays > 1) {
    for (final sz in [-1.0, 1.0]) {
      _pb(k, 0.04, gh, 0.04, c.frame, 0, gy, sz * (hz - 0.02), 'enamel');
    }
  }
  for (final sz in [-1.0, 1.0]) {
    for (var i = 0; i < nx; i++) {
      _pb(
        k,
        (2 * hx - 0.10) / nx,
        0.025,
        0.025,
        _clSteel,
        (-hx + 0.05) + (2 * hx - 0.10) * (i + 0.5) / nx,
        y2 - 0.0275,
        sz * (hz - 0.085),
        'silver_chrome',
      );
    }
  }
  // The chutes and the prizes.
  final r = switch (c.prize) {
    1 => 0.034,
    2 => 0.055,
    _ => 0.066,
  };
  final step = 2 * r + 0.006;
  final perX = ((bay - 0.14) / step).floor();
  final perZ = ((2 * hz - 0.14) / step).floor();
  var n = 0;
  for (var b = 0; b < bays; b++) {
    final mid = -hx + bay * (b + 0.5);
    final qx = mid - bay / 2 + 0.16, qz = hz - 0.16;
    k.box(0.16, 0.004, 0.16, 0xFF0D0D0D, qx, y1 + 0.014, qz);
    for (final sg in [-1.0, 1.0]) {
      k.box(
        0.16,
        0.10,
        0.006,
        0xFFE4F0F4,
        qx,
        y1 + 0.064,
        qz + sg * 0.083,
        group: 'clear',
      );
      k.box(
        0.006,
        0.10,
        0.16,
        0xFFE4F0F4,
        qx + sg * 0.083,
        y1 + 0.064,
        qz,
        group: 'clear',
      );
    }
    final layers = c.prize == 1 ? 3 : 2;
    for (var layer = 0; layer < layers; layer++) {
      final px = perX - layer, pz = perZ - layer;
      for (var ix = 0; ix < px; ix++) {
        for (var iz = 0; iz < pz; iz++) {
          final x = mid + (ix - (px - 1) / 2) * step;
          final z = (iz - (pz - 1) / 2) * step - 0.01;
          if (x < qx + 0.10 + r && z > qz - 0.10 - r) continue;
          n++;
          if (layer > 0 && (n * 7) % 5 == 0) continue;
          final col = _plush[(n * 3 + layer) % _plush.length];
          final y = y1 + 0.013 + r + layer * r * 1.46;
          final at = Matrix4.translation(Vector3(x, y, z));
          if (c.prize == 2) {
            // (A boxed prize: its box, a band round it.)
            final h = layer == 0 ? 2 * r : 1.4 * r;
            final by = y1 + 0.012 + (layer == 0 ? r : 2 * r + 0.004 + h / 2);
            k.box(2 * r, h, 2 * r, col, x, by, z);
            k.box(
              2 * r + 0.004,
              h * 0.22,
              2 * r + 0.004,
              shade(col, 0.62),
              x,
              by,
              z,
            );
          } else {
            paBall(k, at, r, 0, col, sides: c.prize == 1 ? 5 : 6);
            if (c.prize == 0 && (layer == 1 || (ix + iz).isOdd)) {
              for (final e in [-1.0, 1.0]) {
                final dir = Vector3(e * 0.45, 0.85, 0.28)..normalize();
                paBall(
                  k,
                  at * Matrix4.translation(dir * (r + 0.021)),
                  0.02,
                  0,
                  shade(col, 0.82),
                  sides: 5,
                );
              }
            }
          }
        }
      }
    }
  }
  // The marquee.
  _plate(
    k,
    _front(0, (y2 + y3) / 2, hz),
    '${c.slot}_marquee_$s',
    2 * hx - 0.08,
    y3 - y2 - 0.06,
    group: 'glow',
  );
}

// ======================================================== small upright

const _usBody = 0xFFE8483A, _usTrim = 0xFFF4ECD2;

/// The small upright's side (z, y).
const _usSide = <Pt>[
  (-0.30, 0),
  (0.22, 0),
  (0.22, 0.86),
  (0.34, 0.90),
  (0.34, 0.96),
  (0.16, 1.02),
  (0.08, 1.46),
  (0.16, 1.49),
  (0.19, 1.68),
  (-0.30, 1.68),
];
final _usPanel = _grow(_usSide, 0.012);

/// The small upright (0.51 × 0.66 m, 1.69 m): a one-player cabinet a
/// head shorter than the others: the screen (`ac_us_screen`, attract
/// `ac_us_attract`), a deck with a stick and three buttons
/// (`ac_us_panel`), a coin door, the lit marquee (`ac_us_marquee`), side
/// art (`ac_us_side`).
void _uprightSlim(ShapeKit k, String s) {
  const lam = PaStyle(_usBody, tex: 'worn', map: kgGrain);
  paPrism(k, _usSide, -0.24, 0.24, edge: (_) => lam);
  for (final sx in [-1.0, 1.0]) {
    paPrism(
      k,
      _usPanel,
      sx * 0.24,
      sx * 0.255,
      edge: (_) => const PaStyle(_usTrim),
      cap0: const PaStyle(_black),
      cap1: PaStyle(_white, tex: 'ac_us_side_$s'),
      uvBox: _box(_usPanel),
    );
  }
  _coinDoor(k, _front(0, 0.42, 0.22), w: 0.22, h: 0.28);
  final p = paOnFace(_usSide[4], _usSide[5], hint: (0, 1));
  _plate(k, p, 'ac_us_panel_$s', 0.46, 0.18);
  final top = p * Matrix4.translation(Vector3(0, 0, 0.008));
  final at =
      top * Matrix4.translation(Vector3(-0.12, 0, 0)) * paTurnX(math.pi / 2);
  paDrum(k, at, 0.026, 0, 0.004, _ink);
  paDrum(k, at, 0.007, 0.004, 0.055, _chrome);
  paBall(k, at, 0.021, 0.076, _blue);
  for (var i = 0; i < 3; i++) {
    _button(k, top, 0.02 + i * 0.055, -0.01 + i * 0.012, _yellow);
  }
  _screenA(
    k,
    paOnFace(_usSide[5], _usSide[6], hint: (1, 0)),
    'ac_us',
    s,
    0.34,
    0.255,
    bx: 0.22,
    y0: -0.21,
    y1: 0.21,
  );
  final m = paOnFace(_usSide[7], _usSide[8], hint: (1, 0));
  _plate(k, m, 'ac_us_marquee_$s', 0.42, 0.13, group: 'glow');
}

// ============================================================ candy cab

const _ccBody = 0xFF2EC4B6, _ccTrim = 0xFFF4ECD2, _ccStool = 0xFFE8483A;

/// Where the low cabinet's player sits (z).
const _ccSeat = 0.50;

/// The low sit-down cabinet's side (z, y): a wide deck at a seated
/// player's hands, the big screen leaning well back, a low marquee.
const _ccSide = <Pt>[
  (-0.70, 0),
  (-0.14, 0),
  (-0.14, 0.56),
  (0.16, 0.60),
  (0.16, 0.68),
  (-0.14, 0.74),
  (-0.36, 1.30),
  (-0.28, 1.34),
  (-0.24, 1.56),
  (-0.70, 1.56),
];
final _ccPanel = _grow(_ccSide, 0.012);

/// The low sit-down cabinet (0.75 m wide, 1.57 m, with its stool 1.40 m
/// deep): a moulded cabinet for a seated player: a wide deck with two
/// sticks and six buttons a player (`ac_cc_panel`), the big screen
/// leaning back (`ac_cc_screen`, attract `ac_cc_attract`), a coin door,
/// the lit marquee (`ac_cc_marquee`), side art (`ac_cc_side`); before it
/// a round padded stool on a post.
void _candyCab(ShapeKit k, String s) {
  final lam = _mat(_ccBody, 'enamel');
  paPrism(k, _ccSide, -0.36, 0.36, edge: (_) => lam);
  for (final sx in [-1.0, 1.0]) {
    paPrism(
      k,
      _ccPanel,
      sx * 0.36,
      sx * 0.375,
      edge: (_) => const PaStyle(_ccTrim),
      cap0: const PaStyle(_black),
      cap1: PaStyle(_white, tex: 'ac_cc_side_$s'),
      uvBox: _box(_ccPanel),
    );
  }
  _coinDoor(k, _front(0, 0.28, -0.14), w: 0.24, h: 0.26);
  final p = paOnFace(_ccSide[4], _ccSide[5], hint: (0, 1));
  _plate(k, p, 'ac_cc_panel_$s', 0.68, 0.27);
  final top = p * Matrix4.translation(Vector3(0, 0, 0.008));
  for (final (px, col) in [(-0.17, _red), (0.17, _blue)]) {
    final at =
        top *
        Matrix4.translation(Vector3(px - 0.10, 0.01, 0)) *
        paTurnX(math.pi / 2);
    paDrum(k, at, 0.026, 0, 0.004, _ink);
    paDrum(k, at, 0.007, 0.004, 0.055, _chrome);
    paBall(k, at, 0.021, 0.076, col);
    for (var r = 0; r < 2; r++) {
      for (var c = 0; c < 3; c++) {
        _button(
          k,
          top,
          px - 0.02 + c * 0.045,
          -0.02 + r * 0.045 + c * 0.006,
          r == 0 ? col : _yellow,
        );
      }
    }
  }
  _screenA(
    k,
    paOnFace(_ccSide[5], _ccSide[6], hint: (1, 0)),
    'ac_cc',
    s,
    0.60,
    0.45,
    bx: 0.34,
    y0: -0.28,
    y1: 0.28,
  );
  final m = paOnFace(_ccSide[7], _ccSide[8], hint: (1, 0));
  _plate(k, m, 'ac_cc_marquee_$s', 0.62, 0.17, group: 'glow');
  // The stool.
  final st = Matrix4.translation(Vector3(0, 0, _ccSeat));
  paDrum(k, st, 0.17, 0, 0.025, _chrome, sides: 10);
  paDrum(k, st, 0.03, 0.025, 0.40, _chrome);
  paDrum(k, st, 0.16, 0.40, 0.47, _ccStool, sides: 10, bottom: true);
}

// ====================================================== stand-up driver

const _udBody = 0xFF1E8C8A, _udTrim = 0xFFF2C21A;

/// The stand-up driver's side (z, y).
const _udSide = <Pt>[
  (-0.46, 0),
  (0.20, 0),
  (0.20, 0.88),
  (0.34, 0.93),
  (0.34, 1.02),
  (0.10, 1.08),
  (0.00, 1.56),
  (0.10, 1.60),
  (0.14, 1.86),
  (-0.46, 1.86),
];
final _udPanel = _grow(_udSide, 0.012);

/// The column of a wheel a standing driver turns (toward the driver on
/// +z, up).
final _colFront = Vector3(0, 0.394, 0.919)..normalize();

/// The stand-up driver (0.69 × 0.96 m, 1.87 m): an upright cabinet a
/// driver stands at: the screen (`ac_ud_screen`, attract
/// `ac_ud_attract`), the wheel on the control shelf (the `wheel` part),
/// a shifter and a start button, two pedals in a box at its foot on a
/// steel tread plate, a coin door, the lit marquee (`ac_ud_marquee`),
/// side art (`ac_ud_side`).
void _uprightDriver(ShapeKit k, String s) {
  const lam = PaStyle(_udBody, tex: 'worn', map: kgGrain);
  paPrism(k, _udSide, -0.33, 0.33, edge: (_) => lam);
  for (final sx in [-1.0, 1.0]) {
    paPrism(
      k,
      _udPanel,
      sx * 0.33,
      sx * 0.345,
      edge: (_) => const PaStyle(_udTrim),
      cap0: const PaStyle(_black),
      cap1: PaStyle(_white, tex: 'ac_ud_side_$s'),
      uvBox: _box(_udPanel),
    );
  }
  _coinDoor(k, _front(0, 0.58, 0.20), w: 0.22, h: 0.26);
  // The shelf: the wheel on its boss, the shifter, the start button.
  final sh = paOnFace(_udSide[4], _udSide[5], hint: (0, 1));
  paBox(k, sh, 0.20, 0.14, 0.05, _ink, 0, 0, 0.027);
  final hub = sh.transform3(Vector3(0, 0, 0.052)) + _colFront * 0.14;
  _steer(k, 'wheel', hub, _colFront, r: 0.15);
  paBox(k, sh, 0.09, 0.11, 0.03, _ink, 0.23, 0, 0.017);
  final st =
      sh * Matrix4.translation(Vector3(0.23, 0, 0.032)) * paTurnX(math.pi / 2);
  paDrum(k, st, 0.008, 0, 0.07, _chrome);
  paBall(k, st, 0.022, 0.09, _ink);
  _button(
    k,
    sh * Matrix4.translation(Vector3(0, 0, 0.002)),
    -0.23,
    0,
    0xFF4AD86A,
    r: 0.022,
  );
  _screenA(
    k,
    paOnFace(_udSide[5], _udSide[6], hint: (1, 0)),
    'ac_ud',
    s,
    0.46,
    0.345,
    bx: 0.30,
    y0: -0.23,
    y1: 0.23,
  );
  final m = paOnFace(_udSide[7], _udSide[8], hint: (1, 0));
  _plate(k, m, 'ac_ud_marquee_$s', 0.60, 0.19, group: 'glow');
  // The tread plate, the pedal box on it.
  _pb(k, 0.66, 0.02, 0.30, 0xFFC4C8CE, 0, 0.01, 0.35, 'silver_chrome');
  paPrism(
    k,
    const [(0.20, 0.02), (0.40, 0.02), (0.20, 0.22)],
    -0.20,
    0.20,
    edge: (_) => const PaStyle(_black),
    cap0: const PaStyle(_black),
    cap1: const PaStyle(_black),
  );
  _pedals(k, (0.385, 0.035), (0.245, 0.175), 0, toward: 1);
}

// ======================================================== bucket driver

const _bdBody = 0xFFF2C21A, _bdTrim = 0xFF1A1A22, _bdSeat = 0xFFE8302A;

/// The bucket-seat driver (0.74 × 1.96 m, 1.95 m): the sit-down
/// driver's cabinet ([_driverCab], slot `ac_bd`) with a low bucket seat
/// on a slide box.
void _bucketDriver(ShapeKit k, String s) {
  _driverCab(k, s, 'ac_bd', _bdBody, _bdTrim);
  k.box(
    0.34,
    0.26,
    0.46,
    _bdTrim,
    0,
    0.23,
    _orSeat - 0.02,
    tex: 'worn',
    map: kgGrain,
  );
  for (final x in [-0.19, 0.19]) {
    k.box(0.03, 0.03, 0.56, _chrome, x, 0.115, _orSeat - 0.02);
  }
  _bucket(k, 0, _orSeat, 0.36, _bdSeat);
}

// ========================================================== twin racer

const _twBody = 0xFF1E4AB8, _twTrim = 0xFF1A1A22;
const _twPod = 0xFFE8302A, _twSeat = 0xFF34304A;

/// The twin racer (1.49 × 2.53 m, 1.82 m): the two-player cabinet
/// ([_twinCab], slot `ac_tw`) on a plinth lit along its sides, and
/// before it two bucket seats, each in a pod shaped like a car's tail:
/// a lit strip along its top, a bar of tail lamps, a wheel disc each
/// side.
void _twinRacer(ShapeKit k, String s) {
  _twinCab(k, s, 'ac_tw', 'ac_tw_cheek', _twBody, _twTrim);
  // The plinth (in pieces: a long top sorts badly), lit along its sides.
  for (var i = 0; i < 3; i++) {
    for (var j = 0; j < 4; j++) {
      k.box(
        1.49 / 3,
        0.19,
        1.59 / 4,
        _twTrim,
        -0.745 + 1.49 / 3 * (i + 0.5),
        0.095,
        -1.05 + 1.59 / 4 * (j + 0.5),
        tex: 'worn',
        map: kgGrain,
      );
    }
  }
  for (final sx in [-1.0, 1.0]) {
    for (var j = 0; j < 4; j++) {
      k.box(
        0.004,
        0.03,
        1.50 / 4,
        0xFF4AD8FF,
        sx * 0.749,
        0.10,
        -1.0 + 1.50 / 4 * (j + 0.5),
        group: 'glow',
      );
    }
  }
  final pod = _mat(_twPod, 'enamel');
  for (final px in [-0.31, 0.31]) {
    k.box(0.36, 0.10, 0.46, _twTrim, px, 0.24, -0.20);
    _bucket(k, px, -0.18, 0.29, _twSeat);
    const tail = <Pt>[
      (-1.02, 0.19),
      (-0.52, 0.19),
      (-0.52, 0.70),
      (-0.66, 0.80),
      (-0.98, 0.62),
      (-1.04, 0.40),
    ];
    paPrism(
      k,
      tail,
      px - 0.27,
      px + 0.27,
      edge: (_) => pod,
      cap0: pod,
      cap1: pod,
    );
    paBox(
      k,
      paOnFace(tail[5], tail[4], x: px, hint: (-1, 0)),
      0.44,
      0.06,
      0.006,
      0xFFFF3A3A,
      0,
      0.02,
      0.005,
      group: 'glow',
    );
    paBox(
      k,
      paOnFace(tail[3], tail[4], x: px, hint: (0, 1)),
      0.42,
      0.03,
      0.006,
      0xFF4AD8FF,
      0,
      0,
      0.005,
      group: 'glow',
    );
    for (final sx in [-1.0, 1.0]) {
      final at =
          Matrix4.translation(Vector3(px + sx * 0.272, 0.37, -0.80)) *
          Matrix4.rotationZ(-sx * math.pi / 2);
      paDrum(k, at, 0.17, 0, 0.022, _ink, sides: 12);
      paDrum(k, at, 0.09, 0.024, 0.028, _chrome, sides: 10);
    }
  }
}

// ========================================================= cockpit sim

const _simBody = 0xFF2A2436, _simFrame = 0xFFF2C21A;
const _simSeat = 0xFFE8302A, _simStage = 0xFF3A3642;

/// The cockpit's middle (x), the stage's top.
const _simX = 0.10, _simY = 0.36;

/// The cockpit sim (2.0 × 2.25 m, 2.06 m): a stage three steps up
/// (steel treads on its left, a handrail along its right, lit along its
/// edge) before a wall of two wide screens (`ac_ckp_screen`, attract
/// `ac_ckp_attract`) under the lit marquee (`ac_ckp_marquee`); on the
/// stage an open cockpit of bent tube: a bucket seat, a console with the
/// wheel (the `wheel` part), pedals, and two of the roadster's own
/// front wheels on an axle.
void _cockpitSim(ShapeKit k, String s) {
  const cx = _simX, top = _simY;
  // The stage (in pieces), its lit edge, the steps.
  for (var i = 0; i < 3; i++) {
    for (var j = 0; j < 5; j++) {
      k.box(
        0.5,
        top,
        0.41,
        _simStage,
        -0.6 + 0.5 * (i + 0.5),
        top / 2,
        -1.15 + 0.41 * (j + 0.5),
        tex: 'worn',
        map: kgGrain,
      );
    }
  }
  for (var j = 0; j < 5; j++) {
    k.box(
      0.004,
      0.03,
      0.40,
      0xFFFFB02A,
      0.904,
      top - 0.05,
      -1.15 + 0.41 * (j + 0.5),
      group: 'glow',
    );
  }
  for (var i = 0; i < 3; i++) {
    k.box(
      0.49,
      0.03,
      0.004,
      0xFFFFB02A,
      -0.6 + 0.5 * (i + 0.5),
      top - 0.05,
      -1.154,
      group: 'glow',
    );
  }
  _pb(k, 0.20, 0.12, 0.80, 0xFFC4C8CE, -0.90, 0.06, -0.15, 'silver_chrome');
  _pb(k, 0.20, 0.24, 0.80, 0xFFC4C8CE, -0.70, 0.12, -0.15, 'silver_chrome');
  // The handrail.
  k.mesh(
    paTube(
      [
        Vector3(0.86, top, -1.05),
        Vector3(0.86, 1.20, -1.05),
        Vector3(0.86, 1.20, 0.78),
        Vector3(0.86, top, 0.78),
      ],
      0.02,
      Vector3(1, 0, 0),
    ),
    _chrome,
  );
  // The wall of screens, its header.
  for (var i = 0; i < 4; i++) {
    for (var j = 0; j < 4; j++) {
      _pb(
        k,
        0.45,
        0.45,
        0.20,
        _simBody,
        cx - 0.90 + 0.45 * (i + 0.5),
        0.45 * (j + 0.5),
        1.0,
        'enamel',
      );
    }
  }
  for (final x in [cx - 0.43, cx + 0.43]) {
    _screenA(
      k,
      Matrix4.translation(Vector3(x, 1.25, 0.90)) * paTurnY(math.pi),
      'ac_ckp',
      s,
      0.80,
      0.45,
      bx: 0.425,
      y0: -0.27,
      y1: 0.27,
    );
  }
  for (var i = 0; i < 3; i++) {
    _pb(
      k,
      0.50,
      0.26,
      0.24,
      _simFrame,
      cx - 0.75 + 0.5 * (i + 0.5),
      1.93,
      0.98,
      'enamel',
    );
  }
  _plate(
    k,
    Matrix4.translation(Vector3(cx, 1.93, 0.86)) * paTurnY(math.pi),
    'ac_ckp_marquee_$s',
    1.40,
    0.20,
    group: 'glow',
  );
  // The cockpit's frame.
  for (final sx in [-1.0, 1.0]) {
    final x = cx + sx * 0.33;
    k.mesh(
      paTube(
        [
          Vector3(x, top, 0.55),
          Vector3(x, 0.80, 0.50),
          Vector3(x, 0.92, 0.10),
          Vector3(x, 1.30, -0.55),
          Vector3(x, 1.36, -0.72),
          Vector3(x, top, -0.80),
        ],
        0.022,
        Vector3(1, 0, 0),
      ),
      _simFrame,
    );
  }
  for (final (y, z) in [(0.80, 0.50), (1.36, -0.72)]) {
    k.mesh(
      paTube(
        [Vector3(cx - 0.308, y, z), Vector3(cx + 0.308, y, z)],
        0.022,
        Vector3(0, 0, 1),
      ),
      _simFrame,
    );
  }
  // The seat, the console and its wheel, the pedals.
  k.box(0.34, 0.12, 0.44, _simBody, cx, top + 0.06, -0.40);
  _bucket(k, cx, -0.38, top + 0.12, _simSeat);
  k.box(0.612, 0.14, 0.12, _simBody, cx, 0.88, 0.40);
  _steer(k, 'wheel', Vector3(cx, 0.97, 0.21), _col, r: 0.15);
  paPrism(
    k,
    const [(0.32, _simY), (0.46, _simY), (0.46, _simY + 0.105)],
    cx - 0.18,
    cx + 0.18,
    edge: (_) => const PaStyle(_black),
    cap0: const PaStyle(_black),
    cap1: const PaStyle(_black),
  );
  _pedals(k, (0.32, top), (0.445, top + 0.094), cx);
  // Two of the roadster's front wheels on an axle.
  final car = arcadeCar('roadster');
  const scale = 0.85;
  final wheel = car.piece('wheel.front.right')!;
  final wz = 0.29;
  addArcadeCar(
    k,
    car,
    0,
    keep: (p) => p.name.startsWith('wheel.front'),
    scale: scale,
    at: Vector3(cx, top, wz - wheel.position.x * scale),
  );
  k.box(0.94, 0.05, 0.05, _ink, cx, top + wheel.position.y * scale, wz);
}

// ============================================================ the list

final _moreTextures = <String, RoomTexture>{
  for (final s in arcadeArtSets) ...{
    ..._slots(
      'ac_gt',
      s,
      screen: (44, 33),
      marquee: (44, 17),
      panel: (62, 15),
      side: (38, 90, _gtBody),
    ),
    ..._slots(
      'ac_us',
      s,
      screen: (28, 21),
      marquee: (34, 11),
      panel: (38, 15),
      side: (28, 70, _usBody),
    ),
    ..._slots(
      'ac_cc',
      s,
      screen: (48, 36),
      marquee: (50, 14),
      panel: (54, 22),
      side: (38, 66, _ccBody),
    ),
    ..._slots(
      'ac_ud',
      s,
      screen: (36, 27),
      marquee: (48, 15),
      side: (34, 78, _udBody),
    ),
    ..._slots(
      'ac_bd',
      s,
      screen: (36, 27),
      marquee: (48, 17),
      side: (30, 78, _bdBody),
    ),
    ..._slots('ac_tw', s, screen: (36, 27), marquee: (104, 15)),
    ..._slots('ac_ckp', s, screen: (64, 36), marquee: (112, 16)),
    for (final (c, seed) in [
      (_craneCandy, 101),
      (_craneSquat, 103),
      (_craneTwin, 107),
    ]) ...{
      '${c.slot}_marquee_$s': RoomTexture.drawn(
        '${c.slot}_marquee_$s',
        (c.hx * 100).round(),
        ((c.y3 - c.y2 - 0.06) * 50).round(),
        () => blankMarqueeArt(
          (c.hx * 100).round(),
          ((c.y3 - c.y2 - 0.06) * 50).round(),
        ),
      ),
      '${c.slot}_front_$s': RoomTexture.drawn(
        '${c.slot}_front_$s',
        40,
        44,
        () => clawPanelArt(40, 44, seed),
      ),
    },
  },
  'ac_tw_cheek': RoomTexture.drawn(
    'ac_tw_cheek',
    50,
    96,
    () => _cbCheekArt(_twBody, 0xFFF4F1E6),
  ),
};

final _moreObjects = <RoomObjectType>[
  for (final s in arcadeArtSets) ...[
    RoomObjectType(
      'acGunTall${_cap(s)}',
      'Arcade tall gun cabinet: $s',
      'Arcade',
      2,
      2,
      2.19,
      (k) => _gunTall(k, s),
      tags: const RoomTags(light: _cabLight, sound: 'arcade', swap: 'attract'),
    ),
    for (final (id, name, c, w) in [
      ('Candy', 'Candy crane', _craneCandy, 2),
      ('Squat', 'Prize cabinet', _craneSquat, 2),
      ('Twin', 'Claw machine, two bays', _craneTwin, 3),
    ])
      RoomObjectType(
        'acClaw$id${_cap(s)}',
        '$name: $s',
        'Arcade',
        w,
        2,
        c.y3,
        (k) => _crane(k, s, c),
        tags: RoomTags(
          light: LightTag(0, c.y2 - 0.1, 0, colour: 0xFFFFE8C8, range: 2.5),
          sound: 'arcade',
        ),
      ),
    RoomObjectType(
      'acUprightSlim${_cap(s)}',
      'Arcade small upright: $s',
      'Arcade',
      2,
      2,
      1.69,
      (k) => _uprightSlim(k, s),
      tags: const RoomTags(
        light: LightTag(0, 1.2, 0.35, colour: 0xFF6A88E0, range: 3),
        sound: 'arcade',
        swap: 'attract',
      ),
    ),
    RoomObjectType(
      'acCandyCab${_cap(s)}',
      'Arcade low sit-down cabinet: $s',
      'Arcade',
      2,
      3,
      1.57,
      (k) => _candyCab(k, s),
      tags: const RoomTags(
        light: LightTag(0, 1.0, 0.0, colour: 0xFF6A88E0, range: 3),
        seats: [SeatSpot(0, 0.49, _ccSeat, facing: math.pi)],
        sound: 'arcade',
        swap: 'attract',
      ),
    ),
    RoomObjectType(
      'acUprightDriver${_cap(s)}',
      'Arcade stand-up driver: $s',
      'Arcade',
      2,
      2,
      1.87,
      (k) => _uprightDriver(k, s),
      tags: const RoomTags(light: _cabLight, sound: 'arcade', swap: 'attract'),
    ),
    RoomObjectType(
      'acBucketDriver${_cap(s)}',
      'Arcade bucket-seat driver: $s',
      'Arcade',
      2,
      4,
      1.96,
      (k) => _bucketDriver(k, s),
      tags: const RoomTags(
        light: LightTag(0, 1.33, 0.40, colour: 0xFF6A88E0, range: 3),
        seats: [SeatSpot(0, 0.50, _orSeat)],
        sound: 'arcade',
        swap: 'attract',
      ),
    ),
    RoomObjectType(
      'acTwinRacer${_cap(s)}',
      'Arcade twin racer: $s',
      'Arcade',
      3,
      6,
      1.82,
      (k) => _twinRacer(k, s),
      tags: const RoomTags(
        light: LightTag(0, 1.16, 0.80, colour: 0xFF6A88E0, range: 3),
        seats: [SeatSpot(-0.31, 0.43, -0.18), SeatSpot(0.31, 0.43, -0.18)],
        sound: 'arcade',
        swap: 'attract',
      ),
    ),
    RoomObjectType(
      'acCockpitSim${_cap(s)}',
      'Arcade cockpit sim: $s',
      'Arcade',
      4,
      5,
      2.06,
      (k) => _cockpitSim(k, s),
      tags: const RoomTags(
        light: LightTag(_simX, 1.25, 0.6, colour: 0xFF6A88E0, range: 4),
        seats: [SeatSpot(_simX, _simY + 0.26, -0.38)],
        sound: 'arcade',
        swap: 'attract',
      ),
    ),
  ],
];

final _moreSlots = <String, List<ColourSlot>>{
  for (final s in arcadeArtSets) ...{
    'acGunTall${_cap(s)}': [
      ColourSlot('body', const [_gtBody], textures: {'ac_gt_side_$s'}),
      const ColourSlot('trim', [_gtTrim]),
      const ColourSlot('accent', [_gtGun]),
    ],
    for (final (id, c) in [
      ('Candy', _craneCandy),
      ('Squat', _craneSquat),
      ('Twin', _craneTwin),
    ])
      'acClaw$id${_cap(s)}': [
        ColourSlot('body', [c.frame]),
        ColourSlot('trim', [c.trim]),
      ],
    'acUprightSlim${_cap(s)}': [
      ColourSlot('body', const [_usBody], textures: {'ac_us_side_$s'}),
      const ColourSlot('trim', [_usTrim]),
    ],
    'acCandyCab${_cap(s)}': [
      ColourSlot('body', const [_ccBody], textures: {'ac_cc_side_$s'}),
      const ColourSlot('trim', [_ccTrim]),
      const ColourSlot('fabric', [_ccStool]),
    ],
    'acUprightDriver${_cap(s)}': [
      ColourSlot('body', const [_udBody], textures: {'ac_ud_side_$s'}),
      const ColourSlot('trim', [_udTrim]),
    ],
    'acBucketDriver${_cap(s)}': [
      ColourSlot('body', const [_bdBody], textures: {'ac_bd_side_$s'}),
      const ColourSlot('trim', [_bdTrim]),
      ColourSlot('fabric', [_bdSeat, shade(_bdSeat, 0.74)]),
    ],
    'acTwinRacer${_cap(s)}': [
      const ColourSlot('body', [_twBody], textures: {'ac_tw_cheek'}),
      const ColourSlot('trim', [_twTrim]),
      const ColourSlot('accent', [_twPod]),
      ColourSlot('fabric', [_twSeat, shade(_twSeat, 0.74)]),
    ],
    'acCockpitSim${_cap(s)}': [
      const ColourSlot('body', [_simBody]),
      const ColourSlot('trim', [_simStage]),
      const ColourSlot('accent', [_simFrame]),
      ColourSlot('fabric', [_simSeat, shade(_simSeat, 0.74)]),
    ],
  },
};

final _moreWays = <String, List<RoomColourway>>{
  for (final s in arcadeArtSets) ...{
    'acGunTall${_cap(s)}': [
      _acWay(
        'tealCoral',
        'Teal, coral gun',
        body: 0xFF1E6E78,
        trim: 0xFFF4ECD2,
        accent: 0xFFF0705A,
      ),
      _acWay(
        'redLime',
        'Red, lime gun',
        body: 0xFFA82A34,
        trim: 0xFF24242A,
        accent: 0xFFB4E04C,
      ),
      _acWay(
        'blackPink',
        'Black, pink gun',
        body: 0xFF24242A,
        trim: 0xFF4AD8FF,
        accent: 0xFFE83A9A,
      ),
      _acWay(
        'walnut',
        'Walnut, orange gun',
        body: 0xFF6A4A36,
        trim: 0xFF2A2A30,
        accent: 0xFFE8742A,
        muted: true,
      ),
    ],
    'acClawCandy${_cap(s)}': [
      _acWay('pinkTeal', 'Pink and teal', body: 0xFFF07AA8, trim: 0xFF1E8C8A),
      _acWay('limeGrape', 'Lime and grape', body: 0xFFA8D83C, trim: 0xFF5B2E8A),
      _acWay('redCream', 'Red and cream', body: 0xFFD83A3A, trim: 0xFFF4ECD2),
      _acWay(
        'steel',
        'Steel and navy',
        body: 0xFFB0B4BA,
        trim: 0xFF2A3A6A,
        muted: true,
      ),
    ],
    'acClawSquat${_cap(s)}': [
      _acWay(
        'orangeNavy',
        'Orange and navy',
        body: 0xFFE8742A,
        trim: 0xFF1E2A5A,
      ),
      _acWay('mintPink', 'Mint and pink', body: 0xFF8AE0C0, trim: 0xFFE83A9A),
      _acWay(
        'blueYellow',
        'Blue and yellow',
        body: 0xFF2E4EB8,
        trim: 0xFFF2C21A,
      ),
      _acWay(
        'creamBrown',
        'Cream and brown',
        body: 0xFFE8E0CC,
        trim: 0xFF6A4A36,
        muted: true,
      ),
    ],
    'acClawTwin${_cap(s)}': [
      _acWay('coralTeal', 'Coral and teal', body: 0xFFF27A6A, trim: 0xFF1E8C8A),
      _acWay('grapeLime', 'Grape and lime', body: 0xFF6A3EA8, trim: 0xFFB4E04C),
      _acWay('whiteRed', 'White and red', body: 0xFFF4F0E4, trim: 0xFFD83A3A),
      _acWay(
        'greyBlue',
        'Grey and blue',
        body: 0xFF8A8E96,
        trim: 0xFF3A6EC8,
        muted: true,
      ),
    ],
    'acUprightSlim${_cap(s)}': [
      _acWay(
        'yellowBlack',
        'Yellow, black edge',
        body: 0xFFF2C21A,
        trim: 0xFF24242A,
      ),
      _acWay(
        'mintGrape',
        'Mint, grape edge',
        body: 0xFF8AE0C0,
        trim: 0xFF5B2E8A,
      ),
      _acWay('bluePink', 'Blue, pink edge', body: 0xFF2E4EB8, trim: 0xFFF07AA8),
      _acWay(
        'oak',
        'Oak, black edge',
        body: 0xFF9A7A54,
        trim: 0xFF24242A,
        muted: true,
      ),
    ],
    'acCandyCab${_cap(s)}': [
      _acWay(
        'pinkLime',
        'Pink, lime stool',
        body: 0xFFF7A8C8,
        trim: 0xFF6A3EA8,
        fabric: 0xFFB4E04C,
      ),
      _acWay(
        'creamBlue',
        'Cream, orange stool',
        body: 0xFFF4ECD2,
        trim: 0xFF2E7AE0,
        fabric: 0xFFFF8A2A,
      ),
      _acWay(
        'yellowBlue',
        'Yellow, blue stool',
        body: 0xFFF6D43A,
        trim: 0xFFD83A3A,
        fabric: 0xFF2E4EB8,
      ),
      _acWay(
        'greyBlack',
        'Grey, black stool',
        body: 0xFFC4C8CE,
        trim: 0xFF3A3C44,
        fabric: 0xFF24242A,
        muted: true,
      ),
    ],
    'acUprightDriver${_cap(s)}': [
      _acWay('redWhite', 'Red, white edge', body: 0xFFD83A3A, trim: 0xFFF4F0E4),
      _acWay(
        'purpleOrange',
        'Purple, orange edge',
        body: 0xFF5B2E8A,
        trim: 0xFFFF8A2A,
      ),
      _acWay(
        'limeBlack',
        'Lime, black edge',
        body: 0xFFA8D83C,
        trim: 0xFF24242A,
      ),
      _acWay(
        'navyGrey',
        'Navy, grey edge',
        body: 0xFF2A3A6A,
        trim: 0xFF8A8E96,
        muted: true,
      ),
    ],
    'acBucketDriver${_cap(s)}': [
      _acWay(
        'tealPink',
        'Teal, pink seat',
        body: 0xFF1E8C8A,
        trim: 0xFF1A1A22,
        fabric: 0xFFE83A9A,
      ),
      _acWay(
        'whiteRed',
        'White, red seat',
        body: 0xFFF4F0E4,
        trim: 0xFF1E2A5A,
        fabric: 0xFFD83A3A,
      ),
      _acWay(
        'grapeLime',
        'Grape, lime seat',
        body: 0xFF6A3EA8,
        trim: 0xFF1A1A22,
        fabric: 0xFFB4E04C,
      ),
      _acWay(
        'greyBlack',
        'Grey, black seat',
        body: 0xFF6A6E78,
        trim: 0xFF1A1A22,
        fabric: 0xFF2A2A30,
        muted: true,
      ),
    ],
    'acTwinRacer${_cap(s)}': [
      _acWay(
        'limePurple',
        'Lime, purple pods',
        body: 0xFFA8D83C,
        trim: 0xFF2A2436,
        accent: 0xFF6A3EA8,
        fabric: 0xFF1A1A22,
      ),
      _acWay(
        'orangeTeal',
        'Orange, teal pods',
        body: 0xFFE8742A,
        trim: 0xFF1A1A22,
        accent: 0xFF1E8C8A,
        fabric: 0xFFF2C21A,
      ),
      _acWay(
        'pinkYellow',
        'Pink, yellow pods',
        body: 0xFFE83A9A,
        trim: 0xFF1E1A2A,
        accent: 0xFFF2C21A,
        fabric: 0xFF2A2436,
      ),
      _acWay(
        'greySilver',
        'Grey, silver pods',
        body: 0xFF5A5E68,
        trim: 0xFF24242A,
        accent: 0xFFB0B4BA,
        fabric: 0xFF24242A,
        muted: true,
      ),
    ],
    'acCockpitSim${_cap(s)}': [
      _acWay(
        'blueOrange',
        'Blue, orange frame',
        body: 0xFF1E4AB8,
        trim: 0xFF2A2436,
        accent: 0xFFFF7A2A,
        fabric: 0xFFF2C21A,
      ),
      _acWay(
        'redWhite',
        'Red, white frame',
        body: 0xFFB82E3A,
        trim: 0xFF24242A,
        accent: 0xFFF4F0E4,
        fabric: 0xFF1A1A22,
      ),
      _acWay(
        'tealLime',
        'Teal, lime frame',
        body: 0xFF1E6E78,
        trim: 0xFF1E1A2A,
        accent: 0xFFB4E04C,
        fabric: 0xFFE83A9A,
      ),
      _acWay(
        'greySteel',
        'Grey, steel frame',
        body: 0xFF5A5E68,
        trim: 0xFF3A3C44,
        accent: 0xFFB0B4BA,
        fabric: 0xFF24242A,
        muted: true,
      ),
    ],
  },
};
