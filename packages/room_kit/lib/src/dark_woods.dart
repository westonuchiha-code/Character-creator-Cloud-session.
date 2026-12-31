part of 'street_objects.dart';

// The dark woods: trees and grass for a grim, foggy place, in the
// realistic look (they stand beside the brighter nature set, which stays
// as it is).
//   ntdPineTall, ntdPineBroad, ntdPineLean     dark pines, branches low
//   ntdPineYoung                               a young one, a little over
//                                              head high, thick to the
//                                              ground: nobody gets past it
//   ntdPineWall                                8 m of a wood of them: a
//                                              town's edge (a lining)
//   ntdEarthBank                               8 m of a bank of earth, turf
//                                              hanging over its lip (a
//                                              lining: along any line)
//   ntdDeadClaw, ntdDeadForked, ntdDeadLean    bare, twisted dead trees
//   ntdGrassKnee(2), ntdGrassDeep(2),        4 x 4 m of thick grass, knee
//   ntdGrassHead(2)                            high (0.5 m), waist high
//                                              (0.95 m) and head high
//                                              (1.6 m, plumes over it):
//                                              one family, any of them
//                                              meeting any other with no
//                                              gap
//   ntdCattails, ntdCattailBank                cattails for the water's
//                                              edge: a clump, and 4 m of
//                                              bank that joins end to end
//   ntdReedClump                               tall reeds, feathery heads

const _dwNeedle = 0xFF24302A, _dwNeedleDark = 0xFF161E1B;
const _dwNeedleLight = 0xFF364531, _dwShade = 0xFF100F0E;
const _dwBark = 0xFF3E3630, _dwBarkDark = 0xFF2A2522;
const _dwDead = 0xFF6A645C, _dwDeadDark = 0xFF46413C;
const _dwBlade = 0xFFB4CC86, _dwBladeDark = 0xFF829A5E;
const _dwBladeDry = 0xFFC8B984, _dwRoot = 0xFF9CCB84;
const _dwReed = 0xFF9CB670, _dwBroad = 0xFF3C5030;
const _dwPlume = 0xFFD2C8A8, _dwPlumeDark = 0xFFAA9E7E;
const _dwCattail = 0xFF3C281C;
const _dwEarth = 0xFF6E5540, _dwEarthDark = 0xFF46362B;
const _dwEarthPale = 0xFF86694E;
// (The Park grass ground's own green, so the turf goes on into it.)
const _dwTurf = 0xFF6A9C44;

// ------------------------------------------------------------- pines

/// Numbers from 0 to 1, the same every time for the same [seed].
class _DwRand {
  _DwRand(this.seed);
  final int seed;
  var _n = 0;
  double next() => _flHash(seed * 31 + 7, _n++);

  /// From [a] to [b].
  double of(double a, double b) => a + (b - a) * next();
}

/// A limb through [pts], [r] thick at each (0 at its end: a point),
/// [sides] round, in [c]: a branch, a root, a bare snag.
void _dwLimb(
  NtKit n,
  List<Vector3> pts,
  List<double> r,
  int sides,
  int c, {
  String tex = 'nt_bark',
  double turn = 0,
}) {
  Vector3 ring(int i, int j) {
    final along =
        (pts[math.min(i + 1, pts.length - 1)] - pts[math.max(i - 1, 0)])
            .normalized();
    final ref = along.y.abs() > 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0);
    final u = along.cross(ref)..normalize();
    final w = u.cross(along)..normalize();
    final t = (j + turn + i * 0.5) * 2 * math.pi / sides;
    return pts[i] + u * (r[i] * math.sin(t)) + w * (r[i] * math.cos(t));
  }

  var v = 0.0;
  for (var i = 0; i + 1 < pts.length; i++) {
    final step = (pts[i + 1] - pts[i]).length / 0.6;
    for (var j = 0; j < sides; j++) {
      final a = ring(i, j), b = ring(i, j + 1);
      final ua = (j / sides, -v), ub = ((j + 1) / sides, -v);
      if (r[i + 1] < 1e-4) {
        n.tri(
          a,
          b,
          pts[i + 1],
          c,
          tex: tex,
          ua: ua,
          ub: ub,
          uc: ((j + 0.5) / sides, -v - step),
        );
        continue;
      }
      final e = ring(i + 1, j), f = ring(i + 1, j + 1);
      final ue = (j / sides, -v - step), uf = ((j + 1) / sides, -v - step);
      n.tri(a, b, f, c, tex: tex, ua: ua, ub: ub, uc: uf);
      n.tri(a, f, e, c, tex: tex, ua: ua, ub: uf, uc: ue);
    }
    v += step;
  }
}

/// A pine's bough from [root] out along [dir] (level), [len] long and
/// [spread] (an angle) to either side, sinking [droop] of its length: a
/// fan of three sprays, each to its own point and hanging, the gaps
/// between them cut well back; lit on top ([c]), dark underneath. A
/// [big] one goes out nearly level to an elbow first, then hangs.
void _dwBough(
  NtKit n,
  Vector3 root,
  Vector3 dir,
  double len,
  double droop,
  double spread,
  int c,
  _DwRand q, {
  bool big = false,
  double floor = -1e9,
}) {
  final a0 = math.atan2(dir.z, dir.x);
  Vector3 at(double a, double l, double sink) {
    final p = root + Vector3(math.cos(a0 + a), 0, math.sin(a0 + a)) * l;
    p.y = math.max(floor, p.y - sink);
    return p;
  }

  void face(Vector3 a, Vector3 b, Vector3 e) {
    (double, double) uv(Vector3 v) => ((v.x + v.y) * 0.9, (v.z - v.y) * 0.9);
    n.tri(a, b, e, c, tex: 'nt_needle', ua: uv(a), ub: uv(b), uc: uv(e));
    n.tri(
      a,
      e,
      b,
      _dwNeedleDark,
      tex: 'nt_needle',
      ua: uv(a),
      ub: uv(e),
      uc: uv(b),
    );
  }

  // (Its outline from one side round to the other: point, gap, point,
  // gap, point.)
  final el = big ? len * 0.42 : 0.0, es = big ? -len * 0.04 : 0.0;
  final out = <Vector3>[];
  for (var i = 0; i < 5; i++) {
    final a = spread * (i - 2) / 2 + spread * q.of(-0.12, 0.12);
    final l = i.isOdd
        ? len * q.of(0.66, 0.8)
        : len * (i == 2 ? q.of(0.92, 1.1) : q.of(0.62, 0.9));
    final sink = es + (l - el) * droop * (i.isOdd ? 0.7 : q.of(1.15, 1.7));
    out.add(at(a, l, sink));
  }
  if (!big) {
    for (var i = 0; i < 4; i++) {
      face(root, out[i + 1], out[i]);
    }
    return;
  }
  final e = [
    for (final a in const [-0.62, 0.0, 0.62]) at(spread * a, el, es),
  ];
  face(root, e[1], e[0]);
  face(root, e[2], e[1]);
  face(e[0], out[1], out[0]);
  face(e[0], e[1], out[1]);
  face(e[1], out[2], out[1]);
  face(e[1], out[3], out[2]);
  face(e[1], e[2], out[3]);
  face(e[2], out[4], out[3]);
}

