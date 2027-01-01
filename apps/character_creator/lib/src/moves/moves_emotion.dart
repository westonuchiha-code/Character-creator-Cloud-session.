// Body language for every mood: each of the Mood page's faces
// (character_kit's [Mood]) has a body pose to go with it, held, with a
// short gentle loop of breathing and small shifts, so a game has a pose
// to start an animation from. Each move says which mood face goes with
// it ([moodOfMove]): the stage puts that face on when the move is
// picked, and an export writes it in the clip's extras (EXPORTS.md).
//
// Where an older move already is that mood's body (Sad, Angry fists,
// Think, Cheer), the mood uses it ([emotionMoves]); the one-off moves
// that act a mood out (Startled, Jump for joy, Shy, Grief, Taunt, Shrug)
// are named as its [EmotionMove.action] and carry the mood too.
//
// The poses are scored from where the weight is (moves_body.dart): the
// feet stay planted wherever the hips go. Hands that belong on the body
// (over the eyes, on the cheeks, on the hips, on the heart, on the knees)
// are put there on each figure by hand_place.dart ([emotionTouch]); the
// clasped and folded hands reuse its palm-to-palm, folded-arms and
// folded-in-front solvers.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show Mood;
import 'package:engine3d/engine3d.dart' show Matrix4, Vector3;

import 'moves.dart';
import 'moves_body.dart';
import 'moves_human.dart' show humanMove;
import 'moves_running.dart' show shotClutch;

part 'moves_photo.dart';

/// A mood's body: the move that holds its pose, and the one-off move
/// that acts it out, if there is one.
class EmotionMove {
  const EmotionMove(this.mood, this.move, {this.action});
  final Mood mood;

  /// The held pose (a [Move.id]): a loop.
  final String move;

  /// An older one-off move that acts the mood out (also carries it).
  final String? action;
}

/// Where a hand is laid on the figure.
enum Spot {
  /// Over the eye on its own side (both: over the eyes).
  eyes,

  /// On the cheek on its own side.
  cheek,

  /// Over the mouth.
  mouth,

  /// Under the chin.
  chin,

  /// On the forehead.
  forehead,

  /// On the side of the head (the temple), on its own side.
  temple,

  /// On the back of the head (over the hair).
  backHead,

  /// On the back of the neck.
  nape,

  /// Over the top of the head from its own side, the fore arm resting
  /// on the crown.
  crown,

  /// At the brow, the hand flat and palm down, shading the eyes.
  brow,

  /// Flat on the chest, over the heart.
  heart,

  /// Flat on the belly.
  belly,

  /// On the hip, on its own side (the fingers forward).
  hip,

  /// On the front of the thigh, just above the knee on its own side.
  knee,

  /// At the front pocket on its own side: the hand flat on the front of
  /// the hip, the fingers down (a thumb hooked in the pocket).
  pocket,

  /// On the belt at the front, on its own side, the fingers towards the
  /// buckle and the elbow back.
  belt,

  /// Round the other arm's elbow (that arm hanging).
  elbow;

  /// Whether the spot is on the head (the arms are not kept from it).
  bool get onHead => index <= Spot.brow.index;
}

/// A hand laid on a spot of the figure for the whole move.
class EmotionTouch {
  const EmotionTouch(
    this.side,
    this.spot, {
    this.across = 0,
    this.out = 0,
    this.lift = 0,
    this.rub = 0,
    this.rubs = 1,
    this.backOf = false,
    this.tuck = false,
    this.pole,
    this.from = 0,
    this.by = 0,
    this.until = double.infinity,
    this.gone = double.infinity,
  });

  /// When the hand sets off for the spot and when it is there (seconds):
  /// until [from] the arm does what the move says. Both 0: there all along.
  final double from, by;

  /// When it lets go of the spot again, and is back to the move's own arm.
  final double until, gone;

  /// How far the hand is on its way at [time]: 0 the move's own arm, 1 there.
  double on(double time) {
    if (time > until) {
      final k = ((gone - time) / (gone - until)).clamp(0.0, 1.0);
      return k * k * (3 - 2 * k);
    }
    if (by <= 0 || time >= by) return 1;
    if (time <= from) return 0;
    final k = (time - from) / (by - from);
    return k * k * (3 - 2 * k);
  }

  /// Where the elbow goes (x out to the hand's own side, y up, z
  /// forward), if not where the spot usually has it.
  final (double, double, double)? pole;

  /// In the pocket, not on it: the fingers go in under the cloth as far as
  /// hides them the whole move, the wrist stays out. Where a figure's cloth
  /// has no room for them the hand lies on the pocket.
  final bool tuck;

  /// The back of the hand laid on the spot, not the palm.
  final bool backOf;

  /// 'L' or 'R'.
  final String side;
  final Spot spot;

  /// How far over to the other side the spot is, in parts of half the
  /// shoulders' width (the right hand on the heart: on the left).
  /// A pocket or the belt: in parts of half the waist's width (less than
  /// 0: further out to its own side).
  final double across;

  /// Held this much further off (metres, Juno's size): a hand over the
  /// other.
  final double out;

  /// Moved up this much (metres, Juno's size; down if less than 0).
  final double lift;

  /// How far the hand rubs back and forth along its fingers (metres,
  /// Juno's size), [rubs] times round the loop.
  final double rub;
  final int rubs;
}

/// The hands laid on the figure, by move id (hand_place.dart puts them).
final emotionTouch = <String, List<EmotionTouch>>{
  for (final e in _every)
    if (e.touch.isNotEmpty) e.id: e.touch,
  // (the hands clapped over the face, moves_drama.dart)
  'dramaHideFace': const [
    EmotionTouch('L', Spot.eyes, from: 0.2, by: 0.6),
    EmotionTouch('R', Spot.eyes, from: 0.2, by: 0.6),
  ],
  // (the finger tips at the teeth)
  'dramaNails': const [
    EmotionTouch('L', Spot.eyes, lift: -0.1, from: 0.35, by: 0.8),
    EmotionTouch('R', Spot.eyes, lift: -0.1, from: 0.35, by: 0.8),
  ],
  // (shot on the run: a hand to the chest, moves_running.dart)
  'runShot': [
    EmotionTouch(
      'L',
      Spot.heart,
      across: 0.35,
      from: shotClutch.from,
      by: shotClutch.by,
      until: shotClutch.until,
      gone: shotClutch.gone,
    ),
  ],
  // (the walk with a thumb in the pocket, moves_goofy.dart)
  'walkPocket': const [
    EmotionTouch('R', Spot.pocket, lift: -0.045, across: -0.18, tuck: true),
  ],
  // (moves_walks.dart)
  'walkPockets': const [
    EmotionTouch('L', Spot.pocket, lift: -0.045, across: -0.18, tuck: true),
    EmotionTouch('R', Spot.pocket, lift: -0.045, across: -0.18, tuck: true),
  ],
  'walkCatwalk': const [
    EmotionTouch('L', Spot.hip),
    EmotionTouch('R', Spot.hip),
  ],
};

/// Moves with the hands palm to palm before the chest, as
/// moves_manners.dart's palmHands (time, placed, apart, slid).
final emotionPalms = <String, List<(double, double, double, double)>>{
  for (final e in _every)
    if (e.hands == _Hands.palms)
      e.id: [(0, 1, e.apart, 0), (e.d, 1, e.apart, 0)],
};

/// How far up the palms of [emotionPalms] meet, in parts of the arm's
/// reach (0: before the breastbone).
final emotionPalmsUp = <String, double>{
  for (final e in _every)
    if (e.hands == _Hands.palms && e.palmsUp != 0) e.id: e.palmsUp,
};

/// Moves with the arms folded across the chest.
final emotionFolded = {
  for (final e in _every)
    if (e.hands == _Hands.folded) e.id,
};

/// Moves with the hands folded in front, low (as moves_manners.dart's
/// foldedHands: time, 0 to 1).
final emotionLowHands = <String, List<(double, double)>>{
  for (final e in _every)
    if (e.hands == _Hands.low) e.id: [(0, 1), (e.d, 1)],
};

/// Moves kneeling in seiza with the hands on the thighs (as
/// moves_manners.dart's thighHands: time, 0 to 1).
final emotionLap = <String, List<(double, double)>>{
  for (final e in _every)
    if (e.hands == _Hands.lap) e.id: [(0, 1)],
};

/// The held poses made here (not the older moves a mood uses).
final emotionPoseIds = {for (final e in _every) e.id};

/// Moves kneeling (the hips set on the heels as far as keeps the legs
/// on the floor: hand_place.dart).
final emotionKneel = {
  for (final e in _every)
    if ((e.p['kf'] ?? 0) > 0) e.id,
};

/// Moves with the fore arms resting on the knees (a squat).
final emotionKnees = {
  for (final e in _every)
    if (e.hands == _Hands.knees) e.id,
};

/// Emotion moves with a hand at the head (the arms are not kept from it).
final emotionAtHead = {
  for (final e in _every)
    if (e.touch.any((t) => t.spot.onHead)) e.id,
};

/// Emotion moves whose free arms are given room from the body before
/// the placed hands are put (an arm on the hip, the other hanging).
final emotionSpaced = {
  for (final e in _every)
    if (e.hands == _Hands.free) e.id,
};

