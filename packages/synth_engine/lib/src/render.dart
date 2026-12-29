// Playing a sound to a file, with no app and no speaker.
import 'dart:math' as math;
import 'dart:typed_data';

import 'patch.dart';
import 'recording.dart';
import 'synth.dart';
import 'wav.dart';

enum Hand { wheel, bend, finger, padX, padY }

/// Something done with the hands beside pressing keys: at [at] seconds the
/// wheel (0 to 1), the bender (-1 to 1), the finger on [key] (-1 to 1, up is
/// above 0) or the one on the touch pad (-1 to 1) goes to [value].
class Gesture {
  const Gesture(this.at, this.what, this.value, [this.key = 0]);

  final double at, value;
  final Hand what;
  final int key;

  /// Reads `wheel@0.5=1 bend@1=-0.5 C4@0.2=0.8`: a note's name is the
  /// finger on its key. `wheel@0.5:1.5=1` goes there from where it was,
  /// between the two times.
  static List<Gesture> read(String text) {
    final out = <Gesture>[];
    final was = <(Hand, int), double>{};
    for (final w in text.trim().split(RegExp(r'\s+'))) {
      final m = RegExp(r'^([^@]+)@([\d.]+)(?::([\d.]+))?=(-?[\d.]+)$')
          .firstMatch(w);
      if (m == null) throw FormatException('"$w" is no move (wheel@0.5=1)');
      final (what, key) = switch (m[1]) {
        'wheel' => (Hand.wheel, 0),
        'bend' => (Hand.bend, 0),
        'padx' => (Hand.padX, 0),
        'pady' => (Hand.padY, 0),
        final n => (Hand.finger, parseNote(num.tryParse(n!) ?? n)),
      };
      final from = double.parse(m[2]!);
      final to = m[3] == null ? from : double.parse(m[3]!);
      final v = double.parse(m[4]!).clamp(what == Hand.wheel ? 0.0 : -1.0, 1.0);
      final start = was[(what, key)] ?? 0;
      final many = math.max(1, ((to - from) * 100).ceil());
      for (var i = 1; i <= many; i++) {
        out.add(
          Gesture(
            many == 1 ? to : from + (to - from) * i / many,
            what,
            start + (v - start) * i / many,
            key,
          ),
        );
      }
      was[(what, key)] = v;
    }
    return out;
  }
}

Recording? _ready(Audio? a, Patch? p) {
  if (p == null) return null;
  a ??= p.made == null ? null : playedIn(p.made!);
  return a == null ? null : Recording.prepare(a, p);
}

/// What a sound that is recorded by another (see [Patch.made]) puts into
/// the recording.
Audio playedIn(Patch made) => render(made);

/// Plays [notes] (or the sound's own) and lets it ring until it is
/// silent, at most [tail] seconds past the last note. [recording] is the
/// one it uses, [second] the one its second sound does, [layers] the same
/// two for each layer. [gestures] are what else is done with the hands.
Audio render(
  Patch p, {
  Audio? recording,
  Audio? second,
  List<(Audio?, Audio?)> layers = const [],
  List<PlayedNote>? notes,
  List<Gesture> gestures = const [],
  double tail = 12,
  int rate = 44100,
  int seed = 1,
}) {
  final own = _ready(recording, p), other = _ready(second, p.second);
  final theirs = [
    for (final (i, l) in p.layers.indexed)
      (
        _ready(layers.elementAtOrNull(i)?.$1, l),
        _ready(layers.elementAtOrNull(i)?.$2, l.second),
      ),
  ];
  final synth = Synth(rate: rate, seed: seed);
  var now = p;
  void use() => synth.use(now, recording: own, second: other, layers: theirs);
  // Where the pad is when it starts is no slide from somewhere else.
  for (final g in gestures) {
    if (g.at > 0) continue;
    if (g.what == Hand.padX) now = now.copyWith(change: {'pad.x': g.value});
    if (g.what == Hand.padY) now = now.copyWith(change: {'pad.y': g.value});
  }
  use();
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
  var next = 0, quiet = 0, turn = 0;
  final moves = [...gestures]..sort((a, b) => a.at.compareTo(b.at));
  while (true) {
    while (next < events.length && events[next].$1 <= n) {
      final (_, on, note) = events[next++];
      on ? synth.noteOn(note.key, note.velocity) : synth.noteOff(note.key);
    }
    while (turn < moves.length && moves[turn].at * rate <= n) {
      final g = moves[turn++];
      switch (g.what) {
        case Hand.wheel:
          synth.wheel = g.value;
        case Hand.bend:
          synth.bend = g.value;
        case Hand.finger:
          synth.finger(g.key, g.value);
        case Hand.padX || Hand.padY:
          final id = g.what == Hand.padX ? 'pad.x' : 'pad.y';
          if (now[id] == g.value) break;
          now = now.copyWith(change: {id: g.value});
          use();
      }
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

/// Plays [keys] as a loop of [seconds] that begins where it ends: held all
/// the way round, with what rings on from one round heard in the next. A
/// pattern whose rows fit into it goes round without a seam; anything that
/// wanders is blended over its end.
Audio renderLoop(
  Patch p, {
  required List<int> keys,
  required double seconds,
  double velocity = 0.8,
  List<Gesture> gestures = const [],
  Audio? recording,
  Audio? second,
  List<(Audio?, Audio?)> layers = const [],
  int rate = 44100,
  int seed = 1,
}) {
  // Slow sounds have to have come up before it starts: as many whole
  // rounds as that takes, four seconds or more.
  final before = math.max(1, (4 / seconds).ceil());
  final a = render(
    p,
    recording: recording,
    second: second,
    layers: layers,
    rate: rate,
    seed: seed,
    tail: 0.2,
    gestures: gestures,
    notes: [
      for (final k in keys)
        PlayedNote(k, 0, seconds * (before + 1) + 0.2, velocity),
    ],
  );
  final n = (seconds * rate).round(), from = (seconds * before * rate).round();
  final fade = math.min(rate ~/ 4, n ~/ 4);
  final x = [
    for (final c in a.channels)
      Float64List(n)
        ..setRange(0, math.min(n, c.length - from), c as Float64List, from),
  ];
  // How alike the end and what comes before the start are: those that are
  // the same add up, those that aren't don't.
  var ab = 0.0, aa = 1e-12, bb = 1e-12;
  for (final (c, o) in x.indexed) {
    for (var i = 0; i < fade; i++) {
      final u = o[n - fade + i], v = a.channels[c][from - fade + i];
      ab += u * v;
      aa += u * u;
      bb += v * v;
    }
  }
  final alike = (ab / math.sqrt(aa * bb)).clamp(0.0, 1.0);
  for (final (c, o) in x.indexed) {
    for (var i = 0; i < fade; i++) {
      final t = (i + 1) / fade, s = 1 - t;
      final g = 1 / math.sqrt(s * s + t * t + 2 * s * t * alike);
      final v = o[n - fade + i] * s + a.channels[c][from - fade + i] * t;
      o[n - fade + i] = (v * g).clamp(-1.0, 1.0);
    }
  }
  return Audio(x, rate);
}

/// How long [bars] of four quarters last at the sound's tempo.
double barSeconds(Patch p, int bars) => bars * 240 / p['tempo.bpm'];
