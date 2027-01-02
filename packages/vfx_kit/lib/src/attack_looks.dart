// Attack looks: how an attack is shown in a fight between two creatures.
// One table ([attackLooks], its rows in attack_looks_table.dart), a row a
// look; each row is plain data and the whole table is written as one JSON
// file ([attackLooksFile]) that says everything a game needs to play a
// look with its own two models: nothing of a look is only in code.
//
// A look is named for what it shows (`ember_spit`, `wave_crash`), never
// for a game's move: a game keeps its own table from its moves to looks.
//
// What a look is made of:
//
//   the attacker   which of its own clips it plays (a list in order of
//                  preference: the first it has), whether it runs up,
//                  leaps or dashes at the other and back, whether it
//                  lifts, and when it cannot be seen (dug in, flown up)
//   steps          flipbook effects over time: each at a place (the
//                  attacker's mouth, body, feet or head, the same of the
//                  target, the ground between them), still or travelling
//                  from one place to another, as big as the creature it
//                  is on, in a colour
//   the hit        when it lands ([AttackLook.strikeAt]); for attacks
//                  that hit several times, how far apart the hits are
//                  and which steps are shown again for every hit
//   shake          how hard a step shakes the camera
import 'effect.dart';
import 'library.dart';
import 'shooting.dart';

/// Where a step is.
enum AttackPlace {
  attackerMouth('attacker.mouth'),
  attackerBody('attacker.body'),
  attackerFeet('attacker.feet'),
  attackerHead('attacker.head'),
  targetMouth('target.mouth'),
  targetBody('target.body'),
  targetFeet('target.feet'),
  targetHead('target.head'),

  /// The ground halfway between the two.
  field('field');

  const AttackPlace(this.id);
  final String id;
}

/// What a step's size is a multiple of.
enum AttackSize {
  /// The measure of the creature the step's place is on.
  creature,

  /// The distance between the two.
  gap,

  /// Metres.
  metres,
}

/// One effect of a look.
class AttackStep {
  const AttackStep(
    this.at,
    this.effect, {
    this.from = AttackPlace.targetBody,
    this.to,
    this.along = const (0, 1),
    this.travel = 0,
    this.arc = 0,
    this.up = 0,
    this.size = 1,
    this.sizeOf = AttackSize.creature,
    this.tint = 0xFFFFFFFF,
    this.flat = false,
    this.hold = 0,
    this.lasts,
    this.eachHit = false,
    this.lands = false,
    this.shake = 0,
  });

  /// When it starts, in seconds from the look's start.
  final double at;

  /// A [vfxLibrary] effect's name, or one of its colours in a game pack.
  final String effect;

  /// Where it is. With [to]: it is on the line from [from] to [to], at
  /// [along].$1 of the way when it starts and at [along].$2 after
  /// [travel] seconds ([travel] 0: it stays at [along].$1). An aimed
  /// effect points along that line; without [to], from the attacker to
  /// the target.
  final AttackPlace from;
  final AttackPlace? to;
  final (double, double) along;
  final double travel;

  /// How high its way arcs at the middle, over the way's length.
  final double arc;

  /// Lifted by so many of the creature's measures (the gap's, for the
  /// field).
  final double up;

  /// How wide its frame is drawn, as a multiple of [sizeOf].
  final double size;
  final AttackSize sizeOf;

  /// The colour it is drawn in (multiplied into its pixels).
  final int tint;

  /// Laid flat on the ground at its place, its right towards the target.
  final bool flat;

  /// How long its last frame stays after it has played (one-shots).
  final double hold;

  /// How long it is shown (loops; null for a loop: for [travel], or one
  /// round).
  final double? lasts;

  /// Shown again for every hit after the first, [AttackLook.hitGap] later
  /// each time.
  final bool eachHit;

  /// Only shown if the attack lands (not when it misses or does nothing).
  final bool lands;

  /// How hard the camera shakes as it starts, 0 to 1.
  final double shake;

  VfxEffect get fx => attackEffect(effect);

  /// Whether it is laid along its way (an effect drawn pointing right).
  bool get aimed => fx.aimDegrees == 0 && !flat;

  /// How long it is on screen.
  double get seconds => fx.loop
      ? lasts ?? (travel > 0 ? travel : fx.duration)
      : fx.duration + hold;

