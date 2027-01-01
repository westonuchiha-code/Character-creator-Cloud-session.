import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
void main() { test('d', () {
  final c = realisticRig(RealisticBody.build(RealisticDesign(name: 'r', sex: RealisticSex.male)));
  for (final id in ['bedSleep','bedSnore','sofaNap']) {
    final clip = buildClip(moveById(id)!, c);
    restPose(c); clip.apply(0.0); updateSkins(c.root);
    final w = <String, Matrix4>{}; c.root.visit(Matrix4.identity(), (n, m) { w[n.name] = m.clone(); });
    for (final j in ['hips','spine','chest','upperArmR','lowerArmR','handR']) print('DBG $id $j ${w[j]!.getTranslation()}');
    for (final n in c.root.children) { if (n.mesh == null) continue;
      final p = n.mesh!.positions; final h = w['handR']!.getTranslation(); final sp = w['spine']!.getTranslation();
      final sk = n.skin!; final per = sk.jointIndices.length ~/ n.mesh!.vertexCount;
      final byJ = <String, double>{};
      for (var v = 0; v < n.mesh!.vertexCount; v++) { var b=0; for (var q=1;q<per;q++) if (sk.weights[v*per+q]>sk.weights[v*per+b]) b=q;
        final j = sk.joints[sk.jointIndices[v*per+b]].name; final y=p[v*3+1]; if (y > (byJ[j] ?? -9)) byJ[j]=y; }
      print('DBG ${n.name} tops $byJ');
    }
  }
}); }
