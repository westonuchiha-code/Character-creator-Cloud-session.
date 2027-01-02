// A fingerprint of stone slimes, triangle for triangle (and of their moves
// apart), to tell whether a change left them as they were.
// OUT=file; PART= and OF= share it out; SET=all: every mix of the sweep, else
// the ten shapes five ways each. What to compare it with is in fingerprints/:
// - ten_shapes_3106b59d.txt: the look that was approved. Its moves have been
//   mended since: compare without them (sed 's/ moves .*//');
// - all_mixes_c6f7a732.txt (sorted; moves too), for work on speed. It leaves
//   out block/many/none, whose geodes changed in the next commit;
// - all_mixes_speed.txt: all 119 later, after the speed work. Two differ from
//   before it, as meant: crest/cyclops/maw (its geode no longer flattened) and
//   pyramid/angry/maw (its tendrils kept off each other: moves only). Eight
//   more have other moves since stones that whip through another between two
//   keys are seen;
// - build_times_c6f7a732.txt, ground_472124dc.txt: what time and ground
//   measurements gave, the last for 95 of the mixes (stone_ground_test.dart);
// - ten_shapes_c6f7a732.txt: the ten again, later, with their moves. Two differ
//   from what was approved, with as many triangles: the biggest dome and the
//   biggest crest with fool's gold.
import 'dart:io';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import '../test/slime_checks.dart' show share;
import '../test/stone_slime_checks.dart';
import '../test/stone_slime_sweep.dart' show everyStone;

int _mix(int h, Iterable<num> of) {
  for (final v in of) {
    h = (h ^ v.hashCode) * 0x100000001b3;
  }
  return h;
}

void main() {
  test('finger', () {
    final env = Platform.environment;
    final part = int.parse(env['PART'] ?? '1'),
        of = int.parse(env['OF'] ?? '1');
    final all = [
      // (SET=all: every mix of the sweep. Else the ten shapes, five ways.)
      if (env['SET'] == 'all')
        for (final d in everyStone()) (d.name, d)
      else
        for (final shape in shapes)
          for (final end in const [null, 0.0, 1.0])
            for (final e in const [
              <String, String>{},
              {'tendrils': 'tentacles', 'top': 'horns'},
              {'elementParts': 'rockCrystals'},
              {'elementParts': 'rockGold'},
              {'elementParts': 'rockGeodes'},
            ])
              ('$shape $end $e', stoneSlime(shape, end, e)),
    ];
    final o = StringBuffer();
    for (final (name, d) in share(all, part, of)) {
      final w = Stopwatch()..start();
      final m = buildMonsterModel(d, FacetLook.ps1);
      // ignore: avoid_print
      print('T ${w.elapsedMilliseconds} ms $name');
      var h = 7, c = 7;
      for (final p in m.pieces) {
        h = _mix(h, p.mesh.positions);
        h = _mix(h, p.mesh.uvs);
        h = _mix(h, p.mesh.indices);
      }
      h = _mix(h, m.page);
      for (final k in m.clips) {
        for (final r in [...k.rotations.values, ...k.places.values]) {
          c = _mix(c, r);
        }
      }
      o.writeln('$name ${m.triangles} $h moves $c');
    }
    File(Platform.environment['OUT']!).writeAsStringSync('$o');
  }, timeout: Timeout.none);
}
