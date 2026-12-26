// Menu sounds in sets. Each set is one family of sounds made from one
// source (a sound chip, the analog synth, struck glass, wood, a
// turntable and drums), with the same eleven events in each, so a game
// takes a whole set or mixes them. The plain `ui_*` sounds are an
// eleventh set (`clean`).
//
// The sources are the suite's own instruments: chip_synth's chips and
// its PolySynth, and the album's drums and record scratches
// (lib/src/album, copied from tool/album/lib).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:chip_synth/chip_synth.dart' as chips;

import '../album/drums.dart' as drums;
import '../album/dsp.dart' as album;
import '../album/scratch.dart' as deck;
import '../dsp.dart';
import '../sound.dart';
import 'battle.dart' show clack, woodHit;
import 'common.dart';
import 'ui.dart';

/// A note: semitones above the set's root, when it starts, how long.
typedef N = (num, double, double);

/// The events every set has, and the plain `ui_*` sound each stands
/// beside (its fits are the set sound's fits too).
const setEvents = <String, String>{
  'move': 'ui_move',
  'confirm': 'ui_confirm',
  'cancel': 'ui_cancel',
  'error': 'ui_error',
  'open': 'ui_open',
  'close': 'ui_close',
  'text': 'ui_text_type',
  'save': 'ui_save',
  'buy': 'ui_buy',
  'item': 'ui_item_get',
  'level_up': 'ui_level_up',
};

const _eventAbout = <String, String>{
  'move': 'the cursor moves',
  'confirm': 'confirm',
  'cancel': 'cancel or back',
  'error': 'not allowed',
  'open': 'a window opens',
  'close': 'a window closes',
  'text': 'one letter of dialogue text',
  'save': 'the game is saved',
  'buy': 'something is bought',
  'item': 'an item is got',
  'level_up': 'level up',
};

/// What each set is, for the manifest and the lists.
const setAbout = <String, String>{
  'clean': 'Clean and modern, Dreamcast / PS2 style (the plain ui_* sounds).',
  'gameboy': 'Game Boy chip: bright square bleeps and quick runs.',
  'nes': 'NES chip: octave jumps, a round triangle and noise.',
  'c64': 'Commodore 64 SID chip: buzzing chords and filter sweeps.',
  'fm': 'FM chip (Mega Drive style): glassy bells, electric piano, brass.',
  'amiga': 'Amiga Paula chip: gritty sampled organ and sliding saws.',
  'snes': 'SNES chip: soft plucks and strings with an echo.',
  'analog': 'Analog synth: warm, smooth, filtered.',
  'glass': 'Struck glass and small bells: clear and delicate.',
  'wood': 'Wood: blocks, knocks and marimba bars.',
  'turntable': 'Turntable and drum machine: scratches, kicks, snares, hats.',
};

/// A line played by one chip voice. [arp] cycles semitones a video
/// frame (the fast broken chords of chip music); [bend] slides each
/// note by that many semitones over its length.
Sig chipLine(
  Knobs k,
  String chipId,
  String patch,
  List<N> notes, {
  num root = 0,
  double from = 1,
  double to = 0.2,
  double timbre = 0.5,
  double? timbreTo,
  double bend = 0,
  List<int> arp = const [0],
}) {
  final fps = chips.chipById(chipId).fps;
  var end = 0.0;
  for (final n in notes) {
    end = math.max(end, n.$2 + n.$3);
  }
  final frames = <(double, double, double)>[];
  for (var f = 0; f < (k.d(end) * fps).ceil(); f++) {
    final t = f / fps / k.d(1);
    N? on;
    for (final n in notes) {
      if (t >= n.$2 && t < n.$2 + n.$3) on = n;
    }
    if (on == null) {
      frames.add((440, 0, timbre));
      continue;
    }
    final u = (t - on.$2) / on.$3;
    frames.add((
      k.f(note(root + on.$1 + arp[f % arp.length] + bend * u)),
      from + (to - from) * u,
      timbre + ((timbreTo ?? timbre) - timbre) * u,
    ));
  }
  return chip(chipId, patch, frames);
}

/// Notes played on the analog PolySynth (up to six at once).
Sig poly(
  Knobs k,
  chips.PolySpec spec,
  List<N> notes, {
  num root = 0,
  double tail = 0.45,
  double y = 0.6,
}) {
  final synth = chips.PolySynth(sampleRate.toDouble())..configure(spec);
  var end = 0.0;
  for (final n in notes) {
    end = math.max(end, n.$2 + n.$3);
  }
  final n = samples(k.d(end) + tail);
  final out = Float32List(n * 2);
  final voice = List<int>.filled(notes.length, -1);
  final done = List<bool>.filled(notes.length, false);
  final owner = List<int>.filled(chips.maxVoices, -1);
  const block = 32;
  for (var p = 0; p < n; p += block) {
    final t = p / sampleRate / k.d(1);
    for (var i = 0; i < notes.length; i++) {
      final (semi, at, sec) = notes[i];
      if (voice[i] >= 0 && !done[i] && t >= at + sec) {
        done[i] = true;
        if (owner[voice[i]] == i) {
          synth.setTouch(
            voice[i],
            chips.Touch(hz: k.f(note(root + semi)), y: y),
          );
          owner[voice[i]] = -1;
        }
      }
    }
    for (var i = 0; i < notes.length; i++) {
      final (semi, at, _) = notes[i];
      if (voice[i] < 0 && t >= at) {
        var v = owner.indexOf(-1);
        if (v < 0) v = i % chips.maxVoices;
        voice[i] = v;
        owner[v] = i;
        synth.setTouch(
          v,
          chips.Touch(down: true, hz: k.f(note(root + semi)), y: y),
        );
      }
    }
    synth.render(out, math.min(block, n - p), offset: p);
  }
  return Float64List.fromList([
    for (var i = 0; i < n; i++) (out[i * 2] + out[i * 2 + 1]) / 2,
  ]);
}

