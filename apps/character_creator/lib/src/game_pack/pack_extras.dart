// What a game pack carries beside each design (game_pack.dart): effects
// (flipbook sheet + description), a character's portraits, its props, and
// the weapons it carries, each a file of its own.
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart' show RealisticDesign;
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode, Key;

import 'package:item_kit/item_kit.dart' show ItemModel;

import '../effects_page.dart' show effectItems;
import '../icons.dart';
import '../items/item_controller.dart' show itemFromBytes;
import '../items/item_render.dart' show buildItemJob;
import '../library.dart' show characterFromBytes;
import '../monsters/monster_controller.dart' show monsterFromBytes;
import '../monsters/monster_pictures.dart' show monsterPictures;
import '../portraits.dart';
import '../realistic/realistic_home.dart'
    show isRealisticBytes, realisticFromBytes;
import '../realistic/realistic_jobs.dart' show realisticPropsJob;
import '../render.dart' show buildModelJob, facetPropsJob, gearGlbJob;
import '../graphics_safety.dart';
import '../weapons/weapon_controller.dart' show weaponBytes, weaponFromBytes;
import '../weapons/weapon_render.dart' show buildWeaponJob;

/// One file written beside a character's (or room's) .glb: [suffix]
/// replaces `.glb` in its name; [role] says what it is: `prop` (a held
/// prop its clips show), `weapon` (a weapon or shield it carries, in
/// [slot]), `skid` (a room's skid marks of set [slot]), `time` (a
/// room at another time of day) or `car` (a car standing in a room as
/// scenery, [slot] its object's id).
typedef PackCompanion = ({
  String suffix,
  String role,
  String? slot,
  Uint8List bytes,
});

/// The held props the character's game clips show (held_props.dart: the
/// same files "Export 3D model with props" writes) and the weapons and
/// shield it carries, each as its own .glb (the weapon creator's file).
List<PackCompanion> characterCompanions(Uint8List design, int look) {
  final d = characterFromBytes(design);
  return [
    for (final (suffix, bytes) in facetPropsJob((d.toJson(), false)))
      (suffix: suffix, role: 'prop', slot: null, bytes: bytes),
    ..._carried(look, d.rightHand, d.leftArm, d.leftHand),
  ];
}

/// What a non-anime character carries and the props its clips show, each as
/// its own .glb, as its own Save page writes them.
List<PackCompanion> realisticCompanions(RealisticDesign d, int look) => [
  for (final (suffix, bytes) in realisticPropsJob((d.toJson(), false)))
    (suffix: suffix, role: 'prop', slot: null, bytes: bytes),
  ..._carried(look, d.rightHand, d.leftArm, d.leftHand),
];

List<PackCompanion> _carried(
  int look,
  WeaponDesign? rightHand,
  WeaponDesign? leftArm,
  WeaponDesign? leftHand,
) => [
  for (final (slot, w) in [
    ('rightHand', rightHand),
    ('leftArm', leftArm),
    ('leftHand', leftHand),
  ])
    if (w != null)
      if (gearGlbJob((w.toJson(), look)) case final bytes?)
        (
          suffix: ' - carried $slot.glb',
          role: 'weapon',
          slot: slot,
          bytes: bytes,
        ),
];

/// An effect's files: its flipbook sheet and its description (the same
/// as the Effects page writes, as authored: EXPORTS.md, "Effects"), and
/// the rigs that use it ([rigs]: file name, `<rig>.racingrig.json`,
/// `<rig>.firerig.json` or the catching looks' `catch_looks.json`, to
/// its bytes and the effects it draws).
/// [editable]: an emote's Pixel Forge sprite and palette, by what the
/// pack's list calls them.
typedef PackEffect = ({
  Uint8List png,
  Uint8List json,
  Map<String, ({String file, Uint8List bytes})> editable,
  Map<String, ({Uint8List bytes, List<String> effects})> rigs,
});

/// [fx]'s files: its sheet, its description and, for one that partly
/// glows, its glow picture (EXPORTS.md, Effects: Light).
PackEffect _effectFiles(
  VfxEffect fx,
  Map<String, ({Uint8List bytes, List<String> effects})> rigs,
) {
  final pictures = effectPictures(fx);
  final glow = glowImageName(fx);
  return (
    png: pictures['${fx.name}.png']!,
    json: utf8.encode(const JsonEncoder.withIndent('  ').convert(sidecar(fx))),
    editable: {
      if (pictures[glow] case final bytes?) 'glow': (file: glow, bytes: bytes),
    },
    rigs: rigs,
  );
}

