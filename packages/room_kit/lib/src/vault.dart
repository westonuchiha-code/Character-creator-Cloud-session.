// An arched (barrel-vaulted) ceiling's shape: shared by the builder
// (rough_build.dart draws it), the placing rules and the export.
import 'dart:math' as math;

import 'design.dart';

/// A vaulted room's arch ([RoomDesign.vaulted]): whether it runs along
/// x (spanning the depth) or along z, and how far it rises from where
/// it springs off the long walls to the crown at the room's height:
/// half the span at most, and low enough at the sides to keep the
/// headroom over its decks, 2.3 m over the floor, and the long walls'
/// doors and windows clear. 0: no arch (a flat ceiling).
(bool, double) vaultRise(RoomDesign d) {
  if (!d.vaulted || d.outdoor || d.rough || d.crumbled) return (true, 0);
  final alongX = d.width >= d.depth;
  final span = alongX ? d.depthM : d.widthM;
  final h = d.height;
  var top = 0.0;
  for (final k in d.decks) {
    top = math.max(top, k.height);
  }
  var open = 0.0;
  for (final o in d.openings) {
    // (One over a deck, in an end wall too: its corners under the arch;
    // a tall window there keeps its own shape clear of it.)
    if (o.wall.alongX == alongX ||
        (o.level == 1 && o.styleInfo?.tall == null)) {
      open = math.max(open, d.floorOf(o) + o.top);
    }
  }
  final rise = [
    span / 2,
    h - 2.3,
    if (top > 0) h - top - RoomDeck.headroom - 0.1,
    h - open - 0.1,
  ].reduce(math.min);
  return (alongX, rise < 0.2 ? 0.0 : rise);
}