/// Notes played by [voice] (a struck thing: it rings on by itself).
Sig struck(
  Knobs k,
  List<N> notes,
  Sig Function(double hz, double sec) voice, {
  num root = 0,
}) => mix([
  for (final (semi, t, sec) in notes)
    at(k.d(t), voice(k.f(note(root + semi)), k.d(sec))),
]);

Sig _from32(Float32List x) => Float64List.fromList(x);
Float32List _to32(Sig x) => Float32List.fromList(x);

/// The album's sampler sound (12 bits, 26 kHz), and the knobs: a
/// record or a drum played faster is higher and smaller.
Sig _sampler(Knobs k, Sig x) {
  final b = _to32(x);
  album.sp1200(b);
  return speed(_from32(b), k.f(1));
}

/// A delay line like the SNES chip's echo: two repeats, each duller.
Sig _echo(Sig x, {double gap = 0.13}) =>
    mix([x, at(gap, db(lp(x, 3500), -9)), at(gap * 2, db(lp(x, 2200), -17))]);

typedef _Make = Sig Function(Knobs k);

Map<String, _Make> _gameboy() {
  Sig p(
    Knobs k,
    List<N> n, {
    double timbre = 0.5,
    double to = 0.2,
    double bend = 0,
  }) => chipLine(
    k,
    'gb',
    'pulse',
    n,
    root: 12,
    timbre: timbre,
    to: to,
    bend: bend,
  );
  Sig w(Knobs k, List<N> n, {num root = 0}) =>
      chipLine(k, 'gb', 'wave', n, root: root, to: 0.5);
  return {
    'move': (k) => p(k, const [(12, 0, 0.035)], timbre: 0.25),
    'confirm': (k) => p(k, const [(7, 0, 0.05), (19, 0.05, 0.13)]),
    'cancel': (k) => p(k, const [(10, 0, 0.05), (3, 0.05, 0.11)], timbre: 0.12),
    'error': (k) => mix([
      p(k, const [(-14, 0, 0.09), (-14, 0.13, 0.14)], to: 0.6),
      db(
        chipLine(k, 'gb', 'noise', const [
          (0, 0, 0.05),
          (0, 0.13, 0.07),
        ], timbre: 0.8),
        -6,
      ),
    ]),
    'open': (k) => w(k, const [
      (0, 0, 0.03),
      (5, 0.03, 0.03),
      (7, 0.06, 0.03),
      (12, 0.09, 0.1),
    ], root: 12),
    'close': (k) => w(k, const [
      (12, 0, 0.03),
      (7, 0.03, 0.03),
      (5, 0.06, 0.03),
      (0, 0.09, 0.1),
    ], root: 12),
    'text': (k) => p(
      k,
      [
        (k.by(const [17, 19, 15]), 0, 0.03),
      ],
      timbre: 0.25,
      to: 0.6,
    ),
    'save': (k) => mix([
      p(k, const [
        (0, 0, 0.09),
        (4, 0.09, 0.09),
        (7, 0.18, 0.09),
        (12, 0.27, 0.3),
      ]),
      db(w(k, const [(0, 0, 0.27), (7, 0.27, 0.3)]), -3),
    ]),
    'buy': (k) => p(k, const [(21, 0, 0.045), (26, 0.045, 0.3)], to: 0),
    'item': (k) => mix([
      p(k, const [
        (7, 0, 0.06),
        (11, 0.06, 0.06),
        (14, 0.12, 0.06),
        (19, 0.18, 0.3),
      ]),
      db(
        p(k, const [
          (2, 0, 0.06),
          (7, 0.06, 0.06),
          (11, 0.12, 0.06),
          (14, 0.18, 0.3),
        ], timbre: 0.25),
        -5,
      ),
    ]),
    'level_up': (k) => mix([
      p(k, const [
        (0, 0, 0.08),
        (4, 0.08, 0.08),
        (7, 0.16, 0.08),
        (12, 0.24, 0.16),
        (9, 0.4, 0.08),
        (12, 0.48, 0.4),
      ], to: 0.4),
      db(
        p(k, const [
          (-5, 0, 0.08),
          (0, 0.08, 0.08),
          (4, 0.16, 0.08),
          (7, 0.24, 0.16),
          (5, 0.4, 0.08),
          (7, 0.48, 0.4),
        ], timbre: 0.25),
        -5,
      ),
      db(w(k, const [(0, 0, 0.24), (5, 0.24, 0.16), (0, 0.48, 0.4)]), -3),
    ]),
  };
}

