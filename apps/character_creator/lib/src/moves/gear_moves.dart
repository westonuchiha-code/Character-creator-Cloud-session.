// Moves with gear in the hands. Every JRPG move is tagged with the weapon
// class it is posed for ([weaponClassOf]: sword, sword and shield, staff
// or unarmed), and each is played for the character's [Loadout] (what it
// really carries: nothing, a sword, two swords, a sword and a shield, or
// a vape wand), never with gear it does not have ([gearMove]):
//
// - sword and shield: the battle moves hold the shield up as a guard (the
//   fore arm across the chest, the shield's face to the front) and the
//   guard blocks with it, high before the face;
// - a sword alone: the free left hand stays up in a guard as keyed, and
//   the guard is a parry, the blade held across before the face;
// - two swords: the left hand does what the right does, mirrored (both
//   blades ready, both up in the victory), the attack is a two-blade
//   combo (right, then left) and the guard crosses the blades in an X;
// - a vape wand: magic is vape magic (moves_vape.dart: the wand to the
//   lips, a draw, the cloud blown at the target) for the magic attack,
//   healing and summons; the other magic casts with the wand hand (the
//   cast keys mirrored); the blade work is not offered;
// - nothing: the moves as keyed.
//
// The Gear page shows [gearStance]: the battle idle with the gear, now
// and then an attack (a cast, with the wand) or a block. With gear held,
// the Moves page still offers every move: those [gearSafe] for its
// loadout are played with the gear (the weapon envelope checker,
// test/gear_envelope_test.dart, keeps them honest), the rest with the
// gear put away for the move (marked on the page).
import 'dart:math' as math;

import 'package:character_kit/facet.dart'
    show CharacterDesign, WeaponKind, WeaponModel, swordSeat;
import 'package:engine3d/engine3d.dart';

import 'moves.dart';
import 'moves_brush.dart' show brushPaint;
import 'moves_gun.dart' show gunHoldOf;
import 'moves_stick.dart' show stickMoveIds;
import 'moves_jrpg.dart';
import 'moves_limit.dart';
import 'moves_more.dart' show mirrorPose, lerpPose;
import 'moves_remix.dart';
import 'moves_vape.dart';
import 'turns.dart';

/// What a move's hands are posed to hold.
enum WeaponClass {
  sword('sword'),
  swordShield('sword, shield'),
  staff('staff'),
  unarmed('nothing');

  const WeaponClass(this.label);
  final String label;

  /// Posed for a sword in the right fist.
  bool get holdsSword => this == WeaponClass.sword || this == swordShield;
}

/// What a character carries, as its moves see it: a clip variant posed
/// for one is `<moveId>@<loadout>` in a .glb (EXPORTS.md).
enum Loadout {
  unarmed('bare hands'),
  sword('sword'),
  dualSword('two swords'),
  swordShield('sword and shield'),
  vape('vape wand');

  const Loadout(this.label);
  final String label;
}

/// The loadout of what is held: a vape wand in the right hand (magic), a
/// sword in the left hand (two swords), a shield (a shield alone plays
/// the shield's moves, the right hand empty), a sword, or nothing.
Loadout loadoutOf({
  bool sword = false,
  bool shield = false,
  bool leftSword = false,
  bool vape = false,
}) {
  if (vape) return Loadout.vape;
  if (leftSword) return Loadout.dualSword;
  if (shield) return Loadout.swordShield;
  if (sword) return Loadout.sword;
  return Loadout.unarmed;
}

/// [d]'s loadout, from what it carries.
Loadout designLoadout(CharacterDesign d) => loadoutOf(
  sword: d.rightHand != null,
  shield: d.leftArm != null,
  leftSword: d.leftHand != null,
  vape: d.rightHand?.weaponTypeOf?.kind == WeaponKind.vape,
);

