/// The picture of the soft shadows things stand in outdoors (master list
/// 10j9, shadows): what the ground under a thing is multiplied by, white
/// (no change) at its rim. Two blots, one over the other:
///
/// * the top half, a contact shadow: dark and even under the thing,
///   fading out round it;
/// * the bottom half, a crown's shade: lighter, its edge broken into
///   leaf-sized pieces, with a few gaps of light inside.
///
/// A little blue in it, as shade outdoors is lit by the sky. The same
/// picture is under everything that moves.
library;

// (Drawn in character_kit, which the exporters of what moves share:
// ground_shadow.dart.)
import 'package:character_kit/facet.dart'
    show shadowPicture, shadowSize, shadowTexture;

import 'skater_art.dart' show RoomTexture;

export 'package:character_kit/facet.dart'
    show
        shadowContactDeep,
        shadowCrownDeep,
        shadowPicture,
        shadowRowContact,
        shadowRowCrown,
        shadowSize,
        shadowTexture;

/// The shadows' picture by id.
final shadowTextures = <String, RoomTexture>{
  shadowTexture: RoomTexture.made(
    shadowTexture,
    shadowSize,
    shadowSize * 2,
    shadowPicture,
  ),
};
