// Spotted marks: what shows over someone's head the moment they see you
// (and a few for when they lose you, or when someone turns up). One table,
// a row a mark; each row names its flipbooks (spotted_marks_art.dart) and
// small tracks for what goes with them: the mark's pop and settle, the
// person's start, a ring on the ground, a short freeze of the picture, a
// nudge of the camera. Plain data, written as one JSON file
// ([spottedMarksFile]) that says everything a game needs: nothing of a
// mark is only in code. No sound.
import 'dart:convert';
import 'dart:typed_data';

import 'png.dart';
import 'render.dart' show FxImage;
import 'spotted_marks_art.dart';

/// A value over a mark's seconds: (time, value) keys, straight lines
/// between them, held before the first and after the last.
typedef SpottedTrack = List<(double, double)>;

List<List<double>> _keys(SpottedTrack k) => [
  for (final (t, v) in k) [t, v],
];

String _hex(int c) => '#${c.toRadixString(16).padLeft(8, '0').toUpperCase()}';

/// One flipbook of a mark.
class SpottedPart {
  const SpottedPart(
    this.effect, {
    this.at = 0,
    this.until,
    this.tint = 0xFFFFFFFF,
    this.above = 0.12,
    this.size = const [(0, 1)],
    this.tilt = const [(0, 0)],
    this.rise = const [(0, 0)],
    this.slide = const [(0, 0)],
  });

  /// A [spottedBooks] name.
  final String effect;

  /// When it starts, in the mark's seconds, and when it is taken away
  /// (null: with the mark).
  final double at;
  final double? until;

  /// The colour it is drawn in (multiplied into its pixels).
  final int tint;

  /// How far over the top of the head its lower edge is, metres (one on
  /// the ground: how far over the ground).
  final double above;

  /// How big it is, over its own size; degrees it is turned (anticlockwise,
  /// about its middle); metres it is lifted; metres it is moved to the
  /// right as the camera sees it.
  final SpottedTrack size, tilt, rise, slide;

  SpottedBook get book => spottedBooks.firstWhere((b) => b.name == effect);

  Map<String, Object?> toJson(double seconds) => {
    'effect': effect,
    'where': book.ground ? 'ground' : 'head',
    'at': at,
    'until': until ?? seconds,
    'tint': _hex(tint),
    'above': above,
    'tracks': {
      'size': _keys(size),
      'tilt': _keys(tilt),
      'rise': _keys(rise),
      'slide': _keys(slide),
    },
  };
}

/// A mark: one row of the table.
class SpottedMark {
  const SpottedMark({
    required this.name,
    required this.what,
    required this.who,
    required this.seconds,
    required this.colour,
    required this.parts,
    this.kind = 'spotted',
    this.time = const ['day', 'night'],
    this.mood = const [],
    this.hop = const [(0, 0)],
    this.lean = const [(0, 0)],
    this.freeze = const [],
    this.zoom = const [(0, 1)],
    this.jolt = const [(0, 0)],
  });

  final String name;

  /// What is seen, in a sentence.
  final String what;

  /// `spotted` (they see you), `lost` (they have lost you) or `appears`
  /// (someone turns up).
  final String kind;

  /// Whom it suits: `warden` (an ordinary one), `rival`, `gymLeader`,
  /// `sneaky`, `creepy`, `rare`.
  final List<String> who;

  /// When it suits: `day`, `night`.
  final List<String> time;

  /// Its flavour, for a game that picks by it.
  final List<String> mood;

  /// How long it is there.
  final double seconds;

  /// Its main colour (for a game's own light or text to match).
  final int colour;
  final List<SpottedPart> parts;

  /// The person: metres their feet leave the ground, and degrees they
  /// lean back from what they look at.
  final SpottedTrack hop, lean;

  /// (When, for how long): the rest of the picture stands still.
  final List<(double, double)> freeze;

  /// The camera: its field of view times this, and degrees it shakes by.
  final SpottedTrack zoom, jolt;

  Map<String, SpottedTrack> get tracks => {
    'hop': hop,
    'lean': lean,
    'zoom': zoom,
    'jolt': jolt,
  };