/// Every JRPG move's weapon class (and the older sword moves'). Magic is
/// a staff's: a vape wand casts it, a sword's free hand too. The limit
/// breaks are keyed for a sword, and every loadout plays its own version
/// (moves_limit.dart).
const weaponClassOf = <String, WeaponClass>{
  'battleIdle': WeaponClass.swordShield,
  'battleIdleHigh': WeaponClass.swordShield,
  'battleIdleEase': WeaponClass.swordShield,
  'attack': WeaponClass.sword,
  'castMagic': WeaponClass.staff,
  'special': WeaponClass.sword,
  'summon': WeaponClass.staff,
  'defendMagic': WeaponClass.staff,
  'heal': WeaponClass.staff,
  'throwItem': WeaponClass.sword,
  'castChant': WeaponClass.staff,
  'useItem': WeaponClass.sword,
  'hit': WeaponClass.swordShield,
  'hitHeavy': WeaponClass.swordShield,
  'guard': WeaponClass.swordShield,
  'victory': WeaponClass.sword,
  'ko': WeaponClass.swordShield,
  'koLying': WeaponClass.swordShield,
  'dead': WeaponClass.unarmed,
  'revive': WeaponClass.unarmed,
  'limitOverdrive': WeaponClass.sword,
  'limitSteelRush': WeaponClass.sword,
  'limitStarfall': WeaponClass.sword,
  'limitWildWings': WeaponClass.sword,
  'lookAround': WeaponClass.unarmed,
  'inspect': WeaponClass.unarmed,
  'openChest': WeaponClass.unarmed,
  'pickUp': WeaponClass.unarmed,
  'leanWall': WeaponClass.unarmed,
  'sad': WeaponClass.unarmed,
  'sleep': WeaponClass.unarmed,
  // The platformer moves with the right hand free (moves_platform.dart).
  'doubleJump': WeaponClass.sword,
  'secondHop': WeaponClass.sword,
  'longJump': WeaponClass.sword,
  'wallSlideLeft': WeaponClass.sword,
  'wallSlideRight': WeaponClass.sword,
  'wallKickLeft': WeaponClass.sword,
  'wallKickRight': WeaponClass.sword,
  'runTurn': WeaponClass.sword,
  'teeterFront': WeaponClass.sword,
  'teeterBack': WeaponClass.sword,
  'crouchWalk': WeaponClass.sword,
  'swimIdle': WeaponClass.sword,
  'groundPoundStart': WeaponClass.sword,
  'groundPoundFall': WeaponClass.sword,
  'groundPoundLand': WeaponClass.sword,
  'swordStance': WeaponClass.sword,
  'swordCut': WeaponClass.sword,
  gearStanceId: WeaponClass.swordShield,
  // The battle moves cut from the grooves and dances (moves_remix.dart).
  'idleRap': WeaponClass.swordShield,
  'idleBounce': WeaponClass.swordShield,
  'idleScratch': WeaponClass.unarmed,
  'idleTwoStep': WeaponClass.sword,
  'hurt': WeaponClass.swordShield,
  'knockedBack': WeaponClass.swordShield,
  'dodgeStep': WeaponClass.swordShield,
  'dodgeSlide': WeaponClass.swordShield,
  'summonShimmy': WeaponClass.staff,
  // Into the fight, out of the line and back, and turning tail.
  'battleEnter': WeaponClass.swordShield,
  'stepForward': WeaponClass.swordShield,
  'stepBack': WeaponClass.swordShield,
  'flee': WeaponClass.swordShield,
  'fleeRun': WeaponClass.sword,
  'confused': WeaponClass.sword,
  // Status effects: looping battle idles held in the stance.
  'poisoned': WeaponClass.swordShield,
  'dozing': WeaponClass.swordShield,
  'lowHealth': WeaponClass.swordShield,
  'stunned': WeaponClass.swordShield,
  'petrified': WeaponClass.swordShield,
  'berserk': WeaponClass.swordShield,
  'victoryClap': WeaponClass.unarmed,
  'victoryDance': WeaponClass.unarmed,
  'victoryDanceSword': WeaponClass.sword,
  'victoryRap': WeaponClass.unarmed,
  'victoryRapSword': WeaponClass.sword,
  'victoryMic': WeaponClass.unarmed,
  // Vape magic (moves_vape.dart): played with a vape wand only.
  'vapeCast': WeaponClass.staff,
  'vapeCastBig': WeaponClass.staff,
  'vapeHeal': WeaponClass.staff,
  'vapeSummon': WeaponClass.staff,
  'vapeSummonGround': WeaponClass.staff,
  'vapeSummonRing': WeaponClass.staff,
  'vapePuffLean': WeaponClass.staff,
  'vapePuffStance': WeaponClass.staff,
  'vapePuffNod': WeaponClass.staff,
  'vapePuffHip': WeaponClass.staff,
  'vapePuffRock': WeaponClass.staff,
  'vapePuffAside': WeaponClass.staff,
  'vapePuffSky': WeaponClass.staff,
};

/// [id]'s weapon class (a move not tagged holds nothing; a paintbrush
/// move, moves_brush.dart, holds its brush as a sword is held).
WeaponClass weaponClass(String id) =>
    weaponClassOf[id] ??
    (brushPaint.containsKey(id) ||
            gunHoldOf(id) != null ||
            stickMoveIds.contains(id)
        ? WeaponClass.sword
        : WeaponClass.unarmed);

/// Moves that swing or hold a blade: a vape wand does not play them.
const bladeWork = {
  'attack',
  'special',
  'swordCut',
  'swordStance',
  'victoryDanceSword',
  'victoryRapSword',
};

/// Moves with both hands on one sword, or the left hand free (to throw
/// or hold up an item): two swords do not play them.
const twoHanded = {'swordCut', 'swordStance', 'throwItem', 'useItem'};

/// Sword moves whose arms two swords play as keyed (each hand its own
/// swing, as a run's), not the left mirroring the right.
const _ownArms = {'fleeRun'};

/// Sword moves whose left hand does its own work with a shield strapped
/// on (holding an item up): the shield arm is held as the guard only at
/// the start and the end (so it meets the battle idle), as keyed between.
const _freeShieldHand = {'useItem'};

/// Tagged moves that pass a weapon or a shield through the body or the
/// head with the smallest gear even as played for a loadout (the
/// envelope checker's list, test/gear_envelope_test.dart): they need new
/// animation, and the Moves page leaves them out for that loadout.
// (On a wall to the left, that hand is flat on it: no second sword there.)
const needsReanimation = <Loadout, Set<String>>{
  Loadout.dualSword: {'wallSlideLeft', 'wallKickLeft'},
};

/// Tagged moves clean with the smallest gear that the largest (the
/// longest blade, the biggest kite shield, the biggest wand) still cuts
/// into the body even held out ([gearMove]'s bigRight and bigLeft), by
/// loadout: offered, but they want new animation too (the checker's
/// list).
// (Vape magic with the biggest ray gun was here: its mouthpiece is put to
// the lips now and the gun held out below the face (hand_place.dart), and
// the guard and the stance hold it out and back ([_outFor]).)
const largeGearClips = <Loadout, Set<String>>{};

/// Whether move [id] plays well with loadout [l]: anything does with
/// empty hands; with gear, only a move tagged with a weapon class that
/// the loadout can play (no blade work with a wand, no two-handed grip
/// or free-hand magic with two swords) and the envelope checker found
/// clean.
bool gearSafe(String id, Loadout l) =>
    gearPlays(id, l) && !(needsReanimation[l]?.contains(id) ?? false);

/// Whether loadout [l] plays move [id] at all (clean or not): a move
/// tagged with a weapon class it can hold (anything with empty hands).
bool gearPlays(String id, Loadout l) {
  if (vapeTiming.containsKey(id)) return l == Loadout.vape;
  // (a paintbrush move: with a brush in the right fist, which the moves
  // see as a sword there; offered and exported only for a brush)
  // (and a walking stick's, with one)
  // (and a gun's, with one)
  if (brushPaint.containsKey(id) ||
      gunHoldOf(id) != null ||
      stickMoveIds.contains(id)) {
    return l != Loadout.unarmed && l != Loadout.vape;
  }
  if (l == Loadout.unarmed) return true;
  final c = weaponClass(id);
  if (c == WeaponClass.unarmed) return false;
  if (l == Loadout.vape && bladeWork.contains(id)) return false;
  if (l == Loadout.dualSword &&
      (twoHanded.contains(id) || c == WeaponClass.staff)) {
    return false;
  }
  return true;
}

