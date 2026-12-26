// The realistic style's bodies as every character's measurements: the
// figures (`body_figure.dart`) written as a `FacetSpec` (the skeleton's
// joints, the trunk's rings, the limbs' rings), so the same body sliders
// (`Proportions`, `BodyTweaks`) reshape them and what is worn can be cut
// from the same rings.
import '../design.dart' show BodyTweaks, Proportions, proportionedSpec;
import '../fit.dart';
import '../painter.dart' show shadeColor;
import '../parts.dart';
import '../spec.dart';
import 'body_figure.dart';
import 'face_look.dart';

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
    this.stubble = 0,
    this.underwear = true,
    this.accessories = const {},
    RFaceLook? face,
  }) : _face = face; // ignore: prefer_initializing_formals

  static const kind = 'character';
  static const model = 'realistic';
  static const version = 2;

  final String name;
  final RealisticSex sex;

  /// The body sliders, the very ones of the base set's characters.
  final Proportions proportions;
  final BodyTweaks tweaks;

  /// The man's beard: 0 a clean shave, up to 1 a few days' growth.
  final double stubble;

  /// Whether it wears its underwear (the template's own; off: the bare
  /// figure a game dresses, smooth as a doll).
  final bool underwear;

  /// What it wears in the accessory slots (`PartSlot.accessories`): a
  /// slot's name to the id of one of the base set's accessory parts.
  final Map<String, String> accessories;

  final RFaceLook? _face;

  /// Its face: which bare face, skin tone, nose, eyes, ears, lips and
  /// brows of the sheets, and whether it has the beard, the moustache
  /// and the glasses (as it starts: the body's own).
  RFaceLook get face =>
      _face ?? (sex == RealisticSex.female ? RFaceLook.woman : RFaceLook.man);

  /// Its measurements, with the sliders applied.
  FacetSpec get spec => realisticSpec(sex, proportions, tweaks);

  RealisticDesign copyWith({
    String? name,
    RealisticSex? sex,
    Proportions? proportions,
    BodyTweaks? tweaks,
    double? stubble,
    bool? underwear,
    Map<String, String>? accessories,
    RFaceLook? face,
  }) => RealisticDesign(
    name: name ?? this.name,
    sex: sex ?? this.sex,
    proportions: proportions ?? this.proportions,
    tweaks: tweaks ?? this.tweaks,
    stubble: stubble ?? this.stubble,
    underwear: underwear ?? this.underwear,
    accessories: accessories ?? this.accessories,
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
    if (stubble != 0) 'stubble': stubble,
    if (!underwear) 'underwear': false,
    if (accessories.isNotEmpty) 'accessories': accessories,
    if (_face != null) 'face': _face.toJson(),
  };

  /// Whether [j] is a realistic character's file.
  static bool isRealistic(Object? j) => j is Map && j['model'] == model;

  factory RealisticDesign.fromJson(Map<String, Object?> j) => RealisticDesign(
    name: j['name'] as String? ?? 'Character',
    sex: RealisticSex.named(j['body']),
    proportions: Proportions.fromJson(j['proportions']),
    tweaks: BodyTweaks.fromJson(j['tweaks']),
    stubble: ((j['stubble'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
    underwear: j['underwear'] != false,
    accessories: {
      if (j['accessories'] case final Map m)
        for (final e in m.entries)
          if (e.value is String) '${e.key}': e.value as String,
    },
    face: j['face'] is Map ? RFaceLook.fromJson(j['face']) : null,
  );
}

/// The body [s] wearing [accessories] (slot name: an accessory's id) and
/// nothing else: what the base set's accessory parts are built on for a
/// realistic body.
FacetSpec realisticWearSpec(FacetSpec s, Map<String, String> accessories) =>
    _with(s, s.torso, s.shoulderX, accessories: accessories);

/// The realistic body [s] as the base set's wardrobe measures a body:
/// its own outline at the hips, waist, chest and shoulders, and its
/// limbs' thickness, read from its rings. Every garment of the base
/// set is cut from this ([TopPart.fit], [BottomPart.fit]).
BodyForm realisticForm(FacetSpec s) {
  final rings = [...s.torso]..sort((a, b) => a.y.compareTo(b.y));
  ({double w, double front, double back}) at(double y) {
    var lo = rings.first, hi = rings.last;
    for (var i = 0; i + 1 < rings.length; i++) {
      if (rings[i].y <= y && rings[i + 1].y >= y) {
        lo = rings[i];
        hi = rings[i + 1];
        break;
      }
    }
    if (y <= rings.first.y) hi = lo = rings.first;
    if (y >= rings.last.y) lo = hi = rings.last;
    final f = hi.y == lo.y ? 0.0 : (y - lo.y) / (hi.y - lo.y);
    double mix(double a, double b) => a + (b - a) * f;
    return (
      w: mix(lo.w, hi.w),
      front: mix(lo.front + lo.z, hi.front + hi.z),
      back: mix(lo.back - lo.z, hi.back - hi.z),
    );
  }

  double limb(List<LimbRing> of, double t) {
    final l = [...of]..sort((a, b) => a.t.compareTo(b.t));
    double r(LimbRing g) => (g.rx + g.rz) / 2;
    if (t <= l.first.t) return r(l.first);
    for (var i = 0; i + 1 < l.length; i++) {
      if (l[i + 1].t >= t) {
        final span = l[i + 1].t - l[i].t;
        final f = span <= 0 ? 0.0 : (t - l[i].t) / span;
        return r(l[i]) + (r(l[i + 1]) - r(l[i])) * f;
      }
    }
    return r(l.last);
  }

  return BodyForm(
    base: s,
    hips: at(s.hipsY),
    waist: at(s.spineY),
    chest: at(s.chestY),
    shoulders: at(s.shoulderY),
    upperArmR: limb(s.arm, 0.4),
    elbowR: limb(s.arm, 1),
    foreArmR: limb(s.arm, 1.3),
    wristR: limb(s.arm, 2),
    thighR: limb(s.leg, 0.3),
    kneeR: limb(s.leg, 1),
    calfR: limb(s.leg, 1.35),
    ankleR: limb(s.leg, 2),
  );
}

/// The body [s] dressed by the base set's own wardrobe, the way the
/// base set dresses its own bodies (`CharacterDesign.toSpec`): its top
/// [top] and bottom [bottom] (part ids; null: bare) cut from the
/// body's form, barefoot, with no accessories. Null if a part is
/// missing or has no cut.
/// [topColor] and [bottomColor] are their cloth's colours (the parts'
/// own colourways give them).
FacetSpec? realisticClothesSpec(
  FacetSpec s, {
  String? top,
  String? bottom,
  int? topColor,
  int? bottomColor,
}) {
  final topP = FacetParts.top(top ?? 'under_bare_chest');
  final bottomP = FacetParts.bottom(bottom ?? 'under_briefs');
  final topCut = topP?.fit, legCut = bottomP?.fit;
  if (topP == null || bottomP == null || topCut == null || legCut == null) {
    return null;
  }
  final form = realisticForm(s);
  final cut = topCut(form);
  final hem = cut.torso.first;
  final torso = [
    if (topP.joinsSeat)
      ...(seatRings(form, hem.y, hem, within: 1, ease: bottomP.seatEase)
        ..removeLast())
    else
      ...seatRings(
        form,
        hem.y + 0.005,
        hem,
        within: 0.92,
        ease: bottomP.seatEase,
      ),
    ...cut.torso,
  ];
  return _with(
    s,
    torso,
    s.shoulderX,
    accessories: const {},
    palette: _clothed(s.palette, topColor, bottomColor),
    topPart: topP.id,
    legPart: bottomP.id,
    shoePart: 'shoe_barefoot',
    arm: cut.arm,
    leg: legCut(form),
  );
}

FacetPalette _clothed(FacetPalette p, int? top, int? bottom) => FacetPalette(
  skin: p.skin,
  skinShade: p.skinShade,
  hair: p.hair,
  hairShade: p.hairShade,
  hairLight: p.hairLight,
  eye: p.eye,
  top: top ?? p.top,
  topShade: top == null ? p.topShade : shadeColor(top, 0.78),
  accent: p.accent,
  accentShade: p.accentShade,
  under: p.under,
  bottom: bottom ?? p.bottom,
  bottomShade: bottom == null ? p.bottomShade : shadeColor(bottom, 0.78),
  shoe: p.shoe,
  shoeShade: p.shoeShade,
  sole: p.sole,
);

FacetSpec _with(
  FacetSpec s,
  List<TorsoRing> torso,
  double shoulderX, {
  Map<String, String>? accessories,
  String? topPart,
  String? legPart,
  String? shoePart,
  List<LimbRing>? arm,
  List<LimbRing>? leg,
  FacetPalette? palette,
}) => FacetSpec(
  topPart: topPart ?? s.topPart,
  legPart: legPart ?? s.legPart,
  shoePart: shoePart ?? s.shoePart,
  accessories: accessories ?? s.accessories,
  name: s.name,
  height: s.height,
  head: s.head,
  palette: palette ?? s.palette,
  hair: s.hair,
  top: s.top,
  legs: s.legs,
  shoes: s.shoes,
  neckY: s.neckY,
  neckR: s.neckR,
  shoulderY: s.shoulderY,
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
  handLen: s.handLen,
  handW: s.handW,
  torso: torso,
  arm: arm ?? s.arm,
  leg: leg ?? s.leg,
  footLen: s.footLen,
  footW: s.footW,
  soleH: s.soleH,
  shoeH: s.shoeH < 0 ? 0 : s.shoeH,
  headZ: s.headZ,
  stance: s.stance,
);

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
