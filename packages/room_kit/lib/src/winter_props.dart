part of 'street_objects.dart';

// The snowy mountain town's own things (master list step 10c, from the
// owner's 19 snow photos, 2026-12-21: the snowman in the snowy park, the
// log stacks by the rally road, the drifts banked along it, the lit
// strings over the night streets), group `Winter`, built in the suite's
// own chunky style with bright Y2K colourways (puffer-coat colours, not
// beige):
//   wnSnowman       a snowman of three balls, a knitted scarf and a
//                   bobble hat, coal eyes and buttons, a carrot nose,
//                   stick arms
//   wnSnowmanBig    a big round snowman of two balls in a top hat and a
//                   scarf, arms up
//   wnSnowKid       a little snowman with a bucket on its head
//   wnDrift         a snowdrift: a lumpy mound of snow
//   wnDriftBank     a long bank of snow, as pushed to the side of a road
//   wnFirewood      split firewood stacked between two posts under a
//                   little roof
//   wnLogPile       a pile of long logs, their cut ends out
//   wnSkiRack       a wooden rack with three pairs of skis and poles
//   wnSled          a wooden sled with curled runners
//   wnStringLights  a string of coloured bulbs between two posts,
//                   sagging; they glow (a light)
//   wnStovePipe     a stove pipe standing by a wall, smoke curling from
//                   its cap
// Snow lying on any of them comes from the area's snow (snow_build.dart),
// like on everything else. No words, logos or numbers anywhere.

// ------------------------------------------------------------- helpers

/// The snow's own white, and coal.
const _snowBall = 0xFFF2F6FC, _coal = 0xFF26242C, _carrot = 0xFFF0782C;

/// A part of plain snow ([g] placed by [m]): the snow's own picture.
void _snowGeo(ShapeKit k, AgGeo g, Matrix4 m) =>
    k.mesh(g.build(m), _snowBall, tex: 'snow', map: const TexMap.mesh());

/// A lathe's profile (height, radius) round balls stacked on the y axis
/// (each (middle, radius)): [n] steps from the ground to the top, the
/// balls meeting in a pinched waist. With [cap], the top is cut off flat
/// there (under a hat or a bucket, whose own floor covers it: nothing
/// of the snow pokes through what it wears).
List<AgP> _balls(List<(double, double)> balls, {int n = 26, double? cap}) {
  final round = balls.last.$1 + balls.last.$2;
  final top = cap == null ? round : math.min(cap, round);
  final bottom = math.max(0.0, balls.first.$1 - balls.first.$2);
  double r(double y) {
    var best = 0.0;
    for (final (c, rad) in balls) {
      final d = rad * rad - (y - c) * (y - c);
      if (d > 0) best = math.max(best, math.sqrt(d));
    }
    return best;
  }

  return [
    for (var i = 0; i <= n; i++)
      () {
        // (Denser near the ends, where the curve turns fastest; a flat
        // cut top keeps its edge.)
        final t = cap == null
            ? (1 - math.cos(math.pi * i / n)) / 2
            : math.sin(math.pi / 2 * i / n);
        final y = bottom + (top - bottom) * t;
        return (
          y,
          i == n && cap == null
              ? 0.0
              : math.max(r(y), i == 0 || i == n ? r(y) : 0.02),
        );
      }(),
    if (cap != null) (top, 0.0),
  ];
}

/// The radius of [balls]' lathe at height [y].
double _ballR(List<(double, double)> balls, double y) {
  var best = 0.0;
  for (final (c, rad) in balls) {
    final d = rad * rad - (y - c) * (y - c);
    if (d > 0) best = math.max(best, math.sqrt(d));
  }
  return best;
}

/// A little box of coal on a ball's face: [r] out from the axis at
/// height [y], [turn] round from the front.
void _coalAt(ShapeKit k, double r, double y, double turn, double s) {
  // (Set on the face, its back just clear of it: nothing crosses the
  // snow's faces, which no draw order could show right.)
  final out = r + s * 0.35 + 0.003;
  _box(
    k,
    s,
    s,
    s * 0.7,
    _coal,
    math.sin(turn) * out,
    y,
    math.cos(turn) * out,
    turnY: turn,
  );
}

/// A carrot nose from [r] out at height [y], pointing forward (its base
/// on the face, not into it).
void _nose(ShapeKit k, double r, double y, double len) => _lathe(
  k,
  [(0, 0.0), (0, 0.032), (len * 0.5, 0.02), (len, 0.0)],
  _carrot,
  'plastic',
  seg: 6,
  at:
      Matrix4.translation(Vector3(0, y, r + 0.002)) *
      Matrix4.rotationX(math.pi / 2),
);