/// A dark pine at ([x], [z]) on ground [base], [h] tall, its longest
/// boughs [reach] long, the lowest [low] up; its top [lean] m off its
/// foot (along x) and its boughs longer that way by [lop] of themselves;
/// [whorls] rings of boughs (up to [most] in each); a trunk bare of
/// needles to [bare] of its height; [snags] bare dead branches low down;
/// a [dead] top is a bare spike. [front] (a wall's): no bough reaches
/// more than this far towards (fx, fz). A bough shorter than [least] is
/// left out; they sink [hang] times as much as a big tree's.
void _dwPineAt(
  NtKit n,
  double x,
  double z,
  double base,
  double h,
  int seed, {
  double reach = 2.4,
  double low = 0.7,
  double lean = 0,
  double lop = 0,
  int whorls = 13,
  int most = 5,
  double bare = 0.3,
  int snags = 4,
  bool dead = false,
  int sides = 5,
  double root = 0.8,
  double shape = 0.85,
  double fx = 0,
  double fz = 0,
  double front = 1e9,
  double gaps = 0.12,
  double bigFrom = 1.9,
  double least = 0.3,
  double hang = 1,
}) {
  final q = _DwRand(seed);
  final crook = q.of(0, 6.28);
  // (The trunk's middle at a height: leaning more the higher, and a
  // little crooked on the way.)
  (double, double) mid(double y) {
    final u = (y / h).clamp(0.0, 1.0);
    final wob = 0.012 * h * math.sin(u * 5.2 + crook) * (1 - u) * u * 4;
    return (
      x + lean * math.pow(u, 1.6) + wob * math.cos(crook),
      z + wob * math.sin(crook),
    );
  }

  final r0 = 0.1 + 0.019 * h;
  double thick(double y) => r0 * (1 - 0.93 * (y / h).clamp(0.0, 1.0));
  NtRing bark(double y, double r, int c) {
    final (cx, cz) = mid(y);
    return NtRing(base + y, r, c, cx: cx, cz: cz, tex: 'nt_bark');
  }

  // (The trunk runs thin and dark right up through the crown: the
  // crown's mass is its boughs.)
  final top = dead ? 0.9 : 1.0;
  n.skin(
    [
      if (root > 0) bark(-root, r0 * 1.1, _dwBarkDark),
      bark(0, r0 * 1.45, _dwBarkDark),
      bark(0.35, r0 * 1.05, _dwBark),
      for (var i = 1; i <= 5; i++)
        bark(h * i / 6, thick(h * i / 6), i.isOdd ? _dwBarkDark : _dwBark),
      bark(h, 0, _dwBarkDark),
    ],
    sides,
    seed: seed,
    m: 1.0,
  );

  // The boughs, a ring of them at a time from the lowest up: long and
  // hanging low down, short under the tip; every ring turned against
  // the last, each bough at its own height, one here and there missing
  // or short.
  var turn = q.of(0, 6.28);
  final span = top * h * 0.95 - low;
  for (var w = 0; w < whorls; w++) {
    final f = w / (whorls - 1);
    // (Closer together towards the top.)
    final y = low + span * (1 - math.pow(1 - f, 1.2));
    final u = y / h;
    // (How long a bough is at this height: the tree's outline.)
    final fill =
        math.pow(math.max(0.0, 1 - u / (top * 1.04)), shape) *
        (0.66 + 0.34 * math.min(1.0, u / 0.14));
    final ring = reach * fill * (w.isOdd ? 0.7 : 1.0) * q.of(0.88, 1.1);
    final count = math.max(3, (most - (most - 3) * f * 1.15).round());
    turn += 2.4 + q.of(-0.4, 0.4);
    for (var b = 0; b < count; b++) {
      final a = turn + (b + q.of(-0.2, 0.2)) * 2 * math.pi / count;
      final dir = Vector3(math.cos(a), 0, math.sin(a));
      final gone = q.next(), tone = q.next();
      final up = q.of(-0.3, 0.3) * span / whorls;
      var len = ring * q.of(0.75, 1.2) * (1 + lop * dir.x);
      if (gone < gaps && w > 0 && w < whorls - 2) continue;
      if (gone > 0.9) len *= 0.6;
      // (A wall's: nothing out over the road.)
      final ahead = dir.x * fx + dir.z * fz;
      if (ahead > 0.2) len = math.min(len, front / ahead);
      if (len < least) continue;
      final (cx, cz) = mid(y + up);
      final from = Vector3(cx, base + y + up, cz);
      _dwBough(
        n,
        from,
        dir,
        len,
        (0.74 - 0.36 * f + q.of(-0.08, 0.1)) * hang,
        math.min(math.pi / count * 1.25, 0.95 / len) * q.of(0.85, 1.15),
        tone < 0.5
            ? _dwNeedle
            : tone < 0.8
            ? _dwNeedleDark
            : _dwNeedleLight,
        q,
        big: len > bigFrom,
        floor: base + 0.08,
      );
    }
  }
  // (Bare snags: dead branches low on the trunk, crooked, needleless.)
  for (var s = 0; s < snags; s++) {
    final y = q.of(0.5, math.max(1.2, bare * h * 1.2));
    final a = q.of(0, 6.28);
    final dir = Vector3(math.cos(a), 0, math.sin(a));
    final len = q.of(0.5, 1.3);
    final ahead = dir.x * fx + dir.z * fz;
    if (ahead > 0 && len * ahead > front) continue;
    final (cx, cz) = mid(y);
    final from = Vector3(cx, base + y, cz);
    final bend = Vector3(-dir.z, q.of(-0.5, 0.3), dir.x) * (len * 0.22);
    _dwLimb(
      n,
      [
        from,
        from + dir * (len * 0.55) + Vector3(0, len * q.of(-0.1, 0.2), 0),
        from + dir * len + bend,
      ],
      [thick(y) * 0.28, thick(y) * 0.16, 0],
      3,
      _dwBarkDark,
    );
  }
}

/// Dark pine [kind] (0 tall, 1 broad, 2 leaning, 3 young).
void _dwPine(ShapeKit k, int kind) {
  final n = NtKit(k);
  switch (kind) {
    case 0:
      _dwPineAt(n, 0, 0, 0, 14, 11, reach: 2.7, whorls: 21, most: 7);
    case 1:
      _dwPineAt(
        n,
        0,
        0,
        0,
        10,
        23,
        reach: 3.3,
        low: 0.6,
        whorls: 15,
        most: 9,
        bare: 0.24,
        shape: 0.7,
        snags: 3,
      );
    case 3:
      _dwPineAt(
        n,
        0,
        0,
        0,
        3,
        29,
        reach: 1.3,
        low: 0.3,
        whorls: 12,
        most: 8,
        bare: 0,
        snags: 0,
        root: 0.4,
        shape: 0.8,
        gaps: 0.05,
        bigFrom: 0.9,
        least: 0.08,
        hang: 0.6,
      );
    default:
      _dwPineAt(
        n,
        -0.9,
        0,
        0,
        12,
        37,
        reach: 2.6,
        lean: 2.3,
        lop: 0.35,
        whorls: 17,
        most: 6,
        bare: 0.34,
        snags: 6,
      );
  }
  n.done();
}

/// The wood behind a wall's front trees, a section: (how far back, how
/// high, how much of its ragged top it takes).
const _dwWood = <(double, double, double)>[
  (1.5, -0.8, 0),
  (1.45, 0.5, 0),
  (1.75, 3.2, 0.2),
  (2.1, 5.0, 0.6),
  (3.0, 5.7, 1.0),
  (3.7, 3.8, 0.3),
  (3.7, -0.8, 0),
];

