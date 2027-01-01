import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/move_fit.dart';
import 'package:character_creator/src/moves/moves_everyday.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test/move_fit_common.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('rows', () {
    moveFitKeepMeasured = true;
    final worst = <String, List<int>>{};
    final ids = {for (final e in everydayPhone) e.id, 'radioTalk', 'boxIdle'};
    for (final name in ['juno', 'kei']) {
      final design = moveFitSpread.firstWhere((c) => c.$1 == name).$2;
      final model = buildModelJob((design.toJson(), FacetLook.ps1.index));
      for (final c in glbClips(model, loadout: designLoadout(design), all: true, allLoadouts: true)) {
        if (!ids.contains(c.extras['moveId'])) continue;
        final m = ((c.extras['fit'] as Map?)?['measured'] as List?)?.cast<int>();
        if (m == null) continue;
        final had = worst[c.name];
        worst[c.name] = [for (final (k, v) in m.indexed) had == null || v > had[k] ? v : had[k]];
      }
    }
    moveFitKeepMeasured = false;
    for (final e in worst.entries) { print("ROW  '${e.key}': ${e.value},"); }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
