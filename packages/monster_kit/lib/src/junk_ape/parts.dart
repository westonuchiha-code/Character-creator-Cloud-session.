/// The junkyard ape (a boss): what a design of it may choose. Its body
/// is plated in the Car Creator's own parts, in three paints.
library;

import '../design.dart';
import '../registry.dart';
import 'build.dart' show junkApePaint, junkApePaint2, junkApePaint3;
import 'moves.dart';

const _paints = <int>[
  0xFFE9B31F,
  0xFF2FA69A,
  0xFFE9E1C8,
  0xFFC8362E,
  0xFFE8752A,
  0xFF6B3FA0,
  0xFF2F62B8,
  0xFF9BC53D,
  0xFFE05A9C,
  0xFF3A3D44,
  0xFFF4F4F0,
];

final junkApeType = MonsterType(
  id: 'junkApe',
  label: 'Junkyard ape (boss)',
  areas: const [
    MonsterArea('parts', 'Parts', 'full'),
    MonsterArea('colours', 'Colours', 'full'),
  ],
  slots: const [
    MonsterSlot('spine', 'Spine', [
      MonsterOption('cones', 'Traffic cones'),
      MonsterOption('tall', 'Tall cones'),
      MonsterOption('pipes', 'Cut exhaust pipes'),
      MonsterOption('bare', 'Bare'),
    ], area: 'parts'),
    MonsterSlot('stacks', 'Exhaust stacks', [
      MonsterOption('two', 'Two'),
      MonsterOption('four', 'Four'),
      MonsterOption('none', 'None'),
    ], area: 'parts'),
    MonsterSlot('shoulders', 'Shoulders', [
      MonsterOption('capped', 'Tyres under bonnets'),
      MonsterOption('bare', 'Bare tyres'),
    ], area: 'parts'),
    MonsterSlot('knuckles', 'Knuckles', [
      MonsterOption('wheels', 'Four wheels'),
      MonsterOption('bumper', 'A bumper'),
    ], area: 'parts'),
    MonsterSlot('teeth', 'Teeth', [
      MonsterOption('cones', 'Cones'),
      MonsterOption('tusks', 'Cones and tusks'),
      MonsterOption('none', 'None'),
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
      'Head, chest and fists',
      junkApePaint,
      _paints,
      area: 'colours',
    ),
    MonsterChannel(
      'paint2',
      'Spine and arms',
      junkApePaint2,
      _paints,
      area: 'colours',
    ),
    MonsterChannel(
      'paint3',
      'Sides and ribs',
      junkApePaint3,
      _paints,
      area: 'colours',
    ),
  ],
  colorways: const [
    MonsterColorway('Site yellow', {
      'paint': 0xFFE9B31F,
      'paint2': 0xFF2FA69A,
      'paint3': 0xFFE9E1C8,
    }),
    MonsterColorway('Fire truck', {
      'paint': 0xFFC8362E,
      'paint2': 0xFF3A3D44,
      'paint3': 0xFFF4F4F0,
    }),
    MonsterColorway('Grape soda', {
      'paint': 0xFF6B3FA0,
      'paint2': 0xFF9BC53D,
      'paint3': 0xFFE9E1C8,
    }),
    MonsterColorway('Bubblegum', {
      'paint': 0xFFE05A9C,
      'paint2': 0xFF2F62B8,
      'paint3': 0xFFF4F4F0,
    }),
  ],
  start: const MonsterDesign(type: 'junkApe', name: 'Knuckle Wrecker'),
  presets: const [
    MonsterDesign(type: 'junkApe', name: 'Knuckle Wrecker'),
    MonsterDesign(
      type: 'junkApe',
      name: 'Rust Kong',
      parts: {
        'wear': 'rusty',
        'spine': 'pipes',
        'stacks': 'four',
        'teeth': 'tusks',
      },
      colors: {'paint': 0xFFC8362E, 'paint2': 0xFF3A3D44, 'paint3': 0xFFE9E1C8},
    ),
    MonsterDesign(
      type: 'junkApe',
      name: 'Showroom Bruiser',
      parts: {
        'wear': 'showroom',
        'spine': 'bare',
        'shoulders': 'bare',
        'knuckles': 'bumper',
        'stacks': 'none',
      },
      colors: {'paint': 0xFF2F62B8, 'paint2': 0xFFF4F4F0, 'paint3': 0xFFE8752A},
    ),
    MonsterDesign(
      type: 'junkApe',
      name: 'Grape Crusher',
      parts: {'spine': 'tall', 'teeth': 'tusks', 'wear': 'weathered'},
      colors: {'paint': 0xFF6B3FA0, 'paint2': 0xFF9BC53D, 'paint3': 0xFFE9E1C8},
    ),
  ],
  moves: [for (final m in junkApeMoves) MonsterMoveInfo(m.id, m.label)],
  showMove: 'battleIdle',
);
