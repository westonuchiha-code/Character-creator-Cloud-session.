// Garment pieces (equip plan, build step 2): what a character wears, each
// piece on its own (a top, a jacket, trousers, socks, shoes, a chain, a
// belt, a hat...), skinned to the character's own skeleton with its own
// small texture, so a game can put it on and take it off over the bare
// body (`bare_body.dart`). Each piece is cut by the very recipe the
// creator uses, run on this character (its body type and sliders), so
// it fits every body type and size; it says which layer it is ([layer])
// and which of the bare body's zones it covers ([EquipPiece.hides]).
//
// How a piece is cut: the character is built wearing that garment and
// underclothes otherwise (so nothing else shapes it), and the garment's
// own surface is taken: a top's torso above its hem (its own rings), its
// sleeves, its collar and tail; trousers' seat and legs where they are
// cloth (the picture differs from bare skin there), their hems and
// skirt; a shoe; a sock. Then it is set a few millimetres out off the
// body, more for each layer, so a jacket stands clear of the shirt
// under it and every garment of the skin (a game's depth buffer does
// the rest). Things worn over the clothes (chains, belts, hats, bags,
// glasses, jewellery) are cut from the character as it is dressed.
//
// The creator's own preview stays one fused body: nothing changes there.
import 'dart:convert' show jsonEncode;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Clear, Mesh, Vector3;

import 'accessories.dart';
import 'bare_body.dart';
import 'body.dart';
import 'character.dart';
import 'clear.dart' show ClearTint, clearTint;
import 'design.dart';
import 'equip_check.dart' show PosedSurface, mainJoint;
import 'fit.dart';
import 'hair.dart' show HairFit;
import 'layer.dart' show buildHemShade, buildOuterShell, buildTopExtras;
import 'mesh.dart';
import 'paint.dart';
import 'painted/smooth.dart';
import 'painter.dart';
import 'parts.dart';
import 'spec.dart';
import 'wardrobe/sweats.dart' show buildHoodOver;
import 'wardrobe/underclothes.dart'
    show underBareChest, underChestLine, underLandmarkY;

/// The slots a piece can be in: the clothes' own ([pieceTop] ...) and
/// the accessory slots' names (`PartSlot.name`: head, face, ears, neck,
/// back, waist, wrists, hands).
const pieceTop = 'top',
    pieceOuter = 'outer',
    pieceBottoms = 'bottoms',
    pieceSocks = 'socks',
    pieceFeet = 'feet';

/// The hood of a top worn under a jacket, lying over the jacket's collar
/// (owner, 2026-12-17): a piece of its own for each top with a hood
/// (`TopPart.hood`) and jacket, worn in place of the top's own hood
/// ([EquipPiece.hoodTriangles]) while that jacket is on.
const pieceHood = 'hood';

/// The accessory slots whose pieces bend with the body (a chain round the
/// neck, a belt): `mount: skin`. The others follow one joint each and go
/// on its attach point (`mount: attach`; see `equipmentNode`).
const bendingSlots = {PartSlot.neck, PartSlot.waist};

/// The accessory slots that make pieces: all but what is worn in the
/// hair itself ([PartSlot.locks]: painted on the hair, part of it).
final pieceAccessorySlots = [
  for (final s in PartSlot.accessories)
    if (s != PartSlot.locks) s,
];

/// The accessory slots whose things lie on the body or the clothes
/// (not on the head).
const _huggingSlots = {
  PartSlot.neck,
  PartSlot.wrists,
  PartSlot.hands,
  PartSlot.back,
  PartSlot.waist,
};

/// [EquipPiece.depthBias] of accessories (as the creator's: chains and
/// the like, glasses and masks, hats) and of the hair under a hat
/// ([EquipPiece.hair]).
const pieceBiasAccessory = 0.02,
    pieceBiasGear = 0.025,
    pieceBiasHat = 0.045,
    pieceBiasHair = 0.03;

/// How far (metres) a piece of each layer stands off the body: 0 skin
/// tight (socks), 1 trousers and shirts, 2 a top over the trousers, 3
/// jackets, 4 things worn over all of them (chains, belts: what of them
/// is painted on the body stands this far off; what is built is already
/// over the clothes).
const pieceLayerGap = [0.0015, 0.003, 0.0045, 0.011, 0.013];

/// How much of a zone a garment must cover for it to be all cloth there
/// (see [EquipPiece.covers]).
const fullCoverShare = 0.95;

/// How much of a zone of the bare body a garment must cover for the
/// zone to be hidden under it (see [EquipPiece.hides]).
const coverShare = 0.6;

/// Fewer cloth triangles than this in a zone a garment does not hide are
/// left out of it (see `_cover`): flecks of its paint across a seam.
const loneCloth = 3;

/// The bottoms' colours a top's torso is painted again in, to tell the
/// seat it paints from the top ([equipPiece]): colours no garment has.
const _seatProbe = 0xFF13F7A1, _seatProbeShade = 0xFF0B6E48;

/// A moving part of an [EquipPiece]: [count] of its triangles from
/// [first], turning as [mover] says about its pivot.
class EquipMover {
  const EquipMover(this.mover, this.first, this.count, {this.clear = false});
  final FacetMover mover;
  final int first, count;

  /// Whether it is see-through (its slot's tint: [EquipPiece.clearLook]).
  final bool clear;
}

/// One worn thing as a piece of its own.
class EquipPiece {
  EquipPiece({
    required this.slot,
    required this.part,
    required this.mount,
    required this.layer,
    required this.hides,
    this.covers = const [],
    this.triangleZones = const [],
    required this.mesh,
    required this.texture,
    required this.textureWidth,
    required this.textureHeight,
    this.doubleSided = false,
    this.depthBias = 0,
    this.clearTriangles = 0,
    this.clearColor = 0,
    this.hem,
    this.shadeTriangles = 0,
    this.hoodTriangles = 0,
    this.replacesTop = false,
    this.hair,
    this.clearLook,
    this.clearTextured = true,
    this.clearTint,
    this.movers = const [],
  });

  /// [pieceTop], [pieceOuter], [pieceBottoms], [pieceSocks], [pieceFeet]
  /// or an accessory slot's name.
  final String slot;
  final FacetPart part;

  /// 'skin' (bends with the body: bind it to the skeleton) or 'attach'
  /// (follows one joint: see [attachTo]).
  final String mount;

  /// Its layer: 0 socks, 1 bottoms and shoes, 2 tops (and greaves, over
  /// the bottoms: `SockPart.overBottoms`), 3 jackets, 4
  /// what is worn over everything (accessories). A higher layer goes on
  /// over a lower one (see [pieceLayerGap]).
  final int layer;

  /// The bare body's zones it covers (`bareZoneNames`): hidden while it
  /// is worn.
  final List<String> hides;

  /// The zones it covers all over with cloth: the pieces of the layers
  /// under it are hidden there too (their [triangleZones]), so a top's
  /// sleeves never come through a jacket's.
  final List<String> covers;

  /// The zone (`bareZoneNames`) each of its triangles is in, by the bone
  /// it follows and its height.
  final List<String> triangleZones;

  /// [mesh] without its triangles in [zones] (what a piece over it
  /// [covers]); [cloth]: and without its plates ([shadeTriangles]);
  /// [hood]: and without its hood ([hoodTriangles]: under a jacket).
  FacetMesh without(
    Set<String> zones, {
    bool cloth = false,
    bool hood = false,
  }) {
    final plates = mesh.mesh.triangleCount - (cloth ? shadeTriangles : 0);
    final (h0, h1) = hood ? hoodRange : (0, 0);
    return zones.isEmpty && plates == mesh.mesh.triangleCount && h1 <= h0
        ? mesh
        : _pick(
            mesh,
            (t) =>
                t < plates &&
                (t < h0 || t >= h1) &&
                !zones.contains(triangleZones[t]),
          );
  }

  /// Its triangles, skinned to the character's joints (`facetJoints`),
  /// in the bind pose; texture coordinates on [texture].
  final FacetMesh mesh;

  /// Whether its faces show from behind too (a jacket's inside, a
  /// coat's tails, jewellery), as the creator draws them.
  final bool doubleSided;

  /// How much nearer than it is it counts when drawn (metres for a
  /// head 0.265 m high: scale with the character's head), as the
  /// creator draws it: glasses over the face, a hat over the hair
  /// (`Node.depthBias`). 0 for clothes.
  final double depthBias;

  /// A see-through jacket: its first [clearTriangles] triangles are its
  /// plastic, drawn see-through in [clearColor] (ARGB, its tint) over its
  /// picture (as the creator draws it: `clearLayerLook`); the rest is its
  /// solid trim. 0: none.
  final int clearTriangles;
  final int clearColor;

  /// How its see-through triangles are drawn, as the creator draws them
  /// (`Surface.clear`): null where it has none.
  final Clear? clearLook;

  /// Whether its see-through triangles show their picture through the
  /// tint (jewellery, a glass hat, a see-through jacket), or are plain
  /// (lenses, glass plates), as the creator draws them.
  final bool clearTextured;

  /// The creator's tint of its see-through triangles ([clearColor]'s).
  final ClearTint? clearTint;

  /// Its moving parts (a propeller, dangling earrings), each a run of
  /// its triangles: written as nodes of their own at their pivots
  /// (EXPORTS.md, Moving parts), not with the rest.
  final List<EquipMover> movers;

  /// Its last [shadeTriangles] triangles are the dark plates across its
  /// hems (a top's, a skirt's: seen from below, shade where the
  /// background would show), as the creator has them; they are no
  /// cloth (facing down only).
  final int shadeTriangles;

  /// Its hood (a top's or a jacket's, `TopPart.hood`): the last
  /// [hoodTriangles] triangles before its plates ([shadeTriangles]).
  /// Under a jacket a top's hood lies over the jacket's collar: the
  /// [pieceHood] piece of the two is worn in its place, and a jacket's
  /// own hood is left off. 0: none.
  final int hoodTriangles;

  /// A jacket worn zipped (not see-through): it is worn as the top, as
  /// the creator has it, so the top under it is taken off while it is on
  /// (all of it but its hood, which lies over the jacket's collar: the
  /// [pieceHood] piece). It is not let out over the tops.
  final bool replacesTop;

  /// The triangles of its hood ([hoodTriangles]): from, to.
  (int, int) get hoodRange {
    final to = mesh.mesh.triangleCount - shadeTriangles;
    return (to - hoodTriangles, to);
  }

  /// A hat that presses the hair down (`AccessoryPart.hatLine`,
  /// `pressHair`): the hair as it is under it, to show in place of the
  /// bare body's hair (the hair without a hat) while it is worn, as the
  /// creator has it. Null for the rest.
  final EquipPiece? hair;

  /// Bottoms: which end their legs are cut with ([hemOver], [hemInside]
  /// or [hemBare]). Shoes: which end of the bottoms goes with them (bare
  /// feet: [hemBare]). Null for the rest.
  final String? hem;

  /// Its own picture, ARGB, [textureWidth] x [textureHeight].
  final Uint32List texture;
  final int textureWidth, textureHeight;

  /// The parts it clashes with, over or under it ([equipClashes]).
  List<String> get clashes => [
    for (final (over, under) in equipClashes)
      if (over == part.id) under else if (under == part.id) over,
  ];

  /// For an attached piece: the joints it follows (`facetJoints`
  /// indices), most first.
  List<int> get joints {
    final total = <int, double>{};
    final w = mesh.weights, j = mesh.joints;
    for (var i = 0; i < w.length; i++) {
      if (w[i] > 1e-6) total[j[i]] = (total[j[i]] ?? 0) + w[i];
    }
    return (total.keys.toList()
      ..sort((a, b) => total[b]!.compareTo(total[a]!)));
  }
}

/// The pieces of what [d] wears: its top (or nothing, if it is an
/// underclothes top: that is the bare body's), its jacket, its bottoms
/// (if not underclothes), socks, shoes (if not bare feet), and each
/// accessory but those in its hair.
List<EquipPiece> equipPieces(
  CharacterDesign d, {
  FacetLook look = FacetLook.ps1,
}) {
  final out = <EquipPiece>[];
  // (The accessories are all cut from one model of the character.)
  FacetModel? model;
  FacetModel dressed() => model ??= _cutModel(d.toSpec(), look);
  for (final slot in [
    pieceTop,
    pieceOuter,
    pieceBottoms,
    pieceSocks,
    pieceFeet,
    ...pieceAccessorySlots.map((s) => s.name),
  ]) {
    final p = equipPiece(d, slot, look: look, model: dressed);
    if (p != null) out.add(p);
  }
  // (A hood under a jacket: over its collar.)
  if (equipPiece(d, pieceHood, look: look) case final h?) out.add(h);
  return out;
}

/// The piece of what [d] wears in [slot] (see [equipPieces]), or null.
/// ([model]: the model of [d] dressed, if it is at hand. [hem]: for
/// bottoms, the end of the legs ([pieceHemEnds]; its own shoes' if not
/// given).)
EquipPiece? equipPiece(
  CharacterDesign d,
  String slot, {
  FacetLook look = FacetLook.ps1,
  FacetModel Function()? model,
  String? hem,
}) {
  final painted = d.style == FacetStyle.painted;
  // (A painted character's model as given has its light rounded already:
  // the pieces are cut from it with its facets' own normals.)
  final from = model == null || !painted
      ? model
      : () {
          final given = model();
          return _cutModels[given] ??= _cutModel(given.spec, look);
        };
  final piece = _equipPiece(d, slot, look, from, hem);
  // (The painted look's light is rounded over the facets, as on the
  // character itself.)
  if (piece != null && painted) {
    smoothFacetLight(piece.mesh);
  }
  return piece;
}

/// [equipPiece] with its facets' own normals in every style: what the
/// pieces are fitted to each other by.
EquipPiece? _equipPiece(
  CharacterDesign d,
  String slot,
  FacetLook look,
  FacetModel Function()? model,
  String? hem,
) {
  return switch (slot) {
    pieceTop when _isClear(d.top) => _clearPiece(d, d.top, slot, look),
    pieceTop => _topPiece(d, d.top, slot, look),
    pieceOuter when _isClear(d.outer) => _clearPiece(d, d.outer!, slot, look),
    pieceOuter => d.outer == null ? null : _topPiece(d, d.outer!, slot, look),
    pieceBottoms => _bottomPiece(d, look, hem ?? shoeHemEnd(d.toSpec())),
    pieceSocks => _sockPiece(d, look),
    pieceFeet => _shoePiece(d, look),
    pieceHood => _hoodPiece(d, look),
    _ => switch (pieceAccessorySlots.where((s) => s.name == slot).firstOrNull) {
      final acc? => _accessoryPiece(
        d,
        acc,
        model ?? () => _cutModel(d.toSpec(), look),
        look,
      ),
      null => null,
    },
  };
}

