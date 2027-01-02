/// The first two tracks: the first town by day, and the fight with a Warden.
library;

import '../dsp.dart';
import '../score.dart';
import '../track.dart';

/// The soundtrack's own little figure, as the town sings it (D major):
/// up a fourth, a step down and back.
const townTuneA = '''
a4q. d5e c#5q d5q | e5h c#5q a4q | b4q. d5e f#5q e5q | c#5h. a4q |
b4q. d5e g5q f#5q | d5h bb4q d5q | f#5q. e5e d5q a4q | e5h. rq |''';
const townTuneA2 = '''
a4q. d5e c#5q d5q | e5h c#5q a4q | b4q. d5e f#5q e5q | c#5h. a4q |
b4q. d5e g5q f#5q | g5h bb5q a5q | f#5q e5q d5q. e5e | e5q c#5q d5h |''';
const townTuneB = '''
f#5q. e5e d5q b4q | d5h b4q g4q | a4q. b4e d5q f#5q | e5h. c#5q |
f#5q. g5e a5q f#5q | b5h a5q g5q | g5q. f#5e e5q d5q | e5h c#5h |''';

Track town1Day() {
  final t = Track('town1_day', 'Ashgrove by Day', 'first town, daytime',
      bpm: 96, key: 'D major', group: 'towns', hall: Hall(seconds: 1.9));
  t.part('flute', 'flute', Role.lead, pan: 0.05, rev: 0.3);
  t.part('oboe', 'clarinet', Role.lead, pan: -0.1, rev: 0.3);
  t.part('glock', 'celesta', Role.counter, pan: 0.3, rev: 0.35, gain: -3);
  t.part('guitar', 'guitar', Role.rhythm, pan: -0.35, rev: 0.2, gain: 2);
  t.part('keys', 'epiano', Role.pad, pan: 0.3, rev: 0.2, gain: 2);
  t.part('strings', 'stringsSlow', Role.pad, rev: 0.4);
  t.part('ooh', 'choirOoh', Role.pad, rev: 0.5, gain: -3);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.part('drums', 'kit:soft', Role.drums, rev: 0.15, gain: -5, human: 3);

  const chA = 'D | A/C# | Bm | F#m | G | Gm | D/A | A7sus4 A7';
  const chA2 = 'D | A/C# | Bm | F#m | G | Gm | D/A | A7 D';
  const chB = 'Bm | G | D | A | Bm | G | Em7 | A7sus4 A7';
  final arp1 = arp('01213121', center: 57);
  final beat = drums({
    'k': 'x.......x.x.....',
    'm': '....x.......x...',
    'a': 'x.o.x.o.x.o.x.o.',
  });
  final beat2 = drums({
    'k': 'x.....x.x.x.....',
    'm': '....x.......x...',
    'a': 'x.oox.o.x.oox.o.',
    'b': '..........x.....',
  }, last: {
    'k': 'x.....x.x.......',
    'm': '....x.......x.x.',
    'a': 'x.oox.o.x.o.....',
    '1': '..........o.....',
    '2': '...........oo...',
  });
  t.section('intro', bars: 2, chords: 'D | A7sus4', {
    'guitar': arp1,
    'keys': chords(center: 62, voices: 4, vel: 0.55),
  });
  t.section('A', bars: 8, chords: chA, {
    'flute': n(townTuneA),
    'guitar': arp1,
    'keys': chords(center: 62, voices: 4, rhythm: 'x..x..x.', vel: 0.5),
    'bass': bass('1..15.3.'),
    'drums': beat,
  });
  t.section('A2', bars: 8, chords: chA2, {
    'flute': n(townTuneA2),
    'glock': n('rh. a5q | rw | rh. f#5q | rq e6q c#6q a5q | rw | rh d6q bb5q | rw | rw |', vel: 0.6),
    'guitar': arp1,
    'keys': chords(center: 62, voices: 4, rhythm: 'x..x..x.', vel: 0.5),
    'strings': chords(center: 66, voices: 3, vel: 0.6),
    'bass': bass('1..15.3.'),
    'drums': beat2,
  });
  t.section('B', bars: 8, chords: chB, {
    'oboe': n(townTuneB),
    'guitar': arp('0.21.2.1', center: 57),
    'keys': chords(center: 62, voices: 4, vel: 0.5),
    'ooh': chords(center: 64, voices: 3, vel: 0.6),
    'bass': bass('1...5.1.'),
    'drums': drums({
      'k': 'x.........x.....',
      'm': '....x.......x...',
      'a': 'x.o.x.o.x.o.x.o.',
    }),
  });
  t.section('A3', bars: 8, chords: chA2, {
    'flute': n(townTuneA2),
    'glock': n(townTuneA2, vel: 0.55).oct(1),
    'guitar': arp1,
    'keys': chords(center: 62, voices: 4, rhythm: 'x..x..x.', vel: 0.5),
    'strings': chords(center: 66, voices: 3, vel: 0.65) +
        n('f#4w | e4w | d4w | c#4w | b3w | bb3w | a3w | a3h d4h |', vel: 0.6),
    'bass': bass('1..15.38'),
    'drums': beat2,
  });
  t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'A3']);
  return t;
}