  Map<String, Object?> toJson() => {
    'name': name,
    'what': what,
    'kind': kind,
    'suits': {'who': who, 'time': time, 'mood': mood},
    'seconds': seconds,
    'colour': _hex(colour),
    'parts': [for (final p in parts) p.toJson(seconds)],
    'person': {
      'tracks': {'hop': _keys(hop), 'lean': _keys(lean)},
    },
    'picture': {
      'freeze': [
        for (final (at, long) in freeze) [at, long],
      ],
      'tracks': {'zoom': _keys(zoom), 'jolt': _keys(jolt)},
    },
  };
}

// How a mark comes: small, too big, a little small, itself; and goes.
SpottedTrack _pop(double seconds, {double big = 1.3, double from = 0.35}) => [
  (0, from),
  (0.07, big),
  (0.14, 0.93),
  (0.21, 1),
  (seconds - 0.08, 1),
  (seconds, 0.2),
];

// A start: up off their heels and down again.
const SpottedTrack _start = [
  (0, 0),
  (0.07, 0.11),
  (0.16, 0),
  (0.22, 0.025),
  (0.28, 0),
];
const SpottedTrack _bigStart = [
  (0, 0),
  (0.09, 0.2),
  (0.2, 0),
  (0.27, 0.04),
  (0.34, 0),
];
const SpottedTrack _leanBack = [(0, 0), (0.08, 7), (0.3, 2), (0.5, 0)];

