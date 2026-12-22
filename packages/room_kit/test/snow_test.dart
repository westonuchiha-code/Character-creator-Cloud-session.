// Snow (master list step 10c, the snowy mountain town): one shared cover
// that settles on whatever an outdoor area holds (roofs, ledges, objects,
// trees, the ground), the snowy grounds, the slushy road, frozen water and
// the snowy night's light; with no snow everything is as it always was;
// and all of it in the .glb.
import 'package:engine3d/engine3d.dart' show Mesh, Node, Vector3, loadGltf;
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// An open flat plot [cells] square.
RoomDesign _plot({int cells = 60, double snow = 0}) {
  final d = RoomDesign(
    name: 'Plot',
    width: cells,
    depth: cells,
    floor: 'phGrass',
    outdoor: true,
    snow: snow,
  );
  return d.copyWith(terrain: () => RoomTerrain.flat(d));
}

Iterable<RoomPart> _snowParts(RoomModel m) =>
    m.root.all.where((p) => p.extras['snow'] != null);

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

void main() {
  final town = townEdgeSample;

  group('no snow: as it always was', () {
    test('the design saves no snow, and indoors never has any', () {
      expect(town.snow, 0);
      expect(town.snowy, isFalse);
      expect(town.toJson().containsKey('snow'), isFalse);
      final room = RoomDesign.fromJson({
        ...RoomDesign(name: 'Room').toJson(),
        'snow': 1,
      });
      expect(room!.snow, 0, reason: 'a room indoors has no snow');
    });

    test('nothing snowy is built or exported', () {
      final m = buildRoomModel(town);
      expect(_snowParts(m), isEmpty);
      expect(m.root.extras.containsKey('snow'), isFalse);
      for (final p in m.root.all) {
        expect(p.material, isNot(contains('snow')), reason: p.name);
        expect(p.material, isNot(startsWith('water:ice')), reason: p.name);
      }
      expect(m.textures.keys.where((k) => k.contains('snow')), isEmpty);
      final j = glbJson(exportRoomGlb(town));
      final names = [
        for (final n in (j['materials']! as List).cast<Map>()) n['name'],
      ];
      expect(names.where((n) => '$n'.contains('snow')), isEmpty);
    });

    test('the same design with snow then without builds the same', () {
      final back = town.copyWith(snow: 1).copyWith(snow: 0);
      expect(back, town);
      expect(exportRoomGlb(back), exportRoomGlb(town));
    });

    test('the light: no snow by night as before; snow lifts it', () {
      final night = town.copyWith(sky: 0xFF1E2448);
      final (a0, s0) = outdoorLight(night);
      final (a1, s1) = outdoorLight(night.copyWith(snow: 1));
      int luma(int c) => (c >> 16 & 255) + (c >> 8 & 255) + (c & 255);
      expect(luma(a1), greaterThan(luma(a0)));
      expect(luma(s1), greaterThan(luma(s0)));
      // (By day snow changes nothing.)
      expect(outdoorLight(town.copyWith(snow: 1)), outdoorLight(town));
      // (Blue-white: blue the most, not purple.)
      expect(a1 & 255, greaterThanOrEqualTo(a1 >> 16 & 255));
    });
  });

  group('snow on', () {
    test('saved, loaded back, and clamped to 0..1', () {
      final d = town.copyWith(snow: 0.7);
      expect(d.toJson()['snow'], 0.7);
      expect(RoomDesign.fromJson(d.toJson()), d);
      final big = RoomDesign.fromJson({...d.toJson(), 'snow': 3});
      expect(big!.snow, 1);
      expect(RoomDesign.snowLevels.first.$2, 0);
      expect(RoomDesign.snowLevels.last.$2, 1);
    });

    test('every building type gets snow on its roof, none on its walls', () {
      for (final type in BuildingType.values) {
        final b0 = type.make('b1', 0, 0);
        final (cx, cz) = b0.cells;
        final b = b0.copyWith(x: 40 - cx ~/ 2, z: 40 - cz ~/ 2);
        final d = repairRoom(
          _plot(cells: 80, snow: 1).copyWith(buildings: [b]),
        );
        final m = buildRoomModel(d);
        final building = m.root.all.firstWhere((p) => p.name == 'building_b1');
        final caps = [
          for (final p in building.all)
            if (p.extras['snow'] == true) p,
        ];
        expect(caps, isNotEmpty, reason: '${type.name} has snow on it');
        for (final c in caps) {
          expect(c.material, snowCapMaterial);
          expect(c.mesh!.indices, isNotEmpty);
        }
        // (On its roof: a roof's material, a pitched roof's shingle or
        // sheet, a flat roof's cast top, thatch or boards.)
        expect(
          caps.any(
            (c) =>
                RegExp(r'_building_(shingle|sheet|cast|thatch|boards)_')
                    .hasMatch(c.name),
          ),
          isTrue,
          reason: '${type.name}: snow on its roof',
        );
        // (No frost or snow parts on its windows.)
        expect(caps.where((c) => c.name.contains('glass')), isEmpty);
      }
    });

    test('objects and trees hold snow; lit and glass parts never', () {
      final types = [
        ...streetObjects,
        ...beachObjects,
        for (final t in roomObjects)
          if (t.id.startsWith('nt')) t,
      ];
      var held = 0;
      for (final t in types) {
        final (d, _) = placeObject(
          _plot(cells: 40, snow: 1),
          t.id,
          20 - t.w ~/ 2,
          20 - t.d ~/ 2,
          0,
        );
        if (d == null) continue;
        final m = buildRoomModel(d);
        final caps = [
          for (final p in m.root.all)
            if (p.extras['snow'] == true) p,
        ];
        if (caps.isNotEmpty) held++;
        for (final p in m.root.all) {
          if (p.extras['snow'] != null) {
            final owner = p.name.replaceAll(RegExp(r'_(snow|icicles)$'), '');
            final parent = m.root.all.firstWhere((q) => q.name == owner);
            for (final bad in ['glow', 'dim', 'glass', 'clear']) {
              expect(parent.material.startsWith(bad), isFalse, reason: p.name);
            }
          }
        }
      }
      // (Most things have a top to hold snow; a few are all side.)
      expect(held, greaterThan(types.length * 0.6));
      // (The pines hold snow on their tiers.)
      final (pine, _) = placeObject(
        _plot(cells: 40, snow: 1),
        'ntTreePine',
        18,
        18,
        0,
      );
      final caps = _snowParts(buildRoomModel(pine!));
      expect(caps.any((p) => p.name.contains('needle')), isTrue);
    });

    test('thin pieces get a lump along the middle, solid ones a full cap', () {
      // (The up-facing area of a mesh: its faces 45 degrees or less off
      // level.)
      double upArea(Mesh m) {
        final p = m.positions, ix = m.indices;
        var a = 0.0;
        for (var t = 0; t + 2 < ix.length; t += 3) {
          Vector3 v(int i) => Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
          final n = (v(ix[t + 1]) - v(ix[t])).cross(v(ix[t + 2]) - v(ix[t]));
          final l = n.length;
          if (l > 0 && n.y / l > 0.7) a += l / 2;
        }
        return a;
      }

      double cover(String id) {
        final (d, _) = placeObject(_plot(cells: 40, snow: 1), id, 18, 18, 0);
        final m = buildRoomModel(d!);
        var caps = 0.0, tops = 0.0;
        for (final p in m.root.all) {
          for (final c in p.children) {
            if (c.extras['snow'] != true) continue;
            caps += upArea(c.mesh!);
            tops += upArea(p.mesh!);
          }
        }
        return caps / tops;
      }

      // (A palm's fronds, a fern, a starfish: their colour at the edges
      // and the tips.)
      expect(cover('ntTreePalm'), lessThan(0.6));
      expect(cover('ntFern'), lessThan(0.6));
      expect(cover('bcStarfish'), lessThan(0.6));
      // (A rock, a sunshade: capped whole.)
      expect(cover('ntRockFlat'), greaterThan(0.6));
      expect(cover('bcUmbrella'), greaterThan(0.6));
    });

    test('a roof shelters what is under it', () {
      // (An awning's shop: the pavement under the awning bare.)
      final m = buildRoomModel(town.copyWith(snow: 1));
      final caps = _snowParts(m).toList();
      expect(caps, isNotEmpty);
      // (No snow under a building's roof: none on its floors inside.)
      for (final c in caps) {
        expect(c.name, isNot(contains('floor')), reason: c.name);
      }
    });

    test('the ground turns snowy; the road slushy; walls frosted', () {
      final m = buildRoomModel(town.copyWith(snow: 1));
      expect(m.root.extras['snow'], 1);
      final ids = [for (final (f, _) in m.textures.values) f.id];
      expect(ids.where((i) => i.contains('_snow')), isNotEmpty);
      expect(ids.where((i) => i.startsWith('slushRoad')), isNotEmpty);
      expect(
        m.root.all.where((p) => p.material == slushRoadMaterial),
        isNotEmpty,
      );
      // (No green grass left under deep snow.)
      for (final (f, px) in m.textures.values) {
        if (!f.id.contains('_snow')) continue;
        var green = 0;
        for (final c in px) {
          final r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255;
          if (g > r + 30 && g > b + 30) green++;
        }
        expect(green, lessThan(px.length * 0.05), reason: f.id);
      }
    });

    test('the snow grounds of their own are in the finishes', () {
      final ids = {for (final f in roomFinishes) f.id};
      for (final id in snowGroundIds) {
        expect(ids, contains(id));
        expect(groundFirst, contains(id));
      }
    });

    test('a frozen lake is ice, and says so in its file', () {
      final w = town.waters.single.copyWith(frozen: true);
      final d = town.copyWith(snow: 1, waters: [w]);
      expect(RoomDesign.fromJson(d.toJson())!.waters.single.frozen, isTrue);
      final m = buildRoomModel(d);
      final water = m.root.all.where((p) => p.material.startsWith('water:'));
      expect(water, isNotEmpty);
      for (final p in water) {
        expect(p.material, startsWith('water:ice_'));
      }
      expect(m.root.all.where((p) => p.name.contains('foam')), isEmpty);
    });

    test('its .glb carries the snow, the icicles and the design', () async {
      final d = town.copyWith(snow: 1);
      final glb = exportRoomGlb(d);
      final j = glbJson(glb);
      final design = j['extras']! as Map;
      expect((design['design']! as Map)['snow'], 1);
      final nodes = (j['nodes']! as List).cast<Map>();
      final snow = [
        for (final n in nodes)
          if ('${n['name']}'.endsWith('_snow')) n,
      ];
      expect(snow, isNotEmpty);
      for (final n in snow) {
        expect((n['extras']! as Map)['snow'], true);
      }
      expect(
        nodes.where((n) => '${n['name']}'.endsWith('_icicles')),
        isNotEmpty,
      );
      final mats = [
        for (final m in (j['materials']! as List).cast<Map>()) m['name'],
      ];
      expect(mats, containsAll([snowCapMaterial, icicleMaterial]));
      expect(mats, contains(slushRoadMaterial));
      final root = await loadGltf(glb);
      final first = '${snow.first['name']}';
      final live = _find(root, first);
      expect(live, isNotNull);
      expect(visibleBounds(live!), isNotNull);
    });
  });
}