  Map<String, Object?> toJson() => {
    'at': at,
    'effect': effect,
    'from': from.id,
    if (to != null) 'to': to!.id,
    if (to != null) 'along': [along.$1, travel > 0 ? along.$2 : along.$1],
    if (travel > 0) 'travel': travel,
    if (arc != 0) 'arc': arc,
    if (up != 0) 'up': up,
    'size': size,
    'sizeOf': sizeOf.name,
    'tint': '#${tint.toRadixString(16).padLeft(8, '0').toUpperCase()}',
    'aimed': aimed,
    if (flat) 'flat': true,
    'loop': fx.loop,
    'seconds': _round(seconds),
    if (eachHit) 'eachHit': true,
    if (lands) 'lands': true,
    if (shake != 0) 'shake': shake,
  };
}

/// How the attacker gets to the other and back.
enum AttackGo {
  /// On its feet, with its running clip.
  run,

  /// In an arc through the air.
  leap,

  /// Straight and fast, in whatever clip it is playing.
  dash,
}

class AttackMove {
  const AttackMove(this.kind, this.go, this.arrive, this.leave, this.back);
  final AttackGo kind;

  /// Seconds: it sets off, is there, leaves again, is back.
  final double go, arrive, leave, back;

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'go': go,
    'arrive': arrive,
    'leave': leave,
    'back': back,
  };
}

/// Which way to look at it.
enum AttackView { side, target, attacker }

class AttackLook {
  const AttackLook(
    this.name,
    this.about, {
    required this.seconds,
    required this.clips,
    required this.steps,
    this.actAt = 0.3,
    this.strikeAt,
    this.hitGap = 0,
    this.targetClips = const [],
    this.view = AttackView.side,
    this.move,
    this.lift = const [],
    this.gone,
    this.staysGone = false,
    this.alternates = const [],
  });

  final String name;

  /// What is seen, in a line.
  final String about;

  /// How long it all takes (with one hit).
  final double seconds;

  /// The attacker's own clips, the best first: it plays the first it has
  /// (every creature has `attack` and `castMagic`).
  final List<String> clips;

  /// The moment the clip is timed to: its own hit or cast moment falls
  /// here.
  final double actAt;

  /// When the hit lands on the target (it flinches, its health goes).
  /// Null: [actAt].
  final double? strikeAt;

  /// Seconds between the hits of an attack that hits several times.
  final double hitGap;

  /// What the target plays when it lands, if it is not hurt by it (a
  /// creature that is hurt flinches): the first it has, or nothing.
  final List<String> targetClips;

  final AttackView view;
  final AttackMove? move;

  /// How high the attacker is off the ground over time, in its own
  /// heights: (seconds, heights) keys, straight lines between them.
  final List<(double, double)> lift;

  /// From when to when the attacker is not drawn.
  final (double, double)? gone;

  /// It stays unseen after the look (dug in, flown up), until its next.
  final bool staysGone;

  final List<AttackStep> steps;

  /// Other ways the same attack may be shown, for a change: the best
  /// first (this look itself is better than all of them). A game takes
  /// turns or chooses; each is a whole look.
  final List<AttackLook> alternates;

  /// This look with [others] as its alternates.
  AttackLook or(List<AttackLook> others) => AttackLook(
    name,
    about,
    seconds: seconds,
    clips: clips,
    steps: steps,
    actAt: actAt,
    strikeAt: strikeAt,
    hitGap: hitGap,
    targetClips: targetClips,
    view: view,
    move: move,
    lift: lift,
    gone: gone,
    staysGone: staysGone,
    alternates: others,
  );

  double get hitAt => strikeAt ?? actAt;

  /// All that tells two looks apart.
  Map<String, Object?> get shown => toJson()
    ..remove('name')
    ..remove('about');

  Map<String, Object?> toJson() => {
    'name': name,
    'about': about,
    'seconds': seconds,
    'clips': clips,
    'actAt': actAt,
    'strikeAt': hitAt,
    if (hitGap != 0) 'hitGap': hitGap,
    if (targetClips.isNotEmpty) 'targetClips': targetClips,
    'view': view.name,
    if (move != null) 'move': move!.toJson(),
    if (lift.isNotEmpty)
      'lift': [
        for (final (t, v) in lift) [t, v],
      ],
    if (gone != null) 'gone': [gone!.$1, gone!.$2],
    if (staysGone) 'staysGone': true,
    'steps': [for (final s in steps) s.toJson()],
    if (alternates.isNotEmpty)
      'alternates': [for (final a in alternates) a.toJson()],
  };
}

