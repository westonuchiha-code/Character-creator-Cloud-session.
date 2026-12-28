import 'dart:math' as math;

import 'package:pixel_kit/pixel_kit.dart' show PaintedArt;

import 'jewel.dart';
import 'necklace.dart';

/// One level of the torso: half width, depth to the front and to the back
/// of the body's centre line, at height [y] (metres).
class TorsoRing {
  const TorsoRing(
    this.y,
    this.w,
    this.front,
    this.back, {
    this.square = 0.35,
    this.z = 0,
    this.v,
  });
  final double y, w, front, back, square, z;

  /// Texture row (0 top of the torso picture .. 1 bottom); from [y] if not
  /// given. A hem gives its under side a row of its own.
  final double? v;
}

/// One ring of an arm or leg: [t] runs 0 at the shoulder / hip, 1 at the
/// elbow / knee and 2 at the wrist / ankle. Two rings at the same [t] make
/// a hem (a sleeve end, a shorts leg).
class LimbRing {
  const LimbRing(this.t, this.rx, {double? rz, this.v, this.z = 0, this.x = 0})
    : rz = rz ?? rx;
  final double t, rx, rz, z, x;
  final double? v;
}

/// How far either side of an elbow or knee (as a part of the bone) the
/// two bones share the skin: rings further off than this ride wholly on
/// their own bone, so a deep bend cannot drag a shin or a fore arm flat
/// ([jointRings] puts one there on each side).
const jointBand = 0.1;

/// The rings of a limb ([rings], 0 its top, 1 the elbow or knee, 2 the
/// wrist or ankle) with one just above the joint, one at it and one just
/// below it, all on the limb's own outline (its shape and its picture
/// stay as they are). The outer two ride on their own bones and the
/// middle one turns half way (`legBends`), so the limb keeps its
/// thickness however far it bends. A single ring at the joint would have
/// to make the whole bend and pull the skin flat as far as the next one.
List<LimbRing> jointRings(List<LimbRing> rings) =>
    _ringsAt(rings, const [1 - jointBand, 1.0, 1 + jointBand]);

/// A leg's rings: [jointRings], and the same round the ankle. The skin
/// there goes with the foot at the shoe's rim (at the height [shoeH]) and
/// all with the shin soon above it (`collarGiveAt`): a ring at each and
/// one between them, so a foot bent far back curves the leg over the rim
/// instead of drawing it in from the calf down to a point. Two more down
/// the shin do that for a trouser leg, whose hem lies on the shoe.
List<LimbRing> legRings(
  List<LimbRing> rings, {
  required double kneeY,
  required double ankleY,
  required double shoeH,
}) {
  final high = math.max(0.02, shoeH - ankleY) / (kneeY - ankleY);
  return _ringsAt(jointRings(rings), [
    ...const [1.5, 1.65],
    for (final up in const [1 + collarOut, 1 + collarOut / 2, 1.0])
      if (2 - up * high > 1 + jointBand + 0.035) 2 - up * high,
  ]);
}

/// How far above a shoe's rim the leg is all the shin's, as a part of the
/// collar's own height over the ankle.
const collarOut = 0.8;

/// [rings] with one at each of [places] that has none near it, on the
/// limb's own outline.
List<LimbRing> _ringsAt(List<LimbRing> rings, List<double> places) {
  final out = [...rings];
  for (final at in places) {
    // (A hem or a ring of its own about there does as well.)
    if (out.any((r) => (r.t - at).abs() < 0.035)) continue;
    final i = out.lastIndexWhere((r) => r.t < at);
    if (i < 0 || i + 1 >= out.length) continue;
    final a = out[i], c = out[i + 1];
    if (c.t < at) continue;
    final f = (at - a.t) / (c.t - a.t);
    double l(double x, double y) => x + (y - x) * f;
    final va = a.v ?? (a.t / 2).clamp(0.0, 1.0);
    final vc = c.v ?? (c.t / 2).clamp(0.0, 1.0);
    out.insert(
      i + 1,
      LimbRing(
        at,
        l(a.rx, c.rx),
        rz: l(a.rz, c.rz),
        v: a.v == null && c.v == null ? null : l(va, vc),
        z: l(a.z, c.z),
        x: l(a.x, c.x),
      ),
    );
  }
  return out;
}

