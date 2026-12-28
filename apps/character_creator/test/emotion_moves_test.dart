// A body pose for every mood (moves_emotion.dart), on every base (the
// three frames at three sizes and both extreme sliders), on the figure as
// the stage builds it. The new poses played through (the older moves a
// mood uses, sad or cheer, are checked where they were made):
//  * nothing goes through the floor (kneeling: no lower than seiza), and
//    the feet stay on it (a heel up, on the toes or a little bounce, never
//    off it);
//  * the arms keep out of the body (as standing at rest);
//  * a hand laid on the figure (a cheek, the chin, the heart, a hip...)
//    is on it: touching, not off in the air, not sunk into it.
// They are listed on the Moves page and in a game export, each clip
// naming its mood and the mood's face textures.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_emotion.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves/skin_bones.dart';
import 'package:character_creator/src/moves/spacing.dart' show armOverlap;
import 'package:character_creator/src/moves_picker.dart' show moveGroups;
import 'package:character_creator/src/render.dart' show facetGlbJob;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'npc_bodies.dart';
import 'equip_fit_common.dart' show equipBases;

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// Each skin's points with their main joints.
List<(Node, List<String>)> _skins(FacetCharacter c) => [
  for (final n in c.root.children)
    if (n.skin case final skin? when n.name.startsWith('skin:'))
      (
        n,
        [
          for (var v = 0; v < n.mesh!.vertexCount; v++)
            () {
              var best = 0;
              for (var k = 1; k < 4; k++) {
                if (skin.weights[v * 4 + k] > skin.weights[v * 4 + best]) {
                  best = k;
                }
              }
              return boneAt(skin, v * 4 + best).name;
            }(),
        ],
      ),
];

List<Vector3> _points(
  List<(Node, List<String>)> skins,
  bool Function(String joint) which,
) => [
  for (final (n, main) in skins)
    for (var v = 0; v < main.length; v++)
      if (which(main[v]))
        Vector3(
          n.mesh!.positions[v * 3],
          n.mesh!.positions[v * 3 + 1],
          n.mesh!.positions[v * 3 + 2],
        ),
];

/// The triangles of the skins whose corners [which] all picks, as posed.
List<(Vector3, Vector3, Vector3)> _triangles(
  List<(Node, List<String>)> skins,
  bool Function(String joint) which,
) {
  final out = <(Vector3, Vector3, Vector3)>[];
  for (final (n, main) in skins) {
    final p = n.mesh!.positions, ix = n.mesh!.indices;
    Vector3 at(int v) => Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
    for (var t = 0; t + 2 < ix.length; t += 3) {
      if (which(main[ix[t]]) &&
          which(main[ix[t + 1]]) &&
          which(main[ix[t + 2]])) {
        out.add((at(ix[t]), at(ix[t + 1]), at(ix[t + 2])));
      }
    }
  }
  return out;
}

/// The point of triangle abc nearest [p].
Vector3 _closest(Vector3 p, Vector3 a, Vector3 b, Vector3 c) {
  final ab = b - a, ac = c - a, ap = p - a;
  final d1 = ab.dot(ap), d2 = ac.dot(ap);
  if (d1 <= 0 && d2 <= 0) return a;
  final bp = p - b, d3 = ab.dot(bp), d4 = ac.dot(bp);
  if (d3 >= 0 && d4 <= d3) return b;
  final vc = d1 * d4 - d3 * d2;
  if (vc <= 0 && d1 >= 0 && d3 <= 0) return a + ab * (d1 / (d1 - d3));
  final cp = p - c, d5 = ab.dot(cp), d6 = ac.dot(cp);
  if (d6 >= 0 && d5 <= d6) return c;
  final vb = d5 * d2 - d1 * d6;
  if (vb <= 0 && d2 >= 0 && d6 <= 0) return a + ac * (d2 / (d2 - d6));
  final va = d3 * d6 - d5 * d4;
  if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) {
    return b + (c - b) * ((d4 - d3) / ((d4 - d3) + (d5 - d6)));
  }
  final den = 1 / (va + vb + vc);
  return a + ab * (vb * den) + ac * (vc * den);
}

bool _arm(String j) =>
    j.startsWith('upperArm') ||
    j.startsWith('lowerArm') ||
    j.startsWith('hand');