// ------------------------------------------------------------- designs

const _underTops = {'under_bra', 'under_bare_chest', 'under_vest'};
const _underBottoms = {'under_briefs', 'under_boxers'};

/// [d] wearing only the garments of [slot] (and underclothes, bare
/// feet otherwise; the top's prints with the top). A jacket is worn as
/// the top, closed.
CharacterDesign _wearing(CharacterDesign d, String slot) {
  final bare = bareBodyDesign(d, Underclothes.boxerShorts).toJson();
  final full = d.toJson();
  final colors = Map<String, Object?>.of(
    (bare['colors']! as Map).cast<String, Object?>(),
  );
  final finishes = Map<String, Object?>.of(
    ((bare['finishes'] as Map?) ?? const {}).cast<String, Object?>(),
  );
  final fullColors = full['colors']! as Map;
  final fullFinishes = (full['finishes'] as Map?) ?? const {};
  void scope(String from, [String? to]) {
    to ??= from;
    colors.removeWhere((k, _) => ColorScope.split(k)?.$1 == to);
    for (final e in fullColors.entries) {
      final s = ColorScope.split(e.key as String);
      if (s?.$1 == from) colors[ColorScope.key(to, s!.$2)] = e.value;
    }
    if (fullFinishes[from] case final f?) finishes[to] = f;
  }

  switch (slot) {
    case pieceTop:
      bare['top'] = full['top'];
      if (full['clear'] case final c?) bare['clear'] = c;
      for (final k in const [
        'print',
        'backPrint',
        'allOver',
        'treatment',
        'sleevePrint',
        'backName',
        'number',
      ]) {
        if (full.containsKey(k)) bare[k] = full[k];
      }
      scope(ColorScope.top);
    case pieceOuter when _wornOpen(d) || _isClear(d.outer):
      // Open: over the top, as the creator has it (the jacket's shell and
      // sleeves are taken, not the top). See-through: over the top, open
      // or zipped as it is worn (its plastic and trim are taken).
      bare['top'] = full['top'];
      bare['outer'] = full['outer'];
      bare['outerOpen'] = _wornOpen(d) || (full['outerOpen'] as bool? ?? true);
      if (full['clear'] case final c?) bare['clear'] = c;
      scope(ColorScope.top);
      scope(ColorScope.outer);
    case pieceOuter when FacetParts.top(d.outer)?.ownUnder ?? false:
      // (Worn over a top: over a bare chest, so nothing it wears under
      // itself as a top of its own, a waistcoat's vest, comes with it.)
      bare['top'] = underBareChest.id;
      bare['outer'] = full['outer'];
      bare['outerOpen'] = full['outerOpen'];
      // (Its colours: its own if it has them, else the top's.)
      final own = fullColors.keys.any(
        (k) => ColorScope.split(k as String)?.$1 == ColorScope.outer,
      );
      scope(own ? ColorScope.outer : ColorScope.top, ColorScope.outer);
      finishes.remove('outer');
      if (fullFinishes['outer'] case final f?) finishes['outer'] = f;
    case pieceOuter:
      bare['top'] = full['outer'];
      // (Its colours: its own if it has them, else the top's.)
      if (fullColors.keys.any(
        (k) => ColorScope.split(k as String)?.$1 == ColorScope.outer,
      )) {
        scope(ColorScope.outer, ColorScope.top);
      } else {
        scope(ColorScope.top);
      }
      // (Its finish is the jacket's own, never the top's.)
      finishes.remove('top');
      if (fullFinishes['outer'] case final f?) finishes['top'] = f;
    case pieceHood:
      // (The top with its hood under the jacket, as the creator has it.)
      bare['top'] = full['top'];
      bare['outer'] = full['outer'];
      bare['outerOpen'] = full['outerOpen'];
      scope(ColorScope.top);
      scope(ColorScope.outer);
    case pieceBottoms:
      // (With its own shoes and socks: its hems lie on them.)
      bare['bottom'] = full['bottom'];
      bare['shoes'] = full['shoes'];
      bare['socks'] = full['socks'];
      // (Its plates' glass, if they are glass.)
      if (full['clear'] case {CharacterDesign.bottomClear: final g}) {
        bare['clear'] = {CharacterDesign.bottomClear: g};
      }
      scope(ColorScope.bottom);
      scope(ColorScope.shoes);
      scope(ColorScope.socks);
    case pieceSocks:
      bare['socks'] = full['socks'];
      bare['shoes'] = full['shoes'];
      scope(ColorScope.socks);
      scope(ColorScope.shoes);
    case pieceFeet:
      bare['shoes'] = full['shoes'];
      scope(ColorScope.shoes);
  }
  bare['colors'] = colors;
  bare['finishes'] = finishes;
  return CharacterDesign.fromJson(bare);
}

/// Whether top [id] is see-through (`TopPart.isClear`).
bool _isClear(String? id) => FacetParts.top(id)?.isClear ?? false;

/// Whether [d] wears its jacket open over its top (a see-through one
/// is worn closed here: see the equip plan's tricky ones).
bool _wornOpen(CharacterDesign d) =>
    d.outer != null &&
    d.outerOpen &&
    !(FacetParts.top(d.outer)?.isClear ?? false) &&
    !(FacetParts.top(d.outer)?.overTop ?? false);

// --------------------------------------------------------- the pieces

/// A see-through jacket ([TopPart.isClear]) as a piece: its plastic and
/// its solid trim, as the creator builds them over the top (worn as the
/// top: over the body), open or zipped as it is worn. It hides nothing:
/// what is under shows through.
EquipPiece? _clearPiece(
  CharacterDesign d,
  String id,
  String slot,
  FacetLook look,
) {
  final part = FacetParts.top(id);
  if (part == null) return null;
  final worn = _wearing(d, slot);
  final model = _cutModel(worn.toSpec(), look);
  final plastic = model.parts[clearLayerPart];
  if (plastic == null) return null;
  final trim = model.parts[clearLayerTrimPart];
  final page = model.bodyPage;
  final piece = _finish(
    slot: slot,
    part: part,
    mount: 'skin',
    layer: slot == pieceOuter ? 3 : 2,
    doubleSided: true,
    hides: const [],
    spec: model.spec,
    parts: [(plastic, page, false), if (trim != null) (trim, page, false)],
    scale: look.textureScale,
    // (The plastic already stands clear of the top under it.)
    gap: 0,
  );
  final withClear = EquipPiece(
    slot: piece.slot,
    part: piece.part,
    mount: piece.mount,
    layer: piece.layer,
    hides: piece.hides,
    covers: piece.covers,
    triangleZones: piece.triangleZones,
    mesh: piece.mesh,
    texture: piece.texture,
    textureWidth: piece.textureWidth,
    textureHeight: piece.textureHeight,
    doubleSided: true,
    clearTriangles: plastic.mesh.triangleCount,
    clearColor: clearLayerTint(model.spec).color,
    clearTint: clearLayerTint(model.spec),
    clearLook: clearLayerLookOf(model.spec),
  );
  return slot == pieceOuter ? _letOut(withClear, d, look) : withClear;
}

/// [p] with its first [n] triangles see-through, in [color] (their
/// glass or plastic's tint: [EquipPiece.clearTriangles]).
EquipPiece _seeThrough(
  EquipPiece p,
  int n,
  ClearTint tint,
  Clear look, {
  required bool textured,
}) => EquipPiece(
  slot: p.slot,
  part: p.part,
  mount: p.mount,
  layer: p.layer,
  hides: p.hides,
  covers: p.covers,
  triangleZones: p.triangleZones,
  mesh: p.mesh,
  texture: p.texture,
  textureWidth: p.textureWidth,
  textureHeight: p.textureHeight,
  // (Both sides of glass show.)
  doubleSided: true,
  depthBias: p.depthBias,
  clearTriangles: n,
  clearColor: tint.color,
  clearTint: tint,
  clearLook: look,
  clearTextured: textured,
  hem: p.hem,
  shadeTriangles: p.shadeTriangles,
  hoodTriangles: p.hoodTriangles,
  replacesTop: p.replacesTop,
  hair: p.hair,
  movers: p.movers,
);

EquipPiece? _topPiece(
  CharacterDesign d,
  String id,
  String slot,
  FacetLook look,
) {
  if (_underTops.contains(id)) return null;
  final part = FacetParts.top(id);
  if (part == null) return null;
  final worn = _wearing(d, slot);
  final s = worn.toSpec();
  final page = paintBody(s, look.textureScale);
  final flat = _flatOf(s, page, look.textureScale);
  final open = slot == pieceOuter && _wornOpen(d);
  // (Bare skin to tell the cloth from: the same character bare chested,
  // and an arm painted bare.)
  // (Armour: what it paints, on its own rings: the same spec bare.)
  final bare = _flatBody(
    part.overTop
        ? s.withLook(
            wearing: (style: underBareChest.style, part: underBareChest.id),
          )
        : (open ? worn.withoutOuter : worn)
              .copyWith(top: 'under_bare_chest')
              .toSpec(),
    look.textureScale,
  );
  final skinArm = _skinArm(s, look.textureScale);
  bool cloth(FacetMesh m, int t) =>
      _differs(m, t, flat, bare, look.textureScale) &&
      _differs(m, t, flat, skinArm, look.textureScale);
  // (What of the torso is painted in the bottoms' colours is the
  // bottoms': the base set's own tops paint the seat, shorts or trousers,
  // from their hem down. Told apart by painting it again with the bottoms
  // in other colours: those triangles are left to the bottoms' piece.)
  final reseated = _flatBody(
    worn
        .copyWith(
          colors: {
            ...worn.colors,
            ColorScope.key(ColorScope.bottom, ColorChannel.bottom): _seatProbe,
            ColorScope.key(ColorScope.bottom, ColorChannel.bottomShade):
                _seatProbeShade,
          },
        )
        .toSpec(),
    look.textureScale,
  );
  // (Half its points in the seat's colours is the seat's: the shorts'
  // waistband runs across the middle of a band of the torso.)
  bool seat(FacetMesh m, int t) =>
      _differs(m, t, flat, reseated, look.textureScale, votes: 2);

  final torso = FacetBuilder(Tex.page.toDouble());
  final under = FacetBuilder(Tex.page.toDouble());
  final tail = FacetBuilder(Tex.page.toDouble());
  buildTorso(torso, s, under, tail);
  final outer = FacetBuilder(Tex.page.toDouble());
  // (Its hood, if it has one, on its own: last but the plates. A hood
  // under a jacket is a piece of its own: not the jacket's.)
  final hoodB = FacetBuilder(Tex.page.toDouble());
  final hooded =
      s.hoodPart == null &&
      (FacetParts.outerOf(s) ?? FacetParts.topOf(s))?.hood != null;
  buildTopExtras(
    hooded ? hoodB : torso,
    hooded ? hoodB : outer,
    s,
    hoodOver: false,
  );
  final arms = FacetBuilder(Tex.page.toDouble());
  for (final side in [1.0, -1.0]) {
    buildArm(arms, s, side);
  }
  final t = torso.build();
  final a = arms.build();
  // (Open, the jacket's body is its shell: what is under it is the top.)
  if (open) buildOuterShell(outer, s);
  // The dark underside of its hems (closed: the top's own; open: the
  // jacket's, round to the top's front), as the creator has it.
  final shadeB = FacetBuilder(Tex.page.toDouble());
  buildHemShade(shadeB, s);
  final shades = shadeB.triangleCount == 0 ? null : shadeB.build();
  final shade = shades == null
      ? null
      : _pick(shades, (i) => _inRect(shades, i, Tex.outer) == open);
  final hemY = open ? s.outer.first.y : _topHemY(worn, s);
  final hides = <String>[], covers = <String>[];
  // (Under armour worn over it, a top is its sleeves, as the creator has
  // it: the armour is the body.)
  final sleeves =
      slot == pieceTop && (FacetParts.top(d.outer)?.overTop ?? false);
  final pieces = <FacetMesh>[
    if (!open && !sleeves)
      _pick(
        t,
        // (Armour keeps only itself: where it leaves the body open the
        // top under it shows. What hangs on a cloth grid below the hem
        // is the garment's own: a buttoned long coat's skirt.)
        (i) =>
            _onClothGrid(t, i) ||
            !seat(t, i) &&
                (_inTorso(t, i) && !part.overTop
                    ? _middle(t, i).y >= hemY - 1e-4
                    : cloth(t, i)),
      ),
    _cover(a, (i) => cloth(a, i), (y) => bareArmZoneAt(s, y), hides, covers),
    if (!sleeves) ...[
      if (!open && under.triangleCount > 0) under.build(),
      if (!open && tail.triangleCount > 0)
        switch (tail.build()) {
          final m => _pick(m, (i) => !seat(m, i)),
        },
      if (outer.triangleCount > 0) outer.build(),
      if (hoodB.triangleCount > 0) hoodB.build(),
      if (shade != null && shade.mesh.triangleCount > 0) shade,
    ],
  ];
  final mesh = _followThighs(_join(pieces), s);
  if (mesh.mesh.triangleCount == 0) return null;

  // The trunk's zones it covers from its hem up (worn open, the front
  // shows what is under it: none).
  if (!open && !sleeves) {
    for (final (zone, top) in [
      ('chest', underLandmarkY(s, underChestLine)),
      ('belly', s.hipsY - 0.04 * (s.neckY - s.hipsY)),
      ('hips', s.legTopY),
    ]) {
      // (Armour's faulds are a skirt: the seat under them is the
      // bottoms'.)
      if (zone == 'hips' && part.overTop) continue;
      if (hemY <= top + 1e-3) {
        hides.add(zone);
        covers.add(zone);
      }
    }
  }
  final piece = _finish(
    slot: slot,
    part: part,
    mount: 'skin',
    layer: slot == pieceOuter ? 3 : 2,
    doubleSided: slot == pieceOuter,
    hides: hides,
    covers: covers,
    spec: s,
    parts: [(mesh, page, false)],
    scale: look.textureScale,
    shadeTriangles: sleeves ? 0 : shade?.mesh.triangleCount ?? 0,
    hoodTriangles: sleeves ? 0 : hoodB.triangleCount,
    // (Armour over a top leaves the top on: its sleeves are the arms.)
    replacesTop: slot == pieceOuter && !open && !part.overTop,
  );
  return _letOut(piece, d, look);
}