Map<String, _Make> _nes() {
  Sig p(
    Knobs k,
    List<N> n, {
    double timbre = 0.25,
    double to = 0.2,
    double bend = 0,
  }) => chipLine(
    k,
    'nes',
    'pulse',
    n,
    root: 7,
    timbre: timbre,
    to: to,
    bend: bend,
  );
  Sig t(Knobs k, List<N> n, {double bend = 0, num root = 7}) =>
      chipLine(k, 'nes', 'triangle', n, root: root, to: 1, bend: bend);
  Sig z(Knobs k, List<N> n, {double timbre = 0.3}) =>
      chipLine(k, 'nes', 'noise', n, timbre: timbre, to: 0);
  return {
    'move': (k) => t(k, const [(24, 0, 0.04)], bend: -7),
    'confirm': (k) =>
        p(k, const [(0, 0, 0.04), (12, 0.04, 0.04), (24, 0.08, 0.11)]),
    'cancel': (k) => t(k, const [(19, 0, 0.13)], bend: -14),
    'error': (k) => mix([
      p(
        k,
        const [(-17, 0, 0.07), (-18, 0.1, 0.07), (-19, 0.2, 0.13)],
        timbre: 0.5,
        to: 0.7,
      ),
      db(z(k, const [(0, 0, 0.06), (0, 0.1, 0.06), (0, 0.2, 0.1)]), -4),
    ]),
    'open': (k) => p(k, const [(0, 0, 0.15)], timbre: 0.12, bend: 12, to: 0.6),
    'close': (k) =>
        p(k, const [(12, 0, 0.15)], timbre: 0.12, bend: -12, to: 0.1),
    'text': (k) => p(
      k,
      [
        (k.by(const [12, 14, 10]), 0, 0.022),
      ],
      timbre: 0.5,
      to: 0.8,
    ),
    'save': (k) => mix([
      p(k, const [(0, 0, 0.1), (7, 0.1, 0.1), (5, 0.2, 0.1), (12, 0.3, 0.35)]),
      t(k, const [(0, 0, 0.2), (-2, 0.2, 0.1), (0, 0.3, 0.35)], root: -5),
    ]),
    'buy': (k) => p(
      k,
      const [(16, 0, 0.03), (23, 0.03, 0.03), (28, 0.06, 0.22)],
      timbre: 0.5,
      to: 0,
    ),
    'item': (k) => mix([
      p(k, const [
        (12, 0, 0.05),
        (14, 0.05, 0.05),
        (12, 0.1, 0.05),
        (14, 0.15, 0.05),
        (19, 0.2, 0.3),
      ]),
      db(z(k, const [(0, 0.2, 0.05)], timbre: 0.9), -10),
    ]),
    'level_up': (k) => mix([
      p(k, const [
        (0, 0, 0.12),
        (5, 0.12, 0.12),
        (9, 0.24, 0.12),
        (5, 0.36, 0.06),
        (9, 0.42, 0.06),
        (12, 0.48, 0.06),
        (17, 0.54, 0.45),
      ], to: 0.4),
      db(
        p(k, const [
          (-3, 0, 0.12),
          (0, 0.12, 0.12),
          (5, 0.24, 0.12),
          (9, 0.54, 0.45),
        ], timbre: 0.5),
        -6,
      ),
      t(k, const [
        (0, 0, 0.12),
        (0, 0.12, 0.12),
        (5, 0.24, 0.24),
        (5, 0.54, 0.45),
      ], root: -5),
      db(
        z(k, const [
          (0, 0, 0.03),
          (0, 0.24, 0.03),
          (0, 0.54, 0.12),
        ], timbre: 0.8),
        -10,
      ),
    ]),
  };
}

Map<String, _Make> _c64() {
  Sig s(
    Knobs k,
    String patch,
    List<N> n, {
    double timbre = 0.5,
    double? timbreTo,
    double to = 0.3,
    double bend = 0,
    List<int> arp = const [0],
    num root = 0,
  }) => chipLine(
    k,
    'sid',
    patch,
    n,
    root: root,
    timbre: timbre,
    timbreTo: timbreTo,
    to: to,
    bend: bend,
    arp: arp,
  );
  return {
    'move': (k) =>
        s(k, 'pwm', const [(12, 0, 0.04)], timbre: 0.2, timbreTo: 0.7),
    'confirm': (k) =>
        s(k, 'pwm', const [(12, 0, 0.2)], arp: const [0, 4, 7, 12]),
    'cancel': (k) => s(
      k,
      'saw',
      const [(7, 0, 0.18)],
      arp: const [0, -3, -7],
      bend: -5,
      timbre: 0.6,
      timbreTo: 0.2,
    ),
    'error': (k) => mix([
      s(k, 'sync', const [(-12, 0, 0.28)], timbre: 0.9, timbreTo: 0.2, to: 0.8),
      db(s(k, 'ring', const [(-11, 0, 0.28)], timbre: 0.3, to: 0.8), -4),
    ]),
    'open': (k) => s(
      k,
      'saw',
      const [(0, 0, 0.22)],
      timbre: 0.1,
      timbreTo: 0.95,
      to: 0.8,
      arp: const [0, 12],
    ),
    'close': (k) => s(
      k,
      'saw',
      const [(0, 0, 0.22)],
      timbre: 0.95,
      timbreTo: 0.05,
      to: 0.3,
      arp: const [0, 12],
    ),
    'text': (k) => s(
      k,
      'ring',
      [
        (k.by(const [24, 26, 21]), 0, 0.03),
      ],
      timbre: 0.4,
      to: 0.7,
    ),
    'save': (k) => mix([
      s(
        k,
        'pwm',
        const [(0, 0, 0.15), (5, 0.15, 0.15), (7, 0.3, 0.15), (12, 0.45, 0.4)],
        arp: const [0, 4, 7],
        timbre: 0.3,
        timbreTo: 0.7,
      ),
      db(
        s(k, 'bass', const [
          (0, 0, 0.3),
          (7, 0.3, 0.15),
          (0, 0.45, 0.4),
        ], to: 0.6),
        -4,
      ),
    ]),
    'buy': (k) => s(
      k,
      'ring',
      const [(19, 0, 0.06), (26, 0.06, 0.3)],
      timbre: 0.6,
      to: 0,
    ),
    'item': (k) => s(
      k,
      'sync',
      const [(12, 0, 0.38)],
      timbre: 0.15,
      timbreTo: 1,
      arp: const [0, 7, 12],
      to: 0.4,
    ),
    'level_up': (k) => mix([
      s(
        k,
        'pwm',
        const [(0, 0, 0.16), (3, 0.16, 0.16), (5, 0.32, 0.16), (7, 0.48, 0.5)],
        arp: const [0, 4, 7, 12],
        to: 0.5,
      ),
      db(
        s(k, 'bass', const [
          (0, 0, 0.16),
          (3, 0.16, 0.16),
          (5, 0.32, 0.16),
          (7, 0.48, 0.5),
        ], to: 0.7),
        -4,
      ),
      db(
        s(
          k,
          'noise',
          const [(0, 0.48, 0.2)],
          timbre: 0.9,
          timbreTo: 0.2,
          to: 0,
        ),
        -12,
      ),
    ]),
  };
}

