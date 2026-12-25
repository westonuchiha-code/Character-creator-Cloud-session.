// Night lighting outdoors (master list 10j9): a halo round every light
// that is on, the rooms behind the lit windows, and lamps in every
// sample area with a road, all read back from the exported .glb.
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Node;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbFloats, glbUshorts;

List<Map> _nodes(Map j) => (j['nodes']! as List).cast<Map>();

/// A town street with lamps along it and a shop beside it.
RoomDesign _town() {
  const d = RoomDesign(
    name: 'Night',
    width: 160,
    depth: 120,
    floor: 'phGrass',
    outdoor: true,
  );
  final r = repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      streets: [
        const RoomStreet(
          id: 's',
          points: [(0, 60), (159, 60)],
          walk: 3,
        ).withLanes(forward: 1, backward: 1, lane: 3.5),
      ],
      buildings: [
        const AreaBuilding(
          id: 'b',
          x: 60,
          z: 20,
          width: 20,
          depth: 18,
          ground: GroundFloor.shop,
          paving: 3,
        ),
        BuildingType.office.make('o', 100, 20),
        BuildingType.flats.make('f', 20, 20),
      ],
    ),
  );
  final lamps = lineStreet(r, 's', 'sfLampTall', gap: 20).$1;
  return lineStreet(lamps, 's', 'sfLampPost', gap: 33).$1;
}

Map _material(Map j, Map node) {
  final prim =
      (((j['meshes'] as List)[node['mesh'] as int] as Map)['primitives']
                  as List)
              .single
          as Map;
  return (j['materials'] as List)[prim['material'] as int] as Map;
}

Map _prim(Map j, Map node) =>
    (((j['meshes'] as List)[node['mesh'] as int] as Map)['primitives'] as List)
            .single
        as Map;

bool _hidden(Map n) =>
    ((n['extensions'] as Map?)?['KHR_node_visibility'] as Map?)?['visible'] ==
    false;

