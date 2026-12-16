/// Cookies and biscuits as small decor, from the owner's photos: one
/// plain model per type ([cookieObjects]), for a bakery or a kitchen to
/// arrange in piles, rows and on plates. Their only option is their
/// colourway (milk, dark, white or ruby chocolate; the cream's flavour;
/// the chips'), [cookieSlots] and [cookieColourways] (colourways.dart
/// reads them).
///
/// - A sandwich biscuit: two scalloped oblong biscuits, chocolate cream
///   squeezed out between them.
/// - A chocolate plate biscuit: a square butter biscuit with a scalloped,
///   docked rim and a moulded chocolate plate on top (plain: no mark).
/// - A chocolate chip cookie: round, a cracked golden top, chips.
/// - A chocolate biscuit cake (fridge cake): coated, chunks round its
///   rim, a slice cut out to show the biscuit pieces inside.
/// - A chocolate-coated biscuit: round, a drizzled lattice on top.
///
/// True sizes (mm): 64 × 44 × 13, 52 × 52 × 7.5, 85 across × 13,
/// 200 across × 70, 67 across × 11. Each stands on y = 0 with its bottom
/// left out and a flat top a second one can lie on (the cookie on its
/// chips). Pieces resting on pieces leave their hidden faces out; none
/// cuts into another (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgP, agTop;
import 'bake_geo.dart';
import 'catalogue.dart';
import 'colourways.dart';

/// Golden biscuit, chip-cookie dough, cake biscuit pieces.
const _biscuit = 0xFFD08C44, _dough = 0xFFE08E3C, _pieces = 0xFFE8C68C;

/// Milk chocolate (plates, chips, coats), the cream, the cake's.
const _milk = 0xFF7A4A2C, _cream = 0xFF5E3420, _cake = 0xFF4E2C1C;

const _dark = 0xFF3E2418,
    _white = 0xFFF0E6D0,
    _ruby = 0xFFD88A9C,
    _cocoaDough = 0xFF6A4430;

/// A rounded rectangle (half [hx] × [hz], corners [r]) as [n] points
/// evenly spaced round it, counter-clockwise from the middle of its +x
/// side, each with its outward normal.
List<(AgP, AgP)> _rr(double hx, double hz, double r, int n) {
  // (A fine outline first, then cut evenly by length.)
  final fine = <AgP>[];
  final x = hx - r, z = hz - r;
  for (final (cx, cz, a0) in [
    (x, z, 0.0),
    (-x, z, math.pi / 2),
    (-x, -z, math.pi),
    (x, -z, 1.5 * math.pi),
  ]) {
    for (var k = 0; k <= 16; k++) {
      final a = a0 + math.pi / 2 * k / 16;
      fine.add((cx + r * math.cos(a), cz + r * math.sin(a)));
    }
  }
  // (Start in the middle of the +x side.)
  final pts = [(hx, 0.0), ...fine.sublist(1), (hx, -z), (hx, 0.0)];
  final lens = <double>[0];
  for (var i = 1; i < pts.length; i++) {
    final (ax, az) = pts[i - 1];
    final (bx, bz) = pts[i];
    lens.add(
      lens.last + math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az)),
    );
  }
  final total = lens.last;
  final out = <(AgP, AgP)>[];
  var j = 1;
  for (var i = 0; i < n; i++) {
    final s = total * i / n;
    while (lens[j] < s) {
      j++;
    }
    final t = (s - lens[j - 1]) / math.max(1e-12, lens[j] - lens[j - 1]);
    final (ax, az) = pts[j - 1];
    final (bx, bz) = pts[j];
    final p = (ax + (bx - ax) * t, az + (bz - az) * t);
    // The normal: the nearest corner's centre out, or the side's.
    final px = p.$1.clamp(-x, x), pz = p.$2.clamp(-z, z);
    var nx = p.$1 - px, nz = p.$2 - pz;
    final l = math.sqrt(nx * nx + nz * nz);
    if (l < 1e-9) {
      nx = p.$1.abs() >= hx - 1e-9 ? p.$1.sign : 0;
      nz = nx == 0 ? p.$2.sign : 0;
    } else {
      nx /= l;
      nz /= l;
    }
    out.add((p, (nx, nz)));
  }
  return out;
}

