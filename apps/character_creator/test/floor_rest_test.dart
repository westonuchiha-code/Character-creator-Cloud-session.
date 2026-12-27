// The moves that fall, lie, kneel down and get up rest on the floor on
// every body and size: the exported clips' own frames, by the figure's
// skin (floor_rest.dart).
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/floor_rest.dart';
import 'package:character_creator/src/moves/moves.dart' show restPose;
import 'package:character_creator/src/moves/moves_more.dart' show jumpTimings;
import 'package:character_creator/src/moves/rig.dart' show Character;
import 'package:character_creator/src/moves/skin_bones.dart' show boneAt;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// Puts [rig] in frame [i] of [clip].
void _pose(Character rig, FacetClip clip, int i) {
  restPose(rig);
  for (final e in clip.rotations.entries) {
    final q = e.value;
    rig.joints[e.key]!.rotation = Quaternion(
      q[i * 4],
      q[i * 4 + 1],
      q[i * 4 + 2],
      q[i * 4 + 3],
    );
  }
  rig.joints['hips']!.position = Vector3(
    clip.hips[i * 3],
    clip.hips[i * 3 + 1],
    clip.hips[i * 3 + 2],
  );
}

/// The lowest height (centimetres) of the figure's trunk, hands, whole
/// body, and hair or hat.
({double trunk, double hands, double body, double hair}) _lows(Character rig) {
  final worlds = <Node, Matrix4>{};
  for (final child in rig.root.children) {
    child.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
  }
  var trunk = 1e9, body = 1e9, hair = 1e9;
  final hand = {'handL': 1e9, 'handR': 1e9};
  for (final child in rig.root.children) {
    final skin = child.skin, mesh = child.mesh;
    if (skin == null || mesh == null) continue;
    final part = child.name.replaceFirst('skin:', '');
    skin.update(mesh, worlds[child]!, worlds);
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    final p = mesh.positions;
    for (var v = 0; v < mesh.vertexCount; v++) {
      final y =
          100 *
          worlds[child]!
              .transformed3(Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]))
              .y;
      if (part == 'hair' || part == 'hat') {
        hair = math.min(hair, y);
        continue;
      }
      if (!const {'body', 'hem', 'head', 'skull'}.contains(part)) continue;
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      // (a bend's helper bone counts as the joint it helps)
      final j = boneAt(skin, v * per + best).name;
      // (loose cloth lies down by itself)
      if (!facetJoints.contains(j)) continue;
      body = math.min(body, y);
      // (a shoulder's helper bones carry the edge of the chest: what a
      // sleeper on the side lies on)
      final own = skin.joints[skin.jointIndices[v * per + best]].name;
      if (const {'hips', 'spine', 'chest'}.contains(j) ||
          own.startsWith('bend_upperArm')) {
        trunk = math.min(trunk, y);
      }
      if (hand[j] case final low?) hand[j] = math.min(low, y);
    }
  }
  return (
    trunk: trunk,
    hands: hand.values.reduce(math.max),
    body: body,
    hair: hair,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (name, design) in equipBases) {
    test('$name: falling, lying, kneeling and getting up on the floor', () {
      final model = FacetModel.build(design.toSpec(), FacetLook.ps1);
      final rig = facetRig(model, skinned: true);
      final clips = {for (final id in floorRestMoves) id: bakeGlbClip(id, rig)};
      int last(String id) => clips[id]!.times.length - 1;

      // Never sunk in and never over it, in any frame.
      for (final e in clips.entries) {
        for (var i = 0; i < e.value.times.length; i += 2) {
          _pose(rig, e.value, i);
          final at = '$name ${e.key} ${e.value.times[i].toStringAsFixed(2)} s';
          expect(_lows(rig).body, closeTo(0, 1.5), reason: at);
        }
      }

      // Lying, it is the back or the chest that lies there (asleep on the
      // side, on one arm).
      for (final (id, i, most) in [
        ('ko', last('ko'), 1.5),
        ('koLying', 0, 1.5),
        ('koLying', last('koLying') ~/ 2, 1.5),
        ('dead', 0, 1.5),
        ('lie', last('lie'), 1.5),
        ('sleep', 0, 6.5),
        ('revive', 0, 1.5),
        // (sitting up, on its seat)
        ('revive', 31, 2.5),
      ]) {
        _pose(rig, clips[id]!, i);
        final low = _lows(rig);
        expect(low.trunk, lessThan(most), reason: '$name $id: the trunk');
        // (thick hair and a hat give, but are not buried)
        expect(low.hair, greaterThan(-12), reason: '$name $id: hair');
      }

      // Grief ends on both hands.
      _pose(rig, clips['sadKneel']!, last('sadKneel'));
      expect(_lows(rig).hands, lessThan(1.5), reason: '$name sadKneel');

      // Knocked out, lying there and coming to are one pose.
      final ko = clips['ko']!, end = last('ko');
      for (final next in ['koLying', 'revive']) {
        for (final j in facetJoints) {
          var dot = 0.0;
          for (var k = 0; k < 4; k++) {
            dot +=
                ko.rotations[j]![end * 4 + k] * clips[next]!.rotations[j]![k];
          }
          expect(dot.abs(), closeTo(1, 1e-4), reason: '$name $next $j');
        }
        for (var k = 0; k < 3; k++) {
          expect(
            ko.hips[end * 3 + k],
            closeTo(clips[next]!.hips[k], 2e-3),
            reason: '$name $next hips',
          );
        }
      }
    });

    test('$name: a big jump pushes off and lands on the floor', () {
      final model = FacetModel.build(design.toSpec(), FacetLook.ps1);
      final rig = facetRig(model, skinned: true);
      final stand = rig.joints['hips']!.position.y;
      for (final MapEntry(key: id, value: jump) in jumpTimings.entries) {
        final clip = bakeGlbClip(id, rig);
        double hips(int i) => clip.hips[i * 3 + 1];
        var top = 0.0, crouch = 1e9;
        for (var i = 0; i < clip.times.length; i++) {
          final t = clip.times[i];
          final at = '$name $id ${t.toStringAsFixed(2)} s';
          _pose(rig, clip, i);
          final low = _lows(rig).body;
          // Never sunk in; on it before the push and after the landing.
          expect(low, greaterThan(-0.5), reason: at);
          if (t < jump.takeOff - 0.17 || t > jump.land + 0.1) {
            expect(low, lessThan(1.5), reason: at);
          }
          top = math.max(top, hips(i));
          if (t < jump.takeOff) crouch = math.min(crouch, hips(i));
          // From the crouch to the top the body only goes up.
          if (t > jump.takeOff - 0.13 && t < jump.apex - 0.04) {
            expect(hips(i), greaterThan(hips(i - 1)), reason: at);
          }
        }
        // As high a jump as its data says, for its size.
        expect(
          (top - stand) / stand,
          closeTo((jump.height + 0.05) / 0.95, 0.12),
          reason: '$name $id: how high',
        );
        expect(crouch, lessThan(stand * 0.75), reason: '$name $id');
      }
    });
  }
}