/// A see-through jacket worn over the top (`TopPart.clearFit`): the top
/// and the arms under it are whole, as with no jacket on, and this is a
/// shell of clear plastic outside them. [torso] is hem to collar, [arm]
/// its sleeve (shoulder to cuff), both already clear of what is under
/// them; [open]: worn open (no front panel). Its tint is
/// `FacetSpec.clear['outer']`.
class ClearLayer {
  const ClearLayer(this.part, this.torso, this.arm, {this.open = false});

  /// The `TopPart` id of the jacket.
  final String part;
  final List<TorsoRing> torso;
  final List<LimbRing> arm;
  final bool open;
}

enum EyeStyle { tall, sharp, round }

/// How many eyes the face has: [two] (the usual pair), [one] (a single
/// eye in the middle of the face, the nose below it), [three] (the pair
/// and a third in the forehead, with its own shape, colour and pupil).
enum EyeLayout { two, one, three }

/// How much bigger the single eye of [EyeLayout.one] is than one of a
/// pair.
const oneEyeScale = 1.2;

/// The brows over a single eye ([EyeLayout.one]): [centred], one short
/// brow over it; [meeting], the two brows joined into one over it;
/// [normal], the usual two, where they are over a pair of eyes.
enum MonoBrow { centred, meeting, normal }

enum HairStyle { bob, spikes, bucketHat }

enum TopStyle { cropJacket, layeredTee, pufferVest }

enum LegStyle { shortsAndSlouchSocks, baggyPants, longShorts }

enum ShoeStyle { platform, skate, highTop }

/// The faces a character can wear (each is its own face picture). The
/// first four are the base set every timeline uses ([FacetCharacter.faceAt]);
/// then the emotions, then mouth shapes for lip sync ([visemes]). New
/// faces are only ever added at the end.
enum FacetFace {
  neutral,
  smile,
  blink,
  talk,
  angry,
  sad,
  crying,
  surprised,
  scared,
  worried,
  determined,
  smirk,

  /// A wink of the character's own left / right eye.
  winkLeft,
  winkRight,
  laughing,
  pout,
  sleepy,
  embarrassed,
  disgusted,
  excited,
  thinking,

  /// Mouth shapes with the eyes at rest: wide open ("ah"), round ("oh"),
  /// teeth showing ("ee"), and lips shut ("m", "b", "p").
  mouthA,
  mouthO,
  mouthE,
  mouthClosed;

  /// The emotions (everything that is not a blink or a mouth shape).
  static const expressions = [
    neutral,
    smile,
    angry,
    sad,
    crying,
    surprised,
    scared,
    worried,
    determined,
    smirk,
    winkLeft,
    winkRight,
    laughing,
    pout,
    sleepy,
    embarrassed,
    disgusted,
    excited,
    thinking,
  ];

  /// Mouth shapes for lip sync, from shut to wide open.
  static const visemes = [mouthClosed, mouthE, mouthO, talk, mouthA];

  /// The face called [name] (as [Enum.name]), or null.
  static FacetFace? named(String name) {
    for (final f in values) {
      if (f.name == name) return f;
    }
    return null;
  }
}

/// Colours of a character (ARGB).
class FacetPalette {
  const FacetPalette({
    required this.skin,
    required this.skinShade,
    required this.hair,
    required this.hairShade,
    required this.hairLight,
    required this.eye,
    required this.top,
    required this.topShade,
    required this.accent,
    required this.accentShade,
    required this.under,
    required this.bottom,
    required this.bottomShade,
    required this.shoe,
    required this.shoeShade,
    required this.sole,
    this.blush = 0xFFF08A8A,
    this.line = 0xFF2A2030,
    this.sock = 0xFFF2F0E8,
    this.sockShade = 0xFFC4C6D2,
    this.outer = 0xFF1F8F8F,
    this.outerShade = 0xFF14606E,
    this.trim = 0xFFF1E6CF,
    this.trimShade = 0xFFC2B49C,
    this.hat = 0xFF4A6FA5,
    this.hatShade = 0xFF2F4A78,
    this.metal = 0xFFD8A83A,
    this.metalShade = 0xFF9A6A1E,
    this.hatAccentColor,
    this.hatAccentShadeColor,
    this.hatTrimColor,
    this.hairRoots,
    this.lip,
    this.jewelColor,
    this.jewel2Color,
    this.jewel3Color,
    this.gear = const {},
  });
  final int skin, skinShade, hair, hairShade, hairLight, eye;
  final int top, topShade, accent, accentShade, under;
  final int bottom, bottomShade, shoe, shoeShade, sole;
  final int blush, line, sock, sockShade;

