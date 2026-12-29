import 'dart:convert';
// What the screen's tests and the screenshot tool share.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modern_synth/main.dart';
import 'package:modern_synth/src/controller.dart';
import 'package:modern_synth/src/output.dart';
import 'package:modern_synth/src/tunes.dart';
import 'package:modern_synth/src/ui/tunes_page.dart';
import 'package:synth_engine/synth_engine.dart';

/// An output that makes no sound and remembers what it was asked.
class SilentOutput implements SynthOutput {
  final on = <(int, double)>[];
  final off = <int>[];
  final bends = <double>[], wheels = <double>[];
  int quiet = 0, patches = 0;
  Recording? made;

  @override
  Future<void> init() async {}
  @override
  void noteOn(int key, double velocity) => on.add((key, velocity));
  @override
  void noteOff(int key) => off.add(key);
  @override
  void allOff() => quiet++;
  @override
  void bend(double v) => bends.add(v);
  @override
  void wheel(double v) => wheels.add(v);
  final fingers = <(int, double)>[];
  @override
  void finger(int key, double v) => fingers.add((key, v));
  @override
  void patch(Patch p) => patches++;
  @override
  void recordings(List<(Recording?, Recording?)> all) => made = all.first.$1;
  @override
  Future<void> dispose() async {}
}

/// Plays nothing, and remembers what it was given.
class QuietSpeaker extends ChangeNotifier implements TuneSpeaker {
  /// What each file it was given was: its length and a few of its bytes.
  final loaded = <String>[];
  double from = 0;
  @override
  bool playing = false;
  @override
  double position = 0;
  @override
  String? error;

  @override
  Future<void> load(File file) async {
    await stop();
    final b = await file.readAsBytes();
    loaded.add('${b.length} ${Object.hashAll(b)}');
  }

  @override
  Future<void> play({double from = 0}) async {
    this.from = position = from;
    playing = true;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    playing = false;
    notifyListeners();
  }
}

const tuneConfig = appConfig;

const phone = Size(390, 844);
const phoneSideways = Size(844, 390);
const retroid = Size(450, 390);
const desktop = Size(1280, 800);

class Bench {
  Bench(this.tester, this.services, this.c, this.out);

  final WidgetTester tester;
  final ShellServices services;
  final SynthController c;
  final SilentOutput out;

  /// Lets the controller's timers run out and takes the screen down.
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    c.dispose();
  }
}

