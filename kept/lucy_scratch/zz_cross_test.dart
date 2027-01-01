import 'dart:math' as math;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'flush_subjects.dart';
typedef T = (Vector3, Vector3, Vector3);
bool hit(Vector3 p, Vector3 q, T t) {
  final d = q - p, e1 = t.$2 - t.$1, e2 = t.$3 - t.$1;
  final h = d.cross(e2); final a = e1.dot(h);
  if (a.abs() < 1e-12) return false;
  final s = p - t.$1; final u = s.dot(h) / a; if (u < 0 || u > 1) return false;
  final c = s.cross(e1); final v = d.dot(c) / a; if (v < 0 || u + v > 1) return false;
  final k = e2.dot(c) / a; final l = d.length;
  return k * l > 0.003 && (1 - k) * l > 0.003;
}
bool cross(T a, T b) {
  for (final (x, y) in [(a, b), (b, a)]) {
    if (hit(x.$1, x.$2, y) || hit(x.$2, x.$3, y) || hit(x.$3, x.$1, y)) return true;
  }
  return false;
}
void main() => test('x', () {
  for (final t in roomObjects) {
    if (!t.id.startsWith('ntdDead')) continue;
    final n = objectNode(t, state: {'on': true}, realistic: true);
    final sc = flushScene()..root.add(n);
    final tri = <(Node, int), T>{}; final nrm = <(Node,int),Vector3>{};
    final names = <Node, String>{};
    n.visit(Matrix4.identity(), (k, w) {
      final m = k.mesh; if (m == null) return;
      names[k] = k.name;
      for (var i = 0; i < m.triangleCount; i++) {
        final v = [for (var c = 0; c < 3; c++) () { final q = m.indices[i*3+c]*3; return w.transformed3(Vector3(m.positions[q], m.positions[q+1], m.positions[q+2])); }()];
        tri[(k, i)] = (v[0], v[1], v[2]);
      }
    });
    final l = tri.values.toList(); var pairs = 0;
    final bb = [for (final q in l) Bx(q)];
    for (var i = 0; i < l.length; i++) for (var j = i + 1; j < l.length; j++) {
      if (bb[i].meets(bb[j]) && cross(l[i], l[j])) pairs++;
    }
    var cut = 0, ring = 0, clash = 0; final by = <String, int>{};
    final memo = <(Node,int,Node,int), bool>{};
    int shadeOf(DrawnTriangle d) { final m = d.node.mesh!; final q = m.indices[d.triangle*3]; final c = m.colors?[q] ?? -1; final nn = m.normals; final k = 0.42 + 0.5 * math.max(0, (nn[q*3]*0.3 + nn[q*3+1]*1 + nn[q*3+2]*0.5) / 1.157); return (((c >> 8) & 255) * k).round(); }
    final r = flushCheck(t.id, sc, subject: n, views: flushViews(pitches: flushRoomPitches), blame: (a, b) {
      final x = memo[(a.node, a.triangle, b.node, b.triangle)] ??= cross(tri[(a.node, a.triangle)]!, tri[(b.node, b.triangle)]!);
      x ? cut++ : ring++;
      if ((shadeOf(a) - shadeOf(b)).abs() > 25) clash++;
      final k = '${a.node.name.split('_').last}>${b.node.name.split('_').last}'; by[k] = (by[k] ?? 0) + 1;
    });
    print('CX $r tris ${l.length} crossing pairs $pairs | wrong px: cut $cut ring $ring, clearly other shade $clash of ${r.covered} | $by');
  }
}, timeout: const Timeout(Duration(minutes: 9)));
class Bx { Bx(T q) { for (final v in [q.$1,q.$2,q.$3]) { for (var k=0;k<3;k++) { lo[k]=math.min(lo[k],v[k]); hi[k]=math.max(hi[k],v[k]); } } }
 final lo=[1e9,1e9,1e9], hi=[-1e9,-1e9,-1e9];
 bool meets(Bx o) { for (var k=0;k<3;k++) { if (lo[k]>o.hi[k]||o.lo[k]>hi[k]) return false; } return true; } }
