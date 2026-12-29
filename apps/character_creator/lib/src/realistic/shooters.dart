// Enemies that carry guns, for games seen through the player's eyes: whole
// characters of the non-anime creator, each made of its own options and one
// of the Weapon Creator's guns. How they fight is the game's.
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';

/// One of them: [id] and [label], and the character with its gun in hand.
class Shooter {
  const Shooter(this.id, this.label, this.design);
  final String id, label;
  final RealisticDesign design;
}

WeaponDesign _gun(
  String type,
  String colours, [
  Map<WeaponSlot, String> parts = const {},
  double barrel = 1,
]) {
  var d = WeaponDesign(type, colours);
  for (final e in parts.entries) {
    d = d.withPart(weaponPartsOf(e.key).firstWhere((p) => p.id == e.value));
  }
  if (barrel != 1) {
    final part = d.partAt(WeaponSlot.barrel)!;
    d = d.withOption(WeaponSlot.barrel, part.option('length')!, barrel);
  }
  return d;
}

Shooter _shooter(
  String id,
  String label,
  RealisticSex sex, {
  required Map<PartSlot, String> wears,
  required Map<String, int> colours,
  required WeaponDesign gun,
  required RFaceLook face,
  Proportions? proportions,
  BodyTweaks tweaks = const BodyTweaks(),
  RBodyShape shape = const RBodyShape(),
  double stubble = 0,
}) => Shooter(
  id,
  label,
  RealisticDesign.dressed(name: label, sex: sex)
      .copyWith(
        proportions: proportions,
        tweaks: tweaks,
        shape: shape,
        stubble: stubble,
        face: face,
        clothes: {for (final e in wears.entries) e.key.name: e.value},
        colors: colours,
      )
      .withWeapon(WeaponCarry.rightHand, gun),
);

