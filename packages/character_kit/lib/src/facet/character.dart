import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import 'ankle.dart';
import 'attach_points.dart';
import 'body.dart';
import 'body_blood.dart';
import 'body_blood_glb.dart' show BloodLift;
import 'clear.dart';
import 'cloth.dart';
import 'design.dart';
import 'drape.dart';
import 'emotion.dart';
import 'face.dart';
import 'face_sets.dart'
    show faceBlinkEvery, faceBlinkLength, faceBlinkPhase, faceTalkRate;
import 'hair.dart' show HairFit;
import 'hand_shapes.dart';
import 'accessories.dart';
import 'layer.dart';
import 'mesh.dart';
import 'paint.dart';
import 'painted/smooth.dart';
import 'parts.dart';
import 'spec.dart';

/// How a character is presented, from the PS1 to clean, in order. The
/// model is the same; [ps1] has the console's small 15-bit texture pages
/// and is drawn at 240 lines with the wobble, [clean] has the same
/// pictures drawn finer and is drawn steady at the screen's resolution.
/// The steps between raise the resolution and calm the wobble.
enum FacetLook {
  ps1('PS1', 1, RenderOptions()),
  r360('360', 2, RenderOptions(lowRes: 360)),
  r480('480', 2, RenderOptions(lowRes: 480, wobbleStep: 0.5)),
  r720('720', 4, RenderOptions(lowRes: 720, wobble: false, drawDistance: 120)),
  r1080(
    '1080',
    4,
    RenderOptions(
      lowRes: 1080,
      wobble: false,
      smoothTextures: true,
      drawDistance: 120,
    ),
  ),
  clean('Clean', 4, RenderOptions.clean);

  const FacetLook(this.label, this.textureScale, this.render);

  /// The short name to show ('PS1', '480', 'Clean').
  final String label;

  /// Device pixels per PS1 texel in the texture pages.
  final int textureScale;

  /// How to draw scenes with these characters.
  final RenderOptions render;

  /// Whether textures are drawn unfiltered (their pixels are the look).
  bool get nearest => !render.smoothTextures;

  /// The look [step] places on, wrapping round from [clean] to [ps1].
  FacetLook step(int step) {
    final n = FacetLook.values.length;
    return FacetLook.values[((index + step) % n + n) % n];
  }

  /// The look saved as [name] (its [Enum.name]), or [ps1].
  static FacetLook named(String? name) {
    for (final l in FacetLook.values) {
      if (l.name == name) return l;
    }
    return FacetLook.ps1;
  }
}

/// The parts of a see-through jacket in [FacetModel.parts]: its plastic
/// and its solid trim.
const clearLayerPart = 'plastic', clearLayerTrimPart = 'plasticTrim';

/// How a hat of glass is drawn (`glassHats`): glass with less of a glint.
const glassHatLook = Clear(tint: 0.8, cover: 0.04, edge: 0.55, shine: 0.3);

/// The part of a bottom's glass plates (`BottomPart.buildGlass`).
const _clearBottom = 'clear:bottom';

/// How a see-through jacket's plastic is drawn: soft vinyl, a little
/// milkier than hard clear plastic so the garment reads over the clothes.
const clearLayerLook = Clear(tint: 0.5, cover: 0.12, edge: 0.4, shine: 0.5);

/// The tint of the see-through jacket [spec] wears (clear plastic if it
/// names none).
ClearTint clearLayerTint(FacetSpec spec) {
  final t = clearTint(spec.clear[CharacterDesign.outerClear]);
  // (Glass armour: one of the glasses, clear glass if none is chosen.)
  if (FacetParts.clearOf(spec)?.glass ?? false) {
    return t != null && t.kind == ClearKind.glass ? t : glassArmourTint;
  }
  return t ?? clearTints.first;
}

/// The glass glass armour is made of when no glass is chosen.
final glassArmourTint = clearTint('glass.clear')!;

/// How see-through layer [spec] wears is drawn: milky plastic, or glass.
Clear clearLayerLookOf(FacetSpec spec) =>
    (FacetParts.clearOf(spec)?.glass ?? false) ? Clear.glass : clearLayerLook;

/// How much nearer than it is each part counts when drawn (its
/// `Node.depthBias`), in metres for a head 0.265 m high ([facetBiasScale]
/// scales it to a character's head): the stage's and the .glb's
/// (`extras.depthBias` of each mesh node).
const _partBias = {
  'body': 0.0,
  'head': 0.012,
  'skull': 0.012,
  'hair': 0.03,
  'hat': 0.045,
  // (Chains and the like lie on the clothes.)
  'acc': 0.02,
  // (Glasses and masks: over the face, under the hair and hats.)
  'gear': 0.025,
  // (What an open jacket covers of the top always loses to the jacket
  // and its sleeves; the jacket itself sorts with the body.)
  'under': -0.03,
  // (A skirt sorts with the legs inside it, a little ahead of the seat
  // it covers: that lies within a few centimetres of it.)
  'skirt': 0.025,
  // (A top's tail hangs over the seat and the thighs: it sorts as a
  // skirt does, so a lifted thigh shows the cloth over it.)
  'tail': 0.025,
  // (Trousers lie over the shoes they come down on: where the two
  // still meet, cloth shows and not shards of shoe.)
  'hem': hemBias,
  'outer': 0.0,
  // (A see-through jacket is drawn after the top and the arms it is
  // worn over, a little way inside it; its trim lies on it.)
  clearLayerPart: 0.02,
  clearLayerTrimPart: 0.026,
  // (The shade under a hem fills only what would be background: it
  // loses to the body, the top under a jacket and the jacket.)
  'shade': -0.08,
};

/// The scale of the biases ([_partBias], [wristDepthBias]) for [spec]'s
/// head.
double facetBiasScale(FacetSpec spec) => spec.head.height / 0.265;

/// How much nearer than it is [part] of [spec] (a key of
/// [FacetModel.parts]) counts when drawn, in metres: the stage's
/// `Node.depthBias`, and the .glb's `extras.depthBias`.
double facetPartDepthBias(FacetSpec spec, String part) {
  final slot = part.startsWith('clear:') ? part.substring(6) : null;
  final b = slot == null
      ? _partBias[part] ?? 0.0
      // (Lenses lie in their frames, a hair over them.)
      : slot == PartSlot.face.name
      ? _partBias['gear']! + 0.002
      // (Glass plates lie on the skirt.)
      : slot == PartSlot.bottom.name
      ? _partBias['skirt']! + 0.004
      // (What is worn on the gear page has the gear's bias.)
      : _partBias[facetClearOnGear(spec, slot) ? 'gear' : 'acc']!;
  return b * facetBiasScale(spec);
}

/// The same for moving part [m]: earrings hang under the hair; a hat's
/// parts stand over it.
double facetMoverDepthBias(FacetSpec spec, FacetMover m) =>
    (m.gear ? 0.025 : 0.05) * facetBiasScale(spec);

