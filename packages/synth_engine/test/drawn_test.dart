import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/src/drawn.dart';
import 'package:synth_engine/src/pattern.dart' show Beat;
import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show clean;

const _up = {
  'draw1.points': 3,
  'draw1.point1': -1,
  'draw1.point2': 1,
  'draw1.point3': 0.5,
};

Patch _draw(Map<String, num> v) => clean({
  'osc1.wave': 0,
  'voice.drift': 0,
  for (final e in v.entries) e.key: e.value.toDouble(),
});

/// Where the curve is at each of [at] seconds, let go after [let].
List<double> _walk(Map<String, num> v, List<double> at, {double let = 99}) {
  final s = Settings(_draw(v), null).now,
      d = Drawn(1)..start(),
      out = <double>[];
  const dt = .001;
  for (var i = 0; out.length < at.length; i++) {
    if ((i * dt - let).abs() < dt / 2) d.letGo();
    final x = d.next(s, dt, Beat());
    if (i * dt >= at[out.length] - 1e-9) out.add(x);
  }
  return out;
}

void _near(List<double> a, List<double> b) {
  for (final (i, x) in b.indexed) {
    expect(a[i], closeTo(x, .03), reason: '$i of $a');
  }
}

void main() {
  test('goes from point to point, straight, smooth or in steps', () {
    const at = [0.0, .125, .25, .5, .75, 1.0, 1.5];
    _near(_walk(_up, at), [-1, -.5, 0, 1, .75, .5, .5]);
    final smooth = _walk({..._up, 'draw1.line': 1}, at);
    _near(smooth, [-1, -.69, 0, 1, .75, .5, .5]);
    _near(_walk({..._up, 'draw1.line': 2}, [0, .4, .6, .9, 1.1]), [
      -1, -1, 1, 1, .5, //
    ]);
  });

  test('ways of different lengths, and a length in bars', () {
    _near(_walk({..._up, 'draw1.wide1': .25}, [.1, .2, .6]), [0, 1, .75]);
    // The beat of a bare Beat is 2 quarters a second: a bar is 2 s.
    _near(_walk({..._up, 'draw1.bars': 1}, [.5, 1, 2]), [0, 1, .5]);
    const places = [0.0, .1, .7, 1.0];
    _near(drawnPlaces(drawnWidths(places)), places);
  });

  test('once, waiting for the key, round, there and back', () {
    _near(_walk({..._up, 'draw1.play': 2}, [.25, 1.25, 2.25]), [0, 0, 0]);
    _near(_walk({..._up, 'draw1.play': 3}, [.5, 1, 1.5, 2, 2.5]), [
      1, .5, 1, -1, 1, //
    ]);
    const hold = {..._up, 'draw1.play': 1, 'draw1.stay': 2};
    _near(_walk(hold, [.5, 3, 5], let: 90), [1, 1, 1]);
    _near(_walk(hold, [2, 3, 3.25, 3.6], let: 3), [1, 1, .75, .5]);
    // Let go before it got there: straight through.
    _near(_walk(hold, [.5, .75, 1.1], let: .2), [1, .75, .5]);
  });

  test('heard: it bends the pitch and moves the effects as drawn', () {
    final p = _draw({..._up, 'draw1.point3': 1, 'draw1.time': 2})
        .copyWith(links: const [Link('draw1', 'voice.tune', .25)]);
    final a = render(p, notes: const [PlayedNote(69, 0, 3)]);
    double pitch(double from) {
      final x = a.channels[0].sublist(
        (from * 44100).round(),
        ((from + .1) * 44100).round(),
      );
      var n = 0;
      for (var i = 1; i < x.length; i++) {
        if (x[i - 1] < 0 && x[i] >= 0) n++;
      }
      return 69 + 12 * math.log(n * 10 / 440) / math.ln2;
    }

    // A quarter of 48 semitones either way.
    expect(pitch(.02), closeTo(58, 1.2));
    expect(pitch(.45), closeTo(69, .8));
    expect(pitch(2.3), closeTo(81, .4));

    double wet(double y) {
      final q = _draw({
        'draw2.point1': y,
        'draw2.point2': y,
        'draw2.point3': y,
        'draw2.point4': y,
        'room.time': 3,
        'room.mix': .5,
      }).copyWith(links: const [Link('draw2', 'room.mix', .5)]);
      final x = render(q, notes: const [PlayedNote(60, 0, .5)]);
      var s = 0.0;
      for (final v in x.channels[0].skip(44100)) {
        s += v * v;
      }
      return s;
    }

    expect(wet(1), greaterThan(wet(-1) * 20));
  });

  test('each note begins its own; the second sound and layers have theirs', () {
    final p = _draw({..._up, 'draw1.time': .5})
        .copyWith(links: const [Link('draw1', 'voice.volume', .3)]);
    Float64List note(double at) {
      final x = render(p, notes: [PlayedNote(60, at, .5)]).channels[0];
      return x as Float64List;
    }

    expect(note(0).length, closeTo(note(1).length - 44100, 700));
    final both = p
        .copyWith(
          change: {'blend.place': 1},
          second: _draw({'draw1.point1': 1, 'draw1.point2': 1})
              .copyWith(links: const [Link('draw1', 'voice.tune', .25)]),
        )
        .withLayers([p]);
    final a = render(both, notes: const [PlayedNote(60, 0, 1)]);
    expect(a.channels.every((c) => c.every((v) => v.isFinite)), isTrue);
  });

  test('written as lists, read back the same, and wrong ones refused', () {
    final p = _draw({..._up, 'draw1.wide2': .5, 'draw2.point2': 1});
    final j = p.toJson();
    expect((j['draw1']! as Map)['point'], [-1, 1, .5]);
    expect((j['draw1']! as Map)['wide'], [1, .5]);
    expect((j['draw2']! as Map)['point'], [0, 1]);
    expect(Patch.fromText(p.toText()).toText(), p.toText());
    void bad(Map<String, Object> draw, String says) => expect(
      () => Patch.fromText(jsonEncode({...j, 'draw1': draw})),
      throwsA(
        isA<FormatException>().having((e) => e.message, 'it', contains(says)),
      ),
    );
    bad({'point': List.filled(17, 0)}, 'at most 16');
    bad({
      'point': [2],
    }, 'outside');
    bad({'pointy': 1}, 'point, wide');
  });
}
