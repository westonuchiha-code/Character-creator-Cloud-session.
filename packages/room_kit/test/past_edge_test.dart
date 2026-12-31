// The ground past an outdoor area's edge (area_backdrop_build.dart): the
// area's own ground carried on, in the same light, into the distance; in
// the exported file and the world's files too.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _area(
  AreaBackdrop b, {
  String floor = 'phGrass',
  double snow = 0,
  RoomStyle style = RoomStyle.normal,
}) => RoomDesign(
  name: 'Edge',
  width: 100,
  depth: 80,
  floor: floor,
  outdoor: true,
  snow: snow,
  style: style,
  backdrop: b,
);

const _names = [
  'area_backdrop_ground',
  'area_backdrop_ground_1',
  'area_backdrop_ground_2',
];

void main() {
  for (final b in AreaBackdrop.values) {
    if (b == AreaBackdrop.none || b == AreaBackdrop.harbour) continue;
    for (final (floor, snow) in [
      ('phGrass', 0.0),
      ('phSand', 0.0),
      ('phPavement', 0.0),
      ('phGrass', 0.8),
    ]) {
      test('${b.name}, $floor${snow > 0 ? ', snow' : ''}: the same picture, '
          'laid as the area lays it, facing up', () {
        final m = buildRoomModel(_area(b, floor: floor, snow: snow));
        final (finish, px) = m.textures['floor']!;
        expect(m.textures['backdrop:ground']!.$2, px);
        for (final n in _names) {
          final p = m.root.all.firstWhere((p) => p.name == n).mesh!;
          for (var v = 0; v < p.vertexCount; v++) {
            expect(
              p.uvs![v * 2] * finish.metres,
              closeTo(p.positions[v * 3], 1e-3),
            );
            expect(
              p.uvs![v * 2 + 1] * finish.metres,
              closeTo(p.positions[v * 3 + 2], 1e-3),
            );
          }
          final q = p.positions, ix = p.indices;
          for (var t = 0; t < ix.length; t += 3) {
            final a = ix[t] * 3, c = ix[t + 1] * 3, e = ix[t + 2] * 3;
            final up =
                (q[c + 2] - q[a + 2]) * (q[e] - q[a]) -
                (q[c] - q[a]) * (q[e + 2] - q[a + 2]);
            expect(up, greaterThan(0));
          }
        }
      });
    }
  }

  test('it starts at the area\'s edge, corners and all, and has no gaps', () {
    final d = _area(AreaBackdrop.hills);
    final root = buildRoomModel(d).root;
    final hw = d.widthM / 2, hd = d.depthM / 2;
    // (Its area: the ring's, whole, up to the plain far ground.)
    double size(Mesh m) {
      var sum = 0.0;
      for (var t = 0; t < m.indices.length; t += 3) {
        Vector3 v(int k) {
          final i = m.indices[t + k] * 3;
          return Vector3(m.positions[i], 0, m.positions[i + 2]);
        }

        sum += (v(1) - v(0)).cross(v(2) - v(0)).length / 2;
      }
      return sum;
    }

    var ground = 0.0, reach = 0.0;
    final corners = <(double, double)>{};
    for (final n in _names) {
      final m = root.all.firstWhere((p) => p.name == n).mesh!;
      ground += size(m);
      for (var v = 0; v < m.vertexCount; v++) {
        final x = m.positions[v * 3], z = m.positions[v * 3 + 2];
        expect(
          math.max(x.abs() / hw, z.abs() / hd),
          greaterThan(1 - 1e-6),
          reason: '$x, $z',
        );
        if ((x.abs() - hw).abs() < 1e-3 && (z.abs() - hd).abs() < 1e-3) {
          corners.add((x.sign, z.sign));
        }
        reach = math.max(reach, math.sqrt(x * x + z * z));
      }
    }
    expect(corners.length, 4);
    expect(reach, greaterThan(hw + 70));
    // (72 m past the edge along every line out from the middle.)
    var want = 0.0;
    const n = 20000;
    for (var i = 0; i < n; i++) {
      final a = (i + 0.5) / n * 2 * math.pi;
      final e = math.min(hw / math.cos(a).abs(), hd / math.sin(a).abs());
      want += ((e + 72) * (e + 72) - e * e) / 2 * (2 * math.pi / n);
    }
    expect(ground, closeTo(want, want * 0.005));
  });

  test('its pictures are the same at every time of day', () {
    final d = _area(AreaBackdrop.hills);
    final day = buildRoomModel(withTimeOfDay(d, DayTime.day));
    for (final t in DayTime.values) {
      final m = buildRoomModel(withTimeOfDay(d, t));
      for (final n in ['ground', 'ground_1', 'ground_2']) {
        expect(m.textures['backdrop:$n']!.$2, day.textures['backdrop:$n']!.$2);
      }
    }
  });

  test('beside the area it is as light as the area, each time, each look', () {
    for (final style in RoomStyle.values) {
      for (final t in DayTime.values) {
        final d = withTimeOfDay(
          _area(AreaBackdrop.woodedHills, style: style),
          t,
        );
        final (ambient, sun) = outdoorLight(d);
        final up = -roomSunDirection.normalized().y;
        final c = buildRoomModel(d).root.all
            .firstWhere((p) => p.name == _names.first)
            .mesh!
            .colors!;
        for (final sh in [16, 8, 0]) {
          final lit = math.min(
            255,
            (ambient >> sh & 255) + (sun >> sh & 255) * up,
          );
          expect(c.first >> sh & 255, closeTo(lit, 1.5), reason: t.name);
        }
      }
    }
  });

  test('in the exported file: its nodes, drawn as they are, the first '
      'sharing the floor\'s picture', () {
    final j = glbJson(exportRoomGlb(_area(AreaBackdrop.hills)));
    final nodes = (j['nodes']! as List).cast<Map>();
    final mats = (j['materials']! as List).cast<Map>();
    int picture(String material) =>
        ((mats.firstWhere((m) => m['name'] == material)['pbrMetallicRoughness']
                    as Map)['baseColorTexture']
                as Map)['index']
            as int;
    for (final n in _names) {
      final x = nodes.firstWhere((e) => e['name'] == n)['extras'] as Map;
      expect(x['layer'], -3);
      expect(x['sortGroup'], roomBackdropSortGroup);
      expect(x['ground'], 'phGrass');
    }
    expect(picture('backdrop:ground'), picture('floor'));
    expect(picture('backdrop:ground_1'), isNot(picture('floor')));
    final far = mats.firstWhere((m) => m['name'] == 'backdrop:ground');
    expect((far['extras'] as Map)['fogged'], isFalse);
  });

  test('a harbour keeps its water', () {
    final names = {
      for (final p in buildRoomModel(_area(AreaBackdrop.harbour)).root.all)
        p.name,
    };
    expect(names.intersection(_names.toSet()), isEmpty);
  });
}
