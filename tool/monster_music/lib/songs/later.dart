/// The second town, the healing place, the shop, the wood, the cave, the
/// gym, its leader's fight, the badge and the ending.
library;

import '../dsp.dart';
import '../score.dart';
import '../track.dart';
import 'first.dart';

Track town2(bool night) {
  final t = night
      ? Track('town2_night', 'Greywater After Dark', 'second town, night',
          bpm: 84, key: 'G major (dark)', group: 'towns', swing: 0.08, swingUnit: 0.25, hall: Hall(seconds: 2.2))
      : Track('town2_day', 'Greywater Streets', 'second town, daytime',
          bpm: 100, key: 'G major', group: 'towns', swing: 0.08, swingUnit: 0.25, hall: Hall(seconds: 1.4));
  const chA = 'Gmaj7 | Em7 | Cmaj7 | D7sus4 | Gmaj7 | Em7 | Am7 | D7';
  const chB = 'Cmaj7 | Bm7 | Am7 | D7 | Cmaj7 | Cm6 | G/D | D7';
  const tuneA = 'd5q. g5e f#5q g5q | b5q. a5e g5h | e5q. g5e b5q a5q | a5h. d5q | d5q. g5e f#5q g5q | b5q. d6e b5h | c6q. b5e a5q e5q | f#5h a5h |';
  const tuneB = 'e5e g5e b5q. a5e g5q | f#5e a5e d6q. b5e a5q | e5e g5e c6q. b5e a5q | a5h f#5q d5q | e5e g5e b5q. a5e g5q | eb5e g5e c6q. a5e g5q | b5q. a5e g5q d5q | f#5h. rq |';
  if (night) {
    t.part('vibes', 'vibes', Role.lead, pan: 0.1, rev: 0.4, echo: 0.12);
    t.part('clar', 'clarinet', Role.lead, pan: -0.1, rev: 0.35);
    t.part('keys', 'epiano', Role.rhythm, pan: -0.25, rev: 0.25, gain: 3);
    t.part('pad', 'glass', Role.pad, rev: 0.45, gain: -1);
    t.part('bass', 'subBass', Role.bass, rev: 0.02, gain: -1);
    t.part('drums', 'kit:hop', Role.drums, rev: 0.2, gain: -7, human: 4);
    final beat = drums({'k': 'x.........x..x..', 'm': '....x.......x...', 'h': 'x.x.x.x.x.x.x.xx'});
    t.section('A', bars: 8, chords: chA, {
      'vibes': n(tuneA),
      'keys': chords(center: 62, voices: 4, rhythm: 'x.....x...x.....', vel: 0.55, gate: 0.9),
      'bass': bass('1.....1...1.....'),
      'drums': beat,
    });
    t.section('A2', from: 'A', {'pad': chords(center: 66, voices: 3, vel: 0.5)});
    t.section('B', bars: 8, chords: chB, {
      'clar': n(tuneB),
      'keys': chords(center: 62, voices: 4, rhythm: 'x.....x...x.....', vel: 0.55, gate: 0.9),
      'pad': chords(center: 66, voices: 3, vel: 0.5),
      'bass': bass('1.....1...1..5..'),
      'drums': beat,
    });
    t.form(loop: ['A', 'A2', 'B', 'A2']);
    return t;
  }
  t.part('flute', 'flute', Role.lead, pan: 0.05, rev: 0.25, echo: 0.1);
  t.part('brass', 'brass', Role.lead, pan: -0.1, rev: 0.25);
  t.part('vibes', 'vibes', Role.counter, pan: 0.3, rev: 0.3, gain: -2);
  t.part('keys', 'epiano', Role.rhythm, pan: -0.3, rev: 0.2, gain: 3);
  t.part('gtr', 'mute', Role.rhythm, pan: 0.35, rev: 0.15, gain: 1);
  t.part('pad', 'organ', Role.pad, rev: 0.3, gain: -4);
  t.part('bass', 'bass', Role.bass, rev: 0.03);
  t.part('drums', 'kit:hop', Role.drums, rev: 0.1, gain: -1, human: 4);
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
  t.section('intro', bars: 2, chords: 'Gmaj7 | D7sus4', {
    'keys': chords(center: 62, voices: 4, rhythm: '..x..x....x..x..', vel: 0.65, gate: 0.6),
    'drums': drums({'h': 'x.xxx.xxx.xxx.xx', 'k': '................|..........x..x..'}),
  });
  t.section('A', bars: 8, chords: chA, {
    'flute': n(tuneA),
    'keys': chords(center: 62, voices: 4, rhythm: '..x..x....x..x..', vel: 0.65, gate: 0.6),
    'bass': bass('1..1....1.1..5a.'),
    'drums': beat,
  });
  t.section('A2', from: 'A', {
    'gtr': arp('0.12.01.0.12.021', center: 59, vel: 0.7),
    'vibes': n('rw | rh. b5q | rw | rh a5q f#5q | rw | rh. d6q | rw | rh a5q d6q |', vel: 0.6),
    'pad': chords(center: 62, voices: 3, vel: 0.5),
  });
  t.section('B', bars: 8, chords: chB, {
    'brass': n(tuneB),
    'keys': chords(center: 62, voices: 4, rhythm: 'x.....x...x.....', vel: 0.65, gate: 0.7),
    'gtr': arp('0.12.01.0.12.021', center: 59, vel: 0.7),
    'bass': bass('1..1..5.1.1..7a.'),
    'drums': drums({'k': 'x..x..x...x.x...', 's': '....X.......X...', 'h': 'x.x.x.x.x.x.x.x.', 'p': '....x.......x...'}),
  });
  t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'A2']);
  return t;
}