/// The marks.
final spottedMarks = <SpottedMark>[
  SpottedMark(
    name: 'spray',
    what:
        'A fat bar and a dot are sprayed over their head in three goes of '
        'the can, lime on black, and the wet paint runs.',
    who: const ['warden'],
    mood: const ['street', 'loud'],
    seconds: 0.9,
    colour: 0xFFC8FF2A,
    parts: [
      SpottedPart(
        'spotted_spray',
        size: _pop(0.9),
        tilt: const [(0, -14), (0.08, 9), (0.16, -4), (0.24, 0)],
      ),
      const SpottedPart(
        'spotted_ring_spray',
        at: 0.04,
        until: 0.54,
        tint: 0xFFC8FF2A,
        above: 0.03,
      ),
    ],
    hop: _start,
    lean: _leanBack,
    jolt: const [(0, 0), (0.05, 0.5), (0.2, 0)],
  ),
  SpottedMark(
    name: 'eye',
    what:
        'A slit with thorn lashes snaps open into a staring eye; it looks '
        'left, right, finds you, the pupil shrinks to a pinprick and it '
        'weeps ink. A broken ring closes in on the ground.',
    who: const ['sneaky', 'creepy', 'warden'],
    mood: const ['creepy', 'quiet'],
    seconds: 0.9,
    colour: 0xFFB7E61E,
    parts: [
      const SpottedPart(
        'spotted_eye',
        size: [
          (0, 0.8),
          (0.1, 1.22),
          (0.18, 0.97),
          (0.25, 1),
          (0.82, 1),
          (0.9, 0.2),
        ],
        rise: [(0, -0.06), (0.1, 0.05), (0.2, 0)],
      ),
      const SpottedPart(
        'spotted_ring_lock',
        until: 0.7,
        tint: 0xFFD8FF70,
        above: 0.03,
      ),
    ],
    hop: const [(0, 0)],
    lean: const [(0, 0), (0.25, -5), (0.9, -5)],
    zoom: const [(0, 1), (0.25, 0.965), (0.8, 0.965), (0.9, 1)],
  ),
  SpottedMark(
    name: 'scratch',
    what:
        'A jagged stroke is gouged down through the air, raw red with a '
        'pale cut in it, and a small cross under it; chips fly off.',
    who: const ['rival', 'warden'],
    mood: const ['angry', 'fast'],
    seconds: 0.85,
    colour: 0xFFD4142C,
    parts: [
      SpottedPart(
        'spotted_scratch',
        size: _pop(0.85, big: 1.38, from: 0.7),
        slide: const [(0, 0.1), (0.05, -0.07), (0.1, 0.04), (0.15, 0)],
      ),
      const SpottedPart(
        'spotted_ring_crack',
        at: 0.05,
        until: 0.75,
        tint: 0xFFFFC8B8,
        above: 0.03,
      ),
    ],
    hop: _bigStart,
    lean: const [(0, 0), (0.1, -9), (0.4, -3), (0.6, 0)],
    freeze: const [(0.1, 0.06)],
    jolt: const [(0, 0), (0.04, 1.1), (0.26, 0)],
  ),
  SpottedMark(
    name: 'flash',
    what:
        'A flashbulb goes off over them, white to the edges, and leaves a '
        'dark blot with a tall hard glint flickering in it.',
    who: const ['warden', 'rare'],
    time: const ['night', 'day'],
    mood: const ['bright', 'sudden'],
    seconds: 0.8,
    colour: 0xFF35E6FF,
    parts: [
      const SpottedPart(
        'spotted_flash',
        size: [
          (0, 1.5),
          (0.1, 1.7),
          (0.16, 1.05),
          (0.22, 1),
          (0.72, 1),
          (0.8, 0.2),
        ],
        above: 0.08,
      ),
      const SpottedPart(
        'spotted_ring_spray',
        until: 0.5,
        above: 0.03,
        size: [(0, 1.3)],
      ),
    ],
    hop: _start,
    lean: _leanBack,
    freeze: const [(0.05, 0.05)],
    zoom: const [(0, 1), (0.05, 1.03), (0.2, 1)],
  ),
  SpottedMark(
    name: 'stitched',
    what:
        'On a frayed dark patch a needle sews a bar of four crosses, top '
        'to bottom, and a red button under it; the loose thread swings.',
    who: const ['creepy', 'gymLeader', 'warden'],
    mood: const ['creepy', 'doll'],
    seconds: 0.9,
    colour: 0xFFF2EAD0,
    parts: [
      const SpottedPart(
        'spotted_stitched',
        size: [(0, 0.9), (0.06, 1.12), (0.12, 1), (0.82, 1), (0.9, 0.2)],
        // (Each stitch pulls it.)
        tilt: [(0, 5), (0.05, -5), (0.1, 5), (0.15, -4), (0.2, 3), (0.3, 0)],
      ),
    ],
    hop: const [(0, 0), (0.2, 0), (0.26, 0.07), (0.34, 0)],
    lean: const [(0, 0), (0.1, 3), (0.2, -3), (0.3, 0)],
  ),
  SpottedMark(
    name: 'cracked',
    what:
        'The air over them breaks like a pane: a white star of cracks with '
        'a web between, a piece drops out and leaves a black hole; the '
        'ground cracks under them.',
    who: const ['gymLeader', 'rare', 'warden'],
    mood: const ['hard', 'cold'],
    seconds: 0.9,
    colour: 0xFFBFEFFF,
    parts: [
      SpottedPart('spotted_cracked', size: _pop(0.9, big: 1.45, from: 0.6)),
      const SpottedPart(
        'spotted_ring_crack',
        until: 0.8,
        tint: 0xFFBFEFFF,
        above: 0.03,
        size: [(0, 1.15)],
      ),
    ],
    hop: _start,
    lean: _leanBack,
    freeze: const [(0.03, 0.07)],
    zoom: const [(0, 1), (0.04, 0.95), (0.3, 1)],
    jolt: const [(0, 0), (0.03, 1.4), (0.3, 0)],
  ),
  SpottedMark(
    name: 'crown',
    what:
        'A crown of thorns is sprayed in gold through a stencil, left to '
        'right; its tips light up one after the other and the gold runs.',
    who: const ['gymLeader'],
    mood: const ['proud', 'street'],
    seconds: 0.9,
    colour: 0xFFFFB81C,
    parts: [
      const SpottedPart(
        'spotted_crown',
        size: [
          (0, 1),
          (0.16, 1),
          (0.22, 1.18),
          (0.3, 1),
          (0.82, 1),
          (0.9, 0.2),
        ],
        rise: [(0, 0.16), (0.14, 0.16), (0.22, -0.04), (0.3, 0)],
        above: 0.06,
      ),
      const SpottedPart(
        'spotted_ring_spray',
        at: 0.2,
        until: 0.7,
        tint: 0xFFFFB81C,
        above: 0.03,
      ),
    ],
    // (They do not start: they straighten.)
    lean: const [(0, 0), (0.3, -4), (0.9, -4)],
    zoom: const [(0, 1), (0.3, 0.96), (0.8, 0.96), (0.9, 1)],
  ),
  SpottedMark(
    name: 'record',
    what:
        'A record going round over their head is stopped dead: the needle '
        'skids across it in a jagged pale cut, with sparks.',
    who: const ['rival', 'warden'],
    mood: const ['street', 'funny'],
    seconds: 0.85,
    colour: 0xFFFF2E88,
    parts: [
      const SpottedPart(
        'spotted_record',
        size: [
          (0, 0.5),
          (0.08, 1.05),
          (0.2, 1),
          (0.21, 1.25),
          (0.3, 1),
          (0.77, 1),
          (0.85, 0.2),
        ],
        // (It is jerked back with the needle.)
        tilt: [(0, 0), (0.2, 0), (0.22, 16), (0.32, -4), (0.4, 0)],
      ),
    ],
    hop: const [(0, 0), (0.2, 0), (0.27, 0.12), (0.36, 0)],
    lean: const [(0, 0), (0.2, 0), (0.28, 7), (0.5, 0)],
    freeze: const [(0.2, 0.06)],
    jolt: const [(0, 0), (0.2, 0), (0.22, 1), (0.4, 0)],
  ),
  SpottedMark(
    name: 'static',
    what:
        'A small television comes on over their head: a white line, a '
        'screen of snow, then a green bar and dot on it; the picture slips.',
    who: const ['warden', 'rare'],
    mood: const ['y2k', 'funny'],
    seconds: 0.9,
    colour: 0xFF5CFF5A,
    parts: [
      const SpottedPart(
        'spotted_static',
        size: [
          (0, 1.25),
          (0.06, 0.9),
          (0.12, 1.08),
          (0.2, 1),
          (0.82, 1),
          (0.9, 0.2),
        ],
        // (It jumps as the picture slips.)
        slide: [
          (0, 0),
          (0.24, 0),
          (0.26, 0.05),
          (0.3, 0),
          (0.49, 0),
          (0.51, -0.05),
          (0.55, 0),
        ],
      ),
    ],
    hop: _start,
    lean: _leanBack,
    jolt: const [(0, 0), (0.2, 0), (0.22, 0.6), (0.34, 0)],
  ),
  SpottedMark(
    name: 'ink',
    what:
        'A blot of ink lands in the air, the same on both sides, throwing '
        'drops; two green slits in it open wide and look at you, and it '
        'runs.',
    who: const ['creepy', 'sneaky'],
    mood: const ['creepy', 'wet'],
    seconds: 0.9,
    colour: 0xFF5A2CC8,
    parts: [
      SpottedPart('spotted_ink', size: _pop(0.9, big: 1.2, from: 0.6)),
      const SpottedPart(
        'spotted_ring_spray',
        at: 0.02,
        until: 0.52,
        tint: 0xFF2A1A4A,
        above: 0.03,
      ),
    ],
    lean: const [(0, 0), (0.2, -6), (0.9, -6)],
    freeze: const [(0.1, 0.05)],
    zoom: const [(0, 1), (0.2, 0.97), (0.8, 0.97), (0.9, 1)],
  ),
  SpottedMark(
    name: 'keyhole',
    what:
        'A brass plate with a keyhole; an eye comes up behind the hole, '
        'looks one way, the other, then at you, and blinks.',
    who: const ['sneaky', 'warden'],
    mood: const ['creepy', 'quiet'],
    seconds: 0.9,
    colour: 0xFFFFB81C,
    parts: [
      const SpottedPart(
        'spotted_keyhole',
        size: [(0, 0.5), (0.07, 1.15), (0.14, 1), (0.82, 1), (0.9, 0.2)],
        tilt: [(0, 14), (0.1, -5), (0.18, 0)],
      ),
      const SpottedPart(
        'spotted_ring_lock',
        at: 0.15,
        until: 0.85,
        tint: 0xFFFFD880,
        above: 0.03,
      ),
    ],
    // (They lean in to look.)
    lean: const [(0, 0), (0.25, -8), (0.9, -8)],
  ),
  SpottedMark(
    name: 'moth',
    what:
        'A pale moth comes up over their head and spreads its wings; the '
        'spots on them are eyes, and they look at you. Dust falls from it.',
    who: const ['creepy', 'rare'],
    time: const ['night', 'day'],
    mood: const ['creepy', 'soft'],
    seconds: 0.9,
    colour: 0xFFD8CDB0,
    parts: [
      const SpottedPart(
        'spotted_moth',
        size: [(0, 0.8), (0.1, 1.1), (0.2, 1), (0.82, 1), (0.9, 0.2)],
        rise: [(0, -0.12), (0.2, 0.04), (0.5, 0), (0.7, 0.04), (0.9, 0)],
        tilt: [(0, -6), (0.3, 4), (0.6, -3), (0.9, 2)],
      ),
    ],
    lean: const [(0, 0), (0.3, 4), (0.9, 4)],
  ),
  SpottedMark(
    name: 'tear',
    kind: 'appears',
    what:
        'The air is torn open like paper from top to bottom; behind it, '
        'hot pink, a pale bar and dot look out, and scraps come away.',
    who: const ['rival', 'rare'],
    mood: const ['sudden', 'loud'],
    seconds: 0.85,
    colour: 0xFFFF2E88,
    parts: [
      const SpottedPart(
        'spotted_tear',
        size: [(0, 1.1), (0.1, 1.3), (0.2, 1.1), (0.77, 1.1), (0.85, 0.2)],
        tilt: [(0, -8), (0.3, -8)],
      ),
      const SpottedPart(
        'spotted_ring_spray',
        at: 0.05,
        until: 0.55,
        tint: 0xFFFF2E88,
        above: 0.03,
      ),
    ],
    freeze: const [(0.1, 0.05)],
    zoom: const [(0, 1), (0.1, 0.95), (0.35, 1)],
  ),
  SpottedMark(
    name: 'lost_blink',
    kind: 'lost',
    what:
        'The eye looks left, looks right, looks down, and the lid comes '
        'down over it, lashes hanging; a last drop falls.',
    who: const ['sneaky', 'creepy', 'warden'],
    mood: const ['creepy', 'quiet'],
    seconds: 1.0,
    colour: 0xFFB7E61E,
    parts: [
      const SpottedPart(
        'spotted_lost_blink',
        size: [
          (0, 0.6),
          (0.08, 1),
          (0.45, 1),
          (0.5, 0.94),
          (0.9, 0.9),
          (1.0, 0.2),
        ],
        rise: [(0, 0), (0.45, 0), (0.6, -0.05)],
      ),
    ],
    lean: const [(0, 0), (0.5, 0), (0.7, 4), (1, 4)],
  ),
  SpottedMark(
    name: 'lost_smear',
    kind: 'lost',
    what:
        'A grey squiggle is sprayed that goes nowhere; it runs in long '
        'drips and wears away to specks.',
    who: const ['warden', 'rival'],
    mood: const ['street', 'quiet'],
    seconds: 0.95,
    colour: 0xFFB8C4D8,
    parts: [
      const SpottedPart(
        'spotted_lost_smear',
        size: [(0, 0.7), (0.08, 1.05), (0.16, 1)],
        rise: [(0, 0), (0.5, 0), (0.95, -0.08)],
      ),
    ],
  ),
];

