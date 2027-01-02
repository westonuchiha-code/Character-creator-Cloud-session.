// Changing form: a creature becomes another one on a screen of its own.
// One table, a row a scene; each row says everything that happens over
// its seconds: the backdrop, where the camera is, what the old body and
// the new one do, the effects and when, and what is laid over the whole
// picture. Plain data, written as one JSON file ([formChangesFile]):
// nothing of a scene is only in code.
//
// The two bodies stand on the same spot, facing the same way. A scene has
// three parts: the build-up (until `changedAt` nears), the change itself
// (the old one is gone and the new one there at `changedAt`) and the new
// one shown, standing proud from `proudAt` on. Until `holdUntil` a game
// may let the player stop it.
//
// What a body can do is what a catching look's can (catch_looks.dart: its
// pieces shown or not by a reveal.dart key, lit in a colour; its size,
// width, height, spin, shake and rise), and also: its colour changes over
// time, it can be made thin from front to back (`deep`) and slid along
// the way it faces (`slide`).
import 'effect.dart' show VfxEffect, argbHex;
import 'form_change_effects.dart';
import 'reveal.dart';

/// A value over a scene's seconds: (time, value) keys, straight lines
/// between them, held before the first and after the last.
typedef FormTrack = List<(double, double)>;

/// A colour (0xAARRGGBB) over a scene's seconds, keyed like a [FormTrack].
typedef FormColours = List<(double, int)>;

List<List<Object>> _keys(FormTrack k) => [
  for (final (t, v) in k) [t, v],
];
List<List<Object>> _hues(FormColours k) => [
  for (final (t, v) in k) [t, argbHex(v)],
];

const _one = [(0.0, 1.0)], _none = [(0.0, 0.0)];
const _white = 0xFFFFFFFF, _black = 0xFF000000;

/// What one of the two bodies does over a scene.
class FormBody {
  const FormBody({
    this.from = RevealFrom.bottom,
    this.noise = 0.3,
    this.hold = 0.5,
    this.colour = const [(0, _white)],
    this.shown = _one,
    this.lit = _none,
    this.size = _one,
    this.wide = _one,
    this.tall = _one,
    this.deep = _one,
    this.spin = _none,
    this.shake = _none,
    this.rise = _none,
    this.slide = _none,
  });

  /// The order its pieces go in: the reveal.dart key.
  final RevealFrom from;
  final double noise;

  /// The point of the body its scaling and turning are about: 0 its
  /// lowest point, 1 its top.
  final double hold;

  /// The colour its lit pieces are drawn in, unlit.
  final FormColours colour;

  /// How much of it is there (pieces with a key at or past it are not
  /// drawn), and how much of what is there is in [colour] (the pieces with
  /// keys within this much below [shown]; 1: all of it).
  final FormTrack shown, lit;

  /// Its size; its width, height and depth on top of that.
  final FormTrack size, wide, tall, deep;

  /// Turns about its upright axis.
  final FormTrack spin;

  /// How hard it shakes, over its size.
  final FormTrack shake;

  /// How far it is lifted, in its own heights, and how far it is moved
  /// the way it faces (back, below 0), in its own sizes.
  final FormTrack rise, slide;

  Map<String, FormTrack> get tracks => {
    'shown': shown,
    'lit': lit,
    'size': size,
    'wide': wide,
    'tall': tall,
    'deep': deep,
    'spin': spin,
    'shake': shake,
    'rise': rise,
    'slide': slide,
  };

  Map<String, Object?> toJson() => {
    'reveal': {'from': from.name, 'noise': noise},
    'hold': hold,
    'colour': _hues(colour),
    'tracks': {for (final e in tracks.entries) e.key: _keys(e.value)},
  };
}

/// Which body an effect is sized and placed by.
enum FormOf {
  /// The one that changes.
  old,

  /// What it becomes.
  next,

  /// The one the camera is fitted to at that moment (between the two on
  /// the way from one to the other): what fills the picture.
  both,
}

/// An effect of a scene.
class FormEffect {
  const FormEffect(
    this.effect, {
    this.at = 0,
    this.until,
    this.of = FormOf.both,
    this.tint = _white,
    this.scale = 1,
    this.scaleEnd,
    this.up = 0.5,
    this.front = 0,
    this.side = 0,
    this.near = 0.4,
  });

  /// A [formChangeEffects] name.
  final String effect;

  /// When it starts, in the scene's seconds, and when it is taken away
  /// (null: when it has played once).
  final double at;
  final double? until;
  final FormOf of;

  /// The colour it is drawn in (multiplied into its pixels).
  final int tint;

  /// How big it is drawn, over its own size for the body's: when it
  /// starts, and ([scaleEnd], null: the same) when it is taken away.
  final double scale;
  final double? scaleEnd;

  /// Where its pivot is: [up] of the way up the body (0 the ground under
  /// it, 1 its top), [front] body sizes in front of its middle the way it
  /// faces (behind, below 0), [side] to its left, and then [near] body
  /// sizes towards the camera (away from it, below 0: a backdrop).
  final double up, front, side, near;

  VfxEffect get fx => formChangeEffects.firstWhere((e) => e.name == effect);

  /// When it is taken away.
  double get end => until ?? at + fx.duration - 1 / fx.fps;

  Map<String, Object?> toJson() => {
    'effect': effect,
    'at': at,
    'until': (end * 1000).round() / 1000,
    'loop': fx.loop,
    'of': of.name,
    'tint': argbHex(tint),
    'scale': [scale, scaleEnd ?? scale],
    'up': up,
    'front': front,
    'side': side,
    'near': near,
  };
}

