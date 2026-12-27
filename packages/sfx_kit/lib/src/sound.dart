// A sound effect as a recipe: a name, what it is for, what in the
// suite it fits, and a function that builds it from the knobs.
import 'dart:math' as math;
import 'dart:typed_data';

import 'analysis.dart';
import 'dsp.dart';

/// Something the suite already exports that a sound goes with, by the
/// name it has there. [kind] says where that name lives (see
/// [fitSources]); [when] says when in it the sound plays.
class Fit {
  const Fit(this.kind, this.name, [this.when]);
  final String kind, name;
  final String? when;

  Map<String, Object?> toJson() => {
    'kind': kind,
    'name': name,
    if (when != null) 'when': when,
  };
}

/// Where each kind of [Fit] name is defined, as paths from the repo's
/// root. The read-back test looks every name up there.
const fitSources = <String, List<String>>{
  // A character clip (EXPORTS.md, "The game set").
  'move': [
    'apps/character_creator/lib/src/moves',
    'apps/character_creator/lib/src/glb_moves.dart',
    'packages/character_kit/lib/src',
  ],
  // A vfx_kit effect (`<name>.vfx.json`).
  'effect': ['packages/vfx_kit/lib/src'],
  // A monster's clip, and a kind of monster (`game.rig`).
  'monsterClip': ['packages/monster_kit/lib/src'],
  'monster': ['packages/monster_kit/lib/src'],
  // A room object's `sound.clip`, an object id, a state of an object.
  'roomSound': ['packages/room_kit/lib/src'],
  'roomObject': ['packages/room_kit/lib/src'],
  'roomState': ['packages/room_kit/lib/src'],
  // A ground or floor by its name in room and area exports.
  'ground': ['packages/room_kit/lib/src', 'packages/skid_kit/lib/src'],
  // An item family or item id (`<name>.item.json`).
  'item': ['packages/item_kit/lib/src'],
  // A Game UI piece id (`<name>.ui.json`).
  'ui': ['packages/game_ui_kit/lib/src'],
  // A ride type or ride clip.
  'ride': ['packages/ride_kit/lib/src', 'apps/character_creator/lib/src'],
  // A car's export data (engine `soundClass`, parts, states).
  'car': ['packages/car_kit/lib/src'],
  // A dungeon theme or a kind of area (cave, sewer, street, beach).
  'place': ['packages/room_kit/lib/src'],
  // A lighting look (weather, time of day, mood) and a light fixture.
  'look': ['packages/lighting_kit/lib/src'],
  'light': ['packages/lighting_kit/lib/src'],
  // A weapon family or part.
  'weapon': ['packages/character_kit/lib/src'],
};

/// The knobs a recipe is built from.
class Knobs {
  Knobs({
    required this.r,
    this.variation = 0,
    this.pitch = 1,
    this.size = 1,
    this.length = 1,
  });

  final Rng r;

  /// Which take this is (0, 1, 2...): recipes use it for differences
  /// they choose on purpose; [r] gives the small random ones.
  final int variation;

  /// Higher or lower (1 = as written).
  final double pitch;

  /// How big the thing making the sound is: bigger is lower and rings
  /// longer.
  final double size;

  /// How long its tail is (1 = as written).
  final double length;

  /// A frequency of this sound, moved by [pitch] and [size].
  double f(double hz) => hz * pitch / math.sqrt(size);

  /// How much [size] alone lowers this sound's frequencies (a bigger
  /// throat or box: lower resonances at the same pitch).
  double get sizeF => 1 / math.sqrt(size);

  /// A duration or ring time of this sound, moved by [length] and
  /// [size].
  double d(double sec) => sec * length * math.sqrt(size);

  /// One of [options] by the take's number, so takes differ on purpose.
  T by<T>(List<T> options) => options[variation % options.length];
}

typedef Recipe = List<Sig> Function(Knobs k);

