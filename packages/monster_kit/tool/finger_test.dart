// A fingerprint of stone slimes, triangle for triangle (and of their moves
// apart), to tell whether a change left them as they were.
import 'dart:io';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import '../test/stone_slime_checks.dart';

int _mix(int h, Iterable<num> of) {
  for (final v in of) {
    h = (h ^ v.hashCode) * 0x100000001b3;
  }
  return h;
}

void main() {
  test('finger', () {
    final o = StringBuffer();
    for (final shape in shapes) {
      for (final end in const [null, 0.0, 1.0]) {
        for (final e in const [
          <String, String>{},
          {'tendrils': 'tentacles', 'top': 'horns'},
          {'elementParts': 'rockCrystals'},
          {'elementParts': 'rockGold'},
          {'elementParts': 'rockGeodes'},
        ]) {
          final m = buildMonsterModel(stoneSlime(shape, end, e), FacetLook.ps1);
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
          o.writeln('$shape $end $e ${m.triangles} $h moves $c');
        }
      }
    }
    File(Platform.environment['OUT']!).writeAsStringSync('$o');
  }, timeout: Timeout.none);
}