/// The hood of the top [d] wears under its jacket ([pieceHood]), lying
/// over the jacket's collar as the creator has it, let out over the
/// jacket's piece; null if the top has no hood or there is no jacket
/// over it (a see-through one keeps the hood under its plastic).
EquipPiece? _hoodPiece(CharacterDesign d, FacetLook look) {
  final part = FacetParts.top(d.top);
  if (part?.hood == null || d.outer == null || _isClear(d.outer)) {
    return null;
  }
  final jacket = _equipPiece(d, pieceOuter, look, null, null);
  if (jacket == null) return null;
  final worn = _wearing(d, pieceHood);
  final s = worn.toSpec();
  if (s.hoodPart == null) return null;
  final b = FacetBuilder(Tex.page.toDouble());
  buildHoodOver(b, s, gap: 0);
  if (b.triangleCount == 0) return null;
  final piece = _finish(
    slot: pieceHood,
    part: part!,
    mount: 'skin',
    layer: 4,
    hides: const [],
    spec: s,
    parts: [(b.build(), paintBody(s, look.textureScale), false)],
    scale: look.textureScale,
    // (As far out as the jacket's piece is, and clear of it.)
    gap: pieceLayerGap[3] + pieceClearance[pieceHood]!,
  );
  return _letOut(piece, d, look, over: [jacket]);
}

/// How far a piece stands clear of the pieces of the layers under it
/// that it goes over, at least (metres, by its slot), and how far it may
/// be let out to (beyond that, the pair is a clash: see the poke-through
/// check, `equipClashes`).
const pieceClearance = {
  pieceHood: 0.004,
  pieceOuter: 0.004,
  pieceTop: 0.003,
  pieceBottoms: 0.0015,
};
const pieceLetOutMax = 0.02;

/// Pairs of garments (the one over, the one under: parts' ids) that
/// come through each other on some body or in some move (found by the
/// poke-through check, apps/character_creator/test/equip_fit_test.dart),
/// so a game can forbid or allow them ([EquipPiece.clashes]). Under
/// [clashBody]: the bare body (its underclothes, or its skin) comes
/// through the garment, on some body or in some move, when nothing else
/// is worn under it.
const clashBody = 'body';

