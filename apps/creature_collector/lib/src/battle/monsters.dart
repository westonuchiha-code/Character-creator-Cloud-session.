/// Every kind of monster: one row each, and one of them as it stands.
/// Pure Dart.
library;

import 'moves.dart';
import 'types.dart';

class Kind {
  const Kind(
    this.name,
    this.elements, {
    required this.hp,
    required this.attack,
    required this.defence,
    required this.speed,
    required this.special,
    required this.learns,
    this.about = '',
    this.catchable = 45,
  });

  /// Working names: the owner names them later.
  final String name;
  final List<Element> elements;

  /// What its numbers grow from.
  final int hp, attack, defence, speed, special;

  /// At which level it learns which move, in order. (As in the old game,
  /// the strong moves of its own type come after the rival's first fight:
  /// with them at five, his would win nearly every time.)
  final List<(int, String)> learns;
  final String about;

  /// How easily it is caught, 3 to 255.
  final int catchable;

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
    hp: 40,
    attack: 53,
    defence: 43,
    speed: 64,
    special: 52,
    learns: [
      (1, 'claw'),
      (1, 'hiss'),
      (3, 'stare'),
      (5, 'bristle'),
      (9, 'cinder'),
    ],
    about: 'Its fur never quite goes out.',
  ),
  'waterCrab': Kind(
    'Water Crab',
    [.water],
    hp: 45,
    attack: 49,
    defence: 63,
    speed: 44,
    special: 51,
    learns: [
      (1, 'pinch'),
      (1, 'shellUp'),
      (3, 'stare'),
      (5, 'kickSilt'),
      (8, 'froth'),
      (12, 'brineJet'),
    ],
    about: 'It has been to the bottom, and came back.',
  ),
  'poisonMushroom': Kind(
    'Poison Mushroom',
    [.grass, .poison],
    hp: 46,
    attack: 62,
    defence: 54,
    speed: 36,
    special: 60,
    learns: [
      (1, 'thump'),
      (1, 'reek'),
      (3, 'rootDown'),
      (5, 'badSpores'),
      (7, 'sapSip'),
      (12, 'creeper'),
    ],
    about: 'Something under the cap is breathing.',
  ),
};

/// The three to pick from. Each beats the one before it, round and round.
const partners = ['fireCat', 'waterCrab', 'poisonMushroom'];

/// The one that beats [partner]: what the rival takes.
String beats(String partner) =>
    partners[(partners.indexOf(partner) + 1) % partners.length];

/// One monster: its level, its numbers and how it is now.
class Monster {
  Monster(this.kindId, this.level, {List<String>? knows, this.spark = 8})
    : moveIds = [...(knows ?? kinds[kindId]!.knows(level))] {
    left = [for (final m in moveIds) moves[m]!.uses];
    hp = maxHp;
  }

  final String kindId;
  final int level;

  /// What it was born with, 0 to 15 (added to all it grows from).
  final int spark;
  final List<String> moveIds;

  /// How often each move can still be used.
  late final List<int> left;
  late int hp;
  Status? status;

  Kind get kind => kinds[kindId]!;
  String get name => kind.name;
  bool get up => hp > 0;

  int _grown(int from) => (from + spark) * 2 * level ~/ 100;
  int get maxHp => _grown(kind.hp) + level + 10;
  int get attack => _grown(kind.attack) + 5;
  int get defence => _grown(kind.defence) + 5;
  int get speed => _grown(kind.speed) + 5;
  int get special => _grown(kind.special) + 5;

  void rest() {
    hp = maxHp;
    status = null;
    for (final (i, m) in moveIds.indexed) {
      left[i] = moves[m]!.uses;
    }
  }
}
