part of 'street_objects.dart';

// What lines a road at any angle (master list step 10j8): a wall of
// cedars and a cut rock face built along a line of points (linings.dart
// sets them out along a street's side, round its curves, or along a line
// of cells), so a road is closed in the whole way, not only where a
// straight piece fits. The catalogue's ntfCedarWall and ntfRockFace are
// 8 m of the same, straight.
//   a wall of cedars   a row of cedars close along the line (one every
//                      1.6 m), low bushes between their trunks, and
//                      behind them the wood as one mass: undergrowth to
//                      2 m, the trunks' dark, then the crowns of the
//                      trees behind in a ragged line of tops. Nothing
//                      shows through it.
//   a cut rock face    strata in ledges leaning back, grass along its
//                      top: the uphill side of a road cut into a slope
// Each stands on the land under it (a column at a time; the trunks and
// the masses run 0.8 m into the ground, so nothing hangs on a slope).

/// A point of a lining's line, in the span's own space (x, z from its
/// first point; y: the land's height there, the room's): ([bx], [bz])
/// points away from the road (a mitre's length at a corner), [y1] the
/// land's height [liningDepth] behind it, [arc] how far along the whole
/// run it is and [i] its number in it (so spans meet: the same trees,
/// the same ledges either side of a seam).
typedef LiningPoint = ({
  double x,
  double z,
  double bx,
  double bz,
  double y0,
  double y1,
  double arc,
  int i,
});

/// How deep a lining of catalogue object [object] is behind its line.
double liningDepth(String object) =>
    object == 'ntfRockFace' || object == 'ntdEarthBank' ? 1.9 : 3.7;

/// How far its front stands before its line (a cedar's crown).
double liningFront(String object) =>
    object == 'ntfRockFace' || object == 'ntdEarthBank' ? 0 : 0.8;

double _flHash(int a, [int b = 0]) {
  var h = (a * 374761393 + b * 668265263 + 1274126177) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  return ((h ^ (h >> 16)) & 0xffff) / 0xffff;
}

/// Where [arc] along [p] is: (x, ground at the line, z, bx, bz, ground
/// behind).
(double, double, double, double, double, double) _flAt(
  List<LiningPoint> p,
  double arc,
) {
  var j = 0;
  while (j + 2 < p.length && p[j + 1].arc < arc) {
    j++;
  }
  final a = p[j], b = p[j + 1];
  final t = ((arc - a.arc) / math.max(1e-6, b.arc - a.arc)).clamp(0.0, 1.0);
  double mix(double u, double v) => u + (v - u) * t;
  return (
    mix(a.x, b.x),
    mix(a.y0, b.y0),
    mix(a.z, b.z),
    mix(a.bx, b.bx),
    mix(a.bz, b.bz),
    mix(a.y1, b.y1),
  );
}

/// A band of a swept mass: rows [r0], [r1] of [at] (point, row) along
/// [p], facing [out] (per point).
AgGeo _flBand(
  List<LiningPoint> p,
  Vector3 Function(int j, int r) at,
  int r0,
  int r1,
  Vector3 Function(int j) out, {
  bool Function(int i)? where,
}) {
  final g = AgGeo();
  for (var j = 0; j + 1 < p.length; j++) {
    if (where != null && !where(p[j].i)) continue;
    final a = at(j, r0), b = at(j + 1, r0), c = at(j + 1, r1), e = at(j, r1);
    g.quad(
      a,
      b,
      c,
      e,
      (p[j].arc * 0.5, a.y * 0.5),
      (p[j + 1].arc * 0.5, b.y * 0.5),
      (p[j + 1].arc * 0.5, c.y * 0.5),
      (p[j].arc * 0.5, e.y * 0.5),
      out(j),
    );
  }
  return g;
}

