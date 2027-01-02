/// A track: its parts, its sections and their order, and the rendering of
/// it to a mixed, levelled, measured stereo file.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:mp3_kit/mp3_kit.dart';

import 'drums.dart';
import 'dsp.dart';
import 'inst.dart';
import 'score.dart';
import 'synth_part.dart';
import 'package:synth_engine/synth_engine.dart' as se;

/// What a part is for; it sets how loud it sits.
enum Role { lead, counter, pad, rhythm, bass, drums, perc, fx }

const _roleDb = {
  Role.lead: -16.0,
  Role.counter: -20.5,
  Role.pad: -24.0,
  Role.rhythm: -23.0,
  Role.bass: -17.5,
  Role.drums: -15.5,
  Role.perc: -25.0,
  Role.fx: -26.0,
};

typedef Fx = void Function(Stereo);

class Part {
  Part(this.name, this.inst, this.role,
      {this.gain = 0,
      this.pan = 0,
      this.rev = 0.2,
      this.echo = 0,
      this.human = 5,
      this.fx = const [],
      this.set = const {},
      this.ring = 10});
  final String name, inst;

  /// For a `synth:` part: controls of its sound changed for this track
  /// (`{'filter.cutoff': 900}`), and how long it may ring on, in seconds.
  final Map<String, Object> set;
  final double ring;
  bool get isSynth => inst.startsWith('synth:');
  final Role role;
  final double gain, pan, rev, echo, human;
  final List<Fx> fx;
}

class Section {
  Section(this.name, this.bars, this.chords, this.parts,
      {this.bpm, this.meter, this.moves = const {}});

  /// For `synth:` parts: what the hands do beside the notes, by part, with
  /// times in beats from the section's start: `'lead': 'bend@6:7=1 bend@8=0
  /// wheel@2:4=1'` (the wheel, the bender, `C4@1=0.8` a finger on a key).
  final Map<String, String> moves;
  final String name;
  final int bars;
  final String chords;
  final Map<String, G> parts;
  final double? bpm, meter;
}

class Track {
  Track(this.id, this.title, this.use,
      {required this.bpm,
      this.meter = 4,
      required this.key,
      this.swing = 0,
      this.swingUnit = 0.5,
      Hall? hall,
      this.echoBeats = 0.75,
      this.echoFeedback = 0.35,
      this.group = '',
      this.transpose = 0,
      this.air = 3,
      this.tail = 3.5,
      this.style = 'classic',
      String? place,
      this.plain})
      : hall = hall ?? Hall(),
        place = place ?? id;
  final String id, title, use, key, group;

  /// Which soundtrack it belongs to: classic, metal, dnb, funk, psych,
  /// hiphop or boombap.
  final String style;

  /// The place or moment it is for, the same word in every soundtrack
  /// (the id of the classic track: `town1_day`).
  final String place;

  /// Its plain name on the listening files ("First Town Day").
  final String? plain;
  final double bpm, meter, swing, swingUnit, echoBeats, echoFeedback, tail;
  final Hall hall;

  /// Treble lift on the whole mix, dB.
  final double air;

  /// Every pitched note moved by so many semitones.
  final int transpose;
  final List<Part> parts = [];
  final Map<String, Section> sections = {};
  List<String> intro = [], loop = [];

  /// A jingle: played once, rings out, no loop.
  bool get once => intro.isNotEmpty && loop.isEmpty;

  void part(String name, String inst, Role role,
      {double gain = 0,
      double pan = 0,
      double rev = 0.2,
      double echo = 0,
      double human = 5,
      List<Fx> fx = const [],
      Map<String, Object> set = const {},
      double ring = 10}) {
    parts.add(Part(name, inst, role,
        gain: gain,
        pan: pan,
        rev: rev,
        echo: echo,
        human: human,
        fx: fx,
        set: set,
        ring: ring));
  }

