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

/// The main man: who the creator opens on, and who stands in wherever a
/// picture or a film needs a man.
RealisticDesign mainMan({String name = 'Character'}) =>
    _milo().copyWith(name: name);

/// The person who stands in for a body of [sex]: [mainMan], or the woman
/// in her body's own outfit.
RealisticDesign mainPerson(RealisticSex sex, {String name = 'Character'}) =>
    sex == RealisticSex.male
    ? mainMan(name: name)
    : RealisticDesign.dressed(name: name, sex: sex);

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
  'milo': _milo,
};

/// Young and level-eyed: big blown-out waves, off the face; buttoned
/// cardigan, bright neck; loose khakis; canvas low tops.
RealisticDesign _nell() =>
    RealisticDesign.dressed(name: 'Nell', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 16,
        tone: 20,
        nose: 6,
        eyes: 18,
        lips: 17,
        brows: 2,
        age: 0,
      ),
      proportions: const Proportions(
        height: 0.98,
        shoulders: 0.95,
        build: 0.95,
      ),
      clothes: const {
        'hair': 'low_hair_blown_out',
        'top': 'low_cardigan_ringed',
        'bottom': 'low_khakis_loose',
        'shoes': 'low_shoe_canvas',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF6E4426,
        ColorChannel.hairLight: 0xFF9A6C3E,
        ColorChannel.top: 0xFF2F8A7C,
        ColorChannel.accent: 0xFF5A2E55,
        ColorChannel.outer: 0xFF5A2E55,
        ColorChannel.trim: 0xFFF0C860,
        ColorChannel.bottom: 0xFFB88A4A,
        ColorChannel.bottomMetal: 0xFF4A3420,
        ColorChannel.shoe: 0xFFD0563C,
      },
    );

