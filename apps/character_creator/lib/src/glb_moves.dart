// The moves a character's .glb carries: each move baked for that very
// character as the stage plays it (buildClip, with the gear it carries:
// gearMove), 30 keys a second, as a named glTF animation. A game plays
// them by name (EXPORTS.md, Animations). The move files are only read.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

import 'brush_clips.dart';
import 'energy_clips.dart';
import 'moves/stack_track.dart' show settleStack, stackTracks;
import 'stack_export.dart' show StackKeys;
import 'held_props.dart' show clipProps, glbPropSet;
import 'move_fit.dart';
import 'move_fit_base.dart';
import 'moves/gear_moves.dart';
import 'moves/gear_state.dart';

export 'moves/gear_moves.dart' show Loadout, designLoadout, loadoutOf;
import 'moves/moves.dart';
import 'moves/moves_stick.dart' show stickDown, stickMoveIds;
import 'gun_clips.dart';
import 'moves/moves_gun.dart'
    show firstPersonOf, gunHolds, gunPlays, gunSolved, isGunReload;
import 'moves/moves_brush.dart'
    show brushMoveIds, brushPaint, brushPlays, brushSolved;
import 'moves/moves_jrpg.dart' show jrpgLimit;
import 'moves/hand_place.dart' show pocketedHands, wallContact;
import 'moves/moves_emotion.dart'
    show
        emotionPoses,
        moodOfMove,
        photoMirrorIds,
        photoPoseIds,
        photoSeat,
        photoTwin,
        photoWall;
import 'moves/moves_energy.dart' show energyUse;
import 'moves/fists.dart';
import 'moves/moves_everyday.dart'
    show everydayAll, everydayExtras, everydayFirstMove, everydayHandShapes;
import 'moves/moves_manners.dart' show mannerIds;
import 'moves/moves_limit.dart' show limitEvents;
import 'moves/moves_more.dart' show jumpTimings;
import 'moves/moves_walks.dart' show walkerExtras, walkerIds;
import 'moves/moves_running.dart';
import 'moves/moves_turning.dart' show turningIds, turningJoins, turningRates;
import 'moves/moves_remix.dart'
    show
        battleRoot,
        battleRootTurn,
        climbExtras,
        climbIds,
        fieldHands,
        fieldRoot,
        fieldRootTurn,
        platformExtras,
        platformGroups,
        rideExtras,
        rideIds,
        rigSpecs;
import 'moves/moves_vape.dart' show cuePoint, vapeEvents, vapeTiming;
import 'moves/rig.dart';
import 'moves/steady_arms.dart' show armJumpFit;
import 'moves/moves_crawl.dart';
import 'moves/moves_ground.dart';
import 'pose_export.dart';

/// Keys per second in the baked clips.
const glbClipFps = 30;

/// What a clip is for: the scene a game plays it in and its group there.
typedef ClipUse = ({String scene, String group});

ClipUse _b(String group) => (scene: 'battle', group: group);
ClipUse _f(String group) => (scene: 'field', group: group);

