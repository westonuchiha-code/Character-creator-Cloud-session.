// Moments: what is shown when a fight turns or a game rewards the player.
// One table, a row a moment, several rows of every kind for a game to
// choose from: the last hit, a level gained, a move learned, a creature
// falling, everything healed, an important thing received, a badge.
// Plain data, written as one JSON file ([momentsFile]) that says all a
// game needs: nothing of a moment is only in code.
//
// What a moment is made of:
//
//   the body        the creature it is about (none: only the screen):
//                   tracks that scale it, turn it, shake it, lift or sink
//                   it, tip it over, and take its pieces away or colour
//                   them (as catch_looks.dart does)
//   effects         moments_effects.dart flipbooks on the body, each at a
//                   height on it, at a time, in a colour
//   the screen      things drawn over the whole picture, in order: washes
//                   of colour, flipbooks fitted to the screen, bars, dark
//                   edges, and the game's own picture of a thing (an
//                   item, a badge)
//   the camera      how fast the picture's time runs (0: it stands
//                   still), how hard it shakes, how far it goes in
import 'catch_looks.dart' show CatchTrack;
import 'effect.dart';
import 'moments_effects.dart';
import 'reveal.dart';

/// The kinds of moment.
enum MomentKind {
  lastHit,
  levelUp,
  moveLearned,
  falling,
  allHealed,
  thingReceived,
  badge,
}

List<List<double>> _keys(CatchTrack k) => [
  for (final (t, v) in k) [t, v],
];

String _hex(int c) => '#${c.toRadixString(16).padLeft(8, '0').toUpperCase()}';

/// A flipbook on the body.
class MomentEffect {
  const MomentEffect(
    this.effect, {
    this.at = 0,
    this.until,
    this.tint = 0xFFFFFFFF,
    this.scale = 1,
    this.up = 0.5,
    this.ground = false,
    this.follow = false,
  });

  /// A [momentEffects] name.
  final String effect;

  /// When it starts, in the moment's seconds, and when it is taken away
  /// (null: when it has played once).
  final double at;
  final double? until;
  final int tint;

  /// How big it is drawn, over its own size for the creature's.
  final double scale;

  /// Where on the body its pivot is: 0 its lowest point, 1 its top (past
  /// 1: over its head).
  final double up;

  /// On the ground under the body, not on the body.
  final bool ground;

  /// It moves with the body as the body is lifted, sunk or tipped.
  final bool follow;

  VfxEffect get fx => momentEffects.firstWhere((e) => e.name == effect);
  double get end => until ?? at + fx.duration;

  Map<String, Object?> toJson() => {
    'effect': effect,
    'at': at,
    'until': (end * 1000).round() / 1000,
    'loop': fx.loop,
    'tint': _hex(tint),
    'scale': scale,
    'up': up,
    'ground': ground,
    'follow': follow,
  };
}

/// Something drawn over the whole picture.
class ScreenPart {
  const ScreenPart._(
    this.kind, {
    this.at = 0,
    required this.until,
    this.colour = 0xFFFFFFFF,
    this.blend = 'over',
    this.alpha = const [(0, 1)],
    this.effect,
    this.size = const [(0, 1)],
    this.onBody = false,
    this.share = const [(0, 0)],
    this.turn = const [(0, 0)],
    this.flip = const [(0, 1)],
    this.lift = const [(0, 0)],
    this.dark = const [(0, 0)],
  });

  /// The whole picture washed with a colour: laid `over` it, `add`ed to
  /// it or `multiply`ing it.
  const ScreenPart.wash(
    int colour,
    CatchTrack alpha, {
    double at = 0,
    required double until,
    String blend = 'over',
  }) : this._(
         'wash',
         at: at,
         until: until,
         colour: colour,
         alpha: alpha,
         blend: blend,
       );

  /// A flipbook fitted to the screen ([size] 1: its frame as wide as the
  /// screen's longer side), about the middle of the screen or ([onBody])
  /// the place of the body on it.
  const ScreenPart.book(
    String effect, {
    double at = 0,
    required double until,
    int tint = 0xFFFFFFFF,
    CatchTrack alpha = const [(0, 1)],
    CatchTrack size = const [(0, 1)],
    bool onBody = false,
  }) : this._(
         'book',
         at: at,
         until: until,
         effect: effect,
         colour: tint,
         alpha: alpha,
         size: size,
         onBody: onBody,
       );

  /// Bars closing in from the top and the bottom, each [share] of the
  /// picture's height.
  const ScreenPart.bars(
    CatchTrack share, {
    double at = 0,
    required double until,
    int colour = 0xFF000000,
  }) : this._('bars', at: at, until: until, colour: colour, share: share);

  /// The picture's edges and corners darkened (or coloured), the middle
  /// left clear.
  const ScreenPart.edges(
    int colour,
    CatchTrack alpha, {
    double at = 0,
    required double until,
  }) : this._('edges', at: at, until: until, colour: colour, alpha: alpha);

  /// The game's own picture of the thing (an item, a badge) in the middle
  /// of the screen: [size] is its side over the screen's shorter one,
  /// [turn] turns of it, [flip] its width (1 as it is, 0 edge on, -1 its
  /// back), [lift] how far over the middle it is (in the screen's shorter
  /// sides; below 0: under it), [dark] how much of it is only its shape
  /// in [colour] (1: all).
  const ScreenPart.thing({
    double at = 0,
    required double until,
    CatchTrack size = const [(0, 0.3)],
    CatchTrack alpha = const [(0, 1)],
    CatchTrack turn = const [(0, 0)],
    CatchTrack flip = const [(0, 1)],
    CatchTrack lift = const [(0, 0)],
    CatchTrack dark = const [(0, 0)],
    int colour = 0xFF000000,
  }) : this._(
         'thing',
         at: at,
         until: until,
         size: size,
         alpha: alpha,
         turn: turn,
         flip: flip,
         lift: lift,
         dark: dark,
         colour: colour,
       );

  final String kind;
  final double at, until;
  final int colour;
  final String blend;
  final CatchTrack alpha, size, share, turn, flip, lift, dark;
  final String? effect;
  final bool onBody;

