// Copied unchanged from apps/puppet_stage/lib/src/hand_place.dart (Character Creator's
// minimal move player; keep in step with Puppet Stage).
// Hands put where they have to be. A hand posed by angles lands somewhere
// else on every body: a kid's short arm puts a mic on top of the head, and
// two hands that clap on one figure pass through each other on the next.
// Here the arms of such a move are solved, key by key, on the figure the
// clip is built for:
//
//  * a mic held to the mouth: the fist a little in front of the lips and
//    just under them, the grip pointing at them, riding with every nod;
//  * a vape wand to the lips (moves_vape.dart, added here): the same, for
//    the keys of the draw only, its mouthpiece end at the lips, blended
//    in from the keyed arm and back out to it;
//  * clapping: the palms turned to face each other, the fingers side by
//    side, meeting flat and exactly at their surfaces, a short way apart
//    again after the hit and wide before the next.
//  * folded arms: one fore arm lying over the other, the under one
//    against the chest, each hand out past the other elbow, so the arms
//    rest on each other instead of passing through;
//  * fore arms on the knees (a low squat), the hands hanging;
//  * two hands on one grip (a sword): they go where the keys send them,
//    but round the head, never through it, elbows out.
//  * a paintbrush (moves_brush.dart, added here): the brush put where
//    the move wants it, its grip in the right fist and, a staff brush,
//    the left fist on its second grip.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show WeaponKind, cupRest, weaponType;
import 'package:engine3d/engine3d.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import 'energy_clear.dart';
import 'moves_gun.dart';
import 'moves_brush.dart'
    show BrushFigure, BrushHold, BrushSolve, brushHolds, brushSolved, heldBrush;
import 'moves_energy.dart' show energyHands;
import 'moves_everyday.dart' show everydayHands;
import 'moves_emotion.dart'
    show
        EmotionTouch,
        Spot,
        emotionFolded,
        emotionKneel,
        emotionKnees,
        emotionLap,
        emotionLowHands,
        emotionPalms,
        emotionPalmsUp,
        emotionTouch,
        photoSeat;

import 'moves_manners.dart'
    show
        fallOnHands,
        floorHands,
        foldedHands,
        foreheadDown,
        palmHands,
        thighHands;
import 'moves_vape.dart' show wandAtLips;
import 'moves_wheel.dart';
import 'potion_prop.dart' show potionAxis, potionBody, potionHand, potionMouth;
import 'skin_bones.dart';
import 'stack_track.dart';
import 'spacing.dart' show armInBody, measureRoom, measuredClosely;

part 'hand_everyday.dart';
part 'hand_wheel.dart';

/// The moves whose right hand holds a mic to the mouth.
const _micMoves = {'rapMic', 'victoryMic'};

/// The moves whose right hand holds a bottle to the lips, and when
/// (seconds; blended in and out as a vape draw is): its mouth at the
/// lips, held in the fist and tipped up ([_drink]).
const _drinkMoves = {'drinkPotion': (from: 0.55, to: 1.6)};

({double from, double to})? _atLips(String id) =>
    _drinkMoves[id] ?? wandAtLips(id);

/// Clapping: the phases (0 to 1 round the loop) of the hits, and whether
/// the hands are over the head.
const _clapMoves = <String, (List<double>, bool)>{
  'clap': ([0.5], false),
  'clapHigh': ([0.25, 0.75], true),
  'victoryClap': ([0.25, 0.75], true),
};

/// Moves that stand with the arms folded, and that hold one thing in both
/// hands.
const _foldMoves = {'stance', 'leanWall'};
const _gripMoves = {'swordCut'};

/// The hand joints [placeHands] turns in move [id] (a clip of it needs
/// their channels).
Set<String> placedHands(String id) =>
    _micMoves.contains(id) || _atLips(id) != null
    ? const {'handR'}
    : _clapMoves.containsKey(id) ||
          energyHands.containsKey(id) ||
          photoSeat.containsKey(id) ||
          everydayHands.containsKey(id) ||
          brushHolds.containsKey(id) ||
          gunHoldOf(id) != null ||
          emotionTouch.containsKey(id) ||
          id == wheelId ||
          foldedHands.containsKey(id) ||
          emotionLowHands.containsKey(id) ||
          emotionPalms.containsKey(id) ||
          emotionFolded.contains(id) ||
          palmHands.containsKey(id) ||
          floorHands.containsKey(id) ||
          fallOnHands.containsKey(id) ||
          thighHands.containsKey(id) ||
          emotionLap.containsKey(id) ||
          _foldMoves.contains(id) ||
          emotionKnees.contains(id) ||
          _gripMoves.contains(id)
    ? const {'handL', 'handR'}
    : const {};

/// From the lips to the middle of the fist that holds the mic (metres).
const _lipsToGrip = 0.085;

/// Half a slim vape wand's thickness (metres, in a hand 10.5 cm wide).
const _slimPen = 0.0119;

/// From the lips to the middle of the fist that holds a vape wand to
/// them (metres, Juno's size): a pen's mouthpiece end is about this far
/// along the wand from the grip (a longer wand's goes a little between
/// the lips, as a mouthpiece does).
const _lipsToWand = 0.15;

/// How long (seconds) a vape draw's arm takes to blend from its keys to
/// the hand at the lips, and back.
const _wandBlend = 0.22;

/// How a wand's reach from its grip (its own metres, unscaled) counts as
/// oversized, 0 to 1: as gear_moves.dart's gearBigness reads it (an
/// ordinary ray gun's to the Weapon Creator's biggest).
const _wandNormal = 0.18, _wandLargest = 0.45;

/// How far short of the lips (metres, Juno's size) the largest wand's
/// mouthpiece is held as the arm blends in from its keys and back out.
const _bigAway = 0.25;

/// The wand in the fist [hand] (a mesh of its own under the hand joint,
/// not the figure's skin), if one is, in the hand joint's frame: the
/// middle of its mouthpiece's end (the end furthest from the grip), the
/// way the mouthpiece points, and how oversized the wand is (0: an
/// ordinary wand).
({
  Vector3 tip,
  Vector3 axis,
  double big,
  List<Vector3> points,
  List<Vector3> ends,
  List<Vector3> all,
})?
_heldWand(Node hand, {bool fromGrip = false}) {
  ({
    Vector3 tip,
    Vector3 axis,
    double big,
    List<Vector3> points,
    List<Vector3> ends,
    List<Vector3> all,
  })?
  found;
  for (final child in hand.children) {
    child.visit(Matrix4.identity(), (n, local) {
      final mesh = n.mesh;
      if (found != null || mesh == null || n.skin != null) return;
      final p = mesh.positions;
      Vector3 v(int i) => Vector3(p[i], p[i + 1], p[i + 2]);
      var far = -1.0;
      var at = 0;
      for (var i = 0; i + 2 < p.length; i += 3) {
        // (from the hand joint; [fromGrip]: from the wand's own middle)
        final d = fromGrip
            ? p[i] * p[i] + p[i + 1] * p[i + 1] + p[i + 2] * p[i + 2]
            : local.transformed3(v(i)).length2;
        if (d > far) {
          far = d;
          at = i;
        }
      }
      if (far < 0) return;
      final end = v(at);
      final reach = fromGrip ? math.sqrt(far) : end.length;
      // The mouthpiece: what is near the end (its middle), and the stretch
      // of wand behind it (the way it points from there).
      Vector3 middle(double within) {
        final sum = Vector3.zero();
        var count = 0;
        for (var i = 0; i + 2 < p.length; i += 3) {
          if ((v(i) - end).length < within) {
            sum.add(v(i));
            count++;
          }
        }
        return sum / count.toDouble();
      }

      final near = middle(reach * 0.06), behind = middle(reach * 0.25);
      var axis = near - behind;
      if (axis.length2 < 1e-10) axis = end.clone();
      axis.normalize();
      final tip = fromGrip ? near + axis * (end - near).dot(axis) : end;
      final turn = local.getRotation();
      found = (
        tip: local.transformed3(tip),
        axis: turn.transformed(axis).normalized(),
        points: [
          for (
            var i = 0;
            i + 2 < p.length;
            i += 3 * math.max(1, p.length ~/ 120)
          )
            local.transformed3(v(i)),
        ],
        // (every point of its end, the last quarter of its reach)
        ends: [
          for (var i = 0; i + 2 < p.length; i += 3)
            if ((v(i) - end).length < reach * 0.25) local.transformed3(v(i)),
        ],
        // (every point, each place once)
        all: [
          for (final k in {
            for (var i = 0; i + 2 < p.length; i += 3)
              (p[i] * 1e4).round() * 1000003 * 1000003 +
                      (p[i + 1] * 1e4).round() * 1000003 +
                      (p[i + 2] * 1e4).round():
                  i,
          }.values)
            local.transformed3(v(k)),
        ],
        big: ((reach - _wandNormal) / (_wandLargest - _wandNormal)).clamp(
          0.0,
          1.0,
        ),
      );
    });
  }
  return found;
}

/// The mouth of the figure under [root]: the point on its lips a vape
/// wand's mouthpiece is put to (the right arm's draws, [placeHands]), in
/// its `head` joint's own frame (metres, the figure's own size), read off
/// the figure standing at rest ([toRest]: it is left so). Smoke blown
/// from the mouth starts here (moves_vape.dart's cuePoint, EXPORTS.md).
/// None without a head or a right fore arm, or with [measured] when the
/// head has no skin to read the lips off (a guess from its size is given
/// otherwise).
Vector3? mouthInHead(
  Node root,
  Map<String, Node> joints,
  void Function() toRest, {
  bool measured = false,
}) {
  final head = joints['head'];
  final lower = joints['lowerArmR'], hand = joints['handR'];
  if (head == null || lower == null || hand == null) return null;
  toRest();
  if (measured && _skinOf(root, head, only: 'head').length < 4) return null;
  final rest = _worlds(root);
  // (the figure's size as the draws read it: its fore arm, Juno's 0.235)
  final size =
      (rest[hand.name]!.getTranslation() - rest[lower.name]!.getTranslation())
          .length /
      0.235;
  final hr = rest[head.name]!;
  return Matrix4.inverted(hr)
      .transformed3(_lips(root, head, hr.getTranslation(), size));
}

/// The lips of the figure under [root] in [head]'s own frame, the figure
/// standing at rest ([toRest]); [size]: the figure's size (Juno 1).
Vector3 lipsInHead(Node root, Node head, double size, void Function() toRest) {
  toRest();
  final rest = _worlds(root);
  final hr = rest[head.name]!;
  return Matrix4.inverted(hr)
      .transformed3(_lips(root, head, hr.getTranslation(), size));
}

Quaternion _arc(Vector3 from, Vector3 to) {
  final d = from.dot(to);
  if (d > 0.999999) return Quaternion.identity();
  if (d < -0.999999) {
    var side = from.cross(Vector3(1, 0, 0));
    if (side.length2 < 1e-6) side = from.cross(Vector3(0, 1, 0));
    return Quaternion.axisAngle(side.normalized(), math.pi);
  }
  final axis = from.cross(to).normalized();
  return Quaternion.axisAngle(axis, math.acos(d.clamp(-1.0, 1.0)));
}

Quaternion _turn(Matrix4 world) =>
    Quaternion.fromRotation(world.getRotation())..normalize();

Quaternion _frame(Vector3 x, Vector3 y, Vector3 z) => _turn(
  Matrix4(x.x, x.y, x.z, 0, y.x, y.y, y.z, 0, z.x, z.y, z.z, 0, 0, 0, 0, 1),
);

Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
  }
  return out;
}

/// The skin that follows [joint] (nearly) alone, as the figure stands at
/// rest; [only] keeps to the meshes whose name has it, if any does;
/// [least]: how much of a point's weight the joint must have.
List<Vector3> _skinOf(
  Node root,
  Node joint, {
  String? only,
  double least = 0.9,
}) {
  List<Vector3> scan(bool named) {
    final out = <Vector3>[];
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, _) {
        final mesh = n.mesh, skin = n.skin;
        if (mesh == null || skin == null) return;
        if (named && !n.name.toLowerCase().contains(only!)) return;
        final at = skin.joints.indexOf(joint);
        if (at < 0) return;
        final per = skin.jointIndices.length ~/ mesh.vertexCount;
        for (var v = 0; v < mesh.vertexCount; v++) {
          var w = 0.0;
          for (var k = 0; k < per; k++) {
            if (skin.jointIndices[v * per + k] == at) {
              w += skin.weights[v * per + k];
            }
          }
          if (w < least) continue;
          out.add(
            Vector3(
              skin.bindPositions[v * 3],
              skin.bindPositions[v * 3 + 1],
              skin.bindPositions[v * 3 + 2],
            ),
          );
        }
      });
    }
    return out;
  }

  if (only != null) {
    final named = scan(true);
    if (named.isNotEmpty) return named;
  }
  return scan(false);
}

/// Every skin's points as [root] is posed now, seen through [view].
Map<Skin, Float32List> _skinned(Node root, Matrix4 view) {
  final out = <Skin, Float32List>{};
  // (by the joint itself: some have no name)
  final w = <Node, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, m) => w[n] = m.clone());
  }
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, _) {
      final mesh = n.mesh, skin = n.skin;
      if (mesh == null || skin == null) return;
      final mats = [
        for (final (i, j) in skin.joints.indexed)
          (view * w[j]! * skin.inverseBind[i] as Matrix4).storage,
      ];
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      final bind = skin.bindPositions;
      final p = Float32List(bind.length);
      for (var v = 0; v < mesh.vertexCount; v++) {
        final x = bind[v * 3], y = bind[v * 3 + 1], z = bind[v * 3 + 2];
        for (var k = 0; k < per; k++) {
          final share = skin.weights[v * per + k];
          if (share == 0) continue;
          final m = mats[skin.jointIndices[v * per + k]];
          for (var a = 0; a < 3; a++) {
            p[v * 3 + a] +=
                share * (m[a] * x + m[4 + a] * y + m[8 + a] * z + m[12 + a]);
          }
        }
      }
      out[skin] = p;
    });
  }
  return out;
}

/// Where the lips are (the figure standing at rest): read off the front
/// of the head's own skin, a sixth of the way up from the chin. A figure
/// without a skinned head gets a guess from its size.
Vector3 _lips(Node root, Node head, Vector3 at, double size) {
  final skin = _skinOf(root, head, only: 'head');
  var top = at.y;
  final front = <(double, double)>[];
  for (final p in skin) {
    top = math.max(top, p.y);
    if ((p.x - at.x).abs() < 0.025 * size && p.z > at.z) {
      front.add((p.y, p.z - at.z));
    }
  }
  if (front.length < 4) return at + Vector3(0, 0.06 * size, 0.11 * size);
  var reach = 0.0;
  for (final p in front) {
    reach = math.max(reach, p.$2);
  }
  var chin = top;
  for (final p in front) {
    if (p.$2 > reach * 0.5) chin = math.min(chin, p.$1);
  }
  final tall = top - chin;
  final y = chin + tall * 0.17;
  var z = 0.0;
  for (final p in front) {
    if ((p.$1 - y).abs() < tall * 0.05) z = math.max(z, p.$2);
  }
  if (z == 0) z = reach * 0.88;
  return Vector3(at.x, y, at.z + z);
}

/// One arm of the figure, as it is made: its joints, their channels in
/// the clip, and how long its bones are.
class _Arm {
  _Arm(this.side, this.upper, this.lower, this.hand, this.cu, this.cl, this.ch);

  static _Arm? of(String side, Map<String, Node> joints, AnimationClip clip) {
    final upper = joints['upperArm$side'];
    final lower = joints['lowerArm$side'];
    final hand = joints['hand$side'];
    if (upper == null || lower == null || hand == null) return null;
    Channel? of(Node n) {
      for (final ch in clip.channels) {
        if (ch.target == n && ch.path == AnimPath.rotation) return ch;
      }
      return null;
    }

    final cu = of(upper), cl = of(lower), ch = of(hand);
    if (cu == null || cl == null || ch == null) return null;
    return _Arm(side, upper, lower, hand, cu, cl, ch);
  }

  final String side;
  final Node upper, lower, hand;
  final Channel cu, cl, ch;
  late double l1, l2;
  late Quaternion ru, rl, rh;

  /// The wrist at rest (straight): the way the hand's bone runs, and the
  /// ways its palm side and its thumb side face, in the world.
  late Vector3 d0, n0, t0;

  /// Where the last [solve] put the elbow, the way the fore arm runs from
  /// it (the world), and how far the hand was turned round the fore arm
  /// from how an arm bent so holds it (radians).
  Vector3 elbowAt = Vector3.zero(), foreWay = Vector3(0, -1, 0);
  double twistAt = 0;

  /// 1 for the figure's left arm (at +x), -1 for its right.
  double get sign => side == 'L' ? 1 : -1;

  void measure(Map<String, Matrix4> rest) {
    final s = rest[upper.name]!.getTranslation();
    final e = rest[lower.name]!.getTranslation();
    final w = rest[hand.name]!.getTranslation();
    l1 = (e - s).length;
    l2 = (w - e).length;
    d0 = (w - e).normalized();
    n0 = (Vector3(1, 0, 0) - d0 * d0.x).normalized();
    t0 = d0.cross(n0).normalized();
    ru = _turn(rest[upper.name]!);
    rl = _turn(rest[lower.name]!);
    rh = _turn(rest[hand.name]!);
  }

  /// How thick the fore arm is (its skin's distance from the bone).
  double thick(Node root, Map<String, Matrix4> rest) {
    final a = rest[lower.name]!.getTranslation();
    final b = rest[hand.name]!.getTranslation();
    final skin = _skinOf(root, lower);
    if (skin.length < 6) return 0.035 * l2 / 0.235;
    final ab = b - a;
    final d = [
      for (final p in skin)
        (p - (a + ab * ((p - a).dot(ab) / ab.length2).clamp(0.0, 1.0))).length,
    ]..sort();
    return d[(d.length * 0.6).floor()];
  }

  /// The arm with its wrist at [wrist] (as near as it reaches), the elbow
  /// towards [pole], the hand turned by [turn] from how it hangs at rest.
  /// Returns the three joints' turns in the world, and how far the wrist
  /// is bent (radians).
  (Quaternion, Quaternion, Quaternion, double) solve(
    Map<String, Matrix4> w,
    Vector3 wrist,
    Vector3 pole,
    Quaternion? turn, {
    bool alongFore = false,
  }) {
    final shoulder = w[upper.name]!.getTranslation();
    var to = wrist - shoulder;
    var d = to.length;
    final most = (l1 + l2) * 0.985;
    if (d > most) {
      to = to * (most / d);
      d = most;
    }
    final along = to / d;
    final x = (d * d + l1 * l1 - l2 * l2) / (2 * d);
    final high = math.sqrt(math.max(0, l1 * l1 - x * x));
    var out = pole - along * pole.dot(along);
    if (out.length2 < 1e-8) out = Vector3(0, -1, 0) - along * -along.y;
    out.normalize();
    final elbow = along * x + out * high;
    final u = elbow.normalized();
    final f = (to - elbow).normalized();
    elbowAt = shoulder + elbow;
    foreWay = f;
    // (the upper arm's frame square: out is square to the line from the
    // shoulder to the wrist, not to the bone, so it is squared to the bone
    // here; left as it was, the turn read from the frame swung the elbow,
    // and the wrist landed up to ten centimetres from where it was sent)
    final yu = -u;
    final xu = yu.cross(-out).normalized();
    final zu = xu.cross(yu).normalized();
    final yl = -f;
    final zl = xu.cross(yl).normalized();
    var fore = _frame(xu, yl, zl);
    // (no turn given: the hand goes on straight from the fore arm)
    final hand = turn ?? fore;
    final rel = fore.conjugated() * hand;
    final half = rel.w < 0
        ? math.atan2(-rel.y, -rel.w)
        : math.atan2(rel.y, rel.w);
    twistAt = 2 * math.atan2(rel.y.abs(), rel.w.abs());
    if (alongFore) {
      // (the hand's turn round the fore arm shared with it, half each: a
      // fore arm turns along its length, not all at the wrist)
      fore = fore * Quaternion.axisAngle(Vector3(0, 1, 0), half);
    }
    return (
      _frame(xu, yu, zu),
      fore,
      hand,
      math.acos(f.dot(_rot(hand, Vector3(0, -1, 0))).clamp(-1.0, 1.0)),
    );
  }

  /// How the wrist is bent with the hand turned [hand] from how it hangs
  /// and the fore arm as the last [solve] put it (radians): toward the
  /// palm or the back of the hand, and toward the thumb or the little
  /// finger.
  (double, double) bent(Quaternion hand) {
    final g = _rot(hand.conjugated(), foreWay);
    final along = g.dot(d0);
    return (
      math.atan2(g.dot(n0), along).abs(),
      math.atan2(g.dot(t0), along).abs(),
    );
  }

  void _put(Channel c, int i, Quaternion q) {
    if (i > 0) {
      final v = c.values;
      final dot =
          v[i * 4 - 4] * q.x +
          v[i * 4 - 3] * q.y +
          v[i * 4 - 2] * q.z +
          v[i * 4 - 1] * q.w;
      if (dot < 0) q = Quaternion(-q.x, -q.y, -q.z, -q.w);
    }
    c.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
  }

  /// How far the keys turn the upper arm and the fore arm from where
  /// [solve] puts them for the very same wrist and elbow ([got]: solved for
  /// the keyed pose [w]). A nearly straight arm has no clear way for its
  /// elbow to point, so the two can be half a turn round the arm apart.
  (Quaternion, Quaternion) keyedTurn(
    Map<String, Matrix4> w,
    (Quaternion, Quaternion, Quaternion, double) got,
  ) => (
    (got.$1 * ru).conjugated() * _turn(w[upper.name]!),
    (got.$2 * rl).conjugated() * _turn(w[lower.name]!),
  );

  /// Writes what [solve] found into key [i], the upper and the fore arm
  /// turned on by [own] (in their own axes).
  void put(
    int i,
    Map<String, Matrix4> w,
    (Quaternion, Quaternion, Quaternion, double) got, {
    (Quaternion, Quaternion)? own,
  }) {
    // What the shoulder hangs from, as it is turned in this key.
    final above = _turn(w[upper.name]!) * upper.rotation.conjugated();
    var uw = got.$1 * ru, lw = got.$2 * rl;
    final hw = got.$3 * rh;
    if (own != null) {
      uw = uw * own.$1;
      lw = lw * own.$2;
    }
    _put(cu, i, (above.conjugated() * uw)..normalize());
    _put(cl, i, (uw.conjugated() * lw)..normalize());
    _put(ch, i, (lw.conjugated() * hw)..normalize());
  }
}

/// Whether a vape wand is in the right hand of the figure (as
/// `attachWeapon` and `facetRig` name what they put there): not a sword, a
/// brush or anything else held.
bool holdsWand(Map<String, Node> joints) {
  final hand = joints['handR'];
  if (hand == null) return false;
  return hand.children.any(
    (n) =>
        n.mesh != null &&
        n.name.startsWith('weapon ') &&
        weaponType(n.name.substring(7))?.kind == WeaponKind.vape,
  );
}

/// Keeps the vape wand in the hand out of the fore arm that holds it, the
/// trunk and the head, in every one of the [count] keys of [clip] (which has
/// the right arm's joints keyed all alike). [leg]: out of the leg on its
/// side too (the arm hanging). [keepArm]: the arm stays as it is keyed and
/// the wrist alone gives the wand room (the arm only where no wrist does).
/// False: it was clear of them.
bool clearWand(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest, {
  bool leg = false,
  bool keepArm = false,
}) {
  final was = {for (final e in joints.entries) e.key: e.value.rotation.clone()};
  final hips = joints['hips'], at = hips?.position.clone();
  final moved = _vape(
    root,
    joints,
    clip,
    count,
    toRest,
    (_) => 0,
    leg: leg,
    keepArm: keepArm,
  );
  for (final e in was.entries) {
    joints[e.key]!.rotation = e.value;
  }
  if (at != null) hips!.position = at;
  return moved;
}

/// Where a hand has hold of something in a clip, [placeHands] put it there
/// and nothing after may take it off ([steadyArms]): at [t] seconds, the
/// middle of its grip ([at]) and the way what it holds runs ([along]), both
/// in the hand's own frame. The hand may be turned round it, not moved.
typedef HandHold = ({double t, Vector3 at, Vector3 along});

/// For each clip, the holds of each hand (`L`, `R`), in time order.
final handHolds = Expando<Map<String, List<HandHold>>>();

/// Notes that [arm]'s hand, as [clip] has it at [t], holds something that
/// runs [along] (the world) through [grip] (the hand's own frame).
void _holdsOn(
  Node root,
  AnimationClip clip,
  _Arm arm,
  double t,
  Vector3 grip,
  Vector3 along,
) {
  final hand = _turn(_worlds(root)[arm.hand.name]!);
  final sides = handHolds[clip] ??= {};
  (sides[arm.side] ??= []).add((
    t: t,
    at: grip.clone(),
    along: _rot(hand.conjugated(), along.normalized()),
  ));
}

/// Solves the arms of move [id], if it is one whose hands are placed, in
/// every one of the [count] keys of [clip] for the figure under [root].
/// [toRest] stands the figure as it was made.
void placeHands(
  String id,
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
) {
  final clap = _clapMoves[id];
  // (the cartwheel's are, once the body is on the floor: hand_wheel.dart)
  if (placedHands(id).isEmpty || id == wheelId) return;
  final was = {for (final e in joints.entries) e.key: e.value.rotation.clone()};
  final hips = joints['hips'];
  final at = hips?.position.clone();
  if (everydayHands[id] case final aims?) {
    _everyday(root, joints, clip, count, toRest, aims);
  } else if (clap != null) {
    _clap(root, joints, clip, count, toRest, clap.$1, clap.$2);
  } else if (photoSeat[id] case final feet?) {
    _sitBack(root, joints, clip, count, toRest, feet);
  } else if (emotionTouch[id] case final t?) {
    if (emotionKneel.contains(id)) _kneelOnFloor(root, joints, clip, count);
    _touch(root, joints, clip, count, toRest, t);
  } else if (foldedHands[id] ?? emotionLowHands[id] case final k?) {
    _folded(root, joints, clip, count, toRest, k);
  } else if (palmHands[id] ?? emotionPalms[id] case final k?) {
    _palms(root, joints, clip, count, toRest, k, up: emotionPalmsUp[id] ?? 0);
  } else if (fallOnHands[id] case final k?) {
    _sinkBack(root, joints, clip, toRest, k);
    _onFloor(root, joints, clip, count, toRest, k, underShoulders: true);
    _headClear(root, joints, clip, count, toRest, faceUp: true);
  } else if (floorHands[id] case final k?) {
    _kneelOnFloor(
      root,
      joints,
      clip,
      count,
      settle: _kneelSettles[id],
      knees: measuredClosely(root) ? _kneesDownClose[id] : null,
    );
    var head = foreheadDown[id];
    if (head != null) {
      final before = [
        for (final c in clip.channels) Float32List.fromList(c.values),
      ];
      _foreheadDown(root, joints, clip, count, toRest, head);
      if (!_dogezaReach(root, joints, clip, count, toRest, head)) {
        // A body whose arms cannot reach under its forehead (a big head
        // on short arms): a shallower bow, the hands flat on the floor
        // before the knees and the head bowed low, off the floor.
        for (final (i, c) in clip.channels.indexed) {
          c.values.setAll(0, before[i]);
        }
        head = null;
      }
    }
    if (thighHands[id] case final t?) {
      _onThighs(root, joints, clip, count, toRest, t);
    }
    _onFloor(
      root,
      joints,
      clip,
      count,
      toRest,
      k,
      byHead: head?.firstWhere((e) => e.$2 >= 1).$1,
    );
    // (where the back went on down for short arms, the head stays up)
    if (head == null) {
      // (a shallower dogeza keeps it clearly up)
      _headClear(
        root,
        joints,
        clip,
        count,
        toRest,
        above: foreheadDown.containsKey(id) ? 0.06 : 0.01,
      );
    }
  } else if (thighHands[id] ?? emotionLap[id] case final t?) {
    _kneelOnFloor(
      root,
      joints,
      clip,
      count,
      settle: _kneelSettles[id],
      knees: (measuredClosely(root) ? _kneesDownClose : _kneesDown)[id],
    );
    _onThighs(root, joints, clip, count, toRest, t);
  } else if (_foldMoves.contains(id) || emotionFolded.contains(id)) {
    _fold(
      root,
      joints,
      clip,
      count,
      toRest,
      crossed: id == 'stance',
      tucked:
          emotionFolded.contains(id) ||
          (id == 'leanWall' && measuredClosely(root)),
    );
  } else if (emotionKnees.contains(id)) {
    _onKnees(root, joints, clip, count, toRest);
  } else if (_gripMoves.contains(id)) {
    _grip(root, joints, clip, count, toRest);
  } else if (energyHands[id] case final k?) {
    _energy(root, joints, clip, count, toRest, k.mode, k.keys);
  } else if (brushHolds[id] case final hold?) {
    _brush(root, joints, clip, count, toRest, hold);
  } else if (gunHoldOf(id) case final hold?) {
    _gun(root, joints, clip, count, toRest, hold);
  } else if (_atLips(id) case final v?) {
    double weight(double t) {
      if (t < v.from - _wandBlend || t > v.to + _wandBlend) return 0;
      if (t < v.from) return 1 - (v.from - t) / _wandBlend;
      if (t > v.to) return 1 - (t - v.to) / _wandBlend;
      return 1;
    }

    if (_drinkMoves.containsKey(id)) {
      _drink(root, joints, clip, count, toRest, weight);
    } else {
      _vape(root, joints, clip, count, toRest, weight);
    }
  } else {
    _mic(root, joints, clip, count, toRest);
  }
  for (final e in was.entries) {
    joints[e.key]!.rotation = e.value;
  }
  if (hips != null && at != null) hips.position = at;
}

