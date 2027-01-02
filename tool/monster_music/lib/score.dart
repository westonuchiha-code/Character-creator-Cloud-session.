/// Writing music down: notes as text, chords by name, and the patterns
/// (held chords, stabs, bass lines, arpeggios, drums) that follow them.
///
/// Notes: `a4q` is A in octave 4 for a quarter note. Lengths: w whole,
/// h half, q quarter, e eighth, s sixteenth, t thirty-second; a dot adds
/// half, `3` after it makes it a triplet, `+` adds another length
/// (`c4h+e`). A note without a length takes the last one. `r` rests, `~`
/// lengthens the note before it, `[c4 e4 g4]h` is a chord. After a note:
/// `!` louder, `?` softer, `'` short. `|` ends a bar and is checked.
library;

import 'dsp.dart';

class Ev {
  Ev(this.beat, this.dur, this.midi, this.vel, {this.drum, this.strum = 0});
  double beat, dur;
  int midi;
  double vel;
  String? drum;
  int strum;
  Ev copy() => Ev(beat, dur, midi, vel, drum: drum, strum: strum);
}

class Chord {
  Chord(this.root, this.tones, this.bass, this.name);
  final int root; // pitch class
  final List<int> tones; // intervals from the root
  final int bass; // pitch class
  final String name;
  List<int> get pcs => [for (final t in tones) (root + t) % 12];
}

class ChordSpan {
  ChordSpan(this.beat, this.dur, this.chord);
  final double beat, dur;
  final Chord chord;
}

/// What a pattern knows about the section it plays in.
class Ctx {
  Ctx(this.bars, this.meter, this.chords, this.name);
  final int bars;
  final double meter; // beats in a bar
  final List<ChordSpan> chords;
  final String name;
  double get beats => bars * meter;
  ChordSpan at(double beat) {
    for (var i = chords.length - 1; i >= 0; i--) {
      if (chords[i].beat <= beat + 1e-6) return chords[i];
    }
    return chords.first;
  }

  ChordSpan? after(ChordSpan c) {
    final i = chords.indexOf(c);
    return chords[(i + 1) % chords.length];
  }
}

/// A pattern: gives its notes for a section.
class G {
  G(this.f);
  final List<Ev> Function(Ctx) f;

  G _map(void Function(Ev) m) => G((c) {
        final l = f(c);
        for (final e in l) {
          m(e);
        }
        return l;
      });

  /// Louder or softer (1 is as written).
  G v(double x) => _map((e) => e.vel *= x);

  /// Up or down by semitones.
  G up(int semis) => _map((e) => e.midi += semis);
  G oct(int n) => up(12 * n);

  /// Notes shortened to this share of their length.
  G gate(double x) => _map((e) => e.dur *= x);

  /// Only the bars from [a] up to, not with, [b] (counted from 0).
  G bars(int a, int b) => G((c) {
        final lo = a * c.meter, hi = b * c.meter;
        return [
          for (final e in f(c))
            if (e.beat >= lo - 1e-6 && e.beat < hi - 1e-6) e
        ];
      });

  /// Grows from [a] to [b] times its loudness over the section.
  G swell(double a, double b) => G((c) {
        final l = f(c);
        for (final e in l) {
          e.vel *= a + (b - a) * (e.beat / c.beats);
        }
        return l;
      });

  /// Both at once.
  G operator +(G o) => G((c) => [...f(c), ...o.f(c)]);

  /// This, with [o] doubling it so many semitones away.
  G dbl(int semis, [double vel = 0.7]) => G((c) {
        final l = f(c);
        return [
          ...l,
          for (final e in l)
            e.copy()
              ..midi += semis
              ..vel *= vel
        ];
      });
}

const _lens = {'w': 4.0, 'h': 2.0, 'q': 1.0, 'e': 0.5, 's': 0.25, 't': 0.125};
const _pcs = {'c': 0, 'd': 2, 'e': 4, 'f': 5, 'g': 7, 'a': 9, 'b': 11};

class _Scan {
  _Scan(this.s);
  final String s;
  int i = 0;
  bool get done => i >= s.length;
  String get ch => s[i];
  bool isAt(String chars) => !done && chars.contains(s[i]);
}

