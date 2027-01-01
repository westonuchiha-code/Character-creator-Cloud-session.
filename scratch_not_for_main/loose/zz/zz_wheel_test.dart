import 'dart:math' as math;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_kit/character_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dance_body_common.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('w', () {
    for (final e in danceBodies().entries.take(4)) {
      final b = DanceBody(e.value()), clip = buildClip(moveById('dramaCartwheel')!, b.c);
      var worst = '', lowest = 9.0; final lows = <String>[];
      Vector3? lastR, lastL; var slide = 0.0; 
      for (var t = 0.0; t < 3; t += 1 / 30) {
        restPose(b.c); clip.apply(t);
        final wl = <Node, Matrix4>{};
        for (final ch in b.c.root.children) ch.visit(Matrix4.identity(), (n, w) => wl[n] = w.clone());
        final by = <String, double>{};
        for (final ch in b.c.root.children) {
          final skin = ch.skin, mesh = ch.mesh; if (skin == null || mesh == null) continue;
          skin.update(mesh, wl[ch]!, wl);
          for (var v = 0; v < mesh.vertexCount; v++) { final y = mesh.positions[v * 3 + 1]; final n = ch.name; if (y < (by[n] ?? 9)) by[n] = y; }
        }
        final s = by.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
        lows.add('${t.toStringAsFixed(2)}:${s.take(3).map((x) => '${x.key.replaceFirst('skin:', '')} ${(x.value * 100).toStringAsFixed(1)}').join(',')}');
      }
      print('${e.key}\n${lows.join(' | ')}');
    }
  });
}
