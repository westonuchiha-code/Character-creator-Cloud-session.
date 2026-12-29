part of 'build.dart';

// Rough rock rooms ([RoomDesign.rough]: a cave): the walls' inside
// bulges into the room in low-poly facets and the ceiling hangs down in
// lumps. Everything is moved by one smooth field of the room's own
// space, so where two runs of wall meet (a corner, a reached-over end)
// their points move together and the walls stay closed; the field
// fades out round every door and window, so a hole, its reveal and its
// trim stay true. Faces are cut flat (each facet lit on its own), the
// way the catalogue's rocks are.

/// How far a rough wall bulges into the room at most (metres), and how
/// far a rough ceiling hangs down at most.
const roughBulge = 0.7, roughSag = 0.6;

/// How far a rough room's solid ledge's face bulges out at most.
const roughLedge = 0.3;

/// A run of wall's inside line for the field: its ends (room space) and
/// which way its inside faces.
typedef _RoughRun = ({
  double ax,
  double az,
  double bx,
  double bz,
  double nx,
  double nz,
});

final _roughRuns = Expando<List<_RoughRun>>();
final _roughKeep = Expando<List<(double, double, double, double)>>();

/// What the rock keeps clear of: every object's footprint (metres, room
/// space: x0, z0, x1, z1), so nothing placed by a wall or hung from the
/// ceiling is cut into.
List<(double, double, double, double)> _keepOf(RoomDesign d) =>
    _roughKeep[d] ??= [
      for (final o in d.objects)
        () {
          const c = RoomDesign.cell;
          final cells = objectCells(o);
          var x0 = 1 << 20, z0 = 1 << 20, x1 = -1, z1 = -1;
          for (final (x, z) in cells) {
            x0 = math.min(x0, x);
            z0 = math.min(z0, z);
            x1 = math.max(x1, x + 1);
            z1 = math.max(z1, z + 1);
          }
          return (
            x0 * c - d.widthM / 2,
            z0 * c - d.depthM / 2,
            x1 * c - d.widthM / 2,
            z1 * c - d.depthM / 2,
          );
        }(),
    ];

/// 0 on or within 0.1 m of something kept clear, 1 from 0.5 m off.
double _keepFade(RoomDesign d, double x, double z) {
  var fade = 1.0;
  for (final (x0, z0, x1, z1) in _keepOf(d)) {
    final dx = x < x0 ? x0 - x : (x > x1 ? x - x1 : 0.0);
    final dz = z < z0 ? z0 - z : (z > z1 ? z - z1 : 0.0);
    final t = ((math.sqrt(dx * dx + dz * dz) - 0.1) / 0.4).clamp(0.0, 1.0);
    fade = math.min(fade, t * t * (3 - 2 * t));
  }
  return fade;
}

/// How far a person's middle at ([x], [z]) is clear of a rough room's
/// rock (metres: the nearest wall's line less its bulge there); a room
/// that is not rough: the distance to the nearest wall's line.
double roughClearance(RoomDesign d, double x, double z, {double y = 0}) {
  var best = double.infinity;
  // (A solid ledge's rough face, for someone below its top.)
  if (d.rough && !d.outdoor) {
    const c = RoomDesign.cell;
    for (final k in d.decks) {
      if (!k.solid || k.height <= y + 0.05) continue;
      // (On its own flight there is no face: the steps are cut into it.)
      final cx = ((x + d.widthM / 2) / c).floor();
      final cz = ((z + d.depthM / 2) / c).floor();
      if (k.stairs.any((s) => s.cells(k).contains((cx, cz)))) continue;
      final x0 = k.x * c - d.widthM / 2, z0 = k.z * c - d.depthM / 2;
      final x1 = x0 + k.width * c, z1 = z0 + k.depth * c;
      final dx = x < x0 ? x0 - x : (x > x1 ? x - x1 : 0.0);
      final dz = z < z0 ? z0 - z : (z > z1 ? z - z1 : 0.0);
      best = math.min(best, math.sqrt(dx * dx + dz * dz) - roughLedge);
    }
  }
  for (final r in _runsOf(d)) {
    final dist = _segDist(r, x, z);
    if (dist - roughBulge >= best) continue;
    var bulge = 0.0;
    if (d.rough && !d.outdoor) {
      // (The bulge at the wall's nearest point, at foot and chest height.)
      final (px, pz) = _segNearest(r, x, z);
      for (final up in const [0.1, 0.6, 1.2, 1.8]) {
        bulge = math.max(bulge, _roughOffset(d, px, y + up, pz).length);
      }
    }
    best = math.min(best, dist - bulge);
  }
  return best;
}

