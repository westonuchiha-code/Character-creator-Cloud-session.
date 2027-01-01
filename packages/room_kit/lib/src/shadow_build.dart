part of 'build.dart';

// The shadows things stand in outdoors (master list 10j9, shadows): a
// soft dark blot on the ground under everything that stands on it (a
// lamp post, a bin, a parked thing, a tree's trunk), a wider, lighter,
// leaf-edged one under whatever spreads over it (a tree's crown, an
// awning's frame), and a dark band along the foot of every building, so
// things sit in the ground and are not laid on it. Each is a flat piece
// lying a hair over the ground and following it, in material
// `shade:sh_shadow`: engine3d's clear surface as a filter, what is
// under it multiplied by its picture (shadow_art.dart; white at its
// rim: no edge), on the road, the pavement and the grass alike. An
// object's is inside its node (`<id>_shadow`: it moves and goes with
// it); a building's beside it. Not the sun's shadow at one time of day:
// the shade a thing keeps under itself at any hour, so nothing here
// chooses the time for a game; a game with shadows of its own leaves
// the `shadow` nodes hidden.

/// The shadows' material: its picture multiplied into what is under it.
const shadowMaterial = 'shade:$shadowTexture';

/// How engine3d draws a shadow: a filter in full, nothing of its own.
const shadowClear = Clear(tint: 1, cover: 0, edge: 0, shine: 0);

/// How far over the ground a shadow lies (metres: over a wet street's
/// film too).
const shadowLift = 0.05;

/// How far a building's shadow reaches out from its walls (metres).
const buildingShadowReach = 1.5;

/// A flat piece of shadows being put together: quads of ground, each
/// with its corner of the picture.
class _ShadowMesh {
  _ShadowMesh({this.cells = 1});

  /// The fewest cells a side a [patch] is cut in.
  final int cells;
  final pos = <double>[], uvs = <double>[];
  final idx = <int>[];

  bool get isEmpty => idx.isEmpty;

  /// A grid over the four corners [c] (room space x, z, going round),
  /// [uv] the picture's corner at each, [n] cells a side; [y]: the
  /// height at a spot, [local]: into the mesh's own space. In more cells
  /// where the ground bulges up through so few.
  void patch(
    List<(double, double)> c,
    List<(double, double)> uv,
    int n,
    double Function(double x, double z) y,
    Vector3 Function(Vector3 world) local,
  ) {
    n = math.max(n, cells);
    double side(int a, int b) => math.sqrt(
      math.pow(c[a].$1 - c[b].$1, 2) + math.pow(c[a].$2 - c[b].$2, 2),
    );
    final wide = math.max(side(0, 1), side(2, 3));
    final deep = math.max(side(1, 2), side(3, 0));
    // (Its longer cells halved, down to about a third of a metre.)
    var m = n;
    while (math.max(wide / n, deep / m) > 0.35 && _sunk(c, n, m, y)) {
      wide / n > deep / m ? n *= 2 : m *= 2;
    }
    final base = pos.length ~/ 3;
    for (var j = 0; j <= m; j++) {
      for (var i = 0; i <= n; i++) {
        final s = i / n, t = j / m;
        double mix(double a, double b, double cc, double d) =>
            (a * (1 - s) + b * s) * (1 - t) + (d * (1 - s) + cc * s) * t;
        final x = mix(c[0].$1, c[1].$1, c[2].$1, c[3].$1),
            z = mix(c[0].$2, c[1].$2, c[2].$2, c[3].$2);
        final v = local(Vector3(x, y(x, z), z));
        pos.addAll([v.x, v.y, v.z]);
        uvs.addAll([
          mix(uv[0].$1, uv[1].$1, uv[2].$1, uv[3].$1),
          mix(uv[0].$2, uv[1].$2, uv[2].$2, uv[3].$2),
        ]);
      }
    }
    for (var j = 0; j < m; j++) {
      for (var i = 0; i < n; i++) {
        final a = base + j * (n + 1) + i, b = a + 1;
        final cc = a + n + 1, d = cc + 1;
        idx.addAll([a, cc, b, b, cc, d]);
      }
    }
  }

