// The game pack (Start menu, "Game pack"): characters, weapons, rides,
// rooms, items, vehicles and cars picked from the Asset Locker, each
// written as the game file its creator's Export menu writes (the same
// .glb and sidecars, in the look set now), all in one folder with one
// list file, `pack.json`, describing everything in it (EXPORTS.md, "Game
// pack").
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart' show racingFitProfileJson, racingProfile;
import 'package:character_kit/facet.dart';
import 'package:game_ui_kit/game_ui_kit.dart' show uiKitFiles, uiKitListFile;
import 'package:item_kit/item_kit.dart' show exportItemGlb, itemSidecar;
import 'package:lighting_kit/lighting_kit.dart'
    show lightingSetBytes, lightingSetFile, shadowBlotsFile, shadowBlotsPng;
import 'package:monster_kit/monster_kit.dart' show monsterPictureList;
import 'package:room_kit/room_kit.dart'
    show RoomBuilding, roomSkidCompanions, roomTimeOfDayFiles;
import 'package:vehicle_kit/vehicle_kit.dart'
    show exportVehicleGlb, vehicleSidecar;
import 'package:vfx_kit/vfx_kit.dart'
    show
        bloodEffectBase,
        cleanLookName,
        encodePng,
        energyFiles,
        fireRigsOf,
        racingRigEffects,
        racingRigs,
        spatterDataFile,
        mudDataFile,
        mudFiles,
        paintDataFile,
        paintFiles,
        spatterFiles;

import '../blood_files.dart';
import '../cars/car_controller.dart' show carFromBytes;
import '../cars/car_render.dart' show carGlbActsJob, carGlbJob;
import '../exports.dart';
import '../fonts/font_export.dart';
import '../icons.dart' show inventoryIconSize;
import '../items/item_controller.dart' show itemFromBytes;
import '../items/item_render.dart' show buildItemJob;
import '../library.dart' show characterFromBytes;
import '../monsters/monster_controller.dart' show monsterFromBytes;
import '../monsters/monster_render.dart' show monsterGlbJob;
import '../realistic/realistic_home.dart'
    show isRealisticBytes, realisticFromBytes, realisticLockerExtra;
import '../realistic/realistic_jobs.dart' show realisticExportJob;
import '../render.dart' show facetGlbExportJob, facetGlbJob, gearGlbJob;
import '../rides/ride_controller.dart' show rideFromBytes;
import '../rides/ride_render.dart' show rideGlbJob;
import '../rooms/room_controller.dart'
    show roomCarsJob, roomFromBytes, roomGlbJob;
import '../vehicles/vehicle_controller.dart' show vehicleFromBytes;
import '../vehicles/vehicle_render.dart' show buildVehicleJob;
import '../weapons/weapon_controller.dart' show weaponFromBytes;
import '../tyre_tracks.dart' show tyreTrackFilesJob, tyreTracksFile;
import 'equip_set.dart';
import 'pack_extras.dart';
import 'place_export.dart';

/// The list file at the top of every pack.
const packListFile = 'pack.json';

/// The kinds a pack takes, in the order they are listed: the Locker kind
/// (`extra.kind` of a saved design), its label and the pack's folder.
const packKinds = <(String kind, String label, String folder)>[
  ('character', 'Characters', 'characters'),
  ('weapon', 'Weapons', 'weapons'),
  ('ride', 'Rides', 'rides'),
  ('room', 'Rooms', 'rooms'),
  ('item', 'Items', 'items'),
  ('vehicle', 'Vehicles', 'vehicles'),
  ('car', 'Cars', 'cars'),
  ('monster', 'Monsters', 'monsters'),
];

/// The pack's kind of [info], a design the creators saved to the Locker
/// (null: not one a pack takes). Characters saved before designs said
/// their kind count as characters, as the Locker's load does.
String? packKindOf(AssetInfo info) {
  if (info.type != AssetType.preset) return null;
  final kind = info.extra['kind'];
  if (kind == null) {
    return info.extension == 'json' && info.tags.contains('character creator')
        ? 'character'
        : null;
  }
  return packKinds.any((k) => k.$1 == kind) ? kind as String : null;
}

/// Whether an equip set can be made of the Locker's character [info]: a
/// non-anime one's clothes are its own skin, with nothing to take off.
bool hasEquipSet(AssetInfo info) =>
    packKindOf(info) == 'character' &&
    info.extra['model'] != realisticLockerExtra['model'];

/// What the sidecar beside a .glb is called in the list file, by the
/// suffix that replaces `.glb`.
const _sidecarNames = {
  clipsSidecarSuffix: 'clips',
  '.item.json': 'item',
  '.vehicle.json': 'vehicle',
};

/// One thing to pack, sent to the background: its pack kind, its design
/// as the Locker keeps it, and the look's index. ([packActingCar]: a car
/// with its feelings.)
typedef PackJob = (String kind, Uint8List design, int look);

/// The [PackJob] kind of a car with its feelings and moves in its .glb
/// (EXPORTS.md, Cars: Feelings and moves), where a pack is made with them.
const packActingCar = 'car with feelings';

/// One thing's files: its .glb, its sidecars by the suffix that
/// replaces `.glb` (`.clips.json`, `.item.json`, `.vehicle.json`) and
/// the files written beside it (a character's props and carried
/// weapons: pack_extras.dart).
typedef PackFiles = ({
  Uint8List glb,
  Map<String, Uint8List> sidecars,
  List<PackCompanion> companions,
});

/// A character's files round its [glb]: the clips sidecar, its props and
/// what it carries.
PackFiles _characterFiles(Uint8List glb, Uint8List design, int look) => (
  glb: glb,
  sidecars: {clipsSidecarSuffix: ?glbClipsSidecarBytes(glb)},
  companions: characterCompanions(design, look),
);

