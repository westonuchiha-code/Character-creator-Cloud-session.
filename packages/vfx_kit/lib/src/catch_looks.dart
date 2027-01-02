// Catching looks: how a creature looks as it is taken in (caught, called
// back) and as it comes out again. One table, a row a look; each row is
// the way IN, and the way OUT is the same row played backwards unless the
// row has a way out of its own. Plain data, written as one JSON file
// ([catchLooksFile]) that says for each look and direction everything a
// game needs: nothing of a look is only in code.
//
// A look never shows what the creature goes into: it ends at (or starts
// from) a plain point in space the game gives, which can be anywhere near
// (in a hand, on the ground).
//
// What a pass is made of:
//
//   the body's pieces   a reveal.dart key for every piece of the model
//                       ([CatchLook.from], [CatchLook.noise]), and two
//                       tracks over it: pieces with a key at or past
//                       `shown` are not drawn, those within `lit` below
//                       it are drawn in the look's colour, unlit
//   the body as a whole tracks that scale it (`size`, `wide`, `tall`,
//                       about a point [CatchLook.hold] of the way up it),
//                       turn it (`spin`), shake it, lift or sink it
//                       (`rise`), set a floating one down (`drop`) and
//                       carry it to the point (`travel`, over an arc)
//   effects             catching.dart flipbooks, each at a place between
//                       the body and the point, at a time, in a colour
import 'catching.dart';
import 'effect.dart';
import 'reveal.dart';

/// A value over a pass's seconds: (time, value) keys, straight lines
/// between them, held before the first and after the last.
typedef CatchTrack = List<(double, double)>;

double _at(CatchTrack k, double t) {
  if (t <= k.first.$1) return k.first.$2;
  for (var i = 1; i < k.length; i++) {
    if (t <= k[i].$1) {
      final (t0, v0) = k[i - 1];
      final (t1, v1) = k[i];
      return t1 <= t0 ? v1 : v0 + (v1 - v0) * (t - t0) / (t1 - t0);
    }
  }
  return k.last.$2;
}

CatchTrack _back(CatchTrack k, double seconds) => [
  for (final (t, v) in k.reversed) (_round(seconds - t), v),
];

double _round(double v) => (v * 1000).round() / 1000;

List<List<double>> _keys(CatchTrack k) => [
  for (final (t, v) in k) [t, v],
];

/// An effect of a pass.
class CatchEffect {
  const CatchEffect(
    this.effect, {
    this.at = 0,
    this.until,
    this.backward = false,
    this.tint = 0xFFFFFFFF,
    this.scale = 1,
    this.scaleEnd,
    this.along = const [(0, 0)],
    this.arc = 0,
    this.up = 0.5,
    this.ground = false,
    this.follow = false,
  });

  /// A [catchEffects] name.
  final String effect;

  /// When it starts, in the pass's seconds, and when it is taken away
  /// (null: when it has played once, its frames all shown but the last,
  /// all but empty one).
  final double at;
  final double? until;

  /// Played from its last frame to its first.
  final bool backward;

  /// The colour it is drawn in (multiplied into its pixels).
  final int tint;

  /// How big it is drawn, over its own size for the creature's: at the
  /// body, and ([scaleEnd], null: the same) at the point.
  final double scale;
  final double? scaleEnd;

  /// Where it is over time: 0 at the body, 1 at the point.
  final CatchTrack along;

  /// How high its way from the body to the point arcs, over the way's
  /// length.
  final double arc;

  /// Where on the body it starts from: 0 its lowest point, 1 its top.
  final double up;

  /// It starts from the ground under the body, not from the body (a
  /// floating creature's dust is on the ground).
  final bool ground;

  /// Its start moves with the body as the body is carried, lifted or
  /// sunk.
  final bool follow;

  VfxEffect get fx => catchEffects.firstWhere((e) => e.name == effect);

  /// When it is taken away.
  double get end => until ?? at + fx.duration - 1 / fx.fps;

  double alongAt(double t) => _at(along, t);

  CatchEffect _mirrored(double seconds) => CatchEffect(
    effect,
    at: _round(seconds - end),
    until: _round(seconds - at),
    backward: !backward,
    tint: tint,
    scale: scale,
    scaleEnd: scaleEnd,
    along: _back(along, seconds),
    arc: arc,
    up: up,
    ground: ground,
    follow: follow,
  );

  Map<String, Object?> toJson() => {
    'effect': effect,
    'at': at,
    'until': _round(end),
    'backward': backward,
    'loop': fx.loop,
    'tint': '#${tint.toRadixString(16).padLeft(8, '0').toUpperCase()}',
    'scale': [scale, scaleEnd ?? scale],
    'along': _keys(along),
    'arc': arc,
    'up': up,
    'ground': ground,
    'follow': follow,
    'aimed': fx.aimDegrees != null,
  };
}

/// One direction of a look: what the body and the effects do over its
/// [seconds].
class CatchPass {
  const CatchPass({
    required this.seconds,
    this.shown = const [(0, 1)],
    this.lit = const [(0, 0)],
    this.size = const [(0, 1)],
    this.wide = const [(0, 1)],
    this.tall = const [(0, 1)],
    this.spin = const [(0, 0)],
    this.shake = const [(0, 0)],
    this.rise = const [(0, 0)],
    this.drop = const [(0, 0)],
    this.travel = const [(0, 0)],
    this.arc = 0,
    this.effects = const [],
  });

  final double seconds;

  /// How much of the body is there: pieces with a key at or past it are
  /// not drawn (1: all of it, 0: none).
  final CatchTrack shown;

  /// How much of what is there is in the look's colour: the pieces with
  /// keys within this much below [shown] (1: all of it).
  final CatchTrack lit;

  /// The body's size, and its width (and depth) and height on top of it.
  final CatchTrack size, wide, tall;

  /// Turns about its upright axis.
  final CatchTrack spin;

  /// How hard it shakes, over its size.
  final CatchTrack shake;

  /// How far it is lifted (sunk, below 0), in its own heights.
  final CatchTrack rise;

  /// How far a body off the ground is set down: 0 where it floats, 1 its
  /// lowest point on the ground.
  final CatchTrack drop;

  /// How far it is carried to the point (0 where it stood, 1 there), on a
  /// way that arcs [arc] of its length high.
  final CatchTrack travel;
  final double arc;

  final List<CatchEffect> effects;

  Map<String, CatchTrack> get tracks => {
    'shown': shown,
    'lit': lit,
    'size': size,
    'wide': wide,
    'tall': tall,
    'spin': spin,
    'shake': shake,
    'rise': rise,
    'drop': drop,
    'travel': travel,
  };

  /// The same pass played backwards: every track and effect mirrored in
  /// time, every effect's frames in the other order.
  CatchPass get mirrored => CatchPass(
    seconds: seconds,
    shown: _back(shown, seconds),
    lit: _back(lit, seconds),
    size: _back(size, seconds),
    wide: _back(wide, seconds),
    tall: _back(tall, seconds),
    spin: _back(spin, seconds),
    shake: _back(shake, seconds),
    rise: _back(rise, seconds),
    drop: _back(drop, seconds),
    travel: _back(travel, seconds),
    arc: arc,
    effects: [for (final e in effects.reversed) e._mirrored(seconds)],
  );

  Map<String, Object?> toJson() => {
    'seconds': seconds,
    'arc': arc,
    'tracks': {for (final e in tracks.entries) e.key: _keys(e.value)},
    'effects': [for (final e in effects) e.toJson()],
  };
}

/// How the body's lit pieces are drawn.
enum CatchBody {
  /// In the look's colour, flat and unlit: a cut-out of light.
  flat,

  /// In the look's colour, lit and shaded as the model is: a statue.
  shaded,

  /// The model's own picture and light, multiplied by the look's colour.
  tinted,

  /// See-through, coloured like glass, with bright rims and glints.
  glass,

