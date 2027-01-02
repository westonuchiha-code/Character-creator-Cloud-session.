/// More places and moments: credits, the rival's sister, the gamer's house,
/// the rival's boarded house, a chase, a quiet title, the shut hall.
library;

import '../dsp.dart';
import '../score.dart';
import '../track.dart';
import 'first.dart';

Track credits() {
  final t = Track('credits', 'Names in the Fog', 'credits',
      bpm: 98, key: 'D major', group: 'story', swing: 0.07, swingUnit: 0.25, hall: Hall(seconds: 1.6));
  t.part('brass', 'brass', Role.lead, pan: 0.05, rev: 0.25);
  t.part('flute', 'flute', Role.lead, pan: -0.1, rev: 0.3, echo: 0.1);
  t.part('vibes', 'vibes', Role.counter, pan: 0.3, rev: 0.3, gain: -2);
  t.part('keys', 'epiano', Role.rhythm, pan: -0.3, rev: 0.2, gain: 3);
  t.part('gtr', 'mute', Role.rhythm, pan: 0.35, rev: 0.15, gain: 1);
  t.part('pad', 'strings', Role.pad, rev: 0.35);
  t.part('bass', 'bass', Role.bass, rev: 0.03);
  t.part('drums', 'kit:hop', Role.drums, rev: 0.1, gain: -1, human: 4);
  const chA = 'D | A/C# | Bm | F#m | G | Gm | D/A | A7sus4 A7';
  const chA2 = 'D | A/C# | Bm | F#m | G | Gm | D/A | A7 D';
  const chB = 'Bm | G | D | A | Bm | G | Em7 | A7sus4 A7';
  final beat = drums({
    'k': 'x..x......x..x..',
    's': '....X.......X...',
    'h': 'x.xxx.xxx.xxx.xx',
  }, last: {
    'k': 'x..x......x.....',
    's': '....X.......X.xx',
    'h': 'x.xxx.xxx.xx....',
    'H': '..............x.',
  });
  final comp = chords(center: 62, voices: 4, rhythm: '..x..x....x..x..', vel: 0.65, gate: 0.6);
  t.section('intro', bars: 2, chords: 'D | A7sus4', {
    'keys': comp,
    'drums': drums({'h': 'x.xxx.xxx.xxx.xx', 'k': '................|..........x..x..'}),
  });
  t.section('A', bars: 8, chords: chA, {
    'flute': n(townTuneA),
    'keys': comp,
    'bass': bass('1..1....1.1..5a.'),
    'drums': beat,
  });
  t.section('A2', bars: 8, chords: chA2, {
    'brass': n(townTuneA2),
    'vibes': n('rw | rh. a5q | rw | rh e6q c#6q | rw | rh d6q bb5q | rw | rw |', vel: 0.6),
    'keys': comp,
    'gtr': arp('0.12.01.0.12.021', center: 59, vel: 0.7),
    'pad': chords(center: 66, voices: 3, vel: 0.55),
    'bass': bass('1..1....1.1..5a.'),
    'drums': beat,
  });
  t.section('B', bars: 8, chords: chB, {
    'flute': n(townTuneB),
    'keys': chords(center: 62, voices: 4, rhythm: 'x.....x...x.....', vel: 0.65, gate: 0.7),
    'gtr': arp('0.12.01.0.12.021', center: 59, vel: 0.7),
    'bass': bass('1..1..5.1.1..7a.'),
    'drums': drums({'k': 'x..x..x...x.x...', 's': '....X.......X...', 'h': 'x.x.x.x.x.x.x.x.', 'p': '....x.......x...'}),
  });
  t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'A2']);
  return t;
}

Track sister() {
  final t = Track('sister', 'The Map Is Yours', "the rival's sister; a kind neighbour",
      bpm: 96, meter: 3, key: 'A major', group: 'story', hall: Hall(seconds: 1.8));
  t.part('violin', 'violin', Role.lead, pan: 0.05, rev: 0.35);
  t.part('celesta', 'celesta', Role.counter, pan: 0.3, rev: 0.4, gain: -2);
  t.part('gtr', 'guitar', Role.rhythm, pan: -0.3, rev: 0.25, gain: 2);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.4);
  t.part('bass', 'upright', Role.bass, rev: 0.06, gain: -1);
  const chA = 'A | F#m | D | E | A/C# | D | Bm7 | E7';
  const chB = 'F#m | C#m | D | A | Bm | F#m | Dm | E7';
  t.section('A', bars: 8, chords: chA, {
    'violin': n('e5q a5q c#6q | b5h a5q | f#5q a5q d6q | b5h. | c#6q e6q c#6q | d6h a5q | b5q d6q b5q | g#5h. |'),
    'gtr': arp('012121', center: 57, vel: 0.65),
    'bass': bass('1-----'),
  });
  t.section('B', bars: 8, chords: chB, {
    'violin': n('a5q c#6q f#6q | e6h c#6q | d6q f#6q a6q | e6h. | d6q b5q f#5q | a5h c#6q | d6q a5q f5q | e5h g#5q |'),
    'celesta': n('rh. | rq e6q g#6q | rh. | rq a6q c#7q | rh. | rq f#6q a6q | rh. | rh. |', vel: 0.55),
    'gtr': arp('012121', center: 57, vel: 0.65),
    'pad': chords(center: 64, voices: 3, vel: 0.5),
    'bass': bass('1---5-'),
  });
  t.form(loop: ['A', 'B']);
  return t;
}

