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
  'professor': (professor().toJson(), {..._walks, 'elderIdle', 'elderWalk'}),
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

/// The professor, in round glasses.
RealisticDesign professor() {
  final d = RealisticDesign.fromJson(const {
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
    'face': {'head': 34, 'age': 0.95},
  });
  return d.copyWith(clothes: {...d.clothes, 'face': 'low_glasses_round_bridge'});
}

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

/// The second town: asleep on his side right across the road north, and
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

/// Behind the healing house's counter: the one who takes your monsters in,
/// in the house's coral and teal.
RealisticDesign healKeeper() =>
    RealisticDesign.dressed(
      name: 'The healing house attendant',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 11, age: 0.55),
      proportions: const Proportions(height: 0.99, build: 1.03),
      clothes: const {
        'hair': 'low_hair_soft_bob',
        'top': 'low_polo_long',
        'bottom': 'low_trousers_pleated',
        'shoes': 'low_shoe_clog',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF6E4A34,
        ColorChannel.top: 0xFFE39A8C,
        ColorChannel.accent: 0xFF4C7F86,
        ColorChannel.trim: 0xFFF2E6D2,
        ColorChannel.bottom: 0xFF4C7F86,
        ColorChannel.shoe: 0xFFF0E8DC,
      },
    );

/// At the friends' counter in the tower, in the same colours.
RealisticDesign friendsKeeper() =>
    RealisticDesign.dressed(name: 'At the friends counter').copyWith(
      face: const RFaceLook(head: 33, age: 0.25),
      proportions: const Proportions(height: 1.02, build: 0.96),
      clothes: const {
        'hair': 'low_hair_soft_crop',
        'top': 'low_polo_long',
        'bottom': 'low_khakis_loose',
        'shoes': 'low_shoe_court',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF2A2220,
        ColorChannel.top: 0xFF4C7F86,
        ColorChannel.accent: 0xFFE39A8C,
        ColorChannel.trim: 0xFFF2E6D2,
        ColorChannel.bottom: 0xFFD9CBB0,
        ColorChannel.shoe: 0xFFF0E8DC,
      },
    );

/// On the healing house's bench, waiting for a monster to be well.
RealisticDesign benchRester() =>
    RealisticDesign.dressed(name: 'Waiting on the bench').copyWith(
      face: const RFaceLook(
        head: 35,
        age: 0.9,
        beard: RBeard.circle,
        moustache: true,
      ),
      proportions: const Proportions(height: 0.92, build: 1.0),
      tweaks: const BodyTweaks(belly: 0.25),
      clothes: const {
        'hair': 'low_hair_plain_buzz',
        'head': 'low_hat_newsboy',
        'top': 'low_flannel_open',
        'bottom': 'low_trousers_pleated',
        'shoes': 'low_shoe_moccasin',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFBDB6AE,
        ColorChannel.hat: 0xFF7A4A2C,
        ColorChannel.top: 0xFF8C5A2E,
        ColorChannel.accent: 0xFF2E6A66,
        ColorChannel.trim: 0xFFE8C87A,
        ColorChannel.bottom: 0xFF4A4458,
        ColorChannel.shoe: 0xFF4A3024,
      },
    );

/// Passing through the healing house, in a hurry to be off again.
RealisticDesign healVisitor() =>
    RealisticDesign.dressed(
      name: 'Passing through',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 13, age: 0),
      proportions: const Proportions(height: 0.95, build: 0.98),
      clothes: const {
        'hair': 'low_hair_afro_short',
        'top': 'low_hoodie_raglan',
        'bottom': 'low_jeans_barrel',
        'shoes': 'low_shoe_skate',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF2A1A16,
        ColorChannel.top: 0xFFE8B23C,
        ColorChannel.accent: 0xFF5A3A78,
        ColorChannel.trim: 0xFFF3E6C8,
        ColorChannel.bottom: 0xFF3E5A7A,
        ColorChannel.shoe: 0xFFC8483C,
      },
    );

/// Behind the shop's counter, and has a parcel for you.
RealisticDesign shopClerk() =>
    RealisticDesign.dressed(name: 'The shop clerk').copyWith(
      face: const RFaceLook(head: 21, age: 0.4, moustache: true),
      proportions: const Proportions(height: 1.0, build: 1.04),
      tweaks: const BodyTweaks(belly: 0.2),
      clothes: const {
        'hair': 'low_hair_plain_short_top',
        'top': 'low_shirt_check_short',
        'bottom': 'low_khakis_loose',
        'shoes': 'low_shoe_canvas',
        'wrists': 'low_wrist_band',
        'neck': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF4A3022,
        ColorChannel.top: 0xFF2E7A5A,
        ColorChannel.accent: 0xFFE8C04A,
        ColorChannel.trim: 0xFFF2E8D0,
        ColorChannel.bottom: 0xFF5A4636,
        ColorChannel.shoe: 0xFFB8442E,
      },
    );