/// Whether someone [radius] wide at ([x], [z]) is clear of [d]'s rough
/// rock (always, in a room that is not rough).
bool roomClearanceOk(
  RoomDesign d,
  double x,
  double z,
  double radius, {
  double y = 0,
}) => !d.rough || d.outdoor || roughClearance(d, x, z, y: y) >= radius;

(double, double) _segNearest(_RoughRun r, double x, double z) {
  final dx = r.bx - r.ax, dz = r.bz - r.az;
  final l2 = dx * dx + dz * dz;
  final t = l2 < 1e-9
      ? 0.0
      : (((x - r.ax) * dx + (z - r.az) * dz) / l2).clamp(0.0, 1.0);
  return (r.ax + dx * t, r.az + dz * t);
}

List<_RoughRun> _runsOf(RoomDesign d) => _roughRuns[d] ??= [
  for (final r in d.wallRuns)
    () {
      final f = _wallFrame(d, r);
      final cs = math.cos(f.turn), sn = math.sin(f.turn);
      return (
        ax: f.at.x,
        az: f.at.z,
        bx: f.at.x + f.len * cs,
        bz: f.at.z - f.len * sn,
        nx: sn,
        nz: cs,
      );
    }(),
];

double _segDist(_RoughRun r, double x, double z) {
  final dx = r.bx - r.ax, dz = r.bz - r.az;
  final l2 = dx * dx + dz * dz;
  final t = l2 < 1e-9
      ? 0.0
      : (((x - r.ax) * dx + (z - r.az) * dz) / l2).clamp(0.0, 1.0);
  final px = r.ax + dx * t - x, pz = r.az + dz * t - z;
  return math.sqrt(px * px + pz * pz);
}

/// A smooth value 0..1 at ([x], [y], [z]) (value noise, the same every
/// time).
double _rockNoise(double x, double y, double z) {
  double h(int i, int j, int k) {
    var n = i * 374761393 + j * 668265263 + k * 1274126177;
    n = (n ^ (n >> 13)) * 1274126177;
    return ((n ^ (n >> 16)) & 0xFFFF) / 0xFFFF;
  }

  double s(double t) => t * t * (3 - 2 * t);
  final i = x.floor(), j = y.floor(), k = z.floor();
  final fx = s(x - i), fy = s(y - j), fz = s(z - k);
  double lerp(double a, double b, double t) => a + (b - a) * t;
  double row(int jj, int kk) => lerp(h(i, jj, kk), h(i + 1, jj, kk), fx);
  double plane(int kk) => lerp(row(j, kk), row(j + 1, kk), fy);
  return lerp(plane(k), plane(k + 1), fz);
}

/// Two octaves: big bulges with smaller lumps on them, 0..1.
double _rockField(double x, double y, double z) =>
    _rockNoise(x * 1.1, y * 0.8, z * 1.1) * 0.65 +
    _rockNoise(x * 2.9 + 17, y * 2.9, z * 2.9 + 5) * 0.35;

/// How far (metres, room space) a rough wall's point ([x], [y], [z])
/// moves: into the room, along the inside of the walls near it.
Vector3 _roughOffset(RoomDesign d, double x, double y, double z) {
  var nx = 0.0, nz = 0.0;
  for (final r in _runsOf(d)) {
    final w = math.max(0.0, 1 - _segDist(r, x, z) / 0.8);
    nx += r.nx * w * w;
    nz += r.nz * w * w;
  }
  final l = math.sqrt(nx * nx + nz * nz);
  if (l < 1e-9) return Vector3.zero();
  // (Lumps, and the rock leaning in towards the top as a cave closes
  // over.)
  final lean = (y / d.height).clamp(0.0, 1.0);
  final a =
      roughBulge *
      (0.08 + 0.62 * _rockField(x, y, z) + 0.3 * lean * lean) *
      _keepFade(d, x, z);
  // (And a sideways wander, so where walls meet the crease is not a
  // straight line: the same field for both walls, so they stay joined.)
  final k = 0.28 * _keepFade(d, x, z);
  final sx = (_rockNoise(x * 1.4 + 31, y * 1.2, z * 1.4) - 0.5) * 2 * k;
  final sz = (_rockNoise(x * 1.4, y * 1.2 + 11, z * 1.4 + 23) - 0.5) * 2 * k;
  // (Only the part along the wall: the bulge alone says how far in.)
  final tx = -nz / l, tz = nx / l;
  final along = sx * tx + sz * tz;
  // (Back to the wall's line at its very top: the top edge, its cap and
  // the ceiling's edge meet there, so nothing sticks out as a flat
  // shelf over the room.)
  final top = ((d.height - y) / 0.5).clamp(0.0, 1.0);
  return Vector3(nx / l * a + tx * along, 0, nz / l * a + tz * along) *
      (top * _pitFade(d, x, y, z));
}