Map<String, _Make> _fm() {
  Sig f(
    Knobs k,
    String patch,
    List<N> n, {
    double timbre = 0.5,
    double to = 0.1,
    num root = 3,
  }) => chipLine(k, 'fm', patch, n, root: root, timbre: timbre, to: to);
  return {
    'move': (k) => f(k, 'epiano', const [(19, 0, 0.05)], timbre: 0.3),
    'confirm': (k) =>
        f(k, 'bell', const [(12, 0, 0.08), (19, 0.07, 0.3)], timbre: 0.6),
    'cancel': (k) =>
        f(k, 'epiano', const [(9, 0, 0.07), (4, 0.07, 0.2)], timbre: 0.4),
    'error': (k) => f(
      k,
      'growl',
      const [(-12, 0, 0.1), (-13, 0.14, 0.22)],
      timbre: 0.9,
      to: 0.6,
    ),
    'open': (k) => f(k, 'bell', const [
      (0, 0, 0.05),
      (7, 0.05, 0.05),
      (14, 0.1, 0.28),
    ], timbre: 0.4),
    'close': (k) => f(k, 'bell', const [
      (14, 0, 0.05),
      (7, 0.05, 0.05),
      (0, 0.1, 0.28),
    ], timbre: 0.3),
    'text': (k) => f(
      k,
      'epiano',
      [
        (k.by(const [24, 22, 27]), 0, 0.03),
      ],
      timbre: 0.2,
      to: 0.6,
    ),
    'save': (k) => mix([
      f(
        k,
        'epiano',
        const [(0, 0, 0.2), (5, 0.2, 0.2), (7, 0.4, 0.55)],
        timbre: 0.5,
        to: 0.3,
      ),
      f(
        k,
        'epiano',
        const [(4, 0, 0.2), (9, 0.2, 0.2), (11, 0.4, 0.55)],
        timbre: 0.5,
        to: 0.3,
      ),
      db(f(k, 'bell', const [(19, 0.4, 0.55)], timbre: 0.7), -6),
    ]),
    'buy': (k) => f(k, 'bell', const [
      (12, 0, 0.05),
      (16, 0.05, 0.05),
      (19, 0.1, 0.35),
    ], timbre: 0.8),
    'item': (k) => mix([
      f(k, 'brass', const [(7, 0, 0.1), (12, 0.1, 0.36)], timbre: 0.8, to: 0.4),
      db(f(k, 'bell', const [(24, 0.1, 0.36)], timbre: 0.7), -6),
    ]),
    'level_up': (k) => mix([
      f(
        k,
        'brass',
        const [
          (0, 0, 0.12),
          (0, 0.14, 0.06),
          (0, 0.21, 0.06),
          (5, 0.28, 0.14),
          (7, 0.42, 0.14),
          (12, 0.56, 0.5),
        ],
        timbre: 0.8,
        to: 0.5,
      ),
      db(
        f(
          k,
          'brass',
          const [
            (-5, 0, 0.12),
            (-5, 0.14, 0.06),
            (-5, 0.21, 0.06),
            (0, 0.28, 0.14),
            (4, 0.42, 0.14),
            (7, 0.56, 0.5),
          ],
          timbre: 0.6,
          to: 0.5,
        ),
        -3,
      ),
      db(
        f(k, 'bass', const [
          (0, 0, 0.28),
          (5, 0.28, 0.14),
          (7, 0.42, 0.14),
          (0, 0.56, 0.5),
        ], to: 0.5),
        -3,
      ),
    ]),
  };
}

