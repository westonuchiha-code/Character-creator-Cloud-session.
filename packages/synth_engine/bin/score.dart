// Sheet music played by the synthesizer: a tune file in, a WAV out.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:synth_engine/synth_engine.dart';

const _help = '''
dart run synth_engine:score <tune.json> [options]
  --out FILE           where the WAV goes (default: beside the tune)
  --only PART          only this part, at the level it has in the whole
  --parts FOLDER       also every part as a WAV of its own; together they
                       are the whole, for a game that brings them in one by one
  --one FILE           also the tune as one file with its notes and sounds in
                       it, as the app saves it
  --bits 24            24 bit instead of 16
dart run synth_engine:score --read <music.mid> --out <piece.score.json>
  --name "..." --composer "..."
  --source "..."       the printed edition, and where the file is from
  --free "..."         why anyone may use it
  --bars 1-52          only these bars
  --pickup 1           quarter notes before the first whole bar
  --grid 0.5           put loosely played notes back on this, in quarter notes
dart run synth_engine:score --look <piece.score.json>   its bars and parts
A tune prints one line of JSON: length, loudness, peak, and how loud each
part is. Leaves with an error if a file has a mistake.''';

Future<void> main(List<String> args) async {
  String? file, out, only, folder, one, bars;
  final about = <String, String>{};
  var read = false, look = false, bits = 16;
  for (var i = 0; i < args.length; i++) {
    String next() =>
        ++i < args.length ? args[i] : _stop('${args[i - 1]} what?');
    switch (args[i]) {
      case '--help' || '-h':
        stdout.writeln(_help);
        return;
      case '--out':
        out = next();
      case '--only':
        only = next();
      case '--parts':
        folder = next();
      case '--one':
        one = next();
      case '--bits':
        bits = next() == '24' ? 24 : 16;
      case '--read':
        read = true;
      case '--look':
        look = true;
      case '--bars':
        bars = next();
      case '--pickup' || '--grid':
        about[args[i].substring(2)] = next();
      case '--name' || '--composer' || '--source' || '--free':
        about[args[i].substring(2)] = next();
      case final a when a.startsWith('--'):
        _stop('no option $a\n$_help');
      case final a:
        file = a;
    }
  }
  if (file == null) _stop(_help);
  if (!File(file).existsSync()) _stop('$file: not there');
  try {
    if (read) return _read(file, out, about, bars);
    if (look) return _look(Score.fromText(File(file).readAsStringSync()));
    await _play(file, out, only, folder, one, bits);
  } on FormatException catch (e) {
    _stop('$file: ${e.message}');
  }
}

void _read(String file, String? out, Map<String, String> about, String? bars) {
  // Without these nobody can tell later whether it may be used.
  for (final k in ['name', 'source', 'free']) {
    if ((about[k] ?? '').isEmpty) _stop('--read needs --$k "..."');
  }
  if (out == null) _stop('--read needs --out <piece.score.json>');
  var s = Score.fromMidi(
    File(file).readAsBytesSync(),
    name: about['name']!,
    composer: about['composer'] ?? '',
    source: about['source']!,
    free: about['free']!,
    pickup: double.tryParse(about['pickup'] ?? '0') ?? _stop('--pickup 1'),
    grid: double.tryParse(about['grid'] ?? '0') ?? _stop('--grid 0.5'),
  );
  if (bars != null) {
    final b = bars.split('-').map(int.tryParse).toList();
    if (b.length != 2 || b.contains(null)) _stop('--bars 1-52');
    s = s.cut(b[0]!, b[1]!);
  }
  File(out).writeAsStringSync(s.toText());
  _look(s);
}

void _look(Score s) {
  stdout.writeln('${s.name}: ${s.bars.length - 1} bars');
  for (final e in s.parts.entries) {
    if (e.value.isEmpty) continue;
    final k = e.value.map((n) => n.key).toList()..sort();
    stdout.writeln(
      '  ${e.key}: ${e.value.length} notes, '
      '${noteName(k.first)} to ${noteName(k.last)}',
    );
  }
}

Future<void> _play(
  String file,
  String? out,
  String? only,
  String? folder,
  String? one,
  int bits,
) async {
  final here = File(file).parent.uri;
  String there(String path) {
    final f = File.fromUri(here.resolve(path));
    if (!f.existsSync()) _stop('$file: $path is not there');
    return f.readAsStringSync();
  }

  final text = File(file).readAsStringSync();
  final all = TuneFile.fromText(text, {
    for (final f in TuneFile.needs(text)) f: there(f),
  });
  final tune = all.tune, sounds = all.sounds;
  final notes = playedNotes(tune, all.score);
  final which = only == null
      ? -1
      : tune.parts.indexWhere((p) => p.name == only);
  if (only != null && which < 0) {
    _stop('no part "$only" (${tune.parts.map((p) => p.name).join(', ')})');
  }
  final done = List<Audio?>.filled(tune.parts.length, null);
  var next = 0;
  Future<void> work() async {
    while (next < done.length) {
      final i = next++;
      if (tune.parts[i].off) continue;
      final p = tune.parts[i], s = sounds[i], n = notes[i];
      done[i] = await Isolate.run(() => renderPart(p, s, n));
    }
  }

  await Future.wait([
    for (var i = 0; i < Platform.numberOfProcessors.clamp(1, 4); i++) work(),
  ]);
  final mix = Mix(tune, (i) => done[i]!);
  final whole = which < 0 ? mix.whole : mix.only(which);
  if (one != null) File(one).writeAsStringSync(all.toText());
  final to = out ?? file.replaceFirst(RegExp(r'(\.tune)?\.json$'), '.wav');
  File(to).writeAsBytesSync(writeWav(whole, bits: bits));
  if (folder != null) {
    Directory(folder).createSync(recursive: true);
    for (final (i, p) in tune.parts.indexed) {
      final name = p.name.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '_');
      File('$folder/$name.wav')
          .writeAsBytesSync(writeWav(mix.only(i), bits: bits));
    }
  }
  stdout.writeln(
    jsonEncode({
      'file': to,
      ...Report.of(whole).toJson(),
      'notes': {
        for (final (i, p) in tune.parts.indexed) p.name: notes[i].length,
      },
    }),
  );
}

Never _stop(String why) {
  stderr.writeln(why);
  exit(1);
}
