/// Desk toys: things that sit on a desk or a shelf and are not used (the
/// owner, 2026-12-20: the ray gun vape is not a usable item, only
/// "something that someone can have sitting on their desk"). The first is
/// the ray gun vape, made by character_kit's vape builder and lying on
/// its side; its colourways are the ones it had as a wand.
library;

import 'package:character_kit/facet.dart' show deskRayGunColourways;

import 'design.dart';
import 'registry.dart';

/// The kinds of desk toy.
const deskToyKinds = <ItemOption>[
  ItemOption(
    'rayGun',
    'Ray gun vape',
    note: 'A toy ray gun vape lying on its side: for show, not for use.',
  ),
];

final List<ItemSlot> deskSlots = [
  ItemSlot('deskToy', 'Kind', deskToyKinds, area: 'type', family: 'desk'),
  ItemSlot(
    'deskColourway',
    'Colourway',
    [for (final c in deskRayGunColourways) ItemOption(c.id, c.label)],
    area: 'colour',
    family: 'desk',
  ),
];

/// What follows the kind (none yet: every kind takes every colourway).
const deskFollowMain = <String>[];

GameItemDesign _t(String name, String colourway) => GameItemDesign(
  name: name,
  family: 'desk',
  parts: {'deskToy': 'rayGun', 'deskColourway': colourway},
);

final List<GameItemDesign> deskPresets = [
  _t('Pearl Ray Gun', 'pearl'),
  _t('Candy Ray Gun', 'candy'),
  _t('Gunmetal Ray Gun', 'gunmetal'),
  _t('Steel Ray Gun', 'steel'),
];