/// A scalloped rim round a rounded rectangle (its valleys on the
/// rectangle): [count] scallops [depth] out, three points each.
List<AgP> _scalloped(double hx, double hz, double r, int count, double depth) {
  final base = _rr(hx, hz, r, count * 3);
  return [
    for (final (i, ((x, z), (nx, nz))) in base.indexed)
      () {
        final f = (i % 3) / 3;
        final b = f == 0 ? 0.0 : math.pow(math.sin(math.pi * f), 0.5) * depth;
        return (x + nx * b, z + nz * b);
      }(),
  ];
}

List<AgP> _pts(List<(AgP, AgP)> o) => [for (final (p, _) in o) p];

/// Faces by their slope: tops (and bevels) up, undersides, walls.
String _byNormal(Vector3 mid, Vector3 n) {
  final ny = n.y / n.length;
  return ny > 0.5
      ? 'top'
      : ny < -0.5
      ? 'under'
      : 'side';
}

// --------------------------------------------------------------- models

/// The sandwich biscuit: two scalloped biscuits 64 × 44 mm, 4.4 mm thick,
/// their edges bevelled, a layer of chocolate cream 3.6 mm between them
/// bulging out past the scallops' valleys.
void _sandwich(ShapeKit k) {
  const hx = 0.0306, hz = 0.0206, rc = 0.004, sc = 30, sd = 0.0016;
  final rim = _scalloped(hx, hz, rc, sc, sd);
  final bevel = bkOffset(bkCcw(rim), -0.0008);
  final fit = bkBounds(rim);
  final p = BkParts();
  // The bottom biscuit.
  bkLoft(
    p,
    [(rim, 0.0), (rim, 0.0036), (bevel, 0.0044)],
    pick: _byNormal,
    planarFrom: 1,
    fit: fit,
  );
  // The cream: no top or bottom (the biscuits cover them), its middle
  // squeezed out unevenly.
  final inner = _rr(hx - 0.0018, hz - 0.0018, rc - 0.0018, 48);
  final mid = _rr(hx, hz, rc, 48);
  final bulge = [
    for (final (i, ((x, z), (nx, nz))) in mid.indexed)
      () {
        final b =
            0.0003 +
            0.0005 * (1 + math.sin(i * 0.9 + 1.3)) +
            0.0004 * bkRand(i, 0, 71);
        return (x + nx * b, z + nz * b);
      }(),
  ];
  bkLoft(
    p,
    [(_pts(inner), 0.0044), (bulge, 0.0062), (_pts(inner), 0.008)],
    key: 'cream',
    top: false,
    rep: 0.02,
  );
  // The top biscuit, its underside shown where it overhangs.
  bkLoft(
    p,
    [(bevel, 0.008), (rim, 0.0088), (rim, 0.012), (bevel, 0.0128)],
    pick: _byNormal,
    planarFrom: 2,
    bottom: true,
    fit: fit,
  );
  bkAdd(k, p, {
    'top': (_biscuit, 'ck_sandTop'),
    'side': (_biscuit, 'ck_crumbSide'),
    'under': (_biscuit, 'ck_crumb'),
    'cream': (_cream, 'ck_choc'),
  }, Matrix4.rotationY(0.25));
}

