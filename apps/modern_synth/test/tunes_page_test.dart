import 'package:app_shell/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:modern_synth/src/tunes.dart';
import 'package:synth_engine/synth_engine.dart';

import 'support.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

/// Lets what works beside the screen get on until [done].
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 600 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }
  expect(done(), isTrue);
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.scrollUntilVisible(
    _key(key),
    120,
    scrollable: find
        .descendant(of: _key('tune-page'), matching: find.byType(Scrollable))
        .first,
  );
  await tester.pump();
  await tester.tap(_key(key));
  await tester.pump();
}

void main() {
  testWidgets('from the menu to the six tunes, one opened, and back', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    b.c.press(60);
    await tester.tap(_key('menu'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(_key('menu:tunes'));
    await tester.pumpAndSettle();
    await tester.tap(_key('menu:tunes'));
    await tester.pumpAndSettle();
    expect(b.c.isDown(60), isFalse);
    for (final id in readyTunes.keys) {
      expect(_key('tune:$id'), findsOneWidget);
    }
    await tester.tap(_key('tune:lowlands'));
    await _until(tester, () => _key('tune-play').evaluate().isNotEmpty);
    expect(find.textContaining('late-night soul'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_key('tune-list'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_key('tune-list'), findsNothing);
    expect(_key('menu'), findsOneWidget);
    await b.close();
  });

  testWidgets('by hand: played, changed, saved three ways, read back', (
    tester,
  ) async {
    final (t, speaker, services) = await openTunes(tester, phone);
    final locker = services.locker;
    await tester.tap(_key('tune-play'));
    await tester.pump();
    expect(_key('tune-working'), findsOneWidget);
    await _until(tester, () => speaker.playing);
    expect(_key('tune-working'), findsNothing);
    await tester.tap(_key('tune-play'));
    await tester.pump();
    expect(speaker.playing, isFalse);

    await tester.drag(_key('part-level:1'), const Offset(-40, 0));
    await tester.pump();
    expect(t.tune!.parts[1].level, lessThan(-4));
    await tester.tap(_key('part-on:0'));
    await tester.pump();
    expect(t.tune!.parts[0].off, isTrue);
    await tester.tap(_key('part-on:0'));
    await tester.drag(_key('tune-speed'), const Offset(60, 0));
    await tester.pump();
    expect(t.tune!.speed, greaterThan(1));
    expect(speaker.playing, isFalse);

    List<AssetInfo> all = const [];
    Future<void> look() async =>
        all = (await tester.runAsync(() => locker.list()))!;
    await _tap(tester, 'tune-wav');
    await _until(tester, () => _key('clip').evaluate().isNotEmpty);
    expect(find.text('It did not clip.'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await look();
    expect(all.single.extension, 'wav');
    final wav = readWav(
      (await tester.runAsync(() async => (await locker.read(all[0]))!))!,
    );
    expect(wav.channels, hasLength(2));
    expect(wav.seconds, closeTo(t.seconds, 0.1));
    expect(Report.of(wav).loudness, closeTo(-15, 1.5));

    await _tap(tester, 'tune-parts');
    await _until(
      tester,
      () => find.text('Saved 2 WAVs.').evaluate().isNotEmpty,
    );
    await _tap(tester, 'tune-save');
    await _until(tester, () => !t.changed);
    await look();
    expect(all, hasLength(4));

    // A change, then leaving: asked first. Then the saved one again.
    await tester.pumpAndSettle();
    final speed = t.tune!.speed;
    t.setSpeed(0.5);
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave this tune?'), findsOneWidget);
    await tester.tap(_key('leave'));
    await tester.pumpAndSettle();
    await tester.tap(_key('tune-open'));
    await _until(tester, () => _key('saved:Small tune').evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    await tester.tap(_key('saved:Small tune'));
    await _until(tester, () => t.tune != null);
    expect(t.tune!.speed, speed);
    await tester.pumpWidget(const SizedBox());
    t.dispose();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
  });

  for (final (where, size) in [
    ('phone', phone),
    ('sideways', phoneSideways),
    ('retroid', retroid),
    ('desktop', desktop),
  ]) {
    for (final letters in [1.0, 1.3]) {
      testWidgets('tunes do not overflow: $where, letters x$letters', (
        tester,
      ) async {
        for (final tune in ['', 'beethoven_quartet_4']) {
          final (t, _, _) = await openTunes(
            tester,
            size,
            textScale: letters,
            tune: tune,
          );
          if (tune.isNotEmpty) {
            t.setLevel(0, -29.5);
            await tester.pump();
          }
          expect(tester.takeException(), isNull);
          final list = _key(tune.isEmpty ? 'tune-list' : 'tune-page');
          await tester.drag(list, const Offset(0, -3000));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          t.dispose();
        }
      });
    }
  }
}
