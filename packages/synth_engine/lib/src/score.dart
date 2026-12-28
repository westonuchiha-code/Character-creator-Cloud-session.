// Sheet music played by our own sounds. A score holds the notes as they
// were printed; a tune says how they are played: which bars, how fast,
// which sound plays which line, and what is added.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'params.dart';
import 'patch.dart';
import 'render.dart';
import 'report.dart';
import 'space.dart';
import 'wav.dart';

/// A note in a score. [at] and [length] are in quarter notes.
class ScoreNote {
  const ScoreNote(this.key, this.at, this.length, [this.touch = 0.7]);

  final int key;
  final double at, length, touch;
}

double _short(double v) => double.parse(v.toStringAsFixed(4));

/// The notes of a printed piece, by part, and where they are from.
class Score {
  Score({
    required this.name,
    required this.parts,
    this.composer = '',
    this.source = '',
    this.free = '',
    this.tempos = const [(0, 120)],
    this.meters = const [(0, 4, 4)],
  });

  static const format = 'synth-score/1';

  /// [source] is the edition and where it was found; [free] why anyone may
  /// use it. They stay with the notes.
  final String name, composer, source, free;
  final Map<String, List<ScoreNote>> parts;

  /// From which quarter note on: how many quarter notes a minute, and how
  /// many beats of what kind in a bar.
  final List<(double, double)> tempos;
  final List<(double, int, int)> meters;

  double get end => [
    for (final p in parts.values)
      for (final n in p) n.at + n.length,
  ].fold(0, math.max);

  /// Where each bar begins, and at last where the last one ends.
  late final List<double> bars = () {
    final out = <double>[0];
    var m = 0;
    while (out.last < end - 1e-6) {
      final at = out.last;
      while (m + 1 < meters.length && meters[m + 1].$1 <= at + 1e-6) {
        m++;
      }
      var next = at + meters[m].$2 * 4 / meters[m].$3;
      if (m + 1 < meters.length) next = math.min(next, meters[m + 1].$1);
      out.add(next);
    }
    return out;
  }();

  /// Only bars [first] to [last], counted from 1.
  Score cut(int first, int last) {
    if (first < 1 || last < first || last >= bars.length) {
      throw FormatException('it has bars 1 to ${bars.length - 1}');
    }
    final from = bars[first - 1], to = bars[last];
    // What holds at the start, then what changes on the way.
    List<T> moved<T>(
      List<T> all,
      double Function(T) at,
      T Function(T, double) to_,
    ) => [
      to_(
        all.lastWhere((x) => at(x) <= from + 1e-6, orElse: () => all.first),
        0,
      ),
      for (final x in all)
        if (at(x) > from + 1e-6 && at(x) < to - 1e-6) to_(x, at(x) - from),
    ];
    return Score(
      name: name,
      composer: composer,
      source: source,
      free: free,
      tempos: moved(tempos, (x) => x.$1, (x, at) => (at, x.$2)),
      meters: moved(meters, (x) => x.$1, (x, at) => (at, x.$2, x.$3)),
      parts: {
        for (final e in parts.entries)
          e.key: [
            for (final n in e.value)
              if (n.at >= from - 1e-6 && n.at < to - 1e-6)
                ScoreNote(
                  n.key,
                  math.max(0, n.at - from),
                  math.min(n.length, to - n.at),
                  n.touch,
                ),
          ],
      },
    );
  }

  String toText() {
    final out = StringBuffer('{\n');
    void line(String k, Object v) =>
        out.writeln('  ${jsonEncode(k)}: ${jsonEncode(v)},');
    line('format', format);
    line('name', name);
    if (composer.isNotEmpty) line('composer', composer);
    line('source', source);
    line('free', free);
    line('tempos', [
      for (final (a, b) in tempos) [_short(a), _short(b)],
    ]);
    line('meters', [
      for (final (a, n, d) in meters) [_short(a), n, d],
    ]);
    out.writeln('  "parts": {');
    for (final (i, e) in parts.entries.indexed) {
      out.writeln('    ${jsonEncode(e.key)}: [');
      // A bar a line, so that it can be read beside the page.
      final lines = <String>[];
      var next = 0;
      for (var b = 0; b + 1 < bars.length; b++) {
        final here = <String>[];
        while (next < e.value.length && e.value[next].at < bars[b + 1] - 1e-6) {
          final n = e.value[next++];
          here.add(
            jsonEncode([
              _short(n.at),
              noteName(n.key),
              _short(n.length),
              _short(n.touch),
            ]),
          );
        }
        if (here.isNotEmpty) lines.add('      ${here.join(', ')}');
      }
      out
        ..writeln(lines.join(',\n'))
        ..writeln(i + 1 < parts.length ? '    ],' : '    ]');
    }
    out.write('  }\n}\n');
    return out.toString();
  }

