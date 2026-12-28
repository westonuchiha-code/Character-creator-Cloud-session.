// Every option of the Car Creator reaches the car's file: each choice,
// colour and word of every page's own rows (on every body's pages) is
// made on a car it can be made on, exported through the app's own job,
// and the files must differ in what they draw. The design's JSON in the
// file does not count. A new option is covered the day it is added.
//
// This file: the first categories, and that the usual file with every
// damage stage holds what the smaller one compared here does; the rest
// are in every_option_car_2_test.dart. One page alone: --plain-name
// 'Aero / Roof'.
import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'every_option_cars.dart';
import 'every_option_common.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cars = Cars();
  checkCarPages(cars, first: true);

  test('every part, colour and word of the kit is a row', () {
    final rows = {
      for (var p = 0; p < cars.pages.length; p++) ...cars.rowsOf(p),
    };
    for (final s in CarKit.slots) {
      expect(rows, contains('part:${s.id}'));
    }
    for (final c in CarKit.channels) {
      expect(
        rows.any((r) => r.split('#').first == 'colour:${c.id}'),
        isTrue,
        reason: c.id,
      );
    }
    for (final t in CarKit.texts) {
      expect(rows, contains('text:${t.id}'));
    }
    expect(cars.staleRules, isEmpty, reason: 'listed, but no such row');
  });

  test('the same design is the same file', () async {
    final again = ExportBench(carOneStage, workers: 1);
    addTearDown(again.close);
    final d = cars.json(cars.states.last);
    expect((await again.export(d)).drawn, printOfGlb(carOneStage(d)).drawn);
  });

  test('the usual file, with every damage stage, holds all the same '
      'meshes and pictures', () async {
    final all = ExportBench(carAllStages), one = ExportBench(carOneStage);
    addTearDown(all.close);
    addTearDown(one.close);
    // (A car per option: each option's own meshes and pictures. Without
    // blood, mud and bullet holes: the one-stage file holds only the level
    // it shows, painted for it alone; car_kit's blood_test, layers_test and
    // inside_layers_test check both.)
    final designs = [
      for (final d in cars.covering)
        d.copyWith(
          parts: {...d.parts, for (final l in carLayers) l.id: 'none'},
        ),
    ];
    await Future.wait([
      for (final d in designs)
        () async {
          final json = cars.json(d);
          final has = (await all.export(json, pieces: true)).pieces.toSet();
          final of = (await one.export(json, pieces: true)).pieces;
          expect(of, isNotEmpty);
          expect(
            of.where((p) => !has.contains(p)),
            isEmpty,
            reason: '${d.parts}',
          );
        }(),
    ]);
    // ignore: avoid_print
    print('${designs.length} cars, both files');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
