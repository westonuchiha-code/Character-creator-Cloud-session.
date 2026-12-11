// Which pieces of a weapon make its flush-check misses
// (test/weapon_flush_test.dart): per design, the wrong pixels by the
// piece shown and the piece really in front, the pieces that cut through
// each other (length of the cut) and the ones lying flat on each other.
//
//   WEAPONS=kopis,twinFang flutter test tool/weapon_flush_blame_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('blame', () async {
    final only = Platform.environment['WEAPONS']?.split(',');
    for (final t in weaponTypes) {
      if (only != null && !only.contains(t.id)) continue;
      final m = buildWeaponModel(WeaponDesign(t.id))!;
      final w = await instantiateWeapon(m);
      final scene = Scene(sky: 0xFF000000)..root.add(w.node);
      String piece(int tri) => tri < m.trianglePieces.length
          ? '${m.pieces[m.trianglePieces[tri]]}#${m.trianglePieces[tri]}'
          : '?';
      final pairs = <String, int>{};
      final r = flushCheck(
        t.id,
        scene,
        subject: w.node,
        blame: (s, n) {
          final k = '${piece(s.triangle)} <- ${piece(n.triangle)}';
          pairs[k] = (pairs[k] ?? 0) + 1;
        },
      );
      // Coplanar by piece: one node per piece.
      final split = Node(name: 'split');
      // (Clear triangles are double sided, as drawn: a piece's clear
      // ones apart, '(clear)'.)
      bool clear(int i) => m.clear.any((c) => i >= c.$1 && i < c.$1 + c.$2);
      final byPiece = <(int, bool), List<int>>{};
      for (var i = 0; i < m.triangleCount; i++) {
        final pc = i < m.trianglePieces.length ? m.trianglePieces[i] : -1;
        (byPiece[(pc, clear(i))] ??= []).add(i);
      }
      for (final e in byPiece.entries) {
        final (pc, cl) = e.key;
        split.add(
          Node(
            name:
                '${pc < 0 ? '?' : '${m.pieces[pc]}#$pc'}${cl ? '(clear)' : ''}',
            mesh: _sub(m.mesh, e.value),
            // (As the test counts it: the whole weapon double sided when
            // any of it is.)
            material: Surface(doubleSided: m.clear.isNotEmpty),
          ),
        );
      }
      final cop = coplanarLayers(split);
      final cuts = _cuts(m);
      final b = StringBuffer('== $r\n');
      for (final e
          in (pairs.entries.toList()
                ..sort((a, c) => c.value.compareTo(a.value)))
              .take(10)) {
        b.writeln('  px ${e.value}\t${e.key}');
      }
      for (final e
          in (cuts.entries.toList()..sort((a, c) => c.value.compareTo(a.value)))
              .take(10)) {
        final at = _at[e.key]!.$2;
        b.writeln(
          '  cut ${(e.value * 100).toStringAsFixed(1)} cm\t${e.key}  near '
          '(${(at.x * 1000).round()}, ${(at.y * 1000).round()}, '
          '${(at.z * 1000).round()}) mm',
        );
      }
      for (final e in cop.entries) {
        b.writeln('  flat ${(e.value * 1e4).toStringAsFixed(1)} cm2\t${e.key}');
      }
      // ignore: avoid_print
      print(b);
      w.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}

Mesh _sub(Mesh m, List<int> tris) {
  final idx = Uint32List(tris.length * 3);
  for (var i = 0; i < tris.length; i++) {
    for (var k = 0; k < 3; k++) {
      idx[i * 3 + k] = m.indices[tris[i] * 3 + k];
    }
  }
  return Mesh(
    positions: m.positions,
    normals: m.normals,
    uvs: m.uvs,
    indices: idx,
  );
}

Vector3? _lastCut;
final _at = <String, (double, Vector3)>{};

