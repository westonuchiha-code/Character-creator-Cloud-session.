import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'foundation_test.dart' show db, rms;

/// A struck string of sorts, to stand for a recorded note.
Audio _note(
  double key, {
  double loud = 0.5,
  double seconds = 1.5,
  int rate = 44100,
  int tones = 6,
  double wait = 0.1,
  int channels = 1,
}) {
  final n = ((seconds + wait) * rate).round();
  final x = Float64List(n);
  for (var i = (wait * rate).round(); i < n; i++) {
    final t = i / rate - wait;
    for (var k = 1; k <= tones; k++) {
      x[i] +=
          loud /
          k *
          math.exp(-t * 1.2) *
          math.sin(2 * math.pi * hz(key) * k * t);
    }
  }
  return Audio([for (var c = 0; c < channels; c++) x], rate);
}

Audio _made(
  Map<String, Audio> files, {
  List<Take>? takes,
  List<String>? said,
  bool names = true,
  double longest = 8,
}) => buildInstrument(
  takes ?? takesFromNames(files.keys),
  read: (f) => files[f]!,
  name: 'Test piano',
  maker: 'A maker',
  licence: 'Do as you like.',
  longest: longest,
  fromNames: names,
  say: said?.add,
);

Audio _play(Audio a, int key, {Map<String, double>? more, double held = 1}) =>
    render(
      Patch(name: 'x', values: {...plainInstrument, ...?more}),
      recording: a,
      notes: [PlayedNote(key, 0, held)],
    );

double _cents(Audio a, int key) =>
    1200 * math.log(Report.of(a).pitch! / hz(key.toDouble())) / math.ln2;

