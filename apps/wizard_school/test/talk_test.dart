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
      expect(s.talk!.lines.first.text, startsWith('Every last one'));
    });

    test('every coin can be had where it lies', () {
      final n = s.coins.all.length;
      for (final c in [...s.coins.all]) {
        s.hero.placeAt(c.x, c.z);
        play(0.6);
        expect(c.taken, true, reason: '${c.x}, ${c.z}');
      }
      expect(n, 14);
      expect(s.coins.worth, 12 + 2 * 5);
    });
  }, skip: haveExports ? false : noExports);
}
