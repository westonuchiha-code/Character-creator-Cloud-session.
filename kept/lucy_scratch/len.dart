import 'dart:math' as math;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'ape_clash.dart';
Vector3? hit(Vector3 a, Vector3 b, Vector3 t0, Vector3 t1, Vector3 t2) {
  final n = (t1 - t0).cross(t2 - t0); if (n.length < 1e-9) return null; n.normalize();
  final da = (a - t0).dot(n), db = (b - t0).dot(n); if (da * db >= 0) return null;
  final h = a + (b - a) * (da / (da - db));
  for (final (p, q) in [(t0, t1), (t1, t2), (t2, t0)]) { if ((q - p).cross(h - p).dot(n) < 0) return null; }
  return h;
}
double cut(ApePosed a, ApePosed b) {
  if (a.lo.x > b.hi.x || b.lo.x > a.hi.x || a.lo.y > b.hi.y || b.lo.y > a.hi.y || a.lo.z > b.hi.z || b.lo.z > a.hi.z) return 0;
  var sum = 0.0;
  for (var x = 0; x < a.p.length; x += 3) for (var y = 0; y < b.p.length; y += 3) {
    final h = <Vector3>[];
    for (var k = 0; k < 3; k++) {
      final u = hit(a.p[x + k], a.p[x + (k + 1) % 3], b.p[y], b.p[y + 1], b.p[y + 2]); if (u != null) h.add(u);
      final v = hit(b.p[y + k], b.p[y + (k + 1) % 3], a.p[x], a.p[x + 1], a.p[x + 2]); if (v != null) h.add(v);
    }
    var m = 0.0; for (final u in h) for (final v in h) m = math.max(m, (u - v).length); sum += m;
  }
  return sum;
}
void main() => test('len', () {
  final m = buildMonsterModel(junkApeType.start); final parent = {for (final j in m.joints) j.name: j.parent};
  String body(MonsterPiece p) => p.joint.startsWith('p_') ? parent[p.joint]! : p.joint;
  final ps = [for (final p in m.pieces) if (!p.clear && !p.name.startsWith('wrist_band') && p.name != 'scrap_lump') p];
  final pairs = [for (var i = 0; i < ps.length; i++) for (var j = 0; j < ps.length; j++) if (ps[i].name.startsWith('forearm_door') && (!ps[j].name.startsWith('forearm_door') || i < j) && body(ps[i]) != body(ps[j])) (i, j)];
  final rest = apePosed(ps, apeWorld(m, null, 0)); final r = {for (final (i, j) in pairs) (i, j): cut(rest[i], rest[j])};
  for (final c in m.clips) { final w = <(int, int), double>{};
    for (var k = 0; k < c.times.length; k += 3) { if (c.id == 'ko' && c.times[k] > 0.55) break; final q = apePosed(ps, apeWorld(m, c, k));
      for (final (i, j) in pairs) { final d = cut(q[i], q[j]) - r[(i, j)]!; if (d > 0.05 && d > (w[(i, j)] ?? 0)) w[(i, j)] = d; } }
    print('CLIP ${c.id}: ${w.length} pairs');
    for (final e in w.entries) print('CLIP   ${(e.value * 100).round()} cm at 0 s  ${ps[e.key.$1].name} x ${ps[e.key.$2].name}');
  }
}, timeout: const Timeout(Duration(minutes: 10)));