  /// Glowing: the colour added to what is behind, brighter at the rims.
  glow,
}

/// A look: the way in ([into]) and the way out.
class CatchLook {
  const CatchLook({
    required this.name,
    required this.what,
    this.elements = const [],
    this.from = RevealFrom.bottom,
    this.noise = 0.3,
    this.colour = 0xFFFFFFFF,
    this.hold = 0.5,
    this.body = CatchBody.flat,
    this.rim,
    this.rimWidth = 0.06,
    required this.into,
    this.out,
    this.whatOut = '',
  });

  final String name;

  /// What happens, in a line.
  final String what;

  /// The elements it is the look of (none: it belongs to no element).
  final List<String> elements;

  /// The order the body's pieces go in: the reveal.dart key.
  final RevealFrom from;
  final double noise;

  /// The colour the body's lit pieces are drawn in (0xAARRGGBB), unlit.
  final int colour;

  /// The point of the body its scaling and turning are about, and that is
  /// carried to the point: 0 its lowest point, 1 its top.
  final double hold;

  /// How the lit pieces are drawn.
  final CatchBody body;

  /// The colour of the lit pieces' two ends, the [rimWidth] of them next
  /// to `shown` and next to the plain ones (flat, unlit: bright lines
  /// running over the body); null: none.
  final int? rim;
  final double rimWidth;

  final CatchPass into;

  /// The way out, where it is not [into] played backwards.
  final CatchPass? out;

  /// The way out in words: an entrance of its own, nothing of it the way
  /// in played backwards.
  final String whatOut;

  CatchPass get outPass => out ?? into.mirrored;

  /// The body's pieces' keys, as a [Reveal] (its own timing is one plain
  /// sweep over the way out, for a game that has nothing finer).
  Reveal get reveal => Reveal(
    seconds: outPass.seconds,
    from: from,
    noise: noise,
    edge: 0.12,
    edgeColour: colour,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'what': what,
    if (whatOut.isNotEmpty) 'whatOut': whatOut,
    'elements': elements,
    'reveal': reveal.toJson(),
    'hold': hold,
    'body': {
      'style': body.name,
      if (rim != null) ...{
        'rim': '#${rim!.toRadixString(16).padLeft(8, '0').toUpperCase()}',
        'rimWidth': rimWidth,
      },
    },
    'in': into.toJson(),
    'out': outPass.toJson(),
  };
}

/// The creature has become something small: a mote on its way to the
/// point from [t0] to [t1], gathering speed.
CatchEffect _mote(
  double t0,
  double t1,
  int tint, {
  double arc = 0,
  double up = 0.5,
  double scale = 1,
  bool ground = false,
  String effect = 'catch_mote',
}) => CatchEffect(
  effect,
  at: t0,
  until: t1,
  tint: tint,
  scale: scale,
  scaleEnd: scale * 0.6,
  along: [(t0, 0), ((t0 + t1) / 2, 0.35), (t1, 1)],
  arc: arc,
  up: up,
  ground: ground,
);

/// It braces before it goes: a dip and a stretch. (On the way out, the
/// same backwards: it lands, overshoots and settles.)
const CatchTrack _braceTall = [(0, 1), (0.1, 0.86), (0.2, 1.1), (0.3, 1)];
const CatchTrack _braceWide = [(0, 1), (0.1, 1.12), (0.2, 0.93), (0.3, 1)];

/// Something at the point ([body]: where the creature stands) at [t].
CatchEffect _fx(
  String effect,
  double t,
  int tint, {
  double scale = 1,
  bool backward = false,
  bool body = false,
  bool ground = false,
  double up = 0.5,
}) => CatchEffect(
  effect,
  at: t,
  tint: tint,
  scale: scale,
  backward: backward,
  along: [(0, body ? 0 : 1)],
  ground: ground,
  up: up,
);

/// Something shot from the point to where the creature will stand, from
/// [t0] to [t1]: the start of a way out.
CatchEffect _shot(
  double t0,
  double t1,
  int tint, {
  double arc = 0,
  double up = 0.5,
  double scale = 1,
  bool ground = false,
  String effect = 'catch_mote',
}) => CatchEffect(
  effect,
  at: t0,
  until: t1,
  tint: tint,
  scale: scale,
  scaleEnd: scale * 0.5,
  along: [(t0, 1), (t1, 0)],
  arc: arc,
  up: up,
  ground: ground,
);

/// It goes in at the point.
CatchEffect _arrive(double t, int tint, {double scale = 0.8}) => CatchEffect(
  'catch_twinkle',
  at: t,
  tint: tint,
  scale: scale,
  along: const [(0, 1)],
);

/// The elements a game's creatures can be of, each with its look.
const catchElements = {
  'normal': 'light',
  'fire': 'flame',
  'water': 'water',
  'electric': 'electric',
  'grass': 'grass',
  'ice': 'ice',
  'fighting': 'fighting',
  'poison': 'poison',
  'ground': 'ground',
  'flying': 'flying',
  'psychic': 'psychic',
  'bug': 'bug',
  'rock': 'rock',
  'ghost': 'ghost',
  'dragon': 'dragon',
  'dark': 'dark',
  'steel': 'steel',
};