  /// Whether a grid of [n] by [m] cells over [c] would lie within a
  /// centimetre of the ground, or under it, anywhere between its points.
  static bool _sunk(
    List<(double, double)> c,
    int n,
    int m,
    double Function(double x, double z) y,
  ) {
    (double, double) at(double s, double t) => (
      (c[0].$1 * (1 - s) + c[1].$1 * s) * (1 - t) +
          (c[3].$1 * (1 - s) + c[2].$1 * s) * t,
      (c[0].$2 * (1 - s) + c[1].$2 * s) * (1 - t) +
          (c[3].$2 * (1 - s) + c[2].$2 * s) * t,
    );
    double high(double s, double t) {
      final (x, z) = at(s, t);
      return y(x, z);
    }

    const most = shadowLift - 0.01;
    for (var j = 0; j < m; j++) {
      for (var i = 0; i < n; i++) {
        final h00 = high(i / n, j / m), h10 = high((i + 1) / n, j / m);
        final h01 = high(i / n, (j + 1) / m);
        final h11 = high((i + 1) / n, (j + 1) / m);
        // (Each cell's two triangles meet from h10 to h01.)
        for (final (u, v) in const [
          (0.5, 0.5),
          (0.25, 0.25),
          (0.75, 0.75),
          (0.5, 0.0),
          (0.0, 0.5),
          (0.5, 1.0),
          (1.0, 0.5),
        ]) {
          final flat = u + v <= 1
              ? h00 + (h10 - h00) * u + (h01 - h00) * v
              : h11 + (h01 - h11) * (1 - u) + (h10 - h11) * (1 - v);
          if (high((i + u) / n, (j + v) / m) - flat > most) return true;
        }
      }
    }
    return false;
  }

  /// As [patch], flat and only where one of [on] (room space x and z:
  /// least x, least z, most x, most z) is under it.
  void cut(
    List<(double, double)> c,
    List<(double, double)> uv,
    List<(double, double, double, double)> on,
    double Function(double x, double z) y,
    Vector3 Function(Vector3 world) local,
  ) {
    // (The picture's place at a spot: its corners' sides are straight.)
    final (ox, oz) = c[0];
    final sx = c[1].$1 - ox, sz = c[1].$2 - oz;
    final tx = c[3].$1 - ox, tz = c[3].$2 - oz;
    final det = sx * tz - sz * tx;
    if (det.abs() < 1e-9) return;
    for (final (x0, z0, x1, z1) in on) {
      var poly = c;
      for (final (nx, nz, d) in [
        (1.0, 0.0, -x0),
        (-1.0, 0.0, x1),
        (0.0, 1.0, -z0),
        (0.0, -1.0, z1),
      ]) {
        double far((double, double) p) => p.$1 * nx + p.$2 * nz + d;
        poly = [
          for (var i = 0; i < poly.length; i++)
            ...() {
              final a = poly[i], b = poly[(i + 1) % poly.length];
              final fa = far(a), fb = far(b);
              return [
                if (fa >= 0) a,
                if ((fa > 0 && fb < 0) || (fa < 0 && fb > 0))
                  (
                    a.$1 + (b.$1 - a.$1) * fa / (fa - fb),
                    a.$2 + (b.$2 - a.$2) * fa / (fa - fb),
                  ),
              ];
            }(),
        ];
      }
      if (poly.length < 3) continue;
      final base = pos.length ~/ 3;
      for (final (x, z) in poly) {
        final v = local(Vector3(x, y(x, z), z));
        pos.addAll([v.x, v.y, v.z]);
        final s = ((x - ox) * tz - (z - oz) * tx) / det;
        final t = ((z - oz) * sx - (x - ox) * sz) / det;
        uvs.addAll([
          uv[0].$1 + (uv[1].$1 - uv[0].$1) * s,
          uv[0].$2 + (uv[3].$2 - uv[0].$2) * t,
        ]);
      }
      for (var i = 1; i + 1 < poly.length; i++) {
        idx.addAll([base, base + i, base + i + 1]);
      }
    }
  }

