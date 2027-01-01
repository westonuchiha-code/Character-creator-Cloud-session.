part of 'build.dart';

// Murals on a mountain road's walls built (road_mural.dart): each one mesh
// of its own (`street_mural_<street>_<number>`), a hand's breadth of quads
// following the wall, with its own see-through picture.

/// How much nearer a mural counts than it is (metres). The PS1 look moves
/// corners to whole pixels, each face's its own way: from 40 m off, at a
/// slant, the wall then comes out in front of paint 3.5 cm off it. (Measured
/// from 8 to 90 m: at 5 cm patches of wall showed in most views, at 40 cm
/// next to none; a car by the wall is nearer still.)
const _muralBias = 0.4;

/// How tall a mural's rows of quads are, about (metres).
const _muralRow = 2.0;

List<RoomPart> _muralParts(RoomDesign d, StreetNet net, [RoomRegion? only]) {
  final out = <RoomPart>[];
  for (final m in muralsOf(d)) {
    final first = m.strips.first.first;
    if (only != null &&
        !m.strips.any(
          (s) => s.any((c) => only.holds(c.x0, c.z0, regionRound + 8)),
        )) {
      continue;
    }
    final mesh = _StreetMesh();
    final rows = math.max(1, (m.look.high / _muralRow).round());
    for (final strip in m.strips) {
      for (var j = 0; j + 1 < strip.length; j++) {
        final a = strip[j], b = strip[j + 1];
        Vector3 at(MuralColumn c, double t) => Vector3(
          c.x0 + (c.x1 - c.x0) * t - first.x0,
          c.y0 + (c.y1 - c.y0) * t,
          c.z0 + (c.z1 - c.z0) * t - first.z0,
        );
        // (Facing out from its wall: the way it is read, left to right.)
        final flat = at(b, 0) - at(a, 0);
        final n = flat.cross(at(a, 1) - at(a, 0));
        if (n.length2 < 1e-9) continue;
        if (a.u > b.u) n.negate();
        n.normalize();
        for (var r = 0; r < rows; r++) {
          final t0 = r / rows, t1 = (r + 1) / rows;
          int v(MuralColumn c, double t) {
            final p = at(c, t);
            return mesh._vert(p.x, p.y, p.z, n, c.u, c.v0 + (c.v1 - c.v0) * t);
          }

          final p0 = v(a, t0), p1 = v(b, t0), p2 = v(b, t1), p3 = v(a, t1);
          mesh
            .._tri(p0, p1, p2, n)
            .._tri(p0, p2, p3, n);
        }
      }
    }
    if (mesh.isEmpty) continue;
    final st = net.streets[m.street];
    final p = RoomPart(
      muralNode(st.id, m.index),
      mesh: mesh.build(0),
      material: 'tex:${m.texture}',
      position: Vector3(first.x0, 0, first.z0),
      extras: {
        'street': 'mural',
        'of': st.id,
        'mural': m.index,
        if (m.wall != null) 'wallColour': colourHex(m.wall!),
        'depthBias': _muralBias,
      },
    );
    _skyLit(p);
    out.add(p);
  }
  return out;
}
