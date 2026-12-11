// Where a hair style's locks physically cut through each other or
// through the head (no draw order can fix those): every pair of
// triangles that intersect, hair with hair (not touching each other at a
// corner) and hair with the head, on Juno, Kei, Bo and Rookie 2 and on
// heads at the shape sliders' ends. Prints counts per style and, with
// LIST, where each crossing is (head heights from the chin's centre).
//
//   flutter test tool/hair_intersect_test.dart --dart-define=ONLY=bob
//       (--dart-define=LIST=1)
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/sort_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Tri = (Vector3, Vector3, Vector3, int);

List<_Tri> _tris(Mesh m, int tag) {
  final p = m.positions, ix = m.indices;
  Vector3 v(int i) => Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
  return [
    for (var t = 0; t < ix.length ~/ 3; t++)
      (v(ix[t * 3]), v(ix[t * 3 + 1]), v(ix[t * 3 + 2]), tag * 100000 + t),
  ];
}

bool _segTri(Vector3 p, Vector3 q, _Tri t) {
  const eps = 1e-7;
  final d = q - p;
  final e1 = t.$2 - t.$1, e2 = t.$3 - t.$1;
  final h = d.cross(e2);
  final a = e1.dot(h);
  if (a.abs() < 1e-12) return false;
  final f = 1 / a, s = p - t.$1;
  final u = f * s.dot(h);
  if (u < eps || u > 1 - eps) return false;
  final qq = s.cross(e1);
  final v = f * d.dot(qq);
  if (v < eps || u + v > 1 - eps) return false;
  final w = f * e2.dot(qq);
  return w > eps && w < 1 - eps;
}

bool _cross(_Tri a, _Tri b) {
  // (Touching at a corner is how pieces join, not a crossing.)
  for (final x in [a.$1, a.$2, a.$3]) {
    for (final y in [b.$1, b.$2, b.$3]) {
      if ((x - y).length2 < 1e-10) return false;
    }
  }
  return _segTri(a.$1, a.$2, b) ||
      _segTri(a.$2, a.$3, b) ||
      _segTri(a.$3, a.$1, b) ||
      _segTri(b.$1, b.$2, a) ||
      _segTri(b.$2, b.$3, a) ||
      _segTri(b.$3, b.$1, a);
}

(Vector3, Vector3) _box(_Tri t) {
  final lo = Vector3.copy(t.$1)
    ..x = [t.$1.x, t.$2.x, t.$3.x].reduce((a, b) => a < b ? a : b)
    ..y = [t.$1.y, t.$2.y, t.$3.y].reduce((a, b) => a < b ? a : b)
    ..z = [t.$1.z, t.$2.z, t.$3.z].reduce((a, b) => a < b ? a : b);
  final hi = Vector3.copy(t.$1)
    ..x = [t.$1.x, t.$2.x, t.$3.x].reduce((a, b) => a > b ? a : b)
    ..y = [t.$1.y, t.$2.y, t.$3.y].reduce((a, b) => a > b ? a : b)
    ..z = [t.$1.z, t.$2.z, t.$3.z].reduce((a, b) => a > b ? a : b);
  return (lo, hi);
}

List<(int, int)> _pairs(List<_Tri> a, List<_Tri>? b) {
  final out = <(int, int)>[];
  final ba = [for (final t in a) _box(t)];
  final bb = b == null ? ba : [for (final t in b) _box(t)];
  final other = b ?? a;
  for (var i = 0; i < a.length; i++) {
    for (var j = b == null ? i + 1 : 0; j < other.length; j++) {
      final (l1, h1) = ba[i];
      final (l2, h2) = bb[j];
      if (l1.x > h2.x || l2.x > h1.x) continue;
      if (l1.y > h2.y || l2.y > h1.y) continue;
      if (l1.z > h2.z || l2.z > h1.z) continue;
      if (_cross(a[i], other[j])) out.add((i, j));
    }
  }
  return out;
}

CharacterDesign _shape(CharacterDesign d, Map<String, Object?> f) =>
    d.copyWith(face: FaceDesign.fromJson({...d.face.toJson(), ...f}));

