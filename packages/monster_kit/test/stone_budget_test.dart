// A body made out of stones keeps under its triangles with every shell plate
// and every element's part on it at once, rock's and the others', whatever
// body that is.
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  final kind = scorpionCrabType;
  final start = kind.presets.firstWhere((d) => d.name == 'Stone Scorpion');
  final plates = kind.slot('plates')!.options;
  final parts = kind.slot('elementParts')!.options;

  // (Ones with many stones, and many faces beside them.)
  for (final (name, body) in const [
    ('as it is ready-made', <String, String>{}),
    (
      'ten legs, feelers, a segmented back',
      {
        'legCount': '10',
        'legType': 'stout',
        'eyes': 'compound',
        'feelers': 'whips',
        'back': 'segments',
        'claws': 'spiny',
        'tailTip': 'club',
      },
    ),
    (
      'a round shell with a spiral',
      {
        'shell': 'round',
        'back': 'spiral',
        'tail': 'none',
        'claws': 'crusher',
        'legType': 'spiky',
        'eyes': 'stalks',
        'feelers': 'antennae',
      },
    ),
  ]) {
    test('every plate with every element part, $name', () {
      final over = <String>[];
      for (final p in plates) {
        for (final e in parts) {
          final d = MonsterKit.repair(
            start.copyWith(
              parts: {
                ...start.parts,
                ...body,
                'plates': p.id,
                'elementParts': e.id,
              },
            ),
          );
          final m = buildScorpionCrabModel(d, FacetLook.ps1, moves: false);
          if (m.triangles >= 3200) {
            over.add('${p.id} + ${e.id}: ${m.triangles}');
          }
        }
      }
      expect(over, isEmpty, reason: over.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
