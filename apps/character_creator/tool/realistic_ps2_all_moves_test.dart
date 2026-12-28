// The low-poly (PS2 look) figures with every move there is, dances and
// poses too, written as the .glb files a game gets: what the clipping
// check reads and what the pictures of the moves are taken of.
//
//   flutter test tool/realistic_ps2_all_moves_test.dart \
//     --dart-define=OUT=/some/dir [--dart-define=SEX=female]
import 'dart:io';

import 'package:character_creator/src/moves_picker.dart' show portraitPoses;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/ps2_moves');
const _sex = String.fromEnvironment('SEX');

void main() {
  for (final sex in RealisticSex.values) {
    if (_sex.isNotEmpty && sex.name != _sex) continue;
    test(
      '${sex.label}: every move, exported',
      timeout: const Timeout(Duration(minutes: 30)),
      () {
        final t = Stopwatch()..start();
        final ids = realisticMoveIds(all: true);
        for (final p in portraitPoses) {
          expect(ids, contains(p.move));
        }
        final glb = realisticGlbJob((
          RealisticDesign.dressed(sex: sex).toJson(),
          ids,
          false,
          512,
        ));
        Directory(_out).createSync(recursive: true);
        File('$_out/ps2_moves_${sex.name}.glb').writeAsBytesSync(glb);
        // ignore: avoid_print
        print(
          '${sex.name}: ${ids.length} moves, ${glb.length ~/ 1024} KB, '
          '${t.elapsed.inSeconds} s',
        );
      },
    );
  }
}