/// The battle moves whose shield arm [gearMove] holds up as a guard.
/// (A staff's moves cast with the left hand: it stays as keyed.)
final Set<String> _shieldArm = {
  for (final m in [...jrpgBattle, ...remixMoves])
    if (weaponClass(m.id).holdsSword) m.id,
  gearStanceId,
  // Two hands on the sword would put the shield in the face: with one
  // strapped on, the cut is one-handed, the shield held aside.
  'swordCut',
};

/// The shield arm's pose in the moves that do not hold the guard: the
/// guard moves block high, before the face; the attacks swing the shield
/// out of the sword arm's way.
final _armFor = <String, Pose>{
  'guard': shieldBlock,
  'attack': shieldAside,
  'special': shieldAside,
  'throwItem': shieldAside,
  'victory': shieldAside,
  'swordCut': shieldAside,
};

/// [m] as played with loadout [loadout] (by default the one of a [sword]
/// in the right hand and a [shield] on the left arm): the loadout's
/// variant of the move (above), and with something in a fist ([sword]:
/// the right; the left with two swords) that hand bends that much less
/// at the wrist as the grip slants in the fist (`swordSeat`): the blade
/// points where the move put it, the wrist stays natural. (Not a vape
/// wand: it lies straight along the cup hand, with no slant to undo.)
///
/// [bigRight] and [bigLeft]: how oversized the gear in the right hand
/// and on the left arm (or in the left hand) is ([gearBigness]): an
/// oversized blade, shield or wand is held that much further out from the
/// body, so it clears it as ordinary gear does (0, ordinary gear: the
/// move as keyed).
Move gearMove(
  Move m, {
  bool sword = false,
  bool shield = false,
  Loadout? loadout,
  double bigRight = 0,
  double bigLeft = 0,
}) {
  final l = loadout ?? loadoutOf(sword: sword, shield: shield);
  final seatL = l == Loadout.dualSword;
  // (a wand lies straight along the cup hand, not at a grip's slant)
  final seatR = sword && l != Loadout.vape;
  if (m.id == gearStanceId && _ownStance.contains(l)) {
    final held = _heldOut(_stanceFor(l), l, bigRight, bigLeft);
    return _seated(
      l == Loadout.vape ? _wandsUp(held, bigRight) : held,
      right: seatR,
      left: seatL,
    );
  }
  final v = _heldOut(_variant(m, l, shield: shield), l, bigRight, bigLeft);
  if (identical(v, m) && !seatR && !seatL) return m;
  return _seated(v, right: seatR, left: seatL);
}

/// How far past ordinary size [w] is, 0 to 1: 0 up to a default long
/// sword, kite shield or ray gun (and anything smaller), 1 at the Weapon
/// Creator's largest (the longest blade, the biggest kite shield, the
/// biggest ray gun), by how far the weapon reaches from its grip (a very
/// long vape wand, held further up its body: from where it would be held if
/// it were not, for it is no smaller).
double gearBigness(WeaponModel w) {
  final p = w.mesh.positions;
  final y = w.slid * math.sin(swordSeat), z = w.slid * math.cos(swordSeat);
  var reach = 0.0;
  for (var i = 0; i + 2 < p.length; i += 3) {
    reach = math.max(
      reach,
      p[i] * p[i] +
          (p[i + 1] + y) * (p[i + 1] + y) +
          (p[i + 2] + z) * (p[i + 2] + z),
    );
  }
  reach = math.sqrt(reach);
  final (normal, largest) = switch (w.type.kind) {
    WeaponKind.shield => (0.53, 0.72),
    WeaponKind.vape => (0.18, 0.45),
    _ => (1.08, 1.57),
  };
  return ((reach - normal) / (largest - normal)).clamp(0.0, 1.0);
}

/// How the largest gear is held out from the body by default (degrees,
/// at the shoulder: out, away from the body's middle; forward): a blade
/// (either hand), a shield, a wand.
const _outBlade = (10.0, 10.0),
    _outShield = (12.0, 0.0),
    _outWand = (15.0, -15.0);

/// The moves (`<id>@<loadout>`) that hold the largest gear their own way
/// (degrees: the right arm out, forward; the left arm out, forward), found
/// with the envelope checker (test/gear_envelope_test.dart). A negative
/// turn is in, or back.
const _outFor = <String, (double, double, double, double)>{
  // The shield aside as the sword cuts: forward as well, under the cut.
  'attack@swordShield': (10, 10, 10, 10),
  'gearStance@swordShield': (10, 10, 10, 10),
  // The shield hand casting: in before the thigh; healing: in and back,
  // clear of the head.
  'castMagic@swordShield': (10, 10, -10, 0),
  'heal@swordShield': (10, 10, -20, -20),
  // The limit breaks' low stance: the shield out past the front thigh.
  'limitOverdrive@swordShield': (10, 10, 40, -20),
  'limitSteelRush@swordShield': (10, 10, 40, -20),
  'limitStarfall@swordShield': (10, 10, 10, 0),
  'limitWildWings@swordShield': (10, 10, 10, 0),
  // Berserk, the blades raised: straight out, not forward into the head.
  'berserk@swordShield': (10, 0, 12, 0),
  'berserk@sword': (10, 0, 0, 0),
  'berserk@dualSword': (10, 0, 10, 0),
  // The wand held high: out and back, beside the face.
  'battleIdleHigh@vape': (30, -10, 0, 0),
  'berserk@vape': (40, -25, 0, 0),
  // (Shimmying, the hand by the face: back only, so the longest wand
  // stands clear behind the head.)
  'summonShimmy@vape': (0, -45, 0, 0),
  // Chanting, the wand hand before the chest: out and back, clear of the
  // bowed head.
  'castChant@vape': (45, -30, 0, 0),
  // Holding an item up, the shield on that arm: out to the side, so a
  // tall shield hangs clear of the thigh.
  'useItem@swordShield': (10, 10, 30, 0),
  // Running away: the shield out and forward, clear of the knee.
  'fleeRun@swordShield': (10, 10, 40, 30),
  // The tallest shield on a raised arm: further out from the head.
  'wallKickLeft@swordShield': (10, 10, 40, 20),
  'groundPoundStart@swordShield': (10, 10, 25, 0),
  'groundPoundLand@swordShield': (10, 10, 25, 0),
  'gearStance@vape': (75, -45, 0, 0),
  // The nod before the draw, the fist by the chin: out and back, clear of
  // the nodding head.
  'vapePuffNod@vape': (28, -28, 0, 0),
};

