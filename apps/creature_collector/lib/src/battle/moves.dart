/// Every move there is: one row each. Pure data.
///
/// PLACEHOLDER WORDS (owner, 2027-01-02: "all the descriptions and dialogue
/// and stuff is pretty bad so we're going to have to rewrite all that"):
/// every move's `about` is to be rewritten.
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
  specialAttack('special attack'),
  specialDefence('special defense'),
  accuracy('accuracy'),
  dodging('dodging');

  const Stat(this.label);
  final String label;
}

/// What hangs over the whole fight for five turns.
enum Weather { sun, rain, sand }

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

/// What a move does that is neither hurt, nor a number, nor a status.
enum Odd {
  /// Muddles the other: it may hit itself.
  confuses,

  /// Takes a little from the other after every turn, and gives it you.
  seeds,

  /// Half its health back; more or less of it by the weather.
  heals,
  healsBySun,

  /// Asleep for two turns, and whole again.
  sleepsItOff,

  /// Nothing gets through this turn; less likely to work twice running.
  guards,

  /// Five turns of half the hurt: from hits, from special moves.
  wall,
  veil,

  sun,
  rain,
  sand,

  /// Critical hits more often from now on.
  aims,

  /// Every number of both back to where it was.
  clears,

  /// Ends a wild fight, or brings out another of the other Warden's.
  sendsOff,

  /// The other has to go on with its last move; cannot use it.
  again,
  forbids,

  /// The other, if it is a girl to your boy or the other way round, may not
  /// have the heart.
  charms,

  /// A quarter of its health for a double that takes the hits.
  double,

  /// Thorns on the ground: whoever comes out is hurt.
  thorns,

  /// The other cannot leave.
  pins,

  /// Rids all of yours of what ails them.
  cures,

  /// Half its health for all the attack there is.
  allIn,
}

class Move {
  const Move(
    this.name,
    this.element,
    this.uses, {
    this.power = 0,
    this.accuracy = 100,
    this.shift,
    this.also,
    this.leaves,
    this.drains = 0,
    this.recoil = 0,
    this.first = false,
    this.last = false,
    this.sharp = false,
    this.hits,
    this.confuses = 0,
    this.startles = 0,
    this.charges,
    this.hides = false,
    this.rests = false,
    this.binds = false,
    this.badly = false,
    this.raw,
    this.byLevel = false,
    this.halves = false,
    this.spares = false,
    this.crashes = false,
    this.grows = false,
    this.rages = false,
    this.byFriendship = false,
    this.odd,
    this.about = '',
  });

  final String name;
  final Element element;

  /// How often it can be used before a rest.
  final int uses;

  /// 0: it does not hurt (or not by its power: [raw], [byLevel], [halves]).
  final int power;

  /// Out of 100 (null: it never misses).
  final int? accuracy;
  final Shift? shift, also;
  final Leaves? leaves;

  /// How much of the hurt the user gets back, or takes itself.
  final double drains, recoil;

  /// Goes before the others, or after them, whatever the speed.
  final bool first, last;

  /// More often a critical hit.
  final bool sharp;

  /// From how many to how many hits in a row (null: one).
  final (int, int)? hits;

  /// How often, out of 100, it muddles the other, or makes it lose its go.
  final int confuses, startles;

  /// It gets ready first and hits the turn after: what is said of it then.
  /// [hides]: nothing reaches it meanwhile.
  final String? charges;
  final bool hides;

  /// It has to rest the turn after.
  final bool rests;

  /// Holds on for two to five turns, hurting: the other cannot leave.
  final bool binds;

  /// The poison gets worse every turn.
  final bool badly;

  /// So much, whatever the numbers; as much as its level; half of what is
  /// left.
  final int? raw;
  final bool byLevel, halves;

  /// Leaves the other at least one.
  final bool spares;

  /// It hurts itself if it misses.
  final bool crashes;

  /// Five turns on end, twice as hard each time it hits.
  final bool grows;

  /// Two or three turns on end, and then it is muddled itself.
  final bool rages;

  /// The fonder it is of you, the harder.
  final bool byFriendship;
  final Odd? odd;
  final String about;