/// A wood of dark pines along [p] (see [LiningPoint]), its trees about
/// [height] m, its ends closed or not: 8 m of it straight is the
/// catalogue's ntdPineWall. In front, pines of every size at their own
/// distances from the line, boughs from near the ground; between their
/// trunks the wood's dark; over it the crowns of the trees behind, row
/// behind row, each its own height: the sky shows only between tops.
void _dwPineWall(
  ShapeKit k,
  List<LiningPoint> p, {
  double height = 15,
  bool capStart = true,
  bool capEnd = true,
  int seed = 0,
}) {
  final s = height / 15;
  final n = NtKit(k);
  final a0 = p.first.arc, a1 = p.last.arc;
  // (The trees of a row: one every [gap] m from [first], each numbered
  // along the whole run, so the same tree stands either side of a seam.)
  void row(double first, double gap, void Function(int m, double arc) tree) {
    for (var m = ((a0 - first) / gap - 1e-6).ceil(); ; m++) {
      final arc = first + m * gap;
      if (arc >= a1 - 1e-6) break;
      tree(m, arc);
    }
  }

  // (Where a tree [deep] behind the line at [arc] stands, moved [slip]
  // along it; and the way to the road from there.)
  (double, double, double, double, double) stand(
    double arc,
    double deep,
    double slip,
  ) {
    final (x, y0, z, bx, bz, y1) = _flAt(p, arc);
    final l = math.max(1e-6, math.sqrt(bx * bx + bz * bz));
    return (
      x + bx * deep - bz / l * slip,
      y0 + (y1 - y0) * deep / 3.7,
      z + bz * deep + bx / l * slip,
      -bx / l,
      -bz / l,
    );
  }

  row(0.9, 2.1, (m, arc) {
    double h(int i) => _flHash(m, seed * 7 + i);
    final deep = 0.3 + 0.75 * h(1);
    final (x, y, z, fx, fz) = stand(arc, deep, 0.8 * h(2) - 0.4);
    _dwPineAt(
      n,
      x,
      z,
      y,
      height * (0.6 + 0.42 * h(3)),
      seed + m * 7 + 3,
      reach: (1.8 + 0.6 * h(4)) * s,
      low: 0.45 + 0.5 * h(5),
      whorls: 12,
      most: 5,
      bare: 0.3,
      snags: 2,
      dead: h(6) < 0.22,
      sides: 4,
      fx: fx,
      fz: fz,
      front: deep + 0.7,
    );
  });
  row(0.35, 1.7, (m, arc) {
    double h(int i) => _flHash(m, seed * 7 + 20 + i);
    final deep = 1.9 + 0.7 * h(1);
    final (x, y, z, fx, fz) = stand(arc, deep, 0.6 * h(2) - 0.3);
    final tall = height * (0.86 + 0.32 * h(3));
    _dwPineAt(
      n,
      x,
      z,
      y,
      tall,
      seed + m * 11 + 5,
      reach: (1.9 + 0.5 * h(4)) * s,
      low: tall * (0.24 + 0.1 * h(5)),
      whorls: 8,
      most: 4,
      snags: 0,
      sides: 3,
      root: 0,
      fx: fx,
      fz: fz,
      front: deep + 0.5,
      bigFrom: 9,
    );
  });
  // (The last row: tops only, dark, standing out of the wood's mass.)
  row(0.6, 1.1, (m, arc) {
    double h(int i) => _flHash(m, seed * 7 + 40 + i);
    final (x, y, z, _, _) = stand(arc, 3.0 + 0.4 * h(1), 0.5 * h(2) - 0.25);
    final tall = height * (0.78 + 0.5 * h(3));
    // (Far back in the wood's dark only an outline is seen: a stem and
    // hanging boughs, each a flat spray turned its own way, long and
    // short, some gone.)
    final foot = Vector3(x, y + tall * 0.2, z);
    const tiers = 8;
    for (var t = 0; t < tiers; t++) {
      final u = t / tiers;
      for (var b = 0; b < 3; b++) {
        double g(int i) => _flHash(m * 64 + t * 4 + b, seed * 7 + 50 + i);
        if (g(0) < 0.2 && t > 0) continue;
        final a = 6.28 * (b / 3 + g(1) * 0.3 + t * 0.21);
        final side = Vector3(math.cos(a), 0, math.sin(a));
        final lo = foot + Vector3(0, tall * 0.8 * (u + 0.07 * g(2)), 0);
        final hi = lo + Vector3(0, tall * 0.8 / tiers * (0.7 + 0.9 * g(3)), 0);
        final reach = (1.7 - 1.45 * u) * s * (0.45 + 0.75 * g(4));
        final tip =
            lo + side * reach - Vector3(0, reach * (0.3 + 0.6 * g(5)), 0);
        final c = g(6) < 0.5 ? _dwNeedleDark : _dwNeedle;
        n.tri(lo, hi, tip, c, tex: 'nt_needle', ub: (0, 1), uc: (1, 0));
        n.tri(hi, lo, tip, c, tex: 'nt_needle', ua: (0, 1), uc: (1, 0));
      }
    }
    final crown = foot + Vector3(0, tall * 0.8, 0);
    _dwLimb(n, [foot, crown], [0.07 * s, 0], 3, _dwBarkDark);
  });

  // The wood behind them, one dark mass, its top ragged and never seen
  // but between crowns.
  // (How much of it stands at a point: a run's own ends fall away over
  // their last 2 m.)
  double falls(int j) {
    final end = math.min(capStart ? j : 9, capEnd ? p.length - 1 - j : 9);
    return end == 0 ? 0.4 : (end == 1 ? 0.75 : 1.0);
  }

  // (Its face is trees too, wherever a gap in front shows it: low boughs
  // hung one over another from the ground to its top, each its own size
  // and way, and young tops standing up along its edge.)
  row(0.2, 0.62, (m, arc) {
    var j = 0;
    while (j + 2 < p.length && p[j + 1].arc < arc) {
      j++;
    }
    final t = (arc - p[j].arc) / math.max(1e-6, p[j + 1].arc - p[j].arc);
    final fall = falls(j) + (falls(j + 1) - falls(j)) * t;
    const tiers = 7;
    for (var i = 0; i <= tiers; i++) {
      double h(int v) => _flHash(m * 16 + i, seed * 7 + 90 + v);
      final top = i == tiers;
      final y = (0.5 + (4.9 / (tiers - 1)) * math.min(i, tiers - 1)) * s * fall;
      // (Just before the mass at that height, see [_dwWood].)
      final deep =
          1.45 +
          (y < 3.2 * s ? 0.1 * y / s : 0.32 + 0.2 * (y / s - 3.2)) * fall;
      final (x, g, z, fx, fz) = stand(arc, deep, 0.5 * h(1) - 0.25);
      final ax = -fz, az = fx;
      Vector3 at(double along, double up, double out) =>
          Vector3(x + ax * along + fx * out, g + up, z + az * along + fz * out);
      final wide = (0.42 + 0.4 * h(2)) * s;
      final c = h(3) < 0.3
          ? _dwNeedle
          : (h(3) < 0.75 ? _dwNeedleDark : _dwShade);
      final (a, b, tip) = top
          ? (
              at(-wide, y - 0.8 * s, 0.05),
              at(wide, y - 0.8 * s, 0.05),
              at(0.5 * h(4) - 0.25, y + (0.6 + 1.9 * h(5)) * s * fall, -0.2),
            )
          : (
              at(wide * 0.7, y + 0.55 * s * fall, -0.02),
              at(-wide * 0.7, y + (0.35 + 0.4 * h(5)) * s * fall, -0.02),
              at(
                0.9 * h(4) - 0.45,
                math.max(0.02, y - (0.45 + 0.75 * h(6)) * s),
                0.2 + 0.25 * h(7),
              ),
            );
      // (Its face to the road.)
      final face = (b - a).cross(tip - a);
      final (q, r) = face.x * fx + face.z * fz >= 0 ? (a, b) : (b, a);
      n.tri(q, r, tip, c, tex: 'nt_needle', ub: (0, 1), uc: (1, 0));
    }
  });
  n.done();

  Vector3 at(int j, int r) {
    final q = p[j];
    final (d0, y, rag) = _dwWood[r];
    final fall = falls(j);
    final d = 1.45 + (d0 - 1.45) * fall;
    final top = rag * (1.6 * _flHash(q.i, 31 + seed * 13) - 0.4);
    return Vector3(
      q.x + q.bx * d,
      q.y0 + (q.y1 - q.y0) * d0 / 3.7 + (y < 0 ? y : (y + top) * s * fall),
      q.z + q.bz * d,
    );
  }

  final rows = _dwWood.length;
  final wood = AgGeo();
  for (var r = 0; r + 1 < rows; r++) {
    Vector3 out(int j) {
      final b = Vector3(p[j].bx, 0, p[j].bz);
      return r < 3
          ? (Vector3(0, 0.3, 0) - b)
          : r == 3
          ? (Vector3(0, 1, 0) - b * 0.4)
          : b + Vector3(0, r == 4 ? 0.8 : 0, 0);
    }

    wood.tris.addAll(_flBand(p, at, r, r + 1, out).tris);
  }
  if (capStart) wood.tris.addAll(_flCap(p, at, rows, 0, -1).tris);
  if (capEnd) wood.tris.addAll(_flCap(p, at, rows, p.length - 1, 1).tris);
  // (A black with no colour of its own: the realistic look brings every
  // green up to a leaf's green, blue shows as flat blue patches between
  // the boughs, and this is the shadow under the trees.)
  _frNature(k, wood, Matrix4.identity(), _dwShade, 'nt_needle');
}

// ------------------------------------------------------------- dead trees

/// A dead limb from [from] off along [dir], [len] long and [r] thick at
/// its foot, crooked ([kink]) and drawn [curl] as it goes, down to a
/// point; branches off it, and twigs off those ([depth] 0, 1, 2).
void _dwGrow(
  NtKit n,
  _DwRand q,
  Vector3 from,
  Vector3 dir,
  double len,
  double r,
  int depth, {
  Vector3? curl,
  double kink = 0.42,
  int kids = 2,
}) {
  final segs = depth == 0 ? 4 : (depth == 1 ? 3 : 2);
  final pts = [from], radii = [r], ways = <Vector3>[];
  var d = dir.normalized();
  for (var i = 1; i <= segs; i++) {
    final bend = Vector3(q.of(-1, 1), q.of(-0.7, 0.7), q.of(-1, 1)) * kink;
    d = (d + bend + (curl ?? Vector3.zero()) * (1.6 / segs)).normalized();
    ways.add(d);
    pts.add(pts.last + d * (len / segs * q.of(0.8, 1.2)));
    radii.add(i == segs ? 0 : r * (1 - 0.72 * i / segs));
  }
  _dwLimb(
    n,
    pts,
    radii,
    depth == 0 ? 4 : 3,
    depth == 1 ? _dwDeadDark : _dwDead,
  );
  if (depth >= 2) return;
  for (var c = 0; c < kids; c++) {
    final at = 1 + (c + depth) % (segs - 1);
    // (Off to one side of its limb and a little up, never back along it.)
    final w = ways[at];
    final ref = w.y.abs() > 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0);
    final u = w.cross(ref)..normalize();
    final v = u.cross(w)..normalize();
    final a = q.of(0, 6.28);
    final off =
        w * q.of(0.5, 0.9) +
        (u * math.cos(a) + v * math.sin(a)) * q.of(0.7, 1.1) +
        Vector3(0, 0.25, 0);
    _dwGrow(
      n,
      q,
      pts[at],
      off,
      len * q.of(0.42, 0.6),
      radii[at] * 0.62,
      depth + 1,
      curl: curl == null ? null : curl * 0.5,
      kink: kink * 1.15,
      kids: depth == 0 ? 2 : 1,
    );
  }
}

