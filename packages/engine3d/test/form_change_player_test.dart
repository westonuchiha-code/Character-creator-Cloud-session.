import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// A box [w] x [h] x [d] standing on the ground.
Node _box(double w, double h, double d) {
  final b = MeshBuilder()
    ..grid([-w / 2, 0, d / 2], [w, 0, 0], [0, h, 0], 4, 4)
    ..grid([w / 2, 0, -d / 2], [-w, 0, 0], [0, h, 0], 4, 4)
    ..grid([-w / 2, h, d / 2], [w, 0, 0], [0, 0, -d], 4, 4);
  return Node(name: 'model', mesh: b.build(), material: Surface());
}

/// A scene file as vfx_kit writes it, with one plain scene.
Map<String, Object?> _file() => {
  'format': 'form-changes/1',
  'bodyMetres': 2.0,
  'elements': {'fire': 'plain'},
  'effects': ['form_flash'],
  'scenes': [
    {
      'name': 'plain',
      'seconds': 6.0,
      'holdUntil': 3.0,
      'changedAt': 4.0,
      'proudAt': 5.0,
      'backdrop': {
        'floorWide': 3.0,
        'colours': {
          'sky': [
            [0, '#FF000000'],
            [6, '#FF0000FF'],
          ],
          'horizon': [
            [0, '#FF102030'],
          ],
          'floor': [
            [0, '#FF111111'],
          ],
          'ambient': [
            [0, '#FF808080'],
          ],
          'light': [
            [0, '#FFFFFFFF'],
          ],
        },
      },
      'camera': {
        'fov': 40.0,
        'tracks': {
          'turn': [
            [0, 0.0],
          ],
          'tilt': [
            [0, 0.0],
          ],
          'far': [
            [0, 1.0],
          ],
          'look': [
            [0, 0.5],
          ],
          'fit': [
            [3.5, 0.0],
            [4.5, 1.0],
          ],
          'shake': [
            [0, 0.0],
          ],
        },
      },
      'old': _body(
        shown: [
          [3.9, 1.0],
          [4.0, 0.0],
        ],
        lit: [
          [0, 0.0],
          [2, 1.0],
        ],
        tall: [
          [2, 1.0],
          [3, 0.5],
        ],
      ),
      'new': _body(
        shown: [
          [4.0, 0.0],
          [4.1, 1.0],
        ],
        lit: [
          [4, 1.0],
          [5, 0.0],
        ],
        tall: [
          [0, 1.0],
        ],
      ),
      'effects': [
        {
          'effect': 'form_flash',
          'at': 4.0,
          'until': 5.0,
          'loop': false,
          'of': 'next',
          'tint': '#FFFFFFFF',
          'scale': [1.0, 2.0],
          'up': 0.5,
          'front': 0.0,
          'side': 0.0,
          'near': 0.0,
        },
      ],
      'screen': {
        'add': [
          [3.9, '#FF000000'],
          [4.0, '#FFFFFFFF'],
          [4.5, '#FF000000'],
        ],
        'multiply': [
          [0, '#FFFFFFFF'],
          [2, '#FF808080'],
          [4, '#FF808080'],
          [5, '#FFFFFFFF'],
        ],
      },
    },
  ],
};

Map<String, Object?> _body({
  required List<List<double>> shown,
  required List<List<double>> lit,
  required List<List<double>> tall,
}) => {
  'reveal': {'from': 'bottom', 'noise': 0.2},
  'hold': 0.0,
  'colour': [
    [0, '#FFFF0000'],
  ],
  'tracks': {
    'shown': shown,
    'lit': lit,
    'tall': tall,
    for (final k in ['size', 'wide', 'deep'])
      k: [
        [0, 1.0],
      ],
    for (final k in ['spin', 'shake', 'rise', 'slide'])
      k: [
        [0, 0.0],
      ],
  },
};

int _drawn(Node n) {
  var count = 0;
  n.visit(Matrix4.identity(), (m, _) {
    if (m.visible) count += m.mesh?.triangleCount ?? 0;
  });
  return n.visible ? count : 0;
}