/// [m] with oversized gear held out from the body: the arm that carries
/// it turned at the shoulder (out, away from the body's middle, and
/// forward: [_outFor], by default [_outBlade] and the like), by how
/// oversized it is; the rest of the arm's pose as keyed.
Move _heldOut(Move m, Loadout l, double bigRight, double bigLeft) {
  if (l == Loadout.unarmed || (bigRight <= 0 && bigLeft <= 0)) return m;
  final r = l == Loadout.vape ? _outWand : _outBlade;
  final lf = l == Loadout.dualSword ? _outBlade : _outShield;
  final (outR, fwdR, outL, fwdL) =
      _outFor['${m.id}@${l.name}'] ?? (r.$1, r.$2, lf.$1, lf.$2);
  final arms = [
    ('R', -1.0, outR * bigRight, fwdR * bigRight),
    if (l == Loadout.swordShield || l == Loadout.dualSword)
      ('L', 1.0, outL * bigLeft, fwdL * bigLeft),
  ];
  arms.removeWhere((a) => a.$3 == 0 && a.$4 == 0);
  if (arms.isEmpty) return m;
  final keyed = {
    for (final (s, _, _, _) in arms)
      s: m.keys.any((k) => k.$2.containsKey('upperArm$s')),
  };
  return _keyed(m, (k) {
    final out = Map.of(k);
    for (final (s, side, o, f) in arms) {
      final j = 'upperArm$s';
      final e = k[j];
      if (e == null && keyed[s]!) continue;
      out[j] = _turnedOut(e ?? (0.0, 0.0, 0.0), side, o, f);
    }
    return out;
  });
}

/// The upper arm's angles [e] turned at the shoulder, in the chest's
/// frame: [out] degrees out towards [side] (+1: the left, -1: the
/// right) and [fwd] degrees forward (negative: in, back).
(double, double, double) _turnedOut(
  (double, double, double) e,
  double side,
  double out,
  double fwd,
) {
  const r = math.pi / 180;
  final m = Matrix4.rotationY(e.$2 * r)
    ..multiply(Matrix4.rotationX(e.$1 * r))
    ..multiply(Matrix4.rotationZ(e.$3 * r));
  var turned = m;
  for (final (deg, to) in [
    (out, Vector3(side, 0, 0)),
    (fwd, Vector3(0, 0, 1)),
  ]) {
    if (deg == 0) continue;
    final down = turned.transformed3(Vector3(0, -1, 0));
    final axis = down.cross(to);
    if (axis.length < 0.15) continue;
    turned = Matrix4.identity()
      ..rotate(axis.normalized(), deg * r)
      ..multiply(turned);
  }
  return _euler(turned);
}

/// [m] (not yet seated) as loadout [l] plays it.
Move _variant(Move m, Loadout l, {required bool shield}) {
  if (l != Loadout.unarmed) {
    final arms = platformGeared(
      m.id,
      right: true,
      left: l == Loadout.dualSword,
      shield: l == Loadout.swordShield && shield,
    );
    if (arms != null) return _keyed(m, arms);
  }
  // (A limit break: the loadout's own flourish.)
  if (limitIds.contains(m.id)) return limitMove(m.id, l);
  switch (l) {
    case Loadout.unarmed:
      if (weaponClass(m.id) == WeaponClass.unarmed) return m;
      if (_fightingIdles.contains(m.id)) return _keyed(m, _fistsUp);
      if (m.id == 'guard') return _keyed(m, _coverUp);
      return _keyed(m, _relaxedHands);
    case Loadout.swordShield:
      return _withShield(m, shield: shield);
    case Loadout.sword:
      return m.id == 'guard' ? _keyed(m, _parry) : m;
    case Loadout.dualSword:
      if (m.id == 'guard') return _keyed(m, _crossed);
      if (m.id == 'attack') return _dualCombo(m);
      if (_ownArms.contains(m.id)) return m;
      if (!weaponClass(m.id).holdsSword || twoHanded.contains(m.id)) return m;
      return _keyed(m, _bothBlades);
    case Loadout.vape:
      if (vapeTiming.containsKey(m.id)) return m;
      if (vapeFor[m.id] case final id?) {
        return vapeMoves.firstWhere((v) => v.id == id);
      }
      if (weaponClass(m.id) != WeaponClass.staff) return m;
      final cast = _keyed(m, _wandCasts);
      return m.id == 'defendMagic' ? _wandWall(cast) : cast;
  }
}

/// The sword-and-shield variant: with a [shield], a battle move's shield
/// arm is the guard (or, guarding, the block; attacking, held aside) on
/// every key.
Move _withShield(Move m, {required bool shield}) {
  if (!shield || !_shieldArm.contains(m.id)) return m;
  final arm = _armFor[m.id] ?? shieldGuard;
  final free = _freeShieldHand.contains(m.id);
  return Move(
    m.id,
    m.label,
    m.duration,
    [
      for (final (t, k) in m.keys)
        if (free && t > 0 && t < m.duration)
          (t, k)
        else
          (t, {...k, ...arm, ...?_stanceArm(m, t)}),
    ],
    loop: m.loop,
    rig: m.rig,
    levelFeet: m.levelFeet,
    grounded: m.grounded,
    floorSlack: m.floorSlack,
  );
}

/// [m] with each key changed by [f].
Move _keyed(Move m, Pose Function(Pose) f) => Move(
  m.id,
  m.label,
  m.duration,
  [for (final (t, k) in m.keys) (t, f(k))],
  loop: m.loop,
  rig: m.rig,
  levelFeet: m.levelFeet,
  grounded: m.grounded,
  floorSlack: m.floorSlack,
);

