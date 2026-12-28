// EXPERIMENT sheets: four battle effects in 3D (vfx_kit's experimental
// fx3d.dart) drawn by engine3d from a game camera, next to the 2D
// flipbooks they stand beside.
//
//   cd apps/character_creator
//   flutter test tool/vfx3d_sheet_test.dart --dart-define=OUT=../../review/effects
//
// Writes OUT/voxel.png (each effect as voxel cubes: a big frame and six
// small ones through its run) and OUT/compare_3d.png (each effect at two
// moments, one row each: 2D flipbook on a camera-facing quad | voxels |
// low-poly shapes | 3D particle quads). Prints the time and triangles a
// frame of each.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/experimental.dart';
import 'package:vfx_kit/vfx_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/vfx3d');
const _cell = 0.06;
const _bg = 0xFF101218;

/// The flipbook each 3D effect is compared with, and where its pivot goes.
final _flat = <Fx3dKind, (VfxEffect, Vector3)>{
  Fx3dKind.lightning: (lightningStrike, Vector3(0, 0, 0)),
  Fx3dKind.fireBurst: (spikeBurst, Vector3(0, 1.15, 0.35)),
  Fx3dKind.iceShards: (vapeIce, Vector3(0, 0.95, 0)),
  Fx3dKind.magicCircle: (castCircle, Vector3(0, 0, 0)),
};

/// Camera: a battle camera a little above, three-quarters on.
Camera _camera() {
  final cam = Camera(yaw: 0.5, pitch: -0.3, fov: 38, near: 0.05);
  cam.position = Vector3(0, 1.0, 0) - cam.forward * 5.2;
  return cam;
}

class _Kit {
  _Kit(this.levels, this.glows, this.floor);

  /// Plain white textures with alpha (see-through glow), by opacity.
  final Map<double, ui.Image> levels;

  /// Round soft glows (particle quads), by opacity.
  final Map<double, ui.Image> glows;
  final ui.Image floor;

  static const steps = [0.15, 0.3, 0.5, 0.75];

  static double step(double o) =>
      steps.reduce((a, b) => (o - a).abs() < (o - b).abs() ? a : b);

  static Future<_Kit> make() async {
    final levels = <double, ui.Image>{}, glows = <double, ui.Image>{};
    for (final s in steps) {
      final a = (s * 255).round();
      levels[s] = await imageFromArgb(
        Uint32List(4)..fillRange(0, 4, (a << 24) | (a << 16) | (a << 8) | a),
        2,
        2,
      );
      const n = 16;
      final px = Uint32List(n * n);
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          final dx = (x + 0.5) / n * 2 - 1, dy = (y + 0.5) / n * 2 - 1;
          final d = math.sqrt(dx * dx + dy * dy);
          final g = d >= 1 ? 0.0 : math.pow(1 - d, 1.6).toDouble();
          final v = (g * math.min(1, s * 1.6) * 255).round();
          px[y * n + x] = (v << 24) | (v << 16) | (v << 8) | v;
        }
      }
      glows[s] = await imageFromArgb(px, n, n);
    }
    final floor = await checkerTexture(0xFF2A2E36, 0xFF30353E, cells: 2);
    return _Kit(levels, glows, floor);
  }
}

/// Builds a mesh from triangles: 9 coordinates, 3 colours, 6 uvs each.
Mesh _mesh(List<(List<double>, List<int>, List<double>)> tris) {
  final n = tris.length * 3;
  final pos = Float32List(n * 3), nrm = Float32List(n * 3);
  final uv = Float32List(n * 2), col = Uint32List(n);
  final idx = Uint32List(n);
  for (final (t, (p, c, u)) in tris.indexed) {
    final ax = p[3] - p[0], ay = p[4] - p[1], az = p[5] - p[2];
    final bx = p[6] - p[0], by = p[7] - p[1], bz = p[8] - p[2];
    var nx = ay * bz - az * by, ny = az * bx - ax * bz, nz = ax * by - ay * bx;
    final l = math.sqrt(nx * nx + ny * ny + nz * nz) + 1e-12;
    nx /= l;
    ny /= l;
    nz /= l;
    for (var k = 0; k < 3; k++) {
      final v = t * 3 + k;
      pos.setRange(v * 3, v * 3 + 3, p, k * 3);
      nrm
        ..[v * 3] = nx
        ..[v * 3 + 1] = ny
        ..[v * 3 + 2] = nz;
      uv
        ..[v * 2] = u[k * 2]
        ..[v * 2 + 1] = u[k * 2 + 1];
      col[v] = c[k] | 0xFF000000;
      idx[v] = v;
    }
  }
  return Mesh(positions: pos, normals: nrm, uvs: uv, indices: idx, colors: col);
}