/// How much of a rough wall's bulge is left at ([x], [y], [z]) by the
/// pits: none at the foot over a pit against the wall (nothing to hide
/// the bulge's underside there), all of it 0.8 m up or 0.6 m off.
double _pitFade(RoomDesign d, double x, double y, double z) {
  if (d.pits.isEmpty || y >= 0.8) return 1;
  const c = RoomDesign.cell;
  double ease(double t) => t * t * (3 - 2 * t);
  final up = ease((y / 0.8).clamp(0.0, 1.0));
  var fade = 1.0;
  for (final p in d.pits) {
    final x0 = p.x * c - d.widthM / 2, z0 = p.z * c - d.depthM / 2;
    final x1 = x0 + p.width * c, z1 = z0 + p.depth * c;
    final dx = x < x0 ? x0 - x : (x > x1 ? x - x1 : 0.0);
    final dz = z < z0 ? z0 - z : (z > z1 ? z - z1 : 0.0);
    final off = ease((math.sqrt(dx * dx + dz * dz) / 0.6).clamp(0.0, 1.0));
    fade = math.min(fade, off + (1 - off) * up);
  }
  return fade;
}

/// [m] (a run of wall's inside, or its edges: wall space of frame [f])
/// roughened: every point on the inside face (z = 0) moved by the field,
/// less within 0.4 m of a hole ([holes]: u0, u1, y0, y1).
Mesh _roughWall(
  Mesh m,
  RoomDesign d,
  ({Vector3 at, double turn, double len, double Function(int) u}) f,
  List<(double, double, double, double)> holes,
) {
  final cs = math.cos(f.turn), sn = math.sin(f.turn);
  final p = Float32List.fromList(m.positions);
  for (var i = 0; i + 2 < p.length; i += 3) {
    final u = p[i], y = p[i + 1], w = p[i + 2];
    if (w < -1e-4) continue;
    // (A yard's outer corners are seen from outside: they stay true.)
    if (d.openSky && u < -1e-4) continue;
    var fade = 1.0;
    for (final (u0, u1, y0, y1) in holes) {
      final du = u < u0 ? u0 - u : (u > u1 ? u - u1 : 0.0);
      final dy = y < y0 ? y0 - y : (y > y1 ? y - y1 : 0.0);
      final t = (math.sqrt(du * du + dy * dy) / 0.4).clamp(0.0, 1.0);
      fade = math.min(fade, t * t * (3 - 2 * t));
    }
    if (fade <= 0) continue;
    final x = f.at.x + u * cs + w * sn, z = f.at.z - u * sn + w * cs;
    final o = _roughOffset(d, x, y, z) * fade;
    // (Back to wall space: the turn undone.)
    p[i] += o.x * cs - o.z * sn;
    p[i + 2] += o.x * sn + o.z * cs;
  }
  return _faceted(p, m);
}