/// At the shop's shelves, reading every label.
RealisticDesign shopCustomer() =>
    RealisticDesign.dressed(
      name: 'The customer',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 18, age: 0.65),
      proportions: const Proportions(height: 0.97, build: 1.06),
      clothes: const {
        'hair': 'low_hair_chin_curls',
        'top': 'low_jacket_denim',
        'bottom': 'low_jeans_seventies',
        'shoes': 'low_shoe_runner',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF8E8680,
        ColorChannel.top: 0xFFB0543E,
        ColorChannel.accent: 0xFFE6C48C,
        ColorChannel.trim: 0xFFE6C48C,
        ColorChannel.bottom: 0xFF3A3E5C,
        ColorChannel.shoe: 0xFFD8CDB8,
      },
    );

/// In the ochre house, at the table with a mug.
RealisticDesign ochreSitter() =>
    RealisticDesign.dressed(name: 'At the ochre table').copyWith(
      face: const RFaceLook(head: 38, age: 0.7, beard: RBeard.goatee),
      proportions: const Proportions(height: 0.9, build: 1.05),
      tweaks: const BodyTweaks(belly: 0.3),
      clothes: const {
        'hair': 'low_hair_bald',
        'top': 'low_shirt_leaves',
        'bottom': 'low_jeans_relaxed',
        'shoes': 'low_shoe_moccasin',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF8A8078,
        ColorChannel.top: 0xFFD87A3A,
        ColorChannel.accent: 0xFF2A6468,
        ColorChannel.trim: 0xFFF0DDB0,
        ColorChannel.bottom: 0xFF4A5A6A,
        ColorChannel.shoe: 0xFF5C3A2A,
      },
    );

/// By the sofa there, the radio on.
RealisticDesign ochreKeeper() =>
    RealisticDesign.dressed(
      name: 'By the ochre sofa',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 1, age: 0.7),
      proportions: const Proportions(height: 0.96, build: 1.02),
      clothes: const {
        'hair': 'low_hair_curly_updo',
        'top': 'low_knit_crew',
        'bottom': 'low_trousers_pleated',
        'shoes': 'low_shoe_moccasin',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFB4ACA4,
        ColorChannel.top: 0xFF6E3A62,
        ColorChannel.accent: 0xFFD8A84A,
        ColorChannel.trim: 0xFFD8A84A,
        ColorChannel.bottom: 0xFF7A7A4A,
        ColorChannel.shoe: 0xFF3A2A2A,
      },
    );

/// In the plum house's half dome, sewing, their face to the door.
RealisticDesign plumSewer() =>
    RealisticDesign.dressed(
      name: 'The one sewing',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 19, age: 0.85),
      proportions: const Proportions(height: 0.95, build: 1.0),
      clothes: const {
        'hair': 'low_hair_plain_bob',
        'top': 'low_cardigan_diamond',
        'bottom': 'low_trousers_pleated',
        'shoes': 'low_shoe_clog',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFD0CAC4,
        ColorChannel.top: 0xFF3E7A84,
        ColorChannel.accent: 0xFFD86A5A,
        ColorChannel.trim: 0xFFF0DDB8,
        ColorChannel.bottom: 0xFF5A3E4E,
        ColorChannel.shoe: 0xFF8A4A34,
      },
    );

/// At the plum house's table, home and bored with it.
RealisticDesign plumSitter() =>
    RealisticDesign.dressed(name: 'At the plum table').copyWith(
      face: const RFaceLook(head: 29, age: 0.05),
      proportions: const Proportions(height: 0.9, build: 0.95),
      clothes: const {
        'hair': 'low_hair_shaggy_chunks',
        'top': 'low_long_bands',
        'bottom': 'low_jeans_worn',
        'shoes': 'low_shoe_star',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF7A3A1E,
        ColorChannel.top: 0xFF2E3E66,
        ColorChannel.accent: 0xFFE8783A,
        ColorChannel.trim: 0xFFF2E2BE,
        ColorChannel.bottom: 0xFF56606E,
        ColorChannel.shoe: 0xFFD8B43A,
      },
    );