const equipClashes = <(String, String)>[
  ('armour_breastplate', 'shirt_shooting_warmup'),
  ('armour_breastplate', 'shirt_short_button'),
  ('armour_breastplate', 'shirt_short_button_pen'),
  ('armour_breastplate', 'tee_boxy_oversized'),
  ('armour_breastplate', 'top_crop_tee'),
  ('armour_breastplate_glass', 'armour_breastplate_pauldrons'),
  ('armour_breastplate_glass', 'armour_half_plate'),
  ('armour_breastplate_glass', 'armour_leather_cuirass'),
  ('armour_breastplate_glass', 'body'),
  ('armour_breastplate_glass', 'coat_long'),
  ('armour_breastplate_glass', 'hoodie_pullover_kangaroo'),
  ('armour_breastplate_glass', 'hoodie_two_tone'),
  ('armour_breastplate_glass', 'jacket_bolero'),
  ('armour_breastplate_glass', 'jacket_clear_vinyl'),
  ('armour_breastplate_glass', 'jacket_crop_bomber'),
  ('armour_breastplate_glass', 'jacket_crop_puffer'),
  ('armour_breastplate_glass', 'jacket_track_sequin'),
  ('armour_breastplate_glass', 'jacket_track_stripe'),
  ('armour_breastplate_glass', 'jacket_windbreaker_colourblock'),
  ('armour_breastplate_glass', 'jersey_hockey'),
  ('armour_breastplate_glass', 'knit_crewneck_chunky'),
  ('armour_breastplate_glass', 'pufferVest'),
  ('armour_breastplate_glass', 'shirt_shooting_warmup'),
  ('armour_breastplate_glass', 'shirt_short_button'),
  ('armour_breastplate_glass', 'shirt_short_button_pen'),
  ('armour_breastplate_glass', 'sweat_crewneck_raglan'),
  ('armour_breastplate_glass', 'tee_boxy_oversized'),
  ('armour_breastplate_glass', 'top_crop_longsleeve'),
  ('armour_breastplate_glass', 'top_crop_sweater'),
  ('armour_breastplate_glass', 'top_crop_tee'),
  ('armour_breastplate_glass', 'top_lace_vneck'),
  ('armour_breastplate_glass', 'vest_caped'),
  ('armour_breastplate_pauldrons', 'shirt_shooting_warmup'),
  ('armour_breastplate_pauldrons_glass', 'body'),
  ('armour_breastplate_pauldrons_glass', 'coat_long'),
  ('armour_breastplate_pauldrons_glass', 'hoodie_pullover_kangaroo'),
  ('armour_breastplate_pauldrons_glass', 'hoodie_two_tone'),
  ('armour_breastplate_pauldrons_glass', 'jacket_clear_vinyl'),
  ('armour_breastplate_pauldrons_glass', 'jacket_crop_bomber'),
  ('armour_breastplate_pauldrons_glass', 'jacket_crop_puffer'),
  ('armour_breastplate_pauldrons_glass', 'jacket_track_sequin'),
  ('armour_breastplate_pauldrons_glass', 'jacket_track_stripe'),
  ('armour_breastplate_pauldrons_glass', 'jacket_windbreaker_colourblock'),
  ('armour_breastplate_pauldrons_glass', 'jersey_hockey'),
  ('armour_breastplate_pauldrons_glass', 'knit_crewneck_chunky'),
  ('armour_breastplate_pauldrons_glass', 'shirt_shooting_warmup'),
  ('armour_breastplate_pauldrons_glass', 'sweat_crewneck_raglan'),
  ('armour_breastplate_pauldrons_glass', 'tee_boxy_oversized'),
  ('armour_breastplate_pauldrons_glass', 'top_crop_sweater'),
  ('armour_breastplate_pauldrons_glass', 'top_lace_vneck'),
  ('armour_breastplate_pauldrons_glass', 'vest_caped'),
  ('armour_greaves', 'baggyPants'),
  ('armour_greaves', 'jeans_baggy_wide'),
  ('armour_greaves', 'jeans_flared'),
  ('armour_greaves', 'overalls_denim_baggy'),
  ('armour_greaves', 'overalls_denim_strap_down'),
  ('armour_greaves', 'pants_cargo_baggy'),
  ('armour_greaves', 'pants_jogger_cuffed'),
  ('armour_greaves', 'pants_parachute_shiny'),
  ('armour_greaves', 'pants_track_sequin'),
  ('armour_greaves', 'pants_track_sidestripe'),
  ('armour_greaves', 'shorts_skater_baggy'),
  ('armour_half_plate', 'body'),
  ('armour_half_plate_glass', 'armour_breastplate_glass'),
  ('armour_half_plate_glass', 'armour_breastplate_pauldrons_glass'),
  ('armour_half_plate_glass', 'coat_long'),
  ('armour_half_plate_glass', 'hoodie_pullover_kangaroo'),
  ('armour_half_plate_glass', 'hoodie_two_tone'),
  ('armour_half_plate_glass', 'jacket_clear_vinyl'),
  ('armour_half_plate_glass', 'jacket_crop_bomber'),
  ('armour_half_plate_glass', 'jacket_crop_puffer'),
  ('armour_half_plate_glass', 'jacket_track_sequin'),
  ('armour_half_plate_glass', 'jacket_track_stripe'),
  ('armour_half_plate_glass', 'jacket_windbreaker_colourblock'),
  ('armour_half_plate_glass', 'jersey_hockey'),
  ('armour_half_plate_glass', 'knit_crewneck_chunky'),
  ('armour_half_plate_glass', 'shirt_chambray_button'),
  ('armour_half_plate_glass', 'shirt_shooting_warmup'),
  ('armour_half_plate_glass', 'shirt_short_button'),
  ('armour_half_plate_glass', 'shirt_short_button_pen'),
  ('armour_half_plate_glass', 'sweat_crewneck_raglan'),
  ('armour_half_plate_glass', 'tee_boxy_oversized'),
  ('armour_half_plate_glass', 'tee_long_pocket'),
  ('armour_half_plate_glass', 'top_crop_hoodie'),
  ('armour_half_plate_glass', 'top_crop_sweater'),
  ('armour_leather_cuirass', 'shirt_shooting_warmup'),
  ('coat_long', 'armour_breastplate_pauldrons'),
  ('coat_long', 'armour_breastplate_pauldrons_glass'),
  ('coat_long', 'armour_half_plate_glass'),
  ('coat_long', 'armour_leather_cuirass'),
  ('coat_long', 'body'),
  ('coat_long', 'jacket_bolero'),
  ('coat_long', 'jacket_crop_moto'),
  ('coat_long', 'jacket_crop_puffer'),
  ('coat_long', 'jersey_hockey'),
  ('coat_long', 'knit_crewneck_chunky'),
  ('coat_long', 'overalls_denim_baggy'),
  ('coat_long', 'overalls_denim_strap_down'),
  ('coat_long', 'pants_jogger_cuffed'),
  ('coat_long', 'shirt_chambray_button'),
  ('coat_long', 'shirt_flannel_tied'),
  ('coat_long', 'shirt_shooting_warmup'),
  ('coat_long', 'shirt_short_button'),
  ('coat_long', 'shirt_short_button_pen'),
  ('coat_long', 'shortsAndSlouchSocks'),
  ('coat_long', 'shorts_skater_baggy'),
  ('coat_long', 'sweat_crewneck_raglan'),
  ('coat_long', 'tee_boxy_oversized'),
  ('coat_long', 'tee_long_pocket'),
  ('coat_long', 'top_crop_longsleeve'),
  ('coat_long', 'top_crop_sweater'),
  ('coat_long', 'top_crop_tee'),
  ('coat_long', 'top_lace_vneck'),
  ('coat_long', 'top_tied_shirt'),
  ('coat_long', 'top_tube'),
  ('coat_long', 'vest_caped'),
  ('coat_long', 'vest_knit_argyle'),
  ('coat_long', 'vest_waistcoat_stars'),
  ('hoodie_pullover_kangaroo', 'armour_tassets'),
  ('hoodie_pullover_kangaroo', 'armour_tassets_mail'),
  ('hoodie_two_tone', 'armour_tassets'),
  ('hoodie_two_tone', 'armour_tassets_mail'),
  ('jacket_bolero', 'armour_breastplate'),
  ('jacket_bolero', 'armour_breastplate_glass'),
  ('jacket_bolero', 'armour_breastplate_pauldrons'),
  ('jacket_bolero', 'armour_breastplate_pauldrons_glass'),
  ('jacket_bolero', 'armour_half_plate_glass'),
  ('jacket_bolero', 'armour_leather_cuirass'),
  ('jacket_bolero', 'coat_long'),
  ('jacket_bolero', 'cropJacket'),
  ('jacket_bolero', 'hoodie_pullover_kangaroo'),
  ('jacket_bolero', 'hoodie_two_tone'),
  ('jacket_bolero', 'jacket_clear_vinyl'),
  ('jacket_bolero', 'jacket_crop_bomber'),
  ('jacket_bolero', 'jacket_crop_denim'),
  ('jacket_bolero', 'jacket_crop_moto'),
  ('jacket_bolero', 'jacket_crop_puffer'),
  ('jacket_bolero', 'jacket_crop_track'),
  ('jacket_bolero', 'jacket_track_sequin'),
  ('jacket_bolero', 'jacket_track_stripe'),
  ('jacket_bolero', 'jacket_windbreaker_colourblock'),
  ('jacket_bolero', 'jersey_hockey'),
  ('jacket_bolero', 'knit_crewneck_chunky'),
  ('jacket_bolero', 'overalls_denim_baggy'),
  ('jacket_bolero', 'pufferVest'),
  ('jacket_bolero', 'shirt_chambray_button'),
  ('jacket_bolero', 'shirt_flannel_tied'),
  ('jacket_bolero', 'shirt_shooting_warmup'),
  ('jacket_bolero', 'shirt_short_button'),
  ('jacket_bolero', 'shirt_short_button_pen'),
  ('jacket_bolero', 'sweat_crewneck_raglan'),
  ('jacket_bolero', 'tee_boxy_oversized'),
  ('jacket_bolero', 'tee_long_pocket'),
  ('jacket_bolero', 'top_crop_hoodie'),
  ('jacket_bolero', 'top_crop_longsleeve'),
  ('jacket_bolero', 'top_crop_sweater'),
  ('jacket_bolero', 'top_crop_tank'),
  ('jacket_bolero', 'top_crop_tee'),
  ('jacket_bolero', 'top_lace_vneck'),
  ('jacket_bolero', 'top_tied_shirt'),
  ('jacket_bolero', 'vest_caped'),
  ('jacket_bolero', 'vest_knit_argyle'),
  ('jacket_bolero', 'vest_waistcoat_stars'),
  ('jacket_clear_vinyl', 'armour_breastplate_pauldrons'),
  ('jacket_clear_vinyl', 'armour_half_plate'),
  ('jacket_clear_vinyl', 'armour_half_plate_glass'),
  ('jacket_clear_vinyl', 'armour_leather_cuirass'),
  ('jacket_clear_vinyl', 'jacket_crop_puffer'),
  ('jacket_clear_vinyl', 'jacket_windbreaker_colourblock'),
  ('jacket_clear_vinyl', 'jersey_hockey'),
  ('jacket_clear_vinyl', 'shirt_shooting_warmup'),
  ('jacket_clear_vinyl', 'shirt_short_button'),
  ('jacket_clear_vinyl', 'shirt_short_button_pen'),
  ('jacket_clear_vinyl', 'tee_boxy_oversized'),
  ('jacket_clear_vinyl', 'top_crop_tee'),
  ('jacket_clear_vinyl', 'top_lace_vneck'),
  ('jacket_clear_vinyl', 'top_tied_shirt'),
  ('jacket_clear_vinyl', 'vest_caped'),
  ('jacket_crop_bomber', 'armour_breastplate_pauldrons'),
  ('jacket_crop_bomber', 'armour_breastplate_pauldrons_glass'),
  ('jacket_crop_bomber', 'armour_half_plate_glass'),
  ('jacket_crop_bomber', 'armour_leather_cuirass'),
  ('jacket_crop_bomber', 'body'),
  ('jacket_crop_bomber', 'coat_long'),
  ('jacket_crop_bomber', 'jacket_clear_vinyl'),
  ('jacket_crop_bomber', 'jacket_crop_puffer'),
  ('jacket_crop_bomber', 'jacket_windbreaker_colourblock'),
  ('jacket_crop_bomber', 'jersey_hockey'),
  ('jacket_crop_bomber', 'overalls_denim_baggy'),
  ('jacket_crop_bomber', 'shirt_chambray_button'),
  ('jacket_crop_bomber', 'shirt_flannel_tied'),
  ('jacket_crop_bomber', 'shirt_short_button'),
  ('jacket_crop_bomber', 'shirt_short_button_pen'),
  ('jacket_crop_bomber', 'vest_caped'),
  ('jacket_crop_denim', 'armour_breastplate_pauldrons'),
  ('jacket_crop_denim', 'armour_breastplate_pauldrons_glass'),
  ('jacket_crop_denim', 'armour_half_plate_glass'),
  ('jacket_crop_denim', 'armour_leather_cuirass'),
  ('jacket_crop_denim', 'coat_long'),
  ('jacket_crop_denim', 'hoodie_pullover_kangaroo'),
  ('jacket_crop_denim', 'hoodie_two_tone'),
  ('jacket_crop_denim', 'jacket_clear_vinyl'),
  ('jacket_crop_denim', 'jacket_crop_bomber'),
  ('jacket_crop_denim', 'jacket_crop_puffer'),
  ('jacket_crop_denim', 'jacket_track_sequin'),
  ('jacket_crop_denim', 'jacket_track_stripe'),
  ('jacket_crop_denim', 'jacket_windbreaker_colourblock'),
  ('jacket_crop_denim', 'jersey_hockey'),
  ('jacket_crop_denim', 'knit_crewneck_chunky'),
  ('jacket_crop_denim', 'overalls_denim_baggy'),
  ('jacket_crop_denim', 'shirt_chambray_button'),
  ('jacket_crop_denim', 'shirt_flannel_tied'),
  ('jacket_crop_denim', 'shirt_shooting_warmup'),
  ('jacket_crop_denim', 'shirt_short_button'),
  ('jacket_crop_denim', 'shirt_short_button_pen'),
  ('jacket_crop_denim', 'sweat_crewneck_raglan'),
  ('jacket_crop_denim', 'top_crop_hoodie'),
  ('jacket_crop_denim', 'top_crop_sweater'),
  ('jacket_crop_denim', 'vest_caped'),
  ('jacket_crop_denim', 'vest_knit_argyle'),
  ('jacket_crop_denim', 'vest_waistcoat_stars'),
  ('jacket_crop_moto', 'armour_breastplate'),
  ('jacket_crop_moto', 'armour_breastplate_glass'),
  ('jacket_crop_moto', 'armour_breastplate_pauldrons'),
  ('jacket_crop_moto', 'armour_breastplate_pauldrons_glass'),
  ('jacket_crop_moto', 'armour_half_plate'),
  ('jacket_crop_moto', 'armour_half_plate_glass'),
  ('jacket_crop_moto', 'armour_leather_cuirass'),
  ('jacket_crop_moto', 'coat_long'),
  ('jacket_crop_moto', 'hoodie_pullover_kangaroo'),
  ('jacket_crop_moto', 'hoodie_two_tone'),
  ('jacket_crop_moto', 'jacket_clear_vinyl'),
  ('jacket_crop_moto', 'jacket_crop_bomber'),
  ('jacket_crop_moto', 'jacket_crop_puffer'),
  ('jacket_crop_moto', 'jacket_crop_track'),
  ('jacket_crop_moto', 'jacket_track_sequin'),
  ('jacket_crop_moto', 'jacket_track_stripe'),
  ('jacket_crop_moto', 'jacket_windbreaker_colourblock'),
  ('jacket_crop_moto', 'jersey_basketball_tank'),
  ('jacket_crop_moto', 'jersey_hockey'),
  ('jacket_crop_moto', 'knit_crewneck_chunky'),
  ('jacket_crop_moto', 'overalls_denim_baggy'),
  ('jacket_crop_moto', 'shirt_chambray_button'),
  ('jacket_crop_moto', 'shirt_flannel_tied'),
  ('jacket_crop_moto', 'shirt_shooting_warmup'),
  ('jacket_crop_moto', 'shirt_short_button'),
  ('jacket_crop_moto', 'shirt_short_button_pen'),
  ('jacket_crop_moto', 'sweat_crewneck_raglan'),
  ('jacket_crop_moto', 'tee_boxy_oversized'),
  ('jacket_crop_moto', 'tee_long_pocket'),
  ('jacket_crop_moto', 'top_crop_hoodie'),
  ('jacket_crop_moto', 'top_crop_sweater'),
  ('jacket_crop_moto', 'top_lace_vneck'),
  ('jacket_crop_moto', 'vest_caped'),
  ('jacket_crop_moto', 'vest_knit_argyle'),
  ('jacket_crop_moto', 'vest_waistcoat_stars'),
  ('jacket_crop_puffer', 'armour_breastplate'),
  ('jacket_crop_puffer', 'armour_breastplate_glass'),
  ('jacket_crop_puffer', 'armour_breastplate_pauldrons'),
  ('jacket_crop_puffer', 'armour_breastplate_pauldrons_glass'),
  ('jacket_crop_puffer', 'armour_half_plate'),
  ('jacket_crop_puffer', 'armour_half_plate_glass'),
  ('jacket_crop_puffer', 'armour_leather_cuirass'),
  ('jacket_crop_puffer', 'body'),
  ('jacket_crop_puffer', 'hoodie_pullover_kangaroo'),
  ('jacket_crop_puffer', 'hoodie_two_tone'),
  ('jacket_crop_puffer', 'jacket_bolero'),
  ('jacket_crop_puffer', 'jacket_crop_moto'),
  ('jacket_crop_puffer', 'jersey_basketball_tank'),
  ('jacket_crop_puffer', 'jersey_hockey'),
  ('jacket_crop_puffer', 'knit_crewneck_chunky'),
  ('jacket_crop_puffer', 'overalls_denim_baggy'),
  ('jacket_crop_puffer', 'shirt_chambray_button'),
  ('jacket_crop_puffer', 'shirt_flannel_tied'),
  ('jacket_crop_puffer', 'shirt_shooting_warmup'),
  ('jacket_crop_puffer', 'shirt_short_button'),
  ('jacket_crop_puffer', 'shirt_short_button_pen'),
  ('jacket_crop_puffer', 'sweat_crewneck_raglan'),
  ('jacket_crop_puffer', 'tee_boxy_oversized'),
  ('jacket_crop_puffer', 'tee_long_pocket'),
  ('jacket_crop_puffer', 'top_crop_hoodie'),
  ('jacket_crop_puffer', 'top_crop_longsleeve'),
  ('jacket_crop_puffer', 'top_crop_sweater'),
  ('jacket_crop_puffer', 'top_crop_tank'),
  ('jacket_crop_puffer', 'top_crop_tee'),
  ('jacket_crop_puffer', 'top_lace_vneck'),
  ('jacket_crop_puffer', 'top_tied_shirt'),
  ('jacket_crop_puffer', 'top_tube'),
  ('jacket_crop_puffer', 'vest_caped'),
  ('jacket_crop_puffer', 'vest_knit_argyle'),
  ('jacket_crop_puffer', 'vest_waistcoat_stars'),
  ('jacket_crop_track', 'armour_breastplate_pauldrons'),
  ('jacket_crop_track', 'armour_breastplate_pauldrons_glass'),
  ('jacket_crop_track', 'armour_half_plate_glass'),
  ('jacket_crop_track', 'armour_leather_cuirass'),
  ('jacket_crop_track', 'coat_long'),
  ('jacket_crop_track', 'jacket_clear_vinyl'),
  ('jacket_crop_track', 'jacket_crop_puffer'),
  ('jacket_crop_track', 'jacket_track_sequin'),
  ('jacket_crop_track', 'jacket_track_stripe'),
  ('jacket_crop_track', 'jacket_windbreaker_colourblock'),
  ('jacket_crop_track', 'jersey_hockey'),
  ('jacket_crop_track', 'knit_crewneck_chunky'),
  ('jacket_crop_track', 'overalls_denim_baggy'),
  ('jacket_crop_track', 'shirt_chambray_button'),
  ('jacket_crop_track', 'shirt_flannel_tied'),
  ('jacket_crop_track', 'shirt_short_button'),
  ('jacket_crop_track', 'shirt_short_button_pen'),
  ('jacket_crop_track', 'sweat_crewneck_raglan'),
  ('jacket_crop_track', 'top_crop_sweater'),
  ('jacket_crop_track', 'vest_caped'),
  ('jacket_track_sequin', 'armour_breastplate_pauldrons'),
  ('jacket_track_sequin', 'armour_breastplate_pauldrons_glass'),
  ('jacket_track_sequin', 'armour_half_plate_glass'),
  ('jacket_track_sequin', 'armour_leather_cuirass'),
  ('jacket_track_sequin', 'jacket_crop_puffer'),
  ('jacket_track_sequin', 'jacket_windbreaker_colourblock'),
  ('jacket_track_sequin', 'jersey_hockey'),
  ('jacket_track_sequin', 'shirt_chambray_button'),
  ('jacket_track_sequin', 'shirt_flannel_tied'),
  ('jacket_track_sequin', 'shirt_short_button'),
  ('jacket_track_sequin', 'shirt_short_button_pen'),
  ('jacket_track_sequin', 'top_crop_sweater'),
  ('jacket_track_sequin', 'top_tube'),
  ('jacket_track_sequin', 'vest_caped'),
  ('jacket_track_stripe', 'armour_breastplate_pauldrons'),
  ('jacket_track_stripe', 'armour_breastplate_pauldrons_glass'),
  ('jacket_track_stripe', 'armour_half_plate_glass'),
  ('jacket_track_stripe', 'armour_leather_cuirass'),
  ('jacket_track_stripe', 'jacket_crop_puffer'),
  ('jacket_track_stripe', 'jacket_windbreaker_colourblock'),
  ('jacket_track_stripe', 'jersey_hockey'),
  ('jacket_track_stripe', 'shirt_chambray_button'),
  ('jacket_track_stripe', 'shirt_flannel_tied'),
  ('jacket_track_stripe', 'shirt_short_button'),
  ('jacket_track_stripe', 'shirt_short_button_pen'),
  ('jacket_track_stripe', 'top_crop_sweater'),
  ('jacket_track_stripe', 'top_tube'),
  ('jacket_track_stripe', 'vest_caped'),
  ('jacket_windbreaker_colourblock', 'armour_breastplate'),
  ('jacket_windbreaker_colourblock', 'armour_breastplate_pauldrons'),
  ('jacket_windbreaker_colourblock', 'armour_breastplate_pauldrons_glass'),
  ('jacket_windbreaker_colourblock', 'armour_half_plate_glass'),
  ('jacket_windbreaker_colourblock', 'armour_leather_cuirass'),
  ('jacket_windbreaker_colourblock', 'body'),
  ('jacket_windbreaker_colourblock', 'jacket_crop_puffer'),
  ('jacket_windbreaker_colourblock', 'jersey_hockey'),
  ('jacket_windbreaker_colourblock', 'overalls_denim_baggy'),
  ('jacket_windbreaker_colourblock', 'overalls_denim_strap_down'),
  ('jacket_windbreaker_colourblock', 'shirt_chambray_button'),
  ('jacket_windbreaker_colourblock', 'shirt_shooting_warmup'),
  ('jacket_windbreaker_colourblock', 'shirt_short_button'),
  ('jacket_windbreaker_colourblock', 'shirt_short_button_pen'),
  ('jacket_windbreaker_colourblock', 'shortsAndSlouchSocks'),
  ('jacket_windbreaker_colourblock', 'top_crop_longsleeve'),
  ('jacket_windbreaker_colourblock', 'top_crop_tee'),
  ('jacket_windbreaker_colourblock', 'top_tied_shirt'),
  ('jacket_windbreaker_colourblock', 'vest_caped'),
  ('jeans_baggy_wide', 'socks_crew_white'),
  ('jeans_flared', 'socks_crew_white'),
  ('jeans_skinny', 'socks_crew_white'),
  ('jersey_basketball_tank', 'body'),
  ('jersey_hockey', 'armour_tassets'),
  ('jersey_hockey', 'armour_tassets_leather'),
  ('jersey_hockey', 'armour_tassets_mail'),
  ('jersey_hockey', 'baggyPants'),
  ('jersey_hockey', 'body'),
  ('jersey_hockey', 'jeans_baggy_wide'),
  ('jersey_hockey', 'jeans_flared'),
  ('jersey_hockey', 'longShorts'),
  ('jersey_hockey', 'overalls_denim_baggy'),
  ('jersey_hockey', 'overalls_denim_strap_down'),
  ('jersey_hockey', 'pants_jogger_cuffed'),
  ('jersey_hockey', 'pants_parachute_shiny'),
  ('jersey_hockey', 'pants_track_sequin'),
  ('jersey_hockey', 'pants_track_sidestripe'),
  ('jersey_hockey', 'shortsAndSlouchSocks'),
  ('jersey_hockey', 'shorts_skater_baggy'),
  ('jersey_hockey', 'skirt_denim_mini'),
  ('jersey_hockey', 'skirt_plaid_mini'),
  ('jersey_hockey', 'skirt_pleated_mini'),
  ('jersey_hockey', 'skirt_skater_floral'),
  ('jersey_hockey', 'tights_opaque'),
  ('knit_crewneck_chunky', 'armour_tassets'),
  ('knit_crewneck_chunky', 'armour_tassets_mail'),
  ('leggings_plain', 'socks_crew_white'),
  ('leggings_striped', 'socks_crew_white'),
  ('longShorts', 'socks_crew_white'),
  ('overalls_denim_baggy', 'socks_crew_white'),
  ('overalls_denim_strap_down', 'socks_crew_white'),
  ('pants_cargo_baggy', 'socks_crew_white'),
  ('pants_jogger_cuffed', 'socks_crew_white'),
  ('pants_leather_slim', 'socks_crew_white'),
  ('pants_parachute_shiny', 'socks_crew_white'),
  ('pants_track_sequin', 'socks_crew_white'),
  ('pants_track_sidestripe', 'socks_crew_white'),
  ('shirt_shooting_warmup', 'shorts_bike'),
  ('shirt_shooting_warmup', 'shorts_short'),
  ('shorts_skater_baggy', 'socks_crew_white'),
  ('sweat_crewneck_raglan', 'armour_tassets'),
  ('sweat_crewneck_raglan', 'armour_tassets_mail'),
  ('tee_boxy_oversized', 'shortsAndSlouchSocks'),
  ('tee_long_pocket', 'shortsAndSlouchSocks'),
  ('top_crop_tank', 'body'),
  ('top_tube', 'body'),
  ('vest_knit_argyle', 'body'),
  ('vest_knit_argyle', 'shirt_short_button'),
  ('vest_knit_argyle', 'shirt_short_button_pen'),
  ('vest_waistcoat_stars', 'body'),
];

/// Garments too big to go under others (nothing is let out for them:
/// those pairs are clashes).
const bulkyParts = <String>{'jersey_hockey'};

/// The pieces a piece in [slot] on [d] goes over: a jacket over every
/// top (but underclothes and jackets) and every bottom, a top over every
/// bottom, a bottom over every pair of socks (none of [bulkyParts]), cut
/// for [d] (by design: the last few kept).
final _underCache = <String, List<EquipPiece>>{};