/// The right fist to the lips: a mic (its head at them), or with [wand]
/// a vape wand's mouthpiece end, in the keys [weight] gives (0: as keyed,
/// 1: placed; by the key's time; none: every key placed).
void _mic(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest, {
  bool wand = false,
  double Function(double t)? weight,
}) {
  final head = joints['head'];
  final body = joints['chest'] ?? joints['spine'];
  final arm = _Arm.of('R', joints, clip);
  if (head == null || arm == null) return;
  toRest();
  final rest = _worlds(root);
  arm.measure(rest);
  final size = arm.l2 / 0.235;
  // (the mouth: where the smoke starts too, mouthInHead)
  final lips = mouthInHead(root, joints, toRest)!;
  // In the fist (the figure at rest, arms down): the mic runs forward and
  // a little up through the grip, which is below the wrist.
  // (A wand runs along +z of its grip, leaning towards the finger tips
  // as a sword's grip is seated: character_kit's swordSeat, 20 degrees.)
  final mic = wand
      ? Vector3(0, -math.sin(20 * math.pi / 180), math.cos(20 * math.pi / 180))
      : Vector3(0, 0.15, 1).normalized();
  final grip = wand
      ? Vector3(0.025 * size, -0.088 * size, 0.003 * size)
      : Vector3(0, -0.085 * size, 0.02 * size);
  final pole = Vector3(-0.6, -0.75, -0.15);
  // An oversized wand (in the fist now): its own mouthpiece, not a pen's
  // length along the grip, goes to the lips, pointing straight in, and
  // the rest of the wand is held out in front of the face and below it.
  // (Ordinary wands, big 0: as before.)
  // (read in the hand's frame, turned as the hand hangs at rest)
  final inHand = _heldWand(arm.hand, fromGrip: true);
  final hang = arm.rh.asRotationMatrix();
  final held = !wand || inHand == null
      ? null
      : (
          tip: hang.transformed(inHand.tip),
          axis: hang.transformed(inHand.axis),
          big: inHand.big,
        );
  final big = held?.big ?? 0.0;
  // (a wand in the hand: its own mouthpiece end and the way it points,
  // whatever its length; none there: a pen's length along the grip)
  final axis = held == null
      ? mic
      : big <= 0
      ? held.axis
      : (mic * (1 - big) + held.axis * big).normalized();
  // (the mouthpiece's end, from the hand joint, before the fist is turned)
  final tip = held == null
      ? grip + mic * (_lipsToWand * size)
      : big <= 0
      ? held.tip
      : grip + mic * (_lipsToWand * size * (1 - big)) + (held.tip - grip) * big;
  // Where the wrist went in the last solve (the world), and the hand's
  // turn.
  var wrist = Vector3.zero();
  var turnNow = Quaternion.identity();
  // How square to the face the mouthpiece went in (1: straight in).
  var square = 1.0;
  // The way the mouthpiece (or the mic) comes to the lips, by the hips
  // (+x the figure's left, +y up, +z ahead): a wand from lower down and
  // further out to the side.
  var approach = wand ? Vector3(0.6, 0.5, -1) : Vector3(0.3, 0.2, -1);

  (Quaternion, Quaternion, Quaternion, double) solve(
    Map<String, Matrix4> w,
    double roll, [
    double away = 0,
    Vector3? fix,
    double keyedBy = 0,
    Matrix4? keyedHand,
  ]) {
    final hw = w[head.name]!;
    // The fist goes where the lips go, and turns half as far as the head
    // does on the body (a nod does not swing the whole arm).
    final hq = _turn(hw);
    var bq = body == null ? hq : _turn(w[body.name]!);
    if (hq.x * bq.x + hq.y * bq.y + hq.z * bq.z + hq.w * bq.w < 0) {
      bq = Quaternion(-bq.x, -bq.y, -bq.z, -bq.w);
    }
    final hr = Quaternion(hq.x + bq.x, hq.y + bq.y, hq.z + bq.z, hq.w + bq.w)
      ..normalize();
    // (a wand comes up the same way whatever the head and the chest do:
    // by the hips)
    final hips = joints['hips'];
    final by = wand && hips != null ? _turn(w[hips.name]!) : hr;
    Vector3 dir(double x, double y, double z) =>
        by.asRotationMatrix().transformed(Vector3(x, y, z)).normalized();
    // (a wand comes up from lower down and further out to the side)
    final a = dir(approach.x, approach.y, approach.z);
    final r = Quaternion.axisAngle(a, roll) * _arc(axis, a);
    final turned = r.asRotationMatrix();
    if (wand) {
      // The mouthpiece's end at the lips ([away] short of them, back along
      // the way it came; further back when the head leans out of the
      // arm's reach, as it does blowing the cloud).
      final lipsW = hw.transformed3(lips.clone());
      final at = lipsW - turned.transformed(tip);
      final shoulder = w[arm.upper.name]!.getTranslation();
      final most = (arm.l1 + arm.l2) * 0.95;
      var off = away;
      if (away > 0) {
        while (off < away + 0.3 && (at - a * off - shoulder).length > most) {
          off += 0.01;
        }
      }
      var hand = at - a * off;
      var turn = r;
      if (keyedBy > 0 && keyedHand != null) {
        // (part way to the keyed hand, [keyedBy] of the way: where it is
        // and how it is turned in the keys)
        final kw = keyedHand;
        var kq = _turn(kw) * arm.rh.conjugated();
        if (kq.x * r.x + kq.y * r.y + kq.z * r.z + kq.w * r.w < 0) {
          kq = Quaternion(-kq.x, -kq.y, -kq.z, -kq.w);
        }
        final s = keyedBy;
        turn = Quaternion(
          r.x * (1 - s) + kq.x * s,
          r.y * (1 - s) + kq.y * s,
          r.z * (1 - s) + kq.z * s,
          r.w * (1 - s) + kq.w * s,
        )..normalize();
        hand = hand * (1 - s) + kw.getTranslation() * s;
      }
      if (big > 0) {
        // (a fat mouthpiece coming in at a slant: its middle at the lips
        // (or on its way to them), its rim on the far side would be in the
        // face, so the wand comes out until no part of its end is behind
        // the lips)
        final out = (hw.transformed3(Vector3(0, 0, 1)) - hw.getTranslation())
            .normalized();
        final m = turn.asRotationMatrix();
        var deepest = 0.0;
        for (final p in inHand!.ends) {
          final q = hand + m.transformed(hang.transformed(p));
          if ((q - lipsW).length > 0.05 * size) continue;
          deepest = math.max(deepest, -(q - lipsW).dot(out));
        }
        hand += out * deepest;
      }
      square = -a.dot(
        (hw.transformed3(Vector3(0, 0, 1)) - hw.getTranslation()).normalized(),
      );
      wrist = hand;
      turnNow = turn;
      return arm.solve(w, fix == null ? hand : hand - fix, pole, turn);
    }
    // (the middle of the fist sits a little above the grip: brought
    // down so the fist, not the wrist, is level with the mouth)
    final g =
        hw.transformed3(lips.clone()) -
        a * _lipsToGrip -
        dir(0, 1, 0) * (0.04 * size);
    return arm.solve(w, g - turned.transformed(grip), pole, r);
  }

  // How the fist is turned round the mic: the turn that bends the wrist
  // least in the first key, kept for the whole move.
  var at = 0;
  if (weight != null) {
    while (at < count - 1 && weight(arm.cu.times[at]) < 1) {
      at++;
    }
  }
  clip.apply(arm.cu.times[at]);
  final first = _worlds(root);
  var roll = 0.0, least = double.infinity;
  // A wand (any size: how it sits in the fist decides how the wrist
  // must bend) also picks the way it comes to the lips: one the arm
  // reaches (the mouthpiece at them, not pulled short or pushed past),
  // the wrist bent as little as can be, nearly straight in, near the
  // usual way, and its body out of the chest and below the mouth.
  // (reached in every key at the lips, a few of them sampled: the head
  // moves as the character draws and blows)
  final most = (arm.l1 + arm.l2) * 0.95;
  final searching = held != null;
  final usual = approach.normalized();
  final ways = !searching
      ? [approach]
      : [
          approach,
          for (var x = 0; x <= 4; x++)
            for (var y = -1; y <= 3; y++) Vector3(x * 0.8, y * 0.6 - 0.3, -1),
        ];
  final samples = <Map<String, Matrix4>>[];
  final blends = <(Map<String, Matrix4>, double, double, Matrix4)>[];
  final spine = joints['spine'], neck = joints['neck'];
  // (the head's height, top to chin, at rest: the ball the wand stays
  // out of round it; and the figure's height, its head's top, by Juno's
  // 1.56 m: how big the body is it stays out of)
  var headH = 0.25 * size, fig = size;
  if (searching) {
    final skin = _skinOf(root, head, only: 'head');
    if (skin.length > 3) {
      var lo = double.infinity, hi = -double.infinity;
      for (final p in skin) {
        lo = math.min(lo, p.y);
        hi = math.max(hi, p.y);
      }
      headH = hi - lo;
      fig = hi / 1.56;
    }
  }
  {
    final placed = [
      for (var i = 0; i < count; i++)
        if ((weight?.call(arm.cu.times[i]) ?? 1) >= 1) i,
    ];
    final stride = math.max(1, (placed.length / 6).ceil());
    for (var n = 0; n < placed.length; n += stride) {
      clip.apply(arm.cu.times[placed[n]]);
      samples.add(_worlds(root));
    }
    if (placed.isNotEmpty) {
      clip.apply(arm.cu.times[placed.last]);
      samples.add(_worlds(root));
    }
    // (an oversized wand's way in and out too, as it is placed below)
    if (searching && big > 0) {
      for (var i = 0; i < count; i++) {
        final u = weight?.call(arm.cu.times[i]) ?? 1;
        if (u <= 0 || u >= 1) continue;
        clip.apply(arm.cu.times[i]);
        final w = _worlds(root);
        blends.add((
          w,
          math.min(1.0, (1 - u) * 2) * _bigAway * size * big,
          (1 - u) * (1 - u),
          w[arm.hand.name]!.clone(),
        ));
      }
    }
  }
  // (and the wand out of the body: no point of it past the lips
  // near them, in the head or in the torso, a little room kept, as
  // the gear checker reads them (test/gear_envelope_test.dart); and
  // below the mouth, not up across the face: how high, on the
  // average over its points)
  // (by where the last solve put the wrist and how it turned the hand)
  (double, double) clear(Map<String, Matrix4> s) {
    final m = turnNow.asRotationMatrix();
    final hw = s[head.name]!;
    final lipsAt = hw.transformed3(lips.clone());
    final face = (hw.transformed3(Vector3(0, 0, 1)) - hw.getTranslation())
        .normalized();
    final headC = hw.transformed3(Vector3(0, headH * 0.45, 0));
    final ta = s[(spine ?? body!).name]!.getTranslation();
    final tb = s[(neck ?? head).name]!.getTranslation();
    final tab = tb - ta;
    final up = tab.normalized();
    final chest = s[(body ?? spine!).name]!.getRotation();
    final side = chest.transformed(Vector3(1, 0, 0));
    final front = chest.transformed(Vector3(0, 0, 1));
    var deepest = -1.0, above = 0.0;
    // (where the wrist lands: as near as the arm reaches)
    final shoulder = s[arm.upper.name]!.getTranslation();
    var at = wrist - shoulder;
    final reach = (arm.l1 + arm.l2) * 0.985;
    if (at.length > reach) at = at.normalized() * reach;
    at += shoulder;
    final pts = [...inHand!.points, ...inHand.all];
    for (final (i, p) in pts.indexed) {
      final q = at + m.transformed(hang.transformed(p));
      if ((q - at).length < 0.16 * fig) continue;
      final d = q - lipsAt;
      final inHead = d.length < 0.05 * fig
          ? -d.dot(face) - 0.009 * fig
          : headH * 0.4 - (q - headC).length;
      var inTorso = -1.0;
      final u = (q - ta).dot(tab) / tab.length2;
      if (u >= 0 && u <= 1) {
        final r = q - (ta + tab * u);
        final x = r.dot(side) / (0.12 * fig), z = r.dot(front) / (0.085 * fig);
        inTorso = (1 - math.sqrt(x * x + z * z)) * 0.085 * fig;
      }
      deepest = math.max(deepest, math.max(inHead, inTorso));
      if (i < inHand.points.length) {
        above += math.max(0.0, d.dot(up) + 0.01 * size);
      }
    }
    return (deepest, above);
  }

  // (one way and turn: the bend, plus what keeps it off)
  // (one way and turn: how far the wand goes into the figure or the arm
  // past its easy reach, at the worst, in metres; and the bend, plus what
  // keeps it near the usual way and below the mouth)
  (double, double) score(Vector3 way, double t) {
    approach = way;
    final got = solve(first, t);
    // (the wrist bent as little as can be, and the hand not twisted
    // round the fore arm past an easy turn, at its worst through the
    // move)
    var worst = got.$4 + _overTwist(got.$2, got.$3);
    var bend = 0.0, into = 0.0;
    if (searching) {
      // (near the usual way: a little for each radian off it)
      bend += 0.5 * math.acos(way.normalized().dot(usual).clamp(-1.0, 1.0));
    }
    if (big > 0) bend += big * 4 * (1 - square);
    void inFigure(Map<String, Matrix4> s) {
      final over = (wrist - s[arm.upper.name]!.getTranslation()).length - most;
      final (deepest, above) = clear(s);
      into = math.max(into, math.max(over, deepest + 0.006 * fig));
      bend += 60 * above / (inHand!.points.length * samples.length * size);
    }

    for (final s in samples) {
      final at = solve(s, t);
      worst = math.max(worst, at.$4 + _overTwist(at.$2, at.$3));
      if (searching && (spine != null || body != null)) inFigure(s);
    }
    for (final (w, away, by, keyedHand) in blends) {
      solve(w, t, away, null, by, keyedHand);
      inFigure(w);
    }
    return (into, bend + worst);
  }

  // The way and turn: among those that keep the wand out of the figure,
  // its room kept or nearly (or, where none can, nearly as far out as
  // the best), the one that bends the wrist least.
  final tried = <(double, double, Vector3, double)>[];
  var best = approach;
  var clearest = double.infinity;
  void pick() {
    final ok = math.max(clearest + 0.002 * fig, 0.008 * fig);
    var cost = double.infinity;
    for (final (into, c, way, t) in tried) {
      if (into > ok || c >= cost) continue;
      cost = c;
      best = way;
      roll = t;
    }
    least = cost;
  }

  void tryOne(Vector3 way, double t) {
    if (!searching) {
      final got = score(way, t).$2;
      if (got < least) {
        least = got;
        roll = t;
        best = way;
      }
      return;
    }
    final (into, c) = score(way, t);
    clearest = math.min(clearest, into);
    tried.add((into, c, way, t));
  }

  if (!searching) {
    for (var k = 0; k < 72; k++) {
      tryOne(approach, k * 2 * math.pi / 72);
    }
  } else {
    // (a coarse look first, then a fine one round the best of it)
    for (final way in ways) {
      for (var k = 0; k < 18; k++) {
        tryOne(way, k * 2 * math.pi / 18);
      }
    }
    pick();
    for (final step in [1.0, 0.5, 0.25]) {
      final near = best, at = roll;
      for (var x = -1; x <= 1; x++) {
        for (var y = -1; y <= 1; y++) {
          final way = near + Vector3(x * 0.4, y * 0.3, 0) * step;
          for (var k = -3; k <= 3; k++) {
            tryOne(way, at + k * step * math.pi / 18);
          }
        }
      }
      pick();
    }
  }
  approach = best;
  // (the keyed arm, read before any key is changed)
  final keyed = [
    for (final c in [arm.cu, arm.cl, arm.ch]) Float32List.fromList(c.values),
  ];
  // (an oversized wand's keys: how far short of the lips, how far toward
  // the keyed hand, the keyed hand, and a push of its own)
  final how = <int, (double, double, Matrix4)>{};
  final push = <int, Vector3>{};
  void place(int i) {
    clip.apply(arm.cu.times[i]);
    final w = _worlds(root);
    final (away, keyedBy, keyedHand) = how[i]!;
    final by = push[i] ?? Vector3.zero();
    arm.put(i, w, solve(w, roll, away, -by, keyedBy, keyedHand));
    // (the arm's solve lands the wrist a few centimetres off, more as it
    // reaches out: with a big wand's mouthpiece that is through the lips
    // or short of them, so the miss is measured and taken back out)
    final want = wrist + by;
    final fix = -by;
    for (var n = 0; n < 3; n++) {
      clip.apply(arm.cu.times[i]);
      final now = _worlds(root);
      final miss = now[arm.hand.name]!.getTranslation() - want;
      fix.add(miss * math.min(1.0, big * 4));
      arm.put(i, now, solve(now, roll, away, fix, keyedBy, keyedHand));
    }
  }

  for (var i = 0; i < count; i++) {
    final u = weight?.call(arm.cu.times[i]) ?? 1;
    if (u <= 0) continue;
    clip.apply(arm.cu.times[i]);
    final w = _worlds(root);
    // (an oversized wand blends in and out along its own approach, its
    // mouthpiece short of the lips, never swept up through them)
    // (and its hand goes from the keyed one to the placed one where it is
    // and as it is turned, the arm solved all the way: the joints' turns
    // mixed would swing the wand's far end through the face)
    final away = math.min(1.0, (1 - u) * 2) * _bigAway * size * big;
    final keyedHand = w[arm.hand.name]!.clone();
    final keyedBy = big > 0 ? (1 - u) * (1 - u) : 0.0;
    if (big > 0) {
      how[i] = (away, keyedBy, keyedHand);
      place(i);
      continue;
    }
    arm.put(i, w, solve(w, roll, away, null, keyedBy, keyedHand));
    if (u >= 1) continue;
    // Part way: the keyed arm turned that far towards the placed one.
    for (final (n, c) in [arm.cu, arm.cl, arm.ch].indexed) {
      final k = keyed[n], v = c.values, o = i * 4;
      var dot = 0.0;
      for (var e = 0; e < 4; e++) {
        dot += k[o + e] * v[o + e];
      }
      final s = dot < 0 ? -u : u;
      final q = Quaternion(
        k[o] * (1 - u) + v[o] * s,
        k[o + 1] * (1 - u) + v[o + 1] * s,
        k[o + 2] * (1 - u) + v[o + 2] * s,
        k[o + 3] * (1 - u) + v[o + 3] * s,
      )..normalize();
      v.setAll(o, [q.x, q.y, q.z, q.w]);
    }
  }
  // Between the keys the clip turns the joints from one to the next and
  // the wand can swing in past the lips, or into the head or the torso,
  // where neither key has it: looked at there (as the gear checker does),
  // the keys on either side are pushed out by as much.
  if (!searching || big <= 0 || how.isEmpty) return;
  // (how deep the wand is in the figure as posed now, and which way out)
  (double, Vector3?) inside() {
    final w = _worlds(root);
    final hw = w[head.name]!, hand = w[arm.hand.name]!;
    final lipsAt = hw.transformed3(lips.clone());
    final face = (hw.transformed3(Vector3(0, 0, 1)) - hw.getTranslation())
        .normalized();
    final headC = hw.transformed3(Vector3(0, headH * 0.45, 0));
    final ta = w[(spine ?? body!).name]!.getTranslation();
    final tab = w[(neck ?? head).name]!.getTranslation() - ta;
    final chest = w[(body ?? spine!).name]!.getRotation();
    final side = chest.transformed(Vector3(1, 0, 0));
    final front = chest.transformed(Vector3(0, 0, 1));
    final grip = hand.getTranslation();
    var deepest = 0.0;
    Vector3? out;
    for (final p in inHand!.all) {
      final q = hand.transformed3(p.clone());
      if ((q - grip).length < 0.16 * fig) continue;
      final d = q - lipsAt;
      if (d.length < 0.05 * fig) {
        if (-d.dot(face) > deepest) (deepest, out) = (-d.dot(face), face);
      } else {
        final c = q - headC;
        final e = headH * 0.4 - c.length;
        if (e > deepest) (deepest, out) = (e, c.normalized());
      }
      final u = (q - ta).dot(tab) / tab.length2;
      if (u < 0 || u > 1) continue;
      final r = q - (ta + tab * u);
      final x = r.dot(side) / (0.12 * fig), z = r.dot(front) / (0.085 * fig);
      final e = (1 - math.sqrt(x * x + z * z)) * 0.085 * fig;
      if (e > deepest) {
        deepest = e;
        out = (side * x + front * z).normalized();
      }
    }
    return (deepest, out);
  }

  for (var pass = 0; pass < 6; pass++) {
    var moved = false;
    for (var i = 0; i + 1 < count; i++) {
      if (!how.containsKey(i) && !how.containsKey(i + 1)) continue;
      var deepest = 0.0;
      Vector3? out;
      final t0 = arm.cu.times[i], t1 = arm.cu.times[i + 1];
      for (final f in const [0.0, 0.2, 0.4, 0.6, 0.8]) {
        clip.apply(t0 + (t1 - t0) * f);
        final (d, o) = inside();
        if (d > deepest) (deepest, out) = (d, o);
      }
      if (out == null || deepest < 0.003 * fig) continue;
      for (final k in [i, i + 1]) {
        if (!how.containsKey(k)) continue;
        // (an arm reaching as far as it goes cannot push further out:
        // the push is turned square to the line from the shoulder)
        clip.apply(arm.cu.times[k]);
        final w = _worlds(root);
        final r =
            w[arm.hand.name]!.getTranslation() -
            w[arm.upper.name]!.getTranslation();
        var by = out * (deepest + 0.002 * fig);
        if (r.length > (arm.l1 + arm.l2) * 0.95) {
          r.normalize();
          final along = by.dot(r);
          if (along > 0) by -= r * along;
        }
        push[k] = (push[k] ?? Vector3.zero()) + by;
        place(k);
      }
      moved = true;
    }
    if (!moved) break;
  }
}

/// How far apart the palms are, 0 to 1 of wide open, [u] of the way from
/// one hit to the next: they stay together a moment, come apart quickly
/// (the rebound) and ease out wide, then swing in faster and faster.
double _apart(double u, double period) {
  final hold = math.min(0.2, 0.03 / period);
  const open = 0.56;
  if (u < hold) return 0;
  if (u < open) {
    final v = (u - hold) / (open - hold);
    return 1 - (1 - v) * (1 - v);
  }
  final v = (u - open) / (1 - open);
  return 1 - v * v;
}

void _clap(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  List<double> hits,
  bool high,
) {
  final body = joints['chest'] ?? joints['spine'];
  final head = joints['head'];
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (body == null || left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final reach = left.l1 + left.l2;
  final size = left.l2 / 0.235;
  // The hands as they hang: how long, and how far the palm stands in from
  // the wrist's middle.
  var long = 0.17 * size, thick = 0.02 * size;
  final wrist = rest[left.hand.name]!.getTranslation();
  final skin = _skinOf(root, left.hand);
  if (skin.length >= 8) {
    var low = wrist.y;
    for (final p in skin) {
      low = math.min(low, p.y);
    }
    long = wrist.y - low;
    var inner = 0.0;
    for (final p in skin) {
      final down = (wrist.y - p.y) / long;
      if (down > 0.3 && down < 0.75 && p.z < wrist.z + 0.01) {
        inner = math.max(inner, wrist.x - p.x);
      }
    }
    if (inner > 0) thick = inner;
  }
  final sl = rest[left.upper.name]!.getTranslation();
  final sr = rest[right.upper.name]!.getTranslation();
  final mid = (sl + sr) * 0.5;
  // Where the palms meet, the way the fingers point there, how wide the
  // hands open and where the elbows go (all for the figure at rest).
  Vector3 meet, fingers, pole;
  double wide;
  if (!high) {
    meet = mid + Vector3(0, -0.24 * reach, 0.6 * reach);
    fingers = Vector3(0, 0.34, 0.94).normalized();
    wide = 0.4 * reach;
    pole = Vector3(0.75, -0.65, 0);
  } else {
    // Over the head if the arms reach that far; if not (a kid's big head
    // and short arms) as high as they do, in front of it.
    var top = mid.y + 0.3 * reach, front = mid.z + 0.2 * reach, back = mid.z;
    if (head != null) {
      final all = _skinOf(root, head);
      if (all.isNotEmpty) {
        top = all.map((p) => p.y).reduce(math.max);
        front = all.map((p) => p.z).reduce(math.max);
        back = all.map((p) => p.z).reduce(math.min);
      }
    }
    fingers = Vector3(0, 1, 0.08).normalized();
    // (the wrists as high as nearly straight arms put them)
    double up(double z) {
      final across = sl.x - thick, deep = z - sl.z;
      final r = reach * 0.96;
      return sl.y +
          math.sqrt(math.max(0, r * r - across * across - deep * deep));
    }

    var z = (front + back) / 2;
    var y = up(z);
    if (y < top + 0.02) {
      z = front + 0.04 * size;
      y = up(z);
      fingers = Vector3(0, 0.85, 0.53).normalized();
    }
    meet = Vector3(0, y, z) + fingers * (long * 0.5);
    wide = 0.62 * reach;
    pole = Vector3(1, -0.15, -0.3);
  }
  final bodyRest = rest[body.name]!;
  final meetIn = Matrix4.inverted(bodyRest).transformed3(meet.clone());
  final restTurn = _turn(bodyRest);
  // The hand hangs fingers down, palm in: turned about the line through
  // both shoulders it points its fingers along [fingers], palm still in.
  final point = Quaternion.axisAngle(
    Vector3(1, 0, 0),
    math.atan2(-fingers.z, -fingers.y),
  );
  final n = count - 1;
  for (var i = 0; i < count; i++) {
    clip.apply(left.cu.times[i]);
    final w = _worlds(root);
    final phase = clip.loop && i == n ? 0.0 : i / n;
    final period = 1 / hits.length;
    var open = 1.0;
    for (final hit in hits) {
      final u = ((phase - hit) / period) % 1;
      open = math.min(open, _apart(u, clip.duration * period));
    }
    final by = _turn(w[body.name]!) * restTurn.conjugated();
    final centre = w[body.name]!.transformed3(meetIn.clone());
    for (final arm in [left, right]) {
      final s = arm.sign;
      // Open hands lean apart at the finger tips.
      final fan = Quaternion.axisAngle(
        fingers.cross(Vector3(s, 0, 0)).normalized(),
        open * (high ? 0.3 : 0.2),
      );
      final turn = by * fan * point;
      final palm =
          centre +
          by.rotated(Vector3(s * (open * wide / 2 + thick), 0, 0)) -
          by.rotated(fingers) * (open * (high ? 0.1 : 0.04) * reach);
      final at = palm - turn.rotated(Vector3(0, -long * 0.5, 0));
      arm.put(
        i,
        w,
        arm.solve(w, at, by.rotated(Vector3(s * pole.x, pole.y, pole.z)), turn),
      );
    }
  }
}

void _fold(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest, {
  bool crossed = false,
  bool tucked = false,
}) {
  if (tucked) {
    (measuredClosely(root) ? _foldClose : _foldTucked)(
      root,
      joints,
      clip,
      count,
      toRest,
    );
    return;
  }
  final body = joints['chest'] ?? joints['spine'];
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (body == null || left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final reach = left.l1 + left.l2;
  final r = left.thick(root, rest);
  final sl = rest[left.upper.name]!.getTranslation();
  final sr = rest[right.upper.name]!.getTranslation();
  final mid = (sl + sr) * 0.5;
  final y = mid.y - (crossed ? 0.6 : 0.74) * left.l1;
  // How far forward the body comes at that height (clothes and all).
  final arms = {
    for (final a in [left, right]) ...[a.upper, a.lower, a.hand],
  };
  double frontAt(double height) {
    var front = mid.z + 0.1 * reach;
    var found = false;
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, _) {
        final mesh = n.mesh, skin = n.skin;
        if (mesh == null || skin == null) return;
        final per = skin.jointIndices.length ~/ mesh.vertexCount;
        for (var v = 0; v < mesh.vertexCount; v++) {
          final py = skin.bindPositions[v * 3 + 1];
          final px = skin.bindPositions[v * 3] - mid.x;
          if ((py - height).abs() > 0.07 * reach || px.abs() > sl.x * 0.75) {
            continue;
          }
          var best = 0;
          for (var k = 1; k < per; k++) {
            if (skin.weights[v * per + k] > skin.weights[v * per + best]) {
              best = k;
            }
          }
          if (arms.contains(boneAt(skin, v * per + best))) {
            continue;
          }
          final pz = skin.bindPositions[v * 3 + 2];
          front = found ? math.max(front, pz) : pz;
          found = true;
        }
      });
    }
    return front;
  }

  final front = math.max(frontAt(y), frontAt(y - 0.1 * reach));
  final gap = 0.008 * reach / 0.49;
  // The right fore arm lies in front, the left one under it on the chest:
  // (the wrist, where the elbow wants to be).
  (Vector3, Vector3) lie(_Arm arm, bool over) {
    final s = arm.sign;
    final shoulder = arm == left ? sl : sr;
    final z = front + (over ? 4.2 * r + 2 * gap : r + gap);
    final elbow = Vector3(
      s * (sl.x + r * (over ? 1.5 : 0.9)),
      y - (over ? 0.1 : 0.22) * reach,
      over ? front * 0.6 + 2 * r : front * 0.3,
    );
    if (crossed) {
      // B-boy stance: the fore arms rise from elbows out at the sides and
      // cross in an X at the wrists, just past the middle of the chest,
      // the right wrist in front of the left one, the fists above.
      final under = front + r + gap;
      return (
        Vector3(-s * 0.9 * r, y, over ? under + 2 * r + gap : under),
        Vector3(s * (sl.x + 1.2 * r), y - 0.24 * reach, front * 0.3),
      );
    }
    var wrist = Vector3(0, y, z);
    // Across the middle, as far as the arm reaches: the hand ends on the
    // other upper arm.
    for (var across = 0.22; across > -0.5; across -= 0.04) {
      wrist = Vector3(-s * sl.x * across, y + (over ? 0.05 : -0.10) * reach, z);
      if ((wrist - shoulder).length <= reach * 0.9) break;
    }
    return (wrist, elbow);
  }

  final back = Matrix4.inverted(rest[body.name]!);
  final plan = [
    for (final (arm, over) in [(left, false), (right, true)])
      () {
        final (wrist, elbow) = lie(arm, over);
        return (arm, back.transformed3(wrist), back.transformed3(elbow));
      }(),
  ];
  for (var i = 0; i < count; i++) {
    clip.apply(left.cu.times[i]);
    final w = _worlds(root);
    final m = w[body.name]!;
    for (final (arm, wrist, elbow) in plan) {
      final shoulder = w[arm.upper.name]!.getTranslation();
      arm.put(
        i,
        w,
        arm.solve(
          w,
          m.transformed3(wrist.clone()),
          m.transformed3(elbow.clone()) - shoulder,
          null,
        ),
      );
    }
  }
}

void _onKnees(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
) {
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = left.l2 / 0.235;
  final r = left.thick(root, rest);
  // The fingers hang forward and down from the wrist.
  final hang = Quaternion.axisAngle(Vector3(1, 0, 0), -0.75);
  for (var i = 0; i < count; i++) {
    clip.apply(left.cu.times[i]);
    final w = _worlds(root);
    for (final arm in [left, right]) {
      final s = arm.sign;
      final knee = w['lowerLeg${arm.side}'];
      if (knee == null) continue;
      final k = knee.getTranslation();
      // The fore arm lies over the knee, the wrist out in front of it
      // and a little to the inside.
      final wrist =
          k + Vector3(-s * 0.06 * size, 0.085 * size + r, 0.15 * size);
      arm.put(i, w, arm.solve(w, wrist, Vector3(s * 0.9, -0.5, -0.2), hang));
    }
  }
}

void _grip(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
) {
  final head = joints['head'];
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (head == null || left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = left.l2 / 0.235;
  // The head as a ball (hair and hat with it).
  final skin = _skinOf(root, head);
  if (skin.length < 8) return;
  var lo = skin.first.clone(), hi = skin.first.clone();
  for (final p in skin) {
    lo = Vector3(math.min(lo.x, p.x), math.min(lo.y, p.y), math.min(lo.z, p.z));
    hi = Vector3(math.max(hi.x, p.x), math.max(hi.y, p.y), math.max(hi.z, p.z));
  }
  final centre = Matrix4.inverted(rest[head.name]!)
      .transformed3((lo + hi) * 0.5);
  final ball =
      math.max(hi.x - lo.x, math.max(hi.y - lo.y, hi.z - lo.z) * 0.9) / 2;
  final clear = ball + 0.07 * size;
  for (var i = 0; i < count; i++) {
    clip.apply(left.cu.times[i]);
    final w = _worlds(root);
    final wl = w[left.hand.name]!.getTranslation();
    final wr = w[right.hand.name]!.getTranslation();
    final c = w[head.name]!.transformed3(centre.clone());
    final mid = (wl + wr) * 0.5;
    var from = mid - c;
    var shift = Vector3.zero();
    if (from.length < clear) {
      if (from.length2 < 1e-8) from = Vector3(0, 1, 0);
      shift = from.normalized() * (clear - from.length);
    }
    for (final arm in [left, right]) {
      final s = arm.sign;
      final turn = _turn(w[arm.hand.name]!) * arm.rh.conjugated();
      final at = (arm == left ? wl : wr) + shift;
      arm.put(i, w, arm.solve(w, at, Vector3(s * 0.9, -0.35, 0.15), turn));
    }
  }
}

// ---- paintbrush moves (moves_brush.dart; added here)

/// [h] (a hand's turn in the world, holding something along [a]) turned
/// round [a] so the hand runs on from the fore arm ([fore]: the way it
/// runs) as nearly as holding it allows: the wrist bends the least.
Quaternion _rollTo(Quaternion h, Vector3 a, Vector3 fore) {
  final y = _rot(h, Vector3(0, -1, 0));
  final from = y - a * y.dot(a), to = fore - a * fore.dot(a);
  if (from.length2 < 1e-6 || to.length2 < 1e-6) return h;
  from.normalize();
  to.normalize();
  final angle = math.atan2(from.cross(to).dot(a), from.dot(to));
  return (Quaternion.axisAngle(a, angle) * h)..normalize();
}

/// A paintbrush put where its move wants it ([hold]), key by key: the
/// right arm solved so the grip in its fist is there and the brush
/// points that way; with a staff brush (and the left hand free) the left
/// arm too, its closed fist on the brush's second grip, turned round
/// the staff to wherever its wrist is straightest.
void _brush(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  BrushHold hold,
) {
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = right.l2 / 0.235;
  final brush = heldBrush(right.hand, size);
  final fig = BrushFigure(
    reach: right.l1 + right.l2,
    size: size,
    restR: rest[right.upper.name]!.getTranslation(),
    restL: rest[left.upper.name]!.getTranslation(),
    brush: brush,
  );
  // (A left hand that carries something of its own, or a shield on its
  // fore arm, stays as keyed.)
  bool carries(Node n) => n.children.any((c) => c.name.startsWith('weapon'));
  final full = carries(left.hand) || carries(left.lower);
  final second = brush.second;
  final two = second != null && !full;
  final solved = BrushSolve(two: two, leftFull: second != null && full);
  brushSolved[clip] = solved;
  // The left fist: the mitt closed (moves.dart's 'fistL') while it holds.
  Channel? fist;
  for (final ch in clip.channels) {
    if (ch.target == left.hand && ch.path == AnimPath.scale) fist = ch;
  }
  final open = left.hand.scale.clone();
  final unseat = brush.seat.conjugated();
  // (the staff through the middle of the closed mitt)
  final gripL = Vector3(-brush.grip.x * 0.5, brush.grip.y * 0.56, brush.grip.z);
  for (var i = 0; i < count; i++) {
    final t = right.cu.times[i];
    clip.apply(t);
    final w = _worlds(root);
    fig
      ..nowR = w[right.upper.name]!.getTranslation()
      ..nowL = w[left.upper.name]!.getTranslation()
      ..hipR = (w[joints['upperLegR']?.name] ?? w[right.upper.name]!)
          .getTranslation()
      ..keyGrip = w[right.hand.name]!.transformed3(brush.grip.clone())
      ..keyAxis = _rot(
        _turn(w[right.hand.name]!) * brush.seat,
        Vector3(0, 0, 1),
      );
    final p = hold(t, fig);
    if (p.by <= 0) continue;
    var a = p.axis.normalized();
    var held = Quaternion.identity();
    // The brush's own frame: +z along it, +y the way its head is wide.
    void aim(Vector3 axis) {
      a = axis;
      var wide = p.across ?? Vector3(0, 1, 0);
      wide = wide - a * wide.dot(a);
      if (wide.length2 < 1e-4) wide = Vector3(1, 0, 0) - a * a.x;
      wide.normalize();
      held = _frame(wide.cross(a), wide, a) * unseat;
    }

    aim(a);
    final poleR =
        p.poleR ??
        (two ? Vector3(-0.7, -0.3, -0.7) : Vector3(-0.9, -0.5, -0.2));
    final poleL = p.poleL ?? Vector3(0.75, -0.65, 0.1);

    Vector3 wristFor(Quaternion h, Vector3 at, Vector3 grip) =>
        at - _rot(h, grip);
    // (the hand turned round the brush to straighten its wrist)
    Quaternion eased(_Arm arm, Vector3 at, Vector3 grip, Vector3 pole) {
      var h = held;
      for (var k = 0; k < 3; k++) {
        arm.solve(w, wristFor(h, at, grip), pole, h * arm.rh.conjugated());
        h = _rollTo(held, a, arm.foreWay);
      }
      return h;
    }

    // Both hands put, [by] of the way from the keys; returns how far each
    // grip is from where it was sent.
    (Vector3, Vector3) put(Vector3 at, double by) {
      final hr = p.across == null ? eased(right, at, brush.grip, poleR) : held;
      _placeBy(
        right,
        i,
        w,
        wristFor(hr, at, brush.grip),
        hr * right.rh.conjugated(),
        poleR,
        by,
        clip: clip,
        root: root,
      );
      var offL = Vector3.zero();
      if (two) {
        final at2 = at + a * second;
        final hl = eased(left, at2, gripL, poleL);
        _placeBy(
          left,
          i,
          w,
          wristFor(hl, at2, gripL),
          hl * left.rh.conjugated(),
          poleL,
          by,
          clip: clip,
          root: root,
        );
        if (fist != null) {
          fist.values.setAll(i * 3, [
            open.x * (1 + 0.75 * by),
            open.y * (1 - 0.42 * by),
            open.z * (1 - 0.08 * by),
          ]);
        }
        clip.apply(t);
        // (the closed mitt is scaled: its turn is the one it was sent)
        final now = _worlds(root)[left.hand.name]!.getTranslation();
        offL = at2 - (now + _rot(hl, gripL));
      }
      clip.apply(t);
      final now = _worlds(root)[right.hand.name]!;
      return (at - now.transformed3(brush.grip.clone()), offL);
    }

    // A brush in two hands is turned about its tip, which stays where
    // the move put it, to where both arms reach their grips.
    var at = p.grip.clone();
    final tip = at + a * brush.tip.z;
    var (offR, offL) = put(at, 1);
    for (var pass = 0; two && p.fit && pass < 10; pass++) {
      if (offR.length < 0.003 && offL.length < 0.003) break;
      aim((tip - (at - (offR + offL))).normalized());
      at = tip - a * brush.tip.z;
      (offR, offL) = put(at, 1);
    }
    if (p.by >= 1) {
      // (a staff in both hands: each stays on it)
      if (two) {
        _holdsOn(root, clip, left, t, gripL, a);
        _holdsOn(root, clip, right, t, brush.grip, a);
      }
      if (offR.length > solved.rightOff) {
        solved
          ..rightOff = offR.length
          ..rightAt = t;
      }
      if (offL.length > solved.leftOff) {
        solved
          ..leftOff = offL.length
          ..leftAt = t;
      }
    } else {
      put(at, p.by);
    }
  }
}

// ---- guns (moves_gun.dart; added here)

/// A gun put where its move wants it ([hold]), key by key: the right arm
/// solved so the grip in its fist is there, the barrel points that way
/// and the gun stands upright on it. The left hand (unless it carries
/// something) goes on the gun's second place, or round the right fist
/// where the gun has none; a gun held too far out for it is drawn in
/// until both reach.
void _gun(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  GunHold hold,
) {
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = right.l2 / 0.235;
  final gun = heldGun(right.hand, size);
  final fig = GunFigure(
    reach: right.l1 + right.l2,
    size: size,
    restR: rest[right.upper.name]!.getTranslation(),
    restL: rest[left.upper.name]!.getTranslation(),
    gun: gun,
    eye: rest['eye']?.getTranslation(),
  );
  bool carries(Node n) => n.children.any((c) => c.name.startsWith('weapon'));
  final free = !carries(left.hand) && !carries(left.lower);
  final solved = GunSolve(leftOn: free);
  gunSolved[clip] = solved;
  final unseat = gun.seat.conjugated();
  final gripL = Vector3(-gun.grip.x, gun.grip.y, gun.grip.z);
  for (var i = 0; i < count; i++) {
    if (clip.loop && i == count - 1) {
      // (A loop played at its end is at its start: the same arms.)
      for (final c in [
        for (final arm in [right, if (free) left]) ...[arm.cu, arm.cl, arm.ch],
      ]) {
        final n = c.values.length ~/ c.times.length;
        c.values.setRange(i * n, (i + 1) * n, c.values);
      }
      break;
    }
    final t = right.cu.times[i];
    clip.apply(t);
    final p = hold(t, fig);
    final a = p.aim.normalized();
    final side = p.up.cross(a).normalized(), up = a.cross(side).normalized();
    final turn = gun.turnTo(side, up, a);
    final hr = turn * unseat;
    // The left hand's own frame: +z its thumb's side, along what it holds;
    // -x its palm; its fingers along -y.
    final Quaternion heldL;
    final Vector3 axis;
    if (gun.second != null && !gun.upright) {
      // (Under the barrel, the palm up.)
      // (Held far out along it, by a pump, the hand comes at it slanting
      // from behind, its wrist nearer the shoulder: laid straight across,
      // the arm is too short, the gun drawn in and the trigger arm folded.)
      axis = a;
      final far = gun.second!.dot(gun.aim) / fig.reach;
      final slant = 0.5 * ((far - 0.33) / 0.035).clamp(0.0, 1.0);
      final across = _frame(-up, a.cross(-up), a);
      final fingers = _rot(across, Vector3(0, -1, 0));
      heldL =
          Quaternion.axisAngle(fingers.cross(a)..normalize(), slant) * across;
    } else {
      // (Round a handle, or round the right fist.)
      axis = _rot(turn, Vector3(0, 0, 1));
      final x = (side - axis * side.dot(axis)).normalized();
      heldL = _frame(x, axis.cross(x), axis);
    }
    final poleR = p.poleR ?? Vector3(-0.8, -1, -0.2);
    final poleL = p.poleL ?? Vector3(0.7, -1, 0.1);

    (Vector3, Vector3) put(Vector3 at, GunLeft? l) {
      // (The arms as they stand now: put once, they are no longer as keyed.)
      final w = _worlds(root);
      _placeBy(
        right,
        i,
        w,
        at - _rot(hr, gun.grip),
        hr * right.rh.conjugated(),
        poleR,
        1,
        clip: clip,
        root: root,
      );
      // (Turned round what it holds, a little, to straighten the wrist.)
      Quaternion eased(Vector3 to, Quaternion own, Vector3 axis, double by) {
        var hl = own;
        for (var k = 0; k < 3; k++) {
          left.solve(w, to - _rot(hl, gripL), poleL, hl * left.rh.conjugated());
          hl = _nlerpQ(own, _rollTo(own, axis, left.foreWay), by);
        }
        return hl;
      }

      // A place of a reload (moves_gun_reload.dart): on the gun, or by
      // the body.
      (Vector3, Quaternion) placed(GunSpot s) {
        if (s.holds) {
          final to = at + _rot(turn, gun.secondAt(p.pump) ?? gun.cupped);
          final by = gun.second == null ? 0.35 : 0.7;
          return (to, eased(to, heldL, axis, by));
        }
        final by = s.onGun;
        Vector3 way(Vector3 v) => by == null ? v : _rot(turn, v);
        final to = by == null
            ? s.onBody!(fig)
            : at + _rot(turn, by(t) * gun.scale);
        final z = way(s.thumb!).normalized();
        final x0 = way(s.back!), x = (x0 - z * x0.dot(z)).normalized();
        return (to, eased(to, _frame(x, z.cross(x), z), z, 0.45));
      }

      var (to, hl) = free
          ? placed(l?.from ?? const GunSpot.hold())
          : (at, heldL);
      if (free) {
        if (l != null && l.u > 0) {
          final (b, q) = placed(l.to);
          to = to * (1 - l.u) + b * l.u;
          hl = _nlerpQ(hl, q, l.u);
        }
        _placeBy(
          left,
          i,
          w,
          to - _rot(hl, gripL),
          hl * left.rh.conjugated(),
          poleL,
          1,
          clip: clip,
          root: root,
        );
      }
      clip.apply(t);
      final now = _worlds(root);
      return (
        at - now[right.hand.name]!.transformed3(gun.grip.clone()),
        free
            ? to - (now[left.hand.name]!.getTranslation() + _rot(hl, gripL))
            : Vector3.zero(),
      );
    }

    // Where the gun ends up with the left hand at [l]: drawn in until both
    // hands reach it (a hand away at the belt draws nothing).
    Vector3 settled(GunLeft? l) {
      final pull = l != null && l.to.onBody != null ? 0.0 : 1.0;
      var at = p.grip.clone();
      var (offR, offL) = put(at, l);
      bool there() => offR.length < 0.003 && offL.length * pull < 0.003;
      for (var pass = 0; pass < 14 && !there(); pass++) {
        at -= offR + offL * pull;
        (offR, offL) = put(at, l);
      }
      return at;
    }

    // (On its way from one place to the next, the gun is on its way too:
    // from where the one lets it be to where the other does.)
    final l = p.left;
    final still = l == null || l.u <= 0 || l.u >= 1;
    final Vector3 at;
    if (still) {
      at = settled(
        l == null
            ? null
            : l.u <= 0
            ? (from: l.from, to: l.from, u: 1)
            : (from: l.to, to: l.to, u: 1),
      );
    } else {
      at =
          settled((from: l.from, to: l.from, u: 1)) * (1 - l.u) +
          settled((from: l.to, to: l.to, u: 1)) * l.u;
    }
    final (offR, offL) = put(at, l);
    // (Each hand stays on the gun: the right one's grip, and the left
    // one's wherever on it it is.)
    _holdsOn(root, clip, right, t, gun.grip, _rot(turn, Vector3(0, 0, 1)));
    if (free &&
        still &&
        (l == null || (l.u <= 0 ? l.from : l.to).onBody == null)) {
      _holdsOn(root, clip, left, t, gripL, axis);
    }
    solved
      ..rightOff = math.max(solved.rightOff, offR.length)
      ..leftOff = math.max(
        solved.leftOff,
        still && (l == null || (l.u <= 0 ? l.from : l.to).onBody == null)
            ? offL.length
            : 0,
      );
  }
}

// ---- energy attacks (moves_energy.dart; added here)

/// How far to its right the body (not the arms) comes within [band] of
/// height [y], the figure at rest ([or] if it has no skin): the least x.
double _rightSideAt(
  Node root,
  Set<Node> arms,
  double y,
  double band,
  double or,
) {
  var side = or;
  var found = false;
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, _) {
      final mesh = n.mesh, skin = n.skin;
      if (mesh == null || skin == null) return;
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      for (var v = 0; v < mesh.vertexCount; v++) {
        if ((skin.bindPositions[v * 3 + 1] - y).abs() > band) continue;
        var best = 0;
        for (var k = 1; k < per; k++) {
          if (skin.weights[v * per + k] > skin.weights[v * per + best]) {
            best = k;
          }
        }
        if (arms.contains(boneAt(skin, v * per + best))) {
          continue;
        }
        final x = skin.bindPositions[v * 3];
        side = found ? math.min(side, x) : x;
        found = true;
      }
    });
  }
  return side;
}

