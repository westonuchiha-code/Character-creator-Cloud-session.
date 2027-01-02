/// Winning, losing, and the short tunes for things that happen.
library;

import '../dsp.dart';
import '../score.dart';
import '../track.dart';

Track winWild() {
  final t = Track('win_wild', 'Sent Packing', 'won against a wild one',
      bpm: 138, key: 'A major', group: 'fights', hall: Hall(seconds: 1.5));
  t.part('trumpet', 'trumpet', Role.lead, rev: 0.3);
  t.part('flute', 'flute', Role.lead, pan: -0.1, rev: 0.3);
  t.part('glock', 'glock', Role.counter, pan: 0.3, rev: 0.3, gain: -3);
  t.part('marimba', 'marimba', Role.rhythm, pan: -0.3, rev: 0.2, gain: 2);
  t.part('pizz', 'stringsStacc', Role.rhythm, pan: 0.25, rev: 0.25, gain: 1);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.18, gain: -4, human: 3);
  t.section('fanfare', bars: 2, chords: 'A | E7', {
    'trumpet': n('a4e c#5e e5e a5e c#6q. a5e | b5q g#5q e5h |'),
    'pizz': chords(center: 61, voices: 3, rhythm: 'x...x...|x.x.x---', vel: 0.8, gate: 0.6),
    'bass': n('a1h a1h | e1q e1q e1h |'),
    'drums': drums({'c': 'x...............|................', 'k': 'x.......x.......|x...x...x.......', 's': '................|....x...x.xxXXXX'}),
  });
  t.section('A', bars: 8, chords: 'A | F#m | D | E | A | F#m | D E | A', {
    'flute': n('c#6q. a5e e5q a5q | c#6q. a5e f#5h | d6q. b5e a5q f#5q | e5q g#5q b5h | c#6q. a5e e5q a5q | c#6q. e6e c#6h | d6q b5q b5q g#5q | a5h. rq |'),
    'glock': n('rw | rh a6q c#7q | rw | rh e6q g#6q | rw | rh a6q e6q | rw | rq e6q a6h |', vel: 0.6),
    'marimba': arp('01210121', center: 64),
    'pizz': chords(center: 61, voices: 3, rhythm: '.x.x.x.x', vel: 0.65, gate: 0.5),
    'bass': bass('1.5.1.5.'),
    'drums': drums({'k': 'x.......x.x.....', 's': '....x.......x...', 'h': 'x.x.x.x.x.x.x.x.', 'b': '....x.......x...'}),
  });
  t.form(intro: ['fanfare'], loop: ['A']);
  return t;
}

Track winWarden([bool leader = false]) {
  final t = leader
      ? Track('win_leader', 'The Hall Falls Silent', "won against the gym's leader",
          bpm: 138, key: 'D major', group: 'gym', transpose: -2, hall: Hall(seconds: 2.1))
      : Track('win_warden', 'The Road Is Yours', 'won against a Warden',
          bpm: 144, key: 'E major', group: 'fights', hall: Hall(seconds: 1.7));
  if (leader) {
    t.part('choir', 'choir', Role.pad, rev: 0.45, gain: 1);
    t.part('glock', 'glock', Role.counter, pan: 0.3, rev: 0.35, gain: -3);
  }
  t.part('trumpet', 'brass', Role.lead, rev: 0.3, gain: 1);
  t.part('violins', 'strings', Role.counter, rev: 0.35);
  t.part('horns', 'horn', Role.pad, pan: -0.2, rev: 0.35, gain: 2);
  t.part('stacc', 'stringsStacc', Role.rhythm, pan: 0.2, rev: 0.25, gain: 2);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.part('timp', 'timpani', Role.perc, rev: 0.3, gain: 5);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.18, gain: -3, human: 3);
  t.section('fanfare', bars: 2, chords: 'E | B7', {
    'trumpet': n('b4e e5e g#5e b5e e6h | d#6q b5q f#5h |').dbl(-12, 0.7),
    'horns': chords(center: 57, voices: 3, vel: 0.8),
    'choir': chords(center: 64, voices: 3, vel: 0.75),
    'timp': n('e2q rq e2e e2e e2q | b2q b2q b2e b2e b2e b2e |'),
    'bass': n('e1w | b1w |'),
    'drums': drums({'c': 'x...............|................', 's': '................|o.o.x.x.xxxxXXXX'}),
  });
  t.section('A', bars: 8, chords: 'E | C#m | A | B | E | C#m | A B | E', {
    'trumpet': n('b5q. e6e d#6q e6q | g#6h e6q c#6q | c#6q. e6e a5q c#6q | b5h. f#5q | b5q. e6e d#6q e6q | g#6q. f#6e e6h | a5q c#6q b5q d#6q | e6h. rq |').oct(-1),
    'violins': n('g#5w | e5w | e5w | d#5h f#5h | g#5w | g#5w | a5h f#5h | g#5h. rq |', vel: 0.65),
    'horns': chords(center: 57, voices: 3, vel: 0.6),
    'choir': chords(center: 64, voices: 3, vel: 0.65),
    'glock': n('rw | rh g#6q e6q | rw | rh b6q f#6q | rw | rh g#6q b6q | rw | rq b6q e7h |', vel: 0.6),
    'stacc': chords(center: 64, voices: 3, rhythm: '.x.x.x.x', vel: 0.7, gate: 0.5),
    'bass': bass('1...5.1.'),
    'timp': n('e2q rh. | rw | rw | b2q rh. | e2q rh. | rw | rw | e2q rq e2q rq |', vel: 0.7),
    'drums': drums({'k': 'x.......x.......', 's': 'o.oox.ooo.ooxooo', 'b': '....x.......x...'}, last: {'k': 'x.......x.......', 's': 'o.oox.ooxxooxxxx'}),
  });
  t.form(intro: ['fanfare'], loop: ['A']);
  return t;
}