/// [packThingJob] with a character made by the Save menu's own job
/// ([facetGlbExportJob]: its faces, cloth and moves shared out over the
/// processor's cores) and with the face pictures asked for
/// ([FaceSets.toJson]; null: the standard ones). The same bytes as
/// [packThingJob] with those.
Future<PackFiles> packThingSharedJob(
  (PackJob job, Map<String, Object?>? faceSets) a,
) async {
  final (job, faceSets) = a;
  final (kind, bytes, look) = job;
  if (kind != 'character' || isRealisticBytes(bytes)) return packThingJob(job);
  final glb = await facetGlbExportJob((
    characterFromBytes(bytes).toJson(),
    look,
    false,
    faceSets ?? FaceSets.standard.toJson(),
    false,
    0,
  ));
  return _characterFiles(glb, bytes, look);
}

/// Builds one thing's game files as its creator's Export menu does
/// (render.dart and each creator's `*_render.dart`), run in the
/// background. Throws a [FormatException] if the design is not that
/// kind.
PackFiles packThingJob(PackJob job) {
  final (kind, bytes, look) = job;
  switch (kind) {
    case 'character':
      // (A non-anime one: the files its own creator writes, with what it
      // carries beside it.)
      if (isRealisticBytes(bytes)) {
        final d = realisticFromBytes(bytes);
        final glb = realisticExportJob((d.toJson(), false));
        return (
          glb: glb,
          sidecars: {clipsSidecarSuffix: ?glbClipsSidecarBytes(glb)},
          companions: realisticCompanions(d, look),
        );
      }
      final d = characterFromBytes(bytes);
      return _characterFiles(facetGlbJob((d.toJson(), look)), bytes, look);
    case 'weapon':
      final glb = gearGlbJob((weaponFromBytes(bytes).toJson(), look));
      if (glb == null) throw const FormatException('Not a weapon it knows');
      return (glb: glb, sidecars: const {}, companions: const []);
    case 'ride':
      return (
        glb: rideGlbJob((rideFromBytes(bytes).toJson(), look, null)),
        sidecars: const {},
        companions: const [],
      );
    case 'room':
      final roomJson = roomFromBytes(bytes).toJson();
      final glb = roomGlbJob((roomJson, look));
      return (
        glb: glb,
        sidecars: const {},
        // (Its grounds' skid marks: skid_grounds.dart.)
        companions: [
          for (final e in roomSkidCompanions(glb).entries)
            (
              suffix: e.key,
              role: 'skid',
              slot: e.key.substring(6, e.key.length - 4),
              bytes: e.value,
            ),
          // (The cars standing in it: room_cars.dart.)
          for (final e in roomCarsJob((roomJson, look)).entries)
            (
              suffix: e.key,
              role: 'car',
              slot: e.key.substring(5, e.key.length - 4),
              bytes: e.value,
            ),
          // (Its other times of day: time_of_day.dart.)
          for (final e in roomTimeOfDayFiles(
            roomFromBytes(bytes),
            look: FacetLook.values[look],
          ).entries)
            (
              suffix: e.key,
              role: 'time',
              slot: e.key.substring(1, e.key.length - 4),
              bytes: e.value,
            ),
        ],
      );
    case 'item':
      final m = buildItemJob((itemFromBytes(bytes).toJson(), look));
      return (
        glb: exportItemGlb(m),
        sidecars: {'.item.json': utf8.encode(itemSidecar(m))},
        companions: const [],
      );
    case 'vehicle':
      final m = buildVehicleJob((vehicleFromBytes(bytes).toJson(), look));
      return (
        glb: exportVehicleGlb(m),
        sidecars: {'.vehicle.json': utf8.encode(vehicleSidecar(m))},
        companions: const [],
      );
    case 'car' || packActingCar:
      final j = carFromBytes(bytes).toJson();
      return (
        glb: kind == packActingCar
            ? carGlbActsJob((j, look, true, true))
            : carGlbJob((j, look)),
        sidecars: const {},
        companions: const [],
      );
    case 'monster':
      final d = monsterFromBytes(bytes);
      if (d == null) throw const FormatException('Not a monster it knows');
      return (
        glb: monsterGlbJob((d.toJson(), look)),
        sidecars: const {},
        companions: const [],
      );
  }
  throw FormatException('A pack does not take "$kind"');
}

/// The file extras of a .glb ({} if it has none).
Map<String, Object?> _glbJson(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return (jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map)
      .cast<String, Object?>();
}

/// The file extras the list file repeats for each thing: what it is,
/// which way it faces, how big it is, its look, and where a game finds
/// its parts (EXPORTS.md, "Game pack").
const packedExtras = [
  'weaponKind',
  'type',
  'family',
  'body',
  'forward',
  'size',
  'bounds',
  'look',
  // (The lighting look it is shown in, when its design names one.)
  'lighting',
  'textureFilter',
  'holdNode',
  'attachPoints',
  'capsuleRadius',
  'capsuleHeight',
  'clipSet',
];

/// One thing picked for a pack: its name, its pack kind, its design as
/// the Locker keeps it.
typedef PackSource = ({String name, String kind, Uint8List design});

/// Builds one thing's files (the background job; tests: on this thread).
typedef PackBuilder = Future<PackFiles> Function(PackJob job);

/// The packing runs off the UI thread, one thing at a time. [faceSets]:
/// the face pictures an anime character's file carries
/// ([packThingSharedJob]).
Future<PackFiles> packInBackground(
  PackJob job, {
  Map<String, Object?>? faceSets,
}) => runInBackground(packThingSharedJob, (job, faceSets));

/// The pack's folder for fit profiles (EXPORTS.md, Fit markers).
const packFitProfilesFolder = 'fit_profiles';

/// The fit profiles a pack holding characters or cars carries, by
/// profile id: each one's file (`fit_profiles/<id>.json`), run in the
/// background.
Map<String, Uint8List> packFitProfilesJob(Object? _) => {
  racingProfile: utf8.encode(
    const JsonEncoder.withIndent('  ').convert(racingFitProfileJson()),
  ),
};

