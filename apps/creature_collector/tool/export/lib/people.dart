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
    {..._walks, 'phonePickUp', 'phoneListen', 'phoneHangUp', 'jumpBigForward'},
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
  // The two on the first road.
  'road_walker': (roadWalker().toJson(), {...peopleMoves['road_walker']!}),
  'road_jumper': (roadJumper().toJson(), {...peopleMoves['road_jumper']!}),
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

/// On the first road, resting on the log beside the track: an old
/// walker with a bag round the waist with what they give you in it.
RealisticDesign roadWalker() =>
    RealisticDesign.dressed(name: 'The old walker').copyWith(
      face: const RFaceLook(
        head: 27,
        age: 0.85,
        beard: RBeard.circle,
        moustache: true,
      ),
      proportions: const Proportions(height: 0.97, build: 1.03),
      tweaks: const BodyTweaks(belly: 0.35),
      clothes: const {
        'hair': 'low_hair_plain_buzz',
        'head': 'low_hat_bucket',
        'top': 'low_flannel_tucked',
        'bottom': 'low_khakis_loose',
        'shoes': 'low_shoe_chunky',
        'waist': 'low_waist_bum_bag',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFB9B4AC,
        ColorChannel.hat: 0xFFB9862F,
        ColorChannel.top: 0xFF47654B,
        ColorChannel.accent: 0xFF7A3F2C,
        ColorChannel.trim: 0xFFE0C98C,
        ColorChannel.bottom: 0xFF6B5A78,
        ColorChannel.shoe: 0xFF5A4636,
        ColorChannel.sole: 0xFFD8CDB8,
      },
    );

/// On the first road, past the tall grass: a young climber of banks, small
/// and bright, who tells you they can be jumped down.
RealisticDesign roadJumper() =>
    RealisticDesign.dressed(
      name: 'The bank jumper',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 5, age: 0),
      proportions: const Proportions(height: 0.93, build: 0.97),
      clothes: const {
        'hair': 'low_hair_low_bunches',
        'top': 'low_long_lines',
        'bottom': 'low_dungarees',
        'shoes': 'low_shoe_hightop',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFA5502A,
        ColorChannel.top: 0xFFE3B53A,
        ColorChannel.accent: 0xFF2A7F86,
        ColorChannel.trim: 0xFFF3E3C0,
        ColorChannel.bottom: 0xFFB5483C,
        ColorChannel.bottomTrim: 0xFFF0C9A0,
        ColorChannel.shoe: 0xFF2F8F8A,
      },
    );

/// The town's people as whole characters, every move and every face, by
/// their file's name (written by test/people_test.dart).
final townspeople = <String, RealisticDesign Function()>{
  'rival_sister': rivalSister,
  'road_walker': roadWalker,
  'road_jumper': roadJumper,
};

/// The moves of somebody who needs only a few; anybody not here has every
/// move there is.
const peopleMoves = <String, List<String>>{
  // (Rests, talks where they sit, gets up and hands you something.)
  'road_walker': [
    'idle', 'benchSit', 'benchIdle', 'benchTalk', 'benchListen', 'benchUp', //
    'talkCalm', 'giveItem',
  ],
  // (Stands by the bank, tells you, points the way down it.)
  'road_jumper': ['idle', 'talkExplain', 'talkExcited', 'pointWay', 'wave'],
};
