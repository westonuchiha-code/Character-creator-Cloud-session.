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
import '../exports/world_files.dart';
import '../exports/world_source.dart';
import '../scene/area_view.dart';
import '../scene/car_view.dart';
import '../scene/tyre_smoke.dart';
import 'world_place.dart';

class GameAssets {
  /// [worldSource]: where the big world's files are read from (by
  /// default the app's own bundled files; tests name a folder).
  GameAssets({AssetBundle? bundle, WorldSource? worldSource})
    : _bundle = bundle ?? rootBundle,
      _worldSource = worldSource == null ? null : Future.value(worldSource);
  final AssetBundle _bundle;

  Future<Uint8List> _bytes(String file) async =>
      Uint8List.sublistView(await _bundle.load('$exportsFolder/$file'));

  Future<AssetCatalog>? _catalog;

  /// The areas and cars there are.
  Future<AssetCatalog> catalog() => _catalog ??= () async {
    return AssetCatalog.parse(
      await _bundle.loadString('$exportsFolder/$manifestFile'),
    );
  }();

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

  // ---- the big world (WORLD_FORMAT.md).

  /// The big world's id among the places to pick.
  static const worldId = 'world';

  Future<WorldSource?>? _worldSource;

  /// The big world as a place to pick (null: its files are not in this
  /// build).
  Future<AssetEntry?> world() async {
    final source = await (_worldSource ??= _findWorld());
    if (source == null) return null;
    return const AssetEntry(
      AssetKind.area,
      worldId,
      'World (stand-in)',
      worldMapFile,
    );
  }

  /// Opens the big world for a drive (the drive lets it go again:
  /// `DrivePlace.leave`). [gpu]: it is drawn by a graphics card.
  Future<WorldPlace> worldPlace({required bool gpu}) async {
    final source = await (_worldSource ??= _findWorld());
    if (source == null) {
      throw const FormatException('The world is not in this build.');
    }
    return WorldPlace.open(source, worldMapFile, gpu: gpu);
  }

  /// The world's files are read in the background straight from disk,
  /// tile by tile, while driving. On a PC the app's bundled files are
  /// plain files beside the program. On Android they are inside the
  /// app's package, where only the UI thread can read them (a whole
  /// file at a time): so they are copied out once into the app's cache.
  Future<WorldSource?> _findWorld() async {
    const key = '$exportsFolder/$worldFolder';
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
    final folder = Directory.fromUri(cache.uri.resolve('world_$stamp/'));
    final whole = File.fromUri(folder.uri.resolve('.whole'));
    if (!whole.existsSync()) {
      // (An older world's copy goes first: room for this one.)
      for (final old in cache.listSync()) {
        if (old is Directory &&
            old.uri.pathSegments.any((s) => s.startsWith('world_'))) {
          old.deleteSync(recursive: true);
        }
      }
      final files = <String>{
        worldMapFile,
        for (final p in map.pictures.keys) 'pictures/$p',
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
