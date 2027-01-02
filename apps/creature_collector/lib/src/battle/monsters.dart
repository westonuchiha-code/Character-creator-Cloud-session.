/// Every kind of monster: one row each, and one of them as it stands.
/// Pure Dart.
///
/// PLACEHOLDER WORDS (owner, 2027-01-02: "all the descriptions and dialogue
/// and stuff is pretty bad so we're going to have to rewrite all that"):
/// every monster's page in the journal is to be rewritten.
library;

import 'dart:math' as math;

import 'moves.dart';
import 'team.dart' show Hold, items;
import 'types.dart';

/// How quickly a kind learns.
enum Growth { quick, even, steady, slow }

/// Another way to change than by its level: [with_] a thing used on it, or by
/// being fond enough of you, by day or by night if it matters.
class Turns {
  const Turns(this.into, {this.with_, this.fond = false, this.night});
  final String into;
  final String? with_;
  final bool fond;
  final bool? night;
}

class Kind {
  const Kind(
    this.name,
    this.elements, {
    required this.height,
    required this.weight,
    required this.hp,
    required this.attack,
    required this.defence,
    required this.speed,
    required this.specialAttack,
    required this.specialDefence,
    required this.learns,
    this.about = '',
    this.catchable = 45,
    this.worth = 65,
    this.becomes,
    this.turns = const [],
    this.growth = Growth.steady,
    this.girls = 4,
    this.teachable = const {},
    this.fondAtFirst = 70,
    this.carries = const [],
  });

  /// Working names: the owner names them later.
  final String name;
  final List<Element> elements;

  /// Inches (as its model stands) and pounds (a working number).
  final int height, weight;
  String get tall => '${height ~/ 12}\'${height % 12}"';

  /// What its numbers grow from.
  final int hp, attack, defence, speed, specialAttack, specialDefence;

  /// All of them together.
  int get total =>
      hp + attack + defence + speed + specialAttack + specialDefence;

  /// At which level it learns which move, in order. (As in the old game,
  /// the strong moves of its own type come after the rival's first fight:
  /// with them at five, his would win nearly every time.)
  final List<(int, String)> learns;
  final String about;

  /// How easily it is caught, 3 to 255.
  final int catchable;

  /// What beating one teaches.
  final int worth;

  /// From which level it changes, and into what (null: it never does).
  final (int, String)? becomes;
  final List<Turns> turns;

  /// All it can become.
  Set<String> get into => {?becomes?.$2, for (final t in turns) t.into};
  final Growth growth;

  /// How many of eight are girls (null: neither).
  final int? girls;

  /// The moves a teaching thing can teach it, beside those of its own types.
  final Set<String> teachable;

  /// How fond it is of you when you get it, of 255.
  final int fondAtFirst;

  /// What a wild one may have with it, and how often, of 256.
  final List<(String, int)> carries;

  /// Whether [move] can be taught to it.
  bool canLearn(String move) =>
      teachable.contains(move) ||
      elements.contains(moves[move]!.element) ||
      moves[move]!.element == Element.normal;

  /// The four it knows at [level]: the newest.
  List<String> knows(int level) {
    final all = [
      for (final (at, id) in learns)
        if (at <= level) id,
    ];
    return all.sublist(all.length > 4 ? all.length - 4 : 0);
  }
}

