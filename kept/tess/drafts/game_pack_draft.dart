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
import 'package:game_ui_kit/game_ui_kit.dart'
    show
        UiPiece,
        allUiPieces,
        pieceFiles,
        racingGroup,
        racingIndexBytes,
        racingIndexFile;
import 'package:item_kit/item_kit.dart' show exportItemGlb, itemSidecar;
import 'package:lighting_kit/lighting_kit.dart'
    show lightingSetBytes, lightingSetFile, shadowBlotsFile, shadowBlotsPng;
import 'package:room_kit/room_kit.dart'
    show roomSkidCompanions, roomTimeOfDayFiles;
import 'package:vehicle_kit/vehicle_kit.dart'
    show exportVehicleGlb, vehicleSidecar;
import 'package:vfx_kit/vfx_kit.dart'
    show energyFiles, fireRigsOf, racingRigEffects, racingRigs;

import '../cars/car_controller.dart' show carFromBytes;
import '../cars/car_render.dart' show carGlbJob;
import '../exports.dart';
import '../items/item_controller.dart' show itemFromBytes;
import '../items/item_render.dart' show buildItemJob;
import '../library.dart' show characterFromBytes;
import '../monsters/monster_controller.dart' show monsterFromBytes;
import '../monsters/monster_render.dart' show monsterGlbJob;
import '../render.dart' show facetGlbJob, gearGlbJob;
import '../rides/ride_controller.dart' show rideFromBytes;
import '../rides/ride_render.dart' show rideGlbJob;
import '../rooms/room_controller.dart' show roomFromBytes, roomGlbJob;
import '../vehicles/vehicle_controller.dart' show vehicleFromBytes;
import '../vehicles/vehicle_render.dart' show buildVehicleJob;
import '../weapons/weapon_controller.dart' show weaponFromBytes;
import 'equip_set.dart';
import 'pack_extras.dart';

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

/// What the sidecar beside a .glb is called in the list file, by the
/// suffix that replaces `.glb`.
const _sidecarNames = {
  clipsSidecarSuffix: 'clips',
  '.item.json': 'item',
  '.vehicle.json': 'vehicle',
};

/// One thing to pack, sent to the background: its pack kind, its design
/// as the Locker keeps it, and the look's index.
typedef PackJob = (String kind, Uint8List design, int look);

/// One thing's files: its .glb, its sidecars by the suffix that
/// replaces `.glb` (`.clips.json`, `.item.json`, `.vehicle.json`) and
/// the files written beside it (a character's props and carried
/// weapons: pack_extras.dart).
typedef PackFiles = ({
  Uint8List glb,
  Map<String, Uint8List> sidecars,
  List<PackCompanion> companions,
});

