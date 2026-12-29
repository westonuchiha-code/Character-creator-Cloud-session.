part of 'build.dart';

// An indoor room's dressed walls ([WallTrim]): the wall that differs from
// the others, the lower band in a second finish with its rail, a skirting
// along the floor (and along a deck's) and a cornice under the ceiling,
// mitred round every corner and broken at the doors, windows, decks and
// stairs in their way. A room with none of it is built as it always was
// (build.dart).

const _paintTex = 'worn';

/// The finish of the walls on [side] of [d].
RoomFinish wallFinishOf(RoomDesign d, RoomWall side) => roomFinish(
  d.trim.wall == side && d.trim.wallFinish != null
      ? d.trim.wallFinish!
      : d.walls,
  FinishUse.walls,
);

/// The insides of a run of wall on [side], [m] in wall space (its foot at
/// 0), named [name]: one part in the walls' finish, or its own; with a
/// lower band, that part too. [shape]: how the finished meshes follow the
/// wall ([faces]: each as it was and as it became).
List<RoomPart> _wallInsides(
  RoomDesign d,
  RoomWall side,
  String name,
  Mesh m,
  Mesh Function(Mesh) shape, [
  List<(Mesh, Mesh)>? faces,
]) {
  Mesh shaped(Mesh m) {
    final s = shape(m);
    faces?.add((m, s));
    return s;
  }

  final t = d.trim;
  final own = t.wall == side ? t.wallFinish : null;
  final material = own == null ? 'walls' : ledgeMaterial(own);
  final band = t.band;
  if (band == null) {
    return [RoomPart(name, mesh: shaped(m), material: material)];
  }
  final (low, high) = _cutLevel(
    m,
    t.bandHeight,
    wallFinishOf(d, side).metres / roomFinish(band, FinishUse.walls).metres,
  );
  return [
    if (high.indices.isNotEmpty)
      RoomPart(name, mesh: shaped(high), material: material),
    if (low.indices.isNotEmpty)
      RoomPart(
        '${name}_band',
        mesh: shaped(low),
        material: ledgeMaterial(band),
      ),
  ];
}

/// [m] cut in two along the level line [y]: what is under it (its
/// pictures' size changed by [k], measured from the floor) and what is
/// over it. Both halves have the very same points along the cut.
(Mesh, Mesh) _cutLevel(Mesh m, double y, double k) {
  final low = MeshBuilder(), high = MeshBuilder();
  final p = m.positions, n = m.normals, t = m.uvs;
  List<double> at(int i) => [
    p[i * 3],
    p[i * 3 + 1],
    p[i * 3 + 2],
    n[i * 3],
    n[i * 3 + 1],
    n[i * 3 + 2],
    t[i * 2],
    t[i * 2 + 1],
  ];
  final kept = {low: <int, int>{}, high: <int, int>{}};
  final cuts = {low: <(int, int), int>{}, high: <(int, int), int>{}};
  int put(MeshBuilder b, List<double> v) => b.vertex(
    v[0],
    v[1],
    v[2],
    v[3],
    v[4],
    v[5],
    b == low ? v[6] * k : v[6],
    b == low ? 1 - (1 - v[7]) * k : v[7],
  );
  for (var i = 0; i < m.indices.length; i += 3) {
    final tri = [m.indices[i], m.indices[i + 1], m.indices[i + 2]];
    for (final (b, sign) in [(low, -1.0), (high, 1.0)]) {
      double over(int v) {
        final o = (p[v * 3 + 1] - y) * sign;
        return o.abs() < 1e-5 ? 0 : o;
      }

      if (tri.every((v) => over(v) <= 0)) continue;
      final out = <int>[];
      for (var e = 0; e < 3; e++) {
        final a = tri[e], c = tri[(e + 1) % 3];
        final oa = over(a), oc = over(c);
        if (oa >= 0) out.add(kept[b]![a] ??= put(b, at(a)));
        if (oa * oc < 0) {
          final edge = a < c ? (a, c) : (c, a);
          out.add(
            cuts[b]![edge] ??= () {
              final v = at(edge.$1), w = at(edge.$2);
              final f = (y - v[1]) / (w[1] - v[1]);
              final q = [for (var j = 0; j < 8; j++) v[j] + (w[j] - v[j]) * f];
              q[1] = y;
              return put(b, q);
            }(),
          );
        }
      }
      for (var j = 1; j + 1 < out.length; j++) {
        b.triangle(out[0], out[j], out[j + 1]);
      }
    }
  }
  return (low.build(), high.build());
}