List<EquipPiece> _piecesUnder(CharacterDesign d, String slot, FacetLook look) {
  final json = d.toJson()
    ..remove('top')
    ..remove('outer')
    ..remove('outerOpen')
    ..remove('bottom')
    ..remove('socks')
    ..remove('colors')
    ..remove('finishes');
  final key = '$slot ${look.textureScale} ${jsonEncode(json)}';
  if (_underCache[key] case final hit?) return hit;
  final out = [
    if (slot == pieceOuter)
      for (final top in FacetParts.fitting(PartSlot.top, d.body))
        if (!(top as TopPart).isOuter &&
            !_underTops.contains(top.id) &&
            !bulkyParts.contains(top.id))
          ?_equipPiece(d.copyWith(top: top.id), pieceTop, look, null, null),
    if (slot == pieceOuter || slot == pieceTop)
      for (final b in FacetParts.fitting(PartSlot.bottom, d.body))
        if (!_underBottoms.contains(b.id) && !bulkyParts.contains(b.id))
          ?_equipPiece(
            d.copyWith(bottom: b.id),
            pieceBottoms,
            look,
            null,
            null,
          ),
    if (slot == pieceBottoms)
      for (final sock in FacetParts.fitting(PartSlot.socks, d.body))
        ?_equipPiece(d.copyWith(socks: sock.id), pieceSocks, look, null, null),
  ];
  if (_underCache.length > 8) _underCache.remove(_underCache.keys.first);
  return _underCache[key] = out;
}

/// The bare body of [d] (in boxer shorts) but its zones [hidden], as
/// one mesh (null: none of it shows).
FacetMesh? _bareShowing(CharacterDesign d, List<String> hidden) {
  final bare = bareBodyDesign(d, Underclothes.boxerShorts);
  final zones = _bareCache[jsonEncode(bare.toJson())] ??= bareBodyZones(
    bare.toSpec(),
  );
  if (_bareCache.length > 8) _bareCache.remove(_bareCache.keys.first);
  final showing = [
    for (final e in zones.entries)
      if (!hidden.contains(e.key)) e.value,
  ];
  return showing.isEmpty ? null : _join(showing);
}

final _bareCache = <String, Map<String, FacetMesh>>{};

/// Piece [j] on [d] let out where a piece it goes over
/// (`_piecesUnder`, or [over]) would come within its [pieceClearance] of
/// it, by up to [pieceLetOutMax] (what of that piece it
/// [EquipPiece.covers] is hidden under it: not that; nor a top's hood
/// under a jacket: that lies over it, [pieceHood]).
EquipPiece _letOut(
  EquipPiece j,
  CharacterDesign d,
  FacetLook look, {
  List<EquipPiece>? over,
}) {
  final clearance = pieceClearance[j.slot]!;
  final covered = j.covers.toSet();
  final pieces = over ?? _piecesUnder(d, j.slot, look);
  final underMeshes = [
    for (final u in pieces)
      // (Zipped, a jacket is the top: the top is off under it.)
      if (!(j.replacesTop && u.slot == pieceTop))
        if (u.without(covered, cloth: true, hood: j.slot == pieceOuter)
            case final m when m.mesh.triangleCount > 0)
          m,
  ];
  final pieceCount = underMeshes.length;
  underMeshes.addAll([
    // (And the bare body where it shows round a top or a jacket: the
    // underpants' waistband under a short hem.)
    if (j.slot != pieceBottoms && j.slot != pieceHood)
      if (_bareShowing(d, j.hides) case final b? when b.mesh.triangleCount > 0)
        b,
  ]);
  final unders = [
    for (final m in underMeshes)
      PosedSurface(
        m.mesh.positions,
        m.mesh.normals,
        m.mesh.indices,
        m.joints,
        m.weights,
      ),
  ];
  final m = j.mesh;
  final p = m.mesh.positions, n = m.mesh.normals, idx = m.mesh.indices;
  final cloth = m.mesh.triangleCount - j.shadeTriangles;
  // (Itself, to look for from what is under it: its cloth.)
  final own = PosedSurface(
    p,
    n,
    Uint32List.sublistView(idx, 0, cloth * 3),
    m.joints,
    m.weights,
  );
  String key(int i) =>
      '${(p[i * 3] * 2000).round()},${(p[i * 3 + 1] * 2000).round()},'
      '${(p[i * 3 + 2] * 2000).round()}';
  final keys = [for (var i = 0; i < p.length ~/ 3; i++) key(i)];
  final facing = <String, Vector3>{};
  final bone = <String, int>{};
  final next = <String, Set<String>>{};
  for (var i = 0; i < keys.length; i++) {
    (facing[keys[i]] ??= Vector3.zero()).add(
      Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2]),
    );
    bone[keys[i]] ??= mainJoint(m.joints, m.weights, i);
  }
  for (var t = 0; t < idx.length ~/ 3; t++) {
    final c = [for (var k = 0; k < 3; k++) keys[idx[t * 3 + k]]];
    for (final a in c) {
      for (final b in c) {
        if (a != b) (next[a] ??= {}).add(b);
      }
    }
  }
  // (Looked for along each face's own direction at each corner, and
  // along the corner's mean direction, which it is moved along; a piece
  // under it that would need it let out more than [pieceLetOutMax] in
  // more than a few places is left out: that pair is a clash, and the
  // rest are not spoilt for it.)
  final need = <String, double>{};
  final starts = [
    for (var i = 0; i < keys.length; i++)
      Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]),
  ];
  for (final k in facing.keys) {
    facing[k]!.normalize();
  }
  for (final (ui, u) in unders.indexed) {
    final mine = <String, double>{}, edges = <String, double>{};
    void lookFor(String k, Vector3 q, Vector3 dir) {
      if (dir.length2 < 1e-12) return;
      final side = u.outside(q, bone[k]!, dir, reach: 0.08);
      if (side == null || clearance - side <= (mine[k] ?? 0)) return;
      mine[k] = clearance - side;
    }

    final looked = <String>{};
    for (var i = 0; i < keys.length; i++) {
      // (Not from its plates.)
      if (i ~/ 3 >= cloth) continue;
      final dir = Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2])..normalize();
      lookFor(keys[i], starts[i], dir);
      if (looked.add(keys[i])) lookFor(keys[i], starts[i], facing[keys[i]]!);
    }
    // And from each point of what is under it (its thin edges, a collar
    // or a cuff, may come through between its corners): what it comes
    // through is let out (all its corners) that far and its clearance.
    final um = underMeshes[ui];
    final up = um.mesh.positions, un = um.mesh.normals;
    final uFacing = <int, (Vector3, Vector3, int)>{};
    for (var i = 0; i < up.length ~/ 3; i++) {
      final k = _placeKeyOf(up, i);
      final e = uFacing[k] ??= (
        Vector3(up[i * 3], up[i * 3 + 1], up[i * 3 + 2]),
        Vector3.zero(),
        mainJoint(um.joints, um.weights, i),
      );
      e.$2.add(Vector3(un[i * 3], un[i * 3 + 1], un[i * 3 + 2]));
    }
    for (final (q, f, b) in uFacing.values) {
      if (f.length2 < 1e-12) continue;
      f.normalize();
      final side = own.outside(q, b, f);
      final t = own.lastHit;
      if (side == null || t == null || side <= 0) continue;
      final by = side + clearance;
      for (var c = 0; c < 3; c++) {
        final k = keys[idx[t * 3 + c]];
        if (by > (edges[k] ?? 0)) edges[k] = by;
      }
    }
    // (The bare body, last, is never left out: as far as it can be.)
    if (ui < pieceCount &&
        mine.values.where((v) => v > pieceLetOutMax).length > 8) {
      continue;
    }
    // (What comes through between its corners only adds to that: a
    // collar's or a cuff's edge, never enough to leave the piece out.)
    for (final e in edges.entries) {
      if (e.value > (mine[e.key] ?? 0)) mine[e.key] = e.value;
    }
    for (final e in mine.entries) {
      final by = math.min(e.value, pieceLetOutMax);
      if (by > (need[e.key] ?? 0)) need[e.key] = by;
    }
  }
  if (need.isEmpty) return j;
  // (Smoothed out over the faces round it, so the cloth swells rather
  // than buckles.)
  for (var pass = 0; pass < 2; pass++) {
    final grown = Map.of(need);
    for (final k in facing.keys) {
      final around = next[k] ?? const <String>{};
      if (around.isEmpty) continue;
      var sum = 0.0;
      for (final o in around) {
        sum += need[o] ?? 0;
      }
      final mean = sum / around.length;
      if (mean > (grown[k] ?? 0)) grown[k] = mean;
    }
    need
      ..clear()
      ..addAll(grown);
  }
  final out = Float32List.fromList(p);
  for (var i = 0; i < keys.length; i++) {
    final by = need[keys[i]];
    if (by == null) continue;
    final f = facing[keys[i]]!;
    out[i * 3] += f.x * by;
    out[i * 3 + 1] += f.y * by;
    out[i * 3 + 2] += f.z * by;
  }
  return EquipPiece(
    slot: j.slot,
    part: j.part,
    mount: j.mount,
    layer: j.layer,
    hides: j.hides,
    covers: j.covers,
    triangleZones: j.triangleZones,
    mesh: FacetMesh(
      Mesh(
        positions: out,
        normals: m.mesh.normals,
        uvs: m.mesh.uvs,
        indices: m.mesh.indices,
        colors: m.mesh.colors,
        sortOffsets: m.mesh.sortOffsets,
      ),
      m.joints,
      m.weights,
      cloth: m.cloth,
    ),
    texture: j.texture,
    textureWidth: j.textureWidth,
    textureHeight: j.textureHeight,
    doubleSided: j.doubleSided,
    depthBias: j.depthBias,
    clearTriangles: j.clearTriangles,
    clearColor: j.clearColor,
    clearTint: j.clearTint,
    clearLook: j.clearLook,
    clearTextured: j.clearTextured,
    movers: j.movers,
    hem: j.hem,
    shadeTriangles: j.shadeTriangles,
    hoodTriangles: j.hoodTriangles,
    replacesTop: j.replacesTop,
  );
}

/// The bare body's zones its underpants are in (their waistband, seat
/// and legs): bottoms take them whole, cloth and skin as the creator
/// paints them with those bottoms on, so the underpants never show
/// round bottoms that sit lower or end higher (low shorts, skirts).
const _underZones = {'belly', 'hips', 'thighL', 'thighR'};

/// How much of the way a top's or jacket's cloth below the hip joints
/// follows the thigh on its side, at most (by [_thighReach] down; in
/// from the side to the leg's middle, less).
const _thighFollow = 0.6;

/// How far below the hip joints (as a part of the thigh) the cloth
/// follows the thigh fully ([_thighFollow]).
const _thighReach = 0.35;

/// [m] (a top's or jacket's trunk, hem and tails) with its cloth below
/// the hip joints following the thighs a part of the way, as a coat's
/// skirt does (`coat_long.dart`): a thigh lifted in a kick lifts the
/// hem in front of it instead of coming through it. Arms are left as
/// they are.
FacetMesh _followThighs(FacetMesh m, FacetSpec s) {
  final p = m.mesh.positions;
  final joints = Uint16List.fromList(m.joints);
  final weights = Float32List.fromList(m.weights);
  final thigh = s.legTopY - s.kneeY;
  var changed = false;
  for (var i = 0; i < p.length ~/ 3; i++) {
    final x = p[i * 3], y = p[i * 3 + 1];
    if (y >= s.legTopY) continue;
    final main = mainJoint(m.joints, m.weights, i);
    if (main != FJ.hips && main < facetJoints.length) continue;
    final f = ((s.legTopY - y) / (_thighReach * thigh)).clamp(0.0, 1.0);
    final side = (x.abs() / math.max(1e-6, s.legX)).clamp(0.0, 1.0);
    final k = _thighFollow * f * side;
    if (k < 0.01) continue;
    final leg = x >= 0 ? FJ.upperLegL : FJ.mirror(FJ.upperLegL);
    // (Its weights scaled down; the thigh's added in its own slot, or
    // in place of the least.)
    var slot = -1, least = 0;
    for (var q = 0; q < 4; q++) {
      weights[i * 4 + q] *= 1 - k;
      if (joints[i * 4 + q] == leg) slot = q;
      if (weights[i * 4 + q] < weights[i * 4 + least]) least = q;
    }
    if (slot < 0) {
      slot = least;
      final lost = weights[i * 4 + slot];
      joints[i * 4 + slot] = leg;
      weights[i * 4 + slot] = 0;
      // (What the least had goes to the biggest.)
      var big = 0;
      for (var q = 0; q < 4; q++) {
        if (weights[i * 4 + q] > weights[i * 4 + big]) big = q;
      }
      weights[i * 4 + big] += lost;
    }
    weights[i * 4 + slot] += k;
    changed = true;
  }
  return changed ? FacetMesh(m.mesh, joints, weights, cloth: m.cloth) : m;
}

/// Where corner [i] of [p] is, to half a millimetre, as one number.
int _placeKeyOf(Float32List p, int i) =>
    (((p[i * 3] * 2000).round() + 32768) << 32) |
    (((p[i * 3 + 1] * 2000).round() + 32768) << 16) |
    ((p[i * 3 + 2] * 2000).round() + 32768);

/// [j] with [mesh] in place of its own (the same triangles moved).
EquipPiece _withMesh(EquipPiece j, FacetMesh mesh) => EquipPiece(
  slot: j.slot,
  part: j.part,
  mount: j.mount,
  layer: j.layer,
  hides: j.hides,
  covers: j.covers,
  triangleZones: j.triangleZones,
  mesh: mesh,
  texture: j.texture,
  textureWidth: j.textureWidth,
  textureHeight: j.textureHeight,
  doubleSided: j.doubleSided,
  depthBias: j.depthBias,
  clearTriangles: j.clearTriangles,
  clearColor: j.clearColor,
  clearTint: j.clearTint,
  clearLook: j.clearLook,
  clearTextured: j.clearTextured,
  movers: j.movers,
  hem: j.hem,
  shadeTriangles: j.shadeTriangles,
  hoodTriangles: j.hoodTriangles,
  replacesTop: j.replacesTop,
);