/// Whether what is worn at see-through slot [slot] is on the gear page
/// (glasses, earrings; a bottom's glass plates are the body's).
bool facetClearOnGear(FacetSpec spec, String slot) =>
    slot != PartSlot.bottom.name &&
    (FacetParts.accessoryOf(
          spec,
          PartSlot.values.firstWhere((p) => p.name == slot),
        )?.gear ??
        true);

/// The page what is see-through at [slot] shows through its tint, on the
/// stage and in the .glb: 'gear' or 'body' (jewellery keeps its painted
/// details), or null where it is plain (the lenses of glasses, a
/// bottom's glass plates).
String? facetClearPage(FacetSpec spec, String slot) =>
    slot == PartSlot.face.name || slot == PartSlot.bottom.name
    ? null
    : facetClearOnGear(spec, slot)
    ? 'gear'
    : 'body';

/// How what is see-through at [slot] in [tint] is drawn: its kind's look
/// (a glass hat: [glassHatLook], or its few broad faces would each flash
/// white).
Clear facetClearLook(String slot, ClearTint tint) =>
    slot == PartSlot.head.name && tint.kind == ClearKind.glass
    ? glassHatLook
    : tint.kind.look;

/// A character as plain data: faceted, skinned pieces and texture pixels;
/// the same every time for the same spec and look.
/// How much further off the head hair sorts than it stands, in head
/// heights (see [FacetBuilder.sortOut]): out from the head's axis below
/// its middle, long locks by where they hang from.
const hairSortOut = 0.16;

/// The engine's sort group a character's pieces are drawn in
/// ([Node.sortGroup]): where its hair, head, ears, clothes and what it
/// wears overlap on screen, the nearer is drawn over the farther, at
/// every angle (painter's order by triangle middles alone let fringe
/// undersides, buns and long locks swap over the face as the view
/// turned).
const facetSortGroup = 1;

class FacetModel {
  FacetModel._(
    this.spec,
    this.look,
    this.parts,
    this.bodyPage,
    this.faces,
    this.movers, [
    this.gearPage,
    this.moverSlots = const [],
    this.tailHinge,
  ]);

  final FacetSpec spec;
  final FacetLook look;

  /// How each hand is built into 'body' (its left, its right): open, a
  /// fist round a grip, or the cup that shows off a vape wand.
  HandShape handL = HandShape.open, handR = HandShape.open;

  /// What the hair says about itself: where its caps cover the head, and
  /// the points accessories can be fixed onto ([HairFit.attach]).
  late final HairFit hairFit;

  /// The hinge of the 'tail' part's front flap, if the top has one: a
  /// lifted thigh swings it up ([tailSwing]).
  final TailHinge? tailHinge;

  /// 'body' (torso, limbs, hands, shoes), 'head', 'hair', 'hat' if worn,
  /// 'gear' (accessories on the gear page: glasses),
  /// 'outer' (the shell of a jacket worn open over the top) and 'under'
  /// (what shows of the top under it), 'tail' (a top's tail hanging
  /// below the hips over the thighs: [tailBands]), 'skirt' (what a bottom builds
  /// besides its legs: `BottomPart.buildExtra`), 'hem' (the ends of
  /// trouser legs that lie on the shoes, drawn over them), 'shade' (the dark underside of a
  /// hem that stands off the body: [buildHemShade]), 'acc' (accessories
  /// other than hats),
  /// and 'skull' (the head's sides and back) if they have their own paint;
  /// `clear:<slot>` for what is see-through at an accessory slot
  /// ([FacetSpec.clear]: glasses' lenses, jewellery), drawn in its
  /// [ClearTint] (its texels are not read); [clearLayerPart] (the plastic
  /// of a see-through jacket, drawn see-through in its tint over its
  /// picture on the body page) and [clearLayerTrimPart] (its solid trim).
  final Map<String, FacetMesh> parts;

  /// The accessory slot each of [movers] comes from (null: the hair's);
  /// a see-through slot's are drawn see-through.
  final List<String?> moverSlots;

  /// Body texture page, ARGB, [pageSize] square.
  final Uint32List bodyPage;

  /// The gear page (the small accessories' own: `AccessoryPart.gear`),
  /// ARGB, [gearSize] square; null if nothing worn is on it. The 'gear'
  /// part is textured from it.
  final Uint32List? gearPage;
  int get gearSize => Tex.gearPage * look.textureScale;

  /// Face pictures, ARGB, [faceSize] square.
  final Map<FacetFace, Uint32List> faces;

  int get pageSize => Tex.page * look.textureScale;
  int get faceSize => Tex.facePage * look.textureScale;

  /// The moving parts of what it wears (a propeller, antennae), each
  /// with its facets in the bind pose; they follow the body page.
  final List<(FacetMover, FacetMesh)> movers;

  /// Every moving part in one piece, at rest (for exports, which have
  /// them standing still); null if there are none.
  FacetMesh? get moversAtRest => _atRest(false);

  /// The same, for the moving parts on the gear page (earrings).
  FacetMesh? get gearMoversAtRest => _atRest(true);

  FacetMesh? _atRest(bool gear) {
    final size = (gear ? Tex.gearPage : Tex.page).toDouble();
    final b = FacetBuilder(size);
    for (final (m, _) in movers) {
      if (m.gear != gear) continue;
      final own = FacetBuilder(size);
      m.build(own);
      own.follow(Wt(m.joint));
      b.addAll(own);
    }
    return b.triangleCount == 0 ? null : b.build();
  }

  int get triangleCount =>
      parts.values.fold(0, (n, p) => n + p.mesh.triangleCount) +
      movers.fold(0, (n, m) => n + m.$2.mesh.triangleCount);

  /// The small balls that fill the bend at each wrist ([FacetWristBall]),
  /// left first; none on an arm with no ring at the wrist. The stage
  /// draws them and the .glb writes them (`mesh_wrist_<L|R>`); they are
  /// not in [triangleCount] (the parts' and movers' budget), but in
  /// [wristTriangles].
  late final List<FacetWristBall> wristBalls = [
    for (final side in const ['L', 'R']) ?_wristBall(this, side),
  ];

  /// The triangles of [wristBalls].
  int get wristTriangles =>
      wristBalls.fold(0, (n, w) => n + w.mesh.triangleCount);

  Map<String, Vector3> get bindJoints => facetBindJoints(spec);

  /// Paints the face picture for [state] ([faceSize] square, ARGB), with
  /// its numbers rounded as [FaceState.key] rounds them: states with the
  /// same key give the same pixels.
  Uint32List paintState(FaceState state) =>
      paintFaceState(spec, state.quantised, look.textureScale);

  factory FacetModel.build(FacetSpec spec, [FacetLook look = FacetLook.ps1]) =>
      FacetModel.holding(spec, look);

