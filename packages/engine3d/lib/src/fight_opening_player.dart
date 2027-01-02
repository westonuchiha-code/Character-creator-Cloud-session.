/// Plays the fight openings (vfx_kit's `fight_openings.json`): from the
/// decoded file alone it says, at each moment, which frame of which sheet
/// to draw over the screen, what the picture underneath does, and whether
/// the game shows its fight picture yet. It draws nothing itself.
library;

import 'dart:math' as math;

/// One moment of an opening.
class FightOpeningNow {
  const FightOpeningNow({
    required this.frame,
    required this.swapped,
    required this.done,
    required this.shakeX,
    required this.shakeY,
    required this.zoom,
    required this.flash,
    required this.flashColour,
    required this.tint,
    required this.tintColour,
  });

  /// The sheet's frame to draw over everything (-1: none, it is over).
  final int frame;

  /// Whether the fight picture is to be shown under it (else the walking
  /// one still).
  final bool swapped;

  /// Whether the opening is over.
  final bool done;

  /// How far to move the picture underneath, in screen heights.
  final double shakeX, shakeY;

  /// How big to draw the picture underneath, about its middle.
  final double zoom;

  /// How much of [flashColour] (0xRRGGBB) to lay over the picture
  /// underneath, under the sheet (0..1).
  final double flash;
  final int flashColour;

  /// How far to multiply the picture underneath towards [tintColour]
  /// (0xRRGGBB), 0..1.
  final double tint;
  final int tintColour;

  /// What to multiply the picture's red, green and blue by.
  (double, double, double) get multiply {
    double of(int shift) =>
        1 - tint * (1 - ((tintColour >> shift) & 255) / 255);
    return (of(16), of(8), of(0));
  }
}

/// One opening of the file.
class FightOpeningPlayer {
  FightOpeningPlayer(this.json)
    : _sheet = json['sheet'] as Map<String, Object?>,
      _picture = (json['picture'] as Map<String, Object?>?) ?? const {};

  final Map<String, Object?> json;
  final Map<String, Object?> _sheet, _picture;

  String get name => json['name'] as String;

  /// How long it is, and when the pictures are swapped (seconds).
  double get seconds => (json['seconds'] as num).toDouble();
  double get swapAt => (json['swapAt'] as num).toDouble();

  /// The sheet's file, beside the JSON.
  String get image => _sheet['image'] as String;
  int get frameWidth => _sheet['frameWidth'] as int;
  int get frameHeight => _sheet['frameHeight'] as int;
  int get frameCount => _sheet['frameCount'] as int;
  int get columns => _sheet['columns'] as int;
  double get fps => (_sheet['fps'] as num).toDouble();

  /// Whether its pixels are kept square and sharp.
  bool get nearest => _sheet['filter'] == 'nearest';

  /// What it suits: `foes`, `times`, `places`.
  List<String> suits(String what) => [
    ...?((json['suits'] as Map<String, Object?>?)?[what] as List<Object?>?)
        ?.cast<String>(),
  ];

  double _track(String name, double t, double none) {
    final keys = _picture[name] as List<Object?>?;
    if (keys == null || keys.isEmpty) return none;
    List<num> key(int i) => (keys[i] as List<Object?>).cast<num>();
    if (t <= key(0)[0]) return key(0)[1].toDouble();
    for (var i = 1; i < keys.length; i++) {
      final k1 = key(i);
      if (t <= k1[0]) {
        final k0 = key(i - 1);
        if (k1[0] <= k0[0]) return k1[1].toDouble();
        return k0[1] + (k1[1] - k0[1]) * (t - k0[0]) / (k1[0] - k0[0]);
      }
    }
    return key(keys.length - 1)[1].toDouble();
  }

  int _colour(String name) {
    final s = _picture[name] as String?;
    return s == null ? 0xFFFFFF : int.parse(s.substring(1), radix: 16);
  }

  /// The opening [t] seconds after the fight began.
  FightOpeningNow at(double t) {
    final done = t >= seconds;
    if (done || t < 0) {
      return FightOpeningNow(
        frame: -1,
        swapped: done,
        done: done,
        shakeX: 0,
        shakeY: 0,
        zoom: 1,
        flash: 0,
        flashColour: 0xFFFFFF,
        tint: 0,
        tintColour: 0,
      );
    }
    final shake = _track('shake', t, 0);
    return FightOpeningNow(
      frame: (t * fps).floor().clamp(0, frameCount - 1),
      swapped: t >= swapAt,
      done: false,
      shakeX: shake * math.sin(t * 145),
      shakeY: shake * math.cos(t * 195),
      zoom: _track('zoom', t, 1),
      flash: _track('flash', t, 0).clamp(0, 1).toDouble(),
      flashColour: _colour('flashColour'),
      tint: _track('tint', t, 0).clamp(0, 1).toDouble(),
      tintColour: _colour('tintColour'),
    );
  }

  /// The part of the sheet (left, top, width, height in its pixels) to
  /// stretch over a screen [width] by [height] for [frame]: the frame, cut
  /// to the screen's shape as `fit` says.
  (double, double, double, double) source(
    int frame,
    double width,
    double height,
  ) {
    final fw = frameWidth.toDouble(), fh = frameHeight.toDouble();
    final left = frame % columns * fw, top = frame ~/ columns * fh;
    if (_sheet['fit'] != 'cover' || width <= 0 || height <= 0) {
      return (left, top, fw, fh);
    }
    final shape = width / height;
    if (shape > fw / fh) {
      final h = fw / shape;
      return (left, top + (fh - h) / 2, fw, h);
    }
    final w = fh * shape;
    return (left + (fw - w) / 2, top, w, fh);
  }
}

/// All the openings of a decoded `fight_openings.json`.
class FightOpenings {
  FightOpenings(Map<String, Object?> json)
    : defaults = {
        ...?(json['defaults'] as Map<String, Object?>?)?.cast<String, String>(),
      },
      _all = {
        for (final o in (json['openings'] as List<Object?>))
          (o as Map<String, Object?>)['name'] as String: FightOpeningPlayer(o),
      };

  final Map<String, FightOpeningPlayer> _all;

  /// A pick for each common case (`wild_day`, `wild_night`, `warden`...).
  final Map<String, String> defaults;

  List<String> get names => _all.keys.toList();
  FightOpeningPlayer? operator [](String name) => _all[name];

  /// Those made for a [foe] (`wild`, `warden`, `rival`, `gym_leader`,
  /// `rare`) at a [time] (`day`, `night`) in a [place] (`grass`, `cave`,
  /// `water`, `town`...), the best fit first. One that suits `any` place
  /// fits every place, after those that name it.
  List<FightOpeningPlayer> suiting({
    required String foe,
    String? time,
    String? place,
  }) {
    final found = <(int, FightOpeningPlayer)>[];
    for (final o in _all.values) {
      if (!o.suits('foes').contains(foe)) continue;
      if (time != null && !o.suits('times').contains(time)) continue;
      final places = o.suits('places');
      final fit = place == null
          ? 1
          : places.contains(place)
          ? 2
          : places.contains('any')
          ? 1
          : 0;
      if (fit > 0) found.add((fit, o));
    }
    found.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final (_, o) in found) o];
  }
}