Map<String, _Make> _amiga() {
  // Paula cannot play a 32-step wave above about 890 Hz (its shortest
  // period), nor the organ above about 440 Hz: the set sits low.
  Sig a(
    Knobs k,
    String patch,
    List<N> n, {
    double to = 0.3,
    double bend = 0,
    List<int> arp = const [0],
    num root = -14,
  }) => crunch(
    chipLine(k, 'paula', patch, n, root: root, to: to, bend: bend, arp: arp),
    0.6,
  );
  return {
    'move': (k) => a(k, 'square', const [(19, 0, 0.045)]),
    'confirm': (k) => a(k, 'saw', const [(12, 0, 0.15)], bend: 7, to: 0.5),
    'cancel': (k) => a(k, 'saw', const [(14, 0, 0.17)], bend: -9, to: 0.2),
    'error': (k) => mix([
      a(
        k,
        'bass',
        const [(2, 0, 0.1), (2, 0.12, 0.1), (2, 0.24, 0.18)],
        bend: -2,
        to: 0.7,
      ),
      db(
        a(k, 'noise', const [
          (0, 0, 0.04),
          (0, 0.12, 0.04),
          (0, 0.24, 0.06),
        ], to: 0),
        -8,
      ),
    ]),
    'open': (k) => a(k, 'organ', const [
      (0, 0, 0.06),
      (4, 0.06, 0.06),
      (7, 0.12, 0.06),
      (12, 0.18, 0.16),
    ], to: 0.6),
    'close': (k) => a(k, 'organ', const [
      (12, 0, 0.06),
      (7, 0.06, 0.06),
      (4, 0.12, 0.06),
      (0, 0.18, 0.16),
    ], to: 0.4),
    'text': (k) => a(k, 'pulse', [
      (k.by(const [17, 14, 21]), 0, 0.03),
    ], to: 0.7),
    'save': (k) => a(
      k,
      'organ',
      const [(0, 0, 0.24), (5, 0.24, 0.24), (7, 0.48, 0.45)],
      arp: const [0, 4, 7],
      to: 0.5,
    ),
    'buy': (k) => a(k, 'square', const [
      (24, 0, 0.04),
      (19, 0.04, 0.04),
      (24, 0.08, 0.26),
    ], to: 0),
    'item': (k) => a(k, 'saw', const [
      (7, 0, 0.08),
      (12, 0.08, 0.08),
      (16, 0.16, 0.32),
    ], to: 0.3),
    'level_up': (k) => mix([
      a(k, 'square', const [
        (0, 0, 0.1),
        (7, 0.1, 0.1),
        (12, 0.2, 0.1),
        (7, 0.3, 0.1),
        (12, 0.4, 0.1),
        (16, 0.5, 0.1),
        (19, 0.6, 0.45),
      ], to: 0.6),
      db(
        a(k, 'organ', const [
          (0, 0, 0.2),
          (4, 0.2, 0.2),
          (5, 0.4, 0.2),
          (7, 0.6, 0.45),
        ], to: 0.6),
        -3,
      ),
      db(
        a(k, 'bass', const [
          (0, 0, 0.2),
          (0, 0.2, 0.2),
          (5, 0.4, 0.2),
          (0, 0.6, 0.45),
        ], to: 0.6),
        -3,
      ),
    ]),
  };
}

Map<String, _Make> _snes() {
  Sig s(
    Knobs k,
    String patch,
    List<N> n, {
    double from = 1,
    double to = 0.2,
    double bend = 0,
    num root = 5,
  }) =>
      chipLine(k, 'snes', patch, n, root: root, from: from, to: to, bend: bend);
  return {
    'move': (k) => s(k, 'pluck', const [(12, 0, 0.06)]),
    'confirm': (k) => _echo(
      s(k, 'pluck', const [(7, 0, 0.07), (12, 0.07, 0.07), (19, 0.14, 0.25)]),
    ),
    'cancel': (k) => _echo(
      s(k, 'pluck', const [(12, 0, 0.07), (7, 0.07, 0.07), (2, 0.14, 0.2)]),
    ),
    'error': (k) =>
        s(k, 'lead', const [(-10, 0, 0.12), (-11, 0.15, 0.24)], to: 0.6),
    'open': (k) => mix([
      s(k, 'strings', const [(0, 0, 0.36)], from: 0.2, to: 1),
      db(s(k, 'strings', const [(7, 0, 0.36)], from: 0.2, to: 1), -3),
    ]),
    'close': (k) => mix([
      s(k, 'strings', const [(7, 0, 0.36)], from: 1, to: 0, bend: -3),
      db(s(k, 'strings', const [(0, 0, 0.36)], from: 1, to: 0, bend: -3), -3),
    ]),
    'text': (k) => s(k, 'pluck', [
      (k.by(const [19, 17, 22]), 0, 0.035),
    ]),
    'save': (k) => _echo(
      mix([
        db(s(k, 'strings', const [(0, 0, 0.75)], from: 0.5, to: 0.8), -4),
        db(s(k, 'strings', const [(7, 0, 0.75)], from: 0.5, to: 0.8), -6),
        s(k, 'pluck', const [
          (12, 0, 0.1),
          (14, 0.12, 0.1),
          (19, 0.24, 0.1),
          (24, 0.36, 0.38),
        ]),
      ]),
      gap: 0.18,
    ),
    'buy': (k) => _echo(s(k, 'pluck', const [(24, 0, 0.05), (31, 0.05, 0.3)])),
    'item': (k) => _echo(
      s(k, 'lead', const [
        (7, 0, 0.08),
        (9, 0.08, 0.08),
        (12, 0.16, 0.08),
        (16, 0.24, 0.36),
      ], to: 0.4),
    ),
    'level_up': (k) => _echo(
      mix([
        s(k, 'lead', const [
          (0, 0, 0.14),
          (2, 0.14, 0.14),
          (4, 0.28, 0.14),
          (7, 0.42, 0.14),
          (12, 0.56, 0.6),
        ], to: 0.5),
        db(
          s(
            k,
            'strings',
            const [(-5, 0, 0.56), (0, 0.56, 0.6)],
            from: 0.6,
            to: 1,
          ),
          -4,
        ),
        db(
          s(k, 'bass', const [
            (0, 0, 0.28),
            (-5, 0.28, 0.28),
            (0, 0.56, 0.6),
          ], to: 0.6),
          -3,
        ),
      ]),
      gap: 0.15,
    ),
  };
}

