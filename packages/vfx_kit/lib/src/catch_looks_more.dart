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
  bool backward = false,
}) => CatchEffect(
  effect,
  at: t,
  tint: tint,
  scale: scale,
  backward: backward,
  along: const [(0, 1)],
);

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
  CatchLook(
    name: 'unravel',
    what:
        'A thread is pulled off it from the top, and it turns round and '
        'round as it comes undone, running away along the thread until '
        'none of it is left; the thread winds up at the point.',
    noise: 0.04,
    colour: 0xFFF0DCC0,
    body: CatchBody.tinted,
    rim: 0xFFFFFFFF,
    rimWidth: 0.04,
    into: CatchPass(
      seconds: 1.7,
      tall: _braceTall,
      wide: _braceWide,
      lit: const [(0.2, 0), (0.3, 0.12)],
      spin: const [(0.25, 0), (1.15, 3)],
      shown: const [(0.3, 1), (1.15, 0)],
      effects: [
        const CatchEffect(
          'catch_threads',
          at: 0.25,
          until: 1.15,
          tint: 0xFFF0DCC0,
        ),
        _carry('catch_thread_run', 0.35, 0.8, tint: 0xFFF0DCC0, up: 0.9),
        _carry('catch_thread_run', 0.6, 1.05, tint: 0xFFF0DCC0, up: 0.6),
        _carry('catch_thread_run', 0.85, 1.3, tint: 0xFFF0DCC0, up: 0.25),
        _there('catch_in_gulp', 0.95, tint: 0xFFF0DCC0),
      ],
    ),
  ),
  CatchLook(
    name: 'mirror',
    what:
        'A sheen runs over it and it is a mirror; it cracks, and cracks '
        'again, and bursts into splinters. One sliver turns over and over '
        'to the point and glints out.',
    from: RevealFrom.front,
    noise: 0.05,
    colour: 0xFFD4E4F4,
    body: CatchBody.glass,
    rim: 0xFFFFFFFF,
    rimWidth: 0.08,
    into: CatchPass(
      seconds: 1.6,
      lit: const [(0, 0), (0.2, 1)],
      shake: const [
        (0.2, 0),
        (0.21, 0.03),
        (0.27, 0),
        (0.4, 0),
        (0.41, 0.03),
        (0.47, 0),
        (0.6, 0),
        (0.61, 0.04),
        (0.68, 0),
      ],
      shown: const [(0.68, 1), (0.74, 0)],
      effects: [
        const CatchEffect('catch_cracks', at: 0.2, until: 0.72),
        const CatchEffect('catch_shards', at: 0.66, tint: 0xFFD4E4F4),
        _carry('catch_sliver', 0.9, 1.3, tint: 0xFFE8F4FF, arc: 0.3),
        _there('catch_flare', 1.1, tint: 0xFFE8F4FF, scale: 0.5),
      ],
    ),
  ),
  CatchLook(
    name: 'eyes',
    what:
        'Dark closes over it, and eyes open in the dark, look about and '
        'shut one by one; when the dark thins there is nothing in it. '
        'The last eye drifts to the point and closes.',
    noise: 0.8,
    colour: 0xFF0A0810,
    into: CatchPass(
      seconds: 1.7,
      tall: const [(0, 1), (0.15, 0.9), (0.3, 1)],
      shake: const [(0.05, 0), (0.1, 0.012), (0.4, 0.012), (0.45, 0)],
      lit: const [(0.05, 0), (0.45, 1)],
      shown: const [(0.55, 1), (0.85, 0)],
      effects: [
        const CatchEffect('catch_puff', at: 0.05, tint: 0xFF14101E),
        const CatchEffect('catch_eyes', at: 0.3, tint: 0xFFFFE9A0),
        _carry(
          'catch_eye',
          1.05,
          1.5,
          tint: 0xFFFFE9A0,
          arc: 0.15,
          scaleEnd: 0.8,
        ),
        _there('catch_in_sip', 1.2, tint: 0xFFFFE9A0, scale: 0.6),
      ],
    ),
  ),
  CatchLook(
    name: 'static',
    what:
        'Its picture tears and jumps in lines of static, and snaps shut '
        'to a level line; the line crackles along to the point and goes '
        'out there like a picture tube.',
    noise: 0,
    colour: 0xFFE8FFFF,
    into: CatchPass(
      seconds: 1.4,
      lit: const [
        (0, 0),
        (0.08, 0.3),
        (0.14, 0),
        (0.22, 0.5),
        (0.3, 0.1),
        (0.4, 0.7),
        (0.5, 1),
      ],
      shown: const [
        (0.16, 1),
        (0.18, 0.6),
        (0.22, 1),
        (0.3, 1),
        (0.32, 0.35),
        (0.37, 1),
        (0.44, 1),
        (0.46, 0.5),
        (0.5, 1),
        (0.7, 1),
        (0.72, 0),
      ],
      shake: const [(0, 0), (0.05, 0.03), (0.5, 0.03), (0.55, 0)],
      tall: const [(0.5, 1), (0.62, 0.03)],
      wide: const [(0.5, 1), (0.62, 1.5), (0.72, 0.6)],
      effects: [
        const CatchEffect('catch_static', until: 0.75),
        _carry('catch_static_run', 0.68, 1.0),
        _there('catch_in_line', 0.9),
      ],
    ),
  ),
  CatchLook(
    name: 'spray paint',
    what:
        'Spray hits it from the side and coats it in one colour; the '
        'paint runs and drips off and there is nothing under it, only a '
        'splash on the ground that flicks a drop to the point. Out: the '
        'drop lands, and the spray paints it back in.',
    from: RevealFrom.front,
    noise: 0.55,
    colour: 0xFFFF3E96,
    body: CatchBody.shaded,
    rim: 0xFFFFC0E0,
    hold: 0,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0.1, 0), (0.6, 1)],
      tall: const [(0.65, 1), (1.05, 0.8)],
      shown: const [(0.65, 1), (1.05, 0)],
      effects: [
        const CatchEffect('catch_spray', at: 0.05, tint: 0xFFFF3E96),
        const CatchEffect(
          'catch_pool',
          at: 0.15,
          tint: 0xFFFF3E96,
          scale: 0.6,
          ground: true,
        ),
        const CatchEffect('catch_drips', at: 0.5, tint: 0xFFFF3E96),
        _carry(
          'catch_glob',
          1.2,
          1.5,
          tint: 0xFFFF3E96,
          arc: 0.5,
          ground: true,
        ),
        _there('catch_in_sip', 1.2, tint: 0xFFFF3E96),
      ],
    ),
  ),
  CatchLook(
    name: 'bubble',
    what:
        'It turns water-blue and shrinks as a bubble closes round it; '
        'the bubble lifts and wobbles across to the point with it inside, '
        'and bursts there.',
    from: RevealFrom.top,
    noise: 0.15,
    colour: 0xFF8CCBFF,
    body: CatchBody.tinted,
    rim: 0xFFE8F8FF,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0, 0), (0.3, 1)],
      size: const [(0.25, 1), (0.55, 0.4)],
      wide: const [
        (0.55, 1),
        (0.7, 1.14),
        (0.85, 0.9),
        (1.0, 1.1),
        (1.15, 0.92),
        (1.27, 1),
      ],
      tall: const [
        (0.55, 1),
        (0.7, 0.88),
        (0.85, 1.1),
        (1.0, 0.9),
        (1.15, 1.08),
        (1.27, 1),
      ],
      rise: const [(0.5, 0), (0.8, 0.25)],
      travel: const [(0.7, 0), (1.27, 1)],
      arc: 0.15,
      shown: const [(1.27, 1), (1.29, 0)],
      effects: [
        const CatchEffect('catch_splash', at: 0.2, tint: 0xFF8CCBFF),
        const CatchEffect(
          'catch_bubble',
          at: 0.42,
          until: 1.28,
          tint: 0xFFE0F4FF,
          scale: 0.55,
          follow: true,
        ),
        _there('catch_in_pop', 1.25, tint: 0xFFE0F4FF),
      ],
    ),
  ),
  CatchLook(
    name: 'cocoon',
    what:
        'Webs are spun over it from the feet up until it is wound white; '
        'it draws in to a cocoon hanging by its top, and is reeled '
        'across to the point, swinging, where a web shuts on it.',
    from: RevealFrom.top,
    noise: 0.3,
    colour: 0xFFF2EEE4,
    body: CatchBody.shaded,
    rim: 0xFFFFFFFF,
    hold: 1,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0.05, 0), (0.55, 1)],
      wide: const [(0.5, 1), (0.8, 0.34)],
      tall: const [(0.5, 1), (0.8, 0.62)],
      rise: const [(0.75, 0), (0.95, 0.2)],
      spin: const [
        (0.8, 0),
        (0.9, 0.08),
        (1.05, -0.08),
        (1.2, 0.06),
        (1.35, 0),
      ],
      travel: const [(0.95, 0), (1.4, 1)],
      size: const [(0.95, 1), (1.4, 0.2)],
      shown: const [(1.4, 1), (1.42, 0)],
      effects: [
        const CatchEffect('catch_webs', tint: 0xFFF2EEE4),
        const CatchEffect(
          'catch_threads',
          at: 0.8,
          until: 1.4,
          tint: 0xFFF2EEE4,
          scale: 0.45,
          follow: true,
        ),
        _there('catch_in_web', 1.2, tint: 0xFFF2EEE4),
      ],
    ),
  ),
  CatchLook(
    name: 'spiral',
    what:
        'A great spiral opens behind it and turns; it turns with it, '
        'faster and faster, and is wound down into the middle as the '
        'spiral shuts. A small spiral spins across to the point and '
        'winds shut there.',
    from: RevealFrom.centre,
    noise: 0.4,
    colour: 0xFFFF86E0,
    body: CatchBody.tinted,
    rim: 0xFFFFFFFF,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0.1, 0), (0.45, 1)],
      spin: const [(0.3, 0), (0.6, 0.5), (1.05, 4)],
      size: const [(0.55, 1), (1.05, 0.05)],
      shown: const [(1.05, 1), (1.07, 0)],
      effects: [
        const CatchEffect('catch_spiral', tint: 0xFFFF86E0),
        _carry('catch_spiral_small', 1.05, 1.4, tint: 0xFFFF86E0),
        _there('catch_in_gulp', 1.05, tint: 0xFFFF86E0),
      ],
    ),
  ),
  CatchLook(
    name: 'sand',
    what:
        'It turns to sand from the top and pours down out of its own '
        'shape into a heap; the wind takes the heap and blows it along '
        'to the point, where the last grains are drawn in.',
    noise: 0.25,
    colour: 0xFFE6C98E,
    body: CatchBody.shaded,
    rim: 0xFFFFF0C8,
    hold: 0,
    into: CatchPass(
      seconds: 1.7,
      tall: _braceTall,
      wide: _braceWide,
      lit: const [(0.1, 0), (0.3, 0.3)],
      shown: const [(0.25, 1), (1.0, 0)],
      effects: [
        const CatchEffect(
          'catch_sandfall',
          at: 0.2,
          tint: 0xFFE6C98E,
          ground: true,
        ),
        _carry(
          'catch_grains',
          1.0,
          1.4,
          tint: 0xFFE6C98E,
          arc: 0.15,
          ground: true,
        ),
        _there('catch_gather', 1.1, tint: 0xFFE6C98E, backward: true),
      ],
    ),
  ),
  CatchLook(
    name: 'smoke rings',
    what:
        'It goes to grey smoke and is puffed away in three goes, each a '
        'smoke ring that rolls off to the point, one behind another; the '
        'last ring closes there.',
    noise: 0.35,
    colour: 0xFFDCDCE6,
    body: CatchBody.shaded,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0, 0), (0.25, 1)],
      shown: const [
        (0.3, 1),
        (0.38, 0.66),
        (0.55, 0.66),
        (0.63, 0.33),
        (0.8, 0.33),
        (0.88, 0),
      ],
      wide: const [
        (0.25, 1),
        (0.3, 1.14),
        (0.38, 0.95),
        (0.5, 1),
        (0.55, 1.14),
        (0.63, 0.95),
        (0.75, 1),
        (0.8, 1.14),
        (0.88, 0.9),
      ],
      effects: [
        for (final (t, up) in const [
          (0.28, 0.85),
          (0.53, 0.5),
          (0.78, 0.2),
        ]) ...[
          _here(
            'catch_smoke_ring',
            t,
            tint: 0xFFDCDCE6,
            up: up,
            scale: 0.9,
            backward: true,
          ),
          _carry(
            'catch_smoke_hoop',
            t + 0.08,
            t + 0.58,
            tint: 0xFFDCDCE6,
            up: up,
            arc: 0.1,
            scaleEnd: 0.7,
          ),
        ],
        _there('catch_smoke_ring', 1.15, tint: 0xFFDCDCE6),
      ],
    ),
  ),
  CatchLook(
    name: 'prism',
    what:
        'It turns to clear glass, flashes, and splits slice by slice '
        'into beams of colour that each go their own way to the point, '
        'where they meet in a white flare.',
    noise: 0.1,
    colour: 0xFFF4FAFF,
    body: CatchBody.glass,
    rim: 0xFFFFFFFF,
    rimWidth: 0.08,
    into: CatchPass(
      seconds: 1.6,
      lit: const [(0, 0), (0.3, 1)],
      wide: const [(0.3, 1), (0.4, 1.06), (0.95, 0.5)],
      shown: _steps(0.4, 0.95, 1, 0, 5),
      effects: [
        _here('catch_flare', 0.26, scale: 0.7),
        for (final (t, tint, arc) in const [
          (0.4, 0xFFFF4060, 0.3),
          (0.5, 0xFFFFA030, 0.15),
          (0.6, 0xFFFFE840, 0.0),
          (0.7, 0xFF50E070, -0.12),
          (0.8, 0xFF50A0FF, -0.25),
        ])
          _carry('catch_mote', t, t + 0.4, tint: tint, arc: arc, up: 1.1 - t),
        _there('catch_flare', 1.05),
      ],
    ),
  ),
  CatchLook(
    name: 'cinder',
    what:
        'It glows red-hot, flickering, and burns down where it stands, '
        'smaller and smaller, to one coal; the coal spits, floats to the '
        'point trailing smoke, and goes out.',
    from: RevealFrom.top,
    noise: 0.6,
    colour: 0xFFFF7A30,
    body: CatchBody.tinted,
    rim: 0xFFFFE070,
    hold: 0,
    into: CatchPass(
      seconds: 1.7,
      lit: const [
        (0, 0),
        (0.3, 1),
        (0.4, 0.75),
        (0.48, 1),
        (0.58, 0.8),
        (0.66, 1),
      ],
      shake: const [(0.3, 0), (0.35, 0.012), (0.95, 0.012), (1.0, 0)],
      size: const [(0.35, 1), (1.0, 0.12)],
      shown: const [(1.0, 1), (1.02, 0)],
      effects: [
        const CatchEffect('catch_embers', at: 0.2),
        _here('catch_fire_pop', 0.98, tint: 0xFFFF8A20, ground: true),
        _carry('catch_coal', 1.0, 1.4, arc: 0.4, ground: true, scaleEnd: 0.8),
        _there('catch_in_snuff', 1.1),
      ],
    ),
  ),
  CatchLook(
    name: 'seeds',
    what:
        'It goes to white fluff like a seed head, and a wind blows it '
        'away seed by seed; three seeds float on to the point on their '
        'fluff.',
    noise: 0.7,
    colour: 0xFFF6FFF0,
    body: CatchBody.shaded,
    rim: 0xFFFFFFFF,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0, 0), (0.3, 0.5)],
      wide: const [(0.1, 1), (0.28, 1.06)],
      shown: const [(0.25, 1), (1.0, 0)],
      effects: [
        const CatchEffect('catch_seeds', at: 0.15),
        _carry('catch_seed_float', 0.7, 1.3, arc: 0.3, up: 0.8),
        _carry('catch_seed_float', 0.85, 1.45, arc: 0.2),
        _carry('catch_seed_float', 1.0, 1.6, arc: 0.35, up: 0.3),
        _there('catch_in_sip', 1.2, tint: 0xFFB0F080, scale: 0.6),
      ],
    ),
  ),
  CatchLook(
    name: 'snow',
    what:
        'It whitens from the head down and slumps into a drift of snow; '
        'a flurry whirls up, takes the drift with it and blows across to '
        'the point.',
    noise: 0.3,
    colour: 0xFFF4FAFF,
    body: CatchBody.shaded,
    rim: 0xFFFFFFFF,
    hold: 0,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0, 0), (0.35, 1)],
      tall: const [(0.3, 1), (0.75, 0.28)],
      wide: const [(0.3, 1), (0.75, 1.35)],
      shown: const [(0.75, 1), (1.15, 0)],
      effects: [
        const CatchEffect(
          'catch_flurry',
          at: 0.5,
          until: 1.15,
          scale: 0.8,
          up: 0.35,
        ),
        _carry(
          'catch_flurry',
          1.05,
          1.5,
          arc: 0.2,
          up: 0.2,
          scale: 0.6,
          scaleEnd: 0.25,
        ),
        _there('catch_twinkle', 1.2),
      ],
    ),
  ),
  CatchLook(
    name: 'slam',
    what:
        'It crouches, jumps high and comes down flat on the ground with '
        'a crack; flattened, it skims away spinning to the point and is '
        'knocked in.',
    noise: 0,
    hold: 0,
    into: CatchPass(
      seconds: 1.7,
      tall: const [(0, 1), (0.12, 0.75), (0.2, 1.15), (0.5, 1.1), (0.56, 0.12)],
      wide: const [(0, 1), (0.12, 1.15), (0.2, 0.9), (0.5, 0.92), (0.56, 1.7)],
      rise: const [(0.18, 0), (0.38, 1.0), (0.54, 0)],
      drop: const [(0.38, 0), (0.54, 1)],
      spin: const [(0.75, 0), (1.15, 2)],
      travel: const [(0.75, 0), (1.15, 1)],
      arc: 0.08,
      size: const [(0.75, 1), (1.15, 0.15)],
      shown: const [(1.15, 1), (1.16, 0)],
      effects: [
        _here('catch_dust', 0.14, tint: 0xFFE8DCC8, ground: true, scale: 0.7),
        _here('catch_shock', 0.54, tint: 0xFF2A2630, ground: true),
        _here('catch_dust', 0.54, tint: 0xFFE8DCC8, ground: true),
        _there('catch_impact', 1.12),
      ],
    ),
  ),
  CatchLook(
    name: 'acid',
    what:
        'Holes are eaten into it all over, their edges bright, fumes and '
        'bubbles coming off it; it sags and is eaten away to drips and a '
        'pool, and a fat drop of it arcs to the point and bursts.',
    noise: 1,
    colour: 0xFFB8F23C,
    rim: 0xFFF4FFC0,
    rimWidth: 0.05,
    hold: 0,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0, 0), (0.12, 0.2)],
      tall: const [(0.3, 1), (0.95, 0.8)],
      shown: const [(0.1, 1), (0.95, 0)],
      effects: [
        const CatchEffect('catch_fumes', at: 0.05, tint: 0xFFCFF870),
        const CatchEffect(
          'catch_pool',
          at: 0.15,
          tint: 0xFF9CD82C,
          scale: 0.6,
          ground: true,
        ),
        const CatchEffect('catch_drips', at: 0.45, tint: 0xFFB8F23C),
        _carry(
          'catch_glob',
          1.1,
          1.45,
          tint: 0xFFB8F23C,
          arc: 0.5,
          ground: true,
        ),
        _there('catch_in_pop', 1.2, tint: 0xFFB8F23C),
      ],
    ),
  ),
];

/// Which looks go with what: the kinds of look and the elements, each
/// with every look a game can pick for it (its first: the one the table
/// started with).
const catchLookFamilies = <String, List<String>>{
  'disintegrate': ['disintegrate', 'pixels', 'unravel', 'sand'],
  'smoke': ['smoke', 'smoke rings'],
  'light': ['light', 'prism'],
  'dark': ['dark', 'shadow hands', 'eyes'],
  'flame': ['flame', 'burning paper', 'wax', 'cinder'],
  'water': ['water', 'bubble'],
  'electric': ['electric', 'static'],
  'grass': ['grass', 'seeds'],
  'ice': ['ice', 'snow'],
  'fighting': ['fighting', 'slam'],
  'poison': ['poison', 'acid'],
  'ground': ['ground', 'sand'],
  'psychic': ['psychic', 'spiral', 'mirror'],
  'bug': ['bug', 'moths', 'cocoon'],
};
