// Older people's moves (moves_elder.dart): the stooped stand and the
// slow walk play on all eleven bases (the three frames at three sizes
// and both extreme sliders), stooped (the head ahead of the hips) and
// slow, and the exported .glb carries them as named clips with the
// walk's root speed, read back from the file.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_elder.dart';
import 'package:character_creator/src/moves/moves_remix.dart' show fieldRoot;
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' show Matrix4;
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the older moves are listed for games', () {
    expect(elderIds, ['elderIdle', 'elderWalk']);
    for (final id in elderIds) {
      expect(moveById(id), isNotNull, reason: id);
      expect(moveById(id)!.loop, isTrue, reason: id);
      expect(gameClips[id]?.scene, 'field', reason: id);
      expect(glbMoveIds(), contains(id));
    }
    expect(gameClips['elderIdle']!.group, 'idle');
    expect(gameClips['elderWalk']!.group, 'locomotion');
    expect(fieldRoot['elderWalk'], 'speed');
  });

  test('stooped and slow on every base', () async {
    for (final (name, d) in equipBases) {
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
      double headAhead(String id, double t) {
        restPose(rig);
        buildClip(moveById(id)!, rig).apply(t);
        c.animate(0);
        var head = 0.0, hips = 0.0;
        c.root.visit(Matrix4.identity(), (n, world) {
          if (identical(n, c.joints['head'])) head = world.getTranslation().z;
          if (identical(n, c.joints['hips'])) hips = world.getTranslation().z;
        });
        return (head - hips) / model.spec.height;
      }

      for (final id in elderIds) {
        final m = moveById(id)!;
        for (final k in [0.0, 0.25, 0.5, 0.75]) {
          final lean = headAhead(id, m.duration * k);
          // The head is carried well ahead of the hips; standing
          // straight it is over them.
          expect(lean, greaterThan(0.06), reason: '$name $id $k');
          expect(lean, lessThan(0.3), reason: '$name $id $k');
        }
      }
      expect(headAhead('idle', 0).abs(), lessThan(0.04), reason: name);

      final frig = facetRig(model);
      final walk = bakeGlbClip('elderWalk', frig, use: gameClips['elderWalk']);
      final plain = bakeGlbClip('walk', frig, use: gameClips['walk']);
      final speed = walk.extras['rootSpeed'] as num;
      expect(speed, greaterThan(0.12), reason: name);
      expect(
        speed,
        lessThan((plain.extras['rootSpeed'] as num) * 0.5),
        reason: name,
      );
      final idle = bakeGlbClip('elderIdle', frig, use: gameClips['elderIdle']);
      expect(idle.extras.containsKey('rootSpeed'), isFalse);
      c.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('an exported .glb carries them', () {
    for (final d in facetBaseDesigns) {
      final glb = facetGlbJob((d.toJson(), FacetLook.ps1.index));
      final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json =
          jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
      final names = [for (final a in json['animations'] as List) a['name']];
      expect(names, containsAll(elderIds), reason: d.name);
      final clips = (json['extras'] as Map)['clips'] as Map;
      final walk = clips['elderWalk'] as Map;
      expect(walk['loop'], isTrue);
      expect(walk['group'], 'locomotion');
      expect(walk['rootSpeed'] as num, inExclusiveRange(0.2, 0.7));
      expect((clips['elderIdle'] as Map)['group'], 'idle');
      expect((clips['elderIdle'] as Map)['loop'], isTrue);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