Track gamerHouse() {
  final t = Track('gamer_house', 'Player Two', "the gamer's house",
      bpm: 128, key: 'E minor', group: 'towns', hall: Hall(seconds: 1.0));
  t.part('lead', 'squareLead', Role.lead, pan: 0.1, rev: 0.15, echo: 0.2);
  t.part('arp', 'squareLead', Role.rhythm, pan: -0.3, rev: 0.15, gain: -2);
  t.part('pad', 'pad', Role.pad, rev: 0.3);
  t.part('bass', 'synthBass', Role.bass, rev: 0.02);
  t.part('drums', 'kit:hop', Role.drums, rev: 0.1, gain: -2, human: 2);
  const ch = 'Em | C | G | D | Em | C | Am | B7';
  t.section('A', bars: 8, chords: ch, {
    'lead': n('e5e g5e b5q a5e g5e e5q | e5e g5e c6q b5e g5e e5q | d5e g5e b5q d6e b5e g5q | a5q. f#5e d5h | e5e g5e b5q a5e g5e e5q | g5e c6e e6q d6e c6e g5q | a5q c6q e6q c6q | b5h d#6h |'),
    'arp': arp('0120012001200120', center: 64, vel: 0.6, gate: 0.5),
    'bass': bass('1.1.1.181.1.1.58'),
    'drums': drums({'k': 'x...x...x...x...', 's': '....X.......X...', 'h': '..x...x...x...x.', 'p': '............x...'}),
  });
  t.section('A2', from: 'A', {'pad': chords(center: 60, voices: 3, vel: 0.5)});
  t.form(loop: ['A', 'A2']);
  return t;
}

Track rivalHouse() {
  final t = Track('rival_house', 'Boarded Windows', "the rival's house",
      bpm: 72, meter: 3, key: 'C minor', group: 'towns', hall: Hall(seconds: 2.8, damp: 4200));
  t.part('piano', 'pianoOld', Role.lead, pan: -0.05, rev: 0.4);
  t.part('box', 'musicBox', Role.counter, pan: 0.3, rev: 0.5, echo: 0.25);
  t.part('left', 'pianoOld', Role.rhythm, pan: -0.15, rev: 0.4, gain: 1);
  t.part('trem', 'stringsTrem', Role.pad, rev: 0.45, gain: -2);
  t.part('bass', 'cello', Role.bass, rev: 0.3, gain: -3);
  t.part('tick', 'kit:soft', Role.perc, rev: 0.3, gain: 0, human: 1);
  const ch = 'Cm | Cm | Ab | G7 | Cm | Fm | Ddim7 | G7';
  t.section('A', bars: 8, chords: ch, {
    'piano': n('g4q c5q eb5q | d5h c5q | c5q eb5q ab5q | g5h. | g5q eb5q c5q | ab5h f5q | f5q d5q b4q | d5h. |'),
    'left': chords(center: 55, voices: 3, rhythm: '..x.x.', vel: 0.5, gate: 0.7),
    'bass': bass('1-----', low: 36),
    'tick': drums({'t': 'x.o.o.'}),
  });
  t.section('A2', from: 'A', {
    'box': n('rh. | g5q ab5q g5q | rh. | f#5q g5h | rh. | c6q db6q c6q | rh. | b5q d6q g6q |', vel: 0.6),
    'trem': chords(center: 60, voices: 3, vel: 0.5),
  });
  t.form(loop: ['A', 'A2']);
  return t;
}

