/// A house's things in the realistic style ([realHomeObjects]), beside
/// the cartoon ones: for the non-anime characters. Ordinary real things
/// some decades old and not looked after, in real sizes, with their
/// colour slots and calm colourways ([realHomeSlots],
/// [realHomeColourways]). Built with [RealKit], pictures in
/// real_art.dart.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart' show ColourSlot, RoomColourway;
import 'real_kit.dart';

// (The stuffs: RealStuff's textures.)
const _wood = 'rl_wood', _paint = 'rl_paintedMetal', _steel = 'rl_steel';
const _chrome = 'rl_cleanMetal', _plastic = 'rl_plastic', _rubber = 'rl_rubber';
const _enamel = 'rl_enamel', _cloth = 'rl_cloth', _rust = 'rl_rust';

const _black = 0xFF262422, _soot = 0xFF191716, _bright = 0xFFC2BEB6;

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);
final _x = _v(1, 0, 0), _y = _v(0, 1, 0), _z = _v(0, 0, 1);

// -------------------------------------------------------------- the TV

const _tvCase = 0xFF6B4A30, _tvFace = 0xFF35302B, _tvTrim = 0xFFA69C88;

/// A tube television of about 1980: a wooden case, a bulging screen, two
/// channel dials over the speaker, the tube's hump behind, rabbit ears.
void _tv(RealKit r) {
  // (Its feet.)
  for (final x in [-0.25, 0.25]) {
    for (final z in [-0.1, 0.14]) {
      r.turned(
        _v(x, 0, z),
        _y,
        [(0, 0.014), (0.018, 0.018)],
        _soot,
        _rubber,
        sides: 8,
      );
    }
  }
  r.block(
    -0.32,
    0.018,
    -0.13,
    0.32,
    0.47,
    0.2,
    _tvCase,
    _wood,
    r: 0.008,
    but: {'z+'},
  );
  // (Its front: the case's edge, a bright bead, the dark mask sloping in
  // to the tube.)
  List<Vector3> rect(double x0, double y0, double x1, double y1, double z) => [
    _v(x1, y0, z),
    _v(x1, y1, z),
    _v(x0, y1, z),
    _v(x0, y0, z),
  ];
  final edge = rect(-0.32, 0.018, 0.32, 0.47, 0.2);
  final lip = rect(-0.3, 0.038, 0.3, 0.45, 0.2);
  r.loft([edge, lip], _tvCase, _wood);
  r.loft([lip, rect(-0.293, 0.045, 0.293, 0.443, 0.204)], _tvTrim, _chrome);
  r.loft(
    [
      rect(-0.293, 0.045, 0.293, 0.443, 0.204),
      rect(-0.293, 0.045, 0.293, 0.443, 0.186),
    ],
    _tvFace,
    _plastic,
  );
  // (The mask: a flat with the tube's rounded hole, x -0.275..0.145.)
  const cx = -0.066, cy = 0.244, w = 0.412, h = 0.33;
  final hole = roundedZ(cx, cy, 0.186, w, h, 0.045, cut: 3);
  final out = [
    for (final (i, p) in hole.indexed)
      () {
        final corner = i ~/ 4, j = i % 4;
        final (sx, sy) = const [(1, -1), (1, 1), (-1, 1), (-1, -1)][corner];
        final ex = sx > 0 ? 0.156 : -0.293, ey = sy > 0 ? 0.443 : 0.045;
        return switch ((corner.isEven, j)) {
          (true, 0) => _v(p.x, ey, 0.186),
          (true, 3) => _v(ex, p.y, 0.186),
          (false, 0) => _v(ex, p.y, 0.186),
          (false, 3) => _v(p.x, ey, 0.186),
          _ => _v(ex, ey, 0.186),
        };
      }(),
  ];
  r.loft([out, hole], _tvFace, _plastic);
  final deep = roundedZ(cx, cy, 0.176, w - 0.016, h - 0.016, 0.04, cut: 3);
  r.loft([hole, deep], _soot, _plastic);
  // (The tube: rings from its edge to its middle, bulging out.)
  void tube(String tex, {required bool lit}) {
    final rings = <List<Vector3>>[
      for (final (s, z) in const [(1.0, 0.176), (0.66, 0.187), (0.33, 0.193)])
        roundedZ(cx, cy, z, (w - 0.016) * s, (h - 0.016) * s, 0.04 * s, cut: 3),
    ];
    final c = _v(cx, cy, 0.195);
    (double, double) uv(Vector3 p) =>
        ((p.x - cx) / (w - 0.016) + 0.5, 0.5 - (p.y - cy) / (h - 0.016));
    const white = 0xFFFFFFFF;
    final n = rings.first.length;
    for (var j = 0; j < n; j++) {
      final k = (j + 1) % n;
      for (var i = 0; i < 2; i++) {
        final a = rings[i][j], b = rings[i][k];
        final p = rings[i + 1][k], q = rings[i + 1][j];
        r.tri(a, b, p, white, tex, uv(a), uv(b), uv(p));
        r.tri(a, p, q, white, tex, uv(a), uv(p), uv(q));
      }
      final a = rings[2][j], b = rings[2][k];
      r.tri(c, a, b, white, tex, uv(c), uv(a), uv(b));
    }
  }

  r.as(
    'body',
    () => tube('re_tube_off', lit: false),
    states: {'off', 'broken'},
  );
  r.as('glow', () => tube('re_tube_film', lit: true), states: {'on'});
  r.as('glow', () => tube('re_tube_snow', lit: true), states: {'static'});
  // (The controls.)
  r.pictureZ('re_tube_panel', 0.156, 0.045, 0.293, 0.443, 0.186);
  for (final (y, turn) in [(0.3995, 0.5), (0.3215, -0.9)]) {
    final at = _v(0.2245, y, 0.189);
    r.turned(
      at,
      _z,
      const [(0, 0.026), (0.007, 0.024), (0.009, 0.017)],
      _bright,
      _chrome,
      sides: 12,
      first: false,
    );
    // (The grip across it.)
    final d = _v(math.cos(turn), math.sin(turn), 0), e = _v(-d.y, d.x, 0);
    final foot = at + _z * 0.0115;
    r.loft(
      [
        for (final (z, l, b) in const [(0.0, .016, .005), (0.012, .015, .0035)])
          [
            foot + d * l - e * b + _z * z,
            foot + d * l + e * b + _z * z,
            foot - d * l + e * b + _z * z,
            foot - d * l - e * b + _z * z,
          ],
      ],
      _black,
      _plastic,
      last: true,
    );
  }
  // (The back: the tube's hump, vented.)
  r.loft(
    [
      for (final (z, s, y) in const [
        (-0.225, .46, .235),
        (-0.2, .62, .24),
        (-0.132, .86, .244),
      ])
        roundedZ(0, y, z, 0.6 * s, 0.42 * s, 0.03, cut: 1),
    ],
    _soot,
    _plastic,
    first: true,
  );
  // (Rabbit ears, on their foot; one hangs lower.)
  r.turned(
    _v(0.02, 0.473, -0.03),
    _y,
    const [(0, .05), (.012, .046), (.03, .022), (.036, .012)],
    _black,
    _plastic,
    sides: 10,
  );
  for (final (x, y, z) in const [(-0.2, 0.36, -0.03), (0.27, 0.2, -0.05)]) {
    final from = _v(0.02 + x.sign * 0.014, 0.514, -0.03),
        to = from + _v(x, y, z);
    r.pipe([from, from + (to - from) * .5], 0.0035, _bright, _chrome, sides: 4);
    r.pipe([from + (to - from) * .503, to], 0.002, _bright, _chrome, sides: 4);
    r.turned(
      to + (to - from).normalized() * .001,
      (to - from).normalized(),
      const [(0, .004), (.006, .005), (.01, .002)],
      _bright,
      _chrome,
      sides: 6,
    );
  }
}

