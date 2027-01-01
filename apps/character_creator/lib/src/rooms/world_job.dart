/// Exports a big outdoor area as a world's folder of tiles
/// (packages/room_kit/WORLD_FORMAT.md) in the background: the page stays
/// live, it can be stopped, and what was finished stays finished.
///
/// The tiles are shared out a far block (4 by 4 tiles) at a time between
/// a few isolates, each writing its files itself; a last run joins the
/// map. Two notes are left in the folder's `work/` (the exporter's own; a
/// game does not need it): how the world there was exported
/// ([worldNoteFile], its design among it) and which tiles are still to
/// do ([worldLeftFile]). So the next export into the same folder writes
/// only the tiles that were changed since ([worldTilesChanged]) and those
/// a stopped one left.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:app_shell/app_shell.dart' show LockerFs, runInBackground;
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:room_kit/room_kit.dart';

/// How the world in a folder was exported, and its tiles still to do.
const worldNoteFile = 'work/export.json', worldLeftFile = 'work/left.json';

/// The files written that a phone's shared folder has not got yet.
const _writtenFile = 'work/written.txt';

/// While it is there, every isolate stops at its next step.
const _stopFile = 'work/stop';

/// The build that exports: another one's tiles may not be the same, so
/// they are written again.
const _build = String.fromEnvironment('BUILD_SHA', defaultValue: 'local');

/// What to export, and how.
class WorldOrder {
  const WorldOrder(
    this.design, {
    required this.folder,
    required this.name,
    this.tileSize = worldTileSize,
    this.look = FacetLook.ps1,
    this.times = const [],
    this.everything = false,
  });
  final RoomDesign design;

  /// The world's folder on this device, and its files' name.
  final String folder, name;
  final int tileSize;
  final FacetLook look;

  /// The other times of day to write ([worldTimeNames]).
  final List<String> times;

  /// Every tile, changed or not.
  final bool everything;

  WorldGrid get grid =>
      WorldGrid(design.widthM, design.depthM, tileSize.toDouble());

  Map<String, Object?> get _note => {
    'build': _build,
    'name': name,
    'tileSize': tileSize,
    'look': look.name,
    'times': times,
    'design': design.toJson(),
  };
}

/// The other times of day [d] can be exported at: their names in the
/// map file (`dusk`, `dusk.lightsoff`) and what to call them. None when
/// it is set to no time.
List<(String, String)> worldTimeNames(RoomDesign d) {
  final looks = timeOfDayJson(d)?['looks'];
  return [
    if (looks is List)
      for (final l in looks.cast<Map<String, Object?>>())
        if (DayTime.values.asNameMap()[l['name']] case final t?) ...[
          if (l['file'] case final String s when s.isNotEmpty)
            (t.name, t.label),
          if (l['fileLightsOff'] case final String s when s.isNotEmpty)
            ('${t.name}.lightsoff', '${t.label}, lights off'),
        ],
  ];
}

/// What an export would do: the tiles it writes of how many there are,
/// and whether the folder has a world in it already.
typedef WorldPlan = ({Set<String> tiles, int of, bool there});

/// Works out [o]'s plan (reads the folder; top-level, for another
/// isolate).
WorldPlan worldPlanJob(WorldOrder o) {
  final grid = o.grid;
  final all = {for (var i = 0; i < grid.count; i++) grid.id(i)};
  Object? read(String path) {
    final f = File(p.join(o.folder, path));
    try {
      return f.existsSync() ? jsonDecode(f.readAsStringSync()) : null;
    } on FormatException {
      return null;
    }
  }

  final note = read(worldNoteFile), left = read(worldLeftFile);
  if (note is! Map || left is! List) {
    return (tiles: all, of: all.length, there: false);
  }
  final now = o._note;
  final was = RoomDesign.fromJson(note['design']);
  final same = const [
    'build',
    'name',
    'tileSize',
    'look',
    'times',
  ].every((k) => jsonEncode(note[k]) == jsonEncode(now[k]));
  if (o.everything || !same || was == null) {
    return (tiles: all, of: all.length, there: true);
  }
  // (Read back as the note was: a saved design is what is compared.)
  final changed = worldTilesChanged(
    was,
    RoomDesign.fromJson(jsonDecode(jsonEncode(now['design'])))!,
    tileSize: o.tileSize,
  );
  if (changed == null) return (tiles: all, of: all.length, there: true);
  final tiles = {
    ...changed,
    for (final id in left)
      if (all.contains(id)) id! as String,
  };
  return (tiles: tiles, of: all.length, there: true);
}

