// The enemies that carry guns (lib/src/realistic/shooters.dart), read back
// from their exported files: the left hand is on the gun as each stands
// ready, aims and fires, its clips say so, and being hit and falling are
// among the moves it can be exported with.
import 'package:character_creator/src/moves/moves_gun.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/realistic/shooters.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final s in shooters) {
    test(
      '${s.label}: the character, the gun and the moves in the files',
      () async {
        final d = s.design;
        final ids = realisticMoveIds(design: d.toJson());
        final glb = realisticGlbJob((
          d.toJson(),
          ids.where(gunHolds.containsKey).toList(),
          false,
          64,
        ));
        final all = realisticMoveIds(all: true, design: d.toJson());
        expect(all, containsAll(['hit', 'fallThrownBack', 'fallCollapse']));
        final json = glbJson(glb)!;
        for (final c in (json['animations']! as List).cast<Map>()) {
          final gun = (c['extras'] as Map)['gun'] as Map?;
          if (gun == null) continue;
          expect(
            gun['fits'],
            isTrue,
            reason: '${s.id} ${c['name']} ${gun['why']}',
          );
        }
        final gunGlb = exportGearGlb(d.rightHand!)!;
        final figure = await loadGltfModel(glb, name: s.id);
        final held = (await loadGltfModel(gunGlb, name: 'gun')).node;
        final grip = (json['nodes']! as List).cast<Map>().firstWhere(
          (n) => n['name'] == 'grip_R',
        );
        held.scale = Vector3.all(
          ((grip['extras'] as Map)['gearScale'] as num).toDouble(),
        );
        figure.node.find('grip_R')!.add(held);
        for (final id in ['gunReady', 'gunAim', 'gunFire']) {
          for (final t in [0.0, 0.5]) {
            figure.animations[id]!.apply(t);
            final at = <String, Matrix4>{};
            figure.node.visit(
              Matrix4.identity(),
              (n, w) => at[n.name] = w.clone(),
            );
            final second = at['grip_second'];
            if (second == null) continue;
            final off =
                (second.getTranslation() - at['grip_L']!.getTranslation());
            // (A pump goes back under the hand after a shot: 8 cm or so.)
            expect(
              off.length,
              lessThan(id == 'gunFire' && t > 0 ? 0.13 : 0.02),
              reason: '${s.id} $id $t',
            );
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
