// A real instrument: many recorded notes in one WAV, end to end, with a
// map in it that says which keys and which touch play which.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'patch.dart' show parseNote;
import 'report.dart' show pitchOf;
import 'wav.dart';

/// One recorded note.
class Zone {
  const Zone({
    required this.from,
    required this.to,
    required this.root,
    required this.low,
    required this.high,
    this.soft = 0,
    this.hard = 1,
    this.gain = 1,
    this.rate,
    this.loop,
    this.follows = true,
  });

  /// Where it is in the WAV, in samples.
  final int from, to;

  /// The key it was played on; 60.2 is C4, a fifth of a semitone sharp.
  final double root;

  /// The keys that play it, and the touch: from [soft] up to [hard].
  final int low, high;
  final double soft, hard;
  final double gain;

  /// Samples a second, when it isn't the WAV's own.
  final int? rate;

  /// Goes round here while the key is held, in samples from its start.
  final (int, int)? loop;

  /// False: every key plays it at its own pitch, as a drum.
  final bool follows;

  bool answers(int key, double velocity) =>
      key >= low &&
      key <= high &&
      velocity >= soft &&
      (velocity < hard || hard >= 1);

  Map<String, Object> toJson() => {
    'from': from,
    'to': to,
    'root': _short(root),
    'keys': [low, high],
    if (soft > 0 || hard < 1) 'touch': [_short(soft), _short(hard)],
    if (gain != 1) 'gain': _short(gain),
    'rate': ?rate,
    if (loop case (final a, final b)) 'loop': [a, b],
    if (!follows) 'follows': false,
  };

  static double _short(double v) => double.parse(v.toStringAsFixed(4));

  static Zone fromJson(Map<String, Object?> j) {
    final keys = j['keys']! as List, touch = j['touch'] as List?;
    final loop = j['loop'] as List?;
    double number(Object? v, double or) => (v as num?)?.toDouble() ?? or;
    return Zone(
      from: j['from']! as int,
      to: j['to']! as int,
      root: number(j['root'], 60),
      low: keys[0] as int,
      high: keys[1] as int,
      soft: number(touch?[0], 0),
      hard: number(touch?[1], 1),
      gain: number(j['gain'], 1),
      rate: j['rate'] as int?,
      loop: loop == null ? null : (loop[0] as int, loop[1] as int),
      follows: j['follows'] as bool? ?? true,
    );
  }
}

/// What a WAV that is an instrument says about itself.
class Keymap {
  const Keymap({
    required this.name,
    required this.maker,
    required this.licence,
    required this.zones,
    this.source = '',
  });

  static const format = 'synth-instrument/1';

  final String name;

  /// Who recorded it, where it came from, and the whole text of the terms
  /// it may be used under: they stay with the sounds.
  final String maker, source, licence;
  final List<Zone> zones;

  int get low => zones.map((z) => z.low).reduce(math.min);
  int get high => zones.map((z) => z.high).reduce(math.max);

  /// How many touches it was recorded at, at most.
  int get touches => {for (final z in zones) z.soft}.length;

  String toText() => jsonEncode({
    'format': format,
    'name': name,
    'maker': maker,
    'source': source,
    'licence': licence,
    'zones': [for (final z in zones) z.toJson()],
  });

  /// [length] is that of the WAV, which every note must lie in.
  static Keymap fromText(String text, int length) {
    const bad = FormatException('its map of notes is damaged');
    try {
      final j = jsonDecode(text) as Map<String, Object?>;
      if (j['format'] != format) {
        throw FormatException('a kind of instrument this can\'t read');
      }
      final zones = [
        for (final z in j['zones']! as List)
          Zone.fromJson((z as Map).cast<String, Object?>()),
      ];
      bool wrong(Zone z) {
        final n = z.to - z.from;
        final loop = z.loop;
        return z.from < 0 ||
            z.to > length ||
            n < 64 ||
            !z.root.isFinite ||
            !z.gain.isFinite ||
            (z.rate ?? 1) < 1 ||
            loop != null &&
                (loop.$1 < 0 || loop.$2 > n || loop.$2 - loop.$1 < 64);
      }

      if (zones.isEmpty || zones.any(wrong)) throw bad;
      return Keymap(
        name: j['name'] as String? ?? '',
        maker: j['maker'] as String? ?? '',
        source: j['source'] as String? ?? '',
        licence: j['licence'] as String? ?? '',
        zones: zones,
      );
    } on TypeError {
      throw bad;
    } on RangeError {
      throw bad;
    }
  }
}

/// A recorded note on its way into an instrument.
class Take {
  Take(
    this.file, {
    required this.root,
    this.low,
    this.high,
    this.soft = 0,
    this.hard = 1,
    this.gain = 1,
    this.loop,
    this.offset = 0,
    this.end,
    this.follows = true,
  });

