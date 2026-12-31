/// The game's own clock: set once to the time the player says, it runs
/// on with the real time from then, the game open or not.
library;

import 'dart:math' as math;

class GameClock {
  /// [ahead]: how far the game's time is from the device's (what a save
  /// keeps).
  GameClock({DateTime Function()? now, this.ahead = Duration.zero})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  Duration ahead;

  DateTime get time => _now().add(ahead);
  int get minuteOfDay => time.hour * 60 + time.minute;

  /// Sets the time of day, today.
  void set(int hour, int minute) {
    final n = _now();
    ahead = DateTime(n.year, n.month, n.day, hour, minute).difference(n);
  }

  /// '7:05 in the morning', as a person says it.
  String get said => say(time.hour, time.minute);

  static String say(int hour, int minute) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h:${minute.toString().padLeft(2, '0')} ${partOf(hour)}';
  }

  static String partOf(int hour) => switch (hour) {
    >= 4 && < 12 => 'in the morning',
    >= 12 && < 18 => 'in the afternoon',
    >= 18 && < 22 => 'in the evening',
    _ => 'at night',
  };

  /// How the clock's hands stand, in turns from twelve.
  (double hour, double minute) get hands {
    final t = time;
    final m = (t.minute + t.second / 60) / 60;
    return ((t.hour % 12 + m) / 12, m);
  }

  /// How much daylight there is, 0 (night) to 1 (day): up from five to
  /// eight, going from five to eight in the evening.
  double get daylight => daylightAt(minuteOfDay / 60);

  static double daylightAt(double hour) {
    double ease(double t) {
      final x = t.clamp(0.0, 1.0);
      return x * x * (3 - 2 * x);
    }

    return math.min(ease((hour - 5) / 3), ease((20 - hour) / 3));
  }
}