/// The skin that follows [joint] (nearly) alone, in the joint's own
/// frame by the skin's own bind: a realistic body is bound with its arms
/// out, where [_skinOf] would have them hang.
List<Vector3> _ownSkin(Node root, Node joint) {
  final out = <Vector3>[];
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, _) {
      final mesh = n.mesh, skin = n.skin;
      if (mesh == null || skin == null) return;
      final at = skin.joints.indexOf(joint);
      if (at < 0) return;
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      for (var v = 0; v < mesh.vertexCount; v++) {
        var w = 0.0;
        for (var k = 0; k < per; k++) {
          if (skin.jointIndices[v * per + k] == at) {
            w += skin.weights[v * per + k];
          }
        }
        if (w < 0.9) continue;
        out.add(
          skin.inverseBind[at].transformed3(
            Vector3(
              skin.bindPositions[v * 3],
              skin.bindPositions[v * 3 + 1],
              skin.bindPositions[v * 3 + 2],
            ),
          ),
        );
      }
    });
  }
  return out;
}

/// The radius (metres, Juno's size) of the ball the cupped hands hold.
const energyCupRadius = 0.085;

/// Gives [arm]'s joints a key at every sixtieth of a second of [clip]
/// besides their own, reading as they did. An energy move's body has a
/// handful of keys (the coil, the thrust a seventh of a second on), and
/// the way the hands go from one to the next is placed too: with no key
/// between them the arms' turns were blended straight across, and the
/// hand went up over the head and down through the face.
void _energyKeys(AnimationClip clip, Iterable<Node> arm) {
  final n = (clip.duration * 60).round();
  for (final (i, c) in clip.channels.indexed.toList()) {
    if (c.path != AnimPath.rotation || !arm.contains(c.target)) continue;
    final times = <double>[...c.times];
    for (var k = 0; k <= n; k++) {
      final t = clip.duration * k / n;
      if (times.every((o) => (o - t).abs() > 1e-3)) times.add(t);
    }
    times.sort();
    final values = Float32List(times.length * 4);
    for (final (k, t) in times.indexed) {
      clip.apply(t);
      final q = c.target.rotation;
      values.setAll(k * 4, [q.x, q.y, q.z, q.w]);
    }
    clip.channels[i] = Channel(
      c.target,
      AnimPath.rotation,
      Float32List.fromList(times),
      values,
    );
  }
}

/// The hands of an energy move ([mode], [keys]: moves_energy.dart's
/// energyHands). Cupped: the palms on either side of a ball at the
/// right hip, clear of the body's side there, facing each other across
/// it, the fingers running on from each fore arm. Thrust: both palms
/// forward before the chest, heels together, the fingers spread up and
/// out. Between the two the hands go the short way round the body's
/// front. 'right': the right hand alone, under its ball at the hip, then
/// palm forward before its own shoulder. 'finger': the right hand flat,
/// palm down, its fingers straight at the enemy.
void _energy(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  String mode,
  List<(double, double, double)> keys,
) {
  final hips = joints['hips'], chest = joints['chest'];
  _energyKeys(clip, [
    for (final s in mode == 'both' ? const ['L', 'R'] : const ['R'])
      for (final part in const ['upperArm', 'lowerArm', 'hand'])
        ?joints['$part$s'],
  ]);
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (hips == null || chest == null || left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final reach = left.l1 + left.l2;
  final size = left.l2 / 0.235;
  // The hand as made: how long, and how far its palm stands in from the
  // wrist's middle ([_handShape]'s sizes, in the hand's own frame).
  final palm = _ownSkin(root, left.hand);
  final long = palm.length < 8
      ? 0.17 * size
      : -palm.map((p) => p.y).reduce(math.min);
  final inner = [
    for (final p in palm)
      if (-p.y > 0.3 * long && -p.y < 0.75 * long) -p.x * left.sign,
  ].fold(0.0, math.max);
  final thick = inner > 0 ? inner : 0.02 * size;
  final arms = {
    for (final a in [left, right]) ...[a.upper, a.lower, a.hand],
  };
  final hipsRest = rest[hips.name]!.getTranslation();
  final chestRest = rest[chest.name]!.getTranslation();
  // The ball's place: at the waist, off the body's right side by its own
  // radius and a hand's thickness, a little forward.
  final waist = hipsRest.y + 0.45 * (chestRest.y - hipsRest.y);
  final ball = energyCupRadius * size;
  final side = _rightSideAt(root, arms, waist, 0.07 * size, -0.15 * size);
  final cup = Vector3(side - ball - 0.5 * thick, waist, 0.05 * size) - hipsRest;
  // (from the right palm to the left: the right hand behind and under
  // the ball, the left before and over it)
  final across = Vector3(0.5, 0.42, 0.76).normalized();
  final placed = [for (final k in keys) (k.$1, k.$2)];
  final thrust = [for (final k in keys) (k.$1, k.$3)];
  Vector3 square(Vector3 v, Vector3 to) => (v - to * v.dot(to)).normalized();
  // The left arm reaches across the belly to the ball. On a figure whose
  // arms are short for its trunk (or its trunk deep) that would run
  // through the body: there the ball is held further forward and the
  // left elbow comes forward with it, [ahead] (0 to 1) of the way, just
  // as far as its fore arm needs to pass before the body.
  Vector3 poleOf(_Arm arm, double ahead) => arm == right
      ? Vector3(-0.45, -0.1, -0.9)
      : Vector3(
          0.75 - 0.2 * math.min(ahead, 1),
          -0.6,
          0.3 + 0.9 * math.min(ahead, 1),
        );
  // (past 1 the arm is as good as straight and still in the body: the
  // ball comes in towards the middle too, before the hip and not beside
  // it)
  Vector3 shift(double ahead) => Vector3(
    0.12 * size * math.max(0, ahead - 1),
    0,
    0.2 * size * math.min(ahead, 1) + 0.08 * size * math.max(0, ahead - 1),
  );
  var ahead = 0.0;
  final spine = joints['spine'];
  // (only the low-poly realistic bodies need it: on the others the arms
  // are led round the body below, and the ball so far out would put that
  // way through the thigh and the other hand)
  if (mode == 'both' && spine != null && measuredClosely(root)) {
    // (each row in the frame of the joint that carries it: the chest turns
    // on the waist as the arms swing round to the hip)
    final spineRest = rest[spine.name]!.getTranslation();
    ({double y, double front, double side}) row(double y, Vector3 from) => (
      y: y - from.y,
      front:
          _frontAt(root, arms, y, 0.06 * size, 0.05 * size, 0.1 * size) -
          from.z,
      side: -_rightSideAt(root, arms, y, 0.05 * size, -0.15 * size),
    );
    final trunk = [
      (
        spine.name,
        [row(waist, spineRest), row((waist + chestRest.y) / 2, spineRest)],
      ),
      (
        chest.name,
        [
          for (final up in [0.0, 0.08, 0.16])
            row(chestRest.y + up * size, chestRest),
        ],
      ),
    ];
    final fore = left.thick(root, rest);
    // How deep the fore arm (elbow to wrist) is in the trunk.
    double into(Map<String, Matrix4> w) {
      var deep = 0.0;
      final elbow = left.elbowAt, way = left.foreWay;
      for (final (part, rows) in trunk) {
        final back = Matrix4.inverted(w[part]!);
        for (var k = 0; k <= 8; k++) {
          final p = back.transformed3(elbow + way * (left.l2 * k / 8));
          final below = chestRest.y - spineRest.y;
          if (part == chest.name ? p.y < 0 : p.y > below) continue;
          var at = rows.first;
          for (final r in rows) {
            if (p.y >= r.y) at = r;
          }
          final a = at.side + fore * 0.8, b = at.front + fore * 0.8;
          final x = p.x.abs() / a;
          if (x >= 1) continue;
          // (a chest is squarer round than an oval)
          final edge = b * math.pow(1 - math.pow(x, 2.6), 1 / 2.6);
          deep = math.max(deep, edge - p.z);
        }
      }
      return deep;
    }

    for (var i = 0; i < count; i++) {
      final t = left.cu.times[i];
      if (_eased(placed, t) < 1 || _eased(thrust, t) > 0) continue;
      clip.apply(t);
      final w = _worlds(root);
      while (ahead < 2) {
        final at = w[hips.name]!.getTranslation() + cup + shift(ahead);
        final nc = -across;
        left.solve(
          w,
          at + across * ball - nc * thick,
          poleOf(left, ahead),
          null,
        );
        if (into(w) < 0.01 * size) break;
        ahead += 0.05;
      }
    }
    cup.add(shift(ahead));
  }
  final used = mode == 'both' ? [left, right] : [right];
  final times = right.cu.times;

  // (each fore arm's radius: what six points in ten are within)
  final foreR = {
    for (final a in used)
      a: () {
        final d = [
          for (final p in _ownSkin(root, a.lower))
            math.sqrt(p.x * p.x + p.z * p.z),
        ]..sort();
        return d.length < 6 ? 0.035 * size : d[(d.length * 0.6).floor()];
      }(),
  };
  // Whether the arms are too short to get round to the ball at the hip: a
  // small figure, thick for its arms. Only there are the hands put
  // anywhere else than on every other figure.
  final small =
      (hipsRest + cup - rest[left.upper.name]!.getTranslation()).length >
      1.4 * reach;
  // How far each palm of a thrust is from the middle: heel to heel; on a
  // small figure as far as its thick sleeves need to lie side by side
  // (short of where the palms are no longer together).
  final apart = !small
      ? 0.3 * long
      : math.max(
          0.3 * long,
          math.min(foreR.values.reduce(math.max), 0.6 * long),
        );

  // Where [arm] goes in the pose [w] at the time [t], the hand moved by
  // [off] at the hip and before the chest and by [way] on the way there,
  // the elbow swung [swing] round the line from the shoulder to the wrist
  // (radians): the wrist, the hand's turn, the elbow's way and how far
  // it is placed.
  ({Vector3 wrist, Quaternion turn, Vector3 pole, double by}) plan(
    _Arm arm,
    Map<String, Matrix4> w,
    double t,
    Vector3 off,
    Vector3 way,
    double swing,
  ) {
    final e = _eased(placed, t), u = _eased(thrust, t);
    final at = w[hips.name]!.getTranslation() + cup;
    final sl = w[left.upper.name]!.getTranslation();
    final sr = w[right.upper.name]!.getTranslation();
    final before =
        (sl + sr) * 0.5 + Vector3(0, -0.04 * reach, 0.92 * reach + thick);
    final s = arm.sign;
    // Cupped.
    final nc = mode == 'both'
        ? across * -s
        : Vector3(0.25, 0.75, 0.6).normalized();
    final pc = mode == 'both' ? at + across * (s * ball) : at - nc * ball;
    final poleC = poleOf(arm, ahead);
    // (the fingers run on from the fore arm, as near as the palm lets)
    arm.solve(w, pc + off - nc * thick, poleC, null);
    final fc = square(arm.foreWay, nc);
    // Thrust.
    final Vector3 np, fp, pp;
    if (mode == 'both') {
      np = Vector3(-s * 0.14, 0, 1).normalized();
      fp = square(Vector3(s * 0.6, 0.8, 0), np);
      pp = before + Vector3(s * apart, 0, 0);
    } else if (mode == 'right') {
      np = Vector3(0, 0, 1);
      fp = Vector3(-0.2, 0.98, 0).normalized();
      pp =
          sr +
          Vector3(0.3 * (sl.x - sr.x), -0.03 * reach, 0.94 * reach + thick);
    } else {
      np = Vector3(0, -1, 0);
      fp = Vector3(0, 0, 1);
      pp = sr + Vector3(0.22 * (sl.x - sr.x), 0.0, 0.96 * reach + 0.5 * long);
    }
    final poleP = Vector3(s * 0.75, -0.65, 0);
    // Between: round the front, not through the body.
    final n = (nc * (1 - u) + np * u).normalized();
    final f = square(fc * (1 - u) + fp * u, n);
    final p =
        pc * (1 - u) +
        pp * u +
        Vector3(-0.1, 0, 0.14) * (size * math.sin(math.pi * u)) +
        off +
        // (while the arm comes in from its keys only a part of this is
        // felt: that much more of it)
        way / math.max(e, 0.05);
    final wrist = p - f * (0.5 * long) - n * thick;
    final along = (wrist - w[arm.upper.name]!.getTranslation()).normalized();
    return (
      wrist: wrist,
      turn: _frame(n * -s, -f, n.cross(f) * s),
      pole: Quaternion.axisAngle(
        along,
        -s * swing,
      ).asRotationMatrix().transformed(poleC * (1 - u) + poleP * u),
      by: e,
    );
  }

  // Every pose first, the arms as keyed.
  final poses = [
    for (final t in times)
      () {
        clip.apply(t);
        return _worlds(root);
      }(),
  ];
  final body = EnergyBody(root, size);
  final posed = [for (final w in poses) body.posed(w)];
  const gap = 0.008;

  // Half a hand's breadth: a hand is far broader than it is thick, and
  // it is its edge that goes into a thigh or the other arm.
  final broad = palm.length < 8
      ? thick
      : math.max(
          thick,
          0.5 *
              (palm.map((p) => p.z).reduce(math.max) -
                  palm.map((p) => p.z).reduce(math.min)),
        );

  // The arm's bones as the figure hangs at rest: not quite straight, so
  // the elbow and wrist are read off them, as [_placeBy] lands them.
  final bone = {
    for (final a in used)
      a: (
        rest[a.lower.name]!.getTranslation() -
            rest[a.upper.name]!.getTranslation(),
        rest[a.hand.name]!.getTranslation() -
            rest[a.lower.name]!.getTranslation(),
      ),
  };
  (Vector3, Vector3, double) reached(
    _Arm arm,
    Map<String, Matrix4> w,
    Vector3 wrist,
    Vector3 pole,
    Quaternion turn,
  ) {
    final (upper, fore) = bone[arm]!;
    final shoulder = w[arm.upper.name]!.getTranslation();
    var aim = wrist;
    for (var k = 0; ; k++) {
      final got = arm.solve(w, aim, pole, turn);
      final elbow = shoulder + _rot(got.$1, upper);
      final at = elbow + _rot(got.$2, fore);
      if (k == 3) return (elbow, at, got.$4);
      aim = aim + (wrist - at);
    }
  }

  /// How the arms sit in the pose of key [i], each moved and swung as
  /// [by] says: how deep they are in the head, the trunk, the thighs and
  /// each other (metres of Juno's, with a little to spare; 0 clear), then
  /// how far short of its place each wrist falls, how far it bends and how
  /// far ahead it is.
  List<double> sits(int i, List<(Vector3, Vector3, double)> by) {
    final w = poses[i];
    final deep = List.filled(4, 0.0);
    final rest = <double>[];
    void crossed(double d) => deep[3] = math.max(deep[3], d / size + 2.5 * gap);
    final bones = <(Vector3, Vector3, Vector3)>[];
    for (final (k, arm) in used.indexed) {
      final p = plan(arm, w, times[i], by[k].$1, by[k].$2, by[k].$3);
      final kw = w[arm.hand.name]!;
      final kept = kw.getTranslation();
      final shoulder = w[arm.upper.name]!.getTranslation();
      final keyed =
          w[arm.lower.name]!.getTranslation() - (shoulder + kept) * 0.5;
      final wrist = kept + (p.wrist - kept) * p.by;
      final pole = p.by >= 1
          ? p.pole
          : keyed.normalized() * (1 - p.by) + p.pole.normalized() * p.by;
      final turn = p.by >= 1
          ? p.turn
          : _nlerpQ(_turn(kw) * arm.rh.conjugated(), p.turn, p.by);
      final (elbow, at, bend) = reached(arm, w, wrist, pole, turn);
      final tips = at + _rot(turn, Vector3(0, -long, 0));
      bones.add((elbow, at, tips));
      rest
        ..add((wrist - at).length / size)
        ..add(bend)
        ..add(at.z / size);
      final r = foreR[arm]!;
      for (final (a, b, thick, all) in [
        (elbow, at, r, const [0.0, 0.17, 0.34, 0.5, 0.67, 0.84]),
        (at, tips, broad, const [0.1, 0.4, 0.7, 0.95]),
      ]) {
        for (final q in all) {
          final d = EnergyBody.depths(
            posed[i],
            a + (b - a) * q,
            b - a,
            thick + gap * size,
          );
          for (var c = 0; c < 3; c++) {
            deep[c] = math.max(deep[c], d[c] / size);
          }
        }
      }
    }
    if (bones.length == 2) {
      final (ae, aw, at) = bones[0];
      final (be, bw, bt) = bones[1];
      final ra = foreR[left]!, rb = foreR[right]!;
      crossed(ra + rb - stretchGap(ae, aw, be, bw));
      crossed(ra + broad - stretchGap(ae, aw, bw, bt));
      crossed(rb + broad - stretchGap(be, bw, aw, at));
    }
    return [...deep, ...rest];
  }

  // The same just as the move has it, nothing moved.
  final plain = [
    for (var i = 0; i < times.length; i++)
      sits(i, [for (final _ in used) (Vector3.zero(), Vector3.zero(), 0.0)]),
  ];

  /// How badly they sit so: every contact, and far more for one made
  /// deeper than the move has it to get another clear.
  double wrong(int i, List<(Vector3, Vector3, double)> by) {
    final got = sits(i, by), had = plain[i];
    var sum = 0.0;
    for (var k = 0; k < 4; k++) {
      // (an arm in the face shows most)
      final more = got[k] - had[k], heavy = k == 0 ? 4 : 1;
      sum += heavy * (got[k] * got[k] + (more > 0 ? 400 * more * more : 0));
    }
    for (var k = 4; k < got.length; k += 3) {
      // (a palm thrust right out is a little past the arm's reach, and
      // bent back: what counts is making that worse)
      final short = got[k] - had[k];
      if (short > 0) sum += short * short;
      final bend = got[k + 1] - math.max(1.3, had[k + 1]);
      if (bend > 0) sum += bend * bend * 0.02;
    }
    return sum;
  }

  /// Whether a hand so moved reaches less far ahead than the move has it.
  bool back(int i, List<(Vector3, Vector3, double)> by) {
    final got = sits(i, by), had = plain[i];
    for (var k = 6; k < got.length; k += 3) {
      if (got[k] < had[k] - 0.004) return true;
    }
    return false;
  }

  /// The least of [cost] near [from], a step at a time, each value moved
  /// by itself: always the same answer for the same pose.
  /// No value goes past [most]: the gesture stays the move's own.
  List<double> least(
    List<double> from,
    double Function(List<double>) cost,
    List<double> most,
  ) {
    var best = [...from];
    var now = cost(best);
    for (final step in const [0.12, 0.06, 0.03, 0.015, 0.008]) {
      for (var turn = 0; turn < 4; turn++) {
        var moved = false;
        for (var k = 0; k < best.length; k++) {
          // (a swing goes in radians, a move in metres of Juno's)
          final by = from.length == 1 || k % 4 == 3 ? step * 4 : step;
          for (final way in [by, -by]) {
            final tried = [...best]..[k] += way;
            if (tried[k].abs() > most[k % 4]) continue;
            final got = cost(tried);
            if (got < now - 1e-9) {
              best = tried;
              now = got;
              moved = true;
              break;
            }
          }
        }
        if (!moved) break;
      }
    }
    return best;
  }

  // (x, y, z moved and the elbow's swing, an arm)
  double effort(List<double> v) {
    var sum = 0.0;
    for (final (k, x) in v.indexed) {
      // (up or down most of all: the ball is at the hip, the thrust is
      // from the shoulders)
      sum += x * x * const [0.006, 0.06, 0.006, 0.0002][k % 4];
    }
    return sum;
  }

  Vector3 moved(List<double> v, int k) =>
      Vector3(v[k * 4], v[k * 4 + 1], v[k * 4 + 2]) * size;
  final none = List<double>.filled(used.length * 4, 0);
  int keyAt(double t) {
    var best = 0;
    for (var i = 0; i < times.length; i++) {
      if ((times[i] - t).abs() < (times[best] - t).abs()) best = i;
    }
    return best;
  }

  // How far the hands may be from where the move has them: at the hip and
  // before the chest (a ball held up at the face is another move), and on
  // the way between.
  const stay = [0.12, 0.04, 0.12, 0.8], pass = [0.2, 0.15, 0.2, 1.2];
  // ([round]: round to the front, for arms that do not reach the hip)
  const round = [0.45, 0.15, 0.5, 1.6];

  // At each of the hold's own times (both hands move as one there, the
  // ball between them), from that pose alone: a move that goes on from
  // another's last pose finds the same place for its first.
  final held = [
    for (final (t, e, out) in keys)
      if (e < 1)
        none
      else
        () {
          final i = keyAt(t);
          List<double> spread(List<double> v) => [
            for (var k = 0; k < used.length; k++) ...[
              v[0],
              v[1],
              v[2],
              v[k * 4 + 3],
            ],
          ];
          double cost(List<double> v) {
            final s = spread(v);
            final by = [
              for (var k = 0; k < used.length; k++)
                (moved(s, k), Vector3.zero(), s[k * 4 + 3]),
            ];
            // (a thrust goes aside if it must, never back: it reaches
            // for the enemy)
            if (out > 0.5 && back(i, by)) return double.infinity;
            return wrong(i, by) + effort(v);
          }

          // (from where the move has it, and from further out before the
          // body: the way round it is not always downhill)
          var best = least(none, cost, stay);
          for (final (x, z) in const [(0.0, 0.1), (-0.08, 0.08)]) {
            final from = [...none]
              ..[0] = x
              ..[2] = z;
            final other = least(from, cost, stay);
            if (cost(other) < cost(best) - 1e-6) best = other;
          }
          // (moved only where that clearly helps, not for a hair's breadth
          // of one contact against another; and two hands round one ball
          // go together, so what frees one arm can push the other in:
          // they move only to a place that is clear, or as good as at the
          // hip; the palms of a thrust stay together)
          double left(List<double> v) => sits(i, [
            for (var k = 0; k < used.length; k++)
              (moved(spread(v), k), Vector3.zero(), v[k * 4 + 3]),
          ]).take(4).reduce(math.max);
          // (short arms round a thick chest do not get to the hip: the
          // left went through the body. There the ball is held further
          // round to the front, as far as it takes)
          if (small && mode == 'both' && out <= 0.5 && left(best) > 0.03) {
            var wide = best;
            for (final (x, y, z) in const [
              (0.1, 0.0, 0.2),
              (0.2, 0.0, 0.3),
              (0.2, 0.08, 0.3),
              (0.3, 0.0, 0.35),
            ]) {
              final from = [...none]
                ..[0] = x
                ..[1] = y
                ..[2] = z;
              final other = least(from, cost, round);
              if (cost(other) < cost(wide) - 1e-6) wide = other;
            }
            if (left(wide) < left(none)) return spread(wide);
          }
          if (cost(best) > 0.75 * cost(none)) return none;
          return mode == 'both' && left(best) > (out > 0.5 ? 0 : 0.03)
              ? none
              : spread(best);
        }(),
  ];
  (int, double) spanAt(double t) {
    for (var k = 1; k < keys.length; k++) {
      if (t <= keys[k].$1) {
        final a = keys[k - 1].$1, b = keys[k].$1;
        return (k - 1, b > a ? ((t - a) / (b - a)).clamp(0.0, 1.0) : 1.0);
      }
    }
    return (keys.length - 2, 1);
  }

  List<(Vector3, Vector3, double)> along(double t, List<double> way) {
    final (k, x) = spanAt(t);
    final s = x * x * (3 - 2 * x), hump = 16 * x * x * (1 - x) * (1 - x);
    // (coming in from the keys or going back to them it is all the
    // hold's own: how far the arm is placed does the rest)
    final a = keys[k].$2 < 1 ? held[k + 1] : held[k];
    final b = keys[k + 1].$2 < 1 ? held[k] : held[k + 1];
    double mix(int c) => a[c] + (b[c] - a[c]) * s;
    return [
      for (var q = 0; q < used.length; q++)
        (
          Vector3(mix(q * 4), mix(q * 4 + 1), mix(q * 4 + 2)) * size,
          moved(way, q) * hump,
          mix(q * 4 + 3) + way[q * 4 + 3] * hump,
        ),
    ];
  }

  // Then the way from each to the next, by all the poses along it.
  final ways = <List<double>>[];
  for (var k = 0; k + 1 < keys.length; k++) {
    final all = [
      for (var i = 0; i < times.length; i++)
        if (times[i] > keys[k].$1 && times[i] < keys[k + 1].$1) i,
    ];
    // (held in the thrust all through)
    final thrusting =
        math.min(keys[k].$2, keys[k + 1].$2) >= 1 &&
        math.min(keys[k].$3, keys[k + 1].$3) > 0.5;
    final skip = math.max(1, (all.length / 10).ceil());
    final some = [for (var i = 0; i < all.length; i += skip) all[i]];
    ways.add(
      // (a hold left where the move has it is left so all through)
      keys[k].$2 == 0 && keys[k + 1].$2 == 0 ||
              some.isEmpty ||
              mode == 'both' &&
                  keys[k].$3 == keys[k + 1].$3 &&
                  (keys[k].$2 < 1 || held[k] == none) &&
                  (keys[k + 1].$2 < 1 || held[k + 1] == none)
          ? none
          : () {
              // (both hands round a ball held out to the front, or palm by
              // palm: one way, or they come off it)
              bool far(List<double> v) => v[2] > stay[2] || v[0] > stay[0];
              final one =
                  small &&
                  mode == 'both' &&
                  keys[k].$3 == keys[k + 1].$3 &&
                  keys[k].$2 >= 1 &&
                  keys[k + 1].$2 >= 1 &&
                  (keys[k].$3 > 0.5 || far(held[k]) || far(held[k + 1]));
              List<double> tied(List<double> v) =>
                  one ? [...v.take(4), ...v.take(3), v[7]] : v;
              double cost(List<double> from) {
                final v = tied(from);
                var sum = 0.0, worst = 0.0;
                for (final i in some) {
                  final by = along(times[i], v);
                  if (thrusting && back(i, by)) return double.infinity;
                  final bad = wrong(i, by);
                  sum += bad;
                  worst = math.max(worst, bad);
                }
                return effort(v) + sum / some.length * 3 + worst * 3;
              }

              // (and from the elbows swung out or in, as above)
              var best = least(none, cost, pass);
              for (final swing in const [0.7, -0.7]) {
                final other = least(
                  [
                    for (var c = 0; c < none.length; c++)
                      c % 4 == 3 ? swing : 0.0,
                  ],
                  cost,
                  pass,
                );
                if (cost(other) < cost(best) - 1e-6) best = other;
              }
              return tied(best);
            }(),
    );
  }

  for (var i = 0; i < times.length; i++) {
    final t = times[i];
    if (_eased(placed, t) <= 0) continue;
    clip.apply(t);
    final w = _worlds(root);
    final by = along(t, ways[spanAt(t).$1]);
    for (final (k, arm) in used.indexed) {
      final p = plan(arm, w, t, by[k].$1, by[k].$2, by[k].$3);
      _placeBy(
        arm,
        i,
        w,
        p.wrist,
        p.turn,
        p.pole,
        p.by,
        clip: clip,
        root: root,
      );
    }
  }
}

// ---- Japanese manners (moves_manners.dart)

/// [keys] (time, value) read at [t]: eased from each to the next.
double _eased(List<(double, double)> keys, double t) {
  if (t <= keys.first.$1) return keys.first.$2;
  for (var i = 1; i < keys.length; i++) {
    if (t <= keys[i].$1) {
      final (t0, v0) = keys[i - 1];
      final (t1, v1) = keys[i];
      final u = t1 > t0 ? (t - t0) / (t1 - t0) : 1.0;
      return v0 + (v1 - v0) * u * u * (3 - 2 * u);
    }
  }
  return keys.last.$2;
}

/// The hand of [arm] as it is made: how long (wrist to finger tips), how
/// far its palm stands in from the wrist's middle, and its skin in the
/// hand joint's own frame (empty on a figure without one).
(double, double, List<Vector3>) _handShape(
  Node root,
  _Arm arm,
  Map<String, Matrix4> rest,
  double size,
) {
  var long = 0.17 * size, thick = 0.02 * size;
  final hw = rest[arm.hand.name]!;
  final wrist = hw.getTranslation();
  final skin = _skinOf(root, arm.hand);
  if (skin.length < 8) return (long, thick, const []);
  var low = wrist.y;
  for (final p in skin) {
    low = math.min(low, p.y);
  }
  long = wrist.y - low;
  var inner = 0.0;
  for (final p in skin) {
    final down = (wrist.y - p.y) / long;
    if (down > 0.3 && down < 0.75) {
      inner = math.max(inner, (wrist.x - p.x) * arm.sign);
    }
  }
  if (inner > 0) thick = inner;
  final back = Matrix4.inverted(hw);
  return (long, thick, [for (final p in skin) back.transformed3(p.clone())]);
}

/// How far forward the body (clothes and all, not the arms) comes at
/// [height] about the middle, the figure at rest; [or] if it has no skin.
double _frontAt(
  Node root,
  Set<Node> arms,
  double height,
  double halfWidth,
  double band,
  double or,
) {
  var front = or;
  var found = false;
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, _) {
      final mesh = n.mesh, skin = n.skin;
      if (mesh == null || skin == null) return;
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      for (var v = 0; v < mesh.vertexCount; v++) {
        final py = skin.bindPositions[v * 3 + 1];
        final px = skin.bindPositions[v * 3];
        if ((py - height).abs() > band || px.abs() > halfWidth) continue;
        var best = 0;
        for (var k = 1; k < per; k++) {
          if (skin.weights[v * per + k] > skin.weights[v * per + best]) {
            best = k;
          }
        }
        if (arms.contains(boneAt(skin, v * per + best))) {
          continue;
        }
        final pz = skin.bindPositions[v * 3 + 2];
        front = found ? math.max(front, pz) : pz;
        found = true;
      }
    });
  }
  return front;
}

/// Puts [arm]'s wrist at [wrist], the hand turned by [turn] (from how it
/// hangs at rest), the elbow towards [pole], [by] of the way from where
/// the keys have them (0: as keyed, 1: placed). On the way there the wrist
/// swings out by [round] at the most (halfway), so a hand coming from the
/// side goes round the thigh, not through it.
void _placeBy(
  _Arm arm,
  int i,
  Map<String, Matrix4> w,
  Vector3 wrist,
  Quaternion turn,
  Vector3 pole,
  double by, {
  required AnimationClip clip,
  required Node root,
  Vector3? round,
}) {
  if (by <= 0) return;
  final kw = w[arm.hand.name]!;
  final shoulder = w[arm.upper.name]!.getTranslation();
  final elbow = w[arm.lower.name]!.getTranslation();
  final at = kw.getTranslation();
  var kq = _turn(kw) * arm.rh.conjugated();
  if (kq.x * turn.x + kq.y * turn.y + kq.z * turn.z + kq.w * turn.w < 0) {
    kq = Quaternion(-kq.x, -kq.y, -kq.z, -kq.w);
  }
  // Which way the keyed elbow points: off the line from the shoulder to
  // the wrist, and where the arm is all but straight (no way to speak of)
  // the way the upper arm is turned to bend.
  final line = (at - shoulder).normalized();
  final off = elbow - shoulder;
  final keyedPole =
      off -
      line * off.dot(line) +
      _rot(_turn(w[arm.upper.name]!) * arm.ru.conjugated(), Vector3(0, 0, -1)) *
          (0.01 * (arm.l1 + arm.l2));
  final p = by >= 1
      ? pole
      : keyedPole.normalized() * (1 - by) + pole.normalized() * by;
  final want = at + (wrist - at) * by;
  if (round != null) want.add(round * math.sin(math.pi * by.clamp(0.0, 1.0)));
  final hand = by >= 1 ? turn : _nlerpQ(kq, turn, by);
  // (The arm leaves its keys turned as they have it, and comes round to
  // the placed arm's own turn on the way, not in the first frame.)
  (Quaternion, Quaternion)? own;
  if (by < 1) {
    final (u, l) = arm.keyedTurn(w, arm.solve(w, at, keyedPole, kq));
    final none = Quaternion.identity();
    own = (_nlerpQ(u, none, by), _nlerpQ(l, none, by));
  }
  // (The bones of a figure do not hang quite straight at rest: the wrist
  // lands a little off where it is sent; sent again that much further,
  // it lands where it should.)
  var aim = want.clone();
  var now = w;
  for (var k = 0; k < 6; k++) {
    arm.put(i, now, arm.solve(now, aim, p, hand), own: own);
    clip.apply(arm.cu.times[i]);
    now = _worlds(root);
    final off = want - now[arm.hand.name]!.getTranslation();
    if (off.length < 0.0005) break;
    aim += off;
  }
}

Quaternion _nlerpQ(Quaternion a, Quaternion b, double t) {
  final s = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w < 0 ? -1 : 1;
  return Quaternion(
    a.x + (b.x * s - a.x) * t,
    a.y + (b.y * s - a.y) * t,
    a.z + (b.z * s - a.z) * t,
    a.w + (b.w * s - a.w) * t,
  )..normalize();
}