String _id(Mood m) => 'emo${m.name[0].toUpperCase()}${m.name.substring(1)}';

/// Every mood's body, in the Mood page's order.
final emotionMoves = <EmotionMove>[
  for (final m in Mood.values)
    EmotionMove(m, _linked[m] ?? _id(m), action: _actions[m]),
];

/// The moods whose body is an older held move.
const _linked = <Mood, String>{
  Mood.thinking: 'think',
  Mood.sadness: 'sad',
  Mood.anger: 'angryFists',
  Mood.cheer: 'cheer',
};

/// The older one-off moves that act a mood out.
const _actions = <Mood, String>{
  Mood.joy: 'joyHop',
  Mood.confusion: 'shrug',
  Mood.shyness: 'shyTwist',
  Mood.grief: 'sadKneel',
  Mood.startled: 'startled',
  Mood.tease: 'taunt',
};

/// The mood a move carries (its face), if it is a mood's body or acts
/// one out.
Mood? moodOfMove(String id) {
  if (_photoMoods[id] case final m?) return m;
  for (final e in emotionMoves) {
    if (e.move == id || e.action == id) return e.mood;
  }
  return null;
}

/// The move that holds mood [m]'s pose.
String emotionMoveOf(Mood m) => _linked[m] ?? _id(m);

/// The emotion moves' ids (the held poses, older ones included), in the
/// Mood page's order.
List<String> get emotionMoveIds => [for (final e in emotionMoves) e.move];

/// The Moves page's emotion groups: (name, move ids).
List<(String, List<String>)> get emotionGroups => [
  for (final (name, moods) in _groups)
    (
      'Emotions: $name',
      [for (final m in moods) emotionMoves.firstWhere((e) => e.mood == m).move],
    ),
];

const _groups = <(String, List<Mood>)>[
  (
    'happy',
    [
      Mood.joy, Mood.contentment, Mood.amusement, Mood.laughter, //
      Mood.love, Mood.adoration, Mood.pride, Mood.relief, Mood.excitement,
      Mood.hope, Mood.triumph, Mood.cheer, Mood.serene, Mood.spirited,
      Mood.catCheer, Mood.joyTears,
    ],
  ),
  (
    'surprise and wonder',
    [
      Mood.surprise, Mood.awe, Mood.wonder, Mood.shock, Mood.shocked, //
      Mood.aghast, Mood.stunned, Mood.startled, Mood.disbelief,
    ],
  ),
  (
    'thinking and doubt',
    [
      Mood.confusion, Mood.curiosity, Mood.thinking, Mood.suspicious, //
    ],
  ),
  (
    'tired',
    [
      Mood.boredom, Mood.sleepiness, Mood.exhaustion, Mood.drained, //
      Mood.haggard, Mood.grubby, Mood.munching,
    ],
  ),
  (
    'shy',
    [
      Mood.shyness, Mood.embarrassment, Mood.guilt, Mood.shame, //
      Mood.nervousLaugh, Mood.nervousSmile,
    ],
  ),
  (
    'sad',
    [
      Mood.nostalgia, Mood.longing, Mood.loneliness, Mood.sadness, //
      Mood.grief, Mood.crying, Mood.bawling,
    ],
  ),
  (
    'fear and pain',
    [
      Mood.worry, Mood.anxiety, Mood.jitters, Mood.fear, Mood.terror, //
      Mood.panic, Mood.hollowDread, Mood.pain, Mood.dizzy, Mood.strain,
      Mood.strainPucker,
    ],
  ),
  (
    'disgust and anger',
    [
      Mood.disgust, Mood.contempt, Mood.annoyance, Mood.frustration, //
      Mood.anger, Mood.rage, Mood.sharkRage, Mood.glower, Mood.menace,
    ],
  ),
  ('will', [Mood.determination, Mood.resolve]),
  (
    'mischief',
    [
      Mood.smug, Mood.smugGlow, Mood.mischief, Mood.sly, Mood.flirtyWink, //
      Mood.tease, Mood.pout, Mood.sulk, Mood.manicGrin,
    ],
  ),
  (
    'deadpan',
    [Mood.deadpan, Mood.flatDeadpan, Mood.unimpressed, Mood.blankStare],
  ),
];

// ------------------------------------------------------------ the poses

enum _Hands { free, touch, palms, folded, low, knees, lap }

/// One mood's held pose. [p]: the pelvis and the feet (moves_body.dart's
/// tracks: px py pz pp pyaw pr, lx ly lz lp lyaw lk, rx ..., kf), [j]: the
/// upper body's joints. The loop: [ps]/[js] come and go once a beat
/// ([beats] a loop), [pw]/[jw] swing either way once a loop; the breath
/// ([breath], once a loop), a bounce on the knees ([bounce] metres,
/// [bounces] a loop) and a tremble ([tremble] degrees).
class _E {
  const _E(
    this.mood,
    this.label,
    this.d, {
    this.p = const {},
    this.j = const {},
    this.ps = const {},
    this.js = const {},
    this.pw = const {},
    this.jw = const {},
    this.beats = 1,
    this.breath = 1,
    this.bounce = 0,
    this.bounces = 2,
    this.tremble = 0,
    this.touch = const [],
    this.hands = _Hands.free,
    this.apart = 0,
    this.palmsUp = 0,
    this.pose,
  });
  final Mood? mood;

  /// A pose that is not a mood's body (moves_photo.dart): its move id.
  final String? pose;
  String get id => pose ?? _id(mood!);
  final String label;
  final double d;
  final Map<String, double> p, ps, pw;
  final Map<String, (double, double, double)> j, js, jw;
  final int beats, bounces;
  final double breath, bounce, tremble, apart, palmsUp;
  final List<EmotionTouch> touch;
  final _Hands hands;
}

const _armsDown = <String, (double, double, double)>{
  'upperArmL': (0, 0, 6),
  'upperArmR': (0, 0, -6),
  'lowerArmL': (-6, 0, 0),
  'lowerArmR': (-6, 0, 0),
};

const _tau = 2 * math.pi;

Move _held(_E e) {
  final d = e.d;
  // (a tremble needs a key every few hundredths of a second)
  final step = e.tremble > 0 ? 0.07 : d / 24;
  var n = (d / step).round();
  if (n.isOdd) n++;
  final times = [for (var i = 0; i <= n; i++) d * i / n];
  double shift(double t) => (1 - math.cos(_tau * e.beats * t / d)) / 2;
  double swing(double t) => math.sin(_tau * t / d);
  double breath(double t) => math.sin(_tau * t / d) * e.breath;
  double bounce(double t) =>
      e.bounce * (1 - math.cos(_tau * e.bounces * t / d)) / 2;
  // (an uneven shiver, the same at both ends of the loop)
  double shiver(int i) =>
      e.tremble * ((i % n).isEven ? 1 : -1) * _wobble[(i % n) % 7];
  final scalars = <String>{
    ...e.p.keys,
    ...e.ps.keys,
    ...e.pw.keys,
    'py',
    if (e.tremble > 0) 'px',
  };
  final s = <String, List<double>>{};
  for (final k in scalars) {
    final out = <double>[];
    for (final (i, t) in times.indexed) {
      var v =
          (e.p[k] ?? 0) + (e.ps[k] ?? 0) * shift(t) + (e.pw[k] ?? 0) * swing(t);
      if (k == 'py') v += 0.002 * breath(t) - bounce(t);
      if (k == 'px') v += 0.0012 * shiver(i);
      out
        ..add(t)
        ..add(v);
    }
    s[k] = out;
  }
  final base = {..._armsDown, ...e.j};
  final names = <String>{...base.keys, ...e.js.keys, ...e.jw.keys};
  names.addAll(['spine', 'chest', 'neck', 'head']);
  final j = <String, List<(double, double, double, double)>>{};
  for (final k in names) {
    final b = base[k] ?? (0.0, 0.0, 0.0);
    final sh = e.js[k] ?? (0.0, 0.0, 0.0);
    final sw = e.jw[k] ?? (0.0, 0.0, 0.0);
    // The breath: the chest rises, the shoulders with it, the head level.
    final (bx, bz) = switch (k) {
      'spine' => (-0.5, 0.0),
      'chest' => (-1.3, 0.0),
      'neck' => (0.9, 0.0),
      'head' => (0.6, 0.0),
      'upperArmL' => (0.0, 0.8),
      'upperArmR' => (0.0, -0.8),
      _ => (0.0, 0.0),
    };
    final tz = switch (k) {
      'chest' => 1.0,
      'head' => -0.7,
      'upperArmL' || 'upperArmR' => 0.6,
      _ => 0.0,
    };
    j[k] = [
      for (final (i, t) in times.indexed)
        if (k.startsWith('fist'))
          (t, b.$1, 0, 0)
        else
          (
            t,
            b.$1 + sh.$1 * shift(t) + sw.$1 * swing(t) + bx * breath(t),
            b.$2 + sh.$2 * shift(t) + sw.$2 * swing(t),
            b.$3 +
                sh.$3 * shift(t) +
                sw.$3 * swing(t) +
                bz * breath(t) +
                tz * shiver(i),
          ),
    ];
  }
  return scoredMove(Move(e.id, e.label, d, const []), BodyScore(s: s, j: j));
}

