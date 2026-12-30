import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/chase_camera.dart';
import 'package:wizard_school/src/sim/hero.dart';
import 'package:wizard_school/src/sim/solids.dart';

void main() {
  Solids ground() => Solids()..box(-30, -1, -30, 30, 0, 30);
  void play(Hero h, ChaseCamera c, HeroWish w, double s, [void Function()? f]) {
    for (var i = 0; i < s * 60; i++) {
      h
        ..advance(w)
        ..advance(w);
      c.follow(h.x, h.y, h.z, grounded: h.grounded, dt: 1 / 60);
      f?.call();
    }
  }

  test('it never turns by itself, wherever she runs', () {
    final s = ground();
    final h = Hero(s)..placeAt(0, 0);
    final c = ChaseCamera(s)..snap(0, 0, 0, 0);
    final yaw = c.yaw, pitch = c.pitch;
    play(h, c, const HeroWish(x: 1), 1);
    play(h, c, const HeroWish(z: -1), 1);
    expect(c.camera.yaw, yaw);
    expect(c.camera.pitch, pitch);
  });

  test('level through a hop, up a little in a full jump, onto a block', () {
    final s = ground()..box(-3, 0, 3, 3, 1.6, 12);
    final h = Hero(s)..placeAt(0, 0);
    final c = ChaseCamera(s)..snap(0, 0, 0, 0);
    final y = c.camera.position.y;
    var hop = 0.0;
    play(h, c, const HeroWish(jump: true), 0.1);
    play(h, c, const HeroWish(), 1, () {
      // (All but level: only what keeps her hat in the picture.)
      hop = math.max(hop, c.camera.position.y - y);
      expect(c.camera.position.y, greaterThan(y - 1e-6));
    });
    expect(hop, lessThan(0.25));
    play(h, c, const HeroWish(jump: true), 1.1, () {
      expect(c.camera.position.y, inInclusiveRange(y - 1e-6, y + 1.35));
      // Her hat's tip stays in the picture.
      final p = c.camera.position;
      final up = math.atan2(
        h.y + 2.1 - p.y,
        math.sqrt(math.pow(h.x - p.x, 2) + math.pow(h.z - p.z, 2)),
      );
      expect(up, lessThan(c.pitch + c.camera.fov * math.pi / 360));
    });
    play(h, c, const HeroWish(), 1);
    play(h, c, const HeroWish(z: 1), 0.25);
    play(h, c, const HeroWish(z: 1, jump: true), 1);
    play(h, c, const HeroWish(), 1.5);
    expect(h.y, closeTo(1.6, 1e-6));
    expect(c.camera.position.y, closeTo(y + 1.6, 0.05));
  });

  test('it turns when asked, and swings behind her when asked', () {
    final s = ground();
    final c = ChaseCamera(s)..snap(0, 0, 0, 0);
    final yaw = c.yaw;
    c.follow(0, 0, 0, grounded: true, dt: 0.1, lookX: 1);
    expect(c.yaw, isNot(closeTo(yaw, 0.1)));
    c.behind(math.pi / 2);
    for (var i = 0; i < 40; i++) {
      c.follow(0, 0, 0, grounded: true, dt: 1 / 60);
    }
    // Looking along +X, where she faces.
    expect(c.camera.forward.x, greaterThan(0.9));
  });

  test('a wall behind her brings it in, never through', () {
    final s = ground()..box(-10, 0, -1.6, 10, 6, -1.4);
    final h = Hero(s)..placeAt(0, 0);
    final c = ChaseCamera(s)..snap(0, 0, 0, 0);
    play(h, c, const HeroWish(), 0.5);
    expect(c.camera.position.z, greaterThan(-1.4));
    play(h, c, const HeroWish(z: 1), 1);
    expect(c.distance, greaterThan(3));
  });
}
