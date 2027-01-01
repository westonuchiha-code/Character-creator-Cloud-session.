import 'moves_boxing.dart' show boxingHits, boxingIds;
import 'moves_cheers.dart' show cheerFists;
import 'moves_crawl.dart' show crawlHands;
import 'moves_everyday.dart' show everydayById, phoneHands;
import 'moves_drama.dart' show dramaHands;
import 'moves_gestures.dart' show gestureHands;
import 'moves_party.dart' show partyHands;
import 'moves_goofy.dart' show goofyFists;
import 'moves_kicks.dart' show kickFists, kickHits;
import 'moves_running.dart' show runningFists;
import 'moves_walks.dart' show walkerFists, walkerHands;
import 'moves_swagger.dart' show swaggerHands;

/// The moves done with both hands closed into fists (a hand that carries
/// something keeps its own).
const fistMoves = {
  ...goofyFists, ...cheerFists, ...kickFists, ...boxingIds,
  ...runningFists, ...walkerFists, //
};

/// The hand shape move [id] puts an empty hand in ([side] `L` or `R`):
/// none, it keeps its own.
String? moveHand(String id, String side) => fistMoves.contains(id)
    ? 'fist'
    : (gestureHands[id] ??
          swaggerHands[id] ??
          dramaHands[id] ??
          partyHands[id] ??
          crawlHands[id] ??
          walkerHands[id] ??
          phoneHands[id] ??
          everydayById[id]?.shapes)?[side];

/// The kicks' and punches' cues in the exported files: a `hit` on the foot,
/// hand or knee that lands it.
List<Map<String, Object?>>? blowEvents(String id) {
  final hits = kickHits[id] ?? boxingHits[id];
  if (hits == null) return null;
  return [
    for (final (t, joint) in hits) {'t': t, 'event': 'hit', 'at': joint},
  ];
}
