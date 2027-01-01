/// The game's exported files, read from the app's assets off the UI
/// thread. The last area stays in memory, so another car can be tried in
/// it at once.
library;

import 'dart:io';

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../exports/asset_catalog.dart';
import '../exports/package_source.dart';
import '../exports/ui_export.dart' show uiFolder;
import '../exports/world_source.dart';
import '../scene/area_view.dart';
import '../scene/car_view.dart';
import '../scene/tyre_smoke.dart';
import '../ui/ui_kit.dart';
import 'world_place.dart';

class GameAssets {
  /// [worldSource]: where the big world's files are read from (by
  /// default the app's own bundled files; tests name a folder).
  /// [testAreas]: the older areas and the stand-in world are places to
  /// pick too (by default only in a build that asks for them).
  GameAssets({
    AssetBundle? bundle,
    WorldSource? worldSource,
    this.testAreas = testAreasAsked,
  }) : _bundle = bundle ?? rootBundle,
       _worldSource = worldSource == null ? null : Future.value(worldSource);
  final AssetBundle _bundle;
  final bool testAreas;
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
  Future<WorldSource?> worldSource(TiledWorldEntry w) =>
      _worldSources[w.id] ??= _worldSource != null && w.id == tiledWorlds[0].id
      ? _worldSource
      : _findWorld(w);

  /// The entry of the tiled world [id] (null: [id] is not one).
  static TiledWorldEntry? tiledWorld(String id) =>
      tiledWorlds.where((w) => w.id == id).firstOrNull;

  /// The tiled worlds whose files are in this build, as places to pick.
  Future<List<AssetEntry>> worlds() async => [
    for (final w in tiledWorlds)
      if ((testAreas || !w.testArea) && await worldSource(w) != null)
        AssetEntry(AssetKind.area, w.id, w.name, w.mapFile),
  ];

  /// The places to pick, the race tracks first: with the test areas
  /// ([testAreas]) those after them, the stand-in world last.
  Future<List<AssetEntry>> places() async {
    final all = await worlds();
    final standIn = tiledWorlds.first.id;
    return [
      ...all.where((w) => w.id != standIn),
      if (testAreas) ...(await catalog()).areas,
      ...all.where((w) => w.id == standIn),
    ];
  }

  /// Opens the tiled world [id] (the first, when left out) for a drive
  /// (the drive lets it go again: `DrivePlace.leave`). [gpu]: it is
  /// drawn by a graphics card.
  Future<WorldPlace> worldPlace({String? id, required bool gpu}) async {
    final w = id == null ? tiledWorlds[0] : tiledWorld(id);
    final source = w == null ? null : await worldSource(w);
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
  /// app's package, and are read there ([PackageIndex]).
  Future<WorldSource?> _findWorld(TiledWorldEntry w) async {
    if (Platform.isAndroid) {
      final source = (await (_package ??= _openPackage()))?.source(w.folder);
      return source != null && source.files.containsKey(w.mapFile)
          ? source
          : null;
    }
    final folder = Directory.fromUri(
      File(Platform.resolvedExecutable).parent.uri
          .resolve('data/flutter_assets/$exportsFolder/${w.folder}/'),
    );
    return File.fromUri(folder.uri.resolve(w.mapFile)).existsSync()
        ? FolderSource(folder.path)
        : null;
  }

  Future<PackageIndex?>? _package;

  /// The exports in the installed package (MainActivity says where it is).
  static Future<PackageIndex?> _openPackage() async {
    await _dropCopies();
    final path = await const MethodChannel('test_track/package')
        .invokeMethod<String>('path');
    if (path == null) return null;
    return PackageIndex.open(path, 'assets/flutter_assets/$exportsFolder/');
  }

  /// Older builds copied each world out into the app's cache: that room is
  /// given back.
  static Future<void> _dropCopies() async {
    try {
      final cache = await getApplicationCacheDirectory();
      await for (final old in cache.list()) {
        final name = old.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
        if (old is Directory && name.startsWith('world_')) {
          await old.delete(recursive: true);
        }
      }
    } on Object {
      // (Only room on the phone: the game goes on without.)
    }
  }

  /// A car from any exported .glb (one saved in the Asset Locker).
  /// Throws a [FormatException] when it is not a car.
  static Future<CarView> carFromBytes(String id, Uint8List bytes) async =>
      CarView.build(await runInBackground(prepareCar, (id, bytes)));
}
