/// The game's exported files, read from the app's assets off the UI
/// thread. The last area stays in memory, so another car can be tried in
/// it at once.
library;

import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../exports/asset_catalog.dart';
import '../exports/ui_export.dart' show uiFolder;
import '../exports/world_files.dart';
import '../exports/world_source.dart';
import '../scene/area_view.dart';
import '../scene/car_view.dart';
import '../scene/tyre_smoke.dart';
import '../ui/ui_kit.dart';
import 'world_place.dart';

class GameAssets {
  /// [worldSource]: where the big world's files are read from (by
  /// default the app's own bundled files; tests name a folder).
  GameAssets({AssetBundle? bundle, WorldSource? worldSource})
    : _bundle = bundle ?? rootBundle,
      _worldSource = worldSource == null ? null : Future.value(worldSource);
  final AssetBundle _bundle;
  final Future<WorldSource?>? _worldSource;

  Future<Uint8List> _bytes(String file) async =>
      Uint8List.sublistView(await _bundle.load('$exportsFolder/$file'));

  Future<AssetCatalog>? _catalog;

  /// The areas and cars there are.
  Future<AssetCatalog> catalog() => _catalog ??= () async {
    return AssetCatalog.parse(
      await _bundle.loadString('$exportsFolder/$manifestFile'),
    );
  }();

  Future<UiKit>? _ui;

  /// The screens' pieces (racing HUD, windows, buttons, prompts, fonts),
  /// kept for the whole game. (Failed, it can be asked again.)
  Future<UiKit> ui() =>
      _ui ??= UiKit.load((f) => _bytes('$uiFolder/$f'))
        ..then((_) {}, onError: (Object _) => _ui = null);

  Future<SmokeKit>? _smoke;

  /// The tyres' smoke, kept for every drive.
  Future<SmokeKit> smoke() => _smoke ??= () async {
    final c = await catalog();
    return SmokeKit.load(
      effects: c.effects,
      rigs: c.rigs,
      text: (f) => _bundle.loadString('$exportsFolder/$f'),
      bytes: _bytes,
    );
  }();

  (String, Future<AreaView>)? _area;

  Future<AreaView> area(AssetEntry e) {
    if (_area case (final id, final view) when id == e.id) return view;
    final old = _area?.$2;
    final next = _readArea(e);
    _area = (e.id, next);
    old?.then((v) => v.dispose(), onError: (_) {});
    // (A failed one is not kept: it can be tried again.)
    next.then(
      (_) {},
      onError: (Object _) {
        if (identical(_area?.$2, next)) _area = null;
      },
    );
    return next;
  }

  Future<AreaView> _readArea(AssetEntry e) async {
    final prepared = await runInBackground(prepareArea, (
      e.id,
      await _bytes(e.file),
    ));
    // The skid mark pictures beside the file, by the suffix each set has.
    final skids = <String, Uint8List>{};
    final info = prepared.area.extras['skidMarks'];
    final sets = info is Map ? info['sets'] : null;
    if (sets is Map) {
      final stem = e.file.substring(0, e.file.length - '.glb'.length);
      for (final s in sets.entries) {
        final suffix = (s.value as Map)['suffix'] as String;
        skids[s.key as String] = await _bytes('$stem$suffix');
      }
    }
    return AreaView.build(prepared, skids);
  }

  Future<CarView> car(AssetEntry e) async =>
      carFromBytes(e.id, await _bytes(e.file));

  // ---- the tiled worlds (WORLD_FORMAT.md; the list is `tiledWorlds`
  // in exports/world_source.dart).

  final _worldSources = <String, Future<WorldSource?>>{};

  /// Where tiled world [w]'s files are read from (null: they are not
  /// in this build).
  Future<WorldSource?> worldSource(TiledWorldEntry w) => _sourceOf(w);

  Future<WorldSource?> _sourceOf(TiledWorldEntry w) =>
      _worldSources[w.id] ??= _worldSource != null && w.id == tiledWorlds[0].id
      ? _worldSource
      : _findWorld(w);