const _mid = [0.5, 0.5, 0.5, 0.5, 0.5, 0.5];

/// Voxels as one mesh of cubes: faces between filled cells are left out,
/// each side shaded a step darker than the top (glowing blocks).
Node _voxelNode(List<Fx3dVoxel> vox) {
  final filled = {for (final v in vox) (v.i, v.j, v.k)};
  final tris = <(List<double>, List<int>, List<double>)>[];
  int shade(int c, double f) {
    int ch(int s) => (((c >> s) & 0xFF) * f).round().clamp(0, 255) << s;
    return ch(16) | ch(8) | ch(0);
  }

  // Each face: neighbour offset, origin corner, du, dv (du x dv = outward).
  const faces = [
    ((0, 1, 0), [0.0, 1, 0], [0.0, 0, 1], [1.0, 0, 0], 1.0),
    ((0, -1, 0), [0.0, 0, 0], [1.0, 0, 0], [0.0, 0, 1], 0.45),
    ((1, 0, 0), [1.0, 0, 0], [0.0, 1, 0], [0.0, 0, 1], 0.78),
    ((-1, 0, 0), [0.0, 0, 0], [0.0, 0, 1], [0.0, 1, 0], 0.66),
    ((0, 0, 1), [0.0, 0, 1], [1.0, 0, 0], [0.0, 1, 0], 0.86),
    ((0, 0, -1), [0.0, 0, 0], [0.0, 1, 0], [1.0, 0, 0], 0.6),
  ];
  for (final v in vox) {
    final x0 = (v.i - 0.5) * _cell, y0 = (v.j - 0.5) * _cell;
    final z0 = (v.k - 0.5) * _cell;
    for (final ((di, dj, dk), o, du, dv, f) in faces) {
      if (filled.contains((v.i + di, v.j + dj, v.k + dk))) continue;
      List<double> at(double a, double b) => [
        for (var q = 0; q < 3; q++)
          [x0, y0, z0][q] + (o[q] + du[q] * a + dv[q] * b) * _cell,
      ];
      final c = shade(v.argb, f);
      final p0 = at(0, 0), p1 = at(1, 0), p2 = at(0, 1), p3 = at(1, 1);
      tris.add(([...p0, ...p1, ...p2], [c, c, c], _mid));
      tris.add(([...p1, ...p3, ...p2], [c, c, c], _mid));
    }
  }
  return Node(mesh: _mesh(tris), material: Surface(lit: false, fogged: false));
}

/// The shape triangles, one node per kind of surface (lit crystal, solid
/// glow, each see-through step).
Node _shapesNode(List<Fx3dTri> tris, _Kit kit) {
  final groups = <String, List<(List<double>, List<int>, List<double>)>>{};
  for (final t in tris) {
    final key = t.lit
        ? 'lit'
        : t.opacity >= 0.95
        ? 'solid'
        : '${_Kit.step(t.opacity)}';
    (groups[key] ??= []).add((t.p, t.colours, _mid));
  }
  final root = Node();
  for (final e in groups.entries) {
    final see = double.tryParse(e.key);
    root.add(
      Node(
        mesh: _mesh(e.value),
        material: Surface(
          lit: e.key == 'lit',
          doubleSided: true,
          fogged: false,
          texture: see == null ? null : kit.levels[see],
        ),
      ),
    );
  }
  return root;
}

/// The points as camera-facing soft glow quads (3D particles).
Node _quadsNode(List<Fx3dPoint> pts, Camera cam, _Kit kit) {
  final (right, up) = _axes(cam);
  final groups = <double, List<(List<double>, List<int>, List<double>)>>{};
  for (final p in pts) {
    final a = ((p.argb >> 24) & 0xFF) / 255;
    if (a < 0.08) continue;
    final s = p.size * 2.6;
    final c = Vector3(p.x, p.y, p.z);
    List<double> at(double u, double v) {
      final w = c + right * (u * s) + up * (v * s);
      return [w.x, w.y, w.z];
    }

    final col = p.argb & 0xFFFFFF;
    final g = groups[_Kit.step(a)] ??= [];
    g.add((
      [...at(-1, -1), ...at(1, -1), ...at(1, 1)],
      [col, col, col],
      [0, 1, 1, 1, 1, 0],
    ));
    g.add((
      [...at(-1, -1), ...at(1, 1), ...at(-1, 1)],
      [col, col, col],
      [0, 1, 1, 0, 0, 0],
    ));
  }
  final root = Node(depthBias: 0.05);
  for (final e in groups.entries) {
    root.add(
      Node(
        mesh: _mesh(e.value),
        material: Surface(
          lit: false,
          doubleSided: true,
          fogged: false,
          texture: kit.glows[e.key],
        ),
      ),
    );
  }
  return root;
}