/// By id. Another monster is another row.
const kinds = <String, Kind>{
  'fireCat': Kind(
    'Fire Cat',
    [.fire],
    height: 14,
    weight: 6,
    hp: 44,
    attack: 53,
    defence: 43,
    speed: 68,
    specialAttack: 64,
    specialDefence: 50,
    learns: [
      (1, 'claw'),
      (1, 'hiss'),
      (3, 'stare'),
      (5, 'bristle'),
      (6, 'cinder'),
      (10, 'rush'),
      (15, 'pounce'),
      (22, 'flareUp'),
    ],
    becomes: (16, 'burningPanther'),
    about: 'Its fur never quite goes out.',
    teachable: {'bite', 'sleepOff'},
  ),
  'waterCrab': Kind(
    'Water Crab',
    [.water],
    height: 7,
    weight: 5,
    hp: 46,
    attack: 50,
    defence: 63,
    speed: 44,
    specialAttack: 54,
    specialDefence: 64,
    learns: [
      (1, 'pinch'),
      (1, 'shellUp'),
      (3, 'stare'),
      (5, 'kickSilt'),
      (6, 'froth'),
      (9, 'mudSlap'),
      (11, 'brineJet'),
      (17, 'vise'),
      (23, 'undertow'),
    ],
    worth: 66,
    becomes: (16, 'giantCrab'),
    about: 'It has been to the bottom, and came back.',
    teachable: {'frostBeam', 'mudSlap', 'sleepOff'},
  ),
  'poisonMushroom': Kind(
    'Poison Mushroom',
    [.grass, .poison],
    height: 23,
    weight: 22,
    hp: 46,
    attack: 62,
    defence: 54,
    speed: 36,
    specialAttack: 65,
    specialDefence: 65,
    learns: [
      (1, 'thump'),
      (1, 'reek'),
      (3, 'rootDown'),
      (5, 'badSpores'),
      (6, 'sapSip'),
      (11, 'creeper'),
      (18, 'drowse'),
      (24, 'thornLash'),
    ],
    worth: 64,
    becomes: (16, 'thornyGiant'),
    about: 'Something under the cap is breathing.',
    teachable: {'sleepOff', 'warmFront'},
  ),
  // What the three become. (What they learn later, a few levels later.)
  'burningPanther': Kind(
    'Burning Panther',
    [.fire],
    height: 63,
    weight: 700,
    hp: 60,
    attack: 72,
    defence: 58,
    speed: 82,
    specialAttack: 84,
    specialDefence: 66,
    learns: [
      (1, 'claw'),
      (1, 'hiss'),
      (3, 'stare'),
      (5, 'bristle'),
      (6, 'cinder'),
      (10, 'rush'),
      (15, 'pounce'),
      (25, 'flareUp'),
    ],
    worth: 142,
    about: 'Nothing grows where it has slept.',
    teachable: {'doubleKick', 'shadeBall', 'sleepOff'},
  ),
  'giantCrab': Kind(
    'Giant Armored Crab',
    [.water],
    height: 103,
    weight: 3900,
    hp: 62,
    attack: 66,
    defence: 82,
    speed: 56,
    specialAttack: 66,
    specialDefence: 82,
    learns: [
      (1, 'pinch'),
      (1, 'shellUp'),
      (3, 'stare'),
      (5, 'kickSilt'),
      (6, 'froth'),
      (9, 'mudSlap'),
      (11, 'brineJet'),
      (19, 'vise'),
      (26, 'undertow'),
    ],
    worth: 143,
    about: 'Boats have been tied up to it by mistake.',
    teachable: {'doubleKick', 'frostBeam', 'mudSlap', 'sleepOff'},
  ),
  'thornyGiant': Kind(
    'Thorny Giant',
    [.grass, .poison],
    height: 147,
    weight: 5200,
    hp: 64,
    attack: 80,
    defence: 70,
    speed: 46,
    specialAttack: 84,
    specialDefence: 80,
    learns: [
      (1, 'thump'),
      (1, 'reek'),
      (3, 'rootDown'),
      (5, 'badSpores'),
      (6, 'sapSip'),
      (11, 'creeper'),
      (20, 'drowse'),
      (27, 'thornLash'),
    ],
    worth: 141,
    about: 'It stands so still that birds move in.',
    teachable: {'mudSlap', 'sleepOff', 'sludgeBomb', 'warmFront'},
  ),
  'hoodedRat': Kind(
    'Hooded Rat',
    [.normal],
    height: 4,
    weight: 1,
    hp: 40,
    attack: 64,
    defence: 40,
    speed: 82,
    specialAttack: 29,
    specialDefence: 40,
    learns: [
      (1, 'claw'),
      (1, 'stare'),
      (4, 'rush'),
      (7, 'bite'),
      (13, 'fangDown'),
      (19, 'headbutt'),
      (26, 'recklessRun'),
    ],
    catchable: 255,
    worth: 57,
    becomes: (20, 'plagueKing'),
    growth: .even,
    about: "It was somebody's pet, once.",
    teachable: {'bite', 'mudSlap', 'nightGrip', 'sleepOff', 'sludgeBomb'},
  ),
  'plagueKing': Kind(
    'Plague King',
    [.normal, .poison],
    height: 20,
    weight: 117,
    hp: 55,
    attack: 78,
    defence: 59,
    speed: 84,
    specialAttack: 47,
    specialDefence: 65,
    learns: [
      (1, 'rush'),
      (1, 'stare'),
      (4, 'rush'),
      (7, 'bite'),
      (13, 'fangDown'),
      (21, 'sludge'),
      (28, 'crunch'),
      (36, 'slowVenom'),
      (42, 'recklessRun'),
    ],
    catchable: 90,
    worth: 128,
    growth: .even,
    about: 'Where it goes, the others walk behind it in a line.',
    teachable: {'bite', 'doubleKick', 'mudSlap', 'nightGrip', 'sleepOff'},
  ),
  'fiddlerCrab': Kind(
    'Fiddler Crab',
    [.water],
    height: 9,
    weight: 6,
    hp: 42,
    attack: 93,
    defence: 72,
    speed: 60,
    specialAttack: 36,
    specialDefence: 48,
    learns: [
      (1, 'pinch'),
      (1, 'stare'),
      (5, 'froth'),
      (9, 'rake'),
      (13, 'brineJet'),
      (19, 'headbutt'),
      (23, 'pincerClamp'),
      (33, 'sharpClaws'),
    ],
    catchable: 225,
    worth: 68,
    becomes: (24, 'kingCrab'),
    growth: .even,
    about: 'It waves the big claw to say hello. It is not saying hello.',
    teachable: {'frostBeam', 'mudSlap', 'sleepOff'},
  ),
  'kingCrab': Kind(
    'King Crab',
    [.water],
    height: 19,
    weight: 58,
    hp: 63,
    attack: 111,
    defence: 105,
    speed: 51,
    specialAttack: 53,
    specialDefence: 61,
    learns: [
      (1, 'pinch'),
      (1, 'froth'),
      (9, 'rake'),
      (14, 'mudSlap'),
      (19, 'headbutt'),
      (27, 'pincerClamp'),
      (36, 'sharpClaws'),
      (44, 'breaker'),
    ],
    catchable: 60,
    worth: 160,
    growth: .even,
    about: 'The pier went down. It was there.',
    teachable: {'dustStorm', 'forkedBolt', 'frostBeam', 'mudSlap', 'sleepOff'},
  ),
  'hermitCrab': Kind(
    'Hermit Crab',
    [.water, .rock],
    height: 15,
    weight: 12,
    hp: 53,
    attack: 58,
    defence: 111,
    speed: 27,
    specialAttack: 48,
    specialDefence: 72,
    learns: [
      (1, 'pinch'),
      (1, 'shellUp'),
      (6, 'stoneThrow'),
      (11, 'froth'),
      (16, 'guard'),
      (22, 'rockFall'),
      (29, 'bubbleBeam'),
      (37, 'lickWounds'),
    ],
    catchable: 120,
    worth: 118,
    growth: .slow,
    about: 'Nobody has seen what was in there before it.',
    teachable: {'frostBeam', 'mudSlap', 'sleepOff'},
  ),
  'ghostCrab': Kind(
    'Ghost Crab',
    [.water, .ghost],
    height: 14,
    weight: 10,
    hp: 41,
    attack: 37,
    defence: 41,
    speed: 72,
    specialAttack: 59,
    specialDefence: 54,
    learns: [
      (1, 'coldLick'),
      (1, 'blurOut'),
      (6, 'froth'),
      (11, 'oddLight'),
      (17, 'bubbleBeam'),
      (23, 'nightGrip'),
      (31, 'shadeBall'),
      (39, 'breaker'),
    ],
    catchable: 120,
    worth: 112,
    growth: .even,
    about: 'You only ever see the tracks.',
    teachable: {'dustStorm', 'mudSlap', 'sleepOff'},
  ),
  'geodeCrab': Kind(
    'Geode Crab',
    [.rock, .steel],
    height: 12,
    weight: 10,
    hp: 47,
    attack: 65,
    defence: 107,
    speed: 28,
    specialAttack: 51,
    specialDefence: 56,
    learns: [
      (1, 'pinch'),
      (1, 'shellUp'),
      (7, 'stoneThrow'),
      (12, 'lightVeil'),
      (18, 'ironClaw'),
      (25, 'rockFall'),
      (33, 'steelEdge'),
      (41, 'elderStone'),
    ],
    catchable: 90,
    worth: 126,
    growth: .slow,
    girls: null,
    about: 'Break it open and it only has more eyes.',
    teachable: {'mudSlap', 'sleepOff'},
  ),
  'desertScorpion': Kind(
    'Desert Scorpion',
    [.ground],
    height: 21,
    weight: 28,
    hp: 43,
    attack: 72,
    defence: 57,
    speed: 57,
    specialAttack: 29,
    specialDefence: 43,
    learns: [
      (1, 'venomSting'),
      (1, 'stare'),
      (5, 'mudSlap'),
      (10, 'rake'),
      (15, 'slowVenom'),
      (20, 'burrow'),
      (27, 'slasher'),
      (35, 'tremor'),
    ],
    catchable: 190,
    worth: 80,
    becomes: (26, 'emperorScorpion'),
    about: 'Shake out your shoes.',
    teachable: {'dustStorm', 'sleepOff', 'sludgeBomb', 'warmFront'},
  ),
  'emperorScorpion': Kind(
    'Emperor Scorpion',
    [.ground, .dark],
    height: 23,
    weight: 47,
    hp: 64,
    attack: 91,
    defence: 79,
    speed: 66,
    specialAttack: 49,
    specialDefence: 57,
    learns: [
      (1, 'venomSting'),
      (1, 'mudSlap'),
      (10, 'rake'),
      (15, 'slowVenom'),
      (20, 'burrow'),
      (26, 'bite'),
      (31, 'slasher'),
      (39, 'tremor'),
      (46, 'crunch'),
    ],
    catchable: 60,
    worth: 162,
    about: 'It does not hide. It has never had to.',
    teachable: {
      'coalBreath',
      'dustStorm',
      'nightGrip',
      'sleepOff',
      'sludgeBomb',
      'warmFront',
    },
  ),
  'stoneScorpion': Kind(
    'Stone Scorpion',
    [.rock, .poison],
    height: 33,
    weight: 150,
    hp: 60,
    attack: 87,
    defence: 103,
    speed: 49,
    specialAttack: 38,
    specialDefence: 54,
    learns: [
      (1, 'venomSting'),
      (1, 'shellUp'),
      (6, 'stoneThrow'),
      (12, 'rake'),
      (18, 'dustStorm'),
      (24, 'rockFall'),
      (32, 'sludge'),
      (40, 'slasher'),
    ],
    catchable: 120,
    worth: 120,
    growth: .slow,
    about: 'Left alone for a hundred years, it is a wall.',
    teachable: {'coalBreath', 'mudSlap', 'sleepOff'},
  ),
  'stormScorpion': Kind(
    'Storm Scorpion',
    [.electric, .bug],
    height: 40,
    weight: 83,
    hp: 43,
    attack: 51,
    defence: 47,
    speed: 81,
    specialAttack: 73,
    specialDefence: 51,
    learns: [
      (1, 'venomSting'),
      (1, 'jolt'),
      (7, 'staticField'),
      (13, 'leech'),
      (19, 'liveWire'),
      (27, 'twinSting'),
      (35, 'forkedBolt'),
      (43, 'callRain'),
    ],
    catchable: 75,
    worth: 140,
    growth: .slow,
    about: 'The hair on your arms knows first.',
    teachable: {'callRain', 'mudSlap', 'sleepOff', 'swoop'},
  ),
  'crystalStinger': Kind(
    'Blue Crystal Stinger',
    [.ice],
    height: 25,
    weight: 53,
    hp: 53,
    attack: 62,
    defence: 72,
    speed: 62,
    specialAttack: 76,
    specialDefence: 67,
    learns: [
      (1, 'venomSting'),
      (1, 'coldSnap'),
      (7, 'glassWall'),
      (13, 'icyWind'),
      (20, 'slasher'),
      (28, 'frostBeam'),
      (36, 'shakeOff'),
      (44, 'whiteout'),
    ],
    catchable: 75,
    worth: 142,
    growth: .slow,
    about: 'Cold enough to keep what it catches.',
    teachable: {'forkedBolt', 'mudSlap', 'shadeBall', 'sleepOff'},
  ),
  'gardenWriter': Kind(
    'Garden Writer',
    [.bug, .grass],
    height: 34,
    weight: 224,
    hp: 47,
    attack: 65,
    defence: 59,
    speed: 73,
    specialAttack: 59,
    specialDefence: 59,
    learns: [
      (1, 'leech'),
      (1, 'stringOut'),
      (5, 'creeper'),
      (9, 'sapSip'),
      (13, 'numbDust'),
      (17, 'leafCut'),
      (24, 'deepRoots'),
      (31, 'twinSting'),
      (38, 'sunbathe'),
    ],
    catchable: 225,
    worth: 66,
    growth: .quick,
    girls: 6,
    about:
        'Something is written in every web. Nobody has finished reading one.',
    teachable: {'bite', 'dustStorm', 'mudSlap', 'sleepOff', 'sludgeBomb'},
  ),
  'cobaltTarantula': Kind(
    'Cobalt Tarantula',
    [.bug, .poison],
    height: 30,
    weight: 156,
    hp: 67,
    attack: 92,
    defence: 69,
    speed: 83,
    specialAttack: 50,
    specialDefence: 67,
    learns: [
      (1, 'venomSting'),
      (1, 'stringOut'),
      (6, 'leech'),
      (11, 'acid'),
      (17, 'furyCut'),
      (21, 'sludge'),
      (31, 'webTrap'),
      (38, 'sludgeBomb'),
      (45, 'hugeHorn'),
    ],
    catchable: 90,
    worth: 124,
    growth: .even,
    girls: 6,
    about: 'So blue that you want to pick it up.',
    teachable: {'bite', 'nightGrip', 'sleepOff'},
  ),
  'pondStrider': Kind(
    'Pond Strider',
    [.bug, .water],
    height: 77,
    weight: 1015,
    hp: 50,
    attack: 57,
    defence: 50,
    speed: 101,
    specialAttack: 71,
    specialDefence: 59,
    learns: [
      (1, 'froth'),
      (1, 'quicken'),
      (6, 'leech'),
      (10, 'brineJet'),
      (14, 'stringOut'),
      (18, 'bubbleBeam'),
      (25, 'furyCut'),
      (33, 'callRain'),
      (40, 'breaker'),
    ],
    catchable: 190,
    worth: 78,
    growth: .quick,
    about: 'It is not standing on the water. The water is holding it.',
    teachable: {'bite', 'doubleKick', 'frostBeam', 'sleepOff', 'swoop'},
  ),
  'bandedGhost': Kind(
    'Banded Ghost',
    [.bug, .ghost],
    height: 22,
    weight: 98,
    hp: 53,
    attack: 59,
    defence: 53,
    speed: 106,
    specialAttack: 89,
    specialDefence: 77,
    learns: [
      (1, 'coldLick'),
      (1, 'stringOut'),
      (7, 'leech'),
      (13, 'oddLight'),
      (19, 'nightGrip'),
      (26, 'webTrap'),
      (34, 'shadeBall'),
      (42, 'standIn'),
    ],
    catchable: 90,
    worth: 122,
    growth: .even,
    girls: 6,
    about: 'Its web is in the corner you just looked at.',
    teachable: {'bite', 'sleepOff'},
  ),
  'caveCrusher': Kind(
    'Cave Crusher',
    [.bug, .rock],
    height: 21,
    weight: 89,
    hp: 66,
    attack: 90,
    defence: 85,
    speed: 33,
    specialAttack: 33,
    specialDefence: 47,
    learns: [
      (1, 'thump'),
      (1, 'stare'),
      (6, 'stoneThrow'),
      (13, 'furyCut'),
      (20, 'rollOn'),
      (28, 'rockFall'),
      (37, 'hugeHorn'),
    ],
    catchable: 75,
    worth: 132,
    growth: .slow,
    about: 'Deep down it hears you put your foot on the grass.',
    teachable: {'bite', 'mudSlap', 'sleepOff'},
  ),
  'tabbyKitten': Kind(
    'Tabby Kitten',
    [.normal],
    height: 7,
    weight: 2,
    hp: 48,
    attack: 55,
    defence: 44,
    speed: 80,
    specialAttack: 46,
    specialDefence: 46,
    learns: [
      (1, 'claw'),
      (1, 'hiss'),
      (5, 'makeEyes'),
      (9, 'bite'),
      (14, 'pounce'),
      (20, 'devotion'),
      (27, 'slasher'),
      (34, 'lullaby'),
    ],
    catchable: 200,
    worth: 60,
    becomes: (22, 'alleyBoss'),
    turns: [Turns('blackCat', fond: true, night: true)],
    growth: .quick,
    about: 'It follows you home and looks at something behind you.',
    teachable: {'bite', 'nightGrip', 'sleepOff', 'swoop'},
  ),
  'alleyBoss': Kind(
    'Alley Boss',
    [.normal, .dark],
    height: 18,
    weight: 12,
    hp: 62,
    attack: 80,
    defence: 60,
    speed: 77,
    specialAttack: 53,
    specialDefence: 53,
    learns: [
      (1, 'claw'),
      (1, 'hiss'),
      (9, 'bite'),
      (14, 'rake'),
      (23, 'swagger'),
      (29, 'slasher'),
      (37, 'crunch'),
      (45, 'forbid'),
    ],
    catchable: 75,
    worth: 144,
    growth: .quick,
    about: 'Every cat in the town pays it in fish.',
    teachable: {'doubleKick', 'nightGrip', 'sleepOff'},
  ),
  'blackCat': Kind(
    'Black Cat',
    [.dark],
    height: 14,
    weight: 7,
    hp: 54,
    attack: 56,
    defence: 54,
    speed: 90,
    specialAttack: 76,
    specialDefence: 67,
    learns: [
      (1, 'claw'),
      (1, 'hiss'),
      (8, 'oddLight'),
      (14, 'blindside'),
      (20, 'bite'),
      (26, 'sleepEye'),
      (31, 'crunch'),
      (39, 'shadeBall'),
    ],
    catchable: 45,
    worth: 156,
    growth: .quick,
    about: 'It crossed the road before there was a road.',
    teachable: {
      'coalBreath',
      'doubleKick',
      'nightGrip',
      'shadeBall',
      'sleepOff',
      'swoop',
    },
  ),
  'templeCat': Kind(
    'Temple Cat',
    [.psychic],
    height: 14,
    weight: 6,
    hp: 44,
    attack: 36,
    defence: 40,
    speed: 73,
    specialAttack: 77,
    specialDefence: 61,
    learns: [
      (1, 'stare'),
      (1, 'muddle'),
      (7, 'sleepEye'),
      (14, 'calmDown'),
      (20, 'strangeBeam'),
      (28, 'lightVeil'),
      (35, 'mindPress'),
      (43, 'sleepOff'),
    ],
    catchable: 75,
    worth: 146,
    growth: .even,
    about: 'It has been waiting for you. It will not say how long.',
    teachable: {
      'doubleKick',
      'forkedBolt',
      'frostBeam',
      'nightGrip',
      'shadeBall',
      'sleepOff',
      'swoop',
      'warmFront',
    },
  ),
  'emberProwler': Kind(
    'Ember Prowler',
    [.fire, .dark],
    height: 42,
    weight: 175,
    hp: 46,
    attack: 54,
    defence: 44,
    speed: 73,
    specialAttack: 65,
    specialDefence: 47,
    learns: [
      (1, 'claw'),
      (1, 'cinder'),
      (7, 'hiss'),
      (13, 'bite'),
      (19, 'firePaw'),
      (26, 'quicken'),
      (33, 'crunch'),
      (41, 'coalBreath'),
    ],
    catchable: 75,
    worth: 146,
    growth: .even,
    about: 'It sleeps in chimneys. The smoke goes around it.',
    teachable: {'doubleKick', 'shadeBall', 'sleepOff'},
  ),
  'scruffyTerrier': Kind(
    'Scruffy Terrier',
    [.normal],
    height: 14,
    weight: 4,
    hp: 49,
    attack: 64,
    defence: 46,
    speed: 68,
    specialAttack: 38,
    specialDefence: 49,
    learns: [
      (1, 'thump'),
      (1, 'hiss'),
      (5, 'rush'),
      (9, 'mudSlap'),
      (14, 'bite'),
      (20, 'headbutt'),
      (27, 'devotion'),
      (34, 'recklessRun'),
    ],
    catchable: 200,
    worth: 62,
    turns: [
      Turns('lightningHound', with_: 'battery'),
      Turns('snowFoxDog', with_: 'frozenPint'),
      Turns('woollyDog', with_: 'seaShell'),
      Turns('whiteBulldog', fond: true),
    ],
    growth: .even,
    about: 'It has buried something in every yard in town.',
    teachable: {'bite', 'doubleKick', 'dustStorm', 'mudSlap', 'sleepOff'},
  ),
  'whiteBulldog': Kind(
    'White Bulldog',
    [.fighting],
    height: 24,
    weight: 42,
    hp: 68,
    attack: 84,
    defence: 68,
    speed: 41,
    specialAttack: 33,
    specialDefence: 69,
    learns: [
      (1, 'thump'),
      (1, 'stare'),
      (9, 'doubleKick'),
      (14, 'bite'),
      (20, 'hurl'),
      (26, 'bodyDrop'),
      (33, 'swagger'),
      (41, 'crossChop'),
    ],
    catchable: 45,
    worth: 165,
    growth: .even,
    about: 'Once it holds on, you wait for it to change its mind.',
    teachable: {'bite', 'coalBreath', 'dustStorm', 'mudSlap', 'sleepOff'},
  ),
  'lightningHound': Kind(
    'Lightning Hound',
    [.electric],
    height: 39,
    weight: 63,
    hp: 53,
    attack: 56,
    defence: 51,
    speed: 98,
    specialAttack: 82,
    specialDefence: 64,
    learns: [
      (1, 'jolt'),
      (1, 'rush'),
      (9, 'staticField'),
      (16, 'doubleKick'),
      (22, 'liveWire'),
      (29, 'quicken'),
      (36, 'forkedBolt'),
      (44, 'skyBolt'),
    ],
    catchable: 45,
    worth: 168,
    growth: .even,
    about: 'Count after you see it. That is how far away it was.',
    teachable: {
      'bite',
      'callRain',
      'coalBreath',
      'doubleKick',
      'mudSlap',
      'sleepOff',
    },
  ),
  'snowFoxDog': Kind(
    'Snow Fox Dog',
    [.ice],
    height: 25,
    weight: 22,
    hp: 58,
    attack: 55,
    defence: 58,
    speed: 87,
    specialAttack: 83,
    specialDefence: 77,
    learns: [
      (1, 'coldSnap'),
      (1, 'rush'),
      (9, 'howlAway'),
      (16, 'icyWind'),
      (22, 'bite'),
      (29, 'lullaby'),
      (36, 'frostBeam'),
      (44, 'whiteout'),
    ],
    catchable: 45,
    worth: 167,
    growth: .even,
    about: 'The snow where it slept does not melt.',
    teachable: {'bite', 'callRain', 'doubleKick', 'forkedBolt', 'sleepOff'},
  ),
  'woollyDog': Kind(
    'Woolly Water Dog',
    [.water],
    height: 28,
    weight: 35,
    hp: 86,
    attack: 59,
    defence: 56,
    speed: 55,
    specialAttack: 73,
    specialDefence: 75,
    learns: [
      (1, 'froth'),
      (1, 'rush'),
      (9, 'shakeOff'),
      (16, 'bubbleBeam'),
      (22, 'bite'),
      (29, 'callRain'),
      (36, 'breaker'),
      (44, 'chime'),
    ],
    catchable: 45,
    worth: 166,
    growth: .even,
    about: 'It is always wet, and it never rained.',
    teachable: {'bite', 'doubleKick', 'frostBeam', 'mudSlap', 'sleepOff'},
  ),
  'meatCube': Kind(
    'Meat Cube',
    [.normal],
    height: 34,
    weight: 240,
    hp: 74,
    attack: 58,
    defence: 48,
    speed: 26,
    specialAttack: 42,
    specialDefence: 48,
    learns: [
      (1, 'thump'),
      (1, 'hiss'),
      (5, 'lickWounds'),
      (8, 'rush'),
      (12, 'wrapUp'),
      (15, 'headbutt'),
      (21, 'bodyDrop'),
      (28, 'standIn'),
    ],
    catchable: 190,
    worth: 64,
    becomes: (24, 'mouthCube'),
    turns: [Turns('brainCube', with_: 'oldBook')],
    girls: null,
    about: 'Nobody knows what animal. It is still warm.',
    teachable: {'bite', 'coalBreath', 'mudSlap', 'sleepOff', 'sludgeBomb'},
  ),
  'brainCube': Kind(
    'Brain Cube',
    [.psychic],
    height: 26,
    weight: 72,
    hp: 65,
    attack: 35,
    defence: 52,
    speed: 43,
    specialAttack: 95,
    specialDefence: 82,
    learns: [
      (1, 'muddle'),
      (1, 'stare'),
      (10, 'wrapUp'),
      (18, 'sleepEye'),
      (25, 'strangeBeam'),
      (32, 'glassWall'),
      (39, 'mindPress'),
      (46, 'sleepOff'),
    ],
    catchable: 45,
    worth: 164,
    girls: null,
    about: 'It has been thinking about you.',
    teachable: {
      'forkedBolt',
      'frostBeam',
      'nightGrip',
      'shadeBall',
      'sleepOff',
    },
  ),
  'mouthCube': Kind(
    'Mouth Cube',
    [.normal, .dark],
    height: 41,
    weight: 267,
    hp: 96,
    attack: 96,
    defence: 66,
    speed: 50,
    specialAttack: 66,
    specialDefence: 61,
    learns: [
      (1, 'thump'),
      (1, 'lickWounds'),
      (10, 'wrapUp'),
      (15, 'leech'),
      (24, 'bite'),
      (30, 'shriek'),
      (37, 'crunch'),
      (45, 'recklessRun'),
    ],
    catchable: 60,
    worth: 160,
    girls: null,
    about: 'It learned one thing, and it was how to open.',
    teachable: {
      'coalBreath',
      'nightGrip',
      'shadeBall',
      'sleepOff',
      'sludgeBomb',
    },
  ),
  'toxicPuddle': Kind(
    'Toxic Puddle',
    [.poison],
    height: 8,
    weight: 83,
    hp: 72,
    attack: 61,
    defence: 72,
    speed: 39,
    specialAttack: 78,
    specialDefence: 72,
    learns: [
      (1, 'acid'),
      (1, 'badSpores'),
      (7, 'mudSlap'),
      (13, 'wrapUp'),
      (19, 'sludge'),
      (26, 'blurOut'),
      (33, 'slowVenom'),
      (41, 'sludgeBomb'),
    ],
    catchable: 160,
    worth: 96,
    growth: .even,
    girls: null,
    about: 'It was in the cellar before the house was.',
    teachable: {'callRain', 'frostBeam', 'mudSlap', 'shadeBall', 'sleepOff'},
  ),
  'iceCube': Kind(
    'Ice Cube',
    [.ice],
    height: 14,
    weight: 8,
    hp: 62,
    attack: 57,
    defence: 91,
    speed: 40,
    specialAttack: 79,
    specialDefence: 74,
    learns: [
      (1, 'thump'),
      (1, 'coldSnap'),
      (7, 'shellUp'),
      (13, 'icyWind'),
      (20, 'glassWall'),
      (27, 'rollOn'),
      (34, 'frostBeam'),
    ],
    catchable: 160,
    worth: 98,
    growth: .even,
    girls: null,
    about: 'There is something in the middle. It moves when it thaws.',
    teachable: {'callRain', 'sleepOff'},
  ),
  'butterflyFairy': Kind(
    'Butterfly Fairy',
    [.bug, .flying],
    height: 12,
    weight: 1,
    hp: 51,
    attack: 40,
    defence: 47,
    speed: 100,
    specialAttack: 85,
    specialDefence: 70,
    learns: [
      (1, 'gust'),
      (1, 'sweetKiss'),
      (7, 'leech'),
      (13, 'numbDust'),
      (17, 'strangeBeam'),
      (24, 'airCut'),
      (31, 'drowse'),
      (39, 'lightVeil'),
    ],
    catchable: 150,
    worth: 92,
    growth: .quick,
    girls: 8,
    about: 'She will grant a wish. Do not make it out loud.',
    teachable: {'doubleKick', 'forkedBolt', 'sleepOff', 'warmFront'},
  ),
  'rootFairy': Kind(
    'Root Fairy',
    [.grass],
    height: 13,
    weight: 3,
    hp: 65,
    attack: 49,
    defence: 70,
    speed: 49,
    specialAttack: 81,
    specialDefence: 81,
    learns: [
      (1, 'creeper'),
      (1, 'rootDown'),
      (7, 'seedIn'),
      (13, 'sapSip'),
      (19, 'leafCut'),
      (26, 'deepRoots'),
      (34, 'moonbathe'),
      (42, 'sunLance'),
    ],
    catchable: 120,
    worth: 110,
    growth: .even,
    girls: 8,
    about: 'Pull, and she pulls back.',
    teachable: {'doubleKick', 'sleepOff', 'swoop', 'warmFront'},
  ),
  'rottenFairy': Kind(
    'Rotten Fairy',
    [.poison, .ghost],
    height: 12,
    weight: 2,
    hp: 62,
    attack: 54,
    defence: 62,
    speed: 59,
    specialAttack: 91,
    specialDefence: 75,
    learns: [
      (1, 'reek'),
      (1, 'coldLick'),
      (8, 'oddLight'),
      (14, 'acid'),
      (20, 'nightGrip'),
      (27, 'sludge'),
      (35, 'shadeBall'),
      (43, 'makeEyes'),
    ],
    catchable: 90,
    worth: 124,
    growth: .even,
    girls: 8,
    about: 'She was lovely. She tells everyone.',
    teachable: {'callRain', 'sleepOff', 'swoop'},
  ),
  'coalFairy': Kind(
    'Coal Fairy',
    [.fire],
    height: 17,
    weight: 7,
    hp: 49,
    attack: 57,
    defence: 53,
    speed: 66,
    specialAttack: 75,
    specialDefence: 53,
    learns: [
      (1, 'cinder'),
      (1, 'blurOut'),
      (8, 'rush'),
      (15, 'firePaw'),
      (22, 'ringOfFire'),
      (30, 'coalBreath'),
      (38, 'warmFront'),
      (46, 'firestorm'),
    ],
    catchable: 90,
    worth: 134,
    growth: .even,
    girls: 8,
    about: 'She lives in the stove, and only comes out when it is cold.',
    teachable: {'doubleKick', 'forkedBolt', 'shadeBall', 'sleepOff', 'swoop'},
  ),
  'lanternFairy': Kind(
    'Lantern Fairy',
    [.electric, .psychic],
    height: 11,
    weight: 1,
    hp: 39,
    attack: 31,
    defence: 39,
    speed: 72,
    specialAttack: 71,
    specialDefence: 61,
    learns: [
      (1, 'jolt'),
      (1, 'oddLight'),
      (8, 'muddle'),
      (15, 'staticField'),
      (22, 'lightVeil'),
      (29, 'strangeBeam'),
      (37, 'forkedBolt'),
      (45, 'moonbathe'),
    ],
    catchable: 75,
    worth: 142,
    growth: .slow,
    girls: 8,
    about: 'Every year somebody follows her into the marsh.',
    teachable: {
      'callRain',
      'nightGrip',
      'shadeBall',
      'sleepOff',
      'swoop',
      'warmFront',
    },
  ),
};