/// The professor's helper at the laboratory's bench.
RealisticDesign labBench() =>
    RealisticDesign.dressed(
      name: 'The helper at the bench',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 7, age: 0.35),
      proportions: const Proportions(height: 0.97, build: 0.98),
      clothes: const {
        'hair': 'low_hair_block_part',
        'top': 'low_cardigan_sleeveless',
        'bottom': 'low_trousers_pleated',
        'shoes': 'low_shoe_court',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF3A2A24,
        ColorChannel.top: 0xFFC9782E,
        ColorChannel.accent: 0xFF2E5E6E,
        ColorChannel.trim: 0xFFF2E4C6,
        ColorChannel.bottom: 0xFF2F4A52,
        ColorChannel.shoe: 0xFFEDE4D2,
      },
    );

/// The professor's other helper, at the tubes.
RealisticDesign labTubes() =>
    RealisticDesign.dressed(name: 'The helper at the tubes').copyWith(
      face: const RFaceLook(head: 22, age: 0.3),
      proportions: const Proportions(height: 1.01, build: 0.95),
      clothes: const {
        'hair': 'low_hair_high_top',
        'face': 'low_glasses_wire_round',
        'top': 'low_polo_layered',
        'bottom': 'low_khakis_loose',
        'shoes': 'low_shoe_runner',
        'wrists': 'low_wrist_band',
        'neck': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF5A3A22,
        ColorChannel.top: 0xFF5E7F4A,
        ColorChannel.accent: 0xFFE6D9B4,
        ColorChannel.trim: 0xFFD8633A,
        ColorChannel.bottom: 0xFF6B5A48,
        ColorChannel.shoe: 0xFF3E6E8A,
      },
    );

/// Out of doors in the first town, by the fence.
RealisticDesign townFence() =>
    RealisticDesign.dressed(
      name: 'By the fence',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 4, age: 0.1),
      proportions: const Proportions(height: 0.94, build: 0.98),
      clothes: const {
        'hair': 'low_hair_box_braids',
        'top': 'low_tee_ball',
        'bottom': 'low_jeans_cargo_baggy',
        'shoes': 'low_shoe_chunky',
        'wrists': 'low_wrist_band',
        'neck': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF241A18,
        ColorChannel.top: 0xFFD9486A,
        ColorChannel.accent: 0xFFF2C84B,
        ColorChannel.trim: 0xFFF4EAD6,
        ColorChannel.bottom: 0xFF4E6A8C,
        ColorChannel.shoe: 0xFFF0E6D6,
      },
    );

/// Out of doors in the first town, at its lower side.
RealisticDesign townLower() =>
    RealisticDesign.dressed(name: 'At the lower side').copyWith(
      face: const RFaceLook(head: 31, age: 0.6, moustache: true),
      proportions: const Proportions(height: 1.02, build: 1.08),
      tweaks: const BodyTweaks(belly: 0.35),
      clothes: const {
        'hair': 'low_hair_plain_buzz',
        'head': 'low_hat_cap_curved',
        'top': 'low_flannel_top_button',
        'bottom': 'low_jeans_relaxed',
        'shoes': 'low_shoe_sneaker',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF6A5A50,
        ColorChannel.hat: 0xFF2E7A72,
        ColorChannel.top: 0xFF2E7A72,
        ColorChannel.accent: 0xFFE8B04A,
        ColorChannel.trim: 0xFFF2E6CC,
        ColorChannel.bottom: 0xFF3C4258,
        ColorChannel.shoe: 0xFFA8442E,
      },
    );

/// The Wardens on the first road, from the town up. The first: looks under
/// every stone.
RealisticDesign roadWarden1() =>
    RealisticDesign.dressed(name: 'The stone turner').copyWith(
      face: const RFaceLook(head: 10, age: 0.05),
      proportions: const Proportions(height: 0.95, build: 0.95),
      clothes: const {
        'hair': 'low_hair_plain_short_top',
        'head': 'low_hat_boonie',
        'top': 'low_shirt_leaves',
        'bottom': 'low_shorts_long',
        'shoes': 'low_boot_work',
        'waist': 'low_waist_bum_bag',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF4A2E1E,
        ColorChannel.hat: 0xFFC8703A,
        ColorChannel.top: 0xFFE0A93A,
        ColorChannel.accent: 0xFF2F6B5E,
        ColorChannel.trim: 0xFFF4E6C4,
        ColorChannel.bottom: 0xFF5B6E8C,
        ColorChannel.shoe: 0xFF6E4630,
      },
    );

