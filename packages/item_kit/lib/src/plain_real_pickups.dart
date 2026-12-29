/// Pickups made for the realistic characters (plain items, family
/// `pickup`, `realistic`): the things themselves as they are in the real
/// world, at their real sizes, painted as those characters' clothes are
/// (`soft_paint.dart`). They do the same jobs as the brighter ones in
/// `plain_pickups.dart` and tell a game the same things. No brands: the
/// shapes are what such things have in common, the print is ours.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart' show Tex;
import 'plain_build.dart';
import 'plain_items.dart';
import 'plain_shapes.dart';
import 'soft_paint.dart';

const _black = 0xFF26272A, _white = 0xFFDAD8D0, _steel = 0xFF8D9196;

// c: cloth, straps and base, zip pulls.
const _bags = [
  PlainWay('red', 'Red', [0xFF9E2B26, _black, 0xFFC9C4B4]),
  PlainWay('olive', 'Olive', [0xFF5B5E41, 0xFF3A3B2C, 0xFFB5562B]),
  PlainWay('navy', 'Navy', [0xFF2C3A52, 0xFF20242C, 0xFFC98A2C]),
  PlainWay('orange', 'Rescue orange', [0xFFC2602A, 0xFF2B2C30, 0xFFD8D4C4]),
];

// c: cloth, webbing, magazines, patch.
const _carriers = [
  PlainWay('coyote', 'Coyote', [
    0xFF8A7352,
    0xFF7B6546,
    0xFF33322F,
    0xFF6E2F26,
  ]),
  PlainWay('ranger', 'Ranger green', [
    0xFF5A5F4A,
    0xFF4E523F,
    0xFF2D2E2C,
    0xFFA58A4A,
  ]),
  PlainWay('black', 'Black', [0xFF34363A, 0xFF2A2B2F, 0xFF1D1E20, 0xFF8C8E90]),
  PlainWay('grey', 'Wolf grey', [
    0xFF74777A,
    0xFF65686B,
    0xFF2B2C2E,
    0xFF2F4C6E,
  ]),
];

// c: paint, stencil.
const _cans = [
  PlainWay('olive', 'Olive drab', [0xFF4D5138, 0xFFC7A63E]),
  PlainWay('tan', 'Desert tan', [0xFF9A8562, 0xFF3A3227]),
  PlainWay('grey', 'Navy grey', [0xFF686E73, 0xFFD6D3C8]),
];

// c: case, trim, injector's cap, its label.
const _kits = [
  PlainWay('black', 'Black, orange caps', [
    0xFF2F3135,
    0xFFB4552A,
    0xFFD9702B,
    0xFFD9C65A,
  ]),
  PlainWay('red', 'Red, blue caps', [
    0xFF8E2A28,
    0xFF2A2B2E,
    0xFF2F6CA3,
    _white,
  ]),
  PlainWay('green', 'Field green, red caps', [
    0xFF4F5640,
    0xFF2E3027,
    0xFFB2352C,
    0xFF9CBBA0,
  ]),
];

/// The pickups made for the realistic characters.
const realPickupKinds = [
  PlainKind(
    'medicBag',
    'Medic bag',
    'pickup',
    'heal',
    'cloth',
    _bags,
    note: 'A soft zipped medic bag: a lot of health',
    rarity: 3,
    realistic: true,
  ),
  PlainKind(
    'plateCarrier',
    'Plate carrier',
    'pickup',
    'armor',
    'cloth',
    _carriers,
    note: 'Two plates in a webbed carrier, magazines in front: a lot of armor',
    rarity: 3,
    realistic: true,
  ),
  PlainKind(
    'beltCan',
    'Ammo can, open',
    'pickup',
    'ammo',
    'metal',
    _cans,
    note: 'A steel can, a belt of rounds over its side, cartons beside it',
    rarity: 2,
    realistic: true,
  ),
  PlainKind(
    'adrenalineKit',
    'Adrenaline kit',
    'pickup',
    'power',
    'cloth',
    _kits,
    note: 'Two injectors in a zipped case: faster',
    rarity: 3,
    realistic: true,
  ),
];

final Map<String, void Function(PlainBuild b)> realPickupBuilders = {
  'medicBag': _medicBag,
  'plateCarrier': _carrier,
  'beltCan': _beltCan,
  'adrenalineKit': _kit,
};

/// Folds here and there over a cloth, steered by [seed].
void _creases(
  SoftArt a,
  int seed,
  int n, {
  double x0 = 0,
  double x1 = 1,
  double y0 = 0,
  double y1 = 1,
  double k = 0.13,
  double long = 40,
  double wide = 6,
}) {
  final r = math.Random(seed);
  for (var i = 0; i < n; i++) {
    final x = a.w * (x0 + (x1 - x0) * r.nextDouble());
    final y = a.h * (y0 + (y1 - y0) * r.nextDouble());
    final t = (r.nextDouble() - 0.5) * 1.5 + (r.nextBool() ? math.pi / 2 : 0.2);
    final l = long * (0.5 + r.nextDouble() * 0.7);
    a.fold(
      x - math.cos(t) * l / 2,
      y - math.sin(t) * l / 2,
      x + math.cos(t) * l / 2,
      y + math.sin(t) * l / 2,
      wide: wide * (0.6 + r.nextDouble() * 0.7),
      k: k * (r.nextBool() ? 1 : -1),
    );
  }
}

// ------------------------------------------------------------ medic bag

const _bagSides = 24;

