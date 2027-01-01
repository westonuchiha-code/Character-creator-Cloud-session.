part of 'build.dart';

// Building walls that break (master list 10j5, step 2). A building's
// ground floor ([AreaBuilding.breakWalls]: its front, or all round it)
// has its plain stretches of wall wide enough for a car (bays, between
// its doors and windows, clear of its corners) and its shop windows as
// sections a game can smash. building_build.dart's facade() leaves each
// one's place open and notes it ([_Breach]); here each becomes a part
// with every state as its own node (`<section>_state_<state>`, shown in
// that state: intact, cracked, holed (a car-sized hole punched through,
// rubble in front and inside), caved (all of it gone but jagged stubs,
// a heap of rubble)), the dark room behind a hole, and its chunks (a
// hidden node each, placed where it sits in the wall) with their mass:
// together the whole section, the same break data fences carry
// ([BreakTag]: stages, pieces, mass). The rest of the building stands.

/// The states of a breakable wall section, in order.
const wallBreakStates = ['intact', 'cracked', 'holed', 'caved'];

/// A stretch of a building's wall left open for a breakable section:
/// the wall's frame ([o] its foot's start, [u] along it, [n] out of it),
/// its bay ([ua]..[ub] along, [va]..[vb] up), its finish, and on a shop
/// window ([glass]) how far the pane is set back ([dd]). [room]: how
/// deep the building is behind it.
class _Breach {
  _Breach(
    this.o,
    this.u,
    this.n,
    this.ua,
    this.ub,
    this.va,
    this.vb, {
    required this.tile,
    required this.colour,
    required this.side,
    required this.room,
    this.glass = false,
    this.dd = 0,
  });
  final Vector3 o, u, n;
  final double ua, ub, va, vb;
  final String tile, side;
  final int colour;
  final double room, dd;
  final bool glass;
}

/// What a wall finish is made of, for its weight and how hard it is to
/// break: (kind, density kg/m³, thickness m, stage speeds m/s).
(String, double, double, (double, double, double)) _wallStuff(String tile) =>
    switch (tile) {
      'cast' => ('concrete', 2400, 0.25, (8, 15, 25)),
      'siding' || 'boards' || 'logs' => ('timber', 550, 0.12, (4, 8, 14)),
      'sheet' => ('sheet metal', 600, 0.06, (4, 9, 16)),
      _ => ('brick', 1900, 0.25, (6, 12, 20)),
    };

/// The finish inside a broken wall (its core): brick under render and
/// tiles, the wall's own stuff darker otherwise.
(String, int) _coreOf(String tile, int colour) => switch (tile) {
  'brick' => ('brick', _mix(colour, 0xFF000000, 0.25)),
  'cast' => ('cast', _mix(colour, 0xFF000000, 0.2)),
  'siding' || 'boards' || 'logs' => ('boards', 0xFF6E5236),
  'sheet' => ('cast', 0xFF5A5E64),
  _ => ('brick', 0xFF8E5A48),
};

/// A stable number in 0..1 from [seed] and [k].
double _rnd(int seed, int k) => (_seedOf('$seed:$k') % 10007) / 10007;

/// Whether ([a], [v]) is inside [poly].
bool _inPoly(List<(double, double)> poly, double a, double v) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final (ai, vi) = poly[i];
    final (aj, vj) = poly[j];
    if ((vi > v) != (vj > v) && a < (aj - ai) * (v - vi) / (vj - vi) + ai) {
      inside = !inside;
    }
  }
  return inside;
}

/// A jagged hole round ([uc], [vc]): [hw] half wide, from [v0] (its
/// floor: points below it sit on it) to [v1], [k] corners, each pushed
/// in or out by up to [jag] of its reach.
List<(double, double)> _jagged(
  int seed,
  double uc,
  double vc,
  double hw,
  double v0,
  double v1,
  int k,
  double jag, {
  bool spiky = false,
}) {
  final out = <(double, double)>[];
  final hu = hw, up = v1 - vc, down = vc - v0;
  for (var i = 0; i < k; i++) {
    final t = i / k * math.pi * 2;
    final c = math.cos(t), s = math.sin(t);
    // (A squarish round: corners filled out.)
    final sq = 1 / math.pow(math.pow(c.abs(), 4) + math.pow(s.abs(), 4), 0.25);
    // (Glass: long spikes between deep notches, a star of shards.)
    final r = spiky
        ? sq * (i.isEven ? 1 - 0.1 * _rnd(seed, i) : 0.42 + jag * _rnd(seed, i))
        : sq * (1 - jag * _rnd(seed, i));
    final a = uc + c * hu * r;
    final v = vc + s * (s > 0 ? up : down) * r;
    out.add((a, math.max(v0, v)));
  }
  return out;
}

