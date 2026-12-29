// The equip set (Save page, "Export equip set", and the Game pack): a
// player character's bare body and every garment of the characters picked
// (its own outfit always first) fitted to it, each its own .glb, with
// `equip.json` listing them (character_kit's exportEquipSet; EXPORTS.md,
// "Equip set"), each item with its inventory icon (worn_icons.dart).
// Windows and Linux: Documents/Character Creator/<name>
// equip; Android: the Asset Locker's folder, Equip sets/<name> equip.
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' show Quaternion;
import 'package:material_ui/material_ui.dart';

import '../blood_layer.dart';
import '../brush_clips.dart' show brushSizeOf;
import '../gun_clips.dart' show gunOf;
import '../exports.dart';
import '../graphics_safety.dart';
import '../glb_moves.dart';
import '../library.dart' show characterFromBytes;
import '../pad_core.dart' show PadScope;
import '../render.dart' show buildModelJob;
import '../theme.dart';
import '../worn_icons.dart';
import 'game_pack.dart' show packKindOf;

/// One equip set to make, sent to the background: the player's design,
/// the outfits' designs, the underclothes' index (null: the set it
/// wears, or boxer shorts), the look's index and which face pictures the
/// bare body carries ([FaceSets.toJson]; null: the standard ones), as the
/// player's own export.
typedef EquipSetJob = (
  Map<String, Object?> player,
  List<Map<String, Object?>> outfits,
  int? under,
  int look,
  Map<String, Object?>? faces,
);

/// Builds an equip set's files (by path in its folder), run in the
/// background: the bare body carries the moves the player's own export
/// has (glb_moves.dart).
Map<String, Uint8List> equipSetJob(EquipSetJob job) {
  final a = _equipSetArgs(job);
  return equipSetWithBlood(
    exportEquipSet(
      a.player,
      outfits: a.outfits,
      under: a.under,
      look: a.look,
      faceSets: a.faceSets,
      clips: a.clips,
      extras: a.extras,
      stand: a.stand,
    ).files,
    a.player,
  );
}

/// [equipSetJob] with the outfits' hanging cloth (a long coat's skirt, a
/// skirt) solved on several isolates first: the same files, sooner.
Future<Map<String, Uint8List>> equipSetSolvedJob(EquipSetJob job) async {
  final a = _equipSetArgs(job);
  final made = await exportEquipSetSolved(
    a.player,
    outfits: a.outfits,
    under: a.under,
    look: a.look,
    faceSets: a.faceSets,
    clips: a.clips,
    extras: a.extras,
    stand: a.stand,
  );
  return equipSetWithBlood(made.files, a.player);
}

/// What [job] asks of character_kit's equip set export.
({
  CharacterDesign player,
  List<CharacterDesign> outfits,
  Underclothes? under,
  FacetLook look,
  FaceSets faceSets,
  List<FacetClip> Function(FacetModel) clips,
  Map<String, Object?> Function(FacetModel) extras,
  Map<String, Quaternion> stand,
})
_equipSetArgs(EquipSetJob job) {
  final player = CharacterDesign.fromJson(job.$1);
  final sword = player.rightHand != null, shield = player.leftArm != null;
  final loadout = designLoadout(player);
  final big = carriedBigness(player);
  return (
    player: player,
    outfits: [for (final o in job.$2) CharacterDesign.fromJson(o)],
    under: job.$3 == null ? null : Underclothes.values[job.$3!],
    look: FacetLook.values[job.$4],
    faceSets: FaceSets.fromJson(job.$5),
    clips: (body) => glbClips(
      body,
      sword: sword,
      shield: shield,
      loadout: loadout,
      bigRight: big.right,
      bigLeft: big.left,
      rightHand: rightHandGear(player),
    ),
    extras: (_) => glbClipSet(
      all: false,
      sword: sword,
      shield: shield,
      loadout: loadout,
      brush: brushSizeOf(player),
      gun: gunOf(player),
    ),
    // (in its own clothes: they are thicker than the bare body)
    stand: loadout != Loadout.vape
        ? const {}
        : glbStand(buildModelJob((job.$1, job.$4)), rightHandGear(player)),
  );
}

/// Makes an equip set off the UI thread, then the inventory icon of each
/// of its items on this one (the GPU's: worn_icons.dart).
Future<Map<String, Uint8List>> equipSetInBackground(EquipSetJob job) async =>
    withWornIcons(job, await runInBackground(equipSetSolvedJob, job));