/// A simple outline (no hole, not crossing itself) cut into triangles:
/// each three of its points' numbers.
List<(int, int, int)> _flEars(List<(double, double)> o) {
  double cross((double, double) a, (double, double) b, (double, double) c) =>
      (b.$1 - a.$1) * (c.$2 - a.$2) - (b.$2 - a.$2) * (c.$1 - a.$1);
  var area = 0.0;
  for (var i = 0; i < o.length; i++) {
    final a = o[i], b = o[(i + 1) % o.length];
    area += a.$1 * b.$2 - b.$1 * a.$2;
  }
  final sign = area >= 0 ? 1.0 : -1.0;
  final left = [for (var i = 0; i < o.length; i++) i];
  final out = <(int, int, int)>[];
  var guard = 0;
  while (left.length > 3 && guard++ < 10000) {
    var cut = false;
    for (var k = 0; k < left.length && !cut; k++) {
      final ia = left[(k + left.length - 1) % left.length];
      final ib = left[k], ic = left[(k + 1) % left.length];
      final a = o[ia], b = o[ib], c = o[ic];
      if (cross(a, b, c) * sign <= 1e-12) continue;
      var empty = true;
      for (final q in left) {
        if (q == ia || q == ib || q == ic) continue;
        final p = o[q];
        if (cross(a, b, p) * sign >= 0 &&
            cross(b, c, p) * sign >= 0 &&
            cross(c, a, p) * sign >= 0) {
          empty = false;
          break;
        }
      }
      if (!empty) continue;
      out.add((ia, ib, ic));
      left.removeAt(k);
      cut = true;
    }
    if (!cut) break;
  }
  if (left.length == 3) out.add((left[0], left[1], left[2]));
  return out;
}

/// The end of a swept mass at point [j] of [p]: its section's rows
/// closed, facing [dir] along the line.
AgGeo _flCap(
  List<LiningPoint> p,
  Vector3 Function(int j, int r) at,
  int rows,
  int j,
  double dir,
) {
  final g = AgGeo();
  final pts = [for (var r = 0; r < rows; r++) at(j, r)];
  final k = j == 0 ? 0 : j - 1;
  final along = Vector3(
    p[k + 1].x - p[k].x,
    0,
    p[k + 1].z - p[k].z,
  ).normalized()..scale(dir);
  // (Its outline flat: how far back, how high.)
  final q = p[j];
  final bl = math.sqrt(q.bx * q.bx + q.bz * q.bz);
  final flat = [
    for (final v in pts) (((v.x - q.x) * q.bx + (v.z - q.z) * q.bz) / bl, v.y),
  ];
  for (final (a, b, c) in _flEars(flat)) {
    g.tri(
      pts[a],
      pts[b],
      pts[c],
      (flat[a].$1 * 0.5, flat[a].$2 * 0.5),
      (flat[b].$1 * 0.5, flat[b].$2 * 0.5),
      (flat[c].$1 * 0.5, flat[c].$2 * 0.5),
      along,
    );
  }
  return g;
}

// ------------------------------------------------------------- cedars

const _fmShade = 0xFF12302E, _flDeep = 0xFF1A4438, _flDeepLight = 0xFF245848;
const _fmFern = 0xFF3C9A5A, _fmFernLight = 0xFF7CCC5C, _fmBush = 0xFF2C7A5C;

/// Between the cedars of a wall, and the first one's place along it.
const _flTreeGap = 1.6, _flTreeFirst = 0.8;

/// The wood behind a wall's trunks, a section: (how far back, how high,
/// how much of the tops' ragged line it takes, how far it may bulge
/// back).
const _flWood = <(double, double, double, double)>[
  (0.66, -0.8, 0, 0),
  (0.62, 0.7, 0, 0),
  (0.92, 1.5, 0, 0.1),
  (1.3, 2.0, 0, 0.1),
  (1.32, 5.1, 0, 0.06),
  // (From here up it stands back, behind the second row's crowns.)
  (2.75, 5.5, 0, 0.06),
  (2.8, 8.4, 0.2, 0.08),
  (2.95, 10.4, 0.7, 0.1),
  (3.2, 11.6, 1.0, 0.12),
  (3.5, 9.8, 0.6, 0.08),
  (3.7, 5.0, 0, 0),
  (3.7, -0.8, 0, 0),
];
// (Each band's tone, and its other tone a metre in two along the line:
// the wood's own dark, behind the crowns that stand out of it.)
const _flWoodTones = [
  (_fmBush, _fmBush),
  (_fmFern, _fmFernLight),
  (_fmBush, _fmFern),
  (_flDeep, _fmShade),
  (_fmShade, _fmShade),
  (_flDeep, _fmShade),
  (_flDeepLight, _flDeep),
  (_frNeedleDark, _flDeepLight),
  (_frNeedleDark, _flDeep),
  (_flDeep, _flDeep),
  (_fmShade, _fmShade),
];
const _flTops = [0.0, 1.3, 0.4, 1.8, 0.2, 1.0, 0.6, 1.5];