/// Confident, all in one colour: high puff, sleek sides; cropped sweatshirt,
/// badge; baggy sweatpants; mesh runners; fine chains in layers.
RealisticDesign _tasha() =>
    RealisticDesign.dressed(name: 'Tasha', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 5,
        tone: 16,
        nose: 7,
        eyes: 5,
        lips: 19,
        brows: 7,
        age: 0.1,
      ),
      proportions: const Proportions(height: 0.96),
      tweaks: const BodyTweaks(hips: 0.35, legWidth: 0.15),
      clothes: const {
        'hair': 'low_hair_high_puff',
        'top': 'low_sweat_crop',
        'bottom': 'low_trousers_sweat',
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

/// Sharply dressed: close crop, on the head; bucket hat; loose suit jacket,
/// double-breasted; pleated tapered trousers; plain leather trainers; flower
/// on a cord.
RealisticDesign _dex() => RealisticDesign.dressed(name: 'Dex').copyWith(
  face: const RFaceLook(
    head: 22,
    tone: 25,
    nose: 21,
    eyes: 29,
    lips: 16,
    brows: 23,
    age: 0,
  ),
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

/// Strong and easy-going: long waves, sides back, thin braid; ribbed high-
/// neck tank; straight jeans; moccasins; dog tags and a long chain; bandana
/// tied on the wrist; short full beard.
RealisticDesign _rafe() => RealisticDesign.dressed(name: 'Rafe').copyWith(
  face: const RFaceLook(
    head: 33,
    tone: 35,
    nose: 39,
    eyes: 23,
    lips: 22,
    brows: 33,
    age: 0.3,
    moustache: true,
  ),
  stubble: 1,
  proportions: const Proportions(height: 1.03, shoulders: 1.05),
  tweaks: const BodyTweaks(armWidth: 0.3, muscle: 0.5),
  clothes: const {
    'hair': 'low_hair_man_waves_braid',
    'beard': 'low_beard_short',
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

/// Slim and dressy: short, textured top, faded sides; sleeveless high-neck
/// crop; straight jeans; pointed heeled boots; ribbon choker, big orchid;
/// short double chain.
RealisticDesign _rory() => RealisticDesign.dressed(name: 'Rory').copyWith(
  face: const RFaceLook(
    head: 37,
    tone: 17,
    nose: 36,
    eyes: 38,
    lips: 40,
    brows: 37,
    age: 0,
  ),
  proportions: const Proportions(build: 0.92, shoulders: 0.96),
  clothes: const {
    'hair': 'low_hair_plain_short_top',
    'top': 'low_vest_crop',
    'bottom': 'low_jeans_straight',
    'shoes': 'low_boot_heeled',
    'neck': 'low_neck_orchid_choker',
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
    ColorChannel.metal: 0xFFB82A5A,
  },
);

/// Big and unbothered: slicked straight back; round glasses, thick frames;
/// long-sleeved striped polo; plaid boxers; crew socks; moccasins.
RealisticDesign _gus() => RealisticDesign.dressed(name: 'Gus').copyWith(
  face: const RFaceLook(
    head: 28,
    tone: 13,
    nose: 24,
    eyes: 37,
    lips: 23,
    brows: 4,
    age: 0.35,
  ),
  proportions: const Proportions(height: 1.02, build: 1.12),
  tweaks: const BodyTweaks(belly: 0.6, torsoWidth: 0.4, legWidth: 0.4),
  stubble: 0.3,
  clothes: const {
    'hair': 'low_hair_slicked_back',
    'face': 'low_glasses_round_thick',
    'top': 'low_polo_long',
    'bottom': LowWear.bare,
    'underpants': 'low_under_boxers_plaid',
    'socks': 'low_sock_crew',
    'shoes': 'low_shoe_moccasin',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF2E2420,
    ColorChannel.top: 0xFF2F8F9A,
    ColorChannel.accent: 0xFF2F8F9A,
    ColorChannel.under: 0xFFF2E6C8,
    ColorChannel.frameMetal: 0xFF1C1C22,
    ColorChannel.lens: 0xFFF2F4F6,
    ColorChannel.sock: 0xFFF2C84A,
    ColorChannel.shoe: 0xFF8A4A2C,
    ColorChannel.shoePanel: 0xFF5A2E1C,
    ColorChannel.frame: 0xFF1C1C22,
    ColorChannel.frame2: 0xFF1C1C22,
  },
);

/// Tall and lean: close crop, on the head; plastic shades; open suit jacket,
/// nothing under it; pleated tapered trousers; moccasins.
RealisticDesign _kofi() => RealisticDesign.dressed(name: 'Kofi').copyWith(
  face: const RFaceLook(
    head: 32,
    tone: 31,
    nose: 33,
    eyes: 36,
    lips: 33,
    brows: 35,
    age: 0.1,
  ),
  proportions: const Proportions(height: 1.06, legs: 1.04, build: 0.94),
  clothes: const {
    'hair': 'low_hair_solid_buzz',
    'face': 'low_glasses_shades',
    'top': 'low_jacket_suit_bare',
    'bottom': 'low_trousers_pleated',
    'shoes': 'low_shoe_moccasin',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF16110F,
    ColorChannel.top: 0xFF2A56C4,
    ColorChannel.trim: 0xFFF0C860,
    ColorChannel.outer: 0xFFE8B03A,
    ColorChannel.under: 0xFF1A2A5A,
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
/// and work boots.: soft long mullet, fringe in the eyes; open short-sleeved
/// check shirt; heavy twill cargos; work boots.
RealisticDesign _cole() => RealisticDesign.dressed(name: 'Cole').copyWith(
  face: const RFaceLook(
    head: 37,
    tone: 23,
    nose: 22,
    eyes: 12,
    lips: 26,
    brows: 9,
    age: 0,
  ),
  proportions: const Proportions(height: 1.02),
  clothes: const {
    'hair': 'low_hair_soft_mullet',
    'top': 'low_shirt_check_short',
    'bottom': 'low_cargos_twill',
    'shoes': 'low_boot_work',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFFA87A44,
    ColorChannel.top: 0xFF3A4A8C,
    ColorChannel.accent: 0xFFE87850,
    ColorChannel.trim: 0xFFF4D890,
    ColorChannel.under: 0xFFF4EFE0,
    ColorChannel.bottom: 0xFF5A3A4C,
    ColorChannel.bottomTrim: 0xFF3C2634,
    ColorChannel.bottomMetal: 0xFFC8A868,
    ColorChannel.shoe: 0xFFA8683A,
    ColorChannel.hairLight: 0xFFD0A868,
  },
);

/// Neat dark hair, a diamond cardigan, skinny jeans and tan moccasins.:
/// pompadour, shaved line; buttoned cardigan, bright neck; skinny jeans;
/// loafers.
RealisticDesign _jun() => RealisticDesign.dressed(name: 'Jun').copyWith(
  face: const RFaceLook(
    head: 24,
    tone: 3,
    nose: 20,
    eyes: 22,
    lips: 17,
    brows: 28,
    age: 0,
  ),
  proportions: const Proportions(height: 1.01, build: 0.95),
  clothes: const {
    'hair': 'low_hair_pompadour_line',
    'top': 'low_cardigan_ringed',
    'bottom': 'low_jeans_skinny',
    'shoes': 'low_shoe_loafer',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF16141A,
    ColorChannel.top: 0xFFE0A838,
    ColorChannel.accent: 0xFF2C3A66,
    ColorChannel.trim: 0xFFF4EFE2,
    ColorChannel.outer: 0xFF2C3A66,
    ColorChannel.bottom: 0xFF5A1E34,
    ColorChannel.bottomMetal: 0xFFD8C090,
    ColorChannel.shoe: 0xFFB8824A,
    ColorChannel.shoePanel: 0xFF8A5A30,
  },
);

/// Broad and heavy-armed: close crop, on the head; newsboy cap; shirt,
/// sleeves rolled up; pleated tapered trousers; harness boots; cross on a
/// ball chain; braces; watch and beads.
RealisticDesign _mack() => RealisticDesign.dressed(name: 'Mack').copyWith(
  face: const RFaceLook(
    head: 38,
    tone: 11,
    nose: 32,
    eyes: 33,
    lips: 28,
    brows: 29,
    age: 0.2,
  ),
  proportions: const Proportions(height: 1.05, shoulders: 1.12, build: 1.06),
  tweaks: const BodyTweaks(muscle: 0.9, armWidth: 0.6),
  stubble: 0.7,
  clothes: const {
    'hair': 'low_hair_solid_buzz',
    'head': 'low_hat_newsboy',
    'top': 'low_shirt_rolled',
    'bottom': 'low_trousers_pleated',
    'shoes': 'low_boot_harness',
    'neck': 'low_neck_cross',
    'waist': 'low_waist_braces',
    'wrists': 'low_wrist_watch_beads',
  },
  colors: const {
    ColorChannel.hair: 0xFF2A1C14,
    ColorChannel.hat: 0xFF3A4A40,
    ColorChannel.top: 0xFFF2EAD6,
    ColorChannel.bottom: 0xFF34485C,
    ColorChannel.bottomMetal: 0xFFC8A868,
    ColorChannel.belt: 0xFFA83A28,
    ColorChannel.beltMetal: 0xFFD8C070,
    ColorChannel.necklace: 0xFFD8C070,
    ColorChannel.pendant: 0xFFD8C070,
    ColorChannel.wristMetal: 0xFFC8CCD2,
    ColorChannel.wrist: 0xFFE8E0D0,
    ColorChannel.wrist2: 0xFF8A3424,
    ColorChannel.shoe: 0xFF5A3020,
    ColorChannel.shoePanel: 0xFF3A1E14,
    ColorChannel.accent: 0xFFE4D8BC,
    ColorChannel.under: 0xFF8A3424,
    ColorChannel.belt2: 0xFF3A1E14,
  },
);

/// A dark shirt worn open, wrap sunglasses, turned-up jeans and white
/// trainers.: short bleached spikes; metal wrap sunglasses; loose plain
/// shirt, open; high tapered jeans, pinrolled; plain leather trainers; two
/// rows of eyelets.
RealisticDesign _vince() => RealisticDesign.dressed(name: 'Vince').copyWith(
  face: const RFaceLook(
    head: 26,
    tone: 37,
    nose: 14,
    eyes: 40,
    lips: 27,
    brows: 39,
    age: 0.15,
  ),
  proportions: const Proportions(height: 1.01),
  clothes: const {
    'hair': 'low_hair_bleached_spikes',
    'face': 'low_glasses_wrap',
    'top': 'low_shirt_open',
    'bottom': 'low_jeans_pinroll',
    'shoes': 'low_shoe_court',
    'waist': 'low_belt_eyelets',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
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
    ColorChannel.hairRoots: 0xFF241A18,
    ColorChannel.hairLight: 0xFF4A3630,
  },
);

/// A gym regular: close crop, on the head; sleeveless hoodie; baggy
/// sweatpants; chunky skate shoes.
RealisticDesign _brock() => RealisticDesign.dressed(name: 'Brock').copyWith(
  face: const RFaceLook(
    head: 20,
    tone: 20,
    nose: 38,
    eyes: 12,
    lips: 37,
    brows: 13,
    age: 0,
  ),
  proportions: const Proportions(height: 1.01, shoulders: 1.06),
  tweaks: const BodyTweaks(muscle: 0.7, armWidth: 0.4),
  clothes: const {
    'hair': 'low_hair_plain_buzz',
    'top': 'low_hoodie_sleeveless',
    'bottom': 'low_trousers_sweat',
    'shoes': 'low_shoe_skate',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFFA88658,
    ColorChannel.top: 0xFFD84A34,
    ColorChannel.bottom: 0xFF30405E,
    ColorChannel.bottomMetal: 0xFFE8C860,
    ColorChannel.shoe: 0xFF30405E,
    ColorChannel.shoePanel: 0xFFD84A34,
    ColorChannel.accent: 0xFF30405E,
    ColorChannel.outer: 0xFFF0E8D8,
  },
);

/// Easy-going, short beard: pixie; striped tee, short sleeves; pleated
/// tapered trousers; work boots; short full beard.
RealisticDesign _theo() => RealisticDesign.dressed(name: 'Theo').copyWith(
  face: const RFaceLook(
    head: 23,
    tone: 40,
    nose: 31,
    eyes: 24,
    lips: 24,
    brows: 24,
    age: 0.3,
    moustache: true,
  ),
  proportions: const Proportions(height: 1.03),
  stubble: 0.9,
  clothes: const {
    'hair': 'low_hair_plain_pixie',
    'beard': 'low_beard_short',
    'top': 'low_tee_striped_short',
    'bottom': 'low_trousers_pleated',
    'shoes': 'low_boot_work',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF5A4030,
    ColorChannel.top: 0xFFF2E8D2,
    ColorChannel.accent: 0xFFE08A3A,
    ColorChannel.bottom: 0xFF3C4A70,
    ColorChannel.bottomMetal: 0xFFD8C090,
    ColorChannel.shoe: 0xFF6A4030,
    ColorChannel.shoePanel: 0xFF3E241A,
    ColorChannel.shoeHeel: 0xFF5A3426,
  },
);

/// A full short beard, a tied headcloth, a two-colour hoodie, relaxed jeans
/// and runners.: close crop, on the head; turban; raglan hoodie; faded
/// relaxed jeans; mesh runners; short full beard.
RealisticDesign _harjit() => RealisticDesign.dressed(name: 'Harjit').copyWith(
  face: const RFaceLook(
    head: 25,
    tone: 29,
    nose: 23,
    eyes: 30,
    lips: 30,
    brows: 36,
    age: 0.1,
    moustache: true,
  ),
  proportions: const Proportions(height: 1.02),
  stubble: 1,
  clothes: const {
    'hair': 'low_hair_solid_buzz',
    'beard': 'low_beard_short',
    'head': 'low_hat_turban',
    'top': 'low_hoodie_raglan',
    'bottom': 'low_jeans_relaxed',
    'shoes': 'low_shoe_runner',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF17120F,
    ColorChannel.hat: 0xFFE8B830,
    ColorChannel.hatAccent: 0xFF5A2468,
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
/// brown slip-ons.: shaved head; kurta shirt to the hips; faded dark bootcut;
/// loafers.
RealisticDesign _anand() => RealisticDesign.dressed(name: 'Anand').copyWith(
  face: const RFaceLook(
    head: 39,
    tone: 39,
    nose: 30,
    eyes: 33,
    lips: 36,
    brows: 28,
    age: 0.45,
    beard: RBeard.goatee,
  ),
  proportions: const Proportions(height: 0.99, build: 1.04),
  tweaks: const BodyTweaks(belly: 0.25),
  stubble: 0.3,
  clothes: const {
    'hair': 'low_hair_shaved',
    'top': 'low_shirt_kurta',
    'bottom': 'low_jeans_bootcut',
    'shoes': 'low_shoe_loafer',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF17120F,
    ColorChannel.top: 0xFF4A9A8A,
    ColorChannel.accent: 0xFFF0C060,
    ColorChannel.under: 0xFFF0E4D0,
    ColorChannel.bottom: 0xFF2F4262,
    ColorChannel.shoe: 0xFF7A3C24,
    ColorChannel.shoePanel: 0xFF4E2414,
  },
);

/// Big, bearded and friendly: short crop; long-sleeved striped polo; straight
/// jeans; work boots; short full beard.
RealisticDesign _frank() => RealisticDesign.dressed(name: 'Frank').copyWith(
  face: const RFaceLook(
    head: 31,
    tone: 9,
    nose: 37,
    eyes: 24,
    lips: 26,
    brows: 38,
    age: 0.3,
    moustache: true,
  ),
  proportions: const Proportions(height: 1.05, build: 1.1),
  tweaks: const BodyTweaks(belly: 0.35, torsoWidth: 0.2),
  stubble: 1,
  clothes: const {
    'hair': 'low_hair_soft_crop',
    'beard': 'low_beard_short',
    'top': 'low_polo_long',
    'bottom': 'low_jeans_straight',
    'shoes': 'low_boot_work',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF3A281E,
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

/// Skinny and scruffy: shaggy mullet; ball club tee; ripped wide jeans; star
/// skate shoes; wristband.
RealisticDesign _toby() => RealisticDesign.dressed(name: 'Toby').copyWith(
  face: const RFaceLook(
    head: 33,
    tone: 20,
    nose: 25,
    eyes: 17,
    lips: 9,
    brows: 37,
    age: 0,
  ),
  proportions: const Proportions(height: 0.98, build: 0.88, shoulders: 0.94),
  clothes: const {
    'hair': 'low_hair_shaggy_mullet',
    'top': 'low_tee_ball',
    'bottom': 'low_jeans_ripped_wide',
    'shoes': 'low_shoe_star',
    'wrists': 'low_wrist_band',
    'neck': LowWear.bare,
    'waist': LowWear.bare,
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

/// Broad and warm: short afro; rugby shirt; straight jeans; chunky trainers;
/// short full beard.
RealisticDesign _marcus() => RealisticDesign.dressed(name: 'Marcus').copyWith(
  face: const RFaceLook(
    head: 22,
    tone: 16,
    nose: 29,
    eyes: 18,
    lips: 31,
    brows: 33,
    age: 0.15,
  ),
  proportions: const Proportions(height: 1.04, build: 1.07),
  stubble: 1,
  clothes: const {
    'hair': 'low_hair_afro_short',
    'beard': 'low_beard_short',
    'top': 'low_rugby',
    'bottom': 'low_jeans_straight',
    'shoes': 'low_shoe_chunky',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF17120F,
    ColorChannel.top: 0xFFF08A5A,
    ColorChannel.accent: 0xFF5A2468,
    ColorChannel.bottom: 0xFF88A8C8,
    ColorChannel.shoe: 0xFFF4F0E8,
    ColorChannel.shoePanel: 0xFFF0C8A8,
    ColorChannel.shoeHeel: 0xFF5A2468,
    ColorChannel.outer: 0xFFF8F0E0,
    ColorChannel.under: 0xFF5A2468,
  },
);

/// Built like a dancer: flat top; clear plastic shades; leaf shirt; loose
/// khakis; plain leather trainers; watch and beads.
RealisticDesign _jamal() => RealisticDesign.dressed(name: 'Jamal').copyWith(
  face: const RFaceLook(
    head: 30,
    tone: 7,
    nose: 27,
    eyes: 11,
    lips: 39,
    brows: 28,
    age: 0,
  ),
  proportions: const Proportions(height: 1.03, legs: 1.05, build: 0.94),
  clothes: const {
    'hair': 'low_hair_flat_top',
    'face': 'low_glasses_clear',
    'top': 'low_shirt_leaves',
    'bottom': 'low_khakis_loose',
    'shoes': 'low_shoe_court',
    'wrists': 'low_wrist_watch_beads',
    'neck': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF17120F,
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

/// Solid and quiet: shaved head; ball club tee; camouflaged field trousers;
/// mesh runners; watch and beads.
RealisticDesign _otis() => RealisticDesign.dressed(name: 'Otis').copyWith(
  face: const RFaceLook(
    head: 21,
    tone: 25,
    nose: 16,
    eyes: 14,
    lips: 34,
    brows: 24,
    age: 0.4,
  ),
  proportions: const Proportions(height: 1.03, build: 1.1, shoulders: 1.04),
  tweaks: const BodyTweaks(belly: 0.2, muscle: 0.2),
  clothes: const {
    'hair': 'low_hair_shaved',
    'top': 'low_tee_ball',
    'bottom': 'low_trousers_camo',
    'shoes': 'low_shoe_runner',
    'wrists': 'low_wrist_watch_beads',
    'neck': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF14100E,
    ColorChannel.top: 0xFFB8502C,
    ColorChannel.accent: 0xFFB8502C,
    ColorChannel.trim: 0xFFB8502C,
    ColorChannel.bottom: 0xFF8A8A5A,
    ColorChannel.bottomMetal: 0xFF3A2E24,
    ColorChannel.wristMetal: 0xFF2A2A30,
    ColorChannel.wrist: 0xFF1A1A20,
    ColorChannel.wrist2: 0xFF2A2A30,
    ColorChannel.shoe: 0xFFE8E2EA,
    ColorChannel.shoePanel: 0xFFC0A8D0,
    ColorChannel.shoeHeel: 0xFFB8502C,
    ColorChannel.bottomTrim: 0xFF4A5638,
  },
);

/// Relaxed and tall: round afro, lined up; wide-striped long sleeve; baggy
/// cargo jeans; plain leather trainers.
RealisticDesign _levi() => RealisticDesign.dressed(name: 'Levi').copyWith(
  face: const RFaceLook(
    head: 32,
    tone: 10,
    nose: 15,
    eyes: 35,
    lips: 35,
    brows: 28,
    age: 0,
  ),
  proportions: const Proportions(height: 1.05, build: 0.94),
  clothes: const {
    'hair': 'low_hair_afro_line_up',
    'top': 'low_long_wide_stripe',
    'bottom': 'low_jeans_cargo_baggy',
    'shoes': 'low_shoe_court',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF14100E,
    ColorChannel.top: 0xFF3A8A80,
    ColorChannel.accent: 0xFF6A2A4A,
    ColorChannel.bottom: 0xFF4A7A8C,
    ColorChannel.bottomMetal: 0xFFF0EEE6,
    ColorChannel.shoe: 0xFFF0EADC,
    ColorChannel.shoePanel: 0xFF6A2A4A,
    ColorChannel.shoeHeel: 0xFF6A2A4A,
  },
);

/// Old and weathered: long waves, sides back, thin braid; long sleeveless
/// cardigan; loose khakis; harness boots; long string of beads; very long
/// wavy beard.
RealisticDesign _alden() => RealisticDesign.dressed(name: 'Alden').copyWith(
  face: const RFaceLook(
    head: 34,
    tone: 37,
    nose: 34,
    eyes: 28,
    lips: 32,
    brows: 32,
    age: 1,
    moustache: true,
  ),
  proportions: const Proportions(height: 1.03, build: 0.96),
  tweaks: const BodyTweaks(belly: 0.15),
  stubble: 1,
  clothes: const {
    'hair': 'low_hair_man_waves_braid',
    'beard': 'low_beard_wavy',
    'top': 'low_cardigan_sleeveless',
    'bottom': 'low_khakis_loose',
    'shoes': 'low_boot_harness',
    'neck': 'low_neck_long_beads',
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF8E8C88,
    ColorChannel.top: 0xFF5A6A80,
    ColorChannel.under: 0xFF8A5A3C,
    ColorChannel.bottom: 0xFF4A4238,
    ColorChannel.bottomMetal: 0xFF8A7A5A,
    ColorChannel.shoe: 0xFF5A3C28,
    ColorChannel.shoePanel: 0xFF3A2418,
    ColorChannel.necklace: 0xFFC8743C,
    ColorChannel.hairLight: 0xFFD4D0C8,
  },
);

/// Playful: two tight long braids; curved-peak cap; big star tee over a white
/// one; soft ruffled tiers; slouch socks; chunky trainers; two chains;
/// checked arm warmers.
RealisticDesign _momo() =>
    RealisticDesign.dressed(name: 'Momo', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 4,
        tone: 2,
        nose: 40,
        eyes: 13,
        lips: 13,
        brows: 2,
        age: 0,
      ),
      proportions: const Proportions(height: 0.95, build: 0.95),
      clothes: const {
        'hair': 'low_hair_two_tight_braids',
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

/// Bold colours: side-parted bob, behind one ear; leopard fur bucket hat;
/// plastic shades; denim jacket, open; barrel jeans, wide cuffs; canvas high-
/// tops.
RealisticDesign _carmen() =>
    RealisticDesign.dressed(name: 'Carmen', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 17,
        tone: 18,
        nose: 3,
        eyes: 4,
        lips: 3,
        brows: 15,
        age: 0.2,
      ),
      proportions: const Proportions(height: 1.02),
      clothes: const {
        'hair': 'low_hair_bob_behind_ear',
        'head': 'low_hat_leopard',
        'face': 'low_glasses_shades',
        'top': 'low_jacket_denim',
        'bottom': 'low_jeans_barrel',
        'shoes': 'low_shoe_hightop',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF8A3420,
        ColorChannel.hat: 0xFFF0E0C0,
        ColorChannel.hatAccent: 0xFF2A1C1C,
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
        ColorChannel.hatTrim: 0xFFE8582C,
      },
    );

/// Arty: very long waves, fading colours; round glasses, thick frames; open-
/// knit striped cardigan; wide trousers of sewn scraps; platform clogs; long
/// string of beads.
RealisticDesign _pip() =>
    RealisticDesign.dressed(name: 'Pip', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 11,
        tone: 34,
        nose: 24,
        eyes: 2,
        lips: 10,
        brows: 17,
        age: 0,
      ),
      proportions: const Proportions(height: 0.96, build: 1.08),
      tweaks: const BodyTweaks(hips: 0.2, belly: 0.15),
      clothes: const {
        'hair': 'low_hair_long_fade',
        'face': 'low_glasses_round_thick',
        'top': 'low_cardigan_open_knit',
        'bottom': 'low_trousers_scraps',
        'shoes': 'low_shoe_clog',
        'neck': 'low_neck_long_beads',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF8A1A4A,
        ColorChannel.top: 0xFF3A3A9A,
        ColorChannel.under: 0xFFF4EAD8,
        ColorChannel.bottom: 0xFFD84A3A,
        ColorChannel.bottomTrim: 0xFF2A8A8A,
        ColorChannel.bottomMetal: 0xFFF0D060,
        ColorChannel.frame: 0xFF5AC8E0,
        ColorChannel.frameMetal: 0xFF5AC8E0,
        ColorChannel.lens: 0xFFF0F6F8,
        ColorChannel.shoe: 0xFF8A4A2C,
        ColorChannel.shoePanel: 0xFF5A2C1A,
        ColorChannel.necklace: 0xFF2AB0A0,
        ColorChannel.hairLight: 0xFFD83A7A,
        ColorChannel.hairThird: 0xFFF07A9A,
        ColorChannel.hairFourth: 0xFFF8C0C8,
        ColorChannel.accent: 0xFF5AC8A0,
        ColorChannel.frame2: 0xFF5AC8E0,
      },
    );

/// Dressed however they please: twist over the brow, low bun; knitted vest
/// over a shirt, diamonds; short gym shorts, side panels; knee socks, stripe
/// down the sides; strappy heels; chunky hoops; striped tie.
RealisticDesign _greta() =>
    RealisticDesign.dressed(name: 'Greta', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 12,
        tone: 26,
        nose: 9,
        eyes: 15,
        lips: 12,
        brows: 37,
        age: 0.35,
      ),
      proportions: const Proportions(height: 1.0),
      clothes: const {
        'hair': 'low_hair_rolled_twist',
        'top': 'low_vest_argyle_hearts',
        'bottom': 'low_shorts_gym',
        'socks': 'low_sock_side_stripe',
        'shoes': 'low_shoe_strappy',
        'ears': 'low_ear_chunky_hoops',
        'neck': 'low_neck_tie_striped',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF8A6244,
        ColorChannel.top: 0xFF5A6A4A,
        ColorChannel.accent: 0xFFC8D090,
        ColorChannel.trim: 0xFFD8B060,
        ColorChannel.under: 0xFF8AC8F0,
        ColorChannel.bottom: 0xFF8A4AC8,
        ColorChannel.bottomMetal: 0xFFF0D060,
        ColorChannel.sock: 0xFFF0843C,
        ColorChannel.sockShade: 0xFF2A4A6A,
        ColorChannel.shoe: 0xFF2AB0A0,
        ColorChannel.sole: 0xFF1A7A70,
        ColorChannel.shoeShade: 0xFFD8B060,
        ColorChannel.earMetal: 0xFFD8B060,
        ColorChannel.bottomTrim: 0xFFF0D060,
        ColorChannel.necklace: 0xFF2A4A6A,
        ColorChannel.pendant: 0xFFF0D060,
      },
    );

/// Rough and smart: shoulder waves over one eye; sparkly tweed jacket,
/// braided edges; cut-off shorts; wool tights; buckled platform boots; waist
/// chain of ovals.
RealisticDesign _wren() =>
    RealisticDesign.dressed(name: 'Wren', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 18,
        tone: 9,
        nose: 20,
        eyes: 24,
        lips: 20,
        brows: 24,
        age: 0,
      ),
      proportions: const Proportions(height: 0.99, build: 0.95),
      clothes: const {
        'hair': 'low_hair_over_eye',
        'top': 'low_jacket_tweed',
        'bottom': 'low_shorts_cutoff',
        'socks': 'low_sock_tights',
        'shoes': 'low_boot_buckled',
        'waist': 'low_chain_waist_ovals',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF6A5238,
        ColorChannel.top: 0xFF4A1A30,
        ColorChannel.accent: 0xFF2A1420,
        ColorChannel.bottom: 0xFF3C5274,
        ColorChannel.bottomMetal: 0xFFC8A868,
        ColorChannel.sock: 0xFF3A2C44,
        ColorChannel.beltMetal: 0xFFD3D7DD,
        ColorChannel.belt2: 0xFFF0E8E8,
        ColorChannel.shoe: 0xFF3A2430,
        ColorChannel.shoePanel: 0xFF5A3444,
        ColorChannel.hairLight: 0xFFC0A070,
        ColorChannel.trim: 0xFFF0D0C0,
        ColorChannel.under: 0xFFF0E8D8,
      },
    );

/// Grand: two rolls on top, long behind; knitted shrug and strapless top;
/// eyelet flares, zipped hems; pointed kitten heels.
RealisticDesign _odette() =>
    RealisticDesign.dressed(name: 'Odette', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 3,
        tone: 12,
        nose: 6,
        eyes: 18,
        lips: 14,
        brows: 6,
        age: 0.1,
      ),
      proportions: const Proportions(height: 1.01, build: 0.96),
      clothes: const {
        'hair': 'low_hair_victory_rolls',
        'top': 'low_knit_arch',
        'bottom': 'low_flares_eyelet',
        'shoes': 'low_shoe_pump',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF6A4030,
        ColorChannel.top: 0xFFF0E6D4,
        ColorChannel.bottom: 0xFF8AA0C8,
        ColorChannel.bottomMetal: 0xFFE8D8A0,
        ColorChannel.shoe: 0xFF8AA0C8,
        ColorChannel.sole: 0xFF5A4A3A,
        ColorChannel.accent: 0xFF6A3A5A,
      },
    );

/// Sensible: loose curls, side parting; striped tee, short sleeves; heavy
/// twill cargos; slim sneakers; wristband.
RealisticDesign _tilly() =>
    RealisticDesign.dressed(name: 'Tilly', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 15,
        tone: 0,
        nose: 2,
        eyes: 17,
        lips: 13,
        brows: 9,
        age: 0,
      ),
      proportions: const Proportions(height: 0.97, build: 1.03),
      tweaks: const BodyTweaks(hips: 0.15),
      clothes: const {
        'hair': 'low_hair_side_curls',
        'top': 'low_tee_striped_short',
        'bottom': 'low_cargos_twill',
        'shoes': 'low_shoe_sneaker',
        'wrists': 'low_wrist_band',
        'neck': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFA87C48,
        ColorChannel.top: 0xFF5AA890,
        ColorChannel.accent: 0xFFF4EAD0,
        ColorChannel.bottom: 0xFF6A4A38,
        ColorChannel.bottomTrim: 0xFF4A3226,
        ColorChannel.shoe: 0xFFF0E8D8,
        ColorChannel.shoePanel: 0xFFE0785A,
        ColorChannel.wrist: 0xFFE0785A,
        ColorChannel.hairLight: 0xFFDCB87C,
      },
    );

/// Festival-goer: very big afro, copper lights; big round sunglasses;
/// crocheted squares over a plain top; low flared jeans; pointed heeled
/// boots; two thick chains.
RealisticDesign _zadie() =>
    RealisticDesign.dressed(name: 'Zadie', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 2,
        tone: 36,
        nose: 10,
        eyes: 1,
        lips: 1,
        brows: 10,
        age: 0,
      ),
      proportions: const Proportions(height: 1.02),
      clothes: const {
        'hair': 'low_hair_afro_huge',
        'face': 'low_glasses_big_round',
        'top': 'low_top_crochet_squares',
        'bottom': 'low_jeans_flared',
        'shoes': 'low_boot_heeled',
        'neck': 'low_neck_curb_chains',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF14303A,
        ColorChannel.hairLight: 0xFF7AD0CC,
        ColorChannel.top: 0xFF5A2430,
        ColorChannel.accent: 0xFFD8B878,
        ColorChannel.trim: 0xFF2A8A88,
        ColorChannel.bottom: 0xFFD8A04A,
        ColorChannel.frame: 0xFF5A2430,
        ColorChannel.frame2: 0xFFC87840,
        ColorChannel.lens: 0xFF3A2028,
        ColorChannel.necklace: 0xFFD3D7DD,
        ColorChannel.pendant: 0xFFD3D7DD,
        ColorChannel.shoe: 0xFF5A2C1C,
        ColorChannel.shoePanel: 0xFF3A1A10,
        ColorChannel.under: 0xFF2A1420,
      },
    );

/// Loud and friendly: messy updo, thin braid across; cropped vest, studded
/// all over; shredded skinny jeans; buckled platform boots; spiked collar;
/// spiked leather cuff; two rows of eyelets.
RealisticDesign _roxy() =>
    RealisticDesign.dressed(name: 'Roxy', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 15,
        tone: 17,
        nose: 0,
        eyes: 15,
        lips: 14,
        brows: 13,
        age: 0,
      ),
      proportions: const Proportions(height: 1.0, build: 0.96),
      clothes: const {
        'hair': 'low_hair_messy_updo',
        'top': 'low_vest_studded_crop',
        'bottom': 'low_jeans_shredded',
        'shoes': 'low_boot_buckled',
        'neck': 'low_neck_spiked_collar',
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
        ColorChannel.trim: 0xFFD3D7DD,
      },
    );

/// All studs and chains: bob, light fringe, dark behind; torn denim vest over
/// a strappy crop; wide strapped trousers; buckled platform boots; studded
/// choker; spiked leather cuff; pyramid-stud belt and a chain.
RealisticDesign _vex() =>
    RealisticDesign.dressed(name: 'Vex', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 2,
        tone: 38,
        nose: 1,
        eyes: 3,
        lips: 4,
        brows: 7,
        age: 0,
      ),
      proportions: const Proportions(height: 1.0),
      clothes: const {
        'hair': 'low_hair_two_tone_bob',
        'top': 'low_vest_frayed_straps',
        'bottom': 'low_trousers_strapped',
        'shoes': 'low_boot_buckled',
        'neck': 'low_neck_studded_choker',
        'wrists': 'low_wrist_spiked_cuff',
        'waist': 'low_belt_pyramids',
      },
      colors: const {
        ColorChannel.hair: 0xFF3A1470,
        ColorChannel.top: 0xFF24232A,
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
        ColorChannel.hairLight: 0xFF8A3AE0,
        ColorChannel.under: 0xFF141317,
        ColorChannel.outer: 0xFF7A2AD0,
      },
    );

/// Late-night arcade: blocky bob; bucket hat; windbreaker, slanting blocks;
/// shiny flared skirt; thigh-high socks; puffy skate shoes; wristband.
RealisticDesign _echo() =>
    RealisticDesign.dressed(name: 'Echo', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 7,
        tone: 38,
        nose: 12,
        eyes: 8,
        lips: 2,
        brows: 22,
        age: 0,
      ),
      proportions: const Proportions(height: 0.97, build: 0.95),
      clothes: const {
        'hair': 'low_hair_block_bob',
        'head': 'low_hat_bucket',
        'top': 'low_jacket_wind',
        'bottom': 'low_skirt_satin_flare',
        'socks': 'low_sock_thigh',
        'shoes': 'low_shoe_puffy',
        'wrists': 'low_wrist_band',
        'neck': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF1C1A26,
        ColorChannel.hat: 0xFF3A4AB0,
        ColorChannel.hatAccent: 0xFFF080C0,
        ColorChannel.top: 0xFF3A4AB0,
        ColorChannel.accent: 0xFFF080C0,
        ColorChannel.trim: 0xFF7AD0E0,
        ColorChannel.bottom: 0xFFC0B8F0,
        ColorChannel.sock: 0xFFF4F0F8,
        ColorChannel.sockShade: 0xFFF0703C,
        ColorChannel.shoe: 0xFF3A4AB0,
        ColorChannel.shoePanel: 0xFFF080C0,
        ColorChannel.shoeHeel: 0xFF7AD0E0,
        ColorChannel.wrist: 0xFFF080C0,
      },
    );

/// Neat and dark: shag, split in two colours; beret with a pin; fitted roll-
/// neck; pinafore dress, double buttons; over-knee boots.
RealisticDesign _elke() =>
    RealisticDesign.dressed(name: 'Elke', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 14,
        tone: 6,
        nose: 0,
        eyes: 20,
        lips: 2,
        brows: 9,
        age: 0,
      ),
      proportions: const Proportions(height: 1.03, build: 0.93),
      clothes: const {
        'hair': 'low_hair_split_shag',
        'head': 'low_hat_beret',
        'top': 'low_long_roll',
        'bottom': 'low_dress_pinafore',
        'shoes': 'low_boot_knee',
        'waist': LowWear.bare,
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFE8CFC0,
        ColorChannel.hat: 0xFF5A1E2C,
        ColorChannel.top: 0xFFC8A8A0,
        ColorChannel.bottom: 0xFF2C3A34,
        ColorChannel.bottomMetal: 0xFFC8A868,
        ColorChannel.shoe: 0xFF241C20,
        ColorChannel.shoePanel: 0xFF3A2C30,
        ColorChannel.hairLight: 0xFFE8CFC0,
        ColorChannel.hatAccent: 0xFF3A1018,
        ColorChannel.hatTrim: 0xFFC8A868,
      },
    );

/// Holiday mood: big blown-out waves, off the face; bucket hat; halter top,
/// tucked in; plain mini skirt; flip-flops; stack of bangles; leather satchel
/// over the shoulder.
RealisticDesign _summer() =>
    RealisticDesign.dressed(name: 'Summer', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 0,
        tone: 22,
        nose: 2,
        eyes: 26,
        lips: 14,
        brows: 13,
        age: 0,
      ),
      proportions: const Proportions(height: 1.01),
      clothes: const {
        'hair': 'low_hair_blown_out',
        'head': 'low_hat_bucket',
        'top': 'low_halter_vee',
        'bottom': 'low_skirt_mini_plain',
        'shoes': 'low_shoe_flipflop',
        'wrists': 'low_wrist_bangles',
        'waist': 'low_waist_satchel',
        'neck': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFC09458,
        ColorChannel.hat: 0xFFF08858,
        ColorChannel.hatAccent: 0xFF2A9A94,
        ColorChannel.top: 0xFFF0885A,
        ColorChannel.bottom: 0xFFF4ECD8,
        ColorChannel.shoe: 0xFF2A9A9A,
        ColorChannel.sole: 0xFFF0D8A0,
        ColorChannel.wristMetal: 0xFFE6B740,
        ColorChannel.wrist: 0xFF2A9A9A,
        ColorChannel.hairLight: 0xFFECD09A,
        ColorChannel.bag: 0xFFF8F0DC,
        ColorChannel.bag2: 0xFFF0E4C8,
        ColorChannel.belt: 0xFFE0CFA8,
        ColorChannel.bagMetal: 0xFFE6B740,
      },
    );

/// Town clothes: long, middle parting; shades pushed up on the head; jumper,
/// broad brushstrokes; plaid belt skirt with studs; strappy heels; leather
/// satchel over the shoulder.
RealisticDesign _paige() =>
    RealisticDesign.dressed(name: 'Paige', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 6,
        tone: 2,
        nose: 8,
        eyes: 0,
        lips: 3,
        brows: 28,
        age: 0,
      ),
      proportions: const Proportions(height: 1.04, legs: 1.03),
      clothes: const {
        'hair': 'low_hair_solid_long_middle',
        'face': 'low_glasses_pushed_up',
        'top': 'low_jumper_brush',
        'bottom': 'low_skirt_belt_plaid',
        'shoes': 'low_shoe_strappy',
        'ears': LowWear.bare,
        'waist': 'low_waist_satchel',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF4A2C1C,
        ColorChannel.top: 0xFFF0E6D2,
        ColorChannel.accent: 0xFF1F3A44,
        ColorChannel.trim: 0xFF2AA88C,
        ColorChannel.under: 0xFFF0A850,
        ColorChannel.bottom: 0xFF2AA88C,
        ColorChannel.bottomTrim: 0xFF1F2A34,
        ColorChannel.bottomMetal: 0xFFD8B84A,
        ColorChannel.frame: 0xFFF0E6D2,
        ColorChannel.frameMetal: 0xFFD8B84A,
        ColorChannel.lens: 0xFF3A4A50,
        ColorChannel.shoe: 0xFF7A3A24,
        ColorChannel.sole: 0xFF5A2A1A,
        ColorChannel.shoeShade: 0xFFD8B84A,
        ColorChannel.bag: 0xFFD8B84A,
        ColorChannel.bag2: 0xFFE8CC68,
        ColorChannel.belt: 0xFFA88A2A,
        ColorChannel.bagMetal: 0xFFF0E6D2,
      },
    );

/// Long box braids, a varsity jacket over a crop top, cuffed cargos and
/// leather high-tops.: long box braids; camo track top, plain lining; camo
/// track trousers, striped sides; leather high-tops; dog tags and a long
/// chain.
RealisticDesign _nia() =>
    RealisticDesign.dressed(name: 'Nia', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 10,
        tone: 10,
        nose: 18,
        eyes: 19,
        lips: 7,
        brows: 16,
        age: 0,
      ),
      proportions: const Proportions(height: 0.99),
      tweaks: const BodyTweaks(hips: 0.15),
      clothes: const {
        'hair': 'low_hair_box_braids',
        'top': 'low_track_camo',
        'bottom': 'low_joggers_camo_piped',
        'shoes': 'low_shoe_basket',
        'neck': 'low_neck_dog_tags',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF1A1618,
        ColorChannel.hairLight: 0xFFE8A030,
        ColorChannel.top: 0xFFC84020,
        ColorChannel.accent: 0xFF1C1040,
        ColorChannel.trim: 0xFF801C38,
        ColorChannel.under: 0xFFF0B060,
        ColorChannel.bottom: 0xFFE85A3A,
        ColorChannel.bottomMetal: 0xFFF0B060,
        ColorChannel.shoe: 0xFFF4F0E8,
        ColorChannel.shoePanel: 0xFF3A2A6A,
        ColorChannel.shoeHeel: 0xFFE85A3A,
        ColorChannel.lace: 0xFFF4F0E8,
        ColorChannel.necklace: 0xFFE6B740,
        ColorChannel.pendant: 0xFFE6B740,
        ColorChannel.bottomTrim: 0xFF3A2A6A,
      },
    );

/// Plain and easy: long, middle parting; shiny crop tee; skinny jeans; plain
/// leather trainers; wristband.
RealisticDesign _lena() =>
    RealisticDesign.dressed(name: 'Lena', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 1,
        tone: 22,
        nose: 4,
        eyes: 7,
        lips: 4,
        brows: 37,
        age: 0,
      ),
      proportions: const Proportions(height: 1.0, build: 0.94),
      clothes: const {
        'hair': 'low_hair_solid_long_middle',
        'top': 'low_crop_shiny',
        'bottom': 'low_jeans_skinny',
        'shoes': 'low_shoe_court',
        'wrists': 'low_wrist_band',
        'neck': LowWear.bare,
        'waist': LowWear.bare,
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

/// Crisp, all in one colour: very long waves, fading colours; shirt, sleeves
/// rolled up; pleated tapered trousers; pointed kitten heels; fine chains in
/// layers.
RealisticDesign _vera() =>
    RealisticDesign.dressed(name: 'Vera', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 17,
        tone: 14,
        nose: 11,
        eyes: 13,
        lips: 8,
        brows: 7,
        age: 0,
      ),
      proportions: const Proportions(height: 1.05, legs: 1.03, build: 0.96),
      clothes: const {
        'hair': 'low_hair_long_fade',
        'top': 'low_shirt_rolled',
        'bottom': 'low_trousers_pleated',
        'shoes': 'low_shoe_pump',
        'neck': 'low_neck_layered_fine',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF2E1C12,
        ColorChannel.hairLight: 0xFF4A2E1C,
        ColorChannel.top: 0xFFF0D8A8,
        ColorChannel.accent: 0xFFF8ECD0,
        ColorChannel.under: 0xFFB8884A,
        ColorChannel.bottom: 0xFFE8C888,
        ColorChannel.bottomMetal: 0xFFB8884A,
        ColorChannel.shoe: 0xFFA8482C,
        ColorChannel.sole: 0xFF5A2418,
        ColorChannel.necklace: 0xFFD8A840,
        ColorChannel.pendant: 0xFFD8A840,
        ColorChannel.hairThird: 0xFF6E4628,
        ColorChannel.hairFourth: 0xFF8E6038,
      },
    );

/// Tidy: waves, short choppy fringe; blouse with a ribbon; short pinstriped
/// skirt; crew socks; mary janes.
RealisticDesign _mina() =>
    RealisticDesign.dressed(name: 'Mina', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 16,
        tone: 12,
        nose: 13,
        eyes: 9,
        lips: 12,
        brows: 6,
        age: 0,
      ),
      proportions: const Proportions(height: 0.97, build: 0.94),
      clothes: const {
        'hair': 'low_hair_short_fringe_waves',
        'top': 'low_blouse_ribbon',
        'bottom': 'low_skirt_pinstripe',
        'socks': 'low_sock_crew',
        'shoes': 'low_shoe_maryjane',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF2A1C1C,
        ColorChannel.top: 0xFFF8E0D0,
        ColorChannel.under: 0xFFC8A890,
        ColorChannel.bottom: 0xFF3A5A4A,
        ColorChannel.sock: 0xFFF8F0E4,
        ColorChannel.shoe: 0xFF5A2430,
        ColorChannel.sole: 0xFF2A1418,
        ColorChannel.accent: 0xFF3A5A4A,
        ColorChannel.bottomTrim: 0xFFF0B8A0,
      },
    );

