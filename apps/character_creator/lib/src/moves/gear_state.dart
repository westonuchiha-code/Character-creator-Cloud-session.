// Whether the carried gear is shown while a move plays: the one rule the
// Creator's stage and the exported clips share (EXPORTS.md "Gear held or
// stowed"). The stage puts the gear away for every move the loadout does
// not play ([gearSafe] false: dances, bows, drinking, sitting, and the
// field moves tagged unarmed, walk, run and idle among them); the .glb
// says the same in each clip's extras `gear` and in the `clipSet`.
//
// Beside it, whether the gear COULD stay in the hands ([gearCan]): the
// hands free and the weapon clear of the body, whatever the stage does. A
// game that wants it held while its hero walks and runs reads that.
import '../held_props.dart' show clipProps;
import 'fists.dart';
import 'gear_can.g.dart';
import 'gear_moves.dart';
import 'hand_place.dart' show placedHands;
import 'moves_boxing.dart' show boxingIds;
import 'moves_crawl.dart' show crawlIds;
import 'moves_manners.dart' show fallOnHands;
import 'moves_remix.dart' show climbIds, fieldHands, platformHeld;

/// Whether the gear a character carrying [l] holds is put away while move
/// [id] plays. The Gear page's showcase keeps it in the hands.
bool gearStowed(String id, Loadout l) => id != gearStanceId && !gearSafe(id, l);

/// `held` or `stowed`: a clip's extras `gear`.
String gearState(String id, Loadout l) => gearStowed(id, l) ? 'stowed' : 'held';

/// Moves whose hands are busy though nothing above says so: hauling,
/// climbing, swimming, clapping, on the floor, to the face.
const _handsBusy = {
  'push', 'pull', 'pickUp', 'openChest', 'ladderClimb', 'ladderClimbTop', //
  'ledgeClimbUp', 'crawl', 'swimForward', 'swimUnder', 'pushUp', 'clap',
  'clapHigh', 'victoryClap', 'think', 'salute', 'facepalm', 'headbang',
  'drinkPotion', 'inspect', 'punch',
};

/// Whether the hands loadout [l] holds its gear in have nothing else to do
/// in move [id]: no prop, no hold, no other hand or face to touch, no sign
/// made with the fingers.
bool handsFree(String id, Loadout l) {
  if (_handsBusy.contains(id) ||
      boxingIds.contains(id) ||
      climbIds.contains(id) ||
      platformHeld(id) ||
      crawlIds.contains(id) ||
      fallOnHands.containsKey(id)) {
    return false;
  }
  final both = l == Loadout.dualSword || l == Loadout.swordShield;
  for (final side in ['R', if (both) 'L']) {
    if (placedHands(id).contains('hand$side')) return false;
    if (fieldHands[id]?.$2.contains('hand$side') ?? false) return false;
    if (!const {null, 'fist', 'open', 'relaxed'}.contains(moveHand(id, side))) {
      return false;
    }
    final name = side == 'L' ? 'left' : 'right';
    if (clipProps(id)?.any((p) => p['hand'] == name) ?? false) return false;
  }
  return true;
}

/// Whether the gear of loadout [l] can stay in the hands while move [id]
/// plays (a clip's extras `gearCan`): what the stage holds it in, and what
/// it puts it away for though the hands are free and an ordinary weapon
/// stays out of the body (measured: [gearClear], tool/gear_can_test.dart).
bool gearCan(String id, Loadout l) =>
    !gearStowed(id, l) || (gearClear[l]?.contains(id) ?? false);

/// The `clipSet` list: the move ids ([ids]) whose clips show the gear
/// (`held`) and those that put it away (`stowed`), for loadout [l].
Map<String, List<String>> gearClipSet(Iterable<String> ids, Loadout l) => {
  'held': [
    for (final id in ids)
      if (!gearStowed(id, l)) id,
  ],
  'stowed': [
    for (final id in ids)
      if (gearStowed(id, l)) id,
  ],
  // (put away on our stage, but a game may keep it in the hands)
  if (l != Loadout.unarmed)
    'canHold': [
      for (final id in ids)
        if (gearStowed(id, l) && gearCan(id, l)) id,
    ],
};
