/// The run to school: the clock, her health, the toast. Pure Dart.
library;

import 'bell_run.dart' show Grade;

class StreetRun {
  /// From her door to the bell, and how long after it she may still come.
  static const long = 75.0, doorShuts = 30.0;

  /// What the toast is worth, still in her mouth at the end; a coin.
  static const forToast = 20, perCoin = 1;

  /// The points an A and a B take.
  static const forA = 75, forB = 50;

  double left = long;
  bool going = false, over = false, arrived = false;
  int coins = 0;

  /// Out of 100. The first knock costs the toast too.
  int health = 100;
  int hits = 0;
  bool get toast => hits == 0;
  bool get beaten => health <= 0;
  bool get late => left <= 0;
  bool get last10 => left <= 10;

  int get points =>
      (left > 0 ? left.floor() : 0) +
      coins * perCoin +
      (health / 10).round() +
      (toast ? forToast : 0);

  Grade get grade => !arrived
      ? Grade.detention
      : late
      ? Grade.d
      : points >= forA
      ? Grade.a
      : points >= forB
      ? Grade.b
      : Grade.c;

  /// Knocked down: [cost] of her health.
  void knocked(int cost) {
    if (over) return;
    hits++;
    health = health > cost ? health - cost : 0;
  }

  /// [dt] on. [tell]: `beep` for each of the last ten seconds, `bell`,
  /// `shut` when it is too late for good.
  void advance(double dt, void Function(String what) tell) {
    if (!going || over) return;
    final was = left;
    left -= dt;
    if (was > 0 && left <= 0) {
      tell('bell');
    } else if (left > 0 && was.floor() <= 10 && was.floor() != left.floor()) {
      tell('beep');
    }
    if (left <= -doorShuts) {
      over = true;
      tell('shut');
    }
  }

  void arrive(int coins) {
    if (over) return;
    this.coins = coins;
    arrived = over = true;
  }

  String get shown {
    final s = late ? (-left).floor() : left.ceil();
    return '${late ? '+' : ''}${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')}';
  }
}
