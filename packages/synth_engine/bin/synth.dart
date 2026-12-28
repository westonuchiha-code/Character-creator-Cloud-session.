// The synthesizer without the app: a sound file in, a WAV out.
import 'dart:convert';
import 'dart:io';

import 'package:synth_engine/synth_engine.dart';

const _help = '''
dart run synth_engine:synth <sound.json> [more.json ...] [options]
  --out FILE|FOLDER    where the WAV goes (default: beside the sound file)
  --notes "C3 E3@0.5:2:0.9"  note, @start s, :length s, :velocity (0 to 1)
  --moves "wheel@1:2=1 C4@0.5=0.8"  the wheel goes up from second 1 to 2; the
                       finger on C4 slides up its key (also bend@0.5=-1)
  --loop 2             a loop of so many bars, at the sound's tempo, that
                       begins where it ends; the notes are held all through
  --versions 5            so many versions, each a little different, for sounds a
                       game repeats: NAME_1.wav, NAME_2.wav, ...
  --apart 0.4          how different they are (0 to 1)
  --across C2-C6/3     every third key from C2 to C6, a file each: NAME_C2.wav,
                       NAME_Ds2.wav, ... (--notes gives the length)
  --set filter.cutoff=900    change a control (as often as you like)
  --link "velocity>echo.mix=0.4"  let something move a control (also
                       "lfo1*wheel>filter.cutoff=0.3": as far as the wheel lets it)
  --second FILE.json   another sound it turns into; how far: --set
                       blend.place=0.5, or --link "wheel>blend.place=1"
  --layer FILE.json    another sound that plays along; up to three
  --recording FILE     use this WAV as its recording
  --bits 24            24 bit instead of 16
dart run synth_engine:synth --measure <file.wav>   measure any WAV
Prints one line of JSON for each file: length, loudness, peak, clipping,
pitch, brightness. Leaves with an error if a sound file has a mistake.''';

