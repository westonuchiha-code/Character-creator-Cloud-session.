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
  'rory': _rory,
  'gus': _gus,
  'kofi': _kofi,
  'cole': _cole,
  'jun': _jun,
  'mack': _mack,
  'vince': _vince,
  'brock': _brock,
  'theo': _theo,
  'harjit': _harjit,
  'anand': _anand,
  'frank': _frank,
  'toby': _toby,
  'marcus': _marcus,
  'jamal': _jamal,
  'otis': _otis,
  'levi': _levi,
  'alden': _alden,
  'momo': _momo,
  'carmen': _carmen,
  'pip': _pip,
  'greta': _greta,
  'wren': _wren,
  'odette': _odette,
  'tilly': _tilly,
  'zadie': _zadie,
  'roxy': _roxy,
  'vex': _vex,
  'echo': _echo,
  'elke': _elke,
  'summer': _summer,
  'paige': _paige,
  'nia': _nia,
  'lena': _lena,
  'vera': _vera,
  'mina': _mina,
  'dot': _dot,
  'cass': _cass,
  'bea': _bea,
  'drea': _drea,
  'fern': _fern,
  'saskia': _saskia,
  'ines': _ines,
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

/// Slim and dressy: tousled mint hair, a sleeveless high-neck top, a choker,
/// light jeans and heeled boots.
RealisticDesign _rory() => RealisticDesign.dressed(name: 'Rory').copyWith(
  face: const RFaceLook(head: 37, age: 0),
  proportions: const Proportions(build: 0.92, shoulders: 0.96),
  clothes: const {
    'hair': 'low_hair_solid_choppy',
    'top': 'low_vest_crop',
    'bottom': 'low_jeans_straight',
    'shoes': 'low_boot_heeled',
    'neck': 'low_neck_choker_drop',
    'waist': 'low_chain_short_double',
    'wrists': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF9ADCC8,
    ColorChannel.top: 0xFF8C78B8,
    ColorChannel.bottom: 0xFFA8C0D8,
    ColorChannel.shoe: 0xFF3A2A4A,
    ColorChannel.shoePanel: 0xFF5A4470,
    ColorChannel.necklace: 0xFFD0486A,
    ColorChannel.pendant: 0xFFF0B0C0,
    ColorChannel.beltMetal: 0xFFD3D7DD,
  },
);

/// Big and unbothered: a long-sleeved collared shirt, plaid boxers, round
/// glasses and slippers.
RealisticDesign _gus() => RealisticDesign.dressed(name: 'Gus').copyWith(
  face: const RFaceLook(head: 28, age: 0.4, moustache: true),
  proportions: const Proportions(height: 1.02, build: 1.12),
  tweaks: const BodyTweaks(belly: 0.6, torsoWidth: 0.4, legWidth: 0.4),
  stubble: 0.3,
  clothes: const {
    'hair': 'low_hair_block_part',
    'face': 'low_glasses_wire_round',
    'top': 'low_polo_long',
    'bottom': LowWear.bare,
    'underpants': 'low_under_boxers_plaid',
    'socks': 'low_sock_crew',
    'shoes': 'low_shoe_moccasin',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF2E2420,
    ColorChannel.top: 0xFF2F8F9A,
    ColorChannel.accent: 0xFF2F8F9A,
    ColorChannel.under: 0xFFF2E6C8,
    ColorChannel.frameMetal: 0xFF1C1C22,
    ColorChannel.lens: 0xFFDFE8EA,
    ColorChannel.sock: 0xFFF2C84A,
    ColorChannel.shoe: 0xFF8A4A2C,
    ColorChannel.shoePanel: 0xFF5A2E1C,
  },
);

/// Tall and lean: a shining cobalt suit over a gold tee, white shades and
/// dark slip-ons.
RealisticDesign _kofi() => RealisticDesign.dressed(name: 'Kofi').copyWith(
  face: const RFaceLook(head: 21, age: 0),
  proportions: const Proportions(height: 1.06, legs: 1.04, build: 0.94),
  clothes: const {
    'hair': 'low_hair_solid_buzz',
    'face': 'low_glasses_shades',
    'top': 'low_jacket_suit',
    'bottom': 'low_trousers_pleated',
    'shoes': 'low_shoe_moccasin',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF16110F,
    ColorChannel.top: 0xFF2A56C4,
    ColorChannel.accent: 0xFF2A56C4,
    ColorChannel.trim: 0xFFF0C860,
    ColorChannel.outer: 0xFFF0C860,
    ColorChannel.under: 0xFFE8B03A,
    ColorChannel.bottom: 0xFF2A56C4,
    ColorChannel.bottomMetal: 0xFFF0C860,
    ColorChannel.frame: 0xFFF4F2EC,
    ColorChannel.frameMetal: 0xFFF0C860,
    ColorChannel.lens: 0xFF26262E,
    ColorChannel.shoe: 0xFF2A1C38,
    ColorChannel.shoePanel: 0xFF1A1024,
  },
);

/// Tousled fair hair, an open short-sleeved shirt over a tee, twill trousers
/// and work boots.
RealisticDesign _cole() => RealisticDesign.dressed(name: 'Cole').copyWith(
  face: const RFaceLook(head: 20, age: 0.1),
  proportions: const Proportions(height: 1.02),
  clothes: const {
    'hair': 'low_hair_solid_choppy',
    'top': 'low_shirt_check_short',
    'bottom': 'low_cargos_twill',
    'shoes': 'low_boot_work',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFFB08048,
    ColorChannel.top: 0xFF3A4A8C,
    ColorChannel.accent: 0xFFE87850,
    ColorChannel.trim: 0xFFF4D890,
    ColorChannel.under: 0xFFF4EFE0,
    ColorChannel.bottom: 0xFF5A3A4C,
    ColorChannel.bottomTrim: 0xFF3C2634,
    ColorChannel.bottomMetal: 0xFFC8A868,
    ColorChannel.shoe: 0xFFA8683A,
  },
);

/// Neat dark hair, a diamond cardigan, skinny jeans and tan moccasins.
RealisticDesign _jun() => RealisticDesign.dressed(name: 'Jun').copyWith(
  face: const RFaceLook(head: 24, age: 0.1),
  proportions: const Proportions(height: 1.01, build: 0.95),
  clothes: const {
    'hair': 'low_hair_plain_short_top',
    'top': 'low_cardigan_diamond',
    'bottom': 'low_jeans_skinny',
    'shoes': 'low_shoe_moccasin',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF16141A,
    ColorChannel.top: 0xFF2C3A66,
    ColorChannel.accent: 0xFFE0A838,
    ColorChannel.trim: 0xFFE0A838,
    ColorChannel.outer: 0xFFD8603C,
    ColorChannel.under: 0xFFF4EFE2,
    ColorChannel.bottom: 0xFF5A1E34,
    ColorChannel.bottomMetal: 0xFFD8C090,
    ColorChannel.shoe: 0xFFC08A50,
    ColorChannel.shoePanel: 0xFF8A5A30,
  },
);

