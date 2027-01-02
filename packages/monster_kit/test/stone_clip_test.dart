// A body made out of stones: no corner of one comes out through the next, no
// joint opens and no limb goes through another, at any moment of any move, on
// the ready-made one and on builds as unlike it as they come.
//   ONLY=whip  one of them; MOVE=run  in one move
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import 'stone_clip_checks.dart';

const _move = String.fromEnvironment('MOVE');
const _only = String.fromEnvironment('ONLY');

void main() {
  final kind = MonsterKit.of('scorpionCrab')!;
  final start = kind.presets.firstWhere((d) => d.name == 'Stone Scorpion');
  MonsterDesign but(Map<String, String> parts, [Map<String, double>? sizes]) =>
      MonsterKit.repair(
        start.copyWith(
          parts: {...start.parts, ...parts},
          sizes: {...start.sizes, ...?sizes},
        ),
      );
  Map<String, double> all(double Function(MonsterSlider s) of) => {
    for (final s in kind.sliders) s.id: of(s),
  };
  final heavy = but({
    'legCount': '10',
    'claws': 'crusher',
    'elementParts': 'waterAll',
  });

  // (How every build does is looked at ten times a second and more.)
  final cast = {
    'Stone Scorpion': (start, 2),
    'ten legs, no tail': (
      but({
        'legCount': '10',
        'tail': 'none',
        'shell': 'wide',
        'back': 'tucked',
        'claws': 'crusher',
        'stance': 'sideways',
        'eyes': 'stalks',
      }),
      4,
    ),
    'spiral shell': (
      but({'back': 'spiral', 'shell': 'round', 'tail': 'none'}),
      4,
    ),
    'whip tail': (
      but({
        'tail': 'whip',
        'shell': 'dome',
        'back': 'plate',
        'legType': 'spindly',
        'legCount': '6',
      }),
      4,
    ),
    'smallest': (but({}, all((s) => s.min)), 4),
    'biggest': (but({}, all((s) => s.max)), 4),
    // (Everything that stands on a shell, a limb or a tail.)
    'spines, a bulb, fangs': (
      but({
        'plates': 'spines',
        'tailTip': 'bulb',
        'jaws': 'fangs',
        'legType': 'hairy',
        'eyes': 'glare',
        'claws': 'spiny',
      }),
      4,
    ),
    'cones, a club, side jaws, paddles': (
      but({
        'plates': 'cones',
        'tailTip': 'club',
        'jaws': 'mandibles',
        'legType': 'paddle',
        'claws': 'mitts',
      }),
      4,
    ),
    'slabs, a blade, sickle legs': (
      but({
        'plates': 'armour',
        'tailTip': 'blade',
        'legType': 'blade',
        'claws': 'raptor',
        'eyes': 'single',
      }),
      4,
    ),
    'thorns, a pincer, toothed claws': (
      but({
        'plates': 'thorns',
        'tailTip': 'pincer',
        'legType': 'spiky',
        'claws': 'cleaver',
      }),
      4,
    ),
    // (So much else on it that its stones are cut the plainest.)
    'plainest stones': (heavy, 4),
  };
  test('the one with the most on it keeps to its budget', () {
    for (final claws in const ['crusher', 'spiny', 'raptor']) {
      final d = heavy.copyWith(parts: {...heavy.parts, 'claws': claws});
      final m = buildMonsterModel(d, FacetLook.ps1);
      expect(m.triangles, lessThan(3200), reason: claws);
    }
  });

  for (final e in cast.entries) {
    if (_only.isNotEmpty && !e.key.contains(_only)) continue;
    test('${e.key}: stones meet cleanly in every move', () {
      final (design, every) = e.value;
      final r = walkStones(
        design,
        every: every,
        move: _move.isEmpty ? null : _move,
        // (What its weed and water leave of its triangles.)
        most: identical(design, heavy) ? 2854 : 3190,
      );
      // ignore: avoid_print
      print('${e.key}: ${stoneReport(r)}');
      // (Of the monster's size. Every slider up as far as it goes crowds
      // its limbs; the ready-made one has the most room.)
      final own = design == start;
      expect(StoneReport.worst(r.chips), lessThan(0.02 * r.unit));
      expect(r.count / r.moments, lessThan(own ? 1 : 2.5));
      expect(
        StoneReport.worst(r.deep),
        lessThan((own ? 0.02 : 0.045) * r.unit),
      );
      expect(StoneReport.worst(r.gaps), lessThan(0.001 * r.unit));
      // (Nothing in an eye, nor up in front of it.)
      expect(StoneReport.worst(r.eyes), lessThan(0.02));
    });
  }
}