  final String file;
  final double root;
  final int? low, high;
  final double soft, hard, gain;
  final (int, int)? loop;
  final int offset;
  final int? end;
  final bool follows;
}

const _touches = ['ppp', 'pp', 'p', 'mp', 'mf', 'f', 'ff', 'fff'];

/// Reads what each file is from its name, as makers write them:
/// `Cello_A#3_mf_rr2.wav`, `piano-C4-v3.wav`. Files with no note in their
/// name are left out.
List<Take> takesFromNames(Iterable<String> files) {
  final read = <({String file, int key, int touch})>[];
  for (final f in files) {
    final base = f
        .split(RegExp(r'[/\\]'))
        .last
        .replaceFirst(RegExp(r'\.\w+$'), '');
    int? key;
    var touch = 0;
    for (final t in base.split(RegExp(r'[_\-. ]+'))) {
      if (RegExp(r'^[A-Ga-g][#bs]?\d$').hasMatch(t)) {
        key = parseNote(t.replaceFirst('s', '#'));
      } else if (_touches.contains(t.toLowerCase())) {
        touch = _touches.indexOf(t.toLowerCase());
      } else {
        final v = RegExp(
          r'^(?:v|vl|vel)(\d+)$',
          caseSensitive: false,
        ).firstMatch(t);
        if (v != null) touch = int.parse(v[1]!);
      }
    }
    if (key != null) read.add((file: f, key: key, touch: touch));
  }
  final touches = {for (final r in read) r.touch}.toList()..sort();
  final out = <Take>[];
  for (final (i, touch) in touches.indexed) {
    final here = read.where((r) => r.touch == touch).toList();
    final keys = {for (final r in here) r.key}.toList()..sort();
    for (final r in here) {
      final at = keys.indexOf(r.key);
      // Each reaches half way to the next, the outer ones an octave on.
      out.add(
        Take(
          r.file,
          root: r.key.toDouble(),
          low: at == 0 ? r.key - 12 : (keys[at - 1] + r.key) ~/ 2 + 1,
          high: at == keys.length - 1
              ? r.key + 12
              : (r.key + keys[at + 1]) ~/ 2,
          soft: i / touches.length,
          hard: (i + 1) / touches.length,
        ),
      );
    }
  }
  return out;
}

/// Reads an SFZ file, the text most free sets come with. [include] gives
/// the text of another file it asks for. Only what is played when a key
/// goes down is taken; its filters and envelopes are left to the sound.
List<Take> takesFromSfz(String text, {String Function(String)? include}) {
  final names = <String, String>{};
  String expand(String s, int deep) {
    final out = StringBuffer();
    for (var line in s.split(RegExp(r'\r?\n'))) {
      line = line.replaceFirst(RegExp(r'(^|\s)//.*$'), '');
      final define = RegExp(r'^\s*#define\s+(\$\w+)\s+(\S+)').firstMatch(line);
      if (define != null) {
        names[define[1]!] = define[2]!;
        continue;
      }
      for (final n
          in names.keys.toList()..sort((a, b) => b.length - a.length)) {
        line = line.replaceAll(n, names[n]!);
      }
      final other = RegExp(r'^\s*#include\s+"([^"]+)"').firstMatch(line);
      if (other != null) {
        if (include == null || deep > 8) {
          throw FormatException('it needs ${other[1]}');
        }
        out.writeln(expand(include(other[1]!.replaceAll('\\', '/')), deep + 1));
        continue;
      }
      out.writeln(line);
    }
    return out.toString();
  }

  final all = expand(
    text.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), ''),
    0,
  );
  const order = ['control', 'global', 'master', 'group', 'region'];
  final at = <String, Map<String, String>>{for (final o in order) o: {}};
  final regions = <Map<String, String>>[];
  final heads = RegExp(r'<(\w+)>').allMatches(all).toList();
  for (final (i, h) in heads.indexed) {
    final head = h[1]!;
    final level = order.indexOf(head);
    if (level < 0) continue;
    final body = all.substring(
      h.end,
      i + 1 < heads.length ? heads[i + 1].start : all.length,
    );
    final said = <String, String>{
      // A value goes on until the next `word=`, as file names have spaces.
      for (final m in RegExp(
        r'(\w+)=(.*?)(?=\s+\w+=|\s*$)',
        dotAll: false,
        multiLine: true,
      ).allMatches(body))
        m[1]!: m[2]!.trim(),
    };
    at[head] = said;
    if (level > 0) {
      for (final below in order.sublist(level + 1)) {
        at[below] = {};
      }
    }
    if (head == 'region') {
      regions.add({for (final o in order) ...at[o]!});
    }
  }

  int? key(String? v) =>
      v == null ? null : int.tryParse(v) ?? (v == '-1' ? null : parseNote(v));
  double number(String? v) => double.tryParse(v ?? '') ?? 0;
  final out = <Take>[];
  for (final r in regions) {
    final sample = r['sample'];
    if (sample == null || sample.startsWith('*')) continue;
    if (!const {null, 'attack', 'first'}.contains(r['trigger'])) continue;
    final one = key(r['key']);
    final low = key(r['lokey']) ?? one ?? 0;
    final high = key(r['hikey']) ?? one ?? 127;
    if (low < 0 || high < low) continue;
    final from = int.tryParse(r['loop_start'] ?? r['loopstart'] ?? '');
    final to = int.tryParse(r['loop_end'] ?? r['loopend'] ?? '');
    final mode = r['loop_mode'] ?? r['loopmode'];
    final skip = number(r['offset']).round();
    out.add(
      Take(
        '${r['default_path'] ?? ''}$sample'.replaceAll('\\', '/'),
        root:
            (key(r['pitch_keycenter']) ?? one ?? 60) -
            number(r['transpose']) -
            number(r['tune'] ?? r['pitch']) / 100,
        low: low,
        high: high,
        soft: number(r['lovel'] ?? '0') / 128,
        hard: (number(r['hivel'] ?? '127') + 1) / 128,
        gain: math.pow(10, number(r['volume']) / 20).toDouble(),
        loop:
            from != null &&
                to != null &&
                (mode == null || mode.startsWith('loop_'))
            ? (from - skip, to + 1 - skip)
            : null,
        offset: skip,
        end: switch (int.tryParse(r['end'] ?? '')) {
          final e? when e > 0 => e + 1,
          _ => null,
        },
        follows: r['pitch_keytrack'] != '0',
      ),
    );
  }
  return out;
}