/// The moves a game needs, in file order: every JRPG battle move (idles,
/// attacks, magic, damage, guard and dodge, summons, victories, limit
/// breaks, going down) and the field moves (standing, walking and
/// running, jumps, gestures and talking, world life). The dances are left
/// out (the "all moves" export has them).
final Map<String, ClipUse> gameClips = {
  // ---- battle
  gearStanceId: _b('showcase'),
  'battleEnter': _b('enter'),
  'battleIdle': _b('idle'),
  'battleIdleHigh': _b('idle'),
  'battleIdleEase': _b('idle'),
  'idleRap': _b('idle'),
  'idleBounce': _b('idle'),
  'idleScratch': _b('idle'),
  'idleTwoStep': _b('idle'),
  'swordStance': _b('idle'),
  'stepForward': _b('step'),
  'stepBack': _b('step'),
  'attack': _b('attack'),
  'special': _b('attack'),
  'swordCut': _b('attack'),
  'punch': _b('attack'),
  'kick': _b('attack'),
  // (moves_kicks.dart)
  'kickSnap': _b('attack'),
  'kickFront': _b('attack'),
  'kickHighRound': _b('attack'),
  'kickSpinBack': _b('attack'),
  'kickSpinHigh': _b('attack'),
  'kickSideDouble': _b('attack'),
  'kickLowFlurry': _b('attack'),
  'kickJump': _b('attack'),
  'kickKungFu': _b('attack'),
  'kickHandstand': _b('attack'),
  'kickPunt': _b('attack'),
  // (moves_boxing.dart)
  'boxBounce': _b('idle'),
  'boxShuffle': _b('idle'),
  'boxJab': _b('attack'),
  'boxHook': _b('attack'),
  'boxDuck': _b('dodge'),
  'boxKnees': _b('attack'),
  'boxCover': _b('guard'),
  'castMagic': _b('magic'),
  'defendMagic': _b('magic'),
  'heal': _b('magic'),
  'castChant': _b('magic'),
  // (energy attacks, bare hands: moves_energy.dart, energy_clips.dart)
  for (final id in energyUse.keys) id: _b('energy'),
  // (vape magic: a vape wand's export only)
  'vapeCast': _b('magic'),
  'vapeCastBig': _b('magic'),
  'vapeHeal': _b('magic'),
  'vapeSummon': _b('summon'),
  'vapeSummonGround': _b('summon'),
  'vapeSummonRing': _b('summon'),
  'vapePuffLean': _b('idle'),
  'vapePuffStance': _b('idle'),
  'vapePuffNod': _b('idle'),
  'vapePuffHip': _b('idle'),
  'vapePuffRock': _b('idle'),
  'vapePuffAside': _b('idle'),
  'vapePuffSky': _b('idle'),
  // (paintbrush moves: a brush's export only; moves_brush.dart)
  for (final id in brushMoveIds) id: _b('paint'),
  // (with a gun in the hand only: moves_gun.dart)
  for (final id in gunHolds.keys) id: _b('gun'),
  'throwItem': _b('item'),
  'useItem': _b('item'),
  'hit': _b('damage'),
  'hitHeavy': _b('damage'),
  'hurt': _b('damage'),
  'knockedBack': _b('knockback'),
  'guard': _b('guard'),
  'dodgeStep': _b('dodge'),
  'dodgeSlide': _b('dodge'),
  'summon': _b('summon'),
  'summonShimmy': _b('summon'),
  'confused': _b('status'),
  'poisoned': _b('status'),
  'dozing': _b('status'),
  'lowHealth': _b('status'),
  'stunned': _b('status'),
  'petrified': _b('status'),
  'berserk': _b('status'),
  'victory': _b('victory'),
  'victoryClap': _b('victory'),
  'victoryDance': _b('victory'),
  'victoryDanceSword': _b('victory'),
  'victoryRap': _b('victory'),
  'victoryRapSword': _b('victory'),
  'victoryMic': _b('victory'),
  for (final m in jrpgLimit) m.id: _b('limit'),
  'ko': _b('down'),
  'koLying': _b('down'),
  'dead': _b('down'),
  'revive': _b('down'),
  'flee': _b('flee'),
  'fleeRun': _b('flee'),
  // ---- field
  'selectIdle': _f('idle'),
  'idle': _f('idle'),
  'idleLong': _f('idle'),
  'fidget': _f('idle'),
  'walk': _f('locomotion'),
  'run': _f('locomotion'),
  'walkBack': _f('locomotion'),
  // ---- older people (moves_elder.dart)
  'elderIdle': _f('idle'),
  'elderWalk': _f('locomotion'),
  // ---- round a curve, and back (moves_turning.dart)
  for (final id in turningIds) id: _f('locomotion'),
  for (final id in groundIds)
    id: _f(groundStands.containsKey(id) ? 'idle' : 'locomotion'),
  for (final id in crawlIds) id: _f('locomotion'),
  for (final id in runningIds) id: _f('locomotion'),
  for (final id in walkerIds) id: _f('locomotion'),
  // ---- goofy walks (moves_goofy.dart)
  'walkLoose': _f('locomotion'),
  'walkHeadBack': _f('locomotion'),
  'walkStomp': _f('locomotion'),
  'walkCool': _f('locomotion'),
  'walkPunch': _f('locomotion'),
  'walkBouncy': _f('locomotion'),
  'walkFling': _f('locomotion'),
  'walkPocket': _f('locomotion'),
  // ---- falls (moves_falls.dart)
  'fallBackSplash': _f('fall'),
  'fallKneesHands': _f('fall'),
  'fallBuckle': _f('fall'),
  'fallDiveOver': _f('fall'),
  'fallCurlUp': _f('fall'),
  'fallWornOut': _f('fall'),
  'fallTripReach': _f('fall'),
  'fallBellySlide': _f('fall'),
  'fallFaceFirst': _f('fall'),
  'fallSlipGetUp': _f('fall'),
  'fallSlipFeetUp': _f('fall'),
  'fallCollapse': _f('fall'),
  'fallDespair': _f('fall'),
  'fallThrownBack': _f('fall'),
  'offBalance': _f('fall'),
  'skyDive': _f('fall'),
  // ---- celebration jumps (moves_cheers.dart)
  'cheerWideJump': _f('cheer'),
  'cheerWaveHop': _f('cheer'),
  'cheerClaspHop': _f('cheer'),
  'cheerHeelJump': _f('cheer'),
  'cheerFists': _f('cheer'),
  'cheerOneArm': _f('cheer'),
  'cheerFloatHop': _f('cheer'),
  'cheerFlip': _f('cheer'),
  'cheerPrance': _f('cheer'),
  'cheerBunnyHop': _f('cheer'),
  'cheerBigLeap': _f('cheer'),
  'cheerTwirl': _f('cheer'),
  // (with a walking stick in the hand only: moves_stick.dart)
  'stickLean': _f('idle'),
  'stickWalk': _f('locomotion'),
  'runStop': _f('locomotion'),
  'push': _f('locomotion'),
  'pull': _f('locomotion'),
  'strafeLeft': _f('locomotion'),
  'strafeRight': _f('locomotion'),
  'ladderClimb': _f('locomotion'),
  'ladderClimbTop': _f('locomotion'),
  'turnLeft': _f('turn'),
  'turnRight': _f('turn'),
  'turnAround': _f('turn'),
  'jump': _f('jump'),
  'jumpBack': _f('jump'),
  'fall': _f('jump'),
  'land': _f('jump'),
  'jumpBig': _f('jump'),
  'jumpBigForward': _f('jump'),
  'joyHop': _f('jump'),
  'talk': _f('talk'),
  'nod': _f('talk'),
  'shake': _f('talk'),
  'shrug': _f('talk'),
  'think': _f('talk'),
  'point': _f('talk'),
  'wave': _f('gesture'),
  'bigWave': _f('gesture'),
  'cheer': _f('gesture'),
  'clap': _f('gesture'),
  'fistPump': _f('gesture'),
  'bowSmall': _f('gesture'),
  'bow': _f('gesture'),
  'bowDeep': _f('gesture'),
  // (moves_gestures.dart)
  'gestThumbsUp': _f('gesture'),
  'gestConfetti': _f('gesture'),
  'gestHipSwing': _f('gesture'),
  'gestSalute': _f('gesture'),
  'gestPerfect': _f('gesture'),
  'gestShyFingers': _f('gesture'),
  'gestBeckon': _f('gesture'),
  'gestWatching': _f('gesture'),
  'gestShoulderRoll': _f('gesture'),
  'gestPalmTap': _f('gesture'),
  'gestSnapStick': _f('gesture'),
  'gestThroat': _f('gesture'),
  'gestFistChin': _f('gesture'),
  'gestPalmsUp': _f('gesture'),
  // (moves_swagger.dart)
  'swagHighStep': _f('gesture'),
  'swagCollar': _f('gesture'),
  'swagShades': _f('gesture'),
  'swagTense': _f('gesture'),
  'swagFistPoint': _f('gesture'),
  'swagArmChop': _f('gesture'),
  'swagHopOut': _f('gesture'),
  'swagFoldAway': _f('gesture'),
  'swagArmsUp': _f('gesture'),
  // (moves_drama.dart)
  'dramaHideFace': _f('gesture'),
  'dramaHips': _f('gesture'),
  'dramaHandPlay': _f('gesture'),
  'dramaFinger': _f('gesture'),
  'dramaHairBounce': _f('gesture'),
  'dramaLaugh': _f('gesture'),
  'dramaScream': _f('gesture'),
  'dramaCartwheel': _f('gesture'),
  'dramaSplits': _f('gesture'),
  'dramaNails': _f('gesture'),
  'dramaWhat': _f('gesture'),
  'dramaPhone': _f('gesture'),
  'dramaHairFlick': _f('gesture'),
  'dramaHairToss': _f('gesture'),
  'dramaComeHere': _f('gesture'),
  'dramaPresent': _f('gesture'),
  // (moves_party.dart)
  'partyStomp': _f('gesture'),
  'partyCheer': _f('gesture'),
  'partySharp': _f('gesture'),
  'partyHeadHands': _f('gesture'),
  'partyWide': _f('gesture'),
  'partyStageSing': _f('gesture'),
  'partyCrawl': _f('gesture'),
  for (final id in mannerIds) id: _f('manners'),
  // ---- a body pose for every mood (moves_emotion.dart)
  for (final m in emotionPoses) m.id: _f('emotion'),
  // ---- model poses (moves_photo.dart); their mirrored twins go in
  // with "all moves" (clip extras `twin`)
  for (final id in photoPoseIds)
    if (!photoMirrorIds.contains(id)) id: _f('pose'),
  'taunt': _f('emote'),
  'angryFists': _f('emote'),
  'startled': _f('emote'),
  'shyTwist': _f('emote'),
  'sad': _f('emote'),
  'sadKneel': _f('emote'),
  'lookAround': _f('world'),
  'inspect': _f('world'),
  'openChest': _f('world'),
  'pickUp': _f('world'),
  'leanWall': _f('world'),
  'doorOpen': _f('world'),
  'doorPull': _f('world'),
  'ledgeClimbUp': _f('world'),
  for (final id in climbIds)
    id: _f(id.startsWith('ledge') ? 'world' : 'locomotion'),
  for (final e in platformGroups.entries) e.key: _f(e.value),
  'giveItem': _f('world'),
  'receiveItem': _f('world'),
  'drinkPotion': _f('item'),
  'sit': _f('rest'),
  'standUp': _f('rest'),
  'sitChair': _f('rest'),
  'standFromChair': _f('rest'),
  'kneel': _f('rest'),
  'crouch': _f('rest'),
  'sleep': _f('rest'),
  'lie': _f('rest'),
  'getUp': _f('rest'),
  // ---- everyday life (moves_everyday.dart: at a counter, on a sofa, in
  // bed, at work, with things)
  for (final e in everydayAll) e.id: _f(e.group),
  // ---- riding a board (moves_ride.dart: a clip set per stance class)
  for (final id in rideIds) id: _f('ride'),
};