/// A wall of cedars along [p] (their trees about [height] m tall), its
/// ends closed where [capStart], [capEnd] (a run's own ends).
void _flCedars(
  ShapeKit k,
  List<LiningPoint> p, {
  double height = 13,
  bool capStart = true,
  bool capEnd = true,
  int seed = 0,
}) {
  final s = height / 13;
  // The front row and the bushes between its trunks.
  final n = NtKit(k);
  final a0 = p.first.arc, a1 = p.last.arc;
  final m0 = ((a0 - _flTreeFirst) / _flTreeGap - 1e-6).ceil();
  for (var m = m0; ; m++) {
    final arc = _flTreeFirst + m * _flTreeGap;
    if (arc >= a1 - 1e-6) break;
    final (x, y0, z, bx, bz, y1) = _flAt(p, arc);
    final back = 0.12 * _flHash(m, seed + 1);
    final h = height * (0.88 + 0.3 * _flHash(m, seed + 2));
    _frCedarAt(
      n,
      x + bx * back,
      z + bz * back,
      h,
      seed + m * 7 + 3,
      spread: 0.58,
      sides: 5,
      root: 0.8,
      base: y0 + (y1 - y0) * back / 3.7,
    );
    final at = arc + _flTreeGap / 2;
    if (at >= a1 - 1e-6) continue;
    final (ux, uy, uz, ubx, ubz, uy1) = _flAt(p, at);
    // (The row behind, between the front one's trees and standing out
    // of the wood's dark: each one's crown its own shape, further back
    // or nearer, its tip over the front row's shoulders. The wall has
    // depth: it is trees one behind another, not one green face.)
    final deep = 1.45 + 0.25 * _flHash(m, seed + 11);
    final tall = height * (1.0 + 0.2 * _flHash(m, seed + 12));
    _frCedarAt(
      n,
      ux + ubx * deep,
      uz + ubz * deep,
      tall,
      seed + m * 11 + 5,
      spread: 0.66,
      sides: 4,
      base: uy + (uy1 - uy) * deep / 3.7,
      trunk: false,
    );
    final r = 0.26 + 0.12 * _flHash(m, seed + 4);
    final up = 0.5 + 0.3 * _flHash(m, seed + 5);
    final d = 0.04 + 0.1 * _flHash(m, seed + 6);
    final cx = ux + ubx * d, cz = uz + ubz * d;
    final tone = m.isEven ? _fmFern : _fmBush;
    n.skin(
      [
        NtRing(uy - 0.3, r * 0.8, tone, cx: cx, cz: cz, tex: 'nt_leaf'),
        NtRing(uy + up * 0.4, r, tone, cx: cx, cz: cz, tex: 'nt_leaf'),
        NtRing(
          uy + up * 0.82,
          r * 0.6,
          m.isEven ? _fmFernLight : _fmFern,
          cx: cx,
          cz: cz,
          rough: 0.08,
          tex: 'nt_leaf',
        ),
      ],
      6,
      seed: seed + m * 5 + 9,
      apex: uy + up,
    );
  }
  n.done();
  // The wood behind them, one mass.
  Vector3 at(int j, int r) {
    final q = p[j];
    final (d0, y, top, bulge) = _flWood[r];
    // (A run's own ends: the wood falls away over its last 2 m.)
    final end = math.min(capStart ? j : 9, capEnd ? p.length - 1 - j : 9);
    final fall = end == 0 ? 0.42 : (end == 1 ? 0.76 : 1.0);
    final d = 0.62 + (d0 + bulge * _flHash(q.i, r + seed * 13) - 0.62) * fall;
    final tops =
        _flTops[q.i % _flTops.length] + 0.5 * _flHash(q.i, 31 + seed * 13);
    return Vector3(
      q.x + q.bx * d,
      q.y0 +
          (q.y1 - q.y0) * d0 / 3.7 +
          (y < 0 ? y : (y + top * tops) * s * (r < 3 ? 1 : fall)),
      q.z + q.bz * d,
    );
  }

  final rows = _flWood.length;
  for (var r = 0; r + 1 < rows; r++) {
    Vector3 out(int j) {
      final b = Vector3(p[j].bx, 0, p[j].bz);
      return r < 7
          ? (-b + Vector3(0, 0.3, 0))
          : r < 9
          ? Vector3(0, 1, 0) - b * 0.4
          : b + Vector3(0, r == 9 ? 0.6 : 0, 0);
    }

    final (tone, other) = _flWoodTones[r];
    // (Two metres of one tone, one of the other.)
    bool second(int i) => i % 3 == (r.isEven ? 1 : 2);
    if (tone == other) {
      final g = _flBand(p, at, r, r + 1, out);
      _frNature(k, g, Matrix4.identity(), tone, 'nt_needle');
    } else {
      final a = _flBand(p, at, r, r + 1, out, where: (i) => !second(i));
      final b = _flBand(p, at, r, r + 1, out, where: second);
      _frNature(k, a, Matrix4.identity(), tone, 'nt_needle');
      _frNature(k, b, Matrix4.identity(), other, 'nt_needle');
    }
  }
  final ends = AgGeo();
  if (capStart) ends.tris.addAll(_flCap(p, at, rows, 0, -1).tris);
  if (capEnd) ends.tris.addAll(_flCap(p, at, rows, p.length - 1, 1).tris);
  if (capStart || capEnd) {
    _frNature(k, ends, Matrix4.identity(), _frNeedleDark, 'nt_needle');
  }
}

