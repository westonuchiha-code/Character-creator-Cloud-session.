import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

Node _box() => Node(
  name: 'body',
  position: Vector3(1, 0, 2),
  children: [
    Node(
      name: 'mesh',
      mesh: Mesh(
        positions: Float32List.fromList([
          -0.5, 0, -0.5, 0.5, 0, -0.5, 0.5, 2, -0.5, -0.5, 2, -0.5, //
          -0.5, 0, 0.5, 0.5, 0, 0.5, 0.5, 2, 0.5, -0.5, 2, 0.5,
        ]),
        normals: Float32List(24),
        uvs: Float32List(16),
        indices: Uint32List.fromList([0, 1, 2, 0, 2, 3, 4, 6, 5, 4, 7, 6]),
      ),
      material: Surface(color: 0xFFFFFFFF),
    ),
  ],
);

Map<String, Object?> _file({bool stays = false}) => {
  'bodyMetres': 2.0,
  'moments': [
    {
      'kind': 'falling',
      'name': 'test',
      'seconds': 1.0,
      'stays': stays,
      'reveal': {'from': 'top', 'noise': 0.2, 'edgeColour': '#FF808080'},
      'body': {
        'shown': [
          [0.5, 1],
          [1, 0],
        ],
        'lit': [
          [0, 0],
          [0.5, 1],
        ],
        'size': [
          [0, 1],
        ],
        'wide': [
          [0, 1],
          [1, 2],
        ],
        'tall': [
          [0, 1],
          [1, 0.5],
        ],
        'spin': [
          [0, 0],
        ],
        'shake': [
          [0, 0],
        ],
        'rise': [
          [0, 0],
          [1, -1],
        ],
        'tip': [
          [0, 0],
          [1, 0.25],
        ],
        'nod': [
          [0, 0],
        ],
      },
      'camera': {
        'pace': [
          [0, 0],
          [0.5, 0],
          [1, 1],
        ],
        'quake': [
          [0, 1],
          [1, 0],
        ],
        'zoom': [
          [0, 0.8],
          [1, 1],
        ],
      },
      'effects': [
        {
          'effect': 'moment_thud',
          'at': 0.2,
          'until': 0.8,
          'loop': false,
          'tint': '#FF102030',
          'scale': 1.5,
          'up': 0.5,
          'ground': true,
          'follow': false,
        },
        {
          'effect': 'moment_glints',
          'at': 0.0,
          'until': 1.0,
          'loop': false,
          'tint': '#FFFFFFFF',
          'scale': 1,
          'up': 1.0,
          'ground': false,
          'follow': false,
        },
      ],
      'screen': [
        {
          'kind': 'wash',
          'at': 0,
          'until': 0.5,
          'colour': '#FFFF0000',
          'blend': 'multiply',
          'alpha': [
            [0, 1],
            [0.5, 0],
          ],
        },
        {
          'kind': 'book',
          'at': 0.25,
          'until': 1,
          'colour': '#FFFFFFFF',
          'alpha': [
            [0, 1],
          ],
          'effect': 'moment_screen_lines',
          'loop': true,
          'size': [
            [0, 1.5],
          ],
          'onBody': true,
        },
        {
          'kind': 'thing',
          'at': 0,
          'until': 1,
          'colour': '#FF000000',
          'alpha': [
            [0, 1],
          ],
          'size': [
            [0, 0.2],
            [1, 0.4],
          ],
          'turn': [
            [0, 0],
          ],
          'flip': [
            [0, 1],
            [1, -1],
          ],
          'lift': [
            [0, 0],
          ],
          'dark': [
            [0, 1],
          ],
        },
      ],
    },
  ],
};

void main() {
  test('a moment on a model: the body, its effects, the screen and the '
      'camera, from the file alone; then exactly as it was', () {
    final n = _box();
    final p = MomentPlayer(_file(), 'test', n, groundY: 0);
    expect(p.seconds, 1);
    expect(p.height, closeTo(2, 1e-6));
    expect(p.kind, 'falling');

    p.apply(0);
    expect(n.position.x, closeTo(1, 1e-6));
    expect(p.middle!.y, closeTo(1, 1e-6));
    expect(p.pace(0.25), 0);
    expect(p.pace(0.75), closeTo(0.5, 1e-9));
    expect(p.quake(0.5), closeTo(0.5, 1e-9));
    expect(p.zoom(0), 0.8);
    expect(p.pace(2), 1);

    p.apply(0.5);
    expect(n.scale.x, closeTo(1.5, 1e-6));
    expect(n.scale.y, closeTo(0.75, 1e-6));
    final cues = p.cues(0.5);
    expect(cues.map((c) => c.effect), ['moment_thud', 'moment_glints']);
    // On the ground under it, and at its top where it stood.
    expect(cues[0].position.y, closeTo(0.02, 1e-6));
    expect(cues[0].position.x, closeTo(1, 1e-6));
    expect(cues[0].size, closeTo(1.5, 1e-6));
    expect(cues[0].tint, 0xFF102030);
    expect(cues[0].seconds, closeTo(0.3, 1e-9));
    expect(cues[1].position.y, closeTo(2, 1e-6));
    expect(p.cues(0.9).map((c) => c.effect), ['moment_glints']);

    final screen = p.screen(0.3);
    expect(screen.map((s) => s.kind), ['wash', 'book', 'thing']);
    expect(screen[0].blend, 'multiply');
    expect(screen[0].alpha, closeTo(0.4, 1e-9));
    expect(screen[1].onBody, isTrue);
    expect(screen[1].size, 1.5);
    expect(screen[1].seconds, closeTo(0.05, 1e-9));
    expect(screen[1].frame(6, 18), 0);
    expect(screen[2].flip, closeTo(0.4, 1e-9));
    expect(screen[2].dark, 1);
    expect(p.screen(0.6).map((s) => s.kind), ['book', 'thing']);
    expect(p.screen(1), isEmpty);

    // Tipped a quarter turn over and sunk its own height: its middle is
    // out to the side, under where its foot stood.
    p.apply(1);
    expect(p.middle!.y, lessThan(-1.5));
    expect((p.middle!.x - 1).abs(), greaterThan(0.1));
    expect(p.over(1), isTrue);

    p.restore();
    expect(n.position, Vector3(1, 0, 2));
    expect(n.scale, Vector3.all(1));
    expect(n.rotation.w, closeTo(1, 1e-9));
    expect(n.children.single.mesh!.triangleCount, 4);
  });

  test('a moment with no model: only the screen and the camera', () {
    final p = MomentPlayer(_file(), 'test', null);
    p.apply(0.5);
    expect(p.cues(0.5), isEmpty);
    expect(p.middle, isNull);
    expect(p.screen(0.3), hasLength(3));
    expect(p.zoom(0.5), closeTo(0.9, 1e-9));
    p.restore();
  });

  test('a body set in its place anew each frame is played where it is', () {
    final n = _box();
    final p = MomentPlayer(_file(), 'test', n, groundY: 0);
    n.position.setValues(5, 0, 2);
    p.apply(0, placed: true);
    expect(p.middle!.x, closeTo(5, 1e-6));
    p.restore();
    expect(n.position.x, 1);
  });
}
