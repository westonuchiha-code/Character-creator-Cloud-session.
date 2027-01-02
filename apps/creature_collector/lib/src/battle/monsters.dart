/// Every kind of monster: one row each, and one of them as it stands.
/// Pure Dart.
library;

import 'dart:math' as math;

import 'moves.dart';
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
  final Growth growth;

  /// How many of eight are girls (null: neither).
  final int? girls;

  /// The moves a teaching thing can teach it, beside those of its own types.
  final Set<String> teachable;

  /// How fond it is of you when you get it, of 255.
  final int fondAtFirst;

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
    hp: 40,
    attack: 53,
    defence: 43,
    speed: 64,
    specialAttack: 60,
    specialDefence: 50,
    learns: [
      (1, 'claw'),
      (1, 'hiss'),
      (3, 'stare'),
      (5, 'bristle'),
      (9, 'cinder'),
      (15, 'pounce'),
      (22, 'flareUp'),
    ],
    becomes: (16, 'burningPanther'),
    about: 'Its fur never quite goes out.',
  ),
  'waterCrab': Kind(
    'Water Crab',
    [.water],
    height: 7,
    weight: 5,
    hp: 45,
    attack: 49,
    defence: 63,
    speed: 44,
    specialAttack: 50,
    specialDefence: 64,
    learns: [
      (1, 'pinch'),
      (1, 'shellUp'),
      (3, 'stare'),
      (5, 'kickSilt'),
      (8, 'froth'),
      (12, 'brineJet'),
      (17, 'vise'),
      (23, 'undertow'),
    ],
    worth: 66,
    becomes: (16, 'giantCrab'),
    about: 'It has been to the bottom, and came back.',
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
      (7, 'sapSip'),
      (12, 'creeper'),
      (18, 'drowse'),
      (24, 'thornLash'),
    ],
    worth: 64,
    becomes: (16, 'thornyGiant'),
    about: 'Something under the cap is breathing.',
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
      (9, 'cinder'),
      (15, 'pounce'),
      (25, 'flareUp'),
    ],
    worth: 142,
    about: 'Nothing grows where it has slept.',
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
      (8, 'froth'),
      (12, 'brineJet'),
      (19, 'vise'),
      (26, 'undertow'),
    ],
    worth: 143,
    about: 'Boats have been tied up to it by mistake.',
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
      (7, 'sapSip'),
      (12, 'creeper'),
      (20, 'drowse'),
      (27, 'thornLash'),
    ],
    worth: 141,
    about: 'It stands so still that birds move in.',
  ),
};

/// The three to pick from. Each beats the one before it, round and round.
const partners = ['fireCat', 'waterCrab', 'poisonMushroom'];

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

  /// What you call it (null: by its kind).
  String? called;

  /// What it has with it, by its name in the bag.
  String? held;

  /// How fond it is of you, 0 to 255; from [fondEnough] on some change.
  late int _fond;
  int get fond => _fond;
  set fond(int n) => _fond = n.clamp(0, 255);
  static const fondEnough = 220;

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
    fond += fond < 100 ? 5 : (fond < 200 ? 3 : 2);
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
