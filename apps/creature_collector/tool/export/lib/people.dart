/// The people, dressed in the Character Creator (non-anime): each design's
/// own file and the moves the game plays.
library;

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';

const _walks = {'idle', 'walk', 'run'};

final people = <String, (Map<String, Object?>, Set<String>)>{
  // You: a young man on his first day.
  'you': (
    {
      'kind': 'character',
      'model': 'realistic',
      'name': 'You',
      'body': 'male',
      'outfit': 'hoodie',
      'hair': 'low_hair_pieces_messy',
      'top': 'low_jacket_denim',
      'bottom': 'low_jeans_straight',
      'shoes': 'low_shoe_canvas',
    },
    {..._walks, 'phonePickUp', 'phoneListen', 'phoneHangUp'},
  ),
  // The old professor, in his good jacket.
  'professor': (
    {
      'kind': 'character',
      'model': 'realistic',
      'name': 'The professor',
      'body': 'male',
      'outfit': 'hoodie',
      'hair': 'low_hair_plain_medium',
      'top': 'low_jacket_suit',
      'bottom': 'low_trousers_pleated',
      'shoes': 'low_shoe_moccasin',
      'colors': {
        'hair': 0xFFB9B8B2, 'hairLight': 0xFFD6D5CF, //
        // The jacket as a short white coat: no stripes, no pocket square.
        'top': 0xFFE6E4DC, 'accent': 0xFFF3F4F2, 'trim': 0xFF8A8478, //
        'outer': 0xFFF3F4F2, 'under': 0xFF2A4650, //
        'bottom': 0xFF5A4C40, 'bottomMetal': 0xFF3A3028, //
        'shoe': 0xFF6A4830, 'shoePanel': 0xFF4C3220, 'sole': 0xFF3A2C22, //
      },
      'face': {'head': 34, 'age': 0.95, 'glasses': true},
    },
    {..._walks, 'elderIdle', 'elderWalk'},
  ),
  // Your rival.
  'rival': (
    {
      'kind': 'character',
      'model': 'realistic',
      'name': 'Your rival',
      'body': 'male',
      'outfit': 'hoodie',
      'hair': 'low_hair_shag',
      'top': 'low_jacket_leather',
      'bottom': 'low_jeans_black',
      'shoes': 'low_shoe_hightop',
      'colors': {'top': 0xFF6A1722, 'under': 0xFF23242A},
      'face': {'head': 24},
    },
    _walks,
  ),
  // (She only ever sits.)
  'rival_sister': (rivalSister().toJson(), {'tableListen', 'tableTalk'}),
};

/// The rival's sister: grown up, at home, up too late, as tall as her chair
/// and table are made for. She sits at the
/// table downstairs in the rival's house and gives you the map.
RealisticDesign rivalSister() =>
    RealisticDesign.dressed(
      name: "The rival's sister",
      sex: RealisticSex.female,
    ).copyWith(
      face: RFaceLook(head: 3, age: 0.35),
      proportions: const Proportions(height: 0.95),
      clothes: const {
        'hair': 'low_hair_cards_layered',
        'top': 'low_knit_crew',
        'bottom': 'low_jeans_straight',
        'shoes': 'low_shoe_moccasin',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF33211D,
        ColorChannel.top: 0xFF7A3B4C,
        ColorChannel.bottom: 0xFF4C5866,
        ColorChannel.shoe: 0xFF7A5638,
      },
    );

/// The town's people as whole characters, every move and every face, by
/// their file's name (written by test/people_test.dart).
final townspeople = <String, RealisticDesign Function()>{
  'rival_sister': rivalSister,
};