void main() {
  final town = _town();
  late final Uint8List nightGlb = exportRoomGlb(
    withTimeOfDay(town, DayTime.night),
  );
  late final Uint8List dayGlb = exportRoomGlb(withTimeOfDay(town, DayTime.day));

  test('every light outdoors has a halo in the file, shown while on', () {
    final lights = [
      for (final o in town.objects)
        if (roomObjectType(o.type)?.tags.light != null) o,
    ];
    expect(lights.length, greaterThan(6));
    for (final (glb, on, night) in [
      (nightGlb, true, 1.0),
      (dayGlb, false, 0),
    ]) {
      final j = glbJson(glb);
      final bin = glbBin(glb);
      final nodes = {for (final n in _nodes(j)) n['name']: n};
      var glowing = 0;
      for (final o in lights) {
        final n = nodes['${o.id}_halo'];
        expect(n, isNotNull, reason: o.id);
        final x = n!['extras'] as Map;
        final tag = roomObjectType(o.type)!.tags.light!;
        expect(x['halo'], isTrue);
        expect(x['of'], 'obj_${o.id}');
        expect(x['radius'], closeTo(haloRadius(tag), 1e-3));
        expect(x['colour'], colourHex(tag.colour));
        expect(x['glowIn'], ['on']);
        expect(x['centre'], [tag.x, tag.y, tag.z]);
        expect(
          x['strength'],
          closeTo(haloByDay + (1 - haloByDay) * night, 1e-3),
        );
        // (Shown while its light is on. Under its light's glow part it
        // shows and hides with that node, the switch a game has
        // already, with no flag of its own; a light with no glow part:
        // under the object, hidden by itself in the day's file.)
        final parent = _nodes(j).firstWhere(
          (p) => ((p['children'] as List?) ?? const []).any(
            (i) => identical(_nodes(j)[i as int], n),
          ),
        );
        if (x['withGlow'] == true) {
          final px = parent['extras'] as Map;
          expect(px['glow'], isTrue, reason: o.id);
          expect(px['glowIn'], x['glowIn']);
          expect('${parent['name']}', startsWith('${o.id}_glow'));
          expect(_hidden(parent), !on, reason: o.id);
          expect(_hidden(n), isFalse, reason: o.id);
          expect(x.containsKey('visible'), isFalse);
          glowing++;
        } else {
          expect(parent['name'], 'obj_${o.id}');
          expect(_hidden(n), !on, reason: o.id);
          expect(x['visible'], on ? isNull : false);
        }
        // (Its material: unlit, blended, its colours added.)
        final m = _material(j, n);
        expect(m['name'], haloMaterial);
        expect(m['alphaMode'], 'BLEND');
        expect(m['doubleSided'], isTrue);
        expect((m['extensions'] as Map).keys, contains('KHR_materials_unlit'));
        final clear = (m['extras'] as Map)['clear'] as Map;
        expect(clear['glow'], isTrue);
        expect(clear['cover'], 1);
        expect(clear['edge'], -1);
        expect((m['extras'] as Map)['blend'], 'add');
        // (Its colours: the light's own in the middle, black at the
        // rim, never lit or baked over: the same on every fan.)
        final p = _prim(j, n);
        final attrs = p['attributes'] as Map;
        final cols = glbUshorts(j, bin, attrs['COLOR_0'] as int);
        final pos = glbFloats(j, bin, attrs['POSITION'] as int);
        var rim = 0, heart = 0;
        for (var i = 0; i * 4 < cols.length; i++) {
          final dx = pos[i * 3] - tag.x,
              dy = pos[i * 3 + 1] - tag.y,
              dz = pos[i * 3 + 2] - tag.z;
          final d = dx * dx + dy * dy + dz * dz;
          final sum = cols[i * 4] + cols[i * 4 + 1] + cols[i * 4 + 2];
          expect(d, lessThan(haloRadius(tag) * haloRadius(tag) * 1.001));
          if (d > haloRadius(tag) * haloRadius(tag) * 0.98) {
            expect(sum, 0, reason: 'rim of ${o.id}');
            rim++;
          }
          if (d < 1e-8) {
            expect(sum, greaterThan(0));
            heart++;
          }
        }
        expect(heart, 6);
        expect(rim, 48);
      }
      expect(glowing, greaterThan(6));
      // (Hidden halos are not in the file's counts of what shows.)
      expect((j['extensionsUsed'] as List), contains('KHR_node_visibility'));
    }
  });

  test('a halo is fainter by day, and the same mesh at every time', () {
    final byTime = {
      for (final t in DayTime.values)
        t: buildRoomModel(withTimeOfDay(town, t, lightsOn: true)),
    };
    final id = town.objects.firstWhere((o) => o.type == 'sfLampTall').id;
    RoomPart halo(RoomModel m) =>
        m.root.all.firstWhere((p) => p.name == '${id}_halo');
    int heart(RoomModel m) {
      final c = halo(m).mesh!.colors![0];
      return (c >> 16 & 255) + (c >> 8 & 255) + (c & 255);
    }

    final night = halo(byTime[DayTime.night]!);
    for (final t in DayTime.values) {
      final h = halo(byTime[t]!);
      expect(h.mesh!.positions, night.mesh!.positions);
      expect(h.mesh!.indices, night.mesh!.indices);
      expect(h.extras['visible'], isNull);
    }
    expect(heart(byTime[DayTime.day]!), lessThan(heart(byTime[DayTime.dusk]!)));
    expect(
      heart(byTime[DayTime.dusk]!),
      lessThan(heart(byTime[DayTime.night]!)),
    );
    expect(heart(byTime[DayTime.day]!), greaterThan(0));
  });

  test('a halo takes no snow, and a room indoors has none', () {
    final snowy = buildRoomModel(
      withTimeOfDay(town, DayTime.night).copyWith(snow: 1),
    );
    for (final p in snowy.root.all) {
      if (p.material != haloMaterial) continue;
      expect(p.children, isEmpty, reason: p.name);
    }
    expect(snowy.root.all.where((p) => p.material == haloMaterial), isNotEmpty);
    final indoors = buildRoomModel(livingRoomSample);
    expect(indoors.lights, isNotEmpty);
    expect(indoors.root.all.where((p) => p.material == haloMaterial), isEmpty);
  });

  test('the Creator switches a halo with its light', () async {
    final m = buildRoomModel(withTimeOfDay(town, DayTime.night));
    final view = await instantiateRoom(m);
    final id = town.objects.firstWhere((o) => o.type == 'sfLampPost').id;
    Node find(Node n) {
      if (n.name == '${id}_halo') return n;
      for (final c in n.children) {
        try {
          return find(c);
        } on StateError {
          continue;
        }
      }
      throw StateError('none');
    }

    final halo = find(view.root);
    expect(halo.visible, isTrue);
    expect(halo.material!.clear!.glow, isTrue);
    expect(view.setLight(id, false), isTrue);
    expect(halo.visible, isFalse);
    expect(view.setLight(id, true), isTrue);
    expect(halo.visible, isTrue);
  });

  test('lit windows show the rooms behind them: one picture, each pane '
      'inside one of its rows', () {
    final j = glbJson(nightGlb);
    final bin = glbBin(nightGlb);
    final nodes = {for (final n in _nodes(j)) n['name']: n};
    expect(
      (j['images'] as List).map((i) => (i as Map)['name']),
      contains('tex:$litWindowsTexture'),
    );
    expect(
      ((j['extras'] as Map)['textureSizes'] as Map)['tex:$litWindowsTexture'],
      [litWindowsSize, litWindowsSize],
    );
    final rowsSeen = <int>{};
    for (final b in town.buildings) {
      final lit = nodes['${b.id}_windows_lit']!;
      expect(_hidden(lit), isFalse);
      expect(_material(j, lit)['name'], litWindowsMaterial);
      final p = _prim(j, lit);
      final attrs = p['attributes'] as Map;
      final uv = glbFloats(j, bin, attrs['TEXCOORD_0'] as int);
      final ix = glbUshorts(j, bin, p['indices'] as int);
      // (Each triangle inside one row of the picture: no pane runs from
      // a shop into a room.)
      for (var t = 0; t + 2 < ix.length; t += 3) {
        final vs = [for (var k = 0; k < 3; k++) uv[ix[t + k] * 2 + 1]];
        final rows = {
          for (final v in vs)
            (v * litWindowsRows).floor().clamp(0, litWindowsRows - 1),
        };
        expect(rows, hasLength(1), reason: '${b.id} triangle ${t ~/ 3}: $vs');
        for (final v in vs) {
          expect(v, inInclusiveRange(0, 1));
        }
        rowsSeen.add(rows.single);
      }
    }
    // (A shop's front, rooms and an office floor all among them.)
    expect(rowsSeen, containsAll([litRowShop, litRowRooms, litRowOffice]));
  });

  test('the lit windows picture: four rows, light tones, its plain row '
      'white', () {
    final t = roomTextures[litWindowsTexture]!;
    expect((t.w, t.h), (litWindowsSize, litWindowsSize));
    final px = t.pixels;
    const row = litWindowsSize ~/ litWindowsRows;
    for (var r = 0; r < litWindowsRows; r++) {
      final tones = <int>{};
      var sum = 0.0;
      for (var y = r * row; y < (r + 1) * row; y++) {
        for (var x = 0; x < t.w; x++) {
          final c = px[y * t.w + x];
          expect(c >>> 24, 255);
          tones.add(c);
          sum += ((c >> 16 & 255) + (c >> 8 & 255) + (c & 255)) / 765;
        }
      }
      final mean = sum / (row * t.w);
      if (r == litRowPlain) {
        expect(tones, {0xFFFFFFFF});
      } else {
        // (A room with things in it, lit: many tones, light on the whole.)
        expect(tones.length, greaterThan(20), reason: 'row $r');
        expect(mean, inInclusiveRange(0.45, 0.9), reason: 'row $r');
      }
    }
  });

  test('every sample area with a road or a track has lights, and at night '
      'their pools and halos are in its file', () {
    for (final d in [
      townEdgeSample,
      roadSample,
      interchangeSample,
      townStreetsSample,
      trackSample,
    ]) {
      final lights = [
        for (final o in d.objects)
          if (roomObjectType(o.type)?.tags.light != null) o,
      ];
      expect(lights.length, greaterThanOrEqualTo(6), reason: d.name);
      final j = glbJson(exportRoomGlb(withTimeOfDay(d, DayTime.night)));
      final pools = (j['extras'] as Map)['lightPools'] as Map;
      expect(pools['lights'], hasLength(lights.length), reason: d.name);
      final names = {for (final n in _nodes(j)) n['name']};
      for (final o in lights) {
        expect(names, contains('${o.id}_halo'), reason: d.name);
      }
    }
  });
}
