// Writes the race tracks' folders for the game, whole or in parts, one run
// after the other (each run a few minutes and some GB of memory):
//
//   flutter test tool/world_build/build_test.dart --dart-define=EXPORT=false
//   flutter test tool/world_build/export_test.dart \
//     --dart-define=TRACKS=switchback --dart-define=PART=1/3   (then 2/3, 3/3)
//   flutter test tool/world_build/export_test.dart \
//     --dart-define=TRACKS=switchback --dart-define=JOIN=true
//
// and the same for ridge_run. No PART and no JOIN: all in one run.
// TILES=2_1,3_1: only those again. OUT: the exports' folder (assets/exports); TIMES=dusk,night: only those
// times beside the day's (none given: all).
import 'package:flutter_test/flutter_test.dart';

import '../export_tracks.dart';
import 'mountain_tracks.dart' show tracksInProgress;

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'assets/exports');
  const only = String.fromEnvironment('TRACKS');
  const partOf = String.fromEnvironment('PART');
  const join = bool.fromEnvironment('JOIN');
  const tiles = String.fromEnvironment('TILES');
  const times = String.fromEnvironment('TIMES');
  final (int, int)? part = partOf.isEmpty
      ? null
      : (int.parse(partOf.split('/').first), int.parse(partOf.split('/').last));
  // (Those still being made only when named.)
  for (final id in [
    ...raceTracks,
    if (only.isNotEmpty)
      for (final w in tracksInProgress) w.id,
  ]) {
    if (only.isNotEmpty && !only.split(',').contains(id)) continue;
    test('export $id $partOf', () {
      expect(
        exportTrack(
          id,
          out,
          part: part,
          join: join,
          only: tiles.isEmpty ? null : tiles.split(',').toSet(),
          times: times.isEmpty ? trackTimes : times.split(','),
          // ignore: avoid_print
          log: print,
        ),
        greaterThan(0),
      );
    }, timeout: const Timeout(Duration(minutes: 60)));
  }
}
