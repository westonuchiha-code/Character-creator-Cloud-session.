// The Game pack page: tick what goes in from the Asset Locker's saved
// characters, weapons, rides, rooms, items, vehicles and cars, name the
// pack, and one button writes it (game_pack.dart). Windows and Linux:
// Documents/Character Creator/<name>; Android: the Asset Locker's folder,
// Game packs/<name> (the folder the app was given; its own Documents
// can't be reached by a game).
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:game_ui_kit/game_ui_kit.dart' show racingStyles, uiThemes;
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadKind;

import '../exports.dart';
import '../pad_core.dart' show PadScope;
import '../render.dart' show chosenFaceSets;
import '../text_entry.dart';
import '../theme.dart';
import 'game_pack.dart';
import 'pack_extras.dart';
import 'place_export.dart';

/// Opens the Game pack page; files are made in [look] (the look set now).
Future<void> openGamePack(
  BuildContext context, {
  required FacetLook look,
  PadKind? pad,
}) {
  final services = Shell.of(context);
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => Theme(
        data: Cc.theme(),
        child: PadScope(
          child: GamePackPage(
            locker: services.locker,
            look: look,
            pad: pad,
            faceSets: chosenFaceSets(services.settings),
          ),
        ),
      ),
    ),
  );
}

/// Where a pack is written: a folder and the parent in it, and how to
/// name that place to the person.
typedef PackPlace = ({LockerFs fs, String parent, String shown});

/// Windows/Linux: Documents/Character Creator; Android: the Locker's
/// folder ([androidFolder] in it: Game packs).
Future<PackPlace> defaultPackPlace(
  AssetLocker locker, {
  String androidFolder = 'Game packs',
}) async {
  if (Platform.isAndroid) {
    return (
      fs: locker.fs,
      parent: androidFolder,
      shown: '${AssetLocker.folderName}/$androidFolder',
    );
  }
  return (
    fs: IoLockerFs(await Exports.folder()),
    parent: '',
    shown: 'Documents/${Exports.folderName}',
  );
}

class GamePackPage extends StatefulWidget {
  const GamePackPage({
    super.key,
    required this.locker,
    required this.look,
    this.pad,
    this.place,
    this.faceSets,
  });

  final AssetLocker locker;
  final FacetLook look;
  final PadKind? pad;

  /// Where packs go (null: [defaultPackPlace]).
  final Future<PackPlace> Function()? place;

  /// The face pictures the characters packed carry (the Save menu's
  /// "Faces in .glb": [chosenFaceSets]; null: the standard ones).
  final Map<String, Object?>? faceSets;

  @override
  State<GamePackPage> createState() => GamePackPageState();
}

class GamePackPageState extends State<GamePackPage> {
  /// The Locker's designs a pack takes, by pack kind (null: reading).
  Map<String, List<AssetInfo>>? things;
  Object? _error;
  final picked = <String>{};

  /// Also: every effect and emote of the library; a portrait set for
  /// each character packed.
  bool withEffects = false, withPortraits = false;

  /// Also: the inventory icon of each weapon and item packed.
  bool withIcons = true;

  /// Also: our own pixel fonts.
  bool withFonts = false;

  /// Each car packed with its feelings and moves (a game that only drives
  /// them does without).
  bool withCarActs = false;

  /// What [picked] holds for the Game UI pieces in theme [id], and for
  /// the racing HUD in style [id].
  static String uiThemeId(String id) => 'ui:$id';
  static String uiStyleId(String id) => 'hud:$id';
  static String uiTouchId(String id) => 'touch:$id';

  /// Whether there is anything to pack.
  bool get anything => picked.isNotEmpty || withEffects || withFonts;
  String name = 'Game pack';
  (int, int)? _progress;
  String? _done;
  final _thumbs = <String, Future<Uint8List?>>{};

  bool get busy => _progress != null;

  /// What [picked] holds for an equip set of the saved character [id].
  static String equipId(String id) => 'equip:$id';

  /// What [picked] holds for the whole place called [name].
  static String placeId(String name) => 'place:$name';

  /// The whole places a pack can take.
  final places = readyPlaces;

  @override
  void initState() {
    super.initState();
    reload();
  }

