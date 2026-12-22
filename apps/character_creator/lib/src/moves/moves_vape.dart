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
import 'moves_more.dart' show mirrorPose, mixPose, onRight;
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
  // Blown down at the ground ahead: the cloud rolls out over it as a fog
  // (its second cue, [vapeMoreEvents]), the summoned thing rising out of
  // it (vfx_kit's summon_fog, summon_rise).
  'vapeSummonGround': (
    mouthFrom: 0.55,
    mouthTo: 1.3,
    exhale: 2.0,
    effect: 'smoke_jet',
    at: 'mouth',
    dir: [0, -0.89, 0.45],
  ),
  // One fat smoke ring blown ahead at the spot, where it opens into a
  // portal the summoned thing walks out of (summon_ring, summon_portal).
  'vapeSummonRing': (
    mouthFrom: 0.55,
    mouthTo: 1.3,
    exhale: 1.72,
    effect: 'summon_ring',
    at: 'castPoint',
    dir: [0, 0.08, 1],
  ),
  // The puffs ([vapePuffIds]): a draw in a pose of its own, blown the way
  // the face is turned at the exhale.
  'vapePuffLean': (
    mouthFrom: 0.55,
    mouthTo: 1.3,
    exhale: 1.62,
    effect: 'smoke_puff',
    at: 'mouth',
    dir: [0, 0.74, 0.67],
  ),
  'vapePuffStance': (
    mouthFrom: 0.55,
    mouthTo: 1.3,
    exhale: 1.6,
    effect: 'smoke_wisps',
    at: 'mouth',
    dir: [0.68, 0.3, 0.67],
  ),
  'vapePuffSquat': (
    mouthFrom: 0.85,
    mouthTo: 1.6,
    exhale: 1.78,
    effect: 'smoke_puff',
    at: 'mouth',
    dir: [0, 0.25, 0.97],
  ),
  'vapePuffNod': (
    mouthFrom: 0.55,
    mouthTo: 1.3,
    exhale: 1.5,
    effect: 'smoke_rings',
    at: 'castPoint',
    dir: [0, 0.3, 0.95],
  ),
  'vapePuffHip': (
    mouthFrom: 0.55,
    mouthTo: 1.3,
    exhale: 1.58,
    effect: 'smoke_wisps',
    at: 'mouth',
    dir: [-0.3, 0.6, 0.74],
  ),
  'vapePuffRock': (
    mouthFrom: 0.55,
    mouthTo: 1.25,
    exhale: 1.5,
    effect: 'smoke_puff',
    at: 'mouth',
    dir: [0, 0.2, 0.98],
  ),
  'vapePuffAside': (
    mouthFrom: 0.55,
    mouthTo: 1.3,
    exhale: 1.66,
    effect: 'smoke_wisps',
    at: 'mouth',
    dir: [0.95, 0.18, 0.25],
  ),
  'vapePuffSky': (
    mouthFrom: 0.55,
    mouthTo: 1.45,
    exhale: 1.8,
    effect: 'smoke_haze',
    at: 'mouth',
    dir: [0, 0.94, 0.34],
  ),
};

/// The vape summons: each a way of calling a monster up with the cloud.
const vapeSummonIds = ['vapeSummon', 'vapeSummonGround', 'vapeSummonRing'];

/// The puffs: a draw on the wand and the cloud let out, each in a pose and
/// a body language of its own (leaning back, a B-boy stance, a low squat,
/// nodding to a beat, a hand on the hip, rocking a two-step, blown aside,
/// blown at the sky), so a character drawing between turns or in a scene
/// does not draw the same way every time. A game plays any of them with a
/// vape wand held (battle idles, field life).
const vapePuffIds = [
  'vapePuffLean',
  'vapePuffStance',
  'vapePuffSquat',
  'vapePuffNod',
  'vapePuffHip',
  'vapePuffRock',
  'vapePuffAside',
  'vapePuffSky',
];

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

