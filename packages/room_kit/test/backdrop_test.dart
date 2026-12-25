// The far backdrop round an outdoor area (area_backdrop_build.dart):
// every outdoor sample has one, it is the same mesh at every time of
// day (only its colours change, so a game blends one time's file into
// the next), it lights up at night, and the exported file draws it
// without fog as the Room Creator does.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomPart _backdrop(RoomDesign d) =>
    buildRoomModel(d).root.all.firstWhere((p) => p.name == 'area_backdrop');

/// How bright colour [i] of [c] (ARGB) is, 0..3.
double _lum(List<int> c, int i) =>
    ((c[i] >> 16 & 255) + (c[i] >> 8 & 255) + (c[i] & 255)) / 255;

void main() {
  final outdoor = [
    for (final d in roomSamples)
      if (d.outdoor) d,
  ];

  test('every outdoor sample has a far backdrop', () {
    expect(outdoor.length, greaterThan(8));
    for (final d in outdoor) {
      expect(d.backdrop, isNot(AreaBackdrop.none), reason: d.name);
      expect(_backdrop(d).mesh!.triangleCount, greaterThan(100));
    }
  });

  test('the same mesh at every time of day; only its colours change', () {
    for (final d in outdoor) {
      final day = _backdrop(withTimeOfDay(d, DayTime.day)).mesh!;
      for (final t in DayTime.values) {
        final m = _backdrop(withTimeOfDay(d, t)).mesh!;
        expect(m.positions, day.positions, reason: '${d.name} ${t.name}');
        expect(m.indices, day.indices, reason: '${d.name} ${t.name}');
      }
      final night = _backdrop(withTimeOfDay(d, DayTime.night)).mesh!;
      expect(night.colors, isNot(day.colors), reason: d.name);
    }
  });

  test('far lights at night: unseen by day, the brightest things at '
      'night', () {
    for (final d in outdoor) {
      final day = _backdrop(withTimeOfDay(d, DayTime.day)).mesh!.colors!;
      final night = _backdrop(withTimeOfDay(d, DayTime.night)).mesh!.colors!;
      final n = night.length;
      var most = 0.0, sum = 0.0;
      for (var i = 0; i < n; i++) {
        final l = _lum(night, i);
        sum += l;
        if (l > most) most = l;
      }
      final mean = sum / n;
      // (Lit windows and hill lights stand well out of the dark.)
      var lit = 0, litByDay = 0.0;
      for (var i = 0; i < n; i++) {
        if (_lum(night, i) > mean * 1.5 && _lum(night, i) > 1.2) {
          lit++;
          litByDay += _lum(day, i);
        }
      }
      expect(lit, greaterThanOrEqualTo(8), reason: '${d.name}: $lit lit');
      // By day those same corners are no brighter than the rest.
      var daySum = 0.0;
      for (var i = 0; i < n; i++) {
        daySum += _lum(day, i);
      }
      expect(litByDay / lit, lessThan(daySum / n * 1.35), reason: d.name);
    }
  });

  // A hill's lights are far houses' windows: each big enough to be a
  // point of light in the PS1 look from anywhere in the area (a third
  // of a degree and more from its middle), and enough of them, in twos
  // and threes, that a view of the hills at night has some.
  test('hill lights are big enough to see, and there are enough', () {
    for (final d in outdoor) {
      if (d.backdrop != AreaBackdrop.hills &&
          d.backdrop != AreaBackdrop.woodedHills) {
        continue;
      }
      final m = _backdrop(withTimeOfDay(d, DayTime.night)).mesh!;
      final c = m.colors!, p = m.positions;
      var most = 0.0;
      for (var i = 0; i < c.length; i++) {
        if (_lum(c, i) > most) most = _lum(c, i);
      }
      // (Each light: four lit corners of its own, made together.)
      final lights = <(double, double, double)>[];
      for (var v = 0; v + 3 < c.length; v++) {
        if ([0, 1, 2, 3].any((k) => _lum(c, v + k) < most * 0.9)) continue;
        var a0 = 9.0, a1 = -9.0, e0 = 9.0, e1 = -9.0;
        for (var k = 0; k < 4; k++) {
          final x = p[(v + k) * 3],
              y = p[(v + k) * 3 + 1],
              z = p[(v + k) * 3 + 2];
          final a = math.atan2(z, x),
              e = math.atan2(y, math.sqrt(x * x + z * z));
          a0 = math.min(a0, a);
          a1 = math.max(a1, a);
          e0 = math.min(e0, e);
          e1 = math.max(e1, e);
        }
        lights.add(((a0 + a1) / 2, a1 - a0, e1 - e0));
        v += 3;
      }
      const deg = math.pi / 180;
      expect(lights.length, greaterThanOrEqualTo(24), reason: d.name);
      for (final (_, wide, tall) in lights) {
        expect(wide, greaterThan(0.36 * deg), reason: d.name);
        expect(tall, greaterThan(0.3 * deg), reason: d.name);
        // (Still a point of light: not a lit wall.)
        expect(wide, lessThan(0.8 * deg), reason: d.name);
        expect(tall, lessThan(0.8 * deg), reason: d.name);
      }
      // Every quarter of the way round has some.
      for (var q = 0; q < 4; q++) {
        final lo = -math.pi + q * math.pi / 2;
        expect(
          lights.where((l) => l.$1 >= lo && l.$1 < lo + math.pi / 2).length,
          greaterThanOrEqualTo(3),
          reason: '${d.name}, quarter $q',
        );
      }
    }
  });

  // A skyline is a far city: from the area's middle its tallest towers
  // stand a hand's width over the horizon, not over the streets (they
  // were real towers' size a block away: a third of the way up the
  // sky). Its lit windows are still points of light in the PS1 look.
  test('a skyline stands as a far city does', () {
    const deg = math.pi / 180;
    var seen = 0;
    for (final d in outdoor) {
      if (d.backdrop != AreaBackdrop.skyline) continue;
      seen++;
      final m = _backdrop(withTimeOfDay(d, DayTime.night)).mesh!;
      final c = m.colors!, p = m.positions;
      var top = 0.0, most = 0.0;
      for (var v = 0; v < c.length; v++) {
        final x = p[v * 3], y = p[v * 3 + 1], z = p[v * 3 + 2];
        top = math.max(top, math.atan2(y, math.sqrt(x * x + z * z)));
        most = math.max(most, _lum(c, v));
      }
      expect(top, lessThan(18 * deg), reason: d.name);
      expect(top, greaterThan(10 * deg), reason: d.name);
      var windows = 0;
      for (var v = 0; v + 3 < c.length; v++) {
        if ([0, 1, 2, 3].any((k) => _lum(c, v + k) < most * 0.9)) continue;
        var a0 = 9.0, a1 = -9.0, e0 = 9.0, e1 = -9.0;
        for (var k = 0; k < 4; k++) {
          final x = p[(v + k) * 3],
              y = p[(v + k) * 3 + 1],
              z = p[(v + k) * 3 + 2];
          final a = math.atan2(z, x),
              e = math.atan2(y, math.sqrt(x * x + z * z));
          a0 = math.min(a0, a);
          a1 = math.max(a1, a);
          e0 = math.min(e0, e);
          e1 = math.max(e1, e);
        }
        if (a1 - a0 > math.pi) continue; // (across the turn's seam)
        windows++;
        expect(a1 - a0, greaterThan(0.25 * deg), reason: d.name);
        expect(e1 - e0, greaterThan(0.25 * deg), reason: d.name);
        v += 3;
      }
      expect(windows, greaterThan(200), reason: d.name);
    }
    expect(seen, greaterThanOrEqualTo(2));
  });

  // Smooth hills are shaded smoothly: where two stretches of a ridge
  // meet, both have the corner's one colour (each stretch had its own,
  // lit or shaded as it rose or fell: a stripe a stretch, with a seam
  // at every corner).
  test('smooth hills have no seams between their stretches', () {
    var seen = 0;
    for (final d in outdoor) {
      if (d.backdrop != AreaBackdrop.hills) continue;
      seen++;
      for (final t in [DayTime.day, DayTime.night]) {
        final m = _backdrop(withTimeOfDay(d, t)).mesh!;
        final c = m.colors!, p = m.positions;
        final at = <String, int>{};
        var seams = 0, shades = <int>{};
        for (var v = 0; v < c.length; v++) {
          final key = '${p[v * 3]},${p[v * 3 + 1]},${p[v * 3 + 2]}';
          final was = at[key];
          if (was != null && was != c[v]) seams++;
          at[key] = c[v];
          shades.add(c[v]);
        }
        expect(seams, 0, reason: '${d.name}, ${t.name}');
        // (Still land with a shape: many shades along it, not one.)
        expect(shades.length, greaterThan(30), reason: d.name);
      }
    }
    expect(seen, greaterThanOrEqualTo(3));
  });

  // Far peaks stand as high over the horizon from the middle of a small
  // area as of a big one (set in metres, they stood over the 35 m snowy
  // town like a wall: 42 degrees up); and under snow the land past the
  // area's edge is white as the area is, not the grass under it.
  test('far peaks keep their height in the sky; snow whitens the skirt', () {
    const deg = math.pi / 180;
    final tops = <String, double>{};
    for (final d in outdoor) {
      if (d.backdrop != AreaBackdrop.mountains) continue;
      final m = _backdrop(withTimeOfDay(d, DayTime.day)).mesh!;
      final p = m.positions;
      var top = 0.0;
      for (var v = 0; v * 3 < p.length; v++) {
        final x = p[v * 3], y = p[v * 3 + 1], z = p[v * 3 + 2];
        top = math.max(top, math.atan2(y, math.sqrt(x * x + z * z)));
      }
      tops[d.name] = top;
    }
    expect(tops.length, greaterThanOrEqualTo(2));
    final forest = tops[forestSample.name]!;
    for (final e in tops.entries) {
      expect(e.value, closeTo(forest, 3 * deg), reason: e.key);
    }

    // (The skirt's first corners: at the area's edge.)
    final snow = _backdrop(withTimeOfDay(snowTownSample, DayTime.day)).mesh!;
    final c = snow.colors![0];
    final r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255;
    expect(math.min(r, math.min(g, b)), greaterThan(150), reason: 'white');
    expect((r - g).abs() + (g - b).abs(), lessThan(60), reason: 'not green');
  });

  test('the file draws the backdrop without fog', () {
    final j = glbJson(exportRoomGlb(roadSample));
    final mats = (j['materials']! as List).cast<Map>();
    final b = mats.firstWhere((m) => m['name'] == 'backdrop');
    expect((b['extras'] as Map)['fogged'], false);
  });
}