/// Cheerfully bookish: shaggy fringe, two braids; huge square glasses; plaid
/// shirt, tied in front; school skirt, pleated; argyle knee socks; mary
/// janes; spotted bow tie; braces.
RealisticDesign _dot() =>
    RealisticDesign.dressed(name: 'Dot', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 8,
        tone: 2,
        nose: 17,
        eyes: 4,
        lips: 14,
        brows: 17,
        age: 0,
      ),
      proportions: const Proportions(height: 0.98),
      clothes: const {
        'hair': 'low_hair_shag_braids',
        'face': 'low_glasses_square_huge',
        'top': 'low_shirt_tied_plaid',
        'bottom': 'low_skirt_school',
        'socks': 'low_sock_argyle',
        'shoes': 'low_shoe_maryjane',
        'neck': 'low_neck_bow_tie_dots',
        'waist': 'low_waist_braces',
        'wrists': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFC8A058,
        ColorChannel.top: 0xFF6AB0C8,
        ColorChannel.under: 0xFFF8ECD0,
        ColorChannel.bottom: 0xFF7A2C44,
        ColorChannel.frame: 0xFF2A1C24,
        ColorChannel.frameMetal: 0xFFD8B060,
        ColorChannel.lens: 0xFFF0F4F4,
        ColorChannel.sock: 0xFFF0E4C8,
        ColorChannel.sockShade: 0xFF4A5AC0,
        ColorChannel.shoe: 0xFF2A1C24,
        ColorChannel.accent: 0xFF4A5AC0,
        ColorChannel.trim: 0xFFF8ECD0,
        ColorChannel.necklace: 0xFFD8482C,
        ColorChannel.pendant: 0xFFF8ECD0,
        ColorChannel.belt: 0xFFD8482C,
        ColorChannel.belt2: 0xFF2A1C24,
        ColorChannel.beltMetal: 0xFFD8B060,
      },
    );