Map<String, _Make> _analog() {
  const soft = chips.PolySpec(
    osc1: chips.Osc.triangle,
    osc2: chips.Osc.sine,
    osc2Mix: 0.3,
    sub: 0,
    cutoff: 0.5,
    resonance: 0.2,
    attack: 0.003,
    release: 0.08,
    delayMix: 0,
    reverbMix: 0.08,
  );
  const lead = chips.PolySpec(
    osc1: chips.Osc.saw,
    osc2: chips.Osc.saw,
    osc2Mix: 0.5,
    detune: 9,
    sub: 0.2,
    cutoff: 0.55,
    resonance: 0.45,
    attack: 0.004,
    release: 0.18,
    glideMs: 60,
    delayMix: 0,
    reverbMix: 0.12,
  );
  const dark = chips.PolySpec(
    osc1: chips.Osc.square,
    osc2: chips.Osc.saw,
    osc2Mix: 0.3,
    sub: 0.4,
    cutoff: 0.28,
    resonance: 0.3,
    attack: 0.004,
    release: 0.16,
    glideMs: 60,
    delayMix: 0,
    reverbMix: 0.1,
  );
  const pad = chips.PolySpec(
    osc1: chips.Osc.saw,
    osc2: chips.Osc.saw,
    osc2Mix: 0.5,
    detune: 14,
    sub: 0.2,
    cutoff: 0.4,
    resonance: 0.2,
    attack: 0.12,
    release: 0.3,
    delayMix: 0,
    reverbMix: 0.25,
  );
  const zap = chips.PolySpec(
    osc1: chips.Osc.square,
    osc2: chips.Osc.sine,
    osc2Mix: 0.2,
    sub: 0,
    cutoff: 0.6,
    resonance: 0.8,
    attack: 0.002,
    release: 0.2,
    delayMix: 0.25,
    delayMs: 110,
    delayFeedback: 0.3,
    reverbMix: 0.1,
  );
  const buzz = chips.PolySpec(
    osc1: chips.Osc.saw,
    osc2: chips.Osc.square,
    osc2Mix: 0.5,
    detune: 30,
    sub: 0.5,
    cutoff: 0.3,
    resonance: 0.5,
    attack: 0.003,
    release: 0.1,
    drive: 0.6,
    delayMix: 0,
    reverbMix: 0.05,
  );
  const run = chips.PolySpec(
    osc1: chips.Osc.saw,
    osc2: chips.Osc.square,
    osc2Mix: 0.3,
    detune: 6,
    sub: 0.1,
    cutoff: 0.5,
    resonance: 0.5,
    attack: 0.003,
    release: 0.15,
    delayMix: 0.3,
    delayMs: 140,
    delayFeedback: 0.35,
    reverbMix: 0.15,
  );
  return {
    'move': (k) => poly(k, soft, const [(12, 0, 0.03)], tail: 0.12),
    'confirm': (k) => poly(
      k,
      lead,
      const [(5, 0, 0.08), (10, 0.08, 0.16)],
      tail: 0.3,
      y: 0.8,
    ),
    'cancel': (k) => poly(
      k,
      dark,
      const [(10, 0, 0.08), (3, 0.08, 0.16)],
      tail: 0.3,
      y: 0.4,
    ),
    'error': (k) => poly(k, buzz, const [
      (-9, 0, 0.1),
      (-8, 0, 0.1),
      (-9, 0.14, 0.18),
      (-8, 0.14, 0.18),
    ], tail: 0.2),
    'open': (k) => poly(
      k,
      pad,
      const [(0, 0, 0.25), (7, 0.04, 0.21), (12, 0.08, 0.17)],
      tail: 0.4,
      y: 0.8,
    ),
    'close': (k) => poly(
      k,
      pad,
      const [(12, 0, 0.12), (7, 0.04, 0.12), (0, 0.08, 0.12)],
      tail: 0.4,
      y: 0.25,
    ),
    'text': (k) => poly(k, soft, [
      (k.by(const [17, 19, 14]), 0, 0.025),
    ], tail: 0.1),
    'save': (k) => poly(
      k,
      pad,
      const [
        (0, 0, 0.3),
        (4, 0, 0.3),
        (7, 0, 0.3),
        (-2, 0.32, 0.4),
        (5, 0.32, 0.4),
        (10, 0.32, 0.4),
        (14, 0.32, 0.4),
      ],
      tail: 0.6,
      y: 0.7,
    ),
    'buy': (k) => poly(
      k,
      zap,
      const [(19, 0, 0.05), (24, 0.06, 0.12)],
      tail: 0.45,
      y: 0.8,
    ),
    'item': (k) => poly(
      k,
      run,
      const [
        (0, 0, 0.07),
        (7, 0.07, 0.07),
        (12, 0.14, 0.07),
        (16, 0.21, 0.07),
        (19, 0.28, 0.25),
      ],
      tail: 0.6,
      y: 0.75,
    ),
    'level_up': (k) => poly(
      k,
      lead.copyWith(glideMs: 0, release: 0.3, reverbMix: 0.25),
      const [
        (0, 0, 0.2),
        (4, 0, 0.2),
        (7, 0, 0.2),
        (5, 0.2, 0.2),
        (9, 0.2, 0.2),
        (12, 0.2, 0.2),
        (7, 0.4, 0.6),
        (11, 0.4, 0.6),
        (14, 0.4, 0.6),
        (19, 0.4, 0.6),
      ],
      tail: 0.7,
      y: 0.85,
    ),
  };
}

