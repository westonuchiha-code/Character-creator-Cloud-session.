// Game kits: the sounds of a fight, of magic, a door, a chest and a
// monster, played on the same sources as the menu sets, so a game that
// takes the Game Boy menu set can have the rest of its sounds from the
// same machine. Each kit plays the events on its own tone, second
// tone, bass and noise channels, as games on that machine did: a hit
// is the noise channel and a falling bass, magic is fast broken
// chords.
import 'dart:math' as math;

import 'dart:typed_data';

import '../dsp.dart';
import '../sound.dart';
import 'battle.dart' show battleSounds;
import 'common.dart';
import 'creature.dart' show creatureSounds;
import 'magic.dart' show magicSounds;
import 'ui_sets.dart';
import 'world.dart' show worldSounds;

/// The events every kit has, and the full sound each stands beside
/// (its fits are the kit sound's fits too).
const kitEvents = <String, String>{
  'swing': 'battle_swing_medium',
  'hit': 'battle_hit_flesh',
  'hit_heavy': 'battle_hit_flesh_heavy',
  'block': 'battle_block_shield',
  'critical': 'battle_critical',
  'miss': 'battle_miss',
  'ko': 'battle_fall',
  'cast': 'magic_cast',
  'fire': 'magic_fire_hit',
  'ice': 'magic_ice_hit',
  'lightning': 'magic_lightning_hit',
  'heal': 'magic_heal',
  'door': 'world_door_open',
  'chest': 'world_chest_open',
  'monster': 'creature_growl',
  'monster_die': 'creature_death',
};

const _kitAbout = <String, String>{
  'swing': 'a weapon swung',
  'hit': 'a hit',
  'hit_heavy': 'a heavy hit',
  'block': 'a blow blocked',
  'critical': 'a critical hit',
  'miss': 'a miss',
  'ko': 'someone beaten',
  'cast': 'a spell cast',
  'fire': 'fire magic',
  'ice': 'ice magic',
  'lightning': 'lightning magic',
  'heal': 'healing',
  'door': 'a door',
  'chest': 'a chest opened',
  'monster': 'a monster\'s cry',
  'monster_die': 'a monster beaten',
};

typedef KitLine = Sig Function(
  Knobs k,
  List<N> notes, {
  double from,
  double to,
  double bend,
  List<int> arp,
  double timbre,
  double? timbreTo,
});

/// One machine's channels.
class Kit {
  Kit(
    this.id,
    this.tone,
    this.alt,
    this.bass,
    this.noise, {
    this.finish,
    this.chord = const [0, 4, 7],
    this.chip,
  });
  final String id;
  final KitLine tone, alt, bass, noise;
  final Sig Function(Sig x)? finish;

  /// The broken chord its magic uses.
  final List<int> chord;
  final String? chip;
}

/// A chip channel as a kit line. Notes above [top] semitones over the
/// root are brought down an octave at a time: the chip's own top note.
KitLine _chipCh(
  String chipId,
  String patch, {
  num root = 0,
  num top = 48,
  double level = 0,
}) =>
    (
      k,
      notes, {
      from = 1,
      to = 0.2,
      bend = 0,
      arp = const [0],
      timbre = 0.5,
      timbreTo,
    }) {
      num fold(num s) {
        while (s > top) {
          s -= 12;
        }
        return s;
      }

      return db(
        chipLine(
          k,
          chipId,
          patch,
          [for (final (s, at, sec) in notes) (fold(s), at, sec)],
          root: root,
          from: from,
          to: to,
          bend: bend,
          arp: arp,
          timbre: timbre,
          timbreTo: timbreTo,
        ),
        level,
      );
    };