/// The second: in a hurry to be good at it.
RealisticDesign roadWarden2() =>
    RealisticDesign.dressed(
      name: 'The hurried one',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 9, age: 0),
      proportions: const Proportions(height: 0.94, build: 0.97),
      clothes: const {
        'hair': 'low_hair_ponytail',
        'top': 'low_track_top',
        'bottom': 'low_track_striped',
        'shoes': 'low_shoe_runner',
        'wrists': 'low_wrist_band',
        'neck': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF1E1A24,
        ColorChannel.top: 0xFF3E4FA8,
        ColorChannel.accent: 0xFFF08A3C,
        ColorChannel.trim: 0xFFF6EBD2,
        ColorChannel.bottom: 0xFF3E4FA8,
        ColorChannel.shoe: 0xFFF2E9DA,
      },
    );

/// The third: has read all about it.
RealisticDesign roadWarden3() =>
    RealisticDesign.dressed(name: 'The reader').copyWith(
      face: const RFaceLook(head: 16, age: 0.2),
      proportions: const Proportions(height: 1.0, build: 0.94),
      clothes: const {
        'hair': 'low_hair_chin_curls',
        'face': 'low_glasses_wire_round',
        'top': 'low_cardigan_diamond',
        'bottom': 'low_khakis_loose',
        'shoes': 'low_shoe_moccasin',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF3A2418,
        ColorChannel.top: 0xFF7B3F6E,
        ColorChannel.accent: 0xFFE6C04C,
        ColorChannel.trim: 0xFFF0E2C8,
        ColorChannel.bottom: 0xFF8A7A58,
        ColorChannel.shoe: 0xFF4A3628,
      },
    );

/// The fourth: here every day for years.
RealisticDesign roadWarden4() =>
    RealisticDesign.dressed(
      name: 'The old hand',
      sex: RealisticSex.female,
    ).copyWith(
      face: const RFaceLook(head: 20, age: 0.7),
      proportions: const Proportions(height: 0.96, build: 1.05),
      clothes: const {
        'hair': 'low_hair_soft_bob',
        'head': 'low_hat_straw',
        'top': 'low_shirt_check_short',
        'bottom': 'low_dungarees',
        'shoes': 'low_shoe_clog',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFA49C96,
        ColorChannel.hat: 0xFFE2C27A,
        ColorChannel.top: 0xFFB8443C,
        ColorChannel.accent: 0xFFF2D9A0,
        ColorChannel.trim: 0xFFF2D9A0,
        ColorChannel.bottom: 0xFF3C6A78,
        ColorChannel.shoe: 0xFF7A4A2C,
      },
    );

/// The last before the second town: thinks a lot of himself.
RealisticDesign roadWarden5() =>
    RealisticDesign.dressed(name: 'The proud one').copyWith(
      face: const RFaceLook(head: 25, age: 0.15),
      proportions: const Proportions(height: 1.04, build: 1.04),
      clothes: const {
        'hair': 'low_hair_shaggy_chunks',
        'top': 'low_vest_patches',
        'bottom': 'low_jeans_black',
        'shoes': 'low_shoe_hightop',
        'wrists': 'low_wrist_band',
        'neck': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFC9A24A,
        ColorChannel.top: 0xFF4B2E6E,
        ColorChannel.accent: 0xFF5FC3A8,
        ColorChannel.trim: 0xFFF0C850,
        ColorChannel.bottom: 0xFF2A2C34,
        ColorChannel.shoe: 0xFFC43E4E,
      },
    );

/// Every one of them, by its file's name (assets/exports/<name>.glb).
final townspeople = <String, RealisticDesign Function()>{
  'rival_sister': rivalSister,
  'road_walker': roadWalker,
  'road_jumper': roadJumper,
  for (final (i, make) in [
    roadWarden1, roadWarden2, roadWarden3, roadWarden4, roadWarden5, //
  ].indexed)
    roadWardens[i]: make,
  for (final (i, make) in [
    oldSleeper, sleeperKin, hallWaiter, pondWatcher, farSide, healHelper, //
  ].indexed)
    town2Folk[i]: make,
  'heal_keeper': healKeeper,
  'heal_friends': friendsKeeper,
  'heal_bench': benchRester,
  'heal_visitor': healVisitor,
  'shop_clerk': shopClerk,
  'shop_customer': shopCustomer,
  'ochre_sitter': ochreSitter,
  'ochre_keeper': ochreKeeper,
  'plum_sewer': plumSewer,
  'plum_sitter': plumSitter,
  'lab_bench': labBench,
  'lab_tubes': labTubes,
  'town_fence': townFence,
  'town_lower': townLower,
};

