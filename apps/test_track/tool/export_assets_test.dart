// Writes the game's assets (see export_assets.dart) into assets/exports,
// which is gitignored: run it before running or building the game, and
// again whenever the creators change.
//
//   flutter test tool/export_assets_test.dart [--dart-define=OUT=<folder>]
//
// (Run from apps/test_track.) The race tracks' tiled folders are written
// too (export_tracks.dart: some minutes); --dart-define=TRACKS=false
// leaves them out, --dart-define=TRACKS=switchback writes only that one.
import 'package:flutter_test/flutter_test.dart';

import 'export_assets.dart';
import 'export_tracks.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'assets/exports');

  test('export the areas and the cars', () {
    final clock = Stopwatch()..start();
    // ignore: avoid_print
    final files = exportAssets(out, log: print);
    // ignore: avoid_print
    print(
      'all: ${(clock.elapsedMilliseconds / 1000).toStringAsFixed(1)} s '
      'into $out',
    );
    expect(files, hasLength(13));
  }, timeout: const Timeout(Duration(minutes: 20)));

  const tracks = String.fromEnvironment('TRACKS');
  for (final id in raceTracks) {
    if (tracks.isNotEmpty && !tracks.split(',').contains(id)) continue;
    test('export the race track $id', () {
      // ignore: avoid_print
      expect(exportTrack(id, out, log: print), greaterThan(0));
    }, timeout: const Timeout(Duration(minutes: 40)));
  }
}