/// One export under way (or done): listen to it for its progress.
class WorldJob extends ChangeNotifier {
  WorldJob(this.order, {this.copyTo, int? helpers})
    : helpers = helpers ?? _helpers;
  final WorldOrder order;

  /// Where the finished files go too, and the folder there: a phone's
  /// shared folder, which the exporter cannot write to itself.
  final (LockerFs, String)? copyTo;

  /// How many tiles are made at once.
  final int helpers;

  // (Each holds a tile's build, so a phone does one at a time, and one
  // core stays free for the page.)
  static int get _helpers =>
      Platform.isAndroid ? 1 : (Platform.numberOfProcessors - 1).clamp(1, 3);

  /// The export under way, if any: only one at a time.
  static WorldJob? get running => _running;
  static WorldJob? _running;

  /// The tiles written so far, and to write.
  int done = 0, total = 0;

  /// What it is doing.
  String doing = 'Looking for what changed';

  bool finished = false, stopping = false, stopped = false;

  /// What went wrong (null: nothing).
  String? error;

  /// 0..1 (null: not known yet).
  double? get fraction => total == 0 ? null : done / total;

  final _isolates = <Isolate>[];
  final _ports = <ReceivePort>[];

  String _path(String file) => p.join(order.folder, file);

  void _say(String s) {
    doing = s;
    notifyListeners();
  }

  /// Stops it at the next step; the tiles finished stay, and the next
  /// export goes on from there.
  void stop() {
    if (finished || stopping) return;
    stopping = true;
    try {
      File(_path(_stopFile))
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('');
    } on FileSystemException {
      // (No folder to write in: it has failed already.)
    }
    _say('Stopping after this step');
  }

  /// Runs it to its end (never throws: [error] says).
  Future<void> run() async {
    if (_running != null) throw StateError('an export is under way');
    _running = this;
    try {
      await _run();
    } on _Stopped {
      stopped = true;
    } on Object catch (e) {
      error = e is FileSystemException
          ? '${e.message}${e.osError == null ? '' : ': ${e.osError!.message}'}'
          : '$e';
    } finally {
      for (final i in _isolates) {
        i.kill();
      }
      for (final p in _ports) {
        p.close();
      }
      final f = File(_path(_stopFile));
      if (f.existsSync()) f.deleteSync();
      _running = null;
      finished = true;
      notifyListeners();
    }
  }

  Future<void> _run() async {
    final stop = File(_path(_stopFile));
    if (stop.existsSync()) stop.deleteSync();
    final plan = await runInBackground(worldPlanJob, order);
    if (stopping) throw const _Stopped();
    final left = {...plan.tiles};
    total = left.length;
    // (What is to be done is written down before anything is changed: an
    // export that dies half way is finished by the next.)
    final work = Directory(_path('work'))..createSync(recursive: true);
    void keepLeft() => _whole(
      p.join(work.parent.path, worldLeftFile),
      utf8.encode(jsonEncode([...left])),
    );
    keepLeft();
    final note = await runInBackground(_noteBytes, order);
    _whole(_path(worldNoteFile), note);

    if (left.isNotEmpty) {
      final grid = order.grid;
      final blocks = farBlockGrid(grid);
      // A run each: a big area's far blocks, or the whole of an area up
      // to 100 m (built whole whatever is asked of it).
      final runs = <((int, int)?, Set<String>)>[];
      if (order.design.limits.big) {
        final of = <int, Set<String>>{};
        for (var i = 0; i < grid.count; i++) {
          final id = grid.id(i);
          if (!left.contains(id)) continue;
          final b = blocks.index(
            grid.columnOf(i) ~/ farBlockTiles,
            grid.rowOf(i) ~/ farBlockTiles,
          );
          (of[b] ??= {}).add(id);
        }
        for (final e in of.entries) {
          runs.add(((e.key + 1, blocks.count), e.value));
        }
      } else {
        runs.add((null, left.toSet()));
      }
      _say('Making the tiles');
      final next = runs.iterator;
      Future<void> helper() async {
        final h = await _Helper.start(this);
        while (!stopping && error == null && next.moveNext()) {
          final (part, only) = next.current;
          await h.export(part, only, (id) {
            if (!left.remove(id)) return;
            done++;
            keepLeft();
            notifyListeners();
          });
        }
      }

      await Future.wait([
        for (var i = 0; i < math.min(helpers, runs.length); i++) helper(),
      ], eagerError: true);
      if (stopping) throw const _Stopped();
    }
    _say('Writing the map');
    final files = await (await _Helper.start(this)).join();
    if (copyTo case (final fs, final to)) await _copy(fs, to, files);
  }