/// Builds one thing's game files as its creator's Export menu does
/// (render.dart and each creator's `*_render.dart`), run in the
/// background. Throws a [FormatException] if the design is not that
/// kind.
PackFiles packThingJob(PackJob job) {
  final (kind, bytes, look) = job;
  switch (kind) {
    case 'character':
      final d = characterFromBytes(bytes);
      final glb = facetGlbJob((d.toJson(), look));
      return (
        glb: glb,
        sidecars: {clipsSidecarSuffix: ?glbClipsSidecarBytes(glb)},
        companions: characterCompanions(bytes, look),
      );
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
      final glb = roomGlbJob((roomFromBytes(bytes).toJson(), look));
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
    case 'car':
      return (
        glb: carGlbJob((carFromBytes(bytes).toJson(), look)),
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

/// The packing runs off the UI thread, one thing at a time.
Future<PackFiles> packInBackground(PackJob job) =>
    runInBackground(packThingJob, job);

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
/// their `events`, and what is played after them. (An energy attack's
/// cues are not flipbooks: its pieces are in `energy/`.)
Set<String> clipEffects(Map<String, Object?> json) {
  final library = {for (final (n, _) in allPackEffects()) n};
  final out = <String>{};
  for (final a in (json['animations'] as List?) ?? const []) {
    final clip = a as Map;
    for (final e
        in (((clip['extras'] as Map?)?['events'] as List?) ?? const [])
            .cast<Map>()) {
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
/// says where fires sit (`fire`), every fire with its rigs' parts.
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

/// The game UI sets a pack can carry (packages/game_ui_kit; EXPORTS.md,
/// Game UI), each in a folder of its own: the racing HUD in every style,
/// and an RPG's menus and battle screens (windows, bars, cursors,
/// buttons, prompts, numbers, icons) in every theme.
enum PackUi {
  rpg('ui/rpg'),
  racing('ui/racing');

  const PackUi(this.folder);
  final String folder;

  bool holds(UiPiece p) => (p.group == racingGroup) == (this == racing);
}

/// A UI set's files by name, and its pieces as `pack.json` lists them.
typedef PackUiFiles = ({
  Map<String, Uint8List> files,
  List<Map<String, Object?>> pieces,
});

/// [set]'s files (the background job), as the Game UI screen writes them.
PackUiFiles packUiJob(PackUi set) {
  final files = <String, Uint8List>{};
  final pieces = <Map<String, Object?>>[];
  if (set == PackUi.racing) files[racingIndexFile] = racingIndexBytes();
  for (final p in allUiPieces().where(set.holds)) {
    files.addAll(pieceFiles(p));
    pieces.add({
      'name': p.name,
      'id': p.id,
      'group': p.group,
      'theme': ?p.theme?.id,
    });
  }
  return (files: files, pieces: pieces);
}

Future<PackUiFiles> packUiInBackground(PackUi set) =>
    runInBackground(packUiJob, set);

/// The pack's folders for equip sets, effects and portraits.
const packEquipFolder = 'equip';
const packEffectsFolder = 'effects';
const packPortraitsFolder = 'portraits';

/// Draws a character's portraits: PNGs by emotion id (null: none made).
typedef PackPortraits = Future<Map<String, Uint8List>> Function(
  PackSource character,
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
/// portraits in `portraits/<name>/`. A pack with a paintbrush in it (on
/// its own or carried) also gets the paint marks, once, in
/// `paint_marks/`. A pack with a character in it (every character's
/// file has the energy clips), or made with [energy] (every effect
/// picked), also gets the energy attacks' effects, once, in `energy/`.
/// Each set of [ui] goes in its own folder ([PackUi]).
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
  bool energy = false,
  Set<PackUi> ui = const {},
  Future<PackUiFiles> Function(PackUi set) buildUi = packUiInBackground,
  PackPortraits? portraits,
  PackEffectBuilder buildEffect = packEffectInBackground,
  PackBuilder build = packInBackground,
  Future<Map<String, Uint8List>> Function(EquipSetJob job) buildEquip =
      equipSetInBackground,
  Future<Map<String, Uint8List>> Function() buildFitProfiles =
      packFitProfilesInBackground,
  Future<Map<String, Uint8List>> Function() buildPaintMarks =
      packPaintMarksInBackground,
  Future<Map<String, Uint8List>> Function() buildEnergy =
      packEnergyInBackground,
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
  // (The effects picked, then those the packed clips name.)
  final fx = <String>{...effects};
  var steps = order.length + equipSets.length + fx.length + ui.length;
  for (final (i, t) in order.indexed) {
    onProgress?.call(i, steps);
    final dir = packKinds.firstWhere((k) => k.$1 == t.kind).$3;
    final PackFiles files;
    try {
      files = await build((t.kind, t.design, look.index));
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
    for (final c in files.companions) {
      final path = '$dir/$stem${c.suffix}';
      await fs.write('$folder/$path', c.bytes);
      if (c.role == 'weapon' && _isBrush(c.bytes)) brushes = true;
      (switch (c.role) {
        'prop' => props,
        'skid' => skids,
        'time' => times,
        _ => carried,
      }).add({
        if (c.slot != null) 'slot': c.slot,
        'file': path,
        'bytes': c.bytes.length,
      });
    }
    final pics = <Map<String, Object?>>[];
    String? picsError;
    if (portraits != null && t.kind == 'character') {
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
      if (sidecars.isNotEmpty) 'sidecars': sidecars,
      if (props.isNotEmpty) 'props': props,
      if (carried.isNotEmpty) 'carried': carried,
      if (skids.isNotEmpty) 'skidMarks': skids,
      if (times.isNotEmpty) 'timesOfDay': times,
      if (pics.isNotEmpty) 'portraits': pics,
      'portraitsError': ?picsError,
    });
  }
  // Equip sets: each picked character's, its outfits every character
  // packed (but itself).
  final outfits = [
    for (final t in things)
      if (t.kind == 'character') t,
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
        // (the standard face pictures, as the pack's characters carry)
        null,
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
  // Effects: the flipbook sheet and its description each.
  final rigsWritten = <String>{};
  steps = order.length + equipSets.length + fx.length + ui.length;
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
  // (The game UI sets are the steps left: written below.)
  onProgress?.call(steps - ui.length, steps);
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
  // The game UI: each set ticked.
  final gameUi = <String, Object?>{};
  for (final set in PackUi.values.where(ui.contains)) {
    onProgress?.call(steps - ui.length + gameUi.length, steps);
    final made = await buildUi(set);
    for (final e in made.files.entries) {
      await fs.write('$folder/${set.folder}/${e.key}', e.value);
    }
    gameUi[set.name] = {
      'folder': set.folder,
      if (made.files[racingIndexFile] case final index?) ...{
        'file': '${set.folder}/$racingIndexFile',
        'bytes': index.length,
      },
      'pieces': made.pieces,
      'files': {
        for (final e in made.files.entries)
          '${set.folder}/${e.key}': e.value.length,
      },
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
    'lighting': lighting,
    if (gameUi.isNotEmpty) 'gameUi': gameUi,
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