/// The looks.
final catchLooks = <CatchLook>[
  CatchLook(
    name: 'disintegrate',
    what:
        'It braces, then comes apart from the top down behind a bright '
        'line into chips that stream away to the point, where the last '
        'bits are drawn in.',
    noise: 0.6,
    colour: 0xFFFFE6B0,
    body: CatchBody.tinted,
    rim: 0xFFFFFFFF,
    rimWidth: 0.05,
    into: CatchPass(
      seconds: 1.6,
      tall: _braceTall,
      wide: _braceWide,
      lit: const [(0.1, 0), (0.3, 0.22)],
      shown: const [(0.3, 1), (1.0, 0)],
      effects: [
        const CatchEffect('catch_specks', at: 0.25, tint: 0xFFE8D8B8),
        _mote(0.5, 0.95, 0xFFD8CCB8, arc: 0.2, effect: 'catch_wisp'),
        _mote(0.7, 1.15, 0xFFE8DCC8, arc: -0.12, effect: 'catch_wisp'),
        _mote(0.9, 1.3, 0xFFD8CCB8, arc: 0.1, scale: 0.7, effect: 'catch_wisp'),
        _fx('catch_gather', 1.0, 0xFFFFE6B0, backward: true),
      ],
    ),
    whatOut:
        'Chips shoot in from the point in three streams and circle in '
        'on the spot; it is built from the feet up behind a bright '
        'line, and the last piece lands with a jolt and a shock over '
        'the ground.',
    out: CatchPass(
      seconds: 1.6,
      shown: const [(0.3, 0), (1.0, 1)],
      lit: const [(0, 0.22), (1.0, 0.22), (1.2, 0)],
      tall: const [(1.0, 1), (1.08, 1.1), (1.18, 0.94), (1.3, 1)],
      wide: const [(1.0, 1), (1.08, 0.93), (1.18, 1.04), (1.3, 1)],
      shake: const [(0, 0), (0.98, 0), (1.0, 0.03), (1.15, 0)],
      effects: [
        _shot(0, 0.25, 0xFFD8CCB8, arc: 0.2, effect: 'catch_wisp'),
        _shot(0.08, 0.33, 0xFFE8DCC8, arc: -0.15, effect: 'catch_wisp'),
        _shot(
          0.16,
          0.41,
          0xFFD8CCB8,
          arc: 0.1,
          scale: 0.7,
          effect: 'catch_wisp',
        ),
        _fx('catch_converge', 0.2, 0xFFE8D8B8, body: true),
        _fx('catch_shock', 1.0, 0xFFFFE6B0, body: true, ground: true),
      ],
    ),
  ),
  CatchLook(
    name: 'smoke',
    what:
        'It goes grey and thins away speck by speck, stretching upwards '
        'inside a swelling cloud of smoke; two knots of the smoke curl to '
        'the point, where a smoke ring closes on them.',
    noise: 1,
    colour: 0xFFE4E4EE,
    body: CatchBody.shaded,
    into: CatchPass(
      seconds: 1.6,
      lit: const [(0, 0), (0.25, 0.6)],
      shown: const [(0.2, 1), (0.8, 0)],
      tall: const [(0, 1), (0.1, 0.9), (0.3, 1.05), (0.8, 1.25)],
      wide: const [(0, 1), (0.1, 1.08), (0.3, 1), (0.8, 0.85)],
      effects: [
        const CatchEffect('catch_puff', at: 0.1),
        _mote(0.6, 1.1, 0xFFF0F0F6, arc: 0.3, effect: 'catch_wisp'),
        _mote(0.75, 1.25, 0xFFD0D0DC, arc: -0.2, effect: 'catch_wisp'),
        _fx('catch_smoke_ring', 1.0, 0xFFE8E8F0),
      ],
    ),
    whatOut:
        'A knot of smoke curls in from the point and swells into a '
        'cloud; the creature is standing in it when it thins, swells '
        'a little itself, and shakes off the last of the smoke as it '
        'is blown away.',
    out: CatchPass(
      seconds: 1.7,
      shown: const [(0.7, 0), (0.72, 1)],
      size: const [(0.7, 0.85), (0.95, 1.06), (1.1, 1)],
      shake: const [(0, 0), (1.1, 0), (1.15, 0.03), (1.4, 0.03), (1.5, 0)],
      effects: [
        _shot(0, 0.3, 0xFFF0F0F6, arc: 0.3, effect: 'catch_wisp'),
        _fx('catch_puff', 0.25, 0xFFFFFFFF, body: true),
        _fx('catch_blow', 0.68, 0xFFE8E8F0, body: true, ground: true),
      ],
    ),
  ),
  CatchLook(
    name: 'light',
    what:
        'It glows white from the feet up, light spreading on the ground, '
        'and is squeezed into a thin upright beam that shuts to a spark; '
        'the spark and two smaller ones shoot to the point, which flares. ',
    elements: const ['normal'],
    from: RevealFrom.top,
    noise: 0.15,
    colour: 0xFFFFF8E0,
    body: CatchBody.glow,
    rim: 0xFFFFFFFF,
    rimWidth: 0.08,
    into: CatchPass(
      seconds: 1.4,
      lit: const [(0.05, 0), (0.35, 1)],
      wide: const [(0, 1), (0.1, 1.1), (0.2, 0.95), (0.35, 1), (0.55, 0.1)],
      tall: const [
        (0, 1),
        (0.1, 0.88),
        (0.2, 1.08),
        (0.35, 1),
        (0.5, 1.35),
        (0.62, 0.06),
      ],
      shown: const [(0.62, 1), (0.64, 0)],
      effects: [
        _fx('catch_glow', 0.05, 0xFFFFF4C0, body: true, ground: true),
        _fx('catch_flare', 0.42, 0xFFFFFFFF, body: true, scale: 0.8),
        _mote(0.6, 0.9, 0xFFFFFFFF),
        _mote(0.66, 0.98, 0xFFFFF0B0, arc: 0.25, scale: 0.55),
        _mote(0.72, 1.06, 0xFFFFF0B0, arc: -0.25, scale: 0.45),
        _fx('catch_flare', 0.84, 0xFFFFFFFF),
      ],
    ),
    whatOut:
        'A spark shoots from the point; a beam of light comes down on '
        'the spot and the creature forms in it from the head down, '
        'glowing, the light spreading on the ground; the glow runs '
        'off it and a flare leaves it standing.',
    out: CatchPass(
      seconds: 1.6,
      shown: const [(0.35, 0), (0.9, 1)],
      lit: const [(0, 0.35), (0.9, 0.35), (1.2, 0)],
      size: const [(0.9, 1), (1.0, 1.08), (1.15, 1)],
      effects: [
        _shot(0, 0.2, 0xFFFFFFFF, arc: 0.4),
        _fx('catch_beam', 0.15, 0xFFFFFFF0, body: true, ground: true),
        _fx('catch_glow', 0.2, 0xFFFFF4C0, body: true, ground: true),
        _fx('catch_flare', 0.95, 0xFFFFF4C0, body: true, scale: 1.2),
      ],
    ),
  ),
  CatchLook(
    name: 'dark',
    what:
        'A dark spiral opens at the point; it goes black from the feet '
        'up behind a violet line, shreds of it stream ahead, and it is '
        'drawn out long and pulled in, spinning and shrinking, the last '
        'bits after it.',
    elements: const ['dark'],
    from: RevealFrom.top,
    noise: 0.6,
    colour: 0xFF2C1A4C,
    body: CatchBody.shaded,
    rim: 0xFFC080FF,
    rimWidth: 0.07,
    into: CatchPass(
      seconds: 1.7,
      tall: const [
        (0, 1),
        (0.1, 0.88),
        (0.2, 1.08),
        (0.3, 1),
        (0.55, 1),
        (0.9, 0.6),
      ],
      wide: const [
        (0, 1),
        (0.1, 1.1),
        (0.2, 0.95),
        (0.3, 1),
        (0.55, 1),
        (0.9, 1.45),
      ],
      lit: const [(0.1, 0), (0.5, 1)],
      travel: const [(0.55, 0), (0.7, -0.06), (1.0, 0.45), (1.25, 1)],
      spin: const [(0.7, 0), (1.25, 2.5)],
      size: const [(0.7, 1), (1.25, 0.06)],
      shown: const [(1.25, 1), (1.27, 0)],
      effects: [
        const CatchEffect(
          'catch_whirl',
          tint: 0xFF3A2068,
          scale: 0.9,
          along: [(0, 1)],
        ),
        _mote(
          0.35,
          0.8,
          0xFF4A2C80,
          arc: 0.3,
          scale: 0.7,
          effect: 'catch_wisp',
        ),
        _mote(
          0.5,
          0.95,
          0xFF2A1848,
          arc: -0.25,
          scale: 0.8,
          effect: 'catch_wisp',
        ),
        _fx('catch_gather', 1.1, 0xFF8050D0, backward: true, scale: 0.8),
      ],
    ),
    whatOut:
        'A shred of dark drops from the point to the ground, where a '
        'hole opens; bits fly up out of it and the creature climbs '
        'out, black, head first, rises a little too far and settles '
        'as the hole shuts and the black drains down off it.',
    out: CatchPass(
      seconds: 1.8,
      rise: const [(0.5, -1), (1.05, 0.12), (1.2, 0)],
      shown: const [(0.5, 0), (1.05, 1)],
      lit: const [(0, 1), (1.1, 1), (1.5, 0)],
      tall: const [(1.05, 1), (1.12, 1.08), (1.22, 0.93), (1.35, 1)],
      wide: const [(1.05, 1), (1.12, 0.95), (1.22, 1.05), (1.35, 1)],
      effects: [
        _shot(0, 0.3, 0xFF4A2C80, arc: 0.3, ground: true, effect: 'catch_wisp'),
        _fx(
          'catch_hole',
          0.2,
          0xFF5A3890,
          body: true,
          ground: true,
          scale: 0.8,
        ),
        _fx('catch_gather', 0.5, 0xFF8050D0, body: true, ground: true),
      ],
    ),
  ),
  CatchLook(
    name: 'flame',
    what:
        'It braces and glows; flames climb it and burn it away from the '
        'ground up, firelight on the ground, and a ball of fire with '
        'embers after it shoots to the point and bursts.',
    elements: const ['fire'],
    from: RevealFrom.top,
    noise: 0.35,
    colour: 0xFFFF7A28,
    hold: 0.3,
    body: CatchBody.tinted,
    rim: 0xFFFFF4A0,
    rimWidth: 0.08,
    into: CatchPass(
      seconds: 1.6,
      tall: _braceTall,
      wide: _braceWide,
      lit: const [(0, 0), (0.25, 0.45)],
      shown: const [(0.25, 1), (0.9, 0)],
      effects: [
        _fx('catch_glow', 0.1, 0xFFFF9020, body: true, ground: true),
        const CatchEffect('catch_flames', at: 0.1, ground: true),
        _mote(0.85, 1.12, 0xFFFFA020, up: 0.3),
        _mote(0.92, 1.2, 0xFFFF7010, up: 0.3, arc: 0.2, scale: 0.5),
        _mote(0.98, 1.27, 0xFFFFD040, up: 0.3, arc: -0.15, scale: 0.4),
        _fx('catch_fire_pop', 1.04, 0xFFFFFFFF),
      ],
    ),
    whatOut:
        'A ball of fire shoots from the point and a pillar of fire '
        'bursts from the ground where it lands, firelight round it; '
        'the creature swells up inside the fire, red hot, and cools '
        'from the head down as the pillar dies and the last embers '
        'pop off it.',
    out: CatchPass(
      seconds: 1.7,
      shown: const [(0.45, 0), (0.5, 1)],
      lit: const [(0, 1), (0.7, 1), (1.2, 0)],
      size: const [(0.45, 0.7), (0.75, 1.12), (0.95, 0.97), (1.1, 1)],
      effects: [
        _shot(0, 0.25, 0xFFFFA020, up: 0.3),
        _fx('catch_fire_pillar', 0.22, 0xFFFFFFFF, body: true, ground: true),
        _fx('catch_glow', 0.22, 0xFFFF9020, body: true, ground: true),
        _fx(
          'catch_fire_pop',
          0.95,
          0xFFFFFFFF,
          body: true,
          up: 0.6,
          scale: 1.2,
        ),
      ],
    ),
  ),
  CatchLook(
    name: 'water',
    what:
        'It turns to water, slumps into a puddle with a splash, and a '
        'drop leaps from the puddle to the point.',
    elements: const ['water'],
    noise: 0.2,
    colour: 0xFF5CB8FF,
    body: CatchBody.glass,
    rim: 0xFFE8F8FF,
    hold: 0,
    into: CatchPass(
      seconds: 1.5,
      lit: const [(0, 0), (0.3, 1)],
      wide: const [
        (0.3, 1),
        (0.4, 1.12),
        (0.5, 0.94),
        (0.6, 1.1),
        (0.95, 1.35),
      ],
      tall: const [
        (0.3, 1),
        (0.4, 0.92),
        (0.5, 1.06),
        (0.6, 0.92),
        (0.95, 0.3),
      ],
      shown: const [(0.5, 1), (0.95, 0)],
      effects: [
        const CatchEffect(
          'catch_splash',
          at: 0.5,
          tint: 0xFF7CC8FF,
          ground: true,
        ),
        _mote(0.7, 1.0, 0xFF7CC8FF, arc: 0.55, up: 0, scale: 0.6),
        _mote(0.8, 1.1, 0xFFBCE4FF, arc: 0.4, up: 0, scale: 0.8),
        _mote(0.9, 1.2, 0xFF7CC8FF, arc: 0.5, up: 0, scale: 0.5),
        _fx('catch_drops', 0.94, 0xFFBCE4FF),
      ],
    ),
    whatOut:
        'A wave rolls in over the ground from the point and breaks on '
        'the spot in a great splash; the creature stands up out of '
        'the falling water, all water itself, overshoots and settles '
        'as the water runs off it and the last drops fall.',
    out: CatchPass(
      seconds: 1.7,
      shown: const [(0.45, 0), (0.5, 1)],
      tall: const [(0.45, 0.25), (0.8, 1.12), (0.95, 0.96), (1.1, 1)],
      wide: const [(0.45, 1.4), (0.8, 0.92), (0.95, 1.03), (1.1, 1)],
      lit: const [(0, 1), (0.8, 1), (1.35, 0)],
      effects: [
        const CatchEffect(
          'catch_wave',
          until: 0.47,
          tint: 0xFF7CC8FF,
          along: [(0, 1), (0.45, 0)],
          ground: true,
        ),
        _fx('catch_splash', 0.42, 0xFF7CC8FF, body: true, ground: true),
        _fx('catch_glow', 0.45, 0xFF9CD8FF, body: true, ground: true),
        _fx('catch_drops', 1.1, 0xFFBCE4FF, body: true, ground: true),
      ],
    ),
  ),
  CatchLook(
    name: 'electric',
    what:
        'It flickers and shakes under lightning, snaps to a thin upright '
        'line and is gone; a spark jumps to the point.',
    elements: const ['electric'],
    noise: 1,
    colour: 0xFFFFF25A,
    body: CatchBody.glow,
    rim: 0xFFFFFFFF,
    into: CatchPass(
      seconds: 1.2,
      lit: const [
        (0, 0),
        (0.06, 1),
        (0.12, 0),
        (0.18, 1),
        (0.24, 0),
        (0.3, 1),
        (0.36, 0.2),
        (0.42, 1),
      ],
      shake: const [(0, 0), (0.04, 0.05), (0.5, 0.05), (0.55, 0)],
      wide: const [(0.45, 1), (0.55, 0.05)],
      tall: const [(0.45, 1), (0.55, 1.35), (0.65, 0.02)],
      shown: const [(0.65, 1), (0.66, 0)],
      effects: [
        const CatchEffect('catch_bolts', tint: 0xFFFFF060),
        _mote(0.62, 0.82, 0xFFFFF060),
        _mote(0.68, 0.9, 0xFFFFFFFF, arc: 0.2, scale: 0.5),
        const CatchEffect(
          'catch_bolts',
          at: 0.74,
          until: 1.19,
          tint: 0xFFFFF8A0,
          scale: 0.4,
          along: [(0, 1)],
        ),
      ],
    ),
    whatOut:
        'A spark jumps from the point and a bolt of lightning strikes '
        'the spot; the creature is there in the flash, stretched '
        'tall, flickering between light and itself and shaking as the '
        'last arcs crackle off it.',
    out: CatchPass(
      seconds: 1.3,
      shown: const [(0.2, 0), (0.22, 1)],
      lit: const [
        (0.2, 1),
        (0.3, 1),
        (0.36, 0),
        (0.42, 1),
        (0.5, 0),
        (0.56, 1),
        (0.66, 0.2),
        (0.72, 1),
        (0.8, 0),
      ],
      shake: const [(0, 0), (0.2, 0), (0.22, 0.04), (0.7, 0.04), (0.8, 0)],
      tall: const [(0.2, 1.3), (0.35, 0.92), (0.5, 1)],
      wide: const [(0.2, 0.6), (0.35, 1.06), (0.5, 1)],
      effects: [
        _shot(0, 0.15, 0xFFFFF060, arc: 0.5),
        _fx('catch_strike', 0.15, 0xFFFFF8A0, body: true, ground: true),
        _fx('catch_glow', 0.15, 0xFFFFF060, body: true, ground: true),
        const CatchEffect(
          'catch_bolts',
          at: 0.25,
          until: 1.06,
          tint: 0xFFFFF060,
        ),
      ],
    ),
  ),
  CatchLook(
    name: 'grass',
    what:
        'Leaves whirl up round it as it greens from the feet; it draws in '
        'to a thin shoot that sinks to a seed, and the seed hops to the '
        'point.',
    elements: const ['grass'],
    from: RevealFrom.top,
    noise: 0.25,
    colour: 0xFF9CF060,
    hold: 0,
    body: CatchBody.tinted,
    rim: 0xFFF0FFB0,
    into: CatchPass(
      seconds: 1.6,
      lit: const [(0.15, 0), (0.55, 1)],
      wide: const [(0.5, 1), (0.8, 0.1)],
      tall: const [(0.75, 1), (1.0, 0.04)],
      shown: const [(1.0, 1), (1.02, 0)],
      effects: [
        const CatchEffect('catch_leaves', tint: 0xFF6CCB3A),
        _mote(1.0, 1.25, 0xFF86E04C, arc: 0.5, up: 0),
        _mote(1.06, 1.33, 0xFFC8F080, arc: 0.35, up: 0, scale: 0.5),
        _fx('catch_gather', 1.04, 0xFF86E04C, backward: true, scale: 0.8),
      ],
    ),
    whatOut:
        'A seed arcs from the point into the ground; a bud shoots up, '
        'swells and bursts open, and the creature is inside, small '
        'and green, growing to its size as the petals fall and the '
        'green fades from it.',
    out: CatchPass(
      seconds: 1.7,
      shown: const [(0.8, 0), (0.86, 1)],
      size: const [(0.8, 0.6), (1.05, 1.1), (1.2, 1)],
      lit: const [(0, 1), (0.9, 1), (1.3, 0)],
      effects: [
        _shot(0, 0.25, 0xFF86E04C, arc: 0.5, up: 0, scale: 0.6),
        _fx('catch_bud', 0.2, 0xFF7CD844, body: true, ground: true),
        _fx('catch_glow', 0.65, 0xFF9CF060, body: true, ground: true),
      ],
    ),
  ),
  CatchLook(
    name: 'ice',
    what:
        'Frost runs down it until it stands frozen; it shatters all at '
        'once into shards, and a glint of ice flies to the point.',
    elements: const ['ice'],
    noise: 0.08,
    colour: 0xFFA8E4FF,
    body: CatchBody.glass,
    rim: 0xFFFFFFFF,
    rimWidth: 0.08,
    into: CatchPass(
      seconds: 1.5,
      tall: _braceTall,
      wide: _braceWide,
      lit: const [(0.05, 0), (0.45, 1)],
      shown: const [(0.6, 1), (0.66, 0)],
      effects: [
        const CatchEffect('catch_shards', at: 0.6, tint: 0xFFCDF0FF),
        _mote(0.8, 1.05, 0xFFCDF0FF),
        _mote(0.86, 1.13, 0xFFFFFFFF, arc: 0.2, scale: 0.5),
        _mote(0.92, 1.2, 0xFFCDF0FF, arc: -0.2, scale: 0.4),
        _fx('catch_shards', 0.55, 0xFFE8F8FF, scale: 0.35, backward: true),
      ],
    ),
    whatOut:
        'A shard shoots from the point and a block of ice grows up '
        'from the ground in spikes; the creature can be seen frozen '
        'inside it; the block shakes, cracks and bursts into flying '
        'shards, and the creature pops free.',
    out: CatchPass(
      seconds: 1.9,
      shown: const [(0.4, 0), (0.45, 1)],
      lit: const [(0, 1), (0.92, 1), (0.96, 0)],
      shake: const [(0, 0), (0.7, 0), (0.72, 0.025), (0.92, 0.035), (0.95, 0)],
      tall: const [(0.92, 1), (1.0, 1.1), (1.12, 0.96), (1.25, 1)],
      wide: const [(0.92, 1), (1.0, 0.94), (1.12, 1.03), (1.25, 1)],
      effects: [
        _shot(0, 0.2, 0xFFCDF0FF),
        _fx('catch_ice_block', 0.18, 0xFFBFEAFF, body: true, ground: true),
        _fx('catch_shards', 0.9, 0xFFCDF0FF, body: true),
        _fx('catch_flare', 0.92, 0xFFE8F8FF, body: true),
      ],
    ),
  ),
  CatchLook(
    name: 'fighting',
    what:
        'It crouches, springs and leaps in a high arc to the point, '
        'getting smaller as it goes, and lands with a knock.',
    elements: const ['fighting'],
    noise: 0,
    hold: 0,
    into: const CatchPass(
      seconds: 1.3,
      tall: [(0, 1), (0.18, 0.72), (0.3, 1.2), (0.45, 1)],
      wide: [(0, 1), (0.18, 1.18), (0.3, 0.88), (0.45, 1)],
      travel: [(0.28, 0), (0.8, 1)],
      arc: 0.4,
      spin: [(0.28, 0), (0.8, 1)],
      size: [(0.3, 1), (0.8, 0.12)],
      shown: [(0.8, 1), (0.81, 0)],
      effects: [
        CatchEffect('catch_dust', at: 0.26, tint: 0xFFE8DCC8, ground: true),
        CatchEffect('catch_impact', at: 0.78, along: [(0, 1)]),
      ],
    ),
    whatOut:
        'A ball shoots up from the point and the creature drops out '
        'of the sky onto the spot, stretched long; it lands hard, '
        'flattens, a shock and dust running out over the ground, and '
        'springs back up to stand.',
    out: CatchPass(
      seconds: 1.5,
      shown: const [(0.15, 0), (0.16, 1)],
      rise: const [(0.15, 3.2), (0.42, 0)],
      tall: const [
        (0.15, 1.25),
        (0.42, 1.25),
        (0.5, 0.68),
        (0.62, 1.15),
        (0.75, 1),
      ],
      wide: const [
        (0.15, 0.85),
        (0.42, 0.85),
        (0.5, 1.25),
        (0.62, 0.92),
        (0.75, 1),
      ],
      shake: const [(0, 0), (0.42, 0), (0.44, 0.05), (0.6, 0)],
      effects: [
        _shot(0, 0.18, 0xFFFFFFFF, arc: 1.2, up: 1.5),
        _fx('catch_shock', 0.42, 0xFFFFFFFF, body: true, ground: true),
        _fx('catch_dust', 0.42, 0xFFE8DCC8, body: true, ground: true),
        _fx('catch_impact', 0.42, 0xFFFFFFFF, body: true, up: 0.2),
      ],
    ),
  ),
  CatchLook(
    name: 'poison',
    what:
        'Blotches spread over it as bubbles rise; it swells, wobbles and '
        'bursts in a splash, and a drop of it arcs to the point.',
    elements: const ['poison'],
    from: RevealFrom.top,
    noise: 0.7,
    colour: 0xFFB45AE6,
    hold: 0,
    body: CatchBody.tinted,
    rim: 0xFFF0B0FF,
    into: CatchPass(
      seconds: 1.6,
      lit: const [(0, 0), (0.4, 1)],
      size: const [(0.35, 1), (0.62, 1.28)],
      wide: const [(0.35, 1), (0.44, 1.1), (0.53, 0.94), (0.62, 1.08)],
      tall: const [(0.35, 1), (0.44, 0.93), (0.53, 1.08), (0.62, 0.96)],
      shown: const [(0.62, 1), (0.64, 0)],
      effects: [
        const CatchEffect('catch_bubbles', tint: 0xFFC878F0, ground: true),
        const CatchEffect('catch_splash', at: 0.6, tint: 0xFFA040E0, up: 0.3),
        _mote(0.8, 1.15, 0xFFB45AE6, arc: 0.4),
        _mote(0.88, 1.24, 0xFFD890FF, arc: 0.6, scale: 0.55),
        _mote(0.95, 1.3, 0xFF9040D0, arc: 0.25, scale: 0.45),
        _fx('catch_bubbles', 0.18, 0xFFC878F0, scale: 0.3),
      ],
    ),
    whatOut:
        'A blob arcs from the point and a puddle of ooze wells up on '
        'the ground, bubbling; a purple lump swells out of it, too '
        'big, sinks back and firms into the creature as the purple '
        'runs down off it and the puddle draws in.',
    out: CatchPass(
      seconds: 1.8,
      shown: const [(0.6, 0), (0.64, 1)],
      size: const [(0.6, 0.2), (0.9, 1.3), (1.05, 0.9), (1.2, 1)],
      wide: const [(0.6, 1.3), (0.9, 1.1), (1.05, 1.08), (1.2, 1)],
      lit: const [(0, 1), (1.15, 1), (1.6, 0)],
      effects: [
        _shot(0, 0.3, 0xFFB45AE6, arc: 0.5, up: 0),
        _fx('catch_ooze', 0.25, 0xFFA040E0, body: true, ground: true),
        _fx('catch_bubbles', 0.3, 0xFFC878F0, body: true, ground: true),
        _fx('catch_drops', 1.2, 0xFFC878F0, body: true, ground: true),
      ],
    ),
  ),
  CatchLook(
    name: 'ground',
    what:
        'It sinks straight down into the ground in a ring of dust (one '
        'that floats sets down first), and a puff of dust runs to the '
        'point.',
    elements: const ['ground'],
    from: RevealFrom.top,
    noise: 0,
    colour: 0xFFC9A468,
    hold: 0,
    body: CatchBody.tinted,
    into: CatchPass(
      seconds: 1.6,
      drop: const [(0, 0), (0.18, 1)],
      lit: const [(0.18, 0), (0.25, 0.06)],
      shake: const [(0.2, 0), (0.25, 0.025), (0.9, 0.025), (0.95, 0)],
      rise: const [(0.2, 0), (0.95, -1)],
      shown: const [(0.2, 1), (0.95, 0)],
      effects: [
        const CatchEffect(
          'catch_dust',
          at: 0.16,
          tint: 0xFFD8BC8C,
          ground: true,
        ),
        const CatchEffect(
          'catch_dust',
          at: 0.6,
          tint: 0xFFD8BC8C,
          scale: 0.7,
          ground: true,
        ),
        _mote(
          0.95,
          1.3,
          0xFFD8BC8C,
          arc: 0.3,
          ground: true,
          effect: 'catch_wisp',
        ),
        _fx('catch_gather', 1.04, 0xFFD8BC8C, backward: true, scale: 0.7),
      ],
    ),
    whatOut:
        'Dust runs along the ground from the point; the ground shakes '
        'and bursts, clods flying, and the creature is thrown up out '
        'of it, a little into the air, and drops back onto its feet '
        'with a shock.',
    out: CatchPass(
      seconds: 1.5,
      rise: const [(0.3, -1), (0.5, 0.25), (0.68, 0)],
      shown: const [(0.3, 0), (0.5, 1)],
      lit: const [(0, 0.1), (0.5, 0.1), (0.6, 0)],
      shake: const [(0, 0), (0.25, 0), (0.3, 0.04), (0.55, 0.03), (0.75, 0)],
      tall: const [(0.68, 1), (0.76, 0.85), (0.88, 1.06), (1.0, 1)],
      wide: const [(0.68, 1), (0.76, 1.12), (0.88, 0.96), (1.0, 1)],
      effects: [
        _shot(0, 0.28, 0xFFD8BC8C, ground: true, effect: 'catch_wisp'),
        _fx('catch_erupt', 0.3, 0xFFC9A468, body: true, ground: true),
        _fx('catch_shock', 0.68, 0xFFF0DCB0, body: true, ground: true),
      ],
    ),
  ),
  CatchLook(
    name: 'flying',
    what:
        'Feathers whirl round it as it lifts off spinning faster and '
        'faster, shrinks in the air and swoops down to the point.',
    elements: const ['flying'],
    noise: 0,
    into: CatchPass(
      seconds: 1.6,
      spin: const [(0.1, 0), (0.6, 1), (1.0, 3), (1.35, 5)],
      rise: const [(0.2, 0), (0.95, 0.9)],
      size: const [(0.55, 1), (1.0, 0.25), (1.35, 0.08)],
      travel: const [(0.95, 0), (1.35, 1)],
      shown: const [(1.35, 1), (1.36, 0)],
      effects: [
        const CatchEffect('catch_feathers', follow: true),
        _mote(
          0.7,
          1.15,
          0xFFFFFFFF,
          arc: 0.5,
          up: 1.2,
          scale: 0.6,
          effect: 'catch_wisp',
        ),
        _fx('catch_feathers', 0.05, 0xFFFFFFFF, scale: 0.3),
      ],
    ),
    whatOut:
        'The creature itself swoops in from the point, small and '
        'growing, feathers whirling round it, glides down onto the '
        'spot on a gust that blows dust out over the ground, and '
        'settles.',
    out: CatchPass(
      seconds: 1.6,
      arc: 0.6,
      shown: const [(0, 0), (0.05, 1)],
      size: const [(0, 0.1), (0.55, 1)],
      travel: const [(0, 1), (0.6, 0)],
      rise: const [(0, 0), (0.6, 0.35), (0.9, 0)],
      tall: const [(0.9, 1), (0.98, 0.9), (1.1, 1.05), (1.22, 1)],
      wide: const [(0.9, 1), (0.98, 1.08), (1.1, 0.97), (1.22, 1)],
      effects: [
        const CatchEffect('catch_feathers', at: 0.05, follow: true),
        _fx('catch_dust', 0.55, 0xFFF4F4FF, body: true, ground: true),
      ],
    ),
  ),
  CatchLook(
    name: 'psychic',
    what:
        'Rings close on it as it turns pink; it shuts like an old '
        'television, to a flat line and then a dot, and blinks across to '
        'the point with nothing in between.',
    elements: const ['psychic'],
    noise: 1,
    colour: 0xFFFF7ADF,
    body: CatchBody.glow,
    rim: 0xFFFFFFFF,
    into: CatchPass(
      seconds: 1.4,
      lit: const [(0.1, 0), (0.45, 1)],
      tall: const [(0.5, 1), (0.68, 0.035)],
      wide: const [(0.5, 1), (0.68, 1.3), (0.85, 0.02)],
      shown: const [(0.85, 1), (0.86, 0)],
      effects: [
        const CatchEffect('catch_rings', tint: 0xFFFF8AE6),
        const CatchEffect(
          'catch_twinkle',
          at: 0.8,
          tint: 0xFFFF8AE6,
          scale: 0.6,
        ),
        _fx('catch_rings', 0.3, 0xFFFFB0F0, scale: 0.3),
      ],
    ),
    whatOut:
        'A sign opens on the ground and rings close on the spot; the '
        'creature unfolds out of a thin line, turning to face front, '
        'glowing, and a flare leaves it standing as the sign shuts.',
    out: CatchPass(
      seconds: 1.6,
      shown: const [(0.55, 0), (0.57, 1)],
      wide: const [(0.55, 0.02), (0.9, 1.1), (1.05, 1)],
      spin: const [(0.55, 0.5), (0.95, 0)],
      lit: const [(0, 1), (0.9, 1), (1.25, 0)],
      effects: [
        _shot(0, 0.2, 0xFFFF8AE6, scale: 0.6),
        _fx(
          'catch_sigil',
          0.05,
          0xFFFF8AE6,
          body: true,
          ground: true,
          scale: 0.85,
        ),
        _fx('catch_rings', 0.1, 0xFFFFB0F0, body: true),
        _fx('catch_flare', 0.95, 0xFFFFB0F0, body: true, scale: 1.2),
      ],
    ),
  ),
  CatchLook(
    name: 'bug',
    what:
        'Pieces of it lift off one by one into a swarm of specks, and the '
        'swarm streams to the point, closing up.',
    elements: const ['bug'],
    noise: 1,
    colour: 0xFFB4D84A,
    body: CatchBody.tinted,
    rim: 0xFFF0FF90,
    rimWidth: 0.04,
    into: CatchPass(
      seconds: 1.6,
      tall: _braceTall,
      wide: _braceWide,
      lit: const [(0, 0), (0.12, 0.25)],
      shown: const [(0.1, 1), (0.8, 0)],
      effects: [
        const CatchEffect(
          'catch_swarm',
          at: 0.05,
          until: 1.35,
          tint: 0xFF3A4A10,
          scaleEnd: 0.35,
          along: [(0.8, 0), (1.05, 0.35), (1.3, 1)],
          arc: 0.2,
        ),
        _fx('catch_gather', 1.04, 0xFFB4D84A, backward: true, scale: 0.6),
      ],
    ),
    whatOut:
        'A swarm flies in from the point and an egg swells on the '
        'spot, quivering; it breaks, the shell flying off, and the '
        'creature is inside, small, growing to its size as the green '
        'fades from it.',
    out: CatchPass(
      seconds: 1.8,
      shown: const [(1.02, 0), (1.06, 1)],
      size: const [(1.02, 0.7), (1.2, 1.1), (1.35, 1)],
      lit: const [(0, 1), (1.1, 1), (1.5, 0)],
      effects: [
        const CatchEffect(
          'catch_swarm',
          until: 0.5,
          tint: 0xFF3A4A10,
          scale: 0.5,
          scaleEnd: 0.35,
          along: [(0, 1), (0.4, 0)],
          arc: 0.2,
        ),
        _fx('catch_cocoon', 0.35, 0xFFE0E8B0, body: true, ground: true),
        _fx('catch_gather', 1.05, 0xFFB4D84A, body: true),
      ],
    ),
  ),
  CatchLook(
    name: 'rock',
    what:
        'It turns to stone from the head down, shudders, and crumbles '
        'from the top in falling lumps; a pebble hops to the point.',
    elements: const ['rock'],
    noise: 0.3,
    colour: 0xFF9A8A78,
    hold: 0,
    body: CatchBody.shaded,
    rim: 0xFFE8DCC8,
    rimWidth: 0.05,
    into: CatchPass(
      seconds: 1.6,
      tall: _braceTall,
      wide: _braceWide,
      lit: const [(0, 0), (0.4, 1)],
      shake: const [(0.4, 0), (0.42, 0.02), (0.6, 0.02), (0.62, 0)],
      shown: const [(0.6, 1), (1.05, 0)],
      effects: [
        const CatchEffect(
          'catch_rocks',
          at: 0.45,
          tint: 0xFF94806C,
          ground: true,
        ),
        _mote(0.9, 1.15, 0xFFB09880, arc: 0.6, up: 0, scale: 0.6),
        _mote(1.0, 1.25, 0xFF94806C, arc: 0.5, up: 0),
        _mote(1.06, 1.33, 0xFF7A6A5A, arc: 0.4, up: 0, scale: 0.5),
        _fx('catch_impact', 1.04, 0xFFD8C8B0, scale: 0.6),
      ],
    ),
    whatOut:
        'A stone is lobbed high from the point and a boulder comes '
        'down on the spot; it splits in two, the halves falling '
        'apart, and the creature stands between them, stone grey, '
        'shaking, a shock and dust running out as the grey leaves it.',
    out: CatchPass(
      seconds: 1.6,
      shown: const [(0.45, 0), (0.47, 1)],
      lit: const [(0, 1), (0.55, 1), (1.0, 0)],
      shake: const [(0, 0), (0.43, 0), (0.45, 0.05), (0.65, 0)],
      tall: const [(0.45, 0.8), (0.6, 1.08), (0.75, 1)],
      wide: const [(0.45, 1.15), (0.6, 0.95), (0.75, 1)],
      effects: [
        _shot(0, 0.25, 0xFF94806C, arc: 1.0, up: 1.2, scale: 0.7),
        _fx('catch_boulder', 0.2, 0xFF9A8A78, body: true, ground: true),
        _fx('catch_shock', 0.45, 0xFFE8DCC8, body: true, ground: true),
        _fx('catch_dust', 0.45, 0xFFB8A890, body: true, ground: true),
      ],
    ),
  ),
  CatchLook(
    name: 'ghost',
    what:
        'It drifts up, fading out and in and out again, and what is left '
        'of it, a pale wisp, floats to the point.',
    elements: const ['ghost'],
    noise: 1,
    colour: 0xFFBBA6FF,
    body: CatchBody.glass,
    rim: 0xFFF0ECFF,
    rimWidth: 0.05,
    into: CatchPass(
      seconds: 1.7,
      lit: const [(0, 0), (0.2, 0.25)],
      shown: const [
        (0, 1),
        (0.25, 0.5),
        (0.4, 0.92),
        (0.6, 0.35),
        (0.75, 0.75),
        (1.05, 0),
      ],
      rise: const [(0, 0), (1.05, 0.3)],
      wide: const [(0, 1), (0.5, 1.08), (1.05, 0.8)],
      effects: [
        const CatchEffect(
          'catch_puff',
          at: 0.05,
          tint: 0xFFC8B8FF,
          scale: 0.6,
          follow: true,
        ),
        _mote(
          0.8,
          1.3,
          0xFFE0D8FF,
          arc: -0.3,
          up: 0.8,
          scale: 0.7,
          effect: 'catch_wisp',
        ),
        _mote(1.0, 1.5, 0xFFC8B8FF, arc: 0.3, up: 0.8, effect: 'catch_wisp'),
        _fx('catch_smoke_ring', 1.14, 0xFFC8B8FF, backward: true, scale: 0.8),
      ],
    ),
    whatOut:
        'A wisp drifts in from the point; pale flames gather round '
        'the spot and the creature swells out of a speck above it, '
        'see-through, turning, floats down and goes solid as the '
        'flames go out one by one.',
    out: CatchPass(
      seconds: 1.8,
      shown: const [(0.5, 0), (0.52, 1)],
      lit: const [(0, 1), (1.0, 1), (1.5, 0)],
      size: const [(0.5, 0.1), (0.85, 1.2), (1.05, 0.95), (1.2, 1)],
      rise: const [(0.5, 0.5), (1.3, 0)],
      spin: const [(0.5, 1), (1.1, 0)],
      effects: [
        _shot(0, 0.5, 0xFFC8B8FF, arc: 0.4, up: 0.8, effect: 'catch_wisp'),
        const CatchEffect(
          'catch_haunt',
          at: 0.4,
          until: 1.6,
          tint: 0xFFC8B8FF,
          follow: true,
        ),
        _fx('catch_glow', 0.6, 0xFFBBA6FF, body: true, ground: true),
      ],
    ),
  ),
  CatchLook(
    name: 'dragon',
    what:
        'Light climbs it from the feet; it stretches up into a pillar '
        'that shoots into the sky, and comes down on the point as a '
        'falling star with a flash.',
    elements: const ['dragon'],
    from: RevealFrom.top,
    noise: 0.12,
    colour: 0xFF8C7BFF,
    hold: 0,
    body: CatchBody.glow,
    rim: 0xFFFFFFFF,
    into: CatchPass(
      seconds: 1.5,
      lit: const [(0, 0), (0.35, 1)],
      tall: const [(0.4, 1), (0.7, 2.0)],
      wide: const [(0.4, 1), (0.7, 0.1)],
      rise: const [(0.68, 0), (0.9, 3)],
      shown: const [(0.9, 1), (0.91, 0)],
      effects: [
        const CatchEffect(
          'catch_pillar',
          at: 0.3,
          tint: 0xFFA090FF,
          ground: true,
        ),
        _mote(0.85, 1.1, 0xFFA090FF, up: 4, scale: 1.3),
        _mote(0.92, 1.17, 0xFFD0C8FF, up: 4, arc: 0.2, scale: 0.6),
        _fx('catch_flare', 0.94, 0xFFC0B4FF, scale: 1.1),
      ],
    ),
    whatOut:
        'A light shoots from the point and a pillar of light roars up '
        'from the ground; the creature winds up out of it, thin and '
        'spinning, swells to its size with a flare and a shock over '
        'the ground, and the glow runs down off it.',
    out: CatchPass(
      seconds: 1.6,
      shown: const [(0.4, 0), (0.42, 1)],
      tall: const [(0.4, 0.15), (0.8, 1.3), (0.95, 0.95), (1.1, 1)],
      wide: const [(0.4, 0.3), (0.8, 0.85), (0.95, 1.05), (1.1, 1)],
      spin: const [(0.4, 2), (0.95, 0)],
      lit: const [(0, 1), (0.85, 1), (1.3, 0)],
      effects: [
        _shot(0, 0.18, 0xFFA090FF, scale: 1.2),
        _fx('catch_pillar', 0.15, 0xFFA090FF, body: true, ground: true),
        _fx('catch_glow', 0.15, 0xFFA090FF, body: true, ground: true),
        _fx('catch_shock', 0.85, 0xFFC0B4FF, body: true, ground: true),
        _fx('catch_flare', 0.85, 0xFFC0B4FF, body: true, scale: 1.4),
      ],
    ),
  ),
  CatchLook(
    name: 'steel',
    what:
        'A straight line of plating runs down it; it folds up in hard '
        'steps, half as wide, half as tall, and again, to a small block '
        'that shoots to the point.',
    elements: const ['steel'],
    noise: 0,
    colour: 0xFFDCE6F2,
    body: CatchBody.shaded,
    rim: 0xFFFFFFFF,
    rimWidth: 0.1,
    into: CatchPass(
      seconds: 1.5,
      lit: const [(0, 0), (0.36, 1)],
      wide: const [(0.4, 1), (0.45, 0.5), (0.72, 0.5), (0.77, 0.12)],
      tall: const [(0.56, 1), (0.61, 0.5), (0.88, 0.5), (0.93, 0.12)],
      shown: const [(0.95, 1), (0.96, 0)],
      effects: [
        const CatchEffect(
          'catch_twinkle',
          at: 0.42,
          tint: 0xFFCBD6E2,
          scale: 0.5,
        ),
        const CatchEffect(
          'catch_twinkle',
          at: 0.74,
          tint: 0xFFCBD6E2,
          scale: 0.5,
        ),
        _mote(0.93, 1.08, 0xFFCBD6E2),
        _mote(0.98, 1.16, 0xFFFFFFFF, arc: 0.15, scale: 0.5),
        _fx('catch_impact', 0.94, 0xFFFFFFFF, scale: 0.5),
        _arrive(1.0, 0xFFFFFFFF, scale: 0.6),
      ],
    ),
    whatOut:
        'A glint shoots from the point and the creature is there as a '
        'small silver block; three hammer blows, sparks flying at '
        'each, knock it out to its width, its height and its full '
        'size; the last rings, and a bright line runs over it, '
        'leaving it as it is.',
    out: CatchPass(
      seconds: 1.7,
      shown: const [(0.2, 0), (0.22, 1)],
      lit: const [(0, 1), (1.0, 1), (1.45, 0)],
      wide: const [
        (0.2, 0.3),
        (0.5, 0.3),
        (0.54, 0.65),
        (0.8, 0.65),
        (0.84, 1),
      ],
      tall: const [
        (0.2, 0.3),
        (0.35, 0.3),
        (0.39, 0.65),
        (0.65, 0.65),
        (0.69, 1),
      ],
      shake: const [
        (0, 0),
        (0.35, 0),
        (0.37, 0.03),
        (0.43, 0),
        (0.5, 0),
        (0.52, 0.03),
        (0.58, 0),
        (0.8, 0),
        (0.82, 0.03),
        (0.9, 0),
      ],
      effects: [
        _shot(0, 0.15, 0xFFCBD6E2),
        _fx('catch_forge', 0.2, 0xFFFFFFFF, body: true, up: 0.3),
        _fx('catch_forge', 0.36, 0xFFFFFFFF, body: true, up: 0.6),
        _fx('catch_forge', 0.51, 0xFFFFFFFF, body: true, up: 0.4),
        _fx('catch_forge', 0.66, 0xFFFFFFFF, body: true, up: 0.8),
        _fx('catch_forge', 0.81, 0xFFFFFFFF, body: true, up: 0.6),
        _fx('catch_impact', 0.82, 0xFFFFFFFF, body: true, scale: 0.9),
        _fx('catch_twinkle', 1.1, 0xFFFFFFFF, body: true, up: 0.8),
      ],
    ),
  ),
];