  /// A section. With [from], a copy of that one with [parts] laid over it.
  void section(String name, Map<String, G> parts,
      {int? bars,
      String? chords,
      String? from,
      double? bpm,
      double? meter,
      Map<String, String> moves = const {}}) {
    if (from != null) {
      final f = sections[from]!;
      sections[name] = Section(name, bars ?? f.bars, chords ?? f.chords,
          {...f.parts, ...parts},
          bpm: bpm ?? f.bpm, meter: meter ?? f.meter, moves: {...f.moves, ...moves});
    } else {
      sections[name] = Section(name, bars!, chords ?? 'C', parts,
          bpm: bpm, meter: meter, moves: moves);
    }
  }

  void form({List<String> intro = const [], List<String> loop = const []}) {
    this.intro = intro;
    this.loop = loop;
  }
}

// ---------------------------------------------------------------------
// Effects for a part
// ---------------------------------------------------------------------

/// An overdriven amplifier and its speaker.
Fx amp({double drive = 8, double tone = 4200}) => (s) {
      for (final ch in [s.l, s.r]) {
        final hp = Biquad.highPass(110);
        final pre = Biquad.peak(900, 5, 0.8);
        final lp1 = Biquad.lowPass(tone, 0.8), lp2 = Biquad.lowPass(tone * 1.2);
        final pres = Biquad.peak(2400, 4, 1.2);
        for (var i = 0; i < ch.length; i++) {
          var x = pre.run(hp.run(ch[i])) * drive * 4;
          x = tanh(x + 0.15 * x * x.abs().clamp(0, 1));
          ch[i] = lp2.run(lp1.run(pres.run(x)));
        }
      }
    };

Fx lowPass(double hz) => (s) {
      Biquad.lowPass(hz).process(s.l);
      Biquad.lowPass(hz).process(s.r);
    };

Fx highPass(double hz) => (s) {
      Biquad.highPass(hz).process(s.l);
      Biquad.highPass(hz).process(s.r);
    };

Fx eq(double hz, double db, [double q = 1]) => (s) {
      Biquad.peak(hz, db, q).process(s.l);
      Biquad.peak(hz, db, q).process(s.r);
    };

/// An old sampler: fewer samples a second and fewer bits.
Fx lofi({double rate = 16000, int bits = 10}) => (s) {
      final step = srd / rate;
      final q = (1 << (bits - 1)).toDouble();
      for (final ch in [s.l, s.r]) {
        var acc = 0.0, held = 0.0;
        final lp = Biquad.lowPass(rate * 0.42);
        for (var i = 0; i < ch.length; i++) {
          acc += 1;
          if (acc >= step) {
            acc -= step;
            held = (ch[i] * q).roundToDouble() / q;
          }
          ch[i] = lp.run(held);
        }
      }
    };

/// Evens out a part's loud and soft (time-invariant, so loops stay exact).
Fx squeeze({double threshold = 0.12, double ratio = 3}) => (s) {
      var env = 0.0;
      final ka = 1 - math.exp(-1 / (0.004 * srd)),
          kr = 1 - math.exp(-1 / (0.15 * srd));
      for (var i = 0; i < s.length; i++) {
        final a = math.max(s.l[i].abs(), s.r[i].abs());
        env += (a - env) * (a > env ? ka : kr);
        if (env > threshold) {
          final g = (threshold + (env - threshold) / ratio) / env;
          s.l[i] *= g;
          s.r[i] *= g;
        }
      }
    };

// ---------------------------------------------------------------------
// Rendering
// ---------------------------------------------------------------------

class _Placed {
  _Placed(this.section, this.start, this.length, this.spb);
  final Section section;
  final int start, length; // samples
  final double spb; // seconds a beat
}

class Rendered {
  Rendered(this.mix, this.info, this.introEnd, this.loopLen, this.extra);
  final Stereo mix;
  final Map<String, Object?> info;
  final int introEnd, loopLen, extra;
}

