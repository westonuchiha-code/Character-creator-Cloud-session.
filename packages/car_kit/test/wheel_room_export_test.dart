// Every body's wheels, read back from its exported .glb: each wheel's
// `room` and `roomInside` (Cars: Tyres) are there and true. A tyre lifted
// a centimetre less than its room meets no face of the body (its arch's
// liner left out); a centimetre more, it does; the same for `roomInside`
// with the interior parts counted. All from the file alone.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)))
      as Map<String, Object?>;
}

/// A face of the file, in its space (nose +Z, the car's side along X).
typedef _Face = (Vector3, Vector3, Vector3);

/// Whether any point of [faces] (sampled every 5 mm) is inside the tyre
/// at [hub] lifted by [lift]: [reach] round its axle (X), [x0]..[x1]
/// across.
bool _meets(
  List<_Face> faces,
  Vector3 hub,
  double reach,
  double x0,
  double x1,
  double lift,
) {
  final cy = hub.y + lift;
  for (final (a, b, c) in faces) {
    if (math.max(a.x, math.max(b.x, c.x)) < x0 ||
        math.min(a.x, math.min(b.x, c.x)) > x1 ||
        math.max(a.y, math.max(b.y, c.y)) < cy - reach ||
        math.min(a.y, math.min(b.y, c.y)) > cy + reach ||
        math.max(a.z, math.max(b.z, c.z)) < hub.z - reach ||
        math.min(a.z, math.min(b.z, c.z)) > hub.z + reach) {
      continue;
    }
    final len = math.max(
      (b - a).length,
      math.max((c - a).length, (c - b).length),
    );
    final n = (len / 0.005).ceil().clamp(1, 600);
    for (var i = 0; i <= n; i++) {
      for (var k = 0; k <= n - i; k++) {
        final q = a + (b - a) * (i / n) + (c - a) * (k / n);
        if (q.x < x0 || q.x > x1 || q.y < cy) continue;
        final dy = q.y - cy, dz = q.z - hub.z;
        if (dy * dy + dz * dz < reach * reach) return true;
      }
    }
  }
  return false;
}

void main() {
  test(
    'every body: each wheel\'s room, read back, is true',
    timeout: const Timeout(Duration(minutes: 20)),
    () async {
      final report = StringBuffer();
      for (final d in CarKit.presets) {
        final glb = exportCarGlb(buildCarModel(d), look: FacetLook.clean);
        final json = _json(glb);
        final mats = [
          for (final m in (json['materials'] as List).cast<Map>())
            m['name'] as String?,
        ];
        final meshMat = [
          for (final m in (json['meshes'] as List).cast<Map>())
            mats[((m['primitives'] as List).first as Map)['material'] as int],
        ];
        final wheels =
            ((json['extras'] as Map)['tyres'] as Map)['wheels'] as Map;
        final root = (await loadGltfModel(glb, name: d.body)).node;
        final jsonNodes = (json['nodes'] as List).cast<Map>();
        final meshOf = <String, int?>{
          for (final n in jsonNodes) n['name'] as String: n['mesh'] as int?,
        };
        final body = <_Face>[], inside = <_Face>[];
        final tyres = <String, (Vector3, double, double, double)>{};
        void walk(Node n, Matrix4 parent, bool hidden, bool rolls) {
          final w = parent.multiplied(n.local);
          final hid = hidden || !n.visible;
          final name = n.name;
          final skip =
              rolls ||
              name.startsWith('wheel.') ||
              name.startsWith('tyre.') ||
              name.startsWith('caliper.') ||
              name == 'well' ||
              name.startsWith('well.');
          final m = n.mesh;
          if (m != null && !hid) {
            final p = m.positions;
            Vector3 v(int i) =>
                w.transformed3(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]));
            if (wheels.containsKey(
              name.split('.').length == 3 && name.startsWith('wheel.')
                  ? name.substring(6)
                  : '',
            )) {
              var lo = 1e9, hi = -1e9, reach = 0.0;
              final hub = w.getTranslation();
              for (var i = 0; i < p.length ~/ 3; i++) {
                final q = v(i);
                lo = math.min(lo, q.x);
                hi = math.max(hi, q.x);
                reach = math.max(
                  reach,
                  math.sqrt(
                    math.pow(q.y - hub.y, 2) + math.pow(q.z - hub.z, 2),
                  ),
                );
              }
              tyres[name.substring(6)] = (hub, reach, lo, hi);
            } else if (!skip) {
              final mat = meshMat[meshOf[name] ?? 0];
              // (The interior: the cabin's floor, walls and lining, and
              // what is skinned from the interior parts' page.)
              final list =
                  mat == 'cabin' || name == 'cabin' || name.startsWith('cabin.')
                  ? inside
                  : body;
              for (var t = 0; t + 2 < m.indices.length; t += 3) {
                list.add((
                  v(m.indices[t]),
                  v(m.indices[t + 1]),
                  v(m.indices[t + 2]),
                ));
              }
            }
          }
          for (final c in n.children) {
            walk(c, w, hid, skip);
          }
        }

        walk(root, Matrix4.identity(), false, false);
        expect(tyres.keys.toSet(), wheels.keys.toSet(), reason: d.body);
        for (final e in wheels.entries) {
          final wheel = e.value as Map;
          final room = (wheel['room'] as num).toDouble();
          final roomIn = (wheel['roomInside'] as num).toDouble();
          report.writeln('${d.body} ${e.key}: room $room, inside $roomIn');
          expect(roomIn, lessThanOrEqualTo(room), reason: d.body);
          final (hub, reach, x0, x1) = tyres[e.key]!;
          final why = '${d.body} ${e.key} room $room inside $roomIn';
          // (Below its room with the tyre a little smaller, above it a
          // little bigger: the file's floats and the sampling's step.)
          bool clear(List<_Face> f, double lift) =>
              !_meets(f, hub, reach - 0.002, x0 + 0.002, x1 - 0.002, lift);
          bool meets(List<_Face> f, double lift) =>
              _meets(f, hub, reach + 0.002, x0 - 0.002, x1 + 0.002, lift);
          if (room > 0.01) {
            expect(clear(body, room - 0.01), isTrue, reason: why);
          }
          if (room < 0.49) {
            expect(meets(body, room + 0.01), isTrue, reason: why);
          }
          final all = [...body, ...inside];
          if (roomIn > 0.01) {
            expect(clear(all, roomIn - 0.01), isTrue, reason: why);
          }
          if (roomIn < 0.49) {
            expect(meets(all, roomIn + 0.01), isTrue, reason: why);
          }
        }
      }
      // ignore: avoid_print
      print(report);
    },
  );
}
