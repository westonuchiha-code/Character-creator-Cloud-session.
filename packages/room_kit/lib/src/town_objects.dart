/// Town interiors (master list step 11): the shop's, the mall's and the
/// arcade's objects, as plain Room Creator models with colourways
/// ([townSlots], [townColourways]: colourways.dart reads them).
///
/// Each is built after the Photo World references the owner's photos
/// were modelled from (westonuchiha-code/Photo-game, src/models: the
/// grocery's shelving, coolers and checkout, the indoor mall passage's
/// wire magazine rack, the underground mall and the Pixel Den arcade),
/// at their true sizes, in our own shapes: no brand, no lettering. Paint,
/// steel, paper and plastic are the owner's photo tiles tinted by the
/// part's colour, so a colourway keeps the grain.
///
/// Blocks are boxes where they can be (the room's merge carves what lies
/// inside another box); layers stand at least 2 mm apart and nothing
/// crosses (docs/MODEL_RULES.md). Front is +z.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgP, agLathe;
import 'build.dart' show lookCount;
import 'catalogue.dart';
import 'colourways.dart';
import 'photo_tiles.dart' show photoTexId;

part 'town_arcade.dart';
part 'town_mall.dart';
part 'town_shop.dart';

// ------------------------------------------------------------- helpers

/// Photo tile [id]'s texture and its repeat (40 texels a metre).
String _twPh(String id) => photoTexId(id);
TexMap _twMap(String id) {
  final s = const {'paper': 0.8, 'board': 0.8}[id] ?? 0.4;
  return TexMap(s, s);
}

/// A box of photo tile [ph] (none: plain), cut into pieces no more than
/// 0.3 m across and up when [cut] (no long face sorts against a small
/// one; the room's merge carves the faces they share).
void _tb(
  ShapeKit k,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z, {
  String? ph,
  bool cut = false,
  String group = 'body',
  double turnX = 0,
  double turnY = 0,
}) {
  final nx = cut ? math.max(1, (w / 0.3).ceil()) : 1;
  final ny = cut ? math.max(1, (h / 0.3).ceil()) : 1;
  final base = ph == null ? null : _twMap(ph);
  for (var i = 0; i < nx; i++) {
    for (var j = 0; j < ny; j++) {
      final ox = -w / 2 + w * (i + 0.5) / nx;
      final oy = -h / 2 + h * (j + 0.5) / ny;
      k.box(
        w / nx,
        h / ny,
        d,
        c,
        x + ox,
        y + oy,
        z,
        tex: ph == null ? null : _twPh(ph),
        map: base == null
            ? null
            : TexMap(base.metresU, base.metresV, u0: -ox, v0: -oy),
        group: group,
        turnX: turnX,
        turnY: turnY,
      );
    }
  }
}

// ------------------------------------------------------------- stock

/// What a shelf holds: real catalogue objects (the same models, in one of
/// their colourways and looks), each a node of its own in the room and
/// its .glb, `<object id>_stock<n>_<type id>`, at its spot (the node's
/// pivot), so a game can tell which object sits where ([townStockOf]).
class TownStock {
  const TownStock(this.type, this.at, {this.colourway, this.look = 0});

  /// The catalogue object's id ([roomObjectType]).
  final String type;

  /// Where its bottom middle stands, in the shelf's own space.
  final Vector3 at;
  final String? colourway;
  final int look;
}

/// The stock of town object [id]: each object on it, in node order (the
/// n of `stock<n>_<type>`). Empty: nothing on it.
List<TownStock> townStockOf(String id) {
  final t = roomObjectType(id);
  if (t == null || !t.id.startsWith('tw')) return const [];
  final k = t.shape();
  return [
    for (final e in k.moving.entries)
      if (e.value.info['stock'] case final String type)
        TownStock(
          type,
          e.value.pivot,
          colourway: e.value.info['colourway'] as String?,
          look: e.value.info['look'] as int? ?? 0,
        ),
  ];
}

/// A stocked object's parts (its colourway and look; its own space) and
/// their bounds (min x, y, z, max x, y, z): made once each.
final _stockCache = <String, (List<ShapePart>, List<double>)>{};

(List<ShapePart>, List<double>) _stockParts(String type, String? way, int l) =>
    _stockCache['$type/$way/$l'] ??= () {
      final t = roomObjectType(type)!;
      final k = colouredShape(t, way);
      final out = <ShapePart>[];
      for (final p in k.parts) {
        if (p.inLooks != null && !p.inLooks!.contains(l)) continue;
        if (p.inStates != null) continue;
        final tex = l == 0
            ? p.tex
            : l == 1
            ? p.altTex ?? p.tex
            : (p.lookTex != null && p.lookTex!.length > l - 2
                  ? p.lookTex![l - 2]
                  : p.tex);
        // (A moving part's place is its pivot: it stays shut on a shelf.)
        out.add(
          ShapePart(
            p.group == 'clear' || p.clear ? 'clear' : 'stock',
            p.mesh,
            p.colour,
            p.transform,
            half: p.half,
            tex: tex,
            map: p.map,
          ),
        );
      }
      final b = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9];
      for (final p in out) {
        final pos = p.mesh.positions;
        for (var i = 0; i < pos.length; i += 3) {
          final v = p.transform.transform3(
            Vector3(pos[i], pos[i + 1], pos[i + 2]),
          );
          for (var a = 0; a < 3; a++) {
            b[a] = math.min(b[a], v[a]);
            b[a + 3] = math.max(b[a + 3], v[a]);
          }
        }
      }
      return (out, b);
    }();