// ------------------------------------------------------------- rock

const _fmRock = 0xFF9A8C9C, _fmRockWarm = 0xFFB8A090, _fmRockDark = 0xFF6E6480;
const _fmGrass = 0xFF5CAC4A;
const _flStrata = [-0.8, 0.5, 1.5, 2.3, 3.2, 4.0, 4.6];
const _flRockTones = [
  _fmRockDark,
  _fmRock,
  _fmRockWarm,
  _fmRock,
  _fmRockDark,
  _fmRockWarm,
];

/// A cut rock face along [p], [height] m high: each band of strata a
/// little farther back, its face rough; grass along its top.
void _flRock(
  ShapeKit k,
  List<LiningPoint> p, {
  double height = 4.6,
  bool capStart = true,
  bool capEnd = true,
  int seed = 0,
}) {
  final s = height / 4.6;
  final bands = _flStrata.length;
  // (Rows: the strata's edges, the grass's back edge, the back's foot.)
  Vector3 at(int j, int r) {
    final q = p[j];
    if (r >= bands) {
      return Vector3(
        q.x + q.bx * 1.9,
        q.y0 + (r == bands ? height + 0.1 : -0.8),
        q.z + q.bz * 1.9,
      );
    }
    final y = _flStrata[r] < 0 ? _flStrata[r] : _flStrata[r] * s;
    final d =
        math.max(0.0, y) * 0.16 +
        (r.isOdd ? 0.16 : 0) +
        0.3 * _flHash(q.i, r + seed * 17);
    return Vector3(q.x + q.bx * d, q.y0 + y, q.z + q.bz * d);
  }

  Vector3 back(int j) => Vector3(p[j].bx, 0, p[j].bz);
  for (var r = 0; r + 1 < bands; r++) {
    _frNature(
      k,
      _flBand(p, at, r, r + 1, (j) => Vector3(0, 0.35, 0) - back(j)),
      Matrix4.identity(),
      _flRockTones[r],
      'nt_rock',
    );
  }
  _frNature(
    k,
    _flBand(p, at, bands - 1, bands, (j) => Vector3(0, 1, 0)),
    Matrix4.identity(),
    _fmGrass,
    'nt_leaf',
  );
  final rest = _flBand(p, at, bands, bands + 1, back);
  if (capStart) rest.tris.addAll(_flCap(p, at, bands + 2, 0, -1).tris);
  if (capEnd) rest.tris.addAll(_flCap(p, at, bands + 2, p.length - 1, 1).tris);
  _frNature(k, rest, Matrix4.identity(), _fmRockDark, 'nt_rock');
}

// ------------------------------------------------------------- spans

/// A straight line [len] m long along x at z = [z], its back −z: a
/// catalogue piece's.
List<LiningPoint> _flStraight(double len, double z) => [
  for (var i = 0; i <= len.round(); i++)
    (
      x: -len / 2 + i,
      z: z,
      bx: 0.0,
      bz: -1.0,
      y0: 0.0,
      y1: 0.0,
      arc: i.toDouble(),
      i: i,
    ),
];

