// Writes the stand-in world (see standin_world.dart) into
// assets/exports/world, which is gitignored like the other exports:
//
//   flutter test tool/standin_world_test.dart
//
// (Run from apps/test_track; about ten minutes.) The samples' whole
// files at every time go into assets/exports/world_full, which the app
// does not bundle: the tests hold the small files against them.
import 'package:flutter_test/flutter_test.dart';

import 'standin_world.dart';

void main() {
  const out = String.fromEnvironment(
    'OUT',
    defaultValue: 'assets/exports/world',
  );
  const full = String.fromEnvironment(
    'FULL',
    defaultValue: 'assets/exports/world_full',
  );

  test('write the stand-in world', () async {
    // ignore: avoid_print
    await buildStandinWorld(out, fullInto: full, log: print);
  }, timeout: const Timeout(Duration(minutes: 60)));
}
