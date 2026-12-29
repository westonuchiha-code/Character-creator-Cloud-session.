import 'dart:io';

import 'package:app_shell/app_shell.dart' show AssetInfo;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:modern_synth/src/controller.dart';
import 'package:modern_synth/src/ui/controls.dart';
import 'package:modern_synth/src/ui/look.dart';
import 'package:modern_synth/src/ui/only_this.dart';
import 'package:modern_synth/src/ui/pages.dart';
import 'package:modern_synth/src/ui/play_strip.dart';
import 'package:modern_synth/src/ui/sound_menu.dart';
import 'package:modern_synth/src/ui/sounds_page.dart';
import 'package:synth_engine/synth_engine.dart';

import 'support.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

Future<void> _goTo(WidgetTester tester, String page) async {
  await tester.ensureVisible(_key('tab:$page'));
  await tester.pumpAndSettle();
  await tester.tap(_key('tab:$page'));
  await tester.pumpAndSettle();
}

/// The round part of a knob or switch, which is what is touched.
Finder _dial(Finder control) =>
    find.descendant(of: control, matching: find.byType(GestureDetector)).first;

/// Changes one control the way a hand would and says what it became.
Future<void> _work(
  WidgetTester tester,
  SynthController c,
  Module m,
  String id,
) async {
  final p = paramById[id]!;
  final control = find.byKey(controlKey(id, m.where));
  expect(control, findsOneWidget, reason: '$id is on the page');
  await tester.ensureVisible(control);
  await tester.pumpAndSettle();
  final before = c[id];
  switch (kindOf(p)) {
    case ControlKind.knob:
      final up = toUnit(p, before) < 0.5;
      await tester.drag(_dial(control), Offset(0, up ? -70 : 70));
    case ControlKind.toggle:
      await tester.tap(_dial(control));
    case ControlKind.waves:
      final other = p.choices![(before.round() + 1) % p.choices!.length];
      await tester.tap(_key('wave:$id:$other'));
    case ControlKind.picker:
      await tester.tap(control);
      await tester.pumpAndSettle();
      expect(find.text(p.about), findsOneWidget);
      final other = p.choices![(before.round() + 1) % p.choices!.length];
      await tester.ensureVisible(_key('choice:$other'));
      await tester.pumpAndSettle();
      await tester.tap(_key('choice:$other'));
  }
  await tester.pumpAndSettle();
  expect(c[id], isNot(before), reason: '$id was turned');
}