/// Smart with a wink: low bunches, side fringe; blazer over a shirt, bound
/// edges; box-pleated skirt with a tab; knee socks, two bands; loafers; round
/// glasses, thick frames.
RealisticDesign _cass() =>
    RealisticDesign.dressed(name: 'Cass', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 19,
        tone: 23,
        nose: 0,
        eyes: 14,
        lips: 4,
        brows: 0,
        age: 0.1,
      ),
      proportions: const Proportions(height: 1.02),
      clothes: const {
        'hair': 'low_hair_low_bunches',
        'top': 'low_jacket_blazer',
        'bottom': 'low_skirt_box_pleat',
        'socks': 'low_sock_tube',
        'shoes': 'low_shoe_loafer',
        'face': 'low_glasses_round_thick',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF4A2A1A,
        ColorChannel.top: 0xFF2A5A50,
        ColorChannel.accent: 0xFFE0B050,
        ColorChannel.trim: 0xFFE0B050,
        ColorChannel.under: 0xFFF8ECD8,
        ColorChannel.bottom: 0xFFE8A03A,
        ColorChannel.bottomMetal: 0xFF7A4A1A,
        ColorChannel.sock: 0xFFF8ECD8,
        ColorChannel.sockShade: 0xFF2A5A50,
        ColorChannel.shoe: 0xFF5A2430,
        ColorChannel.sole: 0xFF1A1416,
        ColorChannel.frame: 0xFF3A1A20,
        ColorChannel.frame2: 0xFF3A1A20,
        ColorChannel.lens: 0xFFF2F4F6,
        ColorChannel.shoePanel: 0xFF3A1620,
      },
    );

