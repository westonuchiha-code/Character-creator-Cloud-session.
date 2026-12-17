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

import 'package:engine3d/engine3d.dart' show Mesh, Vector3;

import 'accessories.dart';
import 'bare_body.dart';
import 'body.dart';
import 'character.dart';
import 'design.dart';
import 'equip_check.dart' show PosedSurface, mainJoint;
import 'fit.dart';
import 'hair.dart' show HairFit;
import 'layer.dart' show buildOuterShell, buildTopExtras;
import 'mesh.dart';
import 'paint.dart';
import 'painter.dart';
import 'parts.dart';
import 'spec.dart';
import 'wardrobe/underclothes.dart' show underChestLine, underLandmarkY;

/// The slots a piece can be in: the clothes' own ([pieceTop] ...) and
/// the accessory slots' names (`PartSlot.name`: head, face, ears, neck,
/// back, waist, wrists, hands).
const pieceTop = 'top',
    pieceOuter = 'outer',
    pieceBottoms = 'bottoms',
    pieceSocks = 'socks',
    pieceFeet = 'feet';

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
/// the like, glasses and masks, hats).
const pieceBiasAccessory = 0.02, pieceBiasGear = 0.025, pieceBiasHat = 0.045;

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
  });

  /// [pieceTop], [pieceOuter], [pieceBottoms], [pieceSocks], [pieceFeet]
  /// or an accessory slot's name.
  final String slot;
  final FacetPart part;

  /// 'skin' (bends with the body: bind it to the skeleton) or 'attach'
  /// (follows one joint: see [attachTo]).
  final String mount;

  /// Its layer: 0 socks, 1 bottoms and shoes, 2 tops, 3 jackets, 4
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
  /// [covers]).
  FacetMesh without(Set<String> zones) => zones.isEmpty
      ? mesh
      : _pick(mesh, (t) => !zones.contains(triangleZones[t]));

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
  FacetModel dressed() => model ??= FacetModel.build(d.toSpec(), look);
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
  return out;
}

