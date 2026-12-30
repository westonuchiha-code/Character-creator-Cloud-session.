/// A room's logic, as the Room Creator edits it: what state each thing
/// (an object or a door) is in, the links from objects to other things
/// (a switch to a lamp, a key to a chest), what containers hold and what
/// readable things say. Each change is a new [RoomDesign]; a game reads
/// it all from the .room.json or the .glb's extras (EXPORTS.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import 'catalogue.dart';
import 'design.dart';
import 'rules.dart';

/// The states thing [id] (an object or a door) can be in (none: it has
/// no state).
List<String> statesOf(RoomDesign d, String id) {
  final o = d.object(id);
  if (o != null) return roomObjectType(o.type)?.tags.states ?? const [];
  return d.opening(id)?.states ?? const [];
}

/// The state thing [id] is in (null: it has none).
String? valueOf(RoomDesign d, String id) =>
    d.object(id)?.value ?? d.opening(id)?.value;

/// [d] with thing [id] in state [v] (unchanged if it cannot be).
RoomDesign withValue(RoomDesign d, String id, String v) {
  if (!statesOf(d, id).contains(v)) return d;
  final o = d.object(id);
  if (o != null) return d.withObject(o.withValue(v));
  final w = d.opening(id);
  return w == null ? d : d.withOpening(w.withValue(v));
}

/// Whether thing [id] can be a link's target (it has states to change).
bool linkable(RoomDesign d, String id) =>
    linkActionsFor(statesOf(d, id)).isNotEmpty;

/// The action a new link from [from] to [target] starts with: a key
/// unlocks, anything else toggles.
String startAction(RoomDesign d, PlacedObject from, String target) {
  final acts = linkActionsFor(statesOf(d, target));
  final key = roomObjectType(from.type)?.tags.trigger == 'key';
  if (key && acts.contains('unlock')) return 'unlock';
  return acts.isEmpty ? 'toggle' : acts.first;
}

/// [d] with a link from object [from] to thing [target], or with the
/// link taken off if there is one; or why not.
(RoomDesign?, String?) toggleLink(RoomDesign d, String from, String target) {
  final o = d.object(from);
  if (o == null) return (null, 'Pick an object to link from first');
  if (from == target) return (null, 'It cannot link to itself');
  if (o.linkTo(target) != null) return (unlink(d, from, target), null);
  if (!linkable(d, target)) {
    return (null, 'That has nothing to switch, open or lock');
  }
  if (o.links.length >= PlacedObject.maxLinks) {
    return (null, 'At most ${PlacedObject.maxLinks} links from one thing');
  }
  final l = RoomLink(target, startAction(d, o, target));
  return (d.withObject(o.copyWith(links: [...o.links, l])), null);
}

/// [d] without the link from [from] to [target].
RoomDesign unlink(RoomDesign d, String from, String target) {
  final o = d.object(from);
  if (o == null) return d;
  return d.withObject(
    o.copyWith(
      links: [
        for (final l in o.links)
          if (l.target != target) l,
      ],
    ),
  );
}

/// [d] with the link from [from] to [target] doing [action].
RoomDesign setLinkAction(
  RoomDesign d,
  String from,
  String target,
  String action,
) {
  final o = d.object(from);
  if (o == null || !linkActionsFor(statesOf(d, target)).contains(action)) {
    return d;
  }
  return d.withObject(
    o.copyWith(
      links: [
        for (final l in o.links) l.target == target ? l.withAction(action) : l,
      ],
    ),
  );
}

/// [d] with [incoming] links (each with the id of the object it is from)
/// put back where both ends are in the room: a thing picked up and put
/// down again keeps the links to it.
RoomDesign restoreLinks(RoomDesign d, List<(String, RoomLink)> incoming) {
  var out = d;
  for (final (from, l) in incoming) {
    final o = out.object(from);
    if (o == null || o.linkTo(l.target) != null) continue;
    if (out.object(l.target) == null && out.opening(l.target) == null) {
      continue;
    }
    out = out.withObject(o.copyWith(links: [...o.links, l]));
  }
  return out;
}

