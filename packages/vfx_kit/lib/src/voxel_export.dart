// Voxel effect files for game engines: `<name>.voxel.glb` (one node of
// merged cubes per frame, flipped by a stepped scale animation, unlit
// vertex-coloured material), `<name>.vox` (MagicaVoxel: one model per
// frame, side by side) and `<name>.voxel.json` (timing and placing).
// Format notes: apps/character_creator/EXPORTS.md, "Voxel effects".
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'effect.dart';
import 'light.dart';
import 'voxel.dart';

/// The sidecar of a voxel effect.
Map<String, Object?> voxelSidecar(
  VfxEffect fx,
  List<VoxelFrame> frames,
  List<VoxelMesh> meshes,
) => {
  'format': 'vfx-voxel/1',
  'name': fx.name,
  'glb': '${fx.name}.voxel.glb',
  'vox': '${fx.name}.vox',
  'frameCount': frames.length,
  if (fx.ending > 0) 'endingFrames': fx.ending,
  'fps': fx.fps,
  'loop': fx.loop,
  if (fx.loop) 'seamless': fx.seamless,
  if (fx.tile) 'tile': _tile(fx),
  'cellMetres': frames.isEmpty ? voxelCell(fx) : frames.first.cell,
  'anchor': fx.anchorName,
  if (fx.reachMetres != null) 'reachMetres': fx.reachMetres,
  if (fx.travelSeconds != null) 'travelSeconds': fx.travelSeconds,
  if (fx.aimDegrees != null) 'aim': '+x',
  'axes': 'metres, +y up, +x right (aimed effects point along +x), +z toward the camera, origin at the anchor',
  'material': 'unlit, vertex colours (shading baked)',
  // (What takes the scene's light: EXPORTS.md, Effects: Light.)
  'light': pictureLight(fx).name,
  'materials': {
    for (final m in _materials(fx).entries) m.key: {'light': m.value},
  },
  'frames': [
    for (final (i, f) in frames.indexed)
      {'voxels': f.length, 'triangles': meshes[i].triangleCount},
  ],
};

/// The .glb's materials, in order, and how each is lit. Of an effect that
/// partly glows, the cubes that take the scene's light have their own.
Map<String, String> _materials(VfxEffect fx) => switch (pictureLight(fx)) {
  PictureLight.mixed => {
    'voxel_glow': EffectLight.glow.name,
    'voxel_scene': EffectLight.scene.name,
  },
  final one => {'voxel_glow': one.name},
};

/// A tile effect's cube: where it is and how big, for laying copies side
/// by side, stacked and one behind another.
Map<String, Object?> _tile(VfxEffect fx) {
  final (lo, n) = voxelTileCells(fx);
  final cell = voxelCell(fx);
  return {
    'cells': n,
    'metres': n * cell,
    'min': [for (final v in lo) (v - 0.5) * cell],
    'wraps': fx.strip
        ? 'x and z: a ground strip; copies laid side by side and one behind '
              'another meet without seams (y does not wrap: lay it once, on '
              'the ground)'
        : 'x, y and z: cubes laid side by side, stacked and one behind '
              'another meet without seams',
  };
}

// ---- glb ----------------------------------------------------------------------------

/// An sRGB byte as a linear 16-bit channel.
final _linear = Uint16List.fromList([
  for (var v = 0; v < 256; v++)
    (65535 *
            (v / 255 <= 0.04045
                ? v / 255 / 12.92
                : math.pow((v / 255 + 0.055) / 1.055, 2.4)))
        .round(),
]);

class _Bin {
  final bytes = BytesBuilder();
  final views = <Map<String, Object?>>[];
  final accessors = <Map<String, Object?>>[];

  void _pad() {
    while (bytes.length % 4 != 0) {
      bytes.addByte(0);
    }
  }

  int _view(Uint8List data, {int? target}) {
    _pad();
    views.add({
      'buffer': 0,
      'byteOffset': bytes.length,
      'byteLength': data.length,
      'target': ?target,
    });
    bytes.add(data);
    return views.length - 1;
  }