// ----------------------------------------------------------- the stove

const _stoveBody = 0xFFCFC7B2, _stoveIron = 0xFF2B2927;
const _stoveKnob = 0xFF3A3633;

/// A gas stove of the 1960s: chipped enamel, an oven behind a window, a
/// pan drawer, iron grates over four burners, a clock on its back.
void _stove(RealKit r) {
  const x0 = -0.38, x1 = 0.38, z0 = -0.33, z1 = 0.27;
  r.block(
    x0 + .03,
    0,
    z0 + .03,
    x1 - .03,
    0.07,
    z1 - .05,
    _soot,
    _enamel,
    but: {'y-', 'y+'},
  );
  // (The body round the oven's hole: sides and back, and the front's
  // posts and rails.)
  r.block(x0, 0.07, z0, x1, 0.888, z1, _stoveBody, _enamel, but: {'z+', 'y+'});
  const ox = 0.3, oy0 = 0.31, oy1 = 0.7;
  final front = [
    _v(x1, .07, z1),
    _v(x1, .888, z1),
    _v(x0, .888, z1),
    _v(x0, .07, z1),
  ];
  final mouth = [
    _v(ox, oy0, z1),
    _v(ox, oy1, z1),
    _v(-ox, oy1, z1),
    _v(-ox, oy0, z1),
  ];
  r.loft([front, mouth], _stoveBody, _enamel);
  r.hollow(-ox, oy0, z0 + 0.06, ox, oy1, z1, _soot, _enamel);
  // (The rack in it.)
  for (final z in [-0.22, 0.22]) {
    r.pipe(
      [_v(-ox + .004, .5, z), _v(ox - .004, .5, z)],
      .004,
      _bright,
      _steel,
      sides: 4,
    );
  }
  for (var i = 0; i < 9; i++) {
    final x = -0.264 + i * 0.066;
    r.pipe(
      [_v(x, .5, -0.214), _v(x, .5, .214)],
      .0028,
      _bright,
      _steel,
      sides: 4,
    );
  }
  // (The oven door, down on its bottom edge.)
  r.k.movable('oven', Movable(_v(0, 0.31, z1 + .042), axis: _x, angle: 1.5));
  r.as('oven', () {
    const dz = z1 + 0.004, df = z1 + 0.042;
    r.block(
      -0.365,
      0.272,
      dz,
      0.365,
      0.735,
      df,
      _stoveBody,
      _enamel,
      r: .01,
      but: {'z+'},
    );
    // (Its face, round the window.)
    final edge = [
      _v(.355, .282, df),
      _v(.355, .725, df),
      _v(-.355, .725, df),
      _v(-.355, .282, df),
    ];
    final rim = [
      _v(.215, .375, df),
      _v(.215, .6, df),
      _v(-.215, .6, df),
      _v(-.215, .375, df),
    ];
    r.loft([edge, rim], _stoveBody, _enamel);
    final sunk = [
      _v(.205, .385, df - .008),
      _v(.205, .59, df - .008),
      _v(-.205, .59, df - .008),
      _v(-.205, .385, df - .008),
    ];
    r.loft([rim, sunk], _bright, _chrome);
    r.pictureZ('re_oven_glass', -.205, .385, .205, .59, df - .008);
    _handle(r, -0.27, 0.27, 0.668, df);
  });
  // (The pan drawer, shut.)
  r.block(
    -0.365,
    0.09,
    z1 + .003,
    0.365,
    0.262,
    z1 + .036,
    _stoveBody,
    _enamel,
    r: .01,
  );
  _handle(r, -0.15, 0.15, 0.2, z1 + .036);
  // (The knobs' strip, leaning back.)
  const sy0 = .745, sy1 = .885, sz0 = z1 + .042, sz1 = z1 + .012;
  final strip = [
    _v(-.38, sy0, sz0),
    _v(.38, sy0, sz0),
    _v(.38, sy1, sz1),
    _v(-.38, sy1, sz1),
  ];
  r.picture(
    're_stove_strip',
    strip[0],
    strip[1],
    strip[2],
    strip[3],
    colour: _stoveBody,
  );
  r.quad(
    _v(-.38, sy0, z1 + .002),
    _v(.38, sy0, z1 + .002),
    strip[1],
    strip[0],
    _stoveBody,
    _enamel,
  );
  for (final s in [-1.0, 1.0]) {
    final p = [
      _v(s * .38, sy0, z1 + .002),
      _v(s * .38, sy0, sz0),
      _v(s * .38, sy1, sz1),
      _v(s * .38, sy1, z1 + .002),
    ];
    final q = s < 0 ? p : p.reversed.toList();
    r.quad(q[0], q[1], q[2], q[3], _stoveBody, _enamel);
  }
  final up = (strip[3] - strip[0]).normalized(), out = _x.cross(up);
  for (var i = 0; i < 5; i++) {
    final at =
        _v(-.304 + .152 * i, 0, 0) +
        _v(0, (sy0 + sy1) / 2, (sz0 + sz1) / 2) +
        out * .003;
    r.turned(
      at,
      out,
      const [(0, .025), (.004, .025), (.006, .019), (.024, .017), (.027, .013)],
      _stoveKnob,
      _plastic,
      sides: 10,
      first: false,
    );
    final a = const [0.0, 0.0, 1.1, 0.0, -.4][i];
    final d = up * math.cos(a) + _x * math.sin(a);
    final e = out.cross(d);
    final foot = at + out * .0295;
    r.loft(
      [
        for (final (z, l, b) in const [(0.0, .013, .003), (.004, .012, .002)])
          [
            foot + d * l - e * b + out * z,
            foot + d * l + e * b + out * z,
            foot - d * l + e * b + out * z,
            foot - d * l - e * b + out * z,
          ],
      ],
      _bright,
      _chrome,
      last: true,
    );
  }
  // (The top: a rolled edge round a sunken tray.)
  const t0 = z0 + .062;
  List<Vector3> flat(double i, double y, double front) => [
    _v(-.38 + i, y, front - i),
    _v(.38 - i, y, front - i),
    _v(.38 - i, y, t0 + i),
    _v(-.38 + i, y, t0 + i),
  ];
  const tf = z1 + .02;
  r.loft(
    [
      flat(0, .889, tf),
      flat(0, .902, tf),
      flat(.006, .908, tf),
      flat(.026, .908, tf),
      flat(.036, .894, tf),
    ],
    _stoveBody,
    _enamel,
  );
  final tray = flat(.036, .894, tf);
  for (var i = 0; i < 2; i++) {
    for (var j = 0; j < 2; j++) {
      Vector3 at(double u, double v) =>
          (tray[0] * (1 - u) + tray[1] * u) * (1 - v) +
          (tray[3] * (1 - u) + tray[2] * u) * v;
      r.quad(
        at(i / 2, j / 2),
        at((i + 1) / 2, j / 2),
        at((i + 1) / 2, (j + 1) / 2),
        at(i / 2, (j + 1) / 2),
        _stoveBody,
        _rust,
      );
    }
  }
  for (final x in [-0.18, 0.18]) {
    for (final z in [-0.125, 0.135]) {
      // (The burner's bowl, ring and cap.)
      r.turned(
        _v(x, .8965, z),
        _y,
        const [
          (0, .062),
          (.004, .06),
          (.004, .046),
          (.013, .042),
          (.014, .036),
        ],
        _stoveIron,
        _steel,
        sides: 12,
        first: false,
      );
      r.turned(
        _v(x, .9135, z),
        _y,
        const [(0, .032), (.005, .032), (.008, .026)],
        _soot,
        _steel,
        sides: 12,
        first: false,
      );
      // (The grate: a square of iron on four feet, a finger from each
      // side in over the flame.)
      const g = .112, y = .925, t = .0055;
      void bar(double ax, double az, double bx, double bz, [double lift = 0]) {
        final a = _v(x + ax, y + lift, z + az),
            b = _v(x + bx, y + lift, z + bz);
        final d = (b - a).normalized() * t;
        r.pipe([a - d, b + d], t * 1.4, _stoveIron, _steel, sides: 4);
      }

      bar(-g, -g, g, -g);
      bar(-g, g, g, g);
      bar(-g, -g + t * 2.1, -g, g - t * 2.1);
      bar(g, -g + t * 2.1, g, g - t * 2.1);
      for (final (dx, dz) in const [
        (1.0, 0.0),
        (-1.0, 0.0),
        (0.0, 1.0),
        (0.0, -1.0),
      ]) {
        bar(dx * .032, dz * .032, dx * (g - t * 2.1), dz * (g - t * 2.1), .003);
      }
      for (final sx in [-1.0, 1.0]) {
        for (final sz in [-1.0, 1.0]) {
          r.block(
            x + sx * g - t,
            .8965,
            z + sz * g - t,
            x + sx * g + t,
            y - t - .0005,
            z + sz * g + t,
            _stoveIron,
            _steel,
            r: 0,
            but: {'y+', 'y-'},
          );
        }
      }
    }
  }
  // (The back: a rounded shoulder, the clock in it.)
  r.loft(
    [
      for (final (z, i) in const [
        (z0, .01),
        (z0 + .012, .0),
        (z0 + .046, .0),
        (z0 + .058, .01),
      ])
        roundedZ(0, 1.0, z, .76 - i * 2, .222 - i * 2, .035 - i * .5, cut: 2),
    ],
    _stoveBody,
    _enamel,
    first: true,
    last: true,
  );
  const cz = z0 + .058;
  r.turned(
    _v(0, 1.0, cz + .002),
    _z,
    const [(0, .064), (.01, .064), (.014, .058), (.012, .054)],
    _bright,
    _chrome,
    sides: 16,
    first: false,
    last: false,
  );
  final face = ring(_v(0, 1.0, cz + .014), _z, .054, 16);
  final mid = _v(0, 1.0, cz + .014);
  (double, double) uv(Vector3 p) => (p.x / .11 + .5, .5 - (p.y - 1.0) / .11);
  for (var j = 0; j < 16; j++) {
    final a = face[j], b = face[(j + 1) % 16];
    r.tri(mid, a, b, 0xFFFFFFFF, 're_clock', uv(mid), uv(a), uv(b));
  }
}