/// One breakable section's states, chunks and data, built in its
/// building's space.
class _BreachBuild {
  final states = <String, Map<String, _BMesh>>{};
  final lit = <String, _BMesh>{};
  final chunks = <(_BMesh, String, String)>[];
  late BreakTag tag;
  late Map<String, Object?> info;

  Iterable<_BMesh> get all => [
    for (final m in states.values) ...m.values,
    ...lit.values,
  ];
}

_BreachBuild _breachBuild(
  RoomDesign d,
  AreaBuilding b,
  double base,
  _Breach q,
  String name,
  int seed,
  Map<String, RoomFinish> finishes,
) {
  final out = _BreachBuild();
  final up = Vector3(0, 1, 0);
  Vector3 at(double a, double v, [double depth = 0]) =>
      q.o + q.u * a + up * v - q.n * depth;
  _BMesh fin(Map<String, _BMesh> into, String tile, int colour) {
    final m = buildingMaterial(tile, colour);
    final f = finishes[m] ??= buildingFinish(tile, colour);
    return into[m] ??= _BMesh(f.metres);
  }

  final (kind, density, thick0, (s1, s2, s3)) = q.glass
      ? ('glass', 2500.0, 0.012, (2.0, 4.0, 7.0))
      : _wallStuff(q.tile);
  final core = _coreOf(q.tile, q.colour);
  // (Where the face is: the wall's own, or a shop window's pane set
  // back in its frame.)
  final z0 = q.glass ? q.dd : 0.0;
  final thick = q.glass ? 0.0 : thick0;
  final ua = q.ua, ub = q.ub, va = q.va, vb = q.vb;
  final uc = (ua + ub) / 2;
  final bw = ub - ua, bh = vb - va;

  // The holes: a car-sized one punched through (from the bay's floor; a
  // shop window's from its sill), and the caved one: everything but
  // jagged stubs at its sides and top.
  final holeHw = q.glass ? bw * 0.4 : math.min(bw - 0.2, 2.6) / 2;
  final holeTop = q.glass ? va + bh * 0.82 : va + math.min(bh - 0.2, 1.95);
  final holeFloor = q.glass ? va + bh * 0.12 : va;
  final hole = _jagged(
    seed,
    uc,
    q.glass ? (holeFloor + holeTop) / 2 : va + (holeTop - va) * 0.42,
    holeHw,
    holeFloor,
    holeTop,
    q.glass ? 16 : 18,
    q.glass ? 0.3 : 0.12,
    spiky: q.glass,
  );
  final caveHw = bw / 2 - (q.glass ? 0.03 : 0.16);
  final cave = _jagged(
    seed + 7,
    uc,
    q.glass ? (va + vb) / 2 : va + bh * 0.45,
    caveHw,
    q.glass ? va + 0.02 : va,
    vb - (q.glass ? 0.03 : 0.12),
    q.glass ? 22 : 24,
    q.glass ? 0.12 : 0.1,
  );

  // A face of the wall with [poly] cut out of it (null: whole): a ring
  // of quads from each of the hole's corners out to the bay's edge
  // along the ray from its middle, the bay's corners put in between.
  void faceWith(_BMesh m, List<(double, double)>? poly, double depth) {
    final rect = [
      at(ua, va, depth),
      at(ub, va, depth),
      at(ub, vb, depth),
      at(ua, vb, depth),
    ];
    if (poly == null) {
      m.face(rect, q.n);
      return;
    }
    var cu = 0.0, cv = 0.0;
    for (final (a, v) in poly) {
      cu += a;
      cv += v;
    }
    cu /= poly.length;
    cv /= poly.length;
    cv = math.max(cv, va + 0.05);
    double ang(double a, double v) => math.atan2(v - cv, a - cu);
    // (Where the ray from the middle through (a, v) leaves the bay.)
    (double, double) edge(double a, double v) {
      final da = a - cu, dv = v - cv;
      var t = double.infinity;
      if (da > 1e-9) t = math.min(t, (ub - cu) / da);
      if (da < -1e-9) t = math.min(t, (ua - cu) / da);
      if (dv > 1e-9) t = math.min(t, (vb - cv) / dv);
      if (dv < -1e-9) t = math.min(t, (va - cv) / dv);
      return (cu + da * t, cv + dv * t);
    }

    // (The hole's corners, and the bay's corners' directions on it.)
    final ring = <((double, double), (double, double))>[];
    final corners = [(ua, va), (ub, va), (ub, vb), (ua, vb)];
    for (var i = 0; i < poly.length; i++) {
      final p0 = poly[i], p1 = poly[(i + 1) % poly.length];
      ring.add((p0, edge(p0.$1, p0.$2)));
      var a0 = ang(p0.$1, p0.$2), a1 = ang(p1.$1, p1.$2);
      if (a1 < a0) a1 += math.pi * 2;
      final between = <(double, (double, double))>[];
      for (final c in corners) {
        var ac = ang(c.$1, c.$2);
        while (ac < a0) {
          ac += math.pi * 2;
        }
        if (ac > a0 && ac < a1) between.add((ac, c));
      }
      between.sort((x, y) => x.$1.compareTo(y.$1));
      for (final (ac, c) in between) {
        final t = (ac - a0) / (a1 - a0);
        ring.add((
          (p0.$1 + (p1.$1 - p0.$1) * t, p0.$2 + (p1.$2 - p0.$2) * t),
          c,
        ));
      }
    }
    for (var i = 0; i < ring.length; i++) {
      final (p0, e0) = ring[i];
      final (p1, e1) = ring[(i + 1) % ring.length];
      final pts = [
        at(p0.$1, p0.$2, depth),
        at(p1.$1, p1.$2, depth),
        at(e1.$1, e1.$2, depth),
        at(e0.$1, e0.$2, depth),
      ];
      // (Two triangles, each only if it has room: a hole's corner on the
      // bay's edge leaves one, or none.)
      for (final tri in [
        [pts[0], pts[1], pts[2]],
        [pts[0], pts[2], pts[3]],
      ]) {
        if ((tri[1] - tri[0]).cross(tri[2] - tri[0]).length2 > 1e-10) {
          m.face(tri, q.n);
        }
      }
    }
  }

  // The hole's sides through the wall ([depth] deep), facing in.
  void reveal(_BMesh m, List<(double, double)> poly, double depth) {
    var cu = 0.0, cv = 0.0;
    for (final (a, v) in poly) {
      cu += a;
      cv += v;
    }
    cu /= poly.length;
    cv /= poly.length;
    for (var i = 0; i < poly.length; i++) {
      final (a0, v0) = poly[i];
      final (a1, v1) = poly[(i + 1) % poly.length];
      // (Not along the floor: the plinth's top is its floor.)
      if (v0 <= va + 1e-6 && v1 <= va + 1e-6) continue;
      final da = a1 - a0, dv = v1 - v0;
      var na = dv, nv = -da;
      if (na * (cu - a0) + nv * (cv - v0) < 0) {
        na = -na;
        nv = -nv;
      }
      final nn = q.u * na + up * nv;
      if (nn.length2 < 1e-12) continue;
      m.face([
        at(a0, v0, z0),
        at(a1, v1, z0),
        at(a1, v1, z0 + depth),
        at(a0, v0, z0 + depth),
      ], nn.normalized());
    }
  }

  // The dark room behind a hole, [from] to [to] deep, over [poly]'s span.
  void room(Map<String, _BMesh> into, List<(double, double)> poly) {
    final m = fin(into, 'cast', 0xFF2A2A30);
    var a0 = double.infinity, a1 = -double.infinity, top = va;
    for (final (a, v) in poly) {
      a0 = math.min(a0, a);
      a1 = math.max(a1, a);
      top = math.max(top, v);
    }
    a0 -= 0.05;
    a1 += 0.05;
    top = math.min(top + 0.05, vb + 0.2);
    final from = z0 + thick + 0.004;
    final to =
        from + math.max(0.6, math.min(q.glass ? 1.6 : 2.0, q.room - 0.6));
    final floor = q.glass ? va : va;
    m.face([
      at(a0, floor, to),
      at(a1, floor, to),
      at(a1, top, to),
      at(a0, top, to),
    ], q.n);
    m.face([
      at(a0, top, from),
      at(a1, top, from),
      at(a1, top, to),
      at(a0, top, to),
    ], -up);
    m.face([
      at(a0, floor, from),
      at(a0, top, from),
      at(a0, top, to),
      at(a0, floor, to),
    ], q.u);
    m.face([
      at(a1, floor, from),
      at(a1, top, from),
      at(a1, top, to),
      at(a1, floor, to),
    ], -q.u);
    // (A shop window's room has a floor at its sill; a wall's is the
    // plinth's top.)
    if (q.glass) {
      fin(into, 'cast', 0xFF4A4A50).face([
        at(a0, floor, z0 + 0.004),
        at(a1, floor, z0 + 0.004),
        at(a1, floor, to),
        at(a0, floor, to),
      ], up);
    }
  }

  // Where it was hit (a car's bumper height; a shop window's middle),
  // the dent there (a wall's face pushed in, deepest at its middle,
  // [dentR] round), and how deep the face is at (a, v).
  final ic = uc + (_rnd(seed, 1) - 0.5) * bw * 0.2;
  final iv = q.glass ? va + bh * 0.42 : math.min(va + 0.6, va + bh * 0.4);
  final dentR = math.min(0.62, bw * 0.26), dentD = 0.11;
  double dentAt(double a, double v) {
    if (q.glass) return z0;
    final r = math.sqrt((a - ic) * (a - ic) + (v - iv) * (v - iv)) / dentR;
    return r >= 1 ? 0 : dentD * (1 - r);
  }

  // A crack along [pts] (a strip, its joints shared so it never lies
  // over itself), [w0] wide at its start narrowing to a third, [lift] in
  // front of the face (following the dent).
  void strip(_BMesh m, List<(double, double)> line, double w0, double lift) {
    if (line.length < 2) return;
    // (In short steps, so it follows the dent's slope and the face beyond
    // its rim, never cutting into either.)
    final pts = [line.first];
    for (var i = 0; i + 1 < line.length; i++) {
      final (a0, v0) = line[i];
      final (a1, v1) = line[i + 1];
      final l = math.sqrt((a1 - a0) * (a1 - a0) + (v1 - v0) * (v1 - v0));
      final k = math.max(1, (l / 0.05).ceil());
      for (var j = 1; j <= k; j++) {
        pts.add((a0 + (a1 - a0) * j / k, v0 + (v1 - v0) * j / k));
      }
    }
    final left = <Vector3>[], right = <Vector3>[];
    for (var i = 0; i < pts.length; i++) {
      final (a, v) = pts[i];
      final (pa, pv) = pts[math.max(0, i - 1)];
      final (na, nv) = pts[math.min(pts.length - 1, i + 1)];
      var da = na - pa, dv = nv - pv;
      final l = math.sqrt(da * da + dv * dv);
      if (l < 1e-6) return;
      da /= l;
      dv /= l;
      final w = w0 * (1 - 0.66 * i / (pts.length - 1)) / 2;
      final z = dentAt(a, v) - lift;
      left.add(at(a - dv * w, v + da * w, z));
      right.add(at(a + dv * w, v - da * w, z));
    }
    for (var i = 0; i + 1 < pts.length; i++) {
      m.face([right[i], left[i], left[i + 1], right[i + 1]], q.n);
    }
  }

  // A web of cracks out from where it was hit: rays (some branching) out
  // to near its edges, and rings round the hit (a shop window's spider
  // web), each at its own small height off the face so none lies over
  // another. Returns points along the rays (for chips).
  List<(double, double)> web(_BMesh m, double w0, double lift) {
    final rays = q.glass ? 13 : 10;
    // (The step between layers: more on a dented wall, whose slope
    // tips them toward each other; a pane is flat, and a pane's cracks
    // must stay behind its frame's mullions, 2 cm out.)
    final sp = q.glass ? 0.001 : 0.002;
    final along = <(double, double)>[];
    final rayPts = <List<(double, double)>>[];
    // (A wall's cracks run out from the crushed spot where it was hit.)
    final start = q.glass ? 0.05 : 0.2;
    // (Each ray keeps to its own wedge round the hit, [mid] ± [half],
    // so no two cross; it stops at the bay's edge.)
    List<(double, double)> walk(
      double a,
      double v,
      double dir,
      int steps,
      int s0,
      double mid,
      double half,
    ) {
      final pts = [(a, v)];
      var prev = dir;
      for (var k = 0; k < steps; k++) {
        final len = (q.glass ? 0.22 : 0.18) + 0.18 * _rnd(seed, s0 + k);
        dir += (_rnd(seed, s0 + 50 + k) - 0.5) * 0.7;
        var a1 = a + math.cos(dir) * len, v1 = v + math.sin(dir) * len;
        // (Into its wedge.)
        final r = math.sqrt((a1 - ic) * (a1 - ic) + (v1 - iv) * (v1 - iv));
        var th = math.atan2(v1 - iv, a1 - ic) - mid;
        th = (th + math.pi) % (math.pi * 2) - math.pi;
        th = th.clamp(-half, half) + mid;
        a1 = ic + math.cos(th) * r;
        v1 = iv + math.sin(th) * r;
        // (Up to the bay's edge, along the step.)
        var t = 1.0;
        final da = a1 - a, dv = v1 - v;
        if (a + da > ub - 0.05) t = math.min(t, (ub - 0.05 - a) / da);
        if (a + da < ua + 0.05) t = math.min(t, (ua + 0.05 - a) / da);
        if (v + dv > vb - 0.05) t = math.min(t, (vb - 0.05 - v) / dv);
        if (v + dv < va + 0.05) t = math.min(t, (va + 0.05 - v) / dv);
        if (t * (da.abs() + dv.abs()) < 0.03) break;
        // (No sharp turns back: a crack runs on outward.)
        final step = math.atan2(dv, da);
        if (k > 0) {
          final turn = ((step - prev + math.pi) % (math.pi * 2)) - math.pi;
          if (turn.abs() > 0.9) break;
        }
        prev = step;
        dir = step;
        a += da * t;
        v += dv * t;
        pts.add((a, v));
        if (t < 1) break;
      }
      return pts;
    }

    for (var r = 0; r < rays; r++) {
      final dir = (r + _rnd(seed, 500 + r) * 0.6) / rays * math.pi * 2;
      final s0 = 1000 + r * 400;
      final half = math.pi / rays * 0.8;
      final pts = walk(
        ic + math.cos(dir) * start,
        iv + math.sin(dir) * start,
        dir,
        q.glass ? 7 : 6,
        s0,
        dir,
        half,
      );
      // (Neighbours a step apart off the face: near the hit they touch.)
      final level = rays.isOdd && r == rays - 1 ? 2 : r % 2;
      strip(m, pts, w0, lift + level * sp);
      rayPts.add(pts);
      along.addAll(pts.skip(1));
      // (A branch off its second joint, a little higher off the face.)
      if (pts.length > 3 && _rnd(seed, s0 + 90) < 0.6) {
        final (a, v) = pts[2];
        final (pa, pv) = pts[1];
        final d0 = math.atan2(v - pv, a - pa);
        final turn = _rnd(seed, s0 + 91) < 0.5 ? 0.7 : -0.7;
        strip(
          m,
          walk(a, v, d0 + turn, q.glass ? 4 : 3, s0 + 200, dir, half),
          w0 * 0.6,
          lift + (3 + level) * sp,
        );
      }
    }
    // (Rings: each ray's joint at the same step joined to the next
    // ray's, higher again; every other one higher still, so where two
    // meet at a joint neither lies over the other.)
    for (final (k, step) in (q.glass ? const [1, 3] : const [1]).indexed) {
      for (var r = 0; r < rays; r++) {
        final p0 = rayPts[r], p1 = rayPts[(r + 1) % rays];
        if (p0.length <= step || p1.length <= step) continue;
        if (rays.isOdd && r == rays - 1) continue;
        if (_rnd(seed, 700 + r * 3 + step) < 0.2) continue;
        strip(
          m,
          [p0[step], p1[step]],
          w0 * 0.5,
          lift + (6 + k * 2 + (r.isOdd ? 1 : 0)) * sp,
        );
      }
    }
    return along;
  }

  // A lump of rubble (a box [sx] by [sy] by [sz], turned [yaw] about up
  // and tipped [tip] about the wall's run) standing on [ground] at
  // ([a], [depth]) in the wall's frame.
  void lump(
    _BMesh m,
    double a,
    double depth,
    double ground,
    double sx,
    double sy,
    double sz,
    double yaw,
    double tip,
  ) {
    final ax = q.u, az = -q.n;
    final cy = math.cos(yaw), sy0 = math.sin(yaw);
    final ct = math.cos(tip), st = math.sin(tip);
    Vector3 corner(double x, double y, double z) {
      // (Tipped about its run, then turned about up.)
      final y1 = y * ct - z * st, z1 = y * st + z * ct;
      final x2 = x * cy - z1 * sy0, z2 = x * sy0 + z1 * cy;
      return ax * x2 + up * y1 + az * z2;
    }

    final hx = sx / 2, hy = sy / 2, hz = sz / 2;
    final cs = [
      for (final x in [-hx, hx])
        for (final y in [-hy, hy])
          for (final z in [-hz, hz]) corner(x, y, z),
    ];
    var low = double.infinity;
    for (final c in cs) {
      low = math.min(low, c.y);
    }
    final mid = at(a, ground - low + 0.006, depth);
    Vector3 p(int i) => mid + cs[i];
    // (Corners: index = x*4 + y*2 + z.)
    for (final (f, nn) in [
      ([0, 1, 3, 2], corner(-1, 0, 0)),
      ([4, 6, 7, 5], corner(1, 0, 0)),
      ([0, 4, 5, 1], corner(0, -1, 0)),
      ([2, 3, 7, 6], corner(0, 1, 0)),
      ([0, 2, 6, 4], corner(0, 0, -1)),
      ([1, 5, 7, 3], corner(0, 0, 1)),
    ]) {
      m.face([for (final i in f) p(i)], nn);
    }
  }

  // The ground in front of the wall at [a], [depth] out (negative), in
  // the building's space.
  double groundAt(double a, double depth) {
    final w = at(a, 0, depth);
    if (b.deck && q.side == 'front') return 0;
    final (wx, _, wz) = buildingToRoom(d, b, base, w.x, 0, w.z);
    return hasGround(d) ? groundHeight(d, wx, wz) - base : 0.0;
  }

  // Rubble: [rows] rows along the hole's span in front (out from the
  // wall) and [inRows] inside, on the room's floor.
  void rubble(
    Map<String, _BMesh> into,
    List<(double, double)> poly,
    int rows,
    int inRows,
    int s0,
  ) {
    var a0 = double.infinity, a1 = -double.infinity;
    for (final (a, _) in poly) {
      a0 = math.min(a0, a);
      a1 = math.max(a1, a);
    }
    final face = q.glass
        ? fin(into, 'glass', 0xFF8EA4B4)
        : fin(into, q.tile, q.colour);
    final inner = q.glass ? face : fin(into, core.$1, core.$2);
    var k = 0;
    for (var r = 0; r < rows + inRows; r++) {
      final inside = r >= rows;
      final depth = inside
          ? z0 + thick + 0.4 + (r - rows) * 0.5
          : -(0.4 + r * 0.5);
      for (var a = a0 + 0.3; a <= a1 - 0.25; a += 0.5) {
        final j = s0 + k++;
        if (_rnd(seed, 300 + j) < (q.glass ? 0.35 : 0.2)) continue;
        final g = inside ? (q.glass ? va : va) : groundAt(a, depth);
        final size = q.glass
            ? 0.12 + 0.14 * _rnd(seed, 320 + j)
            : 0.16 + 0.14 * _rnd(seed, 320 + j);
        lump(
          _rnd(seed, 340 + j) < 0.5 ? face : inner,
          a + (_rnd(seed, 360 + j) - 0.5) * 0.08,
          depth + (_rnd(seed, 380 + j) - 0.5) * 0.08,
          g,
          size,
          q.glass ? 0.012 : size * (0.45 + 0.4 * _rnd(seed, 400 + j)),
          size * (0.7 + 0.3 * _rnd(seed, 420 + j)),
          (_rnd(seed, 440 + j) - 0.5) * 0.8,
          q.glass ? 0 : (_rnd(seed, 460 + j) - 0.5) * 0.5,
        );
      }
    }
  }

  // ---------------------------------------------------------- states
  Map<String, _BMesh> state(String s) => out.states[s] = {};
  _BMesh faceM(Map<String, _BMesh> into) =>
      q.glass ? fin(into, 'glass', 0xFF46566C) : fin(into, q.tile, q.colour);
  _BMesh litM(String s) => out.lit[s] = _BMesh(1, tint: true);
  // (The pane lit: the shop behind it, as the building's other lit
  // windows show their rooms.)
  void litFace(String s, List<(double, double)>? poly) {
    final l = litM(s);
    l.colour = _litColours[seed % _litColours.length];
    // (No painted shop where the building's windows have looks.)
    l.uvAt = b.windows.looks.isNotEmpty
        ? (_) => _litPlainUv
        : _litMap(
            [at(ua, va, z0), at(ub, va, z0), at(ub, vb, z0), at(ua, vb, z0)],
            q.n,
            litRowShop,
            seed,
          );
    faceWith(l, poly, z0);
  }

  // Intact: the wall (or pane) as it was.
  {
    final m = state('intact');
    faceWith(faceM(m), null, z0);
    if (q.glass) litFace('intact', null);
  }
  // Cracked: a web of cracks out from where it was hit; a wall's face
  // dented in there, chips knocked out of it along the cracks.
  {
    final m = state('cracked');
    if (q.glass) {
      faceWith(faceM(m), null, z0);
      litFace('cracked', null);
      web(fin(m, 'cast', 0xFFE4ECF2), 0.016, 0.006);
    } else {
      final rim = [
        for (var i = 0; i < 16; i++)
          () {
            final t = i / 16 * math.pi * 2;
            final r = dentR * (0.92 + 0.08 * _rnd(seed, 40 + i));
            return (ic + math.cos(t) * r, iv + math.sin(t) * r);
          }(),
      ];
      final face = faceM(m);
      faceWith(face, rim, 0);
      // (The dent: rings in to its middle, each deeper.)
      Vector3 pt(double a, double v) => at(a, v, dentAt(a, v));
      const rings = 3;
      for (var k = 0; k < rings; k++) {
        final f0 = 1 - k / rings, f1 = 1 - (k + 1) / rings;
        for (var i = 0; i < rim.length; i++) {
          final (a0, v0) = rim[i];
          final (a1, v1) = rim[(i + 1) % rim.length];
          (double, double) lerp(double a, double v, double f) =>
              (ic + (a - ic) * f, iv + (v - iv) * f);
          final o0 = lerp(a0, v0, f0), o1 = lerp(a1, v1, f0);
          final i0 = lerp(a0, v0, f1), i1 = lerp(a1, v1, f1);
          final tri = [
            [pt(o0.$1, o0.$2), pt(o1.$1, o1.$2), pt(i1.$1, i1.$2)],
            if (k < rings - 1)
              [pt(o0.$1, o0.$2), pt(i1.$1, i1.$2), pt(i0.$1, i0.$2)],
          ];
          for (final t in tri) {
            final nn = (t[1] - t[0]).cross(t[2] - t[0]);
            if (nn.length2 < 1e-12) continue;
            nn.normalize();
            face.face(t, nn.dot(q.n) < 0 ? -nn : nn);
          }
        }
      }
      final along = web(fin(m, 'cast', 0xFF242222), 0.045, 0.006);
      // (Chips: the wall's core showing where bits fell off, round the
      // hit and along the cracks.)
      final c = fin(m, core.$1, core.$2);
      final spots = [
        (ic, iv, 0.16),
        // (Near the hit, where the cracks are widest.)
        for (final (i, (a, v)) in along.indexed)
          if ((a - ic) * (a - ic) + (v - iv) * (v - iv) < 0.5 &&
              _rnd(seed, 800 + i) < 0.55)
            (a, v, 0.06 + 0.07 * _rnd(seed, 820 + i)),
      ];
      // (Never one over another: each its own patch.)
      final kept = <(double, double, double)>[];
      for (final (a, v, r) in spots) {
        // (Not across the dent's rim: each lies on one slope.)
        final dr = math.sqrt((a - ic) * (a - ic) + (v - iv) * (v - iv));
        if (kept.isNotEmpty && (dr - dentR).abs() < r + 0.02) continue;
        if (kept.every(
          (k) =>
              math.sqrt((a - k.$1) * (a - k.$1) + (v - k.$2) * (v - k.$2)) >
              r + k.$3 + 0.03,
        )) {
          kept.add((a, v, r));
        }
      }
      for (final (j, (a, v, r)) in kept.indexed) {
        final poly = _jagged(seed + 60 + j, a, v, r, v - r, v + r, 10, 0.45);
        for (var i = 0; i < poly.length; i++) {
          final (a0, v0) = poly[i];
          final (a1, v1) = poly[(i + 1) % poly.length];
          c.face([
            at(a, v, dentAt(a, v) - 0.003),
            at(a0, v0, dentAt(a0, v0) - 0.003),
            at(a1, v1, dentAt(a1, v1) - 0.003),
          ], q.n);
        }
      }
    }
  }
  // Holed: a car-sized hole punched through, rubble in front and inside,
  // the dark room behind.
  {
    final m = state('holed');
    faceWith(faceM(m), hole, z0);
    if (q.glass) {
      litFace('holed', hole);
    } else {
      reveal(fin(m, core.$1, core.$2), hole, thick);
    }
    room(m, hole);
    rubble(m, hole, q.glass ? 2 : 2, q.glass ? 1 : 1, 0);
  }
  // Caved: all of it gone but jagged stubs at its sides and top, a heap
  // of rubble.
  {
    final m = state('caved');
    faceWith(faceM(m), cave, z0);
    if (!q.glass) reveal(fin(m, core.$1, core.$2), cave, thick);
    room(m, cave);
    rubble(m, cave, 3, 2, 1000);
  }

  // ---------------------------------------------------------- chunks
  // A grid of slabs over the bay (a shop window's panes in shards), each
  // its own model centred on itself; together the whole section. Those
  // in the hole fly when it is holed, the rest (bar the stubs) when it
  // caves in.
  final cols = math.max(2, (bw / (q.glass ? 0.7 : 0.8)).round());
  final rowsN = math.max(2, (bh / (q.glass ? 0.7 : 0.8)).round());
  final t = q.glass ? 0.012 : thick;
  var mass = 0.0;
  final pieces = <BreakPiece>[];
  for (var r = 0; r < rowsN; r++) {
    for (var c = 0; c < cols; c++) {
      final a0 = ua + bw * c / cols, a1 = ua + bw * (c + 1) / cols;
      final v0 = va + bh * r / rowsN, v1 = va + bh * (r + 1) / rowsN;
      final am = (a0 + a1) / 2, vm = (v0 + v1) / 2;
      final goneIn = _inPoly(hole, am, vm)
          ? const ['holed', 'caved']
          : _inPoly(cave, am, vm)
          ? const ['caved']
          : const <String>[];
      final into = <String, _BMesh>{};
      final f = faceM(into);
      final back = q.glass ? f : fin(into, core.$1, core.$2);
      final za = q.glass ? z0 - t / 2 : 0.0, zb = q.glass ? z0 + t / 2 : t;
      f.face([
        at(a0, v0, za),
        at(a1, v0, za),
        at(a1, v1, za),
        at(a0, v1, za),
      ], q.n);
      back.face([
        at(a0, v0, zb),
        at(a0, v1, zb),
        at(a1, v1, zb),
        at(a1, v0, zb),
      ], -q.n);
      back.face([
        at(a0, v1, za),
        at(a1, v1, za),
        at(a1, v1, zb),
        at(a0, v1, zb),
      ], up);
      back.face([
        at(a0, v0, za),
        at(a0, v0, zb),
        at(a1, v0, zb),
        at(a1, v0, za),
      ], -up);
      back.face([
        at(a0, v0, za),
        at(a0, v1, za),
        at(a0, v1, zb),
        at(a0, v0, zb),
      ], -q.u);
      back.face([
        at(a1, v0, za),
        at(a1, v0, zb),
        at(a1, v1, zb),
        at(a1, v1, za),
      ], q.u);
      final centre = at(am, vm, (za + zb) / 2);
      final m = (a1 - a0) * (v1 - v0) * t * density;
      mass += m;
      final node = '${name}_chunk_${r * cols + c}';
      for (final e in into.entries) {
        e.value._shift(centre);
        out.chunks.add((e.value, e.key, node));
      }
      pieces.add(
        BreakPiece(
          q.glass ? 'glassShard' : 'wallChunk',
          (centre.x, centre.y, centre.z),
          (m * 10).round() / 10,
          goneIn: goneIn,
          centre: (centre.x, centre.y, centre.z),
          node: node,
        ),
      );
    }
  }
  final stages = [
    BreakStage('cracked', s1, const ['intact']),
    BreakStage('holed', s2, const ['intact', 'cracked']),
    BreakStage('caved', s3, const ['intact', 'cracked', 'holed']),
  ];
  out.tag = BreakTag(
    'smashes',
    speed: s1,
    stages: stages,
    pieces: pieces,
    mass: (mass * 10).round() / 10,
  );
  double r4(double v) => (v * 1e4).round() / 1e4;
  out.info = {
    'side': q.side,
    'material': kind,
    'finish': q.glass ? 'glass' : q.tile,
    'glass': q.glass,
    // (Its bay along the wall and up from the ground floor, metres.)
    'bay': [r4(ua), r4(va), r4(ub), r4(vb)],
    // (Its wall's frame in its building's space: the foot of the wall's
    // start, along the wall, out of it. The bay is along x up.)
    'origin': [r4(q.o.x), r4(q.o.y), r4(q.o.z)],
    'along': [r4(q.u.x), r4(q.u.y), r4(q.u.z)],
    'out': [r4(q.n.x), r4(q.n.y), r4(q.n.z)],
    // (The hole punched through, wide by high: what fits through it.)
    'hole': [r4(holeHw * 2), r4(holeTop - holeFloor)],
    'states': wallBreakStates,
    'state': 'intact',
    // (Behind a hole: a dark room, not the building's rooms (those are
    // their own designs, joined by its doors).)
    'behind': 'dark room',
    // (The rooms made for it (its doors lead to them): a game can stand
    // one behind the hole in place of the dark room.)
    if (b.rooms.isNotEmpty) 'insideRooms': {...b.rooms.values}.toList(),
  };
  return out;
}