/// The analog synth as a kit line: saws through a filter that follows
/// [timbre]; bends are played by the oscillators themselves.
KitLine _analogCh({num root = 0, Wave wave = Wave.saw, double q = 2.5}) =>
    (
      k,
      notes, {
      from = 1,
      to = 0.2,
      bend = 0,
      arp = const [0],
      timbre = 0.5,
      timbreTo,
    }) => mix([
      for (final (s, at0, sec) in notes)
        at(k.d(at0), () {
          final d = k.d(sec);
          double hz(double t) {
            final step = arp[(t * 50).floor() % arp.length];
            return k.f(note(root + s + step + bend * t / d));
          }

          double cut(double t) =>
              hz(t) *
              (1.5 + 14 * (timbre + ((timbreTo ?? timbre) - timbre) * t / d));
          return shape(
            lp(
              mix([
                osc(d, hz, wave: wave),
                db(osc(d, (t) => hz(t) * 1.007, wave: wave), -3),
              ]),
              cut,
              q: q,
            ),
            (t) => from + (to - from) * t / d,
          );
        }()),
    ]);

/// Analog noise: white noise through a resonant filter; the note sets
/// where the filter sits.
KitLine _analogNoise() =>
    (
      k,
      notes, {
      from = 1,
      to = 0.2,
      bend = 0,
      arp = const [0],
      timbre = 0.5,
      timbreTo,
    }) => mix([
      for (final (s, at0, sec) in notes)
        at(k.d(at0), () {
          final d = k.d(sec);
          return shape(
            lp(
              white(d, k.r),
              (t) =>
                  k.f(
                    300 +
                        9000 *
                            _sq(
                              timbre + ((timbreTo ?? timbre) - timbre) * t / d,
                            ),
                  ) *
                  math.pow(2, s / 24),
              q: 3,
            ),
            (t) => from + (to - from) * t / d,
          );
        }()),
    ]);

Sig _echo2(Sig x) =>
    mix([x, at(0.12, db(lp(x, 3200), -10)), at(0.24, db(lp(x, 2000), -18))]);

final List<Kit> kits = [
  Kit(
    'gameboy',
    _chipCh('gb', 'pulse', root: 0),
    _chipCh('gb', 'wave', root: 0),
    _chipCh('gb', 'wavebass', root: 0),
    _chipCh('gb', 'noise', level: -3),
    chip: 'gb',
  ),
  Kit(
    'nes',
    _chipCh('nes', 'pulse', root: -2),
    _chipCh('nes', 'triangle', root: -2),
    _chipCh('nes', 'tribass', root: -2),
    _chipCh('nes', 'noise', level: -3),
    chord: const [0, 3, 7],
    chip: 'nes',
  ),
  Kit(
    'c64',
    _chipCh('sid', 'pwm', root: -5),
    _chipCh('sid', 'sync', root: -5),
    _chipCh('sid', 'bass', root: -5),
    _chipCh('sid', 'noise', level: -3),
    chord: const [0, 3, 7, 12],
    chip: 'sid',
  ),
  Kit(
    'fm',
    _chipCh('fm', 'brass', root: 3, top: 26),
    _chipCh('fm', 'bell', root: 3, top: 26),
    _chipCh('fm', 'bass', root: 3),
    _chipCh('sms', 'noise', level: -3),
    chord: const [0, 4, 7, 11],
    chip: 'fm',
  ),
  Kit(
    'amiga',
    _chipCh('paula', 'saw', root: -14, top: 24),
    _chipCh('paula', 'square', root: -14, top: 24),
    _chipCh('paula', 'bass', root: -14, top: 12),
    _chipCh('paula', 'noise', root: -42, top: 10, level: -3),
    finish: (x) => crunch(x, 0.6),
    chord: const [0, 3, 7],
    chip: 'paula',
  ),
  Kit(
    'snes',
    _chipCh('snes', 'lead', root: 0),
    _chipCh('snes', 'pluck', root: 0),
    _chipCh('snes', 'bass', root: 0),
    _chipCh('snes', 'noise', level: -3),
    finish: _echo2,
    chord: const [0, 5, 7],
    chip: 'snes',
  ),
  Kit(
    'analog',
    _analogCh(),
    _analogCh(wave: Wave.square, q: 4),
    _analogCh(root: -24, wave: Wave.saw, q: 1.5),
    _analogNoise(),
    chord: const [0, 7, 12],
  ),
];

