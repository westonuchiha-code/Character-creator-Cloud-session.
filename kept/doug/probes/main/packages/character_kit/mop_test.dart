import 'dart:typed_data';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
void main() => test('m', () async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<double> cop(WeaponDesign d, [bool list = false]) async {
    final w = await instantiateWeapon(buildWeaponModel(d)!);
    // pairs: own scan
    if (list) {
      final tris = <(String, List<Vector3>, Vector3)>[];
      w.node.visit(Matrix4.identity(), (n, world) { final m = n.mesh; if (m == null) return;
        for (var t = 0; t < m.indices.length; t += 3) {
          final v = [for (var k = 0; k < 3; k++) world.transformed3(Vector3(m.positions[m.indices[t+k]*3], m.positions[m.indices[t+k]*3+1], m.positions[m.indices[t+k]*3+2]))];
          final c = (v[1]-v[0]).cross(v[2]-v[0]); if (c.length < 1e-10) continue; tris.add(('${n.name}#${t ~/ 3}', v, c.normalized())); } });
      Node one(List<Vector3> v) { final m = Mesh(positions: Float32List.fromList([for (final q in v) ...[q.x,q.y,q.z]]), normals: Float32List(9), uvs: Float32List(6), indices: Uint32List.fromList([0,1,2])); return Node(name: 'x', mesh: m); }
      for (var i = 0; i < tris.length; i++) for (var j = i+1; j < tris.length; j++) {
        if (tris[i].$3.dot(tris[j].$3) < 0.9995) continue;
        if (tris[j].$2.any((q) => ((q - tris[i].$2[0]).dot(tris[i].$3)).abs() > 0.0008)) continue;
        final r = Node()..add(one(tris[i].$2))..add(one(tris[j].$2));
        final a = coplanarLayers(r).values.fold(0.0, (a, b) => a + b);
        if (a > 0) print('M ${tris[i].$1} ${tris[j].$1} ${(a*1e4).toStringAsFixed(3)} ${tris[i].$2} ${tris[j].$2}');
      }
    }
    return coplanarLayers(w.node).values.fold(0.0, (a, b) => a + b) * 1e4;
  }
  final d = WeaponDesign('mopStaff');
  print('M base ${await cop(d)}');
  for (final s in ['brushFace','paint','ferrule','handleEnd','charm']) for (final o in ['none','plain']) {
    try { print('M $s=$o ${await cop(WeaponDesign('mopStaff', '', '', {s: o}))}'); } catch (e) { print('M $s $o $e'); } }
  await cop(d, true);
});
