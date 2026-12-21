part of 'build.dart';

// Snow lying on an outdoor area ([RoomDesign.snow]; master list step 10c,
// the snowy mountain town, from the owner's 19 snow photos: thick white
// caps on roofs, ledges, rock tops and pine boughs, icicles along the
// eaves). One pass over the built area, so everything made gets it,
// whatever it is and whenever it was made:
//
// * Every part's faces that look up (up to 70 degrees off level) and
//   are open to the sky get a cap of snow over them: the faces lifted
//   by the snow's depth, rounded over at their edges and hanging a
//   little past them, as a child part of their own (`<part>_snow`,
//   material `tex:snow`, extras `snow: true`), so it moves, hides and
//   exports with the thing it lies on. What is open to the sky comes
//   from a height map of everything in the area seen from above: a
//   bench under a bus shelter, a sill under an awning, a floor inside
//   a building and the lower boughs right under the upper ones stay
//   bare. Faces that are partly covered are cut finer, so the snow ends
//   about where the cover does.
// * A cap is as deep as the snow, but never deeper than its face is
//   wide (a rail gets a thin line, a roof the full depth).
// * Along the buildings' eaves, over open air and high enough to walk
//   under, icicles hang from the snow's edge (`<part>_icicles`,
//   material `tex:ice`).
// * Ground turns wintry where it is made (_groundOr, snow_ground.dart);
//   here the walls of the buildings frost in their joints and the road
//   paint goes under slush (_snowTextures).

/// The snow caps' and the icicles' materials (their pictures:
/// snow_ground.dart's snowCapPixels and icePixels, in roomTextures).
const snowCapMaterial = 'tex:snow', icicleMaterial = 'tex:ice';

/// Metres a repeat of the snow caps' picture.
const snowCapMetres = 1.6;

/// How deep the snow lies on things at [level] (0..1): 6 cm for a
/// dusting, 22 cm when deep.
double snowDepthFor(double level) => 0.05 + 0.17 * level.clamp(0.0, 1.0);

/// How far off level (its normal's up part) a face may lean and still
/// hold snow: 0.55 (about 57 degrees off level: a steep roof's still
/// does, a rock's and a bush's sides do not, so they keep their colour
/// under a white top); needles hold it steeper still (0.25, about 75
/// degrees: a pine's steep boughs and its tip white, as the photos have
/// them).
const snowHoldsUp = 0.55, snowHoldsUpNeedles = 0.25;

/// The deepest snow on a thing, against its size: a flower or a shell
/// takes a thin coat, not a lump as big as itself.
const snowDepthOfSize = 0.12;

/// How steep a face of [material] holds snow ([snowHoldsUp]).
double snowHoldsOn(String material) =>
    material.contains('needle') ? snowHoldsUpNeedles : snowHoldsUp;

/// The area seen from above: the highest point of anything over each
/// little square.
class _SnowSky {
  _SnowSky(this.x0, this.z0, this.cell, this.nx, this.nz)
    : top = Float32List(nx * nz)..fillRange(0, nx * nz, -1e9);
  final double x0, z0, cell;
  final int nx, nz;
  final Float32List top;

  double at(double x, double z) {
    final i = ((x - x0) / cell).floor(), j = ((z - z0) / cell).floor();
    if (i < 0 || j < 0 || i >= nx || j >= nz) return -1e9;
    return top[j * nx + i];
  }

  void put(double x, double z, double y) {
    final i = ((x - x0) / cell).floor(), j = ((z - z0) / cell).floor();
    if (i < 0 || j < 0 || i >= nx || j >= nz) return;
    final k = j * nx + i;
    if (y > top[k]) top[k] = y;
  }