  Mesh build() {
    final n = pos.length ~/ 3;
    final mesh = Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList([
        for (var i = 0; i < n; i++) ...[0.0, 1.0, 0.0],
      ]),
      uvs: Float32List.fromList(uvs),
      indices: Uint32List.fromList(idx),
    );
    // (Facing up, whichever way its corners went round.)
    final p = mesh.positions, ix = mesh.indices;
    for (var t = 0; t + 2 < ix.length; t += 3) {
      final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
      final up =
          (p[b + 2] - p[a + 2]) * (p[c] - p[a]) -
          (p[b] - p[a]) * (p[c + 2] - p[a + 2]);
      if (up < 0) {
        final k = ix[t + 1];
        ix[t + 1] = ix[t + 2];
        ix[t + 2] = k;
      }
    }
    return mesh;
  }
}

/// An indoor room's floor in as few boxes as its rows make (room space x
/// and z: least x, least z, most x, most z): its shadows end with it.
List<(double, double, double, double)> _floorBoxes(RoomDesign d) {
  const c = RoomDesign.cell;
  final out = <(double, double, double, double)>[];
  var open = <(int, int), int>{};
  for (var z = 0; z <= d.depth; z++) {
    final now = <(int, int), int>{};
    for (var x = 0; z < d.depth && x < d.width; x++) {
      if (!d.isGround(x, z)) continue;
      final from = x;
      while (x < d.width && d.isGround(x, z)) {
        x++;
      }
      now[(from, x)] = open.remove((from, x)) ?? z;
    }
    for (final MapEntry(key: (a, b), value: from) in open.entries) {
      out.add((
        (a - d.width / 2) * c,
        (from - d.depth / 2) * c,
        (b - d.width / 2) * c,
        (z - d.depth / 2) * c,
      ));
    }
    open = now;
  }
  return out;
}

/// A blot's corners of the picture ([row]: [shadowRowContact] or
/// [shadowRowCrown]), half a texel in from its edges.
List<(double, double)> _shadowUv(int row) {
  const e = 0.5 / shadowSize;
  final v0 = row / 2 + e / 2, v1 = (row + 1) / 2 - e / 2;
  return [(e, v0), (1 - e, v0), (1 - e, v1), (e, v1)];
}

/// Patches of grass laid side by side: each has its own dark ground
/// between its blades. A blot under every one would lie over the next
/// one's as well, down to black, and over the feet of their blades.
const _shadedGrass = {
  'ntdGrassKnee', 'ntdGrassKnee2', 'ntdGrassDeep', 'ntdGrassDeep2', //
  'ntdGrassHead', 'ntdGrassHead2',
};