/// The three to pick from. Each beats the one before it, round and round.
const partners = ['fireCat', 'waterCrab', 'poisonMushroom'];

/// The three and what they become.
const ownKinds = [
  ...partners, 'burningPanther', 'giantCrab', 'thornyGiant', //
];

/// The one that beats [partner]: what the rival takes.
String beats(String partner) =>
    partners[(partners.indexOf(partner) + 1) % partners.length];

/// One monster: its level, its numbers and how it is now.
class Monster {
  /// [spark]: what it was born with, the same for every number; [born]: each
  /// its own (four times 0 to 15: attack, defense, speed, special).
  Monster(
    this._kindId,
    this._level, {
    List<String>? knows,
    int spark = 8,
    int? born,
    this.held,
  }) : born = born ?? spark * 0x1111,
       moveIds = [...(knows ?? kinds[_kindId]!.knows(_level))] {
    left = [for (final m in moveIds) moves[m]!.uses];
    learnt = learntAt(_level, kind.growth);
    fond = kind.fondAtFirst;
    _count();
    hp = maxHp;
  }

  String _kindId;
  String get kindId => _kindId;
  int _level;
  int get level => _level;

  /// What it was born with.
  final int born;
  int _spark(Stat? of) => switch (of) {
    Stat.attack => born >> 12 & 15,
    Stat.defence => born >> 8 & 15,
    Stat.speed => born >> 4 & 15,
    null =>
      (born >> 12 & 1) << 3 |
          (born >> 8 & 1) << 2 |
          (born >> 4 & 1) << 1 |
          (born & 1),
    _ => born & 15,
  };