/// A stick arm out of [balls]' side at height [y] ([s]: left or right)
/// to [b], a twig off it near the end: it starts at the snow's face and
/// the twig at the arm's.
void _arm(
  ShapeKit k,
  List<(double, double)> balls,
  double y,
  double s,
  Vector3 b,
) {
  const r = 0.016, tr = 0.011;
  final a = Vector3(s * _ballR(balls, y) * 0.96, y, 0);
  _tube(k, [a, b], r, 0xFF5A3E2A, 'np_bark', sides: 4);
  final along = (b - a).normalized();
  final fork = a + (b - a) * 0.72;
  final way = (along * 0.1 + Vector3(0, 0.09, 0)).normalized();
  _tube(
    k,
    [fork + way * r, fork + way * 0.135],
    tr,
    0xFF5A3E2A,
    'np_bark',
    sides: 4,
  );
}

/// A knitted scarf round [balls]' neck at height [y]: a chunky collar
/// [body] with a [band] stripe, clear of the snow above and below it,
/// and its end hanging down the front-left over the ball below.
void _scarf(
  ShapeKit k,
  List<(double, double)> balls,
  double y,
  int body,
  int band,
) {
  const half = 0.055;
  final lo = y - half, hi = y + half;
  var wide = 0.0;
  for (var i = 0; i <= 8; i++) {
    wide = math.max(wide, _ballR(balls, lo + (hi - lo) * i / 8));
  }
  final out = wide + 0.03;
  // (Three bands round, stacked: body, stripe, body; flat under and
  // over, from just outside the snow there.)
  final third = (hi - lo) / 3;
  final rings = [
    (lo, lo + third, body),
    (lo + third, lo + 2 * third, band),
    (lo + 2 * third, hi, body),
  ];
  for (var i = 0; i < rings.length; i++) {
    final (y0, y1, c) = rings[i];
    _lathe(
      k,
      [
        if (i == 0) (y0, _ballR(balls, y0) + 0.004),
        (y0, out),
        (y1, out),
        if (i == rings.length - 1) (y1, _ballR(balls, y1) + 0.004),
      ],
      c,
      'rib_navy',
      seg: 10,
    );
  }
  // (The end: down the front-left, lying on the ball below.)
  const turn = -0.45, t = 0.035;
  final pts = <Vector3>[];
  for (var i = 0; i <= 5; i++) {
    final yy = lo - 0.01 - i * 0.065;
    final r = math.max(_ballR(balls, yy), out) + t + 0.006;
    pts.add(Vector3(math.sin(turn) * r, yy, math.cos(turn) * r));
  }
  _tube(k, pts, t, body, 'rib_navy', sides: 4);
  final end = pts.last;
  _box(k, 0.09, 0.03, 0.03, band, end.x, end.y - t - 0.016, end.z, turnY: turn);
}

// ------------------------------------------------------------- snowmen

const _smScarf = 0xFFE8436A, _smHat = 0xFF3AB0E0, _smBobble = 0xFFFFE07A;

/// The three-ball snowman.
void _snowman(ShapeKit k) {
  const balls = [(0.32, 0.36), (0.86, 0.27), (1.28, 0.19)];
  _snowGeo(
    k,
    agLathe(_cut(_balls(balls)), seg: 10, rep: 0.4),
    Matrix4.rotationX(-math.pi / 2),
  );
  // (Eyes and the nose on the head, buttons down the middle ball.)
  const head = 1.28, hr = 0.19;
  for (final s in const [-0.32, 0.32]) {
    _coalAt(k, _ballR(balls, head + 0.05), head + 0.05, s, 0.035);
  }
  _nose(k, _ballR(balls, head), head, 0.16);
  for (final y in const [0.78, 0.9, 1.02]) {
    _coalAt(k, _ballR(balls, y), y, 0, 0.04);
  }
  // (Arms out of the middle ball's sides.)
  for (final s in const [-1.0, 1.0]) {
    _arm(k, balls, 0.95, s, Vector3(s * 0.62, 1.18, 0.04));
  }
  _scarf(k, balls, 1.11, _smScarf, _smBobble);
  // (A bobble hat: a knitted dome, its cuff, the bobble.)
  _lathe(
    k,
    [
      (head + 0.06, hr + 0.012),
      (head + 0.11, hr + 0.012),
      (head + 0.11, hr - 0.005),
      (head + 0.17, hr * 0.85),
      (head + 0.24, hr * 0.5),
      (head + 0.27, 0.0),
    ],
    _smHat,
    'rib_navy',
    seg: 10,
  );
  _lathe(
    k,
    [
      // (From the hat's tip up, not into it.)
      (head + 0.27, 0.0),
      (head + 0.28, 0.035),
      (head + 0.32, 0.055),
      (head + 0.365, 0.04),
      (head + 0.375, 0.0),
    ],
    _smBobble,
    'rib_navy',
    seg: 6,
  );
}

