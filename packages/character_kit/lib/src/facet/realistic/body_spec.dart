// The realistic style's bodies as every character's measurements: the
// figures (`body_figure.dart`) written as a `FacetSpec` (the skeleton's
// joints, the trunk's rings, the limbs' rings), so the same body sliders
// (`Proportions`, `BodyTweaks`) reshape them and what is worn can be cut
// from the same rings.
import 'dart:math' as math;

import '../blood_wear.dart';
import '../design.dart' show BodyTweaks, Proportions, proportionedSpec;
import '../parts.dart' show ColorChannel, FacetParts, PartSlot;
import '../spec.dart';
import '../weapons.dart';
import 'body_figure.dart';
import 'face_look.dart';
import 'ps2_reach.dart';
import 'low_cloths.dart';
import 'low_parts.dart';
import 'skin_marks.dart';

/// The two bodies.
enum RealisticSex {
  male('Man'),
  female('Woman');

  const RealisticSex(this.label);
  final String label;

  /// The figure as drawn.
  RFigure get figure => this == female ? RFigure.woman : RFigure.man;

  static RealisticSex named(Object? name) {
    for (final s in values) {
      if (s.name == name) return s;
    }
    return male;
  }
}

const _palette = FacetPalette(
  skin: 0xFFDDA883,
  skinShade: 0xFFA8684E,
  hair: 0xFF3A2B21,
  hairShade: 0xFF261C16,
  hairLight: 0xFF685240,
  eye: 0xFF68422A,
  top: 0xFFE4E2DE,
  topShade: 0xFFB2AFAC,
  accent: 0xFF4A4E58,
  accentShade: 0xFF33363E,
  under: 0xFFE4E2DE,
  bottom: 0xFFE4E2DE,
  bottomShade: 0xFFB2AFAC,
  shoe: 0xFFDDA883,
  shoeShade: 0xFFA8684E,
  sole: 0xFFA8684E,
);

FacetSpec _measured(RFigure f) {
  final t = f.trunk;
  return FacetSpec(
    name: f.female ? 'Woman' : 'Man',
    height: f.height,
    head: FacetHead(height: f.headH, eyeY: 0.528, mouthY: 0.204, ears: true),
    palette: _palette,
    hair: HairStyle.bob,
    top: TopStyle.layeredTee,
    legs: LegStyle.longShorts,
    shoes: ShoeStyle.skate,
    neckY: f.neckY,
    neckR: f.neckR,
    shoulderY: f.shoulderY,
    shoulderX: f.shoulderX,
    chestY: f.chestY,
    spineY: f.spineY,
    hipsY: f.hipsY,
    legTopY: f.legTopY,
    legX: f.legX,
    stance: f.stance,
    kneeY: f.kneeY,
    ankleY: f.ankleY,
    upperArm: f.upperArm,
    foreArm: f.foreArm,
    handLen: f.handLen,
    handW: f.handW,
    headZ: 0,
    // The trunk's rings, crotch to the shoulders' tops: the figure's own
    // outline (half width, front, back about the widest line).
    torso: [
      for (var i = 0; i < t.length; i += 6)
        if (t[i] <= f.shoulderY + 0.04)
          TorsoRing(
            t[i],
            t[i + 1],
            t[i + 2] - t[i + 4],
            t[i + 4] - t[i + 3],
            z: t[i + 4],
          ),
    ],
    // The limbs' rings: each the figure's own, as half width and half
    // depth about its middle.
    arm: [
      for (var i = 0; i < f.arm.length; i += 7)
        LimbRing(
          f.arm[i],
          (f.arm[i + 1] + f.arm[i + 2]) / 2,
          rz: (f.arm[i + 3] + f.arm[i + 4]) / 2,
          x: (f.arm[i + 1] - f.arm[i + 2]) / 2 + f.arm[i + 5],
          z: (f.arm[i + 3] - f.arm[i + 4]) / 2 + f.arm[i + 6],
        ),
    ],
    leg: [
      for (var i = 0; i < f.leg.length; i += 7)
        LimbRing(
          f.leg[i],
          (f.leg[i + 2] + f.leg[i + 4]) / 2,
          rz: (f.leg[i + 1] + f.leg[i + 3]) / 2,
          x: (f.leg[i + 2] - f.leg[i + 4]) / 2 + f.leg[i + 5],
          z: (f.leg[i + 1] - f.leg[i + 3]) / 2 + f.leg[i + 6],
        ),
    ],
    footLen: f.footLen,
    footW: f.footW,
    soleH: 0,
    shoeH: f.ankleY,
  );
}

