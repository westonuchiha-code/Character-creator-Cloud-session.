/// The people of the towns: whole characters of the Character Creator
/// (non-anime), each made of its own options. Written with every move and
/// every face by test/people_test.dart.
library;

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';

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

/// Every one of them, by its file's name (assets/exports/<name>.glb).
final people = <String, RealisticDesign Function()>{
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
