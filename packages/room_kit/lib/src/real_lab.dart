/// A laboratory's things in the realistic style ([realLabObjects]),
/// beside the cartoon ones: an old private lab, steel and enamel, used
/// for years. Built like the house's (real_home.dart): real sizes,
/// [RealKit], pictures in real_art.dart, with their colour slots and
/// calm colourways ([realLabSlots], [realLabColourways]).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart' show ColourSlot, RoomColourway;
import 'real_kit.dart';

const _paint = 'rl_paintedMetal', _steel = 'rl_steel';
const _chrome = 'rl_cleanMetal', _plastic = 'rl_plastic', _rubber = 'rl_rubber';
const _enamel = 'rl_enamel', _wood = 'rl_wood', _straw = 're_straw';

const _black = 0xFF262422, _soot = 0xFF191716, _bright = 0xFFC2BEB6;

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);
final _x = _v(1, 0, 0), _y = _v(0, 1, 0), _z = _v(0, 0, 1);

/// Round picture [tex] facing +z, [radius] wide round [c].
void _disc(
  RealKit r,
  Vector3 c,
  double radius,
  String tex, {
  int colour = 0xFFFFFFFF,
  int sides = 14,
}) {
  for (var i = 0; i < sides; i++) {
    final a = 2 * math.pi * i / sides, b = 2 * math.pi * (i + 1) / sides;
    r.tri(
      c,
      c + _v(math.cos(a), math.sin(a), 0) * radius,
      c + _v(math.cos(b), math.sin(b), 0) * radius,
      colour,
      tex,
      (.5, .5),
      (.5 + math.cos(a) / 2, .5 - math.sin(a) / 2),
      (.5 + math.cos(b) / 2, .5 - math.sin(b) / 2),
    );
  }
}

/// A dial on a panel facing +z at [c]: its rim and face.
void _dial(RealKit r, Vector3 c, double radius) {
  r.turned(
    c,
    _z,
    [
      (0, radius * 1.12),
      (.012, radius * 1.12),
      (.014, radius * 1.02),
      (.008, radius),
    ],
    _black,
    _plastic,
    sides: 14,
    first: false,
    last: false,
  );
  _disc(r, c + _z * .008, radius, 're_dial');
}

/// A knob on a panel, along [axis].
void _knob(
  RealKit r,
  Vector3 at,
  double radius, {
  int colour = _black,
  Vector3? axis,
}) => r.turned(
  at,
  axis ?? _z,
  [(0, radius), (radius * .9, radius * .9), (radius, radius * .7)],
  colour,
  _plastic,
  sides: 7,
  first: false,
);

/// A hand wheel round [c], its axle along +z.
void _wheel(RealKit r, Vector3 c, double radius, int colour) {
  r.pipe(
    [
      for (var i = 0; i <= 12; i++)
        c +
            _v(math.cos(i * math.pi / 6), math.sin(i * math.pi / 6), 0) *
                radius,
    ],
    radius * .13,
    colour,
    _paint,
    sides: 5,
    ends: false,
  );
  for (var i = 0; i < 3; i++) {
    final a = i * math.pi * 2 / 3 + .4;
    r.pipe(
      [
        c + _z * .002 * i.toDouble(),
        c + _v(math.cos(a), math.sin(a), 0) * radius,
      ],
      radius * .08,
      colour,
      _paint,
      sides: 4,
      ends: false,
    );
  }
}

/// A straight wire.
void _wire(RealKit r, Vector3 a, Vector3 b, [double thick = .0021]) =>
    r.pipe([a, b], thick, _bright, _steel, sides: 4, ends: false);

// ------------------------------------------------------------- the tank

const _tankSteel = 0xFF6F7672, _tankRim = 0xFF9A978C;
const _tankGlass = 0xFFC6D2CC, _tankWater = 0xFFA9BC8E;
const _tankLight = 0xFFC4DC9C, _tankDark = 0xFF39402F;

/// How high the tank's floor is: what stands in it stands here.
const _tankFloor = .452;