  /// [build], with a hand that holds something (a sword's grip) closed
  /// into a fist round `fistGrip` ([left], [right]), or built as
  /// [leftHand]/[rightHand] says (`HandShape.cup`: the C-grip that shows
  /// off a vape wand; a shape given wins over the fist flag).
  /// [smoothLight]: false keeps the facets' own normals in the painted
  /// style too (what the equipment's pieces are cut and fitted by, so a
  /// piece's shape is the same in every style).
  factory FacetModel.holding(
    FacetSpec spec,
    FacetLook look, {
    bool left = false,
    bool right = false,
    HandShape leftHand = HandShape.open,
    HandShape rightHand = HandShape.open,
    bool smoothLight = true,
  }) {
    spec = spec.jointed();
    HandShape shape(HandShape asked, bool fist) =>
        asked != HandShape.open || !fist ? asked : HandShape.fist;
    final shapeL = shape(leftHand, left), shapeR = shape(rightHand, right);
    final body = FacetBuilder(Tex.page.toDouble());
    final under = FacetBuilder(Tex.page.toDouble());
    final tail = FacetBuilder(Tex.page.toDouble());
    final hinge = buildTorso(body, spec, under, tail);
    final outer = FacetBuilder(Tex.page.toDouble());
    buildOuterShell(outer, spec);
    final shade = FacetBuilder(Tex.page.toDouble());
    buildHemShade(shade, spec);
    buildTopExtras(body, outer, spec);
    final plastic = FacetBuilder(Tex.page.toDouble());
    final plasticTrim = FacetBuilder(Tex.page.toDouble());
    FacetParts.buildClearLayer(plastic, plasticTrim, spec);
    final hem = FacetBuilder(Tex.page.toDouble());
    for (final side in [1.0, -1.0]) {
      buildArm(body, spec, side);
      final hemBefore = hem.triangleCount;
      buildLeg(body, spec, side, hem: hem);
      buildHand(body, spec, side, shape: side > 0 ? shapeL : shapeR);
      buildShoe(body, spec, side);
      // (Where the leg's lower part lies on the shoe it is drawn as 'hem',
      // a little ahead: socks and greaves over it go with it, or it would
      // cover them.)
      FacetParts.sockOf(spec)?.build
          ?.call(hem.triangleCount > hemBefore ? hem : body, spec, side);
    }
    final skirt = FacetBuilder(Tex.page.toDouble());
    FacetParts.bottomOf(spec)?.buildExtra?.call(skirt, shade, spec);
    final head = FacetBuilder(Tex.facePage.toDouble());
    final skull = FacetBuilder(Tex.page.toDouble());
    buildHead(head, spec, skull);
    final hair = FacetBuilder(Tex.page.toDouble())
      // (Hair sorts as if it stood a little further off the head than it
      // does: close hair never loses to the scalp under it.)
      ..sortFrom = Vector3(0, spec.chinY + 0.6 * spec.head.height, spec.headZ)
      ..sortOut = hairSortOut * spec.head.height
      ..sortDown = 0
      ..sortRoot = true;
    final hat = FacetBuilder(Tex.page.toDouble());
    final acc = FacetBuilder(Tex.page.toDouble());
    final gear = FacetBuilder(Tex.gearPage.toDouble());
    final clear = <String, FacetBuilder>{};
    final fit = HairFit.collect(
      () => buildHairAndAccessories(
        hair,
        hat,
        acc,
        spec,
        gear: gear,
        clear: clear,
      ),
    );
    // Glass plates of a bottom (glass tassets: `BottomPart.buildGlass`),
    // see-through as a slot's own ('clear:bottom').
    if (clearTint(spec.clear[PartSlot.bottom.name]) != null) {
      final glass = FacetBuilder(Tex.page.toDouble());
      FacetParts.bottomOf(spec)?.buildGlass?.call(glass, spec);
      if (glass.triangleCount > 0) clear[PartSlot.bottom.name] = glass;
    }
    // (What a cap of hair covers of the head is never seen: left out, it
    // cannot sort over hair lying close on it as the view turns.)
    bool hidden(List<Vector3> c) => fit.hides(spec, c);
    head.dropWhere(hidden);
    skull.dropWhere(hidden);
    final moving = FacetParts.moverSlotsOf(spec);
    // (The painted look's light is rounded over the facets.)
    FacetMesh lit(FacetMesh m, {double crease = 62}) {
      if (smoothLight && spec.style == FacetStyle.painted) {
        smoothFacetLight(m, crease: crease);
      }
      return m;
    }

    return FacetModel._(
        spec,
        look,
        {
          'body': lit(body.build()),
          // (The head rounder still: its cheeks run into its sides.)
          'head': lit(head.build(), crease: 82),
          if (skull.triangleCount > 0) 'skull': lit(skull.build()),
          'hair': lit(hair.build()),
          if (hat.triangleCount > 0) 'hat': lit(hat.build()),
          if (acc.triangleCount > 0) 'acc': lit(acc.build()),
          if (gear.triangleCount > 0) 'gear': lit(gear.build()),
          if (under.triangleCount > 0) 'under': lit(under.build()),
          if (tail.triangleCount > 0) 'tail': lit(tail.build()),
          if (skirt.triangleCount > 0) 'skirt': lit(skirt.build()),
          if (hem.triangleCount > 0) 'hem': lit(hem.build()),
          if (outer.triangleCount > 0) 'outer': lit(outer.build()),
          if (shade.triangleCount > 0) 'shade': lit(shade.build()),
          if (plastic.triangleCount > 0) clearLayerPart: lit(plastic.build()),
          if (plasticTrim.triangleCount > 0)
            clearLayerTrimPart: lit(plasticTrim.build()),
          for (final e in clear.entries)
            if (e.value.triangleCount > 0)
              'clear:${e.key}': lit(e.value.build()),
        },
        paintBody(spec, look.textureScale),
        {
          for (final f in FacetFace.values)
            f: paintFace(spec, f, look.textureScale),
        },
        [
          for (final (m, _) in moving)
            () {
              final b = FacetBuilder(
                (m.gear ? Tex.gearPage : Tex.page).toDouble(),
              );
              m.build(b);
              return (m, b.build());
            }(),
        ],
        paintGear(spec, look.textureScale),
        [for (final (_, slot) in moving) slot],
        tail.triangleCount > 0 ? hinge : null,
      )
      ..hairFit = fit
      ..handL = shapeL
      ..handR = shapeR;
  }