EquipPiece? _bottomPiece(CharacterDesign d, FacetLook look, String end) {
  if (_underBottoms.contains(d.bottom)) return null;
  final part = FacetParts.bottom(d.bottom);
  if (part == null) return null;
  // (Over the standard shoe; over bare feet, and tucked in from there.)
  final worn = _wearing(
    d.copyWith(
      shoes: switch (end) {
        hemOver => hemOverShoe,
        hemInside || hemBare => barefootId,
        _ => d.shoes,
      },
    ),
    pieceBottoms,
  );
  final s = worn.toSpec();
  final page = paintBody(s, look.textureScale);
  final flat = _flatOf(s, page, look.textureScale);
  // (Bare skin to tell the cloth from: in boxers, and in underwear.)
  final refs = [
    for (final u in _underBottoms)
      _flatBody(worn.copyWith(bottom: u).toSpec(), look.textureScale),
  ];
  bool cloth(FacetMesh m, int t) =>
      refs.every((r) => _differs(m, t, flat, r, look.textureScale));

  final torso = FacetBuilder(Tex.page.toDouble());
  buildTorso(
    torso,
    s,
    FacetBuilder(Tex.page.toDouble()),
    FacetBuilder(Tex.page.toDouble()),
  );
  final legs = FacetBuilder(Tex.page.toDouble())..apart = true;
  final hem = FacetBuilder(Tex.page.toDouble());
  for (final side in [1.0, -1.0]) {
    buildLeg(legs, s, side, hem: hem);
  }
  final skirt = FacetBuilder(Tex.page.toDouble());
  // (Its own shade under the hem, if it has one: the top's is the top's.)
  final shade = FacetBuilder(Tex.page.toDouble());
  part.buildExtra?.call(skirt, shade, s);
  // Its plates in glass (glass tassets), first: see-through.
  final glassTint = clearTint(s.clear[CharacterDesign.bottomClear]);
  final glass = FacetBuilder(Tex.page.toDouble());
  if (glassTint != null) part.buildGlass?.call(glass, s);
  final whole = torso.build();
  final t = _pick(whole, (i) => _inTorso(whole, i));
  final l = _join([legs.build(), if (hem.triangleCount > 0) hem.build()]);
  final hides = <String>[], covers = <String>[];
  var mesh = _join([
    if (glass.triangleCount > 0) glass.build(),
    _cover(
      t,
      (i) => cloth(t, i),
      (y) => bareTrunkZoneAt(s, y),
      hides,
      covers,
      sided: false,
      always: _underZones,
    ),
    _cover(
      l,
      (i) => cloth(l, i),
      (y) => bareLegZoneAt(s, y),
      hides,
      covers,
      always: _underZones,
    ),
    if (skirt.triangleCount > 0) skirt.build(),
    if (shade.triangleCount > 0) shade.build(),
  ]);
  // (Tucked in: what is inside every boot's shaft is left out. Not a
  // skirt's: its legs are bare.)
  final tuck = end == hemInside && part.buildExtra == null;
  if (tuck) {
    final shin = s.kneeY - s.ankleY;
    final cut = s.kneeY - (_lowestShaftT(worn) - 1) * shin - _tuckCut;
    mesh = _pick(mesh, (t) {
      for (var k = 0; k < 3; k++) {
        if (mesh.mesh.positions[mesh.mesh.indices[t * 3 + k] * 3 + 1] >= cut) {
          return true;
        }
      }
      return false;
    });
  }
  if (mesh.mesh.triangleCount == 0) return null;
  final piece = _letOut(
    _finish(
      slot: pieceBottoms,
      part: part,
      mount: 'skin',
      layer: 1,
      hides: hides,
      covers: covers,
      spec: s,
      hem: end,
      shadeTriangles: tuck ? 0 : shade.triangleCount,
      parts: [(mesh, page, false)],
      scale: look.textureScale,
    ),
    d,
    look,
  );
  if (glass.triangleCount > 0) {
    return _seeThrough(
      piece,
      glass.triangleCount,
      glassTint!,
      facetClearLook(PartSlot.bottom.name, glassTint),
      textured: facetClearPage(s, PartSlot.bottom.name) != null,
    );
  }
  // (Tucked in last: what is let out and set off the body is the
  // cloth over the boot's top; under it, it goes in.)
  return tuck ? _withMesh(piece, _tuckIn(piece.mesh, s, worn)) : piece;
}

// ----------------------------------------------------------- hem ends

/// The ends bottoms' legs come in (equip plan, "hems over shoes"): laid
/// over a shoe ([hemOver]: over [hemOverShoe], as the creator lays them
/// over any shoe), tucked into a boot's shaft ([hemInside]), or over
/// bare feet ([hemBare]). Each shoe piece says which it takes
/// ([EquipPiece.hem], [shoeHemEnd]); a game shows that end.
const hemOver = 'over', hemInside = 'inside', hemBare = 'bare';
const pieceHemEnds = [hemOver, hemInside, hemBare];

/// The shoe the [hemOver] end is laid over: the chunkiest everyday
/// shoe, so it lies round the others' heels and insteps too.
const hemOverShoe = 'shoe_sneaker_white_chunky';

/// How far up the shin (1: the knee, 2: the ankle) a shoe's top must
/// reach for the bottoms to go into it ([hemInside]): a boot's shaft.
const bootShaftT = 1.8;

/// How far up the shin (as [bootShaftT]) a tucked leg ([hemInside])
/// widens back to its own cut, from the top of the tallest shaft.
const _tuckBlend = 0.12;

/// How far (metres) out of the bare leg a tucked leg stays.
const _tuckGap = 0.001;

/// How far up the shin (1: the knee, 2: the ankle) [s]'s shoe reaches.
double _shoeTopT(FacetSpec s) =>
    1 + (s.kneeY - s.shoeH) / math.max(1e-6, s.kneeY - s.ankleY);

/// Which end of the bottoms the shoe [s] wears takes ([pieceHemEnds]):
/// the same on every body (as the shoe reaches on the Large frame, if
/// it fits it).
String shoeHemEnd(FacetSpec s) {
  // (The base set's shoes are worn as their style, which is their id.)
  final id = s.shoePart ?? s.shoes.name;
  if (id == barefootId) return hemBare;
  String by(FacetSpec on) => _shoeTopT(on) <= bootShaftT ? hemInside : hemOver;
  return _hemEnds[id] ??= switch ((
    facetBaseDesigns.where((d) => d.body == 'lean').firstOrNull,
    FacetParts.shoes(id),
  )) {
    (final ref?, final p?) when p.fitsBody(ref.body) => by(
      ref.copyWith(shoes: id).toSpec(),
    ),
    _ => by(s),
  };
}

final _hemEnds = <String, String>{};

/// The tallest shaft of the shoes that take [hemInside] on [worn]'s body
/// (how far up the shin, as [bootShaftT]).
double _tallestShaftT(CharacterDesign worn) {
  var t = 2.0;
  for (final p in FacetParts.fitting(PartSlot.shoes, worn.body)) {
    final s = worn.copyWith(shoes: p.id).toSpec();
    if (shoeHemEnd(s) == hemInside) t = math.min(t, _shoeTopT(s));
  }
  return t;
}

/// The lowest top of the shafts of the shoes that take [hemInside] on
/// [worn]'s body (as [bootShaftT]).
double _lowestShaftT(CharacterDesign worn) {
  var t = 1.0;
  for (final p in FacetParts.fitting(PartSlot.shoes, worn.body)) {
    final s = worn.copyWith(shoes: p.id).toSpec();
    if (shoeHemEnd(s) == hemInside) t = math.max(t, _shoeTopT(s));
  }
  return t;
}

/// How far (metres) under the lowest boot's top a tucked leg ends.
const _tuckCut = 0.015;

/// The legs [l] of bottoms on [s] (built over bare feet) tucked in: from
/// the top of the tallest boot's shaft down, no wider than the bare leg
/// (and [_tuckGap]), widening back to their own cut over [_tuckBlend]
/// above it.
FacetMesh _tuckIn(FacetMesh l, FacetSpec s, CharacterDesign worn) {
  // The bare leg's rings (the left; the right mirrors it): middle and
  // half widths across and front to back, by height.
  final bare = FacetBuilder(Tex.page.toDouble());
  buildLeg(bare, worn.copyWith(bottom: 'under_boxers').toSpec(), 1);
  final bp = bare.build().mesh.positions;
  final rows = <int, List<Vector3>>{};
  for (var i = 0; i < bp.length ~/ 3; i++) {
    final v = Vector3(bp[i * 3], bp[i * 3 + 1], bp[i * 3 + 2]);
    (rows[(v.y * 1000).round()] ??= []).add(v);
  }
  final rings = <(double, double, double, double, double)>[]; // y x z rx rz
  for (final e in rows.entries) {
    if (e.value.length < 3) continue;
    var x = 0.0, z = 0.0;
    for (final v in e.value) {
      x += v.x;
      z += v.z;
    }
    x /= e.value.length;
    z /= e.value.length;
    var rx = 0.0, rz = 0.0;
    for (final v in e.value) {
      rx = math.max(rx, (v.x - x).abs());
      rz = math.max(rz, (v.z - z).abs());
    }
    if (rx < 1e-3 || rz < 1e-3) continue;
    rings.add((e.key / 1000, x, z, rx, rz));
  }
  if (rings.isEmpty) return l;
  rings.sort((a, b) => a.$1.compareTo(b.$1));
  (double, double, double, double) at(double y) {
    if (y <= rings.first.$1) {
      final r = rings.first;
      return (r.$2, r.$3, r.$4, r.$5);
    }
    for (var i = 1; i < rings.length; i++) {
      final a = rings[i - 1], b = rings[i];
      if (y > b.$1) continue;
      final k = (y - a.$1) / math.max(1e-6, b.$1 - a.$1);
      double mix(double p, double q) => p + (q - p) * k;
      return (
        mix(a.$2, b.$2),
        mix(a.$3, b.$3),
        mix(a.$4, b.$4),
        mix(a.$5, b.$5),
      );
    }
    final r = rings.last;
    return (r.$2, r.$3, r.$4, r.$5);
  }

  final shin = s.kneeY - s.ankleY;
  double yAt(double t) => s.kneeY - (t - 1) * shin;
  final top = yAt(_tallestShaftT(worn)), blendTop = top + _tuckBlend * shin;
  final p = Float32List.fromList(l.mesh.positions);
  for (var i = 0; i < p.length ~/ 3; i++) {
    final y = p[i * 3 + 1];
    if (y >= blendTop) continue;
    final k = y <= top
        ? 1.0
        : 1 - ((y - top) / (blendTop - top)).clamp(0.0, 1.0);
    final side = p[i * 3] < 0 ? -1.0 : 1.0;
    final (cx, cz, rx, rz) = at(y);
    final dx = p[i * 3] * side - cx, dz = p[i * 3 + 2] - cz;
    final r = math.sqrt(dx * dx + dz * dz);
    if (r < 1e-6) continue;
    final ca = dx / r, sa = dz / r;
    final edge = 1 / math.sqrt(ca * ca / (rx * rx) + sa * sa / (rz * rz));
    final want = edge + _tuckGap;
    if (r <= want) continue;
    final nr = r + (want - r) * k * k * (3 - 2 * k);
    p[i * 3] = (cx + ca * nr) * side;
    p[i * 3 + 2] = cz + sa * nr;
  }
  return FacetMesh(
    Mesh(
      positions: p,
      normals: l.mesh.normals,
      uvs: l.mesh.uvs,
      indices: l.mesh.indices,
      colors: l.mesh.colors,
      sortOffsets: l.mesh.sortOffsets,
    ),
    l.joints,
    l.weights,
    cloth: l.cloth,
  );
}

EquipPiece? _sockPiece(CharacterDesign d, FacetLook look) {
  // ('plain': as the bottom wears them, part of the bottom.)
  if (d.socks == 'plain') return null;
  final part = FacetParts.find(PartSlot.socks, d.socks);
  if (part is! SockPart) return null;
  final worn = _wearing(d, pieceSocks);
  final s = worn.toSpec();
  final page = paintBody(s, look.textureScale);
  final flat = _flatOf(s, page, look.textureScale);
  final plain = _flatBody(
    worn.copyWith(socks: 'plain').toSpec(),
    look.textureScale,
  );
  final legs = FacetBuilder(Tex.page.toDouble())..apart = true;
  final hem = FacetBuilder(Tex.page.toDouble());
  final tube = FacetBuilder(Tex.page.toDouble())..apart = true;
  for (final side in [1.0, -1.0]) {
    buildLeg(legs, s, side, hem: hem);
    part.build?.call(tube, s, side);
  }
  final l = _join([legs.build(), if (hem.triangleCount > 0) hem.build()]);
  final hides = <String>[], covers = <String>[];
  final mesh = _join([
    // Painted on the leg: where the leg's picture is not bare.
    _cover(
      l,
      (i) => _differs(l, i, flat, plain, look.textureScale),
      (y) => bareLegZoneAt(s, y),
      hides,
      covers,
    ),
    if (tube.triangleCount > 0) tube.build(),
  ]);
  if (mesh.mesh.triangleCount == 0) return null;
  // (Greaves close all round the shin below the knee: what is under them
  // there, skin or trouser leg, is tucked in.)
  if (part.overBottoms) {
    for (final z in ['shinTopL', 'shinTopR']) {
      if (!hides.contains(z)) hides.add(z);
      if (!covers.contains(z)) covers.add(z);
    }
  }
  return _finish(
    slot: pieceSocks,
    part: part,
    mount: 'skin',
    layer: part.overBottoms ? 2 : 0,
    hides: hides,
    covers: covers,
    spec: s,
    parts: [(mesh, page, false)],
    scale: look.textureScale,
  );
}

EquipPiece? _shoePiece(CharacterDesign d, FacetLook look) {
  if (d.shoes == barefootId) return null;
  final part = FacetParts.shoes(d.shoes);
  if (part == null) return null;
  final worn = _wearing(d, pieceFeet);
  final s = worn.toSpec();
  final b = FacetBuilder(Tex.page.toDouble());
  for (final side in [1.0, -1.0]) {
    buildShoe(b, s, side);
  }
  if (b.triangleCount == 0) return null;
  final mesh = b.build();
  final hides = ['footL', 'footR'];
  final knee = s.kneeY, ankle = s.ankleY;
  if (s.shoeH >= knee - 0.5 * (knee - ankle) - 1e-3) {
    hides.addAll(['shinBottomL', 'shinBottomR']);
  }
  return _finish(
    slot: pieceFeet,
    part: part,
    mount: 'skin',
    // (Over the socks; built round the foot, not on it: no gap.)
    layer: 1,
    gap: 0,
    hides: hides,
    covers: hides,
    spec: s,
    hem: shoeHemEnd(s),
    parts: [(mesh, paintBody(s, look.textureScale), false)],
    scale: look.textureScale,
  );
}

