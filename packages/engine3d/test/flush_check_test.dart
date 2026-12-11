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
}