/// The hands folded in front for a bow, left over right: the right palm
/// on the lower belly, the left hand over its back, the fingers of both
/// slanting down and in; they go with the body as it bows.
void _folded(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  List<(double, double)> weight,
) {
  final body = joints['spine'] ?? joints['hips'];
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (body == null || left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final reach = left.l1 + left.l2;
  final size = left.l2 / 0.235;
  final (long, thick, _) = _handShape(root, right, rest, size);
  final sl = rest[left.upper.name]!.getTranslation();
  final sr = rest[right.upper.name]!.getTranslation();
  final mid = (sl + sr) * 0.5;
  final arms = {
    for (final a in [left, right]) ...[a.upper, a.lower, a.hand],
  };
  // The hands' middle: the wrists as low as softly bent arms put them in
  // front of the belly.
  var yAt = rest['hips']?.getTranslation().y ?? mid.y - 0.9 * left.l1;
  var front = mid.z + 0.1 * reach;
  for (var k = 0; k < 4; k++) {
    front = _frontAt(
      root,
      arms,
      yAt,
      sl.x * 0.7,
      0.05 * reach,
      mid.z + 0.1 * reach,
    );
    final dz = front + 2 * thick - sl.z, dx = sl.x;
    final r = 0.86 * reach;
    final drop = math.sqrt(math.max(0.0, r * r - dz * dz - dx * dx));
    yAt = sl.y - drop - long * 0.35;
  }
  final gap = 0.004 * size;
  // (the hands' whole height clear of the body's front, measured where
  // they lie: a vest's hem or a round belly comes out below the middle)
  front = math.max(
    front,
    [
      for (final y in [
        yAt + 0.3 * long,
        yAt,
        yAt - 0.3 * long,
        yAt - 0.6 * long,
      ])
        for (final x in [-0.15 * long, 0.0, 0.15 * long])
          _frontRay(root, arms, mid.x + x, y, front),
    ].reduce(math.max),
  );
  final slant = 40 * math.pi / 180;
  final bodyRest = rest[body.name]!;
  final back = Matrix4.inverted(bodyRest);
  final restRot = bodyRest.getRotation()..transpose();
  // Each hand: its wrist in the body's frame, and its own axes (the
  // figure at rest).
  final plan = <(_Arm, Vector3, List<Vector3>)>[];
  for (final (arm, z) in [
    (right, front + thick + gap),
    (left, front + 3 * thick + 2 * gap),
  ]) {
    final s = arm.sign;
    // The palm to the body (to -z), the fingers slanting in from straight
    // down.
    final fingers = Vector3(-s * math.sin(slant), -math.cos(slant), 0);
    final x = Vector3(0, 0, s), y = -fingers;
    final axes = [x, y, x.cross(y)];
    // (Short arms round a big body, a puffer vest: the hands part towards
    // their own sides as far as the arms need to reach its front, never
    // into it.)
    final shoulder = rest[arm.upper.name]!.getTranslation();
    final x0 = s * 0.012 * size, x1 = s * 0.8 * sl.x.abs();
    var wrist = Vector3(x0, yAt, z) - fingers * (long * 0.5);
    for (var k = 1; k <= 12 && (wrist - shoulder).length > 0.95 * reach; k++) {
      final x = x0 + (x1 - x0) * k / 12;
      final zz = _frontRay(root, arms, x, yAt, front) + (z - front);
      wrist = Vector3(x, yAt, zz) - fingers * (long * 0.5);
    }
    plan.add((arm, back.transformed3(wrist), axes));
  }
  for (var i = 0; i < count; i++) {
    final t = left.cu.times[i];
    final e = _eased(weight, t);
    if (e <= 0) continue;
    clip.apply(t);
    final w = _worlds(root);
    final m = w[body.name]!;
    final r = m.getRotation()..multiply(restRot);
    for (final (arm, p, axes) in plan) {
      final s = arm.sign;
      final a = [for (final v in axes) r.transformed(v.clone())];
      _placeBy(
        arm,
        i,
        w,
        m.transformed3(p.clone()),
        _frame(a[0], a[1], a[2]) * arm.rh.conjugated(),
        r.transformed(Vector3(s * 0.8, -0.15, -0.6)),
        e,
        clip: clip,
        root: root,
        round: r.transformed(Vector3(s * 0.04, 0, 0.16) * reach),
      );
    }
  }
}

/// Palm to palm before the chest, the fingers up (gassho), and the
/// shrine's claps: [keys] (time, how far placed, how far apart, how far
/// the right hand is slid down) as moves_manners.dart gives them.
void _palms(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  List<(double, double, double, double)> keys, {
  double up = 0,
}) {
  final body = joints['chest'] ?? joints['spine'];
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (body == null || left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final reach = left.l1 + left.l2;
  final size = left.l2 / 0.235;
  final (long, thick, _) = _handShape(root, left, rest, size);
  final sl = rest[left.upper.name]!.getTranslation();
  final sr = rest[right.upper.name]!.getTranslation();
  final mid = (sl + sr) * 0.5;
  // Where the palms meet: before the breastbone, a forearm's length out,
  // the fingers up and a little forward.
  final fingers = Vector3(0, 0.94, 0.34).normalized();
  // ([up]: raised that part of the reach, and nearer: an emotion pose's
  // hands clasped under the chin, or low before the belly)
  final meet = mid + Vector3(0, (-0.2 + up) * reach, (0.46 - 0.6 * up) * reach);
  // (and clear of the body's front there, wrists and all: a big round
  // body, a puffer vest, comes out further than a forearm's length)
  final arms = {
    for (final a in [left, right]) ...[a.upper, a.lower, a.hand],
  };
  final clear = [
    for (final y in [meet.y, meet.y - 0.5 * long, meet.y - long])
      _frontRay(root, arms, mid.x, y, meet.z),
  ].reduce(math.max);
  meet.z = math.max(meet.z, clear + 2 * thick);
  final wide = 0.5 * reach;
  final bodyRest = rest[body.name]!;
  final meetIn = Matrix4.inverted(bodyRest).transformed3(meet.clone());
  final restTurn = _turn(bodyRest);
  final point = Quaternion.axisAngle(
    Vector3(1, 0, 0),
    math.atan2(-fingers.z, -fingers.y),
  );
  List<(double, double)> track(
    double Function((double, double, double, double)) f,
  ) => [for (final k in keys) (k.$1, f(k))];
  final placed = track((k) => k.$2);
  final apart = track((k) => k.$3);
  final slid = track((k) => k.$4);
  for (var i = 0; i < count; i++) {
    final t = left.cu.times[i];
    final e = _eased(placed, t);
    if (e <= 0) continue;
    clip.apply(t);
    final w = _worlds(root);
    final open = _eased(apart, t);
    final by = _turn(w[body.name]!) * restTurn.conjugated();
    final centre = w[body.name]!.transformed3(meetIn.clone());
    for (final arm in [left, right]) {
      final s = arm.sign;
      final fan = Quaternion.axisAngle(
        fingers.cross(Vector3(s, 0, 0)).normalized(),
        open * 0.25,
      );
      final turn = by * fan * point;
      final down = arm == right ? _eased(slid, t) * 0.2 * long : 0.0;
      final palm =
          centre +
          by.rotated(Vector3(s * (open * wide / 2 + thick), 0, 0)) -
          by.rotated(fingers) * (down + open * 0.04 * reach);
      final at = palm - turn.rotated(Vector3(0, -long * 0.5, 0));
      _placeBy(
        arm,
        i,
        w,
        at,
        turn,
        by.rotated(Vector3(s * 0.6, -0.8, -0.1)),
        e,
        clip: clip,
        root: root,
      );
    }
  }
}

/// The forehead of dogeza brought down to the floor (the back bending
/// for it at the spine), [weight] (time, 0 to 1) of the way, on a figure
/// with a skinned head; then the hands flat on the floor ([_onFloor]).
void _foreheadDown(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  List<(double, double)> weight,
) {
  final spine = joints['spine'], head = joints['head'];
  if (spine == null || head == null) return;
  Channel? ch;
  for (final c in clip.channels) {
    if (c.target == spine && c.path == AnimPath.rotation) ch = c;
  }
  if (ch == null) return;
  toRest();
  final rest = _worlds(root);
  final back = Matrix4.inverted(rest[head.name]!);
  final skin = [
    for (final p in _skinOf(root, head)) back.transformed3(p.clone()),
  ];
  if (skin.length < 8) return;
  double low() {
    final hw = _worlds(root)[head.name]!;
    var y = double.infinity;
    for (final p in skin) {
      y = math.min(y, hw.transformed3(p.clone()).y);
    }
    return y;
  }

  final arm = rest['handL'], fore = rest['lowerArmL'];
  final size = arm == null || fore == null
      ? 1.0
      : (arm.getTranslation() - fore.getTranslation()).length / 0.235;
  final goal = 0.004 * size;
  for (var i = 0; i < ch.times.length && i < count; i++) {
    final t = ch.times[i];
    final e = _eased(weight, t);
    if (e <= 0) continue;
    clip.apply(t);
    final q0 = spine.rotation.clone();
    final now = low();
    final want = now + (goal - now) * e;
    double at(double deg) {
      spine.rotation =
          q0 * Quaternion.axisAngle(Vector3(1, 0, 0), deg * math.pi / 180);
      return low();
    }

    // (which way of turning lowers the head)
    final down = at(10) < at(-10) ? 1.0 : -1.0;
    var lo = -75.0 * down, hi = 75.0 * down;
    for (var k = 0; k < 30; k++) {
      final m = (lo + hi) / 2;
      if (at(m) > want) {
        lo = m;
      } else {
        hi = m;
      }
    }
    final q =
        q0 *
              Quaternion.axisAngle(
                Vector3(1, 0, 0),
                (lo + hi) / 2 * math.pi / 180,
              )
          ..normalize();
    ch.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
  }
}

/// The hands flat on the floor in front of the knees (a kneeling bow),
/// or beside the forehead ([byHead]: dogeza), the fingers slanting in;
/// under the shoulders with [underShoulders] (on all fours);
/// they slide there from the thighs, [weight] (time, 0 to 1) of the way,
/// and stay put while the body bows over them.
void _onFloor(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  List<(double, double)> weight, {
  double? byHead,
  bool underShoulders = false,
}) {
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  final head = joints['head'];
  if (left == null || right == null || head == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = left.l2 / 0.235;
  final shapes = {
    for (final a in [left, right]) a: _handShape(root, a, rest, size),
  };
  final headBack = Matrix4.inverted(rest[head.name]!);
  final headSkin = [
    for (final p in _skinOf(root, head)) headBack.transformed3(p.clone()),
  ];
  // Where the hands go: read off the figure when they are first down
  // (in front of the knees), or at [byHead] (seconds: under the head as
  // it is lowest).
  // (the middle of the time they are down)
  final down = [
    for (final k in weight)
      if (k.$2 >= 1) k.$1,
  ];
  clip.apply(byHead ?? (down.first + math.min(down.last, clip.duration)) / 2);
  var w = _worlds(root);
  final slant = byHead == null ? 22 * math.pi / 180 : _triangle;
  final plan = <(_Arm, Vector3, Quaternion)>[];
  for (final arm in [left, right]) {
    final s = arm.sign;
    final (long, thick, skin) = shapes[arm]!;
    // Palm down, the fingers ahead, turned in a little: the hand's own
    // axes.
    final fingers = Vector3(-s * math.sin(slant), 0, math.cos(slant));
    final x = Vector3(0, s, 0), y = -fingers;
    final z = x.cross(y);
    final turn = _frame(x, y, z) * arm.rh.conjugated();
    final Vector3 centre;
    if (byHead == null) {
      var knee = -double.infinity;
      for (final side in ['L', 'R']) {
        final k = w['lowerLeg$side'];
        if (k != null) knee = math.max(knee, k.getTranslation().z);
      }
      // (as far out as the arms reach as the body bows, but not on the
      // knees)
      final x = s * 0.085 * size;
      final shoulder = w[arm.upper.name]!.getTranslation();
      final r = 0.92 * (arm.l1 + arm.l2);
      final dx = x - shoulder.x, dy = thick - shoulder.y;
      final ahead = r * r - dx * dx - dy * dy;
      final most = shoulder.z + math.sqrt(math.max(0.0, ahead)) - long * 0.5;
      final near = knee + 0.03 * size + long * 0.5;
      centre = underShoulders
          // (as wide as the shoulders: outside the knees, so beside them
          // at the nearest)
          ? Vector3(shoulder.x, 0, math.max(knee + 0.25 * long, shoulder.z))
          : Vector3(
              x,
              0,
              math.max(near, math.min(knee + 0.1 * size + long * 0.5, most)),
            );
    } else {
      final hw = w[head.name]!;
      var at = hw.getTranslation();
      if (headSkin.isNotEmpty) {
        var y = double.infinity;
        for (final p in headSkin) {
          final q = hw.transformed3(p.clone());
          if (q.y < y) {
            y = q.y;
            at = q;
          }
        }
      }
      // A triangle under the forehead, the fingertips nearly meeting (or
      // as far forward as the arms reach: _dogezaReach).
      final x = s * (math.sin(slant) * long * 0.5 + 0.008 * size);
      final shoulder = w[arm.upper.name]!.getTranslation();
      final r = 0.95 * (arm.l1 + arm.l2);
      final wx = x + s * math.sin(slant) * long * 0.5;
      final dx = wx - shoulder.x, dy = thick - shoulder.y;
      final ahead = r * r - dx * dx - dy * dy;
      final most =
          shoulder.z + math.sqrt(math.max(0.0, ahead)) + fingers.z * long * 0.5;
      centre = Vector3(x, 0, math.min(at.z, most));
    }
    // The wrist as high as puts the lowest of the palm on the floor.
    final under = skin.isEmpty
        ? thick
        : -skin.map((p) => (x * p.x + y * p.y + z * p.z).y).reduce(math.min);
    final wrist = centre - fingers * (long * 0.5)
      ..y = under + 0.002 * size;
    plan.add((arm, wrist, turn));
  }
  // Where the hands are down and the arms do not reach the floor (short
  // arms on a long body), the back bends on down until they do (a little
  // from the start: as far as the hands are on their way).
  final spine = joints['spine'];
  Channel? bend;
  for (final c in clip.channels) {
    if (c.target == spine && c.path == AnimPath.rotation) bend = c;
  }
  // (Not in dogeza: there the forehead is down and the hands go where
  // the arms reach.)
  if (spine != null && bend != null && byHead == null) {
    // (on all fours one bend for the whole time, so the back still rises
    // and falls as the move has it)
    double? once;
    for (var i = 0; i < count && i < bend.times.length; i++) {
      final t = bend.times[i];
      final e = _eased(weight, t);
      if (e <= 0) continue;
      clip.apply(
        underShoulders && once == null
            ? (down.first + math.min(down.last, clip.duration)) / 2
            : t,
      );
      var q0 = spine.rotation.clone();
      double far(double deg) {
        spine.rotation =
            q0 * Quaternion.axisAngle(Vector3(1, 0, 0), deg * math.pi / 180);
        final at = _worlds(root);
        var most = 0.0;
        for (final (arm, wrist, _) in plan) {
          final d =
              (wrist - at[arm.upper.name]!.getTranslation()).length /
              (arm.l1 + arm.l2);
          most = math.max(most, d);
        }
        return most;
      }

      final reach = underShoulders ? 0.88 : 0.95;
      if (once == null && far(0) <= reach) continue;
      final way = far(10) < far(-10) ? 1.0 : -1.0;
      var lo = 0.0, hi = 45.0 * way;
      if (once != null) {
        lo = once;
      } else if (far(hi) > reach) {
        lo = hi;
      } else {
        for (var k = 0; k < 24; k++) {
          final m = (lo + hi) / 2;
          if (far(m) > reach) {
            lo = m;
          } else {
            hi = m;
          }
        }
        lo = hi;
      }
      if (underShoulders && once == null) {
        once = lo;
        clip.apply(t);
        q0 = spine.rotation.clone();
      }
      final q =
          q0 * Quaternion.axisAngle(Vector3(1, 0, 0), lo * e * math.pi / 180)
            ..normalize();
      bend.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
    }
  }
  for (var i = 0; i < count; i++) {
    final t = left.cu.times[i];
    final e = _eased(weight, t);
    if (e <= 0) continue;
    clip.apply(t);
    w = _worlds(root);
    for (final (arm, wrist, turn) in plan) {
      final s = arm.sign;
      // (on the way, the hand rises over the knee)
      final lift = math.sin(math.pi * e) * 0.07 * size;
      _placeBy(
        arm,
        i,
        w,
        wrist + Vector3(0, lift / math.max(e, 1e-3), 0),
        turn,
        byHead == null
            ? Vector3(s * 0.8, 0.15, -0.5)
            : Vector3(s * 0.95, 0.15, -0.2),
        e,
        clip: clip,
        root: root,
      );
    }
  }
}

/// Kneeling and falling forward onto the hands: the hips sink back towards
/// the heels, the knees and shins staying where they are, as far as lets
/// the arms reach the floor under the shoulders ([weight]: when; short
/// arms would otherwise fold the back in two to get there).
void _sinkBack(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  void Function() toRest,
  List<(double, double)> weight,
) {
  final hips = joints['hips'], arm = _Arm.of('L', joints, clip);
  if (hips == null || arm == null) return;
  Channel? of(Node? n, AnimPath path) {
    for (final c in clip.channels) {
      if (c.target == n && c.path == path) return c;
    }
    return null;
  }

  final travel = of(hips, AnimPath.translation);
  if (travel == null) return;
  toRest();
  final rest = _worlds(root);
  arm.measure(rest);
  final from = weight.firstWhere((k) => k.$2 >= 1).$1;
  final until = math.min(weight.last.$1, clip.duration);
  toRest();
  clip.apply((from + until) / 2);
  final w = _worlds(root);
  final hip = w['upperLegL']?.getTranslation();
  final knee = w['lowerLegL']?.getTranslation();
  if (hip == null || knee == null) return;
  final thigh = hip - knee;
  if (thigh.y <= 0) return;
  // (over the knee: how far the thigh leans back until the arms reach the
  // floor under the shoulders, or beside the knees, with some bend
  // left in them for the back to rise and fall with a sob)
  final size = arm.l2 / 0.235;
  final shoulder = w[arm.upper.name]!.getTranslation();
  final (hand, _, _) = _handShape(root, arm, rest, size);
  final near = knee.z + 0.25 * hand;
  bool reaches(double lean) {
    final at =
        shoulder +
        _rot(Quaternion.axisAngle(Vector3(1, 0, 0), -lean), thigh) -
        thigh;
    final dz = math.max(near, at.z) - hand * 0.5 - at.z;
    final dy = at.y - 0.04 * size;
    return math.sqrt(dy * dy + dz * dz) <= 0.86 * (arm.l1 + arm.l2);
  }

  final most = 68 * math.pi / 180 - math.atan2(-thigh.z, thigh.y);
  var lean = 0.0;
  while (lean < most && !reaches(lean)) {
    lean += 0.01;
  }
  if (lean <= 0) return;

  final times = travel.times;
  final legs = [
    for (final side in ['L', 'R'])
      for (final part in ['upperLeg', 'lowerLeg']) ?joints['$part$side'],
  ];
  final turned = {for (final j in legs) j: Float32List(times.length * 4)};
  final moved = Float32List(times.length * 3);
  for (var i = 0; i < times.length; i++) {
    toRest();
    clip.apply(times[i]);
    final e = _eased(weight, times[i]);
    if (e > 0) {
      final at = _worlds(root);
      final a = Quaternion.axisAngle(Vector3(1, 0, 0), -lean * e);
      final k = at['lowerLegL']!.getTranslation();
      final d = at['upperLegL']!.getTranslation() - k;
      hips.position = hips.position + _rot(a, d) - d;
      for (final j in legs) {
        // (the thigh about its hip, the knee back again: the shin stays)
        final upper = j.name.startsWith('upperLeg');
        final above = _turn(at[j.name]!) * j.rotation.conjugated()
          ..normalize();
        j.rotation = upper
            ? ((above.conjugated() * a * above * j.rotation)..normalize())
            : ((above.conjugated() * a.conjugated() * above * j.rotation)
                ..normalize());
      }
    }
    for (final j in legs) {
      final q = j.rotation;
      turned[j]!.setAll(i * 4, [q.x, q.y, q.z, q.w]);
    }
    moved.setAll(i * 3, [hips.position.x, hips.position.y, hips.position.z]);
  }
  clip.channels
    ..removeWhere(
      (c) =>
          c == travel ||
          c.path == AnimPath.rotation && turned.containsKey(c.target),
    )
    ..add(Channel(hips, AnimPath.translation, times, moved))
    ..addAll([
      for (final e in turned.entries)
        Channel(e.key, AnimPath.rotation, times, e.value),
    ]);
}

/// Keeps the legs of the figure under [root] on the floor in every one of
/// the [count] keys of [clip], the stage's own skins measured (the shoes
/// as made, not a sole guessed from the ankle): the hips go up as far as
/// a dipping toe or knee needs, never down (the emotion poses' tiptoes,
/// heels up and squats, on every body and shoe).
void keepOnFloor(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
) => _kneelOnFloor(root, joints, clip, count);

/// When a move's knees bear on the floor with the feet still up on their
/// toes: (time, 0 to 1) keys ('kneel' goes down onto them, moves_body.dart's
/// 'kf', then lays its feet back and sits on them).
const _kneesDown = <String, List<(double, double)>>{
  'kneel': [(0, 0), (0.4, 0), (0.6, 1), (0.95, 1), (1.1, 0)],
};

/// The same on the low-poly realistic bodies, whose trousers are their
/// legs: kneeling too, the wide hem would hold the knees up.
const _kneesDownClose = <String, List<(double, double)>>{
  'kneel': [(0, 0), (0.4, 0), (0.6, 1)],
  'seizaBow': [(0, 1)],
  'dogeza': [(0, 1)],
};

/// How far a kneeling move's hips are let down to the floor under the
/// figure's own legs: (time, 0 to 1) keys ('kneel' starts as the figure
/// stands).
const _kneelSettles = <String, List<(double, double)>>{
  'kneel': [(0, 0), (0.15, 1)],
  'seizaBow': [(0, 1)],
  'dogeza': [(0, 1)],
};

/// Puts the ankle of [leg] (its hip, knee and ankle joints) at [to] in
/// key [i], the foot turned [foot] in the world, the knee staying on the
/// side it is on: the thigh and the shin are swung from where the key has
/// them (no bone is taken to be straight or the leg to hang plumb), so
/// the ankle lands where it is sent.
void _legTo(_Arm leg, int i, Node root, Vector3 to, Quaternion foot) {
  var w = _worlds(root);
  final hip = w[leg.upper.name]!.getTranslation();
  final knee = w[leg.lower.name]!.getTranslation();
  final ankle = w[leg.hand.name]!.getTranslation();
  final l1 = (knee - hip).length, l2 = (ankle - knee).length;
  var reach = to - hip;
  final d = reach.length.clamp(0.05 * (l1 + l2), 0.999 * (l1 + l2));
  final along = reach.normalized();
  reach = along * d;
  final x = (d * d + l1 * l1 - l2 * l2) / (2 * d);
  final h = math.sqrt(math.max(0.0, l1 * l1 - x * x));
  var pole = knee - (hip + ankle) * 0.5;
  pole -= along * pole.dot(along);
  if (pole.length2 < 1e-10) {
    pole = w['hips']!.getRotation().transformed(Vector3(0, 0, 1));
    pole -= along * pole.dot(along);
  }
  pole.normalize();
  final kneeTo = hip + along * x + pole * h;
  final qu = _turn(w[leg.upper.name]!);
  final above = qu * leg.upper.rotation.conjugated();
  final nu = (_arc((knee - hip).normalized(), (kneeTo - hip).normalized()) * qu)
    ..normalize();
  leg.upper.rotation = (above.conjugated() * nu)..normalize();
  w = _worlds(root);
  final k2 = w[leg.lower.name]!.getTranslation();
  final a2 = w[leg.hand.name]!.getTranslation();
  final ql = _turn(w[leg.lower.name]!);
  final nl =
      (_arc((a2 - k2).normalized(), (hip + reach - k2).normalized()) * ql)
        ..normalize();
  leg.lower.rotation = (nu.conjugated() * nl)..normalize();
  leg.hand.rotation = (nl.conjugated() * foot)..normalize();
  leg._put(leg.cu, i, leg.upper.rotation.clone());
  leg._put(leg.cl, i, leg.lower.rotation.clone());
  leg._put(leg.ch, i, leg.hand.rotation.clone());
}

/// Stands each foot of [feet] ('L', 'R') of the figure under [root] on
/// the floor in every one of the [count] keys of [clip] (the model
/// poses, moves_photo.dart): the foot keeps the way the pose turns it
/// (flat, or up on its toes) and its own leg bends as far as puts the
/// lowest of its shoe on the floor, this figure's own shoe measured. The
/// hips come down only where no foot would otherwise reach the floor. So
/// a short leg in a big shoe stands on both feet, not on a toe with the
/// other foot in the air.
void standFeet(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  String feet,
) {
  final hips = joints['hips'];
  if (hips == null) return;
  Channel? of(Node? n, AnimPath path) {
    for (final c in clip.channels) {
      if (c.target == n && c.path == path) return c;
    }
    return null;
  }

  final travel = of(hips, AnimPath.translation);
  if (travel == null) return;
  final was = {for (final e in joints.entries) e.key: e.value.rotation.clone()};
  final at = hips.position.clone();
  toRest();
  final rest = _worlds(root);
  final legs = <_Arm>[];
  final shoes = <_Arm, List<(Skin, int)>>{};
  final owners = <Skin, Node>{};
  for (final side in feet.split('')) {
    final u = joints['upperLeg$side'];
    final l = joints['lowerLeg$side'];
    final f = joints['foot$side'];
    final cu = of(u, AnimPath.rotation);
    final cl = of(l, AnimPath.rotation);
    final cf = of(f, AnimPath.rotation);
    if (u == null || l == null || f == null) continue;
    if (cu == null || cl == null || cf == null) continue;
    final leg = _Arm(side, u, l, f, cu, cl, cf)..measure(rest);
    legs.add(leg);
    final points = shoes[leg] = <(Skin, int)>[];
    for (final child in root.children) {
      final skin = child.skin, mesh = child.mesh;
      if (skin == null || mesh == null) continue;
      if (child.name != 'skin:body' && child.name != 'skin:hem') continue;
      owners[skin] = child;
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      for (var v = 0; v < mesh.vertexCount; v++) {
        var best = 0;
        for (var k = 1; k < per; k++) {
          if (skin.weights[v * per + k] > skin.weights[v * per + best]) {
            best = k;
          }
        }
        if (boneAt(skin, v * per + best) == f) {
          points.add((skin, v));
        }
      }
    }
  }
  if (legs.isEmpty || shoes.values.any((p) => p.isEmpty)) {
    for (final e in was.entries) {
      joints[e.key]!.rotation = e.value;
    }
    hips.position = at;
    _kneelOnFloor(root, joints, clip, count);
    return;
  }
  Map<_Arm, double> lows() {
    final worlds = <Node, Matrix4>{};
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
    }
    final done = <Skin>{};
    final out = <_Arm, double>{};
    for (final leg in legs) {
      var low = double.infinity;
      for (final (skin, v) in shoes[leg]!) {
        final node = owners[skin]!;
        if (done.add(skin)) skin.update(node.mesh!, worlds[node]!, worlds);
        final p = node.mesh!.positions;
        final y = worlds[node]!
            .transformed3(Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]))
            .y;
        low = math.min(low, y);
      }
      out[leg] = low;
    }
    return out;
  }

  final n = math.min(count, travel.times.length);
  // (a loop's last key is its first)
  final keys = clip.loop && n > 1 ? n - 1 : n;
  for (var i = 0; i < keys; i++) {
    final t = travel.times[i];
    clip.apply(t);
    var low = lows();
    // (no foot reaches the floor: the hips come down to the nearest)
    final least = low.values.reduce(math.min);
    if (least > 0) {
      travel.values[i * 3 + 1] -= least;
      clip.apply(t);
      low = lows();
    }
    // Where each ankle belongs, and how the foot and the knee are
    // turned.
    var w = _worlds(root);
    final plan = <(_Arm, Vector3, Quaternion)>[];
    var drop = 0.0;
    for (final leg in legs) {
      final hip = w[leg.upper.name]!.getTranslation();
      final ankle = w[leg.hand.name]!.getTranslation();
      final to = ankle + Vector3(0, -low[leg]!, 0);
      plan.add((leg, to, _turn(w[leg.hand.name]!)));
      // (a leg too short to reach its foot from there: the hips come
      // down until it does, the foot stays where it stands)
      final most = 0.975 * (leg.l1 + leg.l2);
      final flat = math.sqrt(
        math.pow(to.x - hip.x, 2) + math.pow(to.z - hip.z, 2),
      );
      final high = math.sqrt(math.max(0.0, most * most - flat * flat));
      drop = math.max(drop, (hip.y - to.y) - high);
    }
    if (drop > 0) {
      travel.values[i * 3 + 1] -= drop;
      clip.apply(t);
      w = _worlds(root);
    }
    for (final (leg, to, turn) in plan) {
      final at = w[leg.hand.name]!.getTranslation();
      if ((at - to).length < 0.0005) continue;
      clip.apply(t);
      _legTo(leg, i, root, to, turn);
    }
  }
  if (keys < n) {
    final last = n - 1;
    travel.values.setAll(last * 3, travel.values.sublist(0, 3));
    for (final leg in legs) {
      for (final c in [leg.cu, leg.cl, leg.ch]) {
        c.values.setAll(last * 4, c.values.sublist(0, 4));
      }
    }
  }
  for (final e in was.entries) {
    joints[e.key]!.rotation = e.value;
  }
  hips.position = at;
}

/// Kneeling: the hips go up, key by key, as far as keeps the
/// figure's own legs and feet (their skin, as the stage has it: thick
/// legs, big shoes) out of the floor; on a figure without skin the moves'
/// own grounding stands. By [settle] they go down to it too (the moves'
/// own grounding guesses the shoe, and a guess longer than the shoe held
/// the figure in the air), and where [knees] says they bear, a leg up on
/// its toes with the knee off the floor turns at the hip until both are
/// on it.
void _kneelOnFloor(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count, {
  List<(double, double)>? settle,
  List<(double, double)>? knees,
}) {
  final hips = joints['hips'];
  if (hips == null) return;
  Channel? travel;
  for (final c in clip.channels) {
    if (c.target == hips && c.path == AnimPath.translation) travel = c;
  }
  if (travel == null) return;
  const legs = {
    'lowerLegL', 'lowerLegR', 'footL', 'footR', //
    'upperLegL', 'upperLegR',
  };
  // The legs' points: (skin, vertex) of the body and the trouser hems.
  final points = <(Skin, int)>[];
  final kneeOf = <String, List<(Skin, int)>>{'L': [], 'R': []};
  final footOf = <String, List<(Skin, int)>>{'L': [], 'R': []};
  final owners = <Skin, Node>{};
  // Whether anything hangs over the thighs (skirts, a coat, armour).
  var hangs = false;
  for (final child in root.children) {
    final skin = child.skin, mesh = child.mesh;
    if (skin == null || mesh == null) continue;
    // (hanging cloth and armour ride on bones of their own)
    hangs |= skin.joints.any((j) => j.name.startsWith('cloth_'));
    if (child.name != 'skin:body' && child.name != 'skin:hem') continue;
    owners[skin] = child;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    for (var v = 0; v < mesh.vertexCount; v++) {
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      final j = boneAt(skin, v * per + best).name;
      if (!legs.contains(j)) continue;
      if (!j.startsWith('foot')) {
        // (the leg itself and what is on it, not a coat's skirts round it)
        Vector3 bind(String n) => -skin
            .inverseBind[skin.joints.indexWhere((x) => x.name == n)]
            .getTranslation();
        final thigh = j.startsWith('upperLeg'), side = j.substring(8);
        final a = bind(j), b = bind(thigh ? 'lowerLeg$side' : 'foot$side');
        final p = Vector3(
          skin.bindPositions[v * 3],
          skin.bindPositions[v * 3 + 1],
          skin.bindPositions[v * 3 + 2],
        );
        final ab = b - a;
        final u = ((p - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
        if ((p - (a + ab * u)).length > (thigh ? 0.4 : 1.0) * ab.length) {
          continue;
        }
        if (thigh && u < 0.5) continue;
        if (thigh || u < 0.4) {
          kneeOf[side]!.add((skin, v));
        } else if (measuredClosely(root)) {
          footOf[side]!.add((skin, v));
        }
      } else {
        footOf[j.substring(4)]!.add((skin, v));
      }
      points.add((skin, v));
    }
  }
  if (points.isEmpty) return;
  final was = {for (final e in joints.entries) e.key: e.value.rotation.clone()};
  final at = hips.position.clone();
  // The skins as the stage draws them (a bent knee keeps its round).
  Map<Node, Matrix4> pose(double t) {
    clip.apply(t);
    final worlds = <Node, Matrix4>{};
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
    }
    for (final e in owners.entries) {
      e.key.update(e.value.mesh!, worlds[e.value]!, worlds);
    }
    return worlds;
  }

  Vector3 point(Map<Node, Matrix4> worlds, (Skin, int) at) {
    final node = owners[at.$1]!, v = at.$2 * 3;
    final p = node.mesh!.positions;
    return worlds[node]!.transformed3(Vector3(p[v], p[v + 1], p[v + 2]));
  }

  if (knees != null) {
    // (a knee this near the floor stays as the move has it; more where
    // something hangs over the thighs, which hides it and would only be
    // pushed off them)
    final near = measuredClosely(root)
        ? 0.0
        : hangs
        ? 0.04
        : 0.02;
    for (final side in ['L', 'R']) {
      final leg = joints['upperLeg$side'];
      Channel? turn;
      for (final c in clip.channels) {
        if (c.target == leg && c.path == AnimPath.rotation) turn = c;
      }
      if (leg == null || turn == null) continue;
      if (kneeOf[side]!.isEmpty || footOf[side]!.isEmpty) continue;
      final out = Float32List.fromList(turn.values);
      for (var i = 0; i < turn.times.length; i++) {
        final w = _eased(knees, turn.times[i]);
        if (w <= 0) continue;
        final worlds = pose(turn.times[i]);
        final hip = worlds[leg]!.getTranslation();
        final across = worlds[hips]!.getColumn(0).xyz..normalize();
        List<Vector3> of(List<(Skin, int)> which) => [
          for (final p in which) point(worlds, p) - hip,
        ];
        final knee = of(kneeOf[side]!), foot = of(footOf[side]!);
        // How far the knee is over the toes, the leg turned by [a].
        double gap(double a) {
          final m = Matrix4.identity()..rotate(across, a);
          double low(List<Vector3> all) =>
              all.map((p) => m.rotated3(p).y).reduce(math.min);
          return low(knee) - low(foot) - near;
        }

        if (gap(0) <= 0) continue;
        var lo = 0.0, hi = 0.6;
        if (gap(hi) > 0) lo = hi;
        for (var n = 0; n < 16 && lo < hi; n++) {
          final mid = (lo + hi) / 2;
          gap(mid) > 0 ? lo = mid : hi = mid;
        }
        final q =
            Quaternion.axisAngle(Vector3(1, 0, 0), hi * w) *
            Quaternion(
              out[i * 4],
              out[i * 4 + 1],
              out[i * 4 + 2],
              out[i * 4 + 3],
            );
        out.setAll(i * 4, [q.x, q.y, q.z, q.w]);
      }
      turn.values.setAll(0, out);
    }
  }
  for (var i = 0; i < count && i < travel.times.length; i++) {
    final worlds = pose(travel.times[i]);
    var low = double.infinity;
    for (final p in points) {
      low = math.min(low, point(worlds, p).y);
    }
    if (low > 0) low *= settle == null ? 0 : _eased(settle, travel.times[i]);
    travel.values[i * 3 + 1] -= low;
  }
  for (final e in was.entries) {
    joints[e.key]!.rotation = e.value;
  }
  hips.position = at;
}

/// The highest of [faces] straight over or under (x, z), if any.
double? _topAt(List<(Vector3, Vector3, Vector3)> faces, double x, double z) {
  double? out;
  for (final (a, b, c) in faces) {
    final bx = b.x - a.x, bz = b.z - a.z, cx = c.x - a.x, cz = c.z - a.z;
    final d = bx * cz - bz * cx;
    if (d.abs() < 1e-12) continue;
    final px = x - a.x, pz = z - a.z;
    final u = (px * cz - pz * cx) / d, w = (bx * pz - bz * px) / d;
    if (u < 0 || w < 0 || u + w > 1) continue;
    final y = a.y + u * (b.y - a.y) + w * (c.y - a.y);
    if (out == null || y > out) out = y;
  }
  return out;
}

/// Kneeling hands: resting on the thighs, palms down, the fingers towards
/// the knees and turned in a little, the elbows easy at the sides;
/// [weight] (time, 0 to 1) of the way from the keyed arms. They ride
/// on the thighs as the body moves.
void _onThighs(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  List<(double, double)> weight,
) {
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = left.l2 / 0.235;
  final shapes = {
    for (final a in [left, right]) a: _handShape(root, a, rest, size),
  };
  // What lies on the thighs (skin, trousers, a coat's skirts): the
  // faces that follow the hips and legs, as the stage draws them.
  final lap = <Node, List<int>>{};
  for (final child in root.children) {
    final skin = child.skin, mesh = child.mesh;
    if (skin == null || mesh == null) continue;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    final keep = <int>[];
    for (var v = 0; v < mesh.vertexCount; v++) {
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      if (skin.jointIndices[v * per + best] >= skin.joints.length) continue;
      final n = boneAt(skin, v * per + best).name;
      if (n == 'hips' || n.startsWith('upperLeg')) keep.add(v);
    }
    final on = keep.toSet(), ix = mesh.indices, faces = <int>[];
    for (var t = 0; t + 2 < ix.length; t += 3) {
      if (on.contains(ix[t]) &&
          on.contains(ix[t + 1]) &&
          on.contains(ix[t + 2])) {
        faces.addAll([ix[t], ix[t + 1], ix[t + 2]]);
      }
    }
    if (faces.isNotEmpty) lap[child] = faces;
  }
  for (var i = 0; i < count; i++) {
    final t = left.cu.times[i];
    final e = _eased(weight, t);
    if (e <= 0) continue;
    clip.apply(t);
    final w = _worlds(root);
    final worlds = <Node, Matrix4>{};
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, m) => worlds[n] = m.clone());
    }
    // (each lap face's corners, placed)
    final faces = <(Vector3, Vector3, Vector3)>[];
    for (final MapEntry(key: node, value: ix) in lap.entries) {
      node.skin!.update(node.mesh!, worlds[node]!, worlds);
      final p = node.mesh!.positions, m = worlds[node]!;
      Vector3 at(int v) =>
          m.transformed3(Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]));
      for (var t = 0; t + 2 < ix.length; t += 3) {
        faces.add((at(ix[t]), at(ix[t + 1]), at(ix[t + 2])));
      }
    }
    for (final arm in [left, right]) {
      final s = arm.sign;
      final hip = w['upperLeg${arm.side}']!.getTranslation();
      final knee = w['lowerLeg${arm.side}']!.getTranslation();
      final axis = knee - hip;
      final along = axis.length;
      final dir = axis / along;
      // Its up, square to the thigh; the fingers along it, turned in.
      final up = Vector3(0, 1, 0) - dir * dir.y
        ..normalize();
      final fingers = dir + Vector3(-s * 0.22, 0, 0)
        ..sub(up * (dir + Vector3(-s * 0.22, 0, 0)).dot(up))
        ..normalize();
      final x = up * s, y = -fingers;
      final z = x.cross(y);
      final turn = _frame(x, y, z) * arm.rh.conjugated();
      final (long, thick, skin) = shapes[arm]!;
      final under = skin.isEmpty
          ? thick
          : -skin
                .map((p) => (x * p.x + y * p.y + z * p.z).dot(up))
                .reduce(math.min);
      final shoulder = w[arm.upper.name]!.getTranslation();
      // The middle of the hand a little past the middle of the thigh,
      // or further back where a short arm (or a long thigh) asks: the
      // whole hand stays on the thigh, the arm easy.
      Vector3? wrist;
      for (var at = 0.6; wrist == null; at -= 0.05) {
        final centre = hip + axis * at;
        // The thigh's top there: the highest of what lies on it.
        final top = _topAt(faces, centre.x, centre.z) ?? centre.y + 0.06 * size;
        final surface = Vector3(centre.x, top, centre.z);
        // (the low-poly bodies: a thigh rounder than the hand is flat
        // holds it up where it is highest under the hand)
        var over = 0.0;
        if (measuredClosely(root)) {
          for (final a in const [-0.35, -0.15, 0.15, 0.35]) {
            for (final b in const [-0.03, 0.0, 0.03]) {
              final p = surface + fingers * (long * a);
              final q = p + fingers.cross(up) * (b * size);
              final h = _topAt(faces, q.x, q.z);
              if (h == null) continue;
              final d = (Vector3(q.x, h, q.z) - surface).dot(up);
              over = math.max(over, d);
            }
          }
        }
        final put =
            surface -
            fingers * (long * 0.5) +
            up * (under + over + 0.003 * size);
        if (at <= 0.05 || (put - shoulder).length <= 0.9 * (arm.l1 + arm.l2)) {
          wrist = put;
        }
      }
      _placeBy(
        arm,
        i,
        w,
        wrist,
        turn,
        Vector3(s * 0.75, -0.2, -0.6),
        e,
        clip: clip,
        root: root,
      );
    }
  }
}

/// Dogeza: the hands go flat on the floor under the forehead, a little
/// triangle with the fingertips nearly meeting ([_onFloor]), and the
/// forehead (on the floor after [_foreheadDown]) comes up on the neck to
/// rest just over their backs. Where the arms do not reach under it (a
/// big head comes down far ahead of short arms) the hands go as far as
/// they reach and the forehead stays on the floor beyond them; [weight]
/// (time, 0 to 1): how far the forehead is down. False where, held, the
/// arms do not reach under it.
bool _dogezaReach(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  List<(double, double)> weight,
) {
  final neck = joints['neck'], head = joints['head'];
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (neck == null || head == null || left == null || right == null) {
    return true;
  }
  Channel? cn;
  for (final c in clip.channels) {
    if (c.target == neck && c.path == AnimPath.rotation) cn = c;
  }
  if (cn == null) return true;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = left.l2 / 0.235;
  final back = Matrix4.inverted(rest[head.name]!);
  final headSkin = [
    for (final p in _skinOf(root, head)) back.transformed3(p.clone()),
  ];
  if (headSkin.length < 8) return true;
  final (long, _, hand) = _handShape(root, left, rest, size);
  // How thick a hand lies flat (its x is then up): the forehead rests a
  // little over that.
  var lo = double.infinity, hi = -double.infinity;
  for (final p in hand) {
    lo = math.min(lo, p.x);
    hi = math.max(hi, p.x);
  }
  final handTop = (hand.isEmpty ? 0.03 * size : hi - lo) + 0.006 * size;
  Vector3 forehead() {
    final hw = _worlds(root)[head.name]!;
    var at = Vector3(0, double.infinity, 0);
    for (final p in headSkin) {
      final q = hw.transformed3(p.clone());
      if (q.y < at.y) at = q;
    }
    return at;
  }

  // Whether the arms reach to put the hands under the forehead.
  bool reaches() {
    final w = _worlds(root);
    final f = forehead();
    for (final arm in [left, right]) {
      final s = arm.sign;
      final fingers = Vector3(-s * math.sin(_triangle), 0, math.cos(_triangle));
      final centre = Vector3(
        s * (math.sin(_triangle) * long * 0.5 + 0.008 * size),
        0.02 * size,
        f.z,
      );
      final wrist = centre - fingers * (long * 0.5);
      final d = (wrist - w[arm.upper.name]!.getTranslation()).length;
      if (d > 0.95 * (arm.l1 + arm.l2)) return false;
    }
    return true;
  }

  var short = false;
  for (var i = 0; i < count && i < cn.times.length; i++) {
    final t = cn.times[i];
    final e = _eased(weight, t);
    if (e <= 0) continue;
    clip.apply(t);
    if (!reaches()) {
      if (e >= 1) short = true;
      continue;
    }
    final qn = neck.rotation.clone();
    double at(double deg) {
      neck.rotation =
          qn * Quaternion.axisAngle(Vector3(1, 0, 0), deg * math.pi / 180);
      return forehead().y;
    }

    // (which way of turning lifts the head)
    final up = at(10) > at(-10) ? 1.0 : -1.0;
    var a = 0.0, b = 40.0 * up;
    for (var k = 0; k < 22; k++) {
      final m = (a + b) / 2;
      if (at(m) < handTop) {
        a = m;
      } else {
        b = m;
      }
    }
    final q =
        qn *
              Quaternion.axisAngle(
                Vector3(1, 0, 0),
                (a + b) / 2 * e * math.pi / 180,
              )
          ..normalize();
    cn.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
  }
  return !short;
}