Track _once(String id, String title, String use, double bpm, String key,
    {double hall = 1.8, double meter = 4}) =>
    Track(id, title, use, bpm: bpm, key: key, meter: meter, group: 'jingles', hall: Hall(seconds: hall), tail: 3.0);

Track lose() {
  final t = _once('lose', 'Lights Out', 'you lost', 66, 'D minor', hall: 2.6);
  t.part('piano', 'piano', Role.lead, rev: 0.4);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.45, gain: 2);
  t.part('cello', 'cello', Role.bass, rev: 0.3, gain: -2);
  t.section('J', bars: 5, chords: 'Dm | Bb | Gm | A | Dm', {
    'piano': n('a4q. d5e c5q d5q | f5h d5h | bb4q. a4e g4q bb4q | a4h c#5h | [d4 a4 d5]w |'),
    'pad': chords(center: 57, voices: 3, vel: 0.6),
    'cello': bass('1-------', low: 34),
  });
  t.form(intro: ['J']);
  return t;
}

Track caught() {
  final t = _once('caught', 'Got It!', 'something caught', 132, 'A major');
  t.part('glock', 'glock', Role.lead, pan: 0.15, rev: 0.35);
  t.part('brass', 'brass', Role.counter, rev: 0.3, gain: 3);
  t.part('harp', 'harp', Role.rhythm, pan: -0.25, rev: 0.35, gain: 2);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.2, gain: -5);
  t.section('J', bars: 2, chords: 'A | A', {
    'glock': n('e5e a5e c#6e e6e a6q. e6e | a6h. rq |').oct(1),
    'brass': n('[a3 c#4 e4]q rq [a3 c#4 e4]q. [a3 c#4 e4]e | [a3 e4 a4]h. rq |'),
    'harp': n('a3s c#4s e4s a4s c#5s e5s a5s c#6s e6h | rw |'),
    'bass': n('a1q rq a1q. a1e | a1h. rq |'),
    'drums': drums({'b': 'x...x...x.....x.|x...............', 'c': '................|x...............', 'k': 'x.......x.....x.|x...............'}),
  });
  t.form(intro: ['J']);
  return t;
}

Track levelUp() {
  final t = _once('level_up', 'One Higher', 'level up', 150, 'C major');
  t.part('celesta', 'celesta', Role.lead, pan: 0.1, rev: 0.35);
  t.part('flute', 'flute', Role.lead, pan: -0.1, rev: 0.3, gain: -2);
  t.part('pizz', 'pizz', Role.rhythm, rev: 0.3, gain: 3);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.section('J', bars: 2, chords: 'C F | G C', {
    'celesta': n('g5e c6e e6e g6e a6q f6q | g6q b6q c7h |'),
    'flute': n('g5e c6e e6e g6e a6q f6q | g6q b6q c7h |').oct(-1),
    'pizz': chords(center: 60, voices: 3, rhythm: 'x...x...', vel: 0.8, gate: 0.7),
    'bass': bass('1...1...'),
  });
  t.form(intro: ['J']);
  return t;
}

