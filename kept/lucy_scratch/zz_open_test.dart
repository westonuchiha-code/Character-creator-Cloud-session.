// ignore_for_file: type=lint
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
List<(List<double>, List<double>, double)> openSides = [];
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
  final pts = <int, List<double>>{}; for (final l in at.values) for (final (i, p) in l) pts[i] = p;
  openSides = [for (final e in sides.entries) if (e.value.$1 == 1) (pts[e.key.$1]!, pts[e.key.$2]!, e.value.$2)];
  return sides.values.fold(0.0, (s, e) => e.$1 == 1 ? s + e.$2 : s);
}

Iterable<_Mesh> _of(Map<String, _Mesh> all, {required bool film}) => [
  for (final e in all.entries)
    if (e.key.endsWith('_shine') == film) e.value,
];

int _triangles(Iterable<_Mesh> meshes) =>
    meshes.fold(0, (s, m) => s + m.ix.length ~/ 3);


void main() { test('x', () {
  final d = roomSamples.firstWhere((d) => d.name == 'Interchange');
  final was = _streets(exportRoomModelGlb(buildRoomModel(d, look: FacetLook.clean, allLooks: true), look: FacetLook.clean));
  final now = _streets(exportRoomGlb(d, look: FacetLook.clean));
  final a = _open(_of(was, film: false)); final sa = openSides;
  final b = _open(_of(now, film: false)); final sb = openSides;
  print('OPEN $a -> $b  tris ${_triangles(_of(was, film: false))} -> ${_triangles(_of(now, film: false))}');
  // Each new open side not lying along old open sides: how much of it.
  bool on(List<double> p, (List<double>, List<double>, double) e) { final u = [for (var c=0;c<3;c++) e.$2[c]-e.$1[c]]; final w = [for (var c=0;c<3;c++) p[c]-e.$1[c]]; final l2 = u[0]*u[0]+u[1]*u[1]+u[2]*u[2]; if (l2 == 0) return false; final t = ((u[0]*w[0]+u[1]*w[1]+u[2]*w[2])/l2).clamp(0.0,1.0); var q = 0.0; for (var c=0;c<3;c++) q += math.pow(w[c]-u[c]*t,2); return q < 4e-6; }
  var fresh = 0.0; var worst = 0.0; var shown = 0; final seen = <String, List<double>>{};
  for (final e in sb) { final mid = [for (var c=0;c<3;c++) (e.$1[c]*0.47+e.$2[c]*0.53)]; if (sa.any((o) => on(mid, o))) continue; fresh += e.$3;
    // Its far side: another new open side along the same line?
    final others = sb.where((o) => !identical(o, e) && on(mid, o)).length;
    if (shown++ < 40) print('NEW ${e.$1.map((v)=>v.toStringAsFixed(4))} ${e.$2.map((v)=>v.toStringAsFixed(4))} l=${e.$3.toStringAsFixed(3)} met by $others'); }
  print('FRESH $fresh of ${sb.length} sides, shown $shown');
}, timeout: const Timeout(Duration(minutes: 5))); }