/// Dead tree [kind] (0 a claw, 1 forked, 2 leaning).
void _dwDeadTree(ShapeKit k, int kind) {
  final n = NtKit(k);
  final q = _DwRand(71 + kind * 13);
  // (The trunk: thick at the foot and fluted where the roots run in,
  // wandering as it climbs to where it [fork]s, [offX] off its foot.)
  final (r0, fork, offX) = const [
    (0.36, 2.0, 0.15),
    (0.32, 2.7, -0.2),
    (0.3, 2.9, 1.35),
  ][kind];
  (double, double) mid(double y) {
    final u = (y / fork).clamp(0.0, 1.0);
    return (
      offX * math.pow(u, 1.4) + 0.1 * math.sin(u * 5 + kind),
      0.09 * math.sin(u * 4 + 1.7 * kind),
    );
  }

  // (The way its leading limb goes.)
  final (lx, lz) = const [(0.0, 0.0), (0.96, 0.3), (0.99, 0.1)][kind];
  NtRing ring(
    double y,
    double r,
    int c, {
    double lobe = 0,
    double turn = 0,
    double lead = 0,
  }) {
    final (mx, mz) = mid(y);
    final cx = mx + lx * lead, cz = mz + lz * lead;
    return NtRing(
      y,
      r,
      c,
      rz: r * 0.86,
      cx: cx,
      cz: cz,
      turn: turn,
      rough: 0.12,
      lobes: lobe > 0 ? 5 : 0,
      lobe: lobe,
      tex: 'nt_bark',
    );
  }

  final neck = r0 * 0.62;
  n.skin(
    [
      ring(-0.8, r0 * 1.2, _dwDeadDark),
      ring(0, r0 * 1.5, _dwDeadDark, lobe: 0.22),
      ring(0.3, r0 * 1.08, _dwDead, lobe: 0.1),
      ring(fork * 0.35, r0 * 0.86, _dwDeadDark, turn: 0.5),
      ring(fork * 0.68, r0 * 0.8, _dwDead),
      if (kind == 0) ...[
        ring(fork * 0.9, neck * 1.25, _dwDeadDark, turn: 0.5),
        ring(fork, neck * 1.05, _dwDead),
      ] else ...[
        // (No flat top: the trunk draws in and goes on up into its
        // leading limb, the others leaving through its shoulders.)
        ring(fork * 0.84, neck * 1.3, _dwDeadDark, turn: 0.5),
        ring(fork + 0.15, neck * 0.95, _dwDead, lead: 0.1),
        ring(fork + 0.6, neck * 0.5, _dwDeadDark, turn: 0.5, lead: 0.36),
      ],
    ],
    6,
    seed: 5 + kind,
    apex: fork + (kind == 0 ? neck * 0.5 : 0.95),
    m: 0.7,
  );
  // (Its roots: out of the foot, over the ground and into it.)
  final roots = kind == 2 ? 4 : 5;
  for (var i = 0; i < roots; i++) {
    final a = (i + q.of(-0.2, 0.2)) * 2 * math.pi / roots + kind;
    final d = Vector3(math.cos(a), 0, math.sin(a));
    final side = Vector3(-d.z, 0, d.x) * q.of(-0.2, 0.2);
    final far = q.of(0.75, 1.05);
    _dwLimb(
      n,
      [
        d * (r0 * 0.7) + Vector3(0, 0.5, 0),
        d * (r0 + 0.25) + Vector3(0, 0.17, 0),
        d * (r0 + far * 0.62) + side + Vector3(0, 0.06, 0),
        d * (r0 + far) + side * 2 + Vector3(0, -0.3, 0),
      ],
      [r0 * 0.44, r0 * 0.34, r0 * 0.24, r0 * 0.1],
      3,
      i.isEven ? _dwDead : _dwDeadDark,
    );
  }
  final (cx, cz) = mid(fork);
  final top = Vector3(cx, fork - (kind == 0 ? 0.15 : 0.4), cz);
  switch (kind) {
    case 0:
      // (A claw: limbs out and up like fingers, their ends hooking in.)
      for (var i = 0; i < 5; i++) {
        final a = i * 2 * math.pi / 5 + q.of(-0.25, 0.25) + 0.4;
        final out = Vector3(math.cos(a), 0, math.sin(a));
        _dwGrow(
          n,
          q,
          top,
          out + Vector3(0, 0.45, 0),
          q.of(3.6, 4.7),
          neck * 0.72,
          0,
          curl: Vector3(0, 0.95, 0) - out * 0.62,
          kink: 0.3,
        );
      }
    case 1:
      // (Forked: two great limbs apart, a lesser one between.)
      for (final (a, tilt, len) in const [
        (0.3, 0.5, 5.0),
        (3.5, 0.62, 4.4),
        (1.9, 1.0, 2.6),
      ]) {
        _dwGrow(
          n,
          q,
          top,
          Vector3(math.cos(a) * tilt, 1, math.sin(a) * tilt),
          len,
          neck * (len > 3 ? 0.95 : 0.7),
          0,
          curl: Vector3(0, 0.25, 0),
          kink: 0.46,
          kids: 2,
        );
      }
    default:
      // (Leaning: its limbs reach on the way it leans and up off its
      // back; one broken short.)
      for (final (dx, dy, dz, len) in const [
        (1.0, 0.55, 0.1, 3.0),
        (0.5, 1.0, -0.5, 2.5),
        (0.2, 0.9, 0.7, 2.2),
        (-0.8, 0.5, 0.2, 1.1),
      ]) {
        _dwGrow(
          n,
          q,
          top,
          Vector3(dx, dy, dz),
          len,
          neck * (len > 2.8 ? 0.95 : 0.8),
          0,
          curl: Vector3(0.1, 0.3, 0),
          kink: 0.48,
          kids: len > 2 ? 2 : 1,
        );
      }
  }
  n.done();
}

// ------------------------------------------------------------- grass