/// The figure in the minor, for a fight (E minor).
const fightA = '''
b4q. e5e d5q e5q | g5q. f#5e e5h | e5q. g5e f#5q g5q | a5q. g5e f#5q d5q |
b4q. e5e d5q e5q | g5q. a5e b5h | c6q. b5e a5q g5q | f#5h a5q f#5q |''';
const fightA2 = '''
b4q. e5e d5q e5q | g5q. f#5e e5h | e5q. g5e f#5q g5q | a5q. g5e f#5q d5q |
b4q. e5e d5q e5q | g5q. a5e b5h | c6q. b5e a5q g5q | b5h. rq |''';
const fightB = '''
e5h g5h | f#5h a5q f#5q | d5h f#5h | e5h. b4q |
e5h g5h | a5h d6q a5q | c6h b5q a5q | b5w |''';
const fightD = '''
g5q. f#5e e5q b5q | c6h b5q g5q | d6q. c6e b5q g5q | a5h. f#5q |
g5q. f#5e e5q b5q | c6h e6h | e6q d6q c6q a5q | b5h. rq |''';

/// [ace]: the toughest Warden of a road: faster, higher, with a choir.
Track battleWarden([bool ace = false]) {
  final t = ace
      ? Track('battle_warden_ace', 'Last One Standing', 'fight with the toughest Warden of a road',
          bpm: 174, key: 'F# minor', group: 'fights', transpose: 2, hall: Hall(seconds: 1.8))
      : Track('battle_warden', 'Warden on the Road', 'fight with a Warden (trainer)',
          bpm: 164, key: 'E minor', group: 'fights', hall: Hall(seconds: 1.6));
  t.part('trumpet', 'brass', Role.lead, pan: 0.1, rev: 0.25, gain: 2.5);
  t.part('synth', 'sawLead', Role.lead, pan: -0.1, rev: 0.2, echo: 0.12, gain: -2);
  t.part('violins', 'strings', Role.lead, rev: 0.3, gain: 3);
  t.part('box', 'musicBox', Role.lead, pan: 0.2, rev: 0.4, echo: 0.25);
  t.part('stacc', 'stringsStacc', Role.rhythm, rev: 0.2, gain: 2);
  t.part('stabs', 'brass', Role.counter, pan: -0.25, rev: 0.25, gain: -1);
  t.part('gtr', 'lead', Role.rhythm, pan: 0.35, rev: 0.1, gain: 1, fx: [amp(drive: 6)]);
  t.part('gtr2', 'lead', Role.rhythm, pan: -0.4, rev: 0.1, gain: 1, fx: [amp(drive: 5, tone: 3600)]);
  t.part('choir', 'choir', Role.pad, rev: 0.4);
  t.part('pad', 'stringsTrem', Role.pad, rev: 0.4);
  t.part('bass', 'pickBass', Role.bass, rev: 0.03);
  t.part('timp', 'timpani', Role.perc, rev: 0.3, gain: 6);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.12, human: 2);

  const chA = 'Em | Em | C | D | Em | Em | C | B7';
  const chB = 'C | D | Bm | Em | C | D | Am | B7';
  const chC = 'Em | F/E | Em | F/E | Am | B7 | Am | B7';
  const chD = 'Em | C | G | D | Em | C | Am | B7';
  final ost = arp('0010201000102010', center: 52, vel: 0.75);
  final drive = drums({
    'k': 'x.....x.x.x.....',
    's': '....X.......X...',
    'h': 'x.x.x.x.x.x.x.x.',
  }, last: {
    'k': 'x.....x.x.......',
    's': '....X.....x.xxXX',
    'h': 'x.x.x.x.x.......',
    '1': '..........x.....',
    '2': '...........x....',
  });
  final crash = drums({'c': 'X...............'}).bars(0, 1);
  final riff = power('x-x.x-x.x-x.x.xx');
  t.section('intro', bars: 4, chords: 'Em | Em | B7 | B7', {
    'pad': chords(center: 55, voices: 3).swell(0.4, 1.0),
    'timp': n('e2q rq e2q rq | e2q rq e2e e2e e2q | b2q rq b2q rq | b2e b2e b2e b2e b2s b2s b2s b2s b2e b2e! |').swell(0.6, 1.1),
    'trumpet': n('rw | rw | b4q d#5q f#5q a5q | b5h. rq |'),
    'bass': n('e1w | e1w | b1w | b1h. rq |'),
    'drums': drums({
          'u': '................|................|..........x.....|................',
          's': '................|................|o.o.o.o.o.o.o.o.|ooooooooxxxxXXXX',
          'k': 'x...............|x...............|x.......x.......|x...x...x...x...',
        }),
  });
  t.section('A', bars: 8, chords: chA, {
    'trumpet': n(fightA),
    'stacc': ost,
    'gtr': riff,
    'bass': bass('11111181'),
    'timp': n('e2q rh. | rw | c3q rh. | d3q rh. | e2q rh. | rw | c3q rh. | b2q rq b2q b2q |'),
    'drums': drive + crash,
  });
  t.section('A2', from: 'A', {
    'trumpet': n(fightA2),
    'synth': n(fightA2),
    'stabs': chords(center: 62, voices: 3, rhythm: 'X..x..x.........|......x...x.x...', vel: 0.8, gate: 0.6),
    'gtr2': riff,
    if (ace) 'choir': chords(center: 60, voices: 3, vel: 0.7),
  });
  t.section('B', bars: 8, chords: chB, {
    'violins': n(fightB).dbl(12, 0.6),
    'stacc': arp('0120012001200120', center: 55, vel: 0.7),
    'gtr': power('x---------x-x---'),
    'gtr2': power('x---------x-x---'),
    'stabs': n('rw | rw | rw | rh b4q e5q | rw | rw | rw | d#5q f#5q a5q b5q |', vel: 0.8),
    'bass': bass('1.11.111'),
    'drums': drums({
          'k': 'x..x..x...x..x..',
          's': '....X.......X...',
          'r': 'x.x.x.x.x.x.x.x.',
          'R': 'x.......x.......',
        }, last: {
          'k': 'x..x..x.........',
          's': '....X...xxxxXXXX',
          '3': '........x.x.x.x.',
        }) +
        crash,
  });
  t.section('C', bars: 8, chords: chC, {
    'box': n('b5e c6e b5e a#5e b5h | c6e d6e c6e b5e c6h | b5e c6e b5e a#5e b5q e6q | a5e c6e f6e c6e a5h | rw | rw | rw | rw |'),
    'trumpet': n('rw | rw | rw | rw | a5q. c6e b5q a5q | b5h d#6h | c6q. e6e d6q c6q | b5h f#6h |'),
    'pad': chords(center: 57, voices: 3).swell(0.5, 1.1),
    'stacc': arp('0.0.0.0.0.0.0.0.', center: 52, vel: 0.6).bars(0, 4) +
        arp('0010201000102010', center: 52).bars(4, 8).swell(0.5, 1.1),
    'bass': n('e1w | e1w | e1w | e1w |').bars(0, 4) + bass('11111111').bars(4, 8),
    'timp': n('e2q rh. | rw | e2q rh. | rw | a2q rh. | b2q rh. | a2q rq a2q rq | b2e b2e b2e b2e b2s b2s b2s b2s b2s b2s b2s b2s |'),
    'drums': drums({
      'k': 'x.........x.....|x.......x.......|x.........x.....|x.......x.......|x.......x.......|x.......x.......|x...x...x...x...|x.x.x.x.x.x.x.x.',
      's': '........X.......|........X.......|........X.......|........X.......|....X.......X...|....X.......X...|....X.......X...|ooooxxxxxxxxXXXX',
      'h': 'x...x...x...x...|x...x...x...x...|x...x...x...x...|x...x...x...x...|x.x.x.x.x.x.x.x.|x.x.x.x.x.x.x.x.|x.x.x.x.x.x.x.x.|................',
      'u': '................|................|................|................|................|................|..........x.....|................',
    }),
  });
  t.section('D', bars: 8, chords: chD, {
    'trumpet': n(fightD),
    'synth': n(fightD),
    'violins': n(fightD, vel: 0.6).oct(1),
    'choir': chords(center: 60, voices: 3, vel: 0.7),
    'stacc': ost,
    'gtr': riff,
    'gtr2': power('x-x.x-x.x-x.x.xx'),
    'bass': bass('11811181'),
    'timp': n('e2q rh. | c3q rh. | g2q rh. | d3q rh. | e2q rh. | c3q rh. | a2q rh. | b2q b2q b2e b2e b2e b2e |'),
    'drums': drums({
          'k': 'x.x...x.x.x...x.',
          's': '....X.......X...',
          'h': 'x.x.x.x.x.x.x.x.',
          'H': '..............x.',
        }, last: {
          'k': 'x.x...x.x.......',
          's': '....X.....xxXXXX',
          '1': '........xx......',
          '3': '..............xx',
        }) +
        crash,
  });
  t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'C', 'D']);
  return t;
}
