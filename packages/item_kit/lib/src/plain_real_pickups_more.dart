/// The rest of the pickups made for the realistic characters
/// (`plain_real_pickups.dart`): a trauma pouch, a combat helmet, a bare
/// armor plate, a carton of rounds, a case of armor piercing ones, a roll
/// of camouflage net and a ballistic shield.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart' show Facets, Tex;
import 'plain_build.dart';
import 'plain_items.dart';
import 'plain_shapes.dart';
import 'soft_paint.dart';

const _black = 0xFF26272A, _white = 0xFFDAD8D0, _steel = 0xFF8D9196;
const _brass = 0xFFB08A45, _copper = 0xFF9C5F3C, _box = double.infinity;

// c: cloth, strap, cross.
const _pouches = [
  PlainWay('coyote', 'Coyote, red cross', [0xFF8A7352, _black, 0xFFA32F28]),
  PlainWay('green', 'Ranger green, white cross', [0xFF575C46, _black, _white]),
  PlainWay('black', 'Black, red cross', [0xFF34363A, 0xFF232427, 0xFFB0342C]),
  PlainWay('red', 'Red, white cross', [0xFF9A2C27, _black, _white]),
];

// c: shell, rails and pads, patch.
const _helmets = [
  PlainWay('tan', 'Desert tan', [0xFF968260, 0xFF3A3833, 0xFF7A684A]),
  PlainWay('green', 'Ranger green', [0xFF565C45, 0xFF2D2E2B, 0xFF454A37]),
  PlainWay('black', 'Black', [0xFF36383C, 0xFF232427, 0xFF2A2B2E]),
  PlainWay('grey', 'Wolf grey', [0xFF777B7F, 0xFF33353A, 0xFF5F6367]),
];

// c: cover, label, print.
const _plates = [
  PlainWay('black', 'Black', [0xFF36373A, _white, 0xFF2B2B2B]),
  PlainWay('tan', 'Tan', [0xFF94805F, 0xFFD9CFB4, 0xFF40362A]),
  PlainWay('green', 'Green', [0xFF555A44, 0xFFC9C6AC, 0xFF2C2F24]),
];

// c: card, print, tray.
const _cartons = [
  PlainWay('kraft', 'Plain card', [0xFFA58A62, 0xFF2E2B27, 0xFF3A3B3E]),
  PlainWay('white', 'White and red', [0xFFCFCABC, 0xFF97302A, 0xFFB7B3A6]),
  PlainWay('green', 'Olive', [0xFF666B4B, 0xFFD2B85A, 0xFF33342F]),
];

// c: case, bullets' tips, label.
const _apCases = [
  PlainWay('black', 'Black case, black tips', [
    0xFF323438,
    0xFF1F1F21,
    0xFFC99A2E,
  ]),
  PlainWay('green', 'Green case, green tips', [
    0xFF4D5340,
    0xFF3F7A48,
    0xFFD6D2C2,
  ]),
  PlainWay('tan', 'Tan case, red tips', [0xFF8F7C5B, 0xFFA5342B, 0xFF36302A]),
];

// c: net, two blots, straps.
const _camos = [
  PlainWay('woodland', 'Woodland', [
    0xFF5C6340,
    0xFF343B29,
    0xFF6B5337,
    0xFF2E2F27,
  ]),
  PlainWay('desert', 'Desert', [
    0xFFA48E67,
    0xFF7E6747,
    0xFFBBAB87,
    0xFF4A4030,
  ]),
  PlainWay('snow', 'Snow', [0xFFC9CCCB, 0xFF8D9496, 0xFFE2E3E0, 0xFF5B6064]),
  PlainWay('city', 'City grey', [
    0xFF74787A,
    0xFF45494D,
    0xFF9A9C9B,
    0xFF2B2D30,
  ]),
];

// c: face, edge, stripe.
const _shields = [
  PlainWay('black', 'Black', [0xFF313337, 0xFF1E1F21, 0xFFB7B4AA]),
  PlainWay('olive', 'Olive', [0xFF545A42, 0xFF292B24, 0xFFB79A46]),
  PlainWay('navy', 'Navy', [0xFF2E3B52, 0xFF1D2026, 0xFFB9BDC2]),
];

/// The rest of them.
const moreRealKinds = [
  PlainKind(
    'traumaPouch',
    'Trauma pouch',
    'pickup',
    'heal',
    'cloth',
    _pouches,
    note: 'A belt pouch with a tourniquet: a little health',
    rarity: 2,
    realistic: true,
  ),
  PlainKind(
    'combatHelmet',
    'Combat helmet',
    'pickup',
    'armor',
    'plastic',
    _helmets,
    note: 'Cut high over the ears, rails on its sides: a little armor',
    rarity: 2,
    realistic: true,
  ),
  PlainKind(
    'ceramicPlate',
    'Armor plate, bare',
    'pickup',
    'armor',
    'cloth',
    _plates,
    note: 'One plate out of its carrier: some armor',
    rarity: 2,
    realistic: true,
  ),
  PlainKind(
    'ammoCarton',
    'Carton of rounds',
    'pickup',
    'ammo',
    'paper',
    _cartons,
    note: 'An opened carton, its rounds in rows',
    realistic: true,
  ),
  PlainKind(
    'apRounds',
    'Armor piercing rounds',
    'pickup',
    'power',
    'plastic',
    _apCases,
    note: 'Marked bullets in a hard case: hits harder',
    rarity: 4,
    realistic: true,
  ),
  PlainKind(
    'camoRoll',
    'Camouflage net, rolled',
    'pickup',
    'power',
    'cloth',
    _camos,
    note: 'A net with leaves, strapped in a roll: unseen',
    rarity: 3,
    realistic: true,
  ),
  PlainKind(
    'ballisticShield',
    'Ballistic shield',
    'pickup',
    'power',
    'plastic',
    _shields,
    note: 'A bowed shield with a window: nothing hurts',
    rarity: 4,
    realistic: true,
  ),
];

final Map<String, void Function(PlainBuild b)> moreRealBuilders = {
  'traumaPouch': _pouch,
  'combatHelmet': _helmet,
  'ceramicPlate': _plate,
  'ammoCarton': _carton,
  'apRounds': _piercing,
  'camoRoll': _camo,
  'ballisticShield': _shield,
};

/// A band closed into a loop through [path].
void _loop(
  Facets f,
  List<Vector3> path,
  Vector3 side,
  double wide,
  double thick,
  Tex t,
) {
  final s = side.normalized(), n = path.length;
  final out = [
    for (var i = 0; i < n; i++)
      s
          .cross((path[(i + 1) % n] - path[(i - 1) % n]).normalized())
          .normalized(),
  ];
  Vector3 at(double v, double a, double o) {
    final i = (v * n).round() % n;
    return path[i] + s * (wide * a) + out[i] * (thick * o);
  }

  softSheet(f, 1, n, (u, v) => at(v, u - 0.5, 0.5), t, flip: true);
  softSheet(f, 1, n, (u, v) => at(v, u - 0.5, -0.5), t);
  for (final e in const [-0.5, 0.5]) {
    softSheet(
      f,
      1,
      n,
      (u, v) => at(v, e, u - 0.5),
      t,
      uv: (u, v) => (e < 0 ? u * 0.08 : 1 - u * 0.08, v),
      flip: e < 0,
    );
  }
}