  /// Outerwear (jackets, coats) and its stripes, piping and ribs.
  final int outer, outerShade, trim, trimShade;

  /// Headwear, and jewellery (chains, buckles).
  final int hat, hatShade, metal, metalShade;

  /// A hat's own second and third colours (its ribbon, badge, peak; a
  /// third panel), if they are set apart from the clothes'.
  final int? hatAccentColor, hatAccentShadeColor, hatTrimColor;

  /// The hair's natural colour, where it differs from [hair] (a dyed
  /// top over clipped sides): what a fade and stubble are painted in.
  final int? hairRoots;

  /// What lips are made up in when the face gives no colour of its own,
  /// for skin no rose suits (teal, grey, gold); null: a rose from
  /// [blush].
  final int? lip;

  /// Hair jewellery's colours, if they are set apart: see [jewel].
  final int? jewelColor, jewel2Color, jewel3Color;

  /// What hair jewellery is made of: gold; beads also come in the
  /// accent and in white.
  int get jewel => jewelColor ?? 0xFFE8B83C;
  int get jewel2 => jewel2Color ?? accent;
  int get jewel3 => jewel3Color ?? 0xFFF4EEE0;

  /// A hat's second colour: its own, or the clothes' accent.
  int get hatAccent => hatAccentColor ?? accent;
  int get hatAccentShade =>
      hatAccentShadeColor ?? (hatAccentColor == null ? accentShade : accent);

  /// The colours of the small accessories (glasses, earrings...), by
  /// their own channels (`ColorChannel.gear`); a part paints its own
  /// default for one that is not set.
  final Map<String, int> gear;

  /// The accessory colour [channel], or [orElse] if it is not set.
  int gearColor(String channel, int orElse) => gear[channel] ?? orElse;

  /// A hat's third colour: its own, or the outerwear's trim.
  int get hatTrim => hatTrimColor ?? trim;

  /// These colours with the eyes in [eye] (all else the same).
  FacetPalette withEye(int eye) => FacetPalette(
    skin: skin,
    skinShade: skinShade,
    hair: hair,
    hairShade: hairShade,
    hairLight: hairLight,
    eye: eye,
    top: top,
    topShade: topShade,
    accent: accent,
    accentShade: accentShade,
    under: under,
    bottom: bottom,
    bottomShade: bottomShade,
    shoe: shoe,
    shoeShade: shoeShade,
    sole: sole,
    blush: blush,
    line: line,
    sock: sock,
    sockShade: sockShade,
    outer: outer,
    outerShade: outerShade,
    trim: trim,
    trimShade: trimShade,
    hat: hat,
    hatShade: hatShade,
    metal: metal,
    metalShade: metalShade,
    hatAccentColor: hatAccentColor,
    hatAccentShadeColor: hatAccentShadeColor,
    hatTrimColor: hatTrimColor,
    hairRoots: hairRoots,
    lip: lip,
    jewelColor: jewelColor,
    jewel2Color: jewel2Color,
    jewel3Color: jewel3Color,
    gear: gear,
  );
}