Track healPlace() {
  final t = Track('heal_place', 'Rest Here', 'the healing place',
      bpm: 88, key: 'C major', group: 'towns', hall: Hall(seconds: 2.0));
  t.part('celesta', 'celesta', Role.lead, pan: 0.1, rev: 0.4);
  t.part('flute', 'flute', Role.lead, pan: -0.1, rev: 0.35);
  t.part('harp', 'harp', Role.rhythm, pan: -0.3, rev: 0.35, gain: 2);
  t.part('keys', 'epiano', Role.pad, pan: 0.3, rev: 0.25, gain: 2);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.4);
  t.part('bass', 'upright', Role.bass, rev: 0.06, gain: -1);
  t.part('drums', 'kit:soft', Role.perc, rev: 0.2, gain: 0, human: 3);
  const chA = 'C | G/B | Am7 | Fmaj7 | C/E | Dm7 | G7sus4 | G7';
  const chB = 'Fmaj7 | Em7 | Dm7 | Cmaj7 | Fmaj7 | Fm6 | C/G | G7';
  const tuneA = 'e5q. g5e c6h | d6q. b5e g5h | c6q. b5e a5q e5q | a5h. g5q | g5q. c6e e6h | f6q. e6e d6q a5q | c6h. d6q | b5h. rq |';
  const tuneB = 'a5q c6q e6h | g5q b5q d6h | f5q a5q c6q. d6e | e6h. g5q | a5q c6q e6h | ab5q c6q d6h | e6q. d6e c6q g5q | d6h b5h |';
  final shake = drums({'a': 'x.o.x.o.x.o.x.o.'});
  t.section('A', bars: 8, chords: chA, {
    'celesta': n(tuneA),
    'harp': arp('01213121', center: 57, vel: 0.65),
    'keys': chords(center: 62, voices: 4, vel: 0.5),
    'bass': bass('1-----5-'),
  });
  t.section('B', bars: 8, chords: chB, {
    'flute': n(tuneB),
    'harp': arp('01213121', center: 57, vel: 0.65),
    'keys': chords(center: 62, voices: 4, vel: 0.5),
    'pad': chords(center: 65, voices: 3, vel: 0.55),
    'bass': bass('1---5-1-'),
    'drums': shake,
  });
  t.section('A2', from: 'A', {
    'flute': n('rw | rw | rw | rh. e5q | e5w | f5h a5h | g5w | g5h. rq |', vel: 0.6),
    'pad': chords(center: 65, voices: 3, vel: 0.55),
    'drums': shake,
  });
  t.form(loop: ['A', 'B', 'A2', 'B']);
  return t;
}