/// Quiet reader: half up, curls to the shoulders; metal cat-eye glasses;
/// buttoned knit vest over a tee; faded dark bootcut; moccasins; leather
/// satchel over the shoulder.
RealisticDesign _bea() =>
    RealisticDesign.dressed(name: 'Bea', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 3,
        tone: 6,
        nose: 26,
        eyes: 12,
        lips: 6,
        brows: 6,
        age: 0,
      ),
      proportions: const Proportions(height: 0.98),
      clothes: const {
        'hair': 'low_hair_half_up_curls',
        'face': 'low_glasses_cat',
        'top': 'low_vest_knit',
        'bottom': 'low_jeans_bootcut',
        'shoes': 'low_shoe_moccasin',
        'waist': 'low_waist_satchel',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFB06A38,
        ColorChannel.top: 0xFF3A3A70,
        ColorChannel.under: 0xFFD8A890,
        ColorChannel.bottom: 0xFF5A4030,
        ColorChannel.bottomTrim: 0xFFD8B080,
        ColorChannel.bottomMetal: 0xFFC09858,
        ColorChannel.frameMetal: 0xFF8A4A2C,
        ColorChannel.lens: 0xFFF4F4EC,
        ColorChannel.shoe: 0xFF8A5A38,
        ColorChannel.shoePanel: 0xFF5A3820,
        ColorChannel.bag: 0xFFC8A060,
        ColorChannel.bag2: 0xFFD8B478,
        ColorChannel.belt: 0xFF8A6A3A,
        ColorChannel.bagMetal: 0xFFC9A050,
      },
    );