Track newMove() {
  final t = _once('new_move', 'A New Trick', 'a new move learned', 120, 'G major');
  t.part('marimba', 'marimba', Role.lead, pan: -0.1, rev: 0.3);
  t.part('glock', 'glock', Role.lead, pan: 0.2, rev: 0.35, gain: -2);
  t.part('keys', 'epiano', Role.rhythm, rev: 0.25, gain: 3);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.section('J', bars: 2, chords: 'G | G', {
    'marimba': n('g5s b5s d6s g6s b6q rq d6e g6e | b6h. rq |').oct(-1),
    'glock': n('g5s b5s d6s g6s b6q rq d6e g6e | b6h. rq |'),
    'keys': n('[g3 b3 d4]q rq [a3 c4 e4]q [b3 d4 g4]q~h. rq |'.replaceAll('~h. rq |', ' | [b3 d4 g4]h. rq |')),
    'bass': n('g1q rq a1q b1q | g1h. rq |'),
  });
  t.form(intro: ['J']);
  return t;
}

Track evolving() {
  final t = Track('changing_form', 'Something Is Happening', 'a monster is changing form',
      bpm: 140, key: 'A minor', group: 'story', hall: Hall(seconds: 2.2));
  t.part('celesta', 'celesta', Role.lead, pan: 0.15, rev: 0.4, echo: 0.15);
  t.part('harp', 'harp', Role.rhythm, pan: -0.25, rev: 0.35, gain: 2);
  t.part('trem', 'stringsTrem', Role.pad, rev: 0.4, gain: 2);
  t.part('choir', 'choir', Role.pad, rev: 0.5);
  t.part('bass', 'synthBass', Role.bass, rev: 0.03, gain: -2);
  t.part('timp', 'timpani', Role.perc, rev: 0.3, gain: 6);
  t.part('drums', 'kit:rock', Role.perc, rev: 0.3, gain: 3);
  const ch = 'Am | Am/G | Fmaj7 | E7';
  t.section('A', bars: 4, chords: ch, {
    'celesta': arp('0123012301230123', center: 72, vel: 0.75),
    'harp': arp('0.2.1.3.', center: 60, vel: 0.65),
    'trem': chords(center: 57, voices: 3, vel: 0.6).swell(0.7, 1),
    'bass': bass('11111111'),
    'timp': n('a2q rq a2q rq | g2q rq g2q rq | f2q rq f2q rq | e2q rq e2e e2e e2q |', vel: 0.7),
  });
  t.section('A2', bars: 4, chords: ch, {
    'celesta': arp('0123432101234321', center: 76, vel: 0.8),
    'harp': arp('01230123', center: 60, vel: 0.7),
    'trem': chords(center: 64, voices: 3, vel: 0.7).swell(0.8, 1.1),
    'choir': chords(center: 60, voices: 3, vel: 0.65).swell(0.7, 1.1),
    'bass': bass('11111111'),
    'timp': n('a2q a2q a2q a2q | g2q g2q g2q g2q | f2q f2q f2q f2q | e2e e2e e2e e2e e2s e2s e2s e2s e2s e2s e2s e2s |', vel: 0.75),
    'drums': drums({'u': '................|................|................|x...............'}),
  });
  t.form(loop: ['A', 'A2']);
  return t;
}

Track evolved() {
  final t = _once('changed_form', 'Look at You Now', 'the monster has changed form', 132, 'A major', hall: 2.2);
  t.part('brass', 'brass', Role.lead, rev: 0.3);
  t.part('violins', 'strings', Role.counter, rev: 0.35, gain: 1);
  t.part('choir', 'choir', Role.pad, rev: 0.45, gain: 2);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.part('timp', 'timpani', Role.perc, rev: 0.3, gain: 6);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.25, gain: -5);
  t.section('J', bars: 4, chords: 'A | D E | A | A', {
    'brass': n('a4e a4e c#5e e5e a5q. c#6e | d6q f#6q e6q g#6q | a6w | ~h. rq |').oct(-1).dbl(12, 0.6),
    'violins': n('rw | a5h b5h | c#6w | ~h. rq |'),
    'choir': chords(center: 61, voices: 3, vel: 0.7),
    'bass': n('a1h. a1q | d2h e2h | a1w | ~h. rq |'),
    'timp': n('a2q rq a2q. a2e | d3q rq e3q e3q | a2e a2e a2e a2e a2h | rw |'),
    'drums': drums({'c': 'x...............|................|x...............|................', 's': '................|........xxxxXXXX|................|................'}),
  });
  t.form(intro: ['J']);
  return t;
}