/// The piece of what [d] wears in [slot] (see [equipPieces]), or null.
/// ([model]: the model of [d] dressed, if it is at hand.)
EquipPiece? equipPiece(
  CharacterDesign d,
  String slot, {
  FacetLook look = FacetLook.ps1,
  FacetModel Function()? model,
}) {
  return switch (slot) {
    pieceTop => _topPiece(d, d.top, slot, look),
    pieceOuter => d.outer == null ? null : _topPiece(d, d.outer!, slot, look),
    pieceBottoms => _bottomPiece(d, look),
    pieceSocks => _sockPiece(d, look),
    pieceFeet => _shoePiece(d, look),
    _ => switch (pieceAccessorySlots.where((s) => s.name == slot).firstOrNull) {
      final acc? => _accessoryPiece(
        d,
        acc,
        model ?? () => FacetModel.build(d.toSpec(), look),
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
    case pieceOuter when _wornOpen(d):
      // Open: over the top, as the creator has it (the jacket's shell and
      // sleeves are taken, not the top).
      bare['top'] = full['top'];
      bare['outer'] = full['outer'];
      bare['outerOpen'] = true;
      scope(ColorScope.top);
      scope(ColorScope.outer);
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
    case pieceBottoms:
      // (With its own shoes and socks: its hems lie on them.)
      bare['bottom'] = full['bottom'];
      bare['shoes'] = full['shoes'];
      bare['socks'] = full['socks'];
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

/// Whether [d] wears its jacket open over its top (a see-through one
/// is worn closed here: see the equip plan's tricky ones).
bool _wornOpen(CharacterDesign d) =>
    d.outer != null &&
    d.outerOpen &&
    !(FacetParts.top(d.outer)?.isClear ?? false);

// --------------------------------------------------------- the pieces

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
  final open = slot == pieceOuter && _wornOpen(d);
  // (Bare skin to tell the cloth from: the same character bare chested,
  // and an arm painted bare.)
  final bare = paintBody(
    (open ? worn.withoutOuter : worn)
        .copyWith(top: 'under_bare_chest')
        .toSpec(),
    look.textureScale,
  );
  final skinArm = _skinArm(s, look.textureScale);
  bool cloth(FacetMesh m, int t) =>
      _differs(m, t, page, bare, look.textureScale) &&
      _differs(m, t, page, skinArm, look.textureScale);

  final torso = FacetBuilder(Tex.page.toDouble());
  final under = FacetBuilder(Tex.page.toDouble());
  final tail = FacetBuilder(Tex.page.toDouble());
  buildTorso(torso, s, under, tail);
  final outer = FacetBuilder(Tex.page.toDouble());
  buildTopExtras(torso, outer, s);
  final arms = FacetBuilder(Tex.page.toDouble());
  for (final side in [1.0, -1.0]) {
    buildArm(arms, s, side);
  }
  final t = torso.build();
  final a = arms.build();
  // (Open, the jacket's body is its shell: what is under it is the top.)
  if (open) buildOuterShell(outer, s);
  final hemY = open ? s.outer.first.y : _topHemY(worn, s);
  final hides = <String>[], covers = <String>[];
  final pieces = <FacetMesh>[
    if (!open)
      _pick(
        t,
        (i) => _inTorso(t, i) ? _middle(t, i).y >= hemY - 1e-4 : cloth(t, i),
      ),
    _cover(a, (i) => cloth(a, i), (y) => bareArmZoneAt(s, y), hides, covers),
    if (!open && under.triangleCount > 0) under.build(),
    if (!open && tail.triangleCount > 0) tail.build(),
    if (outer.triangleCount > 0) outer.build(),
  ];
  final mesh = _join(pieces);
  if (mesh.mesh.triangleCount == 0) return null;

  // The trunk's zones it covers from its hem up (worn open, the front
  // shows what is under it: none).
  if (!open) {
    for (final (zone, top) in [
      ('chest', underLandmarkY(s, underChestLine)),
      ('belly', s.hipsY - 0.04 * (s.neckY - s.hipsY)),
      ('hips', s.legTopY),
    ]) {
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
  );
  return _letOut(piece, d, look);
}

/// How far a piece stands clear of the pieces of the layers under it
/// that it goes over, at least (metres, by its slot), and how far it may
/// be let out to (beyond that, the pair is a clash: see the poke-through
/// check, `equipClashes`).
const pieceClearance = {
  pieceOuter: 0.004,
  pieceTop: 0.003,
  pieceBottoms: 0.0015,
};
const pieceLetOutMax = 0.02;

/// Pairs of garments (the one over, the one under: parts' ids) that
/// come through each other on some body or in some move (found by the
/// poke-through check, apps/character_creator/test/equip_fit_test.dart),
/// so a game can forbid or allow them ([EquipPiece.clashes]).
const equipClashes = <(String, String)>[
  ('coat_long', 'jacket_crop_puffer'),
  ('coat_long', 'jacket_windbreaker_colourblock'),
  ('coat_long', 'jersey_basketball_tank'),
  ('coat_long', 'jersey_hockey'),
  ('coat_long', 'pufferVest'),
  ('coat_long', 'shirt_chambray_button'),
  ('coat_long', 'shirt_shooting_warmup'),
  ('coat_long', 'shirt_short_button'),
  ('coat_long', 'shirt_short_button_pen'),
  ('coat_long', 'tee_boxy_oversized'),
  ('coat_long', 'tee_long_pocket'),
  ('jacket_bolero', 'coat_long'),
  ('jacket_bolero', 'cropJacket'),
  ('jacket_bolero', 'hoodie_pullover_kangaroo'),
  ('jacket_bolero', 'hoodie_two_tone'),
  ('jacket_bolero', 'jacket_crop_bomber'),
  ('jacket_bolero', 'jacket_crop_denim'),
  ('jacket_bolero', 'jacket_crop_moto'),
  ('jacket_bolero', 'jacket_crop_puffer'),
  ('jacket_bolero', 'jacket_crop_track'),
  ('jacket_bolero', 'jacket_track_sequin'),
  ('jacket_bolero', 'jacket_track_stripe'),
  ('jacket_bolero', 'jacket_windbreaker_colourblock'),
  ('jacket_bolero', 'jersey_basketball_tank'),
  ('jacket_bolero', 'jersey_hockey'),
  ('jacket_bolero', 'knit_crewneck_chunky'),
  ('jacket_bolero', 'pufferVest'),
  ('jacket_bolero', 'shirt_chambray_button'),
  ('jacket_bolero', 'shirt_flannel_tied'),
  ('jacket_bolero', 'shirt_short_button'),
  ('jacket_bolero', 'shirt_short_button_pen'),
  ('jacket_bolero', 'sweat_crewneck_raglan'),
  ('jacket_bolero', 'tee_boxy_oversized'),
  ('jacket_bolero', 'tee_long_pocket'),
  ('jacket_bolero', 'top_crop_hoodie'),
  ('jacket_bolero', 'top_crop_longsleeve'),
  ('jacket_bolero', 'top_crop_sweater'),
  ('jacket_bolero', 'top_lace_vneck'),
  ('jacket_crop_bomber', 'coat_long'),
  ('jacket_crop_bomber', 'jacket_crop_puffer'),
  ('jacket_crop_bomber', 'jacket_windbreaker_colourblock'),
  ('jacket_crop_bomber', 'jersey_hockey'),
  ('jacket_crop_denim', 'coat_long'),
  ('jacket_crop_denim', 'hoodie_pullover_kangaroo'),
  ('jacket_crop_denim', 'hoodie_two_tone'),
  ('jacket_crop_denim', 'jacket_crop_bomber'),
  ('jacket_crop_denim', 'jacket_crop_puffer'),
  ('jacket_crop_denim', 'jacket_track_sequin'),
  ('jacket_crop_denim', 'jacket_track_stripe'),
  ('jacket_crop_denim', 'jacket_windbreaker_colourblock'),
  ('jacket_crop_denim', 'jersey_hockey'),
  ('jacket_crop_denim', 'knit_crewneck_chunky'),
  ('jacket_crop_denim', 'sweat_crewneck_raglan'),
  ('jacket_crop_moto', 'coat_long'),
  ('jacket_crop_moto', 'hoodie_pullover_kangaroo'),
  ('jacket_crop_moto', 'hoodie_two_tone'),
  ('jacket_crop_moto', 'jacket_crop_bomber'),
  ('jacket_crop_moto', 'jacket_crop_puffer'),
  ('jacket_crop_moto', 'jacket_crop_track'),
  ('jacket_crop_moto', 'jacket_track_sequin'),
  ('jacket_crop_moto', 'jacket_track_stripe'),
  ('jacket_crop_moto', 'jacket_windbreaker_colourblock'),
  ('jacket_crop_moto', 'jersey_hockey'),
  ('jacket_crop_moto', 'knit_crewneck_chunky'),
  ('jacket_crop_moto', 'shirt_chambray_button'),
  ('jacket_crop_moto', 'sweat_crewneck_raglan'),
  ('jacket_crop_moto', 'tee_long_pocket'),
  ('jacket_crop_moto', 'top_crop_hoodie'),
  ('jacket_crop_moto', 'top_crop_sweater'),
  ('jacket_crop_track', 'coat_long'),
  ('jacket_crop_track', 'hoodie_pullover_kangaroo'),
  ('jacket_crop_track', 'hoodie_two_tone'),
  ('jacket_crop_track', 'jacket_crop_puffer'),
  ('jacket_crop_track', 'jacket_track_sequin'),
  ('jacket_crop_track', 'jacket_track_stripe'),
  ('jacket_crop_track', 'jacket_windbreaker_colourblock'),
  ('jacket_crop_track', 'jersey_hockey'),
  ('jacket_crop_track', 'knit_crewneck_chunky'),
  ('jacket_crop_track', 'shirt_shooting_warmup'),
  ('jacket_crop_track', 'sweat_crewneck_raglan'),
  ('jacket_track_sequin', 'coat_long'),
  ('jacket_track_sequin', 'jacket_crop_puffer'),
  ('jacket_track_sequin', 'jacket_windbreaker_colourblock'),
  ('jacket_track_sequin', 'jersey_hockey'),
  ('jacket_track_stripe', 'coat_long'),
  ('jacket_track_stripe', 'jacket_crop_puffer'),
  ('jacket_track_stripe', 'jacket_windbreaker_colourblock'),
  ('jacket_track_stripe', 'jersey_hockey'),
  ('jacket_windbreaker_colourblock', 'jacket_crop_puffer'),
  ('jacket_windbreaker_colourblock', 'jersey_basketball_tank'),
  ('jacket_windbreaker_colourblock', 'jersey_hockey'),
  ('jacket_windbreaker_colourblock', 'shirt_chambray_button'),
  ('jacket_windbreaker_colourblock', 'shirt_shooting_warmup'),
  ('jacket_windbreaker_colourblock', 'shirt_short_button'),
  ('jacket_windbreaker_colourblock', 'shirt_short_button_pen'),
  ('jacket_windbreaker_colourblock', 'tee_boxy_oversized'),
  ('jacket_windbreaker_colourblock', 'tee_long_pocket'),
  ('jeans_skinny', 'tights_opaque'),
  ('leggings_plain', 'tights_opaque'),
  ('leggings_striped', 'tights_opaque'),
  ('longShorts', 'tights_opaque'),
  ('pants_leather_slim', 'tights_opaque'),
  ('pants_parachute_shiny', 'tights_opaque'),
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
          ?equipPiece(d.copyWith(top: top.id), pieceTop, look: look),
    if (slot == pieceOuter || slot == pieceTop)
      for (final b in FacetParts.fitting(PartSlot.bottom, d.body))
        if (!_underBottoms.contains(b.id) && !bulkyParts.contains(b.id))
          ?equipPiece(d.copyWith(bottom: b.id), pieceBottoms, look: look),
    if (slot == pieceBottoms)
      for (final sock in FacetParts.fitting(PartSlot.socks, d.body))
        ?equipPiece(d.copyWith(socks: sock.id), pieceSocks, look: look),
  ];
  if (_underCache.length > 8) _underCache.remove(_underCache.keys.first);
  return _underCache[key] = out;
}

/// Piece [j] on [d] let out where a piece it goes over
/// (`_piecesUnder`) would come within its [pieceClearance] of it, by up
/// to [pieceLetOutMax] (what of that piece it [EquipPiece.covers] is
/// hidden under it: not that).
EquipPiece _letOut(EquipPiece j, CharacterDesign d, FacetLook look) {
  final clearance = pieceClearance[j.slot]!;
  final covered = j.covers.toSet();
  final unders = [
    for (final u in _piecesUnder(d, j.slot, look))
      if (u.without(covered) case final m when m.mesh.triangleCount > 0)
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
  for (final u in unders) {
    final mine = <String, double>{};
    void lookFor(String k, Vector3 q, Vector3 dir) {
      if (dir.length2 < 1e-12) return;
      final side = u.outside(q, bone[k]!, dir, reach: 0.08);
      if (side == null || clearance - side <= (mine[k] ?? 0)) return;
      mine[k] = clearance - side;
    }

    final looked = <String>{};
    for (var i = 0; i < keys.length; i++) {
      // (Not where it covers all over: what is under is hidden there.)
      if (covered.contains(j.triangleZones[i ~/ 3])) continue;
      final dir = Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2])..normalize();
      lookFor(keys[i], starts[i], dir);
      if (looked.add(keys[i])) lookFor(keys[i], starts[i], facing[keys[i]]!);
    }
    if (mine.values.where((v) => v > pieceLetOutMax).length > 8) continue;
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
    ),
    texture: j.texture,
    textureWidth: j.textureWidth,
    textureHeight: j.textureHeight,
    doubleSided: j.doubleSided,
    depthBias: j.depthBias,
  );
}

EquipPiece? _bottomPiece(CharacterDesign d, FacetLook look) {
  if (_underBottoms.contains(d.bottom)) return null;
  final part = FacetParts.bottom(d.bottom);
  if (part == null) return null;
  final worn = _wearing(d, pieceBottoms);
  final s = worn.toSpec();
  final page = paintBody(s, look.textureScale);
  // (Bare skin to tell the cloth from: in boxers, and in underwear.)
  final refs = [
    for (final u in _underBottoms)
      paintBody(worn.copyWith(bottom: u).toSpec(), look.textureScale),
  ];
  bool cloth(FacetMesh m, int t) =>
      refs.every((r) => _differs(m, t, page, r, look.textureScale));

  final torso = FacetBuilder(Tex.page.toDouble());
  buildTorso(
    torso,
    s,
    FacetBuilder(Tex.page.toDouble()),
    FacetBuilder(Tex.page.toDouble()),
  );
  final legs = FacetBuilder(Tex.page.toDouble());
  final hem = FacetBuilder(Tex.page.toDouble());
  for (final side in [1.0, -1.0]) {
    buildLeg(legs, s, side, hem: hem);
  }
  final skirt = FacetBuilder(Tex.page.toDouble());
  // (Its own shade under the hem, if it has one: the top's is the top's.)
  final shade = FacetBuilder(Tex.page.toDouble());
  part.buildExtra?.call(skirt, shade, s);
  final whole = torso.build();
  final t = _pick(whole, (i) => _inTorso(whole, i));
  final l = _join([legs.build(), if (hem.triangleCount > 0) hem.build()]);
  final hides = <String>[], covers = <String>[];
  final mesh = _join([
    _cover(
      t,
      (i) => cloth(t, i),
      (y) => bareTrunkZoneAt(s, y),
      hides,
      covers,
      sided: false,
    ),
    _cover(l, (i) => cloth(l, i), (y) => bareLegZoneAt(s, y), hides, covers),
    if (skirt.triangleCount > 0) skirt.build(),
    if (shade.triangleCount > 0) shade.build(),
  ]);
  if (mesh.mesh.triangleCount == 0) return null;
  return _letOut(
    _finish(
      slot: pieceBottoms,
      part: part,
      mount: 'skin',
      layer: 1,
      hides: hides,
      covers: covers,
      spec: s,
      parts: [(mesh, page, false)],
      scale: look.textureScale,
    ),
    d,
    look,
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
  final plain = paintBody(
    worn.copyWith(socks: 'plain').toSpec(),
    look.textureScale,
  );
  final legs = FacetBuilder(Tex.page.toDouble());
  final hem = FacetBuilder(Tex.page.toDouble());
  final tube = FacetBuilder(Tex.page.toDouble());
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
      (i) => _differs(l, i, page, plain, look.textureScale),
      (y) => bareLegZoneAt(s, y),
      hides,
      covers,
    ),
    if (tube.triangleCount > 0) tube.build(),
  ]);
  if (mesh.mesh.triangleCount == 0) return null;
  return _finish(
    slot: pieceSocks,
    part: part,
    mount: 'skin',
    layer: 0,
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
  HairFit.collect(
    () => buildHairAndAccessories(
      FacetBuilder(Tex.page.toDouble()),
      hat,
      own,
      s,
      gear: own,
      clear: {},
      only: (x) => x.slot == slot,
    ),
  );
  // Its moving parts, standing still (as the exports have them).
  for (final (i, (m, _)) in model.movers.indexed) {
    if (model.moverSlots[i] != slot.name || m.gear != a.gear) continue;
    final b = FacetBuilder(own.pageSize);
    m.build(b);
    b.follow(Wt(m.joint));
    own.addAll(b);
  }
  // What of it is painted on the body's picture (a belt round the
  // waistband): the body where the picture differs without it, standing
  // off the clothes.
  final without = d.copyWith(
    accessories: {...d.accessories}..remove(slot),
    necklaces: slot == PartSlot.neck ? const [] : null,
  );
  final bare = paintBody(without.toSpec(), look.textureScale);
  final body = _join([model.parts['body']!, ?model.parts['hem']]);
  final painted = _pick(
    body,
    // (Any of it: a belt is a thin band.)
    (t) => _differs(body, t, model.bodyPage, bare, look.textureScale, votes: 1),
  );
  final bend = bendingSlots.contains(slot);
  // (What lies on the body, built over the clothes as the creator has
  // them, stands off as far as a jacket does: it stays over one.)
  final hugs = _huggingSlots.contains(slot);
  final parts = <(FacetMesh, Uint32List, bool)>[
    if (own.triangleCount > 0)
      (
        _setOut(own.build(), hugs ? pieceLayerGap[3] : 0),
        a.gear ? model.gearPage! : model.bodyPage,
        a.gear,
      ),
    if (hat.triangleCount > 0) (hat.build(), model.bodyPage, false),
    if (painted.mesh.triangleCount > 0)
      (_setOut(painted, pieceLayerGap[4]), model.bodyPage, false),
  ];
  if (parts.isEmpty) return null;
  return _finish(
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
}

// ------------------------------------------------------------- helpers

/// The height of the lowest ring of the top [d] wears on [s] (its hem):
/// the torso's rings under it are the seat of what is worn below.
double _topHemY(CharacterDesign d, FacetSpec s) {
  final topP = FacetParts.top(d.top);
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
/// to [covers].
FacetMesh _cover(
  FacetMesh m,
  bool Function(int t) cloth,
  String Function(double y) zoneAt,
  List<String> hides,
  List<String> covers, {
  bool sided = true,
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
      if ((covered[z] ?? 0) >= coverShare * all[z]!) z,
  };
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
FacetMesh _pick(FacetMesh m, bool Function(int t) keep) {
  final src = m.mesh;
  final pos = <double>[], nrm = <double>[], uv = <double>[];
  final joints = <int>[], weights = <double>[];
  final sorts = <double>[];
  final colors = <int>[];
  final idx = <int>[];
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
  );
}

/// [parts] as one mesh.
FacetMesh _join(List<FacetMesh> parts) {
  final pos = <double>[], nrm = <double>[], uv = <double>[];
  final joints = <int>[], weights = <double>[], idx = <int>[];
  final colors = <int>[];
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
  );
}