  /// Copies what a phone's shared folder has not got, and takes away
  /// what the world no longer has.
  Future<void> _copy(LockerFs fs, String to, Set<String> files) async {
    _say('Copying to the shared folder');
    final written = File(_path(_writtenFile));
    final fresh = written.existsSync()
        ? written.readAsLinesSync().toSet()
        : const <String>{};
    final sizes = <String, int>{};
    for (final dir in ['', ..._worldFolders]) {
      for (final e in await fs.list(dir.isEmpty ? to : '$to/$dir')) {
        if (!e.isDir) sizes[dir.isEmpty ? e.name : '$dir/${e.name}'] = e.size;
      }
    }
    final send = [
      for (final f in files)
        if (fresh.contains(f) || sizes[f] != File(_path(f)).lengthSync()) f,
    ];
    for (final (i, f) in send.indexed) {
      if (stopping) throw const _Stopped();
      if (i % 10 == 0) _say('Copying file ${i + 1} of ${send.length}');
      await fs.write('$to/$f', await File(_path(f)).readAsBytes());
    }
    for (final f in sizes.keys) {
      if (_ours(f) && !files.contains(f)) await fs.delete('$to/$f');
    }
    if (written.existsSync()) written.deleteSync();
  }
}

class _Stopped implements Exception {
  const _Stopped();
}

List<int> _noteBytes(WorldOrder o) => utf8.encode(jsonEncode(o._note));

/// The folders of a world's files a game loads.
const _worldFolders = ['tiles', 'far', 'pictures'];

/// Whether [file] is one the exporter writes for a world (what may be
/// taken away when the map no longer names it).
bool _ours(String file) => RegExp(
  r'^(tiles/\d+_\d+\.[a-z.]*glb|far/\d+_\d+\.[a-z.]*glb'
  r'|pictures/[0-9a-f]+\.png|(backdrop|sky|pieces)\.[a-z.]*glb)$',
).hasMatch(file);

/// Writes [bytes] at [path] whole or not at all.
void _whole(String path, List<int> bytes) {
  final part = File('$path.part');
  part.parent.createSync(recursive: true);
  part
    ..writeAsBytesSync(bytes)
    ..renameSync(path);
}

/// An isolate that exports runs of tiles for a [WorldJob].
class _Helper {
  _Helper._(this._job, this._to, this._from);
  final WorldJob _job;
  final SendPort _to;
  final Stream<Object?> _from;

  static Future<_Helper> start(WorldJob job) async {
    final port = ReceivePort();
    job._ports.add(port);
    final from = port.asBroadcastStream();
    final first = from.first;
    job._isolates.add(
      await Isolate.spawn(
        worldHelperMain,
        (port.sendPort, job.order, job.copyTo != null),
        debugName: 'world export',
        onError: port.sendPort,
        onExit: port.sendPort,
      ),
    );
    return _Helper._(job, await first as SendPort, from);
  }

  Future<Object?> _ask(Object what, void Function(String id)? tile) async {
    _to.send(what);
    await for (final m in _from) {
      switch (m) {
        case ('tile', final String id):
          tile?.call(id);
        case ('doing', final String s):
          if (!_job.stopping) _job._say(s);
        case ('done', final Object? answer):
          return answer;
        case ('stopped', _):
          throw const _Stopped();
        case ('error', final String e):
          throw StateError(e);
        case null:
          throw StateError('the exporter ended early (out of memory?)');
        case [final Object e, ...]:
          throw StateError('$e');
      }
    }
    throw StateError('the exporter ended early');
  }

