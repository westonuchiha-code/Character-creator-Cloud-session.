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
  'fire': ('magic', 'magic_fire_hit'),
  'ice': ('magic', 'magic_ice_hit'),
  'lightning': ('magic', 'magic_lightning_hit'),
  'water': ('magic', 'magic_water_hit'),
  'wind': ('magic', 'magic_wind_hit'),
  'earth': ('magic', 'magic_earth_hit'),
  'holy': ('magic', 'magic_holy_hit'),
  'dark': ('magic', 'magic_dark_hit'),
  'poison': ('magic', 'magic_poison_hit'),
  'monster_hurt': ('creature', 'creature_pain'),
  'monster_die': ('creature', 'creature_death'),
  'pickup_item': ('ui', 'ui_item_get'),
  'pickup_coin': ('ui', 'ui_coin'),
  'pickup_rare': ('ui', 'ui_item_rare'),
};

const _what = <String, String>{
  'sword_hit': 'a blade hitting',
  'blunt_hit': 'a blunt weapon hitting',
  'guard': 'a blow taken on a shield or guard',
  'parry': 'a blow knocked aside',
  'footstep': 'a footstep',
  'door': 'a door opening',
  'chest': 'a chest opening',
  'fire': 'fire magic landing',
  'ice': 'ice magic landing',
  'lightning': 'lightning magic landing',
  'water': 'water magic landing',
  'wind': 'wind magic landing',
  'earth': 'earth magic landing',
  'holy': 'holy magic landing',
  'dark': 'dark magic landing',
  'poison': 'poison magic landing',
  'monster_hurt': 'a monster hurt',
  'monster_die': 'a monster dying',
  'pickup_item': 'an item picked up',
  'pickup_coin': 'a coin picked up',
  'pickup_rare': 'a rare item picked up',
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
}) => speed(
  _f(
    chips.renderSpeech(
      chips.textToSpeech(text),
      chips.SpeechSettings(
        chip: chip,
        pitch: hz,
        speed: (rate / k.d(1)).clamp(0.5, 2.0),
        contour: chips.Contour.flat,
        whisper: whisper,
      ),
      rate: sampleRate.toDouble(),
    ),
  ),
  // The knobs play the whole sound faster or slower: breathy words have
  // no pitch of their own to move.
  k.f(1),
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
      // Each take is said at a slightly different speed.
      speed(
        _say(
          k,
          k.by(const ['tup', 'tep', 'dup', 'tap']),
          rate: 2,
          whisper: true,
        ),
        k.r.range(0.94, 1.06),
      ),
      k.d(0.14),
    ),
    'door': (k) => hp(_say(k, 'eeerk chuck', hz: 150, rate: 0.9), k.f(250)),
    'chest': (k) => _say(k, 'ka chunk', hz: 85, rate: 1.4),
  },
};

/// Pad for magic in the cartoon design: wide and wobbling.
const _wob = chips.PolySpec(
  osc1: chips.Osc.saw,
  osc2: chips.Osc.saw,
  osc2Mix: 0.5,
  detune: 14,
  sub: 0.2,
  cutoff: 0.5,
  resonance: 0.6,
  attack: 0.004,
  release: 0.15,
  glideMs: 120,
  vibratoCents: 80,
  vibratoRate: 11,
  delayMix: 0,
  reverbMix: 0,
);

Sig _noise(Knobs k, double sec) => white(k.d(sec), k.r);

