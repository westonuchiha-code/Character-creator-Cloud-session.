import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/src/effects.dart';
import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show clean;
import 'foundation_test.dart' show db, rms, run;

/// A tone through [fx], a step at a time: left and right.
(List<double>, List<double>) _through(
  void Function(Float32List b, int n) fx, {
  double hz = 440,
  double Function(int i)? loud,
  int n = 44100,
}) {
  final l = <double>[], r = <double>[], b = Float32List(32);
  for (var at = 0; at < n; at += 16) {
    for (var i = 0; i < 16; i++) {
      b[i * 2] = b[i * 2 + 1] =
          (loud?.call(at + i) ?? 0.5) *
          math.sin(2 * math.pi * hz * (at + i) / 44100);
    }
    fx(b, 16);
    for (var i = 0; i < 16; i++) {
      l.add(b[i * 2]);
      r.add(b[i * 2 + 1]);
    }
  }
  return (l, r);
}

/// How much of [hz] there is in [x], in its second half.
double _at(List<double> x, double hz) {
  var s = 0.0, c = 0.0;
  final from = x.length ~/ 2;
  for (var i = from; i < x.length; i++) {
    final w =
        0.5 - 0.5 * math.cos(2 * math.pi * (i - from) / (x.length - from));
    s += w * x[i] * math.sin(2 * math.pi * hz * i / 44100);
    c += w * x[i] * math.cos(2 * math.pi * hz * i / 44100);
  }
  return 4 * math.sqrt(s * s + c * c) / (x.length - from);
}

