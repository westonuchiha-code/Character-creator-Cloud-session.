/// Title screen, the bedroom, the first town at night, houses, the lab,
/// choosing a partner.
library;

import '../dsp.dart';
import '../score.dart';
import '../track.dart';
import 'first.dart';

Track title() {
  final t = Track('title', 'Fog Over Ashgrove', 'title screen',
      bpm: 84, key: 'D minor', group: 'story', hall: Hall(seconds: 2.8, damp: 4500));
  t.part('box', 'musicBox', Role.lead, pan: 0.15, rev: 0.5, echo: 0.2);
  t.part('horn', 'horn', Role.lead, pan: -0.1, rev: 0.4, gain: 5);
  t.part('violins', 'strings', Role.lead, rev: 0.4, gain: 1);
  t.part('choir', 'choir', Role.pad, rev: 0.5);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.4);
  t.part('trem', 'stringsTrem', Role.pad, rev: 0.4, gain: -2);
  t.part('harp', 'harp', Role.rhythm, pan: 0.3, rev: 0.35, gain: 1);
  t.part('cello', 'cello', Role.bass, rev: 0.25, gain: -2);
  t.part('low', 'upright', Role.bass, rev: 0.1, gain: 0);
  t.part('bell', 'bell', Role.perc, pan: -0.2, rev: 0.5, gain: 5);
  t.part('timp', 'timpani', Role.perc, rev: 0.35, gain: 5);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.3, gain: -7);

  t.section('intro', bars: 4, chords: 'Dm | Dm | Dm | A', {
    'box': n('a5e bb5e a5e g#5e a5h | f5e g5e f5e e5e f5h | a5e bb5e a5e g#5e a5q d6q | c#6w |'),
    'trem': chords(center: 50, voices: 3).swell(0.3, 1),
    'bell': n('d3w | rw | d3w | rw |'),
    'drums': drums({'u': '................|................|................|x...............'}),
  });
  t.section('A', bars: 8, chords: 'Dm | Bb | C | Dm | Dm | Bbmaj7 | Gm | A', {
    'horn': n('a4q. d5e c5q d5q | f5h d5h | e5q. g5e f5q e5q | d5h. a4q | a4q. d5e c5q d5q | f5q. g5e a5h | bb5q. a5e g5q d5q | e5h c#5h |'),
    'harp': arp('01213121', center: 57),
    'pad': chords(center: 62, voices: 3, vel: 0.6),
    'cello': bass('1---5---', low: 36),
    'low': bass('1-------'),
    'timp': n('d2q rh. | rw | rw | rw | d2q rh. | rw | rw | a2e a2e a2e a2e a2s a2s a2s a2s a2q |').v(0.8),
    'drums': drums({'g': 'x...............|................'}, vel: 0.7) +
        drums({'u': '................'}, last: {'u': 'x...............'}),
  });
  t.section('B', bars: 8, chords: 'F | C/E | Dm | Bbmaj7 | Gm | Dm/A | A7sus4 | A7', {
    'violins': n('c5q. f5e e5q f5q | g5h e5q c5q | f5q. a5e g5q f5q | d5h. f5q | bb5q. a5e g5q d5q | f5h a5h | g5q. a5e g5q e5q | e5h. c#5q |').dbl(12, 0.65),
    'horn': n('rw | rh. g4q | a4w | rh bb4h | d5w | rh d5h | e5w | rw |', vel: 0.65),
    'choir': chords(center: 60, voices: 3, vel: 0.75),
    'harp': arp('0123432101234321', center: 57),
    'pad': chords(center: 65, voices: 3, vel: 0.6),
    'cello': bass('1---5-1-', low: 36),
    'low': bass('1-------'),
    'timp': n('f2q rh. | rw | d2q rh. | rw | g2q rh. | rw | a2q rh. | a2e a2e a2e a2e a2q a2q! |'),
    'drums': drums({'g': 'X...............|................', 'c': 'x...............|................|................|................'}),
  });
  t.section('C', bars: 8, chords: 'Dm | Bb | Gm | A', {
    'box': n('a5q. d6e c6q d6q | f6h d6h | bb5q. a5e g5q bb5q | a5h c#6h | a5q. d6e c6q d6q | f6h d6h | bb5q. a5e g5q e5q | a5w |'),
    'horn': n('rw | rw | rw | rw | d4w | f4w | g4w | e4h a4h |', vel: 0.6),
    'trem': chords(center: 57, voices: 3, vel: 0.55),
    'harp': arp('0.1.2.1.', center: 57, vel: 0.55),
    'low': bass('1-------'),
    'bell': n('d3w | rw | rw | rw |'),
  });
  t.form(intro: ['intro'], loop: ['A', 'B', 'C']);
  return t;
}

