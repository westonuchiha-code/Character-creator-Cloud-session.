// The energy attacks in a character's exported .glb, on every base (the
// three frames at three sizes and both extreme sliders): read back from
// the file alone.
//  * every energy clip is in a game export, in the battle scene's
//    `energy` group, and the file lists them by origin;
//  * the origin nodes are in the file, on their joints, and the keyed
//    `energy_origin` node is animated by every energy clip;
//  * each clip's `energy` extras give its origin, role and times, inside
//    the clip, with the cues at the same times;
//  * read back at the held pose, `energy_origin` is where the attack
//    starts: between the two palm nodes ahead of the chest, off the right
//    palm, off the finger tips, at the chest, before the face; and its
//    +z points at the enemy;
//  * bare-handed, every base fits (`energyFit`); with a sword in the
//    right hand the hand origins are marked, the chest and mouth not;
//  * the attack table (vfx_kit) names only clips the file carries.
import 'dart:typed_data';

import 'package:character_creator/src/energy_clips.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves_energy.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/energy.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart' show energyAttacksJson, energyPoses;

import 'npc_bodies.dart';
import 'equip_fit_common.dart' show equipBases;

Uint8List _export(CharacterDesign d, {bool sword = false}) {
  final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
  final rig = facetRig(model, skinned: true);
  return exportFacetGlb(
    model,
    clips: [
      for (final id in energyUse.keys)
        bakeGlbClip(id, rig, sword: sword, use: gameClips[id]),
    ],
    design: d.toJson(),
  );
}

