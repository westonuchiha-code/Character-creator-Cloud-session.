// The far backdrop round an outdoor area (area_backdrop_build.dart):
// every outdoor sample has one, it is the same mesh at every time of
// day (only its colours change, so a game blends one time's file into
// the next), it lights up at night, and the exported file draws it
// without fog as the Room Creator does. And the mountains' far peaks,
// read back from the exported file: shaped mountains (no two faces
// meeting along an upright line, whole with no holes or doubled faces)
// with snow down to a ragged line, lower under snow.
// (The checks on every ready-made area - one mesh at every time of day,
// lights at night - are in backdrop_samples_1_test.dart to _4: each
// builds every fourth area whole at every time of day, so no one file
// takes minutes on end.)
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomPart _backdrop(RoomDesign d) =>
    buildRoomModel(d).root.all.firstWhere((p) => p.name == 'area_backdrop');

/// How bright colour [i] of [c] (ARGB) is, 0..3.
double _lum(List<int> c, int i) =>
    ((c[i] >> 16 & 255) + (c[i] >> 8 & 255) + (c[i] & 255)) / 255;

/// A plain area with the mountains round it.
RoomDesign _range({double snow = 0, int size = 80}) => RoomDesign(
  name: 'Range',
  width: size,
  depth: size,
  floor: 'grass',
  outdoor: true,
  snow: snow,
  backdrop: AreaBackdrop.mountains,
);

/// The far peaks of [d]'s backdrop as its exported file has them: each
/// triangle's corners (angle round, height, colour), the seam at the
/// back of the ring opened so no triangle spans it; angles as metres
/// round the ring, and how long the ring is.
Future<(List<List<(double, double, int)>>, double)> _peaks(RoomDesign d) async {
  final root = (await loadGltfModel(exportRoomGlb(d))).node;
  Mesh? mesh;
  void find(Node n, bool inside) {
    // (Not the area's own ground carried on under it.)
    if (n.name.startsWith('area_backdrop_ground')) return;
    final here = inside || n.name == 'area_backdrop';
    if (here && n.mesh != null) mesh = n.mesh;
    for (final c in n.children) {
      find(c, here);
    }
  }

  find(root, false);
  final m = mesh!, p = m.positions, c = m.colors!;
  double radius(int v) =>
      math.sqrt(p[v * 3] * p[v * 3] + p[v * 3 + 2] * p[v * 3 + 2]);
  // (The farthest things standing: not the flat skirt.)
  var far = 0.0;
  final standing = <int>[];
  for (var t = 0; t < m.triangleCount; t++) {
    final i = m.indices[t * 3],
        j = m.indices[t * 3 + 1],
        k = m.indices[t * 3 + 2];
    if (p[i * 3 + 1] == p[j * 3 + 1] && p[j * 3 + 1] == p[k * 3 + 1]) continue;
    standing.add(t);
    far = math.max(far, radius(i));
  }
  final out = <List<(double, double, int)>>[];
  for (final t in standing) {
    final vs = [for (var k = 0; k < 3; k++) m.indices[t * 3 + k]];
    if (vs.any((v) => (radius(v) - far).abs() > 0.5)) continue;
    var as = [for (final v in vs) math.atan2(p[v * 3 + 2], p[v * 3])];
    if (as.reduce(math.max) - as.reduce(math.min) > math.pi) {
      as = [for (final a in as) a < 0 ? a + 2 * math.pi : a];
    }
    out.add([
      for (var k = 0; k < 3; k++) (as[k] * far, p[vs[k] * 3 + 1], c[vs[k]]),
    ]);
  }
  return (out, 2 * math.pi * far);
}

