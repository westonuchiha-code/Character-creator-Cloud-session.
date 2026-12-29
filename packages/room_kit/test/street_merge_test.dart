// Streets in the clean look's files hold only the corners they need
// (street_merge.dart), and look and drive as they did. Read back from the
// exported .glb of every area with streets, beside the same area written
// with every corner: at every corner and in every triangle that was, the
// new road is at the same height, with the same picture, the same light
// (at night, every lamp on) and the same wet film; nothing opens between
// its pieces; every time of day's file has the same meshes.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/street_merge.dart';
import 'package:room_kit/src/world_cut.dart';

import 'world_area.dart';

/// One mesh of a file: its lists.
class _Mesh {
  _Mesh(this.pos, this.uv, this.col, this.ix);
  final List<double> pos, uv, col;
  final List<int> ix;
}

/// The street meshes in [glb], by node (`_lit` twins too: a road's
/// triangles under a strong light; and `_shine`, its wet film), and the
/// whole file's street triangles.
Map<String, _Mesh> _streets(Uint8List glb) {
  final json = glbJson(glb), data = ByteData.sublistView(glb);
  final bin = 20 + data.getUint32(12, Endian.little) + 8;
  final acc = (json['accessors']! as List).cast<Map>();
  List<num> list(int i) {
    final a = acc[i];
    final v = (json['bufferViews']! as List)[a['bufferView'] as int] as Map;
    final at =
        bin + (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
    final n =
        (a['count'] as int) *
        const {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]!;
    return switch (a['componentType']) {
      5126 => [
        for (var k = 0; k < n; k++) data.getFloat32(at + k * 4, Endian.little),
      ],
      5125 => [
        for (var k = 0; k < n; k++) data.getUint32(at + k * 4, Endian.little),
      ],
      _ => [
        for (var k = 0; k < n; k++) data.getUint16(at + k * 2, Endian.little),
      ],
    };
  }

  final out = <String, _Mesh>{};
  for (final n in (json['nodes']! as List).cast<Map>()) {
    final name = '${n['name']}';
    if (n['mesh'] == null || !name.startsWith('street_')) continue;
    final p =
        (((json['meshes']! as List)[n['mesh'] as int] as Map)['primitives']
                    as List)
                .first
            as Map;
    final a = p['attributes'] as Map;
    // (A lit twin's colours are its road's over its gain.)
    final gain = ((n['extras'] as Map?)?['gain'] as num? ?? 1).toDouble();
    out[name] = _Mesh(
      list(a['POSITION'] as int).cast(),
      list(a['TEXCOORD_0'] as int).cast(),
      [
        for (final v in list(a['COLOR_0'] as int))
          v / 65535 * math.pow(gain, 2.4),
      ],
      list(p['indices'] as int).cast(),
    );
  }
  return out;
}

/// A mesh's triangles by the half metre, to look up what is at a spot.
class _Lookup {
  _Lookup(Iterable<_Mesh> meshes) {
    for (final m in meshes) {
      for (var t = 0; t < m.ix.length; t += 3) {
        final v = [m.ix[t], m.ix[t + 1], m.ix[t + 2]];
        double at(int c, double Function(double, double) f) =>
            v.map((i) => m.pos[i * 3 + c]).reduce(f);
        for (
          var x = (at(0, math.min) - 0.01).floor();
          x <= (at(0, math.max) + 0.01).floor();
          x++
        ) {
          for (
            var z = (at(2, math.min) - 0.01).floor();
            z <= (at(2, math.max) + 0.01).floor();
            z++
          ) {
            (cells[(x, z)] ??= []).add((m, t));
          }
        }
      }
    }
  }
  final cells = <(int, int), List<(_Mesh, int)>>{};

  /// The least difference there is between any triangle at [p] and what was there: metres off, picture off, light off (255ths).
  (double, double, double)? at(
    List<double> p,
    List<double> uv,
    List<double> col,
  ) {
    (double, double, double)? best;
    for (final (m, t)
        in cells[(p[0].floor(), p[2].floor())] ?? const <(_Mesh, int)>[]) {
      final v = [m.ix[t], m.ix[t + 1], m.ix[t + 2]];
      List<double> c(int i) => m.pos.sublist(v[i] * 3, v[i] * 3 + 3);
      final a = c(0), b = c(1), d = c(2);
      List<double> cross(List<double> o, List<double> q, List<double> r) {
        final ux = q[0] - o[0], uy = q[1] - o[1], uz = q[2] - o[2];
        final vx = r[0] - o[0], vy = r[1] - o[1], vz = r[2] - o[2];
        return [uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx];
      }

      double dot(List<double> q, List<double> r) =>
          q[0] * r[0] + q[1] * r[1] + q[2] * r[2];
      final f = cross(a, b, d);
      final n2 = dot(f, f), len = math.sqrt(n2);
      if (len < 1e-9) continue;
      final off =
          ((p[0] - a[0]) * f[0] + (p[1] - a[1]) * f[1] + (p[2] - a[2]) * f[2])
              .abs() /
          len;
      final ka = dot(cross(b, d, p), f) / n2;
      final kb = dot(cross(d, a, p), f) / n2;
      final kc = 1 - ka - kb;
      // (Within a millimetre of it.)
      double side(List<double> q, List<double> r) => math.sqrt(
        math.pow(q[0] - r[0], 2) +
            math.pow(q[1] - r[1], 2) +
            math.pow(q[2] - r[2], 2),
      );
      if (off > 0.01 ||
          ka * len / side(b, d) < -1e-3 ||
          kb * len / side(d, a) < -1e-3 ||
          kc * len / side(a, b) < -1e-3) {
        continue;
      }
      double mix(List<double> l, int w, int i) =>
          l[v[0] * w + i] * ka + l[v[1] * w + i] * kb + l[v[2] * w + i] * kc;
      final du = math.max(
        (mix(m.uv, 2, 0) - uv[0]).abs(),
        (mix(m.uv, 2, 1) - uv[1]).abs(),
      );
      double step(double x) =>
          255 *
          (x <= 0.0031308 ? x * 12.92 : 1.055 * math.pow(x, 1 / 2.4) - 0.055);
      var dl = 0.0;
      for (var i = 0; i < 3; i++) {
        // (As it shows: no brighter than the brightest a twin can.)
        dl = math.max(dl, (step(mix(m.col, 4, i)) - step(col[i])).abs());
      }
      final now = (off, du, dl);
      // (Each against the most it may be.)
      double size((double, double, double) o) =>
          o.$1 / 0.001 + o.$2 / 0.002 + o.$3 / 4;
      if (best == null || size(now) < size(best)) best = now;
    }
    return best;
  }
}

/// The whole length of the edges of [meshes] that only one triangle has.
double _open(Iterable<_Mesh> meshes) {
  final sides = <(int, int), (int, double)>{};
  // (Corners within half a millimetre of each other are one.)
  final at = <(int, int, int), List<(int, List<double>)>>{};
  var n = 0;
  int spot(List<double> p) {
    final c = [for (final v in p) (v * 500).floor()];
    for (var x = c[0] - 1; x <= c[0] + 1; x++) {
      for (var y = c[1] - 1; y <= c[1] + 1; y++) {
        for (var z = c[2] - 1; z <= c[2] + 1; z++) {
          for (final (i, q) in at[(x, y, z)] ?? const <(int, List<double>)>[]) {
            if ((q[0] - p[0]).abs() < 5e-4 &&
                (q[1] - p[1]).abs() < 5e-4 &&
                (q[2] - p[2]).abs() < 5e-4) {
              return i;
            }
          }
        }
      }
    }
    (at[(c[0], c[1], c[2])] ??= []).add((n, p));
    return n++;
  }

  for (final m in meshes) {
    final of = [
      for (var v = 0; v < m.pos.length; v += 3) spot(m.pos.sublist(v, v + 3)),
    ];
    for (var t = 0; t < m.ix.length; t += 3) {
      for (var i = 0; i < 3; i++) {
        final a = m.ix[t + i], b = m.ix[t + (i + 1) % 3];
        final ka = of[a], kb = of[b];
        if (ka == kb) continue;
        var l = 0.0;
        for (var c = 0; c < 3; c++) {
          l += math.pow(m.pos[a * 3 + c] - m.pos[b * 3 + c], 2);
        }
        final k = (math.min(ka, kb), math.max(ka, kb));
        sides[k] = ((sides[k]?.$1 ?? 0) + 1, math.sqrt(l));
      }
    }
  }
  return sides.values.fold(0.0, (s, e) => e.$1 == 1 ? s + e.$2 : s);
}

Iterable<_Mesh> _of(Map<String, _Mesh> all, {required bool film}) => [
  for (final e in all.entries)
    if (e.key.endsWith('_shine') == film) e.value,
];

int _triangles(Iterable<_Mesh> meshes) =>
    meshes.fold(0, (s, m) => s + m.ix.length ~/ 3);

void main() {
  for (final d0 in roomSamples) {
    if (d0.streets.isEmpty) continue;
    // (Every area at night and soaked, where the most would show; the
    // others in a town and at an interchange.)
    const looks = [
      (DayTime.night, 1.0),
      (DayTime.dusk, 0.5),
      (DayTime.dawn, 1.0),
      (null, 0.0),
    ];
    final all = const ['Interchange', 'Town streets'].contains(d0.name);
    for (final (time, wet) in all ? looks : looks.take(1)) {
      test('${d0.name}, ${time?.name ?? 'as it is'}: '
          'far fewer triangles, nothing else different', () {
        final d = time == null
            ? d0
            : withTimeOfDay(d0, time).copyWith(wet: wet);
        final was = _streets(
          exportRoomModelGlb(
            buildRoomModel(d, look: FacetLook.clean, allLooks: true),
            look: FacetLook.clean,
          ),
        );
        final now = _streets(exportRoomGlb(d, look: FacetLook.clean));
        expect(now.keys.toSet().difference(was.keys.toSet()), isEmpty);
        final before = _triangles(_of(was, film: false));
        final after = _triangles(_of(now, film: false));
        // ignore: avoid_print
        print('${d0.name}: $before street triangles, now $after');
        expect(after, lessThan(before * 0.75));
        for (final film in [false, true]) {
          final there = _Lookup(_of(now, film: film));
          var worst = (0.0, 0.0, 0.0);
          for (final m in _of(was, film: film)) {
            void look(List<int> vs) {
              List<double> mean(List<double> l, int w) => [
                for (var c = 0; c < w; c++)
                  vs.fold(0.0, (s, v) => s + l[v * w + c]) / vs.length,
              ];
              final p = mean(m.pos, 3);
              final got = there.at(p, mean(m.uv, 2), mean(m.col, 4));
              expect(got, isNotNull, reason: 'nothing at $p (film: $film)');
              worst = (
                math.max(worst.$1, got!.$1),
                math.max(worst.$2, got.$2),
                math.max(worst.$3, got.$3),
              );
            }

            for (var t = 0; t < m.ix.length; t += 3) {
              look([m.ix[t], m.ix[t + 1], m.ix[t + 2]]);
            }
            for (final v in m.ix.toSet()) {
              look([v]);
            }
          }
          final why = '$worst (film: $film)';
          expect(worst.$1, lessThan(0.001), reason: 'height, $why');
          expect(worst.$2, lessThan(0.002), reason: 'picture, $why');
          expect(worst.$3, lessThan(4), reason: 'light, $why');
        }
        // (No gap opened: no more open sides in all. Fewer is a corner gone
        // that stood in the middle of its neighbour's side.)
        expect(
          _open(_of(now, film: false)),
          lessThan(_open(_of(was, film: false)) + 0.05),
        );
      }, timeout: const Timeout(Duration(minutes: 3)));
    }
  }

  test('every time of day has the same meshes, corner for corner', () {
    final d = withTimeOfDay(townStreetsSample, DayTime.day);
    final day = _streets(exportRoomGlb(d, look: FacetLook.clean));
    for (final e in roomTimeOfDayFiles(d, look: FacetLook.clean).entries) {
      final at = _streets(e.value);
      expect(at.keys.toSet(), day.keys.toSet(), reason: e.key);
      for (final n in day.keys) {
        expect(at[n]!.pos, day[n]!.pos, reason: '${e.key} $n');
        expect(at[n]!.ix, day[n]!.ix, reason: '${e.key} $n');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('a tile of a big world has the same streets built whole or by '
      'itself', () {
    final d = withTimeOfDay(worldArea(420, 320, block: 130), DayTime.night);
    final grid = WorldGrid(d.widthM, d.depthM, 48);
    // (Its streets and their films, cut out of [m] along the grid.)
    List<RoomPart> of(RoomModel m, int tile) => [
      for (final p in m.root.children)
        if (p.mesh != null && p.name.startsWith('street_'))
          if (cutMesh(p.mesh!, grid)[tile] case final mesh?)
            RoomPart(
              p.name,
              mesh: mesh,
              material: p.material,
              position: p.position,
              extras: p.extras,
              layer: p.layer,
            ),
    ];
    final whole = buildRoomModel(d, look: FacetLook.clean, allLooks: true);
    final far = whole.lights.fold(0.0, (f, l) => math.max(f, l.tag.range));
    var was = 0, now = 0;
    for (final tile in [6, 7, 12]) {
      final at = grid.at(tile);
      final alone = buildRoomModel(
        d,
        look: FacetLook.clean,
        allLooks: true,
        region: RoomRegion.round(at.x, at.z, 48 + 8 * far),
      );
      final a = of(whole, tile), b = of(alone, tile);
      final x = planStreets(whole, a, at: at, tile: 48);
      final y = planStreets(alone, b, at: at, tile: 48);
      expect(x, isNotEmpty);
      expect(y.keys, x.keys);
      for (final k in x.keys) {
        expect(y[k]!.$1, x[k]!.$1, reason: '$k in tile $tile: its corners');
        expect(y[k]!.$2, x[k]!.$2, reason: '$k in tile $tile: its faces');
        now += x[k]!.$2.length ~/ 3;
        was += a.firstWhere((p) => p.name == k).mesh!.triangleCount;
      }
    }
    // ignore: avoid_print
    print('three tiles of a big world: $was street triangles, now $now');
    expect(now, lessThan(was * 0.6));
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('the PS1 look keeps its small squares', () {
    final d = townStreetsSample;
    expect(
      _triangles(_of(_streets(exportRoomGlb(d)), film: false)),
      _triangles(
        _of(
          _streets(exportRoomModelGlb(buildRoomModel(d, allLooks: true))),
          film: false,
        ),
      ),
    );
  });
}