Track bedroom() {
  final t = Track('opening_bedroom', 'A Room of Your Own', 'the opening, your bedroom',
      bpm: 84, meter: 3, key: 'G major', group: 'story', hall: Hall(seconds: 1.7));
  t.part('box', 'musicBox', Role.lead, pan: 0.1, rev: 0.4);
  t.part('clar', 'clarinet', Role.counter, pan: -0.25, rev: 0.3);
  t.part('keys', 'epiano', Role.rhythm, pan: -0.2, rev: 0.2, gain: 2);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.4, gain: -1);
  t.part('bass', 'upright', Role.bass, rev: 0.08, gain: -2);
  t.part('tick', 'kit:soft', Role.perc, rev: 0.25, gain: 2, human: 1);
  const chA = 'G | Em | C | D | G | Em | Am7 | D7';
  const chB = 'Em | Bm | C | G/B | Am | Em | Cm | D7';
  const tuneA = 'd5q g5e f#5e g5q | b5h g5q | e5q g5e f#5e e5q | d5h. | d5q g5e f#5e g5q | b5h g5q | a5q c6e b5e a5q | f#5h. |';
  const tuneB = 'g5q b5q e6q | d6h b5q | c6q e6e d6e c6q | b5h. | a5q c6q e6q | e6h b5q | eb6q c6q g5q | f#5h a5q |';
  final waltz = chords(center: 62, voices: 3, rhythm: '..x.x.', vel: 0.55, gate: 0.8);
  final clock = drums({'t': 'x.o.o.'});
  t.section('A', bars: 8, chords: chA, {
    'box': n(tuneA),
    'keys': waltz,
    'bass': bass('1-----'),
    'tick': clock,
  });
  t.section('A2', from: 'A', {
    'clar': n('b3h. | g3h. | e3h. | f#3h a3q | b3h. | b3h g3q | a3h. | c4h. |', vel: 0.65).oct(1),
    'pad': chords(center: 67, voices: 3, vel: 0.5),
  });
  t.section('B', bars: 8, chords: chB, {
    'box': n(tuneB),
    'keys': waltz,
    'pad': chords(center: 64, voices: 3, vel: 0.55),
    'bass': bass('1---5-'),
    'tick': clock,
  });
  t.form(loop: ['A', 'A2', 'B', 'A2']);
  return t;
}

Track town1Night() {
  final t = Track('town1_night', 'Ashgrove by Night', 'first town, night',
      bpm: 80, key: 'D major (dark)', group: 'towns', hall: Hall(seconds: 2.4));
  t.part('vibes', 'vibes', Role.lead, pan: 0.1, rev: 0.4, echo: 0.12);
  t.part('ocarina', 'ocarina', Role.lead, pan: -0.1, rev: 0.4);
  t.part('celesta', 'celesta', Role.counter, pan: 0.3, rev: 0.4, gain: -3);
  t.part('keys', 'epiano', Role.pad, pan: -0.25, rev: 0.25, gain: 3);
  t.part('pad', 'glass', Role.pad, rev: 0.5, gain: -1);
  t.part('harp', 'harp', Role.rhythm, pan: 0.35, rev: 0.35);
  t.part('bass', 'upright', Role.bass, rev: 0.08, gain: -1);
  t.part('drums', 'kit:soft', Role.drums, rev: 0.25, gain: -9, human: 3);
  const chA = 'Bm7 | A/C# | G | F#m | Em7 | Gm | D/A | A7sus4';
  const chA2 = 'Bm7 | A/C# | G | F#m | Em7 | Gm | D/A | A7 D';
  const chB = 'Bm | G | D | A | Bm | G | Em7 | A7sus4 A7';
  final slow = drums({'k': 'x...............', 'm': '........x.......', 'a': '....o.......o.o.'});
  t.section('intro', bars: 2, chords: 'Bm7 | A7sus4', {
    'keys': chords(center: 60, voices: 4, vel: 0.55),
    'harp': arp('0.1.2.1.', center: 57, vel: 0.6),
  });
  t.section('A', bars: 8, chords: chA, {
    'vibes': n(townTuneA),
    'keys': chords(center: 60, voices: 4, vel: 0.55),
    'harp': arp('0.1.2.1.', center: 57, vel: 0.6),
    'bass': bass('1-----5-'),
    'drums': slow,
  });
  t.section('A2', bars: 8, chords: chA2, {
    'vibes': n(townTuneA2),
    'keys': chords(center: 60, voices: 4, vel: 0.55),
    'pad': chords(center: 66, voices: 3, vel: 0.5),
    'harp': arp('0.1.2.1.', center: 57, vel: 0.6),
    'bass': bass('1-----5-'),
    'drums': slow,
  });
  t.section('B', bars: 8, chords: chB, {
    'ocarina': n(townTuneB),
    'keys': chords(center: 60, voices: 4, vel: 0.5),
    'pad': chords(center: 64, voices: 3, vel: 0.55),
    'bass': bass('1-------'),
    'celesta': n('rh f#6e d6e b5q | rw | rh f#6e d6e a5q | rw | rh f#6e d6e b5q | rw | rh g6e e6e b5q | rw |', vel: 0.55),
  });
  t.section('A3', bars: 8, chords: chA2, {
    'vibes': n(townTuneA2),
    'ocarina': n('rw | rw | rw | rh. a5q | b5w | bb5w | a5w | g5h f#5h |', vel: 0.6),
    'keys': chords(center: 60, voices: 4, vel: 0.55),
    'pad': chords(center: 66, voices: 3, vel: 0.55),
    'harp': arp('01213121', center: 57, vel: 0.6),
    'bass': bass('1-----5-'),
    'drums': slow,
  });
  t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'A3']);
  return t;
}