/// The clip name of move [moveId] posed for [loadout] (none: as carried).
String clipName(String moveId, [Loadout? loadout]) =>
    loadout == null ? moveId : '$moveId@${loadout.name}';

/// What [id] is for: the game set's own entry; a model pose's mirrored
/// twin (only in the "all moves" file) is a pose like the one it mirrors.
ClipUse? clipUse(String id) =>
    gameClips[id] ??
    (photoMirrorIds.contains(id)
        ? _f('pose')
        : firstPersonOf.containsKey(id) || everydayFirstMove(id) != null
        ? _b('firstPerson')
        : null);

/// The move ids an export carries ([all]: every human move, dances too);
/// vape magic only for a vape wand's [loadout]; the paintbrush moves only
/// with a brush in the right hand ([brush]: its size class), those for
/// its size; the walking stick's only with one there ([stick]), a gun's
/// with that [gun].
List<String> glbMoveIds({
  bool all = false,
  Loadout? loadout,
  BrushSize? brush,
  bool stick = false,
  GunInfo? gun,
}) => [
  for (final id in [
    ...gameClips.keys.where((id) => moveById(id) != null),
    if (all)
      for (final m in movesFor('human'))
        if (!gameClips.containsKey(m.id)) m.id,
  ])
    if ((!vapeTiming.containsKey(id) || loadout == Loadout.vape) &&
        (!brushPaint.containsKey(id) || brushPlays(id, brush)) &&
        (!gunHolds.containsKey(id) || gunPlays(id, gun)) &&
        (stick || !stickMoveIds.contains(id)))
      id,
];

/// Where the wall of a leaning pose stands for [rig]: the side of the
/// body it is on, the plane `x = <x>` in the character's own space (+x
/// is its left; it faces +z, so the wall runs along the way it faces),
/// and how high up the body touches it.
Map<String, Object?> _wall(Character rig, AnimationClip clip, String side) {
  final at = wallContact(rig.root, rig.joints, clip, side);
  restPose(rig);
  return {
    'side': side == 'L' ? 'left' : 'right',
    'x': _r(at.x),
    'touchHeight': _r(at.y),
  };
}