void _medicBag(PlainBuild b) {
  final [cloth, strap, pull] = b.c;
  final f = b.s, p = b.soft;
  const rings = [
    SoftRing(0, 0.150, 0.070, power: 5),
    SoftRing(0.009, 0.166, 0.083, power: 5),
    SoftRing(0.05, 0.173, 0.090, power: 4.5),
    SoftRing(0.115, 0.172, 0.090, power: 4.5),
    SoftRing(0.168, 0.167, 0.085, power: 4.5),
    SoftRing(0.194, 0.158, 0.077, power: 4.5),
    SoftRing(0.209, 0.142, 0.064, power: 4),
    SoftRing(0.215, 0.115, 0.044, power: 3.5),
  ];
  const w = 504, h = 140;
  double y(double m) => softDown(rings, m) * h;
  final thread = _light(cloth, 0.35);
  final body = p.art(w, h, SoftKind.cloth, cloth, (a) {
    a.light((u, v) => 1.1 - v * 0.26);
    // (Rounded: each side darkens to its corners.)
    a.light((u, v) => 0.93 + 0.1 * math.cos((u - 0.5) * 4 * math.pi).abs());
    _creases(a, 5, 26, y0: 0.2, y1: 0.75, k: 0.12, long: 46);
    for (final x in const [172.0, 332.0, 78.0, 426.0]) {
      a.fold(x, y(0.16), x + 6, y(0.05), wide: 7, k: 0.2);
      a.fold(x - 10, y(0.15), x - 16, y(0.07), wide: 5, k: -0.14);
    }
    // The tougher base, sewn on.
    a.shadow(-9, y(0.038), w + 18, 60, k: 0.25, blur: 5, dy: -2);
    a.block(-9, y(0.038), w + 18.0, 60, strap, as: SoftKind.cloth);
    a.seam(-9, y(0.038), w + 9, y(0.038));
    a.stitch(-2, y(0.038) + 4, w + 2, y(0.038) + 4, thread, a: 0.4);
    // The zip round the lid under its rain flap.
    a.zip(40, y(0.181), 464, y(0.181), _light(strap, -0.2), 0xFF9A9A94);
    a.shadow(-9, y(0.193) - 4, w + 18, 6, k: 0.3, blur: 5, dy: 3);
    a.seam(-9, y(0.190) - 1, w + 9, y(0.190) - 1, k: 0.8);
    a.stitch(-2, y(0.190) - 5, w + 2, y(0.190) - 5, thread, a: 0.35);
    // The shade where the pockets are sewn on.
    a.shadow(202, y(0.147), 100, y(0.029) - y(0.147), k: 0.5, blur: 7);
    for (final x in const [126.0, 378.0]) {
      a.shadow(x - 27, y(0.136), 54, y(0.044) - y(0.136), k: 0.5, blur: 6);
    }
    // Straps over front and back.
    for (final x in const [185.0, 306.0, -8.0, 58.0, 433.0, 499.0]) {
      a.strap(x, -9, 13, h + 18, strap, thread: _light(strap, 0.4));
      for (final m in const [0.045, 0.155]) {
        a.stitch(x + 2, y(m), x + 11, y(m) + 9, _light(strap, 0.5), a: 0.5);
        a.stitch(x + 11, y(m), x + 2, y(m) + 9, _light(strap, 0.5), a: 0.5);
      }
    }
    a.light((u, v) => v > 0.8 ? 1 - (v - 0.8) * 1.1 : 1);
  });
  final top = p.art(150, 62, SoftKind.cloth, cloth, (a) {
    a.light((u, v) => 1.12 - (v - 0.5).abs() * 0.2);
    _creases(a, 9, 7, k: 0.1, long: 34);
    a.block(8, 20, 134, 22, strap, as: SoftKind.webbing);
    a.seam(8, 20, 142, 20);
    a.seam(8, 42, 142, 42);
    for (final x in const [16.0, 112.0]) {
      a.stitch(x, 24, x + 22, 24, _light(strap, 0.5), a: 0.5);
      a.stitch(x, 38, x + 22, 38, _light(strap, 0.5), a: 0.5);
      a.stitch(x, 24, x + 22, 38, _light(strap, 0.5), a: 0.5);
      a.stitch(x + 22, 24, x, 38, _light(strap, 0.5), a: 0.5);
    }
  });
  softSolid(f, rings, body, sides: _bagSides, top: top, low: body);

  // The front pocket, a cross on it.
  const pw = 0.19, ph = 0.118, pd = 0.032;
  final pocket = p.art(196, 134, SoftKind.cloth, cloth, (a) {
    final ex = softPadEdge(pw, pd) * a.w, ey = softPadEdge(ph, pd) * a.h;
    a.light((u, v) => 1.12 - v * 0.26);
    _creases(a, 21, 9, k: 0.12, long: 40, y0: 0.35);
    a.fold(ex, a.h - ey, ex + 26, a.h - ey - 26, wide: 7, k: 0.2);
    a.fold(a.w - ex, a.h - ey, a.w - ex - 26, a.h - ey - 24, wide: 7, k: -0.2);
    // (Piped round its face.)
    for (final (x0, y0, x1, y1) in [
      (ex, ey, a.w - ex, ey),
      (ex, a.h - ey, a.w - ex, a.h - ey),
      (ex, ey, ex, a.h - ey),
      (a.w - ex, ey, a.w - ex, a.h - ey),
    ]) {
      a.line(x0, y0, x1, y1, strap, t: 3.4);
      a.seam(x0, y0, x1, y1, k: 0.7);
    }
    a.zip(ex + 6, ey + 13, a.w - ex - 6, ey + 13, strap, 0xFF9A9A94);
    // The patch: a white cross on a dark sewn-on panel.
    final cx = a.w / 2, cy = ey + 40.0;
    a.raised(cx - 22, cy - 20, 44, 40, _light(cloth, -0.35), r: 4, lift: 2);
    a.stitch(cx - 19, cy - 17, cx + 19, cy - 17, _white, a: 0.4);
    a.stitch(cx - 19, cy + 17, cx + 19, cy + 17, _white, a: 0.4);
    a.stitch(cx - 19, cy - 17, cx - 19, cy + 17, _white, a: 0.4);
    a.stitch(cx + 19, cy - 17, cx + 19, cy + 17, _white, a: 0.4);
    a.cross(cx, cy, 27, 9, _white);
    a.text('FIRST', ex + 20, cy, 8, _white, a: 0.8);
    a.text('AID', a.w - ex - 20, cy, 8, _white, a: 0.8);
    a.light((u, v) => v > 0.85 ? 1 - (v - 0.85) * 1.6 : 1);
  });
  softPad(
    f,
    pw,
    ph,
    pd,
    (x, y, z) => v3(
      x,
      0.088 + y,
      softReach(rings, _bagSides, 0.088 + y, x) + 0.0006 + z,
    ),
    pocket,
  );
  // A small pocket on each end.
  const sw = 0.105, sh = 0.092, sd = 0.022;
  final end = p.art(104, 92, SoftKind.cloth, cloth, (a) {
    final ex = softPadEdge(sw, sd) * a.w, ey = softPadEdge(sh, sd) * a.h;
    a.light((u, v) => 1.06 - v * 0.24);
    // (Netting under a bound flap.)
    a.block(ex, ey + 22, a.w - ex * 2, a.h * 1.0, strap, as: SoftKind.mesh);
    a.shadow(ex, ey - 9, a.w - ex * 2, 32, k: 0.45, blur: 6);
    a.block(-4, -4, a.w + 8, ey + 26, cloth, r: 2);
    a.line(0, ey + 24, a.w * 1.0, ey + 24, strap, t: 4);
    a.stitch(2, ey + 19, a.w - 2, ey + 19, thread, a: 0.45);
    a.raised(a.w / 2 - 9, ey + 8, 18, 24, strap, as: SoftKind.webbing);
    _creases(a, 33, 5, k: 0.12, long: 26);
  });
  for (final s in const [-1.0, 1.0]) {
    softPad(
      f,
      sw,
      sh,
      sd,
      (x, y, z) => v3(
        s *
            (softReach(rings, _bagSides, 0.09 + y, x, toEnd: true) +
                0.0006 +
                z),
        0.09 + y,
        -s * x,
      ),
      end,
    );
  }

  // Buckles on the front straps.
  final buckle = p.art(46, 58, SoftKind.plastic, _black, (a) {
    a.light((u, v) => 1.25 - v * 0.4);
    a.block(5, 5, 36, 9, _light(_black, -0.5), r: 2);
    a.raised(8, 18, 30, 34, _light(_black, 0.12), r: 5, lift: 2);
    a.block(3, 22, 5, 16, _light(_black, -0.55), r: 2);
    a.block(38, 22, 5, 16, _light(_black, -0.55), r: 2);
    a.block(17, 26, 12, 3, _light(_black, -0.4), r: 1);
    a.block(17, 32, 12, 3, _light(_black, -0.4), r: 1);
  });
  for (final s in const [-1.0, 1.0]) {
    // (On the strap, which leans with the bag's side.)
    final z = softReach(rings, _bagSides, 0.158, 0.118);
    placed(f, xf(rx: -0.08, at: v3(s * 0.1185, 0.158, z + 0.0046)), () {
      pbox(f, v3(-0.0165, -0.019, -0.003), v3(0.0165, 0.019, 0.006), buckle);
    });
  }
  // Pulls on the zips.
  final cord = p.art(14, 40, SoftKind.webbing, pull);
  final lid = softReach(rings, _bagSides, 0.176, 0.072);
  final sewn = softReach(rings, _bagSides, 0.12, 0.066);
  for (final line in [
    [
      v3(0.072, 0.181, lid + 0.0035),
      v3(0.072, 0.167, lid + 0.0065),
      v3(0.072, 0.151, lid + 0.007),
    ],
    [
      v3(0.066, 0.123, sewn + pd * 0.92 + 0.0028),
      v3(0.066, 0.109, sewn + pd * 0.95 + 0.0034),
      v3(0.066, 0.094, sewn + pd * 0.97 + 0.0038),
    ],
  ]) {
    softBand(f, line, v3(1, 0, 0), 0.006, 0.003, cord);
  }
  // The carry handle: webbing up to a padded grip.
  final web = p.art(30, 60, SoftKind.webbing, strap, (a) {
    a.stitch(3, 0, 3, 60, _light(strap, 0.45), a: 0.4);
    a.stitch(27, 0, 27, 60, _light(strap, 0.45), a: 0.4);
  });
  final grip = p.art(40, 74, SoftKind.rubber, _light(strap, -0.15), (a) {
    a.light((u, v) => 1.15 - (u - 0.5).abs() * 0.5);
    for (var y = 8.0; y < 70; y += 7) {
      a.seam(0, y, 40, y, k: 0.7);
    }
  });
  for (final s in const [-1.0, 1.0]) {
    softBand(
      f,
      [
        v3(s * 0.082, 0.2172, 0),
        v3(s * 0.078, 0.232, 0),
        v3(s * 0.062, 0.250, 0),
        v3(s * 0.037, 0.2585, 0),
      ],
      v3(0, 0, s),
      0.027,
      0.004,
      web,
    );
  }
  softBand(
    f,
    [
      v3(-0.0425, 0.2565, 0),
      v3(-0.02, 0.2605, 0),
      v3(0.02, 0.2605, 0),
      v3(0.0425, 0.2565, 0),
    ],
    v3(0, 0, -1),
    0.031,
    0.015,
    grip,
  );
  b.hold = v3(0, 0.26, 0);
  b.holdRadius = 0.012;
  b.points['front'] = v3(0, 0.088, 0.124);
}

