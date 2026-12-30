// What is in the sky outdoors (master list 10j9; sky_build.dart): clouds,
// the sun, the moon and stars on a dome (`area_sky`), in the model and
// the file at every time of day with the same meshes, their colours and
// the sun's and the moon's places each time's own; never indoors, and no
// part of the place's size.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart'
    show Node, Quaternion, Vector3, loadGltf;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbFloats, glbUshorts;

const _parts = ['sky_stars', 'sky_sun', 'sky_moon', 'sky_clouds'];

Map<Object?, Map> _byName(Map j) => {
  for (final n in (j['nodes']! as List).cast<Map>()) n['name']: n,
};

Map _prim(Map j, Map node) =>
    (((j['meshes'] as List)[node['mesh'] as int] as Map)['primitives'] as List)
            .single
        as Map;

Map _material(Map j, Map node) =>
    (j['materials'] as List)[_prim(j, node)['material'] as int] as Map;

List<double> _positions(Map j, dynamic bin, Map node) =>
    glbFloats(j, bin, (_prim(j, node)['attributes'] as Map)['POSITION'] as int);

List<int> _colours(Map j, dynamic bin, Map node) =>
    glbUshorts(j, bin, (_prim(j, node)['attributes'] as Map)['COLOR_0'] as int);

/// The mean of a node's colours (0..1; red, green, blue).
(double, double, double) _mean(List<int> c) {
  var r = 0.0, g = 0.0, b = 0.0;
  for (var i = 0; i + 3 < c.length; i += 4) {
    r += c[i];
    g += c[i + 1];
    b += c[i + 2];
  }
  final n = c.length / 4 * 65535;
  return (r / n, g / n, b / n);
}