  static Score fromText(String text) => _read(_open(text, format, 'score'));

  static Score _read(Map<String, Object?> j) {
    double n(Object? v) => (v! as num).toDouble();
    return Score(
      name: j['name'] as String? ?? '',
      composer: j['composer'] as String? ?? '',
      source: j['source'] as String? ?? '',
      free: j['free'] as String? ?? '',
      tempos: [
        for (final t
            in j['tempos'] as List? ??
                const [
                  [0, 120],
                ])
          (n((t as List)[0]), n(t[1])),
      ],
      meters: [
        for (final m
            in j['meters'] as List? ??
                const [
                  [0, 4, 4],
                ])
          (n((m as List)[0]), m[1] as int, m[2] as int),
      ],
      parts: {
        for (final e in (j['parts']! as Map).entries)
          e.key as String: [
            for (final x in e.value as List)
              ScoreNote(
                parseNote((x as List)[1]),
                n(x[0]),
                n(x[2]),
                x.length > 3 ? n(x[3]) : 0.7,
              ),
          ]..sort(_order),
      },
    );
  }

  /// Reads a MIDI file, the way most printed music that has been typed in
  /// can be had. Each track with notes is a part. [pickup] is how many
  /// quarter notes come before the first whole bar; [grid] puts notes that
  /// were played in a little loosely back where they are printed.
  static Score fromMidi(
    Uint8List b, {
    double pickup = 0,
    double grid = 0,
    required String name,
    String composer = '',
    String source = '',
    String free = '',
  }) {
    final d = ByteData.sublistView(b);
    String tag(int o) => String.fromCharCodes(b, o, o + 4);
    if (b.length < 14 || tag(0) != 'MThd') {
      throw const FormatException('not a MIDI file');
    }
    final ticks = d.getUint16(12);
    if (ticks == 0 || ticks & 0x8000 != 0) {
      throw const FormatException('a MIDI file that counts in film frames');
    }
    final tempos = <(double, double)>[], meters = <(double, int, int)>[];
    final parts = <String, List<ScoreNote>>{};
    var o = 8 + d.getUint32(4);
    while (o + 8 <= b.length) {
      final end = math.min(b.length, o + 8 + d.getUint32(o + 4));
      if (tag(o) != 'MTrk') {
        o = end;
        continue;
      }
      var p = o + 8, now = 0, status = 0;
      var called = '';
      final on = <(int, int), List<(int, int)>>{};
      final notes = <ScoreNote>[];
      int number() {
        var v = 0;
        while (p < end) {
          final x = b[p++];
          v = v << 7 | x & 127;
          if (x < 128) break;
        }
        return v;
      }

      while (p < end) {
        now += number();
        if (p >= end) break;
        final at = now / ticks;
        if (b[p] >= 0x80) status = b[p++];
        if (status == 0xFF) {
          final kind = b[p++], size = number();
          switch (kind) {
            case 3:
              called = latin1.decode(b.sublist(p, p + size)).trim();
            case 0x51:
              final v = b[p] << 16 | b[p + 1] << 8 | b[p + 2];
              if (v > 0) tempos.add((at, 6e7 / v));
            case 0x58:
              meters.add((at, b[p], 1 << b[p + 1]));
          }
          p += size;
        } else if (status >= 0xF0) {
          p += number();
        } else {
          final one = b[p++], kind = status >> 4;
          final two = kind == 0xC || kind == 0xD ? 0 : b[p++];
          if (kind != 8 && kind != 9) continue;
          final id = (status & 15, one);
          if (kind == 9 && two > 0) {
            (on[id] ??= []).add((now, two));
          } else if (on[id]?.isNotEmpty ?? false) {
            final (from, hard) = on[id]!.removeAt(0);
            if (now > from) {
              notes.add(
                ScoreNote(one, from / ticks, (now - from) / ticks, hard / 127),
              );
            }
          }
        }
      }
      if (notes.isNotEmpty) {
        var n = called.isEmpty ? 'Part ${parts.length + 1}' : called;
        while (parts.containsKey(n)) {
          n = "$n'";
        }
        parts[n] = notes..sort(_order);
      }
      o = end;
    }
    if (parts.isEmpty) throw const FormatException('no notes in it');
    if (grid > 0) {
      double snap(double v) => (v / grid).round() * grid;
      for (final k in parts.keys) {
        parts[k] = [
          for (final n in parts[k]!)
            ScoreNote(
              n.key,
              snap(n.at),
              math.max(grid, snap(n.at + n.length) - snap(n.at)),
              n.touch,
            ),
        ]..sort(_order);
      }
    }
    // Told once by every track, often: each place once, the last word.
    List<T> once<T>(List<T> all, double Function(T) at, Object Function(T) of) {
      final by = {for (final x in all) at(x): x};
      final out = <T>[];
      for (final k in by.keys.toList()..sort()) {
        if (out.isEmpty || of(out.last) != of(by[k] as T)) out.add(by[k] as T);
      }
      return out;
    }

    final t = once(tempos, (x) => x.$1, (x) => x.$2);
    final m = once(meters, (x) => x.$1, (x) => (x.$2, x.$3));
    return Score(
      name: name,
      composer: composer,
      source: source,
      free: free,
      parts: parts,
      tempos: [if (t.isEmpty || t.first.$1 > 0) (0, 120), ...t],
      meters: [
        if (pickup > 0) (0, (pickup * 4).round(), 16),
        if (m.isEmpty || m.first.$1 > 0) (pickup, 4, 4),
        for (final x in m) (x.$1 + pickup * (x.$1 == 0 ? 1 : 0), x.$2, x.$3),
      ],
    );
  }
}