/// A kneeling bow that is not meant to touch the floor with the head:
/// where the head (hat, hair and all, as the stage draws them) would go
/// down to it, the neck lifts it clear (up to 40 degrees, a big head then
/// tips back on it by up to 35 more), [above] (of the figure's size) over
/// it.
void _headClear(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest, {
  double above = 0.01,
  bool faceUp = false,
}) {
  final neck = joints['neck'], head = joints['head'];
  if (neck == null || head == null) return;
  Channel? cn, ch;
  for (final c in clip.channels) {
    if (c.path != AnimPath.rotation) continue;
    if (c.target == neck) cn = c;
    if (c.target == head) ch = c;
  }
  if (cn == null) return;
  // The head's points: (mesh node, vertices that follow the head).
  final points = <Node, List<int>>{};
  for (final child in root.children) {
    final skin = child.skin, mesh = child.mesh;
    if (skin == null || mesh == null) continue;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    final keep = <int>[];
    for (var v = 0; v < mesh.vertexCount; v++) {
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      final j = skin.jointIndices[v * per + best];
      if (j < skin.joints.length && skin.joints[j] == head) keep.add(v);
    }
    if (keep.isNotEmpty) points[child] = keep;
  }
  final arm = _Arm.of('L', joints, clip);
  if (points.isEmpty || arm == null) return;
  toRest();
  arm.measure(_worlds(root));
  final size = arm.l2 / 0.235;
  double lowest() {
    final worlds = <Node, Matrix4>{};
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
    }
    var low = double.infinity;
    for (final MapEntry(key: node, value: keep) in points.entries) {
      node.skin!.update(node.mesh!, worlds[node]!, worlds);
      final p = node.mesh!.positions, m = worlds[node]!;
      for (final v in keep) {
        final y = m
            .transformed3(Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]))
            .y;
        low = math.min(low, y);
      }
    }
    return low;
  }

  final clear = above * size;
  for (var i = 0; i < count && i < cn.times.length; i++) {
    clip.apply(cn.times[i]);
    if (lowest() >= clear) continue;
    // How far [joint] turns back, up to [most] degrees, for the head to
    // clear the floor, set in its key.
    void lift(Node joint, Channel to, double most) {
      final was = joint.rotation.clone();
      double at(double deg) {
        joint.rotation =
            was * Quaternion.axisAngle(Vector3(1, 0, 0), deg * math.pi / 180);
        return lowest();
      }

      // (which way of turning lifts the head; [faceUp]: always the face up,
      // for bent far down over the hands either way may seem to at first)
      final up = !faceUp && at(10) > at(-10) ? 1.0 : -1.0;
      var a = 0.0, b = most * up;
      if (at(b) >= clear) {
        for (var k = 0; k < 16; k++) {
          final m = (a + b) / 2;
          if (at(m) < clear) {
            a = m;
          } else {
            b = m;
          }
        }
      }
      at(b);
      final q = joint.rotation..normalize();
      to.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
    }

    // (a head hung as low as grief's has further to come up)
    lift(neck, cn, faceUp ? 60 : 40);
    if (ch != null && i < ch.times.length && lowest() < clear - 1e-4) {
      lift(head, ch, 35);
    }
  }
}

/// Where the wall that a leaning pose's [side] ('L', 'R') shoulder rests
/// on stands (moves_photo.dart's photoWall): the furthest point of the
/// upper body that way as [clip] starts (x: the wall's plane, y: how
/// high the body touches it), the figure's own skin measured; from the
/// shoulder joint on a figure without skin. Leaves the figure posed.
Vector3 wallContact(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  String side,
) {
  final s = side == 'L' ? 1.0 : -1.0;
  clip.apply(0);
  final worlds = <Node, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
  }
  final upper = {
    'chest', 'neck', 'head', //
    'upperArm$side', 'lowerArm$side', 'hand$side',
  };
  Vector3? far;
  for (final child in root.children) {
    final skin = child.skin, mesh = child.mesh;
    if (skin == null || mesh == null) continue;
    skin.update(mesh, worlds[child]!, worlds);
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    final p = mesh.positions;
    for (var v = 0; v < mesh.vertexCount; v++) {
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      if (!upper.contains(boneAt(skin, v * per + best).name)) {
        continue;
      }
      final q = worlds[child]!.transformed3(
        Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]),
      );
      if (far == null || q.x * s > far.x * s) far = q;
    }
  }
  if (far != null) return far;
  final shoulder = joints['upperArm$side'];
  final at = shoulder == null
      ? Vector3.zero()
      : worlds[shoulder]!.getTranslation();
  return at + Vector3(s * 0.05, 0, 0);
}

/// Sitting on the floor leaning back on straight arms (moves_photo.dart):
/// the seat is set on the floor as this figure's own is shaped, each
/// foot of [feet] ('L', 'R') is stood flat on it where the pose has it,
/// and the hands are put flat on the floor behind, as far back as the
/// straight arms reach, the fingers back and out. A back too upright
/// for the arms to reach the floor leans back until they do. The seat,
/// the standing feet and the hands stay where they are all the loop.
void _sitBack(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  String feet,
) {
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  final hips = joints['hips'];
  if (left == null || right == null || hips == null) return;
  Channel? of(Node? n, AnimPath path) {
    for (final c in clip.channels) {
      if (c.target == n && c.path == path) return c;
    }
    return null;
  }

  final travel = of(hips, AnimPath.translation);
  if (travel == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = left.l2 / 0.235;
  final shapes = {
    for (final a in [left, right]) a: _handShape(root, a, rest, size),
  };
  // The legs that stand, solved as an arm is (hip, knee, ankle).
  final legs = <_Arm>[];
  for (final side in feet.split('')) {
    final u = joints['upperLeg$side'];
    final l = joints['lowerLeg$side'];
    final f = joints['foot$side'];
    final cu = of(u, AnimPath.rotation);
    final cl = of(l, AnimPath.rotation);
    final cf = of(f, AnimPath.rotation);
    if (u == null || l == null || f == null) continue;
    if (cu == null || cl == null || cf == null) continue;
    legs.add(_Arm(side, u, l, f, cu, cl, cf)..measure(rest));
  }
  // The seat's points: the body's skin on the hips and the thighs.
  const seat = {'hips', 'upperLegL', 'upperLegR'};
  final points = <(Skin, int)>[];
  final owners = <Skin, Node>{};
  for (final child in root.children) {
    final skin = child.skin, mesh = child.mesh;
    if (skin == null || mesh == null || child.name != 'skin:body') continue;
    owners[skin] = child;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    for (var v = 0; v < mesh.vertexCount; v++) {
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      if (seat.contains(boneAt(skin, v * per + best).name)) {
        points.add((skin, v));
      }
    }
  }
  double lowest() {
    final worlds = <Node, Matrix4>{};
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
    }
    final done = <Skin>{};
    var low = double.infinity;
    for (final (skin, v) in points) {
      final node = owners[skin]!;
      if (done.add(skin)) skin.update(node.mesh!, worlds[node]!, worlds);
      final p = node.mesh!.positions;
      final y = worlds[node]!
          .transformed3(Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]))
          .y;
      low = math.min(low, y);
    }
    return low;
  }

  void sit(int i) {
    clip.apply(travel.times[i]);
    if (points.isEmpty) return;
    final low = lowest();
    travel.values[i * 3 + 1] -= low;
    clip.apply(travel.times[i]);
  }

  // How far the back has to lean for the straight arms to reach the
  // floor: read at the first key, the same all the loop.
  final spine = joints['spine'];
  final bend = of(spine, AnimPath.rotation);
  sit(0);
  if (spine != null && bend != null) {
    var lean = 0.0;
    bool reaches() {
      final w = _worlds(root);
      for (final arm in [left, right]) {
        final up = w[arm.upper.name]!.getTranslation().y - shapes[arm]!.$2;
        if (up > 0.93 * (arm.l1 + arm.l2)) return false;
      }
      return true;
    }

    final q0 = spine.rotation.clone();
    while (lean < 40 && !reaches()) {
      lean += 2;
      spine.rotation =
          q0 * Quaternion.axisAngle(Vector3(1, 0, 0), -lean * math.pi / 180);
    }
    if (lean > 0) {
      // (the neck brings the head half way back up)
      for (final (ch, deg) in [
        (bend, -lean),
        (of(joints['neck'], AnimPath.rotation), lean * 0.5),
      ]) {
        if (ch == null) continue;
        final by = Quaternion.axisAngle(Vector3(1, 0, 0), deg * math.pi / 180);
        for (var i = 0; i < count && i < ch.times.length; i++) {
          final v = ch.values;
          final q =
              Quaternion(v[i * 4], v[i * 4 + 1], v[i * 4 + 2], v[i * 4 + 3]) *
                    by
                ..normalize();
          v.setAll(i * 4, [q.x, q.y, q.z, q.w]);
        }
      }
    }
  }
  // Where the feet stand and the hands lie: as the first key has them.
  sit(0);
  var w = _worlds(root);
  final hw = w['hips']!.getRotation();
  var ahead = hw.transformed(Vector3(0, 0, 1))..y = 0;
  ahead.normalize();
  final toLeft = Vector3(0, 1, 0).cross(ahead);
  final stand = <(_Arm, Vector3, Quaternion)>[];
  for (final leg in legs) {
    final at = w[leg.hand.name]!.getTranslation();
    var toes = w[leg.hand.name]!.getRotation().transformed(Vector3(0, 0, 1))
      ..y = 0;
    if (toes.length2 < 1e-6) toes = ahead.clone();
    toes.normalize();
    final hip = w[leg.upper.name]!.getTranslation();
    final ankleY = rest[leg.hand.name]!.getTranslation().y;
    // (no further than the leg reaches bent a little)
    var to = Vector3(at.x - hip.x, 0, at.z - hip.z);
    final dy = hip.y - ankleY;
    final most = 0.96 * (leg.l1 + leg.l2);
    final far = math.sqrt(math.max(0.0, most * most - dy * dy));
    if (to.length > far) to = to.normalized() * far;
    stand.add((
      leg,
      Vector3(hip.x + to.x, ankleY, hip.z + to.z),
      Quaternion.axisAngle(Vector3(0, 1, 0), math.atan2(toes.x, toes.z)) *
          leg.rh,
    ));
  }
  final lie = <(_Arm, Vector3, Quaternion)>[];
  for (final arm in [left, right]) {
    final s = arm.sign;
    final (long, thick, skin) = shapes[arm]!;
    final fingers = (toLeft * (s * 0.5) - ahead * 0.87)..normalize();
    final x = Vector3(0, s, 0), y = -fingers;
    final z = x.cross(y);
    final turn = _frame(x, y, z) * arm.rh.conjugated();
    final under = skin.isEmpty
        ? thick
        : -skin.map((p) => (x * p.x + y * p.y + z * p.z).y).reduce(math.min);
    final shoulder = w[arm.upper.name]!.getTranslation();
    final r = 0.965 * (arm.l1 + arm.l2);
    final out = 0.05 * size;
    final dy = shoulder.y - under;
    final back = math.sqrt(math.max(0.0, r * r - dy * dy - out * out));
    final wrist = shoulder + toLeft * (s * out) - ahead * back
      ..y = under + 0.002 * size;
    lie.add((arm, wrist, turn));
  }
  for (var i = 0; i < count && i < travel.times.length; i++) {
    sit(i);
    w = _worlds(root);
    for (final (leg, at, turn) in stand) {
      _legTo(leg, i, root, at, turn);
    }
    clip.apply(travel.times[i]);
    w = _worlds(root);
    for (final (arm, wrist, turn) in lie) {
      _placeBy(
        arm,
        i,
        w,
        wrist,
        turn,
        -ahead - Vector3(0, 0.3, 0),
        1,
        clip: clip,
        root: root,
      );
    }
  }
}

/// How far dogeza's hands turn in (radians): their fingertips nearly meet.
const _triangle = 40 * math.pi / 180;

/// Hands laid on the figure for a whole move (moves_emotion.dart's
/// [EmotionTouch]): each palm flat on its spot of the head or the body,
/// the fingers the way the spot wants them, riding with the head, the
/// chest, the hips or the thigh it lies on as the move goes, and rubbing
/// along the fingers where the move asks.
void _touch(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  List<EmotionTouch> touches,
) {
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = left.l2 / 0.235;
  final plan =
      <
        ({
          _Arm arm,
          String joint,
          Vector3 centre,
          Matrix4 inverse,
          Spot spot,
          Vector3 outwards,
          Vector3 fingers,
          Vector3 back,
          Vector3 pole,
          String poleOf,
          double long,
          double rub,
          int rubs,
          bool backOf,
          double Function(double time) on,
        })
      >[];
  final arms = {
    for (final a in [left, right]) ...[a.upper, a.lower, a.hand],
  };
  // The front as the move bends it (a belly folds as the body bows over):
  // every skin's points at a few moments, as seen from the joint a hand
  // rides with, put back where that joint is at rest. (The low-poly bodies
  // only: the others have bending joints that are not on the figure.)
  final bent = <String, List<Map<Skin, Float32List>>>{};
  List<Map<Skin, Float32List>> bends(String joint) => bent[joint] ??= () {
    final all = <Map<Skin, Float32List>>[];
    if (!measuredClosely(root)) return all;
    for (final part in const [0.0, 0.3, 0.6, 0.9]) {
      toRest();
      clip.apply(clip.duration * part);
      final w = _worlds(root);
      final home = rest[joint]! * Matrix4.inverted(w[joint]!) as Matrix4;
      all.add(_skinned(root, home));
    }
    toRest();
    return all;
  }();
  // How far the hands on a spot come out to clear the front.
  final out = <Spot, double>{};
  for (final t in touches) {
    final arm = t.side == 'L' ? left : right;
    final (long, thick, skin) = _handShape(root, arm, rest, size);
    final spot = t.spot.index <= Spot.nape.index
        ? _reachedSpot(
            root,
            joints,
            clip,
            count,
            toRest,
            rest,
            left,
            right,
            arm,
            t, //
            long: long,
            thick: thick,
          )
        : _spot(root, joints, rest, left, right, arm, t);
    if (spot == null) continue;
    var (joint, at, back, f, pole0) = spot;
    final pole = switch (t.pole) {
      final p? => Vector3(arm.sign * p.$1, p.$2, p.$3)..normalize(),
      null => pole0,
    };
    if (t.spot == Spot.belly &&
        touches.where((o) => o.spot == t.spot && o.out == t.out).length > 1) {
      // (side by side: the finger tips meet at the middle, not cross)
      final mid =
          (rest[left.upper.name]!.getTranslation().x +
              rest[right.upper.name]!.getTranslation().x) /
          2;
      final own = (at.x - mid) * arm.sign, least = long * 0.5 + 0.004 * size;
      if (own < least) {
        at.x = mid + arm.sign * least;
        at.z = _frontRay(root, arms, at.x, at.y, at.z);
      }
    }
    // (the fingers square to the back of the hand)
    var fingers = (f - back * f.dot(back))..normalize();
    final jr = rest[joint]!;
    final inv = Matrix4.inverted(jr);
    final turnBack = jr.getRotation()..transpose();
    // (A hand on the head: its elbow hangs from the shoulders, not the
    // head. Going with a head laid over it swung in across the chest, and
    // the arm given room there took the hand off the face.)
    final poleOf =
        measuredClosely(root) && t.spot.onHead && rest['chest'] != null
        ? 'chest'
        : joint;
    var centre =
        at +
        Vector3(0, t.lift * size, 0) +
        back * (thick + 0.004 * size + t.out * size);
    if (measuredClosely(root) &&
        !t.backOf &&
        (t.spot == Spot.temple || t.spot == Spot.backHead)) {
      final head = joints['head'];
      final lay = head == null
          ? null
          : _onRound(
              _faces(root, head),
              centre,
              fingers,
              back,
              long,
              thick,
              size,
              t.out * size,
            );
      if (lay != null) (centre, fingers, back) = lay;
    }
    if (t.spot == Spot.heart || t.spot == Spot.belly) {
      // (the whole hand on the front, not only its middle: a chest rises
      // beside the spot, and the hand lies on the highest of it)
      final x = back * arm.sign, y = -fingers, z = x.cross(y);
      final wrist = centre - fingers * (long * 0.5);
      var inside = 0.0;
      for (final p in skin) {
        final q = wrist + x * p.x + y * p.y + z * p.z;
        const none = double.negativeInfinity;
        inside = math.max(inside, _frontRay(root, arms, q.x, q.y, none) - q.z);
        for (final skins in bends(joint)) {
          final front = _frontRay(root, arms, q.x, q.y, none, points: skins);
          inside = math.max(inside, front - q.z);
        }
      }
      out[t.spot] = math.max(out[t.spot] ?? 0, math.min(inside, 0.08 * size));
    }
    if (t.tuck && trousersSeenTo[root] != null && skin.isNotEmpty) {
      final phases = <Map<Skin, Float32List>>[];
      for (var k = 0; k < 12; k++) {
        toRest();
        clip.apply(clip.duration * k / 12);
        phases.add(
          _skinned(root, jr * Matrix4.inverted(_worlds(root)[joint]!)),
        );
      }
      toRest();
      final went = _inPocket(
        root,
        arms,
        phases,
        skin,
        centre,
        fingers,
        back,
        arm.sign,
        long,
        size,
      );
      if (went != null) {
        (centre, fingers, back) = went;
        (pocketedHands[clip] ??= {}).add(t.side);
      }
    }
    plan.add((
      arm: arm,
      joint: joint,
      centre: centre,
      inverse: inv,
      spot: t.spot,
      outwards: back,
      fingers: turnBack.transformed(fingers),
      back: turnBack.transformed(back),
      pole: (rest[poleOf]!.getRotation()..transpose()).transformed(pole),
      poleOf: poleOf,
      long: long,
      rub: t.rub * size,
      rubs: t.rubs,
      backOf: t.backOf,
      on: t.on,
    ));
  }
  // (both hands on one spot come out together: one lies on the other)
  final centres = [
    for (final p in plan)
      p.inverse.transformed3(p.centre + p.outwards * (out[p.spot] ?? 0)),
  ];
  final d = clip.duration;
  // Hand [n] laid on its spot in key [i], the elbow towards [pole].
  void lay(int n, int i, Map<String, Matrix4> w, Vector3 pole) {
    final p = plan[n];
    final m = w[p.joint]!;
    final r = m.getRotation();
    final k = r.getColumn(0).length;
    if (k > 0) r.scale(1 / k);
    final f = r.transformed(p.fingers.clone());
    final b = r.transformed(p.back.clone());
    final x = b * (p.backOf ? -p.arm.sign : p.arm.sign), y = -f;
    final time = left.cu.times[i];
    final on = p.on(time);
    if (on == 0) return;
    final rub = p.rub * math.sin(2 * math.pi * p.rubs * time / d);
    final centre = m.transformed3(centres[n].clone()) + f * rub;
    _placeBy(
      p.arm,
      i,
      w,
      centre - f * (p.long * 0.5),
      _frame(x, y, x.cross(y)) * p.arm.rh.conjugated(),
      w[p.poleOf]!.getRotation().transformed(pole.clone()),
      on,
      clip: clip,
      root: root,
    );
  }

  // (An elbow that hangs into a chest leaning under it goes out to the
  // side, as far as it takes and no further: the hand stays on the face.)
  final poles = [for (final p in plan) p.pole];
  if (plan.any((p) => p.poleOf != p.joint)) {
    toRest();
    measureRoom(root);
    const looks = 9;
    for (final (n, p) in plan.indexed) {
      if (p.poleOf == p.joint) continue;
      var least = double.infinity;
      for (var k = 0; k <= 8 && least > 0.018 * size; k++) {
        final aside = Vector3(p.arm.sign, 0.1, 0.1)..normalize();
        final pole = (p.pole * (1 - k / 8) + aside * (k / 8))..normalize();
        var deep = 0.0;
        for (var l = 0; l < looks; l++) {
          final i = ((count - 1) * l / looks).round();
          if (p.on(left.cu.times[i]) < 1) continue;
          clip.apply(left.cu.times[i]);
          lay(n, i, _worlds(root), pole);
          deep = math.max(deep, armInBody(root, p.arm.side));
        }
        if (deep < least - 0.001 * size) {
          least = deep;
          poles[n] = pole;
        }
      }
    }
  }
  for (var i = 0; i < count; i++) {
    clip.apply(left.cu.times[i]);
    final w = _worlds(root);
    for (var n = 0; n < plan.length; n++) {
      lay(n, i, w, poles[n]);
    }
  }
}

/// How high up the trousers of a figure (by its root) are seen under its
/// top, at rest: where a hand can go in their pockets. None: nowhere.
final trousersSeenTo = Expando<double>();

/// The sides ('L', 'R') whose hand a clip has in the trousers' pocket.
final pocketedHands = Expando<Set<String>>();

/// The hand lying on a pocket at [centre] put in it: the finger tips turned
/// back under the cloth, and the hand moved in just as far as keeps all of
/// it below the pocket's mouth under the cloth in every one of [phases] (the
/// clothes as the legs swing), seen from the front and from the side, with the
/// wrist as far out as can be. Null if no way in hides it, or the top hangs
/// over the pocket.
(Vector3 centre, Vector3 fingers, Vector3 back)? _inPocket(
  Node root,
  Set<Node> arms,
  List<Map<Skin, Float32List>> phases,
  List<Vector3> skin,
  Vector3 centre,
  Vector3 fingers,
  Vector3 back,
  double sign,
  double long,
  double size,
) {
  final seen = trousersSeenTo[root]!;
  final cells = <(int, int), double>{};
  final cell = 0.005 * size;
  const none = double.negativeInfinity;
  // How far back the cloth in front of ([x], [y]) ever goes.
  double cloth(double x, double y) =>
      cells[((x / cell).round(), (y / cell).round())] ??= phases
          .map((p) => _frontRay(root, arms, x, y, none, points: p))
          .reduce(math.min);
  // (the same figure turned to face its own side)
  final turned = [
    for (final points in phases)
      {
        for (final MapEntry(key: skin, value: p) in points.entries)
          skin: Float32List.fromList([
            for (var k = 0; k < p.length; k += 3) ...[
              p[k + 2],
              p[k + 1],
              p[k] * sign,
            ],
          ]),
      },
  ];
  final sides = <(int, int), double>{};
  // How far in the cloth outside of (z, y) ever goes.
  double side(double z, double y) =>
      sides[((z / cell).round(), (y / cell).round())] ??= turned
          .map((p) => _frontRay(root, arms, z, y, none, points: p))
          .reduce(math.min);
  (Vector3, Vector3, Vector3)? best;
  var least = double.infinity;
  // (from where it lies: lower, further in from the hip's side, the
  // fingers turned in towards the thigh)
  for (var n = 0; n < 4 * 5 * 6; n++) {
    final aside = n % 4, swing = n ~/ 4 % 5 * 10, deg = n ~/ 20 * 9;
    final tip =
        Quaternion.axisAngle(
          Vector3(1, 0, 0),
          deg * math.pi / 180,
        ).asRotationMatrix() *
        Quaternion.axisAngle(
          Vector3(0, 0, 1),
          -sign * swing * math.pi / 180,
        ).asRotationMatrix();
    final f = tip.transformed(fingers.clone()) as Vector3;
    final b = tip.transformed(back.clone()) as Vector3;
    final wrist =
        centre -
        fingers * (long * 0.5) -
        Vector3(sign * aside * 0.01, 0.035, 0) * size;
    // (the mouth: across the knuckles)
    final mouth = wrist.y - 0.35 * long;
    if (mouth > seen - 0.005 * size) return null;
    final x = b * sign, y = -f, z = x.cross(y);
    var push = -0.03 * size;
    var covered = true;
    final heel = <(double, double)>[], into = <Vector3>[];
    for (final p in skin) {
      final q = wrist + x * p.x + y * p.y + z * p.z;
      if (q.y < mouth) {
        // (a little to spare towards the hip's side, where the cloth turns
        // away fast)
        final near = math.min(
          cloth(q.x, q.y),
          cloth(q.x + sign * 0.007 * size, q.y),
        );
        if (near == none) {
          covered = false;
          break;
        }
        push = math.max(push, q.z - near + 0.012 * size);
        into.add(q);
      } else if (q.y > mouth + 0.15 * long) {
        final near = cloth(q.x, q.y);
        if (near != none) heel.add((q.z, near));
      }
    }
    if (!covered ||
        into.any((q) => q.x * sign > side(q.z - push, q.y) - 0.01 * size)) {
      continue;
    }
    var deep = 0.0;
    var bare = 0;
    for (final (qz, near) in heel) {
      deep = math.max(deep, near - (qz - push));
      if (qz - push > near + 0.004 * size) bare++;
    }
    // (some of it is seen going in, or the arm ends in the clothes: a third
    // of it, or where a belly hangs over the wrist as much as there is)
    if (bare < heel.length * 0.15) continue;
    final little = bare < heel.length * 0.3 ? size : 0.0;
    final cost = deep + (0.0002 * deg + 0.0002 * swing + 0.002 * aside) * size;
    if (cost < least) {
      least = cost;
      best = (wrist - Vector3(0, 0, push) + f * (long * 0.5), f, b);
    }
  }
  return best;
}

/// The faces of the skin that follows [joint], as the figure stands at
/// rest: three corners each.
List<(Vector3, Vector3, Vector3)> _faces(Node root, Node joint) {
  final out = <(Vector3, Vector3, Vector3)>[];
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, _) {
      final mesh = n.mesh, skin = n.skin;
      if (mesh == null || skin == null) return;
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      final p = skin.bindPositions, ix = mesh.indices;
      bool on(int v) {
        for (var k = 0; k < per; k++) {
          if (skin.weights[v * per + k] > 0.5) {
            return skin.joints[skin.jointIndices[v * per + k]] == joint;
          }
        }
        return false;
      }

      Vector3 at(int v) => Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
      for (var t = 0; t + 2 < ix.length; t += 3) {
        if (!on(ix[t]) || !on(ix[t + 1]) || !on(ix[t + 2])) continue;
        out.add((at(ix[t]), at(ix[t + 1]), at(ix[t + 2])));
      }
    });
  }
  return out;
}

/// How far from [from] along [dir] the farthest of [faces] is met (the
/// outside of a round thing seen from outside: the least is its near
/// side); null where none is.
double? _meets(
  List<(Vector3, Vector3, Vector3)> faces,
  Vector3 from,
  Vector3 dir,
) {
  double? near;
  for (final (a, b, c) in faces) {
    final u = b - a, v = c - a;
    final h = dir.cross(v);
    final d = u.dot(h);
    if (d.abs() < 1e-12) continue;
    final q = from - a;
    final x = q.dot(h) / d;
    if (x < 0 || x > 1) continue;
    final k = q.cross(u);
    final y = dir.dot(k) / d;
    if (y < 0 || x + y > 1) continue;
    final t = v.dot(k) / d;
    if (near == null || t < near) near = t;
  }
  return near;
}

/// A flat hand laid on something round ([faces]: a head and its hair) as
/// near as it lies: tipped, about its own breadth, until the heel of it
/// and the finger tips are as near the surface as each other, and brought
/// in until the first of it touches. ([centre], the hand's middle, the way
/// of its [fingers] and of its [back] out of the surface: as it was laid,
/// and as given back.)
(Vector3, Vector3, Vector3)? _onRound(
  List<(Vector3, Vector3, Vector3)> faces,
  Vector3 centre,
  Vector3 fingers,
  Vector3 back,
  double long,
  double thick,
  double size,
  double out,
) {
  final across = back.cross(fingers)..normalize();
  (Vector3, Vector3, Vector3)? best;
  var least = double.infinity;
  for (var k = 0; k <= 16; k++) {
    final q = Quaternion.axisAngle(across, k * 0.06);
    // (the finger tips towards the surface)
    final sign = _rot(q, fingers).dot(back) < 0 || k == 0 ? 1.0 : -1.0;
    final turn = Quaternion.axisAngle(across, sign * k * 0.06);
    final f = _rot(turn, fingers), b = _rot(turn, back);
    // How far each place along the hand has to go to touch.
    final far = <double>[];
    for (var i = 0; i <= 8; i++) {
      final from = centre + f * (long * (i / 8 - 0.5) * 0.9) + b * (0.1 * size);
      final d = _meets(faces, from, -b);
      if (d != null) far.add(d - 0.1 * size);
    }
    if (far.length < 6) continue;
    final near = far.reduce(math.min);
    // (the hand's own way off it: the mean of what is left)
    final gap = far.fold(0.0, (double a, d) => a + d - near) / far.length;
    if (gap < least) {
      least = gap;
      best = (centre - b * (near - thick - out), f, b);
    }
  }
  return best;
}

/// [_spot] for a hand at the head, where [arm] gets to it on this figure:
/// a short arm does not reach round a big head (it went through it), so
/// the hand then lies nearer its own side of the head, the first place on
/// the way there that the arm reaches in every key with the fore arm
/// outside the head.
(String, Vector3, Vector3, Vector3, Vector3)? _reachedSpot(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  Map<String, Matrix4> rest,
  _Arm left,
  _Arm right,
  _Arm arm,
  EmotionTouch t, {
  required double long,
  required double thick,
}) {
  final first = _spot(root, joints, rest, left, right, arm, t);
  final head = joints['head'];
  if (first == null || head == null) return first;
  // (already on the arm's own side: nowhere nearer to go)
  if (t.spot == Spot.temple || t.spot == Spot.cheek) return first;
  final size = left.l2 / 0.235;
  final skull = _skinOf(root, head, only: 'head');
  final middle = Vector3.zero();
  for (final p in skull) {
    middle.add(p / skull.length.toDouble());
  }
  // (how far out the head is, each way from its middle)
  final ways = [for (final p in skull) (p - middle).normalized()];
  double deep(Vector3 q) {
    final o = q - middle, d = o.length;
    if (d < 1e-6) return 0.1 * size;
    var out = 0.0, near = 0.9;
    for (final (i, w) in ways.indexed) {
      final along = w.dot(o) / d;
      if (along < near) continue;
      if (along > 0.98) near = 0.98;
      out = math.max(out, (skull[i] - middle).length * along);
    }
    return math.max(0, out - d);
  }

  final inv = Matrix4.inverted(rest['head']!);
  final turnBack = rest['head']!.getRotation()..transpose();
  final worlds = [
    for (var i = 0; i < count; i++)
      () {
        clip.apply(left.cu.times[i]);
        return _worlds(root);
      }(),
  ];
  toRest();
  // How far short the arm falls, or how deep it goes into the head.
  double miss((String, Vector3, Vector3, Vector3, Vector3) spot) {
    final (_, at, back, f, pole) = spot;
    final fingers = (f - back * f.dot(back))..normalize();
    final wrist =
        at +
        Vector3(0, t.lift * size, 0) +
        back * (thick + 0.004 * size + t.out * size) -
        fingers * (0.5 * long);
    var worst = 0.0;
    for (final w in worlds) {
      final m = w['head']!;
      final want = m.transformed3(inv.transformed3(wrist.clone()));
      final p = m.rotated3(turnBack.transformed(pole.clone()));
      arm.solve(w, want, p, null);
      final elbow = arm.elbowAt, got = elbow + arm.foreWay * arm.l2;
      worst = math.max(worst, (got - want).length);
      final toRestPose = rest['head']! * Matrix4.inverted(m) as Matrix4;
      // (the fore arm's near side, and the middle of the hand)
      final f = m.rotated3(turnBack.transformed(fingers.clone()));
      for (var k = 0; k <= 8; k++) {
        final p = elbow + (got - elbow) * (k / 8);
        worst = math.max(
          worst,
          deep(toRestPose.transformed3(p)) + (k < 7 ? 0.6 * thick : 0),
        );
      }
      for (final k in [0.4, 0.8]) {
        final p = got + f * (long * k);
        worst = math.max(worst, deep(toRestPose.transformed3(p)) * 1.5);
      }
    }
    return worst;
  }

  var best = first, least = miss(first);
  for (var near = 0.1; least > 0.03 * size && near < 1.01; near += 0.1) {
    final spot = _spot(root, joints, rest, left, right, arm, t, near: near);
    if (spot == null) continue;
    final d = miss(spot);
    if (d < least - 1e-4) (best, least) = (spot, d);
  }
  return best;
}

/// Where touch [t] lays [arm]'s hand on the figure standing at rest: the
/// joint it rides with, the point on the surface, the way out of it (the
/// back of the hand), the way the fingers point and the way the elbow
/// goes (all in the world).
(String, Vector3, Vector3, Vector3, Vector3)? _spot(
  Node root,
  Map<String, Node> joints,
  Map<String, Matrix4> rest,
  _Arm left,
  _Arm right,
  _Arm arm,
  EmotionTouch t, {
  double near = 0,
}) {
  final s = arm.sign;
  final size = left.l2 / 0.235;
  final reach = left.l1 + left.l2;
  final sl = rest[left.upper.name]!.getTranslation();
  final sr = rest[right.upper.name]!.getTranslation();
  final mid = (sl + sr) * 0.5;
  final half = (sl.x - sr.x).abs() / 2;
  final hipsAt =
      rest['hips']?.getTranslation() ?? mid - Vector3(0, 0.45 * size, 0);
  final trunk = mid.y - hipsAt.y;
  final arms = {
    for (final a in [left, right]) ...[a.upper, a.lower, a.hand],
  };
  Vector3 v(double x, double y, double z) => Vector3(x, y, z)..normalize();
  if (t.spot.onHead) {
    final head = joints['head'];
    if (head == null) return null;
    final face = _skinOf(root, head, only: 'head');
    final hair = _skinOf(root, head);
    if (face.length < 8) return null;
    final c = Vector3.zero();
    for (final p in face) {
      c.add(p);
    }
    c.scale(1 / face.length);
    var (dir, fingers, pole) = switch (t.spot) {
      Spot.eyes => (
        v(s * 0.33, 0.12, 1),
        v(-s * 0.3, 1, 0),
        v(s * 0.5, -0.8, 0.3),
      ),
      Spot.cheek => (
        v(s * 0.75, -0.3, 0.6),
        v(-s * 0.15, 1, 0.15),
        v(s * 0.4, -0.9, 0.2),
      ),
      Spot.mouth => (
        v(s * 0.05, -0.45, 1),
        v(-s, 0.25, 0),
        v(s * 0.5, -0.85, 0.1),
      ),
      Spot.chin => (
        v(0, -0.8, 0.6),
        v(-s * 0.7, 0.2, 0.7),
        v(s * 0.3, -0.9, 0.3),
      ),
      Spot.forehead => (
        v(s * 0.1, 0.55, 0.85),
        v(-s, 0.15, 0),
        v(s * 0.8, -0.3, 0.4),
      ),
      Spot.temple => (v(s, 0.3, 0.2), v(0, 1, 0.2), v(s, -0.2, 0.3)),
      Spot.backHead => (
        v(s * 0.25, 0.5, -0.85),
        v(-s * 0.6, 0.5, 0.3),
        v(s, 0.3, 0.3),
      ),
      Spot.crown => (
        v(-s * 0.85, 0.55, -0.12),
        v(-s * 0.45, -0.9, 0),
        v(s, 0.7, 0.15),
      ),
      Spot.brow => (
        v(s * 0.12, 0.42, 1),
        v(-s, 0.05, 0.3),
        v(s * 0.9, -0.25, 0.35),
      ),
      _ => (v(s * 0.15, -0.55, -0.85), v(-s, 0, 0), v(s, -0.2, 0.2)),
    };
    if (near > 0) {
      // (nearer the arm: round to the side of the head, then down it to
      // the cheek)
      final to = near <= 0.5
          ? (v(s, 0.3, 0.2), v(0, 1, 0.2), v(s, -0.2, 0.3))
          : (v(s * 0.8, -0.35, 0.5), v(0, 1, 0.1), v(s * 0.7, -0.7, 0.2));
      final from = near <= 0.5
          ? (dir, fingers, pole)
          : (v(s, 0.3, 0.2), v(0, 1, 0.2), v(s, -0.2, 0.3));
      final k = near <= 0.5 ? near * 2 : near * 2 - 1;
      Vector3 mix(Vector3 a, Vector3 b) => (a * (1 - k) + b * k)..normalize();
      dir = mix(from.$1, to.$1);
      fingers = mix(from.$2, to.$2);
      pole = mix(from.$3, to.$3);
    }
    // The farthest point of the head (over the hair at the back) that
    // way, within a narrow cone of it.
    final pts =
        t.spot == Spot.backHead || t.spot == Spot.temple || t.spot == Spot.crown
        ? hair
        : face;
    Vector3? best;
    var far = -double.infinity;
    for (final cone in [0.94, 0.8, -1.0]) {
      for (final p in pts) {
        final o = p - c;
        final along = o.dot(dir);
        if (along <= 0 || o.normalized().dot(dir) < cone) continue;
        if (along > far) {
          far = along;
          best = p;
        }
      }
      if (best != null) break;
    }
    if (best == null) return null;
    if (t.spot == Spot.brow) {
      // (shading the eyes: the hand level, palm down, its edge just off
      // the brow)
      return (
        'head',
        best + Vector3(0, 0, 0.04 * size),
        Vector3(0, 1, 0),
        fingers,
        pole,
      );
    }
    final back = ((best - c).normalized() + dir)..normalize();
    return ('head', best.clone(), back, fingers, pole);
  }
  if (t.spot == Spot.knee) {
    final hip = rest['upperLeg${arm.side}']?.getTranslation();
    final knee = rest['lowerLeg${arm.side}']?.getTranslation();
    final thigh = joints['upperLeg${arm.side}'];
    if (hip == null || knee == null || thigh == null) return null;
    final at = knee + (hip - knee) * 0.22;
    var front = at.z + 0.06 * size;
    var found = false;
    for (final p in _skinOf(root, thigh)) {
      if ((p.y - at.y).abs() > 0.03 * size) continue;
      front = found ? math.max(front, p.z) : p.z;
      found = true;
    }
    return (
      'upperLeg${arm.side}',
      Vector3(at.x, at.y, front),
      Vector3(0, 0, 1),
      v(-s * 0.25, -1, 0.1),
      v(s * 0.8, 0.3, -0.3),
    );
  }
  if (t.spot == Spot.elbow) {
    // The front of the other arm's elbow, the fingers round its outside.
    final other = arm == left ? right : left;
    final at = rest[other.lower.name]!.getTranslation();
    return (
      other.lower.name,
      at + Vector3(0, 0, other.thick(root, rest)),
      v(s * 0.25, 0, 1),
      v(-s, 0.12, -0.1),
      v(s * 0.5, -0.8, 0.25),
    );
  }
  // The side of the waist at height [y] (clothes and all, not the arms).
  double waist(double y) {
    final xs = <double>[];
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, _) {
        final mesh = n.mesh, skin = n.skin;
        if (mesh == null || skin == null) return;
        final per = skin.jointIndices.length ~/ mesh.vertexCount;
        for (var k = 0; k < mesh.vertexCount; k++) {
          final py = skin.bindPositions[k * 3 + 1];
          if ((py - y).abs() > 0.03 * size) continue;
          var best = 0;
          for (var q = 1; q < per; q++) {
            if (skin.weights[k * per + q] > skin.weights[k * per + best]) {
              best = q;
            }
          }
          if (arms.contains(boneAt(skin, k * per + best))) {
            continue;
          }
          final px = skin.bindPositions[k * 3] * s;
          if (px > 0) xs.add(px);
        }
      });
    }
    xs.sort();
    return xs.isEmpty ? half * 0.7 : xs[((xs.length - 1) * 0.95).round()];
  }

  if (t.spot == Spot.pocket || t.spot == Spot.belt) {
    final belt = t.spot == Spot.belt;
    final y = hipsAt.y + (belt ? 0.12 : -0.02) * trunk;
    // (further out to the side: on the trousers' own outline, not on a
    // jacket's wider hem over them)
    var wide = waist(y);
    if (t.across != 0) {
      for (var o = 0.3 * size; o > 0.05 * size; o -= 0.01 * size) {
        final hit = _frontRay(root, arms, s * o, y - 0.09 * size, double.nan);
        if (hit.isNaN) continue;
        wide = o;
        break;
      }
    }
    final x = s * wide * ((belt ? 0.72 : 0.62) - t.across);
    final front = _frontRay(root, arms, x, y, hipsAt.z + 0.08 * size);
    return (
      'hips',
      Vector3(x, y, front),
      v(s * 0.3, 0, 1),
      belt ? v(-s * 0.8, -0.55, 0.15) : v(s * 0.12, -1, 0.15),
      belt ? v(s * 0.75, 0.1, -0.65) : v(s * 0.85, 0, -0.5),
    );
  }
  if (t.spot == Spot.hip) {
    final y = hipsAt.y + 0.1 * trunk;
    final side = waist(y);
    return (
      'hips',
      Vector3(s * side, y, hipsAt.z + 0.01 * size),
      Vector3(s, 0.1, 0)..normalize(),
      v(0, -0.45, 0.9),
      v(s * 0.9, 0.1, -0.5),
    );
  }
  // Flat on the front: the heart or the belly.
  final heart = t.spot == Spot.heart;
  final y = heart ? mid.y - 0.3 * trunk : hipsAt.y + 0.3 * trunk;
  final shoulder = rest[arm.upper.name]!.getTranslation();
  final (x, front) = _reachable(
    root,
    arms,
    shoulder,
    reach,
    y,
    s * half * ((heart ? 0.3 : 0.25) - t.across),
    s * half * 0.75,
    mid.z + 0.1 * reach,
    0.1 * reach,
  );
  return (
    heart ? (joints['chest'] != null ? 'chest' : 'hips') : 'spine',
    Vector3(x, y, front),
    Vector3(0, 0, 1),
    heart ? v(-s * 0.4, 0.9, 0) : v(-s, -0.2, 0),
    v(s * 0.6, -0.8, -0.1),
  );
}

