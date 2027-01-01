import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/move_fit.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;
import 'move_fit_common.dart';
void main() => test('x', () {
  moveFitKeepMeasured = true;
  print('KINDS $moveFitKinds');
  final ids = const String.fromEnvironment('IDS', defaultValue: 'ledgeClimbUp,ropeClimb,wallClimb').split(',');
  for (final (n, d) in [for (final b in ['juno','kei']) moveFitSpread.firstWhere((c) => c.$1 == b), ...equipBases.where((e) => !e.$1.startsWith('Mini') && !e.$1.startsWith('Ext'))]) {
    final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
    final clips = glbClips(model, loadout: designLoadout(d), all: true, allLoadouts: false);
    for (final c in clips) {
      if (ids.contains(c.name)) print('FIT $n ${c.name} ${(c.extras['fit'] as Map?)?['measured']}');
    }
  }
});
