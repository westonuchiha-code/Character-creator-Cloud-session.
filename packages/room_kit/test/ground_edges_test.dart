// Three looks of the outdoor areas (master list 10j9), each checked in
// the exported .glb read back (EVERYTHING EXPORTS):
// * where grounds meet (ground_edges.dart, edge_build.dart): the
//   roadside along a road with no pavement and along a race track, a
//   loose path's frayed sides, its mouth on a road and its tyre tracks;
// * the floodlights' pools: ground a strong light lifts past its own
//   picture goes to a lit twin of its material (`<name>_lit` nodes), and
//   a light's beam;
// * the hill over the tunnel: grass and growth on top, rock only on its
//   cut faces.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Map> _nodes(Map<String, Object?> j) => {
  for (final n in (j['nodes']! as List).cast<Map>()) n['name'] as String: n,
};

/// Each mesh node of [glb] by name: its corners in room space, their
/// colours, its triangles.
Future<Map<String, (List<Vector3>, List<int>, List<int>)>> _meshes(
  Uint8List glb,
) async {
  final root = (await loadGltfModel(glb, name: 'area')).node;
  final out = <String, (List<Vector3>, List<int>, List<int>)>{};
  root.visit(Matrix4.identity(), (node, world) {
    final m = node.mesh;
    if (m == null || m.indices.isEmpty) return;
    out[node.name] = (
      [
        for (var v = 0; v < m.vertexCount; v++)
          world.transform3(
            Vector3(
              m.positions[v * 3],
              m.positions[v * 3 + 1],
              m.positions[v * 3 + 2],
            ),
          ),
      ],
      [for (var v = 0; v < m.vertexCount; v++) m.colors?[v] ?? 0xFFFFFFFF],
      m.indices,
    );
  });
  return out;
}

/// The corners of [mesh] that a triangle uses.
Iterable<Vector3> _used((List<Vector3>, List<int>, List<int>) mesh) =>
    {...mesh.$3}.map((i) => mesh.$1[i]);

/// A flat field with one road across it and a dirt path off it.
RoomDesign _lane({
  String floor = 'phGrass',
  double snow = 0,
  bool path = true,
}) {
  final d = RoomDesign(
    name: 'Lane',
    width: 80,
    depth: 80,
    floor: floor,
    outdoor: true,
    snow: snow,
  );
  return repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      streets: [
        const RoomStreet(
          id: 'lane',
          points: [(0, 40), (79, 40)],
          walk: 0,
          style: StreetStyle.plain,
          edges: true,
          crossings: false,
        ),
      ],
      paths: [
        if (path)
          const RoomPath(
            id: 'track',
            points: [(40, 42), (40, 70)],
            ground: 'phDirt',
            width: 5,
          ),
      ],
    ),
  );
}

