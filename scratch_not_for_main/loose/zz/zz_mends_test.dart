import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart' show gearBigness;
import 'package:character_creator/src/moves/moves_brush.dart';
import 'package:character_creator/src/moves/steady_arms.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

import 'brush_common.dart';
import 'equip_fit_common.dart' show equipBases;

const _part = String.fromEnvironment('PART');
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  void flush(String who) {
    for (final m in dbgMends) {
      // ignore: avoid_print
      print('MEND $who | $m');
    }
    dbgMends.clear();
  }

  if (_part == 'brush') {
    test('brush', () async {
      for (final (n, d) in equipBases) {
        for (final (bn, b) in brushKit) {
          await exportWithBrush(d, b);
          flush('$n $bn');
        }
      }
    });
    return;
  }
  test('all', () {
    for (final (n, d) in equipBases) {
      if (n.startsWith('Mini') || n.startsWith('Extreme')) continue;
      final rig = facetRig(FacetModel.build(d.toSpec(), FacetLook.ps1), skinned: true);
      for (final id in glbMoveIds(all: true, loadout: Loadout.vape)) {
        bakeGlbClip(id, rig);
      }
      flush(n);
    }
    for (final sex in RealisticSex.values) {
      final rig = realisticRig(RealisticBody.build(RealisticDesign(name: 'r', sex: sex)));
      for (final id in glbMoveIds(all: true, loadout: Loadout.vape)) {
        bakeGlbClip(id, rig);
      }
      flush('Realistic ${sex.name}');
    }
    for (final base in facetBaseDesigns) {
      final rig = facetRig(FacetModel.build(base.toSpec(), FacetLook.ps1), skinned: true);
      for (final l in Loadout.values) {
        for (final id in glbMoveIds(all: true, loadout: l)) {
          if (hasLoadoutVariant(id, l)) bakeGlbClip(id, rig, loadout: l, named: true);
        }
        flush('${base.name} ${l.name}');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
