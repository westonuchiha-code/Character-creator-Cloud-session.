// The dry-country pieces and grounds (wasteland_props.dart,
// wasteland_ground.dart), the camp and yard pieces
// (wasteland_camp.dart) and the village and market pieces
// (village_props.dart): every piece is in the catalogue with its
// colourways, builds in each of them, and goes into the room's .glb,
// read back; every ground is offered, paints a full page and is laid
// into the exported terrain.
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

int _triangles(Node n) {
  var t = n.mesh?.triangleCount ?? 0;
  for (final c in n.children) {
    t += _triangles(c);
  }
  return t;
}

Node? _find(Node n, bool Function(Node) test) {
  if (test(n)) return n;
  for (final c in n.children) {
    if (_find(c, test) case final hit?) return hit;
  }
  return null;
}

void main() {
  test('every piece is in the catalogue, with a Photo look and colourways', () {
    expect(wastelandObjects.length, 8);
    expect(campObjects.length, 7);
    expect(villageObjects.length, 8);
    expect(adventureObjects.length, 14);
    for (final t in [
      ...wastelandObjects,
      ...campObjects,
      ...villageObjects,
      ...adventureObjects,
    ]) {
      final camp = !wastelandObjects.contains(t);
      expect(roomObjectType(t.id), same(t), reason: t.id);
      expect(
        t.group,
        adventureObjects.contains(t)
            // (Each in the family it dresses.)
            ? const {
                    'avWallTorch': 'Dungeon',
                    'avLantern': 'Dungeon',
                    'avScaffold': 'Dungeon',
                    'avWarnPosts': 'Dungeon',
                    'avCrystalBall': 'Shop',
                    'avRoundCounter': 'Shop',
                    'avHut': 'Village',
                  }[t.id] ??
                  'Adventure'
            : villageObjects.contains(t)
            ? 'Village'
            : camp
            ? 'Camp'
            : 'Wasteland',
      );
      // (A wasteland piece has a Photo look; a camp piece wears the
      // owner's photo grain as it is; a part with none is plain.)
      expect(t.tags.swap, camp ? isNull : 'Photo', reason: t.id);
      if (camp) {
        final tex = {for (final p in t.shape().parts) p.tex};
        expect(
          tex.every((x) => x == null || roomTexture(x) != null),
          isTrue,
          reason: '${t.id} $tex',
        );
      }
      final parts = t.shape().parts;
      expect(parts, isNotEmpty, reason: t.id);
      // (Inside its footprint and its height.)
      for (final p in parts) {
        final m = p.mesh.positions;
        for (var i = 0; i < m.length; i += 3) {
          expect(
            m[i].abs(),
            lessThanOrEqualTo(t.w * 0.25 + 0.06),
            reason: t.id,
          );
          expect(
            m[i + 2].abs(),
            lessThanOrEqualTo(t.d * 0.25 + 0.06),
            reason: t.id,
          );
          expect(
            m[i + 1],
            inInclusiveRange(-1e-6, t.height + 0.02),
            reason: t.id,
          );
        }
      }
      final ways = colourwaysOf(t);
      expect(ways.length, greaterThanOrEqualTo(5), reason: t.id);
      expect(colourSlotsOf(t), isNotEmpty, reason: t.id);
    }
  });

  test(
    'every piece, in every colourway, goes into the .glb',
    timeout: const Timeout(Duration(minutes: 5)),
    () async {
      for (final t in [
        ...wastelandObjects,
        ...campObjects,
        ...villageObjects,
        ...adventureObjects,
      ]) {
        for (final w in colourwaysOf(t)) {
          final d = RoomDesign(
            name: 'Dry',
            width: 24,
            depth: 24,
            floor: 'wlHardpan',
            outdoor: true,
            objects: [
              PlacedObject(
                id: 'piece',
                type: t.id,
                x: 8,
                z: 8,
                colourway: w.id == originalColourway.id ? null : w.id,
              ),
            ],
          );
          final root = (await loadGltfModel(exportRoomGlb(d))).node;
          final node = _find(root, (n) => n.name.contains('piece'));
          expect(node, isNotNull, reason: '${t.id} ${w.id}');
          expect(_triangles(node!), greaterThan(8), reason: '${t.id} ${w.id}');
        }
      }
    },
  );

  test('a colourway paints every tone of a camp or village piece', () {
    // (No shade is left in the piece's own colour: every part in a slot
    // the colourway names takes that slot's new colour, shade for shade.)
    for (final t in [...campObjects, ...villageObjects, ...adventureObjects]) {
      final slotOf = {
        for (final s in colourSlotsOf(t))
          for (final c in s.colours) c: s,
      };
      final own = t.shape().parts;
      for (final w in colourwaysOf(t).where((w) => !w.isOriginal)) {
        final painted = colouredShape(t, w.id).parts;
        expect(painted.length, own.length, reason: '${t.id} ${w.id}');
        var turned = 0;
        for (final (i, p) in own.indexed) {
          final s = slotOf[p.colour];
          final to = s == null ? null : w.colours[s.name];
          if (s == null || to == null) {
            expect(painted[i].colour, p.colour, reason: '${t.id} ${w.id} $i');
            continue;
          }
          expect(
            painted[i].colour,
            recolour(p.colour, s.key, to),
            reason: '${t.id} ${w.id} $i',
          );
          if (painted[i].colour != p.colour) turned++;
        }
        expect(turned, greaterThan(0), reason: '${t.id} ${w.id}');
      }
      // (Every toned part is in a slot: only a doorway's dark and a
      // stall's goods keep their own colour.)
      final loose = {
        for (final p in own)
          if (!slotOf.containsKey(p.colour)) p.colour,
      };
      // (An adventure piece's flames, coals, water and a banner's stone
      // foot and brass tip keep theirs too.)
      expect(
        loose.length,
        lessThanOrEqualTo(adventureObjects.contains(t) ? 6 : 3),
        reason: '${t.id} $loose',
      );
    }
  });

  test('every ground is offered, paints a page and is laid in the .glb', () {
    expect(wastelandFinishes.length, 5);
    for (final f in wastelandFinishes) {
      expect(groundFirst, contains(f.id));
      final px = f.pixels();
      expect(px.length, f.size * f.size, reason: f.id);
      expect(px.toSet().length, greaterThan(3), reason: f.id);
      expect(f.bends, f.id != 'wlCobbles', reason: f.id);
      final d = RoomDesign(
        name: 'Dry',
        width: 16,
        depth: 16,
        floor: f.id,
        outdoor: true,
      );
      final j = glbJson(exportRoomGlb(d));
      expect(j['meshes'], isNotEmpty, reason: f.id);
      final own = groundFinish(f.id).pixels().toSet();
      final baked = <int>{
        for (final (_, px) in buildRoomModel(d).textures.values) ...px,
      };
      expect(own.intersection(baked).length, greaterThan(3), reason: f.id);
    }
  });

  // A chest's lid and a fire's flames are in the exported file: the lid
  // its own node on its hinge, the coins and the flames under a node
  // shown only in their state.
  test('a chest opens and a fire lights in the .glb', () {
    Map<String, Object?> file(String type, Map<String, Object?> state) =>
        glbJson(
          exportRoomGlb(
            RoomDesign(
              name: 'Dry',
              width: 12,
              depth: 12,
              floor: 'wlHardpan',
              outdoor: true,
              objects: [
                PlacedObject(id: 'p', type: type, x: 4, z: 4, state: state),
              ],
            ),
          ),
        );
    Map<String, Object?> node(Map<String, Object?> j, String name) => [
      for (final n in (j['nodes']! as List).cast<Map<String, Object?>>())
        if (n['name'] == name) n,
    ].last;
    Map<String, Object?> extras(Map<String, Object?> n) =>
        (n['extras']! as Map).cast<String, Object?>();
    // (Does [parent] hold a node named [name] under it?)
    bool holds(
      Map<String, Object?> j,
      Map<String, Object?> parent,
      String name,
    ) {
      final nodes = (j['nodes']! as List).cast<Map<String, Object?>>();
      for (final c in (parent['children'] as List? ?? const []).cast<int>()) {
        if (nodes[c]['name'] == name || holds(j, nodes[c], name)) return true;
      }
      return false;
    }

    final shut = file('avChest', const {});
    final open = file('avChest', const {'open': true});
    final lid = extras(node(shut, 'p_lid'));
    expect(lid['moves'], 'lid');
    expect(lid['openAngle'], closeTo(-1.75, 1e-6));
    expect(node(shut, 'p_lid')['rotation'], isNull);
    expect(node(open, 'p_lid')['rotation'], isNotNull);
    final sw = (extras(node(shut, 'obj_p'))['switch']! as Map);
    expect(sw['openIn'], ['open', 'empty']);
    expect(extras(node(shut, 'obj_p'))['states'], contains('locked'));
    // (The coins: there while open, hidden while shut, gone when empty.)
    expect(extras(node(shut, 'p_state_open'))['shownIn'], ['open']);
    expect(extras(node(shut, 'p_state_open'))['visible'], false);
    expect(extras(node(open, 'p_state_open'))['visible'], isNull);
    expect(node(open, 'p_state_open')['children'], isNotEmpty);

    for (final type in ['avBrazier', 'avCampfire', 'avWallTorch']) {
      final on = file(type, const {'on': true});
      final off = file(type, const {'on': false});
      final o = extras(node(on, 'obj_p'));
      expect(o['states'], ['off', 'on', 'broken'], reason: type);
      expect((o['logic']! as Map)['light'], isNotNull, reason: type);
      expect((o['switch']! as Map)['glowIn'], ['on'], reason: type);
      // (The flames: a glowing part under the node of the `on` state,
      // so out of sight whenever the fire is not burning.)
      for (final (j, lit) in [(on, true), (off, false)]) {
        final st = node(j, 'p_state_on');
        expect(extras(st)['shownIn'], ['on'], reason: type);
        expect(extras(st)['visible'], lit ? isNull : false, reason: type);
        expect(holds(j, st, 'p_glow'), isTrue, reason: type);
        expect(extras(node(j, 'p_glow'))['glow'], true, reason: type);
      }
    }
  });
}