/// A solid ledge's sides ([m], room space) in a rough room: bulging out
/// from the ledge in lumps, its top lip and its stairs' edges kept true.
Mesh _roughLedgeSides(Mesh m, RoomDesign d, RoomDeck k) {
  const c = RoomDesign.cell;
  final x0 = k.x * c - d.widthM / 2, z0 = k.z * c - d.depthM / 2;
  final x1 = x0 + k.width * c, z1 = z0 + k.depth * c;
  final stairs = [
    for (final s in k.stairs)
      for (final (cx, cz) in s.cells(k))
        (
          cx * c - d.widthM / 2,
          cz * c - d.depthM / 2,
          (cx + 1) * c - d.widthM / 2,
          (cz + 1) * c - d.depthM / 2,
        ),
  ];
  final p = Float32List.fromList(m.positions);
  for (var i = 0; i + 2 < p.length; i += 3) {
    final x = p[i], y = p[i + 1], z = p[i + 2];
    // (Which side it is on: out from the nearest edge.)
    final dl = (x - x0).abs(), dr = (x - x1).abs();
    final db = (z - z0).abs(), df = (z - z1).abs();
    final best = math.min(math.min(dl, dr), math.min(db, df));
    final (nx, nz) = best == dl
        ? (-1.0, 0.0)
        : best == dr
        ? (1.0, 0.0)
        : best == db
        ? (0.0, -1.0)
        : (0.0, 1.0);
    final lip = ((k.height - y) / 0.3).clamp(0.0, 1.0);
    var fade = lip * _keepFade(d, x, z);
    for (final (sx0, sz0, sx1, sz1) in stairs) {
      final dx = x < sx0 ? sx0 - x : (x > sx1 ? x - sx1 : 0.0);
      final dz = z < sz0 ? sz0 - z : (z > sz1 ? z - sz1 : 0.0);
      final t = (math.sqrt(dx * dx + dz * dz) / 0.4).clamp(0.0, 1.0);
      fade = math.min(fade, t * t * (3 - 2 * t));
    }
    final a = roughLedge * (0.15 + 0.85 * _rockField(x + 9, y, z - 4)) * fade;
    p[i] += nx * a;
    p[i + 2] += nz * a;
  }
  return _faceted(p, m);
}

/// A solid ledge's parapet along [side] from [ua] to [ub] (its edge line
/// [l]) in a rough room: stones of uneven height and length, their outer
/// faces on the edge like the plain lip's, about [ph] high.
void _roughParapet(
  ShapeKit kit,
  RoomWall side,
  double ua,
  double ub,
  double l,
  double hw,
  double hd,
  double h,
  int rail,
  double ph,
) {
  const pt = RoomDeck.parapetThickness;
  final n = math.max(1, ((ub - ua) / 0.45).round());
  final step = (ub - ua) / n;
  for (var i = 0; i < n; i++) {
    final a = ua + i * step;
    final r = _rockNoise(a * 3.1 + l, h * 2, 7.3);
    final sh = ph * (0.8 + 0.4 * r);
    // (Each a centimetre into the next: no seam to see through.)
    final len = step + (i < n - 1 ? 0.01 : 0), mid = a + len / 2;
    final c = shade(rail, 0.9 + 0.2 * _rockNoise(a * 5.7, 3, l));
    switch (side) {
      case RoomWall.back:
        kit.box(len, sh, pt, c, mid, h + sh / 2, l - hd + pt / 2);
      case RoomWall.front:
        kit.box(len, sh, pt, c, mid, h + sh / 2, l - hd - pt / 2);
      case RoomWall.left:
        kit.box(pt, sh, len, c, l - hw + pt / 2, h + sh / 2, mid);
      case RoomWall.right:
        kit.box(pt, sh, len, c, l - hw - pt / 2, h + sh / 2, mid);
    }
  }
}

