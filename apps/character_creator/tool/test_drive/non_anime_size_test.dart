// A few non-anime characters exported with every move, for their sizes:
// him, her, her in a skirt, and one of each with as much on as there is.
//
//   cd apps/character_creator && flutter test
//     tool/test_drive/non_anime_size_test.dart --dart-define=OUT=/some/dir
import 'dart:io';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/non_anime');

void main() {
  for (final (name, d) in [
    ('him', RealisticDesign.dressed()),
    ('her', RealisticDesign.dressed(sex: RealisticSex.female)),
    ('striped', const RealisticDesign(outfit: ROutfit.stripedTee)),
    (
      'skirt',
      const RealisticDesign(
        sex: RealisticSex.female,
        outfit: ROutfit.cropTank,
        clothes: {'bottom': 'low_skirt_ruffle_dip'},
      ),
    ),
  ]) {
    test(name, () {
      final w = Stopwatch()..start();
      final glb = realisticExportJob((d.toJson(), true));
      File('$_out/$name.glb')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(glb);
      // ignore: avoid_print
      print('@@ $name ${glb.length} ${w.elapsed}');
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
