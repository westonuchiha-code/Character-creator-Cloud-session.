/// Late for class: the time till the bell, and the grade for getting to
/// the door. Knows nothing of the place. Pure Dart.
library;

enum Grade {
  a('A'),
  b('B'),
  c('C'),
  d('D'),
  detention('Detention');

  const Grade(this.name);
  final String name;
}

class BellRun {
  /// From the first step to the bell; after it the door stays open this
  /// long, for a D.
  static const long = 120.0, doorShuts = 30.0;

  /// A coin is worth this many seconds left on the clock.
  static const perCoin = 2;

  /// The points an A and a B take.
  static const forA = 115, forB = 75;

  /// To the bell; less than nothing after it.
  double left = long;
  bool going = false, over = false;

  /// Whether she got to the door, and with how many coins.
  bool arrived = false;
  int coins = 0;

  bool get late => left <= 0;
  bool get last10 => left <= 10;

  int get points => (left > 0 ? left.floor() : 0) + coins * perCoin;

  Grade get grade => !arrived
      ? Grade.detention
      : late
      ? Grade.d
      : points >= forA
      ? Grade.a
      : points >= forB
      ? Grade.b
      : Grade.c;

  void start() => going = true;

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

  /// "1:05"; after the bell "+0:12".
  String get shown {
    final s = late ? (-left).floor() : left.ceil();
    return '${late ? '+' : ''}${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')}';
  }
}