void main() {
  test('the energy clips are in a game export, listed by origin', () {
    final ids = glbMoveIds();
    for (final id in energyUse.keys) {
      expect(ids, contains(id));
      expect(gameClips[id], (scene: 'battle', group: 'energy'));
    }
    final set =
        glbClipSet(all: false, sword: false, shield: false)['clipSet']! as Map;
    expect(set['energy'], energyClipSet);
    // (the table the effects ship with names the same clips)
    expect(energyPoses, energyClipSet);
    expect(energyAttacksJson()['poses'], energyClipSet);
    expect({
      for (final m in energyClipSet.values) ...m.values,
    }, energyUse.keys.toSet());
  });

  for (final (name, design) in equipBases) {
    bodyTest(
      name,
      '$name: origins, times and fit read back from its .glb',
      () async {
        final glb = _export(design);
        final json = glbJson(glb)!;
        final nodes = (json['nodes']! as List).cast<Map>();
        final names = [for (final n in nodes) n['name']];
        for (final o in [...facetEnergyOrigins, facetEnergyOriginNode]) {
          expect(names.where((n) => n == o), hasLength(1), reason: o);
        }
        final extras = json['extras']! as Map;
        expect(extras['energyOrigins'], facetEnergyOrigins);
        expect(extras['energyOriginNode'], facetEnergyOriginNode);
        final fit = extras['energyFit']! as Map;
        expect(fit['fits'], isTrue, reason: '$fit');
        expect(
          (fit['origins'] as Map).keys.toSet(),
          energyClipSet.keys.toSet(),
        );

        final origin = names.indexOf(facetEnergyOriginNode);
        final back = await loadGltfModel(glb, name: name);
        Matrix4 world(String node) {
          Matrix4? m;
          back.node.visit(Matrix4.identity(), (n, w) {
            if (n.name == node) m ??= w.clone();
          });
          return m!;
        }

        final size = design.toSpec().hipsY / FacetCharacter.liftRef;
        for (final a in (json['animations']! as List).cast<Map>()) {
          final id = a['name'] as String;
          final use = energyUse[id]!;
          final e = (a['extras'] as Map)['energy'] as Map;
          final d = ((a['extras'] as Map)['duration'] as num).toDouble();
          expect(e['origin'], use.origin, reason: id);
          expect(e['role'], use.role, reason: id);
          expect(e['node'], facetEnergyOriginNode, reason: id);
          expect(e['fits'], isTrue, reason: '$id ${e['why']}');
          expect((e['scale'] as num).toDouble(), closeTo(size, 1e-3));
          for (final k in ['gatherAt', 'releaseAt', 'endAt', 'poseAt']) {
            final t = e[k] as num?;
            if (t != null) expect(t, inInclusiveRange(0, d), reason: '$id $k');
          }
          final cues = ((a['extras'] as Map)['events'] as List? ?? [])
              .cast<Map>();
          expect(
            {for (final c in cues) c['effect']: c['t']},
            {
              'energyGather': ?e['gatherAt'],
              'energyRelease': ?e['releaseAt'],
              'energyEnd': ?e['endAt'],
            },
            reason: id,
          );
          // The clip keys the origin node: where it is and the way it goes.
          final paths = {
            for (final c in (a['channels'] as List).cast<Map>())
              if ((c['target'] as Map)['node'] == origin)
                (c['target'] as Map)['path'],
          };
          expect(paths, {'translation', 'rotation'}, reason: id);

          // At the held pose, from the file alone.
          final clip = back.animations[id]!;
          clip.apply((e['poseAt'] as num).toDouble());
          final o = world(facetEnergyOriginNode);
          final at = o.getTranslation();
          final way = o.getRotation().transformed(Vector3(0, 0, 1));
          final chest = world('chest_core').getTranslation();
          Vector3 p(String n) => world(n).getTranslation();
          final hand = design.toSpec().handLen;
          switch (use.origin) {
            case 'palms':
              final mid = (p('palm_L') + p('palm_R')) * 0.5;
              expect((at - mid).length, lessThan(hand), reason: id);
              if (use.role == 'fire' || use.role == 'hold') {
                expect(way.z, greaterThan(0.9), reason: id);
                expect(at.z, greaterThan(chest.z + 0.1 * size), reason: id);
                expect(
                  (p('palm_L') - p('palm_R')).length,
                  lessThan(1.6 * hand),
                  reason: id,
                );
              }
            case 'palm_R':
              expect((at - p('palm_R')).length, lessThan(hand), reason: id);
              expect(way.z, greaterThan(0.9), reason: id);
              expect(at.z, greaterThan(chest.z + 0.1 * size), reason: id);
            case 'fingertip_R':
              expect(
                (at - p('fingertip_R')).length,
                lessThan(hand),
                reason: id,
              );
              expect(way.z, greaterThan(0.9), reason: id);
              expect(at.z, greaterThan(chest.z + 0.15 * size), reason: id);
            case 'chest_core':
              expect((at - chest).length, lessThan(1e-3), reason: id);
              expect(way.z, greaterThan(0.9), reason: id);
            case 'mouth':
              final head = world('head');
              final local = Matrix4.inverted(head).transformed3(at.clone());
              // (before the face, within the head's height of its joint)
              expect(local.z, greaterThan(0.05 * size), reason: id);
              expect(local.length, lessThan(0.45 * size), reason: id);
              expect(way.z, greaterThan(0.8), reason: id);
          }
        }
      },
    );
  }

  test('a sword in the right hand marks the hand origins, not the rest', () {
    final json = glbJson(_export(junoDesign, sword: true))!;
    final fit = (json['extras']! as Map)['energyFit']! as Map;
    expect(fit['fits'], isFalse);
    final origins = (fit['origins'] as Map).cast<String, Map>();
    for (final o in ['palms', 'palm_R', 'fingertip_R']) {
      expect(origins[o]!['fits'], isFalse, reason: o);
      expect(
        (origins[o]!['marked'] as Map).values.every(
          (w) => (w as List).any((x) => (x as String).endsWith('Full')),
        ),
        isTrue,
        reason: o,
      );
    }
    for (final o in ['chest_core', 'mouth']) {
      expect(origins[o]!['fits'], isTrue, reason: o);
    }
  });
}