/// The moods' poses and the photo poses (moves_photo.dart): all that the
/// hands are placed and the feet kept on the floor for.
final _every = <_E>[..._all, ..._photo];

const _wobble = [1.0, 0.7, 0.9, 0.6, 1.0, 0.8, 0.75];

/// Weight on the right foot: the hips over it, the left heel up.
const _onR = <String, double>{'px': -0.028, 'py': -0.008, 'lp': 9, 'lz': 0.02};

/// Weight on the left foot.
const _onL = <String, double>{'px': 0.028, 'py': -0.008, 'rp': 9, 'rz': 0.02};

/// Feet a little apart.
const _wide = <String, double>{'lx': 0.04, 'rx': -0.04};

Map<String, double> _mix(
  Map<String, double> a, [
  Map<String, double> b = const {},
  Map<String, double> c = const {},
]) {
  final out = Map.of(a);
  for (final m in [b, c]) {
    m.forEach((k, v) => out[k] = (out[k] ?? 0) + v);
  }
  return out;
}

final _all = <_E>[
  // ---- happy
  _E(
    Mood.joy,
    'Joy (held, loop: arms up in a V, bouncing on the toes)',
    1.6,
    p: {'lp': 8, 'rp': 8, 'py': 0.008},
    j: {
      'chest': (-8, 0, 0),
      'neck': (-4, 0, 0),
      'head': (-10, 0, -5),
      'upperArmL': (-20, 0, 135),
      'upperArmR': (-20, 0, -135),
      'lowerArmL': (-20, 0, 0),
      'lowerArmR': (-20, 0, 0),
    },
    jw: {
      'head': (0, 0, 8),
      'chest': (0, 0, -3),
      'upperArmL': (0, 0, 8),
      'upperArmR': (0, 0, 8),
    },
    bounce: 0.016,
    bounces: 2,
    breath: 0.5,
  ),
  _E(
    Mood.contentment,
    'Contentment (held, loop: hands loosely in front, on one hip, swaying)',
    4.4,
    p: _mix(_onR, {'px': -0.01}),
    j: {'spine': (0, 0, 3), 'chest': (-3, 0, 2), 'head': (-4, 6, 16)},
    pw: {'px': 0.014},
    jw: {'head': (0, 0, 5), 'chest': (0, 3, 0)},
    hands: _Hands.low,
    breath: 1.3,
  ),
  _E(
    Mood.amusement,
    'Amusement (held, loop: a chuckle behind the hand)',
    2.2,
    p: _mix(_onR, {'pyaw': 8, 'pp': 5}),
    j: {
      'spine': (4, -6, 0),
      'chest': (4, -4, 0),
      'head': (2, 8, -6),
      'upperArmL': (-16, 0, 10),
      'upperArmR': (-40, 0, -14),
      'lowerArmL': (-70, 0, 0),
      'lowerArmR': (-110, 0, 0),
    },
    touch: [EmotionTouch('R', Spot.mouth), EmotionTouch('L', Spot.belly)],
    hands: _Hands.touch,
    tremble: 1.4,
  ),
  _E(
    Mood.laughter,
    'Laughter (held, loop: doubled up, holding the belly)',
    1.4,
    p: _mix(_wide, {'pp': 30, 'pz': -0.045, 'py': -0.05, 'lk': 6, 'rk': 6}),
    j: {
      'spine': (8, 0, 0),
      'chest': (2, 0, 0),
      'neck': (-14, 0, 0),
      'head': (-20, 0, 0),
      'upperArmL': (-20, 0, 12),
      'upperArmR': (-20, 0, -12),
      'lowerArmL': (-80, 0, 0),
      'lowerArmR': (-80, 0, 0),
    },
    js: {'chest': (-5, 0, 0), 'head': (-6, 0, 0)},
    beats: 4,
    tremble: 2.2,
    breath: 0.5,
    touch: [EmotionTouch('L', Spot.belly), EmotionTouch('R', Spot.belly)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.love,
    'Love (held, loop: hands on the heart, swaying)',
    3.6,
    p: {'lp': 5, 'lz': 0.02, 'lk': -8},
    j: {
      'chest': (-2, 0, 0),
      'head': (-4, 4, 12),
      'upperArmL': (-20, 0, 10),
      'upperArmR': (-20, 0, -10),
      'lowerArmL': (-100, 0, 0),
      'lowerArmR': (-100, 0, 0),
    },
    pw: {'px': 0.018},
    jw: {'head': (0, 0, 6), 'chest': (0, 0, -3)},
    touch: [
      EmotionTouch('R', Spot.heart, across: 0.45),
      EmotionTouch('L', Spot.heart, across: 0.15, out: 0.028, lift: -0.01),
    ],
    hands: _Hands.touch,
  ),
  _E(
    Mood.adoration,
    'Adoration (held, loop: hands on the cheeks, leaning in on the toes)',
    2.4,
    p: {
      'lp': 22,
      'rp': 22,
      'py': 0.03,
      'pp': 14,
      'pz': -0.02,
      'lk': -12,
      'rk': -12,
      'lyaw': -8,
      'ryaw': -8,
    },
    j: {
      'spine': (4, 0, 0),
      'chest': (-2, 0, 0),
      'neck': (-6, 0, 0),
      'head': (-12, 0, 14),
      'upperArmL': (-30, 0, 24),
      'upperArmR': (-30, 0, -24),
      'lowerArmL': (-120, 0, 0),
      'lowerArmR': (-120, 0, 0),
    },
    jw: {'head': (0, 0, -24), 'chest': (0, 0, 8), 'spine': (0, 0, 5)},
    touch: [EmotionTouch('L', Spot.cheek), EmotionTouch('R', Spot.cheek)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.pride,
    'Pride (held, loop: hands on the hips, chest out)',
    3.6,
    p: _mix(_wide, {'lx': 0.03, 'rx': -0.03, 'lyaw': 10, 'ryaw': 10}),
    j: {
      'spine': (-3, 0, 0),
      'chest': (-8, 0, 0),
      'neck': (-4, 0, 0),
      'head': (-10, 0, 0),
      'upperArmL': (10, 0, 40),
      'upperArmR': (10, 0, -40),
      'lowerArmL': (-80, 0, 0),
      'lowerArmR': (-80, 0, 0),
    },
    jw: {'head': (0, 6, 0)},
    touch: [EmotionTouch('L', Spot.hip), EmotionTouch('R', Spot.hip)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.relief,
    'Relief (held, loop: a hand to the chest, sagging on a long breath out)',
    3.6,
    p: {'py': -0.015, 'pp': 4},
    j: {
      'spine': (4, 0, 0),
      'chest': (2, 0, 0),
      'neck': (2, 0, 0),
      'head': (-10, 0, 4),
      'upperArmL': (4, 0, 3),
      'upperArmR': (-20, 0, -10),
      'lowerArmL': (-3, 0, 0),
      'lowerArmR': (-100, 0, 0),
    },
    js: {
      'spine': (10, 0, 0),
      'chest': (8, 0, 0),
      'neck': (6, 0, 0),
      'head': (22, 0, 0),
      'upperArmL': (-6, 0, -2),
    },
    ps: {'py': -0.02, 'pp': 6},
    breath: 0.6,
    touch: [EmotionTouch('R', Spot.heart, across: 0.4)],
  ),
  _E(
    Mood.excitement,
    'Excitement (held, loop: fists up, bouncing on the toes)',
    1.0,
    p: {'lp': 10, 'rp': 10, 'py': 0.01, 'lk': -6, 'rk': -6},
    j: {
      'chest': (-4, 0, 0),
      'head': (-6, 0, 0),
      'upperArmL': (-28, -30, 16),
      'upperArmR': (-28, 30, -16),
      'lowerArmL': (-128, 0, 0),
      'lowerArmR': (-128, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    js: {'upperArmL': (-6, 0, 0), 'upperArmR': (-6, 0, 0)},
    beats: 2,
    bounce: 0.022,
    bounces: 2,
    breath: 0.4,
  ),
  _E(
    Mood.hope,
    'Hope (held, loop: hands clasped under the chin, looking up)',
    3.6,
    p: {'pp': -3, 'lp': 6, 'rp': 6, 'py': 0.005},
    j: {
      'chest': (-8, 0, 0),
      'neck': (-10, 0, 0),
      'head': (-24, 0, 4),
      'upperArmL': (-20, 0, 10),
      'upperArmR': (-20, 0, -10),
      'lowerArmL': (-120, 0, 0),
      'lowerArmR': (-120, 0, 0),
    },
    jw: {'head': (0, 0, 4)},
    hands: _Hands.palms,
    palmsUp: 0.17,
  ),
  _E(
    Mood.triumph,
    'Triumph (held, loop: a fist in the air, a hand on the hip)',
    2.4,
    p: _mix(_wide, {'lx': 0.02, 'rx': -0.02, 'pr': 0}),
    j: {
      'spine': (-3, 0, 0),
      'chest': (-8, 0, -4),
      'neck': (-4, 0, 0),
      'head': (-12, -6, 0),
      'upperArmL': (10, 0, 40),
      'lowerArmL': (-80, 0, 0),
      'upperArmR': (-14, 0, -160),
      'lowerArmR': (-12, 0, 0),
      'fistR': (1, 0, 0),
    },
    js: {'upperArmR': (-4, 0, 8), 'lowerArmR': (-14, 0, 0)},
    beats: 2,
    touch: [EmotionTouch('L', Spot.hip)],
  ),
  // ---- surprise and wonder
  _E(
    Mood.surprise,
    'Surprise (held, loop: leaning back, open hands up)',
    2.0,
    p: {'pz': -0.02, 'pp': -5, 'rz': -0.08, 'rp': -4},
    j: {
      'spine': (-4, 0, 0),
      'chest': (-6, 0, 0),
      'neck': (-4, 0, 0),
      'head': (-6, 0, 0),
      'upperArmL': (-30, 20, 40),
      'upperArmR': (-30, -20, -40),
      'lowerArmL': (-95, 0, 0),
      'lowerArmR': (-95, 0, 0),
    },
    tremble: 0.4,
  ),
  _E(
    Mood.awe,
    'Awe (held, loop: gazing up, arms loose)',
    4.6,
    p: {'pz': -0.012, 'pp': -3},
    j: {
      'chest': (-6, 0, 0),
      'neck': (-14, 0, 0),
      'head': (-24, 0, 0),
      'upperArmL': (-12, 0, 14),
      'upperArmR': (-12, 0, -14),
      'lowerArmL': (-16, 0, 0),
      'lowerArmR': (-16, 0, 0),
    },
    jw: {'head': (0, 10, 0), 'neck': (0, 6, 0)},
  ),
  _E(
    Mood.shock,
    'Shock (held, loop: hands on the cheeks, knees giving)',
    1.8,
    p: _mix(_wide, {'py': -0.03, 'pp': -4, 'pz': -0.015, 'lk': -6, 'rk': -6}),
    j: {
      'spine': (-3, 0, 0),
      'chest': (-4, 0, 0),
      'head': (-4, 0, 0),
      'upperArmL': (-25, 0, 18),
      'upperArmR': (-25, 0, -18),
      'lowerArmL': (-125, 0, 0),
      'lowerArmR': (-125, 0, 0),
    },
    tremble: 0.9,
    touch: [EmotionTouch('L', Spot.cheek), EmotionTouch('R', Spot.cheek)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.disbelief,
    'Disbelief (held, loop: palms up, slowly shaking the head)',
    2.8,
    p: {'pz': -0.012, 'pp': -3, 'lz': 0.04},
    j: {
      'chest': (-3, 0, 0),
      'head': (-4, 0, 0),
      'upperArmL': (-18, 30, 20),
      'upperArmR': (-18, -30, -20),
      'lowerArmL': (-80, 70, 0),
      'lowerArmR': (-80, -70, 0),
    },
    jw: {'head': (0, 14, 0), 'neck': (0, 6, 0)},
  ),
  _E(
    Mood.confusion,
    'Confusion (held, loop: head on one side, scratching it)',
    2.6,
    p: _onL,
    j: {
      'chest': (0, 0, 4),
      'head': (0, -6, 16),
      'upperArmL': (2, 0, 6),
      'upperArmR': (-40, 0, -70),
      'lowerArmR': (-120, 0, 0),
    },
    touch: [EmotionTouch('R', Spot.backHead, rub: 0.012, rubs: 3)],
  ),
  _E(
    Mood.curiosity,
    'Curiosity (held, loop: leaning in, head on one side, a hand at the chin)',
    3.2,
    p: {'pp': 26, 'pz': -0.05, 'py': -0.012, 'rz': -0.06},
    j: {
      'spine': (4, 0, 0),
      'neck': (-6, 0, 0),
      'head': (-12, 0, 20),
      'upperArmL': (32, 0, 12),
      'lowerArmL': (-40, 0, 0),
      'upperArmR': (-30, 0, -10),
      'lowerArmR': (-130, 0, 0),
    },
    jw: {'head': (0, 6, -8)},
    touch: [EmotionTouch('R', Spot.chin)],
  ),
  // ---- tired
  _E(
    Mood.boredom,
    'Boredom (held, loop: hands behind the head, on one leg, sighing)',
    4.4,
    p: _mix(_onR, {'pp': -4, 'pz': 0.01}),
    j: {
      'spine': (-2, 0, 2),
      'chest': (-4, 0, 0),
      'neck': (-4, 0, 0),
      'head': (-12, 6, 10),
      'upperArmL': (-60, 0, 100),
      'upperArmR': (-60, 0, -100),
      'lowerArmL': (-130, 0, 0),
      'lowerArmR': (-130, 0, 0),
    },
    jw: {'head': (0, 6, -4)},
    breath: 1.8,
    touch: [EmotionTouch('L', Spot.backHead), EmotionTouch('R', Spot.backHead)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.sleepiness,
    'Sleepiness (held, loop: rubbing an eye, nodding off)',
    3.6,
    p: _mix(_onL, {'py': -0.006}),
    j: {
      'spine': (6, 0, 0),
      'chest': (4, 0, 0),
      'neck': (8, 0, 0),
      'head': (10, 0, -8),
      'upperArmL': (6, 0, 4),
      'lowerArmL': (-4, 0, 0),
      'upperArmR': (-30, 0, -10),
      'lowerArmR': (-130, 0, 0),
    },
    js: {'head': (8, 0, 0), 'neck': (4, 0, 0)},
    jw: {'chest': (0, 0, 2)},
    touch: [EmotionTouch('R', Spot.eyes, rub: 0.01, rubs: 3)],
  ),
  _E(
    Mood.exhaustion,
    'Exhaustion (held, loop: bent over, hands on the knees, panting)',
    1.3,
    p: _mix(_wide, {'pp': 34, 'pz': -0.06, 'py': -0.07, 'lk': 6, 'rk': 6}),
    j: {
      'spine': (8, 0, 0),
      'chest': (4, 0, 0),
      'neck': (-16, 0, 0),
      'head': (-14, 0, 0),
      'upperArmL': (-30, 0, 10),
      'upperArmR': (-30, 0, -10),
      'lowerArmL': (-10, 0, 0),
      'lowerArmR': (-10, 0, 0),
    },
    breath: 2.4,
    touch: [EmotionTouch('L', Spot.knee), EmotionTouch('R', Spot.knee)],
    hands: _Hands.touch,
  ),
  // ---- more happy
  _E(
    Mood.serene,
    'Serene (held, loop: upright, arms open, palms forward, slow breath)',
    5.0,
    j: {
      'chest': (-4, 0, 0),
      'head': (-6, 0, 0),
      'upperArmL': (-6, 0, 20),
      'upperArmR': (-6, 0, -20),
      'lowerArmL': (-18, 60, 0),
      'lowerArmR': (-18, -60, 0),
    },
    breath: 1.4,
  ),
  _E(
    Mood.spirited,
    'Spirited (held, loop: wide fighting stance, fists up, bouncing)',
    1.2,
    p: {'lx': 0.08, 'rx': -0.08, 'lz': 0.05, 'rz': -0.05, 'py': -0.05, 'pp': 8},
    j: {
      'chest': (-2, -10, 0),
      'head': (-6, 8, 0),
      'upperArmL': (-55, 0, 22),
      'upperArmR': (-40, 0, -22),
      'lowerArmL': (-95, 0, 0),
      'lowerArmR': (-110, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    bounce: 0.016,
    bounces: 2,
  ),
  _E(
    Mood.catCheer,
    'Cat cheer (held, loop: one paw up by the head beckoning, one at the chest)',
    1.4,
    p: _mix(_onL, {'lk': -8}),
    j: {
      'chest': (-4, 0, 4),
      'head': (-4, 0, 16),
      'upperArmR': (-30, 0, -95),
      'lowerArmR': (-115, 0, 0),
      'handR': (50, 0, 0),
      'upperArmL': (-34, -24, 16),
      'lowerArmL': (-125, 0, 0),
      'handL': (50, 0, 0),
    },
    js: {'handR': (30, 0, 0), 'lowerArmR': (-10, 0, 0)},
    beats: 2,
    jw: {'head': (0, 0, -6)},
  ),
  _E(
    Mood.joyTears,
    'Tears of joy (held, loop: wiping an eye, a hand on the heart)',
    3.0,
    j: {
      'spine': (3, 0, 0),
      'head': (2, 0, -8),
      'upperArmR': (-30, 0, -10),
      'lowerArmR': (-130, 0, 0),
      'upperArmL': (-20, 0, 10),
      'lowerArmL': (-100, 0, 0),
    },
    js: {'chest': (2, 0, 0)},
    beats: 3,
    touch: [
      EmotionTouch('R', Spot.eyes, rub: 0.008, rubs: 3),
      EmotionTouch('L', Spot.heart),
    ],
    hands: _Hands.touch,
  ),
  // ---- more surprise
  _E(
    Mood.wonder,
    'Wonder (held, loop: reaching up, on the toes, looking up)',
    3.6,
    p: {'pp': -2, 'lp': 12, 'rp': 12, 'py': 0.012},
    j: {
      'chest': (-8, 0, 0),
      'neck': (-8, 0, 0),
      'head': (-20, 0, 0),
      'upperArmR': (-150, 0, -14),
      'lowerArmR': (-14, 0, 0),
      'upperArmL': (-30, 0, 12),
      'lowerArmL': (-90, 0, 0),
    },
    js: {'upperArmR': (-6, 0, 0)},
    jw: {'head': (0, 6, 0)},
  ),
  _E(
    Mood.shocked,
    'Shocked (held, loop: clutching the heart, staggering back)',
    2.0,
    p: {'pz': -0.03, 'pp': -10, 'rz': -0.12, 'rp': -6, 'lp': 8, 'py': -0.02},
    j: {
      'spine': (-6, 0, 0),
      'chest': (-8, 0, 0),
      'head': (-8, -6, 0),
      'upperArmR': (-20, 0, -10),
      'lowerArmR': (-110, 0, 0),
      'upperArmL': (-6, 0, 55),
      'lowerArmL': (-20, 0, 0),
    },
    tremble: 0.6,
    touch: [EmotionTouch('R', Spot.heart, across: 0.4)],
  ),
  _E(
    Mood.aghast,
    'Aghast (held, loop: both hands over the mouth, leaning back)',
    2.0,
    p: {'pz': -0.02, 'pp': -6, 'rz': -0.07, 'rp': -4},
    j: {
      'spine': (-3, 0, 0),
      'chest': (-4, 0, 0),
      'head': (-2, 0, 0),
      'upperArmL': (-25, 0, 14),
      'upperArmR': (-25, 0, -14),
      'lowerArmL': (-130, 0, 0),
      'lowerArmR': (-130, 0, 0),
    },
    tremble: 0.6,
    touch: [
      EmotionTouch('R', Spot.mouth),
      EmotionTouch('L', Spot.mouth, out: 0.026, lift: -0.012),
    ],
    hands: _Hands.touch,
  ),
  _E(
    Mood.stunned,
    'Stunned (held, loop: arms hanging, swaying, dazed)',
    3.2,
    p: {'py': -0.01},
    j: {
      'spine': (2, 0, 0),
      'neck': (6, 0, 0),
      'head': (-4, 0, 0),
      'upperArmL': (-4, 0, 14),
      'upperArmR': (-4, 0, -14),
      'lowerArmL': (-4, 0, 0),
      'lowerArmR': (-4, 0, 0),
    },
    pw: {'px': 0.015},
    jw: {'head': (0, 0, 8), 'chest': (0, 0, -3)},
    breath: 0.5,
  ),
  _E(
    Mood.startled,
    'Startled (held, loop: jumped back, arms flung up and out)',
    1.8,
    p: {'pz': -0.03, 'pp': -8, 'rz': -0.1, 'lp': 10, 'py': -0.02},
    j: {
      'spine': (-10, 0, 0),
      'chest': (-6, 0, 0),
      'head': (-6, 0, 0),
      'upperArmL': (-24, 0, 105),
      'upperArmR': (-24, 0, -105),
      'lowerArmL': (0, 0, 40),
      'lowerArmR': (0, 0, -40),
    },
    tremble: 0.8,
  ),
  // ---- doubt
  _E(
    Mood.suspicious,
    'Suspicious (held, loop: hands on the hips, leaning in to peer)',
    3.0,
    p: {'pp': 12, 'pz': -0.025, 'pyaw': 10},
    j: {
      'spine': (2, 0, 6),
      'chest': (0, -6, 4),
      'neck': (-4, 0, 0),
      'head': (-6, -10, 8),
      'upperArmL': (10, 0, 40),
      'upperArmR': (10, 0, -40),
      'lowerArmL': (-80, 0, 0),
      'lowerArmR': (-80, 0, 0),
    },
    jw: {'head': (0, 10, 0)},
    touch: [EmotionTouch('L', Spot.hip), EmotionTouch('R', Spot.hip)],
    hands: _Hands.touch,
  ),
  // ---- more tired
  _E(
    Mood.drained,
    'Drained (held, loop: knees giving, arms dangling, head hanging)',
    3.6,
    p: {'py': -0.035, 'pp': 6, 'lk': 4, 'rk': 4},
    j: {
      'spine': (12, 0, 0),
      'chest': (10, 0, 0),
      'neck': (12, 0, 0),
      'head': (18, 0, 0),
      'upperArmL': (-8, 0, 5),
      'upperArmR': (-8, 0, -5),
      'lowerArmL': (-4, 0, 0),
      'lowerArmR': (-4, 0, 0),
    },
    pw: {'px': 0.012},
    jw: {'head': (0, 0, 6), 'chest': (0, 0, -3)},
    breath: 1.4,
  ),
  _E(
    Mood.haggard,
    'Haggard (held, loop: bent with an aching back, a hand on the hip)',
    3.4,
    p: _mix(_onL, {'py': -0.03, 'pp': 18, 'pz': -0.02}),
    j: {
      'spine': (10, 0, 0),
      'chest': (6, 0, 0),
      'neck': (-4, 0, 0),
      'head': (2, 0, -6),
      'upperArmR': (20, 0, -40),
      'lowerArmR': (-80, 0, 0),
      'upperArmL': (-12, 0, 6),
      'lowerArmL': (-8, 0, 0),
    },
    breath: 1.6,
    touch: [EmotionTouch('R', Spot.hip)],
  ),
  _E(
    Mood.grubby,
    'Grubby (held, loop: slouching, scratching the belly)',
    2.4,
    p: _mix(_onR, {'pp': -3}),
    j: {
      'spine': (4, 0, 2),
      'chest': (-2, 0, 0),
      'head': (0, 4, 10),
      'upperArmR': (-10, 0, -14),
      'lowerArmR': (-90, 0, 0),
      'upperArmL': (4, 0, 6),
      'lowerArmL': (-4, 0, 0),
    },
    touch: [EmotionTouch('R', Spot.belly, rub: 0.018, rubs: 4)],
  ),
  _E(
    Mood.munching,
    'Munching (held, loop: a hand to the mouth, chewing)',
    1.6,
    j: {
      'head': (4, 0, 0),
      'upperArmR': (-30, 0, -10),
      'lowerArmR': (-125, 0, 0),
      'upperArmL': (-30, -20, 10),
      'lowerArmL': (-95, 0, 0),
    },
    js: {'head': (4, 0, 0), 'neck': (2, 0, 0)},
    beats: 4,
    touch: [EmotionTouch('R', Spot.mouth, out: 0.02)],
  ),
  // ---- shy
  _E(
    Mood.shyness,
    'Shy (held, loop: knees in, hands folded, head down and away)',
    3.0,
    p: {'lyaw': -14, 'ryaw': -14, 'lk': -10, 'rk': -10, 'py': -0.01},
    j: {'spine': (4, 0, 0), 'neck': (6, 0, 0), 'head': (12, -14, 6)},
    jw: {'chest': (0, 6, 0), 'spine': (0, 4, 0)},
    hands: _Hands.low,
  ),
  _E(
    Mood.embarrassment,
    'Embarrassed (held, loop: scratching a cheek, looking away)',
    2.6,
    p: {'lyaw': -10, 'ryaw': -10, 'lk': -8, 'rk': -8, 'py': -0.008},
    j: {
      'spine': (4, 0, 0),
      'head': (10, 16, -6),
      'upperArmR': (-30, 0, -14),
      'lowerArmR': (-130, 0, 0),
      'upperArmL': (2, 0, 4),
      'lowerArmL': (-6, 0, 0),
    },
    touch: [EmotionTouch('R', Spot.cheek, rub: 0.008, rubs: 3)],
  ),
  _E(
    Mood.guilt,
    'Guilt (held, loop: rubbing the back of the neck, head down)',
    3.2,
    p: _mix(_onL, {'pz': -0.01}),
    j: {
      'spine': (6, 0, 0),
      'neck': (8, 0, 0),
      'head': (14, -12, 0),
      'upperArmR': (-50, 0, -60),
      'lowerArmR': (-130, 0, 0),
      'upperArmL': (2, 0, 4),
      'lowerArmL': (-6, 0, 0),
    },
    touch: [EmotionTouch('R', Spot.nape, rub: 0.01, rubs: 2)],
  ),
  _E(
    Mood.shame,
    'Shame (held, loop: hunched, the face in the hands)',
    3.0,
    p: {'py': -0.02, 'pp': 6, 'lk': -6, 'rk': -6},
    j: {
      'spine': (10, 0, 0),
      'chest': (8, 0, 0),
      'neck': (10, 0, 0),
      'head': (16, 0, 0),
      'upperArmL': (-25, 0, 12),
      'upperArmR': (-25, 0, -12),
      'lowerArmL': (-130, 0, 0),
      'lowerArmR': (-130, 0, 0),
    },
    breath: 1.4,
    touch: [EmotionTouch('L', Spot.eyes), EmotionTouch('R', Spot.eyes)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.nervousLaugh,
    'Nervous laugh (held, loop: a hand behind the head, leaning back)',
    1.8,
    p: _mix(_onL, {'pp': -4}),
    j: {
      'chest': (-4, 0, 0),
      'head': (-4, 6, 10),
      'upperArmR': (-50, 0, -90),
      'lowerArmR': (-130, 0, 0),
      'upperArmL': (-20, 0, 10),
      'lowerArmL': (-60, 0, 0),
    },
    tremble: 0.6,
    touch: [EmotionTouch('R', Spot.backHead, rub: 0.01, rubs: 3)],
  ),
  _E(
    Mood.nervousSmile,
    'Nervous smile (held, loop: hands behind, shoulders up, knees in, rocking)',
    2.0,
    p: {'lyaw': -8, 'ryaw': -8, 'lk': -8, 'rk': -8},
    j: {
      'chest': (2, 0, 0),
      'neck': (6, 0, 0),
      'head': (0, 0, 12),
      'upperArmL': (24, 0, 8),
      'upperArmR': (24, 0, -8),
      'lowerArmL': (-34, 0, 0),
      'lowerArmR': (-34, 0, 0),
    },
    pw: {'px': 0.016},
    jw: {'head': (0, 0, -8)},
    tremble: 0.4,
  ),
  // ---- sad
  _E(
    Mood.nostalgia,
    'Nostalgia (held, loop: a hand on the heart, gazing away)',
    4.4,
    p: {'lp': 6, 'lz': 0.02},
    j: {
      'chest': (-2, 0, 0),
      'neck': (-4, 8, 0),
      'head': (-8, 14, 8),
      'upperArmR': (-20, 0, -10),
      'lowerArmR': (-100, 0, 0),
    },
    jw: {'head': (0, 4, 3)},
    breath: 1.3,
    touch: [EmotionTouch('R', Spot.heart, across: 0.4)],
  ),
  _E(
    Mood.longing,
    'Longing (held, loop: reaching out, a hand on the heart)',
    3.6,
    p: {'pp': 10, 'pz': 0.015, 'rz': -0.1, 'rp': 12},
    j: {
      'chest': (-2, 0, 0),
      'head': (-8, 0, 6),
      'upperArmR': (-86, 0, -28),
      'lowerArmR': (-12, 0, 0),
      'upperArmL': (-20, 0, 10),
      'lowerArmL': (-100, 0, 0),
    },
    js: {'upperArmR': (-6, 0, 0), 'lowerArmR': (8, 0, 0)},
    touch: [EmotionTouch('L', Spot.heart)],
  ),
  _E(
    Mood.loneliness,
    'Loneliness (held, loop: kneeling alone, hands in the lap, head bowed away)',
    4.4,
    p: {
      'pz': 0.285,
      'py': -0.5,
      'kf': 1,
      'pp': 0,
      'lp': 165,
      'rp': 165,
      'ly': 0.135,
      'ry': 0.135,
      'lz': -0.21,
      'rz': -0.21,
      'lk': 7,
      'rk': 7,
    },
    j: {
      'spine': (3, 0, 0),
      'chest': (2, 0, 0),
      'neck': (14, 8, 0),
      'head': (20, 14, 4),
      'upperArmL': (-22, 0, 5),
      'upperArmR': (-22, 0, -5),
      'lowerArmL': (-42, 0, 0),
      'lowerArmR': (-42, 0, 0),
    },
    jw: {'head': (0, 4, 0)},
    breath: 1.3,
    hands: _Hands.lap,
  ),
  _E(
    Mood.grief,
    'Grief (held, loop: on the knees, the face in the hands)',
    3.6,
    p: {
      'pz': 0.285,
      'py': -0.5,
      'kf': 1,
      'pp': 22,
      'lp': 165,
      'rp': 165,
      'ly': 0.135,
      'ry': 0.135,
      'lz': -0.21,
      'rz': -0.21,
      'lk': 7,
      'rk': 7,
    },
    j: {
      'spine': (10, 0, 0),
      'chest': (8, 0, 0),
      'neck': (8, 0, 0),
      'head': (14, 0, 0),
      'upperArmL': (-25, 0, 12),
      'upperArmR': (-25, 0, -12),
      'lowerArmL': (-130, 0, 0),
      'lowerArmR': (-130, 0, 0),
    },
    js: {'chest': (3, 0, 0)},
    beats: 3,
    breath: 1.4,
    touch: [EmotionTouch('L', Spot.eyes), EmotionTouch('R', Spot.eyes)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.crying,
    'Crying (held, loop: hunched, rubbing the eyes, sobbing)',
    2.4,
    p: {'py': -0.015, 'pp': 4, 'lk': -6, 'rk': -6},
    j: {
      'spine': (8, 0, 0),
      'chest': (6, 0, 0),
      'neck': (6, 0, 0),
      'head': (10, 0, 0),
      'upperArmL': (-25, 0, 12),
      'upperArmR': (-25, 0, -12),
      'lowerArmL': (-130, 0, 0),
      'lowerArmR': (-130, 0, 0),
    },
    js: {'chest': (-3, 0, 0), 'head': (-3, 0, 0)},
    beats: 4,
    touch: [
      EmotionTouch('L', Spot.eyes, rub: 0.008, rubs: 2),
      EmotionTouch('R', Spot.eyes, rub: 0.008, rubs: 3),
    ],
    hands: _Hands.touch,
  ),
  _E(
    Mood.bawling,
    'Bawling (held, loop: head back wailing, fists down)',
    1.6,
    p: _wide,
    j: {
      'chest': (-6, 0, 0),
      'neck': (-10, 0, 0),
      'head': (-22, 0, 0),
      'upperArmL': (4, 0, 14),
      'upperArmR': (4, 0, -14),
      'lowerArmL': (-10, 0, 0),
      'lowerArmR': (-10, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    js: {'head': (-6, 0, 0), 'chest': (-3, 0, 0)},
    beats: 2,
    tremble: 1.0,
  ),
  // ---- fear and pain
  _E(
    Mood.worry,
    'Worry (held, loop: a hand to the mouth, shifting, glancing)',
    3.2,
    j: {
      'spine': (4, 0, 0),
      'head': (6, 0, 0),
      'upperArmR': (-30, 0, -10),
      'lowerArmR': (-130, 0, 0),
      'upperArmL': (-10, 0, 10),
      'lowerArmL': (-90, 0, 0),
    },
    pw: {'px': 0.02},
    jw: {'head': (0, 14, 0)},
    touch: [
      EmotionTouch('R', Spot.mouth, out: 0.01),
      EmotionTouch('L', Spot.belly),
    ],
    hands: _Hands.touch,
  ),
  _E(
    Mood.anxiety,
    'Anxiety (held, loop: wringing hands, foot to foot, looking round)',
    1.6,
    p: {'lk': -6, 'rk': -6},
    j: {
      'spine': (4, 0, 0),
      'neck': (4, 0, 0),
      'head': (4, 0, 0),
      'upperArmL': (-20, 0, 6),
      'upperArmR': (-20, 0, -6),
      'lowerArmL': (-90, 0, 0),
      'lowerArmR': (-90, 0, 0),
    },
    pw: {'px': 0.025},
    jw: {'head': (0, 20, 0), 'chest': (0, -4, 0)},
    hands: _Hands.palms,
    apart: 0.12,
  ),
  _E(
    Mood.jitters,
    'Jitters (held, loop: fists under the chin, knees in, trembling)',
    1.4,
    p: {'py': -0.015, 'lyaw': -12, 'ryaw': -12, 'lk': -10, 'rk': -10},
    j: {
      'spine': (6, 0, 0),
      'chest': (4, 0, 0),
      'head': (4, 0, 0),
      'upperArmL': (-18, -25, 8),
      'upperArmR': (-18, 25, -8),
      'lowerArmL': (-138, 0, 0),
      'lowerArmR': (-138, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    tremble: 2.0,
  ),
  _E(
    Mood.fear,
    'Fear (held, loop: crouched, turned away, hands up to fend off)',
    2.0,
    p: {
      'py': -0.07,
      'pz': -0.03,
      'pp': 2,
      'pyaw': -14,
      'rz': -0.1,
      'rp': -4,
      'lk': 6,
      'rk': 6,
    },
    j: {
      'spine': (2, -8, 0),
      'chest': (2, -8, 0),
      'neck': (4, -10, 0),
      'head': (6, -18, 0),
      'upperArmL': (-60, 0, 10),
      'upperArmR': (-55, 0, -18),
      'lowerArmL': (-65, 0, 0),
      'lowerArmR': (-75, 0, 0),
      'handL': (-40, 0, 0),
      'handR': (-40, 0, 0),
    },
    tremble: 1.0,
  ),
  _E(
    Mood.terror,
    'Terror (held, loop: cowering, hands over the head)',
    1.6,
    p: _mix(_wide, {'py': -0.2, 'pp': 26, 'pz': -0.06, 'lk': 10, 'rk': 10}),
    j: {
      'spine': (10, 0, 0),
      'chest': (8, 0, 0),
      'neck': (10, 0, 0),
      'head': (16, 0, 0),
      'upperArmL': (-80, 0, 50),
      'upperArmR': (-80, 0, -50),
      'lowerArmL': (-120, 0, 0),
      'lowerArmR': (-120, 0, 0),
    },
    tremble: 1.6,
    touch: [EmotionTouch('L', Spot.backHead), EmotionTouch('R', Spot.backHead)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.panic,
    'Panic (held, loop: hands to the head, looking everywhere)',
    1.2,
    p: _mix(_wide, {'py': -0.03}),
    j: {
      'chest': (-2, 0, 0),
      'upperArmL': (-40, 0, 50),
      'upperArmR': (-40, 0, -50),
      'lowerArmL': (-125, 0, 0),
      'lowerArmR': (-125, 0, 0),
    },
    jw: {'head': (0, 16, 0), 'chest': (0, -10, 0)},
    tremble: 0.8,
    touch: [EmotionTouch('L', Spot.temple), EmotionTouch('R', Spot.temple)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.hollowDread,
    'Hollow dread (held, loop: arms wrapped tight, hunched, trembling)',
    3.6,
    p: {'py': -0.02, 'lyaw': -8, 'ryaw': -8, 'lk': -6, 'rk': -6},
    j: {
      'spine': (4, 0, 0),
      'chest': (4, 0, 0),
      'neck': (8, 0, 0),
      'head': (-2, 0, 0),
    },
    breath: 0.5,
    tremble: 0.6,
    hands: _Hands.folded,
  ),
  _E(
    Mood.pain,
    'Pain (held, loop: doubled over, holding the belly)',
    2.0,
    p: {'py': -0.04, 'pp': 20, 'pz': -0.03, 'lk': -6, 'rk': -6},
    j: {
      'spine': (8, 0, 0),
      'chest': (6, 0, 0),
      'neck': (2, 0, 0),
      'head': (4, 0, 0),
      'upperArmL': (-20, 0, 12),
      'upperArmR': (-20, 0, -12),
      'lowerArmL': (-80, 0, 0),
      'lowerArmR': (-80, 0, 0),
    },
    breath: 1.6,
    tremble: 0.6,
    touch: [
      EmotionTouch('L', Spot.belly, lift: 0.02),
      EmotionTouch('R', Spot.belly, lift: -0.03, across: 0.3),
    ],
    hands: _Hands.touch,
  ),
  _E(
    Mood.dizzy,
    'Dizzy (held, loop: a hand on the brow, an arm out, wobbling)',
    2.4,
    p: _wide,
    j: {
      'upperArmL': (-30, 0, 30),
      'lowerArmL': (-120, 0, 0),
      'upperArmR': (-10, 0, -55),
      'lowerArmR': (-20, 0, 0),
    },
    pw: {'px': 0.025},
    jw: {'chest': (0, 0, 6), 'head': (0, 0, -12), 'spine': (0, 0, 3)},
    touch: [EmotionTouch('L', Spot.forehead)],
  ),
  _E(
    Mood.strain,
    'Strain (held, loop: a wide braced squat, fists pulling, shaking)',
    1.6,
    p: {'lx': 0.07, 'rx': -0.07, 'lyaw': 14, 'ryaw': 14, 'py': -0.09},
    j: {
      'spine': (6, 0, 0),
      'chest': (4, 0, 0),
      'head': (6, 0, 0),
      'upperArmL': (12, 0, 22),
      'upperArmR': (12, 0, -22),
      'lowerArmL': (-100, 0, 0),
      'lowerArmR': (-100, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    breath: 1.6,
    tremble: 1.4,
  ),
  _E(
    Mood.strainPucker,
    'Holding it in (held, loop: knees together, hands pressed down)',
    1.6,
    p: {'py': -0.03, 'pp': 8, 'lyaw': -10, 'ryaw': -10, 'lk': -12, 'rk': -12},
    j: {'spine': (6, 0, 0), 'chest': (4, 0, 0), 'head': (2, 0, 0)},
    hands: _Hands.low,
    tremble: 1.2,
  ),
  // ---- disgust and anger
  _E(
    Mood.disgust,
    'Disgust (held, loop: turning away, a hand over the mouth, one pushing off)',
    2.6,
    p: {'pp': -8, 'pyaw': -14, 'pz': -0.02, 'rz': -0.08},
    j: {
      'chest': (-4, -10, 0),
      'neck': (0, -10, 0),
      'head': (-2, -18, 10),
      'upperArmL': (-20, 0, 12),
      'lowerArmL': (-130, 0, 0),
      'upperArmR': (-75, 0, -8),
      'lowerArmR': (-12, 0, 0),
      'handR': (-60, 0, 0),
    },
    touch: [EmotionTouch('L', Spot.mouth)],
  ),
  _E(
    Mood.contempt,
    'Contempt (held, loop: arms folded, chin up, looking down the nose)',
    3.6,
    p: _mix(_onL, {'pp': -4}),
    j: {'chest': (-4, 0, 0), 'neck': (-4, 0, 0), 'head': (-12, 14, -4)},
    jw: {'head': (0, 4, 0)},
    hands: _Hands.folded,
  ),
  _E(
    Mood.annoyance,
    'Annoyance (held, loop: hands on the hips, a foot tapping)',
    1.6,
    p: {'lx': 0.02, 'rx': -0.02, 'rz': 0.03},
    j: {
      'head': (2, 0, 8),
      'upperArmL': (10, 0, 40),
      'upperArmR': (10, 0, -40),
      'lowerArmL': (-80, 0, 0),
      'lowerArmR': (-80, 0, 0),
    },
    ps: {'rp': -14},
    beats: 4,
    touch: [EmotionTouch('L', Spot.hip), EmotionTouch('R', Spot.hip)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.frustration,
    'Frustration (held, loop: a hand gripping the brow, a fist down, stamping)',
    2.0,
    p: _mix(_wide, {'pp': 6}),
    j: {
      'spine': (4, 0, 0),
      'neck': (6, 0, 0),
      'head': (12, 0, 0),
      'upperArmR': (-30, 0, -30),
      'lowerArmR': (-120, 0, 0),
      'upperArmL': (6, 0, 18),
      'lowerArmL': (-20, 0, 0),
      'fistL': (1, 0, 0),
    },
    ps: {'lp': -10},
    beats: 2,
    breath: 2,
    tremble: 0.8,
    touch: [EmotionTouch('R', Spot.forehead)],
  ),
  _E(
    Mood.rage,
    'Rage (held, loop: hunched forward, arms flung back, fists, heaving)',
    1.2,
    p: _mix(_wide, {
      'lx': 0.03,
      'rx': -0.03,
      'pp': 18,
      'py': -0.05,
      'pz': -0.025,
    }),
    j: {
      'spine': (6, 0, 0),
      'chest': (8, 0, 0),
      'neck': (-10, 0, 0),
      'head': (-12, 0, 0),
      'upperArmL': (28, 0, 36),
      'upperArmR': (28, 0, -36),
      'lowerArmL': (-50, 0, 0),
      'lowerArmR': (-50, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    breath: 2.4,
    tremble: 1.4,
  ),
  _E(
    Mood.sharkRage,
    'Shark rage (held, loop: fists shaking overhead, hopping mad)',
    1.0,
    p: {'lp': 8, 'rp': 8, 'py': 0.008},
    j: {
      'chest': (-6, 0, 0),
      'head': (-10, 0, 0),
      'upperArmL': (-20, 0, 150),
      'upperArmR': (-20, 0, -150),
      'lowerArmL': (-70, 0, 0),
      'lowerArmR': (-70, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    bounce: 0.02,
    bounces: 2,
    tremble: 2.4,
  ),
  _E(
    Mood.glower,
    'Glower (held, loop: leaning in, chin down, fists hanging forward)',
    3.6,
    p: _mix(_wide, {'pp': 10, 'pz': -0.015}),
    j: {
      'spine': (4, 0, 0),
      'chest': (6, 0, 0),
      'neck': (4, 0, 0),
      'head': (8, 0, 0),
      'upperArmL': (-14, 0, 8),
      'upperArmR': (-14, 0, -8),
      'lowerArmL': (-20, 0, 0),
      'lowerArmR': (-20, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    breath: 0.7,
  ),
  _E(
    Mood.menace,
    'Menace (held, loop: leaning in, chin down, one fist raised)',
    3.4,
    p: _mix(_wide, {'pp': 12, 'pz': -0.02, 'py': -0.02, 'pyaw': -8}),
    j: {
      'spine': (4, 0, 0),
      'chest': (4, 0, 0),
      'neck': (4, 0, 0),
      'head': (12, 0, 0),
      'upperArmL': (-10, 0, 10),
      'lowerArmL': (-16, 0, 0),
      'upperArmR': (-62, 0, -22),
      'lowerArmR': (-96, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    pw: {'px': 0.01},
    jw: {'upperArmR': (-4, 0, 0)},
    breath: 0.8,
  ),
  // ---- will
  _E(
    Mood.determination,
    'Determination (held, loop: braced, fists pulled back to the waist)',
    2.4,
    p: _mix(_wide, {'lx': 0.03, 'rx': -0.03, 'py': -0.02}),
    j: {
      'chest': (-4, 0, 0),
      'head': (4, 0, 0),
      'upperArmL': (26, 0, 14),
      'upperArmR': (26, 0, -14),
      'lowerArmL': (-105, 0, 0),
      'lowerArmR': (-105, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    breath: 1.3,
  ),
  _E(
    Mood.resolve,
    'Resolve (held, loop: standing tall, a fist on the chest)',
    3.6,
    p: {'lx': 0.02, 'rx': -0.02},
    j: {
      'spine': (-2, 0, 0),
      'chest': (-5, 0, 0),
      'head': (-4, 0, 0),
      'upperArmR': (-20, 0, -10),
      'lowerArmR': (-100, 0, 0),
      'upperArmL': (2, 0, 8),
      'lowerArmL': (-10, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    touch: [EmotionTouch('R', Spot.heart, across: 0.4)],
  ),
  // ---- mischief
  _E(
    Mood.smug,
    'Smug (held, loop: a hand on the hip, the other at the chin)',
    3.2,
    p: _onL,
    j: {
      'chest': (-4, 0, 0),
      'head': (-8, -6, 8),
      'upperArmL': (10, 0, 40),
      'lowerArmL': (-80, 0, 0),
      'upperArmR': (-30, 0, -10),
      'lowerArmR': (-130, 0, 0),
    },
    jw: {'head': (0, 0, 4)},
    touch: [EmotionTouch('L', Spot.hip), EmotionTouch('R', Spot.chin)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.smugGlow,
    'Smug glow (held, loop: "ohoho", the back of a hand to the mouth, leaning back)',
    1.8,
    p: _mix(_onL, {'pp': -12, 'pz': 0.02}),
    j: {
      'spine': (-6, 0, 0),
      'chest': (-8, 0, 0),
      'neck': (-8, 0, 0),
      'head': (-18, 0, 0),
      'upperArmL': (10, 0, 40),
      'lowerArmL': (-80, 0, 0),
      'upperArmR': (-40, 0, -60),
      'lowerArmR': (-125, 0, 0),
    },
    tremble: 0.7,
    touch: [
      EmotionTouch('L', Spot.hip),
      EmotionTouch('R', Spot.mouth, out: 0.025),
    ],
    hands: _Hands.touch,
  ),
  _E(
    Mood.mischief,
    'Mischief (held, loop: hunched, rubbing the hands together)',
    1.6,
    p: {'pp': 8, 'py': -0.02, 'pyaw': 8},
    j: {
      'spine': (4, 0, 0),
      'chest': (2, -6, 0),
      'neck': (4, 0, 0),
      'head': (6, -8, 10),
      'upperArmL': (-20, 0, 6),
      'upperArmR': (-20, 0, -6),
      'lowerArmL': (-90, 0, 0),
      'lowerArmR': (-90, 0, 0),
    },
    jw: {'chest': (0, 4, 0)},
    hands: _Hands.palms,
    palmsUp: -0.1,
  ),
  _E(
    Mood.sly,
    'Sly (held, loop: sneaking on tiptoe, hunched, hands curled up)',
    2.4,
    p: {
      'py': -0.08,
      'pp': 20,
      'pz': -0.03,
      'lz': 0.08,
      'rz': -0.08,
      'lp': 10,
      'rp': 20,
    },
    j: {
      'spine': (4, 0, 0),
      'neck': (-8, 0, 0),
      'head': (-10, 22, 0),
      'upperArmL': (-40, 0, 20),
      'upperArmR': (-40, 0, -20),
      'lowerArmL': (-100, 0, 0),
      'lowerArmR': (-100, 0, 0),
      'handL': (50, 0, 0),
      'handR': (50, 0, 0),
    },
    jw: {'head': (0, -10, 0)},
  ),
  _E(
    Mood.flirtyWink,
    'Flirty wink (held, loop: a hip popped out, a hand behind the head)',
    2.4,
    p: _mix(_onR, {'px': -0.015, 'pr': 0}),
    j: {
      'spine': (0, 0, -6),
      'chest': (-4, 0, -6),
      'head': (-4, -8, -14),
      'upperArmL': (10, 0, 40),
      'lowerArmL': (-80, 0, 0),
      'upperArmR': (-60, 0, -100),
      'lowerArmR': (-130, 0, 0),
    },
    jw: {'head': (0, 0, -4), 'spine': (0, 0, 2)},
    touch: [EmotionTouch('L', Spot.hip), EmotionTouch('R', Spot.backHead)],
    hands: _Hands.touch,
  ),
  _E(
    Mood.tease,
    'Tease (held, loop: leaning right in, pulling down an eyelid, a heel kicked up)',
    2.0,
    p: {'pp': 20, 'pz': -0.04, 'lp': 30, 'lz': -0.12, 'ly': 0.05},
    j: {
      'spine': (4, 0, 0),
      'neck': (-8, 0, 0),
      'head': (-12, 0, 12),
      'upperArmR': (-30, 0, -14),
      'lowerArmR': (-130, 0, 0),
      'upperArmL': (30, 0, 14),
      'lowerArmL': (-40, 0, 0),
    },
    jw: {'head': (0, 0, -8), 'chest': (0, 4, 0)},
    touch: [EmotionTouch('R', Spot.eyes, lift: -0.02, out: 0.005)],
  ),
  _E(
    Mood.pout,
    'Pout (held, loop: a foot stamped, arms stiff back, head turned away)',
    2.6,
    p: {'lz': 0.08, 'pp': 6},
    j: {
      'chest': (2, 0, 0),
      'neck': (0, 12, 0),
      'head': (4, 24, 0),
      'upperArmL': (24, 0, 12),
      'upperArmR': (24, 0, -12),
      'lowerArmL': (-4, 0, 0),
      'lowerArmR': (-4, 0, 0),
      'fistL': (1, 0, 0),
      'fistR': (1, 0, 0),
    },
    jw: {'head': (0, 4, 0)},
  ),
  _E(
    Mood.sulk,
    'Sulk (held, loop: squatting, arms on the knees, head turned away)',
    3.2,
    p: {
      'py': -0.46,
      'pz': -0.08,
      'pp': 18,
      'lx': 0.07,
      'rx': -0.07,
      'lyaw': 20,
      'ryaw': 20,
      'lk': 14,
      'rk': 14,
    },
    j: {
      'spine': (10, 0, 0),
      'chest': (8, 0, 0),
      'neck': (0, 14, 0),
      'head': (8, 22, 0),
      'upperArmL': (-30, 0, 10),
      'upperArmR': (-30, 0, -10),
      'lowerArmL': (-20, 0, 0),
      'lowerArmR': (-20, 0, 0),
    },
    jw: {'head': (0, 4, 0)},
    hands: _Hands.knees,
  ),
  _E(
    Mood.manicGrin,
    'Manic grin (held, loop: hunched, arms spread low, head on one side, twitching)',
    1.6,
    p: _mix(_wide, {'pp': 12, 'py': -0.04, 'pz': -0.015}),
    j: {
      'spine': (6, 0, 0),
      'chest': (2, 0, 0),
      'neck': (-6, 0, 0),
      'head': (-4, 0, 22),
      'upperArmL': (-16, 0, 40),
      'upperArmR': (-16, 0, -40),
      'lowerArmL': (-30, 60, 0),
      'lowerArmR': (-30, -60, 0),
      'handL': (30, 0, 0),
      'handR': (30, 0, 0),
    },
    jw: {'head': (0, 0, -6)},
    tremble: 1.2,
  ),
  // ---- deadpan
  _E(
    Mood.deadpan,
    'Deadpan (held, loop: stood side-on, only the head turned to look, arms still)',
    4.0,
    p: {'pyaw': 34, 'lx': 0.015, 'rx': -0.015},
    j: {
      'neck': (0, -14, 0),
      'head': (2, -20, 0),
      'upperArmL': (6, 0, 5),
      'upperArmR': (6, 0, -5),
      'lowerArmL': (-8, 0, 0),
      'lowerArmR': (-8, 0, 0),
    },
    breath: 0.3,
  ),
  _E(
    Mood.flatDeadpan,
    'Flat deadpan (held, loop: square stance, shoulders square, arms straight at the sides)',
    4.0,
    p: _wide,
    j: {
      'chest': (-2, 0, 0),
      'head': (0, 0, 0),
      'upperArmL': (0, 0, 9),
      'upperArmR': (0, 0, -9),
      'lowerArmL': (0, 0, 0),
      'lowerArmR': (0, 0, 0),
      'handL': (-8, 0, 0),
      'handR': (-8, 0, 0),
    },
    breath: 0.3,
  ),
  _E(
    Mood.unimpressed,
    'Unimpressed (held, loop: arms crossed, weight back, head on one side, a toe tapping)',
    3.2,
    p: {'px': -0.028, 'pz': 0.025, 'pp': -6, 'lz': 0.05, 'lp': 0},
    j: {'chest': (-4, 0, 0), 'head': (2, -16, 12)},
    ps: {'lp': -14},
    beats: 4,
    hands: _Hands.folded,
  ),
  _E(
    Mood.blankStare,
    'Blank stare (held, loop: arms limp, slack, head slightly forward)',
    4.0,
    p: {'py': -0.015, 'lk': 4, 'rk': 4, 'pr': 2},
    j: {
      'spine': (8, 0, 0),
      'chest': (12, 0, 0),
      'neck': (14, 0, 0),
      'head': (-10, 0, -4),
      'upperArmL': (-6, 0, 1),
      'upperArmR': (-6, 0, -1),
      'lowerArmL': (-2, 0, 0),
      'lowerArmR': (-2, 0, 0),
      'handL': (6, 0, 0),
      'handR': (6, 0, 0),
    },
    pw: {'px': 0.012},
    jw: {'upperArmL': (3, 0, 0), 'upperArmR': (-3, 0, 0)},
    breath: 0.5,
  ),
];

/// The emotion moves as played (the moods with an older move of their
/// own are not here).
final emotionPoses = <Move>[
  for (final e in _all)
    // (kneeling, timed as the manners moves' seiza is: the hips settle on
    // the heels as there)
    (e.p['kf'] ?? 0) > 0 ? humanMove(_held(e)) : _held(e),
];
