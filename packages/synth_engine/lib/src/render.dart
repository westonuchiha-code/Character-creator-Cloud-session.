// Playing a sound to a file, with no app and no speaker.
import 'dart:math' as math;
import 'dart:typed_data';

import 'patch.dart';
import 'recording.dart';
import 'synth.dart';
import 'wav.dart';

Recording? _ready(Audio? a, Patch? p) =>
    a == null || p == null ? null : Recording.prepare(a, p);

/// Plays [notes] (or the sound's own) and lets it ring until it is
/// silent, at most [tail] seconds past the last note. [recording] is the
/// one it uses, [second] the one its second sound does, [layers] the same
/// two for each layer.
Audio render(
  Patch p, {
  Audio? recording,
  Audio? second,
  List<(Audio?, Audio?)> layers = const [],
  List<PlayedNote>? notes,
  double tail = 12,
  int rate = 44100,
  int seed = 1,
}) {
  final synth = Synth(rate: rate, seed: seed)
    ..use(
      p,
      recording: _ready(recording, p),
      second: _ready(second, p.second),
      layers: [
        for (final (i, l) in p.layers.indexed)
          (
            _ready(layers.elementAtOrNull(i)?.$1, l),
            _ready(layers.elementAtOrNull(i)?.$2, l.second),
          ),
      ],
    );
  final play = notes ?? p.play;
  if (play.isEmpty) throw ArgumentError('no notes to play');
  final events =
      <(int, bool, PlayedNote)>[
        for (final n in play) ...[
          ((n.at * rate).round(), true, n),
          (((n.at + n.length) * rate).round(), false, n),
        ],
      ]..sort(
        (a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : (a.$2 ? 1 : 0) - (b.$2 ? 1 : 0),
      );
  final last = events.last.$1;
  // Grown by hand: a list of plain doubles would take several times the
  // memory, and a tune is minutes long.
  var l = Float64List(last + rate), r = Float64List(last + rate);
  var n = 0;
  final block = Float32List(step * 2);
  var next = 0, quiet = 0;
  while (true) {
    while (next < events.length && events[next].$1 <= n) {
      final (_, on, note) = events[next++];
      on ? synth.noteOn(note.key, note.velocity) : synth.noteOff(note.key);
    }
    synth.process(block, step);
    if (n + step > l.length) {
      l = Float64List(l.length * 3 ~/ 2 + step)..setAll(0, l);
      r = Float64List(l.length)..setAll(0, r);
    }
    var top = 0.0;
    for (var i = 0; i < step; i++) {
      l[n + i] = block[i * 2];
      r[n + i] = block[i * 2 + 1];
      top = math.max(top, math.max(block[i * 2].abs(), block[i * 2 + 1].abs()));
    }
    n += step;
    quiet = top < 2e-4 ? quiet + step : 0;
    final after = n - last;
    if (after > 0 && synth.sounding == 0 && quiet > rate * 0.4) break;
    if (after > tail * rate) break;
  }
  // Drop the lead-in (what the limiter and the halving look ahead),
  // trailing silence, and end on nothing.
  final skip = math.min(105, n);
  final end = math.max(skip + 1, n - quiet);
  final fade = math.min(rate ~/ 30, end - skip);
  Float64List cut(Float64List x) {
    final o = x.sublist(skip, end);
    for (var i = 0; i < fade; i++) {
      o[o.length - 1 - i] *= i / fade;
    }
    return o;
  }

  return Audio([cut(l), cut(r)], rate);
}