Map<String, _Make> _glass() {
  Sig g(Knobs k, List<N> n, {double bright = 0.5, num root = 12}) => struck(
    k,
    n,
    (hz, sec) => glass(hz, k.r, t60: sec, bright: bright),
    root: root,
  );
  Sig b(Knobs k, List<N> n, {num root = 12}) =>
      struck(k, n, (hz, sec) => fmBell(hz, t60: sec), root: root);
  return {
    'move': (k) => g(k, const [(24, 0, 0.07)], bright: 0.3),
    'confirm': (k) => g(k, const [(12, 0, 0.3), (19, 0.07, 0.45)], bright: 0.7),
    'cancel': (k) => g(k, const [(14, 0, 0.2), (9, 0.07, 0.28)], bright: 0.2),
    'error': (k) => mix([
      g(
        k,
        const [(0, 0, 0.12), (1, 0, 0.12), (0, 0.14, 0.16), (1, 0.14, 0.16)],
        bright: 0.2,
        root: 0,
      ),
      db(tick(k.r, hz: k.f(1800), ms: 3), -6),
    ]),
    'open': (k) => g(k, const [
      (0, 0, 0.2),
      (2, 0.03, 0.2),
      (7, 0.06, 0.2),
      (9, 0.09, 0.2),
      (14, 0.12, 0.4),
    ]),
    'close': (k) => g(k, const [
      (14, 0, 0.2),
      (9, 0.03, 0.2),
      (7, 0.06, 0.2),
      (2, 0.09, 0.2),
      (0, 0.12, 0.35),
    ], bright: 0.3),
    'text': (k) => g(k, [
      (k.by(const [28, 31, 26]), 0, 0.035),
    ], bright: 0.2),
    'save': (k) => mix([
      g(k, const [
        (0, 0, 0.8),
        (7, 0.15, 0.8),
        (12, 0.3, 0.8),
        (16, 0.45, 0.9),
      ], bright: 0.6),
      at(
        k.d(0.45),
        db(
          sparkle(k.d(0.5), k.r, count: 10, lo: k.f(3500), hi: k.f(8000)),
          -10,
        ),
      ),
    ]),
    'buy': (k) => mix([
      g(k, const [(24, 0, 0.25), (31, 0.05, 0.4)], bright: 1),
      db(coin(k.f(note(36)), k.r, t60: 0.3), -8),
    ]),
    'item': (k) => mix([
      b(k, const [
        (7, 0, 0.25),
        (11, 0.06, 0.25),
        (14, 0.12, 0.25),
        (19, 0.18, 0.5),
      ], root: 3),
      at(
        k.d(0.18),
        db(sparkle(k.d(0.4), k.r, count: 8, lo: k.f(3000), hi: k.f(6500)), -18),
      ),
    ]),
    'level_up': (k) => mix([
      b(k, const [
        (0, 0, 0.4),
        (4, 0.09, 0.4),
        (7, 0.18, 0.4),
        (12, 0.27, 0.4),
        (16, 0.36, 0.4),
        (19, 0.45, 0.9),
      ]),
      g(k, const [
        (0, 0.45, 0.9),
        (7, 0.45, 0.9),
        (24, 0.45, 0.9),
      ], bright: 0.8),
      at(
        k.d(0.45),
        db(sparkle(k.d(0.8), k.r, count: 22, lo: k.f(3500), hi: k.f(9000)), -8),
      ),
    ]),
  };
}

Map<String, _Make> _wood() {
  Sig m(Knobs k, List<N> n, {num root = 3, double bright = 0.6}) => struck(
    k,
    n,
    (hz, sec) => mix([
      ring(sec * 1.1, barModes(hz, sec, count: 4, bright: bright)),
      db(tick(k.r, hz: math.min(hz * 4, 9000), ms: 2), -8),
    ]),
    root: root,
  );
  return {
    'move': (k) => clack(k, 1900, t60: 0.018),
    'confirm': (k) => m(k, const [(0, 0, 0.18), (7, 0.07, 0.3)]),
    'cancel': (k) => m(k, const [(4, 0, 0.15), (-3, 0.07, 0.22)], bright: 0.4),
    'error': (k) => mix([
      woodHit(k, hz: 150, ringSec: 0.06),
      at(k.d(0.13), woodHit(k, hz: 140, ringSec: 0.08)),
    ]),
    'open': (k) => mix([
      clack(k, 900, t60: 0.03),
      at(
        k.d(0.03),
        m(k, const [(0, 0, 0.12), (5, 0.04, 0.12), (12, 0.08, 0.25)]),
      ),
    ]),
    'close': (k) => mix([
      m(k, const [
        (12, 0, 0.12),
        (5, 0.04, 0.12),
        (0, 0.08, 0.15),
      ], bright: 0.4),
      at(k.d(0.13), woodHit(k, hz: 210, ringSec: 0.05)),
    ]),
    'text': (k) => clack(k, k.by(const [2600.0, 2300.0, 2950.0]), t60: 0.012),
    'save': (k) => m(k, const [
      (0, 0, 0.3),
      (4, 0.11, 0.3),
      (7, 0.22, 0.3),
      (12, 0.33, 0.3),
      (12, 0.41, 0.3),
      (12, 0.48, 0.5),
    ]),
    'buy': (k) => mix([
      woodHit(k, hz: 520, ringSec: 0.05),
      at(k.d(0.09), woodHit(k, hz: 700, ringSec: 0.06)),
      at(
        k.d(0.1),
        db(
          scatter(
            k.d(0.15),
            14,
            k.r,
            (r, t) => gain(
              tick(r, hz: k.f(r.range(3000, 7000)), ms: 1.5),
              r.range(0.2, 0.8),
            ),
          ),
          -6,
        ),
      ),
    ]),
    'item': (k) => m(k, const [
      (7, 0, 0.12),
      (9, 0.05, 0.12),
      (7, 0.1, 0.12),
      (9, 0.15, 0.12),
      (14, 0.2, 0.4),
    ], root: 15),
    'level_up': (k) => m(k, const [
      (0, 0, 0.2),
      (2, 0.07, 0.2),
      (4, 0.14, 0.2),
      (7, 0.21, 0.2),
      (9, 0.28, 0.2),
      (12, 0.35, 0.2),
      (16, 0.45, 0.2),
      (12, 0.51, 0.2),
      (16, 0.57, 0.2),
      (12, 0.63, 0.2),
      (16, 0.69, 0.2),
      (19, 0.76, 0.6),
      (7, 0.76, 0.6),
    ]),
  };
}

