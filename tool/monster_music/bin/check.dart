/// Checks the rendered soundtrack as a game would use it: every track is in
/// tracks.json, its WAV is there and as long as it says, the loop points
/// are in range and the jump is exact, nothing clips, all are as loud as
/// each other. Exits 1 when something is wrong.
///   dart run bin/check.dart
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:monster_music/tracks.dart';

void main() {
  final problems = <String>[];
  final index = jsonDecode(File('tracks.json').readAsStringSync()) as Map;
  final tracks = {for (final t in index['tracks'] as List) (t as Map)['id'] as String: t};
  for (final id in allTracks.keys) {
    final t = tracks[id];
    if (t == null) {
      problems.add('$id: not in tracks.json');
      continue;
    }
    void bad(String why) => problems.add('$id: $why');
    final f = File('out/${t['file']}');
    if (!f.existsSync()) {
      bad('no WAV');
      continue;
    }
    final bytes = f.readAsBytesSync();
    final data = ByteData.sublistView(bytes);
    final rate = data.getUint32(24, Endian.little);
    final frames = data.getUint32(40, Endian.little) ~/ 4;
    if (rate != t['sampleRate']) bad('sample rate $rate');
    if (frames != t['samples']) bad('WAV has $frames frames, tracks.json says ${t['samples']}');
    var full = 0;
    for (var i = 44; i + 1 < bytes.length; i += 2) {
      final v = data.getInt16(i, Endian.little);
      if (v >= 32767 || v <= -32768) full++;
    }
    if (full > 0) bad('$full samples at full scale');
    final m = t['measured'] as Map;
    final lufs = (m['loudnessLufs'] as num).toDouble();
    if ((lufs + 16).abs() > 0.5) bad('loudness $lufs LUFS');
    if (t['loops'] == true) {
      final a = t['loopStartSample'] as int, b = t['loopEndSample'] as int;
      if (a < 0 || b > frames || a >= b) bad('loop points $a..$b outside the file');
      if (b != frames) bad('the file does not end at the loop end');
      final seam = (m['loopSeamDb'] as num).toDouble();
      if (seam > -60) bad('loop seam $seam dB');
      // The samples the jump joins must continue smoothly: compare the step
      // across the jump with the steps around it.
      int s(int frame) => data.getInt16(44 + frame * 4, Endian.little);
      final jump = (s(a) - s(b - 1)).abs();
      var around = 1;
      for (var i = 1; i < 64; i++) {
        final d = (s(a + i) - s(a + i - 1)).abs();
        if (d > around) around = d;
      }
      if (jump > around * 3 + 200) bad('a click at the loop jump ($jump against $around)');
    }
    for (final w in t['warnings'] as List) {
      if ('$w'.contains('never plays')) continue;
      bad('warning: $w');
    }
  }
  if (problems.isEmpty) {
    stdout.writeln('${allTracks.length} tracks: all as they should be.');
  } else {
    problems.forEach(stdout.writeln);
    exit(1);
  }
}