/// Where the camera is over a scene. It looks at a point [look] of the
/// way up the body it is fitted to, from [far] times as far as that body
/// would just fill the picture's height, [turn] turns round it from in
/// front of it (to its left, above 0) and [tilt] degrees above it (from
/// below, under 0).
class FormCamera {
  const FormCamera({
    this.turn = const [(0, 0.08)],
    this.tilt = const [(0, 8)],
    this.far = const [(0, 2)],
    this.look = const [(0, 0.5)],
    this.fit = _none,
    this.shake = _none,
    this.fov = 40,
  });
  final FormTrack turn, tilt, far, look;

  /// Which body it is fitted to: 0 the old one, 1 the new, between them
  /// on the way.
  final FormTrack fit;

  /// How hard it shakes, over the fitted body's size.
  final FormTrack shake;

  /// Its upright angle of view, degrees.
  final double fov;

  Map<String, FormTrack> get tracks => {
    'turn': turn,
    'tilt': tilt,
    'far': far,
    'look': look,
    'fit': fit,
    'shake': shake,
  };

  Map<String, Object?> toJson() => {
    'fov': fov,
    'tracks': {for (final e in tracks.entries) e.key: _keys(e.value)},
  };
}

/// What is behind and under the bodies: a sky from [sky] overhead to
/// [horizon], the light on them, and a round floor.
class FormBackdrop {
  const FormBackdrop({
    required this.sky,
    required this.horizon,
    required this.floor,
    this.ambient = const [(0, 0xFF8088A0)],
    this.light = const [(0, 0xFFE8E0D0)],
    this.floorWide = 3.2,
  });
  final FormColours sky, horizon, floor, ambient, light;

  /// The floor's radius, in sizes of the bigger body. Its rim is the
  /// horizon's colour.
  final double floorWide;

  Map<String, FormColours> get colours => {
    'sky': sky,
    'horizon': horizon,
    'floor': floor,
    'ambient': ambient,
    'light': light,
  };

  Map<String, Object?> toJson() => {
    'floorWide': floorWide,
    'colours': {for (final e in colours.entries) e.key: _hues(e.value)},
  };
}

/// A scene.
class FormChange {
  const FormChange({
    required this.name,
    required this.what,
    required this.elements,
    required this.kinds,
    required this.seconds,
    required this.holdUntil,
    required this.changedAt,
    required this.proudAt,
    required this.backdrop,
    required this.camera,
    required this.old,
    required this.next,
    required this.effects,
    this.add = const [(0, _black)],
    this.multiply = const [(0, _white)],
  });

  final String name;

  /// What happens, in a line.
  final String what;

  /// What it suits: elements, and kinds of creature in plain words.
  final List<String> elements, kinds;

  /// How long it is; until when it may be stopped; when the old one is
  /// gone and the new one there; from when the new one stands proud (a
  /// game starts its own proud move then).
  final double seconds, holdUntil, changedAt, proudAt;

  final FormBackdrop backdrop;
  final FormCamera camera;
  final FormBody old, next;
  final List<FormEffect> effects;

  /// Laid over the whole picture: a colour added to it (black: nothing),
  /// and one it is multiplied by (white: nothing).
  final FormColours add, multiply;

  Map<String, Object?> toJson() => {
    'name': name,
    'what': what,
    'suits': {'elements': elements, 'kinds': kinds},
    'seconds': seconds,
    'holdUntil': holdUntil,
    'changedAt': changedAt,
    'proudAt': proudAt,
    'backdrop': backdrop.toJson(),
    'camera': camera.toJson(),
    'old': old.toJson(),
    'new': next.toJson(),
    'effects': [for (final e in effects) e.toJson()],
    'screen': {'add': _hues(add), 'multiply': _hues(multiply)},
  };
}

/// Motes all over the picture, behind the bodies, for the whole scene.
FormEffect _motes(double seconds, int tint) => FormEffect(
  'form_motes',
  until: seconds,
  tint: tint,
  scale: 1.5,
  near: -1.6,
);

/// One of an effect that loops, growing from nothing in [grow] seconds
/// and then staying: two rows.
List<FormEffect> _grown(
  String effect,
  double at,
  double grow,
  double until,
  double scale, {
  int tint = _white,
  FormOf of = FormOf.both,
  double up = 0.5,
  double front = 0,
  double near = 0.4,
}) => [
  FormEffect(
    effect,
    at: at,
    until: at + grow,
    of: of,
    tint: tint,
    scale: scale * 0.05,
    scaleEnd: scale,
    up: up,
    front: front,
    near: near,
  ),
  FormEffect(
    effect,
    at: at + grow,
    until: until,
    of: of,
    tint: tint,
    scale: scale,
    up: up,
    front: front,
    near: near,
  ),
];

/// A flash of [colour] over the picture at each of [at], gone [lasts]
/// seconds later; the last one [big], and longer.
FormColours _flashes(
  List<double> at,
  int colour, {
  int big = _white,
  double lasts = 0.18,
}) => [
  (0, _black),
  for (final (i, t) in at.indexed) ...[
    (t - 0.03, _black),
    (t, i == at.length - 1 ? big : colour),
    (t + (i == at.length - 1 ? 0.5 : lasts), _black),
  ],
];

/// A jolt at each of [at]: [by] at once, gone [lasts] seconds later.
FormTrack _jolts(List<double> at, double by, {double lasts = 0.25}) => [
  (0, 0),
  for (final t in at) ...[(t - 0.01, 0), (t, by), (t + lasts, 0)],
];

/// Each element's scene, where a game has nothing of its own to go by.
const formChangeElements = {
  'normal': 'bones',
  'fire': 'forge',
  'water': 'shed',
  'electric': 'storm',
  'grass': 'bloom',
  'ice': 'mirror',
  'fighting': 'forge',
  'poison': 'tar',
  'ground': 'shed',
  'flying': 'storm',
  'psychic': 'mirror',
  'bug': 'cocoon',
  'rock': 'forge',
  'ghost': 'bones',
  'dragon': 'shed',
  'dark': 'tar',
  'steel': 'forge',
};