/// A chrome bar handle from [x0] to [x1] at height [y], off a face at
/// [z].
void _handle(RealKit r, double x0, double x1, double y, double z) {
  for (final x in [x0, x1]) {
    r.turned(
      _v(x, y, z + .002),
      _z,
      const [(0, .013), (.004, .011), (.02, .0085)],
      _bright,
      _chrome,
      sides: 8,
      first: false,
      last: false,
    );
  }
  r.pipe(
    [_v(x0 - .022, y, z + .032), _v(x1 + .022, y, z + .032)],
    .0095,
    _bright,
    _chrome,
    sides: 8,
  );
}

// ---------------------------------------------------------- the fridge

const _fridgeBody = 0xFFD4CDBB, _fridgeIn = 0xFFAFAFA2;

/// A round-shouldered fridge of the 1950s: one heavy door with a latch,
/// its foot rusted, wire shelves in a stained inside.
void _fridge(RealKit r) {
  const w = .74, zb = -.35, zm = .2, top = 1.56;
  for (final x in [-.29, .29]) {
    for (final z in [-.27, .14]) {
      r.turned(
        _v(x, 0, z),
        _y,
        const [(0, .022), (.012, .022), (.014, .012), (.05, .012)],
        _soot,
        _steel,
        sides: 8,
        last: false,
      );
    }
  }
  // (The cabinet, front outline to back, and the hole its door shuts.)
  List<Vector3> outline(double z, double i, [double y0 = .05]) => roundedZ(
    0,
    (y0 + top) / 2,
    z,
    w - i * 2,
    top - y0 - i * 2,
    .13 - i * .6,
    cut: 4,
  );
  List<Vector3> mouth(double z) => roundedZ(0, .84, z, .6, 1.27, .06, cut: 4);
  r.loft(
    [
      outline(zb, .03),
      outline(zb + .03, 0),
      outline(-.08, 0),
      outline(zm - .01, 0),
      outline(zm, .01),
    ],
    _fridgeBody,
    _enamel,
    first: true,
  );
  r.loft([outline(zm, .01), mouth(zm)], _fridgeBody, _enamel);
  r.loft([mouth(zm), mouth(-.05), mouth(-.27)], _fridgeIn, _enamel);
  // (Its back wall, seen from the front.)
  final back = mouth(-.27), c = _v(0, .84, -.27);
  for (var j = 0; j < back.length; j++) {
    r.tri(c, back[j], back[(j + 1) % back.length], _fridgeIn, _enamel);
  }
  // (The ice box, and three wire shelves.)
  r.block(-.2, 1.19, -.262, .2, 1.4, .08, _bright, _steel, r: .012);
  r.pipe(
    [_v(-.05, 1.295, .087), _v(.05, 1.295, .087)],
    .005,
    _black,
    _plastic,
    sides: 6,
  );
  for (final y in [.44, .74, 1.02]) {
    for (final z in [-.255, .1]) {
      r.pipe(
        [_v(-.294, y, z), _v(.294, y, z)],
        .0045,
        _bright,
        _steel,
        sides: 4,
      );
    }
    for (var i = 0; i < 9; i++) {
      final x = -.264 + i * .066;
      r.pipe(
        [_v(x, y, -.249), _v(x, y, .094)],
        .0025,
        _bright,
        _steel,
        sides: 4,
      );
    }
  }
  // (The door: its rubber, its shell pressed outward.)
  r.k.movable(
    'door',
    Movable(_v(-.365, .8, zm + .012), axis: _y, angle: -1.75),
  );
  r.as('door', () {
    List<Vector3> d(double z, double i) =>
        roundedZ(0, .85, z, .74 - i * 2, 1.42 - i * 2, .13 - i * .7, cut: 4);
    r.loft(
      [d(zm + .003, .075), d(zm + .003, .03), d(zm + .014, .028)],
      _soot,
      _rubber,
    );
    // (Its liner, pressed in between the shelves' ends and the rubber.)
    r.loft(
      [
        roundedZ(0, .84, zm - .034, .52, 1.17, .05, cut: 4),
        roundedZ(0, .84, zm - .028, .55, 1.2, .055, cut: 4),
        d(zm + .003, .075),
      ],
      _fridgeIn,
      _enamel,
      first: true,
    );
    r.loft(
      [
        d(zm + .0145, .045),
        d(zm + .0145, .004),
        d(zm + .05, 0),
        d(zm + .078, .012),
        d(zm + .094, .05),
        d(zm + .1, .13),
      ],
      _fridgeBody,
      _enamel,
      last: true,
    );
    // (The latch: a plate, a long lever on it.)
    const z = zm + .096;
    r.loft(
      [
        roundedZ(.262, .93, z + .001, .05, .13, .02, cut: 2),
        roundedZ(.262, .93, z + .012, .044, .124, .018, cut: 2),
      ],
      _bright,
      _chrome,
      last: true,
    );
    r.loft(
      [
        for (final (y, h, d, zz) in const [
          (1.0, .012, .008, z + .024),
          (.975, .017, .012, z + .028),
          (.89, .015, .011, z + .036),
          (.8, .011, .008, z + .04),
          (.775, .006, .005, z + .038),
        ].reversed)
          [
            _v(.262 - h, y, zz + d),
            _v(.262 + h, y, zz + d),
            _v(.262 + h, y, zz - d),
            _v(.262 - h, y, zz - d),
          ],
      ],
      _bright,
      _chrome,
      first: true,
      last: true,
    );
    // (Hinges.)
    for (final y in [.3, 1.4]) {
      r.turned(
        _v(-.383, y - .04, zm + .02),
        _y,
        const [(0, .008), (.004, .0105), (.076, .0105), (.08, .008)],
        _bright,
        _chrome,
        sides: 8,
      );
    }
  });
}