/// A skeleton of [model]'s joints (as instantiateFacet builds them,
/// without the meshes and pages) for the moves to be played on;
/// [skinned]: with the model's parts skinned on it exactly as the stage
/// has them (`skin:<part>`, no pictures: character_kit's
/// [facetPartSkin], so the legs bend round the knees and the long clothes
/// hang as there), for the moves that give the arms room from the body
/// and fit the hands, the head and the knees to the figure's own shape
/// (every move: spacing.dart, hand_place.dart). [rightHand]: the gear in
/// the right fist, placed as the stage's `attachWeapon` holds it (a vape
/// wand brought to the lips is measured by its own mouthpiece).
Character facetRig(
  FacetModel model, {
  bool skinned = false,
  WeaponModel? rightHand,
}) {
  const parents = {
    'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'head': 'neck', //
    'upperArmL': 'chest', 'lowerArmL': 'upperArmL', 'handL': 'lowerArmL',
    'upperArmR': 'chest', 'lowerArmR': 'upperArmR', 'handR': 'lowerArmR',
    'upperLegL': 'hips', 'lowerLegL': 'upperLegL', 'footL': 'lowerLegL',
    'upperLegR': 'hips', 'lowerLegR': 'upperLegR', 'footR': 'lowerLegR',
  };
  final at = model.bindJoints;
  final root = Node(name: 'actor');
  noteFigure(root, model.spec);
  final joints = <String, Node>{};
  for (final name in facetJoints) {
    final up = parents[name];
    final n = Node(
      name: name,
      position: up == null ? at[name]! : at[name]! - at[up]!,
    );
    (up == null ? root : joints[up]!).add(n);
    joints[name] = n;
  }
  if (skinned) {
    // (the leg bends, a tail's hinge and the cloth bones: cloth.dart)
    final cloth = facetClothState(model, joints);
    for (final e in model.parts.entries) {
      final fm = e.value;
      final mesh = Mesh(
        positions: Float32List.fromList(fm.mesh.positions),
        normals: Float32List.fromList(fm.mesh.normals),
        uvs: fm.mesh.uvs,
        indices: fm.mesh.indices,
      );
      root.add(
        Node(name: 'skin:${e.key}', mesh: mesh)
          ..skin = facetPartSkin(model, e.key, mesh, cloth),
      );
    }
  }
  if (rightHand != null && rightHand.type.carry == WeaponCarry.rightHand) {
    // (as attachWeapon puts it in the fist)
    joints['handR']!.add(
      Node(
        name: 'weapon ${rightHand.type.id}',
        mesh: rightHand.mesh,
        position: swordGripOffset(model.spec),
        scale: heldScale(model.spec, rightHand.type.kind),
        rotation: Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat),
      ),
    );
  }
  final rig = Character(
    'human',
    root,
    joints,
    const {},
    model.spec.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  rigSpecs[rig] = model.spec;
  return rig;
}

/// How [model]'s joints are turned in an export when no clip plays: as it is
/// made, but with a vape wand in its right hand ([rightHand]) the arm out as
/// far as the wand needs to hang clear of the hip and the leg
/// ([standingArms]). For `exportFacetGlb`'s `stand`.
Map<String, Quaternion> glbStand(FacetModel model, WeaponModel? rightHand) =>
    rightHand?.type.kind != WeaponKind.vape
    ? const {}
    : standingArms(facetRig(model, skinned: true, rightHand: rightHand));

final _fitBodies = Expando<MoveFitBody>();

/// What measures how the moves fit [rig] (move_fit.dart), standing as
/// the idle starts; null for a rig without its skins.
MoveFitBody? _fitBody(Character rig) {
  final had = _fitBodies[rig];
  if (had != null) return had;
  if (!rig.root.children.any((n) => n.skin != null)) return null;
  restPose(rig);
  buildClip(moveById('idle')!, rig).apply(0);
  final body = MoveFitBody(rig.root, size: rig.hipsY / rig.liftRef, step: 0.03);
  body.rest = body.measure();
  restPose(rig);
  return _fitBodies[rig] = body;
}

