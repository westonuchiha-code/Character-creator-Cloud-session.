// Writes the game's assets (see export_assets.dart) into assets/exports,
// which is gitignored: run it before running or building the game, and
// again whenever the creators change.
//
//   flutter test tool/export_assets_test.dart [--dart-define=OUT=<folder>]
//
// (Run from apps/test_track.) What goes into the app: the nine cars, the
// effects, the screens' pieces and the race tracks' tiled folders
// (export_tracks.dart), JOBS of them side by side.
//
//   --dart-define=TRACKS=none        no tracks (TRACKS=switchback: only that)
//   --dart-define=TEST_AREAS=true    the four areas for testing too (build the
//                                    app with the same to be offered them)
//   --dart-define=JOBS=1             so many tracks at once (2: a machine
//                                    of 4 cores and 16 GB)
import 'package:flutter_test/flutter_test.dart';

import 'export_assets.dart';
import 'export_tracks.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'assets/exports');
  const testAreas = bool.fromEnvironment('TEST_AREAS');

  test('export the cars, the effects and the screens\' pieces', () {
    final clock = Stopwatch()..start();
    // ignore: avoid_print
    final files = exportAssets(out, log: print, testAreas: testAreas);
    // ignore: avoid_print
    print(
      'all: ${(clock.elapsedMilliseconds / 1000).toStringAsFixed(1)} s '
      'into $out',
    );
    expect(files, hasLength(testAreas ? 13 : 9));
  }, timeout: const Timeout(Duration(minutes: 20)));

  const asked = String.fromEnvironment('TRACKS');
  const jobs = int.fromEnvironment('JOBS', defaultValue: 2);
  final left = [
    for (final id in raceTracks)
      if (asked.isEmpty || asked.split(',').contains(id)) id,
  ];
  test(
    'export the race tracks',
    () async {
      Future<void> job() async {
        while (left.isNotEmpty) {
          expect(await exportTrackApart(left.removeAt(0), out), greaterThan(0));
        }
      }

      await [for (var i = 0; i < jobs; i++) job()].wait;
    },
    skip: left.isEmpty,
    timeout: const Timeout(Duration(minutes: 120)),
  );
}
