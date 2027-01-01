import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;
const _id = String.fromEnvironment('ID', defaultValue: 'ledgeClimbUp');
void main() => test('x', () {
  for (final who in const String.fromEnvironment('WHO', defaultValue: 'Small frame|Large frame').split('|')) {
    final d = equipBases.firstWhere((e) => e.$1 == who).$2;
    final rig = facetRig(FacetModel.build(d.toSpec(), FacetLook.ps1), skinned: true);
    final got = <String, List<String>>{};
    dbgStage = (s, c, clip) {
      got[s] = [
        for (var i = const int.fromEnvironment('A', defaultValue: 30); i <= const int.fromEnvironment('B', defaultValue: 60); i++)
          () {
            restPose(c); clip.apply(i / 30);
            final w = <String, Matrix4>{};
            for (final x in c.root.children) { x.visit(Matrix4.identity(), (n, m) { if (n.name.isNotEmpty) w[n.name] = m.clone(); }); }
            String v(String j) { final p = w[j]!.getTranslation(); return '${(p.x*1000).round()},${(p.y*1000).round()},${(p.z*1000).round()}'; }
            return 'R ${v('handR')} eR ${v('lowerArmR')} L ${v('handL')} knee ${v('lowerLegR')}';
          }(),
      ];
    };
    buildClip(moveById(_id)!, rig);
    for (var i = 0; i < got['keyed']!.length; i++) {
      final t = ((i + const int.fromEnvironment('A', defaultValue: 30)) / 30).toStringAsFixed(2);
      print('T $who $t | K ${got['keyed']![i]} | B ${got['before']![i]} | A ${got['after']![i]}');
    }
  }
});
