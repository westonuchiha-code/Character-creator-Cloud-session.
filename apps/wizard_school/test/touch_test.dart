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
      for (final (size, ratio) in screens) {
        t.lay(size, ratio);
        for (final c in TouchControl.values) {
          final m = t.centreOf(c), r = t.radiusOf(c);
          final why = '$size $c';
          expect(
            (Offset.zero & size).contains(m - Offset(r, r)) &&
                (Offset.zero & size).contains(m + Offset(r, r)),
            true,
            reason: why,
          );
          expect(t.at(m), c, reason: why);
          if (c != TouchControl.pause) {
            expect(r, greaterThan(24), reason: why);
          }
          for (final o in TouchControl.values) {
            if (o == c) continue;
            expect(
              (t.centreOf(o) - m).distance,
              greaterThan(r + t.radiusOf(o)),
              reason: '$why $o',
            );
          }
          // She is in the middle, a tenth of the height to each side.
          if (size.width > size.height && c != TouchControl.pause) {
            expect(
              (m.dx - size.width / 2).abs() - r,
              greaterThan(size.height * 0.05),
              reason: why,
            );
          }
        }
        // The middle, where she is, is the camera's.
        expect(t.at(size.center(Offset.zero)), isNull, reason: '$size');
        // As a controller's: jump below, talk right, the spell left.
        final [j, k, l, u, look, stick] = [
          for (final c in const [
            TouchControl.jump, TouchControl.talk, TouchControl.cast, //
            TouchControl.spare, TouchControl.look, TouchControl.stick,
          ])
            t.centreOf(c),
        ];
        expect(j.dy > k.dy && k.dy > u.dy && (k.dy - l.dy).abs() < 1, true);
        expect(k.dx > j.dx && j.dx > l.dx && (j.dx - u.dx).abs() < 1, true);
        expect(look.dy > l.dy && look.dx < j.dx && stick.dx < look.dx, true);
      }
    },
  );

  test('sticks and buttons at once; a quick tap is not lost', () async {
    final t = (await load())..lay(screens[0].$1, screens[0].$2);
    final base = t.centreOf(TouchControl.stick);
    t.down(1, base);
    expect(t.ask().any, false);
    // Its base stays where it is; a little is a walk, all the way a run.
    t.move(1, base - Offset(0, t.radiusOf(TouchControl.stick) * 0.3));
    expect(t.ask().y, inInclusiveRange(0.2, 0.5));
    t.move(1, base - const Offset(0, 100));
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
    // The camera's stick, while she runs.
    final look = t.centreOf(TouchControl.look);
    t
      ..down(4, look)
      ..move(4, look + const Offset(100, 0));
    a = t.ask();
    expect((a.y, a.lookX, a.lookY), (1, 1, 0));
    t
      ..up(4)
      ..up(1);
    expect(t.ask().any, false);
  });

  test('talk works beside someone; while they talk, anywhere', () async {
    final t = (await load())..lay(screens[2].$1, screens[2].$2);
    expect(t.at(t.centreOf(TouchControl.talk)), TouchControl.talk);
    expect(t.works(TouchControl.talk), false);
    t.canTalk = true;
    expect(t.works(TouchControl.talk), true);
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
    final run1 = await w.startGesture(
      touch.centreOf(TouchControl.stick),
      pointer: 7,
    );
    await run1.moveBy(const Offset(0, -70));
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
    // The second stick turns it too.
    final was = s.camera.yaw;
    final look2 = await w.startGesture(
      touch.centreOf(TouchControl.look),
      pointer: 10,
    );
    await look2.moveBy(const Offset(60, 0));
    await run(15);
    expect((s.camera.yaw - was).abs(), greaterThan(0.2));
    await look2.up();
    await w.pumpWidget(const SizedBox());
    await w.pump(const Duration(seconds: 1));
  });
}