  Future<void> export(
    (int, int)? part,
    Set<String> only,
    void Function(String id) tile,
  ) => _ask((part, only), tile);

  /// The map, from what the runs left; every file the world has.
  Future<Set<String>> join() async =>
      (await _ask('join', null))! as Set<String>;
}

/// The isolate's own side.
void worldHelperMain((SendPort, WorldOrder, bool) start) {
  final (back, order, listed) = start;
  final inbox = ReceivePort();
  back.send(inbox.sendPort);
  final stop = File(p.join(order.folder, _stopFile));
  final written = File(p.join(order.folder, _writtenFile));

  void write(String path, Uint8List bytes) {
    final to = p.join(order.folder, path);
    if (listed && !path.startsWith('work/')) {
      written.writeAsStringSync('$path\n', mode: FileMode.append);
    }
    // (Two helpers may write the same picture: each its own way there.)
    final part = File('$to.${Isolate.current.hashCode}.part');
    part.parent.createSync(recursive: true);
    part
      ..writeAsBytesSync(bytes)
      ..renameSync(to);
  }

  Map<String, Object?> export({
    (int, int)? part,
    Set<String>? only,
    bool join = false,
    void Function(String)? progress,
  }) => exportRoomWorld(
    order.design,
    name: order.name,
    tileSize: order.tileSize,
    look: order.look,
    times: order.times,
    part: part,
    only: only,
    join: join,
    progress: progress,
    write: write,
    read: (path) => File(p.join(order.folder, path)).readAsBytesSync(),
  );

  final step = RegExp(r'^tile (\d+_\d+)');
  inbox.listen((m) {
    try {
      if (m == 'join') {
        final map = export(join: true);
        back.send(('done', _tidy(order, map)));
        return;
      }
      final ((int, int)? part, Set<String> only) =
          m as ((int, int)?, Set<String>);
      String? at;
      export(
        // (An area up to 100 m has its map written by the joining run
        // too: a part of one is all of it.)
        part: part ?? (1, 1),
        only: only,
        progress: (doing) {
          if (stop.existsSync()) throw const _Stopped();
          final id = step.firstMatch(doing)?[1];
          // (A big area's tile is finished when the next begins; the
          // last, and a small area's, when the run is.)
          if (part != null && id != null && at != null && id != at) {
            back.send(('tile', at));
          }
          at = id ?? at;
          back.send(('doing', id == null ? _sentence(doing) : 'Tile $id'));
        },
      );
      for (final id in only) {
        back.send(('tile', id));
      }
      back.send(const ('done', null));
    } on _Stopped {
      back.send(const ('stopped', null));
    } on Object catch (e, st) {
      debugPrint('$e\n$st');
      back.send(('error', '$e'));
    }
  });
}

String _sentence(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Takes away what the exporter wrote that [map] no longer names (a tile
/// size or a time of day before, a picture nothing uses); every file the
/// world has.
Set<String> _tidy(WorldOrder o, Map<String, Object?> map) {
  final files = {'${o.name}.world.json', '${o.name}.design.json'};
  void walk(Object? v) {
    if (v is Map) {
      if (v['file'] case final String f) files.add(f);
      v.values.forEach(walk);
    } else if (v is List) {
      v.forEach(walk);
    }
  }

  walk(map);
  for (final n in (map['pictures']! as Map).keys) {
    files.add('pictures/$n');
  }
  for (final dir in ['', ..._worldFolders]) {
    final d = Directory(p.join(o.folder, dir));
    if (!d.existsSync()) continue;
    for (final f in d.listSync().whereType<File>()) {
      final name = p.basename(f.path);
      final path = dir.isEmpty ? name : '$dir/$name';
      if (_ours(path) && !files.contains(path)) f.deleteSync();
    }
  }
  return {
    for (final f in files)
      if (File(p.join(o.folder, f)).existsSync()) f,
  };
}