/// 4 x 4 m of grass standing [high] m, its clumps set out by [seed]
/// ([grid] of them a side, [rim] tufts along each side): one family at
/// every height, knee high, waist high or head high, the same mat
/// under it, the same blades and the same sides, so a field steps up
/// from one to the next with no seam. [plumes]: seed heads on thin
/// stalks, standing over the blades. [bent]: how many of its blades
/// hang over at the tip; [thin]: fewer blades to a clump (short grass).
void _dwGrass(
  ShapeKit k,
  int seed, {
  double high = 0.95,
  int grid = 8,
  int rim = 8,
  int plumes = 0,
  double bent = 0.05,
  bool thin = false,
}) {
  final n = NtKit(k);
  final q = _DwRand(seed * 101 + 5);
  const size = 4.0, half = size / 2;
  final f = high / 0.95;
  // (Short grass has thinner blades, tall grass broader ones.)
  final broad = f < 1 ? 0.92 : 1.0;
  // Under the blades a mat lying on the ground, the green of a lawn:
  // whatever the ground is, it is grass between the blades. Its outline
  // is ragged, and each side the next patch's turned about: they lock
  // together, and a field's own edge is no line.
  const jag = [0.0, 0.26, -0.1, 0.2, -0.24, 0.0, 0.24, -0.2, 0.1, -0.26, 0.0];
  n.lying = (_dwRoot, 'nt_leaf');
  final mat = <(Vector3, Vector3, Vector3)>[];
  void under(Vector3 a, Vector3 b, Vector3 c) {
    mat.add((a, b, c));
    n.tri(
      a,
      b,
      c,
      _dwRoot,
      tex: 'nt_leaf',
      ua: (a.x / 3, a.z / 3),
      ub: (b.x / 3, b.z / 3),
      uc: (c.x / 3, c.z / 3),
    );
  }

  // How high the mat lies at ([x], [z]) (0: none there).
  double matAt(double x, double z) {
    for (final (a, b, c) in mat) {
      final d = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
      if (d.abs() < 1e-9) continue;
      final u = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d;
      final v = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d;
      if (u < 0 || v < 0 || u + v > 1) continue;
      return a.y * u + b.y * v + c.y * (1 - u - v);
    }
    return 0;
  }

  // How far from [foot] up its side to [to] a blade comes out of the mat:
  // it starts there, for what is under the mat is never seen, and with no
  // depth buffer it would show through.
  double out(Vector3 foot, Vector3 to) {
    var s = 0.0;
    for (var i = 0; i < 6; i++) {
      final p = foot + (to - foot) * s;
      s = math.min(0.9, matAt(p.x, p.z) / (to.y - foot.y));
    }
    return s;
  }

  const inner = 1.45;
  final ring = [
    for (final (x, z) in const [(1, 1), (1, -1), (-1, -1), (-1, 1)])
      Vector3(x * inner, 0.03, z * inner),
  ];
  under(ring[0], ring[1], ring[2]);
  under(ring[0], ring[2], ring[3]);
  for (var e = 0; e < 4; e++) {
    final from = ring[e], to = ring[(e + 1) % 4];
    final along = (to - from).normalized();
    final out = Vector3(-along.z, 0, along.x);
    final start = (from + to) * 0.5 + out * (half - inner) - along * half;
    final edge = [
      for (var i = 0; i <= 10; i++)
        start + along * (size * i / 10) + out * jag[i]
          ..y = 0.015,
    ];
    for (var i = 0; i < 10; i++) {
      under(i < 5 ? from : to, edge[i], edge[i + 1]);
    }
    under(from, edge[5], to);
  }

  // A blade from [foot] to [tip], [across] its foot either way, a face
  // each side; [knee]: bent there, its tip hanging over.
  void blade(
    Vector3 foot,
    Vector3 tip,
    Vector3 across,
    int c, {
    Vector3? knee,
  }) {
    var l = foot - across, r = foot + across;
    if (knee == null) {
      final a = out(l, tip), b = out(r, tip);
      l += (tip - l) * a;
      r += (tip - r) * b;
      _dwBlades(n, l, r, tip, c, up: (a, b, 1), over: (a / 2, 1 - b / 2, 0.5));
    } else {
      final kl = knee - across * 0.6, kr = knee + across * 0.6;
      final a = out(l, kl), b = out(r, kr);
      l += (kl - l) * a;
      r += (kr - r) * b;
      final (ua, ub) = (0.8 * a, 0.8 * b);
      final (oa, ob) = (0.2 * a, 1 - 0.2 * b);
      _dwBlades(n, l, r, kr, c, up: (ua, ub, 0.8), over: (oa, ob, 0.8));
      _dwBlades(n, l, kr, kl, c, up: (ua, 0.8, 0.8), over: (oa, 0.8, 0.2));
      _dwBlades(n, kl, kr, tip, c, up: (0.8, 0.8, 1), over: (0.2, 0.8, 0.5));
    }
  }

  // The grass: clumps all over with no order to them, each a fan of
  // tall blades from one root leaning out their own ways, a short dark
  // one at their feet; some bent over, some dry.
  void clump(double x, double z, double top, int count) {
    final turn = q.of(0, 6.28);
    final dry = q.next() < 0.14;
    for (var b = 0; b < count; b++) {
      final a = turn + b * 2.4 + q.of(-0.5, 0.5);
      final way = Vector3(math.cos(a), 0, math.sin(a));
      final face = a + math.pi / 2 + q.of(-0.9, 0.9);
      final short = count > 3 && b == count - 1;
      final tall = short ? top * q.of(0.45, 0.62) : top * q.of(0.78, 1.0);
      final wide = (short ? q.of(0.1, 0.14) : q.of(0.06, 0.095)) * broad;
      final across = Vector3(math.cos(face), 0, math.sin(face)) * wide;
      final foot = Vector3(x, 0, z) + way * q.of(0.02, 0.14);
      final lean =
          (b == 0 ? q.of(0, 0.08) : q.of(0.12, 0.42)) * tall * (thin ? 1.7 : 1);
      final pick = q.next();
      final c = short
          ? _dwBladeDark
          : dry && pick < 0.7 || pick > 0.95
          ? _dwBladeDry
          : pick < 0.3
          ? _dwBladeDark
          : _dwBlade;
      if (!short && q.next() < bent) {
        final knee = foot + way * (lean * 0.7) + Vector3(0, tall * 0.84, 0);
        final over = Vector3(0, q.of(-0.2, -0.02) * f, 0);
        blade(
          foot,
          knee + way * (q.of(0.2, 0.36) * f) + over,
          across,
          c,
          knee: knee,
        );
      } else {
        blade(foot, foot + way * lean + Vector3(0, tall, 0), across, c);
      }
    }
  }

  // (Spread evenly, then each moved its own way: no gaps, no rows.)
  for (var i = 0; i < grid; i++) {
    for (var j = 0; j < grid; j++) {
      clump(
        -half + size * (i + q.of(0.0, 1.0)) / grid,
        -half + size * (j + q.of(0.0, 1.0)) / grid,
        high * q.of(0.84, 1.0),
        thin
            ? ((i + j).isEven ? 2 : 3)
            : (i * 3 + j * 5) % 3 == 0
            ? 4
            : 5,
      );
    }
  }
  // (The rim: rooted along each side and leaning out over it, straw at
  // the foot, further here than there: they cover the dark's own edge,
  // and where another patch stands they are lost in its grass.)
  for (var e = 0; e < 4; e++) {
    for (var t = 0; t < rim; t++) {
      final along = -half + size * (t + q.of(0.0, 1.0)) / rim;
      final at = half + q.of(-0.3, 0.08);
      final (x, z, ox, oz) = switch (e) {
        0 => (at, along, 1.0, 0.0),
        1 => (-at, along, -1.0, 0.0),
        2 => (along, at, 0.0, 1.0),
        _ => (along, -at, 0.0, -1.0),
      };
      final far = (q.next() < 0.3 ? q.of(0.3, 0.5) : q.of(0.1, 0.3)) * broad;
      for (var b = 0; b < 3; b++) {
        final slew = q.of(-0.8, 0.8);
        final way = Vector3(
          ox * math.cos(slew) - oz * math.sin(slew),
          0,
          oz * math.cos(slew) + ox * math.sin(slew),
        );
        final foot = Vector3(x, 0, z) + Vector3(oz, 0, ox) * q.of(-0.12, 0.12);
        final tall =
            (b == 0
                ? q.of(0.55, 0.8)
                : b == 1
                ? q.of(0.3, 0.55)
                : q.of(0.1, 0.22)) *
            f;
        blade(
          foot,
          foot +
              way * (b == 2 ? q.of(0.38, 0.6) : far * q.of(0.7, 1.2)) +
              Vector3(0, tall, 0),
          Vector3(-way.z, 0, way.x) * (q.of(0.06, 0.1) * broad),
          b == 2 || q.next() < 0.35 ? _dwBladeDry : _dwBladeDark,
        );
      }
    }
  }
  // (Seed heads, all leaning the way the wind has them: a thin stalk,
  // and down its top a fan of thin slips out to one side, each to its
  // own point and hanging a little. Most stand over the blades, some
  // low among them.)
  for (var i = 0; i < plumes; i++) {
    final foot = Vector3(q.of(-1.8, 1.8), 0, q.of(-1.8, 1.8));
    final wa = 0.4 + q.of(-0.25, 0.25);
    final wind = Vector3(math.cos(wa), 0, math.sin(wa));
    final up = high * (i % 3 == 2 ? q.of(0.72, 0.92) : q.of(1.04, 1.24));
    final top = foot + wind * q.of(0.1, 0.25) + Vector3(0, up, 0);
    final a = q.of(0, 3.14);
    blade(foot, top, Vector3(math.cos(a), 0, math.sin(a)) * 0.022, _dwBladeDry);
    for (var sl = 0; sl < 5; sl++) {
      final from = top - Vector3(0, 0.07 * sl, 0);
      final tilt = 0.35 + 0.22 * sl + q.of(-0.1, 0.1);
      final sa = wa + q.of(-0.35, 0.35);
      final long = q.of(0.3, 0.48) * (1 - 0.08 * sl);
      final tip =
          from +
          Vector3(math.cos(sa), 0, math.sin(sa)) * (long * math.sin(tilt)) +
          Vector3(0, long * math.cos(tilt) - long * 0.22, 0);
      final w = Vector3(0, 0.035, 0);
      final c = (i + sl).isEven ? _dwPlume : _dwPlumeDark;
      _dwBlades(n, from - w, from + w, tip, c, up: (0.6, 0.6, 1));
    }
  }
  n.done();
}

/// One triangle of a blade, a face each side, in the blade picture:
/// [up] is how far from root (0) to tip (1) each corner is, [over] how
/// far across.
void _dwBlades(
  NtKit n,
  Vector3 a,
  Vector3 b,
  Vector3 e,
  int c, {
  (double, double, double) up = (0, 0, 1),
  (double, double, double) over = (0, 1, 0.5),
}) {
  (double, double) at(double u, double v) => (0.05 + 0.9 * u, 0.985 - 0.97 * v);
  final ua = at(over.$1, up.$1), ub = at(over.$2, up.$2);
  final ue = at(over.$3, up.$3);
  n.tri(a, b, e, c, tex: 'nt_blade', ua: ua, ub: ub, uc: ue);
  n.tri(b, a, e, c, tex: 'nt_blade', ua: ub, ub: ua, uc: ue);
}

// ---------------------------------------------------------- earth bank