  /// A girl, a boy, or neither.
  bool? get girl => switch (kind.girls) {
    null => null,
    0 => false,
    8 => true,
    final n => _spark(Stat.attack) < n * 2,
  };

  /// One in 8,192 is born in another color.
  bool get rare => born & 0xFFF == 0xAAA && (born >> 12 & 2) != 0;

  /// What it is to look at, for whoever draws it: its kind, and for a
  /// rare one that with a `*` after it.
  String get looks => looksAs(kindId);

  /// [kind] as this one would look as it (what it becomes is rare too).
  String looksAs(String kind) => rare ? '$kind*' : kind;

  /// What you call it (null: by its kind).
  String? called;

  /// What it has with it, by its name in the bag.
  String? held;

  /// How fond it is of you, 0 to 255; from [fondEnough] on some change.
  late int _fond;
  int get fond => _fond;
  set fond(int n) => _fond = n.clamp(0, 255);
  static const fondEnough = 220;

  /// Fonder of you by [by] (half as much again with the right thing).
  void warms(int by) => fond += _holds(Hold.soothes) ? (by * 3 + 1) ~/ 2 : by;

  bool _holds(Hold h) => items[held]?.holds?.what == h;

  /// Nothing it has keeps it as it is.
  bool get mayChange => !_holds(Hold.stays);

