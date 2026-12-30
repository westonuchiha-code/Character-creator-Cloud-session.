/// Builds a plain item (`plain_items.dart`) resting on Y = 0, its front
/// toward +Z: the kind's own builder makes its pieces and paints its page
/// as it goes ([PlainBuild]); what a game is told is the same for every
/// kind (what it is, what it is used as, its colourway, wear, how it
/// rests, where a hand holds it).
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'carried.dart';
import 'design.dart';
import 'geometry.dart';
import 'kit_build.dart';
import 'model.dart';
import 'paint.dart';
import 'plain_ammo.dart';
import 'plain_bombs.dart';
import 'plain_cures.dart';
import 'plain_drops.dart';
import 'plain_food.dart';
import 'plain_icons.dart';
import 'plain_items.dart';
import 'plain_materials.dart';
import 'plain_keyitems.dart';
import 'plain_junk.dart';
import 'plain_papers.dart';
import 'plain_pickups.dart';
import 'plain_real_pickups.dart';
import 'plain_scrap.dart';
import 'plain_street.dart';
import 'plain_supplies.dart';
import 'plain_trinkets.dart';
import 'soft_paint.dart';

/// A plain item being built.
class PlainBuild {
  PlainBuild(this.design, this.kind, this.way, this.wear, this.seed)
    : page = PlainPage(wear, seed);
  final GameItemDesign design;
  final PlainKind kind;
  final PlainWay way;
  final double wear;
  final int seed;
  final PlainPage page;
  final parts = Parts();

  /// The page of a kind made for the realistic characters
  /// ([PlainKind.realistic]; the others paint [page]).
  late final soft = SoftPage(wear, seed);

  /// The colourway's colours, in the kind's own order.
  List<int> get c => way.c;
  bool get clear => way.clear;

  /// The item's solid parts.
  Facets get s => parts.of('item', Surf.solid);

  /// Its shell: clear in a clear colourway ([shellLook]), else solid.
  Facets get shell => parts.of('shell', Surf.body);

  /// A liquid in it (see-through by [clarity]).
  Facets get liquid => parts.of('liquid', Surf.liquid);

  /// What is inside a shell.
  Facets get inside => parts.of('inside', Surf.solid);

  /// Coloured see-through plastic: more of its own colour than
  /// [Clear.plastic], so amber stays amber over any ground.
  static const tinted = Clear(tint: 0.85, cover: 0.34, edge: 0.4, shine: 0.5);

  Clear? shellLook;
  String clarity = 'opaque';

  /// Where a hand holds it (null: its middle) and how thick it is there.
  Vector3? hold;
  double? holdRadius;

  /// Where a mouth holds it, for what can be carried in one: the point
  /// that goes to the lips, and how far its other end hangs down
  /// (radians). A point at its +Z end: it is held turned round.
  (Vector3, double)? bite;
  final points = <String, Vector3>{};
  final game = <String, Object?>{};

  Tex mat(
    String kind,
    int color, {
    int w = 24,
    int h = 24,
    String edge = 'all',
  }) => page.mat(kind, color, w: w, h: h, edge: edge);

  Tex art(
    String kind,
    int color,
    int w,
    int h,
    void Function(PlainArt a) draw, {
    String edge = 'all',
    double wearK = 1,
  }) => page.art(kind, color, w, h, draw: draw, edge: edge, wearK: wearK);
}

typedef PlainBuilder = void Function(PlainBuild b);

final Map<String, PlainBuilder> _builders = {
  ...cureBuilders,
  ...supplyBuilders,
  ...keyItemBuilders,
  ...paperBuilders,
  ...carriedBuilders,
  ...scrapBuilders,
  ...junkBuilders,
  ...streetBuilders,
  ...dropBuilders,
  ...foodBuilders,
  ...materialBuilders,
  ...trinketBuilders,
  ...ammoBuilders,
  ...bombBuilders,
  ...pickupBuilders,
  ...realPickupBuilders,
};

/// [d] (a plain item) as a model.
ItemModel buildPlain(GameItemDesign d, FacetLook look) {
  final kind = plainKindIn(d), way = plainWayIn(d);
  final wear = plainWearIn(d);
  final b = PlainBuild(
    d,
    kind,
    way,
    wear,
    11 + plainKinds.indexOf(kind) * 31 + kind.ways.indexOf(way) * 7,
  );
  _builders[kind.id]!(b);
  var pieces = b.parts.pieces();
  final (lo, hi) = piecesBounds(pieces);
  if (kind.realistic) {
    pieces = [
      for (final p in pieces)
        ItemPiece(p.name, softened(p.mesh, lo.y, hi.y), p.surf),
    ];
  }
  final mid = (lo + hi) / 2, size = hi - lo;
  final big = math.max(size.x, math.max(size.y, size.z));
  final flat = size.y < 0.6 * math.max(size.x, size.z);
  final shots = {
    ...shotsOf(lo, hi, lo, hi, detail: (mid, big * 0.7), end: (mid, big * 1.1)),
    if (flat) ...{
      // (Lying flat, it is seen from above, as it sits on a table.)
      'item': ItemShot(mid, big * 1.15, -0.8, 0.4),
      'full': ItemShot(mid, big * 1.2, -0.8, 0.4),
      'label': ItemShot(mid, big * 0.8, -1.1, 0.15),
    },
  };
  final info = ItemInfo(
    family: d.family,
    material: kind.material,
    hold: b.hold ?? mid,
    holdRadius: b.holdRadius ?? math.min(size.x, size.z) / 2,
    bounds: (lo, hi),
    icon: plainIcons[kind.id],
    bite: b.bite,
    points: {
      'top': Vector3(mid.x, hi.y, mid.z),
      'bottom': Vector3(mid.x, lo.y, mid.z),
      'middle': mid,
      ...b.points,
    },
    game: {
      // (Not `kind`: that is the file's own, 'item'.)
      'thing': kind.id,
      'use': kind.use,
      'colourway': way.id,
      'clear': way.clear,
      'wear': (wear * 100).round() / 100,
      'restsOn': kind.rests,
      'quality': ?plainQuality[kind.id]?[way.id],
      // (Suggestions a game may ignore: prices and effects are its own.)
      'suggest': {
        'role': plainRoleOf(kind),
        'rarity': plainRarityOf(kind),
        'rarityName': plainRarityNames[plainRarityOf(kind) - 1],
        'droppedBy': kind.from,
      },
      ...?ammoFacts[kind.id]?.toJson(),
      ...?bombFacts[kind.id]?.toJson(),
      ...b.game,
      'pickup': ?pickupFacts[kind.id]?.toJson(
        lo: lo,
        hi: hi,
        lit: [
          for (final p in pieces)
            if (p.name == 'glow') p.name,
        ],
      ),
    },
  );
  return assemble(
    d: d,
    look: look,
    pieces: pieces,
    page: kind.realistic
        ? b.soft.finish()
        : premultiplied(b.page.finish(look.textureScale)),
    pageSize: kind.realistic ? softPageSize : null,
    realistic: kind.realistic,
    info: info,
    shots: shots,
    clearBody: b.shellLook,
    clarity: b.clarity,
  );
}