// Wrong pixels of [order] (as lib/sort_check.dart counts them) by which
// triangle showed over which: keys 'node#tri>node#tri'.
void _blame(List<DrawnTriangle> order, int size, Map<String, int> out) {
  final n = size * size;
  final shownD = Float64List(n)..fillRange(0, n, double.infinity);
  final trueD = Float64List(n)..fillRange(0, n, double.infinity);
  final shown = List<DrawnTriangle?>.filled(n, null),
      truth = List<DrawnTriangle?>.filled(n, null);
  for (final t in order) {
    final xy = t.xy, z = t.z;
    final ax = xy[0], ay = xy[1], bx = xy[2], by = xy[3];
    final cx = xy[4], cy = xy[5];
    final area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
    if (area.abs() < 1e-9) continue;
    final x0 = math.max(0, math.min(ax, math.min(bx, cx)).floor());
    final x1 = math.min(size - 1, math.max(ax, math.max(bx, cx)).ceil());
    final y0 = math.max(0, math.min(ay, math.min(by, cy)).floor());
    final y1 = math.min(size - 1, math.max(ay, math.max(by, cy)).ceil());
    final ia = -1 / z[0], ib = -1 / z[1], ic = -1 / z[2];
    final bias = t.node.depthBias;
    for (var y = y0; y <= y1; y++) {
      final py = y + 0.5;
      for (var x = x0; x <= x1; x++) {
        final px = x + 0.5;
        final l1 = ((px - ax) * (cy - ay) - (cx - ax) * (py - ay)) / area;
        final l2 = ((bx - ax) * (py - ay) - (px - ax) * (by - ay)) / area;
        final l0 = 1 - l1 - l2;
        if (l0 < 0 || l1 < 0 || l2 < 0) continue;
        final inv = l0 * ia + l1 * ib + l2 * ic;
        if (inv <= 0) continue;
        final d = 1 / inv - bias, i = y * size + x;
        shown[i] = t;
        shownD[i] = d;
        if (d < trueD[i]) {
          trueD[i] = d;
          truth[i] = t;
        }
      }
    }
  }
  for (var i = 0; i < n; i++) {
    final a = truth[i], b = shown[i];
    if (a == null || b == null) continue;
    if (!sortCheckHeadNode(a.node) && !sortCheckHeadNode(b.node)) continue;
    if (shownD[i] > trueD[i] + 0.005) {
      final k =
          '${b.node.name}#${b.triangle}>${a.node.name}#${a.triangle}';
      out[k] = (out[k] ?? 0) + 1;
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const onlyArg = String.fromEnvironment('ONLY');
  const list = bool.fromEnvironment('LIST');
  final only = onlyArg.isEmpty ? null : onlyArg.split(',');
  test('hair intersect', () async {
    if (const bool.fromEnvironment('BLAME')) return;
    final people = <String, CharacterDesign>{
      'juno': junoDesign,
      'kei': keiDesign,
      'bo': boDesign,
      'rookie2': sortCheckRookie2,
      'wide': _shape(keiDesign, {'width': 1.15, 'jaw': 0.8, 'chin': 0.6}),
      'jawbig': _shape(junoDesign, {'width': 1.15, 'jaw': 1.3, 'chin': 2.2}),
      'narrow': _shape(boDesign, {'width': 0.85, 'jaw': 0.8, 'chin': 2.2}),
      'smallEar': _shape(keiDesign, {'width': 1.15, 'earSize': 0.6}),
      'bigEar': _shape(junoDesign, {'width': 0.85, 'jaw': 1.3, 'earSize': 1.5}),
    };
    final lines = <String>[];
    for (final p in FacetParts.inSlot(PartSlot.hair)) {
      if (only != null && !only.contains(p.id)) continue;
      var hairHair = 0, hairHead = 0, headHead = 0;
      final per = <String>[];
      for (final MapEntry(key: who, value: d0) in people.entries) {
        final d = _shape(d0.copyWith(hair: p.id), {'ears': true});
        final spec = d.toSpec();
        final m = FacetModel.build(spec);
        final hh = spec.head.height;
        final hair = <_Tri>[
          if (m.parts['hair'] != null) ..._tris(m.parts['hair']!.mesh, 0),
          for (final (k, (_, fm)) in m.movers.indexed)
            ..._tris(fm.mesh, k + 1),
        ];
        final head = <_Tri>[
          if (m.parts['head'] != null) ..._tris(m.parts['head']!.mesh, 50),
          if (m.parts['skull'] != null) ..._tris(m.parts['skull']!.mesh, 51),
        ];
        final hp = _pairs(hair, null), hd = _pairs(hair, head);
        final dd = _pairs(head, null);
        hairHair += hp.length;
        hairHead += hd.length;
        headHead += dd.length;
        per.add('$who ${hp.length}/${hd.length}/${dd.length}');
        String at(_Tri t) {
          final c = (t.$1 + t.$2 + t.$3) / 3;
          return '(${(c.x / hh).toStringAsFixed(2)},'
              '${((c.y - spec.chinY) / hh).toStringAsFixed(2)},'
              '${(c.z / hh).toStringAsFixed(2)})#${t.$4}';
        }

        if (list && (who == 'juno' || who == 'wide' || who == 'jawbig')) {
          for (final (i, j) in hp) {
            lines.add('  ${p.id} $who HH ${at(hair[i])} x ${at(hair[j])}');
          }
          for (final (i, j) in hd) {
            lines.add('  ${p.id} $who HD ${at(hair[i])} x ${at(head[j])}');
          }
          for (final (i, j) in dd) {
            lines.add('  ${p.id} $who DD ${at(head[i])} x ${at(head[j])}');
          }
        }
      }
      lines.insert(
        0,
        '${p.id}: hair-hair $hairHair, hair-head $hairHead, '
        'head-head $headHead  [${per.join(', ')}]',
      );
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 30)));

  // Which triangles the wrong pixels come from, worst first, with where
  // they are (head heights from the chin's centre, rest pose).
  test('hair blame', () async {
    if (!const bool.fromEnvironment('BLAME')) return;
    final r = Renderer();
    final people = [junoDesign, keiDesign, boDesign, sortCheckRookie2];
    for (final p in FacetParts.inSlot(PartSlot.hair)) {
      if (only != null && !only.contains(p.id)) continue;
      final blame = <String, int>{};
      final where = <String, String>{};
      for (final person in people) {
        for (final ears in const [false, true]) {
          final d = _shape(person.copyWith(hair: p.id), {'ears': ears});
          final spec = d.toSpec();
          final c = await instantiateFacet(FacetModel.build(spec));
          c.restPose();
          final scene = Scene(sky: 0xFF000000, fogNear: 50, fogFar: 90)
            ..root.add(c.root);
          final hh = spec.head.height;
          final one = <String, int>{};
          for (final (yaw, pitch) in sortCheckViews) {
            final cam = sortCheckCamera(spec, yaw, pitch);
            sortCheckFrame(r, scene, cam, 128);
            _blame(r.lastOrder, 128, one);
            if (person == junoDesign && ears) {
              for (final t in r.lastOrder) {
                final k = '${t.node.name}#${t.triangle}';
                if (where.containsKey(k)) continue;
                final m = t.node.mesh!;
                final ix = m.indices, ps = m.positions;
                var x = 0.0, y = 0.0, z = 0.0;
                for (var j = 0; j < 3; j++) {
                  final v = ix[t.triangle * 3 + j];
                  x += ps[v * 3] / 3;
                  y += ps[v * 3 + 1] / 3;
                  z += ps[v * 3 + 2] / 3;
                }
                where[k] =
                    '(${(x / hh).toStringAsFixed(2)},'
                    '${((y - spec.chinY) / hh).toStringAsFixed(2)},'
                    '${(z / hh).toStringAsFixed(2)})';
              }
            }
          }
          one.forEach((k, v) => blame[k] = (blame[k] ?? 0) + v);
          r.clearCache();
          c.dispose();
        }
      }
      final top = blame.entries.toList()
        ..sort((a, b) => b.value - a.value);
      // ignore: avoid_print
      print('${p.id}:');
      for (final e in top.take(400)) {
        final [a, b] = e.key.split('>');
        // ignore: avoid_print
        print('  ${e.value}  $a ${where[a] ?? ''} over $b ${where[b] ?? ''}');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