// --------------------------------------------------------- trauma pouch

void _pouch(PlainBuild b) {
  final [cloth, strap, sign] = b.c;
  final f = b.s, p = b.soft;
  const sides = 20;
  const rings = [
    SoftRing(0, 0.066, 0.026, power: 5),
    SoftRing(0.007, 0.075, 0.034, power: 5),
    SoftRing(0.05, 0.079, 0.038, power: 4.5),
    SoftRing(0.12, 0.078, 0.036, power: 4.5),
    SoftRing(0.162, 0.074, 0.031, power: 4.5),
    SoftRing(0.176, 0.066, 0.022, power: 4),
  ];
  final thread = softShade(cloth, 0.35);
  const w = 504, h = 230;
  double y(double m) => softDown(rings, m) * h;
  final body = p.art(w, h, SoftKind.cloth, cloth, (a) {
    a.light((u, v) => 1.1 - v * 0.26);
    a.light((u, v) => 0.92 + 0.11 * math.cos((u - 0.5) * 4 * math.pi).abs());
    softCreases(a, 41, 22, k: 0.12, long: 60, wide: 9);
    // The zip round its sides, bound each way.
    for (final x in const [118.0, 386.0]) {
      a.zip(x, y(0.17), x, y(0.012), softShade(cloth, -0.3), 0xFF55565A);
      a.stitch(x - 13, 0, x - 13, h * 1.0, thread, a: 0.4);
      a.stitch(x + 13, 0, x + 13, h * 1.0, thread, a: 0.4);
    }
    // The flap over the front, its lower edge bound.
    final e = y(0.098);
    a.shadow(150, e - 18, 204, 18, k: 0.5, blur: 9, dy: 5);
    a.block(150, -9, 204, e + 9, cloth, r: 3);
    a.light((u, v) => (u - 0.5).abs() < 0.2 && v * h < e ? 1.05 - v * 0.2 : 1);
    a.line(152, e, 352, e, softShade(cloth, -0.35), t: 7);
    a.stitch(154, e - 8, 350, e - 8, thread, a: 0.5);
    a.seam(152, 0, 152, e);
    a.seam(352, 0, 352, e);
    // The sign on it.
    a.raised(225, 30, 54, 54, softShade(cloth, -0.45), r: 4, lift: 2);
    a.stitch(229, 34, 275, 34, sign, a: 0.35);
    a.stitch(229, 80, 275, 80, sign, a: 0.35);
    a.cross(252, 57, 36, 12, sign);
    // Webbing across the back, sewn down.
    for (final m in const [0.135, 0.095, 0.055]) {
      a.strap(-9, y(m), 111, 22, strap, thread: softShade(strap, 0.4));
      a.strap(402, y(m), 111, 22, strap, thread: softShade(strap, 0.4));
    }
    a.light((u, v) => v > 0.82 ? 1 - (v - 0.82) * 1.4 : 1);
  });
  final top = p.art(130, 46, SoftKind.cloth, cloth, (a) {
    a.light((u, v) => 1.1 - (v - 0.5).abs() * 0.2);
    a.seam(0, 23, 130, 23, k: 0.6);
    a.strap(40, 14, 50, 18, strap, thread: softShade(strap, 0.4));
  });
  softSolid(f, rings, body, sides: sides, top: top, low: top);

  // A tourniquet held across its lower front by two loops.
  double z(double x, double m) => softReach(rings, sides, m, x);
  final belt = p.art(34, 150, SoftKind.webbing, softShade(_black, -0.1), (a) {
    a.stitch(4, 0, 4, 150, 0xFF6A6B6E, a: 0.4);
    a.stitch(30, 0, 30, 150, 0xFF6A6B6E, a: 0.4);
    a.block(-4, 62, 42, 26, 0xFFC9C6BC, as: SoftKind.paper);
    a.line(5, 68, 5, 82, 0xFF3A3A3A, a: 0.6);
    a.line(28, 66, 28, 84, 0xFF3A3A3A, a: 0.6);
  });
  softBand(
    f,
    [
      for (final x in const [-0.066, -0.05, -0.017, 0.017, 0.05, 0.066])
        v3(x, 0.052, z(x, 0.052) + 0.0045),
    ],
    v3(0, -1, 0),
    0.036,
    0.007,
    belt,
  );
  // (Its rod.)
  final rod = p.art(24, 110, SoftKind.plastic, 0xFF38393C, (a) {
    a.light((u, v) => 0.7 + 0.6 * math.sin(math.pi * u.clamp(0.0, 1.0)));
    for (var y = 6.0; y < 30; y += 6) {
      a.seam(0, y, 24, y, k: 0.7);
      a.seam(0, 110 - y, 24, 110 - y, k: 0.7);
    }
  });
  turned(
    f,
    v3(-0.045, 0.052, z(0, 0.052) + 0.0135),
    const [(0.0038, 0), (0.0052, 0.004), (0.0052, 0.086), (0.0038, 0.09)],
    rod,
    axis: v3(1, 0, 0),
    sides: 7,
    cap0: rod,
    cap1: rod,
    phase: 0.5,
  );
  final keep = p.art(26, 60, SoftKind.webbing, strap, (a) {
    a.stitch(3, 0, 3, 60, softShade(strap, 0.45), a: 0.45);
    a.stitch(23, 0, 23, 60, softShade(strap, 0.45), a: 0.45);
  });
  for (final x in const [-0.034, 0.034]) {
    final o = z(x, 0.052);
    softBand(
      f,
      [
        v3(x, 0.0785, z(x, 0.0785) + 0.001),
        v3(x, 0.071, o + 0.0125),
        v3(x, 0.058, o + 0.021),
        v3(x, 0.046, o + 0.021),
        v3(x, 0.033, o + 0.0125),
        v3(x, 0.0255, z(x, 0.0255) + 0.001),
      ],
      v3(1, 0, 0),
      0.015,
      0.0024,
      keep,
    );
  }
  // Shears down one side, their two rings up.
  final grip = p.art(20, 120, SoftKind.plastic, 0xFFB8562B, (a) {
    a.light((u, v) => 1.1 - (u - 0.5).abs() * 0.4);
  });
  for (final k in const [-1.0, 1.0]) {
    final x = softReach(rings, sides, 0.12, 0, toEnd: true) + 0.0065;
    _loop(
      f,
      [
        for (var i = 0; i < 8; i++)
          v3(
            x,
            0.143 + 0.0165 * math.cos(i * math.pi / 4),
            k * 0.0128 + 0.0105 * math.sin(i * math.pi / 4),
          ),
      ],
      v3(1, 0, 0),
      0.006,
      0.0045,
      grip,
    );
  }
  final sleeve = p.art(66, 130, SoftKind.webbing, strap, (a) {
    a.light((u, v) => 1.1 - v * 0.3);
    a.stitch(6, 6, 60, 6, softShade(strap, 0.45), a: 0.5);
    a.stitch(8, 6, 8, 124, softShade(strap, 0.45), a: 0.4);
    a.stitch(58, 6, 58, 124, softShade(strap, 0.45), a: 0.4);
  });
  softPad(
    f,
    0.036,
    0.1,
    0.013,
    (x, y, d) => v3(
      softReach(rings, sides, 0.0765 + y, x, toEnd: true) + 0.0006 + d,
      0.0765 + y,
      -x,
    ),
    sleeve,
    boxy: true,
  );
  b.hold = v3(0, 0.17, 0);
  b.holdRadius = 0.022;
  b.points['front'] = v3(0, 0.1, 0.037);
}

