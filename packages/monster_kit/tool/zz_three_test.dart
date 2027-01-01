// The draw-order check's numbers for every monster, standing and in each
// of its moves half way.
//
//   flutter test tool/flush_monsters_test.dart
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('monsters', () async {
    for (final t in MonsterKit.types.values) {
      final model = buildMonsterModel(t.start, FacetLook.ps1);
      final m = await instantiateMonster(model);
      final scene = Scene(sky: 0xFF000000)..root.add(m.root);
      for (final clip in model.clips) {
        if (!{'spider victory', 'scorpionCrab battleIdle', 'scorpionCrab clackCall'}.contains('${t.id} ${clip.id}')) continue;
        m.pose(clip.id, clip.duration / 2);
        updateSkins(m.root);
        final r = flushCheck(
          '${t.id} ${clip.id}',
          scene,
          subject: m.root,
          views: flushViews(turns: 8),
        );
        // ignore: avoid_print
        print('$r ${r.wrongPx} of ${r.covered}');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}
