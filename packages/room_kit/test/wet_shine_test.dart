// The shine of wet streets (master list 10j9, wet roads;
// wet_shine_build.dart, puddle_build.dart): a film over every street
// surface that throws the sky and the lights back, most at a low angle,
// and a mirror on every puddle; all read back from the .glb, dry and wet
// both in it, at every time of day.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbFloats, glbUshorts;

List<Map> _nodes(Map j) => (j['nodes']! as List).cast<Map>();

Map _prim(Map j, Map node) =>
    (((j['meshes'] as List)[node['mesh'] as int] as Map)['primitives'] as List)
            .single
        as Map;

Map _material(Map j, Map node) =>
    (j['materials'] as List)[_prim(j, node)['material'] as int] as Map;

bool _hidden(Map n) =>
    ((n['extensions'] as Map?)?['KHR_node_visibility'] as Map?)?['visible'] ==
    false;

int _count(Map j, Map node) =>
    ((j['accessors'] as List)[(_prim(j, node)['attributes'] as Map)['POSITION']
                as int]
            as Map)['count']
        as int;

void main() {
  final samples = [
    townStreetsSample,
    townEdgeSample,
    roadSample,
    interchangeSample,
  ];

  test('every street surface has its film in the file, shown when wet', () {
    for (final d in samples) {
      for (final wet in [0.0, 1.0]) {
        final j = glbJson(exportRoomGlb(d.copyWith(wet: wet)));
        final nodes = {for (final n in _nodes(j)) n['name']: n};
        final streets = [
          for (final n in _nodes(j))
            if (n['extras'] case {
              'street': final String _,
              'dry': final String _,
              'wet': final String _,
            })
              n,
        ];
        expect(streets, isNotEmpty, reason: d.name);
        final byName = {for (final s in streets) s['name']: s};
        final listed =
            (((j['extras'] as Map)['weather'] as Map)['shine'] as List)
                .cast<String>();
        // (A film for every street surface.)
        expect(listed.toSet(), {for (final s in streets) '${s['name']}_shine'});
        for (final name in listed) {
          final f = nodes[name];
          expect(f, isNotNull, reason: '${d.name} $name');
          final s = byName[(f!['extras'] as Map)['of']]!;
          expect(name, '${s['name']}_shine');
          final x = f['extras'] as Map;
          expect(x['wetShine'], isTrue);
          expect(x['of'], s['name']);
          expect(_hidden(f), wet == 0, reason: '${s['name']}');
          expect(x['visible'], wet == 0 ? false : isNull);
          // (The street's own surface, corner for corner: the very same
          // lists in the file, held once; only its colours its own. Set
          // just over it.)
          expect(_count(j, f), _count(j, s), reason: '${s['name']}');
          final fa = _prim(j, f)['attributes'] as Map,
              sa = _prim(j, s)['attributes'] as Map;
          for (final k in const ['POSITION', 'NORMAL', 'TEXCOORD_0']) {
            expect(fa[k], sa[k], reason: '${s['name']} $k');
          }
          expect(fa['COLOR_0'], isNot(sa['COLOR_0']));
          final st = (s['translation'] as List?) ?? const [0, 0, 0];
          final ft = f['translation'] as List;
          expect(ft[0], st[0]);
          expect(ft[1] as num, closeTo((st[1] as num) + wetShineLift, 1e-4));
          expect(ft[2], st[2]);
          expect(f['rotation'], s['rotation']);
          // (Its material: unlit, its colours added, most seen low.)
          final m = _material(j, f);
          expect(m['name'], wetShineMaterial);
          expect(m['alphaMode'], 'BLEND');
          expect(
            (m['extensions'] as Map).keys,
            contains('KHR_materials_unlit'),
          );
          final clear = (m['extras'] as Map)['clear'] as Map;
          expect(clear['glow'], isTrue);
          expect(clear['ground'], isTrue);
          expect(clear['cover'], wetShineClear.cover);
          expect(clear['edge'], wetShineClear.edge);
          expect(clear['cover'] as num, lessThan(0.5));
          expect(
            (clear['cover'] as num) + (clear['edge'] as num),
            greaterThan(1),
          );
          expect((m['extras'] as Map)['blend'], 'add');
        }
      }
    }
  });

  test('the film lies just over its street and throws the lights back, '
      'more at night', () {
    final d = townStreetsSample.copyWith(wet: 1);
    double mean(List<int> c) {
      var s = 0.0;
      for (var i = 0; i < c.length; i += 4) {
        s += c[i] + c[i + 1] + c[i + 2];
      }
      return s / (c.length ~/ 4) / 3 / 65535;
    }

    double most(List<int> c) {
      var m = 0;
      for (var i = 0; i < c.length; i += 4) {
        final v = c[i] > c[i + 1] ? c[i] : c[i + 1];
        if (v > m) m = v;
      }
      return m / 65535;
    }

    final seen = <DayTime, (double, double)>{};
    for (final t in [DayTime.day, DayTime.night]) {
      final glb = exportRoomGlb(withTimeOfDay(d, t));
      final j = glbJson(glb), bin = glbBin(glb);
      final nodes = {for (final n in _nodes(j)) n['name']: n};
      final road = nodes['street_ground_phAsphalt']!;
      final film = nodes['street_ground_phAsphalt_shine']!;
      expect(
        (_prim(j, film)['attributes'] as Map)['POSITION'],
        (_prim(j, road)['attributes'] as Map)['POSITION'],
      );
      expect((film['translation'] as List)[1], closeTo(wetShineLift, 1e-6));
      final cols = glbUshorts(
        j,
        bin,
        (_prim(j, film)['attributes'] as Map)['COLOR_0'] as int,
      );
      seen[t] = (mean(cols), most(cols));
    }
    final (dayMean, dayMost) = seen[DayTime.day]!;
    final (nightMean, nightMost) = seen[DayTime.night]!;
    // (By day: the sky, about even, the lamps off. At night: dark
    // between the lamps, bright under them, and never a white sheet.)
    expect(dayMean, greaterThan(0.005));
    expect(dayMost, lessThan(dayMean * 3 + 0.05));
    expect(nightMost, greaterThan(0.4));
    expect(nightMost, lessThan(0.95));
    expect(nightMost, greaterThan(nightMean * 2));
    expect(nightMost, greaterThan(dayMost * 1.5));
  });

  test('a streak takes its light\'s colour, and runs along the road', () {
    // A red-lit sign... a pink-lit arcade cabinet on the pavement.
    const base = RoomDesign(
      name: 'Wet',
      width: 200,
      depth: 200,
      floor: 'phGrass',
      outdoor: true,
    );
    var d = repairRoom(
      base.copyWith(
        terrain: () => RoomTerrain.flat(base),
        streets: [
          const RoomStreet(
            id: 's',
            points: [(0, 100), (199, 100)],
            walk: 3,
          ).withLanes(forward: 1, backward: 1, lane: 3.5),
        ],
      ),
    ).copyWith(wet: 1, sky: 0xFF141A30);
    final (lit, problem) = placeObject(
      d,
      'grArcade',
      100,
      112,
      2,
      state: roomObjectType('grArcade')!.tags.startState,
    );
    expect(problem, isNull);
    d = lit!;
    final glb = exportRoomGlb(d);
    final j = glbJson(glb), bin = glbBin(glb);
    final (ox, _, oz, _) = objectPlacement(d, d.objects.last);
    var best = 0, r = 0, g = 0, b = 0;
    // (The sky's share: the least any corner has.)
    var floor = 1 << 30;
    for (final film in _nodes(j)) {
      if ('${film['name']}' != 'street_ground_phAsphalt_shine') continue;
      final c = glbUshorts(
        j,
        bin,
        (_prim(j, film)['attributes'] as Map)['COLOR_0'] as int,
      );
      for (var i = 0; i < c.length; i += 4) {
        final v = c[i] + c[i + 1] + c[i + 2];
        if (v < floor) floor = v;
      }
    }
    var alongReach = 0.0, acrossReach = 0.0;
    for (final film in _nodes(j)) {
      if ((film['extras'] as Map?)?['wetShine'] != true) continue;
      if (film['mesh'] == null || '${film['name']}'.startsWith('puddle')) {
        continue;
      }
      final at = _prim(j, film)['attributes'] as Map;
      final pos = glbFloats(j, bin, at['POSITION'] as int);
      final cols = glbUshorts(j, bin, at['COLOR_0'] as int);
      for (var i = 0; i * 3 < pos.length; i++) {
        final sum = cols[i * 4] + cols[i * 4 + 1] + cols[i * 4 + 2];
        if (sum > best) {
          best = sum;
          r = cols[i * 4];
          g = cols[i * 4 + 1];
          b = cols[i * 4 + 2];
        }
        if (sum > floor * 1.5) {
          final dx = (pos[i * 3] - ox).abs(), dz = (pos[i * 3 + 2] - oz).abs();
          if (dx > alongReach) alongReach = dx;
          if (dz > acrossReach) acrossReach = dz;
        }
      }
    }
    expect(best, greaterThan(0));
    // (Pink: red and blue over green.)
    expect((r + b) / 2, greaterThan(g * 1.2));
    // (Drawn out along the road, which runs along x: twice as far as
    // its glow reaches any other way.)
    expect(alongReach, greaterThan(7));
    expect(acrossReach, lessThan(alongReach));
    // (With no light near: the sky alone, the same all over.)
    final bareGlb = exportRoomGlb(d.copyWith(objects: const []));
    final bare = glbJson(bareGlb);
    final film = _nodes(bare)
        .firstWhere((n) => n['name'] == 'street_ground_phAsphalt_shine');
    final c = glbUshorts(
      bare,
      glbBin(bareGlb),
      (_prim(bare, film)['attributes'] as Map)['COLOR_0'] as int,
    );
    for (var i = 0; i < c.length; i += 4) {
      expect([c[i], c[i + 1], c[i + 2]], [c[0], c[1], c[2]]);
    }
    expect(c[0] + c[1] + c[2], greaterThan(0));
    expect(c[0] + c[1] + c[2], lessThan(best));
  });

  test('dry and wet, day and night: the same meshes in every file', () {
    final d = townStreetsSample;
    List<(Object?, int)> shape(RoomDesign d) {
      final j = glbJson(exportRoomGlb(d));
      return [
        for (final n in _nodes(j))
          if (n['mesh'] != null && '${n['name']}'.endsWith('_shine'))
            (n['name'], _count(j, n)),
      ];
    }

    final dry = shape(d);
    expect(dry.length, greaterThan(15));
    expect(shape(d.copyWith(wet: 1)), dry);
    expect(shape(withTimeOfDay(d.copyWith(wet: 1), DayTime.night)), dry);
    expect(shape(withTimeOfDay(d, DayTime.dusk)), dry);
    // (And with every lamp switched off.)
    final off = d.copyWith(
      wet: 1,
      objects: [
        for (final o in d.objects)
          roomObjectType(o.type)?.tags.light != null ? o.withValue('off') : o,
      ],
    );
    expect(shape(off), dry);
  });

  test('a puddle is dark from above, with a mirror over it', () {
    for (final wet in [0.0, 1.0]) {
      final glb = exportRoomGlb(townStreetsSample.copyWith(wet: wet));
      final j = glbJson(glb), bin = glbBin(glb);
      final nodes = _nodes(j);
      final puddles = [
        for (final n in nodes)
          if ((n['extras'] as Map?)?['puddle'] != null) n,
      ];
      expect(puddles.length, greaterThan(10));
      for (final p in puddles) {
        final kids = [for (final i in p['children'] as List) nodes[i as int]];
        final m = kids.singleWhere((k) => k['name'] == '${p['name']}_shine');
        expect((m['extras'] as Map)['of'], p['name']);
        // (Inside its puddle: shown and hidden with it, no flag of its
        // own.)
        expect(_hidden(m), isFalse);
        expect(_hidden(p), wet == 0);
        expect(_material(j, m)['name'], wetShineMaterial);
        expect(_count(j, m), _count(j, p));
        // (The puddle's middle: darker than the colour it throws back;
        // its mirror's the brighter of the two.)
        final tint = int.parse(
          ((p['extras'] as Map)['tint'] as String).substring(1),
          radix: 16,
        );
        final tintSum = (tint >> 16 & 255) + (tint >> 8 & 255) + (tint & 255);
        double first(Map n) {
          final c = glbUshorts(
            j,
            bin,
            (_prim(j, n)['attributes'] as Map)['COLOR_0'] as int,
          );
          return (c[0] + c[1] + c[2]) / 3 / 65535;
        }

        expect(tintSum, greaterThan(0));
        expect(first(m), greaterThan(first(p)));
        final ya = glbFloats(
          j,
          bin,
          (_prim(j, p)['attributes'] as Map)['POSITION'] as int,
        );
        final yb = glbFloats(
          j,
          bin,
          (_prim(j, m)['attributes'] as Map)['POSITION'] as int,
        );
        expect(yb[1], closeTo(ya[1] + puddleShineLift, 1e-4));
      }
    }
  });

  test(
    'the Creator draws the film as the file says: added, never lit',
    () async {
      final view = await instantiateRoom(
        buildRoomModel(townStreetsSample.copyWith(wet: 1)),
      );
      var films = 0;
      void walk(n) {
        if ('${n.name}'.endsWith('_shine') && n.mesh != null) {
          films++;
          expect(n.material!.name, wetShineMaterial);
          expect(n.material!.clear!.glow, isTrue);
          expect(n.material!.clear!.ground, isTrue);
          expect(n.material!.lit, isFalse);
          expect(n.visible, isTrue);
        }
        for (final c in n.children) {
          walk(c);
        }
      }

      walk(view.root);
      expect(films, greaterThan(5));
      view.dispose();
      // (Under snow: no wet streets, no film.)
      final snowy = buildRoomModel(
        townStreetsSample.copyWith(wet: 1, snow: 0.7),
      );
      expect(
        snowy.root.all
            .where((p) => p.material == wetShineMaterial && p.visible)
            .where(
              (p) =>
                  p.extras['visible'] != false && !p.name.startsWith('puddle'),
            ),
        isEmpty,
      );
    },
  );
}