const _bgScarf = 0xFF8A5AE0, _bgHat = 0xFF2A2838, _bgBand = 0xFF3ACC8A;

/// The big two-ball snowman in a top hat, arms up.
void _snowmanBig(ShapeKit k) {
  const balls = [(0.46, 0.5), (1.18, 0.3)];
  const head = 1.18, ht = head + 0.24;
  _snowGeo(
    k,
    agLathe(_cut(_balls(balls, cap: ht - 0.004)), seg: 10, rep: 0.4),
    Matrix4.rotationX(-math.pi / 2),
  );
  for (final s in const [-0.3, 0.3]) {
    _coalAt(k, _ballR(balls, head + 0.08), head + 0.08, s, 0.045);
  }
  _nose(k, _ballR(balls, head), head - 0.01, 0.2);
  // (A coal smile.)
  for (var i = -2; i <= 2; i++) {
    final y = head - 0.12 + (i * i) * 0.008;
    _coalAt(k, _ballR(balls, y), y, i * 0.14, 0.025);
  }
  for (final y in const [0.55, 0.72]) {
    _coalAt(k, _ballR(balls, y), y, 0, 0.05);
  }
  for (final s in const [-1.0, 1.0]) {
    _arm(k, balls, 0.78, s, Vector3(s * 0.8, 1.25, 0.06));
  }
  _scarf(k, balls, 0.94, _bgScarf, _bgBand);
  // (A top hat on the head's flat top: the brim and the crown's foot,
  // the band standing a little proud, the crown's top: one surface in
  // three colours, nothing inside another.)
  _lathe(
    k,
    const [
      (ht, 0.0),
      (ht, 0.27),
      (ht + 0.03, 0.27),
      (ht + 0.03, 0.17),
      (ht + 0.04, 0.17),
    ],
    _bgHat,
    'nylon_crinkle',
    seg: 10,
  );
  _lathe(
    k,
    const [
      (ht + 0.04, 0.17),
      (ht + 0.045, 0.178),
      (ht + 0.095, 0.178),
      (ht + 0.1, 0.17),
    ],
    _bgBand,
    'nylon_crinkle',
    seg: 10,
  );
  _lathe(
    k,
    const [(ht + 0.1, 0.17), (ht + 0.33, 0.17), (ht + 0.33, 0.0)],
    _bgHat,
    'nylon_crinkle',
    seg: 10,
  );
}

const _kidBucket = 0xFF3ACCC0, _kidRim = 0xFFF2508E;

/// The little snowman with a bucket on its head.
void _snowKid(ShapeKit k) {
  const balls = [(0.2, 0.22), (0.53, 0.14)];
  const head = 0.53, by = head + 0.07;
  _snowGeo(
    k,
    agLathe(_cut(_balls(balls, cap: by - 0.004)), seg: 8, rep: 0.4),
    Matrix4.rotationX(-math.pi / 2),
  );
  for (final s in const [-0.32, 0.32]) {
    _coalAt(k, _ballR(balls, head + 0.02), head + 0.02, s, 0.028);
  }
  _nose(k, _ballR(balls, head - 0.02), head - 0.02, 0.09);
  for (final s in const [-1.0, 1.0]) {
    _arm(k, balls, 0.28, s, Vector3(s * 0.4, 0.4, 0.03));
  }
  // (A sand bucket, upside down on the head's flat top: its rim at the
  // bottom, then the bucket narrowing up from the rim's top: one
  // surface in two colours, nothing inside another.)
  _lathe(
    k,
    const [(by, 0.0), (by, 0.14), (by + 0.03, 0.14), (by + 0.03, 0.127)],
    _kidRim,
    'plastic',
    seg: 8,
  );
  _lathe(
    k,
    const [(by + 0.03, 0.127), (by + 0.16, 0.1), (by + 0.16, 0.0)],
    _kidBucket,
    'plastic',
    seg: 8,
  );
}

// ------------------------------------------------------------- drifts

