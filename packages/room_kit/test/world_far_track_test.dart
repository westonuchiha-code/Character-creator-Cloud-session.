// A race track on the ground in a world's light versions
// (WORLD_FORMAT.md, "The light versions"): along the whole track its road
// is in the far tiles and the far blocks, over the light land there; its
// barriers and gantry stand; its colours are the full tile's, by day, at
// dusk and at night.
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'far_track_area.dart';
import 'world_files.dart';

/// The highest of [meshes] ([at]: where they stand) over ([x], [z]):
/// its height and its colour (linear, 0 to 1), or null.
(double, List<double>)? _over(
  List<(ReadMesh, Vector3)> meshes,
  double x,
  double z,
) {
  (double, List<double>)? best;
  for (final (m, at) in meshes) {
    final p = m.positions, px = x - at.x, pz = z - at.z;
    for (var t = 0; t + 2 < m.indices.length; t += 3) {
      final a = m.indices[t], b = m.indices[t + 1], c = m.indices[t + 2];
      final ax = p[a * 3], az = p[a * 3 + 2], bx = p[b * 3], bz = p[b * 3 + 2];
      final cx = p[c * 3], cz = p[c * 3 + 2];
      final den = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz);
      if (den.abs() < 1e-9) continue;
      final u = ((bz - cz) * (px - cx) + (cx - bx) * (pz - cz)) / den;
      final w = ((cz - az) * (px - cx) + (ax - cx) * (pz - cz)) / den;
      final q = 1 - u - w;
      if (u < -1e-6 || w < -1e-6 || q < -1e-6) continue;
      final y = p[a * 3 + 1] * u + p[b * 3 + 1] * w + p[c * 3 + 1] * q;
      if (best != null && y <= best.$1) continue;
      best = (
        y,
        [
          for (var k = 0; k < 3; k++)
            (m.colours[a * 4 + k] * u +
                    m.colours[b * 4 + k] * w +
                    m.colours[c * 4 + k] * q) /
                65535,
        ],
      );
    }
  }
  return best;
}

double _luma(List<double> c) => c[0] * 0.3 + c[1] * 0.6 + c[2] * 0.1;

void main() {
  test('a track on the ground is in the far tiles and blocks', () {
    final d = withTimeOfDay(farTrackArea(), DayTime.day);
    final l = trackLinesOf(d).single;
    expect(trackProblem(d, d.tracks.single), isNull);
    final ratio = <String, double>{};
    final world = WorldFiles(d, times: const ['dusk', 'night']);
    for (final time in const [null, 'dusk', 'night']) {
      List<(ReadMesh, Vector3)> read(
        List<Map> entries,
        String Function(Map) f,
      ) {
        return [
          for (final t in entries)
            for (final m in readMeshes(
              time == null
                  ? world.files['${f(t)}.glb']!
                  : worldTileAt(
                      world.files['${f(t)}.glb']!,
                      world.files['${f(t)}.$time.glb']!,
                    ),
            ))
              (
                m,
                Vector3(
                  ((t['at'] as List)[0] as num).toDouble(),
                  0,
                  ((t['at'] as List)[2] as num).toDouble(),
                ),
              ),
        ];
      }

      final far = {
        'tile': read(world.tiles, (t) => 'tiles/${t['id']}.far'),
        'block': read(
          (world.map['farBlocks']! as List).cast<Map>(),
          (t) => 'far/${t['id']}',
        ),
      };
      for (final MapEntry(key: kind, value: meshes) in far.entries) {
        final track = [
          for (final e in meshes)
            if (e.$1.node == 'far_track') e,
        ];
        final land = [
          for (final e in meshes)
            if (e.$1.node == 'far') e,
        ];
        var hidden = 0, seen = 0;
        for (var s = 2.0; s < l.length; s += 3) {
          final q = l.sampleAt(s);
          if (q.gap) continue;
          for (final o in [-q.width * 0.45, 0.0, q.width * 0.45]) {
            final (x, y, z) = q.at(o);
            final road = _over(track, x, z);
            expect(road, isNotNull, reason: '$kind $time at $s');
            // (Under the gantry its beam is the highest.)
            if (road!.$1 > y + 4) continue;
            expect(road.$1, closeTo(y, kind == 'tile' ? 1.2 : 5));
            seen++;
            if (_over(land, x, z)!.$1 > road.$1) hidden++;
          }
        }
        // (The road over the light land, all of it.)
        expect(seen, greaterThan(300));
        expect(hidden, 0, reason: '$kind $time');
        expect(
          track.fold(0, (n, e) => n + e.$1.triangles) / l.length,
          lessThan(kind == 'tile' ? 5 : 2.5),
        );
      }
      // (As bright as the full tiles' own road, its picture's share out.)
      final full = read(world.tiles, (t) => 'tiles/${t['id']}');
      final own = <double>[], light = <double>[];
      for (var s = 20.0; s < l.length; s += 40) {
        final q = l.sampleAt(s);
        if (q.gap || q.lift > 0) continue;
        final (x, _, z) = q.at(1.0);
        final a = _over(
          [
            for (final e in full)
              if (e.$1.node.contains('_surface_')) e,
          ],
          x,
          z,
        );
        final b = _over(
          [
            for (final e in far['tile']!)
              if (e.$1.node == 'far_track') e,
          ],
          x,
          z,
        );
        if (a == null || b == null) continue;
        own.add(_luma(a.$2));
        light.add(_luma(b.$2));
      }
      double mean(List<double> v) => v.reduce((a, b) => a + b) / v.length;
      ratio[time ?? 'day'] = mean(light) / mean(own);
    }
    // (The same share at every time: it darkens as the full tile does.)
    expect(ratio['dusk']! / ratio['day']!, closeTo(1, 0.12));
    expect(ratio['night']! / ratio['day']!, closeTo(1, 0.2));
  }, timeout: const Timeout(Duration(minutes: 6)));
}