/// [m] with the held hands' grips seated (above).
Move _seated(Move m, {required bool right, required bool left}) {
  if (!right && !left) return m;
  const seat = swordSeat * 180 / math.pi;
  Pose seated(Pose k) {
    final out = Map.of(k);
    for (final (side, on) in [('R', right), ('L', left)]) {
      if (!on) continue;
      final h = k['hand$side'] ?? (0.0, 0.0, 0.0);
      out['hand$side'] = (h.$1 - seat, h.$2, h.$3);
    }
    return out;
  }

  return _keyed(m, seated);
}

/// In the stance, the shield arm does what the stance does: aside while
/// it attacks, up to block while it blocks.
Pose? _stanceArm(Move m, double t) {
  if (m.id != gearStanceId) return null;
  for (final (from, to, pose) in _stanceArms) {
    if (t >= from && t <= to) return pose;
  }
  return null;
}

// ------------------------------------------------- the variants' poses

const _arms = [
  'upperArmL',
  'lowerArmL',
  'handL',
  'fistL',
  'upperArmR',
  'lowerArmR',
  'handR',
  'fistR',
];
const _upper = ['spine', 'chest', 'neck', 'head', ..._arms];

/// The parts of [k] named in [names].
Pose _only(Pose k, Iterable<String> names) => {
  for (final n in names)
    if (k.containsKey(n)) n: k[n]!,
};

/// The right arm's joints of [k] mirrored onto the left (the left hand
/// does what the right does).
Pose _mirrorRightArm(Pose k) =>
    mirrorPose(_only(k, ['upperArmR', 'lowerArmR', 'handR']))
      ..putIfAbsent('handL', () => (0.0, 0.0, 0.0));

/// Two swords: the left arm does what the sword arm does, mirrored.
Pose _bothBlades(Pose k) => {...k, ..._mirrorRightArm(k)};

/// A wand: the upper body mirrored, so the wand hand casts (the cast
/// keys' free hand) and the other hangs back; the legs stand as keyed.
Pose _wandCasts(Pose k) {
  final out = Map.of(k)..removeWhere((j, _) => _upper.contains(j));
  return {...out, ...mirrorPose(_only(k, _upper))};
}

/// Defensive magic with a wand: the empty hand's keys fold it back to the
/// shoulder, which with a wand in it would point the wand down into the
/// chest. The wand is drawn back upright beside the shoulder, clear of it,
/// as the figure dips, then raised upright before the caster, the wrist
/// straight, and let down with the rest.
Move _wandWall(Move m) => Move(
  m.id,
  m.label,
  m.duration,
  [for (final (t, k) in m.keys) (t, _wallArm(t, k))],
  loop: m.loop,
  rig: m.rig,
  levelFeet: m.levelFeet,
  grounded: m.grounded,
  floorSlack: m.floorSlack,
);

/// The furthest (degrees) the wrist is bent to stand a wand up.
const _uprightBend = 50.0;

/// The battle stance with a wand: the arm goes where the stance has it, and
/// the wrist stands the wand up where the hand is raised, so it does not
/// lie across the neck or point back past the head: through the wall, and
/// with a wand [big] enough to be held out from the lips through the draw
/// too (an ordinary one is drawn on). The wrist turns while the arm is
/// quiet, before it goes up and after it is down, and stays as it is while
/// the arm is quick: it never turns faster than the stance's own.
Move _wandsUp(Move m, double big) {
  final stood = [
    for (final (from, up, down, to, at, wall) in _stanceWand)
      () {
        final k = m.keys.firstWhere((k) => k.$1 >= at - 1e-6).$2;
        final (twist, hand) = _uprightWand(
          k,
          wall ? 1 : _ease((big - 0.2) / 0.3),
        );
        return (from, up, down, to, twist, hand);
      }(),
  ];
  Pose turned(double t, Pose k) {
    for (final (from, up, down, to, twist, hand) in stood) {
      if (t <= from || t >= to) continue;
      final part = math.min(
        _ramp((t - from) / (up - from)),
        _ramp((to - t) / (to - down)),
      );
      return {
        ...k,
        'lowerArmR': _euler(
          _turnOf(k['lowerArmR'] ?? (0, 0, 0))
            ..multiply(Matrix4.rotationY(twist * part)),
        ),
        'handR': _euler(_between(_turnOf(k['handR'] ?? (0, 0, 0)), hand, part)),
      };
    }
    return k;
  }

  return Move(
    m.id,
    m.label,
    m.duration,
    [for (final (t, k) in m.keys) (t, turned(t, k))],
    loop: m.loop,
    rig: m.rig,
    levelFeet: m.levelFeet,
    grounded: m.grounded,
    floorSlack: m.floorSlack,
  );
}

/// 0 to 1 as [x] goes from 0 to 1, evenly but for a soft start and end.
double _ramp(double x) {
  final c = x.clamp(0.0, 1.0);
  const soft = 0.15, pace = 1 / (1 - soft);
  if (c < soft) return pace * c * c / (2 * soft);
  if (c > 1 - soft) return 1 - pace * (1 - c) * (1 - c) / (2 * soft);
  return pace * (c - soft / 2);
}

/// 0 to 1 as [x] goes from 0 to 1, slow at both ends.
double _ease(double x) {
  final c = x.clamp(0.0, 1.0);
  return c * c * (3 - 2 * c);
}

/// How the wand in the right hand in [k] is stood up, [part] (0 to 1) of
/// the way, as far as the wrist goes ([_uprightBend]): the elbow and the
/// wrist stay where they are; how far the fore arm turns on itself
/// (radians), and the hand's turn on it.
(double, Matrix4) _uprightWand(Pose k, double part) {
  final upper = _turnOf(k['upperArmR'] ?? (0, 0, 0));
  final fore = upper.multiplied(_turnOf(k['lowerArmR'] ?? (0, 0, 0)));
  final hand = fore.multiplied(_turnOf(k['handR'] ?? (0, 0, 0)));
  final along = -Vector3(fore.entry(0, 1), fore.entry(1, 1), fore.entry(2, 1));
  final up = Vector3(-0.1, 1, -0.1).normalized();
  var level = along - up * along.dot(up);
  if (level.length < 0.05) level = Vector3(0, 0, 1);
  level.normalize();
  final bent = math.acos(along.dot(level).clamp(-1.0, 1.0));
  const most = _uprightBend * math.pi / 180;
  if (bent > most) {
    final aside = (level - along * along.dot(level)).normalized();
    level = along * math.cos(most) + aside * math.sin(most);
  }
  final stood = (up - level * up.dot(level)).normalized();
  final front = (stood - along * stood.dot(along)).normalized();
  final f = _between(fore, _frame((-along).cross(front), -along, front), part);
  final h = _between(hand, _frame((-level).cross(stood), -level, stood), part);
  final on = fore.transposed()..multiply(f);
  return (
    math.atan2(on.entry(0, 2), on.entry(0, 0)),
    f.transposed()..multiply(h),
  );
}

