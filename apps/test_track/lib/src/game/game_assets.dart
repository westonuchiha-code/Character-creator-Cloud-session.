/// The game's exported files, read from the app's assets off the UI
/// thread. The last area stays in memory, so another car can be tried in
/// it at once.
library;

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:flutter/services.dart';

import '../exports/asset_catalog.dart';
import '../scene/area_view.dart';
import '../scene/car_view.dart';
import '../scene/tyre_smoke.dart';

class GameAssets {
  GameAssets({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;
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

  /// A car from any exported .glb (one saved in the Asset Locker).
  /// Throws a [FormatException] when it is not a car.
  static Future<CarView> carFromBytes(String id, Uint8List bytes) async =>
      CarView.build(await runInBackground(prepareCar, (id, bytes)));
}
