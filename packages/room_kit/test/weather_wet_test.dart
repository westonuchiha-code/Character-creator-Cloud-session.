// Wet after rain (master list step 10j4, part 1; wet_ground.dart,
// puddles.dart, puddle_build.dart): an outdoor area's streets wet (their
// roads, pavements, kerbs and lines darker and glinting) and its puddles,
// placed from the streets and buildings and tinted by the lights near
// them; everything read back from the .glb, dry and wet both in it.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbFloats;

List<Map> _nodes(Map j) => (j['nodes']! as List).cast<Map>();

List<String> _materials(Map j) => [
  for (final m in (j['materials']! as List).cast<Map>()) m['name'] as String,
];

String _materialOf(Map j, Map node) {
  final mesh = (j['meshes'] as List)[node['mesh'] as int] as Map;
  final prim = (mesh['primitives'] as List).first as Map;
  return _materials(j)[prim['material'] as int];
}

List<Map> _puddles(Map j) => [
  for (final n in _nodes(j))
    if ((n['extras'] as Map?)?['puddle'] != null) n,
];

/// A flat 100 m area with a town street across it (pavements, kerbs).
RoomDesign _street({double wet = 0, int? sky}) {
  const d = RoomDesign(
    name: 'Wet',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
  );
  final r = repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      streets: [
        const RoomStreet(
          id: 's',
          points: [(0, 100), (199, 100)],
          walk: 3,
        ).withLanes(forward: 1, backward: 1, lane: 3.5),
      ],
    ),
  );
  return r.copyWith(wet: wet, sky: sky);
}

/// The mean brightness (0..255) of texels [px].
double _mean(Uint32List px) {
  var sum = 0.0;
  for (final c in px) {
    sum += ((c >> 16 & 255) + (c >> 8 & 255) + (c & 255)) / 3;
  }
  return sum / px.length;
}