/// [c] lighter by [k], or darker below 0.
int _light(int c, double k) {
  final to = k < 0 ? 0 : 255, a = k.abs();
  int ch(int s) {
    final v = c >> s & 255;
    return (v + (to - v) * a).round().clamp(0, 255) << s;
  }

  return 0xFF000000 | ch(16) | ch(8) | ch(0);
}

// --------------------------------------------------------- plate carrier

void _carrier(PlainBuild b) {
  final [cloth, web, mag, patch] = b.c;
  final f = b.s, p = b.soft;
  final thread = _light(cloth, 0.3), dark = _light(web, -0.35);
  const high = 0.385, thick = 0.03;
  double half(double y) {
    const at = [
      (0.0, 0.140),
      (0.04, 0.147),
      (0.2, 0.148),
      (0.265, 0.137),
      (0.32, 0.108),
      (0.385, 0.1),
    ];
    for (var i = 1; i < at.length; i++) {
      if (y <= at[i].$1) {
        final t = (y - at[i - 1].$1) / (at[i].$1 - at[i - 1].$1);
        return at[i - 1].$2 + (at[i].$2 - at[i - 1].$2) * t;
      }
    }
    return at.last.$2;
  }

  double topAt(double x) {
    final k = (1 - (x / 0.047).abs()).clamp(0.0, 1.0);
    return high - 0.045 * math.sin(math.min(1, k * 1.8) * math.pi / 2);
  }

  // The panel's face: bowed round the chest, the plate's edges showing.
  double face(double x, double y) {
    final lean = 0.012 * (y / high);
    return 0.092 -
        lean -
        1.55 * x * x -
        0.006 * math.pow((y / high - 0.45) * 2, 4);
  }

  const tw = 184, th = 236;
  Tex panel(bool front) => p.art(tw, th, SoftKind.cloth, cloth, (a) {
    double px(double x, double y) => (x / half(y) / 2 + 0.5) * tw;
    double py(double y) => (1 - y / high) * th;
    a.light((u, v) => 1.1 - v * 0.22 - (u - 0.5).abs() * 0.16);
    _creases(a, front ? 3 : 4, 12, k: 0.1, long: 40, y1: 0.5);
    // The plate pressing through: soft light on it, shade below its edge.
    a.glow(tw / 2, py(0.2), tw * 0.44, th * 0.42, 0.1);
    a.fold(px(-0.11, 0.31), py(0.31), px(0.11, 0.31), py(0.31), wide: 5);
    a.fold(px(-0.13, 0.03), py(0.03), px(0.13, 0.03), py(0.03), k: -0.2);
    // Rows of webbing, tacked down every so often.
    for (final y
        in front
            ? const [0.03, 0.08, 0.13, 0.18, 0.228]
            : const [0.03, 0.08, 0.13, 0.18, 0.23]) {
      a.strap(-9, py(y + 0.0125), tw + 18, 15, web);
      for (var x = 8.0; x < tw; x += 24) {
        a.shadow(x - 1, py(y + 0.0125), 2, 15, k: 0.35, blur: 2.5, dy: 0);
        a.stitch(
          x,
          py(y + 0.0125) + 1,
          x,
          py(y + 0.0125) + 14,
          thread,
          len: 1.6,
          gap: 1,
          a: 0.6,
        );
      }
    }
    if (front) {
      // The shade round the pouches and the chest pocket.
      for (final x in const [-0.082, 0.0, 0.082]) {
        final l = px(x - 0.038, 0.076), r = px(x + 0.038, 0.076);
        a.shadow(l, py(0.14), r - l, py(0.012) - py(0.14), k: 0.5, blur: 5);
      }
      final l = px(-0.079, 0.279), r = px(0.079, 0.279);
      a.shadow(l, py(0.317), r - l, py(0.241) - py(0.317), k: 0.45, blur: 5);
    } else {
      // A patch of hook-and-loop, a drag handle's stitching over it.
      a.raised(tw / 2 - 42, py(0.33), 84, 34, dark, lift: 2, as: SoftKind.foam);
      a.block(tw / 2 - 20, py(0.33) + 7, 40, 20, patch, r: 2, a: 0.85);
      a.stitch(tw / 2 - 18, py(0.33) + 9, tw / 2 + 18, py(0.33) + 9, thread);
    }
    // Its bound edge.
    for (final (x0, x1) in [(1.5, 1.5), (tw - 1.5, tw - 1.5)]) {
      a.line(x0, -4, x1, th + 4, web, t: 7);
      a.seam(x0 < 9 ? 5 : tw - 5, -4, x1 < 9 ? 5 : tw - 5, th + 4, k: 0.8);
    }
    a.line(-4, 1, tw + 4, 1, web, t: 8);
    a.line(-4, th - 1, tw + 4, th - 1, web, t: 8);
    a.seam(0, 5, tw * 1.0, 5, k: 0.7);
    a.seam(0, th - 5, tw * 1.0, th - 5, k: 0.7);
    a.light((u, v) => v > 0.8 ? 1 - (v - 0.8) * 0.9 : 1);
  });
  final front = panel(true), back = panel(false);
  final lining = p.art(118, 150, SoftKind.mesh, _light(web, -0.45), (a) {
    a.light((u, v) => 1.05 - v * 0.4);
    // (Padded ribs for air.)
    for (final x in const [26.0, 59.0, 92.0]) {
      a.raised(x - 11, 14, 22, 122, _light(web, -0.4), r: 8, lift: 3);
    }
  });
  final edge = p.art(20, 20, SoftKind.webbing, web);
  const cols = 8, rows = 7;
  for (final s in const [1.0, -1.0]) {
    Vector3 at(double u, double v, double z) {
      // (More rows near the neck, where its outline turns.)
      final x0 = (u * 2 - 1);
      final y0 = (1 - v) * high;
      final x = x0 * half(y0);
      // (Only what is above the webbing dips for the neck.)
      const low = 0.27;
      final y = y0 <= low
          ? y0
          : low + (y0 - low) * (topAt(x) - low) / (high - low);
      return v3(s * x, y, s * (face(x, y) - z));
    }

    softSheet(f, cols, rows, (u, v) => at(u, v, 0), s > 0 ? front : back);
    softSheet(f, cols, rows, (u, v) => at(u, v, thick), lining, flip: true);
    for (final u in const [0.0, 1.0]) {
      softSheet(
        f,
        1,
        rows,
        (k, v) => at(u, v, k * thick),
        edge,
        flip: u > 0.5,
        uv: (k, v) => (k, 0.5),
      );
    }
    for (final v in const [0.0, 1.0]) {
      softSheet(
        f,
        cols,
        1,
        (u, k) => at(u, v, k * thick),
        edge,
        flip: v < 0.5,
        uv: (u, k) => (0.5, k),
      );
    }
  }

  // Padded straps over the shoulders.
  final pad = p.art(46, 150, SoftKind.cloth, cloth, (a) {
    a.light((u, v) => 1.12 - (u - 0.5).abs() * 0.34);
    a.strap(15, -4, 16, 158, web, thread: thread);
    for (final y in const [10.0, 132.0]) {
      a.raised(10, y, 26, 10, _light(web, -0.2), as: SoftKind.webbing);
    }
    for (var y = 34.0; y < 126; y += 15) {
      a.fold(0, y, 46, y + 2, wide: 4, k: 0.14);
    }
    a.stitch(3, 0, 3, 150, thread, a: 0.4);
    a.stitch(43, 0, 43, 150, thread, a: 0.4);
  });
  for (final x in const [-0.074, 0.074]) {
    final z = face(x, high) - thick / 2;
    softBand(
      f,
      [
        v3(x, high + 0.0008, z),
        v3(x, high + 0.010, z),
        v3(x, high + 0.027, z - 0.009),
        v3(x, high + 0.041, z * 0.52),
        v3(x, high + 0.047, 0),
        v3(x, high + 0.041, -z * 0.52),
        v3(x, high + 0.027, -z + 0.009),
        v3(x, high + 0.010, -z),
        v3(x, high + 0.0008, -z),
      ],
      v3(-1, 0, 0),
      0.05,
      0.016,
      pad,
    );
  }
  // The wide band round each side.
  final band = p.art(92, 66, SoftKind.cloth, cloth, (a) {
    a.light((u, v) => 1.02 - (v - 0.5).abs() * 0.3);
    for (final x in const [8.0, 38.0, 68.0]) {
      a.strap(x, -4, 15, 74, web);
      for (final y in const [14.0, 33.0, 52.0]) {
        a.stitch(x + 1, y, x + 14, y, thread, len: 1.6, gap: 1, a: 0.6);
      }
    }
  });
  for (final s in const [-1.0, 1.0]) {
    final z = face(0.147, 0.1) - thick / 2;
    softBand(
      f,
      [
        for (final (x, k) in const [
          (0.1535, 1.0),
          (0.159, 0.62),
          (0.161, 0.0),
          (0.159, -0.62),
          (0.1535, -1.0),
        ])
          v3(s * x, 0.105, z * k * s),
      ],
      v3(0, -1, 0),
      0.142,
      0.01,
      band,
    );
  }

  // Three pouches, a magazine standing in each.
  const w = 0.077, h = 0.128, d = 0.031;
  final pouch = p.art(92, 124, SoftKind.cloth, cloth, (a) {
    final ex = softPadEdge(w, d) * a.w;
    a.light((u, v) => 1.1 - v * 0.28);
    // (Its open top is dark; its lip bound.)
    a.block(-4, -4, a.w + 8, 21, _light(web, -0.6));
    a.strap(-4, 20, a.w + 8, 12, web, thread: thread);
    a.fold(ex + 4, 46, ex + 12, 100, wide: 5, k: 0.16);
    a.fold(a.w - ex - 4, 44, a.w - ex - 10, 96, wide: 5, k: -0.16);
    a.strap(ex, 62, a.w - ex * 2, 13, web);
    a.strap(ex, 88, a.w - ex * 2, 13, web);
    for (final x in [a.w / 2 - 12, a.w / 2 + 12]) {
      for (final y in const [63.0, 89.0]) {
        a.stitch(x, y, x, y + 11, thread, len: 1.6, gap: 1, a: 0.6);
      }
    }
    a.stitch(ex, 38, ex, 116, thread, a: 0.35);
    a.stitch(a.w - ex, 38, a.w - ex, 116, thread, a: 0.35);
    a.light((u, v) => v > 0.8 ? 1 - (v - 0.8) * 1.2 : 1);
  });
  final box = p.art(56, 46, SoftKind.plastic, mag, (a) {
    a.light((u, v) => 1.25 - v * 0.4);
    a.block(4, 4, 48, 6, _light(mag, 0.14), r: 1);
    a.seam(2, 12, 54, 12);
    for (final x in const [16.0, 28.0, 40.0]) {
      a.block(x - 2, 17, 4, 40, _light(mag, -0.35), r: 1.5);
    }
    a.rubbed(2, 3, 54, 3, 0xFF6A6B6C, wide: 2);
  });
  final cap = p.art(46, 20, SoftKind.plastic, _light(mag, 0.08), (a) {
    a.raised(6, 5, 34, 10, _light(mag, 0.16), lift: 1.5);
  });
  const py = 0.076;
  for (final x0 in const [-0.082, 0.0, 0.082]) {
    softPad(
      f,
      w,
      h,
      d,
      (x, y, z) => v3(x0 + x, py + y, face(x0 + x, py + y) + 0.0008 + z),
      pouch,
      boxy: true,
    );
    final at = py + h / 2 + 0.0004;
    final z = face(x0, at) + 0.0035;
    placed(f, xf(ry: x0 * 2.6, at: v3(x0, at, z)), () {
      pbox(f, v3(-0.0265, 0, 0), v3(0.0265, 0.034, 0.0215), box, top: cap);
    });
  }
  // A flat pocket on the chest, a patch on it.
  const aw = 0.158, ah = 0.076, ad = 0.013;
  final admin = p.art(130, 68, SoftKind.cloth, cloth, (a) {
    a.light((u, v) => 1.1 - v * 0.22);
    a.zip(12, 13, 118, 13, web, 0xFF55565A);
    a.block(14, 23, 102, 36, dark, r: 2, as: SoftKind.foam);
    a.seam(14, 23, 116, 23);
    a.seam(14, 59, 116, 59);
    a.raised(38, 27, 54, 28, patch, r: 2, lift: 1.6);
    a.stitch(41, 30, 89, 30, _light(patch, 0.4), a: 0.5);
    a.stitch(41, 52, 89, 52, _light(patch, 0.4), a: 0.5);
    for (final x in const [54.0, 63.0, 72.0]) {
      a.line(x - 4, 36, x + 1, 41, _white, t: 2.2, a: 0.8);
      a.line(x + 1, 41, x - 4, 46, _white, t: 2.2, a: 0.8);
    }
  });
  softPad(
    f,
    aw,
    ah,
    ad,
    (x, y, z) => v3(x, 0.279 + y, face(x, 0.279 + y) + 0.0008 + z),
    admin,
  );
  b.hold = v3(0.074, high + 0.046, 0);
  b.holdRadius = 0.01;
  b.points['front'] = v3(0, 0.279, 0.105);
}