Track house() {
  final t = Track('house', 'Kettle On', 'inside houses',
      bpm: 108, key: 'F major', group: 'towns', hall: Hall(seconds: 1.2));
  t.part('clar', 'clarinet', Role.lead, pan: 0.05, rev: 0.25);
  t.part('flute', 'flute', Role.lead, pan: -0.1, rev: 0.25, gain: -2);
  t.part('glock', 'glock', Role.counter, pan: 0.3, rev: 0.3, gain: -4);
  t.part('marimba', 'marimba', Role.rhythm, pan: -0.3, rev: 0.2, gain: 2);
  t.part('pizz', 'pizz', Role.rhythm, pan: 0.3, rev: 0.25, gain: 2);
  t.part('bass', 'upright', Role.bass, rev: 0.05);
  t.part('drums', 'kit:soft', Role.drums, rev: 0.15, gain: -6, human: 3);
  const chA = 'F | Dm7 | Bb | C7 | F | Dm7 | Gm7 | C7';
  const chB = 'Bb | Am7 | Gm7 | C7 | Bb | Bbm | F/C | C7';
  const tuneA = 'c5q. f5e e5q f5q | a5h f5q d5q | d5q. f5e e5q d5q | e5h. c5q | c5q. f5e e5q f5q | a5q. g5e f5h | g5q bb5q a5q g5q | e5h. rq |';
  const tuneB = 'd5q f5q bb5h | c6q a5q e5h | d5q f5q bb5q a5q | g5h. e5q | d5q f5q bb5h | db6q bb5q f5h | a5q. g5e f5q c5q | e5h g5h |';
  final beat = drums({'k': 'x.......x.x.....', 'm': '....x.......x...', 'a': 'x.x.x.x.x.x.x.x.'});
  t.section('A', bars: 8, chords: chA, {
    'clar': n(tuneA),
    'marimba': arp('0.12.1.2', center: 60),
    'pizz': chords(center: 64, voices: 3, rhythm: '..x...x.', vel: 0.6, gate: 0.5),
    'bass': bass('1...5...'),
    'drums': beat,
  });
  t.section('B', bars: 8, chords: chB, {
    'clar': n(tuneB),
    'marimba': arp('01210121', center: 60),
    'pizz': chords(center: 64, voices: 3, rhythm: '..x...x.', vel: 0.6, gate: 0.5),
    'bass': bass('1..15.8.'),
    'drums': beat,
  });
  t.section('A2', from: 'A', {
    'flute': n(tuneA, vel: 0.7).oct(1),
    'glock': n('rw | rh. a6q | rw | rh g6q e6q | rw | rh. f6q | rw | rh e6q c6q |', vel: 0.55),
  });
  t.section('B2', from: 'B', {
    'flute': n('rw | rw | rw | rh. c6q | d6w | db6w | c6w | bb5h g5h |', vel: 0.6),
  });
  t.form(loop: ['A', 'B', 'A2', 'B2']);
  return t;
}

