// Prints the numbers of each sound's takes: length, loudness, peak,
// where its energy sits, how fast it dies, how much the takes differ.
//   dart run tool/report.dart <group or name ...>
import 'dart:io';

import 'package:sfx_kit/sfx_kit.dart';

void main(List<String> args) {
  final want = args.toSet();
  stdout.writeln(
    'name                      takes  sec    loud  peak  centre  low<250 hi>5k  t-30  differ',
  );
  for (final s in allSfx.where(
    (s) => want.isEmpty || want.contains(s.group) || want.contains(s.name),
  )) {
    final takes = [
      for (var v = 0; v < s.variations; v++) render(s, variation: v),
    ];
    final t = takes[0], x = t.channels[0];
    var minDiff = double.infinity;
    for (var i = 0; i < takes.length; i++) {
      for (var j = i + 1; j < takes.length; j++) {
        final d = difference(takes[i].channels[0], takes[j].channels[0]);
        if (d < minDiff) minDiff = d;
      }
    }
    stdout.writeln(
      '${s.name.padRight(26)}${s.variations.toString().padLeft(4)}  '
      '${t.seconds.toStringAsFixed(2).padLeft(5)} ${t.loudness.toStringAsFixed(1).padLeft(6)} '
      '${gainToDb(t.peak).toStringAsFixed(1).padLeft(5)} ${centroidOf(x).round().toString().padLeft(6)}  '
      '${(bandShare(x, 0, 250) * 100).round().toString().padLeft(5)}% ${(bandShare(x, 5000, 22050) * 100).round().toString().padLeft(4)}% '
      '${decayTime(x).toStringAsFixed(2).padLeft(5)}  ${takes.length > 1 ? minDiff.toStringAsFixed(1) : '-'}'
      '${s.loop ? '  bump ${loopBump(x).toStringAsFixed(2)} step ${loopLevelStep(x).toStringAsFixed(1)}' : ''}',
    );
  }
}