/// The shadow of the object of [type] in [part] (placed: its place and turn set)
/// on the ground of [d], to go inside it; null: it casts none (nothing
/// of it near the ground, or flat on it).
RoomPart? _objectShadow(
  RoomDesign d,
  String id,
  String type,
  RoomPart part, {
  double lift = shadowLift,
  double wide = 1,
}) {
  if (_shadedGrass.contains(type)) return null;
  // What it is near the ground (its foot) and in all, in its own space.
  var fx0 = double.infinity, fx1 = -double.infinity;
  var fz0 = double.infinity, fz1 = -double.infinity;
  var ax0 = double.infinity, ax1 = -double.infinity;
  var az0 = double.infinity, az1 = -double.infinity;
  var top = 0.0;
  void walk(RoomPart p, Matrix4 parent) {
    if (p.material == haloMaterial || p.extras['visible'] == false) return;
    final at = identical(p, part)
        ? parent
        : parent.multiplied(
            Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
          );
    final m = p.mesh;
    if (m != null) {
      final pos = m.positions;
      for (var i = 0; i + 2 < pos.length; i += 3) {
        final v = at.transform3(Vector3(pos[i], pos[i + 1], pos[i + 2]));
        if (v.y > top) top = v.y;
        if (v.x < ax0) ax0 = v.x;
        if (v.x > ax1) ax1 = v.x;
        if (v.z < az0) az0 = v.z;
        if (v.z > az1) az1 = v.z;
        if (v.y < 0.45) {
          if (v.x < fx0) fx0 = v.x;
          if (v.x > fx1) fx1 = v.x;
          if (v.z < fz0) fz0 = v.z;
          if (v.z > fz1) fz1 = v.z;
        }
      }
    }
    for (final c in p.children) {
      walk(c, at);
    }
  }

  walk(part, Matrix4.identity());
  // (A placed car has no blocks here, only the ground it covers, whole
  // cells: room_cars.dart. Its own sides are a little inside them.)
  if (carObjectType(type) case final car?) {
    const c = RoomDesign.cell;
    fx1 = ax1 = car.w * c / 2 - 0.2;
    fz1 = az1 = car.d * c / 2 - 0.15;
    fx0 = ax0 = -fx1;
    fz0 = az0 = -fz1;
    top = car.height;
  }
  if (top < 0.15 || fx0 > fx1) return null;
  final here = Matrix4.compose(part.position, part.rotation, Vector3.all(1));
  final back = Matrix4.inverted(here);
  double y(double x, double z) => groundHeight(d, x, z) + lift;
  Vector3 local(Vector3 w) => back.transform3(w);
  final out = _ShadowMesh();
  void blot(double x0, double z0, double x1, double z1, int row) {
    final c = [
      for (final (x, z) in [(x0, z0), (x1, z0), (x1, z1), (x0, z1)])
        () {
          final w = here.transform3(Vector3(x, 0, z));
          return (w.x, w.z);
        }(),
    ];
    final size = math.max(x1 - x0, z1 - z0);
    if (!d.outdoor) {
      out.cut(c, _shadowUv(row), _floorBoxes(d), y, local);
      return;
    }
    out.patch(c, _shadowUv(row), size > 5 ? 4 : (size > 2 ? 2 : 1), y, local);
  }

  // (Round its foot: wider the taller it stands. The blot's dark heart
  // is under the foot, its fade outside.)
  final m = (0.3 + 0.12 * math.min(top, 4)) * wide;
  final fw = (fx1 - fx0) / 2, fd = (fz1 - fz0) / 2;
  final fcx = (fx0 + fx1) / 2, fcz = (fz0 + fz1) / 2;
  // (A big thing's no farther out than a small one's.)
  final rw = fw + math.min(fw * 0.5, 0.8) * wide + m,
      rd = fd + math.min(fd * 0.5, 0.8) * wide + m;
  blot(fcx - rw, fcz - rd, fcx + rw, fcz + rd, shadowRowContact);
  // (What spreads over its foot: a crown's shade under all of it.)
  final spread = (ax1 - ax0) * (az1 - az0), foot = (fx1 - fx0) * (fz1 - fz0);
  final crown = top > 1.6 && spread > math.max(foot * 2.2, 1.2);
  if (crown) {
    final cx = (ax0 + ax1) / 2, cz = (az0 + az1) / 2;
    final w = (ax1 - ax0) / 2 * 1.12, dd = (az1 - az0) / 2 * 1.12;
    blot(cx - w, cz - dd, cx + w, cz + dd, shadowRowCrown);
  }
  return RoomPart(
    '${id}_shadow',
    mesh: out.build(),
    material: shadowMaterial,
    extras: {
      'shadow': true,
      'of': 'obj_$id',
      'kinds': ['contact', if (crown) 'crown'],
    },
  );
}

/// A curved foot's outline: spots on it in order round, and the way each
/// looks out from it.
typedef _FootLine = List<(double x, double z, double nx, double nz)>;