  /// It is meant to hurt.
  bool get strikes =>
      power > 0 || raw != null || byLevel || halves || byFriendship;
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
    'Sick Dust',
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
    'Lash',
    .grass,
    15,
    power: 70,
    about: 'A whole hedge of thorns, swung.',
  ),
  // normal
  'rush': Move(
    'Rush',
    .normal,
    30,
    power: 40,
    first: true,
    about: 'Is there before you look: goes first.',
  ),
  'rake': Move(
    'Rake',
    .normal,
    15,
    power: 18,
    accuracy: 85,
    hits: (2, 5),
    about: 'Two to five quick rakes.',
  ),
  'headbutt': Move(
    'Headbutt',
    .normal,
    15,
    power: 70,
    startles: 30,
    about: 'Head first. May startle.',
  ),
  'bodyDrop': Move(
    'Body Drop',
    .normal,
    15,
    power: 85,
    leaves: Leaves(.paralysed, 30),
    about: 'Lands on the other, and lies there. May paralyze.',
  ),
  'recklessRun': Move(
    'Wild Run',
    .normal,
    15,
    power: 120,
    recoil: 0.25,
    about: 'Does not brake. Hurts itself too.',
  ),
  'slasher': Move(
    'Slasher',
    .normal,
    20,
    power: 70,
    sharp: true,
    about: 'Goes for the soft places: often a critical hit.',
  ),
  'devotion': Move(
    'Devotion',
    .normal,
    20,
    byFriendship: true,
    about: 'The fonder it is of you, the harder it hits.',
  ),
  'holdBack': Move(
    'Hold Back',
    .normal,
    40,
    power: 40,
    spares: true,
    about: 'Never takes the last of its health.',
  ),
  'fangDown': Move(
    'Fang Down',
    .normal,
    10,
    halves: true,
    accuracy: 90,
    about: 'Takes half of whatever is left.',
  ),
  'overload': Move(
    'Overload',
    .normal,
    5,
    power: 150,
    accuracy: 90,
    rests: true,
    about: 'All it has at once. Has to rest after.',
  ),
  'swagger': Move(
    'Strut',
    .normal,
    15,
    accuracy: 90,
    shift: Shift(.attack, 2),
    odd: .confuses,
    about: 'Makes the other furious: it hits harder, and wilder.',
  ),
  'shriek': Move(
    'Shriek',
    .normal,
    40,
    accuracy: 85,
    shift: Shift(.defence, -2),
    about: 'Goes right through you: lowers defense a lot.',
  ),
  'quicken': Move(
    'Quicken',
    .normal,
    30,
    accuracy: null,
    shift: Shift(.speed, 2, own: true),
    about: 'Shakes off all its weight: much faster.',
  ),
  'sharpClaws': Move(
    'Whet',
    .normal,
    30,
    accuracy: null,
    shift: Shift(.attack, 2, own: true),
    about: 'Works on its claws: much stronger.',
  ),
  'blurOut': Move(
    'Blur',
    .normal,
    15,
    accuracy: null,
    shift: Shift(.dodging, 1, own: true),
    about: 'Hard to make out: harder to hit.',
  ),
  'guard': Move(
    'Brace',
    .normal,
    10,
    accuracy: null,
    odd: .guards,
    first: true,
    about: 'Nothing gets through this turn. Seldom works twice running.',
  ),
  'lickWounds': Move(
    'Self Lick',
    .normal,
    10,
    accuracy: null,
    odd: .heals,
    about: 'Gets half its health back.',
  ),
  'howlAway': Move(
    'Howl',
    .normal,
    20,
    last: true,
    odd: .sendsOff,
    about: 'Drives the other off.',
  ),
  'again': Move(
    'Once More',
    .normal,
    5,
    odd: .again,
    about: 'The other has to do that again, and again.',
  ),
  'forbid': Move(
    'Hush',
    .normal,
    20,
    accuracy: 55,
    odd: .forbids,
    about: 'The other forgets how its last move went.',
  ),
  'makeEyes': Move(
    'Big Eyes',
    .normal,
    15,
    odd: .charms,
    about: 'If it is a girl to your boy, or the other way round, it may not have the heart.',
  ),
  'standIn': Move(
    'Stand-In',
    .normal,
    10,
    accuracy: null,
    odd: .double,
    about: 'Gives some of its health for a double that takes the hits.',
  ),
  'stareDown': Move(
    'Long Look',
    .normal,
    5,
    odd: .pins,
    about: 'The other cannot leave.',
  ),
  'takeAim': Move(
    'Take Aim',
    .normal,
    30,
    accuracy: null,
    odd: .aims,
    about: 'Looks long and hard: more critical hits.',
  ),
  'chime': Move(
    'Chime',
    .normal,
    5,
    accuracy: null,
    odd: .cures,
    about: 'A clear sound. Cures your whole team.',
  ),
  'drumBelly': Move(
    'Drum',
    .normal,
    10,
    accuracy: null,
    odd: .allIn,
    about: 'Half its health, for all the strength there is.',
  ),
  'wrapUp': Move(
    'Wrap Up',
    .normal,
    20,
    power: 15,
    accuracy: 85,
    binds: true,
    about: 'Holds on and squeezes, two to five turns.',
  ),
  'lullaby': Move(
    'Lullaby',
    .normal,
    15,
    accuracy: 55,
    leaves: Leaves(.asleep),
    about: 'Something your mother never sang. Puts to sleep.',
  ),
  // fire
  'coalBreath': Move(
    'Coal Puff',
    .fire,
    15,
    power: 95,
    leaves: Leaves(.burned, 10),
    about: 'A long breath out of the stove. May burn.',
  ),
  'firestorm': Move(
    'Firestorm',
    .fire,
    5,
    power: 120,
    accuracy: 85,
    leaves: Leaves(.burned, 10),
    about: 'The whole sky of it. May burn.',
  ),
  'firePaw': Move(
    'Fire Paw',
    .fire,
    15,
    power: 75,
    leaves: Leaves(.burned, 10),
    about: 'One paw, red hot. May burn.',
  ),
  'ringOfFire': Move(
    'Fire Ring',
    .fire,
    15,
    power: 15,
    accuracy: 70,
    binds: true,
    about: 'Shuts the other in, two to five turns.',
  ),
  'warmFront': Move(
    'Hot Day',
    .fire,
    5,
    accuracy: null,
    odd: .sun,
    about: 'Five turns of hard sun: fire is stronger, water weaker.',
  ),
  // water
  'bubbleBeam': Move(
    'Bubbles',
    .water,
    20,
    power: 65,
    shift: Shift(.speed, -1, chance: 10),
    about: 'More bubbles than you can count. May slow it down.',
  ),
  'breaker': Move(
    'Breaker',
    .water,
    15,
    power: 95,
    about: 'A wave where there was no sea.',
  ),
  'deluge': Move(
    'Deluge',
    .water,
    5,
    power: 120,
    accuracy: 80,
    about: 'All of it, straight at you.',
  ),
  'pincerClamp': Move(
    'Big Clamp',
    .water,
    10,
    power: 90,
    accuracy: 85,
    sharp: true,
    about: 'The big claw, shut. Often a critical hit.',
  ),
  'maelstrom': Move(
    'Maelstrom',
    .water,
    15,
    power: 15,
    accuracy: 70,
    binds: true,
    about: 'Round and round, two to five turns.',
  ),
  'callRain': Move(
    'Call Rain',
    .water,
    5,
    accuracy: null,
    odd: .rain,
    about: 'Five turns of rain: water is stronger, fire weaker.',
  ),
  // electric
  'jolt': Move(
    'Jolt',
    .electric,
    30,
    power: 40,
    leaves: Leaves(.paralysed, 10),
    about: 'A spark off its fur. May paralyze.',
  ),
  'staticField': Move(
    'Static',
    .electric,
    20,
    leaves: Leaves(.paralysed),
    about: 'The air goes stiff. Paralyzes.',
  ),
  'liveWire': Move(
    'Live Wire',
    .electric,
    20,
    power: 65,
    leaves: Leaves(.paralysed, 30),
    about: 'Runs at you, humming. May paralyze.',
  ),
  'forkedBolt': Move(
    'Forked',
    .electric,
    15,
    power: 95,
    leaves: Leaves(.paralysed, 10),
    about: 'Two ways to be hit by it. May paralyze.',
  ),
  'skyBolt': Move(
    'Sky Bolt',
    .electric,
    10,
    power: 120,
    accuracy: 70,
    leaves: Leaves(.paralysed, 30),
    about: 'From a long way up. May paralyze.',
  ),
  // grass
  'leafCut': Move(
    'Leaf Cut',
    .grass,
    25,
    power: 55,
    accuracy: 95,
    sharp: true,
    about: 'Thin, and sharper than paper. Often a critical hit.',
  ),
  'deepRoots': Move(
    'Roots',
    .grass,
    10,
    power: 60,
    drains: 0.5,
    about: 'Drinks deep: heals by half the hurt.',
  ),
  'sunLance': Move(
    'Sun Lance',
    .grass,
    10,
    power: 120,
    charges: 'took in the light!',
    about: 'Takes in the light, and then lets go.',
  ),
  'seedIn': Move(
    'Seed In',
    .grass,
    10,
    accuracy: 90,
    odd: .seeds,
    about: 'Something takes root in the other, and feeds you.',
  ),
  'numbDust': Move(
    'Numb Dust',
    .grass,
    30,
    accuracy: 75,
    leaves: Leaves(.paralysed),
    about: 'Gets into the joints. Paralyzes.',
  ),
  'sunbathe': Move(
    'Sunbathe',
    .grass,
    5,
    accuracy: null,
    odd: .healsBySun,
    about: 'Gets health back, more in the sun.',
  ),
  // ice
  'coldSnap': Move(
    'Cold Snap',
    .ice,
    25,
    power: 40,
    leaves: Leaves(.frozen, 10),
    about: 'The pond, all at once. May freeze.',
  ),
  'icyWind': Move(
    'Draft',
    .ice,
    15,
    power: 55,
    accuracy: 95,
    shift: Shift(.speed, -1),
    about: 'Somebody left a door open. Slows it down.',
  ),
  'frostBeam': Move(
    'Cold Beam',
    .ice,
    10,
    power: 95,
    leaves: Leaves(.frozen, 10),
    about: 'Blue, and very straight. May freeze.',
  ),
  'whiteout': Move(
    'Whiteout',
    .ice,
    5,
    power: 120,
    accuracy: 70,
    leaves: Leaves(.frozen, 10),
    about: 'No up, no down. May freeze.',
  ),
  // fighting
  'doubleKick': Move(
    'Two Kicks',
    .fighting,
    30,
    power: 30,
    hits: (2, 2),
    about: 'One, and then the other.',
  ),
  'hurl': Move(
    'Hurl',
    .fighting,
    20,
    byLevel: true,
    about: 'Hurts by its level.',
  ),
  'crossChop': Move(
    'Big Chop',
    .fighting,
    5,
    power: 100,
    accuracy: 80,
    sharp: true,
    about: 'Both at once. Often a critical hit.',
  ),
  'highKick': Move(
    'High Kick',
    .fighting,
    20,
    power: 85,
    accuracy: 90,
    crashes: true,
    about: 'A long way down if it misses.',
  ),
  // poison
  'venomSting': Move(
    'Bad Sting',
    .poison,
    35,
    power: 15,
    leaves: Leaves(.poisoned, 30),
    about: 'A small prick. May poison.',
  ),
  'sludge': Move(
    'Sludge',
    .poison,
    20,
    power: 65,
    leaves: Leaves(.poisoned, 30),
    about: 'It was in there a long time. May poison.',
  ),
  'sludgeBomb': Move(
    'Bile Bomb',
    .poison,
    10,
    power: 90,
    leaves: Leaves(.poisoned, 30),
    about: 'All of it, thrown. May poison.',
  ),
  'slowVenom': Move(
    'Slow Bite',
    .poison,
    10,
    accuracy: 85,
    leaves: Leaves(.poisoned),
    badly: true,
    about: 'Poison that gets worse every turn.',
  ),
  'acid': Move(
    'Acid',
    .poison,
    30,
    power: 40,
    shift: Shift(.defence, -1, chance: 10),
    about: 'Eats at it. May lower defense.',
  ),
  // ground
  'mudSlap': Move(
    'Mud Slap',
    .ground,
    10,
    power: 20,
    shift: Shift(.accuracy, -1),
    about: 'Mud, right in the eyes: it misses more.',
  ),
  'burrow': Move(
    'Burrow',
    .ground,
    10,
    power: 60,
    charges: 'dug itself in!',
    hides: true,
    about: 'Down one turn, up under you the next.',
  ),
  'tremor': Move(
    'Tremor',
    .ground,
    10,
    power: 100,
    about: 'The whole street feels it.',
  ),
  // flying
  'peck': Move(
    'Peck',
    .flying,
    35,
    power: 35,
    about: 'Two sharp teeth and a flutter.',
  ),
  'gust': Move('Gust', .flying, 35, power: 40, about: 'Beats up a wind.'),
  'wingHit': Move(
    'Wing Hit',
    .flying,
    35,
    power: 60,
    about: 'Spreads them wide, and turns.',
  ),
  'airCut': Move(
    'Air Cut',
    .flying,
    20,
    power: 60,
    accuracy: null,
    about: 'You do not see it go by. Never misses.',
  ),
  'swoop': Move(
    'Swoop',
    .flying,
    15,
    power: 70,
    accuracy: 95,
    charges: 'flew up out of sight!',
    hides: true,
    about: 'Up one turn, down on you the next.',
  ),
  // psychic
  'muddle': Move(
    'Muddle',
    .psychic,
    25,
    power: 50,
    confuses: 10,
    about: 'A hum behind your eyes. May confuse.',
  ),
  'mindPress': Move(
    'Headache',
    .psychic,
    10,
    power: 90,
    shift: Shift(.specialDefence, -1, chance: 10),
    about: 'Leans on your thoughts. May lower special defense.',
  ),
  'strangeBeam': Move(
    'Odd Beam',
    .psychic,
    20,
    power: 65,
    confuses: 10,
    about: 'A color there is no word for. May confuse.',
  ),
  'sleepEye': Move(
    'Sleep Eye',
    .psychic,
    20,
    accuracy: 60,
    leaves: Leaves(.asleep),
    about: 'Look here. Puts to sleep.',
  ),
  'sleepOff': Move(
    'Sleep Off',
    .psychic,
    10,
    accuracy: null,
    odd: .sleepsItOff,
    about: 'Sleeps two turns, and is whole again.',
  ),
  'glassWall': Move(
    'Glass',
    .psychic,
    20,
    accuracy: null,
    odd: .wall,
    about: 'Five turns of half the hurt from plain hits.',
  ),
  'lightVeil': Move(
    'Light Veil',
    .psychic,
    30,
    accuracy: null,
    odd: .veil,
    about: 'Five turns of half the hurt from special moves.',
  ),
  'calmDown': Move(
    'Settle',
    .psychic,
    20,
    accuracy: null,
    shift: Shift(.specialDefence, 2, own: true),
    about: 'Goes very quiet inside: much higher special defense.',
  ),
  'nimble': Move(
    'Fast Feet',
    .psychic,
    30,
    accuracy: null,
    shift: Shift(.speed, 2, own: true),
    about: 'Hardly touches the ground: much faster.',
  ),
  // bug
  'stringOut': Move(
    'Thread',
    .bug,
    40,
    accuracy: 95,
    shift: Shift(.speed, -1),
    about: 'Thread round the legs: slows it down.',
  ),
  'leech': Move(
    'Leech',
    .bug,
    15,
    power: 20,
    drains: 0.5,
    about: 'Holds on and drinks: heals by half the hurt.',
  ),
  'furyCut': Move(
    'Fury Cut',
    .bug,
    20,
    power: 20,
    accuracy: 95,
    grows: true,
    about: 'Cuts again and again, twice as hard each time.',
  ),
  'twinSting': Move(
    'Twin Sting',
    .bug,
    20,
    power: 30,
    hits: (2, 2),
    leaves: Leaves(.poisoned, 20),
    about: 'Two stings. May poison.',
  ),
  'hugeHorn': Move(
    'Huge Horn',
    .bug,
    10,
    power: 100,
    accuracy: 85,
    about: 'Lifts a cart with it.',
  ),
  'webTrap': Move(
    'Web Trap',
    .bug,
    10,
    accuracy: null,
    odd: .pins,
    about: 'Thread on every way out: the other cannot leave.',
  ),
  // rock
  'stoneThrow': Move(
    'Rock Toss',
    .rock,
    15,
    power: 50,
    accuracy: 90,
    about: 'Whatever lies about.',
  ),
  'rockFall': Move(
    'Rock Fall',
    .rock,
    10,
    power: 75,
    accuracy: 90,
    startles: 30,
    about: 'A good part of a wall. May startle.',
  ),
  'rollOn': Move(
    'Roll On',
    .rock,
    20,
    power: 30,
    accuracy: 90,
    grows: true,
    about: 'Five turns of rolling, harder each time.',
  ),
  'elderStone': Move(
    'Old Stone',
    .rock,
    5,
    power: 60,
    shift: Shift(.attack, 1, own: true, chance: 10),
    also: Shift(.defence, 1, own: true, chance: 10),
    about: 'It remembers being a mountain. May raise its numbers.',
  ),
  'dustStorm': Move(
    'Dust Wind',
    .rock,
    10,
    accuracy: null,
    odd: .sand,
    about:
        'Five turns of flying grit that hurts all but rock, ground and steel.',
  ),
  // ghost
  'coldLick': Move(
    'Cold Lick',
    .ghost,
    30,
    power: 20,
    leaves: Leaves(.paralysed, 30),
    about: 'A tongue from nowhere. May paralyze.',
  ),
  'nightGrip': Move(
    'Cold Grip',
    .ghost,
    15,
    byLevel: true,
    about: 'A bad dream with hands. Hurts by its level.',
  ),
  'shadeBall': Move(
    'Dark Ball',
    .ghost,
    15,
    power: 80,
    shift: Shift(.specialDefence, -1, chance: 20),
    about: 'A hole, thrown. May lower special defense.',
  ),
  'oddLight': Move(
    'Odd Light',
    .ghost,
    10,
    odd: .confuses,
    about: 'Follow it. Confuses.',
  ),
  // dragon
  'oldBreath': Move(
    'Old Breath',
    .dragon,
    20,
    power: 60,
    leaves: Leaves(.paralysed, 30),
    about: 'Older than the hills. May paralyze.',
  ),
  'oldRage': Move(
    'Old Rage',
    .dragon,
    15,
    power: 90,
    rages: true,
    about: 'Two or three turns on end, and then it is confused.',
  ),
  // dark
  'bite': Move(
    'Bite',
    .dark,
    25,
    power: 60,
    startles: 30,
    about: 'Teeth, out of nowhere. May startle.',
  ),
  'crunch': Move(
    'Crunch',
    .dark,
    15,
    power: 80,
    shift: Shift(.specialDefence, -1, chance: 20),
    about: 'Right through. May lower special defense.',
  ),
  'blindside': Move(
    'Blindside',
    .dark,
    20,
    power: 60,
    accuracy: null,
    about: 'Looks sorry, and is not. Never misses.',
  ),
  // steel
  'ironTail': Move(
    'Iron Tail',
    .steel,
    15,
    power: 100,
    accuracy: 75,
    shift: Shift(.defence, -1, chance: 30),
    about: 'A tail like a gate. May lower defense.',
  ),
  'steelEdge': Move(
    'Iron Edge',
    .steel,
    25,
    power: 70,
    accuracy: 90,
    shift: Shift(.defence, 1, own: true, chance: 10),
    about: "The plate's edge. May raise its own defense.",
  ),
  'ironClaw': Move(
    'Iron Claw',
    .steel,
    35,
    power: 50,
    accuracy: 95,
    shift: Shift(.attack, 1, own: true, chance: 10),
    about: 'Claws that ring. May raise its own attack.',
  ),
  // (More.)
  'sweetKiss': Move(
    'Wet Kiss',
    .normal,
    10,
    accuracy: 75,
    odd: .confuses,
    about: 'So sweet that it confuses.',
  ),
  'moonbathe': Move(
    'Moon Dip',
    .normal,
    5,
    accuracy: null,
    odd: .healsBySun,
    about: 'Gets health back, more in clear weather.',
  ),
  'thornField': Move(
    'Thorns',
    .ground,
    20,
    accuracy: null,
    odd: .thorns,
    about: 'Thorns on their side: whoever comes out is hurt.',
  ),
  'shakeOff': Move(
    'Clear Air',
    .ice,
    30,
    accuracy: null,
    odd: .clears,
    about: 'Every number back to where it was.',
  ),
};

/// What is left when every move is used up.
const flail = Move('Flail', .normal, 1, power: 50, recoil: 0.25);
