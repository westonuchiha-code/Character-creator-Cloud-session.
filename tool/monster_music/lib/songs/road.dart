/// The rival, the first road, Wardens spotting you, and wild fights.
library;

import '../dsp.dart';
import '../score.dart';
import '../track.dart';

/// The rival's lick: a blues climb and back.
const rivalLick = 'c5e eb5e f5e gb5e f5e eb5e c5q';

Track rivalTheme() {
  final t = Track('rival_theme', 'Two Doors Down', "the rival's theme",
      bpm: 92, key: 'C minor', group: 'story', swing: 0.09, swingUnit: 0.25, hall: Hall(seconds: 1.3));
  t.part('lead', 'squareLead', Role.lead, pan: 0.1, rev: 0.2, echo: 0.15);
  t.part('brass', 'brass', Role.lead, pan: -0.1, rev: 0.25);
  t.part('keys', 'epiano', Role.rhythm, pan: -0.3, rev: 0.2, gain: 3);
  t.part('clav', 'mute', Role.rhythm, pan: 0.35, rev: 0.15, gain: 1);
  t.part('pad', 'organ', Role.pad, rev: 0.3, gain: -3);
  t.part('bass', 'synthBass', Role.bass, rev: 0.02);
  t.part('drums', 'kit:hop', Role.drums, rev: 0.1, human: 4);
  const chA = 'Cm7 | Cm7 | Ab7 | G7 | Cm7 | Cm7 | Fm7 | G7';
  const chB = 'Fm7 | Fm7 | Cm7 | Cm7 | Ab7 | Ab7 | G7 | G7';
  const tuneA = '$rivalLick | rq bb4e c5e eb5q c5q | $rivalLick | b4h. rq | $rivalLick | rq g5e f5e eb5q c5q | f5e ab5e c6e ab5e f5q eb5q | d5h. rq |';
  const tuneB = 'ab5q. g5e f5h | rq c5e f5e ab5q c6q | g5q. f5e eb5h | rq g4e c5e eb5q g5q | gb5q. f5e eb5h | rq ab4e c5e eb5q gb5q | g5w | rq g5e g5e b5q d6q |';
  final beat = drums({
    'k': 'x..x......x.x...',
    's': '....X.......X...',
    'h': 'x.xxx.xxx.xxx.xx',
  }, last: {
    'k': 'x..x......x.....',
    's': '....X.......X.xx',
    'h': 'x.xxx.xxx.x.....',
    'H': '..............x.',
  });
  final line = bass('1..1....1.1..7a.', low: 31);
  t.section('A', bars: 8, chords: chA, {
    'lead': n(tuneA),
    'keys': chords(center: 62, voices: 4, rhythm: '..x..x....x..x..', vel: 0.65, gate: 0.6),
    'bass': line,
    'drums': beat,
  });
  t.section('A2', from: 'A', {
    'clav': arp('0.12.01.0.12.021', center: 55, vel: 0.7),
    'pad': chords(center: 60, voices: 3, vel: 0.5),
  });
  t.section('B', bars: 8, chords: chB, {
    'brass': n(tuneB),
    'keys': chords(center: 62, voices: 4, rhythm: 'x.....x...x.....', vel: 0.65, gate: 0.7),
    'clav': arp('0.12.01.0.12.021', center: 55, vel: 0.7),
    'bass': bass('1..1..5.1.1..7a.', low: 31),
    'drums': drums({
      'k': 'x..x..x...x.x...',
      's': '....X.......X...',
      'h': 'x.x.x.x.x.x.x.x.',
      'p': '....x.......x...',
    }),
  });
  t.form(loop: ['A', 'A2', 'B', 'A2']);
  return t;
}