/// The head: sizes are in head heights.
class FacetHead {
  const FacetHead({
    required this.height,
    this.width = 1,
    this.jaw = 1,
    this.chin = 1,
    this.eyes = EyeStyle.tall,
    this.eyeY = 0.4,
    this.eyeGap = 0.2,
    this.eyeW = 0.2,
    this.eyeH = 0.22,
    this.browTilt = 0,
    this.browThick = 1,
    this.mouthY = 0.17,
    this.freckles = false,
    this.lashes = true,
    this.lashStyle,
    this.lashColor,
    this.ears = false,
    this.earSize = 1,
    this.sidePaint = false,
    this.nose = 1,
    this.noseW = 1,
    this.eyePart,
    this.pupil,
    this.underEye = 'none',
    this.highlight,
    this.noseStyle,
    this.browStyle,
    this.mouthStyle,
    this.mouthJewel,
    this.noseJewel,
    this.browJewel,
    this.lips,
    this.lipColor,
    this.blushStyle,
    this.beard,
    this.beardColor,
    this.age = 0,
    this.browColor,
    this.marks = const [],
    this.markColor,
    this.eyeTilt = 0,
    this.browY = 0,
    this.browGap = 0,
    this.browSize = 1,
    this.mouthSize = 1,
    this.eyeLayout = EyeLayout.two,
    this.monoBrow = MonoBrow.centred,
    this.thirdEyes,
    this.thirdEyePart,
    this.thirdEyeColor,
    this.thirdPupil,
    double? noseY,
  }) : noseY = noseY ?? eyeY - eyeH * 0.72;

  /// How many eyes, and the brows over a single one.
  final EyeLayout eyeLayout;
  final MonoBrow monoBrow;

  /// The third eye's shape ([EyeLayout.three]): its family and its own
  /// painted style (null family: the same as the pair's), its colour
  /// (null: the pair's) and its pupil (null: its style's own).
  final EyeStyle? thirdEyes;
  final String? thirdEyePart;
  final int? thirdEyeColor;
  final String? thirdPupil;

  /// This head with the eye shape and pupil changed (all else the same;
  /// the eyes' size and the brows' weight too, if given).
  FacetHead withEyes({
    required EyeStyle eyes,
    required String? eyePart,
    required String? pupil,
    double? eyeW,
    double? eyeH,
    double? browThick,
  }) => FacetHead(
    height: height,
    width: width,
    jaw: jaw,
    chin: chin,
    eyes: eyes,
    eyeY: eyeY,
    eyeGap: eyeGap,
    eyeW: eyeW ?? this.eyeW,
    eyeH: eyeH ?? this.eyeH,
    browTilt: browTilt,
    browThick: browThick ?? this.browThick,
    mouthY: mouthY,
    freckles: freckles,
    lashes: lashes,
    lashStyle: lashStyle,
    lashColor: lashColor,
    ears: ears,
    earSize: earSize,
    sidePaint: sidePaint,
    nose: nose,
    noseW: noseW,
    eyePart: eyePart,
    pupil: pupil,
    underEye: underEye,
    highlight: highlight,
    noseStyle: noseStyle,
    browStyle: browStyle,
    mouthStyle: mouthStyle,
    mouthJewel: mouthJewel,
    noseJewel: noseJewel,
    browJewel: browJewel,
    lips: lips,
    lipColor: lipColor,
    blushStyle: blushStyle,
    beard: beard,
    beardColor: beardColor,
    age: age,
    browColor: browColor,
    marks: marks,
    markColor: markColor,
    eyeTilt: eyeTilt,
    browY: browY,
    browGap: browGap,
    browSize: browSize,
    mouthSize: mouthSize,
    eyeLayout: eyeLayout,
    monoBrow: monoBrow,
    thirdEyes: thirdEyes,
    thirdEyePart: thirdEyePart,
    thirdEyeColor: thirdEyeColor,
    thirdPupil: thirdPupil,
    noseY: noseY,
  );

  /// Chin to crown in metres.
  final double height;

  /// Multipliers on the base head: overall width, jaw width, chin width.
  final double width, jaw, chin;
  final EyeStyle eyes;
  final double eyeY, eyeGap, eyeW, eyeH, browTilt, browThick, mouthY;
  final bool freckles, lashes, ears;

  /// The lashes' style (an id of `lashStyles`; null: the eye shape's own,
  /// drawn if [lashes]) and colour (null: the line colour).
  final String? lashStyle;
  final int? lashColor;

  /// Whether the eye shape draws its own lashes (no style chosen).
  bool get ownLashes => lashes && lashStyle == null;