/// How far a crumbled ruin's wall top is broken down at [u] along run
/// [f] (metres, in quarter-metre courses, the same along each half
/// metre: the faces' columns stop just either side of every half metre,
/// build.dart, so the top steps): whole within 0.75 m of the
/// run's ends (its corners stand), round every hole ([holes]) and by
/// whatever stands against it; at most 1.4 m, and 2.2 m always left.
double _crumbleDrop(
  RoomDesign d,
  ({Vector3 at, double turn, double len, double Function(int) u}) f,
  double u,
  List<(double, double, double, double)> holes,
) {
  final most = math.min(1.4, d.height - 2.2);
  if (most <= 0) return 0;
  double ramp(double dist, double from, double over) {
    final t = ((dist - from) / over).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  // (A half-metre stone at a time: the whole of one the same height.)
  final cu = ((u + 1e-6) / 0.5).floor() * 0.5 + 0.25;
  var fade = math.min(ramp(cu, 0.75, 1.0), ramp(f.len - cu, 0.75, 1.0));
  for (final (u0, u1, _, _) in holes) {
    final du = cu < u0 ? u0 - cu : (cu > u1 ? cu - u1 : 0.0);
    fade = math.min(fade, ramp(du, 0.5, 1.0));
  }
  if (fade <= 0) return 0;
  final cs = math.cos(f.turn), sn = math.sin(f.turn);
  final x = f.at.x + cu * cs, z = f.at.z - cu * sn;
  fade *= _keepFade(d, x, z);
  final raw = most * fade * _rockField(x * 0.7 + 41, 3, z * 0.7 - 13);
  return (raw / 0.25 + 0.5).floor().clamp(0, (most / 0.25).floor()) * 0.25;
}

/// How high a crumbled room's run of wall [run] stands, stone by stone:
/// each from and to in metres along its grid line (as [WallRun.from]
/// counts, times the cell) and its top.
List<(double, double, double)> crumbledTops(RoomDesign d, WallRun run) {
  const c = RoomDesign.cell;
  final f = _wallFrame(d, run);
  final holes = [
    for (final o in d.openings)
      if (o.wall == run.side && d.runOf(o) == run)
        () {
          final a = f.u(o.at), b = f.u(o.at + o.width);
          final inset = o.style == null ? 0.0 : openingInset;
          return (math.min(a, b) + inset, math.max(a, b) - inset, 0.0, 0.0);
        }(),
  ];
  final low = f.u(run.from) == 0;
  return [
    for (var i = 0; i * 0.5 < f.len - 1e-6; i++)
      () {
        final u0 = i * 0.5, u1 = math.min(f.len, u0 + 0.5);
        final top = d.height - _crumbleDrop(d, f, u0 + 0.01, holes);
        return low
            ? (run.from * c + u0, run.from * c + u1, top)
            : (run.to * c - u1, run.to * c - u0, top);
      }(),
  ];
}

/// [m] (a run's inside, edges or stub: wall space of frame [f]) with its
/// top broken down ([_crumbleDrop]), every point lowered in proportion
/// to its height so nothing folds over.
Mesh _crumbledWall(
  Mesh m,
  RoomDesign d,
  ({Vector3 at, double turn, double len, double Function(int) u}) f,
  List<(double, double, double, double)> holes,
) {
  final p = Float32List.fromList(m.positions);
  final h = d.height;
  for (var i = 0; i + 2 < p.length; i += 3) {
    final y = p[i + 1];
    if (y <= 1e-6) continue;
    final drop = _crumbleDrop(d, f, p[i], holes);
    if (drop <= 0) continue;
    p[i + 1] = y - drop * (y / h);
  }
  return _faceted(p, m);
}

/// The rough ceiling: a cell's square at a time (so neighbours share
/// their points), hanging down by up to [roughSag] in lumps, level
/// within a little of the walls and kept 2 m (and the headroom) over
/// the floor and the decks.
Mesh _roughCeiling(RoomDesign d, double h, double metres) {
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  var top = 0.0;
  for (final k in d.decks) {
    top = math.max(top, k.height);
  }
  final most = math.max(
    0.0,
    math.min(roughSag, math.min(h - 2.3, h - top - RoomDeck.headroom - 0.1)),
  );
  final runs = _runsOf(d);
  double sag(double x, double z) {
    if (most <= 0) return 0;
    var near = double.infinity;
    for (final r in runs) {
      near = math.min(near, _segDist(r, x, z));
    }
    final t = ((near - roughBulge - 0.1) / 1.0).clamp(0.0, 1.0);
    return most *
        t *
        t *
        (3 - 2 * t) *
        _rockField(x * 0.8 + 3, 7, z * 0.8) *
        _keepFade(d, x, z);
  }

  final b = MeshBuilder();
  for (var cz = 0; cz < d.depth; cz++) {
    for (var cx = 0; cx < d.width; cx++) {
      if (!d.isFloor(cx, cz)) continue;
      final x0 = cx * c - hw, z0 = cz * c - hd, x1 = x0 + c, z1 = z0 + c;
      int v(double x, double z) =>
          b.vertex(x, h - sag(x, z), z, 0, -1, 0, x / metres, z / metres);
      final a = v(x0, z0), bb = v(x1, z0), cc = v(x1, z1), e = v(x0, z1);
      // (Facing down.)
      b.triangle(a, bb, cc);
      b.triangle(a, cc, e);
    }
  }
  final m = b.build();
  return _faceted(Float32List.fromList(m.positions), m);
}

/// [m] with points [p], every triangle given its own corners and its
/// own flat normal (facing the way it faced before).
Mesh _faceted(Float32List p, Mesh m) {
  final idx = m.indices;
  final n = idx.length;
  final pos = Float32List(n * 3), nor = Float32List(n * 3);
  final uv = Float32List(n * 2);
  final col = m.colors == null ? null : Uint32List(n);
  final out = Uint32List(n);
  for (var t = 0; t + 2 < n; t += 3) {
    final a = idx[t], b = idx[t + 1], c = idx[t + 2];
    final ax = p[a * 3], ay = p[a * 3 + 1], az = p[a * 3 + 2];
    final ux = p[b * 3] - ax, uy = p[b * 3 + 1] - ay, uz = p[b * 3 + 2] - az;
    final vx = p[c * 3] - ax, vy = p[c * 3 + 1] - ay, vz = p[c * 3 + 2] - az;
    var nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
    // (The way the old normal faced.)
    final on = m.normals;
    if (nx * on[a * 3] + ny * on[a * 3 + 1] + nz * on[a * 3 + 2] < 0) {
      nx = -nx;
      ny = -ny;
      nz = -nz;
    }
    final l = math.max(1e-12, math.sqrt(nx * nx + ny * ny + nz * nz));
    for (var k = 0; k < 3; k++) {
      final s = idx[t + k], o = t + k;
      pos[o * 3] = p[s * 3];
      pos[o * 3 + 1] = p[s * 3 + 1];
      pos[o * 3 + 2] = p[s * 3 + 2];
      nor[o * 3] = nx / l;
      nor[o * 3 + 1] = ny / l;
      nor[o * 3 + 2] = nz / l;
      uv[o * 2] = m.uvs[s * 2];
      uv[o * 2 + 1] = m.uvs[s * 2 + 1];
      if (col != null) col[o] = m.colors![s];
      out[o] = o;
    }
  }
  return Mesh(positions: pos, normals: nor, uvs: uv, indices: out, colors: col);
}

/// A vaulted room's ceiling: over every floor cell, the arch's curve
/// (half an ellipse across the span, upright where it springs off the
/// long walls), in strips across the span, faceted.
Mesh _vaultedCeiling(RoomDesign d, double h, double metres, double rise) {
  const c = RoomDesign.cell;
  final (alongX, _) = vaultRise(d);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final half = (alongX ? d.depthM : d.widthM) / 2;
  // (Across: z when it runs along x. Its height and the arc's length
  // from the middle, for the texture.)
  double y(double a) {
    final s = (a / half).clamp(-1.0, 1.0);
    return h - rise + rise * math.sqrt(1 - s * s);
  }

  double arc(double a) {
    const n = 12;
    var len = 0.0, py = y(0);
    for (var i = 1; i <= n; i++) {
      final aa = a * i / n, yy = y(aa);
      len += math.sqrt((a / n) * (a / n) + (yy - py) * (yy - py));
      py = yy;
    }
    return a < 0 ? -len.abs() : len.abs();
  }

  // (Each cell cut in 2 across the span near the walls, where it bends.)
  final b = MeshBuilder();
  for (var cz = 0; cz < d.depth; cz++) {
    for (var cx = 0; cx < d.width; cx++) {
      if (!d.isFloor(cx, cz)) continue;
      final x0 = cx * c - hw, z0 = cz * c - hd;
      const steps = 2;
      for (var i = 0; i < steps; i++) {
        int v(double t, double u) {
          final x = alongX ? x0 + t * c : x0 + (i + u) * c / steps;
          final z = alongX ? z0 + (i + u) * c / steps : z0 + t * c;
          final a = alongX ? z : x;
          final along = alongX ? x : z;
          return b.vertex(
            x,
            y(a),
            z,
            0,
            -1,
            0,
            along / metres,
            arc(a) / metres,
          );
        }

        // (t along the vault, u across it.)
        final p00 = v(0, 0), p10 = v(1, 0), p11 = v(1, 1), p01 = v(0, 1);
        // (Facing down.)
        if (alongX) {
          b.triangle(p00, p10, p11);
          b.triangle(p00, p11, p01);
        } else {
          b.triangle(p00, p01, p11);
          b.triangle(p00, p11, p10);
        }
      }
    }
  }
  final m = b.build();
  return _faceted(Float32List.fromList(m.positions), m);
}