// ------------------------------------------------------------- ammo can

void _beltCan(PlainBuild b) {
  final [paint, ink] = b.c;
  final f = b.s, p = b.soft;
  const rings = [
    SoftRing(0, 0.136, 0.069, power: 9),
    SoftRing(0.004, 0.140, 0.073, power: 9),
    SoftRing(0.150, 0.140, 0.073, power: 9),
    SoftRing(0.153, 0.1435, 0.0765, power: 9),
    SoftRing(0.165, 0.1435, 0.0765, power: 9),
    SoftRing(0.1651, 0.137, 0.070, power: 9),
    SoftRing(0.118, 0.1365, 0.0695, power: 9),
  ];
  // (Down its outside, over its lip and down its inside.)
  const w = 504, h = 134;
  double y(double m) => softDown(rings.sublist(0, 5), m) * 98 + 36;
  final bare = _light(_steel, -0.15);
  final body = p.art(w, h, SoftKind.paint, paint, (a) {
    // (Its middle front is at the middle; its ends a quarter round.)
    a.block(-9, -9, w + 18, 40, _light(paint, -0.45));
    a.light((u, v) => v < 0.3 ? 0.8 : 1.12 - (v - 0.3) * 0.36);
    a.light((u, v) => 0.92 + 0.11 * math.cos((u - 0.5) * 4 * math.pi).abs());
    // The rolled lip, its shade below.
    a.shadow(-9, y(0.163), w + 18, y(0.153) - y(0.163), k: 0.5, blur: 6, dy: 4);
    a.seam(-9, y(0.1525), w + 9, y(0.1525), k: 1.2);
    a.rubbed(-9, y(0.164), w + 9, y(0.164), bare, wide: 2.6);
    // Panels pressed out of its sides.
    for (final (x0, x1) in const [
      (178.0, 326.0),
      (-74.0, 74.0),
      (430.0, 578.0),
    ]) {
      final t = y(0.135), l = y(0.022);
      a.shadow(x0, t, x1 - x0, l - t, r: 9, k: 0.3, blur: 5, dy: 2);
      a.block(x0, t, x1 - x0, l - t, _light(paint, 0.04), r: 9, soft: 1.4);
      a.line(x0 + 8, t + 1, x1 - 8, t + 1, _light(paint, 0.35), a: 0.6, t: 1.6);
      a.line(x0 + 8, l - 1, x1 - 8, l - 1, _light(paint, -0.5), a: 0.6, t: 2);
      a.rubbed(x0 + 8, t + 1, x1 - 8, t + 1, bare, wide: 1.8, a: 0.55);
    }
    // Stencilled.
    a.text('AMMO', 279, y(0.092), 23, ink, a: 0.86);
    a.text('200 LINKED', 279, y(0.053), 8.5, ink, a: 0.8);
    a.print(249, y(0.036), 60, 1, ink);
    a.text('LOT 14', 38, y(0.09), 15, ink, a: 0.8);
    a.rubbed(-9, y(0.004), w + 9, y(0.004), bare, wide: 3);
    // (Its corners rubbed.)
    for (final x in const [166.0, 338.0, 86.0, 418.0]) {
      a.rubbed(x, y(0.15), x, y(0.006), bare, wide: 2.4, a: 0.6);
    }
    a.light((u, v) => v > 0.86 ? 1 - (v - 0.86) * 1.6 : 1);
  });
  // What is seen inside: packing paper and shade.
  final inside = p.art(168, 84, SoftKind.paper, 0xFF7B6A4E, (a) {
    a.light((u, v) {
      final e = math.min(math.min(u, 1 - u) * 2, math.min(v, 1 - v));
      return 0.42 + 0.5 * math.min(1, e * 5);
    });
    _creases(a, 7, 12, k: 0.2, long: 40);
  });
  softSolid(f, rings, body, sides: 20, top: inside, low: body);

  // The lid, open at the left end: its painted outside, its rubber seal.
  const lid = [
    SoftRing(0, 0.139, 0.072, power: 9),
    SoftRing(0.0005, 0.1435, 0.0765, power: 9),
    SoftRing(0.013, 0.1435, 0.0765, power: 9),
    SoftRing(0.017, 0.1385, 0.0715, power: 9),
  ];
  final rim = p.art(300, 14, SoftKind.paint, paint, (a) {
    a.light((u, v) => 1.1 - v * 0.3);
    a.rubbed(-4, 2, 304, 2, bare, wide: 2);
  });
  final outer = p.art(168, 92, SoftKind.paint, paint, (a) {
    a.light((u, v) => 1.08 - (v - 0.5).abs() * 0.2);
    a.shadow(14, 12, 140, 68, r: 9, k: 0.3, blur: 5, dy: 1);
    a.block(14, 12, 140, 68, _light(paint, 0.05), r: 9, soft: 1.4);
    a.line(22, 13, 146, 13, _light(paint, 0.35), a: 0.6, t: 1.6);
    a.rubbed(8, 4, 160, 4, bare, wide: 2.6);
    a.rubbed(8, 88, 160, 88, bare, wide: 2.6);
  });
  final under = p.art(168, 92, SoftKind.paint, _light(paint, -0.12), (a) {
    a.light((u, v) => 1.02 - (u - 0.5).abs() * 0.2);
    // (The seal: a black rubber ring in its channel.)
    a.shadow(5, 5, 158, 82, r: 9, k: 0.35, blur: 3, dy: 0);
    a.block(5, 5, 158, 82, 0xFF232324, r: 9, as: SoftKind.rubber);
    a.block(12, 12, 144, 68, _light(paint, -0.1), r: 7);
    a.shadow(12, 12, 144, 68, r: 7, k: -0.0, blur: 4);
    // A card of its contents, taped in (it reads with the lid up).
    a.raised(48, 24, 72, 44, 0xFFC9BC98, lift: 1.6, as: SoftKind.paper);
    a.print(54, 31, 60, 7, 0xFF3A352C, gap: 5);
  });
  placed(
    f,
    (q) {
      // (Its hinge edge at the can's end, swung up and a little past.)
      const a = 101 * math.pi / 180;
      final x = q.x + 0.1435, y = q.y;
      return v3(
        -0.1495 + x * math.cos(a) - y * math.sin(a),
        0.1705 + x * math.sin(a) + y * math.cos(a),
        q.z,
      );
    },
    () {
      softSolid(f, lid, rim, sides: 20, top: outer, low: under);
      // Its folding handle.
      final wire = p.art(20, 60, SoftKind.steel, _light(_steel, -0.3), (a) {
        a.light((u, v) => 1.2 - (u - 0.5).abs() * 0.7);
      });
      softBand(
        f,
        [
          v3(-0.06, 0.0195, 0),
          v3(-0.055, 0.0235, 0),
          v3(0.055, 0.0235, 0),
          v3(0.06, 0.0195, 0),
        ],
        v3(0, 0, -1),
        0.018,
        0.0035,
        wire,
      );
    },
  );
  final metal = p.art(44, 60, SoftKind.steel, _light(_steel, -0.18), (a) {
    a.light((u, v) => 1.2 - v * 0.4);
    a.raised(8, 6, 28, 14, _light(_steel, -0.05), r: 6, lift: 2);
    a.block(14, 26, 16, 26, _light(_steel, -0.55), r: 5);
    a.rubbed(4, 2, 40, 2, 0xFFB9BCC0, wide: 2);
  });
  // The hinge, and the latch at the other end hanging open.
  pbox(f, v3(-0.1525, 0.154, -0.03), v3(-0.1445, 0.1695, 0.03), metal);
  pbox(f, v3(0.1411, 0.098, -0.022), v3(0.1475, 0.1445, 0.022), metal);
  softBand(
    f,
    [v3(0.1495, 0.128, 0), v3(0.158, 0.112, 0), v3(0.160, 0.078, 0)],
    v3(0, 0, 1),
    0.03,
    0.003,
    metal,
  );

  // The belt: rounds side by side over the lip and down the front.
  final round = p.art(60, 96, SoftKind.brass, 0xFFB08A45, (a) {
    // (Point at the top: the bullet, the neck, the case, its links.)
    a.block(-4, -4, 68, 34, 0xFF9C5F3C);
    a.seam(-4, 30, 64, 30);
    a.light((u, v) => 0.68 + 0.62 * math.pow(math.sin(math.pi * u), 2));
    a.block(-4, 47, 68, 13, _light(_steel, -0.45), as: SoftKind.steel);
    a.block(-4, 70, 68, 11, _light(_steel, -0.45), as: SoftKind.steel);
    a.line(-4, 48, 64, 48, 0xFF9A9DA0, t: 1.4, a: 0.7);
    a.line(-4, 71, 64, 71, 0xFF9A9DA0, t: 1.4, a: 0.7);
    a.seam(-4, 91, 64, 91, k: 1.2);
  });
  final base = p.art(20, 20, SoftKind.brass, 0xFFB8924C, (a) {
    a.disc(10, 10, 8.5, 0xFF9C7A3C);
    a.disc(10, 10, 7.5, 0xFFC2A05C);
    a.disc(10, 10, 3, 0xFF8A6A34);
  });
  const r = 0.0062, gap = 0.0134;
  final path = <Vector3>[
    v3(0, 0.1240, -0.012),
    v3(0, 0.1240, 0.040),
    v3(0, 0.1320, 0.0545),
    v3(0, 0.1600, 0.0655),
    v3(0, 0.1722, 0.0735),
    v3(0, 0.1660, 0.0838),
    v3(0, 0.1535, 0.0832),
    v3(0, 0.1455, 0.0791),
    v3(0, 0.0480, 0.0791),
  ];
  var left = 0.0, n = 0;
  for (var i = 0; i + 1 < path.length; i++) {
    final a = path[i], q = path[i + 1], l = (q - a).length;
    while (left <= l) {
      final at = a + (q - a) * (left / l);
      // (Never quite in line.)
      final off = 0.0011 * math.sin(n * 2.1);
      turned(
        f,
        v3(-0.108 + off, at.y, at.z),
        const [(r, 0), (r, 0.047), (0.0043, 0.0525), (0.0006, 0.0725)],
        round,
        axis: v3(1, 0, 0),
        sides: 6,
        cap0: base,
        cap1: base,
        phase: 0.5,
      );
      left += gap;
      n++;
    }
    left -= l;
  }

  // Cartons standing beside it.
  Tex carton(int c, String s, int ink) => p.art(66, 60, SoftKind.paper, c, (a) {
    a.light((u, v) => 1.06 - v * 0.16);
    a.block(-4, 34, 74, 14, ink, a: 0.85);
    a.text(s, 33, 20, 14, ink, a: 0.9);
    a.text('50', 33, 41, 8, c);
    a.line(-4, 1, 70, 1, _light(c, 0.3), t: 2);
  });
  Tex lidOf(int c) => p.art(66, 34, SoftKind.paper, _light(c, 0.06), (a) {
    a.seam(4, 0, 4, 34, k: 0.8);
    a.seam(62, 0, 62, 34, k: 0.8);
    a.print(14, 10, 38, 4, 0xFF3A352C, gap: 5);
  });
  for (final (x, z, s, c, k, turn) in const [
    (0.0, 0.022, '9 MM', 0xFFA58A5E, 0xFF2F4A6B, 0.05),
    (0.071, 0.024, '12 GA', 0xFFC2B99E, 0xFF8A2F27, -0.04),
    (0.036, -0.036, '45', 0xFF8E8468, 0xFF33352E, 0.02),
  ]) {
    final t = carton(c, s, k);
    placed(f, xf(ry: turn, at: v3(x, 0.1186, z)), () {
      pbox(
        f,
        v3(-0.031, 0, -0.024),
        v3(0.031, 0.056 - z * 0.1, 0.024),
        t,
        top: lidOf(c),
      );
    });
  }
  b.hold = v3(0, 0.165, 0);
  b.holdRadius = 0.0765;
  b.points['front'] = v3(0.03, 0.09, 0.0735);
  b.game['ammo'] = 'any';
  b.game['fits'] = const [
    'pistol',
    'revolver',
    'smallMachineGun',
    'pumpShotgun',
    'sciFiRifle',
  ];
}