  VfxEffect? get fx =>
      effect == null ? null : momentEffects.firstWhere((e) => e.name == effect);

  Map<String, Object?> toJson() => {
    'kind': kind,
    'at': at,
    'until': until,
    'colour': _hex(colour),
    'alpha': _keys(alpha),
    if (kind == 'wash') 'blend': blend,
    if (kind == 'book') ...{
      'effect': effect,
      'loop': fx!.loop,
      'size': _keys(size),
      'onBody': onBody,
    },
    if (kind == 'bars') 'share': _keys(share),
    if (kind == 'thing') ...{
      'size': _keys(size),
      'turn': _keys(turn),
      'flip': _keys(flip),
      'lift': _keys(lift),
      'dark': _keys(dark),
    },
  };
}

/// A moment.
class Moment {
  const Moment({
    required this.kind,
    required this.name,
    required this.what,
    required this.seconds,
    this.suits = const [],
    this.ownFall = false,
    this.stays = false,
    this.from = RevealFrom.top,
    this.noise = 0.5,
    this.colour = 0xFFFFFFFF,
    this.shown = const [(0, 1)],
    this.lit = const [(0, 0)],
    this.size = const [(0, 1)],
    this.wide = const [(0, 1)],
    this.tall = const [(0, 1)],
    this.spin = const [(0, 0)],
    this.shake = const [(0, 0)],
    this.rise = const [(0, 0)],
    this.tip = const [(0, 0)],
    this.nod = const [(0, 0)],
    this.pace = const [(0, 1)],
    this.quake = const [(0, 0)],
    this.zoom = const [(0, 1)],
    this.effects = const [],
    this.screen = const [],
  });

  final MomentKind kind;
  final String name;

  /// What happens, in a line.
  final String what;
  final double seconds;

  /// What it suits: elements, times of day, kinds of foe, kinds of body.
  final List<String> suits;

  /// A falling that is the whole fall by itself, for a body that has no
  /// falling move of its own (the others go over or after such a move).
  final bool ownFall;

  /// The body stays as the moment leaves it (gone, fallen) until the game
  /// takes it away; else it ends exactly as it was.
  final bool stays;

  /// The order the body's pieces go in, and the colour its lit pieces are
  /// drawn in, as in a catching look.
  final RevealFrom from;
  final double noise;
  final int colour;

  /// The body's tracks (see [momentsJson]'s `how`).
  final CatchTrack shown, lit, size, wide, tall, spin, shake, rise, tip, nod;

  /// The camera's: how fast the picture's time runs, how hard it shakes,
  /// how wide it sees (below 1: it goes in).
  final CatchTrack pace, quake, zoom;

  final List<MomentEffect> effects;
  final List<ScreenPart> screen;

  Map<String, CatchTrack> get body => {
    'shown': shown,
    'lit': lit,
    'size': size,
    'wide': wide,
    'tall': tall,
    'spin': spin,
    'shake': shake,
    'rise': rise,
    'tip': tip,
    'nod': nod,
  };

  Map<String, CatchTrack> get camera => {
    'pace': pace,
    'quake': quake,
    'zoom': zoom,
  };

  /// [seconds], or longer: until the last of its effects has played out
  /// (the game need not wait for that).
  double get length => effects.fold(seconds, (t, e) => e.end > t ? e.end : t);

  /// Whether it needs the game's own picture of a thing.
  bool get showsThing => screen.any((s) => s.kind == 'thing');

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'name': name,
    'what': what,
    'seconds': seconds,
    'length': (length * 1000).round() / 1000,
    'suits': suits,
    'ownFall': ownFall,
    'stays': stays,
    'reveal': Reveal(
      seconds: seconds,
      from: from,
      noise: noise,
      edge: 0.12,
      edgeColour: colour,
    ).toJson(),
    'body': {for (final e in body.entries) e.key: _keys(e.value)},
    'camera': {for (final e in camera.entries) e.key: _keys(e.value)},
    'effects': [for (final e in effects) e.toJson()],
    'screen': [for (final s in screen) s.toJson()],
  };
}

const _white = 0xFFFFFFFF, _black = 0xFF000000;
const _gold = 0xFFFFD860, _bone = 0xFFE8DCC8, _blood = 0xFFB01020;
const _ink = 0xFF120818, _sick = 0xFF9CE070, _moon = 0xFFA8C8FF;
const _violet = 0xFFB070FF, _teal = 0xFF70E8D0, _ash = 0xFF8C8680;