/// The triangles of [peaks] that are snow: the light half of its
/// colours.
List<List<(double, double, int)>> _snow(
  List<List<(double, double, int)>> peaks,
) {
  double lum(int c) => ((c >> 16 & 255) + (c >> 8 & 255) + (c & 255)) / 3;
  var lo = 255.0, hi = 0.0;
  for (final t in peaks) {
    for (final v in t) {
      lo = math.min(lo, lum(v.$3));
      hi = math.max(hi, lum(v.$3));
    }
  }
  return [
    for (final t in peaks)
      if (t.every((v) => lum(v.$3) > (lo + hi) / 2)) t,
  ];
}

void main() {
  test('far peaks: mountains with slanted faces, whole, in the exported '
      'file', () async {
    for (final size in [80, 400]) {
      final (peaks, round) = await _peaks(_range(size: size));
      expect(peaks.length, greaterThan(100), reason: '$size');
      // No two faces of rock meet along an upright line: no long edge
      // with a different colour each side of it within a degree of
      // straight up (a wall of slabs was all such edges).
      final snow = _snow(peaks).toSet();
      final sides = <String, List<(int, int)>>{};
      var top = 0.0, base = double.infinity;
      for (final t in peaks) {
        for (var k = 0; k < 3; k++) {
          top = math.max(top, t[k].$2);
          base = math.min(base, t[k].$2);
          if (snow.contains(t)) continue;
          var a = t[k], b = t[(k + 1) % 3];
          if (a.$1 > b.$1 || a.$1 == b.$1 && a.$2 > b.$2) (a, b) = (b, a);
          final dy = (a.$2 - b.$2).abs(), dx = (a.$1 - b.$1).abs();
          if (dy < 6 || dx > dy * 0.0175) continue;
          String at((double, double, int) v) =>
              '${(v.$1 * 50).round()},${(v.$2 * 50).round()}';
          (sides['${at(a)} ${at(b)}'] ??= []).add((a.$3, b.$3));
        }
      }
      final upright = sides.values
          .where((s) => s.length > 1 && s.any((c) => c != s.first))
          .length;
      expect(upright, 0, reason: '$size');
      // (As tall for its distance round any area: the heights are set
      // for a 50 m area's ring and grow with the ring, so the range
      // stands as high in the sky everywhere.)
      final sz = round / (2 * math.pi) / (50 * math.sqrt2 + 80);
      expect((top - base) / sz, inInclusiveRange(60, 120), reason: '$size');
      // Whole: up every line through the range, one face at each height
      // from the foot to the skyline and none above (no holes, no two
      // faces over each other).
      const cols = 900;
      final rows = (top - base).ceil() * 2;
      final count = List<int>.filled(cols * rows, 0);
      for (final t in peaks) {
        final (x0, y0, _) = t[0];
        final (x1, y1, _) = t[1];
        final (x2, y2, _) = t[2];
        final area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0);
        if (area.abs() < 1e-9) continue;
        for (final turn in [-round, 0.0, round]) {
          for (var cx = 0; cx < cols; cx++) {
            final x = -round / 2 + (cx + 0.37) * round / cols - turn;
            if (x < math.min(x0, math.min(x1, x2)) ||
                x > math.max(x0, math.max(x1, x2))) {
              continue;
            }
            for (var cy = 0; cy < rows; cy++) {
              final y = base + (cy + 0.41) * 0.5;
              final b1 = ((x - x0) * (y2 - y0) - (x2 - x0) * (y - y0)) / area;
              final b2 = ((x1 - x0) * (y - y0) - (x - x0) * (y1 - y0)) / area;
              if (b1 >= 0 && b2 >= 0 && b1 + b2 <= 1) count[cy * cols + cx]++;
            }
          }
        }
      }
      var doubled = 0, holes = 0, empty = 0;
      for (var cx = 0; cx < cols; cx++) {
        var ended = false;
        if (count[cx] == 0) empty++;
        for (var cy = 0; cy < rows; cy++) {
          final n = count[cy * cols + cx];
          if (n > 1) doubled++;
          if (n == 0) ended = true;
          if (n > 0 && ended) holes++;
        }
      }
      expect(doubled, 0, reason: '$size: faces over each other');
      expect(holes, 0, reason: '$size: holes');
      expect(empty, 0, reason: '$size: gaps in the range');
    }
  });

  test('far peaks: snow down to a ragged line, lower under snow', () async {
    final day = _snow((await _peaks(_range())).$1);
    expect(day.length, greaterThan(20));
    // Each snow face's lowest corner: at many heights, metres apart (a
    // level cut put them all at one).
    double lowest(List<(double, double, int)> t) =>
        t.map((v) => v.$2).reduce(math.min);
    final lows = {for (final t in day) (lowest(t) * 2).round()};
    expect(lows.length, greaterThan(12));
    expect((lows.reduce(math.max) - lows.reduce(math.min)) / 2, greaterThan(8));
    // Under snow: more of it, and further down.
    final snowed = _snow((await _peaks(_range(snow: 0.6))).$1);
    expect(snowed.length, greaterThan(day.length));
    expect(
      snowed.map(lowest).reduce(math.min),
      lessThan(day.map(lowest).reduce(math.min) - 10),
    );
  });

  test(
    'a skyline\'s windows stand clear of their walls, corner and middle',
    () {
      // (The smaller the area, the more a wall's flat face cuts the circle
      // it stands on.)
      for (final size in const [8, 32, 128]) {
        final d = RoomDesign(
          name: 'Windows $size',
          width: size,
          depth: size,
          outdoor: true,
          backdrop: AreaBackdrop.skyline,
        );
        final m = _backdrop(d).mesh!, p = m.positions;
        Vector3 v(int i) => Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
        var windows = 0;
        final walls = <int>[];
        // (Half a floor tall, at each row's own size: the far rows' are
        // smaller, and so is every row round an area under 100 m.)
        final near = math.sqrt(d.widthM * d.widthM + d.depthM * d.depthM) / 2;
        final sizes = [
          for (final (out, k) in const [(0, 1.0), (28, 0.6), (60, 0.45)])
            k * math.min(1, (near + 10 + out) / (50 * math.sqrt2 + 10 + out)),
        ];
        for (var q = 0; q + 5 < m.indices.length; q += 6) {
          final a = m.indices[q], b = m.indices[q + 1], c = m.indices[q + 2];
          final h = v(c).y - v(a).y;
          if (sizes.every((k) => (h - 1.8 * k).abs() > 1e-3)) {
            if (h > 3 * sizes.first) walls.add(a);
            continue;
          }
          // Its wall: the last one standing across the way it is seen.
          final mid = (v(a) + v(b)) / 2.0;
          for (final w in walls.reversed.take(3)) {
            final l = v(w), r = v(w + 1);
            double cross(Vector3 s, Vector3 t) => s.x * t.z - s.z * t.x;
            if (cross(l, mid) * cross(mid, r) <= 0) continue;
            // (A roof block stands over the windows, not behind them.)
            if (l.y > v(a).y) continue;
            // (How far in front of the wall's flat face each corner is.)
            final n = Vector3(r.z - l.z, 0, l.x - r.x)..normalize();
            if (n.dot(l) > 0) n.negate();
            for (final e in [v(a), v(b)]) {
              expect(n.dot(e - l), inInclusiveRange(0.3, 0.5), reason: '$size');
            }
            windows++;
            break;
          }
        }
        expect(windows, greaterThan(100), reason: '$size');
      }
    },
  );

  test('the file says how to order the backdrop: its own sort group', () {
    final j = glbJson(exportRoomGlb(_range()));
    final node = (j['nodes']! as List).cast<Map>().firstWhere(
      (n) => n['name'] == 'area_backdrop',
    );
    expect((node['extras'] as Map)['sortGroup'], roomBackdropSortGroup);
    expect((node['extras'] as Map)['layer'], -3);
  });

  final outdoor = [
    for (final d in roomSamples)
      if (d.outdoor) d,
  ];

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