/// The screen at [size] with a silent instrument under it.
Future<Bench> openScreen(
  WidgetTester tester,
  Size size, {
  double pixels = 1,
  double textScale = 1,
  Patch? sound,
  Key? frame,
}) async {
  tester.view.physicalSize = size * pixels;
  tester.view.devicePixelRatio = pixels;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // A sound file an earlier test read is kept with that test's clock, which
  // has stopped: reading it again would wait for ever.
  rootBundle.clear();
  final dir = Directory.systemTemp.createTempSync('modern_synth_test');
  addTearDown(() => dir.deleteSync(recursive: true));
  final services = (await tester.runAsync(
    () => ShellServices.create(appConfig, root: dir),
  ))!;
  final out = SilentOutput();
  final c = SynthController(output: out, storage: services.storage);
  if (sound != null) await c.open(sound);
  await tester.pumpWidget(
    RepaintBoundary(
      key: frame,
      child: ShellApp(
        services: services,
        home: (_) => HomePage(controller: c),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
  return Bench(tester, services, c, out);
}

/// A short knock that dies away, as a recording would arrive.
LoadedRecording knock({String name = 'Door knock'}) {
  const rate = 44100;
  final n = (rate * 1.4).round();
  final x = Float64List(n);
  final rnd = math.Random(4);
  for (var i = 0; i < n; i++) {
    final t = i / rate;
    var v = 0.0;
    for (final (at, loud) in const [(0.04, 0.9), (0.42, 0.6), (0.78, 0.75)]) {
      if (t < at) continue;
      final d = t - at;
      v +=
          loud *
          math.exp(-d * 9) *
          (0.6 * math.sin(d * 2 * math.pi * 140) +
              0.4 * (rnd.nextDouble() * 2 - 1) * math.exp(-d * 30));
    }
    x[i] = v.clamp(-1.0, 1.0);
  }
  final audio = Audio([x], rate);
  final peaks = Float32List(LoadedRecording.peakCount);
  for (var i = 0; i < n; i++) {
    final at = i * peaks.length ~/ n;
    if (x[i].abs() > peaks[at]) peaks[at] = x[i].abs();
  }
  return LoadedRecording(name, writeWav(audio), audio, peaks);
}

/// Puts [r] into the sound and waits until it is ready to play.
Future<void> giveRecording(Bench b, LoadedRecording r) async {
  await b.tester.runAsync(() async {
    await b.c.setRecording(r);
    for (var i = 0; i < 100 && b.c.preparing; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  });
  await b.tester.pump();
}

/// An instrument of two notes, as its file would arrive.
Future<LoadedRecording> smallInstrument() {
  Audio note(int key) => Audio([
    Float64List.fromList([
      for (var i = 0; i < 9000; i++)
        0.5 *
            math.exp(-i / 3000) *
            math.sin(2 * math.pi * hz(key + 0.0) * i / 44100),
    ]),
  ], 44100);
  final a = buildInstrument(
    [
      Take('a', root: 60, low: 48, high: 63),
      Take('b', root: 67, low: 64, high: 80),
    ],
    read: (f) => note(f == 'a' ? 60 : 67),
    name: 'Small harp',
    maker: 'A maker',
    licence: 'Use it for anything.',
  );
  return SynthController.read('harp.wav', writeWav(a));
}

/// Three bars with two parts, over in a moment.
String smallTune() {
  final sound = jsonDecode(
    File('../../packages/synth_engine/music/sounds/whistle.synth.json')
        .readAsStringSync(),
  );
  final score = Score(
    name: 'Small piece',
    source: 'made here',
    free: 'ours',
    parts: {
      'Up': [for (var i = 0; i < 12; i++) ScoreNote(60 + i, i * 1.0, 1)],
      'Down': [for (var i = 0; i < 3; i++) ScoreNote(48 - i, i * 4.0, 4)],
    },
  );
  return jsonEncode({
    'format': 'synth-tune/1',
    'name': 'Small tune',
    'about': 'Up and down',
    'bpm': 480,
    'score': jsonDecode(score.toText()),
    'parts': [
      {'name': 'Up', 'sound': sound, 'from': 'Up'},
      {'name': 'Down', 'sound': sound, 'from': 'Down', 'level': -4},
    ],
  });
}

/// The tunes page at [size], with the small tune open unless [tune] is
/// another's file name, or empty for none.
Future<(TuneController, QuietSpeaker, ShellServices)> openTunes(
  WidgetTester tester,
  Size size, {
  double pixels = 1,
  double textScale = 1,
  String? tune,
  Key? frame,
}) async {
  tester.view.physicalSize = size * pixels;
  tester.view.devicePixelRatio = pixels;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  rootBundle.clear();
  final dir = Directory.systemTemp.createTempSync('modern_synth_test');
  addTearDown(() => dir.deleteSync(recursive: true));
  final services = (await tester.runAsync(
    () => ShellServices.create(appConfig, root: dir),
  ))!;
  final speaker = QuietSpeaker(), t = TuneController(speaker: speaker);
  await tester.runAsync(() async {
    if (!services.locker.ready) await services.locker.connect();
    if (tune == null) {
      await t.openText(smallTune());
    } else if (tune.isNotEmpty) {
      await t.openReady(tune);
    }
  });
  await tester.pumpWidget(
    RepaintBoundary(
      key: frame,
      child: ShellApp(
        services: services,
        home: (_) => TunesPage(controller: t),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
  return (t, speaker, services);
}