/// The file the looks are written to, beside the effects they use.
const catchLooksFile = 'catch_looks.json';

/// The effects the looks use, by name.
List<String> catchLookEffects() => {
  for (final l in catchLooks)
    for (final p in [l.into, l.outPass])
      for (final e in p.effects) e.effect,
}.toList()..sort();

/// Everything a game needs to play the looks ([catchLooksFile]).
Map<String, Object?> catchLooksJson() => {
  'format': 'catch-looks/1',
  'bodyMetres': catchBodyMetres,
  'how': const [
    'A look has a way `in` (the creature is taken in) and a way `out` '
        '(it comes out). Both end at, or start from, a plain point in '
        'space the game gives: anywhere near, in a hand or on the ground. '
        'Nothing here draws what the creature goes into.',
    'Times are seconds from the start of the pass. A track is [time, '
        'value] keys: straight lines between them, held before the first '
        'and after the last.',
    'The body\'s pieces: each (a triangle; in a shader, a pixel) has a key '
        'from 0 to 1 as `reveal` says (`from` and `noise`, as in an '
        'effect\'s own `reveal`). Pieces with a key at or past track '
        '`shown` are not drawn; those less than `lit` below it are drawn '
        'in reveal.edgeColour, unlit; the rest as they are. `shown` 1 is '
        'the whole body, 0 none of it; `lit` 1 all of what is there.',
    'How the lit pieces are drawn is body.style: `flat` (the colour, '
        'unlit), `shaded` (the colour, lit as the model is), `tinted` (the '
        'model\'s own picture and light multiplied by the colour), `glass` '
        '(see-through, the colour filtering what is behind, bright rims '
        'and glints) or `glow` (the colour added to what is behind, '
        'brighter at the rims). With body.rim, the lit pieces less than '
        'body.rimWidth below `shown`, and those less than it above '
        '`shown` - `lit` (where the lit ones meet the plain ones), are '
        'drawn in that colour instead, flat and unlit: bright lines '
        'running over the body with the change.',
    'The body as a whole: the point `hold` of the way up it (0 its lowest '
        'point, 1 its top) is what the rest is about. Scale x and z by '
        '`size` x `wide` and y by `size` x `tall` about it; turn `spin` '
        'turns about its upright axis; move it `rise` body heights up '
        '(down, below 0) and, by `drop`, towards the ground (1: the '
        'lowest point is on the ground); then carry it `travel` of the '
        'way to the point, lifted by arc x sin(pi x travel) x the way\'s '
        'length; and jitter it by up to `shake` x the body\'s size.',
    'Effects: each is a flipbook of the same folder (<effect>.png and '
        '.vfx.json), drawn from `at` to `until` (`backward`: from its last '
        'frame to its first; `loop`: round and round), multiplied by '
        '`tint`. It is drawn for a body `bodyMetres` big: its side is its '
        'own billboardMetres x the creature\'s size / bodyMetres x scale '
        '(scale[0] at the body to scale[1] at the point, by `along`). Its '
        'pivot is `along` of the way (0..1, lifted by its own arc as the '
        'body\'s way is) from a start to the point. The start: the point '
        '`up` of the way up the body where it stood (`ground`: on the '
        'ground under it; `follow`: on the body where it is now). '
        '`aimed`: it points right as drawn; turn it about its pivot to '
        'the way it is going (one that stays put: to the point). One '
        'whose .vfx.json has `flat` lies on the ground.',
    'After the way out the creature is exactly as it was before.',
  ],
  'elements': catchElements,
  'effects': catchLookEffects(),
  'looks': [for (final l in catchLooks) l.toJson()],
};