/// The moments.
const moments = <Moment>[
  // The last hit: on the one that is hit, as the blow lands.
  Moment(
    kind: MomentKind.lastHit,
    name: 'stopped clock',
    what:
        'The picture stands still on the blow under a pale wash, cracks '
        'fly from the body, and time starts again slowly.',
    seconds: 1.0,
    suits: ['any', 'fighting', 'normal', 'day'],
    pace: [(0, 0), (0.4, 0), (0.45, 0.25), (1, 1)],
    quake: [(0.4, 0), (0.45, 0.5), (0.9, 0)],
    zoom: [(0, 1), (0.08, 0.86), (0.45, 0.84), (1, 1)],
    shake: [(0, 0.05), (0.4, 0.02), (0.6, 0)],
    effects: [
      MomentEffect('moment_crack', tint: _bone, scale: 1.1),
      MomentEffect('moment_shock', at: 0.42, ground: true),
    ],
    screen: [
      ScreenPart.wash(_bone, [
        (0, 0.9),
        (0.1, 0.3),
        (0.4, 0.3),
        (0.6, 0),
      ], until: 0.6),
      ScreenPart.bars([(0, 0), (0.08, 0.11), (0.7, 0.11), (1, 0)], until: 1),
    ],
  ),
  Moment(
    kind: MomentKind.lastHit,
    name: 'red room',
    what:
        'The picture goes blood red and the camera jumps in; white lines '
        'fly out from the body, then it all lets go.',
    seconds: 0.9,
    suits: ['strong hit', 'boss', 'rival', 'fire', 'dragon', 'dark'],
    pace: [(0, 0.15), (0.45, 0.15), (0.6, 1)],
    quake: [(0, 0.8), (0.5, 0.3), (0.8, 0)],
    zoom: [(0, 1), (0.06, 0.78), (0.5, 0.8), (0.9, 1)],
    lit: [(0, 1), (0.1, 1), (0.14, 0)],
    effects: [MomentEffect('moment_crack', at: 0.02, scale: 1.3)],
    screen: [
      ScreenPart.wash(
        _blood,
        [(0, 0), (0.05, 0.85), (0.5, 0.8), (0.8, 0)],
        until: 0.8,
        blend: 'multiply',
      ),
      ScreenPart.book(
        'moment_screen_lines',
        until: 0.6,
        onBody: true,
        alpha: [(0, 1), (0.45, 1), (0.6, 0)],
        size: [(0, 1.3)],
      ),
      ScreenPart.wash(_white, [(0, 0.8), (0.08, 0)], until: 0.08),
    ],
  ),
  Moment(
    kind: MomentKind.lastHit,
    name: 'broken glass',
    what:
        'The picture flashes white and breaks: splinters burst from the '
        'body over the whole screen and fall.',
    seconds: 1.0,
    suits: ['ice', 'rock', 'steel', 'rare foe', 'gym leader'],
    pace: [(0, 0.1), (0.25, 0.1), (0.5, 0.6), (1, 1)],
    quake: [(0, 1), (0.6, 0)],
    zoom: [(0, 0.9), (0.3, 0.9), (1, 1)],
    effects: [MomentEffect('moment_shock', at: 0.1, ground: true, scale: 1.2)],
    screen: [
      ScreenPart.wash(_white, [(0, 1), (0.12, 0)], until: 0.12),
      ScreenPart.book(
        'moment_screen_shatter',
        until: 0.77,
        onBody: true,
        tint: 0xFFE8F4FF,
        size: [(0, 1.5)],
      ),
      ScreenPart.edges(_black, [(0, 0.7), (0.6, 0.5), (1, 0)], until: 1),
    ],
  ),
  Moment(
    kind: MomentKind.lastHit,
    name: 'three blinks',
    what:
        'Black, white, black, white: the picture blinks while rings run '
        'out from the body and the camera goes in.',
    seconds: 0.8,
    suits: ['electric', 'psychic', 'ghost', 'night'],
    pace: [(0, 0.2), (0.4, 0.2), (0.6, 1)],
    quake: [(0, 0.4), (0.7, 0)],
    zoom: [(0, 1), (0.4, 0.8), (0.8, 1)],
    lit: [(0, 1), (0.36, 1), (0.4, 0)],
    effects: [MomentEffect('moment_strike', up: 0.9, scale: 1.2, tint: _moon)],
    screen: [
      ScreenPart.wash(_black, [(0, 0.85)], until: 0.07),
      ScreenPart.wash(_white, [(0, 0.85)], at: 0.07, until: 0.14),
      ScreenPart.wash(_black, [(0, 0.85)], at: 0.14, until: 0.21),
      ScreenPart.wash(_white, [(0.21, 0.85), (0.36, 0)], at: 0.21, until: 0.36),
      ScreenPart.book(
        'moment_screen_ring',
        at: 0.1,
        until: 0.76,
        onBody: true,
        tint: _moon,
        alpha: [(0.1, 0.9), (0.76, 0.2)],
      ),
    ],
  ),
  Moment(
    kind: MomentKind.lastHit,
    name: 'ink runs down',
    what:
        'Everything slows; the edges go dark and ink runs down the '
        'picture from the top as the body shudders.',
    seconds: 1.2,
    suits: ['poison', 'dark', 'ghost', 'water', 'night', 'a little creepy'],
    pace: [(0, 0.3), (0.8, 0.3), (1.2, 1)],
    quake: [(0, 0.3), (0.3, 0)],
    zoom: [(0, 1), (0.8, 0.88), (1.2, 1)],
    shake: [(0, 0.06), (0.8, 0.02), (1, 0)],
    effects: [
      MomentEffect('moment_drips', tint: _ink, up: 0.8, follow: true),
      MomentEffect('moment_crack', tint: _ink, scale: 0.9),
    ],
    screen: [
      ScreenPart.edges(_ink, [
        (0, 0),
        (0.2, 0.9),
        (0.9, 0.9),
        (1.2, 0),
      ], until: 1.2),
      ScreenPart.book(
        'moment_screen_ink',
        until: 1.2,
        tint: _ink,
        alpha: [(0, 1), (0.9, 1), (1.2, 0)],
      ),
    ],
  ),

  // A level gained: on the one that gained it.
  Moment(
    kind: MomentKind.levelUp,
    name: 'rising stars',
    what:
        'The body flashes gold and pops taller for a beat; a column of '
        'stars goes up through it, a crown of them turns over its head, '
        'and motes rise over the whole picture.',
    seconds: 1.5,
    suits: ['any', 'normal', 'day'],
    colour: _gold,
    lit: [(0, 0), (0.1, 1), (0.22, 1), (0.3, 0)],
    tall: [(0, 1), (0.1, 0.88), (0.25, 1.14), (0.45, 1)],
    wide: [(0, 1), (0.1, 1.08), (0.25, 0.94), (0.45, 1)],
    effects: [
      MomentEffect('moment_motes', at: 0.05, ground: true, tint: _gold),
      MomentEffect('moment_crown', at: 0.25, up: 1.15, tint: _gold),
      MomentEffect('moment_shock', at: 0.1, ground: true, tint: _gold),
    ],
    screen: [
      ScreenPart.wash(
        _gold,
        [(0.08, 0), (0.14, 0.45), (0.4, 0)],
        until: 0.4,
        blend: 'add',
      ),
      ScreenPart.book(
        'moment_screen_rise',
        at: 0.1,
        until: 1.5,
        tint: _gold,
        alpha: [(0.1, 0.8), (1.2, 0.8), (1.5, 0)],
      ),
    ],
  ),
  Moment(
    kind: MomentKind.levelUp,
    name: 'growth spurt',
    what:
        'It is pressed down and shakes, then springs up bigger than it '
        'was and settles; the ground rings and arrows go up round it.',
    seconds: 1.3,
    suits: ['fighting', 'ground', 'rock', 'grass', 'big bodies'],
    colour: 0xFFFFF0C0,
    tall: [(0, 1), (0.35, 0.72), (0.5, 1.3), (0.65, 0.95), (0.8, 1.05), (1, 1)],
    wide: [(0, 1), (0.35, 1.2), (0.5, 0.9), (0.65, 1.04), (0.8, 0.98), (1, 1)],
    shake: [(0, 0), (0.3, 0.05), (0.4, 0)],
    lit: [(0.4, 0), (0.45, 1), (0.55, 1), (0.62, 0)],
    quake: [(0.45, 0), (0.5, 0.5), (0.9, 0)],
    zoom: [(0, 1), (0.35, 0.94), (0.5, 1.04), (0.9, 1)],
    effects: [
      MomentEffect('moment_thud', at: 0.45, ground: true),
      MomentEffect('moment_shock', at: 0.45, ground: true, scale: 1.2),
      MomentEffect('moment_arrows', at: 0.4, ground: true, tint: 0xFFB8F070),
    ],
    screen: [
      ScreenPart.wash(_white, [(0.45, 0.6), (0.6, 0)], at: 0.45, until: 0.6),
    ],
  ),
  Moment(
    kind: MomentKind.levelUp,
    name: 'crowned',
    what:
        'A bolt comes down on its head from above; it stands lit, rays '
        'go out behind it and a crown of stars turns over it.',
    seconds: 1.6,
    suits: ['electric', 'psychic', 'dragon', 'flying', 'a big level'],
    colour: _moon,
    lit: [(0.1, 0), (0.14, 1), (0.4, 1), (0.6, 0)],
    quake: [(0.1, 0), (0.14, 0.6), (0.5, 0)],
    rise: [(0.1, 0), (0.25, 0.12), (1.2, 0.12), (1.5, 0)],
    effects: [
      MomentEffect('moment_strike', at: 0.1, up: 1, scale: 1.4, tint: _moon),
      MomentEffect(
        'moment_crown',
        at: 0.35,
        up: 1.2,
        tint: _gold,
        follow: true,
      ),
      MomentEffect('moment_glints', at: 0.5, tint: _white, follow: true),
    ],
    screen: [
      ScreenPart.bars([(0, 0), (0.1, 0.1), (1.3, 0.1), (1.6, 0)], until: 1.6),
      ScreenPart.wash(_white, [(0.1, 0.9), (0.25, 0)], at: 0.1, until: 0.25),
      ScreenPart.book(
        'moment_screen_rays',
        at: 0.2,
        until: 1.5,
        onBody: true,
        tint: _moon,
        alpha: [(0.2, 0), (0.4, 0.7), (1.2, 0.7), (1.5, 0)],
        size: [(0.2, 0.9), (1.5, 1.2)],
      ),
    ],
  ),
  Moment(
    kind: MomentKind.levelUp,
    name: 'fed by the dark',
    what:
        'The edges close in dark; specks wind in from all round into '
        'the body, it turns once, black, and comes out of it glinting.',
    seconds: 1.6,
    suits: ['dark', 'ghost', 'poison', 'bug', 'night', 'a little creepy'],
    colour: _ink,
    from: RevealFrom.bottom,
    lit: [(0.2, 0), (0.7, 1), (0.95, 1), (1.05, 0)],
    spin: [(0.6, 0), (1.1, 1)],
    size: [(0.6, 1), (0.8, 0.9), (1.05, 1.1), (1.25, 1)],
    effects: [
      MomentEffect('moment_gather', at: 0.1, tint: _violet, scale: 1.2),
      MomentEffect('moment_glints', at: 0.95, tint: _violet),
      MomentEffect('moment_shock', at: 1.0, ground: true, tint: _violet),
    ],
    screen: [
      ScreenPart.edges(_ink, [
        (0, 0),
        (0.4, 0.95),
        (0.95, 0.95),
        (1.3, 0),
      ], until: 1.3),
      ScreenPart.book(
        'moment_screen_veil',
        until: 1.3,
        tint: 0xFF302040,
        alpha: [(0, 0), (0.4, 1), (0.95, 1), (1.3, 0)],
      ),
      ScreenPart.wash(
        _violet,
        [(0.95, 0.6), (1.2, 0)],
        at: 0.95,
        until: 1.2,
        blend: 'add',
      ),
    ],
  ),
  Moment(
    kind: MomentKind.levelUp,
    name: 'wound up',
    what:
        'Streaks wind up round it; it is lifted, spun twice and set '
        'down hard, and the ground rings.',
    seconds: 1.4,
    suits: ['flying', 'water', 'ice', 'fire', 'small bodies'],
    colour: _teal,
    rise: [(0, 0), (0.5, 0.35), (0.85, 0.35), (1, 0)],
    spin: [(0.15, 0), (0.9, 2)],
    tall: [(0.95, 1), (1.02, 0.8), (1.15, 1.08), (1.3, 1)],
    quake: [(0.98, 0), (1.02, 0.5), (1.3, 0)],
    effects: [
      MomentEffect('moment_spiral', ground: true, tint: _teal),
      MomentEffect('moment_thud', at: 1.0, ground: true),
      MomentEffect('moment_shock', at: 1.0, ground: true, tint: _teal),
    ],
    screen: [
      ScreenPart.wash(
        _teal,
        [(1.0, 0.4), (1.2, 0)],
        at: 1.0,
        until: 1.2,
        blend: 'add',
      ),
    ],
  ),

  // A move learned: on the one that learned it.
  Moment(
    kind: MomentKind.moveLearned,
    name: 'struck by a thought',
    what:
        'A thin bolt comes down into its head; it starts, lit for a '
        'blink, and six-sided plates rise off its head.',
    seconds: 1.1,
    suits: ['any', 'electric', 'psychic', 'steel'],
    colour: _white,
    lit: [(0.05, 0), (0.08, 1), (0.16, 1), (0.22, 0)],
    tall: [(0.05, 1), (0.12, 1.12), (0.3, 1)],
    effects: [
      MomentEffect('moment_strike', at: 0.05, up: 1, scale: 0.9),
      MomentEffect('moment_hexes', at: 0.15, up: 0.95, tint: _moon),
    ],
    screen: [
      ScreenPart.wash(_white, [(0.05, 0.5), (0.2, 0)], at: 0.05, until: 0.2),
    ],
  ),
  Moment(
    kind: MomentKind.moveLearned,
    name: 'falls into place',
    what:
        'Specks wind in to a point over its head and snap together in a '
        'star; it nods, and glints open over it.',
    seconds: 1.3,
    suits: ['grass', 'water', 'normal', 'bug', 'day'],
    nod: [(0.7, 0), (0.82, 0.04), (1.0, 0)],
    effects: [
      MomentEffect('moment_gather', up: 1.25, scale: 0.7, tint: _sick),
      MomentEffect('moment_glints', at: 0.7, up: 0.8, scale: 0.8, tint: _sick),
    ],
    screen: [
      ScreenPart.edges(_black, [
        (0, 0),
        (0.3, 0.5),
        (0.7, 0.5),
        (1, 0),
      ], until: 1),
    ],
  ),
  Moment(
    kind: MomentKind.moveLearned,
    name: 'whispered to',
    what:
        'The edges darken and wisps rise round it; it shivers, then a '
        'ring of stars turns once over its head.',
    seconds: 1.5,
    suits: ['ghost', 'dark', 'poison', 'night', 'a little creepy'],
    shake: [(0.2, 0), (0.4, 0.03), (0.8, 0.03), (0.9, 0)],
    effects: [
      MomentEffect('moment_wisps', tint: 0xFF402858, scale: 0.9),
      MomentEffect('moment_crown', at: 0.35, up: 1.15, tint: _violet),
    ],
    screen: [
      ScreenPart.edges(_ink, [
        (0, 0),
        (0.3, 0.9),
        (1.1, 0.9),
        (1.5, 0),
      ], until: 1.5),
    ],
  ),

  // A creature falling.
  Moment(
    kind: MomentKind.falling,
    name: 'crumbles to ash',
    what:
        'It goes grey from the top down and comes apart into flakes '
        'that blow away; nothing is left.',
    seconds: 1.3,
    suits: ['fire', 'rock', 'ground', 'bug', 'grass', 'day'],
    stays: true,
    colour: _ash,
    noise: 0.55,
    lit: [(0, 0), (0.25, 0.5)],
    shown: [(0.15, 1), (1.05, 0)],
    effects: [
      MomentEffect('moment_ash', at: 0.1, tint: _ash),
      MomentEffect(
        'moment_thud',
        at: 0.9,
        ground: true,
        tint: _ash,
        scale: 0.7,
      ),
    ],
  ),
  Moment(
    kind: MomentKind.falling,
    name: 'sinks into the floor',
    what:
        'A dark ring opens under it; it spreads a little and goes down '
        'into the ground, dripping.',
    seconds: 1.3,
    suits: ['poison', 'water', 'ghost', 'dark', 'night', 'a little creepy'],
    stays: true,
    colour: _ink,
    from: RevealFrom.bottom,
    noise: 0.2,
    lit: [(0, 0), (0.5, 0.6)],
    rise: [(0.15, 0), (1.1, -1.05)],
    wide: [(0.1, 1), (0.6, 1.15)],
    shown: [(1.1, 1), (1.12, 0)],
    effects: [
      MomentEffect('moment_shock', ground: true, tint: _ink, scale: 0.9),
      MomentEffect('moment_drips', at: 0.05, tint: _ink, up: 0.7),
      MomentEffect(
        'moment_shock',
        at: 0.7,
        ground: true,
        tint: _ink,
        scale: 0.6,
      ),
    ],
    screen: [
      ScreenPart.edges(_ink, [
        (0, 0),
        (0.4, 0.6),
        (1, 0.6),
        (1.3, 0),
      ], until: 1.3),
    ],
  ),
  Moment(
    kind: MomentKind.falling,
    name: 'goes out like a candle',
    what:
        'It turns to pale light, is drawn up thin and goes out; wisps '
        'rise where it was.',
    seconds: 1.2,
    suits: ['fire', 'ghost', 'psychic', 'electric', 'night'],
    stays: true,
    colour: 0xFFFFF4D8,
    noise: 0.1,
    lit: [(0, 0), (0.25, 1)],
    wide: [(0.25, 1), (0.6, 0.12)],
    tall: [(0.25, 1), (0.45, 1.25), (0.62, 0.05)],
    shown: [(0.62, 1), (0.64, 0)],
    effects: [
      MomentEffect('moment_wisps', at: 0.5, tint: 0xFFD8D8E8, up: 0.2),
      MomentEffect('moment_glints', at: 0.1, scale: 0.8, tint: 0xFFFFF4D8),
    ],
    screen: [
      ScreenPart.wash(
        _black,
        [(0.55, 0), (0.64, 0.4), (1.2, 0)],
        at: 0.55,
        until: 1.2,
      ),
    ],
  ),
  Moment(
    kind: MomentKind.falling,
    name: 'turned to stone',
    what:
        'It goes stone grey all over and stops; cracks run through it '
        'and it breaks apart from the middle out.',
    seconds: 1.3,
    suits: ['rock', 'steel', 'ice', 'ground', 'boss'],
    stays: true,
    colour: 0xFFA0A4A8,
    from: RevealFrom.centre,
    noise: 0.45,
    lit: [(0, 0), (0.3, 2)],
    shake: [(0.45, 0), (0.5, 0.04), (0.7, 0.04)],
    shown: [(0.7, 1), (1.0, 0)],
    quake: [(0.7, 0), (0.74, 0.7), (1.1, 0)],
    effects: [
      MomentEffect('moment_crack', at: 0.45, tint: 0xFFD0D4D8, scale: 0.8),
      MomentEffect('moment_crack', at: 0.7, tint: 0xFFD0D4D8, scale: 1.4),
      MomentEffect('moment_thud', at: 0.8, ground: true),
    ],
  ),
  Moment(
    kind: MomentKind.falling,
    name: 'topples',
    what:
        'It sways, tips over onto its side, bounces once in the dust '
        'and lies still.',
    seconds: 1.2,
    suits: ['bodies with no falling move of their own', 'tall bodies'],
    ownFall: true,
    stays: true,
    tip: [
      (0, 0),
      (0.25, -0.02),
      (0.45, 0.03),
      (0.8, 0.25),
      (0.9, 0.22),
      (1, 0.25),
    ],
    quake: [(0.78, 0), (0.82, 0.5), (1.1, 0)],
    effects: [
      MomentEffect('moment_thud', at: 0.78, ground: true, scale: 1.2),
      MomentEffect('moment_shock', at: 0.78, ground: true),
    ],
  ),
  Moment(
    kind: MomentKind.falling,
    name: 'strings cut',
    what:
        'It shakes, then drops where it stands as if its strings were '
        'cut, flat in a heap, and something leaves it upwards.',
    seconds: 1.3,
    suits: [
      'bodies with no falling move of their own',
      'bug',
      'grass',
      'a little creepy',
    ],
    ownFall: true,
    stays: true,
    shake: [(0, 0.04), (0.3, 0.04), (0.32, 0)],
    tall: [(0.3, 1), (0.42, 0.22), (0.5, 0.3), (0.58, 0.2)],
    wide: [(0.3, 1), (0.42, 1.3), (0.5, 1.22), (0.58, 1.3)],
    quake: [(0.4, 0), (0.44, 0.4), (0.7, 0)],
    effects: [
      MomentEffect('moment_thud', at: 0.4, ground: true),
      MomentEffect('moment_wisps', at: 0.5, up: 0.1, tint: 0xFFE8E8F0),
    ],
  ),

  // Everything healed: with a body (one of yours) or with none.
  Moment(
    kind: MomentKind.allHealed,
    name: 'lights back on',
    what:
        'The picture dims, then three soft pulses of light come, motes '
        'rise over everything and glints open.',
    seconds: 1.8,
    suits: ['any', 'a healing place', 'day'],
    effects: [
      MomentEffect('moment_glints', at: 0.5, tint: _sick),
      MomentEffect('moment_motes', at: 0.3, ground: true, tint: _sick),
    ],
    screen: [
      ScreenPart.wash(_black, [
        (0, 0),
        (0.3, 0.55),
        (1.3, 0.4),
        (1.8, 0),
      ], until: 1.8),
      ScreenPart.wash(
        _sick,
        [
          (0.3, 0),
          (0.4, 0.45),
          (0.6, 0),
          (0.7, 0.45),
          (0.9, 0),
          (1.0, 0.6),
          (1.4, 0),
        ],
        at: 0.3,
        until: 1.4,
        blend: 'add',
      ),
      ScreenPart.book(
        'moment_screen_rise',
        at: 0.3,
        until: 1.8,
        tint: _sick,
        alpha: [(0.3, 1), (1.5, 1), (1.8, 0)],
      ),
    ],
  ),
  Moment(
    kind: MomentKind.allHealed,
    name: 'feather bed',
    what:
        'The edges go soft and blue, and feathers come down over the '
        'whole picture, rocking as they fall.',
    seconds: 2.0,
    suits: ['at home', 'night', 'sleep'],
    effects: [MomentEffect('moment_feathers', up: 1.3, tint: _moon)],
    screen: [
      ScreenPart.edges(0xFF203060, [
        (0, 0),
        (0.4, 0.9),
        (1.5, 0.9),
        (2, 0),
      ], until: 2),
      ScreenPart.book(
        'moment_screen_feathers',
        until: 1.85,
        tint: 0xFFF0F4FF,
        alpha: [(0, 1), (1.5, 1), (1.85, 0)],
      ),
      ScreenPart.wash(
        _moon,
        [(1.3, 0), (1.5, 0.4), (1.9, 0)],
        at: 1.3,
        until: 1.9,
        blend: 'add',
      ),
    ],
  ),
  Moment(
    kind: MomentKind.allHealed,
    name: 'sewn up',
    what:
        'Dark closes in from the edges; specks wind in to the middle '
        'and snap shut in a star, and rings of light run out.',
    seconds: 1.6,
    suits: ['a little creepy', 'ghost', 'dark', 'poison', 'a strange healer'],
    effects: [MomentEffect('moment_gather', tint: _teal, scale: 1.1)],
    screen: [
      ScreenPart.edges(_ink, [
        (0, 0),
        (0.5, 1),
        (0.9, 1),
        (1.4, 0),
      ], until: 1.4),
      ScreenPart.book(
        'moment_screen_veil',
        until: 1.4,
        tint: 0xFF283848,
        alpha: [(0, 0), (0.5, 1), (0.9, 1), (1.4, 0)],
      ),
      ScreenPart.wash(
        _teal,
        [(0.78, 0.7), (1.0, 0)],
        at: 0.78,
        until: 1.0,
        blend: 'add',
      ),
      ScreenPart.book(
        'moment_screen_ring',
        at: 0.78,
        until: 1.44,
        tint: _teal,
        alpha: [(0.78, 0.9), (1.44, 0.1)],
      ),
    ],
  ),

  // An important thing received: the game's picture of it in the middle.
  Moment(
    kind: MomentKind.thingReceived,
    name: 'held up',
    what:
        'Bars close in, rays turn behind the thing as it pops up in the '
        'middle, and it settles.',
    seconds: 1.8,
    suits: ['any', 'a gift', 'day'],
    screen: [
      ScreenPart.wash(_black, [
        (0, 0),
        (0.2, 0.45),
        (1.5, 0.45),
        (1.8, 0),
      ], until: 1.8),
      ScreenPart.bars([(0, 0), (0.2, 0.12), (1.5, 0.12), (1.8, 0)], until: 1.8),
      ScreenPart.book(
        'moment_screen_rays',
        at: 0.15,
        until: 1.7,
        tint: _gold,
        alpha: [(0.15, 0), (0.4, 0.9), (1.4, 0.9), (1.7, 0)],
        size: [(0.15, 0.7), (1.7, 1.1)],
      ),
      ScreenPart.thing(
        at: 0.15,
        until: 1.8,
        size: [
          (0.15, 0),
          (0.35, 0.42),
          (0.45, 0.32),
          (0.55, 0.36),
          (1.5, 0.36),
          (1.8, 0),
        ],
        lift: [(0.15, -0.1), (0.35, 0.05), (0.55, 0)],
      ),
    ],
  ),
  Moment(
    kind: MomentKind.thingReceived,
    name: 'out of the dark',
    what:
        'The picture goes dark; the thing grows in the middle as a '
        'black shape, a flash, and it is itself, rings running out.',
    seconds: 2.0,
    suits: ['a key thing', 'a secret', 'night', 'a little creepy'],
    screen: [
      ScreenPart.wash(_ink, [
        (0, 0),
        (0.3, 0.75),
        (1.6, 0.75),
        (2, 0),
      ], until: 2),
      ScreenPart.book(
        'moment_screen_veil',
        until: 2,
        tint: 0xFF403050,
        alpha: [(0, 0), (0.4, 1), (1.6, 1), (2, 0)],
      ),
      ScreenPart.book(
        'moment_screen_ring',
        at: 0.9,
        until: 1.56,
        tint: _violet,
        alpha: [(0.9, 0.9), (1.56, 0.1)],
      ),
      ScreenPart.thing(
        at: 0.2,
        until: 2,
        size: [
          (0.2, 0.05),
          (0.9, 0.34),
          (0.98, 0.42),
          (1.1, 0.36),
          (1.7, 0.36),
          (2, 0),
        ],
        dark: [(0.2, 1), (0.88, 1), (0.92, 0)],
        turn: [(0.2, -0.08), (0.9, 0)],
      ),
      ScreenPart.wash(
        _white,
        [(0.88, 0), (0.92, 0.9), (1.1, 0)],
        at: 0.88,
        until: 1.1,
      ),
    ],
  ),
  Moment(
    kind: MomentKind.thingReceived,
    name: 'dropped in your hands',
    what:
        'The thing falls in from above, bounces once and a ring and a '
        'rain of stars go off as it lands.',
    seconds: 1.7,
    suits: ['a small thing', 'a parcel', 'found on the ground'],
    quake: [(0.38, 0), (0.42, 0.4), (0.7, 0)],
    screen: [
      ScreenPart.edges(_black, [
        (0, 0),
        (0.3, 0.7),
        (1.4, 0.7),
        (1.7, 0),
      ], until: 1.7),
      ScreenPart.book(
        'moment_screen_ring',
        at: 0.4,
        until: 1.06,
        alpha: [(0.4, 0.8), (1.06, 0.1)],
        size: [(0, 0.8)],
      ),
      ScreenPart.book(
        'moment_screen_rain',
        at: 0.4,
        until: 1.7,
        tint: _gold,
        alpha: [(0.4, 1), (1.4, 1), (1.7, 0)],
      ),
      ScreenPart.thing(
        until: 1.7,
        size: [(0, 0.36), (1.4, 0.36), (1.7, 0)],
        lift: [
          (0, 0.9),
          (0.4, 0),
          (0.55, 0.1),
          (0.7, 0),
          (0.78, 0.025),
          (0.86, 0),
        ],
        flip: [(0.4, 1), (0.44, 1.2), (0.55, 0.9), (0.7, 1)],
      ),
    ],
  ),

  // A badge: the game's picture of it in the middle.
  Moment(
    kind: MomentKind.badge,
    name: 'struck like a coin',
    what:
        'The badge flips over and over in the middle like a tossed '
        'coin, lands face up in a flash, and rays and stars go out.',
    seconds: 2.2,
    suits: ['any', 'a gym leader beaten'],
    screen: [
      ScreenPart.wash(_black, [
        (0, 0),
        (0.2, 0.6),
        (1.8, 0.6),
        (2.2, 0),
      ], until: 2.2),
      ScreenPart.book(
        'moment_screen_rays',
        at: 0.95,
        until: 2.1,
        tint: _gold,
        alpha: [(0.95, 0), (1.1, 1), (1.8, 1), (2.1, 0)],
        size: [(0.95, 0.8), (2.1, 1.2)],
      ),
      ScreenPart.thing(
        until: 2.2,
        size: [
          (0, 0.1),
          (0.5, 0.5),
          (1.0, 0.4),
          (1.08, 0.46),
          (1.2, 0.4),
          (1.9, 0.4),
          (2.2, 0),
        ],
        lift: [(0, -0.5), (0.5, 0.2), (1.0, 0)],
        flip: [
          (0, 1),
          (0.125, -1),
          (0.25, 1),
          (0.375, -1),
          (0.5, 1),
          (0.66, -1),
          (0.83, 1),
          (0.91, 0.2),
          (1.0, 1),
        ],
      ),
      ScreenPart.wash(
        _white,
        [(0.98, 0), (1.02, 0.9), (1.25, 0)],
        at: 0.98,
        until: 1.25,
      ),
      ScreenPart.book(
        'moment_screen_rain',
        at: 1.0,
        until: 2.2,
        tint: _gold,
        alpha: [(1, 1), (1.9, 1), (2.2, 0)],
      ),
    ],
  ),
  Moment(
    kind: MomentKind.badge,
    name: 'stamped',
    what:
        'The badge comes down huge onto the picture and stamps it: the '
        'screen shakes and splinters fly, then it sits there shining.',
    seconds: 2.0,
    suits: ['a hard fight won', 'rock', 'steel', 'fighting'],
    quake: [(0.3, 0), (0.33, 1), (0.8, 0)],
    screen: [
      ScreenPart.wash(_black, [
        (0, 0),
        (0.25, 0.55),
        (1.6, 0.55),
        (2, 0),
      ], until: 2),
      ScreenPart.thing(
        until: 2,
        size: [
          (0, 1.6),
          (0.3, 0.38),
          (0.36, 0.44),
          (0.5, 0.4),
          (1.7, 0.4),
          (2, 0),
        ],
        alpha: [(0, 0), (0.15, 1)],
        turn: [(0, -0.12), (0.3, 0)],
      ),
      ScreenPart.book(
        'moment_screen_shatter',
        at: 0.3,
        until: 1.07,
        size: [(0, 1.3)],
      ),
      ScreenPart.wash(_white, [(0.3, 0.9), (0.45, 0)], at: 0.3, until: 0.45),
      ScreenPart.book(
        'moment_screen_lines',
        at: 0.5,
        until: 1.7,
        tint: _gold,
        alpha: [(0.5, 0), (0.7, 0.6), (1.4, 0.6), (1.7, 0)],
        size: [(0, 1.2)],
      ),
    ],
  ),
  Moment(
    kind: MomentKind.badge,
    name: 'earned in the dark',
    what:
        'All goes dark but smoke at the edges; the badge turns slowly '
        'as a black shape, then light runs out from it in rings and it '
        'shows itself.',
    seconds: 2.4,
    suits: ['night', 'ghost', 'dark', 'a strange gym', 'a little creepy'],
    screen: [
      ScreenPart.wash(_ink, [
        (0, 0),
        (0.3, 0.85),
        (2, 0.85),
        (2.4, 0),
      ], until: 2.4),
      ScreenPart.book(
        'moment_screen_veil',
        until: 2.4,
        tint: 0xFF504060,
        alpha: [(0, 0), (0.4, 1), (2, 1), (2.4, 0)],
      ),
      ScreenPart.book(
        'moment_screen_ring',
        at: 1.2,
        until: 1.86,
        tint: _moon,
        alpha: [(1.2, 0.9), (1.86, 0.1)],
      ),
      ScreenPart.thing(
        at: 0.2,
        until: 2.4,
        size: [
          (0.2, 0.3),
          (1.2, 0.4),
          (1.3, 0.46),
          (1.45, 0.4),
          (2.1, 0.4),
          (2.4, 0),
        ],
        alpha: [(0.2, 0), (0.5, 1)],
        flip: [(0.2, 1), (0.45, -1), (0.7, 1), (0.95, -1), (1.2, 1)],
        dark: [(0.2, 1), (1.18, 1), (1.24, 0)],
      ),
      ScreenPart.wash(
        _moon,
        [(1.18, 0), (1.22, 0.7), (1.5, 0)],
        at: 1.18,
        until: 1.5,
        blend: 'add',
      ),
      ScreenPart.book(
        'moment_screen_rise',
        at: 1.2,
        until: 2.4,
        tint: _moon,
        alpha: [(1.2, 1), (2.1, 1), (2.4, 0)],
      ),
    ],
  ),
];