/// A span of a lining of catalogue object [object] ('ntfCedarWall',
/// 'ntfRockFace') along [p] (see [LiningPoint]), [height] m high (a
/// wall's trees, a rock face), its ends closed or not. Its id, name and
/// colourways are the catalogue's.
RoomObjectType liningSpanType(
  String object,
  List<LiningPoint> p, {
  required double height,
  bool capStart = true,
  bool capEnd = true,
  int seed = 0,
}) {
  final rock = object == 'ntfRockFace', bank = object == 'ntdEarthBank';
  var x0 = 0.0, x1 = 0.0, z0 = 0.0, z1 = 0.0;
  for (final q in p) {
    x0 = math.min(x0, q.x);
    x1 = math.max(x1, q.x);
    z0 = math.min(z0, q.z);
    z1 = math.max(z1, q.z);
  }
  final reach = liningDepth(object) + liningFront(object);
  return RoomObjectType(
    object,
    rock
        ? 'Cut rock face'
        : bank
        ? 'Earth bank'
        : object == 'ntdPineWall'
        ? 'Wall of dark pines'
        : 'Cedar wall',
    'Forest',
    ((x1 - x0 + 2 * reach) / RoomDesign.cell).ceil(),
    ((z1 - z0 + 2 * reach) / RoomDesign.cell).ceil(),
    rock || bank ? height + 0.1 : height * 1.25,
    rock
        ? (k) => _flRock(
            k,
            p,
            height: height,
            capStart: capStart,
            capEnd: capEnd,
            seed: seed,
          )
        : bank
        ? (k) =>
              _dwEarthBank(k, p, capStart: capStart, capEnd: capEnd, seed: seed)
        : (k) => (object == 'ntdPineWall' ? _dwPineWall : _flCedars)(
            k,
            p,
            height: height,
            capStart: capStart,
            capEnd: capEnd,
            seed: seed,
          ),
    tags: _frPhoto,
  );
}

// ------------------------------------------------------ mountain roads

/// How far back a mountain road's rock ends at its top (or its foot), at
/// point [i] of its face (metres).
double hillTopRough(int i, bool up) => 0.45 * _flHash(i * 3 + (up ? 0 : 1), 99);

