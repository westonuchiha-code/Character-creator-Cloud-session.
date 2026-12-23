// The painted look's light on the model: where the base set's facets
// are flat planes, each with its own baked light, the painted look
// rounds the light over them (corners that meet share one), as the
// consoles after the PS1 shaded their models. The shape is untouched:
// only the normals and the light baked into the corners change.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../mesh.dart';

/// Rounds the light of [m] in place: corners at the same place whose
/// planes meet at less than [crease] degrees take the planes' shared
/// normal and its baked light ([facetShade]); sharper edges (a sole, a
/// hem, a spike of hair) stay edges.
void smoothFacetLight(FacetMesh m, {double crease = 62}) {
  final mesh = m.mesh;
  final pos = mesh.positions, nor = mesh.normals, col = mesh.colors;
  final count = pos.length ~/ 3;
  if (count == 0) return;
  // Corners by place, to a tenth of a millimetre.
  final groups = <int, List<int>>{};
  int q(double v) => (v * 10000).round() + 0x8000;
  for (var i = 0; i < count; i++) {
    final key =
        (q(pos[i * 3]) & 0xFFFFF) |
        ((q(pos[i * 3 + 1]) & 0xFFFFF) << 20) |
        ((q(pos[i * 3 + 2]) & 0xFFFFF) << 40);
    (groups[key] ??= []).add(i);
  }
  final limit = math.cos(crease * math.pi / 180);
  final out = Float32List.fromList(nor);
  for (final g in groups.values) {
    if (g.length < 2) continue;
    for (final i in g) {
      final nx = nor[i * 3], ny = nor[i * 3 + 1], nz = nor[i * 3 + 2];
      var sx = 0.0, sy = 0.0, sz = 0.0;
      // (Each plane once, however many of its triangles meet here.)
      final seen = <int>{};
      for (final j in g) {
        final ox = nor[j * 3], oy = nor[j * 3 + 1], oz = nor[j * 3 + 2];
        if (nx * ox + ny * oy + nz * oz < limit) continue;
        final k =
            ((ox * 500).round() + 512) |
            (((oy * 500).round() + 512) << 11) |
            (((oz * 500).round() + 512) << 22);
        if (!seen.add(k)) continue;
        sx += ox;
        sy += oy;
        sz += oz;
      }
      final l = math.sqrt(sx * sx + sy * sy + sz * sz);
      if (l < 1e-6) continue;
      out[i * 3] = sx / l;
      out[i * 3 + 1] = sy / l;
      out[i * 3 + 2] = sz / l;
    }
  }
  for (var i = 0; i < count; i++) {
    final flat = Vector3(nor[i * 3], nor[i * 3 + 1], nor[i * 3 + 2]);
    final round = Vector3(out[i * 3], out[i * 3 + 1], out[i * 3 + 2]);
    nor[i * 3] = round.x;
    nor[i * 3 + 1] = round.y;
    nor[i * 3 + 2] = round.z;
    if (col == null) continue;
    // (What the corner's own shade was, in the rounded light.)
    final k = facetShade(round) / facetShade(flat);
    int ch(int s) => (((col[i] >> s) & 255) * k).round().clamp(0, 255);
    col[i] = (col[i] & 0xFF000000) | (ch(16) << 16) | (ch(8) << 8) | ch(0);
  }
}