/// [packFitProfilesJob] in the background.
Future<Map<String, Uint8List>> packFitProfilesInBackground() =>
    runInBackground(packFitProfilesJob, null);

/// The pack's folder for paint marks (EXPORTS.md, Paintbrushes).
const packPaintMarksFolder = 'paint_marks';

/// The paint marks a pack holding a paintbrush carries (the strokes,
/// dabs, splatters and drips a game stamps with it: masks, maps, ramps
/// and `paint_marks.json`), by file name, run in the background.
Map<String, Uint8List> packPaintMarksJob(Object? _) => exportPaintMarks();

/// [packPaintMarksJob] in the background.
Future<Map<String, Uint8List>> packPaintMarksInBackground() =>
    runInBackground(packPaintMarksJob, null);

/// The pack's folder for the energy attacks' effects (EXPORTS.md, Energy
/// attacks).
const packEnergyFolder = 'energy';

/// The energy attacks' effects a pack holding a character, or every
/// effect, carries (the pieces a character's energy clips are played
/// with: each `<name>.glb` + `<name>.energy.json`, the texture page, the
/// colourways and `energy_attacks.json`), by file name, run in the
/// background.
Map<String, Uint8List> packEnergyJob(Object? _) => energyFiles();

/// [packEnergyJob] in the background.
Future<Map<String, Uint8List>> packEnergyInBackground() =>
    runInBackground(packEnergyJob, null);

/// The pack's folder for the Game UI pieces (EXPORTS.md, Game UI).
const packUiFolder = 'ui';

/// Which Game UI pieces a pack carries: ids of game_ui_kit's themes, of
/// its racing HUD styles, and of the styles whose touch controls alone
/// are wanted.
typedef PackUiJob = ({
  List<String> themes,
  List<String> styles,
  List<String> touch,
});

/// The Game UI pieces a pack carries: the menu and battle pieces in the
/// themes [job] names, the racing HUD (or its touch controls alone) in
/// the styles it names (game_ui_kit's [uiKitFiles]: each piece's files as the Game UI
/// page writes them, and `ui.json`), by file name, run in the
/// background.
Map<String, Uint8List> packUiJob(PackUiJob job) =>
    uiKitFiles(themes: job.themes, styles: job.styles, touch: job.touch);

/// [packUiJob] in the background.
Future<Map<String, Uint8List>> packUiInBackground(PackUiJob job) =>
    runInBackground(packUiJob, job);

/// The pack's folder for our fonts (EXPORTS.md, Fonts).
const packFontsFolder = 'fonts';

/// The pack's folder for the blood spatter textures (EXPORTS.md,
/// Effects: Blood spatter).
const packSpatterFolder = 'blood_spatter';

/// The blood spatter textures a pack holding a bloody effect, or every
/// effect, carries (every spatter's pictures in every colour, wet and
/// dried, the ones to tint, and `blood_spatter.json`), by file name, run
/// in the background.
Map<String, Uint8List> packSpatterJob(Object? _) => {
  for (final e in spatterFiles(encodePng, text: utf8.encode).entries)
    e.key: Uint8List.fromList(e.value),
};

/// [packSpatterJob] in the background.
Future<Map<String, Uint8List>> packSpatterInBackground() =>
    runInBackground(packSpatterJob, null);

/// The blood for characters and the prints of their feet a pack with the
/// blood spatters carries too (EXPORTS.md, Blood on characters; Shoe
/// prints), by path in the pack.
Map<String, Uint8List> packBodyBloodJob(Object? _) => {
  for (final e in bodyBloodFilesJob(null).entries)
    '$bodyBloodFolder/${e.key}': e.value,
  for (final e in footprintFilesJob(null).entries)
    '$footprintsFolder/${e.key}': e.value,
};

/// [packBodyBloodJob] in the background.
Future<Map<String, Uint8List>> packBodyBloodInBackground() =>
    runInBackground(packBodyBloodJob, null);

/// The pack's folder for the paint splatter textures (EXPORTS.md,
/// Effects: Paint splatter).
const packPaintFolder = 'paint_splatter';

/// The paint splatter textures a pack holding every effect carries, by
/// file name.
Map<String, Uint8List> packPaintJob(Object? _) => {
  for (final e in paintFiles(encodePng, text: utf8.encode).entries)
    e.key: Uint8List.fromList(e.value),
};

/// [packPaintJob] in the background.
Future<Map<String, Uint8List>> packPaintInBackground() =>
    runInBackground(packPaintJob, null);

/// The pack's folder for the mud splatter textures (EXPORTS.md, Effects:
/// Mud splatter).
const packMudFolder = 'mud_splatter';

/// The mud splatter textures a pack holding every effect carries, by file
/// name.
Map<String, Uint8List> packMudJob(Object? _) => {
  for (final e in mudFiles(encodePng, text: utf8.encode).entries)
    e.key: Uint8List.fromList(e.value),
};

/// [packMudJob] in the background.
Future<Map<String, Uint8List>> packMudInBackground() =>
    runInBackground(packMudJob, null);

/// The pack's folder for the tyre tracks in paint and mud (EXPORTS.md,
/// Tyre tracks in paint and mud).
const packTracksFolder = 'tyre_tracks';

/// The tyre tracks a pack holding every effect carries, by file name.
Future<Map<String, Uint8List>> packTracksInBackground() =>
    runInBackground(tyreTrackFilesJob, null);

/// The pack's folder for the lighting set (EXPORTS.md, Lighting).
const packLightingFolder = 'lighting';

/// The lighting set every pack carries (the looks, shot set-ups and
/// light fixtures a game or a video switches between, and the shadows'
/// picture: `lighting.json` and `shadow_blots.png`), by file name. The
/// same in every pack: it lights whatever the pack holds.
Map<String, Uint8List> packLightingFiles() => {
  lightingSetFile: lightingSetBytes(),
  shadowBlotsFile: shadowBlotsPng(),
};