  /// The lashes' colour: the picked one, or [line] (the face's lines).
  int lashOr(int line) => lashColor ?? line;

  /// Placement of the painted parts (see `FaceDesign`): the eyes turned,
  /// the brows lifted, moved apart and scaled, the mouth scaled.
  final double eyeTilt, browY, browGap, browSize, mouthSize;

  /// The sides and back of the head take a painted picture of their own
  /// (hairline round the ear, sideburns, nape) instead of plain colour.
  final bool sidePaint;

  /// The nose: how far it stands out and how wide it is (1: the base
  /// head's), and the height of its tip (under the eyes if not given).
  final double nose, noseW, noseY, earSize;

  /// The eye style worn in place of [eyes]' own painting (an `EyePart`
  /// id with a painter of its own; [eyes] is then the family it belongs
  /// to, which the brows, nose and mouth go by).
  final String? eyePart;

  /// The pupil's shape in place of the eye style's own (an id of
  /// `pupilStyles`: a dot, a cat's slit, a star; null: the style's).
  final String? pupil;

  /// What is drawn under the eyes (an under-eye style's id; see
  /// `face_parts.dart`), and how the eyes' highlights are drawn (a
  /// highlight style's id; null: the eye style's own).
  final String underEye;
  final String? highlight;

  /// How the nose and the brows are drawn (ids of `noseStyles` and
  /// `browStyles`; null: as the eye family draws them).
  final String? noseStyle, browStyle;

  /// The mouth's own shape and how the lips are made up (ids of
  /// `mouthStyles` and `lipStyles`; null: plain), and the lips' colour
  /// (null: a rose mixed from the blush).
  final String? mouthStyle, lips;

  /// What the piercings of the mouth, nose and brow styles that have
  /// one are made of (null: surgical steel).
  final Jewel? mouthJewel, noseJewel, browJewel;
  final int? lipColor;

  /// How the cheeks blush at rest (an id of `blushStyles`; null: the
  /// soft ovals), the brows' colour (null: from the hair), and the
  /// extras on the face (ids of `faceMarks`: freckles, moles, face
  /// paint, eye make-up) with the colour of the painted ones (null: the
  /// accent).
  final String? blushStyle;

  /// Hair on the face (an id of `beardStyles`; null: none), painted in
  /// the hair's own colour.
  final String? beard;

  /// The beard's own colour (null: the hair's): grey in dark hair, or
  /// dyed.
  final int? beardColor;

  /// How old the face is painted (an index into `faceAges`; 0: no age):
  /// see `face_age.dart`.
  final int age;
  final int? browColor, markColor;
  final List<String> marks;
}

/// A character of the base set: one body plan, measured by hand.
/// The look a character's pictures are painted in. The model, the
/// skeleton, the moves and everything worn are the same in each.
enum FacetStyle {
  /// The base set's own: flat colours, drawn lines and dither.
  classic,

  /// Painted textures: a softly painted face, light, shade and folds
  /// painted into skin, hair and clothes (`painted/`).
  painted;

  /// The style saved as [name] (its [Enum.name]), or [classic].
  static FacetStyle named(Object? name) {
    for (final s in values) {
      if (s.name == name) return s;
    }
    return classic;
  }
}

class FacetSpec {
  const FacetSpec({
    required this.name,
    required this.height,
    required this.head,
    required this.palette,
    required this.hair,
    required this.top,
    required this.legs,
    required this.shoes,
    required this.neckY,
    required this.neckR,
    required this.shoulderY,
    required this.shoulderX,
    required this.chestY,
    required this.spineY,
    required this.hipsY,
    required this.legTopY,
    required this.legX,
    required this.kneeY,
    required this.ankleY,
    required this.upperArm,
    required this.foreArm,
    required this.handLen,
    required this.handW,
    required this.torso,
    required this.arm,
    required this.leg,
    required this.footLen,
    required this.footW,
    required this.soleH,
    required this.shoeH,
    this.headZ = 0.01,
    this.stance = 0,
    this.bareShin = false,
    this.snugShin = false,
    this.hairPart,
    this.topPart,
    this.legPart,
    this.shoePart,
    this.print,
    this.backPrint,
    this.allOver,
    this.treatment,
    this.sleevePrint,
    this.backName,
    this.number,
    this.outerPart,
    this.hoodPart,
    this.underTop,
    this.outer = const [],
    this.topHemY,
    this.topRings = const [],
    this.accessories = const {},
    this.sockPart,
    this.finishes = const {},
    this.clear = const {},
    this.clearLayer,
    this.necklaces = const [],
    this.art = const {},
    this.scopes = const {},
    this.style = FacetStyle.classic,
  });