// -------------------------------------------------------- combat helmet

void _helmet(PlainBuild b) {
  final [shell, dark, patch] = b.c;
  final f = b.s, p = b.soft;
  const mid = 0.05, high = 0.118, wide = 0.112, deep = 0.137;
  // Its rim: down at the brow and the nape, up over the ears.
  double rim(double a) {
    final s = math.pow(math.sin(a).abs(), 5).toDouble();
    return 0.0 + 0.062 * s + (math.cos(a) < 0 ? 0 : 0.004 * (1 - s));
  }

  Vector3 at(double a, double v, double k) {
    final last = math.acos(((rim(a) - mid) / high).clamp(-1.0, 1.0));
    final t = v * last, s = math.pow(math.sin(t), 0.92).toDouble();
    return v3(
      math.sin(a) * s * wide * k,
      mid + math.cos(t) * high * k + (1 - k) * (rim(a) - mid) * v,
      math.cos(a) * s * deep * k,
    );
  }

  const n = 20, rows = 6;
  // (Laid out as seen from above, its front down.)
  (double, double) flat(double u, double v) {
    final a = u * 2 * math.pi;
    return (0.5 + math.sin(a) * v * 0.5, 0.5 + math.cos(a) * v * 0.5);
  }

  final out = p.art(290, 290, SoftKind.plastic, shell, (a) {
    a.light((u, v) {
      final r = math.sqrt(math.pow(u - 0.5, 2) + math.pow(v - 0.5, 2)) * 2;
      return 1.1 - r * r * 0.24;
    });
    // Rough paint, hook-and-loop on the crown, front and sides.
    void loop(double x, double y, double w, double h) {
      a.shadow(x, y, w, h, r: 5, k: 0.35, blur: 4);
      a.block(x, y, w, h, patch, r: 5, as: SoftKind.foam);
      a.stitch(x + 4, y + 4, x + w - 4, y + 4, softShade(patch, 0.3), a: 0.25);
    }

    loop(118, 92, 54, 70);
    loop(118, 40, 54, 38);
    loop(66, 104, 34, 62);
    loop(190, 104, 34, 62);
    loop(104, 196, 82, 26);
    for (final (x, y) in const [
      (145.0, 252.0),
      (56.0, 196.0),
      (234.0, 196.0),
      (52.0, 84.0),
      (238.0, 84.0),
    ]) {
      a.shadow(x - 4, y - 4, 8, 8, r: 4, k: 0.5, blur: 4);
      a.disc(x, y, 4, softShade(dark, 0.12));
      a.line(x - 2, y - 2, x + 2, y + 2, softShade(dark, -0.6), t: 1.3);
    }
    for (final (x0, y0, x1, y1) in const [
      (80.0, 230.0, 104.0, 240.0),
      (196.0, 60.0, 214.0, 72.0),
      (130.0, 176.0, 160.0, 181.0),
    ]) {
      a.rubbed(x0, y0, x1, y1, softShade(shell, 0.4), wide: 2, a: 0.5);
    }
  });
  final lining = p.art(150, 150, SoftKind.foam, softShade(dark, -0.2), (a) {
    a.light((u, v) => 0.85);
    for (final (x, y, w, h) in const [
      (55.0, 55.0, 40.0, 40.0),
      (50.0, 104.0, 50.0, 26.0),
      (50.0, 20.0, 50.0, 26.0),
      (18.0, 54.0, 26.0, 42.0),
      (106.0, 54.0, 26.0, 42.0),
    ]) {
      a.raised(x, y, w, h, softShade(dark, 0.08), r: 8, lift: 4);
    }
  });
  final bound = p.art(16, 200, SoftKind.rubber, softShade(dark, -0.1));
  softSheet(f, n, rows, (u, v) => at(u * 2 * math.pi, v, 1), out, uv: flat);
  softSheet(
    f,
    n,
    rows,
    (u, v) => at(u * 2 * math.pi, v, 0.93),
    lining,
    uv: flat,
    flip: true,
  );
  softSheet(
    f,
    n,
    1,
    (u, k) => at(u * 2 * math.pi, 1, 1 - k * 0.07),
    bound,
    uv: (u, k) => (k, u),
  );
  // A rail along each side over the ear, slotted.
  final rail = p.art(30, 150, SoftKind.plastic, dark, (a) {
    a.light((u, v) => 1.2 - (u - 0.5).abs() * 0.5);
    for (var y = 14.0; y < 140; y += 13) {
      a.block(9, y, 12, 6, softShade(dark, -0.5), r: 1.5);
    }
    a.rubbed(2, 0, 2, 150, softShade(dark, 0.4), wide: 1.6);
  });
  for (final s in const [-1.0, 1.0]) {
    softBand(
      f,
      [
        for (final d in const [-0.62, -0.3, 0.0, 0.3, 0.62])
          () {
            final q = at(s * (math.pi / 2 - d), 0.86, 1);
            return q + v3(q.x / wide, 0.15, q.z / deep).normalized() * 0.0045;
          }(),
      ],
      v3(0, s, 0),
      0.026,
      0.008,
      rail,
    );
  }
  // The mount on its brow, with its lens clip.
  final mount = p.art(56, 56, SoftKind.plastic, dark, (a) {
    a.light((u, v) => 1.25 - v * 0.4);
    a.raised(13, 8, 30, 40, softShade(dark, 0.1), r: 4, lift: 2.5);
    a.block(20, 16, 16, 24, softShade(dark, -0.55), r: 2);
    for (final (x, y) in const [(7.0, 48.0), (49.0, 48.0), (28.0, 4.0)]) {
      a.disc(x, y, 2.6, 0xFF7C7F83);
    }
  });
  final brow = at(0, 0.8, 1), over = at(0, 0.55, 1);
  final lean = math.atan2(over.z - brow.z, over.y - brow.y);
  placed(f, xf(rx: lean, at: (brow + over) / 2), () {
    pbox(f, v3(-0.021, -0.021, 0.0015), v3(0.021, 0.021, 0.011), mount);
  });
  // The chin strap, hanging inside from both ears to its cup.
  final web = p.art(22, 120, SoftKind.webbing, dark, (a) {
    a.stitch(3, 0, 3, 120, softShade(dark, 0.5), a: 0.4);
    a.stitch(19, 0, 19, 120, softShade(dark, 0.5), a: 0.4);
    a.raised(1, 44, 20, 24, softShade(dark, 0.15), r: 2, as: SoftKind.plastic);
  });
  softBand(
    f,
    [
      v3(-0.1035, 0.066, 0.01),
      v3(-0.098, 0.036, 0.022),
      v3(-0.082, 0.0105, 0.036),
      v3(-0.045, 0.0022, 0.05),
      v3(0, 0.0014, 0.056),
      v3(0.045, 0.0022, 0.05),
      v3(0.082, 0.0105, 0.036),
      v3(0.098, 0.036, 0.022),
      v3(0.1035, 0.066, 0.01),
    ],
    v3(0, 0, 1),
    0.02,
    0.0026,
    web,
  );
  b.hold = v3(0, 0.06, 0.13);
  b.holdRadius = 0.01;
  b.points['front'] = v3(0, 0.08, 0.135);
}

