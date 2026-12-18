// A summoned monster walking out through a ring portal (vfx_kit's
// summon_portal: its reveal from the front, the model walking its own
// length through the ring in the reveal's seconds) plays its own walk:
// the clip a game has in the monster's .glb, with the speed it walks at
// (rootSpeed), so a game can pace the walk to the reveal.
import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the walk through the portal is in the monster\'s .glb', () async {
    final base = spiderType.presets.firstWhere(
      (d) => d.name == 'Cobalt Tarantula',
    );
    final d = MonsterKit.repair(
      base.copyWith(sizes: {...base.sizes, 'size': 1.9}),
    );
    final m = buildMonsterModel(d, FacetLook.ps1);
    final glb = exportMonsterGlb(m);
    final json = glbJson(glb)!;
    final clips = (json['extras'] as Map)['clips'] as Map;
    final walk = clips['walk'] as Map;
    expect(walk['loop'], isTrue);
    final (speed, _) = spiderRoot(SpiderSpec(d), 'walk');
    expect((walk['rootSpeed'] as num).toDouble(), closeTo(speed!, 1e-3));
    expect(speed, greaterThan(0));
    final anims = [
      for (final a in (json['animations'] as List).cast<Map>()) a['name'],
    ];
    expect(anims, contains('walk'));

    // The stage plays the very clip the file has.
    final g = await loadGltfModel(glb, name: d.name);
    final fromFile = g.animations['walk']!;
    final live = await instantiateMonster(m);
    expect(live.clips['walk']!.duration, closeTo(fromFile.duration, 1e-3));
  });
}