  /// Which look its pictures are painted in ([FacetStyle]).
  final FacetStyle style;

  final String name;

  /// Top of the skull above the ground (hair and hats go higher).
  final double height;
  final FacetHead head;
  final FacetPalette palette;

  /// Each clothes slot's own palette (`ColorScope`), where it differs
  /// from [palette]: a colour changed on one slot's page is kept for that
  /// slot alone. Missing: [palette].
  final Map<String, FacetPalette> scopes;

  /// This spec as the painters of [scope] see it: its palette.
  FacetSpec inScope(String scope) {
    final pal = scopes[scope];
    if (pal == null) return this;
    return withLook(palette: pal);
  }

  /// This spec with the rings its elbows, knees and ankles need to stay
  /// round ([jointRings], [legRings]): itself where it has them, as every design's has.
  FacetSpec jointed() {
    final arms = jointRings(arm);
    final legs = legRings(leg, kneeY: kneeY, ankleY: ankleY, shoeH: shoeH);
    if (arms.length == arm.length && legs.length == leg.length) return this;
    return withLook(arm: arms, leg: legs);
  }

  /// This spec with its head, palette or limbs' rings changed (all else
  /// the same).
  FacetSpec withLook({
    FacetHead? head,
    FacetPalette? palette,
    ({TopStyle style, String? part})? wearing,
    FacetStyle? style,
    List<LimbRing>? arm,
    List<LimbRing>? leg,
  }) {
    return FacetSpec(
      name: name,
      height: height,
      head: head ?? this.head,
      palette: palette ?? this.palette,
      hair: hair,
      top: wearing?.style ?? top,
      legs: legs,
      shoes: shoes,
      neckY: neckY,
      neckR: neckR,
      shoulderY: shoulderY,
      shoulderX: shoulderX,
      chestY: chestY,
      spineY: spineY,
      hipsY: hipsY,
      legTopY: legTopY,
      legX: legX,
      kneeY: kneeY,
      ankleY: ankleY,
      upperArm: upperArm,
      foreArm: foreArm,
      handLen: handLen,
      handW: handW,
      torso: torso,
      arm: arm ?? this.arm,
      leg: leg ?? this.leg,
      footLen: footLen,
      footW: footW,
      soleH: soleH,
      shoeH: shoeH,
      headZ: headZ,
      stance: stance,
      bareShin: bareShin,
      snugShin: snugShin,
      hairPart: hairPart,
      topPart: wearing == null ? topPart : wearing.part,
      legPart: legPart,
      shoePart: shoePart,
      print: print,
      backPrint: backPrint,
      allOver: allOver,
      treatment: treatment,
      sleevePrint: sleevePrint,
      backName: backName,
      number: number,
      outerPart: outerPart,
      hoodPart: wearing == null ? hoodPart : null,
      underTop: wearing == null ? underTop : null,
      topHemY: topHemY,
      topRings: topRings,
      outer: outer,
      accessories: accessories,
      sockPart: sockPart,
      finishes: finishes,
      clear: clear,
      clearLayer: clearLayer,
      necklaces: necklaces,
      art: art,
      scopes: scopes,
      style: style ?? this.style,
    );
  }

  final HairStyle hair;
  final TopStyle top;
  final LegStyle legs;
  final ShoeStyle shoes;

  /// Registered parts (see [FacetParts]) worn in place of the built-in
  /// styles above, by id: a hair, a top, legs, shoes. Null: the style's
  /// own part.
  final String? hairPart, topPart, legPart, shoePart;

  /// The picture printed on the chest of tops that take one (a
  /// `ChestPrint` id), if any.
  final String? print;

