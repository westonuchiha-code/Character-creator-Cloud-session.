/// How each plain item is turned for its inventory icon ([IconView]): the
/// angle it is told apart from at a glance, down to 32 pixels. Flat
/// things are seen face on, long thin ones lie corner to corner, tip to
/// the top right. Every kind has its own (test/plain_test.dart).
library;

import 'model.dart' show IconView;

const _corner = 0.785;

/// Standing things, from the front three-quarter.
const _stands = IconView(yaw: 0.5, pitch: -0.22);

/// A flat thing's face, a sliver of its near edge showing.
const _face = IconView(pitch: -1.3);

/// The same, tipped a little, as a card is dropped on a table.
const _tipped = IconView(pitch: -1.35, roll: 0.16);

/// A long thing lying along X, corner to corner.
const _long = IconView(pitch: -1.1, roll: _corner);

/// A tall thin thing, its top to the top right.
const _tall = IconView(yaw: 0.3, pitch: -0.15, roll: -_corner);

/// A little empty case, its open mouth to the top right.
const _spent = IconView(yaw: -0.7, pitch: -0.55, roll: _corner);

const plainIcons = <String, IconView>{
  // Healing and cures.
  'pillBottle': _stands,
  'capsule': _long,
  'blister': _face,
  'bandage': _stands,
  'aidKit': IconView(yaw: 0.3, pitch: -0.15),
  'aidPouch': IconView(yaw: 0.3, pitch: -0.15),
  'syringe': _long,
  'injector': _long,
  'ointment': _long,
  'salveTin': IconView(yaw: 0.3, pitch: -0.95),
  'antidote': _stands,
  'ampoule': _tall,
  // Repairs and supplies.
  'toolbox': _stands,
  'wrench': IconView(pitch: -1.45, roll: _corner),
  'repairKit': _tipped,
  'fuelCan': _stands,
  'oilBottle': _stands,
  'oiler': _stands,
  'flashlight': IconView(yaw: 0.5, pitch: -0.5, roll: 0.35),
  'barPhone': _tipped,
  'flipPhone': IconView(yaw: 0.45, pitch: -0.55),
  'sprayCan': _stands,
  'carBattery': _stands,
  'cell': _stands,
  'bulletBox': IconView(yaw: 0.4, pitch: -0.8),
  'shell': _tall,
  'cartridge': _tall,
  'ammoBelt': IconView(pitch: -1.4, roll: 0.5),
  'rocket': _tall,
  // Key items.
  'map': _face,
  'letter': _tipped,
  'photo': _tipped,
  'idCard': _face,
  'keycard': _tipped,
  'radio': _stands,
  'handheld': _tipped,
  'letterOpen': IconView(pitch: -1.3, roll: 0.1),
  'parcel': IconView(yaw: 0.5, pitch: -0.6),
  'wanted': IconView(pitch: -1.4, roll: 0.06),
  'wantedRoll': IconView(pitch: -0.9, roll: 0.5),
  'trainTicket': _tipped,
  'busTicket': IconView(pitch: -1.4, roll: 0.3),
  'pager': IconView(yaw: 0.35, pitch: -0.25),
  'cassettePlayer': IconView(yaw: 0.35, pitch: -0.3),
  'disposableCamera': IconView(yaw: 0.35, pitch: -0.25),
  'handheldGame': IconView(pitch: -1.2, roll: 0.15),
  'tallHandheld': IconView(pitch: -1.3, roll: 0.25),
  // Scrap.
  'gear': IconView(yaw: 0.2, pitch: -1.15),
  'gearPair': IconView(yaw: 0.3, pitch: -0.95),
  'pipe': IconView(yaw: 0.4, pitch: -0.8),
  'wire': IconView(yaw: 0.2, pitch: -1),
  'board': _tipped,
  'plate': IconView(yaw: 0.4, pitch: -0.8),
  'bolts': IconView(pitch: -1.35),
  'piston': _stands,
  'headlamp': IconView(yaw: 0.45, pitch: -0.15),
  'hubcap': IconView(pitch: -1.2, roll: 0.15),
  'coilSpring': IconView(yaw: 0.3, pitch: -0.2, roll: 0.35),
  'fanBelt': IconView(yaw: 0.2, pitch: -0.8, roll: 0.2),
  'carburettor': IconView(yaw: 0.5, pitch: -0.25),
  'blankPlate': IconView(pitch: -1.15, roll: 0.2),
  'sparkPlug': _long,
  // Monster drops.
  'fang': IconView(yaw: 0.4, pitch: -0.8),
  'claw': IconView(yaw: 0.4, pitch: -0.8),
  'bone': _long,
  'pelt': IconView(yaw: 0.4, pitch: -0.8),
  'batWing': _face,
  'slimeJar': _stands,
  'slimeBlob': IconView(yaw: 0.5, pitch: -0.5),
  'silk': _stands,
  'venom': IconView(yaw: 0.4, pitch: -0.8),
  'shellPlate': IconView(yaw: 0.25, pitch: -1.05),
  'stinger': IconView(yaw: 0.4, pitch: -0.4),
  'spore': _stands,
  'feather': IconView(pitch: -1.45, roll: _corner),
  'scale': IconView(yaw: 0.3, pitch: -1),
  'eyeLens': _stands,
  // Materials and valuables.
  'ore': IconView(yaw: 0.35, pitch: -0.3),
  'ingot': IconView(yaw: 0.4, pitch: -0.8),
  'cloth': IconView(yaw: 0.4, pitch: -0.8),
  'leather': _stands,
  'wood': IconView(yaw: 0.4, pitch: -0.7),
  'rope': IconView(yaw: 0.4, pitch: -0.8),
  'statuette': IconView(yaw: 0.35, pitch: -0.1),
  'goblet': _stands,
  'crown': IconView(yaw: 0.4, pitch: -0.4),
  'coinPouch': IconView(yaw: 0.4, pitch: -0.7),
  'pearl': _stands,
  'watch': IconView(pitch: -1.3, roll: 0.3),
  'musicBox': _stands,
  'camera': IconView(yaw: 0.35, pitch: -0.18),
  'card': IconView(pitch: -1.5, roll: 0.16),
  'record': IconView(pitch: -1.4),
  // Charms and trinkets.
  'ring': _stands,
  'amulet': IconView(pitch: -1.2),
  'dice': IconView(yaw: 0.4, pitch: -0.4),
  'badge': IconView(pitch: -1.35),
  'wristband': IconView(yaw: 0.4, pitch: -0.4),
  'powerChip': _tipped,
  'sticker': IconView(pitch: -1.5),
  'dogTags': IconView(pitch: -1.35),
  // Ammunition.
  'pistolRound': _tall,
  'revolverRound': _tall,
  'smgRound': _tall,
  'pistolCasing': _spent,
  'revolverCasing': _spent,
  'smgCasing': _spent,
  'rifleCasing': _spent,
  'shotgunHull': _spent,
  'leadBullet': _spent,
  'buckshot': IconView(yaw: 0.3, pitch: -0.8),
  'pistolMagazine': _long,
  'pistolMagazineEmpty': _long,
  'smgMagazine': _long,
  'smgMagazineEmpty': _long,
  'energyCell': IconView(yaw: 0.35, pitch: -0.25),
  'energyCellSpent': IconView(yaw: 0.35, pitch: -0.25),
  'speedLoader': IconView(yaw: 0.3, pitch: -0.55),
  'speedLoaderEmpty': IconView(yaw: 0.3, pitch: -0.8),
  'shellHolder': IconView(pitch: -1.2, roll: 0.2),
  'roundBox': IconView(yaw: 0.45, pitch: -0.75),
  'roundBoxOpen': IconView(yaw: 0.45, pitch: -0.7),
  'shellBox': IconView(yaw: 0.45, pitch: -0.55),
  'shellBoxOpen': IconView(yaw: 0.45, pitch: -0.65),
  'ammoTin': IconView(yaw: 0.45, pitch: -0.35),
  'ammoTinOpen': IconView(yaw: 0.45, pitch: -0.5),
  'ammoCase': IconView(yaw: 0.45, pitch: -0.35),
  'ammoCaseOpen': IconView(yaw: 0.45, pitch: -0.55),
  'ammoCrate': IconView(yaw: 0.45, pitch: -0.35),
  'ammoCrateOpen': IconView(yaw: 0.45, pitch: -0.55),
  'brassPile': IconView(yaw: 0.3, pitch: -0.8),
  'hullPile': IconView(yaw: 0.3, pitch: -0.8),
  'bulletPile': IconView(yaw: 0.3, pitch: -0.8),
  'roundPile': IconView(yaw: 0.3, pitch: -0.8),
  // Grenades and mines.
  'stickGrenade': _long,
  'smokeGrenade': IconView(yaw: 0.3, pitch: -0.2),
  'energyGrenade': _stands,
  'stepMine': IconView(yaw: 0.4, pitch: -0.85),
  'wireMine': IconView(yaw: 0.5, pitch: -0.25),
  'beamMine': IconView(yaw: 0.4, pitch: -0.8),
  // Pickups.
  'healthCanister': IconView(yaw: 0.3, pitch: -0.15),
  'healthCase': IconView(yaw: 0.45, pitch: -0.2),
  'armorHelmet': IconView(yaw: 0.6, pitch: -0.15),
  'armorPlate': IconView(yaw: 0.45, pitch: -0.15),
  'armorVest': IconView(yaw: 0.5, pitch: -0.2),
  'ammoBag': IconView(yaw: 0.4, pitch: -0.25),
  'powerRing': IconView(yaw: 0.4, pitch: -0.25),
  'powerSneaker': IconView(yaw: 0.35, pitch: -0.2),
  'powerShades': IconView(yaw: 0.5, pitch: -0.25),
  'powerMedal': IconView(yaw: 0.2, pitch: -0.95),
  'powerFlame': IconView(yaw: 0.2, pitch: -0.95),
  'medicBag': IconView(yaw: 0.45, pitch: -0.25),
  'plateCarrier': IconView(yaw: 0.5, pitch: -0.2),
  'beltCan': IconView(yaw: 0.4, pitch: -0.35),
  'adrenalineKit': IconView(yaw: 0.35, pitch: -0.45),
  'traumaPouch': IconView(yaw: 0.45, pitch: -0.2),
  'combatHelmet': IconView(yaw: 0.6, pitch: -0.2),
  'ceramicPlate': IconView(yaw: 0.45, pitch: -0.15),
  'ammoCarton': IconView(yaw: 0.45, pitch: -0.55),
  'apRounds': IconView(yaw: 0.4, pitch: -0.45),
  'camoRoll': IconView(yaw: 0.4, pitch: -0.3),
  'ballisticShield': IconView(yaw: 0.45, pitch: -0.15),
  // Food.
  'toast': _tipped,
  'toastBitten': _tipped,
};
