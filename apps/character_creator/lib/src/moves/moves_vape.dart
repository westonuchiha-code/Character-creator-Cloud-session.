// Vape magic: the vape wand's spells. The wand (right fist) comes up to
// the lips, the character draws (the chest rises, the shoulders lift),
// holds it a beat, then blows the cloud at the target: the head pushes
// forward, the chest falls, the free hand sweeps to send it on.
//
//   vapeCast     the magic attack: a jet blown straight at the enemy
//   vapeCastBig  a big spell: a deep draw, a huge cloud blown up and
//                round, the free arm sweeping it overhead
//   vapeHeal     healing: a gentle draw, the free hand on the heart, a
//                soft cloud blown over the party
//   vapeSummon   a summon: the deepest draw, blown straight up, then the
//                free arm sweeps wide to call it down
//
// Remixed from the staff moves they stand in for (moves_jrpg.dart): each
// keeps its source's legs and timing shape (Magic attack's rise, gather
// and throw; Healing's hand to the heart; Summon's call and sweep) and
// re-keys the upper body. A vape loadout plays them as its castMagic,
// heal and summon (gear_moves.dart). The hand at the lips is solved on
// each body, key by key ([vapeTiming]'s draw: hand_place.dart), so the
// mouthpiece meets the lips on a kid as on Juno.
//
// Each has an effect cue at the exhale ([vapeTiming]), written in a .glb
// clip's extras as `events` (glb_moves.dart; EXPORTS.md).
import 'package:engine3d/engine3d.dart' show Vector3;

import 'hand_place.dart' show mouthInHead;
import 'moves.dart';
import 'moves_human.dart';
import 'moves_jrpg.dart';
import 'moves_limit.dart' show limitDraws;
import 'moves_more.dart' show mixPose;
import 'rig.dart' show Character;

/// When a vape move's hand is at the lips ([mouthFrom] to [mouthTo],
/// seconds), when the cloud leaves them ([exhale]) and what it is: a
/// `packages/vfx_kit` effect name, where it starts ([at]: 'castPoint', a
/// little in front of the face, or 'mouth', the lips; EXPORTS.md) and the
/// way it is blown (the character's own axes: +x its left, +y up, +z
/// ahead).
typedef VapeTiming = ({
  double mouthFrom,
  double mouthTo,
  double exhale,
  String effect,
  String at,
  List<double> dir,
});

const vapeTiming = <String, VapeTiming>{
  'vapeCast': (
    mouthFrom: 0.5,
    mouthTo: 1.3,
    exhale: 1.38,
    effect: 'smoke_jet',
    at: 'castPoint',
    dir: [0, -0.05, 1],
  ),
  'vapeCastBig': (
    mouthFrom: 0.5,
    mouthTo: 1.6,
    exhale: 1.68,
    effect: 'smoke_cloud_big',
    at: 'castPoint',
    dir: [0, 0.75, 0.66],
  ),
  'vapeHeal': (
    mouthFrom: 0.5,
    mouthTo: 1.25,
    exhale: 1.32,
    effect: 'smoke_puff',
    at: 'castPoint',
    dir: [0, 0.45, 0.89],
  ),
  // (a summon: the deepest draw, the wand lowered while the breath is
  // held, then the cloud blown up from the lips themselves, once the face
  // is turned up (the 1.78 s key): blown while the head still tips back,
  // the lips would leave the start of the smoke behind)
  'vapeSummon': (
    mouthFrom: 0.55,
    mouthTo: 1.2,
    exhale: 1.8,
    effect: 'smoke_jet',
    at: 'mouth',
    dir: [0, 0.96, 0.28],
  ),
};

/// When move [id]'s wand is at the lips (seconds), if it draws on it:
/// the vape spells and the vape limit breaks (moves_limit.dart).
({double from, double to})? wandAtLips(String id) {
  final v = vapeTiming[id];
  if (v != null) return (from: v.mouthFrom, to: v.mouthTo);
  return limitDraws[id];
}

/// The upper body drawing on the wand, [deep] of a full breath in (for
/// the limit breaks' draw): the wand arm up (solved to the lips), the
/// free hand low, square to the front.
Pose vapeDraw(double deep) =>
    mixPose(mixPose(_draw, _freeLow, _wandUp), _breathIn(deep));

/// The vape move a vape wand plays for a staff move.
const vapeFor = {
  'castMagic': 'vapeCast',
  'heal': 'vapeHeal',
  'summon': 'vapeSummon',
};

