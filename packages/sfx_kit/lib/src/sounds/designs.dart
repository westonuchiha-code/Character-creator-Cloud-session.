// Designs: the sounds a game plays most, each made several clearly
// different ways, so a game can pick the one that suits it. A design
// has its own source and character, not the same sound at another
// pitch:
//   dry      close and short: noise and small resonances, no room.
//   heavy    low and big: drum-machine kick and snare bodies, pitched
//            down, in a room.
//   cartoon  the analog synth sliding and bouncing: zips, bonks, boings.
//   adlib    the AdLib FM chip and its rhythm voices: hard, metallic.
//   mouth    a speech chip saying the sound, like a beatboxer.
// The plain sounds (battle_slash_flesh and the rest) are the full,
// layered design of each event.
import 'dart:typed_data';

import 'package:chip_synth/chip_synth.dart' as chips;

import '../album/drums.dart' as drums;
import '../dsp.dart';
import '../sound.dart';
import 'battle.dart' show battleSounds;
import 'common.dart';
import 'creature.dart' show creatureSounds;
import 'magic.dart' show magicSounds;
import 'steps.dart' show stepSounds;
import 'ui.dart' show uiSounds;
import 'ui_sets.dart';
import 'world.dart' show worldSounds;

/// What each design sounds like.
const designAbout = <String, String>{
  'dry': 'Close and short: no room, no tail.',
  'heavy': 'Low and big: drum bodies pitched down, in a room.',
  'cartoon': 'Analog synth slides and bounces: zips, bonks and boings.',
  'adlib': 'AdLib FM chip and its rhythm voices: hard and metallic.',
  'mouth': 'A speech chip saying the sound, like a beatboxer.',
};

/// The events that come in designs: the group each belongs to and the
/// full sound it stands beside (whose fits it shares).
const designEvents = <String, (String, String)>{
  'sword_hit': ('battle', 'battle_slash_flesh'),
  'blunt_hit': ('battle', 'battle_hit_blunt'),
  'guard': ('battle', 'battle_block_shield'),
  'parry': ('battle', 'battle_parry'),
  'footstep': ('step', 'step_concrete'),
  'door': ('world', 'world_door_open'),
  'chest': ('world', 'world_chest_open'),
};

const _what = <String, String>{
  'sword_hit': 'a blade hitting',
  'blunt_hit': 'a blunt weapon hitting',
  'guard': 'a blow taken on a shield or guard',
  'parry': 'a blow knocked aside',
  'footstep': 'a footstep',
  'door': 'a door opening',
  'chest': 'a chest opening',
};

Sig _f(Float32List x) => Float64List.fromList(x);

/// A drum from the drum machine, played at [rate] of its own speed.
Sig _drum(Knobs k, Float32List x, double rate) => speed(_f(x), k.f(rate));

/// A short rough tear of noise round [hz]: the part of a big hit that a
/// small speaker can still play.
Sig _tear(Knobs k, double sec, double hz) =>
    decay(drive(bp(white(k.d(sec), k.r), k.f(hz), q: 0.9), 2), k.d(sec / 5));

/// A big sound's room, with the lowest bass held back: the weight should
/// come from the body of the hit, not from what only a subwoofer plays.
Sig _big(Knobs k, double size, List<Sig> parts) =>
    shelfLow(room(mix(parts), size: size, mix: 0.14, tail: 0.3), k.f(170), -7);

/// A speech chip saying [text]. [hz] is the voice's pitch.
Sig _say(
  Knobs k,
  String text, {
  double hz = 110,
  chips.SpeechChip chip = chips.SpeechChip.tms5220,
  double rate = 1.2,
  bool whisper = false,
}) => _f(
  chips.renderSpeech(
    chips.textToSpeech(text),
    chips.SpeechSettings(
      chip: chip,
      pitch: k.f(hz),
      speed: (rate / k.d(1)).clamp(0.5, 2.0),
      contour: chips.Contour.flat,
      whisper: whisper,
    ),
    rate: sampleRate.toDouble(),
  ),
);

