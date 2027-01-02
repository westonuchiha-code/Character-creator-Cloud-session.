/// More for the story: the professor, naming, tense and sad moments, the
/// journal's pages, the errand, two more kinds of Warden, and small jingles.
library;

import '../dsp.dart';
import '../score.dart';
import '../track.dart';
import 'road.dart';

Track professor() {
  final t = Track('professor', 'Hold On a Minute!', 'the professor (running to stop you)',
      bpm: 126, key: 'C major', group: 'story', hall: Hall(seconds: 1.3));
  t.part('bassoon', 'bassoon', Role.lead, pan: -0.05, rev: 0.25);
  t.part('clar', 'clarinet', Role.lead, pan: 0.1, rev: 0.25);
  t.part('pizz', 'pizz', Role.rhythm, pan: 0.3, rev: 0.25, gain: 3);
  t.part('marimba', 'marimba', Role.rhythm, pan: -0.3, rev: 0.2, gain: 1);
  t.part('bass', 'upright', Role.bass, rev: 0.05);
  t.part('drums', 'kit:soft', Role.drums, rev: 0.15, gain: -4, human: 3);
  final beat = drums({'k': 'x.......x.......', 'm': '....x.......x...', 'w': '..x...x...x..xx.', 'a': 'x.x.x.x.x.x.x.x.'});
  t.section('A', bars: 8, chords: 'C | C | F | G7 | C | A7 | Dm7 G7 | C', {
    'bassoon': n('g4e c5e e5e g5e e5q c5q | rq e5e g5e c6q g5q | a5e f5e c5e f5e a5q f5q | b4q d5q g5h | g4e c5e e5e g5e e5q c5q | rq c#5e e5e a5q g5q | f5q a5q b5q d6q | c6h. rq |').oct(-1),
    'pizz': chords(center: 62, voices: 3, rhythm: '.x.x.x.x', vel: 0.65, gate: 0.4),
    'bass': bass('1...5...'),
    'drums': beat,
  });
  t.section('B', bars: 8, chords: 'Am | Em | F | C | Am | Em | Dm7 | G7', {
    'clar': n('a5q c6q e6h | b5q g5q e5h | a5q. f5e c5q f5q | e5h. g5q | a5q c6q e6h | d6q b5q g5h | f5q a5q d6q. c6e | b5h. rq |'),
    'marimba': arp('01210121', center: 60, vel: 0.65),
    'pizz': chords(center: 62, voices: 3, rhythm: '..x...x.', vel: 0.6, gate: 0.4),
    'bass': bass('1..15.8.'),
    'drums': beat,
  });
  t.form(loop: ['A', 'B']);
  return t;
}

Track naming() {
  final t = Track('naming', 'What Was Your Name?', "naming yourself; the professor's welcome",
      bpm: 92, key: 'F major', group: 'story', hall: Hall(seconds: 1.8));
  t.part('vibes', 'vibes', Role.lead, pan: 0.1, rev: 0.35);
  t.part('flute', 'flute', Role.counter, pan: -0.15, rev: 0.3);
  t.part('keys', 'epiano', Role.rhythm, pan: -0.25, rev: 0.25, gain: 3);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.4, gain: -1);
  t.part('bass', 'upright', Role.bass, rev: 0.06);
  t.part('drums', 'kit:soft', Role.drums, rev: 0.2, gain: -7, human: 3);
  const ch = 'Fmaj7 | Em7 A7 | Dm7 | G7 | Bbmaj7 | Am7 | Gm7 | C7sus4 C7';
  t.section('A', bars: 8, chords: ch, {
    'vibes': n('a5q. c6e e6h | d6q b5q c#6h | f5q. a5e d6h | b5q. d6e f6h | d6q. f6e a6h | g6q e6q c6h | bb5q. d6e f6q d6q | c6h e6h |').oct(-1),
    'keys': chords(center: 60, voices: 4, rhythm: 'x.....x...x.....', vel: 0.55, gate: 0.9),
    'bass': bass('1.....5.'),
    'drums': drums({'k': 'x.........x.....', 'm': '........x.......', 'a': 'x.o.x.o.x.o.x.o.'}),
  });
  t.section('A2', from: 'A', {
    'flute': n('rw | rw | rh. a5q | b5h. rq | rw | rh. e6q | d6w | c6h bb5h |', vel: 0.6),
    'pad': chords(center: 64, voices: 3, vel: 0.5),
  });
  t.form(loop: ['A', 'A2']);
  return t;
}