/// Where the mouth is on Juno, for a figure that cannot be measured (no
/// head or right fore arm): on the `head` joint, this far from it in the
/// head's own axes (metres, Juno's size; another figure scaled by its
/// size, hipsY / Juno's). Every figure is measured instead: [cuePoint].
const mouthOffset = [0.0, 0.023, 0.132];

/// The cast point: where casts and blown smoke start, uniform for every
/// character (like a JRPG): the mouth, [castForward] m ahead of the lips
/// (scaled by the figure's size), clear of the face. Juno's, for a figure
/// that cannot be measured: [cuePoint].
const castForward = 0.20;
const castPointOffset = [0.0, 0.023, 0.132 + castForward];

/// Where an effect cue at [at] starts on [rig] ('mouth': the lips, the
/// very point a vape wand's mouthpiece is put to, hand_place.dart's
/// mouthInHead; 'castPoint': [castForward] ahead of them, scaled by its
/// size): on its `head` joint, in the head's own axes (metres, its own
/// size), measured on the figure itself. Leaves [rig] at rest. None for
/// another [at]. Written as a .glb event's `offset` (EXPORTS.md). (A
/// figure without a skinned head: Juno's [mouthOffset], scaled.)
Vector3? cuePoint(String? at, Character rig) {
  if (at != 'mouth' && at != 'castPoint') return null;
  final size = rig.hipsY / rig.liftRef;
  final lips =
      mouthInHead(rig.root, rig.joints, () => restPose(rig), measured: true) ??
      Vector3(mouthOffset[0], mouthOffset[1], mouthOffset[2]) * size;
  return at == 'mouth' ? lips : lips + Vector3(0, 0, castForward * size);
}

/// The upper body's joints (the rest of a key is the legs).
const _upper = {
  'spine', 'chest', 'neck', 'head', 'upperArmL', 'lowerArmL', 'handL', //
  'fistL', 'upperArmR', 'lowerArmR', 'handR', 'fistR',
};

Move _keyedJrpg(String id) => jrpgKeyed.firstWhere((m) => m.id == id);

/// The legs (and the hips' lift) of key [i] of keyed move [id].
Pose _legs(String id, int i) =>
    Map.of(_keyedJrpg(id).keys[i].$2)
      ..removeWhere((j, _) => _upper.contains(j));

/// The whole first key of [id]: the battle stance.
Pose _ready(String id) => _keyedJrpg(id).keys.first.$2;

// The wand arm on its way to the lips (the keys at the lips are solved:
// these are what it blends from), and away from them while blowing.
const _wandUp = <String, (double, double, double)>{
  'upperArmR': (-50, 0, -30),
  'lowerArmR': (-120, 0, 10),
  'handR': (0, 0, 0),
};
const _wandAway = <String, (double, double, double)>{
  'upperArmR': (-35, 0, -40),
  'lowerArmR': (-70, 0, 0),
  'handR': (-10, 0, 0),
};

// The wand arm out and down to the side, the wand clear of the body (a
// summon's breath held, and blown up).
const _wandAside = <String, (double, double, double)>{
  'upperArmR': (-20, 0, -60),
  'lowerArmR': (-30, 0, 0),
  'handR': (-10, 0, 0),
};

/// The free hand low and loose before the belly while drawing.
const _freeLow = <String, (double, double, double)>{
  'upperArmL': (-24, 0, 14),
  'lowerArmL': (-50, 0, 0),
  'handL': (0, 0, 0),
};

/// The draw: the body square to the front, the face to the enemy.
const _draw = <String, (double, double, double)>{
  'spine': (2, 6, 0),
  'chest': (-2, 10, 0),
  'neck': (0, -6, 0),
  'head': (0, -12, 0),
};

/// [deep] of a full breath in: the chest up and back, the shoulders
/// lifting (the upper arms rise a little off the sides), the chin up.
Pose _breathIn(double deep) => {
  'spine': (-6 * deep, 0, 0),
  'chest': (-8 * deep, 0, 0),
  'neck': (-1 * deep, 0, 0),
  'head': (-2 * deep, 0, 0),
  'upperArmL': (-2 * deep, 0, 8 * deep),
  'upperArmR': (-2 * deep, 0, -6 * deep),
};