/// The feet of building piece [b] on the ground, in its own space: its
/// straight ones (x0, x1, z0, z1) and its curved one, each as it is
/// built.
(List<(double, double, double, double)>, _FootLine) _buildingFeet(
  AreaBuilding b,
) {
  final p = BuildingPlan(b);
  final hw = p.w / 2, hd = p.dz / 2;
  final line = <(double, double, double, double)>[];
  // An arc of an oval (from angle [a] to [e], 0 to the right, turning to
  // the front), a spot about every 0.8 m.
  void arc(double cx, double cz, double rx, double rz, double a, double e) {
    final n = math.max(6, ((e - a).abs() * math.max(rx, rz) / 0.8).ceil());
    for (var k = 0; k <= n; k++) {
      final t = a + (e - a) * k / n;
      final x = math.cos(t), z = math.sin(t);
      // (Square to an oval: not the way from its middle.)
      final l = math.sqrt(x * x / (rx * rx) + z * z / (rz * rz));
      line.add((cx + x * rx, cz + z * rz, x / rx / l, z / rz / l));
    }
  }

  const q = math.pi / 2;
  // (What stands out from its front, past the walls: a deck, a porch, a
  // clock tower. Each from a little inside them.)
  final out = [
    if (p.deck) (-hw, hw, p.front, hd),
    if (p.porch) (p.porchSide.$1, p.porchSide.$2, p.front - 0.5, hd),
    if (p.clockTower)
      (p.tower.$1, p.tower.$2, p.front - 0.5, p.front + BuildingPlan.towerOut),
  ];
  switch (b.form) {
    case BuildingForm.box:
      return p.deck
          ? ([(-hw, hw, -hd, hd)], line)
          : ([(-hw, hw, -hd, p.front), ...out], line);
    case BuildingForm.walled:
      return ([(-hw, hw, -hd, hd)], line);
    case BuildingForm.containers:
      return ([p.body(0), ...out], line);
    case BuildingForm.arch:
      final (rx, _) = p.arch;
      return ([(-rx, rx, -hd, hd)], line);
    case BuildingForm.rounded:
      final r = p.corner, mz = p.middle;
      final sx = hw - r, sz = (p.front + hd) / 2 - r;
      for (final (k, (x, z)) in [
        (sx, sz), (-sx, sz), (-sx, -sz), (sx, -sz), //
      ].indexed) {
        arc(x, mz + z, r, r, k * q, (k + 1) * q);
      }
    case BuildingForm.dome:
    case BuildingForm.cone:
      final (rx, rz, mz, _) = p.dome;
      arc(0, mz, rx, rz, 0, 4 * q);
    case BuildingForm.halfDome:
      final (rx, rz, mz, _) = p.dome;
      arc(0, mz, rx, rz, 0, 2 * q);
      // (Its flat back, square to its ends: turned about each corner.)
      for (final (x, a) in [(-rx, 2 * q), (rx, 3 * q)]) {
        for (var k = 1; k <= 3; k++) {
          final t = a + q * k / 3;
          final at = x < 0 ? t : a + q * (k - 1) / 3;
          line.add((x, mz, math.cos(at), math.sin(at)));
        }
      }
    case BuildingForm.tower:
      arc(0, 0, p.towerRadius, p.towerRadius, 0, 4 * q);
  }
  return (out, line);
}

