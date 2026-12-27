// The shadow every monster stands in (shadow.dart): its measures are in
// each monster's file, wide enough for its body, and in a scene it lies
// on the ground under the monster and follows its hands and feet.
import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighting_kit/lighting_kit.dart' show ShadowBlot, shadowImage;
import 'package:monster_kit/monster_kit.dart';

void main() {
  for (final t in MonsterKit.types.values) {
    test('${t.id}: its shadow is in its file, as wide as it is', () {
      final m = buildMonsterModel(t.start, FacetLook.ps1);
      final json = glbJson(exportMonsterGlb(m))!;
      final s = ((json['extras'] as Map)['game'] as Map)['shadow'] as Map;
      expect(s, m.facts['shadow']);
      final (lo, hi) = m.bounds;
      expect(s['width'], greaterThan(hi.x - lo.x));
      expect(s['depth'], greaterThan(hi.z - lo.z));
      expect(s['strength'], inInclusiveRange(0.3, 1));
      final blots = {for (final b in ShadowBlot.values) b.name};
      expect(blots, contains(s['blot']));
      final nodes = {
        for (final n in (json['nodes'] as List).cast<Map>()) n['name'],
      };
      expect(nodes, contains(s['under']));
      for (final c in (s['contacts'] as List? ?? const []).cast<Map>()) {
        expect(nodes, contains(c['joint']));
        expect(c['width'], inInclusiveRange(0.3, 6));
        expect(c['depth'], inInclusiveRange(0.3, 6));
      }
      expect((s['contacts'] as List?)?.length ?? 0, switch (t.id) {
        'junkApe' || 'junkCat' => 4,
        'junkBird' => 2,
        _ => 0,
      });
    });
  }

  test('the ape: on the ground under it, following a lifted fist', () async {
    final ape = await instantiateMonster(
      buildMonsterModel(MonsterKit.types['junkApe']!.start, FacetLook.ps1),
    );
    ape.root.position = Vector3(3, 0, -9);
    final shade = MonsterShadow(ape, await shadowImage());
    List<Node> on() => [
      for (final n in shade.root.children)
        if (n.visible) n,
    ];
    ape.pose('idle', 0);
    shade.update();
    expect(shade.root.position, Vector3(3, 0, -9));
    expect(on(), hasLength(5));
    for (final n in on()) {
      expect(n.position.y, closeTo(0.03, 1e-6));
    }
    // (The ground pound has both fists high before they come down.)
    var least = 5;
    for (var t = 0.0; t < 1.1; t += 0.1) {
      ape.pose('attackPound', t);
      shade.update();
      if (on().length < least) least = on().length;
    }
    expect(least, lessThanOrEqualTo(3));
    ape.dispose();
  });
}
