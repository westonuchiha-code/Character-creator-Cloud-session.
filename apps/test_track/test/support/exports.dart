// The exported assets for tests: read from assets/exports, written
// there first (with the creators' exporters) when they are missing, so
// the tests run on a fresh checkout too. Test files run side by side,
// so a lock file makes only one of them export.
import 'dart:io';
import 'dart:typed_data';

import 'package:test_track/src/exports/asset_catalog.dart';
import 'package:test_track/src/exports/car_export.dart';
import 'package:test_track/src/scene/tyre_smoke.dart';
import 'package:test_track/src/sim/car_spec.dart';
import 'package:test_track/src/ui/ui_kit.dart';
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/world/world.dart';

import '../../tool/export_assets.dart';
import '../../tool/export_ui.dart';

const areaIds = [
  'town_streets',
  'interchange',
  'road_network',
  'track_circuit',
];

AssetCatalog? _catalog;
final _areas = <String, Area>{};
final _cars = <String, CarSpec>{};

/// The assets' list, exporting them first if they are not there.
AssetCatalog exports() {
  final ready = _catalog;
  if (ready != null) return ready;
  final dir = Directory(exportsFolder)..createSync(recursive: true);
  final manifest = File.fromUri(dir.uri.resolve(manifestFile));
  // (With the areas for testing, which the app's own export leaves out.)
  bool whole() {
    if (!manifest.existsSync()) return false;
    final c = AssetCatalog.parse(manifest.readAsStringSync());
    return c.version == exportsVersion && c.areas.isNotEmpty;
  }

  if (!whole() || !uiExported(dir.path)) {
    final lock = File.fromUri(
      Directory.systemTemp.uri.resolve('test_track_exports.lock'),
    ).openSync(mode: FileMode.write);
    try {
      lock.lockSync(FileLock.blockingExclusive);
      if (!whole()) exportAssets(dir.path, testAreas: true);
      if (!uiExported(dir.path)) exportUi(dir.path);
    } finally {
      lock.closeSync();
    }
  }
  return _catalog = AssetCatalog.parse(manifest.readAsStringSync());
}

Uint8List exportBytes(String id) =>
    File.fromUri(Directory(exportsFolder).uri.resolve(exports().byId(id).file))
        .readAsBytesSync();

/// An exported area, read once a test file.
Area area(String id) => _areas[id] ??= Area.read(id, exportBytes(id));

World worldOf(String id) => World.single(area(id));

/// An exported car's numbers, read once a test file.
CarSpec car(String id) => _cars[id] ??= readCarSpec(id, exportBytes(id));

/// All nine cars.
List<CarSpec> allCars() => [for (final e in exports().cars) car(e.id)];

SmokeKit? _smoke;

/// The tyres' smoke, read once a test file.
Future<SmokeKit> smokeKit() async {
  File file(String f) => File.fromUri(Directory(exportsFolder).uri.resolve(f));
  return _smoke ??= await SmokeKit.load(
    effects: exports().effects,
    rigs: exports().rigs,
    text: (f) async => file(f).readAsStringSync(),
    bytes: (f) async => file(f).readAsBytesSync(),
  );
}

UiKit? _kit;

/// The screens' pieces, read once a test file.
Future<UiKit> uiKit() async {
  exports();
  return _kit ??= await UiKit.load(
    (f) async => File('$exportsFolder/ui/$f').readAsBytesSync(),
  );
}

/// An area's skid mark pictures (beside its file), by their set.
Map<String, Uint8List> skidPictures(String id) {
  final sets = (area(id).extras['skidMarks'] as Map?)?['sets'] as Map?;
  final folder = Directory(exportsFolder).uri;
  return {
    for (final s in (sets ?? const {}).entries)
      s.key as String: File.fromUri(
        folder.resolve('$id${(s.value as Map)['suffix']}'),
      ).readAsBytesSync(),
  };
}
