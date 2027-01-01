import 'dart:typed_data';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main() { TestWidgetsFlutterBinding.ensureInitialized();
 test('h', () { for (final id in ['spHeap', 'spHeapBig']) { final n = objectNode(roomObjectType(id)!);
  final root = Node(); var c = 0;
  n.visit(Matrix4.identity(), (x, w) { final m = x.mesh; if (m == null) return; print('F mesh ${x.name} ${m.triangleCount} parts ${x.parts?.map((p) => p.$3.doubleSided)} ds ${x.material?.doubleSided}');
   for (var t = 0; t < m.indices.length; t += 3) { final p = <double>[]; for (var k = 0; k < 3; k++) { final i = m.indices[t + k]; final v = w.transformed3(Vector3(m.positions[i*3], m.positions[i*3+1], m.positions[i*3+2])); p.addAll([v.x, v.y, v.z]); }
    root.add(Node(name: '${c++}:${x.name}:${p.map((v) => v.toStringAsFixed(4)).join(',')}', mesh: Mesh(positions: Float32List.fromList(p), normals: Float32List(9), uvs: Float32List(6), indices: Uint32List.fromList([0,1,2])), material: Surface(color: 0xFFFFFFFF))); } });
  final f = coplanarLayers(root); print('F $id ${f.length}'); for (final e in f.entries.take(6)) print('F  ${e.value * 1e4} ${e.key}'); } }); }