void main() {
  const long = Timeout(Duration(minutes: 10));

  group('where grounds meet', () {
    final d = _lane();
    late final glb = exportRoomGlb(d);
    late final j = glbJson(glb);
    late final nodes = _nodes(j);
    late final net = streetNetOf(d);

    test('the roadside is in the file: its strip and its picture', () {
      final n = nodes['edge_road_phAsphaltGrey_phGrass']!;
      expect(n['mesh'], isNotNull);
      final x = n['extras'] as Map;
      expect(x['edge'], 'road');
      expect(x['road'], 'phAsphaltGrey');
      expect(x['ground'], 'phGrass');
      expect(x['layer'], -1);
      // (Its two looks, dry and wet, as the road has them.)
      expect(x['dry'], roadEdgeMaterial('phAsphaltGrey', 'phGrass'));
      expect(x['wet'], wetMaterial(x['dry'] as String));
      final materials = [
        for (final m in (j['materials']! as List).cast<Map>()) m['name'],
      ];
      expect(materials, containsAll([x['dry'], x['wet']]));
      final sizes = (j['extras']! as Map)['textureSizes'] as Map;
      expect(sizes[x['dry']], [256, 256]);
    });

    test('a roadside lies on the road and the land, off the lines', () async {
      final m = (await _meshes(glb))['edge_road_phAsphaltGrey_phGrass']!;
      var onRoad = 0, far = 0.0;
      for (final v in _used(m)) {
        final r = net.road(v.x, v.z);
        // (Never as far in as the edge line, 0.25 m from the edge.)
        expect(r, greaterThan(-roadEdgeIn - 0.02));
        if (r < -0.05) onRoad++;
        far = math.max(far, r);
        final over = v.y - groundHeight(d, v.x, v.z);
        expect(over, greaterThan(0.005));
        expect(over, lessThan(0.06));
      }
      expect(onRoad, greaterThan(50));
      // (Out a ragged metre or so, never a straight line: more than one
      // distance out.)
      expect(far, greaterThan(1.2));
      expect(far, lessThan(roadEdgeAcross - roadEdgeIn));
    }, timeout: long);

    test('a loose path stops at the road; its ground washes over it', () async {
      final ms = await _meshes(glb);
      for (final v in _used(ms['path_track']!)) {
        expect(net.road(v.x, v.z), greaterThan(-0.06));
      }
      // Its frayed sides: out past its own edge, on the land.
      final half = 5 * RoomDesign.cell / 2;
      final (px, _) = d.cellCentre(40, 42);
      var out = 0.0;
      for (final v in _used(ms['edge_path_track']!)) {
        out = math.max(out, (v.x - px).abs() - half);
      }
      expect(out, greaterThan(0.3));
      expect(out, lessThan(1.2));
      expect((nodes['edge_path_track']!['extras'] as Map)['edge'], 'path');
      // Its mouth: on the asphalt, furthest down the wheel lines.
      final mouth = nodes['edge_mouth_track']!['extras'] as Map;
      expect(mouth['edge'], 'mouth');
      expect(mouth['mouths'], hasLength(1));
      var deep = 0.0, wheel = 0.0;
      for (final v in _used(ms['edge_mouth_track']!)) {
        final r = -net.road(v.x, v.z);
        if (r > deep) {
          deep = r;
          wheel = (v.x - px).abs();
        }
      }
      expect(deep, greaterThan(1.2));
      expect(wheel, closeTo(0.75, 0.4));
      // Its tyre tracks: the path's own ground with two ruts.
      final tracks = nodes['edge_tracks_track']!;
      expect((tracks['extras'] as Map)['edge'], 'tracks');
      final sizes = (j['extras']! as Map)['textureSizes'] as Map;
      expect(sizes[pathMouthMaterial('phDirt')], [192, 192]);
    }, timeout: long);

    test('none on made ground, none under snow', () {
      for (final other in [
        _lane(floor: 'phConcrete', path: false),
        _lane(snow: 0.7),
      ]) {
        final names = _nodes(glbJson(exportRoomGlb(other))).keys;
        expect(names.where((n) => n.startsWith('edge_')), isEmpty);
      }
      expect(shoulderKind('phConcrete'), isNull);
      expect(shoulderKind('snowFresh'), isNull);
      expect(looseGround('phDirt'), isTrue);
      expect(looseGround('phGrass'), isFalse);
      expect(looseGround('phSlabs'), isFalse);
    }, timeout: long);

    test('the roadside picture starts as the road and ends as the land', () {
      final f = roadEdgeFinish('phAsphaltGrey', 'phGrass');
      final px = f.pixels();
      expect(px.length, f.size * f.size);
      final road = {...roomFinish('phAsphaltGrey', FinishUse.floor).pixels()};
      final rows = f.size ~/ roadEdgeBands;
      for (var band = 0; band < roadEdgeBands; band++) {
        // (Its first rows: the road's own texels and nothing else, so it
        // meets the road without a seam.)
        for (var x = 0; x < f.size; x++) {
          expect(road, contains(px[band * rows * f.size + x]));
          expect(px[band * rows * f.size + x] >> 24, 0xFF);
        }
        // (Its last row: none of the road.)
        var roadish = 0;
        for (var x = 0; x < f.size; x++) {
          if (road.contains(px[(band * rows + rows - 1) * f.size + x])) {
            roadish++;
          }
        }
        expect(roadish, lessThan(f.size ~/ 10));
      }
    });
  });

  test('the sample areas have their edges', () {
    final forest = _nodes(glbJson(exportRoomGlb(forestSample)));
    expect(
      forest.keys.where((n) => n.startsWith('edge_road_phAsphaltGrey_')),
      isNotEmpty,
    );
    expect(forest, contains('edge_path_chute'));
    expect(forest, contains('edge_mouth_chute'));
    expect(forest, contains('edge_tracks_chute'));
    expect(forest, contains('edge_path_shrinePath'));
    expect(
      (forest['edge_mouth_chute']!['extras'] as Map)['mouths'],
      hasLength(2),
    );
    final track = _nodes(glbJson(exportRoomGlb(trackSample)));
    expect(track.keys.where((n) => n.startsWith('edge_road_')), isNotEmpty);
    final roads = _nodes(glbJson(exportRoomGlb(roadSample)));
    expect(roads.keys.where((n) => n.startsWith('edge_road_')), isNotEmpty);
  }, timeout: long);

  group('light pools', () {
    test('a beam: strong inside it, only its spill past its edge', () {
      const lamp = LightTag(0, 4, 0);
      expect(lamp.beamAt(1), 1);
      expect(lamp.beamAt(0.1), 1);
      expect(lamp.toJson().containsKey('beam'), isFalse);
      final mast = roomObjectType('inYardLight')!.tags.light!;
      expect(mast.beam, 50);
      expect(mast.toJson()['beam'], 50);
      expect(mast.beamAt(1), LightTag.beamGain);
      expect(mast.beamAt(math.cos(40 * math.pi / 180)), LightTag.beamGain);
      expect(mast.beamAt(math.cos(55 * math.pi / 180)), LightTag.beamSpill);
      final rim = mast.beamAt(math.cos(48 * math.pi / 180));
      expect(rim, greaterThan(LightTag.beamSpill));
      expect(rim, lessThan(LightTag.beamGain));
    });

    // A concrete yard with a road and one floodlight mast beside it.
    RoomDesign yard() {
      final d = const RoomDesign(
        name: 'Yard',
        width: 80,
        depth: 80,
        floor: 'phConcrete',
        outdoor: true,
      );
      final r = repairRoom(
        d.copyWith(
          terrain: () => RoomTerrain.flat(d),
          streets: [
            const RoomStreet(
              id: 'lane',
              points: [(0, 40), (79, 40)],
              walk: 0,
              style: StreetStyle.plain,
              edges: true,
              crossings: false,
            ),
          ],
        ),
      );
      return placeObject(r, 'inYardLight', 40, 50, 0).$1!;
    }

    test('by day: no lit twins', () {
      final names = _nodes(glbJson(exportRoomGlb(yard()))).keys;
      expect(names.where((n) => n.endsWith('_lit')), isEmpty);
    }, timeout: long);

    test('every time of day has the same twins, to blend between', () {
      final d = withTimeOfDay(yard(), DayTime.night);
      Set<String> lit(Uint8List glb) => {
        for (final n in _nodes(glbJson(glb)).keys)
          if (n.endsWith('_lit')) n,
      };
      final night = lit(exportRoomGlb(d));
      expect(night, contains('street_ground_phAsphaltGrey_lit'));
      final files = roomTimeOfDayFiles(d);
      expect(files.keys, contains('.day.glb'));
      for (final e in files.entries) {
        expect(lit(e.value), night, reason: e.key);
      }
    }, timeout: long);

    test('by day the ground a light can reach is as bright as the ground '
        'round it: no paler patch, in the open and in a yard', () async {
      for (final outdoor in [true, false]) {
        var d = repairRoom(
          RoomDesign(
            name: 'Garden',
            width: 40,
            depth: 40,
            floor: 'phGrass',
            outdoor: outdoor,
            openSky: !outdoor,
          ),
        );
        for (final x in [8, 13, 18, 23, 28]) {
          d = placeObject(d, 'gvGlowFlowers', x, 20, 0).$1!;
        }
        final glb = exportRoomGlb(
          withTimeOfDay(d, DayTime.day, lightsOn: true),
        );
        final gain =
            ((_nodes(glbJson(glb))['floor_lit']!['extras'] as Map)['gain']
                    as num)
                .toDouble();
        final ms = await _meshes(glb);
        final plain = ms['floor']!, lit = ms['floor_lit']!;
        final all = {
          for (final i in {...plain.$3})
            (plain.$1[i].x, plain.$1[i].z): plain.$2[i],
        };
        var met = 0;
        for (final i in {...lit.$3}) {
          final c = all[(lit.$1[i].x, lit.$1[i].z)];
          if (c == null) continue;
          met++;
          for (final s in [16, 8, 0]) {
            expect(
              (lit.$2[i] >> s & 255) * gain,
              closeTo(c >> s & 255, 3),
              reason: 'outdoor $outdoor at ${lit.$1[i]}',
            );
          }
        }
        expect(met, greaterThan(3));
      }
    }, timeout: long);

    test('at night the ground under a floodlight is in its lit twin', () async {
      final d = withTimeOfDay(yard(), DayTime.night);
      final glb = exportRoomGlb(d);
      final j = glbJson(glb);
      final nodes = _nodes(j);
      final lit = nodes['street_ground_phAsphaltGrey_lit']!;
      final x = lit['extras'] as Map;
      expect(x['litOf'], 'street_ground_phAsphaltGrey');
      expect(x['layer'], -1);
      final gain = (x['gain'] as num).toDouble();
      expect(gain, greaterThan(1.3));
      expect(gain, lessThanOrEqualTo(roomLitGain));
      expect(x['material'], 'ground:phAsphaltGrey~lit');
      // (Both its looks' twins are in the file, for a game that swaps
      // dry for wet.)
      expect(x['dry'], 'ground:phAsphaltGrey~lit');
      expect(x['wet'], 'ground:phAsphaltGrey~wet~lit');
      final materials = [
        for (final m in (j['materials']! as List).cast<Map>()) m['name'],
      ];
      expect(materials, containsAll([x['dry'], x['wet']]));
      final sizes = (j['extras']! as Map)['textureSizes'] as Map;
      expect(sizes[x['dry']], sizes['ground:phAsphaltGrey']);
      // It is its parent's child, and between them they are the road.
      final parent = nodes['street_ground_phAsphaltGrey']!;
      final all = (j['nodes']! as List).cast<Map>();
      expect(parent['children'], contains(all.indexOf(lit)));
      final ms = await _meshes(glb);
      final a = ms['street_ground_phAsphaltGrey']!;
      final b = ms['street_ground_phAsphaltGrey_lit']!;
      final day = (await _meshes(
        exportRoomGlb(yard()),
      ))['street_ground_phAsphaltGrey']!;
      expect(a.$3.length + b.$3.length, day.$3.length);
      // The pool: its twin's colour times its gain is well over what the
      // road's own picture could show, right under the mast; and where
      // the twin meets the plain road, the two are as bright.
      final mast = buildRoomModel(d).lights.single.position;
      double shown(int c, double k) {
        double lin(int v) {
          final s = v / 255;
          return s <= 0.04045
              ? s / 12.92
              : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
        }

        // (As bright as the light makes the picture, in the file's own
        // linear measure, green.)
        return lin(c >> 8 & 0xFF) * k;
      }

      var best = 0.0, bestOff = 0.0;
      for (final i in {...b.$3}) {
        final v = shown(b.$2[i], 1);
        if (v > best) {
          best = v;
          bestOff = math.sqrt(
            math.pow(b.$1[i].x - mast.x, 2) + math.pow(b.$1[i].z - mast.z, 2),
          );
        }
      }
      // (The twin's picture is [gain] times the road's: over 1.4 times
      // the road at its day's brightest.)
      expect(best * gain, greaterThan(0.8));
      expect(bestOff, lessThan(6));
      // Far from the mast the road is dark, and not in the twin.
      for (final i in {...b.$3}) {
        final off = math.sqrt(
          math.pow(b.$1[i].x - mast.x, 2) + math.pow(b.$1[i].z - mast.z, 2),
        );
        expect(off, lessThan(16));
      }
      // The lit picture is the road's own, brighter.
      expect(lit['mesh'], isNotNull);
    }, timeout: long);
  });

  group('trees with depth', () {
    test('a cedar wall: crowns one behind another, not one face', () {
      const d = RoomDesign(
        name: 'Wall',
        width: 60,
        depth: 60,
        floor: 'phGrass',
        outdoor: true,
      );
      final r = placeObject(d, 'ntfCedarWall', 10, 10, 0).$1!;
      final root = buildRoomModel(r).root.children
          .firstWhere((c) => c.name.startsWith('obj_'));
      // (Needles' corners over the trunks' height, by how far back.)
      final depths = <double>[];
      void walk(RoomPart p) {
        final m = p.mesh;
        if (m != null && p.name.endsWith('nt_needle')) {
          for (var i = 0; i < m.positions.length; i += 3) {
            if (m.positions[i + 1] > 12.5) depths.add(m.positions[i + 2]);
          }
        }
        p.children.forEach(walk);
      }

      walk(root);
      depths.sort();
      // Tips over 12.5 m both in the front row and well behind it.
      expect(depths.last - depths.first, greaterThan(1.5));
    });

    test('a wooded backdrop: its near trees have two sides and rows', () {
      final j = glbJson(exportRoomGlb(forestSample));
      final b = (j['extras']! as Map)['backdrop']! as Map;
      final node = _nodes(j)[b['node']]!;
      final mesh = (j['meshes']! as List)[node['mesh'] as int] as Map;
      final prim = (mesh['primitives'] as List).first as Map;
      final count =
          ((j['accessors']! as List)[prim['indices'] as int] as Map)['count']
              as int;
      // (More than the three flat ridges and the peaks alone: a tent of
      // two faces for each tier of each near tree.)
      expect(count ~/ 3, greaterThan(2500));
    }, timeout: long);
  });

  group('the hill over a tunnel', () {
    RoomDesign field(String type) {
      const d = RoomDesign(
        name: 'Hill',
        width: 60,
        depth: 60,
        floor: 'phGrass',
        outdoor: true,
      );
      return placeObject(d, type, 10, 10, 0).$1!;
    }

    /// Every mesh part of the object in [d], by its name.
    Map<String, Mesh> partsOf(RoomDesign d) {
      final out = <String, Mesh>{};
      void walk(RoomPart p) {
        if (p.mesh case final m?) out[p.name] = m;
        p.children.forEach(walk);
      }

      buildRoomModel(d).root.children
          .where((c) => c.name.startsWith('obj_'))
          .forEach(walk);
      return out;
    }

    test('over the portal: a grass bank down to a modest surround', () {
      final parts = partsOf(field('rdTunnelMouth'));
      // (Local heights; the object stands on level ground.)
      (double, double) span(String tex) {
        var lo = 99.0, hi = -99.0;
        for (final e in parts.entries.where((e) => e.key.endsWith(tex))) {
          final p = e.value.positions;
          for (var i = 0; i < p.length; i += 3) {
            lo = math.min(lo, p[i + 1]);
            hi = math.max(hi, p[i + 1]);
          }
        }
        return (lo, hi);
      }

      // The surround: a collar round the 5 m arch, not a block to 6.4 m.
      expect(span('concrete').$2, lessThan(5.0 + 0.8));
      // The bank, in the hillside's cover: from the hill's crest down to
      // under where the old face's top was.
      final (low, crest) = span('nt_hillbank');
      expect(crest, greaterThan(8.2));
      expect(low, lessThan(6.0));
    });

    test('its cover: the hillside textures, in the exported file', () {
      // The owner's photo grounds only: grass, earth, stones.
      final from = {
        for (final id in ['phGrass', 'phEarth', 'phStones'])
          ...roomFinish(id, FinishUse.floor).pixels(),
      };
      final grass = {...roomFinish('phGrass', FinishUse.floor).pixels()};
      for (final id in ['nt_hill', 'nt_hillbank']) {
        final t = roomTexture(id)!;
        expect((t.w, t.h), (256, 256));
        expect(from.containsAll(t.pixels), isTrue, reason: id);
      }
      // The bank's: all grass along its top, bare along its foot.
      final bank = roomTexture('nt_hillbank')!.pixels;
      int green(int row) => [
        for (var x = 0; x < 256; x++)
          if (grass.contains(bank[row * 256 + x])) 1,
      ].length;
      expect(green(0), 256);
      expect(green(255), lessThan(26));
      // The hill's: mostly grass, some of it worn through.
      final hill = roomTexture('nt_hill')!.pixels;
      final worn = hill.where((c) => !grass.contains(c)).length / hill.length;
      expect(worn, greaterThan(0.04));
      expect(worn, lessThan(0.4));
      for (final (type, tex) in [
        ('rdTunnelMouth', 'nt_hillbank'),
        ('rdTunnelBore', 'nt_hill'),
        ('rdTunnelBore', 'nt_hillbank'),
      ]) {
        final j = glbJson(exportRoomGlb(field(type)));
        final images = [
          for (final i in (j['images']! as List).cast<Map>()) i['name'],
        ];
        expect(images, contains('tex:$tex'), reason: type);
      }
    });

    test('on top: bushes and young cedars, in the exported file', () {
      final d = field('rdTunnelBore');
      final parts = partsOf(d);
      final needles = parts.entries.firstWhere(
        (e) => e.key.endsWith('nt_needle'),
      );
      var top = -1.0, low = 99.0;
      for (var i = 1; i < needles.value.positions.length; i += 3) {
        top = math.max(top, needles.value.positions[i]);
        low = math.min(low, needles.value.positions[i]);
      }
      expect(top, greaterThan(12));
      expect(top, lessThanOrEqualTo(roomObjectType('rdTunnelBore')!.height));
      // (They stand on the hill, not on the road.)
      expect(low, greaterThan(8));
      final names = _nodes(glbJson(exportRoomGlb(d))).keys;
      expect(names.where((n) => n.endsWith('nt_needle')), isNotEmpty);
      expect(names.where((n) => n.endsWith('nt_bark')), isNotEmpty);
    });
  });
}