/// Two voices may share a note, so the order goes all the way down: a score
/// is always written the same.
int _order(ScoreNote a, ScoreNote b) {
  var c = a.at.compareTo(b.at);
  if (c == 0) c = a.key - b.key;
  if (c == 0) c = a.length.compareTo(b.length);
  return c == 0 ? a.touch.compareTo(b.touch) : c;
}

Map<String, Object?> _open(String text, String format, String what) {
  final Object? j;
  try {
    j = jsonDecode(text);
  } on FormatException catch (e) {
    throw FormatException('not readable as JSON: ${e.message}');
  }
  if (j is! Map<String, Object?> || j['format'] != format) {
    throw FormatException('not a $what ("format": "$format")');
  }
  return j;
}

/// Which notes of a line a part plays.
enum Pick { all, top, rest, bottom }

/// One sound of a tune and what it plays: a line of the score, notes of its
/// own over and over, or both.
class TunePart {
  TunePart({
    required this.name,
    required this.sound,
    this.from = const [],
    this.take = Pick.all,
    this.shift = 0,
    this.level = 0,
    this.pan = 0,
    this.touch = 1,
    this.length = 1,
    this.bars = const [],
    this.swell = const [],
    this.patterns = const [],
    this.change = const {},
    this.off = false,
  });

  final String name;

  /// The sound's file, by its path from the tune; empty when it is inside.
  final String sound;
  final List<String> from;
  final Pick take;

  /// Semitones up or down.
  final int shift;

  /// Loudness beside the others in dB: at 0 all parts are as loud as each
  /// other, whatever their sounds are.
  final double level;
  final double pan, touch, length;

  /// The bars it plays in, all when empty. (Bars are the tune's, from 1.)
  final List<(int, int)> bars;

  /// How hard it plays from which bar on, moving between them.
  final List<(double, double)> swell;
  final List<Pattern> patterns;

  /// Controls of its sound set differently here.
  final Map<String, double> change;

  /// Left out.
  final bool off;
}

/// Notes that come round every [every] quarter notes, in [bars].
class Pattern {
  Pattern(this.bars, this.every, this.notes);

  final List<(int, int)> bars;
  final double every;
  final List<ScoreNote> notes;
}

/// How a score is played.
class Tune {
  Tune({
    required this.name,
    required this.score,
    required this.parts,
    this.about = '',
    this.bpm,
    this.speed = 1,
    this.play = const [],
    this.human = 0.3,
    this.loudness = -15,
    this.slowEnd = 0,
  });

