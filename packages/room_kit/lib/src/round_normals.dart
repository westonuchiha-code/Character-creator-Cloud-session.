/// The normals of round things, worked out from their faces.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

/// Faces meeting flatter than this are one round surface.
final _creaseCos = math.cos(50 * math.pi / 180);

Vector3 _at(Float32List l, int i) =>
    Vector3(l[i * 3], l[i * 3 + 1], l[i * 3 + 2]);

/// Each triangle corner's normal: smooth across faces that meet flatter
/// than [_creaseCos], sharp elsewhere.
Float32List roundNormals(Mesh m) {
  final ix = m.indices, n = ix.length;
  final face = Float32List(n), area = Float32List(n);
  final at = <(int, int, int), List<int>>{};
  for (var t = 0; t < n; t += 3) {
    final a = _at(m.positions, ix[t]);
    var f = (_at(m.positions, ix[t + 1]) - a).cross(
      _at(m.positions, ix[t + 2]) - a,
    );
    // (Facing as its own corners say, whichever way round it is.)
    final own =
        _at(m.normals, ix[t]) +
        _at(m.normals, ix[t + 1]) +
        _at(m.normals, ix[t + 2]);
    f = f.length2 < 1e-16 ? own * 1e-9 : (f.dot(own) < 0 ? -f : f);
    area.fillRange(t, t + 3, f.length);
    if (f.length2 > 0) f.normalize();
    face.setRange(t, t + 3, f.storage);
    for (var k = 0; k < 3; k++) {
      final p = ix[t + k] * 3;
      (at[(
                (m.positions[p] * 5000).round(),
                (m.positions[p + 1] * 5000).round(),
                (m.positions[p + 2] * 5000).round(),
              )] ??=
              [])
          .add(t + k);
    }
  }
  final out = Float32List(n * 3);
  for (final corners in at.values) {
    for (final c in corners) {
      final f = c ~/ 3 * 3;
      var x = 0.0, y = 0.0, z = 0.0;
      for (final o in corners) {
        final g = o ~/ 3 * 3;
        if (face[f] * face[g] +
                face[f + 1] * face[g + 1] +
                face[f + 2] * face[g + 2] <
            _creaseCos) {
          continue;
        }
        // (A big face counts for more: a block's bevel bends, its flat
        // sides stay flat.)
        final w = area[g];
        x += face[g] * w;
        y += face[g + 1] * w;
        z += face[g + 2] * w;
      }
      final l = math.sqrt(x * x + y * y + z * z);
      final k = l < 1e-15 ? 0.0 : 1 / l;
      out[c * 3] = l < 1e-15 ? 0 : x * k;
      out[c * 3 + 1] = l < 1e-15 ? 1 : y * k;
      out[c * 3 + 2] = l < 1e-15 ? 0 : z * k;
    }
  }
  return out;
}
