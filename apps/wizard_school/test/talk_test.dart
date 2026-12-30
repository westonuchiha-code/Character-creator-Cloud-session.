import 'package:engine3d/engine3d.dart' show Matrix4, Vector3;
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/input.dart';
import 'package:wizard_school/src/game/play_session.dart';
import 'package:wizard_school/src/game/yard_story.dart';
import 'package:wizard_school/src/sim/pickups.dart';
import 'package:wizard_school/src/sim/talk.dart';

import 'support/files.dart';

void main() {
  test('letters appear; a press finishes the line, the next moves on', () {
    final t = Talk(const [Line('Hello there.'), Line('Bye.')]);
    var heard = 0;
    t.advance(0.1, () => heard++);
    expect(t.shown, inInclusiveRange(2, 5));
    expect(heard, greaterThan(0));
    t.press();
    expect(t.whole, true);
    t.press();
    expect((t.at, t.shown), (1, 0));
    t
      ..press()
      ..press();
    expect(t.done, true);
  });

  test('a coin comes to her and counts once', () {
    final p = Pickups([Pickup('coin', 1, 1.3, 1, 0), Pickup('x', 5, 9, 1, 0)]);
    var got = 0;
    for (var i = 0; i < 60; i++) {
      p.advance(0, 1, 0, 1 / 60, (_) => got++);
    }
    expect((got, p.worth, p.left), (1, 1, 1));
  });

  group('in the yard', () {
    late PlaySession s;
    setUp(() async => s = (await loadFromDisk()).$1);
    void play(double seconds, [Asked a = const Asked()]) {
      for (var i = 0; i < (seconds * 60).round(); i++) {
        s.advance(1 / 60, a);
      }
    }

    test('the teacher stands on the ground', () {
      expect(s.teacher.root.position.y, closeTo(0, 0.02));
    });

    test('she walks round the teacher, not through', () {
      s.hero.placeAt(teacherX, teacherZ + 2);
      s.camera.snap(teacherX, 0, teacherZ + 2, 3.14159);
      for (var i = 0; i < 120; i++) {
        s.advance(1 / 60, const Asked(y: 1));
        final dx = s.hero.x - teacherX, dz = s.hero.z - teacherZ;
        expect(dx * dx + dz * dz, greaterThan(0.5 * 0.5));
      }
    });

    test('talking: she stands still, the words change with the coins', () {
      expect(s.canTalk, false);
      s.hero.placeAt(teacherX, teacherZ + 1.2, face: 3);
      play(0.1);
      expect(s.canTalk, true);
      final heard = <String>{};
      s.play = heard.add;
      play(0.1, const Asked(talk: true));
      expect(s.talk, isNotNull);
      final x = s.hero.x, jumps = s.hero.jumps;
      play(0.5, const Asked(x: 1));
      expect(s.hero.x, closeTo(x, 1e-6));
      expect(heard, contains('ui_text_low'));
      for (var i = 0; i < 20 && s.talk != null; i++) {
        play(0.05, const Asked(jump: true));
        if (s.talk != null) play(0.05);
      }
      expect(s.talk, isNull);
      // The press that ended it does not make her jump; the next does.
      play(0.2, const Asked(jump: true));
      expect(s.hero.jumps, jumps);
      play(0.1);
      play(0.1, const Asked(jump: true));
      expect(s.hero.jumps, jumps + 1);

      play(1.2);
      for (final c in s.coins.all) {
        c.taken = true;
      }
      play(0.1, const Asked(talk: true));
      expect(s.talk!.lines.first.text, startsWith('Every last coin'));
    });

    test('every coin can be had where it lies', () {
      final n = s.coins.all.length;
      s.place.data.breakables.forEach(s.place.smash);
      for (final c in [...s.coins.all]) {
        c.inside = null;
        s.hero.placeAt(c.x, c.z);
        play(0.6);
        expect(c.taken, true, reason: '${c.x}, ${c.z}');
      }
      final crates = s.place.data.breakables.length;
      expect(n, 24 + 2 + 2 * crates);
      expect(s.coins.worth, 24 + 2 * 5 + 2 * crates);
    });

    test(
      'a crate: aimed at, blown at, broken, its coins out, no wall left',
      () {
        final c = s.place.data.breakables.first;
        s.hero.placeAt(c.x + 0.4, c.z + 4, face: 3.14);
        play(0.2);
        expect(s.aim?.id, c.node);
        final heard = <String>{};
        s.play = heard.add;
        final from = s.coins.worth;
        play(0.05, const Asked(cast: true));
        final x = s.hero.x;
        play(0.4, const Asked(x: 1));
        expect(s.hero.x, closeTo(x, 0.02), reason: 'she stands to cast');
        play(1.2);
        expect(heard, containsAll(['magic_wind_cast', 'world_crate_break']));
        expect(s.caster.busy, false);
        expect(s.aim?.id, isNot(c.node));
        final floor = s.place.data.solids.floorBelow(c.x, c.z, 5)!;
        expect(floor.y, closeTo(0, 0.02));
        // The coins lie where it stood: walked over, they are hers.
        s.hero.placeAt(c.x, c.z);
        play(1);
        expect(s.coins.worth, from + 2);
        play(3);
        expect(s.effects.playing, 0);
      },
    );

    test('drawing in, the wand is at her lips', () {
      s.hero.placeAt(13, 15, face: 3.14);
      play(0.4);
      double gap() {
        late Vector3 tip;
        s.girl.root.visit(Matrix4.identity(), (n, w) {
          // (The mouthpiece's end, in the wand's own file.)
          if (n.name == 'wand') {
            tip = w.transformed3(Vector3(0.009, 0.133, 0.3));
          }
        });
        return tip.distanceTo(s.girl.mouth);
      }

      expect(gap(), greaterThan(0.3));
      play(0.9, const Asked(cast: true));
      expect(gap(), lessThan(0.06));
      play(1.5);
      expect(gap(), greaterThan(0.3));
    });

    test('the high ledge: caught, climbed, never a jerk; the disc is hers', () {
      final rare = s.coins.all.where((c) => c.kind == 'coinRare').last;
      double hips() {
        var at = 0.0;
        s.girl.root.visit(Matrix4.identity(), (n, w) {
          if (n.name == 'hips') at = w.transformed3(Vector3.zero()).y;
        });
        return at;
      }

      // On the crate pushed before it, facing it.
      final crate = s.workings.blocks.firstWhere((b) => b.box.y < 1).box;
      crate.z = 15.5;
      s.hero.placeAt(2, 15.4, face: 0);
      expect(s.hero.y, closeTo(1, 0.1));
      s.camera.snap(2, 0, 15.4, 0);
      play(0.3);
      var last = hips();
      var hung = false;
      for (var i = 0; i < 180; i++) {
        s.advance(
          1 / 60,
          Asked(y: 1, jump: i > 5 && !s.hero.grounded || i == 6),
        );
        final now = hips();
        expect((now - last).abs(), lessThan(0.22), reason: 'frame $i');
        last = now;
        hung = hung || s.hero.climb != null;
        if (hung && s.hero.climb == null) break;
      }
      expect(hung, true);
      expect(s.hero.y, closeTo(4.2, 0.02));
      s.hero.placeAt(rare.x, rare.z);
      play(0.6);
      expect(rare.taken, true);
    });

    test('she can stand on a crate', () {
      final c = s.place.data.breakables.first;
      s.hero.placeAt(c.x, c.z, from: 5);
      play(0.3);
      expect(s.hero.y, inInclusiveRange(0.7, 1.0));
      expect(s.hero.grounded, true);
    });
  }, skip: haveExports ? false : noExports);
}