bool _foot(String j) => j.startsWith('foot') || j.startsWith('toe');

/// The joints a touch's spot is on.
bool Function(String) _on(EmotionTouch t) => switch (t.spot) {
  Spot.eyes ||
  Spot.cheek ||
  Spot.mouth ||
  Spot.chin ||
  Spot.forehead ||
  Spot.temple ||
  Spot.backHead ||
  Spot.nape => (j) => j == 'head' || j == 'neck',
  Spot.knee => (j) => j.startsWith('upperLeg') || j.startsWith('lowerLeg'),
  _ => (j) => !_arm(j) && !_foot(j) && j != 'head',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final ids = emotionMoveIds;

  test('every mood has a body pose, listed on the Moves page', () {
    expect(emotionMoves.length, Mood.values.length);
    expect([for (final e in emotionMoves) e.mood], Mood.values);
    for (final e in emotionMoves) {
      expect(moveById(e.move), isNotNull, reason: e.move);
      expect(moodOfMove(e.move), e.mood, reason: e.move);
      if (e.action case final a?) {
        expect(moveById(a), isNotNull, reason: a);
        expect(moodOfMove(a), e.mood, reason: a);
      }
    }
    // (each mood once over the groups)
    final grouped = [for (final (_, list) in emotionGroups) ...list];
    expect(grouped.toSet(), ids.toSet());
    expect(grouped.length, ids.length);
    final listed = {
      for (final (name, list) in moveGroups)
        if (name.startsWith('Emotions: '))
          for (final m in list) m.id,
    };
    expect(listed, ids.toSet());
    for (final m in emotionPoses) {
      expect(m.loop, isTrue, reason: m.id);
    }
  });

  test('every emotion move is in the game export, naming its mood', () {
    final glb = facetGlbJob((junoDesign.toJson(), FacetLook.ps1.index));
    final anims = {
      for (final a in _json(glb)['animations'] as List)
        (a as Map)['name'] as String: a['extras'] as Map,
    };
    for (final e in emotionMoves) {
      for (final id in [e.move, ?e.action]) {
        expect(glbMoveIds(), contains(id));
        final x = anims[id];
        expect(x, isNotNull, reason: id);
        expect(x!['mood'], e.mood.name, reason: id);
        expect(x['face'], 'mood_${e.mood.name}', reason: id);
        expect(x['faceTalk'], 'mood_${e.mood.name}_talk', reason: id);
      }
    }
    // (the faces themselves are in the file: gltf_export.dart's moods)
    final faces = (_json(glb)['extras'] as Map)['faces'] as Map;
    for (final m in Mood.values) {
      expect(faces['moods'], contains('mood_${m.name}'));
    }
  });

  for (final (name, design) in equipBases) {
    bodyTest(
      name,
      '$name: the emotion poses keep to the floor, the arms clear '
      'and the hands where they are laid',
      () async {
        final model = FacetModel.build(design.toSpec(), FacetLook.ps1);
        final c = await instantiateFacet(model);
        final rig = Character(
          'human',
          c.root,
          c.joints,
          c.rest,
          c.hipsY,
          liftRef: FacetCharacter.liftRef,
        );
        final s = model.spec.hipsY / FacetCharacter.liftRef;
        // (the arms' own size, for the hands: short legs leave them long)
        final a = c.joints['handL']!.position.length / 0.235;
        final skins = _skins(c);
        // (spaceArms measures the figure: any spaced clip does)
        buildClip(moveById('idle')!, rig);
        // Seiza as the manners moves kneel (hand_place.dart sets the hips
        // on the heels for both): the floor as for them.
        double peak(String id, double from, double to, {bool legs = true}) {
          final m = moveById(id)!;
          final clip = buildClip(m, rig);
          var most = 0.0;
          for (var k = 0; k <= 6; k++) {
            restPose(rig);
            clip.apply(from + (to - from) * k / 6);
            most = math.max(most, armOverlap(rig.root, legs: legs).$1);
          }
          return most;
        }

        // The hands as the manners moves lay them (the same hand_place.dart
        // solvers): low folded, palm to palm, on the thighs in seiza. A big
        // round body on short arms (the Mini frame's puffer vest, the short
        // sliders) has them sink into it there too: the emotion poses must
        // be no deeper than the manners moves on the same body.
        // Kneeling: no lower than seiza as the manners moves kneel.
        final seiza = buildClip(moveById('seizaBow')!, rig);
        restPose(rig);
        seiza.apply(0);
        updateSkins(rig.root);
        final kneelLow = _points(
          skins,
          (_) => true,
        ).map((p) => p.y).reduce(math.min);
        final asManners = {
          'low': peak('eshakuFolded', 0.5, 1.8),
          'palms': peak('gassho', 0.8, 3.9),
          'lap': peak('seizaBow', 0, 0.5, legs: false),
        };
        final bad = <String>[];
        final report = StringBuffer();
        String cm(double v) => (v * 100).toStringAsFixed(1);
        for (final id in [for (final m in emotionPoses) m.id]) {
          final m = moveById(id)!;
          final clip = buildClip(m, rig);
          final touches = emotionTouch[id] ?? const <EmotionTouch>[];
          final down =
              emotionKneel.contains(id) ||
              emotionLap.containsKey(id) ||
              emotionKnees.contains(id);
          final touching = {for (final t in touches) t.side};
          var lowest = double.infinity, low = '', feet = -double.infinity;
          var overlap = 0.0, where = '';
          var far = 0.0;
          const n = 8;
          for (var k = 0; k < n; k++) {
            restPose(rig);
            clip.apply(m.duration * k / n);
            updateSkins(rig.root);
            for (final (node, main) in skins) {
              final p = node.mesh!.positions;
              for (var v = 0; v < main.length; v++) {
                if (p[v * 3 + 1] < lowest) {
                  (lowest, low) = (p[v * 3 + 1], main[v]);
                }
              }
            }
            if (!down) {
              feet = math.max(
                feet,
                _points(skins, _foot).map((p) => p.y).reduce(math.min),
              );
            }
            // (an arm laid on the figure touches it: the other one is kept
            // out of the body)
            final (o, w) = armOverlap(
              rig.root,
              head: !emotionAtHead.contains(id),
              legs: !down,
            );
            if (o > overlap && !touching.contains(w.isEmpty ? '' : w[0])) {
              (overlap, where) = (o, w);
            }
            for (final t in touches) {
              final hand = _points(skins, (j) => j == 'hand${t.side}');
              final on = _triangles(skins, _on(t));
              var near = double.infinity;
              for (final h in hand) {
                for (final (a, b, c) in on) {
                  near = math.min(near, (h - _closest(h, a, b, c)).length2);
                }
              }
              far = math.max(far, math.sqrt(near));
            }
          }
          report.writeln(
            '$id: lowest ${cm(lowest)} ($low) feet ${cm(feet)} '
            'arms in ${cm(overlap)} $where hand off ${cm(far)}',
          );
          final floor = emotionKneel.contains(id) || emotionLap.containsKey(id)
              ? math.min(-0.012 * s, kneelLow - 0.01 * s)
              : -0.012 * s;
          if (lowest < floor) {
            bad.add('$id through the floor ${cm(lowest)} ($low)');
          }
          if (!down && feet > 0.03 * s) bad.add('$id feet off ${cm(feet)}');
          // (folded arms lie on the chest: their touch allowed, at least as
          // much as a small body's round front gives)
          final allowed = emotionFolded.contains(id)
              ? math.max(0.055 * a, 0.045)
              : 0.02 * a +
                    switch (id) {
                      _ when emotionLowHands.containsKey(id) =>
                        asManners['low']!,
                      _ when emotionPalms.containsKey(id) =>
                        asManners['palms']!,
                      _ when emotionLap.containsKey(id) => asManners['lap']!,
                      _ => 0.0,
                    };
          if (overlap > allowed) {
            bad.add('$id arm in body ${cm(overlap)} $where');
          }
          // On it: within a few centimetres of the surface (a low-poly face
          // curves away under a flat hand; a big head on short arms, the Mini
          // frame's, is held at its side), or as far out as the touch says.
          final out = touches.fold(0.0, (a, t) => math.max(a, t.out));
          if (far > math.max(0.035 * a, 0.032) + out * a) {
            bad.add('$id hand off its spot ${cm(far)}');
          }
        }
        // ignore: avoid_print
        if (const bool.fromEnvironment('REPORT')) print('$name\n$report');
        expect(bad, isEmpty, reason: '$name\n$report');
      },
    );
  }
}