/// The cartoon synth: one saw and a square with a long glide, so notes
/// slide into each other.
const _zip = chips.PolySpec(
  osc1: chips.Osc.saw,
  osc2: chips.Osc.square,
  osc2Mix: 0.35,
  sub: 0,
  cutoff: 0.6,
  resonance: 0.5,
  attack: 0.002,
  release: 0.05,
  glideMs: 70,
  delayMix: 0,
  reverbMix: 0,
);

/// Round and hollow, with a wobble: bonks and boings.
const _bonk = chips.PolySpec(
  osc1: chips.Osc.triangle,
  osc2: chips.Osc.sine,
  osc2Mix: 0.5,
  sub: 0.3,
  cutoff: 0.5,
  resonance: 0.25,
  attack: 0.001,
  release: 0.12,
  glideMs: 90,
  vibratoCents: 60,
  vibratoRate: 13,
  delayMix: 0,
  reverbMix: 0,
);

Sig _fmLine(
  Knobs k,
  String patch,
  List<N> notes, {
  num root = 0,
  double to = 0.1,
  double bend = 0,
  bool rhythm = false,
}) => chipLine(
  k,
  rhythm ? 'opl2drums' : 'opl2',
  patch,
  notes,
  root: root,
  to: to,
  bend: bend,
);

typedef _Make = Sig Function(Knobs k);