  /// What it knows, four at most.
  static const movesMost = 4;
  final List<String> moveIds;

  /// How often each move can still be used.
  late final List<int> left;
  late int hp;
  Status? status;

  /// How many more goes it sleeps through.
  int sleeps = 0;

  Kind get kind => kinds[kindId]!;
  String get name => called ?? kind.name;
  bool get up => hp > 0;

  /// All it has learnt from its fights, and what those it beat were like.
  /// (One for both special numbers, as in the old games.)
  late int learnt;
  final trained = {
    for (final s in const [
      Stat.attack, Stat.defence, Stat.speed, Stat.specialAttack, null, //
    ])
      s: 0,
  };

  static const levelMost = 100;

  /// How much it has to have learnt to be at level [n].
  static int learntAt(int n, [Growth how = Growth.steady]) => switch (how) {
    Growth.quick => 4 * n * n * n ~/ 5,
    Growth.even => n * n * n,
    Growth.steady => math.max(
      0,
      6 * n * n * n ~/ 5 - 15 * n * n + 100 * n - 140,
    ),
    Growth.slow => 5 * n * n * n ~/ 4,
  };

  /// Its numbers, worked out as it comes to its level.
  late int maxHp, attack, defence, speed, specialAttack, specialDefence;
  List<int> get numbers => [
    maxHp, attack, defence, speed, specialAttack, specialDefence, //
  ];

