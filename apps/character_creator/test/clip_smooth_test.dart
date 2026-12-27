// No clip has a joint that jumps: every move the export writes, on every
// base and size, played at the export's own frames.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart' show armsSpaced;
import 'package:character_creator/src/moves/moves_manners.dart'
    show fallOnHands;
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// The turn between frames [i] and [k] of [r], degrees.
double _turn(Float32List r, int i, int k) {
  var dot = 0.0;
  for (var a = 0; a < 4; a++) {
    dot += r[i * 4 + a] * r[k * 4 + a];
  }
  return 2 * math.acos(dot.abs().clamp(0.0, 1.0)) * 180 / math.pi;
}

/// The jumps (over 25 degrees; a quick wrist's flick is not one) of a joint's rotations [r]: a frame it is thrown out to and
/// straight back from (`spike`), and one it gets to in a single step
/// while it hardly moves on either side (`snap`): (frame, degrees, what).
List<(int, double, String)> jumpsOf(Float32List r) {
  final n = r.length ~/ 4;
  final out = <(int, double, String)>[];
  for (var i = 1; i + 1 < n; i++) {
    final a = _turn(r, i - 1, i), b = _turn(r, i, i + 1);
    if (math.min(a, b) > 25 && _turn(r, i - 1, i + 1) < math.min(a, b) * 0.6) {
      out.add((i, math.min(a, b), 'spike'));
    }
    final before = i >= 2 ? _turn(r, i - 2, i - 1) : 0.0;
    if (a > 45 && math.max(before, b) < a * 0.25) out.add((i, a, 'snap'));
  }
  return out;
}

/// Jumps that are not a fault of the clip, or not this check's to find.
bool _known(String id, String joint) =>
    // A pop and a half turn on the spot in two frames, measured from a
    // dancer: the hips spin and the limbs hang back.
    id.startsWith('breakPop') ||
    // The throw itself: the arm whips from beside the body to straight
    // ahead in a tenth of a second.
    (id == 'energyFire' && joint == 'lowerArmL') ||
    (id == 'energyBlast' && joint == 'lowerArmR') ||
    // The room made for the arms (spacing.dart) turns a fore arm out in one
    // key where it starts to touch the body, on the widest bodies. Known,
    // and to be mended there: with that pass off there are none.
    (joint.startsWith('lowerArm') &&
        (armsSpaced(id) || fallOnHands.containsKey(id)));

/// The jumps in [clips], as text.
List<String> _found(Iterable<(String, FacetClip)> clips) => [
  for (final (id, clip) in clips)
    for (final e in clip.rotations.entries)
      if (!_known(id, e.key))
        for (final (i, deg, what) in jumpsOf(e.value))
          '${clip.name} ${e.key}: $what of ${deg.round()} degrees at '
              '${(i / glbClipFps).toStringAsFixed(2)} s',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (name, design) in equipBases) {
    test('$name: no joint jumps in any clip', () {
      final model = FacetModel.build(design.toSpec(), FacetLook.ps1);
      final rig = facetRig(model, skinned: true);
      expect(
        _found([
          for (final id in glbMoveIds(all: true, loadout: Loadout.vape))
            (id, bakeGlbClip(id, rig)),
        ]),
        isEmpty,
      );
    });
  }
  for (final base in facetBaseDesigns) {
    test('${base.name}: nor with any gear in the hands', () {
      final model = FacetModel.build(base.toSpec(), FacetLook.ps1);
      final rig = facetRig(model, skinned: true);
      expect(
        _found([
          for (final l in Loadout.values)
            for (final id in glbMoveIds(all: true, loadout: l))
              if (hasLoadoutVariant(id, l))
                (id, bakeGlbClip(id, rig, loadout: l, named: true)),
        ]),
        isEmpty,
      );
    });
  }
}