EquipPiece? _accessoryPiece(
  CharacterDesign d,
  PartSlot slot,
  FacetModel Function() dressed,
  FacetLook look,
) {
  if (FacetParts.accessoryOf(d.toSpec(), slot) == null) return null;
  final model = dressed();
  final s = model.spec;
  final a = FacetParts.accessoryOf(s, slot)!;
  final own = FacetBuilder((a.gear ? Tex.gearPage : Tex.page).toDouble());
  final hat = FacetBuilder(Tex.page.toDouble());
  final clear = <String, FacetBuilder>{};
  HairFit.collect(
    () => buildHairAndAccessories(
      FacetBuilder(Tex.page.toDouble()),
      // (Only a hat's own piece takes what is built as a hat: with no
      // hat worn, a hair's own cap is built there too, and is the hair's.)
      slot == PartSlot.head ? hat : FacetBuilder(Tex.page.toDouble()),
      own,
      s,
      gear: own,
      clear: clear,
      only: (x) => x.slot == slot,
    ),
  );
  // What of it is see-through (glass or clear plastic: lenses, jewellery,
  // a glass hat), first: as the creator draws it.
  final see = clear[slot.name];
  final seeTint = clearTint(s.clear[slot.name]);
  // Its moving parts, after the rest of it, each a run of its own
  // triangles (in own's count: [EquipPiece.movers]).
  final runs = <EquipMover>[];
  for (final (i, (m, _)) in model.movers.indexed) {
    if (model.moverSlots[i] != slot.name || m.gear != a.gear) continue;
    final b = FacetBuilder(own.pageSize);
    m.build(b);
    b.follow(Wt(m.joint));
    runs.add(
      EquipMover(m, own.triangleCount, b.triangleCount, clear: seeTint != null),
    );
    own.addAll(b);
  }
  // What of it is painted on the body's picture (a belt round the
  // waistband): the body where the picture differs without it, standing
  // off the clothes.
  final without = d.copyWith(
    accessories: {...d.accessories}..remove(slot),
    necklaces: slot == PartSlot.neck ? const [] : null,
  );
  final bare = _flatBody(without.toSpec(), look.textureScale);
  final flat = _flatOf(model.spec, model.bodyPage, look.textureScale);
  final body = _join([model.parts['body']!, ?model.parts['hem']]);
  final painted = _pick(
    body,
    // (Any of it: a belt is a thin band. Never the underside of a hem
    // over it: a long top's flare takes the rows under its hem, where the
    // belt is painted, and hides it there.)
    (t) =>
        !_facesDown(body, t) &&
        _differs(body, t, flat, bare, look.textureScale, votes: 1),
  );
  // (Its picture there is only its own texels: the rest of those
  // triangles, the clothes it lies on, is left see-through, so a belt
  // never brings a band of the outfit's trousers onto other bottoms. Its
  // own: where the picture differs without it, and does not change with
  // the top's and the bottoms' colours (where wearing it changed the
  // clothes' own paint, a trouser's waistband under a belt).)
  final page = model.bodyPage;
  final reclothed = _flatBody(
    d
        .copyWith(
          colors: {
            ...d.colors,
            ColorScope.key(ColorScope.top, ColorChannel.top): _seatProbe,
            ColorScope.key(ColorScope.top, ColorChannel.topShade):
                _seatProbeShade,
            ColorScope.key(ColorScope.bottom, ColorChannel.bottom): _seatProbe,
            ColorScope.key(ColorScope.bottom, ColorChannel.bottomShade):
                _seatProbeShade,
          },
        )
        .toSpec(),
    look.textureScale,
  );
  final paintedPage = Uint32List(page.length);
  for (var i = 0; i < page.length; i++) {
    if (flat[i] != bare[i] && flat[i] == reclothed[i]) {
      paintedPage[i] = page[i];
    }
  }
  final bend = bendingSlots.contains(slot);
  // (What lies on the body, built over the clothes as the creator has
  // them, stands off as far as a jacket does: it stays over one.)
  final hugs = _huggingSlots.contains(slot);
  final parts = <(FacetMesh, Uint32List, bool)>[
    if (see != null && see.triangleCount > 0 && seeTint != null)
      (
        _setOut(see.build(), hugs ? pieceLayerGap[3] : 0),
        a.gear ? model.gearPage! : model.bodyPage,
        a.gear,
      ),
    if (own.triangleCount > 0)
      (
        _setOut(own.build(), hugs ? pieceLayerGap[3] : 0),
        a.gear ? model.gearPage! : model.bodyPage,
        a.gear,
      ),
    if (hat.triangleCount > 0) (hat.build(), model.bodyPage, false),
    if (painted.mesh.triangleCount > 0)
      (_setOut(painted, pieceLayerGap[4]), paintedPage, false),
  ];
  if (parts.isEmpty) return null;
  // (The see-through part comes first: the runs are after it.)
  final runFrom = see != null && see.triangleCount > 0 && seeTint != null
      ? see.triangleCount
      : 0;
  final piece = _finish(
    movers: [
      for (final r in runs)
        EquipMover(r.mover, runFrom + r.first, r.count, clear: r.clear),
    ],
    slot: slot.name,
    part: a,
    mount: bend || painted.mesh.triangleCount > 0 ? 'skin' : 'attach',
    doubleSided: slot != PartSlot.head,
    // (Built over the clothes as the creator has it: no gap of its own;
    // it is drawn as the creator draws it, a little ahead: [depthBias].)
    layer: 4,
    gap: 0,
    depthBias: hat.triangleCount > 0
        ? pieceBiasHat
        : a.gear
        ? pieceBiasGear
        : pieceBiasAccessory,
    hides: const [],
    spec: s,
    parts: parts,
    scale: look.textureScale,
  );
  final clearN = see != null && seeTint != null ? see.triangleCount : 0;
  // The hair under a hat that presses it, as it is built with the hat on.
  final hairMesh = model.parts['hair'];
  if (slot != PartSlot.head ||
      (a.hatLine == null && a.pressHair == null) ||
      hairMesh == null ||
      hairMesh.mesh.triangleCount == 0) {
    // (Its see-through tint also when only its moving parts take it.)
    return seeTint != null
        ? _seeThrough(
            piece,
            clearN,
            seeTint,
            facetClearLook(slot.name, seeTint),
            textured: facetClearPage(s, slot.name) != null,
          )
        : piece;
  }
  final hair = _finish(
    slot: 'hair',
    part: FacetParts.hairOf(s),
    mount: 'skin',
    layer: 0,
    gap: 0,
    doubleSided: true,
    depthBias: pieceBiasHair,
    hides: const [],
    spec: s,
    parts: [(hairMesh, model.bodyPage, false)],
    scale: look.textureScale,
  );
  return EquipPiece(
    slot: piece.slot,
    part: piece.part,
    mount: piece.mount,
    layer: piece.layer,
    hides: piece.hides,
    covers: piece.covers,
    triangleZones: piece.triangleZones,
    mesh: piece.mesh,
    texture: piece.texture,
    textureWidth: piece.textureWidth,
    textureHeight: piece.textureHeight,
    doubleSided: piece.doubleSided || clearN > 0,
    depthBias: piece.depthBias,
    clearTriangles: clearN,
    clearColor: clearN > 0 ? seeTint!.color : 0,
    clearTint: seeTint,
    clearLook: seeTint == null ? null : facetClearLook(slot.name, seeTint),
    clearTextured: facetClearPage(s, slot.name) != null,
    hair: hair,
    movers: piece.movers,
  );
}

// ------------------------------------------------------------- helpers

/// The height of the lowest ring of the top [d] wears on [s] (its hem):
/// the torso's rings under it are the seat of what is worn below.
double _topHemY(CharacterDesign d, FacetSpec s) {
  // (What is worn over a top has the torso's rings: its own hem.)
  final outerP = FacetParts.top(d.outer);
  final topP = outerP != null && outerP.ownUnder
      ? outerP
      : FacetParts.top(d.top);
  final bodyP = FacetParts.body(d.body);
  final bottomP = FacetParts.bottom(d.bottom);
  final fit = topP?.fit;
  if (topP == null ||
      bodyP == null ||
      bottomP == null ||
      fit == null ||
      topP.shapes.containsKey(d.body)) {
    return s.torso.first.y;
  }
  final form = bodyP.form;
  final hem = fit(form).torso.first;
  final n = topP.joinsSeat
      ? seatRings(form, hem.y, hem, within: 1, ease: bottomP.seatEase).length -
            1
      : seatRings(
          form,
          hem.y + 0.005,
          hem,
          within: 0.92,
          ease: bottomP.seatEase,
        ).length;
  return n < s.torso.length ? s.torso[n].y : s.torso.first.y;
}

/// The model of [s] the pieces are cut from: its facets' own normals in
/// every style (a piece is set out and fitted along them), so a piece's
/// shape never depends on the style; a painted piece's light is rounded
/// once it is cut ([equipPiece]).
FacetModel _cutModel(FacetSpec s, FacetLook look) =>
    FacetModel.holding(s, look, smoothLight: false);

final _cutModels = Expando<FacetModel>();

/// The body page of [s] as the pieces are cut by: the base set's own
/// flat picture, whatever the character's style. What is cloth and what
/// is skin is told by where two pictures differ, texel for texel; a
/// painted page's brush work runs a little over every edge, so the cut
/// is made on the flat pictures and is the same in every style (the
/// piece's own picture is the style's).
Uint32List _flatBody(FacetSpec s, int scale) => paintBody(
  s.style == FacetStyle.classic ? s : s.withLook(style: FacetStyle.classic),
  scale,
);

/// [page] (the body page of [s]) as the pieces are cut by ([_flatBody]).
Uint32List _flatOf(FacetSpec s, Uint32List page, int scale) =>
    s.style == FacetStyle.classic ? page : _flatBody(s, scale);

/// An arm painted bare, on its own page.
Uint32List _skinArm(FacetSpec s, int scale) {
  final p = Painter(Tex.page, scale)..region(Tex.arm);
  paintArmSkin(p, s.inScope(ColorScope.top), 0);
  if (scale == 1) p.to15Bit();
  return p.px;
}

/// Whether [votes] of 4 points of triangle [t] of [m] (most, by default)
/// show other texels on [a] than on [b] (pages [Tex.page] x [scale] square).
bool _differs(
  FacetMesh m,
  int t,
  Uint32List a,
  Uint32List b,
  int scale, {
  int votes = 3,
}) {
  final uv = m.mesh.uvs, ix = m.mesh.indices;
  final size = Tex.page * scale;
  final c = [for (var k = 0; k < 3; k++) ix[t * 3 + k]];
  final mu = (uv[c[0] * 2] + uv[c[1] * 2] + uv[c[2] * 2]) / 3;
  final mv = (uv[c[0] * 2 + 1] + uv[c[1] * 2 + 1] + uv[c[2] * 2 + 1]) / 3;
  var seen = 0;
  for (final (u, v) in [
    (mu, mv),
    for (final i in c) ((mu + uv[i * 2]) / 2, (mv + uv[i * 2 + 1]) / 2),
  ]) {
    final x = (u * size).floor().clamp(0, size - 1);
    final y = (v * size).floor().clamp(0, size - 1);
    if (a[y * size + x] != b[y * size + x]) seen++;
  }
  return seen >= votes;
}

bool _inTorso(FacetMesh m, int t) => _inRect(m, t, Tex.torso);

/// Whether triangle [t] of [m] is on a piece of hanging cloth's grid
/// (`FacetMesh.cloth`).
bool _onClothGrid(FacetMesh m, int t) {
  final cl = m.cloth;
  if (cl == null) return false;
  for (var k = 0; k < 3; k++) {
    if (cl[m.mesh.indices[t * 3 + k] * 4] >= 0) return true;
  }
  return false;
}

/// The texels triangle [t] of [m] is pictured on (a page [unit] texels
/// square), a texel round them: x0, y0, x1, y1.
List<int> _texelBox(FacetMesh m, int t, int unit) {
  final uv = m.mesh.uvs, ix = m.mesh.indices;
  var x0 = unit, y0 = unit, x1 = 0, y1 = 0;
  for (var c = 0; c < 3; c++) {
    final i = ix[t * 3 + c];
    final x = uv[i * 2] * unit, y = uv[i * 2 + 1] * unit;
    x0 = math.min(x0, x.floor() - 1);
    y0 = math.min(y0, y.floor() - 1);
    x1 = math.max(x1, x.ceil() + 1);
    y1 = math.max(y1, y.ceil() + 1);
  }
  return [
    x0.clamp(0, unit),
    y0.clamp(0, unit),
    x1.clamp(0, unit),
    y1.clamp(0, unit),
  ];
}

/// [box] grown to take in [other].
void _grow(List<int> box, List<int> other) {
  box[0] = math.min(box[0], other[0]);
  box[1] = math.min(box[1], other[1]);
  box[2] = math.max(box[2], other[2]);
  box[3] = math.max(box[3], other[3]);
}

/// Whether triangle [t] of [m] is pictured in [r] of the body page.
bool _inRect(FacetMesh m, int t, TexRect r) {
  final (u, v) = _uvMiddle(m, t);
  const p = Tex.page;
  return u * p >= r.x && u * p < r.x + r.w && v * p >= r.y && v * p < r.y + r.h;
}

(double, double) _uvMiddle(FacetMesh m, int t) {
  final uv = m.mesh.uvs, ix = m.mesh.indices;
  var u = 0.0, v = 0.0;
  for (var k = 0; k < 3; k++) {
    u += uv[ix[t * 3 + k] * 2] / 3;
    v += uv[ix[t * 3 + k] * 2 + 1] / 3;
  }
  return (u, v);
}

Vector3 _middle(FacetMesh m, int t) {
  final p = m.mesh.positions, ix = m.mesh.indices;
  final out = Vector3.zero();
  for (var k = 0; k < 3; k++) {
    final i = ix[t * 3 + k];
    out.x += p[i * 3] / 3;
    out.y += p[i * 3 + 1] / 3;
    out.z += p[i * 3 + 2] / 3;
  }
  return out;
}

/// The triangles of [m] (limbs, or the trunk if not [sided]) a garment
/// covers: in each zone (`bareZoneNames`, by the middles of the
/// triangles) that is mostly [cloth], all of them (that zone is hidden:
/// added to [hides]; where the garment does not reach, its own picture
/// shows the skin); elsewhere only its cloth. Zones all cloth are added
/// to [covers]. The zones [always] are taken whole whatever is on them.
FacetMesh _cover(
  FacetMesh m,
  bool Function(int t) cloth,
  String Function(double y) zoneAt,
  List<String> hides,
  List<String> covers, {
  bool sided = true,
  Set<String> always = const {},
}) {
  final n = m.mesh.triangleCount;
  final zone = List<String>.generate(n, (t) {
    final c = _middle(m, t);
    return zoneAt(c.y) + (sided ? (c.x > 0 ? 'L' : 'R') : '');
  });
  final isCloth = List<bool>.generate(n, cloth);
  final all = <String, int>{}, covered = <String, int>{};
  for (var t = 0; t < n; t++) {
    all[zone[t]] = (all[zone[t]] ?? 0) + 1;
    if (isCloth[t]) covered[zone[t]] = (covered[zone[t]] ?? 0) + 1;
  }
  final hidden = {
    for (final z in all.keys)
      if ((covered[z] ?? 0) >= coverShare * all[z]! || always.contains(z)) z,
  };
  // (A few cloth triangles alone in a zone it does not hide are a fleck
  // of paint across a seam, the binding of a sleeveless top's armhole:
  // no part of the garment, left on the body.)
  for (var t = 0; t < n; t++) {
    if (isCloth[t] &&
        !hidden.contains(zone[t]) &&
        covered[zone[t]]! < loneCloth) {
      isCloth[t] = false;
    }
  }
  hides.addAll(hidden);
  covers.addAll([
    for (final z in all.keys)
      if ((covered[z] ?? 0) >= fullCoverShare * all[z]!) z,
  ]);
  return _pick(m, (t) => isCloth[t] || hidden.contains(zone[t]));
}

