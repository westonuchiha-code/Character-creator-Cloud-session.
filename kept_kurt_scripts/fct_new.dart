// The flush-surface check (lib/flush_check.dart) and the sort group's
// slack (Node.sortSlack): a screen standing 3 mm off a TV's front, and
// a decal lying flat on it.
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

Scene _tv({required int group, Vector3? screenAt}) {
  final body = Node(
    name: 'body',
    mesh: boxMesh(1, 0.6, 0.1),
    material: Surface(color: 0xFF202020),
    sortGroup: group,
    sortSlack: 0.0005,
  );
  final screen = Node(
    name: 'screen',
    mesh: boxMesh(0.9, 0.5, 0.004),
    material: Surface(color: 0xFF60B0E0),
    position: screenAt ?? Vector3(0, 0, 0.05 + 0.003 + 0.002),
    sortGroup: group,
    sortSlack: 0.0005,
  );
  return Scene(sky: 0xFF000000)..root.add(Node(children: [body, screen]));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'a layer a few mm off its surface: wrong without the group, right with it',
    () {
      final views = flushViews(pitches: const [-0.3, 0, 0.3]);
      final loose = flushCheck('loose', _tv(group: 0), views: views);
      final grouped = flushCheck('grouped', _tv(group: 5), views: views);
      expect(loose.per10k, greaterThan(50));
      expect(grouped.wrongPx, 0);
    },
  );

  test('coplanarLayers finds a layer flat on another, not one off it', () {
    // (Its back face on the body's front face, facing the other way: fine.
    // Its front face in the body's front plane: flat on it.)
    final flat = _tv(group: 5, screenAt: Vector3(0, 0, 0.05 - 0.002));
    expect(coplanarLayers(flat.root), isNotEmpty);
    expect(coplanarLayers(_tv(group: 5).root), isEmpty);
  });

  test('two thin wires crossing: the nearer one is over the other, '
      'in a thing built with real gaps', () {
    // (The near wire runs far back at one end, so its middle is farther
    // than the short one's; they cross on a hundredth of a pixel.)
    Mesh wire(Vector3 a, Vector3 b, Vector3 side) {
      final m = MeshBuilder();
      for (final p in [a - side, b - side, b + side, a + side]) {
        m.vertex(p.x, p.y, p.z, 0, 0, 1, 0, 0);
      }
      m
        ..triangle(0, 1, 2)
        ..triangle(0, 2, 3);
      return m.build();
    }

    final near = Node(
      name: 'near',
      mesh: wire(
        Vector3(-0.2, 0, 0.1),
        Vector3(1, 0, -2),
        Vector3(0, 0.001, 0),
      ),
      material: Surface(color: 0xFFFFFFFF, doubleSided: true),
      sortGroup: 5,
      sortSlack: 0.0005,
    );
    final far = Node(
      name: 'far',
      mesh: wire(
        Vector3(0, -0.2, -0.3),
        Vector3(0, 0.2, -0.3),
        Vector3(0.001, 0, 0),
      ),
      material: Surface(color: 0xFF000000, doubleSided: true),
      sortGroup: 5,
      sortSlack: 0.0005,
    );
    final scene = Scene(sky: 0xFF000000)..root.add(Node(children: [near, far]));
    bool nearerLast() {
      final r = Renderer();
      flushFrame(r, scene, flushCamera(visibleBounds(scene.root)!, 0, 0), 128);
      final frame = r.lastOrder;
      final last = frame.lastIndexWhere((t) => t.node == far);
      expect(last, greaterThanOrEqualTo(0));
      return frame.indexWhere((t) => t.node == near) > last;
    }

    expect(nearerLast(), isTrue);
    // (Any other thing, a body: its parts may pass through each other, and
    // it is drawn as it always was.)
    near.sortSlack = null;
    expect(nearerLast(), isFalse);
  });
}
