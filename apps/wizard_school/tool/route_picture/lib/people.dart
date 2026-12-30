/// The game's own people, made only of the Character and Weapon Creators'
/// pieces. test/heroine_sheet_test.dart draws them and writes their saved
/// designs (what the creators load and export).
library;

import 'package:character_kit/facet.dart';

/// Her wand: a glowing glass globe on a fat pen, big enough to read.
final wand = const WeaponDesign(
  'steelPen',
  '',
  'First wand',
  {'cart': 'globe', 'tip': 'round'},
  {
    'body.size': 2,
    'cart.width': 1.3,
    'cart.inside': 1,
    'cart.glass': 4,
    'body.finish': 10,
  },
).normalized;

/// The girl the player is, in what she wears to school.
final heroine = junoDesign
    .copyWith(
      name: 'Heroine',
      proportions: const Proportions(height: 0.94, head: 1.08, legs: 0.98),
      face: FaceDesign.fromJson(const {
        'eyes': 'glossy80s',
        'highlight': 'star',
        'browStyle': 'thinArch',
        'marks': ['freckles'],
      }),
      hair: 'sideBraid',
      top: 'shirt_short_button',
      bottom: 'skirt_pleated_mini',
      socks: 'tights_opaque',
      shoes: 'highTop',
      accessories: const {
        PartSlot.neck: 'neck_tie_skinny',
        PartSlot.back: 'bag_mini_backpack_suede',
      },
      colors: {
        ...junoDesign.colors,
        ColorChannel.skin: 0xFFB87850,
        ColorChannel.hair: 0xFFB79AE8,
        ColorChannel.hairShade: 0xFF7A5AB8,
        ColorChannel.hairLight: 0xFFE6DAFF,
        ColorChannel.eye: 0xFFF09A1E,
        ColorChannel.top: 0xFFFFFAF0,
        ColorChannel.accent: 0xFFFFFAF0,
        ColorChannel.necklace: 0xFFE0283C,
        ColorChannel.pendant: 0xFFFFFAF0,
        ColorChannel.bottom: 0xFF2446C8,
        ColorChannel.bottomTrim: 0xFFFFFAF0,
        ColorChannel.sock: 0xFF1E2450,
        ColorChannel.shoe: 0xFFFF7A2A,
        ColorChannel.sole: 0xFFF6F0DC,
        ColorChannel.bag: 0xFFFF7A2A,
        ColorChannel.bag2: 0xFFC2501A,
        ColorChannel.bagMetal: 0xFFF2C230,
      },
    )
    .withWeapon(WeaponCarry.rightHand, wand);

/// The summoning teacher: the ready-made Malt's face, dressed for a school
/// of magic.
final teacher = castDesigns
    .firstWhere((d) => d.name == 'Malt')
    .copyWith(
      name: 'Summoning teacher',
      hair: 'spikyLong',
      accessories: const {
        PartSlot.head: 'hat_hatter',
        PartSlot.face: 'face_spiral_nerd',
        PartSlot.neck: 'neck_tie_skinny',
      },
      colors: {
        ...junoDesign.colors,
        ...castDesigns.firstWhere((d) => d.name == 'Malt').colors,
        ColorChannel.hair: 0xFFD6D8E4,
        ColorChannel.hairShade: 0xFF8E90A8,
        ColorChannel.hairLight: 0xFFFFFFFF,
        ColorChannel.hat: 0xFF5A1F4A,
        ColorChannel.hatAccent: 0xFFC8F03C,
        ColorChannel.outer: 0xFF7A2A5E,
        ColorChannel.trim: 0xFFC8F03C,
        ColorChannel.top: 0xFFF2E2B0,
        ColorChannel.accent: 0xFF5A1F4A,
        ColorChannel.necklace: 0xFF2E8A5A,
        ColorChannel.pendant: 0xFFC8F03C,
        ColorChannel.bottom: 0xFF2C3A34,
        ColorChannel.shoe: 0xFF8A4A22,
        ColorChannel.frame: 0xFFF2C230,
      },
    )
    .withWeapon(
      WeaponCarry.rightHand,
      const WeaponDesign('skullBox', '', "The teacher's skull").normalized,
    );