Track rivalAppears() {
  final t = Track('rival_appears', 'Oh, It\'s You', 'the rival turns up',
      bpm: 92, key: 'C minor', group: 'jingles', swing: 0.09, swingUnit: 0.25, hall: Hall(seconds: 1.3), tail: 2.5);
  t.part('lead', 'squareLead', Role.lead, rev: 0.2, echo: 0.15);
  t.part('keys', 'epiano', Role.rhythm, rev: 0.2, gain: 3);
  t.part('bass', 'synthBass', Role.bass, rev: 0.02);
  t.part('drums', 'kit:hop', Role.drums, rev: 0.1);
  t.section('J', bars: 2, chords: 'Cm7 | Cm7', {
    'lead': n('$rivalLick | rq bb4e c5e eb5q c5q |'),
    'keys': n("rq [bb3 eb4 g4]q' rq [bb3 eb4 g4]q' | rh [bb3 d4 f4]q' [bb3 eb4 g4]q |"),
    'bass': n('c2q. c2e rq c2q | c2q rq bb1q c2q |'),
    'drums': drums({'k': 'x..x......x.x...|x..x......x...x.', 's': '....X.......X...|....X.......X.xx', 'h': 'x.xxx.xxx.xxx.xx'}),
  });
  t.form(intro: ['J']);
  return t;
}

Track tension() {
  final t = Track('tension', 'Something Is Wrong', 'a tense or mysterious moment',
      bpm: 76, key: 'D minor', group: 'story', hall: Hall(seconds: 3.0, damp: 4000));
  t.part('cello', 'cello', Role.lead, pan: -0.1, rev: 0.4);
  t.part('box', 'musicBox', Role.counter, pan: 0.25, rev: 0.5, echo: 0.3);
  t.part('piano', 'pianoOld', Role.rhythm, pan: 0.1, rev: 0.35, gain: 2);
  t.part('trem', 'stringsTrem', Role.pad, rev: 0.45, gain: 1);
  t.part('ooh', 'choirOoh', Role.pad, rev: 0.5, gain: -1);
  t.part('sub', 'subBass', Role.bass, rev: 0.05, gain: -4);
  t.part('timp', 'timpani', Role.perc, rev: 0.4, gain: 4);
  t.part('bell', 'bell', Role.perc, rev: 0.5, gain: 4);
  const ch = 'Dm | Dm | Eb/D | Dm | Dm | Bb/D | A7/C# | Dm';
  t.section('A', bars: 8, chords: ch, {
    'cello': n('a3e bb3e a3e g#3e a3h | f3h d3h | g3e bb3e eb4e bb3e g3h | a3w | a3e bb3e a3e g#3e a3q d4q | f4h d4h | e4q g4q c#4h | d4w |'),
    'piano': arp('0.1.2.1.', center: 45, vel: 0.6),
    'trem': chords(center: 62, voices: 3, vel: 0.5),
    'sub': bass('1-------'),
    'timp': n('d2q rq d2q rq | rw | d2q rq d2q rq | rw | d2q rq d2q rq | rw | a2q rq a2q rq | d2q rh. |', vel: 0.55),
    'bell': n('d3w | rw | rw | rw | rw | rw | rw | rw |'),
  });
  t.section('A2', from: 'A', {
    'box': n('rw | rh a5e bb5e a5q | rw | rh a5e g#5e a5q | rw | rh f6e d6e bb5q | rw | rh a5e bb5e a5q |', vel: 0.6),
    'ooh': chords(center: 57, voices: 3, vel: 0.55),
  });
  t.form(loop: ['A', 'A2']);
  return t;
}