/// [bb]'s section as a part named [name]: a node for each state, its
/// chunks under a hidden node, its data on it.
RoomPart _breachPart(String name, _BreachBuild bb, bool lit) {
  List<RoomPart> meshParts(String prefix, Map<String, _BMesh> ms) => [
    for (final e in ms.entries)
      if (!e.value.isEmpty)
        RoomPart(
          '${prefix}_${e.key.replaceAll(':', '_')}',
          mesh: e.value.build(),
          material: e.key,
          extras: {
            // (A shop window's pane: dark when its lit twin shows.)
            if (e.key == buildingMaterial('glass', 0xFF46566C)) ...{
              'state': 'lit',
              'litWhen': false,
              if (lit) 'visible': false,
            },
          },
        ),
  ];
  return RoomPart(
    name,
    children: [
      for (final s in wallBreakStates)
        RoomPart(
          '${name}_state_$s',
          children: [
            ...meshParts('${name}_$s', bb.states[s] ?? const {}),
            if (bb.lit[s] case final l? when !l.isEmpty)
              RoomPart(
                '${name}_${s}_lit',
                mesh: l.build(),
                material: litWindowsMaterial,
                extras: {
                  'state': 'lit',
                  'litWhen': true,
                  if (!lit) 'visible': false,
                },
              ),
          ],
          extras: {
            'shownIn': [s],
            if (s != 'intact') 'visible': false,
          },
        ),
      RoomPart(
        '${name}_chunks',
        children: [
          for (final (i, p) in bb.tag.pieces.indexed)
            RoomPart(
              p.node!,
              position: Vector3(p.at.$1, p.at.$2, p.at.$3),
              children: [
                for (final (m, mat, _) in bb.chunks.where(
                  (c) => c.$3 == p.node,
                ))
                  RoomPart(
                    '${p.node}_${mat.replaceAll(':', '_')}',
                    mesh: m.build(),
                    material: mat,
                  ),
              ],
              extras: {'chunk': i, 'mass': p.mass, 'goneIn': p.goneIn},
            ),
        ],
        // (Not in the scene: a game shows them when it breaks.)
        extras: const {'visible': false, 'chunks': true},
      ),
    ],
    extras: {'breakWall': bb.info, 'breaks': bb.tag.toJson()},
  );
}
