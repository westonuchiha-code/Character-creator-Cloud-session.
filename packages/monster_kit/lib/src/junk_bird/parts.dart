/// The junkyard bird: what a design of it may choose. Its wings, back
/// and head are the Car Creator's own parts, in three paints.
library;

import '../design.dart';
import '../registry.dart';
import 'build.dart' show junkBirdPaint, junkBirdPaint2, junkBirdPaint3;
import 'moves.dart';

const _paints = <int>[
  0xFFFF5FA2,
  0xFF8FE3C0,
  0xFFF2B632,
  0xFF4FB9FF,
  0xFFFF7A1A,
  0xFFF6E9C8,
  0xFF5A1E5C,
  0xFFF4E94B,
  0xFF1FC2BC,
  0xFFC6F135,
  0xFFD9322E,
  0xFF33363D,
];

final junkBirdType = MonsterType(
  id: 'junkBird',
  label: 'Junkyard bird (boss)',
  areas: const [
    MonsterArea('parts', 'Parts', 'full'),
    MonsterArea('colours', 'Colours', 'full'),
  ],
  slots: const [
    MonsterSlot('tips', 'Feather tips', [
      MonsterOption('wipers', 'Wiper blades'),
      MonsterOption('none', 'None'),
    ], area: 'parts'),
    MonsterSlot('crest', 'Crest', [
      MonsterOption('wipers', 'Wiper blades'),
      MonsterOption('pipes', 'Exhaust pipes'),
      MonsterOption('none', 'Bald'),
    ], area: 'parts'),
    MonsterSlot('wear', 'Paint wear', [
      MonsterOption('scratched', 'Scratched'),
      MonsterOption('showroom', 'Fresh paint'),
      MonsterOption('weathered', 'Weathered'),
      MonsterOption('rusty', 'Rusty'),
    ], area: 'parts'),
  ],
  sliders: const [],
  channels: const [
    MonsterChannel(
      'paint',
      'Feathers and back',
      junkBirdPaint,
      _paints,
      area: 'colours',
    ),
    MonsterChannel(
      'paint2',
      'Bands and tail',
      junkBirdPaint2,
      _paints,
      area: 'colours',
    ),
    MonsterChannel(
      'paint3',
      'Head, beak and belly',
      junkBirdPaint3,
      _paints,
      area: 'colours',
    ),
    MonsterChannel('lamps', 'Eyes and radiator', 0xFFFF9A1F, [
      0xFFFF9A1F,
      0xFFFF3B30,
      0xFFC6F135,
      0xFF6FD3FF,
      0xFFFF4FA3,
      0xFFF4F4F0,
    ], area: 'colours'),
  ],
  colorways: const [
    MonsterColorway('Flamingo scrap', {
      'paint': 0xFFFF5FA2,
      'paint2': 0xFF8FE3C0,
      'paint3': 0xFFF2B632,
      'lamps': 0xFFFF9A1F,
    }),
    MonsterColorway('Motel pool', {
      'paint': 0xFF4FB9FF,
      'paint2': 0xFFFF7A1A,
      'paint3': 0xFFF6E9C8,
      'lamps': 0xFFFF3B30,
    }),
    MonsterColorway('Plum soda', {
      'paint': 0xFF5A1E5C,
      'paint2': 0xFFF4E94B,
      'paint3': 0xFF1FC2BC,
      'lamps': 0xFFC6F135,
    }),
  ],
  start: const MonsterDesign(type: 'junkBird', name: 'Flamingo Buzzard'),
  presets: const [
    MonsterDesign(type: 'junkBird', name: 'Flamingo Buzzard'),
    MonsterDesign(
      type: 'junkBird',
      name: 'Motel Condor',
      parts: {'crest': 'pipes', 'wear': 'showroom'},
      colors: {
        'paint': 0xFF4FB9FF,
        'paint2': 0xFFFF7A1A,
        'paint3': 0xFFF6E9C8,
        'lamps': 0xFFFF3B30,
      },
    ),
    MonsterDesign(
      type: 'junkBird',
      name: 'Plum Vulture',
      parts: {'wear': 'rusty'},
      colors: {
        'paint': 0xFF5A1E5C,
        'paint2': 0xFFF4E94B,
        'paint3': 0xFF1FC2BC,
        'lamps': 0xFFC6F135,
      },
    ),
  ],
  moves: [for (final m in junkBirdMoves) MonsterMoveInfo(m.id, m.label)],
  showMove: 'battleIdle',
);