Track battleRival() {
  final t = Track('battle_rival', 'Settle It in the Lab', "fight with the rival",
      bpm: 172, key: 'C minor', group: 'fights', hall: Hall(seconds: 1.5));
  t.part('organ', 'organ', Role.lead, pan: -0.1, rev: 0.2, gain: 1);
  t.part('synth', 'sawLead', Role.lead, pan: 0.1, rev: 0.2, echo: 0.1);
  t.part('trumpet', 'brass', Role.lead, rev: 0.25, gain: 2.5);
  t.part('violins', 'strings', Role.lead, rev: 0.3, gain: 3);
  t.part('stacc', 'stringsStacc', Role.rhythm, rev: 0.2, gain: 2);
  t.part('comp', 'organ', Role.rhythm, pan: 0.3, rev: 0.2);
  t.part('gtr', 'lead', Role.rhythm, pan: -0.35, rev: 0.1, gain: 1, fx: [amp(drive: 6)]);
  t.part('choir', 'choir', Role.pad, rev: 0.4);
  t.part('bass', 'pickBass', Role.bass, rev: 0.03);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.12, human: 2);
  const chA = 'Cm | Cm | Ab | G | Cm | Cm | Ab | G';
  const chB = 'Fm | Fm | Cm | Cm | Ab | Bb | G7sus4 | G7';
  const chC = 'Ab | Bb | Cm | Cm | Ab | Bb | G | G';
  const tuneA = 'c5q eb5q f5q gb5e f5e | ~q eb5q c5h | c6q. bb5e ab5q eb5q | d5h g5h | c5q eb5q f5q gb5e f5e | ~q eb5q c5q g5q | ab5q. g5e f5q eb5q | d5h. rq |';
  const tuneB = 'f5h ab5h | c6q. bb5e ab5h | g5h eb5h | c5q eb5q g5h | ab5h c6h | bb5q. ab5e bb5q d6q | c6w | b5h. rq |';
  const tuneC = 'eb6h c6q ab5q | d6h bb5q f5q | eb6q. d6e c6h | rq g5q c6q eb6q | eb6h c6q ab5q | f6h d6q bb5q | g6w | d6h b5h |';
  final drive = drums({
    'k': 'x.x...x.x.x...x.',
    's': '....X.......X...',
    'h': 'x.x.x.x.x.x.x.x.',
  }, last: {
    'k': 'x.x...x.x.......',
    's': '....X.....x.xxXX',
    '2': '........x.......',
    '3': '.........x......',
  });
  final crash = drums({'c': 'X...............'}).bars(0, 1);
  t.section('intro', bars: 2, chords: 'G7 | G7', {
    'trumpet': n('g4q b4q d5q f5q | g5h. rq |'),
    'gtr': power('x-------|x---x-x-'),
    'bass': n('g1w | g1h g1q g1q |'),
    'drums': drums({'s': 'o.o.o.o.o.o.o.o.|ooooxxxxxxxxXXXX', 'k': 'x.......x.......|x...x...x...x...', 'c': 'x...............|................'}),
  });
  t.section('A', bars: 8, chords: chA, {
    'organ': n(tuneA),
    'stacc': arp('0010201000102010', center: 55, vel: 0.75),
    'gtr': power('x.xxx.xx'),
    'bass': bass('1.111.11'),
    'drums': drive + crash,
  });
  t.section('A2', from: 'A', {
    'synth': n(tuneA),
    'comp': chords(center: 63, voices: 3, rhythm: '..x..x....x..x..', vel: 0.7, gate: 0.5),
  });
  t.section('B', bars: 8, chords: chB, {
    'trumpet': n(tuneB),
    'stacc': arp('0120012001200120', center: 55, vel: 0.7),
    'comp': chords(center: 63, voices: 3, rhythm: 'x.....x...x.....', vel: 0.7, gate: 0.6),
    'gtr': power('x-----x-x-------'),
    'bass': bass('1.11.151'),
    'drums': drums({
          'k': 'x..x..x...x..x..',
          's': '....X.......X...',
          'r': 'x.x.x.x.x.x.x.x.',
        }, last: {
          'k': 'x..x..x.........',
          's': '....X...xxxxXXXX',
        }) +
        crash,
  });
  t.section('C', bars: 8, chords: chC, {
    'violins': n(tuneC).dbl(-12, 0.7),
    'choir': chords(center: 60, voices: 3, vel: 0.7),
    'stacc': arp('0010201000102010', center: 55, vel: 0.75),
    'gtr': power('x.xxx.xx'),
    'bass': bass('11811181'),
    'drums': drive + crash,
  });
  t.section('A3', from: 'A', {
    'organ': n(tuneA),
    'synth': n(tuneA).oct(1),
    'choir': chords(center: 60, voices: 3, vel: 0.6),
    'comp': chords(center: 63, voices: 3, rhythm: '..x..x....x..x..', vel: 0.7, gate: 0.5),
  });
  t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'C', 'A3']);
  return t;
}