  static const format = 'synth-tune/1';

  final String name, about;

  /// The score's file, by its path from the tune; empty when the score is
  /// in the tune (see [TuneFile]).
  final String score;

  /// Quarter notes a minute all through, without it the score's own; both
  /// times [speed].
  final double? bpm;
  final double speed;

  /// The bars of the score that are played, in this order; all when empty.
  final List<(int, int)> play;

  /// How far from a machine's timing and touch: 0 none, 1 loose.
  final double human;
  final double loudness;

  /// Quarter notes over which the end slows down.
  final double slowEnd;
  final List<TunePart> parts;

  static Tune fromText(String text) {
    final j = _open(text, format, 'tune');
    try {
      return _read(j);
    } on TypeError catch (e) {
      throw FormatException('something in it is of the wrong kind ($e)');
    }
  }

  static String _path(Object? v) => v is Map ? '' : v! as String;

  static Tune _read(Map<String, Object?> j) {
    void known(Map<Object?, Object?> m, Set<String> names, String where) {
      for (final k in m.keys) {
        if (!names.contains(k)) {
          throw FormatException('$where has no "$k" (${names.join(', ')})');
        }
      }
    }

    known(j, const {
      'format', 'name', 'about', 'score', 'bpm', 'speed', 'play', //
      'human', 'loudness', 'slowEnd', 'parts',
    }, 'a tune');
    double n(Object? v, double or) => (v as num?)?.toDouble() ?? or;
    List<(int, int)> bars(Object? v) => [
      for (final x in v as List? ?? const [])
        x is int ? (x, x) : ((x as List)[0] as int, x[1] as int),
    ];
    return Tune(
      name: j['name']! as String,
      about: j['about'] as String? ?? '',
      score: _path(j['score']),
      bpm: (j['bpm'] as num?)?.toDouble(),
      speed: n(j['speed'], 1),
      play: bars(j['play']),
      human: n(j['human'], 0.3),
      loudness: n(j['loudness'], -15),
      slowEnd: n(j['slowEnd'], 0),
      parts: [
        for (final p in (j['parts']! as List).cast<Map<String, Object?>>())
          () {
            known(p, const {
              'name', 'sound', 'from', 'take', 'shift', 'level', 'pan', //
              'touch', 'length', 'bars', 'swell', 'patterns', 'set', 'off',
            }, 'the part "${p['name']}"');
            final from = p['from'];
            return TunePart(
              name: p['name']! as String,
              sound: _path(p['sound']),
              off: p['off'] as bool? ?? false,
              from: from is String
                  ? [from]
                  : (from as List? ?? const []).cast<String>(),
              take: Pick.values.byName(p['take'] as String? ?? 'all'),
              shift: p['shift'] as int? ?? 0,
              level: n(p['level'], 0),
              pan: n(p['pan'], 0),
              touch: n(p['touch'], 1),
              length: n(p['length'], 1),
              bars: bars(p['bars']),
              swell: [
                for (final x in p['swell'] as List? ?? const [])
                  (n((x as List)[0], 1), n(x[1], 1)),
              ],
              change: {
                for (final e in (p['set'] as Map? ?? const {}).entries)
                  e.key as String: n(e.value, 0),
              },
              patterns: [
                for (final x in p['patterns'] as List? ?? const [])
                  () {
                    known(x as Map, const {
                      'bars', 'every', 'notes', //
                    }, 'a pattern');
                    return Pattern(
                      bars(x['bars']),
                      n(x['every'], 4),
                      _notes(x['notes']! as String),
                    );
                  }(),
              ],
            );
          }(),
      ],
    );
  }

  /// `D2@0:1.5:0.9`: the note, where, how long, how hard.
  static List<ScoreNote> _notes(String s) => [
    for (final w in s.trim().split(RegExp(r'\s+')))
      () {
        final m = RegExp(r'^([^@]+)@([\d.]+)(?::([\d.]+))?(?::([\d.]+))?$')
            .firstMatch(w);
        if (m == null) {
          throw FormatException('"$w" is not a note (D2@0:1.5:0.9)');
        }
        return ScoreNote(
          parseNote(num.tryParse(m[1]!) ?? m[1]),
          double.parse(m[2]!),
          double.parse(m[3] ?? '0.5'),
          double.parse(m[4] ?? '0.8'),
        );
      }(),
  ];
}