/// Sure of herself: long layered rock hair; fine knit over a white tee; low
/// flared jeans; pointed heeled boots; chunky hoops.
RealisticDesign _drea() =>
    RealisticDesign.dressed(name: 'Drea', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 18,
        tone: 9,
        nose: 13,
        eyes: 6,
        lips: 9,
        brows: 2,
        age: 0,
      ),
      proportions: const Proportions(height: 1.03),
      clothes: const {
        'hair': 'low_hair_rock_layers',
        'top': 'low_knit_crew',
        'bottom': 'low_jeans_flared',
        'shoes': 'low_boot_heeled',
        'ears': 'low_ear_chunky_hoops',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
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

/// All curls and grins: big loose curls; round glasses, thick frames; cropped
/// polo, broad stripes; high-waisted wide flares; canvas high-tops.
RealisticDesign _fern() =>
    RealisticDesign.dressed(name: 'Fern', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 0,
        tone: 26,
        nose: 5,
        eyes: 17,
        lips: 18,
        brows: 26,
        age: 0,
      ),
      proportions: const Proportions(height: 0.97),
      clothes: const {
        'hair': 'low_hair_loose_big_curls',
        'face': 'low_glasses_round_thick',
        'top': 'low_polo_crop',
        'bottom': 'low_jeans_seventies',
        'shoes': 'low_shoe_hightop',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFA84A26,
        ColorChannel.top: 0xFFF8ECD0,
        ColorChannel.accent: 0xFF2A9060,
        ColorChannel.bottom: 0xFFC86A8A,
        ColorChannel.bottomMetal: 0xFFE8C860,
        ColorChannel.frameMetal: 0xFF1C1C22,
        ColorChannel.lens: 0xFFF2F4F6,
        ColorChannel.shoe: 0xFFF0C040,
        ColorChannel.shoePanel: 0xFF2A9060,
        ColorChannel.frame: 0xFF1C1C22,
        ColorChannel.frame2: 0xFF1C1C22,
        ColorChannel.trim: 0xFFF8ECD0,
      },
    );

