// A sound: the controls that differ from their defaults, the recording
// it uses and the notes that show it off, as a readable text file.
import 'dart:convert';

import 'links.dart';
import 'params.dart';

/// A note to play: [key] (60 = C4), at [at] seconds for [length].
class PlayedNote {
  const PlayedNote(this.key, this.at, this.length, [this.velocity = 0.8]);

  final int key;
  final double at, length, velocity;

  Map<String, Object> toJson() => {
    'note': noteName(key),
    'at': at,
    'for': length,
    if (velocity != 0.8) 'velocity': velocity,
  };
}

const _names = [
  'C',
  'C#',
  'D',
  'D#',
  'E',
  'F',
  'F#',
  'G',
  'G#',
  'A',
  'A#',
  'B',
];

String noteName(int key) => '${_names[key % 12]}${key ~/ 12 - 1}';

/// `C4`, `F#2`, `Bb3` or a plain number.
int parseNote(Object? n) {
  if (n is num) return n.round().clamp(0, 127);
  final m = RegExp(r'^([A-Ga-g])([#b]?)(-?\d)$').firstMatch('$n'.trim());
  if (m == null) throw FormatException('"$n" is not a note (C4, F#2, 60)');
  var k = _names.indexOf(m[1]!.toUpperCase());
  if (m[2] == '#') k++;
  if (m[2] == 'b') k--;
  return (k + 12 * (int.parse(m[3]!) + 1)).clamp(0, 127);
}

class Patch {
  Patch({
    required this.name,
    this.about = '',
    Map<String, double>? values,
    this.recording,
    this.links = const [],
    this.second,
    this.play = const [],
  }) : _values = {
         for (final e in (values ?? const <String, double>{}).entries)
           e.key: paramById[e.key]!.clamp(e.value),
       };

  static const format = 'synth-sound/1';

  final String name;
  final String about;
  final Map<String, double> _values;

  /// The WAV it uses, as a path beside the sound file.
  final String? recording;
  final List<PlayedNote> play;

  /// What moves what (see [Link]).
  final List<Link> links;

  /// Another sound that this one turns into, as far as `blend.place`
  /// says. (A second sound of its own is left out.)
  final Patch? second;

  double operator [](String id) => _values[id] ?? paramById[id]!.def;

  Patch copyWith({
    String? name,
    String? about,
    Map<String, double>? change,
    String? recording,
    List<Link>? links,
    Patch? second,
    List<PlayedNote>? play,
  }) => Patch(
    name: name ?? this.name,
    about: about ?? this.about,
    values: {..._values, ...?change},
    recording: recording ?? this.recording,
    links: links ?? this.links,
    second: second ?? this.second,
    play: play ?? this.play,
  );

  /// This sound without its second one, or with [other] for it.
  Patch withSecond(Patch? other) => Patch(
    name: name,
    about: about,
    values: _values,
    recording: recording,
    links: links,
    second: other,
    play: play,
  );

  Map<String, Object> toJson() => {
    'format': format,
    ..._body(),
    if (second != null) 'second': second!._body(),
    if (play.isNotEmpty) 'play': [for (final n in play) n.toJson()],
  };

  Map<String, Object> _body() {
    final out = <String, Map<String, Object>>{};
    for (final p in params) {
      final v = this[p.id];
      if (v == p.def) continue;
      (out[p.section] ??= {})[p.name] = p.choices != null
          ? p.choices![v.round()]
          : p.whole
          ? v.round()
          : double.parse(v.toStringAsFixed(5));
    }
    return {
      'name': name,
      if (about.isNotEmpty) 'about': about,
      'recording': ?recording,
      ...out,
      if (links.isNotEmpty) 'links': [for (final l in links) l.toJson()],
    };
  }

  String toText() =>
      '${const JsonEncoder.withIndent('  ').convert(toJson())}\n';

  /// Reads a sound file. What it can't use is told to [problem] (a wrong
  /// name, a value out of range) and left at its default or its limit;
  /// without [problem] that is an error.
  static Patch fromText(String text, {void Function(String)? problem}) {
    void bad(String s) =>
        problem == null ? throw FormatException(s) : problem(s);
    final j = jsonDecode(text);
    if (j is! Map) throw const FormatException('not a sound file');
    if (j['format'] != format) bad('"format" should be "$format"');
    return _read(j, bad);
  }

  static Patch _read(Map<Object?, Object?> j, void Function(String) bad) {
    final values = <String, double>{};
    for (final e in j.entries) {
      final key = '${e.key}';
      if (const {
        'format',
        'name',
        'about',
        'recording',
        'links',
        'second',
        'play',
      }.contains(key)) {
        continue;
      }
      if (!sections.containsKey(key) || e.value is! Map) {
        bad('no section "$key" (there are ${sections.keys.join(', ')})');
        continue;
      }
      for (final f in (e.value as Map).entries) {
        final id = '$key.${f.key}';
        final p = paramById[id];
        if (p == null) {
          final there = params.where((p) => p.section == key);
          bad(
            'no control "$id" (there are ${there.map((p) => p.name).join(', ')})',
          );
          continue;
        }
        double? v;
        if (p.choices != null) {
          final i = p.choices!.indexOf('${f.value}');
          if (i >= 0) v = i.toDouble();
        } else if (f.value is num) {
          v = (f.value as num).toDouble();
        }
        if (v == null) {
          bad(
            '$id can\'t be "${f.value}"'
            '${p.choices == null ? ' (a number)' : ' (${p.choices!.join(', ')})'}',
          );
          continue;
        }
        if (v < p.min || v > p.max) {
          bad('$id is $v, outside ${p.min} to ${p.max}');
        }
        values[id] = v;
      }
    }
    final links = <Link>[];
    final all = j['links'] ?? const [];
    if (all is! List) bad('"links" is a list');
    for (final l in all is List ? all : const []) {
      if (links.length == Link.most) {
        bad('a sound has at most ${Link.most} links');
        break;
      }
      try {
        links.add(Link.fromJson(l));
      } on FormatException catch (e) {
        bad(e.message);
      }
    }
    final other = j['second'];
    if (other != null && other is! Map) bad('"second" is a sound: {...}');
    if (other is Map && other['second'] != null) {
      bad('a second sound has no second sound of its own');
    }
    final play = <PlayedNote>[];
    for (final n in j['play'] as List? ?? const []) {
      final m = n as Map;
      play.add(
        PlayedNote(
          parseNote(m['note']),
          (m['at'] as num? ?? 0).toDouble(),
          (m['for'] as num? ?? 1).toDouble(),
          (m['velocity'] as num? ?? 0.8).toDouble().clamp(0.0, 1.0),
        ),
      );
    }
    return Patch(
      name: '${j['name'] ?? 'Untitled'}',
      about: '${j['about'] ?? ''}',
      values: values,
      recording: j['recording'] as String?,
      links: links,
      second: other is Map
          ? _read({...other}..remove('second'), (s) => bad('second: $s'))
          : null,
      play: play,
    );
  }
}