typedef _Ev = Sig Function(Knobs k, Kit c);

final Map<String, _Ev> _events = {
  'swing': (k, c) => c.noise(
    k,
    const [(12, 0, 0.13)],
    timbre: 0.2,
    timbreTo: 0.9,
    from: 0.3,
    to: 0.9,
  ),
  'hit': (k, c) => mix([
    c.noise(k, const [(0, 0, 0.07)], timbre: 0.6, to: 0),
    c.bass(k, const [(12, 0, 0.09)], bend: -12, to: 0.3),
  ]),
  'hit_heavy': (k, c) => mix([
    c.noise(k, const [(-6, 0, 0.16)], timbre: 0.5, timbreTo: 0.1, to: 0),
    c.bass(k, const [(12, 0, 0.2)], bend: -19, to: 0.4),
    db(c.tone(k, const [(0, 0, 0.05)], bend: -12, timbre: 0.2), -4),
  ]),
  'block': (k, c) => mix([
    c.alt(k, const [(31, 0, 0.03), (26, 0.03, 0.08)], to: 0.1, timbre: 0.8),
    db(c.noise(k, const [(18, 0, 0.025)], timbre: 0.95, to: 0), -4),
  ]),
  'critical': (k, c) => mix([
    c.noise(k, const [(0, 0, 0.09)], timbre: 0.7, to: 0),
    c.bass(k, const [(12, 0, 0.1)], bend: -14),
    at(
      k.d(0.05),
      c.tone(
        k,
        const [
          (12, 0, 0.04),
          (19, 0.04, 0.04),
          (24, 0.08, 0.04),
          (31, 0.12, 0.2),
        ],
        to: 0.4,
        timbre: 0.25,
      ),
    ),
  ]),
  'miss': (k, c) =>
      c.alt(k, const [(21, 0, 0.14)], bend: -9, from: 0.7, to: 0, timbre: 0.3),
  'ko': (k, c) => mix([
    c.tone(
      k,
      const [(12, 0, 0.1), (9, 0.1, 0.1), (5, 0.2, 0.1), (0, 0.3, 0.32)],
      bend: -2,
      to: 0.3,
    ),
    db(c.bass(k, const [(12, 0.3, 0.32)], bend: -12, to: 0.2), -2),
  ]),
  'cast': (k, c) => mix([
    c.alt(
      k,
      const [(0, 0, 0.5)],
      arp: c.chord,
      bend: 12,
      from: 0.3,
      to: 1,
      timbre: 0.2,
      timbreTo: 0.8,
    ),
    db(
      c.tone(
        k,
        const [(12, 0.25, 0.25)],
        arp: c.chord,
        bend: 12,
        from: 0.2,
        to: 0.8,
      ),
      -5,
    ),
  ]),
  'fire': (k, c) => mix([
    c.noise(
      k,
      const [(-12, 0, 0.5)],
      timbre: 0.25,
      timbreTo: 0.6,
      from: 1,
      to: 0,
    ),
    c.bass(k, const [(5, 0, 0.4)], bend: 7, to: 0.2, arp: const [0, 1]),
  ]),
  'ice': (k, c) => mix([
    c.alt(
      k,
      const [
        (31, 0, 0.04),
        (26, 0.04, 0.04),
        (31, 0.08, 0.04),
        (24, 0.12, 0.04),
        (28, 0.16, 0.26),
      ],
      to: 0.3,
      timbre: 0.7,
    ),
    db(
      c.noise(k, const [(24, 0, 0.03), (24, 0.08, 0.03)], timbre: 1, to: 0),
      -6,
    ),
  ]),
  'lightning': (k, c) => mix([
    c.noise(
      k,
      const [(6, 0, 0.04), (6, 0.06, 0.04), (0, 0.12, 0.2)],
      timbre: 0.9,
      timbreTo: 0.4,
      to: 0.1,
    ),
    c.tone(
      k,
      const [
        (24, 0, 0.03),
        (7, 0.03, 0.03),
        (19, 0.06, 0.03),
        (2, 0.09, 0.03),
        (26, 0.12, 0.05),
      ],
      to: 0.8,
      timbre: 0.12,
    ),
    db(c.bass(k, const [(0, 0.14, 0.22)], bend: -7, arp: const [0, 2]), -2),
  ]),
  'heal': (k, c) => mix([
    c.tone(
      k,
      const [
        (0, 0, 0.09),
        (4, 0.09, 0.09),
        (7, 0.18, 0.09),
        (12, 0.27, 0.09),
        (16, 0.36, 0.36),
      ],
      to: 0.5,
      timbre: 0.25,
    ),
    db(
      c.alt(k, const [
        (7, 0, 0.18),
        (12, 0.18, 0.18),
        (19, 0.36, 0.36),
      ], to: 0.5),
      -4,
    ),
  ]),
  'door': (k, c) => mix([
    c.noise(
      k,
      const [(0, 0, 0.12)],
      timbre: 0.3,
      timbreTo: 0.6,
      from: 0.4,
      to: 0.8,
    ),
    at(
      k.d(0.13),
      mix([
        c.bass(k, const [(7, 0, 0.09)], bend: -7),
        db(c.noise(k, const [(-6, 0, 0.04)], timbre: 0.4, to: 0), -3),
      ]),
    ),
  ]),
  'chest': (k, c) => mix([
    c.bass(k, const [(5, 0, 0.07)], bend: -5),
    db(c.noise(k, const [(0, 0, 0.04)], timbre: 0.5, to: 0), -3),
    at(
      k.d(0.1),
      c.alt(k, const [
        (0, 0, 0.05),
        (7, 0.05, 0.05),
        (12, 0.1, 0.05),
        (19, 0.15, 0.32),
      ], to: 0.4),
    ),
  ]),
  'monster': (k, c) => mix([
    c.bass(
      k,
      const [(7, 0, 0.42)],
      bend: -4,
      arp: const [0, 1, 0, -1],
      from: 0.6,
      to: 0.9,
      timbre: 0.8,
    ),
    db(
      c.noise(
        k,
        const [(-12, 0, 0.42)],
        timbre: 0.15,
        timbreTo: 0.35,
        from: 0.5,
        to: 0.2,
      ),
      -6,
    ),
  ]),
  'monster_die': (k, c) => mix([
    c.bass(k, const [(19, 0, 0.55)], bend: -24, to: 0.2, arp: const [0, 1]),
    db(c.noise(k, const [(0, 0, 0.5)], timbre: 0.8, timbreTo: 0.1, to: 0), -4),
  ]),
};