/// How a moulding follows a rough or broken wall: each of its points
/// moved as the wall's own face is under it ([faces]: its insides, flat
/// and as they are), so it lies on the stones and not on the line they
/// were made from.
Mesh Function(Mesh) _onFaces(List<(Mesh, Mesh)> faces) {
  final near = <int, List<(Mesh, Mesh, int)>>{};
  var u0 = double.infinity, u1 = -double.infinity, top = 0.0;
  for (final (m, s) in faces) {
    for (var t = 0; t < m.indices.length; t += 3) {
      var a = double.infinity, b = -double.infinity;
      for (var k = 0; k < 3; k++) {
        final i = m.indices[t + k] * 3;
        a = math.min(a, m.positions[i]);
        b = math.max(b, m.positions[i]);
        top = math.max(top, m.positions[i + 1]);
      }
      u0 = math.min(u0, a);
      u1 = math.max(u1, b);
      for (var k = (a * 2).floor(); k <= (b * 2).floor(); k++) {
        (near[k] ??= []).add((m, s, t));
      }
    }
  }
  Vector3 moved(double u, double y) {
    u = u.clamp(u0 + 1e-5, u1 - 1e-5);
    y = y.clamp(1e-5, top - 1e-5);
    var best = double.infinity;
    var out = Vector3.zero();
    for (final (m, s, t)
        in near[(u * 2).floor()] ?? const <(Mesh, Mesh, int)>[]) {
      Vector3 p(Mesh g, int k) => _v3(g.positions, g.indices[t + k]);
      final a = p(m, 0), b = p(m, 1), c = p(m, 2);
      final den = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y);
      if (den.abs() < 1e-12) continue;
      final f = ((b.y - c.y) * (u - c.x) + (c.x - b.x) * (y - c.y)) / den;
      final g = ((c.y - a.y) * (u - c.x) + (a.x - c.x) * (y - c.y)) / den;
      final h = 1 - f - g;
      // (How far outside it: the nearest one, by a hole's edge.)
      final off = -math.min(0.0, math.min(f, math.min(g, h)));
      if (off >= best) continue;
      best = off;
      out =
          (p(s, 0) - a) * f.clamp(0.0, 1.0) +
          (p(s, 1) - b) * g.clamp(0.0, 1.0) +
          (p(s, 2) - c) * h.clamp(0.0, 1.0);
      if (off <= 1e-9) break;
    }
    return out;
  }

  return (m) {
    final p = Float32List.fromList(m.positions);
    for (var i = 0; i + 2 < p.length; i += 3) {
      final o = moved(p[i], p[i + 1]);
      p[i] += o.x;
      p[i + 1] += o.y;
      // (A little prouder: over the ridges between its points.)
      p[i + 2] += o.z + (p[i + 2] > 1e-6 ? 0.015 : 0);
    }
    return _faceted(p, m);
  };
}

/// The face of a moulding: (out from the wall, height) from its foot up.
typedef _Profile = List<(double, double)>;

_Profile _skirtingProfile(String style) => switch (style) {
  'tall' => const [
    (0.036, 0),
    (0.036, 0.15),
    (0.022, 0.18),
    (0.022, 0.25),
    (0.0, 0.272),
  ],
  'stone' => const [(0.05, 0), (0.05, 0.26), (0.0, 0.31)],
  _ => const [(0.022, 0), (0.022, 0.1), (0.0, 0.122)],
};

/// (Heights under its top.)
_Profile _corniceProfile(String style) => switch (style) {
  'cove' => const [
    (0.0, -0.17),
    (0.022, -0.17),
    (0.03, -0.13),
    (0.06, -0.07),
    (0.115, -0.035),
    (0.115, 0.0),
  ],
  'blocks' => const [
    (0.0, -0.24),
    (0.025, -0.24),
    (0.025, -0.1),
    (0.12, -0.1),
    (0.12, 0.0),
  ],
  _ => const [
    (0.0, -0.23),
    (0.03, -0.23),
    (0.03, -0.15),
    (0.07, -0.15),
    (0.07, -0.07),
    (0.115, -0.07),
    (0.115, 0.0),
  ],
};

const _railProfile = [
  (0.0, -0.045),
  (0.02, -0.045),
  (0.03, 0.0),
  (0.02, 0.03),
  (0.0, 0.03),
];

/// How far out from the wall and how high (bottom, top over its foot)
/// each type of wall thing reaches.
final _wallThings = <String, (double, double, double)>{};

(double, double, double) _wallThingOf(RoomObjectType t) =>
    _wallThings[t.id] ??= () {
      var out = 0.0, y0 = 99.0, y1 = 0.0;
      for (final p in t.shape().parts) {
        for (var i = 0; i + 2 < p.mesh.positions.length; i += 3) {
          final v = p.transform.transformed3(_v3(p.mesh.positions, i ~/ 3));
          out = math.max(out, v.z);
          y0 = math.min(y0, v.y);
          y1 = math.max(y1, v.y);
        }
      }
      return (out, y0, y1);
    }();