/// Every one, in the order to show them.
final shooters = <Shooter>[
  // Thin, quick, all tracksuit.
  _shooter(
    'cornerKid',
    'Corner lookout',
    RealisticSex.male,
    face: const RFaceLook(head: 24),
    proportions: const Proportions(height: 0.97, build: 0.9, head: 1.08),
    tweaks: const BodyTweaks(torsoWidth: -0.3, armWidth: -0.3, hands: 0.2),
    wears: const {
      PartSlot.hair: 'low_hair_plain_buzz',
      PartSlot.head: 'low_hat_cap_backwards',
      PartSlot.face: 'low_glasses_wrap',
      PartSlot.top: 'low_track_top',
      PartSlot.bottom: 'low_track_blocks',
      PartSlot.shoes: 'low_shoe_runner',
      PartSlot.neck: 'low_neck_curb_chains',
      PartSlot.wrists: LowWear.bare,
      PartSlot.waist: LowWear.bare,
    },
    colours: const {
      ColorChannel.hat: 0xFF1D2A5C,
      ColorChannel.hatAccent: 0xFFF7C52E,
      ColorChannel.frameMetal: 0xFF55585F,
      ColorChannel.lens: 0xFFE0781C,
      ColorChannel.top: 0xFFF2B51E,
      ColorChannel.accent: 0xFF1D2A5C,
      ColorChannel.trim: 0xFFF4F1E6,
      ColorChannel.bottom: 0xFF1D2A5C,
      ColorChannel.bottomTrim: 0xFFF2B51E,
      ColorChannel.bottomMetal: 0xFFF4F1E6,
    },
    gun: _gun('pistol', 'nightBus'),
  ),
  // Sprays from the hip side of the street: a drum, a bandana.
  _shooter(
    'drummer',
    'Drum gunner',
    RealisticSex.female,
    face: const RFaceLook(head: 7),
    proportions: const Proportions(height: 1.01, legs: 1.03, head: 1.1),
    tweaks: const BodyTweaks(hands: 0.15, armWidth: -0.1),
    shape: const RBodyShape(waist: -0.4),
    wears: const {
      PartSlot.hair: 'low_hair_ponytail',
      PartSlot.head: 'low_hat_bandana',
      PartSlot.face: 'low_glasses_shades',
      PartSlot.top: 'low_jacket_leather',
      PartSlot.bottom: 'low_cargos_strings',
      PartSlot.shoes: 'low_shoe_chunky',
      PartSlot.neck: 'low_neck_dog_tags',
      PartSlot.ears: 'low_ear_chunky_hoops',
      PartSlot.wrists: LowWear.bare,
      PartSlot.waist: 'low_belt_web',
    },
    colours: const {
      ColorChannel.hat: 0xFFE0318C,
      ColorChannel.hatAccent: 0xFF2A1530,
      ColorChannel.frame: 0xFF1A1A1E,
      ColorChannel.lens: 0xFFE0318C,
      ColorChannel.top: 0xFF4A2A7A,
      ColorChannel.under: 0xFFB9E334,
      ColorChannel.bottom: 0xFF2A2B33,
      ColorChannel.bottomMetal: 0xFFB9E334,
    },
    gun: _gun('smallMachineGun', 'grape', const {WeaponSlot.magazine: 'drum'}),
  ),
  // Big and slow, comes through the door.
  _shooter(
    'doorKicker',
    'Door kicker',
    RealisticSex.male,
    face: const RFaceLook(head: 31, beard: RBeard.circle, moustache: true),
    stubble: 0.7,
    proportions: const Proportions(
      height: 1.06,
      shoulders: 1.12,
      build: 1.2,
      head: 1.02,
    ),
    tweaks: const BodyTweaks(
      muscle: 0.55,
      armWidth: 0.35,
      neckWidth: 0.4,
      hands: 0.3,
      feet: 0.3,
    ),
    wears: const {
      PartSlot.hair: 'low_hair_shaved',
      PartSlot.head: LowWear.bare,
      PartSlot.top: 'low_tank_ribbed',
      PartSlot.bottom: 'low_trousers_strapped',
      PartSlot.shoes: 'low_boot_buckled',
      PartSlot.neck: 'low_neck_curb_chains',
      PartSlot.wrists: 'low_wrist_spiked_cuff',
      PartSlot.waist: 'low_belt_square_buckle',
    },
    colours: const {
      ColorChannel.top: 0xFFC8321E,
      ColorChannel.bottom: 0xFF26262A,
      ColorChannel.bottomTrim: 0xFFF08128,
    },
    gun: _gun('pumpShotgun', 'soda', const {}, 0.7),
  ),
  // Tall, thin, far away; a long open coat of a cardigan.
  _shooter(
    'farSight',
    'Rooftop sniper',
    RealisticSex.female,
    face: const RFaceLook(head: 13),
    proportions: const Proportions(height: 1.05, legs: 1.06, head: 1.04),
    tweaks: const BodyTweaks(torsoWidth: -0.2, hands: 0.15),
    wears: const {
      PartSlot.hair: 'low_hair_plain_bob',
      PartSlot.head: 'low_hat_beanie_tall',
      PartSlot.face: 'low_glasses_shooting',
      PartSlot.top: 'low_cardigan_sleeveless',
      PartSlot.bottom: 'low_trousers_leather',
      PartSlot.shoes: 'low_boot_harness',
      PartSlot.neck: LowWear.bare,
      PartSlot.wrists: 'low_wrist_checked_warmers',
      PartSlot.waist: LowWear.bare,
    },
    colours: const {
      ColorChannel.hat: 0xFF13666E,
      ColorChannel.hatAccent: 0xFF8EDCC0,
      ColorChannel.hatTrim: 0xFFF6F1E4,
      ColorChannel.top: 0xFF13666E,
      ColorChannel.under: 0xFFF6F1E4,
      ColorChannel.bottom: 0xFF1E2A30,
      ColorChannel.shoe: 0xFF26262A,
      ColorChannel.shoePanel: 0xFF3A3A40,
    },
    gun: _gun('pumpShotgun', 'pine', const {
      WeaponSlot.barrel: 'brake',
      WeaponSlot.magazine: 'curved',
      WeaponSlot.stock: 'thumbhole',
      WeaponSlot.sights: 'longScope',
    }, 1.5),
  ),
  // Heavy, round, deaf to it all: a belt and ear defenders.
  _shooter(
    'beltFeeder',
    'Belt gunner',
    RealisticSex.male,
    face: const RFaceLook(head: 34, moustache: true),
    stubble: 0.4,
    proportions: const Proportions(build: 1.15, shoulders: 1.06),
    tweaks: const BodyTweaks(
      belly: 0.5,
      armWidth: 0.4,
      legWidth: 0.3,
      neckWidth: 0.3,
      hands: 0.2,
    ),
    wears: const {
      PartSlot.hair: 'low_hair_plain_buzz',
      PartSlot.head: 'low_hat_ear_defenders',
      PartSlot.top: 'low_shirt_leaves',
      PartSlot.bottom: 'low_cargos_twill',
      PartSlot.shoes: 'low_boot_work',
      PartSlot.neck: LowWear.bare,
      PartSlot.wrists: 'low_wrist_sweatbands',
      PartSlot.waist: LowWear.bare,
    },
    colours: const {
      ColorChannel.hat: 0xFFF6C21C,
      ColorChannel.hatAccent: 0xFF1E1E22,
      ColorChannel.hatTrim: 0xFF26262B,
      ColorChannel.top: 0xFFF2843C,
      ColorChannel.accent: 0xFF8A2A5C,
      ColorChannel.trim: 0xFFF9D35A,
      ColorChannel.bottom: 0xFF5E6038,
      ColorChannel.wrist: 0xFFF1F0EC,
    },
    gun: _gun('pumpShotgun', 'concrete', const {
      WeaponSlot.barrel: 'ribbed',
      WeaponSlot.magazine: 'belt',
      WeaponSlot.stock: 'solid',
      WeaponSlot.gunExtra: 'legs',
    }),
  ),
  // The strange one: energy, a big afro, glitter.
  _shooter(
    'glowGunner',
    'Energy gunner',
    RealisticSex.male,
    face: const RFaceLook(head: 29),
    proportions: const Proportions(height: 1.02, legs: 1.03, head: 1.06),
    tweaks: const BodyTweaks(torsoWidth: -0.2, hands: 0.2),
    wears: const {
      PartSlot.hair: 'low_hair_afro',
      PartSlot.head: LowWear.bare,
      PartSlot.face: 'low_glasses_clear',
      PartSlot.top: 'low_jacket_marbled',
      PartSlot.bottom: 'low_flares_studded',
      PartSlot.shoes: 'low_shoe_basket',
      PartSlot.neck: 'low_neck_cross_drop',
      PartSlot.wrists: LowWear.bare,
      PartSlot.waist: 'low_belt_concho',
    },
    colours: const {
      ColorChannel.frame: 0xFF7BE36A,
      ColorChannel.lens: 0xFF1E8A5A,
      ColorChannel.top: 0xFF2F9E94,
      ColorChannel.accent: 0xFF17406A,
      ColorChannel.trim: 0xFFA8F0DC,
      ColorChannel.outer: 0xFF1E1B22,
      ColorChannel.under: 0xFFF28A2C,
      ColorChannel.bottom: 0xFFE9E4D8,
    },
    gun: _gun('sciFiRifle', 'harbour', const {
      WeaponSlot.magazine: 'hopper',
      WeaponSlot.stock: 'wound',
    }),
  ),
];