/// The notes each part of [t] plays, in seconds.
List<List<PlayedNote>> playedNotes(Tune t, Score s) {
  final bars = s.bars, count = bars.length - 1;
  final order = [
    for (final (a, b) in t.play.isEmpty ? [(1, count)] : t.play)
      for (var i = a; i <= b; i++)
        if (i < 1 || i > count)
          throw FormatException('the score has no bar $i (1 to $count)')
        else
          i - 1,
  ];
  // Where the tune's bars begin, in quarter notes.
  final starts = <double>[0];
  for (final b in order) {
    starts.add(starts.last + bars[b + 1] - bars[b]);
  }

  // Time: a small step at a time, as the tempo may change anywhere.
  const grain = 32;
  final clock = Float64List((starts.last * grain).ceil() + 2);
  var bar = 0, tempo = 0;
  for (var i = 1; i < clock.length; i++) {
    final at = (i - 1) / grain;
    while (bar + 1 < order.length && at >= starts[bar + 1] - 1e-9) {
      bar++;
    }
    var q = t.bpm;
    if (q == null) {
      final there = bars[order[bar]] + at - starts[bar];
      if (tempo > 0 && s.tempos[tempo].$1 > there) tempo = 0;
      while (tempo + 1 < s.tempos.length && s.tempos[tempo + 1].$1 <= there) {
        tempo++;
      }
      q = s.tempos[tempo].$2;
    }
    q *= t.speed;
    final left = starts.last - at;
    if (t.slowEnd > 0 && left < t.slowEnd) {
      q *= 1 - 0.45 * math.pow(1 - left / t.slowEnd, 1.5);
    }
    clock[i] = clock[i - 1] + 60 / (q * grain);
  }
  double seconds(double at) {
    final x = (at * grain).clamp(0.0, clock.length - 1.001), i = x.toInt();
    return clock[i] + (clock[i + 1] - clock[i]) * (x - i);
  }

  bool within(List<(int, int)> where, int bar) =>
      where.isEmpty || where.any((w) => bar >= w.$1 && bar <= w.$2);

  return [
    for (final (index, p) in t.parts.indexed)
      () {
        final lines = <ScoreNote>[
          for (final f in p.from)
            ...s.parts[f] ??
                (throw FormatException(
                  'the score has no part "$f" (${s.parts.keys.join(', ')})',
                )),
        ];
        final mine = _taken(lines, p.take);
        final notes = <(int, ScoreNote)>[];
        for (final (i, b) in order.indexed) {
          if (!within(p.bars, i + 1)) continue;
          for (final n in mine) {
            if (n.at < bars[b] - 1e-6 || n.at >= bars[b + 1] - 1e-6) continue;
            // What was cut off after this bar can't ring on into another.
            final on = i + 1 < order.length && order[i + 1] == b + 1;
            final room = bars[b + 1] - n.at;
            notes.add((
              i,
              ScoreNote(
                n.key + p.shift,
                starts[i] + n.at - bars[b],
                on ? n.length : math.min(n.length, room),
                n.touch,
              ),
            ));
          }
        }
        for (final x in p.patterns) {
          for (var i = 0; i < order.length; i++) {
            if (!within(x.bars, i + 1)) continue;
            // It is counted from the first bar of its stretch.
            final first = x.bars
                .where((w) => i + 1 >= w.$1 && i + 1 <= w.$2)
                .firstOrNull;
            final zero = starts[(first?.$1 ?? 1) - 1];
            final from = starts[i], to = starts[i + 1];
            for (final n in x.notes) {
              var at = zero + n.at;
              at += ((from - at) / x.every - 1e-9).ceil() * x.every;
              for (; at < to - 1e-6; at += x.every) {
                if (at < from - 1e-6) continue;
                notes.add((
                  i,
                  ScoreNote(n.key + p.shift, at, n.length, n.touch),
                ));
              }
            }
          }
        }
        notes.sort((a, b) => _order(a.$2, b.$2));
        final dice = math.Random(index * 91 + 7);
        double chance() => dice.nextDouble() + dice.nextDouble() - 1;
        double swell(double bar) {
          final w = p.swell;
          if (w.isEmpty) return 1;
          if (bar <= w.first.$1) return w.first.$2;
          for (var i = 1; i < w.length; i++) {
            if (bar < w[i].$1) {
              final u = (bar - w[i - 1].$1) / (w[i].$1 - w[i - 1].$1);
              return w[i - 1].$2 + (w[i].$2 - w[i - 1].$2) * u;
            }
          }
          return w.last.$2;
        }

        return [
          for (final (i, n) in notes)
            () {
              final inBar = n.at - starts[i];
              final u = inBar / (starts[i + 1] - starts[i]);
              // The first of the bar leans a little, what falls between
              // the beats is lighter.
              final off = (inBar - inBar.roundToDouble()).abs() > 0.02;
              final lean = inBar < 0.02 ? 0.08 : (off ? -0.05 : 0.0);
              final hard =
                  n.touch * p.touch * swell(i + 1 + u) +
                  t.human * (lean + 0.06 * chance());
              final at = seconds(n.at) + t.human * 0.011 * chance();
              final end = seconds(n.at + n.length * p.length);
              return PlayedNote(
                n.key.clamp(0, 127),
                math.max(0, at),
                math.max(0.03, end - math.max(0, at)),
                hard.clamp(0.05, 1),
              );
            }(),
        ];
      }(),
  ];
}

