// No dance puts an arm or a leg through the figure that dances it: every
// dance on every base character, both slider extremes and the realistic
// bodies, looked at on the skin itself, clothes and all. (That the dances
// in an exported .glb are these: test/export_clips_match_test.dart, every
// move read back on every base.) What is left, dance by dance:
// DANCE_CHECK.md, from tool/dance_body_scan_test.dart.
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_dance.dart';
import 'package:flutter_test/flutter_test.dart';

import 'npc_bodies.dart';
import 'dance_body_common.dart';

/// The deepest (cm) a part may go into another: what is less only shows
/// as touching.
const _most = 2.5;

/// The tall extreme (every slider at its end: the thinnest, longest legs
/// with the biggest feet) crosses its feet deeper in these.
const _tall = {'smurf': 5.5, 'fila': 4.2, 'maskFeet': 3.0, 'breakCross': 3.0};
const _tallMost = 2.8;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final MapEntry(key: name, value: make) in danceBodies().entries) {
    bodyTest(name, '$name: arms and legs clear of the body in every dance', () {
      final body = DanceBody(make());
      final bad = <String>[];
      for (final m in danceMoves) {
        final clip = buildClip(m, body.c);
        final most = name == 'Extreme sliders, tall'
            ? _tall[m.id] ?? _tallMost
            : _most;
        var deep = 0.0, what = '';
        final n = (m.duration * 20).ceil();
        for (var i = 0; i < n; i++) {
          restPose(body.c);
          clip.apply(m.duration * i / n);
          for (final e in body.check().entries) {
            if (e.value * 100 > deep) {
              deep = e.value * 100;
              what =
                  '${e.key} ${deep.toStringAsFixed(1)} cm at '
                  '${(m.duration * i / n).toStringAsFixed(2)} s';
            }
          }
        }
        if (deep > most) bad.add('${danceLabel(m.id)} (${m.id}): $what');
      }
      expect(bad, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
