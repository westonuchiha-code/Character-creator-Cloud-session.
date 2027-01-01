// The ways of walking (moves_walks.dart): listed for games as looping field
// walks, the standing foot kept on its spot at the clip's own root speed
// and the loop closed on every body, two hand in hand swinging the held
// hands together, and written into the exported .glb with their speed,
// their hands and what they hold.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_walks.dart';
import 'package:character_creator/src/moves/moves_remix.dart' show fieldRoot;
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart'
    show Matrix4, Vector3, loadGltfModel, updateSkins;
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;
import 'npc_bodies.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the ways of walking are listed for games', () {
    expect(walkerIds, hasLength(13));
    for (final id in walkerIds) {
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
      for (final id in walkerIds) {
        // (one round of two steps: some loops are several long)
        final long = moveById(id)!.duration / (walkerRounds[id] ?? 1);
        final clip = bakeGlbClip(id, frig, use: gameClips[id]);
        final speed = (clip.extras['rootSpeed'] as num).toDouble();
        expect(speed, inExclusiveRange(0.2, 4.6), reason: '$name $id');
        // (a run's foot is down for less of it)
        final part = id.startsWith('run') ? 0.14 : 0.2;
        for (final (foot, from) in const [('footL', 0.1), ('footR', 0.6)]) {
          final a = at(id, long * from)[foot]!;
          final b = at(id, long * (from + part))[foot]!;
          // Carried on at the root's speed, the foot has not moved.
          final slid = (b.z - a.z) + speed * long * part;
          expect(slid.abs() / h, lessThan(0.03), reason: '$name $id $foot');
        }
        final first = at(id, 0);
        final last = at(id, moveById(id)!.duration - 1e-6);
        for (final j in first.keys) {
          expect(
            (first[j]! - last[j]!).length / h,
            lessThan(0.005),
            reason: '$name $id $j jumps where the loop closes',
          );
        }
      }
      // Two of them hand in hand: the held hands go to and fro together.
      final there = <double>[];
      final long = moveById('walkHandLeft')!.duration;
      for (var i = 0; i < 24; i++) {
        final left = at('walkHandLeft', long * i / 24);
        final right = at('walkHandRight', long * i / 24);
        there.add((left['handL']!.z - right['handR']!.z) / h);
      }
      final mean = there.reduce((a, b) => a + b) / there.length;
      for (final z in there) {
        expect((z - mean).abs(), lessThan(0.045), reason: '$name held hands');
      }
      c.dispose();
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  // (a jacket's hem is wider than the trousers under it: the hand was put
  // on the hem, then moved off it again, and hung beside the hip)
  for (final (name, who) in const [
    (
      'a man in a jacket',
      {
        'body': 'male',
        'outfit': 'hoodie',
        'top': 'low_jacket_denim',
        'bottom': 'low_jeans_straight',
      },
    ),
    ('a woman', {'body': 'female', 'outfit': 'cropTank'}),
  ]) {
    test('$name: both hands stay on the pockets', () async {
      const id = 'walkPockets';
      final glb = realisticGlbJob((
        {'kind': 'character', 'model': 'realistic', 'name': name, ...who},
        const [id],
        false,
        64,
      ));
      final m = await loadGltfModel(glb);
      final clip = m.animations[id]!;
      for (var i = 0; i < 12; i++) {
        clip.apply(clip.duration * i / 12);
        final at = <String, Vector3>{};
        m.node.visit(Matrix4.identity(), (n, world) {
          if (n.name case final key?) at[key] ??= world.getTranslation();
        });
        final hips = at['hips']!;
        for (final (hand, s) in const [('grip_L', 1), ('grip_R', -1)]) {
          final d = at[hand]! - hips;
          expect(d.x * s, inInclusiveRange(0.09, 0.15), reason: '$hand at $i');
          expect(d.z, inInclusiveRange(0.0, 0.2), reason: '$hand at $i');
        }
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  // (the man in a short jacket, whose hem leaves the pockets free)
  for (final (name, who) in const [
    (
      'a man',
      {
        'body': 'male',
        'outfit': 'hoodie',
        'top': 'low_jacket_denim',
        'bottom': 'low_jeans_straight',
      },
    ),
    ('a woman', {'body': 'female', 'outfit': 'cropTank'}),
  ]) {
    for (final (id, sides) in const [
      ('walkPocket', ['R']),
      ('walkPockets', ['L', 'R']),
    ]) {
      test('$name, $id: in the pocket, the fingers out of sight', () async {
        final glb = realisticGlbJob((
          {'kind': 'character', 'model': 'realistic', 'name': name, ...who},
          [id],
          false,
          64,
        ));
        final m = await loadGltfModel(glb);
        final clip = m.animations[id]!;
        for (var i = 0; i < 10; i++) {
          clip.apply(clip.duration * i / 10);
          updateSkins(m.node);
          for (final side in sides) {
            final hand = <Vector3>[];
            final own = side == 'L' ? 1.0 : -1.0;
            final faces = <(Vector3, Vector3, Vector3)>[];
            m.node.visit(Matrix4.identity(), (n, world) {
              final mesh = n.mesh;
              if (mesh == null) return;
              final p = mesh.positions;
              Vector3 at(int v) => world.transformed3(
                Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]),
              );
              if (n.name == 'mesh_hand_${side}_open') {
                hand.addAll([for (var v = 0; v < mesh.vertexCount; v++) at(v)]);
              } else if (!n.name.startsWith('mesh_hand_')) {
                final ix = mesh.indices;
                for (var t = 0; t < ix.length; t += 3) {
                  faces.add((at(ix[t]), at(ix[t + 1]), at(ix[t + 2])));
                }
              }
            });
            expect(hand, isNotEmpty);
            // How far out the clothes come in front of [p] (way 2) or beside it
            // on the hand's own side (way 0).
            double cloth(Vector3 p, int way) {
              final a = way == 2 ? 0 : 2, s = way == 2 ? 1.0 : own;
              var out = double.negativeInfinity;
              for (final (f, g, h) in faces) {
                final gx = g[a] - f[a], gy = g.y - f.y;
                final hx = h[a] - f[a], hy = h.y - f.y;
                final d = gx * hy - gy * hx;
                if (d.abs() < 1e-12) continue;
                final x = p[a] - f[a], y = p.y - f.y;
                final u = (x * hy - y * hx) / d, w = (gx * y - gy * x) / d;
                if (u < 0 || w < 0 || u + w > 1) continue;
                out = math.max(
                  out,
                  s * (f[way] + u * (g[way] - f[way]) + w * (h[way] - f[way])),
                );
              }
              return out;
            }

            final ys = [for (final p in hand) p.y]..sort();
            final into = ys.first + (ys.last - ys.first) * 0.4;
            for (final p in hand.where((p) => p.y < into)) {
              expect(
                cloth(p, 2) - p.z,
                greaterThan(0),
                reason: '$side front, at $i',
              );
              expect(
                cloth(p, 0) - own * p.x,
                greaterThan(-0.002),
                reason: '$side side, $i',
              );
            }
          }
        }
      }, timeout: const Timeout(Duration(minutes: 5)));
    }
  }

  for (final d in [junoDesign, keiDesign]) {
    test('${d.name}: the exported .glb carries them', () {
      final glb = facetGlbJob((d.toJson(), FacetLook.ps1.index));
      final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
      final names = [for (final a in json['animations'] as List) a['name']];
      expect(names, containsAll(walkerIds));
      final clips = (json['extras'] as Map)['clips'] as Map;
      for (final id in walkerIds) {
        final clip = clips[id] as Map;
        expect(clip['loop'], isTrue, reason: id);
        expect(clip['group'], 'locomotion', reason: id);
        expect(clip['rootSpeed'], isA<num>(), reason: id);
        final hands = clip['hands'] as Map;
        for (final side in ['L', 'R']) {
          expect(
            hands[side] == 'fist',
            walkerFists.contains(id) || walkerHands[id]?[side] == 'fist',
            reason: '$id $side',
          );
        }
      }
      expect((clips['walkHelmet'] as Map)['held'], [
        {'item': 'helmet', 'hand': 'right', 'attach': 'grip_R'},
      ]);
      expect((clips['walkHandLeft'] as Map)['handInHand'], {
        'hand': 'left',
        'attach': 'grip_L',
        'partnerClip': 'walkHandRight',
      });
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
