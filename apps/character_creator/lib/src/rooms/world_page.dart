// The "Export in tiles" page: a big outdoor area as a world's folder
// (packages/room_kit/WORLD_FORMAT.md) a game loads piece by piece. The
// tile size, the other times of day, where it goes, and whether only what
// was changed is written; the work itself is a WorldJob, which goes on
// when the page is left.
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:room_kit/room_kit.dart';

import '../exports.dart';
import '../pad_core.dart' show PadScope;
import '../theme.dart';
import 'world_job.dart';

/// Where worlds are written: the folder on this device their folders are
/// in, how to name it to the person, and (a phone) the shared folder
/// they are copied to.
typedef WorldPlace = ({
  Directory dir,
  String shown,
  (LockerFs, String)? copyTo,
});

/// Windows/Linux: Documents/Character Creator. Android: the app's own
/// storage, and copied from there into the Asset Locker's folder, Worlds
/// (null: no Locker folder was picked).
Future<WorldPlace?> defaultWorldPlace(AssetLocker locker) async {
  if (Platform.isAndroid) {
    if (!locker.ready && !await locker.connect()) return null;
    final own = await getApplicationSupportDirectory();
    return (
      dir: Directory(p.join(own.path, 'worlds')),
      shown: '${AssetLocker.folderName}/Worlds',
      copyTo: (locker.fs, 'Worlds'),
    );
  }
  return (
    dir: await Exports.folder(),
    shown: 'Documents/${Exports.folderName}',
    copyTo: null,
  );
}

/// The tile sizes offered, metres a side.
const worldTileSizes = [32, 48, 64, 96, 128, 192];

/// Opens the page for [design], its files in [look].
Future<void> openWorldExport(
  BuildContext context, {
  required RoomDesign design,
  required FacetLook look,
  Future<WorldPlace?> Function()? place,
}) {
  final locker = Shell.of(context).locker;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => Theme(
        data: Cc.theme(),
        child: PadScope(
          child: WorldExportPage(
            design: design,
            look: look,
            place: place ?? () => defaultWorldPlace(locker),
          ),
        ),
      ),
    ),
  );
}

class WorldExportPage extends StatefulWidget {
  const WorldExportPage({
    super.key,
    required this.design,
    required this.look,
    required this.place,
  });
  final RoomDesign design;
  final FacetLook look;
  final Future<WorldPlace?> Function() place;

  @override
  State<WorldExportPage> createState() => WorldExportPageState();
}

class WorldExportPageState extends State<WorldExportPage> {
  int tileSize = worldTileSize;
  late final _allTimes = worldTimeNames(widget.design);
  late final times = {for (final (n, _) in _allTimes) n};
  bool everything = false;

  /// The folder it goes into, and those of this name there already.
  String? folder;
  var _there = <String>[];
  WorldPlace? _place;

  WorldPlan? plan;
  String? _trouble;
  int _asked = 0;

  /// The export this page started, or found under way.
  WorldJob? job = WorldJob.running;

  /// The page's main button (Export, or Stop while one runs): it has the
  /// cursor whenever the page comes up or changes over.
  final _main = FocusNode(debugLabel: 'export in tiles');