Track shop() {
  final t = Track('shop', 'Take Your Time', 'the shop',
      bpm: 122, key: 'Bb major', group: 'towns', hall: Hall(seconds: 1.2));
  t.part('organ', 'organ', Role.lead, pan: -0.05, rev: 0.2);
  t.part('marimba', 'marimba', Role.lead, pan: 0.15, rev: 0.2, gain: -1);
  t.part('clav', 'mute', Role.rhythm, pan: 0.35, rev: 0.15, gain: 1);
  t.part('keys', 'epiano', Role.rhythm, pan: -0.3, rev: 0.2, gain: 2);
  t.part('bass', 'bass', Role.bass, rev: 0.03);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.12, gain: -4, human: 3);
  const chA = 'Bb | Gm7 | Eb | F7 | Bb | Gm7 | Cm7 F7 | Bb';
  const chB = 'Eb | Dm7 | Cm7 | F7 | Eb | Edim7 | Bb/F | F7';
  const tuneA = 'd5e f5e bb5q a5e bb5q. | d6q. bb5e g5h | g5e bb5e eb6q d6e eb6q. | c6q a5q f5h | d5e f5e bb5q a5e bb5q. | d6q. f6e d6h | eb6q c6q c6q a5q | bb5h. rq |';
  const tuneB = 'g5q bb5q eb6q. d6e | c6q a5q f5h | eb6q c6q g5q. bb5e | a5h. f5q | g5q bb5q eb6q. g6e | g6q e6q db6h | d6q. c6e bb5q f5q | a5h c6h |';
  final beat = drums({'k': 'x.....x.x.......', 's': '....x.......x...', 'h': 'x.x.x.x.x.x.x.x.', 'b': '..x...x...x...x.', 'p': '............x...'});
  t.section('A', bars: 8, chords: chA, {
    'organ': n(tuneA),
    'keys': chords(center: 62, voices: 3, rhythm: '.x.x.x.x', vel: 0.6, gate: 0.5),
    'bass': bass('1..1..5.1..13.5.'),
    'drums': beat,
  });
  t.section('B', bars: 8, chords: chB, {
    'marimba': n(tuneB),
    'keys': chords(center: 62, voices: 3, rhythm: '.x.x.x.x', vel: 0.6, gate: 0.5),
    'clav': arp('0.12.01.0.12.021', center: 58, vel: 0.7),
    'bass': bass('1..1..5.1.3.5.a.'),
    'drums': beat,
  });
  t.section('A2', from: 'A', {
    'marimba': n(tuneA, vel: 0.7).oct(1),
    'clav': arp('0.12.01.0.12.021', center: 58, vel: 0.7),
  });
  t.form(loop: ['A', 'B', 'A2', 'B']);
  return t;
}

/// [deep]: the heart of the wood: lower, slower, more echo.
Track wood([bool deep = false]) {
  final t = deep
      ? Track('wood_deep', 'No Way Back', 'deep in the wood',
          bpm: 92, meter: 3, key: 'C# minor', group: 'wilds', transpose: -3, hall: Hall(seconds: 3.6, damp: 3600, size: 1.3))
      : Track('wood', 'The Paths All Look Alike', 'the maze-like wood',
          bpm: 108, meter: 3, key: 'E minor', group: 'wilds', hall: Hall(seconds: 2.8, damp: 4200));
  t.part('bassoon', 'bassoon', Role.lead, pan: -0.1, rev: 0.4);
  t.part('flute', 'flute', Role.lead, pan: 0.1, rev: 0.45);
  t.part('celesta', 'celesta', Role.counter, pan: 0.3, rev: 0.45, echo: 0.2, gain: -2);
  t.part('zither', 'zither', Role.rhythm, pan: -0.3, rev: 0.35, gain: 2);
  t.part('pizz', 'pizz', Role.rhythm, pan: 0.25, rev: 0.3, gain: 2);
  t.part('trem', 'stringsTrem', Role.pad, rev: 0.45);
  t.part('ooh', 'choirOoh', Role.pad, rev: 0.5, gain: -1);
  t.part('bass', 'cello', Role.bass, rev: 0.3, gain: -3);
  t.part('blocks', 'kit:soft', Role.perc, rev: 0.35, gain: 3, human: 2);
  const chA = 'Em | Em | F/E | Em | Em | C/E | B7/D# | Em';
  const chB = 'Am | Am | Em/G | Em/G | F | F | B7sus4 | B7';
  const tuneA = 'b4q c5q b4q | a#4q b4h | c5q a4q f4q | e4h. | b4q c5q b4q | e5h c5q | d#5q f#5q a5q | g5h. |';
  const tuneB = 'e5q a5q c6q | b5h a5q | g5q b5q e6q | d6h b5q | c6q a5q f5q | a5h c6q | b5h. | a5q f#5q d#5q |';
  final blocks = drums({'w': 'x.....|...x..', 'W': '....x.|......', 't': '..o...|.o..o.'});
  final pluck = arp('0.1.2.', center: 52, vel: 0.65);
  t.section('A', bars: 8, chords: chA, {
    'bassoon': n(tuneA),
    'zither': pluck,
    'trem': chords(center: 59, voices: 3, vel: 0.5),
    'bass': bass('1-----', low: 36),
    'blocks': blocks,
  });
  t.section('A2', bars: 8, chords: chA, {
    'flute': n(tuneA).oct(1),
    'celesta': n('rh. | b5q c6q b5q | a#5q b5h | c6q a5q f5q | rh. | b5q c6q b5q | rh. | rq b5q e6q |', vel: 0.6),
    'zither': pluck,
    'pizz': chords(center: 64, voices: 3, rhythm: '..x.x.', vel: 0.55, gate: 0.4),
    'trem': chords(center: 59, voices: 3, vel: 0.5),
    'bass': bass('1-----', low: 36),
    'blocks': blocks,
  });
  t.section('B', bars: 8, chords: chB, {
    'flute': n(tuneB),
    'ooh': chords(center: 60, voices: 3, vel: 0.6),
    'zither': arp('012321', center: 52, vel: 0.6),
    'bass': bass('1---5-', low: 36),
    'blocks': blocks,
  });
  t.section('B2', bars: 8, chords: chB, {
    'bassoon': n(tuneB).oct(-1),
    'celesta': n('rh. | rq e6q a6q | rh. | rq g6q b6q | rh. | rq c7q a6q | rh. | rq b6q f#6q |', vel: 0.55),
    'trem': chords(center: 60, voices: 3, vel: 0.55),
    'pizz': chords(center: 64, voices: 3, rhythm: '..x.x.', vel: 0.55, gate: 0.4),
    'zither': arp('012321', center: 52, vel: 0.6),
    'bass': bass('1---5-', low: 36),
    'blocks': blocks,
  });
  t.form(loop: ['A', 'A2', 'B', 'A2', 'B2']);
  return t;
}

