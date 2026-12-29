// Screenshots of every page at the sizes the screen must work at:
//   flutter test tool/shot_test.dart --dart-define=OUT=<folder>
// Anything that overflows fails the run.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:modern_synth/src/ui/controls.dart';
import 'package:modern_synth/src/ui/look.dart';
import 'package:modern_synth/src/ui/sound_menu.dart';
import 'package:modern_synth/src/ui/sounds_page.dart';
import 'package:synth_engine/synth_engine.dart';

import '../test/support.dart';

const _frame = Key('frame');

Future<void> _fonts() async {
  // The fonts that come with Flutter, found from the test runner's place.
  var dir = File(Platform.resolvedExecutable).parent;
  while (!Directory('${dir.path}/artifacts/material_fonts').existsSync()) {
    dir = dir.parent;
  }
  final fonts = '${dir.path}/artifacts/material_fonts';
  for (final (family, files) in [
    ('Roboto', ['Regular', 'Medium', 'Bold'].map((w) => 'Roboto-$w.ttf')),
    ('MaterialIcons', ['MaterialIcons-Regular.otf']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(
        Future.value(ByteData.sublistView(File('$fonts/$f').readAsBytesSync())),
      );
    }
    await loader.load();
  }
}

Patch _sound(String file) => Patch.fromText(
  File('../../packages/synth_engine/sounds/$file.synth.json')
      .readAsStringSync(),
);

Future<void> _save(WidgetTester tester, String out, String name) async {
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(_frame));
  await tester.runAsync(() async {
    final img = await b.toImage(pixelRatio: tester.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');
  const sizes = [
    ('phone', phone, 2.0),
    ('sideways', phoneSideways, 2.0),
    ('retroid', retroid, 2.75),
    ('desktop', desktop, 1.0),
  ];

  Future<Bench> open(
    WidgetTester tester,
    Size size,
    double pixels, {
    String page = 'main',
    double textScale = 1,
    String sound = 'warm_pad',
  }) async {
    await tester.runAsync(_fonts);
    final b = await openScreen(
      tester,
      size,
      pixels: pixels,
      textScale: textScale,
      sound: _sound(sound),
      frame: _frame,
    );
    if (page != 'main') {
      await tester.ensureVisible(find.byKey(ValueKey('tab:$page')));
      await tester.tap(find.byKey(ValueKey('tab:$page')));
      await tester.pumpAndSettle();
    }
    return b;
  }

  for (final (where, size, pixels) in sizes) {
    for (final page in const [
      'main',
      'osc',
      'fm',
      'morph',
      'string',
      'blow',
      'filter',
      'env',
      'motion',
      'steps',
      'scale',
      'draw',
      'links',
      'blend',
      'layers',
      'fx',
      'voice',
    ]) {
      testWidgets('${page}_$where', (tester) async {
        final b = await open(
          tester,
          size,
          pixels,
          page: page,
          sound: switch (page) {
            'fm' => 'electric_piano',
            'morph' => 'drifting_pad',
            'string' => 'steel_guitar',
            'blow' => 'lone_fiddle',
            'links' => 'speeding_wobble',
            'blend' => 'cave_to_sky',
            'layers' => 'bass_and_lead',
            'fx' => 'night_pulse',
            'steps' => 'acid_line',
            'filter' => 'speeding_wobble',
            _ => 'warm_pad',
          },
        );
        await _save(tester, out, '${page}_$where');
        await b.close();
      });
    }
    testWidgets('rec_$where', (tester) async {
      final b = await open(tester, size, pixels, page: 'rec');
      await giveRecording(
        b,
        const bool.fromEnvironment('INSTRUMENT')
            ? (await tester.runAsync(smallInstrument))!
            : knock(),
      );
      await tester.runAsync(() async {
        b.c.setAll({
          'rec.start': 0.02,
          'rec.end': 0.72,
          'rec.loop': 1,
          'rec.loopStart': 0.45,
          'rec.loopEnd': 0.85,
          'grain.level': 0.6,
          'grain.spray': 0.08,
        });
        for (var i = 0; i < 100 && b.c.preparing; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      b.c.press(60);
      await tester.pumpAndSettle();
      await _save(tester, out, 'rec_$where');
      await b.close();
    });
    testWidgets('rec_empty_$where', (tester) async {
      final b = await open(tester, size, pixels, page: 'rec');
      await _save(tester, out, 'rec_empty_$where');
      await b.close();
    });
    testWidgets('sounds_$where', (tester) async {
      final b = await open(tester, size, pixels);
      await tester.runAsync(ReadySound.all);
      await tester.tap(find.byKey(const ValueKey('menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('menu:sounds')));
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      // The first in the list: how far down any other is changes.
      await tester.tap(
        find
            .byWidgetPredicate(
              (w) => switch (w.key) {
                ValueKey<String>(:final value) => value.startsWith('sound:'),
                _ => false,
              },
            )
            .first,
      );
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await _save(tester, out, 'sounds_$where');
      await b.close();
    });

    testWidgets('pad_$where', (tester) async {
      final b = await open(tester, size, pixels, page: 'filter');
      b.c
        ..setPad('padx', 'filter.cutoff')
        ..setPad('pady', 'room.mix')
        ..setAll({'filter2.type': 6, 'filter2.cutoff': 2400})
        ..movePad(0.45, 0.3)
        ..press(60);
      await tester.tap(find.byKey(const ValueKey('show-pad')));
      await tester.pumpAndSettle();
      await _save(tester, out, 'pad_$where');
      await b.close();
    });

    testWidgets('envelopes_$where', (tester) async {
      final b = await open(tester, size, pixels, page: 'env');
      b.c.setAll({
        'amp.attack': 0.4,
        'amp.delay': 0.2,
        'amp.hold': 0.3,
        'amp.rise': 0.7,
        'amp.sustain': 0.4,
        'fenv.attack': 0.1,
        'fenv.decay': 0.3,
        'fenv.sustain': 0.1,
        'fenv.loop': 1,
        'menv.attack': 0.5,
        'menv.rise': -0.7,
      });
      await tester.pumpAndSettle();
      await _save(tester, out, 'envelopes_$where');
      await b.close();
    });

    testWidgets('menu_$where', (tester) async {
      final b = await open(tester, size, pixels);
      await tester.tap(find.byKey(const ValueKey('menu')));
      await tester.pumpAndSettle();
      await _save(tester, out, 'menu_$where');
      await b.close();
    });
    testWidgets('knob_dialog_$where', (tester) async {
      final b = await open(tester, size, pixels);
      await tester.longPress(
        find.descendant(
          of: find.byKey(controlKey('filter.cutoff', 'main')),
          matching: find.byType(CustomPaint),
        ),
      );
      await tester.pumpAndSettle();
      await _save(tester, out, 'knob_dialog_$where');
      await b.close();
    });
    testWidgets('wav_$where', (tester) async {
      final b = await open(tester, size, pixels);
      b.c
        ..press(60)
        ..release(60);
      final context = tester.element(find.byKey(const ValueKey('menu')));
      showDialog<void>(
        context: context,
        builder: (_) => WavDialog(c: b.c, locker: b.services.locker),
      );
      await tester.pumpAndSettle();
      await _save(tester, out, 'wav_$where');
      Navigator.of(context).pop();
      showDialog<void>(
        context: context,
        builder: (_) => Theme(
          data: Look.theme(),
          child: const WavResult(
            name: 'Warm pad',
            report: {
              'seconds': 4.82,
              'loudness_db': -17.4,
              'peak_db': -0.0,
              'clipped_samples': 212,
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _save(tester, out, 'wav_result_$where');
      await b.close();
    });
  }

  for (final (where, size, pixels) in sizes) {
    for (final (name, tune) in [('list', ''), ('open', 'lowlands')]) {
      testWidgets('tunes_${name}_$where', (tester) async {
        await tester.runAsync(_fonts);
        final (t, _, _) = await openTunes(
          tester,
          size,
          pixels: pixels,
          tune: tune,
          frame: _frame,
        );
        await _save(tester, out, 'tunes_${name}_$where');
        await tester.pumpWidget(const SizedBox());
        t.dispose();
      });
    }
  }

  // Bigger letters, where room is tightest.
  for (final (where, size, pixels) in sizes) {
    for (final page in const ['main', 'env', 'motion', 'rec']) {
      testWidgets('big_text_${page}_$where', (tester) async {
        final b = await open(
          tester,
          size,
          pixels,
          page: page,
          textScale: 1.3,
          sound: 'big_hit',
        );
        if (page == 'rec') await giveRecording(b, knock());
        await tester.pumpAndSettle();
        await _save(tester, out, 'big_text_${page}_$where');
        await b.close();
      });
    }
  }
}