/// [files] (the equip set [job] made) with the inventory icon of each of
/// its items beside it, listed in its `equip.json` (worn_icons.dart), in
/// the set's look.
Future<Map<String, Uint8List>> withWornIcons(
  EquipSetJob job,
  Map<String, Uint8List> files,
) => addWornIcons(files, GraphicsSafety.stage(FacetLook.values[job.$4]));

/// A folder name under [parent] of [fs] not used yet: [name], else
/// `[name] 2`...
Future<String> freeEquipFolder(LockerFs fs, String parent, String name) async {
  final taken = {for (final e in await fs.list(parent)) e.name.toLowerCase()};
  var n = name;
  for (var i = 2; taken.contains(n.toLowerCase()); i++) {
    n = '$name $i';
  }
  return parent.isEmpty ? n : '$parent/$n';
}

/// The folder an equip set of [name] goes in: `<name> equip`.
String equipFolderName(String name) =>
    '${Exports.fileName(name, 'Character')} equip';

/// Writes [files] into a new folder for [name]'s equip set under
/// [parent] of [fs]; the folder (under the [LockerFs]'s root).
Future<String> writeEquipSet(
  LockerFs fs, {
  required String parent,
  required String name,
  required Map<String, Uint8List> files,
}) async {
  final folder = await freeEquipFolder(fs, parent, equipFolderName(name));
  // (The list file last: a set with one is whole.)
  for (final e in files.entries) {
    if (e.key == equipSetFile) continue;
    await fs.write('$folder/${e.key}', e.value);
  }
  await fs.write('$folder/$equipSetFile', files[equipSetFile]!);
  return folder;
}

/// Where an equip set is written: Windows/Linux Documents/Character
/// Creator; Android the Locker's folder (Equip sets).
Future<({LockerFs fs, String parent, String shown})> defaultEquipPlace(
  AssetLocker locker,
) async {
  if (Platform.isAndroid) {
    return (
      fs: locker.fs,
      parent: 'Equip sets',
      shown: '${AssetLocker.folderName}/Equip sets',
    );
  }
  return (
    fs: IoLockerFs(await Exports.folder()),
    parent: '',
    shown: 'Documents/${Exports.folderName}',
  );
}

/// Opens the equip set page for [player]; files are made in [look], the
/// bare body with the face pictures [faceSets] ([FaceSets.toJson]) asks
/// for.
Future<void> openEquipSet(
  BuildContext context, {
  required CharacterDesign player,
  required FacetLook look,
  Map<String, Object?>? faceSets,
}) {
  final locker = Shell.of(context).locker;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => Theme(
        data: Cc.theme(),
        child: PadScope(
          child: EquipSetPage(
            locker: locker,
            player: player,
            look: look,
            faceSets: faceSets,
          ),
        ),
      ),
    ),
  );
}

/// Tick the saved characters whose clothes become items for [player],
/// choose its underclothes, and one button writes the set.
class EquipSetPage extends StatefulWidget {
  const EquipSetPage({
    super.key,
    required this.locker,
    required this.player,
    required this.look,
    this.faceSets,
    this.place,
    this.make = equipSetInBackground,
  });

  final AssetLocker locker;
  final CharacterDesign player;
  final FacetLook look;

  /// The bare body's face pictures ([FaceSets.toJson]; null: standard).
  final Map<String, Object?>? faceSets;

  /// Where sets go (null: [defaultEquipPlace]).
  final Future<({LockerFs fs, String parent, String shown})> Function()? place;

  /// Builds the set's files (tests: on this thread).
  final Future<Map<String, Uint8List>> Function(EquipSetJob job) make;

  @override
  State<EquipSetPage> createState() => EquipSetPageState();
}

class EquipSetPageState extends State<EquipSetPage> {
  /// The Locker's saved characters (null: reading).
  List<AssetInfo>? saved;
  Object? _error;
  final picked = <String>{};
  late Underclothes under =
      Underclothes.worn(widget.player) ?? Underclothes.boxerShorts;
  bool busy = false;
  String? done;

  @override
  void initState() {
    super.initState();
    reload();
  }

