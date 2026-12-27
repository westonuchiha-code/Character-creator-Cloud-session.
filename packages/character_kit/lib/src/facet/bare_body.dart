// The bare body a game dresses (EXPORTS.md, Bare body): the character in
// its underclothes and bare feet, with its face and hair, its skin cut
// into named zones (each its own mesh), so a game hides the zones a
// garment covers and shows them again when it comes off.
import 'package:engine3d/engine3d.dart' show Vector3;

import 'body.dart';
import 'design.dart';
import 'layer.dart' show buildTopExtras;
import 'mesh.dart';
import 'parts.dart';
import 'spec.dart';
import 'wardrobe/underclothes.dart';

/// What a bare body wears: a bra, nothing (braless) or a vest on top,
/// with underwear (briefs) or boxer shorts. Every set goes on every
/// body: the maker chooses per character.
enum Underclothes {
  braAndUnderwear('under_bra', 'under_briefs', 'Bra and underwear'),
  braAndBoxers('under_bra', 'under_boxers', 'Bra and boxer shorts'),
  underwear('under_bare_chest', 'under_briefs', 'Braless, underwear'),
  boxerShorts('under_bare_chest', 'under_boxers', 'Braless, boxer shorts'),
  vestAndUnderwear('under_vest', 'under_briefs', 'Vest and underwear'),
  vestAndShorts('under_vest', 'under_boxers', 'Vest and boxer shorts');

  const Underclothes(this.top, this.bottom, this.label);

  /// The top and bottom parts (ids).
  final String top, bottom;
  final String label;

  /// The set [d] wears, if it wears one of them (its top and bottom).
  static Underclothes? worn(CharacterDesign d) {
    for (final u in values) {
      if (d.top == u.top && d.bottom == u.bottom) return u;
    }
    return null;
  }
}

/// The id of the bare feet.
const barefootId = 'shoe_barefoot';

/// What a zone's mesh node is called in an export: `body_<zone>`.
const bareZonePrefix = 'body_';

/// The zones of the trunk, top to bottom: the neck (with the tops of
/// the shoulders), the chest (down to under it), the belly (down to the
/// hips) and the hips (the seat).
const bareTrunkZones = ['neck', 'chest', 'belly', 'hips'];

/// The zones of each arm and leg, from the top: the upper arm (its upper
/// and lower half), the fore arm, the hand; the thigh, the shin (its
/// upper and lower half), the foot. A side's zones end in `L` (the
/// character's left) or `R`.
const bareLimbZones = [
  'upperArmTop',
  'upperArmBottom',
  'foreArm',
  'hand',
  'thigh',
  'shinTop',
  'shinBottom',
  'foot',
];

/// Every zone of a bare body, in the order an export writes them.
final List<String> bareZoneNames = [
  ...bareTrunkZones,
  for (final side in const ['L', 'R'])
    for (final z in bareLimbZones) '$z$side',
];

/// [d] as its bare body: in [under] (in the design's colours for those
/// parts if it already wears them, in their first colourway if not),
/// barefoot, with nothing worn over them (no jacket, socks, prints,
/// accessories, necklaces or carried things); the body, the sliders, the
/// face, the hair (and what is worn in it) and the skin as they are.
CharacterDesign bareBodyDesign(CharacterDesign d, Underclothes under) {
  final j = d.toJson();
  for (final k in const [
    'print',
    'backPrint',
    'allOver',
    'treatment',
    'sleevePrint',
    'backName',
    'number',
    'outer',
    'outerOpen',
    'necklaces',
    'weapons',
  ]) {
    j.remove(k);
  }
  final keepTop = d.top == under.top, keepBottom = d.bottom == under.bottom;
  j['top'] = under.top;
  j['bottom'] = under.bottom;
  j['shoes'] = barefootId;
  j['socks'] = 'plain';
  j['accessories'] = {
    if (d.accessories[PartSlot.locks] case final String l)
      PartSlot.locks.name: l,
  };
  // (What the design keeps for the parts it took off goes too.)
  j['finishes'] = {
    for (final e in d.finishes.entries)
      if (!const {
        'top',
        'outer',
        'bottom',
        'shoes',
        'head',
        'neck',
      }.contains(e.key))
        e.key: e.value.name,
  };
  j['clear'] = <String, String>{};
  Map<String, int> scoped(String scope, String part) => {
    for (final e
        in (FacetParts.find(
                  scope == ColorScope.top ? PartSlot.top : PartSlot.bottom,
                  part,
                )?.colorways.firstOrNull?.colors ??
                const <String, int>{})
            .entries)
      ColorScope.key(scope, e.key): e.value,
  };
  j['colors'] = {
    for (final e in d.colors.entries)
      if (switch (ColorScope.split(e.key)?.$1) {
        null => true,
        ColorScope.top => keepTop,
        ColorScope.bottom => keepBottom,
        _ => false,
      })
        e.key: e.value,
    if (!keepTop) ...scoped(ColorScope.top, under.top),
    if (!keepBottom) ...scoped(ColorScope.bottom, under.bottom),
  };
  return CharacterDesign.fromJson(j);
}