  /// This model without what it wears in [slots] (an export that writes
  /// those as equipment of their own): the hat, accessory, gear and
  /// see-through pieces rebuilt without them and their moving parts left
  /// out; everything else as it is. The hair stays as it was built (under
  /// a hat: pressed down under it, so the hat goes back on over it); if
  /// a hat or band that presses the hair is taken off, the hair as it is
  /// without one comes as the part 'hairFree' (EXPORTS.md, Equipment).
  /// For exports only (not drawn).
  FacetModel without(Set<PartSlot> slots) {
    final hat = FacetBuilder(Tex.page.toDouble());
    final acc = FacetBuilder(Tex.page.toDouble());
    final gear = FacetBuilder(Tex.gearPage.toDouble());
    final clear = <String, FacetBuilder>{};
    HairFit.collect(
      () => buildHairAndAccessories(
        FacetBuilder(Tex.page.toDouble()),
        hat,
        acc,
        spec,
        gear: gear,
        clear: clear,
        only: (a) => !slots.contains(a.slot),
      ),
    );
    final worn = FacetParts.accessoryOf(spec, PartSlot.head);
    FacetBuilder? free;
    if (slots.contains(PartSlot.head) &&
        (worn?.hatLine != null || worn?.pressHair != null)) {
      final f = FacetBuilder(Tex.page.toDouble())
        ..sortFrom = Vector3(0, spec.chinY + 0.6 * spec.head.height, spec.headZ)
        ..sortOut = hairSortOut * spec.head.height
        ..sortDown = 0
        ..sortRoot = true;
      final own = FacetBuilder(Tex.page.toDouble());
      HairFit.collect(() => FacetParts.hairOf(spec).build(f, own, spec));
      f.addAll(own);
      free = f;
    }
    final rebuilt = {
      'hat': hat,
      'acc': acc,
      'gear': gear,
      for (final e in clear.entries) 'clear:${e.key}': e.value,
    };
    final kept = <(FacetMover, FacetMesh)>[];
    final keptSlots = <String?>[];
    for (final (i, m) in movers.indexed) {
      final slot = moverSlots[i];
      if (slot != null && slots.any((p) => p.name == slot)) continue;
      kept.add(m);
      keptSlots.add(slot);
    }
    return FacetModel._(
        spec,
        look,
        {
          for (final e in parts.entries)
            if (!rebuilt.containsKey(e.key) &&
                (!e.key.startsWith('clear:') || e.key == _clearBottom))
              e.key: e.value
            else if (rebuilt[e.key] case final b? when b.triangleCount > 0)
              e.key: b.build(),
          'hairFree': ?free?.build(),
        },
        bodyPage,
        faces,
        kept,
        gearPage,
        keptSlots,
        tailHinge,
      )
      ..hairFit = hairFit
      ..handL = handL
      ..handR = handR;
  }
}

/// A character ready for a scene: [root] stands on the ground facing +Z;
/// [joints] are named as Puppet Stage's people, so its moves play on it.
class FacetCharacter {
  FacetCharacter._(
    this.model,
    this.root,
    this.joints,
    this._page,
    this._faces,
    this._headSurface,
    this._movers, [
    this._gear,
  ]);

  final FacetModel model;
  final Node root;
  final Map<String, Node> joints;
  final ui.Image _page;
  final ui.Image? _gear;
  final Map<FacetFace, ui.Image> _faces;
  final Surface _headSurface;
  final List<_Moving> _movers;

  /// Each side's hand nodes by shape ('L', 'R'); empty if the model's
  /// hands could not be taken out of its body (then they stay in it).
  /// Only the shown one is in [root]: the others wait off the scene, so
  /// whatever walks the figure (drawing, measuring the hands for a move)
  /// meets one hand a side, as before they were split.
  final _hands = <String, Map<HandShape, Node>>{};
  final _handShown = <String, HandShape>{};

  /// The hand shape shown on [side] ('L' or 'R').
  HandShape handShape(String side) =>
      _handShown[side] ?? (side == 'L' ? model.handL : model.handR);

  /// Shows [shape] on [side] ('L' or 'R') in place of the hand there
  /// (one of [facetHandShapes]; the others are already built: nothing is
  /// rebuilt, so it is cheap to call per move). Returns whether it could.
  bool setHandShape(String side, HandShape shape) {
    final nodes = _hands[side];
    final from = _handShown[side];
    if (nodes == null || from == null || !nodes.containsKey(shape)) {
      return false;
    }
    if (from == shape) return true;
    final old = nodes[from]!, now = nodes[shape]!;
    final at = root.children.indexOf(old);
    if (at < 0) return false;
    root.children[at] = now;
    _handShown[side] = shape;
    // (Posed as the figure stands now, before it is next drawn.)
    updateSkins(now);
    return true;
  }

  /// Its skinned nodes (the hands off the scene too) and what each was
  /// built from.
  final _skins = <(Node, FacetMesh)>[];
  final _covers = <(Node on, Node cover)>[];
  ui.Image? _blood;

  /// Puts blood on it: [picture] (body blood, laid out by
  /// [BodyBloodMap]) times [color], [opacity] of the
  /// way, over everything it wears, as its
  /// .glb has it ([withBodyBlood]). Null takes it off. The picture is
  /// this character's from now on.
  void wearBlood(
    ui.Image? picture, {
    int color = 0xFFFFFFFF,
    double opacity = 1,
  }) {
    for (final (on, cover) in _covers) {
      on.children.remove(cover);
    }
    _covers.clear();
    releaseImage(_blood);
    _blood = picture;
    if (picture == null) return;
    BodyPoint point(Vector3 v) => (v.x, v.y, v.z);
    final s = model.spec;
    final map = BodyBloodMap(
      {for (final e in model.bindJoints.entries) e.key: point(e.value)},
      headTop: (0, s.height, s.headZ),
      eyes: point(facetFacePoint(s)),
      mouth: facetMouthBelow(s),
      brows: facetBrowAbove(s),
    );
    final surface = Surface(
      texture: picture,
      color: color,
      lit: _headSurface.lit,
      doubleSided: true,
      crisp: true,
      clear: Clear(tint: 0, cover: opacity, edge: 0, shine: 0),
      name: 'blood',
    );
    for (final (node, fm) in _skins) {
      final m = fm.mesh;
      final laid = map.lay(m.positions, m.indices, (i) {
        final j = mainJointOf(fm.joints, fm.weights, i);
        return j < facetJoints.length ? facetJoints[j] : 'hips';
      });
      final lift = BloodLift(m.positions, m.normals);
      final mesh = Mesh(
        positions: Float32List(laid.from.length * 3),
        normals: Float32List(laid.from.length * 3),
        uvs: laid.uvs,
        indices: Uint32List.fromList(laid.indices),
      );
      final cover = Node(
        name: '${node.name}.blood',
        mesh: mesh,
        sortGroup: facetSortGroup,
        material: surface,
        depthBias: node.depthBias + 0.012,
      )..skin = _CoverSkin(node.mesh!, lift, laid.from, mesh);
      cover.skin!.update(mesh, Matrix4.identity(), const {});
      node.add(cover);
      _covers.add((node, cover));
    }
  }

  FacetFace _face = FacetFace.neutral;
  FaceState _state = FaceState.neutral;