  /// Reads the Locker's characters again.
  Future<void> reload() async {
    final locker = widget.locker;
    if (!locker.ready) {
      setState(() => saved = null);
      return;
    }
    try {
      final all = await locker.list(type: AssetType.preset);
      if (mounted) {
        setState(
          () => saved = [
            for (final a in all)
              if (packKindOf(a) == 'character') a,
          ],
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _toggle(String id) => setState(() {
    if (!picked.remove(id)) picked.add(id);
    done = null;
  });

  void _stepUnder() => setState(() {
    under = Underclothes.values[(under.index + 1) % Underclothes.values.length];
    done = null;
  });

  /// Makes the set and writes it.
  Future<void> make() async {
    if (busy) return;
    setState(() {
      busy = true;
      done = null;
    });
    try {
      final outfits = <Map<String, Object?>>[];
      for (final a in saved ?? const <AssetInfo>[]) {
        if (!picked.contains(a.id)) continue;
        final bytes = await widget.locker.read(a);
        if (bytes != null) outfits.add(characterFromBytes(bytes).toJson());
      }
      final files = await widget.make((
        widget.player.toJson(),
        outfits,
        under.index,
        widget.look.index,
        widget.faceSets,
      ));
      final place =
          await (widget.place ?? () => defaultEquipPlace(widget.locker))();
      final folder = await writeEquipSet(
        place.fs,
        parent: place.parent,
        name: widget.player.name,
        files: files,
      );
      final where = place.parent.isEmpty
          ? folder
          : folder.substring(place.parent.length + 1);
      if (mounted) {
        setState(
          () => done = 'Saved ${files.length} files in ${place.shown}/$where',
        );
      }
    } catch (e) {
      if (mounted) setState(() => done = 'Could not make the equip set: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _controls(bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
        child: Text(
          'Player: ${widget.player.name}',
          style: Cc.head(15),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      TextButton.icon(
        onPressed: busy ? null : _stepUnder,
        icon: const Icon(Icons.checkroom_outlined),
        label: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Underclothes: ${under.label}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Text(
          'Look: ${widget.look.label}  ·  ${picked.length} outfits picked',
          style: Cc.label(13, color: Cc.dim),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(8),
        child: FilledButton.icon(
          onPressed: busy ? null : make,
          icon: const Icon(Icons.view_in_ar_outlined),
          label: Text(busy ? 'Making the equip set…' : 'Make equip set'),
        ),
      ),
      if (busy)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: LinearProgressIndicator(),
        ),
      if (done case final d?)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(d, style: Cc.label(13, color: Cc.cyan)),
        ),
      if (wide)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            'The player in its underclothes, and every garment its own '
            'outfit and the outfits ticked here wear, fitted to it, each '
            'its own .glb, with $equipSetFile listing them.',
            style: Cc.label(12, color: Cc.dim),
          ),
        ),
    ],
  );

  Widget _body(bool wide) {
    if (_error case final e?) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          'Could not read the Asset Locker: $e',
          style: Cc.label(15, color: Cc.pink),
        ),
      );
    }
    final list = ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 4),
          child: Text('Outfits from saved characters', style: Cc.head(15)),
        ),
        if (!widget.locker.ready)
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: () async {
                if (await widget.locker.connect()) await reload();
              },
              icon: const Icon(Icons.folder_open_outlined),
              label: const Text('Connect the Asset Locker'),
            ),
          )
        else if (saved == null)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (saved!.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'No saved characters yet: the set has this character\'s own '
              'outfit.',
              style: Cc.label(14, color: Cc.dim),
            ),
          )
        else
          for (final a in saved!)
            CheckboxListTile(
              key: ValueKey('outfit ${a.id}'),
              dense: true,
              value: picked.contains(a.id),
              onChanged: busy ? null : (_) => _toggle(a.id),
              title: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
      ],
    );
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 320,
            child: SingleChildScrollView(child: _controls(true)),
          ),
          VerticalDivider(width: 1, color: Cc.line),
          Expanded(child: list),
        ],
      );
    }
    return Column(
      children: [
        _controls(false),
        Divider(height: 1, color: Cc.line),
        Expanded(child: list),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Cc.night,
    appBar: AppBar(
      title: const Text('Equip set'),
      toolbarHeight: MediaQuery.sizeOf(context).height < 520 ? 40 : null,
    ),
    body: LayoutBuilder(builder: (context, box) => _body(box.maxWidth >= 760)),
  );
}