void main() {
  test('file names say the key, the touch and the turn', () {
    final t = takesFromNames([
      'x/Cello_ArcoVib_A#3_mf_rr1.wav',
      'x/Cello_ArcoVib_A#3_mf_rr2.wav',
      'x/Cello_ArcoVib_A#3_pp.wav',
      'x/Cello_ArcoVib_E4_mf.wav',
      'x/readme.wav',
    ]);
    expect(t.length, 4);
    expect(t.map((t) => t.root).toSet(), {58, 64});
    final soft = t.firstWhere((t) => t.file.contains('_pp'));
    expect((soft.soft, soft.hard, soft.low, soft.high), (0, 0.5, 46, 70));
    final e = t.firstWhere((t) => t.file.contains('E4'));
    expect((e.soft, e.hard, e.low, e.high), (0.5, 1, 62, 76));
    expect(t.firstWhere((t) => t.file.contains('rr2')).high, 61);
    expect(takesFromNames(['piano-C4-v3.wav', 'piano-F#4-v12.wav']).length, 2);
  });

  test('every key in tune, whatever key, rate or octave it was named', () {
    final said = <String>[];
    // Named an octave low, as some makers count, and one a little flat.
    final a = _made({
      'P_C3.wav': _note(60),
      'P_E3.wav': _note(63.8),
      'P_G#3.wav': _note(68, rate: 48000),
      'P_C4.wav': _note(72, channels: 2),
    }, said: said);
    expect(said.join(), contains('octaves 1 off'));
    for (final key in [55, 60, 62, 64, 66, 68, 70, 72, 79]) {
      expect(_cents(_play(a, key), key).abs(), lessThan(6), reason: '$key');
    }
  });

  test('silence is cut, long notes fade, loudness is evened', () {
    final a = _made({
      'P_C4_p.wav': _note(60, loud: 0.05, tones: 2, wait: 0.4),
      'P_C4_f.wav': _note(60, loud: 0.5),
      'P_D4_p.wav': _note(62, loud: 0.05, tones: 2),
      'P_D4_f.wav': _note(62, loud: 0.1),
      'P_E4_f.wav': _note(64, loud: 0.5, seconds: 6),
    }, longest: 2);
    final m = a.map!;
    for (final z in m.zones) {
      expect((z.to - z.from) / 44100, lessThanOrEqualTo(2.01));
      // It begins at once.
      final top = a.channels[0].sublist(z.from, z.to).map((v) => v.abs());
      expect(top.take(700).reduce(math.max), greaterThan(0.2));
    }
    double loud(int key, double touch) {
      final z = m.zones.firstWhere((z) => z.answers(key, touch));
      return rms([
        for (var i = z.from; i < z.from + 13000; i++) a.channels[0][i] * z.gain,
      ]);
    }

    for (final (k, t) in [(60, 0.2), (62, 0.2), (62, 0.9), (64, 0.9)]) {
      expect(db(loud(k, t) / loud(60, 0.9)), closeTo(0, 0.6), reason: '$k $t');
    }
  });

  test('touch picks the recording, takes go round in turn', () {
    final a = _made({
      'P_C4_p.wav': _note(60, tones: 1),
      'P_C4_f_rr1.wav': _note(60, tones: 12),
      'P_C4_f_rr2.wav': _note(60, tones: 11),
    });
    final r = Recording.prepare(a, Patch(name: 'x', values: plainInstrument));
    final hard = [for (var i = 0; i < 4; i++) r.pick(60, 0.9)];
    expect(hard[0], isNot(hard[1]));
    expect(hard[0], hard[2]);
    expect(r.pick(60, 0.1), isNot(isIn(hard)));
    expect(r.pick(90, 0.9), isNull);
    double bright(double touch) => Report.of(
      render(
        Patch(name: 'x', values: plainInstrument),
        recording: a,
        notes: [PlayedNote(60, 0, 1, touch)],
      ),
    ).brightness;
    expect(bright(0.9), greaterThan(1.1 * bright(0.1)));
  });

  test('an SFZ file: headers, folders, loops, drums, what is left out', () {
    const sfz = '''
// a set
#define \$X 60
<control> default_path=Samples\\
<global> lovel=0 hivel=127
<group> hivel=63 volume=-6
<region> sample=My Piano C4 soft.wav key=\$X tune=-20
<group> lovel=64
<region> sample=loud.wav lokey=c4 hikey=e4 pitch_keycenter=61
 loop_mode=loop_continuous loop_start=1000 loop_end=2999
<group> trigger=release
<region> sample=thump.wav key=60
<group>
<region> sample=drum.wav key=36 pitch_keytrack=0
#include "more.sfz"
''';
    final t = takesFromSfz(
      sfz,
      include: (f) => f == 'more.sfz' ? '<region> sample=z.wav key=40' : '',
    );
    expect(t.map((t) => t.file), [
      'Samples/My Piano C4 soft.wav',
      'Samples/loud.wav',
      'Samples/drum.wav',
      'Samples/z.wav',
    ]);
    expect((t[0].root, t[0].soft, t[0].hard), (60.2, 0, 0.5));
    expect(db(t[0].gain), closeTo(-6, 0.01));
    expect((t[1].low, t[1].high, t[1].root), (60, 64, 61));
    expect((t[1].soft, t[1].hard, t[1].loop), (0.5, 1, (1000, 3000)));
    expect((t[2].follows, t[0].follows), (false, true));
    expect(() => takesFromSfz('#include "a"'), throwsFormatException);
  });

  test('played far up it is as clean as an ordinary recording', () {
    final a = _made({'P_C4.wav': _note(60, tones: 30)});
    final z = a.map!.zones.single;
    final plain = Audio([
      Float64List.fromList(a.channels[0].sublist(z.from, z.to)),
    ], 44100);
    final p = Patch(name: 'x', values: plainInstrument);
    final x = Recording.prepare(a, p).notes.single.levels;
    final y = Recording.prepare(plain, p).levels;
    for (var lv = 1; lv < 4; lv++) {
      final one = x[lv][0], other = y[lv][0];
      final by = rms(one) / rms(other);
      expect(
        db(
          rms([for (var i = 0; i < one.length; i++) one[i] - other[i] * by]) /
              rms(one),
        ),
        lessThan(-60),
      );
    }
  });

  test('a loop the maker put in goes on for as long as the key', () {
    final x = Float64List(20000);
    for (var i = 0; i < x.length; i++) {
      x[i] = 0.5 * math.sin(2 * math.pi * 441 * i / 44100);
    }
    final a = _made(
      {
        'o.wav': Audio([x], 44100),
      },
      takes: [Take('o.wav', root: 69, low: 60, high: 80, loop: (10000, 19000))],
      names: false,
    );
    final out = render(
      Patch(name: 'x', values: plainInstrument),
      recording: a,
      notes: const [PlayedNote(69, 0, 4)],
    );
    final c = out.channels[0];
    expect(db(rms(c, 150000, 170000) / rms(c, 5000, 9000)), closeTo(0, 0.1));
    expect(
      [for (var i = 6000; i < 170000; i++) (c[i] - c[i - 1]).abs()]
          .reduce(math.max),
      lessThan(0.08),
    );
  });

  test('as a file: it comes back the same, is an ordinary WAV to others, '
      'keeps its licence, and says when it is damaged', () {
    final a = _made({'P_C4.wav': _note(60), 'P_G4.wav': _note(67)});
    final b = writeWav(a), c = readWav(b);
    expect(c.map!.toText(), a.map!.toText());
    expect(c.map!.licence, 'Do as you like.');
    expect(c.length, a.length);
    for (var i = 0; i < a.length; i += 97) {
      expect(c.channels[0][i], closeTo(a.channels[0][i], 1e-4));
    }
    expect(writeWav(c).length, b.length);
    expect(() => Keymap.fromText(a.map!.toText(), 100), throwsFormatException);
    expect(() => Keymap.fromText('{"format":1', 9), throwsFormatException);
    expect(
      () => buildInstrument(
        [Take('a', root: 60)],
        read: (_) => _note(60),
        name: '',
        maker: '',
        licence: ' ',
      ),
      throwsFormatException,
    );
  });

  test('every control of a recording works on an instrument too', () {
    final a = _made({'P_C4.wav': _note(60), 'P_G4.wav': _note(67)});
    final plain = _play(a, 62, held: 3).channels[0];
    for (final (id, v) in [
      ('rec.semis', 5.0), ('rec.start', 0.2), ('rec.end', 0.3), //
      ('rec.reverse', 1.0), ('rec.stretch', 2.0), ('rec.loop', 1.0),
      ('rec.copies', 3.0), ('rec.keys', 0.0),
    ]) {
      final x = _play(a, 62, more: {id: v}, held: 3).channels[0];
      expect(x.every((v) => v.isFinite), isTrue);
      final n = math.min(x.length, plain.length);
      expect(
        rms([for (var i = 0; i < n; i++) x[i] - plain[i]]) / rms(plain),
        greaterThan(0.1),
        reason: id,
      );
    }
    expect(_cents(_play(a, 62, more: {'rec.semis': 5}), 67).abs(), lessThan(6));
  });

  test('the command makes one from a folder and a sound that plays it', () {
    final dir = Directory.systemTemp.createTempSync('instrument');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final (n, k) in [('C4', 60.0), ('E4', 64.0), ('G4', 67.0)]) {
      File('${dir.path}/Set/P_$n.wav')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(writeWav(_note(k)));
    }
    File('${dir.path}/LICENSE').writeAsStringSync('Free for all.');
    ProcessResult run(List<String> more) => Process.runSync(
      Platform.resolvedExecutable,
      ['run', 'synth_engine:instrument', '${dir.path}/Set', ...more],
    );
    expect(run(['--out', '${dir.path}/p.wav']).exitCode, 2);
    final r = run([
      '--out', '${dir.path}/p.wav', '--name', 'P', '--maker', 'M', //
      '--licence', '${dir.path}/LICENSE', '--play',
    ]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    expect((jsonDecode('${r.stdout}'.trim()) as Map)['notes'], 3);
    final s = Process.runSync(Platform.resolvedExecutable, [
      'run', 'synth_engine:synth', '${dir.path}/p.synth.json', //
      '--notes', 'E4@0:1',
    ]);
    final said = jsonDecode('${s.stdout}'.trim()) as Map;
    expect(said['pitch_hz'], closeTo(hz(64), 2));
  });
}
