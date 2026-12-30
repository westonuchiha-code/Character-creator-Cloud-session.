/// Items made in the Item Creator, placed in a room like the catalogue's
/// objects. A placed item keeps its whole design ([PlacedObject.item]),
/// so a room carries its items with it (saved, loaded, exported); it is
/// rebuilt with item_kit (any family) wherever the room is built.
///
/// Its type says its footprint and height: `item-<w>x<d>-<cm>`
/// ([itemObjectType]), so the room's rules (where it fits, what it stands
/// on) treat it as any small object: it goes on the floor or on a
/// surface (a table, a desk, a shelf top).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:item_kit/item_kit.dart';

import 'build.dart' show RoomPart, roomSortGroupOf, roomSortSlack;
import 'catalogue.dart';
import 'design.dart';
import 'realistic_pictures.dart';

/// The start of every item type's id.
const itemTypePrefix = 'item-';

/// Whether [type] is a placed item's.
bool isItemType(String type) => type.startsWith(itemTypePrefix);

final _types = <String, RoomObjectType>{};

/// The object type an item type id stands for (null: not an item's):
/// `item-<w>x<d>-<cm>`, [w] by [d] cells, [cm] centimetres tall. It has
/// no blocks of its own (the item is built from its design).
RoomObjectType? itemObjectType(String id) {
  if (!isItemType(id)) return null;
  final cached = _types[id];
  if (cached != null) return cached;
  final m = RegExp(r'^item-(\d+)x(\d+)-(\d+)$').firstMatch(id);
  if (m == null) return null;
  final w = int.parse(m[1]!), d = int.parse(m[2]!), cm = int.parse(m[3]!);
  if (w < 1 || d < 1 || w > 8 || d > 8 || cm < 1) return null;
  return _types[id] = RoomObjectType(
    id,
    'Item',
    'Items',
    w,
    d,
    cm / 100,
    (_) {},
    small: true,
  );
}

/// The design in [json] (an item's JSON), made whole (null: not an item).
GameItemDesign? roomItemDesign(Map<String, Object?>? json) {
  if (json == null) return null;
  try {
    return ItemKit.repair(GameItemDesign.fromJson(json));
  } on FormatException {
    return null;
  } on TypeError {
    return null;
  }
}

final _models = <String, ItemModel>{};

/// [json]'s item built in [look] (kept: the room is built again on every
/// change; the last few items stay ready). Null: not an item.
ItemModel? roomItemModel(
  Map<String, Object?>? json, {
  FacetLook look = FacetLook.ps1,
}) {
  final d = roomItemDesign(json);
  if (d == null) return null;
  final key = '${look.name}|${jsonEncode(json)}';
  final hit = _models.remove(key);
  if (hit != null) return _models[key] = hit;
  final m = buildItemModel(d, look);
  _models[key] = m;
  while (_models.length > 48) {
    _models.remove(_models.keys.first);
  }
  return m;
}

/// [m] in the realistic look: its page's colours ([realisticPage]) and its
/// pieces' light smoothed round ([softLight]); shapes, places, game data
/// as they are.
ItemModel realisticItem(ItemModel m) => m.realistic
    ? m
    : _real[m] ??= ItemModel(
        design: m.design,
        look: m.look,
        pieces: m.pieces,
        page: realisticPage(m.page),
        pageSize: m.pageSize,
        info: m.info,
        shots: m.shots,
        room: m.room,
        placing: m.placing,
        clearBody: m.clearBody,
        clarity: m.clarity,
        frosted: m.frosted,
      );
final _real = Expando<ItemModel>('an item in the realistic look');

/// Where each of [m]'s pieces sits and how it is turned, in the item's
/// own space (as the Item Creator shows it, still).
(Vector3, Quaternion?) _pose(ItemModel m, ItemPiece p) {
  final pl = m.placing;
  return switch (p.motion) {
    Motion.none => (p.position.clone(), null),
    Motion.smoke => (pl.offset.clone(), pl.rotation),
    _ => (pl.apply(p.position), null),
  };
}

/// [m]'s box as shown (carton or opener included): min and max corners.
(Vector3, Vector3) _box(ItemModel m) {
  final lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
  for (final p in m.pieces) {
    final pos = p.mesh.positions;
    if (pos.isEmpty) continue;
    final (at, q) = _pose(m, p);
    // (A piece turned on its own, a chest's lid open: as its node turns.)
    final turn = q == null ? p.rotation?.asRotationMatrix() : null;
    for (var i = 0; i + 2 < pos.length; i += 3) {
      var v = Vector3(pos[i], pos[i + 1], pos[i + 2]);
      if (q != null) v = q.rotated(v);
      if (turn != null) v = turn.transformed(v);
      v += at;
      lo.setValues(
        math.min(lo.x, v.x),
        math.min(lo.y, v.y),
        math.min(lo.z, v.z),
      );
      hi.setValues(
        math.max(hi.x, v.x),
        math.max(hi.y, v.y),
        math.max(hi.z, v.z),
      );
    }
  }
  if (lo.x > hi.x) return (Vector3.zero(), Vector3.zero());
  return (lo, hi);
}

/// The type id for [json]'s item: its footprint in cells (at least one)
/// and its height (null: not an item).
String? itemTypeFor(Map<String, Object?>? json) {
  final m = roomItemModel(json);
  if (m == null) return null;
  final (lo, hi) = _box(m);
  int cells(double metres) =>
      math.max(1, (metres / RoomDesign.cell - 0.02).ceil());
  final cm = math.max(1, ((hi.y - lo.y) * 100).ceil());
  return '$itemTypePrefix${cells(hi.x - lo.x)}x${cells(hi.z - lo.z)}-$cm';
}