/// Broad and heavy-armed: a newsboy cap, a cream tee, belted trousers, a
/// cross on a chain and harness boots.
RealisticDesign _mack() => RealisticDesign.dressed(name: 'Mack').copyWith(
  face: const RFaceLook(head: 26, age: 0.1),
  proportions: const Proportions(height: 1.05, shoulders: 1.12, build: 1.06),
  tweaks: const BodyTweaks(muscle: 0.9, armWidth: 0.6),
  stubble: 0.7,
  clothes: const {
    'hair': 'low_hair_solid_buzz',
    'head': 'low_hat_newsboy',
    'top': 'low_tee_scoop',
    'bottom': 'low_trousers_pleated',
    'shoes': 'low_boot_harness',
    'neck': 'low_neck_cross',
    'waist': 'low_belt_square_buckle',
    'wrists': 'low_wrist_watch_beads',
  },
  colors: const {
    ColorChannel.hair: 0xFF2A1C14,
    ColorChannel.hat: 0xFF3A4A40,
    ColorChannel.top: 0xFFF2EAD6,
    ColorChannel.bottom: 0xFF34485C,
    ColorChannel.bottomMetal: 0xFFC8A868,
    ColorChannel.belt: 0xFF8A3424,
    ColorChannel.beltMetal: 0xFFD8C070,
    ColorChannel.necklace: 0xFFD8C070,
    ColorChannel.pendant: 0xFFD8C070,
    ColorChannel.wristMetal: 0xFFC8CCD2,
    ColorChannel.wrist: 0xFFE8E0D0,
    ColorChannel.wrist2: 0xFF8A3424,
    ColorChannel.shoe: 0xFF5A3020,
    ColorChannel.shoePanel: 0xFF3A1E14,
  },
);

/// A dark shirt worn open, wrap sunglasses, turned-up jeans and white
/// trainers.
RealisticDesign _vince() => RealisticDesign.dressed(name: 'Vince').copyWith(
  face: const RFaceLook(head: 38, age: 0.1),
  proportions: const Proportions(height: 1.01),
  clothes: const {
    'hair': 'low_hair_plain_short_top',
    'face': 'low_glasses_wrap',
    'top': 'low_shirt_open',
    'bottom': 'low_jeans_pinroll',
    'shoes': 'low_shoe_court',
    'waist': 'low_belt_eyelets',
    'wrists': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF241A18,
    ColorChannel.top: 0xFF4A2458,
    ColorChannel.trim: 0xFFD8C8E8,
    ColorChannel.under: 0xFFA8E0C8,
    ColorChannel.bottom: 0xFF7898B8,
    ColorChannel.bottomTrim: 0xFFB8CCD8,
    ColorChannel.belt: 0xFF1D1B1F,
    ColorChannel.beltMetal: 0xFFD3D7DD,
    ColorChannel.frameMetal: 0xFFB8BCC8,
    ColorChannel.lens: 0xFF4A2030,
  },
);

/// A gym regular: cropped hair, a sleeveless top, loose cuffed joggers and
/// skate shoes.
RealisticDesign _brock() => RealisticDesign.dressed(name: 'Brock').copyWith(
  face: const RFaceLook(head: 20, tone: 0, eyes: 28, brows: 28, age: 0),
  proportions: const Proportions(height: 1.01, shoulders: 1.06),
  tweaks: const BodyTweaks(muscle: 0.7, armWidth: 0.4),
  clothes: const {
    'hair': 'low_hair_soft_crop',
    'top': 'low_tank_ribbed',
    'bottom': 'low_cargos_tied',
    'shoes': 'low_shoe_skate',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF4A3426,
    ColorChannel.top: 0xFFD84A34,
    ColorChannel.bottom: 0xFF30405E,
    ColorChannel.bottomMetal: 0xFFE8C860,
    ColorChannel.shoe: 0xFF30405E,
    ColorChannel.shoePanel: 0xFFD84A34,
  },
);

/// Easy-going, short beard: a striped tee over long sleeves, slim trousers
/// and brown boots.
RealisticDesign _theo() => RealisticDesign.dressed(name: 'Theo').copyWith(
  face: const RFaceLook(
    head: 23,
    age: 0.3,
    beard: RBeard.circle,
    moustache: true,
  ),
  proportions: const Proportions(height: 1.03),
  stubble: 0.9,
  clothes: const {
    'hair': 'low_hair_pieces_messy',
    'top': 'low_tee_layered',
    'bottom': 'low_trousers_pleated',
    'shoes': 'low_boot_work',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF7A4A2C,
    ColorChannel.top: 0xFFF2E8D2,
    ColorChannel.accent: 0xFFE08A3A,
    ColorChannel.under: 0xFF2C6A6A,
    ColorChannel.trim: 0xFFF2E8D2,
    ColorChannel.bottom: 0xFF3C4A70,
    ColorChannel.bottomMetal: 0xFFD8C090,
    ColorChannel.shoe: 0xFF6A4030,
    ColorChannel.shoePanel: 0xFF3E241A,
    ColorChannel.shoeHeel: 0xFF5A3426,
  },
);

/// A full short beard, a tied headcloth, a two-colour hoodie, relaxed jeans
/// and runners.
RealisticDesign _harjit() => RealisticDesign.dressed(name: 'Harjit').copyWith(
  face: const RFaceLook(
    head: 25,
    age: 0.1,
    beard: RBeard.circle,
    moustache: true,
  ),
  proportions: const Proportions(height: 1.02),
  stubble: 1,
  clothes: const {
    'hair': 'low_hair_solid_buzz',
    'head': 'low_hat_bandana',
    'top': 'low_hoodie_raglan',
    'bottom': 'low_jeans_relaxed',
    'shoes': 'low_shoe_runner',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF17120F,
    ColorChannel.hat: 0xFFE8B830,
    ColorChannel.hatAccent: 0xFFE8B830,
    ColorChannel.top: 0xFF3C2C5C,
    ColorChannel.accent: 0xFFE8B830,
    ColorChannel.under: 0xFFF0E4C0,
    ColorChannel.bottom: 0xFF7898B8,
    ColorChannel.shoe: 0xFF5A5468,
    ColorChannel.shoePanel: 0xFFE8B830,
    ColorChannel.shoeHeel: 0xFF3C2C5C,
  },
);