/// Whether object [id] can hold contents, and whether it has text.
bool holdsContents(RoomDesign d, String id) =>
    roomObjectType(d.object(id)?.type ?? '')?.tags.holds ?? false;
bool isReadable(RoomDesign d, String id) =>
    roomObjectType(d.object(id)?.type ?? '')?.tags.readable != null;

/// [d] with [item] put in object [id] (one more of it if it is in there
/// already), or why not.
(RoomDesign?, String?) addItem(RoomDesign d, String id, RoomItem item) {
  final o = d.object(id);
  if (o == null || !holdsContents(d, id)) return (null, 'That holds nothing');
  final had = o.contents.where((c) => c.id == item.id).firstOrNull;
  if (had != null) {
    return (setItemCount(d, id, item.id, had.count + item.count), null);
  }
  if (o.contents.length >= RoomItem.maxItems) {
    return (null, 'It is full (${RoomItem.maxItems} kinds of thing)');
  }
  return (d.withObject(o.copyWith(contents: [...o.contents, item])), null);
}

/// [d] with [n] of item [itemId] in object [id].
RoomDesign setItemCount(RoomDesign d, String id, String itemId, int n) {
  final o = d.object(id);
  if (o == null) return d;
  return d.withObject(
    o.copyWith(
      contents: [
        for (final c in o.contents) c.id == itemId ? c.withCount(n) : c,
      ],
    ),
  );
}

/// [d] with item [itemId] taken out of object [id].
RoomDesign removeItem(RoomDesign d, String id, String itemId) {
  final o = d.object(id);
  if (o == null) return d;
  return d.withObject(
    o.copyWith(
      contents: [
        for (final c in o.contents)
          if (c.id != itemId) c,
      ],
    ),
  );
}

/// [d] with readable object [id] saying [text] (empty: nothing).
RoomDesign setText(RoomDesign d, String id, String? text) {
  final o = d.object(id);
  if (o == null || !isReadable(d, id)) return d;
  final t = text?.trim() ?? '';
  final s = t.isEmpty
      ? null
      : t.substring(0, t.length.clamp(0, PlacedObject.maxText));
  return d.withObject(o.copyWith(text: () => s));
}

/// The things the Contents grid offers (the owner can type any other).
const itemPresets = [
  'Coins',
  'Key',
  'Potion',
  'Snack',
  'Soda',
  'Battery',
  'Tape',
  'Spray can',
  'Map',
  'Gem',
  'Letter',
  'Floppy disk',
];

/// Where a link to or from thing [id] ends (room space, metres): just
/// over an object's top (a wall thing's, out from its wall; under a
/// ceiling thing), under a door's head; null: not in the room.
Vector3? logicAnchor(RoomDesign d, String id) {
  final o = d.object(id);
  if (o != null) {
    final t = roomObjectType(o.type);
    final (x, y, z, a) = objectPlacement(d, o);
    if (t == null) return Vector3(x, y, z);
    return switch (t.mount) {
      RoomMount.floor => Vector3(x, y + t.height + 0.04, z),
      RoomMount.wall => Vector3(
        x + math.sin(a) * 0.12,
        y + t.height - 0.04,
        z + math.cos(a) * 0.12,
      ),
      RoomMount.ceiling => Vector3(x, d.height - t.height - 0.04, z),
    };
  }
  final w = d.opening(id);
  if (w == null) return null;
  final cells = openingCells(d, w);
  if (cells.isEmpty) return null;
  var (sx, sz) = (0.0, 0.0);
  for (final (cx, cz) in cells) {
    final (x, z) = d.cellCentre(cx, cz);
    sx += x;
    sz += z;
  }
  final (nx, nz) = w.wall.inward;
  const back = RoomDesign.cell / 2;
  return Vector3(
    sx / cells.length - nx * back,
    d.floorOf(w) + w.top - 0.2,
    sz / cells.length - nz * back,
  );
}
