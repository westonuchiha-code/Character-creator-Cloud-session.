import 'package:character_creator/src/moves/moves.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dance_body_common.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('r', () {
    for (final name in ['Juno', 'Realistic female']) {
      final c = DanceBody(danceBodies()[name]!()).c, clip = buildClip(moveById('dramaCartwheel')!, c);
      Map<String, Vector3> at() { final m = <String, Vector3>{}; for (final n in c.root.children) n.visit(Matrix4.identity(), (n, w) => m[n.name] = w.getTranslation()); return m; }
      restPose(c); final r = at(); Vector3 g(Map<String, Vector3> m, String j) => m[c.joints[j]!.name]!;
      final len = (g(r, 'upperArmR') - g(r, 'lowerArmR')).length + (g(r, 'lowerArmR') - g(r, 'handR')).length;
      print('$name arm ${(len * 100).toStringAsFixed(1)}');
      for (var t = 0.90; t < 1.80; t += 0.04) { restPose(c); clip.apply(t); final m = at();
        String s(String j) { final p = g(m, j); return '(${(p.x * 100).toStringAsFixed(0)},${(p.y * 100).toStringAsFixed(0)},${(p.z * 100).toStringAsFixed(0)})'; }
        print('${t.toStringAsFixed(2)} R sh${s('upperArmR')} h${s('handR')} ext${((g(m, 'upperArmR') - g(m, 'handR')).length / len).toStringAsFixed(2)} | L sh${s('upperArmL')} h${s('handL')} ext${((g(m, 'upperArmL') - g(m, 'handL')).length / len).toStringAsFixed(2)} | hips${s('hips')} fR${s('footR')} fL${s('footL')}'); }
    }
  });
}