/// [part] of the way from the turn [a] to [b], the short way.
Matrix4 _between(Matrix4 a, Matrix4 b, double part) {
  final p = Quaternion.fromRotation(a.getRotation());
  var q = Quaternion.fromRotation(b.getRotation());
  if (p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
    q = Quaternion(-q.x, -q.y, -q.z, -q.w);
  }
  var c = p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w;
  c = c.clamp(-1.0, 1.0);
  final angle = math.acos(c);
  // (evenly: the same turn for the same part)
  final (u, v) = angle < 1e-4
      ? (1 - part, part)
      : (
          math.sin((1 - part) * angle) / math.sin(angle),
          math.sin(part * angle) / math.sin(angle),
        );
  final r = Quaternion(
    p.x * u + q.x * v,
    p.y * u + q.y * v,
    p.z * u + q.z * v,
    p.w * u + q.w * v,
  )..normalize();
  return Matrix4.compose(Vector3.zero(), r, Vector3.all(1));
}

/// The turn of a joint's degrees [e] ([_euler] back).
Matrix4 _turnOf((double, double, double) e) {
  const r = math.pi / 180;
  return Matrix4.rotationY(e.$2 * r)
    ..multiply(Matrix4.rotationX(e.$1 * r))
    ..multiply(Matrix4.rotationZ(e.$3 * r));
}

/// The wand arm in [k] at [t] seconds into the wall ([_wandWall]).
Pose _wallArm(double t, Pose k) {
  double u(double a, double b) {
    final x = ((t - a) / (b - a)).clamp(0.0, 1.0);
    return x * x * (3 - 2 * x);
  }

  const arm = ['upperArmR', 'lowerArmR', 'handR'];
  // (as the empty hand goes in defendMagic: drawn up, pressed out, home)
  final drawn = lerpPose(_only(k, arm), _wandDrawn, u(0, 0.35));
  final up = lerpPose(drawn, _wandRaised, u(0.35, 0.62));
  return {...k, ...lerpPose(up, _only(k, arm), u(1.15, 1.7))};
}

final Pose _wandDrawn = _armPose(
  'R',
  upper: Vector3(-0.6, -0.75, -0.25),
  fore: Vector3(-0.25, 0.3, 0.9),
  blade: Vector3(-0.25, 1, -0.2),
);
final Pose _wandRaised = _armPose(
  'R',
  upper: Vector3(-0.3, -0.35, 0.9),
  fore: Vector3(-0.05, 0.2, 1),
  blade: Vector3(-0.1, 1, -0.1),
);

/// The battle idles that, unarmed, put the fists up.
const _fightingIdles = {'battleIdle', 'battleIdleHigh', 'berserk'};

/// Unarmed in the fight: both fists up before the chin, the elbows
/// down, the stance's body as keyed.
final Pose fistsUpArms = {
  ..._armPose(
    'R',
    upper: Vector3(-0.25, -0.9, 0.35),
    fore: Vector3(0.2, 0.75, 0.6),
    blade: Vector3(0, 0.3, 1),
  ),
  ..._armPose(
    'L',
    upper: Vector3(0.25, -0.9, 0.35),
    fore: Vector3(-0.2, 0.75, 0.6),
    blade: Vector3(0, 0.3, 1),
  ),
  'fistL': (1, 0, 0),
  'fistR': (1, 0, 0),
};

Pose _fistsUp(Pose k) => {...k, ...fistsUpArms};

/// Unarmed guard: both fore arms up before the face, fists closed, the
/// head tucked behind them.
final Pose coverUpArms = {
  ..._armPose(
    'R',
    upper: Vector3(-0.2, -0.3, 0.93),
    fore: Vector3(0.35, 0.9, 0.2),
    blade: Vector3(0, 0, 1),
  ),
  ..._armPose(
    'L',
    upper: Vector3(0.2, -0.3, 0.93),
    fore: Vector3(-0.35, 0.9, 0.2),
    blade: Vector3(0, 0, 1),
  ),
  'fistL': (1, 0, 0),
  'fistR': (1, 0, 0),
};

Pose _coverUp(Pose k) => {..._squareGuard(k), ...coverUpArms};

/// Unarmed, a move posed for a sword: the hands relaxed, half closed,
/// not cocked at the wrist to point a blade.
Pose _relaxedHands(Pose k) {
  final out = Map.of(k);
  for (final s in ['L', 'R']) {
    final h = k['hand$s'];
    if (h != null) out['hand$s'] = (h.$1.clamp(-15.0, 15.0), h.$2, h.$3);
    out['fist$s'] = (0.45, 0, 0);
  }
  return out;
}

/// The body square to the front behind a guard, the head tucked: the
/// legs, the dip and the shake of the keyed guard kept.
Pose _squareGuard(Pose k) {
  final s = k['spine'] ?? (0.0, 0.0, 0.0), c = k['chest'] ?? (0.0, 0.0, 0.0);
  return {
    ...k,
    'spine': (s.$1, 3, 0),
    'chest': (c.$1 - 2, 2, 0),
    'neck': (4, 0, 0),
    'head': (6, -2, 0),
  };
}

/// The parry, a sword alone: the sword hand up before the right
/// shoulder, the blade held across before the face (to the left, a little
/// up); the free hand a fist low before the chest, under the blade.
final Pose parryArms = {
  ..._armPose(
    'R',
    upper: Vector3(-0.3, -0.25, 0.92),
    fore: Vector3(0.35, 0.8, 0.45),
    blade: Vector3(1, 0.15, 0.2),
  ),
  ..._armPose(
    'L',
    upper: Vector3(0.25, -0.85, 0.45),
    fore: Vector3(-0.3, 0.45, 0.85),
    blade: Vector3(0, 1, 0),
  ),
  'fistL': (1, 0, 0),
};