/// An upright glass tank big enough for a person, in a steel foot and
/// cap, full of cloudy water, lit from a panel behind whatever is in it.
void _tank(RealKit r) {
  r.turned(
    Vector3.zero(),
    _y,
    const [
      (0, .42),
      (.012, .43),
      (.05, .43),
      (.06, .4),
      (.36, .4),
      (.372, .432),
      (.44, .432),
      (.45, .422),
      (.45, .385),
      (_tankFloor, .34),
    ],
    _tankSteel,
    _paint,
    sides: 24,
    first: false,
  );
  // (The clamp rings, bolted, and the rods between foot and cap.)
  for (final y in [.449, 1.861]) {
    r.turned(
      _v(0, y, 0),
      _y,
      const [(0, .412), (.03, .412), (.034, .406), (.034, .378)],
      _tankRim,
      _steel,
      sides: 24,
      first: false,
      last: false,
    );
  }
  for (var i = 0; i < 4; i++) {
    final a = math.pi / 4 + i * math.pi / 2;
    final at = _v(math.cos(a) * .398, 0, math.sin(a) * .398);
    r.pipe(
      [at + _y * .46, at + _y * 1.885],
      .011,
      _tankRim,
      _steel,
      sides: 6,
      ends: false,
    );
  }
  // (The cap, its lid and its lifting eye.)
  r.turned(
    _v(0, 1.88, 0),
    _y,
    const [
      (0, .38),
      (0, .432),
      (.07, .432),
      (.082, .42),
      (.09, .36),
      (.16, .33),
      (.2, .25),
      (.215, .12),
    ],
    _tankSteel,
    _paint,
    sides: 24,
  );
  r.turned(
    _v(.08, 2.09, .02),
    _y,
    const [(0, .05), (.05, .05), (.055, .062), (.075, .062), (.08, .05)],
    _tankRim,
    _steel,
    sides: 10,
    first: false,
  );
  // (The pipe over the back and down into the foot; a thinner one.)
  for (final (x, thick, y) in const [(-.13, .03, 2.25), (.13, .018, 2.18)]) {
    r.pipe(
      [
        _v(x, 2.02, -.08),
        _v(x, y - .05, -.08),
        _v(x, y, -.14),
        _v(x, y, -.4),
        _v(x, y - .06, -.455),
        _v(x, .28, -.455),
        _v(x, .22, -.43),
        _v(x, .2, -.36),
      ],
      thick,
      x < 0 ? _tankSteel : _tankRim,
      x < 0 ? _paint : _steel,
      sides: 8,
      ends: false,
    );
  }
  // (The panel behind: its back, its face dark or lit.)
  Vector3 round(double a, double y, double at) =>
      _v(math.sin(a) * at, y, -math.cos(a) * at);
  const n = 10, wide = 1.12, lo = .47, hi = 1.86;
  double turn(int i) => -wide + 2 * wide * i / n;
  for (var i = 0; i < n; i++) {
    r.quad(
      round(turn(i + 1), lo, .352),
      round(turn(i), lo, .352),
      round(turn(i), hi, .352),
      round(turn(i + 1), hi, .352),
      _tankSteel,
      _paint,
    );
  }
  for (final on in [true, false]) {
    r.as(
      on ? 'glow' : 'body',
      () {
        r.sheet(
          n,
          4,
          (i, j) => round(turn(i), lo + (hi - lo) * j / 4, .346),
          on ? _tankLight : _tankDark,
          're_tank_back',
          along: -1,
        );
      },
      lit: on,
      states: on ? {'on'} : {'off', 'broken'},
    );
  }
  // (The water and the glass.)
  r.as('clear', () {
    r.turned(
      _v(0, _tankFloor + .004, 0),
      _y,
      const [(0, .336), (1.3, .336)],
      _tankWater,
      _plastic,
      sides: 20,
      first: false,
    );
    r.turned(
      _v(0, .45, 0),
      _y,
      const [(0, .374), (1.43, .374)],
      _tankGlass,
      _plastic,
      sides: 24,
      first: false,
      last: false,
    );
  });
  // (On the foot: a dial, a hand wheel on its stub, a drain tap.)
  r.block(-.21, .12, .34, -.03, .31, .415, _tankSteel, _paint, r: .008);
  _dial(r, _v(-.12, .215, .415), .06);
  r.turned(
    _v(.13, .22, .36),
    _z,
    const [(0, .045), (.05, .045), (.052, .02), (.09, .02), (.092, .012)],
    _tankRim,
    _steel,
    sides: 10,
    first: false,
  );
  _wheel(r, _v(.13, .22, .455), .07, 0xFF7E3B2E);
}

// ------------------------------------------------- the instrument desk

const _deskSteel = 0xFF7C8279, _deskTop = 0xFF3F4440, _caseGrey = 0xFF8D8A7C;

