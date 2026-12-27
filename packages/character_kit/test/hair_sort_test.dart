// Draw order on the head, every hair style: the engine (no depth buffer)
// against a depth-buffered drawing of the same triangles
// (lib/sort_check.dart), on Juno, Kei, Bo and Rookie 2, ears on and off,
// from 16 turns at 3 heights. Per style, wrong pixels per 10000 of the
// head's (all of them; and those of one piece over another in front of
// it: hair over the face, the head over an ear) must stay under the
// limits below, measured 2026-12-09 with the exact order (before it,
// the worst styles were at up to 2128 wrong and 429 cross per 10000).
// tool/hair_sort_measure_test.dart prints the numbers with and without.
// pointBob, slickedBack, flippedBob, spikyLong, mohawk, choppyPixie and
// locsGoddess re-measured 2026-12-09 after their locks were moved off
// each other and the face (tool/hair_intersect_test.dart finds where
// they cut through).
import 'package:character_kit/facet.dart';
import 'package:character_kit/sort_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// Style: (wrong, cross) per 10000, at most.
const _limits = <String, (int, int)>{
  'afro': (16, 15),
  'baldShadow': (37, 35),
  // (Older heads, measured 2026-12-26.)
  'thinningTop': (24, 22),
  'lowBun': (21, 17),
  'setCurls': (19, 14),
  'bigPerm': (28, 7),
  'bluntBob': (385, 16),
  'bob': (112, 17),
  'boxBraids': (64, 42),
  'braidAntenna': (72, 43),
  'sideBraid': (72, 43),
  'bucketHat': (27, 25),
  'buzzCut': (37, 35),
  'catMane': (121, 13),
  'choppyBob': (55, 18),
  'choppyPixie': (76, 21),
  'cornrows': (24, 19),
  'cornrowsZigzag': (25, 21),
  'curtains90s': (69, 23),
  'drillTails': (76, 33),
  'emoFringe': (182, 24),
  'flatTop': (21, 20),
  'flippedBob': (193, 13),
  'heavyBangsLong': (47, 9),
  'heroSpikes': (130, 19),
  'highPonytail': (24, 16),
  'highSideTail': (78, 18),
  'himeCut': (231, 26),
  'libertySpikes': (58, 26),
  'locsGoddess': (38, 35),
  'locsHighTop': (20, 18),
  'locsLong': (49, 45),
  'locsShort': (29, 19),
  'longStraight': (85, 12),
  'longWaves': (83, 7),
  'manBun': (37, 25),
  'mane80s': (155, 7),
  'mohawk': (65, 38),
  'mopTop': (52, 16),
  'mullet': (38, 9),
  'pageboyBob': (60, 18),
  'pigtails': (60, 27),
  'pointBob': (122, 12),
  'pompadour': (62, 19),
  'ponytailXL': (37, 13),
  'puffCrop80s': (42, 20),
  'ringlets': (70, 21),
  'shaggyLayers': (53, 7),
  'shaggySurfer': (129, 11),
  'sideTail': (42, 22),
  'slickedBack': (88, 24),
  'softSidePart': (79, 28),
  'spaceBuns': (44, 22),
  'spikes': (181, 19),
  'spikyLong': (80, 21),
  'spikyPigtails': (107, 22),
  'spongeHighTop': (20, 19),
  'steppedBlocks': (28, 15),
  'sweptUpSpikes': (96, 19),
  'tomboyCrop': (65, 29),
  'twa': (27, 22),
  'twinDrills': (74, 43),
  'twistsFade': (37, 23),
  'twistsSpiky': (34, 23),
  'undercutSweep': (299, 18),
  'victoryRolls': (163, 9),
  'waves360': (37, 35),
  'wavyBobLocks': (93, 16),
  'wavyMane': (137, 7),
  'wildMane': (58, 6),
  'wildTufts': (170, 17),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('hair never swaps over the face as the view turns', () async {
    final people = [junoDesign, keiDesign, boDesign, sortCheckRookie2];
    final r = Renderer();
    final bad = <String>[];
    for (final p in FacetParts.inSlot(PartSlot.hair)) {
      final limit = _limits[p.id];
      if (limit == null) {
        bad.add('${p.id}: new style, measure it and add its limits');
        continue;
      }
      var px = 0, wrong = 0, cross = 0;
      for (final person in people) {
        for (final ears in const [false, true]) {
          final d = person.copyWith(
            hair: p.id,
            face: FaceDesign.fromJson({...person.face.toJson(), 'ears': ears}),
          );
          final spec = d.toSpec();
          final c = await instantiateFacet(FacetModel.build(spec));
          c.restPose();
          final scene = Scene(sky: 0xFF000000, fogNear: 50, fogFar: 90)
            ..root.add(c.root);
          for (final (yaw, pitch) in sortCheckViews) {
            final f = sortCheckFrame(
              r,
              scene,
              sortCheckCamera(spec, yaw, pitch),
              128,
            );
            px += f.headPx;
            wrong += f.wrongPx;
            cross += f.crossPx;
          }
          r.clearCache();
          c.dispose();
        }
      }
      final w = wrong * 1e4 / px, x = cross * 1e4 / px;
      if (w > limit.$1 || x > limit.$2) {
        bad.add(
          '${p.id}: ${w.toStringAsFixed(1)} wrong, ${x.toStringAsFixed(1)} '
          'cross (limits ${limit.$1}, ${limit.$2})',
        );
      }
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