final _vapeCast = Move(
  'vapeCast',
  'Vape magic (once; vape wand)',
  2.3,
  loop: false,
  [
    (0, _ready('castMagic')),
    // The wand to the lips.
    (0.5, mixPose(_legs('castMagic', 1), _draw, _freeLow, _wandUp)),
    // The draw: the chest rises, the shoulders lift.
    (
      0.95,
      mixPose(
        mixPose(_legs('castMagic', 2), _draw, _freeLow, _wandUp),
        _breathIn(1),
      ),
    ),
    // Held a beat.
    (
      1.3,
      mixPose(
        mixPose(_legs('castMagic', 2), _draw, _freeLow, _wandUp),
        _breathIn(1.1),
      ),
    ),
    // The blow: the wand away, the head pushed forward, the chest falling,
    // the free hand sweeping out to send the cloud at the enemy.
    (
      1.45,
      mixPose(_legs('castMagic', 3), _wandAway, {
        'spine': (10, -2, 0),
        'chest': (6, -2, 0),
        'neck': (12, 0, 0),
        'head': (-8, 0, 0),
        'upperArmL': (-78, 0, 14),
        'lowerArmL': (-20, 0, 0),
        'handL': (-30, 0, 0),
      }),
    ),
    (
      1.85,
      mixPose(_legs('castMagic', 4), _wandAway, {
        'spine': (12, -4, 0),
        'chest': (8, -4, 0),
        'neck': (14, 0, 0),
        'head': (-9, 0, 0),
        'upperArmL': (-86, 0, 6),
        'lowerArmL': (-8, 0, 0),
        'handL': (-40, 0, 0),
      }),
    ),
    (2.3, _ready('castMagic')),
  ],
);

final _vapeCastBig = Move(
  'vapeCastBig',
  'Vape magic, big (once; vape wand)',
  2.9,
  loop: false,
  [
    (0, _ready('castMagic')),
    (0.5, mixPose(_legs('castMagic', 1), _draw, _freeLow, _wandUp)),
    // A deep draw, the shoulders right up.
    (
      1.1,
      mixPose(
        mixPose(_legs('castMagic', 2), _draw, _freeLow, _wandUp),
        _breathIn(1.8),
      ),
    ),
    (
      1.6,
      mixPose(
        mixPose(_legs('castMagic', 2), _draw, _freeLow, _wandUp),
        _breathIn(1.95),
      ),
    ),
    // Blown up and ahead, the face to the sky, the free arm rising with
    // the cloud...
    (
      1.75,
      mixPose(_legs('castMagic', 3), {
        'spine': (-6, -2, 0),
        'chest': (-8, -2, 0),
        'neck': (-6, 0, 0),
        'head': (-22, 0, 0),
        'upperArmR': (-35, 0, -45),
        'lowerArmR': (-60, 0, 0),
        'handR': (-10, 0, 0),
        'upperArmL': (-140, 0, 24),
        'lowerArmL': (-20, 0, 0),
        'handL': (-10, 0, 0),
      }),
    ),
    // ...and sweeping it round overhead, out wide.
    (
      2.2,
      mixPose(_legs('castMagic', 4), {
        'spine': (-4, -6, 0),
        'chest': (-6, -8, 0),
        'neck': (-6, 0, 0),
        'head': (-16, 6, 0),
        'upperArmR': (-35, 0, -45),
        'lowerArmR': (-60, 0, 0),
        'handR': (-10, 0, 0),
        'upperArmL': (-40, 0, 130),
        'lowerArmL': (-10, 0, 10),
        'handL': (-10, 0, -20),
      }),
    ),
    (2.9, _ready('castMagic')),
  ],
);

/// The free hand on the heart (Healing's).
const _heart = <String, (double, double, double)>{
  'upperArmL': (-32, 0, 22),
  'lowerArmL': (-124, 0, -24),
  'handL': (-20, 0, 0),
};

final _vapeHeal = Move(
  'vapeHeal',
  'Vape healing (once; vape wand)',
  2.6,
  loop: false,
  [
    (0, _ready('heal')),
    // The wand to the lips, the free hand to the heart, the head bowed.
    (
      0.5,
      mixPose(_legs('heal', 1), _heart, _wandUp, {
        'spine': (4, 4, 0),
        'chest': (0, 6, 0),
        'neck': (4, -4, 0),
        'head': (4, -8, 0),
      }),
    ),
    // A gentle draw.
    (
      1.0,
      mixPose(
        mixPose(_legs('heal', 2), _heart, _wandUp, {
          'spine': (4, 4, 0),
          'chest': (0, 6, 0),
          'neck': (4, -4, 0),
          'head': (4, -8, 0),
        }),
        _breathIn(0.7),
      ),
    ),
    (
      1.25,
      mixPose(
        mixPose(_legs('heal', 2), _heart, _wandUp, {
          'spine': (4, 4, 0),
          'chest': (0, 6, 0),
          'neck': (4, -4, 0),
          'head': (4, -8, 0),
        }),
        _breathIn(0.75),
      ),
    ),
    // Blown soft and up over the party, the free hand opening out under
    // it, palm up.
    (
      1.45,
      mixPose(_legs('heal', 3), {
        'spine': (2, 0, 0),
        'chest': (-2, 0, 0),
        'neck': (6, 0, 0),
        'head': (-6, 0, 0),
        'upperArmR': (-30, 0, -30),
        'lowerArmR': (-60, 0, 0),
        'handR': (-10, 0, 0),
        'upperArmL': (-70, 0, 30),
        'lowerArmL': (-30, 0, 0),
        'handL': (-30, 0, 0),
      }),
    ),
    (
      1.95,
      mixPose(_legs('heal', 4), {
        'spine': (0, 0, 0),
        'chest': (-4, 0, 0),
        'neck': (4, 0, 0),
        'head': (-8, 0, 0),
        'upperArmR': (-30, 0, -30),
        'lowerArmR': (-60, 0, 0),
        'handR': (-10, 0, 0),
        'upperArmL': (-84, 0, 34),
        'lowerArmL': (-30, 0, 0),
        'handL': (-40, 0, 0),
      }),
    ),
    (2.6, _ready('heal')),
  ],
);

