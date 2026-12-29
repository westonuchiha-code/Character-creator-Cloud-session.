/// What keys, coins and gems share when built: pieces by name, the item's
/// bounds and camera shots, and the model put together.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'design.dart';
import 'geometry.dart';
import 'model.dart';
import 'paint.dart' show pageTexels, premultiply;

/// Pieces being built, by name; [carrier] ones are beside the item (a
/// key ring and what hangs on it, a stack of coins, tickets).
class Parts {
  final _f = <String, (Facets, Surf, bool)>{};

  Facets of(String name, Surf s, {bool carrier = false}) => _f
      .putIfAbsent(name, () => (Facets(pageTexels.toDouble()), s, carrier))
      .$1;

  List<ItemPiece> pieces() => [
    for (final e in _f.entries)
      if (!e.value.$1.isEmpty)
        ItemPiece(e.key, e.value.$1.build(), e.value.$2, carrier: e.value.$3),
  ];
}

/// The min and max corners of [pieces] ([carrier]: those too).
(Vector3, Vector3) piecesBounds(
  List<ItemPiece> pieces, {
  bool carrier = false,
}) {
  final lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
  for (final p in pieces) {
    if (p.carrier && !carrier) continue;
    final b = p.mesh.bounds;
    lo.x = math.min(lo.x, b[0] + p.position.x);
    lo.y = math.min(lo.y, b[1] + p.position.y);
    lo.z = math.min(lo.z, b[2] + p.position.z);
    hi.x = math.max(hi.x, b[3] + p.position.x);
    hi.y = math.max(hi.y, b[4] + p.position.y);
    hi.z = math.max(hi.z, b[5] + p.position.z);
  }
  if (lo.x > hi.x) return (Vector3.zero(), Vector3.zero());
  return (lo, hi);
}

/// The usual shots of an item in [lo]..[hi] (with what is beside it:
/// [allLo]..[allHi]); [detail] and [end]: close-ups (target, span) for
/// the pages that show a face or an end ("label" and "cap").
Map<String, ItemShot> shotsOf(
  Vector3 lo,
  Vector3 hi,
  Vector3 allLo,
  Vector3 allHi, {
  required (Vector3, double) detail,
  required (Vector3, double) end,
}) {
  final mid = (lo + hi) / 2, allMid = (allLo + allHi) / 2;
  final size = hi - lo, allSize = allHi - allLo;
  final big = math.max(size.y, math.max(size.x, size.z));
  final allBig = math.max(allSize.y, math.max(allSize.x, allSize.z));
  return {
    'full': ItemShot(allMid, allBig * 1.2, -0.28, 0.55),
    'item': ItemShot(mid, big * 1.15, -0.22, 0.5),
    'front': ItemShot(mid, big * 1.12, -0.05, 0),
    'label': ItemShot(detail.$1, detail.$2, -0.08, 0.15),
    'cap': ItemShot(end.$1, end.$2, -0.4, 0.6),
    'inside': ItemShot(mid, big * 1.0, -0.12, 0.3),
    'top': ItemShot(mid, big * 1.15, -1.2, 0.4),
    'back': ItemShot(mid, big * 1.12, -0.1, math.pi),
  };
}

/// The model of [d] from [pieces] and its texture [page].
ItemModel assemble({
  required GameItemDesign d,
  required FacetLook look,
  required List<ItemPiece> pieces,
  required Uint32List page,
  int? pageSize,
  bool realistic = false,
  required ItemInfo info,
  required Map<String, ItemShot> shots,
  Clear? clearBody,
  String clarity = 'opaque',
}) => ItemModel(
  design: d,
  look: look,
  pieces: pieces,
  page: page,
  pageSize: pageSize ?? pageTexels * look.textureScale,
  realistic: realistic,
  info: info,
  shots: shots,
  room: null,
  placing: Placing.none,
  clearBody: clearBody,
  clarity: clarity,
  frosted: false,
);

/// A planar map of local x, y in [x0]..[x1], [y0]..[y1] onto [t].
UvMap planarXY(Tex t, double x0, double x1, double y0, double y1) =>
    (p) => t.at((p.x - x0) / (x1 - x0), (y1 - p.y) / (y1 - y0));

/// [page] premultiplied (for engine3d), returned.
Uint32List premultiplied(Uint32List page) {
  premultiply(page);
  return page;
}