/// Where a ground summon's breath hits the ground: this far (metres,
/// Juno's size; scaled by the figure's) ahead of the feet.
const groundAhead = 0.9;

/// Where an effect cue at [at] starts on [rig] ('mouth': the lips, the
/// very point a vape wand's mouthpiece is put to, hand_place.dart's
/// mouthInHead; 'castPoint': [castForward] ahead of them, scaled by its
/// size): on its `head` joint, in the head's own axes (metres, its own
/// size), measured on the figure itself. Leaves [rig] at rest. None for
/// another [at]. Written as a .glb event's `offset` (EXPORTS.md). (A
/// figure without a skinned head: Juno's [mouthOffset], scaled.) 'ground':
/// on the floor [groundAhead] ahead of the feet, on the character's root
/// (its own axes), not the head.
Vector3? cuePoint(String? at, Character rig) {
  if (at == 'ground') {
    return Vector3(0, 0, groundAhead * rig.hipsY / rig.liftRef);
  }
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

/// The summon's draw: the wand to the lips, the free hand open low.
const _summonFree = <String, (double, double, double)>{
  'upperArmL': (6, 0, 30),
  'lowerArmL': (-16, 0, 0),
  'handL': (0, 0, -30),
};

/// Bent over the ground ahead, [k] of the way: the hips back and down,
/// the back bowed, the face down at the spot.
Pose _overGround(double k) => {
  'lift': (-0.08 * k, 0, 0),
  'slide': (0, -0.07 * k, 0),
  'spine': (26 * k, 0, 0),
  'chest': (14 * k, 0, 0),
  'neck': (10 * k, 0, 0),
  'head': (16 * k, 0, 0),
};

final _vapeSummonGround = Move(
  'vapeSummonGround',
  'Vape summon, ground fog (once; vape wand)',
  3.9,
  loop: false,
  [
    (0, _ready('summon')),
    (0.55, mixPose(_legs('summon', 1), _draw, _wandUp, _summonFree)),
    (
      1.15,
      mixPose(
        mixPose(_legs('summon', 1), _draw, _wandUp, _summonFree),
        _breathIn(2),
      ),
    ),
    // The breath held, the wand lowered out to the side...
    (
      1.55,
      mixPose(
        mixPose(_legs('summon', 1), _draw, _wandAside, _summonFree),
        _breathIn(2.1),
      ),
    ),
    // ...bent right over the spot, the free hand spread over it...
    (
      1.92,
      mixPose(_overGround(1), _wandAside, {
        'upperArmL': (-46, 0, 24),
        'lowerArmL': (-14, 0, 0),
        'handL': (30, 0, 0),
      }),
    ),
    // ...and blown down at it (from 2.0 s, once the face is still).
    (
      2.45,
      mixPose(_overGround(1.05), _wandAside, {
        'upperArmL': (-52, 0, 34),
        'lowerArmL': (-10, 0, 0),
        'handL': (30, 0, 0),
      }),
    ),
    // Up again, the free hand turned up and lifted: rise.
    (
      3.0,
      mixPose(_overGround(0.3), _wandAside, {
        'upperArmL': (-90, 0, 26),
        'lowerArmL': (-30, 0, 0),
        'handL': (-30, 0, 0),
      }),
    ),
    (
      3.4,
      mixPose(_overGround(0), _wandAside, {
        'upperArmL': (-118, 0, 26),
        'lowerArmL': (-20, 0, 0),
        'handL': (-30, 0, 0),
      }),
    ),
    (3.9, _ready('summon')),
  ],
);

final _vapeSummonRing = Move(
  'vapeSummonRing',
  'Vape summon, ring portal (once; vape wand)',
  3.7,
  loop: false,
  [
    (0, _ready('summon')),
    (0.55, mixPose(_legs('summon', 1), _draw, _wandUp, _summonFree)),
    (
      1.15,
      mixPose(
        mixPose(_legs('summon', 1), _draw, _wandUp, _summonFree),
        _breathIn(1.6),
      ),
    ),
    // The breath held, the wand lowered out to the side, the chin drawn
    // in...
    (
      1.5,
      mixPose(
        mixPose(mixPose(_legs('summon', 1), _draw, _wandAside, _summonFree), {
          'neck': (-4, 0, 0),
          'head': (4, 0, 0),
        }),
        _breathIn(1.7),
      ),
    ),
    // ...then the head pushed forward, the ring popped out (1.72 s)...
    (
      1.66,
      mixPose(_legs('summon', 2), _wandAside, {
        'spine': (2, 0, 0),
        'chest': (0, 0, 0),
        'neck': (14, 0, 0),
        'head': (-12, 0, 0),
        'upperArmL': (6, 0, 30),
        'lowerArmL': (-16, 0, 0),
        'handL': (0, 0, -30),
      }),
    ),
    // ...the free hand pointing it on at the spot...
    (
      2.1,
      mixPose(_legs('summon', 2), _wandAside, {
        'spine': (4, 0, 0),
        'neck': (10, 0, 0),
        'head': (-10, 0, 0),
        'upperArmL': (-84, 0, 8),
        'lowerArmL': (-4, 0, 0),
        'handL': (-10, 0, 0),
      }),
    ),
    // ...and swept up as it opens (Summon's call).
    (
      2.75,
      mixPose(_legs('summon', 3), _wandAside, {
        'spine': (-6, 0, 0),
        'chest': (-6, 0, 0),
        'neck': (-4, 0, 0),
        'head': (-10, 0, 0),
        'upperArmL': (-140, 0, 28),
        'lowerArmL': (-12, 0, 0),
        'handL': (-10, 0, 0),
      }),
    ),
    (
      3.15,
      mixPose(_legs('summon', 4), _wandAside, {
        'spine': (-4, 0, 0),
        'chest': (-4, 0, 0),
        'head': (-8, 0, 0),
        'upperArmL': (-128, 0, 30),
        'lowerArmL': (-14, 0, 0),
        'handL': (-10, 0, 0),
      }),
    ),
    (3.7, _ready('summon')),
  ],
);

// ------------------------------------------------------------- puffs
//
// Each puff: from an easy stand the wand comes up, the draw is taken in a
// pose of its own (the hand at the lips is solved on each body:
// [vapeTiming]), the wand comes down and the cloud is let out, then back
// to the stand. The body language is borrowed from the hip hop moves
// (moves.dart's Lean back, B-boy stance, Slav squat, Bounce, Two-step):
// attitude, not anyone's likeness.

/// An easy stand, the wand low in the fist at the side.
const _easy = <String, (double, double, double)>{
  'upperArmL': (0, 0, 7),
  'lowerArmL': (-10, 0, 0),
  'upperArmR': (-8, 0, -9),
  'lowerArmR': (-34, 0, 0),
  'handR': (-6, 0, 0),
};

/// The wand down by the hip after the draw, out from the body.
const _wandLow = <String, (double, double, double)>{
  'upperArmR': (-6, 0, -18),
  'lowerArmR': (-36, 0, 0),
  'handR': (-12, 0, 0),
};

/// The free arm hanging loose.
const _freeHang = <String, (double, double, double)>{
  'upperArmL': (2, 0, 9),
  'lowerArmL': (-14, 0, 0),
  'handL': (0, 0, 0),
};

/// The weight on the left leg ([onRight] mirrored).
Pose _onLeft(double k) => mirrorPose(onRight(k));

/// The upper body drawing, [deep] of a breath in: the wand arm up (solved
/// to the lips), [free] the other arm, [body] the rest; the wand's
/// shoulder turned a little forward to it, the face kept ahead (short arms
/// reach the lips).
Pose _drawing(Pose free, Pose body, double deep) =>
    mixPose(mixPose(_wandUp, free, body, _toWand), _breathIn(deep));

/// The wand arm on its way up, the shoulder turning to it ([_toWand]).
final _raise = mixPose(_wandFore, _toWand);
const _toWand = <String, (double, double, double)>{
  'spine': (0, 4, 0),
  'chest': (0, 8, 0),
  'neck': (0, -4, 0),
  'head': (0, -8, 0),
};

/// The wand brought up in front of the chest first, so it comes to the
/// lips from ahead, clear of the chin and the body.
const _wandFore = <String, (double, double, double)>{
  'upperArmR': (-58, 0, -22),
  'lowerArmR': (-62, 0, 0),
  'handR': (-10, 0, 0),
};

/// A puff: [keys] between the easy stand at 0 and at [d]; the wand
/// brought up in front ([_wandFore]) by 0.25 s.
Move _puff(String id, String label, double d, List<(double, Pose)> keys) {
  final early = [
    for (final (t, p) in keys)
      if (t < 0.4) (t, {...p, ..._wandFore}),
  ];
  final first = keys.first.$2;
  return Move(id, '$label (once; vape wand)', d, loop: false, [
    (0, _easy),
    if (early.isEmpty)
      (
        0.25,
        {
          for (final j in {..._easy.keys, ...first.keys})
            j: _half(_easy[j], first[j]),
          ..._wandFore,
        },
      ),
    ...early,
    ...[
      for (final k in keys)
        if (k.$1 >= 0.4) k,
    ],
    (d, _easy),
  ]);
}

(double, double, double) _half(
  (double, double, double)? a,
  (double, double, double)? b,
) {
  final x = a ?? (0, 0, 0), y = b ?? (0, 0, 0);
  return ((x.$1 + y.$1) / 2, (x.$2 + y.$2) / 2, (x.$3 + y.$3) / 2);
}

/// Leaning back: the hips forward, the chin up, blown up at the sky.
final _puffLean = _puff('vapePuffLean', 'Puff, lean back', 3.2, [
  (0.55, mixPose(_easy, _raise)),
  (0.85, _drawing(_freeHang, {'head': (6, 0, 0), 'lift': (-0.01, 0, 0)}, 0.8)),
  (1.3, _drawing(_freeHang, {'head': (2, 0, 0), 'lift': (-0.01, 0, 0)}, 1.2)),
  (
    1.55,
    mixPose(_wandLow, {
      'slide': (0, 0.08, 0),
      'lift': (-0.045, 0, 0),
      'spine': (-18, 0, 0),
      'chest': (-8, 0, 0),
      'neck': (-6, 0, 0),
      'head': (-20, 0, 0),
      'upperArmL': (16, 0, 14),
      'lowerArmL': (-12, 0, 0),
    }),
  ),
  (
    2.35,
    mixPose(_wandLow, {
      'slide': (0, 0.09, 0),
      'lift': (-0.05, 0, 0),
      'spine': (-20, 0, 0),
      'chest': (-9, 0, 0),
      'neck': (-6, 0, 0),
      'head': (-16, 4, 0),
      'upperArmL': (18, 0, 15),
      'lowerArmL': (-14, 0, 0),
    }),
  ),
]);

/// The B-boy stance: sat down low into a wide stance, the knees soft, the
/// shoulders turned side on (the wand's forward), the face kept ahead, the
/// free arm folded across the chest; a nod into the draw, then blown out
/// of the side of the mouth over the free shoulder.
Pose _bboy(double k) => {
  'lift': (-0.1 * k, 0, 0),
  'upperLegL': (-24 * k, 0, 15 * k),
  'upperLegR': (-24 * k, 0, -15 * k),
  'lowerLegL': (42 * k, 0, 0),
  'lowerLegR': (42 * k, 0, 0),
  'spine': (8 * k, 10 * k, 0),
  'chest': (4 * k, 14 * k, 0),
  'neck': (0, -10 * k, 0),
  'head': (0, -12 * k, 0),
};
const _armAcross = <String, (double, double, double)>{
  'upperArmL': (-52, 0, -4),
  'lowerArmL': (-112, 0, -40),
  'handL': (0, 0, 0),
};
final _puffStance = _puff('vapePuffStance', 'Puff, B-boy stance', 3.4, [
  (0.55, mixPose(_bboy(1), _raise, _armAcross)),
  (0.9, mixPose(_bboy(1), _drawing(_armAcross, {'head': (12, 0, 0)}, 0.8))),
  (1.3, mixPose(_bboy(1), _drawing(_armAcross, {'head': (6, 0, 0)}, 1.1))),
  (
    1.55,
    mixPose(_bboy(1), _wandLow, _armAcross, {
      'neck': (-4, 20, 0),
      'head': (-12, 28, 0),
    }),
  ),
  (
    2.4,
    mixPose(_bboy(1), _wandLow, _armAcross, {
      'neck': (-2, 16, 0),
      'head': (-6, 22, 0),
    }),
  ),
  (2.95, mixPose(_easy, _bboy(0.3))),
]);

/// Low on the heels: the hips down and back, the free fore arm over the
/// knee, the face up, blown out ahead.
Pose _low(double k) => {
  'lift': (-0.3 * k, 0, 0),
  'slide': (0, -0.16 * k, 0),
  'spine': (18 * k, 0, 0),
  'chest': (6 * k, 0, 0),
  'neck': (-8 * k, 0, 0),
  'head': (-14 * k, 0, 0),
};
const _overKnee = <String, (double, double, double)>{
  'upperArmL': (-40, 0, 14),
  'lowerArmL': (-34, 0, 0),
  'handL': (-10, 0, 0),
};
final _puffSquat = _puff('vapePuffSquat', 'Puff, low squat', 3.8, [
  (0.6, mixPose(_low(1), _raise, _overKnee)),
  (1.2, mixPose(_low(1), _drawing(_overKnee, {}, 0.8))),
  (1.6, mixPose(_low(1), _drawing(_overKnee, {}, 1.0))),
  (1.85, mixPose(_low(1), _wandLow, _overKnee, {'head': (-6, 0, 0)})),
  (2.7, mixPose(_low(1), _wandLow, _overKnee, {'head': (-2, 0, 0)})),
  (3.25, mixPose(_low(0.25), _easy)),
]);

/// Nodding to a beat: a bounce in the knees and a nod of the head and
/// the chest on every beat (0.3 s), the free hand out low keeping it; the
/// draw taken on it, then smoke rings blown, chin up.
Pose _beat(double down) => {
  'lift': (-0.04 * down, 0, 0),
  'spine': (4 * down, 0, 0),
  'chest': (6 * down, 0, 0),
  'neck': (6 * down, 0, 0),
  'head': (14 * down, 0, 0),
  'upperArmL': (-46 + 10 * down, 0, 16),
  'lowerArmL': (-52 - 16 * down, 0, 0),
  'handL': (-24 * down, 0, 0),
};
final _puffNod = _puff('vapePuffNod', 'Puff, nod to the beat', 3.3, [
  (0.15, mixPose(_easy, _beat(1))),
  (0.45, mixPose(_easy, _wandFore, _beat(0))),
  (0.6, _drawing({}, _beat(1), 0.4)),
  (0.75, _drawing({}, _beat(0), 0.6)),
  (0.9, _drawing({}, _beat(1), 0.8)),
  (1.05, _drawing({}, _beat(0), 0.9)),
  (1.2, _drawing({}, _beat(1), 1.0)),
  (1.35, _drawing({}, _beat(0), 1.1)),
  (1.5, mixPose(_wandLow, _beat(0), {'neck': (-4, 0, 0), 'head': (-14, 0, 0)})),
  (
    1.8,
    mixPose(_wandLow, _beat(0.7), {'neck': (-4, 0, 0), 'head': (-14, 0, 0)}),
  ),
  (2.1, mixPose(_wandLow, _beat(0), {'neck': (-4, 0, 0), 'head': (-12, 0, 0)})),
  (2.4, mixPose(_wandLow, _beat(1))),
  (2.7, mixPose(_easy, _beat(0))),
  (3.0, mixPose(_easy, _beat(0.6))),
]);

/// The free hand on the hip, the elbow well out.
const _onHip = <String, (double, double, double)>{
  'upperArmL': (14, 0, 52),
  'lowerArmL': (-92, 0, -46),
  'handL': (0, 0, 0),
};

/// The hip popped out on the wand's side, the free hand on the other hip,
/// the head tipped against it; blown up and over the wand's
/// shoulder, chin up.
Pose _hipPop(double k) => mixPose(onRight(1.6 * k), {
  // (the shoulders kept level: tipped over to the wand, the chest would
  // come under it as it leaves the lips)
  'spine': (0, 0, -2 * k),
  'chest': (0, 0, -4 * k),
  'neck': (0, 0, -4 * k),
  'head': (0, 0, -8 * k),
});
final _puffHip = _puff('vapePuffHip', 'Puff, hand on hip', 3.2, [
  (0.55, mixPose(_hipPop(1), _raise, _onHip)),
  (0.9, mixPose(_hipPop(1), _drawing(_onHip, {'head': (4, 0, 0)}, 0.8))),
  (1.3, mixPose(_hipPop(1), _drawing(_onHip, {'head': (2, 0, 0)}, 1.1))),
  (
    1.52,
    mixPose(_hipPop(1), _wandLow, _onHip, {
      'upperArmR': (0, 0, -10),
      'chest': (-4, -4, 0),
      'neck': (-6, -8, 0),
      'head': (-18, -12, 0),
    }),
  ),
  (
    2.4,
    mixPose(_hipPop(1), _wandLow, _onHip, {
      'chest': (-3, -3, 0),
      'neck': (-4, -6, 0),
      'head': (-10, -8, 0),
    }),
  ),
  (2.85, mixPose(_hipPop(0.3), _easy)),
]);

/// Rocking a two-step: the weight right over one foot then the other
/// every 0.4 s, the hips dropping through the middle, the shoulders
/// rolling and the head tipping with it, the free arm swinging.
Pose _rock(double side) =>
    mixPose(side >= 0 ? onRight(1.8 * side) : _onLeft(-1.8 * side), {
      'lift': (-0.035 * (1 - side.abs()), 0, 0),
      'chest': (0, 8 * side, 6 * side),
      'neck': (0, -4 * side, 0),
      'head': (0, -4 * side, -5 * side),
      'upperArmL': (-22 * side, 0, 10),
      'lowerArmL': (-30 - 10 * side, 0, 0),
    });
final _puffRock = _puff('vapePuffRock', 'Puff, two-step rock', 3.4, [
  (0.2, mixPose(_easy, _rock(1))),
  (0.4, mixPose(_easy, _rock(0))),
  (0.6, _drawing({}, _rock(-1), 0.4)),
  (0.8, _drawing({}, _rock(0), 0.6)),
  (1.0, _drawing({}, _rock(1), 0.8)),
  (1.2, _drawing({}, _rock(0), 1.0)),
  (1.4, mixPose(_wandLow, _rock(-1), {'head': (-6, 0, 0)})),
  (1.6, mixPose(_wandLow, _rock(0), {'head': (-6, 0, 0)})),
  (1.8, mixPose(_wandLow, _rock(1), {'head': (-4, 0, 0)})),
  (2.0, mixPose(_wandLow, _rock(0))),
  (2.2, mixPose(_wandLow, _rock(-1))),
  (2.4, mixPose(_wandLow, _rock(0))),
  (2.7, mixPose(_easy, _rock(1))),
  (3.05, mixPose(_easy, _rock(-0.4))),
]);

/// The free hand low behind the hip (in a back pocket).
const _pocket = <String, (double, double, double)>{
  'upperArmL': (16, 0, 12),
  'lowerArmL': (-34, 0, 0),
  'handL': (0, 0, 0),
};

/// Blown aside: the draw with the free hand in a back pocket, then the
/// head and shoulders turned right away to the free side and the cloud let
/// out that way, the free hand coming up to waft it off.
final _puffAside = _puff('vapePuffAside', 'Puff, blown aside', 3.2, [
  (0.55, mixPose(_easy, _raise, _pocket)),
  (0.9, _drawing(_pocket, {'head': (4, 0, 0)}, 0.8)),
  (1.3, _drawing(_pocket, {'head': (2, 0, 0)}, 1.1)),
  (
    1.62,
    mixPose(_wandLow, {
      'spine': (0, 10, 0),
      'chest': (0, 18, 0),
      'neck': (-4, 24, 0),
      'head': (-8, 30, 0),
      'upperArmL': (-50, 0, 30),
      'lowerArmL': (-56, 0, 0),
      'handL': (-10, 0, 0),
    }),
  ),
  (
    2.0,
    mixPose(_wandLow, {
      'spine': (0, 10, 0),
      'chest': (0, 18, 0),
      'neck': (-4, 24, 0),
      'head': (-6, 28, 0),
      'upperArmL': (-58, 0, 48),
      'lowerArmL': (-40, 0, 0),
      'handL': (-30, 0, 0),
    }),
  ),
  (
    2.4,
    mixPose(_wandLow, {
      'spine': (0, 8, 0),
      'chest': (0, 14, 0),
      'neck': (-2, 18, 0),
      'head': (-4, 22, 0),
      'upperArmL': (-44, 0, 34),
      'lowerArmL': (-60, 0, 0),
      'handL': (-10, 0, 0),
    }),
  ),
]);

/// At the sky: the deepest draw, the face turned right up and the cloud
/// let out lazily above, the free hand opening out.
final _puffSky = _puff('vapePuffSky', 'Puff, to the sky', 3.6, [
  (0.55, mixPose(_easy, _raise)),
  (1.0, _drawing(_freeHang, {'head': (4, 0, 0)}, 1.2)),
  (1.45, _drawing(_freeHang, {'head': (0, 0, 0)}, 1.6)),
  (
    1.75,
    mixPose(_wandLow, {
      'spine': (-6, 0, 0),
      'chest': (-10, 0, 0),
      'neck': (-14, 0, 0),
      'head': (-30, 0, 0),
      'upperArmL': (-16, 0, 34),
      'lowerArmL': (-30, 0, 0),
      'handL': (-20, 0, 0),
    }),
  ),
  (
    2.7,
    mixPose(_wandLow, {
      'spine': (-5, 0, 0),
      'chest': (-8, 0, 0),
      'neck': (-12, 0, 0),
      'head': (-26, 0, 0),
      'upperArmL': (-12, 0, 30),
      'lowerArmL': (-26, 0, 0),
      'handL': (-16, 0, 0),
    }),
  ),
]);

/// The vape moves, as played (a body's timing: moves_human.dart).
final List<Move> vapeMoves = [
  for (final m in [
    _vapeCast,
    _vapeCastBig,
    _vapeHeal,
    _vapeSummon,
    _vapeSummonGround,
    _vapeSummonRing,
    _puffLean,
    _puffStance,
    _puffSquat,
    _puffNod,
    _puffHip,
    _puffRock,
    _puffAside,
    _puffSky,
  ])
    humanMove(m),
];

/// A vape move's cues after its exhale: the ground summon's fog, rolling
/// out where its breath hits the ground ([at] 'ground': [groundAhead]
/// ahead of the feet).
const vapeMoreEvents = <String, List<Map<String, Object?>>>{
  'vapeSummonGround': [
    {'t': 2.4, 'effect': 'summon_fog', 'at': 'ground'},
  ],
};

/// The clip extras' effect cues of vape move [id] (none for another): at
/// the exhale, [VapeTiming.effect] blown from where [VapeTiming.at] says
/// along its `dir`; then [vapeMoreEvents].
List<Map<String, Object?>>? vapeEvents(String id) {
  final v = vapeTiming[id];
  if (v == null) return null;
  return [
    {'t': v.exhale, 'effect': v.effect, 'at': v.at, 'dir': v.dir},
    ...?vapeMoreEvents[id],
  ];
}