/// An old steel desk with instruments on it: an oscilloscope, a double
/// meter, a brass-and-black microscope, a rack of tubes, papers.
void _desk(RealKit r) {
  const w = .78, z0 = -.36, z1 = .34, top = .76;
  // (Two pedestals of drawers on a plinth, the back, the top.)
  for (final s in [-1.0, 1.0]) {
    final a = s < 0 ? -w + .02 : .33, b = s < 0 ? -.33 : w - .02;
    r.block(
      a + .02,
      0,
      z0 + .04,
      b - .02,
      .06,
      z1 - .05,
      _soot,
      _steel,
      r: .003,
      but: {'y-', 'y+'},
    );
    r.block(
      a,
      .06,
      z0 + .02,
      b,
      .719,
      z1 - .03,
      _deskSteel,
      _paint,
      r: .006,
      but: {'y+', 'y-'},
      cell: .7,
    );
    for (final (y0, y1) in const [(.08, .37), (.38, .54), (.55, .7)]) {
      r.block(
        a + .012,
        y0,
        z1 - .0295,
        b - .012,
        y1,
        z1 - .012,
        _deskSteel,
        _paint,
        r: .005,
        but: {'z-'},
      );
      final m = (a + b) / 2, y = y1 - .05;
      r.pipe(
        [
          _v(m - .06, y, z1 - .013),
          _v(m - .055, y, z1 + .008),
          _v(m + .055, y, z1 + .008),
          _v(m + .06, y, z1 - .013),
        ],
        .005,
        _bright,
        _chrome,
        sides: 5,
        ends: false,
      );
    }
  }
  r.block(
    -.3305,
    .3,
    z0 + .03,
    .3305,
    .719,
    z0 + .045,
    _deskSteel,
    _paint,
    r: .002,
    but: {'x-', 'x+', 'y+'},
  );
  r.block(-w, .72, z0, w, top, z1, _deskTop, _rubber, r: .008, cell: .6);
  r.block(
    -w - .004,
    .728,
    z0 - .004,
    w + .004,
    .75,
    z1 + .004,
    _bright,
    _chrome,
    r: .003,
    but: {'y-', 'y+'},
  );

  // (The oscilloscope.)
  const sx0 = -.7, sx1 = -.36, sz = .06, sy = top + .012;
  for (final x in [sx0 + .04, sx1 - .04]) {
    for (final z in [-.26, .02]) {
      r.turned(
        _v(x, top, z),
        _y,
        const [(0, .012), (.013, .012)],
        _black,
        _rubber,
        sides: 6,
        first: false,
        last: false,
      );
    }
  }
  r.block(sx0, sy, -.3, sx1, sy + .27, sz, _caseGrey, _paint, r: .012);
  r.pipe(
    [
      _v(-.62, sy + .268, -.12),
      _v(-.61, sy + .31, -.12),
      _v(-.45, sy + .31, -.12),
      _v(-.44, sy + .268, -.12),
    ],
    .009,
    _black,
    _plastic,
    ends: false,
  );
  final eye = _v(-.59, sy + .16, sz);
  r.turned(
    eye,
    _z,
    const [(0, .088), (.02, .088), (.024, .08), (.004, .072)],
    _black,
    _plastic,
    sides: 16,
    first: false,
    last: false,
  );
  r.as(
    'glow',
    () => _disc(r, eye + _z * .005, .0725, 're_scope', sides: 16),
    lit: true,
    states: {'on'},
  );
  r.as(
    'body',
    () => _disc(r, eye + _z * .005, .0725, 're_scope_off', sides: 16),
    states: {'off', 'broken'},
  );
  for (var i = 0; i < 2; i++) {
    for (var j = 0; j < 4; j++) {
      _knob(
        r,
        _v(-.465 + i * .06, sy + .05 + j * .058, sz),
        j == 3 ? .016 : .012,
      );
    }
  }
  for (var i = 0; i < 3; i++) {
    _knob(r, _v(-.66 + i * .05, sy + .035, sz), .009, colour: _bright);
  }

  // (The double meter, sloped, its leads to the oscilloscope.)
  const mx0 = -.27, mx1 = .03;
  List<Vector3> side(double x) => [
    _v(x, top + .001, -.27),
    _v(x, top + .001, .03),
    _v(x, top + .05, .03),
    _v(x, top + .19, -.02),
    _v(x, top + .2, -.05),
    _v(x, top + .2, -.27),
  ];
  r.loft([side(mx1), side(mx0)], _soot, _plastic, first: true, last: true);
  final lean = Matrix4.rotationX(-math.atan2(.05, .14));
  final flat = RealKit(ShapeKit());
  flat.block(-.14, -.068, 0, .14, .068, .004, _bright, _chrome, r: .002);
  for (final x in [-.07, .07]) {
    _dial(flat, _v(x, .012, .004), .048);
  }
  for (var i = 0; i < 4; i++) {
    _knob(flat, _v(-.105 + i * .07, -.052, .004), .01);
  }
  r.put(
    flat,
    Matrix4.translation(_v((mx0 + mx1) / 2, top + .12, .0055)) * lean,
  );
  for (final (i, c) in const [(0, 0xFF6E2F28), (1, _black)]) {
    r.pipe(
      [
        _v(-.42 + i * .02, sy + .04, sz + .008),
        _v(-.41 + i * .02, top + .02, .1 + i * .02),
        _v(-.36, top + .0055, .16 + i * .03),
        _v(-.26, top + .0055, .14 + i * .035),
        _v(-.2 + i * .07, top + .0055, .09),
        _v(-.2 + i * .07, top + .03, .029),
      ],
      .0035,
      c,
      _rubber,
      sides: 4,
    );
  }

  // (The microscope.)
  const cx = .27;
  r.block(
    cx - .06,
    top + .001,
    -.2,
    cx + .06,
    top + .028,
    .0,
    _soot,
    _enamel,
    r: .01,
  );
  r.pipe(
    [
      _v(cx, top + .02, -.16),
      _v(cx, top + .12, -.175),
      _v(cx, top + .22, -.165),
      _v(cx, top + .28, -.12),
      _v(cx, top + .29, -.085),
    ],
    .016,
    _soot,
    _enamel,
    sides: 7,
  );
  r.block(
    cx - .05,
    top + .12,
    -.165,
    cx + .05,
    top + .13,
    -.03,
    _soot,
    _enamel,
    r: .003,
  );
  r.turned(
    _v(cx, top + .138, -.082),
    _v(0, 1, 0),
    const [
      (0, .006),
      (.02, .011),
      (.035, .011),
      (.036, .024),
      (.05, .024),
      (.052, .017),
      (.24, .017),
      (.241, .021),
      (.262, .021),
      (.263, .014),
    ],
    0xFF8E7440,
    _chrome,
    sides: 8,
  );
  for (final s in [-1.0, 1.0]) {
    r.turned(
      _v(cx + s * .014, top + .2, -.17),
      _x * s,
      const [(0, .006), (.018, .006), (.018, .019), (.032, .019)],
      0xFF8E7440,
      _chrome,
      sides: 9,
      first: false,
    );
  }

  // (The rack of tubes, some with something in them.)
  const rx = .44, rz = -.16;
  for (final y in [.001, .07]) {
    r.block(
      rx,
      top + y,
      rz - .03,
      rx + .27,
      top + y + .012,
      rz + .03,
      0xFF7D5C3C,
      _wood,
      r: .002,
    );
  }
  for (final x in [rx + .002, rx + .256]) {
    r.block(
      x,
      top + .013,
      rz - .028,
      x + .012,
      top + .0695,
      rz + .028,
      0xFF7D5C3C,
      _wood,
      r: .002,
      but: {'y-', 'y+'},
    );
  }
  const inside = [0xFF6E3A2C, 0, 0xFF6B7A42, 0xFF8B7B4C, 0, 0xFF5C6B66];
  for (var i = 0; i < 6; i++) {
    final at = _v(rx + .037 + i * .039, top + .014, rz);
    if (inside[i] != 0) {
      r.turned(
        at + _y * .003,
        _y,
        [(0, .006), (.004, .0088), (.075 + .02 * (i % 3), .0088)],
        inside[i],
        _plastic,
        sides: 5,
      );
    }
    r.as('clear', () {
      r.turned(
        at,
        _y,
        const [(0, .008), (.006, .0115), (.15, .0115)],
        _tankGlass,
        _plastic,
        sides: 6,
        last: false,
      );
    });
  }

  // (Papers under a pencil.)
  for (final (i, x, z, t) in const [(0, .28, .17, .12), (1, .32, .16, -.2)]) {
    final c = math.cos(t), s = math.sin(t);
    Vector3 at(double a, double b) =>
        _v(x + a * c - b * s, top + .002 + i * .003, z - a * s - b * c);
    r.picture(
      're_notes',
      at(-.105, -.145),
      at(.105, -.145),
      at(.105, .145),
      at(-.105, .145),
    );
  }
  r.pipe(
    [_v(.24, top + .009, .2), _v(.38, top + .009, .13)],
    .0035,
    0xFF8C6A2C,
    _wood,
    sides: 6,
  );
}