// --------------------------------------------------------- armor plate

void _plate(PlainBuild b) {
  final [cover, label, ink] = b.c;
  final f = b.s, p = b.soft;
  const high = 0.305, thick = 0.024;
  double half(double y) {
    if (y < 0.012) return 0.115 + y / 0.012 * 0.01;
    if (y < 0.215) return 0.125;
    final t = (y - 0.215) / (high - 0.215);
    return 0.125 - 0.052 * t;
  }

  // (Rows where its outline turns.)
  const ys = [1.0, 0.975, 0.85, 0.705, 0.52, 0.34, 0.17, 0.04, 0.0];
  const rows = 8;
  Vector3 at(double u, double v, double z) {
    final y = ys[(v * rows).round()] * high, x = (u * 2 - 1) * half(y);
    final e = y / high;
    // (Bowed both ways, its edges a little thinner than its middle.)
    final bow = 0.036 - 2.1 * x * x - 0.010 * math.pow(e * 2 - 1, 2);
    final edge = math.max(
      math.pow((u * 2 - 1).abs(), 6),
      math.pow((v * 2 - 1).abs(), 8),
    );
    return v3(x, y, bow - (z < 0.5 ? edge * 0.004 : thick));
  }

  double down(double v) => 1 - ys[(v * rows).round()];
  Tex art(bool front) => p.art(210, 250, SoftKind.cloth, cover, (a) {
    a.light((u, v) => 1.12 - v * 0.2 - math.pow(u * 2 - 1, 4) * 0.14);
    softCreases(a, front ? 51 : 52, 9, k: 0.06, long: 60, wide: 9);
    // Its cover folded and taped round the edge.
    for (final (x0, x1) in const [(14.0, 14.0), (196.0, 196.0)]) {
      a.seam(x0, 60, x1, 240, k: 0.7);
    }
    a.seam(14, 238, 196, 238, k: 0.7);
    a.rubbed(4, 70, 4, 246, softShade(cover, 0.45), wide: 3, a: 0.45);
    a.rubbed(206, 70, 206, 246, softShade(cover, 0.45), wide: 3, a: 0.45);
    a.rubbed(8, 247, 202, 247, softShade(cover, 0.45), wide: 3, a: 0.5);
    if (front) {
      a.text('STRIKE FACE', 105, 62, 13, label, a: 0.8);
      a.line(56, 76, 154, 76, label, t: 1.6, a: 0.6);
      // The maker's label, stuck on and lifting at a corner.
      a.raised(45, 100, 120, 84, label, r: 2, lift: 2, as: SoftKind.paper);
      a.text('LEVEL 4', 105, 116, 15, ink);
      a.line(52, 130, 158, 130, ink, t: 1.4, a: 0.7);
      a.print(54, 140, 60, 8, ink, gap: 5);
      for (var x = 124.0; x < 156; x += 3.2) {
        a.line(x, 140, x, 164, ink, t: x % 2 < 1 ? 1.8 : 1, a: 0.85);
      }
      a.text('SIZE M', 140, 174, 8, ink);
      // One knock it has taken.
      a.glow(158, 212, 15, 13, -0.5);
      a.disc(157, 211, 3.5, 0xFF6F7174, a: 0.8);
      a.glow(153, 207, 7, 5, 0.3);
    } else {
      a.text('BODY SIDE', 105, 70, 13, label, a: 0.7);
      a.print(62, 100, 86, 7, label, gap: 7);
    }
    a.light((u, v) => v > 0.85 ? 1 - (v - 0.85) * 1.2 : 1);
  });
  final front = art(true), back = art(false);
  final edge = p.art(24, 160, SoftKind.cloth, softShade(cover, -0.12), (a) {
    a.rubbed(3, 0, 3, 160, softShade(cover, 0.45), wide: 2, a: 0.5);
    a.seam(14, 0, 14, 160, k: 0.7);
  });
  const cols = 8;
  softSheet(
    f,
    cols,
    rows,
    (u, v) => at(u, v, 0),
    front,
    uv: (u, v) => (u, down(v)),
  );
  softSheet(
    f,
    cols,
    rows,
    (u, v) => at(u, v, 1),
    back,
    uv: (u, v) => (1 - u, down(v)),
    flip: true,
  );
  for (final u in const [0.0, 1.0]) {
    softSheet(f, 1, rows, (k, v) => at(u, v, k), edge, flip: u < 0.5);
  }
  for (final v in const [0.0, 1.0]) {
    softSheet(
      f,
      cols,
      1,
      (u, k) => at(u, v, k),
      edge,
      flip: v < 0.5,
      uv: (u, k) => (k, u),
    );
  }
  b.hold = v3(0.115, 0.15, 0);
  b.holdRadius = 0.012;
  b.points['front'] = v3(0, 0.15, 0.036);
}

// ------------------------------------------------------ carton of rounds

