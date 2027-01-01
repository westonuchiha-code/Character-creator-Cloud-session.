import 'dart:convert';
import 'dart:io';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('tris', () {
    final t = roomObjects.firstWhere((t) => t.id == 'ctSlimPhone');
    final all = <String, List<String>>{};
    for (final way in [null, for (final w in colourwaysOf(t)) w.id]) {
      final p = objectPart(t, colourway: way);
      final tris = <String>[];
      void go(RoomPart p, Matrix4 m) {
        final w = m * Matrix4.compose(p.position, p.rotation, Vector3.all(1)) as Matrix4;
        final me = p.mesh;
        if (me != null) {
          for (var i = 0; i < me.indices.length; i += 3) {
            tris.add([
              p.material,
              for (var k = 0; k < 3; k++) ...[
                () {
                  final v = me.indices[i + k];
                  final q = w.transformed3(Vector3(me.positions[v * 3], me.positions[v * 3 + 1], me.positions[v * 3 + 2]));
                  final n = w.getRotation().transformed(Vector3(me.normals[v * 3], me.normals[v * 3 + 1], me.normals[v * 3 + 2]));
                  String r(double d, int k) => (d * k).round().toString();
                  return '${r(q.x, 20000)} ${r(q.y, 20000)} ${r(q.z, 20000)} ${r(n.x, 100)} ${r(n.y, 100)} ${r(n.z, 100)} ${me.colors![v]} ${r(me.uvs[v * 2], 1000)}';
                }(),
              ],
            ].join('|'));
          }
        }
        for (final c in p.children) go(c, w);
      }
      go(p, Matrix4.identity());
      all['$way'] = tris;
    }
    File(Platform.environment['OUT']!).writeAsStringSync(jsonEncode(all));
  });
}