/// Shaved head and a goatee, a banded jumper in many colours, dark jeans and
/// brown slip-ons.
RealisticDesign _anand() => RealisticDesign.dressed(name: 'Anand').copyWith(
  face: const RFaceLook(
    head: 39,
    age: 0.45,
    beard: RBeard.goatee,
    moustache: true,
  ),
  proportions: const Proportions(height: 0.99, build: 1.04),
  tweaks: const BodyTweaks(belly: 0.25),
  stubble: 0.3,
  clothes: const {
    'hair': 'low_hair_shaved',
    'top': 'low_long_bands',
    'bottom': 'low_jeans_bootcut',
    'shoes': 'low_shoe_moccasin',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF17120F,
    ColorChannel.top: 0xFFF0E4D0,
    ColorChannel.accent: 0xFF4A9A8A,
    ColorChannel.trim: 0xFFE06A5A,
    ColorChannel.under: 0xFF6A5AA8,
    ColorChannel.bottom: 0xFF2F4262,
    ColorChannel.shoe: 0xFF7A3C24,
    ColorChannel.shoePanel: 0xFF4E2414,
  },
);

/// Big, bearded and friendly: a collared shirt, straight jeans and black
/// boots.
RealisticDesign _frank() => RealisticDesign.dressed(name: 'Frank').copyWith(
  face: const RFaceLook(
    head: 34,
    age: 0.25,
    beard: RBeard.circle,
    moustache: true,
  ),
  proportions: const Proportions(height: 1.05, build: 1.1),
  tweaks: const BodyTweaks(belly: 0.35, torsoWidth: 0.2),
  stubble: 1,
  clothes: const {
    'hair': 'low_hair_fall_short',
    'top': 'low_polo_long',
    'bottom': 'low_jeans_straight',
    'shoes': 'low_boot_work',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF241A16,
    ColorChannel.top: 0xFF3A8A5A,
    ColorChannel.accent: 0xFF3A8A5A,
    ColorChannel.under: 0xFFF0E8D0,
    ColorChannel.bottom: 0xFF4A688C,
    ColorChannel.shoe: 0xFF26242A,
    ColorChannel.shoePanel: 0xFF3A3840,
    ColorChannel.shoeHeel: 0xFF1C1A20,
    ColorChannel.lace: 0xFF3A3840,
  },
);

/// Skinny and scruffy: hair in the eyes, a plain tee, ripped wide jeans and
/// skate shoes.
RealisticDesign _toby() => RealisticDesign.dressed(name: 'Toby').copyWith(
  face: const RFaceLook(head: 37, tone: 20, brows: 20, age: 0),
  proportions: const Proportions(height: 0.98, build: 0.88, shoulders: 0.94),
  clothes: const {
    'hair': 'low_hair_shaggy_chunks',
    'top': 'low_tee_ball',
    'bottom': 'low_jeans_ripped_wide',
    'shoes': 'low_shoe_star',
    'wrists': 'low_wrist_band',
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF3C281C,
    ColorChannel.top: 0xFF5A8A3C,
    ColorChannel.accent: 0xFF5A8A3C,
    ColorChannel.trim: 0xFF5A8A3C,
    ColorChannel.bottom: 0xFF8CB0D0,
    ColorChannel.shoe: 0xFF2C2448,
    ColorChannel.shoePanel: 0xFFF0A83A,
    ColorChannel.shoeHeel: 0xFF2C2448,
    ColorChannel.wrist: 0xFFF0A83A,
  },
);

/// Broad and warm: a wide-striped long sleeve, straight light jeans and
/// chunky trainers.
RealisticDesign _marcus() => RealisticDesign.dressed(name: 'Marcus').copyWith(
  face: const RFaceLook(head: 22, age: 0),
  proportions: const Proportions(height: 1.04, build: 1.07),
  stubble: 0.6,
  clothes: const {
    'hair': 'low_hair_plain_short_top',
    'top': 'low_long_wide_stripe',
    'bottom': 'low_jeans_straight',
    'shoes': 'low_shoe_chunky',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF17120F,
    ColorChannel.top: 0xFFF08A5A,
    ColorChannel.accent: 0xFF5A2468,
    ColorChannel.bottom: 0xFF88A8C8,
    ColorChannel.shoe: 0xFFF4F0E8,
    ColorChannel.shoePanel: 0xFFF0C8A8,
    ColorChannel.shoeHeel: 0xFF5A2468,
  },
);

/// Built like a dancer: clear-framed shades, a patterned shirt, roomy pale
/// trousers and court shoes.
RealisticDesign _jamal() => RealisticDesign.dressed(name: 'Jamal').copyWith(
  face: const RFaceLook(head: 25, tone: 10, age: 0),
  proportions: const Proportions(height: 1.03, legs: 1.05, build: 0.94),
  clothes: const {
    'hair': 'low_hair_solid_buzz',
    'face': 'low_glasses_clear',
    'top': 'low_shirt_leaves',
    'bottom': 'low_khakis_loose',
    'shoes': 'low_shoe_court',
    'wrists': 'low_wrist_watch_beads',
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF16110F,
    ColorChannel.top: 0xFF28304A,
    ColorChannel.accent: 0xFF1C2236,
    ColorChannel.trim: 0xFFE86A8A,
    ColorChannel.under: 0xFFF0E8D8,
    ColorChannel.bottom: 0xFFE4D8C0,
    ColorChannel.bottomMetal: 0xFF8A7A5A,
    ColorChannel.frame: 0xFFE8EEF0,
    ColorChannel.lens: 0xFFC8DCE0,
    ColorChannel.shoe: 0xFFF4F0E6,
    ColorChannel.shoePanel: 0xFFE86A8A,
    ColorChannel.shoeHeel: 0xFFE86A8A,
    ColorChannel.sole: 0xFFB87840,
  },
);

/// Solid and quiet: shaved head, a plain tee, tied cargos, a watch and
/// runners.
RealisticDesign _otis() => RealisticDesign.dressed(name: 'Otis').copyWith(
  face: const RFaceLook(head: 32, age: 0.35),
  proportions: const Proportions(height: 1.03, build: 1.1, shoulders: 1.04),
  tweaks: const BodyTweaks(belly: 0.2, muscle: 0.2),
  clothes: const {
    'hair': 'low_hair_shaved',
    'top': 'low_tee_ball',
    'bottom': 'low_cargos_tied',
    'shoes': 'low_shoe_runner',
    'wrists': 'low_wrist_watch_beads',
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF14100E,
    ColorChannel.top: 0xFFB8502C,
    ColorChannel.accent: 0xFFB8502C,
    ColorChannel.trim: 0xFFB8502C,
    ColorChannel.bottom: 0xFF4A5638,
    ColorChannel.bottomMetal: 0xFFC8C9CC,
    ColorChannel.wristMetal: 0xFF2A2A30,
    ColorChannel.wrist: 0xFF1A1A20,
    ColorChannel.wrist2: 0xFF2A2A30,
    ColorChannel.shoe: 0xFFE8E2EA,
    ColorChannel.shoePanel: 0xFFC0A8D0,
    ColorChannel.shoeHeel: 0xFFB8502C,
  },
);