/// How far forward the body (clothes and all, not the arms) comes at the
/// point ([x], [y]) seen from the front, the figure at rest: the nearest of
/// its surfaces there; [or] if none is there.
///
/// [points]: the skins' points to go by, if not those of the figure at rest.
double _frontRay(
  Node root,
  Set<Node> arms,
  double x,
  double y,
  double or, {
  Map<Skin, Float32List>? points,
}) {
  var front = or;
  var found = false;
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, _) {
      final mesh = n.mesh, skin = n.skin;
      if (mesh == null || skin == null) return;
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      final p = points?[skin] ?? skin.bindPositions, ix = mesh.indices;
      bool arm(int v) {
        var best = 0;
        for (var k = 1; k < per; k++) {
          if (skin.weights[v * per + k] > skin.weights[v * per + best]) {
            best = k;
          }
        }
        return arms.contains(boneAt(skin, v * per + best));
      }

      for (var t = 0; t + 2 < ix.length; t += 3) {
        final a = ix[t], b = ix[t + 1], c = ix[t + 2];
        final ax = p[a * 3], ay = p[a * 3 + 1];
        final bx = p[b * 3] - ax, by = p[b * 3 + 1] - ay;
        final cx = p[c * 3] - ax, cy = p[c * 3 + 1] - ay;
        final d = bx * cy - by * cx;
        if (d.abs() < 1e-12) continue;
        final px = x - ax, py = y - ay;
        final u = (px * cy - py * cx) / d, w = (bx * py - by * px) / d;
        if (u < 0 || w < 0 || u + w > 1) continue;
        if (arm(a) || arm(b) || arm(c)) continue;
        final z =
            p[a * 3 + 2] +
            u * (p[b * 3 + 2] - p[a * 3 + 2]) +
            w * (p[c * 3 + 2] - p[a * 3 + 2]);
        front = found ? math.max(front, z) : z;
        found = true;
      }
    });
  }
  return front;
}

/// Where on the body's front, at [y], a hand from [shoulder] reaches
/// ([reach]: the arm's length; [off]: how far out of the surface the wrist
/// is): at [from] across if the arm gets there, else the nearest point
/// towards [own] (its own side) it does get to. A round body (a puffer
/// vest on short arms) keeps the hand on its own side, never inside it.
(double, double) _reachable(
  Node root,
  Set<Node> arms,
  Vector3 shoulder,
  double reach,
  double y,
  double from,
  double own,
  double or,
  double off,
) {
  const steps = 12;
  var best = (from, or);
  for (var k = 0; k <= steps; k++) {
    final x = from + (own - from) * k / steps;
    final front = _frontRay(root, arms, x, y, or);
    best = (x, front);
    if ((Vector3(x, y, front + off) - shoulder).length <= 0.95 * reach) break;
  }
  return best;
}

/// How far (metres on the base figure) a hand under a folded fore arm may
/// press into it: they lie on each other.
const _foldNear = 0.017;

/// Arms folded on a body measured closely: the elbows hang at the sides,
/// a little forward; the left fore arm lies across the ribs under the
/// chest, its hand going on round the body under the right arm; the right
/// one lies over it, its hand flat on the left arm just above the elbow.
/// Each wrist stays straight, and each fore arm comes as far forward as
/// the body under it (and the arm under it) needs, no further.
void _foldClose(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
) {
  final body = joints['chest'] ?? joints['spine'];
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (body == null || left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = left.l2 / 0.235;
  final r = left.thick(root, rest);
  final sl = rest[left.upper.name]!.getTranslation();
  final sr = rest[right.upper.name]!.getTranslation();
  final mid = (sl + sr) * 0.5;
  final half = (sl.x - mid.x).abs();
  final arms = {
    for (final a in [left, right]) ...[a.upper, a.lower, a.hand],
  };
  final seen = <(double, double), double>{};
  double frontAt(double x, double y) =>
      seen[(x, y)] ??= _frontRay(root, arms, x, y, mid.z - 0.05 * size);
  final jr = rest[body.name]!;
  final inv = Matrix4.inverted(jr);
  final turnBack = jr.getRotation()..transpose();
  final (long, thick, _) = _handShape(root, left, rest, size);
  // (its fingers curl in as far as [thick]; it is not half that thick)
  // How far the left hand is in the right fore arm (its middle at [elbow]
  // to [wrist]) with its wrist at [at], its fingers along [way].
  double through(Vector3 at, Vector3 way, Vector3 elbow, Vector3 wrist) {
    var most = 0.0;
    final ab = wrist - elbow;
    for (final t in const [0.25, 0.45, 0.65, 0.85]) {
      final p = at + way * (long * t);
      final u = ((p - elbow).dot(ab) / ab.length2).clamp(0.0, 1.0);
      final d = (p - (elbow + ab * u)).length;
      most = math.max(most, r + thick * 0.4 - d);
    }
    return most;
  }

  // The two arms, the left hand bent round the body by [round] and up by
  // [lift], the right elbow [on] further forward and its fore arm clear of
  // the left hand if [apart], rising by [rise] more; how far they are in
  // each other then, and how far the two hands are off the arms they lie
  // on.
  (List<(_Arm, Vector3, Vector3, Vector3, Vector3)>, double, double) laid(
    double round,
    double lift,
    double on, {
    double rise = 0,
    required bool apart,
  }) {
    var under = sl; // (the left elbow, once it is known)
    var way = Vector3.zero(), from = Vector3.zero(), deep = 0.0, off = 0.0;
    final plan = <(_Arm, Vector3, Vector3, Vector3, Vector3)>[];
    for (final (arm, over) in [(left, false), (right, true)]) {
      final s = arm.sign;
      final shoulder = rest[arm.upper.name]!.getTranslation();
      // The elbow: down at the side, forward by about a third of the arm.
      final ex = mid.x + s * (half + 0.4 * r);
      final ez = shoulder.z + (over ? 0.56 + on : 0.38) * arm.l1;
      final ey =
          shoulder.y -
          math.sqrt(
            math.max(
              0.0,
              arm.l1 * arm.l1 -
                  math.pow(ex - shoulder.x, 2) -
                  math.pow(ez - shoulder.z, 2),
            ),
          );
      final elbow = Vector3(ex, ey, ez);
      // The wrist: across the body and a little up; the fore arm brought
      // forward until it is clear all along.
      final up = (over ? 0.05 + rise : 0.03) * size;
      var wz = ez - 0.06 * size;
      var wrist = elbow;
      for (var k = 0; k < 40; k++) {
        final dz = wz - ez;
        final dx = math.sqrt(
          math.max(0.0, arm.l2 * arm.l2 - dz * dz - up * up),
        );
        wrist = Vector3(ex - s * dx, ey + up, wz);
        var clear = true;
        for (var q = 0.35; q <= 1.0; q += 0.13) {
          // (Over the other hand near the elbow, over its fore arm past the
          // middle.)
          final off = !over
              ? 0.95 * r
              : q < 0.55
              ? 1.7 * r
              : 2.7 * r;
          final p = elbow + (wrist - elbow) * q;
          for (final dy in [-0.6 * r, 0.6 * r]) {
            if (p.z < frontAt(p.x, p.y + dy) + off) clear = false;
          }
        }
        if (over && apart && through(from, way, elbow, wrist) > 0.002 * size) {
          clear = false;
        }
        if (clear) break;
        wz += 0.006 * size;
      }
      // The left hand goes on along the fore arm, bent round the body; the
      // right one bends down onto the left arm, above its elbow.
      final fore = (wrist - elbow).normalized();
      var fingers = (fore + Vector3(0, lift, -round))..normalize();
      if (over) {
        final onto = sl + (under - sl) * 0.7 + Vector3(0, 0, r);
        fingers = (onto - wrist).normalized();
        const most = 0.95;
        final bend = math.acos(fore.dot(fingers).clamp(-1.0, 1.0));
        if (bend > most) {
          final side = (fingers - fore * fore.dot(fingers)).normalized();
          fingers = fore * math.cos(most) + side * math.sin(most);
        }
        deep = through(from, way, elbow, wrist);
        for (final (h, a, b) in [
          (wrist + fingers * (long * 0.5), sl, under),
          (from + way * (long * 0.5), sr, elbow),
        ]) {
          final u = ((h - a).dot(b - a) / (b - a).length2).clamp(0.0, 1.0);
          off += (h - (a + (b - a) * u)).length;
        }
      } else {
        under = elbow;
        (from, way) = (wrist, fingers);
      }
      final out = Vector3(-s * 0.45, 0, 1);
      final back = (out - fingers * out.dot(fingers))..normalize();
      plan.add((
        arm,
        inv.transformed3(wrist),
        inv.transformed3(elbow),
        turnBack.transformed(fingers),
        turnBack.transformed(back),
      ));
    }
    return (plan, deep, off);
  }

  // As it is on a slim body, where the two lie on each other. A thicker
  // one brings the left hand up into the right fore arm: then the hand is
  // bent closer round the body or passes lower under the arm, or the fore
  // arm comes forward over it, whichever changes least and leaves the right
  // hand on the arm it lies on.
  final base = laid(0.55, 0.2, 0, apart: false);
  var plan = base.$1;
  if (base.$2 > _foldNear * size) {
    var best = base.$2;
    for (final round in const [0.55, 0.65, 0.75, 0.85]) {
      for (final lift in const [0.2, 0.05, -0.1, -0.25]) {
        for (final on in const [0.0, 0.02]) {
          for (final (rise, apart) in const [
            (0.0, false), (0.0, true), (0.03, false), (0.03, true), //
            (0.06, false), (0.06, true),
          ]) {
            final (p, deep, off) = laid(
              round,
              lift,
              on,
              rise: rise,
              apart: apart,
            );
            final cost =
                math.max(0.0, deep) +
                0.7 * math.max(0.0, off - base.$3) +
                size *
                    (0.03 * (round - 0.55) +
                        0.01 * (0.2 - lift) +
                        0.08 * on +
                        0.05 * rise);
            if (cost >= best) continue;
            // (the left palm not into the body: its middle and its tips)
            final (_, wrist, _, way, _) = p.first;
            final at = jr.transformed3(wrist.clone());
            final f = jr.getRotation().transformed(way.clone());
            if ((round > 0.55 || lift < 0.2) &&
                !const [0.5, 0.95].every((t) {
                  final q = at + f * (long * t);
                  return q.z >
                      frontAt(q.x, q.y) + thick * (t < 0.9 ? 0.8 : 1.4);
                })) {
              continue;
            }
            (best, plan) = (cost, p);
          }
        }
      }
    }
  }
  for (var i = 0; i < count; i++) {
    clip.apply(left.cu.times[i]);
    final w = _worlds(root);
    final m = w[body.name]!;
    final rot = m.getRotation();
    final k = rot.getColumn(0).length;
    if (k > 0) rot.scale(1 / k);
    for (final (arm, wrist, elbow, fingers, back) in plan) {
      final f = rot.transformed(fingers.clone());
      final b = rot.transformed(back.clone());
      final x = b * arm.sign, yy = -f;
      final at = m.transformed3(wrist.clone());
      final shoulder = w[arm.upper.name]!.getTranslation();
      _placeBy(
        arm,
        i,
        w,
        at,
        _frame(x, yy, x.cross(yy)) * arm.rh.conjugated(),
        m.transformed3(elbow.clone()) - (shoulder + at) * 0.5,
        1,
        clip: clip,
        root: root,
      );
    }
  }
}

/// Arms folded flat across the chest (the emotion moves'): each fore arm
/// lies across the body just in front of it, the right one over the left,
/// and each hand is tucked at the other upper arm: the right one round
/// the outside of the left arm, the left one under the right arm.
void _foldTucked(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
) {
  final body = joints['chest'] ?? joints['spine'];
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  if (body == null || left == null || right == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = left.l2 / 0.235;
  final r = left.thick(root, rest);
  final sl = rest[left.upper.name]!.getTranslation();
  final sr = rest[right.upper.name]!.getTranslation();
  final mid = (sl + sr) * 0.5;
  final half = (sl.x - mid.x).abs();
  final reach = left.l1 + left.l2;
  final y = mid.y - 0.62 * left.l1;
  final front = _frontAt(
    root,
    {
      for (final a in [left, right]) ...[a.upper, a.lower, a.hand],
    },
    y,
    half * 0.75,
    0.05 * size,
    mid.z + 0.1 * size,
  );
  final jr = rest[body.name]!;
  final inv = Matrix4.inverted(jr);
  final turnBack = jr.getRotation()..transpose();
  final plan = <(_Arm, Vector3, Vector3, Vector3, Vector3, double)>[];
  for (final (arm, over) in [(left, false), (right, true)]) {
    final s = arm.sign;
    final (long, thick, _) = _handShape(root, arm, rest, size);
    // The palm on the other arm, just in front of the body's side: the
    // over hand round the outside of it, the under hand tucked beneath;
    // the wrist clear of the chest's front where the fore arm crosses it.
    // (Short arms round a big body, a puffer vest: the hands come back
    // towards their own sides as far as the arms need, never into it.)
    final shoulder = rest[arm.upper.name]!.getTranslation();
    final py = y + (over ? 0.02 : -0.1) * size;
    final off = over ? 0.6 * r : -0.2 * r;
    final clear = front + (over ? 2.2 : 1) * r - 0.45 * long;
    final arms = {
      for (final a in [left, right]) ...[a.upper, a.lower, a.hand],
    };
    var palm = Vector3.zero();
    const steps = 12;
    final from = mid.x - s * (half + (over ? 0.6 : -0.1) * r);
    final own = mid.x + s * 0.4 * half;
    for (var k = 0; k <= steps; k++) {
      final x = from + (own - from) * k / steps;
      final local = _frontRay(root, arms, x, py, front);
      palm = Vector3(x, py, math.max(local + off, clear));
      final wrist = palm + Vector3(0, 0, 0.47 * long);
      if ((wrist - shoulder).length <= 0.93 * reach) break;
    }
    // The fingers wrap back round the arm; the back of the hand faces out.
    final fingers = Vector3(-s * 0.25, -0.15, -1)..normalize();
    final out = Vector3(-s, 0, over ? 0.35 : 0.1)..normalize();
    final back = (out - fingers * out.dot(fingers))..normalize();
    final centre = palm + back * (thick + 0.004 * size);
    plan.add((
      arm,
      inv.transformed3(centre),
      turnBack.transformed(fingers),
      turnBack.transformed(back),
      turnBack.transformed(Vector3(s * 0.9, -0.45, 0.1)),
      long,
    ));
  }
  for (var i = 0; i < count; i++) {
    clip.apply(left.cu.times[i]);
    final w = _worlds(root);
    final m = w[body.name]!;
    final rot = m.getRotation();
    final k = rot.getColumn(0).length;
    if (k > 0) rot.scale(1 / k);
    for (final (arm, centre, fingers, back, pole, long) in plan) {
      final f = rot.transformed(fingers.clone());
      final b = rot.transformed(back.clone());
      final x = b * arm.sign, yy = -f;
      _placeBy(
        arm,
        i,
        w,
        m.transformed3(centre.clone()) - f * (long * 0.5),
        _frame(x, yy, x.cross(yy)) * arm.rh.conjugated(),
        rot.transformed(pole.clone()),
        1,
        clip: clip,
        root: root,
      );
    }
  }
}

/// Where the fist closes round its grip on the hand [hand] of the figure
/// under [root] (`fistGrip`: the middle of what a fist holds), from the
/// hand joint, in the world's axes as the figure stands at rest ([rest]).
/// Read off the hand's own skin (its width, its length, and whether it is
/// built open or closed), as fistGrip works it out from the hand's sizes.
/// With it, the hand's width (`FacetSpec.handW`). Null when the hand has
/// too little skin to read.
({Vector3 grip, double handW})? fistGripOf(
  Node root,
  Node hand,
  Map<String, Matrix4> rest,
) {
  final wrist = rest[hand.name]!.getTranslation();
  final skin = _skinOf(root, hand);
  if (skin.length < 8) return null;
  var lowY = wrist.y, minX = 1e9, maxX = -1e9, minZ = 1e9, maxZ = -1e9;
  for (final p in skin) {
    lowY = math.min(lowY, p.y);
    minX = math.min(minX, p.x);
    maxX = math.max(maxX, p.x);
    minZ = math.min(minZ, p.z);
    maxZ = math.max(maxZ, p.z);
  }
  // (body.dart's buildHand: the widest level is 1.08 of the hand's width
  // across, front to back, open or closed; a fist is twice as thick, and
  // 0.86 of the hand's length long)
  final handW = (maxZ - minZ) / 1.08;
  final fist = (maxX - minX) / handW > 0.75;
  final handLen = (wrist.y - lowY) / (fist ? 0.86 : 1.0);
  final th = handW * 0.24;
  // (in from the wrist's middle towards the body by th, as fistGrip is)
  final inward = wrist.x > 0 ? -th : th;
  return (grip: Vector3(inward, -handLen * 0.56, 0.003), handW: handW);
}

/// How many of the sip's keys the drinking arm is chosen by.
const _drinkSamples = 12;

/// The right fist brings a bottle (potion_prop.dart) to the lips: its lip
/// on them, held in the fist round its body (the bottle along the fist's
/// grip, `fistGrip`, as a sword's grip is seated), tipped up to drink as
/// the move tips the head back. The way it comes to the mouth, the turn
/// of the fist round it and where the elbow goes are chosen once for the
/// figure, from the sip's keys: the wrist bent as little as can be, the
/// elbow bent (not reaching out straight, not folded shut), raised and
/// out to the side as a person drinking from a bottle holds it, the fist
/// and the bottle clear of the face. [weight] as for [_mic].
void _drink(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  double Function(double t) weight,
) {
  final head = joints['head'], hips = joints['hips'];
  final arm = _Arm.of('R', joints, clip);
  if (head == null || hips == null || arm == null) return;
  toRest();
  final rest = _worlds(root);
  arm.measure(rest);
  final size = arm.l2 / 0.235;
  final lips = mouthInHead(root, joints, toRest)!;
  final fist = fistGripOf(root, arm.hand, rest);
  final grip = fist?.grip ?? Vector3(0.026 * size, -0.098 * size, 0.003);
  // (the bottle is sized by the hand that holds it; its mouth from the
  // hand joint, the hand hanging at rest)
  final handW = fist?.handW ?? potionHand * size;
  final bottle = handW / potionHand;
  final tip = grip + potionAxis * (potionMouth * bottle);
  // The head's skin in its own frame (to keep the fist off the face).
  final hr = rest[head.name]!;
  final toHead = Matrix4.inverted(hr);
  final face = [
    for (final p in _skinOf(root, head, only: 'head')) toHead.transformed3(p),
  ];
  final reach = arm.l1 + arm.l2;
  // (half the head's width: where the eyes are, across it)
  var faceHalf = 0.08 * size;
  if (face.isNotEmpty) {
    faceHalf = face.map((p) => p.x.abs()).reduce(math.max);
  }
  // (the right eye, about: half the head's half width up from the lips,
  // two fifths of it out to the right)
  final eye = lips + Vector3(-0.4 * faceHalf, 0.5 * faceHalf, 0);

  // The sip tips the head back: how far, at a pose (0 as it starts, 1
  // tipped back the most), to go from the way it is held as the bottle
  // comes to the lips to the way it is held tipped up.
  double lookUp(Map<String, Matrix4> w) => math.asin(
    _rot(_turn(w[head.name]!), Vector3(0, 0, 1)).y.clamp(-1.0, 1.0),
  );
  final full = [
    for (var i = 0; i < count; i++)
      if (weight(arm.cu.times[i]) >= 1) i,
  ];
  if (full.isEmpty) return;
  var lo = double.infinity, hi = -double.infinity;
  for (final i in full) {
    clip.apply(arm.cu.times[i]);
    final a = lookUp(_worlds(root));
    lo = math.min(lo, a);
    hi = math.max(hi, a);
  }
  double tipOf(Map<String, Matrix4> w) =>
      hi - lo < 0.05 ? 1.0 : ((lookUp(w) - lo) / (hi - lo)).clamp(0.0, 1.0);
  // A few of the sip's keys to choose by.
  final picks = <int>{
    for (var n = 0; n < _drinkSamples; n++)
      full[(n * (full.length - 1) / (_drinkSamples - 1)).round()],
  };
  final samples = <(Map<String, Matrix4>, double)>[];
  for (final i in picks) {
    clip.apply(arm.cu.times[i]);
    final w = _worlds(root);
    samples.add((w, tipOf(w)));
  }

  // One way of holding it: [out] the way from the lips out along the
  // bottle (the head's frame: +x its left, +y up, +z ahead), [roll] the
  // fist's turn round the bottle, [pole] where the elbow goes (the hips'
  // frame). Solved in pose [w]: the arm's turns, the hand's place, the
  // elbow's.
  ({
    (Quaternion, Quaternion, Quaternion, double) got,
    Vector3 hand,
    Vector3 elbow,
    Vector3 shoulder,
    Vector3 along,
    double wrist,
  })
  place(Map<String, Matrix4> w, Vector3 out, double roll, Vector3 pole) {
    final hw = w[head.name]!;
    final hq = _turn(hw), pq = _turn(w[hips.name]!);
    // (the bottle runs from its bottom to its mouth: back along [out])
    final along = -_rot(hq, out.normalized());
    final r = Quaternion.axisAngle(along, roll) * _arc(potionAxis, along);
    final lipsW = hw.transformed3(lips.clone());
    final hand = lipsW - _rot(r, tip.clone());
    final poleW = _rot(pq, pole.clone());
    final got = arm.solve(w, hand, poleW, r);
    // (where the solve puts the elbow, as _Arm.solve works it out)
    final shoulder = w[arm.upper.name]!.getTranslation();
    var to = hand - shoulder;
    final d = math.min(to.length, reach * 0.985);
    to = to.normalized() * d;
    final x = (d * d + arm.l1 * arm.l1 - arm.l2 * arm.l2) / (2 * d);
    final high = math.sqrt(math.max(0, arm.l1 * arm.l1 - x * x));
    final ax = to / d;
    var o = poleW - ax * poleW.dot(ax);
    if (o.length2 < 1e-8) o = Vector3(0, -1, 0);
    o.normalize();
    final elbow = shoulder + ax * x + o * high;
    // (how far the wrist bends: the hand's length off the fore arm's line;
    // read through the turn's matrix, as the arm is posed)
    final wrist = math.acos(
      (hand - elbow)
          .normalized()
          .dot(_rot(r, Vector3(0, -1, 0)))
          .clamp(-1.0, 1.0),
    );
    return (
      got: got,
      hand: hand,
      elbow: elbow,
      shoulder: shoulder,
      along: along,
      wrist: wrist,
    );
  }

  const deg = 180 / math.pi;
  // How badly a way of holding it reads in pose [w] (0: as wanted).
  double cost(
    Map<String, Matrix4> w,
    double tip,
    Vector3 out,
    double roll,
    Vector3 pole,
  ) {
    final p = place(w, out, roll, pole);
    final pq = _turn(w[hips.name]!);
    final down = _rot(pq, Vector3(0, -1, 0));
    final right = _rot(pq, Vector3(-1, 0, 0));
    final up = -down;
    var c = 0.0;
    // (What must hold costs a lot, what looks better a little.)
    // Reached without stretching: the elbow bent 62 to 125 degrees (180:
    // straight), best near 85.
    final s = p.shoulder, e = p.elbow, h = p.hand;
    final far = (h - s).length / reach;
    if (far > 0.92) c += 300 * (far - 0.92);
    final elbow =
        math.acos(
          (s - e).normalized().dot((h - e).normalized()).clamp(-1.0, 1.0),
        ) *
        deg;
    c += 0.03 * (elbow - 85).abs();
    if (elbow > 125) c += 3 * (elbow - 125);
    if (elbow < 62) c += 3 * (62 - elbow);
    // The upper arm raised and out to the side.
    final ua = (e - s).normalized();
    final raised = math.acos(ua.dot(down).clamp(-1.0, 1.0)) * deg;
    if (raised < 50) c += 3 * (50 - raised);
    if (raised > 90) c += raised - 90;
    // (out: seen from above, the elbow's way from the shoulder turned
    // from straight ahead to the side; a raised arm counts as out)
    final flat = ua - down * ua.dot(down);
    final side = flat.length < 1e-6 ? 0.0 : flat.normalized().dot(right);
    if (side < 0.25) c += 400 * (0.25 - side);
    // The wrist bent as little as can be (none above 32 degrees).
    final wrist = p.wrist * deg;
    c += 0.1 * wrist;
    if (wrist > 32) c += 3 * (wrist - 32);
    // Tipped up to drink, its bottom above its mouth: a little as it comes
    // to the lips, well up with the head tipped back.
    final tilt = math.asin((-p.along.dot(up)).clamp(-1.0, 1.0)) * deg;
    final least = 5 + 20 * tip;
    if (tilt < least) c += 3 * (least - tilt);
    if (tilt < least + 15) c += 0.1 * (least + 15 - tilt);
    // Into the mouth from in front, not lying along the cheek: within 45
    // degrees of straight in.
    final back = _rot(_turn(w[head.name]!), Vector3(0, 0, -1));
    final into = math.acos(p.along.dot(back).clamp(-1.0, 1.0)) * deg;
    if (into > 45) c += 8 * (into - 45);
    // The fist and the bottle's bottom off the face.
    final inHead = Matrix4.inverted(w[head.name]!);
    final turn =
        Quaternion.axisAngle(p.along, roll) * _arc(potionAxis, p.along);
    final fist = inHead.transformed3(h + _rot(turn, grip.clone()));
    final bottom = inHead.transformed3(
      h + _rot(turn, grip + potionAxis * (potionBody.$1 * bottle)),
    );
    // (and off the eye, the face seen from ahead: the fist, about as wide
    // as the hand, clear of the right eye with a little room)
    final fwd = _rot(pq, Vector3(0, 0, 1));
    final eyeW = w[head.name]!.transformed3(eye.clone());
    final fistW = h + _rot(turn, grip.clone());
    var across = fistW - eyeW;
    across -= fwd * across.dot(fwd);
    final cover = 0.5 * handW + 0.02 * size - across.length;
    if (cover > 0) c += 300 * cover / size;
    for (final q in face) {
      final f = 0.065 * size - (q - fist).length;
      if (f > 0) c += 300 * f / size;
      final b = 0.03 * size - (q - bottom).length;
      if (b > 0) c += 300 * b / size;
    }
    return c;
  }

  // The ways tried: out from the lips ahead, some to the figure's right
  // and up or down; the elbow out to the right, at heights and ahead or
  // back; every turn of the fist round the bottle. One way for the bottle
  // coming to the lips, one for it tipped up, and between them as the head
  // tips back.
  final outs = [
    for (var sx = 0; sx <= 8; sx++)
      for (var sy = -4; sy <= 3; sy++) Vector3(-sx * 0.25, sy * 0.2, 1),
  ];
  final poles = [
    for (final py in [-0.8, -0.4, 0.0, 0.4, 0.8])
      for (final pz in [-0.4, 0.0, 0.4, 0.8, 1.2]) Vector3(-1, py, pz),
  ];
  const rolls = 24;
  _Hold search(List<(Map<String, Matrix4>, double)> keys, {_Hold? from}) {
    // (the middle key first: the best turn there for each way, then each
    // way scored on all the keys; going on [from] another way, on every
    // sample key, on the way between them)
    final mid = keys[keys.length ~/ 2].$1;
    var best = double.infinity;
    var hold = (out: outs.first, roll: 0.0, pole: poles.first);
    for (final o in outs) {
      for (final pl in poles) {
        var r0 = 0.0, w0 = double.infinity;
        for (var k = 0; k < rolls; k++) {
          final r = k * 2 * math.pi / rolls;
          final wb = place(mid, o, r, pl).wrist;
          if (wb < w0) {
            w0 = wb;
            r0 = r;
          }
        }
        var c = 0.0;
        final way = (out: o, roll: r0, pole: pl);
        for (final (w, t) in from == null ? keys : samples) {
          final h = from == null ? way : _between(from, way, t);
          c += cost(w, t, h.out, h.roll, h.pole);
        }
        if (c < best) {
          best = c;
          hold = way;
        }
      }
    }
    return hold;
  }

  final low = [
    for (final s in samples)
      if (s.$2 < 0.35) s,
  ];
  final high = [
    for (final s in samples)
      if (s.$2 > 0.65) s,
  ];
  var start = search(low.isEmpty ? high : low);
  var end = search(high.isEmpty ? low : high, from: start);
  double total(_Hold a, _Hold b) {
    var c = 0.0;
    for (final (w, t) in samples) {
      final h = _between(a, b, t);
      c += cost(w, t, h.out, h.roll, h.pole);
    }
    return c;
  }

  // (and the turns fine-tuned together, on every sample key)
  var best = total(start, end);
  final (s0, e0) = (start, end);
  for (var j = -6; j <= 6; j++) {
    for (var k = -6; k <= 6; k++) {
      final a = (out: s0.out, roll: s0.roll + j * math.pi / 72, pole: s0.pole);
      final b = (out: e0.out, roll: e0.roll + k * math.pi / 72, pole: e0.pole);
      final c = total(a, b);
      if (c < best) {
        best = c;
        start = a;
        end = b;
      }
    }
  }

  // Every key: placed (blended in and out as [weight] says).
  final keyed = [
    for (final c in [arm.cu, arm.cl, arm.ch]) Float32List.fromList(c.values),
  ];
  for (var i = 0; i < count; i++) {
    final u = weight(arm.cu.times[i]);
    if (u <= 0) continue;
    clip.apply(arm.cu.times[i]);
    final w = _worlds(root);
    final h = _between(start, end, tipOf(w));
    arm.put(i, w, place(w, h.out, h.roll, h.pole).got);
    if (u >= 1) continue;
    for (final (n, c) in [arm.cu, arm.cl, arm.ch].indexed) {
      final k = keyed[n], v = c.values, o = i * 4;
      var dot = 0.0;
      for (var e = 0; e < 4; e++) {
        dot += k[o + e] * v[o + e];
      }
      final s = dot < 0 ? -u : u;
      final q = Quaternion(
        k[o] * (1 - u) + v[o] * s,
        k[o + 1] * (1 - u) + v[o + 1] * s,
        k[o + 2] * (1 - u) + v[o + 2] * s,
        k[o + 3] * (1 - u) + v[o + 3] * s,
      )..normalize();
      v.setAll(o, [q.x, q.y, q.z, q.w]);
    }
  }
}

/// A way of holding the potion ([_drink]).
typedef _Hold = ({Vector3 out, double roll, Vector3 pole});

/// [t] of the way from [a] to [b] (the turn round the shorter way).
_Hold _between(_Hold a, _Hold b, double t) {
  var d = (b.roll - a.roll) % (2 * math.pi);
  if (d > math.pi) d -= 2 * math.pi;
  Vector3 mix(Vector3 x, Vector3 y) => x * (1 - t) + y * t;
  return (
    out: mix(a.out, b.out),
    roll: a.roll + d * t,
    pole: mix(a.pole, b.pole),
  );
}

/// For tests: [_Arm.solve] on the [side] ('L' or 'R') arm of the figure
/// under [root] (standing at rest by [toRest]), in [clip] (which keys the
/// arm) at its first key: the wrist sent to [wrist], the elbow towards
/// [pole], the hand turned by [turn]. Returns how far the solve says the
/// wrist is bent, and how far it is bent in the arm the solve posed (the
/// fore arm's line against the hand's, read off the joints' matrices),
/// radians.
@visibleForTesting
(double said, double posed) solvedWristBend(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  void Function() toRest,
  String side,
  Vector3 wrist,
  Vector3 pole,
  Quaternion turn,
) {
  final arm = _Arm.of(side, joints, clip)!;
  toRest();
  arm.measure(_worlds(root));
  final t = arm.cu.times.first;
  clip.apply(t);
  final got = arm.solve(_worlds(root), wrist, pole, turn);
  arm.put(0, _worlds(root), got);
  clip.apply(t);
  final w = _worlds(root);
  final hand = w[arm.hand.name]!;
  final fore = hand.getTranslation() - w[arm.lower.name]!.getTranslation();
  final down = hand.transformed3(Vector3(0, -1, 0)) - hand.getTranslation();
  return (
    got.$4,
    math.acos(fore.normalized().dot(down.normalized()).clamp(-1.0, 1.0)),
  );
}

/// How far [hand] is twisted round the fore arm from [fore] (radians;
/// both the world turns an [_Arm.solve] gives: the fore arm runs along
/// its frame's y).
double _twist(Quaternion fore, Quaternion hand) {
  final rel = fore.conjugated() * hand;
  return 2 * math.atan2(rel.y.abs(), rel.w.abs());
}

/// How badly [hand] is twisted round the fore arm: past what a fore arm
/// turns easily (45 degrees either way) in full, within it a little
/// (radians).
double _overTwist(Quaternion fore, Quaternion hand) {
  final t = _twist(fore, hand);
  return math.max(0, t - math.pi / 4) + 0.1 * t;
}

/// [v] turned by [q] (as the arm's solves turn: its matrix).
Vector3 _rot(Quaternion q, Vector3 v) => q.asRotationMatrix().transformed(v);

/// A part of the trunk as the arm must stay out of it: the skin that
/// follows [joint], in the joint's own frame, as a pillar from [y0] up to
/// [y1], [rx] wide to each side, [zf] deep to the front and [zb] to the
/// back.
typedef _Trunk = ({
  Node joint,
  double y0,
  double y1,
  double rx,
  double zf,
  double zb,
});

/// The part [k] (0 to 1) of the turn [q], the shorter way round.
Quaternion _part(Quaternion q, double k) {
  final side = q.w < 0 ? -1.0 : 1.0;
  final s = math.sqrt(q.x * q.x + q.y * q.y + q.z * q.z);
  if (s < 1e-6) return Quaternion.identity();
  final half = math.atan2(s, q.w * side) * k, f = math.sin(half) / s * side;
  return Quaternion(q.x * f, q.y * f, q.z * f, math.cos(half));
}

/// How far a part of the figure (its skin and what is over it) reaches
/// from its joint's upright, by height and by the way round, as it was
/// made.
class _Shell {
  _Shell._(this.y0, this.y1, this.r) : far = r.isEmpty ? 0 : r.reduce(math.max);

  /// The part of [root] that goes with [joint]: measured once for a figure
  /// (every clip made for it asks again), and again if its skin or how it
  /// stands is another.
  factory _Shell.of(Node root, Node joint, Map<String, Matrix4> rest) {
    final by = <Object>[];
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, _) {
        if (n.skin case final skin? when n.mesh != null) {
          by
            ..add(skin)
            ..add(skin.bindPositions);
        }
      });
    }
    final at = rest[joint.name]!;
    final known = (_known[root] ??= {})[joint.name];
    if (known != null &&
        known.at == at &&
        known.by.length == by.length &&
        by.indexed.every((e) => identical(e.$2, known.by[e.$1]))) {
      return known.shell;
    }
    final shell = _Shell._measured(root, joint, rest);
    _known[root]![joint.name] = (shell: shell, at: at.clone(), by: by);
    return shell;
  }

  static final _known =
      Expando<Map<String, ({_Shell shell, Matrix4 at, List<Object> by})>>();

  factory _Shell._measured(Node root, Node joint, Map<String, Matrix4> rest) {
    final inv = Matrix4.inverted(rest[joint.name]!);
    final at = <Vector3>[];
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, _) {
        final mesh = n.mesh, skin = n.skin;
        if (mesh == null || skin == null) return;
        final per = skin.jointIndices.length ~/ mesh.vertexCount;
        final bind = skin.bindPositions;
        double own(int v) {
          var w = 0.0;
          for (var k = v * per; k < v * per + per; k++) {
            final j = skin.joints[skin.jointIndices[k]];
            // (a leg's faces bend on helpers between its joints)
            if (j == joint ||
                j.name.startsWith('bend_') &&
                    joint.children.any((c) => j.name.contains(c.name))) {
              w += skin.weights[k];
            }
          }
          return w;
        }

        Vector3 p(int v) => inv.transformed3(
          Vector3(bind[v * 3], bind[v * 3 + 1], bind[v * 3 + 2]),
        );
        final ix = mesh.indices;
        for (var i = 0; i + 2 < ix.length; i += 3) {
          if (own(ix[i]) + own(ix[i + 1]) + own(ix[i + 2]) < 1.45) continue;
          final a = p(ix[i]), b = p(ix[i + 1]), c = p(ix[i + 2]);
          // (all over the face, not its corners alone: a sleeve is one
          // long face from the cuff to the elbow)
          for (var u = 0; u <= _fine; u++) {
            for (var v = 0; v <= _fine - u; v++) {
              at.add(
                (a * (_fine - u - v.toDouble()) +
                        b * u.toDouble() +
                        c * v.toDouble()) /
                    _fine.toDouble(),
              );
            }
          }
        }
      });
    }
    if (at.isEmpty) return _Shell._(0, 0, Float64List(0));
    var y0 = double.infinity, y1 = -double.infinity;
    for (final q in at) {
      y0 = math.min(y0, q.y);
      y1 = math.max(y1, q.y);
    }
    final shell = _Shell._(y0, y1, Float64List(_high * _round));
    for (final q in at) {
      final i = shell._bin(q);
      shell.r[i] = math.max(shell.r[i], math.sqrt(q.x * q.x + q.z * q.z));
    }
    return _Shell._(y0, y1, shell.r);
  }

  static const _high = 12, _round = 24, _fine = 12;
  final double y0, y1;
  final Float64List r;

  /// The furthest it reaches.
  final double far;

  int _bin(Vector3 q) {
    final h = ((q.y - y0) / math.max(y1 - y0, 1e-6) * _high).floor();
    final a = ((math.atan2(q.z, q.x) / (2 * math.pi) + 1) * _round).floor();
    return h.clamp(0, _high - 1) * _round + a % _round;
  }

  /// Whether anything within [r] of [q] can be deeper in it than [least].
  bool near(Vector3 q, double r, double least) =>
      q.y + r >= y0 &&
      q.y - r <= y1 &&
      far + r - math.sqrt(q.x * q.x + q.z * q.z) > least - 1e-4;

  /// How far it reaches at each height, whichever way.
  late final Float64List _reach = Float64List.fromList([
    for (var i = 0; i < r.length; i += _round)
      r.sublist(i, i + _round).reduce(math.max),
  ]);

  /// How deep in it [q] (from the joint) is, straight out from the middle;
  /// -1 where it is not beside it, or no deeper than [least].
  double deep(Vector3 q, [double least = -1]) {
    if (q.y < y0 || q.y > y1 || r.isEmpty) return -1;
    final sq = q.x * q.x + q.z * q.z;
    // (told by how far out it is alone, for most: which way it lies takes
    // the longest to find)
    final h = ((q.y - y0) / math.max(y1 - y0, 1e-6) * _high).floor();
    final most = _reach[h < _high ? h : _high - 1] - least + 1e-9;
    if (most <= 0 || sq > most * most) return -1;
    final d = math.sqrt(sq);
    if (d > far + 0.05) return -1;
    final reach = r[_bin(q)];
    return reach == 0 ? -1 : reach - d;
  }
}