Map<String, _Make> _turntable() {
  Sig hits(Knobs k, List<(Float32List, double)> h) => _sampler(
    k,
    shelfLow(mix([for (final (b, t) in h) at(t, _from32(b))]), 220, -10),
  );
  Sig cut(Knobs k, List<deck.Stroke> strokes, {double bpm = 120}) =>
      _sampler(k, _from32(deck.scratch(deck.ahh(), strokes, bpm)));
  const a = 0.42;
  return {
    'move': (k) => hits(k, [(drums.hat(), 0)]),
    'confirm': (k) => hits(k, [
      (drums.kick(tone: 1.2), 0),
      (drums.snare(tone: 1.1, snap: 0.7), 0.11),
    ]),
    'cancel': (k) => cut(k, const [deck.Stroke(0.4, a, 0)]),
    'error': (k) => cut(k, [
      deck.Stroke(0.3, 0, 0.12),
      deck.Stroke(0.3, 0.12, 0),
      deck.Stroke(0.5, 0, 0.1, fader: (u) => u < 0.7),
    ], bpm: 150),
    'open': (k) => cut(k, const [deck.Stroke(0.45, 0, a)]),
    'close': (k) => hits(k, [
      (deck.scratch(deck.ahh(), const [deck.Stroke(0.35, a, 0.05)], 120), 0),
      (drums.rim(), 0.16),
    ]),
    'text': (k) => hits(k, [
      (k.by([drums.shaker(), drums.rim(), drums.hat()]), 0),
    ]),
    'save': (k) => hits(k, [
      (drums.kick(), 0),
      (drums.hat(), 0.12),
      (drums.snare(), 0.24),
      (drums.hat(), 0.36),
      (drums.kick(tone: 1.1), 0.42),
      (drums.hat(open: true), 0.48),
      (deck.scratch(deck.ahh(), deck.pattern('stab', 0.6), 125), 0.48),
    ]),
    'buy': (k) => hits(k, [
      (drums.snare(tone: 1.3, snap: 0.6), 0),
      (drums.hat(open: true), 0.02),
      (drums.rim(), 0.12),
    ]),
    'item': (k) => hits(k, [
      (
        deck.scratch(deck.ahh(), [
          ...deck.pattern('chirp', 0.6, beats: 0.5),
          ...deck.pattern('chirp', 0.6, beats: 0.5),
        ], 130),
        0,
      ),
      (drums.kick(), 0.46),
      (drums.hat(open: true), 0.46),
    ]),
    'level_up': (k) => hits(k, [
      (deck.routine(deck.ahh(), const ['baby', 'chirp', 'transform'], 132), 0),
      (drums.kick(), 0),
      (drums.hat(), 0.227),
      (drums.snare(), 0.454),
      (drums.hat(), 0.68),
      (drums.kick(), 0.795),
      (drums.kick(), 0.909),
      (drums.hat(), 1.136),
      (drums.snare(), 1.363),
      (drums.hat(open: true), 1.363),
    ]),
  };
}

const _levels = {'move': -4.0, 'text': -6.0};
const _source = {
  'gameboy': 'gb',
  'nes': 'nes',
  'c64': 'sid',
  'fm': 'fm',
  'amiga': 'paula',
  'snes': 'snes',
};

List<Sfx> _set(String id, Map<String, _Make> make) => [
  for (final e in setEvents.keys)
    Sfx(
      'ui_${id}_$e',
      'Menu set "$id", ${_eventAbout[e]}. ${setAbout[id]}',
      mono(make[e]!),
      variations: e == 'text' ? 3 : 1,
      level: _levels[e] ?? 0,
      maxSeconds: 3,
      fits: uiSounds.firstWhere((s) => s.name == setEvents[e]).fits,
      tags: {
        'set': id,
        'event': e,
        if (_source[id] != null) 'chip': _source[id]!,
      },
    ),
];

/// Ten more sets of the menu sounds, each from its own source.
final List<Sfx> uiSetSounds = [
  ..._set('gameboy', _gameboy()),
  ..._set('nes', _nes()),
  ..._set('c64', _c64()),
  ..._set('fm', _fm()),
  ..._set('amiga', _amiga()),
  ..._set('snes', _snes()),
  ..._set('analog', _analog()),
  ..._set('glass', _glass()),
  ..._set('wood', _wood()),
  ..._set('turntable', _turntable()),
];