Pose _parry(Pose k) => {..._squareGuard(k), ...parryArms};

/// Two swords crossed in an X: the fists before the chest, a fore arm
/// apart, each blade up and across to the other side, crossing before
/// the face.
final Pose crossedArms = {
  ..._armPose(
    'R',
    upper: Vector3(-0.2, -0.6, 0.77),
    fore: Vector3(0.25, -0.05, 0.97),
    blade: Vector3(0.7, 0.7, 0.1),
  ),
  ..._armPose(
    'L',
    upper: Vector3(0.2, -0.6, 0.77),
    fore: Vector3(-0.25, -0.05, 0.97),
    blade: Vector3(-0.7, 0.7, 0.1),
  ),
};

Pose _crossed(Pose k) => {..._squareGuard(k), ...crossedArms};

/// Two swords' attack: the sword arm's cut, then the same cut mirrored
/// with the left blade (the body turning back through it), then back to
/// the stance. The idle blade waits ready, as in the stance.
Move _dualCombo(Move m) {
  final d = m.duration;
  final ready = m.keys.first.$2;
  final readyR = _only(ready, ['upperArmR', 'lowerArmR', 'handR']);
  final readyL = _mirrorRightArm(ready);
  // The right cut up to its follow through, the left waiting.
  const cutEnd = 0.75, from = 0.12, gap = 0.12;
  final keys = <(double, Pose)>[
    for (final (t, k) in m.keys)
      if (t <= cutEnd * d / 1.3) (t, {...k, ...readyL}),
  ];
  // The left cut: the keys mirrored above the hips, the right waiting.
  final start = keys.last.$1 + gap - from * d / 1.3;
  for (final (t, k) in m.keys) {
    if (t < from * d / 1.3 || t > cutEnd * d / 1.3) continue;
    final legs = Map.of(k)..removeWhere((j, _) => _upper.contains(j));
    keys.add((
      start + t,
      {...legs, ...mirrorPose(_only(k, _upper)), ...readyR},
    ));
  }
  // Back to the stance: the end of the move, the left blade ready.
  final back = keys.last.$1 + gap - cutEnd * d / 1.3;
  for (final (t, k) in m.keys) {
    if (t <= cutEnd * d / 1.3) continue;
    keys.add((back + t, {...k, ...readyL}));
  }
  return Move(
    m.id,
    'Basic attack (once; two swords: right, then left)',
    keys.last.$1,
    keys,
    loop: false,
    rig: m.rig,
    levelFeet: m.levelFeet,
    grounded: m.grounded,
    floorSlack: m.floorSlack,
  );
}

// ------------------------------------------------- the shield arm poses

/// The shield arm's guard: the upper arm forward from the shoulder, the
/// fore arm across the chest a hand in front of it, turned so the
/// strapped shield's face looks to the front (a little out and up), its
/// bottom clear of the thighs. Solved once, in the chest's frame.
final Pose shieldGuard = _shieldArmPose(
  upper: Vector3(0.3, -0.4, 0.86),
  fore: Vector3(-0.88, 0.36, 0.2),
  face: Vector3(0.2, 0.15, 1),
);

/// The block: the arm higher, the shield square before the face.
final Pose shieldBlock = _shieldArmPose(
  upper: Vector3(0.28, -0.1, 0.95),
  fore: Vector3(-0.78, 0.58, 0.12),
  face: Vector3(0.12, 0.25, 1),
);

/// Aside, attacking: the shield arm out to the left, the fore arm up, the
/// shield's face to the front and a little out, out of the sword's way.
final Pose shieldAside = _shieldArmPose(
  upper: Vector3(0.8, -0.28, 0.45),
  fore: Vector3(0.12, 1, 0.25),
  face: Vector3(0.45, 0, 1),
);

/// The shield bash: a shove out to the side with the shoulder, the upper
/// arm out to the left and forward, the fore arm up before it, the
/// shield's face out to the left and front (seen side on from three
/// quarters, not end on).
final Pose shieldBash = _shieldArmPose(
  upper: Vector3(0.78, -0.3, 0.58),
  fore: Vector3(0.1, 0.9, 0.45),
  face: Vector3(0.55, 0.05, 1),
);

/// The left arm's angles that point the upper arm along [upper], the fore
/// arm along [fore] (both in the chest's frame) and the fore arm's
/// outside (where the shield is strapped) towards [face]; the elbow a
/// hinge, the fore arm turning on itself for the rest.
Pose _shieldArmPose({
  required Vector3 upper,
  required Vector3 fore,
  required Vector3 face,
}) {
  final df = fore.normalized();
  final n = (face - df * face.dot(df)).normalized();
  // The fore arm: its own down along [fore], its outside (+x) to [n].
  return _solveArm('L', upper, _frame(n, -df, n.cross(-df)), hand: true);
}

/// The [side] arm's angles that point the upper arm along [upper], the
/// fore arm along [fore] (both in the chest's frame) and a sword held in
/// that fist (its grip seated: [gearMove]) along [blade], as near as
/// square to the fore arm allows.
Pose _armPose(
  String side, {
  required Vector3 upper,
  required Vector3 fore,
  required Vector3 blade,
}) {
  final df = fore.normalized();
  final b = (blade - df * blade.dot(df)).normalized();
  // The fore arm: its own down along [fore], its front (+z: where the
  // seated blade points) to [b].
  return _solveArm(side, upper, _frame((-df).cross(b), -df, b), hand: true);
}