/// The man: 1.78 m, 6.8 heads, broad in the shoulder and chest, narrow
/// in the hip.
final FacetSpec realisticMale = _measured(RFigure.man);

/// The woman: 1.66 m, 7 heads, a bust, a small waist, hips wider than
/// her shoulders' joints, legs long for her size.
final FacetSpec realisticFemale = _measured(RFigure.woman);

/// The body of [sex] as measured.
FacetSpec realisticBase(RealisticSex sex) =>
    sex == RealisticSex.female ? realisticFemale : realisticMale;

/// What a low-poly character starts from: its clothes are its own skin
/// (one mesh, one small picture: `ps2_shape.dart`), and an outfit is a
/// whole look, head to foot. Each piece of it can be another
/// (`low_parts.dart`), and either body can wear any.
enum ROutfit {
  /// A pullover hoodie with raglan sleeves, baggy faded jeans stacking
  /// over skate sneakers, a beanie.
  hoodie('Hoodie and baggy jeans'),

  /// A fitted crop tank, low flared jeans with a belt, a wristband,
  /// sneakers; the hair drawn back in a ponytail.
  cropTank('Crop tank and flared jeans'),

  /// A striped tee over long white sleeves, baggy cuffed jeans, canvas
  /// low tops, shaggy hair, two chains, a watch and beads.
  stripedTee('Striped tee and baggy jeans');

  const ROutfit(this.label);
  final String label;

  /// The outfit a body starts in.
  static ROutfit of(RealisticSex sex) =>
      sex == RealisticSex.female ? cropTank : hoodie;

  static ROutfit? named(Object? name) {
    for (final o in values) {
      if (o.name == name) return o;
    }
    return null;
  }
}

/// A realistic character as it is saved: which body, and the same body
/// sliders every character has. (Clothes, hair and the face's own
/// choices are later layers; the file says `model: realistic`, where the
/// base set's say `facet`, so a loader knows which builder it is for.)
class RealisticDesign {
  const RealisticDesign({
    this.name = 'Character',
    this.sex = RealisticSex.male,
    this.proportions = const Proportions(),
    this.tweaks = const BodyTweaks(),
    this.shape = const RBodyShape(),
    this.stubble = 0,
    this.underwear = true,
    this.accessories = const {},
    this.clothes = const {},
    this.colors = const {},
    this.pictures = const {},
    this.outfit,
    this.blood,
    this.skinMarks = const [],
    this.rightHand,
    this.leftArm,
    this.leftHand,
    RFaceLook? face,
  }) : _face = face; // ignore: prefer_initializing_formals

  /// A new character as the creator starts one: the low-poly figure in
  /// its body's own outfit.
  RealisticDesign.dressed({
    String name = 'Character',
    RealisticSex sex = RealisticSex.male,
  }) : this(name: name, sex: sex, outfit: ROutfit.of(sex));

  static const kind = 'character';
  static const model = 'realistic';
  static const version = 2;

  final String name;
  final RealisticSex sex;

  /// The body sliders, the very ones of the base set's characters.
  final Proportions proportions;
  final BodyTweaks tweaks;

  /// The low-poly figure's own sliders beside them (its waist, seat,
  /// thighs and calves).
  final RBodyShape shape;

  /// The man's beard: 0 a clean shave, up to 1 a few days' growth.
  final double stubble;

  /// Whether it wears its underwear (the template's own; off: the bare
  /// figure a game dresses, smooth as a doll).
  final bool underwear;

  /// What it wears in the accessory slots (`PartSlot.accessories`): a
  /// slot's name to the id of one of the base set's accessory parts.
  final Map<String, String> accessories;

  /// The low-poly figure's clothes where they are not its [outfit]'s own:
  /// a slot's name (`PartSlot`: hair, top, bottom, shoes, neck, wrists,
  /// underpants, bra) to
  /// a [LowPart]'s id, or [LowWear.bare]. Saved under the names the base
  /// set's characters save theirs.
  final Map<String, String> clothes;

  /// Its clothes' and hair's changed colours, by `ColorChannel` (ARGB),
  /// as the base set's.
  final Map<String, int> colors;

  /// Pictures of its own on its clothes: a slot's name to the picture as
  /// `LowPanels.pack` gives it. 'bottom' on trousers and shorts, 'skirt'
  /// on a skirt (`LowSkirtStrip.pack`). Or the name of one of the
  /// creator's own (`LowCloths`).
  final Map<String, String> pictures;

  /// Everything the low-poly figure has on (null: the detailed body).
  LowWear? get wear => outfit == null
      ? null
      : LowWear.of(
          outfit!,
          sex,
          clothes,
          colors,
          pictures[PartSlot.bottom.name] == LowCloths.finer,
        );