// ------------------------------------------------------------- the bed

const _bedIron = 0xFF4A463F, _bedWool = 0xFF6E5648, _bedSheet = 0xFFC9C0AC;
const _bedTick = 0xFFB9B09A;

/// An iron bed: tube ends with spindles and knobs, a sagging striped
/// mattress, a slept-in pillow, a wool blanket hanging over the sides.
void _bed(RealKit r) {
  void end(double z, double tall) {
    for (final s in [-1.0, 1.0]) {
      final x = s * .68;
      r.turned(
        _v(x, 0, z),
        _y,
        [
          (0, .022),
          (.03, .019),
          (tall - .06, .019),
          (tall - .055, .026),
          (tall - .045, .026),
          (tall - .04, .014),
          (tall - .028, .026),
          (tall - .012, .028),
          (tall, .012),
        ],
        _bedIron,
        _paint,
        sides: 8,
      );
    }
    // (The top rail bows up; the spindles stand between it and the low
    // rail.)
    double bow(double x) => tall - .1 + .07 * (1 - x * x / (.66 * .66));
    r.pipe(
      [
        for (var i = 0; i <= 8; i++)
          _v(-.658 + i * .1645, bow(-.658 + i * .1645), z),
      ],
      .013,
      _bedIron,
      _paint,
      sides: 6,
      ends: false,
    );
    r.pipe(
      [_v(-.658, .34, z), _v(0, .34, z), _v(.658, .34, z)],
      .013,
      _bedIron,
      _paint,
      sides: 6,
      ends: false,
    );
    for (var i = 1; i < 8; i++) {
      final x = -.658 + i * .1645;
      final t = bow(x) - .0155;
      r.pipe(
        [_v(x, .3555, z), _v(x, t, z)],
        .0065,
        _bedIron,
        _paint,
        sides: 5,
        ends: false,
      );
      if (i == 4 && tall > 1) continue;
      final m = (.3555 + t) / 2;
      r.turned(
        _v(x, m - .014, z),
        _y,
        const [(0, .008), (.006, .016), (.022, .016), (.028, .008)],
        _bedIron,
        _paint,
        sides: 6,
      );
    }
  }

  end(-.955, 1.14);
  end(.955, .8);
  // (The side rails, and the slats' dark underside.)
  for (final s in [-1.0, 1.0]) {
    r.block(
      s * .64 - .014,
      .285,
      -.93,
      s * .64 + .014,
      .335,
      .93,
      _bedIron,
      _paint,
      r: .004,
      cell: .62,
    );
  }
  r.quad(
    _v(-.62, .33, -.92),
    _v(.62, .33, -.92),
    _v(.62, .33, .92),
    _v(-.62, .33, .92),
    _soot,
    _cloth,
  );
  // (The mattress: hollows where people lay.)
  double hollow(double u, double v) =>
      .03 *
          math.exp(-math.pow((u - .36) * 3, 2) - math.pow((v + .1) * 1.6, 2)) +
      .018 *
          math.exp(-math.pow((u + .4) * 3, 2) - math.pow((v + .05) * 1.8, 2));
  const mh = .19, my = .435;
  r.stuffed(
    0,
    my,
    0,
    1.33,
    mh,
    1.86,
    _bedTick,
    're_ticking',
    r: .05,
    puff: .012,
    cut: 3,
    dent: hollow,
  );
  // (How high its top is there, a little over.)
  double top(double x, double z) {
    final u = x / .665, t = z / .93;
    final flat = my + mh / 2 + .012 * (1 - u * u) * (1 - t * t);
    return flat - hollow(u, t);
  }

  // (The sheet's fold, then the blanket: over the top and down both
  // sides.)
  void over(
    double z0,
    double z1,
    double off,
    double hang,
    int nz,
    int c,
    String tex,
    int seed,
    double fall,
    double across,
  ) {
    // (Across: down the left side, over, down the right.)
    const flat = [-.6, -.3, 0.0, .3, .6];
    final path = <(double, double)>[
      (-(.675 + off), hang),
      (-(.672 + off), hang * .5),
      (-(.655 + off), .0),
      for (final x in flat) (x, 1),
      (.655 + off, .0),
      (.672 + off, hang * .5),
      (.675 + off, hang),
    ];
    r.sheet(
      path.length - 1,
      nz,
      (i, j) {
        final (x, down) = path[i];
        final z = z1 + (z0 - z1) * j / nz;
        final n = wrinkle(i * .9 + z * 2.1, z * 5.3, seed);
        if (down == 1) {
          // (Up out of the hollows, in soft ridges.)
          return _v(x, top(x, z) + off + .015 + .016 * (1 + n), z + .012 * n);
        }
        final s = x.sign;
        final drop = -down / (hang == 0 ? 1 : hang.abs());
        final y = .488 + off + down * fall + (down == 0 ? 0 : .02 * n);
        return _v(x + s * (.004 + .02 * drop.abs() * (1 + n)), y, z + .012 * n);
      },
      c,
      tex,
      across: across,
      along: (z1 - z0) / 1.0,
    );
  }

  over(-.42, .9, .01, -.2, 9, _bedWool, 're_wool', 3, 1, 1.7);
  over(-.56, -.4, .034, -.13, 2, _bedSheet, _cloth, 9, 1, 4);
  // (The pillow, a head's hollow in it, pushed a little askew.)
  double head(double u, double v) => .05 * math.exp(-(u * u * 5 + v * v * 4));
  r.stuffed(
    .3,
    .612,
    -.762,
    .6,
    .13,
    .36,
    _bedSheet,
    _cloth,
    r: .06,
    puff: .02,
    cut: 3,
    dent: head,
    turn: Matrix4.rotationY(.1),
  );
  r.stuffed(
    -.33,
    .612,
    -.762,
    .58,
    .13,
    .36,
    _bedSheet,
    _cloth,
    r: .06,
    puff: .025,
    cut: 2,
    turn: Matrix4.rotationY(-.06),
  );
}