final Map<String, Map<String, _Make>> _more = {
  'dry': {
    // Crackle only: a match-head flare and spits.
    'fire': (k) => mix([
      decay(bp(_noise(k, 0.16), k.f(1100), q: 0.8), k.d(0.035), attack: 0.004),
      db(
        scatter(
          k.d(0.3),
          26,
          k.r,
          (r, t) => gain(
            tick(r, hz: k.f(r.range(900, 4200)), ms: 1.5),
            r.range(0.3, 1),
          ),
          density: (t) => 1 - t / k.d(0.32),
        ),
        3,
      ),
    ]),
    // Snapped icicles.
    'ice': (k) => mix([
      tick(k.r, hz: k.f(5200), ms: 1.5),
      for (final (t, hz) in const [
        (0.0, 2900.0),
        (0.035, 3700.0),
        (0.06, 2300.0),
        (0.1, 4400.0),
      ])
        at(
          k.d(t),
          ring(k.d(0.05), [
            Mode(k.f(hz), k.d(0.04)),
            Mode(k.f(hz * 2.76), k.d(0.02), 0.5),
          ]),
        ),
    ]),
    // Three hard sparks.
    'lightning': (k) => mix([
      for (final (t, g) in const [
        (0.0, 0.0),
        (0.028, -5.0),
        (0.05, -2.0),
        (0.11, -7.0),
      ])
        at(
          k.d(t),
          db(
            burst(k.r, k.d(0.03), lo: k.f(900), hi: k.f(7000), tau: k.d(0.005)),
            g,
          ),
        ),
    ]),
    // One plop and its drops.
    'water': (k) => mix([
      for (final (t, hz, g) in const [
        (0.0, 420.0, 0.0),
        (0.09, 900.0, -6.0),
        (0.15, 1300.0, -9.0),
        (0.19, 760.0, -8.0),
      ])
        at(
          k.d(t),
          db(
            decay(
              osc(k.d(0.07), (double x) => k.f(hz) * (1 + 9 * x / k.d(1))),
              k.d(0.016),
            ),
            g,
          ),
        ),
      db(
        burst(k.r, k.d(0.06), lo: k.f(900), hi: k.f(5000), tau: k.d(0.012)),
        -9,
      ),
    ]),
    // A cloth-like flick of air.
    'wind': (k) => mix([
      whoosh(
        k.d(0.11),
        k.r,
        from: k.f(700),
        to: k.f(2600),
        q: 1.6,
        peakAt: 0.6,
      ),
      at(
        k.d(0.09),
        db(
          whoosh(
            k.d(0.12),
            k.r,
            from: k.f(2200),
            to: k.f(600),
            q: 1.6,
            peakAt: 0.3,
          ),
          -4,
        ),
      ),
    ]),
    // Stones knocking together.
    'earth': (k) => mix([
      for (final (t, hz, g) in const [
        (0.0, 540.0, 0.0),
        (0.05, 760.0, -5.0),
        (0.085, 430.0, -3.0),
        (0.15, 980.0, -9.0),
      ])
        at(
          k.d(t),
          db(
            mix([
              ring(k.d(0.05), [
                Mode(k.f(hz), k.d(0.035)),
                Mode(k.f(hz * 1.83), k.d(0.025), 0.6),
              ]),
              db(tick(k.r, hz: k.f(hz * 3), ms: 3), -4),
            ]),
            g,
          ),
        ),
    ]),
    // Two small bars, damped by hand.
    'holy': (k) => mix([
      ring(k.d(0.13), barModes(k.f(1320), k.d(0.11), count: 3, bright: 0.4)),
      at(
        k.d(0.07),
        ring(k.d(0.16), barModes(k.f(1760), k.d(0.14), count: 3, bright: 0.4)),
      ),
    ]),
    // A dead, dull knock with a breath sucked in before it.
    'dark': (k) => mix([
      env(bp(_noise(k, 0.12), k.f(520), q: 2.5), [
        0,
        0,
        k.d(0.11),
        0.8,
        k.d(0.12),
        0,
      ]),
      at(
        k.d(0.12),
        mix([
          thump(k.f(210), t60: k.d(0.09), drop: 1.5),
          db(
            ring(k.d(0.08), [
              Mode(k.f(333), k.d(0.07)),
              Mode(k.f(471), k.d(0.06), 0.8),
            ]),
            -5,
          ),
        ]),
      ),
    ]),
    // Small bubbles bursting.
    'poison': (k) => scatter(k.d(0.36), 13, k.r, (r, t) {
      final hz = r.range(330, 900);
      return gain(
        decay(
          osc(k.d(0.04), (double x) => k.f(hz) * (1 + 14 * x / k.d(1))),
          k.d(0.009),
        ),
        r.range(0.4, 1),
      );
    }),
    'monster_hurt': (k) => take(
      formants(
        voiceSource(
          k.d(0.16),
          (double t) => k.f(260 - 500 * t / k.d(1)),
          k.r,
          rough: 0.5,
          breath: 0.4,
        ),
        [(k.f(750), 4, 1), (k.f(1500), 5, 0.7), (k.f(2700), 6, 0.35)],
      )._decay(k.d(0.05), 0.004),
      k.d(0.16),
    ),
    'monster_die': (k) => mix([
      formants(
        voiceSource(
          k.d(0.4),
          (double t) => k.f(210 - 300 * t / k.d(1)),
          k.r,
          rough: 0.7,
          breath: 0.6,
        ),
        [(k.f(600), 4, 1), (k.f(1150), 5, 0.7), (k.f(2400), 6, 0.3)],
      )._decay(k.d(0.12), 0.01),
      at(k.d(0.36), db(thump(k.f(190), t60: k.d(0.08)), -6)),
    ]),
    // Taken off a table and into a pocket.
    'pickup_item': (k) => mix([
      tick(k.r, hz: k.f(1900), ms: 3),
      at(
        k.d(0.05),
        db(whoosh(k.d(0.09), k.r, from: k.f(1200), to: k.f(3400), q: 1), -5),
      ),
      at(k.d(0.15), db(ring(k.d(0.05), [Mode(k.f(620), k.d(0.04))]), -2)),
    ]),
    'pickup_coin': (k) => mix([
      coin(k.f(3300), k.r, t60: k.d(0.1)),
      at(k.d(0.06), db(coin(k.f(3900), k.r, t60: k.d(0.07)), -5)),
    ]),
    'pickup_rare': (k) => mix([
      tick(k.r, hz: k.f(2400), ms: 2),
      for (final (i, hz) in const [1175.0, 1480.0, 1760.0, 2349.0].indexed)
        at(
          k.d(0.06 + 0.055 * i),
          ring(k.d(0.12), barModes(k.f(hz), k.d(0.1), count: 3, bright: 0.4)),
        ),
    ]),
  },
  'heavy': {
    'fire': (k) => _big(k, 0.4, [
      _drum(k, drums.kick(), 0.95),
      env(
        drive(
          lp(_noise(k, 0.7), (double t) => k.f(2600 - 2600 * t / k.d(1))),
          1.8,
        ),
        [
          0, 0, k.d(0.03), 1, k.d(0.2), 0.5, k.d(0.7), 0, //
        ],
      ),
    ]),
    'ice': (k) => _big(k, 0.4, [
      _drum(k, drums.snare(tone: 1.2, snap: 1.2), 0.8),
      db(
        ring(
          k.d(0.8),
          plateModes(k.f(900), k.f(7500), k.d(0.7), k.r, count: 16, tilt: 0.4),
        ),
        -2,
      ),
      at(k.d(0.05), db(_tear(k, 0.35, 3200), -7)),
    ]),
    'lightning': (k) => _big(k, 0.55, [
      drive(
        burst(k.r, k.d(0.12), lo: k.f(400), hi: k.f(9000), tau: k.d(0.025)),
        3,
      ),
      at(k.d(0.05), _drum(k, drums.kick(), 0.85)),
      at(
        k.d(0.05),
        db(
          decay(
            tremolo(lp(brown(k.d(0.9), k.r), k.f(900)), 17, 0.6),
            k.d(0.25),
          ),
          4,
        ),
      ),
    ]),
    'water': (k) => _big(k, 0.4, [
      db(_drum(k, drums.kick(tone: 0.8), 1.1), -8),
      env(
        bp(_noise(k, 0.8), (double t) => k.f(700 + 1500 * t / k.d(1)), q: 0.7),
        [
          0, 0, k.d(0.06), 1, k.d(0.25), 0.45, k.d(0.8), 0, //
        ],
      ),
    ]),
    'wind': (k) => _big(k, 0.45, [
      env(
        bp(
          _noise(k, 0.8),
          (double t) =>
              k.f(300 + 1700 * (t / k.d(0.8)) * (1 - t / k.d(0.8)) * 4),
          q: 1.4,
        ),
        [
          0, 0, k.d(0.3), 1, k.d(0.8), 0, //
        ],
      ),
      at(k.d(0.26), db(_drum(k, drums.snare(tone: 0.6, snap: 0.6), 0.55), -5)),
    ]),
    'earth': (k) => _big(k, 0.5, [
      _drum(k, drums.kick(tone: 0.7), 0.85),
      at(k.d(0.04), _drum(k, drums.snare(tone: 0.5, snap: 0.3), 0.42)),
      at(
        k.d(0.1),
        db(
          scatter(
            k.d(0.7),
            22,
            k.r,
            (r, t) => gain(
              ring(0.07, [
                Mode(k.f(r.range(250, 900)), 0.06),
                Mode(k.f(r.range(900, 1700)), 0.03, 0.5),
              ]),
              r.range(0.3, 1),
            ),
            density: (t) => 1 - t / k.d(0.75),
          ),
          -3,
        ),
      ),
    ]),
    'holy': (k) => _big(k, 0.6, [
      db(_drum(k, drums.kick(), 1.1), -5),
      ring(k.d(1.1), [
        for (final (i, h) in const [1.0, 2.0, 2.4, 3.0, 4.0, 5.33].indexed)
          Mode(k.f(294) * h, k.d(1.1 - 0.12 * i), 1 / (1 + 0.45 * i)),
      ]),
    ]),
    'dark': (k) => _big(k, 0.6, [
      _drum(k, drums.kick(tone: 0.6), 0.8),
      env(
        drive(
          lp(
            mix([
              osc(
                k.d(0.9),
                (double t) => k.f(140 - 60 * t / k.d(1)),
                wave: Wave.saw,
              ),
              osc(
                k.d(0.9),
                (double t) => k.f(148.5 - 60 * t / k.d(1)),
                wave: Wave.saw,
              ),
            ]),
            (double t) => k.f(1500 - 1200 * t / k.d(1)),
          ),
          2,
        ),
        [0, 0, k.d(0.02), 0.9, k.d(0.3), 0.5, k.d(0.9), 0],
      ),
    ]),
    'poison': (k) => _big(k, 0.35, [
      db(_drum(k, drums.kick(), 1.0), -2),
      for (var i = 0; i < 6; i++)
        at(
          k.d(0.05 + 0.085 * i),
          db(
            decay(
              drive(
                osc(
                  k.d(0.16),
                  (double t) => k.f(150.0 + 28 * i) * (1 + 5 * t / k.d(1)),
                  wave: Wave.tri,
                ),
                2.5,
              ),
              k.d(0.035),
              attack: 0.006,
            ),
            -1.5 * i,
          ),
        ),
      db(_tear(k, 0.4, 800), -8),
    ]),
    'monster_hurt': (k) => _big(k, 0.35, [
      db(_drum(k, drums.kick(), 1.1), -5),
      env(
        drive(
          formants(
            voiceSource(
              k.d(0.5),
              (double t) => k.f(95 - 60 * t / k.d(1)),
              k.r,
              rough: 0.9,
              breath: 0.5,
            ),
            [(k.f(420), 3, 1), (k.f(980), 4, 0.9), (k.f(2100), 5, 0.4)],
          ),
          2.5,
        ),
        [0, 0, k.d(0.03), 1, k.d(0.2), 0.7, k.d(0.5), 0],
      ),
    ]),
    'monster_die': (k) => _big(k, 0.6, [
      env(
        drive(
          formants(
            voiceSource(
              k.d(1.1),
              (double t) => k.f(88 - 45 * t / k.d(1)),
              k.r,
              rough: 1,
              breath: 0.6,
            ),
            [
              ((double t) => k.f(520 - 220 * t / k.d(1)), 3, 1),
              (k.f(900), 4, 0.8),
              (k.f(1900), 5, 0.4),
            ],
          ),
          2.5,
        ),
        [0, 0, k.d(0.06), 1, k.d(0.6), 0.7, k.d(1.1), 0],
      ),
      at(k.d(1.0), _drum(k, drums.kick(tone: 0.7), 0.9)),
      at(k.d(1.0), db(_tear(k, 0.2, 500), -2)),
    ]),
    'pickup_item': (k) => _big(k, 0.35, [
      db(_drum(k, drums.kick(), 1.4), -4),
      at(
        k.d(0.02),
        ring(k.d(0.4), harmonicModes(k.f(294), k.d(0.35), count: 5)),
      ),
      at(
        k.d(0.12),
        ring(k.d(0.5), harmonicModes(k.f(440), k.d(0.45), count: 5)),
      ),
    ]),
    'pickup_coin': (k) => _big(k, 0.35, [
      db(_drum(k, drums.rim(), 0.8), -4),
      ring(k.d(0.6), [
        Mode(k.f(880), k.d(0.55)),
        Mode(k.f(893), k.d(0.5), 0.8),
        Mode(k.f(1435), k.d(0.4), 0.7),
        Mode(k.f(2170), k.d(0.28), 0.5),
        Mode(k.f(3200), k.d(0.15), 0.3),
      ]),
    ]),
    'pickup_rare': (k) => _big(k, 0.6, [
      _drum(k, drums.kick(), 1.1),
      db(_drum(k, drums.snare(tone: 0.8), 0.7), -7),
      for (final (i, hz) in const [220.0, 330.0, 440.0, 554.0].indexed)
        at(
          k.d(0.1 * i),
          ring(k.d(1.0), harmonicModes(k.f(hz), k.d(0.9), count: 6)),
        ),
    ]),
  },
  'cartoon': {
    'fire': (k) => mix([
      poly(
        k,
        _wob,
        const [(-12, 0, 0.04), (7, 0.04, 0.22)],
        tail: 0.15,
        y: 0.6,
      ),
      db(whoosh(k.d(0.3), k.r, from: k.f(500), to: k.f(2400), peakAt: 0.7), -6),
    ]),
    'ice': (k) => poly(
      k,
      _bonk.copyWith(vibratoCents: 0, glideMs: 0, release: 0.09),
      const [
        (38, 0, 0.03),
        (33, 0.05, 0.03),
        (36, 0.1, 0.03),
        (29, 0.15, 0.03),
        (24, 0.2, 0.08),
      ],
      tail: 0.2,
      y: 0.9,
    ),
    'lightning': (k) => poly(
      k,
      _zip.copyWith(glideMs: 12, resonance: 0.8),
      const [
        (33, 0, 0.03),
        (9, 0.03, 0.03),
        (28, 0.06, 0.03),
        (4, 0.09, 0.03),
        (24, 0.12, 0.03),
        (-3, 0.15, 0.12),
      ],
      tail: 0.1,
      y: 0.95,
    ),
    'water': (k) => poly(
      k,
      _bonk.copyWith(vibratoCents: 0, glideMs: 55, release: 0.05),
      const [
        (-6, 0, 0.02),
        (14, 0.02, 0.05),
        (2, 0.11, 0.02),
        (21, 0.13, 0.05),
        (6, 0.22, 0.02),
        (26, 0.24, 0.05),
      ],
      tail: 0.12,
      y: 0.4,
    ),
    // A slide whistle up and over.
    'wind': (k) => poly(
      k,
      _bonk.copyWith(
        osc2Mix: 0.2,
        sub: 0,
        vibratoCents: 45,
        vibratoRate: 8,
        glideMs: 200,
        release: 0.1,
      ),
      const [(10, 0, 0.05), (31, 0.05, 0.22), (17, 0.27, 0.16)],
      tail: 0.15,
      y: 0.6,
    ),
    'earth': (k) => mix([
      for (final (t, s) in const [(0.0, 5), (0.13, 1), (0.24, -2), (0.33, -4)])
        at(
          k.d(t),
          poly(
            k,
            _bonk.copyWith(vibratoCents: 0, glideMs: 25),
            [(s + 12, 0, 0.012), (s, 0.012, 0.05)],
            tail: 0.1,
            y: 0.35,
          ),
        ),
    ]),
    'holy': (k) => poly(
      k,
      _wob.copyWith(glideMs: 0, vibratoCents: 20, resonance: 0.2, release: 0.3),
      const [(3, 0, 0.32), (7, 0.05, 0.27), (10, 0.1, 0.22), (15, 0.15, 0.17)],
      tail: 0.4,
      y: 0.8,
    ),
    'dark': (k) => poly(
      k,
      _wob.copyWith(glideMs: 260, vibratoCents: 150, vibratoRate: 6),
      const [(6, 0, 0.05), (-18, 0.05, 0.45)],
      tail: 0.2,
      y: 0.5,
    ),
    'poison': (k) => poly(
      k,
      _wob.copyWith(
        glideMs: 40,
        vibratoCents: 200,
        vibratoRate: 15,
        resonance: 0.75,
      ),
      const [
        (-7, 0, 0.09),
        (-1, 0.09, 0.08),
        (-9, 0.17, 0.09),
        (-3, 0.26, 0.08),
        (-13, 0.34, 0.12),
      ],
      tail: 0.12,
      y: 0.35,
    ),
    'monster_hurt': (k) => poly(
      k,
      _zip.copyWith(vibratoCents: 120, vibratoRate: 22, glideMs: 60),
      const [(4, 0, 0.03), (16, 0.03, 0.07), (2, 0.1, 0.1)],
      tail: 0.1,
      y: 0.6,
    ),
    // Deflating: down in steps, then a pop.
    'monster_die': (k) => mix([
      poly(
        k,
        _zip.copyWith(vibratoCents: 160, vibratoRate: 14, glideMs: 420),
        const [(19, 0, 0.05), (-14, 0.05, 0.6)],
        tail: 0.08,
        y: 0.55,
      ),
      at(k.d(0.72), thump(k.f(520), t60: k.d(0.05), drop: 3)),
    ]),
    'pickup_item': (k) => poly(
      k,
      _bonk.copyWith(vibratoCents: 0, glideMs: 45, release: 0.08),
      const [(0, 0, 0.03), (12, 0.03, 0.05), (7, 0.1, 0.02), (24, 0.12, 0.08)],
      tail: 0.15,
      y: 0.7,
    ),
    'pickup_coin': (k) => poly(
      k,
      _zip.copyWith(glideMs: 0, resonance: 0.3, release: 0.12),
      const [(26, 0, 0.05), (33, 0.05, 0.05), (38, 0.1, 0.12)],
      tail: 0.2,
      y: 0.7,
    ),
    'pickup_rare': (k) => poly(
      k,
      _zip.copyWith(
        glideMs: 30,
        resonance: 0.35,
        release: 0.2,
        vibratoCents: 25,
      ),
      const [
        (3, 0, 0.07),
        (10, 0.08, 0.07),
        (8, 0.16, 0.07),
        (15, 0.24, 0.07),
        (19, 0.32, 0.07),
        (27, 0.4, 0.3),
      ],
      tail: 0.35,
      y: 0.75,
    ),
  },
  'adlib': {
    'fire': (k) => mix([
      _fmLine(
        k,
        'sd',
        const [(-7, 0, 0.08), (-10, 0.08, 0.1), (-14, 0.18, 0.24)],
        rhythm: true,
        to: 0,
      ),
      db(_fmLine(k, 'brass', const [(-17, 0, 0.4)], bend: 9, to: 0), -4),
    ]),
    'ice': (k) => mix([
      _fmLine(k, 'bell', const [
        (0, 0, 0.05),
        (6, 0.05, 0.05),
        (1, 0.1, 0.05),
        (7, 0.15, 0.3),
      ], to: 0),
      db(
        _fmLine(
          k,
          'hh',
          const [(0, 0, 0.03), (0, 0.1, 0.03)],
          rhythm: true,
          to: 0,
        ),
        -14,
      ),
    ]),
    'lightning': (k) => mix([
      _fmLine(
        k,
        'lead',
        const [
          (24, 0, 0.025),
          (3, 0.025, 0.025),
          (18, 0.05, 0.025),
          (-3, 0.075, 0.025),
          (13, 0.1, 0.18),
        ],
        bend: -14,
        to: 0,
      ),
      db(
        _fmLine(
          k,
          'sd',
          const [(5, 0, 0.05), (5, 0.09, 0.16)],
          rhythm: true,
          to: 0,
        ),
        -2,
      ),
    ]),
    'water': (k) => mix([
      for (final (t, s) in const [
        (0.0, 0),
        (0.07, 5),
        (0.13, 2),
        (0.19, 9),
        (0.26, 7),
      ])
        _fmLine(k, 'tom', [(s, t, 0.09)], rhythm: true, bend: 9, to: 0),
      db(
        _fmLine(
          k,
          'piano',
          const [(12, 0, 0.1), (17, 0.13, 0.1), (21, 0.26, 0.14)],
          bend: 3,
          to: 0,
        ),
        -6,
      ),
    ]),
    'wind': (k) => mix([
      env(
        _fmLine(
          k,
          'organ',
          const [(-5, 0, 0.22), (7, 0.22, 0.24)],
          bend: 12,
          to: 1,
        ),
        [
          0, 0, k.d(0.22), 1, k.d(0.46), 0, //
        ],
      ),
      db(
        env(_fmLine(k, 'sd', const [(0, 0, 0.46)], rhythm: true, to: 1), [
          0,
          0,
          k.d(0.25),
          1,
          k.d(0.46),
          0,
        ]),
        -4,
      ),
    ]),
    'earth': (k) => mix([
      _fmLine(k, 'bd', const [
        (0, 0, 0.14),
        (-3, 0.12, 0.14),
        (-6, 0.25, 0.2),
      ], rhythm: true),
      _fmLine(
        k,
        'tom',
        const [(-3, 0, 0.12), (-7, 0.12, 0.12), (-10, 0.25, 0.22)],
        rhythm: true,
        bend: -4,
        to: 0,
      ),
      db(
        _fmLine(k, 'brass', const [(-19, 0, 0.12), (-24, 0.12, 0.3)], to: 0),
        -2,
      ),
    ]),
    'holy': (k) => mix([
      _fmLine(k, 'organ', const [
        (3, 0, 0.55),
        (7, 0.05, 0.5),
        (10, 0.1, 0.45),
      ], to: 0),
      db(_fmLine(k, 'bell', const [(3, 0, 0.55)], to: 0), -3),
    ]),
    'dark': (k) => mix([
      _fmLine(k, 'organ', const [(-10, 0, 0.6), (-4, 0, 0.6)], bend: -5, to: 0),
      db(_fmLine(k, 'brass', const [(-9.5, 0.05, 0.5)], bend: -6, to: 0), -2),
    ]),
    'poison': (k) => mix([
      _fmLine(
        k,
        'bass',
        const [
          (5, 0, 0.08),
          (11, 0.09, 0.07),
          (4, 0.17, 0.08),
          (10, 0.26, 0.07),
          (1, 0.34, 0.16),
        ],
        bend: 5,
        to: 0,
      ),
      db(
        _fmLine(
          k,
          'lead',
          const [(-6, 0, 0.2), (-7, 0.2, 0.3)],
          bend: -1.5,
          to: 0,
        ),
        -7,
      ),
    ]),
    'monster_hurt': (k) => mix([
      _fmLine(
        k,
        'brass',
        const [(-3, 0, 0.05), (4, 0.05, 0.14)],
        bend: -8,
        to: 0,
      ),
      db(
        _fmLine(
          k,
          'lead',
          const [(-2.4, 0, 0.05), (5.5, 0.05, 0.14)],
          bend: -9,
          to: 0,
        ),
        -3,
      ),
    ]),
    'monster_die': (k) => mix([
      _fmLine(
        k,
        'brass',
        const [(2, 0, 0.16), (-3, 0.16, 0.16), (-9, 0.32, 0.4)],
        bend: -5,
        to: 0.1,
      ),
      db(
        _fmLine(
          k,
          'lead',
          const [(3.5, 0, 0.16), (-1.4, 0.16, 0.16), (-8, 0.32, 0.4)],
          bend: -7,
          to: 0,
        ),
        -4,
      ),
      at(k.d(0.62), _fmLine(k, 'bd', const [(0, 0, 0.16)], rhythm: true)),
    ]),
    'pickup_item': (k) => _fmLine(k, 'piano', const [
      (8, 0, 0.06),
      (15, 0.06, 0.06),
      (20, 0.12, 0.22),
    ], to: 0),
    'pickup_coin': (k) =>
        _fmLine(k, 'bell', const [(-1, 0, 0.05), (4, 0.05, 0.32)], to: 0),
    'pickup_rare': (k) => mix([
      _fmLine(k, 'brass', const [
        (-4, 0, 0.09),
        (-4, 0.1, 0.05),
        (1, 0.16, 0.1),
        (5, 0.27, 0.5),
      ], to: 0),
      _fmLine(k, 'brass', const [
        (-9, 0, 0.09),
        (-9, 0.1, 0.05),
        (-4, 0.16, 0.1),
        (1, 0.27, 0.5),
      ], to: 0),
      db(_fmLine(k, 'cym', const [(0, 0.27, 0.35)], rhythm: true, to: 0), -14),
    ]),
  },
  'mouth': {
    'fire': (k) => _say(k, 'fwoosh', hz: 90, rate: 1.1),
    'ice': (k) => _say(k, 'krish', hz: 260, rate: 1.3),
    'lightning': (k) => _say(k, 'zzzap', hz: 150, rate: 1.4),
    'water': (k) => _say(k, 'sploosh', hz: 130, rate: 1.2),
    'wind': (k) => _say(k, 'whoosh', rate: 0.9, whisper: true),
    'earth': (k) => _say(k, 'badoom', hz: 62, rate: 1.1),
    'holy': (k) => room(
      env(
        take(
          _say(k, 'aaah', hz: 330, rate: 0.5, chip: chips.SpeechChip.sp0256),
          k.d(0.8),
        ),
        [0, 0, k.d(0.15), 1, k.d(0.4), 0.8, k.d(0.8), 0],
      ),
      size: 0.6,
      mix: 0.25,
    ),
    'dark': (k) =>
        _say(k, 'vooom', hz: 75, rate: 0.8, chip: chips.SpeechChip.sp0256),
    'poison': (k) => _say(k, 'blub blub', hz: 105, rate: 1.4),
    'monster_hurt': (k) => _say(k, 'yowch', hz: 200, rate: 1.4),
    'monster_die': (k) => _say(k, 'blaaargh', hz: 85, rate: 0.8),
    'pickup_item': (k) => _say(k, 'yoink', hz: 220, rate: 1.5),
    'pickup_coin': (k) => _say(k, 'ching', hz: 300, rate: 1.5),
    'pickup_rare': (k) => _say(k, 'ooh la la', hz: 240, rate: 1.2),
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
    for (final d in designAbout.keys)
      if ((_designs[d]![e.key] ?? _more[d]![e.key]) case final make?)
        Sfx(
          '${e.value.$1}_${e.key}_$d',
          'Design "$d" of ${_what[e.key]}. ${designAbout[d]}',
          mono(make),
          variations: e.key == 'footstep' ? 4 : 1,
          maxSeconds: 3,
          fits: _full(e.value.$2).fits,
          tags: {
            'set': d,
            'event': e.key,
            if (d == 'adlib') 'chip': 'opl2',
            if (d == 'mouth') 'chip': 'speech',
          },
        ),
];

extension on Sig {
  Sig _decay(double tau, double attack) => decay(this, tau, attack: attack);
}
