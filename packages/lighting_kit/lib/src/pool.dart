/// The pool a spotlight throws on the ground, as a flat glowing piece:
/// with lighting per corner (the PS1 look) a spot's light on a floor is
/// only as round as the floor's corners are close, so a beam on big
/// floor pieces comes out in blotches. The pool is the beam's own shape
/// where it meets the ground (whole inside the beam's inner angle,
/// fading to nothing at its outer), added over the floor: round on any
/// floor, in any look. As the lamps' halos, it adds light and hides
/// nothing.
///
/// A game makes the same from a spotlight's numbers ([poolOutline]);
/// one that lights per pixel can leave it out.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

/// How engine3d draws a pool: its own colour added to what is under it.
const poolClear = Clear(tint: 0, cover: 1, edge: 0, shine: 0, glow: true);

/// How far over the ground a pool lies (metres: over a shadow).
const poolLift = 0.03;

/// How much of a spotlight's light its pool adds where the beam is
/// whole: [poolShare] of what the light gives a floor there (its
/// strength over 1 + 4 (distance / range)^2), held to 1.
const poolShare = 0.42;

/// Where a beam from [from] along [direction] (a unit vector), [angle]
/// degrees from its middle, meets the ground at height [groundY]: [n]
/// points round it (x, z), each no farther from the light than [reach].
/// Empty: the beam does not point down.
List<(double, double)> poolOutline(
  Vector3 from,
  Vector3 direction,
  double angle, {
  required double groundY,
  required double reach,
  int n = 20,
}) {
  final h = from.y - groundY;
  if (h <= 0 || direction.y >= -0.05) return const [];
  // Two directions across the beam.
  final side = direction.cross(
    direction.y.abs() > 0.95 ? Vector3(1, 0, 0) : Vector3(0, 1, 0),
  )..normalize();
  final up = side.cross(direction)..normalize();
  final t = math.tan(angle.clamp(0.0, 85.0) * math.pi / 180);
  return [
    for (var i = 0; i < n; i++)
      () {
        final a = i * 2 * math.pi / n;
        final ray = (direction + (side * math.cos(a) + up * math.sin(a)) * t)
          ..normalize();
        // (A ray that does not come down, or comes down too far off:
        // held at the light's reach.)
        var d = ray.y < -1e-3 ? h / -ray.y : reach;
        if (d > reach) d = reach;
        return (from.x + ray.x * d, from.z + ray.z * d);
      }(),
  ];
}

/// The pool of [light] on the ground at [groundY], as a node at the
/// light's foot (its own colour and strength are its surface's colour:
/// [poolColour]). Null: the beam does not reach the ground.
Node? lightPoolNode(SpotLight light, {double groundY = 0}) {
  const n = 20;
  final reach = light.range * 1.5;
  final outer = poolOutline(
    light.position,
    light.direction,
    light.outer,
    groundY: groundY,
    reach: reach,
    n: n,
  );
  if (outer.isEmpty) return null;
  final inner = poolOutline(
    light.position,
    light.direction,
    math.min(light.inner, light.outer * 0.9),
    groundY: groundY,
    reach: reach,
    n: n,
  );
  final fx = light.position.x, fz = light.position.z;
  final pos = <double>[], col = <int>[];
  var cx = 0.0, cz = 0.0;
  for (final (x, z) in inner) {
    cx += x / n;
    cz += z / n;
  }
  pos.addAll([cx - fx, poolLift, cz - fz]);
  col.add(0xFFFFFFFF);
  for (final (x, z) in inner) {
    pos.addAll([x - fx, poolLift, z - fz]);
    col.add(0xFFFFFFFF);
  }
  for (final (x, z) in outer) {
    pos.addAll([x - fx, poolLift, z - fz]);
    col.add(0xFF000000);
  }
  final idx = <int>[];
  void tri(int a, int b, int c) {
    // (Facing up, whichever way the outline went round.)
    final ax = pos[a * 3], az = pos[a * 3 + 2];
    final up =
        (pos[b * 3 + 2] - az) * (pos[c * 3] - ax) -
        (pos[b * 3] - ax) * (pos[c * 3 + 2] - az);
    idx.addAll(up >= 0 ? [a, b, c] : [a, c, b]);
  }

  for (var i = 0; i < n; i++) {
    final j = (i + 1) % n;
    tri(0, 1 + i, 1 + j);
    tri(1 + i, 1 + n + i, 1 + n + j);
    tri(1 + i, 1 + n + j, 1 + j);
  }
  final count = pos.length ~/ 3;
  return Node(
    name: 'light_pool',
    position: Vector3(fx, groundY, fz),
    mesh: Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList([
        for (var i = 0; i < count; i++) ...[0.0, 1.0, 0.0],
      ]),
      uvs: Float32List(count * 2),
      indices: Uint32List.fromList(idx),
      colors: Uint32List.fromList(col),
    ),
    material: Surface(
      color: poolColour(light, groundY: groundY),
      lit: false,
      clear: poolClear,
      name: 'light_pool',
    ),
  );
}

/// The colour a pool adds in its middle: the light's, times its
/// strength on the ground under its beam.
int poolColour(SpotLight light, {double groundY = 0}) {
  final h = light.position.y - groundY;
  final d = light.direction.y < -1e-3 ? h / -light.direction.y : light.range;
  final r = d / light.range;
  final k = (light.intensity / (1 + 4 * r * r) * poolShare).clamp(0.0, 1.0);
  int ch(int sh) => (((light.color >> sh) & 255) * k).round().clamp(0, 255);
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}