void _carton(PlainBuild b) {
  final [card, ink, tray] = b.c;
  final f = b.s, p = b.soft;
  const hx = 0.083, hz = 0.052, high = 0.068, wall = 0.0025;
  const floor = 0.047;
  const rings = [
    SoftRing(0, hx, hz, power: _box),
    SoftRing(high, hx, hz, power: _box),
    SoftRing(high + 0.0002, hx - wall, hz - wall, power: _box),
    SoftRing(floor, hx - wall, hz - wall, power: _box),
  ];
  // (A quarter for each side: left, front, right, back.)
  const h = 150;
  double y(double m) => softDown(rings.sublist(0, 2), m) * 106 + 43;
  final side = p.art(504, h, SoftKind.paper, card, (a) {
    a.light((u, v) => v < 0.28 ? 0.68 : 1.1 - (v - 0.28) * 0.2);
    for (var i = 0; i <= 4; i++) {
      final x = i * 126.0;
      a.rubbed(x, 44, x, 150, softShade(card, 0.4), wide: 2.4, a: 0.6);
    }
    for (final x in const [126.0, 378.0]) {
      a.block(x, y(0.022), 126, 60, ink, a: 0.88);
      a.text('CENTER FIRE', x + 63, y(0.054), 12, ink, wide: 0.6, a: 0.9);
      a.text('50 ROUNDS', x + 63, y(0.034), 15, ink, wide: 0.6, a: 0.9);
      a.print(x + 18, y(0.014), 90, 2, card, gap: 6);
    }
    for (final x in const [0.0, 252.0]) {
      a.block(x, y(0.022), 126, 60, ink, a: 0.88);
      a.text('9 MM', x + 63, y(0.045), 30, ink, wide: 0.7, a: 0.9);
      a.print(x + 34, y(0.014), 60, 2, card, gap: 6);
    }
    a.line(-9, y(0.0675), 513, y(0.0675), softShade(card, 0.35), t: 2);
    a.fold(140, 130, 190, 88, wide: 5, k: 0.12);
    a.light((u, v) => v > 0.88 ? 1 - (v - 0.88) * 1.6 : 1);
  });
  const nx = 8, nz = 5;
  const gx = (hx - wall) * 2 / (nx + 0.4), gz = (hz - wall) * 2 / (nz + 0.4);
  double cx(int i) => (i - (nx - 1) / 2) * gx;
  double cz(int j) => (j - (nz - 1) / 2) * gz;
  final inner = p.art(210, 130, SoftKind.plastic, tray, (a) {
    a.light((u, v) {
      final e = math.min(math.min(u, 1 - u) * 1.6, math.min(v, 1 - v));
      return 0.72 + 0.3 * math.min(1, e * 6);
    });
    for (var i = 0; i < nx; i++) {
      for (var j = 0; j < nz; j++) {
        final x = (cx(i) / (hx - wall) / 2 + 0.5) * 210;
        final y = (cz(j) / (hz - wall) / 2 + 0.5) * 130;
        a.glow(x, y + 1, 15, 15, -0.75);
      }
    }
  });
  final low = p.art(60, 40, SoftKind.paper, softShade(card, -0.15));
  softSolid(f, rings, side, sides: 4, top: inner, low: low);
  // The rounds, heads up; a few are gone.
  final brass = p.art(30, 34, SoftKind.brass, _brass, (a) {
    a.light(
      (u, v) => 0.7 + 0.6 * math.pow(math.sin(math.pi * u.clamp(0.0, 1.0)), 2),
    );
    a.seam(-4, 9, 34, 9, k: 1.4);
  });
  final head = p.art(34, 34, SoftKind.brass, 0xFFBE9A56, (a) {
    a.disc(17, 17, 15, 0xFFC7A462);
    a.glow(12, 11, 13, 13, 0.3);
    a.disc(17, 17, 7, 0xFF8F7038);
    a.disc(17, 17, 6, 0xFFC09B58);
    a.disc(17, 17, 2, 0xFF8F7038);
  });
  const gone = {6, 7, 15, 38, 39, 31};
  for (var i = 0; i < nx; i++) {
    for (var j = 0; j < nz; j++) {
      if (gone.contains(j * nx + i)) continue;
      turned(
        f,
        v3(cx(i), floor + 0.0004, cz(j)),
        [(0.0072, 0), (0.0072, 0.0135 + 0.0004 * ((i * 3 + j * 5) % 4))],
        brass,
        sides: 7,
        cap0: brass,
        cap1: head,
        end0: false,
      );
    }
  }
  // Its lid: flaps folded back, the long one torn along its front.
  final flap = p.art(150, 62, SoftKind.paper, softShade(card, 0.04), (a) {
    a.light((u, v) => 1.05 - v * 0.14);
    a.seam(0, 57, 150, 57, k: 0.8);
    a.fold(20, 50, 60, 12, wide: 5, k: 0.14);
    a.print(30, 20, 90, 3, ink, gap: 7);
  });
  final plain = p.art(60, 34, SoftKind.paper, softShade(card, -0.04), (a) {
    a.seam(0, 30, 60, 30, k: 0.7);
  });
  placed(f, xf(rx: -0.5, at: v3(0, high + 0.0006, -hz + 0.001)), () {
    pbox(
      f,
      v3(-hx + 0.001, 0, -0.0009),
      v3(hx - 0.001, 0.062, 0.0009),
      flap,
      top: low,
      bottom: low,
      left: low,
      right: low,
    );
  });
  for (final s in const [-1.0, 1.0]) {
    placed(f, xf(rz: -s * 2.15, at: v3(s * (hx + 0.0014), high, 0)), () {
      pbox(
        f,
        v3(-0.0009, 0, -hz + 0.004),
        v3(0.0009, 0.034, hz - 0.004),
        plain,
      );
    });
  }
  // Two rounds rolled out against its front.
  final whole = p.art(34, 84, SoftKind.brass, _brass, (a) {
    a.block(-4, -4, 42, 36, _copper);
    a.seam(-4, 32, 38, 32);
    a.seam(-4, 78, 38, 78, k: 1.3);
    a.light(
      (u, v) =>
          0.68 + 0.62 * math.pow(math.sin(math.pi * u.clamp(0.0, 1.0)), 2),
    );
  });
  for (final (x, z, turn) in const [
    (0.008, hz + 0.0062, 0.0),
    (0.034, hz + 0.0178, 3.1),
  ]) {
    turned(
      f,
      v3(x, 0.0052, z),
      const [(0.0054, 0), (0.0054, 0.019), (0.0048, 0.0245), (0.0018, 0.0295)],
      whole,
      axis: v3(math.cos(turn), 0, -math.sin(turn)),
      sides: 7,
      cap0: head,
      cap1: whole,
      phase: 0.5,
    );
  }
  b.hold = v3(0, 0.034, 0);
  b.holdRadius = 0.034;
  b.points['front'] = v3(0, 0.034, hz);
  b.game['ammo'] = 'any';
  b.game['fits'] = const [
    'pistol',
    'revolver',
    'smallMachineGun',
    'pumpShotgun',
    'sciFiRifle',
  ];
}

// -------------------------------------------------- armor piercing rounds

