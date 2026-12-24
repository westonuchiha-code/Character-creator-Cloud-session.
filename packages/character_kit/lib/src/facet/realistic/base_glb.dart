// The realistic base as a .glb a game loads: the bare head, neck and
// the top of the shoulders and chest as one mesh, the ears as another,
// skinned to the skeleton's own 'chest', 'neck' and 'head' joints, so it
// sits on a body made for that skeleton and turns with its moves. Hair,
// facial hair, glasses and clothes are later layers and not in it.
import 'dart:convert';
import 'dart:typed_data';

import 'base_paint.dart';
import 'base_shape.dart';
import 'head_glb.dart' show RBin, RealisticHeadSpec, rPng;
import 'head_shape.dart' show RMesh, smooth;

const _jointNames = ['chest', 'neck', 'head'];

/// Which joints a corner follows: (chest, neck, head). The head's corners
/// follow the head; the neck's pass from it to the neck's joint; the
/// shoulders and chest stay with the chest.
(double, double, double) _weights(double x, double y) {
  final head = smooth(-46, 14, y);
  final chest =
      (1 - head) *
      [
        smooth(-52, -100, y),
        smooth(62, 104, x.abs()),
      ].reduce((a, b) => a > b ? a : b);
  return (chest, 1 - head - chest, head);
}

/// What the realistic base's export holds.
class RealisticBaseExport {
  RealisticBaseExport(this.glb, this.triangles);

  /// The file.
  final Uint8List glb;

  /// Triangles a mesh ('mesh_base', 'mesh_ears').
  final Map<String, int> triangles;
}

/// The realistic base, exported. [paintedLight]: the light is the painted
/// one only, as the era did it, and the materials take none of the game's
/// (false: the game's light falls on top of it). [picture]: its picture's
/// size (512; 256 for a console of the time). [stubble]: 0 a clean shave,
/// up to 1 a few days' growth. [fine]: see [paintBase].
RealisticBaseExport exportRealisticBase({
  RealisticHeadSpec spec = const RealisticHeadSpec(),
  bool paintedLight = true,
  int picture = 512,
  double stubble = 0,
  int fine = 2,
}) {
  final bin = RBin();
  final image = bin.image(
    rPng(
      paintBase(size: picture, fine: fine, stubble: stubble),
      picture,
      picture,
    ),
  );
  Map<String, Object?> material(String name, {bool both = false}) => {
    'name': name,
    'pbrMetallicRoughness': {
      'baseColorFactor': [1, 1, 1, 1],
      'baseColorTexture': {'index': 0},
      'metallicFactor': 0,
      'roughnessFactor': 1,
    },
    if (both) 'doubleSided': true,
    if (paintedLight)
      'extensions': {'KHR_materials_unlit': <String, Object?>{}},
  };

  final meshes = <Map<String, Object?>>[];
  final j = spec.joints;
  // The joints: chest > neck > head (nodes 0..2).
  List<double> rel(String a, String? parent) => [
    for (var k = 0; k < 3; k++) j[a]![k] - (parent == null ? 0 : j[parent]![k]),
  ];
  final nodes = <Map<String, Object?>>[
    {
      'name': 'chest',
      'translation': rel('chest', null),
      'children': [1],
    },
    {
      'name': 'neck',
      'translation': rel('neck', 'chest'),
      'children': [2],
    },
    {'name': 'head', 'translation': rel('head', 'neck')},
  ];
  final inverse = bin.floats(
    [
      for (final n in _jointNames) ...[
        1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, //
        -j[n]![0], -j[n]![1], -j[n]![2], 1,
      ],
    ],
    'MAT4',
    target: null,
  );
  final roots = <int>[0];
  final triangles = <String, int>{};
  void add(RMesh m, int mat, {bool headOnly = false}) {
    final pos = <double>[], joints = <int>[], weights = <double>[];
    for (var i = 0; i < m.count; i++) {
      final x = m.pos[i * 3], y = m.pos[i * 3 + 1];
      pos.addAll([x / 1000, spec.chinY + y / 1000, m.pos[i * 3 + 2] / 1000]);
      final (c, n, h) = headOnly ? (0.0, 0.0, 1.0) : _weights(x, y);
      joints.addAll([0, 1, 2, 0]);
      weights.addAll([c, n, h, 0]);
    }
    meshes.add({
      'name': 'mesh_${m.name}',
      'primitives': [
        {
          'attributes': {
            'POSITION': bin.floats(pos, 'VEC3', bounds: true),
            'NORMAL': bin.floats(m.nor, 'VEC3'),
            'TEXCOORD_0': bin.floats(m.uv, 'VEC2'),
            'JOINTS_0': bin.shorts(joints, 'VEC4', target: 34962),
            'WEIGHTS_0': bin.floats(weights, 'VEC4'),
          },
          'indices': bin.shorts(m.idx, 'SCALAR', target: 34963),
          'material': mat,
        },
      ],
    });
    nodes.add({'name': 'mesh_${m.name}', 'mesh': meshes.length - 1, 'skin': 0});
    roots.add(nodes.length - 1);
    triangles['mesh_${m.name}'] = m.triangles;
  }

  add(buildBaseMesh(), 0);
  add(buildBaseEarMesh(), 1, headOnly: true);

  final json = <String, Object?>{
    'asset': {'version': '2.0', 'generator': 'character_kit realistic base'},
    if (paintedLight) 'extensionsUsed': ['KHR_materials_unlit'],
    'scene': 0,
    'scenes': [
      {'name': 'realistic base', 'nodes': roots},
    ],
    'nodes': nodes,
    'meshes': meshes,
    'skins': [
      {
        'name': 'base',
        'joints': [0, 1, 2],
        'skeleton': 0,
        'inverseBindMatrices': inverse,
      },
    ],
    'materials': [material('skin'), material('ears', both: true)],
    'textures': [
      {'source': 0, 'sampler': 0},
    ],
    'samplers': [
      {'magFilter': 9729, 'minFilter': 9987, 'wrapS': 33071, 'wrapT': 33071},
    ],
    'images': [
      {'name': 'base', 'mimeType': 'image/png', 'bufferView': image},
    ],
    'accessors': bin.accessors,
    'bufferViews': bin.views,
    'extras': {
      'style': 'realistic',
      'part': 'base',
      'joints': _jointNames,
      'height': spec.height,
      'chinY': spec.chinY,
      'pieces': triangles,
      'paintedLight': paintedLight,
      'stubble': stubble,
    },
  };
  while (bin.bytes.length % 4 != 0) {
    bin.bytes.addByte(0);
  }
  final data = bin.bytes.toBytes();
  json['buffers'] = [
    {'byteLength': data.length},
  ];
  final text = utf8.encode(jsonEncode(json)).toList();
  while (text.length % 4 != 0) {
    text.add(0x20);
  }
  final total = 12 + 8 + text.length + 8 + data.length;
  final out = BytesBuilder();
  void u32(int v) => out.add(
    (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List(),
  );
  u32(0x46546C67);
  u32(2);
  u32(total);
  u32(text.length);
  u32(0x4E4F534A);
  out.add(text);
  u32(data.length);
  u32(0x004E4942);
  out.add(data);
  return RealisticBaseExport(out.toBytes(), triangles);
}