/// Length (m) of the lines where triangles of two pieces cut through
/// each other, by pair of pieces.
Map<String, double> _cuts(WeaponModel m) {
  final p = m.mesh.positions, ix = m.mesh.indices;
  final n = m.triangleCount;
  Vector3 v(int t, int k) {
    final i = ix[t * 3 + k] * 3;
    return Vector3(p[i], p[i + 1], p[i + 2]);
  }

  final lo = <Vector3>[], hi = <Vector3>[];
  for (var t = 0; t < n; t++) {
    final a = v(t, 0), b = v(t, 1), c = v(t, 2);
    lo.add(
      Vector3(
        math.min(a.x, math.min(b.x, c.x)),
        math.min(a.y, math.min(b.y, c.y)),
        math.min(a.z, math.min(b.z, c.z)),
      ),
    );
    hi.add(
      Vector3(
        math.max(a.x, math.max(b.x, c.x)),
        math.max(a.y, math.max(b.y, c.y)),
        math.max(a.z, math.max(b.z, c.z)),
      ),
    );
  }
  int pc(int t) => t < m.trianglePieces.length ? m.trianglePieces[t] : -1;
  final out = <String, double>{};
  final order = List<int>.generate(n, (i) => i)
    ..sort((a, b) => lo[a].x.compareTo(lo[b].x));
  for (var oi = 0; oi < n; oi++) {
    final i = order[oi];
    for (var oj = oi + 1; oj < n; oj++) {
      final j = order[oj];
      if (lo[j].x > hi[i].x) break;
      if (pc(i) == pc(j)) continue;
      if (lo[j].y > hi[i].y || lo[i].y > hi[j].y) continue;
      if (lo[j].z > hi[i].z || lo[i].z > hi[j].z) continue;
      final len = _cut(v(i, 0), v(i, 1), v(i, 2), v(j, 0), v(j, 1), v(j, 2));
      if (len <= 1e-5) continue;
      _lastCut = (v(j, 0) + v(j, 1) + v(j, 2))..scale(1 / 3);
      final ka = '${m.pieces[pc(i)]}#${pc(i)}';
      final kb = '${m.pieces[pc(j)]}#${pc(j)}';
      final key = ka.compareTo(kb) <= 0 ? '$ka X $kb' : '$kb X $ka';
      out[key] = (out[key] ?? 0) + len;
      if (len > (_at[key]?.$1 ?? 0)) _at[key] = (len, _lastCut!);
    }
  }
  return out;
}

/// Length of triangle a∩b, counting only true crossings (b's corners
/// clearly on both sides of a's plane and the reverse).
double _cut(
  Vector3 a0,
  Vector3 a1,
  Vector3 a2,
  Vector3 b0,
  Vector3 b1,
  Vector3 b2,
) {
  const eps = 1e-4;
  final seg = _planeSeg(a0, a1, a2, b0, b1, b2, eps);
  if (seg == null) return 0;
  final seg2 = _planeSeg(b0, b1, b2, a0, a1, a2, eps);
  if (seg2 == null) return 0;
  // Clip seg (in a's plane, inside b) to triangle a.
  final na = (a1 - a0).cross(a2 - a0);
  var s0 = seg.$1, s1 = seg.$2;
  var t0 = 0.0, t1 = 1.0;
  final d = s1 - s0;
  for (final (p, q) in [(a0, a1), (a1, a2), (a2, a0)]) {
    final inward = na.cross(q - p);
    final f0 = (s0 - p).dot(inward);
    final fd = d.dot(inward);
    if (fd.abs() < 1e-14) {
      if (f0 < 0) return 0;
      continue;
    }
    final tt = -f0 / fd;
    if (fd > 0) {
      t0 = math.max(t0, tt);
    } else {
      t1 = math.min(t1, tt);
    }
    if (t0 >= t1) return 0;
  }
  return d.length * (t1 - t0);
}

(Vector3, Vector3)? _planeSeg(
  Vector3 a0,
  Vector3 a1,
  Vector3 a2,
  Vector3 b0,
  Vector3 b1,
  Vector3 b2,
  double eps,
) {
  final nn = (a1 - a0).cross(a2 - a0);
  final l = nn.length;
  if (l < 1e-12) return null;
  nn.scale(1 / l);
  final bs = [b0, b1, b2];
  final ds = [for (final b in bs) (b - a0).dot(nn)];
  if (!ds.any((x) => x > eps) || !ds.any((x) => x < -eps)) return null;
  final pts = <Vector3>[];
  for (var k = 0; k < 3; k++) {
    final p = bs[k], q = bs[(k + 1) % 3];
    final dp = ds[k], dq = ds[(k + 1) % 3];
    if ((dp > 0) != (dq > 0) && (dp - dq).abs() > 1e-14) {
      pts.add(p + (q - p) * (dp / (dp - dq)));
    }
  }
  if (pts.length < 2) return null;
  return (pts[0], pts[1]);
}
