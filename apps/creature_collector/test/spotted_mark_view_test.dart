import 'dart:io';

import 'package:creature_collector/src/scene/spotted_mark_view.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final have = File('assets/exports/$spottedMarksPath').existsSync();

  test('without the marks\' file there is none to show', () async {
    final v = SpottedMarkView();
    await v.load((path) async => throw const FileSystemException('none'));
    expect(v.ready, false);
    expect(v.play(Node(), 1.7), false);
    expect(v.playing, false);
  });

  group('with the file', skip: have ? false : noExports, () {
    late SpottedMarkView v;
    setUpAll(() async {
      v = SpottedMarkView();
      await v.load(exported);
    });

    test('every mark can be asked for by name, the defaults among them', () {
      expect(v.ready, true);
      expect(v.names, spottedMarkNames);
      expect(v.names, containsAll([wardenSpots, rivalSpots]));
      expect(v.use, wardenSpots);
      expect(v.play(Node(), 1.7, mark: 'no such mark'), false);
    });

    test('each plays over someone and leaves all as it was', () {
      for (final name in spottedMarkNames) {
        final body = Node()..position = Vector3(0, 0.1, 0);
        final shadow = Node();
        final who = Node(children: [body, shadow])
          ..position = Vector3(3, 0.5, -2);
        final camera = Camera(fov: 55)
          ..yaw = 0.4
          ..pitch = -0.3;
        expect(v.play(who, 1.7, mark: name), true, reason: name);
        var most = 0, frames = 0;
        var lifted = false;
        while (v.playing && frames < 200) {
          // (As the world does each frame: everyone and the camera put
          // in their places, then the mark.)
          who
            ..position = Vector3(3, 0.5, -2)
            ..rotation = Quaternion.identity();
          camera
            ..yaw = 0.4
            ..pitch = -0.3;
          v.advance(1 / 60, camera);
          frames++;
          if (v.root.children.length > most) most = v.root.children.length;
          if (body.position.y > 0.1) lifted = true;
          // (Their shadow stays on the ground.)
          expect(shadow.position, Vector3.zero());
          expect(who.position, Vector3(3, 0.5, -2));
          for (final n in v.root.children) {
            // Over their head, or at their feet; never through them.
            expect(
              n.position.y > 0.5 + 1.7 || n.position.y < 0.6,
              true,
              reason: '$name ${n.name}',
            );
            expect(n.mesh, isNotNull);
          }
        }
        expect(most, greaterThan(0), reason: name);
        // No longer than the plain one's wait (a little more to lose you).
        expect(frames / 60, lessThanOrEqualTo(1.05), reason: name);
        if (name == wardenSpots) {
          expect(frames / 60, lessThanOrEqualTo(0.92));
          expect(lifted, true);
        }
        expect(v.root.children, isEmpty);
        expect(camera.fov, 55);
        v.advance(1 / 60, camera);
        expect(body.position, Vector3(0, 0.1, 0));
        expect(body.rotation.w, 1);
        expect(camera.yaw, 0.4);
      }
    });

    test('one that is stopped is gone at once', () {
      final who = Node();
      final camera = Camera(fov: 55);
      v.play(who, 1.7, mark: 'eye');
      v.advance(0.15, camera);
      v.advance(0.15, camera);
      expect(v.root.children, isNotEmpty);
      expect(camera.fov, lessThan(55));
      v.stop();
      expect(camera.fov, 55);
      expect(v.root.children, isEmpty);
      expect(v.playing, false);
    });
  });
}