/// The skirting, rail and cornice of [run] ([f]: its frame), in wall
/// space; [shape]: how they follow the wall.
List<RoomPart> _wallMouldings(
  RoomDesign d,
  WallRun run,
  ({Vector3 at, double turn, double len, double Function(int) u}) f,
  Mesh Function(Mesh) shape,
) {
  final t = d.trim;
  if (!t.moulded || d.outdoor) return const [];
  final alongX = run.side.alongX;
  final cells = [
    for (var a = run.from; a < run.to; a++) (a, run.insideCell(a)),
  ];
  (double, double) cellSpan(int a, [int n = 1]) {
    final p = f.u(a), q = f.u(a + n);
    return (math.min(p, q), math.max(p, q));
  }

  // What is in the way of a moulding between [y0] and [y1].
  List<(double, double)> inTheWay(double y0, double y1, {bool rail = false}) {
    final out = <(double, double)>[];
    for (final o in d.openings) {
      if (o.wall != run.side || d.runOf(o) != run) continue;
      final g = _holeOf(d, o);
      if (g == null || g.y0 > y1 + 0.06 || g.y1 < y0 - 0.06) continue;
      final (a, b) = cellSpan(o.at, o.width);
      final m = o.style == null ? 0.05 : 0.0;
      out.add((a - m, b + m));
    }
    for (final (a, (x, z)) in cells) {
      final k = d.deckAt(x, z);
      if (k != null &&
          y0 < k.height - 1e-6 &&
          (k.solid || y1 > k.height - RoomDeck.slab)) {
        out.add(cellSpan(a));
      }
      for (final e in d.decks) {
        for (final s in e.stairs) {
          if (!s.cells(e).contains((x, z))) continue;
          final l = e.edgeLine(s.side);
          final at = s.side.alongX ? z : x;
          final from = at >= l ? at - l : l - 1 - at;
          final rise = s.riseOf(e);
          final top = s.base + rise * (1 - from / s.length(rise));
          // (Down on a lower deck: under that, the way is clear.)
          if (y0 < top - 1e-6 && y1 > s.base - 1e-6) out.add(cellSpan(a));
        }
      }
      // (Over a pit there is no floor for a skirting to stand on.)
      if (y0 < 0.01 && d.pits.isNotEmpty && d.pitAt(x, z) != null) {
        out.add(cellSpan(a));
      }
    }
    // (A poster or a painting hangs flat: nothing runs over it.)
    for (final o in rail ? d.objects : const <PlacedObject>[]) {
      final ty = roomObjectType(o.type);
      if (ty == null || ty.mount != RoomMount.wall) continue;
      if (wallRunOfObject(d, o) != run) continue;
      final (deep, b0, b1) = _wallThingOf(ty);
      final foot = standHeight(d, o);
      if (deep > 0.06 || foot + b0 > y1 || foot + b1 < y0) continue;
      final (w, dd) = ty.footprint(o.turn);
      out.add(cellSpan(alongX ? o.x : o.z, alongX ? w : dd));
    }
    return out;
  }

  // The free stretches of [from] to [to] past [blocked].
  List<(double, double)> free(
    double from,
    double to,
    List<(double, double)> blocked,
  ) {
    final out = <(double, double)>[];
    var u = from;
    for (final (a, b) in blocked..sort((p, q) => p.$1.compareTo(q.$1))) {
      if (a > u + 0.02) out.add((u, math.min(a, to)));
      u = math.max(u, b);
    }
    if (to > u + 0.02) out.add((u, to));
    return [
      for (final (a, b) in out)
        if (b - a > 0.02) (a, b),
    ];
  }

  final len = f.len;
  final runs = d.wallRuns;
  final next = runs.firstWhere((r) {
    final g = _wallFrame(d, r);
    final ex = f.at.x + math.cos(f.turn) * len;
    final ez = f.at.z - math.sin(f.turn) * len;
    return r.side.alongX != alongX &&
        (g.at.x - ex).abs() < 1e-3 &&
        (g.at.z - ez).abs() < 1e-3;
  }, orElse: () => run);
  // (At a corner of the room: in by its depth; round one that stands out
  // into it: on by its depth. A wall's body turns out ([convexStart])
  // where the room's corner turns in.)
  final startBy = run.convexStart(d) ? 1.0 : -1.0;
  final endBy = identical(next, run) || next.convexStart(d) ? -1.0 : 1.0;
  final step = d.rough || d.crumbled ? 0.125 : meshGrain(d);
  final trim = _Trim();
  final stone = t.colour ?? wallTrimColour;

  void mould(
    _Profile line,
    double foot,
    double a,
    double b,
    String tex, {
    bool blocks = false,
    bool capped = false,
  }) {
    final startCorner = a < 1e-6, endCorner = b > len - 1e-6;
    // (Blocks of stone, a shade apart; on rock, each in short pieces that
    // follow it.)
    final stones = math.max(1, ((b - a) / 0.6).ceil());
    final per = blocks ? math.max(1, ((b - a) / stones / step).ceil()) : 1;
    final n = blocks ? stones * per : math.max(1, ((b - a) / step).ceil());
    double u(int i, double w) =>
        a +
        (b - a) * i / n +
        (i == 0 && startCorner ? w * startBy : 0) +
        (i == n && endCorner ? w * endBy : 0);
    for (var i = 0; i < n; i++) {
      final c = blocks
          ? shade(stone, const [1.0, 0.9, 1.06][i ~/ per % 3])
          : stone;
      final m = trim.of(c, tex);
      for (var j = 0; j + 1 < line.length; j++) {
        final (w0, y0) = line[j];
        final (w1, y1) = line[j + 1];
        trim.quad(
          m,
          Vector3(u(i, w0), foot + y0, w0),
          Vector3(u(i + 1, w0), foot + y0, w0),
          Vector3(u(i + 1, w1), foot + y1, w1),
          Vector3(u(i, w1), foot + y1, w1),
          Vector3(0, w0 - w1, y1 - y0),
        );
      }
      // (Its top, where the ceiling does not close it.)
      if (capped) {
        final (w, y) = line.last;
        trim.quad(
          m,
          Vector3(u(i, 0), foot + y, 0),
          Vector3(u(i + 1, 0), foot + y, 0),
          Vector3(u(i + 1, w), foot + y, w),
          Vector3(u(i, w), foot + y, w),
          Vector3(0, 1, 0),
        );
      }
    }
    // Its ends, where it stops short of a corner.
    for (final (at, sign, corner) in [
      (a, -1.0, startCorner),
      (b, 1.0, endCorner),
    ]) {
      if (corner) continue;
      for (var j = 0; j + 1 < line.length; j++) {
        final (w0, y0) = line[j];
        final (w1, y1) = line[j + 1];
        if ((y1 - y0).abs() < 1e-9) continue;
        trim.quad(
          trim.of(shade(stone, 0.92), tex),
          Vector3(at, foot + y0, 0),
          Vector3(at, foot + y0, w0),
          Vector3(at, foot + y1, w1),
          Vector3(at, foot + y1, 0),
          Vector3(sign, 0, 0),
        );
      }
    }
  }

  if (t.skirting case final style?) {
    final line = _skirtingProfile(style);
    final tall = line.last.$2;
    final tex = style == 'stone' ? _trimTex : _paintTex;
    for (final (a, b) in free(0, len, inTheWay(0, tall))) {
      mould(line, 0, a, b, tex, blocks: style == 'stone');
    }
    // (Along a deck's floor too.)
    for (final k in d.decks) {
      if (k.height + tall > d.wallHeight) continue;
      final on = [
        for (final (a, (x, z)) in cells)
          if (d.deckAt(x, z)?.id != k.id) cellSpan(a),
      ];
      if (on.length == cells.length) continue;
      final way = inTheWay(k.height, k.height + tall);
      for (final (a, b) in free(0, len, [...on, ...way])) {
        mould(line, k.height, a, b, tex, blocks: style == 'stone');
      }
    }
  }
  if (t.band != null && t.rail) {
    final y = t.bandHeight;
    final way = inTheWay(
      y + _railProfile.first.$2,
      y + _railProfile.last.$2,
      rail: true,
    );
    for (final (a, b) in free(0, len, way)) {
      mould(_railProfile, y, a, b, _paintTex);
    }
  }
  if (t.cornice case final style? when !d.crumbled) {
    final line = _corniceProfile(style);
    final (_, rise) = vaultRise(d);
    // (Under an arched ceiling: where the arch springs, all round; a
    // yard's: round the top of its walls.)
    final top = d.height - rise;
    final tex = style == 'cove' ? _paintTex : _trimTex;
    final way = inTheWay(top + line.first.$2, top, rail: true);
    for (final (a, b) in free(0, len, way)) {
      mould(line, top, a, b, tex, capped: rise > 0 || d.openSky);
      if (style != 'blocks') continue;
      // (Its row of blocks, clear of the corners.)
      final from = a < 1e-6 ? 0.2 : a + 0.04;
      final to = b > len - 1e-6 ? len - 0.2 : b - 0.04;
      final n = ((to - from) / 0.24).floor();
      for (var i = 0; i < n; i++) {
        final m = from + (to - from) * (i + 0.5) / n;
        trim.box(
          trim.of(shade(stone, 1.06), tex),
          m,
          0.0575,
          top - 0.185,
          top - 0.1,
          0.11,
          0.065,
        );
      }
    }
  }
  return trim.parts('${run.name}_trim', shape);
}