class Sfx {
  const Sfx(
    this.name,
    this.about,
    this.build, {
    this.variations = 3,
    this.loop = false,
    this.stereo = false,
    this.level = 0,
    this.fits = const [],
    this.tags = const {},
    this.keepStart = false,
    this.maxSeconds,
  });

  /// Its name, `group_what` in snake case; files are `<name>_<take>.wav`.
  final String name;

  /// What it is and what it is for, in plain words.
  final String about;
  final Recipe build;
  final int variations;

  /// A loop joins its own start; it is exported without trims or fades.
  final bool loop;
  final bool stereo;

  /// Louder or softer than its group's usual level, in dB.
  final double level;
  final List<Fit> fits;

  /// Extra facts for the manifest (an engine loop's `rpm`, `chip`).
  final Map<String, Object> tags;

  /// Keep the silence before the sound (a lead-in that is part of it).
  final bool keepStart;

  /// The longest it should come out (checked by the tests).
  final double? maxSeconds;

  String get group => name.substring(0, name.indexOf('_'));
}

/// One recipe that only ever makes mono: wraps the usual case.
Recipe mono(Sig Function(Knobs k) f) =>
    (k) => [f(k)];

/// The usual loudness of each group (dB, like LUFS; see [loudnessOf]).
/// Battle sounds sit above menu sounds; place loops sit under
/// everything.
const groupLoudness = <String, double>{
  'ui': -19,
  'battle': -14,
  'magic': -15,
  'step': -22,
  'body': -22,
  'world': -18,
  'creature': -16,
  'place': -26,
  'board': -18,
  'car': -17,
  'kit': -17,
  'voice': -17,
  'thing': -18,
  'scrap': -16,
};

/// No sample goes above this (-1 dB under full scale).
final double peakCeiling = dbToGain(-1);

class Rendered {
  Rendered(
    this.sfx,
    this.variation,
    this.channels,
    this.loudness,
    this.peak, [
    this.limited = false,
  ]);

  /// Its peaks were rounded off to reach its group's loudness.
  final bool limited;
  final Sfx sfx;
  final int variation;
  final List<Sig> channels;
  final double loudness, peak;
  double get seconds => channels[0].length / sampleRate;
  String get fileName =>
      '${sfx.name}_${(variation + 1).toString().padLeft(2, '0')}.wav';
}

int _hash(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0x7fffffff;
  }
  return h;
}

/// Builds one take of [s]. The same [variation], [seed] and knobs give
/// the same samples every time.
Rendered render(
  Sfx s, {
  int variation = 0,
  int seed = 0,
  double pitch = 1,
  double size = 1,
  double length = 1,
}) {
  final k = Knobs(
    r: Rng(
      _hash(s.name) ^ ((variation + 1) * 0x9e3779b1) ^ (seed * 0x85ebca6b),
    ),
    variation: variation,
    pitch: pitch,
    size: size,
    length: length,
  );
  var ch = s.build(k);
  if (s.stereo && ch.length == 1) ch = [ch[0], ch[0]];
  if (!s.stereo && ch.length == 2) ch = [mix(ch)];
  ch = [for (final c in ch) _dcBlock(c, loop: s.loop)];
  if (!s.loop) ch = _trimAndFade(ch, keepStart: s.keepStart);
  final target = (groupLoudness[s.group] ?? -18) + s.level;
  // Bring it to its group's loudness. A short, peaky sound would have
  // to go over the ceiling to get there: its peaks are rounded off
  // instead (a soft limiter, at most 6 dB into it), as a mixing desk
  // would. Loops are never limited.
  var limited = false;
  var loud = loudnessOf(ch, whole: s.loop);
  for (var pass = 0; pass < 5; pass++) {
    var g = dbToGain(target - loud);
    var pk = 0.0;
    for (final c in ch) {
      pk = math.max(pk, peakOf(c));
    }
    final over = pk * g / peakCeiling;
    if (over <= 1.0005) {
      // A hair over still counts as over.
      if (over > 1) g = peakCeiling / pk;
      ch = [for (final c in ch) gain(c, g)];
      loud += gainToDb(g);
      break;
    }
    if (s.loop || pass == 4) {
      g = peakCeiling / pk;
      ch = [for (final c in ch) gain(c, g)];
      loud += gainToDb(g);
      break;
    }
    limited = true;
    g = math.min(over, 2.0) * peakCeiling / pk;
    ch = [for (final c in ch) _limit(gain(c, g))];
    loud = loudnessOf(ch);
    if (over > 2.0 && pass >= 2) break;
  }
  var pk = 0.0;
  for (final c in ch) {
    pk = math.max(pk, peakOf(c));
  }
  return Rendered(s, variation, ch, loud, pk, limited);
}