void main() {
  test('wet is saved with the area, outdoors only, and off under snow', () {
    final d = _street(wet: 1);
    expect(d.rainy, isTrue);
    expect(d.toJson()['wet'], 1.0);
    expect(RoomDesign.fromJson(d.toJson()), d);
    expect(_street().toJson().containsKey('wet'), isFalse);
    final indoor = RoomDesign.fromJson({
      ...const RoomDesign(name: 'In', width: 10, depth: 10).toJson(),
      'wet': 1,
    });
    expect(indoor!.wet, 0);
    expect(d.copyWith(snow: 0.7).rainy, isFalse);
  });

  test('the streets\' dry and wet looks are both in the file', () {
    for (final wet in [0.0, 1.0]) {
      final glb = exportRoomGlb(_street(wet: wet));
      final j = glbJson(glb);
      final weather = (j['extras'] as Map)['weather'] as Map;
      expect(weather['wet'], wet);
      final swaps = (weather['wetMaterials'] as Map).cast<String, String>();
      expect(
        swaps.keys,
        containsAll(['ground:phAsphalt', 'ground:phPavement']),
      );
      final mats = _materials(j);
      for (final e in swaps.entries) {
        expect(mats, containsAll([e.key, e.value]));
        expect(e.value, '${e.key}~wet');
      }
      // Each street mesh names its two looks and wears the one asked for.
      final road = _nodes(j)
          .firstWhere((n) => n['name'] == 'street_ground_phAsphalt');
      final ex = road['extras'] as Map;
      expect(ex['dry'], 'ground:phAsphalt');
      expect(ex['wet'], 'ground:phAsphalt~wet');
      expect(_materialOf(j, road), wet > 0 ? ex['wet'] : ex['dry']);
      // Both pictures in the file; the wet darker than the dry.
      final images = [
        for (final i in (j['images'] as List).cast<Map>()) i['name'],
      ];
      final textures = buildRoomModel(_street(wet: wet)).textures;
      for (final e in swaps.entries) {
        if (!e.key.startsWith('ground:')) continue;
        expect(images, containsAll([e.key, e.value]));
        expect(
          _mean(textures[e.value]!.$2),
          lessThan(_mean(textures[e.key]!.$2) * 0.8),
          reason: e.key,
        );
      }
    }
  });

  test('puddles: on the streets, in the file dry or wet, shown when wet', () {
    final d = townStreetsSample.copyWith(wet: 1);
    final placed = streetPuddles(d);
    expect(placed.length, greaterThan(10));
    expect(
      placed.map((p) => p.kind).toSet(),
      containsAll(['kerbside', 'pavement', 'lot']),
    );
    final net = streetNetOf(d);
    for (final p in placed) {
      if (p.onRoad) {
        expect(net.road(p.x, p.z), lessThan(0), reason: p.id);
      } else {
        expect(net.road(p.x, p.z), greaterThan(0), reason: p.id);
        expect(net.paved(p.x, p.z), lessThan(0), reason: p.id);
      }
    }
    // The same every time.
    expect(
      streetPuddles(townStreetsSample.copyWith(wet: 1)).map((p) => p.x),
      placed.map((p) => p.x),
    );
    for (final wet in [0.0, 1.0]) {
      final j = glbJson(exportRoomGlb(townStreetsSample.copyWith(wet: wet)));
      final nodes = _puddles(j);
      expect(nodes, hasLength(placed.length));
      final listed = ((j['extras'] as Map)['weather'] as Map)['puddles'];
      expect(listed, [for (final n in nodes) n['name']]);
      for (final n in nodes) {
        final ex = n['extras'] as Map;
        expect(ex['kind'], isA<String>());
        expect((ex['centre'] as List), hasLength(3));
        expect((ex['size'] as List), hasLength(2));
        expect(ex['tint'], matches(RegExp(r'^#[0-9A-F]{6}$')));
        expect(_materialOf(j, n), 'puddle');
        final hidden =
            (n['extensions'] as Map?)?['KHR_node_visibility'] != null;
        expect(hidden, wet == 0, reason: '${n['name']}');
      }
    }
    // Indoors, or with no streets: none.
    expect(
      streetPuddles(const RoomDesign(name: 'In', width: 10, depth: 10)),
      isEmpty,
    );
  });

  test('a puddle takes the colour of the lights near it, more at night', () {
    // A pink-lit arcade cabinet on a pavement, beside a kerbside puddle.
    var d = _street(wet: 1);
    final p = streetPuddles(d).firstWhere((p) => p.kind == 'kerbside');
    final cx = ((p.x + 50) / RoomDesign.cell).round();
    final cz = ((p.z + 50) / RoomDesign.cell).round();
    final side = p.z > 0 ? 1 : -1;
    final (lit, problem) = placeObject(
      d,
      'grArcade',
      cx,
      cz + side * 5,
      side > 0 ? 2 : 0,
      state: roomObjectType('grArcade')!.tags.startState,
    );
    expect(problem, isNull);
    d = lit!;
    Map puddle(RoomDesign d) =>
        _puddles(glbJson(exportRoomGlb(d)))
                .firstWhere((n) => n['name'] == p.id)['extras']
            as Map;
    int hex(Map ex) =>
        int.parse((ex['tint'] as String).substring(1), radix: 16);
    double pinkness(int c) =>
        ((c >> 16 & 255) + (c & 255)) / 2 - (c >> 8 & 255);
    final bare = puddle(_street(wet: 1, sky: 0xFF141A30));
    final night = puddle(d.copyWith(sky: 0xFF141A30));
    final day = puddle(d);
    final lights = (night['lights'] as List).cast<Map>();
    expect(lights.first['of'], startsWith('obj_grArcade'));
    expect(lights.first['pull'] as num, greaterThan(0.1));
    expect(pinkness(hex(night)), greaterThan(pinkness(hex(bare)) + 15));
    expect(pinkness(hex(night)), greaterThan(pinkness(hex(day))));
  });

  test('a traffic light\'s lenses are in the puddles\' data, not baked', () {
    var d = _street(wet: 1);
    final p = streetPuddles(d).firstWhere((p) => p.kind == 'kerbside');
    final cx = ((p.x + 50) / RoomDesign.cell).round();
    final cz = ((p.z + 50) / RoomDesign.cell).round();
    final side = p.z > 0 ? 1 : -1;
    final (next, problem) = placeObject(
      d,
      'sfTrafficLight',
      cx + 6,
      cz + side * 7,
      side > 0 ? 2 : 0,
    );
    expect(problem, isNull);
    d = next!;
    final ex =
        _puddles(glbJson(exportRoomGlb(d)))
                .firstWhere((n) => n['name'] == p.id)['extras']
            as Map;
    final signals = (ex['signals'] as List).cast<Map>();
    expect(
      signals.map((s) => s['signal']).toSet(),
      containsAll(['red', 'amber', 'green']),
    );
    expect(
      signals.firstWhere((s) => s['signal'] == 'red')['colour'],
      '#E83A2A',
    );
  });

  test('wet changes nothing else: objects and the ground off the streets', () {
    final dry = glbJson(exportRoomGlb(townStreetsSample));
    final wet = glbJson(exportRoomGlb(townStreetsSample.copyWith(wet: 1)));
    final a = {for (final n in _nodes(dry)) n['name']: n};
    final b = {for (final n in _nodes(wet)) n['name']: n};
    expect(b.keys.toSet(), a.keys.toSet());
    for (final name in a.keys) {
      if ('$name'.startsWith('obj_')) {
        expect(b[name]!['translation'], a[name]!['translation']);
        expect(b[name]!['mesh'] != null, a[name]!['mesh'] != null);
      }
    }
    // The same vertices on the road, dry and wet.
    final binD = glbBin(exportRoomGlb(townStreetsSample));
    final binW = glbBin(exportRoomGlb(townStreetsSample.copyWith(wet: 1)));
    List<double> pos(Map j, ByteData bin) {
      final n = _nodes(j)
          .firstWhere((n) => n['name'] == 'street_ground_phAsphalt');
      final m = (j['meshes'] as List)[n['mesh'] as int] as Map;
      final at = ((m['primitives'] as List).first as Map)['attributes'] as Map;
      return glbFloats(j, bin, at['POSITION'] as int);
    }

    expect(pos(wet, binW), pos(dry, binD));
  });
}
