// Which note each key is: the tuning, the scale keys are kept to, and the
// chord one key plays.
import 'dart:math' as math;
import 'dart:typed_data';

import 'params.dart';
import 'patch.dart';

const tunings = [
  'equal',
  'pure',
  'fifths',
  'meantone',
  'old_organ',
  'rast',
  'bayati',
  'gamelan_five',
  'gamelan_seven',
  'nineteen',
  'quarter_tones',
  'own',
];

/// Where the twelve keys from the root lie in cents, for the tunings that
/// come round every twelve keys. Two keys may be the same note.
const _cents = <String, List<double>>{
  'pure': [
    0,
    111.73,
    203.91,
    315.64,
    386.31,
    498.04,
    590.22,
    701.96,
    813.69,
    884.36,
    1017.6,
    1088.27,
  ], //
  'fifths': [
    0,
    90.22,
    203.91,
    294.13,
    407.82,
    498.04,
    611.73,
    701.96,
    792.18,
    905.87,
    996.09,
    1109.78,
  ], //
  'meantone': [
    0,
    76.05,
    193.16,
    310.26,
    386.31,
    503.42,
    579.47,
    696.58,
    772.63,
    889.74,
    1006.84,
    1082.89,
  ], //
  'old_organ': [
    0,
    90.22,
    192.18,
    294.13,
    390.23,
    498.04,
    588.27,
    696.09,
    792.18,
    888.27,
    996.09,
    1092.18,
  ], //
  'rast': [0, 100, 200, 300, 350, 500, 600, 700, 800, 900, 1000, 1050],
  'bayati': [0, 150, 150, 300, 400, 500, 600, 700, 800, 900, 1000, 1100],
  'gamelan_five': [0, 0, 240, 240, 480, 480, 720, 720, 720, 960, 960, 1200], //
  'gamelan_seven': [
    0,
    120,
    120,
    258,
    258,
    539,
    539,
    675,
    785,
    785,
    943,
    943,
  ], //
};

/// The notes of each scale from its root.
const scales = <String, List<int>>{
  'off': [],
  'major': [0, 2, 4, 5, 7, 9, 11],
  'minor': [0, 2, 3, 5, 7, 8, 10],
  'harmonic_minor': [0, 2, 3, 5, 7, 8, 11],
  'dorian': [0, 2, 3, 5, 7, 9, 10],
  'phrygian': [0, 1, 3, 5, 7, 8, 10],
  'lydian': [0, 2, 4, 6, 7, 9, 11],
  'mixolydian': [0, 2, 4, 5, 7, 9, 10],
  'five_major': [0, 2, 4, 7, 9],
  'five_minor': [0, 3, 5, 7, 10],
  'blues': [0, 3, 5, 6, 7, 10],
  'whole_tones': [0, 2, 4, 6, 8, 10],
  'half_whole': [0, 1, 3, 4, 6, 7, 9, 10],
  'hirajoshi': [0, 2, 3, 7, 8],
  'double_harmonic': [0, 1, 4, 5, 7, 8, 11],
};

/// What one key plays, in semitones from it. `in_key` takes every second
/// note of the scale, so that each key has the chord that belongs there.
const chords = <String, List<int>>{
  'off': [0],
  'octave': [0, 12],
  'fifth': [0, 7],
  'fifth_octave': [0, 7, 12],
  'major': [0, 4, 7],
  'minor': [0, 3, 7],
  'sus2': [0, 2, 7],
  'sus4': [0, 5, 7],
  'diminished': [0, 3, 6],
  'augmented': [0, 4, 8],
  'six': [0, 4, 7, 9],
  'seven': [0, 4, 7, 10],
  'major_seven': [0, 4, 7, 11],
  'minor_seven': [0, 3, 7, 10],
  'nine': [0, 4, 7, 10, 14],
  'minor_nine': [0, 3, 7, 10, 14],
  'fourths': [0, 5, 10, 15],
  'in_key': [],
  'in_key_seven': [],
  'own': [0],
};

const rootNames = [
  'C', 'C#', 'D', 'D#', 'E', 'F', //
  'F#', 'G', 'G#', 'A', 'A#', 'B',
];

const strumWays = ['up', 'down', 'by_turns'];

/// The most notes one key can play.
const mostInChord = 6;

int _at(String id) => params.indexWhere((p) => p.id == id);
final _root = _at('scale.root'), _keep = _at('scale.keep');
final _kind = _at('chord.kind'), _turn = _at('chord.turn');
final _open = _at('chord.open'), _bass = _at('chord.bass');
final _mine = _at('chord.own1');

/// The pitch of every key, as a key number with a fraction. Null when each
/// is just what it says.
Float64List? tunedKeys(Patch p) {
  final kind = tunings[p['scale.tuning'].round()], a4 = p['scale.a4'];
  if (kind == 'equal' && a4 == 440) return null;
  final root = p['scale.root'].round();
  final up = 12 * math.log(a4 / 440) / math.ln2;
  // Equal steps of another size go out from the root nearest to C4.
  final mid = 60 + (root > 6 ? root - 12 : root);
  final own = [
    for (var i = 0; i < 12; i++)
      kind == 'own' ? i * 100 + p['scale.own${i + 1}'] : i * 100.0,
  ];
  final cents = _cents[kind] ?? own;
  return Float64List.fromList([
    for (var k = 0; k < 128; k++)
      up +
          switch (kind) {
            'nineteen' => mid + (k - mid) * 12 / 19,
            'quarter_tones' => mid + (k - mid) / 2,
            _ => k + cents[(k - root) % 12] / 100 - (k - root) % 12,
          },
  ]);
}

/// [key], or the nearest key that is in the scale (the lower of two).
int kept(Float64List s, int key) {
  final scale = scales.values.elementAt(s[_keep].round());
  if (scale.isEmpty) return key;
  final root = s[_root].round();
  for (var d = 0; d < 12; d++) {
    for (final k in [key - d, key + d]) {
      if (k >= 0 && k < 128 && scale.contains((k - root) % 12)) return k;
    }
  }
  return key;
}

/// The notes [key] plays, the lowest first.
List<int> chordOf(Float64List s, int key) {
  key = kept(s, key);
  final kind = chords.keys.elementAt(s[_kind].round());
  if (kind == 'off') return [key];
  var notes = <int>[];
  if (kind.startsWith('in_key')) {
    var scale = scales.values.elementAt(s[_keep].round());
    if (scale.isEmpty) scale = scales['major']!;
    final root = s[_root].round(), from = (key - root) % 12;
    // A key between two of the scale's goes by the one below it.
    final i = scale.lastIndexWhere((n) => n <= from), n = scale.length;
    final low = key - from;
    notes = [
      for (var k = 0; k < (kind == 'in_key' ? 3 : 4); k++)
        low + scale[(i + 2 * k) % n] + 12 * ((i + 2 * k) ~/ n),
    ];
  } else {
    notes = [for (final n in chords[kind]!) key + n];
    if (kind == 'own') {
      for (var i = 0; i < 4; i++) {
        final n = s[_mine + i].round();
        if (n != 0) notes.add(key + n);
      }
      notes.sort();
    }
  }
  for (var i = s[_turn].round(); i > 0; i--) {
    notes = [...notes.skip(1), notes.first + 12]..sort();
  }
  if (s[_open] > 0.5) {
    notes = [for (final (i, n) in notes.indexed) i.isOdd ? n + 12 : n]..sort();
  }
  if (s[_bass] > 0.5) notes = [key - 12, ...notes]..sort();
  return {
    for (final n in notes)
      if (n >= 0 && n < 128) n,
  }.toList();
}