const double targetLufs = -16.0;

double _warp(Track t, double beat) {
  if (t.swing == 0) return beat;
  final u = t.swingUnit * 2;
  final k = (beat / u).floorToDouble();
  var x = beat / u - k;
  final s = t.swing;
  x = x < 0.5 ? x * (0.5 + s) / 0.5 : 0.5 + s + (x - 0.5) * (0.5 - s) / 0.5;
  return (k + x) * u;
}

/// A part the Modern Synth plays: the intro is one performance and one
/// round of the loop another, laid down again for every round, so each
/// round is the very same sound and the loop has no seam.
bool _playSynth(Track t, Part p, List<_Placed> placed, Stereo stem,
    int introEnd, int loopLen, int passes) {
  final name = p.inst.substring(6);
  final isKit = name.contains('kit');
  final groups = <int, (List<se.PlayedNote>, List<se.Gesture>)>{
    0: ([], []),
    1: ([], []),
  };
  for (var i = 0; i < placed.length; i++) {
    final inIntro = i < t.intro.length;
    if (!inIntro && i >= t.intro.length + t.loop.length) break;
    final pc = placed[i];
    final g = pc.section.parts[p.name];
    if (g == null) continue;
    final base = inIntro ? 0 : introEnd;
    final (notes, moves) = groups[inIntro ? 0 : 1]!;
    final meter = pc.section.meter ?? t.meter;
    final ctx = Ctx(pc.section.bars, meter,
        parseChords(pc.section.chords, pc.section.bars, meter),
        '${t.id}/${pc.section.name}/${p.name}');
    final evs = g.f(ctx)..sort((a, b) => a.beat.compareTo(b.beat));
    final jr = Rng(hashStr('${p.name}/${pc.section.name}/$i'));
    final off = (pc.start - base) / srd;
    for (final e in evs) {
      final jit = jr.bi() * p.human / 1000;
      final vj = 1 + jr.bi() * 0.08;
      if (e.midi < 0 && e.drum == null) continue;
      final b0 = _warp(t, e.beat), b1 = _warp(t, e.beat + e.dur);
      var at = off + b0 * pc.spb + jit + e.strum * 0.012;
      if (at < 0) at = 0;
      final vel = (e.vel * vj).clamp(0.03, 1.0);
      if (e.drum != null) {
        final key = drumKeys[e.drum];
        if (key == null) throw StateError('no drum "${e.drum}" on a synth kit');
        notes.add(se.PlayedNote(key, at, 0.12, vel));
      } else {
        final len = math.max(0.03, (b1 - b0) * pc.spb);
        notes.add(se.PlayedNote(e.midi + t.transpose, at, len, vel));
      }
    }
    final m = pc.section.moves[p.name];
    if (m != null) moves.addAll(movesInBeats(m, pc.spb, off));
  }
  var any = false;
  for (final e in groups.entries) {
    final (notes, moves) = e.value;
    if (notes.isEmpty) continue;
    any = true;
    final a = synthPlay(name, notes,
        set: p.set,
        moves: moves,
        bpm: t.bpm,
        tail: p.ring,
        seed: 1 + hashStr('${t.id}/${p.name}/${e.key}') % 9973);
    final pl = math.cos((p.pan + 1) * math.pi / 4) * math.sqrt2,
        pr = math.sin((p.pan + 1) * math.pi / 4) * math.sqrt2;
    final starts = e.key == 0
        ? [0]
        : [for (var k = 0; k < math.max(1, passes); k++) introEnd + k * loopLen];
    for (final s in starts) {
      for (var i = 0; i < a.length && s + i < stem.length; i++) {
        stem.l[s + i] += a.l[i] * pl;
        stem.r[s + i] += a.r[i] * pr;
      }
    }
  }
  // isKit is kept for kits that want no panning of their own.
  if (isKit) {}
  return any;
}