// --------------------------------------------------------- the generator

const _genPaint = 0xFF56614C, _genIron = 0xFF4A4844, _genTank = 0xFF7D6A3A;

/// A diesel generator on its skid: radiator, finned engine, round
/// dynamo, fuel tank overhead, exhaust, and a control box with a lamp.
void _generator(RealKit r) {
  // (The skid and the frame that carries the tank.)
  for (final z in [-.27, .27]) {
    r.block(
      -.7,
      0,
      z - .035,
      .7,
      .09,
      z + .035,
      _genIron,
      _steel,
      r: .006,
      cell: .75,
    );
  }
  for (final x in [-.42, .4]) {
    r.block(
      x - .04,
      .0905,
      -.29,
      x + .04,
      .14,
      .29,
      _genIron,
      _steel,
      r: .005,
      cell: .75,
    );
  }
  for (final x in [-.46, .5]) {
    r.pipe(
      [
        _v(x, .088, -.27),
        _v(x, .92, -.27),
        _v(x, .97, -.22),
        _v(x, .97, .22),
        _v(x, .92, .27),
        _v(x, .088, .27),
      ],
      .018,
      _genPaint,
      _paint,
      sides: 5,
      ends: false,
    );
  }
  // (The radiator: its shell, its core, bars across it.)
  r.block(-.68, .1, -.25, -.55, .84, .25, _genPaint, _paint, r: .02, cell: .75);
  r.turned(
    _v(-.615, .83, 0),
    _y,
    const [(0, .03), (.04, .03), (.042, .042), (.062, .042), (.068, .03)],
    _bright,
    _chrome,
    sides: 9,
    first: false,
  );
  r.block(
    -.688,
    .17,
    -.2,
    -.6805,
    .77,
    .2,
    _soot,
    _steel,
    r: .002,
    but: {'x+'},
  );
  for (var i = 0; i < 9; i++) {
    final z = -.18 + i * .045;
    r.pipe(
      [_v(-.694, .18, z), _v(-.694, .76, z)],
      .005,
      _bright,
      _steel,
      sides: 4,
      ends: false,
    );
  }
  // (The engine: its sump, block and finned barrels, a pipe to each.)
  r.block(-.4, .1405, -.17, .14, .27, .17, _genIron, _steel, r: .02, cell: .75);
  r.block(-.42, .2705, -.2, .16, .5, .2, _genPaint, _paint, r: .014, cell: .75);
  for (var i = 0; i < 3; i++) {
    final x = -.315 + i * .185;
    r.turned(
      _v(x, .5, 0),
      _y,
      [
        (0, .062),
        for (var j = 0; j < 3; j++) ...[
          (.02 + j * .052, .062),
          (.022 + j * .052, .084),
          (.044 + j * .052, .084),
          (.046 + j * .052, .062),
        ],
        (.24, .07),
        (.25, .055),
      ],
      _genIron,
      _steel,
      sides: 7,
      first: false,
    );
    r.pipe(
      [_v(x, .725, -.05), _v(x, .725, -.14), _v(x, .71, -.165)],
      .02,
      0xFF6A4632,
      _steel,
      sides: 6,
      ends: false,
    );
    r.pipe(
      [
        _v(x, .74, .03),
        _v(x, .765, .08),
        _v(x, .7, .16),
        _v(x, .5, .18),
        _v(x, .47, .201),
      ],
      .006,
      0xFF8A6A3E,
      _chrome,
      sides: 5,
      ends: false,
    );
  }
  // (The exhaust: along the back, up past the tank.)
  r.pipe(
    [
      _v(-.38, .7, -.17),
      _v(.2, .7, -.17),
      _v(.29, .73, -.19),
      _v(.33, .82, -.33),
      _v(.33, .95, -.36),
      _v(.33, 1.42, -.36),
      _v(.34, 1.48, -.39),
    ],
    .032,
    0xFF6A4632,
    _steel,
    sides: 8,
  );
  r.turned(
    _v(.33, 1.02, -.36),
    _y,
    const [(0, .034), (.02, .062), (.26, .062), (.28, .034)],
    0xFF6A4632,
    _steel,
    sides: 10,
    first: false,
    last: false,
  );
  // (The dynamo, its cooling slots a dark band, its bearing cap.)
  r.turned(
    _v(.16, .4, 0),
    _x,
    const [
      (0, .13),
      (.03, .2),
      (.05, .225),
      (.12, .225),
      (.121, .213),
      (.17, .213),
      (.171, .225),
      (.4, .225),
      (.44, .2),
      (.46, .09),
      (.5, .08),
      (.51, .06),
    ],
    _genPaint,
    _paint,
    sides: 12,
    first: false,
  );
  r.turned(
    _v(.284, .4, 0),
    _x,
    const [(0, .2145), (.042, .2145)],
    _soot,
    _steel,
    sides: 12,
    first: false,
    last: false,
  );
  // (The fuel tank, strapped on.)
  List<Vector3> end(double x, double i) => [
    for (var j = 0; j < 12; j++)
      () {
        final a = 2 * math.pi * j / 12;
        return _v(
          x,
          1.09 + math.sin(a) * (.105 - i),
          -.02 - math.cos(a) * (.2 - i),
        );
      }(),
  ];
  r.loft(
    [
      end(-.5, .03),
      end(-.48, .004),
      end(-.2, 0),
      end(.2, 0),
      end(.52, .004),
      end(.54, .03),
    ],
    _genTank,
    _paint,
    first: true,
    last: true,
  );
  for (final x in [-.35, .39]) {
    r.loft([end(x - .02, -.004), end(x + .02, -.004)], _genIron, _steel);
  }
  r.turned(
    _v(.05, 1.19, -.02),
    _y,
    const [(0, .035), (.02, .035), (.021, .046), (.045, .046), (.05, .034)],
    _bright,
    _chrome,
    sides: 10,
    first: false,
  );
  r.pipe(
    [
      _v(-.2, 1.0, .06),
      _v(-.2, .94, .12),
      _v(-.24, .86, .225),
      _v(-.3, .5, .225),
      _v(-.3, .44, .19),
    ],
    .007,
    _black,
    _rubber,
    sides: 5,
    ends: false,
  );
  // (The control box on the frame's front.)
  r.block(.2, .5, .29, .62, .86, .4, _genPaint, _paint, r: .01, cell: .75);
  r.block(
    .225,
    .525,
    .4,
    .595,
    .835,
    .406,
    _black,
    _steel,
    r: .003,
    but: {'z-'},
  );
  for (final x in [.32, .5]) {
    _dial(r, _v(x, .75, .406), .062);
  }
  for (var i = 0; i < 3; i++) {
    _knob(r, _v(.28 + i * .065, .59, .406), .016, colour: _bright);
  }
  r.turned(
    _v(.53, .59, .406),
    _z,
    const [(0, .024), (.008, .024), (.008, .019)],
    _bright,
    _chrome,
    sides: 10,
    first: false,
    last: false,
  );
  for (final on in [true, false]) {
    r.as(
      on ? 'glow' : 'body',
      () {
        r.turned(
          _v(.53, .59, .41),
          _z,
          const [(0, .019), (.012, .016), (.018, .007)],
          on ? 0xFFFF9A5C : 0xFF5A2A1E,
          _plastic,
          sides: 9,
          first: false,
        );
      },
      lit: on,
      states: on ? {'on'} : {'off', 'broken'},
    );
  }
  r.pipe(
    [_v(.41, .502, .34), _v(.41, .4, .36), _v(.4, .3, .32), _v(.4, .28, .2)],
    .012,
    _black,
    _rubber,
    sides: 6,
    ends: false,
  );
}