Track cave() {
  final t = Track('cave', 'Dripstone', 'the cave',
      bpm: 66, key: 'C# minor', group: 'wilds', echoBeats: 1.5, echoFeedback: 0.5,
      hall: Hall(seconds: 4.2, size: 1.4, damp: 3800, preDelayMs: 45));
  t.part('glock', 'glock', Role.lead, pan: 0.15, rev: 0.5, echo: 0.45);
  t.part('ocarina', 'ocarina', Role.lead, pan: -0.15, rev: 0.6, echo: 0.3, gain: -2);
  t.part('vibes', 'vibes', Role.lead, rev: 0.5, echo: 0.35);
  t.part('harp', 'harp', Role.rhythm, pan: -0.3, rev: 0.5, echo: 0.2);
  t.part('ooh', 'choirOoh', Role.pad, rev: 0.6, gain: 1);
  t.part('trem', 'stringsTrem', Role.pad, rev: 0.5, gain: -3);
  t.part('sub', 'subBass', Role.bass, rev: 0.1, gain: -3);
  t.part('timp', 'timpani', Role.perc, rev: 0.6, gain: 3);
  t.part('drip', 'kit:soft', Role.perc, rev: 0.6, gain: 2, human: 12);
  const chA = 'C#m | C#m | A/C# | C#m | F#m/C# | C#m | G#7sus4 | G#7';
  const chB = 'A | B | C#m | C#m | A | B | G#7sus4 | G#7';
  final drips = drums({'t': '......x.........|..........o.....|...x............|.............o..', 'w': '................|................|..........o.....|................'});
  t.section('A', bars: 8, chords: chA, {
    'glock': n('g#5h c#6h | e6q d#6q c#6h | a5h c#6h | g#5w | f#5h a5h | g#5q e5q c#5h | d#5h g#5h | c6h d#6h |'),
    'ooh': chords(center: 56, voices: 3, vel: 0.55),
    'sub': bass('1-------'),
    'timp': n('c#2q rh. | rw | rw | rw | rw | rw | g#2q rh. | rw |', vel: 0.5),
    'drip': drips,
  });
  t.section('A2', bars: 8, chords: chA, {
    'ocarina': n('c#5w | e5h d#5h | c#5w | g#4w | a4h c#5h | e5w | d#5w | c5w |'),
    'glock': n('rh g#6h | rw | rh a6h | rw | rh f#6h | rw | rh g#6h | rw |', vel: 0.55),
    'ooh': chords(center: 56, voices: 3, vel: 0.55),
    'trem': chords(center: 64, voices: 2, vel: 0.5),
    'sub': bass('1-------'),
    'drip': drips,
  });
  t.section('B', bars: 8, chords: chB, {
    'vibes': n('e5h a5h | f#5h b5h | g#5w | e5h c#5h | e5h a5h | d#6h b5h | c#6w | c6w |'),
    'harp': arp('0.1.2.1.', center: 56, vel: 0.6),
    'ooh': chords(center: 59, voices: 3, vel: 0.6),
    'sub': bass('1-------'),
    'timp': n('rw | rw | c#2q rh. | rw | rw | rw | g#2q rh. | g#2e g#2e g#2q rh |', vel: 0.5),
    'drip': drips,
  });
  t.form(loop: ['A', 'A2', 'B', 'A2']);
  return t;
}

