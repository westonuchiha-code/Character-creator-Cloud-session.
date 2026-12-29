// The real exported yard, played: she never gets into a wall or through
// the ground, the camera never goes through anything, and the steps can
// be climbed.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/chase_camera.dart';
import 'package:wizard_school/src/scene/place_view.dart';
import 'package:wizard_school/src/sim/hero.dart';

import 'support/files.dart';

void main() {
  if (!haveExports) {
    test('yard', () {}, skip: noExports);
    return;
  }
  final data = PlaceData.read(exportFile('yard.glb').readAsBytesSync());

  test('she starts on the ground, facing up the yard', () {
    final h = Hero(data.solids)
      ..placeAt(data.startX, data.startZ, face: data.startFacing);
    expect(h.y, closeTo(0, 0.02));
    expect(math.cos(h.facing), lessThan(-0.99));
    expect(data.solids.count, greaterThan(100));
  });

  test('the four steps can be climbed one jump each', () {
    final h = Hero(data.solids)..placeAt(-0.5, 10.5, face: math.pi);
    // (Each step's middle, and its height.)
    for (final (x, z, y) in const [
      (-0.5, 7.5, 0.8),
      (-0.5, 2.2, 1.6),
      (-0.5, -3.8, 2.4),
      (-0.5, -9.8, 3.2),
    ]) {
      var far = 9.0;
      for (var i = 0; i < 400 && !(far < 0.3 && h.grounded); i++) {
        final dx = x - h.x, dz = z - h.z;
        far = math.sqrt(dx * dx + dz * dz);
        final k = math.min(1, far) / math.max(far, 1e-6);
        final ahead = data.solids.floorBelow(
          h.x + dx / far * 0.45,
          h.z + dz / far * 0.45,
          h.y + 0.4,
        );
        final edge = h.grounded && (ahead == null || ahead.y < h.y - 0.3);
        final block = h.grounded && h.speed < 1 && i > 20 && far > 0.5;
        h.advance(
          HeroWish(x: dx * k, z: dz * k, jump: edge || block || !h.grounded),
        );
        h.advance(HeroWish(x: dx * k, z: dz * k, jump: !h.grounded));
      }
      expect(h.y, closeTo(y, 0.1), reason: 'the step at $z');
    }
  });

  for (var seed = 0; seed < 3; seed++) {
    test('two minutes of mashing, $seed', () {
      final r = math.Random(seed);
      final h = Hero(data.solids, fallenBelow: -2.2)
        ..placeAt(data.startX, data.startZ);
      final c = ChaseCamera(data.solids)..snap(h.x, h.y, h.z, 0);
      var w = const HeroWish();
      var look = 0.0;
      for (var i = 0; i < 60 * 120; i++) {
        if (i % 30 == 0) {
          final a = r.nextDouble() * 7;
          w = HeroWish(x: math.cos(a), z: math.sin(a), jump: r.nextBool());
          look = r.nextBool() ? 0 : r.nextDouble() * 2 - 1;
        }
        h
          ..advance(w)
          ..advance(w);
        c.follow(h.x, h.y, h.z, grounded: h.grounded, dt: 1 / 60, lookX: look);
        expect(h.x.abs(), lessThan(16.6), reason: 'frame $i');
        expect(h.z.abs(), lessThan(18.6), reason: 'frame $i');
        expect(h.y, greaterThan(-4));
        final p = c.camera.position;
        final under = data.solids.floorBelow(p.x, p.z, p.y + 0.02);
        expect(
          under,
          isNotNull,
          reason:
              'camera at $p, she is at ${h.x}, ${h.y}, ${h.z}, ${c.distance} away, pitch ${c.camera.pitch}, frame $i',
        );
      }
      expect(h.jumps, greaterThan(20));
    });
  }
}