/// The [side] arm's angles for the upper arm along [upper] and the fore
/// arm's frame [rf] (in the chest's); the elbow a hinge, the fore arm
/// turning on itself for the rest. [hand]: the hand straight on it.
Pose _solveArm(String side, Vector3 upper, Matrix4 rf, {bool hand = false}) {
  final du = upper.normalized();
  final df = -Vector3(rf.entry(0, 1), rf.entry(1, 1), rf.entry(2, 1));
  // The upper arm: its down along [upper], the elbow's hinge (its x)
  // across both bones, its front (+z) the way the fore arm folds.
  var h = du.cross(df).normalized();
  if (h.cross(-du).dot(df) < 0) h = -h;
  final ru = _frame(h, -du, h.cross(-du));
  final rl = ru.transposed()..multiply(rf);
  return {
    'upperArm$side': _euler(ru),
    'lowerArm$side': _euler(rl),
    if (hand) 'hand$side': (0, 0, 0),
  };
}

Matrix4 _frame(Vector3 x, Vector3 y, Vector3 z) => Matrix4(
  x.x,
  x.y,
  x.z,
  0,
  y.x,
  y.y,
  y.z,
  0,
  z.x,
  z.y,
  z.z,
  0,
  0,
  0,
  0,
  1, //
);

/// Degrees (x, y, z) of [r] = Ry · Rx · Rz (rig.dart's euler).
(double, double, double) _euler(Matrix4 r) => anglesOfRows(
  m00: r.entry(0, 0),
  m02: r.entry(0, 2),
  m10: r.entry(1, 0),
  m11: r.entry(1, 1),
  m12: r.entry(1, 2),
  m20: r.entry(2, 0),
  m22: r.entry(2, 2),
);

// ------------------------------------------------------- the Gear stance

const gearStanceId = 'gearStance';

/// When (seconds into [gearStance]) its shield arm is aside or blocking.
final List<(double, double, Pose)> _stanceArms = [];

/// When (seconds into the stance with a wand) the wand is drawn on, and
/// when it raises the wall (true).
final List<(double, double, double, double, double, bool)> _stanceWand = [];

Move _played(String id) => jrpgMoves.firstWhere((m) => m.id == id);

/// One part of a stance: a move's keys from [from] to [to] seconds, after
/// a [gap] to blend in.
typedef _Part = (Move, {double gap, double from, double? to});

/// [parts] one after another, as one move's keys; [onPart] hears where
/// (seconds) each part starts and ends.
List<(double, Pose)> _chain(
  List<_Part> parts, [
  void Function(int i, double from, double to)? onPart,
]) {
  final keys = <(double, Pose)>[];
  var at = 0.0;
  for (final (i, (m, :gap, :from, :to)) in parts.indexed) {
    final end = to ?? m.duration;
    at += gap;
    final start = at;
    for (final (t, k) in m.keys) {
      if (t < from - 1e-9 || t > end + 1e-9) continue;
      final when = start + t - from;
      if (keys.isNotEmpty && when <= keys.last.$1 + 1e-6) continue;
      keys.add((when, k));
    }
    at = start + end - from;
    onPart?.call(i, start, at);
  }
  return keys;
}

/// The Gear page's turn-based stance: the battle idle with the gear on,
/// waiting its turn; now and then an attack, and later a block behind
/// the shield; then back to waiting.
final Move gearStance = () {
  final idle = _played('battleIdle');
  final keys = _chain(
    [
      (idle, gap: 0, from: 0, to: null),
      (idle, gap: 0, from: 0, to: null),
      (_played('attack'), gap: 0, from: 0, to: null),
      (idle, gap: 0, from: 0, to: null),
      (idle, gap: 0, from: 0, to: null),
      (_played('guard'), gap: 0.3, from: 0, to: 1.5),
      (idle, gap: 0.4, from: 0, to: null),
    ],
    (i, from, to) {
      if (i == 2) _stanceArms.add((from + 0.05, to - 0.15, shieldAside));
      if (i == 5) _stanceArms.add((from - 0.05, to + 0.05, shieldBlock));
    },
  );
  return Move(
    gearStanceId,
    'Battle stance (loop; sword, shield; attacks, blocks)',
    keys.last.$1,
    keys,
  );
}();

/// The loadouts whose stance is put together from their own variants
/// (sword and shield: [gearStance] with the shield arm's guard).
const _ownStance = {
  Loadout.unarmed,
  Loadout.sword,
  Loadout.dualSword,
  Loadout.vape,
};

final _stances = <Loadout, Move>{};

/// The stance for [l]: its battle idle, its attack (a wand: a cast; bare
/// hands: a punch) and its guard (a wand: defensive magic), as
/// [gearStance] strings them.
Move _stanceFor(Loadout l) => _stances[l] ??= () {
  Move v(String id) => _variant(moveById(id) ?? _played(id), l, shield: false);
  final idle = v('battleIdle');
  final wand = l == Loadout.vape;
  final act = switch (l) {
    Loadout.vape => v('castMagic'),
    Loadout.unarmed => _keyed(
      moveById('punch')!,
      (k) => {...idle.keys.first.$2, ...k},
    ),
    _ => v('attack'),
  };
  final keys = _chain(
    [
      (idle, gap: 0, from: 0, to: null),
      (idle, gap: 0, from: 0, to: null),
      (act, gap: l == Loadout.unarmed ? 0.25 : 0, from: 0, to: null),
      (idle, gap: 0, from: 0, to: null),
      (idle, gap: 0, from: 0, to: null),
      if (wand)
        // (the arm as the empty hand goes in it: [_wandsUp])
        (
          _keyed(_played('defendMagic'), _wandCasts),
          gap: 0.2,
          from: 0,
          to: null,
        )
      else
        (v('guard'), gap: 0.3, from: 0, to: 1.5),
      (idle, gap: 0.4, from: 0, to: null),
    ],
    (i, from, to) {
      if (!wand) return;
      if (i == 2) {
        _stanceWand.add((
          from - 0.55,
          from + 0.2,
          from + 1.6,
          from + 2.3,
          from + 0.7,
          false,
        ));
      }
      if (i == 5) {
        _stanceWand.add((
          from - 0.75,
          from + 0.05,
          to,
          to + 0.8,
          from + 0.85,
          true,
        ));
      }
    },
  );
  return Move(
    gearStanceId,
    'Battle stance (loop; ${l.label}; '
    '${wand ? 'casts, shields' : 'attacks, blocks'})',
    keys.last.$1,
    keys,
  );
}();

/// The moves this file adds to the catalogue.
List<Move> get gearMoves => [gearStance, ...vapeMoves];