/// A part of the figure in one pose: its shape, its joint's place and the
/// way back from it.
typedef _In = ({_Shell shell, Matrix4 at, Matrix4 inv});

/// Some of a wand's points that are near each other: a ball round them.
typedef _Bunch = ({Vector3 at, double r, List<Vector3> pts});

final _bunched = Expando<List<_Bunch>>();

/// [pts] in bunches, along the wand (found once): a bunch far from what is
/// looked at is passed over whole.
List<_Bunch> _bunches(List<Vector3> pts) => _bunched[pts] ??= () {
  if (pts.isEmpty) return const <_Bunch>[];
  final mid =
      pts.fold(Vector3.zero(), (Vector3 a, p) => a + p) / pts.length.toDouble();
  var end = pts.first;
  for (final p in pts) {
    if (p.distanceTo(mid) > end.distanceTo(mid)) end = p;
  }
  final along = (end - mid).normalized();
  final by = [...pts]..sort((a, b) => a.dot(along).compareTo(b.dot(along)));
  const size = 14;
  return [
    for (var i = 0; i < by.length; i += size)
      () {
        final some = by.sublist(i, math.min(i + size, by.length));
        final at =
            some.fold(Vector3.zero(), (Vector3 a, p) => a + p) /
            some.length.toDouble();
        final r = some.fold(0.0, (d, p) => math.max(d, p.distanceTo(at)));
        return (at: at, r: r + 1e-5, pts: some);
      }(),
  ];
}();

final _outer = Expando<List<Vector3>>();

/// Those of [pts] that stand out furthest all round, bunch by bunch along
/// the wand (found once): a wand's side lies against the body as much as its
/// ends.
List<Vector3> _outermost(List<Vector3> pts) => _outer[pts] ??= () {
  if (pts.length < 60) return pts;
  final some = _bunches(pts);
  final along = (some.last.at - some.first.at).normalized();
  final across = along.cross(
    along.x.abs() < 0.8 ? Vector3(1, 0, 0) : Vector3(0, 1, 0),
  )..normalize();
  final up = along.cross(across);
  final by = [for (final b in some) ...b.pts];
  const slices = 24, ways = 16;
  final lo = by.first.dot(along);
  final span = math.max(1e-6, by.last.dot(along) - lo);
  final far = List.filled(slices * ways, double.negativeInfinity);
  final at = List<Vector3?>.filled(slices * ways, null);
  for (final p in by) {
    final i = ((p.dot(along) - lo) / span * slices).floor().clamp(
      0,
      slices - 1,
    );
    final x = p.dot(across), y = p.dot(up);
    for (var k = 0; k < ways; k++) {
      final a = k * 2 * math.pi / ways;
      final d = x * math.cos(a) + y * math.sin(a);
      if (d <= far[i * ways + k]) continue;
      far[i * ways + k] = d;
      at[i * ways + k] = p;
    }
  }
  return {for (final p in at) ?p}.toList();
}();

/// The fore arm as it is worn (the skin and what is over it), from the
/// wrist up to the elbow.
class _Sleeve {
  _Sleeve.of(Node root, this.arm, Map<String, Matrix4> rest)
    : shell = _Shell.of(root, arm.lower, rest);

  final _Arm arm;
  final _Shell shell;

  /// How deep (metres, at the worst) any of [pts] (from the hand joint, the
  /// hand hanging at rest) is in the fore arm, the hand turned by [turn]
  /// against it.
  /// ([most]: no more is asked than whether it is deeper than that.)
  double holds(
    List<Vector3> pts,
    Quaternion turn, [
    double most = double.infinity,
  ]) {
    // (a hair's breadth kept: it is measured here in steps)
    final off = 0.0015 * arm.l2 / 0.235;
    // (the wrist from the elbow, in the fore arm's own frame at rest)
    final m = arm.rl.conjugated().asRotationMatrix()
      ..multiply(turn.asRotationMatrix());
    final wrist = _rot(arm.rl.conjugated(), arm.d0 * arm.l2);
    var deepest = 0.0;
    final q = Vector3.zero();
    for (final b in _bunches(pts)) {
      q.setFrom(b.at);
      m.transform(q);
      q.add(wrist);
      if (q.y + b.r < wrist.y - 0.002 || !shell.near(q, b.r, deepest - off)) {
        continue;
      }
      for (final p in b.pts) {
        q.setFrom(p);
        m.transform(q);
        q.add(wrist);
        if (q.y < wrist.y - 0.002) continue;
        final deep = shell.deep(q, deepest - off) + off;
        if (deep <= deepest) continue;
        deepest = deep;
        if (deepest > most) return deepest;
      }
    }
    return deepest;
  }

  /// The hand's [turn] against the fore arm, turned the few degrees that
  /// take [pts] out of the arm. None: it takes more.
  Quaternion? nudged(List<Vector3> pts, Quaternion turn) {
    for (final deg in const [0.5, 1.0, 2.0, 3.0, 4.5, 6.0]) {
      var into = double.infinity;
      Quaternion? best;
      for (var way = 0; way < 8; way++) {
        final a = way * math.pi / 4;
        final axis = arm.t0 * math.cos(a) + arm.n0 * math.sin(a);
        final q = (Quaternion.axisAngle(axis, deg * math.pi / 180) * turn)
          ..normalize();
        if (holds(pts, q, 0) > 0) continue;
        final far = _part(q, 1).w;
        if (-far < into) (into, best) = (-far, q);
      }
      if (best != null) return best;
    }
    return null;
  }

  /// The hand's [turn] against the fore arm, as near to it as leaves [pts]
  /// clear of the arm: the wrist straightened, and where that is not
  /// enough (a thick sleeve), leant a little away. [also]: how deep it is
  /// in something else, so turned. (Never clear: the clearest.)
  Quaternion eased(
    List<Vector3> pts,
    Quaternion turn, {
    double Function(Quaternion turn, double most)? also,
  }) {
    if (holds(pts, turn) <= 0) return turn;
    var into = double.infinity;
    var best = turn;
    bool clear(Quaternion q) {
      // (no further than it takes to know it is no better)
      var own =
          holds(pts, q, also == null ? into : into / 20) *
          (also == null ? 1 : 20);
      // (out of the arm first: from the rest the whole arm can be turned)
      if (also != null && own < into) {
        own += math.max(0.0, also(q, into - own));
      }
      if (own < into) (into, best) = (own, q);
      return own <= 0;
    }

    for (var n = 19; n >= 0; n--) {
      if (clear(_part(turn, n / 20))) return best;
    }
    for (var deg = 3; deg <= 39; deg += 3) {
      for (var way = 0; way < 8; way++) {
        final a = way * math.pi / 4;
        final axis = arm.t0 * math.cos(a) + arm.n0 * math.sin(a);
        if (clear(Quaternion.axisAngle(axis, deg * math.pi / 180))) {
          return best;
        }
      }
    }
    return best;
  }
}

/// How long before (and after) the wand would touch the arm sets out to
/// give it room, in seconds.
const _wandLead = 0.3;

/// The [n] of [of] that cost least, from the best on.
List<(double, _VapeHold)> _best(List<(double, _VapeHold)> of, int n) {
  // (by the numbers alone: a sort of the records takes longer than working
  // them out)
  final cost = Float64List.fromList([for (final (c, _) in of) c]);
  final by = Float64List.fromList(cost)..sort();
  final most = by[math.min(n, by.length) - 1];
  final at = [
    for (var i = 0; i < cost.length; i++)
      if (cost[i] <= most) i,
  ]..sort((a, b) => cost[a] < cost[b] ? -1 : (cost[a] > cost[b] ? 1 : a - b));
  return [for (final i in at.take(n)) of[i]];
}

/// How far [p] is from [from] along [way].
double _over(Vector3 p, Vector3 from, Vector3 way) =>
    (p.x - from.x) * way.x + (p.y - from.y) * way.y + (p.z - from.z) * way.z;

/// How far the wrist bends (radians) to give a wand room.
const _wristMost = 75 * math.pi / 180;

/// The ways an arm goes out where the short way does not do: forward, up
/// and back, by the chest.
final _ways = [Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, 0, -1)];

/// The ways round to look: the axes and the corners between them.
final _round = [
  for (final x in const [-1.0, 0.0, 1.0])
    for (final y in const [-1.0, 0.0, 1.0])
      for (final z in const [-1.0, 0.0, 1.0])
        if (x != 0 || y != 0 || z != 0) Vector3(x, y, z).normalized(),
];

/// A key of a move with a wand in the hand ([_vape]): the figure in it as
/// keyed, and what is added to give the wand room.
class _WandKey {
  _WandKey({
    required this.w,
    required this.uw,
    required this.lw,
    required this.above,
    required this.by,
    required this.fore,
    required this.bent,
    required this.shoulder,
    required this.hand,
    required this.free,
    required this.room,
  });

  final Map<String, Matrix4> w;
  final Quaternion uw, lw, above, by, fore, bent;
  final Vector3 shoulder, hand;

  /// On its way to the lips or there: placed after.
  final bool free;

  /// How far the wand is kept off the figure.
  double room;

  /// How far the arm is turned out at the shoulder, by the chest, and the
  /// wrist from how it is keyed (each about its own direction, radians).
  Vector3 out = Vector3.zero(), eased = Vector3.zero();

  /// The way the wrist goes in the keys round it, where there is a choice.
  Vector3? side;

  Quaternion get turn => (by * _about(out) * by.conjugated())..normalize();
  set turn(Quaternion q) => out = inChest(q);
  Vector3 inChest(Quaternion q) => _along(by.conjugated() * q * by);

  Quaternion get bend => (_about(eased) * bent)..normalize();
  set bend(Quaternion q) => eased = _along(q * bent.conjugated());
}

/// A turn as its axis times its angle, and back.
Vector3 _along(Quaternion q) {
  final side = q.w < 0 ? -1.0 : 1.0;
  final v = Vector3(q.x, q.y, q.z) * side;
  final s = v.length;
  return s < 1e-9 ? Vector3.zero() : v * (2 * math.atan2(s, q.w * side) / s);
}

Quaternion _about(Vector3 v) => v.length < 1e-9
    ? Quaternion.identity()
    : Quaternion.axisAngle(v.normalized(), v.length);

/// A way of holding a vape wand to the lips ([_vape]), by the hips (+x the
/// figure's left, +y up, +z ahead): the wand leaning [tilt] from upright,
/// its mouthpiece toward the face, the fist [side] round to the figure's
/// right of straight ahead of the mouth; the fist turned [roll] round the
/// wand; the elbow swung [swing] out to the side from hanging under the
/// line from the shoulder to the wrist (radians).
typedef _VapeHold = ({double tilt, double side, double roll, double swing});