/// Relaxed and tall: a short afro, a striped long-sleeved polo, baggy cargo
/// jeans and court shoes.
RealisticDesign _levi() => RealisticDesign.dressed(name: 'Levi').copyWith(
  face: const RFaceLook(head: 22, tone: 25, age: 0),
  proportions: const Proportions(height: 1.05, build: 0.94),
  clothes: const {
    'hair': 'low_hair_plain_short_top',
    'top': 'low_polo_long',
    'bottom': 'low_jeans_cargo_baggy',
    'shoes': 'low_shoe_court',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
    'neck': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF14100E,
    ColorChannel.top: 0xFFF0A040,
    ColorChannel.accent: 0xFF6A2A4A,
    ColorChannel.under: 0xFFF4EAD0,
    ColorChannel.bottom: 0xFF4A7A8C,
    ColorChannel.bottomMetal: 0xFFF0EEE6,
    ColorChannel.shoe: 0xFFF0EADC,
    ColorChannel.shoePanel: 0xFF6A2A4A,
    ColorChannel.shoeHeel: 0xFF6A2A4A,
  },
);

/// Old and weathered: long grey waves, a beard, a sleeveless long cardigan,
/// loose trousers and harness boots.
RealisticDesign _alden() => RealisticDesign.dressed(name: 'Alden').copyWith(
  face: const RFaceLook(
    head: 34,
    age: 1,
    beard: RBeard.circle,
    moustache: true,
  ),
  proportions: const Proportions(height: 1.03, build: 0.96),
  tweaks: const BodyTweaks(belly: 0.15),
  stubble: 1,
  clothes: const {
    'hair': 'low_hair_long_waves',
    'top': 'low_cardigan_sleeveless',
    'bottom': 'low_khakis_loose',
    'shoes': 'low_boot_harness',
    'neck': 'low_neck_long_beads',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFFB4B2AE,
    ColorChannel.top: 0xFF5A6A80,
    ColorChannel.under: 0xFF8A5A3C,
    ColorChannel.bottom: 0xFF4A4238,
    ColorChannel.bottomMetal: 0xFF8A7A5A,
    ColorChannel.shoe: 0xFF5A3C28,
    ColorChannel.shoePanel: 0xFF3A2418,
    ColorChannel.necklace: 0xFFC8743C,
  },
);

/// Playful: low bunches under a cap, a big star tee, checked arm warmers, a
/// ruffled skirt and chunky trainers.
RealisticDesign _momo() =>
    RealisticDesign.dressed(name: 'Momo', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 4, age: 0.1),
      proportions: const Proportions(height: 0.95, build: 0.95),
      clothes: const {
        'hair': 'low_hair_low_bunches',
        'head': 'low_hat_cap_curved',
        'top': 'low_tee_star',
        'bottom': 'low_skirt_ruffle_soft',
        'socks': 'low_sock_slouch',
        'shoes': 'low_shoe_chunky',
        'neck': 'low_neck_two_chains',
        'wrists': 'low_wrist_checked_warmers',
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF1E1A22,
        ColorChannel.hat: 0xFFA8D8C0,
        ColorChannel.hatAccent: 0xFFF4EAD8,
        ColorChannel.top: 0xFFA8D8C0,
        ColorChannel.accent: 0xFFF07A6A,
        ColorChannel.trim: 0xFFFFF0D8,
        ColorChannel.under: 0xFFF4EAD8,
        ColorChannel.bottom: 0xFFF8F0E4,
        ColorChannel.wrist: 0xFFF07A6A,
        ColorChannel.wrist2: 0xFFF4EAD8,
        ColorChannel.sock: 0xFFF4EAD8,
        ColorChannel.shoe: 0xFFF8F4EC,
        ColorChannel.shoePanel: 0xFFA8D8C0,
        ColorChannel.shoeHeel: 0xFFF07A6A,
      },
    );

/// Bold colours: a bucket hat, shades, a denim jacket, wide jeans and high-
/// tops.
RealisticDesign _carmen() =>
    RealisticDesign.dressed(name: 'Carmen', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 17, age: 0.2),
      proportions: const Proportions(height: 1.02),
      clothes: const {
        'hair': 'low_hair_chin_flick',
        'head': 'low_hat_bucket',
        'face': 'low_glasses_shades',
        'top': 'low_jacket_denim',
        'bottom': 'low_jeans_barrel',
        'shoes': 'low_shoe_hightop',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF8A3420,
        ColorChannel.hat: 0xFFF0E0C0,
        ColorChannel.hatAccent: 0xFFE8582C,
        ColorChannel.top: 0xFF2C4CB0,
        ColorChannel.accent: 0xFFF0A83A,
        ColorChannel.trim: 0xFFF0C860,
        ColorChannel.under: 0xFFF4A8B8,
        ColorChannel.bottom: 0xFFE8582C,
        ColorChannel.bottomTrim: 0xFFF08A5A,
        ColorChannel.bottomMetal: 0xFFF0C860,
        ColorChannel.frame: 0xFF1C1C24,
        ColorChannel.frameMetal: 0xFFF0C860,
        ColorChannel.lens: 0xFF2C2C38,
        ColorChannel.shoe: 0xFF2C4CB0,
        ColorChannel.shoePanel: 0xFFF0C860,
      },
    );

/// Arty: long bright hair, half-rim glasses, a long sleeveless cardigan,
/// checked flares and clogs.
RealisticDesign _pip() =>
    RealisticDesign.dressed(name: 'Pip', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 11, age: 0.1),
      proportions: const Proportions(height: 0.96, build: 1.08),
      tweaks: const BodyTweaks(hips: 0.2, belly: 0.15),
      clothes: const {
        'hair': 'low_hair_long_waves',
        'face': 'low_glasses_half_rim',
        'top': 'low_cardigan_sleeveless',
        'bottom': 'low_flares_check',
        'shoes': 'low_shoe_clog',
        'neck': 'low_neck_long_beads',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFC83A6A,
        ColorChannel.top: 0xFF3A3A9A,
        ColorChannel.under: 0xFFF4EAD8,
        ColorChannel.bottom: 0xFFF0D060,
        ColorChannel.bottomTrim: 0xFFD84A3A,
        ColorChannel.bottomMetal: 0xFF2A8A8A,
        ColorChannel.frame: 0xFF5AC8E0,
        ColorChannel.frameMetal: 0xFF5AC8E0,
        ColorChannel.lens: 0xFFE8F4F8,
        ColorChannel.shoe: 0xFF8A4A2C,
        ColorChannel.shoePanel: 0xFF5A2C1A,
        ColorChannel.necklace: 0xFF2AB0A0,
      },
    );

