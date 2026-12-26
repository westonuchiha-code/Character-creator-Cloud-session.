// The far backdrop round an outdoor area (area_backdrop_build.dart):
// every outdoor sample has one, it is the same mesh at every time of
// day (only its colours change, so a game blends one time's file into
// the next), it lights up at night, and the exported file draws it
// without fog as the Room Creator does. And the mountains' far peaks,
// read back from the exported file: shaped mountains (no two faces
// meeting along an upright line, whole with no holes or doubled faces)
// with snow down to a ragged line, lower under snow.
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
      expect(top - base, inInclusiveRange(60, 120), reason: '$size');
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
        for (var q = 0; q + 5 < m.indices.length; q += 6) {
          final a = m.indices[q], b = m.indices[q + 1], c = m.indices[q + 2];
          final h = v(c).y - v(a).y;
          if ((h - 1.8).abs() > 1e-3) {
            if (h > 3) walls.add(a);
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

  test('the file draws the backdrop without fog', () {
    final j = glbJson(exportRoomGlb(roadSample));
    final mats = (j['materials']! as List).cast<Map>();
    final b = mats.firstWhere((m) => m['name'] == 'backdrop');
    expect((b['extras'] as Map)['fogged'], false);
  });
}