int? _pitch(_Scan sc) {
  if (sc.done || !_pcs.containsKey(sc.ch)) return null;
  final save = sc.i;
  var pc = _pcs[sc.ch]!;
  sc.i++;
  // Accidentals: a 'b' is a flat only when an accidental or digit follows.
  while (!sc.done) {
    if (sc.ch == '#') {
      pc++;
      sc.i++;
    } else if (sc.ch == 'b' &&
        sc.i + 1 < sc.s.length &&
        'b#-0123456789'.contains(sc.s[sc.i + 1])) {
      pc--;
      sc.i++;
    } else {
      break;
    }
  }
  if (sc.done || !'0123456789'.contains(sc.ch)) {
    sc.i = save;
    return null;
  }
  final oct = int.parse(sc.ch);
  sc.i++;
  return 12 * (oct + 1) + pc;
}

double? _length(_Scan sc) {
  if (sc.done || !_lens.containsKey(sc.ch)) return null;
  var total = 0.0;
  while (true) {
    var d = _lens[sc.ch]!;
    sc.i++;
    var add = d / 2;
    while (sc.isAt('.')) {
      d += add;
      add /= 2;
      sc.i++;
    }
    if (sc.isAt('3')) {
      d *= 2 / 3;
      sc.i++;
    }
    total += d;
    if (sc.isAt('+') && sc.i + 1 < sc.s.length && _lens.containsKey(sc.s[sc.i + 1])) {
      sc.i++;
      continue;
    }
    break;
  }
  return total;
}

/// Parses note text to events; [meter] checks the bar lines.
List<Ev> parseNotes(String text, double meter,
    {double vel = 0.78, double gate = 0.96, String where = ''}) {
  final out = <Ev>[];
  var beat = 0.0;
  var len = 1.0;
  var last = <Ev>[];
  final tokens = <String>[];
  // Split on spaces, keeping chords together.
  final sb = StringBuffer();
  var depth = 0;
  for (final c in text.split('')) {
    if (c == '[') depth++;
    if (c == ']') depth--;
    if ((c == ' ' || c == '\n' || c == '\t') && depth == 0) {
      if (sb.isNotEmpty) tokens.add(sb.toString());
      sb.clear();
    } else {
      sb.write(c);
    }
  }
  if (sb.isNotEmpty) tokens.add(sb.toString());
  var bar = 0;
  for (final tok in tokens) {
    Never bad(String why) =>
        throw FormatException('$where: "$tok" $why (bar ${bar + 1})');
    if (tok == '|') {
      bar++;
      final want = bar * meter;
      if ((beat - want).abs() > 1e-4) {
        throw FormatException(
            '$where: bar $bar ends at beat $beat, not $want');
      }
      continue;
    }
    final sc = _Scan(tok);
    final pitches = <int>[];
    var rest = false, tie = false;
    if (sc.ch == '[') {
      sc.i++;
      while (!sc.done && sc.ch != ']') {
        if (sc.ch == ' ') {
          sc.i++;
          continue;
        }
        final p = _pitch(sc);
        if (p == null) bad('has a bad chord note');
        pitches.add(p);
      }
      if (sc.done) bad('chord not closed');
      sc.i++;
    } else if (sc.ch == 'r') {
      rest = true;
      sc.i++;
    } else if (sc.ch == '~') {
      tie = true;
      sc.i++;
    } else {
      final p = _pitch(sc);
      if (p == null) bad('is not a note');
      pitches.add(p);
    }
    final l = _length(sc);
    if (l != null) len = l;
    var v = vel, g = gate;
    while (!sc.done) {
      switch (sc.ch) {
        case '!':
          v *= 1.2;
        case '?':
          v *= 0.72;
        case "'":
          g = 0.45;
        default:
          bad('has something unknown: ${sc.ch}');
      }
      sc.i++;
    }
    if (tie) {
      for (final e in last) {
        e.dur += len;
      }
    } else if (!rest) {
      pitches.sort();
      last = [
        for (var k = 0; k < pitches.length; k++)
          Ev(beat, len * g, pitches[k], v.clamp(0.05, 1.0), strum: k)
      ];
      out.addAll(last);
    } else {
      last = [];
    }
    beat += len;
  }
  // The total length rides along as a marker.
  out.add(Ev(beat, 0, -1, 0));
  return out;
}