/// The right hand brings a vape wand to the lips as people hold one: the
/// wand standing up out of the top of the fist and leaning to the mouth,
/// only its mouthpiece at the lips; the fist in front of the chin and
/// below the mouth, never over the face; the fore arm rising to it, the
/// wrist nearly straight; the elbow low, in front of the chest and a
/// little out to the side, bent as an arm bends (never folded shut), and
/// no part of the arm in the trunk or the head. The way it is held is
/// chosen once for the figure, the wand in its fist and the move, from
/// the keys of the draw; the keys before and after go from the keyed arm
/// to it and back by the hand's own path (where it is, how it is turned,
/// where the elbow is), the wand kept out of the figure all the way.
/// [weight]: 0 as keyed, 1 at the lips, by the key's time. [leg]: the leg on
/// the wand's side is in its way as the trunk is. [keepArm]: [clearWand]'s.
/// False: every key is as it was.
bool _vape(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  double Function(double t) weight, {
  bool leg = false,
  bool keepArm = false,
}) {
  final head = joints['head'], hips = joints['hips'];
  final chest = joints['chest'] ?? joints['spine'];
  final spine = joints['spine'], neck = joints['neck'];
  final arm = _Arm.of('R', joints, clip);
  if (head == null || arm == null || hips == null || chest == null) {
    return false;
  }
  toRest();
  final rest = _worlds(root);
  arm.measure(rest);
  final size = arm.l2 / 0.235;
  final lips = mouthInHead(root, joints, toRest)!;
  const deg = 180 / math.pi;

  // The wand in the fist (the hand hanging at rest): its mouthpiece's end
  // from the hand joint, the way it points, and its points. (None there:
  // a pen's length along the cup hand's C, as a wand lies in it.)
  final inHand = _heldWand(arm.hand);
  final hang = arm.rh.asRotationMatrix();
  final seat = Vector3(0, 0, 1);
  final fistAt = fistGripOf(root, arm.hand, rest);
  final grip =
      fistAt?.grip ?? Vector3(0.025 * size, -0.088 * size, 0.003 * size);
  final handW = fistAt?.handW ?? 0.11 * size;
  // (it runs straight along the cup hand's C, lying in it: cupRest)
  final (cupX, cupY) = cupRest([
    for (var a = 0.0; a < 6.28; a += math.pi / 8)
      (_slimPen * math.cos(a), _slimPen * math.sin(a)),
  ]);
  final inCup = Vector3(cupX, cupY, 0) * (handW / 0.105);
  final tip = inHand == null
      ? grip + inCup + seat * (_lipsToWand * size)
      : hang.transformed(inHand.tip);
  final axis = inHand == null ? seat : hang.transformed(inHand.axis);
  final wandAll = inHand == null
      ? const <Vector3>[]
      : [for (final p in inHand.all) hang.transformed(p)];
  final wandEnds = inHand == null
      ? const <Vector3>[]
      : [for (final p in inHand.ends) hang.transformed(p)];

  // The figure: its head (top to chin, and its skin in its own frame),
  // its height by Juno's, and its trunk part by part.
  var headH = 0.25 * size, fig = size;
  final headSkin = _skinOf(root, head, only: 'head');
  if (headSkin.length > 3) {
    var lo = double.infinity, hi = -double.infinity;
    for (final p in headSkin) {
      lo = math.min(lo, p.y);
      hi = math.max(hi, p.y);
    }
    headH = hi - lo;
    fig = hi / 1.56;
  }
  final toHead = Matrix4.inverted(rest[head.name]!);
  final face = [
    for (
      var i = 0;
      i < headSkin.length;
      i += math.max(1, headSkin.length ~/ 90)
    )
      toHead.transformed3(headSkin[i].clone()),
  ];
  final thick = arm.thick(root, rest);
  final armpit = rest[arm.upper.name]!.getTranslation().y - arm.l1 * 0.3;
  final elbowX = rest[arm.lower.name]!.getTranslation().x.abs();
  final trunk = <_Trunk>[];
  for (final j in [hips, spine, chest]) {
    if (j == null) continue;
    final skin = _skinOf(root, j, least: 0.5);
    if (skin.length < 8) continue;
    final inv = Matrix4.inverted(rest[j.name]!);
    var y0 = double.infinity, y1 = -double.infinity;
    var rx = 0.0, zf = 0.0, zb = 0.0;
    for (final p in skin) {
      final q = inv.transformed3(p.clone());
      y0 = math.min(y0, q.y);
      zf = math.max(zf, q.z);
      zb = math.max(zb, -q.z);
      // (as wide as it is under the arms: the shoulders are the arm's own)
      y1 = math.max(y1, q.y);
      if (p.y < armpit) rx = math.max(rx, q.x.abs());
    }
    if (rx == 0) rx = trunk.isEmpty ? elbowX - thick : trunk.last.rx;
    // (an arm hanging at rest is beside the trunk, not in it)
    rx = math.min(rx, elbowX - thick);
    trunk.add((joint: j, y0: y0, y1: y1, rx: rx, zf: zf, zb: zb));
  }
  if (trunk.isEmpty) {
    trunk.add((
      joint: chest,
      y0: -0.3 * fig,
      y1: 0.12 * fig,
      rx: 0.13 * fig,
      zf: 0.1 * fig,
      zb: 0.1 * fig,
    ));
  }

  // The fore arm and its sleeve round the bone, from the wrist up.
  final sleeve = _Sleeve.of(root, arm, rest);

  // How deep (metres) a ball [r] round at [p] is in the trunk in pose [w],
  // and the way out of it there.
  final trunkInv = <Map<String, Matrix4>, List<Matrix4>>{};
  (double, Vector3?) inTrunk(Map<String, Matrix4> w, Vector3 p, double r) {
    final inv = trunkInv[w] ??= [
      for (final t in trunk) Matrix4.inverted(w[t.joint.name]!),
    ];
    var deepest = -1.0;
    Vector3? out;
    for (final (i, t) in trunk.indexed) {
      final q = inv[i].transformed3(p.clone());
      if (q.y < t.y0 - r || q.y > t.y1 + r) continue;
      final rz = (q.z > 0 ? t.zf : t.zb) + r;
      final x = q.x / (t.rx + r), z = q.z / rz;
      final deep = (1 - math.sqrt(x * x + z * z)) * rz;
      if (deep <= deepest) continue;
      deepest = deep;
      out = _rot(_turn(w[t.joint.name]!), Vector3(x, 0, z).normalized());
    }
    return (deepest, out);
  }

  // The same for what is in the hand, by the trunk's own outline (its
  // clothes and all), and nothing kept off it.
  List<(Node, _Shell)> shellsOf(List<Node?> of) => [
    for (final j in of)
      if (j != null) (j, _Shell.of(root, j, rest)),
  ];
  final shells = shellsOf([
    hips,
    spine,
    chest,
    if (leg) ...[joints['upperLegR'], joints['lowerLegR']],
  ]);
  // (at the lips a long wand's body is down by the thighs)
  final thighs = wandAll.isEmpty
      ? const <(Node, _Shell)>[]
      : shellsOf([joints['upperLegL'], joints['upperLegR']]);
  // (looked up for every point of a wand in every key: no vectors made for
  // a point that is not the deepest)
  final frames = <List<(Node, _Shell)>, Map<Map<String, Matrix4>, List<_In>>>{};
  List<_In> framesOf(Map<String, Matrix4> w, List<(Node, _Shell)> of) =>
      (frames[of] ??= Map.identity())[w] ??= [
        for (final (j, shell) in of)
          (shell: shell, at: w[j.name]!, inv: Matrix4.inverted(w[j.name]!)),
      ];
  final q = Vector3.zero(), c = Vector3.zero(), q0 = Vector3.zero();
  // How deep point [p] is in the one of [of] it is deepest in (-1: beside
  // none of them), that one in [hit] and where it is there in [hitX] and
  // [hitZ].
  _In? hit;
  var hitX = 0.0, hitZ = 0.0;
  // (none, if it is no deeper than [least])
  double shellAt(List<_In> of, Vector3 p, double least) {
    var deepest = math.max(-1.0, least);
    hit = null;
    for (final f in of) {
      q.setFrom(p);
      f.inv.transform3(q);
      final deep = f.shell.deep(q, deepest);
      if (deep <= deepest) continue;
      deepest = deep;
      hit = f;
      hitX = q.x;
      hitZ = q.z;
    }
    return deepest;
  }

  Vector3 wayOut(_In f, double x, double z) =>
      _rot(_turn(f.at), Vector3(x, 0, z).normalized());

  // (a ball round the wand)
  final wandMid = wandAll.isEmpty
      ? Vector3.zero()
      : wandAll.fold(Vector3.zero(), (Vector3 a, p) => a + p) /
            wandAll.length.toDouble();
  final wandFar =
      wandAll.fold(0.0, (d, p) => math.max(d, p.distanceTo(wandMid))) + 1e-4;
  // (the point that was too deep last: looked at first)
  Vector3? bad;

  // (the head as a ball; its skin is a little shorter than the head is
  // made, and where the wrist alone gives room the wand goes by it close)
  final headR = headH * 0.4 + (keepArm ? 0.012 * fig : 0);

  // The deepest any of [pts] (of the wand) is in the figure in pose [w], the
  // hand at [m] (more than [least]), and the way out of it; [withHead]: the
  // head too. [most]: no more is asked than whether it is deeper than that.
  (double, Vector3?) deepestIn(
    Map<String, Matrix4> w,
    Matrix4 m,
    List<Vector3> pts,
    double least, {
    bool withHead = false,
    double most = double.infinity,
  }) {
    final mid = m.transformed3(wandMid.clone());
    final of = [
      for (final f in framesOf(w, shells))
        if (f.shell.near(f.inv.transformed3(mid.clone()), wandFar, least)) f,
    ];
    final headC = withHead
        ? w[head.name]!.transformed3(Vector3(0, headH * 0.45, 0))
        : null;
    if (of.isEmpty &&
        (headC == null || mid.distanceTo(headC) - wandFar > headR - least)) {
      return (least, null);
    }
    final p = Vector3.zero();
    var deepest = least, x = 0.0, z = 0.0;
    _In? at;
    Vector3? out;
    void look(Vector3 from, List<_In> of) {
      p.setFrom(from);
      m.transform3(p);
      final deep = shellAt(of, p, deepest);
      if (headC != null) {
        c
          ..setFrom(p)
          ..sub(headC);
        final far = c.length, e = headR - far;
        if (e > deep && far > 1e-4) {
          if (e > deepest) {
            deepest = e;
            at = null;
            out = c.normalized();
          }
          return;
        }
      }
      if (hit == null || deep <= deepest) return;
      deepest = deep;
      (at, x, z) = (hit, hitX, hitZ);
    }

    if (most < double.infinity && bad != null) {
      look(bad!, of);
      if (deepest > most) return (deepest, null);
    }
    final near = <_In>[];
    for (final b in _bunches(pts)) {
      p.setFrom(b.at);
      m.transform3(p);
      near.clear();
      for (final f in of) {
        q.setFrom(p);
        f.inv.transform3(q);
        if (f.shell.near(q, b.r, deepest)) near.add(f);
      }
      if (near.isEmpty &&
          (headC == null || p.distanceTo(headC) - b.r > headR - deepest)) {
        continue;
      }
      for (final v in b.pts) {
        look(v, near);
        if (deepest > most) {
          bad = v;
          return (deepest, null);
        }
      }
    }
    return (deepest, at == null ? out : wayOut(at!, x, z));
  }

  // The wand in the figure in pose [w], the hand joint at [hand] (its
  // world matrix less the rest turn: a point p of the wand is at
  // hand * p): how deep at the worst (metres; the gear checker's rules,
  // test/gear_envelope_test.dart: no point past the lips near them, in
  // the head's ball or in the torso), the way out there, and how far its
  // points stand above the mouth on the average.
  (double, Vector3?, double) wandIn(
    Map<String, Matrix4> w,
    Matrix4 hand,
    List<Vector3> pts, {
    double lipRoom = 0,
  }) {
    final hw = w[head.name]!;
    final lipsAt = hw.transformed3(lips.clone());
    final faceWay = (hw.transformed3(Vector3(0, 0, 1)) - hw.getTranslation())
        .normalized();
    final headC = hw.transformed3(Vector3(0, headH * 0.45, 0));
    final ta = w[(spine ?? chest).name]!.getTranslation();
    final tab = w[(neck ?? head).name]!.getTranslation() - ta;
    final up = tab.normalized();
    final cq = w[chest.name]!.getRotation();
    final side = cq.transformed(Vector3(1, 0, 0));
    final front = cq.transformed(Vector3(0, 0, 1));
    final at = hand.getTranslation();
    var deepest = -1.0, above = 0.0;
    Vector3? out;
    final trunkAt = framesOf(w, shells), thighsAt = framesOf(w, thighs);
    _In? within;
    var inX = 0.0, inZ = 0.0;
    final q = Vector3.zero(), mid = Vector3.zero();
    // (what is further off than this does not count)
    const off = 0.02;
    final near = <_In>[];
    final x16 = 0.16 * fig, x05 = 0.05 * fig;
    for (final b in _bunches(pts)) {
      // What of the figure this bunch is near.
      mid.setFrom(b.at);
      hand.transform3(mid);
      final least = math.max(deepest, -off);
      near.clear();
      for (final of in [trunkAt, thighsAt]) {
        for (final f in of) {
          q.setFrom(mid);
          f.inv.transform3(q);
          if (f.shell.near(q, b.r, least)) near.add(f);
        }
      }
      final high = _over(mid, lipsAt, up) + b.r + 0.01 * size > 0;
      final atLips = mid.distanceTo(lipsAt) - b.r < x05;
      final atHead = headH * 0.4 - mid.distanceTo(headC) + b.r > least;
      final a = _over(mid, ta, up);
      final from2 = mid.distanceToSquared(ta) - a * a, wide = x16 + b.r;
      final atTrunk = from2 < wide * wide && a > -b.r && a < tab.length + b.r;
      if (near.isEmpty && !high && !atLips && !atHead && !atTrunk) continue;
      for (final p in b.pts) {
        q.setFrom(p);
        hand.transform3(q);
        if (high) above += math.max(0.0, _over(q, lipsAt, up) + 0.01 * size);
        // (the trunk as it is, right up to the hand: a big wand's body is
        // beside the fist)
        if (near.isNotEmpty) {
          final (x, y, z) = (q.x, q.y, q.z);
          final t = shellAt(near, q0..setFrom(q), deepest);
          if (hit != null && t > deepest) {
            deepest = t;
            (within, inX, inZ) = (hit, hitX, hitZ);
          }
          q.setValues(x, y, z);
        }
        if (!atLips && !atHead && !atTrunk) continue;
        if (q.distanceToSquared(at) < x16 * x16) continue;
        if (atLips && q.distanceToSquared(lipsAt) < x05 * x05) {
          // (at the lips the mouthpiece touches them: no room asked there)
          final e = -_over(q, lipsAt, faceWay) - lipRoom;
          if (e > deepest) (deepest, out, within) = (e, faceWay, null);
        } else if (atHead) {
          final e = headH * 0.4 - q.distanceTo(headC);
          if (e > deepest) {
            (deepest, out, within) = (e, (q - headC).normalized(), null);
          }
        }
        if (!atTrunk) continue;
        final u = _over(q, ta, tab) / tab.length2;
        if (u < 0 || u > 1) continue;
        final r = q - (ta + tab * u);
        final x = r.dot(side) / (0.12 * fig), z = r.dot(front) / (0.085 * fig);
        final e = (1 - math.sqrt(x * x + z * z)) * 0.085 * fig;
        if (e > deepest) {
          deepest = e;
          within = null;
          out = (side * x + front * z).normalized();
        }
      }
    }
    if (within != null) out = wayOut(within, inX, inZ);
    return (deepest, out, pts.isEmpty ? 0.0 : above / pts.length);
  }

  Matrix4 handAt(Vector3 at, Quaternion turn) =>
      Matrix4.compose(at, turn, Vector3.all(1));

  // The hand's place and turn in a hold, the way the wand points and how far
  // it is pushed out: the same however the elbow is swung, so kept while
  // one draw is worked out.
  final held =
      Map<
        Map<String, Matrix4>,
        Map<
          (double, double, double),
          ({Vector3 hand, Quaternion turn, Vector3 way, double push})
        >
      >.identity();

  // One hold in pose [w]: the hand's place and turn, and where the elbow
  // is sent.
  ({Vector3 hand, Quaternion turn, Vector3 pole, Vector3 way, double push}) aim(
    Map<String, Matrix4> w,
    _VapeHold h,
  ) {
    final by = _turn(w[hips.name]!);
    final (
      :hand,
      :turn,
      :way,
      :push,
    ) = (held[w] ??= {})[(h.tilt, h.side, h.roll)] ??= () {
      final st = math.sin(h.tilt);
      // (from the fist up to the mouthpiece: up and back to the face)
      final way = _rot(
        by,
        Vector3(
          st * math.sin(h.side),
          math.cos(h.tilt),
          -st * math.cos(h.side),
        ),
      );
      final turn = Quaternion.axisAngle(way, h.roll) * _arc(axis, way);
      final hw = w[head.name]!;
      final lipsW = hw.transformed3(lips.clone());
      var hand = lipsW - _rot(turn, tip.clone());
      var push = 0.0;
      if (wandEnds.isNotEmpty) {
        // (a fat mouthpiece coming in at a slant: its middle at the lips,
        // its rim on the far side would be in the face, so it comes out
        // until no part of its end is behind the lips)
        final out = (hw.transformed3(Vector3(0, 0, 1)) - hw.getTranslation())
            .normalized();
        final m = turn.asRotationMatrix();
        var deepest = 0.0;
        for (final p in wandEnds) {
          final q = hand + m.transformed(p.clone());
          if ((q - lipsW).length > 0.05 * fig) continue;
          deepest = math.max(deepest, -(q - lipsW).dot(out));
        }
        // (lips are soft: the rim may sit a little way between them)
        push = math.max(0.0, deepest - 0.001 * fig);
        hand += out * push;
      }
      return (hand: hand, turn: turn, way: way, push: push);
    }();
    // (the elbow: hanging under the line from the shoulder to the wrist,
    // swung out to the figure's right about it)
    final shoulder = w[arm.upper.name]!.getTranslation();
    final along = (hand - shoulder).normalized();
    var down = _rot(by, Vector3(0, -1, 0));
    down = down - along * down.dot(along);
    if (down.length2 < 1e-6) down = _rot(by, Vector3(0, 0, -1));
    down.normalize();
    final pole = _rot(Quaternion.axisAngle(along, -h.swing), down);
    return (hand: hand, turn: turn, pole: pole, way: way, push: push);
  }

  final outside = _outermost(wandAll);

  // How badly a hold reads in pose [w] (0: as wanted; what must hold
  // costs a lot, what looks better a little). [full]: with the wand's
  // points and the face's looked at too. [most]: no more is asked than
  // whether it is worse than that.
  double cost(
    Map<String, Matrix4> w,
    _VapeHold h, {
    bool full = true,
    double most = double.infinity,
  }) {
    final a = aim(w, h);
    final s = w[arm.upper.name]!.getTranslation(), hd = a.hand;
    // (a fat mouthpiece goes in square: its middle stays at the lips)
    var c = 3000 * a.push / size;
    // Reached without stretching.
    final far = (hd - s).length / (arm.l1 + arm.l2);
    if (far > 0.93) c += 3000 * (far - 0.93);
    if (c > most) return c;
    final got = arm.solve(w, a.hand, a.pole, a.turn, alongFore: true);
    final by = _turn(w[hips.name]!);
    final up = _rot(by, Vector3(0, 1, 0));
    final right = _rot(by, Vector3(-1, 0, 0));
    final ahead = _rot(by, Vector3(0, 0, 1));
    final e = arm.elbowAt;
    // The elbow bent as an arm is, hand to mouth: 60 to 125 degrees (180:
    // straight), best near 85.
    final elbow =
        math.acos(
          (s - e).normalized().dot((hd - e).normalized()).clamp(-1, 1),
        ) *
        deg;
    if (elbow < 60) c += 0.6 * (60 - elbow);
    if (elbow < 42) c += 10 * (42 - elbow);
    if (elbow > 125) c += 3 * (elbow - 125);
    if (c > most) return c;
    // The wrist nearly straight: bent toward the palm or the back, and
    // side to side, and the fore arm turned along its length.
    final (flexR, devR) = arm.bent(got.$3);
    final flex = flexR * deg, dev = devR * deg, twist = arm.twistAt * deg;
    c += 0.3 * (flex + dev) + 0.05 * twist;
    if (flex > 22) c += 2 * (flex - 22);
    if (flex > 55) c += 10 * (flex - 55);
    if (dev > 14) c += 3 * (dev - 14);
    if (dev > 25) c += 10 * (dev - 25);
    if (twist > 45) c += 0.5 * (twist - 45);
    if (twist > 70) c += 10 * (twist - 70);
    // The elbow low: the upper arm no more than 60 degrees up from
    // hanging, not behind the body, not across the chest.
    final ua = (e - s).normalized();
    final raised = math.acos((-ua.dot(up)).clamp(-1, 1)) * deg;
    c += 0.1 * raised;
    if (raised > 55) c += 0.6 * (raised - 55);
    if (raised > 88) c += 10 * (raised - 88);
    if (ua.dot(ahead) < -0.15) c += 600 * (-0.15 - ua.dot(ahead));
    if (ua.dot(right) < -0.2) c += 600 * (-0.2 - ua.dot(right));
    // The fore arm rising to the chin.
    final rise = math.asin(arm.foreWay.dot(up).clamp(-1, 1)) * deg;
    if (rise < 0) c += 2 * -rise;
    // The wand leaning to the mouth: 25 to 60 degrees from upright, best
    // about 40, and into the mouth from in front (within 40 degrees,
    // seen from above).
    final tilt = h.tilt * deg;
    c += 0.05 * (tilt - 40).abs();
    if (tilt > 65) c += 0.5 * (tilt - 65);
    final hw = w[head.name]!;
    final faceWay = (hw.transformed3(Vector3(0, 0, 1)) - hw.getTranslation())
        .normalized();
    var flat = a.way - up * a.way.dot(up);
    var faceFlat = faceWay - up * faceWay.dot(up);
    if (flat.length2 > 1e-6 && faceFlat.length2 > 1e-6) {
      flat = flat.normalized();
      faceFlat = faceFlat.normalized();
      final into = math.acos((-flat.dot(faceFlat)).clamp(-1, 1)) * deg;
      c += 0.05 * into;
      if (into > 60) c += 0.3 * (into - 60);
    }
    // The fist below the mouth, in front of the chin.
    final lipsW = hw.transformed3(lips.clone());
    final headUp = (hw.transformed3(Vector3(0, 1, 0)) - hw.getTranslation())
        .normalized();
    final fist = hd + _rot(a.turn, grip.clone());
    final over = (fist - lipsW).dot(headUp) + 0.5 * handW;
    if (over > 0) c += 1500 * over / size;
    // (and no part of the fore arm up beside or across the face)
    for (final p in [hd, e + (hd - e) * 0.6]) {
      final up = (p - lipsW).dot(headUp);
      if (up > 0) c += 1500 * up / size;
    }
    if (c > most) return c;
    // The arm out of the trunk and the head: the upper arm from half way
    // down, the elbow, the fore arm, the fist.
    var into = -1.0;
    for (final (p, r) in [
      (s + (e - s) * 0.55, thick),
      (s + (e - s) * 0.8, thick),
      (e, thick),
      (e + (hd - e) * 0.3, thick),
      (e + (hd - e) * 0.6, thick * 0.9),
      (hd, thick * 0.8),
      (fist, handW * 0.45),
    ]) {
      into = math.max(into, inTrunk(w, p, r).$1);
    }
    final headC = hw.transformed3(Vector3(0, headH * 0.45, 0));
    for (final p in [e, e + (hd - e) * 0.5, hd]) {
      into = math.max(into, headH * 0.42 + thick - (p - headC).length);
    }
    if (into > -0.008 * size) c += 10000 * (into + 0.008 * size) / size;
    if (!full || c > most) return c;
    // The fist off the face.
    final inHead = Matrix4.inverted(hw).transformed3(fist);
    for (final q in face) {
      final f = 0.5 * handW + 0.012 * size - (q - inHead).length;
      if (f > 0) c += 1500 * f / size;
    }
    if (c > most) return c;
    // The wand out of the figure (the gear checker's rules, a little
    // room kept), and not standing up over the face (told by the points of
    // it that stand out furthest: the way taken is looked at with them all).
    if (wandAll.isNotEmpty) {
      final (deepest, _, above) = wandIn(
        w,
        handAt(hd, a.turn),
        outside,
        lipRoom: 0.009 * fig,
      );
      final d = deepest + 0.006 * fig;
      if (d > 0) c += 10000 * d / fig;
      c += 600 * above / size;
      // (nor through the arm that holds it: a big one stands up beside the
      // wrist, so the wrist cannot bend that way)
      final own = sleeve.holds(outside, got.$2.conjugated() * a.turn);
      if (own > 0) c += 10000 * own / size;
    }
    return c;
  }

  // The keys the move has the arm in: where a wand as big as this one goes
  // into the fore arm, the wrist is straightened, and where it goes into
  // the trunk or the head, the arm is turned out at the shoulder. It is one
  // movement, not a key at a time: the arm goes out in good time and comes
  // back as it went, and keys with room to spare are held as keyed.
  var cleared = false;
  if (wandAll.isNotEmpty) {
    // (a draw has the wand by the face: it is brought there past the head
    // below)
    final draws = [for (final t in arm.cu.times) weight(t)].any((u) => u > 0);
    // (the last key of a loop is its first)
    final loops =
        clip.loop && count > 1 && weight(arm.cu.times[count - 1]) <= 0;
    final last = loops ? count - 1 : count;
    final keys = [
      for (var i = 0; i < last; i++)
        () {
          clip.apply(arm.cu.times[i]);
          final w = _worlds(root);
          final lw = _turn(w[arm.lower.name]!);
          final fore = lw * arm.rl.conjugated();
          return _WandKey(
            w: w,
            uw: _turn(w[arm.upper.name]!),
            lw: lw,
            above: _turn(w[arm.upper.name]!) * arm.upper.rotation.conjugated(),
            by: _turn(w[chest.name]!),
            fore: fore,
            bent:
                fore.conjugated() *
                (_turn(w[arm.hand.name]!) * arm.rh.conjugated()),
            shoulder: w[arm.upper.name]!.getTranslation(),
            hand: w[arm.hand.name]!.getTranslation(),
            free: weight(arm.cu.times[i]) > 0,
            room: 0.004 * fig,
          );
        }(),
    ];

    // (found by the points that stand out furthest, then looked at with
    // every one)
    final outer = _outermost(wandAll);
    var looked = keepArm ? wandAll : outer;

    // How deep the wand is with the arm turned [turn] further and the wrist
    // bent [bend], and the way out.
    (double, Vector3?) deepAt(
      _WandKey k,
      Quaternion turn,
      Quaternion bend, [
      double most = double.infinity,
    ]) {
      final at = k.shoulder + _rot(turn, k.hand - k.shoulder);
      final m = handAt(at, turn * k.fore * bend);
      return deepestIn(k.w, m, looked, -k.room, withHead: !draws, most: most);
    }

    // The arm turned from [from] on until the wand is out, the short way or
    // about one axis ([way]), and how deep it is still.
    (double, Quaternion) turnedOut(_WandKey k, Quaternion from, Vector3? way) {
      final hung = k.hand - k.shoulder;
      // (never across the body: out to the side the hand is on)
      final aside = k.hand - k.w[chest.name]!.getTranslation()
        ..y = 0;
      if (aside.length < 1e-3) aside.x = -1;
      aside.normalize();
      var now = from, turned = from;
      var into = double.infinity;
      for (var n = 0; n < 24; n++) {
        var (deepest, out) = deepAt(k, now, k.bend);
        if (deepest < into - 1e-4) (into, turned) = (deepest, now);
        if (out == null || deepest + k.room < 2e-4) break;
        if (way != null) {
          out = way;
        } else if (out.dot(aside) < 0) {
          out = aside;
        }
        final arc = _rot(now, hung.clone()).cross(out);
        if (arc.length < 0.1 * hung.length) break;
        now =
            (Quaternion.axisAngle(
                    arc.normalized(),
                    math.min(0.3, (deepest + k.room) / arc.length),
                  ) *
                  now)
              ..normalize();
      }
      return (into, turned);
    }

    // The key's wand taken out of the arm and the figure by the wrist, the
    // arm as it is: the least turning that does it, the wrist no further
    // bent than it goes (or than it is keyed). False: none does.
    var before = Vector3.zero();
    bool roomAt(_WandKey k, Quaternion q) =>
        sleeve.holds(wandAll, q, 0) <= 0 &&
        deepAt(k, k.turn, q, -0.5 * k.room).$1 <= -0.5 * k.room;
    double swing(Quaternion q) => _rot(q, arm.d0.clone()).dot(arm.d0);
    double furthest(_WandKey k) =>
        math.min(math.cos(_wristMost), swing(k.bent) - 1e-6);
    bool wristOnly(_WandKey k) {
      bool clear(Quaternion q) => roomAt(k, q);
      if (clear(k.bend)) return true;
      final most = furthest(k);
      // (the way the key before went, as much of it as it takes)
      if (k.eased.length < 1e-4 && before.length > 1e-4) {
        for (final part in const [0.25, 0.5, 0.75, 1.0, 1.2]) {
          final q = (_about(before * part) * k.bent)..normalize();
          if (swing(q) < most || !clear(q)) continue;
          k.bend = q;
          before = k.eased;
          return true;
        }
      }
      for (final deg in const [
        1.0,
        2,
        3,
        5,
        7,
        10,
        14,
        19,
        25,
        32,
        40,
        50,
        60,
      ]) {
        var least = double.infinity;
        Quaternion? best;
        for (final axis in _round) {
          final q = (Quaternion.axisAngle(axis, deg * math.pi / 180) * k.bend)
            ..normalize();
          if (swing(q) < most) continue;
          // (of those that do, the nearest to the way the keys round it go,
          // or to how it is keyed)
          final way = _along(q * k.bent.conjugated());
          final far = k.side == null ? way.length : way.distanceTo(k.side!);
          if (far < least && clear(q)) (least, best) = (far, q);
        }
        if (best == null) continue;
        k.bend = best;
        before = k.eased;
        return true;
      }
      return false;
    }

    // Every way the wrist can give key [k]'s wand room, about each axis the
    // least that does it.
    List<Vector3> wristWays(_WandKey k) {
      final most = furthest(k);
      final ways = [k.eased];
      for (final axis in _round) {
        for (final deg in const [4.0, 9, 15, 22, 30, 39, 50, 62]) {
          final way = axis * (deg * math.pi / 180);
          final q = (_about(way) * k.bent)..normalize();
          if (swing(q) < most || !roomAt(k, q)) continue;
          ways.add(way);
          break;
        }
      }
      return ways;
    }

    // The key's wand taken out of the arm and the figure, from where the
    // arm and the wrist are.
    void clearOf(_WandKey k) {
      if (keepArm && wristOnly(k)) return;
      // (by the points that stand out furthest, then by every one)
      for (final pts in [outer, wandAll]) {
        if (sleeve.holds(pts, k.bend, 0) <= 0) continue;
        final turn = k.turn;
        k.bend =
            sleeve.nudged(pts, k.bend) ??
            sleeve.eased(
              pts,
              k.bend,
              also: (q, most) => deepAt(k, turn, q, most).$1,
            );
      }
      final from = k.turn, near = -k.room + 2e-4;
      if (deepAt(k, from, k.bend, near).$1 < near) return;
      var (into, turned) = turnedOut(k, from, null);
      if (into > 0 || (k.inChest(turned) - k.out).length > 0.12) {
        // (caught between two parts of the figure, or sent far: the least
        // turning that does it, whichever way)
        for (final deg in const [1.0, 2.0, 3.0, 5.0, 7.0, 10.0, 14.0, 19.0]) {
          var least = double.infinity;
          Quaternion? best;
          for (final axis in _round) {
            final q = (Quaternion.axisAngle(axis, deg * math.pi / 180) * k.turn)
              ..normalize();
            final (d, _) = deepAt(k, q, k.bend, math.min(least, -0.5 * k.room));
            if (d < least && d <= -0.5 * k.room) (least, best) = (d, q);
          }
          if (best == null) continue;
          if (into > 0 ||
              deg * math.pi / 180 < (k.inChest(turned) - k.out).length) {
            (into, turned) = (least, best);
          }
          break;
        }
      }
      if (into > 0) {
        // (out of it the short way; an arm that is out that way already
        // goes forward, up or back)
        for (final way in _ways) {
          final (d, t) = turnedOut(k, k.turn, _rot(k.by, way.clone()));
          if (d < into) (into, turned) = (d, t);
          if (into <= 0) break;
        }
      }
      k.turn = turned;
    }

    var every = false;
    void clear(_WandKey k) {
      if (k.free) return;
      if (every) {
        // (clear already, mostly; and if not, mostly by the outermost)
        final near = -0.5 * k.room;
        bool isClear() =>
            sleeve.holds(wandAll, k.bend, 0) <= 0 &&
            deepAt(k, k.turn, k.bend, near).$1 <= near;
        looked = wandAll;
        if (isClear()) return;
        looked = keepArm ? wandAll : outer;
        clearOf(k);
        looked = wandAll;
        if (isClear()) return;
      }
      clearOf(k);
    }

    // (looked at 20 times a second: the arm goes evenly from one of those to
    // the next, and the keys between are looked at after)
    final times = arm.cu.times;
    final step = last < 2
        ? 1
        : math.max(
            1,
            (0.05 * (last - 1) / (times[last - 1] - times[0])).round(),
          );
    final at = [
      for (var i = 0; i < last; i++)
        if (i % step == 0 ||
            i == last - 1 ||
            keys[i].free != keys[i - 1].free ||
            keys[i].free != keys[i + 1].free)
          i,
    ];
    final knots = [for (final i in at) keys[i]];
    for (final k in knots) {
      clear(k);
    }
    bool moved(_WandKey k) => k.out.length > 1e-4 || k.eased.length > 1e-4;
    if (knots.any(moved)) {
      final n0 = knots.length;
      final span = clip.duration;
      double apart(int a, int b) {
        final d = (times[at[a]] - times[at[b]]).abs();
        return loops ? math.min(d, span - d) : d;
      }

      // The keys within [reach] seconds of key [i], by how near they are
      // (1: there, 0: that far off).
      Iterable<(int, double)> around(int i, double reach) sync* {
        for (final step in const [1, -1]) {
          for (var n = step == 1 ? 0 : 1; n < n0; n++) {
            var j = i + step * n;
            if (j < 0 || j >= n0) {
              if (!loops) break;
              j %= n0;
            }
            final d = apart(i, j);
            if (d >= reach || (loops && 2 * n > n0)) break;
            final x = 1 - d / reach;
            yield (j, x * x * (3 - 2 * x));
          }
        }
      }

      final nears = <double, List<List<(int, double)>>>{};
      List<(int, double)> near(int i, double reach) => (nears[reach] ??= [
        for (var i = 0; i < n0; i++) around(i, reach).toList(),
      ])[i];

      // The same way out for keys next to each other, where there is more
      // than one: the least turning in all.
      final ways = [
        for (final k in knots)
          if (k.free || k.out.length <= 1e-4)
            [k.out]
          else
            [
              k.out,
              for (final way in _ways)
                if (turnedOut(k, Quaternion.identity(), _rot(k.by, way.clone()))
                    case (final d, final t) when d <= 0)
                  k.inChest(t),
            ],
      ];
      final costs = <List<double>>[], from = <List<int>>[];
      for (var i = 0; i < n0; i++) {
        final c = <double>[], f = <int>[];
        for (final v in ways[i]) {
          var least = i == 0 ? 0.0 : double.infinity;
          var at = 0;
          if (i > 0) {
            for (final (n, u) in ways[i - 1].indexed) {
              final x = costs[i - 1][n] + 6 * (v - u).length;
              if (x < least) (least, at) = (x, n);
            }
          }
          c.add(least + v.length);
          f.add(at);
        }
        costs.add(c);
        from.add(f);
      }
      var n = 0;
      for (var m = 1; m < costs.last.length; m++) {
        if (costs.last[m] < costs.last[n]) n = m;
      }
      for (var i = n0 - 1; i >= 0; i--) {
        knots[i].out = ways[i][n];
        n = from[i][n];
      }

      // (as far as the furthest key near it, fading with the time between)
      List<Vector3> spread(List<Vector3> of, double reach) => [
        for (var i = 0; i < n0; i++)
          () {
            var far = 0.0;
            final way = Vector3.zero();
            for (final (j, x) in near(i, reach)) {
              final l = of[j].length * x;
              far = math.max(far, l);
              way.add(of[j] * (x * l));
            }
            return way.length < 1e-9 ? way : way.normalized() * far;
          }(),
      ];
      List<Vector3> eased(List<Vector3> of, double reach) => [
        for (var i = 0; i < n0; i++)
          () {
            var all = 0.0;
            final sum = Vector3.zero();
            for (final (j, x) in near(i, reach)) {
              all += x;
              sum.add(of[j] * x);
            }
            return sum / all;
          }(),
      ];
      void set(List<Vector3> Function(List<Vector3>) f) {
        final out = f([for (final k in knots) k.out]);
        final bend = f([for (final k in knots) k.eased]);
        for (var i = 0; i < n0; i++) {
          knots[i]
            ..out = out[i]
            ..eased = bend[i];
        }
      }

      void oneSide() {
        // (and the wrist: where it goes one way in a key and another in the
        // next, the same way for all the keys near, the least in all)
        final near = <int>{};
        if (!keepArm) return;
        for (var i = 0; i < n0; i++) {
          final j = i + 1 < n0 ? i + 1 : 0;
          if (j == 0 && !loops) break;
          if ((knots[i].eased - knots[j].eased).length < 0.2) continue;
          for (var d = -8; d <= 9; d++) {
            final n = loops ? (i + d) % n0 : i + d;
            if (n >= 0 && n < n0 && !knots[n].free) near.add(n);
          }
        }
        if (near.isEmpty) return;
        final sides = [
          for (final (i, k) in knots.indexed)
            near.contains(i) && k.eased.length > 1e-4
                ? wristWays(k)
                : [k.eased],
        ];
        final costs = <List<double>>[], from = <List<int>>[];
        for (var i = 0; i < n0; i++) {
          final c = <double>[], f = <int>[];
          for (final v in sides[i]) {
            var least = i == 0 ? 0.0 : double.infinity;
            var at = 0;
            if (i > 0) {
              for (final (n, u) in sides[i - 1].indexed) {
                final x = costs[i - 1][n] + 6 * (v - u).length;
                if (x < least) (least, at) = (x, n);
              }
            }
            c.add(least + v.length);
            f.add(at);
          }
          costs.add(c);
          from.add(f);
        }
        var n = 0;
        for (var m = 1; m < costs.last.length; m++) {
          if (costs.last[m] < costs.last[n]) n = m;
        }
        for (var i = n0 - 1; i >= 0; i--) {
          knots[i].eased = sides[i][n];
          if (near.contains(i)) knots[i].side = sides[i][n];
          n = from[i][n];
        }
      }

      oneSide();
      set((v) => eased(spread(v, _wandLead), _wandLead / 2));
      // (over again until nothing in it is hurried)
      bool hurried() {
        for (var i = 0; i < n0; i++) {
          final j = i + 1 < n0 ? i + 1 : 0;
          if (j == 0 && !loops) break;
          final most = 3 * math.max(1 / 60, apart(i, j));
          if ((knots[i].out - knots[j].out).length > most ||
              (knots[i].eased - knots[j].eased).length > most) {
            return true;
          }
        }
        return false;
      }

      for (var n = 0; n < 16; n++) {
        for (final k in knots) {
          clear(k);
        }
        if (n % 5 == 0 || n == 15) oneSide();
        if (n >= 5 && !hurried()) break;
        set((v) => eased(v, _wandLead / (2 + n % 6)));
      }
      every = true;
      for (final k in knots) {
        clear(k);
      }
      // (and as evenly with every point of the wand looked at)
      for (var n = 0; n < 8 && hurried(); n++) {
        set((v) => eased(v, _wandLead / (2 + n % 6)));
        for (final k in knots) {
          clear(k);
        }
      }
      for (var n = 0; n < n0; n++) {
        final a = at[n], b = n + 1 < n0 ? at[n + 1] : last;
        final next = knots[(n + 1) % n0];
        for (var i = a + 1; i < b; i++) {
          final f = (i - a) / (b - a), k = keys[i];
          if (k.free) continue;
          k
            ..side = f < 0.5 ? knots[n].side : next.side
            ..out = knots[n].out * (1 - f) + next.out * f
            ..eased = knots[n].eased * (1 - f) + next.eased * f;
          clear(k);
        }
      }
    } else {
      every = true;
      for (final k in keys) {
        clear(k);
      }
    }

    // (the wrist of a key between two others: see [level])
    void levelWrist(_WandKey k, _WandKey a, _WandKey b) {
      final mid = (a.eased + b.eased) / 2;
      final off = k.eased.distanceTo(mid);
      if (k.free || off < 0.005) return;
      for (final deg in const [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 7.0, 10.0]) {
        if (deg * math.pi / 180 >= off) return;
        for (final axis in deg == 0 ? _round.take(1) : _round) {
          final way = mid + axis * (deg * math.pi / 180);
          final q = (_about(way) * k.bent)..normalize();
          if (swing(q) < furthest(k) || !roomAt(k, q)) continue;
          k.eased = way;
          return;
        }
      }
    }

    // A key that stands out from the keys on either side of it, or a step
    // from one to the next, goes between them, if the wand is clear there or
    // a few degrees from it.
    void level() {
      if (keepArm) {
        // (the wrist first from keys further off, then from nearer ones: what
        // it has to do is spread over the time before and after)
        for (final far in const [8, 8, 6, 6, 4, 4, 3, 3, 2, 2, 1, 1]) {
          for (var i = 0; i < last; i++) {
            if (!loops && (i < far || i >= last - far)) continue;
            levelWrist(keys[i], keys[(i - far) % last], keys[(i + far) % last]);
          }
        }
      }
      for (var n = 0; n < 4 * last; n++) {
        final i = n % last;
        if (!loops && (i == 0 || i == last - 1)) continue;
        final k = keys[i];
        final a = keys[(i - 1) % last].out, b = keys[(i + 1) % last].out;
        final mid = (a + b) / 2;
        final off = (k.out - mid).length;
        if (k.free || off < 0.05) continue;
        final from = (k.by * _about(mid) * k.by.conjugated())..normalize();
        for (final deg in const [0.0, 1.0, 2.0, 3.0, 5.0, 7.0, 10.0]) {
          if (deg * math.pi / 180 >= off) break;
          var least = double.infinity;
          Quaternion? best;
          for (final axis in deg == 0 ? _round.take(1) : _round) {
            final q = (Quaternion.axisAngle(axis, deg * math.pi / 180) * from)
              ..normalize();
            final (d, _) = deepAt(k, q, k.bend, math.min(least, -0.5 * k.room));
            if (d < least && d <= -0.5 * k.room) (least, best) = (d, q);
          }
          if (best == null) continue;
          k.turn = best;
          break;
        }
      }
    }

    void put() {
      for (final (i, k) in keys.indexed) {
        if (!moved(k)) continue;
        cleared = true;
        arm
          .._put(arm.cu, i, (k.above.conjugated() * k.turn * k.uw)..normalize())
          .._put(
            arm.ch,
            i,
            (k.lw.conjugated() * k.fore * k.bend * arm.rh)..normalize(),
          );
      }
      if (!loops) return;
      for (final c in [arm.cu, arm.ch]) {
        c.values.setRange(last * 4, last * 4 + 4, c.values);
      }
    }

    level();
    put();
    // (between two keys the wand can swing in where neither has it: both
    // are kept that much further off)
    // (after the first time, only by the keys that went elsewhere)
    var went = List.filled(count, true);
    for (var pass = 0; pass < 6; pass++) {
      final more = <int, double>{};
      for (var i = 0; i + 1 < count; i++) {
        if (!went[i] && !went[i + 1]) continue;
        final t0 = arm.cu.times[i], t1 = arm.cu.times[i + 1];
        if (weight(t0) > 0 || weight(t1) > 0) continue;
        var deep = 0.0;
        for (final f in const [0.25, 0.5, 0.75]) {
          clip.apply(t0 + (t1 - t0) * f);
          final w = _worlds(root);
          final m = handAt(
            w[arm.hand.name]!.getTranslation(),
            _turn(w[arm.hand.name]!) * arm.rh.conjugated(),
          );
          deep = deepestIn(w, m, wandAll, deep, withHead: !draws).$1;
        }
        if (deep <= 0) continue;
        went[i] = went[i + 1] = true;
        // (over an edge of the figure, clear on one side and deep in it on
        // the other: a little further off does it)
        if (keepArm) deep = math.min(deep, 0.004 * fig);
        for (final k in [i, (i + 1) % last]) {
          more[k] = math.max(more[k] ?? 0, deep + 0.001 * fig);
        }
      }
      if (more.isEmpty) break;
      for (final e in more.entries) {
        keys[e.key].room += e.value;
        clear(keys[e.key]);
      }
      if (pass < 4) level();
      final was = [
        for (final c in [arm.cu, arm.ch]) Float32List.fromList(c.values),
      ];
      put();
      went = [
        for (var i = 0; i < count; i++)
          [arm.cu, arm.ch].indexed.any((c) {
            for (var n = i * 4; n < i * 4 + 4; n++) {
              if (c.$2.values[n] != was[c.$1][n]) return true;
            }
            return false;
          }),
      ];
    }
  }

  // The keys at the lips, a few of them to choose by.
  final placed = [
    for (var i = 0; i < count; i++)
      if (weight(arm.cu.times[i]) >= 1) i,
  ];
  if (placed.isEmpty) return cleared;
  var samples = <Map<String, Matrix4>>[];
  {
    final stride = math.max(1, (placed.length / 5).ceil());
    final picks = <int>{
      for (var n = 0; n < placed.length; n += stride) placed[n],
      placed.last,
    };
    for (final i in picks) {
      clip.apply(arm.cu.times[i]);
      samples.add(_worlds(root));
    }
  }
  final mid = samples[samples.length ~/ 2];
  // ([most]: no more is asked than whether it is worse than that.)
  double total(_VapeHold h, [double most = double.infinity]) {
    var c = 0.0, worst = 0.0;
    final n = samples.length;
    for (final s in samples) {
      // (what is left of [most] for this one, as part of the whole and as
      // the worst of them)
      final left = most - c / n;
      final asWorst = left * n / (n + 1);
      final room = asWorst >= worst ? asWorst : (left - worst) * n;
      final one = cost(s, h, most: room + 1e-6);
      c += one;
      worst = math.max(worst, one);
      if (c / samples.length + worst > most) break;
    }
    return c / samples.length + worst;
  }

  // Whether the wand is in the figure or in the arm at any key at the
  // lips, held so.
  final all = <Map<String, Matrix4>>[];
  if (wandAll.isNotEmpty) {
    for (final i in placed) {
      clip.apply(arm.cu.times[i]);
      all.add(_worlds(root));
    }
  }
  bool touching(Map<String, Matrix4> w, _VapeHold h) {
    final a = aim(w, h);
    final got = arm.solve(w, a.hand, a.pole, a.turn, alongFore: true);
    if (sleeve.holds(wandAll, got.$2.conjugated() * a.turn) > 0) return true;
    final m = handAt(a.hand, a.turn);
    return wandIn(w, m, wandAll, lipRoom: 0.009 * fig).$1 > 0;
  }

  // (the key it touched at last is looked at first)
  bool touches(_VapeHold h) {
    final at = all.indexWhere((w) => touching(w, h));
    if (at > 0) all.insert(0, all.removeAt(at));
    return at >= 0;
  }

  // The ways tried: a coarse look on the middle key (the arm alone), the
  // best of it on every sample key in full, then finer round the best.
  const rad = math.pi / 180;
  // (one that is worse than 36 others is not worked out to the end: what it
  // costs is then at least that, [atLeast])
  final coarse = <(double, _VapeHold)>[];
  final atLeast = <_VapeHold>{};
  final top = <double>[];
  for (final tilt in const [10.0, 22, 34, 46, 58, 70, 82, 94]) {
    for (final side in const [-90.0, -60, -30, -10, 10, 30, 50, 70, 90]) {
      for (final swing in const [0.0, 20, 40, 60, 80]) {
        for (var k = 0; k < 24; k++) {
          final h = (
            tilt: tilt * rad,
            side: side * rad,
            roll: k * 2 * math.pi / 24,
            swing: swing * rad,
          );
          final most = top.length < 36 ? double.infinity : top.last;
          final c = cost(mid, h, full: false, most: most);
          coarse.add((c, h));
          if (c > most) {
            atLeast.add(h);
            continue;
          }
          var n = top.length;
          while (n > 0 && top[n - 1] > c) {
            n--;
          }
          top.insert(n, c);
          if (top.length > 36) top.removeLast();
        }
      }
    }
  }
  final first = _best(coarse, 36);
  var best = first.first.$2;
  // (the poses the best way is hardest in first: another is told worse from
  // the fewest of them)
  void worstFirst() {
    final by = Map<Map<String, Matrix4>, double>.identity();
    for (final s in samples) {
      by[s] = cost(s, best);
    }
    samples.sort((a, b) => by[b]!.compareTo(by[a]!));
  }

  var least = double.infinity;
  for (final (_, h) in first) {
    final c = total(h, least);
    if (c < least) (least, best) = (c, h);
  }
  if (wandAll.isNotEmpty && touches(best)) {
    // (none of them has the wand clear of the figure: looked for again
    // with a few of its points in hand, every key at the lips to choose
    // by)
    // (every key told apart by the wand below; every third is enough for how
    // the arm looks)
    samples = [for (var i = 0; i < all.length; i += 3) all[i]];
    final few = [
      for (var i = 0; i < wandAll.length; i += 1 + wandAll.length ~/ 60)
        wandAll[i],
    ];
    // (how deep in the figure it is does not hang on how the elbow swings:
    // told once for a place of the hand; false: it is at least that)
    final into = Map<Vector3, (double, bool)>.identity();
    double bodyBy(Map<String, Matrix4> w, _VapeHold h, double by) {
      final a = aim(w, h);
      var body = into[a.hand];
      if (body == null || !body.$2 && body.$1 <= by) {
        final m = handAt(a.hand, a.turn);
        final deep = deepestIn(w, m, few, 0, most: by).$1;
        body = into[a.hand] = (deep, deep <= by);
      }
      return body.$1;
    }

    // ([most]: no more is asked than whether it is worse than that.)
    double deepBy(
      Map<String, Matrix4> w,
      _VapeHold h, [
      double most = double.infinity,
    ]) {
      final by = most * size / 10000;
      final body = bodyBy(w, h, by);
      if (body > by) return 10000 * body / size;
      final a = aim(w, h);
      final got = arm.solve(w, a.hand, a.pole, a.turn, alongFore: true);
      final own = sleeve.holds(few, got.$2.conjugated() * a.turn, by);
      return 10000 * math.max(own, body) / size;
    }

    // (and the key where it is deepest in: a head that nods or turns)
    final worst = all.reduce(
      (a, b) => deepBy(b, best) > deepBy(a, best) ? b : a,
    );
    if (!samples.contains(worst)) samples.add(worst);
    worstFirst();
    least = total(best);
    // (the 150 best of them: looked at from the best on, and the wand only
    // makes a way worse)
    const most = 150;
    final again = <(double, _VapeHold)>[];
    for (final (c, h) in _best(coarse, coarse.length)) {
      final last = again.length < most ? double.infinity : again.last.$1;
      if (c >= last) break;
      // (the trunk and the head first, in both poses: the arm is not worked
      // out for a hand they have no room for)
      var least = c;
      for (final w in [mid, worst]) {
        if (least >= last) break;
        least +=
            10000 * bodyBy(w, h, (last - least) * size / 10000 + 1e-9) / size;
      }
      if (least >= last) continue;
      var all = c + deepBy(mid, h, last - c);
      if (all >= last) continue;
      if (atLeast.contains(h)) {
        all += cost(mid, h, full: false, most: last - all + c + 1e-6) - c;
        if (all >= last) continue;
      }
      all += deepBy(worst, h, last - all);
      if (all >= last) continue;
      var lo = 0, hi = again.length;
      while (lo < hi) {
        final m = (lo + hi) ~/ 2;
        if (again[m].$1 <= all) {
          lo = m + 1;
        } else {
          hi = m;
        }
      }
      again.insert(lo, (all, h));
      if (again.length > most) again.removeLast();
    }
    var so = least;
    final looked = [
      for (final (_, h) in again)
        () {
          final c = total(h, so + 100);
          so = math.min(so, c);
          return (c, h);
        }(),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    if (looked.first.$1 < least) (least, best) = looked.first;
    // (one clear at every key before one a little easier on the arm that
    // is not)
    for (final (c, h) in looked) {
      if (c > least + 100) break;
      if (touches(h)) continue;
      (least, best) = (c, h);
      break;
    }
  }
  worstFirst();
  least = total(best);
  // (a hold clear at every key is not left for one that is not)
  final clear = wandAll.isNotEmpty && !touches(best);
  for (final step in const [1.0, 0.5]) {
    final from = best;
    for (final dt in const [-1, 0, 1]) {
      for (final ds in const [-1, 0, 1]) {
        for (final dw in const [-1, 0, 1]) {
          for (final dr in const [-1, 0, 1]) {
            if (dt == 0 && ds == 0 && dw == 0 && dr == 0) continue;
            final h = (
              tilt: from.tilt + dt * 6 * step * rad,
              side: from.side + ds * 10 * step * rad,
              roll: from.roll + dr * 7.5 * step * rad,
              swing: from.swing + dw * 10 * step * rad,
            );
            final c = total(h, least);
            if (c >= least || (clear && touches(h))) continue;
            (least, best) = (c, h);
          }
        }
      }
    }
  }
  // Every key: at the lips, or on its way between the keyed arm and the
  // hold ([u] of the way: the hand's place and turn and the elbow's way,
  // the arm solved all the way), [push]ed out where the wand would go
  // into the figure.
  final keyed = <int, (Matrix4, Vector3)>{};
  final us = <int, double>{};
  for (var i = 0; i < count; i++) {
    final u = weight(arm.cu.times[i]);
    if (u <= 0) continue;
    // (all but there is there: the ends of the draw are at the lips)
    us[i] = u > 0.999 ? 1 : u;
    clip.apply(arm.cu.times[i]);
    final w = _worlds(root);
    keyed[i] = (
      w[arm.hand.name]!.clone(),
      w[arm.lower.name]!.getTranslation() - w[arm.upper.name]!.getTranslation(),
    );
  }
  final push = <int, Vector3>{};
  // (how much of its bend the wrist keeps there)
  final bend = <int, double>{};
  // (how far back along the wand the hold is aimed as the hand sets off)
  final back = (0.12 + _bigAway * (inHand?.big ?? 0)) * size;
  void place(int i) {
    final u = us[i]!;
    clip.apply(arm.cu.times[i]);
    final w = _worlds(root);
    final a = aim(w, best);
    var hand = a.hand, turn = a.turn, pole = a.pole;
    if (u < 1) {
      // (eased: slow away from the keyed arm and slow to the lips)
      final s = u * u * (3 - 2 * u);
      final (kw, kPole) = keyed[i]!;
      var kq = _turn(kw) * arm.rh.conjugated();
      if (kq.x * turn.x + kq.y * turn.y + kq.z * turn.z + kq.w * turn.w < 0) {
        kq = Quaternion(-kq.x, -kq.y, -kq.z, -kq.w);
      }
      // (the hand is turned as it is held at the lips before it is there,
      // and the last of the way the wand comes in along its own length,
      // its mouthpiece first: not swung in across the face)
      final v = math.min(1.0, u / 0.6);
      final r = v * v * (3 - 2 * v);
      turn = Quaternion(
        kq.x * (1 - r) + turn.x * r,
        kq.y * (1 - r) + turn.y * r,
        kq.z * (1 - r) + turn.z * r,
        kq.w * (1 - r) + turn.w * r,
      )..normalize();
      hand -= a.way * ((1 - s) * back);
      hand = kw.getTranslation() * (1 - s) + hand * s;
      pole = kPole.normalized() * (1 - s) + pole * s;
      if (wandAll.isNotEmpty) {
        // (on its way: the wand kept out of the figure)
        for (var n = 0; n < 12; n++) {
          final (deep, out, _) = wandIn(
            w,
            handAt(hand, turn),
            wandAll,
            lipRoom: 0.004 * fig * s,
          );
          if (out == null || deep < -0.004 * fig) break;
          hand += out * (deep + 0.006 * fig);
        }
      }
    }
    hand += push[i] ?? Vector3.zero();
    // (an arm reaching as far as it goes: no further)
    final shoulder = w[arm.upper.name]!.getTranslation();
    final most = (arm.l1 + arm.l2) * 0.97;
    if ((hand - shoulder).length > most) {
      hand = shoulder + (hand - shoulder).normalized() * most;
    }
    var got = arm.solve(w, hand, pole, turn, alongFore: true);
    // (on its way: the wrist no further bent than the wand has room for
    // beside the fore arm)
    if (u < 1 && wandAll.isNotEmpty) {
      for (var n = 0; n < 6; n++) {
        final bent = got.$2.conjugated() * turn;
        final own = n == 0 && bend[i] != null ? _part(bent, bend[i]!) : bent;
        final eased = sleeve.eased(wandAll, own);
        if (identical(eased, bent)) break;
        turn = (got.$2 * eased)..normalize();
        got = arm.solve(w, hand, pole, turn, alongFore: true);
      }
    }
    arm.put(i, w, got);
  }

  for (final i in us.keys) {
    place(i);
  }
  if (wandAll.isEmpty) return true;
  // Between the keys the clip turns the joints from one to the next and
  // the wand can swing in past the lips, or into the head or the torso,
  // where neither key has it: looked at there (as the gear checker does),
  // the keys on either side that are on their way are pushed out by as
  // much.
  final unhang = Matrix4.compose(
    Vector3.zero(),
    arm.rh.conjugated(),
    Vector3.all(1),
  );
  (double, Vector3?) inside() {
    final w = _worlds(root);
    final hand = w[arm.hand.name]! * unhang;
    final (deep, out, _) = wandIn(w, hand, wandAll);
    return (deep, out);
  }

  // (a stretch neither of whose keys has been placed anew since it was
  // looked at is as it was)
  final anew = List.filled(count, 1), seen = List.filled(count, 0);
  var at = 1;
  for (var pass = 0; pass < 6; pass++) {
    var moved = false;
    for (var i = 0; i + 1 < count; i++) {
      final a = us[i] ?? 0, b = us[i + 1] ?? 0;
      if (a <= 0 && b <= 0) continue;
      if (math.max(anew[i], anew[i + 1]) <= seen[i]) continue;
      seen[i] = at++;
      var deepest = 0.0, own = 0.0;
      Vector3? out;
      final t0 = arm.cu.times[i], t1 = arm.cu.times[i + 1];
      for (final f in const [0.0, 0.2, 0.4, 0.6, 0.8]) {
        clip.apply(t0 + (t1 - t0) * f);
        final (d, o) = inside();
        if (d > deepest) (deepest, out) = (d, o);
        final w = _worlds(root);
        final hand = _turn(w[arm.hand.name]!) * arm.rh.conjugated();
        final fore = _turn(w[arm.lower.name]!) * arm.rl.conjugated();
        own = math.max(own, sleeve.holds(wandAll, fore.conjugated() * hand));
      }
      // (into its own fore arm: the wrist straighter on either side)
      if (own > 0.0005 * fig) {
        for (final (k, u) in [(i, a), (i + 1, b)]) {
          if (u <= 0 || u >= 1) continue;
          bend[k] = (bend[k] ?? 1.0) * 0.8;
          place(k);
          anew[k] = at;
          moved = true;
        }
      }
      if (out == null || deepest < 0.003 * fig) continue;
      var any = false;
      for (final (k, u) in [(i, a), (i + 1, b)]) {
        // (a key at the lips stays there; one as keyed is the move's own)
        if (u <= 0 || u >= 1) continue;
        push[k] = (push[k] ?? Vector3.zero()) + out * (deepest + 0.002 * fig);
        place(k);
        anew[k] = at;
        any = true;
      }
      moved = moved || any;
    }
    if (!moved) break;
  }
  // (on its way the wrist turns evenly from key to key, where the wand has
  // the room for it)
  bool clearBy(int i) {
    for (final n in [i - 1, i]) {
      if (n < 0 || n + 1 >= count) continue;
      final t0 = arm.cu.times[n], t1 = arm.cu.times[n + 1];
      for (final f in const [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]) {
        clip.apply(t0 + (t1 - t0) * f);
        if (inside().$1 > 0) return false;
        final w = _worlds(root);
        final hand = _turn(w[arm.hand.name]!) * arm.rh.conjugated();
        final fore = _turn(w[arm.lower.name]!) * arm.rl.conjugated();
        if (sleeve.holds(wandAll, fore.conjugated() * hand) > 0) return false;
      }
    }
    return true;
  }

  Quaternion wrist(int i) {
    final v = arm.ch.values;
    return Quaternion(v[i * 4], v[i * 4 + 1], v[i * 4 + 2], v[i * 4 + 3]);
  }

  for (var pass = 0; pass < 6; pass++) {
    for (final MapEntry(key: i, value: u) in us.entries) {
      if (u >= 1 || i == 0 || i == count - 1) continue;
      final was = wrist(i);
      final across = was.conjugated() * wrist(i - 1);
      final to = was.conjugated() * wrist(i + 1);
      final off = (_along(across) + _along(to)) / 2;
      if (off.length < 0.03 || !clearBy(i)) continue;
      for (final part in const [1.0, 0.5, 0.25]) {
        arm._put(arm.ch, i, (was * _about(off * part))..normalize());
        if (clearBy(i)) break;
        arm._put(arm.ch, i, was);
      }
    }
  }
  return true;
}
