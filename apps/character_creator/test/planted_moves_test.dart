// The moves written by where the feet are (moves_planted.dart): the short
// dances and the celebration jumps. On every body a loop closes, a foot
// that stands stays on its spot and the shoes stay out of the floor; the
// arms and legs keep clear of the body; the exported file carries them.
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/fists.dart';
import 'package:character_creator/src/moves/floor_rest.dart' show plantedRest;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_cheers.dart';
import 'package:character_creator/src/moves/moves_falls.dart';
import 'package:character_creator/src/moves/moves_boxing.dart';
import 'package:character_creator/src/moves/moves_gestures.dart';
import 'package:character_creator/src/moves/moves_swagger.dart';
import 'package:character_creator/src/moves/moves_drama.dart';
import 'package:character_creator/src/moves/moves_party.dart';
import 'package:character_creator/src/moves/moves_kicks.dart';
import 'package:character_creator/src/moves/moves_planted.dart';
import 'package:character_creator/src/moves/moves_short_dances.dart';
import 'package:character_creator/src/moves_picker.dart' show rigOf;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' show Matrix4, Vector3, updateSkins;
import 'package:flutter_test/flutter_test.dart';

import 'dance_body_common.dart';
import 'equip_fit_common.dart' show equipBases;
import 'npc_bodies.dart';

const plantedIds = [
  ...shortDanceIds,
  ...cheerIds,
  ...tumbleIds,
  ...kickIds,
  ...boxingIds,
  ...gestureIds,
  ...swaggerIds,
  ...dramaIds,
  ...partyIds,
];

/// The deepest (cm) a part may go into another (dance_room_test.dart's).
const _most = 2.5;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('listed for the exports', () {
    for (final id in plantedIds) {
      expect(moveById(id), isNotNull, reason: id);
      expect(glbMoveIds(all: true), contains(id));
    }
    expect(glbMoveIds(), containsAll(boxingIds));
    for (final (ids, group) in [
      (cheerIds, 'cheer'),
      (tumbleIds, 'fall'),
      (kickIds, 'attack'),
      (gestureIds, 'gesture'),
      (swaggerIds, 'gesture'),
      (dramaIds, 'gesture'),
      (partyIds, 'gesture'),
    ]) {
      for (final id in ids) {
        expect(glbMoveIds(), contains(id), reason: 'in every file');
        expect(gameClips[id]?.group, group, reason: id);
      }
    }
  });

  for (final (name, d) in equipBases) {
    bodyTest(name, '$name: the feet stay put and the loops close', () async {
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      final c = await instantiateFacet(model);
      final rig = rigOf(c);
      final h = model.spec.height, bad = <String>[];
      for (final id in plantedIds) {
        final m = moveById(id)!, clip = buildClip(m, rig);
        Map<String, Vector3> at(double t) {
          restPose(rig);
          clip.apply(t);
          final out = <String, Vector3>{};
          c.root.visit(Matrix4.identity(), (n, world) {
            for (final j in const [
              'footL',
              'footR',
              'handL',
              'handR',
              'head',
            ]) {
              if (identical(n, c.joints[j])) out[j] = world.getTranslation();
            }
          });
          return out;
        }

        final still = plantedStill[id]!, n = still.length - 1;
        var was = at(0);
        for (var i = 1; i < n; i++) {
          final now = at(m.duration * i / n);
          for (final (foot, on) in [
            ('footL', still[i].$1),
            ('footR', still[i].$2),
          ]) {
            final went = now[foot]! - was[foot]!
              ..y = 0;
            if (on && went.length / h > 0.006) {
              bad.add(
                '$id $foot slides ${(went.length * 100).toStringAsFixed(1)} cm at key $i',
              );
            }
          }
          was = now;
        }
        if (m.loop) {
          final a = at(0), b = at(m.duration - 1e-6);
          for (final j in a.keys) {
            if ((a[j]! - b[j]!).length / h > 0.005) bad.add('$id $j jumps');
          }
        }
      }
      c.dispose();
      expect(bad, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  for (final (name, d) in equipBases) {
    bodyTest(name, '$name: a fall rests on the floor', () async {
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      final c = await instantiateFacet(model);
      final rig = rigOf(c);
      final size = c.hipsY / FacetCharacter.liftRef, bad = <String>[];
      for (final id in [...tumbleIds, ...dramaIds, ...partyIds]) {
        final rest = plantedRest[id];
        if (rest == null) continue;
        final m = moveById(id)!, clip = buildClip(m, rig);
        final n = (m.duration * 15).round();
        for (var i = 0; i < n; i++) {
          final t = m.duration * i / n, air = rest(t).$2 * size;
          restPose(rig);
          clip.apply(t);
          updateSkins(c.root);
          var low = 9.0;
          for (final node in c.root.children) {
            final mesh = node.mesh;
            if (node.skin == null || mesh == null || !node.visible) continue;
            // (hair gives a little, loose cloth hangs by itself)
            if (!node.name.startsWith('skin:hand') &&
                !const {
                  'skin:body',
                  'skin:hem',
                  'skin:head',
                  'skin:skull',
                }.contains(node.name)) {
              continue;
            }
            for (var v = 1; v < mesh.positions.length; v += 3) {
              low = math.min(low, mesh.positions[v]);
            }
          }
          if ((low - air).abs() > 0.02 * size) {
            bad.add(
              '$id ${((low - air) * 100).toStringAsFixed(1)} cm off the '
              'floor at ${t.toStringAsFixed(2)} s',
            );
          }
        }
      }
      c.dispose();
      expect(bad, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  for (final MapEntry(key: name, value: make) in danceBodies().entries) {
    bodyTest(name, '$name: arms and legs clear of the body', () {
      final body = DanceBody(make()), bad = <String>[];
      for (final id in plantedIds) {
        final m = moveById(id)!, clip = buildClip(m, body.c);
        var deep = 0.0, what = '';
        final n = (m.duration * 20).ceil();
        for (var i = 0; i < n; i++) {
          restPose(body.c);
          clip.apply(m.duration * i / n);
          for (final e in body.check().entries) {
            if (e.value * 100 > deep) {
              deep = e.value * 100;
              what =
                  '${e.key} ${deep.toStringAsFixed(1)} cm at ${(m.duration * i / n).toStringAsFixed(2)} s';
            }
          }
        }
        if (deep > _most) bad.add('$id: $what');
      }
      expect(bad, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  for (final d in [junoDesign, keiDesign]) {
    test('${d.name}: a baked clip each, with its hands', () {
      final rig = facetRig(FacetModel.build(d.toSpec(), FacetLook.ps1));
      for (final id in plantedIds) {
        final clip = bakeGlbClip(id, rig, use: gameClips[id]);
        final hands = clip.extras['hands'] as Map;
        for (final side in ['L', 'R']) {
          expect(
            hands[side],
            moveHand(id, side) ?? 'open',
            reason: '$id $side',
          );
        }
        // A blow says when it lands, and with what.
        if (blowEvents(id) case final hits?) {
          final events = (clip.extras['events'] as List).cast<Map>();
          expect(events.length, hits.length, reason: id);
          for (final e in events) {
            expect(e['event'], 'hit', reason: id);
            expect(rig.joints, contains(e['at']), reason: id);
            expect(e['t'] as double, lessThan(moveById(id)!.duration));
          }
        }
        final fit = clip.extras['fit'] as Map?;
        expect(fit?['marker'] ?? 'green', 'green', reason: '$id $fit');
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