/// A bank of earth along [p], from the land at each point ([LiningPoint]'s
/// `y0`) up to the land it holds behind it (`y1`): bare soil worn in under
/// the lip, the turf hanging over it in tufts, a root here and there. Where
/// there is nothing to hold it runs out into the slope.
void _dwEarthBank(
  ShapeKit k,
  List<LiningPoint> p, {
  bool capStart = true,
  bool capEnd = true,
  int seed = 0,
}) {
  final n = NtKit(k);
  final a0 = p.first.arc, a1 = p.last.arc;
  final count = math.max(1, ((a1 - a0) * 2).round());
  // (Numbered along the whole run, so spans meet: its columns are half a
  // metre apart.)
  double h(int j, int r) => _flHash((a0 * 2).round() + j, seed * 13 + r);
  double arcOf(int j) => a0 + (a1 - a0) * j / count;
  double riseAt(int j) {
    final q = _flAt(p, arcOf(j));
    return math.max(0.0, q.$6 - q.$2);
  }

  // Rows from the foot up: (how far up, how far back, how rough). The soil
  // leans back, then is hollow under the turf, which stands out over it.
  const rows = [
    (-1.0, 0.0, 0.0),
    (0.16, 0.10, 0.12),
    (0.46, 0.26, 0.2),
    (0.8, 0.46, 0.14),
    (0.93, 0.44, 0.06),
  ];
  Vector3 at(int j, int r) {
    final (x, y0, z, bx, bz, _) = _flAt(p, arcOf(j));
    final rise = riseAt(j), s = math.min(1.0, rise / 0.8);
    if (r < rows.length) {
      final (up, back, rough) = rows[r];
      final d = (back + rough * h(j, r)) * s;
      final y = up < 0
          ? -0.25
          : rise *
                (up + (r == rows.length - 1 ? 0 : 0.08 * (h(j, r + 9) - .5)));
      return Vector3(x + bx * d, y0 + y - 0.06 * (1 - s), z + bz * d);
    }
    // (The turf: under its lip, over its lip, back to the land.)
    final lip = (0.16 + 0.2 * h(j, 21)) * s;
    final (d, y) = switch (r - rows.length) {
      0 => (lip + 0.05, rise - (0.15 + 0.12 * h(j, 22)) * s),
      1 => (lip + 0.1 * s, rise + 0.03),
      2 => (0.9, rise + 0.05),
      _ => (1.9, rise - 0.16),
    };
    // (With nothing to hold, it is under the land.)
    return Vector3(x + bx * d, y0 + y - 0.12 * (1 - s), z + bz * d);
  }

  const tones = [_dwEarth, _dwEarthPale, _dwEarth, _dwEarthDark];
  final turf = rows.length;
  void quad(int j, int ra, int rb, int c, String tex, double scale) {
    final a = at(j, ra), b = at(j + 1, ra), e = at(j + 1, rb), f = at(j, rb);
    final u0 = arcOf(j) / scale, u1 = arcOf(j + 1) / scale;
    double v(Vector3 q, int r) =>
        r > turf ? (r - turf) * 0.9 / scale : q.y / scale;
    n.tri(
      a,
      b,
      e,
      c,
      tex: tex,
      ua: (u0, v(a, ra)),
      ub: (u1, v(b, ra)),
      uc: (u1, v(e, rb)),
    );
    n.tri(
      a,
      e,
      f,
      c,
      tex: tex,
      ua: (u0, v(a, ra)),
      ub: (u1, v(e, rb)),
      uc: (u0, v(f, rb)),
    );
  }

  // (Drawn left to right its front is to the right: seen from there the
  // line runs right to left, so columns go round the other way.)
  for (var j = 0; j < count; j++) {
    if (riseAt(j) < 0.04 && riseAt(j + 1) < 0.04) continue;
    for (var r = 0; r + 1 < rows.length; r++) {
      quad(j, r, r + 1, tones[r], 'np_earth', 1.6);
    }
    quad(j, rows.length - 1, turf, _dwEarthDark, 'np_earth', 1.6);
    quad(j, turf, turf + 1, _dwTurf, 'np_turf', 2);
    quad(j, turf + 1, turf + 2, _dwTurf, 'np_turf', 2);
    quad(j, turf + 2, turf + 3, _dwTurf, 'np_turf', 2);
  }
  // Its ends and its back, where it stands by itself.
  for (final (j, on) in [(0, capStart), (count, capEnd)]) {
    if (!on || riseAt(j) < 0.3) continue;
    final foot = _flAt(p, arcOf(j));
    final low = Vector3(
      foot.$1 + foot.$4 * 1.9,
      foot.$2 - 0.25,
      foot.$3 + foot.$5 * 1.9,
    );
    // (Cut so no two of its triangles lie over each other: the hollow
    // under the turf is not seen from its low back corner.)
    const soilTop = 4;
    Vector3 q(int r) => r < 0 ? low : at(j, r);
    (double, double) uv(Vector3 v) => ((v - low).length / 1.6, v.y / 1.6);
    for (final (r0, r1, r2) in [
      for (var r = 0; r < soilTop - 1; r++) (r, r + 1, -1),
      (soilTop - 1, soilTop, turf + 3),
      (soilTop - 1, turf + 3, -1),
      for (var r = turf; r < turf + 3; r++) (r, r + 1, soilTop),
    ]) {
      final a = q(j == 0 ? r0 : r1), b = q(j == 0 ? r1 : r0), c = q(r2);
      n.tri(
        a,
        b,
        c,
        _dwEarthDark,
        tex: 'np_earth',
        ua: uv(a),
        ub: uv(b),
        uc: uv(c),
      );
    }
  }
  for (var j = 0; j < count; j++) {
    final a = _flAt(p, arcOf(j)), b = _flAt(p, arcOf(j + 1));
    if (riseAt(j) < 0.1 || riseAt(j + 1) < 0.1) continue;
    final ta = at(j, turf + 3), tb = at(j + 1, turf + 3);
    final la = Vector3(ta.x, a.$2 - 0.25, ta.z);
    final lb = Vector3(tb.x, b.$2 - 0.25, tb.z);
    n.tri(
      ta,
      tb,
      lb,
      _dwEarthDark,
      tex: 'np_earth',
      ua: (0, 1),
      ub: (0.3, 1),
      uc: (0.3, 0),
    );
    n.tri(
      ta,
      lb,
      la,
      _dwEarthDark,
      tex: 'np_earth',
      ua: (0, 1),
      ub: (0.3, 0),
      uc: (0, 0),
    );
  }

  // Grass along the lip: some standing, some hanging over the edge.
  for (var j = 0; j < count; j++) {
    final rise = math.min(riseAt(j), riseAt(j + 1));
    if (rise < 0.35) continue;
    for (var t = 0; t < 3; t++) {
      double q(int i) => _flHash((a0 * 2).round() * 3 + j * 3 + t, seed + i);
      final f = (t + q(50)) / 3;
      final lip = at(j, turf + 1) * (1 - f) + at(j + 1, turf + 1) * f;
      final (_, _, _, bx, bz, _) = _flAt(p, arcOf(j));
      final l = math.max(1e-6, math.sqrt(bx * bx + bz * bz));
      final out = Vector3(-bx / l, 0, -bz / l);
      final side = Vector3(out.z, 0, -out.x);
      final hang = t != 1;
      for (var b = 0; b < 3; b++) {
        final slew = side * ((b - 1) * 0.12 + 0.1 * (q(51 + b) - 0.5));
        final foot = lip - out * (hang ? 0.03 : 0.12) + slew;
        final tip = hang
            ? foot +
                  out * (0.12 + 0.14 * q(55 + b)) +
                  slew +
                  Vector3(0, -0.12 - 0.28 * q(58 + b), 0)
            : foot +
                  out * (0.1 * q(55 + b)) +
                  slew * 1.4 +
                  Vector3(0, 0.14 + 0.2 * q(58 + b), 0);
        final c = q(61 + b);
        _dwBlades(
          n,
          foot - side * 0.05,
          foot + side * 0.05,
          tip,
          c < 0.2
              ? _dwBladeDry
              : c < 0.6
              ? _dwBladeDark
              : _dwBlade,
        );
      }
    }
    // A root out of the soil, back in lower down.
    if (rise > 0.8 && h(j, 70) < 0.16) {
      final a = at(j, 4), b = at(j, 3), c = at(j, 2);
      final (_, _, _, bx, bz, _) = _flAt(p, arcOf(j));
      final out = Vector3(-bx, 0, -bz) * 0.1;
      final way = Vector3(-bz, 0, bx) * (0.5 * (h(j, 71) - 0.5));
      _dwLimb(
        n,
        [
          a - out,
          b + out + way * 0.4,
          c + out * 0.8 + way,
          c - out + way * 1.5,
        ],
        [0.03, 0.028, 0.02, 0.012],
        4,
        _dwBark,
      );
    }
  }
  n.done();
}