/// Whether a gear .glb is a paintbrush's.
bool _isBrush(Uint8List glb) =>
    (_glbJson(glb)['extras'] as Map?)?['weaponKind'] == WeaponKind.brush.name;

/// What a game plays after an effect a clip names, where the summoned
/// thing comes out of it (EXPORTS.md, Effects: the Summon family).
const _effectsAfter = {
  'summon_fog': ['summon_rise'],
  'summon_ring': ['summon_portal'],
};

/// The library effects the clips of a file ([json]: its glTF) name in
/// their `events` and `effects` (a monster's), and what is played after them. (An energy attack's
/// cues are not flipbooks: its pieces are in `energy/`.)
Set<String> clipEffects(Map<String, Object?> json) {
  final library = {for (final (n, _) in allPackEffects()) n};
  final out = <String>{};
  // (Those that stay on it, a fire cat's embers: as they are, and in the
  // colour nearest its own.)
  final own = (json['extras'] as Map?)?['effects'];
  if (own is List) {
    for (final e in own.whereType<Map>()) {
      for (final name in [e['effect'], e['tinted']]) {
        if (library.contains(name)) out.add(name as String);
      }
    }
  }
  for (final a in (json['animations'] as List?) ?? const []) {
    final clip = a as Map;
    final extras = clip['extras'] as Map?;
    for (final e in [
      ...?(extras?['events'] as List?)?.cast<Map>(),
      ...?(extras?['effects'] as List?)?.cast<Map>(),
    ]) {
      final name = e['effect'];
      if (!library.contains(name)) continue;
      out.add(name as String);
      out.addAll(_effectsAfter[name] ?? const []);
    }
    // (the summon blown straight up: the cloud gathers into the monster)
    if (const {'vapeSummon', 'summon@vape'}.contains(clip['name'])) {
      out.addAll(const ['summon_gather', 'summon_swirl', 'summon_materialise']);
    }
  }
  return out;
}

/// The library effects a car's file ([json]: its glTF) names: those of
/// every racing rig laid out for its seats (`racing.rigs`: tyre smoke,
/// spray, sparks, boost, damage smoke, debris, the wreck) and, where it
/// says where fires sit (`fire`), every fire with its rigs' parts; and
/// what its feelings and moves play (`acts`), their emotes too.
Set<String> carEffects(Map<String, Object?> json) {
  final extras = (json['extras'] as Map?) ?? const {};
  final prefixes = [
    ...?((extras['racing'] as Map?)?['rigs'] as Map?)?.values.cast<String>(),
  ];
  return {
    for (final r in racingRigs)
      if (prefixes.any(r.name.startsWith)) ...racingRigEffects(r),
    if (extras['fire'] != null)
      for (final (name, _) in allPackEffects())
        if (fireRigsOf(name) case final rigs when rigs.isNotEmpty) ...[
          name,
          for (final r in rigs)
            for (final c in r.cards) c.effect,
        ],
    if (extras['acts'] case {'list': final List acts})
      for (final a in acts.cast<Map>()) ...[
        for (final e in a['effects'] as List) (e as Map)['effect'] as String,
        if (a['emote'] case {'id': final String id}) 'emote_$id',
        // (Its washers' water.)
        if (a['washers'] case {'drops': {'effect': final String drops}}) ...[
          'washer_jet',
          'washer_splash',
          drops,
        ],
      ],
  };
}

/// What [writeGamePack] did: the folder it wrote (under the [LockerFs]'s
/// root), how many things went in, and those that could not be made.
typedef PackResult = ({String folder, int packed, List<String> failed});

/// A folder name under [parent] not used yet: [name], else `[name] 2`...
Future<String> _freeFolder(LockerFs fs, String parent, String name) async {
  final taken = {for (final e in await fs.list(parent)) e.name.toLowerCase()};
  var n = name;
  for (var i = 2; taken.contains(n.toLowerCase()); i++) {
    n = '$name $i';
  }
  return parent.isEmpty ? n : '$parent/$n';
}

/// The pack's folder for whole places (EXPORTS.md, Whole places).
const packPlacesFolder = 'places';

/// The pack's folders for equip sets, effects and portraits.
const packEquipFolder = 'equip';
const packEffectsFolder = 'effects';
const packPortraitsFolder = 'portraits';

/// Draws a character's portraits: PNGs by emotion id (null: none made).
typedef PackPortraits = Future<Map<String, Uint8List>> Function(
  PackSource character,
);

/// Draws the inventory icon of a thing of [kind] from its design: a PNG
/// (null: that kind has none).
typedef PackIcon = Future<Uint8List?> Function(String kind, Uint8List design);

/// Draws a monster's pictures: PNGs by what replaces `.glb` in their names
/// (`monsterPictureSuffix`).
typedef PackMonsterPictures = Future<Map<String, Uint8List>> Function(
  Uint8List design,
);

/// Builds one effect's files from its name (the background job).
typedef PackEffectBuilder = Future<PackEffect> Function(String name);