const styleNames = {
  'classic': 'Classic',
  'metal': 'Heavy Metal',
  'dnb': 'Drum and Bass',
  'funk': 'Funk',
  'psych': 'Psychedelic Rock',
  'hiphop': 'Hip Hop',
  'boombap': 'Boom Bap',
};

/// Plain names of the places, the same in every soundtrack.
const plainNames = {
  'town1_day': 'First Town Day',
  'town1_night': 'First Town Night',
  'road1_day': 'First Road Day',
  'road1_night': 'First Road Night',
  'battle_warden': 'Trainer Fight',
  'battle_wild_day': 'Wild Fight Day',
  'battle_wild_night': 'Wild Fight Night',
  'battle_rival': 'Rival Fight',
  'battle_leader': 'Gym Leader Fight',
  'title': 'Title',
  'town2_day': 'Second Town Day',
  'town2_night': 'Second Town Night',
  'win_wild': 'Won a Wild Fight',
  'win_warden': 'Won a Trainer Fight',
};

/// What made a track's sound, and where its files go.
class Label {
  Label(Track t) {
    final old = [for (final p in t.parts) if (!p.isSynth) p];
    synth = old.length < t.parts.length;
    madeWith = synth ? 'Modern Synth' : 'old sound';
    details = !synth
        ? 'Every instrument is the soundtrack tool\'s own first code (tool/monster_music/lib/inst.dart and drums.dart), not the Modern Synth.'
        : old.isEmpty
            ? 'Every instrument is a Modern Synth sound file.'
            : 'Modern Synth sound files, except these parts from the older code: ${old.map((p) => '${p.name} (${p.inst})').join(', ')}.';
    folder = t.style == 'classic' && !synth ? 'classic_old_sound' : t.style;
    final sn = styleNames[t.style] ?? t.style;
    var plain = t.plain ?? plainNames[t.place];
    if (plain == null) {
      final u = t.use.replaceAll(RegExp(r'[/\\:*?"<>|]'), ' ');
      plain = u.isEmpty ? t.title : u[0].toUpperCase() + u.substring(1);
    }
    name = t.style == 'classic' ? '$plain ($madeWith)' : '$plain, $sn ($madeWith)';
    listen = 'listen/$sn ($madeWith)/$name.mp3';
  }
  late final bool synth;
  late final String madeWith, details, folder, name, listen;
}