// ------------------------------------------------- the sewing machine

const _sewTop = 0xFF6A4A32, _sewIron = 0xFF2A2927, _sewBody = 0xFF201F1E;
const _sewCloth = 0xFF7C4A44;

/// A treadle sewing machine on its table: the sewer sits at its front
/// (+z), the wheel at their right; cloth under the needle.
void _sewing(RealKit r) {
  const top = .745;
  r.block(-.46, top - .028, -.21, .46, top, .21, _sewTop, _wood, r: .007);
  // (A shallow drawer box under each end.)
  for (final s in [-1.0, 1.0]) {
    final x0 = s < 0 ? -.44 : .27, x1 = s < 0 ? -.27 : .44;
    r.block(
      x0,
      top - .15,
      -.17,
      x1,
      top - .0285,
      .185,
      _sewTop,
      _wood,
      r: .005,
      but: {'y+'},
    );
    r.turned(
      _v((x0 + x1) / 2, top - .09, .185),
      _z,
      const [(0, .006), (.012, .012), (.02, .008)],
      _bright,
      _chrome,
      sides: 8,
      first: false,
    );
  }
  // (The iron legs: two crossed frames, a bar and the treadle between.)
  for (final s in [-1.0, 1.0]) {
    final x = s * .355;
    for (final z in [-1.0, 1.0]) {
      r.pipe(
        [
          _v(x, .012, z * .2),
          _v(x, .06, z * .17),
          _v(x, .3, z * .045),
          _v(x, .5, z * .09),
          _v(x, top - .151, z * .14),
        ],
        .011,
        _sewIron,
        _paint,
        sides: 6,
      );
    }
    r.pipe(
      [_v(x, .3, -.036), _v(x, .3, .036)],
      .009,
      _sewIron,
      _paint,
      sides: 6,
      ends: false,
    );
    r.pipe(
      [_v(x, .055, -.161), _v(x, .055, .161)],
      .008,
      _sewIron,
      _paint,
      sides: 6,
      ends: false,
    );
  }
  r.pipe(
    [_v(-.345, .3, 0), _v(.345, .3, 0)],
    .009,
    _sewIron,
    _paint,
    sides: 6,
    ends: false,
  );
  r.block(-.15, .1, -.1, .15, .112, .12, _sewIron, _paint, r: .004);
  for (final s in [-1.0, 1.0]) {
    r.pipe(
      [_v(s * .1505, .106, 0), _v(s * .346, .058, 0)],
      .006,
      _sewIron,
      _paint,
      sides: 5,
      ends: false,
    );
  }
  // (The machine: its bed, the pillar at the sewer's right, the arm
  // along to the needle's head.)
  List<Vector3> cut(double x, double y, double h, double d) => [
    for (final p in roundedZ(0, y, 0, d, h, math.min(d, h) * .3, cut: 2))
      _v(x, p.y, -p.x - .03),
  ];
  r.block(
    -.2,
    top + .001,
    -.12,
    .2,
    top + .042,
    .06,
    _sewBody,
    _enamel,
    r: .012,
  );
  r.loft(
    [
      cut(-.196, .982, .05, .05),
      cut(-.186, .972, .084, .07),
      cut(-.13, .972, .084, .072),
      cut(-.11, .985, .056, .056),
      cut(.02, .985, .062, .06),
      cut(.1, .965, .1, .075),
      cut(.18, .955, .115, .08),
      cut(.195, .955, .09, .064),
    ],
    _sewBody,
    _enamel,
    first: true,
    last: true,
  );
  r.loft(
    [
      for (final (y, w, d) in const [
        (.788, .1, .1),
        (.81, .078, .078),
        (.86, .07, .07),
        (.899, .076, .072),
      ])
        [
          for (final p in roundedZ(0, 0, 0, w, d, .02, cut: 2))
            _v(.14 + p.x, y, -.03 - p.y),
        ],
    ],
    _sewBody,
    _enamel,
  );
  // (Needle bar, foot, plate, the bright face plate, the hand wheel, a
  // reel of thread, the tension dial.)
  r.turned(
    _v(-.158, .829, -.03),
    _y,
    const [(0, .004), (.02, .009), (.1, .009)],
    _bright,
    _chrome,
    sides: 6,
    last: false,
  );
  r.block(
    -.17,
    top + .0535,
    -.045,
    -.146,
    top + .0585,
    -.005,
    _bright,
    _chrome,
    r: .002,
  );
  r.pipe(
    [_v(-.158, top + .059, -.03), _v(-.158, .828, -.03)],
    .0025,
    _bright,
    _steel,
    sides: 4,
    ends: false,
  );
  r.turned(
    _v(.1955, .955, -.03),
    _x,
    const [(0, .02), (.012, .05), (.018, .058), (.032, .058), (.038, .05)],
    _bright,
    _chrome,
    sides: 14,
    first: false,
  );
  r.turned(
    _v(.06, 1.0215, -.03),
    _y,
    const [(0, .004), (.003, .016), (.006, .016), (.007, .012), (.034, .012)],
    0xFFB9A98A,
    _cloth,
    sides: 8,
    first: false,
  );
  r.turned(
    _v(-.156, .972, .0065),
    _z,
    const [(0, .016), (.006, .016), (.012, .009)],
    _bright,
    _chrome,
    sides: 10,
    first: false,
  );
  // (The cloth being sewn: over the bed, bunched to the left, hanging
  // off the front.)
  r.sheet(
    9,
    7,
    (i, j) {
      final u = i / 9, v = j / 7;
      final x = -.44 + .54 * u;
      final z = .222 - .3 * v;
      final n = wrinkle(u * 7, v * 6, 5);
      final onBed = ((x + .235) / .035).clamp(0.0, 1.0);
      final bed = ((.075 - z) / .02).clamp(0.0, 1.0) * onBed;
      if (j == 0) return _v(x + .01 * n, top - .1 + .03 * n, .236 + .006 * n);
      if (j == 1) return _v(x, top + .003, .22);
      return _v(x, top + .007 + bed * .043 + (1 - bed) * .012 * (1 + n), z);
    },
    _sewCloth,
    _cloth,
    across: 1.2,
    along: 1,
  );
}

