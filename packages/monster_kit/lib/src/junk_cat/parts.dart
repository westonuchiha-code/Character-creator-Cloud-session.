/// The junkyard cat: what a design of it may choose. Its body is plated
/// in the Car Creator's own parts, in three paints.
library;

import '../design.dart';
import '../registry.dart';
import 'build.dart'
    show junkCatEyes, junkCatPaint, junkCatPaint2, junkCatPaint3;
import 'moves.dart';

const _paints = <int>[
  0xFF5B2F8E,
  0xFFB4DC2C,
  0xFFF0876A,
  0xFF1C8C8A,
  0xFFE8692A,
  0xFFF2BFD0,
  0xFFD8A51C,
  0xFF26357A,
  0xFFE64C93,
  0xFFC8362E,
  0xFF3A3D44,
  0xFFF4F4F0,
];

final junkCatType = MonsterType(
  id: 'junkCat',
  label: 'Junkyard cat',
  areas: const [
    MonsterArea('parts', 'Parts', 'full'),
    MonsterArea('colours', 'Colours', 'full'),
  ],
  slots: const [
    MonsterSlot('ears', 'Ears', [
      MonsterOption('plate', 'Bent plate'),
      MonsterOption('mirrors', 'Door mirrors'),
    ], area: 'parts'),
    MonsterSlot('tail', 'Tail', [
      MonsterOption('springs', 'Coil springs'),
      MonsterOption('pipes', 'Exhaust pipe'),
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
      'Back, shoulders and head',
      junkCatPaint,
      _paints,
      area: 'colours',
    ),
    MonsterChannel(
      'paint2',
      'Doors, haunches and ears',
      junkCatPaint2,
      _paints,
      area: 'colours',
    ),
    MonsterChannel(
      'paint3',
      'Springs, muzzle and toes',
      junkCatPaint3,
      _paints,
      area: 'colours',
    ),
    MonsterChannel('eyes', 'Headlamps', junkCatEyes, [
      junkCatEyes,
      0xFF7DF0C0,
      0xFFBFE8FF,
      0xFFFF6A3C,
      0xFFF4F4F0,
    ], area: 'colours'),
  ],
  colorways: const [
    MonsterColorway('Plum and lime', {
      'paint': junkCatPaint,
      'paint2': junkCatPaint2,
      'paint3': junkCatPaint3,
      'eyes': junkCatEyes,
    }),
    MonsterColorway('Burnt orange and teal', {
      'paint': 0xFFE8692A,
      'paint2': 0xFF1C8C8A,
      'paint3': 0xFFF2BFD0,
      'eyes': 0xFF7DF0C0,
    }),
    MonsterColorway('Mustard, navy and pink', {
      'paint': 0xFF26357A,
      'paint2': 0xFFD8A51C,
      'paint3': 0xFFE64C93,
      'eyes': 0xFFBFE8FF,
    }),
  ],
  start: const MonsterDesign(type: 'junkCat', name: 'Scrap Panther'),
  presets: const [
    MonsterDesign(type: 'junkCat', name: 'Scrap Panther'),
    MonsterDesign(
      type: 'junkCat',
      name: 'Rust Tabby',
      parts: {'wear': 'rusty', 'tail': 'pipes'},
      colors: {
        'paint': 0xFFE8692A,
        'paint2': 0xFF1C8C8A,
        'paint3': 0xFFF2BFD0,
        'eyes': 0xFF7DF0C0,
      },
    ),
    MonsterDesign(
      type: 'junkCat',
      name: 'Hubcat',
      parts: {'ears': 'mirrors', 'wear': 'weathered'},
      colors: {
        'paint': 0xFF26357A,
        'paint2': 0xFFD8A51C,
        'paint3': 0xFFE64C93,
        'eyes': 0xFFBFE8FF,
      },
    ),
  ],
  moves: [for (final m in junkCatMoves) MonsterMoveInfo(m.id, m.label)],
  showMove: 'stalk',
);
