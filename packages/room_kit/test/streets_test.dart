// Streets (streets.dart, street_build.dart): roads with kerbs and raised
// pavements laid on the land, joining at corners and T-junctions, with
// painted lines and zebra crossings; saved with the design, standing
// things lifted onto pavements, and all of it in the .glb.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _town({bool hill = true}) {
  var d = const RoomDesign(
    name: 'Corner',
    width: 60,
    depth: 60,
    floor: 'phGrass',
    outdoor: true,
  );
  var t = RoomTerrain.flat(d);
  if (hill) {
    for (var i = 0; i < 4; i++) {
      t = t.brush(TerrainTool.raise, 15, 26, 10, 5, base: d.floor) ?? t;
    }
  }
  return d.copyWith(
    terrain: () => t,
    streets: const [
      RoomStreet(id: 'main', points: [(0, 20), (59, 20)], width: 6.5),
      RoomStreet(id: 'side', points: [(30, 20), (30, 59)], width: 6),
      RoomStreet(
        id: 'lane',
        points: [(5, 59), (5, 40), (18, 40)],
        width: 5,
        walk: 2,
        style: StreetStyle.plain,
        centre: StreetLine.none,
        edges: true,
      ),
    ],
  );
}

double _land(RoomDesign d, double x, double z) => landAtGrid(
  d,
  (x + d.widthM / 2) / RoomDesign.cell,
  (z + d.depthM / 2) / RoomDesign.cell,
);

void main() {
  final d = _town();
  final net = streetNetOf(d);
  // (The main street's middle line: z = -4.75 m; the side street's:
  // x = 0.25 m.)
  final (mainX, mainZ) = d.cellCentre(30, 20);

  test('saved with the design; outdoors only', () {
    expect(RoomDesign.fromJson(d.toJson()), d);
    expect(repairRoom(d).streets, d.streets);
    expect(repairRoom(d.copyWith(outdoor: false)).streets, isEmpty);
    final odd = RoomStreet.fromJson({
      'id': 'x',
      'width': 99,
      'kerb': -1,
      'points': [
        [0, 0],
        [4, 4],
      ],
    })!;
    expect(odd.width, RoomStreet.maxWidth);
    expect(odd.kerb, 0);
  });

  test('roads join with rounded kerbs; pavements round them', () {
    // On the roads, on the pavements, off them.
    expect(net.road(mainX + 10, mainZ), lessThan(0));
    expect(net.road(mainX, mainZ + 10), lessThan(0));
    expect(net.road(mainX + 10, mainZ + 4.5), greaterThan(0));
    expect(net.outer(mainX + 10, mainZ + 4.5), lessThan(0));
    expect(net.outer(mainX + 10, mainZ + 8), greaterThan(0));
    // The T's inner corner is rounded: just inside the two roads'
    // sharp corner the road goes on.
    final cx = mainX + 3 + 0.4, cz = mainZ + 3.25 + 0.4;
    expect(
      math.max(net.roadOf(0, cx, cz), net.roadOf(1, cx, cz)),
      greaterThan(0),
    );
    expect(net.road(cx, cz), lessThan(0));
    // Zebra crossings: either side of the T on the main street, one on
    // the side street.
    expect(net.crossings(0), hasLength(2));
    expect(net.crossings(1), hasLength(1));
    expect(net.crossings(2), isEmpty);
  });

  test('things stand on the pavement: its kerb higher', () {
    final x = mainX + 10, z = mainZ + 4.5;
    expect(streetRaise(d, x, z), closeTo(0.12, 1e-9));
    expect(groundHeight(d, x, z), closeTo(_land(d, x, z) + 0.12, 1e-6));
    expect(streetRaise(d, mainX + 10, mainZ), 0);
    expect(streetRaise(d, mainX + 10, mainZ + 9), 0);
    expect(hasGround(_town(hill: false)), isTrue);
  });

  test('built on the land: road over it, pavement a kerb higher', () {
    final m = buildRoomModel(d);
    final parts = {
      for (final p in m.root.all)
        if (p.name.startsWith('street_')) p.name: p,
    };
    expect(
      parts.keys,
      containsAll([
        'street_ground_phAsphalt',
        'street_ground_phPavement',
        'street_ground_phKerb',
        'street_ground_phAsphaltGrey',
        'street_ground_phConcrete',
        'street_street_paint_F2C434',
        'street_street_paint_F0ECE2',
      ]),
    );
    void onLand(String name, double over) {
      final pos = parts[name]!.mesh!.positions;
      final nor = parts[name]!.mesh!.normals;
      var n = 0;
      for (var i = 0; i < pos.length; i += 3) {
        if (nor[i + 1] < 0.99) continue;
        final x = pos[i], z = pos[i + 2];
        expect(
          pos[i + 1],
          closeTo(_land(d, x, z) + over, 1e-3),
          reason: '$name at $x, $z',
        );
        n++;
      }
      expect(n, greaterThan(50), reason: name);
    }

    onLand('street_ground_phAsphalt', streetLift);
    onLand('street_ground_phPavement', 0.12);
    // (The side street climbs the hill.)
    final top = parts['street_ground_phAsphalt']!.mesh!.positions;
    var high = 0.0;
    for (var i = 1; i < top.length; i += 3) {
      high = math.max(high, top[i]);
    }
    expect(high, greaterThan(1.5));
    // The kerb's face stands from the road up to the pavement.
    final kerb = parts['street_ground_phKerb']!.mesh!;
    var standing = 0;
    for (var i = 1; i < kerb.normals.length; i += 3) {
      if (kerb.normals[i].abs() < 0.01) standing++;
    }
    expect(standing, greaterThan(40));
  });

  test('in the .glb: the streets\' meshes and their lines', () async {
    final glb = exportRoomGlb(d);
    final j = glbJson(glb);
    final x = j['extras']! as Map;
    expect(RoomDesign.fromJson(x['design']), d);
    final mats = [for (final m in j['materials']! as List) (m as Map)['name']];
    expect(
      mats,
      containsAll([
        'ground:phAsphalt',
        'ground:phPavement',
        'ground:phKerb',
        'street:paint_F2C434',
      ]),
    );
    final nodes = [for (final n in j['nodes']! as List) n as Map];
    final withInfo = nodes.where(
      (n) => (n['extras'] as Map?)?['streets'] != null,
    );
    expect(withInfo, hasLength(1));
    final info = (withInfo.first['extras'] as Map)['streets'] as List;
    expect([for (final s in info) (s as Map)['id']], ['main', 'side', 'lane']);
    expect(((info.first as Map)['crossings'] as List), hasLength(2));
    // (It loads back with every street mesh.)
    final root = await loadGltf(glb);
    final names = <String>{};
    void walk(Node n) {
      names.add(n.name);
      n.children.forEach(walk);
    }

    walk(root);
    expect(names, contains('street_ground_phAsphalt'));
    expect(names, contains('street_street_paint_F0ECE2'));
  });
}