// ----------------------------------------------------- a wooden chair

const _chairWood = 0xFF6E4F36;

/// A plain kitchen chair: turned legs, a dished seat, spindles under a
/// curved top rail.
void _chair(RealKit r) {
  const seat = .45;
  r.loft(
    [
      for (final (y, i) in const [
        (seat - .032, .02),
        (seat - .022, 0.0),
        (seat - .006, 0.0),
        (seat, .01),
      ])
        [
          for (final p in roundedZ(
            0,
            0,
            0,
            .41 - 2 * i,
            .4 - 2 * i,
            .05,
            cut: 2,
          ))
            _v(p.x, y, .015 - p.y),
        ],
    ],
    _chairWood,
    _wood,
    first: true,
    last: true,
  );
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      final foot = _v(sx * .19, 0, .015 + sz * .185);
      final head = _v(sx * .15, seat - .0325, .015 + sz * .14);
      final way = head - foot, l = way.length;
      r.turned(
        foot,
        way.normalized(),
        [
          (0, .011),
          (l * .3, .016),
          (l * .34, .011),
          (l * .38, .017),
          (l * .75, .018),
          (l, .013),
        ],
        _chairWood,
        _wood,
        sides: 7,
      );
    }
  }
  // (Stretchers.)
  for (final sz in [-1.0, 1.0]) {
    r.pipe(
      [_v(-.157, .165, .015 + sz * .167), _v(.157, .165, .015 + sz * .167)],
      .008,
      _chairWood,
      _wood,
      sides: 6,
      ends: false,
    );
  }
  // (The back.)
  Vector3 rail(double x) => _v(x, .855 - .03 * x * x / .04, -.235 + x * x);
  r.loft(
    [
      for (var i = 0; i <= 6; i++)
        () {
          final x = -.205 + i * .41 / 6;
          final c = rail(x);
          final h = i == 0 || i == 6 ? .024 : .036;
          return [
            _v(x, c.y - h, c.z + .009),
            _v(x, c.y - h, c.z - .009),
            _v(x, c.y + h, c.z - .013),
            _v(x, c.y + h, c.z + .005),
          ];
        }(),
    ],
    _chairWood,
    _wood,
    first: true,
    last: true,
  );
  for (var i = 0; i < 5; i++) {
    final x = -.16 + i * .08;
    final thick = i == 0 || i == 4 ? .011 : .0065;
    r.pipe(
      [_v(x * .95, seat + .001, -.155), _v(x, rail(x).y - .037, rail(x).z)],
      thick,
      _chairWood,
      _wood,
      sides: 6,
      ends: false,
    );
  }
}