/// Move [id] baked for [rig] as the stage plays it with a [sword] in the
/// right hand and a [shield] on the left fore arm, for [loadout] (by
/// default that of the sword and the shield) ([use]: its group). [named]:
/// the clip is the loadout's variant, named `<id>@<loadout>`. [bigRight]
/// and [bigLeft]: how oversized the carried gear is ([carriedBigness]):
/// held that much further out, as the stage holds it. [settle]: a last
/// word on the clip as built for this figure, before anything is read off
/// it (the realistic bodies' [keptOnFloor]). [ready]: the move as this
/// figure plays it, before it is built; [handChanges]: when a hand takes
/// another shape as it plays (both for figures whose hands close by
/// swapping shapes, not by being squashed: realistic_moves.dart).
FacetClip bakeGlbClip(
  String id,
  Character rig, {
  bool sword = false,
  bool shield = false,
  ClipUse? use,
  Loadout? loadout,
  bool named = false,
  double bigRight = 0,
  double bigLeft = 0,
  Map<String, String>? handShapes,
  AnimationClip Function(AnimationClip clip)? settle,
  Move Function(Move move)? ready,
  List<HandChange> handChanges = const [],
}) {
  final geared = gearMove(
    moveById(id)!,
    sword: sword,
    shield: shield,
    loadout: loadout,
    bigRight: bigRight,
    bigLeft: bigLeft,
  );
  final m = ready?.call(geared) ?? geared;
  final built = buildClip(m, rig);
  final clip = settle?.call(built) ?? built;
  final d = m.duration;
  final times = <double>[
    for (var k = 0; k / glbClipFps < d - 1e-6; k++) k / glbClipFps,
    d,
  ];
  final n = times.length;
  final rot = {for (final j in facetJoints) j: Float32List(n * 4)};
  final hips = Float32List(n * 3);
  final scale = {
    for (final j in ['handL', 'handR']) j: Float32List(n * 3),
  };
  final prev = <String, Quaternion>{};
  // A strapped shield's turn on `shield_L` (about its X), as the stage's
  // Weapon._settle turns it so it stays the right way up.
  final shieldTurn = Float32List(n * 4);
  var turn = 0.0;
  // A field move that moves the root: the feet, frame by frame, to time
  // the floor going by under a planted foot.
  final rootKind = fieldRoot[id] ?? battleRoot[id];
  final handsAt = fieldHands[id];
  final feet = <String, List<Vector3>>{};
  final hands = <String, List<Vector3>>{};
  // (an energy move: where its attack starts, key by key)
  final energy = EnergyOriginTrack.of(
    id,
    rig,
    n,
    loadout ?? loadoutOf(sword: sword, shield: shield),
  );
  // (a brush move: where the brush's tip is, key by key)
  final paint = BrushPaintTrack.of(
    id,
    rig,
    times,
    loadout ?? loadoutOf(sword: sword, shield: shield),
    brushSolved[built],
  );
  // (two monitors carried: where each is, key by key)
  if (!identical(clip, built)) stackTracks[clip] = stackTracks[built];
  settleStack(rig.root, clip);
  final stack = StackKeys.of(clip, rig, n);
  // (a gun's move: where the gun points, key by key)
  final gun = GunTrack.of(id, rig, times, gunSolved[built]);
  for (var k = 0; k < n; k++) {
    restPose(rig);
    // (A looping clip wraps to its start at its end: stop just short.)
    clip.apply(k == n - 1 ? d - 1e-7 : times[k]);
    for (final j in facetJoints) {
      final q = Quaternion.copy(rig.joints[j]!.rotation)..normalize();
      final p = prev[j];
      if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
        q
          ..x = -q.x
          ..y = -q.y
          ..z = -q.z
          ..w = -q.w;
      }
      prev[j] = q;
      rot[j]!.setAll(k * 4, [q.x, q.y, q.z, q.w]);
    }
    var arm = Quaternion.identity();
    for (final j in shieldArmChain) {
      arm = arm * rig.joints[j]!.rotation;
    }
    // (World up in the fore arm's axes, as the stage's world matrix
    // gives it.)
    final up = (arm..normalize()).asRotationMatrix().transposed().transform(
      Vector3(0, 1, 0),
    );
    if (up.y * up.y + up.z * up.z > 0.04) {
      var t = math.atan2(up.z, up.y);
      while (t - turn > math.pi) {
        t -= 2 * math.pi;
      }
      while (t - turn < -math.pi) {
        t += 2 * math.pi;
      }
      turn = t;
    }
    final st = Quaternion.axisAngle(Vector3(1, 0, 0), turn);
    shieldTurn.setAll(k * 4, [st.x, st.y, st.z, st.w]);
    final h = rig.joints['hips']!.position;
    hips.setAll(k * 3, [h.x, h.y, h.z]);
    energy?.sample(k, times[k]);
    paint?.sample(k, times[k]);
    gun?.sample(k, times[k]);
    stack?.sample(k, times[k]);
    if (rootKind != null || handsAt != null) {
      rig.root.visit(Matrix4.identity(), (nd, w) {
        if (nd.name == 'footL' || nd.name == 'footR') {
          (feet[nd.name] ??= []).add(w.getTranslation());
        } else if (nd.name == 'handL' || nd.name == 'handR') {
          (hands[nd.name] ??= []).add(w.getTranslation());
        }
      });
    }
    for (final e in scale.entries) {
      final s = rig.joints[e.key]!.scale;
      e.value.setAll(k * 3, [s.x, s.y, s.z]);
    }
  }
  restPose(rig);
  // (Only a hand that closes into a fist keys its scale.)
  scale.removeWhere((_, v) => v.every((x) => (x - 1).abs() < 1e-6));
  final jt = jumpTimings[id];
  final size = rig.hipsY / rig.liftRef;
  final events =
      energy?.events ??
      paint?.events ??
      gun?.events ??
      vapeEvents(m.id) ??
      blowEvents(id) ??
      limitEvents(id, loadout ?? loadoutOf(sword: sword, shield: shield));
  // How it fits this body (EXPORTS.md, Fit markers: `fitMarkers.moves`):
  // measured on the stage's own skins, against the base bodies.
  final fitBody = _fitBody(rig);
  final lo = loadout ?? loadoutOf(sword: sword, shield: shield);
  final fit = fitBody == null
      ? null
      : moveFitExtras(
          measureClipFit(fitBody, d, (t) {
            restPose(rig);
            clip.apply(math.min(t, d - 1e-7));
          }, pocketed: pocketedHands[clip] ?? const {}),
          rig.hipsY / rig.liftRef,
          moveFitBase['$id@${lo.name}'] ?? moveFitBase[id],
        );
  restPose(rig);
  return FacetClip(
    name: clipName(id, named ? loadout : null),
    times: Float32List.fromList(times),
    rotations: rot,
    hips: hips,
    scales: scale,
    attachRotations: {
      'shield_L': shieldTurn,
      if (energy != null) facetEnergyOriginNode: energy.rotations,
      ...?stack?.turns,
    },
    attachTranslations: {
      if (energy != null) facetEnergyOriginNode: energy.translations,
      ...?stack?.places,
    },
    extras: {
      'fit': ?fit,
      // An energy attack's clip (EXPORTS.md "Energy attacks"): its
      // origin, its times and whether it fits this character.
      if (energy != null) 'energy': energy.extras,
      // A paintbrush move's clip (EXPORTS.md "Paintbrush moves"): the
      // marks it paints, where the tip is, whether it fits.
      if (paint != null) 'paint': paint.extras,
      // A gun's move (EXPORTS.md "Gun moves"): its shots, how the gun's
      // own parts move in it, whether it fits.
      if (gun != null) 'gun': gun.extras,
      // Two monitors carried (EXPORTS.md "Carrying a stack"): their nodes,
      // when they are let go and how they fly, whether they fit.
      'stack': ?stack?.extras,
      'moveId': id,
      'label': m.label,
      'loop': m.loop,
      if (id == 'battleIdle') 'role': 'battleIdle',
      if (id == gearStanceId) 'role': 'showcase',
      // The mood the move carries (moves_emotion.dart): its face
      // textures (EXPORTS.md "Faces").
      if (moodOfMove(id) case final mood?) ...{
        'mood': mood.name,
        'face': 'mood_${mood.name}',
        'faceTalk': 'mood_${mood.name}_talk',
      },
      // Held props (held_props.dart, EXPORTS.md "Props"): which, on which
      // attach node, and when it is in the hand.
      'props': ?clipProps(id),
      // A pose that leans on a wall (moves_photo.dart): where the wall
      // stands for this character (EXPORTS.md "Model poses").
      if (photoWall[id] case final side?) 'wall': _wall(rig, clip, side),
      // A one-sided model pose's mirrored twin (in the "all moves" file).
      'twin': ?photoTwin[id],
      // A pose that sits on the floor.
      if (photoSeat.containsKey(id)) 'onFloor': true,
      // Cues (a vape spell's cloud at the exhale; a limit break's hits
      // and smoke): EXPORTS.md.
      if (events != null)
        'events': [
          for (final e in events)
            {
              ...e,
              if (cuePoint(e['at'] as String?, rig) case final o?)
                'offset': [_r(o.x), _r(o.y), _r(o.z)],
            },
        ],
      'duration': _r(d),
      'fps': glbClipFps,
      'scene': use?.scene ?? 'dance',
      'group': use?.group ?? 'dance',
      'weaponClass': weaponClass(id).name,
      'loadout': named ? loadout!.name : 'asCarried',
      // The hand shapes it is posed for (the file's extras.hands): a hand
      // that holds a prop is a fist while it does.
      'hands': {
        ...clipHands(
          id,
          handShapes ??
              loadoutHands(loadout ?? loadoutOf(sword: sword, shield: shield)),
        ),
        // (an everyday move's hand round what it holds)
        ...everydayHandShapes(id),
        // (the left fist on a staff brush's second grip)
        if (paint != null && paint.two) 'L': HandShape.fist.name,
        // (and on a gun)
        if (gun != null && gun.leftOn && !isGunReload(id))
          'L': HandShape.fist.name,
      },
      // (A hand that opens or closes on the way: when, and to what.)
      if (handChanges.isNotEmpty)
        'handChanges': [
          for (final h in handChanges)
            {'at': _r(h.at), 'hand': h.hand, 'shape': h.shape},
        ],
      // What it expects on which attach node (a game attaches the gear's
      // own .glb there; none: bare hands).
      'carry': loadoutCarry(
        loadout ?? loadoutOf(sword: sword, shield: shield),
        sword: sword,
        shield: shield,
      ),
      'gear': gearState(id, loadout ?? loadoutOf(sword: sword, shield: shield)),
      // (whether it could stay in the hands, whatever our stage does)
      if ((loadout ?? loadoutOf(sword: sword, shield: shield)) case final l
          when l != Loadout.unarmed)
        'gearCan': gearCan(id, l) ? 'held' : 'stowed',
      if (jt != null)
        'jump': {
          'takeOff': jt.takeOff,
          'apex': jt.apex,
          'land': jt.land,
          'end': jt.end,
          'height': _r(jt.height * size),
          // In place: the game moves the root this far (+Z) in the air.
          'distance': jt.distance,
        },
      // Root motion (EXPORTS.md): a loop on the spot moves the root at
      // `rootSpeed` (m/s along +Z; back is negative); a turn or a skid
      // moves the body itself, and the root takes `rootOffset` ([x, z]
      // metres in the clip's start axes) and `rootTurnDegrees` (+ left)
      // at its end; a seat says where the hips sit.
      if (rootKind == 'speed') 'rootSpeed': _r(floorSpeed(feet, times)),
      // (Round a curve: that far along +Z each second, turning
      // `rootTurnRate` degrees, + to the left, as it goes.)
      if (rootKind == 'arc') ...{
        'rootSpeed': _r(
          floorSpeed(feet, times, turning: turningRates[id]! / 180 * math.pi),
        ),
        'rootTurnRate': turningRates[id]!,
      },
      // (On a slope or stairs: `rootSpeed` along and `rootClimb` up.)
      if (rootKind == 'ground') ...groundExtras(id, legSizeOf(rig)),
      if (turningJoins[id] case final join?) ...{
        'from': {'clip': join.from.$1, 'at': join.from.$2},
        'next': {'clip': join.next.$1, 'at': join.next.$2},
      },
      if (rootKind == 'end' || rootKind == 'seat')
        (rootKind == 'seat' ? 'seatOffset' : 'rootOffset'): [
          _r(hips[(n - 1) * 3] - hips[0]),
          _r(hips[(n - 1) * 3 + 2] - hips[2]),
        ],
      if (rootKind == 'end')
        'rootTurnDegrees': fieldRootTurn[id] ?? battleRootTurn[id] ?? 0,
      // Sideways: `rootSpeed` along `rootDir` ([x, z], +X her left); a
      // ladder: `rootClimb` (m/s up), timed off a foot on a rung; a ledge:
      // where she stands at the end, `rootOffset` and `rootRise` (up).
      if (rootKind == 'side')
        ...() {
          final v = floorSpeed(feet, times, sideways: true);
          return {
            'rootSpeed': _r(v.abs()),
            'rootDir': [v < 0 ? -1 : 1, 0],
          };
        }(),
      if (rootKind == 'climb') 'rootClimb': _r(climbSpeed(feet, times)),
      // Climbing and ledges: the grip, and how the root goes.
      ...?climbExtras(id, clip, rig.hipsY),
      // Platformer moves: what comes before and after, the wall, the
      // water, the bar, and how the root goes.
      ...?platformExtras(id, clip, rig),
      ...?crawlExtras(id, rig),
      ...?runningExtras(id),
      ...?walkerExtras(id),
      // Riding a board: the stance class, where the soles stand on the
      // deck (`rideFeet`), a push's speed, an ollie's deck track.
      ...?rideExtras(clip, times),
      // Everyday life: the furniture the move is played at and what the
      // hands hold (EXPORTS.md "Everyday moves").
      ...?everydayExtras(id, rig),
      // An arm that still jumps on this body (EXPORTS.md `armFit`).
      'armFit': ?armJumpFit(id, rig),
      if (rootKind == 'ledge') ...{
        'rootOffset': [_r(hips[(n - 1) * 3]), _r(hips[(n - 1) * 3 + 2])],
        'rootRise': _r(hips[(n - 1) * 3 + 1] - rig.hipsY),
      },
      // A hand on a door's handle, or an item passed between two (both
      // clips hand it over at `handoffAt`): where the wrist is (metres
      // from the root, the clip's start axes).
      if (handsAt != null)
        ...() {
          final (at, which) = handsAt;
          var k = 0;
          while (k + 1 < n && times[k + 1] <= at + 1e-6) {
            k++;
          }
          final mid = Vector3.zero();
          for (final h in which) {
            mid.add(hands[h]![k]);
          }
          mid.scale(1 / which.length);
          final point = [_r(mid.x), _r(mid.y), _r(mid.z)];
          return id.startsWith('door')
              ? {'handleAt': point}
              : {'handoffAt': at, 'handoffPoint': point};
        }(),
    },
  );
}