void main(List<String> args) {
  final files = <String>[], change = <String, String>{};
  final links = <Map<String, Object?>>[];
  String? out, notes, recording, second;
  final layers = <String>[];
  var bits = 16, measure = false;
  int? loop;
  var moves = const <Gesture>[];
  var versions = 1, apart = 0.4;
  List<int>? across;
  for (var i = 0; i < args.length; i++) {
    String next() =>
        ++i < args.length ? args[i] : _stop('${args[i - 1]} what?');
    switch (args[i]) {
      case '--help' || '-h':
        stdout.writeln(_help);
        return;
      case '--out':
        out = next();
      case '--notes':
        notes = next();
      case '--loop':
        loop = int.tryParse(next());
        if (loop == null || loop < 1) _stop('--loop: how many bars?');
      case '--moves':
        try {
          moves = Gesture.read(next());
        } on FormatException catch (e) {
          _stop('--moves: ${e.message}');
        }
      case '--versions':
        versions = int.tryParse(next()) ?? 0;
        if (versions < 1 || versions > 32) _stop('--versions: 1 to 32');
      case '--apart':
        apart = double.tryParse(next()) ?? -1;
        if (apart < 0 || apart > 1) _stop('--apart: 0 to 1');
      case '--across':
        final m = RegExp(r'^([^-/]+)-([^-/]+)/(\d+)$').firstMatch(next());
        if (m == null || m[3] == '0') _stop('--across C2-C6/3');
        try {
          across = keysAcross(
            parseNote(num.tryParse(m[1]!) ?? m[1]),
            parseNote(num.tryParse(m[2]!) ?? m[2]),
            int.parse(m[3]!),
          );
        } on FormatException catch (e) {
          _stop('--across: ${e.message}');
        }
        if (across.isEmpty) _stop('--across: the lower key first');
      case '--second':
        second = next();
      case '--layer':
        layers.add(next());
      case '--recording':
        recording = next();
      case '--bits':
        bits = next() == '24' ? 24 : 16;
      case '--measure':
        measure = true;
      case '--set':
        final kv = next().split('=');
        if (kv.length != 2) _stop('--set control=value');
        change[kv[0]] = kv[1];
      case '--link':
        final m = RegExp(r'^(\w+)(?:\*(\w+))?>([\w.]+)=(-?[\d.]+)$')
            .firstMatch(next());
        if (m == null) _stop('--link "from>control=amount"');
        links.add({
          'from': m[1],
          'to': m[3],
          'by': num.tryParse(m[4]!) ?? _stop('--link: ${m[4]} is no number'),
          'through': ?m[2],
        });
      default:
        if (args[i].startsWith('--')) _stop('no option ${args[i]}\n$_help');
        files.add(args[i]);
    }
  }
  if (files.isEmpty) _stop(_help);
  try {
    for (final f in files) {
      final file = File(f);
      if (!file.existsSync()) _stop('no file $f');
      if (measure) {
        final r = Report.of(readWav(file.readAsBytesSync()));
        stdout.writeln(jsonEncode({'file': f, ...r.toJson()}));
        continue;
      }
      final j = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      for (final e in change.entries) {
        final p = paramById[e.key] ?? _stop('no control ${e.key}');
        final part = (j[p.section] ??= <String, Object?>{}) as Map;
        part[p.name] = p.choices != null
            ? e.value
            : num.tryParse(e.value) ??
                  _stop('${e.key}: ${e.value} is no number');
      }
      if (links.isNotEmpty) j['links'] = [...?j['links'] as List?, ...links];
      if (second != null) j['second'] = _part(second)..remove('second');
      if (layers.isNotEmpty) {
        j['layers'] = [
          ...j['layers'] as List? ?? const [],
          for (final l in layers) _part(l),
        ];
      }
      final p = Patch.fromText(jsonEncode(j));
      final own = recording;
      final sounds = [
        for (final (i, l) in p.sounds.indexed)
          (
            i == 0 && own != null
                ? readWav(File(own).readAsBytesSync())
                : _wav(f, file, l),
            _wav(f, file, l.second),
          ),
      ];
      final play = notes == null ? p.play : _notes(notes);
      final base = file.uri.pathSegments.last.replaceFirst(
        RegExp(r'(\.synth)?\.json$'),
        '',
      );
      final to = out == null
          ? '${file.parent.path}/$base'
          : out.endsWith('.wav')
          ? out.substring(0, out.length - 4)
          : '$out/$base';
      final first = play.firstOrNull?.key ?? 60;
      for (final key in across ?? [first]) {
        for (final (i, t) in versionsOf(p, versions, apart: apart).indexed) {
          final notes = [
            for (final n in play)
              PlayedNote(
                (n.key + key - first).clamp(0, 127),
                n.at,
                n.length,
                n.velocity * t.touch,
              ),
          ];
          final a = loop == null
              ? render(
                  t.patch,
                  second: sounds.first.$2,
                  layers: sounds.sublist(1),
                  recording: sounds.first.$1,
                  notes: notes,
                  gestures: moves,
                  seed: t.seed,
                )
              : renderLoop(
                  t.patch,
                  gestures: moves,
                  second: sounds.first.$2,
                  layers: sounds.sublist(1),
                  recording: sounds.first.$1,
                  keys: {for (final n in notes) n.key}.toList(),
                  velocity: notes.firstOrNull?.velocity ?? 0.8,
                  seconds: barSeconds(p, loop),
                  seed: t.seed,
                );
          final name =
              '$to${across == null ? '' : '_${noteFileName(key)}'}'
              '${versions == 1 ? '' : '_${i + 1}'}.wav';
          File(name)
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(writeWav(a, bits: bits));
          stdout.writeln(jsonEncode({'file': name, ...Report.of(a).toJson()}));
        }
      }
    }
  } on FormatException catch (e) {
    _stop(e.message);
  }
}

/// A sound file to go inside another one.
Map<Object?, Object?> _part(String name) {
  if (!File(name).existsSync()) _stop('no file $name');
  final o = jsonDecode(File(name).readAsStringSync()) as Map;
  for (final x in [o, o['second'], ...o['layers'] as List? ?? const []]) {
    if (x is Map && x['recording'] is String) {
      x['recording'] = _beside(File(name).absolute, x['recording'] as String);
    }
  }
  if (o['layers'] != null) {
    stderr.writeln('$name has layers of its own: only its first sound is used');
  }
  return o
    ..remove('format')
    ..remove('play')
    ..remove('layers');
}

Audio? _wav(String name, File file, Patch? p) {
  if (p?.recording == null) return null;
  final w = File(_beside(file, p!.recording!));
  if (!w.existsSync()) _stop('$name: the recording ${w.path} is not there');
  return readWav(w.readAsBytesSync());
}

/// A recording's file, named by its path from the sound file.
String _beside(File sound, String recording) =>
    File(recording).isAbsolute ? recording : '${sound.parent.path}/$recording';

List<PlayedNote> _notes(String s) => [
  for (final n in s.trim().split(RegExp(r'\s+')))
    () {
      final m = RegExp(r'^([^@:]+)(?:@([\d.]+))?(?::([\d.]+))?(?::([\d.]+))?$')
          .firstMatch(n);
      if (m == null) throw FormatException('"$n" is not a note to play');
      return PlayedNote(
        parseNote(num.tryParse(m[1]!) ?? m[1]),
        double.parse(m[2] ?? '0'),
        double.parse(m[3] ?? '1'),
        double.parse(m[4] ?? '0.8'),
      );
    }(),
];

Never _stop(String s) {
  stderr.writeln(s);
  exit(2);
}
