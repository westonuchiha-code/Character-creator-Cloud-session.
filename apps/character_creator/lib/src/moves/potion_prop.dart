// The potion bottle of the field move `drinkPotion`: a small low-poly
// bottle (a round-shouldered body full of coloured liquid, a long glass
// neck with a lip, opened to drink), held in the right hand for that move
// only. The hand closes to a fist while it is held ([holdPotion] sets the
// hand's shape, [dropPotion] puts it back) and the bottle sits in it as a
// sword's grip does (`fistGrip`, `swordSeat`): the fist round its base,
// the coloured body, shoulders and neck out past the thumb, the mouth
// ([potionMouth] from the grip) on the lips while hand_place.dart tips it
// up to drink. The stage shows it; the exported figure does not carry it:
// it is written as a prop .glb of its own (held_props.dart, EXPORTS.md
// "Props"), placed at the hand's `grip_R` / `grip_L` by [potionInHand]
// as the stage places it.
import 'dart:math' as math;

import 'package:character_kit/facet.dart'
    show
        FacetCharacter,
        FacetSpec,
        HandShape,
        facetSortGroup,
        swordGripOffset,
        swordSeat,
        weaponSortSlack;
import 'package:engine3d/engine3d.dart';

/// The moves that hold the potion bottle in the right hand.
const potionMoves = {'drinkPotion'};

/// The moves that hold it in the left hand (the right holds the sword):
/// the battle's `useItem`.
const potionLeftMoves = {'useItem'};

/// The bottle's colours: the liquid (seen through the body's glass) and
/// the glass of the neck.
const potionLiquid = 0xFFD43C6A, potionGlass = 0xFFCFE4EC;

/// From the grip (the middle of the fist, `fistGrip`) along the bottle
/// to its mouth, metres for a hand [potionHand] wide: what hand_place.dart
/// puts on the lips.
const potionMouth = 0.188;

/// The part of the bottle the fist may close round (from the grip along
/// the bottle, metres as [potionMouth]): its body, not its neck.
const potionBody = (-0.056, 0.1);

/// The hand width the bottle is made for (Juno's, `FacetSpec.handW`): it
/// is sized by the hand that holds it, so the fist closes round its base
/// and its coloured body shows past the thumb on every figure.
const potionHand = 0.11;

/// How big the bottle is in [s]'s hand (its hand's width against
/// [potionHand]).
double potionScale(FacetSpec s) => s.handW / potionHand;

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

/// The bottle (metres, for a hand [potionHand] wide; the neck up +y from
/// the grip): held by its base, the fist closed round its bottom (just in
/// past the little finger), its body of coloured liquid 15 cm long and
/// 5.4 cm across running out past the thumb, its shoulders and a glass
/// neck with a lip to the mouth at [potionMouth].
Node potionBottle() {
  Node part(String name, Mesh mesh, int color) => Node(
    name: name,
    mesh: mesh,
    material: Surface(color: color, name: name),
    // (Sorted truly with the figure that holds it, as a sword is, with no
    // depth bias: the fist hides what is inside it; a bias drew the
    // bottle through the fingers.)
    sortGroup: facetSortGroup,
    sortSlack: weaponSortSlack,
  );
  return Node(name: 'potion')
    ..children.addAll([
      part(
        'potion liquid',
        _lathe(const [
          (-0.056, 0.0),
          (-0.055, 0.022),
          (-0.05, 0.027),
          (0.1, 0.027),
          (0.118, 0.021),
          (0.13, 0.01),
        ], sides: 10),
        potionLiquid,
      ),
      part(
        'potion glass',
        _lathe(const [
          (0.127, 0.0095),
          (0.178, 0.0085),
          (0.181, 0.0125),
          (potionMouth, 0.0125),
          (potionMouth, 0.008),
        ], sides: 8),
        potionGlass,
      ),
    ]);
}

/// The way the bottle runs in the fist (from its bottom to its mouth; the
/// hand hanging at rest): along the grip the fist closes round, as a
/// sword's grip is seated ([swordSeat]), the neck out past the thumb.
final potionAxis = Vector3(0, -math.sin(swordSeat), math.cos(swordSeat));

/// The hand each character showed before a bottle closed it into a fist
/// (its side and shape), to give it back when the bottle goes.
final _handBefore = Expando<(String, HandShape)>();

/// Puts [bottle] in [c]'s right hand (or the [left]), the hand closed into
/// a fist round it (`FacetCharacter.setHandShape`; given back by
/// [dropPotion]): its base on the grip the fist closes round
/// (`fistGrip`, as a sword's), along that grip, so the mouth comes to the
/// lips while the move drinks.
void holdPotion(FacetCharacter c, Node bottle, {bool left = false}) {
  dropPotion(c, bottle);
  final side = left ? 'L' : 'R';
  final was = c.handShape(side);
  if (was != HandShape.fist && c.setHandShape(side, HandShape.fist)) {
    _handBefore[c] = (side, was);
  }
  final h = potionInHand(c.model.spec, left: left);
  bottle
    ..position = h.position
    ..rotation = h.rotation
    ..scale = Vector3.all(h.scale);
  c.joints[left ? 'handL' : 'handR']!.children.add(bottle);
}

/// Where the bottle sits on [s]'s `handR` joint (or `handL`; bind pose,
/// metres): its origin (the fist's grip), its turn and its size (as
/// [holdPotion] puts it there).
({Vector3 position, Quaternion rotation, double scale}) potionInHand(
  FacetSpec s, {
  bool left = false,
}) => (
  position: swordGripOffset(s, left: left),
  rotation: _arc(Vector3(0, 1, 0), potionAxis),
  scale: potionScale(s),
);

/// Takes [bottle] out of [c]'s hands (if it is there), giving back the
/// hand it closed.
void dropPotion(FacetCharacter c, Node bottle) {
  c.joints['handR']?.children.remove(bottle);
  c.joints['handL']?.children.remove(bottle);
  if (_handBefore[c] case (final side, final shape)) {
    c.setHandShape(side, shape);
    _handBefore[c] = null;
  }
}

Quaternion _arc(Vector3 from, Vector3 to) {
  final axis = from.cross(to);
  final d = from.dot(to).clamp(-1.0, 1.0);
  if (axis.length2 < 1e-9) return Quaternion.identity();
  return Quaternion.axisAngle(axis.normalized(), math.acos(d));
}