  /// The face as it is painted: with the roots of a beard that is a piece
  /// of its own round the mouth, and the moustache in the beard's colour.
  RFaceLook get paintedFace {
    final w = wear;
    if (w?.at(PartSlot.beard) == null) return face;
    return face.grown(
      w!.colors[ColorChannel.beard] ??
          w.colors[ColorChannel.hair] ??
          w.hair.own[ColorChannel.hair] ??
          0xFF332016,
    );
  }

  /// The low-poly look: the whole figure dressed in this outfit, one
  /// mesh with mitten hands and one small painted picture
  /// (`ps2_shape.dart`). Null: the detailed body of the earlier passes
  /// (underwear and accessory slots), kept for files saved with it.
  final ROutfit? outfit;

  /// The blood on it, as a base-set character's (null: none).
  final BloodWear? blood;

  /// The marks on its skin, the first under the others.
  final List<SkinMark> skinMarks;

  /// What it carries, as a base-set character's: a thing in the right
  /// hand, a shield on the left arm or a thing in the left hand (any that
  /// is held in a hand), never both ([withWeapon], [withLeftHand]).
  final WeaponDesign? rightHand, leftArm, leftHand;

  /// This design with [w] carried where its type goes (null with
  /// [carry]: that place emptied).
  RealisticDesign withWeapon(WeaponCarry carry, WeaponDesign? w) =>
      carry == WeaponCarry.rightHand
      ? _carrying(w, leftArm, leftHand)
      : _carrying(rightHand, w, w == null ? leftHand : null);

  /// This design with [w] in the left hand (null: the hand emptied).
  RealisticDesign withLeftHand(WeaponDesign? w) =>
      _carrying(rightHand, w == null ? leftArm : null, w);

  /// This design carrying nothing.
  RealisticDesign get emptyHanded =>
      rightHand == null && leftArm == null && leftHand == null
      ? this
      : _carrying(null, null, null);

  /// The hand shapes (`L`, `R`) it carries its things with (none for an
  /// empty hand; a shield is on the arm).
  Map<String, String> get heldHands => {
    if (leftHand != null) 'L': handFor(leftHand!.weaponTypeOf?.kind).name,
    if (rightHand != null) 'R': handFor(rightHand!.weaponTypeOf?.kind).name,
  };

  RealisticDesign _carrying(
    WeaponDesign? right,
    WeaponDesign? arm,
    WeaponDesign? left,
  ) => RealisticDesign(
    rightHand: right,
    leftArm: arm,
    leftHand: left,
    skinMarks: skinMarks,
    blood: blood,
    outfit: outfit,
    name: name,
    sex: sex,
    proportions: proportions,
    tweaks: tweaks,
    shape: shape,
    stubble: stubble,
    underwear: underwear,
    accessories: accessories,
    clothes: clothes,
    colors: colors,
    pictures: pictures,
    face: _face,
  );

  final RFaceLook? _face;

  /// Its face: which bare face, skin tone, nose, eyes, ears, lips and
  /// brows of the sheets, and whether it has the beard, the moustache
  /// and the glasses (as it starts: the body's own).
  RFaceLook get face =>
      _face ?? (sex == RealisticSex.female ? RFaceLook.woman : RFaceLook.man);

  /// Its measurements, with the sliders applied.
  FacetSpec get spec {
    if (outfit == null) return realisticSpec(sex, proportions, tweaks);
    final s = realisticSpec(sex, proportions, ps2Reach(tweaks));
    return _with(
      s,
      s.torso,
      s.shoulderX,
      hands: realisticHands(sex),
      // (No higher than the neck's foot leaves room for.)
      shoulderY:
          s.shoulderY +
          shape.shoulderHeight *
              (shape.shoulderHeight > 0
                  ? math.min(
                      0.02 * s.height / 1.75,
                      (s.neckY - s.shoulderY) * 0.5,
                    )
                  : 0.028 * s.height / 1.75),
    );
  }