Track gym() {
  final t = Track('gym', 'The Proving Hall', 'inside the gym',
      bpm: 112, key: 'D minor', group: 'gym', hall: Hall(seconds: 2.0));
  t.part('harpsi', 'harpsichord', Role.lead, pan: 0.1, rev: 0.3, gain: 3, fx: [lowPass(7000)]);
  t.part('synth', 'squareLead', Role.lead, pan: -0.1, rev: 0.25, echo: 0.15, gain: 3);
  t.part('choir', 'choir', Role.lead, rev: 0.45, gain: 5);
  t.part('violins', 'strings', Role.counter, rev: 0.35);
  t.part('organ', 'pipeOrgan', Role.rhythm, rev: 0.35, gain: 2);
  t.part('bass', 'synthBass', Role.bass, rev: 0.02);
  t.part('bell', 'bell', Role.perc, rev: 0.5, gain: 4);
  t.part('drums', 'kit:hop', Role.drums, rev: 0.12, gain: -1, human: 3);
  const chA = 'Dm | Dm | Bb | A7 | Dm | Dm | Gm | A7';
  const chB = 'Gm | Gm | Dm | Dm | Bb | C | A7sus4 | A7';
  const tuneA = 'd5q. f5e e5q d5q | a5h. f5q | bb5q. a5e g5q d5q | e5h c#5h | d5q. f5e e5q d5q | a5q. c6e d6h | bb5q a5q g5q bb5q | a5h. rq |';
  const tuneB = 'g5h bb5h | d6q. c6e bb5h | a5h f5h | d5q f5q a5h | bb5h d6h | c6q. bb5e c6q e6q | d6w | c#6h. rq |';
  final riff = arp('0.2.1.2.0.2.1.23', center: 50, vel: 0.7);
  final beat = drums({
    'k': 'x.....x...x..x..',
    's': '....X.......X...',
    'p': '....x.......x...',
    'h': 'x.x.x.x.x.x.x.x.',
  }, last: {
    'k': 'x.....x...x.....',
    's': '....X.......X.xx',
    'h': 'x.x.x.x.x.x.....',
    'H': '..............x.',
  });
  t.section('intro', bars: 2, chords: 'Dm | A7', {
    'organ': riff,
    'bell': n('d3w | rw |'),
  });
  t.section('A', bars: 8, chords: chA, {
    'harpsi': n(tuneA),
    'organ': riff,
    'bass': bass('1..1..1...1.1.5.'),
    'drums': beat,
  });
  t.section('A2', from: 'A', {
    'synth': n(tuneA),
    'violins': n('a4w | a4w | bb4w | a4h g4h | f4w | a4w | g4w | e4h. rq |', vel: 0.65).oct(1),
  });
  t.section('B', bars: 8, chords: chB, {
    'choir': n(tuneB).dbl(-12, 0.8),
    'organ': chords(center: 57, voices: 3, vel: 0.65),
    'harpsi': arp('0121012101210121', center: 62, vel: 0.6),
    'bass': bass('1..1..5.1..1..8.'),
    'drums': drums({'k': 'x.....x...x.....', 's': '....X.......X...', 'h': 'x.xxx.xxx.xxx.xx'}),
    'bell': n('g3w | rw | d3w | rw | bb2w | rw | a2w | rw |'),
  });
  t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'A2']);
  return t;
}