const roadTuneA = 'e5q. a5e g#5q a5q | c#6h a5q e5q | f#5q. a5e d6q c#6q | b5h. g#5q | a5q. c#6e b5q a5q | f#5h a5h | b5q. c#6e d6q b5q | b5h g#5h |';
const roadTuneA2 = 'e5q. a5e g#5q a5q | c#6h a5q e5q | f#5q. a5e d6q c#6q | b5h. g#5q | a5q. c#6e b5q a5q | f#5h a5q d6q | d6q. b5e g5q b5q | b5h. rq |';
const roadTuneB = 'c#6q. b5e a5q f#5q | g#5h e5q c#5q | f#5q. a5e d6q a5q | c#6h. e5q | d5q. f#5e b5q d6q | c#6h a5h | b5q. a5e g5q d5q | e5h g#5h |';

Track road1(bool night) {
  final t = night
      ? Track('road1_night', 'Lamplight Mile', 'the first road, night',
          bpm: 100, key: 'A major (dark)', group: 'roads', hall: Hall(seconds: 2.4))
      : Track('road1_day', 'The Long Mile', 'the first road, daytime',
          bpm: 126, key: 'A major', group: 'roads', hall: Hall(seconds: 1.7));
  const chA = 'A | A | D | E | F#m | D | Bm7 | E7sus4 E7';
  const chA2 = 'A | A | D | E | F#m | D | G | E7';
  const chAn = 'F#m7 | A/E | D | E | F#m | D | Bm7 | E7sus4';
  const chA2n = 'F#m7 | A/E | D | E | F#m | D | G | E7';
  const chB = 'F#m | C#m | D | A/C# | Bm | F#m | G | E7';
  if (night) {
    t.part('ocarina', 'ocarina', Role.lead, pan: 0.05, rev: 0.4);
    t.part('vibes', 'vibes', Role.lead, pan: -0.1, rev: 0.4, echo: 0.12);
    t.part('harp', 'harp', Role.rhythm, pan: 0.3, rev: 0.35, gain: 4);
    t.part('keys', 'epiano', Role.pad, pan: -0.3, rev: 0.25, gain: 2);
    t.part('pad', 'stringsSlow', Role.pad, rev: 0.45, gain: -1);
    t.part('ooh', 'choirOoh', Role.pad, rev: 0.5, gain: -3);
    t.part('bass', 'upright', Role.bass, rev: 0.08, gain: -1);
    t.part('drums', 'kit:soft', Role.drums, rev: 0.25, gain: -5, human: 3);
    final beat = drums({'k': 'x.........x.....', 'm': '........x.......', 'h': 'x.o.x.o.x.o.x.o.', 'r': '....o.......o...'});
    t.section('intro', bars: 2, chords: 'F#m7 | E7sus4', {
      'harp': arp('01213121', center: 57, vel: 0.6),
      'keys': chords(center: 61, voices: 4, vel: 0.5),
    });
    t.section('A', bars: 8, chords: chAn, {
      'ocarina': n(roadTuneA),
      'harp': arp('01213121', center: 57, vel: 0.6),
      'keys': chords(center: 61, voices: 4, vel: 0.5),
      'bass': bass('1-----5-'),
      'drums': beat,
    });
    t.section('A2', bars: 8, chords: chA2n, {
      'ocarina': n(roadTuneA2),
      'harp': arp('01213121', center: 57, vel: 0.6),
      'keys': chords(center: 61, voices: 4, vel: 0.5),
      'pad': chords(center: 64, voices: 3, vel: 0.55),
      'bass': bass('1-----5-'),
      'drums': beat,
    });
    t.section('B', bars: 8, chords: chB, {
      'vibes': n(roadTuneB).oct(-1),
      'keys': chords(center: 61, voices: 4, vel: 0.5),
      'ooh': chords(center: 64, voices: 3, vel: 0.6),
      'harp': arp('0.1.2.1.', center: 57, vel: 0.55),
      'bass': bass('1-------'),
    });
    t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'A2']);
    return t;
  }
  t.part('trumpet', 'trumpet', Role.lead, pan: 0.1, rev: 0.3);
  t.part('flute', 'flute', Role.lead, pan: -0.15, rev: 0.3);
  t.part('violins', 'strings', Role.counter, rev: 0.35);
  t.part('horns', 'horn', Role.pad, pan: -0.2, rev: 0.35, gain: 2);
  t.part('pizz', 'stringsStacc', Role.rhythm, pan: 0.2, rev: 0.25, gain: 2);
  t.part('harp', 'harp', Role.rhythm, pan: 0.35, rev: 0.3);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.part('timp', 'timpani', Role.perc, rev: 0.3, gain: 4);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.2, gain: -4, human: 3);
  final march = drums({
    'k': 'x.......x.......',
    's': 'o.oox.ooo.ooxooo',
    'b': '....x.......x...',
  }, last: {
    'k': 'x.......x.......',
    's': 'o.oox.ooxxooxxxx',
  });
  final offbeats = chords(center: 61, voices: 3, rhythm: '.x.x.x.x', vel: 0.7, gate: 0.5);
  t.section('intro', bars: 2, chords: 'A | E7', {
    'pizz': offbeats,
    'bass': bass('1...5...'),
    'drums': march,
  });
  t.section('A', bars: 8, chords: chA, {
    'trumpet': n(roadTuneA),
    'pizz': offbeats,
    'bass': bass('1...5...'),
    'drums': march,
    'timp': n('a2q rh. | rw | rw | rw | rw | rw | rw | e2q rq e2q e2q |', vel: 0.7),
  });
  t.section('A2', bars: 8, chords: chA2, {
    'trumpet': n(roadTuneA2),
    'flute': n(roadTuneA2, vel: 0.7).oct(1),
    'horns': chords(center: 57, voices: 3, vel: 0.6),
    'pizz': offbeats,
    'bass': bass('1...5.1.'),
    'drums': march,
  });
  t.section('B', bars: 8, chords: chB, {
    'flute': n(roadTuneB),
    'violins': n('a4w | g#4w | f#4h a4h | a4h. c#5q | b4w | a4w | g4h b4h | b4h d5h |', vel: 0.65),
    'harp': arp('01213121', center: 57),
    'pizz': chords(center: 61, voices: 3, rhythm: '..x...x.', vel: 0.6, gate: 0.5),
    'bass': bass('1.....5.'),
    'drums': drums({'k': 'x.......x.......', 's': '....o.......o.oo', 'b': '....x.......x...'}),
  });
  t.section('A3', bars: 8, chords: chA2, {
    'trumpet': n(roadTuneA2),
    'violins': n(roadTuneA2, vel: 0.7).oct(1),
    'horns': chords(center: 57, voices: 3, vel: 0.65) + n('rw | rh. e4q | f#4w | g#4w | a4w | a4w | b4w | b4h e4h |', vel: 0.6),
    'pizz': offbeats,
    'harp': arp('0123432101234321', center: 57, vel: 0.6),
    'bass': bass('1...5.1.'),
    'timp': n('a2q rh. | rw | d2q rh. | e2q rh. | f#2q rh. | d2q rh. | g2q rh. | e2e e2e e2e e2e e2q e2q |', vel: 0.75),
    'drums': march + drums({'c': 'x...............'}).bars(0, 1),
  });
  t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'A3']);
  return t;
}