/// The files of the library effect or emote [name] (an
/// [effectItems] name), run in the background.
PackEffect packEffectJob(String name) {
  const enc = JsonEncoder.withIndent('  ');
  // (A colour version of a shooting or wasteland effect:
  // `<name>_<tint>`; a hit in one of its sizes: `<name>_<size>`.)
  for (final fx in [
    ...shootingVariants(),
    ...wastelandVariants(),
    for (final (fx, _) in moreVariants()) fx,
    ...sizedHits,
  ]) {
    if (fx.name != name) continue;
    return _effectFiles(fx, const {});
  }
  final item = effectItems().firstWhere((i) => i.name == name);
  if (item.fx case final fx?) {
    return _effectFiles(fx, {
      for (final r in racingRigsOf(fx.name))
        '${r.name}.racingrig.json': (
          bytes: utf8.encode(enc.convert(r.toJson())),
          effects: racingRigEffects(r).toList(),
        ),
      for (final r in fireRigsOf(fx.name))
        '${r.name}.firerig.json': (
          bytes: utf8.encode(enc.convert(r.toJson())),
          effects: {for (final c in r.cards) c.effect}.toList(),
        ),
      // (The catching looks that use it: one file for them all.)
      if (catchLookEffects().contains(fx.name))
        catchLooksFile: (
          bytes: utf8.encode(enc.convert(catchLooksJson())),
          effects: catchLookEffects(),
        ),
      // (The attack looks that use it: one file for them all, too.)
      if (attackLookEffects(attackLooks).contains(fx.name))
        attackLooksFile: (
          bytes: utf8.encode(enc.convert(attackLooksJson(attackLooks))),
          effects: attackLookEffects(attackLooks),
        ),
    });
  }
  final files = emoteFiles(name.substring(6));
  final sprite = '$name.pixelforge.json';
  return (
    png: files['$name.png']!,
    json: files['$name.vfx.json']!,
    editable: {
      'pixelforge': (file: sprite, bytes: files[sprite]!),
      'palette': (file: emotePaletteFile, bytes: files[emotePaletteFile]!),
    },
    rigs: const {},
  );
}

Future<PackEffect> packEffectInBackground(String name) =>
    runInBackground(packEffectJob, name);

/// Every effect and emote of the library, by name, with its group, then
/// the shooting and wasteland effects' colour versions (`<name>_<tint>`: a pack holds
/// every colour, the game picks), and the hits' sizes (`<name>_small`,
/// `_medium`, `_large`).
List<(String name, String group)> allPackEffects() => [
  // (The paint and mud splatters and tyre tracks are folders of their own.)
  for (final i in effectItems())
    if (i.splat == null && i.tread == null) (i.name, i.group),
  for (final fx in shootingVariants()) (fx.name, 'Shooting'),
  for (final fx in wastelandVariants()) (fx.name, 'Wasteland'),
  for (final (fx, group) in moreVariants()) (fx.name, group),
  for (final i in effectItems())
    if (i.sized)
      for (final s in HitSize.values) ('${i.name}_${s.name}', i.group),
];

/// A character's portrait for each basic emotion ([portraitEmotions]) as
/// PNGs by emotion id, drawn on this thread (the graphics need it).
Future<Map<String, Uint8List>> packPortraitsOf(
  Uint8List design,
  FacetLook look,
) async {
  final d = characterFromBytes(design);
  final model = await runInBackground(buildModelJob, (d.toJson(), look.index));
  final rig = await PortraitRig.build(
    d,
    look,
    model: model,
    render: GraphicsSafety.stage(look),
  );
  try {
    return {for (final e in portraitEmotions) e.id: await rig.portrait(e)};
  } finally {
    rig.dispose();
  }
}

/// The suffix that replaces `.glb` in an inventory icon's name: beside
/// its thing, as an equip set's items have theirs (worn_icons.dart).
const packIconSuffix = ' icon.png';

/// The inventory icon (icons.dart: the picture the Weapon and Item
/// Creators' "Make inventory icon" saves) of the weapon or item [design]
/// in [look], as a PNG; null for a kind that has none. Drawn on this
/// thread (the graphics need it), its model built off it.
Future<Uint8List?> packIconOf(
  String kind,
  Uint8List design,
  FacetLook look,
) async {
  final render = GraphicsSafety.stage(look);
  switch (kind) {
    case 'weapon':
      final WeaponModel m = await runInBackground(
        buildWeaponJob,
        weaponFromBytes(design).toJson(),
      );
      return weaponIconPng(m, render);
    case 'item':
      final ItemModel m = await runInBackground(buildItemJob, (
        itemFromBytes(design).toJson(),
        look.index,
      ));
      return itemIconPng(m, render);
  }
  return null;
}

/// The weapons and shield the character [design] carries, by slot
/// (`rightHand`, `leftArm`, `leftHand`), each as the Weapon Creator
/// saves it (for its icon: [packIconOf]).
Map<String, Uint8List> carriedWeaponDesigns(Uint8List design) {
  final WeaponDesign? right, arm, left;
  if (isRealisticBytes(design)) {
    final d = realisticFromBytes(design);
    (right, arm, left) = (d.rightHand, d.leftArm, d.leftHand);
  } else {
    final d = characterFromBytes(design);
    (right, arm, left) = (d.rightHand, d.leftArm, d.leftHand);
  }
  return {
    for (final (slot, w) in [
      ('rightHand', right),
      ('leftArm', arm),
      ('leftHand', left),
    ])
      if (w != null) slot: Uint8List.fromList(weaponBytes(w)),
  };
}

/// A monster's pictures and icons (the files its creator's export writes
/// beside its .glb) by what replaces `.glb` in their names.
Future<Map<String, Uint8List>> packMonsterPicturesOf(Uint8List design) async {
  final d = monsterFromBytes(design);
  return d == null ? const {} : monsterPictures(d);
}