// ------------------------------------------------------------ the cages

const _trayTin = 0xFF7F8580, _bedding = 0xFFB59A62;
const _houseWood = 0xFF7D5C3C;

/// The path [at] with each of its longer stretches in [n].
List<Vector3> _lengths(List<Vector3> at, int n) => [
  at.first,
  for (var k = 1; k < at.length; k++)
    if ((at[k] - at[k - 1]).length < .1)
      at[k]
    else
      for (var i = 1; i <= n; i++) at[k - 1] + (at[k] - at[k - 1]) * (i / n),
];

/// A cage's wires: up the four sides and over the top, [gap] apart at
/// most, but for the door's opening in the front ([x0] to [x1], up to
/// [door]), with its rims. A long one's back wires and rails are in
/// shorter lengths ([cut]): long strips crossing many others sort badly.
void _bars(
  RealKit r,
  double w,
  double d,
  double y0,
  double y1,
  double gap, {
  required double x0,
  required double x1,
  required double door,
  bool cut = false,
}) => r.welded(() {
  final hw = w / 2, hd = d / 2;
  final nx = (w / gap).round(), nz = (d / gap).round();
  for (var i = 0; i <= nx; i++) {
    final x = -hw + w * i / nx;
    // (Up the back, over, down the front: one bent wire.)
    final short = x > x0 - .001 && x < x1 + .0055;
    r.pipe(
      [
        _v(x, y0, -hd),
        if (cut) _v(x, (y0 + y1) / 2, -hd),
        _v(x, y1, -hd),
        _v(x, y1, hd),
        _v(x, short ? door : y0, hd),
      ],
      .0019,
      _bright,
      _steel,
      sides: 4,
      ends: false,
    );
  }
  for (var i = 1; i < nz; i++) {
    final z = -hd + d * i / nz;
    for (final x in [-hw, hw]) {
      _wire(r, _v(x, y0, z), _v(x, y1, z), .0019);
    }
  }
  // (The heavier wires round it that hold the rest.)
  for (final y in [y0 + .012, (y0 + y1) / 2, y1]) {
    final split = y < door;
    r.pipe(
      _lengths([
        // (Broken off at the door, or closed round: from the middle of the
        // front, so its ends meet end to end. In lengths, so it sorts.)
        _v(split ? x0 : 0, y, hd + .0055),
        _v(-hw - .0055, y, hd + .0055),
        _v(-hw - .0055, y, 0),
        _v(-hw - .0055, y, -hd - .001),
        _v(0, y, -hd - .001),
        _v(hw + .0055, y, -hd - .001),
        _v(hw + .0055, y, 0),
        _v(hw + .0055, y, hd + .0055),
        _v(split ? x1 : 0, y, hd + .0055),
      ], cut ? 2 : 1),
      .003,
      _bright,
      _steel,
      sides: 5,
      ends: false,
    );
  }
  r.pipe(
    [
      _v(x0, y0 + .004, hd + .0055),
      _v(x0, door, hd + .0055),
      _v(x1, door, hd + .0055),
      _v(x1, y0 + .004, hd + .0055),
    ],
    .003,
    _bright,
    _steel,
    sides: 5,
    ends: false,
  );
});

