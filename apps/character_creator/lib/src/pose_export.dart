// The Pose page's poses for a game (EXPORTS.md, `clipSet.poses`): each
// pose is a move stopped a few seconds in (portraitPoses, moves_picker.dart),
// the picture a portrait is taken in. A game that wants the same pose
// freezes the character's clip at that time.
import 'moves/gear_moves.dart' show Loadout;
import 'glb_moves.dart' show clipName, glbMoveIds, hasLoadoutVariant;
import 'moves/moves_emotion.dart' show photoTwin;
import 'moves_picker.dart' show portraitPoses;

/// The poses for `clipSet.poses` of a file with [all] (or the game's)
/// moves for [loadout]: `{id, label, clip, at, inFile}` each. `clip` is
/// the move's clip, `at` the seconds into it, `inFile` whether that clip
/// is in this file (the game's set holds the common moves; "all" holds
/// them all); `clipVariant` is its `<move>@<loadout>` clip when the file
/// has one for this loadout; `twin` is a one-sided model pose's mirrored
/// pose (its `inFile` says whether this file has it).
List<Map<String, Object?>> glbPoses({required bool all, Loadout? loadout}) {
  final ids = glbMoveIds(all: all, loadout: loadout).toSet();
  return [
    for (final p in portraitPoses)
      {
        'id': p.id,
        'label': p.label,
        'clip': p.move,
        'at': p.at,
        'inFile': ids.contains(p.move),
        if (ids.contains(p.move) &&
            loadout != null &&
            hasLoadoutVariant(p.move, loadout))
          'clipVariant': clipName(p.move, loadout),
        'twin': ?photoTwin[p.id],
      },
  ];
}