  /// Face pictures painted for [FaceState]s, by [FaceState.key].
  final _stateImages = <String, ui.Image>{};
  final _stateOf = <String, FaceState>{};
  final _baking = <String, Future<ui.Image>>{};
  String? _wanted;
  bool _disposed = false;

  /// How many state pictures are kept before the oldest are dropped.
  static const faceCacheSize = 160;

  /// How many face pictures have been painted for states so far (the
  /// cache at work: showing a state again paints nothing).
  int bakedFaces = 0;

  /// How many state pictures are ready now.
  int get cachedFaces => _stateImages.length;

  /// The face showing now, part by part (after [setFace] too).
  FaceState get faceState => _state;

  /// Whether [state]'s picture is ready ([showFace] would be exact).
  bool hasFace(FaceState state) => _stateImages.containsKey(state.key);

  Future<ui.Image> _bake(FaceState state, [Uint32List? painted]) {
    final key = state.key;
    final ready = _stateImages[key];
    if (ready != null) return Future.value(ready);
    return _baking[key] ??= () async {
      final image = await imageFromArgb(
        painted ?? model.paintState(state),
        model.faceSize,
        model.faceSize,
      );
      _baking.remove(key);
      if (_disposed) {
        image.dispose();
        return image;
      }
      bakedFaces++;
      _stateImages[key] = image;
      _stateOf[key] = state.quantised;
      // Drop the oldest pictures that are not on show.
      while (_stateImages.length > faceCacheSize) {
        final old = _stateImages.keys.firstWhere(
          (k) => !identical(_stateImages[k], _headSurface.texture),
        );
        releaseImage(_stateImages.remove(old));
        _stateOf.remove(old);
      }
      return image;
    }();
  }

  /// Takes [state]'s picture painted somewhere else: [pixels] from
  /// [FacetModel.paintState] of the same model (in a background isolate,
  /// say, for a whole page of faces), so nothing is painted here.
  Future<void> adoptFace(FaceState state, Uint32List pixels) =>
      _bake(state, pixels);

  /// Paints the pictures for [states] ahead of time (a cutscene's faces,
  /// the steps of a blend), so [showFace] finds them ready.
  Future<void> prepareFaces(Iterable<FaceState> states) async {
    for (final s in states) {
      await _bake(s);
    }
  }

  /// Paints [moods] (all of them if not given) at [steps] strengths each
  /// (the last one in full), for [setMood].
  Future<void> prepareMoods({Iterable<Mood>? moods, int steps = 1}) =>
      prepareFaces([
        for (final m in moods ?? Mood.values)
          for (var i = 1; i <= steps; i++) FaceState.mood(m, i / steps),
      ]);

  /// Shows [state] and waits until its own picture is on (painting it if
  /// it is new).
  Future<void> setFaceState(FaceState state) async {
    _state = state;
    _wanted = state.key;
    final image = await _bake(state);
    if (!_disposed && _wanted == state.key) _headSurface.texture = image;
  }

  /// Shows [state] now, without waiting: its own picture if that is ready
  /// (returns true); if not, the nearest one that is (or the face already
  /// showing), while the right one is painted and put on as soon as it is
  /// done. Animation can call this every frame.
  bool showFace(FaceState state) {
    _state = state;
    final key = state.key;
    _wanted = key;
    final ready = _stateImages[key];
    if (ready != null) {
      _headSurface.texture = ready;
      return true;
    }
    String? best;
    var bestD = double.infinity;
    for (final e in _stateOf.entries) {
      final d = e.value.distanceTo(state);
      if (d < bestD) {
        bestD = d;
        best = e.key;
      }
    }
    // (A named face may be nearer than anything painted for a state.)
    for (final f in FacetFace.values) {
      final d = faceStateOf(f).distanceTo(state);
      if (d < bestD) {
        bestD = d;
        best = null;
        _headSurface.texture = _faces[f];
      }
    }
    if (best != null) _headSurface.texture = _stateImages[best];
    _bake(state).then((image) {
      if (!_disposed && _wanted == key) _headSurface.texture = image;
    });
    return false;
  }

  /// Shows [mood] at [intensity] (0: neutral .. 1: in full); see
  /// [showFace] ([prepareMoods] makes it exact at once).
  bool setMood(Mood mood, [double intensity = 1]) =>
      showFace(FaceState.mood(mood, intensity));

  /// Resting height of the hips (moves lift and lower them from here).
  double get hipsY => model.spec.hipsY;

  /// Hips height Puppet Stage's moves were written for.
  static const liftRef = 0.95;

  /// Resting joint angles (none: the bind pose is the rest pose).
  Map<String, (double, double, double)> get rest => const {};

  FacetFace get face => _face;

  /// Changes the face (swaps the head's picture).
  void setFace(FacetFace f) {
    _face = f;
    _state = faceStateOf(f);
    _wanted = null;
    _headSurface.texture = _faces[f];
  }

  /// The face for [time] seconds into a scene: blinks every few seconds,
  /// and when [talking] the mouth opens and closes.
  FacetFace faceAt(
    double time, {
    bool talking = false,
    FacetFace base = FacetFace.neutral,
  }) {
    // (The timing the export writes as faces.timing: face_sets.dart.)
    final blink = (time + faceBlinkPhase(model.spec.name)) % faceBlinkEvery;
    if (blink < faceBlinkLength) return FacetFace.blink;
    if (talking) {
      return (time * faceTalkRate).floor().isEven ? FacetFace.talk : base;
    }
    return base;
  }

  /// Moves the moving parts of what the character wears (a propeller
  /// turns, antennae wobble after the head) to where they are at [time]
  /// seconds. Call it once a frame, after posing, with a clock that runs
  /// forward; a jump back or far ahead starts the springs again at rest.
  void animate(double time) {
    if (_movers.isEmpty && posed.isEmpty) return;
    final worlds = <Node, Matrix4>{};
    root.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
    for (final m in _movers) {
      m.update(time, worlds[m.parent]!, worlds[root]!);
    }
    for (final f in [...posed]) {
      f(worlds);
    }
  }

  /// Called by [animate] with every node's place in the scene, for things
  /// carried that settle to the pose (a long shield hangs point down).
  final posed = <void Function(Map<Node, Matrix4> worlds)>[];

  /// Puts every joint back to the bind pose.
  void restPose() {
    for (final name in facetJoints) {
      joints[name]!.rotation = Quaternion.identity();
    }
    joints['hips']!.position = model.bindJoints['hips']!;
  }

  void dispose() {
    _disposed = true;
    // (Late, through engine3d's ImageReleaser: the driver may still be
    // drawing a frame that used them.)
    for (final i in _stateImages.values) {
      releaseImage(i);
    }
    _stateImages.clear();
    _stateOf.clear();
    releaseImage(_page);
    releaseImage(_gear);
    releaseImage(_blood);
    _blood = null;
    for (final i in _faces.values) {
      releaseImage(i);
    }
  }
}