/// A span of a mountain road's face (road_hill.dart) along [p], in its own
/// space from its first point: cut rock in bands of strata, or a wall of
/// concrete with ribs and a coping, [tan] steep; [up]: over the road, its
/// top reaching back into the ground; else under its edge, [edge] metres
/// out. (hill_build.dart lays the ground that meets it.) A wall can be
/// painted ([paint]) and is [smooth] (no ribs) where that says. Its slots and colourways are
/// the catalogue's cut rock face's.
RoomObjectType hillFaceType(
  List<HillPoint> p, {
  required bool rock,
  required bool up,
  required double tan,
  required double edge,
  required int first,
  bool capStart = true,
  bool capEnd = true,
  int? paint,
  bool Function(double s)? smooth,
}) {
  final o = p.first;
  final line = <LiningPoint>[
    for (final (j, q) in p.indexed)
      (
        x: q.x - o.x,
        z: q.z - o.z,
        bx: q.bx,
        bz: q.bz,
        y0: q.y,
        y1: q.y,
        arc: q.s,
        i: first + j,
      ),
  ];
  final most = p.fold(0.0, (a, q) => math.max(a, q.height));
  return RoomObjectType(
    'ntfRockFace',
    rock ? 'Cut rock face' : 'Retaining wall',
    'Forest',
    1,
    1,
    most,
    (k) {
      const band = 2.3;
      final rows = rock ? math.max(2, (most / band - 0.2).ceil()) : 1;
      // (Its rows from the road's height, up or down: [r] 0 the road's end
      // of it, [rows] the other; past where a column ends, its end.)
      Vector3 at(int j, int r) {
        final q = p[j], l = line[j];
        final full = q.height;
        var y = r >= rows ? full : math.min(full, r * band);
        final n = l.i * 3 + (up ? 0 : 1);
        if (rock && r > 0 && r < rows && y < full) {
          y = math.min(full, y + 0.7 * (_flHash(n, r) - 0.5));
        }
        final whole = y >= full;
        var d = y / tan;
        if (rock && r > 0) {
          final rough = whole
              ? hillTopRough(l.i, up)
              : 0.45 * _flHash(n, r + 40);
          d += up ? rough : -rough;
        }
        if (up) {
          if (r == 0) y = -0.6;
        } else {
          y = r == 0 ? 0.03 : -y - (whole ? 0.5 : 0);
        }
        return Vector3(l.x + l.bx * d, l.y0 + y, l.z + l.bz * d);
      }

      Vector3 out(int j) => up
          ? Vector3(-line[j].bx, 0.3, -line[j].bz)
          : Vector3(line[j].bx, 0.3, line[j].bz);
      for (var r = 0; r < rows; r++) {
        _frNature(
          k,
          _flBand(line, at, r, r + 1, out),
          Matrix4.identity(),
          rock ? _flRockTones[(r + 1) % 6] : paint ?? _hillConcrete,
          rock ? 'nt_rock' : 'np_concrete',
        );
      }
      Vector3 far(int j, double d, double y) => Vector3(
        line[j].x + line[j].bx * d,
        line[j].y0 + y,
        line[j].z + line[j].bz * d,
      );
      final sides = AgGeo();
      for (final (on, j, dir) in [
        (capStart, 0, -1.0),
        (capEnd, p.length - 1, 1.0),
      ]) {
        if (!on) continue;
        // (Its outline: up its front, back along its top, down behind.)
        Vector3 edgeAt(int q, int r) => r <= rows
            ? at(q, r)
            : up
            ? (r == rows + 1
                  ? far(q, p[q].back, p[q].backY - p[q].y)
                  : far(q, p[q].back, -0.6))
            : far(q, -edge, r == rows + 1 ? -p[q].height - 0.5 : 0.03);
        sides.tris.addAll(_flCap(line, edgeAt, rows + 3, j, dir).tris);
      }
      if (sides.tris.isNotEmpty) {
        _frNature(
          k,
          sides,
          Matrix4.identity(),
          rock
              ? _fmRockDark
              : paint == null
              ? _hillConcreteDark
              : _hillShade(paint, 0.82),
          rock ? 'nt_rock' : 'np_concrete',
        );
      }
      if (rock) return;
      // A wall's coping, and a rib every third point.
      final trim = AgGeo();
      final sg = up ? -1.0 : 1.0;
      void face(Vector3 a, Vector3 b, Vector3 c, Vector3 e, Vector3 n) {
        double u(Vector3 v) => (v.x + v.z) * 0.5;
        trim.quad(
          a,
          b,
          c,
          e,
          (u(a), a.y * 0.5),
          (u(b), b.y * 0.5),
          (u(c), c.y * 0.5),
          (u(e), e.y * 0.5),
          n,
        );
      }

      for (var j = 0; j + 1 < p.length; j++) {
        final n = out(j);
        double h(int q) => up ? p[q].height : 0.0;
        double d(int q) => up ? p[q].height / tan : 0.0;
        Vector3 c(int q, double proud, double y) =>
            far(q, d(q) + sg * proud, h(q) + y);
        face(
          c(j, 0.15, -0.3),
          c(j + 1, 0.15, -0.3),
          c(j + 1, 0.15, 0.12),
          c(j, 0.15, 0.12),
          n,
        );
        face(
          c(j, 0.15, 0.12),
          c(j + 1, 0.15, 0.12),
          c(j + 1, -0.35, 0.12),
          c(j, -0.35, 0.12),
          Vector3(0, 1, 0),
        );
      }
      for (var j = 0; j < p.length; j++) {
        if (line[j].i % 3 != 0 || j == p.length - 1 && !capEnd) continue;
        if (smooth?.call(p[j].s) ?? false) continue;
        final a = line[j == 0 ? 0 : j - 1], b = line[j == 0 ? 1 : j];
        final along = Vector3(b.x - a.x, 0, b.z - a.z)..normalize();
        final foot = up ? -0.5 : -p[j].height - 0.5;
        final top = up ? p[j].height - 0.3 : -0.3;
        Vector3 c(double w, double proud, double y) =>
            far(j, y.abs() / tan * (up && y < 0 ? 0 : 1) + sg * proud, y) +
            along * w;
        final n = out(j);
        face(
          c(-0.25, 0.12, foot),
          c(0.25, 0.12, foot),
          c(0.25, 0.12, top),
          c(-0.25, 0.12, top),
          n,
        );
        for (final w in const [-0.25, 0.25]) {
          face(
            c(w, 0, foot),
            c(w, 0.12, foot),
            c(w, 0.12, top),
            c(w, 0, top),
            along * w,
          );
        }
      }
      _frNature(
        k,
        trim,
        Matrix4.identity(),
        paint == null ? _hillConcreteLight : _hillShade(paint, 1.12),
        'np_concrete',
      );
    },
  );
}

const _hillConcrete = 0xFFC8C2B4, _hillConcreteLight = 0xFFDCD6C8;
const _hillConcreteDark = 0xFFA49E94;

/// [c], [k] times as light.
int _hillShade(int c, double k) {
  int ch(int s) => math.min(255, ((c >> s & 0xFF) * k).round()) << s;
  return 0xFF000000 | ch(16) | ch(8) | ch(0);
}
