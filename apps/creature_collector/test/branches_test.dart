// The camera among the trees: branches never fill the picture, nor hide you.
import 'dart:math' as math;

import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/place.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

/// Of the picture (0 to 1), how much is branches nearer to the lens than you
/// are by [clear] metres; and whether they hide you.
(double, bool) branchesBefore(Session s, double wide, [double clear = 0.6]) {
  final c = s.camera, p = s.world.place, you = s.world.you, e = c.position;
  final up = math.tan(c.fov * math.pi / 360);
  final cy = math.cos(c.yaw), sy = math.sin(c.yaw);
  final cp = math.cos(c.pitch), sp = math.sin(c.pitch);
  final far = s.view.walking.distance - clear;
  final bare = s.view.bare.toSet();
  // (What the view leaves out is not in the way.)
  bool open(double tx, double ty, double tz) {
    final parts = <int>{};
    p.leaves.clear(e.x, e.y, e.z, tx, ty, tz, parts);
    return parts.difference(bare).isEmpty;
  }

  var n = 0, all = 0;
  for (var i = -5; i <= 5; i++) {
    for (var j = -3; j <= 3; j++) {
      final x = i / 5 * 0.92 * up * wide, y = j / 3 * 0.9 * up;
      // (Right, up and on, turned as the camera is.)
      final dx = x * cy - (cp - y * sp) * sy;
      final dy = sp + y * cp;
      final dz = -x * sy - (cp - y * sp) * cy;
      all++;
      if (!open(e.x + dx * far, e.y + dy * far, e.z + dz * far)) {
        n++;
      }
    }
  }
  final hidden = !open(you.x, you.y + 1.3, you.z);
  return (n / all, hidden);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (!haveExports) {
    test('the branches', () {}, skip: noExports);
    return;
  }
  late Session s;
  setUpAll(() async {
    s = Session(await WorldView.load(exported));
    s.world.story
      ..clockSet = true
      ..momCalled = true
      ..won = true
      ..parcel = true
      ..journal = true;
  });

  test('along the road and the towns', () {
    for (final (size, wide) in const [
      (Size(412, 612), 412 / 612),
      (Size(720, 450), 1.6),
    ]) {
      s.shape(size, () => const []);
      for (final id in const ['road_1', 'town', 'town_2']) {
        final Place p = s.world.places[id]!;
        final luck = math.Random(5);
        var all = 0, much = 0, hid = 0, jumps = 0;
        final worst = <(double, String)>[];
        for (var n = 0; n < 90; n++) {
          final (w, d) = p.solids.most!;
          final x = (luck.nextDouble() * 2 - 1) * (w - 2);
          final z = (luck.nextDouble() * 2 - 1) * (d - 2);
          final y = p.solids.floorBelow(x, z, 60)?.y;
          if (y == null || p.deep(x, y, z)) continue;
          final (ox, oz) = p.solids.pushOut(x, z, 0.3, y + 0.3, y + 1.6);
          if ((ox - x).abs() + (oz - z).abs() > 1e-6) continue;
          s.world
            ..goTo(id, p.spots.firstWhere((a) => a.to == null).name)
            ..box = null
            ..black = 0
            ..follower = null;
          s.world.you
            ..x = x
            ..y = y
            ..z = z
            ..facing = luck.nextDouble() * 6.28;
          s.advance(1 / 60, const Asked());
          var a = luck.nextDouble() * 6.28;
          var was = s.view.walking.distance;
          for (var i = 0; i < 60 * 6; i++) {
            if (i % 120 == 0) a += luck.nextDouble() * 2 - 1;
            s.advance(
              1 / 60,
              Asked(x: math.sin(a), z: math.cos(a), run: n.isEven),
            );
            s.world.box = null;
            if (s.world.place.id != id) break;
            final now = s.view.walking.distance;
            if ((now - was).abs() > 0.25) jumps++;
            was = now;
            if (i < 60 || i % 6 != 0) continue;
            final (b, h) = branchesBefore(s, wide);
            all++;
            if (b > 0.2) much++;
            if (h) hid++;
            if (b > 0.2) {
              final you = s.world.you;
              worst.add((
                b,
                '${you.x.toStringAsFixed(1)} ${you.z.toStringAsFixed(1)} '
                    '${now.toStringAsFixed(1)}',
              ));
            }
          }
        }
        worst.sort((a, b) => b.$1.compareTo(a.$1));
        printOnFailure('${worst.take(5).toList()}');
        expect(all, greaterThan(1500));
        expect(much / all, lessThan(0.005), reason: '$id $size');
        expect(hid / all, lessThan(0.005), reason: '$id $size');
        // (Nor does it spring at you for them: that is for walls.)
        expect(jumps / all, lessThan(0.02), reason: '$id $size');
      }
    }
  }, timeout: const Timeout.factor(8));
}