/// The chocolate plate biscuit: a square butter biscuit 52 mm across
/// and 5 mm thick, its rim scalloped (nine a side) and docked, a
/// chocolate plate 41 mm across and 2.5 mm thick on it: a moulded frame
/// round a field sunk 0.4 mm.
void _square(ShapeKit k) {
  const h = 0.0246, sd = 0.0014;
  final rim = _scalloped(h, h, 0.003, 36, sd);
  final bevel = bkOffset(bkCcw(rim), -0.0008);
  final p = BkParts();
  bkLoft(
    p,
    [(rim, 0.0), (rim, 0.0042), (bevel, 0.005)],
    pick: _byNormal,
    planarFrom: 1,
    fit: bkBounds(rim),
  );
  List<AgP> plate(double inset) => _pts(
    _rr(0.0205 - inset, 0.0205 - inset, math.max(0.0015 - inset, 0.0004), 32),
  );
  bkLoft(
    p,
    [
      (plate(0), 0.005),
      (plate(0), 0.007),
      (plate(0.0006), 0.0075),
      (plate(0.003), 0.0075),
      (plate(0.0034), 0.0071),
    ],
    key: 'plateSide',
    top: false,
    rep: 0.02,
  );
  bkLoft(p, [(plate(0.0034), 0.0071)], key: 'plate');
  bkAdd(k, p, {
    'top': (_biscuit, 'ck_squareTop'),
    'side': (_biscuit, 'ck_crumbSide'),
    'under': (_biscuit, 'ck_crumb'),
    'plateSide': (_milk, 'ck_choc'),
    'plate': (_milk, 'ck_plate'),
  }, Matrix4.rotationY(-0.2));
}

/// The chocolate chip cookie: 85 mm across, a low lumpy dome 13 mm
/// high, its edge uneven and rounded down to the tray, cracked on top,
/// and fourteen chips standing 3-4 mm proud of it, their bottoms
/// following the dome.
void _chip(ShapeKit k) {
  const seg = 32;
  double wob(double t) =>
      1 +
      0.02 * math.sin(3 * t + 0.4) +
      0.012 * math.sin(5 * t + 2) +
      0.008 * math.sin(9 * t + 1);
  // (r mm, y mm, how lumpy).
  const prof = [
    (42.0, 0.0, 0.0),
    (42.6, 2.4, 0.5),
    (42.2, 5.2, 0.6),
    (40.4, 8.0, 0.6),
    (37.0, 9.9, 0.5),
    (31.0, 11.2, 0.4),
    (22.0, 12.3, 0.3),
    (12.0, 12.9, 0.2),
  ];
  final rings = [
    for (final (j, (r, y, lump)) in prof.indexed)
      [
        for (var i = 0; i < seg; i++)
          () {
            final t = 2 * math.pi * i / seg;
            // (Each point nudged out and up its own way: an uneven edge.)
            final rr =
                r * wob(t) / 1000 + (bkRand(i, j, 121) - 0.5) * lump * 0.0018;
            final yy = j == 0
                ? 0.0
                : y / 1000 + (bkRand(i, j, 123) - 0.5) * lump * 0.0006;
            return Vector3(rr * math.cos(t), yy, rr * math.sin(t));
          }(),
      ],
  ];
  final p = BkParts();
  final fit = bkBounds([for (final v in rings.first) (v.x, v.z)]);
  bkLoft3(p, rings.sublist(0, 3), key: 'side', top: false);
  bkLoft3(p, rings.sublist(2), key: 'top', planarFrom: 0, fit: fit);
  final dome = p.of('top');
  // The chips: on the dome, well apart.
  final spots = <(double, double, double)>[];
  for (var i = 0; spots.length < 14 && i < 600; i++) {
    final a = bkRand(i, 0, 81) * 2 * math.pi;
    final r = math.sqrt(bkRand(i, 1, 81)) * 0.033;
    final x = r * math.cos(a), z = r * math.sin(a);
    final s = 0.85 + bkRand(i, 2, 81) * 0.3;
    if (spots.any((o) {
      final d = math.sqrt((o.$1 - x) * (o.$1 - x) + (o.$2 - z) * (o.$2 - z));
      return d < 0.0047 * (o.$3 + s) + 0.0015;
    })) {
      continue;
    }
    spots.add((x, z, s));
  }
  for (final (i, (x, z, s)) in spots.indexed) {
    final a0 = bkRand(i, 3, 83) * 2;
    final hgt = s * (0.0032 + 0.0008 * bkRand(i, 4, 83));
    final base = [
      for (final (px, pz) in bkScaled(
        bkRing(7, (_) => 0.0044, a0: a0),
        s,
        dx: x,
        dz: z,
      ))
        Vector3(px, bkHeightAt(dome, px, pz) + 0.0002, pz),
    ];
    final y0 = base.fold(0.0, (m, v) => math.max(m, v.y));
    List<Vector3> c(double r, double up) => [
      for (final (px, pz) in bkScaled(
        bkRing(7, (_) => r, a0: a0),
        s,
        dx: x,
        dz: z,
      ))
        Vector3(px, y0 + up, pz),
    ];
    bkLoft3(
      p,
      [base, c(0.004, hgt * 0.4), c(0.0025, hgt * 0.8), c(0.0, hgt)],
      key: 'chip',
      rep: 0.012,
    );
  }
  bkAdd(k, p, {
    'top': (_dough, 'ck_chipTop'),
    'side': (_dough, 'ck_crumbSide'),
    'chip': (_milk, 'ck_choc'),
  });
}