/// Rounds off what goes over half the ceiling; under that it is left
/// exactly as it was.
Sig _limit(Sig x) {
  final out = Float64List(x.length);
  final c = peakCeiling;
  for (var i = 0; i < x.length; i++) {
    final a = x[i].abs() / c;
    if (a <= 0.5) {
      out[i] = x[i];
    } else {
      final e = math.exp(2 * (a - 0.5) / 0.5);
      out[i] = x[i].sign * c * (0.5 + 0.5 * (e - 1) / (e + 1));
    }
  }
  return out;
}

Sig _dcBlock(Sig x, {bool loop = false}) {
  // One-pole high-pass at 20 Hz, run from a state that starts on the
  // first sample so it adds no step of its own. A loop is run round
  // once first, so the filter is where it will be when the loop comes
  // round again and the join stays smooth.
  final out = Float64List(x.length);
  if (x.isEmpty) return out;
  final a = 1 - math.exp(-2 * math.pi * 20 / sampleRate);
  var y = 0.0;
  if (loop) {
    for (var i = 0; i < x.length; i++) {
      y += a * (x[i] - y);
    }
  }
  for (var i = 0; i < x.length; i++) {
    y += a * (x[i] - y);
    out[i] = x[i] - y;
  }
  return out;
}

List<Sig> _trimAndFade(List<Sig> ch, {bool keepStart = false}) {
  var pk = 0.0;
  for (final c in ch) {
    pk = math.max(pk, peakOf(c));
  }
  if (pk <= 0) return ch;
  final n = ch[0].length;
  // The start: the first sample 50 dB under the peak, less half a
  // millisecond. The end: the last sample 60 dB under it.
  final headGate = pk * dbToGain(-50), tailGate = pk * dbToGain(-60);
  var a = 0, b = n - 1;
  bool over(int i, double gate) => ch.any((c) => c[i].abs() > gate);
  if (!keepStart) {
    // One stray sample over the gate is not the start: the fade below
    // would wipe it out and leave the silence after it.
    bool goesOn(int i) {
      final to = math.min(n, i + samples(0.008));
      for (var j = i + samples(0.0012); j < to; j++) {
        if (over(j, headGate)) return true;
      }
      return to >= n;
    }

    while (a < n - 1 && !(over(a, headGate) && goesOn(a))) {
      a++;
    }
    a = math.max(0, a - samples(0.0005));
  }
  while (b > a && !over(b, tailGate)) {
    b--;
  }
  b = math.min(n, b + 1 + samples(0.004));
  final fadeIn = samples(0.0007),
      fadeOut = math.min(samples(0.006), (b - a) ~/ 3);
  return [
    for (final c in ch)
      () {
        final out = Float64List.sublistView(c, a, b);
        final o = Float64List.fromList(out);
        for (var i = 0; i < fadeIn && i < o.length; i++) {
          o[i] *= i / fadeIn;
        }
        for (var i = 0; i < fadeOut; i++) {
          final u = i / fadeOut;
          o[o.length - 1 - i] *= u * u * (3 - 2 * u);
        }
        return o;
      }(),
  ];
}
