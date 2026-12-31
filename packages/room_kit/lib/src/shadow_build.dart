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
  /// height at a spot, [local]: into the mesh's own space.
  void patch(
    List<(double, double)> c,
    List<(double, double)> uv,
    int n,
    double Function(double x, double z) y,
    Vector3 Function(Vector3 world) local,
  ) {
    n = math.max(n, cells);
    final base = pos.length ~/ 3;
    for (var j = 0; j <= n; j++) {
      for (var i = 0; i <= n; i++) {
        final s = i / n, t = j / n;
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
    for (var j = 0; j < n; j++) {
      for (var i = 0; i < n; i++) {
        final a = base + j * (n + 1) + i, b = a + 1;
        final cc = a + n + 1, d = cc + 1;
        idx.addAll([a, cc, b, b, cc, d]);
      }
    }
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

/// The ground [b]'s walls stand on, as rectangles in room space: its
/// footprint; with a porch or a clock tower, its body, set back, and each
/// of those out to where it stands.
List<(double, double, double, double)> _buildingFeet(
  RoomDesign d,
  AreaBuilding b,
) {
  final p = BuildingPlan(b);
  if (p.deck || p.setBack == 0) return [buildingRect(d, b)];
  (double, double, double, double) rect(
    double x0,
    double z0,
    double x1,
    double z1,
  ) {
    final (ax, _, az) = buildingToRoom(d, b, 0, x0, 0, z0);
    final (cx, _, cz) = buildingToRoom(d, b, 0, x1, 0, z1);
    return (
      math.min(ax, cx),
      math.min(az, cz),
      math.max(ax, cx),
      math.max(az, cz),
    );
  }

  final back = -p.dz / 2;
  return [
    rect(-p.w / 2, back, p.w / 2, p.front),
    if (p.clockTower)
      rect(p.tower.$1, back, p.tower.$2, p.front + BuildingPlan.towerOut),
    if (p.porch) rect(p.porchSide.$1, back, p.porchSide.$2, p.dz / 2),
  ];
}

/// The dark band along the foot of building [b] of [d], following the
/// ground round it (`<id>_shadow`, room space).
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
  // (Where its walls stand: set back from its lot's front by a porch or a
  // clock tower, those stand out from them.)
  for (final (x0, z0, x1, z1) in _buildingFeet(d, b)) {
    if (x1 - x0 < 0.5 || z1 - z0 < 0.5) continue;
    final ax0 = x0 + inset,
        ax1 = x1 - inset,
        az0 = z0 + inset,
        az1 = z1 - inset;
    // Each side: strips a few metres long, out from the wall.
    void side(
      double sx,
      double sz,
      double ex,
      double ez,
      double nx,
      double nz,
    ) {
      final len = math.sqrt((ex - sx) * (ex - sx) + (ez - sz) * (ez - sz));
      final n = math.max(1, (len / 4).ceil());
      for (var k = 0; k < n; k++) {
        final a = k / n, bb = (k + 1) / n;
        final px = sx + (ex - sx) * a, pz = sz + (ez - sz) * a;
        final qx = sx + (ex - sx) * bb, qz = sz + (ez - sz) * bb;
        out.patch(
          [
            (px, pz),
            (qx, qz),
            (qx + nx * (r + inset), qz + nz * (r + inset)),
            (px + nx * (r + inset), pz + nz * (r + inset)),
          ],
          const [mid, mid, rimV, rimV],
          1,
          y,
          same,
        );
      }
    }

    side(ax0, az0, ax1, az0, 0, -1);
    side(ax1, az0, ax1, az1, 1, 0);
    side(ax1, az1, ax0, az1, 0, 1);
    side(ax0, az1, ax0, az0, -1, 0);
    // Its corners: a quarter of the blot each.
    for (final (cx, cz, sx, sz) in [
      (ax0, az0, -1.0, -1.0),
      (ax1, az0, 1.0, -1.0),
      (ax1, az1, 1.0, 1.0),
      (ax0, az1, -1.0, 1.0),
    ]) {
      final o = r + inset;
      out.patch(
        [
          (cx, cz),
          (cx + sx * o, cz),
          (cx + sx * o, cz + sz * o),
          (cx, cz + sz * o),
        ],
        const [mid, rimU, rim, rimV],
        1,
        y,
        same,
      );
    }
  }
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

/// The shade along the foot of lining span [s] of [d] (a wall of trees:
/// wide and lighter, falling over the road beside it; a rock face: a
/// narrow dark band), in the span's own space (`<id>_shadow`).
RoomPart? _liningShadow(RoomDesign d, LiningSpan s, LiningKind kind) {
  final line = s.line;
  if (line.length < 2) return null;
  final trees = kind == LiningKind.cedars;
  final reach = trees ? cedarShadowReach : rockShadowReach;
  const e = 0.5 / shadowSize;
  // (The contact blot from its middle out: a wall of trees' starts part
  // of the way out, lighter.)
  final mid = (0.5, trees ? 0.1 : 0.25);
  const rim = (0.5, e / 2);
  double y(double x, double z) => groundHeight(d, x, z) + shadowLift;
  Vector3 local(Vector3 w) => Vector3(w.x - s.x, w.y, w.z - s.z);
  final out = _ShadowMesh();
  for (var i = 0; i + 1 < line.length; i++) {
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
        trees ? 2 : 1,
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