void _piercing(PlainBuild b) {
  final [shell, tip, label] = b.c;
  final f = b.s, p = b.soft;
  const sides = 20;
  List<SoftRing> tray(double high, double deep) => [
    const SoftRing(0, 0.098, 0.062, power: 8),
    const SoftRing(0.004, 0.104, 0.068, power: 8),
    SoftRing(high - 0.007, 0.106, 0.070, power: 8),
    SoftRing(high - 0.0065, 0.110, 0.074, power: 8),
    SoftRing(high, 0.110, 0.074, power: 8),
    SoftRing(high + 0.0002, 0.100, 0.064, power: 8),
    SoftRing(high - deep, 0.099, 0.063, power: 8),
  ];
  Tex round(List<SoftRing> r, double high) =>
      p.art(500, 72, SoftKind.plastic, shell, (a) {
        final lip = softDown(r, high) * 72, under = softDown(r, high - 0.007);
        a.light((u, v) => 1.12 - v * 0.3);
        a.block(-9, -9, 518, lip * 0.75 + 9, softShade(shell, -0.4));
        a.shadow(-9, under * 72 - 6, 518, 6, k: 0.5, blur: 5, dy: 3);
        a.rubbed(
          -9,
          softDown(r, high - 0.0065) * 72,
          509,
          softDown(r, high - 0.0065) * 72,
          softShade(shell, 0.4),
          wide: 2,
        );
        // Ribs moulded round it.
        for (var x = 6.0; x < 500; x += 25) {
          a.raised(x, under * 72 + 6, 9, 40, softShade(shell, 0.05), lift: 2);
        }
      });
  final base = tray(0.040, 0.012), top = tray(0.030, 0.022);
  final low = round(base, 0.040), lid = round(top, 0.030);
  const nx = 5, nz = 3, gx = 0.0355, gz = 0.0365;
  double cx(int i) => (i - (nx - 1) / 2) * gx;
  double cz(int j) => (j - (nz - 1) / 2) * gz;
  final foam = p.art(200, 128, SoftKind.foam, 0xFF494B4E, (a) {
    a.light((u, v) {
      final e = math.min(math.min(u, 1 - u) * 1.6, math.min(v, 1 - v));
      return 0.66 + 0.42 * math.min(1, e * 6);
    });
    for (var i = 0; i < nx; i++) {
      for (var j = 0; j < nz; j++) {
        final x = (cx(i) / 0.198 + 0.5) * 200, y = (cz(j) / 0.126 + 0.5) * 128;
        a.glow(x, y + 2, 14, 14, -0.8);
      }
    }
  });
  final under = p.art(100, 64, SoftKind.plastic, softShade(shell, -0.1));
  softSolid(f, base, low, sides: sides, top: foam, low: under);

  final card = p.art(200, 128, SoftKind.foam, 0xFF3F4144, (a) {
    a.light((u, v) => 1.02 - (v - 0.5).abs() * 0.3);
    // (Eggbox foam behind a card.)
    for (var y = 6.0; y < 128; y += 17) {
      for (var x = 6.0; x < 200; x += 17) {
        a.glow(x + 5, y + 5, 9, 9, 0.16);
        a.glow(x + 13, y + 13, 7, 7, -0.3);
      }
    }
    a.raised(46, 26, 108, 74, 0xFFCFC9B6, r: 2, lift: 2.5, as: SoftKind.paper);
    a.block(46, 26, 108, 20, tip, as: SoftKind.paper);
    a.text('ARMOR', 100, 36, 13, _white);
    a.text('PIERCING', 100, 58, 14, 0xFF2D2B28);
    a.print(56, 73, 88, 4, 0xFF3A3A3A, gap: 6);
  });
  final outer = p.art(210, 138, SoftKind.plastic, shell, (a) {
    a.light((u, v) => 1.1 - (v - 0.5).abs() * 0.26);
    a.raised(18, 16, 174, 106, softShade(shell, 0.05), r: 8, lift: 3);
    a.block(58, 46, 94, 46, label, r: 2, as: SoftKind.paper);
    // (Slanted bars: the same whichever way up the lid is.)
    for (var x = 66.0; x < 146; x += 15) {
      a.line(x, 86, x + 14, 52, 0xFF232325, t: 6);
    }
    a.rubbed(6, 8, 204, 8, softShade(shell, 0.4), wide: 2.4);
  });
  placed(f, (q) {
    // (Hinged along its back, swung up past upright.)
    const a = 106 * math.pi / 180;
    final z = 0.074 - q.z, y = 0.030 - q.y;
    return v3(
      q.x,
      0.0412 + z * math.sin(a) + y * math.cos(a),
      -0.0755 + z * math.cos(a) - y * math.sin(a),
    );
  }, () => softSolid(f, top, lid, sides: sides, top: card, low: outer));
  final metal = p.art(40, 30, SoftKind.plastic, softShade(shell, -0.25), (a) {
    a.light((u, v) => 1.25 - v * 0.4);
    a.seam(20, 0, 20, 30, k: 0.8);
  });
  for (final x in const [-0.062, 0.062]) {
    pbox(
      f,
      v3(x - 0.014, 0.0355, -0.0800),
      v3(x + 0.014, 0.0445, -0.0725),
      metal,
    );
    // Its catches, open.
    pbox(f, v3(x - 0.012, 0.012, 0.0708), v3(x + 0.012, 0.0385, 0.0775), metal);
  }
  // Bullets up, their tips painted.
  final bullet = p.art(34, 74, SoftKind.brass, _brass, (a) {
    a.block(-4, -4, 42, 36, _copper);
    a.block(-4, -4, 42, 17, tip, as: SoftKind.paint);
    a.seam(-4, 32, 38, 32);
    a.light(
      (u, v) =>
          0.68 + 0.62 * math.pow(math.sin(math.pi * u.clamp(0.0, 1.0)), 2),
    );
  });
  for (var i = 0; i < nx; i++) {
    for (var j = 0; j < nz; j++) {
      if (j * nx + i == 9) continue;
      turned(
        f,
        v3(cx(i), 0.0284, cz(j)),
        const [
          (0.0078, 0),
          (0.0078, 0.019),
          (0.0054, 0.0235),
          (0.0049, 0.033),
          (0.0009, 0.045),
        ],
        bullet,
        sides: 6,
        cap0: bullet,
        cap1: bullet,
        end0: false,
      );
    }
  }
  b.hold = v3(0, 0.02, 0.07);
  b.holdRadius = 0.02;
  b.points['front'] = v3(0, 0.02, 0.0775);
}

// ----------------------------------------------------------- camo roll