Track memory() {
  final t = Track('memory', 'What the Fog Keeps', 'a quiet, sad moment',
      bpm: 72, key: 'B minor', group: 'story', hall: Hall(seconds: 2.6));
  t.part('piano', 'piano', Role.lead, pan: 0.05, rev: 0.4);
  t.part('left', 'piano', Role.rhythm, pan: -0.1, rev: 0.4, gain: 2);
  t.part('violin', 'violin', Role.counter, pan: 0.2, rev: 0.45);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.45);
  t.part('cello', 'cello', Role.bass, rev: 0.3, gain: -3);
  const ch = 'Bm | G | D | A/C# | Bm | G | Em | F#7';
  const tune = 'f#4q. b4e a4q b4q | d5h b4h | a4q. d5e f#5q e5q | e5h. c#5q | f#5q. e5e d5q b4q | b4h g4h | g4q b4q e5q d5q | c#5h a#4h |';
  t.section('A', bars: 8, chords: ch, {
    'piano': n(tune).oct(1),
    'left': arp('01213121', center: 52, vel: 0.55),
  });
  t.section('A2', bars: 8, chords: ch, {
    'piano': n(tune).oct(1),
    'left': arp('01213121', center: 52, vel: 0.55),
    'violin': n('rw | rh. d5q | f#5w | e5h. rq | rw | rh. b4q | e5w | f#5h e5h |', vel: 0.65),
    'pad': chords(center: 62, voices: 3, vel: 0.5),
    'cello': bass('1-------', low: 35),
  });
  t.form(loop: ['A', 'A2']);
  return t;
}

Track journalPages() {
  final t = Track('journal_pages', 'Pages', 'reading the journal; menus',
      bpm: 96, key: 'G major', group: 'story', hall: Hall(seconds: 1.8));
  t.part('glock', 'celesta', Role.lead, pan: 0.15, rev: 0.4, echo: 0.15);
  t.part('marimba', 'marimba', Role.rhythm, pan: -0.3, rev: 0.25, gain: 2);
  t.part('keys', 'epiano', Role.pad, pan: 0.25, rev: 0.25, gain: 3);
  t.part('bass', 'upright', Role.bass, rev: 0.05, gain: -1);
  t.part('drums', 'kit:soft', Role.perc, rev: 0.2, gain: 1, human: 3);
  t.section('A', bars: 8, chords: 'Gmaj7 | Cmaj7 | Em7 | D7sus4', {
    'glock': n('b5h d6h | e6h. g5q | g5h b5h | a5w | b5h d6h | e6q g6q e6h | d6h b5h | a5h. rq |'),
    'marimba': arp('0.12.1.2', center: 62, vel: 0.65),
    'keys': chords(center: 62, voices: 4, vel: 0.5),
    'bass': bass('1..1..5.'),
    'drums': drums({'a': 'x.o.x.o.x.o.x.o.', 'm': '........x.......'}),
  });
  t.form(loop: ['A']);
  return t;
}

