// Legs never come out through hanging cloth (docs/cloth_design.md): a
// long skirt, a long coat's skirts and tassets, on every base, in the
// moves that lift or bend a leg most (kicks, jumps, runs, sits,
// crouches, climbs). A leg may come out from under the hem; it may not
// pass through the cloth: no leg point lies outside a piece of cloth that
// is between it and its own bone.
//
// The stage's character is checked; the exported file plays the same
// cloth bones (cloth_moves_test checks that they match).
import 'dart:math' as math;

import 'package:character_creator/src/cloth_markers.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// The moves (and how many moments of each are checked).
const _moves = [
  'idle',
  'kick',
  'jumpBig',
  'jump',
  'run',
  'fleeRun',
  'sit',
  'crouch',
  'squatLow',
  'ropeClimb',
  'wallClimb',
  'ledgeHang',
  'ledgeGrab',
];
const _moments = 12;
const _dbg = String.fromEnvironment('DBG');

/// How far out (cm) a leg may be today, per look and move, on the worst
/// base (docs/cloth_design.md, Weak spots: the goal is none at all; these
/// are what the solver reaches on 2026-12-24, a little over, so nothing
/// gets worse. Lowered that day, when the knee check began to count the
/// hem's opening and a high kick stopped lifting the whole skirt).
const _most = <String, Map<String, double>>{
  'long skirt': {
    'idle': 1, 'kick': 7, 'jumpBig': 5, 'jump': 5, 'run': 6, //
    'fleeRun': 10, 'sit': 7, 'crouch': 5, 'squatLow': 15, 'ropeClimb': 10,
    'wallClimb': 28, 'ledgeHang': 1, 'ledgeGrab': 1,
  },
  'long coat': {
    'idle': 1, 'kick': 13, 'jumpBig': 4, 'jump': 3, 'run': 6, //
    'fleeRun': 5, 'sit': 12, 'crouch': 5, 'squatLow': 18, 'ropeClimb': 15,
    'wallClimb': 18, 'ledgeHang': 2, 'ledgeGrab': 2,
  },
  'tassets': {
    'idle': 1, 'kick': 4, 'jumpBig': 3, 'jump': 1, 'run': 3, //
    'fleeRun': 4, 'sit': 9, 'crouch': 1, 'squatLow': 12, 'ropeClimb': 10,
    'wallClimb': 9, 'ledgeHang': 1, 'ledgeGrab': 1,
  },
};

final _looks = <String, CharacterDesign Function(CharacterDesign)>{
  'long skirt': (d) => d.copyWith(bottom: 'skirt_long_flowy'),
  'long coat': (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  'tassets': (d) => d.copyWith(bottom: 'armour_tassets'),
};

void main() {
  for (final (name, base) in equipBases) {
    for (final MapEntry(key: look, value: dress) in _looks.entries) {
      test('$name, $look: the legs stay under the cloth', () async {
        final model = FacetModel.build(dress(base).toSpec(), FacetLook.ps1);
        final c = await instantiateFacet(model);
        final rig = Character(
          'human',
          c.root,
          c.joints,
          c.rest,
          c.hipsY,
          liftRef: FacetCharacter.liftRef,
        );
        final size = model.spec.hipsY / FacetCharacter.liftRef;
        // (the measure is the export's own: cloth_markers.dart)
        final check = ClothCheck(c.root, model);
        final cloth = check.cloth, legs = check.legs;
        expect(cloth, isNotEmpty);
        expect(legs, isNotEmpty);
        final report = StringBuffer();
        final bad = <String>[];
        String cm(double v) => (v * 100).toStringAsFixed(1);
        for (final id in _moves) {
          final m = moveById(id);
          if (m == null) continue;
          final clip = buildClip(m, rig);
          var worst = 0.0;
          var worstAt = 0.0;
          for (var k = 0; k < _moments; k++) {
            final t = m.duration * (k + 0.5) / _moments;
            restPose(rig);
            clip.apply(t);
            updateSkins(rig.root);
            final (out, what) = check.legsOut();
            if (out > worst) {
              worst = out;
              worstAt = t;
              if (id == _dbg) {
                // ignore: avoid_print
                print('OUT $what t=$t ${(out * 100).toStringAsFixed(1)} cm');
              }
            }
          }
          report.writeln(
            '$id: ${cm(worst)} cm out at ${worstAt.toStringAsFixed(2)} s',
          );
          final most = math.max(0.006 * size, _most[look]![id]! / 100);
          if (worst > most) bad.add('$id ${cm(worst)} cm');
        }
        // ignore: avoid_print
        print('$name, $look\n$report');
        c.dispose();
        expect(bad, isEmpty, reason: '$name, $look:\n$report');
      });
    }
  }
}