/// The chocolate biscuit cake: 200 mm across and 62 mm tall, coated, a
/// slice of 52° cut out (its two cut faces show biscuit pieces set in
/// chocolate under the coat), chunks of chocolate and biscuit standing
/// round the top's rim.
void _fridgeCake(ShapeKit k) {
  const r = 0.1, h = 0.062, gap = 0.9, coat = 0.0035;
  // The slice is gone from angle t1 to t1 + gap (toward the front right).
  const t1 = math.pi / 2 - 0.85, t2 = t1 + gap;
  const n = 26;
  final arc = <AgP>[
    for (var i = 0; i <= n; i++)
      () {
        final t = t2 + (2 * math.pi - gap) * i / n;
        return (r * math.cos(t), r * math.sin(t));
      }(),
  ];
  final p = BkParts();
  // The coat round the side (an open arc: no wall across the cut).
  for (var i = 0; i < n; i++) {
    final (ax, az) = arc[i];
    final (bx, bz) = arc[i + 1];
    final a = Vector3(ax, 0, az), b = Vector3(bx, 0, bz);
    final c = Vector3(bx, h, bz), d = Vector3(ax, h, az);
    final s0 = i * (2 * math.pi - gap) * r / n, s1 = s0 + (b - a).length;
    p
        .of('coatSide')
        .quad(
          a,
          b,
          c,
          d,
          (s0 / 0.03, h / 0.03),
          (s1 / 0.03, h / 0.03),
          (s1 / 0.03, 0),
          (s0 / 0.03, 0),
          (d - b).cross(c - a),
        );
  }
  // The top: the arc and the middle.
  bkLoft(
    p,
    [
      ([...arc, (0.0, 0.0)], h),
    ],
    key: 'coatTop',
    fit: (-r, -r, 0.05, 0.05),
  );
  // The cut faces: a jittered grid of chocolate and biscuit pieces under
  // a strip of coat along the top and the outside.
  for (final (face, t, side) in [(0, t2, -1.0), (1, t1 + 2 * math.pi, 1.0)]) {
    final dir = Vector3(math.cos(t), 0, math.sin(t));
    final out = Vector3(-math.sin(t), 0, math.cos(t)) * side;
    const cols = 12, rows = 8;
    final rs = <double>[
      for (var i = 0; i <= cols; i++) (r - coat) * i / cols,
      r,
    ];
    final ys = <double>[
      for (var j = 0; j <= rows; j++) (h - coat) * j / rows,
      h,
    ];
    Vector3 at(int i, int j) {
      var rr = rs[i], yy = ys[j];
      if (i > 0 && i < cols && j < rows) {
        rr += (bkRand(i, j, 90 + face) - 0.5) * 0.7 * (r - coat) / cols;
      }
      if (j > 0 && j < rows && i < cols) {
        yy += (bkRand(i, j, 95 + face) - 0.5) * 0.7 * (h - coat) / rows;
      }
      return dir * rr + Vector3(0, yy, 0);
    }

    for (var i = 0; i <= cols; i++) {
      for (var j = 0; j <= rows; j++) {
        final a = at(i, j), b = at(i + 1, j);
        final c = at(i + 1, j + 1), d = at(i, j + 1);
        final coated = i == cols || j == rows;
        final piece = !coated && bkRand(i * 7 + j, face, 99) < 0.36
            ? 'pieces'
            : 'inside';
        AgP uv(Vector3 v) => (v.dot(dir) / 0.02, -v.y / 0.02);
        p
            .of(coated ? 'coatSide' : piece)
            .quad(a, b, c, d, uv(a), uv(b), uv(c), uv(d), out);
      }
    }
  }
  // The chunks round the rim: standing on the top, none touching.
  final placed = <(double, double, double)>[];
  bool onTop(double x, double z) {
    final d = math.sqrt(x * x + z * z);
    if (d > r - 0.0015) return false;
    // (Clear of both cut lines.)
    for (final t in [t1, t2]) {
      final along = x * math.cos(t) + z * math.sin(t);
      final across = -x * math.sin(t) + z * math.cos(t);
      if (along > 0 && across.abs() < 0.0015) return false;
    }
    var a = math.atan2(z, x) - t2;
    while (a < 0) {
      a += 2 * math.pi;
    }
    return a < 2 * math.pi - gap;
  }

  for (var i = 0; placed.length < 70 && i < 2000; i++) {
    final a = t2 + bkRand(i, 0, 101) * (2 * math.pi - gap);
    final d = r - 0.005 - bkRand(i, 1, 101) * 0.011;
    final x = d * math.cos(a), z = d * math.sin(a);
    final w = 0.006 + bkRand(i, 2, 101) * 0.005;
    final dd = 0.005 + bkRand(i, 3, 101) * 0.004;
    final yaw = bkRand(i, 4, 101) * math.pi;
    final half = math.sqrt(w * w + dd * dd) / 2;
    if (placed.any((o) {
      final e = math.sqrt((o.$1 - x) * (o.$1 - x) + (o.$2 - z) * (o.$2 - z));
      return e < o.$3 + half + 0.0008;
    })) {
      continue;
    }
    final m = Matrix4.translation(Vector3(x, h, z)) * Matrix4.rotationY(yaw);
    var fits = true;
    for (final (cx, cz) in [
      (-w / 2, -dd / 2),
      (w / 2, -dd / 2),
      (w / 2, dd / 2),
      (-w / 2, dd / 2),
    ]) {
      final v = m.transformed3(Vector3(cx, 0, cz));
      if (!onTop(v.x, v.z)) fits = false;
    }
    if (!fits) continue;
    placed.add((x, z, half));
    final ht = 0.0045 + bkRand(i, 5, 101) * 0.0045;
    bkBlock(
      p,
      w,
      ht,
      dd,
      key: bkRand(i, 6, 101) < 0.2 ? 'pieceChunk' : 'chunk',
      rep: 0.012,
      m: m,
    );
  }
  bkAdd(k, p, {
    'coatSide': (_cake, 'ck_choc'),
    'coatTop': (_cake, 'ck_choc'),
    'inside': (_cake, 'ck_cakeIn'),
    'pieces': (_pieces, 'ck_biscuitIn'),
    'chunk': (_cake, 'ck_choc'),
    'pieceChunk': (_pieces, 'ck_biscuitIn'),
  });
}