/// Keeps a cover on the mesh it is on, as that is posed: updated after it
/// (its node is under that one's).
class _CoverSkin extends Skin {
  _CoverSkin(this.on, this.lift, this.from, Mesh cover)
    : super(
        joints: const [],
        inverseBind: const [],
        jointIndices: Uint16List(0),
        weights: Float32List(0),
        mesh: cover,
      );
  final Mesh on;
  final BloodLift lift;
  final List<int> from;

  @override
  void update(Mesh mesh, Matrix4 meshWorld, Map<Node, Matrix4> worlds) {
    lift.apply(on.positions, on.normals, mesh.positions, from);
    final n = mesh.normals;
    for (var k = 0; k < from.length; k++) {
      final i = from[k] * 3;
      n[k * 3] = on.normals[i];
      n[k * 3 + 1] = on.normals[i + 1];
      n[k * 3 + 2] = on.normals[i + 2];
    }
  }
}

const _parents = {
  'spine': 'hips',
  'chest': 'spine',
  'neck': 'chest',
  'head': 'neck',
  'upperArmL': 'chest',
  'lowerArmL': 'upperArmL',
  'handL': 'lowerArmL',
  'upperArmR': 'chest',
  'lowerArmR': 'upperArmR',
  'handR': 'lowerArmR',
  'upperLegL': 'hips',
  'lowerLegL': 'upperLegL',
  'footL': 'lowerLegL',
  'upperLegR': 'hips',
  'lowerLegR': 'upperLegR',
  'footR': 'lowerLegR',
};

/// The skin [instantiateFacet] gives [model]'s part [part] (its own copy
/// of the part's mesh, [mesh]) on the character's [cloth] (its joints and
/// its extra ones, `cloth.dart`: the legs bend round their joints on
/// helper joints, a top's hinged tail swings on its own, hanging cloth
/// follows its cloth bones). Plain linear skinning, as a game skins the
/// exported file; the export's moves are baked on the same skins
/// (glb_moves.dart's `facetRig`), so they fit the figure exactly as on the
/// stage.
FacetSkin facetPartSkin(
  FacetModel model,
  String part,
  Mesh mesh,
  ClothState cloth, [
  FacetMesh? from,
]) {
  final (joints, weights) = cloth.rig.weightsFor(
    part,
    from ?? model.parts[part]!,
  );
  return FacetSkin(
    cloth: cloth,
    jointIndices: joints,
    weights: weights,
    mesh: mesh,
    part: part,
  );
}

/// A character's [ClothState] on its [joints] (by name).
ClothState facetClothState(FacetModel model, Map<String, Node> joints) =>
    ClothState(ClothRig.of(model), [for (final n in facetJoints) joints[n]!]);

