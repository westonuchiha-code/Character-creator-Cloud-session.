// Writes the game's assets (see export_assets.dart) into assets/exports,
// which is gitignored: run it before running or building the game, and
// again whenever the creators change.
//
//   flutter test tool/export_assets_test.dart [--dart-define=OUT=<folder>]
//
// (Run from apps/test_track.)
import 'package:flutter_test/flutter_test.dart';

import 'export_assets.dart';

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
}