/// The materials of an item's pieces in a room: `item.<how>:<object id>`
/// (`how`: the piece's [Surf]).
String itemMaterial(Surf s, String objectId) => 'item.${s.name}:$objectId';

/// The object id and [Surf] of an item material (null: not one).
(String, Surf)? itemMaterialOf(String material) {
  if (!material.startsWith('item.')) return null;
  final at = material.indexOf(':');
  if (at < 0) return null;
  final how = material.substring(5, at);
  for (final s in Surf.values) {
    if (s.name == how) return (material.substring(at + 1), s);
  }
  return null;
}

/// Placed item [o] (built as [m]) as a room part: its pieces standing on
/// y = 0, the middle of its box over the origin, facing +z; its extras
/// say what it is (and carry its design, so a game or the Creator can
/// load it back).
/// ([shade]: its colours times this, in a room with less light of its own
/// ([RoomLamps.daylight]): an item's light is in its page, so nothing
/// else would dim it.)
RoomPart roomItemPart(
  PlacedObject o,
  RoomObjectType t,
  ItemModel m, {
  int? shade,
}) {
  Mesh dimmed(Mesh m) {
    if (shade == null) return m;
    int by(int c) {
      int ch(int s) => (c >> s & 255) * (shade >> s & 255) ~/ 255;
      return c & 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
    }

    return Mesh(
      positions: m.positions,
      normals: m.normals,
      uvs: m.uvs,
      indices: m.indices,
      sortOffsets: m.sortOffsets,
      colors: Uint32List.fromList([
        for (var i = 0; i < m.vertexCount; i++) by(m.colors?[i] ?? 0xFFFFFFFF),
      ]),
    );
  }

  final (lo, hi) = _box(m);
  final shift = Vector3(-(lo.x + hi.x) / 2, -lo.y, -(lo.z + hi.z) / 2);
  final (w, d) = t.footprint(o.turn);
  return RoomPart(
    'obj_${o.id}',
    children: [
      for (final p in m.pieces)
        if (p.mesh.indices.isNotEmpty)
          () {
            final (at, q) = _pose(m, p);
            return RoomPart(
              p.name,
              mesh: itemClear(m, p.surf) == null ? dimmed(p.mesh) : p.mesh,
              material: itemMaterial(p.surf, o.id),
              position: at + shift,
              rotation: q ?? p.rotation,
            );
          }(),
    ],
    extras: {
      'object': 'item',
      'id': o.id,
      'label': m.design.name,
      'family': m.design.family,
      'cell': [o.x, o.z],
      'footprint': [w, d],
      'turn': o.turn,
      'standsOn': o.on,
      'tags': const <String>[],
      'item': o.item,
      // (What a game needs of it: a chest's lid and where its loot goes,
      // a key's grip; points in the item's own space, which sits at
      // [itemOrigin] in this node.)
      'game': itemGameJson(m),
      'itemOrigin': [for (final v in shift.storage) (v * 1e4).round() / 1e4],
    },
  );
}

/// An item's surfaces in a scene, as the Item Creator draws it: its page
/// on every one, the light already in its colours (unlit), clear glass,
/// liquid and smoke see-through.
Map<Surf, Surface> itemSurfaces(ItemModel m, ui.Image page) {
  final fogged = !m.seeThrough;
  final solid = Surface(
    texture: page,
    lit: false,
    fogged: fogged,
    name: 'item',
  );
  final body = itemClear(m, Surf.body), lc = itemClear(m, Surf.liquid);
  return {
    Surf.solid: solid,
    Surf.body: body == null
        ? solid
        : Surface(texture: page, lit: false, clear: body, name: 'item body'),
    Surf.liquid: lc == null
        ? solid
        : Surface(texture: page, lit: false, clear: lc, name: 'item liquid'),
    Surf.smoke: Surface(
      texture: page,
      lit: false,
      clear: itemClear(m, Surf.smoke),
      doubleSided: true,
      name: 'item smoke',
    ),
    Surf.gem: Surface(
      texture: page,
      lit: false,
      clear: itemClear(m, Surf.gem),
      name: 'item gem',
    ),
  };
}

/// An item [o] on its own (the one in hand), built as the room builds
/// it: its node, standing on y = 0, facing +z, and its page (release it
/// with `releaseImage` when the node is gone). Null: not an item.
/// [realistic]: in the realistic look, as its room is.
Future<(Node, ui.Image)?> itemObjectNode(
  PlacedObject o, {
  bool realistic = false,
}) async {
  final t = itemObjectType(o.type);
  final own = roomItemModel(o.item);
  if (t == null || own == null) return null;
  final m = realistic ? realisticItem(own) : own;
  final part = roomItemPart(o.copyWith(turn: 0), t, m);
  final page = await imageFromArgb(m.page, m.pageSize, m.pageSize);
  final surfaces = itemSurfaces(m, page);
  Node make(RoomPart p) => Node(
    name: p.name,
    mesh: p.mesh == null || !realistic ? p.mesh : softLight(p.mesh!),
    material: p.mesh == null ? null : surfaces[itemMaterialOf(p.material)?.$2],
    position: p.position.clone(),
    rotation: Quaternion.copy(p.rotation),
    sortGroup: roomSortGroupOf(0),
    sortSlack: roomSortSlack,
    children: [for (final c in p.children) make(c)],
  );
  return (make(part), page);
}