Track battleLeader() {
  final t = Track('battle_leader', 'Keeper of the Hall', "fight with the gym's leader",
      bpm: 170, key: 'D minor', group: 'gym', hall: Hall(seconds: 1.7));
  t.part('brass', 'brass', Role.lead, pan: 0.1, rev: 0.25, gain: 2.5);
  t.part('synth', 'sawLead', Role.lead, pan: -0.1, rev: 0.2, echo: 0.1);
  t.part('violins', 'strings', Role.lead, rev: 0.3, gain: 3);
  t.part('box', 'harpsichord', Role.lead, pan: 0.15, rev: 0.35, echo: 0.2, gain: 3);
  t.part('organ', 'pipeOrgan', Role.pad, rev: 0.35, gain: 2);
  t.part('choir', 'choir', Role.pad, rev: 0.4, gain: 1);
  t.part('stacc', 'stringsStacc', Role.rhythm, rev: 0.2, gain: 2);
  t.part('gtr', 'lead', Role.rhythm, pan: 0.35, rev: 0.1, gain: 1, fx: [amp(drive: 6)]);
  t.part('gtr2', 'lead', Role.rhythm, pan: -0.4, rev: 0.1, gain: 1, fx: [amp(drive: 5, tone: 3600)]);
  t.part('bass', 'pickBass', Role.bass, rev: 0.03);
  t.part('timp', 'timpani', Role.perc, rev: 0.3, gain: 6);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.12, human: 2);
  const chA = 'Dm | Dm | Bb | C | Dm | Dm | Bb | A7';
  const chB = 'Gm | A7 | Dm | Dm/C | Bb | C | A7sus4 | A7';
  const chC = 'F | C | Dm | Bb | F | C | Gm | A7';
  const chD = 'Dm | Eb/D | Dm | Eb/D | Gm | A7 | Gm | A7';
  const tuneA = 'd5e d5e f5e d5e a5q g5e f5e | e5e d5e c5e d5h+e | d5e d5e f5e d5e bb5q a5e f5e | g5q e5q c5h | d5e d5e f5e d5e a5q g5e f5e | a5e c6e d6h. | d6q. c6e bb5q f5q | e5h a5h |';
  const tuneB = 'bb5h g5q d5q | c#6h a5q e5q | d6q. e6e f6h | a5h. d6q | d6h bb5q f5q | e6h c6q g5q | a5w | a5q g5q e5q c#5q |';
  const tuneC = 'c5q. f5e e5q f5q | g5h e5q c5q | f5q. a5e g5q f5q | d5h. f5q | a5q. c6e bb5q a5q | g5h c6h | bb5q. a5e g5q d5q | e5h. rq |';
  final ost = arp('0010201000102010', center: 53, vel: 0.75);
  final drive = drums({
    'k': 'x.x...x.x.x...x.',
    's': '....X.......X...',
    'h': 'x.x.x.x.x.x.x.x.',
  }, last: {
    'k': 'x.x...x.x.......',
    's': '....X.....x.xxXX',
    '1': '........x.......',
    '3': '.........x......',
  });
  final crash = drums({'c': 'X...............'}).bars(0, 1);
  t.section('intro', bars: 4, chords: 'Dm | Bb | Gm | A', {
    'organ': chords(center: 57, voices: 4, vel: 0.8),
    'choir': chords(center: 62, voices: 3, vel: 0.7).swell(0.6, 1.1),
    'timp': n('d2q rh. | bb2q rh. | g2q rq g2q rq | a2e a2e a2e a2e a2s a2s a2s a2s a2s a2s a2s a2s |').swell(0.7, 1.1),
    'bass': n('d1w | bb1w | g1w | a1w |'),
    'drums': drums({'c': 'x...............|x...............|x...............|................', 'g': 'x...............|x...............|x.......x.......|x...x...x...x...', 's': '................|................|................|ooooooooxxxxXXXX'}),
  });
  t.section('A', bars: 8, chords: chA, {
    'brass': n(tuneA),
    'stacc': ost,
    'gtr': power('x.xxx.xx', low: 38),
    'bass': bass('1.111.11'),
    'timp': n('d2q rh. | rw | bb2q rh. | c3q rh. | d2q rh. | rw | bb2q rh. | a2q rq a2q a2q |'),
    'drums': drive + crash,
  });
  t.section('A2', from: 'A', {
    'synth': n(tuneA),
    'gtr2': power('x.xxx.xx', low: 38),
    'organ': chords(center: 57, voices: 3, vel: 0.6),
  });
  t.section('B', bars: 8, chords: chB, {
    'violins': n(tuneB).dbl(-12, 0.7),
    'stacc': arp('0120012001200120', center: 55, vel: 0.7),
    'gtr': power('x-----x-x-------', low: 38),
    'gtr2': power('x-----x-x-------', low: 38),
    'bass': bass('1.11.151'),
    'drums': drums({
          'k': 'x..x..x...x..x..',
          's': '....X.......X...',
          'r': 'x.x.x.x.x.x.x.x.',
          'R': 'x.......x.......',
        }, last: {
          'k': 'x..x..x.........',
          's': '....X...xxxxXXXX',
        }) +
        crash,
  });
  t.section('C', bars: 8, chords: chC, {
    'brass': n(tuneC).oct(1),
    'synth': n(tuneC).oct(1),
    'choir': chords(center: 62, voices: 3, vel: 0.75),
    'organ': chords(center: 55, voices: 3, vel: 0.6),
    'stacc': ost,
    'gtr': power('x.xxx.xx', low: 38),
    'gtr2': power('x-x-x-x-', low: 38),
    'bass': bass('11811181'),
    'timp': n('f2q rh. | c3q rh. | d2q rh. | bb2q rh. | f2q rh. | c3q rh. | g2q rh. | a2q a2q a2e a2e a2e a2e |'),
    'drums': drive + crash,
  });
  t.section('D', bars: 8, chords: chD, {
    'box': n('a5e bb5e a5e g#5e a5h | bb5e c6e bb5e a5e bb5h | a5e bb5e a5e g#5e a5q d6q | g5e bb5e eb6e bb5e g5h | rw | rw | rw | rw |'),
    'brass': n('rw | rw | rw | rw | g5q. bb5e a5q g5q | a5h c#6h | bb5q. d6e c6q bb5q | a5h e6h |'),
    'organ': chords(center: 57, voices: 4, vel: 0.7).swell(0.7, 1.1),
    'stacc': arp('0.0.0.0.0.0.0.0.', center: 53, vel: 0.6).bars(0, 4) + arp('0010201000102010', center: 53).bars(4, 8).swell(0.5, 1.1),
    'bass': n('d1w | d1w | d1w | d1w |').bars(0, 4) + bass('11111111').bars(4, 8),
    'timp': n('d2q rh. | rw | d2q rh. | rw | g2q rh. | a2q rh. | g2q rq g2q rq | a2e a2e a2e a2e a2s a2s a2s a2s a2s a2s a2s a2s |'),
    'drums': drums({
      'k': 'x.........x.....|x.......x.......|x.........x.....|x.......x.......|x.......x.......|x.......x.......|x...x...x...x...|x.x.x.x.x.x.x.x.',
      's': '........X.......|........X.......|........X.......|........X.......|....X.......X...|....X.......X...|....X.......X...|ooooxxxxxxxxXXXX',
      'h': 'x...x...x...x...|x...x...x...x...|x...x...x...x...|x...x...x...x...|x.x.x.x.x.x.x.x.|x.x.x.x.x.x.x.x.|x.x.x.x.x.x.x.x.|................',
      'u': '................|................|................|................|................|................|..........x.....|................',
    }),
  });
  t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'C', 'D']);
  return t;
}