Track errand() {
  final t = Track('errand', 'An Errand to Run', 'the first errand; walking with a purpose',
      bpm: 132, key: 'G major', group: 'roads', hall: Hall(seconds: 1.4));
  t.part('flute', 'flute', Role.lead, pan: 0.05, rev: 0.3);
  t.part('oboe', 'oboe', Role.lead, pan: -0.1, rev: 0.3, gain: -1);
  t.part('pizz', 'pizz', Role.rhythm, pan: 0.3, rev: 0.25, gain: 3);
  t.part('gtr', 'guitar', Role.rhythm, pan: -0.35, rev: 0.2, gain: 2);
  t.part('pad', 'horn', Role.pad, rev: 0.35);
  t.part('bass', 'upright', Role.bass, rev: 0.05);
  t.part('drums', 'kit:soft', Role.drums, rev: 0.15, gain: -3, human: 3);
  final beat = drums({'k': 'x.......x.x.....', 's': '....x.......x...', 'a': 'x.x.x.x.x.x.x.x.', 'b': '....x.......x...'});
  t.section('A', bars: 8, chords: 'G | D/F# | Em | C | G | D/F# | C D | G', {
    'flute': n('d5q g5e f#5e g5q b5q | a5q. f#5e d5h | g5q b5e a5e g5q e5q | e5q g5q c6h | d5q g5e f#5e g5q b5q | a5q. d6e a5h | c6q e6q d6q f#6q | g6h. rq |'),
    'pizz': chords(center: 62, voices: 3, rhythm: '.x.x.x.x', vel: 0.65, gate: 0.4),
    'gtr': arp('01210121', center: 57, vel: 0.65),
    'bass': bass('1...5...'),
    'drums': beat,
  });
  t.section('B', bars: 8, chords: 'Em | Bm | C | G/B | Am | Em | Am7 | D7', {
    'oboe': n('e5q g5q b5h | d6q b5q f#5h | e5q g5q c6q. b5e | d6h. b5q | c6q a5q e5h | b5q g5q e5h | c6q. b5e a5q e5q | f#5h a5h |'),
    'pad': chords(center: 57, voices: 3, vel: 0.55),
    'gtr': arp('01210121', center: 57, vel: 0.65),
    'pizz': chords(center: 62, voices: 3, rhythm: '..x...x.', vel: 0.6, gate: 0.4),
    'bass': bass('1..15.8.'),
    'drums': beat,
  });
  t.form(loop: ['A', 'B']);
  return t;
}

Track spottedMore(String kind) {
  if (kind == 'fancy') {
    final t = Track('spotted_fancy', 'I Beg Your Pardon (the fancy ones)', 'a Warden spots you: the rich and the proud',
        bpm: 132, key: 'Bb major', group: 'stings', hall: Hall(seconds: 1.6));
    t.part('harpsi', 'harpsichord', Role.lead, rev: 0.3, fx: [lowPass(6000)]);
    t.part('pizz', 'pizz', Role.rhythm, pan: 0.3, rev: 0.25, gain: 3);
    t.part('bass', 'cello', Role.bass, rev: 0.2, gain: -2);
    t.part('drums', 'kit:soft', Role.perc, rev: 0.2, gain: -3);
    t.section('hit', bars: 1, chords: 'F7', {
      'harpsi': n('f5s g5s f5s g5s f5s g5s f5s g5s a5e c6e eb6q |'),
      'pizz': n("[f3 a3 eb4]q' rh. |"),
      'bass': n('f2q rh. |'),
    });
    t.section('A', bars: 4, chords: 'Bb | F7 | Bb | F7', {
      'harpsi': n('bb4e d5e f5e bb5e a5q f5q | eb5e g5e a5e c6e bb5q a5q | bb4e d5e f5e bb5e d6q bb5q | c6q a5q f5h |'),
      'pizz': chords(center: 62, voices: 3, rhythm: '..x...x.', vel: 0.65, gate: 0.4),
      'bass': bass('1...5...', low: 34),
      'drums': drums({'b': '....x.......x...', 't': 'x.......x.......'}),
    });
    t.form(intro: ['hit'], loop: ['A']);
    return t;
  }
  final t = Track('spotted_young', 'Hey! You! (the young ones)', 'a Warden spots you: children',
      bpm: 150, key: 'C major', group: 'stings', hall: Hall(seconds: 1.2));
  t.part('marimba', 'marimba', Role.lead, rev: 0.25);
  t.part('glock', 'glock', Role.counter, pan: 0.3, rev: 0.3, gain: -2);
  t.part('pizz', 'pizz', Role.rhythm, pan: -0.3, rev: 0.25, gain: 3);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.part('drums', 'kit:soft', Role.drums, rev: 0.15, gain: -2, human: 3);
  t.section('hit', bars: 1, chords: 'G7', {
    'marimba': n('g5e b5e d6e f6e g6h |'),
    'glock': n('rh g6h |'),
    'bass': n('g1q rq g1h |'),
    'drums': drums({'p': 'x.......x.......', 'w': '....x.x.....x.x.'}),
  });
  t.section('A', bars: 4, chords: 'C | G7 | C | G7', {
    'marimba': n('c5e e5e g5e e5e c6q g5q | b4e d5e g5e d5e b5q g5q | c5e e5e g5e e5e c6q e6q | d6q b5q g5h |'),
    'glock': n('rh. e6q | rh. d6q | rh. g6q | rw |', vel: 0.6),
    'pizz': chords(center: 62, voices: 3, rhythm: '.x.x.x.x', vel: 0.6, gate: 0.4),
    'bass': bass('1.5.1.5.'),
    'drums': drums({'k': 'x.......x.......', 'm': '....x.......x...', 'w': '..x...x...x...xx', 'a': 'x.x.x.x.x.x.x.x.'}),
  });
  t.form(intro: ['hit'], loop: ['A']);
  return t;
}