/// The dark band along the foot of building [b] of [d] and its wings, as
/// each is built (round where it is round), following the ground
/// (`<id>_shadow`, room space).
RoomPart? _buildingShadow(RoomDesign d, AreaBuilding b) {
  // (On its paving: cut finer, to lie on it out to its edge and over
  // that; under the wall, as high as just inside the wall's face.)
  final paved = b.paving > 0 && d.streets.isNotEmpty;
  double y(double x, double z) {
    const under = 0.15, e = 0.01;
    if (paved) {
      double deep(double x, double z) => buildingInsideAny(d, b, x, z);
      final at = deep(x, z) - under;
      if (at > 0) {
        final gx = deep(x + e, z) - deep(x - e, z);
        final gz = deep(x, z + e) - deep(x, z - e);
        final l = math.sqrt(gx * gx + gz * gz);
        if (l > 1e-9) {
          x -= gx / l * at;
          z -= gz / l * at;
        }
      }
    }
    return groundHeight(d, x, z) + shadowLift;
  }

  final out = _ShadowMesh(cells: paved ? 7 : 1);
  // (The picture's contact blot: its middle at the wall, its rim out.)
  const e = 0.5 / shadowSize;
  const mid = (0.5, 0.25), rimU = (1 - e, 0.25), rimV = (0.5, e / 2);
  const rim = (1 - e, e / 2);
  const r = buildingShadowReach, inset = 0.25;
  Vector3 same(Vector3 w) => w;
  // (Where one piece stands against another there is no foot.)
  bool free(double x, double z, double nx, double nz) =>
      buildingInsideAny(d, b, x + nx * 0.1, z + nz * 0.1) <= 0;
  void strip(
    (double, double, double, double) p,
    (double, double, double, double) q,
  ) {
    final (px, pz, pnx, pnz) = p;
    final (qx, qz, qnx, qnz) = q;
    if (!free(px, pz, pnx, pnz) && !free(qx, qz, qnx, qnz)) return;
    // (Turned about a sharp corner: from the corner itself, or its inner
    // side would fold over; the picture's place there as it is beside it.)
    final turn = (px - qx).abs() + (pz - qz).abs() < 1e-6;
    final back = turn ? 0.0 : inset;
    const wall = (0.5, 0.25 + (e / 2 - 0.25) * inset / (inset + r));
    final from = turn ? wall : mid;
    out.patch(
      [
        (px - pnx * back, pz - pnz * back),
        (qx - qnx * back, qz - qnz * back),
        (qx + qnx * r, qz + qnz * r),
        (px + pnx * r, pz + pnz * r),
      ],
      [from, from, rimV, rimV],
      1,
      y,
      same,
    );
  }

  // Each side: strips a few metres long, out from the wall.
  void side(double sx, double sz, double ex, double ez, double nx, double nz) {
    final len = math.sqrt((ex - sx) * (ex - sx) + (ez - sz) * (ez - sz));
    final n = math.max(1, (len / 4).ceil());
    for (var k = 0; k < n; k++) {
      final a = k / n, bb = (k + 1) / n;
      strip(
        (sx + (ex - sx) * a, sz + (ez - sz) * a, nx, nz),
        (sx + (ex - sx) * bb, sz + (ez - sz) * bb, nx, nz),
      );
    }
  }

  for (final pc in buildingPieces(b)) {
    if (pc.onTop) continue;
    final body = pc.body;
    final (boxes, line) = _buildingFeet(body);
    (double, double) at(double x, double z) {
      final (wx, _, wz) = buildingToRoom(d, body, 0, x, 0, z);
      return (wx, wz);
    }

    for (final (bx0, bx1, bz0, bz1) in boxes) {
      final (ax, az) = at(bx0, bz0);
      final (cx, cz) = at(bx1, bz1);
      final x0 = math.min(ax, cx), x1 = math.max(ax, cx);
      final z0 = math.min(az, cz), z1 = math.max(az, cz);
      if (x1 - x0 < 0.5 || z1 - z0 < 0.5) continue;
      side(x0 + inset, z0, x1 - inset, z0, 0, -1);
      side(x1, z0 + inset, x1, z1 - inset, 1, 0);
      side(x1 - inset, z1, x0 + inset, z1, 0, 1);
      side(x0, z1 - inset, x0, z0 + inset, -1, 0);
      // Its corners: a quarter of the blot each.
      for (final (wx, wz, sx, sz) in [
        (x0, z0, -1.0, -1.0),
        (x1, z0, 1.0, -1.0),
        (x1, z1, 1.0, 1.0),
        (x0, z1, -1.0, 1.0),
      ]) {
        if (!free(wx, wz, sx, sz)) continue;
        final ix = wx - sx * inset, iz = wz - sz * inset;
        const o = r + inset;
        out.patch(
          [
            (ix, iz),
            (ix + sx * o, iz),
            (ix + sx * o, iz + sz * o),
            (ix, iz + sz * o),
          ],
          const [mid, rimU, rim, rimV],
          1,
          y,
          same,
        );
      }
    }
    if (line.isEmpty) continue;
    final (ox, oz) = at(0, 0);
    final foot = [
      for (final (x, z, nx, nz) in line)
        () {
          final (wx, wz) = at(x, z);
          final (tx, tz) = at(nx, nz);
          return (wx, wz, tx - ox, tz - oz);
        }(),
    ];
    for (final (k, p) in foot.indexed) {
      final q = foot[(k + 1) % foot.length];
      final (px, pz, nx, nz) = p;
      final (qx, qz, mx, mz) = q;
      final far = math.sqrt((qx - px) * (qx - px) + (qz - pz) * (qz - pz));
      if (far < 1e-6 && (nx - mx).abs() + (nz - mz).abs() < 1e-6) continue;
      // (A long flat side between two round corners.)
      if (far > 4) {
        side(px, pz, qx, qz, nx, nz);
      } else {
        strip(p, q);
      }
    }
  }
  if (out.isEmpty) return null;
  return RoomPart(
    '${b.id}_shadow',
    mesh: out.build(),
    material: shadowMaterial,
    extras: {
      'shadow': true,
      'of': b.id,
      'kinds': ['building'],
    },
  );
}

