// The non-anime figures' moves in the .glb leave out the keys the ones
// round them give back (clip_keys.dart). Every move on several bodies,
// against the same export with every key as baked: the same moves, as
// long, every joint in the same place on each key and between them.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// The most a joint, or a point 10 cm out from it any way, may be off, in
/// metres: a tenth of a millimetre (every joint up the chain together).
const _most = 0.0001;

Map<String, Object?> _json(Uint8List glb) => (jsonDecode(
  utf8.decode(
    glb.sublist(
      20,
      20 + ByteData.sublistView(glb).getUint32(12, Endian.little),
    ),
  ),
) as Map).cast<String, Object?>();

Map<String, Matrix4> _stand(Node root) {
  final at = <String, Matrix4>{};
  root.visit(Matrix4.identity(), (n, m) => at[n.name] = m.clone());
  return at;
}

void main() {
  for (final (what, design) in [
    ('him', RealisticDesign.dressed()),
    ('her', RealisticDesign.dressed(sex: RealisticSex.female)),
    (
      'her in a skirt',
      const RealisticDesign(
        sex: RealisticSex.female,
        outfit: ROutfit.cropTank,
        clothes: {'bottom': 'low_skirt_ruffle_dip'},
      ),
    ),
    (
      'him, tall and heavy',
      const RealisticDesign(
        outfit: ROutfit.stripedTee,
        proportions: Proportions(height: 1.15, build: 1.15, legs: 1.15),
      ),
    ),
    (
      'her, short and slight',
      const RealisticDesign(
        sex: RealisticSex.female,
        outfit: ROutfit.stripedTee,
        proportions: Proportions(height: 0.85, build: 0.85, legs: 0.85),
      ),
    ),
  ]) {
    test('$what: every move plays as it was baked', () async {
      final body = RealisticBody.build(design);
      final rig = realisticRig(body);
      final clips = [
        for (final id in realisticMoveIds(all: true))
          bakeRealisticClip(id, rig),
      ];
      Uint8List made({required bool everyKey}) => exportRealisticBody(
        design,
        clips: clips,
        faces: false,
        picture: 64,
        everyKey: everyKey,
      ).glb;
      final glb = made(everyKey: false), full = made(everyKey: true);

      // The same file but for the keys.
      final a = _json(glb), b = _json(full);
      for (final j in [a, b]) {
        for (final k in ['accessors', 'bufferViews', 'buffers']) {
          j.remove(k);
        }
        for (final m in (j['animations']! as List).cast<Map>()) {
          for (final s in (m['samplers'] as List).cast<Map>()) {
            s
              ..remove('input')
              ..remove('output');
          }
        }
        for (final m in (j['meshes']! as List).cast<Map>()) {
          for (final p in (m['primitives'] as List).cast<Map>()) {
            p
              ..remove('attributes')
              ..remove('indices');
          }
        }
        for (final s in (j['skins']! as List).cast<Map>()) {
          s.remove('inverseBindMatrices');
        }
        for (final i in (j['images']! as List).cast<Map>()) {
          i.remove('bufferView');
        }
      }
      expect(jsonEncode(a), jsonEncode(b));

      final one = await loadGltfModel(glb, name: 'figure');
      final two = await loadGltfModel(full, name: 'figure');
      expect(one.animations.keys, two.animations.keys);
      expect(one.animations, hasLength(clips.length));
      var worst = 0.0, worstAt = '';
      for (final c in clips) {
        final x = one.animations[c.name]!, y = two.animations[c.name]!;
        expect(x.duration, y.duration, reason: c.name);
        expect(x.duration, c.times.last, reason: c.name);
        // (Up to just before the end, where a loop starts again.)
        final last = y.duration - 1e-5;
        for (var k = 0; k < c.times.length; k++) {
          for (final f in [0.0, 0.37, 0.5]) {
            if (f > 0 && k + 1 == c.times.length) continue;
            final t = math.min(
              f == 0
                  ? c.times[k]
                  : c.times[k] + (c.times[k + 1] - c.times[k]) * f,
              last,
            );
            x.apply(t);
            y.apply(t);
            final p = _stand(one.node), q = _stand(two.node);
            for (final e in p.entries) {
              final r = q[e.key]!;
              for (final v in [
                Vector3.zero(),
                Vector3(0.1, 0, 0),
                Vector3(0, 0.1, 0),
                Vector3(0, 0, 0.1),
              ]) {
                final off = e.value
                    .transformed3(v.clone())
                    .distanceTo(r.transformed3(v.clone()));
                if (off > worst) {
                  worst = off;
                  worstAt = '${c.name} ${e.key} at $t';
                }
              }
            }
          }
        }
      }
      // ignore: avoid_print
      print(
        '@@ $what: ${clips.length} moves, ${full.length} to ${glb.length} '
        'bytes, most ${(worst * 1000).toStringAsFixed(4)} mm ($worstAt)',
      );
      expect(worst, lessThan(_most), reason: worstAt);
      expect(glb.length, lessThan(full.length * 0.8));
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