Track restAtHome() {
  final t = Track('rest_at_home', 'Back in Your Own Bed', 'resting on your bed (healed at home)',
      bpm: 84, meter: 3, key: 'G major', group: 'jingles', hall: Hall(seconds: 2.2), tail: 3.5);
  t.part('box', 'musicBox', Role.lead, rev: 0.45);
  t.part('keys', 'epiano', Role.rhythm, rev: 0.25, gain: 3);
  t.section('J', bars: 4, chords: 'G | Em | D7 | G', {
    'box': n('d5q g5e f#5e g5q | b5h g5q | a5q c6e b5e a5q | g5h. |'),
    'keys': chords(center: 62, voices: 3, rhythm: '..x.x.', vel: 0.5, gate: 0.8).bars(0, 3) + n('rh. | rh. | rh. | [g3 b3 d4 g4]h. |', vel: 0.55),
  });
  t.form(intro: ['J']);
  return t;
}

Track phone() {
  final t = Track('phone', 'Mom Is Calling', 'the phone rings (Mom)',
      bpm: 120, key: 'C major', group: 'jingles', hall: Hall(seconds: 1.0), tail: 2.0);
  t.part('ring', 'celesta', Role.lead, rev: 0.2);
  t.part('ring2', 'squareLead', Role.counter, rev: 0.15, gain: -4);
  t.section('J', bars: 2, chords: 'C | C', {
    'ring': n('e6s g6s e6s g6s e6s g6s e6e rh | e6s g6s e6s g6s e6s g6s e6e rh |'),
    'ring2': n('e6s g6s e6s g6s e6s g6s e6e rh | e6s g6s e6s g6s e6s g6s e6e rh |', gate: 0.6),
  });
  t.form(intro: ['J']);
  return t;
}

