/// What you have with you: your monsters, and the bag. Pure Dart.
library;

import 'monsters.dart';

/// A thing in the bag, one row each.
class Item {
  const Item(
    this.name,
    this.about, {
    this.price = 0,
    this.heals = 0,
    this.ball,
  });
  final String name, about;
  final int price;

  /// Health it gives back.
  final int heals;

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
};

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

  void take(String item) {
    final now = bag[item]! - 1;
    now == 0 ? bag.remove(item) : bag[item] = now;
  }

  void rest() {
    for (final m in mine) {
      m.rest();
    }
  }
}
