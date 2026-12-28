// Turns a set of recorded notes into one instrument file.
import 'dart:convert';
import 'dart:io';

import 'package:synth_engine/synth_engine.dart';

const _help = '''
Makes one instrument file (a WAV with a map of its notes in it) from a set
of recorded notes. Use it as the `recording` of a sound.

dart run synth_engine:instrument SET --out FILE.wav --name NAME
    --maker WHO --licence FILE [options]

  SET                an .sfz file, or a folder of WAVs named by their note
                     (Cello_A#3_mf_rr2.wav)
  --maker WHO        who recorded it
  --licence FILE     the maker's own licence file; its text goes inside
  --source TEXT      where the set came from
  --only TEXT        only files with this in their name (may be repeated)
  --not TEXT         no files with this in their name (may be repeated)
  --longest SECONDS  notes longer than this are faded out (8)
  --mono             one channel, half the size
  --play             also writes FILE.synth.json, a plain sound that uses it
''';

void main(List<String> args) {
  String? set, out, name, maker, licence, source;
  final only = <String>[], not = <String>[];
  var longest = 8.0, mono = false, play = false;
  final left = [...args];
  String next(String of) =>
      left.isEmpty ? _stop('$of needs something after it') : left.removeAt(0);
  while (left.isNotEmpty) {
    final a = left.removeAt(0);
    switch (a) {
      case '--out':
        out = next(a);
      case '--name':
        name = next(a);
      case '--maker':
        maker = next(a);
      case '--licence':
        licence = next(a);
      case '--source':
        source = next(a);
      case '--only':
        only.add(next(a));
      case '--not':
        not.add(next(a));
      case '--longest':
        longest = double.tryParse(next(a)) ?? _stop('--longest needs a number');
      case '--mono':
        mono = true;
      case '--play':
        play = true;
      case '--help':
        stdout.write(_help);
        return;
      default:
        if (a.startsWith('-') || set != null) _stop('what is $a?\n\n$_help');
        set = a;
    }
  }
  if (set == null ||
      out == null ||
      name == null ||
      maker == null ||
      licence == null) {
    _stop(_help);
  }
  if (!out.toLowerCase().endsWith('.wav')) _stop('--out must end in .wav');
  if (!File(licence).existsSync()) _stop('no licence file $licence');
  try {
    final names = Directory(set).existsSync();
    final folder = names ? set : File(set).parent.path;
    var takes = names
        ? takesFromNames([
            for (final f in Directory(set).listSync(
              recursive: true,
            )..sort((a, b) => a.path.compareTo(b.path)))
              if (f is File &&
                  f.path.toLowerCase().endsWith('.wav') &&
                  _wanted(f.path.substring(set.length), only, not))
                f.path,
          ])
        : [
            for (final t in takesFromSfz(
              File(set).readAsStringSync(),
              include: (f) => File('$folder/$f').readAsStringSync(),
            ))
              if (_wanted(t.file, only, not)) t,
          ];
    final files = <String, Audio>{};
    final a = buildInstrument(
      takes,
      read: (f) => files[f] ??= readWav(
        File(names ? f : '$folder/$f').readAsBytesSync(),
      ),
      name: name,
      maker: maker,
      source: source ?? '',
      licence: utf8.decode(
        File(licence).readAsBytesSync(),
        allowMalformed: true,
      ),
      longest: longest,
      mono: mono,
      fromNames: names,
      say: stderr.writeln,
    );
    final file = File(out)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(writeWav(a));
    if (play) {
      final p = Patch(
        name: name,
        about: 'Recorded by $maker',
        recording: file.uri.pathSegments.last,
        values: plainInstrument,
        play: const [PlayedNote(60, 0, 1), PlayedNote(64, 1, 1)],
      );
      File(
        out.replaceFirst(
          RegExp(r'\.wav$', caseSensitive: false),
          '.synth.json',
        ),
      ).writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(p.toJson())}\n',
      );
    }
    final m = a.map!;
    stdout.writeln(
      jsonEncode({
        'file': out,
        'notes': m.zones.length,
        'touches': m.touches,
        'keys': [m.low, m.high],
        'seconds': a.seconds.round(),
        'megabytes': double.parse((file.lengthSync() / 1e6).toStringAsFixed(1)),
      }),
    );
  } on FormatException catch (e) {
    _stop(e.message);
  } on FileSystemException catch (e) {
    _stop('${e.path}: ${e.osError?.message ?? e.message}');
  }
}

bool _wanted(String f, List<String> only, List<String> not) =>
    only.every(f.contains) && !not.any(f.contains);

Never _stop(String s) {
  stderr.writeln(s);
  exit(2);
}