Track badge() {
  final t = Track('badge', 'The First Badge', 'badge won',
      bpm: 126, key: 'D major', group: 'jingles', hall: Hall(seconds: 2.4), tail: 3.5);
  t.part('brass', 'brass', Role.lead, rev: 0.3);
  t.part('violins', 'strings', Role.counter, rev: 0.35, gain: 1);
  t.part('choir', 'choir', Role.pad, rev: 0.45, gain: 2);
  t.part('harp', 'harp', Role.rhythm, pan: 0.3, rev: 0.35, gain: 1);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.part('timp', 'timpani', Role.perc, rev: 0.3, gain: 6);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.25, gain: -5);
  t.section('J', bars: 6, chords: 'D | Bm | G | A | D | D', {
    'brass': n('a4q. d5e c#5q d5q | f#5h d5q b4q | g5q. f#5e e5q d5q | e5q a5q c#6h | d6w | ~h. rq |').dbl(-12, 0.7),
    'violins': n('f#5w | f#5w | g5w | a5h e6h | [f#6 a5]w | ~h. rq |', vel: 0.7),
    'choir': chords(center: 62, voices: 3, vel: 0.7),
    'harp': n('rw | rw | rw | rw | d3s f#3s a3s d4s f#4s a4s d5s f#5s a5s d6s f#6s a6s d7q | rw |', vel: 0.7),
    'bass': bass('1---1---').bars(0, 4) + n('rw | rw | rw | rw | d2w | ~h. rq |'),
    'timp': n('d3q rh. | b2q rh. | g2q rh. | a2e a2e a2e a2e a2s a2s a2s a2s a2q | d3q rq d3h | rw |'),
    'drums': drums({'c': 'x...............|................|................|................|x...............|................', 's': '................|................|................|........xxxxXXXX|................|................'}),
  });
  t.form(intro: ['J']);
  return t;
}