/// Writes [things] into a new folder named [name] under [parent] of
/// [fs]: each thing's .glb and sidecars in its kind's folder, then each
/// of [equipSets] (characters: an equip set each, with the clothes of
/// every character in [things] as its outfits: equip_set.dart) in
/// `equip/<name> equip/`, then each of [effects] (library effect and
/// emote names: its flipbook sheet and description in `effects/`, and
/// the racing and fire rigs that use it beside them) and of those the
/// packed characters' clips ([clipEffects]) and cars ([carEffects]) name,
/// then the list file. Each character also gets its held props and carried
/// weapons as .glbs beside it, and, if [portraits] is given, its
/// portraits in `portraits/<name>/`. If [icons] is given, each weapon
/// and item gets its inventory icon beside it (`<name> icon.png`), and
/// so does each weapon a character carries. Each monster also gets its
/// pictures and icons beside it. A pack with a paintbrush in it (on
/// its own or carried) also gets the paint marks, once, in
/// `paint_marks/`. A pack with a character in it (every character's
/// file has the energy clips), or made with [energy] (every effect
/// picked), also gets the energy attacks' effects, once, in `energy/`.
/// With [uiThemes] or [uiStyles] (ids of game_ui_kit's themes and racing
/// HUD styles) or [uiTouch] (styles whose touch controls alone are
/// wanted), those Game UI pieces go in `ui/`, with `ui.json`.
/// With [carActs], each car has its feelings and moves in its .glb, and
/// the effects they play are in the pack; a game that only drives them
/// does without. With [fonts], our own pixel fonts go in `fonts/` (each a .ttf and a
/// glyph sheet with its metrics, and `fonts.json`: font_export.dart).
/// Each of [places] (whole buildings and dungeons: place_export.dart)
/// goes in a folder of its own, `places/<name>/`: its join file, every
/// room's design and every room's model.
/// A pack with a bloody effect in it (or made with [energy]) also gets
/// the blood spatter textures those effects leave, once, in
/// `blood_spatter/`; one with every effect ([energy]) the paint
/// splatter textures, in `paint_splatter/`, the mud ones, in
/// `mud_splatter/`, and the tyre tracks in paint
/// and mud, in `tyre_tracks/`.
/// [faceSets] ([FaceSets.toJson]; null: the standard ones): the face
/// pictures the anime characters and the equip sets' bodies carry.
/// [onProgress] hears each
/// thing as it starts (done, of all).
Future<PackResult> writeGamePack(
  LockerFs fs, {
  required String parent,
  required String name,
  required List<PackSource> things,
  required FacetLook look,
  List<PackSource> equipSets = const [],
  List<String> effects = const [],
  List<RoomBuilding> places = const [],
  bool energy = false,
  bool fonts = false,
  bool carActs = false,
  List<String> uiThemes = const [],
  List<String> uiStyles = const [],
  List<String> uiTouch = const [],
  PackPortraits? portraits,
  PackIcon? icons,
  PackMonsterPictures monsterPictures = packMonsterPicturesOf,
  PackEffectBuilder buildEffect = packEffectInBackground,
  PackBuilder? build,
  Map<String, Object?>? faceSets,
  Future<Map<String, Uint8List>> Function(EquipSetJob job) buildEquip =
      equipSetInBackground,
  Future<Map<String, Uint8List>> Function() buildFitProfiles =
      packFitProfilesInBackground,
  Future<Map<String, Uint8List>> Function() buildPaintMarks =
      packPaintMarksInBackground,
  Future<Map<String, Uint8List>> Function() buildEnergy =
      packEnergyInBackground,
  Future<PlaceRoomFiles> Function((Map<String, Object?>, int) job) buildRoom =
      placeRoomInBackground,
  Future<Map<String, Uint8List>> Function(List<String>? ids) buildFonts =
      fontSetInBackground,
  Future<Map<String, Uint8List>> Function(PackUiJob job) buildUi =
      packUiInBackground,
  Future<Map<String, Uint8List>> Function() buildSpatter =
      packSpatterInBackground,
  Future<Map<String, Uint8List>> Function() buildBodyBlood =
      packBodyBloodInBackground,
  Future<Map<String, Uint8List>> Function() buildPaint = packPaintInBackground,
  Future<Map<String, Uint8List>> Function() buildMud = packMudInBackground,
  Future<Map<String, Uint8List>> Function() buildTracks =
      packTracksInBackground,
  void Function(int done, int of)? onProgress,
  DateTime? made,
}) async {
  final folder = await _freeFolder(
    fs,
    parent,
    Exports.fileName(name, 'Game pack'),
  );
  final listed = <Map<String, Object?>>[];
  final failed = <String>[];
  final used = <String>{};
  var brushes = false;
  // ([things] in the kinds' order, each kind in the order picked.)
  final order = [
    for (final (kind, _, _) in packKinds)
      ...things.where((t) => t.kind == kind),
  ];
  // (The effects picked, then those the packed clips name. The Game UI
  // is one step, however many themes and styles.)
  final fx = <String>{...effects};
  final withUi =
      uiThemes.isNotEmpty || uiStyles.isNotEmpty || uiTouch.isNotEmpty;
  final uiSteps = withUi ? 1 : 0;
  int allSteps() =>
      order.length + equipSets.length + fx.length + places.length + uiSteps;
  var steps = allSteps();
  for (final (i, t) in order.indexed) {
    onProgress?.call(i, steps);
    final dir = packKinds.firstWhere((k) => k.$1 == t.kind).$3;
    final PackFiles files;
    try {
      final acting = carActs && t.kind == 'car';
      final job = (acting ? packActingCar : t.kind, t.design, look.index);
      files =
          await (build?.call(job) ?? packInBackground(job, faceSets: faceSets));
    } catch (e) {
      failed.add('${t.name} (${t.kind})');
      listed.add({'name': t.name, 'kind': t.kind, 'error': '$e'});
      continue;
    }
    // (Two things of one name: a number added, as the exports do.)
    final base = Exports.fileName(t.name, t.kind);
    var stem = base;
    for (var n = 2; used.contains('$dir/$stem'.toLowerCase()); n++) {
      stem = '$base $n';
    }
    used.add('$dir/$stem'.toLowerCase());
    final glbPath = '$dir/$stem.glb';
    await fs.write('$folder/$glbPath', files.glb);
    if (t.kind == 'weapon' && _isBrush(files.glb)) brushes = true;
    final sidecars = <String, Object?>{};
    for (final e in files.sidecars.entries) {
      final path = '$dir/$stem${e.key}';
      await fs.write('$folder/$path', e.value);
      sidecars[_sidecarNames[e.key] ?? e.key] = {
        'file': path,
        'bytes': e.value.length,
      };
    }
    // Beside it: its props and carried weapons (a room: its skid marks),
    // and its portraits.
    final props = <Map<String, Object?>>[], carried = <Map<String, Object?>>[];
    final skids = <Map<String, Object?>>[], times = <Map<String, Object?>>[];
    final roomCars = <Map<String, Object?>>[];
    // Its inventory icon (a weapon's, an item's), and each carried
    // weapon's: `<its file's name> icon.png` beside it.
    String? iconError;
    Future<Map<String, Object?>?> icon(
      String kind,
      Uint8List design,
      String glb,
    ) async {
      if (icons == null) return null;
      try {
        final png = await icons(kind, design);
        if (png == null) return null;
        final path = '${glb.substring(0, glb.length - 4)}$packIconSuffix';
        await fs.write('$folder/$path', png);
        return {'file': path, 'size': inventoryIconSize, 'bytes': png.length};
      } catch (err) {
        iconError = '$err';
        return null;
      }
    }

    final ownIcon = await icon(t.kind, t.design, glbPath);
    final carriedDesigns = icons != null && t.kind == 'character'
        ? carriedWeaponDesigns(t.design)
        : const <String, Uint8List>{};
    for (final c in files.companions) {
      final path = '$dir/$stem${c.suffix}';
      await fs.write('$folder/$path', c.bytes);
      if (c.role == 'weapon' && _isBrush(c.bytes)) brushes = true;
      (switch (c.role) {
        'prop' => props,
        'skid' => skids,
        'time' => times,
        'car' => roomCars,
        _ => carried,
      }).add({
        if (c.slot != null) 'slot': c.slot,
        'file': path,
        'bytes': c.bytes.length,
        if (c.role == 'weapon')
          if (carriedDesigns[c.slot] case final w?)
            'icon': ?await icon('weapon', w, path),
      });
    }
    final pics = <Map<String, Object?>>[];
    String? picsError;
    if (portraits != null &&
        t.kind == 'character' &&
        !isRealisticBytes(t.design)) {
      try {
        for (final e in (await portraits(t)).entries) {
          final path = '$packPortraitsFolder/$stem/${e.key}.png';
          await fs.write('$folder/$path', e.value);
          pics.add({'emotion': e.key, 'file': path, 'bytes': e.value.length});
        }
      } catch (err) {
        picsError = '$err';
      }
    }
    // A monster: its pictures and icons, as its creator's export writes
    // them.
    final shots = <Map<String, Object?>>[];
    if (t.kind == 'monster') {
      try {
        final made = await monsterPictures(t.design);
        for (final p in monsterPictureList()) {
          final bytes = made[p['suffix']];
          if (bytes == null) continue;
          final path = '$dir/$stem${p['suffix']}';
          await fs.write('$folder/$path', bytes);
          shots.add({
            for (final k in const ['kind', 'look', 'size']) k: p[k],
            'file': path,
            'bytes': bytes.length,
          });
        }
      } catch (err) {
        picsError = '$err';
      }
    }
    final json = _glbJson(files.glb);
    final extras = (json['extras'] as Map?)?.cast<String, Object?>() ?? {};
    fx
      ..addAll(clipEffects(json))
      ..addAll(carEffects(json));
    listed.add({
      'name': t.name,
      'kind': extras['kind'] ?? t.kind,
      for (final k in packedExtras)
        if (extras.containsKey(k)) k: extras[k],
      if (json['animations'] case final List clips)
        'clips': [for (final c in clips) (c as Map)['name']],
      'file': glbPath,
      'bytes': files.glb.length,
      'icon': ?ownIcon,
      'iconError': ?iconError,
      if (sidecars.isNotEmpty) 'sidecars': sidecars,
      if (props.isNotEmpty) 'props': props,
      if (carried.isNotEmpty) 'carried': carried,
      if (skids.isNotEmpty) 'skidMarks': skids,
      if (times.isNotEmpty) 'timesOfDay': times,
      if (roomCars.isNotEmpty) 'cars': roomCars,
      if (pics.isNotEmpty) 'portraits': pics,
      if (shots.isNotEmpty) 'pictures': shots,
      (t.kind == 'monster' ? 'picturesError' : 'portraitsError'): ?picsError,
    });
  }
  // Equip sets: each picked character's, its outfits every character
  // packed (but itself; a non-anime one's clothes are its own skin).
  final outfits = [
    for (final t in things)
      if (t.kind == 'character' && !isRealisticBytes(t.design)) t,
  ];
  for (final (i, e) in equipSets.indexed) {
    onProgress?.call(order.length + i, steps);
    final Map<String, Uint8List> files;
    try {
      final player = characterFromBytes(e.design);
      files = await buildEquip((
        player.toJson(),
        [
          for (final o in outfits)
            if (!_same(o.design, e.design))
              characterFromBytes(o.design).toJson(),
        ],
        null,
        look.index,
        // (the face pictures the pack's characters carry)
        faceSets,
      ));
    } catch (err) {
      failed.add('${e.name} (equip set)');
      listed.add({'name': e.name, 'kind': 'equip_set', 'error': '$err'});
      continue;
    }
    final base = equipFolderName(e.name);
    var stem = base;
    for (
      var n = 2;
      used.contains('$packEquipFolder/$stem'.toLowerCase());
      n++
    ) {
      stem = '$base $n';
    }
    used.add('$packEquipFolder/$stem'.toLowerCase());
    final dir = '$packEquipFolder/$stem';
    for (final f in files.entries) {
      if (f.key == equipSetFile) continue;
      await fs.write('$folder/$dir/${f.key}', f.value);
    }
    await fs.write('$folder/$dir/$equipSetFile', files[equipSetFile]!);
    final index = (jsonDecode(utf8.decode(files[equipSetFile]!)) as Map)
        .cast<String, Object?>();
    fx.addAll(clipEffects(_glbJson(files[(index['body']! as Map)['file']]!)));
    final items = (index['items']! as List).cast<Map>();
    listed.add({
      'name': e.name,
      'kind': 'equip_set',
      'file': '$dir/$equipSetFile',
      'bytes': files[equipSetFile]!.length,
      'look': index['look'],
      'body': '$dir/${(index['body']! as Map)['file']}',
      'items': items.length,
      'slots': {
        for (final s in index['slots']! as List)
          s as String: items.where((i) => i['slot'] == s).length,
      },
      'outfits': [
        for (final o in (index['outfits']! as List).cast<Map>())
          {'name': o['name'], 'items': (o['items'] as List).length},
      ],
      'skipped': ?index['skipped'],
      'files': {for (final f in files.entries) '$dir/${f.key}': f.value.length},
    });
  }
  // Effects: the flipbook sheet and its description each (one that has a
  // clean look with that look beside it: the game picks).
  for (final name in fx.toList()) {
    if (cleanLookName(name) case final clean?) fx.add(clean);
  }
  final rigsWritten = <String>{};
  steps = allSteps();
  for (final (i, name) in fx.indexed) {
    onProgress?.call(order.length + equipSets.length + i, steps);
    final PackEffect sheet;
    try {
      sheet = await buildEffect(name);
    } catch (err) {
      failed.add('$name (effect)');
      listed.add({'name': name, 'kind': 'effect', 'error': '$err'});
      continue;
    }
    final png = '$packEffectsFolder/$name.png';
    final json = '$packEffectsFolder/$name.vfx.json';
    await fs.write('$folder/$png', sheet.png);
    await fs.write('$folder/$json', sheet.json);
    for (final e in sheet.editable.values) {
      await fs.write('$folder/$packEffectsFolder/${e.file}', e.bytes);
    }
    // The racing and fire rigs that use it (a car's extras.racing.rigs
    // and extras.fire.rigs name them), each written once.
    for (final r in sheet.rigs.entries) {
      if (rigsWritten.add(r.key)) {
        await fs.write('$folder/$packEffectsFolder/${r.key}', r.value.bytes);
      }
    }
    listed.add({
      'name': name,
      'kind': 'effect',
      'file': png,
      'bytes': sheet.png.length,
      'sidecars': {
        'vfx': {'file': json, 'bytes': sheet.json.length},
        for (final e in sheet.editable.entries)
          e.key: {
            'file': '$packEffectsFolder/${e.value.file}',
            'bytes': e.value.bytes.length,
          },
      },
      if (sheet.rigs.isNotEmpty)
        'rigs': [
          for (final r in sheet.rigs.entries)
            {
              'file': '$packEffectsFolder/${r.key}',
              'bytes': r.value.bytes.length,
              'effects': r.value.effects,
            },
        ],
    });
  }
  // Whole places: each in its own folder, its join file naming every
  // room's design and model.
  for (final (i, b) in places.indexed) {
    onProgress?.call(steps - uiSteps - places.length + i, steps);
    final base = Exports.fileName(b.name, 'Place');
    var stem = base;
    for (
      var n = 2;
      used.contains('$packPlacesFolder/$stem'.toLowerCase());
      n++
    ) {
      stem = '$base $n';
    }
    used.add('$packPlacesFolder/$stem'.toLowerCase());
    final dir = '$packPlacesFolder/$stem';
    final PlaceWritten w;
    try {
      w = await writePlace(fs, '$folder/$dir', b, look: look, build: buildRoom);
    } catch (err) {
      failed.add('${b.name} (place)');
      listed.add({'name': b.name, 'kind': RoomBuilding.kind, 'error': '$err'});
      continue;
    }
    Map<String, Object?> at(Map<String, Object?> f) => {
      ...f,
      'file': '$dir/${f['file']}',
    };
    listed.add({
      'name': b.name,
      'kind': RoomBuilding.kind,
      'dungeon': ?b.dungeon,
      'look': look.name,
      'file': '$dir/${w.file}',
      'bytes': w.files[w.file],
      'rooms': [
        for (final r in w.rooms)
          {
            ...r,
            'room': '$dir/${r['room']}',
            'file': '$dir/${r['file']}',
            if (r['skidMarks'] case final List<Map<String, Object?>> l)
              'skidMarks': [for (final f in l) at(f)],
            if (r['timesOfDay'] case final List<Map<String, Object?>> l)
              'timesOfDay': [for (final f in l) at(f)],
            if (r['cars'] case final List<Map<String, Object?>> l)
              'cars': [for (final f in l) at(f)],
          },
      ],
      'files': {for (final f in w.files.entries) '$dir/${f.key}': f.value},
    });
  }
  // The fit profiles, where a thing made carries fit markers (characters
  // and cars: EXPORTS.md, Fit markers).
  final fitProfiles = <Map<String, Object?>>[];
  if (listed.any(
    (t) =>
        t['error'] == null && (t['kind'] == 'character' || t['kind'] == 'car'),
  )) {
    for (final e in (await buildFitProfiles()).entries) {
      final path = '$packFitProfilesFolder/${e.key}.json';
      await fs.write('$folder/$path', e.value);
      fitProfiles.add({
        'profile': e.key,
        'file': path,
        'bytes': e.value.length,
      });
    }
  }
  // The paint marks, where a paintbrush was packed.
  Map<String, Object?>? paintMarks;
  if (brushes) {
    final files = await buildPaintMarks();
    for (final e in files.entries) {
      await fs.write('$folder/$packPaintMarksFolder/${e.key}', e.value);
    }
    paintMarks = {
      'file': '$packPaintMarksFolder/paint_marks.json',
      'bytes': files['paint_marks.json']!.length,
      'files': {
        for (final e in files.entries)
          '$packPaintMarksFolder/${e.key}': e.value.length,
      },
    };
  }
  // The energy attacks' effects, where a character was made (its file
  // has the clips they are played with) or every effect was asked for.
  Map<String, Object?>? energyFx;
  if (energy ||
      listed.any((t) => t['error'] == null && t['kind'] == 'character')) {
    final files = await buildEnergy();
    for (final e in files.entries) {
      await fs.write('$folder/$packEnergyFolder/${e.key}', e.value);
    }
    energyFx = {
      'file': '$packEnergyFolder/energy_attacks.json',
      'bytes': files['energy_attacks.json']!.length,
      'files': {
        for (final e in files.entries)
          '$packEnergyFolder/${e.key}': e.value.length,
      },
    };
  }
  // The Game UI pieces, in the themes and racing styles asked for.
  Map<String, Object?>? ui;
  if (withUi) {
    onProgress?.call(steps - uiSteps, steps);
    final files = await buildUi((
      themes: uiThemes,
      styles: uiStyles,
      touch: uiTouch,
    ));
    for (final e in files.entries) {
      await fs.write('$folder/$packUiFolder/${e.key}', e.value);
    }
    ui = {
      'file': '$packUiFolder/$uiKitListFile',
      'bytes': files[uiKitListFile]!.length,
      'themes': uiThemes,
      'racingStyles': uiStyles,
      'touchStyles': {...uiStyles, ...uiTouch}.toList(),
      'files': {
        for (final e in files.entries) '$packUiFolder/${e.key}': e.value.length,
      },
    };
  }
  // Our fonts, when asked for.
  Map<String, Object?>? fontSet;
  if (fonts) {
    final files = await buildFonts(null);
    for (final e in files.entries) {
      await fs.write('$folder/$packFontsFolder/${e.key}', e.value);
    }
    fontSet = {
      'file': '$packFontsFolder/$fontsListFile',
      'bytes': files[fontsListFile]!.length,
      'files': {
        for (final e in files.entries)
          '$packFontsFolder/${e.key}': e.value.length,
      },
    };
  }
  // The blood spatter textures, where a bloody effect was packed (each
  // names the ones it leaves) or every effect was asked for.
  Map<String, Object?>? spatter, bodyBlood, footprints;
  if (energy || fx.any((e) => bloodEffectBase(e) != null)) {
    final files = await buildSpatter();
    for (final e in files.entries) {
      await fs.write('$folder/$packSpatterFolder/${e.key}', e.value);
    }
    spatter = {
      'file': '$packSpatterFolder/$spatterDataFile',
      'bytes': files[spatterDataFile]!.length,
      'pictures': files.length - 1,
      'totalBytes': files.values.fold<int>(0, (n, f) => n + f.length),
    };
  }
  if (spatter != null) {
    final files = await buildBodyBlood();
    for (final e in files.entries) {
      await fs.write('$folder/${e.key}', e.value);
    }
    Map<String, Object?> said(String dir, String data) {
      final own = {
        for (final e in files.entries)
          if (e.key.startsWith('$dir/')) e.key: e.value.length,
      };
      return {
        'file': '$dir/$data',
        'bytes': own['$dir/$data'],
        'pictures': own.length - 1,
        'totalBytes': own.values.fold<int>(0, (n, b) => n + b),
      };
    }

    bodyBlood = said(bodyBloodFolder, bodyBloodFile);
    footprints = said(footprintsFolder, footprintsFile);
  }
  // The paint and mud splatter textures and the tyre tracks, with every effect.
  Map<String, Object?>? paint, mud, tracks;
  if (energy) {
    final made = await buildTracks();
    for (final e in made.entries) {
      await fs.write('$folder/$packTracksFolder/${e.key}', e.value);
    }
    tracks = {
      'file': '$packTracksFolder/$tyreTracksFile',
      'bytes': made[tyreTracksFile]!.length,
      'pictures': made.length - 1,
      'totalBytes': made.values.fold<int>(0, (n, f) => n + f.length),
    };
    final muds = await buildMud();
    for (final e in muds.entries) {
      await fs.write('$folder/$packMudFolder/${e.key}', e.value);
    }
    mud = {
      'file': '$packMudFolder/$mudDataFile',
      'bytes': muds[mudDataFile]!.length,
      'pictures': muds.length - 1,
      'totalBytes': muds.values.fold<int>(0, (n, f) => n + f.length),
    };
    final files = await buildPaint();
    for (final e in files.entries) {
      await fs.write('$folder/$packPaintFolder/${e.key}', e.value);
    }
    paint = {
      'file': '$packPaintFolder/$paintDataFile',
      'bytes': files[paintDataFile]!.length,
      'pictures': files.length - 1,
      'totalBytes': files.values.fold<int>(0, (n, f) => n + f.length),
    };
  }
  onProgress?.call(steps, steps);
  // The lighting set: in every pack.
  final lightingFiles = packLightingFiles();
  for (final e in lightingFiles.entries) {
    await fs.write('$folder/$packLightingFolder/${e.key}', e.value);
  }
  final lighting = {
    'file': '$packLightingFolder/$lightingSetFile',
    'bytes': lightingFiles[lightingSetFile]!.length,
    'files': {
      for (final e in lightingFiles.entries)
        '$packLightingFolder/${e.key}': e.value.length,
    },
  };
  final list = {
    'kind': 'game_pack',
    'version': 1,
    'name': name,
    'made': (made ?? DateTime.now()).toUtc().toIso8601String(),
    'look': look.name,
    'units': 'metres',
    'up': '+Y',
    'things': listed,
    if (fitProfiles.isNotEmpty) 'fitProfiles': fitProfiles,
    'paintMarks': ?paintMarks,
    'energy': ?energyFx,
    'ui': ?ui,
    'fonts': ?fontSet,
    'bloodSpatter': ?spatter,
    'bodyBlood': ?bodyBlood,
    'footprints': ?footprints,
    'paintSplatter': ?paint,
    'mudSplatter': ?mud,
    'tyreTracks': ?tracks,
    'lighting': lighting,
  };
  await fs.write(
    '$folder/$packListFile',
    utf8.encode(const JsonEncoder.withIndent('  ').convert(list)),
  );
  return (folder: folder, packed: steps - failed.length, failed: failed);
}

/// Whether two designs' bytes are the same.
bool _same(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