/// The Wardens on the first road, from the town up.
const roadWardens = [
  'road_warden_1', 'road_warden_2', 'road_warden_3', 'road_warden_4', //
  'road_warden_5',
];

/// The professor's helpers, at the laboratory's marks npc_2 and npc_3.
const labFolk = ['lab_bench', 'lab_tubes'];

/// The first town's two out of doors, at its marks npc_0 and npc_1.
const townFolk = ['town_fence', 'town_lower'];

/// The second town's six, in the order of its marks npc_0 to npc_5.
const town2Folk = [
  'town2_sleeper', 'town2_kin', 'town2_hall', 'town2_pond', 'town2_far_side', //
  'town2_healer',
];

/// Who is in the second town's insides, by the room's file, in the order
/// of its marks npc_0, npc_1...
const insideFolk = <String, List<String>>{
  'heal_inside': ['heal_keeper', 'heal_friends', 'heal_bench', 'heal_visitor'],
  'store_inside': ['shop_clerk', 'shop_customer'],
  'ochre_house': ['ochre_sitter', 'ochre_keeper'],
  'plum_house': ['plum_sewer', 'plum_sitter'],
};

/// The moves of somebody at a table: what they do there, and up and down.
const _seated = [
  'tableListen', 'tableTalk', 'benchLaugh', 'benchUp', 'benchSit', 'idle', //
  'talkCalm',
];

/// The moves of somebody who needs only a few; anybody not here has every
/// move there is.
const peopleMoves = <String, List<String>>{
  // (Look out for you, come up, have their say; one wins, one loses.)
  'road_warden_1': ['lookAround', 'walk', 'idle', 'talkExcited', 'shrug'],
  'road_warden_2': ['idle', 'walk', 'talkExcited', 'shrug'],
  'road_warden_3': ['think', 'walk', 'idle', 'talkExplain', 'shrug'],
  'road_warden_4': ['standHandsHips', 'walk', 'idle', 'talkCalm', 'shrug'],
  'road_warden_5': ['standHandsBack', 'walk', 'idle', 'talkArgue', 'shrug'],
  // (Rests, talks where they sit, gets up and hands you something.)
  'road_walker': [
    'idle', 'benchSit', 'benchIdle', 'benchTalk', 'benchListen', 'benchUp', //
    'talkCalm', 'giveItem',
  ],
  // (Stands by the bank, tells you, points the way down it.)
  'road_jumper': ['idle', 'talkExplain', 'talkExcited', 'pointWay', 'wave'],
  'lab_bench': ['think', 'idle', 'inspect', 'talkCalm'],
  'lab_tubes': ['standHandsBack', 'idle', 'lookAround', 'talkCalm'],
  'town_fence': ['standHandsHips', 'idle', 'talkExplain', 'wave'],
  'town_lower': ['idle', 'lookAround', 'talkExplain', 'shrug'],
  // (Asleep; later up, and talks.)
  'town2_sleeper': ['sleep', 'getUp', 'idle', 'talkCalm', 'pointWay'],
  'town2_kin': ['idle', 'lookAround', 'talkExplain', 'shrug'],
  'town2_hall': ['idle', 'lookAround', 'talkArgue', 'shrug'],
  'town2_pond': ['idle', 'idleLong', 'talkCalm', 'think'],
  'town2_far_side': ['idle', 'talkWhisper', 'giveItem'],
  'town2_healer': ['idle', 'talkCalm', 'pointWay', 'wave'],
  // (Behind a desk: takes what you hand over, and gives it back.)
  'heal_keeper': [
    'standEasy', 'talkCalm', 'receiveItem', 'giveItem', 'bowSmall', //
  ],
  'heal_friends': ['standHandsBack', 'talkExplain', 'shrug'],
  'heal_bench': [
    'benchIdle', 'benchTalk', 'benchListen', 'benchUp', 'benchSit', 'idle', //
  ],
  'heal_visitor': ['idle', 'lookAround', 'talkExcited', 'wave'],
  // (Hands you the parcel over the counter.)
  'shop_clerk': ['standEasy', 'talkCalm', 'talkExplain', 'giveItem'],
  'shop_customer': ['think', 'idle', 'inspect', 'talkCalm'],
  'ochre_sitter': _seated,
  'ochre_keeper': ['standHandsHips', 'idle', 'talkExplain', 'listenNod'],
  'plum_sewer': _seated,
  'plum_sitter': _seated,
};