/// Builds [model]'s textures and nodes. By default the characters carry
/// their own light, like many PS1 games: the paint and the light baked
/// into the facets, the same in every scene (the look the base set was
/// painted for). [lit] true takes the scene's sun and ambient light
/// instead (for scenes whose lighting must show on them: night, dusk).
Future<FacetCharacter> instantiateFacet(
  FacetModel model, {
  bool lit = false,
}) async {
  final page = await imageFromArgb(
    model.bodyPage,
    model.pageSize,
    model.pageSize,
  );
  final gearPage = model.gearPage;
  final gear = gearPage == null
      ? null
      : await imageFromArgb(gearPage, model.gearSize, model.gearSize);
  final faces = <FacetFace, ui.Image>{
    for (final f in FacetFace.values)
      f: await imageFromArgb(model.faces[f]!, model.faceSize, model.faceSize),
  };
  final at = model.bindJoints;
  final root = Node(name: 'actor');
  noteFigure(root, model.spec);
  final joints = <String, Node>{};
  for (final name in facetJoints) {
    final up = _parents[name];
    final n = Node(
      name: name,
      position: up == null ? at[name]! : at[name]! - at[up]!,
    );
    (up == null ? root : joints[up]!).add(n);
    joints[name] = n;
  }
  // (The base set's face is pixel art: crisp in every look. A painted
  // one is smoothed as the look smooths the rest.)
  final headSurface = Surface(
    texture: faces[FacetFace.neutral],
    lit: lit,
    crisp: model.spec.style != FacetStyle.painted,
    name: 'face',
  );
  final surfaces = {
    'body': Surface(texture: page, lit: lit, name: 'body'),
    'head': headSurface,
    'skull': Surface(texture: page, lit: lit, name: 'skull'),
    'hair': Surface(texture: page, lit: lit, doubleSided: true, name: 'hair'),
    'hat': Surface(texture: page, lit: lit, name: 'hat'),
    'under': Surface(texture: page, lit: lit, name: 'under'),
    // (Its hinged front, swung up, shows its underside: the same cloth.)
    'tail': Surface(texture: page, lit: lit, doubleSided: true, name: 'tail'),
    'skirt': Surface(texture: page, lit: lit, name: 'skirt'),
    'hem': Surface(texture: page, lit: lit, name: 'hem'),
    'acc': Surface(texture: page, lit: lit, doubleSided: true, name: 'acc'),
    'gear': Surface(texture: gear, lit: lit, doubleSided: true, name: 'gear'),
    // (An open jacket shows its inside too.)
    'outer': Surface(texture: page, lit: lit, doubleSided: true, name: 'outer'),
    // (A see-through jacket: its picture, tinted; both its sides show.)
    clearLayerPart: Surface(
      texture: page,
      color: clearLayerTint(model.spec).color,
      lit: lit,
      doubleSided: true,
      clear: clearLayerLookOf(model.spec),
      name: clearLayerPart,
    ),
    clearLayerTrimPart: Surface(
      texture: page,
      lit: lit,
      doubleSided: true,
      name: clearLayerTrimPart,
    ),
    // (Under the hems: the cloth darkened, baked in or, lit, by its colour.)
    'shade': Surface(
      texture: page,
      lit: lit,
      color: lit ? hemShadeColor : 0xFFFFFFFF,
      name: 'shade',
    ),
  };
  // See-through slots: one surface each, in their tint, over their page
  // or plain (facetClearPage); the .glb writes the same.
  final clearSurfaces = <String, Surface>{};
  Surface? clearSurface(String? slot) {
    final t = clearTint(model.spec.clear[slot]);
    if (slot == null || t == null) return null;
    return clearSurfaces[slot] ??= Surface(
      texture: switch (facetClearPage(model.spec, slot)) {
        'gear' => gear,
        'body' => page,
        _ => null,
      },
      color: t.color,
      lit: lit,
      // (Its far side shows through its near one.)
      doubleSided: true,
      clear: facetClearLook(slot, t),
      name: 'clear $slot',
    );
  }

  // The cloth bones and leg bends (cloth.dart), solved once a frame.
  final cloth = facetClothState(model, joints);
  // The hands: each shape a node of its own, the model's shown
  // ([FacetCharacter.setHandShape]; hand_shapes.dart).
  final body = model.parts['body'];
  final split = body == null ? null : splitFacetHands(model, body);
  final handNodes = <String, Map<HandShape, Node>>{};
  final skinned = <(Node, FacetMesh)>[];
  for (final (entry, hand) in [
    for (final e in model.parts.entries)
      (split != null && e.key == 'body' ? MapEntry(e.key, split.$2) : e, null),
    for (final h in split?.$1 ?? const <FacetHandMesh>[])
      (MapEntry('body', h.mesh), h),
  ]) {
    final fm = entry.value;
    final clearSlot = entry.key.startsWith('clear:')
        ? entry.key.substring(6)
        : null;
    // Each node owns its mesh (skinning rewrites the positions).
    final mesh = Mesh(
      positions: Float32List.fromList(fm.mesh.positions),
      normals: Float32List.fromList(fm.mesh.normals),
      uvs: fm.mesh.uvs,
      indices: fm.mesh.indices,
      // (The baked light stands in for the scene's.)
      colors: lit ? null : fm.mesh.colors,
      sortOffsets: fm.mesh.sortOffsets,
    );
    final node = Node(
      name: hand == null
          ? 'skin:${entry.key}'
          : 'skin:hand${hand.side}_${hand.shape.name}',
      mesh: mesh,
      sortGroup: facetSortGroup,
      material: clearSurface(clearSlot) ?? surfaces[entry.key],
      depthBias: facetPartDepthBias(model.spec, entry.key),
    )..skin = facetPartSkin(model, entry.key, mesh, cloth, fm);
    skinned.add((node, fm));
    if (hand == null || hand.shown) root.add(node);
    if (hand != null) (handNodes[hand.side] ??= {})[hand.shape] = node;
  }
  // Moving parts: rigid pieces on their joints, turning about a pivot.
  final moving = <_Moving>[];
  for (final (mi, (m, fm)) in model.movers.indexed) {
    final p = Float32List.fromList(fm.mesh.positions);
    for (var i = 0; i < p.length; i += 3) {
      p[i] -= m.pivot.x;
      p[i + 1] -= m.pivot.y;
      p[i + 2] -= m.pivot.z;
    }
    final parent = joints[facetJoints[m.joint]]!;
    final node = Node(
      name: 'move:${m.name}',
      sortGroup: facetSortGroup,
      mesh: Mesh(
        positions: p,
        normals: Float32List.fromList(fm.mesh.normals),
        uvs: fm.mesh.uvs,
        indices: fm.mesh.indices,
        colors: lit ? null : fm.mesh.colors,
      ),
      material:
          clearSurface(
            mi < model.moverSlots.length ? model.moverSlots[mi] : null,
          ) ??
          surfaces[m.gear ? 'gear' : 'acc'],
      depthBias: facetMoverDepthBias(model.spec, m),
      position: m.pivot - at[facetJoints[m.joint]]!,
    );
    parent.add(node);
    moving.add(_Moving(m, node, parent));
  }
  for (final w in model.wristBalls) {
    final side = w.side;
    joints['lowerArm$side']!.add(
      Node(
        name: 'wrist$side',
        sortGroup: facetSortGroup,
        mesh: Mesh(
          positions: Float32List.fromList(w.mesh.positions),
          normals: Float32List.fromList(w.mesh.normals),
          uvs: w.mesh.uvs,
          indices: w.mesh.indices,
          colors: lit ? null : w.mesh.colors,
        ),
        material: surfaces[w.part] ?? surfaces['body'],
        // (Under the cuff and the sleeve: they sit over it.)
        depthBias: wristDepthBias * facetBiasScale(model.spec),
        position: at['hand$side']! - at['lowerArm$side']!,
      ),
    );
  }
  return FacetCharacter._(
      model,
      root,
      joints,
      page,
      faces,
      headSurface,
      moving,
      gear,
    )
    .._skins.addAll(skinned)
    .._hands.addAll(handNodes)
    .._handShown.addAll({
      for (final side in handNodes.keys)
        side: side == 'L' ? model.handL : model.handR,
    });
}

/// Builds [spec] in one step.
Future<FacetCharacter> buildFacet(
  FacetSpec spec, {
  FacetLook look = FacetLook.ps1,
  bool lit = false,
}) => instantiateFacet(FacetModel.build(spec, look), lit: lit);

/// How damped a spring or hang mover's swing is (of critical damping):
/// the stage's and the .glb's (EXPORTS.md, Moving parts).
const moverDampingRatio = 0.16;

/// A spring or hang mover's idle sway: how often a second, and how far
/// (of its length) its heavy end sways sideways when all is still.
const moverIdleSwayRate = 0.7, moverIdleSway = 0.07;

/// How much of a hang mover's rest direction keeps to the body's upright
/// (the rest to the joint's).
const hangBodyShare = 0.8;

/// A moving part in a scene, and where its spring is.
class _Moving {
  _Moving(this.mover, this.node, this.parent) : rest = node.position.clone();
  final FacetMover mover;
  final Node node, parent;
  final Vector3 rest;
  double? _time;
  Vector3 _tip = Vector3.zero(), _vel = Vector3.zero();

  void update(double time, Matrix4 joint, Matrix4 base) {
    final m = mover;
    switch (m.kind) {
      case MoverKind.spin:
        node.rotation = Quaternion.axisAngle(
          m.axis,
          2 * math.pi * (m.rate * time + m.phase),
        );
      case MoverKind.bob:
        node.position =
            rest +
            m.axis *
                (m.length * math.sin(2 * math.pi * (m.rate * time + m.phase)));
      case MoverKind.spring || MoverKind.hang:
        final turn = joint.getRotation();
        final pivot = joint.transformed3(rest);
        // Where its heavy end would be at rest, with a slow idle sway.
        final side = turn.transformed(_across(m.axis));
        final sway =
            math.sin(2 * math.pi * (moverIdleSwayRate * time + m.phase)) *
            m.length *
            moverIdleSway;
        // (What hangs keeps mostly to the body's upright, not the
        // joint's.)
        final along = m.kind == MoverKind.hang
            ? (base.getRotation().transformed(m.axis) * hangBodyShare +
                      turn.transformed(m.axis) * (1 - hangBodyShare))
                  .normalized()
            : turn.transformed(m.axis);
        final home = pivot + along * m.length + side * sway;
        final last = _time;
        final dt = last == null ? -1.0 : time - last;
        if (dt <= 0 || dt > 0.25) {
          _tip = home;
          _vel = Vector3.zero();
        } else {
          // A soft, underdamped spring toward home, in small steps.
          final w = 2 * math.pi * m.rate, steps = (dt / 0.008).ceil();
          final h = dt / steps;
          for (var i = 0; i < steps; i++) {
            final a =
                (home - _tip) * (w * w) - _vel * (2 * moverDampingRatio * w);
            _vel += a * h;
            _tip += _vel * h;
          }
          // (It is a rod: its end stays at arm's length from the pivot.)
          final arm = _tip - pivot;
          if (arm.length > 1e-6) _tip = pivot + arm.normalized() * m.length;
        }
        _time = time;
        final local = turn.transposed().transformed(
          (_tip - pivot).normalized(),
        );
        node.rotation = Quaternion.fromTwoVectors(m.axis, local);
    }
  }