(Vector3, Vector3) _axes(Camera cam) {
  final f = cam.forward;
  final right = f.cross(Vector3(0, 1, 0))..normalize();
  final up = right.cross(f)..normalize();
  return (right, up);
}

/// A flipbook frame on a camera-facing quad, its pivot at [anchor].
Future<Node> _flatNode(
  VfxEffect fx,
  Vector3 anchor,
  double t,
  Camera cam,
) async {
  final f = renderFrame(fx, t, size: 64, room: true);
  final px = Uint32List(f.width * f.height);
  for (var i = 0; i < px.length; i++) {
    final a = f.rgba[i * 4 + 3];
    int pm(int c) => c * a ~/ 255;
    px[i] =
        (a << 24) |
        (pm(f.rgba[i * 4]) << 16) |
        (pm(f.rgba[i * 4 + 1]) << 8) |
        pm(f.rgba[i * 4 + 2]);
  }
  final tex = await imageFromArgb(px, f.width, f.height);
  final (right, up) = _axes(cam);
  final b = fx.frameMetres;
  List<double> at(double u, double v) {
    final w =
        anchor +
        right * ((u - fx.framePivotX) * b) +
        up * ((fx.framePivotY - v) * b);
    return [w.x, w.y, w.z];
  }

  const white = [0xFFFFFF, 0xFFFFFF, 0xFFFFFF];
  return Node(
    depthBias: 1.2,
    mesh: _mesh([
      ([...at(0, 1), ...at(1, 1), ...at(1, 0)], white, [0, 1, 1, 1, 1, 0]),
      ([...at(0, 1), ...at(1, 0), ...at(0, 0)], white, [0, 1, 1, 0, 0, 0]),
    ]),
    material: Surface(
      lit: false,
      doubleSided: true,
      fogged: false,
      texture: tex,
    ),
  );
}

/// The stage: a dark stone floor and a plain stand-in for the target.
Scene _stage(_Kit kit, Node effect) {
  final scene = Scene(
    sky: _bg,
    ambient: 0xFF60687A,
    sunDirection: Vector3(-0.5, -1, -0.4),
    fogColor: _bg,
    fogNear: 30,
    fogFar: 60,
  );
  scene.root
    ..add(
      Node(
        mesh: planeMesh(7, 7, split: 14, tile: 7),
        material: Surface(texture: kit.floor),
        layer: -1,
      ),
    )
    ..add(
      Node(
        mesh: cylinderMesh(0.2, 1.42, segments: 10),
        material: Surface(color: 0xFF4A4E5C),
      ),
    )
    ..add(
      Node(
        mesh: sphereMesh(0.15, segments: 10, rings: 6),
        material: Surface(color: 0xFF4A4E5C),
        position: Vector3(0, 1.6, 0),
      ),
    )
    ..add(effect);
  return scene;
}

enum _Way { flat, voxel, shapes, quads }

final _r = Renderer();

/// One picture of [k] at fraction [f] of its run, drawn [way].
Future<(ui.Image, double, int)> _shot(
  _Kit kit,
  Fx3dKind k,
  double f,
  _Way way,
  int w,
  int h,
) async {
  final cam = _camera();
  final t = f * fx3dDuration(k);
  final watch = Stopwatch()..start();
  final Node node;
  switch (way) {
    case _Way.flat:
      final (fx, at) = _flat[k]!;
      node = await _flatNode(fx, at, f * fx.duration, cam);
    case _Way.voxel:
      node = _voxelNode(voxelize(fx3dPoints(k, t), cell: _cell));
    case _Way.shapes:
      node = _shapesNode(fx3dShapes(k, t), kit);
    case _Way.quads:
      node = _quadsNode(fx3dPoints(k, t), cam, kit);
  }
  final build = watch.elapsedMicroseconds / 1000;
  var tris = 0;
  node.visit(Matrix4.identity(), (n, _) => tris += n.mesh?.triangleCount ?? 0);
  final img = await _r.renderImage(
    _stage(kit, node),
    cam,
    const RenderOptions(),
    width: w,
    height: h,
  );
  return (img, build + _r.stats.ms, tris);
}

