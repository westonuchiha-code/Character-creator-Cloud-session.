import 'dart:math';
import 'package:creature_collector/src/scene/model.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('h', () async {
    for (final (id, w, d) in const [('town', 60.0, 70.0), ('road_1', 52.0, 98.0), ('town_2', 66.0, 68.0)]) {
      final m = await readModel(await exported('$id.glb'), (g, n) => 0);
      int size(Node n) { var s = 0; void go(Node n) { final me = n.mesh; if (me != null) s += me.positions.lengthInBytes + me.normals.lengthInBytes + me.uvs.lengthInBytes + me.indices.lengthInBytes + (me.colors?.lengthInBytes ?? 0); n.children.forEach(go); } go(n); return s; }
      var total = 0, area = 0, hid = 0; final far = <int, int>{}; final names = <String, int>{};
      final areaTex = <Object>{}, tex = <Object>{};
      for (final top in m.node.children) for (final n in top.children) {
        final s = size(n); total += s;
        void texs(Node n, Set<Object> to) { final t = n.material?.texture; if (t != null) to.add(t); for (final p in n.parts ?? const <(int, int, Surface)>[]) { if (p.$3.texture != null) to.add(p.$3.texture!); } for (final c in n.children) { texs(c, to); } }
        if (n.name.startsWith('area_')) { area += s; names[n.name] = s >> 10; texs(n, areaTex); continue; }
        texs(n, tex);
        if (!n.visible) { hid += s; continue; }
        final low = Vector3.all(double.infinity), high = Vector3.all(double.negativeInfinity);
        n.visit(top.local, (n, world) { final b = n.mesh?.bounds; if (b == null || b.isEmpty) return; for (var i = 0; i < 8; i++) { final p = world.transformed3(Vector3(b[i & 1 == 0 ? 0 : 3], b[i & 2 == 0 ? 1 : 4], b[i & 4 == 0 ? 2 : 5])); Vector3.min(low, p, low); Vector3.max(high, p, high); } });
        if (!low.x.isFinite) continue;
        final dx = max(0.0, max(low.x - w, -w - high.x)), dz = max(0.0, max(low.z - d, -d - high.z));
        final q = sqrt(dx * dx + dz * dz) ~/ 10 * 10; far[q] = (far[q] ?? 0) + s;
      }
      int px(Set<Object> t) => t.fold(0, (a, i) => a + (i as dynamic).width * (i as dynamic).height * 4 as int);
      print('NN $id total ${total >> 20} area_ ${area >> 20} $names tex only there ${px(areaTex.difference(tex)) >> 20} hidden ${hid >> 20} beyond ${{for (final k in far.keys.toList()..sort()) k: far[k]! >> 10}}');
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