/// Dressed however they please: a double-breasted jacket, bright shorts,
/// banded knee socks and strappy heels.
RealisticDesign _greta() =>
    RealisticDesign.dressed(name: 'Greta', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 12, age: 0.45),
      proportions: const Proportions(height: 1.0),
      clothes: const {
        'hair': 'low_hair_ponytail',
        'top': 'low_jacket_suit',
        'bottom': 'low_shorts_cutoff',
        'socks': 'low_sock_tube',
        'shoes': 'low_shoe_strappy',
        'ears': 'low_ear_chunky_hoops',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF8A6244,
        ColorChannel.top: 0xFF5A6A4A,
        ColorChannel.accent: 0xFFC8D090,
        ColorChannel.trim: 0xFFD8B060,
        ColorChannel.outer: 0xFFF070A0,
        ColorChannel.under: 0xFF8AC8F0,
        ColorChannel.bottom: 0xFF8A4AC8,
        ColorChannel.bottomMetal: 0xFFF0D060,
        ColorChannel.sock: 0xFFF0843C,
        ColorChannel.sockShade: 0xFFF8F0E0,
        ColorChannel.shoe: 0xFF2AB0A0,
        ColorChannel.sole: 0xFF1A7A70,
        ColorChannel.shoeShade: 0xFFD8B060,
        ColorChannel.earMetal: 0xFFD8B060,
      },
    );

/// Rough and smart: long swept hair, a striped long-sleeve crop, turned-down
/// denim shorts, a waist chain and buckled boots.
RealisticDesign _wren() =>
    RealisticDesign.dressed(name: 'Wren', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 18, age: 0.1),
      proportions: const Proportions(height: 0.99, build: 0.95),
      clothes: const {
        'hair': 'low_hair_pieces_long',
        'top': 'low_crop_long_stripe',
        'bottom': 'low_shorts_cutoff',
        'socks': 'low_sock_knee',
        'shoes': 'low_boot_buckled',
        'waist': 'low_chain_waist_ovals',
        'wrists': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFA88A62,
        ColorChannel.top: 0xFFF0E8D8,
        ColorChannel.accent: 0xFF6A1E3A,
        ColorChannel.bottom: 0xFF3C5274,
        ColorChannel.bottomMetal: 0xFFC8A868,
        ColorChannel.sock: 0xFF2C2434,
        ColorChannel.beltMetal: 0xFFD3D7DD,
        ColorChannel.belt2: 0xFFF0E8E8,
        ColorChannel.shoe: 0xFF3A2430,
        ColorChannel.shoePanel: 0xFF5A3444,
      },
    );

/// Older and grand: hair swept up, a chunky off-shoulder knit, a choker,
/// eyelet flares and pointed heels.
RealisticDesign _odette() =>
    RealisticDesign.dressed(name: 'Odette', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 9, age: 0.7),
      proportions: const Proportions(height: 1.01, build: 0.96),
      clothes: const {
        'hair': 'low_hair_curly_updo',
        'top': 'low_knit_shoulders',
        'bottom': 'low_flares_eyelet',
        'shoes': 'low_shoe_pump',
        'neck': 'low_neck_choker_drop',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF6A4030,
        ColorChannel.top: 0xFFF0E6D4,
        ColorChannel.bottom: 0xFF8AA0C8,
        ColorChannel.bottomMetal: 0xFFE8D8A0,
        ColorChannel.necklace: 0xFFF0E6D4,
        ColorChannel.pendant: 0xFFD8A840,
        ColorChannel.shoe: 0xFF8AA0C8,
        ColorChannel.sole: 0xFF5A4A3A,
      },
    );

/// Sensible: long fair waves, a striped polo, twill trousers and slim
/// sneakers.
RealisticDesign _tilly() =>
    RealisticDesign.dressed(name: 'Tilly', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 8, age: 0.1),
      proportions: const Proportions(height: 0.97, build: 1.03),
      tweaks: const BodyTweaks(hips: 0.15),
      clothes: const {
        'hair': 'low_hair_long_waves',
        'top': 'low_polo_long',
        'bottom': 'low_cargos_twill',
        'shoes': 'low_shoe_sneaker',
        'wrists': 'low_wrist_band',
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFB88A50,
        ColorChannel.top: 0xFF5AA890,
        ColorChannel.accent: 0xFFF4EAD0,
        ColorChannel.under: 0xFFF4EAD0,
        ColorChannel.bottom: 0xFF6A4A38,
        ColorChannel.bottomTrim: 0xFF4A3226,
        ColorChannel.shoe: 0xFFF0E8D8,
        ColorChannel.shoePanel: 0xFFE0785A,
        ColorChannel.wrist: 0xFFE0785A,
      },
    );

/// Festival-goer: huge pastel ringlets, big round sunglasses, a net-sleeved
/// crop, heavy chains and flares.
RealisticDesign _zadie() =>
    RealisticDesign.dressed(name: 'Zadie', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 2, age: 0.1),
      proportions: const Proportions(height: 1.02),
      clothes: const {
        'hair': 'low_hair_crimped',
        'face': 'low_glasses_big_round',
        'top': 'low_crop_net',
        'bottom': 'low_jeans_flared',
        'shoes': 'low_boot_heeled',
        'neck': 'low_neck_curb_chains',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF5AB0B8,
        ColorChannel.hairLight: 0xFFB8E8E0,
        ColorChannel.hairRoots: 0xFF2A2030,
        ColorChannel.top: 0xFF5A2430,
        ColorChannel.accent: 0xFFD8B878,
        ColorChannel.trim: 0xFFF0E0C0,
        ColorChannel.bottom: 0xFFD8A04A,
        ColorChannel.frame: 0xFF5A2430,
        ColorChannel.frame2: 0xFFC87840,
        ColorChannel.lens: 0xFF3A2028,
        ColorChannel.necklace: 0xFFD3D7DD,
        ColorChannel.pendant: 0xFFD3D7DD,
        ColorChannel.shoe: 0xFF5A2C1C,
        ColorChannel.shoePanel: 0xFF3A1A10,
      },
    );