List<Ev> _tile(List<Ev> evs, double length, Ctx c, String where) {
  if (length <= 0) return [];
  final times = c.beats / length;
  if ((times - times.round()).abs() > 1e-4 || times < 1 - 1e-4) {
    throw FormatException(
        '$where in "${c.name}": $length beats do not fill ${c.beats}');
  }
  return [
    for (var k = 0; k < times.round(); k++)
      for (final e in evs) e.copy()..beat += k * length
  ];
}

/// Written notes. Shorter than the section: repeated to fill it.
G n(String text, {double vel = 0.78, double gate = 0.96}) => G((c) {
      final evs = parseNotes(text, c.meter,
          vel: vel, gate: gate, where: '${c.name}: ${_short(text)}');
      final length = evs.removeLast().beat;
      return _tile(evs, length, c, _short(text));
    });

String _short(String s) {
  final t = s.trim().replaceAll(RegExp(r'\s+'), ' ');
  return t.length > 28 ? '${t.substring(0, 28)}...' : t;
}

const _qual = <String, List<int>>{
  '': [0, 4, 7],
  'm': [0, 3, 7],
  '5': [0, 7],
  '7': [0, 4, 7, 10],
  'm7': [0, 3, 7, 10],
  'maj7': [0, 4, 7, 11],
  'mM7': [0, 3, 7, 11],
  'dim': [0, 3, 6],
  'dim7': [0, 3, 6, 9],
  'm7b5': [0, 3, 6, 10],
  'aug': [0, 4, 8],
  'sus4': [0, 5, 7],
  'sus2': [0, 2, 7],
  '7sus4': [0, 5, 7, 10],
  '6': [0, 4, 7, 9],
  'm6': [0, 3, 7, 9],
  'add9': [0, 4, 7, 14],
  'madd9': [0, 3, 7, 14],
  '9': [0, 4, 7, 10, 14],
  'm9': [0, 3, 7, 10, 14],
  'maj9': [0, 4, 7, 11, 14],
  '7b9': [0, 4, 7, 10, 13],
  '7#5': [0, 4, 8, 10],
  'mb6': [0, 3, 7, 8],
};

int _pcOf(String s) {
  var pc = _pcs[s[0].toLowerCase()]!;
  for (final c in s.substring(1).split('')) {
    if (c == '#') pc++;
    if (c == 'b') pc--;
  }
  return (pc + 12) % 12;
}

Chord parseChord(String s) {
  final m = RegExp(r'^([A-G][#b]?)([^/]*)(?:/([A-G][#b]?))?$').firstMatch(s);
  if (m == null) throw FormatException('bad chord "$s"');
  final tones = _qual[m.group(2)!];
  if (tones == null) throw FormatException('unknown chord kind in "$s"');
  final root = _pcOf(m.group(1)!);
  return Chord(root, tones, m.group(3) == null ? root : _pcOf(m.group(3)!), s);
}

/// `Am | F G | C:3 E7:1 | %`: bars, chords sharing a bar evenly unless a
/// length in beats is given, `%` the bar before again. Repeats to fill.
List<ChordSpan> parseChords(String text, int bars, double meter) {
  final parts = text.split('|').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  final out = <ChordSpan>[];
  var prev = <ChordSpan>[];
  for (var b = 0; b < bars; b++) {
    final src = parts[b % parts.length];
    final start = b * meter;
    List<ChordSpan> mine;
    if (src == '%') {
      mine = [
        for (final p in prev)
          ChordSpan(p.beat - (b - 1) * meter + start, p.dur, p.chord)
      ];
    } else {
      final toks = src.split(RegExp(r'\s+'));
      mine = [];
      var at = start;
      for (final t in toks) {
        final bits = t.split(':');
        final d = bits.length > 1 ? double.parse(bits[1]) : meter / toks.length;
        mine.add(ChordSpan(at, d, parseChord(bits[0])));
        at += d;
      }
    }
    out.addAll(mine);
    prev = mine;
  }
  return out;
}