final Map<String, Map<String, _Make>> _designs = {
  'dry': {
    'sword_hit': (k) => mix([
      tick(k.r, hz: k.f(5200), ms: 1.2),
      burst(k.r, k.d(0.07), lo: k.f(1800), hi: k.f(9000), tau: k.d(0.012)),
      db(thump(k.f(170), t60: k.d(0.05)), -4),
    ]),
    'blunt_hit': (k) => mix([
      db(thump(k.f(190), t60: k.d(0.08), drop: 2.2), -3),
      ring(k.d(0.07), [
        Mode(k.f(520), k.d(0.045), 0.6),
        Mode(k.f(870), k.d(0.03), 0.4),
      ]),
      burst(k.r, k.d(0.06), lo: k.f(300), hi: k.f(2400), tau: k.d(0.012)),
    ]),
    'guard': (k) => mix([
      ring(k.d(0.09), barModes(k.f(310), k.d(0.07), count: 4, bright: 0.5)),
      db(
        burst(k.r, k.d(0.04), lo: k.f(500), hi: k.f(4000), tau: k.d(0.006)),
        -3,
      ),
    ]),
    'parry': (k) => mix([
      tick(k.r, hz: k.f(6500), ms: 1),
      db(
        ring(k.d(0.1), [
          Mode(k.f(3100), k.d(0.08), 1),
          Mode(k.f(4370), k.d(0.06), 0.7),
          Mode(k.f(7150), k.d(0.035), 0.4),
        ]),
        -3,
      ),
    ]),
    'footstep': (k) => mix([
      db(tick(k.r, hz: k.f(k.r.range(1500, 2100)), ms: 2.5, q: 0.8), -3),
      at(
        k.d(k.r.range(0.03, 0.045)),
        burst(
          k.r,
          k.d(0.05),
          lo: k.f(k.r.range(250, 380)),
          hi: k.f(k.r.range(2200, 3200)),
          tau: k.d(0.011),
          attack: 0.002,
        ),
      ),
    ]),
    'door': (k) => mix([
      tick(k.r, hz: k.f(2600), ms: 2),
      at(k.d(0.03), db(ring(k.d(0.05), [Mode(k.f(1450), k.d(0.04), 1)]), -6)),
      at(
        k.d(0.1),
        db(
          scatter(
            k.d(0.32),
            26,
            k.r,
            (r, t) => tick(r, hz: k.f(520 + 420 * t), ms: 3, q: 4),
            density: (t) => 0.4 + t,
          ),
          -5,
        ),
      ),
      at(k.d(0.44), db(thump(k.f(130), t60: k.d(0.06)), -3)),
    ]),
    'chest': (k) => mix([
      tick(k.r, hz: k.f(3400), ms: 1.5),
      at(k.d(0.06), tick(k.r, hz: k.f(2700), ms: 1.5)),
      at(
        k.d(0.15),
        mix([
          ring(k.d(0.1), barModes(k.f(240), k.d(0.08), count: 4, bright: 0.45)),
          db(
            burst(k.r, k.d(0.05), lo: k.f(200), hi: k.f(2500), tau: k.d(0.01)),
            -5,
          ),
        ]),
      ),
    ]),
  },
  'heavy': {
    'sword_hit': (k) => _big(k, 0.3, [
      db(
        whoosh(k.d(0.09), k.r, from: k.f(2600), to: k.f(700), peakAt: 0.8),
        -6,
      ),
      at(k.d(0.07), _drum(k, drums.snare(tone: 0.8, snap: 1.4), 0.72)),
      at(k.d(0.07), db(_drum(k, drums.kick(), 1.1), -6)),
      at(k.d(0.075), db(_tear(k, 0.2, 1500), -3)),
    ]),
    'blunt_hit': (k) => _big(k, 0.35, [
      _drum(k, drums.kick(tone: 0.8), 1.05),
      db(_drum(k, drums.snare(tone: 0.7, snap: 0.5), 0.5), -2),
      db(_tear(k, 0.16, 520), 2),
    ]),
    'guard': (k) => _big(k, 0.35, [
      db(_drum(k, drums.kick(), 1.2), -3),
      ring(
        k.d(0.5),
        plateModes(k.f(260), k.f(2200), k.d(0.42), k.r, count: 12),
      ),
      db(_tear(k, 0.1, 900), -2),
    ]),
    'parry': (k) => room(
      mix([
        db(_drum(k, drums.rim(), 0.7), -2),
        ring(
          k.d(0.9),
          plateModes(k.f(420), k.f(5200), k.d(0.85), k.r, count: 12, tilt: 0.7),
        ),
      ]),
      size: 0.45,
      mix: 0.22,
      tail: 0.5,
    ),
    'footstep': (k) => room(
      mix([
        thump(k.f(k.r.range(95, 120)), t60: k.d(0.1), drop: 1.8),
        db(
          burst(
            k.r,
            k.d(0.09),
            lo: k.f(220),
            hi: k.f(k.r.range(1100, 1700)),
            tau: k.d(0.022),
            attack: 0.003,
          ),
          3,
        ),
        at(k.d(k.r.range(0.05, 0.07)), db(thump(k.f(95), t60: k.d(0.06)), -8)),
      ]),
      size: 0.25,
      mix: 0.12,
      tail: 0.2,
    ),
    'door': (k) => _big(k, 0.5, [
      swell(
        bp(brown(k.d(0.75), k.r), (double t) => k.f(320 + 380 * t), q: 1.5),
        peakAt: 0.7,
      ),
      db(
        scatter(
          k.d(0.7),
          24,
          k.r,
          (r, t) => ring(0.08, [Mode(k.f(r.range(240, 620)), 0.07)]),
        ),
        -5,
      ),
      at(
        k.d(0.76),
        mix([
          _drum(k, drums.kick(tone: 0.7), 1),
          db(_drum(k, drums.snare(tone: 0.6, snap: 0.4), 0.45), -4),
        ]),
      ),
    ]),
    'chest': (k) => _big(k, 0.35, [
      _drum(k, drums.rim(), 0.5),
      at(
        k.d(0.12),
        db(
          swell(
            bp(
              osc(k.d(0.3), (double t) => k.f(95 + 200 * t), wave: Wave.saw),
              k.f(720),
              q: 1.2,
            ),
            peakAt: 0.6,
          ),
          -3,
        ),
      ),
      at(
        k.d(0.44),
        mix([
          _drum(k, drums.kick(), 1.1),
          db(_tear(k, 0.12, 600), -2),
          db(ring(k.d(0.2), barModes(k.f(290), k.d(0.16), count: 4)), -4),
        ]),
      ),
    ]),
  },
  'cartoon': {
    'sword_hit': (k) => mix([
      poly(
        k,
        _zip,
        const [(31, 0, 0.02), (7, 0.02, 0.07)],
        tail: 0.12,
        y: 0.85,
      ),
      at(k.d(0.085), db(thump(k.f(420), t60: k.d(0.04), drop: 3), -3)),
    ]),
    'blunt_hit': (k) => poly(
      k,
      _bonk,
      const [(14, 0, 0.015), (-5, 0.015, 0.12)],
      tail: 0.2,
      y: 0.5,
    ),
    'guard': (k) => poly(
      k,
      _bonk.copyWith(vibratoCents: 140, vibratoRate: 9, release: 0.3),
      const [(2, 0, 0.03), (9, 0.03, 0.05), (4, 0.08, 0.2)],
      tail: 0.35,
      y: 0.6,
    ),
    'parry': (k) => mix([
      poly(k, _zip, const [(12, 0, 0.02), (36, 0.02, 0.1)], tail: 0.15, y: 0.9),
      at(k.d(0.1), db(glass(k.f(2637), k.r, t60: k.d(0.25)), -8)),
    ]),
    'footstep': (k) {
      final up = k.by(const [5.0, 9.0, 3.0, 12.0]);
      return db(
        poly(
          k,
          _bonk.copyWith(vibratoCents: 0, release: 0.04, glideMs: 40),
          [(k.r.range(7, 10), 0, 0.012), (k.r.range(7, 10) + up, 0.012, 0.04)],
          tail: 0.08,
          y: 0.45,
        ),
        0,
      );
    },
    'door': (k) => mix([
      poly(
        k,
        _zip.copyWith(
          glideMs: 380,
          resonance: 0.7,
          vibratoCents: 35,
          vibratoRate: 17,
        ),
        const [(5, 0, 0.05), (20, 0.05, 0.4)],
        tail: 0.1,
        y: 0.4,
      ),
      at(k.d(0.5), thump(k.f(300), t60: k.d(0.05), drop: 3)),
    ]),
    'chest': (k) => mix([
      thump(k.f(360), t60: k.d(0.05), drop: 3),
      at(
        k.d(0.07),
        poly(
          k,
          _bonk.copyWith(vibratoCents: 0, glideMs: 0),
          const [
            (7, 0, 0.06),
            (11, 0.07, 0.06),
            (14, 0.14, 0.06),
            (19, 0.21, 0.2),
          ],
          tail: 0.25,
          y: 0.75,
        ),
      ),
    ]),
  },
  'adlib': {
    'sword_hit': (k) => mix([
      db(_fmLine(k, 'sd', const [(0, 0, 0.09)], rhythm: true, to: 0), 0),
      db(
        lp(
          _fmLine(k, 'cym', const [(0, 0, 0.09)], rhythm: true, to: 0),
          k.f(7000),
        ),
        -12,
      ),
      db(
        _fmLine(k, 'bell', const [(9, 0, 0.03), (4, 0.03, 0.09)], to: 0.1),
        -2,
      ),
    ]),
    'blunt_hit': (k) => mix([
      _fmLine(k, 'tom', const [(0, 0, 0.14)], rhythm: true, bend: -7, to: 0.1),
      _fmLine(k, 'bd', const [(0, 0, 0.12)], rhythm: true),
    ]),
    'guard': (k) => mix([
      _fmLine(
        k,
        'brass',
        const [(-10, 0, 0.16), (-4, 0, 0.16)],
        to: 0,
        bend: -1,
      ),
      db(_fmLine(k, 'sd', const [(0, 0, 0.07)], rhythm: true, to: 0), -3),
    ]),
    'parry': (k) => mix([
      _fmLine(k, 'bell', const [(0, 0, 0.3), (5.5, 0.012, 0.3)], to: 0),
      db(_fmLine(k, 'hh', const [(0, 0, 0.04)], rhythm: true, to: 0), -14),
    ]),
    'footstep': (k) => mix([
      _fmLine(k, 'hh', [(k.r.range(0, 5), 0, 0.03)], rhythm: true, to: 0),
      at(
        k.d(k.r.range(0.025, 0.04)),
        _fmLine(k, 'tom', [(k.r.range(-9, -5), 0, 0.06)], rhythm: true, to: 0),
      ),
    ]),
    'door': (k) => mix([
      _fmLine(k, 'organ', const [(-20, 0, 0.42)], bend: 5, to: 0.8),
      db(
        _fmLine(k, 'brass', const [(-13.6, 0.04, 0.38)], bend: 5.4, to: 0.6),
        -3,
      ),
      at(
        k.d(0.44),
        mix([
          _fmLine(k, 'bd', const [(0, 0, 0.12)], rhythm: true),
          db(_fmLine(k, 'cym', const [(0, 0, 0.1)], rhythm: true, to: 0), -6),
        ]),
      ),
    ]),
    'chest': (k) => mix([
      _fmLine(k, 'tom', const [(-4, 0, 0.07)], rhythm: true, to: 0),
      at(
        k.d(0.1),
        _fmLine(k, 'bell', const [
          (7, 0, 0.07),
          (14, 0.07, 0.07),
          (19, 0.14, 0.3),
        ], to: 0.1),
      ),
    ]),
  },
  'mouth': {
    'sword_hit': (k) => hp(_say(k, 'shick', hz: 180, rate: 1.7), k.f(500)),
    'blunt_hit': (k) => _say(k, 'boof', hz: 70, rate: 1.5),
    'guard': (k) => _say(k, 'dunk', hz: 95, rate: 1.6),
    'parry': (k) =>
        _say(k, 'ting', hz: 330, rate: 1.5, chip: chips.SpeechChip.sp0256),
    'footstep': (k) => take(
      // A whisper has no pitch, so the whole sound is sped up instead.
      speed(
        _say(
          k,
          k.by(const ['tup', 'tep', 'dup', 'tap']),
          rate: 2,
          whisper: true,
        ),
        k.f(k.r.range(0.94, 1.06)),
      ),
      k.d(0.14),
    ),
    'door': (k) => hp(_say(k, 'eeerk chuck', hz: 150, rate: 0.9), k.f(250)),
    'chest': (k) => _say(k, 'ka chunk', hz: 85, rate: 1.4),
  },
};

Sfx _full(String name) => [
  ...battleSounds,
  ...worldSounds,
  ...stepSounds,
  ...magicSounds,
  ...creatureSounds,
  ...uiSounds,
].firstWhere((s) => s.name == name);

/// Every design of every event: `<group>_<event>_<design>`.
final List<Sfx> designSounds = [
  for (final e in designEvents.entries)
    for (final d in _designs.entries)
      if (d.value.containsKey(e.key))
        Sfx(
          '${e.value.$1}_${e.key}_${d.key}',
          'Design "${d.key}" of ${_what[e.key]}. ${designAbout[d.key]}',
          mono(d.value[e.key]!),
          variations: e.key == 'footstep' ? 4 : 1,
          maxSeconds: 3,
          fits: _full(e.value.$2).fits,
          tags: {
            'set': d.key,
            'event': e.key,
            if (d.key == 'adlib') 'chip': 'opl2',
            if (d.key == 'mouth') 'chip': 'speech',
          },
        ),
];