/// The speed (m/s, + ahead) the floor goes back under a planted foot:
/// over the frames where a foot is flat on the floor (within 4 mm of its
/// lowest), how fast it goes back, both feet averaged.
/// [sideways]: along X (+ to her left) instead. [turning]: radians a second
/// the root turns (+ left) meanwhile, which a foot out to the side feels.
double floorSpeed(
  Map<String, List<Vector3>> feet,
  List<double> times, {
  bool sideways = false,
  double turning = 0,
}) {
  var sum = 0.0, span = 0.0;
  for (final f in feet.values) {
    final low = f.map((p) => p.y).reduce(math.min);
    for (var k = 0; k + 1 < f.length; k++) {
      if (f[k].y > low + 0.004 || f[k + 1].y > low + 0.004) continue;
      sum += sideways ? f[k].x - f[k + 1].x : f[k].z - f[k + 1].z;
      sum += turning * (f[k].x + f[k + 1].x) / 2 * (times[k + 1] - times[k]);
      span += times[k + 1] - times[k];
    }
  }
  return span > 0 ? sum / span : 0;
}

/// The speed (m/s, up) the root climbs a ladder at: how fast a foot on a
/// rung goes down (over the frames it goes down), both feet averaged.
double climbSpeed(Map<String, List<Vector3>> feet, List<double> times) {
  var sum = 0.0, span = 0.0;
  for (final f in feet.values) {
    for (var k = 0; k + 1 < f.length; k++) {
      final dy = f[k].y - f[k + 1].y;
      if (dy <= 1e-5) continue;
      sum += dy;
      span += times[k + 1] - times[k];
    }
  }
  return span > 0 ? sum / span : 0;
}