/// The chocolate-coated biscuit: 67 mm across and 11 mm thick, a groove
/// round its middle where its two biscuits meet under the coat, the edge
/// lumpy with drips, a lattice drizzled over the top.
void _lattice(ShapeKit k) {
  const prof = [
    (0.033, 0.0),
    (0.0336, 0.0024),
    (0.0331, 0.0046),
    (0.0323, 0.0055),
    (0.0331, 0.0064),
    (0.0336, 0.0085),
    (0.0328, 0.0102),
    (0.0312, 0.011),
  ];
  final rings = [
    for (final (j, (r, y)) in prof.indexed)
      (
        bkRing(
          28,
          (t) =>
              r +
              (j == 0 || j == prof.length - 1
                  ? 0
                  : (bkRand((t * 100).round(), j, 111) - 0.5) * 0.0005),
        ),
        y,
      ),
  ];
  final p = BkParts();
  bkLoft(p, rings.sublist(0, 7), key: 'side', top: false, rep: 0.016);
  bkLoft(
    p,
    rings.sublist(6),
    key: 'top',
    planarFrom: 0,
    fit: bkBounds(rings[5].$1),
  );
  bkAdd(k, p, {'side': (_milk, 'ck_coatSide'), 'top': (_milk, 'ck_lattice')});
}

