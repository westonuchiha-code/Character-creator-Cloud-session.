// The game's assets, written with the creators' own exporters: the four
// road areas (room_kit's samples) and the nine stock cars (car_kit's
// presets), each as the .glb the creators export, plus a manifest. A
// build tool: the game itself never builds cars or areas, it reads
// these files.
import 'dart:convert';
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:room_kit/room_kit.dart';

/// Writes every asset into [folder] (made if missing); [log] hears a
/// line a file (its size and how long it took). Answers the files'
/// names.
List<String> exportAssets(String folder, {void Function(String)? log}) {
  final dir = Directory(folder)..createSync(recursive: true);
  final files = <Map<String, Object?>>[];

  void write(String kind, String id, String name, List<int> Function() make) {
    final t = Stopwatch()..start();
    final bytes = make();
    final file = '$id.glb';
    File.fromUri(dir.uri.resolve(file)).writeAsBytesSync(bytes);
    files.add({'kind': kind, 'id': id, 'name': name, 'file': file});
    log?.call(
      '$file: ${(bytes.length / 1024).round()} KB, '
      '${(t.elapsedMilliseconds / 1000).toStringAsFixed(1)} s',
    );
  }

  final areas = {
    'town_streets': townStreetsSample,
    'interchange': interchangeSample,
    'road_network': roadSample,
    'track_circuit': trackSample,
  };
  for (final e in areas.entries) {
    write('area', e.key, e.value.name, () => exportRoomGlb(e.value));
  }
  for (final d in CarKit.presets) {
    write('car', 'car_${d.body}', d.name, () => exportCarGlb(buildCarModel(d)));
  }
  // (Last: a folder with a manifest is a whole set.)
  File.fromUri(dir.uri.resolve('manifest.json')).writeAsStringSync(
    const JsonEncoder.withIndent(' ').convert({'version': 1, 'files': files}),
  );
  return [for (final f in files) f['file']! as String];
}