  int _grown(int from, Stat? of) =>
      ((from + _spark(of)) * 2 +
          math.min(255, math.sqrt(trained[of]!).ceil()) ~/ 4) *
      level ~/
      100;

  void _count() {
    maxHp = _grown(kind.hp, null) + level + 10;
    attack = _grown(kind.attack, Stat.attack) + 5;
    defence = _grown(kind.defence, Stat.defence) + 5;
    speed = _grown(kind.speed, Stat.speed) + 5;
    specialAttack = _grown(kind.specialAttack, Stat.specialAttack) + 5;
    specialDefence = _grown(kind.specialDefence, Stat.specialAttack) + 5;
  }

  /// What a change of its numbers does to the health it has.
  void _recount() {
    final was = maxHp;
    _count();
    if (up) hp += maxHp - was;
  }

  /// Its share of beating a [k]: [by] learnt, and its numbers grow with it.
  void learn(int by, Kind k, {int among = 1}) {
    learnt = math.min(learntAt(levelMost, kind.growth), learnt + by);
    for (final (s, n) in [
      (null, k.hp),
      (Stat.attack, k.attack),
      (Stat.defence, k.defence),
      (Stat.speed, k.speed),
      (Stat.specialAttack, k.specialAttack),
    ]) {
      trained[s] = math.min(65535, trained[s]! + n ~/ among);
    }
  }

