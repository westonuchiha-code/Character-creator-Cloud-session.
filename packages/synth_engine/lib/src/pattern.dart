// Patterns: what a sound plays by itself from the keys held down. Which
// notes and when is worked out here; the synth sounds them.
import 'dart:typed_data';

import 'motion.dart';
import 'params.dart';

/// Quarter notes in each of [lengths].
final List<double> lengthBeats = [
  for (final l in lengths)
    4 /
        int.parse(RegExp(r'/(\d+)').firstMatch(l)![1]!) *
        (l.endsWith('d')
            ? 1.5
            : l.endsWith('t')
            ? 2 / 3
            : 1),
];

/// The beat all layers of a sound go by.
class Beat {
  /// Quarter notes since the first key went down, and how many a second.
  double at = 0, hz = 2;

  /// What a control that can follow the beat does: [free] cycles a second,
  /// or once every note length [sync] (0: free).
  double rate(double sync, double free) =>
      sync < 0.5 ? free : hz / lengthBeats[sync.round() - 1];
}

int _at(String id) => params.indexWhere((p) => p.id == id);
final _mode = _at('arp.mode'), _length = _at('arp.length');
final _octaves = _at('arp.octaves'), _gate = _at('arp.gate');
final _swing = _at('arp.swing'), _chance = _at('arp.chance');
final _slide = _at('arp.slide'), _steps = _at('arp.steps');
final _touch = _at('seq.touch1'), _shift = _at('seq.shift1');
final _tie = _at('seq.tie1'), _turn = _at('seq.turn1');

class PatternPlayer {
  PatternPlayer(this.beat, this._on, this._off, int seed) : _dice = Dice(seed);

  final Beat beat;
  final void Function(int key, double velocity) _on;
  final void Function(int key) _off;
  final Dice _dice;

  /// The keys held down and how hard, in the order they were pressed.
  final down = <int, double>{};

  /// The notes it is sounding, and at which beat each is let go.
  final _ringing = <int, double>{};
  int _is = 0, _step = -1, _count = 0;

  /// Where the moving lane is: -1 to 1.
  double turn = 0;

  /// The notes come from here and not from the keys.
  static bool _plays(int mode) => mode > 1;

  /// A key went down or up. True when the pattern has it, false when it is
  /// to sound as it is.
  bool press(Float64List s, int key, double velocity) {
    // Switched on or off since the last step: that comes first, or the
    // notes already sounding would never be let go.
    _go(s[_mode].round());
    final first = down.isEmpty;
    down
      ..remove(key)
      ..[key] = velocity;
    if (first) {
      _letGo();
      _count = 0;
      // A layer that comes in later waits for the next step.
      _step = beat.at == 0 ? -1 : _where(s).$1;
    }
    return _plays(_is);
  }

  bool release(int key) {
    down.remove(key);
    return _plays(_is);
  }

  void clear() {
    down.clear();
    _ringing.clear();
  }

  void _letGo() {
    _ringing.keys.toList().forEach(_off);
    _ringing.clear();
  }

  /// The step it is in, how far, in steps, it is into it and how long that
  /// one is. Every second step comes late when it swings.
  (int, double, double) _where(Float64List s, [double ahead = 0]) {
    final len = lengthBeats[s[_length].round()], late = s[_swing] * 0.5;
    // A hair over, so that a step isn't missed by a rounding.
    final x = (beat.at + ahead) / len + 1e-9;
    var i = x.floor();
    if (i.isOdd && x - i < late) i--;
    return i.isOdd ? (i, x - i - late, 1 - late) : (i, x - i, 1 + late);
  }

  /// Takes over from the keys, or leaves the notes to them again.
  void _go(int mode) {
    if (mode == _is) return;
    final had = _plays(_is), has = _plays(mode);
    _is = mode;
    if (had && !has) {
      _letGo();
      down.forEach(_on);
    } else if (has && !had) {
      down.keys.forEach(_off);
      _step = -1;
    }
  }

  /// Moves on to where the beat is [ahead] quarter notes from now.
  void next(Float64List s, double ahead) {
    final mode = s[_mode].round();
    _go(mode);
    if (mode == 0) {
      turn = 0;
      return;
    }
    final (i, into, long) = _where(s, ahead);
    final many = s[_steps].round(), k = i % many;
    final to = s[_turn + k], slide = s[_slide];
    final from = i == 0 ? to : s[_turn + (i - 1) % many];
    turn = into >= slide * long
        ? to
        : from + (to - from) * into / (slide * long);
    if (!_plays(mode)) return;
    final now = beat.at + ahead;
    if (i != _step) {
      _step = i;
      if (down.isNotEmpty) _play(s, mode, k, now, into, long);
    }
    // After the new ones, so that a tied note runs into the next.
    for (final e in _ringing.entries.toList()) {
      if (e.value > now + 1e-9) continue;
      _ringing.remove(e.key);
      _off(e.key);
    }
  }

  void _play(
    Float64List s,
    int mode,
    int k,
    double now,
    double into,
    double long,
  ) {
    final touch = s[_touch + k], chance = s[_chance];
    if (touch <= 0) return;
    if (chance < 1 && _dice.unit() >= chance) return;
    final octaves = s[_octaves].round();
    final keys = down.keys.toList();
    final name = arpModes[mode];
    if (name != 'as_played') keys.sort();
    final n = _count++;
    final List<(int, int)> play;
    if (name == 'together') {
      play = [for (final key in keys) (key, n % octaves)];
    } else {
      final all = [
        for (var o = 0; o < octaves; o++)
          for (final key in keys) (key, o),
      ];
      final last = all.length - 1;
      play = [
        all[switch (name) {
          'down' => last - n % all.length,
          'up_down' when last > 0 =>
            n % (2 * last) <= last ? n % (2 * last) : 2 * last - n % (2 * last),
          'random' => _dice.next() % all.length,
          _ => n % all.length,
        }],
      ];
    }
    final len = lengthBeats[s[_length].round()];
    final off = s[_tie + k] > 0.5
        ? now + (long - into) * len
        : now - into * len + (s[_gate] * long).clamp(0.02, 8) * len;
    for (final (key, octave) in play) {
      final note = (key + 12 * octave + s[_shift + k].round()).clamp(0, 127);
      // One that was tied to this step goes on.
      final before = _ringing.remove(note);
      _ringing[note] = off;
      if (before != null && before <= now + 1e-9 && _tied(s)) continue;
      _on(note, (down[key]! * touch).clamp(0.0, 1.0));
    }
  }

  bool _tied(Float64List s) {
    final many = s[_steps].round();
    return _step > 0 && s[_tie + (_step - 1) % many] > 0.5;
  }
}
