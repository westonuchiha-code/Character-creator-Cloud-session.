// The enemies that carry guns (lib/src/realistic/shooters.dart), read back
// from their exported files: the left hand is on the gun as each stands
// ready, aims, fires and is hit, its clips say so, and the gun is never
// through the floor in a fall, nor whipped round by being kept out of it.
import 'dart:math' as math;

import 'package:character_creator/src/gear_floor.dart' show gearFloorGroups;
import 'package:character_creator/src/glb_moves.dart' show gameClips;
import 'package:character_creator/src/moves/moves_gun.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/realistic/shooters.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

// Every clip that goes down to the floor.
final _falls = [
  for (final e in gameClips.entries)
    if (gearFloorGroups.contains(e.value.group)) e.key,
];

double _angle(Quaternion a, Quaternion b) =>
    2 *
    math.acos(
      (a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w).abs().clamp(0.0, 1.0),
    );

void main() {
  for (final s in shooters) {
    test(
      '${s.label}: the character, the gun and the moves in the files',
      () async {
        final d = s.design;
        final ids = realisticMoveIds(design: d.toJson());
        final glb = realisticGlbJob((
          d.toJson(),
          [...ids.where(gunHolds.containsKey), ...ids.where(_falls.contains)],
          false,
          64,
        ));
        expect(ids, containsAll(['gunHit', 'gunKnockedBack', 'ko']));
        expect(ids, containsAll(_falls));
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
        for (final id in [
          'gunReady', 'gunAim', 'gunFire', //
          'gunHit', 'gunHitHeavy', 'gunHurt', 'gunKnockedBack',
        ]) {
          for (final t in [0.0, 0.13, 0.3, 0.5]) {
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
        // The falls, key by key: the gun over the floor (a machine gun's
        // box of rounds sinks in 3 cm lying down), its turn no quicker than
        // the hand's own by much.
        for (final id in _falls) {
          final clip = figure.animations[id]!;
          final n = (clip.duration * 30).round();
          Quaternion? was, hand;
          var fastest = 0.0, own = 0.0, low = 0.0;
          for (var k = 0; k < n; k++) {
            clip.apply(k / 30);
            var at = Matrix4.identity();
            figure.node.visit(Matrix4.identity(), (node, w) {
              if (node.name == 'grip_R') {
                at = w.clone();
                final q = Quaternion.fromRotation(w.getRotation());
                if (was != null) fastest = math.max(fastest, _angle(was!, q));
                was = q;
              }
              if (node.name == 'handR') {
                final q = Quaternion.fromRotation(w.getRotation());
                if (hand != null) own = math.max(own, _angle(hand!, q));
                hand = q;
              }
            });
            held.visit(at, (node, w) {
              final p = node.mesh?.positions;
              for (var i = 0; p != null && i < p.length; i += 3) {
                low = math.min(
                  low,
                  w.transformed3(Vector3(p[i], p[i + 1], p[i + 2])).y,
                );
              }
            });
          }
          expect(low, greaterThan(-0.035), reason: '${s.id} $id');
          expect(fastest, lessThan(own + 0.45), reason: '${s.id} $id');
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