  int floats(Float32List v, String type, {bool bounds = false, int? target}) {
    final n = type == 'VEC3'
        ? 3
        : type == 'VEC4'
        ? 4
        : 1;
    final view = _view(
      v.buffer.asUint8List(v.offsetInBytes, v.lengthInBytes),
      target: target,
    );
    final acc = <String, Object?>{
      'bufferView': view,
      'componentType': 5126,
      'count': v.length ~/ n,
      'type': type,
    };
    if (bounds) {
      final lo = List.filled(n, double.infinity),
          hi = List.filled(n, -double.infinity);
      for (var i = 0; i < v.length; i++) {
        lo[i % n] = math.min(lo[i % n], v[i]);
        hi[i % n] = math.max(hi[i % n], v[i]);
      }
      acc['min'] = lo;
      acc['max'] = hi;
    }
    accessors.add(acc);
    return accessors.length - 1;
  }

  /// glTF vertex colours are linear: the voxels' sRGB colours written
  /// decoded, 16 bits a channel (`UNSIGNED_SHORT`, normalized) so dark
  /// colours keep every step; alpha as it is.
  int colours(Uint32List argb) {
    final b = Uint16List(argb.length * 4);
    for (var i = 0; i < argb.length; i++) {
      final c = argb[i];
      b[i * 4] = _linear[(c >> 16) & 0xFF];
      b[i * 4 + 1] = _linear[(c >> 8) & 0xFF];
      b[i * 4 + 2] = _linear[c & 0xFF];
      b[i * 4 + 3] = ((c >> 24) & 0xFF) * 257;
    }
    final view = _view(b.buffer.asUint8List(), target: 34962);
    accessors.add({
      'bufferView': view,
      'componentType': 5123,
      'normalized': true,
      'count': argb.length,
      'type': 'VEC4',
    });
    return accessors.length - 1;
  }

  int indices(Uint32List v) {
    final view = _view(
      v.buffer.asUint8List(v.offsetInBytes, v.lengthInBytes),
      target: 34963,
    );
    accessors.add({
      'bufferView': view,
      'componentType': 5125,
      'count': v.length,
      'type': 'SCALAR',
    });
    return accessors.length - 1;
  }
}