/// A drift of snow [w] across and [d] deep, [h] high, as the wind
/// leaves one: a long gentle slope up from the front to a crest near
/// the back, steep behind it, the ends tapering, lumpy ([seed]). Its
/// top the snow's white, its foot and its lee a shaded blue, so its
/// shape reads on white ground.
void _mound(ShapeKit k, double w, double d, double h, int seed) {
  final g = AgGeo(), steep = AgGeo(), low = AgGeo(), half = AgGeo();
  final side = AgGeo();
  const nx = 12, nz = 8, crest = -0.4;
  final rnd = math.Random(seed);
  final bump = [for (var i = 0; i < (nx + 1) * (nz + 1); i++) rnd.nextDouble()];
  Vector3 at(int i, int j) {
    final u = i / nx * 2 - 1, v = j / nz * 2 - 1;
    // (Across: up from the front (v = 1) to the crest, then down.)
    final across = v >= crest
        ? math.pow(math.sin((1 - v) / (1 - crest) * math.pi / 2), 1.3)
        : math.cos((crest - v) / (1 + crest) * math.pi / 2);
    // (Along: the ends tapering, the crest wandering a little.)
    final along = math.pow(math.cos(u * math.pi / 2), 0.7);
    final edge = i == 0 || i == nx || j == 0 || j == nz;
    final y = edge
        ? 0.0
        : h * across * along * (0.93 + 0.14 * bump[j * (nx + 1) + i]);
    return Vector3(u * w / 2, y.toDouble(), v * d / 2);
  }

  for (var i = 0; i < nx; i++) {
    for (var j = 0; j < nz; j++) {
      final a = at(i, j), b = at(i + 1, j);
      final c = at(i + 1, j + 1), e = at(i, j + 1);
      final n = (c - a).cross(b - e)..normalize();
      // (Snow on snow reads by its shading: the packed edge where it
      // meets the ground darkest, behind the crest the lee in shade, the
      // sloping sides cool blue-grey, the flat top crisp white.)
      final up = (n.y < 0 ? -n : n).y;
      final foot = i == 0 || i == nx - 1 || j == 0 || j == nz - 1;
      (foot
              ? low
              : (j + 0.5) / nz * 2 - 1 < crest
              ? steep
              : up < 0.8
              ? side
              : up < 0.94
              ? half
              : g)
          .quad(
            a,
            b,
            c,
            e,
            (a.x / 1.6, a.z / 1.6),
            (b.x / 1.6, b.z / 1.6),
            (c.x / 1.6, c.z / 1.6),
            (e.x / 1.6, e.z / 1.6),
            n.y < 0 ? -n : n,
          );
    }
  }
  _snowGeo(k, g, Matrix4.identity());
  for (final (geo, c) in [
    (half, 0xFFD8E2F4),
    (side, 0xFFB4C2E2),
    (low, 0xFFA4B0D4),
    (steep, 0xFFA8B6DA),
  ]) {
    if (geo.tris.isEmpty) continue;
    k.mesh(
      geo.build(Matrix4.identity()),
      c,
      tex: 'snow',
      map: const TexMap.mesh(),
    );
  }
}

void _drift(ShapeKit k) => _mound(k, 1.9, 1.4, 0.6, 7);

void _driftBank(ShapeKit k) => _mound(k, 4.9, 1.4, 0.95, 11);

// ------------------------------------------------------------- wood

const _fwLog = 0xFF8A5A3A, _fwEnd = 0xFFE0B880;
const _fwFrame = 0xFF4A6AC8, _fwRoof = 0xFFE8436A;

/// Firewood: its pieces lie front to back, between two posts on a
/// sill, under a lean-to roof.
void _woodStack(ShapeKit k) {
  const w = 1.5, rows = 6, r = 0.065, deep = 0.55;
  // (The sill and the posts, each up to just under the sloping roof:
  // none runs through it.)
  _box(k, w + 0.14, 0.08, deep + 0.06, _fwFrame, 0, 0.04, 0, tile: 'board');
  for (final s in const [-1.0, 1.0]) {
    for (final (z, top) in const [
      (-deep / 2 + 0.05, 1.332),
      (deep / 2 - 0.05, 1.245),
    ]) {
      _box(
        k,
        0.08,
        top - 0.08,
        0.08,
        _fwFrame,
        s * (w / 2 + 0.03),
        (top + 0.08) / 2,
        z,
        tile: 'board',
      );
    }
  }
  // (The lean-to roof, high at the back.)
  _box(
    k,
    w + 0.36,
    0.05,
    deep + 0.36,
    _fwRoof,
    0,
    1.32,
    0.02,
    tile: 'enamel',
    turnX: 0.19,
  );
  // (The pieces, each lying front to back, rows offset.)
  for (var row = 0; row < rows; row++) {
    final n = row.isOdd ? 9 : 10;
    for (var i = 0; i < n; i++) {
      final x =
          -w / 2 +
          r +
          0.02 +
          (i + (row.isOdd ? 0.5 : 0)) * (w - 2 * r - 0.04) / 9.5;
      final y = 0.08 + r + row * r * 1.78;
      final rr = r * (0.88 + 0.12 * ((i * 7 + row * 3) % 4) / 3);
      final m =
          Matrix4.translation(Vector3(x, y, -deep / 2 + 0.02)) *
          Matrix4.rotationY(0);
      _geo(
        k,
        agLathe(
          [(0, rr), (deep - 0.04, rr)],
          seg: 5,
          rep: 0.3,
          a0: (i + row) * 0.7,
        ),
        m,
        _fwLog,
        'np_bark',
      );
      final g = AgGeo();
      agCap(
        g,
        agCcw([
          for (var q = 0; q < 5; q++)
            (
              math.cos((i + row) * 0.7 + 2 * math.pi * q / 5) * rr,
              math.sin((i + row) * 0.7 + 2 * math.pi * q / 5) * rr,
            ),
        ]),
        0,
        Vector3(0, 0, 1),
        null,
        0.2,
      );
      k.mesh(
        g.build(Matrix4.translation(Vector3(x, y, deep / 2 - 0.02 + 0.002))),
        _fwEnd,
        tex: _tex('board'),
        map: const TexMap.mesh(),
      );
    }
  }
}