// ------------------------------------------------------------ catalogue

RoomObjectType _type(String id, String label, void Function(ShapeKit k) f) =>
    RoomObjectType(id, label, 'Small things', 1, 1, agTop(f), f, small: true);

/// The cookies, in the order of the owner's photos.
final cookieObjects = <RoomObjectType>[
  _type('ckSandwich', 'Chocolate sandwich biscuit', _sandwich),
  _type('ckPlate', 'Chocolate plate biscuit', _square),
  _type('ckChip', 'Chocolate chip cookie', _chip),
  _type('ckFridgeCake', 'Chocolate biscuit cake', _fridgeCake),
  _type('ckCoated', 'Chocolate-coated biscuit', _lattice),
];

/// Their colour slots: the biscuit or dough (`body`) and the chocolate
/// or cream (`trim`); the cake's chocolate is its `body`, its biscuit
/// pieces `trim`; the coated biscuit is all chocolate.
final cookieSlots = <String, List<ColourSlot>>{
  'ckSandwich': const [
    ColourSlot('body', [_biscuit]),
    ColourSlot('trim', [_cream]),
  ],
  'ckPlate': const [
    ColourSlot('body', [_biscuit]),
    ColourSlot('trim', [_milk]),
  ],
  'ckChip': const [
    ColourSlot('body', [_dough]),
    ColourSlot('trim', [_milk]),
  ],
  'ckFridgeCake': const [
    ColourSlot('body', [_cake]),
    ColourSlot('trim', [_pieces]),
  ],
  'ckCoated': const [
    ColourSlot('body', [_milk]),
  ],
};

/// Their colourways: the chocolate's kind (and the cream's flavour).
final cookieColourways = <String, List<RoomColourway>>{
  'ckSandwich': const [
    RoomColourway(
      'dark',
      'Dark chocolate cream',
      colours: {'body': _biscuit, 'trim': _dark},
    ),
    RoomColourway(
      'vanilla',
      'Vanilla cream',
      colours: {'body': _biscuit, 'trim': _white},
    ),
    RoomColourway(
      'strawberry',
      'Strawberry cream',
      colours: {'body': _biscuit, 'trim': 0xFFF0A0B4},
    ),
  ],
  'ckPlate': const [
    RoomColourway(
      'dark',
      'Dark chocolate',
      colours: {'body': _biscuit, 'trim': _dark},
    ),
    RoomColourway(
      'white',
      'White chocolate',
      colours: {'body': _biscuit, 'trim': _white},
    ),
    RoomColourway(
      'ruby',
      'Ruby chocolate',
      colours: {'body': _biscuit, 'trim': _ruby},
    ),
  ],
  'ckChip': const [
    RoomColourway(
      'dark',
      'Dark chips',
      colours: {'body': _dough, 'trim': _dark},
    ),
    RoomColourway(
      'white',
      'White chips',
      colours: {'body': _dough, 'trim': _white},
    ),
    RoomColourway(
      'double',
      'Double chocolate',
      colours: {'body': _cocoaDough, 'trim': _white},
    ),
  ],
  'ckFridgeCake': const [
    RoomColourway(
      'milk',
      'Milk chocolate',
      colours: {'body': _milk, 'trim': _pieces},
    ),
    RoomColourway(
      'white',
      'White chocolate',
      colours: {'body': _white, 'trim': 0xFFD8A860},
    ),
    RoomColourway(
      'ruby',
      'Ruby chocolate',
      colours: {'body': _ruby, 'trim': _pieces},
    ),
  ],
  'ckCoated': const [
    RoomColourway('dark', 'Dark chocolate', colours: {'body': _dark}),
    RoomColourway('white', 'White chocolate', colours: {'body': _white}),
    RoomColourway('ruby', 'Ruby chocolate', colours: {'body': _ruby}),
  ],
};