/// Its wire door, hinged on its left, with a latch.
void _cageDoor(
  RealKit r,
  double x0,
  double x1,
  double y0,
  double y1,
  double z,
  double gap,
) {
  r.k.movable('door', Movable(_v(x0, (y0 + y1) / 2, z), axis: _y, angle: -1.9));
  r.as(
    'door',
    () => r.welded(() {
      r.pipe(
        [
          // (From the middle of a side: its ends meet end to end.)
          _v(x0 + .005, (y0 + y1) / 2 - .03, z),
          _v(x0 + .005, y0, z),
          _v(x1 + .008, y0, z),
          _v(x1 + .008, y1, z),
          _v(x0 + .005, y1, z),
          _v(x0 + .005, (y0 + y1) / 2 - .03, z),
        ],
        .003,
        _bright,
        _steel,
        sides: 5,
        ends: false,
      );
      final n = ((x1 - x0) / gap).round();
      for (var i = 1; i < n; i++) {
        final x = x0 + (x1 - x0) * i / n;
        _wire(r, _v(x, y0, z), _v(x, y1, z), .0019);
      }
      final m = (y0 + y1) / 2;
      _wire(r, _v(x0 + .005, m, z - .0055), _v(x1 + .008, m, z - .0055));
      r.block(
        x1 - .012,
        (y0 + y1) / 2 - .013,
        z + .003,
        x1 + .03,
        (y0 + y1) / 2 + .013,
        z + .009,
        _bright,
        _chrome,
        r: 0,
      );
      _knob(r, _v(x1 + .004, (y0 + y1) / 2, z + .009), .006, colour: _bright);
    }),
  );
}

/// The tin tray a cage stands in, and the bedding in it (a little
/// uneven), [top] the tray's edge.
void _tray(
  RealKit r,
  double w,
  double d,
  double top,
  int seed, {
  double deep = .007,
}) {
  List<Vector3> at(double y, double i) =>
      roundedY(0, y, 0, w - 2 * i, d - 2 * i, .015, cut: 2);
  r.loft(
    [
      at(0, .008),
      at(.004, .002),
      at(top - .003, 0),
      at(top, .002),
      at(top - .003, .006),
      at(.006, .01),
    ],
    _trayTin,
    _enamel,
    first: true,
    last: true,
  );
  const nx = 8, nz = 5;
  r.sheet(
    nx,
    nz,
    (i, j) {
      final u = i / nx * 2 - 1, v = 1 - j / nz * 2;
      final edge = i == 0 || i == nx || j == 0 || j == nz;
      return _v(
        u * (w / 2 - .011),
        (edge ? top - .012 : top - .008) +
            (edge ? 0 : deep * wrinkle(i * .8, j * .9, seed)),
        v * (d / 2 - .011),
      );
    },
    _bedding,
    _straw,
    across: w * 3,
    along: d * 3,
  );
}

/// A water bottle hung on a cage's side at [at], its spout to [s] x.
void _bottle(RealKit r, Vector3 at, double s) {
  r.as('clear', () {
    r.turned(
      at,
      _y,
      const [(0, .012), (.012, .026), (.11, .026), (.122, .014)],
      _tankGlass,
      _plastic,
      sides: 9,
      first: false,
    );
  });
  r.turned(
    at - _y * .018,
    _y,
    const [(0, .013), (.019, .014)],
    _black,
    _rubber,
    sides: 8,
  );
  r.pipe(
    [at - _y * .016, at - _y * .04, at + _v(s * .05, -.066, 0)],
    .0042,
    _bright,
    _chrome,
    sides: 6,
  );
}

const _cageFloor = .024;