  /// Triangle ([ax], [ay], [az]) .. ([cx], [cy], [cz]) laid in: its
  /// edges (so a thin or an upright one counts) and the squares whose
  /// middles it covers.
  void triangle(
    double ax,
    double ay,
    double az,
    double bx,
    double by,
    double bz,
    double cx,
    double cy,
    double cz,
  ) {
    void edge(
      double px,
      double py,
      double pz,
      double qx,
      double qy,
      double qz,
    ) {
      final len = math.sqrt((qx - px) * (qx - px) + (qz - pz) * (qz - pz));
      final n = math.max(1, (len / (cell * 0.5)).ceil());
      for (var s = 0; s <= n; s++) {
        final t = s / n;
        put(px + (qx - px) * t, pz + (qz - pz) * t, py + (qy - py) * t);
      }
    }

    edge(ax, ay, az, bx, by, bz);
    edge(bx, by, bz, cx, cy, cz);
    edge(cx, cy, cz, ax, ay, az);
    final det = (bx - ax) * (cz - az) - (cx - ax) * (bz - az);
    if (det.abs() < 1e-9) return;
    final i0 = math.max(
      0,
      ((math.min(ax, math.min(bx, cx)) - x0) / cell).floor(),
    );
    final i1 = math.min(
      nx - 1,
      ((math.max(ax, math.max(bx, cx)) - x0) / cell).floor(),
    );
    final j0 = math.max(
      0,
      ((math.min(az, math.min(bz, cz)) - z0) / cell).floor(),
    );
    final j1 = math.min(
      nz - 1,
      ((math.max(az, math.max(bz, cz)) - z0) / cell).floor(),
    );
    for (var j = j0; j <= j1; j++) {
      final z = z0 + (j + 0.5) * cell;
      for (var i = i0; i <= i1; i++) {
        final x = x0 + (i + 0.5) * cell;
        final u = ((x - ax) * (cz - az) - (cx - ax) * (z - az)) / det;
        final v = ((bx - ax) * (z - az) - (x - ax) * (bz - az)) / det;
        if (u < -1e-6 || v < -1e-6 || u + v > 1 + 1e-6) continue;
        final y = ay + (by - ay) * u + (cy - ay) * v;
        final k = j * nx + i;
        if (y > top[k]) top[k] = y;
      }
    }
  }
}

/// Whether a part drawn in [material] takes snow: not the ground (it is
/// snowed in its own picture), water, glass, a light's glow or snow
/// itself.
bool _takesSnow(String material) =>
    !(material == 'floor' ||
        material == 'glow' ||
        material == 'dim' ||
        material == 'glass' ||
        material == 'clear' ||
        material == 'backdrop' ||
        material == snowCapMaterial ||
        material == icicleMaterial ||
        material.startsWith('ground:') ||
        material.startsWith('terrain:') ||
        material.startsWith('water:') ||
        material.startsWith('street:') ||
        material.startsWith('landform:') ||
        material.startsWith('glow:') ||
        material.startsWith('dim:') ||
        material.startsWith('building:glass'));

/// Lays [d]'s snow over everything under [root] (see the top of this
/// file).
void _snowCover(RoomDesign d, RoomPart root) {
  final level = d.snow.clamp(0.0, 1.0);
  final depth = snowDepthFor(level);
  // Every part with its place in the area, whether it shows, and whether
  // it is (in) a building.
  final all = <(RoomPart, Matrix4, bool, bool)>[];
  void walk(RoomPart p, Matrix4 parent, bool shown, bool building) {
    final m = parent.multiplied(
      Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
    );
    final s = shown && p.visible;
    final b = building || p.name.startsWith('building_');
    all.add((p, m, s, b));
    for (final c in p.children) {
      walk(c, m, s, b);
    }
  }

  walk(root, Matrix4.identity(), true, false);

  // The area from above: everything that shows, but the ground.
  final span = math.max(d.widthM, d.depthM);
  final cell = math.max(0.1, span / 900);
  final x0 = -d.widthM / 2 - 3, z0 = -d.depthM / 2 - 3;
  final sky = _SnowSky(
    x0,
    z0,
    cell,
    ((d.widthM + 6) / cell).ceil(),
    ((d.depthM + 6) / cell).ceil(),
  );
  for (final (p, m, shown, _) in all) {
    final mesh = p.mesh;
    if (!shown || mesh == null || p.layer < 0) continue;
    if (p.material == 'backdrop') continue;
    final w = _worldPositions(mesh, m);
    final ix = mesh.indices;
    for (var t = 0; t + 2 < ix.length; t += 3) {
      final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
      sky.triangle(
        w[a],
        w[a + 1],
        w[a + 2],
        w[b],
        w[b + 1],
        w[b + 2],
        w[c],
        w[c + 1],
        w[c + 2],
      );
    }
  }

  for (final (p, m, _, building) in all) {
    final mesh = p.mesh;
    if (mesh == null || p.layer < 0 || !_takesSnow(p.material)) continue;
    if (p.extras['glow'] == true) continue;
    final (cap, icicles) = _snowCap(
      mesh,
      m,
      sky,
      depth,
      level,
      icicles: building ? (x, z) => groundHeight(d, x, z) : null,
      seed: p.name.hashCode,
      holds: snowHoldsOn(p.material),
    );
    if (cap != null) {
      p.children.add(
        RoomPart(
          '${p.name}_snow',
          mesh: cap,
          material: snowCapMaterial,
          extras: const {'snow': true},
        ),
      );
    }
    if (icicles != null) {
      p.children.add(
        RoomPart(
          '${p.name}_icicles',
          mesh: icicles,
          material: icicleMaterial,
          extras: const {'snow': 'icicles'},
        ),
      );
    }
  }
}