Rendered render(Track t, {void Function(String)? log}) {
  usedSounds.clear();
  final cache = <String, Float32List>{};
  // The order of play: the intro, then the loop three times (the file
  // uses the first pass and a little of the second; the listening copy two).
  final passes = t.once ? 0 : 3;
  final order = <Section>[
    for (final s in t.intro) t.sections[s]!,
    for (var p = 0; p < passes; p++)
      for (final s in t.loop) t.sections[s]!,
  ];
  final placed = <_Placed>[];
  var at = 0;
  var introEnd = 0, loopLen = 0;
  for (var i = 0; i < order.length; i++) {
    final s = order[i];
    final bpm = s.bpm ?? t.bpm, meter = s.meter ?? t.meter;
    final len = (s.bars * meter * 60 / bpm * srd).round();
    placed.add(_Placed(s, at, len, 60 / bpm));
    at += len;
    if (i == t.intro.length - 1) introEnd = at;
    if (!t.once && i == t.intro.length + t.loop.length - 1) {
      loopLen = at - introEnd;
    }
  }
  if (t.intro.isEmpty) introEnd = 0;
  final total = at + (t.tail * srd).round();
  final warnings = <String>[];

  final stems = <String, Stereo>{};
  final lint = <String>[];
  for (final p in t.parts) {
    final stem = Stereo(total);
    if (p.isSynth) {
      if (!_playSynth(t, p, placed, stem, introEnd, loopLen, passes)) {
        warnings.add('part ${p.name} never plays');
        continue;
      }
      for (final f in p.fx) {
        f(stem);
      }
      final rms = activeRms(stem);
      if (rms > 0) stem.gain(dbToLin(_roleDb[p.role]! + p.gain) / rms);
      stems[p.name] = stem;
      continue;
    }
    final isKit = p.inst.startsWith('kit:');
    final pieces = isKit ? kit(p.inst.substring(4)) : null;
    final inst = isKit ? null : band[p.inst];
    if (!isKit && inst == null) throw StateError('no instrument ${p.inst}');
    final pl = math.cos((p.pan + 1) * math.pi / 4),
        pr = math.sin((p.pan + 1) * math.pi / 4);
    var any = false;
    for (final pc in placed) {
      final g = pc.section.parts[p.name];
      if (g == null) continue;
      final meter = pc.section.meter ?? t.meter;
      final ctx = Ctx(
          pc.section.bars,
          meter,
          parseChords(pc.section.chords, pc.section.bars, meter),
          '${t.id}/${pc.section.name}/${p.name}');
      final evs = g.f(ctx)..sort((a, b) => a.beat.compareTo(b.beat));
      final jr = Rng(hashStr('${p.name}/${pc.section.name}'));
      double warp(double beat) {
        if (t.swing == 0) return beat;
        final u = t.swingUnit * 2;
        final k = (beat / u).floorToDouble();
        var x = beat / u - k;
        final s = t.swing;
        x = x < 0.5 ? x * (0.5 + s) / 0.5 : 0.5 + s + (x - 0.5) * (0.5 - s) / 0.5;
        return (k + x) * u;
      }

      for (var ei = 0; ei < evs.length; ei++) {
        final e = evs[ei];
        final jit = jr.bi() * p.human / 1000;
        final vj = 1 + jr.bi() * 0.06;
        if (e.midi < 0 && e.drum == null) continue;
        any = true;
        final b0 = warp(e.beat), b1 = warp(e.beat + e.dur);
        var start = pc.start + ((b0 * pc.spb + jit) * srd).round();
        if (start < 0) start = 0;
        final vel = (e.vel * vj).clamp(0.04, 1.0);
        final vq = (vel * 20).round() / 20;
        if (isKit) {
          final piece = pieces![e.drum];
          if (piece == null) throw StateError('no drum "${e.drum}"');
          final key = 'd|${e.drum}|$vq';
          final buf = cache[key] ??= piece.fn(vq, hashStr(key));
          var n = buf.length;
          // A closed hat stops the open one.
          if (e.drum == 'H') {
            for (var k = ei + 1; k < evs.length; k++) {
              if (evs[k].drum == 'h' || evs[k].drum == 'H') {
                final stop =
                    ((warp(evs[k].beat) - b0) * pc.spb * srd).round() + 300;
                if (stop < n) n = math.max(600, stop);
                break;
              }
            }
          }
          final gl = math.cos((piece.pan + 1) * math.pi / 4) * piece.level,
              gr = math.sin((piece.pan + 1) * math.pi / 4) * piece.level;
          final fade = math.min(500, n);
          for (var i = 0; i < n && start + i < total; i++) {
            var v = buf[i];
            if (i >= n - fade && n < buf.length) v *= (n - i) / fade;
            stem.l[start + i] += v * gl;
            stem.r[start + i] += v * gr;
          }
          continue;
        }
        if (inst!.strum > 0) start += (e.strum * inst.strum * srd).round();
        final durS = (b1 - b0) * pc.spb;
        final dq = (durS * srd / 128).round() * 128 / srd;
        final midi = e.midi + t.transpose;
        final key = '$midi|$dq|$vq';
        final bl = cache['$key|L|${p.inst}'] ??=
            inst.fn(midi.toDouble(), dq, vq, hashStr('$key|L|${p.inst}'));
        final br = inst.wide
            ? (cache['$key|R|${p.inst}'] ??= inst.fn(
                midi.toDouble(), dq, vq, hashStr('$key|R|${p.inst}')))
            : bl;
        final n = math.min(bl.length, br.length);
        for (var i = 0; i < n && start + i < total; i++) {
          stem.l[start + i] += bl[i] * pl;
          stem.r[start + i] += br[i] * pr;
        }
        // A long tune note that is no part of its chord is worth a look.
        if ((p.role == Role.lead || p.role == Role.counter) && e.dur >= 1.45) {
          final ch = ctx.at(e.beat + 0.01).chord;
          final rel = ((e.midi - ch.root) % 12 + 12) % 12;
          final ok = ch.pcs.contains(e.midi % 12) || rel == 2 || rel == 9 || rel == 5 || rel == 7;
          if (!ok) {
            lint.add(
                '${pc.section.name}/${p.name} beat ${e.beat.toStringAsFixed(2)}: ${noteName(e.midi)} on ${ch.name}');
          }
        }
      }
    }
    if (!any) {
      warnings.add('part ${p.name} never plays');
      continue;
    }
    for (final f in p.fx) {
      f(stem);
    }
    final rms = activeRms(stem);
    if (rms > 0) {
      stem.gain(dbToLin(_roleDb[p.role]! + p.gain) / rms);
    }
    stems[p.name] = stem;
  }

  // Mix.
  final mix = Stereo(total);
  final revBus = Stereo(total), echoBus = Stereo(total);
  var anyEcho = false;
  for (final p in t.parts) {
    final s = stems[p.name];
    if (s == null) continue;
    mix.add(s);
    if (p.rev > 0) revBus.add(s, p.rev);
    if (p.echo > 0) {
      echoBus.add(s, p.echo);
      anyEcho = true;
    }
  }
  if (anyEcho) {
    final e = echo(echoBus, t.echoBeats * 60 / t.bpm, feedback: t.echoFeedback);
    mix.add(e);
    revBus.add(e, 0.3);
  }
  mix.add(t.hall.process(revBus));
  final hpL = Biquad.highPass(28), hpR = Biquad.highPass(28);
  hpL.process(mix.l);
  hpR.process(mix.r);
  // A little air on top, as a mastering desk would add.
  Biquad.highShelf(4500, t.air).process(mix.l);
  Biquad.highShelf(4500, t.air).process(mix.r);
  // Tonal balance, as mastering would: a track that comes out boomy has
  // its lows eased, a dull one gets more top (and a shrill one less).
  final pre = bandShares(mix, 0, at);
  var lowDb = 0.0, highDb = 0.0;
  if (pre[0] > 0.33) {
    lowDb = (10 * math.log(0.30 / pre[0]) / math.ln10).clamp(-5.0, 0.0);
  }
  final top = pre[3] + pre[4];
  if (top < 0.06) {
    highDb = (0.65 * 10 * math.log(0.06 / top) / math.ln10).clamp(0.0, 5.5);
  } else if (top > 0.25) {
    highDb = (10 * math.log(0.22 / top) / math.ln10).clamp(-5.0, 0.0);
  }
  if (lowDb != 0) {
    Biquad.lowShelf(130, lowDb).process(mix.l);
    Biquad.lowShelf(130, lowDb).process(mix.r);
  }
  if (highDb != 0) {
    Biquad.highShelf(2800, highDb).process(mix.l);
    Biquad.highShelf(2800, highDb).process(mix.r);
  }

  // Level: the same loudness for every track, nothing over the ceiling.
  final measureTo = t.once ? total : introEnd + 2 * loopLen;
  var before = loudness(mix, 0, measureTo);
  // A short jingle is judged by its loud part, a little under the music.
  final want = targetLufs;
  mix.gain(dbToLin(want - before));
  limit(mix);
  final mid = loudness(mix, 0, measureTo);
  if ((mid - want).abs() > 0.3) {
    mix.gain(dbToLin(want - mid));
    limit(mix);
  }
  final finalGainDb = want - before;
  for (final s in stems.values) {
    s.gain(dbToLin(finalGainDb));
  }

  // Measure.
  // The file runs a little into the second pass, far enough that what
  // still rings from before the loop has died away: then the jump back
  // lands on the very same sound.
  double seamAt(int extra) {
    final a = introEnd + extra, b = introEnd + loopLen + extra;
    final w = math.min(22050, loopLen);
    var diff = 0.0, sig = 0.0;
    for (var i = 0; i < w; i++) {
      final dl = mix.l[a + i] - mix.l[b + i], dr = mix.r[a + i] - mix.r[b + i];
      diff += dl * dl + dr * dr;
      sig += mix.l[b + i] * mix.l[b + i] + mix.r[b + i] * mix.r[b + i];
    }
    return 10 * math.log((diff + 1e-20) / (sig + 1e-20)) / math.ln10;
  }

  var extra = 0;
  double? seamDb;
  if (!t.once) {
    for (final seconds in [3.0, 5.0, 8.0, 12.0, 20.0]) {
      extra = math.min(loopLen, (seconds * srd).round());
      seamDb = seamAt(extra);
      if (seamDb <= -60 || extra == loopLen) break;
    }
  }
  final fileEnd = t.once ? total : introEnd + loopLen + extra;
  final lufs = loudness(mix, 0, measureTo);
  var peak = 0.0;
  var clipped = 0;
  for (var i = 0; i < fileEnd; i++) {
    final a = math.max(mix.l[i].abs(), mix.r[i].abs());
    if (a > peak) peak = a;
    if (a >= 0.999) clipped++;
  }
  // The longest quiet stretch inside the music.
  var quiet = 0, longestQuiet = 0;
  final qEnd = t.once ? at : fileEnd;
  for (var o = 0; o + 4410 <= qEnd; o += 4410) {
    var s = 0.0;
    for (var i = o; i < o + 4410; i++) {
      s += mix.l[i] * mix.l[i] + mix.r[i] * mix.r[i];
    }
    if (math.sqrt(s / 8820) < 0.002) {
      quiet++;
      if (quiet > longestQuiet) longestQuiet = quiet;
    } else {
      quiet = 0;
    }
  }
  final shares = bandShares(mix, 0, measureTo);
  // How well the tune stands out of the rest, 700 Hz to 5 kHz.
  final leadOver = <String, double>{};
  for (final p in t.parts) {
    if (p.role != Role.lead || stems[p.name] == null) continue;
    final lead = stems[p.name]!;
    final rest = Stereo(total);
    for (final q in t.parts) {
      if (q.name != p.name && stems[q.name] != null) rest.add(stems[q.name]!);
    }
    final lp = bandPowerBlocks(lead, 700, 5000),
        rp = bandPowerBlocks(rest, 700, 5000);
    final mx = lp.fold<double>(0, math.max);
    final ratios = <double>[
      for (var i = 0; i < lp.length; i++)
        if (lp[i] > mx * 0.03) 10 * math.log((lp[i] + 1e-12) / (rp[i] + 1e-12)) / math.ln10
    ]..sort();
    if (ratios.isNotEmpty) {
      leadOver[p.name] = ratios[ratios.length ~/ 4]; // the lower quarter
    }
  }
  if (clipped > 0) warnings.add('$clipped samples at full scale');
  if (longestQuiet > 12) {
    warnings.add('a quiet stretch of ${longestQuiet / 10} s');
  }
  if (seamDb != null && seamDb > -40) {
    warnings.add('loop seam differs by ${seamDb.toStringAsFixed(1)} dB');
  }
  if (shares[0] > 0.45) warnings.add('bass heavy');
  if (shares[3] + shares[4] < 0.012) warnings.add('dull: little treble');
  if (shares[4] > 0.12 || shares[3] + shares[4] > 0.5) {
    warnings.add('harsh: a lot of treble');
  }
  for (final e in leadOver.entries) {
    if (e.value < -9) {
      warnings.add(
          'the tune (${e.key}) sits ${(-e.value).toStringAsFixed(1)} dB under the rest');
    }
  }
  double r1(double v) => (v * 10).round() / 10;
  final label = Label(t);
  final info = <String, Object?>{
    'id': t.id,
    'title': t.title,
    'use': t.use,
    'group': t.group,
    'style': t.style,
    'place': t.place,
    'madeWith': label.madeWith,
    'madeWithDetails': label.details,
    'sounds': [for (final s in usedSounds.toList()..sort()) 'sounds/$s.synth.json'],
    'file': '${label.folder}/${t.id}.wav',
    'listen': label.listen,
    'listenName': label.name,
    'seconds': r1(fileEnd / srd),
    'samples': fileEnd,
    'sampleRate': sr,
    'bpm': t.bpm,
    'beatsPerBar': t.meter,
    'key': t.key,
    'loops': !t.once,
    'introEndSample': t.once ? null : introEnd,
    'loopStartSample': t.once ? null : introEnd + extra,
    'loopEndSample': t.once ? null : introEnd + loopLen + extra,
    'loopLengthSamples': t.once ? null : loopLen,
    'measured': {
      'loudnessLufs': r1(lufs),
      'peakDb': r1(linToDb(peak)),
      'clippedSamples': clipped,
      'longestQuietSeconds': longestQuiet / 10,
      'loopSeamDb': seamDb == null ? null : r1(seamDb),
      'powerShares': {
        'under120': r1(shares[0] * 100),
        'to500': r1(shares[1] * 100),
        'to2k': r1(shares[2] * 100),
        'to6k': r1(shares[3] * 100),
        'over6k': r1(shares[4] * 100),
      },
      'tuneOverRestDb': {for (final e in leadOver.entries) e.key: r1(e.value)},
    },
    'masterEq': {'lowShelfDb': r1(lowDb), 'highShelfDb': r1(highDb), 'airDb': t.air},
    'warnings': warnings,
    'notesToCheck': lint.toSet().take(12).toList(),
  };
  return Rendered(mix, info, introEnd, loopLen, extra);
}