/// The second road (out of the second town, toward the wood).
Track road2(bool night) {
  final t = night
      ? Track('road2_night', 'Past the Last Lamp', 'the second road, night',
          bpm: 96, key: 'E minor', group: 'roads', hall: Hall(seconds: 2.5))
      : Track('road2_day', 'Beyond Greywater', 'the second road, daytime',
          bpm: 118, key: 'E minor', group: 'roads', hall: Hall(seconds: 1.7));
  const chA = 'Em | D | C | D | Em | G | Am | B7';
  const chB = 'C | G/B | Am | Em | C | G/B | Am | B7sus4 B7';
  const tuneA = 'b4q. e5e d5q e5q | f#5h d5q a4q | g5q. e5e c5q e5q | f#5h. d5q | b4q. e5e d5q e5q | g5q. a5e b5h | c6q. b5e a5q e5q | f#5h d#5h |';
  const tuneB = 'e5q g5q c6h | d6q b5q g5h | c6q. b5e a5q e5q | g5h. e5q | e5q g5q c6h | d6q. e6e d6q b5q | c6q a5q e5q a5q | b5h d#6h |';
  if (night) {
    t.part('clar', 'clarinet', Role.lead, pan: 0.05, rev: 0.4);
    t.part('celesta', 'celesta', Role.lead, pan: 0.2, rev: 0.45, echo: 0.15);
    t.part('harp', 'harp', Role.rhythm, pan: -0.3, rev: 0.35, gain: 2);
    t.part('pad', 'stringsSlow', Role.pad, rev: 0.45);
    t.part('ooh', 'choirOoh', Role.pad, rev: 0.5, gain: -2);
    t.part('bass', 'upright', Role.bass, rev: 0.08, gain: -1);
    t.part('drums', 'kit:soft', Role.drums, rev: 0.25, gain: -8, human: 3);
    final beat = drums({'k': 'x.........x.....', 'm': '........x.......', 'h': 'x.o.x.o.x.o.x.o.'});
    t.section('A', bars: 8, chords: chA, {
      'clar': n(tuneA),
      'harp': arp('01213121', center: 55, vel: 0.65),
      'pad': chords(center: 62, voices: 3, vel: 0.5),
      'bass': bass('1-----5-'),
      'drums': beat,
    });
    t.section('B', bars: 8, chords: chB, {
      'celesta': n(tuneB),
      'harp': arp('0.1.2.1.', center: 55, vel: 0.6),
      'ooh': chords(center: 62, voices: 3, vel: 0.6),
      'bass': bass('1-------'),
    });
    t.section('A2', from: 'A', {
      'celesta': n('rw | rh. a5q | rw | rh a5q f#5q | rw | rh. d6q | rw | rh b5q f#5q |', vel: 0.55),
    });
    t.form(loop: ['A', 'B', 'A2', 'B']);
    return t;
  }
  t.part('violin', 'violin', Role.lead, pan: 0.05, rev: 0.35);
  t.part('oboe', 'oboe', Role.lead, pan: -0.1, rev: 0.3, gain: -1);
  t.part('violins', 'strings', Role.counter, rev: 0.35);
  t.part('gtr', 'steel', Role.rhythm, pan: -0.35, rev: 0.2, gain: 1);
  t.part('harp', 'harp', Role.rhythm, pan: 0.35, rev: 0.3);
  t.part('horns', 'horn', Role.pad, rev: 0.35, gain: 1);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.2, gain: -5, human: 3);
  final beat = drums({
    'k': 'x.....x.x.......',
    's': '....x.......x...',
    'h': 'x.xxx.xxx.xxx.xx',
  }, last: {
    'k': 'x.....x.x.......',
    's': '....x.......x.xx',
    'h': 'x.xxx.xxx.xx....',
  });
  t.section('intro', bars: 2, chords: 'Em | B7', {
    'gtr': chords(center: 57, voices: 4, rhythm: 'x.xxx.xx', vel: 0.65, gate: 0.8),
    'bass': bass('1...5...'),
  });
  t.section('A', bars: 8, chords: chA, {
    'violin': n(tuneA).oct(1),
    'gtr': chords(center: 57, voices: 4, rhythm: 'x.xxx.xx', vel: 0.65, gate: 0.8),
    'bass': bass('1..15.1.'),
    'drums': beat,
  });
  t.section('B', bars: 8, chords: chB, {
    'oboe': n(tuneB),
    'violins': n('g4w | g4w | e4w | g4h. rq | g4w | g4h b4h | a4w | b4h a4h |', vel: 0.65).oct(1),
    'harp': arp('01213121', center: 57, vel: 0.65),
    'gtr': chords(center: 57, voices: 4, rhythm: 'x...x.x.', vel: 0.6, gate: 0.8),
    'bass': bass('1...5.1.'),
    'drums': drums({'k': 'x.......x.......', 's': '....o.......o...', 'h': 'x.x.x.x.x.x.x.x.'}),
  });
  t.section('A2', from: 'A', {
    'violins': n(tuneA, vel: 0.65).oct(1),
    'horns': chords(center: 57, voices: 3, vel: 0.6),
  });
  t.form(intro: ['intro'], loop: ['A', 'B', 'A2', 'B']);
  return t;
}