  void _toMain() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _main.requestFocus();
  });

  late final String _name = Exports.fileName(widget.design.name, 'area');

  @override
  void initState() {
    super.initState();
    job?.addListener(_told);
    _find();
    _toMain();
  }

  @override
  void dispose() {
    _main.dispose();
    job?.removeListener(_told);
    super.dispose();
  }

  void _told() {
    if (!mounted) return;
    setState(() {});
    if (job!.finished) {
      _find();
      _toMain();
    }
  }

  /// Looks at the folders there are.
  Future<void> _find() async {
    try {
      final place = _place ?? await widget.place();
      if (!mounted) return;
      if (place == null) {
        setState(() => _trouble = 'This needs the Asset Locker\'s folder.');
        return;
      }
      _place = place;
      _there = [
        for (var n = 1; n < 100; n++)
          if (File(p.join(place.dir.path, _folderName(n), worldNoteFile))
              .existsSync())
            _folderName(n),
      ];
      folder ??= _there.firstOrNull ?? _free;
      await _plan();
    } on Object catch (e) {
      if (mounted) setState(() => _trouble = 'Could not look there: $e');
    }
  }

  String _folderName(int n) => n == 1 ? '$_name world' : '$_name world $n';

  /// A folder's name that is not there yet.
  String get _free {
    var n = 1;
    while (Directory(p.join(_place!.dir.path, _folderName(n))).existsSync()) {
      n++;
    }
    return _folderName(n);
  }

  WorldOrder get order => WorldOrder(
    widget.design,
    folder: p.join(_place!.dir.path, folder),
    name: _name,
    tileSize: tileSize,
    look: widget.look,
    times: [
      for (final (n, _) in _allTimes)
        if (times.contains(n)) n,
    ],
    everything: everything,
  );

  /// Works out how much there is to write, off this thread.
  Future<void> _plan() async {
    final mine = ++_asked;
    setState(() => plan = null);
    if (WorldJob.running != null) return;
    final got = await runInBackground(worldPlanJob, order);
    if (mounted && mine == _asked) setState(() => plan = got);
  }

  void _set(VoidCallback change) {
    setState(change);
    if (_place != null) _plan();
  }

  void start() {
    final place = _place;
    if (place == null || WorldJob.running != null) return;
    job?.removeListener(_told);
    final j = WorldJob(
      order,
      copyTo: switch (place.copyTo) {
        (final fs, final to) => (fs, '$to/$folder'),
        null => null,
      },
    );
    j.addListener(_told);
    setState(() => job = j);
    _toMain();
    j.run();
  }

  @override
  Widget build(BuildContext context) {
    final j = job;
    final busy = j != null && !j.finished;
    return Scaffold(
      backgroundColor: Cc.night,
      appBar: AppBar(
        title: const Text('Export in tiles'),
        toolbarHeight: MediaQuery.sizeOf(context).height < 520 ? 40 : null,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: busy ? _working(j) : _choices(j),
          ),
        ),
      ),
    );
  }

  Widget _line(String s, {Color? colour}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Text(s, style: Cc.label(14, color: colour ?? Cc.dim)),
  );

  List<Widget> _working(WorldJob j) => [
    Text(p.basename(j.order.folder), style: Cc.head(18, color: Cc.amber)),
    _line(
      j.total == 0 ? j.doing : '${j.done} of ${j.total} tiles  ·  ${j.doing}',
      colour: Cc.text,
    ),
    LinearProgressIndicator(
      value: j.done == 0 ? null : j.fraction,
      minHeight: 10,
    ),
    const SizedBox(height: 12),
    FilledButton.icon(
      key: const ValueKey('world stop'),
      focusNode: _main,
      // (Kept pressable while it stops, so the cursor stays on it.)
      onPressed: j.stop,
      icon: const Icon(Icons.stop_circle_outlined),
      label: Text(j.stopping ? 'Stopping…' : 'Stop'),
    ),
    _line(
      'You can leave this page and go on working: it carries on. Stopped, '
      'it keeps the tiles it has finished, and the next export goes on '
      'from there.',
    ),
  ];

  List<Widget> _choices(WorldJob? was) {
    final grid = WorldGrid(
      widget.design.widthM,
      widget.design.depthM,
      tileSize.toDouble(),
    );
    final pl = plan;
    return [
      if (was != null)
        _line(
          was.error != null
              ? 'Could not export: ${was.error}'
              : was.stopped
              ? 'Stopped: ${was.done} of ${was.total} tiles were finished. '
                    'Export again to go on.'
              : 'Saved in ${_place?.shown}/${p.basename(was.order.folder)}'
                    '${was.total == 0 ? ': nothing had changed' : ''}',
          colour: was.error != null ? Cc.pink : Cc.cyan,
        ),
      if (_trouble case final t?) _line(t, colour: Cc.pink),
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: FilledButton.icon(
          key: const ValueKey('world export'),
          focusNode: _main,
          onPressed: pl == null ? () {} : start,
          icon: const Icon(Icons.grid_on),
          label: Text(
            pl == null
                ? 'Looking for what changed…'
                : pl.tiles.isEmpty
                ? 'Export (nothing has changed)'
                : 'Export ${pl.tiles.length} of ${pl.of} tiles',
          ),
        ),
      ),
      Text('Tile size', style: Cc.head(15)),
      Wrap(
        spacing: 6,
        children: [
          for (final s in worldTileSizes)
            ChoiceChip(
              key: ValueKey('world tile $s'),
              label: Text('$s m'),
              selected: tileSize == s,
              onSelected: (_) => _set(() => tileSize = s),
            ),
        ],
      ),
      _line(
        '${grid.columns} by ${grid.rows} tiles. A game loads the tiles '
        'round the player: smaller ones are lighter, bigger ones fewer.',
      ),
      Text('Other times of day', style: Cc.head(15)),
      if (_allTimes.isEmpty)
        _line(
          'None: this area is set to no time of day (Room page, Time of '
          'day).',
        ),
      for (final (n, label) in _allTimes)
        SwitchListTile(
          key: ValueKey('world time $n'),
          dense: true,
          value: times.contains(n),
          onChanged: (on) => _set(() => on ? times.add(n) : times.remove(n)),
          title: Text(label),
        ),
      if (_place != null) ...[
        Text('Folder', style: Cc.head(15)),
        for (final f in {..._there, _free})
          ListTile(
            key: ValueKey('world folder $f'),
            dense: true,
            leading: Icon(
              folder == f
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
            ),
            title: Text(f),
            subtitle: Text(_there.contains(f) ? 'There already' : 'New'),
            onTap: () => _set(() => folder = f),
          ),
      ],
      if (pl?.there ?? false)
        SwitchListTile(
          key: const ValueKey('world changed'),
          dense: true,
          value: !everything,
          onChanged: (on) => _set(() => everything = !on),
          title: const Text('Only what changed since the last export'),
        ),
    ];
  }
}