void _camo(PlainBuild b) {
  final [net, dark, pale, strap] = b.c;
  final f = b.s, p = b.soft;
  const r = 0.078, half = 0.19, n = 16;
  final rnd = math.Random(8);
  void print(SoftArt a, int seed) {
    a.blots(dark, 0.55, seed, size: 26);
    a.blots(pale, 0.36, seed + 3, size: 21);
  }

  // The roll: rounds of net, lumpy, squashed a little where it lies.
  final skin = p.art(330, 250, SoftKind.mesh, net, (a) {
    print(a, 3);
    a.light((u, v) => 1.02 + 0.12 * math.cos((v - 0.5) * 2 * math.pi));
    softCreases(a, 61, 34, k: 0.24, long: 70, wide: 7);
    for (final x in const [92.0, 238.0]) {
      a.glow(x, 125, 20, 170, -0.45);
      a.fold(x - 16, 20, x - 5, 60, wide: 5, k: 0.3);
      a.fold(x + 16, 100, x + 5, 150, wide: 5, k: 0.3);
      a.fold(x - 18, 170, x - 5, 215, wide: 5, k: 0.3);
    }
  });
  const cols = 9;
  final lump = [
    for (var i = 0; i <= cols; i++)
      [for (var k = 0; k < n; k++) (rnd.nextDouble() - 0.5) * 0.009],
  ];
  const xs = [-1.0, -0.96, -0.72, -0.46, -0.2, 0.08, 0.36, 0.5, 0.8, 1.0];
  double around(double x) {
    // (Drawn in under each strap.)
    final d = math.min((x + 0.085).abs(), (x - 0.085).abs());
    return r - 0.009 * math.exp(-d * d / 0.0004);
  }

  Vector3 at(int i, int k) {
    final x = xs[i] * half, a = 2 * math.pi * (k % n) / n;
    final e = i == 0 || i == cols ? 0.86 : 1.0;
    final q = (around(x) + lump[i][k % n]) * e;
    final y = r + math.cos(a) * q;
    return v3(x, math.max(0, y + 0.004), math.sin(a) * q);
  }

  softSheet(
    f,
    cols,
    n,
    (u, v) => at((u * cols).round(), (v * n).round()),
    skin,
    uv: (u, v) => (xs[(u * cols).round()] / 2 + 0.5, v),
  );
  final coil = p.art(130, 130, SoftKind.mesh, softShade(net, -0.12), (a) {
    print(a, 12);
    // (The layers of the roll, wound in.)
    var last = (65.0 + 60, 65.0);
    for (var i = 1; i <= 90; i++) {
      final t = i / 14 * math.pi, q = 60 * (1 - i / 96);
      final o = (65 + math.cos(t) * q, 65 + math.sin(t) * q);
      a.line(last.$1, last.$2, o.$1, o.$2, softShade(dark, -0.6), t: 3);
      a.line(
        last.$1 - 1.6,
        last.$2 - 2.6,
        o.$1 - 1.6,
        o.$2 - 2.6,
        softShade(pale, 0.15),
        t: 1.3,
        a: 0.5,
      );
      last = o;
    }
  });
  for (final i in const [0, cols]) {
    final ring = [for (var k = 0; k < n; k++) at(i, k)];
    f.face(
      ring,
      (q) => coil.at(q.z / r / 2.1 + 0.5, 0.5 - (q.y - r) / r / 2.1),
      inside: v3(0, r, 0),
    );
  }
  // Two straps round it, each with its buckle.
  final web = p.art(24, 300, SoftKind.webbing, strap, (a) {
    a.stitch(3, 0, 3, 300, softShade(strap, 0.45), a: 0.45);
    a.stitch(21, 0, 21, 300, softShade(strap, 0.45), a: 0.45);
  });
  final buckle = p.art(44, 44, SoftKind.plastic, softShade(_black, 0.05), (a) {
    a.light((u, v) => 1.25 - v * 0.4);
    a.raised(6, 8, 32, 28, softShade(_black, 0.14), r: 4, lift: 2);
    a.block(12, 17, 20, 3, softShade(_black, -0.4), r: 1);
    a.block(12, 24, 20, 3, softShade(_black, -0.4), r: 1);
  });
  for (final s in const [-1.0, 1.0]) {
    final x = s * 0.085;
    _loop(
      f,
      [
        for (var k = 0; k < n; k++)
          () {
            final a = 2 * math.pi * k / n;
            final y = r + math.cos(a) * (r - 0.0035);
            return v3(
              x,
              math.max(0.0022, y + 0.004),
              math.sin(a) * (r - 0.0035),
            );
          }(),
      ],
      v3(1, 0, 0),
      0.025,
      0.004,
      web,
    );
    const a = 0.95;
    placed(
      f,
      xf(
        rx: math.pi / 2 - (math.pi / 2 - a),
        at: v3(
          x,
          r + 0.004 + math.cos(a) * (r + 0.0015),
          math.sin(a) * (r + 0.0015),
        ),
      ),
      () =>
          pbox(f, v3(-0.017, -0.003, -0.016), v3(0.017, 0.0065, 0.016), buckle),
    );
  }
  // Leaves of cloth tied into the net, lying every way.
  final leaves = [
    for (final c in [net, dark, pale])
      p.art(28, 60, SoftKind.cloth, c, (a) {
        a.light((u, v) => 1.12 - v * 0.24);
        a.fold(14, 2, 14, 58, wide: 5, k: 0.3);
        a.seam(0, 57, 28, 57, k: 0.6);
      }),
  ];
  // (A point [lift] off the net as it is really cut.)
  Vector3 surface(double x, double a, double lift) {
    var i = 0;
    while (i < cols - 1 && xs[i + 1] * half < x) {
      i++;
    }
    final t = (x / half - xs[i]) / (xs[i + 1] - xs[i]);
    final k = (a / 2 / math.pi % 1) * n, c = k.floor(), e = k - c;
    Vector3 row(int i) => at(i, c) * (1 - e) + at(i, c + 1) * e;
    return row(i) * (1 - t) +
        row(i + 1) * t +
        v3(0, math.cos(a), math.sin(a)) * lift;
  }

  var made = 0;
  for (var k = 0; made < 26 && k < 200; k++) {
    final x = (rnd.nextDouble() * 2 - 1) * (half - 0.022);
    if ((x.abs() - 0.085).abs() < 0.026) continue;
    // (Over its top and sides, not under it.)
    final a = (rnd.nextDouble() * 2 - 1) * 2.05;
    final long = 0.032 + rnd.nextDouble() * 0.016;
    final way = rnd.nextBool() ? 1.0 : -1.0, slip = (rnd.nextDouble() - 0.5);
    Vector3 on(double s, double lift) =>
        surface(x + slip * s, a + way * s / r, lift);

    final side =
        v3(way, 0, 0) -
        (on(0.01, 0) - on(0, 0)).normalized() *
            ((on(0.01, 0) - on(0, 0)).normalized().x * way);
    final path = [
      on(0, 0.0022),
      on(long * 0.35, 0.0065),
      on(long, 0.0055 + rnd.nextDouble() * 0.010),
    ];
    if (path.last.y < 0.012) continue;
    softBand(
      f,
      path,
      side,
      0.018 + rnd.nextDouble() * 0.006,
      0.0014,
      leaves[made % 3],
    );
    made++;
  }
  b.hold = v3(0, r * 2, 0);
  b.holdRadius = 0.02;
  b.points['front'] = v3(0, r, r);
}

// ----------------------------------------------------- ballistic shield