/// How far the shade of a wall of trees and of a rock face reaches out
/// from its line, each side (metres).
const cedarShadowReach = 5.0, rockShadowReach = 1.8;

/// How far a full-height earth bank's shade reaches out before its foot.
const bankShadowReach = 1.0;

final _treeShades = Expando<_TreeShade>();

/// How far each corner of the ground's square metres is from the nearest
/// wall of trees (those within its reach), and which span each square
/// metre is nearest to.
class _TreeShade {
  final far = <(int, int), double>{};
  final cells = <String, List<(int, int)>>{};
}

_TreeShade _treeShade(RoomDesign d) => _treeShades[d.land] ??= () {
  final out = _TreeShade();
  final by = <(int, int), String>{};
  final (fx, fz) = (d.widthM / 2, d.depthM / 2);
  for (final run in liningLayout(d)) {
    if (run.lining.kind == LiningKind.rock ||
        run.lining.kind == LiningKind.bank) {
      continue;
    }
    for (final s in run.spans) {
      final line = s.line;
      for (var k = 0; k + 1 < line.length; k++) {
        final (ax, _, az) = line[k];
        final (bx, _, bz) = line[k + 1];
        final dx = bx - ax, dz = bz - az;
        final len = dx * dx + dz * dz;
        const r = cedarShadowReach;
        final i1 = (math.max(ax, bx) + r + fx).floor();
        final j1 = (math.max(az, bz) + r + fz).floor();
        for (var i = (math.min(ax, bx) - r + fx).ceil(); i <= i1; i++) {
          for (var j = (math.min(az, bz) - r + fz).ceil(); j <= j1; j++) {
            final x = i - fx - ax, z = j - fz - az;
            final t = len == 0
                ? 0.0
                : ((x * dx + z * dz) / len).clamp(0.0, 1.0);
            final ex = x - dx * t, ez = z - dz * t;
            final far = math.sqrt(ex * ex + ez * ez);
            if (far >= r || far >= (out.far[(i, j)] ?? r)) continue;
            out.far[(i, j)] = far;
            by[(i, j)] = s.id;
          }
        }
      }
    }
  }
  // (Each square metre with a corner in reach: its nearest corner's.)
  final done = <(int, int)>{};
  for (final (i, j) in out.far.keys) {
    for (final (a, b) in [(i, j), (i - 1, j), (i, j - 1), (i - 1, j - 1)]) {
      if (!done.add((a, b))) continue;
      var least = double.infinity;
      String? whose;
      for (final c in [(a, b), (a + 1, b), (a, b + 1), (a + 1, b + 1)]) {
        final far = out.far[c];
        if (far != null && far < least) {
          least = far;
          whose = by[c];
        }
      }
      (out.cells[whose!] ??= []).add((a, b));
    }
  }
  return out;
}();