final _vapeSummon = Move(
  'vapeSummon',
  'Vape summon (once; vape wand)',
  3.3,
  loop: false,
  [
    (0, _ready('summon')),
    // The wand to the lips, the free hand open low (Summon's; low: the
    // draw's breath lifts it further).
    (
      0.55,
      mixPose(_legs('summon', 1), _draw, _wandUp, {
        'upperArmL': (14, 0, 30),
        'lowerArmL': (-16, 0, 0),
        'handL': (0, 0, -30),
      }),
    ),
    // The deepest draw.
    (
      1.15,
      mixPose(
        mixPose(_legs('summon', 1), _draw, _wandUp, {
          'upperArmL': (6, 0, 30),
          'lowerArmL': (-16, 0, 0),
          'handL': (0, 0, -30),
        }),
        _breathIn(2),
      ),
    ),
    // The breath held, the wand lowered from the lips and out to the
    // side (as it is held while blowing), clear of the face and chest.
    (
      1.6,
      mixPose(
        mixPose(_legs('summon', 1), _draw, _wandAside, {
          'upperArmL': (6, 0, 30),
          'lowerArmL': (-16, 0, 0),
          'handL': (0, 0, -30),
        }),
        _breathIn(2.1),
      ),
    ),
    // Blown straight up, the face to the sky...
    (
      1.78,
      mixPose(_legs('summon', 2), {
        'spine': (-10, 0, 0),
        'chest': (-12, 0, 0),
        'neck': (-16, 0, 0),
        'head': (-30, 0, 0),
        'upperArmR': (-20, 0, -60),
        'lowerArmR': (-30, 0, 0),
        'handR': (-10, 0, 0),
        'upperArmL': (-120, 0, 30),
        'lowerArmL': (-20, 0, 0),
        'handL': (-10, 0, 0),
      }),
    ),
    // ...then the free arm sweeps out wide to call it down (Summon's).
    (
      2.3,
      mixPose(_legs('summon', 3), {
        'spine': (-11, 0, 0),
        'chest': (-13, 0, 0),
        'neck': (-18, 0, 0),
        'head': (-28, 0, 0),
        'upperArmR': (-20, 0, -60),
        'lowerArmR': (-30, 0, 0),
        'handR': (-10, 0, 0),
        'upperArmL': (-30, 0, 148),
        'lowerArmL': (-10, 0, 10),
        'handL': (-10, 0, -20),
      }),
    ),
    (
      2.7,
      mixPose(_legs('summon', 4), {
        'spine': (-6, 0, 0),
        'chest': (-8, 0, 0),
        'neck': (-10, 0, 0),
        'head': (-16, 0, 0),
        'upperArmR': (-20, 0, -50),
        'lowerArmR': (-30, 0, 0),
        'handR': (-10, 0, 0),
        'upperArmL': (-20, 0, 120),
        'lowerArmL': (-10, 0, 10),
        'handL': (-10, 0, -20),
      }),
    ),
    (3.3, _ready('summon')),
  ],
);

/// The vape moves, as played (a body's timing: moves_human.dart).
final List<Move> vapeMoves = [
  for (final m in [_vapeCast, _vapeCastBig, _vapeHeal, _vapeSummon])
    humanMove(m),
];

/// The clip extras' effect cue of vape move [id] (none for another): at
/// the exhale, [VapeTiming.effect] blown from the cast point along its `dir`.
List<Map<String, Object?>>? vapeEvents(String id) {
  final v = vapeTiming[id];
  if (v == null) return null;
  return [
    {'t': v.exhale, 'effect': v.effect, 'at': v.at, 'dir': v.dir},
  ];
}
