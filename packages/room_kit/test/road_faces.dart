// What the road tests measure on an exported .glb read back: how high its
// faces are anywhere, and its road data.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Matrix4, Node, Vector3, loadGltf;
import 'package:room_kit/room_kit.dart';

/// The upward faces of the meshes in a read-back .glb whose names [name]
/// takes, to ask how high they are anywhere.
class RoadFaces {
  /// [flat]: how level a face must be to count (its normal's height: 0,
  /// every one but upright ones).
  RoadFaces(Node root, bool Function(String) name, {double flat = 0.3}) {
    void walk(Node n, Matrix4 parent) {
      // (The broken rails' pieces, hidden till a game puts them somewhere.)
      if (n.name == 'rail_pieces') return;
      final world = parent * n.local;
      final m = n.mesh;
      if (m != null && name(n.name)) {
        for (var i = 0; i + 2 < m.indices.length; i += 3) {
          Vector3 at(int k) {
            final v = m.indices[i + k] * 3;
            return world.transformed3(
              Vector3(m.positions[v], m.positions[v + 1], m.positions[v + 2]),
            );
          }

          final a = at(0), b = at(1), c = at(2);
          final up = (b - a).cross(c - a);
          if (up.y.abs() < 1e-7 || up.y.abs() / up.length < flat) continue;
          _tris.add((a, b, c));
          final t = _tris.length - 1;
          for (
            var x = _k([a.x, b.x, c.x], math.min);
            x <= _k([a.x, b.x, c.x], math.max);
            x++
          ) {
            for (
              var z = _k([a.z, b.z, c.z], math.min);
              z <= _k([a.z, b.z, c.z], math.max);
              z++
            ) {
              (_at[(x, z)] ??= []).add(t);
            }
          }
        }
      }
      for (final c in n.children) {
        walk(c, world);
      }
    }

    walk(root, Matrix4.identity());
  }
  final _tris = <(Vector3, Vector3, Vector3)>[];
  final _at = <(int, int), List<int>>{};
  static int _k(List<double> v, double Function(double, double) f) =>
      v.reduce(f).floor();

  /// The widest hair of daylight between two faces that touch: how far a
  /// corner of one lies over or under another it stands on.
  double get crack {
    var worst = 0.0;
    for (final (a, b, c) in _tris) {
      for (final p in [a, b, c]) {
        final hi = _over(p.x, p.z, math.max), lo = _over(p.x, p.z, math.min);
        worst = math.max(worst, hi! - lo!);
      }
    }
    return worst;
  }

  /// Every face's height over ([x], [z]).
  List<double> all(double x, double z) {
    final out = <double>[];
    _over(x, z, (_, y) {
      out.add(y);
      return y;
    });
    return out;
  }

  /// The highest face over ([x], [z]) (null: none).
  double? top(double x, double z) => _over(x, z, math.max);

  double? _over(double x, double z, double Function(double, double) pick) {
    double? best;
    for (final t in _at[(x.floor(), z.floor())] ?? const <int>[]) {
      final (a, b, c) = _tris[t];
      final den = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
      if (den.abs() < 1e-12) continue;
      final u = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / den;
      final v = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / den;
      final w = 1 - u - v;
      if (u < -1e-4 || v < -1e-4 || w < -1e-4) continue;
      final y = u * a.y + v * b.y + w * c.y;
      best = pick(best ?? y, y);
    }
    return best;
  }
}

Future<({Node node, List<Map> roads, Map json})> exportedRoads(
  RoomDesign d,
) async {
  final Uint8List glb = exportRoomGlb(d);
  final j = glbJson(glb);
  return (
    node: await loadGltf(glb),
    roads: ((j['extras']! as Map)['roads'] as List? ?? const []).cast<Map>(),
    json: j,
  );
}