/// The joints from the hips down to the shield's fore arm.
const shieldArmChain = ['hips', 'spine', 'chest', 'upperArmL', 'lowerArmL'];

double _r(double v) => (v * 10000).round() / 10000;

/// A hand (`L`, `R`) taking another shape [at] seconds into a clip.
typedef HandChange = ({double at, String hand, String shape});

/// The hand shapes (`L`, `R`: [HandShape] names) loadout [l] holds its
/// gear with: a sword in a fist, a vape wand in the cup hand, the rest open.
Map<String, String> loadoutHands(Loadout l) => {
  'L': (l == Loadout.dualSword ? HandShape.fist : HandShape.open).name,
  'R': switch (l) {
    Loadout.unarmed => HandShape.open,
    Loadout.vape => HandShape.cup,
    _ => HandShape.fist,
  }.name,
};

/// [hands] for move [id]: a hand that holds one of its props a fist. (A
/// shape's old name comes out as what it is now: [HandShape.named].)
Map<String, String> clipHands(String id, Map<String, String> hands) => {
  for (final e in hands.entries)
    e.key: switch (HandShape.named(e.value)) {
      HandShape.open || HandShape.relaxed when moveHand(id, e.key) != null =>
        moveHand(id, e.key)!,
      final shape => shape.name,
    },
  for (final p in clipProps(id) ?? const <Map<String, Object?>>[])
    // (Two monitors lie on open hands.)
    if (p['hand'] != 'both')
      (p['hand'] == 'left' ? 'L' : 'R'): HandShape.named(
        (p['handShape'] as String?) ?? 'fist',
      ).name,
};

/// What loadout [l] carries on which attach node (with a [sword] and a
/// [shield] for the character's own: a shield alone has no sword).
Map<String, String> loadoutCarry(
  Loadout l, {
  bool sword = true,
  bool shield = true,
}) => switch (l) {
  Loadout.unarmed => const {},
  Loadout.sword => const {'grip_R': 'sword'},
  Loadout.dualSword => const {'grip_R': 'sword', 'grip_L': 'sword'},
  Loadout.swordShield => {
    if (sword) 'grip_R': 'sword',
    if (shield) 'shield_L': 'shield',
  },
  Loadout.vape => const {'grip_R': 'vapeWand'},
};

/// The clips loadout [l] gets beyond the character's own with
/// [glbClips]' allLoadouts: its `<moveId>@<l>` variants, and for a vape
/// wand its spells (`vapeCast@vape` ...).
List<String> otherLoadoutIds(Loadout l, {bool all = false}) => [
  for (final id in glbMoveIds(all: all, loadout: l))
    if (hasLoadoutVariant(id, l) ||
        (l == Loadout.vape && vapeTiming.containsKey(id)))
      id,
];

/// Every clip of an export for [model], carrying a [sword] and a [shield]
/// as designed, for [loadout] ([all]: every move): each move as carried,
/// under its plain id, and with gear, right after it, the loadout's own
/// variant of each battle move it plays as `<moveId>@<loadout>` (the same
/// keys: a game asks for the variant and falls back to the plain name).
/// With [allLoadouts], after them, every other loadout's variants
/// ([otherLoadoutIds]), posed for that loadout's gear at its usual size:
/// a game's equip screen can change what is carried.
///
/// [part] of [parts]: only every [parts]-th clip of that list, from the
/// [part]-th (for baking them on several isolates at once; each is baked
/// alone, so the clips are the same however they are shared out).
List<FacetClip> glbClips(
  FacetModel model, {
  bool sword = false,
  bool shield = false,
  Loadout? loadout,
  bool all = false,
  double bigRight = 0,
  double bigLeft = 0,
  WeaponModel? rightHand,
  bool allLoadouts = false,
  int part = 0,
  int parts = 1,
}) {
  // Every clip is baked on the figure as the stage has it: its own skins
  // (the arms kept out of the body, the hands fitted to it) and the gear
  // in its right fist ([rightHand]: the stage measures a vape wand there).
  final rig = facetRig(model, skinned: true, rightHand: rightHand);
  final l = loadout ?? loadoutOf(sword: sword, shield: shield);
  // (A brush in the right hand: the brush moves for its size.)
  final brush = rightHand == null ? null : brushOfMesh(rightHand.mesh)?.size;
  final stick = rightHand != null && stickOfMesh(rightHand.mesh) != null;
  final gun = rightHand == null ? null : gunOfMesh(rightHand.mesh);
  // (The character's own clips use the hands it is built with.)
  final own = {'L': model.handL.name, 'R': model.handR.name};
  // (Other loadouts are posed on the figure with nothing in its hands:
  // the stage measures only a vape wand there, and the game's own wand
  // is not this file's.)
  final bare = allLoadouts ? facetRig(model, skinned: true) : null;
  // (A crawl leans on its hands: posed with the shapes they lie down in.)
  final onHands = <String, Character>{};
  Character of(String id) {
    if (!crawlIds.contains(id)) return rig;
    final hands = clipHands(id, own);
    return onHands['$hands'] ??= facetRig(
      FacetModel.holding(
        model.spec,
        model.look,
        leftHand: HandShape.named(hands['L']),
        rightHand: HandShape.named(hands['R']),
      ),
      skinned: true,
      rightHand: rightHand,
    );
  }

  final bakes = <FacetClip Function()>[
    for (final id in glbMoveIds(
      all: all,
      loadout: l,
      brush: brush,
      stick: stick,
      gun: gun,
    )) ...[
      () => bakeGlbClip(
        id,
        of(id),
        sword: sword,
        shield: shield,
        loadout: l,
        use: clipUse(id),
        bigRight: bigRight,
        bigLeft: bigLeft,
        handShapes: own,
      ),
      if (hasLoadoutVariant(id, l))
        () => bakeGlbClip(
          id,
          rig,
          sword: sword,
          shield: shield,
          loadout: l,
          use: clipUse(id),
          named: true,
          bigRight: bigRight,
          bigLeft: bigLeft,
          handShapes: own,
        ),
    ],
    if (bare != null)
      for (final o in Loadout.values)
        if (o != l)
          for (final id in otherLoadoutIds(o, all: all))
            () => bakeGlbClip(
              id,
              bare,
              sword: o != Loadout.unarmed && o != Loadout.vape,
              shield: o == Loadout.swordShield,
              loadout: o,
              use: clipUse(id),
              named: true,
            ),
  ];
  return [for (var i = part; i < bakes.length; i += parts) bakes[i]()];
}

