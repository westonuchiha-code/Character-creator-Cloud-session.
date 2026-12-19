// The potion bottle of the field move `drinkPotion`: a small low-poly
// bottle (a round-shouldered body full of coloured liquid, a glass neck
// with a lip, opened to drink), held in the right hand for that move
// only. It sits in the fist as hand_place.dart holds it to the lips: its
// grip in the middle of the fist, its neck along the fist's line out past
// the thumb, the mouth ([potionMouth] from the grip) at the lips while the
// move drinks, brought in from the side so the fist stays out by the
// cheek, not over the face. The stage shows it; the exported figure does
// not carry it: it is written as a prop .glb of its own (held_props.dart,
// EXPORTS.md "Props"), placed by [potionInHand] as the stage places it.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetCharacter, FacetSpec;
import 'package:engine3d/engine3d.dart';

/// The moves that hold the potion bottle in the right hand.
const potionMoves = {'drinkPotion'};

/// The moves that hold it in the left hand (the right holds the sword):
/// the battle's `useItem`.
const potionLeftMoves = {'useItem'};

/// The bottle's colours: the liquid (seen through the body's glass) and
/// the glass of the neck.
const potionLiquid = 0xFFD43C6A, potionGlass = 0xFFCFE4EC;

/// From the grip (the middle of the fist) along the neck to the bottle's
/// mouth, metres at Juno's size: what hand_place.dart puts at the lips.
const potionMouth = 0.103;

/// A round lathed shape along +y: [profile] is (height, radius) from the
/// bottom up, [sides] round; capped at both ends.
Mesh _lathe(List<(double, double)> profile, {int sides = 8}) {
  final b = MeshBuilder();
  final n = profile.length;
  final rings = <int>[];
  for (var i = 0; i < n; i++) {
    final (y, r) = profile[i];
    final p0 = profile[math.max(0, i - 1)],
        p1 = profile[math.min(n - 1, i + 1)];
    // (The side's normal: across the profile's slope.)
    var nr = p1.$1 - p0.$1, ny = -(p1.$2 - p0.$2);
    final len = math.sqrt(nr * nr + ny * ny);
    if (len > 0) {
      nr /= len;
      ny /= len;
    } else {
      nr = 1;
      ny = 0;
    }
    rings.add(b.vertex(r, y, 0, nr, ny, 0, 0, 0));
    for (var s = 1; s < sides; s++) {
      final a = 2 * math.pi * s / sides;
      final c = math.cos(a), sn = math.sin(a);
      b.vertex(c * r, y, sn * r, c * nr, ny, sn * nr, 0, 0);
    }
  }
  for (var i = 0; i + 1 < n; i++) {
    for (var s = 0; s < sides; s++) {
      final v0 = rings[i] + s, v1 = rings[i] + (s + 1) % sides;
      final v2 = rings[i + 1] + s, v3 = rings[i + 1] + (s + 1) % sides;
      b.triangle(v0, v2, v1);
      b.triangle(v1, v2, v3);
    }
  }
  final bottom = b.vertex(0, profile.first.$1, 0, 0, -1, 0, 0, 0);
  final top = b.vertex(0, profile.last.$1, 0, 0, 1, 0, 0, 0);
  for (var s = 0; s < sides; s++) {
    final a = rings.first + s, a1 = rings.first + (s + 1) % sides;
    b.triangle(bottom, a, a1);
    final t = rings.last + s, t1 = rings.last + (s + 1) % sides;
    b.triangle(top, t1, t);
  }
  return b.build();
}

/// The bottle (metres, for Juno's hand; the neck up +y from the grip): a
/// round-shouldered body of liquid about 7 cm tall and 4.5 cm across,
/// mostly inside the fist, and a long glass neck with a lip out past the
/// thumb (the long neck keeps the fist off the face), the mouth at
/// [potionMouth].
Node potionBottle() {
  Node part(String name, Mesh mesh, int color) => Node(
    name: name,
    mesh: mesh,
    material: Surface(color: color, name: name),
    // (Held in the fist: it must not sink into the hand in the sort.)
    depthBias: 0.02,
  );
  return Node(name: 'potion')
    ..children.addAll([
      part(
        'potion liquid',
        _lathe(const [
          (-0.02, 0.0),
          (-0.019, 0.016),
          (-0.014, 0.022),
          (0.036, 0.022),
          (0.045, 0.018),
          (0.052, 0.01),
        ], sides: 10),
        potionLiquid,
      ),
      part(
        'potion glass',
        _lathe(const [
          (0.05, 0.0085),
          (0.094, 0.0075),
          (0.097, 0.0105),
          (potionMouth, 0.0105),
          (potionMouth, 0.007),
        ], sides: 8),
        potionGlass,
      ),
    ]);
}

/// How big [s]'s hand is against Juno's (by the fore arm, as
/// hand_place.dart sizes the hand at the lips).
double _size(FacetSpec s) => s.foreArm / 0.235;

/// Puts [bottle] in [c]'s right hand (or the [left]): its middle on the
/// grip the hand takes a bottle by (hand_place.dart's mic grip), its neck
/// along the mic's line (forward and a little up through the fist, the
/// figure at rest), so the mouth comes to the lips while the move drinks.
/// (The grip is in the fist's middle, so either hand holds it alike.)
void holdPotion(FacetCharacter c, Node bottle, {bool left = false}) {
  dropPotion(c, bottle);
  final h = potionInHand(c.model.spec);
  bottle
    ..position = h.position
    ..rotation = h.rotation
    ..scale = Vector3.all(h.scale);
  c.joints[left ? 'handL' : 'handR']!.children.add(bottle);
}

/// Where the bottle sits on [s]'s `handR` joint (bind pose, metres): its
/// origin, its turn and its size (as [holdPotion] puts it there).
({Vector3 position, Quaternion rotation, double scale}) potionInHand(
  FacetSpec s,
) {
  final k = _size(s);
  final axis = Vector3(0, 0.15, 1).normalized();
  return (
    position: Vector3(0, -0.085 * k, 0.02 * k),
    rotation: _arc(Vector3(0, 1, 0), axis),
    scale: k,
  );
}

/// Takes [bottle] out of [c]'s hands (if it is there).
void dropPotion(FacetCharacter c, Node bottle) {
  c.joints['handR']?.children.remove(bottle);
  c.joints['handL']?.children.remove(bottle);
}

Quaternion _arc(Vector3 from, Vector3 to) {
  final axis = from.cross(to);
  final d = from.dot(to).clamp(-1.0, 1.0);
  if (axis.length2 < 1e-9) return Quaternion.identity();
  return Quaternion.axisAngle(axis.normalized(), math.acos(d));
}