  RealisticDesign copyWith({
    String? name,
    RealisticSex? sex,
    Proportions? proportions,
    BodyTweaks? tweaks,
    RBodyShape? shape,
    double? stubble,
    bool? underwear,
    Map<String, String>? accessories,
    Map<String, String>? clothes,
    Map<String, int>? colors,
    Map<String, String>? pictures,
    ROutfit? Function()? outfit,
    RFaceLook? face,
    BloodWear? Function()? blood,
    List<SkinMark>? skinMarks,
  }) => RealisticDesign(
    skinMarks: skinMarks ?? this.skinMarks,
    rightHand: rightHand,
    leftArm: leftArm,
    leftHand: leftHand,
    blood: blood == null ? this.blood : blood(),
    outfit: outfit == null ? this.outfit : outfit(),
    name: name ?? this.name,
    sex: sex ?? this.sex,
    proportions: proportions ?? this.proportions,
    tweaks: tweaks ?? this.tweaks,
    shape: shape ?? this.shape,
    stubble: stubble ?? this.stubble,
    underwear: underwear ?? this.underwear,
    accessories: accessories ?? this.accessories,
    clothes: clothes ?? this.clothes,
    colors: colors ?? this.colors,
    pictures: pictures ?? this.pictures,
    face: face ?? _face,
  );

  Map<String, Object?> toJson() => {
    'kind': kind,
    'version': version,
    'model': model,
    'name': name,
    'body': sex.name,
    if (!proportions.isIdentity) 'proportions': proportions.toJson(),
    if (!tweaks.isIdentity) 'tweaks': tweaks.toJson(),
    if (!shape.isIdentity) 'shape': shape.toJson(),
    if (stubble != 0) 'stubble': stubble,
    if (!underwear) 'underwear': false,
    for (final e in clothes.entries)
      if (!_onTop.contains(e.key)) e.key: e.value,
    if (accessories.isNotEmpty || clothes.keys.any(_onTop.contains))
      'accessories': {
        ...accessories,
        for (final e in clothes.entries)
          if (_onTop.contains(e.key)) e.key: e.value,
      },
    if (colors.isNotEmpty) 'colors': colors,
    if (pictures.isNotEmpty) 'pictures': pictures,
    if (outfit != null) 'outfit': outfit!.name,
    if (_face != null) 'face': _face.toJson(),
    'blood': ?blood?.toJson(),
    if (skinMarks.isNotEmpty)
      'skinMarks': [for (final m in skinMarks) m.toJson()],
    if (rightHand != null || leftArm != null || leftHand != null)
      'weapons': {
        'right': ?rightHand?.toJson(),
        'left': ?leftArm?.toJson(),
        'leftHand': ?leftHand?.toJson(),
      },
  };

  /// Whether [j] is a realistic character's file.
  static bool isRealistic(Object? j) => j is Map && j['model'] == model;