/// Unhurried: long and straight; open-knit striped cardigan; straight jeans;
/// plain leather trainers.
RealisticDesign _saskia() =>
    RealisticDesign.dressed(name: 'Saskia', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 0,
        tone: 17,
        nose: 6,
        eyes: 12,
        lips: 0,
        brows: 12,
        age: 0,
      ),
      proportions: const Proportions(height: 1.05, build: 0.97),
      clothes: const {
        'hair': 'low_hair_long_straight',
        'top': 'low_cardigan_open_knit',
        'bottom': 'low_jeans_straight',
        'shoes': 'low_shoe_court',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFFE0C890,
        ColorChannel.top: 0xFFE8A078,
        ColorChannel.under: 0xFF2A4A5A,
        ColorChannel.bottom: 0xFF88B0D0,
        ColorChannel.bottomMetal: 0xFFB99A60,
        ColorChannel.shoe: 0xFFF4F2EC,
        ColorChannel.accent: 0xFF8A3A4A,
      },
    );

/// A black bob with a thick fringe, clear-framed glasses, a roomy sweatshirt,
/// slim dark jeans and canvas shoes.: bob, light fringe, dark behind; clear
/// plastic shades; jumper over a shirt; slim black jeans; canvas low tops.
RealisticDesign _ines() =>
    RealisticDesign.dressed(name: 'Ines', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(
        head: 16,
        tone: 2,
        nose: 2,
        eyes: 22,
        lips: 3,
        brows: 28,
        age: 0,
      ),
      proportions: const Proportions(height: 0.98),
      clothes: const {
        'hair': 'low_hair_two_tone_bob',
        'face': 'low_glasses_clear',
        'top': 'low_jumper_shirt',
        'bottom': 'low_jeans_black',
        'shoes': 'low_shoe_canvas',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF141218,
        ColorChannel.top: 0xFF8A3AB0,
        ColorChannel.bottom: 0xFF2A2A3A,
        ColorChannel.bottomTrim: 0xFF5A5A72,
        ColorChannel.frame: 0xFFF0D8E0,
        ColorChannel.lens: 0xFFE4E8EC,
        ColorChannel.shoe: 0xFFF0D050,
        ColorChannel.shoePanel: 0xFF8A3AB0,
        ColorChannel.hairLight: 0xFF141218,
        ColorChannel.under: 0xFFF8F0E0,
      },
    );