Track lab() {
  final t = Track('lab', 'Specimen Shelf', "the professor's lab",
      bpm: 116, key: 'A dorian', group: 'towns', hall: Hall(seconds: 1.5));
  t.part('lead', 'squareLead', Role.lead, pan: 0.1, rev: 0.25, echo: 0.2, gain: -1);
  t.part('clar', 'clarinet', Role.lead, pan: -0.1, rev: 0.25);
  t.part('vibes', 'vibes', Role.rhythm, pan: -0.3, rev: 0.3, gain: 2);
  t.part('marimba', 'marimba', Role.rhythm, pan: 0.3, rev: 0.25, gain: 1);
  t.part('pad', 'glass', Role.pad, rev: 0.4, gain: -2);
  t.part('bass', 'upright', Role.bass, rev: 0.05);
  t.part('drums', 'kit:hop', Role.drums, rev: 0.12, gain: -5, human: 3);
  const chA = 'Am7 | D9 | Am7 | D9 | Fmaj7 | G6 | Am7 | E7';
  const chB = 'Dm7 | G7 | Cmaj7 | Fmaj7 | Dm7 | G7 | E7sus4 | E7';
  const tuneA = 'e5e rq e5e g5e a5q. | f#5q. e5e d5h | e5e rq e5e g5e a5q. | c6q. b5e a5h | a5q c6q e6q. c6e | d6q b5q g5h | e5e g5e a5e c6e b5q a5q | g#5h. rq |';
  const tuneB = 'f5q a5q d6q. c6e | b5h g5q d5q | e5q g5q c6q. b5e | a5h. e5q | f5q a5q d6q. e6e | f6h d6q b5q | a5q. b5e a5q e5q | g#5h. rq |';
  final ost = arp('0..1..2.0..1..2.', center: 64);
  final beat = drums({'k': 'x.....x...x.....', 'm': '....x.......x...', 'h': 'x.x.x.x.x.x.x.x.', 'w': '.......x......x.'});
  t.section('A', bars: 8, chords: chA, {
    'lead': n(tuneA),
    'vibes': ost,
    'bass': bass('1..1..5.1..1.7a.'),
    'drums': beat,
  });
  t.section('A2', from: 'A', {
    'marimba': arp('..0...1...2...1.', center: 76, vel: 0.6),
    'pad': chords(center: 62, voices: 4, vel: 0.5),
  });
  t.section('B', bars: 8, chords: chB, {
    'clar': n(tuneB),
    'vibes': chords(center: 62, voices: 4, rhythm: 'x..x..x...x..x..', vel: 0.6, gate: 0.7),
    'marimba': arp('0.1.2.1.', center: 72, vel: 0.55),
    'bass': bass('1..1..5.1.3.5.a.'),
    'drums': beat,
  });
  t.form(loop: ['A', 'A2', 'B', 'A2']);
  return t;
}

Track choosePartner() {
  final t = Track('choose_partner', 'Three on the Table', 'choosing your partner',
      bpm: 76, key: 'Bb major', group: 'story', hall: Hall(seconds: 2.4));
  t.part('celesta', 'celesta', Role.lead, pan: 0.15, rev: 0.4);
  t.part('flute', 'flute', Role.lead, pan: -0.1, rev: 0.35);
  t.part('harp', 'harp', Role.rhythm, pan: -0.25, rev: 0.35, gain: 2);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.4);
  t.part('ooh', 'choirOoh', Role.pad, rev: 0.5, gain: -3);
  t.part('cello', 'cello', Role.bass, rev: 0.25, gain: -2);
  t.part('timp', 'timpani', Role.perc, rev: 0.35, gain: 2);
  t.section('A', bars: 8, chords: 'Bb | Gm7 | Eb | F | Bb/D | Eb | Cm7 | Fsus4 F', {
    'celesta': n('f5q. bb5e a5q bb5q | d6h bb5h | g5q. bb5e a5q g5q | f5h. c5q | d5q. f5e bb5q d6q | eb6h bb5h | c6q. d6e eb6q c6q | c6h a5h |'),
    'harp': arp('0123212301232123', center: 58),
    'pad': chords(center: 62, voices: 3, vel: 0.55),
    'cello': bass('1-------', low: 34),
  });
  t.section('B', bars: 8, chords: 'Gm | Eb | Bb/D | F | Gm | Ebm | Bb/F | F7', {
    'flute': n('d6q. c6e bb5q g5q | bb5h g5h | f5q. g5e bb5q d6q | c6h. a5q | d6q. c6e bb5q g5q | bb5h gb5h | f5q. bb5e d6q f6q | eb6h c6h |'),
    'celesta': n('rw | rh eb6e bb5e g5q | rw | rh f6e c6e a5q | rw | rh eb6e bb5e gb5q | rw | rw |', vel: 0.55),
    'harp': arp('0123212301232123', center: 58),
    'pad': chords(center: 62, voices: 3, vel: 0.6),
    'ooh': chords(center: 65, voices: 3, vel: 0.6),
    'cello': bass('1---5---', low: 34),
    'timp': n('rw | rw | rw | rw | rw | rw | rw | f2e f2e f2e f2e f2s f2s f2s f2s f2q |', vel: 0.5).swell(0.5, 1.1),
  });
  t.form(loop: ['A', 'B']);
  return t;
}
