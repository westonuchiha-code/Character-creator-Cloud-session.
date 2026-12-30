// The game's assets, written with the creators' own exporters: the nine
// stock cars (car_kit's presets) and, when asked for (the tests and the
// tools do), the four road areas for testing (room_kit's samples), each as the .glb the creators export in their Clean look
// (sharp pictures, smoothly filtered: the look this game draws in), each
// area's skid mark pictures beside it (EXPORTS.md, Skid marks), the tyre
// smoke's and spray's flipbooks and racing rigs (vfx_kit's exporter;
// EXPORTS.md, Effects), the screens' pieces (export_ui.dart), plus a manifest. A build tool: the game itself never builds cars or areas, it
// reads these files.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:room_kit/room_kit.dart';
import 'package:test_track/src/exports/asset_catalog.dart' show exportsVersion;
import 'package:test_track/src/exports/effects_export.dart' show sprayedGrounds;
import 'package:vfx_kit/vfx_kit.dart' hide encodePng;

import 'export_ui.dart';

/// Writes every asset into [folder] (made if missing); [log] hears a
/// line a file (its size and how long it took). [testAreas]: the areas for
/// testing too; without, ones written before are taken out of [folder]
/// (what is in it goes into the app). Answers the files' names.
List<String> exportAssets(
  String folder, {
  void Function(String)? log,
  bool testAreas = false,
}) {
  final dir = Directory(folder)..createSync(recursive: true);
  final files = <Map<String, Object?>>[];

  const look = FacetLook.clean;
  Uint8List write(
    String kind,
    String id,
    String name,
    Uint8List Function() make,
  ) {
    final t = Stopwatch()..start();
    final bytes = make();
    final file = '$id.glb';
    File.fromUri(dir.uri.resolve(file)).writeAsBytesSync(bytes);
    files.add({'kind': kind, 'id': id, 'name': name, 'file': file});
    log?.call(
      '$file: ${(bytes.length / 1024).round()} KB, '
      '${(t.elapsedMilliseconds / 1000).toStringAsFixed(1)} s',
    );
    return bytes;
  }

  final areas = {
    'town_streets': townStreetsSample,
    'interchange': interchangeSample,
    'road_network': roadSample,
    'track_circuit': trackSample,
  };
  if (!testAreas) {
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      if (areas.keys.any((a) => name.startsWith('$a.'))) f.deleteSync();
    }
    areas.clear();
  }
  for (final e in areas.entries) {
    final glb = write(
      'area',
      e.key,
      e.value.name,
      () => exportRoomGlb(e.value, look: look),
    );
    for (final p in roomSkidCompanions(glb).entries) {
      File.fromUri(dir.uri.resolve('${e.key}${p.key}'))
          .writeAsBytesSync(p.value);
    }
  }
  for (final d in CarKit.presets) {
    write(
      'car',
      'car_${d.body}',
      d.name,
      () => exportCarGlb(buildCarModel(d), look: look),
    );
  }
  // The tyre smoke and what the wheels throw off soft ground: the rigs,
  // and every flipbook they draw or leave on the road.
  final rigs = [
    for (final s in racingStrengths) tyreSmokeRig(s),
    burnoutRig(),
    for (final g in sprayedGrounds)
      for (final s in racingStrengths) sprayRig(g, strength: s),
  ];
  final effects = {
    for (final r in rigs) ...[
      for (final c in r.cards) c.effect,
      for (final t in r.trails) t.effect,
    ],
    // A guardrail that breaks.
    'debris_sparks', 'debris_metal', 'wreck_dust',
  };
  for (final r in rigs) {
    exportRacingRig(r, folder);
  }
  for (final fx in racingEffects.where((f) => effects.contains(f.name))) {
    final png = exportEffect(fx, folder);
    log?.call('${fx.name}.png: ${(png.lengthSync() / 1024).round()} KB');
  }
  exportUi(folder, log: log);
  // (Last: a folder with a manifest is a whole set.)
  File.fromUri(dir.uri.resolve('manifest.json')).writeAsStringSync(
    const JsonEncoder.withIndent(' ').convert({
      'version': exportsVersion,
      'files': files,
      'effects': effects.toList(),
      'rigs': [for (final r in rigs) r.name],
    }),
  );
  return [for (final f in files) f['file']! as String];
}