/// Loud and friendly: a bright ponytail, a leather vest, a spiked cuff, a
/// choker, shredded jeans and buckled boots.
RealisticDesign _roxy() =>
    RealisticDesign.dressed(name: 'Roxy', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 0, age: 0),
      proportions: const Proportions(height: 1.0, build: 0.96),
      clothes: const {
        'hair': 'low_hair_ponytail',
        'top': 'low_vest_knit',
        'bottom': 'low_jeans_shredded',
        'shoes': 'low_boot_buckled',
        'neck': 'low_neck_choker_drop',
        'wrists': 'low_wrist_spiked_cuff',
        'waist': 'low_belt_eyelets',
      },
      colors: const {
        ColorChannel.hair: 0xFFD86A1C,
        ColorChannel.top: 0xFF24242C,
        ColorChannel.under: 0xFF8A1E4A,
        ColorChannel.bottom: 0xFF3A3A44,
        ColorChannel.shoe: 0xFF24242C,
        ColorChannel.shoePanel: 0xFF8A1E4A,
        ColorChannel.necklace: 0xFF1C1B20,
        ColorChannel.pendant: 0xFFD3D7DD,
        ColorChannel.wrist: 0xFF1D1B1F,
        ColorChannel.wristMetal: 0xFFD3D7DD,
        ColorChannel.belt: 0xFF8A1E4A,
        ColorChannel.beltMetal: 0xFFD3D7DD,
      },
    );

/// All studs and chains: a blunt bright bob, a net-sleeved crop, strapped
/// trousers and a belt hung with chains.
RealisticDesign _vex() =>
    RealisticDesign.dressed(name: 'Vex', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 14, age: 0.15),
      proportions: const Proportions(height: 1.0),
      clothes: const {
        'hair': 'low_hair_block_bob',
        'top': 'low_crop_net',
        'bottom': 'low_trousers_strapped',
        'shoes': 'low_boot_buckled',
        'neck': 'low_neck_choker_drop',
        'wrists': 'low_wrist_spiked_cuff',
        'waist': 'low_belt_hip_chains',
      },
      colors: const {
        ColorChannel.hair: 0xFF7A2AD0,
        ColorChannel.top: 0xFF1C1C22,
        ColorChannel.accent: 0xFFA8E030,
        ColorChannel.trim: 0xFFE8F0D0,
        ColorChannel.bottom: 0xFF1F1F26,
        ColorChannel.bottomTrim: 0xFFA8E030,
        ColorChannel.shoe: 0xFF1C1C22,
        ColorChannel.shoePanel: 0xFF7A2AD0,
        ColorChannel.necklace: 0xFF7A2AD0,
        ColorChannel.pendant: 0xFFD3D7DD,
        ColorChannel.wrist: 0xFF1D1B1F,
        ColorChannel.wristMetal: 0xFFD3D7DD,
        ColorChannel.belt: 0xFF1D1B1F,
        ColorChannel.beltMetal: 0xFFD3D7DD,
      },
    );

/// Late-night arcade: a bucket hat over a blunt bob, a shiny track top, a
/// satin skirt and striped thigh-high socks.
RealisticDesign _echo() =>
    RealisticDesign.dressed(name: 'Echo', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 7, age: 0.1),
      proportions: const Proportions(height: 0.97, build: 0.95),
      clothes: const {
        'hair': 'low_hair_block_bob',
        'head': 'low_hat_bucket',
        'top': 'low_track_top',
        'bottom': 'low_skirt_satin_flare',
        'socks': 'low_sock_thigh',
        'shoes': 'low_shoe_puffy',
        'wrists': 'low_wrist_band',
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF1C1A26,
        ColorChannel.hat: 0xFF3A4AB0,
        ColorChannel.hatAccent: 0xFFF080C0,
        ColorChannel.top: 0xFF7AD0E0,
        ColorChannel.accent: 0xFF3A4AB0,
        ColorChannel.trim: 0xFFF080C0,
        ColorChannel.bottom: 0xFFC0B8F0,
        ColorChannel.sock: 0xFFF4F0F8,
        ColorChannel.sockShade: 0xFFF0703C,
        ColorChannel.shoe: 0xFF3A4AB0,
        ColorChannel.shoePanel: 0xFFF080C0,
        ColorChannel.shoeHeel: 0xFF7AD0E0,
        ColorChannel.wrist: 0xFFF080C0,
      },
    );

/// Neat and dark: a pale shaggy cut under a soft cap, a roll-neck, a belted
/// pleated skirt and tall boots.
RealisticDesign _elke() =>
    RealisticDesign.dressed(name: 'Elke', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 14, tone: 6, eyes: 3, age: 0),
      proportions: const Proportions(height: 1.03, build: 0.93),
      clothes: const {
        'hair': 'low_hair_shag',
        'head': 'low_hat_newsboy',
        'top': 'low_long_roll',
        'bottom': 'low_skirt_box_pleat',
        'shoes': 'low_boot_knee',
        'waist': 'low_belt_web',
        'wrists': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFE8CFC0,
        ColorChannel.hat: 0xFF5A1E2C,
        ColorChannel.top: 0xFF5A1E2C,
        ColorChannel.bottom: 0xFF2C3A34,
        ColorChannel.bottomMetal: 0xFFC8A868,
        ColorChannel.shoe: 0xFF241C20,
        ColorChannel.shoePanel: 0xFF3A2C30,
        ColorChannel.belt: 0xFF1C1C20,
        ColorChannel.belt2: 0xFF1C1C20,
        ColorChannel.beltMetal: 0xFFC8A868,
      },
    );

/// Holiday mood: long fair waves under a crochet cap, a halter top, a plain
/// skirt and flip-flops.
RealisticDesign _summer() =>
    RealisticDesign.dressed(name: 'Summer', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 6, age: 0.1),
      proportions: const Proportions(height: 1.01),
      clothes: const {
        'hair': 'low_hair_long_waves',
        'head': 'low_hat_crochet',
        'top': 'low_halter_vee',
        'bottom': 'low_skirt_mini_plain',
        'shoes': 'low_shoe_flipflop',
        'wrists': 'low_wrist_bangles',
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFCAA062,
        ColorChannel.hat: 0xFFF0885A,
        ColorChannel.hatAccent: 0xFFF8F0DC,
        ColorChannel.hatTrim: 0xFFF0CE4A,
        ColorChannel.top: 0xFFF0885A,
        ColorChannel.bottom: 0xFFF4ECD8,
        ColorChannel.shoe: 0xFF2A9A9A,
        ColorChannel.sole: 0xFFF0D8A0,
        ColorChannel.wristMetal: 0xFFE6B740,
        ColorChannel.wrist: 0xFF2A9A9A,
      },
    );