// ------------------------------------------------------------- by water

/// A long leaf from [foot] by [mid] to its point [tip], [w0] and [w1]
/// either way [side] at its foot and middle; [low] below, [high] above.
void _dwLeaf(
  NtKit n,
  Vector3 foot,
  Vector3 mid,
  Vector3 tip,
  Vector3 side,
  double w0,
  double w1,
  int low,
  int high,
) {
  final fl = foot - side * w0, fr = foot + side * w0;
  final ml = mid - side * w1, mr = mid + side * w1;
  _dwBlades(n, fl, fr, mr, low, up: (0, 0, 0.55), over: (0, 1, 1));
  _dwBlades(n, fl, mr, ml, low, up: (0, 0.55, 0.55), over: (0, 1, 0));
  _dwBlades(n, ml, mr, tip, high, up: (0.55, 0.55, 1));
}

/// Cattails standing between ([x0], [z0]) and ([x1], [z1]): [leaves]
/// long stiff leaves up to [high] m in [clusters] bunches, some dry and
/// broken over, and [heads] brown heads on their own stalks among them.
void _dwCattailStand(
  NtKit n,
  _DwRand q,
  double x0,
  double z0,
  double x1,
  double z1, {
  required int leaves,
  required int heads,
  required int clusters,
  double high = 2.1,
  double least = 0.55,
  double spread = 0.2,
  int fill = 0,
  int feet = 0,
}) {
  final at = [
    for (var c = 0; c < clusters; c++)
      Vector3(
        x0 + (x1 - x0) * (c + q.of(0.1, 0.9)) / clusters,
        0,
        q.of(z0, z1),
      ),
  ];
  Vector3 spot() {
    final a = q.of(0, 6.28);
    return at[(q.next() * clusters).floor() % clusters] +
        Vector3(math.cos(a), 0, math.sin(a)) * q.of(0, spread);
  }

  for (var i = 0; i < leaves; i++) {
    final foot = spot();
    final a = q.of(0, 6.28), b = a + 1.57 + q.of(-0.8, 0.8);
    final way = Vector3(math.cos(a), 0, math.sin(a));
    final side = Vector3(math.cos(b), 0, math.sin(b));
    final tall = high * q.of(least, 1.0), lean = tall * q.of(0.04, 0.24);
    final dry = q.next() < 0.2;
    final mid = foot + way * (lean * 0.4) + Vector3(0, tall * 0.62, 0);
    // (A dry one is broken over at its middle.)
    final tip = dry && q.next() < 0.6
        ? mid + way * q.of(0.3, 0.55) + Vector3(0, q.of(-0.35, 0.05), 0)
        : foot + way * lean + Vector3(0, tall, 0);
    final pick = q.next();
    _dwLeaf(
      n,
      foot,
      mid,
      tip,
      side,
      0.034,
      0.027,
      dry ? _dwBladeDry : _dwBladeDark,
      dry
          ? _dwBladeDry
          : pick < 0.6
          ? _dwBlade
          : _dwBladeDark,
    );
  }
  // (Plain blades among them, and short ones leaning out round the
  // foot: they stand in the ground, or in the water.)
  for (var i = 0; i < fill + feet; i++) {
    final low = i >= fill;
    final foot = spot();
    final a = q.of(0, 6.28), b = a + 1.57 + q.of(-0.8, 0.8);
    final way = Vector3(math.cos(a), 0, math.sin(a));
    final w = Vector3(math.cos(b), 0, math.sin(b)) * (low ? 0.03 : 0.036);
    final tall = low ? q.of(0.2, 0.45) : high * q.of(0.3, 0.8);
    final tip =
        foot +
        way * (low ? q.of(0.25, 0.5) : tall * q.of(0.05, 0.3)) +
        Vector3(0, tall, 0);
    final c = low && i.isEven || q.next() < 0.2 ? _dwBladeDry : _dwBladeDark;
    _dwBlades(n, foot - w, foot + w, tip, c);
  }
  // (The heads: each a plain sausage, as thick all its length and blunt
  // at both ends, on a stalk of its own, a thin spike standing out of
  // its top.)
  for (var i = 0; i < heads; i++) {
    final foot = spot();
    final lean = Vector3(q.of(-0.08, 0.08), 1, q.of(-0.08, 0.08)).normalized();
    final from = foot + lean * (high * q.of(0.6, 0.84));
    final long = q.of(0.2, 0.28);
    final a = q.of(0, 3.14);
    n.strip(
      [foot, from],
      const [0.014, 0.011],
      Vector3(math.cos(a), 0, math.sin(a)),
      _dwBlade,
    );
    final end = from + lean * long;
    _dwLimb(
      n,
      [from, from + lean * 0.022, end - lean * 0.022, end],
      const [0.014, 0.033, 0.033, 0.014],
      4,
      _dwCattail,
    );
    _dwLimb(
      n,
      [end, end + lean * q.of(0.1, 0.16)],
      const [0.008, 0],
      3,
      _dwBlade,
    );
  }
}

/// A clump of cattails, as at a pond's edge.
void _dwCattails(ShapeKit k) {
  final n = NtKit(k);
  final q = _DwRand(211);
  _dwCattailStand(
    n,
    q,
    -0.38,
    -0.38,
    0.38,
    0.38,
    leaves: 54,
    heads: 10,
    clusters: 6,
    feet: 14,
  );
  n.done();
}

/// 4 m of cattails along a bank (its length along x), low broad leaves
/// at their feet: set end to end they are one stand along a shore.
void _dwCattailBank(ShapeKit k) {
  final n = NtKit(k);
  final q = _DwRand(223);
  // (Its bunches go on a little past both ends, into the next piece's.)
  _dwCattailStand(
    n,
    q,
    -2.15,
    -0.3,
    2.15,
    0.3,
    leaves: 56,
    heads: 9,
    clusters: 13,
    high: 1.95,
    least: 0.42,
    fill: 84,
    spread: 0.34,
    feet: 12,
  );
  // (Broad leaves low at the water's edge, a few to a plant.)
  for (var r = 0; r < 5; r++) {
    final c = Vector3(-2 + 4 * (r + q.of(0.2, 0.8)) / 5, 0, q.of(0.25, 0.5));
    final turn = q.of(0, 6.28);
    for (var l = 0; l < 4; l++) {
      final a = turn + l * 1.6 + q.of(-0.3, 0.3);
      final way = Vector3(math.cos(a), 0, math.sin(a));
      final side = Vector3(-way.z, 0, way.x);
      final long = q.of(0.3, 0.45);
      final foot = c + Vector3(0, 0.03, 0);
      final mid = c + way * (long * 0.55) + Vector3(0, q.of(0.12, 0.2), 0);
      final tip = c + way * long + Vector3(0, q.of(0.06, 0.16), 0);
      final tone = l.isEven ? _dwBroad : _dwReed;
      for (final sgn in const [-1.0, 1.0]) {
        final e = mid + side * (sgn * long * 0.3) - Vector3(0, 0.03, 0);
        n.tri(foot, sgn > 0 ? e : tip, sgn > 0 ? tip : e, tone, tex: 'nt_leaf');
        n.tri(foot, sgn > 0 ? tip : e, sgn > 0 ? e : tip, tone, tex: 'nt_leaf');
      }
    }
  }
  n.done();
}

