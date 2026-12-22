part of 'gltf_export.dart';

// Hands a game can switch between (EXPORTS.md, Hands). The hands are
// taken out of the body's mesh, and each hand shape the stage builds
// ([facetHandShapes]: open, a fist, the claw that shows off a vape wand)
// is a mesh of its own on each side, `mesh_hand_<L|R>_<shape>`. Nothing
// is animated: a game shows one shape per side and hides the rest.
//
// Every shape is skinned as the body's hand is (the hand joint, and the
// fore arm for the ring at the wrist), with no joints of its own. A
// hidden shape is hidden (KHR_node_visibility) and, so that a viewer
// that ignores that still shows only the character's own hands, its node
// uses a second skin, `<name>_hiddenHands`: the character's own joints
// with each hand's and fore arm's swapped for a node at scale 0 at the
// wrist (`handL_hidden`, `lowerArmL_hidden`, ...), on which it shrinks to
// the wrist point. To show a shape a game makes its node visible and
// gives it skin 0; to hide one, hidden and skin 1.

/// The file's extras about the hands.
Map<String, Object?> _handsFileExtras(
  FacetModel model,
  List<FacetHandMesh> h,
) => {
  'shapes': [for (final s in facetHandShapes) s.name],
  'default': {'L': model.handL.name, 'R': model.handR.name},
  for (final side in const ['L', 'R'])
    side: {
      for (final o in h)
        if (o.side == side) o.shape.name: o.meshName,
    },
  'skin': 0,
  'hiddenSkin': 1,
  'how':
      'Show one shape per side and hide the others: a shown shape\'s mesh '
      'node visible and on skin 0 (the character\'s), a hidden one\'s '
      'node hidden (KHR_node_visibility) and on skin 1 (hiddenSkin: the '
      'same joints, the hand\'s and fore arm\'s swapped for nodes at '
      'scale 0, so it shrinks to the wrist even where visibility is not '
      'read). As written, the default shapes show. Each '
      'clip says the hands it is posed for in its extras.hands ({L, R}); '
      'a clip without it uses the default. The hands are never animated '
      '(a closing fist keys the hand joint\'s scale, as before).',
};
