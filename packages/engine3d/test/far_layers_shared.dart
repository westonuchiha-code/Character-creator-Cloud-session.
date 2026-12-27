// Ground layers (Node.layer below 0) and depth bias far from the camera:
// shared by the Classic and the graphics-card tests.
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _shot(
  Renderer r,
  Scene s,
  Camera c,
  RenderOptions o, {
  int size = 96,
}) async {
  final img = await r.renderImage(s, c, o, width: size, height: size);
  final d = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  return d.buffer.asUint8List();
}

Surface _flat(int colour) =>
    Surface(color: colour, lit: false, fogged: false, doubleSided: true);

void farLayerTests(String name, Renderer Function() make, RenderOptions base) {
  group(name, () {
    // A dome round the camera on a ground layer, as a sky's: all of it
    // is in the picture wherever inside the view it stands, however far
    // the view draws.
    test('a far dome on a ground layer is all there', () async {
      for (final far in [40.0, 260.0, 1000.0, 4000.0]) {
        final o = base.copyWith(drawDistance: far);
        for (final layer in [0, -1, -4]) {
          for (final k in [0.3, 0.6, 0.74, 0.86, 0.92]) {
            final node = Node(
              name: 'dome',
              mesh: sphereMesh(far * k, segments: 24, rings: 12),
              material: _flat(0xFFFF0000),
            )..layer = layer;
            final scene = Scene(sky: 0xFF000000)..root.add(node);
            for (final (yaw, pitch) in [(0.3, 0.2), (2.4, 0.9), (4.4, -0.4)]) {
              final cam = Camera(
                position: Vector3.zero(),
                yaw: yaw,
                pitch: pitch,
                fov: 70,
              );
              final p = await _shot(make(), scene, cam, o);
              var red = 0;
              for (var i = 0; i < p.length; i += 4) {
                if (p[i] > 200 && p[i + 1] < 80) red++;
              }
              expect(
                red,
                p.length ~/ 4,
                reason: 'far $far, layer $layer, at $k of it, yaw $yaw',
              );
            }
          }
        }
      }
    });

    // Two sheets in one plane, the upper layer's the bigger and cut
    // differently: it covers the lower layer's all the way out, never
    // speckled through. (Seen from above the ground: edge on and many
    // hundreds of metres off, a layer's step is finer than the depth
    // buffer itself can tell apart.)
    test('ground layers keep their order far away', () async {
      for (final (far, h, pitch) in [
        (260.0, 12.0, -0.12),
        (260.0, 60.0, -0.3),
        (1000.0, 60.0, -0.3),
      ]) {
        final o = base.copyWith(drawDistance: far);
        final w = far * 1.2;
        final scene = Scene(sky: 0xFF000000)
          ..root.add(
            Node(
              name: 'under',
              mesh: planeMesh(w, w, split: 24),
              material: _flat(0xFFFF0000),
            )..layer = -2,
          )
          ..root.add(
            Node(
              name: 'over',
              mesh: planeMesh(w * 1.5, w * 1.5, split: 16),
              material: _flat(0xFF00FF00),
            )..layer = -1,
          );
        final cam = Camera(
          position: Vector3(3, h, 5),
          yaw: 0.4,
          pitch: pitch,
          fov: 60,
        );
        final p = await _shot(make(), scene, cam, o);
        var red = 0, green = 0;
        for (var i = 0; i < p.length; i += 4) {
          if (p[i] > 200 && p[i + 1] < 80) red++;
          if (p[i + 1] > 200 && p[i] < 80) green++;
        }
        expect(green, greaterThan(1500), reason: 'far $far, eye $h');
        expect(red, 0, reason: 'far $far, eye $h: the under layer shows');
      }
    });
  });
}

/// A .glb of one triangle on a node with [extras].
Uint8List triangleGlb(Map<String, Object?> extras) {
  final bin = ByteData(36 + 6 + 2);
  final pts = [0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0];
  for (var i = 0; i < 9; i++) {
    bin.setFloat32(i * 4, pts[i], Endian.little);
  }
  for (var i = 0; i < 3; i++) {
    bin.setUint16(36 + i * 2, i, Endian.little);
  }
  var json = <int>[
    ...utf8.encode(
      jsonEncode({
        'asset': {'version': '2.0'},
        'scene': 0,
        'scenes': [
          {
            'nodes': [0],
          },
        ],
        'nodes': [
          {'name': 'thing', 'mesh': 0, 'extras': extras},
        ],
        'meshes': [
          {
            'primitives': [
              {
                'attributes': {'POSITION': 0},
                'indices': 1,
              },
            ],
          },
        ],
        'accessors': [
          {
            'bufferView': 0,
            'componentType': 5126,
            'count': 3,
            'type': 'VEC3',
            'min': [0, 0, 0],
            'max': [1, 1, 0],
          },
          {
            'bufferView': 1,
            'componentType': 5123,
            'count': 3,
            'type': 'SCALAR',
          },
        ],
        'bufferViews': [
          {'buffer': 0, 'byteOffset': 0, 'byteLength': 36},
          {'buffer': 0, 'byteOffset': 36, 'byteLength': 6},
        ],
        'buffers': [
          {'byteLength': 44},
        ],
      }),
    ),
  ];
  while (json.length % 4 != 0) {
    json = [...json, 0x20];
  }
  final out = BytesBuilder()
    ..add(_u32(0x46546C67))
    ..add(_u32(2))
    ..add(_u32(12 + 8 + json.length + 8 + 44))
    ..add(_u32(json.length))
    ..add(_u32(0x4E4F534A))
    ..add(json)
    ..add(_u32(44))
    ..add(_u32(0x004E4942))
    ..add(bin.buffer.asUint8List());
  return out.toBytes();
}

Uint8List _u32(int v) =>
    (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List();

void loaderBiasTests() {
  // A node's mesh is drawn by a node of its own under it: it stands on
  // its node's layer with its node's depth bias, both or neither (a
  // sky's parts take their layer's set-back away again with the bias).
  test('a loaded mesh keeps its node\'s layer and depth bias', () async {
    final model = await loadGltfModel(
      triangleGlb({'layer': -4, 'depthBias': 0.04}),
      name: 'm',
    );
    final drawn = <Node>[];
    void walk(Node n) {
      if (n.mesh != null) drawn.add(n);
      n.children.forEach(walk);
    }

    walk(model.node);
    expect(drawn, hasLength(1));
    expect(drawn.single.layer, -4);
    expect(drawn.single.depthBias, 0.04);
  });
}