/// The zone of the bare body (`bareZoneNames`) triangle [t] of a piece
/// [m] cut for [spec] is in: by the joint its first corner follows most
/// and the height of its middle.
String pieceZoneOf(FacetSpec spec, FacetMesh m, int t) {
  final i = m.mesh.indices[t * 3];
  final j = mainJoint(m.joints, m.weights, i);
  final y = _middle(m, t).y;
  final side = FJ.mirror(j) > j ? 'L' : 'R';
  return switch (j) {
    FJ.handL || 10 => 'hand$side',
    FJ.footL || 16 => 'foot$side',
    >= FJ.upperArmL && <= 9 => '${bareArmZoneAt(spec, y)}$side',
    >= FJ.upperLegL && <= 15 => '${bareLegZoneAt(spec, y)}$side',
    _ => bareTrunkZoneAt(spec, y),
  };
}

/// The triangles [keep] of [m] (their corners copied).
/// A triangle facing down more than this (its normal's height, of 1) is
/// an underside: a hem's flare seen from below, never what lies on the
/// body.
const _downward = 0.6;

/// Whether triangle [t] of [m] faces down ([_downward]).
bool _facesDown(FacetMesh m, int t) {
  final src = m.mesh;
  var y = 0.0, len = 0.0;
  final n = [0.0, 0.0, 0.0];
  for (var k = 0; k < 3; k++) {
    final i = src.indices[t * 3 + k];
    for (var a = 0; a < 3; a++) {
      n[a] += src.normals[i * 3 + a];
    }
  }
  y = n[1];
  len = math.sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
  return len > 0 && y / len < -_downward;
}

FacetMesh _pick(FacetMesh m, bool Function(int t) keep) {
  final src = m.mesh;
  final pos = <double>[], nrm = <double>[], uv = <double>[];
  final joints = <int>[], weights = <double>[];
  final sorts = <double>[];
  final colors = <int>[];
  final idx = <int>[];
  final cl = m.cloth;
  final cloth = <int>[];
  for (var t = 0; t < src.triangleCount; t++) {
    if (!keep(t)) continue;
    for (var k = 0; k < 3; k++) {
      final i = src.indices[t * 3 + k];
      idx.add(pos.length ~/ 3);
      pos.addAll([
        src.positions[i * 3],
        src.positions[i * 3 + 1],
        src.positions[i * 3 + 2],
      ]);
      nrm.addAll([
        src.normals[i * 3],
        src.normals[i * 3 + 1],
        src.normals[i * 3 + 2],
      ]);
      uv.addAll([src.uvs[i * 2], src.uvs[i * 2 + 1]]);
      if (src.colors case final c?) colors.add(c[i]);
      for (var q = 0; q < 4; q++) {
        joints.add(m.joints[i * 4 + q]);
        weights.add(m.weights[i * 4 + q]);
        if (cl != null) cloth.add(cl[i * 4 + q]);
      }
    }
    if (src.sortOffsets case final so?) {
      sorts.addAll([so[t * 3], so[t * 3 + 1], so[t * 3 + 2]]);
    }
  }
  return FacetMesh(
    Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList(nrm),
      uvs: Float32List.fromList(uv),
      indices: Uint32List.fromList(idx),
      colors: src.colors == null ? null : Uint32List.fromList(colors),
      sortOffsets: src.sortOffsets == null ? null : Float32List.fromList(sorts),
    ),
    Uint16List.fromList(joints),
    Float32List.fromList(weights),
    cloth: cl == null ? null : Int16List.fromList(cloth),
  );
}

/// [parts] as one mesh.
FacetMesh _join(List<FacetMesh> parts) {
  final pos = <double>[], nrm = <double>[], uv = <double>[];
  final joints = <int>[], weights = <double>[], idx = <int>[];
  final colors = <int>[];
  // (Where each corner is on a piece of hanging cloth: none on a part
  // without.)
  final tagged = parts.any((m) => m.cloth != null);
  final cloth = <int>[];
  for (final m in parts) {
    final at = pos.length ~/ 3;
    // (Baked light; full where a part has none.)
    colors.addAll(
      m.mesh.colors ?? List.filled(m.mesh.positions.length ~/ 3, 0xFFFFFFFF),
    );
    pos.addAll(m.mesh.positions);
    nrm.addAll(m.mesh.normals);
    uv.addAll(m.mesh.uvs);
    joints.addAll(m.joints);
    weights.addAll(m.weights);
    idx.addAll([for (final i in m.mesh.indices) i + at]);
    if (tagged) {
      cloth.addAll(
        m.cloth ??
            [
              for (var i = 0; i < m.mesh.vertexCount; i++) ...[-1, 0, 0, 0],
            ],
      );
    }
  }
  return FacetMesh(
    Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList(nrm),
      uvs: Float32List.fromList(uv),
      indices: Uint32List.fromList(idx),
      colors: Uint32List.fromList(colors),
    ),
    Uint16List.fromList(joints),
    Float32List.fromList(weights),
    cloth: tagged ? Int16List.fromList(cloth) : null,
  );
}

/// [m] set [gap] metres out: each corner along the mean of the normals
/// of the faces meeting where it is (so the faces stay joined).
FacetMesh _setOut(FacetMesh m, double gap) {
  if (gap <= 0) return m;
  final p = m.mesh.positions, n = m.mesh.normals;
  String key(int i) =>
      '${(p[i * 3] * 2000).round()},${(p[i * 3 + 1] * 2000).round()},'
      '${(p[i * 3 + 2] * 2000).round()}';
  final sum = <String, Vector3>{};
  for (var i = 0; i < p.length ~/ 3; i++) {
    (sum[key(i)] ??= Vector3.zero()).add(
      Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2]),
    );
  }
  final out = Float32List.fromList(p);
  for (var i = 0; i < p.length ~/ 3; i++) {
    final d = sum[key(i)]!;
    if (d.length2 < 1e-12) continue;
    d.normalize();
    out[i * 3] += d.x * gap;
    out[i * 3 + 1] += d.y * gap;
    out[i * 3 + 2] += d.z * gap;
  }
  return FacetMesh(
    Mesh(
      positions: out,
      normals: m.mesh.normals,
      uvs: m.mesh.uvs,
      indices: m.mesh.indices,
      colors: m.mesh.colors,
      sortOffsets: m.mesh.sortOffsets,
    ),
    m.joints,
    m.weights,
    cloth: m.cloth,
  );
}

/// The rectangles of the body page and the gear page a piece's picture
/// can come from.
const _bodyRects = [
  Tex.torso,
  Tex.arm,
  Tex.leg,
  Tex.shoe,
  Tex.hand,
  Tex.palm,
  Tex.neck,
  Tex.extra,
  Tex.hood,
  Tex.outer,
  Tex.neckwear,
  Tex.sock,
  Tex.hair,
  Tex.side,
];
const _gearRects = [
  Tex.eyewear,
  Tex.necklaces,
  Tex.earrings,
  Tex.wrists,
  Tex.rings,
  Tex.bags,
  Tex.waist,
];

/// The piece, set out for its layer ([gap]: how far, if not its
/// layer's), with its own picture: the rectangles of the pages its
/// [parts] use (each a mesh with texture coordinates on the body page or,
/// `gear`, the gear page, and that page), packed in rows.
EquipPiece _finish({
  required String slot,
  required FacetPart part,
  required String mount,
  required int layer,
  required List<String> hides,
  required FacetSpec spec,
  List<String> covers = const [],
  required List<(FacetMesh, Uint32List, bool)> parts,
  required int scale,
  double? gap,
  bool doubleSided = false,
  double depthBias = 0,
  String? hem,
  int shadeTriangles = 0,
  int hoodTriangles = 0,
  bool replacesTop = false,
  List<EquipMover> movers = const [],
}) {
  // Which part of which page each triangle is pictured in: the page's
  // rectangle its middle is in, grown to all of its corners' texels, or
  // (pictured elsewhere) the texels round it; boxes that overlap are one.
  final used = <(int, TexRect)>[];
  final placedParts = <FacetMesh>[];
  final ofParts = <List<int>>[];
  for (final (k, (mesh, _, gear)) in parts.indexed) {
    final unit = gear ? Tex.gearPage : Tex.page;
    final rects = gear ? _gearRects : _bodyRects;
    final boxes = <List<int>>[]; // x0, y0, x1, y1
    final members = <List<int>>[];
    final named = <TexRect, int>{};
    for (var t = 0; t < mesh.mesh.triangleCount; t++) {
      final own = _texelBox(mesh, t, unit);
      final (u, v) = _uvMiddle(mesh, t);
      final x = u * unit, y = v * unit;
      final r = rects
          .where((r) => x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h)
          .firstOrNull;
      final g = r == null ? null : named[r];
      if (g != null) {
        _grow(boxes[g], own);
        members[g].add(t);
        continue;
      }
      if (r != null) {
        named[r] = boxes.length;
        boxes.add([
          r.x.round(),
          r.y.round(),
          (r.x + r.w).round(),
          (r.y + r.h).round(),
        ]);
        _grow(boxes.last, own);
      } else {
        boxes.add(own);
      }
      members.add([t]);
    }
    // (Boxes that overlap become one.)
    for (var merged = true; merged;) {
      merged = false;
      for (var i = 0; i < boxes.length && !merged; i++) {
        for (var j = i + 1; j < boxes.length; j++) {
          final p = boxes[i], q = boxes[j];
          if (p[0] < q[2] && q[0] < p[2] && p[1] < q[3] && q[1] < p[3]) {
            _grow(p, q);
            members[i].addAll(members[j]);
            boxes.removeAt(j);
            members.removeAt(j);
            merged = true;
            break;
          }
        }
      }
    }
    final of = List.filled(mesh.mesh.triangleCount, -1);
    for (final (g, box) in boxes.indexed) {
      final i = used.length;
      used.add((
        k,
        TexRect(
          box[0].toDouble(),
          box[1].toDouble(),
          (box[2] - box[0]).toDouble(),
          (box[3] - box[1]).toDouble(),
        ),
      ));
      for (final t in members[g]) {
        of[t] = i;
      }
    }
    ofParts.add(of);
  }
  // Packed in rows, tallest first, no wider than the body page.
  final order = [for (var i = 0; i < used.length; i++) i]
    ..sort((a, b) => used[b].$2.h.compareTo(used[a].$2.h));
  final at = List.filled(used.length, (0, 0));
  var x = 0, y = 0, rowH = 0, width = 0;
  for (final i in order) {
    final r = used[i].$2;
    final rw = r.w.round(), rh = r.h.round();
    if (x + rw > Tex.page) {
      y += rowH;
      x = 0;
      rowH = 0;
    }
    at[i] = (x, y);
    x += rw;
    rowH = math.max(rowH, rh);
    width = math.max(width, x);
  }
  final height = y + rowH;
  final w = math.max(1, width) * scale, h = math.max(1, height) * scale;
  final tex = Uint32List(w * h);
  for (var i = 0; i < used.length; i++) {
    final (k, r) = used[i];
    final (page, gear) = (parts[k].$2, parts[k].$3);
    final pageSize = (gear ? Tex.gearPage : Tex.page) * scale;
    final (dx, dy) = at[i];
    final rx = r.x.round(), ry = r.y.round();
    for (var yy = 0; yy < r.h.round() * scale; yy++) {
      for (var xx = 0; xx < r.w.round() * scale; xx++) {
        tex[(dy * scale + yy) * w + dx * scale + xx] =
            page[(ry * scale + yy) * pageSize + rx * scale + xx];
      }
    }
  }
  // Each corner's texture coordinates moved to its rectangle's place.
  for (final (k, (mesh, _, gear)) in parts.indexed) {
    final unit = (gear ? Tex.gearPage : Tex.page).toDouble();
    final uv = Float32List.fromList(mesh.mesh.uvs);
    final ix = mesh.mesh.indices;
    final of = ofParts[k];
    for (var t = 0; t < of.length; t++) {
      final q = of[t];
      if (q < 0) continue;
      final r = used[q].$2;
      final (dx, dy) = at[q];
      for (var c = 0; c < 3; c++) {
        final i = ix[t * 3 + c];
        // (A corner pictured off its page is kept on its edge.)
        final tx = (mesh.mesh.uvs[i * 2] * unit).clamp(r.x, r.x + r.w);
        final ty = (mesh.mesh.uvs[i * 2 + 1] * unit).clamp(r.y, r.y + r.h);
        uv[i * 2] = ((tx - r.x + dx) * scale) / w;
        uv[i * 2 + 1] = ((ty - r.y + dy) * scale) / h;
      }
    }
    placedParts.add(
      FacetMesh(
        Mesh(
          positions: mesh.mesh.positions,
          normals: mesh.mesh.normals,
          uvs: uv,
          indices: mesh.mesh.indices,
          colors: mesh.mesh.colors,
          sortOffsets: mesh.mesh.sortOffsets,
        ),
        mesh.joints,
        mesh.weights,
        cloth: mesh.cloth,
      ),
    );
  }
  final joined = _join(placedParts);
  final placed = FacetMesh(
    joined.mesh,
    // (A tail's hinge is not a joint of the skeleton: its front follows
    // the hips, as in the exports.)
    Uint16List.fromList([
      for (final j in joined.joints) j < facetJoints.length ? j : FJ.hips,
    ]),
    joined.weights,
    cloth: joined.cloth,
  );
  return EquipPiece(
    slot: slot,
    part: part,
    mount: mount,
    layer: layer,
    hides: [
      for (final z in bareZoneNames)
        if (hides.contains(z)) z,
    ],
    covers: [
      for (final z in bareZoneNames)
        if (covers.contains(z)) z,
    ],
    triangleZones: [
      for (var t = 0; t < placed.mesh.triangleCount; t++)
        pieceZoneOf(spec, placed, t),
    ],
    mesh: _setOut(placed, gap ?? pieceLayerGap[layer]),
    texture: tex,
    textureWidth: w,
    textureHeight: h,
    doubleSided: doubleSided,
    depthBias: depthBias,
    hem: hem,
    shadeTriangles: shadeTriangles,
    hoodTriangles: hoodTriangles,
    replacesTop: replacesTop,
    movers: movers,
  );
}
