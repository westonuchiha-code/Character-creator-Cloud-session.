import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'hands_shown.dart';
void main() { test('x', () async {
  final m = RealisticSex.male, f = RealisticSex.female;
  Map<String,Object?> d(String b,String o,Map<String,Object?> w)=>{'kind':'character','model':'realistic','name':'x','body':b,'outfit':o,...w};
  final heavy = RealisticDesign.dressed(sex: f).copyWith(tweaks: BodyTweaks.fromJson(const {'hips':0.6,'thighs':0.7,'belly':1.0,'waist':0.9,'armWidth':0.8})).toJson();
  for (final (n, j) in [('you', d('male','hoodie',{'top':'low_jacket_denim','bottom':'low_jeans_straight'})),('herjeans', d('female','cropTank',{'top':'low_knit_crew','bottom':'low_jeans_straight'})),('him',RealisticDesign.dressed(sex:m).toJson()),('her',RealisticDesign.dressed(sex:f).toJson()),('stripe', d('female','stripedTee',{})),('puffer', d('male','hoodie',{'top':'low_jacket_puffer_leather'})),('heavy',heavy)]) {
    final glb = realisticGlbJob((j, const ['idle'], false, 64)); final g = await loadGltfModel(withHands(glb, handsAt(glb, 'idle', 0)));
    g.animations['idle']!.apply(0);
    final w = <String, Matrix4>{}; g.node.visit(Matrix4.identity(), (n, m) => w[n.name] = m.clone());
    final idle = g.animations['idle']!; var worst = -9.0, wt = 0.0, ws = '';
    for (var t = 0.0; t < 6; t += 0.5) {
      idle.apply(t); updateSkins(g.node);
      final W = <Node, Matrix4>{}; g.node.visit(Matrix4.identity(), (n, m) => W[n] = m.clone());
      List<Vector3> pts(Node n) { final m = n.mesh!; return [for (var v = 0; v < m.vertexCount; v++) W[n]!.transformed3(Vector3(m.positions[v*3], m.positions[v*3+1], m.positions[v*3+2]))]; }
      final body = W.keys.firstWhere((n) => n.skin != null && (n.name == 'mesh_body' || n.name == 'body'));
      final B = pts(body), I = body.mesh!.indices; final hx = w['hips']!.getTranslation().x;
      final sk = body.skin!; final per = sk.weights.length ~/ B.length;
      bool low(int v) { var x = 0.0; for (var k = v*per; k < v*per+per; k++) { final nm = sk.joints[sk.jointIndices[k]].name; if (nm.contains('Arm')||nm.contains('hand')) x += sk.weights[k]; } return x < 0.05; }
      for (final s in ['L', 'R']) { final sg = s == 'L' ? 1.0 : -1.0;
        final hand = W.keys.where((n) => n.name == 'mesh_hand_${s}_relaxed' && n.mesh != null).toList(); if (hand.isEmpty) continue;
        for (final p in pts(hand.first)) {
          for (var i = 0; i < I.length; i += 3) { if (!low(I[i])) continue; final a = B[I[i]], b = B[I[i+1]], c = B[I[i+2]];
            final d = (b.y-c.y)*(a.z-c.z)+(c.z-b.z)*(a.y-c.y); if (d.abs() < 1e-9) continue;
            final u = ((b.y-c.y)*(p.z-c.z)+(c.z-b.z)*(p.y-c.y))/d, v = ((c.y-a.y)*(p.z-c.z)+(a.z-c.z)*(p.y-c.y))/d;
            if (u < 0 || v < 0 || u + v > 1) continue;
            final x = u*a.x+v*b.x+(1-u-v)*c.x; if (x*sg < 0) continue; final deep = (x - p.x)*sg; if (deep > worst) { worst = deep; wt = t; ws = s; } } } }
    }
    print('SKIN $n hand in by ${(worst*100).toStringAsFixed(1)} cm at $wt $ws');
    print('HANG $n ${[for (final s in ['L','R']) (w['hand$s']!.getTranslation().x - w['hips']!.getTranslation().x).toStringAsFixed(3)]}');
  }
}); }