/// The `.voxel.glb` of [fx]: a root node with one child per frame (empty
/// frames have no mesh), the animation `play` showing each in turn.
Uint8List encodeVoxelGlb(VfxEffect fx, List<VoxelMesh> meshes) {
  final bin = _Bin();
  final gMeshes = <Map<String, Object?>>[];
  final nodes = <Map<String, Object?>>[
    {
      'name': fx.name,
      'children': [for (var i = 0; i < meshes.length; i++) i + 1],
      'extras': {
        'fps': fx.fps,
        if (fx.ending > 0) 'endingFrames': fx.ending,
        'loop': fx.loop,
        if (fx.loop) 'seamless': fx.seamless,
        if (fx.tile) 'tile': _tile(fx),
        'anchor': fx.anchorName,
      },
    },
  ];
  for (final (i, m) in meshes.indexed) {
    final node = <String, Object?>{
      'name': '${fx.name}_${i.toString().padLeft(3, '0')}',
      'scale': i == 0 ? [1, 1, 1] : [0, 0, 0],
    };
    if (m.triangleCount > 0) {
      final attributes = {
        'POSITION': bin.floats(
          m.positions,
          'VEC3',
          bounds: true,
          target: 34962,
        ),
        'NORMAL': bin.floats(m.normals, 'VEC3', target: 34962),
        'COLOR_0': bin.colours(m.colours),
      };
      gMeshes.add({
        'name': node['name'],
        'primitives': [
          for (final (from, to, material) in [
            if (m.glowFrom case final f?) ...[
              (0, f, 1),
              (f, m.indices.length, 0),
            ] else
              (0, m.indices.length, 0),
          ])
            if (to > from)
              {
                'attributes': attributes,
                'indices': bin.indices(
                  Uint32List.sublistView(m.indices, from, to),
                ),
                'material': material,
              },
        ],
      });
      node['mesh'] = gMeshes.length - 1;
    }
    nodes.add(node);
  }
  // Stepped scale keys: each frame is shown for its 1/fps seconds.
  final samplers = <Map<String, Object?>>[],
      channels = <Map<String, Object?>>[];
  final dt = 1 / fx.fps;
  for (var i = 0; i < meshes.length; i++) {
    final times = i == 0 ? <double>[0, dt] : <double>[0, i * dt, (i + 1) * dt];
    final vals = i == 0
        ? <double>[1, 1, 1, 0, 0, 0]
        : <double>[0, 0, 0, 1, 1, 1, 0, 0, 0];
    final input = bin.floats(
      Float32List.fromList(times),
      'SCALAR',
      bounds: true,
    );
    final output = bin.floats(Float32List.fromList(vals), 'VEC3');
    samplers.add({'input': input, 'output': output, 'interpolation': 'STEP'});
    channels.add({
      'sampler': i,
      'target': {'node': i + 1, 'path': 'scale'},
    });
  }
  final binBytes = bin.bytes.takeBytes();
  final json = <String, Object?>{
    'asset': {'version': '2.0', 'generator': 'vfx_kit voxel effects'},
    'extensionsUsed': ['KHR_materials_unlit'],
    'scene': 0,
    'scenes': [
      {
        'nodes': [0],
      },
    ],
    'nodes': nodes,
    if (gMeshes.isNotEmpty) 'meshes': gMeshes,
    'materials': [
      for (final m in _materials(fx).entries)
        {
          'name': m.key,
          'pbrMetallicRoughness': {
            'baseColorFactor': [1, 1, 1, 1],
            'metallicFactor': 0,
            'roughnessFactor': 1,
          },
          'extensions': {'KHR_materials_unlit': <String, Object?>{}},
          'extras': {'light': m.value},
        },
    ],
    'animations': [
      {'name': 'play', 'samplers': samplers, 'channels': channels},
    ],
    'buffers': [
      {'byteLength': binBytes.length},
    ],
    'bufferViews': bin.views,
    'accessors': bin.accessors,
  };
  var jsonBytes = utf8.encode(jsonEncode(json));
  final jPad = (4 - jsonBytes.length % 4) % 4;
  final bPad = (4 - binBytes.length % 4) % 4;
  final total = 12 + 8 + jsonBytes.length + jPad + 8 + binBytes.length + bPad;
  final out = BytesBuilder();
  void u32(int v) => out.add(
    (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List(),
  );
  u32(0x46546C67);
  u32(2);
  u32(total);
  u32(jsonBytes.length + jPad);
  u32(0x4E4F534A);
  out.add(jsonBytes);
  out.add(List.filled(jPad, 0x20));
  u32(binBytes.length + bPad);
  u32(0x004E4942);
  out.add(binBytes);
  out.add(List.filled(bPad, 0));
  return out.takeBytes();
}

// ---- vox (MagicaVoxel) -----------------------------------------------------------------------

/// The `.vox` of [fx]: one model per frame on a shared grid, laid side by
/// side along x; up to 255 colours (nearest kept colour when more).
Uint8List encodeVox(VfxEffect fx, List<VoxelFrame> frames) {
  // Shared bounds.
  final lo = [1 << 20, 1 << 20, 1 << 20],
      hi = [-(1 << 20), -(1 << 20), -(1 << 20)];
  final count = <int, int>{};
  for (final f in frames) {
    for (var n = 0; n < f.length; n++) {
      for (var a = 0; a < 3; a++) {
        lo[a] = math.min(lo[a], f.ijk[n * 3 + a]);
        hi[a] = math.max(hi[a], f.ijk[n * 3 + a]);
      }
      count[f.colours[n]] = (count[f.colours[n]] ?? 0) + 1;
    }
  }
  if (count.isEmpty) {
    for (var a = 0; a < 3; a++) {
      lo[a] = 0;
      hi[a] = 0;
    }
  }
  // Palette: the most used colours, every other to its nearest.
  final byUse = count.keys.toList()
    ..sort((a, b) => count[b]!.compareTo(count[a]!));
  final pal = byUse.take(255).toList();
  int dist(int a, int b) {
    int d(int s) => ((a >> s) & 0xFF) - ((b >> s) & 0xFF);
    return d(16) * d(16) + d(8) * d(8) + d(0) * d(0);
  }

  final index = <int, int>{};
  for (final c in count.keys) {
    var best = 0;
    for (var i = 1; i < pal.length; i++) {
      if (dist(c, pal[i]) < dist(c, pal[best])) best = i;
    }
    index[c] = best + 1;
  }
  // Our (i, j up, k toward camera) -> vox (x, y, z up).
  final sx = hi[0] - lo[0] + 1, sy = hi[2] - lo[2] + 1, sz = hi[1] - lo[1] + 1;
  if (sx > 256 || sy > 256 || sz > 256) {
    throw StateError('${fx.name}: voxel grid $sx x $sy x $sz is over 256');
  }

  final body = BytesBuilder();
  void chunk(String id, Uint8List content) {
    body.add(ascii.encode(id));
    body.add(_i32(content.length));
    body.add(_i32(0));
    body.add(content);
  }

  for (final f in frames) {
    chunk('SIZE', Uint8List.fromList([..._i32(sx), ..._i32(sy), ..._i32(sz)]));
    final xyzi = BytesBuilder()..add(_i32(f.length));
    for (var n = 0; n < f.length; n++) {
      xyzi.add([
        f.ijk[n * 3] - lo[0],
        hi[2] - f.ijk[n * 3 + 2],
        f.ijk[n * 3 + 1] - lo[1],
        index[f.colours[n]]!,
      ]);
    }
    chunk('XYZI', xyzi.takeBytes());
  }
  // Scene: root transform -> group -> (transform -> shape) per frame.
  Uint8List dict(Map<String, String> d) {
    final b = BytesBuilder()..add(_i32(d.length));
    for (final e in d.entries) {
      b.add(_i32(e.key.length));
      b.add(ascii.encode(e.key));
      b.add(_i32(e.value.length));
      b.add(ascii.encode(e.value));
    }
    return b.takeBytes();
  }

  Uint8List trn(int id, int child, Map<String, String> frame) =>
      Uint8List.fromList([
        ..._i32(id),
        ...dict({}),
        ..._i32(child),
        ..._i32(-1),
        ..._i32(-1),
        ..._i32(1),
        ...dict(frame),
      ]);
  chunk('nTRN', trn(0, 1, {}));
  chunk(
    'nGRP',
    Uint8List.fromList([
      ..._i32(1),
      ...dict({}),
      ..._i32(frames.length),
      for (var m = 0; m < frames.length; m++) ..._i32(2 + 2 * m),
    ]),
  );
  for (var m = 0; m < frames.length; m++) {
    chunk('nTRN', trn(2 + 2 * m, 3 + 2 * m, {'_t': '${m * (sx + 2)} 0 0'}));
    chunk(
      'nSHP',
      Uint8List.fromList([
        ..._i32(3 + 2 * m),
        ...dict({}),
        ..._i32(1),
        ..._i32(m),
        ...dict({}),
      ]),
    );
  }
  final rgba = Uint8List(256 * 4);
  for (final (i, c) in pal.indexed) {
    rgba[i * 4] = (c >> 16) & 0xFF;
    rgba[i * 4 + 1] = (c >> 8) & 0xFF;
    rgba[i * 4 + 2] = c & 0xFF;
    rgba[i * 4 + 3] = 255;
  }
  chunk('RGBA', rgba);

  final children = body.takeBytes();
  return Uint8List.fromList([
    ...ascii.encode('VOX '),
    ..._i32(150),
    ...ascii.encode('MAIN'),
    ..._i32(0),
    ..._i32(children.length),
    ...children,
  ]);
}

Uint8List _i32(int v) =>
    (ByteData(4)..setInt32(0, v, Endian.little)).buffer.asUint8List();

/// Writes `<name>.voxel.glb`, `<name>.vox` and `<name>.voxel.json` into
/// [dir]; returns the .glb.
File exportVoxelEffect(
  VfxEffect fx,
  String dir, {
  List<VoxelFrame>? frames,
  List<VoxelMesh>? meshes,
}) {
  frames ??= voxelFrames(fx);
  meshes ??= [for (final f in frames) voxelMesh(f)];
  Directory(dir).createSync(recursive: true);
  final glb = File('$dir/${fx.name}.voxel.glb')
    ..writeAsBytesSync(encodeVoxelGlb(fx, meshes));
  File('$dir/${fx.name}.vox').writeAsBytesSync(encodeVox(fx, frames));
  File('$dir/${fx.name}.voxel.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ')
        .convert(voxelSidecar(fx, frames, meshes)),
  );
  return glb;
}