/// A clump of tall reeds: stems straw below and green above, their
/// leaves standing off them, feathery heads hanging over at the top and
/// last year's dead blades fallen about their feet.
void _dwReedClump(ShapeKit k) {
  final n = NtKit(k);
  final q = _DwRand(239);
  Vector3 spot() {
    final a = q.of(0, 6.28), r = 0.66 * math.sqrt(q.next());
    return Vector3(math.cos(a) * r, 0, math.sin(a) * r);
  }

  for (var i = 0; i < 44; i++) {
    final foot = spot();
    // (Out from the clump's middle, more the nearer its edge.)
    final way = (foot + Vector3(q.of(-0.3, 0.3), 0, q.of(-0.3, 0.3)))..y = 0;
    final out = way.length < 1e-3 ? Vector3(1, 0, 0) : way.normalized();
    final b = q.of(0, 6.28);
    final side = Vector3(math.cos(b), 0, math.sin(b));
    final tall = q.of(1.5, 2.15), lean = tall * (0.03 + 0.2 * foot.length);
    final mid =
        foot + out * (lean * 0.35) + Vector3(0, tall * q.of(0.4, 0.52), 0);
    final tip = foot + out * lean + Vector3(0, tall, 0);
    final green = q.next() < 0.6 ? _dwReed : _dwBladeDark;
    _dwLeaf(n, foot, mid, tip, side, 0.028, 0.03, _dwBladeDry, green);
    // (A leaf or two off the stem, out and up.)
    for (var l = 0; l < 2; l++) {
      final from = mid + (tip - mid) * q.of(0.05, 0.6);
      final a = q.of(0, 6.28);
      final off = Vector3(math.cos(a), 0, math.sin(a));
      final end = from + off * q.of(0.3, 0.5) + Vector3(0, q.of(0.05, 0.4), 0);
      final w = Vector3(-off.z, 0, off.x) * 0.03;
      _dwBlades(n, from - w, from + w, end, green, up: (0.45, 0.45, 1));
    }
  }
  for (var i = 0; i < 18; i++) {
    final foot = spot();
    final a = q.of(0, 6.28);
    final way = Vector3(math.cos(a), 0, math.sin(a));
    final top = foot + way * q.of(0.1, 0.45) + Vector3(0, q.of(2.1, 2.6), 0);
    n.strip(
      [foot, top],
      const [0.012, 0.009],
      Vector3(-way.z, 0, way.x),
      _dwBladeDry,
    );
    // (The head: out, over and hanging.)
    n.strip(
      [
        top,
        top + way * 0.2 + Vector3(0, 0.05, 0),
        top + way * q.of(0.42, 0.55) + Vector3(0, q.of(-0.26, -0.1), 0),
      ],
      const [0.012, 0.042, 0],
      Vector3(-way.z, 0.4, way.x),
      i % 3 == 0 ? _dwPlumeDark : _dwPlume,
      tex: 'nt_frond',
    );
  }
  for (var i = 0; i < 26; i++) {
    final a = q.of(0, 6.28);
    final way = Vector3(math.cos(a), 0, math.sin(a));
    final foot = way * q.of(0.3, 0.7);
    final end = foot + way * q.of(0.35, 0.6) + Vector3(0, q.of(0.08, 0.5), 0);
    final w = Vector3(-way.z, 0, way.x) * 0.035;
    _dwBlades(n, foot - w, foot + w, end, _dwBladeDry);
  }
  n.done();
}

// ------------------------------------------------------------- registry

/// Those with a Photo look too.
const _dwTrees = {
  'ntdPineTall', 'ntdPineBroad', 'ntdPineLean', 'ntdPineYoung', //
  'ntdDeadClaw', 'ntdDeadForked', 'ntdDeadLean',
};

/// The dark woods (see the top of dark_woods.dart).
final darkWoodsObjects = <RoomObjectType>[
  for (final (id, name, cells, tall, build)
      in <(String, String, int, double, void Function(ShapeKit))>[
        ('ntdPineTall', 'Dark pine, tall', 3, 14, (k) => _dwPine(k, 0)),
        ('ntdPineBroad', 'Dark pine, broad', 3, 10, (k) => _dwPine(k, 1)),
        ('ntdPineLean', 'Dark pine, leaning', 3, 12, (k) => _dwPine(k, 2)),
        ('ntdPineYoung', 'Dark pine, young', 2, 3, (k) => _dwPine(k, 3)),
        ('ntdDeadClaw', 'Dead tree, claw', 2, 6, (k) => _dwDeadTree(k, 0)),
        ('ntdDeadForked', 'Dead tree, forked', 2, 7, (k) => _dwDeadTree(k, 1)),
        ('ntdDeadLean', 'Dead tree, leaning', 2, 5.3, (k) => _dwDeadTree(k, 2)),
        (
          'ntdGrassKnee',
          'Grass, knee high',
          8,
          0.55,
          (k) => _dwGrass(k, 3, high: 0.5, grid: 10, rim: 4, thin: true),
        ),
        (
          'ntdGrassKnee2',
          'Grass, knee high, another',
          8,
          0.55,
          (k) => _dwGrass(k, 4, high: 0.5, grid: 10, rim: 4, thin: true),
        ),
        ('ntdGrassDeep', 'Grass, waist high', 8, 1.0, (k) => _dwGrass(k, 1)),
        (
          'ntdGrassDeep2',
          'Grass, waist high, another',
          8,
          1.0,
          (k) => _dwGrass(k, 2),
        ),
        (
          'ntdGrassHead',
          'Grass, head high',
          8,
          2.0,
          (k) =>
              _dwGrass(k, 5, high: 1.6, grid: 7, rim: 6, plumes: 8, bent: 0.14),
        ),
        (
          'ntdGrassHead2',
          'Grass, head high, another',
          8,
          2.0,
          (k) =>
              _dwGrass(k, 6, high: 1.6, grid: 7, rim: 6, plumes: 5, bent: 0.14),
        ),
        ('ntdCattails', 'Cattails, a clump', 3, 2.3, _dwCattails),
        ('ntdReedClump', 'Reeds, a tall clump', 4, 2.7, _dwReedClump),
      ])
    RoomObjectType(
      id,
      name,
      'Forest',
      cells,
      cells,
      tall,
      build,
      // (Grass has no second picture to swap to.)
      tags: _dwTrees.contains(id) ? _frPhoto : const RoomTags(),
    ),
  RoomObjectType(
    'ntdCattailBank',
    'Cattails, 4 m of bank',
    'Forest',
    8,
    2,
    2.1,
    _dwCattailBank,
  ),
  RoomObjectType(
    'ntdPineWall',
    'Wall of dark pines',
    'Forest',
    16,
    10,
    18.8,
    (k) => _dwPineWall(k, _flStraight(8, 1.5)),
    tags: _frPhoto,
  ),
  RoomObjectType(
    'ntdEarthBank',
    'Earth bank',
    'Forest',
    16,
    4,
    1.8,
    (k) => _dwEarthBank(k, [
      for (final q in _flStraight(8, 0.9))
        (
          x: q.x,
          z: q.z,
          bx: q.bx,
          bz: q.bz,
          y0: 0.0,
          y1: 1.5,
          arc: q.arc,
          i: q.i,
        ),
    ]),
    tags: _frPhoto,
  ),
];

const _dwPineSlots = [
  ColourSlot('body', [_dwNeedle, _dwNeedleDark, _dwNeedleLight]),
  ColourSlot('trim', [_dwBark, _dwBarkDark]),
];
const _dwGrassSlots = [
  ColourSlot('body', [_dwBlade, _dwBladeDark, _dwBladeDry, _dwRoot]),
];
const _dwGrassPlumeSlots = [
  ColourSlot('body', [_dwBlade, _dwBladeDark, _dwBladeDry, _dwRoot]),
  ColourSlot('trim', [_dwPlume, _dwPlumeDark]),
];
const _dwCattailSlots = [
  ColourSlot('body', [_dwBlade, _dwBladeDark, _dwBladeDry, _dwBroad]),
  ColourSlot('trim', [_dwCattail]),
];

/// The young pine's other colours: ones that stand out among the dark
/// pines (a tree that shuts a way should be seen to).
final _darkWoodsWays = <String, List<RoomColourway>>{
  'ntdPineYoung': [
    _way('rust', 'Dying, rust', body: 0xFFA2582C, trim: 0xFF4A3A34),
    _way('ashen', 'Ashen green', body: 0xFF93A08A, trim: 0xFF5C5450),
    _way('wine', 'Wine red', body: 0xFF7C2C34, trim: 0xFF3A3032),
  ],
};
const _darkWoodsSlots = <String, List<ColourSlot>>{
  'ntdEarthBank': [
    ColourSlot('body', [_dwEarth, _dwEarthDark, _dwEarthPale]),
    ColourSlot('accent', [_dwTurf, _dwBlade, _dwBladeDark, _dwBladeDry]),
    ColourSlot('trim', [_dwBark]),
  ],
  'ntdPineTall': _dwPineSlots,
  'ntdPineBroad': _dwPineSlots,
  'ntdPineLean': _dwPineSlots,
  'ntdPineYoung': _dwPineSlots,
  'ntdPineWall': [
    ColourSlot('body', [_dwNeedle, _dwNeedleDark, _dwNeedleLight, _dwShade]),
    ColourSlot('trim', [_dwBark, _dwBarkDark]),
  ],
  'ntdDeadClaw': [
    ColourSlot('body', [_dwDead, _dwDeadDark]),
  ],
  'ntdDeadForked': [
    ColourSlot('body', [_dwDead, _dwDeadDark]),
  ],
  'ntdDeadLean': [
    ColourSlot('body', [_dwDead, _dwDeadDark]),
  ],
  'ntdGrassKnee': _dwGrassSlots,
  'ntdGrassKnee2': _dwGrassSlots,
  'ntdGrassDeep': _dwGrassSlots,
  'ntdGrassDeep2': _dwGrassSlots,
  'ntdGrassHead': _dwGrassPlumeSlots,
  'ntdGrassHead2': _dwGrassPlumeSlots,
  'ntdCattails': _dwCattailSlots,
  'ntdCattailBank': _dwCattailSlots,
  'ntdReedClump': [
    ColourSlot('body', [_dwReed, _dwBladeDark, _dwBladeDry]),
    ColourSlot('trim', [_dwPlume, _dwPlumeDark]),
  ],
};
