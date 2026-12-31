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

/// The second town: asleep on his back right across the road north, and
/// nobody gets by until he is up.
RealisticDesign oldSleeper() =>
    RealisticDesign.dressed(name: 'The old man in the road').copyWith(
      face: const RFaceLook(head: 26, age: 1, moustache: true),
      proportions: const Proportions(height: 0.94, build: 1.04),
      tweaks: const BodyTweaks(belly: 0.5),
      clothes: const {
        'hair': 'low_hair_plain_buzz',
        'top': 'low_vest_knit',
        'bottom': 'low_trousers_pleated',
        'shoes': 'low_shoe_moccasin',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFCFCAC2,
        ColorChannel.top: 0xFF7E4A2E,
        ColorChannel.accent: 0xFFD9A441,
        ColorChannel.trim: 0xFF3F6B66,
        ColorChannel.bottom: 0xFF4E5B52,
        ColorChannel.shoe: 0xFF5C2F2A,
      },
    );

/// Beside the road near him: his granddaughter, who has given up on
/// shifting him.
RealisticDesign sleeperKin() =>
    RealisticDesign.dressed(
      name: 'His granddaughter',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 15, age: 0.1),
      proportions: const Proportions(height: 0.96),
      clothes: const {
        'hair': 'low_hair_ponytail',
        'top': 'low_flannel_long',
        'bottom': 'low_jeans_carpenter',
        'shoes': 'low_boot_work',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF5E2B1E,
        ColorChannel.top: 0xFF2F7C74,
        ColorChannel.accent: 0xFFE07A3C,
        ColorChannel.trim: 0xFFF0DDB0,
        ColorChannel.bottom: 0xFF8A5A3A,
        ColorChannel.shoe: 0xFF3E3A3C,
      },
    );

/// At the hall's door, trying it now and then: big, and proud of the
/// place.
RealisticDesign hallWaiter() =>
    RealisticDesign.dressed(name: 'The one at the hall').copyWith(
      face: const RFaceLook(head: 24, age: 0.55, beard: RBeard.goatee),
      proportions: const Proportions(height: 1.05, build: 1.1),
      clothes: const {
        'hair': 'low_hair_solid_buzz',
        'top': 'low_track_top',
        'bottom': 'low_track_striped',
        'shoes': 'low_shoe_hightop',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF1E1A1A,
        ColorChannel.top: 0xFF6A2348,
        ColorChannel.accent: 0xFFC9B37A,
        ColorChannel.trim: 0xFFE8DCC0,
        ColorChannel.bottom: 0xFF33404E,
        ColorChannel.bottomTrim: 0xFFC9B37A,
        ColorChannel.shoe: 0xFFD8D0C0,
      },
    );

/// By the pond, watching the water: in dungarees and a woollen hat.
RealisticDesign pondWatcher() =>
    RealisticDesign.dressed(
      name: 'The pond watcher',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 8, age: 0.65),
      proportions: const Proportions(height: 0.98, build: 1.05),
      clothes: const {
        'hair': 'low_hair_beanie',
        'head': 'low_hat_beanie_ribbed',
        'top': 'low_long_wide_stripe',
        'bottom': 'low_dungarees',
        'shoes': 'low_boot_work',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF9A948C,
        ColorChannel.hat: 0xFFD8842E,
        ColorChannel.top: 0xFFE6DCC4,
        ColorChannel.accent: 0xFF8E3340,
        ColorChannel.trim: 0xFF8E3340,
        ColorChannel.bottom: 0xFF3C5A6E,
        ColorChannel.bottomTrim: 0xFFE0B860,
        ColorChannel.shoe: 0xFF4A3A2E,
      },
    );

/// On the pond's far side, past the small tree: thin, hair over the
/// eyes, there longer than anybody knows.
RealisticDesign farSide() =>
    RealisticDesign.dressed(name: 'The one across the pond').copyWith(
      face: const RFaceLook(head: 30, age: 0.45),
      proportions: const Proportions(height: 1.03, build: 0.92),
      clothes: const {
        'hair': 'low_hair_plain_long_fringe',
        'top': 'low_long_roll',
        'bottom': 'low_trousers_strapped',
        'shoes': 'low_boot_buckled',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFC8C2BE,
        ColorChannel.top: 0xFF4A3A5E,
        ColorChannel.accent: 0xFF8FA6A0,
        ColorChannel.trim: 0xFF8FA6A0,
        ColorChannel.bottom: 0xFF26282C,
        ColorChannel.shoe: 0xFF1E1C1E,
      },
    );

/// By the healing house: off shift, and sends you in.
RealisticDesign healHelper() =>
    RealisticDesign.dressed(
      name: 'By the healing house',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 16, age: 0.4),
      proportions: const Proportions(height: 0.99),
      clothes: const {
        'hair': 'low_hair_block_bob',
        'top': 'low_polo_long',
        'bottom': 'low_trousers_pleated',
        'shoes': 'low_shoe_clog',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF241C22,
        ColorChannel.top: 0xFFE39A8C,
        ColorChannel.accent: 0xFF4C7F86,
        ColorChannel.trim: 0xFFF2E6D2,
        ColorChannel.bottom: 0xFF4C7F86,
        ColorChannel.shoe: 0xFFF0E8DC,
      },
    );

/// Every one of them, by its file's name (assets/exports/<name>.glb).
final people = <String, RealisticDesign Function()>{
  'rival_sister': rivalSister,
  'road_walker': roadWalker,
  'road_jumper': roadJumper,
  for (final (i, make) in [
    oldSleeper, sleeperKin, hallWaiter, pondWatcher, farSide, healHelper, //
  ].indexed)
    town2Folk[i]: make,
};

/// The second town's six, in the order of its marks npc_0 to npc_5.
const town2Folk = [
  'town2_sleeper', 'town2_kin', 'town2_hall', 'town2_pond', 'town2_far_side', //
  'town2_healer',
];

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
  // (Asleep; later up, and talks.)
  'town2_sleeper': ['sleep', 'getUp', 'idle', 'talkCalm', 'pointWay'],
  'town2_kin': ['idle', 'lookAround', 'talkExplain', 'shrug'],
  'town2_hall': ['idle', 'lookAround', 'talkArgue', 'shrug'],
  'town2_pond': ['idle', 'idleLong', 'talkCalm', 'think'],
  'town2_far_side': ['idle', 'talkWhisper', 'giveItem'],
  'town2_healer': ['idle', 'talkCalm', 'pointWay', 'wave'],
};