/// The notes of a chord gathered round [center].
List<int> voicing(Chord c, int center, int voices) {
  var pcs = c.pcs.toList();
  if (pcs.length > voices) {
    // Drop the fifth first, then the root (the bass has it).
    final fifth = (c.root + 7) % 12;
    if (pcs.contains(fifth)) pcs.remove(fifth);
    if (pcs.length > voices) pcs.remove(c.root);
    while (pcs.length > voices) {
      pcs.removeLast();
    }
  }
  final out = <int>[];
  for (final pc in pcs) {
    var m = center - 6 + ((pc - (center - 6)) % 12 + 12) % 12;
    if (m > center + 5) m -= 12;
    out.add(m);
  }
  out.sort();
  if (voices > pcs.length) {
    // Double from the bottom, an octave up.
    var k = 0;
    while (out.length < voices) {
      out.add(out[k++] + 12);
    }
    out.sort();
  }
  return out;
}

double _stepVel(String ch) => switch (ch) {
      'X' => 1.0,
      'x' => 0.78,
      'o' => 0.42,
      _ => 0,
    };

/// Chords, held (no [rhythm]) or struck on the rhythm's `x` (one bar of
/// steps, `X` loud, `o` soft, `-` holds on, `.` rests).
G chords(
        {int center = 60,
        int voices = 3,
        String? rhythm,
        double vel = 0.7,
        double gate = 0.98}) =>
    G((c) {
      final out = <Ev>[];
      if (rhythm == null) {
        for (final s in c.chords) {
          final v = voicing(s.chord, center, voices);
          for (var k = 0; k < v.length; k++) {
            out.add(Ev(s.beat, s.dur * gate, v[k], vel, strum: k));
          }
        }
        return out;
      }
      final bars = rhythm.split('|').map((s) => s.replaceAll(' ', '')).toList();
      for (var b = 0; b < c.bars; b++) {
        final pat = bars[b % bars.length];
        final step = c.meter / pat.length;
        for (var i = 0; i < pat.length; i++) {
          final sv = _stepVel(pat[i]);
          if (sv == 0) continue;
          var len = 1;
          while (i + len < pat.length && pat[i + len] == '-') {
            len++;
          }
          final beat = b * c.meter + i * step;
          final v = voicing(c.at(beat).chord, center, voices);
          for (var k = 0; k < v.length; k++) {
            out.add(Ev(beat, len * step * gate, v[k], vel * sv / 0.78, strum: k));
          }
        }
      }
      return out;
    });

/// A bass line on a bar of steps: `1` root, `3` third, `5` fifth, `7`
/// seventh, `8` the octave, `l` the fifth below, `a` a semitone under the
/// next chord's root, `A` one over it, `-` holds, `.` rests.
G bass(String pattern, {int low = 28, double vel = 0.8, double gate = 0.92}) =>
    G((c) {
      final out = <Ev>[];
      final bars = pattern.split('|').map((s) => s.replaceAll(' ', '')).toList();
      for (var b = 0; b < c.bars; b++) {
        final pat = bars[b % bars.length];
        final step = c.meter / pat.length;
        for (var i = 0; i < pat.length; i++) {
          final ch = pat[i];
          if (ch == '.' || ch == '-') continue;
          var len = 1;
          while (i + len < pat.length && pat[i + len] == '-') {
            len++;
          }
          final beat = b * c.meter + i * step;
          final span = c.at(beat);
          final ct = span.chord;
          int rootOf(Chord x) => low + ((x.bass - low) % 12 + 12) % 12;
          final root = rootOf(ct);
          // The chord's notes above the bass note, nearest first.
          final above = [
            for (final t in ct.tones)
              if (t < 12 && (ct.root + t - ct.bass) % 12 != 0)
                ((ct.root + t - ct.bass) % 12 + 12) % 12
          ]..sort();
          int tone(int k, int fallback) =>
              above.isEmpty ? fallback : above[k < above.length ? k : above.length - 1];
          final m = switch (ch) {
            '1' => root,
            '3' => root + tone(0, 7),
            '5' => root + (above.length >= 2 ? above[1] : 7),
            '7' => root + (above.length >= 3 ? above[2] : 10),
            '8' => root + 12,
            'l' => root - 12 + (above.length >= 2 ? above[1] : 7) < low - 5
                ? root + (above.length >= 2 ? above[1] : 7)
                : root - 12 + (above.length >= 2 ? above[1] : 7),
            'a' => rootOf(c.after(span)!.chord) - 1,
            'A' => rootOf(c.after(span)!.chord) + 1,
            _ => throw FormatException('bass: unknown step "$ch"'),
          };
          out.add(Ev(beat, len * step * gate, m, vel * (i == 0 ? 1.08 : 1)));
        }
      }
      return out;
    });

