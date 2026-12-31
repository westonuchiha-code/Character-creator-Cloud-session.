// A ready-made cast of non-anime people: townsfolk, trainers, passers-by
// for any game. Each is a whole design, by its file's name; the same are
// written as the creator's own files in
// `apps/character_creator/exports/cast_people` (its
// test/cast_people_test.dart).
import '../parts.dart' show ColorChannel;
import '../design.dart' show BodyTweaks, Proportions;
import 'body_spec.dart';
import 'face_look.dart';
import 'low_parts.dart' show LowWear;

/// The people, in the order they were made.
final castPeople = <String, RealisticDesign Function()>{
  'nell': _nell,
  'tasha': _tasha,
  'dex': _dex,
  'rafe': _rafe,
};

/// Young and level-eyed: loose brown waves, a diamond cardigan over a
/// tee, roomy khakis and canvas shoes.
RealisticDesign _nell() =>
    RealisticDesign.dressed(name: 'Nell', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 16, age: 0),
      proportions: const Proportions(
        height: 0.98,
        shoulders: 0.95,
        build: 0.95,
      ),
      clothes: const {
        'hair': 'low_hair_big_waves',
        'top': 'low_cardigan_diamond',
        'bottom': 'low_khakis_loose',
        'shoes': 'low_shoe_canvas',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF6E4426,
        ColorChannel.hairLight: 0xFF9A6C3E,
        ColorChannel.top: 0xFF2F8A7C,
        ColorChannel.accent: 0xFF2F8A7C,
        ColorChannel.trim: 0xFF2F8A7C,
        ColorChannel.outer: 0xFF2F8A7C,
        ColorChannel.under: 0xFF5A2E55,
        ColorChannel.bottom: 0xFFB88A4A,
        ColorChannel.bottomMetal: 0xFF4A3420,
        ColorChannel.shoe: 0xFFD0563C,
      },
    );

/// Curls piled high, a cropped sweatshirt and loose drawstring trousers
/// to match, fine chains and running shoes.
RealisticDesign _tasha() =>
    RealisticDesign.dressed(name: 'Tasha', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 5, age: 0.1),
      proportions: const Proportions(height: 0.96),
      tweaks: const BodyTweaks(hips: 0.35, legWidth: 0.15),
      clothes: const {
        'hair': 'low_hair_curly_updo',
        'top': 'low_sweat_crop',
        'bottom': 'low_jeans_balloon',
        'shoes': 'low_shoe_runner',
        'neck': 'low_neck_layered_fine',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF1E1614,
        ColorChannel.top: 0xFFF0643C,
        ColorChannel.accent: 0xFFFFD98A,
        ColorChannel.trim: 0xFF8A2A3C,
        ColorChannel.bottom: 0xFFF0643C,
        ColorChannel.bottomMetal: 0xFFFFD98A,
        ColorChannel.shoe: 0xFFE8E0F4,
        ColorChannel.shoePanel: 0xFF9A7CC8,
        ColorChannel.shoeHeel: 0xFF4A2E78,
        ColorChannel.necklace: 0xFFE2B84A,
        ColorChannel.pendant: 0xFFE2B84A,
      },
    );

/// Sharply dressed: a loose two-piece suit over a bright tee, a bucket
/// hat and a flower on a cord.
RealisticDesign _dex() => RealisticDesign.dressed(name: 'Dex').copyWith(
  face: const RFaceLook(head: 29, age: 0.1),
  proportions: const Proportions(height: 1.02, build: 0.96),
  clothes: const {
    'hair': 'low_hair_solid_buzz',
    'head': 'low_hat_bucket',
    'top': 'low_jacket_suit',
    'bottom': 'low_trousers_pleated',
    'shoes': 'low_shoe_court',
    'neck': 'low_neck_flower_cord',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF1A1412,
    ColorChannel.top: 0xFF8A2440,
    ColorChannel.accent: 0xFF8A2440,
    ColorChannel.trim: 0xFFE8C070,
    ColorChannel.outer: 0xFF7CC8E8,
    ColorChannel.under: 0xFF7CC8E8,
    ColorChannel.bottom: 0xFF8A2440,
    ColorChannel.bottomMetal: 0xFFE8C070,
    ColorChannel.hat: 0xFFE0A030,
    ColorChannel.hatAccent: 0xFF8A2440,
    ColorChannel.shoe: 0xFFF1E9D6,
    ColorChannel.shoePanel: 0xFF7CC8E8,
    ColorChannel.shoeHeel: 0xFF7CC8E8,
    ColorChannel.pendant: 0xFFF6E24A,
    ColorChannel.metal: 0xFFE0442E,
  },
);

/// Strong and easy-going: long streaked waves, a beard, a ribbed tank,
/// straight jeans and moccasins.
RealisticDesign _rafe() => RealisticDesign.dressed(name: 'Rafe').copyWith(
  face: const RFaceLook(
    head: 33,
    age: 0.3,
    beard: RBeard.circle,
    moustache: true,
  ),
  stubble: 1,
  proportions: const Proportions(height: 1.03, shoulders: 1.05),
  tweaks: const BodyTweaks(armWidth: 0.3, muscle: 0.5),
  clothes: const {
    'hair': 'low_hair_big_waves',
    'top': 'low_tank_ribbed',
    'bottom': 'low_jeans_straight',
    'shoes': 'low_shoe_moccasin',
    'neck': 'low_neck_dog_tags',
    'wrists': 'low_wrist_bandana',
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF3E2618,
    ColorChannel.hairLight: 0xFFA87440,
    ColorChannel.top: 0xFF2C5A4A,
    ColorChannel.bottom: 0xFFC8743C,
    ColorChannel.shoe: 0xFF6A3A22,
    ColorChannel.necklace: 0xFF3A2414,
    ColorChannel.pendant: 0xFFF0E8D0,
        ColorChannel.wrist: 0xFFB8342C,
        ColorChannel.wrist2: 0xFFF0E8D0,
  },
);
