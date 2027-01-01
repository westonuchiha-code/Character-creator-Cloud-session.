// Mashes the app: buttons, screens, creators; broken save files first.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pad_input/pad_input.dart';

const seed = int.fromEnvironment('SEED', defaultValue: 1);
const secs = int.fromEnvironment('SECS', defaultValue: 45);
const files = {'characters':'characters','rides':'rides','weapons':'weapons','vehicles':'vehicles','items':'items','cars':'cars','monsters':'monsters'};

void main() {
  testWidgets('monkey', (tester) async {
    final rng = math.Random(seed);
    final sizes = [const Size(451, 393), const Size(390, 844), const Size(1280, 800)];
    tester.view.physicalSize = sizes[seed % 3];
    tester.view.devicePixelRatio = 1;
    final dir = Directory.systemTemp.createTempSync('monkey');
    final services = (await tester.runAsync(() => ShellServices.create(appConfig, root: dir)))!;
    final bad = [
      'garbage{', '[]', '{}', '{"KEY":null}', '{"KEY":"x"}',
      jsonEncode({'KEY': [null, 1, 'x', <String, Object?>{}, {'name': 5}, {'name': 'Odd', 'type': 3, 'body': [], 'parts': 'x', 'colors': {'a': 'b'}, 'family': 9, 'params': 7}, {'name': 'Odd2', 'type': 'nothing', 'body': 'nothing', 'family': 'nothing', 'kind': 'character'}]}),
    ];
    for (final (i, e) in files.entries.indexed) {
      await tester.runAsync(() => services.storage.writeBytes('${e.key}.json', utf8.encode(bad[(i + seed) % bad.length].replaceAll('KEY', e.value))));
    }
    final factory = ModelFactory();
    final chars = CharacterLibrary(services.storage);
    await tester.runAsync(chars.load);
    await tester.pumpWidget(ShellApp(services: services, home: (_) => CreatorApp(
      factory: factory, thumbs: ThumbCache(factory),
      home: CreatorHome(sfx: Sfx(enabled: false), library: chars),
    )));
    final trail = <String>[];
    final seen = <String>{};
    final sw = Stopwatch()..start();
    var n = 0;
    void look() {
      for (var x = tester.takeException(); x != null; x = tester.takeException()) {
        final s = '$x'.split('\n').take(6).join(' | ');
        if (seen.add(s.substring(0, math.min(120, s.length)))) debugPrint('ERR $s\n  after ${trail.reversed.take(14).toList().reversed.join(' ')}');
      }
    }
    const pads = PadButton.values;
    while (sw.elapsed.inSeconds < secs) {
      final home = tester.state<CreatorHomeState>(find.byType(CreatorHome));
      final r = rng.nextInt(100);
      if (r < 4 && !Navigator.of(home.context).canPop()) {
        final ks = [for (final x in SubjectKind.values) if (x != SubjectKind.rooms || const bool.fromEnvironment('ROOMS')) x]; final k = ks[rng.nextInt(ks.length)];
        trail.add('SUBJECT:${k.name}');
        home.setSubject(k);
      } else {
        final b = r < 55 ? [PadButton.up, PadButton.down, PadButton.left, PadButton.right][rng.nextInt(4)] : pads[rng.nextInt(pads.length)];
        trail.add(b.name);
        final scope = padScopes.lastOrNull;
        if (scope != null) { scope(b); } else { trail.add('(noscope)'); }
      }
      n++;
      final t0 = sw.elapsedMilliseconds;
      await tester.pump(Duration(milliseconds: [0, 16, 60, 300][rng.nextInt(4)]));
      final t1 = sw.elapsedMilliseconds - t0;
      if (t1 > 700) debugPrint('SLOW $t1 ms after ${trail.last} in ${home.subject.name}');
      if (n % 3 == 0) await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: rng.nextInt(12))));
      look();
    }
    trail.add('END');
    await tester.pumpWidget(const SizedBox());
    look();
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(seconds: 1));
      look();
    }
    debugPrint('DONE $n steps, ${seen.length} kinds of trouble, kinds ${trail.where((t) => t.startsWith('SUB')).toSet()}');
  }, timeout: const Timeout(Duration(minutes: 6)));
}
