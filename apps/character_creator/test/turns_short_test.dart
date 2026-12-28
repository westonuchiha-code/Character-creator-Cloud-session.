// The characters' turns in the .glb are 16-bit whole numbers (`SHORT`,
// normalized: plain glTF 2.0), but for the trunk's, the thighs' and the
// upper arms' (exactTurns). Every move the file carries, on several bodies, against the same file with
// every turn in floats: every joint in the same place, on each key and
// between them. (The non-anime figures': non_anime_keys_test.dart.)
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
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

/// Without what a key's bytes are.
Object? _bare(Uint8List glb) {
  final j = _json(glb);
  final accessors = (j['accessors']! as List).cast<Map>();
  Object? of(int i) => {...accessors[i]}
    ..remove('byteOffset')
    ..remove('bufferView')
    ..remove('componentType')
    ..remove('normalized');
  for (final m in (j['animations']! as List).cast<Map>()) {
    m['samplers'] = [
      for (final s in (m['samplers'] as List).cast<Map>())
        [of(s['input'] as int), of(s['output'] as int)],
    ];
  }
  return [j['nodes'], j['skins'], j['animations'], j['extras']];
}

Map<String, Matrix4> _stand(Node root) {
  final at = <String, Matrix4>{};
  root.visit(Matrix4.identity(), (n, m) => at[n.name] = m.clone());
  return at;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final tall = [
    for (final d in facetBaseDesigns)
      (buildModelJob((d.toJson(), FacetLook.ps1.index)).spec.height, d),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  for (final (what, design) in [
    ('Juno', junoDesign),
    ('Juno in a long skirt', junoDesign.copyWith(bottom: 'skirt_long_flowy')),
    ('the shortest', tall.first.$2),
    (
      'the tallest, as tall as the sliders go',
      tall.last.$2.copyWith(
        proportions: const Proportions(height: Proportions.max),
      ),
    ),
  ]) {
    test('$what: every move plays as in floats', () async {
      final model = buildModelJob((design.toJson(), FacetLook.ps1.index));
      final clips = glbClips(model);
      final cloth = await solveClothKeys(model, clips);
      Uint8List made({required bool floats}) => exportFacetGlb(
        model,
        clips: clips,
        clothKeys: cloth,
        faces: false,
        floatTurns: floats,
      );
      final glb = made(floats: false), full = made(floats: true);
      expect(jsonEncode(_bare(glb)), jsonEncode(_bare(full)));

      final one = await loadGltfModel(glb, name: 'figure');
      final two = await loadGltfModel(full, name: 'figure');
      expect(one.animations, hasLength(clips.length));
      var worst = 0.0, worstAt = '';
      for (final c in clips) {
        final x = one.animations[c.name]!, y = two.animations[c.name]!;
        expect(x.duration, y.duration, reason: c.name);
        // (Up to just before the end, where a loop starts again.)
        final last = y.duration - 1e-5;
        for (var k = 0; k < c.times.length; k++) {
          for (final f in [0.0, 0.5]) {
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
      expect(glb.length, lessThan(full.length * 0.9));
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