Track itemFound() {
  final t = _once('item_found', 'Finders Keepers', 'item found', 144, 'F major');
  t.part('glock', 'glock', Role.lead, pan: 0.1, rev: 0.35);
  t.part('pizz', 'pizz', Role.rhythm, rev: 0.3, gain: 3);
  t.section('J', bars: 1, chords: 'F', {
    'glock': n('c6s f6s a6s c7s f7q rh |'),
    'pizz': n("[f3 a3 c4]q' [f3 c4 f4]q' rh |"),
  });
  t.form(intro: ['J']);
  return t;
}

Track healed() {
  final t = _once('healed', 'All Better', 'healed', 100, 'C major', hall: 2.2);
  t.part('celesta', 'celesta', Role.lead, pan: 0.1, rev: 0.4);
  t.part('harp', 'harp', Role.rhythm, pan: -0.25, rev: 0.4, gain: 2);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.45);
  t.section('J', bars: 3, chords: 'C | F | C', {
    'celesta': n('e5e g5e c6e e6e g6h | a6e f6e c6e a5e f5h | e5q g5q c6h |'),
    'harp': arp('01230123', center: 55, vel: 0.65).bars(0, 2) + n('rw | rw | [c3 g3 e4 c5]w |'),
    'pad': chords(center: 60, voices: 3, vel: 0.55),
  });
  t.form(intro: ['J']);
  return t;
}

Track keyItem() {
  final t = _once('key_item', 'This Matters', 'got something important', 126, 'D major', hall: 2.0);
  t.part('brass', 'brass', Role.lead, rev: 0.3);
  t.part('violins', 'strings', Role.counter, rev: 0.35, gain: 1);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.part('timp', 'timpani', Role.perc, rev: 0.3, gain: 5);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.25, gain: -6);
  t.section('J', bars: 3, chords: 'D | G A | D', {
    'brass': n('a4e d5e f#5e a5e d6q. a5e | b5q d6q c#6q e6q | d6w |').oct(-1).dbl(12, 0.6),
    'violins': n('f#5w | g5h a5h | [f#5 a5]w |'),
    'bass': n('d2h. d2q | g1h a1h | d2w |'),
    'timp': n('d3q rh. | rh a2q a2q | d3w |'),
    'drums': drums({'c': '................|................|x...............', 's': '................|........xxxxXXXX|................'}),
  });
  t.form(intro: ['J']);
  return t;
}

Track journal() {
  final t = _once('journal', 'The Journal', 'journal received', 120, 'D major', hall: 2.2);
  t.part('trumpet', 'trumpet', Role.lead, rev: 0.3);
  t.part('violins', 'strings', Role.counter, rev: 0.35, gain: 1);
  t.part('horns', 'horn', Role.pad, pan: -0.2, rev: 0.35, gain: 2);
  t.part('harp', 'harp', Role.rhythm, pan: 0.3, rev: 0.35, gain: 1);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.part('timp', 'timpani', Role.perc, rev: 0.3, gain: 5);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.25, gain: -6);
  t.section('J', bars: 6, chords: 'D | A/C# | Bm7 | G | Asus4 A | D', {
    'trumpet': n('a4q. d5e c#5q d5q | e5h c#5q a4q | b4q. d5e f#5q a5q | b5h g5q b5q | a5h c#6h | d6w |'),
    'violins': n('f#5w | e5w | d5w | d5h g5h | e5h e5h | [f#5 a5]w |', vel: 0.7),
    'horns': chords(center: 57, voices: 3, vel: 0.6),
    'harp': arp('01213121', center: 62, vel: 0.6).bars(0, 5),
    'bass': bass('1---5---').bars(0, 5) + n('rw | rw | rw | rw | rw | d2w |'),
    'timp': n('d3q rh. | rw | rw | rw | a2e a2e a2e a2e a2s a2s a2s a2s a2q | d3w |'),
    'drums': drums({'c': '................|................|................|................|................|x...............'}),
  });
  t.form(intro: ['J']);
  return t;
}

Track surprise() {
  final t = _once('surprise', 'What Was That?', 'a sudden surprise', 140, 'B diminished', hall: 1.8);
  t.part('stacc', 'stringsStacc', Role.lead, rev: 0.35);
  t.part('brass', 'brass', Role.counter, rev: 0.3, gain: 2);
  t.part('timp', 'timpani', Role.perc, rev: 0.35, gain: 6);
  t.part('drums', 'kit:rock', Role.drums, rev: 0.3, gain: -4);
  t.section('J', bars: 1, chords: 'Bdim7', {
    'stacc': n("[b3 d4 f4 ab4]e' re [b4 d5 f5 ab5]q! rh |"),
    'brass': n('re re [d4 f4 ab4 b4]q! rh |'),
    'timp': n('b2e re b2q rh |'),
    'drums': drums({'C': '....x...........', 'k': 'x...x...........'}),
  });
  t.form(intro: ['J']);
  return t;
}