Track ending() {
  final t = Track('ending', 'The Fog Lifts', 'ending of the demo',
      bpm: 88, key: 'D major', group: 'story', hall: Hall(seconds: 2.6));
  t.part('piano', 'piano', Role.lead, pan: -0.1, rev: 0.35);
  t.part('violins', 'strings', Role.lead, rev: 0.4, gain: 1);
  t.part('oboe', 'oboe', Role.lead, pan: 0.1, rev: 0.35, gain: -1);
  t.part('box', 'musicBox', Role.lead, pan: 0.15, rev: 0.45, echo: 0.15);
  t.part('horn', 'horn', Role.counter, pan: -0.2, rev: 0.4, gain: 2);
  t.part('choir', 'choir', Role.pad, rev: 0.5);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.4);
  t.part('harp', 'harp', Role.rhythm, pan: 0.3, rev: 0.35, gain: 1);
  t.part('keys', 'piano', Role.rhythm, pan: -0.25, rev: 0.3);
  t.part('bass', 'bass', Role.bass, rev: 0.05, gain: -1);
  t.part('timp', 'timpani', Role.perc, rev: 0.35, gain: 5);
  t.part('drums', 'kit:soft', Role.drums, rev: 0.25, gain: -5, human: 3);
  const chA = 'D | A/C# | Bm | F#m | G | Gm | D/A | A7sus4 A7';
  const chA2 = 'D | A/C# | Bm | F#m | G | Gm | D/A | A7 D';
  const chB = 'Bm | G | D | A | Bm | G | Em7 | A7sus4 A7';
  final beat = drums({'k': 'x.......x.x.....', 's': '....x.......x...', 'h': 'x.x.x.x.x.x.x.x.'}, last: {'k': 'x.......x.......', 's': '....x.......xxxx', '2': '..........x.....'});
  t.section('intro', bars: 4, chords: 'D | A/C# | Bm | A7sus4', {
    'piano': n('a4q. d5e c#5q d5q | e5h c#5q a4q | b4q. d5e f#5q e5q | e5w |'),
    'keys': chords(center: 57, voices: 3, vel: 0.5),
  });
  t.section('A', bars: 8, chords: chA, {
    'violins': n(townTuneA),
    'keys': arp('01213121', center: 57, vel: 0.6),
    'pad': chords(center: 62, voices: 3, vel: 0.55),
    'bass': bass('1---5---'),
  });
  t.section('A2', bars: 8, chords: chA2, {
    'violins': n(townTuneA2).dbl(12, 0.6),
    'horn': n('f#4w | e4w | d4h f#4h | c#4h. e4q | d4w | d4w | f#4h a4h | g4h f#4h |', vel: 0.65),
    'choir': chords(center: 62, voices: 3, vel: 0.65),
    'harp': arp('0123432101234321', center: 57, vel: 0.6),
    'keys': arp('01213121', center: 57, vel: 0.6),
    'bass': bass('1..15.3.'),
    'timp': n('d2q rh. | rw | rw | rw | g2q rh. | rw | a2q rh. | a2e a2e a2q d2h |', vel: 0.7),
    'drums': beat,
  });
  t.section('B', bars: 8, chords: chB, {
    'oboe': n(townTuneB),
    'pad': chords(center: 62, voices: 3, vel: 0.55),
    'harp': arp('01213121', center: 57, vel: 0.6),
    'bass': bass('1---5-1-'),
    'drums': drums({'k': 'x.........x.....', 's': '........o.......', 'h': 'x...x...x...x...'}),
  });
  t.section('C', bars: 8, chords: 'D | Bm | G | A', {
    'box': n('a5q. d6e c#6q d6q | f#6h d6h | b5q. a5e g5q b5q | a5h c#6h | a5q. d6e c#6q d6q | f#6h a6h | b6q. a6e g6q e6q | a6w |'),
    'horn': n('rw | rw | rw | rw | f#4w | f#4w | g4w | e4h a4h |', vel: 0.6),
    'pad': chords(center: 62, voices: 3, vel: 0.5),
    'keys': arp('0.1.2.1.', center: 57, vel: 0.5),
    'bass': bass('1-------'),
  });
  t.form(intro: ['intro'], loop: ['A', 'A2', 'B', 'A2', 'C']);
  return t;
}
