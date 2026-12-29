// Reads an exported .glb back for the tests: where its drawn meshes
// cross a height.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Where the drawn meshes of [nodes] under node [at] cross height [y] of
/// [at]'s own space: each triangle's cut (its ends
/// and middle), and its node.
List<(double, double, String)> glbCuts(
  Uint8List glb,
  Map<String, Object?> json,
  int at,
  double y,
) {
  final data = ByteData.sublistView(glb);
  final bin = 20 + data.getUint32(12, Endian.little) + 8;
  final nodes = (json['nodes']! as List).cast<Map>();
  int start(Map a) {
    final v = (json['bufferViews']! as List)[a['bufferView'] as int] as Map;
    return bin +
        (v['byteOffset'] as int? ?? 0) +
        (a['byteOffset'] as int? ?? 0);
  }

  final out = <(double, double, String)>[];
  void walk(int n, double ox, double oy, double oz) {
    final node = nodes[n];
    if (n != at) {
      // (Placed only, not turned: a building's parts.)
      if (node['rotation'] != null) return;
      final t = (node['translation'] as List? ?? [0, 0, 0]).cast<num>();
      ox += t[0];
      oy += t[1];
      oz += t[2];
    }
    if (node['mesh'] case final int m) {
      for (final p
          in (((json['meshes']! as List)[m] as Map)['primitives'] as List)
              .cast<Map>()) {
        final acc = (json['accessors']! as List).cast<Map>();
        final pos = acc[(p['attributes'] as Map)['POSITION'] as int];
        final ix = acc[p['indices'] as int];
        expect(pos['componentType'], 5126);
        final p0 = start(pos),
            i0 = start(ix),
            wide = ix['componentType'] == 5125;
        (double, double, double) corner(int k) {
          final v = wide
              ? data.getUint32(i0 + k * 4, Endian.little)
              : data.getUint16(i0 + k * 2, Endian.little);
          double f(int c) =>
              data.getFloat32(p0 + v * 12 + c * 4, Endian.little);
          return (f(0) + ox, f(1) + oy, f(2) + oz);
        }

        for (var k = 0; k + 2 < (ix['count'] as int); k += 3) {
          final c = [corner(k), corner(k + 1), corner(k + 2)];
          final on = <(double, double)>[];
          for (var i = 0; i < 3; i++) {
            final a = c[i], b = c[(i + 1) % 3];
            if ((a.$2 < y) == (b.$2 < y)) continue;
            final f = (y - a.$2) / (b.$2 - a.$2);
            on.add((a.$1 + (b.$1 - a.$1) * f, a.$3 + (b.$3 - a.$3) * f));
          }
          if (on.length == 2) {
            for (final f in [0.0, 0.5, 1.0]) {
              out.add((
                on[0].$1 + (on[1].$1 - on[0].$1) * f,
                on[0].$2 + (on[1].$2 - on[0].$2) * f,
                '${node['name']}',
              ));
            }
          }
        }
      }
    }
    for (final c in node['children'] as List? ?? const []) {
      walk(c as int, ox, oy, oz);
    }
  }

  walk(at, 0, 0, 0);
  return out;
}