/// The file the marks are written to, beside the flipbooks they use.
const spottedMarksFile = 'spotted_marks.json';

/// The flipbooks the marks use, by name.
List<String> spottedMarkEffects() => {
  for (final m in spottedMarks)
    for (final p in m.parts) p.effect,
}.toList()..sort();

/// Everything a game needs to play the marks ([spottedMarksFile]).
Map<String, Object?> spottedMarksJson() => {
  'format': 'spotted-marks/1',
  'how': const [
    'A mark is what shows over someone\'s head for `seconds`: `kind` '
        'spotted (they see you), lost (they have lost you) or appears '
        '(someone turns up). `suits` says whom, when and in what mood; the '
        'game picks. No sound is part of it.',
    'Times are seconds from the start of the mark. A track is [time, '
        'value] keys: straight lines between them, held before the first '
        'and after the last.',
    'Parts: each is a flipbook of the same folder (<effect>.png and '
        '.vfx.json), drawn from `at` to `until`, its frame = (seconds '
        'since `at`) x its fps, the last one held, multiplied by `tint`, '
        'unlit (as bright at night). Its side is its billboardMetres x '
        'track `size`.',
    'A part `where` head faces the camera: the middle of its lower edge '
        'is `above` + track `rise` metres over the top of the person\'s '
        'head (as they are now, lifted with them), moved track `slide` '
        'metres to the camera\'s right, and it is turned track `tilt` '
        'degrees anticlockwise about its own middle.',
    'A part `where` ground lies flat on the ground under their feet, '
        '`above` metres over it, its middle at their feet.',
    'person.tracks: `hop` metres their feet leave the ground; `lean` '
        'degrees they tip back (below 0: forward) about their feet.',
    'picture.freeze: [when, how long] spans in which everything else in '
        'the picture stands still (the mark itself goes on). '
        'picture.tracks: `zoom` the camera\'s field of view times this; '
        '`jolt` degrees the camera is shaken by, as the game likes.',
    'When the mark is over everything is as it was.',
  ],
  'who': const ['warden', 'rival', 'gymLeader', 'sneaky', 'creepy', 'rare'],
  'effects': spottedMarkEffects(),
  'marks': [for (final m in spottedMarks) m.toJson()],
};

