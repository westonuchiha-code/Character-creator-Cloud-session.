// The real exported yard, played: she never gets into a wall or through
// the ground, the camera never goes through anything, and every part of
// the way can be done.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/chase_camera.dart';
import 'package:wizard_school/src/scene/place_view.dart';
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/moving.dart';

import 'support/files.dart';
import 'support/walker.dart';

void main() {
  if (!haveExports) {
    test('yard', () {}, skip: noExports);
    return;
  }
  late Walker w;
  setUp(
    () => w = Walker(
      PlaceData.read(exportFile('yard.glb').readAsBytesSync())..adopt(
        PlaceData.read(exportFile('yard_platforms.glb').readAsBytesSync()),
      ),
    ),
  );

  test('she starts on the ground, facing up the yard', () {
    final h = w.hero;
    expect(h.y, closeTo(0, 0.02));
    expect(math.cos(h.facing), lessThan(-0.99));
    expect(w.data.solids.count, greaterThan(100));
    expect(w.data.drops.where((d) => d.water), hasLength(4));
    expect(w.data.drops.where((d) => !d.water), hasLength(2));
    expect(w.data.movers.map((m) => m.object), contains('dwPortcullis'));
    expect(w.data.platforms, hasLength(12));
  });

  test('the steps up to the ledge, one jump each', () {
    for (final (x, z, y) in const [
      (13.0, 7.0, 0.0),
      (13.0, 4.25, 1.0),
      (14.0, -0.25, 2.0),
      (12.5, -4.75, 3.0),
      (13.0, -12.0, 4.0),
    ]) {
      expect(
        w.to(x, z),
        true,
        reason: 'to $x, $z: at ${w.hero.x}, ${w.hero.z}',
      );
      expect(w.hero.y, closeTo(y, 0.12));
    }
  });

  test('water and the chasm send her back to the last firm ground', () {
    w.hero.placeAt(10.5, -15.5);
    w.to(10.4, -15.5);
    for (var i = 0; i < 40; i++) {
      w.step(const HeroWish());
    }
    w.to(4, -15.5, seconds: 2.5);
    expect((w.hero.falls, w.hero.into!.water), (1, true));
    expect(w.hero.y, closeTo(4, 0.12));
    w.hero.placeAt(-14, -13);
    w.to(-14, 1, seconds: 4);
    expect((w.hero.falls, w.hero.into!.water), (2, false));
    for (var i = 0; i < 120; i++) {
      w.step(const HeroWish());
    }
    expect(w.hero.y, closeTo(4, 0.12));
  });

  test('the crate onto the plate, and through the gate', () {
    final h = w.hero..placeAt(-13, 6.5);
    // Shut: she does not get through, over or round it.
    expect(w.to(-15.7, 11.5, seconds: 8), false);
    expect(h.z, lessThan(8.6));
    final crate = w.workings.blocks.firstWhere((b) => b.box.y > 3).box;
    void push(double fx, double fz, HeroWish wish, bool Function() done) {
      expect(w.to(fx, fz, seconds: 8), true, reason: '$fx, $fz');
      for (var i = 0; i < 1200 && !done(); i++) {
        w.step(wish);
      }
      expect(done(), true, reason: 'crate at ${crate.x}, ${crate.z}');
    }

    final gate = w.workings.gates.single;
    h.placeAt(crate.x, crate.z - 1);
    push(crate.x, crate.z - 1, const HeroWish(z: 1), () {
      return crate.z > gate.plate.z - 0.05 && w.workings.pushing == null;
    });
    h.placeAt(crate.x - 1.2, crate.z);
    push(crate.x - 1.2, crate.z, const HeroWish(x: 1), () => gate.open == 1);
    expect(w.to(-15.75, 6.5), true);
    expect(w.to(-15.75, 11.5), true, reason: '${h.x}, ${h.z}');
    expect(h.y, closeTo(4, 0.12));
  });

  MovingBox platform(String id) =>
      w.data.platforms.firstWhere((p) => p.node == '${id}_platform').box;

  test('over the water: two gliders and the island', () {
    final h = w.hero..placeAt(12, -15.5);
    expect(w.onto(platform('glideA')), true);
    expect(w.leaveFor(1, -15.5), true, reason: '${h.x}, ${h.z}');
    expect(h.y, closeTo(4, 0.12));
    expect(w.onto(platform('glideB')), true);
    expect(w.leaveFor(-9, -15.5), true, reason: '${h.x}, ${h.z}');
    expect(h.y, closeTo(4, 0.12));
    expect(h.falls, 0);
  });

  test('over the chasm: four tiles that fall', () {
    final h = w.hero..placeAt(-14, -13);
    for (final t in ['tile1', 'tile2', 'tile3', 'tile4']) {
      expect(w.onto(platform(t)), true, reason: '$t: ${h.x}, ${h.z}');
    }
    expect(w.to(-16, 3.5), true, reason: '${h.x}, ${h.z}');
    expect(h.y, closeTo(4, 0.12));
    expect(h.falls, 0);
  });

  test('over the gulf to the door', () {
    final h = w.hero..placeAt(-12, 13);
    for (final t in ['turnA', 'round', 'turnB']) {
      expect(w.onto(platform(t)), true, reason: '$t: ${h.x}, ${h.z}');
    }
    expect(w.leaveFor(-1, 3), true, reason: '${h.x}, ${h.z}');
    expect(h.y, closeTo(6.4, 0.12));
    expect(h.falls, 0);
  });

  for (var seed = 0; seed < 3; seed++) {
    test('two minutes of mashing, $seed', () {
      final r = math.Random(seed);
      final h = w.hero;
      final c = ChaseCamera(w.data.solids)..snap(h.x, h.y, h.z, 0);
      // (A minute from the gate, then half a minute from two ledges.)
      const from = [(13.0, -12.0), (-13.0, 6.0)];
      var wish = const HeroWish();
      var look = 0.0;
      for (var i = 0; i < 60 * 120; i++) {
        if (i >= 3600 && i % 1800 == 0) {
          final (x, z) = from[i ~/ 1800 - 2];
          h.placeAt(x, z);
          c.snap(h.x, h.y, h.z, 0);
        }
        if (i % 30 == 0) {
          final a = r.nextDouble() * 7;
          wish = HeroWish(x: math.cos(a), z: math.sin(a), jump: r.nextBool());
          look = r.nextBool() ? 0 : r.nextDouble() * 2 - 1;
        }
        w
          ..step(wish)
          ..step(wish);
        if (h.state == HeroState.fallen) continue;
        c.follow(h.x, h.y, h.z, grounded: h.grounded, dt: 1 / 60, lookX: look);
        expect(h.x.abs(), lessThan(20), reason: 'frame $i');
        expect(h.z.abs(), lessThan(20.5), reason: 'frame $i');
        expect(h.y, greaterThan(-4));
        final p = c.camera.position;
        expect(
          w.data.solids.floorBelow(p.x, p.z, p.y + 0.02),
          isNotNull,
          reason:
              'camera at $p, she is at ${h.x}, ${h.y}, ${h.z}, '
              '${c.distance} away, frame $i',
        );
      }
      expect(h.jumps, greaterThan(20));
    });
  }
}
