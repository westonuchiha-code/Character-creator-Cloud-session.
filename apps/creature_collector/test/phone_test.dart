import 'dart:math' as math;

import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/words.dart';
import 'package:creature_collector/src/world/things.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Mom on the phone: the handset, the cord, your face', () async {
    final s = Session(
      await WorldView.load(exported),
      await BattleView.load(exported, partners),
    )..shape(const Size(412, 612), () => const []);
    final w = s.world..story.clockSet = true;
    w.goTo('home_downstairs', 'start_1');
    final room = s.view.scene.root;
    // (Hidden ones too: the handset's place on the phone.)
    Vector3 at(String node, [Vector3? off]) {
      Vector3? p;
      void look(Node n, Matrix4 over) {
        final world = over * n.local as Matrix4;
        if (n.name == node) p = world.transformed3(off ?? Vector3.zero());
        for (final c in n.children) {
          look(c, world);
        }
      }

      look(room, Matrix4.identity());
      return p!;
    }

    void run(List<Do> what) {
      final p = Player(w, what);
      for (var i = 0; !p.done; i++) {
        expect(i, lessThan(60 * 60));
        s.advance(1 / 60, asPushed(p.play(1 / 60), s));
        final c = s.camera.position;
        expect(
          (w.you.x + w.you.z + c.x + c.y + c.z).isFinite,
          isTrue,
          reason:
              'at $i: you ${w.you.x} ${w.you.z}, camera $c, '
              '${w.phoning} ${w.phoned}',
        );
      }
    }

    run([Go(0.2, -3), Go(0.6, -2.8)]);
    final lay = at('phone_handset');
    double? jump;
    var steps = 0;
    final look = Player(w, [LookAt(phone)]);
    while (w.phoning != Phoning.listen) {
      expect(steps++, lessThan(60 * 8));
      final was = w.handsetUp;
      s.advance(
        1 / 60,
        look.done || w.acting ? const Asked() : asPushed(look.play(1 / 60), s),
      );
      if (w.handsetUp && !was) jump = (at('handset 0') - lay).length;
    }
    // It goes from the phone into the hand without a jump.
    expect(jump, lessThan(0.12));
    for (var i = 0; i < 180; i++) {
      s.advance(1 / 60, const Asked());
    }
    expect((w.box! as Saying).pages, momsCall);
    // The hand on it is closed round it, and really there.
    expect(s.view.you.hands.shown, {'L': 'open', 'R': 'cup'});
    updateSkins(room);
    final hands = <String>[];
    room.visit(Matrix4.identity(), (n, world) {
      if (!n.name.contains('hand_R')) return;
      for (final part in [n, ...n.children]) {
        final m = part.mesh;
        if (m == null) continue;
        hands.add(n.name);
        final p = m.positions;
        final far = [
          for (var i = 0; i < p.length; i += 3)
            (world.transformed3(Vector3(p[i], p[i + 1], p[i + 2])) -
                    at('grip_R'))
                .length,
        ];
        expect(far.reduce(math.max), inInclusiveRange(0.05, 0.25));
      }
    });
    expect(hands.where((h) => h.contains('hand_R')).toSet().length, 1);
    // The cord's far end is at the phone.
    expect(
      (at('cord', Vector3(0, 1, 0)) - at('phone_cord')).length,
      lessThan(0.01),
    );
    // You stand in the room, clear of what is in it, and the camera
    // sees your face with nothing between.
    final head = at('head'), c = s.camera.position;
    final face = at('face') - head;
    expect(face.dot(c - head), greaterThan(0));
    final open = w.place.solids.clear(
      w.you.x,
      w.you.y + 1.4,
      w.you.z,
      c.x,
      c.y,
      c.z, //
    );
    expect(open, greaterThan(0.98));
    expect(
      w.you.z.abs(),
      lessThan((w.place.extras['depth']! as num) / 2 - 0.2),
    );
    expect((c - head).length, greaterThan(1.2));
    run([Read(), Rest(4)]);
    expect((w.phoning, w.story.momCalled), (null, true));
    // (Hung up, and your hands as you stand: relaxed, since the relaxed stand.)
    expect(s.view.you.hands.shown, {'L': 'relaxed', 'R': 'relaxed'});
  }, skip: haveExports ? false : noExports);
}
