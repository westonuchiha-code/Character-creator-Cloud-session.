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

/// Every one of them, by its file's name (assets/exports/<name>.glb).
final people = <String, RealisticDesign Function()>{
  'rival_sister': rivalSister,
};