const _silk = 0xFFE9E2CF, _dry = 0xFFB9AE98, _night = 0xFF05060F;
const _bone = 0xFFF6F2E0, _glass = 0xFF08060E, _tar = 0xFF0C0810;
const _blows = [2.4, 3.0, 3.5, 3.9, 4.2];
const _strikes = [2.2, 3.0, 3.6, 4.25];

/// The scenes.
final formChanges = <FormChange>[
  FormChange(
    name: 'cocoon',
    what:
        'Threads wind round it from the feet up until it is a pale pod; '
        'the pod beats, cracks with light and bursts, and the new one '
        'unfolds out of it.',
    elements: const ['bug', 'grass', 'poison'],
    kinds: const ['insects', 'worms', 'plants', 'what spins or hatches'],
    seconds: 7,
    holdUntil: 3.6,
    changedAt: 4.3,
    proudAt: 5.0,
    backdrop: const FormBackdrop(
      sky: [
        (0, 0xFF0B1410),
        (4.2, 0xFF060A08),
        (4.5, 0xFF2A3A1C),
        (7, 0xFF1C2C18),
      ],
      horizon: [
        (0, 0xFF2C4030),
        (4.2, 0xFF1C2A20),
        (4.5, 0xFF9CB060),
        (7, 0xFF6C8A48),
      ],
      floor: [(0, 0xFF182418)],
    ),
    camera: const FormCamera(
      turn: [(0, 0.10), (4, 0.16), (4.6, 0.06), (7, 0.03)],
      tilt: [(0, 12), (4, 8), (5.2, -4), (7, 2)],
      far: [(0, 1.37), (3.8, 1.01), (4.3, 0.98), (4.8, 1.37), (7, 1.17)],
      fit: [(4.0, 0), (4.6, 1)],
      shake: [(0, 0), (3.0, 0), (4.2, 0.012), (4.5, 0)],
    ),
    old: const FormBody(
      from: RevealFrom.top,
      noise: 0.55,
      colour: [(0, _silk)],
      lit: [(0.5, 0), (2.4, 1)],
      wide: [(2.0, 1), (2.8, 0.78)],
      tall: [(2.0, 1), (2.8, 1.06)],
      size: [
        (3.0, 1), (3.12, 1.07), (3.3, 1), (3.55, 1), (3.66, 1.09), (3.8, 1), //
        (3.9, 1), (4.0, 1.12), (4.1, 1), (4.2, 1.16),
      ],
      shake: [(3.0, 0), (4.2, 0.03)],
      shown: [(4.2, 1), (4.55, 0)],
    ),
    next: const FormBody(
      from: RevealFrom.centre,
      colour: [(0, 0xFFFFFFE0)],
      shown: [(4.15, 0), (4.5, 1)],
      lit: [(4.15, 1), (5.2, 1), (6.0, 0)],
      wide: [(4.2, 0.7), (5.0, 0.7), (5.35, 1.12), (5.6, 1)],
      tall: [(4.2, 0.85), (5.0, 0.85), (5.35, 1.05), (5.6, 1)],
    ),
    effects: [
      _motes(7, 0xA0C8D890),
      const FormEffect(
        'form_threads',
        at: 0.4,
        until: 3.0,
        of: FormOf.old,
        tint: _silk,
        scale: 0.9,
      ),
      for (final t in const [3.0, 3.55, 3.9])
        FormEffect('form_pulse', at: t, of: FormOf.old, tint: 0xFFD8F080),
      const FormEffect(
        'form_cracks',
        at: 3.35,
        of: FormOf.old,
        tint: 0xFFF4FFB0,
        scale: 0.8,
      ),
      const FormEffect(
        'form_burst',
        at: 4.2,
        of: FormOf.old,
        tint: _silk,
        scale: 0.8,
      ),
      const FormEffect(
        'form_flash',
        at: 4.25,
        of: FormOf.next,
        tint: 0xFFF0FFC0,
        near: -0.4,
      ),
      const FormEffect(
        'form_rays',
        at: 4.6,
        until: 7,
        of: FormOf.next,
        tint: 0x90F0E890,
        near: -1.2,
      ),
      const FormEffect(
        'form_sheen',
        at: 5.2,
        until: 7,
        of: FormOf.next,
        tint: 0xFFFFFFD0,
      ),
    ],
    add: const [(4.15, _black), (4.25, 0xFFE8FFC0), (4.7, _black)],
    multiply: const [
      (0, _white),
      (3.0, 0xFFB0B0B0),
      (4.2, 0xFF707070),
      (4.3, _white),
    ],
  ),
  FormChange(
    name: 'shed',
    what:
        'It dries out and dulls from the head down, shudders, and its old '
        'skin splits and slumps to the ground behind it as the new one '
        'climbs out wet; the skin crumbles away.',
    elements: const ['water', 'ground', 'dragon', 'ice'],
    kinds: const ['what has a shell or scales', 'crabs', 'lizards', 'snakes'],
    seconds: 7,
    holdUntil: 3.4,
    changedAt: 4.4,
    proudAt: 5.2,
    backdrop: const FormBackdrop(
      sky: [(0, 0xFF081418), (4.3, 0xFF081418), (5.2, 0xFF103844)],
      horizon: [(0, 0xFF1C4A50), (4.3, 0xFF1C4A50), (5.2, 0xFF5CB0B0)],
      floor: [(0, 0xFF0C2428)],
    ),
    camera: const FormCamera(
      turn: [(0, 0.12), (3.4, 0.2), (4.6, 0.14), (7, 0.08)],
      tilt: [(0, 6), (3.4, 16), (4.6, 4), (7, 0)],
      far: [(0, 1.23), (3.4, 1.04), (4.4, 1.43), (7, 1.17)],
      fit: [(3.5, 0), (4.4, 1)],
    ),
    old: const FormBody(
      noise: 0.35,
      hold: 0,
      colour: [(0, _dry)],
      lit: [(0.4, 0), (2.2, 1)],
      shake: [(2.2, 0), (2.6, 0.025), (3.4, 0.025), (3.5, 0)],
      tall: [(3.4, 1), (4.2, 0.16)],
      wide: [(3.4, 1), (4.2, 1.22)],
      slide: [(3.4, 0), (4.4, -0.55)],
      shown: [(5.0, 1), (6.2, 0)],
    ),
    next: const FormBody(
      noise: 0.2,
      hold: 0,
      colour: [(0, 0xFFD8F4FF)],
      shown: [(3.5, 0), (4.4, 1)],
      size: [(3.5, 0.8), (4.4, 1)],
      tall: [(3.5, 0.3), (4.4, 1.08), (4.7, 1)],
      lit: [(3.5, 1), (4.6, 1), (5.6, 0)],
    ),
    effects: [
      _motes(7, 0x8090C8C8),
      const FormEffect(
        'form_flakes',
        at: 1.0,
        until: 4.2,
        of: FormOf.old,
        tint: _dry,
        scale: 0.75,
      ),
      const FormEffect(
        'form_cracks',
        at: 3.0,
        of: FormOf.old,
        tint: 0xFFE0F8FF,
        scale: 0.8,
      ),
      const FormEffect(
        'form_flash',
        at: 4.4,
        of: FormOf.next,
        tint: 0xFFC0F0FF,
        scale: 0.6,
        near: -0.4,
      ),
      const FormEffect(
        'form_wave',
        at: 4.45,
        of: FormOf.next,
        tint: 0xFF9CC8D8,
        up: 0,
      ),
      const FormEffect(
        'form_drips',
        at: 4.4,
        until: 6.6,
        of: FormOf.next,
        tint: 0xFFBFE8FF,
      ),
      const FormEffect(
        'form_sheen',
        at: 4.6,
        until: 7,
        of: FormOf.next,
        tint: 0xFFE0FFFF,
      ),
      const FormEffect(
        'form_ash',
        at: 5.0,
        until: 6.3,
        of: FormOf.old,
        tint: _dry,
        scale: 0.7,
        up: 0.1,
        front: -0.55,
      ),
    ],
    add: const [(4.35, _black), (4.45, 0xFF60A0A0), (4.8, _black)],
    multiply: const [
      (0, _white),
      (2.4, 0xFFC8C0B0),
      (4.3, 0xFFC8C0B0),
      (4.5, _white),
    ],
  ),
  FormChange(
    name: 'storm',
    what:
        'It goes dark from the feet up until only its shape is left, a '
        'storm flickering inside it while cloud closes in; bolt after '
        'bolt strikes it, and after the last the shape is another, its '
        'colours coming back as the sky clears.',
    elements: const ['electric', 'flying', 'water', 'dragon'],
    kinds: const ['what flies', 'what is quick', 'weather and sky things'],
    seconds: 6.8,
    holdUntil: 3.6,
    changedAt: 4.3,
    proudAt: 5.0,
    backdrop: const FormBackdrop(
      sky: [(0, 0xFF0A0C18), (4.8, 0xFF0A0C18), (5.8, 0xFF27406C)],
      horizon: [(0, 0xFF2A2E44), (4.8, 0xFF2A2E44), (5.8, 0xFFE0B870)],
      floor: [(0, 0xFF10121C)],
    ),
    camera: FormCamera(
      turn: const [(0, 0.08), (4.2, -0.06), (4.4, 0.1), (6.8, 0.05)],
      tilt: const [(0, 10), (4.2, -6), (6.8, 3)],
      far: const [(0, 1.43), (4.2, 1.1), (4.5, 1.43), (6.8, 1.17)],
      fit: const [(4.2, 0), (4.35, 1)],
      shake: _jolts(_strikes, 0.03),
    ),
    old: FormBody(
      from: RevealFrom.top,
      noise: 0.1,
      colour: const [(0, _night)],
      lit: const [(0.3, 0), (1.6, 1)],
      size: [
        (0, 1),
        for (final t in _strikes) ...[
          (t - 0.01, 1),
          (t + 0.04, 1.08),
          (t + 0.2, 1),
        ],
      ],
      shake: const [(1.6, 0), (4.2, 0.02)],
      shown: const [(4.25, 1), (4.3, 0)],
    ),
    next: const FormBody(
      from: RevealFrom.top,
      noise: 0.15,
      colour: [(0, _night)],
      shown: [(4.26, 0), (4.3, 1)],
      lit: [(4.26, 1), (4.9, 1), (5.9, 0)],
      size: [(4.3, 1.12), (4.7, 1)],
    ),
    effects: [
      const FormEffect(
        'form_clouds',
        until: 5.4,
        tint: 0xFF5A6078,
        scale: 1.5,
        near: -1.5,
      ),
      const FormEffect(
        'form_rain',
        at: 0.8,
        until: 5.4,
        tint: 0x90A0B0D0,
        scale: 1.4,
        near: 0.9,
      ),
      const FormEffect(
        'form_inside',
        at: 1.4,
        until: 4.25,
        of: FormOf.old,
        tint: 0xFFB8D0FF,
        scale: 0.85,
      ),
      for (final (i, t) in _strikes.indexed)
        FormEffect(
          'form_strike',
          at: t,
          of: FormOf.old,
          tint: 0xFFE0E8FF,
          up: 0.9,
          scale: 0.8 + 0.1 * i,
        ),
      const FormEffect('form_wave', at: 4.25, tint: 0xFFB8C8F0, up: 0),
      const FormEffect(
        'form_flash',
        at: 4.27,
        of: FormOf.next,
        tint: 0xFFE0E8FF,
        near: -0.4,
      ),
      const FormEffect(
        'form_inside',
        at: 4.3,
        until: 5.1,
        of: FormOf.next,
        tint: 0xFFB8D0FF,
        scale: 0.85,
      ),
      const FormEffect(
        'form_rays',
        at: 5.0,
        until: 6.8,
        of: FormOf.next,
        tint: 0x80FFF0B0,
        near: -1.2,
      ),
    ],
    add: _flashes(_strikes, 0xFF8890B0),
    multiply: const [
      (0, _white),
      (1.6, 0xFF9098B8),
      (4.3, 0xFF9098B8),
      (5.4, _white),
    ],
  ),
  FormChange(
    name: 'bones',
    what:
        'Flecks of light spread over it and its flesh blows away as ash, '
        'leaving a frame of light in its shape; the frame spins, shrinks '
        'and rises, bursts out as the new one\'s frame, and that fills in '
        'and takes colour.',
    elements: const ['ghost', 'normal', 'psychic', 'fighting'],
    kinds: const ['spirits', 'beasts', 'what has bones', 'anything'],
    seconds: 7,
    holdUntil: 3.3,
    changedAt: 4.2,
    proudAt: 5.2,
    backdrop: const FormBackdrop(
      sky: [(0, 0xFF0C0A14), (5.0, 0xFF0C0A14), (6.0, 0xFF1A1630)],
      horizon: [(0, 0xFF2A2440), (5.0, 0xFF2A2440), (6.0, 0xFF7A68A8)],
      floor: [(0, 0xFF14101E)],
    ),
    camera: const FormCamera(
      turn: [(0, 0.15), (4.2, -0.1), (7, 0.04)],
      tilt: [(0, 14), (4.2, 20), (5.2, 6), (7, 2)],
      far: [(0, 1.3), (4.2, 0.98), (5.0, 1.43), (7, 1.17)],
      fit: [(4.15, 0), (4.6, 1)],
    ),
    old: const FormBody(
      from: RevealFrom.centre,
      noise: 0.85,
      colour: [(0, _bone)],
      lit: [(0.3, 0), (1.4, 1)],
      shown: [(1.6, 1), (2.8, 0.3), (4.15, 0.3), (4.2, 0)],
      spin: [(2.6, 0), (3.4, 0.25), (3.9, 0.8), (4.2, 1.5)],
      size: [(3.2, 1), (4.2, 0.35)],
      rise: [(2.6, 0), (4.2, 0.25)],
    ),
    next: const FormBody(
      from: RevealFrom.centre,
      noise: 0.85,
      colour: [(0, _bone)],
      shown: [(4.2, 0), (4.25, 0.3), (4.7, 0.3), (5.6, 1)],
      lit: [(4.2, 1), (5.6, 1), (6.4, 0)],
      size: [(4.2, 0.35), (4.9, 1.05), (5.1, 1)],
      spin: [(4.2, -1), (5.0, 0)],
      rise: [(4.2, 0.25), (5.0, 0)],
    ),
    effects: [
      _motes(7, 0x90B0A8E0),
      const FormEffect(
        'form_ash',
        at: 1.6,
        until: 3.0,
        of: FormOf.old,
        tint: 0xFFCFC8B8,
        scale: 0.75,
      ),
      const FormEffect(
        'form_gather',
        at: 2.8,
        until: 4.25,
        tint: 0xFFFFF8D0,
        of: FormOf.old,
        scale: 0.6,
        up: 0.7,
      ),
      const FormEffect('form_pulse', at: 4.2, tint: 0xFFFFF8D0, up: 0.7),
      const FormEffect(
        'form_flash',
        at: 4.25,
        of: FormOf.next,
        tint: 0xFFFFF8E0,
        scale: 0.8,
        up: 0.7,
        near: -0.4,
      ),
      const FormEffect(
        'form_wave',
        at: 5.02,
        of: FormOf.next,
        tint: 0xFFD8D0F0,
        up: 0,
      ),
      const FormEffect(
        'form_sheen',
        at: 5.6,
        until: 7,
        of: FormOf.next,
        tint: 0xFFFFF8E0,
      ),
    ],
    add: const [(4.15, _black), (4.22, 0xFF8078A0), (4.6, _black)],
    multiply: const [
      (0, _white),
      (1.6, 0xFF9088A8),
      (5.2, 0xFF9088A8),
      (5.8, _white),
    ],
  ),
  FormChange(
    name: 'mirror',
    what:
        'A tall black glass grows out of the ground behind it; the dark '
        'creeps over it from the back, it goes flat as a picture and '
        'slides into the glass. The glass cracks and breaks, and the new '
        'one comes out of it flat and dark, fills out and takes colour.',
    elements: const ['dark', 'psychic', 'ice', 'steel', 'ghost'],
    kinds: const ['what is uncanny', 'made things', 'cold things'],
    seconds: 7.2,
    holdUntil: 3.4,
    changedAt: 4.4,
    proudAt: 5.4,
    backdrop: const FormBackdrop(
      sky: [(0, 0xFF121018), (5.0, 0xFF121018), (6.0, 0xFF262238)],
      horizon: [(0, 0xFF4A4458), (5.0, 0xFF4A4458), (6.0, 0xFF8A84B0)],
      floor: [(0, 0xFF24222E)],
    ),
    camera: const FormCamera(
      turn: [(0, 0.09), (3.4, 0.14), (4.4, 0.06), (7.2, 0.09)],
      tilt: [(0, 8), (7.2, 3)],
      far: [(0, 1.56), (3.4, 1.37), (4.4, 1.62), (7.2, 1.17)],
      fit: [(3.5, 0), (4.4, 1)],
      shake: [(0, 0), (4.38, 0), (4.4, 0.03), (4.8, 0)],
    ),
    old: const FormBody(
      from: RevealFrom.front,
      noise: 0.1,
      colour: [(0, _glass)],
      lit: [(1.0, 0), (2.2, 1)],
      deep: [(2.2, 1), (2.9, 0.06)],
      slide: [(2.6, 0), (3.4, -0.7)],
      size: [(2.9, 1), (3.4, 0.85)],
      shown: [(3.4, 1), (3.45, 0)],
    ),
    next: const FormBody(
      from: RevealFrom.front,
      noise: 0.1,
      colour: [(0, _glass)],
      shown: [(4.4, 0), (4.45, 1)],
      lit: [(4.4, 1), (5.2, 1), (6.2, 0)],
      deep: [(4.4, 0.06), (5.0, 0.06), (5.4, 1)],
      slide: [(4.4, -0.7), (5.2, 0)],
    ),
    effects: [
      _motes(7.2, 0x80A0A8D0),
      ..._grown(
        'form_mirror',
        0.3,
        0.7,
        4.42,
        0.62,
        up: 0,
        front: -0.75,
        near: 0,
      ),
      const FormEffect(
        'form_pulse',
        at: 3.4,
        tint: 0xFFB0A8E0,
        front: -0.7,
        near: 0.1,
      ),
      const FormEffect(
        'form_cracks',
        at: 3.5,
        tint: _white,
        front: -0.7,
        near: 0.1,
        up: 0.6,
      ),
      const FormEffect(
        'form_cracks',
        at: 3.85,
        tint: _white,
        front: -0.7,
        near: 0.12,
        up: 0.4,
        scale: 1.2,
      ),
      const FormEffect(
        'form_burst',
        at: 4.4,
        tint: 0xFFB8C0D8,
        front: -0.7,
        near: 0.1,
      ),
      const FormEffect(
        'form_flash',
        at: 4.4,
        tint: 0xFFD0C8FF,
        front: -0.7,
        near: 0,
      ),
      const FormEffect(
        'form_wave',
        at: 5.2,
        of: FormOf.next,
        tint: 0xFFC0B8E0,
        up: 0,
      ),
      const FormEffect(
        'form_sheen',
        at: 5.6,
        until: 7.2,
        of: FormOf.next,
        tint: 0xFFE0D8FF,
      ),
    ],
    add: const [(4.38, _black), (4.45, 0xFFC0B8FF), (4.9, _black)],
    multiply: const [
      (0, _white),
      (2.2, 0xFFA8A0C0),
      (4.4, 0xFFA8A0C0),
      (4.6, _white),
    ],
  ),
  FormChange(
    name: 'forge',
    what:
        'It heats from the feet up, red to white, and blow after blow '
        'lands on it, each flattening it in a shower of sparks; after the '
        'last it is the new one, white hot, and it is quenched in steam '
        'and cools to its own colours.',
    elements: const ['fire', 'steel', 'rock', 'fighting'],
    kinds: const ['what is hard or armoured', 'fighters', 'what burns'],
    seconds: 6.8,
    holdUntil: 3.5,
    changedAt: 4.2,
    proudAt: 5.1,
    backdrop: const FormBackdrop(
      sky: [(0, 0xFF140604), (6.8, 0xFF2A0C06)],
      horizon: [(0, 0xFF6A1C08), (4.2, 0xFFE06018), (6.8, 0xFF8A3010)],
      floor: [(0, 0xFF200A06)],
      ambient: [(0, 0xFFA08070)],
    ),
    camera: FormCamera(
      turn: const [(0, -0.1), (4.2, -0.04), (6.8, -0.09)],
      tilt: const [(0, 4), (4.2, 10), (5, -5), (6.8, 0)],
      far: const [(0, 1.37), (4.2, 1.1), (4.6, 1.49), (6.8, 1.17)],
      fit: const [(4.1, 0), (4.3, 1)],
      shake: _jolts(_blows, 0.035),
    ),
    old: FormBody(
      from: RevealFrom.top,
      noise: 0.2,
      hold: 0,
      colour: const [
        (0.4, 0xFF7A1808),
        (2, 0xFFE85A10),
        (3.4, 0xFFFFD860),
        (4.1, 0xFFFFFFF0),
      ],
      lit: const [(0.4, 0), (2, 1)],
      tall: [
        (0, 1),
        for (final (i, t) in _blows.indexed) ...[
          (t, 1), (t + 0.05, 0.8 - 0.03 * i), (t + 0.2, 1), //
        ],
      ],
      wide: [
        (0, 1),
        for (final (i, t) in _blows.indexed) ...[
          (t, 1), (t + 0.05, 1.14 + 0.02 * i), (t + 0.2, 1), //
        ],
      ],
      shown: const [(4.22, 1), (4.24, 0)],
    ),
    next: const FormBody(
      from: RevealFrom.top,
      noise: 0.2,
      hold: 0,
      colour: [(4.2, 0xFFFFFFF0), (5.0, 0xFFFFC040), (5.9, 0xFFB02808)],
      shown: [(4.22, 0), (4.24, 1)],
      lit: [(4.2, 1), (5.0, 1), (6.1, 0)],
      tall: [(4.24, 0.7), (4.4, 1.12), (4.6, 1)],
      wide: [(4.24, 1.25), (4.4, 0.94), (4.6, 1)],
    ),
    effects: [
      const FormEffect(
        'form_embers',
        until: 6.8,
        tint: 0xFFFF9030,
        scale: 1.5,
        near: -1.4,
      ),
      for (final (i, t) in _blows.indexed)
        FormEffect(
          'form_sparks',
          at: t,
          of: FormOf.old,
          tint: 0xFFFFD070,
          up: 0.95,
          scale: 0.8 + 0.12 * i,
        ),
      const FormEffect('form_wave', at: 4.2, tint: 0xFFFF8020, up: 0),
      const FormEffect(
        'form_flash',
        at: 4.2,
        of: FormOf.next,
        tint: 0xFFFFE0A0,
        near: -0.4,
      ),
      const FormEffect(
        'form_steam',
        at: 4.9,
        of: FormOf.next,
        tint: 0xFFE8E0D8,
        up: 0.25,
        near: 0.5,
      ),
      const FormEffect(
        'form_sheen',
        at: 5.8,
        until: 6.8,
        of: FormOf.next,
        tint: 0xFFFFE8B0,
      ),
    ],
    add: _flashes(_blows, 0xFF703008, big: 0xFFFFF0D0),
  ),
  FormChange(
    name: 'tar',
    what:
        'A black pool spreads under it and the black climbs it; it melts '
        'down into the pool, which boils, and the new one rises out of '
        'it black, the tar running off it from the head down.',
    elements: const ['poison', 'dark', 'ghost', 'water'],
    kinds: const ['slimes', 'fungus', 'what is foul', 'what has no bones'],
    seconds: 7.2,
    holdUntil: 3.6,
    changedAt: 4.4,
    proudAt: 5.6,
    backdrop: const FormBackdrop(
      sky: [(0, 0xFF0E1008)],
      horizon: [(0, 0xFF3C4818), (5.6, 0xFF3C4818), (7.2, 0xFF708028)],
      floor: [(0, 0xFF20260E)],
    ),
    camera: const FormCamera(
      turn: [(0, 0.06), (3.8, 0.14), (7.2, 0.07)],
      tilt: [(0, 10), (3.8, 24), (5.4, 6), (7.2, 2)],
      far: [(0, 1.3), (3.8, 1.1), (5.4, 1.43), (7.2, 1.17)],
      look: [(0, 0.5), (2.6, 0.5), (3.8, 0.15), (5.4, 0.5)],
      fit: [(3.9, 0), (4.4, 1)],
    ),
    old: const FormBody(
      from: RevealFrom.top,
      noise: 0.15,
      hold: 0,
      colour: [(0, _tar)],
      lit: [(0.8, 0), (2.4, 1)],
      tall: [(2.6, 1), (3.8, 0.08)],
      wide: [(2.6, 1), (3.8, 1.5)],
      shown: [(3.9, 1), (4.1, 0)],
    ),
    next: const FormBody(
      from: RevealFrom.top,
      noise: 0.15,
      hold: 0,
      colour: [(0, _tar)],
      shown: [(4.3, 0), (4.35, 1)],
      lit: [(4.3, 1), (5.4, 1), (6.6, 0)],
      tall: [(4.3, 0.05), (5.3, 1.1), (5.6, 1)],
      wide: [(4.3, 1.4), (5.3, 0.92), (5.6, 1)],
    ),
    effects: [
      _motes(7.2, 0x709CB040),
      ..._grown('form_pool', 0.2, 1.4, 5.8, 1.0, tint: _tar, up: 0, near: 0.05),
      const FormEffect(
        'form_pool',
        at: 5.8,
        until: 6.8,
        tint: _tar,
        up: 0,
        near: 0.05,
        scaleEnd: 0.05,
      ),
      for (final t in const [3.8, 4.05, 4.25])
        FormEffect('form_pulse', at: t, tint: 0xFF8CA030, up: 0.05),
      const FormEffect(
        'form_drips',
        at: 5.0,
        until: 7.0,
        of: FormOf.next,
        tint: 0xFF181020,
      ),
      const FormEffect(
        'form_wave',
        at: 5.3,
        of: FormOf.next,
        tint: 0xFF2A2030,
        up: 0,
        scale: 0.7,
      ),
      const FormEffect(
        'form_sheen',
        at: 6.4,
        until: 7.2,
        of: FormOf.next,
        tint: 0xFFD8F080,
      ),
    ],
    multiply: const [
      (0, _white),
      (2.6, 0xFFB8C890),
      (6.0, 0xFFB8C890),
      (6.8, _white),
    ],
  ),
  FormChange(
    name: 'bloom',
    what:
        'It withers brown from the head down and shrivels to a seed on '
        'the ground; shoots come up round it, and the new one grows up '
        'out of the earth green, a flower bursting open as the sky turns '
        'to day.',
    elements: const ['grass', 'bug', 'ground'],
    kinds: const ['plants', 'fungus', 'what grows'],
    seconds: 7,
    holdUntil: 3.3,
    changedAt: 4.3,
    proudAt: 5.3,
    backdrop: const FormBackdrop(
      sky: [(0, 0xFF1A1208), (3.6, 0xFF1A1208), (4.8, 0xFF2C5A88)],
      horizon: [(0, 0xFF5A4020), (3.6, 0xFF5A4020), (4.8, 0xFFCFE8A0)],
      floor: [(0, 0xFF2A1C0C), (3.6, 0xFF2A1C0C), (4.8, 0xFF2C5A1C)],
    ),
    camera: const FormCamera(
      turn: [(0, -0.07), (7, 0.09)],
      tilt: [(0, 8), (3.2, 22), (4.6, 0), (7, 3)],
      far: [(0, 1.3), (3.2, 0.91), (4.6, 1.49), (7, 1.17)],
      look: [(0, 0.5), (1.8, 0.5), (3.2, 0.15), (4.6, 0.5)],
      fit: [(3.3, 0), (3.8, 1)],
    ),
    old: const FormBody(
      noise: 0.4,
      hold: 0,
      colour: [(0, 0xFF6A4A22)],
      lit: [(0.4, 0), (1.8, 1)],
      size: [(1.8, 1), (3.0, 0.28)],
      spin: [(1.8, 0), (3.0, 0.5)],
      shown: [(3.3, 1), (3.45, 0)],
    ),
    next: const FormBody(
      noise: 0.25,
      hold: 0,
      colour: [(0, 0xFF9CD850)],
      shown: [(3.6, 0), (4.6, 1)],
      size: [(3.6, 0.3), (4.6, 1.08), (4.9, 1)],
      lit: [(3.6, 1), (4.8, 1), (5.8, 0)],
    ),
    effects: [
      _motes(7, 0xA0D8D070),
      const FormEffect(
        'form_flakes',
        at: 0.8,
        until: 3.0,
        of: FormOf.old,
        tint: 0xFF8A6A32,
      ),
      const FormEffect(
        'form_vines',
        at: 2.9,
        of: FormOf.next,
        tint: 0xFF58A030,
        up: 0,
        scale: 0.7,
      ),
      const FormEffect(
        'form_vines',
        at: 3.5,
        of: FormOf.next,
        tint: 0xFF70B838,
        up: 0,
        near: -0.3,
      ),
      const FormEffect(
        'form_flash',
        at: 4.5,
        of: FormOf.next,
        tint: 0xFFFFF0B0,
        scale: 0.6,
        up: 0.7,
        near: -0.4,
      ),
      const FormEffect(
        'form_petals',
        at: 4.5,
        of: FormOf.next,
        tint: 0xFFFF7AA8,
        up: 0.7,
      ),
      const FormEffect(
        'form_rays',
        at: 4.8,
        until: 7,
        of: FormOf.next,
        tint: 0x70FFF0A0,
        near: -1.2,
      ),
      const FormEffect(
        'form_sheen',
        at: 5.4,
        until: 7,
        of: FormOf.next,
        tint: 0xFFFFFFD0,
      ),
    ],
    add: const [(4.45, _black), (4.52, 0xFF807850), (4.9, _black)],
    multiply: const [
      (0, _white),
      (1.8, 0xFFC8B088),
      (3.6, 0xFFC8B088),
      (4.2, _white),
    ],
  ),
];