Track spotted(String kind) {
  switch (kind) {
    case 'tough':
      final t = Track('spotted_tough', 'Halt! (the tough ones)', 'a Warden spots you: bruisers, bikers, guards',
          bpm: 150, key: 'E minor', group: 'stings', hall: Hall(seconds: 1.2));
      t.part('trumpet', 'brass', Role.lead, rev: 0.25, gain: 2);
      t.part('gtr', 'lead', Role.rhythm, pan: 0.3, rev: 0.1, gain: 1, fx: [amp(drive: 6)]);
      t.part('bass', 'pickBass', Role.bass, rev: 0.03);
      t.part('drums', 'kit:rock', Role.drums, rev: 0.12, human: 2);
      t.section('hit', bars: 1, chords: 'B7', {
        'trumpet': n('[b4 d#5 f#5]q! rq [b4 d#5 a5]h |'),
        'gtr': power('x---x---'),
        'bass': n('b1q rq b1h |'),
        'drums': drums({'c': 'x...............', 'k': 'x.......x.......', 's': 'x.......xxxxXXXX'}),
      });
      t.section('A', bars: 4, chords: 'Em | Em | Em | B7', {
        'trumpet': n('e5e e5e re e5e g5e e5e b5q | a5e a5e re a5e g5e e5e d5q | e5e e5e re e5e g5e e5e b5q | d#5q f#5q b5h |'),
        'gtr': power('x.xxx.xx'),
        'bass': bass('1.111.18'),
        'drums': drums({'k': 'x.....x.x.x.....', 's': '....X.......X...', 'h': 'x.x.x.x.x.x.x.x.'}),
      });
      t.form(intro: ['hit'], loop: ['A']);
      return t;
    case 'sly':
      final t = Track('spotted_sly', 'Well, Well (the sly ones)', 'a Warden spots you: kids, collectors, tricksters',
          bpm: 120, key: 'G minor', group: 'stings', swing: 0.12, swingUnit: 0.5, hall: Hall(seconds: 1.2));
      t.part('clar', 'clarinet', Role.lead, rev: 0.25);
      t.part('pizz', 'pizz', Role.rhythm, pan: 0.3, rev: 0.25, gain: 3);
      t.part('bass', 'upright', Role.bass, rev: 0.05);
      t.part('drums', 'kit:soft', Role.drums, rev: 0.15, gain: -3, human: 3);
      t.section('hit', bars: 1, chords: 'D7', {
        'clar': n('d5e f#5e a5e c6e d6h |'),
        'pizz': n("[d4 f#4 c5]q' rq [d4 f#4 c5]q' rq |"),
        'bass': n('d2q rq d2q rq |'),
        'drums': drums({'p': 'x.......x.......'}),
      });
      t.section('A', bars: 4, chords: 'Gm | Cm7 | Gm | D7', {
        'clar': n('g4e bb4e d5e g5q f5e d5q | eb5e c5e g4e eb5q d5e c5q | g4e bb4e d5e g5q f5e d5q | f#5q a5q d5h |').oct(1).v(0.9),
        'pizz': chords(center: 62, voices: 3, rhythm: '..x...x.', vel: 0.7, gate: 0.4),
        'bass': bass('1.3.5.7a'),
        'drums': drums({'k': 'x.......x.......', 'p': '....x.......x...', 'h': 'x...x.x.x...x.x.'}),
      });
      t.form(intro: ['hit'], loop: ['A']);
      return t;
    default:
      final t = Track('spotted_creepy', 'Someone Is Watching (the strange ones)', 'a Warden spots you: the odd and the eerie',
          bpm: 96, key: 'E phrygian', group: 'stings', hall: Hall(seconds: 2.6));
      t.part('box', 'musicBox', Role.lead, pan: 0.1, rev: 0.45, echo: 0.25);
      t.part('trem', 'stringsTrem', Role.pad, rev: 0.45, gain: 1);
      t.part('bell', 'bell', Role.perc, rev: 0.5, gain: 6);
      t.part('bass', 'cello', Role.bass, rev: 0.3, gain: -2);
      t.part('drums', 'kit:soft', Role.perc, rev: 0.3, gain: 3, human: 1);
      t.section('hit', bars: 1, chords: 'F/E', {
        'trem': n('[e3 f4 a4 c5]w |').swell(0.8, 1),
        'bell': n('e3w |'),
      });
      t.section('A', bars: 4, chords: 'Em | F/E | Em | F/E', {
        'box': n('b5e c6e b5e a#5e b5q e5q | c6e d6e c6e b5e c6q f5q | b5e c6e b5e a#5e b5q e6q | a5e c6e f6e c6e a5h |'),
        'trem': chords(center: 57, voices: 3, vel: 0.6),
        'bass': n('e2w | e2w | e2w | e2h f2h |'),
        'drums': drums({'t': 'x...o...x...o...', 'W': '........x.......'}),
      });
      t.form(intro: ['hit'], loop: ['A']);
      return t;
  }
}