void main() {
  test('shift: one tone goes to one other, up or down', () {
    for (final by in [300.0, -200.0]) {
      final fx = Shift(44100);
      final (x, _) = _through((b, n) => fx.process(b, n, 1, by));
      expect(_at(x, 440 + by), closeTo(0.5, 0.02));
      expect(db(_at(x, 440 - by) / 0.5), lessThan(-45));
      expect(db(_at(x, 440) / 0.5), lessThan(-45));
    }
  });

  test('vowel: each lets through what that mouth does, bigger is lower', () {
    double heard(double place, double hz, [double size = 0]) {
      final fx = Vowel(44100);
      return _at(
        _through((b, n) => fx.process(b, n, 1, place, size), hz: hz).$1,
        hz,
      );
    }

    // A has its second resonance at 1080, E at 1700.
    expect(heard(0.25, 1700), greaterThan(4 * heard(1, 1700)));
    expect(heard(0, 1080), greaterThan(4 * heard(0.5, 1080)));
    expect(heard(0, 650), greaterThan(4 * heard(0, 200)));
    expect(heard(0, 325, -12), greaterThan(3 * heard(0, 325)));
  });

  test('crush: few bits are few steps, a low rate holds them', () {
    final fx = Crush(44100);
    final (x, _) = _through((b, n) => fx.process(b, n, 1, 4410, 3));
    final late = x.sublist(4000);
    expect(late.toSet().length, lessThanOrEqualTo(9));
    var held = 0;
    for (var i = 1; i < late.length; i++) {
      if (late[i] == late[i - 1]) held++;
    }
    expect(held / late.length, greaterThan(0.89));
  });

  test('flanger and rotary speaker: never still, and wide', () {
    final f = Flanger(44100), r = Rotor(44100);
    for (final fx in <void Function(Float32List, int)>[
      (b, n) => f.process(b, n, 1, 2, 0.8, 0.5),
      (b, n) => r.process(b, n, 1, 5, 1),
    ]) {
      final (x, y) = _through(fx, hz: 1500);
      final loud = [
        for (var i = 11025; i + 1024 <= x.length; i += 1024)
          rms(x, i, i + 1024),
      ];
      expect(db(loud.reduce(math.max) / loud.reduce(math.min)), greaterThan(3));
      final off = [for (var i = 0; i < x.length; i++) x[i] - y[i]];
      expect(rms(off, 11025) / rms(x, 11025), greaterThan(0.2));
    }
    // A flanger left ringing hard doesn't run away.
    final hard = Flanger(44100);
    final (x, _) = _through(
      (b, n) => hard.process(b, n, 1, 0.1, 1, 0.95),
      n: 44100 * 5,
    );
    expect(x.reduce(math.max), lessThan(8));
  });

  test('chop: a gate shuts, side to side takes turns', () {
    for (final sides in [0.0, 1.0]) {
      final fx = Chop(44100);
      final (x, y) = _through((b, n) => fx.process(b, n, 1, 4, 1, sides));
      // A quarter turn at each end is open, the half between shut.
      final open = rms(x, 44100 ~/ 4 - 800, 44100 ~/ 4 + 800);
      final shut = rms(x, 44100 * 3 ~/ 8 - 800, 44100 * 3 ~/ 8 + 800);
      final other = rms(y, 44100 * 3 ~/ 8 - 800, 44100 * 3 ~/ 8 + 800);
      expect(open, closeTo(0.354, 0.02));
      expect(db(shut / open), lessThan(-40));
      expect(db(other / open), sides == 0 ? lessThan(-40) : closeTo(0, 0.5));
    }
  });

  test('chop begins again with the first key, so it keeps time', () {
    final p = clean({
      'chop.depth': 1,
      'chop.rate': 3,
      'chop.hard': 1,
      'amp.release': 0.01,
    });
    List<double> after(int wait) {
      final s = Synth()..use(p);
      run(s, wait);
      s.noteOn(57, 0.8);
      final x = run(s, 1400);
      return [for (var i = 0; i + 800 < x.length; i += 800) rms(x, i, i + 800)];
    }

    final a = after(10), b = after(377);
    for (var i = 0; i < a.length; i++) {
      expect(a[i], closeTo(b[i], 0.03));
    }
  });

  test('squeeze: loud and quiet come closer, and a slow attack lets the '
      'start through', () {
    double loud(double much, double level) {
      final fx = Squeeze(44100);
      return db(
        rms(
          _through(
            (b, n) => fx.process(b, n, much, 0.005, 0.1),
            loud: (_) => level,
          ).$1,
          22050,
        ),
      );
    }

    final before = loud(0, 0.8) - loud(0, 0.05);
    final after = loud(1, 0.8) - loud(1, 0.05);
    expect(before, closeTo(24.1, 0.2));
    expect(after, lessThan(12));
    // Turned up, it is neither much louder nor softer on a usual sound.
    expect(loud(1, 0.4) - loud(0, 0.4), inInclusiveRange(-3, 5));
    final slow = Squeeze(44100);
    final (x, _) = _through(
      (b, n) => slow.process(b, n, 1, 0.05, 0.2),
      loud: (i) => i < 11040 ? 0.0 : 0.8,
    );
    expect(rms(x, 11100, 11700), greaterThan(1.5 * rms(x, 33000)));
  });

  test('shimmer: the reverb climbs an octave and never runs away', () {
    List<double> tail(double shimmer, double time, int seconds) {
      final s = Synth()
        ..use(
          clean({
            'osc1.wave': 0,
            'room.mix': 1,
            'room.time': time,
            'room.shimmer': shimmer,
            'amp.release': 0.02,
          }),
        );
      s.noteOn(69, 0.8);
      run(s, 1400);
      s.noteOff(69);
      return run(s, 44100 * seconds ~/ 16);
    }

    final plain = tail(0, 4, 2), up = tail(0.8, 4, 2);
    expect(_at(up, 880), greaterThan(8 * _at(plain, 880)));
    // Held for good at its longest and most.
    final s = Synth()
      ..use(clean({'room.mix': 1, 'room.time': 20, 'room.shimmer': 1}));
    s.noteOn(45, 1);
    final held = run(s, 44100 * 30 ~/ 16);
    expect(held.every((v) => v.isFinite && v.abs() <= 1), isTrue);
    s.noteOff(45);
    final gone = run(s, 44100 * 60 ~/ 16);
    expect(db(rms(gone, 44100 * 55) / rms(held, 44100 * 25)), lessThan(-30));
  });

  test('every effect: about as loud as without it, quiet when the notes '
      'are', () {
    const all = {
      'crush.mix', 'vowel.mix', 'shift.mix', 'flanger.mix', //
      'rotor.mix', 'chop.depth', 'squeeze.much',
    };
    const notes = [PlayedNote(45, 0, 1.5), PlayedNote(60, 0, 1.5)];
    final base = {'osc1.wave': 2.0, 'filter.cutoff': 6000.0};
    final dry = Report.of(render(clean(base), notes: notes)).loudness;
    for (final id in all) {
      final x = render(clean({...base, id: 1}), notes: notes);
      expect(Report.of(x).loudness - dry, closeTo(0, 6), reason: id);
      expect(x.length / x.rate, lessThan(4), reason: id);
    }
  });
}