/// A pile of long logs, their cut ends to the front and back.
void _logPile(ShapeKit k) {
  const len = 3.4, r = 0.17;
  var row = 0;
  for (final n in const [5, 4, 3, 2]) {
    for (var i = 0; i < n; i++) {
      final x = (i - (n - 1) / 2) * r * 2.04;
      final y = r + row * r * 1.74;
      final rr = r * (0.9 + 0.1 * ((i * 5 + row * 3) % 3) / 2);
      _geo(
        k,
        agLathe(
          [(-len / 2 + 0.006, rr), (len / 2 - 0.006, rr)],
          seg: 7,
          rep: 0.3,
          a0: i * 0.5,
        ),
        Matrix4.translation(Vector3(x, y, 0)),
        _fwLog,
        'np_bark',
      );
      for (final s in const [-1.0, 1.0]) {
        final g = AgGeo();
        agCap(
          g,
          agCcw([
            for (var q = 0; q < 7; q++)
              (
                math.cos(i * 0.5 + 2 * math.pi * q / 7) * rr,
                math.sin(i * 0.5 + 2 * math.pi * q / 7) * rr,
              ),
          ]),
          0,
          Vector3(0, 0, 1),
          null,
          0.2,
        );
        k.mesh(
          g.build(
            Matrix4.translation(Vector3(x, y, s * len / 2)) *
                Matrix4.rotationY(s > 0 ? 0 : math.pi),
          ),
          _fwEnd,
          tex: _tex('board'),
          map: const TexMap.mesh(),
        );
      }
    }
    row++;
  }
}

// ------------------------------------------------------------- skis

const _skA = 0xFFE8436A, _skB = 0xFF3AD8D0, _skC = 0xFFFFD45C;
const _skRack = 0xFF7A5A3E, _skPole = 0xFF2A2838;

/// One ski standing on its tail against a rail, leaning back: [x]
/// across, its tip curled.
void _ski(ShapeKit k, double x, int c) {
  const len = 1.7, lean = 0.2;
  final tilt =
      Matrix4.translation(Vector3(x, 0.02, 0.2)) * Matrix4.rotationX(-lean);
  // (A thin board, bent forward at its tip.)
  final pts = [
    for (var i = 0; i <= 6; i++)
      () {
        final t = i / 6;
        final y = t * len;
        final z = t > 0.85 ? (t - 0.85) * 0.5 : 0.0;
        return Vector3(0, y, z);
      }(),
  ];
  final tube = agTube(pts, 0.045, r2: 0.008, sides: 4, up: Vector3(0, 0, 1));
  k.mesh(tube.build(tilt), c, tex: _tex('plastic'), map: const TexMap.mesh());
}

/// A wooden rack with three pairs of skis and their poles.
void _skiRack(ShapeKit k) {
  const w = 1.8;
  // (Two posts, the top rail the skis lean on, a foot rail.)
  for (final s in const [-1.0, 1.0]) {
    _box(k, 0.09, 1.5, 0.09, _skRack, s * w / 2, 0.75, -0.18, tile: 'board');
    _box(k, 0.09, 0.09, 0.6, _skRack, s * w / 2, 0.045, 0.02, tile: 'board');
  }
  _box(k, w + 0.09, 0.08, 0.08, _skRack, 0, 1.42, -0.18, tile: 'board');
  _box(k, w + 0.09, 0.06, 0.08, _skRack, 0, 0.22, 0.24, tile: 'board');
  var i = 0;
  for (final c in const [_skA, _skB, _skC]) {
    final x0 = -0.6 + i * 0.5;
    _ski(k, x0 - 0.06, c);
    _ski(k, x0 + 0.06, c);
    i++;
  }
  // (Poles leaning at the right end, their baskets near the foot.)
  for (final dx in const [0.0, 0.07]) {
    final foot = Vector3(w / 2 - 0.16 + dx, 0.03, 0.26);
    final top = Vector3(w / 2 - 0.2 + dx, 1.35, -0.1);
    _tube(k, [foot, top], 0.012, _skPole, 'gunmetal', sides: 4);
    _arc(
      k,
      foot + (top - foot) * 0.07,
      Vector3(1, 0, 0),
      Vector3(0, 0, 1),
      0.04,
      0.008,
      0,
      2 * math.pi,
      _skPole,
      'rubber',
      steps: 6,
    );
  }
}