double _round(double v) => (v * 1000).round() / 1000;

/// The effect called [name]: one of the library's.
VfxEffect attackEffect(String name) => _effects[name]!;

/// The library's, and the colours a game pack holds of some of them
/// (`<name>_white`, to be given any colour by a step's tint).
final _effects = {
  for (final e in vfxLibrary) e.name: e,
  for (final (e, _) in moreVariants()) e.name: e,
};

/// The file the looks are written to.
const attackLooksFile = 'attack_looks.json';

/// The effects [looks] use, by name.
List<String> attackLookEffects(Iterable<AttackLook> looks) => {
  for (final l in looks)
    for (final v in [l, ...l.alternates])
      for (final s in v.steps) s.effect,
}.toList()..sort();

/// Everything a game needs to play [looks] ([attackLooksFile]).
Map<String, Object?> attackLooksJson(Iterable<AttackLook> looks) => {
  'format': 'attack-looks/1',
  'how': const [
    'A look shows one attack between two creatures, the attacker and the '
        'target. It is named for what it shows; a game keeps its own table '
        'from its moves to looks. Times are seconds from the look\'s start.',
    'The attacker plays the first of `clips` it has, started so that the '
        'clip\'s own hit or cast moment (its first event; its middle if it '
        'has none) falls on `actAt`. If the clip needs longer than that to '
        'get there, start the whole look that much later.',
    '`move`: the attacker goes to the other and back. `run`: on its feet '
        'with its running clip; `leap`: in an arc; `dash`: straight, in '
        'the clip it is playing. It sets off at `go`, is there at `arrive` '
        '(as near as its reach and the other\'s size allow), stays to '
        '`leave` and is home at `back`.',
    '`lift`: [seconds, heights] keys of how high the attacker is off the '
        'ground, in its own heights. `gone`: from when to when it is not '
        'drawn. `staysGone`: it is still not drawn after the look, until '
        'its next look starts.',
    'The hit lands at `strikeAt`: the target flinches (or plays the first '
        'of `targetClips` it has, if it is not hurt). An attack that hits '
        'several times lands again every `hitGap` seconds; the steps '
        'marked `eachHit` are shown again for every further hit, and every '
        'step after `strikeAt` that is not `eachHit` waits for the last '
        'hit. Steps marked `lands` are left out when the attack misses or '
        'does nothing.',
    'A step plays the flipbook `effect` (its own .vfx.json and .png beside '
        'this file) from `at`, for `seconds`: a `loop` goes round until '
        'then; a one-shot plays once and holds its last frame until then.',
    'Places: `attacker.mouth`, `.body` (its middle), `.feet` (the ground '
        'under it), `.head` (its top), the same of `target`, and `field` '
        '(the ground halfway between them). A creature without a mouth '
        'point uses the front of its head or its middle. With `to` the '
        'step is on the line from `from` to `to`: at `along`[0] of the '
        'way at first, at `along`[1] after `travel` seconds, lifted at '
        'the middle of the way by `arc` times its length. `up` lifts it '
        'by so many measures.',
    'Size: the frame is drawn `size` times as wide as `sizeOf` says: '
        '`creature`, the measure of the creature its place is on (half '
        'its height plus half its width or length, whichever is longer; '
        'never under 0.9 m), `gap`, the distance between the two, or '
        '`metres`. The pivot in the effect\'s .vfx.json goes on the place.',
    '`aimed`: the effect is drawn pointing right; lay it along the line '
        'from `from` to `to` (or from the attacker to the target), turned '
        'about that line to the camera. Otherwise it is a card facing the '
        'camera, drawn just in front of the body it is on. `flat`: laid '
        'on the ground, its right towards the target.',
    '`tint` (#AARRGGBB) is multiplied into its pixels. `shake`: shake the '
        'camera as the step starts, 0 to 1.',
    'A creature\'s measure is the mean of its height and its greater '
        'width, with soft limits so that the smallest are not covered and '
        'the biggest not drowned: under 0.9 m it counts as 0.45 + half of '
        'it, over 2.4 m as 2.4 + half of what is over.',
    'Some looks have `alternates`: other whole looks for the same attack '
        '(each with its own name), the best first. Show the look itself '
        'most, or take turns; an alternate is played exactly like a look.',
  ],
  'effects': attackLookEffects(looks),
  'looks': {for (final l in looks) l.name: l.toJson()..remove('name')},
};