/// The top or the bottom line of the notes, or everything but the top one.
List<ScoreNote> _taken(List<ScoreNote> all, Pick take) {
  final notes = [...all]..sort(_order);
  if (take == Pick.all) return notes;
  final out = <ScoreNote>[];
  for (var i = 0; i < notes.length;) {
    var j = i;
    while (j < notes.length && notes[j].at - notes[i].at < 0.02) {
      j++;
    }
    final chord = notes.sublist(i, j)..sort((a, b) => a.key - b.key);
    // Under a longer note that is already on top it is an inner line, and
    // so it is over one that still sounds at the bottom.
    final held = notes
        .take(i)
        .where((m) => m.at + m.length > notes[i].at + 0.05)
        .map((m) => m.key);
    final top = held.any((k) => k > chord.last.key) ? null : chord.last;
    final bottom = held.any((k) => k < chord.first.key) ? null : chord.first;
    switch (take) {
      case Pick.top:
        if (top != null) out.add(top);
      case Pick.rest:
        out.addAll(chord.where((n) => !identical(n, top)));
      case Pick.bottom:
        if (bottom != null) out.add(bottom);
      case Pick.all:
        break;
    }
    i = j;
  }
  return out;
}

/// A part of a tune, ready to be rendered: this can be done beside the
/// others.
Audio renderPart(TunePart p, Patch sound, List<PlayedNote> notes) {
  if (notes.isEmpty) throw FormatException('"${p.name}" has no notes to play');
  for (final k in p.change.keys) {
    if (!paramById.containsKey(k)) {
      throw FormatException('"${p.name}": no control "$k"');
    }
  }
  return render(sound.copyWith(change: p.change), notes: notes);
}

/// The parts of a tune put together: each to its level and place, the whole
/// to the loudness the tune asks for, and never over the top.
class Mix {
  /// [part] gives each part's sound, rendered by [renderPart]; it is asked
  /// for one at a time, so they need not all be in memory. Parts that are
  /// off are not asked for.
  Mix(this.tune, this.part) {
    var l = Float64List(0), r = Float64List(0);
    for (var i = 0; i < tune.parts.length; i++) {
      final p = tune.parts[i];
      if (p.off) {
        _gains.add((0, 0));
        continue;
      }
      final a = part(i);
      rate = a.rate;
      // Room for the sum to end on nothing.
      final n = a.length + a.rate ~/ 20;
      if (n > l.length) {
        l = Float64List(n)..setAll(0, l);
        r = Float64List(n)..setAll(0, r);
      }
      final g = _ratio(p.level - 20 - Report.of(a).loudness);
      final (gl, gr) = (g * math.sqrt(1 - p.pan), g * math.sqrt(1 + p.pan));
      _gains.add((gl, gr));
      final x = a.channels.first, y = a.channels.last;
      for (var k = 0; k < a.length; k++) {
        l[k] += x[k] * gl;
        r[k] += y[k] * gr;
      }
    }
    final n = l.length;
    if (n == 0) throw const FormatException('every part is off');
    _all = _ratio(tune.loudness - Report.of(Audio([l, r], rate)).loudness);
    final b = Float32List(n * 2);
    for (var k = 0; k < n; k++) {
      b[k * 2] = l[k] * _all;
      b[k * 2 + 1] = r[k] * _all;
    }
    final gains = Float32List(n);
    Limiter(rate.toDouble()).process(b, n, gains);
    // It looks ahead a little, so what it gives is that much late.
    const late = Limiter.ahead;
    _turned = Float32List(n)..fillRange(math.max(0, n - late), n, 1);
    for (var k = 0; k < n; k++) {
      final from = k + late;
      if (from < n) _turned[k] = gains[from];
      l[k] = from < n ? b[from * 2] : 0;
      r[k] = from < n ? b[from * 2 + 1] : 0;
    }
    whole = Audio([l, r], rate);
  }

