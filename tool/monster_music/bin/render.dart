/// Renders tracks to out/ (WAV, MP3, a JSON each) and writes tracks.json.
///   dart run bin/render.dart            every track
///   dart run bin/render.dart town1_day  only these
///   --jobs 4   how many at once;  --no-mp3   skip the listening copies
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:monster_music/tracks.dart';
import 'package:monster_music/track.dart';

Future<void> main(List<String> args) async {
  var jobs = Platform.numberOfProcessors;
  var mp3 = true;
  final ids = <String>[];
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--jobs') {
      jobs = int.parse(args[++i]);
    } else if (args[i] == '--no-mp3') {
      mp3 = false;
    } else {
      ids.add(args[i]);
    }
  }
  final todo = ids.isEmpty ? allTracks.keys.toList() : ids;
  for (final id in todo) {
    if (!allTracks.containsKey(id)) {
      stderr.writeln('no track "$id"');
      exit(2);
    }
  }
  Directory('out').createSync();
  final queue = [...todo];
  var failed = false;
  Future<void> worker() async {
    while (queue.isNotEmpty) {
      final id = queue.removeAt(0);
      final sw = Stopwatch()..start();
      try {
        final info = await Isolate.run(
            () => renderToFiles(allTracks[id]!(), 'out', mp3: mp3));
        final m = info['measured'] as Map;
        stdout.writeln(
            '$id ${info['seconds']}s ${m['loudnessLufs']} LUFS peak ${m['peakDb']} seam ${m['loopSeamDb']} '
            'bands ${(m['powerShares'] as Map).values.join('/')} eq ${(info['masterEq'] as Map)['lowShelfDb']}/${(info['masterEq'] as Map)['highShelfDb']} tune ${m['tuneOverRestDb']} '
            '(${sw.elapsed.inSeconds}s)');
        for (final w in info['warnings'] as List) {
          stdout.writeln('   WARNING $w');
        }
        for (final w in info['notesToCheck'] as List) {
          stdout.writeln('   note: $w');
        }
      } catch (e, st) {
        failed = true;
        stdout.writeln('$id FAILED: $e\n$st');
      }
    }
  }

  await Future.wait([for (var i = 0; i < jobs; i++) worker()]);
  // The index of everything rendered so far, in the soundtrack's order.
  final index = <Object?>[];
  final found = <String, File>{
    for (final d in Directory('out').listSync().whereType<Directory>())
      if (!d.path.endsWith('listen') && !d.path.endsWith('.cache'))
        for (final f in d.listSync().whereType<File>())
          if (f.path.endsWith('.json'))
            f.uri.pathSegments.last.replaceAll('.json', ''): f,
  };
  for (final id in allTracks.keys) {
    final f = found[id];
    if (f != null) index.add(jsonDecode(f.readAsStringSync()));
  }
  File('tracks.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert({
    'format': 'monster-music/1',
    'howToLoop':
        'Play a file from its start. When play reaches loopEndSample, jump to loopStartSample (both counted in sample frames at sampleRate). Files with loops=false play once.',
    'howToPick':
        'Every track has a place (the same word in every soundtrack: town1_day, battle_warden...) and a style (classic, metal, dnb, funk, psych, hiphop, boombap). To play one soundtrack, take the track with that style and the place needed; if the style has none for a place, fall back to classic. madeWith says which instruments made it: "old sound" is the first version, "Modern Synth" the synthesizer\'s sound files (listed in sounds).',
    'tracks': index,
  }));
  if (failed) exit(1);
}
