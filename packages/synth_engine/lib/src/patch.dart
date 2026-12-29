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

/// The kinds of sound there are, to find one by.
const soundKinds = [
  'Bass',
  'Lead',
  'Keys',
  'Pluck',
  'Bells',
  'Pad',
  'Strings',
  'Brass',
  'Organ',
  'Voices',
  'Winds',
  'Patterns',
  'Drums',
  'Game effects',
  'Machines',
  'Atmosphere',
];

class Patch {
  Patch({
    required this.name,
    this.about = '',
    this.kind = '',
    Map<String, double>? values,
    this.recording,
    this.made,
    this.links = const [],
    this.second,
    this.layers = const [],
    this.play = const [],
  }) : _values = {
         for (final e in (values ?? const <String, double>{}).entries)
           e.key: paramById[e.key]!.clamp(e.value),
       };

  static const format = 'synth-sound/1';

  final String name;
  final String about;

  /// One of [soundKinds], or nothing.
  final String kind;
  final Map<String, double> _values;

  /// The WAV it uses, as a path beside the sound file.
  final String? recording;

  /// Or another sound that plays its own notes into the recording. (It has
  /// no recording itself.)
  final Patch? made;
  final List<PlayedNote> play;

  /// What moves what (see [Link]).
  final List<Link> links;

  /// Another sound that this one turns into, as far as `blend.place`
  /// says. (A second sound of its own is left out.)
  final Patch? second;

  /// Whole sounds that play along with this one, each with its own
  /// effects and its own `zone` of keys and touch. (They have no layers of
  /// their own.)
  final List<Patch> layers;

  /// Layers a sound can have beside itself.
  static const mostLayers = 3;

  /// This sound by itself and then its layers.
  List<Patch> get sounds => [
    if (layers.isEmpty) this else withLayers(const []),
    ...layers,
  ];

  /// Whether it answers to [key] pressed this hard.
  bool answers(int key, double velocity) =>
      key >= this['zone.low'] &&
      key <= this['zone.high'] &&
      velocity >= this['zone.soft'] &&
      (velocity < this['zone.hard'] || this['zone.hard'] == 1);

  double operator [](String id) => _values[id] ?? paramById[id]!.def;

  Patch copyWith({
    String? name,
    String? about,
    String? kind,
    Map<String, double>? change,
    String? recording,
    Patch? made,
    List<Link>? links,
    Patch? second,
    List<PlayedNote>? play,
  }) => Patch(
    name: name ?? this.name,
    about: about ?? this.about,
    kind: kind ?? this.kind,
    values: {..._values, ...?change},
    recording: made != null ? null : recording ?? this.recording,
    made: recording != null ? null : made ?? this.made,
    links: links ?? this.links,
    second: second ?? this.second,
    layers: layers,
    play: play ?? this.play,
  );

  /// This sound without its second one, or with [other] for it.
  Patch withSecond(Patch? other) => Patch(
    name: name,
    about: about,
    kind: kind,
    values: _values,
    recording: recording,
    made: made,
    links: links,
    second: other,
    layers: layers,
    play: play,
  );

  /// This sound with [all] for its layers.
  Patch withLayers(List<Patch> all) => Patch(
    name: name,
    about: about,
    kind: kind,
    values: _values,
    recording: recording,
    made: made,
    links: links,
    second: second,
    layers: all,
    play: play,
  );

  Map<String, Object> toJson() => {
    'format': format,
    ..._both(),
    if (layers.isNotEmpty) 'layers': [for (final l in layers) l._both()],
    if (play.isNotEmpty) 'play': [for (final n in play) n.toJson()],
  };

  Map<String, Object> _played() => toJson()..remove('format');

  /// Whether any part of it plays a recording of any kind.
  bool get records => [
    for (final s in sounds) ...[s, ?s.second],
  ].any((s) => s.recording != null || s.made != null);

  /// This sound with one long note to play, the first of its own: what is
  /// recorded of it to be played on every key.
  Patch held([double seconds = 4]) {
    final n = play.firstOrNull;
    return copyWith(
      play: [PlayedNote(n?.key ?? 60, 0, seconds, n?.velocity ?? 0.8)],
    );
  }