/// Town clothes: shades pushed up, a banded knit, a plaid skirt, hoops and
/// strappy heels.
RealisticDesign _paige() =>
    RealisticDesign.dressed(name: 'Paige', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 19, age: 0.15),
      proportions: const Proportions(height: 1.04, legs: 1.03),
      clothes: const {
        'hair': 'low_hair_solid_long_middle',
        'face': 'low_glasses_pushed_up',
        'top': 'low_long_bands',
        'bottom': 'low_skirt_belt_plaid',
        'shoes': 'low_shoe_strappy',
        'ears': 'low_ear_chunky_hoops',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF4A2C1C,
        ColorChannel.top: 0xFF1F3A44,
        ColorChannel.accent: 0xFFF0E6D2,
        ColorChannel.trim: 0xFF1F3A44,
        ColorChannel.under: 0xFFF0E6D2,
        ColorChannel.bottom: 0xFF2AA88C,
        ColorChannel.bottomTrim: 0xFF1F2A34,
        ColorChannel.bottomMetal: 0xFFD8B84A,
        ColorChannel.frame: 0xFFF0E6D2,
        ColorChannel.frameMetal: 0xFFD8B84A,
        ColorChannel.lens: 0xFF3A4A50,
        ColorChannel.earMetal: 0xFFD8B84A,
        ColorChannel.shoe: 0xFF7A3A24,
        ColorChannel.sole: 0xFF5A2A1A,
        ColorChannel.shoeShade: 0xFFD8B84A,
      },
    );

/// Long box braids, a varsity jacket over a crop top, cuffed cargos and
/// leather high-tops.
RealisticDesign _nia() =>
    RealisticDesign.dressed(name: 'Nia', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 10, age: 0),
      proportions: const Proportions(height: 0.99),
      tweaks: const BodyTweaks(hips: 0.15),
      clothes: const {
        'hair': 'low_hair_box_braids',
        'top': 'low_jacket_varsity',
        'bottom': 'low_cargos_tied',
        'shoes': 'low_shoe_basket',
        'neck': 'low_neck_dog_tags',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF1A1618,
        ColorChannel.hairLight: 0xFFE8A030,
        ColorChannel.top: 0xFFE85A3A,
        ColorChannel.accent: 0xFF3A2A6A,
        ColorChannel.trim: 0xFF3A2A6A,
        ColorChannel.under: 0xFFF4EAD8,
        ColorChannel.bottom: 0xFFE85A3A,
        ColorChannel.bottomMetal: 0xFFE6B740,
        ColorChannel.shoe: 0xFFF4F0E8,
        ColorChannel.shoePanel: 0xFF3A2A6A,
        ColorChannel.shoeHeel: 0xFFE85A3A,
        ColorChannel.lace: 0xFFF4F0E8,
        ColorChannel.necklace: 0xFFE6B740,
        ColorChannel.pendant: 0xFFE6B740,
      },
    );

/// Plain and easy: long fair hair, a shiny crop tee, skinny jeans and white
/// trainers.
RealisticDesign _lena() =>
    RealisticDesign.dressed(name: 'Lena', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 3, age: 0),
      proportions: const Proportions(height: 1.0, build: 0.94),
      clothes: const {
        'hair': 'low_hair_solid_long_middle',
        'top': 'low_crop_shiny',
        'bottom': 'low_jeans_skinny',
        'shoes': 'low_shoe_court',
        'wrists': 'low_wrist_band',
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFC89C60,
        ColorChannel.top: 0xFF5A9AC0,
        ColorChannel.bottom: 0xFF2A3A6A,
        ColorChannel.bottomMetal: 0xFFC0A060,
        ColorChannel.shoe: 0xFFF4F2EC,
        ColorChannel.shoePanel: 0xFFE8703A,
        ColorChannel.shoeHeel: 0xFFE8703A,
        ColorChannel.wrist: 0xFFE8703A,
      },
    );

/// Crisp, all in one colour: long brown waves, a collared shirt, pleated
/// trousers and kitten heels.
RealisticDesign _vera() =>
    RealisticDesign.dressed(name: 'Vera', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 1, tone: 3, age: 0.2),
      proportions: const Proportions(height: 1.05, legs: 1.03, build: 0.96),
      clothes: const {
        'hair': 'low_hair_big_waves',
        'top': 'low_polo_long',
        'bottom': 'low_trousers_pleated',
        'shoes': 'low_shoe_pump',
        'neck': 'low_neck_layered_fine',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF3C2618,
        ColorChannel.hairLight: 0xFF7A5030,
        ColorChannel.top: 0xFFF0D8A8,
        ColorChannel.accent: 0xFFF0D8A8,
        ColorChannel.under: 0xFFB8884A,
        ColorChannel.bottom: 0xFFE8C888,
        ColorChannel.bottomMetal: 0xFFB8884A,
        ColorChannel.shoe: 0xFFA8482C,
        ColorChannel.sole: 0xFF5A2418,
        ColorChannel.necklace: 0xFFD8A840,
        ColorChannel.pendant: 0xFFD8A840,
      },
    );

/// Tidy: shoulder-length dark hair with a fringe, a fine knit, a wide-pleated
/// skirt, crew socks and mary janes.
RealisticDesign _mina() =>
    RealisticDesign.dressed(name: 'Mina', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 16, tone: 2, age: 0.1),
      proportions: const Proportions(height: 0.97, build: 0.94),
      clothes: const {
        'hair': 'low_hair_shoulder_fringe',
        'top': 'low_knit_crew',
        'bottom': 'low_skirt_pleat_wide',
        'socks': 'low_sock_crew',
        'shoes': 'low_shoe_maryjane',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF2A1C1C,
        ColorChannel.top: 0xFFF0B8A0,
        ColorChannel.under: 0xFFF8F0E4,
        ColorChannel.bottom: 0xFF3A5A4A,
        ColorChannel.sock: 0xFFF8F0E4,
        ColorChannel.shoe: 0xFF5A2430,
        ColorChannel.sole: 0xFF2A1418,
      },
    );

/// Cheerfully bookish: fair bunches, half-rim glasses, a frilled bib top,
/// long shorts, knee socks and mary janes.
RealisticDesign _dot() =>
    RealisticDesign.dressed(name: 'Dot', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 0, tone: 26, age: 0.25),
      proportions: const Proportions(height: 0.98),
      clothes: const {
        'hair': 'low_hair_low_bunches',
        'face': 'low_glasses_half_rim',
        'top': 'low_tee_bib',
        'bottom': 'low_shorts_long',
        'socks': 'low_sock_argyle',
        'shoes': 'low_shoe_maryjane',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFC8A058,
        ColorChannel.top: 0xFF4A5AC0,
        ColorChannel.under: 0xFFF8ECD0,
        ColorChannel.bottom: 0xFF7A2C44,
        ColorChannel.bottomMetal: 0xFFD8B060,
        ColorChannel.frame: 0xFF2A1C24,
        ColorChannel.frameMetal: 0xFF2A1C24,
        ColorChannel.lens: 0xFFF0F4F4,
        ColorChannel.sock: 0xFFF0E4C8,
        ColorChannel.sockShade: 0xFF4A5AC0,
        ColorChannel.shoe: 0xFF2A1C24,
      },
    );

