import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:modern_synth/main.dart';
import 'package:modern_synth/src/controller.dart';
import 'package:modern_synth/src/midi/android.dart';
import 'package:modern_synth/src/midi/linux.dart';
import 'package:modern_synth/src/midi/midi.dart';
import 'package:modern_synth/src/midi/windows.dart';

import 'support.dart';

/// Keyboards as the test says.
class Plugs implements MidiSource {
  late void Function(String id, List<int> bytes) bytes;
  late void Function(Map<String, String> names) keyboards;
  bool closed = false;

  @override
  void open(
    void Function(String id, List<int> bytes) bytes,
    void Function(Map<String, String> names) keyboards,
  ) {
    this.bytes = bytes;
    this.keyboards = keyboards;
  }

  @override
  void close() => closed = true;
}

void main() {
  test('messages come together from any pieces', () {
    final got = <(int, int, int)>[];
    final r = MidiReader((s, a, b) => got.add((s, a, b)));
    r.add([60, 0x90, 60]); // starts in the middle of one
    r.add([0xf8, 100, 64, 90]); // the clock in between; not named again
    r.add([0xf0, 1, 2, 3, 0xf7, 5, 6]); // a maker's own
    r.add([0xd1, 50, 51, 0xc0, 3, 0x80, 60, 0xb0, 1, 2]); // one cut short
    expect(got, [
      (0x90, 60, 100),
      (0x90, 64, 90),
      (0xd1, 50, 0),
      (0xd1, 51, 0),
      (0xc0, 3, 0),
      (0xb0, 1, 2),
    ]);
  });

  late Directory dir;
  late SilentOutput out;
  late SynthController c;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('midi_test');
    out = SilentOutput();
    c = SynthController(output: out, storage: AppStorage(dir));
  });
  tearDown(() async {
    c.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    dir.deleteSync(recursive: true);
  });

  test('keys, bender, wheel and pressure', () {
    final h = MidiHands(c);
    h.reader.add([0x90, 60, 127, 0x91, 64, 64, 0xe0, 0, 64]);
    expect(out.on, [(60, 1.0), (64, 64 / 127)]);
    expect(c.bend, 0);
    h.reader.add([0xe0, 127, 127, 0xb0, 1, 127]);
    expect((c.bend, c.wheel), (1, 1));
    h.reader.add([0xe0, 0, 0]);
    expect(c.bend, -1);
    // Leaning on one channel's keys, then on one key; one not down is left.
    h.reader.add([0xd1, 127, 0xa0, 60, 127, 0xa0, 61, 127]);
    expect(out.fingers, [(64, 1.0), (60, 1.0)]);
    h.reader.add([0x90, 60, 0, 0x81, 64, 10, 0x80, 70, 0]);
    expect(out.off, [60, 64]);
  });

  test('the pedal keeps notes until it comes up, but not those still held or '
      'pressed again', () {
    final h = MidiHands(c);
    h.reader.add([0x90, 60, 90, 64, 90, 67, 90, 0xb0, 64, 127]);
    h.reader.add([0x90, 60, 0, 64, 0, 64, 90]);
    expect(out.off, isEmpty);
    h.reader.add([0xb0, 64, 0]);
    expect(out.off, [60]);
    h.reader.add([0x90, 64, 0, 67, 0]);
    expect(out.off, [60, 64, 67]);
  });

  test(
    'a keyboard unplugged leaves nothing sounding, and the other one be',
    () {
      final plugs = Plugs();
      final all = MidiKeyboards(c, plugs);
      plugs.keyboards({'1': 'Small', '2': 'Big'});
      expect(c.keyboards, ['Small', 'Big']);
      plugs
        ..bytes('1', [0x90, 60])
        ..bytes('2', [0x90, 48, 90, 0xb0, 64, 127]) // each on its own
        ..bytes('1', [90])
        ..bytes('3', [0x90, 1, 1]);
      expect(out.on.map((n) => n.$1), [48, 60]);
      plugs.keyboards({'1': 'Small'});
      expect(out.off, [48]);
      expect(c.keyboards, ['Small']);
      all.dispose();
      expect(plugs.closed, isTrue);
    },
  );

  test('what Android sends is read', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          AndroidMidi.channel,
          MockStreamHandler.inline(
            onListen: (_, sink) => sink
              ..success({'7': 'Stage keys'})
              ..success([
                '7',
                Uint8List.fromList([0x90, 60, 127]),
              ]),
          ),
        );
    final all = MidiKeyboards(c, AndroidMidi());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(c.keyboards, ['Stage keys']);
    expect(out.on, [(60, 1.0)]);
    all.dispose();
  });

  test('Linux: found, named, read and missed when it goes', () async {
    final path = '${dir.path}/midiC3D0';
    Directory('${dir.path}/card3').createSync();
    File('${dir.path}/card3/id').writeAsStringSync('Stage\n');
    final all = MidiKeyboards(
      c,
      LinuxMidi(
        folder: dir.path,
        cards: dir.path,
        every: const Duration(milliseconds: 40),
      ),
    );
    expect(c.keyboards, isEmpty);
    expect(Process.runSync('mkfifo', [path]).exitCode, 0);
    // A pipe stands in for the keyboard; it ends when it is let go.
    final hand = await Process.start('sh', [
      '-c',
      r'exec 3>"$0"; printf "\220\074\177" >&3; read x',
      path,
    ]);
    for (var i = 0; i < 100 && out.on.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(c.keyboards, ['Stage']);
    expect(out.on, [(60, 1.0)]);
    await hand.stdin.close();
    expect(await hand.exitCode, isNotNull);
    for (var i = 0; i < 100 && c.keyboards.isNotEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(c.keyboards, isEmpty);
    expect(out.off, [60]);
    all.dispose();
  }, skip: !Platform.isLinux);

  test('Windows: looks for keyboards and closes again', () async {
    final all = MidiKeyboards(c, WindowsMidi());
    await Future<void>.delayed(const Duration(milliseconds: 100));
    all.dispose();
  }, skip: !Platform.isWindows);

  testWidgets('says when a keyboard is plugged in, and it plays', (
    tester,
  ) async {
    final plugs = Plugs();
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => HomePage(controller: c, midi: plugs),
      ),
    );
    await tester.pump();
    plugs.keyboards({'1': 'Stage keys'});
    await tester.pump();
    expect(find.text('Stage keys is ready to play'), findsOneWidget);
    plugs.bytes('1', [0x90, 60, 127]);
    expect(out.on, [(60, 1.0)]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    expect(plugs.closed, isTrue);
  });
}
