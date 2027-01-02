// More catching looks (catch_looks.dart): further ways in and out, in the
// same table and the same file. Each still ends at, or starts from, the
// plain point the game gives.
import 'catch_looks.dart';
import 'reveal.dart';

/// Something carries it from the body to the point from [t0] to [t1],
/// gathering speed.
CatchEffect _carry(
  String effect,
  double t0,
  double t1, {
  int tint = 0xFFFFFFFF,
  double arc = 0,
  double up = 0.5,
  double scale = 1,
  double? scaleEnd,
  bool ground = false,
}) => CatchEffect(
  effect,
  at: t0,
  until: t1,
  tint: tint,
  scale: scale,
  scaleEnd: scaleEnd ?? scale * 0.6,
  along: [(t0, 0), ((t0 + t1) / 2, 0.35), (t1, 1)],
  arc: arc,
  up: up,
  ground: ground,
);

/// An effect at the point.
CatchEffect _there(
  String effect,
  double t, {
  int tint = 0xFFFFFFFF,
  double scale = 0.8,
}) =>
    CatchEffect(effect, at: t, tint: tint, scale: scale, along: const [(0, 1)]);

/// An effect where the creature stands.
CatchEffect _here(
  String effect,
  double t, {
  int tint = 0xFFFFFFFF,
  double scale = 1,
  bool ground = false,
  double up = 0.5,
  bool backward = false,
}) => CatchEffect(
  effect,
  at: t,
  tint: tint,
  scale: scale,
  ground: ground,
  up: up,
  backward: backward,
);

/// It braces before it goes: a dip and a stretch.
const CatchTrack _braceTall = [(0, 1), (0.1, 0.86), (0.2, 1.1), (0.3, 1)];
const CatchTrack _braceWide = [(0, 1), (0.1, 1.12), (0.2, 0.93), (0.3, 1)];

/// A track from [a] to [b] between [t0] and [t1] in [n] sudden steps.
CatchTrack _steps(double t0, double t1, double a, double b, int n) => [
  (t0, a),
  for (var k = 1; k <= n; k++) ...[
    (t0 + (t1 - t0) * (k - 0.2) / n, a + (b - a) * (k - 1) / n),
    (t0 + (t1 - t0) * k / n, a + (b - a) * k / n),
  ],
];

