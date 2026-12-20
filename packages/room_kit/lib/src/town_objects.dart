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

import 'catalogue.dart';
import 'colourways.dart';
import 'photo_tiles.dart' show photoTexId;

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

/// A small repeatable random (the same stock every time).
class _TwRand {
  _TwRand(this._s);
  int _s;
  double next() {
    _s = (_s * 1664525 + 1013904223) & 0xFFFFFFFF;
    return _s / 4294967296;
  }
}

/// An object's own colour in each slot it has.
class _TwCols {
  const _TwCols({
    required this.body,
    this.trim,
    this.accent,
    this.metal,
  });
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
final townObjects = <RoomObjectType>[...townShopObjects];

final _twColsOf = <String, _TwCols>{..._shopCols};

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
final townColourways = <String, List<RoomColourway>>{..._shopWays};
