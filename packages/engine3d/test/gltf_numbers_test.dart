// The model reader's numbers, in the ways a file may keep them: corners
// and colours in turns (byteStride), squeezed into whole numbers
// (normalized), more corners than 16-bit indices reach, no normals, and
// bones and clips in whole numbers; each list at its own right length.
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// A .gltf with its data inside it.
class _File {
  final _data = BytesBuilder();
  final views = <Map<String, Object>>[], accessors = <Map<String, Object>>[];

  int view(TypedData d, {int? stride}) {
    views.add({
      'buffer': 0,
      'byteOffset': _data.length,
      'byteLength': d.lengthInBytes,
      'byteStride': ?stride,
    });
    _data.add(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
    while (_data.length % 4 != 0) {
      _data.addByte(0);
    }
    return views.length - 1;
  }

  int accessor(
    int view,
    int type,
    int count,
    String shape, {
    int at = 0,
    bool normalized = false,
  }) {
    accessors.add({
      'bufferView': view,
      'byteOffset': at,
      'componentType': type,
      'count': count,
      'type': shape,
      if (normalized) 'normalized': true,
    });
    return accessors.length - 1;
  }

  Uint8List bytes(Map<String, Object> rest) => utf8.encode(
    jsonEncode({
      ...rest,
      'bufferViews': views,
      'accessors': accessors,
      'buffers': [
        {
          'byteLength': _data.length,
          'uri':
              'data:application/octet-stream;base64,'
              '${base64Encode(_data.toBytes())}',
        },
      ],
    }),
  );
}

const _i8 = 5120, _u8 = 5121, _i16 = 5122, _u16 = 5123, _u32 = 5125;
const _f32 = 5126;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a mesh of two parts: more than 65,535 corners, in turns with their '
      'colours; then whole numbers, without normals', () async {
    const many = 70000;
    final f = _File();
    // Part one: x, y, z (4 bytes each), then a colour of 4 bytes.
    final turns = ByteData(many * 16);
    for (var v = 0; v < many; v++) {
      turns
        ..setFloat32(v * 16, v * 0.1, Endian.little)
        ..setFloat32(v * 16 + 4, -v * 0.5, Endian.little)
        ..setFloat32(v * 16 + 8, 3, Endian.little)
        ..setUint8(v * 16 + 12, v % 256)
        ..setUint8(v * 16 + 13, 255)
        ..setUint8(v * 16 + 14, 0)
        ..setUint8(v * 16 + 15, 128);
    }
    final t = f.view(turns, stride: 16);
    final pos = f.accessor(t, _f32, many, 'VEC3');
    final col = f.accessor(t, _u8, many, 'VEC4', at: 12, normalized: true);
    final up = Float32List(many * 3);
    for (var v = 0; v < many; v++) {
      up[v * 3 + 1] = 1;
    }
    final nor = f.accessor(f.view(up), _f32, many, 'VEC3');
    final far = f.accessor(
      f.view(Uint32List.fromList([0, 1, 2, 65535, 65536, 69999])),
      _u32,
      6,
      'SCALAR',
    );
    // Part two: a triangle on the ground facing up, in whole numbers.
    final small = f.accessor(
      f.view(Int16List.fromList([0, 0, 0, 0, 0, 32767, 32767, 0, 0])),
      _i16,
      3,
      'VEC3',
      normalized: true,
    );
    final uv = f.accessor(
      f.view(Uint16List.fromList([0, 65535, 13107, 0, 65535, 65535])),
      _u16,
      3,
      'VEC2',
      normalized: true,
    );
    final near = f.accessor(
      f.view(Uint8List.fromList([0, 1, 2])),
      _u8,
      3,
      'SCALAR',
    );
    final root = await loadGltf(
      f.bytes({
        'nodes': [
          {'mesh': 0},
        ],
        'meshes': [
          {
            'primitives': [
              {
                'attributes': {'POSITION': pos, 'NORMAL': nor, 'COLOR_0': col},
                'indices': far,
              },
              // (Lines: not read.)
              {
                'mode': 1,
                'attributes': {'POSITION': pos},
              },
              {
                'attributes': {'POSITION': small, 'TEXCOORD_0': uv},
                'indices': near,
              },
            ],
          },
        ],
      }),
    );
    final node = root.children.single.children.single, m = node.mesh!;
    expect(m.vertexCount, many + 3);
    expect(m.normals, hasLength((many + 3) * 3));
    expect(m.uvs, hasLength((many + 3) * 2));
    expect(m.colors, hasLength(many + 3));
    expect(m.indices, [0, 1, 2, 65535, 65536, 69999, 70000, 70001, 70002]);
    expect([for (final (at, n, _) in node.parts!) (at, n)], [(0, 2), (2, 1)]);
    final f32 = Float32List(1);
    double rounded(double x) => (f32..[0] = x)[0];
    for (final v in [0, 1, 777, 65536, many - 1]) {
      expect(m.positions.sublist(v * 3, v * 3 + 3), [
        rounded(v * 0.1),
        -v * 0.5,
        3,
      ]);
      // (Linear in the file, sRGB here.)
      final c = m.colors![v], l = (v % 256) / 255;
      expect(linearChannel((c >> 16) & 255), closeTo(l, 0.005), reason: '$v');
      expect(c & 0xFF00FFFF, 0x8000FF00);
      expect(m.normals.sublist(v * 3, v * 3 + 3), [0, 1, 0]);
    }
    expect(m.positions.sublist(many * 3), [0, 0, 0, 0, 0, 1, 1, 0, 0]);
    expect(m.normals.sublist(many * 3), [0, 1, 0, 0, 1, 0, 0, 1, 0]);
    expect(m.uvs.sublist(many * 2), [0, 1, rounded(0.2), 0, 1, 1]);
    expect(m.colors!.sublist(many), [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF]);
  });

  test('bones and a clip in whole numbers', () async {
    final f = _File();
    final pos = f.accessor(
      f.view(Float32List.fromList([0, 0, 0, 1, 0, 0, 0, 1, 0])),
      _f32,
      3,
      'VEC3',
    );
    // (A bone there is not: the last one there is.)
    final joints = f.accessor(
      f.view(Uint8List.fromList([0, 1, 0, 0, 1, 0, 0, 0, 9, 0, 0, 0])),
      _u8,
      3,
      'VEC4',
    );
    final weights = f.accessor(
      f.view(Uint8List.fromList([51, 204, 0, 0, 255, 0, 0, 0, 255, 0, 0, 0])),
      _u8,
      3,
      'VEC4',
      normalized: true,
    );
    final bind = Float32List(32);
    for (var k = 0; k < 4; k++) {
      bind[k * 5] = bind[16 + k * 5] = 1;
    }
    bind[16 + 13] = -0.7;
    final inverse = f.accessor(f.view(bind), _f32, 2, 'MAT4');
    final times = f.accessor(
      f.view(Float32List.fromList([0, 0.3])),
      _f32,
      2,
      'SCALAR',
    );
    final turns = f.accessor(
      f.view(Int8List.fromList([0, 0, 0, 127, 0, 127, 0, -128])),
      _i8,
      2,
      'VEC4',
      normalized: true,
    );
    // A curve: each key with a tangent before and after it.
    final curve = f.accessor(
      f.view(
        Float32List.fromList([
          ...[9, 9, 9, 1, 2, 3, 9, 9, 9],
          ...[9, 9, 9, 4, 5, 6, 9, 9, 9],
        ]),
      ),
      _f32,
      6,
      'VEC3',
    );
    final model = await loadGltfModel(
      f.bytes({
        'scenes': [
          {
            'nodes': [0, 1, 2],
          },
        ],
        'nodes': [
          {'name': 'low'},
          {'name': 'high'},
          {'name': 'body', 'mesh': 0, 'skin': 0},
        ],
        'skins': [
          {
            'joints': [0, 1],
            'inverseBindMatrices': inverse,
          },
        ],
        'meshes': [
          {
            'primitives': [
              {
                'attributes': {
                  'POSITION': pos,
                  'JOINTS_0': joints,
                  'WEIGHTS_0': weights,
                },
              },
            ],
          },
        ],
        'animations': [
          {
            'name': 'turn',
            'samplers': [
              {'input': times, 'output': turns},
              {'input': times, 'output': curve, 'interpolation': 'CUBICSPLINE'},
            ],
            'channels': [
              {
                'sampler': 0,
                'target': {'node': 1, 'path': 'rotation'},
              },
              {
                'sampler': 1,
                'target': {'node': 0, 'path': 'translation'},
              },
            ],
          },
        ],
      }),
    );
    final node = model.node.children[2].children.single, skin = node.skin!;
    expect(node.mesh!.indices, [0, 1, 2]);
    expect(node.mesh!.colors, isNull);
    expect(skin.joints.map((n) => n.name), ['low', 'high']);
    expect(skin.jointIndices, [0, 1, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]);
    expect(
      skin.weights,
      Float32List.fromList([0.2, 0.8, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]),
    );
    expect(skin.inverseBind[1].getTranslation().y, bind[16 + 13]);
    final [turn, move] = model.animations['turn']!.channels;
    expect(turn.times, Float32List.fromList([0, 0.3]));
    expect(turn.values, [0, 0, 0, 1, 0, 1, 0, -1]);
    expect(move.values, [1, 2, 3, 4, 5, 6]);
  });

  test('a list that runs past the file is refused, used or not', () async {
    for (final what in ['POSITION', 'NORMAL']) {
      final f = _File();
      final v = f.view(Float32List(9));
      final good = f.accessor(v, _f32, 3, 'VEC3');
      final long = f.accessor(v, _f32, 4, 'VEC3');
      final file = f.bytes({
        'nodes': [
          {'mesh': 0},
        ],
        'meshes': [
          {
            'primitives': [
              {
                'attributes': {'POSITION': good, what: long},
              },
            ],
          },
        ],
      });
      await expectLater(loadGltf(file), throwsRangeError, reason: what);
    }
  });
}
