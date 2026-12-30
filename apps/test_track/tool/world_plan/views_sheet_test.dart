// The plan blocked out in 3D from its own data and looked at from the
// driver's seat at six places.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/world_plan/views_sheet_test.dart --dart-define=OUT=<folder>
//
// Writes world_views.png. Blocks only: land, sea, roads, bridges, buildings
// as boxes, trees as cones, the landmarks as simple shapes. No textures.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dressing.dart' as dress;
import 'geom.dart';
import 'plan.dart' as plan;

const _out = String.fromEnvironment('OUT', defaultValue: '.');

int _mix(int a, int b, double t) {
  int ch(int sh) {
    final x = (a >> sh) & 255, y = (b >> sh) & 255;
    return (x + (y - x) * t).round().clamp(0, 255);
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// Collects flat-shaded pieces into one mesh.
class Blocks {
  final _p = <double>[], _n = <double>[];
  final _c = <int>[], _i = <int>[];

  void tri(
    List<double> a,
    List<double> b,
    List<double> c,
    int col, {
    bool up = false,
  }) {
    final ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2];
    final vx = c[0] - a[0], vy = c[1] - a[1], vz = c[2] - a[2];
    var nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
    final l = math.sqrt(nx * nx + ny * ny + nz * nz);
    if (l < 1e-9) return;
    nx /= l;
    ny /= l;
    nz /= l;
    var pts = [a, b, c];
    if (up && ny < 0) {
      nx = -nx;
      ny = -ny;
      nz = -nz;
      pts = [a, c, b];
    }
    final base = _p.length ~/ 3;
    for (final q in pts) {
      _p.addAll(q);
      _n.addAll([nx, ny, nz]);
      _c.add(col);
    }
    _i.addAll([base, base + 1, base + 2]);
  }

  void quad(
    List<double> a,
    List<double> b,
    List<double> c,
    List<double> d,
    int col, {
    bool up = false,
  }) {
    tri(a, b, c, col, up: up);
    tri(a, c, d, col, up: up);
  }

  /// A box on the ground plan: middle (x, z), turned by [yaw], from y0 to y1.
  void box(
    double x,
    double z,
    double w,
    double d,
    double y0,
    double y1,
    int col, {
    double yaw = 0,
    int? top,
  }) {
    final c = math.cos(yaw), s = math.sin(yaw);
    List<double> at(double lx, double lz, double y) => [
      x + lx * c - lz * s,
      y,
      z + lx * s + lz * c,
    ];
    final hw = w / 2, hd = d / 2;
    final k = [
      [-hw, -hd],
      [hw, -hd],
      [hw, hd],
      [-hw, hd],
    ];
    for (var i = 0; i < 4; i++) {
      final a = k[i], b = k[(i + 1) % 4];
      // Sides a little darker on two faces, to read as blocks.
      quad(
        at(a[0], a[1], y0),
        at(a[0], a[1], y1),
        at(b[0], b[1], y1),
        at(b[0], b[1], y0),
        i.isEven ? col : _mix(col, 0xFF000000, 0.14),
      );
    }
    quad(
      at(-hw, -hd, y1),
      at(hw, -hd, y1),
      at(hw, hd, y1),
      at(-hw, hd, y1),
      top ?? _mix(col, 0xFFFFFFFF, 0.25),
      up: true,
    );
  }

  /// A cone or a cylinder standing at (x, z).
  void round(
    double x,
    double z,
    double y0,
    double y1,
    double r0,
    double r1,
    int col, {
    int sides = 7,
  }) {
    for (var i = 0; i < sides; i++) {
      final a = i / sides * 2 * math.pi, b = (i + 1) / sides * 2 * math.pi;
      final shade = _mix(col, 0xFF000000, 0.18 * (0.5 + 0.5 * math.sin(a)));
      quad(
        [x + r0 * math.cos(a), y0, z + r0 * math.sin(a)],
        [x + r1 * math.cos(a), y1, z + r1 * math.sin(a)],
        [x + r1 * math.cos(b), y1, z + r1 * math.sin(b)],
        [x + r0 * math.cos(b), y0, z + r0 * math.sin(b)],
        shade,
      );
    }
  }

  Node node() => Node(
    name: 'plan',
    mesh: Mesh(
      positions: Float32List.fromList(_p),
      normals: Float32List.fromList(_n),
      uvs: Float32List(_p.length ~/ 3 * 2),
      indices: Uint32List.fromList(_i),
      colors: Uint32List.fromList(_c),
    ),
    material: Surface(doubleSided: true),
  );
}

int landColour(double x, double z, double y, double slope, double n) {
  switch (coverAt(x, z, y, slope)) {
    case 'sea':
      return 0xFFE8D29A;
    case 'sand':
      return _mix(0xFFFBE9B8, 0xFFF3D592, n);
    case 'lot':
      return 0xFFC6C2CF;
    case 'woods':
      return _mix(0xFF2B7A55, 0xFF3C8A4E, n);
    case 'field':
      return ((x * 0.8 + z * 0.6) / 5).floor().isEven ? 0xFFDDE06E : 0xFFC4D860;
    case 'rock':
      return _mix(0xFFD3A9BE, 0xFFB98FB0, n);
  }
  if (slope > 0.55) return _mix(0xFFCBA2B8, 0xFFB490AC, n);
  return _mix(
    _mix(0xFF86CC66, 0xFFBEDA76, ((y - 3) / 26).clamp(0.0, 1.0)),
    0xFF7CC25E,
    n * 0.35,
  );
}

Node buildWorld(Network net, Land land) {
  final b = Blocks();
  final rnd = math.Random(11);

  // The land, every 2 m.
  const step = 2.0;
  for (var z = -192.0; z < 192; z += step) {
    for (var x = -240.0; x < 240; x += step) {
      final y00 = land.at(x, z), y10 = land.at(x + step, z);
      final y01 = land.at(x, z + step), y11 = land.at(x + step, z + step);
      final slope =
          math.sqrt(math.pow(y10 - y00, 2) + math.pow(y01 - y00, 2)) / step;
      final col = landColour(
        x + 1,
        z + 1,
        (y00 + y11) / 2,
        slope,
        rnd.nextDouble(),
      );
      b.quad(
        [x, y00, z],
        [x + step, y10, z],
        [x + step, y11, z + step],
        [x, y01, z + step],
        col,
        up: true,
      );
    }
  }
  // The sea, far out.
  for (var i = -2; i < 6; i++) {
    for (var j = -1; j < 3; j++) {
      final x = -480.0 + i * 240, z = -100.0 + j * 240;
      b.quad(
        [x, 0, z],
        [x + 240, 0, z],
        [x + 240, 0, z + 240],
        [x, 0, z + 240],
        (i + j).isEven ? 0xFF3FB9DC : 0xFF45BFDF,
        up: true,
      );
    }
  }

  // Streets.
  const asphalt = {
    'highway': 0xFF55546A,
    'main': 0xFF4B4A60,
    'town': 0xFF4B4A60,
    'touge': 0xFF5A5866,
    'ramp': 0xFF55546A,
  };
  void strip(
    Street st,
    double from,
    double to,
    double off0,
    double off1,
    double lift,
    int col, {
    double wall = 0,
  }) {
    for (var i = 0; i < st.pts.length - 1; i++) {
      final p = st.pts[i], q = st.pts[i + 1];
      if (p.s < from || q.s > to) continue;
      List<double> at(Pt k, double off, double up) => [
        k.x - k.hz * off,
        k.y + lift + up,
        k.z + k.hx * off,
      ];
      if (wall == 0) {
        b.quad(
          at(p, off0, 0),
          at(p, off1, 0),
          at(q, off1, 0),
          at(q, off0, 0),
          col,
          up: true,
        );
      } else {
        b.quad(
          at(p, off0, 0),
          at(p, off0, wall),
          at(q, off0, wall),
          at(q, off0, 0),
          col,
        );
      }
    }
  }

  for (final st in net.streets.values) {
    final h = st.half, w = st.data['walk']! as double;
    strip(st, 0, st.length, -h, h, 0.3, asphalt[st.kind]!);
    if (w > 0) {
      strip(st, 0, st.length, -h - w, -h, 0.42, 0xFFE2D5BC);
      strip(st, 0, st.length, h, h + w, 0.42, 0xFFE2D5BC);
    }
    // Lines: the middle, and the edges of a road without pavements.
    if (st.kind == 'highway') {
      strip(st, 0, st.length, -1, 1, 0.8, 0xFFB9B4C8);
      strip(st, 0, st.length, -h + 1.2, -h + 1.5, 0.33, 0xFFFFFFFF);
      strip(st, 0, st.length, h - 1.5, h - 1.2, 0.33, 0xFFFFFFFF);
    } else if (st.kind != 'ramp') {
      for (var s0 = 0.0; s0 < st.length; s0 += 8) {
        strip(
          st,
          s0,
          s0 + 4.01,
          -0.1,
          0.1,
          0.33,
          st.data['style'] == 'town' ? 0xFFFFD24A : 0xFFFFFFFF,
        );
      }
    }
    if (st.data['rails'] == 'both') {
      for (final side in [-1.0, 1.0]) {
        strip(
          st,
          0,
          st.length,
          side * (h + 0.4),
          0,
          0.45,
          0xFFF2F2F6,
          wall: 0.35,
        );
      }
    }
    for (final sp in st.spans) {
      if (sp.$1 == 'bridge') {
        for (final side in [-1.0, 1.0]) {
          strip(
            st,
            sp.$3,
            sp.$4,
            side * (h + 0.5),
            0,
            -1.0,
            0xFFC9C5CE,
            wall: 1.9,
          );
        }
        for (var s0 = sp.$3 + 6; s0 < sp.$4 - 3; s0 += 24) {
          final p = st.at(s0);
          final ground = land.at(p.x, p.z);
          if (p.y - ground < 2.5) continue;
          for (final side in st.kind == 'highway' ? [-5.0, 5.0] : [0.0]) {
            b.round(
              p.x - p.hz * side,
              p.z + p.hx * side,
              ground,
              p.y - 0.9,
              1.1,
              1.1,
              0xFFBDB9C6,
            );
          }
        }
      } else {
        // The tunnel's mouths: a dark opening in a concrete frame.
        for (final (s0, dir) in [(sp.$3, 1.0), (sp.$4, -1.0)]) {
          final p = st.at(s0);
          List<double> at(double off, double up, double along) => [
            p.x - p.hz * off + p.hx * along * dir,
            p.y + up,
            p.z + p.hx * off + p.hz * along * dir,
          ];
          b.quad(
            at(-h - 3, 0, 0.2),
            at(-h - 3, 9.5, 0.2),
            at(h + 3, 9.5, 0.2),
            at(h + 3, 0, 0.2),
            0xFFC9C5CE,
          );
          b.quad(
            at(-h, 0.1, 0),
            at(-h, 6, 0),
            at(h, 6, 0),
            at(h, 0.1, 0),
            0xFF15131F,
          );
          b.quad(
            at(-0.6, 0.1, -0.1),
            at(-0.6, 6, -0.1),
            at(0.6, 6, -0.1),
            at(0.6, 0.1, -0.1),
            0xFFC9C5CE,
          );
        }
      }
    }
  }
  for (final r in net.rings.values) {
    final c = (r['at']! as List).cast<double>();
    final y = (r['y']! as double) + 0.3;
    for (var i = 0; i < 36; i++) {
      final a = i / 36 * 2 * math.pi, a2 = (i + 1) / 36 * 2 * math.pi;
      List<double> at(double rad, double ang, [double up = 0]) => [
        c[0] + rad * math.cos(ang),
        y + up,
        c[1] + rad * math.sin(ang),
      ];
      b.quad(
        at(11.7, a),
        at(16.3, a),
        at(16.3, a2),
        at(11.7, a2),
        0xFF4B4A60,
        up: true,
      );
      b.quad(
        at(0, a),
        at(11.7, a, 0.2),
        at(11.7, a2, 0.2),
        at(0, a2),
        0xFF7CC46A,
        up: true,
      );
    }
  }
  // The channel's trickle, the pond.
  for (final p in plan.paths.where((p) => p['id'] == 'channel')) {
    final pts = p['points']! as List,
        hs = (p['heights']! as List).cast<double>();
    for (var i = 0; i < pts.length - 1; i++) {
      final a = (pts[i] as List).cast<double>(),
          c = (pts[i + 1] as List).cast<double>();
      b.quad(
        [a[0] - 1, hs[i] + 0.08, a[1]],
        [a[0] + 1, hs[i] + 0.08, a[1]],
        [c[0] + 1, hs[i + 1] + 0.08, c[1]],
        [c[0] - 1, hs[i + 1] + 0.08, c[1]],
        0xFF3FB6C8,
        up: true,
      );
    }
  }

  // Buildings: a block a floor, a band of windows on each.
  for (final bd in dress.buildings) {
    final x = bd[3] as double, z = bd[4] as double;
    final w = bd[5] as double, d = bd[6] as double;
    final floors = bd[7] as int;
    final type = bd[2] as String;
    final tint = plan.districts[bd[1]]!['tint']! as int;
    final wall = _mix(tint, 0xFFFFFFFF, 0.3 + 0.3 * rnd.nextDouble());
    var y = [
      land.at(x - w / 2, z - d / 2),
      land.at(x + w / 2, z - d / 2),
      land.at(x - w / 2, z + d / 2),
      land.at(x + w / 2, z + d / 2),
    ].reduce(math.max);
    b.box(x, z, w + 0.6, d + 0.6, y - 4, y, 0xFFD8D0C4);
    for (var f = 0; f < floors; f++) {
      b.box(x, z, w, d, y, y + 3.1, f == 0 ? _mix(wall, tint, 0.35) : wall);
      b.box(
        x,
        z,
        w + 0.05,
        d + 0.05,
        y + 1.2,
        y + 2.3,
        f == 0 ? 0xFF2D3550 : 0xFF5A6E96,
      );
      for (var k = -w / 2; k <= w / 2 + 0.01; k += w / 4) {
        b.box(x + k, z, 0.5, d + 0.12, y + 1.1, y + 2.4, wall);
      }
      for (var k = -d / 2; k <= d / 2 + 0.01; k += d / 3) {
        b.box(x, z + k, w + 0.12, 0.5, y + 1.1, y + 2.4, wall);
      }
      y += 3.1;
    }
    b.box(x, z, w + 0.5, d + 0.5, y, y + 0.35, _mix(tint, 0xFF000000, 0.1));
    if (type.contains('dome') || type == 'glassTower') {
      final r = math.min(w, d) * 0.36;
      b.round(
        x,
        z,
        y + 0.35,
        y + 0.35 + r * 0.6,
        r,
        r * 0.8,
        0xFFF6F4F0,
        sides: 10,
      );
      b.round(
        x,
        z,
        y + 0.35 + r * 0.6,
        y + 0.35 + r,
        r * 0.8,
        0.1,
        0xFFF6F4F0,
        sides: 10,
      );
    } else if (type == 'house' || type == 'terrace' || type == 'cabin') {
      b.round(
        x,
        z,
        y + 0.35,
        y + 2.6,
        math.min(w, d) * 0.72,
        0.4,
        _mix(tint, 0xFFD0503A, 0.6),
        sides: 4,
      );
    } else if (type == 'screenBlock') {
      b.box(x - w / 2 - 0.2, z, 0.4, d * 0.8, y - 9, y - 2, 0xFFFF5FA8);
    }
  }

  // Trees: cedars in the woods, palms on the promenade, blossom on the avenue.
  void cedar(double x, double z, double hgt) {
    final y = land.at(x, z);
    b.round(x, z, y, y + hgt * 0.45, 0.45, 0.35, 0xFF8A4A32, sides: 5);
    b.round(
      x,
      z,
      y + hgt * 0.35,
      y + hgt,
      hgt * 0.2,
      0.1,
      _mix(0xFF1F6B4A, 0xFF2F8A5F, rnd.nextDouble()),
      sides: 6,
    );
  }

  for (var i = 0; i < 9000; i++) {
    final x = -240 + rnd.nextDouble() * 480, z = -192 + rnd.nextDouble() * 384;
    final y = land.at(x, z);
    if (coverAt(x, z, y, 0) != 'woods') continue;
    var clear = true;
    for (final st in net.streets.values) {
      final (ss, d) = st.nearest(x, z);
      if (d < st.half + 2.5 && st.spanAt(ss) != 'tunnel') clear = false;
    }
    if (clear) cedar(x, z, 11 + rnd.nextDouble() * 6);
  }
  final coast = net.streets['coast']!;
  for (var s0 = coast.nearest(100, 125).$1; s0 < coast.length - 20; s0 += 16) {
    final p = coast.at(s0);
    // (Laid from the cape westwards: the sea is on its left.)
    final x = p.x + p.hz * (coast.half + 2), z = p.z - p.hx * (coast.half + 2);
    b.round(x, z, p.y, p.y + 7, 0.3, 0.2, 0xFFB08A60, sides: 5);
    b.round(x, z, p.y + 6.6, p.y + 7.6, 0.3, 2.6, 0xFF3F9D58, sides: 6);
    b.round(x, z, p.y + 7.6, p.y + 8.2, 2.6, 0.2, 0xFF57B56A, sides: 6);
  }
  for (final id in ['avenue', 'avenue_n']) {
    final st = net.streets[id]!;
    for (var s0 = 6.0; s0 < math.min(st.length, 100); s0 += 12) {
      for (final side in [-1.0, 1.0]) {
        final p = st.at(s0);
        final x = p.x - p.hz * side * (st.half + 1.6),
            z = p.z + p.hx * side * (st.half + 1.6);
        b.round(x, z, p.y, p.y + 3, 0.2, 0.2, 0xFF7A5A48, sides: 5);
        b.round(x, z, p.y + 2.6, p.y + 3.6, 0.3, 1.7, 0xFFFF9CC4, sides: 6);
        b.round(x, z, p.y + 3.6, p.y + 5.2, 1.7, 0.3, 0xFFFFC2DA, sides: 6);
      }
    }
  }
  // Lamps along the highway and the pass's chevrons.
  final hw = net.streets['highway']!;
  for (var s0 = 10.0; s0 < hw.length; s0 += 26) {
    if (hw.spanAt(s0) == 'tunnel') continue;
    final p = hw.at(s0);
    for (final side in [-1.0, 1.0]) {
      final x = p.x - p.hz * side * (hw.half + 0.9),
          z = p.z + p.hx * side * (hw.half + 0.9);
      b.round(x, z, p.y, p.y + 8, 0.12, 0.1, 0xFF6E6A80, sides: 4);
      b.box(
        x + p.hz * side * 1.2,
        z - p.hx * side * 1.2,
        0.5,
        0.5,
        p.y + 7.8,
        p.y + 8.1,
        0xFFFFE9A8,
      );
    }
  }
  for (final d in plan.drifts) {
    final at = (d['at']! as List).cast<double>();
    final rad = (d['radius']! as int).toDouble();
    if (rad > 60 || d['id'] == 'D7' || d['id'] == 'D8') continue;
    for (final st in net.streets.values) {
      for (final p in st.pts) {
        if (p.radius == 0 || p.s % 8 != 0) continue;
        if (math.sqrt(math.pow(p.x - at[0], 2) + math.pow(p.z - at[1], 2)) >
            rad + 6) {
          continue;
        }
        // On the outside of the bend.
        final side = -p.radius.sign;
        final x = p.x - p.hz * side * (st.half + 1.4),
            z = p.z + p.hx * side * (st.half + 1.4);
        b.box(
          x,
          z,
          1.4,
          0.15,
          p.y + 0.7,
          p.y + 1.7,
          0xFFFFC53D,
          yaw: math.atan2(p.hz, p.hx) + math.pi / 2,
        );
      }
    }
  }

  // Landmarks as simple shapes.
  void at(double x, double z, void Function(double y) f) => f(land.at(x, z));
  at(208, 162, (y) {
    for (var k = 0; k < 5; k++) {
      b.round(
        208,
        162,
        y + k * 3.6,
        y + (k + 1) * 3.6,
        2.6 - k * 0.3,
        2.3 - k * 0.3,
        k.isEven ? 0xFFF6F4F0 : 0xFFE5483C,
        sides: 10,
      );
    }
    b.round(208, 162, y + 18, y + 20.4, 1.5, 1.5, 0xFFFFE9A8, sides: 8);
    b.round(208, 162, y + 20.4, y + 22, 1.9, 0.1, 0xFFE5483C, sides: 8);
  });
  at(-58, 166, (y) {
    b.round(-58, 166, -1, 5.5, 7, 2.5, 0xFFC79AB4, sides: 7);
    b.round(-58, 166, 5.5, 9, 0.25, 0.2, 0xFF7A5A48, sides: 5);
    b.round(-58, 166, 8, 11, 2.6, 0.3, 0xFF2F8A5F, sides: 6);
  });
  at(-186, -124, (y) {
    b.round(-186, -124, y, y + 12, 2.6, 1.6, 0xFF8FE0C4, sides: 8);
    b.round(-186, -124, y + 12, y + 14, 1.9, 0.1, 0xFFFF8A76, sides: 8);
    for (var k = 0; k < 4; k++) {
      final a = k * math.pi / 2 + 0.4;
      b.box(
        -186 + math.cos(a) * 4.5,
        -122.2,
        9,
        0.2,
        y + 11.2 + math.sin(a) * 4.5,
        y + 12.2 + math.sin(a) * 4.5,
        0xFFFF8A76,
      );
    }
  });
  at(-234, 158, (y) {
    b.round(-234, 158, y, y + 24, 1.8, 1.1, 0xFFE5483C, sides: 8);
    b.round(-234, 158, y + 16, y + 20, 1.42, 1.25, 0xFFF6F4F0, sides: 8);
  });
  at(-226, 172, (y) {
    b.box(-232, 172, 1, 1, y, y + 12, 0xFF3F68D8);
    b.box(-220, 172, 1, 1, y, y + 12, 0xFF3F68D8);
    b.box(-226, 172, 15, 1.4, y + 12, y + 13.4, 0xFF3F68D8);
  });
  at(186, -136, (y) {
    b.round(186, -136, y, y + 28, 1.6, 0.2, 0xFFE5483C, sides: 4);
  });
  at(152, -16, (y) => cedar(152, -16, 20));
  at(-26, -130, (y) {
    b.round(-26, -130, y, y + 4, 0.5, 0.4, 0xFF7A5A48, sides: 6);
    b.round(-26, -130, y + 3, y + 6, 2, 5.5, 0xFF9B7FD8, sides: 8);
    b.round(-26, -130, y + 6, y + 9, 5.5, 1, 0xFFB79CEA, sides: 8);
  });
  return b.node();
}

/// A camera at the driver's eye on [street], [s] metres along it, looking
/// the way it is laid ([forward]) or back, turned by [turn] degrees to the
/// right, keeping left.
Camera driver(
  Street street,
  double s, {
  bool forward = true,
  double turn = 0,
  double fov = 58,
}) {
  final p = street.at(s);
  final dir = forward ? 1.0 : -1.0;
  final lane = street.kind == 'highway'
      ? 4.5
      : (street.data['lanes']! as List)[1] == 0
      ? 0.0
      : (street.data['lane']! as double) / 2;
  final a = turn * math.pi / 180;
  var hx = p.hx * dir, hz = p.hz * dir;
  // Keeping left: to the left of the way it goes.
  final x = p.x + hz * lane, z = p.z - hx * lane;
  final tx = hx * math.cos(a) - hz * math.sin(a),
      tz = hx * math.sin(a) + hz * math.cos(a);
  hx = tx;
  hz = tz;
  final ahead = street.at((s + dir * 12).clamp(0, street.length));
  final pitch = math.atan2(ahead.y - p.y, 12) * 0.6 + 0.05;
  return Camera(yaw: math.atan2(-hx, -hz), pitch: pitch, fov: fov, near: 0.3)
    ..position = Vector3(x, p.y + 1.15, z);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the views', () async {
    final f = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
    if (f.existsSync()) {
      await (FontLoader('Inter')
            ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
          .load();
    }
    final gpu = await GpuRenderer.prepare();
    // ignore: avoid_print
    print(gpu ? 'GPU renderer' : 'Classic: ${GpuRenderer.unavailableReason}');
    final renderer = GpuRenderer();
    final net = Network();
    final land = Land(net);
    final world = buildWorld(net, land);
    Scene scene({bool dusk = false}) => Scene(
      sky: dusk ? 0xFF4B4FA6 : 0xFF58AEEF,
      skyHorizon: dusk ? 0xFFFFB07A : 0xFFD5EEFB,
      ambient: dusk ? 0xFF8A6E86 : 0xFFB4BAC8,
      sunDirection: dusk ? Vector3(0.9, -0.28, 0.1) : Vector3(-0.45, -1, 0.35),
      sunColor: dusk ? 0xFFFFA860 : 0xFFFFF4DC,
      fogColor: dusk ? 0xFFF2A07E : 0xFFCFEAFA,
      fogNear: 160,
      fogFar: 620,
    )..root.add(world);

    final s = net.streets;
    final views = <(String, Camera, bool)>[
      (
        '1. The avenue going down to the sea, at the top of the drop: blossom trees, the seafront, the islet at the end',
        driver(s['avenue']!, s['avenue']!.length - 6, forward: false, fov: 50),
        false,
      ),
      (
        '2. The highway on the viaduct going east: the tunnel mouth in the rock, the peak, the town down on the right',
        driver(s['highway']!, s['highway']!.nearest(-40, -90).$1, fov: 50),
        false,
      ),
      (
        '3. Out of the tunnel at the cape: the sea ahead, the lighthouse, the cliff on the right, the boards of the cape bend',
        driver(
          s['highway']!,
          s['highway']!.nearest(211, -4).$1,
          turn: 3,
          fov: 46,
        ),
        false,
      ),
      (
        '4. The pass, cedar climb: trunks on both sides, the hairpin ahead',
        driver(s['pass']!, s['pass']!.nearest(102.5, 8).$1),
        false,
      ),
      (
        '5. The pass going down at dusk, top leg: the town, the glass tower and the bay below',
        driver(s['pass']!, s['pass']!.nearest(164, 50).$1, turn: -10),
        true,
      ),
      (
        '6. The seafront going east: palms and the bay, shop fronts, the lighthouse on the cape at the end',
        driver(s['coast']!, s['coast']!.nearest(-128, 106).$1, forward: false),
        false,
      ),
    ];
    const vw = 1040, vh = 600, pad = 18.0, cap = 30.0;
    const w = vw * 2 + pad * 3, h = (vh + cap) * 3 + pad * 4 + 44;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawRect(
      const ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFFFBF4E6),
    );
    void text(String t, double x, double y, double size) {
      final pb =
          ui.ParagraphBuilder(
              ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
            )
            ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF2B2740)))
            ..addText(t);
      c.drawParagraph(
        pb.build()..layout(const ui.ParagraphConstraints(width: w - 40)),
        ui.Offset(x, y),
      );
    }

    text(
      'THE FIRST MAP from the driver\'s seat: the plan blocked out from its own data (land, roads, blocks, cones). Shapes and sight lines only, no dressing.',
      pad,
      14,
      17,
    );
    for (final (i, v) in views.indexed) {
      final img = await renderer.renderImage(
        scene(dusk: v.$3),
        v.$2,
        RenderOptions.clean.copyWith(drawDistance: 900),
        width: vw,
        height: vh,
      );
      final x = pad + (i % 2) * (vw + pad),
          y = 44 + pad + (i ~/ 2) * (vh + cap + pad);
      c.drawImage(img, ui.Offset(x, y), ui.Paint());
      text(v.$1, x + 2, y + vh + 6, 15);
    }
    final out = await rec.endRecording().toImage(w.round(), h.round());
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/world_views.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
