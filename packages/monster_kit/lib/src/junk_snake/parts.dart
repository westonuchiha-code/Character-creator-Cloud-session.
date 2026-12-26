/// The junkyard snake: what a design of it may choose. Its scales, hood
/// and head are the Car Creator's own parts, in three paints.
library;

import '../design.dart';
import '../registry.dart';
import 'build.dart' show junkSnakePaint, junkSnakePaint2, junkSnakePaint3;
import 'moves.dart';

const _paints = <int>[
  0xFF19B5A5,
  0xFFFF6B4A,
  0xFFF6E3B4,
  0xFF8A3FFC,
  0xFFC6F135,
  0xFFFF4FA3,
  0xFF1E2A78,
  0xFFFFC21A,
  0xFFD9322E,
  0xFF6FD3FF,
  0xFFF4F4F0,
  0xFF33363D,
];

final junkSnakeType = MonsterType(
  id: 'junkSnake',
  label: 'Junkyard snake (boss)',
  areas: const [
    MonsterArea('parts', 'Parts', 'full'),
    MonsterArea('colours', 'Colours', 'full'),
  ],
  slots: const [
    MonsterSlot('hood', 'Hood', [
      MonsterOption('doors', 'Car doors'),
      MonsterOption('bonnets', 'Bonnets'),
      MonsterOption('none', 'None'),
    ], area: 'parts'),
    MonsterSlot('tail', 'Tail', [
      MonsterOption('rattle', 'Hub cap rattle'),
      MonsterOption('aerial', 'Bare aerial'),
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
      'Head and scales',
      junkSnakePaint,
      _paints,
      area: 'colours',
    ),
    MonsterChannel(
      'paint2',
      'Hood, lips and bands',
      junkSnakePaint2,
      _paints,
      area: 'colours',
    ),
    MonsterChannel(
      'paint3',
      'Pale bands',
      junkSnakePaint3,
      _paints,
      area: 'colours',
    ),
    MonsterChannel('lamps', 'Eyes', 0xFFFF9A1F, [
      0xFFFF9A1F,
      0xFFFF3B30,
      0xFFC6F135,
      0xFF6FD3FF,
      0xFFFF4FA3,
      0xFFF4F4F0,
    ], area: 'colours'),
  ],
  colorways: const [
    MonsterColorway('Coral reef', {
      'paint': 0xFF19B5A5,
      'paint2': 0xFFFF6B4A,
      'paint3': 0xFFF6E3B4,
      'lamps': 0xFFFF9A1F,
    }),
    MonsterColorway('Arcade venom', {
      'paint': 0xFF8A3FFC,
      'paint2': 0xFFC6F135,
      'paint3': 0xFFFF4FA3,
      'lamps': 0xFFC6F135,
    }),
    MonsterColorway('Night market', {
      'paint': 0xFF1E2A78,
      'paint2': 0xFFFFC21A,
      'paint3': 0xFFD9322E,
      'lamps': 0xFFFF3B30,
    }),
  ],
  start: const MonsterDesign(type: 'junkSnake', name: 'Coral Clanker'),
  presets: const [
    MonsterDesign(type: 'junkSnake', name: 'Coral Clanker'),
    MonsterDesign(
      type: 'junkSnake',
      name: 'Arcade Viper',
      parts: {'hood': 'bonnets', 'wear': 'showroom'},
      colors: {
        'paint': 0xFF8A3FFC,
        'paint2': 0xFFC6F135,
        'paint3': 0xFFFF4FA3,
        'lamps': 0xFFC6F135,
      },
    ),
    MonsterDesign(
      type: 'junkSnake',
      name: 'Midnight Rattler',
      parts: {'wear': 'rusty'},
      colors: {
        'paint': 0xFF1E2A78,
        'paint2': 0xFFFFC21A,
        'paint3': 0xFFD9322E,
        'lamps': 0xFFFF3B30,
      },
    ),
  ],
  moves: [for (final m in junkSnakeMoves) MonsterMoveInfo(m.id, m.label)],
  showMove: 'battleIdle',
);