const _sdSlat = 0xFFC8402E, _sdRunner = 0xFF2A2838;

/// A wooden sled: slats on two crossbars over curled runners.
void _sled(ShapeKit k) {
  const len = 1.1, w = 0.42, h = 0.2;
  for (final s in const [-1.0, 1.0]) {
    final x = s * w / 2;
    // (A runner: along the ground, curling up and back at the front.)
    _tube(
      k,
      [
        Vector3(x, 0.02, -len / 2),
        Vector3(x, 0.02, len / 2 - 0.12),
        Vector3(x, 0.08, len / 2 + 0.02),
        Vector3(x, 0.18, len / 2 - 0.02),
        // (Its end tucked under the slats, not into them.)
        Vector3(x, h - 0.008, len / 2 - 0.125),
      ],
      0.016,
      _sdRunner,
      'gunmetal',
      sides: 4,
    );
    // (Uprights from the runner's top to the crossbar's underside.)
    const foot = 0.02 + 0.016 + 0.004, head = h - 0.005 - 0.015 - 0.003;
    for (final z in const [-0.38, 0.0, 0.32]) {
      _box(
        k,
        0.03,
        head - foot,
        0.03,
        _sdRunner,
        x,
        (foot + head) / 2,
        z,
        tile: 'gunmetal',
      );
    }
  }
  for (final z in const [-0.38, 0.0, 0.32]) {
    _box(k, w + 0.08, 0.03, 0.05, _sdRunner, 0, h - 0.005, z, tile: 'board');
  }
  for (var i = 0; i < 5; i++) {
    final x = (i - 2) * (w + 0.06) / 5;
    _box(
      k,
      (w + 0.06) / 5 - 0.012,
      0.025,
      len - 0.12,
      _sdSlat,
      x,
      h + 0.025,
      -0.04,
      tile: 'board',
    );
  }
}

// ------------------------------------------------------------- lights

const _slPost = 0xFF2A2838, _slWire = 0xFF1E1A2A;

/// The bulbs' colours along the string.
const _bulbs = [0xFFFF4A6A, 0xFFFFD45C, 0xFF5CF0A0, 0xFF4AB8FF, 0xFFC87AFF];

/// A string of bulbs between two posts, sagging in the middle.
void _stringLights(ShapeKit k) {
  const w = 4.6, top = 2.6, sag = 0.45;
  for (final s in const [-1.0, 1.0]) {
    _lathe(
      k,
      const [
        (0, 0.06),
        (0.08, 0.06),
        (0.08, 0.04),
        (top + 0.08, 0.035),
        (top + 0.12, 0.0),
      ],
      _slPost,
      'enamel',
      seg: 6,
      at: Matrix4.translation(Vector3(s * w / 2, 0, 0)),
    );
  }
  Vector3 at(double t) =>
      Vector3(-w / 2 + w * t, top - sag * 4 * t * (1 - t), 0);
  _tube(
    k,
    [for (var i = 0; i <= 12; i++) at(i / 12)],
    0.008,
    _slWire,
    'rubber',
    sides: 3,
    caps: false,
  );
  const n = 13;
  for (var i = 1; i < n; i++) {
    final p = at(i / n);
    // (A bulb hangs from the wire: a little cap, the glowing drop, big
    // enough to read from across a street.)
    _box(k, 0.05, 0.04, 0.05, _slWire, p.x, p.y - 0.028, p.z);
    _lathe(
      k,
      const [(0, 0.0), (0.03, 0.055), (0.1, 0.05), (0.15, 0.0)],
      _bulbs[i % _bulbs.length],
      'acrylic',
      seg: 6,
      group: 'glow',
      at: Matrix4.translation(Vector3(p.x, p.y - 0.2, p.z)),
    );
  }
}

// ------------------------------------------------------------- smoke

const _spPipe = 0xFF4A4A52, _spCap = 0xFF2A2838;
const _smoke = 0xFFB8BECC;

/// [c] taken [t] of the way to white.
int _paler(int c, double t) {
  int ch(int s) {
    final v = c >> s & 255;
    return (v + (255 - v) * t).round().clamp(0, 255) << s;
  }

  return 0xFF000000 | ch(16) | ch(8) | ch(0);
}