/// The file the moments are written to.
const momentsFile = 'moments.json';

/// The effects the moments use, by name.
List<String> momentsEffects() => {
  for (final m in moments) ...[
    for (final e in m.effects) e.effect,
    for (final s in m.screen) ?s.effect,
  ],
}.toList()..sort();

/// Everything a game needs to play the moments ([momentsFile]).
Map<String, Object?> momentsJson() => {
  'format': 'moments/1',
  'bodyMetres': momentBodyMetres,
  'how': const [
    'A moment is about one body (the creature hit, grown, fallen) or, '
        'with none, only the screen. Times are seconds from its start. A '
        'track is [time, value] keys: straight lines between them, held '
        'before the first and after the last. Several moments of a kind '
        'are given: `suits` says what each is for; the game picks. The '
        'body, the screen and the camera are done after `seconds`; the '
        'last effects play out until `length`, and need not be waited for.',
    'The body: each of its pieces (a triangle; in a shader, a pixel) has '
        'a key from 0 to 1 as `reveal` says (`from`, `noise`). Pieces with '
        'a key at or past track `shown` are not drawn; those less than '
        '`lit` below it are drawn in reveal.edgeColour, unlit (`lit` 1 or '
        'more: all of what is there). Scale x and z by `size` x '
        '`wide` and y by `size` x `tall` about the middle of its foot; '
        'turn it `spin` turns about its upright axis; move it `rise` body '
        'heights up (down, below 0); tip it `tip` turns over onto its side '
        'and `nod` turns forward, both about its foot; jitter it by up to '
        '`shake` x its size. `stays`: it is left as the moment ends (the '
        'game takes it away); else it ends exactly as it was. `ownFall`: a '
        'falling that is the whole fall, for a body with no falling move '
        'of its own; the other fallings go after (or over) such a move.',
    'Effects: each is a flipbook of the same folder (<effect>.png and '
        '.vfx.json), drawn from `at` to `until` (`loop`: round and round), '
        'multiplied by `tint`, facing the camera. Its side is its own '
        'billboardMetres x the body\'s size / bodyMetres x scale. Its '
        'pivot is `up` of the way up the body where it stood (`ground`: on '
        'the ground under it; `follow`: on the body where it is now).',
    'The screen: parts drawn over the picture in the order given, each '
        'from `at` to `until`, its strength by `alpha`. `wash`: the whole '
        'screen in `colour`, laid over, added or multiplied (`blend`). '
        '`book`: a flipbook whose frame is the screen\'s longer side x '
        '`size`, its middle in the middle of the screen or (`onBody`) '
        'where the body\'s middle is seen. `bars`: two bars of `colour` '
        'from the top and the bottom, each `share` of the height. `edges`: '
        '`colour` at the corners and edges fading to nothing in the '
        'middle. `thing`: the game\'s own picture of the thing received '
        '(an item, a badge), its side `size` x the screen\'s shorter side, '
        'turned `turn` turns, its width x `flip` (below 0: its back), '
        '`lift` shorter sides over the middle, and `dark` of it only its '
        'shape in `colour`.',
    'The camera: run the picture\'s time (the fight, the moves, not the '
        'moment) at `pace` (0: it stands still); shake the camera by '
        '`quake` (1: hard); multiply its field of view by `zoom`.',
    'No part of a moment needs sound or words.',
  ],
  'kinds': [for (final k in MomentKind.values) k.name],
  'effects': momentsEffects(),
  'moments': [for (final m in moments) m.toJson()],
};
