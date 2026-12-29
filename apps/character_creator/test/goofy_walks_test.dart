// The goofy walks (moves_goofy.dart): listed for games as looping field
// walks, the standing foot kept on its spot at the clip's own root speed
// and the loop closed on every body, and written into the exported .glb
// with their speed and their hands (two of them walk with closed fists).
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_goofy.dart';
import 'package:character_creator/src/moves/moves_remix.dart' show fieldRoot;
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' show Matrix4, Vector3;
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;
import 'npc_bodies.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the goofy walks are listed for games', () {
    expect(goofyIds, hasLength(8));
    for (final id in goofyIds) {
      expect(moveById(id)?.loop, isTrue, reason: id);
      expect(gameClips[id]?.scene, 'field', reason: id);
      expect(gameClips[id]?.group, 'locomotion', reason: id);
      expect(fieldRoot[id], 'speed', reason: id);
      expect(glbMoveIds(), contains(id));
    }
  });

  for (final (name, d) in equipBases) {
    bodyTest(name, '$name: the feet hold and the loop closes', () async {
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      final c = await instantiateFacet(model);
      final rig = Character(
        'human',
        c.root,
        c.joints,
        c.rest,
        c.hipsY,
        liftRef: FacetCharacter.liftRef,
      );
      final frig = facetRig(model);
      Map<String, Vector3> at(String id, double t) {
        restPose(rig);
        buildClip(moveById(id)!, rig).apply(t);
        c.animate(0);
        final out = <String, Vector3>{};
        c.root.visit(Matrix4.identity(), (n, world) {
          for (final j in const ['footL', 'footR', 'handL', 'handR', 'head']) {
            if (identical(n, c.joints[j])) out[j] = world.getTranslation();
          }
        });
        return out;
      }

      final h = model.spec.height;
      for (final id in goofyIds) {
        final long = moveById(id)!.duration;
        final clip = bakeGlbClip(id, frig, use: gameClips[id]);
        final speed = (clip.extras['rootSpeed'] as num).toDouble();
        expect(speed, inExclusiveRange(0.2, 3.0), reason: '$name $id');
        for (final (foot, from) in const [('footL', 0.1), ('footR', 0.6)]) {
          final a = at(id, long * from)[foot]!;
          final b = at(id, long * (from + 0.2))[foot]!;
          // Carried on at the root's speed, the foot has not moved.
          final slid = (b.z - a.z) + speed * long * 0.2;
          expect(slid.abs() / h, lessThan(0.03), reason: '$name $id $foot');
        }
        final first = at(id, 0), last = at(id, long - 1e-6);
        for (final j in first.keys) {
          expect(
            (first[j]! - last[j]!).length / h,
            lessThan(0.005),
            reason: '$name $id $j jumps where the loop closes',
          );
        }
      }
      c.dispose();
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  for (final d in [junoDesign, keiDesign]) {
    test('${d.name}: the exported .glb carries them', () {
      final glb = facetGlbJob((d.toJson(), FacetLook.ps1.index));
      final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
      final names = [for (final a in json['animations'] as List) a['name']];
      expect(names, containsAll(goofyIds));
      final clips = (json['extras'] as Map)['clips'] as Map;
      for (final id in goofyIds) {
        final clip = clips[id] as Map;
        expect(clip['loop'], isTrue, reason: id);
        expect(clip['group'], 'locomotion', reason: id);
        expect(clip['rootSpeed'], isA<num>(), reason: id);
        final hands = clip['hands'] as Map;
        for (final side in ['L', 'R']) {
          expect(
            hands[side] == 'fist',
            goofyFists.contains(id),
            reason: '$id $side',
          );
        }
        // It fits these bodies.
        expect((clip['fit'] as Map)['marker'], 'green', reason: id);
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