/// The bounds of [type] (its colourway [way], look [look]) turned by
/// [turn]: (width x, height, depth z).
(double, double, double) _stockSize(
  String type, {
  String? way,
  int look = 0,
  Matrix4? turn,
}) {
  final (parts, b) = _stockParts(type, way, look);
  if (turn == null) return (b[3] - b[0], b[4] - b[1], b[5] - b[2]);
  final r = _turnedBounds(parts, turn);
  return (r[3] - r[0], r[4] - r[1], r[5] - r[2]);
}

List<double> _turnedBounds(List<ShapePart> parts, Matrix4 turn) {
  final b = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9];
  for (final p in parts) {
    final m = turn * p.transform;
    final pos = p.mesh.positions;
    for (var i = 0; i < pos.length; i += 3) {
      final v = m.transform3(Vector3(pos[i], pos[i + 1], pos[i + 2]));
      for (var a = 0; a < 3; a++) {
        b[a] = math.min(b[a], v[a]);
        b[a + 3] = math.max(b[a + 3], v[a]);
      }
    }
  }
  return b;
}

/// Puts catalogue object [type] (colourway [way], look [look]) on [k]:
/// turned by [turn] (about its own middle), its bottom middle at ([x],
/// [y], [z]). Colours the shelf's own slots use ([avoid]) are moved a
/// step, so the shelf's colourway never paints its stock.
void _stock(
  ShapeKit k,
  String type,
  double x,
  double y,
  double z, {
  String? way,
  int look = 0,
  Matrix4? turn,
  Set<int> avoid = const {},
}) {
  final (parts, _) = _stockParts(type, way, look);
  final r = turn ?? Matrix4.identity();
  final b = _turnedBounds(parts, r);
  final at = Vector3(x, y, z);
  final shift = Matrix4.translation(
    Vector3(x - (b[0] + b[3]) / 2, y - b[1], z - (b[2] + b[5]) / 2),
  );
  final n = k.moving.keys.where((g) => g.startsWith('stock')).length;
  final g = 'stock${n}_$type';
  k.movable(
    g,
    Movable(
      at,
      info: {'stock': type, 'colourway': ?way, if (look != 0) 'look': look},
    ),
  );
  for (final p in parts) {
    var c = p.colour;
    while (avoid.contains(c)) {
      c = (c & 0xFFFFFF00) | ((c & 0xFF) ^ 1);
    }
    k.parts.add(
      ShapePart(
        p.group == 'clear' || p.clear ? 'clear' : g,
        p.mesh,
        c,
        shift * r * p.transform,
        half: p.half,
        tex: p.tex,
        map: p.map,
      ),
    );
  }
}

/// [type]'s solid colourways (the original first) and its number of
/// looks. (Clear plastic stays off the shelves for now: a stocked
/// object's node cannot carry the clear material, and one clear node
/// shared by all of them does not sort.)
List<String?> _waysOf(String type) => [
  for (final w in colourwaysOf(roomObjectType(type)!))
    if (!w.isClear) w.isOriginal ? null : w.id,
];
int _looksOf(String type) => lookCount(roomObjectType(type)!);

/// An object's own colour in each slot it has.
class _TwCols {
  const _TwCols({required this.body, this.trim, this.accent, this.metal});
  final int body;
  final int? trim, accent, metal;
  Map<String, int> get bySlot => {
    'body': body,
    'trim': ?trim,
    'accent': ?accent,
    'metal': ?metal,
  };
}

RoomColourway _twWay(
  String id,
  String label, {
  required int body,
  int? trim,
  int? accent,
  int? metal,
  bool muted = false,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
  muted: muted,
);

// ------------------------------------------------------------- registry

/// Every town interior object, batch by batch.
final townObjects = <RoomObjectType>[
  ...townShopObjects,
  ...townMallObjects,
  ...townArcadeObjects,
];

final _twColsOf = <String, _TwCols>{..._shopCols, ..._mallCols, ..._arcadeCols};

/// Each model's colour slots: every part painted in a slot's colour
/// takes the colourway's (stock, glass and screens keep their own).
final townSlots = <String, List<ColourSlot>>{
  for (final e in _twColsOf.entries)
    e.key: [
      for (final s in colourSlots)
        if (e.value.bySlot[s] case final c?) ColourSlot(s, [c]),
    ],
};

/// The colourways after each model's own look: bold pairings and era
/// palettes, one muted each.
final townColourways = <String, List<RoomColourway>>{
  ..._shopWays,
  ..._mallWays,
  ..._arcadeWays,
};
