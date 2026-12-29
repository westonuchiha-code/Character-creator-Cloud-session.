import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show clean;

double keyHz(num key) => 440 * math.pow(2, (key - 69) / 12).toDouble();

Patch _string([Map<String, double> more = const {}]) => clean({
  'osc1.level': 0,
  'string.level': 1,
  'string.scratch': 0,
  'string.velocity': 0,
  'amp.sustain': 1,
  ...more,
});

Audio playKey(Patch p, int key, [double long = 1.5]) =>
    render(p, notes: [PlayedNote(key, 0, long)]);

double toneAt(Audio a, double hz, double from, double to) {
  final x = a.channels[0];
  final i0 = (from * a.rate).round();
  final i1 = math.min((to * a.rate).round(), x.length);
  var c = 0.0, s = 0.0;
  for (var i = i0; i < i1; i++) {
    final w = 2 * math.pi * hz * i / a.rate;
    final fade = math.sin(math.pi * (i - i0) / (i1 - i0));
    c += x[i] * math.cos(w) * fade;
    s += x[i] * math.sin(w) * fade;
  }
  return math.sqrt(c * c + s * s) / (i1 - i0);
}

/// Where the strongest tone near [hz] is.
double peakNear(Audio a, double hz, double wide, [double from = 0.1]) {
  var best = 0.0, at = hz;
  for (var d = -wide; d <= wide; d += wide / 60) {
    final f = hz * math.pow(2, d / 1200);
    final v = toneAt(a, f, from, from + 0.9);
    if (v > best) (best, at) = (v, f);
  }
  return at;
}

double cents(double a, double b) => 1200 * math.log(a / b) / math.ln2;
double _db(double a, double b) => 20 * math.log(a / b) / math.ln10;

void main() {
  test('in tune on every key, dull or bright, stiff or not', () {
    for (final key in [28, 40, 52, 64, 76, 88, 96]) {
      for (final more in const [
        <String, double>{},
        {'string.bright': 0.2},
        {'string.stiff': 0.4, 'string.bright': 0.9},
      ]) {
        final a = playKey(_string({'string.ring': 8, ...more}), key);
        final off = cents(peakNear(a, keyHz(key), 30), keyHz(key));
        expect(off.abs(), lessThan(3), reason: 'key $key $more: $off');
      }
    }
  });

  test('a short dull string still has its tone', () {
    final a = playKey(
      _string(const {'string.ring': 0.5, 'string.bright': 0.1}),
      45,
    );
    // It is twice as long on a string an octave and a bit down: 0.77 s.
    final f = keyHz(45);
    final fell = _db(toneAt(a, f, .05, .15), toneAt(a, f, .2, .3));
    expect(fell, closeTo(60 * .15 / .771, 1.5));
  });

  test('rings as long as it says', () {
    for (final ring in [1.0, 2.0, 6.0]) {
      final a = playKey(_string({'string.ring': ring}), 60, 2);
      final f = keyHz(60);
      final fell = _db(toneAt(a, f, 0.1, 0.3), toneAt(a, f, 0.4, 0.6));
      expect(fell, closeTo(60 * 0.3 / ring, 60 * 0.3 / ring * 0.12));
    }
  });

  test('hardness, shine, where it is hit and stiffness do what they say', () {
    double high(Map<String, double> m, [double from = .05]) {
      final a = playKey(_string(m), 48);
      return _db(
        toneAt(a, keyHz(48) * 12, from, from + .3),
        toneAt(a, keyHz(48), from, from + .3),
      );
    }

    expect(
      high(const {'string.hard': 0.9}),
      greaterThan(high(const {'string.hard': 0.2}) + 15),
    );
    expect(
      high(const {'string.bright': 0.9}, .6),
      greaterThan(high(const {'string.bright': 0.4}, .6) + 15),
    );
    // Hit in the middle there are no even tones.
    final mid = playKey(_string(const {'string.place': 0.5}), 48);
    expect(
      _db(toneAt(mid, keyHz(48) * 2, .1, .6), toneAt(mid, keyHz(48), .1, .6)),
      lessThan(-30),
    );
    final stiff = playKey(
      _string(const {
        'string.stiff': 0.2,
        'string.bright': 1,
        'string.hard': 1,
        'string.ring': 10,
      }),
      48,
    );
    expect(
      cents(peakNear(stiff, keyHz(48) * 10, 90), keyHz(48) * 10),
      closeTo(27, 6),
    );
  });

  test('breath keeps it going, the body answers at its own pitch', () {
    final blown = playKey(
      _string(const {'string.air': 0.8, 'string.ring': 0.8}),
      60,
      4,
    );
    expect(toneAt(blown, keyHz(60), 2.5, 3.8), greaterThan(.002));
    double box(double size) {
      double at(double body) => toneAt(
        playKey(_string({'string.body': body, 'string.size': size}), 56),
        keyHz(56),
        .1,
        .6,
      );
      return _db(at(1), at(0));
    }

    // G#3 is where a guitar's box answers, and not a much smaller one's.
    expect(box(1), greaterThan(box(0.4) + 6));
  });

  test('overdrive leaves no offset, however lopsided the wave', () {
    final a = playKey(
      _string(const {
        'string.ring': 16,
        'string.hard': 0.7,
        'string.place': 0.12,
        'dirt.drive': 34,
      }),
      64,
    );
    final x = a.channels[0].sublist(a.rate ~/ 2, a.rate);
    expect(x.fold(0.0, (s, v) => s + v).abs() / x.length, lessThan(.002));
  });

  test('about as loud on every key and setting, and never runs away', () {
    double loud(Audio a) {
      var s = 0.0;
      final x = a.channels[0], n = (a.rate * .4).round();
      for (var i = 0; i < n; i++) {
        s += x[i] * x[i];
      }
      return math.sqrt(s / n);
    }

    final all = <double>[
      for (final key in [28, 48, 60, 72, 90])
        for (final hard in [0.1, 0.5, 1.0])
          loud(playKey(_string({'string.hard': hard, 'string.ring': 8}), key)),
    ];
    expect(_db(all.reduce(math.max), all.reduce(math.min)), lessThan(14));

    // Everything all the way up, bent about, for ten seconds.
    final s = Synth()
      ..use(
        _string(const {
          'string.ring': 30,
          'string.bright': 1,
          'string.hard': 1,
          'string.stiff': 1,
          'string.scratch': 1,
          'string.air': 1,
          'string.body': 1,
          'voice.unison': 3,
          'voice.bend': 12,
        }),
      );
    final block = Float32List(step * 2);
    for (final k in [24, 60, 108]) {
      s.noteOn(k, 1);
    }
    var top = 0.0;
    for (var i = 0; i < 44100 * 10 ~/ step; i++) {
      s
        ..bend = math.sin(i / 90)
        ..process(block, step);
      for (final v in block) {
        expect(v.isFinite, isTrue);
        top = math.max(top, v.abs());
      }
    }
    expect(top, lessThanOrEqualTo(1));
  });
}
