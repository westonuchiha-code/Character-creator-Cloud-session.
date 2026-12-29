/// The road system's street furniture laid along a street (master list
/// step 10j2, step 3): lamps, poles, bollards or any other street object
/// set out along one or both sides of a street in one go, as ordinary
/// placed objects (so each one is in the design and the export like one
/// put by hand, a lamp lit at night by the room's lights, and each can be
/// moved, recoloured or taken away after).
library;

import 'dart:math' as math;

import 'design.dart';
import 'rules.dart';

/// Which sides of a street [lineStreet] sets things along.
enum LineSides {
  both('Both sides'),
  left('Left side'),
  right('Right side');

  const LineSides(this.label);
  final String label;
}

/// [d] with objects of [type] set along street [street] every [gap]
/// metres on [sides] (left and right of the way it is laid), facing the
/// road: on its pavement near the kerb (a street with pavements), else
/// out past its guardrail; none where another street meets it, on a
/// bridge, past the area's edge or where something already stands (a
/// spot that does not fit is skipped). Also how many it set.
(RoomDesign, int) lineStreet(
  RoomDesign d,
  String street,
  String type, {
  double gap = 20,
  LineSides sides = LineSides.both,
}) {
  final net = streetNetOf(d);
  final i = net.streets.indexWhere((s) => s.id == street);
  if (i < 0) return (d, 0);
  var out = d;
  var placed = 0;
  final n = math.max(1, (net.length(i) / gap).round());
  final step = net.length(i) / n;
  for (final right in const [false, true]) {
    if (sides == (right ? LineSides.left : LineSides.right)) continue;
    for (var k = 0; k < n; k++) {
      // (The two sides staggered; where one falls on a join, a bridge or
      // something standing there, a little along either way.)
      for (final nudge in const [0.0, 0.2, -0.2, 0.4, -0.4]) {
        final s = step * (k + (right ? 0.5 : 0.25) + nudge);
        final next = _setAt(out, net, i, s, right, type);
        if (next == null) continue;
        out = next;
        placed++;
        break;
      }
    }
  }
  return (out, placed);
}

/// [d] with one [type] beside street [i] of [net] at [s] along it, on
/// its right ([right]) or left side, facing the road; null where it
/// does not go.
RoomDesign? _setAt(
  RoomDesign d,
  StreetNet net,
  int i,
  double s,
  bool right,
  String type,
) {
  final st = net.streets[i];
  final len = net.length(i);
  if (net.loop(i)) {
    s %= len;
  } else if (s < 0 || s > len) {
    return null;
  }
  if (net.isOffLand(i, s)) return null;
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final (x, z, fx, fz) = net.frameAt(i, s);
  final sc = net.sectionAt(i, s);
  final edge = right ? sc.right : sc.left;
  final o =
      edge +
      (st.walk >= 1.2
          ? 0.55
          : st.walk + (st.rails == StreetRails.none ? 1.2 : railOut + 1.1));
  final sg = right ? 1.0 : -1.0;
  final px = x - fz * o * sg, pz = z + fx * o * sg;
  if (px.abs() > hw - c || pz.abs() > hd - c) return null;
  for (var j = 0; j < net.streets.length; j++) {
    if (j != i && net.outerOf(j, px, pz) < 2) return null;
  }
  if (net.road(px, pz) < 0.3) return null;
  // (Facing the road: the quarter turn nearest the way to it. Turn 0
  // faces +z, 1 +x, 2 -z, 3 -x.)
  final tx = fz * sg, tz = -fx * sg;
  final turn = tx.abs() > tz.abs() ? (tx > 0 ? 1 : 3) : (tz > 0 ? 0 : 2);
  return placeObject(
    d,
    type,
    ((px + hw) / c).floor(),
    ((pz + hd) / c).floor(),
    turn,
  ).$1;
}
