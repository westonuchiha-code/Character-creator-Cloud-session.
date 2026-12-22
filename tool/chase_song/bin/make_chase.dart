// Renders "Chase" to OUT (default ./out): chase.wav, chase.mp3 (320 kbps,
// our own mp3_kit encoder) and chase.songmap.json (BPM + section times).
//   dart run bin/make_chase.dart [out]
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:album/dsp.dart';
import 'package:chase_song/chase.dart';
import 'package:chip_synth/chip_synth.dart';
import 'package:mp3_kit/mp3_kit.dart';

void main(List<String> args) {
  final out = args.isNotEmpty ? args.first : 'out';
  Directory(out).createSync(recursive: true);
  final watch = Stopwatch()..start();
  final audio = render();
  final p = peak(audio);
  if (p >= 1) throw StateError('mix clips: peak $p');
  final wav = encodeWav16(audio, sr.round());
  File('$out/chase.wav').writeAsBytesSync(wav);
  File('$out/chase.mp3').writeAsBytesSync(
    encodeMp3(
      Int16List.sublistView(wav, 44),
      tags: Mp3Tags(title: 'Chase', album: 'Chase', year: '2026'),
    ),
  );
  File('$out/chase.songmap.json')
      .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(songMap()));
  stdout.writeln(
    'chase  ${(audio.length / 2 / sr).toStringAsFixed(1)} s  '
    'peak ${p.toStringAsFixed(3)}  (${watch.elapsed.inSeconds} s)',
  );
}