/// The game kits: sixteen events on each of seven sources.
final List<Sfx> kitSounds = [
  for (final c in kits)
    for (final e in kitEvents.keys)
      Sfx(
        'kit_${c.id}_$e',
        'Game kit "${c.id}", ${_kitAbout[e]}. ${setAbout[c.id]}',
        mono((k) {
          final x = _release(_events[e]!(k, c));
          return c.finish == null ? x : c.finish!(x);
        }),
        variations: 1,
        maxSeconds: 3,
        fits: _full(kitEvents[e]!).fits,
        tags: {'set': c.id, 'event': e, if (c.chip != null) 'chip': c.chip!},
      ),
];

Sfx _full(String name) => [
  ...battleSounds,
  ...magicSounds,
  ...worldSounds,
  ...creatureSounds,
].firstWhere((s) => s.name == name);

double _sq(double x) => x * x;

/// Lets go of the last notes over a moment instead of stopping dead:
/// some of these channels have no volume of their own (the NES
/// triangle), and a sound cut at full level reads as a mistake.
Sig _release(Sig x) {
  final n = (x.length * 0.35).round().clamp(1, samples(0.09));
  final from = x.length - n;
  return Float64List.fromList([
    for (var i = 0; i < x.length; i++)
      i < from ? x[i] : x[i] * _sq((x.length - i) / n),
  ]);
}