/// The further looks.
final catchMoreLooks = <CatchLook>[
  CatchLook(
    name: 'pixels',
    what:
        'Its picture breaks up row by row from the top into pixels that '
        'drop out of it and bounce; they run to the point in a line and '
        'the last one blinks out there.',
    noise: 0.1,
    colour: 0xFFA8E4FF,
    rim: 0xFFFFFFFF,
    rimWidth: 0.05,
    into: CatchPass(
      seconds: 1.6,
      tall: _braceTall,
      wide: _braceWide,
      lit: const [(0.1, 0), (0.25, 0.16)],
      shake: const [(0.25, 0), (0.27, 0.012), (0.95, 0.012), (0.97, 0)],
      shown: _steps(0.25, 0.96, 1, 0, 8),
      effects: [
        const CatchEffect('catch_pixels', at: 0.2, ground: true),
        _carry('catch_pixel_stream', 0.85, 1.3, arc: 0.25, ground: true),
        _there('catch_in_blink', 1.1),
      ],
    ),
    outAlso: [
      _here('catch_glow', 0.55, tint: 0xFFA8E4FF, ground: true),
      _here('catch_in_blink', 1.05, scale: 1.6, backward: true),
    ],
  ),
  CatchLook(
    name: 'scribble',
    what:
        'A pen scribbles it over until it is one black scrawl; the scrawl '
        'comes loose and is pulled off to the point as a line. Out: the '
        'line comes, scribbles its shape, and it is coloured in.',
    noise: 0.85,
    colour: 0xFF16161E,
    into: CatchPass(
      seconds: 1.6,
      lit: const [(0.05, 0), (0.6, 1)],
      shake: const [(0.05, 0), (0.1, 0.01), (0.6, 0.01), (0.65, 0)],
      shown: const [(0.65, 1), (1.05, 0)],
      effects: [
        const CatchEffect('catch_scribble', tint: 0xFF16161E),
        _carry('catch_scrawl_line', 0.95, 1.4, tint: 0xFF16161E, arc: 0.12),
        _there('catch_in_sip', 1.1, tint: 0xFF16161E),
      ],
    ),
  ),
  CatchLook(
    name: 'shadow hands',
    what:
        'A black pool opens under it and long hands come up out of the '
        'pool; it goes dark from the feet, is held, and is dragged down '
        'into the pool, which closes. What is left creeps to the point.',
    from: RevealFrom.top,
    noise: 0.15,
    colour: 0xFF0C0814,
    rim: 0xFF9060E0,
    hold: 0,
    into: CatchPass(
      seconds: 1.7,
      drop: const [(0, 0), (0.2, 1)],
      lit: const [(0.15, 0), (0.6, 1)],
      tall: const [(0.3, 1), (0.48, 1.1), (0.6, 1)],
      shake: const [(0.45, 0), (0.5, 0.02), (1.0, 0.02), (1.05, 0)],
      rise: const [(0.55, 0), (1.1, -1)],
      shown: const [(0.55, 1), (1.1, 0)],
      effects: [
        const CatchEffect('catch_pool', tint: 0xFF0C0814, ground: true),
        const CatchEffect(
          'catch_hands',
          at: 0.12,
          tint: 0xFF1A1028,
          ground: true,
        ),
        _carry(
          'catch_wisp',
          1.1,
          1.5,
          tint: 0xFF2A1848,
          arc: 0.2,
          ground: true,
        ),
        _there('catch_in_gulp', 1.0, tint: 0xFF6A40C0),
      ],
    ),
  ),
  CatchLook(
    name: 'moths',
    what:
        'It goes dusty and comes apart into moths that lift off it and '
        'flutter away; the last few dance over to the point and in.',
    noise: 1,
    colour: 0xFFB8A078,
    body: CatchBody.shaded,
    rim: 0xFFFFF0D0,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0, 0), (0.15, 0.25)],
      shown: const [(0.12, 1), (0.95, 0)],
      effects: [
        const CatchEffect('catch_moths', at: 0.08, tint: 0xFFE0D0B0),
        _carry(
          'catch_moth_flight',
          0.85,
          1.45,
          tint: 0xFFE0D0B0,
          arc: 0.2,
          scaleEnd: 0.5,
        ),
        _there('catch_in_sip', 1.2, tint: 0xFFE0D0B0, scale: 0.6),
      ],
    ),
  ),
  CatchLook(
    name: 'wax',
    what:
        'It turns to wax under a small flame on its top and melts down '
        'in runs and drops to a puddle; the puddle draws in, and the '
        'flame hops to the point and goes out in a curl of smoke.',
    noise: 0.2,
    colour: 0xFFF6E8C4,
    body: CatchBody.shaded,
    rim: 0xFFFFFCEA,
    hold: 0,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0, 0), (0.35, 1)],
      tall: const [(0.3, 1), (0.45, 0.9), (0.85, 0.07)],
      wide: const [(0.3, 1), (0.85, 1.55), (1.0, 0.15)],
      shown: const [(0.98, 1), (1.0, 0)],
      effects: [
        const CatchEffect('catch_wick', until: 1.0, up: 1, follow: true),
        const CatchEffect('catch_drips', at: 0.1, tint: 0xFFF6E8C4),
        const CatchEffect(
          'catch_wick',
          at: 1.0,
          until: 1.25,
          scaleEnd: 0.7,
          along: [(1.0, 0), (1.12, 0.35), (1.25, 1)],
          arc: 0.4,
          up: 0,
        ),
        _there('catch_in_snuff', 1.1),
      ],
    ),
  ),
  CatchLook(
    name: 'burning paper',
    what:
        'It burns like paper from its edges inward, a bright line eating '
        'into it and black behind the line, embers and ash going up; one '
        'burning scrap floats to the point and burns out.',
    from: RevealFrom.centre,
    noise: 0.45,
    colour: 0xFF1E0E08,
    body: CatchBody.shaded,
    rim: 0xFFFFA028,
    rimWidth: 0.05,
    into: CatchPass(
      seconds: 1.6,
      lit: const [(0, 0), (0.15, 0.16)],
      wide: const [(0.3, 1), (1.0, 0.82)],
      shown: const [(0.1, 1), (1.0, 0)],
      effects: [
        const CatchEffect('catch_embers', at: 0.05),
        _carry('catch_scrap', 0.85, 1.32, arc: 0.35, scaleEnd: 0.8),
        _there('catch_in_snuff', 1.0),
      ],
    ),
    outAlso: [_here('catch_fire_pop', 0.68, tint: 0xFFFFA028, scale: 1.3)],
  ),
  CatchLook(
    name: 'cards',
    what:
        'It goes card-white patch by patch, and falls in like a house of '
        'cards: the cards fly up, run to the point one behind another '
        'and the last one turns over there.',
    noise: 1,
    colour: 0xFFF8F2E2,
    rim: 0xFFC8203A,
    rimWidth: 0.1,
    hold: 0,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0, 0), (0.35, 1)],
      tall: const [(0.18, 1), (0.28, 0.93), (0.36, 1.05), (0.44, 1)],
      shown: const [(0.32, 1), (0.85, 0)],
      effects: [
        const CatchEffect('catch_cards', at: 0.25),
        _carry('catch_card_stream', 0.8, 1.3, arc: 0.3),
        _there('catch_in_cards', 1.0),
      ],
    ),
    outAlso: [
      _here('catch_dust', 0.75, tint: 0xFFF8F2E2, ground: true, scale: 0.8),
    ],
  ),
  CatchLook(
    name: 'record',
    what:
        'It goes black and is pressed flat to a disc that spins, is '
        'scratched back and forth, and sails off to the point spinning.',
    noise: 0,
    colour: 0xFF141418,
    body: CatchBody.shaded,
    rim: 0xFFE0E0F0,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0, 0), (0.25, 1)],
      tall: const [(0.2, 1), (0.45, 0.05)],
      wide: const [(0.2, 1), (0.45, 1.25)],
      spin: const [
        (0.3, 0),
        (0.7, 1.5),
        (0.8, 1.1),
        (0.9, 1.6),
        (1.0, 1.3),
        (1.1, 2),
        (1.5, 5),
      ],
      travel: const [(1.05, 0), (1.5, 1)],
      arc: 0.25,
      size: const [(1.05, 1), (1.5, 0.12)],
      shown: const [(1.5, 1), (1.52, 0)],
      effects: [
        const CatchEffect('catch_grooves', at: 0.4, until: 1.1, follow: true),
        _there('catch_in_sip', 1.2),
      ],
    ),
    outAlso: [
      _here('catch_dust', 0.6, tint: 0xFFE0E0F0, ground: true, scale: 0.8),
    ],
  ),
];

/// Which looks go with what: the kinds of look and the elements, each
/// with every look a game can pick for it (its first: the one the table
/// started with).
const catchLookFamilies = <String, List<String>>{
  'disintegrate': ['disintegrate', 'pixels'],
  'smoke': ['smoke'],
  'light': ['light'],
  'dark': ['dark', 'shadow hands'],
  'flame': ['flame', 'burning paper', 'wax'],
  'bug': ['bug', 'moths'],
};