// ------------------------------------------------------ a table lamp

const _lampBase = 0xFF7D8A84, _lampShade = 0xFFC9B48C;

/// A table lamp: a glazed bellied base on a wooden foot, a pleated
/// cloth shade over its bulb.
void _tableLamp(RealKit r) {
  r.turned(
    Vector3.zero(),
    _y,
    const [(0, .068), (.012, .07), (.018, .058)],
    _chairWood,
    _wood,
    sides: 14,
  );
  r.turned(
    _v(0, .0185, 0),
    _y,
    const [
      (0, .038),
      (.02, .058),
      (.06, .076),
      (.1, .07),
      (.14, .042),
      (.165, .024),
      (.175, .028),
      (.18, .012),
    ],
    _lampBase,
    _enamel,
    sides: 14,
  );
  r.turned(
    _v(0, .199, 0),
    _y,
    const [(0, .0085), (.06, .0085)],
    _bright,
    _chrome,
    sides: 7,
  );
  // (The shade, outside and in; its wire's cross at the top.)
  const lo = .235, hi = .43, rl = .148, rh = .088;
  for (final (glow, group) in [(false, 'body'), (true, 'glow')]) {
    r.as(
      group,
      () {
        r.turned(
          _v(0, lo, 0),
          _y,
          const [
            (0, rl),
            (.008, rl + .001),
            ((hi - lo) / 2, (rl + rh) / 2),
            (hi - lo - .008, rh + .001),
            (hi - lo, rh),
          ],
          glow ? 0xFFFFE2AC : _lampShade,
          _cloth,
          sides: 18,
          first: false,
          last: false,
        );
        r.loft(
          [ring(_v(0, hi, 0), _y, rh, 18), ring(_v(0, lo, 0), _y, rl, 18)],
          glow ? 0xFFFFF0CC : _lampShade,
          _cloth,
        );
      },
      lit: glow,
      states: glow ? {'on'} : {'off', 'broken'},
    );
  }
}

/// The realistic things of a house.
final realHomeObjects = <RoomObjectType>[
  RoomObjectType(
    'reTubeTv',
    'Old tube TV',
    'Electronics',
    2,
    1,
    0.51,
    realShape(_tv),
    small: true,
    tags: const RoomTags(
      light: LightTag(-0.066, 0.25, 0.3, colour: 0xFFB4C8DC, range: 2.8),
      stateList: ['off', 'on', 'static'],
    ),
    style: ObjectStyle.realistic,
    versionOf: 'tv',
  ),
  RoomObjectType(
    'reStove',
    'Old gas stove',
    'Kitchen',
    2,
    2,
    1.11,
    realShape(_stove),
    tags: const RoomTags(surfaceTop: 0.934, container: 'oven'),
    style: ObjectStyle.realistic,
    versionOf: 'ktRange',
  ),
  RoomObjectType(
    'reFridge',
    'Old fridge',
    'Kitchen',
    2,
    2,
    1.56,
    realShape(_fridge),
    tags: const RoomTags(container: 'door'),
    style: ObjectStyle.realistic,
    versionOf: 'ktFridge',
  ),
  RoomObjectType(
    'reBed',
    'Iron bed',
    'Furniture',
    3,
    4,
    1.14,
    realShape(_bed),
    tags: const RoomTags(seats: [SeatSpot(0, 0.55, 0.8)]),
    style: ObjectStyle.realistic,
    versionOf: 'bed',
  ),
  RoomObjectType(
    'reSewing',
    'Sewing machine table',
    'Furniture',
    2,
    1,
    1.06,
    realShape(_sewing),
    style: ObjectStyle.realistic,
  ),
  RoomObjectType(
    'reChair',
    'Wooden chair',
    'Seats',
    1,
    1,
    0.9,
    realShape(_chair),
    tags: const RoomTags(seats: [SeatSpot(0, 0.45, 0.03)]),
    style: ObjectStyle.realistic,
    versionOf: 'chair',
  ),
  RoomObjectType(
    'reTableLamp',
    'Old table lamp',
    'Lights',
    1,
    1,
    0.43,
    realShape(_tableLamp),
    small: true,
    tags: const RoomTags(light: LightTag(0, 0.34, 0, range: 3)),
    style: ObjectStyle.realistic,
    versionOf: 'tableLamp',
  ),
];

