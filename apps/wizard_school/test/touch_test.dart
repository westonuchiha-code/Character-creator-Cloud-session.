import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wizard_school/src/game/play_page.dart';
import 'package:wizard_school/src/game/touch.dart';

import 'support/files.dart';

/// A phone, a small phone, the handheld, a tablet, a phone upright.
const screens = [
  (Size(915, 412), 2.625),
  (Size(640, 360), 2.0),
  (Size(450.9, 392.7), 2.75),
  (Size(1280, 800), 2.0),
  (Size(412, 915), 2.625),
];

Future<TouchControls> load() =>
    TouchControls.load((f) => File('assets/exports/$f').readAsBytes());

void main() {
  if (!haveExports) return;

  test(
    'every control is on the screen, a thumb wide, clear of the others',
    () async {
      final t = await load();
      t.canTalk = true;
      for (final (size, ratio) in screens) {
        t.lay(size, ratio);
        for (final c in TouchControl.values) {
          final m = t.centreOf(c);
          expect((Offset.zero & size).deflate(12).contains(m), true);
          if (c != TouchControl.stick) expect(t.at(m), c, reason: '$size $c');
          for (final o in TouchControl.values) {
            if (o == c) continue;
            expect(
              (t.centreOf(o) - m).distance,
              greaterThan(38),
              reason: '$size $c $o',
            );
          }
        }
        // The middle, where she is, and the right are the camera's.
        expect(t.at(size.center(Offset.zero)), isNull, reason: '$size');
      }
    },
  );

  test('stick and buttons at once; a quick tap is not lost', () async {
    final t = (await load())..lay(screens[0].$1, screens[0].$2);
    t.down(1, const Offset(150, 300));
    expect(t.ask().any, false);
    t.move(1, const Offset(150, 200));
    t.down(2, t.centreOf(TouchControl.cast));
    var a = t.ask();
    expect((a.x, a.y, a.cast, a.jump), (0, 1, true, false));
    // Held on when the finger slides off; let go when it lifts.
    t.move(2, Offset.zero);
    expect(t.ask().cast, true);
    t.up(2);
    expect(t.ask().cast, false);
    t
      ..down(3, t.centreOf(TouchControl.jump))
      ..up(3);
    a = t.ask();
    expect((a.jump, a.y), (true, 1));
    expect(t.ask().jump, false);
    t.up(1);
    expect(t.ask().any, false);
  });

  test('talk only beside someone; while they talk, anywhere', () async {
    final t = (await load())..lay(screens[2].$1, screens[2].$2);
    final m = t.centreOf(TouchControl.talk);
    expect(t.at(m), isNot(TouchControl.talk));
    t.canTalk = true;
    expect(t.at(m), TouchControl.talk);
    t.talking = true;
    t.down(1, const Offset(20, 20));
    expect(t.ask().talk, true);
  });

  testWidgets('on a phone: fingers run, jump and turn the camera', (w) async {
    w.view
      ..physicalSize = const Size(2400, 1080)
      ..devicePixelRatio = 2.625;
    addTearDown(w.view.reset);
    final (loaded, touch) = (await w.runAsync(
      () async => (await loadFromDisk(), await load()),
    ))!;
    await w.pumpWidget(
      MaterialApp(
        home: PlayPage(
          load: () async => loaded,
          touch: () async => touch,
          android: true,
        ),
      ),
    );
    await w.pump();
    await w.pump(const Duration(milliseconds: 50));
    final (s, _) = loaded;
    Future<void> run(int frames) async {
      for (var i = 0; i < frames; i++) {
        await w.pump(const Duration(milliseconds: 16));
      }
    }

    await run(20);
    final z = s.hero.z, yaw = s.camera.yaw;
    final run1 = await w.startGesture(const Offset(150, 300), pointer: 7);
    await run1.moveTo(const Offset(150, 230));
    await run(30);
    expect(s.hero.z, lessThan(z - 1));
    final jump = await w.startGesture(
      touch.centreOf(TouchControl.jump),
      pointer: 8,
    );
    await run(2);
    expect(s.hero.jumps, 1);
    await jump.up();
    await run1.up();
    expect(s.camera.yaw, closeTo(yaw, 0.01));
    final look = await w.startGesture(const Offset(500, 150), pointer: 9);
    await look.moveBy(const Offset(120, 0));
    await run(2);
    expect((s.camera.yaw - yaw).abs(), greaterThan(0.3));
    await look.up();
    await w.pumpWidget(const SizedBox());
    await w.pump(const Duration(seconds: 1));
  });
}