/// Puts [takes] into one instrument: silence cut off, each note brought to
/// the loudness of its neighbours (how loud a touch is belongs to the
/// sound, not the recording), notes longer than [longest] seconds faded
/// out. [read] gives a file's sound. [say] is told what was odd.
Audio buildInstrument(
  List<Take> takes, {
  required Audio Function(String file) read,
  required String name,
  required String maker,
  required String licence,
  String source = '',
  double longest = 8,
  bool mono = false,
  bool fromNames = false,
  void Function(String)? say,
}) {
  if (takes.isEmpty) throw const FormatException('no notes were found');
  if (licence.trim().isEmpty) {
    throw const FormatException('an instrument needs its licence with it');
  }
  final cut = <_Cut>[];
  for (final t in takes) {
    final c = _Cut.of(t, read(t.file), longest);
    c == null ? say?.call('${t.file}: silent, left out') : cut.add(c);
  }
  if (cut.isEmpty) throw const FormatException('every file is silent');

  // What the notes are, against what they are called.
  final off = [
    for (final c in cut)
      if (c.pitch case final p?) p - c.take.root,
  ]..sort();
  final many = off.length >= 3 && off.length * 2 > cut.length;
  var octaves = 0;
  if (many) {
    final by = (off[off.length ~/ 2] / 12).round();
    final agree = off.where((o) => (o - by * 12).abs() < 1).length;
    if (agree * 5 >= off.length * 4) octaves = by;
  }
  if (octaves != 0 && !fromNames) {
    say?.call('the notes sound $octaves octaves from where the map puts them');
    octaves = 0;
  }
  if (octaves != 0) say?.call('the names count octaves $octaves off: moved');
  for (final c in cut) {
    c.root = c.take.root + octaves * 12;
    final p = c.pitch;
    if (!many || p == null || !c.take.follows) continue;
    final d = p - c.root;
    if (d.abs() <= 0.5 && fromNames) {
      c.root = p;
    } else if (d.abs() > 0.5) {
      say?.call('${c.take.file}: sounds ${d.toStringAsFixed(1)} semitones off');
    }
  }

  // Even loudness: across touches always, across keys when it is one
  // instrument and not a kit of different things.
  final tuned = many && cut.every((c) => c.take.follows);
  final byKey = <double, List<_Cut>>{};
  for (final c in cut) {
    (byKey[c.root.roundToDouble()] ??= []).add(c);
  }
  final keys = byKey.keys.toList()..sort();
  final loud = [
    for (final k in keys) byKey[k]!.map((c) => c.loud).reduce(math.max),
  ];
  for (final (i, k) in keys.indexed) {
    var want = loud[i];
    if (tuned) {
      final near = loud.sublist(
        math.max(0, i - 2),
        math.min(loud.length, i + 3),
      )..sort();
      want = near[near.length ~/ 2];
    }
    for (final c in byKey[k]!) {
      c.gain = want / c.loud;
    }
  }
  final top = cut.map((c) => c.peak * c.gain).reduce(math.max);

  final stereo = !mono && cut.any((c) => c.channels.length > 1);
  final rate = cut.first.rate;
  final total = cut.fold(0, (s, c) => s + c.length + 32);
  final l = Float32List(total), r = stereo ? Float32List(total) : l;
  final zones = <Zone>[];
  var at = 0;
  for (final c in cut) {
    // Each fills the 16 bits; what that did is in its gain.
    final fill = 0.95 / c.peak, a = c.channels.first, b = c.channels.last;
    for (var i = 0; i < c.length; i++) {
      if (stereo) {
        l[at + i] = a[i] * fill;
        r[at + i] = b[i] * fill;
      } else {
        l[at + i] = (a[i] + b[i]) * 0.5 * fill;
      }
    }
    final t = c.take;
    zones.add(
      Zone(
        from: at,
        to: at + c.length,
        root: c.root,
        low: ((t.low ?? t.root.round()) + octaves * 12).clamp(0, 127),
        high: ((t.high ?? t.root.round()) + octaves * 12).clamp(0, 127),
        soft: t.soft,
        hard: t.hard,
        gain: c.gain / (fill * top),
        rate: c.rate == rate ? null : c.rate,
        loop: c.loop,
        follows: t.follows,
      ),
    );
    at += c.length + 32;
  }
  return Audio(
    stereo ? [l, r] : [l],
    rate,
    map: Keymap(
      name: name,
      maker: maker,
      source: source,
      licence: licence.trim(),
      zones: zones,
    ),
  );
}