void main() {
  test('from the file alone: the old one goes, the new one comes, and both '
      'are left exactly as they were', () {
    final old = _box(1, 1, 1), next = _box(2, 3, 2);
    old.position = Vector3(5, 0, 2);
    next.position = Vector3(5, 0, 2);
    final whole = (old.mesh, next.mesh);
    final p = FormChangePlayer(_file(), 'plain', old, next);
    expect(FormChangePlayer.sceneFor(_file(), 'fire'), 'plain');
    expect(p.seconds, 6);
    expect(p.floorWide, closeTo(9, 1e-6));

    p.apply(0);
    expect(_drawn(old), whole.$1!.triangleCount);
    expect(_drawn(next), 0);
    // Squashed by half, its feet where they were.
    p.apply(3.2);
    expect(old.scale.y, closeTo(0.5, 1e-9));
    expect(old.position.y, closeTo(0, 1e-9));
    // (All of it in its colour: as a band of its own.)
    expect(old.children.single.material!.color, 0xFFFF0000);
    p.apply(4.5);
    expect(_drawn(old), 0);
    expect(p.changed(4.5), isTrue);
    expect(_drawn(next), greaterThan(0));

    // The camera: fitted to the old one, then to the new; straight in
    // front, looking at its middle.
    final before = p.cameraAt(1), after = p.cameraAt(5.5);
    expect(before.position.x, closeTo(5, 1e-6));
    expect(before.position.y, closeTo(0.5, 1e-6));
    expect(
      before.position.z - 2,
      closeTo(0.5 / math.tan(20 * math.pi / 180), 1e-6),
    );
    expect(after.position.y, closeTo(1.5, 1e-6));
    expect(
      after.position.z - 2,
      closeTo(1.5 / math.tan(20 * math.pi / 180), 1e-6),
    );
    expect(before.yaw, closeTo(0, 1e-9));
    expect(p.cameraAt(1, room: 2).position.z - 2, closeTo(
      (before.position.z - 2) * 2,
      1e-6,
    ));

    // The backdrop, the screen and the effects at their times.
    expect(p.backdropAt(3).sky, 0xFF000080);
    expect(p.backdropAt(0).horizon, 0xFF102030);
    expect(p.addAt(0), 0xFF000000);
    expect(p.addAt(4), 0xFFFFFFFF);
    expect(p.multiplyAt(3), 0xFF808080);
    expect(p.multiplyAt(6), 0xFFFFFFFF);
    expect(p.cues(3.9, after.position), isEmpty);
    final cue = p.cues(4.5, after.position).single;
    expect(cue.effect, 'form_flash');
    expect(cue.seconds, closeTo(0.5, 1e-9));
    // (For the new one, 3 big: one and a half times, grown by half.)
    expect(cue.size, closeTo(1.5 * 1.5, 1e-9));
    expect(cue.position.y, closeTo(1.5, 1e-9));

    p.apply(6);
    expect(_drawn(next), whole.$2!.triangleCount);
    p.restore();
    expect((old.mesh, next.mesh), whole);
    expect(old.children, isEmpty);
    expect(next.children, isEmpty);
    expect(old.visible && next.visible, isTrue);
    expect(old.position, Vector3(5, 0, 2));
    expect(old.scale, Vector3.all(1));
    expect(next.scale, Vector3.all(1));
  });

  test('stopped in time, the old one comes back whole; too late, it '
      'cannot be stopped', () {
    final old = _box(1, 1, 1), next = _box(2, 3, 2);
    final tooLate = FormChangePlayer(_file(), 'plain', old, next);
    expect(tooLate.holdBack(3.5), isFalse);
    expect(tooLate.held, isFalse);
    tooLate.restore();

    final p = FormChangePlayer(_file(), 'plain', old, next);
    p.apply(2.5);
    expect(old.scale.y, closeTo(0.75, 1e-9));
    expect(p.holdBack(2.5), isTrue);
    expect(p.held, isTrue);
    expect(p.seconds, closeTo(2.5 + FormChangePlayer.backSeconds, 1e-9));
    p.apply(p.seconds);
    expect(old.scale.y, closeTo(1, 1e-9));
    expect(_drawn(old), old.mesh!.triangleCount);
    expect(_drawn(next), 0);
    expect(p.changed(p.seconds), isFalse);
    expect(p.multiplyAt(p.seconds), 0xFFFFFFFF);
    expect(p.cues(p.seconds, Vector3(0, 0, 9)), isEmpty);
    p.restore();
    expect(next.visible, isTrue);
  });
}