/// A small wire cage for one creature: on a table, on a shelf, or in a
/// stack (its handle folds flat).
void _cage(RealKit r) {
  const w = .43, d = .4, top = .34;
  _tray(r, w + .02, d + .02, .032, 5);
  _bars(r, w, d, .026, top, .031, x0: -.09, x1: .13, door: .27);
  _cageDoor(r, -.09, .13, .045, .262, d / 2 + .011, .031);
  // (The handle, lying on top.)
  r.pipe(
    [
      _v(-.07, top + .006, 0),
      _v(-.06, top + .008, .04),
      _v(.06, top + .008, .04),
      _v(.07, top + .006, 0),
    ],
    .004,
    _bright,
    _steel,
    sides: 5,
  );
  // (A dish, pushed into a corner.)
  r.turned(
    _v(-.13, .024, -.1),
    _y,
    const [(0, .034), (.024, .042), (.026, .04), (.01, .032)],
    _houseWood,
    _enamel,
    sides: 12,
    first: false,
  );
  // (A blank card on the front to write on.)
  r.block(
    -.2,
    .2,
    d / 2 + .0045,
    -.115,
    .25,
    d / 2 + .0065,
    0xFFC9C0A6,
    _plastic,
    r: .0008,
  );
}

/// A rat's cage: wider, with a running wheel, a shelf on wires, a small
/// box to sleep in, chewed, and a water bottle.
void _ratCage(RealKit r) {
  const w = .88, d = .42, top = .46;
  _tray(r, w + .02, d + .02, .06, 9, deep: .003);
  _bars(r, w, d, .052, top, .038, x0: -.12, x1: .1, door: .3, cut: true);
  _cageDoor(r, -.12, .1, .075, .292, d / 2 + .011, .032);
  // (The wheel on its stand: two rims, slats between.)
  const wx = .27, wy = .205, wr = .125;
  for (final z in [-.1, -.02]) {
    r.pipe(
      [
        for (var i = 0; i <= 14; i++)
          _v(
            wx + wr * math.cos(i * math.pi / 7),
            wy + wr * math.sin(i * math.pi / 7),
            z,
          ),
      ],
      .003,
      _bright,
      _steel,
      sides: 4,
      ends: false,
    );
  }
  for (var i = 0; i < 21; i++) {
    final a = (i + .5) * math.pi / 10.5;
    final x = wx + wr * math.cos(a) * .99, y = wy + wr * math.sin(a) * .99;
    r.pipe(
      [_v(x, y, -.0965), _v(x, y, -.0235)],
      .0018,
      _bright,
      _steel,
      sides: 3,
      ends: false,
    );
  }
  for (var i = 0; i < 3; i++) {
    final a = i * math.pi / 3 + .3;
    final o = _v(math.cos(a) * wr, math.sin(a) * wr, 0);
    final c = _v(wx, wy, -.1 - .0015 * i);
    _wire(r, c - o, c + o);
  }
  for (final s in [-1.0, 1.0]) {
    r.pipe(
      [_v(wx, wy, -.12), _v(wx + s * .09, .05, -.125)],
      .004,
      _bright,
      _steel,
      sides: 5,
      ends: false,
    );
  }
  r.pipe(
    [_v(wx, wy, -.128), _v(wx, wy, -.06)],
    .005,
    _bright,
    _steel,
    sides: 6,
  );
  // (The shelf, a ramp down from it.)
  r.block(-.43, .25, -.2, -.17, .262, .04, _houseWood, _wood, r: .003);
  final ramp = RealKit(ShapeKit())
    ..block(0, -.005, -.035, .23, .005, .035, _houseWood, _wood, r: .002);
  for (var i = 0; i < 6; i++) {
    ramp.block(
      .025 + i * .036,
      .0052,
      -.03,
      .031 + i * .036,
      .01,
      .03,
      _houseWood,
      _wood,
      // (Too small for a worn edge to show.)
      r: 0,
      but: {'y-'},
    );
  }
  r.put(
    ramp,
    Matrix4.translation(_v(-.166, .25, -.06)) * Matrix4.rotationZ(-1.02),
  );
  // (The sleeping box: its front with a round hole, its lid askew.)
  const bx0 = -.41, bx1 = -.25, bz0 = -.18, bz1 = -.03, by0 = .0555, by1 = .165;
  r.block(
    bx0,
    by0,
    bz0,
    bx1,
    by1,
    bz1,
    _houseWood,
    _wood,
    r: .003,
    but: {'y-', 'z+'},
  );
  final hole = <Vector3>[], edge = <Vector3>[];
  for (var i = 0; i < 14; i++) {
    final a = 2 * math.pi * (i + .5) / 14;
    final c = math.cos(a), s = math.sin(a);
    final far = 1 / math.max(c.abs(), s.abs());
    hole.add(_v((bx0 + bx1) / 2 + c * .036, .108 + s * .036, bz1));
    edge.add(
      _v(
        (bx0 + bx1) / 2 + c * far * (bx1 - bx0) / 2,
        s > 0 ? .108 + s * far * (by1 - .108) : .108 + s * far * (.108 - by0),
        bz1,
      ),
    );
  }
  r.loft([edge, hole], _houseWood, _wood);
  r.loft(
    [
      hole,
      [for (final v in hole) v - _z * .03],
    ],
    _soot,
    _wood,
    last: true,
    // (Seen into.)
    solid: false,
  );
  r.block(
    bx0 - .008,
    by1 + .001,
    bz0 - .006,
    bx1 + .008,
    by1 + .011,
    bz1 + .01,
    _houseWood,
    _wood,
    r: 0,
  );
  // (The bottle on the right end, a dish by the door.)
  _bottle(r, _v(w / 2 + .031, .2, .1), -1);
  r.turned(
    _v(.08, .05, .1),
    _y,
    const [(0, .034), (.024, .042), (.026, .04), (.01, .032)],
    _trayTin,
    _enamel,
    sides: 12,
    first: false,
  );
}