Future<void> _save(ui.Image img, String name) async {
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name')
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

Future<ui.Image> _compose(int w, int h, void Function(ui.Canvas) draw) {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  c.drawRect(
    ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF07080B),
  );
  draw(c);
  return rec.endRecording().toImage(w, h);
}

void _put(ui.Canvas c, ui.Image img, double x, double y) =>
    c.drawImage(img, ui.Offset(x, y), ui.Paint());

/// The moment each effect is shown big (fraction of its run).
const _hero = {
  Fx3dKind.lightning: 0.06,
  Fx3dKind.fireBurst: 0.3,
  Fx3dKind.iceShards: 0.45,
  Fx3dKind.magicCircle: 0.2,
};

const _compareAt = {
  Fx3dKind.lightning: [0.06, 0.4],
  Fx3dKind.fireBurst: [0.2, 0.6],
  Fx3dKind.iceShards: [0.4, 0.75],
  Fx3dKind.magicCircle: [0.1, 0.6],
};

void main() {
  test('voxel and 3D effect sheets', () async {
    final kit = await _Kit.make();
    const g = 6;

    // voxel.png: a big frame, then six small ones in two rows of three.
    const bw = 480, bh = 360, sw = 240, sh = 180;
    final rows = <Fx3dKind, (ui.Image, List<ui.Image>)>{};
    for (final k in Fx3dKind.values) {
      final (hero, _, _) = await _shot(kit, k, _hero[k]!, _Way.voxel, bw, bh);
      final strip = <ui.Image>[];
      for (var i = 0; i < 6; i++) {
        final (img, _, _) = await _shot(
          kit,
          k,
          (i + 0.5) / 6,
          _Way.voxel,
          sw,
          sh,
        );
        strip.add(img);
      }
      rows[k] = (hero, strip);
    }
    final vox = await _compose(bw + 3 * sw + 5 * g, 4 * bh + 5 * g, (c) {
      for (final (r, (hero, strip)) in rows.values.indexed) {
        final y = g + r * (bh + g).toDouble();
        _put(c, hero, g.toDouble(), y);
        for (final (i, s) in strip.indexed) {
          _put(
            c,
            s,
            (2 * g + bw + (i % 3) * (sw + g)).toDouble(),
            y + (i ~/ 3) * sh,
          );
        }
      }
    });
    await _save(vox, 'voxel.png');

    // compare_3d.png: 2D | voxel | shapes | particles, two moments each.
    const cw = 320, ch = 240;
    final cells = <List<ui.Image>>[];
    final cost = <String, List<(double, int)>>{};
    for (final k in Fx3dKind.values) {
      for (final f in _compareAt[k]!) {
        final row = <ui.Image>[];
        for (final way in _Way.values) {
          final (img, ms, tris) = await _shot(kit, k, f, way, cw, ch);
          row.add(img);
          (cost['${k.name} ${way.name}'] ??= []).add((ms, tris));
        }
        cells.add(row);
      }
    }
    final cmp = await _compose(4 * cw + 5 * g, cells.length * (ch + g) + g, (
      c,
    ) {
      for (final (r, row) in cells.indexed) {
        for (final (i, img) in row.indexed) {
          _put(
            c,
            img,
            (g + i * (cw + g)).toDouble(),
            (g + r * (ch + g)).toDouble(),
          );
        }
      }
    });
    await _save(cmp, 'compare_3d.png');

    // Cost a frame at a game's size (640x480), over each whole run.
    for (final k in Fx3dKind.values) {
      for (final way in _Way.values.skip(1)) {
        var worst = 0.0, most = 0, sum = 0.0;
        for (var i = 0; i < 12; i++) {
          final (img, ms, tris) = await _shot(
            kit,
            k,
            (i + 0.5) / 12,
            way,
            640,
            480,
          );
          img.dispose();
          worst = math.max(worst, ms);
          most = math.max(most, tris);
          sum += ms;
        }
        // ignore: avoid_print
        print(
          'COST ${k.name} ${way.name}: avg ${(sum / 12).toStringAsFixed(1)} ms, '
          'worst ${worst.toStringAsFixed(1)} ms, up to $most triangles',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