/// How oversized design [d]'s carried gear is ([gearBigness]), as the
/// stage holds it: the right hand's (a sword or a wand), and the left's
/// (the left hand's sword with two swords, else the strapped shield).
({double right, double left}) carriedBigness(CharacterDesign d) {
  double of(WeaponDesign? w) {
    if (w == null) return 0;
    final m = buildWeaponModel(w);
    return m == null ? 0 : gearBigness(m);
  }

  return (right: of(d.rightHand), left: of(d.leftHand ?? d.leftArm));
}

/// What design [d] holds in its right fist (a sword or a wand), as
/// [glbClips] bakes the moves with it: the stage measures a vape wand
/// there to bring its mouthpiece to the lips.
WeaponModel? rightHandGear(CharacterDesign d) {
  final w = d.rightHand;
  return w == null ? null : buildWeaponModel(w);
}

/// Whether an export for loadout [l] writes `<id>@<l>`: a move tagged
/// with a weapon class (posed with gear in mind) that the loadout plays
/// ([gearSafe]; bare hands play them all, as their unarmed versions).
bool hasLoadoutVariant(String id, Loadout l) =>
    weaponClass(id) != WeaponClass.unarmed &&
    !vapeTiming.containsKey(id) &&
    !brushPaint.containsKey(id) &&
    !gunHolds.containsKey(id) &&
    !stickMoveIds.contains(id) &&
    gearSafe(id, l);

/// The file extras that say how the clips are named.
Map<String, Object?> glbClipSet({
  required bool all,
  required bool sword,
  required bool shield,
  Loadout? loadout,
  bool allLoadouts = false,
  BrushSize? brush,
  List<double>? stick,
  GunInfo? gun,
}) => {
  'clipSet': {
    'set': all ? 'all' : 'game',
    // With every loadout's variants ([glbClips]' allLoadouts): each other
    // loadout's clip ids (its clips are `<id>@<loadout>`), the hands and
    // the gear it is posed for.
    if (allLoadouts)
      'allLoadouts': {
        for (final o in Loadout.values)
          if (o != (loadout ?? loadoutOf(sword: sword, shield: shield)))
            o.name: {
              'clips': otherLoadoutIds(o, all: all),
              'hands': loadoutHands(o),
              'carry': loadoutCarry(o),
            },
      },
    'poses': glbPoses(
      all: all,
      loadout: loadout ?? loadoutOf(sword: sword, shield: shield),
    ),
    'fps': glbClipFps,
    'naming': 'moveId[@loadout]',
    // The energy attacks' clips by origin (energy_clips.dart).
    'energy': energyClipSet,
    // The slopes' and stairs' clips by how steep they are
    // (moves_ground.dart).
    'ground': groundClipSet(),
    // The paintbrush clips, with a brush in the right hand
    // (brush_clips.dart).
    if (brush != null) 'paint': brushClipSet(brush),
    // A gun's clips, with one in the right hand (gun_clips.dart).
    if (gun != null) 'gun': gunClipSet(gun),
    // The walking stick's clips, with one in the right hand: the stick
    // stands on the floor from the start of the walk to `down` of its
    // cycle (and all through the lean). `scale`: the stick cut to this
    // character, in place of the attach node's `gearScale`.
    if (stick != null)
      'stick': {
        'lean': 'stickLean',
        'walk': 'stickWalk',
        'down': stickDown,
        'scale': stick,
      },
    'loadouts': [for (final l in Loadout.values) l.name],
    // The clips to play by role: the plain looping battle idle (its
    // variant for this loadout beside it), the field idle, and the Gear
    // page's showcase (a long loop with attacks and blocks: not an idle).
    'idle': {
      'battle': 'battleIdle',
      'battleVariant': clipName(
        'battleIdle',
        loadout ?? loadoutOf(sword: sword, shield: shield),
      ),
      'field': 'idle',
      'showcase': gearStanceId,
    },
    // (A shield alone plays the shield's moves: 'shield'.)
    'carried': switch (loadout ?? loadoutOf(sword: sword, shield: shield)) {
      Loadout.swordShield when !sword => 'shield',
      final l => l.name,
    },
    'gear': gearClipSet(
      glbMoveIds(
        all: all,
        loadout: loadout ?? loadoutOf(sword: sword, shield: shield),
        brush: brush,
        stick: stick != null,
        gun: gun,
      ),
      loadout ?? loadoutOf(sword: sword, shield: shield),
    ),
    // The held props the clips show, each a .glb of its own.
    ...glbPropSet(
      glbMoveIds(
        all: all,
        loadout: loadout ?? loadoutOf(sword: sword, shield: shield),
      ),
    ),
  },
};