/// On the page of ready sounds: looks for [id] by its name and taps it.
Future<void> _find(
  WidgetTester tester,
  String words, {
  String? id,
  String front = 'sound',
}) async {
  id ??= words;
  Future<void> until(Finder f) async {
    for (var i = 0; i < 80 && f.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  await until(_key('found'));
  await tester.pumpAndSettle();
  await tester.enterText(_key('sounds-search'), words.replaceAll('_', ' '));
  await tester.pumpAndSettle();
  await tester.tap(_key('$front:$id'));
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
}

void main() {
  testWidgets('the screen loads with the keys and the first page', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    expect(find.text('New sound'), findsOneWidget);
    expect(_key('keys'), findsOneWidget);
    expect(find.byKey(controlKey('filter.cutoff', 'main')), findsOneWidget);
    for (final p in synthPages) {
      expect(_key('tab:${p.id}'), findsOneWidget);
    }
    await b.close();
  });

  for (final (where, size) in const [('phone', phone), ('Retroid', retroid)]) {
    testWidgets('every control can be reached and turned ($where)', (
      tester,
    ) async {
      final b = await openScreen(tester, size);
      final c = b.c;
      await giveRecording(b, knock());
      final worked = <String>{};
      for (final page in synthPages) {
        await _goTo(tester, page.id);
        for (final m in modulesOf(page.id)) {
          for (final id in m.ids) {
            await _work(tester, c, m, id);
            worked.add(id);
          }
        }
      }
      // The slider between two sounds, what layers answer to and a
      // pattern's steps have panels and tests of their own.
      expect(worked, {
        for (final p in params)
          if (p.id != SynthController.place &&
              p.section != 'zone' &&
              rowOf(p) == null)
            p.id,
      });
      await b.close();
    });
  }

  testWidgets('a knob: one drag is one undo, right is more, double tap '
      'is the default, long press explains and takes a typed value', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    final knob = _dial(find.byKey(controlKey('filter.resonance', 'main')));
    final p = paramById['filter.resonance']!;

    await tester.drag(knob, const Offset(80, 0));
    await tester.pump();
    expect(c['filter.resonance'], greaterThan(p.def));
    expect(find.text(showValue(p, c['filter.resonance'])), findsWidgets);
    c.undo();
    expect(c['filter.resonance'], p.def);
    expect(c.canUndo, isFalse);

    await tester.drag(knob, const Offset(0, -80));
    await tester.pump();
    expect(c['filter.resonance'], greaterThan(p.def));
    await tester.tap(knob);
    await tester.pump(kDoubleTapMinTime);
    await tester.tap(knob);
    await tester.pumpAndSettle();
    expect(c['filter.resonance'], p.def);

    await tester.longPress(knob);
    await tester.pumpAndSettle();
    expect(find.text(p.about), findsOneWidget);
    await tester.enterText(_key('typed'), '0,75');
    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();
    expect(c['filter.resonance'], 0.75);

    await tester.longPress(knob);
    await tester.pumpAndSettle();
    await tester.enterText(_key('typed'), 'loud');
    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();
    expect(find.text('Type a number'), findsOneWidget);
    await tester.tap(_key('default'));
    await tester.pumpAndSettle();
    expect(c['filter.resonance'], p.def);
    await b.close();
  });

  testWidgets('keys play through the output; the front edge is louder', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    final keys = tester.getRect(_key('keys'));
    final soft = await tester.startGesture(
      Offset(keys.left + 10, keys.bottom - keys.height * 0.3),
    );
    await tester.pump();
    expect(b.out.on, hasLength(1));
    expect(b.out.on.single.$1, 48, reason: 'the lowest key is C3');
    expect(b.c.isDown(48), isTrue);
    await soft.up();
    await tester.pump();
    expect(b.out.off, [48]);
    final hard = await tester.startGesture(
      Offset(keys.left + 10, keys.bottom - 4),
    );
    await hard.up();
    await tester.pump();
    expect(b.out.on.last.$2, greaterThan(b.out.on.first.$2));
    expect(velocityAt(1), 1);

    // A computer's keyboard plays too.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
    expect(b.out.on.last.$1, 52);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
    expect(b.out.off.last, 52);
    // One still held when the menu opens doesn't stick.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyG);
    expect(b.out.on.last.$1, 55);
    await tester.tap(_key('menu'));
    await tester.pumpAndSettle();
    expect(b.out.off.last, 55);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyG);
    await b.close();
  });

  testWidgets('octave, Hold, the bender springs back, the wheel stays', (
    tester,
  ) async {
    final b = await openScreen(tester, retroid);
    final c = b.c;
    await tester.tap(_key('oct-up'));
    await tester.pump();
    expect(c.octave, 4);
    expect(find.text('C4'), findsOneWidget);
    await tester.tap(_key('oct-down'));
    await tester.tap(_key('oct-down'));
    await tester.pump();
    expect(c.octave, 2);

    await tester.tap(_key('hold'));
    await tester.pump();
    expect(c.hold, isTrue);
    await tester.tapAt(
      tester.getRect(_key('keys')).bottomLeft + const Offset(8, -8),
    );
    await tester.pump();
    expect(c.isDown(36), isTrue, reason: 'held after the finger is gone');
    expect(b.out.off, isEmpty);
    await tester.tap(_key('hold'));
    await tester.pump();
    expect(b.out.off, [36]);

    final bend = tester.getRect(_key('bend'));
    final finger = await tester.startGesture(
      bend.topCenter + const Offset(0, 6),
    );
    await tester.pump();
    expect(c.bend, greaterThan(0.8));
    await finger.moveTo(bend.bottomCenter - const Offset(0, 22));
    expect(c.bend, lessThan(-0.8));
    await finger.up();
    await tester.pump();
    expect(c.bend, 0);
    expect(b.out.bends.last, 0);

    final wheel = tester.getRect(_key('wheel'));
    await tester.tapAt(wheel.topCenter + const Offset(0, 6));
    await tester.pump();
    expect(c.wheel, greaterThan(0.8));
    expect(b.out.wheels.last, c.wheel);
    await b.close();
  });

  testWidgets('the recording page: trim and loop by hand, and hearing '
      'only the recording', (tester) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    await _goTo(tester, 'rec');
    expect(_key('rec-mic'), findsOneWidget);
    expect(_key('rec-file'), findsOneWidget);
    expect(_key('rec-locker'), findsOneWidget);
    expect(_key('trim'), findsNothing);

    await giveRecording(b, knock());
    await tester.pumpAndSettle();
    expect(find.text('Door knock'), findsOneWidget);
    expect(c['rec.level'], greaterThan(0));
    expect(b.out.made, isNotNull);

    final trim = tester.getRect(_key('trim'));
    // The top half moves the start and the end.
    await tester.dragFrom(
      trim.topLeft + const Offset(4, 10),
      Offset(trim.width * 0.25, 0),
    );
    await tester.pump();
    expect(c['rec.start'], closeTo(0.25, 0.08));
    await tester.dragFrom(
      trim.topRight + const Offset(-4, 10),
      Offset(-trim.width * 0.2, 0),
    );
    await tester.pump();
    expect(c['rec.end'], closeTo(0.8, 0.08));
    expect(c['rec.loopEnd'], 1);

    // With the loop on, the bottom half moves the loop.
    c.setAll({'rec.loop': 1});
    await tester.pump();
    final end = trim.left + trim.width * c['rec.end'];
    await tester.dragFrom(
      Offset(end - 4, trim.bottom - 8),
      Offset(-trim.width * 0.2, 0),
    );
    await tester.pump();
    expect(c['rec.loopEnd'], lessThan(0.8));
    expect(c['rec.end'], closeTo(0.8, 0.08));

    // Grains: the dot in the middle is where they come from.
    c.setAll({'grain.level': 0.6, 'grain.place': 0.5});
    await tester.pump();
    final from = trim.left + trim.width * c['rec.start'];
    final long = end - from;
    await tester.dragFrom(
      Offset(from + long / 2, trim.center.dy),
      Offset(-long * 0.3, 0),
    );
    await tester.pump();
    expect(c['grain.place'], closeTo(0.2, 0.08));
    expect(c['rec.end'], closeTo(0.8, 0.08));

    // The new sound's oscillator is on, so the way out is offered.
    expect(c['osc1.level'], greaterThan(0));
    await tester.ensureVisible(_key('only:rec.level'));
    await tester.tap(_key('only:rec.level'));
    await tester.pumpAndSettle();
    for (final id in sourceLevels) {
      expect(c[id] > 0, id == 'rec.level' || id == 'grain.level', reason: id);
    }
    expect(_key('only:rec.level'), findsNothing);
    c.undo();
    await tester.pump();
    expect(c['osc1.level'], greaterThan(0));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await b.close();
  });

  testWidgets('an instrument file: who made it, its terms, and played as it '
      'was recorded', (tester) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    await _goTo(tester, 'rec');
    await giveRecording(b, await tester.runAsync(smallInstrument) ?? knock());
    await tester.pumpAndSettle();
    expect(find.text('Small harp'), findsOneWidget);
    expect(_key('trim'), findsNothing);
    expect(b.out.made!.notes, hasLength(2));

    c.turn('filter.cutoff', 300);
    await tester.ensureVisible(_key('as-recorded'));
    await tester.tap(_key('as-recorded'));
    await tester.pumpAndSettle();
    expect(c['osc1.level'], 0);
    expect(c['rec.level'], 0.8);
    expect(c['filter.cutoff'], 20000);
    c.undo();
    expect(c['osc1.level'], greaterThan(0));

    await tester.ensureVisible(_key('terms'));
    await tester.tap(_key('terms'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Use it for anything.'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await b.close();
  });

  testWidgets('connections: made, changed and taken away on their page, '
      'each one step to undo', (tester) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    Future<void> tap(String k) async {
      await tester.ensureVisible(_key(k));
      await tester.pumpAndSettle();
      await tester.tap(_key(k));
      await tester.pumpAndSettle();
    }

    await _goTo(tester, 'links');
    await tap('link-add');
    await tap('mover:velocity');
    await tap('part:osc1');
    expect(_key('to:osc1.level'), findsOneWidget);
    // What can't be moved isn't offered.
    expect(_key('to:osc1.wave'), findsNothing);
    await tap('part:echo');
    await tap('to:echo.mix');
    expect(c.links, const [Link('velocity', 'echo.mix', 0.3)]);
    expect(find.text('0.00 to 0.30'), findsOneWidget);
    expect(find.text('Echo: Amount'), findsOneWidget);

    await tester.drag(_key('link:0:by'), const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(c.links.single.by, isNot(0.3));
    c.undo();
    await tester.pumpAndSettle();
    expect(c.links.single.by, 0.3);

    await tap('link:0:through');
    await tap('mover:wheel');
    expect(c.links.single.through, 'wheel');
    await tap('link:0:novibrato');
    expect(c['voice.wheel'], 0);
    expect(_key('link:0:novibrato'), findsNothing);
    await tap('link:0:through');
    await tap('mover:none');
    expect(c.links.single.through, isNull);
    await tap('link:0:from');
    await tap('mover:lfo2');
    await tap('link:0:to');
    await tap('part:filter');
    await tap('to:filter.cutoff');
    expect(c.links, const [Link('lfo2', 'filter.cutoff', 0.3)]);
    // It is saved with the sound.
    expect(c.patch.toText(), contains('"to": "filter.cutoff"'));
    await tap('link:0:remove');
    expect(c.links, isEmpty);
    expect(_key('link:0:from'), findsNothing);
    await b.close();
  });

  testWidgets('two sounds: chosen, slid between, each with its own knobs', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    Future<void> tap(String k) async {
      await tester.ensureVisible(_key(k));
      await tester.pumpAndSettle();
      await tester.tap(_key(k));
      await tester.pumpAndSettle();
    }

    expect(_key('side:0'), findsNothing);
    await _goTo(tester, 'blend');
    await tap('second-choose');
    await _find(tester, 'glass_bell', front: 'second');
    for (var i = 0; i < 40 && c.second == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(c.second!.name, 'Glass bell');
    expect(find.text('Glass bell'), findsOneWidget);

    await tester.drag(
      find.byKey(controlKey('blend.place')),
      const Offset(60, 0),
    );
    await tester.pumpAndSettle();
    expect(c['blend.place'], greaterThan(0.4));

    // The switch at the top changes what every knob shows and turns.
    final first = c['filter.cutoff'];
    await tap('side:1');
    expect(c['filter.cutoff'], 14000);
    await _goTo(tester, 'main');
    expect(find.text('14.00 kHz'), findsOneWidget);
    await tap('side:0');
    expect(c['filter.cutoff'], first);

    // Something can move the slider.
    await _goTo(tester, 'blend');
    await tap('side-name:1');
    await tap('move-place');
    await tap('move-this');
    await tap('mover:wheel');
    expect(c.patch.links.single.to, 'blend.place');

    await tap('second-remove');
    expect(c.second, isNull);
    expect(_key('side:0'), findsNothing);
    expect(_key('second-choose'), findsOneWidget);
    await b.close();
  });

  testWidgets('layers: added, given keys and volume, chosen, taken away', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    Future<void> tap(String k) async {
      await tester.ensureVisible(_key(k));
      await tester.pumpAndSettle();
      await tester.tap(_key(k));
      await tester.pumpAndSettle();
    }

    expect(_key('which'), findsNothing);
    await _goTo(tester, 'layers');
    await tap('layer-add');
    await _find(tester, 'glass_bell', front: 'add');
    for (var i = 0; i < 40 && c.layers == 0; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(c.shown.name, 'Glass bell');

    // A split: press the box, then the key.
    await tap('zone.low:1');
    expect(find.text('Press a key'), findsOneWidget);
    c
      ..press(60)
      ..release(60);
    await tester.pumpAndSettle();
    expect(c.patch.layers.single['zone.low'], 60);
    expect(find.text('C4'), findsOneWidget);
    // Only that one key was taken.
    c
      ..press(72)
      ..release(72);
    expect(c.patch.layers.single['zone.low'], 60);
    await tap('zone.high:0');
    c
      ..press(59)
      ..release(59);
    await tester.pumpAndSettle();
    expect(c.patch['zone.high'], 59);

    final loud = c.patch['voice.volume'];
    await tester.ensureVisible(_key('layer-volume:0'));
    await tester.pumpAndSettle();
    await tester.drag(_key('layer-volume:0'), const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(c.patch['voice.volume'], lessThan(loud));
    expect(c.layer, 1, reason: 'the knobs stay where they were');

    await tester.ensureVisible(_key('zone-touch:1'));
    await tester.pumpAndSettle();
    final box = tester.getRect(_key('zone-touch:1'));
    await tester.dragFrom(
      box.centerLeft + const Offset(24, 0),
      Offset(box.width / 2, 0),
    );
    await tester.pumpAndSettle();
    expect(c.patch.layers.single['zone.soft'], greaterThan(0.2));

    // The switch at the top.
    await tap('which');
    await tester.tap(_key('which:0:0'));
    await tester.pumpAndSettle();
    expect(c.layer, 0);
    expect(c.shown.name, 'New sound');

    await tap('layer-remove:1');
    expect(c.layers, 0);
    expect(_key('which'), findsNothing);
    await b.close();
  });

  testWidgets('a knob\'s own window lets something move it, and the knob '
      'shows how far', (tester) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    await tester.longPress(
      _dial(find.byKey(controlKey('filter.cutoff', 'main'))),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(_key('move-this'));
    await tester.pumpAndSettle();
    await tester.tap(_key('move-this'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(_key('mover:lfo1'));
    await tester.pumpAndSettle();
    await tester.tap(_key('mover:lfo1'));
    await tester.pumpAndSettle();
    expect(c.links.single.to, 'filter.cutoff');
    expect(_key('link:0:from'), findsOneWidget);
    expect(_key('link:0:to'), findsNothing);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    KnobPainter painter(String id) =>
        tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: find.byKey(controlKey(id, 'main')),
                    matching: find.byWidgetPredicate(
                      (w) => w is CustomPaint && w.painter is KnobPainter,
                    ),
                  ),
                )
                .painter!
            as KnobPainter;
    final (lo, hi) = painter('filter.cutoff').moved!;
    expect(lo, lessThan(painter('filter.cutoff').u));
    expect(hi, greaterThan(painter('filter.cutoff').u));
    expect(painter('filter.resonance').moved, isNull);

    // As many as there can be, and then no more are offered.
    for (var i = 0; i < 40; i++) {
      c.addLink(const Link('wheel', 'echo.mix', 0.1));
    }
    expect(c.links, hasLength(Link.most));
    await _goTo(tester, 'links');
    expect(_key('link-add'), findsNothing);
    expect(tester.takeException(), isNull);
    await b.close();
  });

  testWidgets('the FM and wave pages: pictures of every choice, what each '
      'operator does, and a way to hear only this', (tester) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    await _goTo(tester, 'fm');
    expect(find.text('You hear it'), findsNWidgets(3));
    expect(find.text('Shakes 1'), findsOneWidget);
    for (var i = 0; i < fmWirings.length; i++) {
      c.turn('fm.wiring', i.toDouble());
      c.turn('fm.feedback', i.isEven ? 0.5 : 0);
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
    expect(find.text('You hear it'), findsNWidgets(6));
    for (final (page, level) in [
      ('fm', 'fm.level'),
      ('morph', 'morph.level'),
      ('string', 'string.level'),
      ('blow', 'blow.level'),
    ]) {
      await _goTo(tester, page);
      c.setAll({level: 0.7, 'osc1.level': 0.5});
      await tester.pump();
      await tester.ensureVisible(_key('only:$level'));
      await tester.pumpAndSettle();
      await tester.tap(_key('only:$level'));
      await tester.pumpAndSettle();
      expect(c[level], 0.7);
      expect(c['osc1.level'], 0);
      expect(_key('only:$level'), findsNothing);
    }
    for (var i = 0; i < morphWaves.length; i++) {
      c.setAll({'morph.wave': i.toDouble(), 'morph.place': i / 9});
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
    await b.close();
  });

  testWidgets('a curve is drawn: points dragged, added, set exactly and '
      'removed, a shape chosen, connected', (tester) async {
    final b = await openScreen(tester, retroid);
    final c = b.c;
    await _goTo(tester, 'draw');
    Future<void> show(String key) async {
      await tester.ensureVisible(_key(key));
      await tester.pumpAndSettle();
    }

    await show('curve:draw1');
    // Where a point is on the screen, as the picture draws it.
    Offset at(double x, double y) {
      final r = tester.getRect(_key('curve:draw1'));
      return Offset(
        r.left + 14 + x * (r.width - 28),
        r.center.dy - y * (r.height / 2 - 14),
      );
    }

    Future<void> drag(Offset from, Offset to) async {
      final g = await tester.startGesture(from);
      for (var i = 1; i <= 10; i++) {
        await g.moveTo(Offset.lerp(from, to, i / 10)!);
      }
      await g.up();
      await tester.pump();
    }

    await drag(at(1 / 3, 0), at(.2, .8));
    expect(c['draw1.points'], 4);
    expect(c['draw1.point2'], closeTo(.8, .03));
    expect(
      c['draw1.wide1'] / (c['draw1.wide1'] + c['draw1.wide2']),
      closeTo(.3, .03),
    );
    // One drag, one undo.
    c.undo();
    expect(c['draw1.point2'], 0);
    await tester.pump();
    await drag(at(1 / 3, 0), at(.2, .8));
    // The ends only go up and down.
    await drag(at(0, 0), at(.4, -.5));
    expect(c['draw1.point1'], closeTo(-.5, .03));
    expect(
      tester.widget<Text>(_key('says:draw1')).data,
      'Point 1: at 0.00 s, \u221250%',
    );
    // Never past the next one.
    await drag(at(.2, .8), at(.95, .8));
    expect(c['draw1.wide2'], lessThan(.05));

    c.turn('draw1.stay', 4);
    await tester.tapAt(at(.85, .7));
    await tester.pump();
    expect(c['draw1.points'], 5);
    expect(c['draw1.stay'], 5);
    expect(c['draw1.point4'], closeTo(.7, .03));
    await show('higher:draw1');
    await tester.tap(_key('higher:draw1'));
    await tester.pump();
    expect(c['draw1.point4'], closeTo(.75, .03));
    await tester.tap(_key('remove:draw1'));
    await tester.pump();
    expect(c['draw1.points'], 4);
    expect(c['draw1.stay'], 4);

    await show('shape:draw1:0');
    await tester.tap(_key('shape:draw1:0'));
    await tester.pump();
    expect((c.patch.toJson()['draw1']! as Map)['point'], [-1, 1]);
    await show('connect:draw1');
    await tester.tap(_key('connect:draw1'));
    await tester.pump();
    expect(c.links.single, const Link('draw1', 'filter.cutoff', .35));
    expect(_key('connect:draw1'), findsNothing);
    await b.close();
  });

  testWidgets('a scale and a chord are chosen by hand and are in the sound', (
    tester,
  ) async {
    final b = await openScreen(tester, retroid);
    await _goTo(tester, 'scale');
    for (final (id, to) in [
      ('scale.keep', 'dorian'),
      ('scale.tuning', 'pure'),
      ('chord.kind', 'in_key'),
    ]) {
      final control = find.byKey(controlKey(id, 'ctl'));
      await tester.ensureVisible(control);
      await tester.pumpAndSettle();
      await tester.tap(control);
      await tester.pumpAndSettle();
      await tester.ensureVisible(_key('choice:$to'));
      await tester.pumpAndSettle();
      await tester.tap(_key('choice:$to'));
      await tester.pumpAndSettle();
    }
    final j = b.c.patch.toJson();
    expect(j['scale'], {'tuning': 'pure', 'keep': 'dorian'});
    expect(j['chord'], {'kind': 'in_key'});
    await b.close();
  });

  testWidgets('the synthesizer recorded into itself, and another sound', (
    tester,
  ) async {
    final b = await openScreen(tester, retroid);
    final c = b.c;
    await _goTo(tester, 'rec');
    Future<void> tapAndWait(String key) async {
      await tester.ensureVisible(_key(key));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(_key(key));
        for (var i = 0; i < 100; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          await Future<void>.delayed(const Duration(milliseconds: 20));
          if (c.recording != null && !c.preparing) break;
        }
      });
      await tester.pumpAndSettle();
    }

    final name = c.patch.name;
    await tapAndWait('rec-itself');
    expect(c.patch.made!.name, name);
    expect(_key('trim'), findsOneWidget);
    c.undo();
    await tester.pumpAndSettle();
    expect(_key('trim'), findsNothing);
    await tester.ensureVisible(_key('rec-sound'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(_key('rec-sound'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text('Which sound should be recorded?'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await b.close();
  });

  testWidgets('a file that is not a WAV is refused in plain words', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    final dir = Directory.systemTemp.createTempSync('modern_synth_file');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/song.mp3')
      ..writeAsBytesSync(List.filled(4000, 7));
    const channel = MethodChannel('plugins.flutter.io/file_selector');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => [file.path],
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await _goTo(tester, 'rec');
    await tester.tap(_key('rec-file'));
    for (var i = 0; i < 40 && _key('said').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    final said = tester.widget<Text>(_key('said')).data!;
    expect(said, contains('song.mp3'));
    expect(said, contains('not a WAV file'));
    expect(said, contains('Only WAV recordings work here'));
    expect(b.c.recording, isNull);
    await b.close();
  });

  testWidgets('effects: the strip lights what is on and goes to it', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    await _goTo(tester, 'fx');
    bool lit(String s) => tester
        .widgetList<Semantics>(
          find.ancestor(
            of: find.byKey(ValueKey('effect:$s')),
            matching: find.byType(Semantics),
          ),
        )
        .any((w) => w.properties.selected ?? false);
    expect(lit('squeeze'), isFalse);
    c.turn('squeeze.much', 0.5);
    c.turn('eq.low', -3);
    await tester.pump();
    expect(lit('squeeze'), isTrue);
    expect(lit('eq'), isTrue);
    expect(lit('crush'), isFalse);

    final knob = find.byKey(controlKey('squeeze.much', 'ctl'));
    expect(knob.hitTestable(), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('effect:squeeze')));
    await tester.tap(find.byKey(const ValueKey('effect:squeeze')));
    await tester.pumpAndSettle();
    expect(knob.hitTestable(), findsOneWidget);
    await b.close();
  });

  testWidgets('a star keeps a ready sound among the favourites', (
    tester,
  ) async {
    final b = await openScreen(tester, retroid);
    final c = b.c;
    await tester.tap(_key('menu'));
    await tester.pumpAndSettle();
    await tester.tap(_key('menu:sounds'));
    await _find(tester, 'coin', id: 'coin_up');
    await tester.tap(_key('star:coin_up'));
    await tester.pumpAndSettle();
    expect(c.starred, {'coin_up'});
    await tester.tap(_key('sounds-clear'));
    await tester.pumpAndSettle();
    await tester.tap(_key('kind:stars'));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is ListTile &&
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('sound:'),
      ),
      findsOneWidget,
    );
    await tester.tap(_key('star:coin_up'));
    await tester.pumpAndSettle();
    expect(c.starred, isEmpty);
    expect(find.textContaining('Tap the star'), findsOneWidget);
    await b.close();
  });

  testWidgets('the ready sounds: by kind, by word, heard and played', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    await tester.tap(_key('menu'));
    await tester.pumpAndSettle();
    await tester.tap(_key('menu:sounds'));
    await _find(tester, 'coin', id: 'coin_up');
    expect(c.patch.name, 'Coin');
    await tester.tap(_key('sounds-clear'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      _key('kind:Drums'),
      _key('kinds'),
      const Offset(-120, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(_key('kind:Drums'));
    await tester.pumpAndSettle();
    expect(_key('sound:coin_up'), findsNothing);
    expect(_key('sound:boom_drop'), findsOneWidget);
    await tester.enterText(_key('sounds-search'), 'kick click');
    await tester.pumpAndSettle();
    expect(_key('sound:tight_kick'), findsOneWidget);
    expect(_key('sound:boom_drop'), findsNothing);

    // A tap opens it and plays its own notes; another stops them.
    b.out.on.clear();
    await _find(tester, 'tight_kick');
    expect(c.patch.name, 'Tight kick');
    expect(c.demo, isTrue);
    expect(b.out.on, isNotEmpty);
    await tester.tap(_key('sound:tight_kick'));
    await tester.pump();
    expect(c.demo, isFalse);
    final before = b.out.on.length;
    await tester.pump(const Duration(seconds: 3));
    expect(b.out.on.length, before);
    expect(b.out.off, contains(c.patch.play.first.key));
    await tester.tap(_key('sound:tight_kick'));
    await tester.pump(const Duration(seconds: 3));
    expect(b.out.on.length, before + c.patch.play.length);
    expect(c.demo, isFalse);

    // Leaving stops it.
    await tester.tap(_key('sound:tight_kick'));
    await tester.pump();
    await tester.tap(_key('sounds-back'));
    await tester.pumpAndSettle();
    expect(c.demo, isFalse);

    // Every one of them opens.
    final all = (await tester.runAsync(ReadySound.all))!;
    expect(all.length, greaterThan(160));
    for (final s in all) {
      final p = (await tester.runAsync(s.read))!;
      expect(p.name, s.name);
    }
    await b.close();
  });

  testWidgets('a finger slides up its key and the note stays; sideways it '
      'plays the next', (tester) async {
    final b = await openScreen(tester, phone);
    final keys = tester.getRect(_key('keys'));
    final g = await tester.startGesture(keys.bottomLeft + const Offset(8, -12));
    await tester.pump();
    final key = b.out.on.single.$1;
    await g.moveBy(Offset(0, -keys.height * 0.8));
    expect(b.out.on.length, 1);
    expect(b.out.fingers.last, (key, 1.0));
    await g.moveBy(Offset(0, keys.height * 0.8));
    expect(b.out.fingers.last, (key, 0.0));
    await g.moveBy(Offset(keys.width / 8, 0));
    expect(b.out.off, [key]);
    expect(b.out.on.last.$1, key + 2);
    await g.up();
    expect(b.c.playedMoves, isNotEmpty);
    await b.close();
  });

  for (final (where, size) in [
    ('phone', phone),
    ('retroid', retroid),
    ('desktop', desktop),
  ]) {
    testWidgets('the touch pad: shown, moved, centred, connected ($where)', (
      tester,
    ) async {
      final b = await openScreen(tester, size);
      final c = b.c;
      expect(_key('pad'), findsNothing);
      await tester.tap(_key('show-pad'));
      await tester.pumpAndSettle();
      final pad = tester.getRect(_key('pad'));
      final g = await tester.startGesture(pad.center);
      expect((c.patch['pad.x'], c.patch['pad.y']), (0, 0));
      await g.moveTo(pad.topRight + const Offset(-2, 2));
      expect((c.patch['pad.x'], c.patch['pad.y']), (1, 1));
      await g.moveTo(pad.bottomLeft + const Offset(2, -2));
      expect((c.patch['pad.x'], c.patch['pad.y']), (-1, -1));
      await g.up();
      await tester.pump(const Duration(seconds: 1));
      // It stays, and a double tap brings it back to the middle.
      expect(c.patch['pad.x'], -1);
      for (final ms in const [5000, 5150]) {
        final tap = await tester.createGesture();
        await tap.down(
          pad.center + const Offset(30, 0),
          timeStamp: Duration(milliseconds: ms),
        );
        if (ms == 5000) expect(c.patch['pad.x'], greaterThan(0));
        await tap.up(timeStamp: Duration(milliseconds: ms + 40));
      }
      expect((c.patch['pad.x'], c.patch['pad.y']), (0, 0));

      await tester.tap(_key('choose:pady'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(_key('part:filter2'));
      await tester.pumpAndSettle();
      await tester.tap(_key('part:filter2'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(_key('to:filter2.cutoff'));
      await tester.pumpAndSettle();
      await tester.tap(_key('to:filter2.cutoff'));
      await tester.pumpAndSettle();
      expect(
        c.patch.links.where((l) => l.from == 'pady').first.to,
        'filter2.cutoff',
      );
      await tester.tap(_key('show-pad'));
      await tester.pumpAndSettle();
      expect(_key('pad'), findsNothing);
      await b.close();
    });
  }

  testWidgets('the pattern page: on, drawn, set exactly, connected, undone', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    await _goTo(tester, 'steps');
    await tester.tap(_key('steps-on'));
    await tester.pumpAndSettle();
    expect(c['arp.mode'], arpModes.indexOf('up'));
    expect(_key('steps-on'), findsNothing);

    Future<void> show(String key) async {
      await tester.ensureVisible(_key(key));
      await tester.pumpAndSettle();
    }

    // One sweep draws the row and is one step to undo.
    await show('row:touch');
    final r = tester.getRect(_key('row:touch'));
    final g = await tester.startGesture(r.bottomLeft + const Offset(4, -30));
    for (var i = 1; i <= 40; i++) {
      await g.moveTo(
        Offset(r.left + 4 + (r.width - 8) * i / 40, r.bottom - 30),
      );
      await tester.pump();
    }
    await g.up();
    await tester.pump();
    for (var i = 3; i <= 16; i++) {
      expect(c['seq.touch$i'], closeTo(0.52, 0.08), reason: '$i');
    }
    c.undo();
    await tester.pump();
    expect(c['seq.touch8'], 1);

    // One step, tapped and then set exactly.
    await show('row:shift');
    final h = tester.getRect(_key('row:shift'));
    await tester.tapAt(Offset(h.left + h.width * 4.5 / 16, h.center.dy - 22));
    await tester.pump();
    final v = c['seq.shift5'];
    expect(v, inInclusiveRange(9, 14));
    await show('step-more');
    await tester.tap(_key('step-more'));
    await tester.pump();
    expect(c['seq.shift5'], v + 1);
    await tester.tap(_key('step-less'));
    await tester.tap(_key('step-less'));
    await tester.pump();
    expect(c['seq.shift5'], v - 1);
    expect(find.textContaining('Step 5, how high'), findsOneWidget);

    await show('row:tie');
    final t = tester.getRect(_key('row:tie'));
    await tester.tapAt(Offset(t.left + t.width * 1.5 / 16, t.center.dy));
    expect(c['seq.tie2'], 1);
    await tester.tapAt(Offset(t.left + t.width * 1.5 / 16, t.center.dy));
    expect(c['seq.tie2'], 0);

    await show('steps-connect');
    await tester.tap(_key('steps-connect'));
    await tester.pump();
    expect(c.links.single, const Link('steps', 'filter.cutoff', 0.35));
    expect(_key('steps-connect'), findsNothing);
    await show('rhythm:2');
    await tester.tap(_key('rhythm:2'));
    expect(
      [for (var i = 1; i < 9; i++) c['seq.touch$i']],
      [0, 0, 1, 0, 0, 0, 1, 0],
    );
    await show('steps-chance');
    await tester.tap(_key('steps-chance'));
    await tester.pump();
    expect(c['seq.shift1'], 0);
    await show('steps-clear');
    await tester.tap(_key('steps-clear'));
    await tester.pump();
    for (final p in params.where((p) => p.section == 'seq')) {
      expect(c[p.id], p.def);
    }

    // The tempo is one for all layers.
    await tester.runAsync(() => c.addLayer(Patch(name: 'Second')));
    expect(c.layer, 1);
    c.turn('tempo.bpm', 90);
    expect(c['tempo.bpm'], 90);
    c.choose(0);
    expect(c['tempo.bpm'], 90);
    await b.close();
  });

  testWidgets('the menu: ready sounds, new, rename, undo, all notes off', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    final c = b.c;
    Future<void> menu(String item) async {
      await tester.tap(_key('menu'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(_key('menu:$item'));
      await tester.pumpAndSettle();
      await tester.tap(_key('menu:$item'));
      await tester.pumpAndSettle();
    }

    await tester.tap(_key('menu'));
    await tester.pumpAndSettle();
    for (final item in [
      'new',
      'sounds',
      'tunes',
      'open',
      'save',
      'wav',
      'rename',
      'undo',
      'off',
    ]) {
      expect(_key('menu:$item'), findsOneWidget);
    }
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(_key('menu'));
    await tester.pumpAndSettle();
    await tester.tap(_key('menu:sounds'));
    await _find(tester, 'acid_line');
    expect(c.patch.name, 'Acid line');
    await tester.tap(_key('sounds-back'));
    await tester.pumpAndSettle();
    expect(find.text('Acid line'), findsOneWidget);

    // A change, then leaving: asked first.
    c
      ..turn('filter.cutoff', 500)
      ..letGo();
    await tester.pump();
    await menu('undo');
    expect(c['filter.cutoff'], isNot(500));
    c
      ..turn('filter.cutoff', 500)
      ..letGo();
    await menu('new');
    expect(find.text('Leave this sound?'), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(c.patch.name, 'Acid line');
    await menu('new');
    await tester.tap(_key('leave'));
    await tester.pumpAndSettle();
    expect(c.patch.name, 'New sound');
    expect(c['filter.cutoff'], paramById['filter.cutoff']!.def);

    await menu('rename');
    await tester.enterText(_key('name'), 'Tin roof rain');
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    expect(c.patch.name, 'Tin roof rain');
    expect(find.text('Tin roof rain'), findsOneWidget);

    c.press(60);
    final before = b.out.quiet;
    await menu('off');
    expect(b.out.quiet, before + 1);
    expect(c.isDown(60), isFalse);
    await b.close();
  });

  testWidgets('saving a WAV: the note and how long it is held, then what '
      'was made', (tester) async {
    final b = await openScreen(tester, phone);
    final context = tester.element(_key('menu'));
    showDialog<void>(
      context: context,
      builder: (_) => WavDialog(c: b.c, locker: b.services.locker),
    );
    await tester.pumpAndSettle();
    expect(find.text('C4'), findsOneWidget);
    await tester.tap(_key('note-12'));
    await tester.tap(_key('note+1'));
    await tester.pump();
    expect(find.text('C#3'), findsOneWidget);
    expect(find.text('1.0 s'), findsOneWidget);
    await tester.ensureVisible(_key('held'));
    await tester.pumpAndSettle();
    await tester.drag(_key('held'), const Offset(-60, 0));
    await tester.pump();
    expect(find.text('1.0 s'), findsNothing);

    await tester.tap(_key('wav-save'));
    for (var i = 0; i < 400 && _key('clip').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(find.text('Saved to the Locker'), findsOneWidget);
    expect(find.text('Length'), findsOneWidget);
    expect(find.text('Loudness'), findsOneWidget);
    expect(find.text('Loudest peak'), findsOneWidget);
    expect(find.text('It did not clip.'), findsOneWidget);
    final saved = await tester.runAsync(() => b.services.locker.list());
    expect(saved!.single.extension, 'wav');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await b.close();
  });

  testWidgets('saving a chord as a loop, and what was just played', (
    tester,
  ) async {
    final b = await openScreen(tester, phone);
    b.c
      ..turn('tempo.bpm', 240)
      ..press(48)
      ..release(48);
    Future<Audio> save(List<String> taps) async {
      showDialog<void>(
        context: tester.element(_key('menu')),
        builder: (_) => WavDialog(c: b.c, locker: b.services.locker),
      );
      await tester.pumpAndSettle();
      for (final t in taps) {
        await tester.ensureVisible(_key(t));
        await tester.pumpAndSettle();
        await tester.tap(_key(t));
        await tester.pumpAndSettle();
      }
      await tester.tap(_key('wav-save'));
      for (var i = 0; i < 400 && _key('clip').evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      return (await tester.runAsync(() async {
        final all = await b.services.locker.list()
          ..sort((x, y) => x.created.compareTo(y.created));
        return readWav((await b.services.locker.read(all.last))!);
      }))!;
    }

    final loop = await save(['chord:3', 'loop:2']);
    expect(loop.seconds, closeTo(2, 1e-3));
    final mine = await save(['wav-played']);
    expect(mine.seconds, lessThan(1.5));

    // A set: every version is a file of its own that says what it is.
    Future<List<AssetInfo>> files() async =>
        (await tester.runAsync(() => b.services.locker.list()))!;
    final before = (await files()).length;
    await save(['versions:3', 'apart:0.8']);
    final set = [
      for (final a in await files())
        if (a.extra['set'] == b.c.patch.name) a,
    ];
    expect((await files()).length, before + 3);
    expect({for (final a in set) a.extra['version']}, {1, 2, 3});
    expect(
      {for (final a in set) a.name},
      {for (var i = 1; i < 4; i++) '${b.c.patch.name} $i'},
    );
    await b.close();
  });

  testWidgets('a clipped WAV says so', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const WavResult(
          name: 'Loud',
          report: {
            'seconds': 1.0,
            'loudness_db': -3.0,
            'peak_db': 0.0,
            'clipped_samples': 9,
          },
        ),
      ),
    );
    expect(find.textContaining('It clipped'), findsOneWidget);
    expect(find.textContaining('Turn Volume down'), findsOneWidget);
  });

  for (final (where, size) in const [
    ('phone upright', phone),
    ('phone sideways', phoneSideways),
    ('Retroid', retroid),
    ('desktop', desktop),
  ]) {
    for (final letters in const [1.0, 1.3]) {
      testWidgets('nothing overflows: $where, letters x$letters', (
        tester,
      ) async {
        final b = await openScreen(tester, size, textScale: letters);
        await giveRecording(b, knock());
        b.c
          ..setAll({'rec.loop': 2})
          ..addLink(const Link('wheel', 'filter.cutoff', 0.3, through: 'lfo1'))
          ..addLink(const Link('amp', 'op6.sustain', -0.4))
          ..addLink(const Link('chance', 'ensemble.rate', 0.1));
        await tester.runAsync(
          () => b.c.setSecond(
            Patch(name: 'A second sound with quite a long name'),
          ),
        );
        b.c.addLink(const Link('keys', 'blend.place', 0.5));
        await tester.runAsync(
          () => b.c.addLayer(
            Patch(
              name: 'A layer that has quite a long name too',
              values: const {
                'zone.low': 61,
                'zone.high': 97,
                'zone.soft': 0.15,
                'zone.hard': 0.95,
                'voice.volume': -35.5,
              },
            ),
          ),
        );
        b.c.choose(0);
        for (final page in synthPages) {
          await _goTo(tester, page.id);
          expect(tester.takeException(), isNull, reason: page.id);
          // To the end of the page and back.
          await tester.drag(_key('page-scroll'), const Offset(0, -3000));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: page.id);
        }
        await _goTo(tester, 'main');
        await tester.tap(_key('menu'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'menu');
        await tester.tapAt(const Offset(4, 4));
        await tester.pumpAndSettle();
        await tester.longPress(
          _dial(find.byKey(controlKey('filter.cutoff', 'main'))),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'knob dialog');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        final context = tester.element(_key('menu'));
        showDialog<void>(
          context: context,
          builder: (_) => WavDialog(c: b.c, locker: b.services.locker),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'WAV dialog');
        // The whole screen is used and the keys are all on it.
        final keys = tester.getRect(_key('keys'));
        expect(keys.right, lessThanOrEqualTo(size.width));
        expect(keys.bottom, lessThanOrEqualTo(size.height));
        expect(keys.width / 8, greaterThan(30), reason: 'keys wide enough');
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await b.close();
      });
    }
  }
}