/// The trunk zone at height [y] of [spec] ('neck', 'chest', 'belly' or
/// 'hips').
String bareTrunkZoneAt(FacetSpec spec, double y) {
  final u = spec.neckY - spec.hipsY;
  final neckCut = spec.shoulderY - underShoulderDrop * u;
  final chestCut = underLandmarkY(spec, underChestLine);
  final bellyCut = spec.hipsY - 0.04 * u;
  return y > neckCut
      ? 'neck'
      : y > chestCut
      ? 'chest'
      : y > bellyCut
      ? 'belly'
      : 'hips';
}

/// The arm zone at height [y] of [spec] (without its side).
String bareArmZoneAt(FacetSpec spec, double y) {
  final len = spec.shoulderY - y;
  final t = len <= spec.upperArm
      ? len / spec.upperArm
      : 1 + (len - spec.upperArm) / spec.foreArm;
  return t < 0.5
      ? 'upperArmTop'
      : t < 1
      ? 'upperArmBottom'
      : 'foreArm';
}

/// The leg zone at height [y] of [spec] (without its side; the foot is
/// the shoe's).
String bareLegZoneAt(FacetSpec spec, double y) {
  final t = y >= spec.kneeY
      ? (spec.legTopY - y) / (spec.legTopY - spec.kneeY)
      : 1 + (spec.kneeY - y) / (spec.kneeY - spec.ankleY);
  return t < 1
      ? 'thigh'
      : t < 1.5
      ? 'shinTop'
      : 'shinBottom';
}

/// The skin and underclothes of [spec] (the model's 'body' part, as
/// `FacetModel.build` makes it, with open hands, and its 'hem': the ends
/// of the legs where they lie on the feet) cut into the zones
/// ([bareZoneNames]), each its own mesh: together they are exactly the
/// triangles of 'body' and 'hem', each in one zone. The cuts fall on the rings of
/// the underclothes and bare feet (`wardrobe/underclothes.dart`), so on a
/// bare body ([bareBodyDesign]) no triangle crosses a zone's edge. A zone
/// with nothing in it is left out.
Map<String, FacetMesh> bareBodyZones(FacetSpec bare) {
  // (With the limb rings the whole body is built with.)
  final spec = bare.jointed();
  final page = Tex.page.toDouble();
  FacetBuilder fresh() => FacetBuilder(page);
  final torso = fresh();
  buildTorso(torso, spec, fresh(), fresh());
  buildTopExtras(torso, fresh(), spec);
  final out = <String, FacetBuilder>{};
  void add(String zone, FacetBuilder b) =>
      out.putIfAbsent(zone, fresh).addAll(b);

  String trunk(double y) => bareTrunkZoneAt(spec, y);
  String arm(double y) => bareArmZoneAt(spec, y);
  String leg(double y) => bareLegZoneAt(spec, y);

  double middle(List<Vector3> c) => c.fold(0.0, (y, p) => y + p.y) / c.length;
  void split(FacetBuilder b, String Function(double y) zone, String side) {
    final names = <String>{};
    b.eachPoly((c) => names.add(zone(middle(c))));
    for (final n in names) {
      add('$n$side', b.where((c) => zone(middle(c)) == n));
    }
  }

  split(torso, trunk, '');
  for (final (side, n) in const [(1.0, 'L'), (-1.0, 'R')]) {
    final a = fresh(), l = fresh(), h = fresh(), f = fresh(), hem = fresh();
    buildArm(a, spec, side);
    buildLeg(l, spec, side, hem: hem);
    buildHand(h, spec, side);
    buildShoe(f, spec, side);
    // (Socks of their own are tubes round the shin and ankle.)
    FacetParts.sockOf(spec)?.build?.call(l, spec, side);
    split(a, arm, n);
    split(l, leg, n);
    split(hem, leg, n);
    add('hand$n', h);
    add('foot$n', f);
  }
  return {
    for (final z in bareZoneNames)
      if (out[z] case final b? when b.triangleCount > 0) z: b.build(),
  };
}