/// The file the scenes are written to, beside the effects they use.
const formChangesFile = 'form_changes.json';

/// The effects the scenes use, by name.
List<String> formChangeSceneEffects() => {
  for (final s in formChanges)
    for (final e in s.effects) e.effect,
}.toList()..sort();

/// Everything a game needs to play the scenes ([formChangesFile]).
Map<String, Object?> formChangesJson() => {
  'format': 'form-changes/1',
  'bodyMetres': formBodyMetres,
  'how': const [
    'A scene shows one creature (`old`) becoming another (`new`) on a '
        'screen of its own: nothing else is in the picture. Both stand on '
        'the same spot, facing the same way. Times are seconds from the '
        'start. A track is [time, value] keys: straight lines between '
        'them, held before the first and after the last; a colour track '
        'the same, each part of the colour by itself.',
    'The moments: until `holdUntil` the player may stop it (then show the '
        'old one whole again and leave); at `changedAt` the old one is '
        'gone and the new one there; from `proudAt` the new one stands '
        'proud (start its own proud move then); at `seconds` it is over '
        'and the new one is exactly as it is made.',
    'A body\'s pieces: each (a triangle; in a shader, a pixel) has a key '
        'from 0 to 1 as its `reveal` says (`from` and `noise`, as in an '
        'effect\'s own `reveal`). Pieces with a key at or past track '
        '`shown` are not drawn; those less than `lit` below it are drawn '
        'in `colour` (as it is at that time), unlit; the rest as they are.',
    'A body as a whole: the point `hold` of the way up it (0 its lowest '
        'point, 1 its top) is what the rest is about. Scale x by `size` x '
        '`wide`, y by `size` x `tall` and z (the way it faces) by `size` '
        'x `wide` x `deep` about it; turn it `spin` turns about its '
        'upright axis; move it `rise` body heights up and `slide` body '
        'sizes the way it faces (back, below 0); jitter it by up to '
        '`shake` x its size. A body\'s size is the bigger of its height '
        'and nine tenths of its width or length.',
    'The camera looks at the point `look` of the way up the body it is '
        'fitted to (`fit`: 0 the old one, 1 the new, its size and height '
        'between the two on the way), from `far` x the distance at which '
        'that body\'s size just fills the picture\'s height at `fov` '
        'degrees, `turn` turns round it from straight in front of it and '
        '`tilt` degrees above it. `shake`: jitter by up to that x the '
        'body\'s size.',
    'The backdrop: a sky from `sky` overhead to `horizon`, the bodies '
        'lit by `ambient` and a sun of `light`, and a round flat floor '
        'under them, `floorWide` sizes of the bigger body in radius, '
        '`floor` in the middle fading to `horizon` at its rim.',
    'Effects: each is a flipbook of the same folder (<effect>.png and '
        '.vfx.json), drawn facing the camera from `at` to `until` (`loop`: '
        'round and round), multiplied by `tint`. It is drawn for a body '
        '`bodyMetres` big: its side is its own billboardMetres x the '
        'size of the body it is `of` (old, next, or both: the one the '
        'camera is fitted to at that moment, by `fit`) / bodyMetres x scale (scale[0] at `at` to scale[1] at '
        '`until`). Its pivot: `up` of the way up that body as it stands '
        'unchanged (0 the ground), `front` sizes in front of its middle, '
        '`side` to its left, then `near` sizes towards the camera (away, '
        'below 0: behind everything).',
    'The screen: over the whole picture, `add` is a colour added to it '
        '(black: nothing) and `multiply` one it is multiplied by (white: '
        'nothing).',
    'No scene is another played backwards, and none may be played '
        'backwards.',
  ],
  'elements': formChangeElements,
  'effects': formChangeSceneEffects(),
  'scenes': [for (final s in formChanges) s.toJson()],
};
