// The poke-through check's own workings (equip_check.dart): a ball over a
// smaller one covers it; over a bigger one, every point comes through
// by the difference; the open edge of a cut ball is found.
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// A faceted ball of radius [r] (three corners a triangle), all on the
/// chest, without the triangles [drop] says.
(Float32List, Float32List, Uint32List, Uint16List, Float32List) _ball(
  double r, {
  bool Function(Vector3 middle)? drop,
}) {
  final m = sphereMesh(r, segments: 16, rings: 10);
  final p = <double>[], n = <double>[];
  for (var t = 0; t < m.indices.length ~/ 3; t++) {
    final c = [for (var k = 0; k < 3; k++) m.indices[t * 3 + k]];
    final at = [
      for (final i in c)
        Vector3(
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
        ),
    ];
    final mid = (at[0] + at[1] + at[2]) / 3;
    if (drop?.call(mid) ?? false) continue;
    final f = (at[1] - at[0]).cross(at[2] - at[0])..normalize();
    if (f.dot(mid) < 0) f.negate();
    for (final v in at) {
      p.addAll([v.x, v.y, v.z]);
      n.addAll([f.x, f.y, f.z]);
    }
  }
  final count = p.length ~/ 3;
  final joints = Uint16List(count * 4);
  final weights = Float32List(count * 4);
  for (var i = 0; i < count; i++) {
    joints[i * 4] = FJ.chest;
    weights[i * 4] = 1;
  }
  return (
    Float32List.fromList(p),
    Float32List.fromList(n),
    Uint32List.fromList([for (var i = 0; i < count; i++) i]),
    joints,
    weights,
  );
}

PosedSurface _surface(
  (Float32List, Float32List, Uint32List, Uint16List, Float32List) b,
) => PosedSurface(b.$1, b.$2, b.$3, b.$4, b.$5);

PosedPoints _points(
  (Float32List, Float32List, Uint32List, Uint16List, Float32List) b,
) => PosedPoints(b.$1, b.$4, b.$5, b.$2);

void main() {
  test('a ball covers a smaller one', () {
    final r = pokeThrough(_surface(_ball(0.1)), _points(_ball(0.09)));
    expect(r.points, greaterThan(50));
    expect(r.poked, 0);
  });

  test('a bigger one comes through it, by the difference', () {
    final r = pokeThrough(_surface(_ball(0.1)), _points(_ball(0.11)));
    expect(r.poked, r.points);
    expect(r.deepest, closeTo(0.01, 0.004));
  });

  test('the open edge of a cut ball', () {
    final cut = _ball(0.1, drop: (m) => m.y > 0.05);
    final rim = rimTriangles(cut.$1, cut.$2, cut.$3);
    final n = cut.$3.length ~/ 3;
    for (var t = 0; t < n; t++) {
      final y = (cut.$1[t * 9 + 1] + cut.$1[t * 9 + 4] + cut.$1[t * 9 + 7]) / 3;
      if (y < -0.04) expect(rim[t], 0, reason: 'triangle $t at $y');
    }
    expect(rim.where((v) => v == 1), isNotEmpty);
  });

  test('clashes are listed both ways', () {
    for (final (over, under) in equipClashes) {
      expect(over, isNot(under));
    }
    expect(equipClashes.toSet().length, equipClashes.length);
  });
}