/// The third town, where the gym stands.
Track town3(bool night) {
  final t = night
      ? Track('town3_night', 'Stonewick Sleeps', 'third town (the gym town), night',
          bpm: 76, key: 'D minor', group: 'towns', hall: Hall(seconds: 2.8))
      : Track('town3_day', 'Stonewick', 'third town (the gym town), daytime',
          bpm: 92, key: 'D minor', group: 'towns', hall: Hall(seconds: 1.8));
  const chA = 'Dm | C | Bb | C | Dm | F | Gm | A7';
  const chB = 'F | C | Dm | Am | Bb | F | Gm | A7sus4 A7';
  const tuneA = 'd5q f5q a5q. g5e | e5h c5h | d5q f5q bb5q. a5e | g5h. e5q | d5q f5q a5q. c6e | a5h f5h | bb5q. a5e g5q d5q | e5h c#5h |';
  const tuneB = 'c6q. a5e f5h | e5q g5q c6h | a5q. f5e d5h | e5q a5q c6h | d6q. bb5e f5q d6q | c6h a5h | bb5q a5q g5q d5q | e5h c#5h |';
  if (night) {
    t.part('ocarina', 'ocarina', Role.lead, pan: 0.05, rev: 0.45);
    t.part('vibes', 'vibes', Role.lead, pan: -0.1, rev: 0.4, echo: 0.12);
    t.part('harp', 'harp', Role.rhythm, pan: 0.3, rev: 0.4, gain: 2);
    t.part('pad', 'glass', Role.pad, rev: 0.5);
    t.part('bass', 'upright', Role.bass, rev: 0.08, gain: -2);
    t.part('bell', 'bell', Role.perc, pan: -0.3, rev: 0.6, gain: 2);
    t.part('shake', 'kit:soft', Role.perc, rev: 0.3, gain: -6, human: 3);
    final shake = drums({'a': 'x.o.x.o.x.o.x.o.', 'r': 'o.......o.......'});
    t.section('A', bars: 8, chords: chA, {
      'shake': shake,
      'ocarina': n(tuneA),
      'harp': arp('0.1.2.1.', center: 55, vel: 0.65),
      'pad': chords(center: 62, voices: 3, vel: 0.5),
      'bass': bass('1-------'),
      'bell': n('d3w | rw | rw | rw | rw | rw | rw | rw |', vel: 0.6),
    });
    t.section('B', bars: 8, chords: chB, {
      'shake': shake,
      'vibes': n(tuneB).oct(-1),
      'harp': arp('01213121', center: 55, vel: 0.6),
      'pad': chords(center: 62, voices: 3, vel: 0.5),
      'bass': bass('1-----5-'),
    });
    t.form(loop: ['A', 'B']);
    return t;
  }
  t.part('violin', 'violin', Role.lead, pan: 0.05, rev: 0.35);
  t.part('flute', 'flute', Role.lead, pan: -0.1, rev: 0.3);
  t.part('squeeze', 'organ', Role.pad, pan: 0.25, rev: 0.3, gain: -1);
  t.part('gtr', 'steel', Role.rhythm, pan: -0.35, rev: 0.2, gain: 2);
  t.part('zither', 'zither', Role.rhythm, pan: 0.35, rev: 0.3);
  t.part('bass', 'upright', Role.bass, rev: 0.05);
  t.part('drums', 'kit:soft', Role.drums, rev: 0.2, gain: -4, human: 3);
  final beat = drums({'k': 'x.......x.x.....', 'm': '....x.......x...', 'b': '..x...x...x...x.', 'W': '......x.......x.'});
  t.section('A', bars: 8, chords: chA, {
    'violin': n(tuneA),
    'gtr': arp('01213121', center: 55, vel: 0.7),
    'bass': bass('1...5...'),
    'drums': beat,
  });
  t.section('A2', from: 'A', {
    'squeeze': chords(center: 62, voices: 3, vel: 0.5),
    'zither': arp('..0...1...2...1.', center: 67, vel: 0.6),
  });
  t.section('B', bars: 8, chords: chB, {
    'flute': n(tuneB),
    'squeeze': chords(center: 62, voices: 3, vel: 0.5),
    'gtr': chords(center: 57, voices: 4, rhythm: 'x..x..x.', vel: 0.6, gate: 0.9),
    'bass': bass('1..15.8.'),
    'drums': beat,
  });
  t.form(loop: ['A', 'A2', 'B', 'A2']);
  return t;
}