  Map<String, Object> _both() => {
    ..._body(),
    if (second != null) 'second': second!._body(),
  };

  Map<String, Object> _body() {
    final out = <String, Map<String, Object>>{};
    for (final p in params) {
      final v = this[p.id];
      if (v == p.def || rowOf(p) != null) continue;
      (out[p.section] ??= {})[p.name] = p.choices != null
          ? p.choices![v.round()]
          : p.whole
          ? v.round()
          : double.parse(v.toStringAsFixed(5));
    }
    for (final MapEntry(key: section, value: all) in listRows.entries) {
      for (final row in all) {
        final list = [
          for (var n = 1; n <= mostSteps; n++) this['$section.$row$n'],
        ];
        final def = paramById['$section.${row}1']!.def;
        final last = list.lastIndexWhere((v) => v != def);
        if (last < 0) continue;
        (out[section] ??= {})[row] = [
          for (final v in list.take(last + 1))
            v == v.roundToDouble()
                ? v.round()
                : double.parse(v.toStringAsFixed(5)),
        ];
      }
    }
    return {
      'name': name,
      if (about.isNotEmpty) 'about': about,
      if (kind.isNotEmpty) 'kind': kind,
      'recording': ?made?._played() ?? recording,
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
        'kind',
        'recording',
        'links',
        'second',
        'layers',
        'play',
      }.contains(key)) {
        continue;
      }
      if (!sections.containsKey(key) || e.value is! Map) {
        bad('no section "$key" (there are ${sections.keys.join(', ')})');
        continue;
      }
      final all = <String, Object?>{};
      for (final f in (e.value as Map).entries) {
        final list = f.value;
        if (!listRows.containsKey(key) || list is! List) {
          all['${f.key}'] = f.value;
          continue;
        }
        if (list.length > mostSteps) {
          bad('$key.${f.key} has at most $mostSteps steps');
        }
        for (final (i, v) in list.take(mostSteps).indexed) {
          all['${f.key}${i + 1}'] = v;
        }
      }
      for (final f in all.entries) {
        final id = '$key.${f.key}';
        final p = paramById[id];
        if (p == null) {
          final there = {
            for (final p in params)
              if (p.section == key) rowOf(p) ?? p.name,
          };
          bad('no control "$id" (there are ${there.join(', ')})');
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
    if (other is Map && other['layers'] != null) {
      bad('a second sound has no layers');
    }
    var from = j['recording'];
    if (from != null && from is! String && from is! Map) {
      bad('"recording" is a WAV file\'s path or a sound: {...}');
      from = null;
    }
    Patch? made;
    if (from is Map) {
      made = _read(from, (s) => bad('recording: $s'));
      if (made.records) {
        bad('recording: a sound that is recorded has no recording of its own');
        made = null;
      } else if (made.play.isEmpty) {
        bad('recording: a sound that is recorded needs notes: "play": [...]');
        made = null;
      }
    }
    final layers = <Patch>[];
    final along = j['layers'] ?? const [];
    if (along is! List) bad('"layers" is a list of sounds');
    for (final (i, l) in (along is List ? along : const []).indexed) {
      final who = 'layer ${i + 1}';
      if (i == mostLayers) {
        bad('a sound has at most $mostLayers layers');
        break;
      }
      if (l is! Map) {
        bad('$who is a sound: {...}');
        continue;
      }
      if (l['layers'] != null) bad('$who has no layers of its own');
      layers.add(_read({...l}..remove('layers'), (s) => bad('$who: $s')));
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
    final kind = '${j['kind'] ?? ''}', known = soundKinds.contains(kind);
    if (kind.isNotEmpty && !known) {
      bad('no kind "$kind" (there are ${soundKinds.join(', ')})');
    }
    return Patch(
      name: '${j['name'] ?? 'Untitled'}',
      about: '${j['about'] ?? ''}',
      kind: known ? kind : '',
      values: values,
      recording: from is String ? from : null,
      made: made,
      links: links,
      second: other is Map
          ? _read(
              {...other}
                ..remove('second')
                ..remove('layers'),
              (s) => bad('second: $s'),
            )
          : null,
      layers: layers,
      play: play,
    );
  }
}