  factory RealisticDesign.fromJson(Map<String, Object?> j) => RealisticDesign(
    name: j['name'] as String? ?? 'Character',
    sex: RealisticSex.named(j['body']),
    proportions: Proportions.fromJson(j['proportions']),
    tweaks: BodyTweaks.fromJson(j['tweaks']),
    shape: RBodyShape.fromJson(j['shape']),
    stubble: ((j['stubble'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
    underwear: j['underwear'] != false,
    accessories: {
      if (j['accessories'] case final Map m)
        for (final e in m.entries)
          if (e.value case final String id)
            if (ROutfit.named(j['outfit']) == null || !_low(e.key, id))
              '${e.key}': id,
    },
    clothes: {
      if (ROutfit.named(j['outfit']) != null) ...{
        for (final slot in LowWear.slots)
          if (!_onTop.contains(slot.name))
            if (j[slot.name] case final String id) slot.name: id,
        if (j['accessories'] case final Map m)
          for (final slot in _onTop)
            if (m[slot] case final String id when _low(slot, id)) slot: id,
      },
    },
    colors: {
      if (j['colors'] case final Map m)
        for (final e in m.entries)
          if (e.value case final num c) '${e.key}': c.toInt(),
    },
    pictures: {
      if (j['pictures'] case final Map m)
        for (final e in m.entries)
          if (e.value case final String p) '${e.key}': p,
    },
    outfit: ROutfit.named(j['outfit']),
    blood: BloodWear.fromJson(j['blood']),
    skinMarks: SkinMark.listFrom(j['skinMarks']),
    rightHand: _held(j['weapons'], 'right', WeaponCarry.rightHand),
    leftArm: _held(j['weapons'], 'left', WeaponCarry.leftForearm),
    leftHand: _held(j['weapons'], 'left', WeaponCarry.leftForearm) != null
        ? null
        : _held(j['weapons'], 'leftHand', WeaponCarry.rightHand),
    face: j['face'] is Map ? RFaceLook.fromJson(j['face']) : null,
  );
}

/// The thing at [key] of a file's weapons, if it is one carried there.
WeaponDesign? _held(Object? j, String key, WeaponCarry carry) {
  if (j is! Map) return null;
  final w = WeaponDesign.fromJson(j[key]);
  return w?.carry == carry ? w : null;
}

// The clothes slots kept under `accessories`, as the base set's are.
// (`face` there is the glasses; `face` of the design is the face itself.)
const _onTop = ['face', 'neck', 'ears', 'wrists', 'waist'];

bool _low(Object? slot, String id) =>
    id == LowWear.bare ||
    LowWear.slots.any(
      (s) => s.name == slot && FacetParts.lowPart(s, id) != null,
    );

/// The body [s] wearing [accessories] (slot name: an accessory's id) and
/// nothing else: what the base set's accessory parts are built on for a
/// realistic body.
FacetSpec realisticWearSpec(FacetSpec s, Map<String, String> accessories) =>
    _with(s, s.torso, s.shoulderX, accessories: accessories);

FacetSpec _with(
  FacetSpec s,
  List<TorsoRing> torso,
  double shoulderX, {
  Map<String, String>? accessories,
  double hands = 1,
  double? shoulderY,
}) => FacetSpec(
  accessories: accessories ?? s.accessories,
  name: s.name,
  height: s.height,
  head: s.head,
  palette: s.palette,
  hair: s.hair,
  top: s.top,
  legs: s.legs,
  shoes: s.shoes,
  neckY: s.neckY,
  neckR: s.neckR,
  shoulderY: shoulderY ?? s.shoulderY,
  shoulderX: shoulderX,
  chestY: s.chestY,
  spineY: s.spineY,
  hipsY: s.hipsY,
  legTopY: s.legTopY,
  legX: s.legX,
  kneeY: s.kneeY,
  ankleY: s.ankleY,
  upperArm: s.upperArm,
  foreArm: s.foreArm,
  handLen: s.handLen * hands,
  handW: s.handW * hands,
  torso: torso,
  arm: s.arm,
  leg: s.leg,
  footLen: s.footLen,
  footW: s.footW,
  soleH: s.soleH,
  shoeH: s.shoeH < 0 ? 0 : s.shoeH,
  headZ: s.headZ,
  stance: s.stance,
);

/// How big the low-poly figure's hands start against the ones it was
/// modelled with (they were too big for it: owner, 2026-12-26): exactly
/// the hand size slider at that size, so the grip points, the bars and
/// the moves' hold on things all follow. The slider still reaches either
/// side of it.
double realisticHands(RealisticSex sex) =>
    sex == RealisticSex.female ? 0.785 : 0.83;

/// The body of [sex] with the sliders applied: the base set's own rule
/// for every joint and limb (`proportionedSpec`), and for the trunk the
/// same rule without its collar (the base set's top rings are a
/// garment's collar and widen with the neck; these are the shoulders).
/// How big the woman's head starts against the figure it was measured
/// from: as drawn it was wide for her shoulders (owner, 2026-12-25). The
/// head slider still reaches either side of it.
const realisticWomanHead = 0.91;

FacetSpec realisticSpec(RealisticSex sex, Proportions p, BodyTweaks t) {
  final base = realisticBase(sex);
  if (sex == RealisticSex.female) {
    // (Exactly the head slider at that size: her body is untouched, so
    // she stands the head's difference shorter, 163.9 cm for 166.)
    p = Proportions(
      height: p.height,
      head: p.head * realisticWomanHead,
      legs: p.legs,
      shoulders: p.shoulders,
      build: p.build,
    );
  }
  if (p.isIdentity && t.isIdentity) return base;
  final s = proportionedSpec(base, p, t);
  final w = p.build * p.height;
  final torso = <TorsoRing>[
    for (final (i, r) in base.torso.indexed)
      () {
        final u = ((r.y - base.hipsY) / (base.chestY - base.hipsY)).clamp(
          0.0,
          1.0,
        );
        final wide = 1 + 0.14 * t.torsoWidth * u + 0.14 * t.hips * (1 - u);
        final deep = 1 + 0.10 * t.torsoWidth * u + 0.08 * t.hips * (1 - u);
        // (The shoulders' slider comes in from the waist to the chest.)
        final sh =
            1 +
            (p.shoulders - 1) *
                ((r.y - base.spineY) / (base.chestY - base.spineY)).clamp(
                  0.0,
                  1.0,
                );
        final m = t.trunkAt(base, r.y);
        return TorsoRing(
          s.torso[i].y,
          r.w * w * sh * wide * m.wide,
          r.front * w * deep * m.front,
          r.back * w * deep * m.back,
          square: r.square,
          z: s.torso[i].z,
        );
      }(),
  ];
  // (The arms stand off a thicker trunk with it.)
  return _with(s, torso, s.shoulderX * (1 + (p.build - 1) * 0.8));
}
