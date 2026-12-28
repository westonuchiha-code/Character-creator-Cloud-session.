// A bent arm, leg or neck keeps its thickness: nothing is squeezed flat at
// a joint or pinched where it goes into a shoe, in any move, on any body,
// on the stage and in the .glb a game gets.
//
// The limbs are cut into slices, followed on the skin as it is posed and
// measured against the figure standing (limb_shape.dart). With the elbows
// and knees one ring of points each and their skin a mix of the two bones,
// the shin came down to 45% of its thickness kneeling and the fore arm to
// 26%: a noodle.
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases, expectNoneOnRegular;
import 'limb_shape.dart';

/// The least a slice may come down to, of its thickness standing, the
/// thinnest way through it: two thirds (a foot pointed right back creases
/// the leg over its heel about that much).
const _least = 0.66;

/// Not mended: at the sliders' shortest end a push-up's shins, lifted off
/// the floor, fold thin, and going down to kneel does it for a moment
/// (CREATOR_PROBLEMS.md).
bool _left(String name, String id) =>
    name.endsWith('short') && const {'pushUp', 'kneel'}.contains(id);

/// The moves that bend the body the furthest: these on every body, every
/// move on the three usual ones.
const _deep = [
  'kneel', 'seizaBow', 'dogeza', 'sadKneel', 'emoGrief', //
  'poseSitBack', 'sit', 'crouch', 'pushUp', 'fall', 'emoGuilt',
  'emoEmbarrassment', 'poseHipsBackMirror', 'clubCheer',
];

/// Every slice of [clip] thinner than it may be, at [steps] times in it.
void _thin(
  LimbProbe probe,
  void Function() rest,
  AnimationClip clip,
  int steps,
  Map<String, (double, String)> worst,
) {
  for (var i = 0; i <= steps; i++) {
    rest();
    final t = clip.duration * i / steps;
    clip.apply(t);
    for (final MapEntry(key: s, :value) in probe.thickness().entries) {
      if (value >= _least) continue;
      if (value >= (worst[s.name]?.$1 ?? 1)) continue;
      worst[s.name] = (value, '${clip.name} at ${t.toStringAsFixed(2)} s');
    }
  }
}

String _said(Map<String, (double, String)> worst) => [
  for (final e in worst.entries)
    '${e.key} is ${(e.value.$1 * 100).round()}% as thick: ${e.value.$2}',
].join('\n');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (i, (name, design)) in equipBases.indexed) {
    final usual = const [1, 4, 7].contains(i);
    test(
      '$name: arms, legs and neck stay round, ${usual ? 'every' : 'the '
                'deepest'} move',
      () {
        final rig = facetRig(
          buildModelJob((design.toJson(), 0)),
          skinned: true,
        );
        restPose(rig);
        final probe = LimbProbe(
          rig.root,
          rig.root.children.firstWhere((c) => c.name == 'skin:body'),
        );
        expect(
          probe.slices.length,
          greaterThan(name.contains('short') ? 30 : 50),
        );
        final worst = <String, (double, String)>{};
        for (final id in usual ? glbMoveIds(all: true) : _deep) {
          if (_left(name, id)) continue;
          final clip = buildClip(moveById(id)!, rig);
          _thin(probe, () => restPose(rig), clip, 8, worst);
        }
        expectNoneOnRegular([if (worst.isNotEmpty) '$name: ${_said(worst)}']);
      },
      timeout: const Timeout(Duration(minutes: 6)),
    );
  }

  test('and in the exported .glb', () async {
    for (final i in const [1, 4, 7]) {
      final (name, design) = equipBases[i];
      final model = await loadGltfModel(
        facetGlbJob((design.toJson(), FacetLook.ps1.index)),
        name: name,
      );
      Node? body;
      final rest = <Node, (Vector3, Quaternion)>{};
      model.node.visit(Matrix4.identity(), (n, _) {
        if (n.name == 'mesh_body') body = n;
        rest[n] = (n.position.clone(), n.rotation.clone());
      });
      final probe = LimbProbe(model.node, body!);
      expect(
        probe.slices.length,
        greaterThan(name.contains('short') ? 30 : 50),
        reason: name,
      );
      final worst = <String, (double, String)>{};
      var clips = 0;
      for (final id in _deep) {
        final clip = model.animations[id];
        if (clip == null) continue; // (one of the "all moves" file's)
        clips++;
        _thin(
          probe,
          () {
            for (final e in rest.entries) {
              e.key
                ..position = e.value.$1
                ..rotation = e.value.$2;
            }
          },
          clip,
          8,
          worst,
        );
      }
      expect(clips, greaterThan(8), reason: name);
      expect(worst, isEmpty, reason: '$name\n${_said(worst)}');
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}
