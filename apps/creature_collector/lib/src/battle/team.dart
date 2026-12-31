/// What you have with you: your monsters, and the bag. Pure Dart.
library;

import 'dart:math' as math;

import 'monsters.dart';
import 'moves.dart';

/// What a medicine did.
typedef Cure = ({int by, Status? rid, String said});

/// A thing in the bag, one row each.
class Item {
  const Item(
    this.name,
    this.about, {
    this.price = 0,
    this.heals = 0,
    this.cures = const {},
    this.revives = false,
    this.restores = 0,
    this.toEach = false,
    this.ball,
  });
  final String name, about;

  /// (0: never sold.)
  final int price;

  /// Health it gives back.
  final int heals;

  /// More than any has: all of it.
  static const all = 9999;

  /// What it rids a monster of.
  final Set<Status> cures;

  /// It brings back one that is down, with half its health (and does nothing
  /// for any other).
  final bool revives;

  /// How many uses it gives back to a move, and whether to every move or to
  /// one that is picked.
  final int restores;
  final bool toEach;

  bool get medicine => heals > 0 || cures.isNotEmpty || revives || restores > 0;

  /// It is for one move, and which has to be said.
  bool get asksMove => restores > 0 && !toEach;

  static bool _short(Monster m, int i) => m.left[i] < moves[m.moveIds[i]]!.uses;

  /// Whether it would do anything for [m] (for its move [move], if that has
  /// been picked).
  bool helps(Monster m, [int? move]) {
    if (restores > 0) {
      if (move != null) return _short(m, move);
      return [for (var i = 0; i < m.left.length; i++) i]
          .any((i) => _short(m, i));
    }
    return revives
        ? !m.up
        : m.up && (heals > 0 && m.hp < m.maxHp || cures.contains(m.status));
  }

  /// Does it: how much health that gave, what it is rid of, and what is said.
  Cure treat(Monster m, [int? move]) {
    assert(helps(m, move) && asksMove == (move != null));
    if (restores > 0) {
      for (var i = 0; i < m.left.length; i++) {
        if (toEach || i == move) {
          m.left[i] = math.min(moves[m.moveIds[i]]!.uses, m.left[i] + restores);
        }
      }
      return (
        by: 0,
        rid: null,
        said: toEach
            ? "${m.name}'s moves got uses back."
            : '${moves[m.moveIds[move!]]!.name} got uses back.',
      );
    }
    final to = revives ? math.max(1, m.maxHp ~/ 2) : m.hp + heals;
    final by = math.min(m.maxHp, to) - m.hp;
    final rid = revives || cures.contains(m.status) ? m.status : null;
    m.hp += by;
    if (rid != null) m.status = null;
    return (
      by: by,
      rid: rid,
      said: revives
          ? '${m.name} is back on its feet!'
          : [
              if (by > 0) '${m.name} got $by health back.',
              if (rid != null) '${m.name} is no longer ${rid.label}.',
            ].join(' '),
    );
  }

  /// What it catches with (null: nothing).
  final Ball? ball;
}

/// The better the ball, the fewer of its numbers are too high.
enum Ball {
  basic(255, 12),
  better(200, 8),
  best(150, 12);

  const Ball(this.most, this.hold);
  final int most, hold;
}

const items = <String, Item>{
  'ball': Item(
    'Ball',
    'Catches wild monsters.',
    price: 200,
    ball: Ball.basic, //
  ),
  'betterBall': Item(
    'Better Ball',
    'Catches better than a Ball.', //
    price: 600,
    ball: Ball.better,
  ),
  'bestBall': Item(
    'Best Ball',
    'Catches better still.',
    price: 1200,
    ball: Ball.best, //
  ),
  'potion': Item(
    'Potion',
    'Gives a monster 20 health.',
    price: 300,
    heals: 20, //
  ),
  'betterPotion': Item(
    'Better Potion',
    'Gives a monster 50 health.',
    price: 700,
    heals: 50, //
  ),
  'bestPotion': Item(
    'Best Potion',
    'Gives a monster 200 health.',
    price: 1200,
    heals: 200, //
  ),
  'fullPotion': Item(
    'Full Potion',
    'Gives a monster all its health.',
    price: 2500,
    heals: Item.all, //
  ),
  'reviver': Item(
    'Reviver',
    'Brings back one that has fainted.',
    price: 1500,
    revives: true, //
  ),
  'antidote': Item(
    'Antidote',
    'Cures poison.',
    price: 100,
    cures: {Status.poisoned}, //
  ),
  'paralysisCure': Item(
    'Paralysis Cure',
    'Cures paralysis.',
    price: 200,
    cures: {Status.paralysed}, //
  ),
  'sleepCure': Item(
    'Sleep Cure',
    'Wakes a monster up.',
    price: 250,
    cures: {Status.asleep}, //
  ),
  'burnCure': Item(
    'Burn Cure',
    'Cures a burn.',
    price: 250,
    cures: {Status.burned}, //
  ),
  'freezeCure': Item(
    'Freeze Cure',
    'Thaws a monster out.',
    price: 250,
    cures: {Status.frozen}, //
  ),
  'fullCure': Item(
    'Full Cure',
    'Cures whatever ails a monster.',
    price: 600,
    cures: {
      Status.poisoned, Status.paralysed, Status.asleep, Status.burned, //
      Status.frozen,
    },
  ),
  // (Never sold, only found; none is anywhere yet.)
  'moveDrops': Item(
    'Move Drops',
    'Gives one move 10 uses back.',
    restores: 10, //
  ),
  'strongMoveDrops': Item(
    'Strong Move Drops',
    'Gives one move all its uses back.',
    restores: Item.all, //
  ),
  'moveDrink': Item(
    'Move Drink',
    'Gives every move 10 uses back.',
    restores: 10,
    toEach: true, //
  ),
  'strongMoveDrink': Item(
    'Strong Move Drink',
    'Gives every move all its uses back.',
    restores: Item.all,
    toEach: true, //
  ),
};

/// Money as it is written: '$3,000'.
String dollars(int n) => '\$${commas(n)}';
String commas(int n) =>
    '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

class Team {
  /// Six with you; more go to storage.
  static const most = 6;
  final mine = <Monster>[];
  final storage = <Monster>[];

  /// What you have to spend (as much as the old games start you with).
  int money = 3000;

  /// True: it came along. False: it went to storage.
  bool add(Monster m) {
    final room = mine.length < most;
    (room ? mine : storage).add(m);
    return room;
  }

  /// The first that can fight (null: none).
  Monster? get first => mine.where((m) => m.up).firstOrNull;

  /// Twenty kinds of things, up to 99 of each.
  static const kindsMost = 20, eachMost = 99;
  final bag = <String, int>{};

  /// False: no room.
  bool put(String item, [int n = 1]) {
    final now = bag[item] ?? 0;
    if (now + n > eachMost || now == 0 && bag.length == kindsMost) return false;
    bag[item] = now + n;
    return true;
  }

  void take(String item, [int n = 1]) {
    final now = bag[item]! - n;
    assert(now >= 0);
    now == 0 ? bag.remove(item) : bag[item] = now;
  }

  void rest() {
    for (final m in mine) {
      m.rest();
    }
  }
}