/// The shade along the foot of lining span [s] of [d] (a wall of trees:
/// wide and lighter, falling over the road beside it; a rock face: a
/// narrow dark band; an earth bank: narrower, before it only), in the span's own space (`<id>_shadow`).
RoomPart? _liningShadow(RoomDesign d, LiningSpan s, LiningKind kind) {
  final line = s.line;
  if (line.length < 2) return null;
  final trees = kind != LiningKind.rock && kind != LiningKind.bank;
  final reach = trees ? cedarShadowReach : rockShadowReach;
  const e = 0.5 / shadowSize;
  // (The contact blot from its middle out: a wall of trees' starts part
  // of the way out, lighter.)
  final mid = (0.5, trees ? 0.1 : 0.25);
  const rim = (0.5, e / 2);
  double y(double x, double z) => groundHeight(d, x, z) + shadowLift;
  Vector3 local(Vector3 w) => Vector3(w.x - s.x, w.y, w.z - s.z);
  final out = _ShadowMesh();
  if (kind == LiningKind.bank) {
    // (An earth bank: before its foot only, the ground behind is inside
    // it; as wide and dark as it is high there, gone where it runs out.)
    double part(LiningPoint q) => ((q.y1 - q.y0) / 1.2).clamp(0.0, 1.0);
    (double, double) foot(LiningPoint q) => (s.x + q.x, s.z + q.z);
    (double, double) far(LiningPoint q) {
      final w = 0.1 + bankShadowReach * part(q);
      return (s.x + q.x - q.bx * w, s.z + q.z - q.bz * w);
    }

    (double, double) dark(LiningPoint q) =>
        (0.5, rim.$2 + (mid.$2 - rim.$2) * part(q));
    for (var i = 0; i + 1 < s.points.length; i++) {
      final a = s.points[i], b = s.points[i + 1];
      if (part(a) < 0.02 && part(b) < 0.02) continue;
      out.patch(
        [foot(a), foot(b), far(b), far(a)],
        [dark(a), dark(b), rim, rim],
        1,
        y,
        local,
      );
    }
  }
  if (trees) {
    // A square metre at a time, each as dark as it is near the trees, and
    // by the nearest span alone: no gap, and nothing twice as dark, where
    // walls turn a corner, end or face each other.
    double v(double far) =>
        mid.$2 + (rim.$2 - mid.$2) * (far / reach).clamp(0.0, 1.0);
    final near = _treeShade(d);
    final (fx, fz) = (d.widthM / 2, d.depthM / 2);
    double dark(int i, int j) => v(near.far[(i, j)] ?? reach);
    void square(int i, int j, int n) {
      (double, double) uv(int a, int b) => (0.5, dark(a, b));
      final (x, z) = (i - fx, j - fz);
      out.patch(
        [(x, z), (x + n, z), (x + n, z + n), (x, z + n)],
        [uv(i, j), uv(i + n, j), uv(i + n, j + n), uv(i, j + n)],
        1,
        y,
        local,
      );
    }

    // (Four in one where it darkens evenly over them.)
    const even = 0.012;
    final mine = {...?near.cells[s.id]};
    for (final (i, j) in mine) {
      final (a, b) = (i & ~1, j & ~1);
      final four = [(a, b), (a + 1, b), (a, b + 1), (a + 1, b + 1)];
      final (nw, ne, sw, se) = (
        dark(a, b),
        dark(a + 2, b),
        dark(a, b + 2),
        dark(a + 2, b + 2),
      );
      bool fits(int i, int j, double as) => (dark(i, j) - as).abs() < even;
      if (four.every(mine.contains) &&
          fits(a + 1, b, (nw + ne) / 2) &&
          fits(a, b + 1, (nw + sw) / 2) &&
          fits(a + 2, b + 1, (ne + se) / 2) &&
          fits(a + 1, b + 2, (sw + se) / 2) &&
          fits(a + 1, b + 1, (nw + ne + sw + se) / 4)) {
        if ((i, j) == (a, b)) square(a, b, 2);
      } else {
        square(i, j, 1);
      }
    }
  }
  for (
    var i = 0;
    kind != LiningKind.bank && !trees && i + 1 < line.length;
    i++
  ) {
    final (ax, _, az) = line[i];
    final (bx, _, bz) = line[i + 1];
    final dx = bx - ax, dz = bz - az;
    final len = math.sqrt(dx * dx + dz * dz);
    if (len < 0.05) continue;
    final nx = -dz / len * reach, nz = dx / len * reach;
    for (final sg in const [1.0, -1.0]) {
      out.patch(
        [
          (ax, az),
          (bx, bz),
          (bx + nx * sg, bz + nz * sg),
          (ax + nx * sg, az + nz * sg),
        ],
        [mid, mid, rim, rim],
        1,
        y,
        local,
      );
    }
  }
  if (out.isEmpty) return null;
  return RoomPart(
    '${s.id}_shadow',
    mesh: out.build(),
    material: shadowMaterial,
    extras: {
      'shadow': true,
      'of': liningNode(s.id),
      'kinds': [trees ? 'trees' : 'rock'],
    },
  );
}