Track nightfall() {
  final t = _once('nightfall', 'Night Comes On', 'day turns to night', 72, 'D major to B minor', hall: 2.6);
  t.part('celesta', 'celesta', Role.lead, pan: 0.1, rev: 0.45);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.45, gain: 2);
  t.part('harp', 'harp', Role.rhythm, pan: -0.2, rev: 0.4, gain: 1);
  t.section('J', bars: 3, chords: 'D | A | Bm', {
    'celesta': n('f#6e d6e a5e f#5e d5h | e6e c#6e a5e e5e c#5h | b4w |'),
    'pad': chords(center: 59, voices: 3, vel: 0.55),
    'harp': n('rw | rw | [b2 f#3 d4 b4]w |'),
  });
  t.form(intro: ['J']);
  return t;
}

Track daybreak() {
  final t = _once('daybreak', 'First Light', 'night turns to day', 84, 'D major', hall: 2.2);
  t.part('flute', 'flute', Role.lead, pan: -0.1, rev: 0.4);
  t.part('glock', 'glock', Role.counter, pan: 0.25, rev: 0.4, gain: -2);
  t.part('pad', 'stringsSlow', Role.pad, rev: 0.45, gain: 2);
  t.part('harp', 'harp', Role.rhythm, pan: 0.2, rev: 0.4, gain: 1);
  t.section('J', bars: 3, chords: 'D | A | D', {
    'flute': n('d5e f#5e a5e d6e f#6h | e5e a5e c#6e e6e a6h | d6w |').swell(0.8, 1.1),
    'glock': n('rh f#6h | rh a6h | [d6 a6 d7]w |', vel: 0.6),
    'pad': chords(center: 62, voices: 3, vel: 0.55).swell(0.7, 1.1),
    'harp': n('rw | rw | d3s a3s d4s f#4s a4s d5s f#5s a5s d6h |'),
  });
  t.form(intro: ['J']);
  return t;
}

Track gift() {
  final t = _once('gift', 'For You', 'someone gives you something', 126, 'Eb major');
  t.part('celesta', 'celesta', Role.lead, pan: 0.1, rev: 0.35);
  t.part('pizz', 'pizz', Role.rhythm, rev: 0.3, gain: 3);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.section('J', bars: 2, chords: 'Eb | Eb', {
    'celesta': n('bb5e eb6e g6e bb6e g6q eb6q | bb6h. rq |'),
    'pizz': n("[eb3 g3 bb3]q' rq [ab3 c4 eb4]q' [bb3 d4 f4]q' | [eb3 bb3 g4]h. rq |"),
    'bass': n('eb2q rq ab1q bb1q | eb2h. rq |'),
  });
  t.form(intro: ['J']);
  return t;
}

Track saved() {
  final t = _once('saved', 'Written Down', 'the game is saved', 120, 'C major', hall: 1.4);
  t.part('celesta', 'celesta', Role.lead, rev: 0.35);
  t.part('keys', 'epiano', Role.rhythm, rev: 0.25, gain: 3);
  t.section('J', bars: 1, chords: 'C', {
    'celesta': n('g5e c6e e6q rh |'),
    'keys': n('[c3 g3 e4]h rh |', vel: 0.6),
  });
  t.form(intro: ['J']);
  return t;
}

Track solved() {
  final t = _once('solved', 'That Did It', 'a puzzle solved, a way opens', 132, 'A major');
  t.part('marimba', 'marimba', Role.lead, pan: -0.1, rev: 0.3);
  t.part('glock', 'glock', Role.lead, pan: 0.2, rev: 0.35, gain: -2);
  t.part('pizz', 'pizz', Role.rhythm, rev: 0.3, gain: 3);
  t.part('bass', 'bass', Role.bass, rev: 0.05);
  t.section('J', bars: 2, chords: 'A | A', {
    'marimba': n('a4s b4s c#5s e5s a5q rq e5e a5e | c#6h. rq |'),
    'glock': n('a5s b5s c#6s e6s a6q rq e6e a6e | c#7h. rq |'),
    'pizz': n("[a3 c#4 e4]q' rq [d4 f#4 a4]q' [e4 g#4 b4]q' | [a3 e4 c#5]h. rq |"),
    'bass': n('a1q rq d2q e2q | a1h. rq |'),
  });
  t.form(intro: ['J']);
  return t;
}
