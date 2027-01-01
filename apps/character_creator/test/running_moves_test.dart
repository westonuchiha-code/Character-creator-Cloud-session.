// Running with full bags, and shot on the run (moves_running.dart), read
// back from the exported files: the feet hold the ground, the bags' loop
// closes, the shot starts and ends as the run does, and the clip says what
// the hands hold, when the shot lands and which face goes with it.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/moves/moves_running.dart';
import 'package:character_creator/src/moves_picker.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Vector3> _at(GltfModel m, String id, double t) {
  m.animations[id]!.apply(t);
  final out = <String, Vector3>{};
  m.node.visit(Matrix4.identity(), (n, w) {
    if (n.name case final name?) out[name] ??= w.getTranslation();
  });
  return out;
}

const _joints = [
  'hips', 'chest', 'head', 'handL', 'handR', 'lowerLegL', 'lowerLegR', //
  'footL', 'footR',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the picker lists them', () {
    final group = moveGroups
        .firstWhere((g) => g.$1 == 'Running with something going on')
        .$2;
    expect([for (final m in group) m.id], runningIds);
  });

  final files = <String, Uint8List Function()>{
    for (final d in [junoDesign, keiDesign])
      d.name: () => facetGlbJob((d.toJson(), FacetLook.ps1.index)),
    for (final (body, outfit) in const [
      ('male', 'hoodie'),
      ('female', 'cropTank'),
    ])
      'realistic $body': () => realisticGlbJob((
        {
          'kind': 'character',
          'model': 'realistic',
          'name': body,
          'body': body,
          'outfit': outfit,
        },
        const ['run', ...runningIds],
        true,
        512,
      )),
  };
  for (final MapEntry(key: name, value: make) in files.entries) {
    test('$name: the exported runs', () async {
      final glb = make();
      final length = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(
        utf8.decode(Uint8List.sublistView(glb, 20, 20 + length)),
      ) as Map;
      Map extras(String id) =>
          (json['animations'] as List).firstWhere(
                (a) => a['name'] == id,
              )['extras']
              as Map;
      final m = await loadGltfModel(glb);
      final stands = _at(m, 'run', 0)['head']!.y;

      // The bags.
      final bags = extras('runBags');
      expect(bags['loop'], isTrue);
      expect(bags['hands'], {'L': 'fist', 'R': 'fist'});
      expect(
        [for (final h in bags['held'] as List) (h['item'], h['attach'])],
        [('bag', 'grip_L'), ('bag', 'grip_R')],
      );
      final v = (bags['rootSpeed'] as num).toDouble();
      final d = m.animations['runBags']!.duration;
      expect(v, greaterThan(1.5));
      for (final (foot, from) in const [('footL', 0.05), ('footR', 0.55)]) {
        final a = _at(m, 'runBags', d * from)[foot]!;
        final b = _at(m, 'runBags', d * (from + 0.14))[foot]!;
        expect(
          (b.z - a.z + v * d * 0.14).abs() / stands,
          lessThan(0.03),
          reason: '$foot slides',
        );
      }
      final first = _at(m, 'runBags', 0), last = _at(m, 'runBags', d - 1e-4);
      for (final j in _joints) {
        expect(
          (first[j]! - last[j]!).length / stands,
          lessThan(0.005),
          reason: '$j jumps where the loop closes',
        );
      }
      // Held up: the grips over the elbows, out beside the body, at every
      // moment of it.
      for (var i = 0; i < 12; i++) {
        final w = _at(m, 'runBags', d * i / 12);
        for (final s in ['L', 'R']) {
          final grip = w['grip_$s']!, side = s == 'L' ? 1 : -1;
          expect(grip.y, greaterThan(w['lowerArm$s']!.y), reason: s);
          expect(
            (grip.x - w['upperArm$s']!.x) * side,
            greaterThan(0),
            reason: s,
          );
        }
      }

      // The shot.
      final shot = extras('runShot');
      expect(shot['loop'], isFalse);
      expect(shot['from'], {'clip': 'run', 'at': 0});
      expect(shot['next'], {'clip': 'run', 'at': 0});
      expect((shot['cues'] as List).single['name'], 'shot');
      final pictures = {for (final t in json['textures'] as List) t['name']};
      for (final f in shot['faces'] as List) {
        expect(pictures, contains(f['face']));
      }
      final long = m.animations['runShot']!.duration;
      final off = (shot['rootOffset'] as List).cast<num>();
      expect(off[1], greaterThan(3));
      expect(off[0].abs(), lessThan(0.3));
      final run = _at(m, 'run', 0);
      for (final (t, x, z) in [
        (0.0, 0.0, 0.0),
        (long - 1e-4, off[0].toDouble(), off[1].toDouble()),
      ]) {
        final w = _at(m, 'runShot', t);
        for (final j in _joints) {
          expect(
            (w[j]! - Vector3(x, 0, z) - run[j]!).length / stands,
            lessThan(0.02),
            reason: '$j at $t is not where the run has it',
          );
        }
      }
      // The hand at the chest in the middle of it (a man's chest is deep).
      final hurt = _at(m, 'runShot', 0.65);
      expect((hurt['handL']! - hurt['chest']!).length / stands, lessThan(0.19));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
