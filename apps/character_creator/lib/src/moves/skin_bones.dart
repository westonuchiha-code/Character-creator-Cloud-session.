import 'package:character_kit/facet.dart' show facetJoints, legBends;
import 'package:engine3d/engine3d.dart';

final Map<String, String> _bendOf = {
  for (final b in legBends)
    b.name: facetJoints[b.fraction < 0.5 ? b.parent : b.child],
};

/// The joint a skin's point belongs to: the one it follows most, given
/// the place [k] of that joint in the skin's `jointIndices`. A point on a
/// helper joint in a bend (`legBends`: the knees, the ankles, the elbows)
/// belongs to the limb on its side of the bend, so what measures a limb
/// by its joints finds the bend's points too.
Node boneAt(Skin skin, int k) {
  final j = skin.joints[skin.jointIndices[k]];
  final own = _bendOf[j.name];
  if (own == null) return j;
  for (final n in skin.joints) {
    if (n.name == own) return n;
  }
  return j;
}