/// Their colour slots.
const realHomeSlots = <String, List<ColourSlot>>{
  'reTubeTv': [
    ColourSlot('body', [_tvCase]),
    ColourSlot('trim', [_tvFace]),
    ColourSlot('metal', [_tvTrim]),
  ],
  'reStove': [
    ColourSlot('body', [_stoveBody]),
    ColourSlot('trim', [_stoveKnob]),
  ],
  'reFridge': [
    ColourSlot('body', [_fridgeBody]),
    ColourSlot('trim', [_fridgeIn]),
  ],
  'reBed': [
    ColourSlot('body', [_bedIron]),
    ColourSlot('trim', [_bedSheet]),
    ColourSlot('accent', [_bedTick]),
    ColourSlot('fabric', [_bedWool]),
  ],
  'reSewing': [
    ColourSlot('body', [_sewTop]),
    ColourSlot('trim', [_sewBody]),
    ColourSlot('metal', [_sewIron]),
    ColourSlot('fabric', [_sewCloth]),
  ],
  'reChair': [
    ColourSlot('body', [_chairWood]),
  ],
  'reTableLamp': [
    ColourSlot('body', [_lampBase]),
    ColourSlot('trim', [_chairWood]),
    ColourSlot('fabric', [_lampShade]),
  ],
};

RoomColourway _way(String id, String label, Map<String, int> c) =>
    RoomColourway(id, label, colours: c);

/// Their colourways, as such things really came.
final realHomeColourways = <String, List<RoomColourway>>{
  'reTubeTv': [
    _way('blackPlastic', 'Black and silver', {
      'body': 0xFF34322F,
      'trim': 0xFF22211F,
      'metal': 0xFF9C9A94,
    }),
    _way('paleOak', 'Pale oak', {
      'body': 0xFF9A7A54,
      'trim': 0xFF4A4038,
      'metal': 0xFFB09A6C,
    }),
    _way('fadedRed', 'Faded red', {
      'body': 0xFF6A3C34,
      'trim': 0xFF2C2826,
      'metal': 0xFFB4AC9C,
    }),
  ],
  'reStove': [
    _way('avocado', 'Avocado', {'body': 0xFF6C6C4C, 'trim': 0xFF2E2B27}),
    _way('harvestGold', 'Harvest gold', {
      'body': 0xFF9C8250,
      'trim': 0xFF3E3228,
    }),
    _way('paleMint', 'Pale mint', {'body': 0xFF9CAA9C, 'trim': 0xFFC9C2B0}),
    _way('charcoal', 'Charcoal', {'body': 0xFF4C4B49, 'trim': 0xFFB6B0A4}),
  ],
  'reFridge': [
    _way('avocado', 'Avocado', {'body': 0xFF6C6C4C, 'trim': 0xFFB4B3A2}),
    _way('harvestGold', 'Harvest gold', {
      'body': 0xFF9C8250,
      'trim': 0xFFB9B4A0,
    }),
    _way('paleMint', 'Pale mint', {'body': 0xFF9CAA9C, 'trim': 0xFFB6BBB0}),
    _way('powderBlue', 'Powder blue', {'body': 0xFF87949B, 'trim': 0xFFB0B4B2}),
  ],
  'reBed': [
    _way('whiteIron', 'White iron, green wool', {
      'body': 0xFFBDB6A6,
      'trim': 0xFFD2CCBC,
      'accent': 0xFFA9AEB0,
      'fabric': 0xFF545A48,
    }),
    _way('hospital', 'Hospital grey', {
      'body': 0xFF9AA09C,
      'trim': 0xFFCFD0C8,
      'accent': 0xFFB4B4AC,
      'fabric': 0xFF6C7884,
    }),
    _way('oxblood', 'Oxblood wool', {
      'body': 0xFF3A3634,
      'trim': 0xFFC4B69C,
      'accent': 0xFFB5A588,
      'fabric': 0xFF5E3A35,
    }),
  ],
  'reSewing': [
    _way('darkOak', 'Dark oak, grey cloth', {
      'body': 0xFF4A382A,
      'trim': 0xFF201F1E,
      'metal': 0xFF3A3835,
      'fabric': 0xFF7E8078,
    }),
    _way('greenMachine', 'Green machine', {
      'body': 0xFF7A5C40,
      'trim': 0xFF54665A,
      'metal': 0xFF2A2927,
      'fabric': 0xFFBDB299,
    }),
    _way('paleMachine', 'Cream machine, blue cloth', {
      'body': 0xFF8A6E50,
      'trim': 0xFFB9AF98,
      'metal': 0xFF33322F,
      'fabric': 0xFF55636E,
    }),
  ],
  'reChair': [
    _way('darkOak', 'Dark oak', {'body': 0xFF46352A}),
    _way('pine', 'Pine', {'body': 0xFF9A7A54}),
    _way('oldGreen', 'Old green paint', {'body': 0xFF66705C}),
  ],
  'reTableLamp': [
    _way('brown', 'Brown glaze', {
      'body': 0xFF5E4434,
      'trim': 0xFF3E2E24,
      'fabric': 0xFFC0AC88,
    }),
    _way('cream', 'Cream, green shade', {
      'body': 0xFFC2B79C,
      'trim': 0xFF6E4F36,
      'fabric': 0xFF7F8468,
    }),
    _way('blackRed', 'Black, faded red shade', {
      'body': 0xFF302E2C,
      'trim': 0xFF241E1A,
      'fabric': 0xFF8E5A4C,
    }),
  ],
};