/// [kind]: 'day', 'night', or 'rare' (a fight with a rare one).
Track battleWild(String kind) {
  final night = kind == 'night', rare = kind == 'rare';
  final t = night
      ? Track('battle_wild_night', 'Eyes in the Grass (Night)', 'wild fight, night',
          bpm: 148, key: 'F# minor', group: 'fights', transpose: -3, hall: Hall(seconds: 1.9))
      : rare
          ? Track('battle_rare', 'One in a Thousand', 'wild fight with a rare one',
              bpm: 162, key: 'B minor', group: 'fights', transpose: 2, hall: Hall(seconds: 1.8))
          : Track('battle_wild_day', 'Eyes in the Grass', 'wild fight, daytime',
              bpm: 156, key: 'A minor', group: 'fights', hall: Hall(seconds: 1.5));
  const chA = 'Am | Am | F | G | Am | Am | F | E7';
  const chB = 'F | G | Em | Am | F | G | E7sus4 | E7';
  const chC = 'Dm | Am | Dm | Am | Bb | F | E7 | E7';
  const tuneA = 'a5e a5e re e5e a5e c6e b5q | a5q. g5e e5h | f5e f5e re c5e f5e a5e g5q | b5q. a5e g5q d5q | a5e a5e re e5e a5e c6e b5q | c6q. d6e e6h | f6q. e6e d6q c6q | b5h g#5q b5q |';
  const tuneB = 'c6h a5q f5q | d6h b5q g5q | e6q. d6e b5q g5q | a5h. e5q | c6h a5q c6q | d6h b5q d6q | e6w | e6q d6q b5q g#5q |';
  const tuneC = 'd5e f5e a5e d6e a5e f5e d5q | c5e e5e a5e c6e a5e e5e c5q | d5e f5e a5e d6e f6q d6q | e6h c6h | d6q. bb5e f5q d6q | c6q. a5e f5q c6q | b5h g#5h | b5q d6q e6h |';
  t.part('lead', night ? 'oboe' : rare ? 'brass' : 'sawLead', Role.lead, pan: 0.1, rev: 0.25, echo: night ? 0.15 : 0.1, gain: night ? 2 : rare ? 4 : 0);
  t.part('lead2', night ? 'organ' : rare ? 'glock' : 'flute', Role.lead, pan: -0.1, rev: 0.25, gain: night ? 5 : 1);
  t.part('violins', 'strings', Role.lead, rev: 0.3, gain: 3);
  t.part('mallet', night ? 'vibes' : 'marimba', Role.lead, pan: 0.2, rev: 0.25, echo: 0.15, gain: 2);
  t.part('stacc', 'stringsStacc', Role.rhythm, rev: 0.2, gain: 2);
  t.part('comp', night ? 'harpsichord' : 'epiano', Role.rhythm, pan: -0.3, rev: 0.2, gain: 1);
  t.part('pad', night || rare ? 'choir' : 'brass', Role.pad, rev: 0.4, gain: night || rare ? 1 : -1);
  t.part('bass', night ? 'synthBass' : 'pickBass', Role.bass, rev: 0.03);
  if (night) t.part('bell', 'bell', Role.perc, rev: 0.5, gain: 4);
  t.part('drums', night ? 'kit:hop' : 'kit:rock', Role.drums, rev: 0.12, human: 2);
  final drive = drums({
    'k': 'x..x..x.x..x..x.',
    's': '....X.......X...',
    'h': 'x.xxx.xxx.xxx.xx',
  }, last: {
    'k': 'x..x..x.x.......',
    's': '....X.....x.x.XX',
    'h': 'x.xxx.xx........',
    '1': '...........x....',
    '2': '.............x..',
  });
  final crash = drums({'c': 'X...............'}).bars(0, 1);
  t.section('intro', bars: 2, chords: 'E7 | E7', {
    'stacc': arp('0010201000102010', center: 56).swell(0.5, 1.1),
    'bass': n('e1e e1e e1e e1e e1e e1e e1e e1e | e1e e1e e1e e1e e1e e1e e1q |').swell(0.6, 1.1),
    'drums': drums({'k': 'x...x...x...x...|x...x...x.x.x.x.', 's': '................|........xxxxXXXX', 'H': 'x...............|................'}),
    if (night) 'bell': n('e3w | rw |'),
  });
  t.section('A', bars: 8, chords: chA, {
    'lead': n(tuneA),
    'stacc': arp('0010201000102010', center: 57, vel: 0.7),
    'comp': chords(center: 62, voices: 3, rhythm: '..x..x....x..x..', vel: 0.65, gate: 0.5),
    'bass': bass(night ? '1..1..1.1..1.18.' : '1.181.181.181.58'),
    'drums': drive + crash,
  });
  t.section('A2', from: 'A', {
    'lead2': n(tuneA, vel: 0.72).oct(night ? -1 : rare ? 1 : 0),
    'pad': chords(center: 60, voices: 3, rhythm: 'x-----x-........|........x-x-x---', vel: 0.7, gate: 0.8),
  });
  t.section('B', bars: 8, chords: chB, {
    'violins': n(tuneB).dbl(-12, 0.7),
    'stacc': arp('0120012001200120', center: 57, vel: 0.65),
    'comp': chords(center: 62, voices: 3, rhythm: 'x..x..x.x..x..x.', vel: 0.6, gate: 0.5),
    'bass': bass('1..1..5.1..1..51'),
    'drums': drums({
          'k': 'x.....x.x.x.....',
          's': '....X.......X...',
          'r': 'x.x.x.x.x.x.x.x.',
        }, last: {
          'k': 'x.....x.........',
          's': '....X...xxxxXXXX',
        }) +
        crash,
  });
  t.section('C', bars: 8, chords: chC, {
    'mallet': n(tuneC),
    'lead': n('rw | rw | rw | rw | rw | rw | b5h g#5h | b5q d6q e6h |', vel: 0.7),
    'pad': chords(center: 60, voices: 3, vel: 0.55),
    'stacc': arp('0.0.0.0.0.0.0.0.', center: 57, vel: 0.6).bars(0, 6) + arp('0010201000102010', center: 56).bars(6, 8).swell(0.6, 1.1),
    'bass': bass('1.......1.....5.').bars(0, 6) + bass('11111111').bars(6, 8),
    'drums': night
        ? drums({'k': 'x.........x.....', 's': '........X.......', 'h': 'x.x.x.x.x.x.x.x.'}, last: {'k': 'x...x...x.x.x.x.', 's': '........xxxxXXXX'})
        : drums({'k': 'x.....x...x.....', 'm': '....x.......x...', 'h': 'x.x.x.x.x.x.x.x.'}, last: {'k': 'x...x...x.x.x.x.', 's': '........xxxxXXXX'}),
    if (night) 'bell': n('d3w | rw | rw | rw | bb2w | rw | e3w | rw |'),
  });
  t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'C']);
  return t;
}