/// Smart with a wink: a long ponytail, a double-breasted jacket, a pleated
/// skirt, banded knee socks and court heels.
RealisticDesign _cass() =>
    RealisticDesign.dressed(name: 'Cass', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 18, tone: 23, age: 0.35),
      proportions: const Proportions(height: 1.02),
      clothes: const {
        'hair': 'low_hair_ponytail',
        'top': 'low_jacket_suit',
        'bottom': 'low_skirt_box_pleat',
        'socks': 'low_sock_tube',
        'shoes': 'low_shoe_pump',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF4A2A1A,
        ColorChannel.top: 0xFF2A5A50,
        ColorChannel.accent: 0xFF2A5A50,
        ColorChannel.trim: 0xFFE0B050,
        ColorChannel.outer: 0xFFF08060,
        ColorChannel.under: 0xFFF8ECD8,
        ColorChannel.bottom: 0xFFE8A03A,
        ColorChannel.bottomMetal: 0xFF7A4A1A,
        ColorChannel.sock: 0xFFF8ECD8,
        ColorChannel.sockShade: 0xFF2A5A50,
        ColorChannel.shoe: 0xFF2A2024,
        ColorChannel.sole: 0xFF1A1416,
      },
    );

/// Quiet reader: long streaked waves, half-rim glasses, a buttoned knit vest
/// over a tee, bootcut jeans and moccasins.
RealisticDesign _bea() =>
    RealisticDesign.dressed(name: 'Bea', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 15, age: 0),
      proportions: const Proportions(height: 0.98),
      clothes: const {
        'hair': 'low_hair_big_waves',
        'face': 'low_glasses_half_rim',
        'top': 'low_vest_knit',
        'bottom': 'low_jeans_bootcut',
        'shoes': 'low_shoe_moccasin',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFB06A38,
        ColorChannel.hairLight: 0xFFDCA868,
        ColorChannel.top: 0xFF3A3A70,
        ColorChannel.under: 0xFFD8A890,
        ColorChannel.bottom: 0xFF5A4030,
        ColorChannel.bottomTrim: 0xFFD8B080,
        ColorChannel.bottomMetal: 0xFFC09858,
        ColorChannel.frame: 0xFF6A3A24,
        ColorChannel.frameMetal: 0xFFC8985A,
        ColorChannel.lens: 0xFFF0F0E8,
        ColorChannel.shoe: 0xFF8A5A38,
        ColorChannel.shoePanel: 0xFF5A3820,
      },
    );

/// Sure of herself: long black hair with a side fringe, a fine knit, flared
/// jeans and heeled boots.
RealisticDesign _drea() =>
    RealisticDesign.dressed(name: 'Drea', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 14, tone: 14, age: 0.1),
      proportions: const Proportions(height: 1.03),
      clothes: const {
        'hair': 'low_hair_solid_long_fringe',
        'top': 'low_knit_crew',
        'bottom': 'low_jeans_flared',
        'shoes': 'low_boot_heeled',
        'ears': 'low_ear_chunky_hoops',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF16121A,
        ColorChannel.top: 0xFF1F8A8A,
        ColorChannel.under: 0xFF1F8A8A,
        ColorChannel.bottom: 0xFF5A3A78,
        ColorChannel.shoe: 0xFF1C1820,
        ColorChannel.shoePanel: 0xFF3A3040,
        ColorChannel.earMetal: 0xFFD3D7DD,
      },
    );

/// All curls and grins: long ginger ringlets, round glasses, a striped crop,
/// seventies flares and high-tops.
RealisticDesign _fern() =>
    RealisticDesign.dressed(name: 'Fern', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 15, tone: 20, age: 0),
      proportions: const Proportions(height: 0.97),
      clothes: const {
        'hair': 'low_hair_ringlets',
        'face': 'low_glasses_wire_round',
        'top': 'low_crop_long_stripe',
        'bottom': 'low_jeans_seventies',
        'shoes': 'low_shoe_hightop',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFB0502A,
        ColorChannel.top: 0xFFF8ECD0,
        ColorChannel.accent: 0xFF2A9060,
        ColorChannel.bottom: 0xFFC86A8A,
        ColorChannel.bottomMetal: 0xFFE8C860,
        ColorChannel.frameMetal: 0xFF1C1C22,
        ColorChannel.lens: 0xFFE0EAEC,
        ColorChannel.shoe: 0xFFF0C040,
        ColorChannel.shoePanel: 0xFF2A9060,
      },
    );

/// Unhurried: long pale straight hair, a long sleeveless cardigan over a dark
/// top, straight jeans and white trainers.
RealisticDesign _saskia() =>
    RealisticDesign.dressed(name: 'Saskia', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 3, tone: 17, age: 0.2),
      proportions: const Proportions(height: 1.05, build: 0.97),
      clothes: const {
        'hair': 'low_hair_long_straight',
        'top': 'low_cardigan_sleeveless',
        'bottom': 'low_jeans_straight',
        'shoes': 'low_shoe_court',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFE0C890,
        ColorChannel.top: 0xFFD87A4A,
        ColorChannel.under: 0xFF2A4A5A,
        ColorChannel.bottom: 0xFF88B0D0,
        ColorChannel.bottomMetal: 0xFFB99A60,
        ColorChannel.shoe: 0xFFF4F2EC,
      },
    );

/// A black bob with a thick fringe, clear-framed glasses, a roomy sweatshirt,
/// slim dark jeans and canvas shoes.
RealisticDesign _ines() =>
    RealisticDesign.dressed(name: 'Ines', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 18, tone: 9, age: 0),
      proportions: const Proportions(height: 0.98),
      clothes: const {
        'hair': 'low_hair_shoulder_fringe',
        'face': 'low_glasses_clear',
        'top': 'low_sweat_crop',
        'bottom': 'low_jeans_black',
        'shoes': 'low_shoe_canvas',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF141218,
        ColorChannel.top: 0xFF8A3AB0,
        ColorChannel.accent: 0xFFF0D050,
        ColorChannel.trim: 0xFFF8F0E0,
        ColorChannel.bottom: 0xFF2A2A3A,
        ColorChannel.bottomTrim: 0xFF5A5A72,
        ColorChannel.frame: 0xFFF0D8E0,
        ColorChannel.lens: 0xFFE4E8EC,
        ColorChannel.shoe: 0xFFF0D050,
        ColorChannel.shoePanel: 0xFF8A3AB0,
      },
    );
