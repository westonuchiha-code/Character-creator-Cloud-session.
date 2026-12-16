// Review sheet of the voxel versions of the battle effects (vfx_kit's
// voxel.dart), drawn by engine3d from a battle camera beside a plain
// stand-in for the target, each labelled with its name.
//
//   cd apps/character_creator
//   flutter test tool/vfx_voxel_sheet_test.dart \
//     --dart-define=OUT=../../review/effects/voxel_magic.png
//
// BATCH=n draws voxel batch n (0, the default: magic; voxelBatch in
// vfx_kit); ONLY=name,name just those of it.
// Each effect: its fullest frame big, four moments through its run small.
// Prints voxels, triangles and build/draw time a frame.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart';

const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'build/vfx_voxel/voxel_magic.png',
);
const _flutterRoot = String.fromEnvironment(
  'FLUTTER_ROOT',
  defaultValue: '/opt/flutter',
);
const _only = String.fromEnvironment('ONLY');
const _batch = int.fromEnvironment('BATCH');
const _bg = 0xFF101218;
const _bw = 360, _bh = 270, _sw = 180, _sh = 135, _g = 6, _label = 26;
const _fov = 38.0;

Future<void> _fonts() async {
  const mf = '$_flutterRoot/bin/cache/artifacts/material_fonts';
  final l = FontLoader('Roboto');
  final f = File('$mf/Roboto-Regular.ttf');
  if (f.existsSync()) {
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await l.load();
}

/// Where the effect's pivot goes: the target stands at the origin, casts
/// start to its left and point along +x at it.
Vector3 _pivot(VfxEffect fx) => switch (fx.anchorName) {
  'castPoint' || 'mouth' => Vector3(-2.4, 1.5, 0),
  'hand' => Vector3(0.3, 1.0, 0.2),
  'hips' => Vector3(0, 0.9, 0),
  'chest' => Vector3(0, 1.15, 0.2),
  'head' => Vector3(0, 1.6, 0),
  _ => Vector3(0, 0, 0),
};

Mesh _mesh(VoxelMesh m) {
  final col = Uint32List(m.colours.length);
  for (var i = 0; i < col.length; i++) {
    col[i] = m.colours[i] | 0xFF000000;
  }
  return Mesh(
    positions: m.positions,
    normals: m.normals,
    uvs: Float32List(m.colours.length * 2),
    indices: m.indices,
    colors: col,
  );
}

Scene _stage(ui.Image floor, Node? effect) {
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
        mesh: planeMesh(9, 9, split: 18, tile: 9),
        material: Surface(texture: floor),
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
    );
  if (effect != null) scene.root.add(effect);
  return scene;
}

/// A three-quarter battle camera fitting the target and every frame.
Camera _camera(VfxEffect fx, List<VoxelFrame> frames) {
  final p = _pivot(fx);
  final lo = [-0.4, 0.0, -0.4], hi = [0.4, 1.8, 0.4];
  for (final f in frames) {
    for (var n = 0; n < f.length; n++) {
      for (var a = 0; a < 3; a++) {
        final v = f.ijk[n * 3 + a] * f.cell + [p.x, p.y, p.z][a];
        lo[a] = math.min(lo[a], v);
        hi[a] = math.max(hi[a], v);
      }
    }
  }
  final c = Vector3(
    (lo[0] + hi[0]) / 2,
    (lo[1] + hi[1]) / 2,
    (lo[2] + hi[2]) / 2,
  );
  final r =
      0.5 *
      math.sqrt(
        math.pow(hi[0] - lo[0], 2) +
            math.pow(hi[1] - lo[1], 2) +
            math.pow(hi[2] - lo[2], 2),
      );
  final cam = Camera(yaw: 0.5, pitch: -0.3, fov: _fov, near: 0.05);
  final d = r / math.sin(_fov / 2 * math.pi / 180) * 0.9;
  cam.position = c - cam.forward * d;
  return cam;
}

void main() {
  test('voxel effect sheet', () async {
    await _fonts();
    final floor = await checkerTexture(0xFF2A2E36, 0xFF30353E, cells: 2);
    final r = Renderer();
    final effects = [
      for (final fx in voxelBatch(_batch))
        if (_only.isEmpty || _only.split(',').contains(fx.name)) fx,
    ];
    final cells = <(String, ui.Image, List<ui.Image>)>[];
    for (final fx in effects) {
      final watch = Stopwatch()..start();
      final frames = voxelFrames(fx);
      final meshes = [for (final f in frames) voxelMesh(f)];
      final buildMs = watch.elapsedMilliseconds / frames.length;
      final cam = _camera(fx, frames);
      var hero = 0;
      for (var i = 1; i < frames.length; i++) {
        if (frames[i].length > frames[hero].length) hero = i;
      }
      var drawMs = 0.0, maxTri = 0, maxVox = 0;
      Future<ui.Image> shot(int i, int w, int h) async {
        final m = meshes[i];
        final node = m.triangleCount == 0
            ? null
            : Node(
                mesh: _mesh(m),
                material: Surface(lit: false, fogged: false),
                position: _pivot(fx),
              );
        final img = await r.renderImage(
          _stage(floor, node),
          cam,
          const RenderOptions(),
          width: w,
          height: h,
        );
        drawMs = math.max(drawMs, r.stats.ms);
        maxTri = math.max(maxTri, m.triangleCount);
        maxVox = math.max(maxVox, frames[i].length);
        return img;
      }

      final big = await shot(hero, _bw, _bh);
      final small = <ui.Image>[
        for (var k = 0; k < 4; k++)
          await shot(((k + 0.5) / 4 * frames.length).floor(), _sw, _sh),
      ];
      cells.add((fx.name, big, small));
      // ignore: avoid_print
      print(
        'VOXEL ${fx.name}: ${frames.length} frames, up to $maxVox voxels / '
        '$maxTri triangles, build ${buildMs.toStringAsFixed(1)} ms a frame, '
        'draw up to ${drawMs.toStringAsFixed(1)} ms (640x480 would be more)',
      );
    }

    const cellW = _bw + _g + 2 * _sw + _g, cellH = _label + _bh;
    const cols = 2;
    final rows = (cells.length + cols - 1) ~/ cols;
    const width = cols * cellW + (cols + 1) * _g * 2;
    final height = rows * cellH + (rows + 1) * _g * 2;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width + 0.0, height + 0.0),
        ui.Paint()..color = const ui.Color(0xFF07080B),
      );
    for (final (n, (name, big, small)) in cells.indexed) {
      final x = (2 * _g + (n % cols) * (cellW + 2 * _g)).toDouble();
      final y = (2 * _g + (n ~/ cols) * (cellH + 2 * _g)).toDouble();
      (TextPainter(
        text: TextSpan(
          text: name,
          style: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 17,
            color: Color(0xFFF2F2F4),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout()).paint(c, Offset(x, y + 2));
      c.drawImage(big, Offset(x, y + _label), ui.Paint());
      for (final (k, s) in small.indexed) {
        c.drawImage(
          s,
          Offset(
            x + _bw + _g + (k % 2) * (_sw + _g),
            y + _label + (k ~/ 2) * (_sh + 0.0),
          ),
          ui.Paint(),
        );
      }
    }
    final sheet = await rec.endRecording().toImage(width, height);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    File(_out)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}