/// The realistic things of a laboratory.
final realLabObjects = <RoomObjectType>[
  RoomObjectType(
    'reTank',
    'Specimen tank',
    'Laboratory',
    2,
    2,
    2.28,
    realShape(_tank),
    tags: const RoomTags(
      light: LightTag(0, 1.2, 0.1, colour: 0xFFB8D890, range: 3),
      surfaceTop: _tankFloor,
    ),
    style: ObjectStyle.realistic,
    versionOf: 'lbTank',
  ),
  RoomObjectType(
    'reLabDesk',
    'Instrument desk',
    'Laboratory',
    4,
    2,
    1.17,
    realShape(_desk),
    tags: const RoomTags(
      light: LightTag(-0.59, 0.93, 0.2, colour: 0xFF90D8A0, range: 1.2),
    ),
    style: ObjectStyle.realistic,
    versionOf: 'lbDesk',
  ),
  RoomObjectType(
    'reGenerator',
    'Diesel generator',
    'Laboratory',
    3,
    2,
    1.5,
    realShape(_generator),
    tags: const RoomTags(
      light: LightTag(0.53, 0.59, 0.5, colour: 0xFFFF9A5C, range: 0.8),
    ),
    style: ObjectStyle.realistic,
    versionOf: 'lbGenerators',
  ),
  RoomObjectType(
    'reCage',
    'Small wire cage',
    'Laboratory',
    1,
    1,
    0.36,
    realShape(_cage),
    small: true,
    tags: const RoomTags(container: 'door', surfaceTop: _cageFloor),
    style: ObjectStyle.realistic,
  ),
  RoomObjectType(
    'reRatCage',
    'Rat cage',
    'Laboratory',
    2,
    1,
    0.47,
    realShape(_ratCage),
    small: true,
    tags: const RoomTags(container: 'door', surfaceTop: .052),
    style: ObjectStyle.realistic,
  ),
];

/// Their colour slots.
const realLabSlots = <String, List<ColourSlot>>{
  'reTank': [
    ColourSlot('body', [_tankSteel]),
    ColourSlot('metal', [_tankRim]),
    ColourSlot('accent', [_tankWater, _tankDark], lit: {_tankLight}),
  ],
  'reLabDesk': [
    ColourSlot('body', [_deskSteel]),
    ColourSlot('trim', [_deskTop]),
    ColourSlot('accent', [_caseGrey]),
  ],
  'reGenerator': [
    ColourSlot('body', [_genPaint]),
    ColourSlot('accent', [_genTank]),
    ColourSlot('metal', [_genIron]),
  ],
  'reCage': [
    ColourSlot('body', [_trayTin]),
    ColourSlot('trim', [_houseWood]),
    ColourSlot('fabric', [_bedding]),
  ],
  'reRatCage': [
    ColourSlot('body', [_trayTin]),
    ColourSlot('trim', [_houseWood]),
    ColourSlot('fabric', [_bedding]),
  ],
};

RoomColourway _way(String id, String label, Map<String, int> c) =>
    RoomColourway(id, label, colours: c);

/// Their colourways.
final realLabColourways = <String, List<RoomColourway>>{
  'reTank': [
    _way('amber', 'Black steel, amber water', {
      'body': 0xFF3A3B38,
      'metal': 0xFF85807A,
      'accent': 0xFFC79C5C,
    }),
    _way('blue', 'White enamel, cold blue water', {
      'body': 0xFFA9ABA2,
      'metal': 0xFF8C8E8C,
      'accent': 0xFF86AEBC,
    }),
    _way('red', 'Olive steel, red water', {
      'body': 0xFF5C6148,
      'metal': 0xFF8A8370,
      'accent': 0xFFB0685C,
    }),
  ],
  'reLabDesk': [
    _way('black', 'Black, brown top', {
      'body': 0xFF3B3D3B,
      'trim': 0xFF54402F,
      'accent': 0xFF6F7A78,
    }),
    _way('cream', 'Cream, green top', {
      'body': 0xFFB3AB94,
      'trim': 0xFF3D5244,
      'accent': 0xFF7D8478,
    }),
    _way('blue', 'Blue-grey, oxblood top', {
      'body': 0xFF5F6D78,
      'trim': 0xFF59332C,
      'accent': 0xFFA79C82,
    }),
  ],
  'reGenerator': [
    _way('yellow', 'Dull yellow', {
      'body': 0xFF9A7C36,
      'accent': 0xFF3C3D3A,
      'metal': 0xFF454340,
    }),
    _way('grey', 'Grey and red', {
      'body': 0xFF70756F,
      'accent': 0xFF7E3B2E,
      'metal': 0xFF3E3C3A,
    }),
    _way('blue', 'Faded blue', {
      'body': 0xFF4C6272,
      'accent': 0xFF8E8A7C,
      'metal': 0xFF4C4842,
    }),
  ],
  for (final id in ['reCage', 'reRatCage'])
    id: [
      _way('green', 'Green tray', {
        'body': 0xFF56685A,
        'trim': 0xFF6E5136,
        'fabric': 0xFFA8925E,
      }),
      _way('red', 'Red tray, grey bedding', {
        'body': 0xFF7E4034,
        'trim': 0xFF8A6A46,
        'fabric': 0xFF8F897C,
      }),
      _way('black', 'Black tray, dark bedding', {
        'body': 0xFF34332F,
        'trim': 0xFF4E3A2A,
        'fabric': 0xFF7C6240,
      }),
    ],
};