/// [mesh]'s corners moved by [m] (x, y, z each).
Float32List _worldPositions(Mesh mesh, Matrix4 m) {
  final p = mesh.positions;
  final out = Float32List(p.length);
  final s = m.storage;
  for (var i = 0; i < p.length; i += 3) {
    final x = p[i], y = p[i + 1], z = p[i + 2];
    out[i] = s[0] * x + s[4] * y + s[8] * z + s[12];
    out[i + 1] = s[1] * x + s[5] * y + s[9] * z + s[13];
    out[i + 2] = s[2] * x + s[6] * y + s[10] * z + s[14];
  }
  return out;
}

/// One snow face being worked out: its corners (welded), the way it
/// faces (its part's own space), how much of it is open to the sky.
class _SnowTri {
  _SnowTri(this.a, this.b, this.c, this.n);
  final int a, b, c;
  final Vector3 n;
  double open = -1;
}

int _edgeKey(int a, int b) => a < b ? a * 0x100000 + b : b * 0x100000 + a;

/// The snow on [mesh] (placed by [world]) and, when [icicles] gives the
/// ground's height (a building's part), its icicles; [sky] says what is
/// open to the sky; the snow is [depth] deep ([level] 0..1).
(Mesh?, Mesh?) _snowCap(
  Mesh mesh,
  Matrix4 world,
  _SnowSky sky,
  double depth,
  double level, {
  double Function(double x, double z)? icicles,
  int seed = 0,
  double holds = snowHoldsUp,
}) {
  // (No deeper than the thing is big.)
  final bounds = mesh.bounds;
  depth = math.min(
    depth,
    snowDepthOfSize *
        math.max(
          bounds[3] - bounds[0],
          math.max(bounds[4] - bounds[1], bounds[5] - bounds[2]),
        ),
  );
  final rot = world.getRotation();
  final up = rot.transposed().transformed(Vector3(0, 1, 0))..normalize();
  final pos = mesh.positions, nor = mesh.normals, ix = mesh.indices;

  // The faces that look up, their corners welded (a mesh's faces each
  // have corners of their own).
  final verts = <Vector3>[];
  final weld = <(int, int, int), int>{};
  int welded(int i) {
    final x = pos[i * 3], y = pos[i * 3 + 1], z = pos[i * 3 + 2];
    final key = ((x * 2000).round(), (y * 2000).round(), (z * 2000).round());
    return weld[key] ??= () {
      verts.add(Vector3(x, y, z));
      return verts.length - 1;
    }();
  }

  var tris = <_SnowTri>[];
  for (var t = 0; t + 2 < ix.length; t += 3) {
    final i0 = ix[t], i1 = ix[t + 1], i2 = ix[t + 2];
    final pa = Vector3(pos[i0 * 3], pos[i0 * 3 + 1], pos[i0 * 3 + 2]);
    final pb = Vector3(pos[i1 * 3], pos[i1 * 3 + 1], pos[i1 * 3 + 2]);
    final pc = Vector3(pos[i2 * 3], pos[i2 * 3 + 1], pos[i2 * 3 + 2]);
    final fn = (pb - pa).cross(pc - pa);
    final len = fn.length;
    if (len < 2e-6) continue;
    fn.scale(1 / len);
    // (Which way it faces: as its corners' normals say.)
    var flip = false;
    final avg = Vector3(
      nor[i0 * 3] + nor[i1 * 3] + nor[i2 * 3],
      nor[i0 * 3 + 1] + nor[i1 * 3 + 1] + nor[i2 * 3 + 1],
      nor[i0 * 3 + 2] + nor[i1 * 3 + 2] + nor[i2 * 3 + 2],
    );
    if (avg.length2 > 1e-9 && fn.dot(avg) < 0) {
      fn.negate();
      flip = true;
    }
    if (fn.dot(up) < holds) continue;
    final a = welded(i0);
    var b = welded(i1), c = welded(i2);
    if (a == b || b == c || a == c) continue;
    if (flip) (b, c) = (c, b);
    tris.add(_SnowTri(a, b, c, fn));
  }
  if (tris.isEmpty) return (null, null);

  // Where it is in the area.
  final worldOf = <int, Vector3>{};
  Vector3 w(int i) => worldOf[i] ??= world.transformed3(verts[i].clone());

  double openOf(_SnowTri t) {
    final wa = w(t.a), wb = w(t.b), wc = w(t.c);
    final wn = rot.transformed(t.n.clone());
    final ny = wn.y.clamp(0.05, 1.0);
    final lean = math.sqrt(math.max(0, 1 - ny * ny)) / ny;
    final eps = 0.025 + lean * sky.cell * 1.5;
    final longest = math.max(
      (wb - wa).length,
      math.max((wc - wb).length, (wa - wc).length),
    );
    final k = (longest / (sky.cell * 3)).ceil().clamp(1, 6);
    var open = 0, all = 0;
    for (var i = 0; i < k; i++) {
      for (var j = 0; j < k - i; j++) {
        final u = (i + 1 / 3) / k, v = (j + 1 / 3) / k;
        final px = wa.x + (wb.x - wa.x) * u + (wc.x - wa.x) * v;
        final py = wa.y + (wb.y - wa.y) * u + (wc.y - wa.y) * v;
        final pz = wa.z + (wb.z - wa.z) * u + (wc.z - wa.z) * v;
        all++;
        if (py >= sky.at(px, pz) - eps) open++;
      }
    }
    return open / all;
  }

  double edgeLen(int a, int b) => (verts[a] - verts[b]).length;

  // Faces partly under cover are cut finer (their sides halved, the
  // faces beside them following, so every corner still meets), a few
  // times, so the snow ends near where the cover does.
  for (var round = 0; round < 4; round++) {
    final split = <int>{};
    for (final t in tris) {
      if (t.open < 0) t.open = openOf(t);
      if (t.open <= 0 || t.open >= 1) continue;
      for (final (p, q) in [(t.a, t.b), (t.b, t.c), (t.c, t.a)]) {
        if (edgeLen(p, q) > 0.24) split.add(_edgeKey(p, q));
      }
    }
    if (split.isEmpty) break;
    final mids = <int, int>{};
    int mid(int p, int q) => mids[_edgeKey(p, q)] ??= () {
      verts.add((verts[p] + verts[q])..scale(0.5));
      return verts.length - 1;
    }();
    final next = <_SnowTri>[];
    for (final t in tris) {
      var (a, b, c) = (t.a, t.b, t.c);
      bool cut(int p, int q) => split.contains(_edgeKey(p, q));
      final n = (cut(a, b) ? 1 : 0) + (cut(b, c) ? 1 : 0) + (cut(c, a) ? 1 : 0);
      _SnowTri tri(int p, int q, int r) => _SnowTri(p, q, r, t.n);
      if (n == 0) {
        next.add(t);
      } else if (n == 3) {
        final ab = mid(a, b), bc = mid(b, c), ca = mid(c, a);
        next.addAll([
          tri(a, ab, ca),
          tri(ab, b, bc),
          tri(ca, bc, c),
          tri(ab, bc, ca),
        ]);
      } else if (n == 1) {
        // (Turned so the cut side is a-b.)
        while (!cut(a, b)) {
          (a, b, c) = (b, c, a);
        }
        final m = mid(a, b);
        next.addAll([tri(a, m, c), tri(m, b, c)]);
      } else {
        // (Turned so the side left whole is c-a.)
        while (cut(c, a)) {
          (a, b, c) = (b, c, a);
        }
        final m1 = mid(a, b), m2 = mid(b, c);
        next.addAll([tri(a, m1, m2), tri(m1, b, m2), tri(a, m2, c)]);
      }
    }
    tris = next;
  }
  tris = [
    for (final t in tris)
      if ((t.open < 0 ? t.open = openOf(t) : t.open) >= 0.5) t,
  ];
  if (tris.isEmpty) return (null, null);

  // Each patch of snow (faces joined at their sides) and its edge.
  final edges = <int, List<int>>{};
  for (var i = 0; i < tris.length; i++) {
    final t = tris[i];
    for (final (p, q) in [(t.a, t.b), (t.b, t.c), (t.c, t.a)]) {
      (edges[_edgeKey(p, q)] ??= []).add(i);
    }
  }
  final parent = List<int>.generate(tris.length, (i) => i);
  int find(int i) {
    while (parent[i] != i) {
      parent[i] = parent[parent[i]];
      i = parent[i];
    }
    return i;
  }

  for (final list in edges.values) {
    for (var k = 1; k < list.length; k++) {
      final a = find(list[0]), b = find(list[k]);
      if (a != b) parent[a] = b;
    }
  }
  final area = <int, double>{}, rim = <int, double>{};
  // (The edge: sides of one face only, a to b as the face runs, and the
  // face's third corner.)
  final border = <(int, int, int, int)>[];
  for (var i = 0; i < tris.length; i++) {
    final t = tris[i];
    final r = find(i);
    area[r] =
        (area[r] ?? 0) +
        (verts[t.b] - verts[t.a]).cross(verts[t.c] - verts[t.a]).length / 2;
    for (final (p, q, o) in [
      (t.a, t.b, t.c),
      (t.b, t.c, t.a),
      (t.c, t.a, t.b),
    ]) {
      if (edges[_edgeKey(p, q)]!.length == 1) {
        border.add((p, q, o, r));
        rim[r] = (rim[r] ?? 0) + edgeLen(p, q);
      }
    }
  }
  // Each patch's depth: the snow's, no deeper than the patch is wide.
  final deep = <int, double>{};
  for (final r in area.keys) {
    final a = area[r]!, per = rim[r] ?? 0;
    final wide = per <= 0 ? 1.0 : 2 * a / per;
    final t = math.min(depth, 0.85 * wide);
    if (a >= 0.002 && t >= 0.006) deep[r] = t;
  }
  if (deep.isEmpty) return (null, null);

  // The cap's corners: each face corner lifted, and round its edge a
  // bulge and a foot just past the face's side.
  final bp = <double>[], bn = <double>[], buv = <double>[];
  final bi = <int>[], so = <double>[];
  // (Two ways across the snow's picture, square to up.)
  final ax1 =
      (up.cross(Vector3(0, 0, 1)).length2 > 0.1
            ? up.cross(Vector3(0, 0, 1))
            : up.cross(Vector3(1, 0, 0)))
        ..normalize();
  final ax2 = up.cross(ax1)..normalize();
  int vert(Vector3 p, Vector3 n, {double lift = 0}) {
    bp.addAll([p.x, p.y, p.z]);
    final nn = n.normalized();
    bn.addAll([nn.x, nn.y, nn.z]);
    buv.addAll([
      p.dot(ax1) / snowCapMetres,
      (p.dot(ax2) + lift) / snowCapMetres,
    ]);
    return bp.length ~/ 3 - 1;
  }

  void face(int a, int b, int c, Vector3 facing, Vector3 sort) {
    Vector3 at(int i) => Vector3(bp[i * 3], bp[i * 3 + 1], bp[i * 3 + 2]);
    final f = (at(b) - at(a)).cross(at(c) - at(a));
    if (f.dot(facing) < 0) {
      bi.addAll([a, c, b]);
    } else {
      bi.addAll([a, b, c]);
    }
    so.addAll([sort.x, sort.y, sort.z]);
  }

  final patchOf = <int, int>{};
  final normalSum = <int, Vector3>{};
  for (var i = 0; i < tris.length; i++) {
    final r = find(i);
    if (!deep.containsKey(r)) continue;
    final t = tris[i];
    for (final v in [t.a, t.b, t.c]) {
      patchOf[v] = r;
      (normalSum[v] ??= Vector3.zero()).add(t.n);
    }
  }
  // (Each edge corner's way out: its edge sides' ways out, together.)
  final out = <int, Vector3>{};
  final sideOut = <(int, int), Vector3>{};
  for (final (p, q, o, r) in border) {
    if (!deep.containsKey(r)) continue;
    final e = verts[q] - verts[p];
    final toO = verts[o] - verts[p];
    final perp = toO - e * (toO.dot(e) / math.max(1e-12, e.length2));
    if (perp.length2 < 1e-12) continue;
    final away = -perp.normalized();
    sideOut[(p, q)] = away;
    (out[p] ??= Vector3.zero()).add(away);
    (out[q] ??= Vector3.zero()).add(away);
  }
  final topOf = <int, int>{}, midOf = <int, int>{}, footOf = <int, int>{};
  for (final v in patchOf.keys) {
    final t = deep[patchOf[v]]!;
    final n = normalSum[v]!.normalized() + up * 0.5;
    final o = out[v];
    final edge = o != null && o.length2 > 1e-8;
    final ov = edge ? o.normalized() : Vector3.zero();
    topOf[v] = vert(verts[v] + up * t, edge ? n + ov * 0.6 : n);
    if (edge) {
      midOf[v] = vert(
        verts[v] + up * (t * 0.5) + ov * (t * 0.32 + 0.008),
        ov + up * 0.3,
        lift: t * 0.5,
      );
      footOf[v] = vert(
        verts[v] - up * 0.012 + ov * 0.01,
        ov - up * 0.2,
        lift: -t * 0.3,
      );
    }
  }
  final topSort = up * 0.04;
  for (var i = 0; i < tris.length; i++) {
    if (!deep.containsKey(find(i))) continue;
    final t = tris[i];
    face(topOf[t.a]!, topOf[t.b]!, topOf[t.c]!, t.n, topSort);
  }
  for (final (p, q, _, r) in border) {
    final away = sideOut[(p, q)];
    if (!deep.containsKey(r) || away == null) continue;
    final mp = midOf[p], mq = midOf[q], fp = footOf[p], fq = footOf[q];
    if (mp == null || mq == null || fp == null || fq == null) continue;
    final s = away * 0.03 + up * 0.02;
    face(topOf[p]!, topOf[q]!, mq, away, s);
    face(topOf[p]!, mq, mp, away, s);
    face(mp, mq, fq, away, s);
    face(mp, fq, fp, away, s);
  }
  if (bi.isEmpty) return (null, null);
  final cap = Mesh(
    positions: Float32List.fromList(bp),
    normals: Float32List.fromList(bn),
    uvs: Float32List.fromList(buv),
    indices: Uint32List.fromList(bi),
    sortOffsets: Float32List.fromList(so),
  );
  if (icicles == null) return (cap, null);

  // Icicles: along the edge where it runs level and looks out over open
  // air, at least 1.8 m over the ground.
  final ip = <double>[], inn = <double>[], iuv = <double>[];
  final ii = <int>[], iso = <double>[];
  var count = 0;
  for (final (p, q, _, r) in border) {
    final away = sideOut[(p, q)];
    if (!deep.containsKey(r) || away == null) continue;
    final e = verts[q] - verts[p];
    final len = e.length;
    if (len < 0.3) continue;
    final along = e / len;
    if (along.dot(up).abs() > 0.2) continue;
    final flat = away - up * away.dot(up);
    if (flat.length < 0.5 || away.dot(up) > 0.1) continue;
    final out2 = flat.normalized();
    final side = out2.cross(up)..normalize();
    final n = (len / 0.2).floor();
    for (var k = 0; k < n && count < 400; k++) {
      final h = _snowHash(seed, p * 131 + k, q);
      if (h % 5 == 0) continue;
      final s = (k + 0.5) / n;
      final base =
          verts[p] + e * s - up * 0.004 + out2 * (0.012 + deep[r]! * 0.04);
      final wb = world.transformed3(base.clone());
      final ground = icicles(wb.x, wb.z);
      if (wb.y - ground < 1.8) continue;
      final probe = world.transformed3(base + out2 * 0.12);
      if (sky.at(probe.x, probe.z) > wb.y - 0.6) continue;
      final f = (h >> 4 & 0xFF) / 255;
      final long =
          (0.08 + 0.36 * f * f) *
          (0.45 + 0.55 * level) *
          (0.7 + 0.3 * math.sin(k * 0.9 + seed));
      final rad = 0.016 + 0.018 * f;
      final tip = base - up * long;
      final ring = [
        for (var j = 0; j < 3; j++)
          () {
            final a = j * 2 * math.pi / 3 + f;
            return base +
                side * (math.cos(a) * rad) +
                out2 * (math.sin(a) * rad);
          }(),
      ];
      for (var j = 0; j < 3; j++) {
        final a = ring[j], b = ring[(j + 1) % 3];
        final mid = (a + b) * 0.5 - base;
        final fn = (b - a).cross(tip - a);
        final o = fn.dot(mid) < 0;
        final nn = (o ? -fn : fn).normalized();
        final v0 = ip.length ~/ 3;
        for (final (pt, u, v) in [
          (a, j / 3, 0.0),
          (b, (j + 1) / 3, 0.0),
          (tip, (j + 0.5) / 3, 1.0),
        ]) {
          ip.addAll([pt.x, pt.y, pt.z]);
          inn.addAll([nn.x, nn.y, nn.z]);
          iuv.addAll([u, v]);
        }
        if (o) {
          ii.addAll([v0, v0 + 2, v0 + 1]);
        } else {
          ii.addAll([v0, v0 + 1, v0 + 2]);
        }
        iso.addAll([out2.x * 0.02, out2.y * 0.02, out2.z * 0.02]);
      }
      count++;
    }
  }
  if (ii.isEmpty) return (cap, null);
  return (
    cap,
    Mesh(
      positions: Float32List.fromList(ip),
      normals: Float32List.fromList(inn),
      uvs: Float32List.fromList(iuv),
      indices: Uint32List.fromList(ii),
      sortOffsets: Float32List.fromList(iso),
    ),
  );
}

int _snowHash(int a, int b, int c) {
  var h = (a * 374761393 + b * 668265263 + c * 1274126177) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1103515245) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

/// The wall pictures that frost under snow (buildings' wall finishes:
/// buildings.dart's WallFinish tiles).
const _frostWalls = {'brick', 'siding', 'logs'};

/// [d]'s pictures under its snow: the buildings' walls frosted in their
/// joints, the road paint under slush.
void _snowTextures(
  RoomDesign d,
  Map<String, (RoomFinish, Uint32List)> textures,
) {
  for (final e in textures.entries.toList()) {
    final key = e.key;
    final (f, px) = e.value;
    if (key.startsWith('street:') && key != slushRoadMaterial) {
      textures[key] = (f, slushedPaint(px, f.size, d.snow));
    } else if (key.startsWith('building:') && key.lastIndexOf('_') > 9) {
      final name = key.substring(9, key.lastIndexOf('_'));
      if (_frostWalls.contains(name)) {
        textures[key] = (f, frostedWall(px, f.size, d.snow));
      }
    }
  }
}