// ------------------------------------------------------- adrenaline kit

void _kit(PlainBuild b) {
  final [cloth, trim, cap, label] = b.c;
  final f = b.s, p = b.soft;
  final thread = _light(cloth, 0.4);
  const w = 400;
  List<SoftRing> shell(double deep) => [
    const SoftRing(0, 0.104, 0.064, power: 5),
    const SoftRing(0.005, 0.115, 0.074, power: 5),
    const SoftRing(0.030, 0.1185, 0.0775, power: 5),
    const SoftRing(0.0335, 0.1165, 0.0755, power: 5),
    const SoftRing(0.0336, 0.110, 0.069, power: 5),
    SoftRing(0.0336 - deep, 0.107, 0.066, power: 5),
  ];
  final side = p.art(w, 66, SoftKind.cloth, cloth, (a) {
    // (From inside the rim, over the zip, down to the ground.)
    a.block(-9, -9, w + 18, 26, _light(cloth, -0.45), as: SoftKind.foam);
    a.light((u, v) => 1.1 - v * 0.3);
    a.line(-9, 25, w + 9, 25, trim, t: 9);
    for (var x = 0.0; x < w; x += 3) {
      a.line(x, 21, x, 25, 0xFFA9A9A4, t: 1.5, a: 0.8);
    }
    a.seam(-9, 31, w + 9, 31);
    a.stitch(-2, 35, w + 2, 35, thread, a: 0.5);
    _creases(a, 11, 9, y0: 0.55, k: 0.1, long: 26);
  });
  final foam = p.art(222, 138, SoftKind.foam, 0xFF46484B, (a) {
    a.light((u, v) {
      final e = math.min(math.min(u, 1 - u) * 1.6, math.min(v, 1 - v));
      return 0.6 + 0.45 * math.min(1, e * 6);
    });
    // (Wells cut for what lies in it: deep shade round each.)
    for (final (x, y, l, d) in const [
      (30.0, 84.0, 166.0, 30.0),
      (30.0, 44.0, 166.0, 30.0),
      (28.0, 12.0, 64.0, 24.0),
      (106.0, 10.0, 84.0, 27.0),
    ]) {
      a.block(x, y, l, d, 0xFF2A2B2D, r: 9, soft: 1.5);
      a.line(x + 8, y + d, x + l - 8, y + d, 0xFF75777A, t: 1.6, a: 0.7);
    }
  });
  softSolid(f, shell(0.014), side, sides: 28, top: foam, low: side);

  // The lid, folded back: its net pocket and card inside, its badge out.
  final net = p.art(222, 138, SoftKind.cloth, _light(cloth, -0.1), (a) {
    a.light((u, v) => 1.05 - (v - 0.5).abs() * 0.25);
    // (The hinge edge is at the picture's foot.)
    a.raised(30, 20, 104, 74, _white, lift: 1.6, as: SoftKind.paper);
    a.block(30, 20, 104, 15, 0xFFB2352C, as: SoftKind.paper);
    a.text('ADRENALINE', 82, 27.5, 8, _white);
    a.print(38, 44, 60, 9, 0xFF3A3A3A, gap: 5.4);
    a.cross(118, 58, 18, 6, 0xFFB2352C);
    a.block(12, 78, 198, 60, _light(cloth, -0.35), as: SoftKind.mesh, a: 0.86);
    a.line(12, 78, 210, 78, trim, t: 7);
    a.stitch(14, 78, 208, 78, _light(trim, 0.5), a: 0.6);
    a.raised(152, 26, 44, 34, 0xFF9FB4C0, lift: 1.6, as: SoftKind.paper);
    a.print(157, 34, 34, 4, 0xFF2E4654, gap: 5);
  });
  final back = p.art(222, 118, SoftKind.cloth, cloth, (a) {
    a.light((u, v) => 1.08 - (v - 0.5).abs() * 0.3);
    _creases(a, 17, 8, k: 0.1, long: 40);
    a.raised(86, 34, 50, 50, trim, r: 25, lift: 2);
    a.cross(111, 59, 30, 10, _white);
  });
  placed(
    f,
    (q) {
      // (Hinged along its back, swung up past upright.)
      const a = 108 * math.pi / 180;
      final z = 0.0775 - q.z, y = 0.0336 - q.y;
      return v3(
        q.x,
        0.0345 + z * math.sin(a) + y * math.cos(a),
        -0.0785 + z * math.cos(a) - y * math.sin(a),
      );
    },
    () {
      softSolid(f, shell(0.008), side, sides: 28, top: net, low: back);
    },
  );
  // The cloth hinge.
  final hinge = p.art(80, 16, SoftKind.webbing, trim);
  softBand(
    f,
    [v3(-0.07, 0.0325, -0.0795), v3(0.07, 0.0325, -0.0795)],
    v3(0, 1, 0),
    0.013,
    0.0022,
    hinge,
  );

  // Two injectors: cap, label with a window, the needle end.
  final shot = p.art(64, 150, SoftKind.plastic, label, (a) {
    a.block(-4, -4, 72, 38, cap, as: SoftKind.plastic);
    for (var y = 5.0; y < 30; y += 5) {
      a.seam(-4, y, 68, y, k: 0.7);
    }
    a.block(-4, 112, 72, 46, _light(_white, -0.1), as: SoftKind.plastic);
    a.block(-4, 134, 72, 24, 0xFFC96A2A, as: SoftKind.plastic);
    a.block(-4, 34, 72, 7, _light(cap, -0.4));
    a.block(24, 86, 16, 18, 0xFF6E8790, r: 4);
    a.line(28, 89, 28, 101, 0xFFE6F0F2, t: 2, a: 0.8);
    a.print(8, 50, 48, 7, 0xFF2E2E2E, gap: 4.6);
    a.seam(-4, 112, 68, 112);
    a.light(
      (u, v) =>
          0.74 + 0.42 * math.pow(math.sin(math.pi * u.clamp(0.0, 1.0)), 1.5),
    );
    a.block(28, -4, 3.5, 160, 0xFFFFFFFF, a: 0.2, soft: 1.6);
  });
  final tip = p.art(20, 20, SoftKind.plastic, cap, (a) {
    a.disc(10, 10, 7, _light(cap, 0.12));
  });
  const floor = 0.0336 - 0.014;
  for (final z in const [0.0385, 0.0]) {
    turned(
      f,
      v3(-0.079, floor + 0.0125, z),
      const [
        (0.0075, 0),
        (0.0085, 0.002),
        (0.0085, 0.016),
        (0.0118, 0.018),
        (0.0118, 0.121),
        (0.0098, 0.123),
        (0.0098, 0.156),
        (0.0082, 0.158),
      ],
      shot,
      axis: v3(1, 0, 0),
      sides: 10,
      cap0: tip,
      cap1: tip,
      phase: 0.5,
    );
  }
  // A glass vial and two sealed wipes beside them.
  final glass = p.art(48, 60, SoftKind.plastic, 0xFF8A5A2C, (a) {
    a.block(-4, -4, 56, 16, _light(_steel, 0.1), as: SoftKind.steel);
    a.seam(-4, 12, 52, 12);
    a.block(-4, 26, 56, 24, _white, as: SoftKind.paper);
    a.print(8, 32, 32, 4, 0xFF3A3A3A);
    a.light((u, v) => 0.66 + 0.55 * math.pow(math.sin(math.pi * u), 2));
  });
  turned(
    f,
    v3(-0.077, floor + 0.0112, -0.0405),
    const [
      (0.0105, 0),
      (0.0105, 0.037),
      (0.006, 0.041),
      (0.0075, 0.0415),
      (0.0075, 0.05),
    ],
    glass,
    axis: v3(1, 0, 0),
    sides: 9,
    cap0: tip,
    cap1: tip,
    phase: 0.5,
  );
  final wipe = p.art(76, 34, SoftKind.paper, 0xFFB9C6CB, (a) {
    a.block(-4, 8, 84, 9, 0xFF3E6E8E);
    a.print(8, 23, 58, 2, 0xFF2E4654);
    for (var x = 1.0; x < 76; x += 3) {
      a.line(x, 0, x, 3, 0xFF8FA0A6, a: 0.6);
      a.line(x, 31, x, 34, 0xFF8FA0A6, a: 0.6);
    }
  });
  placed(f, xf(ry: 0.05, at: v3(0.036, floor + 0.0012, -0.0405)), () {
    pbox(f, v3(-0.034, 0, -0.0135), v3(0.034, 0.004, 0.0135), wipe);
  });
  placed(f, xf(ry: -0.12, at: v3(0.04, floor + 0.0066, -0.039)), () {
    pbox(f, v3(-0.034, 0, -0.0135), v3(0.034, 0.004, 0.0135), wipe);
  });
  b.hold = v3(0, 0.017, 0.0775);
  b.holdRadius = 0.017;
  b.points['front'] = v3(0, 0.02, 0.078);
}