Track chase() {
  final t = Track('chase', 'Run!', 'a chase; get out fast',
      bpm: 176, key: 'G minor', group: 'story', hall: Hall(seconds: 1.5));
  t.part('violins', 'strings', Role.lead, rev: 0.3, gain: 3);
  t.part('brass', 'brass', Role.lead, pan: 0.1, rev: 0.25, gain: 2);
  t.part('stacc', 'stringsStacc', Role.rhythm, rev: 0.2, gain: 3);
  t.part('piano', 'piano', Role.rhythm, pan: -0.25, rev: 0.25, gain: 1);
  t.part('bass', 'pickBass', Role.bass, rev: 0.03);
  t.part('timp', 'timpani', Role.perc, rev: 0.3, gain: 6);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.12, human: 2);
  const chA = 'Gm | Gm | Eb | D7 | Gm | Gm | Cm | D7';
  const chB = 'Cm | D7 | Gm | Gm/F | Eb | F | D7sus4 | D7';
  final drive = drums({'k': 'x.x...x.x.x...x.', 's': '....X.......X...', 'h': 'x.x.x.x.x.x.x.x.'}, last: {'k': 'x.x...x.x.......', 's': '....X.....x.xxXX', '2': '........x.......', '3': '.........x......'});
  t.section('A', bars: 8, chords: chA, {
    'violins': n('g5e g5e bb5e g5e d6q c6e bb5e | a5e g5e f#5e g5h+e | g5e g5e bb5e g5e eb6q d6e bb5e | c6q a5q f#5h | g5e g5e bb5e g5e d6q c6e bb5e | d6e f6e g6h. | g6q. f6e eb6q c6q | d6h a5h |'),
    'stacc': arp('0010201000102010', center: 55, vel: 0.75),
    'piano': n('g1e g2e g1e g2e g1e g2e g1e g2e |', vel: 0.7).bars(0, 1) + bass('18181818', low: 31).bars(1, 8),
    'bass': bass('1.111.11'),
    'timp': n('g2q rh. | rw | eb2q rh. | d2q rh. | g2q rh. | rw | c3q rh. | d2q d2q d2e d2e d2e d2e |'),
    'drums': drive + drums({'c': 'X...............'}).bars(0, 1),
  });
  t.section('B', bars: 8, chords: chB, {
    'brass': n('eb5h g5h | f#5h a5q d6q | bb5q. a5e g5h | d5q g5q bb5h | g5h bb5h | a5h c6q f6q | g6w | f#6h. rq |'),
    'stacc': arp('0120012001200120', center: 55, vel: 0.7),
    'piano': bass('18181818', low: 31),
    'bass': bass('1.11.151'),
    'drums': drums({'k': 'x..x..x...x..x..', 's': '....X.......X...', 'r': 'x.x.x.x.x.x.x.x.'}, last: {'k': 'x..x..x.........', 's': '....X...xxxxXXXX'}),
  });
  t.form(loop: ['A', 'B']);
  return t;
}

Track titleBox() {
  final t = Track('title_quiet', 'Fog Over Ashgrove (Music Box)', 'a quiet title: continue screen, options',
      bpm: 80, key: 'D minor', group: 'story', hall: Hall(seconds: 2.8));
  t.part('box', 'musicBox', Role.lead, pan: 0.1, rev: 0.5, echo: 0.15);
  t.part('harp', 'harp', Role.rhythm, pan: -0.25, rev: 0.4, gain: 1);
  t.part('pad', 'choirOoh', Role.pad, rev: 0.5, gain: -1);
  t.part('bass', 'cello', Role.bass, rev: 0.3, gain: -3);
  t.section('A', bars: 8, chords: 'Dm | Bb | C | Dm | Dm | Bbmaj7 | Gm | A', {
    'box': n('a4q. d5e c5q d5q | f5h d5h | e5q. g5e f5q e5q | d5h. a4q | a4q. d5e c5q d5q | f5q. g5e a5h | bb5q. a5e g5q d5q | e5h c#5h |').oct(1),
    'harp': arp('0.1.2.1.', center: 57, vel: 0.6),
    'bass': bass('1-------', low: 36),
  });
  t.section('B', bars: 8, chords: 'F | C/E | Dm | Bbmaj7 | Gm | Dm/A | A7sus4 | A7', {
    'box': n('c5q. f5e e5q f5q | g5h e5q c5q | f5q. a5e g5q f5q | d5h. f5q | bb5q. a5e g5q d5q | f5h a5h | g5q. a5e g5q e5q | e5h. c#5q |').oct(1),
    'harp': arp('01213121', center: 57, vel: 0.6),
    'pad': chords(center: 60, voices: 3, vel: 0.55),
    'bass': bass('1-------', low: 36),
  });
  t.form(loop: ['A', 'B']);
  return t;
}

Track darkHall() {
  final t = Track('dark_hall', 'The Shut Hall', 'the big dark hall; a place you cannot enter yet',
      bpm: 60, key: 'C minor', group: 'wilds', hall: Hall(seconds: 4.0, size: 1.4, damp: 3600, preDelayMs: 40));
  t.part('organ', 'pipeOrgan', Role.lead, rev: 0.5);
  t.part('ooh', 'choirOoh', Role.pad, rev: 0.6, gain: 1);
  t.part('trem', 'stringsTrem', Role.pad, rev: 0.5, gain: -2);
  t.part('sub', 'subBass', Role.bass, rev: 0.1, gain: -3);
  t.part('bell', 'bell', Role.perc, rev: 0.6, gain: 5);
  t.part('timp', 'timpani', Role.perc, rev: 0.6, gain: 3);
  t.section('A', bars: 8, chords: 'Cm | Cm | Db/C | Cm | Fm/C | Cm | G7sus4 | G7', {
    'organ': n('g4h c5h | eb5q d5q c5h | ab4h db5h | g4w | f4h ab4h | g4q eb4q c4h | d4h g4h | b4w |'),
    'ooh': chords(center: 55, voices: 3, vel: 0.55),
    'trem': chords(center: 63, voices: 2, vel: 0.45),
    'sub': bass('1-------'),
    'bell': n('c3w | rw | rw | rw | rw | rw | g2w | rw |'),
    'timp': n('c2q rh. | rw | rw | rw | c2q rh. | rw | g2q rh. | rw |', vel: 0.5),
  });
  t.form(loop: ['A']);
  return t;
}