  /// The picture printed on the back (a `PrintArt` id), if any.
  final String? backPrint;

  /// The print repeated all over the top (a tile's id), if any.
  final String? allOver;

  /// What has been done to the top's cloth (a `Treatment`), if anything.
  final String? treatment;

  /// The print down the outside of the long sleeves, if any.
  final String? sleevePrint;

  /// The owner's own paintings by where they go ('chest', 'back'): worn
  /// while [print] (or [backPrint]) is `ownPrint`.
  final Map<String, PaintedArt> art;

  /// The name and number on a jersey's back (`jerseyBack`): its own
  /// name, and the number its chest print ends in, if not given.
  final String? backName, number;

  /// A jacket worn open over the top (a `TopPart` id) and its shell's
  /// rings, hem to collar (the arms are then the jacket's sleeves).
  final String? outerPart;
  final List<TorsoRing> outer;

  /// The top worn under a jacket (open or zipped; not a see-through one)
  /// whose hood lies over the jacket's collar (a `TopPart` id with a
  /// `TopPart.hood`); null: none.
  final String? hoodPart;

  /// The top worn under armour that goes over it (`TopPart.overTop`, a
  /// breastplate over a shirt; a `TopPart` id): the armour is the top
  /// ([topPart]), and this one shows wherever the armour leaves it open:
  /// its sleeves, and its own picture where the armour paints none (in
  /// the top's colours, `ColorScope.underTop`). Null: none.
  final String? underTop;

  /// Where the top's own hem is when an open jacket is worn over it (the
  /// top's rings under the shell are moved to the shell's heights, so the
  /// hem can't be found from [torso] there); null: find it in [torso].
  final double? topHemY;

  /// The top's own rings, bottom to top, as cut, when an open jacket is
  /// worn over it ([torso] has them moved to the shell's heights there,
  /// and its collar may be tucked under the jacket's); empty otherwise.
  /// A top's painter that places things by its own rings reads these.
  final List<TorsoRing> topRings;

  /// What is worn in the accessory slots: `AccessoryPart` ids by the
  /// slot's name ('head', 'neck' ...).
  final Map<String, String> accessories;

  /// Socks worn as a part of their own (a `SockPart` id that builds
  /// some), over whatever the legs show there.
  final String? sockPart;

  /// How the cloth of each slot is finished, where it is not just
  /// painted: 'photo' or 'redraw' by the slot's name ('top', 'outer',
  /// 'bottom', 'shoes', 'head', 'neck'). See `wardrobe/fabric.dart`.
  final Map<String, String> finishes;

  /// What is see-through, by the accessory slot's name: the lenses of
  /// glasses ('face'), or the whole of what is worn at 'ears', 'neck',
  /// 'wrists' or 'hands'; each a `ClearTint` id (clear plastic, glass).
  final Map<String, String> clear;

  /// A see-through jacket over the top and arms (null: none). Its tint
  /// is [clear]'s 'outer' (clear plastic if not given).
  final ClearLayer? clearLayer;

  /// Its own necklaces (worn by the part `neck_necklaces`), layered in
  /// this order.
  final List<Necklace> necklaces;

  // Joints (metres above the ground / from the centre line).
  final double neckY, neckR, shoulderY, shoulderX, chestY, spineY, hipsY;
  final double legTopY, legX, kneeY, ankleY;
  final double upperArm, foreArm, handLen, handW;
  final double headZ;

  /// How far the ankles stand out from under the hips.
  final double stance;

  /// Whether the legs are the body's own at the shin (bare, or in tights),
  /// not a trouser leg: they always go down inside a shoe's shaft, which
  /// is built round them however thick they are.
  final bool bareShin;

  /// Whether what the legs wear at the calf is as close as the leg itself
  /// (bare, or leggings), by the body's own bare leg: a sock goes over it.
  final bool snugShin;

  /// Bottom to top.
  final List<TorsoRing> torso;

  /// Shoulder to wrist, hip to ankle.
  final List<LimbRing> arm, leg;
  final double footLen, footW, soleH, shoeH;

  /// Where the chin is.
  double get chinY => height - head.height;
  double get footX => legX + stance;
}
