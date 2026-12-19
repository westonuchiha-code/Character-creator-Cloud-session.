// The meadow hollow (outdoor_sample.dart), the ready-made outdoor area:
// it is a real terrain area made with the editor's tools, and its .glb
// export carries all of it: it loads back (engine3d's glTF reader) with
// the ground where the design has it, every thing standing where it
// stands, the battle spots, camera and backdrop, and the design itself.
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  final d = meadowHollowSample;

  test('a sculpted, painted, dressed terrain area', () {
    final t = d.terrain!;
    final (lo, hi) = t.span;
    expect(hi - lo, greaterThan(3));
    expect(t.grounds, containsAll(['phMeadow', 'phDirt', 'phGravel']));
    expect(d.objects.length, greaterThan(150));
    expect(d.objects.length, lessThanOrEqualTo(d.objectCap));
    final kinds = {for (final o in d.objects) o.type};
    for (final k in ['ntTreePine', 'ntBushRound', 'ntRockTall', 'ntFern']) {
      expect(kinds, contains(k));
    }
    // (Nothing it holds fails the rules: repairing it changes nothing.)
    expect(repairRoom(d), d);
    expect(roomSamples, contains(d));
    expect(d.battle!.party, hasLength(4));
  });

  test('its .glb loads back and matches the design', () async {
    final glb = exportRoomGlb(d);
    final j = glbJson(glb);
    final x = j['extras']! as Map;
    expect(RoomDesign.fromJson(x['design']), d);
    expect((x['terrain']! as Map)['grid'], [d.terrain!.nx, d.terrain!.nz]);
    expect((x['battle']! as Map)['camera'], 'battle_camera');

    final root = await loadGltf(glb);
    final nodes = <String, Node>{};
    final world = <String, Matrix4>{};
    void walk(Node n, Matrix4 parent) {
      final m = parent * n.local;
      nodes[n.name] = n;
      world[n.name] = m;
      for (final c in n.children) {
        walk(c, m);
      }
    }

    walk(root, Matrix4.identity());
    // Every thing, where the design stands it (on the ground).
    for (final o in d.objects) {
      final m = world['obj_${o.id}'];
      expect(m, isNotNull, reason: o.id);
      final (ox, oy, oz, _) = objectPlacement(d, o);
      final p = m!.getTranslation();
      expect(p.x, closeTo(ox, 1e-3), reason: o.id);
      expect(p.y, closeTo(oy, 1e-3), reason: o.id);
      expect(p.z, closeTo(oz, 1e-3), reason: o.id);
    }
    // The ground: every corner of every terrain part on the design's
    // ground.
    var corners = 0;
    for (final e in nodes.entries) {
      final n = e.value;
      if (!(e.key == 'floor' ||
          e.key.startsWith('ground_') ||
          e.key.startsWith('terrain_') && e.key != 'terrain_edge')) {
        continue;
      }
      final pos = n.mesh?.positions;
      if (pos == null) continue;
      final m = world[e.key]!;
      for (var v = 0; v < pos.length; v += 3 * 7) {
        final w = m.transform3(Vector3(pos[v], pos[v + 1], pos[v + 2]));
        expect(w.y, closeTo(groundHeight(d, w.x, w.z), 1e-3));
        corners++;
      }
    }
    expect(corners, greaterThan(300));
    // The battle: its spots on the ground, the camera and backdrop there.
    final b = d.battle!;
    for (final (i, s) in b.party.indexed) {
      final p = world['battle_party_$i']!.getTranslation();
      expect(p.x, closeTo(s.x, 1e-3));
      expect(p.y, closeTo(groundHeight(d, s.x, s.z), 1e-3));
    }
    for (var i = 0; i < b.enemies.length; i++) {
      expect(nodes['battle_enemy_$i'], isNotNull);
    }
    expect(nodes['battle_camera'], isNotNull);
    expect(nodes['battle_backdrop']?.mesh, isNotNull);
  });
}