/// Renders a track and writes its WAV (the game's file), MP3 (to listen
/// to) and a JSON of what was measured into [dir].
Map<String, Object?> renderToFiles(Track t, String dir, {bool mp3 = true}) {
  final r = render(t);
  final fileEnd = r.info['samples'] as int;
  final wav = File('$dir/${r.info['file']}');
  wav.parent.createSync(recursive: true);
  wav.writeAsBytesSync(wavBytes(r.mix, 0, fileEnd));
  if (mp3) {
    // To listen to: the intro and the loop twice, then a fade.
    Stereo m;
    int n;
    if (t.once) {
      m = r.mix;
      n = fileEnd;
    } else {
      final fade = (5 * srd).round();
      n = math.min(r.mix.length, r.introEnd + 2 * r.loopLen + fade);
      // Short loops: still at least about fifty seconds.
      m = Stereo(n);
      for (var i = 0; i < n; i++) {
        var g = 1.0;
        final left = n - i;
        if (left < fade) g = left / fade;
        m.l[i] = r.mix.l[i] * g * g;
        m.r[i] = r.mix.r[i] * g * g;
      }
    }
    final bytes = encodeMp3(toPcm(m, 0, n),
        kbps: 192,
        tags: Mp3Tags(
            title: '${r.info['listenName']}',
            artist: 'Monster demo soundtrack',
            album: '${(r.info['listen'] as String).split('/')[1]}'));
    final f = File('$dir/${r.info['listen']}');
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(bytes);
  }
  File('$dir/${(r.info['file'] as String).replaceAll('.wav', '.json')}')
      .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(r.info));
  return r.info;
}