/// A stove pipe standing by a wall, smoke curling from its cap.
void _stovePipe(ShapeKit k) {
  const top = 3.4;
  _box(k, 0.36, 0.3, 0.36, _concrete, 0, 0.15, 0, tile: 'concrete');
  _lathe(
    k,
    const [(0.3, 0.09), (top, 0.09), (top, 0.0)],
    _spPipe,
    'gunmetal',
    seg: 8,
  );
  // (Two bands holding it to the wall behind.)
  for (final y in const [1.2, 2.4]) {
    _lathe(
      k,
      // (A ring round the pipe, from its face out: not through it.)
      [(y, 0.09), (y, 0.1), (y + 0.05, 0.1), (y + 0.05, 0.09)],
      _spCap,
      'gunmetal',
      seg: 8,
    );
    _box(k, 0.04, 0.04, 0.16, _spCap, 0, y + 0.025, -0.18, tile: 'gunmetal');
  }
  // (A little cone hat on legs over the open top.)
  _lathe(
    k,
    const [(top + 0.12, 0.0), (top + 0.12, 0.2), (top + 0.24, 0.0)],
    _spCap,
    'gunmetal',
    seg: 8,
  );
  for (var i = 0; i < 3; i++) {
    final a = i * 2 * math.pi / 3;
    _box(
      k,
      0.02,
      0.12,
      0.02,
      _spCap,
      math.cos(a) * 0.1,
      top + 0.06,
      math.sin(a) * 0.1,
    );
  }
  // (The smoke: puffs growing as they rise, drifting off with the wind
  // and paler the higher they go, each just clear of the last: puffs
  // run into each other would have no right order to draw in.)
  const n = 5;
  var at = Vector3(0, top + 0.42, 0);
  var prev = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / (n - 1);
    final r = 0.09 + 0.15 * t;
    if (i > 0) {
      // (Up, leaning further downwind each time, a little in and out.)
      final lean = 0.2 + 0.5 * t;
      final way = Vector3(lean, 1, 0.12 * math.cos(i * 2.3))..normalize();
      at = at + way * (prev + r + 0.03);
    }
    prev = r;
    // (Soft grey in the snow's own picture: smoke takes no snow.)
    k.mesh(
      agLathe(_balls([(r, r)], n: 6), seg: 7, rep: 0.4, a0: i * 0.4).build(
        Matrix4.translation(at - Vector3(0, r, 0)) *
            Matrix4.rotationX(-math.pi / 2),
      ),
      _paler(_smoke, t * 0.6),
      tex: 'snow',
      map: const TexMap.mesh(),
    );
  }
}

// ------------------------------------------------------------- registry

RoomObjectType _wt(
  String id,
  String label,
  int w,
  int d,
  double height,
  void Function(ShapeKit) shape, {
  bool small = false,
  RoomTags tags = const RoomTags(),
}) => RoomObjectType(
  id,
  label,
  'Winter',
  w,
  d,
  height,
  shape,
  small: small,
  tags: tags,
);

/// Every snowy town object (master list step 10c).
final winterObjects = <RoomObjectType>[
  _wt('wnSnowman', 'Snowman', 2, 2, 1.65, _snowman),
  _wt('wnSnowmanBig', 'Big snowman', 3, 2, 1.75, _snowmanBig),
  _wt('wnSnowKid', 'Little snowman', 1, 1, 0.76, _snowKid, small: true),
  _wt('wnDrift', 'Snowdrift', 4, 3, 0.65, _drift),
  _wt('wnDriftBank', 'Snow bank', 10, 3, 1.0, _driftBank),
  _wt('wnFirewood', 'Firewood stack', 4, 2, 1.45, _woodStack),
  _wt('wnLogPile', 'Log pile', 4, 7, 1.23, _logPile),
  _wt('wnSkiRack', 'Ski rack', 4, 2, 1.75, _skiRack),
  _wt('wnSled', 'Sled', 1, 3, 0.25, _sled),
  _wt(
    'wnStringLights',
    'String lights',
    10,
    1,
    2.72,
    _stringLights,
    tags: const RoomTags(light: LightTag(0, 2.2, 0, range: 6)),
  ),
  _wt('wnStovePipe', 'Stove pipe', 1, 1, 5.4, _stovePipe),
];

const _winterCols = <String, _Cols>{
  'wnSnowman': _Cols(body: _smScarf, trim: _smHat, accent: _smBobble),
  'wnSnowmanBig': _Cols(body: _bgScarf, trim: _bgHat, accent: _bgBand),
  'wnSnowKid': _Cols(body: _kidBucket, trim: _kidRim),
  'wnFirewood': _Cols(body: _fwFrame, accent: _fwRoof),
  'wnSkiRack': _Cols(body: _skA, trim: _skB, accent: _skC, metal: _skRack),
  'wnSled': _Cols(body: _sdSlat, metal: _sdRunner),
  'wnStringLights': _Cols(body: _slPost),
  'wnStovePipe': _Cols(body: _spPipe, trim: _spCap),
};