/// An arpeggio on a bar of steps: digits pick chord notes from the bottom
/// of the voicing up (past its top, the next octave).
G arp(String pattern,
        {int center = 60, int voices = 3, double vel = 0.7, double gate = 0.9}) =>
    G((c) {
      final out = <Ev>[];
      final bars = pattern.split('|').map((s) => s.replaceAll(' ', '')).toList();
      for (var b = 0; b < c.bars; b++) {
        final pat = bars[b % bars.length];
        final step = c.meter / pat.length;
        for (var i = 0; i < pat.length; i++) {
          final ch = pat[i];
          if (ch == '.' || ch == '-') continue;
          var len = 1;
          while (i + len < pat.length && pat[i + len] == '-') {
            len++;
          }
          final beat = b * c.meter + i * step;
          final v = voicing(c.at(beat).chord, center, voices);
          final k = int.parse(ch);
          final m = v[k % v.length] + 12 * (k ~/ v.length);
          out.add(Ev(beat, len * step * gate, m, vel));
        }
      }
      return out;
    });

/// Drums: a line of steps for each piece (see drums.dart for the letters).
/// Bars may be split with `|`; [last] replaces lines in the final bar.
G drums(Map<String, String> lines, {Map<String, String>? last, double vel = 1}) =>
    G((c) {
      final out = <Ev>[];
      void bar(int b, String piece, String pat) {
        final step = c.meter / pat.length;
        for (var i = 0; i < pat.length; i++) {
          final sv = _stepVel(pat[i]);
          if (sv == 0) continue;
          out.add(Ev(b * c.meter + i * step, step, 0, (sv * vel).clamp(0, 1),
              drum: piece));
        }
      }

      for (final e in lines.entries) {
        final bars =
            e.value.split('|').map((s) => s.replaceAll(' ', '')).toList();
        for (var b = 0; b < c.bars; b++) {
          if (last != null && b == c.bars - 1) continue;
          bar(b, e.key, bars[b % bars.length]);
        }
      }
      if (last != null) {
        for (final e in last.entries) {
          bar(c.bars - 1, e.key, e.value.replaceAll(' ', ''));
        }
      }
      out.sort((a, b) => a.beat.compareTo(b.beat));
      return out;
    });

/// Power chords (root, fifth, octave) on a bar of steps, for a driven
/// guitar: `x` struck, `-` held on, `.` rest.
G power(String rhythm, {int low = 40, double vel = 0.8, double gate = 0.9, bool octave = true}) =>
    G((c) {
      final out = <Ev>[];
      final bars = rhythm.split('|').map((s) => s.replaceAll(' ', '')).toList();
      for (var b = 0; b < c.bars; b++) {
        final pat = bars[b % bars.length];
        final step = c.meter / pat.length;
        for (var i = 0; i < pat.length; i++) {
          final sv = _stepVel(pat[i]);
          if (sv == 0) continue;
          var len = 1;
          while (i + len < pat.length && pat[i + len] == '-') {
            len++;
          }
          final beat = b * c.meter + i * step;
          final ct = c.at(beat).chord;
          final root = low + ((ct.bass - low) % 12 + 12) % 12;
          final fifth = ct.tones.contains(6) ? 6 : 7;
          final v = vel * sv / 0.78;
          out.add(Ev(beat, len * step * gate, root, v));
          out.add(Ev(beat, len * step * gate, root + fifth, v, strum: 1));
          if (octave) out.add(Ev(beat, len * step * gate, root + 12, v, strum: 2));
        }
      }
      return out;
    });

/// Nothing (to take a part out of a copied section).
final G none = G((c) => []);

String noteName(int m) =>
    '${const ['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B'][m % 12]}${m ~/ 12 - 1}';

// Keeps the import used by the doc comment's neighbours honest.
double beatSeconds(double bpm) => 60 / bpm;
int beatSamples(double bpm) => (60 / bpm * sr).round();