void _shield(PlainBuild b) {
  final [face, dark, stripe] = b.c;
  final f = b.s, p = b.soft;
  const high = 0.72, wide = 0.225, thick = 0.012;
  const cols = 10, rows = 6;
  const ys = [1.0, 0.965, 0.8, 0.55, 0.3, 0.035, 0.0];
  double half(double e) => e > 0.965
      ? wide - (e - 0.965) / 0.035 * 0.026
      : e < 0.035
      ? wide - (0.035 - e) / 0.035 * 0.026
      : wide;
  double bow(double x) => 0.062 - 1.45 * x * x;
  Vector3 at(double u, double v, double z) {
    final e = ys[(v * rows).round()], x = (u * 2 - 1) * half(e);
    return v3(x, e * high, bow(x) - z * thick);
  }

  double down(double v) => 1 - ys[(v * rows).round()];
  const w = 204, h = 330;
  void window(SoftArt a, bool front) {
    // Thick glass: dark, the sky lying across it.
    a.shadow(34, 38, 136, 62, r: 7, k: 0.5, blur: 7);
    a.block(34, 38, 136, 62, dark, r: 7);
    a.line(40, 39, 164, 39, softShade(dark, 0.35), t: 1.6, a: 0.6);
    a.block(43, 47, 118, 44, 0xFF4F5F66, r: 4);
    if (front) {
      for (final (x, t, k) in const [(70.0, 13.0, 0.3), (94.0, 5.0, 0.22)]) {
        a.line(x + 16, 50, x - 12, 88, 0xFFD2DEE2, t: t, a: k, soft: 2);
      }
    }
    a.glow(102, 92, 76, 26, -0.4);
    for (final x in const [38.5, 102.0, 165.5]) {
      for (final y in const [42.5, 95.5]) {
        a.disc(x, y, 2.6, softShade(_steel, -0.15));
        a.line(x - 1.4, y - 1.4, x + 1.4, y + 1.4, 0xFF3A3B3D, t: 1);
      }
    }
  }

  final front = p.art(w, h, SoftKind.plastic, face, (a) {
    a.light((u, v) => 1.12 - v * 0.2 - math.pow(u * 2 - 1, 4) * 0.16);
    window(a, true);
    a.block(-9, 124, w + 18, 20, stripe, a: 0.9);
    a.block(-9, 148, w + 18, 4, stripe, a: 0.9);
    for (final (x, y) in const [
      (20.0, 170.0),
      (184.0, 170.0),
      (20.0, 300.0),
      (184.0, 300.0),
      (72.0, 214.0),
      (132.0, 214.0),
    ]) {
      a.shadow(x - 4, y - 4, 8, 8, r: 4, k: 0.4, blur: 4);
      a.disc(x, y, 4, softShade(_steel, -0.3));
      a.glow(x - 1, y - 1.5, 3, 3, 0.5);
    }
    // What it has stopped, and what it has been dragged past.
    for (final (x, y, r) in const [
      (126.0, 262.0, 7.0),
      (62.0, 184.0, 5.0),
      (150.0, 236.0, 6.0),
    ]) {
      a.glow(x, y, r * 2.6, r * 2.4, -0.42);
      a.disc(x, y, r * 0.5, 0xFF77797B, a: 0.85);
      a.glow(x - r * 0.4, y - r * 0.7, r, r * 0.8, 0.5);
    }
    for (final (x0, y0, x1, y1) in const [
      (30.0, 240.0, 96.0, 226.0),
      (100.0, 290.0, 176.0, 304.0),
      (44.0, 268.0, 70.0, 310.0),
    ]) {
      a.rubbed(x0, y0, x1, y1, softShade(face, 0.4), wide: 2, a: 0.55);
    }
    a.light((u, v) => v > 0.86 ? 1 - (v - 0.86) * 1.2 : 1);
  });
  final back = p.art(w, h, SoftKind.plastic, softShade(face, 0.08), (a) {
    a.light((u, v) => 1.05 - v * 0.2);
    window(a, false);
    a.raised(
      52,
      128,
      100,
      150,
      softShade(face, 0.24),
      r: 8,
      lift: 4,
      as: SoftKind.foam,
    );
  });
  final edge = p.art(24, 200, SoftKind.rubber, dark, (a) {
    a.light((u, v) => 1.15 - (u - 0.5).abs() * 0.4);
  });
  softSheet(
    f,
    cols,
    rows,
    (u, v) => at(u, v, 0),
    front,
    uv: (u, v) => (u, down(v)),
  );
  softSheet(
    f,
    cols,
    rows,
    (u, v) => at(u, v, 1),
    back,
    uv: (u, v) => (1 - u, down(v)),
    flip: true,
  );
  for (final u in const [0.0, 1.0]) {
    softSheet(f, 1, rows, (k, v) => at(u, v, k), edge, flip: u < 0.5);
  }
  for (final v in const [0.0, 1.0]) {
    softSheet(
      f,
      cols,
      1,
      (u, k) => at(u, v, k),
      edge,
      flip: v < 0.5,
      uv: (u, k) => (k, u),
    );
  }
  // The rubber lip round it, standing proud.
  final lip = p.art(24, 260, SoftKind.rubber, softShade(dark, 0.06), (a) {
    a.light((u, v) => 1.2 - (u - 0.5).abs() * 0.5);
  });
  for (final s in const [-1.0, 1.0]) {
    softBand(
      f,
      [
        for (final y in const [0.03, 0.25, 0.47, 0.69])
          v3(s * (wide + 0.001), y, bow(wide) - thick / 2),
      ],
      v3(0, 0, -s),
      0.021,
      0.006,
      lip,
    );
  }
  // Behind it: a grip to hold and a strap for the arm.
  final grip = p.art(40, 110, SoftKind.rubber, softShade(_black, -0.05), (a) {
    a.light((u, v) => 1.15 - (u - 0.5).abs() * 0.5);
    for (var y = 34.0; y < 80; y += 6) {
      a.seam(0, y, 40, y, k: 0.7);
    }
  });
  double inner(double x) => bow(x) - thick;
  softBand(
    f,
    [
      v3(0.052, 0.440, inner(0.052) - 0.002),
      v3(0.052, 0.427, inner(0.052) - 0.034),
      v3(0.052, 0.405, inner(0.052) - 0.046),
      v3(0.052, 0.325, inner(0.052) - 0.046),
      v3(0.052, 0.303, inner(0.052) - 0.034),
      v3(0.052, 0.290, inner(0.052) - 0.002),
    ],
    v3(-1, 0, 0),
    0.024,
    0.016,
    grip,
  );
  final web = p.art(44, 120, SoftKind.webbing, softShade(_black, 0.06), (a) {
    a.stitch(4, 0, 4, 120, 0xFF77797C, a: 0.45);
    a.stitch(40, 0, 40, 120, 0xFF77797C, a: 0.45);
    a.raised(3, 48, 38, 22, softShade(_black, 0.2), r: 3, as: SoftKind.plastic);
  });
  softBand(
    f,
    [
      v3(-0.075, 0.440, inner(0.075) - 0.0015),
      v3(-0.075, 0.418, inner(0.075) - 0.040),
      v3(-0.075, 0.382, inner(0.075) - 0.056),
      v3(-0.075, 0.342, inner(0.075) - 0.056),
      v3(-0.075, 0.306, inner(0.075) - 0.040),
      v3(-0.075, 0.284, inner(0.075) - 0.0015),
    ],
    v3(-1, 0, 0),
    0.044,
    0.0036,
    web,
  );
  b.hold = v3(0.052, 0.365, inner(0.052) - 0.046);
  b.holdRadius = 0.012;
  b.points['front'] = v3(0, 0.36, 0.062);
}