/// One file cut to what is heard, and what it measures.
class _Cut {
  _Cut(this.take, this.channels, this.rate, this.loop);

  final Take take;
  final List<Float64List> channels;
  final int rate;
  final (int, int)? loop;
  double root = 60, gain = 1;
  double loud = 0, peak = 0;
  double? pitch;

  int get length => channels.first.length;

  static _Cut? of(Take t, Audio a, double longest) {
    final n = math.min(a.length, t.end ?? a.length), rate = a.rate;
    final ch = a.channels;
    var top = 0.0;
    double at(int i) => ch.fold(0.0, (m, c) => math.max(m, c[i].abs()));
    for (var i = t.offset; i < n; i++) {
      top = math.max(top, at(i));
    }
    if (top < 1e-4) return null;
    var from = t.offset, to = n;
    while (from < n && at(from) < top * 0.005) {
      from++;
    }
    from = math.max(t.offset, from - rate ~/ 300);
    while (to > from && at(to - 1) < top * 0.001) {
      to--;
    }
    var loop = t.loop;
    if (loop != null) {
      final (x, y) = (loop.$1 + t.offset - from, loop.$2 + t.offset - from);
      loop = x >= 0 && y - x >= 64 && y <= n - from ? (x, y) : null;
      if (loop != null) to = math.max(to, from + y);
    }
    final most = (longest * rate).round();
    final fade = loop == null && to - from > most;
    if (fade) to = from + most;
    if (to - from < 64) return null;
    final cut = [
      for (final c in ch)
        Float64List.fromList([for (var i = from; i < to; i++) c[i]]),
    ];
    final many = to - from;
    // Some recordings lie a little to one side of nothing.
    for (final c in cut) {
      var mean = 0.0;
      for (final v in c) {
        mean += v / many;
      }
      for (var i = 0; i < many; i++) {
        c[i] -= mean;
      }
    }
    if (fade) {
      final over = many ~/ 3;
      for (final c in cut) {
        for (var i = 0; i < over; i++) {
          final u = i / over;
          c[many - 1 - i] *= u * u * (3 - 2 * u);
        }
      }
    }
    final out = _Cut(t, cut, rate, loop);
    // Its loudest third of a second.
    final piece = math.min(many, rate * 3 ~/ 10);
    var sum = 0.0, best = 0.0;
    for (var i = 0; i < many; i++) {
      for (final c in cut) {
        sum += c[i] * c[i];
        if (i >= piece) sum -= c[i - piece] * c[i - piece];
        out.peak = math.max(out.peak, c[i].abs());
      }
      if (i >= piece - 1) best = math.max(best, sum);
    }
    out.loud = math.sqrt(best / (piece * cut.length));
    final whole = math.min(many, rate * 3);
    final hz = pitchOf(
      Float64List.fromList([
        for (var i = 0; i < whole; i++)
          cut.fold(0.0, (s, c) => s + c[i]) / (cut.length * out.peak),
      ]),
      rate,
    );
    // The very highest are more than it can tell.
    if (hz != null && t.root < 92) {
      out.pitch = 69 + 12 * math.log(hz / 440) / math.ln2;
    }
    return out;
  }
}

/// The controls of a sound that lets an instrument be heard as it was
/// recorded.
const plainInstrument = <String, double>{
  'rec.level': 0.8,
  'osc1.level': 0,
  'filter.cutoff': 20000,
  'filter.resonance': 0,
  'amp.attack': 0.001,
  'amp.sustain': 1,
  'amp.release': 0.25,
};