  final Tune tune;
  final Audio Function(int i) part;
  late final Audio whole;
  late int rate;
  final _gains = <(double, double)>[];
  late final double _all;

  /// What the limiter turned the whole to, sample by sample.
  late final Float32List _turned;

  static double _ratio(double db) => math.pow(10, db / 20).toDouble();

  /// Part [i] as it is in the whole, and as long: all of them added up are
  /// the whole.
  Audio only(int i) {
    final n = whole.length;
    final l = Float64List(n), r = Float64List(n);
    if (!tune.parts[i].off) {
      final a = part(i);
      final (gl, gr) = _gains[i];
      final x = a.channels.first, y = a.channels.last;
      for (var k = 0; k < a.length; k++) {
        l[k] = x[k] * gl * _all * _turned[k];
        r[k] = y[k] * gr * _all * _turned[k];
      }
    }
    return Audio([l, r], rate);
  }
}

/// A tune with its score and sounds in it, however it was written: as files
/// beside each other, or as the one file [toText] makes, which needs no
/// other.
class TuneFile {
  TuneFile._(this._json)
    : tune = Tune._read(_json),
      score = Score._read(_json['score']! as Map<String, Object?>),
      sounds = [
        for (final p in _json['parts']! as List)
          Patch.fromText(jsonEncode((p as Map)['sound'])),
      ];

  final Map<String, Object?> _json;
  final Tune tune;
  final Score score;

  /// The sound of each part.
  final List<Patch> sounds;

  /// The files [text] names, by their paths from the tune.
  static Set<String> needs(String text) {
    final t = Tune.fromText(text);
    return {
      if (t.score.isNotEmpty) t.score,
      for (final p in t.parts)
        if (p.sound.isNotEmpty) p.sound,
    };
  }

  /// [files] holds the text of each file it [needs].
  static TuneFile fromText(
    String text, [
    Map<String, String> files = const {},
  ]) {
    needs(text);
    final j = _open(text, Tune.format, 'tune');
    Object? inside(Object? v) => v is! String
        ? v
        : jsonDecode(files[v] ?? (throw FormatException('$v is not there')));
    try {
      return TuneFile._({
        ...j,
        'score': inside(j['score']),
        'parts': [
          for (final p in j['parts']! as List)
            {...p as Map<String, Object?>, 'sound': inside(p['sound'])},
        ],
      });
    } on TypeError catch (e) {
      throw FormatException('something in it is of the wrong kind ($e)');
    }
  }

  /// The same with some things set differently: [level] and [off] by part.
  TuneFile change({
    String? name,
    double? speed,
    Map<int, double> level = const {},
    Map<int, bool> off = const {},
  }) => TuneFile._({
    ..._json,
    'name': ?name,
    'speed': ?speed,
    'parts': [
      for (final (i, p) in (_json['parts']! as List).indexed)
        {...p as Map<String, Object?>, 'level': ?level[i], 'off': ?off[i]},
    ],
  });

  String toText() {
    final out = StringBuffer('{\n');
    for (final e in _json.entries) {
      if (e.key == 'score' || e.key == 'parts') continue;
      out.writeln('  ${jsonEncode(e.key)}: ${jsonEncode(e.value)},');
    }
    final parts = (_json['parts']! as List).map((p) => '    ${jsonEncode(p)}');
    out
      ..writeln('  "parts": [\n${parts.join(',\n')}\n  ],')
      ..writeln('  "score": ${score.toText().trimRight()}')
      ..writeln('}');
    return out.toString();
  }
}