/// Each winter object's colour slots (as [streetSlots]); the drifts and
/// the log pile have none (snow is snow, logs are logs).
final winterSlots = <String, List<ColourSlot>>{
  'wnDrift': const [],
  'wnDriftBank': const [],
  'wnLogPile': const [],
  for (final e in _winterCols.entries)
    e.key: [
      for (final s in colourSlots)
        if (e.value.bySlot[s] case final c?) ColourSlot(s, [c]),
    ],
};

/// The winter objects' colourways: puffer-coat brights, one plain each.
final winterColourways = <String, List<RoomColourway>>{
  'wnSnowman': [
    _way(
      'lime',
      'Lime and grape',
      body: 0xFFB8F23A,
      trim: 0xFF6A4AB8,
      accent: 0xFFF2F0EA,
    ),
    _way(
      'tangerine',
      'Tangerine',
      body: 0xFFF2783C,
      trim: 0xFF243A6E,
      accent: 0xFFFFD45C,
    ),
    _way(
      'bubblegum',
      'Bubblegum',
      body: 0xFFF2A0B8,
      trim: 0xFF3AD8D0,
      accent: 0xFFF2F0EA,
    ),
    _way(
      'classic',
      'Classic red',
      body: 0xFFB8302A,
      trim: 0xFF2A3A5A,
      accent: 0xFFE8E0CC,
      muted: true,
    ),
  ],
  'wnSnowmanBig': [
    _way(
      'hotPink',
      'Hot pink',
      body: 0xFFF2508E,
      trim: 0xFF1E1A2A,
      accent: 0xFFFFD45C,
    ),
    _way(
      'aqua',
      'Aqua',
      body: 0xFF3AD8D0,
      trim: 0xFF6A4AB8,
      accent: 0xFFB8F23A,
    ),
    _way(
      'orange',
      'Safety orange',
      body: 0xFFF2783C,
      trim: 0xFF2A2838,
      accent: 0xFF4AB8FF,
    ),
    _way(
      'plain',
      'Plain',
      body: 0xFF8A2A2A,
      trim: 0xFF2A2A2E,
      accent: 0xFF4A4A4E,
      muted: true,
    ),
  ],
  'wnSnowKid': [
    _way('lemon', 'Lemon', body: 0xFFFFE07A, trim: 0xFF3AB0E0),
    _way('grape', 'Grape', body: 0xFF8A5AE0, trim: 0xFFB8F23A),
    _way('red', 'Red pail', body: 0xFFE8434A, trim: 0xFFF2F0EA, muted: true),
  ],
  'wnFirewood': [
    _way('teal', 'Teal and orange', body: 0xFF2AA89A, accent: 0xFFF2783C),
    _way('grape', 'Grape and lime', body: 0xFF6A4AB8, accent: 0xFFB8F23A),
    _way('barn', 'Barn red', body: 0xFF7A3A2A, accent: 0xFF4A4650, muted: true),
  ],
  'wnSkiRack': [
    _way(
      'neon',
      'Neon',
      body: 0xFFB8F23A,
      trim: 0xFFF2508E,
      accent: 0xFF4AB8FF,
      metal: 0xFF2A2838,
    ),
    _way(
      'ice',
      'Ice',
      body: 0xFFF2F0EA,
      trim: 0xFF8ADCF2,
      accent: 0xFF6A4AB8,
      metal: 0xFFC8CCD8,
    ),
    _way(
      'retro',
      'Retro',
      body: 0xFFC8402E,
      trim: 0xFFE8D2A8,
      accent: 0xFF2A3A5A,
      metal: 0xFF7A5A3E,
      muted: true,
    ),
  ],
  'wnSled': [
    _way('blue', 'Electric blue', body: 0xFF3A6AF2, metal: 0xFFF2F0EA),
    _way('pink', 'Hot pink', body: 0xFFF2508E, metal: 0xFF2A2838),
    _way(
      'wood',
      'Plain wood',
      body: 0xFFB88A5A,
      metal: 0xFF2A2838,
      muted: true,
    ),
  ],
  'wnStringLights': [
    _way('white', 'White posts', body: 0xFFF2F0EA),
    _way('pink', 'Pink posts', body: 0xFFF2A0B8),
    _way('green', 'Pine green', body: 0xFF2A5A3A, muted: true),
  ],
  'wnStovePipe': [
    _way('red', 'Red', body: 0xFFC8402E, trim: 0xFF2A2838),
    _way('teal', 'Teal', body: 0xFF2AA89A, trim: 0xFFF2F0EA),
    _way('rust', 'Rusty', body: 0xFF8A5A3A, trim: 0xFF4A3A2E, muted: true),
  ],
};
