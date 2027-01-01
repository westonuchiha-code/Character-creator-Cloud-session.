import 'dart:math' as math;

import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/people.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('n', () async {
    final view = await WorldView.load(exported);
    final s = Session(view)..shape(const Size(412, 612), () => const []);
    final w = view.world
      ..story.momCalled = true
      ..story.clockSet = true
      ..goTo('lab_inside', 'start_0')
      ..picked('waterCrab')
      ..story.won = true;
    for (final spot in ['start_0', 'start_1']) {
      w
        ..box = null
        ..goTo('road_1', spot);
      final you = w.you;
      w.follower = Follower('giantCrab', you.x, you.y, you.z, you.facing)
        ..through(you);
      view.advance(0);
      w.goTo('road_1', spot);
      for (var i = 0; i < 180; i++) {
        final go = i < 60 ? 0.0 : 1.0;
        s.advance(
          1 / 60,
          asPushed(
            Asked(
              x: math.sin(w.you.facing) * go,
              z: math.cos(w.you.facing) * go,
            ),
            s,
          ),
        );
        w.fight = null;
        final f = w.follower!;
        if (i % 15 == 0)
          print(
            'NN $i ${w.place.id} you ${w.you.x.toStringAsFixed(1)} ${w.you.z.toStringAsFixed(1)} f ${f.x.toStringAsFixed(1)} ${f.z.toStringAsFixed(1)} side ${f.side} beside ${f.beside} hid ${f.hidden} w ${f.wide.toStringAsFixed(2)} l ${f.long.toStringAsFixed(2)} cam ${s.camera.position.x.toStringAsFixed(1)} ${s.camera.position.z.toStringAsFixed(1)} yaw ${s.camera.yaw.toStringAsFixed(2)}',
          );
      }
    }
  });
}
