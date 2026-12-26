// Writes room_kit's scrap_parts.g.dart: the Car Creator's own door,
// bonnet, wing, bumper and wheel as small coloured shapes, for the junk
// heaps of the Room Creator (scrap_props.dart; room_kit cannot build a
// car itself: car_kit stands on it). Run it again when those parts
// change:
//
//   flutter test tool/scrap_parts_test.dart
import 'dart:io';
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';

const _kinds = <String, List<String>>{
  'door': ['door.right'],
  'bonnet': ['bonnet'],
  'wing': ['wing.right'],
  'bumper': ['bumper.front'],
  'wheel': ['wheel.front.right'],
};

void main() {
  test('scrap parts', () {
    const paint = 0xFFFF00FF;
    final car = buildCarModel(
      CarKit.repair(
        CarDesign(
          name: 'parts',
          parts: {'body': 'hotHatch', 'wear': 'showroom'},
          colors: {'paint': paint},
        ),
      ),
    );
    final out = StringBuffer('''
// Written by car_kit's tool/scrap_parts_test.dart: do not edit.

/// The Car Creator's parts a junk heap is made of, each about its own
/// middle: its corners (millimetres, x y z) and, by what a face is made
/// of (0 the car's paint, 1 rubber and dark plastic, 2 bare metal,
/// 3 pale: lamps, lettering), its triangles.
const scrapParts = <String, (List<int>, List<List<int>>)>{
''');
    for (final e in _kinds.entries) {
      final at = <String, int>{};
      final pos = <int>[];
      final tris = [<int>[], <int>[], <int>[], <int>[]];
      final raw = <(List<List<double>>, List<int>)>[];
      final lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
      for (final c in car.pieces) {
        if (!e.value.any((p) => c.name == p || c.name.startsWith('$p.'))) {
          continue;
        }
        if (c.stage != 0 || c.glass || c.tint != null || c.plastic) continue;
        final m = c.mesh;
        for (var t = 0; t + 2 < m.indices.length; t += 3) {
          final v = <List<double>>[];
          final uv = <(double, double)>[];
          for (var k = 0; k < 3; k++) {
            final i = m.indices[t + k];
            v.add([
              m.positions[i * 3] + c.position.x,
              m.positions[i * 3 + 1] + c.position.y,
              m.positions[i * 3 + 2] + c.position.z,
            ]);
            uv.add((m.uvs[i * 2], m.uvs[i * 2 + 1]));
          }
          // (What most of the face is, not one point of it: a seam or a
          // handle across a panel does not make half of it black.)
          final s = car.pageSize;
          final votes = [0, 0, 0, 0];
          const steps = 7;
          for (var i = 0; i < steps; i++) {
            for (var j = 0; i + j < steps; j++) {
              final f = (i + 1 / 3) / steps, g = (j + 1 / 3) / steps;
              final e0 = 1 - f - g;
              final u = uv[0].$1 * e0 + uv[1].$1 * f + uv[2].$1 * g;
              final w = uv[0].$2 * e0 + uv[1].$2 * f + uv[2].$2 * g;
              final px =
                  car.page![(w * s).floor().clamp(0, s - 1) * s +
                      (u * s).floor().clamp(0, s - 1)];
              final r = px >> 16 & 255, gr = px >> 8 & 255, b = px & 255;
              final top = math.max(r, math.max(gr, b));
              votes[r > gr + 40 && b > gr + 40
                  ? 0
                  : top < 80
                  ? 1
                  : top < 190
                  ? 2
                  : 3]++;
            }
          }
          raw.add((v, votes));
          for (final q in v) {
            for (var a = 0; a < 3; a++) {
              lo[a] = math.min(lo[a], q[a]);
              hi[a] = math.max(hi[a], q[a]);
            }
          }
        }
      }
      expect(raw, isNotEmpty, reason: e.key);
      // (Triangles side by side in one flat face vote together: a door's
      // edge is one colour, not a row of teeth.)
      final group = [for (var i = 0; i < raw.length; i++) i];
      int root(int i) => group[i] == i ? i : group[i] = root(group[i]);
      List<double> normal(List<List<double>> v) {
        final a = [for (var k = 0; k < 3; k++) v[1][k] - v[0][k]];
        final b = [for (var k = 0; k < 3; k++) v[2][k] - v[0][k]];
        final n = [
          a[1] * b[2] - a[2] * b[1],
          a[2] * b[0] - a[0] * b[2],
          a[0] * b[1] - a[1] * b[0],
        ];
        final l = math.sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
        return [for (final x in n) l < 1e-12 ? 0 : x / l];
      }

      String key(List<double> p) => p.map((x) => (x * 1000).round()).join(' ');
      final sides = <String, List<int>>{};
      for (final (i, (v, _)) in raw.indexed) {
        for (var k = 0; k < 3; k++) {
          final e = [key(v[k]), key(v[(k + 1) % 3])]..sort();
          (sides[e.join('|')] ??= []).add(i);
        }
      }
      for (final near in sides.values) {
        for (final j in near.skip(1)) {
          final a = normal(raw[near.first].$1), b = normal(raw[j].$1);
          if (a[0] * b[0] + a[1] * b[1] + a[2] * b[2] > 0.985) {
            group[root(j)] = root(near.first);
          }
        }
      }
      final total = <int, List<int>>{};
      for (final (i, (_, votes)) in raw.indexed) {
        final t = total[root(i)] ??= [0, 0, 0, 0];
        for (var k = 0; k < 4; k++) {
          t[k] += votes[k];
        }
      }
      int slotOf(int i) {
        final t = total[root(i)]!;
        // (A face with a good part of paint on it is painted.)
        if (t[0] * 4 >= t.reduce((a, b) => a + b)) return 0;
        var slot = 1;
        for (var k = 2; k < 4; k++) {
          if (t[k] > t[slot]) slot = k;
        }
        return slot;
      }

      for (final (ri, (v, _)) in raw.indexed) {
        final slot = slotOf(ri);
        final idx = <int>[];
        for (final q in v) {
          final p = [
            for (var a = 0; a < 3; a++)
              ((q[a] - (lo[a] + hi[a]) / 2) * 1000).round(),
          ];
          idx.add(
            at.putIfAbsent('$p', () {
              pos.addAll(p);
              return pos.length ~/ 3 - 1;
            }),
          );
        }
        if (idx[0] == idx[1] || idx[1] == idx[2] || idx[0] == idx[2]) continue;
        tris[slot].addAll(idx);
      }
      out.writeln("  '${e.key}': ($pos, $tris),");
      // ignore: avoid_print
      print(
        'PART ${e.key}: ${[for (final t in tris) t.length ~/ 3]} triangles, '
        'size ${[for (var a = 0; a < 3; a++) (hi[a] - lo[a]).toStringAsFixed(2)]}',
      );
    }
    out.writeln('};');
    File('../room_kit/lib/src/scrap_parts.g.dart')
        .writeAsStringSync(out.toString());
  });
}
