/// The junkyard dog: what a design of it may choose. It is made of the
/// Car Creator's own parts, in three paints.
library;

import '../design.dart';
import '../registry.dart';
import 'build.dart' show junkDogPaint, junkDogPaint2, junkDogPaint3;
import 'moves.dart';

const _paints = <int>[
  0xFFF0503C,
  0xFF4FC3B0,
  0xFFF3E3B8,
  0xFF7A3FB0,
  0xFFB4D83A,
  0xFFFF8FB8,
  0xFF3E8FE0,
  0xFFFF9A2E,
  0xFF5A2E3C,
  0xFF2E3A5C,
  0xFFF4F4F0,
];

final junkDogType = MonsterType(
  id: 'junkDog',
  label: 'Junkyard dog',
  areas: const [
    MonsterArea('parts', 'Parts', 'full'),
    MonsterArea('colours', 'Colours', 'full'),
  ],
  slots: const [
    MonsterSlot('ears', 'Ears', [
      MonsterOption('mirrors', 'Door mirrors'),
      MonsterOption('cones', 'Traffic cones'),
    ], area: 'parts'),
    MonsterSlot('collar', 'Collar', [
      MonsterOption('tyre', 'A tyre'),
      MonsterOption('spiked', 'A tyre with cone spikes'),
    ], area: 'parts'),
    MonsterSlot('tail', 'Tail', [
      MonsterOption('exhaust', 'An exhaust'),
      MonsterOption('aerial', 'A radio aerial'),
      MonsterOption('spring', 'Springs'),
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
      'Head, back, guards and springs',
      junkDogPaint,
      _paints,
      area: 'colours',
    ),
    MonsterChannel(
      'paint2',
      'Doors, haunches and nose',
      junkDogPaint2,
      _paints,
      area: 'colours',
    ),
    MonsterChannel(
      'paint3',
      'Shoulders, cheeks and tail panel',
      junkDogPaint3,
      _paints,
      area: 'colours',
    ),
  ],
  colorways: const [
    MonsterColorway('Hot sauce', {
      'paint': 0xFFF0503C,
      'paint2': 0xFF4FC3B0,
      'paint3': 0xFFF3E3B8,
    }),
    MonsterColorway('Sour grape', {
      'paint': 0xFFB4D83A,
      'paint2': 0xFF7A3FB0,
      'paint3': 0xFFFF8FB8,
    }),
    MonsterColorway('Night bus', {
      'paint': 0xFF3E8FE0,
      'paint2': 0xFFFF9A2E,
      'paint3': 0xFF5A2E3C,
    }),
    MonsterColorway('Ice van', {
      'paint': 0xFFFF8FB8,
      'paint2': 0xFFF4F4F0,
      'paint3': 0xFF4FC3B0,
    }),
  ],
  start: const MonsterDesign(type: 'junkDog', name: 'Scrap Hound'),
  presets: const [
    MonsterDesign(type: 'junkDog', name: 'Scrap Hound'),
    MonsterDesign(
      type: 'junkDog',
      name: 'Sour Mutt',
      parts: {
        'ears': 'cones',
        'collar': 'spiked',
        'tail': 'spring',
        'wear': 'showroom',
      },
      colors: {'paint': 0xFFB4D83A, 'paint2': 0xFF7A3FB0, 'paint3': 0xFFFF8FB8},
    ),
    MonsterDesign(
      type: 'junkDog',
      name: 'Rust Biter',
      parts: {'collar': 'spiked', 'tail': 'aerial', 'wear': 'rusty'},
      colors: {'paint': 0xFF3E8FE0, 'paint2': 0xFFFF9A2E, 'paint3': 0xFF5A2E3C},
    ),
  ],
  moves: [for (final m in junkDogMoves) MonsterMoveInfo(m.id, m.label)],
  showMove: 'battleIdle',
);
