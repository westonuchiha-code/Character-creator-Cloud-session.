/// Every move there is: one row each. Pure data.
library;

import 'types.dart';

/// What lasts after a move.
enum Status {
  poisoned('poisoned'),
  burned('burned'),
  paralysed('paralyzed'),
  asleep('asleep'),
  frozen('frozen');

  const Status(this.label);
  final String label;
}

enum Stat {
  attack('attack'),
  defence('defense'),
  speed('speed'),
  special('special'),
  accuracy('accuracy'),
  dodging('dodging');

  const Stat(this.label);
  final String label;
}

/// A step up or down of a number, for the one hit or for the user.
class Shift {
  const Shift(this.stat, this.by, {this.own = false, this.chance = 100});
  final Stat stat;
  final int by;
  final bool own;
  final int chance;
}

/// A status it may leave on the one hit.
class Leaves {
  const Leaves(this.status, [this.chance = 100]);
  final Status status;
  final int chance;
}

class Move {
  const Move(
    this.name,
    this.element,
    this.uses, {
    this.power = 0,
    this.accuracy = 100,
    this.shift,
    this.leaves,
    this.drains = 0,
    this.recoil = 0,
    this.first = false,
    this.sharp = false,
    this.about = '',
  });

  final String name;
  final Element element;

  /// How often it can be used before a rest.
  final int uses;

  /// 0: it does not hurt.
  final int power;

  /// Out of 100 (null: it never misses).
  final int? accuracy;
  final Shift? shift;
  final Leaves? leaves;

  /// How much of the hurt the user gets back, or takes itself.
  final double drains, recoil;

  /// Goes before the others, whatever the speed.
  final bool first;

  /// More often a critical hit.
  final bool sharp;
  final String about;
}

/// By id. Another move is another row.
const moves = <String, Move>{
  'claw': Move('Claw', .normal, 35, power: 40, about: 'Rakes with its claws.'),
  'pinch': Move('Pinch', .normal, 35, power: 40, about: 'Snaps a pincer shut.'),
  'thump': Move(
    'Thump',
    .normal,
    35,
    power: 40,
    about: 'Throws its whole weight.',
  ),
  'hiss': Move(
    'Hiss',
    .normal,
    40,
    shift: Shift(.attack, -1),
    about: 'Frightens the other: lowers its attack.',
  ),
  'stare': Move(
    'Stare',
    .normal,
    30,
    shift: Shift(.defence, -1),
    about: 'Will not look away: lowers its defense.',
  ),
  'bristle': Move(
    'Bristle',
    .normal,
    30,
    accuracy: null,
    shift: Shift(.attack, 1, own: true),
    about: 'Every hair on end: raises its own attack.',
  ),
  'kickSilt': Move(
    'Kick Silt',
    .normal,
    15,
    shift: Shift(.accuracy, -1),
    about: 'Silt in the eyes: the other misses more.',
  ),
  'reek': Move(
    'Reek',
    .normal,
    40,
    shift: Shift(.attack, -1),
    about: 'A smell like a wet cellar: lowers its attack.',
  ),
  'rootDown': Move(
    'Root Down',
    .grass,
    30,
    accuracy: null,
    shift: Shift(.defence, 1, own: true),
    about: 'Holds on to the ground: raises its own defense.',
  ),
  'cinder': Move(
    'Cinder',
    .fire,
    25,
    power: 40,
    leaves: Leaves(.burned, 10),
    about: 'Spits embers. May burn.',
  ),
  'shellUp': Move(
    'Shell Up',
    .water,
    40,
    accuracy: null,
    shift: Shift(.defence, 1, own: true),
    about: 'Tucks itself in: raises its own defense.',
  ),
  'brineJet': Move(
    'Brine Jet',
    .water,
    25,
    power: 40,
    about: 'A hard jet of cold salt water.',
  ),
  'froth': Move(
    'Froth',
    .water,
    30,
    power: 20,
    shift: Shift(.speed, -1, chance: 33),
    about: 'Clinging foam. May slow it down.',
  ),
  'creeper': Move(
    'Creeper',
    .grass,
    25,
    power: 40,
    about: 'Whips with a thorny creeper.',
  ),
  'sapSip': Move(
    'Sap Sip',
    .grass,
    20,
    power: 20,
    drains: 0.5,
    about: 'Drinks from the other: heals by half the hurt.',
  ),
  'badSpores': Move(
    'Bad Spores',
    .poison,
    35,
    accuracy: 75,
    leaves: Leaves(.poisoned),
    about: 'A cloud of spores. Poisons.',
  ),
  'pounce': Move(
    'Pounce',
    .normal,
    20,
    power: 60,
    about: 'Comes down with everything it has.',
  ),
  'flareUp': Move(
    'Flare Up',
    .fire,
    15,
    power: 70,
    leaves: Leaves(.burned, 10),
    about: 'All of its fur at once. May burn.',
  ),
  'vise': Move(
    'Vise',
    .normal,
    20,
    power: 60,
    about: 'Closes, and does not open again soon.',
  ),
  'undertow': Move(
    'Undertow',
    .water,
    15,
    power: 70,
    about: 'Drags the other off its feet.',
  ),
  'drowse': Move(
    'Drowse',
    .grass,
    15,
    accuracy: 75,
    leaves: Leaves(.asleep),
    about: 'Heavy, sweet dust. Puts the other to sleep.',
  ),
  'thornLash': Move(
    'Thorn Lash',
    .grass,
    15,
    power: 70,
    about: 'A whole hedge of thorns, swung.',
  ),
};

/// What is left when every move is used up.
const flail = Move('Flail', .normal, 1, power: 50, recoil: 0.5);