void main() {
  final areas = [
    townEdgeSample,
    townStreetsSample,
    roadSample,
    interchangeSample,
    trackSample,
    forestSample,
    industrialSample,
    meadowHollowSample,
    yardSample,
    // (A room with no ceiling.)
    castleYardSample,
  ];

  test('every outdoor area and yard has its sky in the file: clouds, sun, moon and '
      'stars under area_sky; none indoors', () {
    for (final d in areas) {
      expect(d.hasSky, isTrue, reason: d.name);
      final j = glbJson(exportRoomGlb(d));
      final nodes = (j['nodes']! as List).cast<Map>();
      final byName = _byName(j);
      final sky = byName[skyNode];
      expect(sky, isNotNull, reason: d.name);
      expect(
        (sky!['children'] as List).map((i) => nodes[i as int]['name']),
        _parts,
      );
      final x = sky['extras'] as Map;
      expect(x['area'], 'sky');
      expect(x['follow'], 'camera');
      expect(x['radius'], closeTo(skyRadius(d), 1e-3));
      for (final p in _parts) {
        final n = byName[p]!;
        expect(n['mesh'], isNotNull, reason: '${d.name} $p');
        expect((n['extras'] as Map)['sky'], p.substring(4));
        // (Shown: a game hides what its weather does not want.)
        expect((n['extras'] as Map)['visible'], isNull);
        final m = _material(j, n);
        expect((m['extensions'] as Map).keys, contains('KHR_materials_unlit'));
        expect(m['doubleSided'], isTrue);
        final mx = m['extras'] as Map;
        expect(mx['fogged'], isFalse, reason: p);
        if (p == 'sky_clouds') {
          expect(m['name'], skyMaterial);
          expect(m['alphaMode'], isNull);
        } else {
          // (Added over the sky: black adds nothing.)
          expect(m['name'], skyGlowMaterial);
          expect(m['alphaMode'], 'BLEND');
          expect(mx['blend'], 'add');
          expect(mx['clear'], {
            'tint': 0,
            'cover': 1,
            'edge': 0,
            'shine': 0,
            'glow': true,
          });
        }
      }
      // (The file's own word of it, each time's look with it.)
      final say = (j['extras'] as Map)['skyThings'] as Map;
      expect(say['node'], skyNode);
      expect(say['parts'], _parts);
      expect((say['times'] as Map).keys, [
        for (final t in DayTime.values) t.name,
      ]);
    }
    for (final s in roomSamples) {
      if (s.hasSky) continue;
      final j = glbJson(exportRoomGlb(s));
      expect(_byName(j)[skyNode], isNull, reason: s.name);
      expect((j['extras'] as Map)['skyThings'], isNull);
      expect(
        buildRoomModel(s).root.all.where(
          (p) => p.material == skyMaterial || p.material == skyGlowMaterial,
        ),
        isEmpty,
      );
    }
  });

  test('the same meshes at every time of day: only the colours, and where '
      'the sun and the moon stand', () {
    final d = townEdgeSample;
    final files = {
      for (final t in DayTime.values) t: exportRoomGlb(withTimeOfDay(d, t)),
    };
    final day = glbJson(files[DayTime.day]!);
    final dayBin = glbBin(files[DayTime.day]!);
    for (final t in DayTime.values) {
      final j = glbJson(files[t]!), bin = glbBin(files[t]!);
      final look = SkyLook.at(t);
      for (final p in _parts) {
        final a = _byName(day)[p]!, b = _byName(j)[p]!;
        expect(
          _positions(j, bin, b),
          _positions(day, dayBin, a),
          reason: '${t.name} $p',
        );
      }
      // The stars: black by day (there, unseen), bright at night.
      final (sr, sg, sb) = _mean(_colours(j, bin, _byName(j)['sky_stars']!));
      if (t == DayTime.day) {
        expect(sr + sg + sb, 0);
      } else {
        expect(sr + sg + sb, greaterThan(0));
      }
      expect(
        ((_byName(j)['sky_stars']!['extras'] as Map)['strength']),
        look.stars,
      );
      // The sun and the moon: turned to their places.
      for (final (name, turn, height) in [
        ('sky_sun', look.sunTurn, look.sunHeight),
        ('sky_moon', look.moonTurn, look.moonHeight),
      ]) {
        final n = _byName(j)[name]!;
        final r = (n['rotation'] as List?)?.cast<num>() ?? const [0, 0, 0, 1];
        final q = Quaternion(
          r[0].toDouble(),
          r[1].toDouble(),
          r[2].toDouble(),
          r[3].toDouble(),
        );
        final toward = q.asRotationMatrix().transformed(Vector3(0, 0, -1));
        final want = skyDirection(turn, height);
        expect(
          (toward - want).length,
          // (The file's turns to four places.)
          lessThan(5e-4),
          reason: '${t.name} $name',
        );
        expect((n['extras'] as Map)['turn'], turn);
        expect((n['extras'] as Map)['height'], height);
      }
      // (What the file says of this time is what is in it.)
      final say = (j['extras'] as Map)['skyThings'] as Map;
      expect(say['now'], look.toJson());
      expect((say['times'] as Map)[t.name], look.toJson());
    }
    // Night: stars and a moon, no sun; day: a sun, no moon.
    double lum(DayTime t, String p) {
      final j = glbJson(files[t]!);
      final (r, g, b) = _mean(_colours(j, glbBin(files[t]!), _byName(j)[p]!));
      return r + g + b;
    }

    expect(lum(DayTime.night, 'sky_sun'), 0);
    expect(lum(DayTime.day, 'sky_moon'), 0);
    expect(lum(DayTime.night, 'sky_moon'), greaterThan(0.3));
    expect(lum(DayTime.day, 'sky_sun'), greaterThan(0.5));
    expect(
      lum(DayTime.night, 'sky_stars'),
      greaterThan(lum(DayTime.dusk, 'sky_stars') * 3),
    );
    // The clouds: pale by day, dark at night, warm at dusk.
    final (dr, dg, db) = () {
      final j = glbJson(files[DayTime.dusk]!);
      return _mean(
        _colours(j, glbBin(files[DayTime.dusk]!), _byName(j)['sky_clouds']!),
      );
    }();
    expect(dr, greaterThan(db));
    expect(dg, lessThan(dr));
    expect(
      lum(DayTime.day, 'sky_clouds'),
      greaterThan(lum(DayTime.night, 'sky_clouds') * 3),
    );
  });

  test('the sun stands where the sky glows at dawn and dusk', () {
    for (final t in [DayTime.dawn, DayTime.dusk]) {
      final look = SkyLook.at(t);
      expect(
        (skyDirection(look.sunTurn, look.sunHeight) - t.fade.glowDirection)
            .length,
        lessThan(1e-9),
      );
    }
    // (By day: where the light comes from.)
    final day = SkyLook.at(DayTime.day);
    final sun = -roomSunDirection.normalized();
    expect(
      (skyDirection(day.sunTurn, day.sunHeight) - sun).length,
      lessThan(0.03),
    );
  });

  test('the clouds stand over the horizon on the dome, paler on top than '
      'under; the stars clear of the haze', () {
    for (final d in [townEdgeSample, forestSample]) {
      final m = buildRoomModel(d);
      final r = skyRadius(d);
      final clouds = m.root.all.firstWhere((p) => p.name == 'sky_clouds');
      final pos = clouds.mesh!.positions, cols = clouds.mesh!.colors!;
      expect(clouds.mesh!.indices.length ~/ 3, inInclusiveRange(200, 3000));
      int lum(int c) => (c >> 16 & 255) + (c >> 8 & 255) + (c & 255);
      for (var i = 0; i < cols.length; i += 3) {
        // (A column of a cloud: its foot, its middle, its top.)
        final y0 = pos[i * 3 + 1], y2 = pos[(i + 2) * 3 + 1];
        expect(y0, greaterThan(r * math.sin(4 * math.pi / 180)));
        expect(y2, greaterThanOrEqualTo(y0 - 1e-3));
        expect(lum(cols[i + 2]), greaterThanOrEqualTo(lum(cols[i])));
        final len = Vector3(pos[i * 3], y0, pos[i * 3 + 2]).length;
        expect(len, inInclusiveRange(r * 0.89, r * 1.001));
      }
      final stars = m.root.all.firstWhere((p) => p.name == 'sky_stars');
      final sp = stars.mesh!.positions;
      for (var i = 1; i < sp.length; i += 3) {
        expect(sp[i], greaterThan(r * math.sin(4 * math.pi / 180)));
      }
      // (A sky of its own over each area, the same every time it is
      // built.)
      final again = buildRoomModel(d).root.all
          .firstWhere((p) => p.name == 'sky_clouds');
      expect(again.mesh!.positions, pos);
    }
    final a = buildRoomModel(townEdgeSample).root.all
        .firstWhere((p) => p.name == 'sky_clouds');
    final b = buildRoomModel(roadSample).root.all
        .firstWhere((p) => p.name == 'sky_clouds');
    expect(a.mesh!.vertexCount == b.mesh!.vertexCount, isFalse);
  });

  test('the sky is light: a couple of thousand triangles, none without '
      'area', () {
    for (final d in [townEdgeSample, roadSample, yardSample]) {
      var tris = 0;
      for (final p in buildRoomModel(d).root.all) {
        if (p.material != skyMaterial && p.material != skyGlowMaterial) {
          continue;
        }
        final m = p.mesh!;
        tris += m.triangleCount;
        final pos = m.positions, ix = m.indices;
        for (var t = 0; t + 2 < ix.length; t += 3) {
          Vector3 v(int k) =>
              Vector3(pos[ix[k] * 3], pos[ix[k] * 3 + 1], pos[ix[k] * 3 + 2]);
          final area = (v(t + 1) - v(t)).cross(v(t + 2) - v(t)).length / 2;
          expect(area, greaterThan(1e-6), reason: '${d.name} ${p.name}');
        }
      }
      expect(tris, inInclusiveRange(600, 2200), reason: d.name);
    }
  });

  test('the sky is no part of the place\'s size, and takes no snow', () {
    // (Without its far hills, which a file does count in its size: the
    // sky alone is in question here.)
    final d = townEdgeSample.copyWith(backdrop: AreaBackdrop.none);
    final x = glbJson(exportRoomGlb(d))['extras'] as Map;
    final size = (x['size'] as List).cast<num>();
    expect(size[0], lessThan(d.widthM + 40));
    expect(size[1], lessThan(60));
    expect(size[2], lessThan(d.depthM + 40));
    final snowy = buildRoomModel(d.copyWith(snow: 0.7));
    final plain = buildRoomModel(d);
    for (final p in _parts) {
      expect(
        snowy.root.all.firstWhere((n) => n.name == p).mesh!.vertexCount,
        plain.root.all.firstWhere((n) => n.name == p).mesh!.vertexCount,
      );
    }
  });

  test('a sky set by hand: day\'s things under a pale one, night\'s under '
      'a dark one', () {
    final d = townEdgeSample.copyWith(time: () => null);
    expect(SkyLook.of(d).stars, 0);
    final dark = d.copyWith(sky: 0xFF10142C, skyFade: () => null);
    final look = SkyLook.of(dark);
    expect(look.stars, greaterThan(0.8));
    expect(look.sun & 0xFFFFFF, lessThan(0x202020));
    expect(look.moon & 0xFF, greaterThan(0x90));
  });

  test('the file loaded back, and the Creator: the sky unfogged, kept '
      'round the camera inside how far the view draws', () async {
    final d = townEdgeSample;
    final root = await loadGltf(exportRoomGlb(withTimeOfDay(d, DayTime.night)));
    var seen = 0;
    void under(Node n, String part) {
      final parts = n.parts;
      for (final m in [
        if (n.mesh != null && parts == null) n.material,
        if (parts != null)
          for (final p in parts) p.$3,
      ]) {
        seen++;
        expect(m!.fogged, isFalse, reason: part);
        expect(m.lit, isFalse);
        expect(m.clear?.glow ?? false, part != 'sky_clouds');
      }
      for (final c in n.children) {
        under(c, part);
      }
    }

    void walk(Node n) {
      if (_parts.contains(n.name)) {
        expect(n.layer, -4);
        under(n, n.name);
      } else {
        n.children.forEach(walk);
      }
    }

    walk(root);
    expect(seen, 4);

    final view = await instantiateRoom(buildRoomModel(d));
    Node? sky;
    void find(Node n) {
      if (n.name == skyNode) sky = n;
      n.children.forEach(find);
    }

    find(view.root);
    expect(sky, isNotNull);
    for (final c in sky!.children) {
      expect(c.material!.fogged, isFalse);
      expect(c.material!.lit, isFalse);
    }
    final eye = Vector3(12, 3, -7);
    view.skyAt(eye, 120);
    expect(sky!.position, eye);
    expect(sky!.scale.x * skyRadius(d), closeTo(120 * skyDomeFar, 1e-6));
    view.dispose();
  });
}