/// All the files: the table, and each flipbook's sheet and sidecar.
Map<String, Uint8List> spottedMarkFiles() => {
  spottedMarksFile: utf8.encode(
    const JsonEncoder.withIndent('  ').convert(spottedMarksJson()),
  ),
  for (final b in spottedBooks) ...{
    '${b.name}.png': encodePng(b.sheet()),
    '${b.name}.vfx.json': utf8.encode(
      const JsonEncoder.withIndent('  ').convert(b.sidecar()),
    ),
  },
};

/// For people to look at: a row a flipbook, every second frame, on a
/// pale half and a dark half.
FxImage spottedMarksContactSheet({int scale = 2, int every = 2}) {
  const n = spottedMarkSize;
  final most = spottedBooks.fold(0, (m, b) => b.frames > m ? b.frames : m);
  final cols = (most / every).ceil();
  final cell = n * scale + 4;
  final out = FxImage(cols * cell, spottedBooks.length * cell);
  for (var i = 0; i < out.rgba.length; i += 4) {
    final x = (i ~/ 4) % out.width;
    final dark = x >= out.width ~/ 2;
    out.rgba
      ..[i] = dark ? 20 : 150
      ..[i + 1] = dark ? 24 : 158
      ..[i + 2] = dark ? 44 : 160
      ..[i + 3] = 255;
  }
  for (final (r, b) in spottedBooks.indexed) {
    for (var f = 0; f * every < b.frames; f++) {
      final px = b.frame(f * every);
      for (var y = 0; y < n * scale; y++) {
        for (var x = 0; x < n * scale; x++) {
          final c = px[(y ~/ scale) * n + x ~/ scale];
          if (c == 0) continue;
          final o = ((r * cell + 2 + y) * out.width + f * cell + 2 + x) * 4;
          out.rgba
            ..[o] = (c >> 16) & 0xFF
            ..[o + 1] = (c >> 8) & 0xFF
            ..[o + 2] = c & 0xFF;
        }
      }
    }
  }
  return out;
}
