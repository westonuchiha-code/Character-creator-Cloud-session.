// Several WAVs in a row in one MP3, for listening on a phone.
// dart run tool/reel.dart out.mp3 a.wav b.wav ...
import 'dart:io';
import 'dart:typed_data';

import 'package:mp3_kit/mp3_kit.dart';
import 'package:synth_engine/synth_engine.dart';

void main(List<String> args) {
  final pcm = <int>[];
  for (final f in args.skip(1)) {
    final a = readWav(File(f).readAsBytesSync());
    stdout.writeln('${(pcm.length / 88200).toStringAsFixed(1)} s  $f');
    for (var i = 0; i < a.length; i++) {
      pcm
        ..add((a.channels[0][i] * 32767).round())
        ..add((a.channels.last[i] * 32767).round());
    }
    pcm.addAll(Int16List(88200));
  }
  File(args[0]).writeAsBytesSync(
    encodeMp3(Int16List.fromList(pcm), channels: 2, kbps: 256),
  );
}
