// The outdoors from the owner's photos (nature_photos.dart): the nature
// pieces' Photo look and the photo grounds. The toy look stays every
// piece's own; a piece shown in its Photo look and a photo ground both
// go into the room's .glb (the other look there too, hidden, for a game
// to switch).
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _yard() {
  var d = const RoomDesign(
    name: 'Photo yard',
    width: 16,
    depth: 16,
    floor: 'phGrass',
    outdoor: true,
  );
  var t = RoomTerrain.flat(d);
  t = t.brush(TerrainTool.raise, 3, 3, 2, 3, base: d.floor) ?? t;
  t =
      t.brush(
        TerrainTool.paint,
        5,
        5,
        2,
        8,
        ground: 'phSlabs',
        base: d.floor,
      ) ??
      t;
  d = d.copyWith(terrain: () => t);
  final (next, why) = placeObject(d, 'ntTreeRound', 10, 10, 0);
  expect(next, isNotNull, reason: why);
  d = next!;
  final o = d.objects.last;
  return d.withObject(o.copyWith(state: {...o.state, 'alt': true}));
}

void main() {
  test('every nature piece has a Photo look; its own stays the toy one', () {
    for (final t in natureObjects) {
      expect(t.tags.swap, 'Photo', reason: t.id);
      final own = {for (final p in t.shape().parts) p.tex};
      expect(own.any((x) => x != null && x.startsWith('np_')), isFalse);
    }
    final tree = natureObjects.firstWhere((t) => t.id == 'ntTreeRound');
    final alt = {for (final p in tree.shape().parts) p.altTex};
    expect(alt, containsAll(['np_leaf', 'np_bark']));
    for (final id in ['np_leaf', 'np_needle', 'np_shrub', 'np_bark']) {
      expect(roomTexture(id), isNotNull, reason: id);
    }
  });

  test('a second look drawn as the first is marked alike, and no other', () {
    for (final t in roomObjects) {
      if (t.tags.swap == null) continue;
      final alike = t.shape().parts.every(
        (p) => (p.altTex == null || p.altTex == p.tex) && p.inLooks == null,
      );
      expect(t.tags.swapAlike, alike, reason: t.id);
    }
    // In the file too.
    var d = _yard();
    final (next, why) = placeObject(d, 'ntFern', 2, 12, 0);
    expect(next, isNotNull, reason: why);
    d = next!;
    final fern = d.objects.last.id, tree = d.objects.first.id;
    final j = glbJson(exportRoomGlb(d));
    Map swapOf(String id) {
      final x = (j['nodes']! as List)
          .map((n) => (n as Map)['extras'])
          .whereType<Map>()
          .firstWhere((x) => x['id'] == id && x['logic'] != null);
      return (x['logic'] as Map)['swap'] as Map;
    }

    expect(swapOf(fern), {'alt': 'Photo', 'alike': true});
    expect(swapOf(tree), {'alt': 'Photo'});
  });

  test('the photo grounds are offered and laid without a repeat', () {
    for (final id in ['phGrass', 'phEarth', 'phLitter', 'phStones']) {
      expect(groundFirst, contains(id));
      final f = groundFinish(id);
      expect(f.metres, greaterThan(8), reason: id);
      expect(f.pixels().toSet().length, greaterThan(3), reason: id);
    }
  });

  test('a Photo-look piece and a photo ground go into the .glb', () {
    final d = _yard();
    final j = glbJson(exportRoomGlb(d));
    final mats = [for (final m in j['materials']! as List) (m as Map)['name']];
    final images = [for (final m in j['images']! as List) (m as Map)['name']];
    // (The ground: painted into the terrain's own picture, named in the
    // extras.)
    expect(((j['extras']! as Map)['terrain']! as Map)['grounds'], [
      'phGrass',
      'phSlabs',
    ]);
    expect(mats, contains('terrain:0_0'));
    final (_, baked) = buildRoomModel(d).textures['terrain:0_0']!;
    final colours = baked.toSet();
    for (final g in ['phGrass', 'phSlabs']) {
      final own = groundFinish(g).pixels().toSet();
      expect(own.intersection(colours).length, greaterThan(3), reason: g);
    }
    expect(images, containsAll(['tex:np_leaf', 'tex:np_bark']));
    // (The tree: its Photo look shown, its toy look there, hidden.)
    final nodes = [for (final n in j['nodes']! as List) n as Map];
    final id = d.objects.last.id;
    Map node(String name) => nodes.firstWhere((n) => n['name'] == name);
    bool shown(Map n) => (n['extras'] as Map?)?['visible'] != false;
    final toy = node('${id}_look_0'), photo = node('${id}_look_1');
    expect(shown(photo), isTrue);
    expect(shown(toy), isFalse);
    Set<String> texOf(Map n) {
      final out = <String>{};
      void walk(Map n) {
        if (n['mesh'] case final int m) {
          for (final p
              in ((j['meshes']! as List)[m] as Map)['primitives'] as List) {
            out.add(mats[(p as Map)['material'] as int]! as String);
          }
        }
        for (final c in (n['children'] as List?) ?? const []) {
          walk(nodes[c as int]);
        }
      }

      walk(n);
      return out;
    }

    expect(texOf(photo), contains('tex:np_leaf'));
    expect(texOf(toy), contains('tex:nt_leaf'));
    // (Its design keeps the look: a game reads `alt` as the Photo look.)
    final x = j['extras']! as Map;
    expect(RoomDesign.fromJson(x['design']), d);
  });
}
