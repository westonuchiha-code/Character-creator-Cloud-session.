/// The time of day in a big world: a clock, and which two of the
/// world's times it stands between ([DayBlend]). Pure Dart; the drawing
/// mixes the two times' colours by it (`scene/world`).
library;

import '../../exports/world_files.dart';

/// Where the clock stands between two of the world's times.
class DayBlend {
  const DayBlend(this.from, this.to, this.fromKey, this.toKey, this.t);

  /// The time behind and the time ahead (the same when the world has
  /// only one), and how far from one to the other (0..1).
  final DayLook? from, to;
  final double t;

  /// Their files' keys in a tile's `times` (`dusk`, `dawn.lightsoff`).
  final String fromKey, toKey;

  /// Lamps, lights and lit windows are on: as in the file of the time
  /// behind, so they switch at the hour the data gives a time whose
  /// lights differ.
  bool get lightsOn =>
      !fromKey.endsWith(lightsOffSuffix) &&
      (from?.lightsOn ?? false) &&
      // (A dusk standing in for the dawn: off as the day comes, as the
      // dawn's go.)
      !(from!.standsIn && !(to?.lightsOn ?? false));

  /// Mixes a colour of the two times (ARGB).
  int colour(int Function(DayLook) of, int otherwise) {
    final a = from, b = to;
    if (a == null || b == null) return otherwise;
    final ca = of(a), cb = of(b);
    int part(int shift) {
      final x = (ca >> shift) & 255, y = (cb >> shift) & 255;
      return (x + (y - x) * t).round().clamp(0, 255) << shift;
    }

    return 0xFF000000 | part(16) | part(8) | part(0);
  }

  /// What to multiply an added thing's colours by now (a car, a person:
  /// EXPORTS.md, Light on added things).
  int get onThings => colour((l) => l.onThings, 0xFFFFFFFF);
}

class DayClock {
  /// [looks]: the world's times ([WorldMap.hours]); [base]: the time
  /// the tiles' own files are at.
  DayClock(
    List<DayLook> looks, {
    required this.base,
    double? hour,
    this.hoursPerSecond = defaultHoursPerSecond,
  }) : looks = [...looks]..sort((a, b) => a.hour.compareTo(b.hour)) {
    this.hour =
        hour ?? this.looks.where((l) => l.name == base).firstOrNull?.hour ?? 12;
  }

  /// A whole day in 24 minutes.
  static const defaultHoursPerSecond = 1 / 60;

  final List<DayLook> looks;
  final String base;

  /// Game hours a real second (0: the clock stands still).
  double hoursPerSecond;

  double _hour = 12;

  /// The hour, 0..24.
  double get hour => _hour;
  set hour(double h) => _hour = (h % 24 + 24) % 24;

  void advance(double seconds) => hour = _hour + seconds * hoursPerSecond;

  /// Which two times the clock is between.
  DayBlend get blend {
    final n = looks.length;
    if (n == 0) return DayBlend(null, null, base, base, 0);
    if (n == 1) {
      return DayBlend(looks[0], looks[0], looks[0].name, looks[0].name, 0);
    }
    // The last time at or before the hour (the day goes round).
    var i = n - 1;
    for (var k = 0; k < n; k++) {
      if (looks[k].hour <= _hour) i = k;
    }
    final a = looks[i], b = looks[(i + 1) % n];
    final span = ((b.hour - a.hour) % 24 + 24) % 24;
    final gone = ((_hour - a.hour) % 24 + 24) % 24;
    // A time whose lights come both ways: lit as the time before it on
    // the way in, as the time after it on the way out, so the lamps
    // switch exactly at its hour.
    final fromKey = a.lightsEitherWay && !b.lightsOn
        ? '${a.name}$lightsOffSuffix'
        : a.name;
    final toKey = b.lightsEitherWay && !a.lightsOn
        ? '${b.name}$lightsOffSuffix'
        : b.name;
    return DayBlend(
      a,
      b,
      fromKey,
      toKey,
      span <= 0 ? 0 : (gone / span).clamp(0.0, 1.0),
    );
  }
}