  /// The entry of the tiled world [id] (null: [id] is not one).
  static TiledWorldEntry? tiledWorld(String id) =>
      tiledWorlds.where((w) => w.id == id).firstOrNull;

  /// The tiled worlds whose files are in this build, as places to pick.
  Future<List<AssetEntry>> worlds() async => [
    for (final w in tiledWorlds)
      if (await _sourceOf(w) != null)
        AssetEntry(AssetKind.area, w.id, w.name, w.mapFile),
  ];

  /// Opens the tiled world [id] (the first, when left out) for a drive
  /// (the drive lets it go again: `DrivePlace.leave`). [gpu]: it is
  /// drawn by a graphics card.
  Future<WorldPlace> worldPlace({String? id, required bool gpu}) async {
    final w = id == null ? tiledWorlds[0] : tiledWorld(id);
    final source = w == null ? null : await _sourceOf(w);
    if (w == null || source == null) {
      throw const FormatException('The world is not in this build.');
    }
    return WorldPlace.open(
      source,
      w.mapFile,
      gpu: gpu,
      startX: w.startX,
      startZ: w.startZ,
      heading: w.heading,
    );
  }

  /// A world's files are read in the background straight from disk,
  /// tile by tile, while driving. On a PC the app's bundled files are
  /// plain files beside the program. On Android they are inside the
  /// app's package, where only the UI thread can read them (a whole
  /// file at a time): so they are copied out once into the app's cache.
  Future<WorldSource?> _findWorld(TiledWorldEntry w) async {
    final key = '$exportsFolder/${w.folder}';
    final worldMapFile = w.mapFile;
    if (!Platform.isAndroid) {
      final folder = Directory.fromUri(
        File(Platform.resolvedExecutable).parent.uri
            .resolve('data/flutter_assets/$key/'),
      );
      return File.fromUri(folder.uri.resolve(worldMapFile)).existsSync()
          ? FolderSource(folder.path)
          : null;
    }
    final ByteData mapBytes;
    try {
      mapBytes = await _bundle.load('$key/$worldMapFile');
    } on Object {
      return null;
    }
    final text = utf8.decode(Uint8List.sublistView(mapBytes));
    final map = WorldMap.parse(text, file: worldMapFile);
    final cache = await getApplicationCacheDirectory();
    final stamp = '${text.length}_${text.hashCode.toUnsigned(32)}';
    final mine = 'world_${w.folder}_';
    final folder = Directory.fromUri(cache.uri.resolve('$mine$stamp/'));
    final whole = File.fromUri(folder.uri.resolve('.whole'));
    if (!whole.existsSync()) {
      // (An older copy of this world goes first: room for this one.)
      for (final old in cache.listSync()) {
        if (old is Directory &&
            old.uri.pathSegments.any((s) => s.startsWith(mine))) {
          old.deleteSync(recursive: true);
        }
      }
      final files = <String>{
        worldMapFile,
        for (final p in map.pictures.keys) 'pictures/$p',
        // (What broken guardrails and fences leave.)
        if (map.raw['pieces'] case {'file': final String pieces}) pieces,
        for (final t in map.tiles) ...[
          t.file,
          for (final time in t.times.values) time.file,
          if (t.far case final far?) ...[
            far.file,
            for (final time in far.times.values) time.file,
          ],
        ],
        for (final part in [
          map.sky,
          map.backdrop,
          for (final b in map.blocks) b.part,
        ])
          if (part != null) ...[
            part.file,
            for (final time in part.times.values) time.file,
          ],
      };
      for (final f in files) {
        final bytes = await _bundle.load('$key/$f');
        final to = File.fromUri(folder.uri.resolve(f));
        await to.parent.create(recursive: true);
        await to.writeAsBytes(Uint8List.sublistView(bytes));
      }
      await whole.writeAsString('');
    }
    return FolderSource(folder.path);
  }

  /// A car from any exported .glb (one saved in the Asset Locker).
  /// Throws a [FormatException] when it is not a car.
  static Future<CarView> carFromBytes(String id, Uint8List bytes) async =>
      CarView.build(await runInBackground(prepareCar, (id, bytes)));
}