/// Half-asleep and easy-going: long layered rock hair; round glasses, metal
/// bridge; open flannel over a print tee; shredded skinny jeans; buckled
/// platform boots.
RealisticDesign _milo() => RealisticDesign.dressed(name: 'Milo').copyWith(
  face: const RFaceLook(
    head: 24,
    tone: 14,
    nose: 41,
    eyes: 41,
    lips: 41,
    brows: 41,
    age: 0,
  ),
  proportions: const Proportions(height: 1.01, build: 0.95),
  clothes: const {
    'hair': 'low_hair_rock_layers',
    'face': 'low_glasses_round_bridge',
    'top': 'low_flannel_open',
    'bottom': 'low_jeans_shredded',
    'shoes': 'low_boot_buckled',
    'neck': LowWear.bare,
    'wrists': LowWear.bare,
    'waist': LowWear.bare,
  },
  colors: const {
    ColorChannel.hair: 0xFF3A2218,
    ColorChannel.frame: 0xFF2A2020,
    ColorChannel.frameMetal: 0xFFB8AA9C,
    ColorChannel.lens: 0xFFF2F4F6,
    ColorChannel.top: 0xFF1E2E34,
    ColorChannel.accent: 0xFF14141A,
    ColorChannel.trim: 0xFF7A2E5A,
    ColorChannel.under: 0xFF1A181E,
    ColorChannel.bottom: 0xFF1C1B21,
    ColorChannel.bottomMetal: 0xFFA8885A,
    ColorChannel.shoe: 0xFF1C1A1E,
    ColorChannel.shoePanel: 0xFF3A2A36,
    ColorChannel.sole: 0xFF141214,
    ColorChannel.shoeShade: 0xFFB8BCC6,
  },
);