  /// Reads the Locker's designs again.
  Future<void> reload() async {
    final locker = widget.locker;
    if (!locker.ready) {
      setState(() => things = null);
      return;
    }
    try {
      final all = await locker.list(type: AssetType.preset);
      final by = <String, List<AssetInfo>>{
        for (final (k, _, _) in packKinds) k: [],
      };
      for (final a in all) {
        if (packKindOf(a) case final k?) by[k]!.add(a);
      }
      if (mounted) setState(() => things = by);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _connect() async {
    if (await widget.locker.connect()) await reload();
  }

  Future<void> _rename() async {
    final s = await askText(
      context,
      title: 'Pack name',
      initial: name,
      maxLength: 40,
      pad: widget.pad,
    );
    if (s != null && s.trim().isNotEmpty) setState(() => name = s.trim());
  }

  void _toggle(String id) => setState(() {
    if (!picked.remove(id)) picked.add(id);
    _done = null;
  });

  void _all(String kind, bool on) => setState(() {
    for (final a in things?[kind] ?? const <AssetInfo>[]) {
      on ? picked.add(a.id) : picked.remove(a.id);
    }
    _done = null;
  });

  void _tick(List<String> ids, bool on) => setState(() {
    on ? picked.addAll(ids) : picked.removeAll(ids);
    _done = null;
  });

  /// Writes the pack: each picked thing's files, then the list file.
  Future<void> make() async {
    final all = things;
    if (busy || all == null || !anything) return;
    setState(() {
      _progress = (0, picked.length);
      _done = null;
    });
    try {
      final sources = <PackSource>[];
      final sets = <PackSource>[];
      for (final (kind, _, _) in packKinds) {
        for (final a in all[kind]!) {
          final thing = picked.contains(a.id);
          final set = kind == 'character' && picked.contains(equipId(a.id));
          if (!thing && !set) continue;
          final bytes = await widget.locker.read(a);
          if (bytes == null) continue;
          final s = (name: a.name, kind: kind, design: bytes);
          if (thing) sources.add(s);
          if (set) sets.add(s);
        }
      }
      final place =
          await (widget.place ?? () => defaultPackPlace(widget.locker))();
      final r = await writeGamePack(
        place.fs,
        parent: place.parent,
        name: name,
        things: sources,
        equipSets: sets,
        effects: withEffects
            ? [for (final (n, _) in allPackEffects()) n]
            : const [],
        places: [
          for (final b in places)
            if (picked.contains(placeId(b.name))) b,
        ],
        // (with every effect: the energy attacks' pieces too)
        energy: withEffects,
        fonts: withFonts,
        carActs: withCarActs,
        uiThemes: [
          for (final t in uiThemes)
            if (picked.contains(uiThemeId(t.id))) t.id,
        ],
        uiStyles: [
          for (final h in racingStyles)
            if (picked.contains(uiStyleId(h.id))) h.id,
        ],
        uiTouch: [
          for (final h in racingStyles)
            if (picked.contains(uiTouchId(h.id))) h.id,
        ],
        portraits: withPortraits
            ? (c) => packPortraitsOf(c.design, widget.look)
            : null,
        icons: withIcons
            ? (kind, design) => packIconOf(kind, design, widget.look)
            : null,
        look: widget.look,
        faceSets: widget.faceSets,
        onProgress: (d, n) {
          if (mounted) setState(() => _progress = (d, n));
        },
      );
      final where = place.parent.isEmpty
          ? r.folder
          : r.folder.substring(place.parent.length + 1);
      final msg =
          'Packed ${r.packed} in ${place.shown}/$where'
          '${r.failed.isEmpty ? '' : '. Could not make: ${r.failed.join(', ')}'}';
      if (mounted) setState(() => _done = msg);
    } catch (e) {
      if (mounted) setState(() => _done = 'Could not write the pack: $e');
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  // ------------------------------------------------------------ building

  Widget _controls(bool wide) {
    final p = _progress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton.icon(
          onPressed: busy ? null : _rename,
          icon: const Icon(Icons.edit_outlined),
          label: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Name: $name',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Text(
            'Look: ${widget.look.label}  ·  ${picked.length} picked',
            style: Cc.label(13, color: Cc.dim),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: FilledButton.icon(
            onPressed: busy || !anything ? null : make,
            icon: const Icon(Icons.inventory_2_outlined),
            label: Text(
              p == null ? 'Make game pack' : 'Packing ${p.$1 + 1} of ${p.$2}…',
            ),
          ),
        ),
        if (p != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: LinearProgressIndicator(
              value: p.$2 == 0 ? null : p.$1 / p.$2,
            ),
          ),
        if (_done case final d?)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(d, style: Cc.label(13, color: Cc.cyan)),
          ),
        if (wide)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Each thing is written as its creator\'s Export menu writes '
              'it (.glb and sidecars), with $packListFile listing '
              'everything in the folder.',
              style: Cc.label(12, color: Cc.dim),
            ),
          ),
      ],
    );
  }

  Widget _thumb(AssetInfo a) {
    if (!a.hasThumbnail) {
      return const SizedBox.square(
        dimension: 40,
        child: Icon(Icons.view_in_ar),
      );
    }
    final f = _thumbs[a.id] ??= widget.locker.thumbnail(a);
    return SizedBox.square(
      dimension: 40,
      child: FutureBuilder<Uint8List?>(
        future: f,
        builder: (context, s) => s.data == null
            ? const Icon(Icons.view_in_ar)
            : Image.memory(
                s.data!,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.none,
              ),
      ),
    );
  }

  List<Widget> _list() {
    final all = things!;
    final characters = all['character']!;
    final dressed = characters.where(hasEquipSet).toList();
    return [
      // Beside the designs: what no Locker design holds, and the pictures.
      CheckboxListTile(
        key: const ValueKey('pack effects'),
        dense: true,
        value: withEffects,
        onChanged: busy ? null : (v) => setState(() => withEffects = v!),
        title: const Text('Every effect and emote (flipbook sheets)'),
      ),
      CheckboxListTile(
        key: const ValueKey('pack fonts'),
        dense: true,
        value: withFonts,
        onChanged: busy ? null : (v) => setState(() => withFonts = v!),
        title: const Text('Our fonts (8: .ttf and glyph sheets)'),
      ),
      if (characters.isNotEmpty)
        CheckboxListTile(
          key: const ValueKey('pack portraits'),
          dense: true,
          value: withPortraits,
          onChanged: busy ? null : (v) => setState(() => withPortraits = v!),
          title: const Text('Portraits of each character packed'),
        ),
      if (characters.isNotEmpty ||
          all['weapon']!.isNotEmpty ||
          all['item']!.isNotEmpty)
        CheckboxListTile(
          key: const ValueKey('pack icons'),
          dense: true,
          value: withIcons,
          onChanged: busy ? null : (v) => setState(() => withIcons = v!),
          title: const Text('Inventory icons of each weapon and item packed'),
        ),
      if (all['car']!.isNotEmpty)
        CheckboxListTile(
          key: const ValueKey('pack car acts'),
          dense: true,
          value: withCarActs,
          onChanged: busy ? null : (v) => setState(() => withCarActs = v!),
          title: const Text('Feelings and moves of each car packed'),
        ),
      for (final (kind, label, _) in packKinds)
        if (all[kind]!.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '$label (${all[kind]!.length})',
                    style: Cc.head(15),
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : () => _all(kind, true),
                  child: const Text('All'),
                ),
                TextButton(
                  onPressed: busy ? null : () => _all(kind, false),
                  child: const Text('None'),
                ),
              ],
            ),
          ),
          for (final a in all[kind]!)
            CheckboxListTile(
              key: ValueKey('pack ${a.id}'),
              dense: true,
              value: picked.contains(a.id),
              onChanged: busy ? null : (_) => _toggle(a.id),
              secondary: _thumb(a),
              title: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
      // Whole places: a building or a dungeon, every room of it and the
      // file that says which room joins which.
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 0),
        child: Text('Whole places (${places.length})', style: Cc.head(15)),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
        child: Text(
          'Each: every room of the building or dungeon and the file that '
          'says which door leads to which room.',
          style: Cc.label(12, color: Cc.dim),
        ),
      ),
      for (final b in places)
        CheckboxListTile(
          key: ValueKey('pack place ${b.name}'),
          dense: true,
          value: picked.contains(placeId(b.name)),
          onChanged: busy ? null : (_) => _toggle(placeId(b.name)),
          secondary: SizedBox.square(
            dimension: 40,
            child: Icon(
              b.dungeon == null ? Icons.apartment : Icons.terrain_outlined,
            ),
          ),
          title: Text(
            '${b.name} (${b.rooms.length} rooms)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      // The Game UI kit, a theme and a racing HUD style at a time (the
      // whole kit is 44 MB, nearly all of it the racing HUD).
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 0),
        child: Text(
          'Game UI (${uiThemes.length + racingStyles.length * 2})',
          style: Cc.head(15),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
        child: Text(
          'Menu and battle pieces (arrows, cursors, buttons, prompts, '
          'numbers, icons, windows, bars) in each theme ticked, and the '
          'racing HUD in each style ticked. Touch controls (steering, '
          'gas, thumb stick, buttons) come with a racing HUD style, or '
          'alone.',
          style: Cc.label(12, color: Cc.dim),
        ),
      ),
      // (All the themes, all the styles, at one tick each.)
      for (final (key, label, ids) in [
        (
          'rpg',
          'RPG menus and battle screens, every theme',
          [for (final t in uiThemes) uiThemeId(t.id)],
        ),
        (
          'racing',
          'Racing HUD, every style (about 43 MB)',
          [for (final h in racingStyles) uiStyleId(h.id)],
        ),
        (
          'touch',
          'Touch controls for a phone, every style (about 18 MB)',
          [for (final h in racingStyles) uiTouchId(h.id)],
        ),
      ])
        CheckboxListTile(
          key: ValueKey('pack ui $key'),
          dense: true,
          value: picked.containsAll(ids),
          onChanged: busy ? null : (on) => _tick(ids, on!),
          secondary: const SizedBox.square(
            dimension: 40,
            child: Icon(Icons.done_all),
          ),
          title: Text(label),
        ),
      for (final t in uiThemes)
        CheckboxListTile(
          key: ValueKey('pack ui ${t.id}'),
          dense: true,
          value: picked.contains(uiThemeId(t.id)),
          onChanged: busy ? null : (_) => _toggle(uiThemeId(t.id)),
          secondary: const SizedBox.square(
            dimension: 40,
            child: Icon(Icons.grid_view),
          ),
          title: Text('Game UI: ${t.name} theme'),
        ),
      for (final h in racingStyles)
        CheckboxListTile(
          key: ValueKey('pack hud ${h.id}'),
          dense: true,
          value: picked.contains(uiStyleId(h.id)),
          onChanged: busy ? null : (_) => _toggle(uiStyleId(h.id)),
          secondary: const SizedBox.square(
            dimension: 40,
            child: Icon(Icons.speed_outlined),
          ),
          title: Text('Racing HUD: ${h.name}'),
        ),
      for (final h in racingStyles)
        CheckboxListTile(
          key: ValueKey('pack touch ${h.id}'),
          dense: true,
          value: picked.contains(uiTouchId(h.id)),
          onChanged: busy ? null : (_) => _toggle(uiTouchId(h.id)),
          secondary: const SizedBox.square(
            dimension: 40,
            child: Icon(Icons.touch_app_outlined),
          ),
          title: Text('Touch controls: ${h.name}'),
        ),
      // An equip set per player character ticked: its bare body and the
      // clothes of every character packed (and its own), fitted to it.
      if (dressed.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 0),
          child: Text('Equip sets (${dressed.length})', style: Cc.head(15)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
          child: Text(
            'Each: the character in its underclothes, and the clothes of '
            'every character packed above (and its own) fitted to it.',
            style: Cc.label(12, color: Cc.dim),
          ),
        ),
        for (final a in dressed)
          CheckboxListTile(
            key: ValueKey('pack equip ${a.id}'),
            dense: true,
            value: picked.contains(equipId(a.id)),
            onChanged: busy ? null : (_) => _toggle(equipId(a.id)),
            secondary: _thumb(a),
            title: Text(
              '${a.name} equip set',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    ];
  }

  Widget _body(bool wide) {
    if (!widget.locker.ready) {
      return Center(
        child: FilledButton.icon(
          onPressed: _connect,
          icon: const Icon(Icons.folder_open_outlined),
          label: const Text('Connect the Asset Locker'),
        ),
      );
    }
    if (_error case final e?) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          'Could not read the Asset Locker: $e',
          style: Cc.label(15, color: Cc.pink),
        ),
      );
    }
    final all = things;
    if (all == null) return const Center(child: CircularProgressIndicator());
    // (Nothing saved yet: the places and the tick boxes still pack.)
    final none = all.values.every((l) => l.isEmpty);
    final list = ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        if (none)
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              'Nothing saved in the Asset Locker yet: save characters, '
              'weapons, rides, rooms, items, vehicles or cars from their '
              'creators to pack them too.',
              style: Cc.label(15, color: Cc.dim),
            ),
          ),
        ..._list(),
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
      title: const Text('Game pack'),
      toolbarHeight: MediaQuery.sizeOf(context).height < 520 ? 40 : null,
    ),
    body: LayoutBuilder(builder: (context, box) => _body(box.maxWidth >= 760)),
  );
}