  /// One level up, if it has learnt enough. False: not yet.
  bool rise() {
    if (level == levelMost || learnt < learntAt(level + 1, kind.growth)) {
      return false;
    }
    _level++;
    warms(fond < 100 ? 5 : (fond < 200 ? 3 : 2));
    _recount();
    return true;
  }

  /// What it comes to know at the level it is at.
  List<String> get news => [
    for (final (at, id) in kind.learns)
      if (at == level && !moveIds.contains(id)) id,
  ];

  /// Learns [move], in place of [at] if it knows four.
  void take(String move, [int? at]) {
    if (at == null) {
      assert(moveIds.length < movesMost);
      moveIds.add(move);
      left.add(moves[move]!.uses);
    } else {
      moveIds[at] = move;
      left[at] = moves[move]!.uses;
    }
  }

  /// What it is about to become (null: nothing). [night]: whether it is, where
  /// that matters.
  String? get next => nextAt();
  String? nextAt({bool? night}) {
    if (!mayChange) return null;
    if (kind.becomes case (final at, final to) when level >= at) return to;
    for (final t in kind.turns) {
      if (t.fond &&
          fond >= fondEnough &&
          (t.night == null || t.night == night)) {
        return t.into;
      }
    }
    return null;
  }

  /// What [item], used on it, makes of it (null: nothing).
  String? turnedBy(String item) =>
      kind.turns.where((t) => t.with_ == item).firstOrNull?.into;

  void change([String? to]) {
    _kindId = to ?? next!;
    _recount();
  }

  void rest() {
    hp = maxHp;
    status = null;
    sleeps = 0;
    for (final (i, m) in moveIds.indexed) {
      left[i] = moves[m]!.uses;
    }
  }
}