  static Vector3 _across(Vector3 axis) {
    final a = axis.cross(Vector3(0, 0, 1));
    return a.length < 0.1 ? Vector3(1, 0, 0) : a.normalized();
  }
}

/// How far a wrist ball sorts behind where it stands, in head heights
/// (times `head.height / 0.265`, as every part's `depthBias`): under the
/// cuff and the sleeve, which sit over it.
const wristDepthBias = -0.01;

/// A small round ball at the wrist, PS1 style: it fills the bend between
/// the fore arm and the hand, so no move shows a hard kink there. It wears
/// what the end of the fore arm wears (skin, or the sleeve that reaches
/// the wrist): its colour is that of the arm's last ring, and it is a
/// little thinner than that ring, so a cuff or a sleeve sits over it.
/// Past the end of an arm much thicker than its hand (a child's sleeve) it
/// is no thicker than the hand, so what lies in the palm lies clear of it
/// ([wristBallFit]).
/// It turns with the fore arm (the hand bends about its middle).
class FacetWristBall {
  const FacetWristBall(this.side, this.mesh, this.part);

  /// 'L' or 'R'.
  final String side;

  /// Its facets about its middle, the hand joint's bind place (the
  /// baked light in its colours; one texel of [part]'s on the body page
  /// for every corner).
  final Mesh mesh;

  /// The part whose look it wears: 'body' (skin), 'outer' or 'under'.
  final String part;
}

/// How far (0 to 1) a wrist ball is made for the hand past the end of the
/// arm, for an arm [arm] thick there (its radius) and a hand [handW] wide:
/// 0 up to an arm a quarter wider than the wrist of the hand (the ball is
/// round), 1 from half as wide again.
double wristBallFit(double arm, double handW) {
  final x = ((arm / (handW * 0.31) - 1.25) / 0.25).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// [FacetModel.wristBalls]' ball at [side]; null when the arm has no
/// ring at the wrist.
FacetWristBall? _wristBall(FacetModel model, String side) {
  final at = model.bindJoints;
  final arm = facetJoints.indexOf('lowerArm$side');
  final wrist = at['hand$side']!;
  // The fore arm's ring nearest the wrist, part by part: the outermost
  // (a sleeve over the skin) wins.
  String? part;
  var radius = 0.0, u = 0.0, v = 0.0;
  for (final e in model.parts.entries) {
    if (!const {'body', 'outer', 'under'}.contains(e.key)) continue;
    final fm = e.value;
    final m = fm.mesh;
    var lowest = double.infinity;
    for (var i = 0; i < m.vertexCount; i++) {
      if (!_follows(fm, i, arm)) continue;
      lowest = math.min(lowest, m.positions[i * 3 + 1]);
    }
    if (lowest > wrist.y + 0.04) continue;
    var sum = 0.0, n = 0, bu = 0.0, bv = 0.0;
    for (var i = 0; i < m.vertexCount; i++) {
      if (!_follows(fm, i, arm)) continue;
      if (m.positions[i * 3 + 1] > lowest + 0.004) continue;
      final dx = m.positions[i * 3] - wrist.x;
      final dz = m.positions[i * 3 + 2] - wrist.z;
      sum += math.sqrt(dx * dx + dz * dz);
      n++;
      bu += m.uvs[i * 2];
      bv += m.uvs[i * 2 + 1];
    }
    if (n == 0) continue;
    final r = sum / n;
    if (part == null || r > radius) {
      (part, radius, u, v) = (e.key, r, bu / n, bv / n);
    }
  }
  if (part == null || radius <= 0) return null;
  // Six round, three rings: a ball of 24 facets, a touch flattened
  // front to back as a wrist is. Below the end of the arm, a hand much
  // smaller than the arm has a small ball: as thick as the hand is.
  final r = radius * 0.86;
  final fit = wristBallFit(radius, model.spec.handW);
  final low = r + (math.min(r, model.spec.handW * 0.216) - r) * fit;
  final b = MeshBuilder();
  final colours = <int>[];
  const around = 6;
  final wide = math.sqrt(3) / 2;
  final rows = [
    (r, 0.0),
    (r * (0.5 + 0.25 * fit), wide * r),
    (low * -0.5, wide * low),
    (-low, 0.0),
  ];
  Vector3 point(int row, int k) {
    final (y, w) = rows[row];
    final a = (k + (row.isOdd ? 0.5 : 0)) * 2 * math.pi / around;
    return Vector3(math.cos(a) * w, y, math.sin(a) * w * 0.85);
  }

  void face(Vector3 p0, Vector3 p1, Vector3 p2) {
    final nrm = (p1 - p0).cross(p2 - p0)..normalize();
    final s = (facetShade(nrm) * 255).round().clamp(0, 255);
    final first = b.vertex(p0.x, p0.y, p0.z, nrm.x, nrm.y, nrm.z, u, v);
    b.vertex(p1.x, p1.y, p1.z, nrm.x, nrm.y, nrm.z, u, v);
    b.vertex(p2.x, p2.y, p2.z, nrm.x, nrm.y, nrm.z, u, v);
    b.triangle(first, first + 1, first + 2);
    colours.addAll(List.filled(3, 0xFF000000 | (s << 16) | (s << 8) | s));
  }

  for (var row = 0; row + 1 < rows.length; row++) {
    for (var k = 0; k < around; k++) {
      final a0 = point(row, k), a1 = point(row, k + 1);
      final b0 = point(row + 1, k), b1 = point(row + 1, k + 1);
      if (row == 0) {
        face(a0, b1, b0);
      } else if (row == rows.length - 2) {
        face(a0, a1, b0);
      } else {
        face(a0, b1, b0);
        face(a0, a1, b1);
      }
    }
  }
  final built = b.build();
  return FacetWristBall(
    side,
    Mesh(
      positions: built.positions,
      normals: built.normals,
      uvs: built.uvs,
      indices: built.indices,
      colors: Uint32List.fromList(colours),
    ),
    part,
  );
}

/// Whether vertex [i] of [fm] follows joint [joint] for the most part.
bool _follows(FacetMesh fm, int i, int joint) {
  for (var k = 0; k < 4; k++) {
    if (fm.joints[i * 4 + k] == joint && fm.weights[i * 4 + k] >= 0.6) {
      return true;
    }
  }
  return false;
}
